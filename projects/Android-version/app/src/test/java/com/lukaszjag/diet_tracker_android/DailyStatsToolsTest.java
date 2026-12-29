package com.lukaszjag.diet_tracker_android;

import static org.junit.Assert.assertEquals;
import static org.junit.Assert.assertFalse;
import static org.junit.Assert.assertTrue;

import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.ColorNoteParser;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.DailyStatItem;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.DailyStatSection;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.DailyStatsStorage;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.StatsDurationParser;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.TimeStampInterval;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.timer.TimerSession;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.cloud.DailyStatsAzureSync;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.cloud.DailyStatsQueryMaker;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.gaming.GamingStorage;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.gaming.GamingTemplateProvider;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.general.GeneralStatsSyncHelper;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.general.GeneralStatsTemplateProvider;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.hobby.HobbyTemplateProvider;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.learning.LearningActivityRow;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.learning.LearningExcelTable;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.learning.LearningExcelTemplateProvider;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.learning.LearningMetric;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.learning.LearningSubcategory;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.reading.ReadingBooksTemplateProvider;

import org.junit.Test;

import java.util.Collections;
import java.util.List;

public class DailyStatsToolsTest {

    @Test
    public void durationParsingMatchesOriginalFormats() {
        assertEquals(72, StatsDurationParser.parseDurationMinutes("-> 1\"12'"));
        assertEquals(71, StatsDurationParser.parseDurationMinutes("-> 48' + 23' = 1\"11'"));
        assertEquals(12, StatsDurationParser.parseDurationMinutes("-> 12'"));
        assertEquals("+1\"", StatsDurationParser.formatSignedMinutes(72 - 12));
        assertEquals(8, StatsDurationParser.parsePagesNumerator("-> 1 + 2 = 3 + 5 = 8"));
    }

    @Test
    public void colorNoteParserPreservesMultilineAndCheckedState() {
        String sample = "[ ] Czas nauki:\n-> 1\"12'\nCzas hobby:\n-> 48'\n[V] 2. Hobby -> 1\"11'/20'\n";
        List<DailyStatItem> parsed = ColorNoteParser.parse(sample);
        assertEquals(2, parsed.size());
        assertFalse(parsed.get(0).isChecked());
        assertTrue(parsed.get(1).isChecked());
    }

    @Test
    public void pagesRunningSumFormattingMatchesSpec() {
        LearningMetric three = new LearningMetric(LearningMetric.MetricType.PAGES, "");
        three.addEntry(1); three.addEntry(2); three.addEntry(5);
        assertEquals("1 + 2 = 3 + 5 = 8", three.getDisplayText());
    }

    @Test
    public void readingHobbyGamingLearningAutoSyncToGeneralStats() {
        LearningExcelTable learning = LearningExcelTemplateProvider.buildDefaultExcelTable();
        LearningExcelTable reading = ReadingBooksTemplateProvider.buildDefaultReadingBooksTable();
        LearningExcelTable hobby = HobbyTemplateProvider.buildDefaultHobbyTable();
        LearningExcelTable gaming = GamingTemplateProvider.buildDefaultGamingTable();
        LearningExcelTable general = GeneralStatsTemplateProvider.buildDefaultGeneralStatsTable();

        learning.getCategories().get(0).getSubcategories().get(0).getActivities().get(0).getMetrics().get(1).addEntry(75);
        reading.getCategories().get(0).getSubcategories().get(0).getActivities().get(0).getMetrics().get(0).addEntry(6);
        reading.getCategories().get(0).getSubcategories().get(1).getActivities().get(0).getMetrics().get(0).addEntry(22);
        hobby.getCategories().get(3).getSubcategories().get(0).getActivities().get(1).getMetrics().get(0).addEntry(29);

        LearningMetric g1 = new LearningMetric(LearningMetric.MetricType.TIME, "x'"); g1.addEntry(80);
        gaming.getCategories().get(0).getSubcategories().add(new LearningSubcategory("1", "S2",
                Collections.singletonList(new LearningActivityRow("", null, Collections.singletonList(g1)))));

        GeneralStatsSyncHelper.syncLearningIntoGeneralStats(learning, general);
        GeneralStatsSyncHelper.syncReadingIntoGeneralStats(reading, general);
        GeneralStatsSyncHelper.syncHobbyIntoGeneralStats(hobby, general);
        GeneralStatsSyncHelper.syncGamingIntoGeneralStats(gaming, general);

        assertEquals("28/20str", general.getCategories().get(0).getSubcategories().get(0).getActivities().get(0).getMetrics().get(0).getDisplayText());
        assertEquals("29'/20'", general.getCategories().get(0).getSubcategories().get(1).getActivities().get(0).getMetrics().get(0).getDisplayText());
        assertEquals(2, general.getOgolneCheckedCount());
        assertEquals(-5, general.getNaukaMinusGranieMinutes());
    }

