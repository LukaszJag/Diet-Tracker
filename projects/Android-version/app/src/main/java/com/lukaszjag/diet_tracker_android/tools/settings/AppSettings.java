package com.lukaszjag.diet_tracker_android.tools.settings;

import android.content.Context;
import android.content.SharedPreferences;
import android.graphics.Color;
import android.util.Log;

import com.lukaszjag.diet_tracker_android.tools.cloud_data_tools.AzureDataCallback;
import com.lukaszjag.diet_tracker_android.tools.cloud_data_tools.GetFromSQLDatabase;
import com.lukaszjag.diet_tracker_android.tools.sql_tools.QueryMaker;
import com.lukaszjag.diet_tracker_android.tools.sql_tools.RowInTable;

import java.util.ArrayList;
import java.util.HashMap;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

public class AppSettings {
    private static final String TAG = "AppSettingsSync";
    private static final String PREF_NAME = "DietTrackerAppSettings";
    private static final String WIDGET_PREFS_NAME = "DietWidgetPrefs";

    public static final String KEY_BUTTON_BG_COLOR = "app_button_bg_color";
    public static final String KEY_CALENDAR_HEATMAP_COLOR = "calendar_heatmap_color";
    public static final String KEY_CALENDAR_SCALE = "calendar_ui_scale";
    public static final String KEY_WIDGET_BG_COLOR = "widget_bg_color";
    public static final String KEY_NOTE_CATEGORY_COLOR_PREFIX = "note_category_color_";
    public static final String KEY_NOTES_UI_PREFIX = "notes_ui_";

    // Defaults
    public static final int DEFAULT_BUTTON_COLOR = Color.parseColor("#4253A6");
    public static final int DEFAULT_HEATMAP_COLOR = Color.parseColor("#4CAF50"); // Green
    public static final float DEFAULT_CALENDAR_SCALE = 1.0f; // 100%
    public static final int DEFAULT_NOTE_BG_COLOR = Color.parseColor("#EEEEEE");

    public interface SyncCallback {
        void onComplete(boolean success);
    }

    // --- LOCAL READ / WRITE ---

    public static int getButtonColor(Context context) {
        SharedPreferences prefs = context.getSharedPreferences(PREF_NAME, Context.MODE_PRIVATE);
        return prefs.getInt(KEY_BUTTON_BG_COLOR, DEFAULT_BUTTON_COLOR);
    }

    public static void setButtonColor(Context context, int color) {
        SharedPreferences prefs = context.getSharedPreferences(PREF_NAME, Context.MODE_PRIVATE);
        prefs.edit().putInt(KEY_BUTTON_BG_COLOR, color).apply();
    }

    public static int getCalendarHeatmapColor(Context context) {
        SharedPreferences prefs = context.getSharedPreferences(PREF_NAME, Context.MODE_PRIVATE);
        return prefs.getInt(KEY_CALENDAR_HEATMAP_COLOR, DEFAULT_HEATMAP_COLOR);
    }

    public static void setCalendarHeatmapColor(Context context, int color) {
        SharedPreferences prefs = context.getSharedPreferences(PREF_NAME, Context.MODE_PRIVATE);
        prefs.edit().putInt(KEY_CALENDAR_HEATMAP_COLOR, color).apply();
    }

    public static float getCalendarScale(Context context) {
        SharedPreferences prefs = context.getSharedPreferences(PREF_NAME, Context.MODE_PRIVATE);
        return prefs.getFloat(KEY_CALENDAR_SCALE, DEFAULT_CALENDAR_SCALE);
    }

    public static void setCalendarScale(Context context, float scale) {
        SharedPreferences prefs = context.getSharedPreferences(PREF_NAME, Context.MODE_PRIVATE);
        prefs.edit().putFloat(KEY_CALENDAR_SCALE, scale).apply();
    }

