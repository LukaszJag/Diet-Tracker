package com.lukaszjag.diet_tracker_android.gui.settings;

import android.graphics.Color;
import android.graphics.drawable.GradientDrawable;
import android.os.Bundle;
import android.text.Editable;
import android.text.TextWatcher;
import android.view.LayoutInflater;
import android.view.View;
import android.widget.Button;
import android.widget.CheckBox;
import android.widget.EditText;
import android.widget.LinearLayout;
import android.widget.TextView;
import android.widget.Toast;

import androidx.annotation.Nullable;
import androidx.appcompat.app.AlertDialog;
import androidx.appcompat.app.AppCompatActivity;

import com.lukaszjag.diet_tracker_android.R;
import com.lukaszjag.diet_tracker_android.tools.notes_tool.NoteUrgencyOption;
import com.lukaszjag.diet_tracker_android.tools.settings.AppColorConfig;
import com.lukaszjag.diet_tracker_android.tools.settings.AppSettings;
import com.lukaszjag.diet_tracker_android.tools.theme.ThemeHelper;
import com.lukaszjag.diet_tracker_android.tools.widget.ColorHueBarView;
import com.lukaszjag.diet_tracker_android.tools.widget.ColorSatValView;

import java.util.ArrayList;
import java.util.Collections;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

public class NotesUrgencySettingsActivity extends AppCompatActivity {

    private LinearLayout containerOptions;
    private final List<NoteUrgencyOption> pendingOptions = new ArrayList<>();
    private final Map<String, String> pendingRenames = new LinkedHashMap<>();
    private boolean hasLocalEdits = false;

    @Override
    protected void onCreate(@Nullable Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
        setContentView(R.layout.activity_notes_urgency_settings);

        containerOptions = findViewById(R.id.llUrgencyOptionsContainer);
        loadFromSettings();
        setupButtons();
        rebuildOptionsList();

        AppSettings.syncFromAzure(this, success -> runOnUiThread(() -> {
            if (success && !hasLocalEdits) {
                loadFromSettings();
                rebuildOptionsList();
            }
        }));
    }

    @Override
    protected void onResume() {
        super.onResume();
        rebuildOptionsList();
    }

    private void loadFromSettings() {
        pendingOptions.clear();
        for (NoteUrgencyOption opt : AppSettings.getNoteUrgencyOptions(this)) {
            pendingOptions.add(opt.copy());
        }
        sortPendingByPriorityDesc();
        ensureOneDefault();
    }

    private void sortPendingByPriorityDesc() {
        Collections.sort(pendingOptions, (a, b) -> Integer.compare(b.getPriorityWeight(), a.getPriorityWeight()));
    }

    private void ensureOneDefault() {
        if (pendingOptions.isEmpty()) return;
        int firstDefault = -1;
        for (int i = 0; i < pendingOptions.size(); i++) {
            if (pendingOptions.get(i).isDefault()) {
                if (firstDefault == -1) {
                    firstDefault = i;
                } else {
                    pendingOptions.get(i).setDefault(false);
                }
            }
        }
        if (firstDefault == -1) {
            pendingOptions.get(pendingOptions.size() - 1).setDefault(true);
        }
    }

    private void setupButtons() {
        findViewById(R.id.btnAddUrgencyOption).setOnClickListener(v -> showAddOrEditDialog(-1));

        findViewById(R.id.btnResetUrgencyOptions).setOnClickListener(v -> {
            AlertDialog confirm = new AlertDialog.Builder(this)
                    .setTitle("Reset Urgency Values")
                    .setMessage("Restore the 6 default urgency values and sync to Azure SQL?")
                    .setPositiveButton("Reset", (d, w) -> {
                        hasLocalEdits = true;
                        pendingRenames.clear();
                        pendingOptions.clear();
                        for (NoteUrgencyOption def : NoteUrgencyOption.getDefaultOptions()) {
                            pendingOptions.add(def.copy());
                        }
                        rebuildOptionsList();
                        AppSettings.resetNoteUrgencyOptionsWithSync(this, success -> runOnUiThread(() -> {
                            String msg = success ? "Urgency values reset & synced to Azure SQL!" : "Reset locally (Azure sync failed)";
                            Toast.makeText(NotesUrgencySettingsActivity.this, msg, Toast.LENGTH_SHORT).show();
                        }));
                    })
                    .setNegativeButton("Cancel", null)
                    .create();
            confirm.show();
            ThemeHelper.styleAlertDialog(confirm);
        });

        findViewById(R.id.btnSaveUrgencyOptions).setOnClickListener(v -> {
            if (pendingOptions.isEmpty()) {
                Toast.makeText(this, "Add at least one urgency value first.", Toast.LENGTH_SHORT).show();
                return;
            }
            sortPendingByPriorityDesc();
            ensureOneDefault();

            AppSettings.saveNoteUrgencyOptionsWithSync(this, pendingOptions, pendingRenames, success -> runOnUiThread(() -> {
                String msg = success
                        ? "Urgency values saved & synced to Azure SQL!"
                        : "Saved locally (Azure sync failed)";
                Toast.makeText(NotesUrgencySettingsActivity.this, msg, Toast.LENGTH_SHORT).show();
            }));
            finish();
        });
    }

