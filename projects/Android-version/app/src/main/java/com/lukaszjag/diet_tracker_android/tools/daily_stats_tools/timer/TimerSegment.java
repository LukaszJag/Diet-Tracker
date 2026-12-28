package com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.timer;

import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.TimeStampInterval;

import org.json.JSONException;
import org.json.JSONObject;

import java.util.Calendar;
import java.util.UUID;

public class TimerSegment {
    private final long startEpochMs;
    private final long endEpochMs;

    public TimerSegment(long startEpochMs, long endEpochMs) {
        this.startEpochMs = startEpochMs;
        this.endEpochMs = Math.max(startEpochMs, endEpochMs);
    }

    public long getStartEpochMs() {
        return startEpochMs;
    }

    public long getEndEpochMs() {
        return endEpochMs;
    }

    public long getElapsedMillis() {
        return Math.max(0L, endEpochMs - startEpochMs);
    }

    public TimeStampInterval toTimeStampInterval() {
        Calendar cStart = Calendar.getInstance();
        cStart.setTimeInMillis(startEpochMs);
        Calendar cEnd = Calendar.getInstance();
        cEnd.setTimeInMillis(endEpochMs);

        int sh = cStart.get(Calendar.HOUR_OF_DAY);
        int sm = cStart.get(Calendar.MINUTE);
        int eh = cEnd.get(Calendar.HOUR_OF_DAY);
        int em = cEnd.get(Calendar.MINUTE);

        int mins = TimeStampInterval.calculateDurationMinutes(sh, sm, eh, em);
        if (mins == 0 && getElapsedMillis() >= 1000L) {
            mins = 1;
        }
        return new TimeStampInterval(UUID.randomUUID().toString(), sh, sm, eh, em, mins);
    }

    public JSONObject toJsonObject() {
        JSONObject obj = new JSONObject();
        try {
            obj.put("startEpochMs", startEpochMs);
            obj.put("endEpochMs", endEpochMs);
        } catch (JSONException ignored) {}
        return obj;
    }

    public static TimerSegment fromJsonObject(JSONObject obj) {
        if (obj == null) return null;
        long start = obj.optLong("startEpochMs", 0L);
        long end = obj.optLong("endEpochMs", start);
        if (start <= 0L) return null;
        return new TimerSegment(start, end);
    }
}