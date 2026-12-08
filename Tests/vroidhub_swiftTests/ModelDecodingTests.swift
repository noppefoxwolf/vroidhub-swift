import Foundation
import Testing
@testable import vroidhub_swift

@Suite("Model Decoding")
struct ModelDecodingTests {
    @Test("Decodes CurrentUser with camelCase relationShip and snake_case relationship")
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
                  "sq170": { "url": "https://example.com/170.png", "url2x": null, "width": 170, "height": 170 },
                  "sq50": { "url": "https://example.com/50.png", "url2x": "https://example.com/100.png", "width": 50, "height": 50 }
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

        let response = try VRoidHubCoding.makeDecoder().decode(APIResponse<CurrentUser>.self, from: Data(json.utf8))
        #expect(response.data.locale == "ja")
        #expect(response.data.isDeveloper == true)
        #expect(response.data.userDetail.user.name == "Fox")
        #expect(response.data.userDetail.relationship?.userID == "u-1")
        #expect(response.hasNextPage == false)
    }

    @Test("Decodes DownloadLicense and APIResponse pagination links")
    func decodeDownloadLicenseAndPagination() throws {
        let json = """
        {
          "data": {
            "id": "lic-123",
            "character_model_id": "cm-456",
            "character_model_version_id": "ver-789",
            "is_public_visibility": true,
            "is_private_visibility": false,
            "expires_at": "2026-12-08T12:00:00+09:00"
          },
          "_links": {
            "next": {
              "href": "/api/search/character_models?keyword=fox&search_after[]=1.5&search_after[]=cm-456"
            }
          },
          "rand": "xyz"
        }
        """

        let response = try VRoidHubCoding.makeDecoder().decode(APIResponse<DownloadLicense>.self, from: Data(json.utf8))
        #expect(response.data.id == "lic-123")
        #expect(response.data.characterModelID == "cm-456")
        #expect(response.hasNextPage == true)
        #expect(response.nextSearchAfter == ["1.5", "cm-456"])
    }

    @Test("Decodes CharacterModel with version, vrm_meta, license, and attached items")
    func decodeCharacterModel() throws {
        let imageJSON = """
        { "url": "https://example.com/img.png", "url2x": null, "width": 600, "height": 600 }
        """
        let json = """
        {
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
            "original": \(imageJSON),
            "w600": \(imageJSON),
            "w300": \(imageJSON),
            "sq600": \(imageJSON),
            "sq300": \(imageJSON),
            "sq150": \(imageJSON)
          },
          "full_body_image": {
            "is_default_image": false,
            "original": \(imageJSON),
            "w600": \(imageJSON),
            "w300": \(imageJSON)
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
          "tags": [
            { "name": "VRoid", "locale": "ja", "en_name": "VRoid", "ja_name": "VRoid" }
          ],
          "age_limit": { "is_r18": false, "is_r15": false, "is_adult": false },
          "character": {
            "user": {
              "id": "u-1",
              "pixiv_user_id": "999",
              "name": "Creator",
              "icon": {
                "is_default_image": false,
                "sq170": \(imageJSON),
                "sq50": \(imageJSON)
              }
            },
            "id": "c-1",
            "name": "Character A",
            "is_private": false,
            "created_at": "2026-01-15T10:20:30Z",
            "published_at": null
          },
          "latest_character_model_version": {
            "id": "v-1",
            "created_at": "2026-01-15T10:20:30Z",
            "spec_version": "0.0",
            "exporter_version": "UniVRM-0.120",
            "triangle_count": 20000,
            "mesh_count": 5,
            "mesh_primitive_count": 10,
            "mesh_primitive_morph_count": 50,
            "material_count": 8,
            "texture_count": 12,
            "joint_count": 120,
            "is_vendor_forbidden_use_by_others": false,
            "is_vendor_protected_download": false,
            "is_vendor_forbidden_other_users_preview": false,
            "original_file_size": 15000000,
            "vrm_meta": { "title": "Avatar A", "version": "1.0" },
            "original_compressed_file_size": 12000000,
            "conversion_state": { "current_state": "completed" },
            "attached_items": [
              {
                "id": "item-1",
                "item_display_name": "Jacket",
                "category_type": "tops",
                "downloadable": true,
                "take_free": true,
                "attached_item_coins": [
                  { "coin_type": "apple", "price": 0 }
                ]
              }
            ]
          },
          "character_model_booth_items": [
            { "booth_item_id": 123456, "part_category": "cloth" }
          ]
        }
        """

        let model = try VRoidHubCoding.makeDecoder().decode(CharacterModel.self, from: Data(json.utf8))
        #expect(model.id == "cm-1")
        #expect(model.license?.personalCommercialUse == .nonprofit)
        #expect(model.latestCharacterModelVersion?.conversionState?.currentState == .completed)
        #expect(model.latestCharacterModelVersion?.attachedItems?.first?.categoryType == .tops)
        #expect(model.latestCharacterModelVersion?.vrmMeta == .object(["title": .string("Avatar A"), "version": .string("1.0")]))
        #expect(model.characterModelBoothItems.first?.boothItemID == 123456)
    }
}
