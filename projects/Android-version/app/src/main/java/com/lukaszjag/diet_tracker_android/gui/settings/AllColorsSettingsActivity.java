package com.lukaszjag.diet_tracker_android.gui.settings;

import android.content.Intent;
import android.graphics.Color;
import android.graphics.Typeface;
import android.graphics.drawable.GradientDrawable;
import android.os.Bundle;
import android.text.Editable;
import android.text.TextWatcher;
import android.util.TypedValue;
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
import com.lukaszjag.diet_tracker_android.tools.notes_tool.NotesUiHelper;
import com.lukaszjag.diet_tracker_android.tools.settings.AppColorConfig;
import com.lukaszjag.diet_tracker_android.tools.settings.AppSettings;
import com.lukaszjag.diet_tracker_android.tools.theme.ThemeHelper;
import com.lukaszjag.diet_tracker_android.tools.widget.ColorHueBarView;
import com.lukaszjag.diet_tracker_android.tools.widget.ColorSatValView;
import com.lukaszjag.diet_tracker_android.tools.widget.DietWidgetProvider;
import com.lukaszjag.diet_tracker_android.tools.widget.WidgetColorSettingsActivity;

import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

public class AllColorsSettingsActivity extends AppCompatActivity {

    private LinearLayout containerColors;
    private final Map<String, Integer> pendingColors = new LinkedHashMap<>();
    private final Map<String, View> swatchViews = new LinkedHashMap<>();
    private final Map<String, TextView> hexTextViews = new LinkedHashMap<>();

    @Override
    protected void onCreate(@Nullable Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
        setContentView(R.layout.activity_all_colors_settings);

        containerColors = findViewById(R.id.llAllColorsContainer);
        pendingColors.putAll(AppSettings.getAllAppColors(this));

        buildGroupedColorRows();
        setupButtons();

        AppSettings.syncFromAzure(this, success -> runOnUiThread(() -> {
            if (success) {
                pendingColors.clear();
                pendingColors.putAll(AppSettings.getAllAppColors(AllColorsSettingsActivity.this));
                refreshAllSwatches();
                ThemeHelper.applySettingsScreenTheme(AllColorsSettingsActivity.this);
            }
        }));
    }

    @Override
    protected void onResume() {
        super.onResume();
        ThemeHelper.applySettingsScreenTheme(this);
    }

    private void buildGroupedColorRows() {
        containerColors.removeAllViews();
        swatchViews.clear();
        hexTextViews.clear();

        int cardBg = AppSettings.getAppColorByKey(this, AppColorConfig.KEY_CARD_BG);
        int primaryText = AppSettings.getAppColorByKey(this, AppColorConfig.KEY_PRIMARY_TEXT);

        Map<String, List<AppColorConfig.ColorSpec>> grouped = new LinkedHashMap<>();
        for (AppColorConfig.ColorSpec spec : AppColorConfig.SPECS) {
            grouped.computeIfAbsent(spec.group, k -> new ArrayList<>()).add(spec);
        }

        LayoutInflater inflater = LayoutInflater.from(this);
        int pad8 = NotesUiHelper.dpToPx(this, 8);
        int margin8 = NotesUiHelper.dpToPx(this, 8);

        for (Map.Entry<String, List<AppColorConfig.ColorSpec>> entry : grouped.entrySet()) {
            String groupName = entry.getKey();
            List<AppColorConfig.ColorSpec> specs = entry.getValue();

            LinearLayout card = new LinearLayout(this);
            card.setOrientation(LinearLayout.VERTICAL);
            card.setBackgroundColor(cardBg);
            card.setElevation(2f);
            card.setPadding(pad8, pad8, pad8, pad8);
            LinearLayout.LayoutParams cardLp = new LinearLayout.LayoutParams(
                    LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT);
            cardLp.bottomMargin = margin8;
            card.setLayoutParams(cardLp);

            boolean startExpanded = "Global Theme".equals(groupName);

            TextView tvHeader = new TextView(this);
            tvHeader.setText((startExpanded ? "▼ " : "▶ ") + groupName + " (" + specs.size() + ")");
            tvHeader.setTextSize(TypedValue.COMPLEX_UNIT_SP, 14);
            tvHeader.setTypeface(null, Typeface.BOLD);
            tvHeader.setTextColor(primaryText);
            tvHeader.setPadding(0, 4, 0, 6);
            card.addView(tvHeader);

            LinearLayout groupBody = new LinearLayout(this);
            groupBody.setOrientation(LinearLayout.VERTICAL);
            groupBody.setVisibility(startExpanded ? View.VISIBLE : View.GONE);

            tvHeader.setOnClickListener(v -> {
                boolean nowVisible = groupBody.getVisibility() != View.VISIBLE;
                groupBody.setVisibility(nowVisible ? View.VISIBLE : View.GONE);
                tvHeader.setText((nowVisible ? "▼ " : "▶ ") + groupName + " (" + specs.size() + ")");
            });

            for (AppColorConfig.ColorSpec spec : specs) {
                View row = inflater.inflate(R.layout.item_app_color_setting, groupBody, false);
                bindColorRow(row, spec);
                groupBody.addView(row);
            }

            card.addView(groupBody);
            containerColors.addView(card);
        }
    }