    public static int getWidgetBgColor(Context context) {
        SharedPreferences appPrefs = context.getSharedPreferences(PREF_NAME, Context.MODE_PRIVATE);
        if (appPrefs.contains(KEY_WIDGET_BG_COLOR)) {
            return appPrefs.getInt(KEY_WIDGET_BG_COLOR, Color.WHITE);
        }
        SharedPreferences widgetPrefs = context.getSharedPreferences(WIDGET_PREFS_NAME, Context.MODE_PRIVATE);
        return widgetPrefs.getInt(KEY_WIDGET_BG_COLOR, Color.WHITE);
    }

    public static void setWidgetBgColor(Context context, int color) {
        context.getSharedPreferences(PREF_NAME, Context.MODE_PRIVATE)
                .edit().putInt(KEY_WIDGET_BG_COLOR, color).apply();
        context.getSharedPreferences(WIDGET_PREFS_NAME, Context.MODE_PRIVATE)
                .edit().putInt(KEY_WIDGET_BG_COLOR, color).apply();
    }

    public static void setWidgetBgColorWithSync(Context context, int color, SyncCallback callback) {
        final Context appContext = context.getApplicationContext();
        setWidgetBgColor(appContext, color);

        String query = QueryMaker.upsertAppSettingQuery(KEY_WIDGET_BG_COLOR, colorToHex(color));
        GetFromSQLDatabase.runAzureQueryAIChat(query, new AzureDataCallback() {
            @Override
            public void onSuccess(ArrayList<RowInTable> resultTable) {
                if (callback != null) callback.onComplete(true);
            }

            @Override
            public void onFailure(String errorMessage) {
                Log.e(TAG, "Failed to sync widget color: " + errorMessage);
                if (callback != null) callback.onComplete(false);
            }
        });
    }

    public static int getNoteCategoryColor(Context context, String mainCategory) {
        int fallback = getAppColorByKey(context, AppColorConfig.KEY_NOTE_DEFAULT_BG);
        if (mainCategory == null || mainCategory.trim().isEmpty()) {
            return fallback;
        }
        SharedPreferences prefs = context.getSharedPreferences(PREF_NAME, Context.MODE_PRIVATE);
        return prefs.getInt(KEY_NOTE_CATEGORY_COLOR_PREFIX + mainCategory.trim(), fallback);
    }

    public static void setNoteCategoryColor(Context context, String mainCategory, int color) {
        if (mainCategory == null || mainCategory.trim().isEmpty()) return;
        SharedPreferences prefs = context.getSharedPreferences(PREF_NAME, Context.MODE_PRIVATE);
        prefs.edit().putInt(KEY_NOTE_CATEGORY_COLOR_PREFIX + mainCategory.trim(), color).apply();
    }

    public static void resetNoteCategoryColor(Context context, String mainCategory) {
        if (mainCategory == null || mainCategory.trim().isEmpty()) return;
        SharedPreferences prefs = context.getSharedPreferences(PREF_NAME, Context.MODE_PRIVATE);
        prefs.edit().remove(KEY_NOTE_CATEGORY_COLOR_PREFIX + mainCategory.trim()).apply();
    }

    public static void resetAllNoteCategoryColors(Context context, List<String> mainCategories) {
        if (mainCategories == null) return;
        SharedPreferences prefs = context.getSharedPreferences(PREF_NAME, Context.MODE_PRIVATE);
        SharedPreferences.Editor editor = prefs.edit();
        for (String cat : mainCategories) {
            if (cat != null && !cat.trim().isEmpty()) {
                editor.remove(KEY_NOTE_CATEGORY_COLOR_PREFIX + cat.trim());
            }
        }
        editor.apply();
    }

    // --- ALL APP COLORS ---

    public static int getAppColor(Context context, AppColorConfig.ColorSpec spec) {
        if (spec == null) return Color.WHITE;
        if (KEY_WIDGET_BG_COLOR.equals(spec.key)) {
            return getWidgetBgColor(context);
        }
        int defVal = AppColorConfig.getDefaultColor(context, spec);
        SharedPreferences prefs = context.getSharedPreferences(PREF_NAME, Context.MODE_PRIVATE);
        return prefs.getInt(spec.key, defVal);
    }

