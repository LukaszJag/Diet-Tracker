package com.lukaszjag.diet_tracker_android.tools.notes_tool;

import android.content.Context;
import android.graphics.Color;
import android.graphics.Paint;
import android.view.LayoutInflater;
import android.view.View;
import android.view.ViewGroup;
import android.widget.CheckBox;
import android.widget.TextView;

import androidx.annotation.NonNull;
import androidx.recyclerview.widget.RecyclerView;

import com.lukaszjag.diet_tracker_android.R;
import com.lukaszjag.diet_tracker_android.tools.notes_tool.categories.NoteCategoryData;
import com.lukaszjag.diet_tracker_android.tools.settings.AppColorConfig;
import com.lukaszjag.diet_tracker_android.tools.settings.AppSettings;
import com.lukaszjag.diet_tracker_android.tools.theme.ThemeHelper;

import java.text.ParseException;
import java.text.SimpleDateFormat;
import java.util.ArrayList;
import java.util.Collections;
import java.util.Date;
import java.util.HashSet;
import java.util.IdentityHashMap;
import java.util.List;
import java.util.Locale;
import java.util.Map;
import java.util.Set;
import java.util.TimeZone;
import java.util.regex.Matcher;
import java.util.regex.Pattern;

public class MyAdapter extends RecyclerView.Adapter<MyAdapter.MyViewHolder> {

    public static final int SORT_NONE = 0;
    public static final int SORT_DATE_NEWEST = 1;
    public static final int SORT_DATE_OLDEST = 2;
    public static final int SORT_URGENCY_HIGH = 3;
    public static final int SORT_URGENCY_LOW = 4;
    public static final int SORT_CATEGORY_ASC = 5;
    public static final int SORT_CATEGORY_DESC = 6;

    private static final String[] INPUT_DATE_PATTERNS = {
            "yyyy-MM-dd'T'HH:mm:ss.SSS'Z'",
            "yyyy-MM-dd'T'HH:mm:ss'Z'",
            "yyyy-MM-dd'T'HH:mm:ss.SSS",
            "yyyy-MM-dd'T'HH:mm:ss",
            "yyyy-MM-dd HH:mm:ss.SSS",
            "yyyy-MM-dd HH:mm:ss",
            "yyyy-MM-dd HH:mm",
            "yyyy-MM-dd"
    };

    private static final Pattern FRACTIONAL_SECONDS_PATTERN = Pattern.compile("(?<=:\\d{2})(\\.\\d+)");

    public interface OnItemClickListener {
        void onItemClick(int position, Note note);
    }

    // --- VIEWHOLDER ---
    public static class MyViewHolder extends RecyclerView.ViewHolder {
        public TextView tvNoteIndex;
        public TextView tv1, tv2, tv3, tvCategory, tvUrgently, tvDates, tvDaysSince, tvHistoryDate;
        public CheckBox cbIsLearning, cbIsGeneralToDo, cbIsTodayTask, cbIsToBuy, cbIsWeekly, cbIsMonthly;
        public View section1, section2, section3, section4;
        public long appliedUiVersion = -1L;

        public MyViewHolder(@NonNull View itemView) {
            super(itemView);
            tvNoteIndex = itemView.findViewById(R.id.tvNoteIndex);
            tv1 = itemView.findViewById(R.id.textView1);
            tv2 = itemView.findViewById(R.id.textView2);
            tv3 = itemView.findViewById(R.id.textView3);
            tvCategory = itemView.findViewById(R.id.tvCategory);
            tvUrgently = itemView.findViewById(R.id.tvUrgently);
            tvDates = itemView.findViewById(R.id.tvDates);
            tvDaysSince = itemView.findViewById(R.id.tvDaysSince);
            cbIsLearning = itemView.findViewById(R.id.cbIsLearning);
            cbIsGeneralToDo = itemView.findViewById(R.id.cbIsGeneralToDo);
            cbIsTodayTask = itemView.findViewById(R.id.cbIsTodayTask);
            cbIsToBuy = itemView.findViewById(R.id.cbIsToBuy);
            cbIsWeekly = itemView.findViewById(R.id.cbIsWeekly);
            cbIsMonthly = itemView.findViewById(R.id.cbIsMonthly);
            tvHistoryDate = itemView.findViewById(R.id.tvHistoryDate);

            section1 = itemView.findViewById(R.id.section1);
            section2 = itemView.findViewById(R.id.section2);
            section3 = itemView.findViewById(R.id.section3);
            section4 = itemView.findViewById(R.id.section4);

            NotesUiHelper.anchorScalePivotLeftCenter(cbIsLearning);
            NotesUiHelper.anchorScalePivotLeftCenter(cbIsGeneralToDo);
            NotesUiHelper.anchorScalePivotLeftCenter(cbIsTodayTask);
            NotesUiHelper.anchorScalePivotLeftCenter(cbIsToBuy);
            NotesUiHelper.anchorScalePivotLeftCenter(cbIsWeekly);
            NotesUiHelper.anchorScalePivotLeftCenter(cbIsMonthly);
        }
    }

