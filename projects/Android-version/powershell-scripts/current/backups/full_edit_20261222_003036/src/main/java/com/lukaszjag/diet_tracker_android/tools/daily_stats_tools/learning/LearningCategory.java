package com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.learning;

import org.json.JSONArray;
import org.json.JSONException;
import org.json.JSONObject;

import java.util.ArrayList;
import java.util.List;

public class LearningCategory {
    private int number;
    private String name;
    private String bgColorHex;
    private boolean collapsed;
    private final List<LearningSubcategory> subcategories = new ArrayList<>();

    public LearningCategory(int number, String name, String bgColorHex, boolean collapsed, List<LearningSubcategory> subcategories) {
        this.number = number;
        this.name = name != null ? name : "";
        this.bgColorHex = bgColorHex != null ? bgColorHex : "#808080";
        this.collapsed = collapsed;
        if (subcategories != null) {
            this.subcategories.addAll(subcategories);
        }
    }

    public int getNumber() {
        return number;
    }

    public String getName() {
        return name;
    }

    public String getBgColorHex() {
        return bgColorHex;
    }

    public boolean isCollapsed() {
        return collapsed;
    }

    public void setCollapsed(boolean collapsed) {
        this.collapsed = collapsed;
    }

    public List<LearningSubcategory> getSubcategories() {
        return subcategories;
    }

    public int getTotalMinutes() {
        int sum = 0;
        for (LearningSubcategory sub : subcategories) {
            sum += sub.getTotalMinutes();
        }
        return sum;
    }

    public int getTotalPages() {
        int sum = 0;
        for (LearningSubcategory sub : subcategories) {
            sum += sub.getTotalPages();
        }
        return sum;
    }

    public LearningCategory copyBlank() {
        List<LearningSubcategory> copied = new ArrayList<>();
        for (LearningSubcategory sub : subcategories) {
            copied.add(sub.copyBlank());
        }
        return new LearningCategory(number, name, bgColorHex, false, copied);
    }

    public LearningCategory copyWithData() {
        List<LearningSubcategory> copied = new ArrayList<>();
        for (LearningSubcategory sub : subcategories) {
            copied.add(sub.copyWithData());
        }
        return new LearningCategory(number, name, bgColorHex, collapsed, copied);
    }

    public JSONObject toJsonObject() {
        JSONObject obj = new JSONObject();
        try {
            obj.put("number", number);
            obj.put("name", name);
            obj.put("bgColorHex", bgColorHex);
            obj.put("collapsed", collapsed);
            JSONArray arr = new JSONArray();
            for (LearningSubcategory sub : subcategories) {
                arr.put(sub.toJsonObject());
            }
            obj.put("subcategories", arr);
        } catch (JSONException ignored) {}
        return obj;
    }

    public static LearningCategory fromJsonObject(JSONObject obj) {
        if (obj == null) return null;
        int num = obj.optInt("number", 0);
        String name = obj.optString("name", "");
        String bg = obj.optString("bgColorHex", "#808080");
        boolean collapsed = obj.optBoolean("collapsed", false);
        List<LearningSubcategory> list = new ArrayList<>();
        JSONArray arr = obj.optJSONArray("subcategories");
        if (arr != null) {
            for (int i = 0; i < arr.length(); i++) {
                LearningSubcategory sub = LearningSubcategory.fromJsonObject(arr.optJSONObject(i));
                if (sub != null) list.add(sub);
            }
        }
        return new LearningCategory(num, name, bg, collapsed, list);
    }
}