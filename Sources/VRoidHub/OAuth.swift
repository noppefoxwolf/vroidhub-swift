import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif
#if canImport(CryptoKit)
import CryptoKit
#endif

/// RFC 7636 Proof Key for Code Exchange (PKCE) pair using the `S256` challenge method.
public struct PKCE: Sendable, Hashable {
    /// Random verification string (43–128 characters from `[A-Z][a-z][0-9]-._~`).
    public let codeVerifier: String
    /// Base64URL-encoded SHA-256 digest of `codeVerifier` without padding.
    public let codeChallenge: String
    /// Challenge method required by VRoid Hub (`"S256"`).
    public let codeChallengeMethod: String = "S256"

    private static let allowedCharacters = Array(
        "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-._~"
    )
    private static let allowedCharacterSet = Set(allowedCharacters)

    /// Generates a new cryptographically random PKCE pair.
    /// - Parameter length: Length of `codeVerifier`, clamped to RFC 7636 bounds (`43...128`).
    public static func generate(length: Int = 64) -> PKCE {
        let clampedLength = min(max(length, 43), 128)
        var generator = SystemRandomNumberGenerator()
        let verifier = String((0..<clampedLength).map { _ in
            allowedCharacters[Int.random(in: 0..<allowedCharacters.count, using: &generator)]
        })
        return PKCE(validatedVerifier: verifier)
    }

    /// Creates a PKCE pair from an existing `codeVerifier`, validating RFC 7636 constraints.
    /// - Throws: `VRoidHubError.invalidPKCEVerifier` if length is outside `43...128` or contains invalid characters.
    public init(codeVerifier: String) throws {
        guard (43...128).contains(codeVerifier.count),
              codeVerifier.allSatisfy({ Self.allowedCharacterSet.contains($0) }) else {
            throw VRoidHubError.invalidPKCEVerifier
        }
        self.init(validatedVerifier: codeVerifier)
    }

    private init(validatedVerifier: String) {
        self.codeVerifier = validatedVerifier
        let digest = Self.sha256(Data(validatedVerifier.utf8))
        self.codeChallenge = Self.base64URLEncode(digest)
    }

    private static func base64URLEncode(_ data: Data) -> String {
        data.base64EncodedString()
            .replacingOccurrences(of: "+", with: "-")
            .replacingOccurrences(of: "/", with: "_")
            .replacingOccurrences(of: "=", with: "")
    }

    private static func sha256(_ data: Data) -> Data {
        #if canImport(CryptoKit)
        return Data(SHA256.hash(data: data))
        #else
        return PureSHA256.hash(data)
        #endif
    }
}

/// OAuth 2.0 token response returned by `POST /oauth/token`.
public struct OAuthToken: Codable, Sendable, Hashable {
    public let accessToken: String
    public let tokenType: String
    public let expiresIn: Int
    public let refreshToken: String?
    public let scope: String?
    public let createdAt: Int?

    enum CodingKeys: String, CodingKey {
        case accessToken = "access_token"
        case tokenType = "token_type"
        case expiresIn = "expires_in"
        case refreshToken = "refresh_token"
        case scope
        case createdAt = "created_at"
    }

    /// Token creation timestamp as a `Date`, if `createdAt` was provided by the server.
    public var createdAtDate: Date? {
        createdAt.map { Date(timeIntervalSince1970: TimeInterval($0)) }
    }

    /// Estimated expiration `Date` computed from `createdAtDate` and `expiresIn`, if `createdAt` is present.
    public var expiresAt: Date? {
        createdAtDate?.addingTimeInterval(TimeInterval(expiresIn))
    }

    public init(
        accessToken: String,
        tokenType: String,
        expiresIn: Int,
        refreshToken: String? = nil,
        scope: String? = nil,
        createdAt: Int? = nil
    ) {
        self.accessToken = accessToken
        self.tokenType = tokenType
        self.expiresIn = expiresIn
        self.refreshToken = refreshToken
        self.scope = scope
        self.createdAt = createdAt
    }
}

/// OAuth 2.0 helper for VRoid Hub authorization, token exchange, refresh, and revocation.
///
/// > Security note: In mobile or desktop apps, avoid embedding `clientSecret` directly in the app binary
/// > if you have a backend capable of performing token exchange on behalf of the client.
public struct OAuth: Sendable {
    public let clientID: String
    public let clientSecret: String
    public let redirectURI: String
    public let scope: String
    public let baseURL: URL
    public let apiVersion: String
    public let session: URLSession

