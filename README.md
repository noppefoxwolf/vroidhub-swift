# vroidhub-swift

A zero-dependency Swift client for the [VRoid Hub API](https://developer.vroid.com/api/) (v11), built with Swift 6 concurrency (`ApproachableConcurrency`, `Sendable`, `async`/`await`) and `Foundation`.

## Requirements

- Swift 6.4+
- iOS 15+ / macOS 12+ / tvOS 15+ / watchOS 9+ / visionOS 1+ / Linux

## Installation

Add `vroidhub-swift` to your `Package.swift` dependencies:

```swift
dependencies: [
    .package(url: "https://github.com/noppefoxwolf/vroidhub-swift.git", branch: "main"),
],
targets: [
    .target(
        name: "YourTarget",
        dependencies: [
            .product(name: "VRoidHub", package: "vroidhub-swift"),
        ]
    ),
]
```

## Usage

### 1. OAuth 2.0 Authorization (PKCE / S256)

```swift
import VRoidHub

let oauth = OAuth(
    clientID: "<YOUR_CLIENT_ID>",
    clientSecret: "<YOUR_CLIENT_SECRET>",
    redirectURI: "myapp://callback"
)

let pkce = PKCE.generate()
let state = OAuth.generateState()

// Open this URL in a browser or ASWebAuthenticationSession
let authURL = try oauth.authorizationURL(state: state, pkce: pkce)

// Parse the callback URL and verify `state`
let code = try oauth.parseCallbackURL(callbackURL, expectedState: state)
let token = try await oauth.exchangeCode(code, pkce: pkce)

// Refresh or revoke tokens later
if let refreshToken = token.refreshToken {
    let refreshed = try await oauth.refreshAccessToken(using: refreshToken)
    try await oauth.revokeToken(refreshed.accessToken)
}
```

### 2. Fetching Account & Character Models

```swift
import VRoidHub

let client = Client(accessToken: token.accessToken)

// Current account
let account = try await client.account()
print(account.userDetail.user.name)

// Models uploaded by the authenticated user
let myModels = try await client.accountCharacterModels(count: 20, publication: .all)

// Staff picks
let picks = try await client.staffPicks(count: 20)

// Hearted models with license filters
let hearts = try await client.hearts(
    applicationID: "<YOUR_CLIENT_ID>",
    filter: CharacterModelFilter(
        isDownloadable: true,
        modification: .allow,
        hasBoothItems: true,
        boothPartCategories: [.hair, .cloth]
    )
)

// Search models across VRoid Hub
let firstPage = try await client.searchCharacterModels(
    keyword: "fox",
    count: 20,
    sort: .firstPublishedAt
)

// Pagination via `_links.next.href`
if let secondPage = try await client.nextPage(after: firstPage) {
    print("Next page count:", secondPage.items.count)
}

// Single model details
let detail = try await client.characterModel(id: "<CHARACTER_MODEL_ID>")
```

### 3. Downloading a VRM File

```swift
// Issue a download license
let license = try await client.createDownloadLicense(
    characterModelID: "<CHARACTER_MODEL_ID>"
)

// Download VRM binary data (resolves the 302 S3 presigned URL without forwarding Authorization headers)
let vrmData = try await client.downloadCharacterModel(licenseID: license.id)

// Or resolve only the presigned AWS S3 URL for streaming with URLSession.download(from:)
let presignedURL = try await client.downloadURL(licenseID: license.id)

// Invalidate the license when no longer needed
try await client.deleteDownloadLicense(id: license.id)
```

For multiplay-authorized applications, issue a shared license with `createMultiplayDownloadLicense(characterModelID:)`.

### 4. Low-Level Request Builder

If you prefer to execute requests with your own networking layer, build `URLRequest` values directly from `Endpoint`:

```swift
let request = try Endpoint.staffPicks(count: 10)
    .makeURLRequest(accessToken: token.accessToken)
```

## Supported Endpoints

| Category | Endpoint | Method |
| --- | --- | --- |
| OAuth | `GET /oauth/authorize` | `OAuth.authorizationURL(state:pkce:)` |
| OAuth | `POST /oauth/token` | `OAuth.exchangeCode(_:pkce:)`, `refreshAccessToken(using:)` |
| OAuth | `POST /oauth/revoke` | `OAuth.revokeToken(_:)` |
| Account | `GET /api/account` | `Client.account()` |
| Models | `GET /api/account/character_models` | `Client.accountCharacterModels(maxID:count:publication:)` |
| Models | `GET /api/hearts` | `Client.hearts(applicationID:maxID:count:filter:)` |
| Models | `GET /api/staff_picks` | `Client.staffPicks(maxID:count:)` |
| Models | `GET /api/search/character_models` | `Client.searchCharacterModels(keyword:searchAfter:count:sort:filter:)` |
| Models | `GET /api/character_models/{id}` | `Client.characterModel(id:)` |
| Download | `POST /api/download_licenses` | `Client.createDownloadLicense(characterModelID:)` |
| Download | `POST /api/download_licenses/multiplay` | `Client.createMultiplayDownloadLicense(characterModelID:)` |
| Download | `GET /api/download_licenses/{id}` | `Client.downloadLicense(id:)` |
| Download | `DELETE /api/download_licenses/{id}` | `Client.deleteDownloadLicense(id:)` |
| Download | `GET /api/download_licenses/{id}/download` | `Client.downloadURL(licenseID:)`, `downloadCharacterModel(licenseID:)` |

## Error Handling

API, OAuth, and validation failures throw `VRoidHubError` (which conforms to `LocalizedError`), while underlying transport or JSON decoding failures may surface as `URLError` or `DecodingError`:

- `.rateLimited(retryAfter:)` — HTTP `429 Too Many Requests`
- `.apiError(statusCode:payload:)` — structured VRoid Hub API error payload
- `.oauthError(statusCode:payload:)` — OAuth 2.0 error response
- `.httpError(statusCode:body:)` — other non-2xx HTTP responses
- `.missingRedirectLocation(statusCode:)` — missing `Location` header on VRM download redirect
- `.untrustedOrigin(_:)` — pagination link resolved to a different origin than `baseURL`
- `.invalidPKCEVerifier` / `.oauthStateMismatch` / `.missingAuthorizationCode`
- `.invalidResponse` / `.invalidURL(_:)`

## Testing

```bash
swift test
```

## Reference

- [VRoid Hub API Reference](https://developer.vroid.com/api/)
