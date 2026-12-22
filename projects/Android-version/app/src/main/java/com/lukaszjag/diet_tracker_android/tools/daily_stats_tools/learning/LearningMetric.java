package com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.learning;

import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.StatsDurationParser;

import org.json.JSONArray;
import org.json.JSONException;
import org.json.JSONObject;

import java.util.ArrayList;
import java.util.List;
import java.util.UUID;

public class LearningMetric {

    public enum MetricType {
        TIME,
        PAGES,
        COUNT
    }

    private String id;
    private MetricType type;
    private String target;
    private final List<Integer> entries = new ArrayList<>();
    private String customText;

    public LearningMetric(MetricType type, String target) {
        this(UUID.randomUUID().toString(), type, target, null, null);
    }

    public LearningMetric(String id, MetricType type, String target, List<Integer> entries, String customText) {
        this.id = (id != null && !id.trim().isEmpty()) ? id : UUID.randomUUID().toString();
        this.type = type != null ? type : MetricType.TIME;
        this.target = target != null ? target : "";
        if (entries != null) {
            this.entries.addAll(entries);
        }
        this.customText = (customText != null && !customText.trim().isEmpty()) ? customText : null;
    }

    public String getId() {
        return id;
    }

    public MetricType getType() {
        return type;
    }

    public void setType(MetricType type) {
        if (type != null) this.type = type;
    }

    public String getTarget() {
        return target;
    }

    public void setTarget(String target) {
        this.target = target != null ? target.trim() : "";
    }

    public List<Integer> getEntries() {
        return entries;
    }

    public String getCustomText() {
        return customText;
    }

    public void setCustomText(String customText) {
        this.customText = (customText != null && !customText.trim().isEmpty()) ? customText : null;
    }

    public void addEntry(int value) {
        if (value <= 0) return;
        this.customText = null;
        this.entries.add(value);
    }

    public boolean undoLastEntry() {
        if (!entries.isEmpty()) {
            entries.remove(entries.size() - 1);
            customText = null;
            return true;
        }
        if (customText != null) {
            customText = null;
            return true;
        }
        return false;
    }

    public void clearLogged() {
        entries.clear();
        customText = null;
    }

    public int getLoggedSum() {
        int sum = 0;
        for (int v : entries) {
            sum += v;
        }
        return sum;
    }

    public int getLoggedMinutes() {
        if (type == MetricType.TIME) {
            if (!entries.isEmpty()) {
                return getLoggedSum();
            }
            if (customText != null) {
                return StatsDurationParser.parseDurationMinutes(customText);
            }
        }
        return 0;
    }

    public int getLoggedPages() {
        if (type == MetricType.PAGES) {
            if (!entries.isEmpty()) {
                return getLoggedSum();
            }
            if (customText != null) {
                return StatsDurationParser.parsePagesNumerator(customText);
            }
        }
        return 0;
    }

    public boolean hasLoggedData() {
        return !entries.isEmpty() || (customText != null && !customText.trim().isEmpty());
    }

    public int parseGoalValue() {
        if (target == null || target.trim().isEmpty()) return 0;
        if (type == MetricType.TIME) {
            return StatsDurationParser.parseDurationMinutes(target);
        }
        return StatsDurationParser.parsePagesNumerator(target);
    }

    public boolean isTargetMet() {
        int goal = parseGoalValue();
        if (goal <= 0) return false;
        if (type == MetricType.TIME) {
            return getLoggedMinutes() >= goal;
        }
        return getLoggedSum() >= goal;
    }

    public String formatTerm(int value) {
        if (type == MetricType.TIME) {
            return StatsDurationParser.formatMinutes(value);
        }
        return String.valueOf(value);
    }

    public String getLoggedExpression() {
        if (entries.isEmpty()) {
            return "";
        }
        if (entries.size() == 1) {
            return formatTerm(entries.get(0));
        }
        if (type == MetricType.PAGES) {
            int sum = entries.get(0);
            StringBuilder sb = new StringBuilder(formatTerm(sum));
            for (int i = 1; i < entries.size(); i++) {
                int val = entries.get(i);
                sum += val;
                sb.append(" + ").append(formatTerm(val)).append(" = ").append(formatTerm(sum));
            }
            return sb.toString();
        }
        StringBuilder sb = new StringBuilder();
        int sum = 0;
        for (int i = 0; i < entries.size(); i++) {
            int val = entries.get(i);
            sum += val;
            if (i > 0) sb.append(" + ");
            sb.append(formatTerm(val));
        }
        sb.append(" = ").append(formatTerm(sum));
        return sb.toString();
    }

    public String getDisplayText() {
        if (customText != null && !customText.trim().isEmpty()) {
            return customText;
        }
        String expr = getLoggedExpression();
        if (target == null || target.trim().isEmpty()) {
            return expr;
        }
        return expr + "/" + target;
    }

    public LearningMetric copyBlank() {
        return new LearningMetric(type, target);
    }

    public LearningMetric copyWithData() {
        return new LearningMetric(UUID.randomUUID().toString(), type, target, entries, customText);
    }

    public JSONObject toJsonObject() {
        JSONObject obj = new JSONObject();
        try {
            obj.put("id", id);
            obj.put("type", type.name());
            obj.put("target", target);
            JSONArray arr = new JSONArray();
            for (int v : entries) {
                arr.put(v);
            }
            obj.put("entries", arr);
            if (customText != null) {
                obj.put("customText", customText);
            }
        } catch (JSONException ignored) {}
        return obj;
    }

    public static LearningMetric fromJsonObject(JSONObject obj) {
        if (obj == null) return null;
        String id = obj.optString("id", UUID.randomUUID().toString());
        MetricType type = MetricType.TIME;
        try {
            type = MetricType.valueOf(obj.optString("type", "TIME"));
        } catch (Exception ignored) {}
        String target = obj.optString("target", "");
        List<Integer> list = new ArrayList<>();
        JSONArray arr = obj.optJSONArray("entries");
        if (arr != null) {
            for (int i = 0; i < arr.length(); i++) {
                list.add(arr.optInt(i, 0));
            }
        }
        String custom = (!obj.has("customText") || obj.isNull("customText"))
                ? null : obj.optString("customText", null);
        return new LearningMetric(id, type, target, list, custom);
    }
}