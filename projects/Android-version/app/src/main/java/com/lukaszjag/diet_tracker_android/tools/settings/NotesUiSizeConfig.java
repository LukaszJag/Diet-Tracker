package com.lukaszjag.diet_tracker_android.tools.settings;

import android.content.Context;
import android.util.TypedValue;

import com.lukaszjag.diet_tracker_android.R;

import java.util.Arrays;
import java.util.Collections;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Locale;
import java.util.Map;

public class NotesUiSizeConfig {

    public enum UnitType {
        FLOAT_SCALE("x"),
        DP("dp"),
        SP("sp");

        public final String suffix;

        UnitType(String suffix) {
            this.suffix = suffix;
        }
    }

    public static class SizeSpec {
        public final String key;
        public final int dimenResId;
        public final float fallbackDefault;
        public final String group;
        public final String label;
        public final UnitType unitType;
        public final float minValue;
        public final float maxValue;
        public final float step;

        public SizeSpec(String key, int dimenResId, float fallbackDefault,
                        String group, String label, UnitType unitType,
                        float minValue, float maxValue, float step) {
            this.key = key;
            this.dimenResId = dimenResId;
            this.fallbackDefault = fallbackDefault;
            this.group = group;
            this.label = label;
            this.unitType = unitType;
            this.minValue = minValue;
            this.maxValue = maxValue;
            this.step = step;
        }
    }

    // Keys (all share AppSettings.KEY_NOTES_UI_PREFIX = "notes_ui_")
    public static final String KEY_CB_PAD_START = "notes_ui_cb_pad_start";
    public static final String KEY_CB_PAD_END = "notes_ui_cb_pad_end";
    public static final String KEY_CB_PAD_VERT = "notes_ui_cb_pad_vert";

    public static final String KEY_FILTER_CB_SCALE = "notes_ui_filter_cb_scale";
    public static final String KEY_FILTER_CB_TEXT = "notes_ui_filter_cb_text";
    public static final String KEY_FILTER_CB_MIN_H = "notes_ui_filter_cb_min_h";

    public static final String KEY_HIDE_CB_SCALE = "notes_ui_hide_cb_scale";
    public static final String KEY_HIDE_CB_TEXT = "notes_ui_hide_cb_text";
    public static final String KEY_HIDE_CB_MIN_H = "notes_ui_hide_cb_min_h";

    public static final String KEY_ITEM_CB_SCALE = "notes_ui_item_cb_scale";
    public static final String KEY_ITEM_CB_TEXT = "notes_ui_item_cb_text";
    public static final String KEY_ITEM_CB_MIN_H = "notes_ui_item_cb_min_h";

    public static final String KEY_DIALOG_CB_SCALE = "notes_ui_dialog_cb_scale";
    public static final String KEY_DIALOG_CB_TEXT = "notes_ui_dialog_cb_text";
    public static final String KEY_DIALOG_CB_H = "notes_ui_dialog_cb_h";

    public static final String KEY_TOOLBAR_H = "notes_ui_toolbar_h";
    public static final String KEY_TOOLBAR_TITLE_TEXT = "notes_ui_toolbar_title_text";
    public static final String KEY_TOOLBAR_BTN_H = "notes_ui_toolbar_btn_h";
    public static final String KEY_TOOLBAR_BTN_TEXT = "notes_ui_toolbar_btn_text";
    public static final String KEY_FILTER_PAD = "notes_ui_filter_pad";
    public static final String KEY_FILTER_ROW_GAP = "notes_ui_filter_row_gap";
    public static final String KEY_FILTER_LABEL_TEXT = "notes_ui_filter_label_text";
    public static final String KEY_FILTER_INPUT_H = "notes_ui_filter_input_h";
    public static final String KEY_FILTER_INPUT_TEXT = "notes_ui_filter_input_text";
    public static final String KEY_FILTER_BTN_H = "notes_ui_filter_btn_h";
    public static final String KEY_FILTER_BTN_TEXT = "notes_ui_filter_btn_text";

    public static final String KEY_SPINNER_H = "notes_ui_spinner_h";
    public static final String KEY_SPINNER_TEXT = "notes_ui_spinner_text";
    public static final String KEY_SPINNER_DD_H = "notes_ui_spinner_dd_h";
    public static final String KEY_SPINNER_DD_TEXT = "notes_ui_spinner_dd_text";

