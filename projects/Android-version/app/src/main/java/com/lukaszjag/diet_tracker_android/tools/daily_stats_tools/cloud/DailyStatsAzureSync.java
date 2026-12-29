package com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.cloud;

import android.content.Context;
import android.content.SharedPreferences;
import android.os.Handler;
import android.os.Looper;
import android.util.Log;

import com.lukaszjag.diet_tracker_android.tools.cloud_data_tools.AzureDataCallback;
import com.lukaszjag.diet_tracker_android.tools.cloud_data_tools.GetFromSQLDatabase;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.DailyStatSection;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.TimeStampInterval;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.gaming.GamingStorage;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.general.GeneralStatsStorage;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.hobby.HobbyStorage;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.learning.LearningActivityRow;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.learning.LearningCategory;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.learning.LearningExcelStorage;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.learning.LearningExcelTable;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.learning.LearningMetric;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.learning.LearningSubcategory;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.reading.ReadingBooksStorage;
import com.lukaszjag.diet_tracker_android.tools.sql_tools.RowInTable;

import org.json.JSONObject;

import java.io.ByteArrayOutputStream;
import java.io.File;
import java.io.FileInputStream;
import java.io.FileOutputStream;
import java.nio.charset.StandardCharsets;
import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Locale;
import java.util.Map;

public class DailyStatsAzureSync {

    private static final String TAG = "DailyStatsAzureSync";
    private static final String SYNC_PREFS = "DailyStatsSyncMeta";
    private static final long DEBOUNCE_MS = 450L;
    private static boolean schemaEnsured = false;

    public static void ensureSchemaOnce(Context context) {
        if (schemaEnsured) return;
        ensureSchema(context, null);
    }

    public static void ensureSchema(Context context, PullCallback callback) {
        String q = DailyStatsQueryMaker.ensureDailyStatsItemCommentSchemaQuery();
        GetFromSQLDatabase.runAzureQueryAIChat(q, new AzureDataCallback() {
            @Override
            public void onSuccess(ArrayList<RowInTable> resultTable) {
                schemaEnsured = true;
                if (callback != null) callback.onComplete(true, null);
            }

            @Override
            public void onFailure(String errorMessage) {
                Log.w(TAG, "Ensure daily_stats_item_logs schema notice: " + errorMessage);
                if (callback != null) callback.onComplete(false, errorMessage);
            }
        });
    }

    public interface PullCallback {
        void onComplete(boolean anyUpdated, String errorMessage);
    }

    public interface BulkUploadCallback {
        void onComplete(int succeeded, int failed, String firstError);
    }

    private static class PendingPush {
        final String sqlDate;
        final DailyStatSection section;
        final LearningExcelTable tableSnapshot;
        final long timestampMs;
        Runnable runnable;

        PendingPush(String sqlDate, DailyStatSection section, LearningExcelTable tableSnapshot, long timestampMs) {
            this.sqlDate = sqlDate;
            this.section = section;
            this.tableSnapshot = tableSnapshot;
            this.timestampMs = timestampMs;
        }
    }

    private static final Handler MAIN_HANDLER = new Handler(Looper.getMainLooper());
    private static final Map<String, PendingPush> PENDING_MAP = new LinkedHashMap<>();

    private static SharedPreferences getPrefs(Context context) {
        return context.getApplicationContext().getSharedPreferences(SYNC_PREFS, Context.MODE_PRIVATE);
    }

    public static void markLocalSaved(Context context, String sqlDate, DailyStatSection section) {
        long now = System.currentTimeMillis();
        String key = sqlDate + "_" + section.getId();
        getPrefs(context).edit()
                .putLong("ts_" + key, now)
                .putBoolean("dirty_" + key, true)
                .apply();
    }

    private static long getLocalTimestamp(Context context, String sqlDate, DailyStatSection section) {
        return getPrefs(context).getLong("ts_" + sqlDate + "_" + section.getId(), 0L);
    }

    private static boolean isLocalDirty(Context context, String sqlDate, DailyStatSection section) {
        return getPrefs(context).getBoolean("dirty_" + sqlDate + "_" + section.getId(), false);
    }

    private static void setCleanSynced(Context context, String sqlDate, DailyStatSection section, long ts) {
        String key = sqlDate + "_" + section.getId();
        getPrefs(context).edit()
                .putLong("ts_" + key, ts)
                .putBoolean("dirty_" + key, false)
                .apply();
    }