    public static int getAppColorByKey(Context context, String key) {
        if (KEY_WIDGET_BG_COLOR.equals(key)) {
            return getWidgetBgColor(context);
        }
        AppColorConfig.ColorSpec spec = AppColorConfig.findByKey(key);
        if (spec != null) {
            return getAppColor(context, spec);
        }
        SharedPreferences prefs = context.getSharedPreferences(PREF_NAME, Context.MODE_PRIVATE);
        return prefs.getInt(key, DEFAULT_BUTTON_COLOR);
    }

    public static Map<String, Integer> getAllAppColors(Context context) {
        Map<String, Integer> result = new LinkedHashMap<>();
        for (AppColorConfig.ColorSpec spec : AppColorConfig.SPECS) {
            result.put(spec.key, getAppColor(context, spec));
        }
        return result;
    }

    public static void setAppColor(Context context, String key, int color) {
        if (key == null) return;
        if (KEY_WIDGET_BG_COLOR.equals(key)) {
            setWidgetBgColor(context, color);
            return;
        }
        context.getSharedPreferences(PREF_NAME, Context.MODE_PRIVATE)
                .edit().putInt(key, color).apply();
    }

    public static void saveAllAppColorsWithSync(Context context, Map<String, Integer> colors, SyncCallback callback) {
        final Context appContext = context.getApplicationContext();
        SharedPreferences prefs = appContext.getSharedPreferences(PREF_NAME, Context.MODE_PRIVATE);
        SharedPreferences.Editor editor = prefs.edit();
        Map<String, String> sqlSettings = new LinkedHashMap<>();

        if (colors != null) {
            for (Map.Entry<String, Integer> entry : colors.entrySet()) {
                String key = entry.getKey();
                Integer color = entry.getValue();
                if (key == null || color == null) continue;
                editor.putInt(key, color);
                if (KEY_WIDGET_BG_COLOR.equals(key)) {
                    appContext.getSharedPreferences(WIDGET_PREFS_NAME, Context.MODE_PRIVATE)
                            .edit().putInt(KEY_WIDGET_BG_COLOR, color).apply();
                }
                sqlSettings.put(key, colorToHex(color));
            }
        }
        editor.apply();

        String query = QueryMaker.upsertMultipleAppSettingsQuery(sqlSettings);
        GetFromSQLDatabase.runAzureQueryAIChat(query, new AzureDataCallback() {
            @Override
            public void onSuccess(ArrayList<RowInTable> resultTable) {
                if (callback != null) callback.onComplete(true);
            }

            @Override
            public void onFailure(String errorMessage) {
                Log.e(TAG, "Failed to sync app colors: " + errorMessage);
                if (callback != null) callback.onComplete(false);
            }
        });
    }

    public static void resetAllAppColors(Context context) {
        SharedPreferences prefs = context.getSharedPreferences(PREF_NAME, Context.MODE_PRIVATE);
        SharedPreferences.Editor editor = prefs.edit();
        for (AppColorConfig.ColorSpec spec : AppColorConfig.SPECS) {
            editor.remove(spec.key);
        }
        editor.apply();

        context.getSharedPreferences(WIDGET_PREFS_NAME, Context.MODE_PRIVATE)
                .edit().remove(KEY_WIDGET_BG_COLOR).apply();
    }

    public static void resetAllAppColorsWithSync(Context context, SyncCallback callback) {
        final Context appContext = context.getApplicationContext();
        resetAllAppColors(appContext);

        List<String> keys = new ArrayList<>();
        for (AppColorConfig.ColorSpec spec : AppColorConfig.SPECS) {
            keys.add(spec.key);
        }
        String query = QueryMaker.deleteAppSettingsByKeysQuery(keys);
        GetFromSQLDatabase.runAzureQueryAIChat(query, new AzureDataCallback() {
            @Override
            public void onSuccess(ArrayList<RowInTable> resultTable) {
                if (callback != null) callback.onComplete(true);
            }

            @Override
            public void onFailure(String errorMessage) {
                Log.e(TAG, "Failed to reset app colors in Azure: " + errorMessage);
                if (callback != null) callback.onComplete(false);
            }
        });
    }

