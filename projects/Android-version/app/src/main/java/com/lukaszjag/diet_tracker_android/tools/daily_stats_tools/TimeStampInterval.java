package com.lukaszjag.diet_tracker_android.tools.daily_stats_tools;

import org.json.JSONException;
import org.json.JSONObject;

import java.util.Locale;
import java.util.UUID;

public class TimeStampInterval {
    private String id;
    private int startHour;
    private int startMinute;
    private int endHour;
    private int endMinute;
    private int durationMinutes;

    public TimeStampInterval(int startHour, int startMinute, int endHour, int endMinute) {
        this(UUID.randomUUID().toString(), startHour, startMinute, endHour, endMinute,
                calculateDurationMinutes(startHour, startMinute, endHour, endMinute));
    }

    public TimeStampInterval(String id, int startHour, int startMinute, int endHour, int endMinute, int durationMinutes) {
        this.id = (id != null && !id.trim().isEmpty()) ? id : UUID.randomUUID().toString();
        this.startHour = clampHour(startHour);
        this.startMinute = clampMinute(startMinute);
        this.endHour = clampHour(endHour);
        this.endMinute = clampMinute(endMinute);
        this.durationMinutes = Math.max(0, durationMinutes);
    }

    private static int clampHour(int h) {
        return Math.max(0, Math.min(23, h));
    }

    private static int clampMinute(int m) {
        return Math.max(0, Math.min(59, m));
    }

    public static int calculateDurationMinutes(int startH, int startM, int endH, int endM) {
        int s = clampHour(startH) * 60 + clampMinute(startM);
        int e = clampHour(endH) * 60 + clampMinute(endM);
        return e >= s ? (e - s) : (e + 24 * 60 - s);
    }

    public static String formatHHmm(int hour, int minute) {
        return String.format(Locale.US, "%02d:%02d", clampHour(hour), clampMinute(minute));
    }

    public String getId() {
        return id;
    }

    public int getStartHour() {
        return startHour;
    }

    public int getStartMinute() {
        return startMinute;
    }

    public int getEndHour() {
        return endHour;
    }

    public int getEndMinute() {
        return endMinute;
    }

    public int getDurationMinutes() {
        return durationMinutes;
    }

    public void setStartTime(int hour, int minute) {
        this.startHour = clampHour(hour);
        this.startMinute = clampMinute(minute);
        recalculateDurationFromTimes();
    }

    public void setEndTime(int hour, int minute) {
        this.endHour = clampHour(hour);
        this.endMinute = clampMinute(minute);
        recalculateDurationFromTimes();
    }

    public void setDurationMinutes(int durationMinutes) {
        this.durationMinutes = Math.max(0, durationMinutes);
    }

    public int computeRawMinutes() {
        return calculateDurationMinutes(startHour, startMinute, endHour, endMinute);
    }

    public void recalculateDurationFromTimes() {
        this.durationMinutes = computeRawMinutes();
    }

    public String getStartFormatted() {
        return formatHHmm(startHour, startMinute);
    }

    public String getEndFormatted() {
        return formatHHmm(endHour, endMinute);
    }

    public String getRangeFormatted() {
        return getStartFormatted() + " - " + getEndFormatted();
    }

    public String getRangeWithDuration() {
        return getRangeFormatted() + " (" + StatsDurationParser.formatMinutes(durationMinutes) + ")";
    }

    public String getSingleDisplay() {
        return getRangeFormatted() + " = " + StatsDurationParser.formatMinutes(durationMinutes);
    }

    public TimeStampInterval copy() {
        return new TimeStampInterval(UUID.randomUUID().toString(),
                startHour, startMinute, endHour, endMinute, durationMinutes);
    }

    public JSONObject toJsonObject() {
        JSONObject obj = new JSONObject();
        try {
            obj.put("id", id);
            obj.put("startHour", startHour);
            obj.put("startMinute", startMinute);
            obj.put("endHour", endHour);
            obj.put("endMinute", endMinute);
            obj.put("durationMinutes", durationMinutes);
        } catch (JSONException ignored) {}
        return obj;
    }

    public static TimeStampInterval fromJsonObject(JSONObject obj) {
        if (obj == null) return null;
        String id = obj.optString("id", UUID.randomUUID().toString());
        int sh = obj.optInt("startHour", 0);
        int sm = obj.optInt("startMinute", 0);
        int eh = obj.optInt("endHour", 0);
        int em = obj.optInt("endMinute", 0);
        int dur = obj.has("durationMinutes")
                ? obj.optInt("durationMinutes", calculateDurationMinutes(sh, sm, eh, em))
                : calculateDurationMinutes(sh, sm, eh, em);
        return new TimeStampInterval(id, sh, sm, eh, em, dur);
    }
}