    public static void pushSectionDebounced(Context context, String sqlDate, DailyStatSection section, LearningExcelTable table) {
        if (context == null || sqlDate == null || section == null || table == null) return;
        final Context appCtx = context.getApplicationContext();
        long now = System.currentTimeMillis();
        String key = sqlDate + "_" + section.getId();

        getPrefs(appCtx).edit()
                .putLong("ts_" + key, now)
                .putBoolean("dirty_" + key, true)
                .apply();

        PendingPush existing = PENDING_MAP.get(key);
        if (existing != null && existing.runnable != null) {
            MAIN_HANDLER.removeCallbacks(existing.runnable);
        }

        final PendingPush next = new PendingPush(sqlDate, section, table.copyWithData(), now);
        next.runnable = () -> {
            PENDING_MAP.remove(key);
            pushSectionNow(appCtx, next.sqlDate, next.section, next.tableSnapshot, next.timestampMs, null);
        };
        PENDING_MAP.put(key, next);
        MAIN_HANDLER.postDelayed(next.runnable, DEBOUNCE_MS);
    }

    public static void flushPending(Context context) {
        if (context == null || PENDING_MAP.isEmpty()) return;
        final Context appCtx = context.getApplicationContext();
        List<PendingPush> list = new ArrayList<>(PENDING_MAP.values());
        PENDING_MAP.clear();
        for (PendingPush p : list) {
            if (p.runnable != null) MAIN_HANDLER.removeCallbacks(p.runnable);
            pushSectionNow(appCtx, p.sqlDate, p.section, p.tableSnapshot, p.timestampMs, null);
        }
    }

    public static void pushSectionNow(Context context, String sqlDate, DailyStatSection section,
                                      LearningExcelTable table, long timestampMs, PullCallback callback) {
        pushSectionNowInternal(context, sqlDate, section, table, timestampMs, true, callback);
    }

    private static void pushSectionNowInternal(Context context, String sqlDate, DailyStatSection section,
                                               LearningExcelTable table, long timestampMs,
                                               boolean allowSchemaRetry, PullCallback callback) {
        final Context appCtx = context.getApplicationContext();
        List<DailyStatsQueryMaker.ItemLogRow> logs = extractItemLogRows(section, table);
        List<DailyStatsQueryMaker.TimeStampLogRow> tsLogs = extractTimeStampLogs(section, table);
        String query = DailyStatsQueryMaker.upsertDayAndLogsQuery(sqlDate, section, table, logs, tsLogs, timestampMs);

        GetFromSQLDatabase.runAzureQueryAIChat(query, new AzureDataCallback() {
            @Override
            public void onSuccess(ArrayList<RowInTable> resultTable) {
                schemaEnsured = true;
                setCleanSynced(appCtx, sqlDate, section, timestampMs);
                if (callback != null) callback.onComplete(true, null);
            }

            @Override
            public void onFailure(String errorMessage) {
                String lower = errorMessage != null ? errorMessage.toLowerCase(Locale.ROOT) : "";
                if (allowSchemaRetry && (lower.contains("comment_text") || lower.contains("invalid column name"))) {
                    ensureSchema(appCtx, (ok, err) -> {
                        if (ok) {
                            pushSectionNowInternal(appCtx, sqlDate, section, table, timestampMs, false, callback);
                        } else {
                            Log.e(TAG, "Push failed after schema retry for " + sqlDate + " / " + section.getId() + ": " + errorMessage);
                            if (callback != null) callback.onComplete(false, errorMessage);
                        }
                    });
                } else {
                    Log.e(TAG, "Push failed for " + sqlDate + " / " + section.getId() + ": " + errorMessage);
                    if (callback != null) callback.onComplete(false, errorMessage);
                }
            }
        });
    }