    private List<Note> noteList;
    private List<Note> originalList;
    private OnItemClickListener listener;

    private boolean hideSection1 = false;
    private boolean hideSection2 = false;
    private boolean hideSection3 = false;
    private boolean hideSection4 = false;

    private int sortCriteria = SORT_NONE;

    // Cached active filters so resetting sort to SORT_NONE restores original order cleanly
    private String lastTitle = "";
    private String lastSubtitle = "";
    private String lastMainCategory = "All Categories";
    private String lastSubcategory = "All Subcategories";
    private boolean lastShowLearningOnly = false;
    private boolean lastShowGeneralOnly = false;
    private boolean lastShowTodayOnly = false;
    private boolean lastShowToBuyOnly = false;
    private boolean lastShowWeeklyOnly = false;
    private boolean lastShowMonthlyOnly = false;
    private String lastUrgency = "All Urgencies";
    private String lastStatusFilter = "ALL";
    private Set<String> lastSelectedDates = null;
    private boolean isHistoryMode = false;
    private Context appContext;

    private NotesUiHelper.ItemSizeSnapshot uiSizeSnapshot;
    private long uiSizeVersion = 1L;

    public MyAdapter() {
        this((Context) null, false);
    }

    public MyAdapter(boolean isHistoryMode) {
        this((Context) null, isHistoryMode);
    }

    public MyAdapter(Context context) {
        this(context, false);
    }

    public MyAdapter(Context context, boolean isHistoryMode) {
        if (context != null) {
            this.appContext = context.getApplicationContext();
        }
        this.isHistoryMode = isHistoryMode;
        this.noteList = new ArrayList<>();
        this.originalList = new ArrayList<>();
    }

    public void refreshUiSizes(Context context) {
        if (context == null) return;
        this.appContext = context.getApplicationContext();
        uiSizeVersion++;
        uiSizeSnapshot = new NotesUiHelper.ItemSizeSnapshot(context, uiSizeVersion);
        notifyDataSetChanged();
    }

    public List<Note> getOriginalList() {
        return originalList;
    }

    public void setOnItemClickListener(OnItemClickListener listener) {
        this.listener = listener;
    }

    public void setSectionVisibilities(boolean hideS1, boolean hideS2, boolean hideS3, boolean hideS4) {
        this.hideSection1 = hideS1;
        this.hideSection2 = hideS2;
        this.hideSection3 = hideS3;
        this.hideSection4 = hideS4;
        notifyDataSetChanged();
    }

    public void setSortCriteria(int criteria) {
        this.sortCriteria = criteria;
        if (criteria == SORT_NONE) {
            filter(lastTitle, lastSubtitle, lastMainCategory, lastSubcategory, lastUrgency,
                    lastShowLearningOnly, lastShowGeneralOnly, lastShowTodayOnly, lastShowToBuyOnly,
                    lastShowWeeklyOnly, lastShowMonthlyOnly,
                    lastStatusFilter, lastSelectedDates);
        } else {
            applySort();
            notifyDataSetChanged();
        }
    }

    public void setNotes(List<Note> notes) {
        this.originalList.clear();
        this.noteList.clear();
        if (notes != null) {
            this.originalList.addAll(notes);
            this.noteList.addAll(notes);
        }
        applySort();
        notifyDataSetChanged();
    }

    public void addItem(Note note) {
        noteList.add(note);
        originalList.add(note);
        applySort();
        notifyItemInserted(noteList.indexOf(note));
    }

    public void setItem(int position, Note note) {
        if (position >= 0 && position < noteList.size()) {
            Note oldNote = noteList.get(position);
            int origIdx = originalList.indexOf(oldNote);
            if (origIdx != -1) originalList.set(origIdx, note);
            noteList.set(position, note);
            applySort();
            notifyDataSetChanged();
        }
    }

    public void deleteItem(int position) {
        if (position >= 0 && position < noteList.size()) {
            Note note = noteList.get(position);
            originalList.remove(note);
            noteList.remove(position);
            notifyItemRemoved(position);
            notifyItemRangeChanged(position, noteList.size());
        }
    }

