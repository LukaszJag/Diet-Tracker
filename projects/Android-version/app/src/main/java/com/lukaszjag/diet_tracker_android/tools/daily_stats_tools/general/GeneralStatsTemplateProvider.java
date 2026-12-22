package com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.general;

import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.learning.LearningActivityRow;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.learning.LearningCategory;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.learning.LearningExcelTable;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.learning.LearningMetric;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.learning.LearningSubcategory;

import java.util.ArrayList;
import java.util.Arrays;
import java.util.Collections;
import java.util.List;

public class GeneralStatsTemplateProvider {

    private static LearningMetric mTime(String target) {
        return new LearningMetric(LearningMetric.MetricType.TIME, target);
    }

    private static LearningMetric mPages(String target) {
        return new LearningMetric(LearningMetric.MetricType.PAGES, target);
    }

    private static LearningMetric mCount(String target) {
        return new LearningMetric(LearningMetric.MetricType.COUNT, target);
    }

    private static LearningMetric mBlank() {
        return new LearningMetric(LearningMetric.MetricType.TIME, "");
    }

    private static LearningActivityRow act(String name, LearningMetric... metrics) {
        return new LearningActivityRow(name, null, Arrays.asList(metrics));
    }

    private static LearningActivityRow plainMetrics(LearningMetric... metrics) {
        return new LearningActivityRow("", null, Arrays.asList(metrics));
    }

    private static LearningSubcategory sub(String num, String name, LearningActivityRow... acts) {
        return new LearningSubcategory(num, name, Arrays.asList(acts));
    }

    private static LearningCategory cat(int num, String name, String bgHex, LearningSubcategory... subs) {
        return new LearningCategory(num, name, bgHex, false, Arrays.asList(subs));
    }

    public static LearningExcelTable buildDefaultGeneralStatsTable() {
        List<LearningCategory> categories = new ArrayList<>();

        // Category 0: Ogólne
        categories.add(cat(0, "Ogólne", "#3C78D8",
                sub("1", "Czytanie książek", plainMetrics(mPages("20str"))),
                sub("2", "Hobby", plainMetrics(mTime("20'")))
        ));

        // 1 - Java ecosystem
        categories.add(cat(1, "1 - Java ecosystem", "#54962B",
                sub("1", "Java", plainMetrics(mPages("4 str."), mTime("20'"))),
                sub("2", "Spring", plainMetrics(mPages("4str."), mTime("20'"), mCount("2"))),
                sub("3", "JUnit", plainMetrics(mPages("4 str."), mTime("20'"))),
                sub("4", "Android", plainMetrics(mPages("4 str"), mTime("20'"))),
                sub("5", "Java – Web Scraping", plainMetrics(mPages("4str."), mTime("20'"))),
                sub("6", "Java - Diet Tracker",
                        act("Wprowadzić dni", mCount("4 dni"), mTime("20'")))
        ));

        // 2 - Frontend
        categories.add(cat(2, "2 - Frontend", "#7A73B5",
                sub("1", "HTML, CSS:.", plainMetrics(mTime("20'"), mCount("2"))),
                sub("2", "JavaScript", plainMetrics(mTime("20'")))
        ));

        // 3 - Cloud and Infrastructure
        categories.add(cat(3, "3 - Cloud and Infrastructure", "#888888",
                sub("1", "Linux", plainMetrics(mCount("2"), mPages("4str."), mTime("20'"))),
                sub("2", "PowerShell", plainMetrics(mPages("4str."), mTime("20'"))),
                sub("3", "Network", plainMetrics(mCount("2"), mPages("4 str."), mTime("20'"))),
                sub("4", "Cloud", plainMetrics(mCount("2"), mPages("4 str."), mTime("20'"))),
                sub("5", "Windows Server", plainMetrics(mPages("4str."), mTime("20'"))),
                sub("6", "Windows", plainMetrics(mTime("20'"))),
                sub("7", "Containers", plainMetrics(mTime("20'"))),
                sub("8", "SCCM - System Center Configuration Manager \n(MECM - Microsoft Endpoint Configuration Manager)",
                        plainMetrics(mTime("20'")))
        ));

        // 4 - Gamedev
        categories.add(cat(4, "4 - Gamedev", "#595959",
                sub("1", "UE5 - własne projekty", plainMetrics(mTime("20'")))
        ));

        // 5 - Computer Science
        categories.add(cat(5, "5 - Computer Science", "#FF9900",
                sub("1", "Algorytmy", plainMetrics(mTime("20'"))),
                sub("2", "General IT Knowledge", plainMetrics(mCount("2"), mTime("20'")))
        ));

        // 6 - Soft Skills
        categories.add(cat(6, "6 - Soft Skills", "#836CB5",
                sub("1", "Szukanie pracy", plainMetrics(mTime("20'"))),
                sub("2", "Japoński",
                        act("Busuu", mCount("3")),
                        act("Duolingo", mCount("15"))),
                sub("3", "Angielski", plainMetrics(mTime("20'")))
        ));

        // 7 - Versatile Frameworks
        categories.add(cat(7, "7 - Versatile Frameworks", "#FFFF00",
                sub("1", "Python", plainMetrics(mTime("20'"))),
                sub("2", ".NET(C#)", plainMetrics(mTime("20'")))
        ));

        // 8 - WSB
        categories.add(cat(8, "8 - WSB", "#4A86E8",
                sub("1", "WSB", plainMetrics(mTime("20'")))
        ));

        // 9 - Certs
        categories.add(cat(9, "9 - Certs", "#F69322",
                sub("1", "CompTIA A+", plainMetrics(mTime("20'"))),
                sub("2", "CompTIA Network +", plainMetrics(mTime("20'"))),
                sub("3", "CompTIA Linux +", plainMetrics(mTime("20'")))
        ));

        // 10 - Backend
        categories.add(cat(10, "10 - Backend", "#5E728E",
                sub("x", "", new LearningActivityRow("", null, Collections.singletonList(mBlank())))
        ));

        // 11 - Microsoft Office
        categories.add(cat(11, "11 - Microsoft Office", "#FFFF00",
                sub("1", "Microsoft Office", plainMetrics(mTime("20'")))
        ));

        // 12 - Low-Level Languages
        categories.add(cat(12, "12 - Low-Level Languages", "#5A8BB5",
                sub("1", "C", plainMetrics(mTime("20'"))),
                sub("2", "C++", plainMetrics(mTime("20'")))
        ));

        // 13 - Dev Tools
        categories.add(cat(13, "13 - Dev Tools", "#595959",
                sub("1", "Git", plainMetrics(mTime("20'"))),
                sub("2", "Jira", plainMetrics(mTime("20'"))),
                sub("3", "Postman", plainMetrics(mTime("20'")))
        ));

        // 14 - AI & Machine Learning
        categories.add(cat(14, "14 - AI & Machine Learning", "#765FA6",
                sub("1", "AI Assistants", plainMetrics(mTime("20'"))),
                sub("2", "Machine Learning Basics", plainMetrics(mPages("4str."), mTime("20'")))
        ));

        // 16 - Data and Business Intelligence
        categories.add(cat(16, "16 - Data and Business Intelligence", "#9A8FB8",
                sub("1", "Power BI", plainMetrics(mTime("20'"))),
                sub("2", "SQL", plainMetrics(mTime("20'")))
        ));

        LearningExcelTable table = new LearningExcelTable(categories, "");
        table.setGeneralStatsMode(true);
        table.setTopBannerText(LearningExcelTable.DEFAULT_GENERAL_TOP_BANNER);
        return table;
    }
}