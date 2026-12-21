package com.lukaszjag.diet_tracker_android.tools.daily_stats_tools;

import java.text.SimpleDateFormat;
import java.util.ArrayList;
import java.util.Date;
import java.util.List;
import java.util.Locale;

public class DailyStatsTemplateProvider {

    public static final String DATE_PLACEHOLDER = "{DATE_SHORT}";

    public static String formatSqlDateToShort(String sqlDate) {
        if (sqlDate == null || sqlDate.length() < 10) {
            return new SimpleDateFormat("dd.MM.yy", Locale.US).format(new Date());
        }
        try {
            SimpleDateFormat in = new SimpleDateFormat("yyyy-MM-dd", Locale.US);
            SimpleDateFormat out = new SimpleDateFormat("dd.MM.yy", Locale.US);
            Date parsed = in.parse(sqlDate.substring(0, 10));
            return parsed != null ? out.format(parsed) : sqlDate;
        } catch (Exception e) {
            return sqlDate;
        }
    }

    public static List<DailyStatItem> instantiateTemplate(List<DailyStatItem> template, String sqlDate) {
        String shortDate = formatSqlDateToShort(sqlDate);
        List<DailyStatItem> result = new ArrayList<>();
        for (DailyStatItem item : template) {
            String resolvedText = item.getText().replace(DATE_PLACEHOLDER, shortDate);
            resolvedText = resolvedText.replaceFirst(
                    "^(----------\\s+)\\d{2}\\.\\d{2}\\.\\d{2}\\s*$",
                    "$1" + shortDate
            );
            result.add(new DailyStatItem(resolvedText, item.isChecked()));
        }
        return result;
    }

    public static List<DailyStatItem> getDefaultTemplate(DailyStatSection section) {
        switch (section) {
            case GENERAL_STATS:
                return buildGeneralStatsTemplate();
            case LEARNING:
                return buildLearningTemplate();
            case READING_BOOKS:
                return buildReadingBooksTemplate();
            case HOBBY:
                return buildHobbyTemplate();
            case GAMING:
                return buildGamingTemplate();
            default:
                return new ArrayList<>();
        }
    }

    private static DailyStatItem item(String text) {
        return new DailyStatItem(text, false);
    }