    public static void pullDayFromAzure(Context context, String sqlDate, PullCallback callback) {
        final Context appCtx = context.getApplicationContext();
        String query = DailyStatsQueryMaker.getDaySectionsQuery(sqlDate);

        GetFromSQLDatabase.runAzureQueryAIChat(query, new AzureDataCallback() {
            @Override
            public void onSuccess(ArrayList<RowInTable> resultTable) {
                boolean anyUpdated = false;
                if (resultTable != null) {
                    for (RowInTable row : resultTable) {
                        String secId = row.getValue("section_id");
                        String json = row.getValue("payload_json");
                        long cloudTs = parseSafeLong(row.getValue("client_updated_ms"));
                        if (secId == null || json == null || json.trim().isEmpty() || "null".equalsIgnoreCase(json)) {
                            continue;
                        }
                        DailyStatSection sec = DailyStatSection.fromId(secId);
                        boolean localExists = hasLocalSavedDay(appCtx, sqlDate, sec);
                        long localTs = getLocalTimestamp(appCtx, sqlDate, sec);
                        boolean dirty = isLocalDirty(appCtx, sqlDate, sec);

                        // Prefer cloud if local doesn't exist yet OR cloud is newer and local isn't dirty
                        if (!localExists || (!dirty && cloudTs > localTs)) {
                            try {
                                LearningExcelTable parsed = LearningExcelTable.fromJsonObject(new JSONObject(json));
                                if (parsed != null && !parsed.getCategories().isEmpty()) {
                                    applyModeFlag(sec, parsed);
                                    saveLocalTable(appCtx, sqlDate, sec, parsed);
                                    setCleanSynced(appCtx, sqlDate, sec, cloudTs);
                                    anyUpdated = true;
                                }
                            } catch (Exception e) {
                                Log.e(TAG, "Failed parsing cloud payload for " + secId, e);
                            }
                        } else if (dirty) {
                            // Push dirty local changes up to Azure
                            LearningExcelTable localTable = loadLocalTable(appCtx, sqlDate, sec);
                            pushSectionNow(appCtx, sqlDate, sec, localTable, Math.max(localTs, System.currentTimeMillis()), null);
                        }
                    }
                }
                if (callback != null) callback.onComplete(anyUpdated, null);
            }

            @Override
            public void onFailure(String errorMessage) {
                Log.e(TAG, "Pull failed for " + sqlDate + ": " + errorMessage);
                if (callback != null) callback.onComplete(false, errorMessage);
            }
        });
    }

    public static void pushTemplate(Context context, DailyStatSection section, LearningExcelTable table) {
        if (context == null || section == null || table == null) return;
        final Context appCtx = context.getApplicationContext();
        long now = System.currentTimeMillis();
        getPrefs(appCtx).edit().putLong("tpl_ts_" + section.getId(), now).apply();

        LearningExcelTable blank = table.copyBlank();
        applyModeFlag(section, blank);
        String query = DailyStatsQueryMaker.upsertTemplateQuery(section, blank.toJsonObject().toString(), now);
        GetFromSQLDatabase.runAzureQueryAIChat(query, new AzureDataCallback() {
            @Override public void onSuccess(ArrayList<RowInTable> resultTable) {}
            @Override public void onFailure(String errorMessage) {
                Log.e(TAG, "Push template failed for " + section.getId() + ": " + errorMessage);
            }
        });
    }

    public static void pullTemplatesFromAzure(Context context, PullCallback callback) {
        final Context appCtx = context.getApplicationContext();
        String query = DailyStatsQueryMaker.getAllTemplatesQuery();

        GetFromSQLDatabase.runAzureQueryAIChat(query, new AzureDataCallback() {
            @Override
            public void onSuccess(ArrayList<RowInTable> resultTable) {
                boolean updated = false;
                if (resultTable != null) {
                    for (RowInTable row : resultTable) {
                        String secId = row.getValue("section_id");
                        String json = row.getValue("payload_json");
                        long cloudTs = parseSafeLong(row.getValue("client_updated_ms"));
                        if (secId == null || json == null || json.trim().isEmpty() || "null".equalsIgnoreCase(json)) continue;

                        DailyStatSection sec = DailyStatSection.fromId(secId);
                        long localTs = getPrefs(appCtx).getLong("tpl_ts_" + sec.getId(), 0L);
                        if (cloudTs > localTs) {
                            try {
                                LearningExcelTable parsed = LearningExcelTable.fromJsonObject(new JSONObject(json));
                                if (parsed != null && !parsed.getCategories().isEmpty()) {
                                    applyModeFlag(sec, parsed);
                                    saveLocalTemplate(appCtx, sec, parsed);
                                    getPrefs(appCtx).edit().putLong("tpl_ts_" + sec.getId(), cloudTs).apply();
                                    updated = true;
                                }
                            } catch (Exception e) {
                                Log.e(TAG, "Failed parsing template for " + secId, e);
                            }
                        }
                    }
                }
                if (callback != null) callback.onComplete(updated, null);
            }

            @Override
            public void onFailure(String errorMessage) {
                if (callback != null) callback.onComplete(false, errorMessage);
            }
        });
    }

