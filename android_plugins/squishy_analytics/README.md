# squishy_analytics — Firebase Analytics Godot Android plugin (v2)

First-party, minimal bridge used by `scripts/game/analytics.gd` (owner decision 2026-10-28, GAME_DESIGN §5.12).
Godot ignores this folder (`.gdignore`); the built AARs live in `addons/SquishyAnalytics/bin/{debug,release}/` and are
committed like the other plugins.

- Java, `com.android.library` (AGP 8.6.1, compileSdk 36, minSdk 24, Java 17 — same as the Godot 4.6.3 build template).
- `compileOnly` against the template's `godot-lib` AAR and `com.google.firebase:firebase-analytics:24.0.0`
  (Firebase BoM 35.1.0). The app gets Firebase from the export plugin (`_get_android_dependencies`), not from the AAR.
- Godot singleton `SquishyAnalytics`: `initialize(options)`, `set_collection_enabled(bool)`, `set_consent(bool)`
  (analytics_storage only; ad_storage / ad_user_data / ad_personalization always DENIED), `log_event(name, params)`,
  `get_tcf_consent()`.

## Rebuild

Uses the Gradle wrapper of the machine-local Godot build template (not modified, not copied):

```bash
export ANDROID_HOME="C:/Users/ledaj/AppData/Local/Android/Sdk"
cmd //c "D:\\dev\\squishy-merge\\android\\build\\gradlew.bat -p android_plugins\\squishy_analytics copyToAddon"
# other template location: add -PgodotLibAar=<path>/android/build/libs/release/godot-lib.template_release.aar
```

`copyToAddon` builds debug + release and copies them to
`addons/SquishyAnalytics/bin/{debug,release}/SquishyAnalytics-{debug,release}.aar`. If you change the Firebase version,
update `FIREBASE_ANALYTICS` in `addons/SquishyAnalytics/SquishyAnalytics.gd` and `tools/analytics_test.gd` too.

## Firebase configuration (never committed)

No google-services Gradle plugin. At export time `addons/SquishyAnalytics/firebase_config.gd` reads
`%USERPROFILE%/.squishy/google-services.json` (or `SQUISHY_GOOGLE_SERVICES_JSON`) and generates a resource-only AAR in
`res://.godot/squishy_analytics/` with the four standard values (`google_app_id`, `google_api_key`, `project_id`,
`gcm_defaultSenderId`); `FirebaseInitProvider` initialises FirebaseApp from them. A resource is required because
Google Analytics reads the app id only from the `google_app_id` string resource — a FirebaseApp built from
`FirebaseOptions` alone leaves Analytics disabled. Missing file → no config AAR, analytics stays off, the build still
succeeds.
