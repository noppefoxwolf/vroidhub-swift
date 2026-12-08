import Foundation

/// Structured error payload embedded in VRoid Hub API responses.
public struct APIErrorPayload: Codable, Sendable, Equatable {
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
}

/// OAuth 2.0 compliant error response payload.
public struct OAuthErrorResponse: Codable, Sendable, Equatable {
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

/// Errors produced by `VRoidHubClient` and `VRoidHubOAuth`.
public enum VRoidHubError: Error, Sendable, Equatable {
    /// The server returned a non-HTTP response.
    case invalidResponse
    /// Failed to construct a valid request URL.
    case invalidURL(String)
    /// The server returned `429 Too Many Requests` (rate limit exceeded).
    case rateLimited
    /// The VRoid Hub API returned an HTTP error with a parsed error payload.
    case apiError(statusCode: Int, payload: APIErrorPayload)
    /// The OAuth endpoint returned an OAuth 2.0 error payload.
    case oauthError(statusCode: Int, payload: OAuthErrorResponse)
    /// The server returned an unexpected HTTP status code.
    case httpError(statusCode: Int, body: String?)
    /// A redirect (`302`) with a `Location` header was expected for model download but was missing.
    case missingRedirectLocation(statusCode: Int)
}
