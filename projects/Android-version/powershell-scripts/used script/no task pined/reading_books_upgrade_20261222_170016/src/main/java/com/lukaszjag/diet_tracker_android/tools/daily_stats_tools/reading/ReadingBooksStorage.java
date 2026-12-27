package com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.reading;

import android.content.Context;
import android.util.Log;

import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.ColorNoteParser;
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
import java.util.Collections;
import java.util.List;
import java.util.regex.Matcher;
import java.util.regex.Pattern;

public class ReadingBooksStorage {

    private static final String TAG = "ReadingBooksStorage";
    private static final String DIR_NAME = "daily_stats/reading_books_excel";
    private static final String TEMPLATE_DIR = "daily_stats/templates";
    private static final String TEMPLATE_FILE = "reading_books_excel_template.json";
    private static final Pattern NUMBERED_BOOK_PATTERN = Pattern.compile("^(\\d+)\\.\\s*(.+)$");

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
                loaded.setReadingMode(true);
                return loaded;
            }
        }
        LearningExcelTable fresh = loadTemplate(context).copyBlank();
        fresh.setReadingMode(true);

        // Migrate any legacy flat reading_books checklist entries if present
        if (DailyStatsStorage.hasSavedDay(context, sqlDate, DailyStatSection.READING_BOOKS)) {
            migrateLegacyReadingItems(context, sqlDate, fresh);
        }
        return fresh;
    }

    private static void migrateLegacyReadingItems(Context context, String sqlDate, LearningExcelTable target) {
        List<DailyStatItem> legacy = DailyStatsStorage.loadItems(context, sqlDate, DailyStatSection.READING_BOOKS);
        List<LearningSubcategory> books = target.getCategories().get(0).getSubcategories();
        for (DailyStatItem old : legacy) {
            if (old.isPureSeparatorLine() || old.isSummaryOrHeaderBlock()) continue;
            String firstLine = old.getText().split("\n")[0].trim();
            for (LearningSubcategory book : books) {
                if (firstLine.startsWith(book.getNumber() + ".")) {
                    if (old.isChecked()) book.setChecked(true);
                    String[] lines = old.getText().split("\n");
                    if (lines.length > 1) {
                        int pages = StatsDurationParser.parsePagesNumerator(lines[1]);
                        if (pages > 0 && !book.getActivities().isEmpty()
                                && !book.getActivities().get(0).getMetrics().isEmpty()) {
                            book.getActivities().get(0).getMetrics().get(0).addEntry(pages);
                        }
                    }
                    break;
                }
            }
        }
    }

    public static void saveTable(Context context, String sqlDate, LearningExcelTable table) {
        if (table == null) return;
        table.setReadingMode(true);
        writeTable(getDayFile(context, sqlDate), table);
    }

    public static LearningExcelTable loadTemplate(Context context) {
        File tFile = getTemplateFile(context);
        if (tFile.exists()) {
            LearningExcelTable loaded = readTable(tFile);
            if (loaded != null && !loaded.getCategories().isEmpty()) {
                loaded.setReadingMode(true);
                return loaded;
            }
        }
        return ReadingBooksTemplateProvider.buildDefaultReadingBooksTable();
    }

    public static void saveAsTemplate(Context context, LearningExcelTable currentTable) {
        if (currentTable == null) return;
        LearningExcelTable blank = currentTable.copyBlank();
        blank.setReadingMode(true);
        writeTable(getTemplateFile(context), blank);
    }

    public static LearningExcelTable resetDayToTemplate(Context context, String sqlDate) {
        File file = getDayFile(context, sqlDate);
        if (file.exists()) {
            file.delete();
        }
        LearningExcelTable fresh = loadTemplate(context).copyBlank();
        fresh.setReadingMode(true);
        return fresh;
    }

    public static void resetCustomTemplateToDefault(Context context) {
        File tFile = getTemplateFile(context);
        if (tFile.exists()) {
            tFile.delete();
        }
    }

    public static LearningExcelTable importFromColorNoteText(String rawText) {
        LearningExcelTable table = ReadingBooksTemplateProvider.buildDefaultReadingBooksTable();
        List<LearningSubcategory> books = table.getCategories().get(0).getSubcategories();
        books.clear();

        List<DailyStatItem> items = ColorNoteParser.parse(rawText);
        int autoNum = 1;
        for (DailyStatItem item : items) {
            if (item.isPureSeparatorLine() || item.isSummaryOrHeaderBlock()) continue;
            String trimmed = item.getText().trim();
            if (trimmed.isEmpty()) continue;

            String[] lines = trimmed.split("\n", -1);
            String first = lines[0].trim();
            String num = String.valueOf(autoNum);
            String title = first;

            Matcher m = NUMBERED_BOOK_PATTERN.matcher(first);
            if (m.matches()) {
                num = m.group(1);
                title = m.group(2).trim();
            }
            autoNum++;

            String target = "10";
            int pages = 0;
            if (lines.length > 1) {
                String pLine = lines[1].trim();
                int slashIdx = pLine.indexOf('/');
                if (slashIdx >= 0 && slashIdx + 1 < pLine.length()) {
                    target = pLine.substring(slashIdx + 1).trim();
                }
                pages = StatsDurationParser.parsePagesNumerator(pLine);
            }

            LearningMetric metric = new LearningMetric(LearningMetric.MetricType.PAGES, target);
            if (pages > 0) {
                metric.addEntry(pages);
            }
            LearningSubcategory sub = new LearningSubcategory(
                    num, title,
                    Collections.singletonList(new LearningActivityRow("", null, Collections.singletonList(metric))));
            sub.setChecked(item.isChecked());
            books.add(sub);
        }
        return table;
    }

    public static String exportReadableText(String sqlDate, LearningExcelTable table) {
        if (table == null) return "";
        StringBuilder sb = new StringBuilder();
        sb.append("[ ] ").append(table.getTopBannerText()).append("\n");
        sb.append("[ ] ").append(DailyStatsTemplateProvider.formatSqlDateToShort(sqlDate)).append("\n");
        String expr = table.getFormattedPagesExpression();
        String tgt = table.getTopTotalTarget();
        sb.append("[ ] ").append(table.getTopTotalLabel()).append("\n-> ")
          .append(expr).append(tgt.isEmpty() ? "" : "/" + tgt).append("\n");

        for (LearningCategory cat : table.getCategories()) {
            for (LearningSubcategory sub : cat.getSubcategories()) {
                sb.append(sub.isChecked() ? "[V] " : "[ ] ")
                  .append(sub.getNumber()).append(". ").append(sub.getName());
                for (LearningActivityRow act : sub.getActivities()) {
                    for (LearningMetric m : act.getMetrics()) {
                        sb.append("\n-> ").append(m.getDisplayText());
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
            Log.e(TAG, "Failed to read ReadingBooks table: " + file.getName(), e);
            return null;
        }
    }

    private static void writeTable(File file, LearningExcelTable table) {
        try (FileOutputStream fos = new FileOutputStream(file)) {
            fos.write(table.toJsonObject().toString(2).getBytes(StandardCharsets.UTF_8));
        } catch (Exception e) {
            Log.e(TAG, "Failed to write ReadingBooks table: " + file.getName(), e);
        }
    }
}