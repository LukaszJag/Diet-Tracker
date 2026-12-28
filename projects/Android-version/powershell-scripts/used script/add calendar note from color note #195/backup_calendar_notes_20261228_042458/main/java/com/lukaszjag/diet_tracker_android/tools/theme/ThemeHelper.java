package com.lukaszjag.diet_tracker_android.tools.theme;

import android.app.Activity;
import android.content.Context;
import android.content.res.ColorStateList;
import android.graphics.Color;
import android.graphics.PorterDuff;
import android.graphics.drawable.ColorDrawable;
import android.graphics.drawable.Drawable;
import android.graphics.drawable.GradientDrawable;
import android.util.TypedValue;
import android.view.View;
import android.view.ViewGroup;
import android.widget.Button;
import android.widget.CheckBox;
import android.widget.EditText;
import android.widget.Spinner;
import android.widget.TextView;

import androidx.appcompat.app.AlertDialog;
import androidx.appcompat.widget.Toolbar;
import androidx.core.graphics.ColorUtils;
import androidx.core.widget.CompoundButtonCompat;

import com.lukaszjag.diet_tracker_android.R;
import com.lukaszjag.diet_tracker_android.tools.settings.AppColorConfig;
import com.lukaszjag.diet_tracker_android.tools.settings.AppSettings;

public class ThemeHelper {

    /**
     * Traverses the current Activity's view hierarchy and updates all Button backgrounds.
     */
    public static void applyButtonTheme(Activity activity) {
        if (activity == null) return;
        int buttonColor = AppSettings.getButtonColor(activity);
        View root = activity.findViewById(android.R.id.content);
        if (root != null) {
            applyThemeToViewHierarchy(root, buttonColor);
        }
    }

    public static void applyThemeToViewHierarchy(View view, int color) {
        if (view == null) return;
        if (view instanceof Button) {
            int id = view.getId();
            if (isColorPresetSwatchButton(id)) {
                return;
            }
            if (id == R.id.dialogBtnMarkAsDone) {
                applyColorToButton((Button) view,
                        AppSettings.getAppColorByKey(view.getContext(), AppColorConfig.KEY_BTN_DONE));
                return;
            }
            if (id == R.id.dialogBtnDelete || id == R.id.editDeleteButton) {
                applyColorToButton((Button) view,
                        AppSettings.getAppColorByKey(view.getContext(), AppColorConfig.KEY_BTN_DELETE));
                return;
            }
            applyColorToButton((Button) view, color);
        } else if (view instanceof ViewGroup) {
            ViewGroup vg = (ViewGroup) view;
            for (int i = 0; i < vg.getChildCount(); i++) {
                applyThemeToViewHierarchy(vg.getChildAt(i), color);
            }
        }
    }

    private static boolean isColorPresetSwatchButton(int id) {
        return id == R.id.btnPresetNavy || id == R.id.btnPresetGreen || id == R.id.btnPresetBlue
                || id == R.id.btnPresetPurple || id == R.id.btnPresetRed || id == R.id.btnPresetDark
                || id == R.id.hmPresetGreen || id == R.id.hmPresetBlue || id == R.id.hmPresetOrange
                || id == R.id.hmPresetPurple || id == R.id.hmPresetRed
                || id == R.id.presetWhite || id == R.id.presetDark
                || id == R.id.presetAmoled || id == R.id.presetBlue;
    }

    public static void applyColorToButton(Button button, int color) {
        if (button == null) return;
        Drawable bg = button.getBackground();
        if (bg != null) {
            bg.mutate().setColorFilter(color, PorterDuff.Mode.SRC_IN);
        } else {
            button.setBackgroundColor(color);
        }

        // Maintain high contrast text (white or black depending on color darkness)
        double darkness = 1 - (0.299 * Color.red(color) + 0.587 * Color.green(color) + 0.114 * Color.blue(color)) / 255;
        button.setTextColor(darkness > 0.4 ? Color.WHITE : Color.BLACK);
    }

    public static void applyCheckBoxColors(CheckBox cb, int textColor, int tintColor) {
        if (cb == null) return;
        cb.setTextColor(textColor);
        CompoundButtonCompat.setButtonTintList(cb, ColorStateList.valueOf(tintColor));
    }

    public static void applyEditTextColors(EditText et, int textColor, int hintColor, int underlineColor) {
        if (et == null) return;
        et.setTextColor(textColor);
        et.setHintTextColor(hintColor);
        et.setBackgroundTintList(ColorStateList.valueOf(underlineColor));
    }

