import Foundation

// MARK: - Open Enums for License & Permissions

/// Standard allow/disallow license permission value.
public struct LicensePermission: RawRepresentable, Codable, Sendable, Hashable {
    public let rawValue: String

    public init(rawValue: String) {
        self.rawValue = rawValue
    }

    public static let `default` = Self(rawValue: "default")
    public static let disallow = Self(rawValue: "disallow")
    public static let allow = Self(rawValue: "allow")
}

/// Credit attribution requirement in a character model license.
public struct CreditRequirement: RawRepresentable, Codable, Sendable, Hashable {
    public let rawValue: String

    public init(rawValue: String) {
        self.rawValue = rawValue
    }

    public static let `default` = Self(rawValue: "default")
    public static let necessary = Self(rawValue: "necessary")
    public static let unnecessary = Self(rawValue: "unnecessary")
}

/// Who is allowed to give personality/characterization to the model.
public struct CharacterizationAllowedUser: RawRepresentable, Codable, Sendable, Hashable {
    public let rawValue: String

    public init(rawValue: String) {
        self.rawValue = rawValue
    }

    public static let `default` = Self(rawValue: "default")
    public static let author = Self(rawValue: "author")
    public static let everyone = Self(rawValue: "everyone")
}

/// Personal commercial use allowance.
public struct PersonalCommercialUse: RawRepresentable, Codable, Sendable, Hashable {
    public let rawValue: String

    public init(rawValue: String) {
        self.rawValue = rawValue
    }

    public static let `default` = Self(rawValue: "default")
    public static let disallow = Self(rawValue: "disallow")
    public static let profit = Self(rawValue: "profit")
    public static let nonprofit = Self(rawValue: "nonprofit")
}

/// Usage conditions attached to a character model (`CharacterModelLicenseSerializer` / `VendorSpecifiedLicenseSerializer`).
public struct CharacterModelLicense: Codable, Sendable, Hashable {
    public let modification: LicensePermission
    public let redistribution: LicensePermission
    public let credit: CreditRequirement
    public let characterizationAllowedUser: CharacterizationAllowedUser
    public let sexualExpression: LicensePermission
    public let violentExpression: LicensePermission
    public let corporateCommercialUse: LicensePermission
    public let personalCommercialUse: PersonalCommercialUse

    enum CodingKeys: String, CodingKey {
        case modification
        case redistribution
        case credit
        case characterizationAllowedUser = "characterization_allowed_user"
        case sexualExpression = "sexual_expression"
        case violentExpression = "violent_expression"
        case corporateCommercialUse = "corporate_commercial_use"
        case personalCommercialUse = "personal_commercial_use"
    }

    public init(
        modification: LicensePermission,
        redistribution: LicensePermission,
        credit: CreditRequirement,
        characterizationAllowedUser: CharacterizationAllowedUser,
        sexualExpression: LicensePermission,
        violentExpression: LicensePermission,
        corporateCommercialUse: LicensePermission,
        personalCommercialUse: PersonalCommercialUse
    ) {
        self.modification = modification
        self.redistribution = redistribution
        self.credit = credit
        self.characterizationAllowedUser = characterizationAllowedUser
        self.sexualExpression = sexualExpression
        self.violentExpression = violentExpression
        self.corporateCommercialUse = corporateCommercialUse
        self.personalCommercialUse = personalCommercialUse
    }
}

// MARK: - Supporting Types

/// Tag metadata (`TagSerializer`).
public struct Tag: Codable, Sendable, Hashable, Identifiable {
    public var id: String { name }

    public let name: String
    public let locale: String?
    public let enName: String?
    public let jaName: String?

    enum CodingKeys: String, CodingKey {
        case name
        case locale
        case enName = "en_name"
        case jaName = "ja_name"
    }

    public init(name: String, locale: String? = nil, enName: String? = nil, jaName: String? = nil) {
        self.name = name
        self.locale = locale
        self.enName = enName
        self.jaName = jaName
    }
}

