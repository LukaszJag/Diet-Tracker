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
        three.addEntry(1);
        three.addEntry(2);
        three.addEntry(5);
        assertEquals("1 + 2 = 3 + 5 = 8", three.getDisplayText());
    }

    @Test
    public void readingBooksAutoSyncToGeneralStatsUpdatesPagesAndOgolneCounter() {
        LearningExcelTable reading = ReadingBooksTemplateProvider.buildDefaultReadingBooksTable();
        LearningExcelTable general = GeneralStatsTemplateProvider.buildDefaultGeneralStatsTable();

        reading.getCategories().get(0).getSubcategories().get(0).getActivities().get(0).getMetrics().get(0).addEntry(6);
        reading.getCategories().get(0).getSubcategories().get(1).getActivities().get(0).getMetrics().get(0).addEntry(22);

        GeneralStatsSyncHelper.syncReadingIntoGeneralStats(reading, general);

        assertEquals("6 + 22 = 28", general.getCzytanieStronMetric().getDisplayText());
        assertEquals("28/20str", general.getCategories().get(0).getSubcategories().get(0)
                .getActivities().get(0).getMetrics().get(0).getDisplayText());
        assertTrue(general.getCategories().get(0).getSubcategories().get(0).isChecked());
        assertEquals(1, general.getOgolneCheckedCount());
    }

    @Test
    public void hobbyTemplateAndAutoSyncToGeneralStatsUpdatesOgolne() {
        LearningExcelTable hobby = HobbyTemplateProvider.buildDefaultHobbyTable();
        LearningExcelTable general = GeneralStatsTemplateProvider.buildDefaultGeneralStatsTable();

        assertTrue(hobby.isHobbyMode());
        assertEquals(7, hobby.getCategories().size());
        assertEquals("20'", hobby.getTopTotalTarget());

        // 4. Szachy -> Granie z Graczem: 29'
        hobby.getCategories().get(3).getSubcategories().get(0)
                .getActivities().get(1).getMetrics().get(0).addEntry(29);
        assertEquals("29'", hobby.getFormattedTimeExpression());

        GeneralStatsSyncHelper.syncHobbyIntoGeneralStats(hobby, general);

        assertEquals("29'", general.getCzasHobbyMetric().getDisplayText());
        assertEquals("29'/20'", general.getCategories().get(0).getSubcategories().get(1)
                .getActivities().get(0).getMetrics().get(0).getDisplayText());
        assertTrue(general.getCategories().get(0).getSubcategories().get(1).isChecked());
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
        LearningMetric g2Metric = new LearningMetric(LearningMetric.MetricType.TIME, "x'");
        g2Metric.addEntry(10);
        gaming.getCategories().get(0).getSubcategories().add(new LearningSubcategory("1", "S2",
                Collections.singletonList(new LearningActivityRow("", null, Collections.singletonList(g1Metric)))));
        gaming.getCategories().get(0).getSubcategories().add(new LearningSubcategory("2", "CS2",
                Collections.singletonList(new LearningActivityRow("", null, Collections.singletonList(g2Metric)))));

        GeneralStatsSyncHelper.syncLearningIntoGeneralStats(learning, general);
        GeneralStatsSyncHelper.syncGamingIntoGeneralStats(gaming, general);

        assertEquals("1\" + 15' = 1\"15'", general.getCzasNaukiMetric().getDisplayText());
        assertEquals("1\"20' + 10' = 1\"30'", general.getCzasGraniaMetric().getDisplayText());
        assertEquals(-15, general.getNaukaMinusGranieMinutes());
    }

    @Test
    public void legacyDashStrippingPreservesContent() {
        assertEquals("1 - Java ecosystem", DailyStatsStorage.stripLongDashes("1 -------------------------------------------------------------------- Java ecosystem"));
    }
}