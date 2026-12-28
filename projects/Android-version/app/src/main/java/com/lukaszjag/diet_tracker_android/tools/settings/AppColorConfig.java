package com.lukaszjag.diet_tracker_android.tools.settings;

import android.content.Context;
import android.graphics.Color;

import androidx.core.content.ContextCompat;

import com.lukaszjag.diet_tracker_android.R;

import java.util.Arrays;
import java.util.Collections;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

public class AppColorConfig {

    public static class ColorSpec {
        public final String key;
        public final int colorResId;
        public final int fallbackColor;
        public final String group;
        public final String label;

        public ColorSpec(String key, int colorResId, int fallbackColor, String group, String label) {
            this.key = key;
            this.colorResId = colorResId;
            this.fallbackColor = fallbackColor;
            this.group = group;
            this.label = label;
        }
    }

    // Global Theme
    public static final String KEY_BUTTON_BG = AppSettings.KEY_BUTTON_BG_COLOR;
    public static final String KEY_SCREEN_BG = "app_color_screen_bg";
    public static final String KEY_CARD_BG = "app_color_card_bg";
    public static final String KEY_HEADER_BG = "app_color_header_bg";
    public static final String KEY_HEADER_TEXT = "app_color_header_text";
    public static final String KEY_PRIMARY_TEXT = "app_color_primary_text";
    public static final String KEY_SECONDARY_TEXT = "app_color_secondary_text";
    public static final String KEY_ACCENT = "app_color_accent";
    public static final String KEY_DIVIDER = "app_color_divider";
    public static final String KEY_BTN_DONE = "app_color_btn_done";
    public static final String KEY_BTN_DELETE = "app_color_btn_delete";

    // Notes & Filter Bar
    public static final String KEY_NOTES_FILTER_BG = "app_color_notes_filter_bg";
    public static final String KEY_NOTES_COUNT_TEXT = "app_color_notes_count_text";
    public static final String KEY_NOTES_CHECKBOX_TINT = "app_color_notes_checkbox_tint";
    public static final String KEY_NOTE_DEFAULT_BG = "app_color_note_default_bg";
    public static final String KEY_NOTE_INDEX_TEXT = "app_color_note_index_text";
    public static final String KEY_NOTE_TITLE_TEXT = "app_color_note_title_text";
    public static final String KEY_NOTE_SUBTITLE_TEXT = "app_color_note_subtitle_text";
    public static final String KEY_NOTE_DESC_TEXT = "app_color_note_desc_text";
    public static final String KEY_NOTE_CAT_TEXT = "app_color_note_cat_text";
    public static final String KEY_NOTE_URG_TEXT = "app_color_note_urg_text";
    public static final String KEY_NOTE_DATES_TEXT = "app_color_note_dates_text";
    public static final String KEY_NOTE_DAYS_SINCE_TEXT = "app_color_note_days_since_text";
    public static final String KEY_NOTE_DONE_TEXT = "app_color_note_done_text";
    public static final String KEY_NOTE_DELETED_TEXT = "app_color_note_deleted_text";

    // Notes Calendar
    public static final String KEY_CAL_HEATMAP = AppSettings.KEY_CALENDAR_HEATMAP_COLOR;
    public static final String KEY_CAL_BG = "app_color_cal_bg";
    public static final String KEY_CAL_EMPTY_DAY_BG = "app_color_cal_empty_day_bg";
    public static final String KEY_CAL_DAY_TEXT = "app_color_cal_day_text";
    public static final String KEY_CAL_SUNDAY_TEXT = "app_color_cal_sunday_text";
    public static final String KEY_CAL_SELECTED_BORDER = "app_color_cal_selected_border";
    public static final String KEY_CAL_CELL_BORDER = "app_color_cal_cell_border";

    // Diet & Macros
    public static final String KEY_DIET_SCREEN_BG = "app_color_diet_screen_bg";
    public static final String KEY_DIET_SUMMARY_BG = "app_color_diet_summary_bg";
    public static final String KEY_DIET_CARD_BG = "app_color_diet_card_bg";
    public static final String KEY_DIET_MACRO_BOX_BORDER = "app_color_diet_macro_box_border";
    public static final String KEY_MACRO_KCAL = "app_color_macro_kcal";
    public static final String KEY_MACRO_PROTEIN = "app_color_macro_protein";
    public static final String KEY_MACRO_FAT = "app_color_macro_fat";
    public static final String KEY_MACRO_CARBS = "app_color_macro_carbs";