/// Age restriction flags (`AgeLimitSerializer`).
public struct AgeLimit: Codable, Sendable, Hashable {
    public let isR18: Bool
    public let isR15: Bool
    public let isAdult: Bool

    enum CodingKeys: String, CodingKey {
        case isR18 = "is_r18"
        case isR15 = "is_r15"
        case isAdult = "is_adult"
    }

    public init(isR18: Bool, isR15: Bool, isAdult: Bool) {
        self.isR18 = isR18
        self.isR15 = isR15
        self.isAdult = isAdult
    }
}

/// Rich text segment (`TextFragmentSerializer`).
public struct TextFragment: Codable, Sendable, Hashable {
    public struct Kind: RawRepresentable, Codable, Sendable, Hashable {
        public let rawValue: String

        public init(rawValue: String) {
            self.rawValue = rawValue
        }

        public static let plain = Self(rawValue: "plain")
        public static let url = Self(rawValue: "url")
        public static let tag = Self(rawValue: "tag")
    }

    public let type: Kind
    public let body: String
    public let normalizedBody: String

    enum CodingKeys: String, CodingKey {
        case type
        case body
        case normalizedBody = "normalized_body"
    }

    public init(type: Kind, body: String, normalizedBody: String) {
        self.type = type
        self.body = body
        self.normalizedBody = normalizedBody
    }
}

/// BOOTH item associated with a character model (`CharacterModelBoothItemSerializer`).
public struct CharacterModelBoothItem: Codable, Sendable, Hashable {
    public let boothItemID: Int
    public let partCategory: BoothPartCategory?

    enum CodingKeys: String, CodingKey {
        case boothItemID = "booth_item_id"
        case partCategory = "part_category"
    }

    public init(boothItemID: Int, partCategory: BoothPartCategory? = nil) {
        self.boothItemID = boothItemID
        self.partCategory = partCategory
    }
}

// MARK: - VRoidCharacter & CharacterModel

/// Character metadata owning one or more character models (`CharacterSerializer`).
///
/// Named `VRoidCharacter` to avoid shadowing `Swift.Character`.
public struct VRoidCharacter: Codable, Sendable, Hashable, Identifiable {
    public let user: User
    public let id: String
    public let name: String
    public let isPrivate: Bool
    public let createdAt: Date
    public let publishedAt: Date?

    enum CodingKeys: String, CodingKey {
        case user
        case id
        case name
        case isPrivate = "is_private"
        case createdAt = "created_at"
        case publishedAt = "published_at"
    }

    public init(
        user: User,
        id: String,
        name: String,
        isPrivate: Bool,
        createdAt: Date,
        publishedAt: Date? = nil
    ) {
        self.user = user
        self.id = id
        self.name = name
        self.isPrivate = isPrivate
        self.createdAt = createdAt
        self.publishedAt = publishedAt
    }
}

/// Character model summary returned in list and search endpoints (`CharacterModelSerializer`).
public struct CharacterModel: Codable, Sendable, Hashable, Identifiable {
    public let id: String
    public let name: String?
    public let isPrivate: Bool
    public let isDownloadable: Bool
    public let isCommentOff: Bool
    public let isOtherUsersAvailable: Bool
    public let isOtherUsersAllowViewerPreview: Bool
    public let isHearted: Bool
    public let portraitImage: PortraitImage
    public let fullBodyImage: FullBodyImage
    public let license: CharacterModelLicense?
    public let createdAt: Date
    public let heartCount: Int
    public let downloadCount: Int
    public let usageCount: Int
    public let viewCount: Int
    public let publishedAt: Date?
    public let tags: [Tag]
    public let ageLimit: AgeLimit
    public let character: VRoidCharacter
    public let latestCharacterModelVersion: CharacterModelVersion?
    public let characterModelBoothItems: [CharacterModelBoothItem]