    public static final String KEY_ITEM_MARGIN = "notes_ui_item_margin";
    public static final String KEY_ITEM_PADDING = "notes_ui_item_padding";
    public static final String KEY_ITEM_INDEX_TEXT = "notes_ui_item_index_text";
    public static final String KEY_ITEM_TITLE_TEXT = "notes_ui_item_title_text";
    public static final String KEY_ITEM_SUBTITLE_TEXT = "notes_ui_item_subtitle_text";
    public static final String KEY_ITEM_DESC_TEXT = "notes_ui_item_desc_text";
    public static final String KEY_ITEM_CAT_TEXT = "notes_ui_item_cat_text";
    public static final String KEY_ITEM_URG_TEXT = "notes_ui_item_urg_text";
    public static final String KEY_ITEM_DATES_TEXT = "notes_ui_item_dates_text";

    public static final String KEY_DIALOG_PAD = "notes_ui_dialog_pad";
    public static final String KEY_DIALOG_TITLE_TEXT = "notes_ui_dialog_title_text";
    public static final String KEY_DIALOG_INPUT_H = "notes_ui_dialog_input_h";
    public static final String KEY_DIALOG_INPUT_TEXT = "notes_ui_dialog_input_text";
    public static final String KEY_DIALOG_BTN_H = "notes_ui_dialog_btn_h";
    public static final String KEY_DIALOG_BTN_TEXT = "notes_ui_dialog_btn_text";

