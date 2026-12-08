import Foundation

/// Structured error payload embedded in VRoid Hub API responses.
public struct APIErrorPayload: Codable, Sendable, Hashable {
    public let code: String?
    public let message: String?
    public let details: [String: JSONValue]?

    public init(
        code: String? = nil,
        message: String? = nil,
        details: [String: JSONValue]? = nil
    ) {
        self.code = code
        self.message = message
        self.details = details
    }

    var hasContent: Bool {
        if let code, !code.isEmpty { return true }
        if let message, !message.isEmpty { return true }
        if let details, !details.isEmpty { return true }
        return false
    }
}

/// OAuth 2.0 compliant error response payload.
public struct OAuthErrorResponse: Codable, Sendable, Hashable {
    public let error: String
    public let errorDescription: String?

    enum CodingKeys: String, CodingKey {
        case error
        case errorDescription = "error_description"
    }

    public init(error: String, errorDescription: String? = nil) {
        self.error = error
        self.errorDescription = errorDescription
    }
}

/// Errors produced by `Client`, `OAuth`, and `PKCE`.
public enum VRoidHubError: Error, LocalizedError, Sendable, Hashable {
    /// The server returned a non-HTTP response.
    case invalidResponse
    /// Failed to construct a valid request URL.
    case invalidURL(String)
    /// A pagination or raw link resolved to an origin different from `baseURL`.
    case untrustedOrigin(String)
    /// A PKCE `code_verifier` failed RFC 7636 validation (must be 43–128 chars from `[A-Za-z0-9-._~]`).
    case invalidPKCEVerifier
    /// The OAuth callback `state` parameter did not match the expected value.
    case oauthStateMismatch
    /// The OAuth callback URL did not include an authorization `code`.
    case missingAuthorizationCode
    /// The server returned `429 Too Many Requests` (rate limit exceeded).
    case rateLimited(retryAfter: TimeInterval?)
    /// The VRoid Hub API returned an HTTP error with a parsed error payload.
    case apiError(statusCode: Int, payload: APIErrorPayload)
    /// The OAuth endpoint or callback returned an OAuth 2.0 error payload.
    case oauthError(statusCode: Int, payload: OAuthErrorResponse)
    /// The server returned an unexpected HTTP status code.
    case httpError(statusCode: Int, body: String?)
    /// A redirect (`302`) with a `Location` header was expected for model download but was missing.
    case missingRedirectLocation(statusCode: Int)

    public var errorDescription: String? {
        switch self {
        case .invalidResponse:
            return "The server returned an invalid non-HTTP response."
        case .invalidURL(let raw):
            return "Failed to construct a valid URL from '\(raw)'."
        case .untrustedOrigin(let url):
            return "Refused to send credentials to untrusted origin '\(url)'."
        case .invalidPKCEVerifier:
            return "PKCE code_verifier must be 43 to 128 characters using [A-Za-z0-9-._~]."
        case .oauthStateMismatch:
            return "OAuth callback state did not match the expected state."
        case .missingAuthorizationCode:
            return "OAuth callback URL did not contain a 'code' query parameter."
        case .rateLimited(let retryAfter):
            if let retryAfter {
                return "VRoid Hub API rate limit exceeded. Retry after \(Int(retryAfter)) seconds."
            }
            return "VRoid Hub API rate limit exceeded."
        case .apiError(let statusCode, let payload):
            let detail = [payload.code, payload.message].compactMap { $0 }.filter { !$0.isEmpty }.joined(separator: ": ")
            return detail.isEmpty
                ? "VRoid Hub API error (HTTP \(statusCode))."
                : "VRoid Hub API error (HTTP \(statusCode)): \(detail)"
        case .oauthError(let statusCode, let payload):
            if let description = payload.errorDescription, !description.isEmpty {
                return "OAuth error (HTTP \(statusCode)): \(payload.error) (\(description))"
            }
            return "OAuth error (HTTP \(statusCode)): \(payload.error)"
        case .httpError(let statusCode, let body):
            if let body, !body.isEmpty {
                return "Unexpected HTTP \(statusCode): \(body)"
            }
            return "Unexpected HTTP \(statusCode)."
        case .missingRedirectLocation(let statusCode):
            return "Expected a 3xx redirect with a Location header, but received HTTP \(statusCode)."
        }
    }
}
