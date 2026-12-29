package com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.timer;

import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.DailyStatSection;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.StatsDurationParser;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.TimeStampInterval;

import org.json.JSONArray;
import org.json.JSONException;
import org.json.JSONObject;

import java.text.SimpleDateFormat;
import java.util.ArrayList;
import java.util.Date;
import java.util.List;
import java.util.Locale;
import java.util.UUID;

public class TimerSession {
    private String id;
    private DailyStatSection section;
    private String sqlDate;
    private String categoryName;
    private String subcategoryNumber;
    private String subcategoryName;
    private String activityName;
    private String metricId;
    private String title;

    private boolean countDownMode;
    private long targetDurationMillis;

    private long initialStartEpochMs;
    private long currentSegmentStartEpochMs;
    private boolean running;
    private final List<TimerSegment> completedSegments = new ArrayList<>();
    private String comment;
    private long lastUpdatedMs;

    public TimerSession(
            DailyStatSection section,
            String sqlDate,
            String categoryName,
            String subcategoryNumber,
            String subcategoryName,
            String activityName,
            String metricId,
            String title,
            boolean countDownMode,
            long targetDurationMillis) {
        this(UUID.randomUUID().toString(), section, sqlDate, categoryName, subcategoryNumber,
                subcategoryName, activityName, metricId, title, countDownMode,
                Math.max(0L, targetDurationMillis), 0L, 0L, false, null, "", System.currentTimeMillis());
    }

    public TimerSession(
            String id,
            DailyStatSection section,
            String sqlDate,
            String categoryName,
            String subcategoryNumber,
            String subcategoryName,
            String activityName,
            String metricId,
            String title,
            boolean countDownMode,
            long targetDurationMillis,
            long initialStartEpochMs,
            long currentSegmentStartEpochMs,
            boolean running,
            List<TimerSegment> completedSegments,
            long lastUpdatedMs) {
        this(id, section, sqlDate, categoryName, subcategoryNumber,
                subcategoryName, activityName, metricId, title, countDownMode,
                targetDurationMillis, initialStartEpochMs, currentSegmentStartEpochMs,
                running, completedSegments, "", lastUpdatedMs);
    }

    public TimerSession(
            String id,
            DailyStatSection section,
            String sqlDate,
            String categoryName,
            String subcategoryNumber,
            String subcategoryName,
            String activityName,
            String metricId,
            String title,
            boolean countDownMode,
            long targetDurationMillis,
            long initialStartEpochMs,
            long currentSegmentStartEpochMs,
            boolean running,
            List<TimerSegment> completedSegments,
            String comment,
            long lastUpdatedMs) {
        this.id = (id != null && !id.trim().isEmpty()) ? id : UUID.randomUUID().toString();
        this.section = (section != null && section != DailyStatSection.GENERAL_STATS)
                ? section : DailyStatSection.LEARNING;
        this.sqlDate = sqlDate != null ? sqlDate : "";
        this.categoryName = categoryName != null ? categoryName : "";
        this.subcategoryNumber = subcategoryNumber != null ? subcategoryNumber : "";
        this.subcategoryName = subcategoryName != null ? subcategoryName : "";
        this.activityName = activityName != null ? activityName : "";
        this.metricId = metricId != null ? metricId : "";
        this.title = (title != null && !title.trim().isEmpty()) ? title.trim() : this.section.getDisplayName();
        this.countDownMode = countDownMode;
        this.targetDurationMillis = Math.max(0L, targetDurationMillis);
        this.initialStartEpochMs = initialStartEpochMs;
        this.currentSegmentStartEpochMs = currentSegmentStartEpochMs;
        this.running = running;
        if (completedSegments != null) {
            this.completedSegments.addAll(completedSegments);
        }
        this.comment = comment != null ? comment : "";
        this.lastUpdatedMs = lastUpdatedMs;
    }