    // --- NOTES UI & CHECKBOX SIZES ---

    public static float getNotesUiSize(Context context, NotesUiSizeConfig.SizeSpec spec) {
        if (spec == null) return 0f;
        float defVal = NotesUiSizeConfig.getDefaultValue(context, spec);
        SharedPreferences prefs = context.getSharedPreferences(PREF_NAME, Context.MODE_PRIVATE);
        return prefs.getFloat(spec.key, defVal);
    }

    public static float getNotesUiSizeByKey(Context context, String key) {
        NotesUiSizeConfig.SizeSpec spec = NotesUiSizeConfig.findByKey(key);
        return getNotesUiSize(context, spec);
    }

    public static Map<String, Float> getAllNotesUiSizes(Context context) {
        Map<String, Float> result = new LinkedHashMap<>();
        for (NotesUiSizeConfig.SizeSpec spec : NotesUiSizeConfig.SPECS) {
            result.put(spec.key, getNotesUiSize(context, spec));
        }
        return result;
    }

    public static void setNotesUiSize(Context context, String key, float value) {
        if (key == null || !key.startsWith(KEY_NOTES_UI_PREFIX)) return;
        NotesUiSizeConfig.SizeSpec spec = NotesUiSizeConfig.findByKey(key);
        float safeVal = (spec != null) ? NotesUiSizeConfig.clamp(spec, value) : value;
        SharedPreferences prefs = context.getSharedPreferences(PREF_NAME, Context.MODE_PRIVATE);
        prefs.edit().putFloat(key, safeVal).apply();
    }

    public static void resetAllNotesUiSizes(Context context) {
        SharedPreferences prefs = context.getSharedPreferences(PREF_NAME, Context.MODE_PRIVATE);
        SharedPreferences.Editor editor = prefs.edit();
        for (String existingKey : prefs.getAll().keySet()) {
            if (existingKey.startsWith(KEY_NOTES_UI_PREFIX)) {
                editor.remove(existingKey);
            }
        }
        editor.apply();
    }

    public static void saveNotesUiSizesWithSync(Context context, Map<String, Float> values, SyncCallback callback) {
        final Context appContext = context.getApplicationContext();
        SharedPreferences prefs = appContext.getSharedPreferences(PREF_NAME, Context.MODE_PRIVATE);
        SharedPreferences.Editor editor = prefs.edit();
        Map<String, String> sqlSettings = new LinkedHashMap<>();

        if (values != null) {
            for (Map.Entry<String, Float> entry : values.entrySet()) {
                String key = entry.getKey();
                Float rawVal = entry.getValue();
                if (key == null || !key.startsWith(KEY_NOTES_UI_PREFIX) || rawVal == null) continue;

                NotesUiSizeConfig.SizeSpec spec = NotesUiSizeConfig.findByKey(key);
                float safeVal = (spec != null) ? NotesUiSizeConfig.clamp(spec, rawVal) : rawVal;
                editor.putFloat(key, safeVal);
                sqlSettings.put(key, NotesUiSizeConfig.formatValue(safeVal));
            }
        }
        editor.apply();

        String query = QueryMaker.upsertMultipleAppSettingsQuery(sqlSettings);
        GetFromSQLDatabase.runAzureQueryAIChat(query, new AzureDataCallback() {
            @Override
            public void onSuccess(ArrayList<RowInTable> resultTable) {
                if (callback != null) callback.onComplete(true);
            }

            @Override
            public void onFailure(String errorMessage) {
                Log.e(TAG, "Failed to sync Notes UI sizes: " + errorMessage);
                if (callback != null) callback.onComplete(false);
            }
        });
    }