    private static List<DailyStatItem> buildGeneralStatsTemplate() {
        List<DailyStatItem> list = new ArrayList<>();
        list.add(item("--------------------------------------------------------------------"));
        list.add(item("---------- " + DATE_PLACEHOLDER));
        list.add(item("--------------------------------------------------------------------"));
        list.add(item("Czas nauki:\n-> \nCzas hobby:\n-> \nIlość przeczytanych stron:\n-> \nCzas grania:\n-> "));
        list.add(item("--------------------------------------------------------------------"));
        list.add(item("Nauka - Granie:\n-> \n-> \n\nRóżnica:\n-> "));
        list.add(item("--------------------------------------------------------------------"));
        list.add(item("Ogólne\n- - -> 0/2"));
        list.add(item("1. Czytanie książek -> /20str"));
        list.add(item("2. Hobby -> /20'"));
        list.add(item("--------------------------------------------------------------------"));
        list.add(item("Nauka\n- - -> 0/39"));

        list.add(item("1 -------------------------------------------------------------------- Java ecosystem"));
        list.add(item("1. Java:\n-> /4 str.\n-> /20'"));
        list.add(item("2. Spring\n-> /4str.\n-> /20'\n-> /2"));
        list.add(item("3. JUnit:\n-> /4 str.\n-> /20'"));
        list.add(item("4. Android:\n-> /4 str\n-> /20'"));
        list.add(item("5. Java – Web Scraping\n-> /4str.\n-> /20'"));
        list.add(item("6. Java - Diet Tracker \nWprowadzić dni:\n-> /4 dni\n-> /20'"));

        list.add(item("2 -------------------------------------------------------------------- Frontend"));
        list.add(item("1. HTML, CSS:.\n-> /20'\n-> /2"));
        list.add(item("2. JavaScript:\n-> /20'"));

        list.add(item("3 -------------------------------------------------------------------- Cloud and Infrastructure"));
        list.add(item("1. Linux:\n-> /2\n-> /4str.\n-> /20'"));
        list.add(item("2. PowerShell:\n-> /4str.\n-> /20'"));
        list.add(item("3. Network:\n-> /2\n-> /4 str.\n-> /20'"));
        list.add(item("4. Cloud:\n-> /2\n-> /4 str.\n-> /20'"));
        list.add(item("5. Windows Server:\n-> /4str.\n-> /20'"));
        list.add(item("6. Windows:\n-> /20'"));
        list.add(item("7. Containers:\n-> /20'"));
        list.add(item("8. SCCM - System Center Configuration Manager \n(MECM - Microsoft Endpoint Configuration Manager):\n-> /20'"));

        list.add(item("4 -------------------------------------------------------------------- Gamedev"));
        list.add(item("1. UE5 - własne projekty:\n-> /20'"));

        list.add(item("5 -------------------------------------------------------------------- Computer Science"));
        list.add(item("1. Algorytmy:\n-> /20'"));
        list.add(item("2. General IT Knowledge:\n-> /2\n-> /20'"));

        list.add(item("6 -------------------------------------------------------------------- Soft Skills"));
        list.add(item("1. Szukanie pracy \n-> /20'"));
        list.add(item("2. Japoński:\nBusuu\nlub\nDuolingo\n-> /3\nlub\n-> /15"));
        list.add(item("3. Angielski:\n-> /20'"));

        list.add(item("7 -------------------------------------------------------------------- Versatile Frameworks"));
        list.add(item("1. Python:\n-> /20'"));
        list.add(item("2. .NET(C#):\n-> /20'"));

        list.add(item("8 -------------------------------------------------------------------- WSB"));
        list.add(item("1. WSB \n-> /20'"));

        list.add(item("9 -------------------------------------------------------------------- Certs"));
        list.add(item("1. CompTIA A+:\n-> /20'"));
        list.add(item("2. CompTIA Network +:\n-> /20'"));
        list.add(item("3. CompTIA Linux +:\n-> /20'"));

        list.add(item("10 -------------------------------------------------------------------- Backend"));
        list.add(item("x"));

        list.add(item("11 -------------------------------------------------------------------- Microsoft Office"));
        list.add(item("1. Microsoft Office:\n-> /20'"));

        list.add(item("12 --------------------------------------------------------------------  Low-Level Languages"));
        list.add(item("1. C:\n-> /20'"));
        list.add(item("2. C++:\n-> /20'"));

        list.add(item("13 -------------------------------------------------------------------- Dev Tools"));
        list.add(item("1. Git:\n-> /20'"));
        list.add(item("2. Jira:\n-> /20'"));
        list.add(item("3. Postman:\n-> /20'"));

        list.add(item("14 -------------------------------------------------------------------- AI & Machine Learning"));
        list.add(item("1. AI Assistants:\n-> /20'"));
        list.add(item("2. Machine Learning Basics:\n-> /4str.\n-> /20'"));

        list.add(item("16 -------------------------------------------------------------------- Data and Business Intelligence"));
        list.add(item("1. Power BI:\n-> /20'"));
        list.add(item("2. SQL:\n-> /20'"));

        return list;
    }

