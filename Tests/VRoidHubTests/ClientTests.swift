import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif
import Testing
@testable import VRoidHub

@Suite("Client & OAuth", .serialized)
struct ClientTests {
    private static func makeMockSession(
        handler: @escaping @Sendable (URLRequest) throws -> (HTTPURLResponse, Data)
    ) -> URLSession {
        MockURLProtocol.handler = handler
        let config = URLSessionConfiguration.ephemeral
        config.protocolClasses = [MockURLProtocol.self]
        return URLSession(configuration: config)
    }

    @Test("OAuth token exchange, refresh, and revoke")
    func oauthLifecycle() async throws {
        let session = Self.makeMockSession { request in
            #expect(request.httpMethod == "POST")
            #expect(request.value(forHTTPHeaderField: "X-Api-Version") == "11")
            if request.url?.path == "/oauth/revoke" {
                #expect(request.value(forHTTPHeaderField: "Authorization") == "Bearer acc-2")
                let response = HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
                return (response, Data())
            }
            let response = HTTPURLResponse(
                url: request.url!,
                statusCode: 200,
                httpVersion: nil,
                headerFields: ["Content-Type": "application/json"]
            )!
            let bodyData = Self.readBody(from: request)
            let tokenName = String(data: bodyData, encoding: .utf8)?.contains("refresh_token") == true ? "acc-2" : "acc-1"
            let body = Data("""
            {
              "access_token": "\(tokenName)",
              "token_type": "Bearer",
              "expires_in": 7200,
              "refresh_token": "ref-1",
              "created_at": 1700000000
            }
            """.utf8)
            return (response, body)
        }

        let oauth = OAuth(
            clientID: "cid",
            clientSecret: "csec",
            redirectURI: "myapp://cb",
            session: session
        )
        let pkce = PKCE.generate()
        let token = try await oauth.exchangeCode("auth-code", pkce: pkce)
        #expect(token.accessToken == "acc-1")
        #expect(token.expiresAt == Date(timeIntervalSince1970: 1700007200))

        let refreshed = try await oauth.refreshAccessToken(using: "ref-1")
        #expect(refreshed.accessToken == "acc-2")

        try await oauth.revokeToken(refreshed.accessToken)
    }

    @Test("deleteDownloadLicense accepts 204 No Content with empty body")
    func deleteLicenseNoContent() async throws {
        let session = Self.makeMockSession { request in
            #expect(request.httpMethod == "DELETE")
            #expect(request.url?.path == "/api/download_licenses/lic-1")
            let response = HTTPURLResponse(url: request.url!, statusCode: 204, httpVersion: nil, headerFields: nil)!
            return (response, Data())
        }

        let client = Client(accessToken: "tok", session: session)
        try await client.deleteDownloadLicense(id: "lic-1")
    }

    @Test("downloadCharacterModel resolves 302 Location and omits Authorization on S3 fetch")
    func downloadCharacterModelViaRedirect() async throws {
        let presignedURL = URL(string: "https://s3.amazonaws.com/vroid-bucket/model.vrm?X-Amz-Signature=abc")!
        let vrmBytes = Data([0x67, 0x6C, 0x54, 0x46])

        let session = Self.makeMockSession { request in
            if request.url?.host == "hub.vroid.com" {
                #expect(request.value(forHTTPHeaderField: "Authorization") == "Bearer secret-token")
                #expect(request.value(forHTTPHeaderField: "X-Api-Version") == "11")
                let response = HTTPURLResponse(
                    url: request.url!,
                    statusCode: 302,
                    httpVersion: nil,
                    headerFields: ["Location": presignedURL.absoluteString]
                )!
                return (response, Data())
            } else {
                #expect(request.url == presignedURL)
                #expect(request.value(forHTTPHeaderField: "Authorization") == nil)
                #expect(request.value(forHTTPHeaderField: "X-Api-Version") == nil)
                let response = HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
                return (response, vrmBytes)
            }
        }

        let client = Client(accessToken: "secret-token", session: session)
        let data = try await client.downloadCharacterModel(licenseID: "lic-1")
        #expect(data == vrmBytes)
    }

    @Test("Maps 429 Too Many Requests with Retry-After header to VRoidHubError.rateLimited")
    func rateLimitError() async throws {
        let session = Self.makeMockSession { request in
            let response = HTTPURLResponse(
                url: request.url!,
                statusCode: 429,
                httpVersion: nil,
                headerFields: ["Retry-After": "120"]
            )!
            return (response, Data())
        }

        let client = Client(accessToken: "tok", session: session)
        await #expect(throws: VRoidHubError.rateLimited(retryAfter: 120)) {
            _ = try await client.staffPicks()
        }
    }

    private static func readBody(from request: URLRequest) -> Data {
        if let body = request.httpBody {
            return body
        }
        guard let stream = request.httpBodyStream else {
            return Data()
        }
        stream.open()
        defer { stream.close() }
        var data = Data()
        var buffer = [UInt8](repeating: 0, count: 1024)
        while stream.hasBytesAvailable {
            let count = stream.read(&buffer, maxLength: buffer.count)
            if count > 0 {
                data.append(buffer, count: count)
            } else {
                break
            }
        }
        return data
    }
}

private final class MockURLProtocol: URLProtocol {
    nonisolated(unsafe) static var handler: (@Sendable (URLRequest) throws -> (HTTPURLResponse, Data))?

    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }

    override func startLoading() {
        guard let handler = Self.handler else {
            client?.urlProtocol(self, didFailWithError: URLError(.badServerResponse))
            return
        }
        do {
            let (response, data) = try handler(request)
            client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
            client?.urlProtocol(self, didLoad: data)
            client?.urlProtocolDidFinishLoading(self)
        } catch {
            client?.urlProtocol(self, didFailWithError: error)
        }
    }

    override func stopLoading() {}
}
