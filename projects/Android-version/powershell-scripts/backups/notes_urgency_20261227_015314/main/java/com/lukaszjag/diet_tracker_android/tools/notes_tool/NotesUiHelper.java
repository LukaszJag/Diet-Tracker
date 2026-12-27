package com.lukaszjag.diet_tracker_android.tools.notes_tool;

import android.app.Activity;
import android.content.Context;
import android.content.res.ColorStateList;
import android.util.TypedValue;
import android.view.View;
import android.view.ViewGroup;
import android.widget.ArrayAdapter;
import android.widget.Button;
import android.widget.CheckBox;
import android.widget.EditText;
import android.widget.Spinner;
import android.widget.TextView;

import androidx.annotation.NonNull;
import androidx.annotation.Nullable;
import androidx.appcompat.widget.Toolbar;

import com.lukaszjag.diet_tracker_android.R;
import com.lukaszjag.diet_tracker_android.tools.settings.AppColorConfig;
import com.lukaszjag.diet_tracker_android.tools.settings.AppSettings;
import com.lukaszjag.diet_tracker_android.tools.settings.NotesUiSizeConfig;
import com.lukaszjag.diet_tracker_android.tools.theme.ThemeHelper;

import java.util.List;
import java.util.Map;

public class NotesUiHelper {

    public static class ItemSizeSnapshot {
        public final long version;
        public final int itemMarginPx;
        public final int itemPaddingPx;
        public final int indexMarginBottomPx;
        public final int subtitleMarginTopPx;
        public final int descMarginTopPx;
        public final int sectionMarginTopPx;
        public final int historyDateMarginTopPx;

        public final float indexTextSp;
        public final float titleTextSp;
        public final float subtitleTextSp;
        public final float descTextSp;
        public final float catTextSp;
        public final float urgTextSp;
        public final float datesTextSp;

        public final int cbMinWidthPx;
        public final int cbMinHeightPx;
        public final int cbPadStartPx;
        public final int cbPadEndPx;
        public final int cbPadVertPx;
        public final float cbTextSp;
        public final float cbScale;

        public ItemSizeSnapshot(Context context, long version) {
            this.version = version;
            this.itemMarginPx = dpToPx(context, AppSettings.getNotesUiSizeByKey(context, NotesUiSizeConfig.KEY_ITEM_MARGIN));
            this.itemPaddingPx = dpToPx(context, AppSettings.getNotesUiSizeByKey(context, NotesUiSizeConfig.KEY_ITEM_PADDING));
            this.indexMarginBottomPx = context.getResources().getDimensionPixelSize(R.dimen.notes_item_index_margin_bottom);
            this.subtitleMarginTopPx = context.getResources().getDimensionPixelSize(R.dimen.notes_item_subtitle_margin_top);
            this.descMarginTopPx = context.getResources().getDimensionPixelSize(R.dimen.notes_item_desc_margin_top);
            this.sectionMarginTopPx = context.getResources().getDimensionPixelSize(R.dimen.notes_item_section_margin_top);
            this.historyDateMarginTopPx = context.getResources().getDimensionPixelSize(R.dimen.notes_item_history_date_margin_top);

            this.indexTextSp = AppSettings.getNotesUiSizeByKey(context, NotesUiSizeConfig.KEY_ITEM_INDEX_TEXT);
            this.titleTextSp = AppSettings.getNotesUiSizeByKey(context, NotesUiSizeConfig.KEY_ITEM_TITLE_TEXT);
            this.subtitleTextSp = AppSettings.getNotesUiSizeByKey(context, NotesUiSizeConfig.KEY_ITEM_SUBTITLE_TEXT);
            this.descTextSp = AppSettings.getNotesUiSizeByKey(context, NotesUiSizeConfig.KEY_ITEM_DESC_TEXT);
            this.catTextSp = AppSettings.getNotesUiSizeByKey(context, NotesUiSizeConfig.KEY_ITEM_CAT_TEXT);
            this.urgTextSp = AppSettings.getNotesUiSizeByKey(context, NotesUiSizeConfig.KEY_ITEM_URG_TEXT);
            this.datesTextSp = AppSettings.getNotesUiSizeByKey(context, NotesUiSizeConfig.KEY_ITEM_DATES_TEXT);

            this.cbMinWidthPx = context.getResources().getDimensionPixelSize(R.dimen.notes_checkbox_min_width);
            this.cbMinHeightPx = dpToPx(context, AppSettings.getNotesUiSizeByKey(context, NotesUiSizeConfig.KEY_ITEM_CB_MIN_H));
            this.cbPadStartPx = dpToPx(context, AppSettings.getNotesUiSizeByKey(context, NotesUiSizeConfig.KEY_CB_PAD_START));
            this.cbPadEndPx = dpToPx(context, AppSettings.getNotesUiSizeByKey(context, NotesUiSizeConfig.KEY_CB_PAD_END));
            this.cbPadVertPx = dpToPx(context, AppSettings.getNotesUiSizeByKey(context, NotesUiSizeConfig.KEY_CB_PAD_VERT));
            this.cbTextSp = AppSettings.getNotesUiSizeByKey(context, NotesUiSizeConfig.KEY_ITEM_CB_TEXT);
            this.cbScale = AppSettings.getNotesUiSizeByKey(context, NotesUiSizeConfig.KEY_ITEM_CB_SCALE);
        }
    }

