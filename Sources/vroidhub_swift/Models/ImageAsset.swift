import Foundation

/// Image asset metadata (`ImageSerializer`).
public struct ImageAsset: Codable, Sendable, Equatable {
    public let url: URL
    public let url2x: URL?
    public let width: Int
    public let height: Int

    public init(url: URL, url2x: URL? = nil, width: Int, height: Int) {
        self.url = url
        self.url2x = url2x
        self.width = width
        self.height = height
    }
}

/// Portrait image variants for a character model (`PortraitImageSerializer`).
public struct PortraitImage: Codable, Sendable, Equatable {
    public let isDefaultImage: Bool
    public let original: ImageAsset
    public let w600: ImageAsset
    public let w300: ImageAsset
    public let sq600: ImageAsset
    public let sq300: ImageAsset
    public let sq150: ImageAsset

    enum CodingKeys: String, CodingKey {
        case isDefaultImage = "is_default_image"
        case original
        case w600
        case w300
        case sq600
        case sq300
        case sq150
    }

    public init(
        isDefaultImage: Bool,
        original: ImageAsset,
        w600: ImageAsset,
        w300: ImageAsset,
        sq600: ImageAsset,
        sq300: ImageAsset,
        sq150: ImageAsset
    ) {
        self.isDefaultImage = isDefaultImage
        self.original = original
        self.w600 = w600
        self.w300 = w300
        self.sq600 = sq600
        self.sq300 = sq300
        self.sq150 = sq150
    }
}

/// Full-body image variants for a character model (`FullBodyImageSerializer`).
public struct FullBodyImage: Codable, Sendable, Equatable {
    public let isDefaultImage: Bool
    public let original: ImageAsset
    public let w600: ImageAsset
    public let w300: ImageAsset

    enum CodingKeys: String, CodingKey {
        case isDefaultImage = "is_default_image"
        case original
        case w600
        case w300
    }

    public init(
        isDefaultImage: Bool,
        original: ImageAsset,
        w600: ImageAsset,
        w300: ImageAsset
    ) {
        self.isDefaultImage = isDefaultImage
        self.original = original
        self.w600 = w600
        self.w300 = w300
    }
}