    public static int ensureContrastOnNoteBg(int desiredColor, boolean isDarkBg) {
        if (!isDarkBg) return desiredColor;
        double textDarkness = 1 - (0.299 * Color.red(desiredColor) + 0.587 * Color.green(desiredColor) + 0.114 * Color.blue(desiredColor)) / 255.0;
        if (textDarkness > 0.55) {
            return ColorUtils.blendARGB(desiredColor, Color.WHITE, 0.72f);
        }
        return desiredColor;
    }

    private static View getActivityContentRoot(Activity activity) {
        ViewGroup content = activity.findViewById(android.R.id.content);
        if (content != null && content.getChildCount() > 0) {
            return content.getChildAt(0);
        }
        return null;
    }

    public static void applyMainActivityTheme(Activity activity) {
        if (activity == null) return;
        applyButtonTheme(activity);

        int screenBg = AppSettings.getAppColorByKey(activity, AppColorConfig.KEY_SCREEN_BG);
        int cardBg = AppSettings.getAppColorByKey(activity, AppColorConfig.KEY_CARD_BG);
        int headerBg = AppSettings.getAppColorByKey(activity, AppColorConfig.KEY_HEADER_BG);
        int headerText = AppSettings.getAppColorByKey(activity, AppColorConfig.KEY_HEADER_TEXT);
        int primaryText = AppSettings.getAppColorByKey(activity, AppColorConfig.KEY_PRIMARY_TEXT);
        int dividerColor = AppSettings.getAppColorByKey(activity, AppColorConfig.KEY_DIVIDER);

        View root = getActivityContentRoot(activity);
        if (root != null) root.setBackgroundColor(screenBg);

        TextView headerTitle = activity.findViewById(R.id.headerTitle);
        if (headerTitle != null) {
            headerTitle.setBackgroundColor(headerBg);
            headerTitle.setTextColor(headerText);
        }

        int[] sectionIds = {R.id.sectionDiet, R.id.sectionNotes, R.id.sectionCalendar, R.id.sectionDailyStats, R.id.sectionTimers, R.id.sectionSettings};
        for (int id : sectionIds) {
            View sec = activity.findViewById(id);
            if (sec instanceof ViewGroup) {
                sec.setBackgroundColor(cardBg);
                ViewGroup vg = (ViewGroup) sec;
                if (vg.getChildCount() > 0 && vg.getChildAt(0) instanceof TextView) {
                    ((TextView) vg.getChildAt(0)).setTextColor(primaryText);
                }
                if (vg.getChildCount() > 1) {
                    vg.getChildAt(1).setBackgroundColor(dividerColor);
                }
            }
        }
    }

    public static void applyNotesScreenTheme(Activity activity) {
        if (activity == null) return;
        applyButtonTheme(activity);

        int screenBg = AppSettings.getAppColorByKey(activity, AppColorConfig.KEY_SCREEN_BG);
        int headerBg = AppSettings.getAppColorByKey(activity, AppColorConfig.KEY_HEADER_BG);
        int headerText = AppSettings.getAppColorByKey(activity, AppColorConfig.KEY_HEADER_TEXT);
        int filterBg = AppSettings.getAppColorByKey(activity, AppColorConfig.KEY_NOTES_FILTER_BG);
        int primaryText = AppSettings.getAppColorByKey(activity, AppColorConfig.KEY_PRIMARY_TEXT);
        int secondaryText = AppSettings.getAppColorByKey(activity, AppColorConfig.KEY_SECONDARY_TEXT);
        int accent = AppSettings.getAppColorByKey(activity, AppColorConfig.KEY_ACCENT);
        int countText = AppSettings.getAppColorByKey(activity, AppColorConfig.KEY_NOTES_COUNT_TEXT);
        int cbTint = AppSettings.getAppColorByKey(activity, AppColorConfig.KEY_NOTES_CHECKBOX_TINT);

        View root = getActivityContentRoot(activity);
        if (root != null) root.setBackgroundColor(screenBg);

        Toolbar toolbar = activity.findViewById(R.id.toolbar2);
        if (toolbar != null) toolbar.setBackgroundColor(headerBg);

        TextView tvTitle = activity.findViewById(R.id.tvToolbarTitle);
        if (tvTitle != null) tvTitle.setTextColor(headerText);

        View filterLayout = activity.findViewById(R.id.filterLayout);
        if (filterLayout != null) filterLayout.setBackgroundColor(filterBg);

        int[] labelIds = {R.id.tvFilterByLabel, R.id.tvDateFilterLabel, R.id.tvHideSectionLabel, R.id.tvUrgencyFilterLabel, R.id.tvSortByLabel};
        for (int id : labelIds) {
            TextView tv = activity.findViewById(id);
            if (tv != null) tv.setTextColor(secondaryText);
        }

        TextView tvCount = activity.findViewById(R.id.tvNotesCount);
        if (tvCount != null) tvCount.setTextColor(countText);

        applyEditTextColors(activity.findViewById(R.id.filterTitle), primaryText, secondaryText, accent);
        applyEditTextColors(activity.findViewById(R.id.filterSubtitle), primaryText, secondaryText, accent);

        int[] cbIds = {
                R.id.filterCbLearning, R.id.filterCbGeneral, R.id.filterCbToday,
                R.id.filterCbToBuy, R.id.filterCbWeekly, R.id.filterCbMonthly,
                R.id.hideCbSection1, R.id.hideCbSection2, R.id.hideCbSection3, R.id.hideCbSection4
        };
        for (int id : cbIds) {
            applyCheckBoxColors(activity.findViewById(id), primaryText, cbTint);
        }
    }