    enum CodingKeys: String, CodingKey {
        case id
        case name
        case isPrivate = "is_private"
        case isDownloadable = "is_downloadable"
        case isCommentOff = "is_comment_off"
        case isOtherUsersAvailable = "is_other_users_available"
        case isOtherUsersAllowViewerPreview = "is_other_users_allow_viewer_preview"
        case isHearted = "is_hearted"
        case portraitImage = "portrait_image"
        case fullBodyImage = "full_body_image"
        case license
        case createdAt = "created_at"
        case heartCount = "heart_count"
        case downloadCount = "download_count"
        case usageCount = "usage_count"
        case viewCount = "view_count"
        case publishedAt = "published_at"
        case tags
        case ageLimit = "age_limit"
        case character
        case latestCharacterModelVersion = "latest_character_model_version"
        case characterModelBoothItems = "character_model_booth_items"
    }

    public init(
        id: String,
        name: String? = nil,
        isPrivate: Bool,
        isDownloadable: Bool,
        isCommentOff: Bool,
        isOtherUsersAvailable: Bool,
        isOtherUsersAllowViewerPreview: Bool,
        isHearted: Bool,
        portraitImage: PortraitImage,
        fullBodyImage: FullBodyImage,
        license: CharacterModelLicense? = nil,
        createdAt: Date,
        heartCount: Int,
        downloadCount: Int,
        usageCount: Int,
        viewCount: Int,
        publishedAt: Date? = nil,
        tags: [Tag],
        ageLimit: AgeLimit,
        character: VRoidCharacter,
        latestCharacterModelVersion: CharacterModelVersion? = nil,
        characterModelBoothItems: [CharacterModelBoothItem]
    ) {
        self.id = id
        self.name = name
        self.isPrivate = isPrivate
        self.isDownloadable = isDownloadable
        self.isCommentOff = isCommentOff
        self.isOtherUsersAvailable = isOtherUsersAvailable
        self.isOtherUsersAllowViewerPreview = isOtherUsersAllowViewerPreview
        self.isHearted = isHearted
        self.portraitImage = portraitImage
        self.fullBodyImage = fullBodyImage
        self.license = license
        self.createdAt = createdAt
        self.heartCount = heartCount
        self.downloadCount = downloadCount
        self.usageCount = usageCount
        self.viewCount = viewCount
        self.publishedAt = publishedAt
        self.tags = tags
        self.ageLimit = ageLimit
        self.character = character
        self.latestCharacterModelVersion = latestCharacterModelVersion
        self.characterModelBoothItems = characterModelBoothItems
    }
}

// MARK: - CharacterModelVersion & Attached Items

/// Conversion status of a character model file (`ModelBasisConversionStateSerializer`).
public struct ModelBasisConversionState: Codable, Sendable, Hashable {
    public struct State: RawRepresentable, Codable, Sendable, Hashable {
        public let rawValue: String

        public init(rawValue: String) {
            self.rawValue = rawValue
        }

        public static let pending = Self(rawValue: "pending")
        public static let processing = Self(rawValue: "processing")
        public static let completed = Self(rawValue: "completed")
        public static let failed = Self(rawValue: "failed")
    }

    public let currentState: State

    enum CodingKeys: String, CodingKey {
        case currentState = "current_state"
    }

    public init(currentState: State) {
        self.currentState = currentState
    }
}

/// Coin price metadata for an attached VRoid Mobile item (`AttachedItemCoinSerializer`).
public struct AttachedItemCoin: Codable, Sendable, Hashable {
    public struct CoinType: RawRepresentable, Codable, Sendable, Hashable {
        public let rawValue: String

        public init(rawValue: String) {
            self.rawValue = rawValue
        }

        public static let apple = Self(rawValue: "apple")
        public static let google = Self(rawValue: "google")
    }

    public let coinType: CoinType
    public let price: Int

    enum CodingKeys: String, CodingKey {
        case coinType = "coin_type"
        case price
    }

    public init(coinType: CoinType, price: Int) {
        self.coinType = coinType
        self.price = price
    }
}

/// Category of an item attached via VRoid Mobile.
///
/// Modeled as an open enum (`RawRepresentable`) so newly added server categories decode cleanly.
public struct AttachedItemCategory: RawRepresentable, Codable, Sendable, Hashable {
    public let rawValue: String

    public init(rawValue: String) {
        self.rawValue = rawValue
    }

