package com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.learning;

import org.json.JSONArray;
import org.json.JSONException;
import org.json.JSONObject;

import java.util.ArrayList;
import java.util.List;
import java.util.UUID;

public class LearningActivityRow {
    private String id;
    private String name;
    private String overrideBgHex;
    private final List<LearningMetric> metrics = new ArrayList<>();

    public LearningActivityRow(String name, String overrideBgHex, List<LearningMetric> metrics) {
        this(UUID.randomUUID().toString(), name, overrideBgHex, metrics);
    }

    public LearningActivityRow(String id, String name, String overrideBgHex, List<LearningMetric> metrics) {
        this.id = (id != null && !id.trim().isEmpty()) ? id : UUID.randomUUID().toString();
        this.name = name != null ? name : "";
        this.overrideBgHex = (overrideBgHex != null && !overrideBgHex.trim().isEmpty()) ? overrideBgHex : null;
        if (metrics != null) {
            this.metrics.addAll(metrics);
        }
        if (this.metrics.isEmpty()) {
            this.metrics.add(new LearningMetric(LearningMetric.MetricType.TIME, ""));
        }
    }

    public String getId() {
        return id;
    }

    public String getName() {
        return name;
    }

    public void setName(String name) {
        this.name = name != null ? name : "";
    }

    public String getOverrideBgHex() {
        return overrideBgHex;
    }

    public void setOverrideBgHex(String overrideBgHex) {
        this.overrideBgHex = overrideBgHex;
    }

    public List<LearningMetric> getMetrics() {
        return metrics;
    }

    public int getTotalMinutes() {
        int sum = 0;
        for (LearningMetric m : metrics) {
            sum += m.getLoggedMinutes();
        }
        return sum;
    }

    public int getTotalPages() {
        int sum = 0;
        for (LearningMetric m : metrics) {
            sum += m.getLoggedPages();
        }
        return sum;
    }

    public boolean hasLoggedData() {
        for (LearningMetric m : metrics) {
            if (m.hasLoggedData()) return true;
        }
        return false;
    }

    public LearningActivityRow copyBlank() {
        List<LearningMetric> copied = new ArrayList<>();
        for (LearningMetric m : metrics) {
            copied.add(m.copyBlank());
        }
        return new LearningActivityRow(name, overrideBgHex, copied);
    }

    public LearningActivityRow copyWithData() {
        List<LearningMetric> copied = new ArrayList<>();
        for (LearningMetric m : metrics) {
            copied.add(m.copyWithData());
        }
        return new LearningActivityRow(UUID.randomUUID().toString(), name, overrideBgHex, copied);
    }

    public JSONObject toJsonObject() {
        JSONObject obj = new JSONObject();
        try {
            obj.put("id", id);
            obj.put("name", name);
            if (overrideBgHex != null) {
                obj.put("overrideBgHex", overrideBgHex);
            }
            JSONArray arr = new JSONArray();
            for (LearningMetric m : metrics) {
                arr.put(m.toJsonObject());
            }
            obj.put("metrics", arr);
        } catch (JSONException ignored) {}
        return obj;
    }

    public static LearningActivityRow fromJsonObject(JSONObject obj) {
        if (obj == null) return null;
        String id = obj.optString("id", UUID.randomUUID().toString());
        String name = obj.optString("name", "");
        String bg = obj.has("overrideBgHex") ? obj.optString("overrideBgHex", null) : null;
        List<LearningMetric> list = new ArrayList<>();
        JSONArray arr = obj.optJSONArray("metrics");
        if (arr != null) {
            for (int i = 0; i < arr.length(); i++) {
                LearningMetric m = LearningMetric.fromJsonObject(arr.optJSONObject(i));
                if (m != null) list.add(m);
            }
        }
        return new LearningActivityRow(id, name, bg, list);
    }
}