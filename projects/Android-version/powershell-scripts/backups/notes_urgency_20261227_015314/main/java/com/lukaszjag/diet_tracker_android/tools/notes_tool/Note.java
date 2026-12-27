
package com.lukaszjag.diet_tracker_android.tools.notes_tool;

import android.content.Context;

import com.lukaszjag.diet_tracker_android.tools.notes_tool.categories.learning_categories.LearningCategories;
import com.lukaszjag.diet_tracker_android.tools.settings.AppSettings;

import org.json.JSONException;
import org.json.JSONObject;

import java.text.ParseException;
import java.text.SimpleDateFormat;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.Date;
import java.util.List;
import java.util.Locale;
import java.util.concurrent.TimeUnit;

public class Note {
    private String noteTitle;
    private String noteSubtitle;
    private String noteDescription;
    private String noteCategory;
    private String noteSubcategory;
    private String noteUrgently;

    private LearningCategories noteLearningCategories;
    private boolean isLearning;
    private boolean isGeneralToDo;
    private boolean isTodayTask;
    private boolean isToBuyTask;
    private boolean isWeeklyTask;
    private boolean isMonthlyTask;

    // Status flags
    private boolean isDone;
    private boolean isDeleted;

    private String dateCreated;
    private String dateDeadline;
    private String dateCompleted;
    private String dateDeleted;
    private long id;
    private ArrayList<String> urgentScaleEnglish = new ArrayList<>(Arrays.asList(
            "no urgent scale",
            "Optional",
            "To end of month",
            "Week to done",
            "Day task",
            "ASAP"));

    public Note() {
        SimpleDateFormat sdf = new SimpleDateFormat("yyyy-MM-dd", Locale.getDefault());
        this.dateCreated = sdf.format(new Date());
        this.dateDeadline = "";
        this.dateCompleted = "";
        this.dateDeleted = "";
        this.noteCategory = "Java ecosystem";
        this.noteSubcategory = "Java";
        this.noteUrgently = "no urgent scale";
        this.isWeeklyTask = false;
        this.isMonthlyTask = false;
        this.isDone = false;
        this.isDeleted = false;
    }

    // Existing 16-arg constructor kept for compatibility
    public Note(long id, String noteTitle, String noteSubtitle, String noteDescription,
                String noteCategory, String noteSubcategory, String noteUrgently,
                boolean isLearning, boolean isGeneralToDo, boolean isTodayTask, boolean isToBuyTask,
                boolean isDone, boolean isDeleted,
                LearningCategories noteLearningCategories, String dateCreated, String dateDeadline) {
        this(id, noteTitle, noteSubtitle, noteDescription, noteCategory, noteSubcategory, noteUrgently,
                isLearning, isGeneralToDo, isTodayTask, isToBuyTask, false, false,
                isDone, isDeleted, noteLearningCategories, dateCreated, dateDeadline, "", "");
    }

    // Existing 18-arg constructor kept for compatibility (with dateCompleted and dateDeleted)
    public Note(long id, String noteTitle, String noteSubtitle, String noteDescription,
                String noteCategory, String noteSubcategory, String noteUrgently,
                boolean isLearning, boolean isGeneralToDo, boolean isTodayTask, boolean isToBuyTask,
                boolean isDone, boolean isDeleted,
                LearningCategories noteLearningCategories, String dateCreated, String dateDeadline,
                String dateCompleted, String dateDeleted) {
        this(id, noteTitle, noteSubtitle, noteDescription, noteCategory, noteSubcategory, noteUrgently,
                isLearning, isGeneralToDo, isTodayTask, isToBuyTask, false, false,
                isDone, isDeleted, noteLearningCategories, dateCreated, dateDeadline,
                dateCompleted, dateDeleted);
    }