    // Home Widget
    public static final String KEY_WIDGET_BG = AppSettings.KEY_WIDGET_BG_COLOR;
    public static final String KEY_WIDGET_ITEM_TITLE = "app_color_widget_item_title";
    public static final String KEY_WIDGET_ITEM_DETAILS = "app_color_widget_item_details";

    // Daily Stats & Timers
    public static final String KEY_TIMER_COLOR_LEARNING = "app_color_timer_learning";
    public static final String KEY_TIMER_COLOR_READING = "app_color_timer_reading";
    public static final String KEY_TIMER_COLOR_HOBBY = "app_color_timer_hobby";
    public static final String KEY_TIMER_COLOR_GAMING = "app_color_timer_gaming";

    public static final List<ColorSpec> SPECS = Collections.unmodifiableList(Arrays.asList(
            // 1. Global Theme
            new ColorSpec(KEY_BUTTON_BG, R.color.app_button_bg, Color.parseColor("#4253A6"),
                    "Global Theme", "App Buttons Background"),
            new ColorSpec(KEY_SCREEN_BG, R.color.app_screen_bg, Color.parseColor("#F5F5F5"),
                    "Global Theme", "Screen Background"),
            new ColorSpec(KEY_CARD_BG, R.color.app_card_bg, Color.parseColor("#FFFFFF"),
                    "Global Theme", "Cards & Panels Background"),
            new ColorSpec(KEY_HEADER_BG, R.color.app_header_bg, Color.parseColor("#4253A6"),
                    "Global Theme", "Toolbar / Header Background"),
            new ColorSpec(KEY_HEADER_TEXT, R.color.app_header_text, Color.parseColor("#FFFFFF"),
                    "Global Theme", "Toolbar / Header Text"),
            new ColorSpec(KEY_PRIMARY_TEXT, R.color.app_primary_text, Color.parseColor("#222222"),
                    "Global Theme", "Primary Text"),
            new ColorSpec(KEY_SECONDARY_TEXT, R.color.app_secondary_text, Color.parseColor("#555555"),
                    "Global Theme", "Secondary / Labels Text"),
            new ColorSpec(KEY_ACCENT, R.color.app_accent, Color.parseColor("#1565C0"),
                    "Global Theme", "Accent & Highlights"),
            new ColorSpec(KEY_DIVIDER, R.color.app_divider, Color.parseColor("#E0E0E0"),
                    "Global Theme", "Divider Lines"),
            new ColorSpec(KEY_BTN_DONE, R.color.app_btn_done, Color.parseColor("#2E7D32"),
                    "Global Theme", "Done / Confirm Button"),
            new ColorSpec(KEY_BTN_DELETE, R.color.app_btn_delete, Color.parseColor("#C62828"),
                    "Global Theme", "Delete / Danger Button"),

            // 2. Notes & Filter Bar
            new ColorSpec(KEY_NOTES_FILTER_BG, R.color.notes_filter_bg, Color.parseColor("#F5F5F5"),
                    "Notes & Filter Bar", "Filter Bar Background"),
            new ColorSpec(KEY_NOTES_COUNT_TEXT, R.color.notes_count_text, Color.parseColor("#1565C0"),
                    "Notes & Filter Bar", "Displayed Counter Text"),
            new ColorSpec(KEY_NOTES_CHECKBOX_TINT, R.color.notes_checkbox_tint, Color.parseColor("#4253A6"),
                    "Notes & Filter Bar", "CheckBox Box / Tick Tint"),
            new ColorSpec(KEY_NOTE_DEFAULT_BG, R.color.notes_default_card_bg, Color.parseColor("#EEEEEE"),
                    "Notes & Filter Bar", "Default Note Card BG"),
            new ColorSpec(KEY_NOTE_INDEX_TEXT, R.color.notes_index_text, Color.parseColor("#1565C0"),
                    "Notes & Filter Bar", "Note #ID Text"),
            new ColorSpec(KEY_NOTE_TITLE_TEXT, R.color.notes_title_text, Color.parseColor("#000000"),
                    "Notes & Filter Bar", "Note Title Text"),
            new ColorSpec(KEY_NOTE_SUBTITLE_TEXT, R.color.notes_subtitle_text, Color.parseColor("#555555"),
                    "Notes & Filter Bar", "Note Subtitle Text"),
            new ColorSpec(KEY_NOTE_DESC_TEXT, R.color.notes_desc_text, Color.parseColor("#888888"),
                    "Notes & Filter Bar", "Note Description Text"),
            new ColorSpec(KEY_NOTE_CAT_TEXT, R.color.notes_category_text, Color.parseColor("#2E7D32"),
                    "Notes & Filter Bar", "Category Label Text"),
            new ColorSpec(KEY_NOTE_URG_TEXT, R.color.notes_urgency_text, Color.parseColor("#C62828"),
                    "Notes & Filter Bar", "Urgency Label Text"),
            new ColorSpec(KEY_NOTE_DATES_TEXT, R.color.notes_dates_text, Color.parseColor("#666666"),
                    "Notes & Filter Bar", "Created / Deadline Text"),
            new ColorSpec(KEY_NOTE_DAYS_SINCE_TEXT, R.color.notes_days_since_text, Color.parseColor("#D32F2F"),
                    "Notes & Filter Bar", "Days Since Create Text"),
            new ColorSpec(KEY_NOTE_DONE_TEXT, R.color.notes_done_text, Color.parseColor("#2E7D32"),
                    "Notes & Filter Bar", "Done Status & Date Text"),
            new ColorSpec(KEY_NOTE_DELETED_TEXT, R.color.notes_deleted_text, Color.parseColor("#C62828"),
                    "Notes & Filter Bar", "Deleted Status & Date Text"),

            // 3. Notes Calendar
            new ColorSpec(KEY_CAL_HEATMAP, R.color.calendar_heatmap, Color.parseColor("#4CAF50"),
                    "Notes Calendar", "Heatmap Intensity Color"),
            new ColorSpec(KEY_CAL_BG, R.color.calendar_bg, Color.parseColor("#FFFFFF"),
                    "Notes Calendar", "Calendar Dialog Background"),
            new ColorSpec(KEY_CAL_EMPTY_DAY_BG, R.color.calendar_empty_day_bg, Color.parseColor("#FFFFFF"),
                    "Notes Calendar", "Empty Day Cell BG"),
            new ColorSpec(KEY_CAL_DAY_TEXT, R.color.calendar_day_text, Color.parseColor("#222222"),
                    "Notes Calendar", "Day Number Text"),
            new ColorSpec(KEY_CAL_SUNDAY_TEXT, R.color.calendar_sunday_text, Color.parseColor("#8B0000"),
                    "Notes Calendar", "Sunday Text Color"),
            new ColorSpec(KEY_CAL_SELECTED_BORDER, R.color.calendar_selected_border, Color.parseColor("#1565C0"),
                    "Notes Calendar", "Selected Day Border & ✓"),
            new ColorSpec(KEY_CAL_CELL_BORDER, R.color.calendar_cell_border, Color.parseColor("#E0E0E0"),
                    "Notes Calendar", "Day Cell Grid Border"),

            // 4. Diet & Macros
            new ColorSpec(KEY_DIET_SCREEN_BG, R.color.get_product_data_main_background, Color.parseColor("#FFFFFF"),
                    "Diet & Macros", "Diet Screen Background"),
            new ColorSpec(KEY_DIET_SUMMARY_BG, R.color.diet_summary_bg, Color.parseColor("#EEEEEE"),
                    "Diet & Macros", "Daily Summary / Preview BG"),
            new ColorSpec(KEY_DIET_CARD_BG, R.color.diet_card_bg, Color.parseColor("#EEEEEE"),
                    "Diet & Macros", "Meal / Product Card BG"),
            new ColorSpec(KEY_DIET_MACRO_BOX_BORDER, R.color.diet_macro_box_border, Color.parseColor("#000000"),
                    "Diet & Macros", "Product Macro Box Border"),
            new ColorSpec(KEY_MACRO_KCAL, R.color.diet_macro_kcal, Color.parseColor("#266278"),
                    "Diet & Macros", "Calories (kcal) Text"),
            new ColorSpec(KEY_MACRO_PROTEIN, R.color.diet_macro_protein, Color.parseColor("#8B0000"),
                    "Diet & Macros", "Protein Text"),
            new ColorSpec(KEY_MACRO_FAT, R.color.diet_macro_fat, Color.parseColor("#FF8C00"),
                    "Diet & Macros", "Fat Text"),
            new ColorSpec(KEY_MACRO_CARBS, R.color.diet_macro_carbs, Color.parseColor("#2E8B57"),
                    "Diet & Macros", "Carbs Text"),

            // 5. Home Widget
            new ColorSpec(KEY_WIDGET_BG, R.color.widget_bg_default, Color.parseColor("#FFFFFF"),
                    "Home Widget", "Widget Background"),
            new ColorSpec(KEY_WIDGET_ITEM_TITLE, R.color.widget_item_title, Color.parseColor("#222222"),
                    "Home Widget", "Widget Meal Title Text"),
            new ColorSpec(KEY_WIDGET_ITEM_DETAILS, R.color.widget_item_details, Color.parseColor("#666666"),
                    "Home Widget", "Widget Meal Details Text"),

            // 6. Daily Stats & Timers
            new ColorSpec(KEY_TIMER_COLOR_LEARNING, R.color.timer_color_learning, Color.parseColor("#4CAF50"),
                    "Daily Stats & Timers", "Learning Timer Color"),
            new ColorSpec(KEY_TIMER_COLOR_READING, R.color.timer_color_reading, Color.parseColor("#2196F3"),
                    "Daily Stats & Timers", "Reading books Timer Color"),
            new ColorSpec(KEY_TIMER_COLOR_HOBBY, R.color.timer_color_hobby, Color.parseColor("#FF9800"),
                    "Daily Stats & Timers", "Hobby Timer Color"),
            new ColorSpec(KEY_TIMER_COLOR_GAMING, R.color.timer_color_gaming, Color.parseColor("#9C27B0"),
                    "Daily Stats & Timers", "Gaming Timer Color")
    ));