    private void bindColorRow(View row, AppColorConfig.ColorSpec spec) {
        View viewSwatch = row.findViewById(R.id.viewColorSwatch);
        TextView tvLabel = row.findViewById(R.id.tvColorLabel);
        TextView tvDefault = row.findViewById(R.id.tvColorDefault);
        TextView tvHex = row.findViewById(R.id.tvColorHex);
        Button btnPick = row.findViewById(R.id.btnPickColor);
        Button btnReset = row.findViewById(R.id.btnResetSingleColor);

        int defaultColor = AppColorConfig.getDefaultColor(this, spec);
        int currentColor = pendingColors.containsKey(spec.key) ? pendingColors.get(spec.key) : defaultColor;

        tvLabel.setText(spec.label);
        tvDefault.setText("Default: " + AppSettings.colorToHex(defaultColor));
        tvHex.setText(AppSettings.colorToHex(currentColor));
        applySwatchBackground(viewSwatch, currentColor);

        swatchViews.put(spec.key, viewSwatch);
        hexTextViews.put(spec.key, tvHex);

        View.OnClickListener openPicker = v -> showColorPickerDialog(spec);
        viewSwatch.setOnClickListener(openPicker);
        btnPick.setOnClickListener(openPicker);

        btnReset.setOnClickListener(v -> {
            int def = AppColorConfig.getDefaultColor(AllColorsSettingsActivity.this, spec);
            pendingColors.put(spec.key, def);
            updateSingleRowUI(spec.key, def);
        });
    }

    private void updateSingleRowUI(String key, int color) {
        View swatch = swatchViews.get(key);
        if (swatch != null) applySwatchBackground(swatch, color);
        TextView tvHex = hexTextViews.get(key);
        if (tvHex != null) tvHex.setText(AppSettings.colorToHex(color));
    }

    private void refreshAllSwatches() {
        for (AppColorConfig.ColorSpec spec : AppColorConfig.SPECS) {
            Integer c = pendingColors.get(spec.key);
            if (c != null) updateSingleRowUI(spec.key, c);
        }
    }

