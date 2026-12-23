package com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.hobby;

import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.learning.LearningActivityRow;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.learning.LearningCategory;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.learning.LearningExcelTable;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.learning.LearningMetric;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.learning.LearningSubcategory;

import java.util.ArrayList;
import java.util.Arrays;
import java.util.Collections;
import java.util.List;

public class HobbyTemplateProvider {

    private static LearningActivityRow act(String name) {
        return new LearningActivityRow(
                name,
                null,
                Collections.singletonList(new LearningMetric(LearningMetric.MetricType.TIME, "20'"))
        );
    }

    private static LearningCategory hobbyCat(int num, String name, String bgHex, LearningActivityRow... acts) {
        LearningSubcategory sub = new LearningSubcategory(String.valueOf(num), name, Arrays.asList(acts));
        return new LearningCategory(num, num + " - " + name, bgHex, false, Collections.singletonList(sub));
    }

    public static LearningExcelTable buildDefaultHobbyTable() {
        List<LearningCategory> categories = new ArrayList<>();

        categories.add(hobbyCat(1, "Rysowanie i kolorowanie", "#3465A4",
                act("Książka - \"Szkoła rysowania - (...)\" Natalia Berlik"),
                act("Rysowanie"),
                act("Kolorowanie - Mythomorphia - Kerby Rosanes")
        ));

        categories.add(hobbyCat(2, "Modelowanie 3D - Blender", "#5BB52E",
                act("Tutorial – youtube"),
                act("Własne projekty"),
                act("Research")
        ));

        categories.add(hobbyCat(3, "Muzyka", "#F57900",
                act("Bas"),
                act("Pianino")
        ));

        categories.add(hobbyCat(4, "Szachy", "#5BB52E",
                act("Granie z komputerem"),
                act("Granie z Graczem")
        ));

        categories.add(hobbyCat(5, "Drony", "#B5B5B5",
                act("Symulator"),
                act("Latanie dronem - kominiarska/stadion/dom/bzb/na dworze sam"),
                act("Research/konfiguracja/naprawa itp.")
        ));

        categories.add(hobbyCat(6, "Kostka Rubika", "#F5E400",
                act("Metoda LBL"),
                act("Research")
        ));

        categories.add(hobbyCat(7, "Motoryzacja", "#3465A4",
                act("Youtube"),
                act("Research")
        ));

        LearningExcelTable table = new LearningExcelTable(categories, "");
        table.setHobbyMode(true);
        table.setTopBannerText(LearningExcelTable.DEFAULT_HOBBY_TOP_BANNER);
        table.setTopTotalLabel("Łączny czas:");
        table.setTopTotalTarget(LearningExcelTable.DEFAULT_HOBBY_TOTAL_TARGET);
        return table;
    }
}