    // 18-arg constructor with weekly & monthly flags
    public Note(long id, String noteTitle, String noteSubtitle, String noteDescription,
                String noteCategory, String noteSubcategory, String noteUrgently,
                boolean isLearning, boolean isGeneralToDo, boolean isTodayTask, boolean isToBuyTask,
                boolean isWeeklyTask, boolean isMonthlyTask,
                boolean isDone, boolean isDeleted,
                LearningCategories noteLearningCategories, String dateCreated, String dateDeadline) {
        this(id, noteTitle, noteSubtitle, noteDescription, noteCategory, noteSubcategory, noteUrgently,
                isLearning, isGeneralToDo, isTodayTask, isToBuyTask, isWeeklyTask, isMonthlyTask,
                isDone, isDeleted, noteLearningCategories, dateCreated, dateDeadline, "", "");
    }

    // Full 20-arg constructor with weekly, monthly, dateCompleted, and dateDeleted
    public Note(long id, String noteTitle, String noteSubtitle, String noteDescription,
                String noteCategory, String noteSubcategory, String noteUrgently,
                boolean isLearning, boolean isGeneralToDo, boolean isTodayTask, boolean isToBuyTask,
                boolean isWeeklyTask, boolean isMonthlyTask,
                boolean isDone, boolean isDeleted,
                LearningCategories noteLearningCategories, String dateCreated, String dateDeadline,
                String dateCompleted, String dateDeleted) {
        this.id = id;
        this.noteTitle = noteTitle;
        this.noteSubtitle = noteSubtitle;
        this.noteDescription = noteDescription;
        this.noteCategory = noteCategory;
        this.noteSubcategory = (noteSubcategory != null) ? noteSubcategory : "";
        this.noteUrgently = noteUrgently;
        this.isLearning = isLearning;
        this.isGeneralToDo = isGeneralToDo;
        this.isTodayTask = isTodayTask;
        this.isToBuyTask = isToBuyTask;
        this.isWeeklyTask = isWeeklyTask;
        this.isMonthlyTask = isMonthlyTask;
        this.isDone = isDone;
        this.isDeleted = isDeleted;
        this.noteLearningCategories = noteLearningCategories;
        this.dateCreated = dateCreated;
        this.dateDeadline = dateDeadline;
        this.dateCompleted = dateCompleted;
        this.dateDeleted = dateDeleted;
    }

    public static String normalizeRawUrgency(String rawUrgency) {
        return normalizeRawUrgency(rawUrgency, null);
    }

    public static String normalizeRawUrgency(String rawUrgency, Context context) {
        if (rawUrgency == null) {
            return resolveZeroUrgencyLabel(context);
        }
        String trimmed = rawUrgency.trim();
        if (trimmed.isEmpty() || "null".equalsIgnoreCase(trimmed) || "-".equals(trimmed)) {
            return resolveZeroUrgencyLabel(context);
        }
        if (context != null) {
            NoteUrgencyOption exactMatch = AppSettings.findUrgencyOptionByLabel(context, trimmed);
            if (exactMatch != null) {
                return exactMatch.getLabel();
            }
        }
        if ("0".equals(trimmed) || "false".equalsIgnoreCase(trimmed)) {
            return resolveZeroUrgencyLabel(context);
        }
        if ("1".equals(trimmed) || "true".equalsIgnoreCase(trimmed)) {
            if (context != null) {
                NoteUrgencyOption asap = AppSettings.findUrgencyOptionByLabel(context, "ASAP");
                if (asap != null) {
                    return asap.getLabel();
                }
                List<NoteUrgencyOption> opts = AppSettings.getNoteUrgencyOptions(context);
                if (!opts.isEmpty()) {
                    return opts.get(0).getLabel();
                }
            }
            return "ASAP";
        }
        return trimmed;
    }

    private static String resolveZeroUrgencyLabel(Context context) {
        if (context != null) {
            NoteUrgencyOption noUrgent = AppSettings.findUrgencyOptionByLabel(context, "no urgent scale");
            if (noUrgent != null) {
                return noUrgent.getLabel();
            }
            return AppSettings.getDefaultUrgencyLabel(context);
        }
        return "no urgent scale";
    }