    public static let skin = Self(rawValue: "skin")
    public static let eyebrow = Self(rawValue: "eyebrow")
    public static let nose = Self(rawValue: "nose")
    public static let mouth = Self(rawValue: "mouth")
    public static let ear = Self(rawValue: "ear")
    public static let faceShape = Self(rawValue: "face_shape")
    public static let lip = Self(rawValue: "lip")
    public static let eyeSurrounding = Self(rawValue: "eye_surrounding")
    public static let eyeline = Self(rawValue: "eyeline")
    public static let eyelash = Self(rawValue: "eyelash")
    public static let iris = Self(rawValue: "iris")
    public static let eyeWhite = Self(rawValue: "eye_white")
    public static let eyeHighlight = Self(rawValue: "eye_highlight")
    public static let baseHair = Self(rawValue: "base_hair")
    public static let allHair = Self(rawValue: "all_hair")
    public static let hairFront = Self(rawValue: "hair_front")
    public static let hairBack = Self(rawValue: "hair_back")
    public static let wholeBody = Self(rawValue: "whole_body")
    public static let head = Self(rawValue: "head")
    public static let neck = Self(rawValue: "neck")
    public static let shoulder = Self(rawValue: "shoulder")
    public static let arm = Self(rawValue: "arm")
    public static let hand = Self(rawValue: "hand")
    public static let chest = Self(rawValue: "chest")
    public static let torso = Self(rawValue: "torso")
    public static let waist = Self(rawValue: "waist")
    public static let leg = Self(rawValue: "leg")
    public static let tops = Self(rawValue: "tops")
    public static let bottoms = Self(rawValue: "bottoms")
    public static let onepiece = Self(rawValue: "onepiece")
    public static let shoes = Self(rawValue: "shoes")
    public static let inner = Self(rawValue: "inner")
    public static let socks = Self(rawValue: "socks")
    public static let neckAccessory = Self(rawValue: "neck_accessory")
    public static let armAccessory = Self(rawValue: "arm_accessory")
    public static let safety = Self(rawValue: "safety")
    public static let cheek = Self(rawValue: "cheek")
}

/// Item metadata attached when uploaded from VRoid Mobile (`AttachedItemSerializer`).
public struct AttachedItem: Codable, Sendable, Hashable, Identifiable {
    public let id: String
    public let itemDisplayName: String
    public let categoryType: AttachedItemCategory
    public let isDownloadable: Bool
    public let isTakeFree: Bool
    public let attachedItemCoins: [AttachedItemCoin]

    enum CodingKeys: String, CodingKey {
        case id
        case itemDisplayName = "item_display_name"
        case categoryType = "category_type"
        case isDownloadable = "downloadable"
        case isTakeFree = "take_free"
        case attachedItemCoins = "attached_item_coins"
    }

    public init(
        id: String,
        itemDisplayName: String,
        categoryType: AttachedItemCategory,
        isDownloadable: Bool,
        isTakeFree: Bool,
        attachedItemCoins: [AttachedItemCoin]
    ) {
        self.id = id
        self.itemDisplayName = itemDisplayName
        self.categoryType = categoryType
        self.isDownloadable = isDownloadable
        self.isTakeFree = isTakeFree
        self.attachedItemCoins = attachedItemCoins
    }
}

/// Avatar file version metadata (`CharacterModelVersionSerializer`).
public struct CharacterModelVersion: Codable, Sendable, Hashable, Identifiable {
    public let id: String
    public let createdAt: Date
    public let specVersion: String?
    public let exporterVersion: String?
    public let triangleCount: Int
    public let meshCount: Int
    public let meshPrimitiveCount: Int
    public let meshPrimitiveMorphCount: Int
    public let materialCount: Int
    public let textureCount: Int
    public let jointCount: Int
    public let isVendorForbiddenUseByOthers: Bool
    public let isVendorProtectedDownload: Bool
    public let isVendorForbiddenOtherUsersPreview: Bool
    public let originalFileSize: Int?
    public let vrmMeta: JSONValue?
    public let originalCompressedFileSize: Int?
    public let conversionState: ModelBasisConversionState?
    public let vendorSpecifiedLicense: CharacterModelLicense?
    public let attachedItems: [AttachedItem]?

