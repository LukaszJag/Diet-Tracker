package com.lukaszjag.diet_tracker_android.gui.daily_stats;

import android.content.Context;
import android.graphics.Color;
import android.graphics.Paint;
import android.graphics.Typeface;
import android.util.TypedValue;
import android.view.Gravity;
import android.view.LayoutInflater;
import android.view.View;
import android.view.ViewGroup;
import android.widget.LinearLayout;
import android.widget.TextView;

import androidx.annotation.NonNull;
import androidx.recyclerview.widget.RecyclerView;

import com.lukaszjag.diet_tracker_android.R;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.StatsDurationParser;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.learning.LearningActivityRow;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.learning.LearningCategory;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.learning.LearningExcelTable;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.learning.LearningMetric;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.learning.LearningSubcategory;

import java.util.ArrayList;
import java.util.List;

public class LearningExcelAdapter extends RecyclerView.Adapter<RecyclerView.ViewHolder> {

    private static final int TYPE_CATEGORY_HEADER = 0;
    private static final int TYPE_SUBCATEGORY_CARD = 1;
    private static final int TYPE_FOOTER_SUMA = 2;
    private static final int TYPE_FOOTER_KOMENTARZ = 3;

    public interface OnExcelInteractionListener {
        void onToggleCategoryCollapse(LearningCategory category);
        void onMetricClicked(LearningCategory category, LearningSubcategory subcategory,
                             LearningActivityRow activity, LearningMetric metric);
        void onSubcategoryLongPressed(LearningCategory category, LearningSubcategory subcategory);
        void onSumaClicked();
        void onKomentarzClicked();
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
    private final List<DisplayRow> displayRows = new ArrayList<>();
    private OnExcelInteractionListener listener;
    private boolean useExcelColors = true;

    public void setListener(OnExcelInteractionListener listener) {
        this.listener = listener;
    }

    public void setUseExcelColors(boolean useExcelColors) {
        this.useExcelColors = useExcelColors;
        notifyDataSetChanged();
    }

    public void setTable(LearningExcelTable table) {
        this.table = table != null ? table : new LearningExcelTable();
        rebuildDisplayRows();
    }

    public void rebuildDisplayRows() {
        displayRows.clear();
        for (LearningCategory cat : table.getCategories()) {
            displayRows.add(new DisplayRow(TYPE_CATEGORY_HEADER, cat, null));
            if (!cat.isCollapsed()) {
                for (LearningSubcategory sub : cat.getSubcategories()) {
                    displayRows.add(new DisplayRow(TYPE_SUBCATEGORY_CARD, cat, sub));
                }
            }
        }
        displayRows.add(new DisplayRow(TYPE_FOOTER_SUMA, null, null));
        displayRows.add(new DisplayRow(TYPE_FOOTER_KOMENTARZ, null, null));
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
        if (viewType == TYPE_CATEGORY_HEADER) {
            return new CategoryHeaderVH(inflater.inflate(R.layout.item_learning_category_header, parent, false));
        } else if (viewType == TYPE_SUBCATEGORY_CARD) {
            return new SubcategoryCardVH(inflater.inflate(R.layout.item_learning_excel_subcategory, parent, false));
        } else {
            return new FooterRowVH(inflater.inflate(R.layout.item_learning_footer_row, parent, false));
        }
    }

    @Override
    public void onBindViewHolder(@NonNull RecyclerView.ViewHolder holder, int position) {
        DisplayRow row = displayRows.get(position);
        if (holder instanceof CategoryHeaderVH) {
            bindCategoryHeader((CategoryHeaderVH) holder, row.category);
        } else if (holder instanceof SubcategoryCardVH) {
            bindSubcategoryCard((SubcategoryCardVH) holder, row.category, row.subcategory);
        } else if (holder instanceof FooterRowVH) {
            bindFooter((FooterRowVH) holder, row.viewType == TYPE_FOOTER_SUMA);
        }
    }

    private void bindCategoryHeader(CategoryHeaderVH h, LearningCategory cat) {
        int bgColor = useExcelColors ? safeParseColor(cat.getBgColorHex(), Color.GRAY) : Color.parseColor("#1B1B1B");
        int textColor = useExcelColors ? getContrastTextColor(bgColor) : Color.parseColor("#E8E8E8");
        int borderColor = useExcelColors ? Color.BLACK : Color.parseColor("#333333");

        h.root.setBackgroundColor(borderColor);
        h.inner.setBackgroundColor(bgColor);

        String arrow = cat.isCollapsed() ? "▶ " : "▼ ";
        h.tvTitle.setText(arrow + cat.getName());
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
    }

