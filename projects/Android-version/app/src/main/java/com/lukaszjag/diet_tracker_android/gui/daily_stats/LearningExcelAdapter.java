package com.lukaszjag.diet_tracker_android.gui.daily_stats;

import android.content.Context;
import android.graphics.Color;
import android.graphics.Paint;
import android.graphics.Typeface;
import android.text.SpannableString;
import android.text.Spanned;
import android.text.style.ForegroundColorSpan;
import android.util.TypedValue;
import android.view.Gravity;
import android.view.LayoutInflater;
import android.view.View;
import android.view.ViewGroup;
import android.widget.ImageButton;
import android.widget.LinearLayout;
import android.widget.TextView;

import androidx.annotation.NonNull;
import androidx.core.graphics.ColorUtils;
import androidx.recyclerview.widget.RecyclerView;

import com.lukaszjag.diet_tracker_android.R;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.DailyStatsStorage;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.DailyStatsTemplateProvider;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.StatsDurationParser;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.learning.LearningActivityRow;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.learning.LearningCategory;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.learning.LearningExcelTable;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.DailyStatSection;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.learning.LearningMetric;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.learning.LearningSubcategory;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.timer.TimerManager;
import com.lukaszjag.diet_tracker_android.tools.settings.AppColorConfig;
import com.lukaszjag.diet_tracker_android.tools.settings.AppSettings;

import java.util.ArrayList;
import java.util.List;
import java.util.regex.Matcher;
import java.util.regex.Pattern;

public class LearningExcelAdapter extends RecyclerView.Adapter<RecyclerView.ViewHolder> {

    private static final Pattern SHORT_DATE_PATTERN = Pattern.compile("(\\d{2}\\.\\d{2}\\.\\d{2})");

    public static final int TOP_ROW_BANNER = 1;
    public static final int TOP_ROW_DATE = 2;
    public static final int TOP_ROW_TOTAL = 3;

    private static final int TYPE_EXCEL_CATEGORY_HEADER = 0;
    private static final int TYPE_EXCEL_SUBCATEGORY_CARD = 1;
    private static final int TYPE_EXCEL_FOOTER_SUMA = 2;
    private static final int TYPE_EXCEL_FOOTER_KOMENTARZ = 3;

    private static final int TYPE_DARK_TOP_BANNER = 10;
    private static final int TYPE_DARK_TOP_DATE = 11;
    private static final int TYPE_DARK_TOP_TOTAL = 12;
    private static final int TYPE_DARK_CATEGORY_HEADER = 13;
    private static final int TYPE_DARK_SUBCATEGORY = 14;
    private static final int TYPE_DARK_FOOTER_SUMA = 15;
    private static final int TYPE_DARK_FOOTER_KOMENTARZ = 16;

    private static final int TYPE_GENERAL_TIME_SUMMARY = 20;
    private static final int TYPE_GENERAL_NAUKA_GRANIE = 21;
    private static final int TYPE_GENERAL_NAUKA_SECTION_HEADER = 22;
    private static final int TYPE_GAMING_EMPTY_HINT = 23;
    private static final int TYPE_READING_EMPTY_HINT = 24;
    private static final int TYPE_HOBBY_EMPTY_HINT = 25;

    public interface OnExcelInteractionListener {
        void onToggleCategoryCollapse(LearningCategory category);
        void onCategoryMenuClicked(View anchor, LearningCategory category);
        void onTopRowEditClicked(int topRowKind);
        void onMetricClicked(LearningCategory category, LearningSubcategory subcategory,
                             LearningActivityRow activity, LearningMetric metric);
        void onStartTimerClicked(LearningCategory category, LearningSubcategory subcategory,
                                 LearningActivityRow activity, LearningMetric metric);
        void onGeneralSummaryMetricClicked(String label, LearningMetric metric);
        void onGeneralSummaryLabelsEditClicked();
        void onGeneralNaukaGranieEditClicked();
        void onGeneralNaukaSectionLabelEditClicked();
        void onActivityEditClicked(LearningCategory category, LearningSubcategory subcategory,
                                   LearningActivityRow activity);
        void onSubcategoryLongPressed(LearningCategory category, LearningSubcategory subcategory);
        void onSubcategoryCheckToggled(LearningCategory category, LearningSubcategory subcategory);
        void onSubcategoryOgolneEditClicked(LearningCategory category, LearningSubcategory subcategory);
        void onGameCommentClicked(LearningCategory category, LearningSubcategory subcategory);
        void onSumaClicked();
        void onSumaEditClicked();
        void onKomentarzClicked();
        void onGamingAddGameClicked();
        void onReadingAddBookClicked();
        void onHobbyAddClicked();
    }

    private static class DisplayRow {
        final int viewType;
        final LearningCategory category;
        final LearningSubcategory subcategory;

        DisplayRow(int viewType, LearningCategory category, LearningSubcategory subcategory) {
            this.viewType = viewType;
            this.category = category;
            this.subcategory = subcategory;
        }
    }

    private LearningExcelTable table = new LearningExcelTable();
    private String currentSqlDate = "";
    private final List<DisplayRow> displayRows = new ArrayList<>();
    private OnExcelInteractionListener listener;
    private int uiStyleMode = DailyStatsStorage.STYLE_DARK_COLORNOTE;

    public void setListener(OnExcelInteractionListener listener) {
        this.listener = listener;
    }

    public void setUiStyleMode(int uiStyleMode) {
        this.uiStyleMode = uiStyleMode;
        rebuildDisplayRows();
    }

    public void setTable(LearningExcelTable table) {
        setTable(table, this.currentSqlDate);
    }

    public void setTable(LearningExcelTable table, String sqlDate) {
        this.table = table != null ? table : new LearningExcelTable();
        this.currentSqlDate = sqlDate != null ? sqlDate : "";
        rebuildDisplayRows();
    }