    public static int dpToPx(Context context, float dp) {
        return Math.round(TypedValue.applyDimension(
                TypedValue.COMPLEX_UNIT_DIP, dp, context.getResources().getDisplayMetrics()));
    }

    public static void anchorScalePivotLeftCenter(View view) {
        if (view == null) return;
        view.setPivotX(0f);
        if (view.getHeight() > 0) {
            view.setPivotY(view.getHeight() / 2f);
        }
        view.addOnLayoutChangeListener((v, left, top, right, bottom, oldLeft, oldTop, oldRight, oldBottom) -> {
            v.setPivotX(0f);
            v.setPivotY((bottom - top) / 2f);
        });
    }

    public static ArrayAdapter<String> createCompactSpinnerAdapter(Context context, List<String> items) {
        return new ArrayAdapter<String>(context, R.layout.spinner_item_compact, items) {
            @NonNull
            @Override
            public View getView(int position, @Nullable View convertView, @NonNull ViewGroup parent) {
                View v = super.getView(position, convertView, parent);
                applySpinnerSelectedItemSize(context, v);
                return v;
            }

            @Override
            public View getDropDownView(int position, @Nullable View convertView, @NonNull ViewGroup parent) {
                View v = super.getDropDownView(position, convertView, parent);
                applySpinnerDropdownItemSize(context, v);
                return v;
            }
        };
    }

    public static void applySpinnerSelectedItemSize(Context context, View itemView) {
        if (!(itemView instanceof TextView)) return;
        TextView tv = (TextView) itemView;
        tv.setTextSize(TypedValue.COMPLEX_UNIT_SP,
                AppSettings.getNotesUiSizeByKey(context, NotesUiSizeConfig.KEY_SPINNER_TEXT));
        tv.setTextColor(AppSettings.getAppColorByKey(context, AppColorConfig.KEY_PRIMARY_TEXT));
        int padH = context.getResources().getDimensionPixelSize(R.dimen.notes_spinner_item_padding_h);
        int padV = context.getResources().getDimensionPixelSize(R.dimen.notes_spinner_item_padding_v);
        tv.setPaddingRelative(padH, padV, padH, padV);
    }

    public static void applySpinnerDropdownItemSize(Context context, View itemView) {
        if (!(itemView instanceof TextView)) return;
        TextView tv = (TextView) itemView;
        tv.setTextSize(TypedValue.COMPLEX_UNIT_SP,
                AppSettings.getNotesUiSizeByKey(context, NotesUiSizeConfig.KEY_SPINNER_DD_TEXT));
        tv.setBackgroundColor(AppSettings.getAppColorByKey(context, AppColorConfig.KEY_CARD_BG));
        tv.setTextColor(AppSettings.getAppColorByKey(context, AppColorConfig.KEY_PRIMARY_TEXT));
        int heightPx = dpToPx(context, AppSettings.getNotesUiSizeByKey(context, NotesUiSizeConfig.KEY_SPINNER_DD_H));
        ViewGroup.LayoutParams lp = tv.getLayoutParams();
        if (lp != null) {
            lp.height = heightPx;
            tv.setLayoutParams(lp);
        }
        tv.setMinHeight(heightPx);
        tv.setMinimumHeight(heightPx);
        int padH = context.getResources().getDimensionPixelSize(R.dimen.notes_spinner_dropdown_padding_h);
        tv.setPaddingRelative(padH, 0, padH, 0);
    }

    public static void refreshSpinnerSizes(Context context, Spinner spinner) {
        if (spinner == null) return;
        int spinnerHPx = dpToPx(context, AppSettings.getNotesUiSizeByKey(context, NotesUiSizeConfig.KEY_SPINNER_H));
        ViewGroup.LayoutParams lp = spinner.getLayoutParams();
        if (lp != null) {
            lp.height = spinnerHPx;
            spinner.setLayoutParams(lp);
        }
        spinner.setMinimumHeight(spinnerHPx);
        spinner.setBackgroundTintList(ColorStateList.valueOf(
                AppSettings.getAppColorByKey(context, AppColorConfig.KEY_SECONDARY_TEXT)));
        if (spinner.getSelectedView() != null) {
            applySpinnerSelectedItemSize(context, spinner.getSelectedView());
        }
    }

    private static void applyCheckBox(CheckBox cb, int minWidthPx, int minHeightPx,
                                      int padStartPx, int padEndPx, int padVertPx,
                                      float textSizeSp, float scale, boolean anchorLeft) {
        if (cb == null) return;
        cb.setMinWidth(minWidthPx);
        cb.setMinimumWidth(minWidthPx);
        cb.setMinHeight(minHeightPx);
        cb.setMinimumHeight(minHeightPx);
        cb.setPaddingRelative(padStartPx, padVertPx, padEndPx, padVertPx);
        cb.setTextSize(TypedValue.COMPLEX_UNIT_SP, textSizeSp);
        cb.setScaleX(scale);
        cb.setScaleY(scale);
        if (anchorLeft) {
            cb.setPivotX(0f);
            if (cb.getHeight() > 0) {
                cb.setPivotY(cb.getHeight() / 2f);
            }
        }
    }