    public static final List<SizeSpec> SPECS = Collections.unmodifiableList(Arrays.asList(
            // 1. Filter CheckBoxes
            new SizeSpec(KEY_FILTER_CB_SCALE, R.dimen.notes_filter_checkbox_scale, 0.78f,
                    "Filter CheckBoxes", "CheckBox Scale", UnitType.FLOAT_SCALE, 0.40f, 1.50f, 0.05f),
            new SizeSpec(KEY_FILTER_CB_TEXT, R.dimen.notes_filter_checkbox_text_size, 10f,
                    "Filter CheckBoxes", "Text Size", UnitType.SP, 6f, 20f, 0.5f),
            new SizeSpec(KEY_FILTER_CB_MIN_H, R.dimen.notes_filter_checkbox_min_height, 22f,
                    "Filter CheckBoxes", "Row Min Height", UnitType.DP, 14f, 48f, 2f),

            // 2. Hide-Section CheckBoxes
            new SizeSpec(KEY_HIDE_CB_SCALE, R.dimen.notes_hide_checkbox_scale, 0.75f,
                    "Hide-Section CheckBoxes", "CheckBox Scale", UnitType.FLOAT_SCALE, 0.40f, 1.50f, 0.05f),
            new SizeSpec(KEY_HIDE_CB_TEXT, R.dimen.notes_hide_checkbox_text_size, 10f,
                    "Hide-Section CheckBoxes", "Text Size", UnitType.SP, 6f, 20f, 0.5f),
            new SizeSpec(KEY_HIDE_CB_MIN_H, R.dimen.notes_hide_checkbox_min_height, 20f,
                    "Hide-Section CheckBoxes", "Row Min Height", UnitType.DP, 14f, 48f, 2f),

            // 3. Note Card CheckBoxes
            new SizeSpec(KEY_ITEM_CB_SCALE, R.dimen.notes_item_checkbox_scale, 0.70f,
                    "Note Card CheckBoxes", "CheckBox Scale", UnitType.FLOAT_SCALE, 0.40f, 1.50f, 0.05f),
            new SizeSpec(KEY_ITEM_CB_TEXT, R.dimen.notes_item_checkbox_text_size, 8f,
                    "Note Card CheckBoxes", "Text Size", UnitType.SP, 5f, 18f, 0.5f),
            new SizeSpec(KEY_ITEM_CB_MIN_H, R.dimen.notes_item_checkbox_min_height, 18f,
                    "Note Card CheckBoxes", "Row Min Height", UnitType.DP, 12f, 48f, 2f),

            // 4. Note Dialog CheckBoxes
            new SizeSpec(KEY_DIALOG_CB_SCALE, R.dimen.notes_dialog_checkbox_scale, 0.80f,
                    "Note Dialog CheckBoxes", "CheckBox Scale", UnitType.FLOAT_SCALE, 0.40f, 1.50f, 0.05f),
            new SizeSpec(KEY_DIALOG_CB_TEXT, R.dimen.notes_dialog_checkbox_text_size, 11f,
                    "Note Dialog CheckBoxes", "Text Size", UnitType.SP, 6f, 20f, 0.5f),
            new SizeSpec(KEY_DIALOG_CB_H, R.dimen.notes_dialog_checkbox_height, 24f,
                    "Note Dialog CheckBoxes", "Row Height", UnitType.DP, 16f, 48f, 2f),

            // 5. Shared CheckBox Padding
            new SizeSpec(KEY_CB_PAD_START, R.dimen.notes_checkbox_padding_start, 0f,
                    "CheckBox Padding", "Padding Start", UnitType.DP, 0f, 16f, 1f),
            new SizeSpec(KEY_CB_PAD_END, R.dimen.notes_checkbox_padding_end, 2f,
                    "CheckBox Padding", "Padding End", UnitType.DP, 0f, 16f, 1f),
            new SizeSpec(KEY_CB_PAD_VERT, R.dimen.notes_checkbox_padding_vertical, 0f,
                    "CheckBox Padding", "Padding Vertical", UnitType.DP, 0f, 12f, 1f),

            // 6. Toolbar & Filter Bar
            new SizeSpec(KEY_TOOLBAR_H, R.dimen.notes_toolbar_height, 40f,
                    "Toolbar & Filter Bar", "Toolbar Height", UnitType.DP, 30f, 72f, 2f),
            new SizeSpec(KEY_TOOLBAR_TITLE_TEXT, R.dimen.notes_toolbar_title_text_size, 15f,
                    "Toolbar & Filter Bar", "Toolbar Title Size", UnitType.SP, 10f, 24f, 0.5f),
            new SizeSpec(KEY_TOOLBAR_BTN_H, R.dimen.notes_toolbar_button_height, 28f,
                    "Toolbar & Filter Bar", "Add Button Height", UnitType.DP, 22f, 48f, 2f),
            new SizeSpec(KEY_TOOLBAR_BTN_TEXT, R.dimen.notes_toolbar_button_text_size, 11f,
                    "Toolbar & Filter Bar", "Add Button Text", UnitType.SP, 8f, 18f, 0.5f),
            new SizeSpec(KEY_FILTER_PAD, R.dimen.notes_filter_container_padding, 5f,
                    "Toolbar & Filter Bar", "Filter Area Padding", UnitType.DP, 0f, 16f, 1f),
            new SizeSpec(KEY_FILTER_ROW_GAP, R.dimen.notes_filter_row_margin_top, 2f,
                    "Toolbar & Filter Bar", "Filter Row Spacing", UnitType.DP, 0f, 12f, 1f),
            new SizeSpec(KEY_FILTER_LABEL_TEXT, R.dimen.notes_filter_label_text_size, 10f,
                    "Toolbar & Filter Bar", "Filter Labels Text", UnitType.SP, 7f, 18f, 0.5f),
            new SizeSpec(KEY_FILTER_INPUT_H, R.dimen.notes_filter_input_min_height, 26f,
                    "Toolbar & Filter Bar", "Search Box Height", UnitType.DP, 20f, 48f, 2f),
            new SizeSpec(KEY_FILTER_INPUT_TEXT, R.dimen.notes_filter_input_text_size, 10f,
                    "Toolbar & Filter Bar", "Search Box Text", UnitType.SP, 7f, 18f, 0.5f),
            new SizeSpec(KEY_FILTER_BTN_H, R.dimen.notes_filter_button_height, 28f,
                    "Toolbar & Filter Bar", "Date Button Height", UnitType.DP, 20f, 48f, 2f),
            new SizeSpec(KEY_FILTER_BTN_TEXT, R.dimen.notes_filter_button_text_size, 10f,
                    "Toolbar & Filter Bar", "Date Button Text", UnitType.SP, 7f, 18f, 0.5f),

            // 7. Spinners
            new SizeSpec(KEY_SPINNER_H, R.dimen.notes_filter_spinner_height, 26f,
                    "Spinners", "Spinner Height", UnitType.DP, 20f, 48f, 2f),
            new SizeSpec(KEY_SPINNER_TEXT, R.dimen.notes_spinner_text_size, 10f,
                    "Spinners", "Selected Text Size", UnitType.SP, 7f, 18f, 0.5f),
            new SizeSpec(KEY_SPINNER_DD_H, R.dimen.notes_spinner_dropdown_height, 32f,
                    "Spinners", "Dropdown Row Height", UnitType.DP, 22f, 56f, 2f),
            new SizeSpec(KEY_SPINNER_DD_TEXT, R.dimen.notes_spinner_dropdown_text_size, 11f,
                    "Spinners", "Dropdown Text Size", UnitType.SP, 8f, 20f, 0.5f),

            // 8. Note Card (item_layout)
            new SizeSpec(KEY_ITEM_MARGIN, R.dimen.notes_item_margin, 4f,
                    "Note Card", "Card Margin", UnitType.DP, 1f, 16f, 1f),
            new SizeSpec(KEY_ITEM_PADDING, R.dimen.notes_item_padding, 7f,
                    "Note Card", "Card Padding", UnitType.DP, 2f, 20f, 1f),
            new SizeSpec(KEY_ITEM_INDEX_TEXT, R.dimen.notes_item_index_text_size, 9f,
                    "Note Card", "Note #ID Text", UnitType.SP, 6f, 18f, 0.5f),
            new SizeSpec(KEY_ITEM_TITLE_TEXT, R.dimen.notes_item_title_text_size, 12f,
                    "Note Card", "Title Text", UnitType.SP, 8f, 24f, 0.5f),
            new SizeSpec(KEY_ITEM_SUBTITLE_TEXT, R.dimen.notes_item_subtitle_text_size, 10f,
                    "Note Card", "Subtitle Text", UnitType.SP, 7f, 20f, 0.5f),
            new SizeSpec(KEY_ITEM_DESC_TEXT, R.dimen.notes_item_desc_text_size, 8f,
                    "Note Card", "Description Text", UnitType.SP, 6f, 18f, 0.5f),
            new SizeSpec(KEY_ITEM_CAT_TEXT, R.dimen.notes_item_category_text_size, 8f,
                    "Note Card", "Category Text", UnitType.SP, 6f, 18f, 0.5f),
            new SizeSpec(KEY_ITEM_URG_TEXT, R.dimen.notes_item_urgency_text_size, 8f,
                    "Note Card", "Urgency Text", UnitType.SP, 6f, 18f, 0.5f),
            new SizeSpec(KEY_ITEM_DATES_TEXT, R.dimen.notes_item_dates_text_size, 8f,
                    "Note Card", "Dates & Days Text", UnitType.SP, 6f, 18f, 0.5f),

            // 9. Note Dialog (dialog_note)
            new SizeSpec(KEY_DIALOG_PAD, R.dimen.notes_dialog_padding, 12f,
                    "Note Dialog", "Dialog Padding", UnitType.DP, 4f, 24f, 1f),
            new SizeSpec(KEY_DIALOG_TITLE_TEXT, R.dimen.notes_dialog_title_text_size, 15f,
                    "Note Dialog", "Dialog Title Text", UnitType.SP, 10f, 24f, 0.5f),
            new SizeSpec(KEY_DIALOG_INPUT_H, R.dimen.notes_dialog_input_height, 34f,
                    "Note Dialog", "Input Field Height", UnitType.DP, 24f, 56f, 2f),
            new SizeSpec(KEY_DIALOG_INPUT_TEXT, R.dimen.notes_dialog_input_text_size, 12f,
                    "Note Dialog", "Input Field Text", UnitType.SP, 8f, 20f, 0.5f),
            new SizeSpec(KEY_DIALOG_BTN_H, R.dimen.notes_dialog_button_height, 34f,
                    "Note Dialog", "Dialog Button Height", UnitType.DP, 24f, 52f, 2f),
            new SizeSpec(KEY_DIALOG_BTN_TEXT, R.dimen.notes_dialog_button_text_size, 11f,
                    "Note Dialog", "Dialog Button Text", UnitType.SP, 8f, 18f, 0.5f)
    ));