    enum CodingKeys: String, CodingKey {
        case id
        case createdAt = "created_at"
        case specVersion = "spec_version"
        case exporterVersion = "exporter_version"
        case triangleCount = "triangle_count"
        case meshCount = "mesh_count"
        case meshPrimitiveCount = "mesh_primitive_count"
        case meshPrimitiveMorphCount = "mesh_primitive_morph_count"
        case materialCount = "material_count"
        case textureCount = "texture_count"
        case jointCount = "joint_count"
        case isVendorForbiddenUseByOthers = "is_vendor_forbidden_use_by_others"
        case isVendorProtectedDownload = "is_vendor_protected_download"
        case isVendorForbiddenOtherUsersPreview = "is_vendor_forbidden_other_users_preview"
        case originalFileSize = "original_file_size"
        case vrmMeta = "vrm_meta"
        case originalCompressedFileSize = "original_compressed_file_size"
        case conversionState = "conversion_state"
        case vendorSpecifiedLicense = "vendor_specified_license"
        case attachedItems = "attached_items"
    }

    public init(
        id: String,
        createdAt: Date,
        specVersion: String? = nil,
        exporterVersion: String? = nil,
        triangleCount: Int,
        meshCount: Int,
        meshPrimitiveCount: Int,
        meshPrimitiveMorphCount: Int,
        materialCount: Int,
        textureCount: Int,
        jointCount: Int,
        isVendorForbiddenUseByOthers: Bool,
        isVendorProtectedDownload: Bool,
        isVendorForbiddenOtherUsersPreview: Bool,
        originalFileSize: Int? = nil,
        vrmMeta: JSONValue? = nil,
        originalCompressedFileSize: Int? = nil,
        conversionState: ModelBasisConversionState? = nil,
        vendorSpecifiedLicense: CharacterModelLicense? = nil,
        attachedItems: [AttachedItem]? = nil
    ) {
        self.id = id
        self.createdAt = createdAt
        self.specVersion = specVersion
        self.exporterVersion = exporterVersion
        self.triangleCount = triangleCount
        self.meshCount = meshCount
        self.meshPrimitiveCount = meshPrimitiveCount
        self.meshPrimitiveMorphCount = meshPrimitiveMorphCount
        self.materialCount = materialCount
        self.textureCount = textureCount
        self.jointCount = jointCount
        self.isVendorForbiddenUseByOthers = isVendorForbiddenUseByOthers
        self.isVendorProtectedDownload = isVendorProtectedDownload
        self.isVendorForbiddenOtherUsersPreview = isVendorForbiddenOtherUsersPreview
        self.originalFileSize = originalFileSize
        self.vrmMeta = vrmMeta
        self.originalCompressedFileSize = originalCompressedFileSize
        self.conversionState = conversionState
        self.vendorSpecifiedLicense = vendorSpecifiedLicense
        self.attachedItems = attachedItems
    }
}

// MARK: - CharacterModelDetail

/// Motion clip associated with a character personality (`MotionSerializer`).
public struct Motion: Codable, Sendable, Hashable {
    public let personalityName: String
    public let name: String
    public let url: URL

    enum CodingKeys: String, CodingKey {
        case personalityName = "personality_name"
        case name
        case url
    }

    public init(personalityName: String, name: String, url: URL) {
        self.personalityName = personalityName
        self.name = name
        self.url = url
    }
}

/// Character personality preset (`PersonalitySerializer`).
public struct Personality: Codable, Sendable, Hashable {
    public let name: String
    public let label: String
    public let labelEn: String
    public let waitingMotion: Motion
    public let appearingMotion: Motion
    public let likedMotion: Motion
    public let otherMotions: [Motion]

    enum CodingKeys: String, CodingKey {
        case name
        case label
        case labelEn = "label_en"
        case waitingMotion = "waiting_motion"
        case appearingMotion = "appearing_motion"
        case likedMotion = "liked_motion"
        case otherMotions = "other_motions"
    }

