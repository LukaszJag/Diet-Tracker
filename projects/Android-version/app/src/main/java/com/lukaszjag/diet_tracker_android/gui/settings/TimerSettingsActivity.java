package com.lukaszjag.diet_tracker_android.gui.settings;

import android.graphics.Color;
import android.graphics.drawable.GradientDrawable;
import android.os.Bundle;
import android.text.Editable;
import android.text.TextWatcher;
import android.view.LayoutInflater;
import android.view.View;
import android.widget.Button;
import android.widget.EditText;
import android.widget.LinearLayout;
import android.widget.TextView;
import android.widget.Toast;

import androidx.annotation.Nullable;
import androidx.appcompat.app.AlertDialog;
import androidx.appcompat.app.AppCompatActivity;

import com.lukaszjag.diet_tracker_android.R;
import com.lukaszjag.diet_tracker_android.tools.settings.AppColorConfig;
import com.lukaszjag.diet_tracker_android.tools.settings.AppSettings;
import com.lukaszjag.diet_tracker_android.tools.theme.ThemeHelper;
import com.lukaszjag.diet_tracker_android.tools.widget.ColorHueBarView;
import com.lukaszjag.diet_tracker_android.tools.widget.ColorSatValView;

import java.util.Arrays;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

public class TimerSettingsActivity extends AppCompatActivity {

    private static final List<String> TIMER_KEYS = Arrays.asList(
            AppColorConfig.KEY_TIMER_COLOR_LEARNING,
            AppColorConfig.KEY_TIMER_COLOR_READING,
            AppColorConfig.KEY_TIMER_COLOR_HOBBY,
            AppColorConfig.KEY_TIMER_COLOR_GAMING
    );

    private LinearLayout container;
    private final Map<String, Integer> pendingColors = new LinkedHashMap<>();
    private final Map<String, View> swatchViews = new LinkedHashMap<>();
    private final Map<String, TextView> hexTextViews = new LinkedHashMap<>();

    @Override
    protected void onCreate(@Nullable Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
        setContentView(R.layout.activity_timer_settings);

        container = findViewById(R.id.llTimerColorsContainer);
        loadFromSettings();
        buildRows();
        setupButtons();
        ThemeHelper.applySettingsScreenTheme(this);

        AppSettings.syncFromAzure(this, success -> runOnUiThread(() -> {
            if (success) {
                loadFromSettings();
                refreshSwatches();
                ThemeHelper.applySettingsScreenTheme(TimerSettingsActivity.this);
            }
        }));
    }

    @Override
    protected void onResume() {
        super.onResume();
        ThemeHelper.applySettingsScreenTheme(this);
    }

    private void loadFromSettings() {
        pendingColors.clear();
        for (String key : TIMER_KEYS) {
            pendingColors.put(key, AppSettings.getAppColorByKey(this, key));
        }
    }

    private void buildRows() {
        container.removeAllViews();
        swatchViews.clear();
        hexTextViews.clear();

        int cardBg = AppSettings.getAppColorByKey(this, AppColorConfig.KEY_CARD_BG);
        LayoutInflater inflater = LayoutInflater.from(this);

        for (String key : TIMER_KEYS) {
            AppColorConfig.ColorSpec spec = AppColorConfig.findByKey(key);
            if (spec == null) continue;

            View row = inflater.inflate(R.layout.item_app_color_setting, container, false);
            row.setBackgroundColor(cardBg);
            LinearLayout.LayoutParams lp = new LinearLayout.LayoutParams(
                    LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT);
            lp.bottomMargin = Math.round(8 * getResources().getDisplayMetrics().density);
            int pad = Math.round(10 * getResources().getDisplayMetrics().density);
            row.setPadding(pad, pad, pad, pad);
            row.setLayoutParams(lp);

            View swatch = row.findViewById(R.id.viewColorSwatch);
            TextView tvLabel = row.findViewById(R.id.tvColorLabel);
            TextView tvDefault = row.findViewById(R.id.tvColorDefault);
            TextView tvHex = row.findViewById(R.id.tvColorHex);
            Button btnPick = row.findViewById(R.id.btnPickColor);
            Button btnReset = row.findViewById(R.id.btnResetSingleColor);

            int defColor = AppColorConfig.getDefaultColor(this, spec);
            Integer cur = pendingColors.get(key);
            int currentColor = cur != null ? cur : defColor;

            tvLabel.setText(spec.label);
            tvDefault.setText("Default: " + AppSettings.colorToHex(defColor));
            tvHex.setText(AppSettings.colorToHex(currentColor));
            applySwatchBackground(swatch, currentColor);

            swatchViews.put(key, swatch);
            hexTextViews.put(key, tvHex);

            View.OnClickListener openPicker = v -> showColorPickerDialog(spec);
            swatch.setOnClickListener(openPicker);
            btnPick.setOnClickListener(openPicker);
            btnReset.setOnClickListener(v -> {
                int def = AppColorConfig.getDefaultColor(TimerSettingsActivity.this, spec);
                pendingColors.put(key, def);
                updateSingleRow(key, def);
            });

            container.addView(row);
        }
    }

