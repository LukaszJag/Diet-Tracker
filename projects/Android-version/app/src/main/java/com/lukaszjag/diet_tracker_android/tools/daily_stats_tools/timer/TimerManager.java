package com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.timer;

import android.content.Context;
import android.content.SharedPreferences;
import android.util.Log;

import com.lukaszjag.diet_tracker_android.tools.cloud_data_tools.AzureDataCallback;
import com.lukaszjag.diet_tracker_android.tools.cloud_data_tools.GetFromSQLDatabase;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.DailyStatSection;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.TimeStampInterval;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.cloud.DailyStatsAzureSync;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.cloud.DailyStatsQueryMaker;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.gaming.GamingStorage;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.general.GeneralStatsStorage;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.general.GeneralStatsSyncHelper;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.hobby.HobbyStorage;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.learning.LearningActivityRow;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.learning.LearningCategory;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.learning.LearningExcelStorage;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.learning.LearningExcelTable;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.learning.LearningMetric;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.learning.LearningSubcategory;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.reading.ReadingBooksStorage;
import com.lukaszjag.diet_tracker_android.tools.date_tools.MyDate;
import com.lukaszjag.diet_tracker_android.tools.settings.AppColorConfig;
import com.lukaszjag.diet_tracker_android.tools.settings.AppSettings;
import com.lukaszjag.diet_tracker_android.tools.sql_tools.RowInTable;

import org.json.JSONArray;

import java.util.ArrayList;
import java.util.Collections;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

public class TimerManager {

    private static final String TAG = "TimerManager";
    private static final String PREFS_NAME = "DailyStatsTimersPrefs";
    private static final String KEY_TIMERS_JSON = "active_timers_json";
    private static final String KEY_VIEW_MODE_TAB_FULL = "timer_view_mode_tab_full";
    private static final String KEY_DELETED_IDS_JSON = "deleted_timer_ids_json";

    private static boolean schemaEnsured = false;
    private static List<TimerSession> cachedTimers = null;

    public interface AzureTimersCallback {
        void onComplete(boolean updated);
    }

    public static class StopSaveResult {
        public final DailyStatSection section;
        public final String sqlDate;
        public final String targetLabel;
        public final List<TimeStampInterval> intervals;
        public final int totalMinutes;

        public StopSaveResult(DailyStatSection section, String sqlDate, String targetLabel,
                              List<TimeStampInterval> intervals, int totalMinutes) {
            this.section = section;
            this.sqlDate = sqlDate;
            this.targetLabel = targetLabel;
            this.intervals = intervals;
            this.totalMinutes = totalMinutes;
        }
    }

    public static int getSectionTimerColor(Context context, DailyStatSection section) {
        if (context == null) return 0xFF4CAF50;
        if (section == null) return AppSettings.getAppColorByKey(context, AppColorConfig.KEY_ACCENT);
        switch (section) {
            case LEARNING:
                return AppSettings.getAppColorByKey(context, AppColorConfig.KEY_TIMER_COLOR_LEARNING);
            case READING_BOOKS:
                return AppSettings.getAppColorByKey(context, AppColorConfig.KEY_TIMER_COLOR_READING);
            case HOBBY:
                return AppSettings.getAppColorByKey(context, AppColorConfig.KEY_TIMER_COLOR_HOBBY);
            case GAMING:
                return AppSettings.getAppColorByKey(context, AppColorConfig.KEY_TIMER_COLOR_GAMING);
            default:
                return AppSettings.getAppColorByKey(context, AppColorConfig.KEY_ACCENT);
        }
    }

    public static boolean isTabFullView(Context context) {
        return context.getApplicationContext()
                .getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
                .getBoolean(KEY_VIEW_MODE_TAB_FULL, false);
    }

    public static void setTabFullView(Context context, boolean tabFullView) {
        context.getApplicationContext()
                .getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
                .edit()
                .putBoolean(KEY_VIEW_MODE_TAB_FULL, tabFullView)
                .apply();
    }

    public static synchronized List<TimerSession> getTimers(Context context) {
        ensureLoaded(context);
        List<TimerSession> copy = new ArrayList<>(cachedTimers.size());
        for (TimerSession s : cachedTimers) {
            copy.add(s.copy());
        }
        return copy;
    }

