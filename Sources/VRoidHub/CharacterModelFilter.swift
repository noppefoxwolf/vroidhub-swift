import Foundation

/// Publication visibility filter for `GET /api/account/character_models`.
public enum Publication: String, Codable, Sendable, Hashable, CaseIterable {
    case published
    case `private`
    case all
}

/// Sort order for `GET /api/search/character_models`.
public enum CharacterModelSort: String, Codable, Sendable, Hashable, CaseIterable {
    /// Relevance order (`_score`).
    case score = "_score"
    /// Most recently published first (`first_published_at`).
    case firstPublishedAt = "first_published_at"
}

/// BOOTH item part category used in responses and `/api/hearts` / `/api/search/character_models` filters.
public struct BoothPartCategory: RawRepresentable, Codable, Sendable, Hashable {
    public let rawValue: String

    public init(rawValue: String) {
        self.rawValue = rawValue
    }

    public static let body = Self(rawValue: "body")
    public static let hair = Self(rawValue: "hair")
    public static let face = Self(rawValue: "face")
    public static let cloth = Self(rawValue: "cloth")
    public static let accessory = Self(rawValue: "accessory")
}

/// Modification permission query parameter for `/api/hearts` and `/api/search/character_models`.
public enum ModificationFilter: String, Codable, Sendable, Hashable, CaseIterable {
    case `default`
    case disallow
    case allow = "allow_modification"
}

/// Filter options shared by `GET /api/hearts` and `GET /api/search/character_models`.
public struct CharacterModelFilter: Sendable, Hashable {
    public var isDownloadable: Bool?
    public var characterizationAllowedUser: CharacterizationAllowedUser?
    public var violentExpression: LicensePermission?
    public var sexualExpression: LicensePermission?
    public var corporateCommercialUse: LicensePermission?
    public var personalCommercialUse: PersonalCommercialUse?
    public var politicalOrReligiousUsage: LicensePermission?
    public var antisocialOrHateUsage: LicensePermission?
    public var modification: ModificationFilter?
    public var redistribution: LicensePermission?
    public var credit: CreditRequirement?
    public var hasBoothItems: Bool?
    public var boothPartCategories: [BoothPartCategory]

    public init(
        isDownloadable: Bool? = nil,
        characterizationAllowedUser: CharacterizationAllowedUser? = nil,
        violentExpression: LicensePermission? = nil,
        sexualExpression: LicensePermission? = nil,
        corporateCommercialUse: LicensePermission? = nil,
        personalCommercialUse: PersonalCommercialUse? = nil,
        politicalOrReligiousUsage: LicensePermission? = nil,
        antisocialOrHateUsage: LicensePermission? = nil,
        modification: ModificationFilter? = nil,
        redistribution: LicensePermission? = nil,
        credit: CreditRequirement? = nil,
        hasBoothItems: Bool? = nil,
        boothPartCategories: [BoothPartCategory] = []
    ) {
        self.isDownloadable = isDownloadable
        self.characterizationAllowedUser = characterizationAllowedUser
        self.violentExpression = violentExpression
        self.sexualExpression = sexualExpression
        self.corporateCommercialUse = corporateCommercialUse
        self.personalCommercialUse = personalCommercialUse
        self.politicalOrReligiousUsage = politicalOrReligiousUsage
        self.antisocialOrHateUsage = antisocialOrHateUsage
        self.modification = modification
        self.redistribution = redistribution
        self.credit = credit
        self.hasBoothItems = hasBoothItems
        self.boothPartCategories = boothPartCategories
    }

    var queryItems: [URLQueryItem] {
        var items: [URLQueryItem] = []
        if let isDownloadable {
            items.append(URLQueryItem(name: "is_downloadable", value: isDownloadable ? "true" : "false"))
        }
        if let characterizationAllowedUser {
            items.append(URLQueryItem(name: "characterization_allowed_user", value: characterizationAllowedUser.rawValue))
        }
        if let violentExpression {
            items.append(URLQueryItem(name: "violent_expression", value: violentExpression.rawValue))
        }
        if let sexualExpression {
            items.append(URLQueryItem(name: "sexual_expression", value: sexualExpression.rawValue))
        }
        if let corporateCommercialUse {
            items.append(URLQueryItem(name: "corporate_commercial_use", value: corporateCommercialUse.rawValue))
        }
        if let personalCommercialUse {
            items.append(URLQueryItem(name: "personal_commercial_use", value: personalCommercialUse.rawValue))
        }
        if let politicalOrReligiousUsage {
            items.append(URLQueryItem(name: "political_or_religious_usage", value: politicalOrReligiousUsage.rawValue))
        }
        if let antisocialOrHateUsage {
            items.append(URLQueryItem(name: "antisocial_or_hate_usage", value: antisocialOrHateUsage.rawValue))
        }
        if let modification {
            items.append(URLQueryItem(name: "modification", value: modification.rawValue))
        }
        if let redistribution {
            items.append(URLQueryItem(name: "redistribution", value: redistribution.rawValue))
        }
        if let credit {
            items.append(URLQueryItem(name: "credit", value: credit.rawValue))
        }
        if let hasBoothItems {
            items.append(URLQueryItem(name: "has_booth_items", value: hasBoothItems ? "true" : "false"))
        }
        for category in boothPartCategories {
            items.append(URLQueryItem(name: "booth_part_categories[]", value: category.rawValue))
        }
        return items
    }
}