    public static void resetAllNotesUiSizesWithSync(Context context, SyncCallback callback) {
        final Context appContext = context.getApplicationContext();
        resetAllNotesUiSizes(appContext);

        String query = QueryMaker.deleteAppSettingsByPrefixQuery(KEY_NOTES_UI_PREFIX);
        GetFromSQLDatabase.runAzureQueryAIChat(query, new AzureDataCallback() {
            @Override
            public void onSuccess(ArrayList<RowInTable> resultTable) {
                if (callback != null) callback.onComplete(true);
            }

            @Override
            public void onFailure(String errorMessage) {
                Log.e(TAG, "Failed to reset Notes UI sizes in Azure: " + errorMessage);
                if (callback != null) callback.onComplete(false);
            }
        });
    }

    // --- AZURE SQL SYNC ---

    public static String colorToHex(int color) {
        return String.format("#%06X", (0xFFFFFF & color));
    }

    public static void setNoteCategoryColorWithSync(Context context, String mainCategory, int color, SyncCallback callback) {
        if (mainCategory == null || mainCategory.trim().isEmpty()) return;
        final Context appContext = context.getApplicationContext();

        // Save locally immediately
        setNoteCategoryColor(appContext, mainCategory, color);

        // Push to Azure SQL
        String key = KEY_NOTE_CATEGORY_COLOR_PREFIX + mainCategory.trim();
        String hex = colorToHex(color);
        String query = QueryMaker.upsertAppSettingQuery(key, hex);

        GetFromSQLDatabase.runAzureQueryAIChat(query, new AzureDataCallback() {
            @Override
            public void onSuccess(ArrayList<RowInTable> resultTable) {
                if (callback != null) callback.onComplete(true);
            }

            @Override
            public void onFailure(String errorMessage) {
                Log.e(TAG, "Failed to sync category color: " + errorMessage);
                if (callback != null) callback.onComplete(false);
            }
        });
    }

    public static void resetNoteCategoryColorWithSync(Context context, String mainCategory, SyncCallback callback) {
        if (mainCategory == null || mainCategory.trim().isEmpty()) return;
        final Context appContext = context.getApplicationContext();

        resetNoteCategoryColor(appContext, mainCategory);

        String key = KEY_NOTE_CATEGORY_COLOR_PREFIX + mainCategory.trim();
        String query = QueryMaker.deleteAppSettingQuery(key);

        GetFromSQLDatabase.runAzureQueryAIChat(query, new AzureDataCallback() {
            @Override
            public void onSuccess(ArrayList<RowInTable> resultTable) {
                if (callback != null) callback.onComplete(true);
            }

            @Override
            public void onFailure(String errorMessage) {
                Log.e(TAG, "Failed to reset category color in Azure: " + errorMessage);
                if (callback != null) callback.onComplete(false);
            }
        });
    }

    public static void resetAllNoteCategoryColorsWithSync(Context context, List<String> mainCategories, SyncCallback callback) {
        final Context appContext = context.getApplicationContext();

        resetAllNoteCategoryColors(appContext, mainCategories);

        String query = QueryMaker.deleteAppSettingsByPrefixQuery(KEY_NOTE_CATEGORY_COLOR_PREFIX);
        GetFromSQLDatabase.runAzureQueryAIChat(query, new AzureDataCallback() {
            @Override
            public void onSuccess(ArrayList<RowInTable> resultTable) {
                if (callback != null) callback.onComplete(true);
            }

            @Override
            public void onFailure(String errorMessage) {
                Log.e(TAG, "Failed to reset all category colors in Azure: " + errorMessage);
                if (callback != null) callback.onComplete(false);
            }
        });
    }