    public static synchronized int getActiveTimersCount(Context context) {
        ensureLoaded(context);
        return cachedTimers.size();
    }

    public static synchronized TimerSession getTimerById(Context context, String timerId) {
        ensureLoaded(context);
        if (timerId == null) return null;
        for (TimerSession s : cachedTimers) {
            if (timerId.equals(s.getId())) return s.copy();
        }
        return null;
    }

    private static void ensureLoaded(Context context) {
        if (cachedTimers != null) return;
        cachedTimers = new ArrayList<>();
        SharedPreferences prefs = context.getApplicationContext().getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE);
        String raw = prefs.getString(KEY_TIMERS_JSON, "");
        if (raw != null && !raw.trim().isEmpty()) {
            try {
                JSONArray arr = new JSONArray(raw);
                for (int i = 0; i < arr.length(); i++) {
                    TimerSession s = TimerSession.fromJsonObject(arr.optJSONObject(i));
                    if (s != null) cachedTimers.add(s);
                }
            } catch (Exception e) {
                Log.e(TAG, "Failed to load saved timers", e);
            }
        }
    }

    private static void persistLocal(Context context) {
        JSONArray arr = new JSONArray();
        for (TimerSession s : cachedTimers) {
            arr.put(s.toJsonObject());
        }
        context.getApplicationContext()
                .getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
                .edit()
                .putString(KEY_TIMERS_JSON, arr.toString())
                .apply();
    }

    public static synchronized TimerSession startNewTimer(
            Context context,
            DailyStatSection section,
            String sqlDate,
            String categoryName,
            String subcategoryNumber,
            String subcategoryName,
            String activityName,
            String metricId,
            String title,
            boolean countDownMode,
            long targetDurationMillis) {
        return startNewTimer(context, section, sqlDate, categoryName, subcategoryNumber,
                subcategoryName, activityName, metricId, title, countDownMode, targetDurationMillis, null);
    }

    public static synchronized TimerSession startNewTimer(
            Context context,
            DailyStatSection section,
            String sqlDate,
            String categoryName,
            String subcategoryNumber,
            String subcategoryName,
            String activityName,
            String metricId,
            String title,
            boolean countDownMode,
            long targetDurationMillis,
            String initialComment) {

        ensureLoaded(context);
        String safeDate = (sqlDate != null && !sqlDate.trim().isEmpty())
                ? sqlDate.trim() : MyDate.getCurrentDayInSQLFormat();

        TimerSession session = new TimerSession(
                section, safeDate, categoryName, subcategoryNumber,
                subcategoryName, activityName, metricId, title,
                countDownMode, targetDurationMillis);

        if (section == DailyStatSection.GAMING) {
            if (initialComment != null) {
                String clean = initialComment.trim();
                session.setComment(clean);
                syncTimerCommentToGamingStorage(context, session);
            } else {
                LearningExcelTable gamingTable = GamingStorage.loadTable(context, safeDate);
                LearningSubcategory existing = findMatchingGameInTable(
                        gamingTable, metricId, categoryName, subcategoryNumber, subcategoryName);
                if (existing != null && !existing.getComment().trim().isEmpty()) {
                    session.setComment(existing.getComment().trim());
                }
            }
        } else if (initialComment != null && !initialComment.trim().isEmpty()) {
            session.setComment(initialComment.trim());
        }

        session.startOrResume(System.currentTimeMillis());

        cachedTimers.add(session);
        persistLocal(context);
        pushTimerToAzure(context, session);
        return session.copy();
    }

    public static synchronized void togglePauseResume(Context context, String timerId) {
        ensureLoaded(context);
        long now = System.currentTimeMillis();
        for (TimerSession s : cachedTimers) {
            if (s.getId().equals(timerId)) {
                if (s.isRunning()) s.pause(now);
                else s.startOrResume(now);
                persistLocal(context);
                pushTimerToAzure(context, s);
                break;
            }
        }
    }

    public static synchronized void pauseAll(Context context) {
        ensureLoaded(context);
        long now = System.currentTimeMillis();
        boolean changed = false;
        for (TimerSession s : cachedTimers) {
            if (s.isRunning()) {
                s.pause(now);
                pushTimerToAzure(context, s);
                changed = true;
            }
        }
        if (changed) persistLocal(context);
    }

    public static synchronized void resumeAll(Context context) {
        ensureLoaded(context);
        long now = System.currentTimeMillis();
        boolean changed = false;
        for (TimerSession s : cachedTimers) {
            if (!s.isRunning()) {
                s.startOrResume(now);
                pushTimerToAzure(context, s);
                changed = true;
            }
        }
        if (changed) persistLocal(context);
    }

    public static synchronized void addOneMinute(Context context, String timerId) {
        ensureLoaded(context);
        for (TimerSession s : cachedTimers) {
            if (s.getId().equals(timerId)) {
                s.addOneMinute();
                persistLocal(context);
                pushTimerToAzure(context, s);
                break;
            }
        }
    }

    public static synchronized void resetTimer(Context context, String timerId) {
        ensureLoaded(context);
        long now = System.currentTimeMillis();
        for (TimerSession s : cachedTimers) {
            if (s.getId().equals(timerId)) {
                s.reset(now);
                persistLocal(context);
                pushTimerToAzure(context, s);
                break;
            }
        }
    }

    public static synchronized void discardTimer(Context context, String timerId) {
        ensureLoaded(context);
        for (int i = 0; i < cachedTimers.size(); i++) {
            if (cachedTimers.get(i).getId().equals(timerId)) {
                cachedTimers.remove(i);
                persistLocal(context);
                recordDeletedTimerId(context, timerId);
                deleteTimerFromAzure(timerId);
                break;
            }
        }
    }

    public static synchronized void updateTimerComment(Context context, String timerId, String comment) {
        ensureLoaded(context);
        String clean = comment != null ? comment.trim() : "";
        for (TimerSession s : cachedTimers) {
            if (s.getId().equals(timerId)) {
                s.setComment(clean);
                persistLocal(context);
                pushTimerToAzure(context, s);
                if (s.getSection() == DailyStatSection.GAMING) {
                    syncTimerCommentToGamingStorage(context, s);
                }
                break;
            }
        }
    }

    public static synchronized void syncGamingCommentToActiveTimers(
            Context context, String sqlDate, LearningSubcategory gameSub) {
        if (context == null || sqlDate == null || gameSub == null) return;
        ensureLoaded(context);
        String targetDate = sqlDate.trim();
        String newComment = gameSub.getComment() != null ? gameSub.getComment().trim() : "";
        String subNum = gameSub.getNumber() != null ? gameSub.getNumber().trim() : "";
        String subName = gameSub.getName() != null ? gameSub.getName().trim() : "";
        boolean anyChanged = false;

        for (TimerSession s : cachedTimers) {
            if (s.getSection() != DailyStatSection.GAMING) continue;
            if (!targetDate.equals(s.getSqlDate())) continue;

            boolean match = false;
            String tMetricId = s.getMetricId() != null ? s.getMetricId().trim() : "";
            if (!tMetricId.isEmpty()) {
                for (LearningActivityRow act : gameSub.getActivities()) {
                    for (LearningMetric m : act.getMetrics()) {
                        if (tMetricId.equals(m.getId())) {
                            match = true;
                            break;
                        }
                    }
                    if (match) break;
                }
            }
            if (!match && !subName.isEmpty() && subName.equalsIgnoreCase(s.getSubcategoryName().trim())) {
                match = true;
            }
            if (!match && !subNum.isEmpty() && s.getSubcategoryName().trim().isEmpty()
                    && subNum.equalsIgnoreCase(s.getSubcategoryNumber().trim())) {
                match = true;
            }

            if (match && !newComment.equals(s.getComment().trim())) {
                s.setComment(newComment);
                pushTimerToAzure(context, s);
                anyChanged = true;
            }
        }

        if (anyChanged) {
            persistLocal(context);
        }
    }

    private static void syncTimerCommentToGamingStorage(Context context, TimerSession session) {
        if (context == null || session == null) return;
        String sqlDate = (session.getSqlDate() != null && !session.getSqlDate().trim().isEmpty())
                ? session.getSqlDate().trim() : MyDate.getCurrentDayInSQLFormat();
        LearningExcelTable gamingTable = GamingStorage.loadTable(context, sqlDate);
        LearningSubcategory matchedSub = findMatchingGameInTable(
                gamingTable,
                session.getMetricId(),
                session.getCategoryName(),
                session.getSubcategoryNumber(),
                session.getSubcategoryName());
        if (matchedSub != null) {
            String clean = session.getComment() != null ? session.getComment().trim() : "";
            if (!clean.equals(matchedSub.getComment().trim())) {
                matchedSub.setComment(clean);
                GamingStorage.saveTable(context, sqlDate, gamingTable);
                DailyStatsAzureSync.pushSectionDebounced(context, sqlDate, DailyStatSection.GAMING, gamingTable);
                DailyStatsAzureSync.flushPending(context);
            }
        }
    }

    private static LearningSubcategory findMatchingGameInTable(
            LearningExcelTable table, String metricId, String catName, String subNum, String subName) {
        LearningMetric matchedMetric = findMetricById(table, metricId);
        LearningSubcategory matchedSub = findSubcategoryForMetric(table, matchedMetric);
        if (matchedSub == null) {
            matchedSub = findMatchingSubcategory(table, catName, subNum, subName);
        }
        return matchedSub;
    }

    public static synchronized StopSaveResult stopAndSaveTimer(
            Context context,
            String timerId,
            DailyStatSection overrideSection,
            String overrideSqlDate,
            String overrideCategoryName,
            String overrideSubNum,
            String overrideSubName,
            String overrideActName,
            String overrideMetricId) {
        return stopAndSaveTimer(context, timerId, overrideSection, overrideSqlDate,
                overrideCategoryName, overrideSubNum, overrideSubName,
                overrideActName, overrideMetricId, null);
    }

    public static synchronized StopSaveResult stopAndSaveTimer(
            Context context,
            String timerId,
            DailyStatSection overrideSection,
            String overrideSqlDate,
            String overrideCategoryName,
            String overrideSubNum,
            String overrideSubName,
            String overrideActName,
            String overrideMetricId,
            String overrideComment) {

        ensureLoaded(context);
        TimerSession targetSession = null;
        int idx = -1;
        for (int i = 0; i < cachedTimers.size(); i++) {
            if (cachedTimers.get(i).getId().equals(timerId)) {
                targetSession = cachedTimers.get(i);
                idx = i;
                break;
            }
        }
        if (targetSession == null) return null;

        DailyStatSection sec = (overrideSection != null && overrideSection != DailyStatSection.GENERAL_STATS)
                ? overrideSection : targetSession.getSection();
        String sqlDate = (overrideSqlDate != null && !overrideSqlDate.trim().isEmpty())
                ? overrideSqlDate.trim() : targetSession.getSqlDate();
        if (sqlDate.isEmpty()) sqlDate = MyDate.getCurrentDayInSQLFormat();

        String catName = overrideCategoryName != null ? overrideCategoryName : targetSession.getCategoryName();
        String subNum = overrideSubNum != null ? overrideSubNum : targetSession.getSubcategoryNumber();
        String subName = overrideSubName != null ? overrideSubName : targetSession.getSubcategoryName();
        String actName = overrideActName != null ? overrideActName : targetSession.getActivityName();
        String metricId = overrideMetricId != null ? overrideMetricId : targetSession.getMetricId();
        boolean hasExplicitComment = (overrideComment != null);
        String effectiveComment = hasExplicitComment ? overrideComment.trim() : targetSession.getComment().trim();

        List<TimeStampInterval> intervals = targetSession.stopAndExtractIntervals(System.currentTimeMillis());
        String savedTargetLabel = applyIntervalsToSection(
                context, sec, sqlDate, catName, subNum, subName, actName, metricId,
                targetSession.getTitle(), effectiveComment, hasExplicitComment, intervals);

        cachedTimers.remove(idx);
        persistLocal(context);
        recordDeletedTimerId(context, timerId);
        deleteTimerFromAzure(timerId);

        int totalMins = 0;
        for (TimeStampInterval ts : intervals) {
            totalMins += ts.getDurationMinutes();
        }
        return new StopSaveResult(sec, sqlDate, savedTargetLabel, intervals, totalMins);
    }

    private static String applyIntervalsToSection(
            Context context,
            DailyStatSection section,
            String sqlDate,
            String catName,
            String subNum,
            String subName,
            String actName,
            String metricId,
            String fallbackTitle,
            String sessionComment,
            boolean hasExplicitComment,
            List<TimeStampInterval> intervals) {

        LearningExcelTable table;
        if (section == DailyStatSection.READING_BOOKS) {
            table = ReadingBooksStorage.loadTable(context, sqlDate);
        } else if (section == DailyStatSection.HOBBY) {
            table = HobbyStorage.loadTable(context, sqlDate);
        } else if (section == DailyStatSection.GAMING) {
            table = GamingStorage.loadTable(context, sqlDate);
        } else {
            section = DailyStatSection.LEARNING;
            table = LearningExcelStorage.loadTable(context, sqlDate);
        }

        LearningMetric matchedMetric = findMetricById(table, metricId);
        LearningSubcategory matchedSub = findSubcategoryForMetric(table, matchedMetric);

        if (matchedMetric == null) {
            matchedSub = findMatchingSubcategory(table, catName, subNum, subName);
            if (matchedSub != null) {
                matchedMetric = findBestMetricInSubcategory(matchedSub, actName, section);
            }
        }

        boolean wasCreatedNow = (matchedMetric == null);
        if (matchedMetric == null) {
            String newItemTitle = (subName != null && !subName.trim().isEmpty())
                    ? subName.trim() : (fallbackTitle != null ? fallbackTitle : section.getDisplayName());

            if (section == DailyStatSection.GAMING) {
                if (table.getCategories().isEmpty()) {
                    table.getCategories().add(new LearningCategory(1, "Gry", "#595959", false, new ArrayList<>()));
                }
                List<LearningSubcategory> games = table.getCategories().get(0).getSubcategories();
                String num = String.valueOf(games.size() + 1);
                LearningMetric m = new LearningMetric(LearningMetric.MetricType.TIME, "x'");
                matchedSub = new LearningSubcategory(num, newItemTitle,
                        Collections.singletonList(new LearningActivityRow("", null, Collections.singletonList(m))));
                games.add(matchedSub);
                matchedMetric = m;
            } else if (section == DailyStatSection.READING_BOOKS) {
                if (table.getCategories().isEmpty()) {
                    table.getCategories().add(new LearningCategory(1, "Ksi\u0105\u017Cki", "#4E6E8E", false, new ArrayList<>()));
                }
                List<LearningSubcategory> books = table.getCategories().get(0).getSubcategories();
                String num = String.valueOf(books.size() + 1);
                LearningMetric m = new LearningMetric(LearningMetric.MetricType.PAGES, "10");
                matchedSub = new LearningSubcategory(num, newItemTitle,
                        Collections.singletonList(new LearningActivityRow("", null, Collections.singletonList(m))));
                books.add(matchedSub);
                matchedMetric = m;
            } else if (section == DailyStatSection.HOBBY) {
                int nextNum = table.getCategories().size() + 1;
                String num = String.valueOf(nextNum);
                String rowAct = (actName != null && !actName.trim().isEmpty()) ? actName.trim() : "Research";
                LearningMetric m = new LearningMetric(LearningMetric.MetricType.TIME, "20'");
                matchedSub = new LearningSubcategory(num, newItemTitle,
                        Collections.singletonList(new LearningActivityRow(rowAct, null, Collections.singletonList(m))));
                table.getCategories().add(new LearningCategory(nextNum, num + " - " + newItemTitle,
                        "#3465A4", false, Collections.singletonList(matchedSub)));
                matchedMetric = m;
            } else {
                if (table.getCategories().isEmpty()) {
                    table.getCategories().add(new LearningCategory(1, "1 - Learning", "#54962B", false, new ArrayList<>()));
                }
                LearningCategory firstCat = table.getCategories().get(0);
                if (!firstCat.getSubcategories().isEmpty()) {
                    matchedSub = firstCat.getSubcategories().get(0);
                    matchedMetric = findBestMetricInSubcategory(matchedSub, actName, section);
                } else {
                    LearningMetric m = new LearningMetric(LearningMetric.MetricType.TIME, "20'");
                    matchedSub = new LearningSubcategory("1", newItemTitle,
                            Collections.singletonList(new LearningActivityRow("P+R", null, Collections.singletonList(m))));
                    firstCat.getSubcategories().add(matchedSub);
                    matchedMetric = m;
                }
            }
        }

        if (matchedMetric != null) {
            for (TimeStampInterval ts : intervals) {
                matchedMetric.addTimeStamp(ts);
            }
        }
        if (section == DailyStatSection.GAMING && matchedSub != null) {
            String cleanComment = sessionComment != null ? sessionComment.trim() : "";
            if (hasExplicitComment || wasCreatedNow
                    || (!cleanComment.isEmpty() && !cleanComment.equals(matchedSub.getComment().trim()))) {
                matchedSub.setComment(cleanComment);
            }
        }
        if (section == DailyStatSection.HOBBY && matchedSub != null) {
            matchedSub.setChecked(matchedSub.getTotalMinutes() >= 20);
        }

        LearningExcelTable genTable = GeneralStatsStorage.loadTable(context, sqlDate);
        if (section == DailyStatSection.READING_BOOKS) {
            ReadingBooksStorage.saveTable(context, sqlDate, table);
            GeneralStatsSyncHelper.syncReadingIntoGeneralStats(table, genTable);
        } else if (section == DailyStatSection.HOBBY) {
            HobbyStorage.saveTable(context, sqlDate, table);
            GeneralStatsSyncHelper.syncHobbyIntoGeneralStats(table, genTable);
        } else if (section == DailyStatSection.GAMING) {
            GamingStorage.saveTable(context, sqlDate, table);
            GeneralStatsSyncHelper.syncGamingIntoGeneralStats(table, genTable);
        } else {
            LearningExcelStorage.saveTable(context, sqlDate, table);
            GeneralStatsSyncHelper.syncLearningIntoGeneralStats(table, genTable);
        }
        GeneralStatsStorage.saveTable(context, sqlDate, genTable);

        DailyStatsAzureSync.pushSectionDebounced(context, sqlDate, section, table);
        DailyStatsAzureSync.pushSectionDebounced(context, sqlDate, DailyStatSection.GENERAL_STATS, genTable);
        DailyStatsAzureSync.flushPending(context);

        if (matchedSub != null && !matchedSub.getName().trim().isEmpty()) {
            return section.getDisplayName() + " > " + matchedSub.getName();
        }
        return section.getDisplayName();
    }

    private static LearningMetric findMetricById(LearningExcelTable table, String metricId) {
        if (table == null || metricId == null || metricId.trim().isEmpty()) return null;
        for (LearningCategory cat : table.getCategories()) {
            for (LearningSubcategory sub : cat.getSubcategories()) {
                for (LearningActivityRow act : sub.getActivities()) {
                    for (LearningMetric m : act.getMetrics()) {
                        if (metricId.equals(m.getId())) return m;
                    }
                }
            }
        }
        return null;
    }

    private static LearningSubcategory findSubcategoryForMetric(LearningExcelTable table, LearningMetric metric) {
        if (table == null || metric == null) return null;
        for (LearningCategory cat : table.getCategories()) {
            for (LearningSubcategory sub : cat.getSubcategories()) {
                for (LearningActivityRow act : sub.getActivities()) {
                    if (act.getMetrics().contains(metric)) return sub;
                }
            }
        }
        return null;
    }

    private static LearningSubcategory findMatchingSubcategory(
            LearningExcelTable table, String catName, String subNum, String subName) {
        if (table == null) return null;
        for (LearningCategory cat : table.getCategories()) {
            if (catName != null && !catName.trim().isEmpty() && !catName.equalsIgnoreCase(cat.getName())) {
                continue;
            }
            for (LearningSubcategory sub : cat.getSubcategories()) {
                if (subName != null && !subName.trim().isEmpty() && subName.trim().equalsIgnoreCase(sub.getName().trim())) {
                    return sub;
                }
                if (subNum != null && !subNum.trim().isEmpty() && subNum.trim().equalsIgnoreCase(sub.getNumber().trim())) {
                    return sub;
                }
            }
        }
        if (subName != null && !subName.trim().isEmpty()) {
            for (LearningCategory cat : table.getCategories()) {
                for (LearningSubcategory sub : cat.getSubcategories()) {
                    if (subName.trim().equalsIgnoreCase(sub.getName().trim())) return sub;
                }
            }
        }
        return null;
    }

    private static LearningMetric findBestMetricInSubcategory(
            LearningSubcategory sub, String actName, DailyStatSection section) {
        if (sub == null) return null;
        for (LearningActivityRow act : sub.getActivities()) {
            if (actName != null && !actName.trim().isEmpty()
                    && !actName.trim().equalsIgnoreCase(act.getName().trim())) {
                continue;
            }
            for (LearningMetric m : act.getMetrics()) {
                if (section != DailyStatSection.READING_BOOKS && m.getType() == LearningMetric.MetricType.TIME) {
                    return m;
                }
            }
            if (!act.getMetrics().isEmpty()) return act.getMetrics().get(0);
        }
        for (LearningActivityRow act : sub.getActivities()) {
            for (LearningMetric m : act.getMetrics()) {
                if (section != DailyStatSection.READING_BOOKS && m.getType() == LearningMetric.MetricType.TIME) {
                    return m;
                }
            }
        }
        if (!sub.getActivities().isEmpty() && !sub.getActivities().get(0).getMetrics().isEmpty()) {
            return sub.getActivities().get(0).getMetrics().get(0);
        }
        return null;
    }

    // --- AZURE SYNC FOR TIMERS & SCHEMA ---

    public static void ensureSchemaOnce(Context context) {
        if (schemaEnsured) return;
        schemaEnsured = true;
        GetFromSQLDatabase.runAzureQueryAIChat(
                DailyStatsQueryMaker.ensureTimersAndTimestampsSchemaQuery(),
                new AzureDataCallback() {
                    @Override public void onSuccess(ArrayList<RowInTable> resultTable) {}
                    @Override public void onFailure(String errorMessage) {
                        Log.w(TAG, "Schema check notice: " + errorMessage);
                    }
                });
    }

    private static void pushTimerToAzure(Context context, TimerSession session) {
        if (session == null) return;
        String q = DailyStatsQueryMaker.upsertTimerQuery(session);
        GetFromSQLDatabase.runAzureQueryAIChat(q, new AzureDataCallback() {
            @Override public void onSuccess(ArrayList<RowInTable> resultTable) {}
            @Override public void onFailure(String errorMessage) {
                Log.w(TAG, "Push timer failed: " + errorMessage);
            }
        });
    }

    private static void deleteTimerFromAzure(String timerId) {
        if (timerId == null || timerId.trim().isEmpty()) return;
        String q = DailyStatsQueryMaker.deleteTimerQuery(timerId);
        GetFromSQLDatabase.runAzureQueryAIChat(q, new AzureDataCallback() {
            @Override public void onSuccess(ArrayList<RowInTable> resultTable) {}
            @Override public void onFailure(String errorMessage) {
                Log.w(TAG, "Delete timer failed: " + errorMessage);
            }
        });
    }

    private static void recordDeletedTimerId(Context context, String timerId) {
        SharedPreferences prefs = context.getApplicationContext().getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE);
        List<String> list = loadDeletedIds(prefs);
        if (!list.contains(timerId)) {
            list.add(timerId);
            if (list.size() > 50) list.remove(0);
            JSONArray arr = new JSONArray();
            for (String id : list) arr.put(id);
            prefs.edit().putString(KEY_DELETED_IDS_JSON, arr.toString()).apply();
        }
    }

    private static List<String> loadDeletedIds(SharedPreferences prefs) {
        List<String> list = new ArrayList<>();
        String raw = prefs.getString(KEY_DELETED_IDS_JSON, "");
        if (raw != null && !raw.isEmpty()) {
            try {
                JSONArray arr = new JSONArray(raw);
                for (int i = 0; i < arr.length(); i++) list.add(arr.optString(i));
            } catch (Exception ignored) {}
        }
        return list;
    }

    public static void pullTimersFromAzure(Context context, AzureTimersCallback callback) {
        final Context appCtx = context.getApplicationContext();
        String query = DailyStatsQueryMaker.getAllActiveTimersQuery();
        GetFromSQLDatabase.runAzureQueryAIChat(query, new AzureDataCallback() {
            @Override
            public void onSuccess(ArrayList<RowInTable> resultTable) {
                boolean updated = false;
                if (resultTable != null && !resultTable.isEmpty()) {
                    synchronized (TimerManager.class) {
                        ensureLoaded(appCtx);
                        SharedPreferences prefs = appCtx.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE);
                        List<String> deletedIds = loadDeletedIds(prefs);
                        Map<String, TimerSession> localById = new LinkedHashMap<>();
                        for (TimerSession s : cachedTimers) localById.put(s.getId(), s);

                        for (RowInTable row : resultTable) {
                            String id = row.getValue("timer_id");
                            if (id == null || id.trim().isEmpty() || "null".equalsIgnoreCase(id) || deletedIds.contains(id)) {
                                continue;
                            }
                            long cloudTs = parseLongSafe(row.getValue("client_updated_ms"));
                            TimerSession existing = localById.get(id);
                            if (existing == null || cloudTs > existing.getLastUpdatedMs()) {
                                DailyStatSection sec = DailyStatSection.fromId(row.getValue("section_id"));
                                String dayDate = safeStr(row.getValue("day_date"), MyDate.getCurrentDayInSQLFormat());
                                String title = safeStr(row.getValue("title"), sec.getDisplayName());
                                String cat = safeStr(row.getValue("category_name"), "");
                                String subNum = safeStr(row.getValue("item_number"), "");
                                String subName = safeStr(row.getValue("item_name"), "");
                                String actName = safeStr(row.getValue("activity_name"), "");
                                String metricId = safeStr(row.getValue("metric_id"), "");
                                boolean isCountdown = "1".equals(row.getValue("is_countdown")) || "true".equalsIgnoreCase(row.getValue("is_countdown"));
                                long targetMs = parseLongSafe(row.getValue("target_seconds")) * 1000L;
                                long initStart = parseLongSafe(row.getValue("initial_start_ms"));
                                long curStart = parseLongSafe(row.getValue("current_segment_start_ms"));
                                boolean isRunning = "1".equals(row.getValue("is_running")) || "true".equalsIgnoreCase(row.getValue("is_running"));
                                List<TimerSegment> segs = TimerSession.parseSegmentsJson(row.getValue("segments_json"));
                                String comment = safeStr(row.getValue("comment_text"), "");

                                TimerSession cloudSession = new TimerSession(
                                        id, sec, dayDate, cat, subNum, subName, actName, metricId,
                                        title, isCountdown, targetMs, initStart, curStart, isRunning, segs, comment, cloudTs);

                                if (existing != null) {
                                    int pos = cachedTimers.indexOf(existing);
                                    if (pos >= 0) cachedTimers.set(pos, cloudSession);
                                } else {
                                    cachedTimers.add(cloudSession);
                                }
                                updated = true;
                            }
                        }
                        if (updated) persistLocal(appCtx);
                    }
                }
                if (callback != null) callback.onComplete(updated);
            }

            @Override
            public void onFailure(String errorMessage) {
                Log.w(TAG, "Pull timers failed: " + errorMessage);
                if (callback != null) callback.onComplete(false);
            }
        });
    }

    private static String safeStr(String s, String fallback) {
        if (s == null || "null".equalsIgnoreCase(s.trim())) return fallback;
        return s;
    }

    private static long parseLongSafe(String s) {
        if (s == null || s.trim().isEmpty() || "null".equalsIgnoreCase(s.trim())) return 0L;
        try {
            return Long.parseLong(s.trim());
        } catch (Exception e) {
            try {
                return (long) Double.parseDouble(s.trim());
            } catch (Exception ignored) {
                return 0L;
            }
        }
    }
}