import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

/// Low-level declarative representation of every VRoid Hub REST API endpoint.
public enum Endpoint: Sendable, Hashable {
    /// `GET /api/account`
    case account
    /// `GET /api/account/character_models`
    case accountCharacterModels(maxID: String? = nil, count: Int? = nil, publication: Publication? = nil)
    /// `GET /api/hearts`
    case hearts(applicationID: String, maxID: String? = nil, count: Int? = nil, filter: CharacterModelFilter = .init())
    /// `GET /api/staff_picks`
    case staffPicks(maxID: String? = nil, count: Int? = nil)
    /// `GET /api/search/character_models`
    case searchCharacterModels(
        keyword: String,
        searchAfter: [String] = [],
        count: Int? = nil,
        sort: CharacterModelSort? = nil,
        filter: CharacterModelFilter = .init()
    )
    /// `GET /api/character_models/{id}`
    case characterModel(id: String)
    /// `POST /api/download_licenses`
    case createDownloadLicense(characterModelID: String)
    /// `POST /api/download_licenses/multiplay`
    case createMultiplayDownloadLicense(characterModelID: String)
    /// `GET /api/download_licenses/{id}`
    case downloadLicense(id: String)
    /// `DELETE /api/download_licenses/{id}`
    case deleteDownloadLicense(id: String)
    /// `GET /api/download_licenses/{id}/download`
    case downloadLicenseFile(id: String)
    /// Direct relative or same-origin absolute pagination link (e.g. `_links.next.href`).
    case rawPath(String)

    public var method: String {
        switch self {
        case .account,
             .accountCharacterModels,
             .hearts,
             .staffPicks,
             .searchCharacterModels,
             .characterModel,
             .downloadLicense,
             .downloadLicenseFile,
             .rawPath:
            return "GET"
        case .createDownloadLicense,
             .createMultiplayDownloadLicense:
            return "POST"
        case .deleteDownloadLicense:
            return "DELETE"
        }
    }