    private void rebuildOptionsList() {
        sortPendingByPriorityDesc();
        ensureOneDefault();
        containerOptions.removeAllViews();

        int cardBg = AppSettings.getAppColorByKey(this, AppColorConfig.KEY_CARD_BG);
        int defaultUrgColor = AppSettings.getAppColorByKey(this, AppColorConfig.KEY_NOTE_URG_TEXT);
        int doneColor = AppSettings.getAppColorByKey(this, AppColorConfig.KEY_BTN_DONE);
        int deleteColor = AppSettings.getAppColorByKey(this, AppColorConfig.KEY_BTN_DELETE);
        int accentColor = AppSettings.getAppColorByKey(this, AppColorConfig.KEY_ACCENT);

        LayoutInflater inflater = LayoutInflater.from(this);
        for (int i = 0; i < pendingOptions.size(); i++) {
            final int index = i;
            final NoteUrgencyOption opt = pendingOptions.get(i);
            View row = inflater.inflate(R.layout.item_note_urgency_setting, containerOptions, false);
            row.setBackgroundColor(cardBg);

            View swatch = row.findViewById(R.id.viewUrgencyColorSwatch);
            TextView tvLabel = row.findViewById(R.id.tvUrgencyItemLabel);
            TextView tvMeta = row.findViewById(R.id.tvUrgencyItemMeta);
            Button btnUp = row.findViewById(R.id.btnUrgencyMoveUp);
            Button btnDown = row.findViewById(R.id.btnUrgencyMoveDown);
            Button btnDef = row.findViewById(R.id.btnUrgencySetDefault);
            Button btnEdit = row.findViewById(R.id.btnUrgencyEdit);
            Button btnDel = row.findViewById(R.id.btnUrgencyDelete);

            int displayColor = opt.hasCustomColor() ? opt.parseColorOrFallback(defaultUrgColor) : defaultUrgColor;
            applySwatchBackground(swatch, displayColor);
            tvLabel.setText(opt.getLabel());

            String colorDesc = opt.hasCustomColor() ? opt.getColorHex() : "Theme Default";
            StringBuilder meta = new StringBuilder();
            meta.append("Weight: ").append(opt.getPriorityWeight()).append("  \u2022  ").append(colorDesc);
            if (opt.isDefault()) {
                meta.append("  \u2022  DEFAULT");
            }
            tvMeta.setText(meta.toString());

            btnUp.setEnabled(index > 0);
            btnDown.setEnabled(index < pendingOptions.size() - 1);
            btnDef.setText(opt.isDefault() ? "\u2605 Default" : "Set Default");

            btnUp.setOnClickListener(v -> moveItem(index, -1));
            btnDown.setOnClickListener(v -> moveItem(index, 1));
            btnDef.setOnClickListener(v -> {
                hasLocalEdits = true;
                for (NoteUrgencyOption item : pendingOptions) {
                    item.setDefault(item == opt);
                }
                rebuildOptionsList();
            });
            btnEdit.setOnClickListener(v -> showAddOrEditDialog(index));
            swatch.setOnClickListener(v -> showAddOrEditDialog(index));
            btnDel.setOnClickListener(v -> deleteItem(index));

            containerOptions.addView(row);
        }

        ThemeHelper.applySettingsScreenTheme(this);

        // Re-apply per-item custom urgency colors & active button highlights after global theme pass
        for (int i = 0; i < containerOptions.getChildCount() && i < pendingOptions.size(); i++) {
            View row = containerOptions.getChildAt(i);
            NoteUrgencyOption opt = pendingOptions.get(i);
            TextView tvLabel = row.findViewById(R.id.tvUrgencyItemLabel);
            Button btnDef = row.findViewById(R.id.btnUrgencySetDefault);
            Button btnDel = row.findViewById(R.id.btnUrgencyDelete);

            if (opt.hasCustomColor()) {
                tvLabel.setTextColor(opt.parseColorOrFallback(defaultUrgColor));
            }
            if (opt.isDefault()) {
                ThemeHelper.applyColorToButton(btnDef, doneColor);
            } else {
                ThemeHelper.applyColorToButton(btnDef, accentColor);
            }
            ThemeHelper.applyColorToButton(btnDel, deleteColor);
        }
    }