    public void rebuildDisplayRows() {
        displayRows.clear();
        boolean isExcel = (uiStyleMode == DailyStatsStorage.STYLE_EXCEL_COLORS);

        if (table.isGeneralStatsMode()) {
            if (!isExcel) displayRows.add(new DisplayRow(TYPE_DARK_TOP_BANNER, null, null));
            displayRows.add(new DisplayRow(TYPE_DARK_TOP_DATE, null, null));
            displayRows.add(new DisplayRow(TYPE_GENERAL_TIME_SUMMARY, null, null));
            displayRows.add(new DisplayRow(TYPE_GENERAL_NAUKA_GRANIE, null, null));

            boolean emittedNaukaHeader = false;
            for (LearningCategory cat : table.getCategories()) {
                if (cat.getNumber() > 0 && !emittedNaukaHeader) {
                    emittedNaukaHeader = true;
                    displayRows.add(new DisplayRow(TYPE_GENERAL_NAUKA_SECTION_HEADER, null, null));
                }
                displayRows.add(new DisplayRow(isExcel ? TYPE_EXCEL_CATEGORY_HEADER : TYPE_DARK_CATEGORY_HEADER, cat, null));
                if (!cat.isCollapsed()) {
                    for (LearningSubcategory sub : cat.getSubcategories()) {
                        displayRows.add(new DisplayRow(isExcel ? TYPE_EXCEL_SUBCATEGORY_CARD : TYPE_DARK_SUBCATEGORY, cat, sub));
                    }
                }
            }
            displayRows.add(new DisplayRow(isExcel ? TYPE_EXCEL_FOOTER_SUMA : TYPE_DARK_FOOTER_SUMA, null, null));
            displayRows.add(new DisplayRow(isExcel ? TYPE_EXCEL_FOOTER_KOMENTARZ : TYPE_DARK_FOOTER_KOMENTARZ, null, null));
        } else if (table.isGamingMode() || table.isReadingMode() || table.isHobbyMode()) {
            if (!isExcel) displayRows.add(new DisplayRow(TYPE_DARK_TOP_BANNER, null, null));
            displayRows.add(new DisplayRow(TYPE_DARK_TOP_DATE, null, null));
            displayRows.add(new DisplayRow(TYPE_DARK_TOP_TOTAL, null, null));

            boolean anyItems = false;
            for (LearningCategory cat : table.getCategories()) {
                if (isExcel && !table.isHobbyMode()) {
                    displayRows.add(new DisplayRow(TYPE_EXCEL_CATEGORY_HEADER, cat, null));
                }
                if (!cat.isCollapsed() || !isExcel || table.isHobbyMode()) {
                    for (LearningSubcategory sub : cat.getSubcategories()) {
                        anyItems = true;
                        displayRows.add(new DisplayRow(isExcel ? TYPE_EXCEL_SUBCATEGORY_CARD : TYPE_DARK_SUBCATEGORY, cat, sub));
                    }
                }
            }
            if (!anyItems) {
                int hintType = table.isReadingMode() ? TYPE_READING_EMPTY_HINT
                        : (table.isHobbyMode() ? TYPE_HOBBY_EMPTY_HINT : TYPE_GAMING_EMPTY_HINT);
                displayRows.add(new DisplayRow(hintType, null, null));
            }
            displayRows.add(new DisplayRow(isExcel ? TYPE_EXCEL_FOOTER_SUMA : TYPE_DARK_FOOTER_SUMA, null, null));
            displayRows.add(new DisplayRow(isExcel ? TYPE_EXCEL_FOOTER_KOMENTARZ : TYPE_DARK_FOOTER_KOMENTARZ, null, null));
        } else if (isExcel) {
            for (LearningCategory cat : table.getCategories()) {
                displayRows.add(new DisplayRow(TYPE_EXCEL_CATEGORY_HEADER, cat, null));
                if (!cat.isCollapsed()) {
                    for (LearningSubcategory sub : cat.getSubcategories()) {
                        displayRows.add(new DisplayRow(TYPE_EXCEL_SUBCATEGORY_CARD, cat, sub));
                    }
                }
            }
            displayRows.add(new DisplayRow(TYPE_EXCEL_FOOTER_SUMA, null, null));
            displayRows.add(new DisplayRow(TYPE_EXCEL_FOOTER_KOMENTARZ, null, null));
        } else {
            displayRows.add(new DisplayRow(TYPE_DARK_TOP_BANNER, null, null));
            displayRows.add(new DisplayRow(TYPE_DARK_TOP_DATE, null, null));
            displayRows.add(new DisplayRow(TYPE_DARK_TOP_TOTAL, null, null));
            for (LearningCategory cat : table.getCategories()) {
                displayRows.add(new DisplayRow(TYPE_DARK_CATEGORY_HEADER, cat, null));
                if (!cat.isCollapsed()) {
                    for (LearningSubcategory sub : cat.getSubcategories()) {
                        displayRows.add(new DisplayRow(TYPE_DARK_SUBCATEGORY, cat, sub));
                    }
                }
            }
            displayRows.add(new DisplayRow(TYPE_DARK_FOOTER_SUMA, null, null));
            displayRows.add(new DisplayRow(TYPE_DARK_FOOTER_KOMENTARZ, null, null));
        }
        notifyDataSetChanged();
    }

    @Override
    public int getItemViewType(int position) {
        return displayRows.get(position).viewType;
    }

    @Override
    public int getItemCount() {
        return displayRows.size();
    }

    @NonNull
    @Override
    public RecyclerView.ViewHolder onCreateViewHolder(@NonNull ViewGroup parent, int viewType) {
        LayoutInflater inflater = LayoutInflater.from(parent.getContext());
        switch (viewType) {
            case TYPE_EXCEL_CATEGORY_HEADER:
                return new CategoryHeaderVH(inflater.inflate(R.layout.item_learning_category_header, parent, false));
            case TYPE_EXCEL_SUBCATEGORY_CARD:
                return new SubcategoryCardVH(inflater.inflate(R.layout.item_learning_excel_subcategory, parent, false));
            case TYPE_EXCEL_FOOTER_SUMA:
            case TYPE_EXCEL_FOOTER_KOMENTARZ:
                return new FooterRowVH(inflater.inflate(R.layout.item_learning_footer_row, parent, false));
            case TYPE_DARK_SUBCATEGORY:
                return new DarkSubcategoryVH(inflater.inflate(R.layout.item_learning_dark_subcategory, parent, false));
            case TYPE_GENERAL_TIME_SUMMARY:
            case TYPE_GENERAL_NAUKA_GRANIE:
                return new GeneralSummaryVH(inflater.inflate(R.layout.item_general_stats_summary_block, parent, false));
            default:
                return new DarkSimpleRowVH(inflater.inflate(R.layout.item_daily_stat_row, parent, false));
        }
    }

    @Override
    public void onBindViewHolder(@NonNull RecyclerView.ViewHolder holder, int position) {
        DisplayRow row = displayRows.get(position);
        if (holder instanceof CategoryHeaderVH) {
            bindExcelCategoryHeader((CategoryHeaderVH) holder, row.category);
        } else if (holder instanceof SubcategoryCardVH) {
            bindExcelSubcategoryCard((SubcategoryCardVH) holder, row.category, row.subcategory);
        } else if (holder instanceof FooterRowVH) {
            bindExcelFooter((FooterRowVH) holder, row.viewType == TYPE_EXCEL_FOOTER_SUMA);
        } else if (holder instanceof DarkSubcategoryVH) {
            bindDarkSubcategory((DarkSubcategoryVH) holder, row.category, row.subcategory);
        } else if (holder instanceof GeneralSummaryVH) {
            if (row.viewType == TYPE_GENERAL_TIME_SUMMARY) {
                bindGeneralTimeSummaryBlock((GeneralSummaryVH) holder);
            } else {
                bindGeneralNaukaGranieBlock((GeneralSummaryVH) holder);
            }
        } else if (holder instanceof DarkSimpleRowVH) {
            bindDarkSimpleRow((DarkSimpleRowVH) holder, row);
        }
    }

    private void bindGeneralTimeSummaryBlock(GeneralSummaryVH h) {
        Context ctx = h.itemView.getContext();
        boolean isExcel = (uiStyleMode == DailyStatsStorage.STYLE_EXCEL_COLORS);
        boolean isAppTheme = (uiStyleMode == DailyStatsStorage.STYLE_APP_THEME);

        int bgColor = isExcel ? Color.parseColor("#FFF9D6")
                : (isAppTheme ? AppSettings.getAppColorByKey(ctx, AppColorConfig.KEY_CARD_BG) : Color.parseColor("#000000"));
        int textColor = isExcel ? Color.parseColor("#111111")
                : (isAppTheme ? AppSettings.getAppColorByKey(ctx, AppColorConfig.KEY_PRIMARY_TEXT) : Color.parseColor("#E0E0E0"));
        int mutedColor = isExcel ? Color.parseColor("#444444")
                : (isAppTheme ? AppSettings.getAppColorByKey(ctx, AppColorConfig.KEY_SECONDARY_TEXT) : Color.parseColor("#B5B5B5"));
        int accentColor = isExcel ? Color.parseColor("#0D520D")
                : (isAppTheme ? AppSettings.getAppColorByKey(ctx, AppColorConfig.KEY_ACCENT) : Color.parseColor("#4DB6AC"));
        int dividerColor = isExcel ? Color.BLACK
                : (isAppTheme ? AppSettings.getAppColorByKey(ctx, AppColorConfig.KEY_DIVIDER) : Color.parseColor("#262626"));

        h.root.setBackgroundColor(bgColor);
        h.divider.setBackgroundColor(dividerColor);
        h.btnMenu.setColorFilter(mutedColor);
        h.btnMenu.setOnClickListener(v -> {
            if (listener != null) listener.onGeneralSummaryLabelsEditClicked();
        });

        h.llRows.removeAllViews();
        addGeneralMetricRow(ctx, h.llRows, table.getCzasNaukiLabel(), table.getCzasNaukiMetric(),
                table.getEffectiveNaukaMinutes(), true, textColor, mutedColor, accentColor);
        addGeneralMetricRow(ctx, h.llRows, table.getCzasHobbyLabel(), table.getCzasHobbyMetric(),
                table.getEffectiveHobbyMinutes(), true, textColor, mutedColor, accentColor);
        addGeneralMetricRow(ctx, h.llRows, table.getCzytanieStronLabel(), table.getCzytanieStronMetric(),
                table.getEffectiveReadingPages(), false, textColor, mutedColor, accentColor);
        addGeneralMetricRow(ctx, h.llRows, table.getCzasGraniaLabel(), table.getCzasGraniaMetric(),
                table.getEffectiveGamingMinutes(), true, textColor, mutedColor, accentColor);
    }