    public init(
        clientID: String,
        clientSecret: String,
        redirectURI: String,
        scope: String = "default",
        baseURL: URL = Client.defaultBaseURL,
        apiVersion: String = Client.defaultAPIVersion,
        session: URLSession = .shared
    ) {
        self.clientID = clientID
        self.clientSecret = clientSecret
        self.redirectURI = redirectURI
        self.scope = scope
        self.baseURL = baseURL
        self.apiVersion = apiVersion
        self.session = session
    }

    /// Generates a random CSRF `state` string.
    public static func generateState(byteCount: Int = 32) -> String {
        var generator = SystemRandomNumberGenerator()
        let bytes = (0..<max(byteCount, 16)).map { _ in UInt8.random(in: 0...255, using: &generator) }
        return Data(bytes)
            .base64EncodedString()
            .replacingOccurrences(of: "+", with: "-")
            .replacingOccurrences(of: "/", with: "_")
            .replacingOccurrences(of: "=", with: "")
    }

    /// Builds the `GET /oauth/authorize` URL to open in a browser or `ASWebAuthenticationSession`.
    public func authorizationURL(state: String, pkce: PKCE) throws -> URL {
        guard var components = URLComponents(url: baseURL, resolvingAgainstBaseURL: false) else {
            throw VRoidHubError.invalidURL(baseURL.absoluteString)
        }
        let basePath = components.percentEncodedPath
        let trimmedBase = basePath.hasSuffix("/") ? String(basePath.dropLast()) : basePath
        components.percentEncodedPath = trimmedBase + "/oauth/authorize"
        components.queryItems = [
            URLQueryItem(name: "response_type", value: "code"),
            URLQueryItem(name: "client_id", value: clientID),
            URLQueryItem(name: "redirect_uri", value: redirectURI),
            URLQueryItem(name: "scope", value: scope),
            URLQueryItem(name: "state", value: state),
            URLQueryItem(name: "code_challenge", value: pkce.codeChallenge),
            URLQueryItem(name: "code_challenge_method", value: pkce.codeChallengeMethod),
        ]
        components.percentEncodedQuery = components.percentEncodedQuery?.replacingOccurrences(of: "+", with: "%2B")
        guard let url = components.url else {
            throw VRoidHubError.invalidURL("/oauth/authorize")
        }
        return url
    }

    /// Parses an OAuth redirect callback URL, verifies `state`, and returns the authorization `code`.
    public func parseCallbackURL(_ callbackURL: URL, expectedState: String) throws -> String {
        guard let components = URLComponents(url: callbackURL, resolvingAgainstBaseURL: false) else {
            throw VRoidHubError.invalidURL(callbackURL.absoluteString)
        }
        let queryItems = components.queryItems ?? []
        let query = Dictionary(queryItems.compactMap { item in
            item.value.map { (item.name, $0) }
        }, uniquingKeysWith: { _, latest in latest })

        guard query["state"] == expectedState else {
            throw VRoidHubError.oauthStateMismatch
        }
        if let error = query["error"] {
            throw VRoidHubError.oauthError(
                statusCode: 400,
                payload: OAuthErrorResponse(error: error, errorDescription: query["error_description"])
            )
        }
        guard let code = query["code"], !code.isEmpty else {
            throw VRoidHubError.missingAuthorizationCode
        }
        return code
    }

    /// Builds the `URLRequest` for `POST /oauth/token` with `grant_type=authorization_code`.
    public func makeTokenRequest(code: String, codeVerifier: String) throws -> URLRequest {
        try makeFormPostRequest(
            path: "/oauth/token",
            parameters: [
                ("client_id", clientID),
                ("client_secret", clientSecret),
                ("redirect_uri", redirectURI),
                ("grant_type", "authorization_code"),
                ("code", code),
                ("code_verifier", codeVerifier),
            ]
        )
    }

    /// Builds the `URLRequest` for `POST /oauth/token` with `grant_type=refresh_token`.
    public func makeRefreshRequest(refreshToken: String) throws -> URLRequest {
        try makeFormPostRequest(
            path: "/oauth/token",
            parameters: [
                ("client_id", clientID),
                ("client_secret", clientSecret),
                ("redirect_uri", redirectURI),
                ("grant_type", "refresh_token"),
                ("refresh_token", refreshToken),
            ]
        )
    }

