package com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.gaming;

import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.learning.LearningCategory;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.learning.LearningExcelTable;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.learning.LearningSubcategory;

import java.util.ArrayList;
import java.util.Collections;
import java.util.List;

public class GamingTemplateProvider {

    public static LearningExcelTable buildDefaultGamingTable() {
        List<LearningSubcategory> games = new ArrayList<>();
        LearningCategory category = new LearningCategory(1, "Gry", "#595959", false, games);

        LearningExcelTable table = new LearningExcelTable(Collections.singletonList(category), "");
        table.setGamingMode(true);
        table.setTopBannerText(LearningExcelTable.DEFAULT_GAMING_TOP_BANNER);
        table.setTopTotalTarget(LearningExcelTable.DEFAULT_GAMING_TOTAL_TARGET);
        return table;
    }
}