    public static void applyNotesHistoryTheme(Activity activity) {
        if (activity == null) return;
        applyButtonTheme(activity);

        int screenBg = AppSettings.getAppColorByKey(activity, AppColorConfig.KEY_SCREEN_BG);
        int headerBg = AppSettings.getAppColorByKey(activity, AppColorConfig.KEY_HEADER_BG);
        int headerText = AppSettings.getAppColorByKey(activity, AppColorConfig.KEY_HEADER_TEXT);
        int filterBg = AppSettings.getAppColorByKey(activity, AppColorConfig.KEY_NOTES_FILTER_BG);
        int primaryText = AppSettings.getAppColorByKey(activity, AppColorConfig.KEY_PRIMARY_TEXT);
        int secondaryText = AppSettings.getAppColorByKey(activity, AppColorConfig.KEY_SECONDARY_TEXT);
        int accent = AppSettings.getAppColorByKey(activity, AppColorConfig.KEY_ACCENT);
        int cbTint = AppSettings.getAppColorByKey(activity, AppColorConfig.KEY_NOTES_CHECKBOX_TINT);

        View root = getActivityContentRoot(activity);
        if (root != null) root.setBackgroundColor(screenBg);

        Toolbar toolbar = activity.findViewById(R.id.toolbarHistory);
        if (toolbar != null) toolbar.setBackgroundColor(headerBg);

        TextView tvTitle = activity.findViewById(R.id.tvHistoryToolbarTitle);
        if (tvTitle != null) tvTitle.setTextColor(headerText);

        View filterLayout = activity.findViewById(R.id.filterLayoutHistory);
        if (filterLayout != null) filterLayout.setBackgroundColor(filterBg);

        int[] labelIds = {
                R.id.tvHistoryFilterByLabel, R.id.tvHistoryStatusLabel,
                R.id.tvHistoryHideSectionLabel, R.id.tvHistoryUrgencyLabel, R.id.tvHistorySortByLabel
        };
        for (int id : labelIds) {
            TextView tv = activity.findViewById(id);
            if (tv != null) tv.setTextColor(secondaryText);
        }

        applyEditTextColors(activity.findViewById(R.id.historyFilterTitle), primaryText, secondaryText, accent);
        applyEditTextColors(activity.findViewById(R.id.historyFilterSubtitle), primaryText, secondaryText, accent);

        int[] cbIds = {
                R.id.historyFilterCbLearning, R.id.historyFilterCbGeneral, R.id.historyFilterCbToday,
                R.id.historyFilterCbToBuy, R.id.historyFilterCbWeekly, R.id.historyFilterCbMonthly,
                R.id.historyHideCbSection1, R.id.historyHideCbSection2,
                R.id.historyHideCbSection3, R.id.historyHideCbSection4
        };
        for (int id : cbIds) {
            applyCheckBoxColors(activity.findViewById(id), primaryText, cbTint);
        }
    }