    private void applySort() {
        if (sortCriteria == SORT_NONE || noteList.size() <= 1) return;

        final Map<Note, Long> dateCache;
        if (sortCriteria == SORT_DATE_NEWEST || sortCriteria == SORT_DATE_OLDEST) {
            dateCache = new IdentityHashMap<>(noteList.size());
            for (Note n : noteList) {
                dateCache.put(n, parseNoteDateMillis(n.getDateCreated()));
            }
        } else {
            dateCache = null;
        }

        Collections.sort(noteList, (n1, n2) -> {
            switch (sortCriteria) {
                case SORT_DATE_NEWEST:
                    return compareByDate(n1, n2, dateCache.get(n1), dateCache.get(n2), false);
                case SORT_DATE_OLDEST:
                    return compareByDate(n1, n2, dateCache.get(n1), dateCache.get(n2), true);
                case SORT_CATEGORY_DESC:
                    return compareByCategory(n1, n2, false);
                case SORT_CATEGORY_ASC:
                    return compareByCategory(n1, n2, true);
                case SORT_URGENCY_HIGH:
                    return Integer.compare(getUrgencyWeight(n2), getUrgencyWeight(n1));
                case SORT_URGENCY_LOW:
                    return Integer.compare(getUrgencyWeight(n1), getUrgencyWeight(n2));
                default:
                    return 0;
            }
        });
    }

    private int compareByDate(Note n1, Note n2, Long t1, Long t2, boolean ascending) {
        if (t1 == null && t2 == null) {
            return ascending ? Long.compare(n1.getId(), n2.getId()) : Long.compare(n2.getId(), n1.getId());
        }
        if (t1 == null) return 1;
        if (t2 == null) return -1;

        int cmp = ascending ? Long.compare(t1, t2) : Long.compare(t2, t1);
        if (cmp != 0) return cmp;
        return ascending ? Long.compare(n1.getId(), n2.getId()) : Long.compare(n2.getId(), n1.getId());
    }

    private int compareByCategory(Note n1, Note n2, boolean ascending) {
        int mainOrder1 = NoteCategoryData.getMainCategoryOrder(n1.getNoteCategory());
        int mainOrder2 = NoteCategoryData.getMainCategoryOrder(n2.getNoteCategory());

        // Keep notes without any category at the bottom in both Ascending and Descending
        if (mainOrder1 == -1 && mainOrder2 == -1) return 0;
        if (mainOrder1 == -1) return 1;
        if (mainOrder2 == -1) return -1;

        if (mainOrder1 != mainOrder2) {
            return ascending ? Integer.compare(mainOrder1, mainOrder2) : Integer.compare(mainOrder2, mainOrder1);
        }

        // If both belong to unknown categories outside the 1..16 list, compare names alphabetically
        int unknownOrder = NoteCategoryData.CATEGORY_MAP.size();
        if (mainOrder1 == unknownOrder) {
            String c1 = n1.getNoteCategory() != null ? n1.getNoteCategory().trim() : "";
            String c2 = n2.getNoteCategory() != null ? n2.getNoteCategory().trim() : "";
            int cmp = ascending ? c1.compareToIgnoreCase(c2) : c2.compareToIgnoreCase(c1);
            if (cmp != 0) return cmp;
        }

        // Same main category -> compare by subcategory order (e.g., 1.1 -> 1.6)
        int subOrder1 = NoteCategoryData.getSubcategoryOrder(n1.getNoteCategory(), n1.getNoteSubcategory());
        int subOrder2 = NoteCategoryData.getSubcategoryOrder(n2.getNoteCategory(), n2.getNoteSubcategory());

        if (subOrder1 != subOrder2) {
            return ascending ? Integer.compare(subOrder1, subOrder2) : Integer.compare(subOrder2, subOrder1);
        }

        String s1 = n1.getNoteSubcategory() != null ? n1.getNoteSubcategory().trim() : "";
        String s2 = n2.getNoteSubcategory() != null ? n2.getNoteSubcategory().trim() : "";
        return ascending ? s1.compareToIgnoreCase(s2) : s2.compareToIgnoreCase(s1);
    }

    private int getUrgencyWeight(Note note) {
        if (note == null || note.getNoteUrgently() == null) return 0;
        String raw = note.getNoteUrgently().trim();
        if (appContext != null) {
            NoteUrgencyOption direct = AppSettings.findUrgencyOptionByLabel(appContext, raw);
            if (direct != null) {
                return direct.getPriorityWeight();
            }
            String normalized = Note.normalizeRawUrgency(raw, appContext);
            NoteUrgencyOption opt = AppSettings.findUrgencyOptionByLabel(appContext, normalized);
            if (opt != null) {
                return opt.getPriorityWeight();
            }
        }
        String urgency = raw.toLowerCase(Locale.ROOT);
        switch (urgency) {
            case "asap":
                return 60;
            case "1":
            case "true":
                return 55;
            case "day task":
                return 50;
            case "week to done":
                return 40;
            case "to end of month":
                return 30;
            case "optional":
                return 20;
            case "no urgent scale":
            case "0":
            case "false":
            case "none":
            case "null":
            case "-":
            case "":
                return 0;
            default:
                return 10;
        }
    }

