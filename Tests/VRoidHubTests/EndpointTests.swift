import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif
import Testing
@testable import VRoidHub

@Suite("Endpoint")
struct EndpointTests {
    @Test("All endpoints include X-Api-Version 11 and Authorization header")
    func commonHeaders() throws {
        let request = try Endpoint.account.makeURLRequest(accessToken: "token-123")
        #expect(request.httpMethod == "GET")
        #expect(request.url?.absoluteString == "https://hub.vroid.com/api/account")
        #expect(request.value(forHTTPHeaderField: "X-Api-Version") == "11")
        #expect(request.value(forHTTPHeaderField: "Authorization") == "Bearer token-123")
    }

    @Test("Path segment encoding does not double-encode reserved characters")
    func singlePercentEncodingInPath() throws {
        let request = try Endpoint.characterModel(id: "id/with space").makeURLRequest(accessToken: "tok")
        #expect(request.url?.absoluteString == "https://hub.vroid.com/api/character_models/id%2Fwith%20space")
    }

    @Test("Rejects external origins on rawPath to avoid leaking Authorization header")
    func rejectsExternalOrigin() {
        #expect(throws: VRoidHubError.untrustedOrigin("https://evil.example.com/steal")) {
            _ = try Endpoint.rawPath("https://evil.example.com/steal").makeURLRequest(accessToken: "secret")
        }
    }

    @Test("Allows relative and same-origin rawPath links")
    func allowsSameOriginRawPath() throws {
        let rel = try Endpoint.rawPath("/api/staff_picks?max_id=123").makeURLRequest(accessToken: "tok")
        #expect(rel.url?.absoluteString == "https://hub.vroid.com/api/staff_picks?max_id=123")

        let abs = try Endpoint.rawPath("https://hub.vroid.com/api/staff_picks?max_id=456").makeURLRequest(accessToken: "tok")
        #expect(abs.url?.absoluteString == "https://hub.vroid.com/api/staff_picks?max_id=456")

        #expect(throws: VRoidHubError.invalidURL("")) {
            _ = try Endpoint.rawPath("").makeURLRequest(accessToken: "tok")
        }
    }

    @Test("Percent-encodes plus signs in query parameters")
    func encodesPlusInQueryParameters() throws {
        let request = try Endpoint.searchCharacterModels(keyword: "C++").makeURLRequest(accessToken: "tok")
        #expect(request.url?.query == "keyword=C%2B%2B")
    }

    @Test("Account character models query parameters")
    func accountCharacterModels() throws {
        let request = try Endpoint.accountCharacterModels(
            maxID: "m100",
            count: 50,
            publication: .all
        ).makeURLRequest(accessToken: "tok")

        let components = try #require(request.url.flatMap { URLComponents(url: $0, resolvingAgainstBaseURL: false) })
        #expect(components.path == "/api/account/character_models")
        let items = Dictionary(uniqueKeysWithValues: (components.queryItems ?? []).map { ($0.name, $0.value ?? "") })
        #expect(items["max_id"] == "m100")
        #expect(items["count"] == "50")
        #expect(items["publication"] == "all")
    }

    @Test("Hearts and search filters serialize array parameters and modification=allow_modification")
    func searchAndFilterParameters() throws {
        let filter = CharacterModelFilter(
            isDownloadable: true,
            characterizationAllowedUser: .everyone,
            violentExpression: .disallow,
            sexualExpression: .disallow,
            corporateCommercialUse: .allow,
            personalCommercialUse: .profit,
            politicalOrReligiousUsage: .disallow,
            antisocialOrHateUsage: .disallow,
            modification: .allow,
            redistribution: .allow,
            credit: .unnecessary,
            hasBoothItems: true,
            boothPartCategories: [.hair, .cloth]
        )

        let request = try Endpoint.searchCharacterModels(
            keyword: "fox",
            searchAfter: ["12.34", "model-99"],
            count: 20,
            sort: .firstPublishedAt,
            filter: filter
        ).makeURLRequest(accessToken: "tok")

        let components = try #require(request.url.flatMap { URLComponents(url: $0, resolvingAgainstBaseURL: false) })
        let queryItems = components.queryItems ?? []

        #expect(components.path == "/api/search/character_models")
        #expect(queryItems.contains(URLQueryItem(name: "keyword", value: "fox")))
        #expect(queryItems.filter { $0.name == "search_after[]" }.map(\.value) == ["12.34", "model-99"])
        #expect(queryItems.contains(URLQueryItem(name: "sort", value: "first_published_at")))
        #expect(queryItems.contains(URLQueryItem(name: "modification", value: "allow_modification")))
        #expect(queryItems.contains(URLQueryItem(name: "personal_commercial_use", value: "profit")))
        #expect(queryItems.contains(URLQueryItem(name: "has_booth_items", value: "true")))
        #expect(queryItems.filter { $0.name == "booth_part_categories[]" }.map(\.value) == ["hair", "cloth"])
    }

    @Test("Download license endpoints construct correct HTTP methods and bodies")
    func downloadLicenseEndpoints() throws {
        let createReq = try Endpoint.createDownloadLicense(characterModelID: "cm-1").makeURLRequest(accessToken: "tok")
        #expect(createReq.httpMethod == "POST")
        #expect(createReq.url?.path == "/api/download_licenses")
        #expect(createReq.value(forHTTPHeaderField: "Content-Type") == "application/json")
        let body = try #require(createReq.httpBody)
        let json = try JSONSerialization.jsonObject(with: body) as? [String: String]
        #expect(json == ["character_model_id": "cm-1"])

        let multiplayReq = try Endpoint.createMultiplayDownloadLicense(characterModelID: "cm-2").makeURLRequest(accessToken: "tok")
        #expect(multiplayReq.httpMethod == "POST")
        #expect(multiplayReq.url?.path == "/api/download_licenses/multiplay")

        let deleteReq = try Endpoint.deleteDownloadLicense(id: "lic-1").makeURLRequest(accessToken: "tok")
        #expect(deleteReq.httpMethod == "DELETE")
        #expect(deleteReq.url?.path == "/api/download_licenses/lic-1")

        let downloadReq = try Endpoint.downloadLicenseFile(id: "lic-1").makeURLRequest(accessToken: "tok")
        #expect(downloadReq.httpMethod == "GET")
        #expect(downloadReq.url?.path == "/api/download_licenses/lic-1/download")
    }

    @Test("OAuth authorization URL, callback parsing, and revoke request match specification")
    func oauthRequestsAndCallback() throws {
        let oauth = OAuth(
            clientID: "client-id",
            clientSecret: "client-secret",
            redirectURI: "myapp://callback"
        )
        let pkce = try PKCE(codeVerifier: "dBjftJeZ4CVP-mB92K27uhbUJU1p1r_wW1gFWFOEjXk")
        let authURL = try oauth.authorizationURL(state: "state-xyz", pkce: pkce)
        let components = try #require(URLComponents(url: authURL, resolvingAgainstBaseURL: false))
        let items = Dictionary(uniqueKeysWithValues: (components.queryItems ?? []).map { ($0.name, $0.value ?? "") })

        #expect(components.path == "/oauth/authorize")
        #expect(items["response_type"] == "code")
        #expect(items["client_id"] == "client-id")
        #expect(items["redirect_uri"] == "myapp://callback")
        #expect(items["scope"] == "default")
        #expect(items["state"] == "state-xyz")
        #expect(items["code_challenge"] == pkce.codeChallenge)
        #expect(items["code_challenge_method"] == "S256")

        let validCallback = URL(string: "myapp://callback?code=abc123&state=state-xyz")!
        #expect(try oauth.parseCallbackURL(validCallback, expectedState: "state-xyz") == "abc123")

        let mismatchedCallback = URL(string: "myapp://callback?code=abc123&state=wrong")!
        #expect(throws: VRoidHubError.oauthStateMismatch) {
            _ = try oauth.parseCallbackURL(mismatchedCallback, expectedState: "state-xyz")
        }

        let forgedErrorCallback = URL(string: "myapp://callback?error=access_denied&state=wrong")!
        #expect(throws: VRoidHubError.oauthStateMismatch) {
            _ = try oauth.parseCallbackURL(forgedErrorCallback, expectedState: "state-xyz")
        }

        let validErrorCallback = URL(string: "myapp://callback?error=access_denied&error_description=Denied&state=state-xyz")!
        #expect(throws: VRoidHubError.oauthError(
            statusCode: 400,
            payload: OAuthErrorResponse(error: "access_denied", errorDescription: "Denied")
        )) {
            _ = try oauth.parseCallbackURL(validErrorCallback, expectedState: "state-xyz")
        }

        let revokeReq = try oauth.makeRevokeRequest(token: "access-123")
        #expect(revokeReq.httpMethod == "POST")
        #expect(revokeReq.url?.path == "/oauth/revoke")
        #expect(revokeReq.value(forHTTPHeaderField: "X-Api-Version") == "11")
        #expect(revokeReq.value(forHTTPHeaderField: "Authorization") == "Bearer access-123")
    }
}
