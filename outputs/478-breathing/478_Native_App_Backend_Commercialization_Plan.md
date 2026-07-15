# 478 呼吸 App 原生化与后端商业化方案

## 1. Decision

当前 Web 版继续作为产品原型、设计预览和 Vercel 展示链接。App Store 正式产品采用 SwiftUI 原生 iOS App，不以 WebView/Capacitor 作为长期方案。

呼吸训练继续在客户端本地运行。第一版可以不做自有登录：后端先只负责形象配置、上架状态和远程资源；付费解锁由 Apple StoreKit 在客户端本地判断。等需要退款同步、跨设备自有账号权益、订阅或运营后台时，再把购买权益和交易验证移到后端。

商业化使用 Apple StoreKit 2 和 App Store In-App Purchase。付费呼吸形象属于 App 内数字内容，不能使用自有支付绕开 IAP。Apple App Review Guidelines 3.1.1 要求 App 内解锁功能或高级内容使用 in-app purchase。

Reference:

- Apple App Review Guidelines 3.1.1 In-App Purchase: https://developer.apple.com/app-store/review/guidelines/
- StoreKit: https://developer.apple.com/documentation/storekit
- App Store Server API: https://developer.apple.com/documentation/appstoreserverapi
- App Store Server Notifications: https://developer.apple.com/documentation/appstoreservernotifications
- Supabase Docs: https://supabase.com/docs

## 2. Target Architecture

```text
iOS SwiftUI App
- 首页 / 模式选择 / 训练页 / 完成反馈
- 原生呼吸形象动画
- 本地呼吸计时与声音
- StoreKit 2 内购
- 本地缓存已解锁形象
- Restore Purchases 恢复购买

Supabase Backend v1
- 呼吸形象商品配置
- 形象资源 Storage/CDN
- 上架 / 下架 / 排序 / 版本控制

Supabase Backend later
- 用户账号
- 用户已解锁权益
- Apple 交易验证和退款同步
- 未来练习历史与同步

Apple
- IAP 商品
- 支付
- 恢复购买
- 退款 / 权益变化通知
```

## 3. Native App Scope

### Keep Local

- 4 个呼吸模式：标准、新手、睡前、快速平静。
- 吸气 / 屏息 / 呼气计时。
- 水母和后续呼吸形象动画。
- 语音和音效提示。
- 完成反馈和下一步推荐。
- 最近选择的模式和形象。
- 已缓存的免费/已购形象。
- StoreKit 当前购买权益。

### Move To Backend In v1

- 形象商品列表。
- 形象上架/下架状态。
- 免费、单次购买、未来会员可用等权益规则。
- 远程形象资源 manifest 和 CDN 地址。

### Move To Backend Later

- 用户已解锁的形象。
- Apple 交易验证和交易记录。
- 退款、撤销、订阅状态变化。
- 跨设备自有账号同步。
- 练习历史同步。

## 4. iOS Domain Models

```swift
struct BreathingMode: Identifiable, Codable, Equatable {
    let id: String
    let name: String
    let inhale: Int
    let hold: Int
    let exhale: Int
    let cycles: Int
    let scene: String
}

enum BreathingPhase: String, Codable {
    case ready
    case inhale
    case hold
    case exhale
}

struct BreathingCharacter: Identifiable, Codable, Equatable {
    let id: String
    let name: String
    let description: String
    let previewURL: URL?
    let assetManifestURL: URL?
    let isDefault: Bool
    let productID: String?
    let requiredEntitlement: String?
    let status: CharacterStatus
}

struct CharacterCatalog: Codable, Equatable {
    let version: Int
    let characters: [BreathingCharacter]
}

enum CharacterStatus: String, Codable {
    case active
    case hidden
    case retired
}

enum CharacterPriceType: String, Codable {
    case free
    case nonConsumable
    case subscriptionIncluded
}

struct Entitlement: Identifiable, Codable, Equatable {
    let id: String
    let characterID: String
    let source: EntitlementSource
    let status: EntitlementStatus
    let expiresAt: Date?
}

enum EntitlementSource: String, Codable {
    case defaultFree
    case appStorePurchase
    case promotionalGrant
    case subscription
}

enum EntitlementStatus: String, Codable {
    case active
    case revoked
    case expired
}
```

## 5. Core App Flows

### First Launch

```text
Open app
-> Load bundled default modes and default jellyfish
-> Load cached character catalog if present
-> Refresh remote character catalog when online
-> Refresh StoreKit currentEntitlements
-> Unlock purchased characters locally by productID
-> Show Home
```

### Training

```text
Select mode
-> Practice screen ready state
-> Start
-> Inhale / Hold / Exhale loop
-> Complete all cycles
-> Feedback
-> Recommendation
```

Training must not depend on network availability.

### Character Unlock

```text
Open character picker
-> Show free and locked characters
-> Tap locked character
-> Show StoreKit product price
-> Purchase
-> StoreKit returns verified transaction
-> App unlocks locally
-> App caches selected/unlocked state
```

### Restore Purchase

