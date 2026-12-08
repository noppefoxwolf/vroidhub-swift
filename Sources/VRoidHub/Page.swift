import Foundation

/// Standard envelope returned by VRoid Hub REST API endpoints.
public struct APIResponse<Payload: Decodable & Sendable>: Decodable, Sendable {
    public let data: Payload
    public let error: APIErrorPayload?
    public let links: APILinks?
    public let rand: String?

    enum CodingKeys: String, CodingKey {
        case data
        case error
        case links = "_links"
        case rand
    }

    public init(
        data: Payload,
        error: APIErrorPayload? = nil,
        links: APILinks? = nil,
        rand: String? = nil
    ) {
        self.data = data
        self.error = error
        self.links = links
        self.rand = rand
    }

    /// The relative or absolute URL string for the next page, if available.
    ///
    /// Per the VRoid Hub API specification, always check the presence of `_links.next.href`
    /// rather than comparing `data.count` against `count` to determine if more pages exist.
    public var nextHref: String? {
        links?.next?.href
    }

    /// Whether another page of results is available.
    public var hasNextPage: Bool {
        nextHref != nil
    }
}

extension APIResponse: Encodable where Payload: Encodable {}
extension APIResponse: Equatable where Payload: Equatable {}
extension APIResponse: Hashable where Payload: Hashable {}

/// A paginated slice of results returned by VRoid Hub list and search endpoints.
public struct Page<Element: Codable & Sendable>: Codable, Sendable {
    public let items: [Element]
    public let nextHref: String?
    public let rand: String?

    public init(items: [Element], nextHref: String? = nil, rand: String? = nil) {
        self.items = items
        self.nextHref = nextHref
        self.rand = rand
    }

    init(response: APIResponse<[Element]>) {
        self.items = response.data
        self.nextHref = response.nextHref
        self.rand = response.rand
    }

    /// Whether another page of results is available.
    public var hasNextPage: Bool {
        nextHref != nil
    }

    /// Extracts the `max_id` query value from `nextHref` if present.
    public var nextMaxID: String? {
        guard let href = nextHref,
              let components = URLComponents(string: href) else {
            return nil
        }
        return components.queryItems?.first(where: { $0.name == "max_id" })?.value
    }

    /// Extracts the `search_after[]` query values from `nextHref` if present.
    public var nextSearchAfter: [String]? {
        guard let href = nextHref,
              let components = URLComponents(string: href),
              let items = components.queryItems else {
            return nil
        }
        let values = items
            .filter { $0.name == "search_after[]" }
            .compactMap(\.value)
        return values.isEmpty ? nil : values
    }
}

extension Page: Equatable where Element: Equatable {}
extension Page: Hashable where Element: Hashable {}

/// Hypermedia links included in a VRoid Hub API response.
public struct APILinks: Codable, Sendable, Hashable {
    public let next: APILink?

    public init(next: APILink? = nil) {
        self.next = next
    }
}

/// A single hypermedia link entry.
public struct APILink: Codable, Sendable, Hashable {
    public let href: String

    public init(href: String) {
        self.href = href
    }
}
