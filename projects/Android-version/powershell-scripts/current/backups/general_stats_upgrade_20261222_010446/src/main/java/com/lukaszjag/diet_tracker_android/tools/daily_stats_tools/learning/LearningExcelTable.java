package com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.learning;

import org.json.JSONArray;
import org.json.JSONException;
import org.json.JSONObject;

import java.util.ArrayList;
import java.util.List;

public class LearningExcelTable {
    public static final String DEFAULT_TOP_BANNER = "Nauka - Główne";
    public static final String DEFAULT_TOP_TOTAL_LABEL = "Łączny czas:";
    public static final String DEFAULT_TOP_TOTAL_TARGET = "3\"";
    public static final String DEFAULT_SUMA_LABEL = "Suma";
    public static final String DEFAULT_KOMENTARZ_LABEL = "Komentarz";

    private final List<LearningCategory> categories = new ArrayList<>();
    private String comment = "";

    private String topBannerText = DEFAULT_TOP_BANNER;
    private String topDateOverride = "";
    private String topTotalLabel = DEFAULT_TOP_TOTAL_LABEL;
    private String topTotalTarget = DEFAULT_TOP_TOTAL_TARGET;
    private String sumaLabel = DEFAULT_SUMA_LABEL;
    private String komentarzLabel = DEFAULT_KOMENTARZ_LABEL;

    public LearningExcelTable() {}

    public LearningExcelTable(List<LearningCategory> categories, String comment) {
        if (categories != null) {
            this.categories.addAll(categories);
        }
        this.comment = comment != null ? comment : "";
    }

    public List<LearningCategory> getCategories() {
        return categories;
    }

    public String getComment() {
        return comment;
    }

    public void setComment(String comment) {
        this.comment = comment != null ? comment : "";
    }

    public String getTopBannerText() {
        return (topBannerText != null && !topBannerText.trim().isEmpty()) ? topBannerText : DEFAULT_TOP_BANNER;
    }

    public void setTopBannerText(String topBannerText) {
        this.topBannerText = (topBannerText != null && !topBannerText.trim().isEmpty()) ? topBannerText : DEFAULT_TOP_BANNER;
    }

    public String getTopDateOverride() {
        return topDateOverride != null ? topDateOverride : "";
    }

    public void setTopDateOverride(String topDateOverride) {
        this.topDateOverride = topDateOverride != null ? topDateOverride.trim() : "";
    }

    public String getTopTotalLabel() {
        return (topTotalLabel != null && !topTotalLabel.trim().isEmpty()) ? topTotalLabel : DEFAULT_TOP_TOTAL_LABEL;
    }

    public void setTopTotalLabel(String topTotalLabel) {
        this.topTotalLabel = (topTotalLabel != null && !topTotalLabel.trim().isEmpty()) ? topTotalLabel : DEFAULT_TOP_TOTAL_LABEL;
    }

    public String getTopTotalTarget() {
        return topTotalTarget != null ? topTotalTarget : DEFAULT_TOP_TOTAL_TARGET;
    }

    public void setTopTotalTarget(String topTotalTarget) {
        this.topTotalTarget = topTotalTarget != null ? topTotalTarget.trim() : "";
    }

    public String getSumaLabel() {
        return (sumaLabel != null && !sumaLabel.trim().isEmpty()) ? sumaLabel : DEFAULT_SUMA_LABEL;
    }

    public void setSumaLabel(String sumaLabel) {
        this.sumaLabel = (sumaLabel != null && !sumaLabel.trim().isEmpty()) ? sumaLabel : DEFAULT_SUMA_LABEL;
    }

    public String getKomentarzLabel() {
        return (komentarzLabel != null && !komentarzLabel.trim().isEmpty()) ? komentarzLabel : DEFAULT_KOMENTARZ_LABEL;
    }

    public void setKomentarzLabel(String komentarzLabel) {
        this.komentarzLabel = (komentarzLabel != null && !komentarzLabel.trim().isEmpty()) ? komentarzLabel : DEFAULT_KOMENTARZ_LABEL;
    }

    public int getTotalMinutes() {
        int sum = 0;
        for (LearningCategory cat : categories) {
            sum += cat.getTotalMinutes();
        }
        return sum;
    }

    public int getTotalPages() {
        int sum = 0;
        for (LearningCategory cat : categories) {
            sum += cat.getTotalPages();
        }
        return sum;
    }