    /// Builds the `URLRequest` for `POST /oauth/revoke`.
    public func makeRevokeRequest(token: String) throws -> URLRequest {
        var request = try makeFormPostRequest(
            path: "/oauth/revoke",
            parameters: [
                ("client_id", clientID),
                ("client_secret", clientSecret),
                ("token", token),
            ]
        )
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        return request
    }

    /// Exchanges an authorization code and `PKCE` pair for an `OAuthToken`.
    @concurrent
    public func exchangeCode(_ code: String, pkce: PKCE) async throws -> OAuthToken {
        try await exchangeCode(code, codeVerifier: pkce.codeVerifier)
    }

    /// Exchanges an authorization code and PKCE `code_verifier` for an `OAuthToken`.
    @concurrent
    public func exchangeCode(_ code: String, codeVerifier: String) async throws -> OAuthToken {
        let request = try makeTokenRequest(code: code, codeVerifier: codeVerifier)
        let (data, response) = try await session.data(for: request)
        try validateOAuthResponse(data: data, response: response)
        return try Coding.makeDecoder().decode(OAuthToken.self, from: data)
    }

    /// Refreshes an expired access token using a refresh token.
    @concurrent
    public func refreshAccessToken(using refreshToken: String) async throws -> OAuthToken {
        let request = try makeRefreshRequest(refreshToken: refreshToken)
        let (data, response) = try await session.data(for: request)
        try validateOAuthResponse(data: data, response: response)
        return try Coding.makeDecoder().decode(OAuthToken.self, from: data)
    }

    /// Revokes an active access token via `POST /oauth/revoke`.
    @concurrent
    public func revokeToken(_ token: String) async throws {
        let request = try makeRevokeRequest(token: token)
        let (data, response) = try await session.data(for: request)
        try validateOAuthResponse(data: data, response: response)
    }

    // MARK: - Private Helpers

    private func makeFormPostRequest(path: String, parameters: [(String, String)]) throws -> URLRequest {
        guard var components = URLComponents(url: baseURL, resolvingAgainstBaseURL: false) else {
            throw VRoidHubError.invalidURL(baseURL.absoluteString)
        }
        let basePath = components.percentEncodedPath
        let trimmedBase = basePath.hasSuffix("/") ? String(basePath.dropLast()) : basePath
        components.percentEncodedPath = trimmedBase + path
        guard let url = components.url else {
            throw VRoidHubError.invalidURL(path)
        }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue(apiVersion, forHTTPHeaderField: "X-Api-Version")
        request.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")
        request.httpBody = Data(Self.formURLEncoded(parameters).utf8)
        return request
    }

    private func validateOAuthResponse(data: Data, response: URLResponse) throws {
        guard let httpResponse = response as? HTTPURLResponse else {
            throw VRoidHubError.invalidResponse
        }
        guard (200..<300).contains(httpResponse.statusCode) else {
            if httpResponse.statusCode == 429 {
                let retryAfter = httpResponse.value(forHTTPHeaderField: "Retry-After").flatMap(TimeInterval.init)
                throw VRoidHubError.rateLimited(retryAfter: retryAfter)
            }
            if let oauthError = try? Coding.makeDecoder().decode(OAuthErrorResponse.self, from: data) {
                throw VRoidHubError.oauthError(statusCode: httpResponse.statusCode, payload: oauthError)
            }
            throw VRoidHubError.httpError(
                statusCode: httpResponse.statusCode,
                body: String(data: data, encoding: .utf8)
            )
        }
    }

    private static let formAllowedCharacters = CharacterSet(
        charactersIn: "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-._~"
    )

    static func formURLEncoded(_ parameters: [(String, String)]) -> String {
        parameters.map { key, value in
            let encodedKey = key.addingPercentEncoding(withAllowedCharacters: formAllowedCharacters) ?? key
            let encodedValue = value.addingPercentEncoding(withAllowedCharacters: formAllowedCharacters) ?? value
            return "\(encodedKey)=\(encodedValue)"
        }.joined(separator: "&")
    }
}