    public static void applyNoteDialogTheme(AlertDialog dialog, View dialogView) {
        if (dialogView == null) return;
        Context ctx = dialogView.getContext();

        int cardBg = AppSettings.getAppColorByKey(ctx, AppColorConfig.KEY_CARD_BG);
        int primaryText = AppSettings.getAppColorByKey(ctx, AppColorConfig.KEY_PRIMARY_TEXT);
        int secondaryText = AppSettings.getAppColorByKey(ctx, AppColorConfig.KEY_SECONDARY_TEXT);
        int accent = AppSettings.getAppColorByKey(ctx, AppColorConfig.KEY_ACCENT);
        int btnColor = AppSettings.getButtonColor(ctx);
        int doneColor = AppSettings.getAppColorByKey(ctx, AppColorConfig.KEY_BTN_DONE);
        int deleteColor = AppSettings.getAppColorByKey(ctx, AppColorConfig.KEY_BTN_DELETE);
        int cbTint = AppSettings.getAppColorByKey(ctx, AppColorConfig.KEY_NOTES_CHECKBOX_TINT);

        dialogView.setBackgroundColor(cardBg);

        TextView headerTv = dialogView.findViewById(R.id.dialogHeaderTitle);
        if (headerTv != null) headerTv.setTextColor(primaryText);

        TextView urgencyLabel = dialogView.findViewById(R.id.tvDialogUrgencyLabel);
        if (urgencyLabel != null) urgencyLabel.setTextColor(secondaryText);

        applyEditTextColors(dialogView.findViewById(R.id.dialogTitle), primaryText, secondaryText, accent);
        applyEditTextColors(dialogView.findViewById(R.id.dialogSubtitle), primaryText, secondaryText, accent);
        applyEditTextColors(dialogView.findViewById(R.id.dialogDescription), primaryText, secondaryText, accent);
        applyEditTextColors(dialogView.findViewById(R.id.dialogDeadline), primaryText, secondaryText, accent);

        View grid = dialogView.findViewById(R.id.gridview);
        if (grid instanceof ViewGroup) {
            ViewGroup vg = (ViewGroup) grid;
            for (int i = 0; i < vg.getChildCount(); i++) {
                if (vg.getChildAt(i) instanceof TextView) {
                    ((TextView) vg.getChildAt(i)).setTextColor(secondaryText);
                }
            }
        }

        int[] cbIds = {
                R.id.dialogCbLearning, R.id.dialogCbGeneral, R.id.dialogCbToday,
                R.id.dialogCbToBuy, R.id.dialogCbWeekly, R.id.dialogCbMonthly
        };
        for (int id : cbIds) {
            applyCheckBoxColors(dialogView.findViewById(id), primaryText, cbTint);
        }

        applyColorToButton(dialogView.findViewById(R.id.pickDaedlineButton), btnColor);
        applyColorToButton(dialogView.findViewById(R.id.dialogBtnMarkAsDone), doneColor);
        applyColorToButton(dialogView.findViewById(R.id.dialogBtnDelete), deleteColor);

        if (dialog != null) {
            styleAlertDialog(dialog);
        }
    }

    public static void applyDayDataTheme(Activity activity) {
        if (activity == null) return;
        applyButtonTheme(activity);

        int dietBg = AppSettings.getAppColorByKey(activity, AppColorConfig.KEY_DIET_SCREEN_BG);
        int headerBg = AppSettings.getAppColorByKey(activity, AppColorConfig.KEY_HEADER_BG);
        int headerText = AppSettings.getAppColorByKey(activity, AppColorConfig.KEY_HEADER_TEXT);
        int summaryBg = AppSettings.getAppColorByKey(activity, AppColorConfig.KEY_DIET_SUMMARY_BG);
        int primaryText = AppSettings.getAppColorByKey(activity, AppColorConfig.KEY_PRIMARY_TEXT);
        int secondaryText = AppSettings.getAppColorByKey(activity, AppColorConfig.KEY_SECONDARY_TEXT);
        int kcalColor = AppSettings.getAppColorByKey(activity, AppColorConfig.KEY_MACRO_KCAL);
        int protColor = AppSettings.getAppColorByKey(activity, AppColorConfig.KEY_MACRO_PROTEIN);
        int fatColor = AppSettings.getAppColorByKey(activity, AppColorConfig.KEY_MACRO_FAT);
        int carbColor = AppSettings.getAppColorByKey(activity, AppColorConfig.KEY_MACRO_CARBS);

        View root = getActivityContentRoot(activity);
        if (root != null) root.setBackgroundColor(dietBg);

        Toolbar toolbar = activity.findViewById(R.id.toolbar);
        if (toolbar != null) toolbar.setBackgroundColor(headerBg);

        TextView dateTv = activity.findViewById(R.id.dateTextView);
        if (dateTv != null) dateTv.setTextColor(headerText);

        TextView dayNameTv = activity.findViewById(R.id.dayNameTextView);
        if (dayNameTv != null) dayNameTv.setTextColor(ColorUtils.setAlphaComponent(headerText, 210));

        View summaryLayout = activity.findViewById(R.id.summaryLayout);
        if (summaryLayout instanceof ViewGroup) {
            summaryLayout.setBackgroundColor(summaryBg);
            ViewGroup vg = (ViewGroup) summaryLayout;
            if (vg.getChildCount() > 0 && vg.getChildAt(0) instanceof TextView) {
                ((TextView) vg.getChildAt(0)).setTextColor(primaryText);
            }
        }

        TextView kcalTv = activity.findViewById(R.id.totalKcalTextView);
        if (kcalTv != null) kcalTv.setTextColor(kcalColor);

        TextView protTv = activity.findViewById(R.id.totalProteinTextView);
        if (protTv != null) protTv.setTextColor(protColor);

        TextView fatTv = activity.findViewById(R.id.totalFatTextView);
        if (fatTv != null) fatTv.setTextColor(fatColor);

        TextView carbTv = activity.findViewById(R.id.totalCarbsTextView);
        if (carbTv != null) carbTv.setTextColor(carbColor);

        TextView noDataTv = activity.findViewById(R.id.noDataTextView);
        if (noDataTv != null) noDataTv.setTextColor(secondaryText);
    }

