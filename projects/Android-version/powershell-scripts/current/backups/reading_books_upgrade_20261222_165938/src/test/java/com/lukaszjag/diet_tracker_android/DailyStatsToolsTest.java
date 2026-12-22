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
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.learning.LearningCategory;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.learning.LearningExcelTable;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.learning.LearningExcelTemplateProvider;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.learning.LearningMetric;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.learning.LearningSubcategory;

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
    public void learningMetricChainedTimeAdditionMatchesSpec() {
        LearningMetric m = new LearningMetric(LearningMetric.MetricType.TIME, "20'");
        assertEquals("/20'", m.getDisplayText());
        assertFalse(m.isTargetMet());

        m.addEntry(18);
        assertEquals("18'/20'", m.getDisplayText());
        assertEquals(18, m.getLoggedMinutes());
        assertFalse(m.isTargetMet());

        m.addEntry(7);
        assertEquals("18' + 7' = 25'/20'", m.getDisplayText());
        assertEquals(25, m.getLoggedMinutes());
        assertTrue(m.isTargetMet());

        LearningMetric gameMetric = new LearningMetric(LearningMetric.MetricType.TIME, "x'");
        gameMetric.addEntry(285); // 4"45'
        assertEquals("4\"45'/x'", gameMetric.getDisplayText());
    }

    @Test
    public void gamingAndLearningAutoSyncToGeneralStatsMatchesUserExample() {
        LearningExcelTable learning = LearningExcelTemplateProvider.buildDefaultExcelTable();
        LearningExcelTable gaming = GamingTemplateProvider.buildDefaultGamingTable();
        LearningExcelTable general = GeneralStatsTemplateProvider.buildDefaultGeneralStatsTable();

        // Learning: 1" (60') + 15' = 1"15' (75')
        LearningSubcategory learnJava = learning.getCategories().get(0).getSubcategories().get(0);
        learnJava.getActivities().get(0).getMetrics().get(1).addEntry(60);
        learnJava.getActivities().get(0).getMetrics().get(1).addEntry(15);

        // Gaming: Game 1 (1"20' = 80') + Game 2 (10') -> 1"20' + 10' = 1"30' (90') / 4"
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

        assertEquals("1\"20' + 10' = 1\"30'", gaming.getFormattedTimeExpression());
        assertEquals("4\"", gaming.getTopTotalTarget());

        GeneralStatsSyncHelper.syncLearningIntoGeneralStats(learning, general);
        GeneralStatsSyncHelper.syncGamingIntoGeneralStats(gaming, general);

        assertEquals("1\" + 15' = 1\"15'", general.getCzasNaukiMetric().getDisplayText());
        assertEquals("1\"20' + 10' = 1\"30'", general.getCzasGraniaMetric().getDisplayText());
        assertEquals(75, general.getEffectiveNaukaMinutes());
        assertEquals(90, general.getEffectiveGamingMinutes());
        assertEquals(-15, general.getNaukaMinusGranieMinutes());
        assertEquals("-15'", StatsDurationParser.formatSignedMinutes(general.getNaukaMinusGranieMinutes()));

        // JSON roundtrip preserves gamingMode
        LearningExcelTable restoredGaming = LearningExcelTable.fromJsonObject(gaming.toJsonObject());
        assertTrue(restoredGaming.isGamingMode());
        assertEquals("1\"20' + 10' = 1\"30'", restoredGaming.getFormattedTimeExpression());
    }

    @Test
    public void legacyDashStrippingPreservesContent() {
        assertEquals("1 - Java ecosystem", DailyStatsStorage.stripLongDashes("1 -------------------------------------------------------------------- Java ecosystem"));
        assertEquals("22.12.26", DailyStatsStorage.stripLongDashes("---------- 22.12.26"));
        assertEquals("Czytanie książek", DailyStatsStorage.stripLongDashes("----------------- Czytanie książek -----------------------"));
        assertEquals("1. Java:\n-> 18'/20'", DailyStatsStorage.stripLongDashes("1. Java:\n-> 18'/20'"));
    }
}