    public String getId() { return id; }
    public DailyStatSection getSection() { return section; }
    public void setSection(DailyStatSection section) {
        if (section != null && section != DailyStatSection.GENERAL_STATS) {
            this.section = section;
        }
    }
    public String getSqlDate() { return sqlDate; }
    public void setSqlDate(String sqlDate) { this.sqlDate = sqlDate != null ? sqlDate : ""; }
    public String getCategoryName() { return categoryName; }
    public void setCategoryName(String categoryName) { this.categoryName = categoryName != null ? categoryName : ""; }
    public String getSubcategoryNumber() { return subcategoryNumber; }
    public void setSubcategoryNumber(String subcategoryNumber) { this.subcategoryNumber = subcategoryNumber != null ? subcategoryNumber : ""; }
    public String getSubcategoryName() { return subcategoryName; }
    public void setSubcategoryName(String subcategoryName) { this.subcategoryName = subcategoryName != null ? subcategoryName : ""; }
    public String getActivityName() { return activityName; }
    public void setActivityName(String activityName) { this.activityName = activityName != null ? activityName : ""; }
    public String getMetricId() { return metricId; }
    public void setMetricId(String metricId) { this.metricId = metricId != null ? metricId : ""; }
    public String getTitle() { return title; }
    public void setTitle(String title) { this.title = (title != null && !title.trim().isEmpty()) ? title.trim() : section.getDisplayName(); }
    public boolean isCountDownMode() { return countDownMode; }
    public long getTargetDurationMillis() { return targetDurationMillis; }
    public long getInitialStartEpochMs() { return initialStartEpochMs; }
    public long getCurrentSegmentStartEpochMs() { return currentSegmentStartEpochMs; }
    public boolean isRunning() { return running; }
    public List<TimerSegment> getCompletedSegments() { return completedSegments; }
    public String getComment() { return comment != null ? comment : ""; }
    public void setComment(String comment) {
        this.comment = comment != null ? comment : "";
        this.lastUpdatedMs = System.currentTimeMillis();
    }
    public long getLastUpdatedMs() { return lastUpdatedMs; }

    public void startOrResume(long nowMs) {
        if (running) return;
        if (initialStartEpochMs <= 0L) {
            initialStartEpochMs = nowMs;
        }
        currentSegmentStartEpochMs = nowMs;
        running = true;
        lastUpdatedMs = nowMs;
    }

    public void pause(long nowMs) {
        if (!running) return;
        if (currentSegmentStartEpochMs > 0L) {
            completedSegments.add(new TimerSegment(currentSegmentStartEpochMs, Math.max(currentSegmentStartEpochMs, nowMs)));
        }
        currentSegmentStartEpochMs = 0L;
        running = false;
        lastUpdatedMs = nowMs;
    }

    public void reset(long nowMs) {
        completedSegments.clear();
        currentSegmentStartEpochMs = 0L;
        initialStartEpochMs = 0L;
        running = false;
        lastUpdatedMs = nowMs;
    }

    public void addOneMinute() {
        targetDurationMillis += 60_000L;
        lastUpdatedMs = System.currentTimeMillis();
    }

    public List<TimeStampInterval> stopAndExtractIntervals(long nowMs) {
        if (running) {
            pause(nowMs);
        }
        List<TimeStampInterval> result = new ArrayList<>();
        for (TimerSegment seg : completedSegments) {
            result.add(seg.toTimeStampInterval());
        }
        if (result.isEmpty() && initialStartEpochMs > 0L) {
            result.add(new TimerSegment(initialStartEpochMs, Math.max(initialStartEpochMs, nowMs)).toTimeStampInterval());
        }
        return result;
    }

    public long getElapsedActiveMillis(long nowMs) {
        long total = 0L;
        for (TimerSegment seg : completedSegments) {
            total += seg.getElapsedMillis();
        }
        if (running && currentSegmentStartEpochMs > 0L) {
            total += Math.max(0L, nowMs - currentSegmentStartEpochMs);
        }
        return total;
    }

    public long getRemainingMillis(long nowMs) {
        return targetDurationMillis - getElapsedActiveMillis(nowMs);
    }