    private void bindSubcategoryCard(SubcategoryCardVH h, LearningCategory cat, LearningSubcategory sub) {
        Context ctx = h.itemView.getContext();
        int catBg = useExcelColors ? safeParseColor(cat.getBgColorHex(), Color.LTGRAY) : Color.parseColor("#101010");
        int borderColor = useExcelColors ? Color.BLACK : Color.parseColor("#2E2E2E");
        int baseTextColor = useExcelColors ? getContrastTextColor(catBg) : Color.parseColor("#E8E8E8");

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

        View.OnLongClickListener subLongClick = v -> {
            if (listener != null) listener.onSubcategoryLongPressed(cat, sub);
            return true;
        };
        h.tvNum.setOnLongClickListener(subLongClick);
        h.tvName.setOnLongClickListener(subLongClick);
        h.tvName.setOnClickListener(v -> {
            if (listener != null) listener.onSubcategoryLongPressed(cat, sub);
        });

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

            int rowBg = catBg;
            if (useExcelColors && act.getOverrideBgHex() != null) {
                rowBg = safeParseColor(act.getOverrideBgHex(), catBg);
            } else if (!useExcelColors) {
                rowBg = Color.parseColor("#121212");
            }
            int rowTextColor = useExcelColors ? getContrastTextColor(rowBg) : Color.parseColor("#E8E8E8");

            LinearLayout actRow = new LinearLayout(ctx);
            actRow.setOrientation(LinearLayout.HORIZONTAL);
            actRow.setBackgroundColor(rowBg);
            actRow.setLayoutParams(new LinearLayout.LayoutParams(
                    LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT));

            // Column 3: Activity Name
            TextView tvAct = new TextView(ctx);
            tvAct.setText(act.getName());
            tvAct.setTextColor(rowTextColor);
            tvAct.setTextSize(TypedValue.COMPLEX_UNIT_SP, 12);
            tvAct.setTypeface(null, Typeface.BOLD);
            tvAct.setGravity(Gravity.CENTER);
            tvAct.setPadding(padH, padV, padH, padV);
            tvAct.setMinHeight(minCellH);
            LinearLayout.LayoutParams actLp = new LinearLayout.LayoutParams(
                    0, LinearLayout.LayoutParams.MATCH_PARENT, 1.05f);
            tvAct.setLayoutParams(actLp);

            // Tap activity name to edit/add time to its primary time metric
            tvAct.setOnClickListener(v -> {
                if (listener != null && !act.getMetrics().isEmpty()) {
                    LearningMetric preferred = act.getMetrics().get(act.getMetrics().size() - 1);
                    listener.onMetricClicked(cat, sub, act, preferred);
                }
            });
            tvAct.setOnLongClickListener(subLongClick);
            actRow.addView(tvAct);

            // Vertical divider between Column 3 & Column 4
            View vDiv = new View(ctx);
            vDiv.setBackgroundColor(borderColor);
            actRow.addView(vDiv, new LinearLayout.LayoutParams(oneDp, LinearLayout.LayoutParams.MATCH_PARENT));

            // Column 4: Stacked Metric cells
            LinearLayout metricsCol = new LinearLayout(ctx);
            metricsCol.setOrientation(LinearLayout.VERTICAL);
            metricsCol.setLayoutParams(new LinearLayout.LayoutParams(
                    0, LinearLayout.LayoutParams.WRAP_CONTENT, 1.15f));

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

                if (met && useExcelColors) {
                    metricCell.setBackgroundColor(Color.argb(65, 0, 120, 0));
                } else if (hasData && useExcelColors) {
                    metricCell.setBackgroundColor(Color.argb(35, 255, 255, 255));
                }

                TextView tvVal = new TextView(ctx);
                String disp = metric.getDisplayText();
                tvVal.setText(disp.isEmpty() ? " " : disp);
                tvVal.setTextColor(rowTextColor);
                tvVal.setTextSize(TypedValue.COMPLEX_UNIT_SP, 11.5f);
                tvVal.setTypeface(null, hasData ? Typeface.BOLD : Typeface.NORMAL);
                tvVal.setGravity(Gravity.CENTER);
                LinearLayout.LayoutParams valLp = new LinearLayout.LayoutParams(
                        0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f);
                tvVal.setLayoutParams(valLp);
                metricCell.addView(tvVal);

                TextView tvPlus = new TextView(ctx);
                tvPlus.setText(met ? "✓" : "+");
                tvPlus.setTextColor(rowTextColor);
                tvPlus.setTextSize(TypedValue.COMPLEX_UNIT_SP, 12);
                tvPlus.setTypeface(null, Typeface.BOLD);
                tvPlus.setPadding(dpToPx(ctx, 4), 0, 0, 0);
                metricCell.addView(tvPlus);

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
    }

    private void bindFooter(FooterRowVH h, boolean isSuma) {
        int bgColor = useExcelColors ? Color.parseColor("#FFF9D6") : Color.parseColor("#1B1B1B");
        int textColor = useExcelColors ? Color.parseColor("#111111") : Color.parseColor("#E8E8E8");
        int borderColor = useExcelColors ? Color.BLACK : Color.parseColor("#333333");

        h.root.setBackgroundColor(borderColor);
        h.rowContainer.setBackgroundColor(bgColor);
        h.div.setBackgroundColor(borderColor);
        h.tvLabel.setTextColor(textColor);
        h.tvValue.setTextColor(textColor);

        if (isSuma) {
            h.tvLabel.setText("Suma");
            int totalMins = table.getTotalMinutes();
            int totalPages = table.getTotalPages();
            StringBuilder sb = new StringBuilder();
            sb.append(totalMins > 0 ? StatsDurationParser.formatMinutes(totalMins) : "0'");
            sb.append(" / 3\"");
            if (totalPages > 0) {
                sb.append("  (").append(totalPages).append(" str.)");
            }
            h.tvValue.setText(sb.toString());
            h.itemView.setOnClickListener(v -> {
                if (listener != null) listener.onSumaClicked();
            });
        } else {
            h.tvLabel.setText("Komentarz");
            String c = table.getComment() != null ? table.getComment().trim() : "";
            h.tvValue.setText(c.isEmpty() ? "(Tap to add comment...)" : c);
            h.itemView.setOnClickListener(v -> {
                if (listener != null) listener.onKomentarzClicked();
            });
        }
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