    public static void applyEditMealDialogTheme(AlertDialog dialog, View dialogView) {
        if (dialogView == null) return;
        Context ctx = dialogView.getContext();

        int cardBg = AppSettings.getAppColorByKey(ctx, AppColorConfig.KEY_CARD_BG);
        int summaryBg = AppSettings.getAppColorByKey(ctx, AppColorConfig.KEY_DIET_SUMMARY_BG);
        int primaryText = AppSettings.getAppColorByKey(ctx, AppColorConfig.KEY_PRIMARY_TEXT);
        int secondaryText = AppSettings.getAppColorByKey(ctx, AppColorConfig.KEY_SECONDARY_TEXT);
        int accent = AppSettings.getAppColorByKey(ctx, AppColorConfig.KEY_ACCENT);
        int kcalColor = AppSettings.getAppColorByKey(ctx, AppColorConfig.KEY_MACRO_KCAL);
        int btnColor = AppSettings.getButtonColor(ctx);
        int deleteColor = AppSettings.getAppColorByKey(ctx, AppColorConfig.KEY_BTN_DELETE);

        dialogView.setBackgroundColor(cardBg);
        styleTextsInContainer(dialogView, primaryText, secondaryText, accent);

        TextView selectedProd = dialogView.findViewById(R.id.editSelectedProductTextView);
        if (selectedProd != null) selectedProd.setTextColor(primaryText);

        TextView per100Tv = dialogView.findViewById(R.id.editProductMacrosPer100TextView);
        if (per100Tv != null) per100Tv.setTextColor(secondaryText);

        TextView previewTv = dialogView.findViewById(R.id.editConsumedPreviewTextView);
        if (previewTv != null) {
            previewTv.setBackgroundColor(summaryBg);
            previewTv.setTextColor(kcalColor);
        }

        applyColorToButton(dialogView.findViewById(R.id.editProductSearchButton), btnColor);
        applyColorToButton(dialogView.findViewById(R.id.editDeleteButton), deleteColor);

        if (dialog != null) {
            styleAlertDialog(dialog);
        }
    }

