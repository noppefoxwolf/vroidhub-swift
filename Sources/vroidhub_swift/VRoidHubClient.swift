import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

/// High-level async client for the VRoid Hub REST API (v11).
public struct VRoidHubClient: Sendable {
    public static let defaultBaseURL = URL(string: "https://hub.vroid.com")!
    public static let defaultAPIVersion = "11"

    public let accessToken: String
    public let baseURL: URL
    public let apiVersion: String
    public let session: URLSession

    public init(
        accessToken: String,
        baseURL: URL = defaultBaseURL,
        apiVersion: String = defaultAPIVersion,
        session: URLSession = .shared
    ) {
        self.accessToken = accessToken
        self.baseURL = baseURL
        self.apiVersion = apiVersion
        self.session = session
    }

    /// Builds a signed `URLRequest` for any `VRoidHubEndpoint`.
    public func makeURLRequest(for endpoint: VRoidHubEndpoint) throws -> URLRequest {
        try endpoint.makeURLRequest(
            baseURL: baseURL,
            apiVersion: apiVersion,
            accessToken: accessToken
        )
    }

    // MARK: - Account & Character Models

    /// Fetches the authenticated user's account information (`GET /api/account`).
    public func account() async throws -> APIResponse<CurrentUser> {
        try await send(.account)
    }

    /// Fetches character models uploaded by the authenticated user (`GET /api/account/character_models`).
    public func accountCharacterModels(
        maxID: String? = nil,
        count: Int? = nil,
        publication: Publication? = nil
    ) async throws -> APIResponse<[CharacterModel]> {
        try await send(.accountCharacterModels(maxID: maxID, count: count, publication: publication))
    }

    /// Fetches available character models hearted by the authenticated user (`GET /api/hearts`).
    public func hearts(
        applicationID: String,
        maxID: String? = nil,
        count: Int? = nil,
        filter: CharacterModelFilter = .init()
    ) async throws -> APIResponse<[CharacterModel]> {
        try await send(.hearts(applicationID: applicationID, maxID: maxID, count: count, filter: filter))
    }

    /// Fetches VRoid Hub staff-recommended character models (`GET /api/staff_picks`).
    public func staffPicks(
        maxID: String? = nil,
        count: Int? = nil
    ) async throws -> APIResponse<[CharacterModel]> {
        try await send(.staffPicks(maxID: maxID, count: count))
    }

    /// Searches character models across VRoid Hub (`GET /api/search/character_models`).
    public func searchCharacterModels(
        keyword: String,
        searchAfter: [String] = [],
        count: Int? = nil,
        sort: CharacterModelSort? = nil,
        filter: CharacterModelFilter = .init()
    ) async throws -> APIResponse<[CharacterModel]> {
        try await send(
            .searchCharacterModels(
                keyword: keyword,
                searchAfter: searchAfter,
                count: count,
                sort: sort,
                filter: filter
            )
        )
    }

    /// Fetches detailed information for a single character model (`GET /api/character_models/{id}`).
    public func characterModel(id: String) async throws -> APIResponse<CharacterModelDetail> {
        try await send(.characterModel(id: id))
    }

    /// Fetches the next page for a paginated response using `_links.next.href`.
    /// Returns `nil` when `response.nextHref` is `nil`.
    public func nextPage<Payload: Decodable & Sendable>(
        after response: APIResponse<Payload>
    ) async throws -> APIResponse<Payload>? {
        guard let href = response.nextHref else {
            return nil
        }
        return try await send(.rawPath(href))
    }

    // MARK: - Download Licenses & VRM Download

    /// Issues a download license for a character model (`POST /api/download_licenses`).
    public func createDownloadLicense(characterModelID: String) async throws -> APIResponse<DownloadLicense> {
        try await send(.createDownloadLicense(characterModelID: characterModelID))
    }

    /// Issues a multiplay download license usable by non-issuers (`POST /api/download_licenses/multiplay`).
    public func createMultiplayDownloadLicense(characterModelID: String) async throws -> APIResponse<DownloadLicense> {
        try await send(.createMultiplayDownloadLicense(characterModelID: characterModelID))
    }

    /// Fetches an existing download license (`GET /api/download_licenses/{id}`).
    public func downloadLicense(id: String) async throws -> APIResponse<DownloadLicense> {
        try await send(.downloadLicense(id: id))
    }