    public void filter(String subtitle, String selectedMainCategory, String selectedSubcategory,
                       boolean showLearningOnly, boolean showGeneralOnly, boolean showTodayOnly, boolean showToBuyOnly) {
        filter("", subtitle, selectedMainCategory, selectedSubcategory, showLearningOnly, showGeneralOnly, showTodayOnly, showToBuyOnly, false, false, "ALL", null);
    }

    public void filter(String subtitle, String selectedMainCategory, String selectedSubcategory,
                       boolean showLearningOnly, boolean showGeneralOnly, boolean showTodayOnly, boolean showToBuyOnly,
                       Set<String> selectedDates) {
        filter("", subtitle, selectedMainCategory, selectedSubcategory, showLearningOnly, showGeneralOnly, showTodayOnly, showToBuyOnly, false, false, "ALL", selectedDates);
    }

    public void filter(String subtitle, String selectedMainCategory, String selectedSubcategory,
                       boolean showLearningOnly, boolean showGeneralOnly, boolean showTodayOnly, boolean showToBuyOnly,
                       String statusFilter) {
        filter("", subtitle, selectedMainCategory, selectedSubcategory, showLearningOnly, showGeneralOnly, showTodayOnly, showToBuyOnly, false, false, statusFilter, null);
    }

    public void filter(String subtitle, String selectedMainCategory, String selectedSubcategory,
                       boolean showLearningOnly, boolean showGeneralOnly, boolean showTodayOnly, boolean showToBuyOnly,
                       String statusFilter, Set<String> selectedDates) {
        filter("", subtitle, selectedMainCategory, selectedSubcategory, showLearningOnly, showGeneralOnly, showTodayOnly, showToBuyOnly, false, false, statusFilter, selectedDates);
    }

    public void filter(String title, String subtitle, String selectedMainCategory, String selectedSubcategory,
                       boolean showLearningOnly, boolean showGeneralOnly, boolean showTodayOnly, boolean showToBuyOnly) {
        filter(title, subtitle, selectedMainCategory, selectedSubcategory, showLearningOnly, showGeneralOnly, showTodayOnly, showToBuyOnly, false, false, "ALL", null);
    }

    public void filter(String title, String subtitle, String selectedMainCategory, String selectedSubcategory,
                       boolean showLearningOnly, boolean showGeneralOnly, boolean showTodayOnly, boolean showToBuyOnly,
                       Set<String> selectedDates) {
        filter(title, subtitle, selectedMainCategory, selectedSubcategory, showLearningOnly, showGeneralOnly, showTodayOnly, showToBuyOnly, false, false, "ALL", selectedDates);
    }

    public void filter(String title, String subtitle, String selectedMainCategory, String selectedSubcategory,
                       boolean showLearningOnly, boolean showGeneralOnly, boolean showTodayOnly, boolean showToBuyOnly,
                       String statusFilter) {
        filter(title, subtitle, selectedMainCategory, selectedSubcategory, showLearningOnly, showGeneralOnly, showTodayOnly, showToBuyOnly, false, false, statusFilter, null);
    }

    public void filter(String title, String subtitle, String selectedMainCategory, String selectedSubcategory,
                       boolean showLearningOnly, boolean showGeneralOnly, boolean showTodayOnly, boolean showToBuyOnly,
                       String statusFilter, Set<String> selectedDates) {
        filter(title, subtitle, selectedMainCategory, selectedSubcategory, showLearningOnly, showGeneralOnly, showTodayOnly, showToBuyOnly, false, false, statusFilter, selectedDates);
    }

    public void filter(String title, String subtitle, String selectedMainCategory, String selectedSubcategory,
                       boolean showLearningOnly, boolean showGeneralOnly, boolean showTodayOnly, boolean showToBuyOnly,
                       boolean showWeeklyOnly, boolean showMonthlyOnly,
                       Set<String> selectedDates) {
        filter(title, subtitle, selectedMainCategory, selectedSubcategory, showLearningOnly, showGeneralOnly, showTodayOnly, showToBuyOnly, showWeeklyOnly, showMonthlyOnly, "ALL", selectedDates);
    }

    public void filter(String title, String subtitle, String selectedMainCategory, String selectedSubcategory,
                       boolean showLearningOnly, boolean showGeneralOnly, boolean showTodayOnly, boolean showToBuyOnly,
                       boolean showWeeklyOnly, boolean showMonthlyOnly,
                       String statusFilter) {
        filter(title, subtitle, selectedMainCategory, selectedSubcategory, showLearningOnly, showGeneralOnly, showTodayOnly, showToBuyOnly, showWeeklyOnly, showMonthlyOnly, statusFilter, null);
    }