    private static void setViewTopMargin(View v, int topMarginPx) {
        if (v == null) return;
        ViewGroup.LayoutParams lp = v.getLayoutParams();
        if (lp instanceof ViewGroup.MarginLayoutParams) {
            ViewGroup.MarginLayoutParams mlp = (ViewGroup.MarginLayoutParams) lp;
            if (mlp.topMargin != topMarginPx) {
                mlp.topMargin = topMarginPx;
                v.setLayoutParams(mlp);
            }
        }
    }

    public static void applyNotesScreenSizes(Activity activity) {
        if (activity == null) return;

        int cbMinWidthPx = activity.getResources().getDimensionPixelSize(R.dimen.notes_checkbox_min_width);
        int padStartPx = dpToPx(activity, AppSettings.getNotesUiSizeByKey(activity, NotesUiSizeConfig.KEY_CB_PAD_START));
        int padEndPx = dpToPx(activity, AppSettings.getNotesUiSizeByKey(activity, NotesUiSizeConfig.KEY_CB_PAD_END));
        int padVertPx = dpToPx(activity, AppSettings.getNotesUiSizeByKey(activity, NotesUiSizeConfig.KEY_CB_PAD_VERT));

        // Toolbar
        Toolbar toolbar = activity.findViewById(R.id.toolbar2);
        int toolbarHPx = dpToPx(activity, AppSettings.getNotesUiSizeByKey(activity, NotesUiSizeConfig.KEY_TOOLBAR_H));
        if (toolbar != null) {
            ViewGroup.LayoutParams lp = toolbar.getLayoutParams();
            if (lp != null) {
                lp.height = toolbarHPx;
                toolbar.setLayoutParams(lp);
            }
            toolbar.setMinimumHeight(toolbarHPx);
        }

        TextView tvTitle = activity.findViewById(R.id.tvToolbarTitle);
        if (tvTitle != null) {
            tvTitle.setTextSize(TypedValue.COMPLEX_UNIT_SP,
                    AppSettings.getNotesUiSizeByKey(activity, NotesUiSizeConfig.KEY_TOOLBAR_TITLE_TEXT));
        }

        Button btnAdd = activity.findViewById(R.id.button);
        if (btnAdd != null) {
            int btnH = dpToPx(activity, AppSettings.getNotesUiSizeByKey(activity, NotesUiSizeConfig.KEY_TOOLBAR_BTN_H));
            int padH = activity.getResources().getDimensionPixelSize(R.dimen.notes_toolbar_button_padding_h);
            ViewGroup.LayoutParams lp = btnAdd.getLayoutParams();
            if (lp != null) {
                lp.height = btnH;
                btnAdd.setLayoutParams(lp);
            }
            btnAdd.setMinHeight(btnH);
            btnAdd.setMinimumHeight(btnH);
            btnAdd.setMinWidth(0);
            btnAdd.setMinimumWidth(0);
            btnAdd.setPaddingRelative(padH, 0, padH, 0);
            btnAdd.setTextSize(TypedValue.COMPLEX_UNIT_SP,
                    AppSettings.getNotesUiSizeByKey(activity, NotesUiSizeConfig.KEY_TOOLBAR_BTN_TEXT));
        }

        // Filter container & rows
        View filterLayout = activity.findViewById(R.id.filterLayout);
        if (filterLayout != null) {
            int pad = dpToPx(activity, AppSettings.getNotesUiSizeByKey(activity, NotesUiSizeConfig.KEY_FILTER_PAD));
            filterLayout.setPadding(pad, pad, pad, pad);
        }

        int rowGapPx = dpToPx(activity, AppSettings.getNotesUiSizeByKey(activity, NotesUiSizeConfig.KEY_FILTER_ROW_GAP));
        setViewTopMargin(activity.findViewById(R.id.filterRowSearch), rowGapPx);
        setViewTopMargin(activity.findViewById(R.id.filterRowCheckboxes), rowGapPx);
        setViewTopMargin(activity.findViewById(R.id.filterRowDate), rowGapPx);
        setViewTopMargin(activity.findViewById(R.id.filterRowHide), rowGapPx);
        setViewTopMargin(activity.findViewById(R.id.filterRowUrgency), rowGapPx);
        setViewTopMargin(activity.findViewById(R.id.filterRowSort), rowGapPx);

        // Labels
        float labelTextSp = AppSettings.getNotesUiSizeByKey(activity, NotesUiSizeConfig.KEY_FILTER_LABEL_TEXT);
        int[] labelIds = {
                R.id.tvFilterByLabel, R.id.tvNotesCount,
                R.id.tvDateFilterLabel, R.id.tvHideSectionLabel, R.id.tvUrgencyFilterLabel, R.id.tvSortByLabel
        };
        for (int id : labelIds) {
            TextView tv = activity.findViewById(id);
            if (tv != null) tv.setTextSize(TypedValue.COMPLEX_UNIT_SP, labelTextSp);
        }

        // Search Inputs
        int inputMinHPx = dpToPx(activity, AppSettings.getNotesUiSizeByKey(activity, NotesUiSizeConfig.KEY_FILTER_INPUT_H));
        int inputPadVPx = activity.getResources().getDimensionPixelSize(R.dimen.notes_filter_input_padding_v);
        float inputTextSp = AppSettings.getNotesUiSizeByKey(activity, NotesUiSizeConfig.KEY_FILTER_INPUT_TEXT);
        int[] inputIds = {R.id.filterTitle, R.id.filterSubtitle};
        for (int id : inputIds) {
            EditText et = activity.findViewById(id);
            if (et != null) {
                et.setMinHeight(inputMinHPx);
                et.setMinimumHeight(inputMinHPx);
                et.setPaddingRelative(et.getPaddingStart(), inputPadVPx, et.getPaddingEnd(), inputPadVPx);
                et.setTextSize(TypedValue.COMPLEX_UNIT_SP, inputTextSp);
            }
        }

        // Spinners
        refreshSpinnerSizes(activity, activity.findViewById(R.id.filterCategorySpinner));
        refreshSpinnerSizes(activity, activity.findViewById(R.id.filterUrgentlySpinner));
        refreshSpinnerSizes(activity, activity.findViewById(R.id.filterUrgencyValueSpinner));
        refreshSpinnerSizes(activity, activity.findViewById(R.id.sortSpinner));

        // Filter CheckBoxes
        int filterCbMinHPx = dpToPx(activity, AppSettings.getNotesUiSizeByKey(activity, NotesUiSizeConfig.KEY_FILTER_CB_MIN_H));
        float filterCbTextSp = AppSettings.getNotesUiSizeByKey(activity, NotesUiSizeConfig.KEY_FILTER_CB_TEXT);
        float filterCbScale = AppSettings.getNotesUiSizeByKey(activity, NotesUiSizeConfig.KEY_FILTER_CB_SCALE);
        int[] filterCbIds = {
                R.id.filterCbLearning, R.id.filterCbGeneral, R.id.filterCbToday,
                R.id.filterCbToBuy, R.id.filterCbWeekly, R.id.filterCbMonthly
        };
        for (int id : filterCbIds) {
            CheckBox cb = activity.findViewById(id);
            if (cb != null) {
                anchorScalePivotLeftCenter(cb);
                applyCheckBox(cb, cbMinWidthPx, filterCbMinHPx, padStartPx, padEndPx, padVertPx,
                        filterCbTextSp, filterCbScale, true);
            }
        }

        // Date Filter Buttons
        int filterBtnHPx = dpToPx(activity, AppSettings.getNotesUiSizeByKey(activity, NotesUiSizeConfig.KEY_FILTER_BTN_H));
        float filterBtnTextSp = AppSettings.getNotesUiSizeByKey(activity, NotesUiSizeConfig.KEY_FILTER_BTN_TEXT);
        int filterBtnPadH = activity.getResources().getDimensionPixelSize(R.dimen.notes_filter_button_padding_h);
        int[] filterBtnIds = {R.id.btnCalendarFilter, R.id.btnClearDateFilter};
        for (int id : filterBtnIds) {
            Button btn = activity.findViewById(id);
            if (btn != null) {
                ViewGroup.LayoutParams lp = btn.getLayoutParams();
                if (lp != null) {
                    lp.height = filterBtnHPx;
                    btn.setLayoutParams(lp);
                }
                btn.setMinHeight(filterBtnHPx);
                btn.setMinimumHeight(filterBtnHPx);
                btn.setPaddingRelative(filterBtnPadH, 0, filterBtnPadH, 0);
                btn.setTextSize(TypedValue.COMPLEX_UNIT_SP, filterBtnTextSp);
            }
        }

        // Hide-Section CheckBoxes
        int hideCbMinHPx = dpToPx(activity, AppSettings.getNotesUiSizeByKey(activity, NotesUiSizeConfig.KEY_HIDE_CB_MIN_H));
        float hideCbTextSp = AppSettings.getNotesUiSizeByKey(activity, NotesUiSizeConfig.KEY_HIDE_CB_TEXT);
        float hideCbScale = AppSettings.getNotesUiSizeByKey(activity, NotesUiSizeConfig.KEY_HIDE_CB_SCALE);
        int[] hideCbIds = {R.id.hideCbSection1, R.id.hideCbSection2, R.id.hideCbSection3, R.id.hideCbSection4};
        for (int id : hideCbIds) {
            CheckBox cb = activity.findViewById(id);
            applyCheckBox(cb, cbMinWidthPx, hideCbMinHPx, padStartPx, padEndPx, padVertPx,
                    hideCbTextSp, hideCbScale, false);
        }
    }

