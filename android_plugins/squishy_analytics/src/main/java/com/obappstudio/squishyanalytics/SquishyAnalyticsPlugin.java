package com.obappstudio.squishyanalytics;

import android.content.Context;
import android.content.SharedPreferences;
import android.os.Bundle;
import android.util.Log;

import com.google.firebase.FirebaseApp;
import com.google.firebase.FirebaseOptions;
import com.google.firebase.analytics.FirebaseAnalytics;

import org.godotengine.godot.Dictionary;
import org.godotengine.godot.Godot;
import org.godotengine.godot.plugin.GodotPlugin;
import org.godotengine.godot.plugin.UsedByGodot;

import java.util.EnumMap;
import java.util.Map;

/**
 * Squishy Merge — minimal first-party Firebase Analytics bridge (Godot Android plugin v2, owner decision 2026-10-28).
 *
 * The game (scripts/game/analytics.gd) decides WHEN collection may run (age band 13+ and the UMP flow finished with
 * ads allowed; analytics_storage tied to the EEA consent). This class only executes:
 *   initialize(options)              -> FirebaseApp (already auto-initialised from the export-generated resources, or
 *                                       manually from options) + FirebaseAnalytics; collection OFF, consent DENIED.
 *   set_collection_enabled(enabled)  -> setAnalyticsCollectionEnabled
 *   set_consent(analytics_granted)   -> analytics_storage GRANTED/DENIED; ad_storage / ad_user_data /
 *                                       ad_personalization ALWAYS DENIED
 *   log_event(name, params)          -> logEvent (String / bool / int / float values only)
 *   get_tcf_consent()                -> {gdpr_applies, purpose1} read from the IAB TCF v2 keys the UMP SDK stores
 *                                       (-1 = missing, 0 = no, 1 = yes)
 * No advertising ID, no user id, no user properties are ever set here.
 */
public class SquishyAnalyticsPlugin extends GodotPlugin {
    private static final String TAG = "SquishyAnalytics";
    private static final int MAX_NAME = 40;
    private static final int MAX_STRING_VALUE = 100;

    private FirebaseAnalytics analytics;

    public SquishyAnalyticsPlugin(Godot godot) {
        super(godot);
    }

    @Override
    public String getPluginName() {
        return "SquishyAnalytics";
    }

    private Context appContext() {
        Context ctx = getContext();
        return ctx != null ? ctx.getApplicationContext() : null;
    }

    /** true when Firebase is configured and FirebaseAnalytics is ready (collection still OFF). */
    @UsedByGodot
    public boolean initialize(Dictionary options) {
        if (analytics != null) {
            return true;
        }
        Context ctx = appContext();
        if (ctx == null) {
            Log.w(TAG, "initialize: no context");
            return false;
        }
        try {
            if (FirebaseApp.getApps(ctx).isEmpty()) {
                String appId = text(options, "application_id");
                String apiKey = text(options, "api_key");
                String projectId = text(options, "project_id");
                String senderId = text(options, "gcm_sender_id");
                if (appId.isEmpty() || apiKey.isEmpty() || projectId.isEmpty()) {
                    Log.i(TAG, "Firebase is not configured in this build - analytics disabled");
                    return false;
                }
                FirebaseOptions.Builder builder = new FirebaseOptions.Builder()
                        .setApplicationId(appId).setApiKey(apiKey).setProjectId(projectId);
                if (!senderId.isEmpty()) {
                    builder.setGcmSenderId(senderId);
                }
                FirebaseApp.initializeApp(ctx, builder.build());
            }
            analytics = FirebaseAnalytics.getInstance(ctx);
            // The setting persists across launches: start every process OFF until the game allows it again.
            analytics.setAnalyticsCollectionEnabled(false);
            applyConsent(false);
            return true;
        } catch (Exception e) {
            Log.w(TAG, "initialize failed - analytics disabled: " + e.getClass().getSimpleName());
            analytics = null;
            return false;
        }
    }