    private static final Map<String, SizeSpec> SPEC_BY_KEY;

    static {
        Map<String, SizeSpec> map = new LinkedHashMap<>();
        for (SizeSpec spec : SPECS) {
            map.put(spec.key, spec);
        }
        SPEC_BY_KEY = Collections.unmodifiableMap(map);
    }

    public static SizeSpec findByKey(String key) {
        return SPEC_BY_KEY.get(key);
    }

    public static float getDefaultValue(Context context, SizeSpec spec) {
        if (context != null && spec.dimenResId != 0) {
            try {
                TypedValue tv = new TypedValue();
                context.getResources().getValue(spec.dimenResId, tv, true);
                if (tv.type == TypedValue.TYPE_FLOAT) {
                    return tv.getFloat();
                } else if (tv.type == TypedValue.TYPE_DIMENSION) {
                    return TypedValue.complexToFloat(tv.data);
                }
            } catch (Exception ignored) {}
        }
        return spec.fallbackDefault;
    }

    public static float clamp(SizeSpec spec, float value) {
        float clamped = Math.max(spec.minValue, Math.min(spec.maxValue, value));
        return roundValue(clamped);
    }

    public static float roundValue(float value) {
        return Math.round(value * 100f) / 100f;
    }

    public static String formatValue(float value) {
        float rounded = roundValue(value);
        if (Math.abs(rounded - Math.rint(rounded)) < 1e-4) {
            return String.format(Locale.US, "%.0f", rounded);
        }
        String s = String.format(Locale.US, "%.2f", rounded);
        if (s.indexOf('.') >= 0) {
            s = s.replaceAll("0+$", "").replaceAll("\\.$", "");
        }
        return s;
    }
}