    public void filter(String title, String subtitle, String selectedMainCategory, String selectedSubcategory,
                       boolean showLearningOnly, boolean showGeneralOnly, boolean showTodayOnly, boolean showToBuyOnly,
                       boolean showWeeklyOnly, boolean showMonthlyOnly,
                       String statusFilter, Set<String> selectedDates) {
        filter(title, subtitle, selectedMainCategory, selectedSubcategory, "All Urgencies",
                showLearningOnly, showGeneralOnly, showTodayOnly, showToBuyOnly,
                showWeeklyOnly, showMonthlyOnly, statusFilter, selectedDates);
    }

    public void filter(String title, String subtitle, String selectedMainCategory, String selectedSubcategory,
                       String selectedUrgency,
                       boolean showLearningOnly, boolean showGeneralOnly, boolean showTodayOnly, boolean showToBuyOnly,
                       boolean showWeeklyOnly, boolean showMonthlyOnly,
                       Set<String> selectedDates) {
        filter(title, subtitle, selectedMainCategory, selectedSubcategory, selectedUrgency,
                showLearningOnly, showGeneralOnly, showTodayOnly, showToBuyOnly,
                showWeeklyOnly, showMonthlyOnly, "ALL", selectedDates);
    }

    public void filter(String title, String subtitle, String selectedMainCategory, String selectedSubcategory,
                       String selectedUrgency,
                       boolean showLearningOnly, boolean showGeneralOnly, boolean showTodayOnly, boolean showToBuyOnly,
                       boolean showWeeklyOnly, boolean showMonthlyOnly,
                       String statusFilter) {
        filter(title, subtitle, selectedMainCategory, selectedSubcategory, selectedUrgency,
                showLearningOnly, showGeneralOnly, showTodayOnly, showToBuyOnly,
                showWeeklyOnly, showMonthlyOnly, statusFilter, null);
    }

    public void filter(String title, String subtitle, String selectedMainCategory, String selectedSubcategory,
                       String selectedUrgency,
                       boolean showLearningOnly, boolean showGeneralOnly, boolean showTodayOnly, boolean showToBuyOnly,
                       boolean showWeeklyOnly, boolean showMonthlyOnly,
                       String statusFilter, Set<String> selectedDates) {
        this.lastTitle = title;
        this.lastSubtitle = subtitle;
        this.lastMainCategory = selectedMainCategory;
        this.lastSubcategory = selectedSubcategory;
        this.lastUrgency = (selectedUrgency != null && !selectedUrgency.trim().isEmpty()) ? selectedUrgency : "All Urgencies";
        this.lastShowLearningOnly = showLearningOnly;
        this.lastShowGeneralOnly = showGeneralOnly;
        this.lastShowTodayOnly = showTodayOnly;
        this.lastShowToBuyOnly = showToBuyOnly;
        this.lastShowWeeklyOnly = showWeeklyOnly;
        this.lastShowMonthlyOnly = showMonthlyOnly;
        this.lastStatusFilter = statusFilter;
        this.lastSelectedDates = (selectedDates != null) ? new HashSet<>(selectedDates) : null;

        noteList.clear();
        String qTitle = (title != null) ? title.toLowerCase().trim() : "";
        String qSub = (subtitle != null) ? subtitle.toLowerCase().trim() : "";
        boolean isAllCategories = (selectedMainCategory == null || selectedMainCategory.equals("All Categories"));
        boolean isAllSubcategories = (selectedSubcategory == null || selectedSubcategory.equals("All Subcategories"));
        boolean isAllUrgencies = (selectedUrgency == null || selectedUrgency.trim().isEmpty()
                || "All Urgencies".equalsIgnoreCase(selectedUrgency.trim()));

        boolean hasDateFilter = (selectedDates != null && !selectedDates.isEmpty());

        for (Note note : originalList) {
            boolean matchTitle = qTitle.isEmpty() || (note.getNoteTitle() != null && note.getNoteTitle().toLowerCase().contains(qTitle));
            boolean matchSub = qSub.isEmpty() || (note.getNoteSubtitle() != null && note.getNoteSubtitle().toLowerCase().contains(qSub));

            boolean matchCat = true;
            if (!isAllCategories) {
                matchCat = note.getNoteCategory() != null && note.getNoteCategory().equalsIgnoreCase(selectedMainCategory.trim());
                if (matchCat && !isAllSubcategories) {
                    matchCat = note.getNoteSubcategory() != null && note.getNoteSubcategory().equalsIgnoreCase(selectedSubcategory.trim());
                }
            }

            boolean matchUrgency = true;
            if (!isAllUrgencies) {
                String noteUrg = Note.normalizeRawUrgency(note.getNoteUrgently(), appContext);
                matchUrgency = noteUrg != null && noteUrg.equalsIgnoreCase(selectedUrgency.trim());
            }

            boolean matchLearning = !showLearningOnly || note.isLearning();
            boolean matchGeneral = !showGeneralOnly || note.isGeneralToDo();
            boolean matchToday = !showTodayOnly || note.isTodayTask();
            boolean matchToBuy = !showToBuyOnly || note.isToBuyTask();
            boolean matchWeekly = !showWeeklyOnly || note.isWeeklyTask();
            boolean matchMonthly = !showMonthlyOnly || note.isMonthlyTask();

            boolean matchStatus = true;
            if ("DONE".equalsIgnoreCase(statusFilter)) {
                matchStatus = note.isDone();
            } else if ("DELETED".equalsIgnoreCase(statusFilter)) {
                matchStatus = note.isDeleted();
            }

            boolean matchDate = true;
            if (hasDateFilter) {
                String created = note.getDateCreated();
                if (created != null && created.length() >= 10) {
                    created = created.substring(0, 10);
                }
                matchDate = (created != null && selectedDates.contains(created));
            }

            if (matchTitle && matchSub && matchCat && matchUrgency && matchLearning && matchGeneral
                    && matchToday && matchToBuy && matchWeekly && matchMonthly
                    && matchStatus && matchDate) {
                noteList.add(note);
            }
        }
        applySort();
        notifyDataSetChanged();
    }