    private static final Map<String, ColorSpec> SPEC_BY_KEY;

    static {
        Map<String, ColorSpec> map = new LinkedHashMap<>();
        for (ColorSpec spec : SPECS) {
            map.put(spec.key, spec);
        }
        SPEC_BY_KEY = Collections.unmodifiableMap(map);
    }

    public static ColorSpec findByKey(String key) {
        return SPEC_BY_KEY.get(key);
    }

    public static int getDefaultColor(Context context, ColorSpec spec) {
        if (spec == null) return Color.WHITE;
        if (context != null && spec.colorResId != 0) {
            try {
                return ContextCompat.getColor(context, spec.colorResId);
            } catch (Exception ignored) {}
        }
        return spec.fallbackColor;
    }

    public static Map<String, Integer> buildDarkThemePreset(boolean amoled) {
        Map<String, Integer> map = new LinkedHashMap<>();
        int screenBg = amoled ? Color.parseColor("#000000") : Color.parseColor("#121212");
        int cardBg = amoled ? Color.parseColor("#121212") : Color.parseColor("#1E1E1E");
        int filterBg = amoled ? Color.parseColor("#0D0D0D") : Color.parseColor("#1A1A1A");
        int noteBg = amoled ? Color.parseColor("#161616") : Color.parseColor("#242424");

        map.put(KEY_BUTTON_BG, Color.parseColor("#3B82F6"));
        map.put(KEY_SCREEN_BG, screenBg);
        map.put(KEY_CARD_BG, cardBg);
        map.put(KEY_HEADER_BG, amoled ? Color.parseColor("#111827") : Color.parseColor("#1F2937"));
        map.put(KEY_HEADER_TEXT, Color.parseColor("#FFFFFF"));
        map.put(KEY_PRIMARY_TEXT, Color.parseColor("#F3F4F6"));
        map.put(KEY_SECONDARY_TEXT, Color.parseColor("#9CA3AF"));
        map.put(KEY_ACCENT, Color.parseColor("#60A5FA"));
        map.put(KEY_DIVIDER, Color.parseColor("#374151"));
        map.put(KEY_BTN_DONE, Color.parseColor("#2E7D32"));
        map.put(KEY_BTN_DELETE, Color.parseColor("#C62828"));

        map.put(KEY_NOTES_FILTER_BG, filterBg);
        map.put(KEY_NOTES_COUNT_TEXT, Color.parseColor("#60A5FA"));
        map.put(KEY_NOTES_CHECKBOX_TINT, Color.parseColor("#60A5FA"));
        map.put(KEY_NOTE_DEFAULT_BG, noteBg);
        map.put(KEY_NOTE_INDEX_TEXT, Color.parseColor("#60A5FA"));
        map.put(KEY_NOTE_TITLE_TEXT, Color.parseColor("#F3F4F6"));
        map.put(KEY_NOTE_SUBTITLE_TEXT, Color.parseColor("#D1D5DB"));
        map.put(KEY_NOTE_DESC_TEXT, Color.parseColor("#9CA3AF"));
        map.put(KEY_NOTE_CAT_TEXT, Color.parseColor("#81C784"));
        map.put(KEY_NOTE_URG_TEXT, Color.parseColor("#EF9A9A"));
        map.put(KEY_NOTE_DATES_TEXT, Color.parseColor("#9CA3AF"));
        map.put(KEY_NOTE_DAYS_SINCE_TEXT, Color.parseColor("#EF9A9A"));
        map.put(KEY_NOTE_DONE_TEXT, Color.parseColor("#81C784"));
        map.put(KEY_NOTE_DELETED_TEXT, Color.parseColor("#EF9A9A"));

        map.put(KEY_CAL_HEATMAP, Color.parseColor("#4CAF50"));
        map.put(KEY_CAL_BG, cardBg);
        map.put(KEY_CAL_EMPTY_DAY_BG, amoled ? Color.parseColor("#181818") : Color.parseColor("#2A2A2A"));
        map.put(KEY_CAL_DAY_TEXT, Color.parseColor("#E5E7EB"));
        map.put(KEY_CAL_SUNDAY_TEXT, Color.parseColor("#F87171"));
        map.put(KEY_CAL_SELECTED_BORDER, Color.parseColor("#60A5FA"));
        map.put(KEY_CAL_CELL_BORDER, Color.parseColor("#374151"));

        map.put(KEY_DIET_SCREEN_BG, screenBg);
        map.put(KEY_DIET_SUMMARY_BG, cardBg);
        map.put(KEY_DIET_CARD_BG, cardBg);
        map.put(KEY_DIET_MACRO_BOX_BORDER, Color.parseColor("#4B5563"));
        map.put(KEY_MACRO_KCAL, Color.parseColor("#38BDF8"));
        map.put(KEY_MACRO_PROTEIN, Color.parseColor("#F87171"));
        map.put(KEY_MACRO_FAT, Color.parseColor("#FBBF24"));
        map.put(KEY_MACRO_CARBS, Color.parseColor("#4ADE80"));

        map.put(KEY_WIDGET_BG, amoled ? Color.parseColor("#000000") : Color.parseColor("#1E1E1E"));
        map.put(KEY_WIDGET_ITEM_TITLE, Color.parseColor("#F3F4F6"));
        map.put(KEY_WIDGET_ITEM_DETAILS, Color.parseColor("#9CA3AF"));

        map.put(KEY_TIMER_COLOR_LEARNING, Color.parseColor("#66BB6A"));
        map.put(KEY_TIMER_COLOR_READING, Color.parseColor("#42A5F5"));
        map.put(KEY_TIMER_COLOR_HOBBY, Color.parseColor("#FFA726"));
        map.put(KEY_TIMER_COLOR_GAMING, Color.parseColor("#AB47BC"));
        return map;
    }

