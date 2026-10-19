# GodotGooglePlayBilling — pinned upstream release (TASK/062 Phase 1B)

Official Godot Google Play Billing plugin, **unmodified** upstream release. NOT enabled in `project.godot` yet
(owner-protected file — see build/release_sprint/t062b2/PROJECT_GODOT_CHANGE_REQUEST.md). While it is not enabled, the
export plugin (`export_plugin.gd`) is never loaded, so neither AAR nor the `billing-ktx` dependency reaches a Gradle build.

| | |
|---|---|
| Project | https://github.com/godot-sdk-integrations/godot-google-play-billing (official Godot org, MIT) |
| Release | **3.3.0** — "Latest", branch `master` (Godot 4.2+, Android plugin v2), published 2026-07-27 |
| Original asset | `godot-google-play-billing.zip` (43 050 B), SHA-256 `20d75623d6f337f08d8283c83098b73678d5f575e39247af5a8eb80588b18568` (GitHub asset digest) — downloaded by the lead session after owner approval, re-verified 2026-10-19 |
| Play Billing Library | `com.android.billingclient:billing-ktx:9.1.0` (added at export by `export_plugin.gd`; compliant with Play's PBL ≥ 8 rule until 2028-08-31) |
| `BillingClient.gd` | 6 728 B, SHA-256 `4f9c0c7c223e5c3b04493dca4abeecd5ccb3e439711c812438bc604eb95ab149` |
| `export_plugin.gd` | 1 149 B, SHA-256 `adeb55dc9b0894975f138f26303a5f9447caa92d74aee0afafb479c06e2648ee` |
| `plugin.cfg` | 175 B, SHA-256 `dd532c3d60afd05f3701ae035b578ff96a0382056ec1bf7282827cf86501565c` |
| `LICENSE` (MIT, © 2020 Godot Engine contributors) | 1 082 B, SHA-256 `2a4af9d86d0855f90c3d41d4df3599d1920b52d6f95ed1d87bd9e247e0d5dbd5` |
| `bin/release/GodotGooglePlayBilling-release.aar` | 18 307 B, SHA-256 `b667b4ae3ecf91d7dea90bebd4ba5a7aef56cfc2cd7de4787aeb51a1927dcef7` |
| `bin/debug/GodotGooglePlayBilling-debug.aar` | 19 665 B, SHA-256 `f7f8f3f1c8099e58127332c8c27f353a7eea079e749682d2ebd83d1bd4bd6f3d` |

All six SHA-256s are pinned in `tools/release/release_readiness.gd` (`BILLING_PLUGIN_FILES`): any change → release gate
CODE blocker. Game code reaches the plugin only through `scripts/game/billing/play_billing_backend.gd`.