    public static void applyNotesHistoryScreenSizes(Activity activity) {
        if (activity == null) return;

        int cbMinWidthPx = activity.getResources().getDimensionPixelSize(R.dimen.notes_checkbox_min_width);
        int padStartPx = dpToPx(activity, AppSettings.getNotesUiSizeByKey(activity, NotesUiSizeConfig.KEY_CB_PAD_START));
        int padEndPx = dpToPx(activity, AppSettings.getNotesUiSizeByKey(activity, NotesUiSizeConfig.KEY_CB_PAD_END));
        int padVertPx = dpToPx(activity, AppSettings.getNotesUiSizeByKey(activity, NotesUiSizeConfig.KEY_CB_PAD_VERT));

        // Toolbar
        Toolbar toolbar = activity.findViewById(R.id.toolbarHistory);
        int toolbarHPx = dpToPx(activity, AppSettings.getNotesUiSizeByKey(activity, NotesUiSizeConfig.KEY_TOOLBAR_H));
        if (toolbar != null) {
            ViewGroup.LayoutParams lp = toolbar.getLayoutParams();
            if (lp != null) {
                lp.height = toolbarHPx;
                toolbar.setLayoutParams(lp);
            }
            toolbar.setMinimumHeight(toolbarHPx);
        }

        TextView tvTitle = activity.findViewById(R.id.tvHistoryToolbarTitle);
        if (tvTitle != null) {
            tvTitle.setTextSize(TypedValue.COMPLEX_UNIT_SP,
                    AppSettings.getNotesUiSizeByKey(activity, NotesUiSizeConfig.KEY_TOOLBAR_TITLE_TEXT));
        }

        // Filter container & rows
        View filterLayout = activity.findViewById(R.id.filterLayoutHistory);
        if (filterLayout != null) {
            int pad = dpToPx(activity, AppSettings.getNotesUiSizeByKey(activity, NotesUiSizeConfig.KEY_FILTER_PAD));
            filterLayout.setPadding(pad, pad, pad, pad);
        }

        int rowGapPx = dpToPx(activity, AppSettings.getNotesUiSizeByKey(activity, NotesUiSizeConfig.KEY_FILTER_ROW_GAP));
        setViewTopMargin(activity.findViewById(R.id.historyFilterRowSearch), rowGapPx);
        setViewTopMargin(activity.findViewById(R.id.historyFilterRowCheckboxes), rowGapPx);
        setViewTopMargin(activity.findViewById(R.id.historyFilterRowStatus), rowGapPx);
        setViewTopMargin(activity.findViewById(R.id.historyFilterRowHide), rowGapPx);
        setViewTopMargin(activity.findViewById(R.id.historyFilterRowUrgency), rowGapPx);
        setViewTopMargin(activity.findViewById(R.id.historyFilterRowSort), rowGapPx);

        // Labels
        float labelTextSp = AppSettings.getNotesUiSizeByKey(activity, NotesUiSizeConfig.KEY_FILTER_LABEL_TEXT);
        int[] labelIds = {
                R.id.tvHistoryFilterByLabel, R.id.tvHistoryStatusLabel,
                R.id.tvHistoryHideSectionLabel, R.id.tvHistoryUrgencyLabel, R.id.tvHistorySortByLabel
        };
        for (int id : labelIds) {
            TextView tv = activity.findViewById(id);
            if (tv != null) tv.setTextSize(TypedValue.COMPLEX_UNIT_SP, labelTextSp);
        }

        // Search Inputs
        int inputMinHPx = dpToPx(activity, AppSettings.getNotesUiSizeByKey(activity, NotesUiSizeConfig.KEY_FILTER_INPUT_H));
        int inputPadVPx = activity.getResources().getDimensionPixelSize(R.dimen.notes_filter_input_padding_v);
        float inputTextSp = AppSettings.getNotesUiSizeByKey(activity, NotesUiSizeConfig.KEY_FILTER_INPUT_TEXT);
        int[] inputIds = {R.id.historyFilterTitle, R.id.historyFilterSubtitle};
        for (int id : inputIds) {
            EditText et = activity.findViewById(id);
            if (et != null) {
                et.setMinHeight(inputMinHPx);
                et.setMinimumHeight(inputMinHPx);
                et.setPaddingRelative(et.getPaddingStart(), inputPadVPx, et.getPaddingEnd(), inputPadVPx);
                et.setTextSize(TypedValue.COMPLEX_UNIT_SP, inputTextSp);
            }
        }

        // Spinners
        refreshSpinnerSizes(activity, activity.findViewById(R.id.historyFilterCategorySpinner));
        refreshSpinnerSizes(activity, activity.findViewById(R.id.historyFilterSubcategorySpinner));
        refreshSpinnerSizes(activity, activity.findViewById(R.id.historyStatusFilterSpinner));
        refreshSpinnerSizes(activity, activity.findViewById(R.id.historyFilterUrgencySpinner));
        refreshSpinnerSizes(activity, activity.findViewById(R.id.historySortSpinner));

        // Filter CheckBoxes
        int filterCbMinHPx = dpToPx(activity, AppSettings.getNotesUiSizeByKey(activity, NotesUiSizeConfig.KEY_FILTER_CB_MIN_H));
        float filterCbTextSp = AppSettings.getNotesUiSizeByKey(activity, NotesUiSizeConfig.KEY_FILTER_CB_TEXT);
        float filterCbScale = AppSettings.getNotesUiSizeByKey(activity, NotesUiSizeConfig.KEY_FILTER_CB_SCALE);
        int[] filterCbIds = {
                R.id.historyFilterCbLearning, R.id.historyFilterCbGeneral, R.id.historyFilterCbToday,
                R.id.historyFilterCbToBuy, R.id.historyFilterCbWeekly, R.id.historyFilterCbMonthly
        };
        for (int id : filterCbIds) {
            CheckBox cb = activity.findViewById(id);
            if (cb != null) {
                anchorScalePivotLeftCenter(cb);
                applyCheckBox(cb, cbMinWidthPx, filterCbMinHPx, padStartPx, padEndPx, padVertPx,
                        filterCbTextSp, filterCbScale, true);
            }
        }

        // Hide-Section CheckBoxes
        int hideCbMinHPx = dpToPx(activity, AppSettings.getNotesUiSizeByKey(activity, NotesUiSizeConfig.KEY_HIDE_CB_MIN_H));
        float hideCbTextSp = AppSettings.getNotesUiSizeByKey(activity, NotesUiSizeConfig.KEY_HIDE_CB_TEXT);
        float hideCbScale = AppSettings.getNotesUiSizeByKey(activity, NotesUiSizeConfig.KEY_HIDE_CB_SCALE);
        int[] hideCbIds = {
                R.id.historyHideCbSection1, R.id.historyHideCbSection2,
                R.id.historyHideCbSection3, R.id.historyHideCbSection4
        };
        for (int id : hideCbIds) {
            CheckBox cb = activity.findViewById(id);
            applyCheckBox(cb, cbMinWidthPx, hideCbMinHPx, padStartPx, padEndPx, padVertPx,
                    hideCbTextSp, hideCbScale, false);
        }
    }