    public static void uploadAllLocalDataToAzure(Context context, BulkUploadCallback callback) {
        final Context appCtx = context.getApplicationContext();
        flushPending(appCtx);

        List<Runnable> tasks = new ArrayList<>();
        final int[] counts = new int[]{0, 0}; // [0]=success, [1]=fail
        final String[] firstErr = new String[]{null};

        // 1. Collect all saved day files across all 5 sections
        for (DailyStatSection sec : DailyStatSection.values()) {
            File dir = new File(appCtx.getFilesDir(), getLocalSubdirForSection(sec));
            File[] files = dir.exists() ? dir.listFiles((d, name) -> name.endsWith(".json")) : null;
            if (files != null) {
                for (File f : files) {
                    String sqlDate = f.getName().replace(".json", "");
                    LearningExcelTable table = loadLocalTable(appCtx, sqlDate, sec);
                    long ts = Math.max(getLocalTimestamp(appCtx, sqlDate, sec), f.lastModified());
                    tasks.add(() -> {
                        List<DailyStatsQueryMaker.ItemLogRow> logs = extractItemLogRows(sec, table);
                        List<DailyStatsQueryMaker.TimeStampLogRow> tsLogs = extractTimeStampLogs(sec, table);
                        String q = DailyStatsQueryMaker.upsertDayAndLogsQuery(sqlDate, sec, table, logs, tsLogs, ts);
                        GetFromSQLDatabase.runAzureQueryAIChat(q, new AzureDataCallback() {
                            @Override public void onSuccess(ArrayList<RowInTable> r) {
                                setCleanSynced(appCtx, sqlDate, sec, ts);
                                counts[0]++;
                                runNextTask(tasks, counts, firstErr, callback);
                            }
                            @Override public void onFailure(String err) {
                                counts[1]++;
                                if (firstErr[0] == null) firstErr[0] = err;
                                runNextTask(tasks, counts, firstErr, callback);
                            }
                        });
                    });
                }
            }

            // 2. Collect custom template if saved locally
            File tplFile = getTemplateFileForSection(appCtx, sec);
            if (tplFile.exists()) {
                LearningExcelTable tpl = loadLocalTemplate(appCtx, sec);
                long ts = Math.max(getPrefs(appCtx).getLong("tpl_ts_" + sec.getId(), 0L), tplFile.lastModified());
                tasks.add(() -> {
                    String q = DailyStatsQueryMaker.upsertTemplateQuery(sec, tpl.copyBlank().toJsonObject().toString(), ts);
                    GetFromSQLDatabase.runAzureQueryAIChat(q, new AzureDataCallback() {
                        @Override public void onSuccess(ArrayList<RowInTable> r) {
                            getPrefs(appCtx).edit().putLong("tpl_ts_" + sec.getId(), ts).apply();
                            counts[0]++;
                            runNextTask(tasks, counts, firstErr, callback);
                        }
                        @Override public void onFailure(String err) {
                            counts[1]++;
                            if (firstErr[0] == null) firstErr[0] = err;
                            runNextTask(tasks, counts, firstErr, callback);
                        }
                    });
                });
            }
        }

        if (tasks.isEmpty()) {
            if (callback != null) callback.onComplete(0, 0, null);
            return;
        }
        ensureSchema(appCtx, (ok, err) -> runNextTask(tasks, counts, firstErr, callback));
    }

    private static void runNextTask(List<Runnable> queue, int[] counts, String[] firstErr, BulkUploadCallback callback) {
        if (queue.isEmpty()) {
            if (callback != null) callback.onComplete(counts[0], counts[1], firstErr[0]);
            return;
        }
        Runnable next = queue.remove(0);
        next.run();
    }

