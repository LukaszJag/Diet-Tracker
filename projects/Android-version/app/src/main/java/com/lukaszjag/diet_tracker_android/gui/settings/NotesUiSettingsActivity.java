
package com.lukaszjag.diet_tracker_android.gui.settings;

import android.graphics.Typeface;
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
import androidx.appcompat.app.AppCompatActivity;

import com.lukaszjag.diet_tracker_android.R;
import com.lukaszjag.diet_tracker_android.tools.notes_tool.NotesUiHelper;
import com.lukaszjag.diet_tracker_android.tools.settings.AppColorConfig;
import com.lukaszjag.diet_tracker_android.tools.settings.AppSettings;
import com.lukaszjag.diet_tracker_android.tools.settings.NotesUiSizeConfig;
import com.lukaszjag.diet_tracker_android.tools.theme.ThemeHelper;

import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

public class NotesUiSettingsActivity extends AppCompatActivity {

    private LinearLayout containerSettings;
    private View previewRoot;

    private final Map<String, Float> pendingValues = new LinkedHashMap<>();
    private final Map<String, EditText> valueInputs = new LinkedHashMap<>();
    private boolean isUpdatingFromCode = false;

    @Override
    protected void onCreate(@Nullable Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
        setContentView(R.layout.activity_notes_ui_settings);

        containerSettings = findViewById(R.id.llNotesUiSettingsContainer);
        previewRoot = findViewById(R.id.notesUiPreviewRoot);

        NotesUiHelper.anchorScalePivotLeftCenter(findViewById(R.id.prevFilterCb1));
        NotesUiHelper.anchorScalePivotLeftCenter(findViewById(R.id.prevFilterCb2));
        NotesUiHelper.anchorScalePivotLeftCenter(findViewById(R.id.prevFilterCb3));
        NotesUiHelper.anchorScalePivotLeftCenter(findViewById(R.id.prevCardCb1));
        NotesUiHelper.anchorScalePivotLeftCenter(findViewById(R.id.prevCardCb2));
        NotesUiHelper.anchorScalePivotLeftCenter(findViewById(R.id.prevCardCb3));

        pendingValues.putAll(AppSettings.getAllNotesUiSizes(this));

        buildGroupedSettingsRows();
        setupPresetAndActionButtons();
        ThemeHelper.applySettingsScreenTheme(this);
        refreshLivePreview();

        AppSettings.syncFromAzure(this, success -> runOnUiThread(() -> {
            if (success) {
                pendingValues.clear();
                pendingValues.putAll(AppSettings.getAllNotesUiSizes(NotesUiSettingsActivity.this));
                syncInputsFromPendingValues();
                ThemeHelper.applySettingsScreenTheme(NotesUiSettingsActivity.this);
                refreshLivePreview();
            }
        }));
    }

    @Override
    protected void onResume() {
        super.onResume();
        ThemeHelper.applySettingsScreenTheme(this);
        refreshLivePreview();
    }

    private void buildGroupedSettingsRows() {
        containerSettings.removeAllViews();
        valueInputs.clear();

        int cardBg = AppSettings.getAppColorByKey(this, AppColorConfig.KEY_CARD_BG);
        int primaryText = AppSettings.getAppColorByKey(this, AppColorConfig.KEY_PRIMARY_TEXT);

        Map<String, List<NotesUiSizeConfig.SizeSpec>> grouped = new LinkedHashMap<>();
        for (NotesUiSizeConfig.SizeSpec spec : NotesUiSizeConfig.SPECS) {
            grouped.computeIfAbsent(spec.group, k -> new ArrayList<>()).add(spec);
        }

        LayoutInflater inflater = LayoutInflater.from(this);
        int pad8 = NotesUiHelper.dpToPx(this, 8);
        int margin8 = NotesUiHelper.dpToPx(this, 8);

        for (Map.Entry<String, List<NotesUiSizeConfig.SizeSpec>> entry : grouped.entrySet()) {
            String groupName = entry.getKey();
            List<NotesUiSizeConfig.SizeSpec> specs = entry.getValue();

            LinearLayout card = new LinearLayout(this);
            card.setOrientation(LinearLayout.VERTICAL);
            card.setBackgroundColor(cardBg);
            card.setElevation(2f);
            card.setPadding(pad8, pad8, pad8, pad8);
            LinearLayout.LayoutParams cardLp = new LinearLayout.LayoutParams(
                    LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT);
            cardLp.bottomMargin = margin8;
            card.setLayoutParams(cardLp);

            boolean startExpanded = groupName.contains("CheckBox");

            TextView tvHeader = new TextView(this);
            tvHeader.setText((startExpanded ? "▼ " : "▶ ") + groupName);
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
                tvHeader.setText((nowVisible ? "▼ " : "▶ ") + groupName);
            });