    public ArrayList<String> getUrgentScaleEnglish(Context context) {
        if (context != null) {
            return new ArrayList<>(AppSettings.getNoteUrgencyLabels(context));
        }
        return urgentScaleEnglish;
    }

    public JSONObject toJsonObject() {
        try {
            JSONObject json = new JSONObject();
            json.put("id", id);
            json.put("noteTitle", noteTitle);
            json.put("noteSubtitle", noteSubtitle);
            json.put("noteDescription", noteDescription);
            json.put("noteCategory", noteCategory);
            json.put("noteSubcategory", noteSubcategory != null ? noteSubcategory : "");
            json.put("noteUrgently", noteUglyUrgent(noteUrgently));
            json.put("isLearning", isLearning);
            json.put("isGeneralToDo", isGeneralToDo);
            json.put("isTodayTask", isTodayTask);
            json.put("isToBuyTask", isToBuyTask);
            json.put("isWeeklyTask", isWeeklyTask);
            json.put("isMonthlyTask", isMonthlyTask);
            json.put("isDone", isDone);
            json.put("isDeleted", isDeleted);
            json.put("dateCreated", dateCreated);
            json.put("dateDeadline", dateDeadline);
            json.put("dateCompleted", dateCompleted != null ? dateCompleted : "");
            json.put("dateDeleted", dateDeleted != null ? dateDeleted : "");

            if (noteLearningCategories != null) {
                JSONObject lcJson = new JSONObject();
                lcJson.put("categoryName", noteLearningCategories.getCategoryName());
                lcJson.put("isMainCategory", noteLearningCategories.isMainCategory());
                lcJson.put("iSubCategory", noteLearningCategories.isiSubCategory());
                json.put("noteLearningCategories", lcJson);
            }
            return json;
        } catch (JSONException e) {
            e.printStackTrace();
            return null;
        }
    }

    public static Note fromJsonObject(JSONObject json) {
        try {
            long id = json.optLong("id", 0);
            String title = json.optString("noteTitle", "");
            String subtitle = json.optString("noteSubtitle", "");
            String description = json.optString("noteDescription", "");
            String category = json.optString("noteCategory", "Java ecosystem");
            String subcategory = json.optString("noteSubcategory", "");
            String urgently = json.optString("noteUrgently", "no urgent scale");
            boolean isLearning = json.optBoolean("isLearning", false);
            boolean isGeneralToDo = json.optBoolean("isGeneralToDo", false);
            boolean isTodayTask = json.optBoolean("isTodayTask", false);
            boolean isToBuyTask = json.optBoolean("isToBuyTask", false);
            boolean isWeeklyTask = json.optBoolean("isWeeklyTask", false);
            boolean isMonthlyTask = json.optBoolean("isMonthlyTask", false);
            boolean isDone = json.optBoolean("isDone", false);
            boolean isDeleted = json.optBoolean("isDeleted", false);
            String dateCreated = json.optString("dateCreated", "");
            String dateDeadline = json.optString("dateDeadline", "");
            String dateCompleted = json.optString("dateCompleted", "");
            String dateDeleted = json.optString("dateDeleted", "");

            LearningCategories lc = null;
            if (json.has("noteLearningCategories")) {
                JSONObject lcJson = json.getJSONObject("noteLearningCategories");
                String lcName = lcJson.optString("categoryName", "");
                boolean lcMain = lcJson.optBoolean("isMainCategory", false);
                boolean lcSub = lcJson.optBoolean("iSubCategory", false);
                lc = new LearningCategories(lcName, lcMain, lcSub);
            }

            return new Note(id, title, subtitle, description, category, subcategory, urgently,
                    isLearning, isGeneralToDo, isTodayTask, isToBuyTask, isWeeklyTask, isMonthlyTask,
                    isDone, isDeleted, lc, dateCreated, dateDeadline, dateCompleted, dateDeleted);
        } catch (Exception e) {
            e.printStackTrace();
            return null;
        }
    }

