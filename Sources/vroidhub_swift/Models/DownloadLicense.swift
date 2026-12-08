import Foundation

/// A temporary license permitting download of a VRM character model (`DownloadLicense`).
public struct DownloadLicense: Codable, Sendable, Equatable, Identifiable {
    public let id: String
    public let characterModelID: String
    public let characterModelVersionID: String
    public let isPublicVisibility: Bool
    public let isPrivateVisibility: Bool
    public let expiresAt: Date

    enum CodingKeys: String, CodingKey {
        case id
        case characterModelID = "character_model_id"
        case characterModelVersionID = "character_model_version_id"
        case isPublicVisibility = "is_public_visibility"
        case isPrivateVisibility = "is_private_visibility"
        case expiresAt = "expires_at"
    }

    public init(
        id: String,
        characterModelID: String,
        characterModelVersionID: String,
        isPublicVisibility: Bool,
        isPrivateVisibility: Bool,
        expiresAt: Date
    ) {
        self.id = id
        self.characterModelID = characterModelID
        self.characterModelVersionID = characterModelVersionID
        self.isPublicVisibility = isPublicVisibility
        self.isPrivateVisibility = isPrivateVisibility
        self.expiresAt = expiresAt
    }
}