    public init(
        name: String,
        label: String,
        labelEn: String,
        waitingMotion: Motion,
        appearingMotion: Motion,
        likedMotion: Motion,
        otherMotions: [Motion]
    ) {
        self.name = name
        self.label = label
        self.labelEn = labelEn
        self.waitingMotion = waitingMotion
        self.appearingMotion = appearingMotion
        self.likedMotion = likedMotion
        self.otherMotions = otherMotions
    }
}

/// External website linked to a character (`CharacterWebsiteSerializer`).
public struct CharacterWebsite: Codable, Sendable, Hashable, Identifiable {
    public let id: String
    /// Raw URL string as entered by the creator. Use `resolvedURL` to parse into a `URL`.
    public let url: String
    public let service: String

    public var resolvedURL: URL? {
        URL(string: url)
    }

    public init(id: String, url: String, service: String) {
        self.id = id
        self.url = url
        self.service = service
    }
}

/// Header image of a character profile (`CharacterHeaderSerializer`).
public struct CharacterHeader: Codable, Sendable, Hashable {
    public let original: ImageAsset

    public init(original: ImageAsset) {
        self.original = original
    }
}

/// Icon image of a character profile (`CharacterIconSerializer`).
public struct CharacterIcon: Codable, Sendable, Hashable {
    public let isDefaultImage: Bool
    public let original: ImageAsset

    enum CodingKeys: String, CodingKey {
        case isDefaultImage = "is_default_image"
        case original
    }

    public init(isDefaultImage: Bool, original: ImageAsset) {
        self.isDefaultImage = isDefaultImage
        self.original = original
    }
}

/// Detailed character profile (`CharacterDetailSerializer`).
public struct CharacterDetail: Codable, Sendable, Hashable {
    public let character: VRoidCharacter
    public let userDetail: UserDetail
    public let descriptionFragments: [TextFragment]
    public let websites: [CharacterWebsite]
    public let header: CharacterHeader
    public let icon: CharacterIcon
    public let description: String

    enum CodingKeys: String, CodingKey {
        case character
        case userDetail = "user_detail"
        case descriptionFragments = "description_fragments"
        case websites
        case header
        case icon
        case description
    }

    public init(
        character: VRoidCharacter,
        userDetail: UserDetail,
        descriptionFragments: [TextFragment],
        websites: [CharacterWebsite],
        header: CharacterHeader,
        icon: CharacterIcon,
        description: String
    ) {
        self.character = character
        self.userDetail = userDetail
        self.descriptionFragments = descriptionFragments
        self.websites = websites
        self.header = header
        self.icon = icon
        self.description = description
    }
}

/// Detailed character model payload returned by `GET /api/character_models/{id}` (`CharacterModelDetailSerializer`).
public struct CharacterModelDetail: Codable, Sendable, Hashable, Identifiable {
    public var id: String { characterModel.id }

    public let characterModel: CharacterModel
    public let descriptionFragments: [TextFragment]
    public let replyCount: Int
    public let statusID: String
    public let description: String
    public let ogpImageURL: URL
    public let personality: Personality
    public let characterDetail: CharacterDetail

    enum CodingKeys: String, CodingKey {
        case characterModel = "character_model"
        case descriptionFragments = "description_fragments"
        case replyCount = "reply_count"
        case statusID = "status_id"
        case description
        case ogpImageURL = "ogp_image_url"
        case personality
        case characterDetail = "character_detail"
    }

    public init(
        characterModel: CharacterModel,
        descriptionFragments: [TextFragment],
        replyCount: Int,
        statusID: String,
        description: String,
        ogpImageURL: URL,
        personality: Personality,
        characterDetail: CharacterDetail
    ) {
        self.characterModel = characterModel
        self.descriptionFragments = descriptionFragments
        self.replyCount = replyCount
        self.statusID = statusID
        self.description = description
        self.ogpImageURL = ogpImageURL
        self.personality = personality
        self.characterDetail = characterDetail
    }
}
