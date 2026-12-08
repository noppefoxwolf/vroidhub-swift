import Foundation

/// User icon image variants (`UserIconSerializer`).
public struct UserIcon: Codable, Sendable, Hashable {
    public let isDefaultImage: Bool
    public let sq170: ImageAsset
    public let sq50: ImageAsset

    enum CodingKeys: String, CodingKey {
        case isDefaultImage = "is_default_image"
        case sq170
        case sq50
    }

    public init(isDefaultImage: Bool, sq170: ImageAsset, sq50: ImageAsset) {
        self.isDefaultImage = isDefaultImage
        self.sq170 = sq170
        self.sq50 = sq50
    }
}

/// Basic VRoid Hub user profile (`UserSerializer`).
public struct User: Codable, Sendable, Hashable, Identifiable {
    public let id: String
    public let pixivUserID: String
    public let name: String
    public let icon: UserIcon

    enum CodingKeys: String, CodingKey {
        case id
        case pixivUserID = "pixiv_user_id"
        case name
        case icon
    }

    public init(id: String, pixivUserID: String, name: String, icon: UserIcon) {
        self.id = id
        self.pixivUserID = pixivUserID
        self.name = name
        self.icon = icon
    }
}

/// Follow relationship state between the authenticated user and another user (`UserRelationshipSerializer`).
public struct UserRelationship: Codable, Sendable, Hashable {
    public let userID: String
    public let isFollowing: Bool
    public let isFollowed: Bool

    enum CodingKeys: String, CodingKey {
        case userID = "user_id"
        case isFollowing = "is_following"
        case isFollowed = "is_followed"
    }

    public init(userID: String, isFollowing: Bool, isFollowed: Bool) {
        self.userID = userID
        self.isFollowing = isFollowing
        self.isFollowed = isFollowed
    }
}

/// Detailed user profile (`UserDetailSerializer`).
public struct UserDetail: Codable, Sendable, Hashable {
    public let user: User
    public let description: String
    public let descriptionFragments: [TextFragment]
    public let followingCount: Int
    public let followerCount: Int
    public let relationship: UserRelationship?

    enum CodingKeys: String, CodingKey {
        case user
        case description
        case descriptionFragments = "description_fragments"
        case followingCount = "following_count"
        case followerCount = "follower_count"
        case relationship
        // The official TypeScript reference documents this field as `relationShip` (camelCase);
        // keep both keys so decoding succeeds regardless of which casing the server returns.
        case relationShip
    }

    public init(
        user: User,
        description: String,
        descriptionFragments: [TextFragment],
        followingCount: Int,
        followerCount: Int,
        relationship: UserRelationship? = nil
    ) {
        self.user = user
        self.description = description
        self.descriptionFragments = descriptionFragments
        self.followingCount = followingCount
        self.followerCount = followerCount
        self.relationship = relationship
    }

    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.user = try container.decode(User.self, forKey: .user)
        self.description = try container.decode(String.self, forKey: .description)
        self.descriptionFragments = try container.decode([TextFragment].self, forKey: .descriptionFragments)
        self.followingCount = try container.decode(Int.self, forKey: .followingCount)
        self.followerCount = try container.decode(Int.self, forKey: .followerCount)
        self.relationship =
            try container.decodeIfPresent(UserRelationship.self, forKey: .relationship)
            ?? container.decodeIfPresent(UserRelationship.self, forKey: .relationShip)
    }

    public func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(user, forKey: .user)
        try container.encode(description, forKey: .description)
        try container.encode(descriptionFragments, forKey: .descriptionFragments)
        try container.encode(followingCount, forKey: .followingCount)
        try container.encode(followerCount, forKey: .followerCount)
        try container.encodeIfPresent(relationship, forKey: .relationship)
    }
}

/// Authenticated account information returned by `GET /api/account` (`CurrentUserSerializer`).
public struct CurrentUser: Codable, Sendable, Hashable, Identifiable {
    public var id: String { userDetail.user.id }

    public let locale: String
    public let accountSubAvatarID: String?
    public let isPixivStatusComplete: Bool
    public let isShowableOnPixiv: Bool
    public let isDeveloper: Bool
    public let isUserPrivacyPolicyAccepted: Bool
    public let userDetail: UserDetail
    public let ageLimit: AgeLimit

    enum CodingKeys: String, CodingKey {
        case locale
        case accountSubAvatarID = "account_sub_avatar_id"
        case isPixivStatusComplete = "is_pixiv_status_complete"
        case isShowableOnPixiv = "is_showable_on_pixiv"
        case isDeveloper = "is_developer"
        case isUserPrivacyPolicyAccepted = "is_user_privacy_policy_accepted"
        case userDetail = "user_detail"
        case ageLimit = "age_limit"
    }

    public init(
        locale: String,
        accountSubAvatarID: String? = nil,
        isPixivStatusComplete: Bool,
        isShowableOnPixiv: Bool,
        isDeveloper: Bool,
        isUserPrivacyPolicyAccepted: Bool,
        userDetail: UserDetail,
        ageLimit: AgeLimit
    ) {
        self.locale = locale
        self.accountSubAvatarID = accountSubAvatarID
        self.isPixivStatusComplete = isPixivStatusComplete
        self.isShowableOnPixiv = isShowableOnPixiv
        self.isDeveloper = isDeveloper
        self.isUserPrivacyPolicyAccepted = isUserPrivacyPolicyAccepted
        self.userDetail = userDetail
        self.ageLimit = ageLimit
    }
}