    private void addGeneralMetricRow(Context ctx, LinearLayout container, String label,
                                     LearningMetric metric, int effectiveFallbackVal, boolean isTime,
                                     int textColor, int mutedColor, int accentColor) {
        TextView tvLabel = new TextView(ctx);
        tvLabel.setText(label);
        tvLabel.setTextColor(textColor);
        tvLabel.setTextSize(TypedValue.COMPLEX_UNIT_SP, 12.5f);
        tvLabel.setPadding(0, dpToPx(ctx, 2), 0, 0);
        container.addView(tvLabel);

        LinearLayout valRow = new LinearLayout(ctx);
        valRow.setOrientation(LinearLayout.HORIZONTAL);
        valRow.setGravity(Gravity.CENTER_VERTICAL);
        valRow.setMinimumHeight(dpToPx(ctx, 26));
        valRow.setPadding(0, dpToPx(ctx, 2), 0, dpToPx(ctx, 3));

        TypedValue outVal = new TypedValue();
        ctx.getTheme().resolveAttribute(android.R.attr.selectableItemBackground, outVal, true);
        valRow.setBackgroundResource(outVal.resourceId);

        String disp = metric.getDisplayText();
        boolean hasDirectData = metric.hasLoggedData();
        boolean hasFallback = !hasDirectData && effectiveFallbackVal > 0;
        String shownText;
        if (hasDirectData) {
            shownText = "-> " + disp;
        } else if (hasFallback) {
            String autoVal = isTime
                    ? StatsDurationParser.formatMinutes(effectiveFallbackVal)
                    : String.valueOf(effectiveFallbackVal);
            shownText = "-> " + autoVal + " (auto)";
        } else {
            shownText = "-> ";
        }

        TextView tvVal = new TextView(ctx);
        tvVal.setText(shownText);
        tvVal.setTextSize(TypedValue.COMPLEX_UNIT_SP, 12.5f);
        if (hasDirectData || hasFallback) {
            tvVal.setTextColor(accentColor);
            tvVal.setTypeface(null, Typeface.BOLD);
        } else {
            tvVal.setTextColor(mutedColor);
        }
        tvVal.setLayoutParams(new LinearLayout.LayoutParams(
                0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f));
        valRow.addView(tvVal);

        TextView tvPlus = new TextView(ctx);
        tvPlus.setText("+");
        tvPlus.setTextSize(TypedValue.COMPLEX_UNIT_SP, 12.5f);
        tvPlus.setTypeface(null, Typeface.BOLD);
        tvPlus.setTextColor(mutedColor);
        tvPlus.setPadding(dpToPx(ctx, 8), 0, dpToPx(ctx, 4), 0);
        valRow.addView(tvPlus);

        valRow.setOnClickListener(v -> {
            if (listener != null) listener.onGeneralSummaryMetricClicked(label, metric);
        });
        tvLabel.setOnClickListener(v -> {
            if (listener != null) listener.onGeneralSummaryMetricClicked(label, metric);
        });

        container.addView(valRow);
    }

    private void bindGeneralNaukaGranieBlock(GeneralSummaryVH h) {
        Context ctx = h.itemView.getContext();
        boolean isExcel = (uiStyleMode == DailyStatsStorage.STYLE_EXCEL_COLORS);
        boolean isAppTheme = (uiStyleMode == DailyStatsStorage.STYLE_APP_THEME);

        int bgColor = isExcel ? Color.parseColor("#E8F5E9")
                : (isAppTheme ? AppSettings.getAppColorByKey(ctx, AppColorConfig.KEY_CARD_BG) : Color.parseColor("#000000"));
        int textColor = isExcel ? Color.parseColor("#111111")
                : (isAppTheme ? AppSettings.getAppColorByKey(ctx, AppColorConfig.KEY_PRIMARY_TEXT) : Color.parseColor("#E0E0E0"));
        int accentColor = isExcel ? Color.parseColor("#0D520D")
                : (isAppTheme ? AppSettings.getAppColorByKey(ctx, AppColorConfig.KEY_ACCENT) : Color.parseColor("#4DB6AC"));
        int dividerColor = isExcel ? Color.BLACK
                : (isAppTheme ? AppSettings.getAppColorByKey(ctx, AppColorConfig.KEY_DIVIDER) : Color.parseColor("#262626"));

        h.root.setBackgroundColor(bgColor);
        h.divider.setBackgroundColor(dividerColor);
        h.btnMenu.setColorFilter(textColor);

        int learnMins = table.getEffectiveNaukaMinutes();
        int gamingMins = table.getEffectiveGamingMinutes();
        int diffMins = learnMins - gamingMins;

        String learnStr = learnMins > 0 ? StatsDurationParser.formatMinutes(learnMins) : "";
        String gamingStr = gamingMins > 0 ? StatsDurationParser.formatMinutes(gamingMins) : "";
        String diffStr = (learnMins > 0 || gamingMins > 0) ? StatsDurationParser.formatSignedMinutes(diffMins) : "";

        h.llRows.removeAllViews();
        TextView tvBlock = new TextView(ctx);
        String full = table.getNaukaGranieLabel()
                + "\n-> " + learnStr
                + "\n-> " + gamingStr
                + "\n\n" + table.getRoznicaLabel()
                + "\n-> " + diffStr;
        tvBlock.setTextSize(TypedValue.COMPLEX_UNIT_SP, 12.5f);
        tvBlock.setTextColor(textColor);
        tvBlock.setLineSpacing(dpToPx(ctx, 2), 1f);

        if (!diffStr.isEmpty()) {
            SpannableString span = new SpannableString(full);
            int idx = full.lastIndexOf(diffStr);
            if (idx >= 0) {
                int diffColor = diffMins >= 0 ? accentColor : Color.parseColor("#EF5350");
                span.setSpan(new ForegroundColorSpan(diffColor), idx, idx + diffStr.length(), Spanned.SPAN_EXCLUSIVE_EXCLUSIVE);
            }
            tvBlock.setText(span);
        } else {
            tvBlock.setText(full);
        }
        h.llRows.addView(tvBlock);

        View.OnClickListener editAction = v -> {
            if (listener != null) listener.onGeneralNaukaGranieEditClicked();
        };
        h.itemView.setOnClickListener(editAction);
        h.btnMenu.setOnClickListener(editAction);
    }