    private void moveItem(int index, int delta) {
        int targetIdx = index + delta;
        if (targetIdx < 0 || targetIdx >= pendingOptions.size()) return;
        hasLocalEdits = true;

        NoteUrgencyOption curr = pendingOptions.get(index);
        NoteUrgencyOption other = pendingOptions.get(targetIdx);

        int wCurr = curr.getPriorityWeight();
        int wOther = other.getPriorityWeight();
        if (wCurr == wOther) {
            curr.setPriorityWeight(delta < 0 ? wOther + 10 : wOther - 10);
        } else {
            curr.setPriorityWeight(wOther);
            other.setPriorityWeight(wCurr);
        }
        rebuildOptionsList();
    }

    private void deleteItem(int index) {
        if (pendingOptions.size() <= 1) {
            Toast.makeText(this, "At least one urgency value must remain.", Toast.LENGTH_SHORT).show();
            return;
        }
        NoteUrgencyOption opt = pendingOptions.get(index);
        AlertDialog confirm = new AlertDialog.Builder(this)
                .setTitle("Delete Urgency Value")
                .setMessage("Remove \"" + opt.getLabel() + "\" from the urgency options list?\n(Existing notes keep their current text value.)")
                .setPositiveButton("Delete", (d, w) -> {
                    hasLocalEdits = true;
                    boolean wasDefault = opt.isDefault();
                    pendingOptions.remove(index);
                    if (wasDefault && !pendingOptions.isEmpty()) {
                        pendingOptions.get(pendingOptions.size() - 1).setDefault(true);
                    }
                    rebuildOptionsList();
                })
                .setNegativeButton("Cancel", null)
                .create();
        confirm.show();
        ThemeHelper.styleAlertDialog(confirm);
    }

