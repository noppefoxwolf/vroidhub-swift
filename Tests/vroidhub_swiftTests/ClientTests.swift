import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif
import Testing
@testable import vroidhub_swift

@Suite("VRoidHubClient & OAuth", .serialized)
struct ClientTests {
    private static func makeMockSession(
        handler: @escaping @Sendable (URLRequest) throws -> (HTTPURLResponse, Data)
    ) -> URLSession {
        MockURLProtocol.handler = handler
        let config = URLSessionConfiguration.ephemeral
        config.protocolClasses = [MockURLProtocol.self]
        return URLSession(configuration: config)
    }

    @Test("OAuth token exchange decodes OAuthToken")
    func oauthExchangeCode() async throws {
        let session = Self.makeMockSession { request in
            #expect(request.httpMethod == "POST")
            #expect(request.url?.path == "/oauth/token")
            #expect(request.value(forHTTPHeaderField: "X-Api-Version") == "11")
            let response = HTTPURLResponse(
                url: request.url!,
                statusCode: 200,
                httpVersion: nil,
                headerFields: ["Content-Type": "application/json"]
            )!
            let body = Data("""
            {
              "access_token": "acc-1",
              "token_type": "Bearer",
              "expires_in": 7200,
              "refresh_token": "ref-1"
            }
            """.utf8)
            return (response, body)
        }

        let oauth = VRoidHubOAuth(
            clientID: "cid",
            clientSecret: "csec",
            redirectURI: "myapp://cb",
            session: session
        )
        let token = try await oauth.exchangeCode("auth-code", codeVerifier: "verifier")
        #expect(token.accessToken == "acc-1")
        #expect(token.refreshToken == "ref-1")
        #expect(token.expiresIn == 7200)
    }

    @Test("downloadCharacterModel resolves 302 Location and omits Authorization on S3 fetch")
    func downloadCharacterModelViaRedirect() async throws {
        let presignedURL = URL(string: "https://s3.amazonaws.com/vroid-bucket/model.vrm?X-Amz-Signature=abc")!
        let vrmBytes = Data([0x67, 0x6C, 0x54, 0x46]) // "glTF" magic header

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
                let response = HTTPURLResponse(
                    url: request.url!,
                    statusCode: 200,
                    httpVersion: nil,
                    headerFields: nil
                )!
                return (response, vrmBytes)
            }
        }

        let client = VRoidHubClient(accessToken: "secret-token", session: session)
        let data = try await client.downloadCharacterModel(licenseID: "lic-1")
        #expect(data == vrmBytes)
    }

    @Test("Maps 429 Too Many Requests to VRoidHubError.rateLimited")
    func rateLimitError() async throws {
        let session = Self.makeMockSession { request in
            let response = HTTPURLResponse(
                url: request.url!,
                statusCode: 429,
                httpVersion: nil,
                headerFields: nil
            )!
            return (response, Data())
        }

        let client = VRoidHubClient(accessToken: "tok", session: session)
        await #expect(throws: VRoidHubError.rateLimited) {
            _ = try await client.staffPicks()
        }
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