    public float getRingProgress(long nowMs) {
        if (countDownMode && targetDurationMillis > 0L) {
            long rem = getRemainingMillis(nowMs);
            return Math.max(0f, Math.min(1f, rem / (float) targetDurationMillis));
        }
        long elapsed = getElapsedActiveMillis(nowMs);
        if (targetDurationMillis > 0L) {
            return Math.max(0f, Math.min(1f, elapsed / (float) targetDurationMillis));
        }
        return (elapsed % 60_000L) / 60_000f;
    }

    public String getDisplayClockText(long nowMs) {
        if (countDownMode) {
            long rem = getRemainingMillis(nowMs);
            if (rem >= 0L) {
                long secs = running ? (rem + 999L) / 1000L : (rem / 1000L);
                return formatDurationHMS(secs);
            } else {
                long overSecs = Math.abs(rem) / 1000L;
                return "+" + formatDurationHMS(overSecs);
            }
        }
        return formatDurationHMS(getElapsedActiveMillis(nowMs) / 1000L);
    }

    public static String formatDurationHMS(long totalSeconds) {
        long safe = Math.max(0L, totalSeconds);
        long hours = safe / 3600L;
        long mins = (safe % 3600L) / 60L;
        long secs = safe % 60L;
        if (hours > 0L) {
            return String.format(Locale.US, "%d:%02d:%02d", hours, mins, secs);
        }
        return String.format(Locale.US, "%02d:%02d", mins, secs);
    }

    public String getStartTimestampFormatted() {
        if (initialStartEpochMs <= 0L) return "--:--";
        return new SimpleDateFormat("HH:mm:ss", Locale.US).format(new Date(initialStartEpochMs));
    }

    public String getStartHHmm() {
        if (initialStartEpochMs <= 0L) return "--:--";
        return new SimpleDateFormat("HH:mm", Locale.US).format(new Date(initialStartEpochMs));
    }

    public List<String> getLiveSegmentLines(long nowMs) {
        List<String> lines = new ArrayList<>();
        SimpleDateFormat hm = new SimpleDateFormat("HH:mm", Locale.US);
        int idx = 1;
        for (TimerSegment seg : completedSegments) {
            TimeStampInterval ts = seg.toTimeStampInterval();
            lines.add("#" + idx + "  " + ts.getRangeFormatted() + " (" + StatsDurationParser.formatMinutes(ts.getDurationMinutes()) + ")");
            idx++;
        }
        if (running && currentSegmentStartEpochMs > 0L) {
            String startStr = hm.format(new Date(currentSegmentStartEpochMs));
            String nowStr = hm.format(new Date(nowMs));
            long openSecs = Math.max(0L, nowMs - currentSegmentStartEpochMs) / 1000L;
            lines.add("#" + idx + "  " + startStr + " - " + nowStr + " (running " + formatDurationHMS(openSecs) + ")");
        }
        return lines;
    }

    public String getCompactSegmentsSummary(long nowMs) {
        List<String> parts = new ArrayList<>();
        SimpleDateFormat hm = new SimpleDateFormat("HH:mm", Locale.US);
        for (TimerSegment seg : completedSegments) {
            TimeStampInterval ts = seg.toTimeStampInterval();
            parts.add(ts.getRangeFormatted() + " (" + StatsDurationParser.formatMinutes(ts.getDurationMinutes()) + ")");
        }
        if (running && currentSegmentStartEpochMs > 0L) {
            parts.add(hm.format(new Date(currentSegmentStartEpochMs)) + "-...");
        }
        return String.join(" | ", parts);
    }

    public int getTotalDisplayMinutes(long nowMs) {
        int sum = 0;
        for (TimerSegment seg : completedSegments) {
            sum += seg.toTimeStampInterval().getDurationMinutes();
        }
        if (running && currentSegmentStartEpochMs > 0L) {
            sum += new TimerSegment(currentSegmentStartEpochMs, Math.max(currentSegmentStartEpochMs, nowMs))
                    .toTimeStampInterval().getDurationMinutes();
        }
        return sum;
    }