    private void bindDarkSimpleRow(DarkSimpleRowVH h, DisplayRow row) {
        Context ctx = h.itemView.getContext();
        boolean isExcel = (uiStyleMode == DailyStatsStorage.STYLE_EXCEL_COLORS);
        boolean isAppTheme = (uiStyleMode == DailyStatsStorage.STYLE_APP_THEME);

        int bgColor = isExcel ? Color.parseColor("#1F4E78")
                : (isAppTheme ? AppSettings.getAppColorByKey(ctx, AppColorConfig.KEY_CARD_BG) : Color.parseColor("#000000"));
        int textColor = isExcel ? Color.WHITE
                : (isAppTheme ? AppSettings.getAppColorByKey(ctx, AppColorConfig.KEY_PRIMARY_TEXT) : Color.parseColor("#E0E0E0"));
        int accentColor = isExcel ? Color.parseColor("#AED581")
                : (isAppTheme ? AppSettings.getAppColorByKey(ctx, AppColorConfig.KEY_ACCENT) : Color.parseColor("#4DB6AC"));
        int dividerColor = isExcel ? Color.BLACK
                : (isAppTheme ? AppSettings.getAppColorByKey(ctx, AppColorConfig.KEY_DIVIDER) : Color.parseColor("#262626"));
        int iconColor = isExcel ? Color.WHITE
                : (isAppTheme ? AppSettings.getAppColorByKey(ctx, AppColorConfig.KEY_SECONDARY_TEXT) : Color.parseColor("#9E9E9E"));

        h.itemView.setBackgroundColor(bgColor);
        h.divider.setBackgroundColor(dividerColor);
        h.tvCheckedMark.setVisibility(View.GONE);
        h.btnMenu.setVisibility(View.VISIBLE);
        h.btnMenu.setColorFilter(iconColor);
        h.tvText.setPaintFlags(h.tvText.getPaintFlags() & (~Paint.STRIKE_THRU_TEXT_FLAG));
        h.tvText.setTextColor(textColor);
        h.tvText.setTextSize(TypedValue.COMPLEX_UNIT_SP, 12.5f);

        int type = row.viewType;
        if (type == TYPE_DARK_TOP_BANNER) {
            h.tvText.setText(table.getTopBannerText());
            View.OnClickListener editBanner = v -> { if (listener != null) listener.onTopRowEditClicked(TOP_ROW_BANNER); };
            h.itemView.setOnClickListener(editBanner);
            h.btnMenu.setOnClickListener(editBanner);
        } else if (type == TYPE_DARK_TOP_DATE) {
            if (isExcel) {
                h.itemView.setBackgroundColor(Color.parseColor("#FFF9D6"));
                h.tvText.setTextColor(Color.parseColor("#111111"));
                h.btnMenu.setColorFilter(Color.parseColor("#555555"));
            }
            String override = table.getTopDateOverride();
            String full = !override.isEmpty() ? override : DailyStatsTemplateProvider.formatSqlDateToShort(currentSqlDate);
            Matcher m = SHORT_DATE_PATTERN.matcher(full);
            if (m.find() && !isExcel) {
                SpannableString span = new SpannableString(full);
                span.setSpan(new ForegroundColorSpan(accentColor), m.start(1), m.end(1), Spanned.SPAN_EXCLUSIVE_EXCLUSIVE);
                h.tvText.setText(span);
            } else {
                h.tvText.setText(full);
            }
            View.OnClickListener editDate = v -> { if (listener != null) listener.onTopRowEditClicked(TOP_ROW_DATE); };
            h.itemView.setOnClickListener(editDate);
            h.btnMenu.setOnClickListener(editDate);
        } else if (type == TYPE_GAMING_EMPTY_HINT) {
            h.btnMenu.setVisibility(View.GONE);
            h.tvText.setText("No games added yet — tap here or \"+ Add Game\" to add a game (e.g. 1. CS2 -> /x')");
            h.tvText.setTextColor(accentColor);
            h.itemView.setOnClickListener(v -> { if (listener != null) listener.onGamingAddGameClicked(); });
        } else if (type == TYPE_READING_EMPTY_HINT) {
            h.btnMenu.setVisibility(View.GONE);
            h.tvText.setText("No books added yet — tap here or \"+ Add Book\" to add a book");
            h.tvText.setTextColor(accentColor);
            h.itemView.setOnClickListener(v -> { if (listener != null) listener.onReadingAddBookClicked(); });
        } else if (type == TYPE_HOBBY_EMPTY_HINT) {
            h.btnMenu.setVisibility(View.GONE);
            h.tvText.setText("No hobbies added yet — tap here or \"+ Add Hobby\" to add one");
            h.tvText.setTextColor(accentColor);
            h.itemView.setOnClickListener(v -> { if (listener != null) listener.onHobbyAddClicked(); });
        } else if (type == TYPE_DARK_TOP_TOTAL) {
            if (isExcel) {
                h.itemView.setBackgroundColor(Color.parseColor("#FFF9D6"));
                h.tvText.setTextColor(Color.parseColor("#111111"));
                h.btnMenu.setColorFilter(Color.parseColor("#555555"));
            }
            boolean isReading = table.isReadingMode();
            int totalVal = isReading ? table.getTotalPages() : table.getTotalMinutes();
            String valStr = isReading
                    ? table.getFormattedPagesExpression()
                    : ((table.isGamingMode() || table.isHobbyMode())
                        ? table.getFormattedTimeExpression()
                        : (totalVal > 0 ? StatsDurationParser.formatMinutes(totalVal) : ""));
            String tgt = table.getTopTotalTarget();
            String full = table.getTopTotalLabel() + "\n-> " + valStr + (tgt.isEmpty() ? "" : "/" + tgt);

            if (totalVal > 0) {
                SpannableString span = new SpannableString(full);
                int idx = full.indexOf(valStr);
                if (idx >= 0) {
                    int spanColor = isExcel ? Color.parseColor("#0D520D") : accentColor;
                    span.setSpan(new ForegroundColorSpan(spanColor), idx, idx + valStr.length(), Spanned.SPAN_EXCLUSIVE_EXCLUSIVE);
                }
                h.tvText.setText(span);
            } else {
                h.tvText.setText(full);
            }
            h.itemView.setOnClickListener(v -> { if (listener != null) listener.onSumaClicked(); });
            h.btnMenu.setOnClickListener(v -> { if (listener != null) listener.onTopRowEditClicked(TOP_ROW_TOTAL); });
            h.itemView.setOnLongClickListener(v -> { if (listener != null) listener.onTopRowEditClicked(TOP_ROW_TOTAL); return true; });
        } else if (type == TYPE_GENERAL_NAUKA_SECTION_HEADER) {
            int checked = table.getNaukaCheckedCount();
            int total = table.getNaukaTotalCount();
            int naukaMins = table.getNaukaSubcategoriesMinutes();
            String countStr = "- - -> " + checked + "/" + total;
            String timeSuffix = naukaMins > 0 ? "  (" + StatsDurationParser.formatMinutes(naukaMins) + ")" : "";
            String full = table.getNaukaSectionLabel() + "\n" + countStr + timeSuffix;
            SpannableString span = new SpannableString(full);
            if (naukaMins > 0) {
                String tStr = StatsDurationParser.formatMinutes(naukaMins);
                int idx = full.lastIndexOf(tStr);
                if (idx >= 0) span.setSpan(new ForegroundColorSpan(accentColor), idx, idx + tStr.length(), Spanned.SPAN_EXCLUSIVE_EXCLUSIVE);
            }
            h.tvText.setText(span);
            View.OnClickListener editLabel = v -> { if (listener != null) listener.onGeneralNaukaSectionLabelEditClicked(); };
            h.itemView.setOnClickListener(editLabel);
            h.btnMenu.setOnClickListener(editLabel);
        } else if (type == TYPE_DARK_CATEGORY_HEADER) {
            LearningCategory cat = row.category;
            String baseLine = (table.isGeneralStatsMode() && cat.getNumber() == 0)
                    ? cat.getName() + "\n- - -> " + table.getOgolneCheckedCount() + "/" + table.getOgolneTotalCount()
                    : cat.getDarkDisplayText();
            String collapseTag = cat.isCollapsed() ? " [+]" : "";
            int catMins = cat.getTotalMinutes();
            String catTimeSuffix = catMins > 0 ? "  (" + StatsDurationParser.formatMinutes(catMins) + ")" : "";
            String full = baseLine + catTimeSuffix + collapseTag;

            if (catMins > 0) {
                SpannableString span = new SpannableString(full);
                String tStr = StatsDurationParser.formatMinutes(catMins);
                int idx = full.lastIndexOf(tStr);
                if (idx >= 0) span.setSpan(new ForegroundColorSpan(accentColor), idx, idx + tStr.length(), Spanned.SPAN_EXCLUSIVE_EXCLUSIVE);
                h.tvText.setText(span);
            } else {
                h.tvText.setText(full);
            }
            h.itemView.setOnClickListener(v -> { if (listener != null) listener.onToggleCategoryCollapse(cat); });
            h.itemView.setOnLongClickListener(v -> { if (listener != null) listener.onCategoryMenuClicked(h.btnMenu, cat); return true; });
            h.btnMenu.setOnClickListener(v -> { if (listener != null) listener.onCategoryMenuClicked(v, cat); });
        } else if (type == TYPE_DARK_FOOTER_SUMA) {
            boolean isReading = table.isReadingMode();
            int mins = table.isGeneralStatsMode() ? table.getNaukaSubcategoriesMinutes() : table.getTotalMinutes();
            int pages = table.getTotalPages();
            String tgt = table.getTopTotalTarget();
            String valStr;
            if (isReading) {
                String pExpr = pages > 0 ? table.getFormattedPagesExpression() : "0";
                valStr = pExpr + (tgt.isEmpty() ? "" : "/" + tgt) + " str.";
                int tsMins = table.getTotalTimeStampMinutes();
                if (tsMins > 0) valStr += "  (" + StatsDurationParser.formatMinutes(tsMins) + ")";
            } else {
                String expr = ((table.isGamingMode() || table.isHobbyMode()) && mins > 0)
                        ? table.getFormattedTimeExpression()
                        : (mins > 0 ? StatsDurationParser.formatMinutes(mins) : "0'");
                valStr = expr + (tgt.isEmpty() ? "" : "/" + tgt);
                if (pages > 0) valStr += "  (" + pages + " str.)";
            }
            String label = table.getSumaLabel();
            String full = (label.endsWith(":") ? label : label + ":") + "\n-> " + valStr;
            SpannableString span = new SpannableString(full);
            int idx = full.indexOf(valStr);
            if (idx >= 0 && (mins > 0 || (isReading && pages > 0))) {
                span.setSpan(new ForegroundColorSpan(accentColor), idx, idx + valStr.length(), Spanned.SPAN_EXCLUSIVE_EXCLUSIVE);
            }
            h.tvText.setText(span);
            h.itemView.setOnClickListener(v -> { if (listener != null) listener.onSumaClicked(); });
            h.btnMenu.setOnClickListener(v -> { if (listener != null) listener.onSumaEditClicked(); });
        } else if (type == TYPE_DARK_FOOTER_KOMENTARZ) {
            String comment = table.getComment() != null ? table.getComment().trim() : "";
            String valStr = comment.isEmpty() ? "(tap to add comment...)" : comment;
            String label = table.getKomentarzLabel();
            h.tvText.setText((label.endsWith(":") ? label : label + ":") + "\n-> " + valStr);
            View.OnClickListener openComment = v -> { if (listener != null) listener.onKomentarzClicked(); };
            h.itemView.setOnClickListener(openComment);
            h.btnMenu.setOnClickListener(openComment);
        }
    }