    public static void saveAppAndCalendarSettingsWithSync(Context context, int buttonColor, int heatmapColor, float scale, SyncCallback callback) {
        final Context appContext = context.getApplicationContext();

        setButtonColor(appContext, buttonColor);
        setCalendarHeatmapColor(appContext, heatmapColor);
        setCalendarScale(appContext, scale);

        Map<String, String> settingsMap = new HashMap<>();
        settingsMap.put(KEY_BUTTON_BG_COLOR, colorToHex(buttonColor));
        settingsMap.put(KEY_CALENDAR_HEATMAP_COLOR, colorToHex(heatmapColor));
        settingsMap.put(KEY_CALENDAR_SCALE, String.valueOf(scale));

        String query = QueryMaker.upsertMultipleAppSettingsQuery(settingsMap);
        GetFromSQLDatabase.runAzureQueryAIChat(query, new AzureDataCallback() {
            @Override
            public void onSuccess(ArrayList<RowInTable> resultTable) {
                if (callback != null) callback.onComplete(true);
            }

            @Override
            public void onFailure(String errorMessage) {
                Log.e(TAG, "Failed to sync app settings: " + errorMessage);
                if (callback != null) callback.onComplete(false);
            }
        });
    }

    public static void syncFromAzure(Context context, SyncCallback callback) {
        final Context appContext = context.getApplicationContext();
        String query = QueryMaker.getAllAppSettingsQuery();

        GetFromSQLDatabase.runAzureQueryAIChat(query, new AzureDataCallback() {
            @Override
            public void onSuccess(ArrayList<RowInTable> resultTable) {
                SharedPreferences prefs = appContext.getSharedPreferences(PREF_NAME, Context.MODE_PRIVATE);
                SharedPreferences.Editor editor = prefs.edit();

                // Clear old cached note category colors, Notes UI sizes, and App colors
                for (String existingKey : prefs.getAll().keySet()) {
                    if (existingKey.startsWith(KEY_NOTE_CATEGORY_COLOR_PREFIX)
                            || existingKey.startsWith(KEY_NOTES_UI_PREFIX)) {
                        editor.remove(existingKey);
                    }
                }
                for (AppColorConfig.ColorSpec spec : AppColorConfig.SPECS) {
                    editor.remove(spec.key);
                }

                boolean hasWidgetBgInCloud = false;
                int cloudWidgetBg = Color.WHITE;

                if (resultTable != null) {
                    for (RowInTable row : resultTable) {
                        String key = row.getValue("setting_key");
                        String value = row.getValue("setting_value");

                        if (key == null || value == null || "null".equalsIgnoreCase(value)) continue;

                        try {
                            if (KEY_CALENDAR_SCALE.equals(key)) {
                                editor.putFloat(KEY_CALENDAR_SCALE, Float.parseFloat(value));
                            } else if (key.startsWith(KEY_NOTE_CATEGORY_COLOR_PREFIX)) {
                                editor.putInt(key, Color.parseColor(value));
                            } else if (key.startsWith(KEY_NOTES_UI_PREFIX)) {
                                NotesUiSizeConfig.SizeSpec spec = NotesUiSizeConfig.findByKey(key);
                                float parsedVal = Float.parseFloat(value);
                                if (spec != null) {
                                    parsedVal = NotesUiSizeConfig.clamp(spec, parsedVal);
                                }
                                editor.putFloat(key, parsedVal);
                            } else if (AppColorConfig.findByKey(key) != null) {
                                int parsedColor = Color.parseColor(value);
                                editor.putInt(key, parsedColor);
                                if (KEY_WIDGET_BG_COLOR.equals(key)) {
                                    hasWidgetBgInCloud = true;
                                    cloudWidgetBg = parsedColor;
                                }
                            }
                        } catch (Exception e) {
                            Log.e(TAG, "Skipping invalid setting value for " + key + ": " + value);
                        }
                    }
                }

                editor.apply();

                SharedPreferences.Editor widgetEditor = appContext.getSharedPreferences(WIDGET_PREFS_NAME, Context.MODE_PRIVATE).edit();
                if (hasWidgetBgInCloud) {
                    widgetEditor.putInt(KEY_WIDGET_BG_COLOR, cloudWidgetBg);
                } else {
                    widgetEditor.remove(KEY_WIDGET_BG_COLOR);
                }
                widgetEditor.apply();

                if (callback != null) callback.onComplete(true);
            }

            @Override
            public void onFailure(String errorMessage) {
                Log.e(TAG, "Failed to pull settings from Azure: " + errorMessage);
                if (callback != null) callback.onComplete(false);
            }
        });
    }
}