    public static void applyGetProductDataTheme(Activity activity) {
        if (activity == null) return;
        applyButtonTheme(activity);

        int dietBg = AppSettings.getAppColorByKey(activity, AppColorConfig.KEY_DIET_SCREEN_BG);
        int cardBg = AppSettings.getAppColorByKey(activity, AppColorConfig.KEY_CARD_BG);
        int headerBg = AppSettings.getAppColorByKey(activity, AppColorConfig.KEY_HEADER_BG);
        int headerText = AppSettings.getAppColorByKey(activity, AppColorConfig.KEY_HEADER_TEXT);
        int summaryBg = AppSettings.getAppColorByKey(activity, AppColorConfig.KEY_DIET_SUMMARY_BG);
        int borderColor = AppSettings.getAppColorByKey(activity, AppColorConfig.KEY_DIET_MACRO_BOX_BORDER);
        int dividerColor = AppSettings.getAppColorByKey(activity, AppColorConfig.KEY_DIVIDER);
        int primaryText = AppSettings.getAppColorByKey(activity, AppColorConfig.KEY_PRIMARY_TEXT);
        int secondaryText = AppSettings.getAppColorByKey(activity, AppColorConfig.KEY_SECONDARY_TEXT);
        int accent = AppSettings.getAppColorByKey(activity, AppColorConfig.KEY_ACCENT);
        int kcalColor = AppSettings.getAppColorByKey(activity, AppColorConfig.KEY_MACRO_KCAL);
        int protColor = AppSettings.getAppColorByKey(activity, AppColorConfig.KEY_MACRO_PROTEIN);
        int fatColor = AppSettings.getAppColorByKey(activity, AppColorConfig.KEY_MACRO_FAT);
        int carbColor = AppSettings.getAppColorByKey(activity, AppColorConfig.KEY_MACRO_CARBS);

        View root = getActivityContentRoot(activity);
        if (root != null) root.setBackgroundColor(dietBg);

        Toolbar toolbar = activity.findViewById(R.id.addMealToolbar);
        if (toolbar != null) toolbar.setBackgroundColor(headerBg);

        TextView dateTv = activity.findViewById(R.id.dateDataTextView);
        if (dateTv != null) dateTv.setTextColor(headerText);

        TextView dayNameTv = activity.findViewById(R.id.addMealDayNameTextView);
        if (dayNameTv != null) dayNameTv.setTextColor(ColorUtils.setAlphaComponent(headerText, 210));

        View daySummary = activity.findViewById(R.id.dayMacroSummaryLayout);
        if (daySummary != null) daySummary.setBackgroundColor(summaryBg);

        View dayDivider = activity.findViewById(R.id.dayMacroProjectedDivider);
        if (dayDivider != null) dayDivider.setBackgroundColor(dividerColor);

        View macroDivider = activity.findViewById(R.id.macroTableDivider);
        if (macroDivider != null) macroDivider.setBackgroundColor(dividerColor);

        View macroBox = activity.findViewById(R.id.macroLinearLayout);
        if (macroBox != null) {
            GradientDrawable gd = new GradientDrawable();
            gd.setColor(cardBg);
            int strokePx = Math.round(TypedValue.applyDimension(
                    TypedValue.COMPLEX_UNIT_DIP, 4, activity.getResources().getDisplayMetrics()));
            gd.setStroke(strokePx, borderColor);
            macroBox.setBackground(gd);
        }

        int[] primaryIds = {
                R.id.productNameTextView, R.id.brandLabel, R.id.brandValueTextView,
                R.id.textView, R.id.mealLabelTextView, R.id.productLabelTextView,
                R.id.weightLabelTextView, R.id.tvDayMacroSummaryTitle,
                R.id.tvDayProjectedLabel, R.id.macroTableHeaderMacro,
                R.id.macroTableHeaderMeal
        };
        for (int id : primaryIds) {
            TextView tv = activity.findViewById(id);
            if (tv != null) tv.setTextColor(primaryText);
        }

        int[] secondaryIds = {
                R.id.tvDayMacroHint, R.id.packageWeightTextView, R.id.macroTableHeaderPer100
        };
        for (int id : secondaryIds) {
            TextView tv = activity.findViewById(id);
            if (tv != null) tv.setTextColor(secondaryText);
        }

        int[] kcalIds = {
                R.id.kcalLabel, R.id.kcalValueTextView, R.id.kcalMealValueTextView,
                R.id.tvDayTotalKcal, R.id.tvProjectedKcal
        };
        for (int id : kcalIds) {
            TextView tv = activity.findViewById(id);
            if (tv != null) tv.setTextColor(kcalColor);
        }

        int[] protIds = {
                R.id.proteinLabel, R.id.proteinValueTextView, R.id.proteinMealValueTextView,
                R.id.tvDayTotalProtein, R.id.tvProjectedProtein
        };
        for (int id : protIds) {
            TextView tv = activity.findViewById(id);
            if (tv != null) tv.setTextColor(protColor);
        }

        int[] fatIds = {
                R.id.fatLabel, R.id.fatValueTextView, R.id.fatMealValueTextView,
                R.id.tvDayTotalFat, R.id.tvProjectedFat
        };
        for (int id : fatIds) {
            TextView tv = activity.findViewById(id);
            if (tv != null) tv.setTextColor(fatColor);
        }

        int[] carbIds = {
                R.id.carbsLabel, R.id.carbsValueTextView, R.id.carbsMealValueTextView,
                R.id.tvDayTotalCarbs, R.id.tvProjectedCarbs
        };
        for (int id : carbIds) {
            TextView tv = activity.findViewById(id);
            if (tv != null) tv.setTextColor(carbColor);
        }

        applyEditTextColors(activity.findViewById(R.id.productNameEditText), primaryText, secondaryText, accent);
        applyEditTextColors(activity.findViewById(R.id.weightEditText), primaryText, secondaryText, accent);

        int[] spinnerIds = {R.id.mealNameSpinner, R.id.productSpinner};
        for (int id : spinnerIds) {
            View v = activity.findViewById(id);
            if (v instanceof Spinner) {
                Spinner sp = (Spinner) v;
                sp.setBackgroundTintList(ColorStateList.valueOf(secondaryText));
                if (sp.getSelectedView() instanceof TextView) {
                    ((TextView) sp.getSelectedView()).setTextColor(primaryText);
                }
            }
        }
    }