    public static void applyNoteDialogSizes(Context context, View dialogView) {
        if (context == null || dialogView == null) return;

        int pad = dpToPx(context, AppSettings.getNotesUiSizeByKey(context, NotesUiSizeConfig.KEY_DIALOG_PAD));
        dialogView.setPadding(pad, pad, pad, pad);

        TextView tvDialogTitle = dialogView.findViewById(R.id.dialogHeaderTitle);
        if (tvDialogTitle != null) {
            tvDialogTitle.setTextSize(TypedValue.COMPLEX_UNIT_SP,
                    AppSettings.getNotesUiSizeByKey(context, NotesUiSizeConfig.KEY_DIALOG_TITLE_TEXT));
        }

        int inputHPx = dpToPx(context, AppSettings.getNotesUiSizeByKey(context, NotesUiSizeConfig.KEY_DIALOG_INPUT_H));
        int inputPadVPx = context.getResources().getDimensionPixelSize(R.dimen.notes_dialog_input_padding_v);
        float inputTextSp = AppSettings.getNotesUiSizeByKey(context, NotesUiSizeConfig.KEY_DIALOG_INPUT_TEXT);

        EditText etTitle = dialogView.findViewById(R.id.dialogTitle);
        EditText etSub = dialogView.findViewById(R.id.dialogSubtitle);
        EditText etDesc = dialogView.findViewById(R.id.dialogDescription);
        EditText etDeadline = dialogView.findViewById(R.id.dialogDeadline);

        EditText[] fixedInputs = {etTitle, etSub};
        for (EditText et : fixedInputs) {
            if (et != null) {
                ViewGroup.LayoutParams lp = et.getLayoutParams();
                if (lp != null) {
                    lp.height = inputHPx;
                    et.setLayoutParams(lp);
                }
                et.setPaddingRelative(et.getPaddingStart(), inputPadVPx, et.getPaddingEnd(), inputPadVPx);
                et.setTextSize(TypedValue.COMPLEX_UNIT_SP, inputTextSp);
            }
        }

        EditText[] minInputs = {etDesc, etDeadline};
        for (EditText et : minInputs) {
            if (et != null) {
                et.setMinHeight(inputHPx);
                et.setMinimumHeight(inputHPx);
                et.setPaddingRelative(et.getPaddingStart(), inputPadVPx, et.getPaddingEnd(), inputPadVPx);
                et.setTextSize(TypedValue.COMPLEX_UNIT_SP, inputTextSp);
            }
        }

        // Dialog category rows
        refreshSpinnerSizes(context, dialogView.findViewById(R.id.dialogSpinnerCategory));
        refreshSpinnerSizes(context, dialogView.findViewById(R.id.dialogSpinnerSubcategory));
        refreshSpinnerSizes(context, dialogView.findViewById(R.id.dialogSpinnerUrgency));

        // Dialog CheckBoxes
        int cbMinWidthPx = context.getResources().getDimensionPixelSize(R.dimen.notes_checkbox_min_width);
        int cbHeightPx = dpToPx(context, AppSettings.getNotesUiSizeByKey(context, NotesUiSizeConfig.KEY_DIALOG_CB_H));
        int padStartPx = dpToPx(context, AppSettings.getNotesUiSizeByKey(context, NotesUiSizeConfig.KEY_CB_PAD_START));
        int padEndPx = dpToPx(context, AppSettings.getNotesUiSizeByKey(context, NotesUiSizeConfig.KEY_CB_PAD_END));
        int padVertPx = dpToPx(context, AppSettings.getNotesUiSizeByKey(context, NotesUiSizeConfig.KEY_CB_PAD_VERT));
        float cbTextSp = AppSettings.getNotesUiSizeByKey(context, NotesUiSizeConfig.KEY_DIALOG_CB_TEXT);
        float cbScale = AppSettings.getNotesUiSizeByKey(context, NotesUiSizeConfig.KEY_DIALOG_CB_SCALE);

        int[] dialogCbIds = {
                R.id.dialogCbLearning, R.id.dialogCbGeneral, R.id.dialogCbToday,
                R.id.dialogCbToBuy, R.id.dialogCbWeekly, R.id.dialogCbMonthly
        };
        for (int id : dialogCbIds) {
            CheckBox cb = dialogView.findViewById(id);
            if (cb != null) {
                ViewGroup.LayoutParams lp = cb.getLayoutParams();
                if (lp != null) {
                    lp.height = cbHeightPx;
                    cb.setLayoutParams(lp);
                }
                anchorScalePivotLeftCenter(cb);
                applyCheckBox(cb, cbMinWidthPx, cbHeightPx, padStartPx, padEndPx, padVertPx,
                        cbTextSp, cbScale, true);
            }
        }

        // Dialog Buttons
        int btnHPx = dpToPx(context, AppSettings.getNotesUiSizeByKey(context, NotesUiSizeConfig.KEY_DIALOG_BTN_H));
        float btnTextSp = AppSettings.getNotesUiSizeByKey(context, NotesUiSizeConfig.KEY_DIALOG_BTN_TEXT);
        int[] btnIds = {R.id.pickDaedlineButton, R.id.dialogBtnMarkAsDone, R.id.dialogBtnDelete};
        for (int id : btnIds) {
            Button btn = dialogView.findViewById(id);
            if (btn != null) {
                ViewGroup.LayoutParams lp = btn.getLayoutParams();
                if (lp != null) {
                    lp.height = btnHPx;
                    btn.setLayoutParams(lp);
                }
                btn.setMinHeight(btnHPx);
                btn.setMinimumHeight(btnHPx);
                btn.setPaddingRelative(btn.getPaddingStart(), 0, btn.getPaddingEnd(), 0);
                btn.setTextSize(TypedValue.COMPLEX_UNIT_SP, btnTextSp);
            }
        }
    }