    public static List<DailyStatsQueryMaker.ItemLogRow> extractItemLogRows(
            DailyStatSection section, LearningExcelTable table) {
        List<DailyStatsQueryMaker.ItemLogRow> rows = new ArrayList<>();
        if (table == null) return rows;

        if (section == DailyStatSection.GENERAL_STATS) {
            addSummaryLogIfPresent(rows, "Summary", table.getCzasNaukiLabel(), table.getCzasNaukiMetric());
            addSummaryLogIfPresent(rows, "Summary", table.getCzasHobbyLabel(), table.getCzasHobbyMetric());
            addSummaryLogIfPresent(rows, "Summary", table.getCzytanieStronLabel(), table.getCzytanieStronMetric());
            addSummaryLogIfPresent(rows, "Summary", table.getCzasGraniaLabel(), table.getCzasGraniaMetric());
        }

        for (LearningCategory cat : table.getCategories()) {
            for (LearningSubcategory sub : cat.getSubcategories()) {
                boolean addedAnyForSub = false;
                String itemTitle = sub.getName().trim().isEmpty() ? sub.getNumber() : sub.getName();
                String itemComment = sub.getComment() != null ? sub.getComment().trim() : "";

                for (LearningActivityRow act : sub.getActivities()) {
                    for (LearningMetric m : act.getMetrics()) {
                        if (m.hasLoggedData()) {
                            int val = m.getType() == LearningMetric.MetricType.TIME
                                    ? m.getLoggedMinutes()
                                    : (m.getType() == LearningMetric.MetricType.PAGES
                                        ? m.getLoggedPages()
                                        : m.getLoggedSum());
                            rows.add(new DailyStatsQueryMaker.ItemLogRow(
                                    cat.getName(),
                                    sub.getNumber(),
                                    itemTitle,
                                    act.getName(),
                                    m.getType().name(),
                                    val,
                                    m.getDisplayText(),
                                    sub.isChecked(),
                                    itemComment
                            ));
                            addedAnyForSub = true;
                        }
                    }
                }
                if (!addedAnyForSub && (sub.isChecked() || !itemComment.isEmpty())) {
                    rows.add(new DailyStatsQueryMaker.ItemLogRow(
                            cat.getName(), sub.getNumber(), itemTitle, "", "COUNT", 0,
                            sub.isChecked() ? "Done" : "", sub.isChecked(), itemComment));
                }
            }
        }
        return rows;
    }

    public static List<DailyStatsQueryMaker.TimeStampLogRow> extractTimeStampLogs(
            DailyStatSection section, LearningExcelTable table) {
        List<DailyStatsQueryMaker.TimeStampLogRow> rows = new ArrayList<>();
        if (table == null || section == DailyStatSection.GENERAL_STATS) return rows;

        for (LearningCategory cat : table.getCategories()) {
            for (LearningSubcategory sub : cat.getSubcategories()) {
                String itemTitle = sub.getName().trim().isEmpty() ? sub.getNumber() : sub.getName();
                for (LearningActivityRow act : sub.getActivities()) {
                    for (LearningMetric m : act.getMetrics()) {
                        for (TimeStampInterval ts : m.getTimeStamps()) {
                            rows.add(new DailyStatsQueryMaker.TimeStampLogRow(
                                    ts.getId(),
                                    cat.getName(),
                                    sub.getNumber(),
                                    itemTitle,
                                    act.getName(),
                                    m.getId(),
                                    ts.getStartFormatted(),
                                    ts.getEndFormatted(),
                                    ts.getDurationMinutes()
                            ));
                        }
                    }
                }
            }
        }
        return rows;
    }

    private static void addSummaryLogIfPresent(
            List<DailyStatsQueryMaker.ItemLogRow> rows, String catName, String label, LearningMetric m) {
        if (m == null || !m.hasLoggedData()) return;
        int val = m.getType() == LearningMetric.MetricType.TIME
                ? m.getLoggedMinutes()
                : (m.getType() == LearningMetric.MetricType.PAGES ? m.getLoggedPages() : m.getLoggedSum());
        rows.add(new DailyStatsQueryMaker.ItemLogRow(
                catName, "", label, "", m.getType().name(), val, m.getDisplayText(), false));
    }

    private static boolean hasLocalSavedDay(Context ctx, String sqlDate, DailyStatSection sec) {
        switch (sec) {
            case GENERAL_STATS: return GeneralStatsStorage.hasSavedDay(ctx, sqlDate);
            case LEARNING: return LearningExcelStorage.hasSavedDay(ctx, sqlDate);
            case READING_BOOKS: return ReadingBooksStorage.hasSavedDay(ctx, sqlDate);
            case HOBBY: return HobbyStorage.hasSavedDay(ctx, sqlDate);
            case GAMING: return GamingStorage.hasSavedDay(ctx, sqlDate);
            default: return false;
        }
    }