    public static void applyAddProductTheme(Activity activity) {
        if (activity == null) return;
        applyButtonTheme(activity);

        int screenBg = AppSettings.getAppColorByKey(activity, AppColorConfig.KEY_SCREEN_BG);
        int cardBg = AppSettings.getAppColorByKey(activity, AppColorConfig.KEY_CARD_BG);
        int headerBg = AppSettings.getAppColorByKey(activity, AppColorConfig.KEY_HEADER_BG);
        int headerText = AppSettings.getAppColorByKey(activity, AppColorConfig.KEY_HEADER_TEXT);
        int primaryText = AppSettings.getAppColorByKey(activity, AppColorConfig.KEY_PRIMARY_TEXT);
        int secondaryText = AppSettings.getAppColorByKey(activity, AppColorConfig.KEY_SECONDARY_TEXT);
        int accent = AppSettings.getAppColorByKey(activity, AppColorConfig.KEY_ACCENT);
        int dividerColor = AppSettings.getAppColorByKey(activity, AppColorConfig.KEY_DIVIDER);
        int summaryBg = AppSettings.getAppColorByKey(activity, AppColorConfig.KEY_DIET_SUMMARY_BG);
        int kcalColor = AppSettings.getAppColorByKey(activity, AppColorConfig.KEY_MACRO_KCAL);
        int protColor = AppSettings.getAppColorByKey(activity, AppColorConfig.KEY_MACRO_PROTEIN);
        int fatColor = AppSettings.getAppColorByKey(activity, AppColorConfig.KEY_MACRO_FAT);
        int carbColor = AppSettings.getAppColorByKey(activity, AppColorConfig.KEY_MACRO_CARBS);

        View root = getActivityContentRoot(activity);
        if (root != null) root.setBackgroundColor(screenBg);

        Toolbar toolbar = activity.findViewById(R.id.toolbarAddProduct);
        if (toolbar != null) {
            toolbar.setBackgroundColor(headerBg);
            if (toolbar.getChildCount() > 0 && toolbar.getChildAt(0) instanceof TextView) {
                ((TextView) toolbar.getChildAt(0)).setTextColor(headerText);
            }
        }

        if (root instanceof ViewGroup && ((ViewGroup) root).getChildCount() > 1) {
            View scrollChild = ((ViewGroup) root).getChildAt(1);
            if (scrollChild instanceof ViewGroup && ((ViewGroup) scrollChild).getChildCount() > 0) {
                View contentCol = ((ViewGroup) scrollChild).getChildAt(0);
                if (contentCol instanceof ViewGroup) {
                    ViewGroup col = (ViewGroup) contentCol;
                    for (int i = 0; i < col.getChildCount(); i++) {
                        View child = col.getChildAt(i);
                        if (child instanceof ViewGroup && !(child instanceof Button)) {
                            child.setBackgroundColor(cardBg);
                            styleAddProductCard(child, primaryText, secondaryText, accent, dividerColor);
                        }
                    }
                }
            }
        }

        TextView previewTv = activity.findViewById(R.id.tvNewProductMacroPreview);
        if (previewTv != null) {
            previewTv.setBackgroundColor(summaryBg);
            previewTv.setTextColor(kcalColor);
        }

        // Preserve macro label accent colors
        styleMacroLabelAboveEditText(activity.findViewById(R.id.etNewProductKcal), kcalColor);
        styleMacroLabelAboveEditText(activity.findViewById(R.id.etNewProductProtein), protColor);
        styleMacroLabelAboveEditText(activity.findViewById(R.id.etNewProductFat), fatColor);
        styleMacroLabelAboveEditText(activity.findViewById(R.id.etNewProductCarbs), carbColor);
    }

    private static void styleMacroLabelAboveEditText(View et, int color) {
        if (et == null || !(et.getParent() instanceof ViewGroup)) return;
        ViewGroup parent = (ViewGroup) et.getParent();
        int idx = parent.indexOfChild(et);
        if (idx > 0 && parent.getChildAt(idx - 1) instanceof TextView) {
            ((TextView) parent.getChildAt(idx - 1)).setTextColor(color);
        }
    }

