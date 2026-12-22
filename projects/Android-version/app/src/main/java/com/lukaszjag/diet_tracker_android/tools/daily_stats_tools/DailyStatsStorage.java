package com.lukaszjag.diet_tracker_android.tools.daily_stats_tools;

import android.content.Context;
import android.content.SharedPreferences;
import android.util.Log;

import org.json.JSONArray;
import org.json.JSONObject;

import java.io.ByteArrayOutputStream;
import java.io.File;
import java.io.FileInputStream;
import java.io.FileOutputStream;
import java.nio.charset.StandardCharsets;
import java.util.ArrayList;
import java.util.List;

public class DailyStatsStorage {

    private static final String TAG = "DailyStatsStorage";
    private static final String ROOT_DIR = "daily_stats";
    private static final String TEMPLATES_DIR = "templates";
    private static final String PREFS_NAME = "DailyStatsPrefs";
    private static final String KEY_ORIGINAL_DARK_STYLE = "use_original_dark_style";
    private static final String KEY_UI_STYLE_MODE = "ui_style_mode";

    public static final int STYLE_DARK_COLORNOTE = 0;
    public static final int STYLE_EXCEL_COLORS = 1;
    public static final int STYLE_APP_THEME = 2;

    public static int getUiStyleMode(Context context) {
        SharedPreferences prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE);
        if (prefs.contains(KEY_UI_STYLE_MODE)) {
            return prefs.getInt(KEY_UI_STYLE_MODE, STYLE_DARK_COLORNOTE);
        }
        boolean oldDark = prefs.getBoolean(KEY_ORIGINAL_DARK_STYLE, true);
        return oldDark ? STYLE_DARK_COLORNOTE : STYLE_APP_THEME;
    }

    public static void setUiStyleMode(Context context, int mode) {
        context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
                .edit()
                .putInt(KEY_UI_STYLE_MODE, mode)
                .putBoolean(KEY_ORIGINAL_DARK_STYLE, mode != STYLE_APP_THEME)
                .apply();
    }

    public static boolean isOriginalDarkStyle(Context context) {
        return getUiStyleMode(context) != STYLE_APP_THEME;
    }

    public static void setOriginalDarkStyle(Context context, boolean enabled) {
        setUiStyleMode(context, enabled ? STYLE_DARK_COLORNOTE : STYLE_APP_THEME);
    }

    private static File getDailyFile(Context context, String sqlDate, DailyStatSection section) {
        File dir = new File(context.getFilesDir(), ROOT_DIR);
        if (!dir.exists()) dir.mkdirs();
        return new File(dir, sqlDate + "_" + section.getId() + ".json");
    }

    private static File getTemplateFile(Context context, DailyStatSection section) {
        File dir = new File(new File(context.getFilesDir(), ROOT_DIR), TEMPLATES_DIR);
        if (!dir.exists()) dir.mkdirs();
        return new File(dir, section.getId() + "_template.json");
    }

    public static boolean hasSavedDay(Context context, String sqlDate, DailyStatSection section) {
        return getDailyFile(context, sqlDate, section).exists();
    }

    public static List<DailyStatItem> loadItems(Context context, String sqlDate, DailyStatSection section) {
        File dayFile = getDailyFile(context, sqlDate, section);
        if (dayFile.exists()) {
            List<DailyStatItem> loaded = readJsonFile(dayFile);
            if (loaded != null) {
                return cleanLegacyDashes(loaded);
            }
        }
        return DailyStatsTemplateProvider.instantiateTemplate(loadTemplate(context, section), sqlDate);
    }

    public static void saveItems(Context context, String sqlDate, DailyStatSection section, List<DailyStatItem> items) {
        File dayFile = getDailyFile(context, sqlDate, section);
        writeJsonFile(dayFile, items);
    }

    public static List<DailyStatItem> loadTemplate(Context context, DailyStatSection section) {
        File templateFile = getTemplateFile(context, section);
        if (templateFile.exists()) {
            List<DailyStatItem> loaded = readJsonFile(templateFile);
            if (loaded != null && !loaded.isEmpty()) {
                return cleanLegacyDashes(loaded);
            }
        }
        return DailyStatsTemplateProvider.getDefaultTemplate(section);
    }

    public static void saveAsTemplate(Context context, DailyStatSection section, List<DailyStatItem> currentItems) {
        List<DailyStatItem> templateItems = new ArrayList<>();
        if (currentItems != null) {
            for (DailyStatItem item : currentItems) {
                String text = item.getText();
                text = text.replaceFirst(
                        "^(?:----------\\s+)?\\d{2}\\.\\d{2}\\.\\d{2}\\s*$",
                        DailyStatsTemplateProvider.DATE_PLACEHOLDER
                );
                templateItems.add(new DailyStatItem(text, false));
            }
        }
        writeJsonFile(getTemplateFile(context, section), templateItems);
    }

    public static List<DailyStatItem> resetDayToTemplate(Context context, String sqlDate, DailyStatSection section) {
        File dayFile = getDailyFile(context, sqlDate, section);
        if (dayFile.exists()) {
            dayFile.delete();
        }
        return DailyStatsTemplateProvider.instantiateTemplate(loadTemplate(context, section), sqlDate);
    }

    public static void resetCustomTemplateToDefault(Context context, DailyStatSection section) {
        File templateFile = getTemplateFile(context, section);
        if (templateFile.exists()) {
            templateFile.delete();
        }
    }

    public static List<DailyStatItem> cleanLegacyDashes(List<DailyStatItem> items) {
        List<DailyStatItem> cleaned = new ArrayList<>();
        if (items == null) return cleaned;
        for (DailyStatItem item : items) {
            if (item.isPureSeparatorLine()) continue;
            String t = stripLongDashes(item.getText());
            if (!t.isEmpty()) {
                cleaned.add(new DailyStatItem(item.getId(), t, item.isChecked()));
            }
        }
        return cleaned;
    }

    public static String stripLongDashes(String text) {
        if (text == null) return "";
        String[] lines = text.split("\n", -1);
        for (int i = 0; i < lines.length; i++) {
            String line = lines[i];
            if (line.matches(".*-{4,}.*")) {
                String trimmed = line.trim();
                if (trimmed.matches("^(?:-\\s*->\\s*)?(\\d+)\\s+-{4,}\\s*(.+)$")) {
                    line = trimmed.replaceFirst("^(?:-\\s*->\\s*)?(\\d+)\\s+-{4,}\\s*(.+)$", "$1 - $2");
                } else {
                    line = trimmed.replaceAll("-{4,}", "").replaceAll("\\s{2,}", " ").trim();
                }
                lines[i] = line;
            }
        }
        return String.join("\n", lines).trim();
    }

    private static List<DailyStatItem> readJsonFile(File file) {
        try (FileInputStream fis = new FileInputStream(file);
             ByteArrayOutputStream baos = new ByteArrayOutputStream()) {
            byte[] buffer = new byte[4096];
            int len;
            while ((len = fis.read(buffer)) != -1) {
                baos.write(buffer, 0, len);
            }
            String jsonStr = new String(baos.toByteArray(), StandardCharsets.UTF_8);
            JSONArray array = new JSONArray(jsonStr);
            List<DailyStatItem> list = new ArrayList<>();
            for (int i = 0; i < array.length(); i++) {
                JSONObject obj = array.getJSONObject(i);
                DailyStatItem item = DailyStatItem.fromJsonObject(obj);
                if (item != null) {
                    list.add(item);
                }
            }
            return list;
        } catch (Exception e) {
            Log.e(TAG, "Error reading file: " + file.getName(), e);
            return null;
        }
    }

    private static void writeJsonFile(File file, List<DailyStatItem> items) {
        try {
            JSONArray array = new JSONArray();
            if (items != null) {
                for (DailyStatItem item : items) {
                    array.put(item.toJsonObject());
                }
            }
            try (FileOutputStream fos = new FileOutputStream(file)) {
                fos.write(array.toString(2).getBytes(StandardCharsets.UTF_8));
            }
        } catch (Exception e) {
            Log.e(TAG, "Error writing file: " + file.getName(), e);
        }
    }
}