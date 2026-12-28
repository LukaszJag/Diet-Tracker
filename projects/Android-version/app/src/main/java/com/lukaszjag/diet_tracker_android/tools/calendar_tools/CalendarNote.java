package com.lukaszjag.diet_tracker_android.tools.calendar_tools;

import android.graphics.Color;

import org.json.JSONException;
import org.json.JSONObject;

import java.util.Locale;
import java.util.Objects;
import java.util.UUID;

public class CalendarNote {

    public static final String DEFAULT_COLOR_HEX = "#E53935";

    public static final String[] PRESET_COLOR_HEXES = new String[]{
            "#E53935", // Red
            "#FB8C00", // Orange
            "#FDD835", // Yellow
            "#43A047", // Green
            "#26A69A", // Teal
            "#1E88E5", // Blue
            "#8E24AA", // Purple
            "#EC407A", // Pink
            "#757575"  // Gray
    };

    public static final String[] PRESET_COLOR_NAMES = new String[]{
            "Red", "Orange", "Yellow", "Green", "Teal", "Blue", "Purple", "Pink", "Gray"
    };

    private String id;
    private String date; // yyyy-MM-dd
    private String title;
    private String description;
    private String timeText;
    private String colorHex;
    private boolean done;
    private int sortOrder;
    private boolean deleted;
    private long clientUpdatedMs;

    public CalendarNote(String date, String title, String description, String timeText, String colorHex) {
        this(UUID.randomUUID().toString(), date, title, description, timeText,
                colorHex, false, 0, false, System.currentTimeMillis());
    }

    public CalendarNote(
            String id,
            String date,
            String title,
            String description,
            String timeText,
            String colorHex,
            boolean done,
            int sortOrder,
            boolean deleted,
            long clientUpdatedMs) {
        this.id = (id != null && !id.trim().isEmpty()) ? id.trim() : UUID.randomUUID().toString();
        this.date = (date != null) ? date.trim() : "";
        this.title = (title != null) ? title : "";
        this.description = (description != null) ? description : "";
        this.timeText = (timeText != null) ? timeText.trim() : "";
        this.colorHex = sanitizeColorHex(colorHex);
        this.done = done;
        this.sortOrder = sortOrder;
        this.deleted = deleted;
        this.clientUpdatedMs = clientUpdatedMs > 0L ? clientUpdatedMs : System.currentTimeMillis();
    }

    public static String sanitizeColorHex(String rawHex) {
        if (rawHex == null) return DEFAULT_COLOR_HEX;
        String trimmed = rawHex.trim();
        if (trimmed.isEmpty()) return DEFAULT_COLOR_HEX;
        if (!trimmed.startsWith("#")) {
            trimmed = "#" + trimmed;
        }
        if (trimmed.matches("^#([0-9A-Fa-f]{6}|[0-9A-Fa-f]{8})$")) {
            return trimmed.toUpperCase(Locale.US);
        }
        return DEFAULT_COLOR_HEX;
    }

    public String getId() { return id; }
    public void setId(String id) {
        if (id != null && !id.trim().isEmpty()) this.id = id.trim();
    }

    public String getDate() { return date; }
    public void setDate(String date) { this.date = date != null ? date.trim() : ""; }

    public String getTitle() { return title; }
    public void setTitle(String title) { this.title = title != null ? title : ""; }

    public String getDescription() { return description; }
    public void setDescription(String description) { this.description = description != null ? description : ""; }

    public String getTimeText() { return timeText; }
    public void setTimeText(String timeText) { this.timeText = timeText != null ? timeText.trim() : ""; }

    public String getColorHex() { return colorHex; }
    public void setColorHex(String colorHex) { this.colorHex = sanitizeColorHex(colorHex); }

    public boolean isDone() { return done; }
    public void setDone(boolean done) { this.done = done; }

    public int getSortOrder() { return sortOrder; }
    public void setSortOrder(int sortOrder) { this.sortOrder = sortOrder; }

    public boolean isDeleted() { return deleted; }
    public void setDeleted(boolean deleted) { this.deleted = deleted; }

    public long getClientUpdatedMs() { return clientUpdatedMs; }
    public void setClientUpdatedMs(long clientUpdatedMs) { this.clientUpdatedMs = clientUpdatedMs; }

    public int getColorInt() {
        try {
            return Color.parseColor(colorHex);
        } catch (Exception e) {
            return 0xFFE53935;
        }
    }

    public String getDisplayLine() {
        String t = title != null ? title.trim() : "";
        String tm = timeText != null ? timeText.trim() : "";
        if (!tm.isEmpty() && !t.isEmpty()) {
            if (t.startsWith(tm)) {
                return t;
            }
            return tm + " " + t;
        }
        if (!t.isEmpty()) return t;
        if (!tm.isEmpty()) return tm;
        return description != null ? description.trim() : "";
    }

    public boolean contentEquals(CalendarNote other) {
        if (other == null) return false;
        return Objects.equals(date, other.date)
                && Objects.equals(title, other.title)
                && Objects.equals(description, other.description)
                && Objects.equals(timeText, other.timeText)
                && Objects.equals(colorHex, other.colorHex)
                && done == other.done
                && sortOrder == other.sortOrder
                && deleted == other.deleted;
    }

    public CalendarNote copy() {
        return new CalendarNote(id, date, title, description, timeText, colorHex,
                done, sortOrder, deleted, clientUpdatedMs);
    }

    public JSONObject toJsonObject() {
        JSONObject obj = new JSONObject();
        try {
            obj.put("id", id);
            obj.put("date", date);
            obj.put("title", title);
            obj.put("description", description);
            obj.put("timeText", timeText);
            obj.put("colorHex", colorHex);
            obj.put("done", done);
            obj.put("sortOrder", sortOrder);
            obj.put("deleted", deleted);
            obj.put("clientUpdatedMs", clientUpdatedMs);
        } catch (JSONException ignored) {}
        return obj;
    }

    public static CalendarNote fromJsonObject(JSONObject obj) {
        if (obj == null) return null;
        String id = obj.optString("id", UUID.randomUUID().toString());
        String date = obj.optString("date", "");
        if (date.trim().isEmpty()) return null;
        String title = obj.optString("title", "");
        String description = obj.optString("description", "");
        String timeText = obj.optString("timeText", "");
        String colorHex = obj.optString("colorHex", DEFAULT_COLOR_HEX);
        boolean done = obj.optBoolean("done", false);
        int sortOrder = obj.optInt("sortOrder", 0);
        boolean deleted = obj.optBoolean("deleted", false);
        long updatedMs = obj.optLong("clientUpdatedMs", System.currentTimeMillis());
        return new CalendarNote(id, date, title, description, timeText, colorHex,
                done, sortOrder, deleted, updatedMs);
    }
}