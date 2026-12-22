package com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.reading;

import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.learning.LearningActivityRow;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.learning.LearningCategory;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.learning.LearningExcelTable;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.learning.LearningMetric;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.learning.LearningSubcategory;

import java.util.ArrayList;
import java.util.Collections;
import java.util.List;

public class ReadingBooksTemplateProvider {

    private static LearningSubcategory book(String num, String title) {
        return new LearningSubcategory(
                num,
                title,
                Collections.singletonList(new LearningActivityRow(
                        "",
                        null,
                        Collections.singletonList(new LearningMetric(LearningMetric.MetricType.PAGES, "10"))
                ))
        );
    }

    public static LearningExcelTable buildDefaultReadingBooksTable() {
        List<LearningSubcategory> books = new ArrayList<>();
        books.add(book("1", "\"Pułapki myślenia. O myśleniu szybkim i wolnym\""));
        books.add(book("2", "\"Ci sprytni Słowianie\""));
        books.add(book("3", "\"Przypadki Robinsona Kruzoe\""));
        books.add(book("4", "\"Blade Runner. Czy androidy marzą o elektrycznych owcach? \""));
        books.add(book("5", "\" Ludzie bezdomni \""));
        books.add(book("6", "\"Duch w sieci. Moje przygody jako najbardziej poszukiwanego hakera wszech czasów\""));
        books.add(book("7", "\" Złoto, banki, ludzie - krótka historia pieniądza\""));
        books.add(book("8", "\"Umysł nieracjonalny\""));
        books.add(book("9", "\"Milion małych kawałków\""));
        books.add(book("10", "\"Ekstremista\""));

        LearningCategory category = new LearningCategory(1, "Książki", "#4E6E8E", false, books);
        LearningExcelTable table = new LearningExcelTable(Collections.singletonList(category), "");
        table.setReadingMode(true);
        table.setTopBannerText(LearningExcelTable.DEFAULT_READING_TOP_BANNER);
        table.setTopTotalLabel("Łączna ilość stron:");
        table.setTopTotalTarget(LearningExcelTable.DEFAULT_READING_TOTAL_TARGET);
        return table;
    }
}