package com.lukaszjag.diet_tracker_android;

import static org.junit.Assert.assertEquals;
import static org.junit.Assert.assertFalse;
import static org.junit.Assert.assertTrue;

import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.ColorNoteParser;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.DailyStatItem;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.DailyStatSection;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.DailyStatsStorage;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.StatsDurationParser;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.cloud.DailyStatsAzureSync;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.cloud.DailyStatsQueryMaker;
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
}