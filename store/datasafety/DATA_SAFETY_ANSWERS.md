# Data safety — vc6 answers (APPLIED to Play 2026-11-02, owner-approved)

**Applied:** `data_safety_ga_sharing_on.csv` (owner checked GA "Google products & services" = ON) via
`applications.dataSafety` → HTTP 200. Built on `play_form_structure_2026-11.csv` (current form: Google's sample rows +
account-creation and deletion questions Play added; a first submit on the bare sample was rejected for missing
`PSL_SUPPORTED_ACCOUNT_CREATION_METHODS`, nothing written). Account creation: `PSL_ACM_NONE`; deletion:
`DATA_DELETION_NO`. Previous form (recorded "no data collected") — no read API; reconstructed backup kept outside the
repo. Privacy policy published the same day (obappstudio-legal commit 71e15c0).

Built by `tools/factory/data_safety.py` from Google's official sample CSV (`google_sample_template.csv`, Play Console
help answer/10787469 "download a sample CSV") → `data_safety.csv`. Submission = `--apply` after owner approval
(overwrites the whole form; the API has no read method). vc6 is unchanged.

## Sources (fetched 2026-11-02)
- Play: "'Collect' means transmitting data from your app off a user's device" (incl. SDKs); sharing = transfer to a
  third party; exception: "'Service provider' means an entity that processes user data on behalf of the developer";
  optional only if all users can opt out "regardless of device or region".
- AdMob Data disclosure (GMA 25.5.0 page; vc6 ships 25.3.0): collected AND shared automatically for advertising,
  analytics and fraud prevention — IP address (general location), user product interactions, diagnostic information,
  device and account identifiers (ad ID, app set ID); TLS in transit.
- Google Analytics for Firebase disclosure (support.google.com/analytics/answer/11582702): app-instance ID, coarse
  location from masked IP, "in-app purchase and subscription events with parameters that include product ID, product
  name, and price", screen views / sessions; TLS in transit. (Ad ID collection disabled in vc6.)

## vc6 code facts
- AdMob (banner / interstitial / rewarded) for every 13+ player; Remove Ads keeps rewarded ads → the ads SDK runs for
  all users → AdMob data is REQUIRED.
- Firebase Analytics: only 13+ band; EEA/UK/CH only with consent (UMP/TCF Purpose 1); elsewhere no in-app opt-out →
  REQUIRED. AAID / SSAID collection and ad personalization signals OFF. No Crashlytics, no accounts, no server.
- Game save, age group, purchase ledger stay on the device (not "collected").

## Answers
| question | answer | why |
|---|---|---|
| Collects or shares required data types | **Yes** | AdMob + Firebase SDKs transmit data off device |
| Encrypted in transit | **Yes** | both SDKs: TLS |
| Users can request deletion | **No** | no account / no server; we cannot delete Google-held SDK data for a user on request |

| data type (Play) | collected | shared | required | ephemeral | collection purposes | sharing purposes | source |
|---|---|---|---|---|---|---|---|
| Location → Approximate location | yes | **yes** | required | no | Analytics, Advertising or marketing, Fraud prevention | same | AdMob IP + Firebase masked IP |
| App activity → App interactions | yes | **yes** | required | no | Analytics, Advertising or marketing, Fraud prevention | same | AdMob interactions + Firebase events |
| App info and performance → Diagnostics | yes | **yes** | required | no | Analytics, Advertising or marketing, Fraud prevention | same | AdMob diagnostics |
| Device or other IDs | yes | **yes** | required | no | Analytics, Advertising or marketing, Fraud prevention | same | AdMob ad ID / app set ID + Firebase app-instance ID |
| Financial info → Purchase history | yes | no* | **optional** | no | Analytics | — (*Analytics if GA sharing is on) | Firebase automatic `in_app_purchase`; exists only when the player buys and the game is fully playable without buying (Play: optional when the user "can use the app without providing it", like data "only collected when a user signs in") |

**Open fact (owner):** Google Analytics → Admin → Account settings → **Data sharing settings → "Google products &
services"**. OFF → submit `data_safety.csv` (purchase history collected only). ON → submit
`data_safety_ga_sharing_on.csv` (purchase history also shared, purpose Analytics). Not visible to the lead (no GA
access; the Play service account is not used for other Google services).

## Privacy policy (store/legal/squishy-merge-privacy.html, EN + TR, effective 2 November 2026 — not published yet)
- §4 AdMob: + diagnostic information (app / ads software performance: loading time, stability).
- §4a Firebase: + automatic in-app purchase events (product, price, currency) + approximate location from the masked
  IP; "change your choice in Privacy Options" now only "where consent is required" (the option is shown only there).
- §5 purchases: "offers" (live since vc5) + the purchase event is recorded by Analytics when analytics is on.
- Deletion: unchanged — §7 / §9 promise no deletion service (no account, no server; "we will help where we can");
  the form answers "No".