    private void setupButtons() {
        findViewById(R.id.btnThemeDefault).setOnClickListener(v -> {
            for (AppColorConfig.ColorSpec spec : AppColorConfig.SPECS) {
                pendingColors.put(spec.key, AppColorConfig.getDefaultColor(this, spec));
            }
            refreshAllSwatches();
            Toast.makeText(this, "Default Light preview loaded (tap Save & Sync to apply)", Toast.LENGTH_SHORT).show();
        });

        findViewById(R.id.btnThemeDark).setOnClickListener(v -> {
            pendingColors.putAll(AppColorConfig.buildDarkThemePreset(false));
            refreshAllSwatches();
            Toast.makeText(this, "Dark Theme preview loaded (tap Save & Sync to apply)", Toast.LENGTH_SHORT).show();
        });

        findViewById(R.id.btnThemeAmoled).setOnClickListener(v -> {
            pendingColors.putAll(AppColorConfig.buildDarkThemePreset(true));
            refreshAllSwatches();
            Toast.makeText(this, "AMOLED Theme preview loaded (tap Save & Sync to apply)", Toast.LENGTH_SHORT).show();
        });

        findViewById(R.id.btnThemeOcean).setOnClickListener(v -> {
            pendingColors.putAll(AppColorConfig.buildOceanThemePreset());
            refreshAllSwatches();
            Toast.makeText(this, "Ocean Theme preview loaded (tap Save & Sync to apply)", Toast.LENGTH_SHORT).show();
        });

        findViewById(R.id.btnShortcutCategoryColors).setOnClickListener(v ->
                startActivity(new Intent(this, NotesSettingsActivity.class)));

        findViewById(R.id.btnShortcutWidgetPicker).setOnClickListener(v ->
                startActivity(new Intent(this, WidgetColorSettingsActivity.class)));

        findViewById(R.id.btnResetAllColors).setOnClickListener(v -> {
            for (AppColorConfig.ColorSpec spec : AppColorConfig.SPECS) {
                pendingColors.put(spec.key, AppColorConfig.getDefaultColor(this, spec));
            }
            refreshAllSwatches();
            AppSettings.resetAllAppColorsWithSync(this, success -> runOnUiThread(() -> {
                ThemeHelper.applySettingsScreenTheme(AllColorsSettingsActivity.this);
                DietWidgetProvider.forceWidgetUpdate(AllColorsSettingsActivity.this);
                String msg = success ? "All colors reset & synced!" : "Reset locally (Azure sync failed)";
                Toast.makeText(AllColorsSettingsActivity.this, msg, Toast.LENGTH_SHORT).show();
            }));
        });

        findViewById(R.id.btnSaveAllColors).setOnClickListener(v -> {
            AppSettings.saveAllAppColorsWithSync(this, pendingColors, success -> runOnUiThread(() -> {
                DietWidgetProvider.forceWidgetUpdate(AllColorsSettingsActivity.this);
                String msg = success ? "All colors saved & synced to Azure SQL!" : "Saved locally (Azure sync failed)";
                Toast.makeText(AllColorsSettingsActivity.this, msg, Toast.LENGTH_SHORT).show();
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

        tvTitle.setText(spec.group + ": " + spec.label);

        final float[] hsv = new float[3];
        final boolean[] isUpdatingFromCode = {false};

        Runnable updateViews = () -> {
            int color = Color.HSVToColor(hsv);
            applySwatchBackground(colorPreview, color);
            isUpdatingFromCode[0] = true;
            etHex.setText(String.format("%06X", (0xFFFFFF & color)));
            isUpdatingFromCode[0] = false;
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
                if (isUpdatingFromCode[0]) return;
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
            int presetColor = AppColorConfig.getDefaultColor(AllColorsSettingsActivity.this, spec);
            int id = v.getId();
            if (id == R.id.cpPresetBlue) presetColor = Color.parseColor("#E3F2FD");
            else if (id == R.id.cpPresetGreen) presetColor = Color.parseColor("#E8F5E9");
            else if (id == R.id.cpPresetYellow) presetColor = Color.parseColor("#FFFDE7");
            else if (id == R.id.cpPresetOrange) presetColor = Color.parseColor("#FFF3E0");
            else if (id == R.id.cpPresetPurple) presetColor = Color.parseColor("#F3E5F5");
            else if (id == R.id.cpPresetRed) presetColor = Color.parseColor("#FFEBEE");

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
                .setPositiveButton("Apply", (d, which) -> {
                    int chosenColor = Color.HSVToColor(hsv);
                    pendingColors.put(spec.key, chosenColor);
                    updateSingleRowUI(spec.key, chosenColor);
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