    public int getLoggedMetricCount() {
        int count = 0;
        for (LearningCategory cat : categories) {
            for (LearningSubcategory sub : cat.getSubcategories()) {
                for (LearningActivityRow row : sub.getActivities()) {
                    for (LearningMetric m : row.getMetrics()) {
                        if (m.hasLoggedData()) count++;
                    }
                }
            }
        }
        return count;
    }

    public LearningExcelTable copyBlank() {
        List<LearningCategory> copied = new ArrayList<>();
        for (LearningCategory cat : categories) {
            copied.add(cat.copyBlank());
        }
        LearningExcelTable t = new LearningExcelTable(copied, "");
        t.setTopBannerText(topBannerText);
        t.setTopDateOverride("");
        t.setTopTotalLabel(topTotalLabel);
        t.setTopTotalTarget(topTotalTarget);
        t.setSumaLabel(sumaLabel);
        t.setKomentarzLabel(komentarzLabel);
        return t;
    }

    public LearningExcelTable copyWithData() {
        List<LearningCategory> copied = new ArrayList<>();
        for (LearningCategory cat : categories) {
            copied.add(cat.copyWithData());
        }
        LearningExcelTable t = new LearningExcelTable(copied, comment);
        t.setTopBannerText(topBannerText);
        t.setTopDateOverride(topDateOverride);
        t.setTopTotalLabel(topTotalLabel);
        t.setTopTotalTarget(topTotalTarget);
        t.setSumaLabel(sumaLabel);
        t.setKomentarzLabel(komentarzLabel);
        return t;
    }

    public JSONObject toJsonObject() {
        JSONObject obj = new JSONObject();
        try {
            obj.put("comment", comment);
            obj.put("topBannerText", getTopBannerText());
            obj.put("topDateOverride", getTopDateOverride());
            obj.put("topTotalLabel", getTopTotalLabel());
            obj.put("topTotalTarget", getTopTotalTarget());
            obj.put("sumaLabel", getSumaLabel());
            obj.put("komentarzLabel", getKomentarzLabel());

            JSONArray arr = new JSONArray();
            for (LearningCategory cat : categories) {
                arr.put(cat.toJsonObject());
            }
            obj.put("categories", arr);
        } catch (JSONException ignored) {}
        return obj;
    }

    public static LearningExcelTable fromJsonObject(JSONObject obj) {
        if (obj == null) return null;
        String comment = obj.optString("comment", "");
        List<LearningCategory> list = new ArrayList<>();
        JSONArray arr = obj.optJSONArray("categories");
        if (arr != null) {
            for (int i = 0; i < arr.length(); i++) {
                LearningCategory cat = LearningCategory.fromJsonObject(arr.optJSONObject(i));
                if (cat != null) list.add(cat);
            }
        }
        LearningExcelTable table = new LearningExcelTable(list, comment);
        if (obj.has("topBannerText") && !obj.isNull("topBannerText")) {
            String banner = obj.optString("topBannerText", DEFAULT_TOP_BANNER);
            banner = banner.replaceAll("-{4,}", "").replaceAll("\\s{2,}", " ").trim();
            table.setTopBannerText(banner);
        }
        if (obj.has("topDateOverride") && !obj.isNull("topDateOverride")) {
            String dateOv = obj.optString("topDateOverride", "");
            dateOv = dateOv.replaceAll("-{4,}", "").trim();
            table.setTopDateOverride(dateOv);
        }
        if (obj.has("topTotalLabel") && !obj.isNull("topTotalLabel")) {
            table.setTopTotalLabel(obj.optString("topTotalLabel", DEFAULT_TOP_TOTAL_LABEL));
        }
        if (obj.has("topTotalTarget") && !obj.isNull("topTotalTarget")) {
            table.setTopTotalTarget(obj.optString("topTotalTarget", DEFAULT_TOP_TOTAL_TARGET));
        }
        if (obj.has("sumaLabel") && !obj.isNull("sumaLabel")) {
            table.setSumaLabel(obj.optString("sumaLabel", DEFAULT_SUMA_LABEL));
        }
        if (obj.has("komentarzLabel") && !obj.isNull("komentarzLabel")) {
            table.setKomentarzLabel(obj.optString("komentarzLabel", DEFAULT_KOMENTARZ_LABEL));
        }
        return table;
    }
}