    private void showAddOrEditDialog(final int editIndex) {
        final boolean isEdit = editIndex >= 0 && editIndex < pendingOptions.size();
        final NoteUrgencyOption existing = isEdit ? pendingOptions.get(editIndex) : null;

        View dialogView = getLayoutInflater().inflate(R.layout.dialog_edit_urgency_option, null);
        TextView tvTitle = dialogView.findViewById(R.id.tvUrgencyDialogTitle);
        EditText etLabel = dialogView.findViewById(R.id.etUrgencyLabel);
        EditText etWeight = dialogView.findViewById(R.id.etUrgencyWeight);
        View viewColorPreview = dialogView.findViewById(R.id.viewUrgencyDialogColorPreview);
        TextView tvColorText = dialogView.findViewById(R.id.tvUrgencyDialogColorText);
        Button btnPickColor = dialogView.findViewById(R.id.btnUrgencyPickColor);
        Button btnResetColor = dialogView.findViewById(R.id.btnUrgencyResetColor);
        CheckBox cbIsDefault = dialogView.findViewById(R.id.cbUrgencyIsDefault);
        CheckBox cbRenameNotes = dialogView.findViewById(R.id.cbRenameExistingNotes);

        int cardBg = AppSettings.getAppColorByKey(this, AppColorConfig.KEY_CARD_BG);
        int primaryText = AppSettings.getAppColorByKey(this, AppColorConfig.KEY_PRIMARY_TEXT);
        int secondaryText = AppSettings.getAppColorByKey(this, AppColorConfig.KEY_SECONDARY_TEXT);
        int accent = AppSettings.getAppColorByKey(this, AppColorConfig.KEY_ACCENT);
        int btnColor = AppSettings.getButtonColor(this);
        int cbTint = AppSettings.getAppColorByKey(this, AppColorConfig.KEY_NOTES_CHECKBOX_TINT);
        int defaultUrgColor = AppSettings.getAppColorByKey(this, AppColorConfig.KEY_NOTE_URG_TEXT);

        dialogView.setBackgroundColor(cardBg);
        tvTitle.setTextColor(primaryText);
        tvColorText.setTextColor(secondaryText);
        ThemeHelper.applyEditTextColors(etLabel, primaryText, secondaryText, accent);
        ThemeHelper.applyEditTextColors(etWeight, primaryText, secondaryText, accent);
        ThemeHelper.applyCheckBoxColors(cbIsDefault, primaryText, cbTint);
        ThemeHelper.applyCheckBoxColors(cbRenameNotes, primaryText, cbTint);
        ThemeHelper.applyColorToButton(btnPickColor, btnColor);
        ThemeHelper.applyColorToButton(btnResetColor, btnColor);

        final String[] selectedHex = new String[]{isEdit ? existing.getColorHex() : ""};

        Runnable refreshColorPreview = () -> {
            if (selectedHex[0] == null || selectedHex[0].trim().isEmpty()) {
                applySwatchBackground(viewColorPreview, defaultUrgColor);
                tvColorText.setText("Theme Default (" + AppSettings.colorToHex(defaultUrgColor) + ")");
            } else {
                int parsed = defaultUrgColor;
                try {
                    parsed = Color.parseColor(selectedHex[0]);
                } catch (Exception ignored) {}
                applySwatchBackground(viewColorPreview, parsed);
                tvColorText.setText(selectedHex[0]);
            }
        };

        if (isEdit) {
            tvTitle.setText("Edit Urgency Value");
            etLabel.setText(existing.getLabel());
            etWeight.setText(String.valueOf(existing.getPriorityWeight()));
            cbIsDefault.setChecked(existing.isDefault());
            cbRenameNotes.setVisibility(View.VISIBLE);
            cbRenameNotes.setChecked(true);
        } else {
            tvTitle.setText("Add Urgency Value");
            int suggestedWeight = pendingOptions.isEmpty() ? 50 : (pendingOptions.get(0).getPriorityWeight() + 10);
            etWeight.setText(String.valueOf(suggestedWeight));
            cbIsDefault.setChecked(false);
            cbRenameNotes.setVisibility(View.GONE);
        }
        refreshColorPreview.run();

        View.OnClickListener openPicker = v -> {
            int startColor = defaultUrgColor;
            if (selectedHex[0] != null && !selectedHex[0].isEmpty()) {
                try {
                    startColor = Color.parseColor(selectedHex[0]);
                } catch (Exception ignored) {}
            }
            showUrgencyColorPicker(startColor, chosenColor -> {
                selectedHex[0] = AppSettings.colorToHex(chosenColor);
                refreshColorPreview.run();
            });
        };
        btnPickColor.setOnClickListener(openPicker);
        viewColorPreview.setOnClickListener(openPicker);

        btnResetColor.setOnClickListener(v -> {
            selectedHex[0] = "";
            refreshColorPreview.run();
        });

        AlertDialog dialog = new AlertDialog.Builder(this)
                .setView(dialogView)
                .setPositiveButton(isEdit ? "Apply" : "Add", null)
                .setNegativeButton("Cancel", null)
                .create();

        dialog.show();
        ThemeHelper.styleAlertDialog(dialog);

        dialog.getButton(AlertDialog.BUTTON_POSITIVE).setOnClickListener(v -> {
            String newLabel = etLabel.getText().toString().trim();
            if (newLabel.isEmpty()) {
                etLabel.setError("Name cannot be empty");
                etLabel.requestFocus();
                return;
            }

            for (int i = 0; i < pendingOptions.size(); i++) {
                if (i == editIndex) continue;
                if (pendingOptions.get(i).getLabel().equalsIgnoreCase(newLabel)) {
                    etLabel.setError("This urgency name already exists");
                    etLabel.requestFocus();
                    return;
                }
            }

            int weight;
            try {
                weight = Integer.parseInt(etWeight.getText().toString().trim());
            } catch (NumberFormatException e) {
                etWeight.setError("Enter a valid integer weight");
                etWeight.requestFocus();
                return;
            }

            hasLocalEdits = true;
            boolean makeDefault = cbIsDefault.isChecked();
            if (makeDefault) {
                for (NoteUrgencyOption opt : pendingOptions) {
                    opt.setDefault(false);
                }
            }

            if (isEdit) {
                String oldLabel = existing.getLabel();
                if (!oldLabel.equals(newLabel) && cbRenameNotes.isChecked()) {
                    recordPendingRename(oldLabel, newLabel);
                }
                existing.setLabel(newLabel);
                existing.setPriorityWeight(weight);
                existing.setColorHex(selectedHex[0]);
                existing.setDefault(makeDefault);
            } else {
                pendingOptions.add(new NoteUrgencyOption(newLabel, weight, selectedHex[0], makeDefault));
            }

            dialog.dismiss();
            rebuildOptionsList();
        });
    }