    private void updateSingleRow(String key, int color) {
        View swatch = swatchViews.get(key);
        if (swatch != null) applySwatchBackground(swatch, color);
        TextView tvHex = hexTextViews.get(key);
        if (tvHex != null) tvHex.setText(AppSettings.colorToHex(color));
    }

    private void refreshSwatches() {
        for (String key : TIMER_KEYS) {
            Integer c = pendingColors.get(key);
            if (c != null) updateSingleRow(key, c);
        }
    }

    private void setupButtons() {
        findViewById(R.id.btnResetAllTimerColors).setOnClickListener(v -> {
            for (String key : TIMER_KEYS) {
                AppColorConfig.ColorSpec spec = AppColorConfig.findByKey(key);
                if (spec != null) {
                    pendingColors.put(key, AppColorConfig.getDefaultColor(this, spec));
                }
            }
            refreshSwatches();
            AppSettings.saveAllAppColorsWithSync(this, pendingColors, success -> runOnUiThread(() -> {
                String msg = success ? "Timer colors reset & synced!" : "Reset locally (Azure sync failed)";
                Toast.makeText(TimerSettingsActivity.this, msg, Toast.LENGTH_SHORT).show();
            }));
        });

        findViewById(R.id.btnSaveTimerColors).setOnClickListener(v -> {
            AppSettings.saveAllAppColorsWithSync(this, pendingColors, success -> runOnUiThread(() -> {
                String msg = success ? "Timer colors saved & synced to Azure SQL!" : "Saved locally (Azure sync failed)";
                Toast.makeText(TimerSettingsActivity.this, msg, Toast.LENGTH_SHORT).show();
            }));
            finish();
        });
    }

