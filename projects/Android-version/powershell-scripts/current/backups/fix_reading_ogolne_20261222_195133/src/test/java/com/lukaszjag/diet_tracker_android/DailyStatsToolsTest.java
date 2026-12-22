package com.lukaszjag.diet_tracker_android;

import static org.junit.Assert.assertEquals;
import static org.junit.Assert.assertFalse;
import static org.junit.Assert.assertTrue;

import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.ColorNoteParser;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.DailyStatItem;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.DailyStatsStorage;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.StatsDurationParser;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.gaming.GamingTemplateProvider;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.general.GeneralStatsSyncHelper;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.general.GeneralStatsTemplateProvider;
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
        assertEquals(71, StatsDurationParser.parseDurationMinutes("-> 48' + 23'"));
        assertEquals(12, StatsDurationParser.parseDurationMinutes("-> 12'"));
        assertEquals(72, StatsDurationParser.parseDurationMinutes("-> 1\"12'/20'"));
        assertEquals(0, StatsDurationParser.parseDurationMinutes("-> /20'"));
        assertEquals(0, StatsDurationParser.parseDurationMinutes("-> 4/4 str."));
        assertEquals("+1\"", StatsDurationParser.formatSignedMinutes(72 - 12));
        assertEquals(8, StatsDurationParser.parsePagesNumerator("-> 1 + 2 = 3 + 5 = 8"));
        assertEquals(12, StatsDurationParser.parsePagesNumerator("1 + 11 = 12/20str"));
    }

    @Test
    public void colorNoteParserPreservesMultilineAndCheckedState() {
        String sample = "[ ] Czas nauki:\n-> 1\"12'\nCzas hobby:\n-> 48'\n[V] 2. Hobby -> 1\"11'/20'\n";
        List<DailyStatItem> parsed = ColorNoteParser.parse(sample);

        assertEquals(2, parsed.size());
        assertFalse(parsed.get(0).isChecked());
        assertTrue(parsed.get(0).getText().contains("Czas hobby:"));
        assertTrue(parsed.get(1).isChecked());
        assertEquals("2. Hobby -> 1\"11'/20'", parsed.get(1).getText());
    }

    @Test
    public void pagesRunningSumFormattingMatchesSpec() {
        LearningMetric single = new LearningMetric(LearningMetric.MetricType.PAGES, "");
        single.addEntry(10);
        assertEquals("10", single.getDisplayText());

        LearningMetric two = new LearningMetric(LearningMetric.MetricType.PAGES, "");
        two.addEntry(1);
        two.addEntry(11);
        assertEquals("1 + 11 = 12", two.getDisplayText());

        LearningMetric three = new LearningMetric(LearningMetric.MetricType.PAGES, "");
        three.addEntry(1);
        three.addEntry(2);
        three.addEntry(5);
        assertEquals("1 + 2 = 3 + 5 = 8", three.getDisplayText());

        LearningMetric book = new LearningMetric(LearningMetric.MetricType.PAGES, "10");
        book.addEntry(2);
        book.addEntry(5);
        assertEquals("2 + 5 = 7/10", book.getDisplayText());
        assertFalse(book.isTargetMet());
    }

    @Test
    public void readingBooksAutoSyncToGeneralStatsUpdatesPagesAndOgolneCounter() {
        LearningExcelTable reading = ReadingBooksTemplateProvider.buildDefaultReadingBooksTable();
        LearningExcelTable general = GeneralStatsTemplateProvider.buildDefaultGeneralStatsTable();

        assertTrue(reading.isReadingMode());
        assertEquals(10, reading.getTotalSubcategoryCount());
        assertEquals("20", reading.getTopTotalTarget());

        LearningMetric book3Metric = reading.getCategories().get(0).getSubcategories().get(2)
                .getActivities().get(0).getMetrics().get(0);
        book3Metric.addEntry(2);
        book3Metric.addEntry(5);
        assertEquals("2 + 5 = 7/10", book3Metric.getDisplayText());
        assertEquals("2 + 5 = 7", reading.getFormattedPagesExpression());

        GeneralStatsSyncHelper.syncReadingIntoGeneralStats(reading, general);

        assertEquals("2 + 5 = 7", general.getCzytanieStronMetric().getDisplayText());
        assertEquals("2 + 5 = 7/20str", general.getCategories().get(0).getSubcategories().get(0)
                .getActivities().get(0).getMetrics().get(0).getDisplayText());
        assertFalse(general.getCategories().get(0).getSubcategories().get(0).isChecked());
        assertEquals(0, general.getOgolneCheckedCount());

        reading.getCategories().get(0).getSubcategories().get(0)
                .getActivities().get(0).getMetrics().get(0).addEntry(13);
        GeneralStatsSyncHelper.syncReadingIntoGeneralStats(reading, general);

        assertEquals(20, reading.getTotalPages());
        assertEquals("13 + 2 = 15 + 5 = 20", general.getCzytanieStronMetric().getDisplayText());
        assertEquals("13 + 2 = 15 + 5 = 20/20str", general.getCategories().get(0).getSubcategories().get(0)
                .getActivities().get(0).getMetrics().get(0).getDisplayText());
        assertTrue(general.getCategories().get(0).getSubcategories().get(0).isChecked());
        assertEquals(1, general.getOgolneCheckedCount());
    }

    @Test
    public void gamingAndLearningAutoSyncToGeneralStatsMatchesUserExample() {
        LearningExcelTable learning = LearningExcelTemplateProvider.buildDefaultExcelTable();
        LearningExcelTable gaming = GamingTemplateProvider.buildDefaultGamingTable();
        LearningExcelTable general = GeneralStatsTemplateProvider.buildDefaultGeneralStatsTable();

        LearningSubcategory learnJava = learning.getCategories().get(0).getSubcategories().get(0);
        learnJava.getActivities().get(0).getMetrics().get(1).addEntry(60);
        learnJava.getActivities().get(0).getMetrics().get(1).addEntry(15);

        LearningMetric g1Metric = new LearningMetric(LearningMetric.MetricType.TIME, "x'");
        g1Metric.addEntry(80);
        LearningSubcategory game1 = new LearningSubcategory("1", "S2",
                Collections.singletonList(new LearningActivityRow("", null, Collections.singletonList(g1Metric))));

        LearningMetric g2Metric = new LearningMetric(LearningMetric.MetricType.TIME, "x'");
        g2Metric.addEntry(10);
        LearningSubcategory game2 = new LearningSubcategory("2", "CS2",
                Collections.singletonList(new LearningActivityRow("", null, Collections.singletonList(g2Metric))));

        gaming.getCategories().get(0).getSubcategories().add(game1);
        gaming.getCategories().get(0).getSubcategories().add(game2);

        GeneralStatsSyncHelper.syncLearningIntoGeneralStats(learning, general);
        GeneralStatsSyncHelper.syncGamingIntoGeneralStats(gaming, general);

        assertEquals("1\" + 15' = 1\"15'", general.getCzasNaukiMetric().getDisplayText());
        assertEquals("1\"20' + 10' = 1\"30'", general.getCzasGraniaMetric().getDisplayText());
        assertEquals(-15, general.getNaukaMinusGranieMinutes());
    }

    @Test
    public void legacyDashStrippingPreservesContent() {
        assertEquals("1 - Java ecosystem", DailyStatsStorage.stripLongDashes("1 -------------------------------------------------------------------- Java ecosystem"));
        assertEquals("22.12.26", DailyStatsStorage.stripLongDashes("---------- 22.12.26"));
        assertEquals("Czytanie książek", DailyStatsStorage.stripLongDashes("----------------- Czytanie książek -----------------------"));
        assertEquals("1. Java:\n-> 18'/20'", DailyStatsStorage.stripLongDashes("1. Java:\n-> 18'/20'"));
    }
}