    /// Builds a `URLRequest` configured with `X-Api-Version` and optional `Authorization: Bearer` header.
    public func makeURLRequest(
        baseURL: URL = Client.defaultBaseURL,
        apiVersion: String = Client.defaultAPIVersion,
        accessToken: String? = nil
    ) throws -> URLRequest {
        let url: URL
        var bodyData: Data?
        var contentType: String?

        switch self {
        case .rawPath(let href):
            guard !href.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
                  let resolved = URL(string: href, relativeTo: baseURL)?.absoluteURL else {
                throw VRoidHubError.invalidURL(href)
            }
            guard Self.hasSameOrigin(resolved, as: baseURL) else {
                throw VRoidHubError.untrustedOrigin(resolved.absoluteString)
            }
            url = resolved

        case .createDownloadLicense(let characterModelID):
            url = try buildURL(baseURL: baseURL, percentEncodedPath: "/api/download_licenses")
            bodyData = try JSONSerialization.data(withJSONObject: ["character_model_id": characterModelID])
            contentType = "application/json"

        case .createMultiplayDownloadLicense(let characterModelID):
            url = try buildURL(baseURL: baseURL, percentEncodedPath: "/api/download_licenses/multiplay")
            bodyData = try JSONSerialization.data(withJSONObject: ["character_model_id": characterModelID])
            contentType = "application/json"

        case .account:
            url = try buildURL(baseURL: baseURL, percentEncodedPath: "/api/account")

        case .accountCharacterModels(let maxID, let count, let publication):
            var items: [URLQueryItem] = []
            if let maxID {
                items.append(URLQueryItem(name: "max_id", value: maxID))
            }
            if let count {
                items.append(URLQueryItem(name: "count", value: String(count)))
            }
            if let publication {
                items.append(URLQueryItem(name: "publication", value: publication.rawValue))
            }
            url = try buildURL(baseURL: baseURL, percentEncodedPath: "/api/account/character_models", queryItems: items)

        case .hearts(let applicationID, let maxID, let count, let filter):
            var items: [URLQueryItem] = [
                URLQueryItem(name: "application_id", value: applicationID)
            ]
            if let maxID {
                items.append(URLQueryItem(name: "max_id", value: maxID))
            }
            if let count {
                items.append(URLQueryItem(name: "count", value: String(count)))
            }
            items.append(contentsOf: filter.queryItems)
            url = try buildURL(baseURL: baseURL, percentEncodedPath: "/api/hearts", queryItems: items)

        case .staffPicks(let maxID, let count):
            var items: [URLQueryItem] = []
            if let maxID {
                items.append(URLQueryItem(name: "max_id", value: maxID))
            }
            if let count {
                items.append(URLQueryItem(name: "count", value: String(count)))
            }
            url = try buildURL(baseURL: baseURL, percentEncodedPath: "/api/staff_picks", queryItems: items)

        case .searchCharacterModels(let keyword, let searchAfter, let count, let sort, let filter):
            var items: [URLQueryItem] = [
                URLQueryItem(name: "keyword", value: keyword)
            ]
            for cursor in searchAfter {
                items.append(URLQueryItem(name: "search_after[]", value: cursor))
            }
            if let count {
                items.append(URLQueryItem(name: "count", value: String(count)))
            }
            if let sort {
                items.append(URLQueryItem(name: "sort", value: sort.rawValue))
            }
            items.append(contentsOf: filter.queryItems)
            url = try buildURL(baseURL: baseURL, percentEncodedPath: "/api/search/character_models", queryItems: items)

        case .characterModel(let id):
            let encodedID = encodePathSegment(id)
            url = try buildURL(baseURL: baseURL, percentEncodedPath: "/api/character_models/\(encodedID)")

        case .downloadLicense(let id):
            let encodedID = encodePathSegment(id)
            url = try buildURL(baseURL: baseURL, percentEncodedPath: "/api/download_licenses/\(encodedID)")

        case .deleteDownloadLicense(let id):
            let encodedID = encodePathSegment(id)
            url = try buildURL(baseURL: baseURL, percentEncodedPath: "/api/download_licenses/\(encodedID)")

        case .downloadLicenseFile(let id):
            let encodedID = encodePathSegment(id)
            url = try buildURL(baseURL: baseURL, percentEncodedPath: "/api/download_licenses/\(encodedID)/download")
        }

        var request = URLRequest(url: url)
        request.httpMethod = method
        request.setValue(apiVersion, forHTTPHeaderField: "X-Api-Version")
        if let accessToken {
            request.setValue("Bearer \(accessToken)", forHTTPHeaderField: "Authorization")
        }
        if let contentType {
            request.setValue(contentType, forHTTPHeaderField: "Content-Type")
        }
        request.httpBody = bodyData
        return request
    }

    private func buildURL(baseURL: URL, percentEncodedPath: String, queryItems: [URLQueryItem] = []) throws -> URL {
        guard var components = URLComponents(url: baseURL, resolvingAgainstBaseURL: false) else {
            throw VRoidHubError.invalidURL(baseURL.absoluteString)
        }
        let basePath = components.percentEncodedPath
        let trimmedBase = basePath.hasSuffix("/") ? String(basePath.dropLast()) : basePath
        components.percentEncodedPath = trimmedBase + percentEncodedPath
        if !queryItems.isEmpty {
            components.queryItems = queryItems
            components.percentEncodedQuery = components.percentEncodedQuery?.replacingOccurrences(of: "+", with: "%2B")
        }
        guard let url = components.url else {
            throw VRoidHubError.invalidURL(percentEncodedPath)
        }
        return url
    }

    private static let pathSegmentAllowed = CharacterSet(
        charactersIn: "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-._~"
    )

    private func encodePathSegment(_ value: String) -> String {
        value.addingPercentEncoding(withAllowedCharacters: Self.pathSegmentAllowed) ?? value
    }

    private static func hasSameOrigin(_ candidate: URL, as baseURL: URL) -> Bool {
        candidate.scheme?.lowercased() == baseURL.scheme?.lowercased()
            && candidate.host?.lowercased() == baseURL.host?.lowercased()
            && effectivePort(for: candidate) == effectivePort(for: baseURL)
    }

    private static func effectivePort(for url: URL) -> Int? {
        if let port = url.port {
            return port
        }
        switch url.scheme?.lowercased() {
        case "https": return 443
        case "http": return 80
        default: return nil
        }
    }
}
