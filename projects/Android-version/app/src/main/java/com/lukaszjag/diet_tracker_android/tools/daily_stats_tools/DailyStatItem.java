package com.lukaszjag.diet_tracker_android.tools.daily_stats_tools;

import org.json.JSONException;
import org.json.JSONObject;

import java.util.UUID;

public class DailyStatItem {
    private String id;
    private String text;
    private boolean checked;

    public DailyStatItem(String text, boolean checked) {
        this(UUID.randomUUID().toString(), text, checked);
    }

    public DailyStatItem(String id, String text, boolean checked) {
        this.id = (id != null && !id.trim().isEmpty()) ? id : UUID.randomUUID().toString();
        this.text = text != null ? text : "";
        this.checked = checked;
    }

    public String getId() {
        return id;
    }

    public void setId(String id) {
        this.id = id;
    }

    public String getText() {
        return text;
    }

    public void setText(String text) {
        this.text = text != null ? text : "";
    }

    public boolean isChecked() {
        return checked;
    }

    public void setChecked(boolean checked) {
        this.checked = checked;
    }

    public boolean isPureSeparatorLine() {
        if (text == null) return false;
        String trimmed = text.trim();
        return !trimmed.isEmpty() && trimmed.matches("^[-\\s]{4,}$");
    }

    public boolean isCategoryDividerLine() {
        if (text == null) return false;
        String trimmed = text.trim();
        return trimmed.matches("^(?:-\\s*->\\s*)?\\d+\\s*-{4,}.*")
                || trimmed.matches("^\\d+\\s+[-\\u2013]\\s+.+")
                || trimmed.matches("^-{4,}.*-{4,}$");
    }

    public boolean isSummaryOrHeaderBlock() {
        if (text == null) return false;
        String trimmed = text.trim();
        if (isPureSeparatorLine() || isCategoryDividerLine()) return true;
        if (trimmed.matches("^(?:-{4,}\\s*)?\\d{2}\\.\\d{2}\\.\\d{2}\\s*$")) return true;
        return trimmed.equals("Czytanie książek")
                || trimmed.equals("Hobby")
                || trimmed.equals("Granie")
                || trimmed.equals("Nauka - Główne")
                || trimmed.startsWith("Ogólne\n")
                || trimmed.equals("Ogólne")
                || trimmed.startsWith("Nauka\n")
                || trimmed.equals("Nauka")
                || trimmed.startsWith("Czas nauki:")
                || trimmed.startsWith("Nauka - Granie:")
                || trimmed.startsWith("Łączny czas:")
                || trimmed.startsWith("Łączna ilość stron:");
    }

    public JSONObject toJsonObject() {
        JSONObject obj = new JSONObject();
        try {
            obj.put("id", id);
            obj.put("text", text);
            obj.put("checked", checked);
        } catch (JSONException ignored) {}
        return obj;
    }

    public static DailyStatItem fromJsonObject(JSONObject obj) {
        if (obj == null) return null;
        String id = obj.optString("id", UUID.randomUUID().toString());
        String text = obj.optString("text", "");
        boolean checked = obj.optBoolean("checked", false);
        return new DailyStatItem(id, text, checked);
    }
}