```text
Tap Restore Purchases
-> StoreKit sync/currentEntitlements
-> App unlocks verified products locally
-> App refreshes character picker state
```

### Add New Character Without App Release

```text
Upload new character assets to Supabase Storage/CDN
-> Add/update character row with Apple productID
-> Mark status = active
-> App refreshes remote catalog
-> StoreKit loads matching product price
-> User can preview and buy the new character
```

### Refund Or Revocation

```text
App launches or returns foreground
-> Refresh StoreKit currentEntitlements
-> Remove access if Apple no longer reports an active entitlement
-> Backend server notifications can be added later for faster revocation handling
```

## 6. Backend MVP

Use Supabase for the MVP because it covers Postgres, Storage, and Edge Functions in one product. The first no-login version only needs the public character catalog and remote asset hosting. Auth, user entitlements, transaction verification, and Apple server notifications are later layers.

### Tables In v1

- `characters`: public character catalog.
- `character_asset_manifests`: optional manifest metadata for remote assets.

### Tables Later

- `profiles`: one row per app user if accounts are introduced.
- `entitlements`: user-character access state if server-side entitlement sync is introduced.
- `purchase_events`: Apple transaction and notification history if server-side verification is introduced.

The SQL starter schema lives in `supabase_schema.sql`. It includes the later entitlement tables, but the no-login MVP can launch using only `characters` and `character_asset_manifests`.

### v1 Catalog API

```text
GET /character-catalog
- Returns active character list and asset manifest URLs
- Can be served directly by Supabase REST or a small Edge Function
- Must include each paid character's App Store Connect productID

GET /character-asset-manifest/:characterID
- Returns the active asset manifest for one character
- App downloads and caches referenced assets
```

### Later Edge Functions

```text
POST /verify-apple-transaction
- Optional after v1
- Input: signedTransactionInfo, productID, appAccountToken
- Verifies with Apple App Store Server API or local JWS verification
- Upserts purchase_events
- Upserts entitlements
- Returns active entitlements

POST /apple-server-notifications
- Optional after v1
- Input: App Store Server Notification V2 payload
- Verifies signedPayload
- Updates purchase_events
- Revokes/expires/reactivates entitlements
```

### Storage

```text
character-assets/
  jellyfish_default/
  manta_calm/
  lotus_light/
  cloud_breath/
```

Each character should have a manifest file:

```json
{
  "id": "jellyfish_default",
  "version": 1,
  "preview": "preview.png",
  "assets": [
    { "role": "body", "url": "body.svg", "checksum": "..." },
    { "role": "animation", "url": "animation.json", "checksum": "..." }
  ]
}
```

## 7. Product Phases

### Phase 1: SwiftUI Native MVP

- Create SwiftUI project.
- Rebuild current Home, Practice, Completion flows.
- Migrate the four breathing modes.
- Implement local timer engine.
- Implement local audio cue engine.
- Bundle default jellyfish.
- Store recent mode and selected character locally.

### Phase 2: No-Login Remote Character Catalog

- Add Supabase `characters` and `character_asset_manifests`.
- Load active character list from backend.
- Download and cache remote character assets.
- Support adding new free or paid characters without an app binary release.
- Keep all paid unlock decisions local through StoreKit `currentEntitlements`.

### Phase 3: Multi-Character System

- Add character picker.
- Add `BreathingCharacter` abstraction.
- Support several bundled free/local characters.
- Show free, locked, downloaded, and selected states.

### Phase 4: StoreKit 2 Purchases

- Create App Store Connect non-consumable products.
- Add product loading, purchase, restore, and error states.
- Unlock locally from verified StoreKit transactions.
- Make purchase UI clear, calm, and non-aggressive.
- Provide Restore Purchases without requiring user login.

### Phase 5: Supabase Entitlement Sync Later

- Add Sign in with Apple or anonymous account strategy.
- Add backend transaction verification.
- Sync entitlements across devices.
- Add App Store Server Notifications.

## 8. App Store Compliance Rules

- Paid breathing characters must use IAP.
- Do not add external payment links for digital characters.
- Provide Restore Purchases.
- Metadata and screenshots must indicate when shown characters require purchase.
- Do not block the basic breathing training behind account creation.
- No-login is acceptable for v1 because purchases are restored through Apple ID and StoreKit.
- Safety copy must remain visible in training flows.
- The app should avoid medical claims and diagnosis language.

## 9. Open Decisions

- Character format: SwiftUI vector, Lottie/Rive, SVG rendered locally, or bundled image sequences.
- Pricing: individual non-consumable only, bundles, or later subscription.
- Practice history: local-only first or synced after backend launch.

Recommended defaults:

- Use no-login for v1.
- Use StoreKit local entitlements for paid character unlock.
- Use Supabase only for remote character catalog and assets in v1.
- Use Sign in with Apple only when server-side entitlements or synced history are introduced.
- Use individual non-consumable purchases for the first paid characters.
- Keep practice history local-only for MVP.
- Keep Web/Vercel as public demo and design reference.
