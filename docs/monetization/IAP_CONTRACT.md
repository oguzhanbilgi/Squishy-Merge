# IAP + Localization contract (lead, 2026-10-20) — binding for the LOC / STORE / BILLING agents

Base commit: `sprint/integration-wave1` @ the commit that adds `scripts/game/billing/iap_catalog.gd` (this contract's
code half). Every agent branches from it. Owner decisions: 8 paid products (table below), English default + Turkish.
NOT allowed in this wave: main merge, push, Play Console product creation, production billing ON, real purchases, paid
backend, production AdMob ids, AAB upload, owner save changes, touching other QA apps.

> **RC1 status (2026-10-21, docs only):** contract implemented on `sprint/integration-wave4` (`0b4131e`; not on main).
> Store flag OFF (`STORE_ENABLED_DEFAULT = false`, `StarterPack.BILLING_ENABLED_DEFAULT = false`); billing plugin 3.3.0
> present + SHA-pinned by the release gate but NOT enabled in `project.godot [editor_plugins]` (owner-approved one-line
> change). Prices come only from Google Play. Going live needs the owner's Play steps (payments profile, 8 products,
> licence testers, real A36 test purchases) and then `scripts/game/billing/billing_release.cfg` `verified=true` +
> evidence — see `docs/ANDROID_RELEASE_CHECKLIST.md` #30–#35. GAME_DESIGN locked economy numbers are unchanged
> (ALT-A / ALT-D are NOT approved).

> **Owner decision 2026-10-28 (code on `sprint/integration-wave4`; store flag still OFF):** +3 products —
> `no_ads_bundle_v1` (NON_CONSUMABLE, `no_ads` + 1.000 Dough, USD 4.99; never sold to a Remove Ads owner, and the plain
> Remove Ads card hides for a bundle owner), and `value_pack_v1` (NON_CONSUMABLE, 6× each power + 1.200 Dough, USD 2.99; the
> one-time follow-up offer in the 72 h after the starter offer expired unbought — `StarterPack.follow_up_state`, no new
> save key) and `dough_jar_v1` (CONSUMABLE Dough Jar, USD 1.99: grants the jar's amount — `DoughJar.break_amount`, ≥ 500 —
> and resets it in the SAME checked save as the ledger entry; purchasable only at ≥ 500; GAME_DESIGN §5.6.1). The starter
> window now starts
> at the player's FIRST LOST fixed-level round (`StarterPack.FIRST_LOSS`); its countdown text shows only for ADULT.
> §3's "no savings %" rule is refined: HONEST value labels only, computed from Play's real price micros
> (`IapCatalog.value_labels`, `BillingService.price_micros` / `price_currency`), never invented; unknown → none.
> Restore: acknowledged content non-consumables (starter / value pack / bundle) follow `StarterPack.restore_policy`; with
> MARK_OWNED_ONLY the bundle still re-derives `no_ads` (ledger entry, no Dough). `iap_ads_removed()` = any `no_ads` product.

## 1. Catalog (single source: `IapCatalog`)
8 products, no prices in code. NON_CONSUMABLE: `starter_pack_v1` (3× each power + 500 Dough, 72 h offer, once ever),
`remove_ads_lifetime_v1` (entitlement `no_ads`). CONSUMABLE: `power_mini_v1` 3× each, `power_super_v1` 6× each,
`power_mega_v1` 12× each, `dough_small_v1` 400, `dough_large_v1` 1200, `dough_giant_v1` 3000. Use `IapCatalog.grant_of()`
for rewards. Collection pieces are never sold for money directly.