    private void showColorPickerDialog(AppColorConfig.ColorSpec spec) {
        View dialogView = getLayoutInflater().inflate(R.layout.dialog_color_picker, null);

        TextView tvTitle = dialogView.findViewById(R.id.cpTitle);
        ColorSatValView satValPicker = dialogView.findViewById(R.id.cpSatValPicker);
        ColorHueBarView huePicker = dialogView.findViewById(R.id.cpHuePicker);
        View colorPreview = dialogView.findViewById(R.id.cpColorPreview);
        EditText etHex = dialogView.findViewById(R.id.cpEtHex);

        int cardBg = AppSettings.getAppColorByKey(this, AppColorConfig.KEY_CARD_BG);
        int primaryText = AppSettings.getAppColorByKey(this, AppColorConfig.KEY_PRIMARY_TEXT);
        int secondaryText = AppSettings.getAppColorByKey(this, AppColorConfig.KEY_SECONDARY_TEXT);
        int accent = AppSettings.getAppColorByKey(this, AppColorConfig.KEY_ACCENT);
        dialogView.setBackgroundColor(cardBg);
        tvTitle.setTextColor(primaryText);
        ThemeHelper.applyEditTextColors(etHex, primaryText, secondaryText, accent);
        tvTitle.setText(spec.label);

        final float[] hsv = new float[3];
        final boolean[] updating = {false};

        Runnable updateViews = () -> {
            int color = Color.HSVToColor(hsv);
            applySwatchBackground(colorPreview, color);
            updating[0] = true;
            etHex.setText(String.format("%06X", (0xFFFFFF & color)));
            updating[0] = false;
        };

        Integer cur = pendingColors.get(spec.key);
        int initialColor = (cur != null) ? cur : AppColorConfig.getDefaultColor(this, spec);
        Color.colorToHSV(initialColor, hsv);
        huePicker.setHue(hsv[0]);
        satValPicker.setHue(hsv[0]);
        satValPicker.setSatVal(hsv[1], hsv[2]);
        updateViews.run();

        satValPicker.setListener((sat, val) -> {
            hsv[1] = sat;
            hsv[2] = val;
            updateViews.run();
        });

        huePicker.setListener(hue -> {
            hsv[0] = hue;
            satValPicker.setHue(hue);
            updateViews.run();
        });

        etHex.addTextChangedListener(new TextWatcher() {
            @Override public void beforeTextChanged(CharSequence s, int start, int count, int after) {}
            @Override public void onTextChanged(CharSequence s, int start, int before, int count) {
                if (updating[0]) return;
                String hex = s.toString().trim();
                if (hex.length() == 6) {
                    try {
                        int parsed = Color.parseColor("#" + hex);
                        Color.colorToHSV(parsed, hsv);
                        huePicker.setHue(hsv[0]);
                        satValPicker.setHue(hsv[0]);
                        satValPicker.setSatVal(hsv[1], hsv[2]);
                        applySwatchBackground(colorPreview, parsed);
                    } catch (Exception ignored) {}
                }
            }
            @Override public void afterTextChanged(Editable s) {}
        });

        View.OnClickListener presetClick = v -> {
            int presetColor = AppColorConfig.getDefaultColor(TimerSettingsActivity.this, spec);
            int id = v.getId();
            if (id == R.id.cpPresetBlue) presetColor = Color.parseColor("#2196F3");
            else if (id == R.id.cpPresetGreen) presetColor = Color.parseColor("#4CAF50");
            else if (id == R.id.cpPresetYellow) presetColor = Color.parseColor("#FBC02D");
            else if (id == R.id.cpPresetOrange) presetColor = Color.parseColor("#FF9800");
            else if (id == R.id.cpPresetPurple) presetColor = Color.parseColor("#9C27B0");
            else if (id == R.id.cpPresetRed) presetColor = Color.parseColor("#F44336");

            Color.colorToHSV(presetColor, hsv);
            huePicker.setHue(hsv[0]);
            satValPicker.setHue(hsv[0]);
            satValPicker.setSatVal(hsv[1], hsv[2]);
            updateViews.run();
        };

        dialogView.findViewById(R.id.cpPresetDefault).setOnClickListener(presetClick);
        dialogView.findViewById(R.id.cpPresetBlue).setOnClickListener(presetClick);
        dialogView.findViewById(R.id.cpPresetGreen).setOnClickListener(presetClick);
        dialogView.findViewById(R.id.cpPresetYellow).setOnClickListener(presetClick);
        dialogView.findViewById(R.id.cpPresetOrange).setOnClickListener(presetClick);
        dialogView.findViewById(R.id.cpPresetPurple).setOnClickListener(presetClick);
        dialogView.findViewById(R.id.cpPresetRed).setOnClickListener(presetClick);

        AlertDialog dialog = new AlertDialog.Builder(this)
                .setView(dialogView)
                .setPositiveButton("Apply", (d, w) -> {
                    int chosen = Color.HSVToColor(hsv);
                    pendingColors.put(spec.key, chosen);
                    updateSingleRow(spec.key, chosen);
                })
                .setNegativeButton("Cancel", null)
                .create();
        dialog.show();
        ThemeHelper.styleAlertDialog(dialog);
    }

    private void applySwatchBackground(View view, int color) {
        GradientDrawable drawable = new GradientDrawable();
        drawable.setColor(color);
        drawable.setStroke(2, Color.parseColor("#9E9E9E"));
        view.setBackground(drawable);
    }
}