    public static void applyItemCardSizes(MyAdapter.MyViewHolder holder, ItemSizeSnapshot s) {
        if (holder == null || s == null) return;

        ViewGroup.LayoutParams rootLp = holder.itemView.getLayoutParams();
        if (rootLp instanceof ViewGroup.MarginLayoutParams) {
            ViewGroup.MarginLayoutParams mlp = (ViewGroup.MarginLayoutParams) rootLp;
            mlp.setMargins(s.itemMarginPx, s.itemMarginPx, s.itemMarginPx, s.itemMarginPx);
            holder.itemView.setLayoutParams(mlp);
        }
        holder.itemView.setPadding(s.itemPaddingPx, s.itemPaddingPx, s.itemPaddingPx, s.itemPaddingPx);

        if (holder.tvNoteIndex != null) {
            holder.tvNoteIndex.setTextSize(TypedValue.COMPLEX_UNIT_SP, s.indexTextSp);
        }
        if (holder.tv1 != null) {
            holder.tv1.setTextSize(TypedValue.COMPLEX_UNIT_SP, s.titleTextSp);
        }
        if (holder.tv2 != null) {
            holder.tv2.setTextSize(TypedValue.COMPLEX_UNIT_SP, s.subtitleTextSp);
        }
        if (holder.tv3 != null) {
            holder.tv3.setTextSize(TypedValue.COMPLEX_UNIT_SP, s.descTextSp);
        }
        if (holder.tvCategory != null) {
            holder.tvCategory.setTextSize(TypedValue.COMPLEX_UNIT_SP, s.catTextSp);
        }
        if (holder.tvUrgently != null) {
            holder.tvUrgently.setTextSize(TypedValue.COMPLEX_UNIT_SP, s.urgTextSp);
        }
        if (holder.tvDates != null) {
            holder.tvDates.setTextSize(TypedValue.COMPLEX_UNIT_SP, s.datesTextSp);
        }
        if (holder.tvDaysSince != null) {
            holder.tvDaysSince.setTextSize(TypedValue.COMPLEX_UNIT_SP, s.datesTextSp);
        }
        if (holder.tvHistoryDate != null) {
            holder.tvHistoryDate.setTextSize(TypedValue.COMPLEX_UNIT_SP, s.datesTextSp);
        }

        CheckBox[] cbs = {
                holder.cbIsLearning, holder.cbIsGeneralToDo, holder.cbIsTodayTask,
                holder.cbIsToBuy, holder.cbIsWeekly, holder.cbIsMonthly
        };
        for (CheckBox cb : cbs) {
            applyCheckBox(cb, s.cbMinWidthPx, s.cbMinHeightPx,
                    s.cbPadStartPx, s.cbPadEndPx, s.cbPadVertPx,
                    s.cbTextSp, s.cbScale, true);
        }
        holder.appliedUiVersion = s.version;
    }

