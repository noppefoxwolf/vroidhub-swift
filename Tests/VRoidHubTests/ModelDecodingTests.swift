import Foundation
import Testing
@testable import VRoidHub

@Suite("Model Decoding")
struct ModelDecodingTests {
    private static let imageJSON = """
    { "url": "https://example.com/img.png", "url2x": null, "width": 600, "height": 600 }
    """

    @Test("Decodes CurrentUser with camelCase relationShip and Identifiable/Hashable")
    func decodeCurrentUser() throws {
        let json = """
        {
          "data": {
            "locale": "ja",
            "account_sub_avatar_id": "sub-1",
            "is_pixiv_status_complete": true,
            "is_showable_on_pixiv": true,
            "is_developer": true,
            "is_user_privacy_policy_accepted": true,
            "user_detail": {
              "user": {
                "id": "u-1",
                "pixiv_user_id": "12345",
                "name": "Fox",
                "icon": {
                  "is_default_image": false,
                  "sq170": \(Self.imageJSON),
                  "sq50": \(Self.imageJSON)
                }
              },
              "description": "Hello #vroid",
              "description_fragments": [
                { "type": "plain", "body": "Hello ", "normalized_body": "Hello " },
                { "type": "tag", "body": "#vroid", "normalized_body": "vroid" }
              ],
              "following_count": 10,
              "follower_count": 20,
              "relationShip": {
                "user_id": "u-1",
                "is_following": false,
                "is_followed": false
              }
            },
            "age_limit": {
              "is_r18": false,
              "is_r15": false,
              "is_adult": true
            }
          },
          "error": {},
          "_links": {},
          "rand": "abc"
        }
        """

        let response = try Coding.makeDecoder().decode(APIResponse<CurrentUser>.self, from: Data(json.utf8))
        #expect(response.data.id == "u-1")
        #expect(response.data.locale == "ja")
        #expect(response.data.userDetail.relationship?.userID == "u-1")
        #expect(Set([response.data]).count == 1)
    }

    @Test("Decodes unknown open-enum values without failing")
    func openEnumForwardCompatibility() throws {
        let json = """
        {
          "id": "item-future",
          "item_display_name": "Future Wings",
          "category_type": "future_wings_category",
          "downloadable": true,
          "take_free": false,
          "attached_item_coins": [
            { "coin_type": "steam", "price": 500 }
          ]
        }
        """

        let item = try Coding.makeDecoder().decode(AttachedItem.self, from: Data(json.utf8))
        #expect(item.categoryType == AttachedItemCategory(rawValue: "future_wings_category"))
        #expect(item.isDownloadable == true)
        #expect(item.isTakeFree == false)
        #expect(item.attachedItemCoins.first?.coinType == AttachedItemCoin.CoinType(rawValue: "steam"))
    }

    @Test("Decodes CharacterModelDetail including malformed CharacterWebsite URL")
    func decodeCharacterModelDetail() throws {
        let motionJSON = """
        { "personality_name": "genki", "name": "wait", "url": "https://example.com/wait.vrma" }
        """
        let userJSON = """
        {
          "id": "u-1",
          "pixiv_user_id": "999",
          "name": "Creator",
          "icon": { "is_default_image": false, "sq170": \(Self.imageJSON), "sq50": \(Self.imageJSON) }
        }
        """
        let characterJSON = """
        {
          "user": \(userJSON),
          "id": "c-1",
          "name": "Character A",
          "is_private": false,
          "created_at": "2026-01-15T10:20:30Z",
          "published_at": null
        }
        """
        let json = """
        {
          "character_model": {
            "id": "cm-1",
            "name": "Avatar A",
            "is_private": false,
            "is_downloadable": true,
            "is_comment_off": false,
            "is_other_users_available": true,
            "is_other_users_allow_viewer_preview": true,
            "is_hearted": true,
            "portrait_image": {
              "is_default_image": false,
              "original": \(Self.imageJSON),
              "w600": \(Self.imageJSON),
              "w300": \(Self.imageJSON),
              "sq600": \(Self.imageJSON),
              "sq300": \(Self.imageJSON),
              "sq150": \(Self.imageJSON)
            },
            "full_body_image": {
              "is_default_image": false,
              "original": \(Self.imageJSON),
              "w600": \(Self.imageJSON),
              "w300": \(Self.imageJSON)
            },
            "license": {
              "modification": "allow",
              "redistribution": "disallow",
              "credit": "necessary",
              "characterization_allowed_user": "everyone",
              "sexual_expression": "disallow",
              "violent_expression": "disallow",
              "corporate_commercial_use": "disallow",
              "personal_commercial_use": "nonprofit"
            },
            "created_at": "2026-01-15T10:20:30.123Z",
            "heart_count": 42,
            "download_count": 10,
            "usage_count": 5,
            "view_count": 100,
            "published_at": "2026-01-16T00:00:00Z",
            "tags": [{ "name": "VRoid", "locale": "ja", "en_name": "VRoid", "ja_name": "VRoid" }],
            "age_limit": { "is_r18": false, "is_r15": false, "is_adult": false },
            "character": \(characterJSON),
            "character_model_booth_items": [{ "booth_item_id": 123456, "part_category": "cloth" }]
          },
          "description_fragments": [],
          "reply_count": 3,
          "status_id": "st-1",
          "description": "Model description",
          "ogp_image_url": "https://example.com/ogp.png",
          "personality": {
            "name": "genki",
            "label": "元気",
            "label_en": "Energetic",
            "waiting_motion": \(motionJSON),
            "appearing_motion": \(motionJSON),
            "liked_motion": \(motionJSON),
            "other_motions": [\(motionJSON)]
          },
          "character_detail": {
            "character": \(characterJSON),
            "user_detail": {
              "user": \(userJSON),
              "description": "Bio",
              "description_fragments": [],
              "following_count": 1,
              "follower_count": 2
            },
            "description_fragments": [],
            "websites": [
              { "id": "w-1", "url": "", "service": "custom" },
              { "id": "w-2", "url": "https://noppe.dev", "service": "web" }
            ],
            "header": { "original": \(Self.imageJSON) },
            "icon": { "is_default_image": false, "original": \(Self.imageJSON) },
            "description": "Character bio"
          }
        }
        """

        let detail = try Coding.makeDecoder().decode(CharacterModelDetail.self, from: Data(json.utf8))
        #expect(detail.id == "cm-1")
        #expect(detail.characterModel.characterModelBoothItems.first?.partCategory == .cloth)
        #expect(detail.characterDetail.websites.count == 2)
        #expect(detail.characterDetail.websites[0].resolvedURL == nil)
        #expect(detail.characterDetail.websites[1].resolvedURL == URL(string: "https://noppe.dev"))
        #expect(Set([detail]).count == 1)
    }

    @Test("Page extracts nextMaxID and nextSearchAfter cursors")
    func pagePaginationHelpers() {
        let page1 = Page<String>(items: ["a"], nextHref: "/api/staff_picks?max_id=m-99")
        #expect(page1.hasNextPage == true)
        #expect(page1.nextMaxID == "m-99")
        #expect(page1.nextSearchAfter == nil)

        let page2 = Page<String>(
            items: ["b"],
            nextHref: "/api/search/character_models?keyword=fox&search_after[]=1.5&search_after[]=cm-456"
        )
        #expect(page2.nextSearchAfter == ["1.5", "cm-456"])
    }
}
