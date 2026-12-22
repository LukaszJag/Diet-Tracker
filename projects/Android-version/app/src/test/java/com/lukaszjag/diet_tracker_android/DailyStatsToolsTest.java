package com.lukaszjag.diet_tracker_android;

import static org.junit.Assert.assertEquals;
import static org.junit.Assert.assertFalse;
import static org.junit.Assert.assertTrue;

import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.ColorNoteParser;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.DailyStatItem;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.DailyStatsStorage;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.StatsDurationParser;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.general.GeneralStatsSyncHelper;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.general.GeneralStatsTemplateProvider;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.learning.LearningCategory;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.learning.LearningExcelTable;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.learning.LearningExcelTemplateProvider;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.learning.LearningMetric;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.learning.LearningSubcategory;

import org.junit.Test;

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

        LearningMetric blankMetric = new LearningMetric(LearningMetric.MetricType.TIME, "");
        blankMetric.addEntry(18);
        assertEquals("18'", blankMetric.getDisplayText());
        blankMetric.addEntry(7);
        assertEquals("18' + 7' = 25'", blankMetric.getDisplayText());

        LearningMetric twoHourTest = new LearningMetric(LearningMetric.MetricType.TIME, "2\"");
        twoHourTest.addEntry(72);
        twoHourTest.addEntry(48);
        assertEquals("1\"12' + 48' = 2\"/2\"", twoHourTest.getDisplayText());
        assertTrue(twoHourTest.isTargetMet());
    }

    @Test
    public void learningExcelTemplateAndEditableFieldsRoundtrip() {
        LearningExcelTable table = LearningExcelTemplateProvider.buildDefaultExcelTable();
        assertEquals(16, table.getCategories().size());
        assertEquals("1 - Java ecosystem", table.getCategories().get(0).getDarkDisplayText());

        table.setTopBannerText("Custom Banner");
        table.setTopTotalLabel("Total Time:");
        table.setTopTotalTarget("4\"");
        table.setSumaLabel("Sum");
        table.setKomentarzLabel("Notes");

        LearningCategory cat0 = table.getCategories().get(0);
        cat0.setName("1 - Java Custom");
        cat0.setDarkDisplayOverride("1 - Java Override");
        cat0.getSubcategories().get(0).setName("Core Java");
        cat0.getSubcategories().get(0).setOgolneLabel("Summary:");
        cat0.getSubcategories().get(0).getActivities().get(0).setName("Book");

        LearningExcelTable blankCopy = table.copyBlank();
        assertEquals("Custom Banner", blankCopy.getTopBannerText());
        assertEquals("Total Time:", blankCopy.getTopTotalLabel());
        assertEquals("4\"", blankCopy.getTopTotalTarget());
        assertEquals("Sum", blankCopy.getSumaLabel());
        assertEquals("Notes", blankCopy.getKomentarzLabel());
        assertEquals("1 - Java Override", blankCopy.getCategories().get(0).getDarkDisplayText());
        assertEquals("Core Java", blankCopy.getCategories().get(0).getSubcategories().get(0).getName());
        assertEquals("Summary:", blankCopy.getCategories().get(0).getSubcategories().get(0).getOgolneLabel());
        assertEquals("Book", blankCopy.getCategories().get(0).getSubcategories().get(0).getActivities().get(0).getName());
    }

    @Test
    public void generalStatsTemplateSupportsLearningFeaturesAndDiffMath() {
        LearningExcelTable gen = GeneralStatsTemplateProvider.buildDefaultGeneralStatsTable();
        assertTrue(gen.isGeneralStatsMode());
        assertEquals(2, gen.getOgolneTotalCount());
        assertEquals(39, gen.getNaukaTotalCount());

        LearningMetric javaTime = gen.getCategories().get(1).getSubcategories().get(0).getActivities().get(0).getMetrics().get(1);
        javaTime.addEntry(18);
        javaTime.addEntry(7);
        assertEquals("18' + 7' = 25'/20'", javaTime.getDisplayText());
        assertEquals(25, gen.getEffectiveNaukaMinutes());

        gen.getCzasGraniaMetric().addEntry(12);
        assertEquals(13, gen.getNaukaMinusGranieMinutes());
        assertEquals("+13'", StatsDurationParser.formatSignedMinutes(gen.getNaukaMinusGranieMinutes()));

        LearningExcelTable restored = LearningExcelTable.fromJsonObject(gen.toJsonObject());
        assertTrue(restored.isGeneralStatsMode());
        assertEquals(25, restored.getEffectiveNaukaMinutes());
        assertEquals(12, restored.getEffectiveGamingMinutes());
        assertEquals(13, restored.getNaukaMinusGranieMinutes());
    }

    @Test
    public void learningDataAutomaticallyUpdatesGeneralStats() {
        LearningExcelTable learning = LearningExcelTemplateProvider.buildDefaultExcelTable();
        LearningExcelTable general = GeneralStatsTemplateProvider.buildDefaultGeneralStatsTable();

        // Log 18' + 7' in Learning -> 1. Java (Książka) and 4 pages
        LearningSubcategory learnJava = learning.getCategories().get(0).getSubcategories().get(0);
        learnJava.getActivities().get(0).getMetrics().get(0).addEntry(4);
        learnJava.getActivities().get(0).getMetrics().get(1).addEntry(18);
        learnJava.getActivities().get(0).getMetrics().get(1).addEntry(7);

        // Sync Learning -> General stats
        GeneralStatsSyncHelper.syncLearningIntoGeneralStats(learning, general);

        // Verify top Czas nauki updated
        assertEquals(25, general.getEffectiveNaukaMinutes());
        assertEquals("25'", general.getCzasNaukiMetric().getDisplayText());

        // Verify 1. Java under General stats -> Nauka updated with chained 18' + 7' = 25'/20', 4/4 str., and checked
        LearningSubcategory genJava = general.getCategories().get(1).getSubcategories().get(0);
        assertEquals("4/4 str.", genJava.getActivities().get(0).getMetrics().get(0).getDisplayText());
        assertEquals("18' + 7' = 25'/20'", genJava.getActivities().get(0).getMetrics().get(1).getDisplayText());
        assertTrue(genJava.isChecked());
        assertEquals(1, general.getNaukaCheckedCount());

        // Clearing Learning clears General stats too
        learnJava.getActivities().get(0).getMetrics().get(0).clearLogged();
        learnJava.getActivities().get(0).getMetrics().get(1).clearLogged();
        GeneralStatsSyncHelper.syncLearningIntoGeneralStats(learning, general);

        assertEquals(0, general.getEffectiveNaukaMinutes());
        assertFalse(genJava.isChecked());
        assertEquals(0, general.getNaukaCheckedCount());
    }

    @Test
    public void legacyDashStrippingPreservesContent() {
        assertEquals("1 - Java ecosystem", DailyStatsStorage.stripLongDashes("1 -------------------------------------------------------------------- Java ecosystem"));
        assertEquals("22.12.26", DailyStatsStorage.stripLongDashes("---------- 22.12.26"));
        assertEquals("Czytanie książek", DailyStatsStorage.stripLongDashes("----------------- Czytanie książek -----------------------"));
        assertEquals("1. Java:\n-> 18'/20'", DailyStatsStorage.stripLongDashes("1. Java:\n-> 18'/20'"));
    }
}