    @Test
    public void azureOption3QueryMakerBuildsValidMergeAndItemLogs() {
        LearningExcelTable hobby = HobbyTemplateProvider.buildDefaultHobbyTable();
        hobby.getCategories().get(3).getSubcategories().get(0).getActivities().get(1).getMetrics().get(0).addEntry(29);
        hobby.getCategories().get(3).getSubcategories().get(0).setChecked(true);
        hobby.setComment("Szachy z O'Connor");

        List<DailyStatsQueryMaker.ItemLogRow> logs = DailyStatsAzureSync.extractItemLogRows(DailyStatSection.HOBBY, hobby);
        assertEquals(1, logs.size());
        assertEquals("Szachy", logs.get(0).itemName);
        assertEquals(29, logs.get(0).loggedValue);
        assertEquals("29'/20'", logs.get(0).loggedExpression);
        assertTrue(logs.get(0).checked);

        String sql = DailyStatsQueryMaker.upsertDayAndLogsQuery("2026-12-23", DailyStatSection.HOBBY, hobby, logs, 1766510000123L);
        assertTrue(sql.contains("MERGE [diet_tracker_schema].[daily_stats_days]"));
        assertTrue(sql.contains("DELETE FROM [diet_tracker_schema].[daily_stats_item_logs]"));
        assertTrue(sql.contains("INSERT INTO [diet_tracker_schema].[daily_stats_item_logs]"));
        assertTrue(sql.contains("N'Szachy z O''Connor'"));
        assertTrue(sql.contains("N'29''/20'''"));
    }

    @Test
    public void legacyDashStrippingPreservesContent() {
        assertEquals("1 - Java ecosystem", DailyStatsStorage.stripLongDashes("1 -------------------------------------------------------------------- Java ecosystem"));
    }

    @Test
    public void timeStampIntervalCalculatesSumAndModifiesCleanly() {
        TimeStampInterval ts1 = new TimeStampInterval(8, 10, 8, 35);
        assertEquals("08:10 - 08:35", ts1.getRangeFormatted());
        assertEquals(25, ts1.getDurationMinutes());

        ts1.setEndTime(8, 45);
        assertEquals(35, ts1.getDurationMinutes());

        TimeStampInterval midnight = new TimeStampInterval(23, 50, 0, 15);
        assertEquals(25, midnight.getDurationMinutes());

        LearningMetric metric = new LearningMetric(LearningMetric.MetricType.TIME, "1\"");
        metric.addTimeStamp(ts1);
        metric.addTimeStamp(new TimeStampInterval(10, 0, 10, 25));
        assertEquals(60, metric.getLoggedMinutes());
        assertEquals("08:10 - 08:45 (35') + 10:00 - 10:25 (25') = 1\"/1\"", metric.getDisplayText());

        LearningMetric roundTrip = LearningMetric.fromJsonObject(metric.toJsonObject());
        assertEquals(2, roundTrip.getTimeStamps().size());
        assertEquals(60, roundTrip.getLoggedMinutes());
    }

    @Test
    public void timerSessionPauseSplitsIntoTimestampGroupsAndBuildsSql() {
        TimerSession session = new TimerSession(
                DailyStatSection.LEARNING, "2026-12-28", "1 - Java ecosystem", "1", "Java", "P+R",
                "m-1", "1. Java > P+R", true, 20 * 60_000L);

        long t0 = 1766905800000L;
        session.startOrResume(t0);
        session.pause(t0 + 15 * 60_000L);
        session.startOrResume(t0 + 25 * 60_000L);

        List<TimeStampInterval> intervals = session.stopAndExtractIntervals(t0 + 40 * 60_000L);
        assertEquals(2, intervals.size());
        assertEquals(15, intervals.get(0).getDurationMinutes());
        assertEquals(15, intervals.get(1).getDurationMinutes());

        String timerSql = DailyStatsQueryMaker.upsertTimerQuery(session);
        assertTrue(timerSql.contains("daily_stats_timers"));
        assertTrue(timerSql.contains("1. Java > P+R"));

        LearningExcelTable learning = LearningExcelTemplateProvider.buildDefaultExcelTable();
        learning.getCategories().get(0).getSubcategories().get(0).getActivities().get(1).getMetrics().get(0)
                .addTimeStamp(intervals.get(0));
        List<DailyStatsQueryMaker.TimeStampLogRow> tsLogs =
                DailyStatsAzureSync.extractTimeStampLogs(DailyStatSection.LEARNING, learning);
        assertEquals(1, tsLogs.size());

        String fullSql = DailyStatsQueryMaker.upsertDayAndLogsQuery(
                "2026-12-28", DailyStatSection.LEARNING, learning,
                DailyStatsAzureSync.extractItemLogRows(DailyStatSection.LEARNING, learning),
                tsLogs, 1766908200000L);
        assertTrue(fullSql.contains("daily_stats_timestamps"));
    }