    public JSONObject toJsonObject() {
        JSONObject obj = new JSONObject();
        try {
            obj.put("id", id);
            obj.put("sectionId", section.getId());
            obj.put("sqlDate", sqlDate);
            obj.put("categoryName", categoryName);
            obj.put("subcategoryNumber", subcategoryNumber);
            obj.put("subcategoryName", subcategoryName);
            obj.put("activityName", activityName);
            obj.put("metricId", metricId);
            obj.put("title", title);
            obj.put("countDownMode", countDownMode);
            obj.put("targetDurationMillis", targetDurationMillis);
            obj.put("initialStartEpochMs", initialStartEpochMs);
            obj.put("currentSegmentStartEpochMs", currentSegmentStartEpochMs);
            obj.put("running", running);
            if (comment != null && !comment.isEmpty()) {
                obj.put("comment", comment);
            }
            obj.put("lastUpdatedMs", lastUpdatedMs);

            JSONArray arr = new JSONArray();
            for (TimerSegment seg : completedSegments) {
                arr.put(seg.toJsonObject());
            }
            obj.put("completedSegments", arr);
        } catch (JSONException ignored) {}
        return obj;
    }

    public String segmentsToJsonString() {
        JSONArray arr = new JSONArray();
        for (TimerSegment seg : completedSegments) {
            arr.put(seg.toJsonObject());
        }
        return arr.toString();
    }

    public static List<TimerSegment> parseSegmentsJson(String json) {
        List<TimerSegment> list = new ArrayList<>();
        if (json == null || json.trim().isEmpty() || "null".equalsIgnoreCase(json.trim())) return list;
        try {
            JSONArray arr = new JSONArray(json);
            for (int i = 0; i < arr.length(); i++) {
                TimerSegment seg = TimerSegment.fromJsonObject(arr.optJSONObject(i));
                if (seg != null) list.add(seg);
            }
        } catch (Exception ignored) {}
        return list;
    }

    public static TimerSession fromJsonObject(JSONObject obj) {
        if (obj == null) return null;
        String id = obj.optString("id", UUID.randomUUID().toString());
        DailyStatSection sec = DailyStatSection.fromId(obj.optString("sectionId", "learning"));
        if (sec == DailyStatSection.GENERAL_STATS) sec = DailyStatSection.LEARNING;
        String sqlDate = obj.optString("sqlDate", "");
        String cat = obj.optString("categoryName", "");
        String subNum = obj.optString("subcategoryNumber", "");
        String subName = obj.optString("subcategoryName", "");
        String actName = obj.optString("activityName", "");
        String metricId = obj.optString("metricId", "");
        String title = obj.optString("title", sec.getDisplayName());
        boolean countDown = obj.optBoolean("countDownMode", false);
        long targetMs = obj.optLong("targetDurationMillis", 0L);
        long initStart = obj.optLong("initialStartEpochMs", 0L);
        long curStart = obj.optLong("currentSegmentStartEpochMs", 0L);
        boolean isRun = obj.optBoolean("running", false);
        String comment = (!obj.has("comment") || obj.isNull("comment"))
                ? "" : obj.optString("comment", "");
        long updated = obj.optLong("lastUpdatedMs", 0L);

        List<TimerSegment> segs = new ArrayList<>();
        JSONArray arr = obj.optJSONArray("completedSegments");
        if (arr != null) {
            for (int i = 0; i < arr.length(); i++) {
                TimerSegment seg = TimerSegment.fromJsonObject(arr.optJSONObject(i));
                if (seg != null) segs.add(seg);
            }
        }
        return new TimerSession(id, sec, sqlDate, cat, subNum, subName, actName, metricId,
                title, countDown, targetMs, initStart, curStart, isRun, segs, comment, updated);
    }

    public TimerSession copy() {
        List<TimerSegment> segs = new ArrayList<>(completedSegments.size());
        for (TimerSegment s : completedSegments) {
            segs.add(new TimerSegment(s.getStartEpochMs(), s.getEndEpochMs()));
        }
        return new TimerSession(id, section, sqlDate, categoryName, subcategoryNumber,
                subcategoryName, activityName, metricId, title, countDownMode, targetDurationMillis,
                initialStartEpochMs, currentSegmentStartEpochMs, running, segs, comment, lastUpdatedMs);
    }
}