    private String noteUglyUrgent(String value) {
        return value != null ? value : "no urgent scale";
    }

    public long getId() { return id; }
    public void setId(long id) { this.id = id; }
    public long getDaysSinceCreation() {
        if (dateCreated == null || dateCreated.isEmpty()) return 0;
        SimpleDateFormat sdf = new SimpleDateFormat("yyyy-MM-dd", Locale.getDefault());
        try {
            Date createdDate = sdf.parse(dateCreated);
            Date systemToday = new Date();
            Date systemTodayClean = sdf.parse(sdf.format(systemToday));
            long diffInMs = systemTodayClean.getTime() - createdDate.getTime();
            return TimeUnit.DAYS.convert(diffInMs, TimeUnit.MILLISECONDS);
        } catch (ParseException e) {
            return 0;
        }
    }

    public String getNoteSubtitle() { return noteSubtitle; }
    public void setNoteSubtitle(String noteSubtitle) { this.noteSubtitle = noteSubtitle; }
    public String getNoteTitle() { return noteTitle; }
    public void setNoteTitle(String noteTitle) { this.noteTitle = noteTitle; }
    public String getNoteDescription() { return noteDescription; }
    public void setNoteDescription(String noteDescription) { this.noteDescription = noteDescription; }
    public String getNoteCategory() { return noteCategory; }
    public void setNoteCategory(String noteCategory) { this.noteCategory = noteCategory; }

    public String getNoteSubcategory() { return noteSubcategory; }
    public void setNoteSubcategory(String noteSubcategory) { this.noteSubcategory = noteSubcategory; }

    public String getNoteUrgently() { return noteUrgently; }
    public void setNoteUrgently(String noteUrgently) { this.noteUrgently = noteUrgently; }
    public boolean isLearning() { return isLearning; }
    public void setLearning(boolean learning) { isLearning = learning; }
    public boolean isGeneralToDo() { return isGeneralToDo; }
    public void setGeneralToDo(boolean generalToDo) { isGeneralToDo = generalToDo; }
    public boolean isTodayTask() { return isTodayTask; }
    public void setTodayTask(boolean todayTask) { isTodayTask = todayTask; }
    public boolean isToBuyTask() { return isToBuyTask; }
    public void setToBuyTask(boolean toBuyTask) { isToBuyTask = toBuyTask; }
    public boolean isWeeklyTask() { return isWeeklyTask; }
    public void setWeeklyTask(boolean weeklyTask) { isWeeklyTask = weeklyTask; }
    public boolean isMonthlyTask() { return isMonthlyTask; }
    public void setMonthlyTask(boolean monthlyTask) { isMonthlyTask = monthlyTask; }
    public boolean isDone() { return isDone; }
    public void setDone(boolean done) { isDone = done; }
    public boolean isDeleted() { return isDeleted; }
    public void setDeleted(boolean deleted) { isDeleted = deleted; }
    public LearningCategories getNoteLearningCategories() { return noteLearningCategories; }
    public void setNoteLearningCategories(LearningCategories noteLearningCategories) { this.noteLearningCategories = noteLearningCategories; }
    public String getDateCreated() { return dateCreated; }
    public void setDateCreated(String dateCreated) { this.dateCreated = dateCreated; }
    public String getDateDeadline() { return dateDeadline; }
    public void setDateDeadline(String dateDeadline) { this.dateDeadline = dateDeadline; }
    public ArrayList<String> getUrgentScaleEnglish() { return urgentScaleEnglish; }
    public String getDateCompleted() { return dateCompleted; }
    public void setDateCompleted(String dateCompleted) { this.dateCompleted = dateCompleted; }
    public String getDateDeleted() { return dateDeleted; }
    public void setDateDeleted(String dateDeleted) { this.dateDeleted = dateDeleted; }
}