    @NonNull
    @Override
    public MyViewHolder onCreateViewHolder(@NonNull ViewGroup parent, int viewType) {
        if (this.appContext == null) {
            this.appContext = parent.getContext().getApplicationContext();
        }
        View view = LayoutInflater.from(parent.getContext()).inflate(R.layout.item_layout, parent, false);
        return new MyViewHolder(view);
    }

    @Override
    public void onBindViewHolder(@NonNull MyViewHolder holder, int position) {
        Note currentItem = noteList.get(position);
        Context context = holder.itemView.getContext();

        if (uiSizeSnapshot == null) {
            uiSizeSnapshot = new NotesUiHelper.ItemSizeSnapshot(context, uiSizeVersion);
        }
        if (holder.appliedUiVersion != uiSizeSnapshot.version) {
            NotesUiHelper.applyItemCardSizes(holder, uiSizeSnapshot);
        }

        // 1. Apply category background color (falls back to configurable Default Note Card BG)
        int bgColor = AppSettings.getNoteCategoryColor(context, currentItem.getNoteCategory());
        holder.itemView.setBackgroundColor(bgColor);

        // 2. Check if background is dark to keep dark text readable on dark category backgrounds
        double darkness = 1 - (0.299 * Color.red(bgColor) + 0.587 * Color.green(bgColor) + 0.114 * Color.blue(bgColor)) / 255.0;
        boolean isDarkBg = darkness > 0.5;

        int indexColor = ThemeHelper.ensureContrastOnNoteBg(
                AppSettings.getAppColorByKey(context, AppColorConfig.KEY_NOTE_INDEX_TEXT), isDarkBg);
        int titleColor = ThemeHelper.ensureContrastOnNoteBg(
                AppSettings.getAppColorByKey(context, AppColorConfig.KEY_NOTE_TITLE_TEXT), isDarkBg);
        int subtitleColor = ThemeHelper.ensureContrastOnNoteBg(
                AppSettings.getAppColorByKey(context, AppColorConfig.KEY_NOTE_SUBTITLE_TEXT), isDarkBg);
        int descColor = ThemeHelper.ensureContrastOnNoteBg(
                AppSettings.getAppColorByKey(context, AppColorConfig.KEY_NOTE_DESC_TEXT), isDarkBg);
        int catColor = ThemeHelper.ensureContrastOnNoteBg(
                AppSettings.getAppColorByKey(context, AppColorConfig.KEY_NOTE_CAT_TEXT), isDarkBg);
        int urgColor = ThemeHelper.ensureContrastOnNoteBg(
                AppSettings.getAppColorByKey(context, AppColorConfig.KEY_NOTE_URG_TEXT), isDarkBg);
        int datesColor = ThemeHelper.ensureContrastOnNoteBg(
                AppSettings.getAppColorByKey(context, AppColorConfig.KEY_NOTE_DATES_TEXT), isDarkBg);
        int daysSinceColor = ThemeHelper.ensureContrastOnNoteBg(
                AppSettings.getAppColorByKey(context, AppColorConfig.KEY_NOTE_DAYS_SINCE_TEXT), isDarkBg);
        int doneColor = ThemeHelper.ensureContrastOnNoteBg(
                AppSettings.getAppColorByKey(context, AppColorConfig.KEY_NOTE_DONE_TEXT), isDarkBg);
        int deletedColor = ThemeHelper.ensureContrastOnNoteBg(
                AppSettings.getAppColorByKey(context, AppColorConfig.KEY_NOTE_DELETED_TEXT), isDarkBg);
        int cbTint = ThemeHelper.ensureContrastOnNoteBg(
                AppSettings.getAppColorByKey(context, AppColorConfig.KEY_NOTES_CHECKBOX_TINT), isDarkBg);

        // Display the database ID from Azure SQL (id column)
        if (holder.tvNoteIndex != null) {
            holder.tvNoteIndex.setText("#" + currentItem.getId());
            holder.tvNoteIndex.setTextColor(indexColor);
        }

        holder.section1.setVisibility(hideSection1 ? View.GONE : View.VISIBLE);
        holder.section2.setVisibility(hideSection2 ? View.GONE : View.VISIBLE);
        holder.section3.setVisibility(hideSection3 ? View.GONE : View.VISIBLE);
        holder.section4.setVisibility(hideSection4 ? View.GONE : View.VISIBLE);

        String titlePrefix = "";
        holder.tv1.setPaintFlags(holder.tv1.getPaintFlags() & (~Paint.STRIKE_THRU_TEXT_FLAG));
        holder.tv1.setTextColor(titleColor);

        if (currentItem.isDeleted()) {
            titlePrefix = "[DELETED] ";
            holder.tv1.setTextColor(deletedColor);
            holder.tv1.setPaintFlags(holder.tv1.getPaintFlags() | Paint.STRIKE_THRU_TEXT_FLAG);
        } else if (currentItem.isDone()) {
            titlePrefix = "[DONE ✓] ";
            holder.tv1.setTextColor(doneColor);
        }

        String title = currentItem.getNoteTitle() != null ? currentItem.getNoteTitle().trim() : "";
        if (titlePrefix.isEmpty() && title.isEmpty()) {
            holder.tv1.setVisibility(View.GONE);
        } else {
            holder.tv1.setVisibility(View.VISIBLE);
            holder.tv1.setText(titlePrefix + title);
        }

        String subtitle = currentItem.getNoteSubtitle() != null ? currentItem.getNoteSubtitle().trim() : "";
        if (subtitle.isEmpty()) {
            holder.tv2.setVisibility(View.GONE);
        } else {
            holder.tv2.setVisibility(View.VISIBLE);
            holder.tv2.setText(subtitle);
            holder.tv2.setTextColor(subtitleColor);
        }

        String description = currentItem.getNoteDescription() != null ? currentItem.getNoteDescription().trim() : "";
        if (description.isEmpty()) {
            holder.tv3.setVisibility(View.GONE);
        } else {
            holder.tv3.setVisibility(View.VISIBLE);
            holder.tv3.setText(description);
            holder.tv3.setTextColor(descColor);
        }

        String catDisplay = (currentItem.getNoteCategory() != null && !currentItem.getNoteCategory().isEmpty())
                ? currentItem.getNoteCategory() : "-";
        if (currentItem.getNoteSubcategory() != null && !currentItem.getNoteSubcategory().trim().isEmpty()) {
            catDisplay += " / " + currentItem.getNoteSubcategory();
        }
        holder.tvCategory.setText("Category: " + catDisplay);
        holder.tvCategory.setTextColor(catColor);

        String displayUrgency = Note.normalizeRawUrgency(currentItem.getNoteUrgently(), context);
        holder.tvUrgently.setText("Urgently: " + displayUrgency);
        NoteUrgencyOption urgOption = AppSettings.findUrgencyOptionByLabel(context, displayUrgency);
        if (urgOption != null && urgOption.hasCustomColor()) {
            int customUrgColor = urgOption.parseColorOrFallback(urgColor);
            holder.tvUrgently.setTextColor(ThemeHelper.ensureContrastOnNoteBg(customUrgColor, isDarkBg));
        } else {
            holder.tvUrgently.setTextColor(urgColor);
        }

        holder.cbIsLearning.setChecked(currentItem.isLearning());
        holder.cbIsGeneralToDo.setChecked(currentItem.isGeneralToDo());
        holder.cbIsTodayTask.setChecked(currentItem.isTodayTask());
        holder.cbIsToBuy.setChecked(currentItem.isToBuyTask());
        holder.cbIsWeekly.setChecked(currentItem.isWeeklyTask());
        holder.cbIsMonthly.setChecked(currentItem.isMonthlyTask());

        ThemeHelper.applyCheckBoxColors(holder.cbIsLearning, titleColor, cbTint);
        ThemeHelper.applyCheckBoxColors(holder.cbIsGeneralToDo, titleColor, cbTint);
        ThemeHelper.applyCheckBoxColors(holder.cbIsTodayTask, titleColor, cbTint);
        ThemeHelper.applyCheckBoxColors(holder.cbIsToBuy, titleColor, cbTint);
        ThemeHelper.applyCheckBoxColors(holder.cbIsWeekly, titleColor, cbTint);
        ThemeHelper.applyCheckBoxColors(holder.cbIsMonthly, titleColor, cbTint);

        String createdDate = formatNoteDate(currentItem.getDateCreated(), "-");
        String deadlineDate = formatNoteDate(currentItem.getDateDeadline(), "None");

        if (deadlineDate == null || deadlineDate.trim().isEmpty() || "None".equalsIgnoreCase(deadlineDate.trim())) {
            holder.tvDates.setText("Created: " + createdDate);
        } else {
            holder.tvDates.setText("Created: " + createdDate + " | Deadline: " + deadlineDate);
        }

        holder.tvDates.setTextColor(datesColor);

        holder.tvDaysSince.setText(currentItem.getDaysSinceCreation() + " days since create");
        holder.tvDaysSince.setTextColor(daysSinceColor);

        if (holder.tvHistoryDate != null) {
            if (isHistoryMode) {
                if (currentItem.isDeleted()) {
                    holder.tvHistoryDate.setVisibility(View.VISIBLE);
                    String deletedDate = formatNoteDate(currentItem.getDateDeleted(), "Unknown");
                    holder.tvHistoryDate.setText("Deleted: " + deletedDate);
                    holder.tvHistoryDate.setTextColor(deletedColor);
                } else if (currentItem.isDone()) {
                    holder.tvHistoryDate.setVisibility(View.VISIBLE);
                    String completedDate = formatNoteDate(currentItem.getDateCompleted(), "Unknown");
                    holder.tvHistoryDate.setText("Completed: " + completedDate);
                    holder.tvHistoryDate.setTextColor(doneColor);
                } else {
                    holder.tvHistoryDate.setVisibility(View.GONE);
                }
            } else {
                // Never show done/deleted dates in active Notes screen
                holder.tvHistoryDate.setVisibility(View.GONE);
            }
        }

        holder.itemView.setOnClickListener(v -> {
            int pos = holder.getAdapterPosition();
            if (listener != null && pos != RecyclerView.NO_POSITION) listener.onItemClick(pos, noteList.get(pos));
        });
    }

