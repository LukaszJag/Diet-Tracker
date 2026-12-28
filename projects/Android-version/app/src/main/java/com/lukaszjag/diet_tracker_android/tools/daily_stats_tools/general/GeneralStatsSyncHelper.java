package com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.general;

import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.StatsDurationParser;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.TimeStampInterval;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.learning.LearningActivityRow;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.learning.LearningCategory;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.learning.LearningExcelTable;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.learning.LearningMetric;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.learning.LearningSubcategory;

import java.util.ArrayList;
import java.util.Collections;
import java.util.List;
import java.util.Locale;

public class GeneralStatsSyncHelper {

    public static void syncLearningIntoGeneralStats(
            LearningExcelTable learningTable,
            LearningExcelTable generalTable) {

        if (learningTable == null || generalTable == null) return;

        List<Integer> learningChunks = learningTable.getDisplayTimeChunks();
        LearningMetric czasNauki = generalTable.getCzasNaukiMetric();
        czasNauki.clearLogged();
        for (int v : learningChunks) {
            if (v > 0) czasNauki.addEntry(v);
        }

        for (LearningCategory genCat : generalTable.getCategories()) {
            if (genCat.getNumber() <= 0) continue;

            LearningCategory matchLearnCat = findMatchingCategory(learningTable, genCat);
            if (matchLearnCat == null) continue;

            for (LearningSubcategory genSub : genCat.getSubcategories()) {
                LearningSubcategory matchLearnSub = findMatchingSubcategory(matchLearnCat, genSub);
                if (matchLearnSub == null) continue;

                syncSubcategory(matchLearnSub, genSub);
            }
        }
    }

    public static void syncGamingIntoGeneralStats(
            LearningExcelTable gamingTable,
            LearningExcelTable generalTable) {

        if (gamingTable == null || generalTable == null) return;

        List<Integer> gameChunks = gamingTable.getDisplayTimeChunks();
        LearningMetric czasGrania = generalTable.getCzasGraniaMetric();
        czasGrania.clearLogged();
        for (int v : gameChunks) {
            if (v > 0) czasGrania.addEntry(v);
        }
    }

    public static void syncReadingIntoGeneralStats(
            LearningExcelTable readingTable,
            LearningExcelTable generalTable) {

        if (readingTable == null || generalTable == null) return;

        List<Integer> pageChunks = readingTable.getDisplayPageChunks();
        int totalPages = readingTable.getTotalPages();

        LearningMetric czytanieStron = generalTable.getCzytanieStronMetric();
        czytanieStron.clearLogged();
        for (int v : pageChunks) {
            if (v > 0) czytanieStron.addEntry(v);
        }

        updateOgolneReadingItem(generalTable, totalPages);
    }

    public static void syncHobbyIntoGeneralStats(
            LearningExcelTable hobbyTable,
            LearningExcelTable generalTable) {

        if (hobbyTable == null || generalTable == null) return;

        List<Integer> hobbyChunks = hobbyTable.getDisplayTimeChunks();
        int totalHobbyMins = hobbyTable.getTotalMinutes();

        LearningMetric czasHobby = generalTable.getCzasHobbyMetric();
        czasHobby.clearLogged();
        for (int v : hobbyChunks) {
            if (v > 0) czasHobby.addEntry(v);
        }

        updateOgolneHobbyItem(generalTable, totalHobbyMins);
    }

    public static void syncSummaryPagesToOgolne(LearningExcelTable generalTable) {
        if (generalTable == null) return;
        int totalPages = generalTable.getCzytanieStronMetric().getLoggedPages();
        updateOgolneReadingItem(generalTable, totalPages);
    }

    public static void syncSummaryHobbyToOgolne(LearningExcelTable generalTable) {
        if (generalTable == null) return;
        int hobbyMins = generalTable.getCzasHobbyMetric().getLoggedMinutes();
        updateOgolneHobbyItem(generalTable, hobbyMins);
    }

    private static void updateOgolneReadingItem(LearningExcelTable generalTable, int totalPages) {
        LearningSubcategory readingSub = findOgolneSubcategory(generalTable, "1", "czytanie");
        if (readingSub == null) return;

        LearningMetric targetMetric = findOrCreateMetric(readingSub, LearningMetric.MetricType.PAGES, "20str");
        targetMetric.setType(LearningMetric.MetricType.PAGES);
        if (targetMetric.getTarget().isEmpty()) {
            targetMetric.setTarget("20str");
        }
        targetMetric.clearLogged();
        if (totalPages > 0) {
            targetMetric.addEntry(totalPages);
        }

        int goal = targetMetric.parseGoalValue();
        if (goal <= 0) goal = 20;
        readingSub.setChecked(totalPages >= goal);
    }