    @UsedByGodot
    public void set_collection_enabled(boolean enabled) {
        if (analytics != null) {
            analytics.setAnalyticsCollectionEnabled(enabled);
        }
    }

    @UsedByGodot
    public void set_consent(boolean analyticsStorageGranted) {
        if (analytics != null) {
            applyConsent(analyticsStorageGranted);
        }
    }

    private void applyConsent(boolean analyticsStorageGranted) {
        Map<FirebaseAnalytics.ConsentType, FirebaseAnalytics.ConsentStatus> consent =
                new EnumMap<>(FirebaseAnalytics.ConsentType.class);
        consent.put(FirebaseAnalytics.ConsentType.ANALYTICS_STORAGE, analyticsStorageGranted
                ? FirebaseAnalytics.ConsentStatus.GRANTED : FirebaseAnalytics.ConsentStatus.DENIED);
        consent.put(FirebaseAnalytics.ConsentType.AD_STORAGE, FirebaseAnalytics.ConsentStatus.DENIED);
        consent.put(FirebaseAnalytics.ConsentType.AD_USER_DATA, FirebaseAnalytics.ConsentStatus.DENIED);
        consent.put(FirebaseAnalytics.ConsentType.AD_PERSONALIZATION, FirebaseAnalytics.ConsentStatus.DENIED);
        analytics.setConsent(consent);
    }

    @UsedByGodot
    public void log_event(String name, Dictionary params) {
        if (analytics == null || name == null || name.isEmpty() || name.length() > MAX_NAME) {
            return;
        }
        Bundle bundle = new Bundle();
        if (params != null) {
            for (Map.Entry<String, Object> entry : params.entrySet()) {
                String key = entry.getKey();
                Object value = entry.getValue();
                if (key == null || key.isEmpty() || key.length() > MAX_NAME || value == null) {
                    continue;
                }
                if (value instanceof Boolean) {
                    bundle.putLong(key, ((Boolean) value) ? 1L : 0L);
                } else if (value instanceof Double || value instanceof Float) {
                    bundle.putDouble(key, ((Number) value).doubleValue());
                } else if (value instanceof Number) {
                    bundle.putLong(key, ((Number) value).longValue());
                } else if (value instanceof String) {
                    String s = (String) value;
                    bundle.putString(key, s.length() > MAX_STRING_VALUE ? s.substring(0, MAX_STRING_VALUE) : s);
                }
            }
        }
        analytics.logEvent(name, bundle);
    }

    /** IAB TCF v2 keys written by the UMP SDK into the default SharedPreferences (read only). */
    @UsedByGodot
    public Dictionary get_tcf_consent() {
        Dictionary out = new Dictionary();
        out.put("gdpr_applies", -1);
        out.put("purpose1", -1);
        Context ctx = appContext();
        if (ctx == null) {
            return out;
        }
        try {
            SharedPreferences prefs = ctx.getSharedPreferences(ctx.getPackageName() + "_preferences",
                    Context.MODE_PRIVATE);
            if (prefs.contains("IABTCF_gdprApplies")) {
                out.put("gdpr_applies", readInt(prefs, "IABTCF_gdprApplies") == 1 ? 1 : 0);
            }
            String purposes = prefs.getString("IABTCF_PurposeConsents", null);
            if (purposes != null && !purposes.isEmpty()) {
                out.put("purpose1", purposes.charAt(0) == '1' ? 1 : 0);
            }
        } catch (Exception e) {
            Log.w(TAG, "get_tcf_consent failed: " + e.getClass().getSimpleName());
        }
        return out;
    }

    private static int readInt(SharedPreferences prefs, String key) {
        try {
            return prefs.getInt(key, -1);
        } catch (ClassCastException e) {
            try {
                return Integer.parseInt(prefs.getString(key, "-1"));
            } catch (Exception ignored) {
                return -1;
            }
        }
    }

    private static String text(Dictionary options, String key) {
        if (options == null) {
            return "";
        }
        Object value = options.get(key);
        return value instanceof String ? ((String) value).trim() : "";
    }
}
