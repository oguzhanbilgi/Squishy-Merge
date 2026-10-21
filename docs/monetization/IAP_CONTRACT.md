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

## 3. Feature flag / store UI rule
`IapCatalog.STORE_ENABLED_DEFAULT = false`. While billing is unavailable the paid sections (SPECIAL OFFER, paid
POWER-UPS packs, DOUGH, REMOVE ADS) are HIDDEN — never a dead or fake buy button, never an invented price, no fake
discount / old price / savings %. QA preview shots use the fake backend and are labelled TEST.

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
