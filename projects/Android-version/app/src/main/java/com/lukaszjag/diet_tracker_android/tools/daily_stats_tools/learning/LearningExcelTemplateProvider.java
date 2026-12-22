package com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.learning;

import java.util.ArrayList;
import java.util.Arrays;
import java.util.Collections;
import java.util.List;

public class LearningExcelTemplateProvider {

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

    private static LearningActivityRow actWhite(String name, LearningMetric... metrics) {
        return new LearningActivityRow(name, "#FFFFFF", Arrays.asList(metrics));
    }

    private static LearningSubcategory sub(String num, String name, LearningActivityRow... acts) {
        return new LearningSubcategory(num, name, Arrays.asList(acts));
    }

    private static LearningCategory cat(int num, String name, String bgHex, LearningSubcategory... subs) {
        return new LearningCategory(num, name, bgHex, false, Arrays.asList(subs));
    }

    public static LearningExcelTable buildDefaultExcelTable() {
        List<LearningCategory> categories = new ArrayList<>();

        // 1 - Java ecosystem (Green)
        categories.add(cat(1, "1 - Java ecosystem", "#54962B",
                sub("1", "Java",
                        act("Książka", mPages("4 str."), mTime("20'")),
                        act("P+R", mTime("20'"))
                ),
                sub("2", "Spring",
                        act("Książka", mPages("4 str."), mTime("20'")),
                        act("Udemy", mCount("2"), mTime("20'")),
                        act("P+R", mTime("20'"))
                ),
                sub("3", "JUNIT",
                        act("Książka", mPages("4 str."), mTime("20'")),
                        act("P+R", mTime("20'"))
                ),
                sub("4", "Android",
                        act("Książka", mPages("4 str."), mTime("20'")),
                        act("P+R", mTime("20'"))
                ),
                sub("5", "Java – Web Scraping",
                        act("Książka???", mPages("4 str."), mTime("20'")),
                        act("Youtube-scraper", mTime("20'")),
                        act("Job – Finder", mTime("20'")),
                        act("Firefox Bookmarks Manager", mTime("20'")),
                        act("Tikrow Scraper", mBlank()),
                        act("P+R", mTime("20'"))
                ),
                sub("6", "Java Diet Tracker",
                        act("Projekt", mCount("4"), mTime("20'")),
                        act("Android version", mBlank())
                )
        ));

        // 2 - Frontend (Indigo-purple)
        categories.add(cat(2, "2 – Frontend", "#7A73B5",
                sub("1", "HTML, CSS",
                        act("Udemy", mCount("2"), mTime("20'")),
                        act("P+R", mTime("20'"))
                ),
                sub("2", "JavaScript",
                        act("Ksiażka???", mPages("4 str."), mTime("20'")),
                        act("YouTube", mTime("20'")),
                        act("P+R", mTime("20'"))
                )
        ));

        // 3 - Cloud and Infrastructure (Medium Gray)
        categories.add(cat(3, "3 - Cloud and Infrastructure", "#888888",
                sub("1", "Linux",
                        act("CompTIA Linux +", mCount("2"), mTime("20'")),
                        act("Książka - ???", mPages("4 str."), mTime("20'")),
                        act("P+R", mTime("20'"))
                ),
                sub("2", "PowerShell",
                        act("Książka", mPages("4 str."), mTime("20'")),
                        act("P+R", mTime("20'"))
                ),
                sub("3", "Network",
                        act("CompTIA Network+", mCount("2"), mTime("20'")),
                        act("Cisco", mTime("20'")),
                        act("Książka ???", mPages("4 str."), mTime("20'")),
                        act("P+R", mTime("20'"))
                ),
                sub("4", "Cloud",
                        act("CompTIA Cloud +", mCount("2"), mTime("20'")),
                        act("Cloud Providers", mTime("20'")),
                        act("Książka???", mPages("4 str."), mTime("20'")),
                        act("P+R", mTime("20'"))
                ),
                sub("5", "Windows Server",
                        act("Książka", mPages("4 str."), mTime("20'")),
                        act("P+R", mTime("20'"))
                ),
                sub("6", "Windows",
                        act("P+R", mTime("20'"))
                ),
                sub("7", "Containers",
                        act("Docker", mTime("20'")),
                        act("Kubernetes", mTime("20'")),
                        act("P+R", mTime("20'"))
                ),
                sub("8", "SCCM - System Center Configuration Manager\n(MECM - Microsoft Endpoint Configuration Manager)",
                        act("P+R", mTime("20'"))
                )
        ));

        // 4 - GameDev (Dark Gray)
        categories.add(cat(4, "4 - GameDev", "#595959",
                sub("1", "UE5",
                        act("Tanks Wars", mTime("20'")),
                        act("Space Invaders", mTime("20'")),
                        act("Pong", mTime("20'")),
                        act("Sandbox", mTime("20'")),
                        act("Projekty z githuba", mTime("20'")),
                        act("P+R", mTime("20'"))
                )
        ));

        // 5 - Computer Science (Orange, with white rows for Moblie hardware / PC hardware)
        categories.add(cat(5, "5 - Computer Science", "#FF9900",
                sub("1", "Algorytmy",
                        act("Codingame", mTime("20'")),
                        act("Spoj", mTime("20'")),
                        act("Code Wars", mTime("20'")),
                        act("P+R", mTime("20'"))
                ),
                sub("2", "General IT Knowledge",
                        act("CompTIA A+", mCount("2"), mTime("20'")),
                        act("P+R", mTime("20'")),
                        actWhite("Moblie hardware", mBlank()),
                        actWhite("PC hardware", mBlank())
                )
        ));

        // 6 - Soft Skills (Purple)
        categories.add(cat(6, "6 - Soft Skills", "#836CB5",
                sub("1", "Szukanie pracy",
                        act("Szukanie ofert", mTime("20'")),
                        act("Przygotowanie CV", mTime("20'")),
                        act("Portfolio", mTime("20'")),
                        act("Aplikowanie", mTime("20'")),
                        act("P+R", mTime("20'")),
                        act("Inne", mTime("20'"))
                ),
                sub("2", "Japoński",
                        act("Busu", mCount("2"), mTime("20'")),
                        act("Duolingo", mCount("2"), mTime("20'")),
                        act("P+R", mTime("20'"))
                ),
                sub("3", "Angielski",
                        act("P+R", mTime("20'"))
                )
        ));

        // 7 - Versatile Frameworks (Yellow)
        categories.add(cat(7, "7 - Versatile Frameworks", "#FFFF00",
                sub("1", "Python", act("P+R", mTime("20'"))),
                sub("2", ".NET(C#)", act("P+R", mTime("20'")))
        ));

        // 8 - WSB (Blue)
        categories.add(cat(8, "8 - WSB", "#4A86E8",
                sub("1", "WSB",
                        act("Bazy danych i Big Data", mTime("20'")),
                        act("Usługi (...)Chmurze", mTime("20'")),
                        act("Projekt kierunkowy", mTime("20'")),
                        act("Architektura systemów komputerowych", mTime("20'")),
                        act("P+R", mTime("20'"))
                )
        ));

        // 9 - Certs (Orange)
        categories.add(cat(9, "9 - Certs", "#F69322",
                sub("1", "CompTIA A+", act("P+R", mTime("20'"))),
                sub("2", "CompTIA Network +", act("P+R", mTime("20'"))),
                sub("3", "CompTIA Linux +", act("P+R", mTime("20'")))
        ));

        // 10 - Backend (Slate Blue)
        categories.add(cat(10, "10 - Backend", "#5E728E",
                sub("1", "x", act("???", mBlank()))
        ));

        // 11 - Microsoft Office (Yellow)
        categories.add(cat(11, "11 - Microsoft Office", "#FFFF00",
                sub("1", "Microsoft Office",
                        act("Excel", mTime("20'")),
                        act("Word", mTime("20'")),
                        act("PowerPoint", mTime("20'")),
                        act("OneNote", mTime("20'")),
                        act("Outlook", mTime("20'")),
                        act("P + R", mTime("20'"))
                )
        ));

        // 12 - Low-Level Languages (Steel Blue)
        categories.add(cat(12, "12 - Low-Level Languages", "#5A8BB5",
                sub("1", "C", act("???", mBlank())),
                sub("2", "C++", act("???", mBlank()))
        ));

        // 13 - Dev Tools (Dark Gray)
        categories.add(cat(13, "13 - Dev Tools", "#595959",
                sub("1", "Git", act("P+R", mTime("20'"))),
                sub("2", "Jira", act("P+R", mTime("20'"))),
                sub("3", "Postman", act("???", mBlank())),
                sub("4", "IDE",
                        act("Visual Studio Code", mTime("20'")),
                        act("IntelliJ", mTime("20'")),
                        act("Android Studio", mTime("20'")),
                        act("P+R", mTime("20'"))
                )
        ));

        // 14 - AI & Machine Learning (Purple)
        categories.add(cat(14, "14 - AI & Machine Learning", "#765FA6",
                sub("1", "AI Assistants", act("P+R", mTime("20'"))),
                sub("2", "Machine Learning Basics",
                        act("Książka - ???", mPages("4 str."), mTime("20'")),
                        act("P+R", mTime("20'"))
                )
        ));

        // 15 - UWR (White)
        categories.add(cat(15, "15 - UWR", "#FFFFFF",
                sub("x", "", new LearningActivityRow("", null, Collections.singletonList(mBlank())))
        ));

        // 16 - Data and Business Intelligence (Lavender Gray)
        categories.add(cat(16, "16 - Data and Business Intelligence", "#9A8FB8",
                sub("1", "Power BI", act("P+R", mTime("20'"))),
                sub("2", "SQL", act("P+R", mTime("20'")))
        ));

        return new LearningExcelTable(categories, "");
    }
}