    @Override
    public int getItemCount() {
        return noteList.size();
    }

    public void clearAll() {
        this.noteList.clear();
        this.originalList.clear();
        notifyDataSetChanged();
    }

    private static String normalizeDateFractionalSeconds(String trimmedDate) {
        Matcher fracMatcher = FRACTIONAL_SECONDS_PATTERN.matcher(trimmedDate);
        if (!fracMatcher.find()) {
            return trimmedDate;
        }
        String digits = fracMatcher.group(1).substring(1);
        if (digits.length() > 3) {
            digits = digits.substring(0, 3);
        } else {
            StringBuilder sb = new StringBuilder(digits);
            while (sb.length() < 3) {
                sb.append('0');
            }
            digits = sb.toString();
        }
        return trimmedDate.substring(0, fracMatcher.start()) + "." + digits + trimmedDate.substring(fracMatcher.end());
    }

    private Long parseNoteDateMillis(String rawDate) {
        if (rawDate == null || rawDate.trim().isEmpty()
                || "null".equalsIgnoreCase(rawDate.trim())
                || "none".equalsIgnoreCase(rawDate.trim())) {
            return null;
        }

        String normalized = normalizeDateFractionalSeconds(rawDate.trim());
        for (String pattern : INPUT_DATE_PATTERNS) {
            try {
                SimpleDateFormat inputFormat = new SimpleDateFormat(pattern, Locale.US);
                if (pattern.endsWith("'Z'")) {
                    inputFormat.setTimeZone(TimeZone.getTimeZone("UTC"));
                }
                Date parsed = inputFormat.parse(normalized);
                if (parsed != null) {
                    return parsed.getTime();
                }
            } catch (ParseException ignored) {
            }
        }
        return null;
    }

