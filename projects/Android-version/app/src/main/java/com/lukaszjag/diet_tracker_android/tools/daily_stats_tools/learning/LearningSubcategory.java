package com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.learning;

import org.json.JSONArray;
import org.json.JSONException;
import org.json.JSONObject;

import java.util.ArrayList;
import java.util.List;
import java.util.UUID;

public class LearningSubcategory {
    public static final String DEFAULT_OGOLNE_LABEL = "Ogólnie:";

    private String id;
    private String number;
    private String name;
    private String ogolneLabel;
    private String comment;
    private boolean checked;
    private final List<LearningActivityRow> activities = new ArrayList<>();

    public LearningSubcategory(String number, String name, List<LearningActivityRow> activities) {
        this(UUID.randomUUID().toString(), number, name, DEFAULT_OGOLNE_LABEL, "", false, activities);
    }

    public LearningSubcategory(String id, String number, String name, boolean checked, List<LearningActivityRow> activities) {
        this(id, number, name, DEFAULT_OGOLNE_LABEL, "", checked, activities);
    }

    public LearningSubcategory(String id, String number, String name, String ogolneLabel, boolean checked, List<LearningActivityRow> activities) {
        this(id, number, name, ogolneLabel, "", checked, activities);
    }

    public LearningSubcategory(String id, String number, String name, String ogolneLabel, String comment, boolean checked, List<LearningActivityRow> activities) {
        this.id = (id != null && !id.trim().isEmpty()) ? id : UUID.randomUUID().toString();
        this.number = number != null ? number : "";
        this.name = name != null ? name : "";
        this.ogolneLabel = (ogolneLabel != null && !ogolneLabel.trim().isEmpty()) ? ogolneLabel : DEFAULT_OGOLNE_LABEL;
        this.comment = comment != null ? comment : "";
        this.checked = checked;
        if (activities != null) {
            this.activities.addAll(activities);
        }
    }

    public String getId() {
        return id;
    }

    public String getNumber() {
        return number;
    }

    public void setNumber(String number) {
        this.number = number != null ? number : "";
    }

    public String getName() {
        return name;
    }

    public void setName(String name) {
        this.name = name != null ? name : "";
    }

    public String getOgolneLabel() {
        return ogolneLabel;
    }

    public void setOgolneLabel(String ogolneLabel) {
        this.ogolneLabel = (ogolneLabel != null && !ogolneLabel.trim().isEmpty())
                ? ogolneLabel : DEFAULT_OGOLNE_LABEL;
    }

    public String getComment() {
        return comment != null ? comment : "";
    }

    public void setComment(String comment) {
        this.comment = comment != null ? comment : "";
    }

    public boolean hasComment() {
        return comment != null && !comment.trim().isEmpty();
    }

    public boolean isChecked() {
        return checked;
    }

    public void setChecked(boolean checked) {
        this.checked = checked;
    }

    public List<LearningActivityRow> getActivities() {
        return activities;
    }

    public int getTotalMinutes() {
        int sum = 0;
        for (LearningActivityRow row : activities) {
            sum += row.getTotalMinutes();
        }
        return sum;
    }

    public int getTotalPages() {
        int sum = 0;
        for (LearningActivityRow row : activities) {
            sum += row.getTotalPages();
        }
        return sum;
    }

    public boolean hasLoggedData() {
        for (LearningActivityRow row : activities) {
            if (row.hasLoggedData()) return true;
        }
        return false;
    }

    public LearningSubcategory copyBlank() {
        List<LearningActivityRow> copied = new ArrayList<>();
        for (LearningActivityRow row : activities) {
            copied.add(row.copyBlank());
        }
        return new LearningSubcategory(UUID.randomUUID().toString(), number, name, ogolneLabel, "", false, copied);
    }

    public LearningSubcategory copyWithData() {
        List<LearningActivityRow> copied = new ArrayList<>();
        for (LearningActivityRow row : activities) {
            copied.add(row.copyWithData());
        }
        return new LearningSubcategory(UUID.randomUUID().toString(), number, name, ogolneLabel, comment, checked, copied);
    }

    public JSONObject toJsonObject() {
        JSONObject obj = new JSONObject();
        try {
            obj.put("id", id);
            obj.put("number", number);
            obj.put("name", name);
            obj.put("ogolneLabel", ogolneLabel);
            if (comment != null && !comment.isEmpty()) {
                obj.put("comment", comment);
            }
            obj.put("checked", checked);
            JSONArray arr = new JSONArray();
            for (LearningActivityRow row : activities) {
                arr.put(row.toJsonObject());
            }
            obj.put("activities", arr);
        } catch (JSONException ignored) {}
        return obj;
    }

    public static LearningSubcategory fromJsonObject(JSONObject obj) {
        if (obj == null) return null;
        String id = obj.optString("id", UUID.randomUUID().toString());
        String number = obj.optString("number", "");
        String name = obj.optString("name", "");
        String ogLabel = (!obj.has("ogolneLabel") || obj.isNull("ogolneLabel"))
                ? DEFAULT_OGOLNE_LABEL : obj.optString("ogolneLabel", DEFAULT_OGOLNE_LABEL);
        String comment = (!obj.has("comment") || obj.isNull("comment"))
                ? "" : obj.optString("comment", "");
        boolean checked = obj.optBoolean("checked", false);
        List<LearningActivityRow> list = new ArrayList<>();
        JSONArray arr = obj.optJSONArray("activities");
        if (arr != null) {
            for (int i = 0; i < arr.length(); i++) {
                LearningActivityRow row = LearningActivityRow.fromJsonObject(arr.optJSONObject(i));
                if (row != null) list.add(row);
            }
        }
        return new LearningSubcategory(id, number, name, ogLabel, comment, checked, list);
    }
}