    private void recordPendingRename(String oldLabel, String newLabel) {
        String updatedExistingKey = null;
        for (Map.Entry<String, String> entry : pendingRenames.entrySet()) {
            if (entry.getValue().equals(oldLabel)) {
                updatedExistingKey = entry.getKey();
                break;
            }
        }
        if (updatedExistingKey != null) {
            if (updatedExistingKey.equals(newLabel)) {
                pendingRenames.remove(updatedExistingKey);
            } else {
                pendingRenames.put(updatedExistingKey, newLabel);
            }
        } else {
            pendingRenames.put(oldLabel, newLabel);
        }
    }

    private interface OnColorPickedListener {
        void onColorPicked(int color);
    }

    private void showUrgencyColorPicker(int initialColor, OnColorPickedListener listener) {
        View pickerView = getLayoutInflater().inflate(R.layout.dialog_color_picker, null);

        TextView tvTitle = pickerView.findViewById(R.id.cpTitle);
        ColorSatValView satValPicker = pickerView.findViewById(R.id.cpSatValPicker);
        ColorHueBarView huePicker = pickerView.findViewById(R.id.cpHuePicker);
        View colorPreview = pickerView.findViewById(R.id.cpColorPreview);
        EditText etHex = pickerView.findViewById(R.id.cpEtHex);

        int cardBg = AppSettings.getAppColorByKey(this, AppColorConfig.KEY_CARD_BG);
        int primaryText = AppSettings.getAppColorByKey(this, AppColorConfig.KEY_PRIMARY_TEXT);
        int secondaryText = AppSettings.getAppColorByKey(this, AppColorConfig.KEY_SECONDARY_TEXT);
        int accent = AppSettings.getAppColorByKey(this, AppColorConfig.KEY_ACCENT);
        pickerView.setBackgroundColor(cardBg);
        tvTitle.setTextColor(primaryText);
        ThemeHelper.applyEditTextColors(etHex, primaryText, secondaryText, accent);
        tvTitle.setText("Pick Urgency Text Color");

        final float[] hsv = new float[3];
        final boolean[] updating = {false};

        Runnable updateViews = () -> {
            int color = Color.HSVToColor(hsv);
            applySwatchBackground(colorPreview, color);
            updating[0] = true;
            etHex.setText(String.format("%06X", (0xFFFFFF & color)));
            updating[0] = false;
        };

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
            int presetColor = AppSettings.getAppColorByKey(this, AppColorConfig.KEY_NOTE_URG_TEXT);
            int id = v.getId();
            if (id == R.id.cpPresetBlue) presetColor = Color.parseColor("#1565C0");
            else if (id == R.id.cpPresetGreen) presetColor = Color.parseColor("#2E7D32");
            else if (id == R.id.cpPresetYellow) presetColor = Color.parseColor("#F9A825");
            else if (id == R.id.cpPresetOrange) presetColor = Color.parseColor("#EF6C00");
            else if (id == R.id.cpPresetPurple) presetColor = Color.parseColor("#7B1FA2");
            else if (id == R.id.cpPresetRed) presetColor = Color.parseColor("#C62828");

            Color.colorToHSV(presetColor, hsv);
            huePicker.setHue(hsv[0]);
            satValPicker.setHue(hsv[0]);
            satValPicker.setSatVal(hsv[1], hsv[2]);
            updateViews.run();
        };

        pickerView.findViewById(R.id.cpPresetDefault).setOnClickListener(presetClick);
        pickerView.findViewById(R.id.cpPresetBlue).setOnClickListener(presetClick);
        pickerView.findViewById(R.id.cpPresetGreen).setOnClickListener(presetClick);
        pickerView.findViewById(R.id.cpPresetYellow).setOnClickListener(presetClick);
        pickerView.findViewById(R.id.cpPresetOrange).setOnClickListener(presetClick);
        pickerView.findViewById(R.id.cpPresetPurple).setOnClickListener(presetClick);
        pickerView.findViewById(R.id.cpPresetRed).setOnClickListener(presetClick);

        AlertDialog colorDlg = new AlertDialog.Builder(this)
                .setView(pickerView)
                .setPositiveButton("Select", (d, w) -> {
                    if (listener != null) {
                        listener.onColorPicked(Color.HSVToColor(hsv));
                    }
                })
                .setNegativeButton("Cancel", null)
                .create();
        colorDlg.show();
        ThemeHelper.styleAlertDialog(colorDlg);
    }

    private void applySwatchBackground(View view, int color) {
        GradientDrawable drawable = new GradientDrawable();
        drawable.setColor(color);
        drawable.setStroke(2, Color.parseColor("#9E9E9E"));
        view.setBackground(drawable);
    }
}