    private void bindDarkSubcategory(DarkSubcategoryVH h, LearningCategory cat, LearningSubcategory sub) {
        Context ctx = h.itemView.getContext();
        boolean isAppTheme = (uiStyleMode == DailyStatsStorage.STYLE_APP_THEME);

        int bgColor = isAppTheme ? AppSettings.getAppColorByKey(ctx, AppColorConfig.KEY_CARD_BG) : Color.parseColor("#000000");
        int primaryText = isAppTheme ? AppSettings.getAppColorByKey(ctx, AppColorConfig.KEY_PRIMARY_TEXT) : Color.parseColor("#E8E8E8");
        int activityText = isAppTheme ? AppSettings.getAppColorByKey(ctx, AppColorConfig.KEY_PRIMARY_TEXT) : Color.parseColor("#D6D6D6");
        int mutedText = isAppTheme ? AppSettings.getAppColorByKey(ctx, AppColorConfig.KEY_SECONDARY_TEXT) : Color.parseColor("#B5B5B5");
        int dimmedChecked = isAppTheme ? AppSettings.getAppColorByKey(ctx, AppColorConfig.KEY_SECONDARY_TEXT) : Color.parseColor("#6E6E6E");
        int accentColor = isAppTheme ? AppSettings.getAppColorByKey(ctx, AppColorConfig.KEY_ACCENT) : Color.parseColor("#4DB6AC");
        int dividerColor = isAppTheme ? AppSettings.getAppColorByKey(ctx, AppColorConfig.KEY_DIVIDER) : Color.parseColor("#262626");
        int plusColor = isAppTheme ? AppSettings.getAppColorByKey(ctx, AppColorConfig.KEY_SECONDARY_TEXT) : Color.parseColor("#666666");

        h.root.setBackgroundColor(bgColor);
        h.divider.setBackgroundColor(dividerColor);

        String suffix = (table.isGamingMode() || table.isReadingMode()) ? "" : ":";
        String subTitle;
        if (sub.getName().trim().isEmpty()) subTitle = sub.getNumber();
        else if (sub.getNumber().trim().isEmpty()) subTitle = sub.getName() + suffix;
        else subTitle = sub.getNumber() + ". " + sub.getName() + suffix;

        h.tvTitle.setText(subTitle);
        if (sub.isChecked()) {
            h.tvTitle.setTextColor(dimmedChecked);
            h.tvTitle.setPaintFlags(h.tvTitle.getPaintFlags() | Paint.STRIKE_THRU_TEXT_FLAG);
            h.tvCheck.setVisibility(View.VISIBLE);
            h.tvCheck.setTextColor(dimmedChecked);
            h.btnMenu.setVisibility(View.GONE);
        } else {
            h.tvTitle.setTextColor(primaryText);
            h.tvTitle.setPaintFlags(h.tvTitle.getPaintFlags() & (~Paint.STRIKE_THRU_TEXT_FLAG));
            h.tvCheck.setVisibility(View.GONE);
            h.btnMenu.setVisibility(View.VISIBLE);
            h.btnMenu.setColorFilter(mutedText);
        }

        View.OnClickListener openActions = v -> { if (listener != null) listener.onSubcategoryLongPressed(cat, sub); };
        h.tvTitle.setOnClickListener(openActions);
        h.tvTitle.setOnLongClickListener(v -> { if (listener != null) listener.onSubcategoryLongPressed(cat, sub); return true; });
        h.btnMenu.setOnClickListener(openActions);
        h.tvCheck.setOnClickListener(v -> { if (listener != null) listener.onSubcategoryCheckToggled(cat, sub); });

        h.llActivities.removeAllViews();
        int padTopAct = dpToPx(ctx, 5);
        int padMetricV = dpToPx(ctx, 3);
        int padEnd = dpToPx(ctx, 2);

        TypedValue outVal = new TypedValue();
        ctx.getTheme().resolveAttribute(android.R.attr.selectableItemBackground, outVal, true);

        List<LearningActivityRow> acts = sub.getActivities();
        for (int i = 0; i < acts.size(); i++) {
            LearningActivityRow act = acts.get(i);
            String actName = act.getName().trim();
            if (!actName.isEmpty()) {
                TextView tvAct = new TextView(ctx);
                tvAct.setText(actName.endsWith(":") ? actName : actName + ":");
                tvAct.setTextSize(TypedValue.COMPLEX_UNIT_SP, 12.5f);
                tvAct.setTextColor(sub.isChecked() ? dimmedChecked : activityText);
                if (sub.isChecked()) tvAct.setPaintFlags(tvAct.getPaintFlags() | Paint.STRIKE_THRU_TEXT_FLAG);
                tvAct.setPadding(0, i == 0 ? dpToPx(ctx, 2) : padTopAct, 0, dpToPx(ctx, 2));
                tvAct.setBackgroundResource(outVal.resourceId);
                tvAct.setOnClickListener(v -> { if (listener != null) listener.onActivityEditClicked(cat, sub, act); });
                tvAct.setOnLongClickListener(v -> { if (listener != null) listener.onActivityEditClicked(cat, sub, act); return true; });
                h.llActivities.addView(tvAct);
            }

            for (LearningMetric metric : act.getMetrics()) {
                LinearLayout mRow = new LinearLayout(ctx);
                mRow.setOrientation(LinearLayout.HORIZONTAL);
                mRow.setGravity(Gravity.CENTER_VERTICAL);
                mRow.setPadding(0, padMetricV, padEnd, padMetricV);
                mRow.setMinimumHeight(dpToPx(ctx, 26));
                mRow.setBackgroundResource(outVal.resourceId);

                boolean hasData = metric.hasLoggedData();
                boolean met = metric.isTargetMet();

                TextView tvLine = new TextView(ctx);
                tvLine.setText("-> " + metric.getDisplayText());
                tvLine.setTextSize(TypedValue.COMPLEX_UNIT_SP, 12.5f);
                if (sub.isChecked()) {
                    tvLine.setTextColor(dimmedChecked);
                    tvLine.setPaintFlags(tvLine.getPaintFlags() | Paint.STRIKE_THRU_TEXT_FLAG);
                } else if (hasData) {
                    tvLine.setTextColor(accentColor);
                    tvLine.setTypeface(null, Typeface.BOLD);
                } else {
                    tvLine.setTextColor(mutedText);
                }
                tvLine.setLayoutParams(new LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f));
                mRow.addView(tvLine);

                TextView tvCue = new TextView(ctx);
                tvCue.setText(met ? "✓" : "+");
                tvCue.setTextSize(TypedValue.COMPLEX_UNIT_SP, 12.5f);
                tvCue.setTypeface(null, Typeface.BOLD);
                tvCue.setTextColor(met ? accentColor : plusColor);
                tvCue.setPadding(dpToPx(ctx, 8), 0, dpToPx(ctx, 4), 0);
                mRow.addView(tvCue);

                if (!table.isGeneralStatsMode()) {
                    TextView tvTimerBtn = new TextView(ctx);
                    tvTimerBtn.setText("\u23F1");
                    tvTimerBtn.setTextSize(TypedValue.COMPLEX_UNIT_SP, 14f);
                    tvTimerBtn.setTextColor(getTimerAccentForTable(ctx));
                    tvTimerBtn.setPadding(dpToPx(ctx, 10), dpToPx(ctx, 2), dpToPx(ctx, 6), dpToPx(ctx, 2));
                    tvTimerBtn.setBackgroundResource(outVal.resourceId);
                    tvTimerBtn.setOnClickListener(v -> {
                        if (listener != null) listener.onStartTimerClicked(cat, sub, act, metric);
                    });
                    mRow.addView(tvTimerBtn);
                }

                mRow.setOnClickListener(v -> { if (listener != null) listener.onMetricClicked(cat, sub, act, metric); });
                h.llActivities.addView(mRow);
            }
        }

