package com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.hobby;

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
import java.util.ArrayList;
import java.util.Collections;
import java.util.List;
import java.util.regex.Matcher;
import java.util.regex.Pattern;

public class HobbyStorage {

    private static final String TAG = "HobbyStorage";
    private static final String DIR_NAME = "daily_stats/hobby_excel";
    private static final String TEMPLATE_DIR = "daily_stats/templates";
    private static final String TEMPLATE_FILE = "hobby_excel_template.json";
    private static final Pattern NUMBERED_HOBBY_PATTERN = Pattern.compile("^(\\d+)\\.\\s*(.+)$");
    private static final String[] PALETTE = new String[]{
            "#3465A4", "#5BB52E", "#F57900", "#5BB52E", "#B5B5B5", "#F5E400", "#3465A4"
    };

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
                loaded.setHobbyMode(true);
                return loaded;
            }
        }
        LearningExcelTable fresh = loadTemplate(context).copyBlank();
        fresh.setHobbyMode(true);
        return fresh;
    }

    public static void saveTable(Context context, String sqlDate, LearningExcelTable table) {
        if (table == null) return;
        table.setHobbyMode(true);
        writeTable(getDayFile(context, sqlDate), table);
    }

    public static LearningExcelTable loadTemplate(Context context) {
        File tFile = getTemplateFile(context);
        if (tFile.exists()) {
            LearningExcelTable loaded = readTable(tFile);
            if (loaded != null && !loaded.getCategories().isEmpty()) {
                loaded.setHobbyMode(true);
                return loaded;
            }
        }
        return HobbyTemplateProvider.buildDefaultHobbyTable();
    }

    public static void saveAsTemplate(Context context, LearningExcelTable currentTable) {
        if (currentTable == null) return;
        LearningExcelTable blank = currentTable.copyBlank();
        blank.setHobbyMode(true);
        writeTable(getTemplateFile(context), blank);
    }

    public static LearningExcelTable resetDayToTemplate(Context context, String sqlDate) {
        File file = getDayFile(context, sqlDate);
        if (file.exists()) {
            file.delete();
        }
        LearningExcelTable fresh = loadTemplate(context).copyBlank();
        fresh.setHobbyMode(true);
        return fresh;
    }

    public static void resetCustomTemplateToDefault(Context context) {
        File tFile = getTemplateFile(context);
        if (tFile.exists()) {
            tFile.delete();
        }
    }

    public static LearningExcelTable importFromColorNoteText(String rawText) {
        LearningExcelTable table = new LearningExcelTable();
        table.setHobbyMode(true);
        table.setTopBannerText(LearningExcelTable.DEFAULT_HOBBY_TOP_BANNER);
        table.setTopTotalLabel("Łączny czas:");
        table.setTopTotalTarget(LearningExcelTable.DEFAULT_HOBBY_TOTAL_TARGET);

        List<DailyStatItem> items = ColorNoteParser.parse(rawText);
        int autoNum = 1;
        for (DailyStatItem item : items) {
            if (item.isPureSeparatorLine() || item.isSummaryOrHeaderBlock()) continue;
            String trimmed = item.getText().trim();
            if (trimmed.isEmpty() || trimmed.equalsIgnoreCase("Hobby")) continue;

            String[] lines = trimmed.split("\n", -1);
            String first = lines[0].trim();
            if (first.endsWith(":")) first = first.substring(0, first.length() - 1).trim();

            String num = String.valueOf(autoNum);
            String hobbyName = first;
            Matcher m = NUMBERED_HOBBY_PATTERN.matcher(first);
            if (m.matches()) {
                num = m.group(1);
                hobbyName = m.group(2).trim();
            }

            List<LearningActivityRow> activities = new ArrayList<>();
            String pendingActName = "";
            for (int i = 1; i < lines.length; i++) {
                String ln = lines[i].trim();
                if (ln.isEmpty()) continue;
                if (ln.contains("Ogólnie")) break;
                if (ln.startsWith("->") || ln.startsWith("-->")) {
                    String target = "20'";
                    int slashIdx = ln.indexOf('/');
                    if (slashIdx >= 0 && slashIdx + 1 < ln.length()) {
                        target = ln.substring(slashIdx + 1).trim();
                    }
                    LearningMetric metric = new LearningMetric(LearningMetric.MetricType.TIME, target);
                    int mins = StatsDurationParser.parseDurationMinutes(ln);
                    if (mins > 0) metric.addEntry(mins);
                    activities.add(new LearningActivityRow(pendingActName, null, Collections.singletonList(metric)));
                    pendingActName = "";
                } else {
                    pendingActName = ln.endsWith(":") ? ln.substring(0, ln.length() - 1).trim() : ln;
                }
            }
            if (activities.isEmpty()) {
                activities.add(new LearningActivityRow("", null,
                        Collections.singletonList(new LearningMetric(LearningMetric.MetricType.TIME, "20'"))));
            }

            int numInt;
            try { numInt = Integer.parseInt(num); } catch (Exception e) { numInt = autoNum; }
            String hex = PALETTE[(Math.max(1, numInt) - 1) % PALETTE.length];

            LearningSubcategory sub = new LearningSubcategory(num, hobbyName, activities);
            sub.setChecked(item.isChecked());
            table.getCategories().add(new LearningCategory(numInt, num + " - " + hobbyName, hex, false, Collections.singletonList(sub)));
            autoNum++;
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
                  .append(sub.getNumber()).append(". ").append(sub.getName()).append(":\n");
                for (LearningActivityRow act : sub.getActivities()) {
                    if (!act.getName().trim().isEmpty()) {
                        sb.append(act.getName()).append(":\n");
                    }
                    for (LearningMetric m : act.getMetrics()) {
                        sb.append("-> ").append(m.getDisplayText()).append("\n");
                    }
                }
                int mins = sub.getTotalMinutes();
                if (mins > 0) {
                    sb.append("-> ").append(sub.getOgolneLabel()).append("\n--> ")
                      .append(StatsDurationParser.formatMinutes(mins)).append("/20'\n");
                }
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
            Log.e(TAG, "Failed to read Hobby table: " + file.getName(), e);
            return null;
        }
    }

    private static void writeTable(File file, LearningExcelTable table) {
        try (FileOutputStream fos = new FileOutputStream(file)) {
            fos.write(table.toJsonObject().toString(2).getBytes(StandardCharsets.UTF_8));
        } catch (Exception e) {
            Log.e(TAG, "Failed to write Hobby table: " + file.getName(), e);
        }
    }
}