    public static Map<String, Integer> buildOceanThemePreset() {
        Map<String, Integer> map = new LinkedHashMap<>();
        map.put(KEY_BUTTON_BG, Color.parseColor("#1565C0"));
        map.put(KEY_SCREEN_BG, Color.parseColor("#EEF4FB"));
        map.put(KEY_CARD_BG, Color.parseColor("#FFFFFF"));
        map.put(KEY_HEADER_BG, Color.parseColor("#0F4C81"));
        map.put(KEY_HEADER_TEXT, Color.parseColor("#FFFFFF"));
        map.put(KEY_PRIMARY_TEXT, Color.parseColor("#102A43"));
        map.put(KEY_SECONDARY_TEXT, Color.parseColor("#486581"));
        map.put(KEY_ACCENT, Color.parseColor("#0284C7"));
        map.put(KEY_DIVIDER, Color.parseColor("#CBD5E1"));
        map.put(KEY_BTN_DONE, Color.parseColor("#1B8A5A"));
        map.put(KEY_BTN_DELETE, Color.parseColor("#C62828"));

        map.put(KEY_NOTES_FILTER_BG, Color.parseColor("#E3EDF8"));
        map.put(KEY_NOTES_COUNT_TEXT, Color.parseColor("#0F4C81"));
        map.put(KEY_NOTES_CHECKBOX_TINT, Color.parseColor("#0F4C81"));
        map.put(KEY_NOTE_DEFAULT_BG, Color.parseColor("#F4F8FD"));
        map.put(KEY_NOTE_INDEX_TEXT, Color.parseColor("#0284C7"));
        map.put(KEY_NOTE_TITLE_TEXT, Color.parseColor("#102A43"));
        map.put(KEY_NOTE_SUBTITLE_TEXT, Color.parseColor("#334E68"));
        map.put(KEY_NOTE_DESC_TEXT, Color.parseColor("#627D98"));
        map.put(KEY_NOTE_CAT_TEXT, Color.parseColor("#0F766E"));
        map.put(KEY_NOTE_URG_TEXT, Color.parseColor("#B91C1C"));
        map.put(KEY_NOTE_DATES_TEXT, Color.parseColor("#486581"));
        map.put(KEY_NOTE_DAYS_SINCE_TEXT, Color.parseColor("#C53030"));
        map.put(KEY_NOTE_DONE_TEXT, Color.parseColor("#0F766E"));
        map.put(KEY_NOTE_DELETED_TEXT, Color.parseColor("#B91C1C"));

        map.put(KEY_CAL_HEATMAP, Color.parseColor("#0284C7"));
        map.put(KEY_CAL_BG, Color.parseColor("#FFFFFF"));
        map.put(KEY_CAL_EMPTY_DAY_BG, Color.parseColor("#F8FAFC"));
        map.put(KEY_CAL_DAY_TEXT, Color.parseColor("#102A43"));
        map.put(KEY_CAL_SUNDAY_TEXT, Color.parseColor("#9B1C1C"));
        map.put(KEY_CAL_SELECTED_BORDER, Color.parseColor("#0F4C81"));
        map.put(KEY_CAL_CELL_BORDER, Color.parseColor("#CBD5E1"));

        map.put(KEY_DIET_SCREEN_BG, Color.parseColor("#F4F8FD"));
        map.put(KEY_DIET_SUMMARY_BG, Color.parseColor("#E3EDF8"));
        map.put(KEY_DIET_CARD_BG, Color.parseColor("#FFFFFF"));
        map.put(KEY_DIET_MACRO_BOX_BORDER, Color.parseColor("#0F4C81"));
        map.put(KEY_MACRO_KCAL, Color.parseColor("#0F4C81"));
        map.put(KEY_MACRO_PROTEIN, Color.parseColor("#9B1C1C"));
        map.put(KEY_MACRO_FAT, Color.parseColor("#D97706"));
        map.put(KEY_MACRO_CARBS, Color.parseColor("#0F766E"));

        map.put(KEY_WIDGET_BG, Color.parseColor("#EBF4FF"));
        map.put(KEY_WIDGET_ITEM_TITLE, Color.parseColor("#102A43"));
        map.put(KEY_WIDGET_ITEM_DETAILS, Color.parseColor("#486581"));

        map.put(KEY_TIMER_COLOR_LEARNING, Color.parseColor("#2E7D32"));
        map.put(KEY_TIMER_COLOR_READING, Color.parseColor("#0284C7"));
        map.put(KEY_TIMER_COLOR_HOBBY, Color.parseColor("#EA580C"));
        map.put(KEY_TIMER_COLOR_GAMING, Color.parseColor("#7E22CE"));
        return map;
    }
}