    public static String formatNoteDate(String rawDate, String emptyFallback) {
        if (rawDate == null || rawDate.trim().isEmpty()
                || "null".equalsIgnoreCase(rawDate.trim())
                || "none".equalsIgnoreCase(rawDate.trim())
                || "unknown".equalsIgnoreCase(rawDate.trim())) {
            return emptyFallback;
        }

        String trimmed = rawDate.trim();
        String normalized = normalizeDateFractionalSeconds(trimmed);

        // Outputs e.g.: 12-11-2026 (Thursday) 19:25
        SimpleDateFormat outputFormat = new SimpleDateFormat("dd-MM-yyyy EEEE HH:mm", Locale.getDefault());

        for (String pattern : INPUT_DATE_PATTERNS) {
            try {
                SimpleDateFormat inputFormat = new SimpleDateFormat(pattern, Locale.US);
                if (pattern.endsWith("'Z'")) {
                    inputFormat.setTimeZone(TimeZone.getTimeZone("UTC"));
                }
                Date parsed = inputFormat.parse(normalized);
                if (parsed != null) {
                    return outputFormat.format(parsed);
                }
            } catch (ParseException ignored) {
            }
        }

        return trimmed.length() >= 16 ? trimmed.substring(0, 16).replace("T", " ") : trimmed;
    }
}