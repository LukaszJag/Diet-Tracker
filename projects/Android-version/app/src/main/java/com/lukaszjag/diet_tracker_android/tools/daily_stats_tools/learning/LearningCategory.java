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
    private String darkDisplayOverride;
    private boolean collapsed;
    private final List<LearningSubcategory> subcategories = new ArrayList<>();

    public LearningCategory(int number, String name, String bgColorHex, boolean collapsed, List<LearningSubcategory> subcategories) {
        this(number, name, bgColorHex, null, collapsed, subcategories);
    }

    public LearningCategory(int number, String name, String bgColorHex, String darkDisplayOverride, boolean collapsed, List<LearningSubcategory> subcategories) {
        this.number = number;
        this.name = name != null ? name : "";
        this.bgColorHex = bgColorHex != null ? bgColorHex : "#808080";
        this.darkDisplayOverride = (darkDisplayOverride != null && !darkDisplayOverride.trim().isEmpty()) ? darkDisplayOverride : null;
        this.collapsed = collapsed;
        if (subcategories != null) {
            this.subcategories.addAll(subcategories);
        }
    }

    public int getNumber() {
        return number;
    }

    public void setNumber(int number) {
        this.number = number;
    }

    public String getName() {
        return name;
    }

    public void setName(String name) {
        this.name = name != null ? name : "";
    }

    public String getBgColorHex() {
        return bgColorHex;
    }

    public void setBgColorHex(String bgColorHex) {
        if (bgColorHex != null && !bgColorHex.trim().isEmpty()) {
            this.bgColorHex = bgColorHex.trim();
        }
    }

    public String getDarkDisplayOverride() {
        return darkDisplayOverride;
    }

    public void setDarkDisplayOverride(String darkDisplayOverride) {
        this.darkDisplayOverride = (darkDisplayOverride != null && !darkDisplayOverride.trim().isEmpty())
                ? darkDisplayOverride : null;
    }

    public String getAutoDarkDisplayText() {
        String cleanName = name.replaceFirst("^\\d+\\s*[-\\u2013]\\s*", "");
        return number + " - " + cleanName;
    }

    public String getDarkDisplayText() {
        if (darkDisplayOverride != null && !darkDisplayOverride.trim().isEmpty()) {
            return darkDisplayOverride;
        }
        return getAutoDarkDisplayText();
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
        return new LearningCategory(number, name, bgColorHex, darkDisplayOverride, false, copied);
    }

    public LearningCategory copyWithData() {
        List<LearningSubcategory> copied = new ArrayList<>();
        for (LearningSubcategory sub : subcategories) {
            copied.add(sub.copyWithData());
        }
        return new LearningCategory(number, name, bgColorHex, darkDisplayOverride, collapsed, copied);
    }

    public JSONObject toJsonObject() {
        JSONObject obj = new JSONObject();
        try {
            obj.put("number", number);
            obj.put("name", name);
            obj.put("bgColorHex", bgColorHex);
            if (darkDisplayOverride != null) {
                obj.put("darkDisplayOverride", darkDisplayOverride);
            }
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
        String darkOverride = (!obj.has("darkDisplayOverride") || obj.isNull("darkDisplayOverride"))
                ? null : obj.optString("darkDisplayOverride", "");
        if (darkOverride != null && darkOverride.matches(".*-{4,}.*")) {
            darkOverride = darkOverride.replaceAll("-{4,}", "").replaceFirst("^-\\s*->\\s*\\d+\\s*", num + " - ").trim();
            if (darkOverride.isEmpty()) darkOverride = null;
        }
        boolean collapsed = obj.optBoolean("collapsed", false);
        List<LearningSubcategory> list = new ArrayList<>();
        JSONArray arr = obj.optJSONArray("subcategories");
        if (arr != null) {
            for (int i = 0; i < arr.length(); i++) {
                LearningSubcategory sub = LearningSubcategory.fromJsonObject(arr.optJSONObject(i));
                if (sub != null) list.add(sub);
            }
        }
        return new LearningCategory(num, name, bg, darkOverride, collapsed, list);
    }
}