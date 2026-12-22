package com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.general;

import android.content.Context;
import android.util.Log;

import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.DailyStatItem;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.DailyStatSection;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.DailyStatsStorage;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.DailyStatsTemplateProvider;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.StatsDurationParser;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.learning.LearningActivityRow;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.learning.LearningCategory;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.learning.LearningExcelTable;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.learning.LearningMetric;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.learning.LearningSubcategory;

import org.json.JSONObject;

import java.io.ByteArrayOutputStream;
import java.io.File;
import java.io.FileInputStream;
import java.io.FileOutputStream;
import java.nio.charset.StandardCharsets;
import java.util.List;

public class GeneralStatsStorage {

    private static final String TAG = "GeneralStatsStorage";
    private static final String DIR_NAME = "daily_stats/general_stats_excel";
    private static final String TEMPLATE_DIR = "daily_stats/templates";
    private static final String TEMPLATE_FILE = "general_stats_excel_template.json";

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
                loaded.setGeneralStatsMode(true);
                return loaded;
            }
        }

        LearningExcelTable fresh = loadTemplate(context).copyBlank();
        fresh.setGeneralStatsMode(true);

        // Migrate checked status from legacy flat General stats file if present
        if (DailyStatsStorage.hasSavedDay(context, sqlDate, DailyStatSection.GENERAL_STATS)) {
            migrateLegacyCheckedStates(context, sqlDate, fresh);
        }

        return fresh;
    }

    private static void migrateLegacyCheckedStates(Context context, String sqlDate, LearningExcelTable target) {
        List<DailyStatItem> legacy = DailyStatsStorage.loadItems(context, sqlDate, DailyStatSection.GENERAL_STATS);
        for (DailyStatItem oldItem : legacy) {
            if (!oldItem.isChecked()) continue;
            String firstLine = oldItem.getText().split("\n")[0].trim();
            for (LearningCategory cat : target.getCategories()) {
                for (LearningSubcategory sub : cat.getSubcategories()) {
                    String prefix = sub.getNumber().isEmpty() ? sub.getName() : (sub.getNumber() + ". " + sub.getName());
                    if (!prefix.isEmpty() && firstLine.startsWith(prefix)) {
                        sub.setChecked(true);
                    }
                }
            }
        }
    }

    public static void saveTable(Context context, String sqlDate, LearningExcelTable table) {
        if (table == null) return;
        table.setGeneralStatsMode(true);
        writeTable(getDayFile(context, sqlDate), table);
    }

    public static LearningExcelTable loadTemplate(Context context) {
        File tFile = getTemplateFile(context);
        if (tFile.exists()) {
            LearningExcelTable loaded = readTable(tFile);
            if (loaded != null && !loaded.getCategories().isEmpty()) {
                loaded.setGeneralStatsMode(true);
                return loaded;
            }
        }
        return GeneralStatsTemplateProvider.buildDefaultGeneralStatsTable();
    }

    public static void saveAsTemplate(Context context, LearningExcelTable currentTable) {
        if (currentTable == null) return;
        LearningExcelTable blank = currentTable.copyBlank();
        blank.setGeneralStatsMode(true);
        writeTable(getTemplateFile(context), blank);
    }

    public static LearningExcelTable resetDayToTemplate(Context context, String sqlDate) {
        File file = getDayFile(context, sqlDate);
        if (file.exists()) {
            file.delete();
        }
        LearningExcelTable fresh = loadTemplate(context).copyBlank();
        fresh.setGeneralStatsMode(true);
        return fresh;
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
        sb.append("[ ] ").append(DailyStatsTemplateProvider.formatSqlDateToShort(sqlDate)).append("\n");

        int learnMins = table.getEffectiveNaukaMinutes();
        int hobbyMins = table.getEffectiveHobbyMinutes();
        int pages = table.getEffectiveReadingPages();
        int gamingMins = table.getEffectiveGamingMinutes();
        int diffMins = learnMins - gamingMins;

        sb.append("[ ] ").append(table.getCzasNaukiLabel()).append("\n-> ")
          .append(learnMins > 0 ? StatsDurationParser.formatMinutes(learnMins) : "").append("\n");
        sb.append(table.getCzasHobbyLabel()).append("\n-> ")
          .append(hobbyMins > 0 ? StatsDurationParser.formatMinutes(hobbyMins) : "").append("\n");
        sb.append(table.getCzytanieStronLabel()).append("\n-> ")
          .append(pages > 0 ? pages : "").append("\n");
        sb.append(table.getCzasGraniaLabel()).append("\n-> ")
          .append(gamingMins > 0 ? StatsDurationParser.formatMinutes(gamingMins) : "").append("\n");

        sb.append("[ ] ").append(table.getNaukaGranieLabel()).append("\n-> ")
          .append(learnMins > 0 ? StatsDurationParser.formatMinutes(learnMins) : "").append("\n-> ")
          .append(gamingMins > 0 ? StatsDurationParser.formatMinutes(gamingMins) : "").append("\n\n")
          .append(table.getRoznicaLabel()).append("\n-> ")
          .append((learnMins > 0 || gamingMins > 0) ? StatsDurationParser.formatSignedMinutes(diffMins) : "").append("\n");

        boolean emittedNaukaHeader = false;
        for (LearningCategory cat : table.getCategories()) {
            if (cat.getNumber() == 0) {
                sb.append("[ ] ").append(cat.getName()).append("\n- - -> ")
                  .append(table.getOgolneCheckedCount()).append("/").append(table.getOgolneTotalCount()).append("\n");
            } else {
                if (!emittedNaukaHeader) {
                    emittedNaukaHeader = true;
                    sb.append("[ ] ").append(table.getNaukaSectionLabel()).append("\n- - -> ")
                      .append(table.getNaukaCheckedCount()).append("/").append(table.getNaukaTotalCount()).append("\n");
                }
                sb.append("[ ] ").append(cat.getDarkDisplayText()).append("\n");
            }

            for (LearningSubcategory sub : cat.getSubcategories()) {
                sb.append(sub.isChecked() ? "[V] " : "[ ] ");
                if (!sub.getName().trim().isEmpty()) {
                    sb.append(sub.getNumber()).append(". ").append(sub.getName());
                } else {
                    sb.append(sub.getNumber());
                }
                for (LearningActivityRow act : sub.getActivities()) {
                    if (!act.getName().trim().isEmpty()) {
                        sb.append("\n").append(act.getName()).append(":");
                    }
                    for (LearningMetric m : act.getMetrics()) {
                        if (cat.getNumber() == 0 && sub.getActivities().size() == 1 && act.getMetrics().size() == 1) {
                            sb.append(" -> ").append(m.getDisplayText());
                        } else {
                            sb.append("\n-> ").append(m.getDisplayText());
                        }
                    }
                }
                sb.append("\n");
            }
        }
        if (!table.getComment().trim().isEmpty()) {
            sb.append("[ ] ").append(table.getKomentarzLabel()).append(":\n-> ").append(table.getComment().trim()).append("\n");
        }
        return sb.toString().trim();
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
            Log.e(TAG, "Failed to read GeneralStats table: " + file.getName(), e);
            return null;
        }
    }

    private static void writeTable(File file, LearningExcelTable table) {
        try (FileOutputStream fos = new FileOutputStream(file)) {
            fos.write(table.toJsonObject().toString(2).getBytes(StandardCharsets.UTF_8));
        } catch (Exception e) {
            Log.e(TAG, "Failed to write GeneralStats table: " + file.getName(), e);
        }
    }
}