    private static List<DailyStatItem> buildLearningTemplate() {
        List<DailyStatItem> list = new ArrayList<>();
        list.add(item("------------------------ Nauka - Główne ----------------------------"));
        list.add(item("---------- " + DATE_PLACEHOLDER));
        list.add(item("Łączny czas:\n-> /3\""));

        list.add(item("- -> 1 ------------------------------------------------------------------------------ Java ecosystem"));
        list.add(item("1. Java:\nKsiążka - ???:\n-> /4 str.\n-> /20'\n\nP+R:\n-> /20'\n\nOgólnie:\n-> /4 str.\n-> /20'"));
        list.add(item("2. Spring:\nKsiążka - \"Spring Start Here - Laurentiu Splica\" :\n-> /4 str.\n-> /20'\n\nUdemy :\n-> /2\n-> /x'\n\nP+R:\n-> /20'\n\nOgólnie:\n-> /4 str\n-> /20'\n-> /2"));
        list.add(item("3. JUnit:\nKsiążka -Spring Start Here:\n-> /4 str.\n-> /20'\n\nUdemy:\n-> /2\n-> /20'\n\nP+R:\n-> /20'\n\nOgólnie:\n-> /4str.\n-> /20'"));
        list.add(item("4. Android:\nKsiążka - Android Programming for Beginners 3rd Edition:\n-> /4 str.\n-> /20'\n\nP+R:\n-> /20'\n\n-> Ogólnie:\n--> /4str.\n--> /20'"));
        list.add(item("5. Java – Web Scraping:\nKsiążka ???:\n-> /8 str.\n-> /20'\n\nYoutube-scraper:\n-> /20'\n\nJob-finder:\n-> /20'\n\nFirefox Bookmarks Manager:\n-> /20'\n\nP+R:\n-> /20'\n\n-> Ogólnie:\n--> /8str.\n--> /20'"));
        list.add(item("6. Java Diet Tracker:\nWypełnione dni:\n-> /4 dni\nCzas:\n-> /20'\n\nAndroid version:\n-> /20'\n\nOgólnie:\n-> /4 dni\n-> /20'"));

        list.add(item("- -> 2 ------------------------------------------------------------------------------ Frontend"));
        list.add(item("1. HTML, CSS ->\nUdemy:\n-> /2\n-> /20'\n\nP+R:\n-> /20'\n\nOgólnie:\n-> /2\n-> /20'"));
        list.add(item("2. JavaScript:\nKsiążka - ???:\n-> /4 str.\n-> /20'\n\nP+R:\n-> /20'\n\n-> Ogólnie:\n--> /4str.\n--> /20'"));

        list.add(item("- -> 3 ------------------------------------------------------------------------------ Cloud and Infrastructure"));
        list.add(item("1. Linux:\nCompTIA Linux+ - Udemy:\n-> /2\n-> /x'\n\nKsiążka - ???:\n-> /4 str.\n-> /20'\n\nP+R:\n-> /20'\n\nOgólnie:\n-> /2\n-> /4 str.\n-> /20'"));
        list.add(item("2. PowerShell\nKsiążka - \"PowerShell Scripting in a Month\":\n-> /4 str\n-> /20'\n\nP+R:\n-> /20'\n\nOgólnie:\n-> /4str.\n-> /20'"));
        list.add(item("3. Network:\nCompTIA Network+:\n-> /2\n-> /20'\n\nKsiążka - ???:\n-> /4 str.\n-> /20'\n\nP+R:\n-> /20'\n\n-> Ogólnie:\n--> /2\n--> /4 str.\n--> /20'"));
        list.add(item("4. Cloud:\nCompTIA Cloud +:\n-> /2\n-> /x'\n\nCloud Providers:\n-> /20'\n\nKsiążka -???:\n-> /4 str.\n-> /20'\n\nP+R:\n-> /20'\n\nOgólnie:\n-> /2\n-> /4 str\n-> /20'"));
        list.add(item("5. Windows Server:\nKsiążka:\n-> /4str.\n-> /20'\n\nP+R:\n-> /20'\n\nOgólnie:\n- -> /4str.\n- -> /20'"));
        list.add(item("6. Windows:\nP+R:\n-> /20'\n\nOgólnie:\n- -> /20'"));
        list.add(item("7. Containers:\nDocker:\n-> /20'\n\nKubernetes:\n-> /20'\n\nP+R:\n-> /20'\n\nOgólnie:\n-> /20'"));
        list.add(item("8. SCCM - System Center Configuration Manager \n(MECM - Microsoft Endpoint Configuration Manager):\nP+R:\n-> /20'"));

        list.add(item("- -> 4 ------------------------------------------------------------------------------ Gamedev"));
        list.add(item("1.UE5:\nTanks wars\n-> /x'\n\nSpace Invaders\n-> /x'\n\nPong:\n-> /x'\n\nSandbox:\n-> /x'\n\nProjekty z githuba:\n-> /x'\n\nP+R:\n-> /20'\n\nŁączny czas:\n-> /20'"));

        list.add(item("- -> 5 ------------------------------------------------------------------------------ Computer Science"));
        list.add(item("1. Algorytmy:\n-> Codin game:\n--> /20'\n\n-> Spoj:\n--> /20'\n\n-> Codewars\n--> /20'\n\n-> P+R:\n-> /20'\n\n-> Ogólnie:\n--> /20'"));
        list.add(item("2. General IT Knowledge:\nCompTIA A+ - Udemy:\n-> /2\n-> /20'\n\nP+R:\n-> /20'\n\nOgólnie:\n- -> /2 \n- -> /20'"));

        list.add(item("- -> 6 ------------------------------------------------------------------------------ Soft Skills"));
        list.add(item("1. Szukanie pracy:\nSzukanie ofert:\n-> /20'\n\nPrzygotowanie CV:\n-> /20'\n\nPortfolio:\n-> /20'\n\nAplikowanie:\n-> /20'\n\nP+R:\n-> /20'\n\nInne:\n-> /x'\n\nŁączny czas:\n - -> /20'"));
        list.add(item("2. Japoński:\nBusuu:\n-> /2\n-> /x' \n\nDuolingo:\n-> /2\n-> /20'\n\nP+R:\n-> /20'\n\nOgólnie:\n-> /2\n-> /20'"));
        list.add(item("3. Angielski:\nP+R:\n-> /20'\n\nOgólnie:\n-> /20'"));

        list.add(item("- -> 7 ------------------------------------------------------------------------------ Versatile Frameworks"));
        list.add(item("1. Python:\nP+R:\n-> /20'\n\nOgólnie:\n-> /20'"));
        list.add(item("2. .NET(C#):\nP+R:\n-> /20'\n\nOgólnie:\n-> /20'"));

        list.add(item("- -> 8 ------------------------------------------------------------------------------ WSB"));
        list.add(item("1. WSB:\nBazy danych i Big Data:\n-> /20'\n\nUsługi (...)Chmurze:\n-> /20'\n\nProjekt kierunkowy:\n-> /20'\n\nArchitektura systemów komputerowych:\n-> /20'\n\n-> P+R:\n-> /20'\n\nOgólnie:\n-> /20'"));

        list.add(item("- -> 9 ------------------------------------------------------------------------------ Certs"));
        list.add(item("1. CompTIa A+:\nP+R:\n-> /20'\n\nOgólnie:\n- -> /20'"));
        list.add(item("2. CompTIA Network +:\nP+R:\n-> /20'\n\nOgólnie:\n- -> /20'"));
        list.add(item("3. CompTIA Linux +:\nP+R:\n-> /20'\n\nOgólnie:\n- -> /20'"));

        list.add(item("- -> 10 ------------------------------------------------------------------------------ Backend"));
        list.add(item("x"));

        list.add(item("- -> 11 ------------------------------------------------------------------------------ Microsoft Office"));
        list.add(item("1. Excel:\n-> /20'\n\nWord:\n-> /20'\n\nPowerPoint:\n-> /20'\n\nOneNote:\n-> /20'\n\nOutlook:\n-> /20'\n\nP+R:\n-> /20'\n\nOgólnie:\n- -> /20'"));

        list.add(item("- -> 12 ------------------------------------------------------------------------------ Low-Level Languages"));
        list.add(item("1. C:\nP+R:\n-> /20'\n\nOgólnie:\n- -> /20'"));
        list.add(item("2. C++:\nP+R:\n-> /20'\n\nOgólnie:\n- -> /20'"));

        list.add(item("- -> 13 ------------------------------------------------------------------------------ Dev Tools"));
        list.add(item("1. Git:\nP+R:\n-> /20'"));
        list.add(item("2. Jira:\nP+R:\n-> /20'"));
        list.add(item("3. Postman?"));

        list.add(item("- -> 14 ------------------------------------------------------------------------------ AI & Machine Learning"));
        list.add(item("1. AI Assistants:\nP+R:\n-> /20'\n\nOgólnie:\n- -> /20'"));
        list.add(item("2. Machine Learning Basics:\nKsiążka - ???:\n-> /4 str.\n-> /20'\n\nP+R:\n-> /20'\n\nOgólnie:\n-> /4 str.\n-> /20'"));

        list.add(item("- -> 16 ------------------------------------------------------------------------------ Data and Business Intelligence"));
        list.add(item("1. Power BI:\nP+R:\n-> /20'\n\nOgólnie:\n- -> /20'"));
        list.add(item("2. SQL:\nP+R:\n-> /20'\n\nOgólnie:\n- -> /20'"));

        return list;
    }

