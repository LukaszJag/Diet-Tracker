package com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.learning;

import android.content.Context;
import android.util.Log;

import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.StatsDurationParser;

import org.json.JSONObject;

import java.io.ByteArrayOutputStream;
import java.io.File;
import java.io.FileInputStream;
import java.io.FileOutputStream;
import java.nio.charset.StandardCharsets;

public class LearningExcelStorage {

    private static final String TAG = "LearningExcelStorage";
    private static final String DIR_NAME = "daily_stats/learning_excel";
    private static final String TEMPLATE_DIR = "daily_stats/templates";
    private static final String TEMPLATE_FILE = "learning_excel_template.json";

    private static File getDayFile(Context context, String sqlDate) {
        File dir = new File(context.getFilesDir(), DIR_NAME);
        if (!dir.exists()) dir.mkdirs();
        return new File(dir, sqlDate + ".json");
    }

    private static File getTemplateFile(Context context) {
        File dir = new File(context.getFilesDir(), TEMPLATE_DIR);
        if (!dir.exists()) dir.mkdirs();
        return new File(dir, TEMPLATE_FILE);
    }

    public static boolean hasSavedDay(Context context, String sqlDate) {
        return getDayFile(context, sqlDate).exists();
    }

    public static LearningExcelTable loadTable(Context context, String sqlDate) {
        File file = getDayFile(context, sqlDate);
        if (file.exists()) {
            LearningExcelTable loaded = readTable(file);
            if (loaded != null && !loaded.getCategories().isEmpty()) {
                return loaded;
            }
        }
        return loadTemplate(context).copyBlank();
    }

    public static void saveTable(Context context, String sqlDate, LearningExcelTable table) {
        writeTable(getDayFile(context, sqlDate), table);
    }

    public static LearningExcelTable loadTemplate(Context context) {
        File tFile = getTemplateFile(context);
        if (tFile.exists()) {
            LearningExcelTable loaded = readTable(tFile);
            if (loaded != null && !loaded.getCategories().isEmpty()) {
                return loaded;
            }
        }
        return LearningExcelTemplateProvider.buildDefaultExcelTable();
    }

    public static void saveAsTemplate(Context context, LearningExcelTable currentTable) {
        if (currentTable == null) return;
        writeTable(getTemplateFile(context), currentTable.copyBlank());
    }

    public static LearningExcelTable resetDayToTemplate(Context context, String sqlDate) {
        File file = getDayFile(context, sqlDate);
        if (file.exists()) {
            file.delete();
        }
        return loadTemplate(context).copyBlank();
    }

    public static void resetCustomTemplateToDefault(Context context) {
        File tFile = getTemplateFile(context);
        if (tFile.exists()) {
            tFile.delete();
        }
    }

    public static String exportReadableText(String sqlDate, LearningExcelTable table) {
        if (table == null) return "";
        StringBuilder sb = new StringBuilder();
        sb.append("Nauka (Excel) - ").append(sqlDate).append("\n");
        sb.append("Suma: ").append(StatsDurationParser.formatMinutes(table.getTotalMinutes())).append("\n");
        if (!table.getComment().trim().isEmpty()) {
            sb.append("Komentarz: ").append(table.getComment().trim()).append("\n");
        }
        sb.append("\n");

        for (LearningCategory cat : table.getCategories()) {
            int catMins = cat.getTotalMinutes();
            sb.append(cat.getName());
            if (catMins > 0) {
                sb.append(" (").append(StatsDurationParser.formatMinutes(catMins)).append(")");
            }
            sb.append("\n");
            for (LearningSubcategory sub : cat.getSubcategories()) {
                for (LearningActivityRow act : sub.getActivities()) {
                    for (LearningMetric m : act.getMetrics()) {
                        if (m.hasLoggedData()) {
                            sb.append("  ")
                              .append(sub.getNumber()).append(". ").append(sub.getName())
                              .append(" -> ").append(act.getName())
                              .append(": ").append(m.getDisplayText()).append("\n");
                        }
                    }
                }
            }
        }
        return sb.toString();
    }

    private static LearningExcelTable readTable(File file) {
        try (FileInputStream fis = new FileInputStream(file);
             ByteArrayOutputStream baos = new ByteArrayOutputStream()) {
            byte[] buf = new byte[4096];
            int len;
            while ((len = fis.read(buf)) != -1) {
                baos.write(buf, 0, len);
            }
            String json = new String(baos.toByteArray(), StandardCharsets.UTF_8);
            return LearningExcelTable.fromJsonObject(new JSONObject(json));
        } catch (Exception e) {
            Log.e(TAG, "Failed to read LearningExcelTable: " + file.getName(), e);
            return null;
        }
    }

    private static void writeTable(File file, LearningExcelTable table) {
        try (FileOutputStream fos = new FileOutputStream(file)) {
            fos.write(table.toJsonObject().toString(2).getBytes(StandardCharsets.UTF_8));
        } catch (Exception e) {
            Log.e(TAG, "Failed to write LearningExcelTable: " + file.getName(), e);
        }
    }
}