    /// Invalidates a download license (`DELETE /api/download_licenses/{id}`).
    public func deleteDownloadLicense(id: String) async throws -> APIResponse<EmptyData> {
        try await send(.deleteDownloadLicense(id: id))
    }

    /// Resolves the presigned AWS S3 download URL (`302 Location`) for a download license
    /// (`GET /api/download_licenses/{id}/download`).
    public func downloadURL(licenseID: String) async throws -> URL {
        let request = try makeURLRequest(for: .downloadLicenseFile(id: licenseID))
        let delegate = RedirectBlocker()
        let (data, response) = try await session.data(for: request, delegate: delegate)

        guard let httpResponse = response as? HTTPURLResponse else {
            throw VRoidHubError.invalidResponse
        }

        if (300..<400).contains(httpResponse.statusCode) {
            guard let location = httpResponse.value(forHTTPHeaderField: "Location"),
                  let presignedURL = URL(string: location) else {
                throw VRoidHubError.missingRedirectLocation(statusCode: httpResponse.statusCode)
            }
            return presignedURL
        }

        try throwError(for: httpResponse, data: data)
        throw VRoidHubError.missingRedirectLocation(statusCode: httpResponse.statusCode)
    }

    /// Downloads the raw VRM binary data for a download license.
    ///
    /// Resolves the `302` presigned S3 URL first, then fetches the binary without forwarding
    /// the VRoid Hub `Authorization` or `X-Api-Version` headers.
    public func downloadCharacterModel(licenseID: String) async throws -> Data {
        let presignedURL = try await downloadURL(licenseID: licenseID)
        var request = URLRequest(url: presignedURL)
        request.httpMethod = "GET"
        let (data, response) = try await session.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse else {
            throw VRoidHubError.invalidResponse
        }
        guard (200..<300).contains(httpResponse.statusCode) else {
            throw VRoidHubError.httpError(
                statusCode: httpResponse.statusCode,
                body: String(data: data, encoding: .utf8)
            )
        }
        return data
    }

    // MARK: - Low-Level Request Execution

    /// Executes an arbitrary `VRoidHubEndpoint` and decodes its `APIResponse<Payload>`.
    public func send<Payload: Decodable & Sendable>(
        _ endpoint: VRoidHubEndpoint
    ) async throws -> APIResponse<Payload> {
        let request = try makeURLRequest(for: endpoint)
        let (data, response) = try await session.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse else {
            throw VRoidHubError.invalidResponse
        }
        guard (200..<300).contains(httpResponse.statusCode) else {
            try throwError(for: httpResponse, data: data)
            throw VRoidHubError.httpError(
                statusCode: httpResponse.statusCode,
                body: String(data: data, encoding: .utf8)
            )
        }

        return try VRoidHubCoding.makeDecoder().decode(APIResponse<Payload>.self, from: data)
    }

    private func throwError(for httpResponse: HTTPURLResponse, data: Data) throws {
        if httpResponse.statusCode == 429 {
            throw VRoidHubError.rateLimited
        }
        let decoder = VRoidHubCoding.makeDecoder()
        if let envelope = try? decoder.decode(ErrorEnvelope.self, from: data),
           let error = envelope.error,
           (error.code != nil || error.message != nil) {
            throw VRoidHubError.apiError(statusCode: httpResponse.statusCode, payload: error)
        }
        if let oauthError = try? decoder.decode(OAuthErrorResponse.self, from: data) {
            throw VRoidHubError.oauthError(statusCode: httpResponse.statusCode, payload: oauthError)
        }
        throw VRoidHubError.httpError(
            statusCode: httpResponse.statusCode,
            body: String(data: data, encoding: .utf8)
        )
    }
}

private struct ErrorEnvelope: Decodable {
    let error: APIErrorPayload?
}

/// Prevents `URLSession` from automatically following the `302` redirect to S3 so we can
/// inspect the `Location` header and download without leaking `Authorization` headers.
private final class RedirectBlocker: NSObject, URLSessionTaskDelegate, Sendable {
    func urlSession(
        _ session: URLSession,
        task: URLSessionTask,
        willPerformHTTPRedirection response: HTTPURLResponse,
        newRequest request: URLRequest,
        completionHandler: @escaping (URLRequest?) -> Void
    ) {
        completionHandler(nil)
    }
}
