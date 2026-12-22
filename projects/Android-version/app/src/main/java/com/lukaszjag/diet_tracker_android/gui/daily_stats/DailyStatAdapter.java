package com.lukaszjag.diet_tracker_android.gui.daily_stats;

import android.content.Context;
import android.graphics.Color;
import android.graphics.Paint;
import android.text.SpannableString;
import android.text.Spanned;
import android.text.style.ForegroundColorSpan;
import android.view.LayoutInflater;
import android.view.View;
import android.view.ViewGroup;
import android.widget.ImageButton;
import android.widget.TextView;

import androidx.annotation.NonNull;
import androidx.recyclerview.widget.RecyclerView;

import com.lukaszjag.diet_tracker_android.R;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.DailyStatItem;
import com.lukaszjag.diet_tracker_android.tools.settings.AppColorConfig;
import com.lukaszjag.diet_tracker_android.tools.settings.AppSettings;

import java.util.ArrayList;
import java.util.List;
import java.util.regex.Matcher;
import java.util.regex.Pattern;

public class DailyStatAdapter extends RecyclerView.Adapter<DailyStatAdapter.ViewHolder> {

    private static final Pattern DATE_LINE_PATTERN = Pattern.compile("^(?:-{4,}\\s*)?(\\d{2}\\.\\d{2}\\.\\d{2})\\s*$");

    public interface OnItemInteractionListener {
        void onItemClick(int position, DailyStatItem item);
        void onItemMenuClick(View anchor, int position, DailyStatItem item);
        void onItemLongClick(int position, DailyStatItem item);
    }

    private final List<DailyStatItem> items = new ArrayList<>();
    private OnItemInteractionListener listener;
    private boolean originalDarkStyle = true;

    public void setListener(OnItemInteractionListener listener) {
        this.listener = listener;
    }

    public void setOriginalDarkStyle(boolean originalDarkStyle) {
        this.originalDarkStyle = originalDarkStyle;
        notifyDataSetChanged();
    }

    public void setItems(List<DailyStatItem> newItems) {
        items.clear();
        if (newItems != null) {
            items.addAll(newItems);
        }
        notifyDataSetChanged();
    }

    public List<DailyStatItem> getItems() {
        return items;
    }

    @NonNull
    @Override
    public ViewHolder onCreateViewHolder(@NonNull ViewGroup parent, int viewType) {
        View v = LayoutInflater.from(parent.getContext())
                .inflate(R.layout.item_daily_stat_row, parent, false);
        return new ViewHolder(v);
    }

    @Override
    public void onBindViewHolder(@NonNull ViewHolder holder, int position) {
        DailyStatItem item = items.get(position);
        Context ctx = holder.itemView.getContext();

        int bgColor;
        int normalTextColor;
        int checkedTextColor;
        int dividerColor;
        int dateHighlightColor;
        int iconColor;

        if (originalDarkStyle) {
            bgColor = Color.parseColor("#000000");
            normalTextColor = Color.parseColor("#E8E8E8");
            checkedTextColor = Color.parseColor("#6E6E6E");
            dividerColor = Color.parseColor("#2A2A2A");
            dateHighlightColor = Color.parseColor("#26A69A");
            iconColor = Color.parseColor("#B0B0B0");
        } else {
            bgColor = AppSettings.getAppColorByKey(ctx, AppColorConfig.KEY_CARD_BG);
            normalTextColor = AppSettings.getAppColorByKey(ctx, AppColorConfig.KEY_PRIMARY_TEXT);
            checkedTextColor = AppSettings.getAppColorByKey(ctx, AppColorConfig.KEY_SECONDARY_TEXT);
            dividerColor = AppSettings.getAppColorByKey(ctx, AppColorConfig.KEY_DIVIDER);
            dateHighlightColor = AppSettings.getAppColorByKey(ctx, AppColorConfig.KEY_ACCENT);
            iconColor = AppSettings.getAppColorByKey(ctx, AppColorConfig.KEY_SECONDARY_TEXT);
        }

        holder.itemView.setBackgroundColor(bgColor);
        holder.divider.setBackgroundColor(dividerColor);

        String rawText = item.getText();
        Matcher dateMatcher = DATE_LINE_PATTERN.matcher(rawText.trim());

        if (item.isChecked()) {
            holder.tvText.setPaintFlags(holder.tvText.getPaintFlags() | Paint.STRIKE_THRU_TEXT_FLAG);
            holder.tvText.setTextColor(checkedTextColor);
            holder.tvText.setText(rawText);

            holder.tvCheckedMark.setVisibility(View.VISIBLE);
            holder.tvCheckedMark.setTextColor(checkedTextColor);
            holder.btnMenu.setVisibility(View.GONE);
        } else {
            holder.tvText.setPaintFlags(holder.tvText.getPaintFlags() & (~Paint.STRIKE_THRU_TEXT_FLAG));
            holder.tvText.setTextColor(normalTextColor);

            if (dateMatcher.matches()) {
                SpannableString span = new SpannableString(rawText);
                String datePart = dateMatcher.group(1);
                int idx = rawText.indexOf(datePart);
                if (idx >= 0) {
                    span.setSpan(
                            new ForegroundColorSpan(dateHighlightColor),
                            idx,
                            idx + datePart.length(),
                            Spanned.SPAN_EXCLUSIVE_EXCLUSIVE
                    );
                }
                holder.tvText.setText(span);
            } else {
                holder.tvText.setText(rawText);
            }

            holder.tvCheckedMark.setVisibility(View.GONE);
            holder.btnMenu.setVisibility(View.VISIBLE);
            holder.btnMenu.setColorFilter(iconColor);
        }

        holder.itemView.setOnClickListener(v -> {
            int pos = holder.getAdapterPosition();
            if (listener != null && pos != RecyclerView.NO_POSITION) {
                listener.onItemClick(pos, items.get(pos));
            }
        });

        holder.itemView.setOnLongClickListener(v -> {
            int pos = holder.getAdapterPosition();
            if (listener != null && pos != RecyclerView.NO_POSITION) {
                listener.onItemLongClick(pos, items.get(pos));
                return true;
            }
            return false;
        });

        holder.btnMenu.setOnClickListener(v -> {
            int pos = holder.getAdapterPosition();
            if (listener != null && pos != RecyclerView.NO_POSITION) {
                listener.onItemMenuClick(v, pos, items.get(pos));
            }
        });

        holder.tvCheckedMark.setOnClickListener(v -> {
            int pos = holder.getAdapterPosition();
            if (listener != null && pos != RecyclerView.NO_POSITION) {
                listener.onItemClick(pos, items.get(pos));
            }
        });
    }

    @Override
    public int getItemCount() {
        return items.size();
    }

    static class ViewHolder extends RecyclerView.ViewHolder {
        final TextView tvText;
        final TextView tvCheckedMark;
        final ImageButton btnMenu;
        final View divider;

        ViewHolder(@NonNull View itemView) {
            super(itemView);
            tvText = itemView.findViewById(R.id.tvDailyStatItemText);
            tvCheckedMark = itemView.findViewById(R.id.tvDailyStatCheckedMark);
            btnMenu = itemView.findViewById(R.id.btnDailyStatItemMenu);
            divider = itemView.findViewById(R.id.viewDailyStatDivider);
        }
    }
}