    public static void applyPreviewSizes(Context context, View previewRoot, Map<String, Float> values) {
        if (context == null || previewRoot == null || values == null) return;

        int cardBg = AppSettings.getAppColorByKey(context, AppColorConfig.KEY_CARD_BG);
        int filterBg = AppSettings.getAppColorByKey(context, AppColorConfig.KEY_NOTES_FILTER_BG);
        int noteBg = AppSettings.getAppColorByKey(context, AppColorConfig.KEY_NOTE_DEFAULT_BG);
        int primaryText = AppSettings.getAppColorByKey(context, AppColorConfig.KEY_PRIMARY_TEXT);
        int cbTint = AppSettings.getAppColorByKey(context, AppColorConfig.KEY_NOTES_CHECKBOX_TINT);

        previewRoot.setBackgroundColor(cardBg);

        float padStart = getOrDefault(context, values, NotesUiSizeConfig.KEY_CB_PAD_START);
        float padEnd = getOrDefault(context, values, NotesUiSizeConfig.KEY_CB_PAD_END);
        float padVert = getOrDefault(context, values, NotesUiSizeConfig.KEY_CB_PAD_VERT);
        int padStartPx = dpToPx(context, padStart);
        int padEndPx = dpToPx(context, padEnd);
        int padVertPx = dpToPx(context, padVert);

        // Preview filter checkboxes
        int filterMinHPx = dpToPx(context, getOrDefault(context, values, NotesUiSizeConfig.KEY_FILTER_CB_MIN_H));
        float filterTextSp = getOrDefault(context, values, NotesUiSizeConfig.KEY_FILTER_CB_TEXT);
        float filterScale = getOrDefault(context, values, NotesUiSizeConfig.KEY_FILTER_CB_SCALE);

        int[] prevFilterIds = {R.id.prevFilterCb1, R.id.prevFilterCb2, R.id.prevFilterCb3};
        for (int id : prevFilterIds) {
            CheckBox cb = previewRoot.findViewById(id);
            if (cb != null) {
                if (cb.getParent() instanceof View) {
                    ((View) cb.getParent()).setBackgroundColor(filterBg);
                }
                applyCheckBox(cb, 0, filterMinHPx, padStartPx, padEndPx, padVertPx, filterTextSp, filterScale, true);
                ThemeHelper.applyCheckBoxColors(cb, primaryText, cbTint);
            }
        }

        // Preview note card
        View card = previewRoot.findViewById(R.id.prevNoteCard);
        if (card != null) {
            card.setBackgroundColor(noteBg);
            int cardPad = dpToPx(context, getOrDefault(context, values, NotesUiSizeConfig.KEY_ITEM_PADDING));
            card.setPadding(cardPad, cardPad, cardPad, cardPad);
        }

        TextView prevIdx = previewRoot.findViewById(R.id.prevCardIndex);
        if (prevIdx != null) {
            prevIdx.setTextSize(TypedValue.COMPLEX_UNIT_SP, getOrDefault(context, values, NotesUiSizeConfig.KEY_ITEM_INDEX_TEXT));
            prevIdx.setTextColor(AppSettings.getAppColorByKey(context, AppColorConfig.KEY_NOTE_INDEX_TEXT));
        }

        TextView prevTitle = previewRoot.findViewById(R.id.prevCardTitle);
        if (prevTitle != null) {
            prevTitle.setTextSize(TypedValue.COMPLEX_UNIT_SP, getOrDefault(context, values, NotesUiSizeConfig.KEY_ITEM_TITLE_TEXT));
            prevTitle.setTextColor(AppSettings.getAppColorByKey(context, AppColorConfig.KEY_NOTE_TITLE_TEXT));
        }

        TextView prevSub = previewRoot.findViewById(R.id.prevCardSubtitle);
        if (prevSub != null) {
            prevSub.setTextSize(TypedValue.COMPLEX_UNIT_SP, getOrDefault(context, values, NotesUiSizeConfig.KEY_ITEM_SUBTITLE_TEXT));
            prevSub.setTextColor(AppSettings.getAppColorByKey(context, AppColorConfig.KEY_NOTE_SUBTITLE_TEXT));
        }

        TextView prevCat = previewRoot.findViewById(R.id.prevCardCategory);
        if (prevCat != null) {
            prevCat.setTextSize(TypedValue.COMPLEX_UNIT_SP, getOrDefault(context, values, NotesUiSizeConfig.KEY_ITEM_CAT_TEXT));
            prevCat.setTextColor(AppSettings.getAppColorByKey(context, AppColorConfig.KEY_NOTE_CAT_TEXT));
        }

        TextView prevDates = previewRoot.findViewById(R.id.prevCardDates);
        if (prevDates != null) {
            prevDates.setTextSize(TypedValue.COMPLEX_UNIT_SP, getOrDefault(context, values, NotesUiSizeConfig.KEY_ITEM_DATES_TEXT));
            prevDates.setTextColor(AppSettings.getAppColorByKey(context, AppColorConfig.KEY_NOTE_DATES_TEXT));
        }

        int itemMinHPx = dpToPx(context, getOrDefault(context, values, NotesUiSizeConfig.KEY_ITEM_CB_MIN_H));
        float itemTextSp = getOrDefault(context, values, NotesUiSizeConfig.KEY_ITEM_CB_TEXT);
        float itemScale = getOrDefault(context, values, NotesUiSizeConfig.KEY_ITEM_CB_SCALE);

        int[] prevItemCbIds = {R.id.prevCardCb1, R.id.prevCardCb2, R.id.prevCardCb3};
        for (int id : prevItemCbIds) {
            CheckBox cb = previewRoot.findViewById(id);
            if (cb != null) {
                applyCheckBox(cb, 0, itemMinHPx, padStartPx, padEndPx, padVertPx, itemTextSp, itemScale, true);
                ThemeHelper.applyCheckBoxColors(cb, primaryText, cbTint);
            }
        }
    }

    private static float getOrDefault(Context context, Map<String, Float> values, String key) {
        Float v = values.get(key);
        if (v != null) return v;
        return AppSettings.getNotesUiSizeByKey(context, key);
    }
}