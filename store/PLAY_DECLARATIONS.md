# Squishy Merge — Play Console declarations (prepared 2026-10-25, owner approves before entry)

Package `com.obappstudio.squishymerge` · first closed test = **payments OFF** build (no BILLING permission).
Evidence: `docs/DATA_SAFETY_INVENTORY.md`, `docs/monetization/{AUDIENCE_DECISION,AGE_BAND_ROUTING,PRIVACY_CONSENT}.md`,
Google's AdMob Play data disclosure (fetched 2026-10-25, covers GMA 25.5.0; the game ships 25.3.0 — differences
UNVERIFIED). **Entered in Play Console 2026-10-26/27** (owner approval; check 2026-10-27: all 10 App content
declarations complete). Differences from the prepared answers are marked **OWNER 2026-10-27**.

## 1. Store listing

| field | prepared value | status |
|---|---|---|
| App name | Squishy Merge (en-US + tr-TR) | ready — `store/listing/` |
| Short / full description | en-US default, tr-TR translation; purchase paragraph auto-removed while billing is OFF | ready |
| Graphics | icon 512, feature 1024×500 (candidate), 8+8 phone screenshots 1080×1920 | ready — `build/factory/store/play/gallery.html` |
| Category | Game → Puzzle | DONE |
| Tags | Birleştirmeli bulmaca · Bulmaca · Fiziğe dayalı · Gündelik · Çok basit oyunlar | DONE (owner, 2026-10-27) |
| Contact email | oguzhanbilgidev@gmail.com (already public on your ObAppStudio site) | DONE |
| Privacy policy URL | https://oguzhanbilgi.github.io/obappstudio-legal/squishy-merge-privacy.html | page ready (`store/legal/`), **publish = your approval** |

## 2. App content

| section | prepared answer | evidence |
|---|---|---|
| Privacy policy | URL above | `store/legal/squishy-merge-privacy.html` |
| Ads | **Yes**, contains ads (AdMob banner, interstitial, rewarded) | `scripts/ads/` |
| App access | All functionality available without special access (no login) | no accounts |
| Target audience | **13–15, 16–17, 18+** (not 12 and under); not designed for children | AUDIENCE_DECISION (general_13_plus) |
| "Unintended appeal to children" | cute art = real risk; listing has no "kids" wording | **OWNER** |
| Advertising ID | Yes — used for advertising (Google Mobile Ads) | manifest AD_ID permission |
| Government / financial / health / news | No / none / no / no | — |
| Data safety — collected & shared | **2026-11-02 APPLIED (owner): Yes** — AdMob + Firebase Analytics, see `store/datasafety/DATA_SAFETY_ANSWERS.md`. *(History:)* prepared: **Yes**, by the Google Mobile Ads SDK only, to Google. **OWNER 2026-10-27: saved as "No"** (store shows "No data collected / No data shared"); kept by owner decision after the lead flagged the mismatch with the AdMob SDK disclosure and the published privacy policy — review risk accepted by owner | AdMob disclosure |
| — data types | Location → Approximate location (IP); App activity → App interactions; App info and performance → Diagnostics; Device or other IDs | AdMob disclosure (Play category mapping is Google's "likely", owner confirms) |
| — purposes | Advertising or marketing; Analytics; Fraud prevention, security and compliance | AdMob disclosure |
| — encrypted in transit | Yes (TLS) | AdMob disclosure |
| — users can request deletion | We hold no data; ad ID reset/delete in Android settings; contact email | **OWNER** |
| — not declared (stays on device) | game progress, settings, age group (birth date never stored), purchase ledger | DATA_SAFETY_INVENTORY §2, §5a |
| Data safety — purchases | none in this build (billing plugin disabled); revisit before the billing build | IapCatalog flag OFF |

## 3. Content rating (IARC questionnaire)

Answers from the game as it is: category **Game**; violence none (cartoon dumplings merge / pop, a "Bomb" power
removes pieces, no characters harmed); sexuality, language, drugs, alcohol, tobacco none; no real or simulated
gambling; no purchasable random items (chests are earned, never sold for money); no user-to-user chat or
user-generated content; does not share location; digital purchases **yes** (planned IAP — answer the build you
release). The rating is Google's/IARC's output — not predicted here.

**Result (submitted 2026-10-27):** IARC generic **3+** · PEGI 3 · ESRB Everyone · USK all ages · ClassInd all
ages · ACB General · GRAC all ages. Recorded as `app_content_rating = "3+"`.

**Gate consequence — DECIDED 2026-10-27:** owner lowered the routing to **G** for both bands (code + tests). Before
that, the age routing sent ad rating **T** (13–17) and **MA** (18+). If IARC gives
3+ / 7+ / 12+, Play's Inappropriate Ads policy needs the routed ad ratings lowered (3+ → G, 7+ → PG, 12+ → T) —
the release gate blocks until `app_content_rating` is recorded and compatible (`AGE_BAND_ROUTING.md` §6).

## 4. Release-gate owner records (`addons/AdmobPlugin/android_export.cfg`)

| key | needed | who |
|---|---|---|
| `[Release] app_id / rewarded_id / banner_id / interstitial_id` + `[General] is_real=true` | **DONE 2026-10-26**: AdMob app "Squishy Merge" `ca-app-pub-5256652037805422~1312510765` + SM Banner / SM Interstitial / SM Rewarded | done |
| `[Audience] app_content_rating` | **DONE 2026-10-27: "3+"** (routing lowered to G) | done |
| `[Audience] jurisdiction_age_review = recorded` | **DONE 2026-10-27 (owner):** Brazil excluded (closed test 177 countries), rest accepted for closed test + first release, revisit before production (`AGE_BAND_ROUTING.md` §9) | done |
| `project.godot squishy/privacy/policy_url` | **DONE 2026-10-26** | done |
| upload key | **created 2026-10-26** (`%USERPROFILE%\.squishy\upload-keystore.jks`); `rc` asks for its password to sign | OWNER types the password |

## 5. Closed test

- Google (answer/14151465, verbatim): "personal accounts created after November 13, 2023, must run a closed test" with
  "a minimum of 12 testers who have been opted in continuously for at least 14 days". Whether it applies to your
  account (personal vs organization, creation date) is visible only in Play Console — **OWNER checks the Dashboard**.
- Track: Testing → Closed testing → (default "Alpha") · testers: a Google Group is easiest (one invite, members join
  themselves) · countries: **177 (all except Brazil — owner, 2026-10-27)**; keep Brazil out of production too.
- Opt-in link (works after the first release is rolled out to the track):
  https://play.google.com/apps/testing/com.obappstudio.squishymerge
- Tester message (EN): "Join the Squishy Merge test: 1) join our Google Group, 2) open the link above and tap Become a
  tester, 3) install from Google Play, 4) keep it installed for 14 days and play a few rounds."
- Tester message (TR): "Squishy Merge testine katıl: 1) Google Grubumuza katıl, 2) yukarıdaki bağlantıyı aç ve Test
  kullanıcısı ol'a dokun, 3) Google Play'den yükle, 4) 14 gün yüklü tut ve birkaç tur oyna."
- Billing later: Play Console normally asks for an uploaded AAB with the BILLING permission before one-time products
  can be added (Console behaviour, not verified verbatim) — billing build = separate owner approval; definitions in `store/products.json` (8 SKUs, no prices); licence testers:
  Play Console → Settings → License testing.