#if !canImport(CryptoKit)
/// Minimal FIPS 180-4 SHA-256 fallback for non-Apple platforms without CryptoKit.
private enum PureSHA256 {
    private static let k: [UInt32] = [
        0x428a2f98, 0x71374491, 0xb5c0fbcf, 0xe9b5dba5, 0x3956c25b, 0x59f111f1, 0x923f82a4, 0xab1c5ed5,
        0xd807aa98, 0x12835b01, 0x243185be, 0x550c7dc3, 0x72be5d74, 0x80deb1fe, 0x9bdc06a7, 0xc19bf174,
        0xe49b69c1, 0xefbe4786, 0x0fc19dc6, 0x240ca1cc, 0x2de92c6f, 0x4a7484aa, 0x5cb0a9dc, 0x76f988da,
        0x983e5152, 0xa831c66d, 0xb00327c8, 0xbf597fc7, 0xc6e00bf3, 0xd5a79147, 0x06ca6351, 0x14292967,
        0x27b70a85, 0x2e1b2138, 0x4d2c6dfc, 0x53380d13, 0x650a7354, 0x766a0abb, 0x81c2c92e, 0x92722c85,
        0xa2bfe8a1, 0xa81a664b, 0xc24b8b70, 0xc76c51a3, 0xd192e819, 0xd6990624, 0xf40e3585, 0x106aa070,
        0x19a4c116, 0x1e376c08, 0x2748774c, 0x34b0bcb5, 0x391c0cb3, 0x4ed8aa4a, 0x5b9cca4f, 0x682e6ff3,
        0x748f82ee, 0x78a5636f, 0x84c87814, 0x8cc70208, 0x90befffa, 0xa4506ceb, 0xbef9a3f7, 0xc67178f2,
    ]

    static func hash(_ data: Data) -> Data {
        var message = [UInt8](data)
        let bitLength = UInt64(message.count) * 8
        message.append(0x80)
        while (message.count % 64) != 56 {
            message.append(0x00)
        }
        for shift in stride(from: 56, through: 0, by: -8) {
            message.append(UInt8((bitLength >> shift) & 0xff))
        }

        var h: [UInt32] = [
            0x6a09e667, 0xbb67ae85, 0x3c6ef372, 0xa54ff53a,
            0x510e527f, 0x9b05688c, 0x1f83d9ab, 0x5be0cd19,
        ]

        var w = [UInt32](repeating: 0, count: 64)
        for chunkStart in stride(from: 0, to: message.count, by: 64) {
            for i in 0..<16 {
                let offset = chunkStart + i * 4
                w[i] = (UInt32(message[offset]) << 24)
                    | (UInt32(message[offset + 1]) << 16)
                    | (UInt32(message[offset + 2]) << 8)
                    | UInt32(message[offset + 3])
            }
            for i in 16..<64 {
                let s0 = rightRotate(w[i - 15], by: 7) ^ rightRotate(w[i - 15], by: 18) ^ (w[i - 15] >> 3)
                let s1 = rightRotate(w[i - 2], by: 17) ^ rightRotate(w[i - 2], by: 19) ^ (w[i - 2] >> 10)
                w[i] = w[i - 16] &+ s0 &+ w[i - 7] &+ s1
            }

            var a = h[0], b = h[1], c = h[2], d = h[3]
            var e = h[4], f = h[5], g = h[6], hh = h[7]

            for i in 0..<64 {
                let s1 = rightRotate(e, by: 6) ^ rightRotate(e, by: 11) ^ rightRotate(e, by: 25)
                let ch = (e & f) ^ ((~e) & g)
                let temp1 = hh &+ s1 &+ ch &+ k[i] &+ w[i]
                let s0 = rightRotate(a, by: 2) ^ rightRotate(a, by: 13) ^ rightRotate(a, by: 22)
                let maj = (a & b) ^ (a & c) ^ (b & c)
                let temp2 = s0 &+ maj

                hh = g
                g = f
                f = e
                e = d &+ temp1
                d = c
                c = b
                b = a
                a = temp1 &+ temp2
            }

            h[0] = h[0] &+ a
            h[1] = h[1] &+ b
            h[2] = h[2] &+ c
            h[3] = h[3] &+ d
            h[4] = h[4] &+ e
            h[5] = h[5] &+ f
            h[6] = h[6] &+ g
            h[7] = h[7] &+ hh
        }

        var output = Data(capacity: 32)
        for word in h {
            output.append(UInt8((word >> 24) & 0xff))
            output.append(UInt8((word >> 16) & 0xff))
            output.append(UInt8((word >> 8) & 0xff))
            output.append(UInt8(word & 0xff))
        }
        return output
    }

    private static func rightRotate(_ value: UInt32, by bits: UInt32) -> UInt32 {
        (value >> bits) | (value << (32 - bits))
    }
}
#endif