    private static void styleAddProductCard(View v, int primaryText, int secondaryText, int accent, int dividerColor) {
        if (v instanceof EditText) {
            applyEditTextColors((EditText) v, primaryText, secondaryText, accent);
        } else if (v instanceof TextView) {
            ((TextView) v).setTextColor(primaryText);
        } else if (v instanceof ViewGroup) {
            ViewGroup vg = (ViewGroup) v;
            for (int i = 0; i < vg.getChildCount(); i++) {
                styleAddProductCard(vg.getChildAt(i), primaryText, secondaryText, accent, dividerColor);
            }
        } else if (v.getLayoutParams() != null && v.getLayoutParams().height <= 4) {
            v.setBackgroundColor(dividerColor);
        }
    }

    public static void applySettingsScreenTheme(Activity activity) {
        if (activity == null) return;
        applyButtonTheme(activity);

        int screenBg = AppSettings.getAppColorByKey(activity, AppColorConfig.KEY_SCREEN_BG);
        int primaryText = AppSettings.getAppColorByKey(activity, AppColorConfig.KEY_PRIMARY_TEXT);
        int secondaryText = AppSettings.getAppColorByKey(activity, AppColorConfig.KEY_SECONDARY_TEXT);
        int accent = AppSettings.getAppColorByKey(activity, AppColorConfig.KEY_ACCENT);

        View root = getActivityContentRoot(activity);
        if (root != null) {
            root.setBackgroundColor(screenBg);
            styleTextsInContainer(root, primaryText, secondaryText, accent);
        }
    }

    private static void styleTextsInContainer(View view, int primaryText, int secondaryText, int accent) {
        if (view == null) return;
        if (view instanceof Button) return;
        if (view instanceof EditText) {
            applyEditTextColors((EditText) view, primaryText, secondaryText, accent);
        } else if (view instanceof CheckBox) {
            ((CheckBox) view).setTextColor(primaryText);
        } else if (view instanceof TextView) {
            int id = view.getId();
            if (id == R.id.tvSizeSettingDefault || id == R.id.tvColorDefault || id == R.id.tvCategoryHex || id == R.id.tvColorHex || id == R.id.tvUrgencyItemMeta || id == R.id.tvUrgencyDialogColorText) {
                ((TextView) view).setTextColor(secondaryText);
            } else if (id != R.id.cpColorPreview && id != R.id.viewColorSwatch && id != R.id.viewCategoryColorPreview && id != R.id.viewUrgencyColorSwatch && id != R.id.viewUrgencyDialogColorPreview) {
                ((TextView) view).setTextColor(primaryText);
            }
        } else if (view instanceof ViewGroup) {
            ViewGroup vg = (ViewGroup) view;
            for (int i = 0; i < vg.getChildCount(); i++) {
                styleTextsInContainer(vg.getChildAt(i), primaryText, secondaryText, accent);
            }
        }
    }

    public static void styleAlertDialog(AlertDialog dialog) {
        if (dialog == null) return;
        Context ctx = dialog.getContext();
        int cardBg = AppSettings.getAppColorByKey(ctx, AppColorConfig.KEY_CARD_BG);
        int primaryText = AppSettings.getAppColorByKey(ctx, AppColorConfig.KEY_PRIMARY_TEXT);
        int secondaryText = AppSettings.getAppColorByKey(ctx, AppColorConfig.KEY_SECONDARY_TEXT);
        int accent = AppSettings.getAppColorByKey(ctx, AppColorConfig.KEY_ACCENT);

        if (dialog.getWindow() != null) {
            dialog.getWindow().setBackgroundDrawable(new ColorDrawable(cardBg));
        }
        TextView titleTv = dialog.findViewById(androidx.appcompat.R.id.alertTitle);
        if (titleTv != null) titleTv.setTextColor(primaryText);
        TextView msgTv = dialog.findViewById(android.R.id.message);
        if (msgTv != null) msgTv.setTextColor(secondaryText);

        Button pos = dialog.getButton(AlertDialog.BUTTON_POSITIVE);
        Button neg = dialog.getButton(AlertDialog.BUTTON_NEGATIVE);
        Button neu = dialog.getButton(AlertDialog.BUTTON_NEUTRAL);
        if (pos != null) pos.setTextColor(accent);
        if (neg != null) neg.setTextColor(secondaryText);
        if (neu != null) neu.setTextColor(accent);
    }
}