    private static List<DailyStatItem> buildReadingBooksTemplate() {
        List<DailyStatItem> list = new ArrayList<>();
        list.add(item("------------------------------------------------------------------------------"));
        list.add(item("----------------- Czytanie książek -----------------------"));
        list.add(item("---------- " + DATE_PLACEHOLDER));
        list.add(item("Łączna ilość stron:\n-> /20"));
        list.add(item("------------------------------------------------------------------------------"));
        list.add(item("1. \"Pułapki myślenia. O myśleniu szybkim i wolnym\"\n-> /10"));
        list.add(item("2. \"Ci sprytni Słowianie\"\n-> /10"));
        list.add(item("3. \"Przypadki Robinsona Kruzoe\"\n-> /10"));
        list.add(item("4. \"Blade Runner. Czy androidy marzą o elektrycznych owcach? \"\n-> /10"));
        list.add(item("5. \" Ludzie bezdomni \"\n-> /10"));
        list.add(item("6. \"Duch w sieci. Moje przygody jako najbardziej poszukiwanego hakera wszech czasów\"\n-> /10"));
        list.add(item("7. \" Złoto, banki, ludzie - krótka historia pieniądza\"\n-> /10"));
        list.add(item("8. \"Umysł nieracjonalny\"\n-> /10"));
        list.add(item("9. \"Milion małych kawałków\"\n-> /10"));
        list.add(item("10. \"Ekstremista\"\n-> /10"));
        list.add(item("-----------------------------------------------------------------------------------"));
        return list;
    }

    private static List<DailyStatItem> buildHobbyTemplate() {
        List<DailyStatItem> list = new ArrayList<>();
        list.add(item("------------------------------------------------------------------------------"));
        list.add(item("------------------------- Hobby ------------------------------"));
        list.add(item("---------- " + DATE_PLACEHOLDER));
        list.add(item("Łączny czas:\n-> /20'"));
        list.add(item("------------------------------------------------------------------------------"));
        list.add(item("1. Hobby 1:\n-> /20'"));
        list.add(item("2. Hobby 2:\n-> /20'"));
        list.add(item("------------------------------------------------------------------------------"));
        return list;
    }

    private static List<DailyStatItem> buildGamingTemplate() {
        List<DailyStatItem> list = new ArrayList<>();
        list.add(item("------------------------------------------------------------------------------"));
        list.add(item("------------------------- Granie -----------------------------"));
        list.add(item("---------- " + DATE_PLACEHOLDER));
        list.add(item("Łączny czas:\n-> "));
        list.add(item("------------------------------------------------------------------------------"));
        list.add(item("1. Gra 1:\n-> "));
        list.add(item("2. Gra 2:\n-> "));
        list.add(item("------------------------------------------------------------------------------"));
        return list;
    }
}