    @Test
    public void gamingItemCommentRoundTripsInJsonColorNoteAndAzureSql() {
        LearningExcelTable gaming = GamingTemplateProvider.buildDefaultGamingTable();

        LearningMetric m1 = new LearningMetric(LearningMetric.MetricType.TIME, "x'");
        m1.addEntry(45);
        LearningSubcategory game1 = new LearningSubcategory("1", "CS2",
                Collections.singletonList(new LearningActivityRow("", null, Collections.singletonList(m1))));
        game1.setComment("Premier z O'Connorem");

        LearningMetric m2 = new LearningMetric(LearningMetric.MetricType.TIME, "x'");
        LearningSubcategory game2 = new LearningSubcategory("2", "Wied\u017Amin 3",
                Collections.singletonList(new LearningActivityRow("", null, Collections.singletonList(m2))));
        game2.setComment("Nowy quest");

        gaming.getCategories().get(0).getSubcategories().add(game1);
        gaming.getCategories().get(0).getSubcategories().add(game2);

        LearningExcelTable decoded = LearningExcelTable.fromJsonObject(gaming.toJsonObject());
        assertEquals("Premier z O'Connorem", decoded.getCategories().get(0).getSubcategories().get(0).getComment());
        assertEquals("Nowy quest", decoded.getCategories().get(0).getSubcategories().get(1).getComment());

        LearningExcelTable copiedWithData = gaming.copyWithData();
        assertEquals("Premier z O'Connorem", copiedWithData.getCategories().get(0).getSubcategories().get(0).getComment());

        LearningExcelTable copiedBlank = gaming.copyBlank();
        assertEquals("", copiedBlank.getCategories().get(0).getSubcategories().get(0).getComment());

        String exported = GamingStorage.exportReadableText("2026-12-29", gaming);
        assertTrue(exported.contains("Komentarz: Premier z O'Connorem"));
        assertTrue(exported.contains("Komentarz: Nowy quest"));

        LearningExcelTable reimported = GamingStorage.importFromColorNoteText(exported);
        assertEquals(2, reimported.getTotalSubcategoryCount());
        assertEquals("Premier z O'Connorem", reimported.getCategories().get(0).getSubcategories().get(0).getComment());
        assertEquals(45, reimported.getCategories().get(0).getSubcategories().get(0).getTotalMinutes());
        assertEquals("Nowy quest", reimported.getCategories().get(0).getSubcategories().get(1).getComment());
        assertEquals(0, reimported.getCategories().get(0).getSubcategories().get(1).getTotalMinutes());

        List<DailyStatsQueryMaker.ItemLogRow> logs = DailyStatsAzureSync.extractItemLogRows(DailyStatSection.GAMING, gaming);
        assertEquals(2, logs.size());
        assertEquals("Premier z O'Connorem", logs.get(0).itemComment);
        assertEquals("Nowy quest", logs.get(1).itemComment);

        String upsertSql = DailyStatsQueryMaker.upsertDayAndLogsQuery(
                "2026-12-29", DailyStatSection.GAMING, gaming, logs, 1766990000000L);
        assertTrue(upsertSql.contains("[comment_text]"));
        assertTrue(upsertSql.contains("N'Premier z O''Connorem'"));
        assertTrue(upsertSql.contains("N'Nowy quest'"));

        String schemaSql = DailyStatsQueryMaker.ensureDailyStatsItemCommentSchemaQuery();
        assertTrue(schemaSql.contains("ALTER TABLE [diet_tracker_schema].[daily_stats_item_logs] ADD [comment_text] NVARCHAR(MAX) NULL"));
    }

    @Test
    public void runningTimerPreservesAndSerializesGamingCommentInJsonAndSql() {
        TimerSession session = new TimerSession(
                DailyStatSection.GAMING, "2026-12-29", "Gry", "1", "CS2", "",
                "m-g1", "1. CS2", false, 0L);
        session.startOrResume(1766990000000L);
        session.setComment("Grane z O'Connorem podczas timera");

        TimerSession copied = session.copy();
        assertEquals("Grane z O'Connorem podczas timera", copied.getComment());

        TimerSession decoded = TimerSession.fromJsonObject(session.toJsonObject());
        assertEquals("Grane z O'Connorem podczas timera", decoded.getComment());

        String upsertTimerSql = DailyStatsQueryMaker.upsertTimerQuery(session);
        assertTrue(upsertTimerSql.contains("daily_stats_timers"));
        assertTrue(upsertTimerSql.contains("[comment_text]"));
        assertTrue(upsertTimerSql.contains("Grane z O''''Connorem podczas timera"));

        String selectTimersSql = DailyStatsQueryMaker.getAllActiveTimersQuery();
        assertTrue(selectTimersSql.contains("[comment_text]"));

        String schemaSql = DailyStatsQueryMaker.ensureDailyStatsItemCommentSchemaQuery();
        assertTrue(schemaSql.contains("ALTER TABLE [diet_tracker_schema].[daily_stats_timers] ADD [comment_text] NVARCHAR(MAX) NULL"));
    }
}