            for (NotesUiSizeConfig.SizeSpec spec : specs) {
                View row = inflater.inflate(R.layout.item_notes_size_setting, groupBody, false);
                bindSizeRow(row, spec);
                groupBody.addView(row);
            }

            card.addView(groupBody);
            containerSettings.addView(card);
        }
    }

    private void bindSizeRow(View row, NotesUiSizeConfig.SizeSpec spec) {
        TextView tvLabel = row.findViewById(R.id.tvSizeSettingLabel);
        TextView tvDefault = row.findViewById(R.id.tvSizeSettingDefault);
        TextView tvUnit = row.findViewById(R.id.tvSizeSettingUnit);
        EditText etValue = row.findViewById(R.id.etSizeSettingValue);
        Button btnMinus = row.findViewById(R.id.btnSizeMinus);
        Button btnPlus = row.findViewById(R.id.btnSizePlus);
        Button btnReset = row.findViewById(R.id.btnSizeResetItem);

        float defaultVal = NotesUiSizeConfig.getDefaultValue(this, spec);
        float currentVal = pendingValues.containsKey(spec.key) ? pendingValues.get(spec.key) : defaultVal;

        tvLabel.setText(spec.label);
        tvDefault.setText("Default: " + NotesUiSizeConfig.formatValue(defaultVal) + spec.unitType.suffix
                + " (" + NotesUiSizeConfig.formatValue(spec.minValue) + "–"
                + NotesUiSizeConfig.formatValue(spec.maxValue) + ")");
        tvUnit.setText(spec.unitType.suffix);

        isUpdatingFromCode = true;
        etValue.setText(NotesUiSizeConfig.formatValue(currentVal));
        isUpdatingFromCode = false;

        valueInputs.put(spec.key, etValue);

        btnMinus.setOnClickListener(v -> {
            float cur = pendingValues.containsKey(spec.key) ? pendingValues.get(spec.key) : defaultVal;
            float updated = NotesUiSizeConfig.clamp(spec, cur - spec.step);
            updateSingleValue(spec, updated, etValue);
        });

        btnPlus.setOnClickListener(v -> {
            float cur = pendingValues.containsKey(spec.key) ? pendingValues.get(spec.key) : defaultVal;
            float updated = NotesUiSizeConfig.clamp(spec, cur + spec.step);
            updateSingleValue(spec, updated, etValue);
        });

        btnReset.setOnClickListener(v -> {
            float def = NotesUiSizeConfig.getDefaultValue(NotesUiSettingsActivity.this, spec);
            updateSingleValue(spec, def, etValue);
        });

        etValue.addTextChangedListener(new TextWatcher() {
            @Override public void beforeTextChanged(CharSequence s, int start, int count, int after) {}

            @Override
            public void onTextChanged(CharSequence s, int start, int before, int count) {
                if (isUpdatingFromCode) return;
                String raw = s.toString().trim().replace(',', '.');
                if (raw.isEmpty() || ".".equals(raw) || "-".equals(raw)) return;
                try {
                    float parsed = Float.parseFloat(raw);
                    pendingValues.put(spec.key, NotesUiSizeConfig.clamp(spec, parsed));
                    refreshLivePreview();
                } catch (NumberFormatException ignored) {}
            }

            @Override public void afterTextChanged(Editable s) {}
        });
    }

    private void updateSingleValue(NotesUiSizeConfig.SizeSpec spec, float value, EditText etValue) {
        pendingValues.put(spec.key, value);
        isUpdatingFromCode = true;
        etValue.setText(NotesUiSizeConfig.formatValue(value));
        etValue.setSelection(etValue.getText().length());
        isUpdatingFromCode = false;
        refreshLivePreview();
    }

    private void setupPresetAndActionButtons() {
        findViewById(R.id.btnPresetTiny).setOnClickListener(v -> applyGlobalMultiplier(0.80f));
        findViewById(R.id.btnPresetDefault).setOnClickListener(v -> applyGlobalMultiplier(1.00f));
        findViewById(R.id.btnPresetMedium).setOnClickListener(v -> applyGlobalMultiplier(1.15f));
        findViewById(R.id.btnPresetLarge).setOnClickListener(v -> applyGlobalMultiplier(1.35f));

        findViewById(R.id.btnResetAllUiSizes).setOnClickListener(v -> {
            for (NotesUiSizeConfig.SizeSpec spec : NotesUiSizeConfig.SPECS) {
                pendingValues.put(spec.key, NotesUiSizeConfig.getDefaultValue(this, spec));
            }
            syncInputsFromPendingValues();
            refreshLivePreview();

            AppSettings.resetAllNotesUiSizesWithSync(this, success -> runOnUiThread(() -> {
                String msg = success ? "All sizes reset & synced to Azure SQL!" : "Reset locally (Azure sync failed)";
                Toast.makeText(NotesUiSettingsActivity.this, msg, Toast.LENGTH_SHORT).show();
            }));
        });

        findViewById(R.id.btnSaveUiSizes).setOnClickListener(v -> {
            for (NotesUiSizeConfig.SizeSpec spec : NotesUiSizeConfig.SPECS) {
                EditText et = valueInputs.get(spec.key);
                if (et != null) {
                    String raw = et.getText().toString().trim().replace(',', '.');
                    try {
                        if (!raw.isEmpty()) {
                            pendingValues.put(spec.key, NotesUiSizeConfig.clamp(spec, Float.parseFloat(raw)));
                        }
                    } catch (NumberFormatException ignored) {}
                }
            }
            syncInputsFromPendingValues();
            refreshLivePreview();

            AppSettings.saveNotesUiSizesWithSync(this, pendingValues, success -> runOnUiThread(() -> {
                String msg = success ? "Notes UI sizes saved & synced!" : "Saved locally (Azure sync failed)";
                Toast.makeText(NotesUiSettingsActivity.this, msg, Toast.LENGTH_SHORT).show();
            }));
            finish();
        });
    }

    private void applyGlobalMultiplier(float multiplier) {
        for (NotesUiSizeConfig.SizeSpec spec : NotesUiSizeConfig.SPECS) {
            float def = NotesUiSizeConfig.getDefaultValue(this, spec);
            float nextVal = (Math.abs(multiplier - 1.0f) < 0.001f)
                    ? def
                    : NotesUiSizeConfig.clamp(spec, def * multiplier);
            pendingValues.put(spec.key, nextVal);
        }
        syncInputsFromPendingValues();
        refreshLivePreview();
    }

    private void syncInputsFromPendingValues() {
        isUpdatingFromCode = true;
        for (NotesUiSizeConfig.SizeSpec spec : NotesUiSizeConfig.SPECS) {
            EditText et = valueInputs.get(spec.key);
            Float val = pendingValues.get(spec.key);
            if (et != null && val != null) {
                et.setText(NotesUiSizeConfig.formatValue(val));
            }
        }
        isUpdatingFromCode = false;
    }

    private void refreshLivePreview() {
        NotesUiHelper.applyPreviewSizes(this, previewRoot, pendingValues);
    }
}