    private static void updateOgolneHobbyItem(LearningExcelTable generalTable, int hobbyMins) {
        LearningSubcategory hobbySub = findOgolneSubcategory(generalTable, "2", "hobby");
        if (hobbySub == null) return;

        LearningMetric targetMetric = findOrCreateMetric(hobbySub, LearningMetric.MetricType.TIME, "20'");
        targetMetric.setType(LearningMetric.MetricType.TIME);
        if (targetMetric.getTarget().isEmpty()) {
            targetMetric.setTarget("20'");
        }
        targetMetric.clearLogged();
        if (hobbyMins > 0) {
            targetMetric.addEntry(hobbyMins);
        }

        int goal = targetMetric.parseGoalValue();
        if (goal <= 0) goal = 20;
        hobbySub.setChecked(hobbyMins >= goal);
    }

    private static LearningSubcategory findOgolneSubcategory(
            LearningExcelTable generalTable, String targetNum, String nameKeyword) {
        if (generalTable == null) return null;

        for (LearningCategory cat : generalTable.getCategories()) {
            String catNorm = normalizeName(cat.getName());
            if (cat.getNumber() == 0 || catNorm.contains("og\u00F3ln") || catNorm.contains("ogoln")) {
                for (LearningSubcategory sub : cat.getSubcategories()) {
                    String subNorm = normalizeName(sub.getName());
                    if (targetNum.equals(sub.getNumber().trim()) || subNorm.contains(nameKeyword)) {
                        return sub;
                    }
                }
            }
        }
        return null;
    }

    private static LearningMetric findOrCreateMetric(
            LearningSubcategory sub, LearningMetric.MetricType preferredType, String defaultTarget) {
        LearningMetric fallback = null;
        for (LearningActivityRow act : sub.getActivities()) {
            for (LearningMetric m : act.getMetrics()) {
                if (m.getType() == preferredType) return m;
                if (fallback == null) fallback = m;
            }
        }
        if (fallback != null) return fallback;

        LearningMetric created = new LearningMetric(preferredType, defaultTarget);
        sub.getActivities().add(new LearningActivityRow("", null, Collections.singletonList(created)));
        return created;
    }

    private static void syncSubcategory(LearningSubcategory learnSub, LearningSubcategory genSub) {
        List<Integer> timeChunks = collectMetricChunks(learnSub, LearningMetric.MetricType.TIME);
        List<Integer> pageChunks = collectMetricChunks(learnSub, LearningMetric.MetricType.PAGES);

        LearningMetric firstTimeMetric = null;
        LearningMetric firstPageMetric = null;
        List<LearningMetric> countMetricsInGen = new ArrayList<>();
        List<LearningActivityRow> countActivitiesInGen = new ArrayList<>();

        for (LearningActivityRow act : genSub.getActivities()) {
            for (LearningMetric gm : act.getMetrics()) {
                if (gm.getType() == LearningMetric.MetricType.TIME && firstTimeMetric == null) {
                    firstTimeMetric = gm;
                } else if (gm.getType() == LearningMetric.MetricType.PAGES && firstPageMetric == null) {
                    firstPageMetric = gm;
                } else if (gm.getType() == LearningMetric.MetricType.COUNT) {
                    countMetricsInGen.add(gm);
                    countActivitiesInGen.add(act);
                }
            }
        }

        if (firstTimeMetric != null) {
            firstTimeMetric.clearLogged();
            for (int v : timeChunks) {
                firstTimeMetric.addEntry(v);
            }
        }

        if (firstPageMetric != null) {
            firstPageMetric.clearLogged();
            for (int v : pageChunks) {
                firstPageMetric.addEntry(v);
            }
        }

        if (countMetricsInGen.size() == 1) {
            List<Integer> countChunks = collectMetricChunks(learnSub, LearningMetric.MetricType.COUNT);
            LearningMetric gm = countMetricsInGen.get(0);
            gm.clearLogged();
            for (int v : countChunks) {
                gm.addEntry(v);
            }
        } else if (countMetricsInGen.size() > 1) {
            for (int i = 0; i < countMetricsInGen.size(); i++) {
                LearningMetric gm = countMetricsInGen.get(i);
                String genActName = normalizeName(countActivitiesInGen.get(i).getName());
                gm.clearLogged();
                for (LearningActivityRow lAct : learnSub.getActivities()) {
                    String lName = normalizeName(lAct.getName());
                    if (!genActName.isEmpty() && !lName.isEmpty()
                            && (lName.contains(genActName) || genActName.contains(lName)
                            || (genActName.startsWith("busu") && lName.startsWith("busu")))) {
                        for (LearningMetric lm : lAct.getMetrics()) {
                            if (lm.getType() == LearningMetric.MetricType.COUNT) {
                                addChunksFromMetric(lm, gm);
                            }
                        }
                    }
                }
            }
        }

        boolean hasTimeMetric = (firstTimeMetric != null);
        boolean timeMet = hasTimeMetric && firstTimeMetric.isTargetMet();
        boolean nonTimeMet = false;
        if (!hasTimeMetric) {
            for (LearningActivityRow act : genSub.getActivities()) {
                for (LearningMetric gm : act.getMetrics()) {
                    if (gm.isTargetMet()) {
                        nonTimeMet = true;
                        break;
                    }
                }
            }
        }
        genSub.setChecked(learnSub.isChecked() || timeMet || nonTimeMet);
    }

