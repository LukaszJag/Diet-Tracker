package com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.gaming;

import android.content.Context;
import android.util.Log;

import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.ColorNoteParser;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.DailyStatItem;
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
import java.util.Collections;
import java.util.List;
import java.util.Locale;
import java.util.regex.Matcher;
import java.util.regex.Pattern;

public class GamingStorage {

    private static final String TAG = "GamingStorage";
    private static final String DIR_NAME = "daily_stats/gaming_excel";
    private static final String TEMPLATE_DIR = "daily_stats/templates";
    private static final String TEMPLATE_FILE = "gaming_excel_template.json";
    private static final Pattern NUMBERED_GAME_PATTERN = Pattern.compile("^(\\d+)\\.\\s*(.+)$");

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
                loaded.setGamingMode(true);
                return loaded;
            }
        }
        LearningExcelTable fresh = loadTemplate(context).copyBlank();
        fresh.setGamingMode(true);
        return fresh;
    }

    public static void saveTable(Context context, String sqlDate, LearningExcelTable table) {
        if (table == null) return;
        table.setGamingMode(true);
        writeTable(getDayFile(context, sqlDate), table);
    }

    public static LearningExcelTable loadTemplate(Context context) {
        File tFile = getTemplateFile(context);
        if (tFile.exists()) {
            LearningExcelTable loaded = readTable(tFile);
            if (loaded != null && !loaded.getCategories().isEmpty()) {
                loaded.setGamingMode(true);
                return loaded;
            }
        }
        return GamingTemplateProvider.buildDefaultGamingTable();
    }

    public static void saveAsTemplate(Context context, LearningExcelTable currentTable) {
        if (currentTable == null) return;
        LearningExcelTable blank = currentTable.copyBlank();
        blank.setGamingMode(true);
        writeTable(getTemplateFile(context), blank);
    }

    public static LearningExcelTable resetDayToTemplate(Context context, String sqlDate) {
        File file = getDayFile(context, sqlDate);
        if (file.exists()) {
            file.delete();
        }
        LearningExcelTable fresh = loadTemplate(context).copyBlank();
        fresh.setGamingMode(true);
        return fresh;
    }

    public static void resetCustomTemplateToDefault(Context context) {
        File tFile = getTemplateFile(context);
        if (tFile.exists()) {
            tFile.delete();
        }
    }

    public static LearningExcelTable importFromColorNoteText(String rawText) {
        LearningExcelTable table = GamingTemplateProvider.buildDefaultGamingTable();
        List<LearningSubcategory> games = table.getCategories().get(0).getSubcategories();

        List<DailyStatItem> items = ColorNoteParser.parse(rawText);
        int autoNum = 1;
        for (DailyStatItem item : items) {
            if (item.isPureSeparatorLine() || item.isSummaryOrHeaderBlock()) continue;
            String trimmed = item.getText().trim();
            if (trimmed.isEmpty() || trimmed.equalsIgnoreCase("Granie")) continue;

            String[] lines = trimmed.split("\n", -1);
            String first = lines[0].trim();
            String num = String.valueOf(autoNum);
            String name = first;

            Matcher m = NUMBERED_GAME_PATTERN.matcher(first);
            if (m.matches()) {
                num = m.group(1);
                name = m.group(2).trim();
            }
            autoNum++;

            String target = "x'";
            int loggedMins = 0;
            boolean parsedTimeLine = false;
            StringBuilder commentSb = new StringBuilder();
            for (int i = 1; i < lines.length; i++) {
                String ln = lines[i].trim();
                if (ln.isEmpty()) continue;

                String lower = ln.toLowerCase(Locale.ROOT);
                if (lower.startsWith("komentarz:") || lower.startsWith("comment:")) {
                    String cVal = ln.substring(ln.indexOf(':') + 1).trim();
                    if (!cVal.isEmpty()) {
                        if (commentSb.length() > 0) commentSb.append("\n");
                        commentSb.append(cVal);
                    }
                    continue;
                }

                if (!parsedTimeLine && (ln.contains("'") || ln.contains("\"") || ln.contains("/") || ln.startsWith("->"))) {
                    int slashIdx = ln.indexOf('/');
                    if (slashIdx >= 0 && slashIdx + 1 < ln.length()) {
                        target = ln.substring(slashIdx + 1).trim();
                    }
                    loggedMins = StatsDurationParser.parseDurationMinutes(ln);
                    parsedTimeLine = true;
                } else {
                    String cLine = ln.startsWith("->") ? ln.substring(2).trim() : ln;
                    if (!cLine.isEmpty()) {
                        if (commentSb.length() > 0) commentSb.append("\n");
                        commentSb.append(cLine);
                    }
                }
            }

            LearningMetric metric = new LearningMetric(LearningMetric.MetricType.TIME, target);
            if (loggedMins > 0) {
                metric.addEntry(loggedMins);
            }
            LearningSubcategory sub = new LearningSubcategory(
                    num, name,
                    Collections.singletonList(new LearningActivityRow("", null, Collections.singletonList(metric))));
            sub.setComment(commentSb.toString().trim());
            sub.setChecked(item.isChecked());
            games.add(sub);
        }
        return table;
    }

    public static String exportReadableText(String sqlDate, LearningExcelTable table) {
        if (table == null) return "";
        StringBuilder sb = new StringBuilder();
        sb.append("[ ] ").append(table.getTopBannerText()).append("\n");
        sb.append("[ ] ").append(DailyStatsTemplateProvider.formatSqlDateToShort(sqlDate)).append("\n");
        String expr = table.getFormattedTimeExpression();
        String tgt = table.getTopTotalTarget();
        sb.append("[ ] ").append(table.getTopTotalLabel()).append("\n-> ")
          .append(expr).append(tgt.isEmpty() ? "" : "/" + tgt).append("\n");

        for (LearningCategory cat : table.getCategories()) {
            for (LearningSubcategory sub : cat.getSubcategories()) {
                sb.append(sub.isChecked() ? "[V] " : "[ ] ")
                  .append(sub.getNumber()).append(". ").append(sub.getName());
                for (LearningActivityRow act : sub.getActivities()) {
                    for (LearningMetric m : act.getMetrics()) {
                        sb.append("\n").append(m.getDisplayText());
                    }
                }
                if (!sub.getComment().trim().isEmpty()) {
                    sb.append("\nKomentarz: ").append(sub.getComment().trim());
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
            Log.e(TAG, "Failed to read Gaming table: " + file.getName(), e);
            return null;
        }
    }

    private static void writeTable(File file, LearningExcelTable table) {
        try (FileOutputStream fos = new FileOutputStream(file)) {
            fos.write(table.toJsonObject().toString(2).getBytes(StandardCharsets.UTF_8));
        } catch (Exception e) {
            Log.e(TAG, "Failed to write Gaming table: " + file.getName(), e);
        }
    }
}