    private static LearningExcelTable loadLocalTable(Context ctx, String sqlDate, DailyStatSection sec) {
        switch (sec) {
            case GENERAL_STATS: return GeneralStatsStorage.loadTable(ctx, sqlDate);
            case LEARNING: return LearningExcelStorage.loadTable(ctx, sqlDate);
            case READING_BOOKS: return ReadingBooksStorage.loadTable(ctx, sqlDate);
            case HOBBY: return HobbyStorage.loadTable(ctx, sqlDate);
            case GAMING: return GamingStorage.loadTable(ctx, sqlDate);
            default: return new LearningExcelTable();
        }
    }

    private static void saveLocalTable(Context ctx, String sqlDate, DailyStatSection sec, LearningExcelTable table) {
        switch (sec) {
            case GENERAL_STATS: GeneralStatsStorage.saveTable(ctx, sqlDate, table); break;
            case LEARNING: LearningExcelStorage.saveTable(ctx, sqlDate, table); break;
            case READING_BOOKS: ReadingBooksStorage.saveTable(ctx, sqlDate, table); break;
            case HOBBY: HobbyStorage.saveTable(ctx, sqlDate, table); break;
            case GAMING: GamingStorage.saveTable(ctx, sqlDate, table); break;
        }
    }

    private static LearningExcelTable loadLocalTemplate(Context ctx, DailyStatSection sec) {
        switch (sec) {
            case GENERAL_STATS: return GeneralStatsStorage.loadTemplate(ctx);
            case LEARNING: return LearningExcelStorage.loadTemplate(ctx);
            case READING_BOOKS: return ReadingBooksStorage.loadTemplate(ctx);
            case HOBBY: return HobbyStorage.loadTemplate(ctx);
            case GAMING: return GamingStorage.loadTemplate(ctx);
            default: return new LearningExcelTable();
        }
    }

    private static void saveLocalTemplate(Context ctx, DailyStatSection sec, LearningExcelTable table) {
        switch (sec) {
            case GENERAL_STATS: GeneralStatsStorage.saveAsTemplate(ctx, table); break;
            case LEARNING: LearningExcelStorage.saveAsTemplate(ctx, table); break;
            case READING_BOOKS: ReadingBooksStorage.saveAsTemplate(ctx, table); break;
            case HOBBY: HobbyStorage.saveAsTemplate(ctx, table); break;
            case GAMING: GamingStorage.saveAsTemplate(ctx, table); break;
        }
    }

    private static void applyModeFlag(DailyStatSection sec, LearningExcelTable table) {
        table.setGeneralStatsMode(sec == DailyStatSection.GENERAL_STATS);
        table.setReadingMode(sec == DailyStatSection.READING_BOOKS);
        table.setHobbyMode(sec == DailyStatSection.HOBBY);
        table.setGamingMode(sec == DailyStatSection.GAMING);
    }

    private static String getLocalSubdirForSection(DailyStatSection sec) {
        switch (sec) {
            case GENERAL_STATS: return "daily_stats/general_stats_excel";
            case LEARNING: return "daily_stats/learning_excel";
            case READING_BOOKS: return "daily_stats/reading_books_excel";
            case HOBBY: return "daily_stats/hobby_excel";
            case GAMING: return "daily_stats/gaming_excel";
            default: return "daily_stats";
        }
    }

    private static File getTemplateFileForSection(Context ctx, DailyStatSection sec) {
        String name;
        switch (sec) {
            case GENERAL_STATS: name = "general_stats_excel_template.json"; break;
            case LEARNING: name = "learning_excel_template.json"; break;
            case READING_BOOKS: name = "reading_books_excel_template.json"; break;
            case HOBBY: name = "hobby_excel_template.json"; break;
            case GAMING: name = "gaming_excel_template.json"; break;
            default: name = sec.getId() + "_template.json";
        }
        return new File(new File(ctx.getFilesDir(), "daily_stats/templates"), name);
    }

    private static long parseSafeLong(String s) {
        if (s == null || s.trim().isEmpty() || "null".equalsIgnoreCase(s.trim())) return 0L;
        try {
            return Long.parseLong(s.trim());
        } catch (NumberFormatException e) {
            try {
                return (long) Double.parseDouble(s.trim());
            } catch (Exception ignored) {
                return 0L;
            }
        }
    }
}