    private static List<Integer> collectMetricChunks(LearningSubcategory sub, LearningMetric.MetricType type) {
        List<Integer> chunks = new ArrayList<>();
        for (LearningActivityRow act : sub.getActivities()) {
            for (LearningMetric m : act.getMetrics()) {
                if (type == LearningMetric.MetricType.TIME && m.getType() != LearningMetric.MetricType.TIME) {
                    for (TimeStampInterval ts : m.getTimeStamps()) {
                        if (ts.getDurationMinutes() > 0) chunks.add(ts.getDurationMinutes());
                    }
                    continue;
                }
                if (m.getType() != type) continue;
                if (!m.getEntries().isEmpty() || (type == LearningMetric.MetricType.TIME && !m.getTimeStamps().isEmpty())) {
                    for (int val : m.getEntries()) {
                        if (val > 0) chunks.add(val);
                    }
                    if (type == LearningMetric.MetricType.TIME) {
                        for (TimeStampInterval ts : m.getTimeStamps()) {
                            if (ts.getDurationMinutes() > 0) chunks.add(ts.getDurationMinutes());
                        }
                    }
                } else if (m.getCustomText() != null && !m.getCustomText().trim().isEmpty()) {
                    int parsed;
                    if (type == LearningMetric.MetricType.TIME) {
                        parsed = m.getLoggedMinutes();
                    } else if (type == LearningMetric.MetricType.PAGES) {
                        parsed = m.getLoggedPages();
                    } else {
                        parsed = StatsDurationParser.parsePagesNumerator(m.getCustomText());
                    }
                    if (parsed > 0) chunks.add(parsed);
                }
            }
        }
        return chunks;
    }

    private static void addChunksFromMetric(LearningMetric src, LearningMetric dest) {
        if (!src.getEntries().isEmpty()) {
            for (int v : src.getEntries()) {
                if (v > 0) dest.addEntry(v);
            }
        } else if (src.getCustomText() != null && !src.getCustomText().trim().isEmpty()) {
            int parsed = StatsDurationParser.parsePagesNumerator(src.getCustomText());
            if (parsed > 0) dest.addEntry(parsed);
        }
    }

    private static LearningCategory findMatchingCategory(LearningExcelTable learningTable, LearningCategory genCat) {
        for (LearningCategory lc : learningTable.getCategories()) {
            if (lc.getNumber() == genCat.getNumber()) {
                return lc;
            }
        }
        String genNorm = normalizeName(genCat.getName().replaceFirst("^\\d+\\s*[-\\u2013]\\s*", ""));
        for (LearningCategory lc : learningTable.getCategories()) {
            String lNorm = normalizeName(lc.getName().replaceFirst("^\\d+\\s*[-\\u2013]\\s*", ""));
            if (!genNorm.isEmpty() && genNorm.equals(lNorm)) {
                return lc;
            }
        }
        return null;
    }

    private static LearningSubcategory findMatchingSubcategory(LearningCategory learnCat, LearningSubcategory genSub) {
        for (LearningSubcategory ls : learnCat.getSubcategories()) {
            if (!genSub.getNumber().trim().isEmpty()
                    && genSub.getNumber().trim().equalsIgnoreCase(ls.getNumber().trim())) {
                return ls;
            }
        }
        String genNorm = normalizeName(genSub.getName());
        if (!genNorm.isEmpty()) {
            for (LearningSubcategory ls : learnCat.getSubcategories()) {
                if (genNorm.equals(normalizeName(ls.getName()))) {
                    return ls;
                }
            }
        }
        return null;
    }

    private static String normalizeName(String raw) {
        if (raw == null) return "";
        return raw.trim()
                .replace('\u2013', '-')
                .replace('\u2014', '-')
                .replaceAll("[^\\p{L}\\p{Nd}]+", "")
                .toLowerCase(Locale.ROOT);
    }
}