        if (h.tvComment != null) {
            if (table.isGamingMode()) {
                String gameComment = sub.getComment() != null ? sub.getComment().trim() : "";
                h.tvComment.setVisibility(View.VISIBLE);
                if (gameComment.isEmpty()) {
                    h.tvComment.setText("+ Add comment...");
                    h.tvComment.setTextColor(sub.isChecked() ? dimmedChecked : plusColor);
                    h.tvComment.setTextSize(TypedValue.COMPLEX_UNIT_SP, 11.5f);
                    h.tvComment.setPaintFlags(h.tvComment.getPaintFlags() & (~Paint.STRIKE_THRU_TEXT_FLAG));
                } else {
                    String prefix = "Komentarz: ";
                    String full = prefix + gameComment;
                    SpannableString span = new SpannableString(full);
                    int prefixColor = sub.isChecked() ? dimmedChecked : accentColor;
                    span.setSpan(new ForegroundColorSpan(prefixColor), 0, prefix.length(), Spanned.SPAN_EXCLUSIVE_EXCLUSIVE);
                    h.tvComment.setTextColor(sub.isChecked() ? dimmedChecked : activityText);
                    h.tvComment.setText(span);
                    h.tvComment.setTextSize(TypedValue.COMPLEX_UNIT_SP, 12f);
                    if (sub.isChecked()) {
                        h.tvComment.setPaintFlags(h.tvComment.getPaintFlags() | Paint.STRIKE_THRU_TEXT_FLAG);
                    } else {
                        h.tvComment.setPaintFlags(h.tvComment.getPaintFlags() & (~Paint.STRIKE_THRU_TEXT_FLAG));
                    }
                }
                h.tvComment.setOnClickListener(v -> {
                    if (listener != null) listener.onGameCommentClicked(cat, sub);
                });
            } else {
                h.tvComment.setVisibility(View.GONE);
                h.tvComment.setOnClickListener(null);
            }
        }

