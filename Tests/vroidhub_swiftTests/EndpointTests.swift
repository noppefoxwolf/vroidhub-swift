import Foundation
import Testing
@testable import vroidhub_swift

@Suite("VRoidHubEndpoint")
struct EndpointTests {
    @Test("All endpoints include X-Api-Version 11 and Authorization header")
    func commonHeaders() throws {
        let request = try VRoidHubEndpoint.account.makeURLRequest(accessToken: "token-123")
        #expect(request.httpMethod == "GET")
        #expect(request.url?.absoluteString == "https://hub.vroid.com/api/account")
        #expect(request.value(forHTTPHeaderField: "X-Api-Version") == "11")
        #expect(request.value(forHTTPHeaderField: "Authorization") == "Bearer token-123")
    }

    @Test("Account character models query parameters")
    func accountCharacterModels() throws {
        let request = try VRoidHubEndpoint.accountCharacterModels(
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
            modification: .allowModification,
            redistribution: .allow,
            credit: .unnecessary,
            hasBoothItems: true,
            boothPartCategories: [.hair, .cloth]
        )

        let request = try VRoidHubEndpoint.searchCharacterModels(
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
        let createReq = try VRoidHubEndpoint.createDownloadLicense(characterModelID: "cm-1").makeURLRequest(accessToken: "tok")
        #expect(createReq.httpMethod == "POST")
        #expect(createReq.url?.path == "/api/download_licenses")
        #expect(createReq.value(forHTTPHeaderField: "Content-Type") == "application/json")
        let body = try #require(createReq.httpBody)
        let json = try JSONSerialization.jsonObject(with: body) as? [String: String]
        #expect(json == ["character_model_id": "cm-1"])

        let multiplayReq = try VRoidHubEndpoint.createMultiplayDownloadLicense(characterModelID: "cm-2").makeURLRequest(accessToken: "tok")
        #expect(multiplayReq.httpMethod == "POST")
        #expect(multiplayReq.url?.path == "/api/download_licenses/multiplay")

        let deleteReq = try VRoidHubEndpoint.deleteDownloadLicense(id: "lic-1").makeURLRequest(accessToken: "tok")
        #expect(deleteReq.httpMethod == "DELETE")
        #expect(deleteReq.url?.path == "/api/download_licenses/lic-1")

        let downloadReq = try VRoidHubEndpoint.downloadLicenseFile(id: "lic-1").makeURLRequest(accessToken: "tok")
        #expect(downloadReq.httpMethod == "GET")
        #expect(downloadReq.url?.path == "/api/download_licenses/lic-1/download")
    }

    @Test("OAuth authorization URL and token requests match specification")
    func oauthRequests() throws {
        let oauth = VRoidHubOAuth(
            clientID: "client-id",
            clientSecret: "client-secret",
            redirectURI: "myapp://callback"
        )
        let pkce = PKCE(codeVerifier: "dBjftJeZ4CVP-mB92K27uhbUJU1p1r_wW1gFWFOEjXk")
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

        let revokeReq = try oauth.makeRevokeRequest(token: "access-123")
        #expect(revokeReq.httpMethod == "POST")
        #expect(revokeReq.url?.path == "/oauth/revoke")
        #expect(revokeReq.value(forHTTPHeaderField: "X-Api-Version") == "11")
        #expect(revokeReq.value(forHTTPHeaderField: "Authorization") == "Bearer access-123")
    }
}