## 2. BillingService API (BILLING owns the implementation; STORE codes against it, using the fake backend)
Generalise the existing `BillingService` (keep starter-pack behaviour + tests green):
- signals: `products_changed()`, `purchase_updated(product_id: String, status: int)`, `entitlements_changed()`
- `enum PurchaseStatus { IDLE, LAUNCHING, PAYMENT_PENDING, GRANTED, SAVE_PENDING, SAVE_FAILED, CANCELLED, FAILED, ALREADY_OWNED, UNAVAILABLE }`
- `is_store_available() -> bool` (flag ON + connected + product details loaded for ≥ 1 product)
- `price_text(product_id) -> String` (Play's formatted price; "" if not loaded → the product is NOT offered)
- `can_purchase(product_id) -> bool` (available, details loaded, not in flight, non-consumable not owned, starter offer
  window open for the starter pack)
- `purchase(product_id) -> bool` (false if not allowed; at most ONE flow in flight app-wide → double tap = one launch)
- `status(product_id) -> int`, `owns(product_id) -> bool`, `ads_removed() -> bool`, `restore() -> void`
- starter offer helpers stay (`is_offer_visible`, `remaining_sec`).
Grant rules: grant ONLY on Play state PURCHASED (never PENDING); one checked save per grant with the token ledger;
rollback on SAVE_FAILED; acknowledge (non-consumable) / consume (consumable) ONLY after the grant is durably saved;
retry ack/consume on start + resume; same token never granted twice; restore re-grants non-consumable ENTITLEMENTS, and
the starter pack ITEMS follow `StarterPack.RestorePolicy` (owner decision, default once per save).

### 2.1 Purchase authenticity + quantity (RC billing P1-3 / P1-4, 2026-10-21)
- Before ANY grant / acknowledge / consume, `BillingService` requires `quantity == 1` and `PurchaseVerifier` OK:
  Google Play signature (`Purchase.getSignature()`, RSASSA-PKCS1-v1_5 with **SHA-1** = Java `SHA1withRSA`) over the
  UTF-8 `originalJson`, verified with Godot `Crypto.verify` against the app's Play licensing PUBLIC key; the signed JSON
  must name the production package (`squishy/release/android_package_id`), the purchase token, the product being granted,
  must not be pending (JSON `purchaseState` 4) and must have quantity 1. Failure → status FAILED, nothing granted,
  nothing acknowledged / consumed (Play refunds unacknowledged payments after 3 days). **OPEN:** the SHA-1 hash comes
  from Google's Play Billing sample `Security.java`, not from a current official page quoted in this repo — confirmed
  only by the A36 licence-tester purchase (a mismatch fails closed, it never grants).
- Key source: project setting `squishy/billing/play_license_public_key` (Base64 from Play Console → Monetization setup →
  Licensing; PUBLIC, not a secret) — **owner input, not set yet** (project.godot change request). No / bad key →
  nothing is offered (store unavailable, starter card hidden), nothing is granted, and refund "misses" are not counted.
- Play Console (owner checklist): **multi-quantity OFF on all 8 products** (a quantity ≠ 1 purchase is refused);
  exactly one purchase option and no offers per product (P2-13).
- Tests sign fake purchases with a TEST RSA key pair generated at runtime (never stored / committed) and put its public
  half in the project setting in memory only.

## 3. Feature flag / store UI rule
`IapCatalog.STORE_ENABLED_DEFAULT = false`. While billing is unavailable the paid sections (SPECIAL OFFER, paid
POWER-UPS packs, DOUGH, REMOVE ADS) are HIDDEN — never a dead or fake buy button, never an invented price, no fake
discount / old price / savings %. QA preview shots use the fake backend and are labelled TEST.
The starter offer window follows the same effective flag as the offer (`StarterPack.flags_on()`: legacy pair OR paid
store flag) — RC P1-5.

### 3.1 Release gate for a paid build (RC billing P1-1 / P1-2 / G1)
A release / upload build with ANY paid flag ON — effective value: `*_DEFAULT` constants AND the loaded statics
(`IapCatalog.store_enabled`, `StarterPack.billing_enabled` / `offer_enabled`) — is BLOCKED unless ALL hold:
1. CODE: no assignment / by-name access in `scripts/**/*.gd` to `store_enabled`, `billing_enabled`, `offer_enabled`,
   `billing_backend_override`, `clock_override_unix`, `restore_policy`, no game-code write of the key setting, and the
   three flag declarations are exactly `static var … = *_DEFAULT` (a hit also counts as "paid flag ON").
2. OWNER: `scripts/game/billing/billing_release.cfg` verified=true + evidence + the build's versionCode + the key's SHA-256
   + SHA-256 pins of every `scripts/game/billing/*.gd`, `starter_pack.gd`, `save_manager.gd`, `save_file.gd` and the 6
   plugin files — written ONLY by `tools/release/make_billing_record.gd` (dry run by default; writes with
   `--evidence=<ref> --confirm-a36-licence-tester-proof`) after the real A36 licence-tester proof. Any later change to a
   pinned file, the key or the versionCode re-blocks.
3. OWNER: a parsable Play licensing public key in project.godot (`squishy/billing/play_license_public_key`).
4. CONFIG (G1): `res://addons/GodotGooglePlayBilling/plugin.cfg` enabled in project.godot `[editor_plugins]`.

## 4. Ads (BILLING owns the hook)
`no_ads` → `MonetizationManager` stops banner + automatic interstitials; rewarded ads started by the player stay;
UMP / consent / age routing untouched; the entitlement is re-derived on restore; refund/revoke handling documented.

## 5. Localization
- Godot `TranslationServer`, CSV translations under `res://localization/`, columns `keys,en,tr`, UPPER_SNAKE keys with an
  area prefix (`UI_`, `NAV_`, `HOME_`, `MAP_`, `GAME_`, `SHOP_`, `IAP_`, `COLL_`, `PROF_`, `SET_`, `TUT_`, `AGE_`, `DAILY_`,
  `MIS_`, `CHAL_`, `ERR_`...). Files are split by owner so agents never edit the same CSV: LOC owns
  `localization/core.csv` (+ any `ui_*.csv`), STORE owns `localization/store.csv` (all `SHOP_` / `IAP_` keys, purchase
  states / errors). LOC's loader registers EVERY `*.translation` under `res://localization/` at startup, so nobody else
  edits `project.godot` for translations.
- Default locale `en` on first run even on a Turkish phone; saved choice (`language` key in the save, LOC owns that
  additive SaveManager change) wins; invalid / missing → `en`; English fallback for missing keys.
- Runtime switch: LOC provides a signal (e.g. `Localization.locale_changed`) — screens re-apply text without restart.
- Proper nouns: game name "Squishy Merge", developer "Obappstudio"; character / piece names follow LOC's coverage report.

## 6. File ownership
- LOC: localization infra, `localization/core.csv`, every UI / game script EXCEPT `shop_*`, `scripts/ui/starter_pack_card.gd`,
  new store files and `scripts/game/billing/*`; `project.godot` (localization settings only); `settings_panel.gd`
  (Language row); SaveManager `language` key (additive).
- STORE: `scripts/ui/shop_*.gd`, `starter_pack_card.gd`, new store UI files, `localization/store.csv`, store tests / shots.
- BILLING: `scripts/game/billing/*` (incl. `iap_catalog.gd` additions), `starter_pack.gd`, SaveManager IAP blocks
  (additive, away from the `language` key), `scripts/ads/monetization_manager.gd` no-ads hook, billing tests.
- `scripts/main.gd` wiring (service node, store ↔ service, locale signal): LEAD at integration — agents write exact
  integration steps instead.