        int subMins = sub.getTotalMinutes();
        int subPages = sub.getTotalPages();
        boolean showOgolne = (subMins > 0 || subPages > 0)
                && !table.isGamingMode()
                && !table.isReadingMode()
                && (table.isHobbyMode() || !table.isGeneralStatsMode() || acts.size() > 1);
        if (showOgolne) {
            String ogLabel = sub.getOgolneLabel();
            StringBuilder sb = new StringBuilder(ogLabel.endsWith(":") ? ogLabel : ogLabel + ":");
            if (subPages > 0) sb.append("\n-> ").append(subPages).append(" str.");
            if (subMins > 0) sb.append("\n-> ").append(StatsDurationParser.formatMinutes(subMins)).append("/20'");
            h.tvSummary.setText(sb.toString());
            h.tvSummary.setTextColor(sub.isChecked() ? dimmedChecked : accentColor);
            h.tvSummary.setVisibility(View.VISIBLE);
            h.tvSummary.setOnClickListener(v -> { if (listener != null) listener.onSubcategoryOgolneEditClicked(cat, sub); });
        } else {
            h.tvSummary.setVisibility(View.GONE);
            h.tvSummary.setOnClickListener(null);
        }
    }

    private void bindExcelCategoryHeader(CategoryHeaderVH h, LearningCategory cat) {
        int bgColor = safeParseColor(cat.getBgColorHex(), Color.GRAY);
        int textColor = getContrastTextColor(bgColor);

        h.root.setBackgroundColor(Color.BLACK);
        h.inner.setBackgroundColor(bgColor);

        String arrow = cat.isCollapsed() ? "▶ " : "▼ ";
        String title = (table.isGeneralStatsMode() && cat.getNumber() == 0)
                ? cat.getName() + " (- - -> " + table.getOgolneCheckedCount() + "/" + table.getOgolneTotalCount() + ")"
                : cat.getName();
        h.tvTitle.setText(arrow + title);
        h.tvTitle.setTextColor(textColor);

        int mins = cat.getTotalMinutes();
        int pages = cat.getTotalPages();
        StringBuilder summary = new StringBuilder();
        if (mins > 0) summary.append(StatsDurationParser.formatMinutes(mins));
        if (pages > 0) {
            if (summary.length() > 0) summary.append(" | ");
            summary.append(pages).append(" str.");
        }
        h.tvSummary.setText(summary.toString());
        h.tvSummary.setTextColor(textColor);

        h.itemView.setOnClickListener(v -> {
            if (listener != null) listener.onToggleCategoryCollapse(cat);
        });
        h.itemView.setOnLongClickListener(v -> {
            if (listener != null) listener.onCategoryMenuClicked(h.itemView, cat);
            return true;
        });
    }

    private void bindExcelSubcategoryCard(SubcategoryCardVH h, LearningCategory cat, LearningSubcategory sub) {
        Context ctx = h.itemView.getContext();
        int catBg = safeParseColor(cat.getBgColorHex(), Color.LTGRAY);
        int borderColor = Color.BLACK;
        int baseTextColor = getContrastTextColor(catBg);

        h.root.setBackgroundColor(borderColor);
        h.rowContainer.setBackgroundColor(catBg);
        h.div1.setBackgroundColor(borderColor);
        h.div2.setBackgroundColor(borderColor);

        h.tvNum.setText(sub.getNumber());
        h.tvNum.setTextColor(baseTextColor);

        int subMins = sub.getTotalMinutes();
        String nameLabel = sub.getName();
        if (subMins > 0) {
            nameLabel = nameLabel + "\n(" + StatsDurationParser.formatMinutes(subMins) + ")";
        }
        h.tvName.setText(nameLabel);
        h.tvName.setTextColor(baseTextColor);
        if (sub.isChecked()) {
            h.tvName.setPaintFlags(h.tvName.getPaintFlags() | Paint.STRIKE_THRU_TEXT_FLAG);
        } else {
            h.tvName.setPaintFlags(h.tvName.getPaintFlags() & (~Paint.STRIKE_THRU_TEXT_FLAG));
        }

        View.OnClickListener openSubMenu = v -> {
            if (listener != null) listener.onSubcategoryLongPressed(cat, sub);
        };
        View.OnLongClickListener subLongClick = v -> {
            if (listener != null) listener.onSubcategoryLongPressed(cat, sub);
            return true;
        };
        h.tvNum.setOnClickListener(openSubMenu);
        h.tvNum.setOnLongClickListener(subLongClick);
        h.tvName.setOnClickListener(openSubMenu);
        h.tvName.setOnLongClickListener(subLongClick);

        h.llActivities.removeAllViews();
        int oneDp = dpToPx(ctx, 1);
        int padH = dpToPx(ctx, 6);
        int padV = dpToPx(ctx, 4);
        int minCellH = dpToPx(ctx, 30);

        List<LearningActivityRow> acts = sub.getActivities();
        for (int i = 0; i < acts.size(); i++) {
            LearningActivityRow act = acts.get(i);
            if (i > 0) {
                View hDiv = new View(ctx);
                hDiv.setBackgroundColor(borderColor);
                h.llActivities.addView(hDiv, new LinearLayout.LayoutParams(
                        LinearLayout.LayoutParams.MATCH_PARENT, oneDp));
            }

            int rowBg = (act.getOverrideBgHex() != null)
                    ? safeParseColor(act.getOverrideBgHex(), catBg)
                    : catBg;
            int rowTextColor = getContrastTextColor(rowBg);

            LinearLayout actRow = new LinearLayout(ctx);
            actRow.setOrientation(LinearLayout.HORIZONTAL);
            actRow.setBackgroundColor(rowBg);
            actRow.setLayoutParams(new LinearLayout.LayoutParams(
                    LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT));

            boolean showActivityCol = !act.getName().trim().isEmpty();
            if (showActivityCol) {
                TextView tvAct = new TextView(ctx);
                tvAct.setText(act.getName());
                tvAct.setTextColor(rowTextColor);
                tvAct.setTextSize(TypedValue.COMPLEX_UNIT_SP, 12);
                tvAct.setTypeface(null, Typeface.BOLD);
                tvAct.setGravity(Gravity.CENTER);
                tvAct.setPadding(padH, padV, padH, padV);
                tvAct.setMinHeight(minCellH);
                tvAct.setLayoutParams(new LinearLayout.LayoutParams(
                        0, LinearLayout.LayoutParams.MATCH_PARENT, 1.05f));

                tvAct.setOnClickListener(v -> {
                    if (listener != null) listener.onActivityEditClicked(cat, sub, act);
                });
                tvAct.setOnLongClickListener(subLongClick);
                actRow.addView(tvAct);

                View vDiv = new View(ctx);
                vDiv.setBackgroundColor(borderColor);
                actRow.addView(vDiv, new LinearLayout.LayoutParams(oneDp, LinearLayout.LayoutParams.MATCH_PARENT));
            }

            LinearLayout metricsCol = new LinearLayout(ctx);
            metricsCol.setOrientation(LinearLayout.VERTICAL);
            metricsCol.setLayoutParams(new LinearLayout.LayoutParams(
                    0, LinearLayout.LayoutParams.WRAP_CONTENT, showActivityCol ? 1.15f : 2.2f));

            List<LearningMetric> metrics = act.getMetrics();
            for (int j = 0; j < metrics.size(); j++) {
                LearningMetric metric = metrics.get(j);
                if (j > 0) {
                    View mDiv = new View(ctx);
                    mDiv.setBackgroundColor(borderColor);
                    metricsCol.addView(mDiv, new LinearLayout.LayoutParams(
                            LinearLayout.LayoutParams.MATCH_PARENT, oneDp));
                }

                LinearLayout metricCell = new LinearLayout(ctx);
                metricCell.setOrientation(LinearLayout.HORIZONTAL);
                metricCell.setGravity(Gravity.CENTER_VERTICAL);
                metricCell.setMinimumHeight(minCellH);
                metricCell.setPadding(padH, padV, padH, padV);

                boolean hasData = metric.hasLoggedData();
                boolean met = metric.isTargetMet();

                if (met) {
                    metricCell.setBackgroundColor(Color.argb(65, 0, 120, 0));
                } else if (hasData) {
                    metricCell.setBackgroundColor(Color.argb(35, 255, 255, 255));
                }

                TextView tvVal = new TextView(ctx);
                String disp = metric.getDisplayText();
                tvVal.setText(disp.isEmpty() ? " " : disp);
                tvVal.setTextColor(rowTextColor);
                tvVal.setTextSize(TypedValue.COMPLEX_UNIT_SP, 11.5f);
                tvVal.setTypeface(null, hasData ? Typeface.BOLD : Typeface.NORMAL);
                tvVal.setGravity(Gravity.CENTER);
                tvVal.setLayoutParams(new LinearLayout.LayoutParams(
                        0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f));
                metricCell.addView(tvVal);

                TextView tvPlus = new TextView(ctx);
                tvPlus.setText(met ? "✓" : "+");
                tvPlus.setTextColor(rowTextColor);
                tvPlus.setTextSize(TypedValue.COMPLEX_UNIT_SP, 12);
                tvPlus.setTypeface(null, Typeface.BOLD);
                tvPlus.setPadding(dpToPx(ctx, 4), 0, 0, 0);
                metricCell.addView(tvPlus);

                if (!table.isGeneralStatsMode()) {
                    TextView tvTimerBtn = new TextView(ctx);
                    tvTimerBtn.setText("\u23F1");
                    tvTimerBtn.setTextSize(TypedValue.COMPLEX_UNIT_SP, 13f);
                    tvTimerBtn.setTextColor(rowTextColor);
                    tvTimerBtn.setPadding(dpToPx(ctx, 8), dpToPx(ctx, 2), dpToPx(ctx, 4), dpToPx(ctx, 2));
                    tvTimerBtn.setOnClickListener(v -> {
                        if (listener != null) listener.onStartTimerClicked(cat, sub, act, metric);
                    });
                    metricCell.addView(tvTimerBtn);
                }

                metricCell.setOnClickListener(v -> {
                    if (listener != null) {
                        listener.onMetricClicked(cat, sub, act, metric);
                    }
                });

                metricsCol.addView(metricCell, new LinearLayout.LayoutParams(
                        LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT));
            }

            actRow.addView(metricsCol);
            h.llActivities.addView(actRow);
        }

        if (table.isGamingMode()) {
            View cDiv = new View(ctx);
            cDiv.setBackgroundColor(borderColor);
            h.llActivities.addView(cDiv, new LinearLayout.LayoutParams(
                    LinearLayout.LayoutParams.MATCH_PARENT, oneDp));

            String gameComment = sub.getComment() != null ? sub.getComment().trim() : "";
            TextView tvCommentCell = new TextView(ctx);
            tvCommentCell.setText(gameComment.isEmpty() ? "+ Add comment..." : ("Komentarz: " + gameComment));
            tvCommentCell.setTextColor(gameComment.isEmpty()
                    ? ColorUtils.setAlphaComponent(baseTextColor, 175)
                    : baseTextColor);
            tvCommentCell.setTextSize(TypedValue.COMPLEX_UNIT_SP, 11f);
            tvCommentCell.setPadding(padH, padV, padH, padV);
            tvCommentCell.setMinimumHeight(dpToPx(ctx, 26));
            tvCommentCell.setGravity(Gravity.CENTER_VERTICAL);
            tvCommentCell.setBackgroundColor(catBg);
            if (sub.isChecked() && !gameComment.isEmpty()) {
                tvCommentCell.setPaintFlags(tvCommentCell.getPaintFlags() | Paint.STRIKE_THRU_TEXT_FLAG);
            }
            tvCommentCell.setOnClickListener(v -> {
                if (listener != null) listener.onGameCommentClicked(cat, sub);
            });
            h.llActivities.addView(tvCommentCell, new LinearLayout.LayoutParams(
                    LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT));
        }
    }

    private void bindExcelFooter(FooterRowVH h, boolean isSuma) {
        h.root.setBackgroundColor(Color.BLACK);
        h.rowContainer.setBackgroundColor(Color.parseColor("#FFF9D6"));
        h.div.setBackgroundColor(Color.BLACK);
        h.tvLabel.setTextColor(Color.parseColor("#111111"));
        h.tvValue.setTextColor(Color.parseColor("#111111"));

        if (isSuma) {
            h.tvLabel.setText(table.getSumaLabel());
            int totalMins = table.isGeneralStatsMode() ? table.getNaukaSubcategoriesMinutes() : table.getTotalMinutes();
            int totalPages = table.getTotalPages();
            String tgt = table.getTopTotalTarget();
            StringBuilder sb = new StringBuilder();
            if (table.isReadingMode()) {
                sb.append(totalPages > 0 ? table.getFormattedPagesExpression() : "0");
                if (!tgt.isEmpty()) sb.append(" / ").append(tgt);
                sb.append(" str.");
                int tsMins = table.getTotalTimeStampMinutes();
                if (tsMins > 0) sb.append("  (").append(StatsDurationParser.formatMinutes(tsMins)).append(")");
            } else {
                String expr = ((table.isGamingMode() || table.isHobbyMode()) && totalMins > 0)
                        ? table.getFormattedTimeExpression()
                        : (totalMins > 0 ? StatsDurationParser.formatMinutes(totalMins) : "0'");
                sb.append(expr);
                if (!tgt.isEmpty()) sb.append(" / ").append(tgt);
                if (totalPages > 0) sb.append("  (").append(totalPages).append(" str.)");
            }
            h.tvValue.setText(sb.toString());
            h.itemView.setOnClickListener(v -> { if (listener != null) listener.onSumaClicked(); });
            h.itemView.setOnLongClickListener(v -> { if (listener != null) listener.onSumaEditClicked(); return true; });
        } else {
            h.tvLabel.setText(table.getKomentarzLabel());
            String c = table.getComment() != null ? table.getComment().trim() : "";
            h.tvValue.setText(c.isEmpty() ? "(Tap to add comment...)" : c);
            h.itemView.setOnClickListener(v -> { if (listener != null) listener.onKomentarzClicked(); });
        }
    }

    private int getTimerAccentForTable(Context ctx) {
        if (table.isReadingMode()) return TimerManager.getSectionTimerColor(ctx, DailyStatSection.READING_BOOKS);
        if (table.isHobbyMode()) return TimerManager.getSectionTimerColor(ctx, DailyStatSection.HOBBY);
        if (table.isGamingMode()) return TimerManager.getSectionTimerColor(ctx, DailyStatSection.GAMING);
        return TimerManager.getSectionTimerColor(ctx, DailyStatSection.LEARNING);
    }

    private int safeParseColor(String hex, int fallback) {
        try {
            return Color.parseColor(hex);
        } catch (Exception e) {
            return fallback;
        }
    }

    private int getContrastTextColor(int bgColor) {
        double darkness = 1 - (0.299 * Color.red(bgColor)
                + 0.587 * Color.green(bgColor)
                + 0.114 * Color.blue(bgColor)) / 255.0;
        return darkness > 0.62 ? Color.WHITE : Color.parseColor("#111111");
    }

    private int dpToPx(Context context, int dp) {
        return Math.round(TypedValue.applyDimension(
                TypedValue.COMPLEX_UNIT_DIP, dp, context.getResources().getDisplayMetrics()));
    }

    static class GeneralSummaryVH extends RecyclerView.ViewHolder {
        final View root;
        final LinearLayout llRows;
        final ImageButton btnMenu;
        final View divider;

        GeneralSummaryVH(@NonNull View itemView) {
            super(itemView);
            root = itemView.findViewById(R.id.generalSummaryRoot);
            llRows = itemView.findViewById(R.id.llGeneralSummaryRows);
            btnMenu = itemView.findViewById(R.id.btnGeneralSummaryMenu);
            divider = itemView.findViewById(R.id.viewGeneralSummaryDivider);
        }
    }

    static class DarkSimpleRowVH extends RecyclerView.ViewHolder {
        final TextView tvText;
        final TextView tvCheckedMark;
        final ImageButton btnMenu;
        final View divider;

        DarkSimpleRowVH(@NonNull View itemView) {
            super(itemView);
            tvText = itemView.findViewById(R.id.tvDailyStatItemText);
            tvCheckedMark = itemView.findViewById(R.id.tvDailyStatCheckedMark);
            btnMenu = itemView.findViewById(R.id.btnDailyStatItemMenu);
            divider = itemView.findViewById(R.id.viewDailyStatDivider);
        }
    }

    static class DarkSubcategoryVH extends RecyclerView.ViewHolder {
        final View root;
        final TextView tvTitle;
        final TextView tvCheck;
        final ImageButton btnMenu;
        final LinearLayout llActivities;
        final TextView tvComment;
        final TextView tvSummary;
        final View divider;

        DarkSubcategoryVH(@NonNull View itemView) {
            super(itemView);
            root = itemView.findViewById(R.id.learningDarkSubRoot);
            tvTitle = itemView.findViewById(R.id.tvLearningDarkSubTitle);
            tvCheck = itemView.findViewById(R.id.tvLearningDarkSubCheck);
            btnMenu = itemView.findViewById(R.id.btnLearningDarkSubMenu);
            llActivities = itemView.findViewById(R.id.llLearningDarkActivities);
            tvComment = itemView.findViewById(R.id.tvLearningDarkSubComment);
            tvSummary = itemView.findViewById(R.id.tvLearningDarkSubSummary);
            divider = itemView.findViewById(R.id.viewLearningDarkSubDivider);
        }
    }

    static class CategoryHeaderVH extends RecyclerView.ViewHolder {
        final View root;
        final View inner;
        final TextView tvTitle;
        final TextView tvSummary;

        CategoryHeaderVH(@NonNull View itemView) {
            super(itemView);
            root = itemView.findViewById(R.id.learningCatHeaderRoot);
            inner = itemView.findViewById(R.id.learningCatHeaderInner);
            tvTitle = itemView.findViewById(R.id.tvLearningCatHeaderTitle);
            tvSummary = itemView.findViewById(R.id.tvLearningCatHeaderSummary);
        }
    }

    static class SubcategoryCardVH extends RecyclerView.ViewHolder {
        final View root;
        final View rowContainer;
        final TextView tvNum;
        final TextView tvName;
        final View div1;
        final View div2;
        final LinearLayout llActivities;

        SubcategoryCardVH(@NonNull View itemView) {
            super(itemView);
            root = itemView.findViewById(R.id.learningSubRoot);
            rowContainer = itemView.findViewById(R.id.learningSubRowContainer);
            tvNum = itemView.findViewById(R.id.tvLearningSubNum);
            tvName = itemView.findViewById(R.id.tvLearningSubName);
            div1 = itemView.findViewById(R.id.learningSubDiv1);
            div2 = itemView.findViewById(R.id.learningSubDiv2);
            llActivities = itemView.findViewById(R.id.llLearningActivitiesContainer);
        }
    }

    static class FooterRowVH extends RecyclerView.ViewHolder {
        final View root;
        final View rowContainer;
        final View div;
        final TextView tvLabel;
        final TextView tvValue;

        FooterRowVH(@NonNull View itemView) {
            super(itemView);
            root = itemView.findViewById(R.id.learningFooterRoot);
            rowContainer = itemView.findViewById(R.id.learningFooterRowContainer);
            div = itemView.findViewById(R.id.learningFooterDiv);
            tvLabel = itemView.findViewById(R.id.tvLearningFooterLabel);
            tvValue = itemView.findViewById(R.id.tvLearningFooterValue);
        }
    }
}