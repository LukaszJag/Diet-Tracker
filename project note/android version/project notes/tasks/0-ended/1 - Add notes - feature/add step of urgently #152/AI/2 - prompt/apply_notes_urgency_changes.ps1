param(
    [switch]$ApplyToAzure,
    [switch]$SkipPrompt
)

$ErrorActionPreference = "Stop"

# Resolve paths
$ScriptDir = if ($PSScriptRoot) { $PSScriptRoot } else { (Get-Location).Path }
$CandidateSrcRoot = [System.IO.Path]::GetFullPath((Join-Path $ScriptDir "..\..\app\src"))
if (-not (Test-Path $CandidateSrcRoot)) {
    $FallbackRoot = "F:\Linux-Windows-Files\1-learning\1-Java-Ecosystem\1-Projects\Diet_Tracker\Diet-Tracker\projects\Android-version\app\src"
    if (Test-Path $FallbackRoot) {
        $CandidateSrcRoot = $FallbackRoot
    } else {
        throw "Could not find app\src root. Checked: $CandidateSrcRoot"
    }
}

$SrcRoot = $CandidateSrcRoot
$Timestamp = Get-Date -Format "yyyyMMdd_HHmmss"
$BackupRoot = [System.IO.Path]::GetFullPath((Join-Path $ScriptDir "..\backups\notes_urgency_$Timestamp"))
$Utf8NoBom = New-Object System.Text.UTF8Encoding($false)

Write-Host "==========================================================" -ForegroundColor Cyan
Write-Host " Notes Urgency Feature + Settings + Azure SQL Patch Script" -ForegroundColor Cyan
Write-Host " Script Dir : $ScriptDir"
Write-Host " Project Src: $SrcRoot"
Write-Host " Backup Dir : $BackupRoot"
Write-Host "==========================================================" -ForegroundColor Cyan

function Ensure-ParentDir([string]$FilePath) {
    $dir = Split-Path -Parent $FilePath
    if (-not (Test-Path $dir)) {
        New-Item -ItemType Directory -Path $dir -Force | Out-Null
    }
}

function Backup-ExistingFile([string]$RelPath) {
    $fullPath = Join-Path $SrcRoot $RelPath
    if (Test-Path $fullPath) {
        $backupPath = Join-Path $BackupRoot $RelPath
        Ensure-ParentDir $backupPath
        Copy-Item -Path $fullPath -Destination $backupPath -Force
    }
}

function Write-ProjectFile([string]$RelPath, [string]$Content) {
    $fullPath = Join-Path $SrcRoot $RelPath
    Backup-ExistingFile $RelPath
    Ensure-ParentDir $fullPath
    $normalized = ($Content -replace "`r`n", "`n") -replace "`n", "`r`n"
    [System.IO.File]::WriteAllText($fullPath, $normalized, $Utf8NoBom)
    Write-Host "[WRITE] $RelPath" -ForegroundColor Green
}

function Write-RawFile([string]$FullPath, [string]$Content) {
    Ensure-ParentDir $FullPath
    $normalized = ($Content -replace "`r`n", "`n") -replace "`n", "`r`n"
    [System.IO.File]::WriteAllText($FullPath, $normalized, $Utf8NoBom)
    Write-Host "[WRITE] $FullPath" -ForegroundColor Green
}

function Patch-ProjectFile {
    param(
        [string]$RelPath,
        [array]$Operations
    )
    $fullPath = Join-Path $SrcRoot $RelPath
    if (-not (Test-Path $fullPath)) {
        throw "Target file not found: $fullPath"
    }

    Backup-ExistingFile $RelPath
    $raw = [System.IO.File]::ReadAllText($fullPath, [System.Text.Encoding]::UTF8)
    $hadCrlf = $raw.Contains("`r`n")
    $text = $raw -replace "`r`n", "`n"

    foreach ($op in $Operations) {
        $name = $op.Name
        $marker = $op.IdempotencyMarker
        $find = $op.Find -replace "`r`n", "`n"
        $replace = $op.Replace -replace "`r`n", "`n"

        if ($marker -and $text.Contains($marker)) {
            Write-Host "  [SKIP] $RelPath -> $name (already applied)" -ForegroundColor Yellow
            continue
        }

        if (-not $text.Contains($find)) {
            throw "Anchor not found in '$RelPath' for step '$name'."
        }

        $idx = $text.IndexOf($find)
        $text = $text.Substring(0, $idx) + $replace + $text.Substring($idx + $find.Length)
        Write-Host "  [PATCH] $RelPath -> $name" -ForegroundColor Green
    }

    $outputText = if ($hadCrlf) { $text -replace "`n", "`r`n" } else { $text }
    [System.IO.File]::WriteAllText($fullPath, $outputText, $Utf8NoBom)
}

# ==============================================================================
# 1. AZURE SQL MIGRATION SCRIPT
# ==============================================================================
$SqlMigrationContent = @'
SET NOCOUNT ON;

-- 1. Convert [diet_tracker_schema].[notes].[is_urgently] from BIT/INT to NVARCHAR(100) if needed
IF EXISTS (
    SELECT 1
    FROM INFORMATION_SCHEMA.COLUMNS
    WHERE TABLE_SCHEMA = 'diet_tracker_schema'
      AND TABLE_NAME = 'notes'
      AND COLUMN_NAME = 'is_urgently'
      AND DATA_TYPE NOT IN ('nvarchar', 'varchar')
)
BEGIN
    DECLARE @dropSql NVARCHAR(MAX) = N'';

    SELECT @dropSql = @dropSql + N'ALTER TABLE [diet_tracker_schema].[notes] DROP CONSTRAINT [' + dc.name + N']; '
    FROM sys.default_constraints dc
    INNER JOIN sys.columns c ON dc.parent_object_id = c.object_id AND dc.parent_column_id = c.column_id
    INNER JOIN sys.tables t ON t.object_id = c.object_id
    INNER JOIN sys.schemas s ON s.schema_id = t.schema_id
    WHERE s.name = 'diet_tracker_schema' AND t.name = 'notes' AND c.name = 'is_urgently';

    SELECT @dropSql = @dropSql + N'ALTER TABLE [diet_tracker_schema].[notes] DROP CONSTRAINT [' + cc.name + N']; '
    FROM sys.check_constraints cc
    INNER JOIN sys.columns c ON cc.parent_object_id = c.object_id AND cc.parent_column_id = c.column_id
    INNER JOIN sys.tables t ON t.object_id = c.object_id
    INNER JOIN sys.schemas s ON s.schema_id = t.schema_id
    WHERE s.name = 'diet_tracker_schema' AND t.name = 'notes' AND c.name = 'is_urgently';

    IF LEN(@dropSql) > 0
        EXEC sp_executesql @dropSql;

    EXEC sp_executesql N'ALTER TABLE [diet_tracker_schema].[notes] ALTER COLUMN [is_urgently] NVARCHAR(100) NULL;';

    EXEC sp_executesql N'
        UPDATE [diet_tracker_schema].[notes]
        SET [is_urgently] = CASE
            WHEN [is_urgently] IN (N''1'', N''true'', N''True'', N''TRUE'') THEN N''ASAP''
            WHEN [is_urgently] IN (N''0'', N''false'', N''False'', N''FALSE'') OR [is_urgently] IS NULL OR LTRIM(RTRIM([is_urgently])) = N'''' THEN N''no urgent scale''
            ELSE [is_urgently]
        END;';

    EXEC sp_executesql N'ALTER TABLE [diet_tracker_schema].[notes] ADD CONSTRAINT [DF_notes_is_urgently] DEFAULT N''no urgent scale'' FOR [is_urgently];';
END
ELSE IF EXISTS (
    SELECT 1
    FROM INFORMATION_SCHEMA.COLUMNS
    WHERE TABLE_SCHEMA = 'diet_tracker_schema'
      AND TABLE_NAME = 'notes'
      AND COLUMN_NAME = 'is_urgently'
      AND DATA_TYPE IN ('nvarchar', 'varchar')
      AND (CHARACTER_MAXIMUM_LENGTH IS NOT NULL AND CHARACTER_MAXIMUM_LENGTH < 100 AND CHARACTER_MAXIMUM_LENGTH <> -1)
)
BEGIN
    EXEC sp_executesql N'ALTER TABLE [diet_tracker_schema].[notes] ALTER COLUMN [is_urgently] NVARCHAR(100) NULL;';
END;

IF EXISTS (
    SELECT 1
    FROM INFORMATION_SCHEMA.COLUMNS
    WHERE TABLE_SCHEMA = 'diet_tracker_schema'
      AND TABLE_NAME = 'notes'
      AND COLUMN_NAME = 'is_urgently'
      AND DATA_TYPE IN ('nvarchar', 'varchar')
)
BEGIN
    EXEC sp_executesql N'
        UPDATE [diet_tracker_schema].[notes]
        SET [is_urgently] = N''no urgent scale''
        WHERE [is_urgently] IS NULL OR LTRIM(RTRIM([is_urgently])) = N'''';';
END;

-- 2. Seed default customizable urgency options in [diet_tracker_schema].[app_settings] if none exist yet
IF EXISTS (
    SELECT 1
    FROM INFORMATION_SCHEMA.TABLES
    WHERE TABLE_SCHEMA = 'diet_tracker_schema'
      AND TABLE_NAME = 'app_settings'
)
AND NOT EXISTS (
    SELECT 1
    FROM [diet_tracker_schema].[app_settings]
    WHERE CHARINDEX(N'note_urgency_item_', [setting_key]) = 1
)
BEGIN
    INSERT INTO [diet_tracker_schema].[app_settings] ([setting_key], [setting_value])
    VALUES
        (N'note_urgency_item_0', N'60||0|ASAP'),
        (N'note_urgency_item_1', N'50||0|Day task'),
        (N'note_urgency_item_2', N'40||0|Week to done'),
        (N'note_urgency_item_3', N'30||0|To end of month'),
        (N'note_urgency_item_4', N'20||0|Optional'),
        (N'note_urgency_item_5', N'0||1|no urgent scale');
END;

SELECT 1 AS success;
'@

$SqlFilePath = Join-Path $ScriptDir "update_notes_urgency_azure.sql"
Write-RawFile $SqlFilePath $SqlMigrationContent

# ==============================================================================
# 2. NEW JAVA & XML FILES
# ==============================================================================

# 2.1 NoteUrgencyOption.java
Write-ProjectFile "main\java\com\lukaszjag\diet_tracker_android\tools\notes_tool\NoteUrgencyOption.java" @'
package com.lukaszjag.diet_tracker_android.tools.notes_tool;

import android.graphics.Color;

import java.util.ArrayList;
import java.util.List;

public class NoteUrgencyOption {

    private String label;
    private int priorityWeight;
    private String colorHex;
    private boolean isDefault;

    public NoteUrgencyOption(String label, int priorityWeight, String colorHex, boolean isDefault) {
        this.label = label != null ? label.trim() : "";
        this.priorityWeight = priorityWeight;
        this.colorHex = sanitizeColorHex(colorHex);
        this.isDefault = isDefault;
    }

    public String getLabel() {
        return label;
    }

    public void setLabel(String label) {
        this.label = label != null ? label.trim() : "";
    }

    public int getPriorityWeight() {
        return priorityWeight;
    }

    public void setPriorityWeight(int priorityWeight) {
        this.priorityWeight = priorityWeight;
    }

    public String getColorHex() {
        return colorHex;
    }

    public void setColorHex(String colorHex) {
        this.colorHex = sanitizeColorHex(colorHex);
    }

    public boolean isDefault() {
        return isDefault;
    }

    public void setDefault(boolean aDefault) {
        isDefault = aDefault;
    }

    public boolean hasCustomColor() {
        return colorHex != null && !colorHex.trim().isEmpty();
    }

    public int parseColorOrFallback(int fallbackColor) {
        if (!hasCustomColor()) {
            return fallbackColor;
        }
        try {
            return Color.parseColor(colorHex.trim());
        } catch (Exception e) {
            return fallbackColor;
        }
    }

    public NoteUrgencyOption copy() {
        return new NoteUrgencyOption(label, priorityWeight, colorHex, isDefault);
    }

    public String toSettingValue() {
        return priorityWeight + "|" + sanitizeColorHex(colorHex) + "|" + (isDefault ? "1" : "0") + "|" + (label != null ? label : "");
    }

    public static NoteUrgencyOption fromSettingValue(String rawValue) {
        if (rawValue == null || rawValue.trim().isEmpty()) {
            return null;
        }
        String[] parts = rawValue.split("\\|", 4);
        if (parts.length < 4) {
            return null;
        }
        int weight = 0;
        try {
            weight = Integer.parseInt(parts[0].trim());
        } catch (NumberFormatException ignored) {}

        String hex = sanitizeColorHex(parts[1]);
        boolean def = "1".equals(parts[2].trim()) || "true".equalsIgnoreCase(parts[2].trim());
        String lbl = parts[3] != null ? parts[3].trim() : "";
        if (lbl.isEmpty()) {
            return null;
        }
        return new NoteUrgencyOption(lbl, weight, hex, def);
    }

    private static String sanitizeColorHex(String rawHex) {
        if (rawHex == null) return "";
        String trimmed = rawHex.trim();
        if (trimmed.isEmpty()) return "";
        if (!trimmed.startsWith("#")) {
            trimmed = "#" + trimmed;
        }
        if (trimmed.length() == 7 || trimmed.length() == 9) {
            return trimmed.toUpperCase();
        }
        return "";
    }

    public static List<NoteUrgencyOption> getDefaultOptions() {
        List<NoteUrgencyOption> list = new ArrayList<>();
        list.add(new NoteUrgencyOption("ASAP", 60, "", false));
        list.add(new NoteUrgencyOption("Day task", 50, "", false));
        list.add(new NoteUrgencyOption("Week to done", 40, "", false));
        list.add(new NoteUrgencyOption("To end of month", 30, "", false));
        list.add(new NoteUrgencyOption("Optional", 20, "", false));
        list.add(new NoteUrgencyOption("no urgent scale", 0, "", true));
        return list;
    }
}
'@

# 2.2 NotesUrgencySettingsActivity.java
Write-ProjectFile "main\java\com\lukaszjag\diet_tracker_android\gui\settings\NotesUrgencySettingsActivity.java" @'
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
'@

# 2.3 activity_notes_urgency_settings.xml
Write-ProjectFile "main\res\layout\activity_notes_urgency_settings.xml" @'
<?xml version="1.0" encoding="utf-8"?>
<LinearLayout xmlns:android="http://schemas.android.com/apk/res/android"
    android:layout_width="match_parent"
    android:layout_height="match_parent"
    android:background="#F5F5F5"
    android:orientation="vertical"
    android:padding="12dp">

    <TextView
        android:layout_width="match_parent"
        android:layout_height="wrap_content"
        android:text="Notes Urgency Values"
        android:textColor="#222222"
        android:textSize="20sp"
        android:textStyle="bold" />

    <TextView
        android:layout_width="match_parent"
        android:layout_height="wrap_content"
        android:layout_marginTop="2dp"
        android:layout_marginBottom="10dp"
        android:text="Customize urgency options, priority weights (higher = more urgent in sort), and optional text colors. Syncs to Azure SQL."
        android:textColor="#666666"
        android:textSize="11sp" />

    <Button
        android:id="@+id/btnAddUrgencyOption"
        android:layout_width="match_parent"
        android:layout_height="wrap_content"
        android:layout_marginBottom="10dp"
        android:text="+ Add Urgency Value"
        android:textSize="14sp" />

    <ScrollView
        android:layout_width="match_parent"
        android:layout_height="0dp"
        android:layout_weight="1">

        <LinearLayout
            android:id="@+id/llUrgencyOptionsContainer"
            android:layout_width="match_parent"
            android:layout_height="wrap_content"
            android:orientation="vertical" />
    </ScrollView>

    <LinearLayout
        android:layout_width="match_parent"
        android:layout_height="wrap_content"
        android:layout_marginTop="8dp"
        android:orientation="horizontal">

        <Button
            android:id="@+id/btnResetUrgencyOptions"
            android:layout_width="0dp"
            android:layout_height="wrap_content"
            android:layout_marginEnd="6dp"
            android:layout_weight="1"
            android:text="Reset Defaults"
            android:textSize="13sp" />

        <Button
            android:id="@+id/btnSaveUrgencyOptions"
            android:layout_width="0dp"
            android:layout_height="wrap_content"
            android:layout_weight="2"
            android:text="Save &amp; Sync"
            android:textSize="13sp" />
    </LinearLayout>

</LinearLayout>
'@

# 2.4 item_note_urgency_setting.xml
Write-ProjectFile "main\res\layout\item_note_urgency_setting.xml" @'
<?xml version="1.0" encoding="utf-8"?>
<LinearLayout xmlns:android="http://schemas.android.com/apk/res/android"
    android:layout_width="match_parent"
    android:layout_height="wrap_content"
    android:layout_marginBottom="8dp"
    android:background="#FFFFFF"
    android:elevation="2dp"
    android:orientation="vertical"
    android:padding="10dp">

    <LinearLayout
        android:layout_width="match_parent"
        android:layout_height="wrap_content"
        android:gravity="center_vertical"
        android:orientation="horizontal">

        <View
            android:id="@+id/viewUrgencyColorSwatch"
            android:layout_width="28dp"
            android:layout_height="28dp"
            android:background="#C62828" />

        <LinearLayout
            android:layout_width="0dp"
            android:layout_height="wrap_content"
            android:layout_marginStart="10dp"
            android:layout_weight="1"
            android:orientation="vertical">

            <TextView
                android:id="@+id/tvUrgencyItemLabel"
                android:layout_width="wrap_content"
                android:layout_height="wrap_content"
                android:text="ASAP"
                android:textColor="#222222"
                android:textSize="14sp"
                android:textStyle="bold" />

            <TextView
                android:id="@+id/tvUrgencyItemMeta"
                android:layout_width="wrap_content"
                android:layout_height="wrap_content"
                android:text="Weight: 60"
                android:textColor="#666666"
                android:textSize="11sp" />
        </LinearLayout>
    </LinearLayout>

    <LinearLayout
        android:layout_width="match_parent"
        android:layout_height="wrap_content"
        android:layout_marginTop="8dp"
        android:gravity="center_vertical"
        android:orientation="horizontal">

        <Button
            android:id="@+id/btnUrgencyMoveUp"
            style="?android:attr/buttonStyleSmall"
            android:layout_width="34dp"
            android:layout_height="30dp"
            android:layout_marginEnd="4dp"
            android:insetTop="0dp"
            android:insetBottom="0dp"
            android:minWidth="0dp"
            android:minHeight="0dp"
            android:padding="0dp"
            android:text="&#x2191;"
            android:textSize="13sp"
            android:textStyle="bold" />

        <Button
            android:id="@+id/btnUrgencyMoveDown"
            style="?android:attr/buttonStyleSmall"
            android:layout_width="34dp"
            android:layout_height="30dp"
            android:layout_marginEnd="6dp"
            android:insetTop="0dp"
            android:insetBottom="0dp"
            android:minWidth="0dp"
            android:minHeight="0dp"
            android:padding="0dp"
            android:text="&#x2193;"
            android:textSize="13sp"
            android:textStyle="bold" />

        <Button
            android:id="@+id/btnUrgencySetDefault"
            style="?android:attr/buttonStyleSmall"
            android:layout_width="0dp"
            android:layout_height="30dp"
            android:layout_marginEnd="6dp"
            android:layout_weight="1.2"
            android:insetTop="0dp"
            android:insetBottom="0dp"
            android:minWidth="0dp"
            android:minHeight="0dp"
            android:paddingStart="6dp"
            android:paddingTop="0dp"
            android:paddingEnd="6dp"
            android:paddingBottom="0dp"
            android:text="Set Default"
            android:textAllCaps="false"
            android:textSize="10sp" />

        <Button
            android:id="@+id/btnUrgencyEdit"
            style="?android:attr/buttonStyleSmall"
            android:layout_width="0dp"
            android:layout_height="30dp"
            android:layout_marginEnd="4dp"
            android:layout_weight="0.8"
            android:insetTop="0dp"
            android:insetBottom="0dp"
            android:minWidth="0dp"
            android:minHeight="0dp"
            android:paddingStart="6dp"
            android:paddingTop="0dp"
            android:paddingEnd="6dp"
            android:paddingBottom="0dp"
            android:text="Edit"
            android:textAllCaps="false"
            android:textSize="10sp" />

        <Button
            android:id="@+id/btnUrgencyDelete"
            style="?android:attr/buttonStyleSmall"
            android:layout_width="34dp"
            android:layout_height="30dp"
            android:insetTop="0dp"
            android:insetBottom="0dp"
            android:minWidth="0dp"
            android:minHeight="0dp"
            android:padding="0dp"
            android:text="&#x2715;"
            android:textSize="12sp" />
    </LinearLayout>

</LinearLayout>
'@

# 2.5 dialog_edit_urgency_option.xml
Write-ProjectFile "main\res\layout\dialog_edit_urgency_option.xml" @'
<?xml version="1.0" encoding="utf-8"?>
<ScrollView xmlns:android="http://schemas.android.com/apk/res/android"
    android:layout_width="match_parent"
    android:layout_height="wrap_content"
    android:padding="16dp">

    <LinearLayout
        android:layout_width="match_parent"
        android:layout_height="wrap_content"
        android:orientation="vertical">

        <TextView
            android:id="@+id/tvUrgencyDialogTitle"
            android:layout_width="match_parent"
            android:layout_height="wrap_content"
            android:layout_marginBottom="10dp"
            android:text="Urgency Value"
            android:textSize="17sp"
            android:textStyle="bold" />

        <EditText
            android:id="@+id/etUrgencyLabel"
            android:layout_width="match_parent"
            android:layout_height="wrap_content"
            android:hint="Urgency name (e.g. ASAP, Critical, This Week)"
            android:inputType="textCapSentences"
            android:maxLines="1" />

        <EditText
            android:id="@+id/etUrgencyWeight"
            android:layout_width="match_parent"
            android:layout_height="wrap_content"
            android:layout_marginTop="8dp"
            android:hint="Priority weight (higher = more urgent, e.g. 60)"
            android:inputType="numberSigned|number"
            android:maxLines="1" />

        <LinearLayout
            android:layout_width="match_parent"
            android:layout_height="wrap_content"
            android:layout_marginTop="12dp"
            android:gravity="center_vertical"
            android:orientation="horizontal">

            <View
                android:id="@+id/viewUrgencyDialogColorPreview"
                android:layout_width="34dp"
                android:layout_height="30dp"
                android:background="#C62828" />

            <TextView
                android:id="@+id/tvUrgencyDialogColorText"
                android:layout_width="0dp"
                android:layout_height="wrap_content"
                android:layout_marginStart="8dp"
                android:layout_marginEnd="6dp"
                android:layout_weight="1"
                android:text="Theme Default"
                android:textSize="11sp" />

            <Button
                android:id="@+id/btnUrgencyPickColor"
                style="?android:attr/buttonStyleSmall"
                android:layout_width="wrap_content"
                android:layout_height="32dp"
                android:layout_marginEnd="4dp"
                android:insetTop="0dp"
                android:insetBottom="0dp"
                android:minWidth="0dp"
                android:minHeight="0dp"
                android:paddingStart="8dp"
                android:paddingEnd="8dp"
                android:text="Pick"
                android:textAllCaps="false"
                android:textSize="11sp" />

            <Button
                android:id="@+id/btnUrgencyResetColor"
                style="?android:attr/buttonStyleSmall"
                android:layout_width="wrap_content"
                android:layout_height="32dp"
                android:insetTop="0dp"
                android:insetBottom="0dp"
                android:minWidth="0dp"
                android:minHeight="0dp"
                android:paddingStart="8dp"
                android:paddingEnd="8dp"
                android:text="Default"
                android:textAllCaps="false"
                android:textSize="11sp" />
        </LinearLayout>

        <CheckBox
            android:id="@+id/cbUrgencyIsDefault"
            android:layout_width="match_parent"
            android:layout_height="wrap_content"
            android:layout_marginTop="10dp"
            android:text="Set as default urgency for new notes" />

        <CheckBox
            android:id="@+id/cbRenameExistingNotes"
            android:layout_width="match_parent"
            android:layout_height="wrap_content"
            android:checked="true"
            android:text="Update existing notes with old name in Azure SQL"
            android:visibility="gone" />

    </LinearLayout>
</ScrollView>
'@

# 2.6 NotesUrgencyTest.java
Write-ProjectFile "test\java\com\lukaszjag\diet_tracker_android\NotesUrgencyTest.java" @'
package com.lukaszjag.diet_tracker_android;

import static org.junit.Assert.assertEquals;
import static org.junit.Assert.assertNotNull;
import static org.junit.Assert.assertTrue;

import com.lukaszjag.diet_tracker_android.tools.notes_tool.Note;
import com.lukaszjag.diet_tracker_android.tools.notes_tool.NoteUrgencyOption;
import com.lukaszjag.diet_tracker_android.tools.sql_tools.QueryMaker;

import org.junit.Test;

import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

public class NotesUrgencyTest {

    @Test
    public void urgencyOptionSerializationRoundTripPreservesFieldsAndPipeInLabel() {
        NoteUrgencyOption option = new NoteUrgencyOption("Urgent | Today", 85, "#ff1122", true);
        String encoded = option.toSettingValue();
        NoteUrgencyOption decoded = NoteUrgencyOption.fromSettingValue(encoded);

        assertNotNull(decoded);
        assertEquals("Urgent | Today", decoded.getLabel());
        assertEquals(85, decoded.getPriorityWeight());
        assertEquals("#FF1122", decoded.getColorHex());
        assertTrue(decoded.isDefault());
    }

    @Test
    public void defaultOptionsStartWithAsapAndEndWithNoUrgentScale() {
        List<NoteUrgencyOption> defaults = NoteUrgencyOption.getDefaultOptions();
        assertEquals(6, defaults.size());
        assertEquals("ASAP", defaults.get(0).getLabel());
        assertEquals("no urgent scale", defaults.get(defaults.size() - 1).getLabel());
        assertTrue(defaults.get(defaults.size() - 1).isDefault());
    }

    @Test
    public void normalizeRawUrgencyHandlesLegacyAndCustomValues() {
        assertEquals("no urgent scale", Note.normalizeRawUrgency(null));
        assertEquals("no urgent scale", Note.normalizeRawUrgency("0"));
        assertEquals("no urgent scale", Note.normalizeRawUrgency("false"));
        assertEquals("ASAP", Note.normalizeRawUrgency("1"));
        assertEquals("ASAP", Note.normalizeRawUrgency("true"));
        assertEquals("My Custom Priority", Note.normalizeRawUrgency("My Custom Priority"));
    }

    @Test
    public void queryMakerBuildsUnicodeSafeUrgencyInsertAndUpdate() {
        String insertSql = QueryMaker.insertNoteQuery(
                "Title", "Sub", "Desc", "Java ecosystem", "Java",
                "High | O'Clock", true, false, true, false, false, false,
                "2026-12-27 00:00:00", null);
        assertTrue(insertSql.contains("N'High | O''Clock'"));
        assertTrue(insertSql.contains("[is_urgently]"));

        String updateSql = QueryMaker.updateNoteQuery(
                10L, "Title", "Sub", "Desc", "Java ecosystem", "Java",
                "Day task", true, false, true, false, false, false, null);
        assertTrue(updateSql.contains("[is_urgently] = N'Day task'"));
    }

    @Test
    public void queryMakerBuildsUrgencySettingsSyncAndRenameSql() {
        Map<String, String> items = new LinkedHashMap<>();
        items.put("note_urgency_item_0", "90|#C62828|0|Critical");
        Map<String, String> renames = new LinkedHashMap<>();
        renames.put("Day task", "Today Focus");

        String sql = QueryMaker.saveNoteUrgencySettingsQuery(items, renames);
        assertTrue(sql.contains("DELETE FROM [diet_tracker_schema].[app_settings]"));
        assertTrue(sql.contains("note_urgency_item_0"));
        assertTrue(sql.contains("N'Critical'"));
        assertTrue(sql.contains("sp_executesql"));
        assertTrue(sql.contains("Today Focus"));

        String schemaSql = QueryMaker.ensureNotesUrgencySchemaQuery();
        assertTrue(schemaSql.contains("ALTER COLUMN [is_urgently] NVARCHAR(100) NULL"));
    }
}
'@

# ==============================================================================
# 3. PATCH EXISTING FILES
# ==============================================================================

# 3.1 AndroidManifest.xml
Patch-ProjectFile "main\AndroidManifest.xml" @(
    @{
        Name = "Register NotesUrgencySettingsActivity"
        IdempotencyMarker = "NotesUrgencySettingsActivity"
        Find = @'
        <activity
            android:name=".gui.settings.NotesSettingsActivity"
            android:exported="false"
            android:label="Notes Settings" />
'@
        Replace = @'
        <activity
            android:name=".gui.settings.NotesSettingsActivity"
            android:exported="false"
            android:label="Notes Settings" />

        <activity
            android:name=".gui.settings.NotesUrgencySettingsActivity"
            android:exported="false"
            android:label="Notes Urgency Values" />
'@
    }
)

# 3.2 SettingsActivity.java & activity_settings.xml
Patch-ProjectFile "main\res\layout\activity_settings.xml" @(
    @{
        Name = "Add Notes Urgency Values button"
        IdempotencyMarker = "btnNotesUrgencySettings"
        Find = @'
    <Button
        android:id="@+id/btnNotesSettings"
        android:layout_width="match_parent"
        android:layout_height="wrap_content"
        android:text="Notes settings"
        android:textSize="15sp"
        android:layout_marginBottom="12dp" />
'@
        Replace = @'
    <Button
        android:id="@+id/btnNotesSettings"
        android:layout_width="match_parent"
        android:layout_height="wrap_content"
        android:text="Notes settings"
        android:textSize="15sp"
        android:layout_marginBottom="12dp" />

    <Button
        android:id="@+id/btnNotesUrgencySettings"
        android:layout_width="match_parent"
        android:layout_height="wrap_content"
        android:text="Notes Urgency Values"
        android:textSize="15sp"
        android:layout_marginBottom="12dp" />
'@
    }
)

Patch-ProjectFile "main\java\com\lukaszjag\diet_tracker_android\gui\settings\SettingsActivity.java" @(
    @{
        Name = "Bind btnNotesUrgencySettings"
        IdempotencyMarker = "btnNotesUrgencySettings"
        Find = @'
        Button btnNotesSettings = findViewById(R.id.btnNotesSettings);
        Button btnNotesUiSettings = findViewById(R.id.btnNotesUiSettings);
'@
        Replace = @'
        Button btnNotesSettings = findViewById(R.id.btnNotesSettings);
        Button btnNotesUrgencySettings = findViewById(R.id.btnNotesUrgencySettings);
        Button btnNotesUiSettings = findViewById(R.id.btnNotesUiSettings);
'@
    },
    @{
        Name = "Click listener for btnNotesUrgencySettings"
        IdempotencyMarker = "NotesUrgencySettingsActivity.class"
        Find = @'
        btnNotesSettings.setOnClickListener(v ->
                startActivity(new Intent(SettingsActivity.this, NotesSettingsActivity.class)));
'@
        Replace = @'
        btnNotesSettings.setOnClickListener(v ->
                startActivity(new Intent(SettingsActivity.this, NotesSettingsActivity.class)));

        if (btnNotesUrgencySettings != null) {
            btnNotesUrgencySettings.setOnClickListener(v ->
                    startActivity(new Intent(SettingsActivity.this, NotesUrgencySettingsActivity.class)));
        }
'@
    }
)

# 3.3 NotesSettingsActivity.java & activity_notes_settings.xml
Patch-ProjectFile "main\res\layout\activity_notes_settings.xml" @(
    @{
        Name = "Add Customize Urgency Values button"
        IdempotencyMarker = "btnOpenNotesUrgencySettings"
        Find = @'
    <Button
        android:id="@+id/btnOpenNotesUiSizes"
        android:layout_width="match_parent"
        android:layout_height="wrap_content"
        android:layout_marginBottom="10dp"
        android:text="Adjust CheckBoxes &amp; UI Sizes"
        android:textSize="14sp" />
'@
        Replace = @'
    <Button
        android:id="@+id/btnOpenNotesUiSizes"
        android:layout_width="match_parent"
        android:layout_height="wrap_content"
        android:layout_marginBottom="10dp"
        android:text="Adjust CheckBoxes &amp; UI Sizes"
        android:textSize="14sp" />

    <Button
        android:id="@+id/btnOpenNotesUrgencySettings"
        android:layout_width="match_parent"
        android:layout_height="wrap_content"
        android:layout_marginBottom="10dp"
        android:text="Customize Urgency Values"
        android:textSize="14sp" />
'@
    }
)

Patch-ProjectFile "main\java\com\lukaszjag\diet_tracker_android\gui\settings\NotesSettingsActivity.java" @(
    @{
        Name = "Wire btnOpenNotesUrgencySettings"
        IdempotencyMarker = "btnOpenNotesUrgencySettings"
        Find = @'
        Button btnOpenNotesUiSizes = findViewById(R.id.btnOpenNotesUiSizes);
        if (btnOpenNotesUiSizes != null) {
            btnOpenNotesUiSizes.setOnClickListener(v ->
                    startActivity(new Intent(NotesSettingsActivity.this, NotesUiSettingsActivity.class)));
        }
'@
        Replace = @'
        Button btnOpenNotesUiSizes = findViewById(R.id.btnOpenNotesUiSizes);
        if (btnOpenNotesUiSizes != null) {
            btnOpenNotesUiSizes.setOnClickListener(v ->
                    startActivity(new Intent(NotesSettingsActivity.this, NotesUiSettingsActivity.class)));
        }

        Button btnOpenNotesUrgencySettings = findViewById(R.id.btnOpenNotesUrgencySettings);
        if (btnOpenNotesUrgencySettings != null) {
            btnOpenNotesUrgencySettings.setOnClickListener(v ->
                    startActivity(new Intent(NotesSettingsActivity.this, NotesUrgencySettingsActivity.class)));
        }
'@
    }
)

# 3.4 Note.java
Patch-ProjectFile "main\java\com\lukaszjag\diet_tracker_android\tools\notes_tool\Note.java" @(
    @{
        Name = "Add Context and AppSettings imports"
        IdempotencyMarker = "import com.lukaszjag.diet_tracker_android.tools.settings.AppSettings;"
        Find = @'
import com.lukaszjag.diet_tracker_android.tools.notes_tool.categories.learning_categories.LearningCategories;
'@
        Replace = @'
import android.content.Context;

import com.lukaszjag.diet_tracker_android.tools.notes_tool.categories.learning_categories.LearningCategories;
import com.lukaszjag.diet_tracker_android.tools.settings.AppSettings;
'@
    },
    @{
        Name = "Add List import"
        IdempotencyMarker = "import java.util.List;"
        Find = @'
import java.util.Date;
'@
        Replace = @'
import java.util.Date;
import java.util.List;
'@
    },
    @{
        Name = "Add normalizeRawUrgency and dynamic scale helper"
        IdempotencyMarker = "normalizeRawUrgency"
        Find = @'
    public JSONObject toJsonObject() {
'@
        Replace = @'
    public static String normalizeRawUrgency(String rawUrgency) {
        return normalizeRawUrgency(rawUrgency, null);
    }

    public static String normalizeRawUrgency(String rawUrgency, Context context) {
        if (rawUrgency == null) {
            return resolveZeroUrgencyLabel(context);
        }
        String trimmed = rawUrgency.trim();
        if (trimmed.isEmpty() || "null".equalsIgnoreCase(trimmed) || "-".equals(trimmed)) {
            return resolveZeroUrgencyLabel(context);
        }
        if (context != null) {
            NoteUrgencyOption exactMatch = AppSettings.findUrgencyOptionByLabel(context, trimmed);
            if (exactMatch != null) {
                return exactMatch.getLabel();
            }
        }
        if ("0".equals(trimmed) || "false".equalsIgnoreCase(trimmed)) {
            return resolveZeroUrgencyLabel(context);
        }
        if ("1".equals(trimmed) || "true".equalsIgnoreCase(trimmed)) {
            if (context != null) {
                NoteUrgencyOption asap = AppSettings.findUrgencyOptionByLabel(context, "ASAP");
                if (asap != null) {
                    return asap.getLabel();
                }
                List<NoteUrgencyOption> opts = AppSettings.getNoteUrgencyOptions(context);
                if (!opts.isEmpty()) {
                    return opts.get(0).getLabel();
                }
            }
            return "ASAP";
        }
        return trimmed;
    }

    private static String resolveZeroUrgencyLabel(Context context) {
        if (context != null) {
            NoteUrgencyOption noUrgent = AppSettings.findUrgencyOptionByLabel(context, "no urgent scale");
            if (noUrgent != null) {
                return noUrgent.getLabel();
            }
            return AppSettings.getDefaultUrgencyLabel(context);
        }
        return "no urgent scale";
    }

    public ArrayList<String> getUrgentScaleEnglish(Context context) {
        if (context != null) {
            return new ArrayList<>(AppSettings.getNoteUrgencyLabels(context));
        }
        return urgentScaleEnglish;
    }

    public JSONObject toJsonObject() {
'@
    }
)

# 3.5 QueryMaker.java
Patch-ProjectFile "main\java\com\lukaszjag\diet_tracker_android\tools\sql_tools\QueryMaker.java" @(
    @{
        Name = "Add schema migration and urgency settings SQL helpers"
        IdempotencyMarker = "ensureNotesUrgencySchemaQuery"
        Find = @'
    // Permanent deletion from database
    public static String deleteNotePermanentlyQuery(long id) {
        return "SET NOCOUNT ON; DELETE FROM [diet_tracker_schema].[notes] WHERE [id] = " + id + "; SELECT 1 AS success;";
    }
'@
        Replace = @'
    // Permanent deletion from database
    public static String deleteNotePermanentlyQuery(long id) {
        return "SET NOCOUNT ON; DELETE FROM [diet_tracker_schema].[notes] WHERE [id] = " + id + "; SELECT 1 AS success;";
    }

    // Ensures [diet_tracker_schema].[notes].[is_urgently] is NVARCHAR(100) so custom urgency strings can be stored
    public static String ensureNotesUrgencySchemaQuery() {
        return "SET NOCOUNT ON; " +
                "IF EXISTS (" +
                "SELECT 1 FROM INFORMATION_SCHEMA.COLUMNS " +
                "WHERE TABLE_SCHEMA = 'diet_tracker_schema' AND TABLE_NAME = 'notes' AND COLUMN_NAME = 'is_urgently' " +
                "AND DATA_TYPE NOT IN ('nvarchar', 'varchar')" +
                ") BEGIN " +
                "DECLARE @dropSql NVARCHAR(MAX) = N''; " +
                "SELECT @dropSql = @dropSql + N'ALTER TABLE [diet_tracker_schema].[notes] DROP CONSTRAINT [' + dc.name + N']; ' " +
                "FROM sys.default_constraints dc " +
                "INNER JOIN sys.columns c ON dc.parent_object_id = c.object_id AND dc.parent_column_id = c.column_id " +
                "INNER JOIN sys.tables t ON t.object_id = c.object_id " +
                "INNER JOIN sys.schemas s ON s.schema_id = t.schema_id " +
                "WHERE s.name = 'diet_tracker_schema' AND t.name = 'notes' AND c.name = 'is_urgently'; " +
                "SELECT @dropSql = @dropSql + N'ALTER TABLE [diet_tracker_schema].[notes] DROP CONSTRAINT [' + cc.name + N']; ' " +
                "FROM sys.check_constraints cc " +
                "INNER JOIN sys.columns c ON cc.parent_object_id = c.object_id AND cc.parent_column_id = c.column_id " +
                "INNER JOIN sys.tables t ON t.object_id = c.object_id " +
                "INNER JOIN sys.schemas s ON s.schema_id = t.schema_id " +
                "WHERE s.name = 'diet_tracker_schema' AND t.name = 'notes' AND c.name = 'is_urgently'; " +
                "IF LEN(@dropSql) > 0 EXEC sp_executesql @dropSql; " +
                "EXEC sp_executesql N'ALTER TABLE [diet_tracker_schema].[notes] ALTER COLUMN [is_urgently] NVARCHAR(100) NULL;'; " +
                "EXEC sp_executesql N'UPDATE [diet_tracker_schema].[notes] SET [is_urgently] = CASE " +
                "WHEN [is_urgently] IN (N''1'', N''true'', N''True'', N''TRUE'') THEN N''ASAP'' " +
                "WHEN [is_urgently] IN (N''0'', N''false'', N''False'', N''FALSE'') OR [is_urgently] IS NULL OR LTRIM(RTRIM([is_urgently])) = N'''' THEN N''no urgent scale'' " +
                "ELSE [is_urgently] END;'; " +
                "EXEC sp_executesql N'ALTER TABLE [diet_tracker_schema].[notes] ADD CONSTRAINT [DF_notes_is_urgently] DEFAULT N''no urgent scale'' FOR [is_urgently];'; " +
                "END " +
                "ELSE IF EXISTS (" +
                "SELECT 1 FROM INFORMATION_SCHEMA.COLUMNS " +
                "WHERE TABLE_SCHEMA = 'diet_tracker_schema' AND TABLE_NAME = 'notes' AND COLUMN_NAME = 'is_urgently' " +
                "AND DATA_TYPE IN ('nvarchar', 'varchar') " +
                "AND (CHARACTER_MAXIMUM_LENGTH IS NOT NULL AND CHARACTER_MAXIMUM_LENGTH < 100 AND CHARACTER_MAXIMUM_LENGTH <> -1)" +
                ") BEGIN " +
                "EXEC sp_executesql N'ALTER TABLE [diet_tracker_schema].[notes] ALTER COLUMN [is_urgently] NVARCHAR(100) NULL;'; " +
                "END; " +
                "SELECT 1 AS success;";
    }

    public static String renameNoteUrgencyInNotesQuery(String oldLabel, String newLabel) {
        if (oldLabel == null || newLabel == null) return "SELECT 1 AS success;";
        String safeOld = oldLabel.trim().replace("'", "''");
        String safeNew = newLabel.trim().replace("'", "''");
        return "SET NOCOUNT ON; " +
                "IF EXISTS (SELECT 1 FROM INFORMATION_SCHEMA.COLUMNS WHERE TABLE_SCHEMA = 'diet_tracker_schema' AND TABLE_NAME = 'notes' AND COLUMN_NAME = 'is_urgently' AND DATA_TYPE IN ('nvarchar', 'varchar')) " +
                "BEGIN " +
                "EXEC sp_executesql N'UPDATE [diet_tracker_schema].[notes] SET [is_urgently] = @newVal WHERE [is_urgently] = @oldVal;', " +
                "N'@newVal NVARCHAR(100), @oldVal NVARCHAR(100)', @newVal = N'" + safeNew + "', @oldVal = N'" + safeOld + "'; " +
                "END; SELECT 1 AS success;";
    }

    public static String saveNoteUrgencySettingsQuery(Map<String, String> itemsMap, Map<String, String> renamedLabels) {
        StringBuilder sb = new StringBuilder();
        sb.append("SET NOCOUNT ON; BEGIN TRANSACTION; ");
        sb.append("DELETE FROM [diet_tracker_schema].[app_settings] WHERE CHARINDEX(N'note_urgency_item_', [setting_key]) = 1; ");

        if (itemsMap != null && !itemsMap.isEmpty()) {
            sb.append("INSERT INTO [diet_tracker_schema].[app_settings] ([setting_key], [setting_value]) VALUES ");
            boolean first = true;
            for (Map.Entry<String, String> entry : itemsMap.entrySet()) {
                String safeKey = entry.getKey() != null ? entry.getKey().replace("'", "''") : "";
                String safeVal = entry.getValue() != null ? entry.getValue().replace("'", "''") : "";
                if (!first) sb.append(", ");
                sb.append("(N'").append(safeKey).append("', N'").append(safeVal).append("')");
                first = false;
            }
            sb.append("; ");
        }

        if (renamedLabels != null && !renamedLabels.isEmpty()) {
            sb.append("IF EXISTS (SELECT 1 FROM INFORMATION_SCHEMA.COLUMNS WHERE TABLE_SCHEMA = 'diet_tracker_schema' AND TABLE_NAME = 'notes' AND COLUMN_NAME = 'is_urgently' AND DATA_TYPE IN ('nvarchar', 'varchar')) BEGIN ");
            for (Map.Entry<String, String> ren : renamedLabels.entrySet()) {
                String oldLbl = ren.getKey();
                String newLbl = ren.getValue();
                if (oldLbl == null || newLbl == null || oldLbl.equals(newLbl)) continue;
                String safeOld = oldLbl.trim().replace("'", "''");
                String safeNew = newLbl.trim().replace("'", "''");
                sb.append("EXEC sp_executesql N'UPDATE [diet_tracker_schema].[notes] SET [is_urgently] = @newVal WHERE [is_urgently] = @oldVal;', ")
                  .append("N'@newVal NVARCHAR(100), @oldVal NVARCHAR(100)', @newVal = N'").append(safeNew).append("', @oldVal = N'").append(safeOld).append("'; ");
            }
            sb.append("END; ");
        }

        sb.append("COMMIT TRANSACTION; SELECT 1 AS success;");
        return sb.toString();
    }
'@
    },
    @{
        Name = "Update insertNoteQuery to support String urgently"
        IdempotencyMarker = "String urgently, boolean isLearning, boolean isGeneral,"
        Find = @'
    public static String insertNoteQuery(String title, String subtitle, String description,
                                         String category, String subcategory,
                                         boolean isUrgently, boolean isLearning, boolean isGeneral,
                                         boolean isToday, boolean isToBuy, String created, String deadline) {
        return insertNoteQuery(title, subtitle, description, category, subcategory,
                isUrgently, isLearning, isGeneral, isToday, isToBuy, false, false, created, deadline);
    }

    public static String insertNoteQuery(String title, String subtitle, String description,
                                         String category, String subcategory,
                                         boolean isUrgently, boolean isLearning, boolean isGeneral,
                                         boolean isToday, boolean isToBuy,
                                         boolean isWeekly, boolean isMonthly,
                                         String created, String deadline) {

        String safeTitle = title != null ? title.replace("'", "''") : "";
        String safeSub = subtitle != null ? subtitle.replace("'", "''") : "";
        String safeDesc = description != null ? description.replace("'", "''") : "";
        String sqlCat = (category == null || category.trim().isEmpty())
                ? "NULL" : "N'" + category.replace("'", "''") + "'";
        String sqlSubcat = (subcategory == null || subcategory.trim().isEmpty())
                ? "NULL" : "N'" + subcategory.replace("'", "''") + "'";

        return "INSERT INTO [diet_tracker_schema].[notes] " +
                "([title], [subtitle], [description], [category], [subcategory], [is_urgently], [is_learning], " +
                "[is_general_to_do], [is_today_task], [is_to_buy_task], [is_weekly_task], [is_monthly_task], " +
                "[is_done], [is_deleted], [date_created], [date_deadline]) " +
                "VALUES (" +
                "N'" + safeTitle + "', " +
                "N'" + safeSub + "', " +
                "N'" + safeDesc + "', " +
                sqlCat + ", " +
                sqlSubcat + ", " +
                (isUrgently ? 1 : 0) + ", " +
                (isLearning ? 1 : 0) + ", " +
                (isGeneral ? 1 : 0) + ", " +
                (isToday ? 1 : 0) + ", " +
                (isToBuy ? 1 : 0) + ", " +
                (isWeekly ? 1 : 0) + ", " +
                (isMonthly ? 1 : 0) + ", " +
                "0, 0, " +
                "'" + created + "', " +
                (deadline == null || deadline.isEmpty() ? "NULL" : "'" + deadline + "'") +
                ");";
    }
'@
        Replace = @'
    public static String insertNoteQuery(String title, String subtitle, String description,
                                         String category, String subcategory,
                                         boolean isUrgently, boolean isLearning, boolean isGeneral,
                                         boolean isToday, boolean isToBuy, String created, String deadline) {
        return insertNoteQuery(title, subtitle, description, category, subcategory,
                isUrgently ? "ASAP" : "no urgent scale",
                isLearning, isGeneral, isToday, isToBuy, false, false, created, deadline);
    }

    public static String insertNoteQuery(String title, String subtitle, String description,
                                         String category, String subcategory,
                                         boolean isUrgently, boolean isLearning, boolean isGeneral,
                                         boolean isToday, boolean isToBuy,
                                         boolean isWeekly, boolean isMonthly,
                                         String created, String deadline) {
        return insertNoteQuery(title, subtitle, description, category, subcategory,
                isUrgently ? "ASAP" : "no urgent scale",
                isLearning, isGeneral, isToday, isToBuy, isWeekly, isMonthly, created, deadline);
    }

    public static String insertNoteQuery(String title, String subtitle, String description,
                                         String category, String subcategory,
                                         String urgently, boolean isLearning, boolean isGeneral,
                                         boolean isToday, boolean isToBuy, String created, String deadline) {
        return insertNoteQuery(title, subtitle, description, category, subcategory,
                urgently, isLearning, isGeneral, isToday, isToBuy, false, false, created, deadline);
    }

    public static String insertNoteQuery(String title, String subtitle, String description,
                                         String category, String subcategory,
                                         String urgently, boolean isLearning, boolean isGeneral,
                                         boolean isToday, boolean isToBuy,
                                         boolean isWeekly, boolean isMonthly,
                                         String created, String deadline) {

        String safeTitle = title != null ? title.replace("'", "''") : "";
        String safeSub = subtitle != null ? subtitle.replace("'", "''") : "";
        String safeDesc = description != null ? description.replace("'", "''") : "";
        String sqlCat = (category == null || category.trim().isEmpty())
                ? "NULL" : "N'" + category.replace("'", "''") + "'";
        String sqlSubcat = (subcategory == null || subcategory.trim().isEmpty())
                ? "NULL" : "N'" + subcategory.replace("'", "''") + "'";
        String safeUrgently = (urgently == null || urgently.trim().isEmpty())
                ? "no urgent scale" : urgently.trim().replace("'", "''");
        String sqlUrgently = "N'" + safeUrgently + "'";

        return "SET NOCOUNT ON; " +
                "INSERT INTO [diet_tracker_schema].[notes] " +
                "([title], [subtitle], [description], [category], [subcategory], [is_urgently], [is_learning], " +
                "[is_general_to_do], [is_today_task], [is_to_buy_task], [is_weekly_task], [is_monthly_task], " +
                "[is_done], [is_deleted], [date_created], [date_deadline]) " +
                "VALUES (" +
                "N'" + safeTitle + "', " +
                "N'" + safeSub + "', " +
                "N'" + safeDesc + "', " +
                sqlCat + ", " +
                sqlSubcat + ", " +
                sqlUrgently + ", " +
                (isLearning ? 1 : 0) + ", " +
                (isGeneral ? 1 : 0) + ", " +
                (isToday ? 1 : 0) + ", " +
                (isToBuy ? 1 : 0) + ", " +
                (isWeekly ? 1 : 0) + ", " +
                (isMonthly ? 1 : 0) + ", " +
                "0, 0, " +
                "'" + created + "', " +
                (deadline == null || deadline.isEmpty() ? "NULL" : "'" + deadline + "'") +
                "); SELECT 1 AS success;";
    }
'@
    },
    @{
        Name = "Update updateNoteQuery to support String urgently"
        IdempotencyMarker = "long id, String title, String subtitle, String description,\n                                         String category, String subcategory,\n                                         String urgently,"
        Find = @'
    public static String updateNoteQuery(long id, String title, String subtitle, String description,
                                         String category, String subcategory,
                                         boolean isUrgently, boolean isLearning, boolean isGeneral,
                                         boolean isToday, boolean isToBuy, String deadline) {
        return updateNoteQuery(id, title, subtitle, description, category, subcategory,
                isUrgently, isLearning, isGeneral, isToday, isToBuy, false, false, deadline);
    }

    public static String updateNoteQuery(long id, String title, String subtitle, String description,
                                         String category, String subcategory,
                                         boolean isUrgently, boolean isLearning, boolean isGeneral,
                                         boolean isToday, boolean isToBuy,
                                         boolean isWeekly, boolean isMonthly,
                                         String deadline) {

        String safeTitle = title != null ? title.replace("'", "''") : "";
        String safeSub = subtitle != null ? subtitle.replace("'", "''") : "";
        String safeDesc = description != null ? description.replace("'", "''") : "";
        String sqlCat = (category == null || category.trim().isEmpty())
                ? "NULL" : "N'" + category.replace("'", "''") + "'";
        String sqlSubcat = (subcategory == null || subcategory.trim().isEmpty())
                ? "NULL" : "N'" + subcategory.replace("'", "''") + "'";

        return "SET NOCOUNT ON; " +
                "UPDATE [diet_tracker_schema].[notes] SET " +
                "[title] = N'" + safeTitle + "', " +
                "[subtitle] = N'" + safeSub + "', " +
                "[description] = N'" + safeDesc + "', " +
                "[category] = " + sqlCat + ", " +
                "[subcategory] = " + sqlSubcat + ", " +
                "[is_urgently] = " + (isUrgently ? 1 : 0) + ", " +
                "[is_learning] = " + (isLearning ? 1 : 0) + ", " +
                "[is_general_to_do] = " + (isGeneral ? 1 : 0) + ", " +
                "[is_today_task] = " + (isToday ? 1 : 0) + ", " +
                "[is_to_buy_task] = " + (isToBuy ? 1 : 0) + ", " +
                "[is_weekly_task] = " + (isWeekly ? 1 : 0) + ", " +
                "[is_monthly_task] = " + (isMonthly ? 1 : 0) + ", " +
                "[date_deadline] = " + (deadline == null || deadline.isEmpty() ? "NULL" : "'" + deadline + "'") + " " +
                "WHERE [id] = " + id + "; SELECT 1 AS success;";
    }
'@
        Replace = @'
    public static String updateNoteQuery(long id, String title, String subtitle, String description,
                                         String category, String subcategory,
                                         boolean isUrgently, boolean isLearning, boolean isGeneral,
                                         boolean isToday, boolean isToBuy, String deadline) {
        return updateNoteQuery(id, title, subtitle, description, category, subcategory,
                isUrgently ? "ASAP" : "no urgent scale",
                isLearning, isGeneral, isToday, isToBuy, false, false, deadline);
    }

    public static String updateNoteQuery(long id, String title, String subtitle, String description,
                                         String category, String subcategory,
                                         boolean isUrgently, boolean isLearning, boolean isGeneral,
                                         boolean isToday, boolean isToBuy,
                                         boolean isWeekly, boolean isMonthly,
                                         String deadline) {
        return updateNoteQuery(id, title, subtitle, description, category, subcategory,
                isUrgently ? "ASAP" : "no urgent scale",
                isLearning, isGeneral, isToday, isToBuy, isWeekly, isMonthly, deadline);
    }

    public static String updateNoteQuery(long id, String title, String subtitle, String description,
                                         String category, String subcategory,
                                         String urgently, boolean isLearning, boolean isGeneral,
                                         boolean isToday, boolean isToBuy, String deadline) {
        return updateNoteQuery(id, title, subtitle, description, category, subcategory,
                urgently, isLearning, isGeneral, isToday, isToBuy, false, false, deadline);
    }

    public static String updateNoteQuery(long id, String title, String subtitle, String description,
                                         String category, String subcategory,
                                         String urgently, boolean isLearning, boolean isGeneral,
                                         boolean isToday, boolean isToBuy,
                                         boolean isWeekly, boolean isMonthly,
                                         String deadline) {

        String safeTitle = title != null ? title.replace("'", "''") : "";
        String safeSub = subtitle != null ? subtitle.replace("'", "''") : "";
        String safeDesc = description != null ? description.replace("'", "''") : "";
        String sqlCat = (category == null || category.trim().isEmpty())
                ? "NULL" : "N'" + category.replace("'", "''") + "'";
        String sqlSubcat = (subcategory == null || subcategory.trim().isEmpty())
                ? "NULL" : "N'" + subcategory.replace("'", "''") + "'";
        String safeUrgently = (urgently == null || urgently.trim().isEmpty())
                ? "no urgent scale" : urgently.trim().replace("'", "''");
        String sqlUrgently = "N'" + safeUrgently + "'";

        return "SET NOCOUNT ON; " +
                "UPDATE [diet_tracker_schema].[notes] SET " +
                "[title] = N'" + safeTitle + "', " +
                "[subtitle] = N'" + safeSub + "', " +
                "[description] = N'" + safeDesc + "', " +
                "[category] = " + sqlCat + ", " +
                "[subcategory] = " + sqlSubcat + ", " +
                "[is_urgently] = " + sqlUrgently + ", " +
                "[is_learning] = " + (isLearning ? 1 : 0) + ", " +
                "[is_general_to_do] = " + (isGeneral ? 1 : 0) + ", " +
                "[is_today_task] = " + (isToday ? 1 : 0) + ", " +
                "[is_to_buy_task] = " + (isToBuy ? 1 : 0) + ", " +
                "[is_weekly_task] = " + (isWeekly ? 1 : 0) + ", " +
                "[is_monthly_task] = " + (isMonthly ? 1 : 0) + ", " +
                "[date_deadline] = " + (deadline == null || deadline.isEmpty() ? "NULL" : "'" + deadline + "'") + " " +
                "WHERE [id] = " + id + "; SELECT 1 AS success;";
    }
'@
    }
)

# 3.6 AppSettings.java
Patch-ProjectFile "main\java\com\lukaszjag\diet_tracker_android\tools\settings\AppSettings.java" @(
    @{
        Name = "Add NoteUrgencyOption and Collections imports"
        IdempotencyMarker = "import com.lukaszjag.diet_tracker_android.tools.notes_tool.NoteUrgencyOption;"
        Find = @'
import com.lukaszjag.diet_tracker_android.tools.sql_tools.RowInTable;

import java.util.ArrayList;
'@
        Replace = @'
import com.lukaszjag.diet_tracker_android.tools.notes_tool.NoteUrgencyOption;
import com.lukaszjag.diet_tracker_android.tools.sql_tools.RowInTable;

import java.util.ArrayList;
import java.util.Collections;
'@
    },
    @{
        Name = "Add urgency setting key constants"
        IdempotencyMarker = "KEY_NOTE_URGENCY_ITEM_PREFIX"
        Find = @'
    public static final String KEY_NOTES_UI_PREFIX = "notes_ui_";
'@
        Replace = @'
    public static final String KEY_NOTES_UI_PREFIX = "notes_ui_";
    public static final String KEY_NOTE_URGENCY_ITEM_PREFIX = "note_urgency_item_";
    private static final String KEY_NOTE_URGENCY_DIRTY = "note_urgency_dirty";
'@
    },
    @{
        Name = "Add Note Urgency settings CRUD and Azure sync methods"
        IdempotencyMarker = "getNoteUrgencyOptions"
        Find = @'
    // --- AZURE SQL SYNC ---
'@
        Replace = @'
    // --- NOTE URGENCY VALUES ---

    public static List<NoteUrgencyOption> getNoteUrgencyOptions(Context context) {
        if (context == null) {
            return NoteUrgencyOption.getDefaultOptions();
        }
        SharedPreferences prefs = context.getSharedPreferences(PREF_NAME, Context.MODE_PRIVATE);
        Map<String, ?> all = prefs.getAll();
        List<NoteUrgencyOption> loaded = new ArrayList<>();
        for (Map.Entry<String, ?> entry : all.entrySet()) {
            String key = entry.getKey();
            if (key != null && key.startsWith(KEY_NOTE_URGENCY_ITEM_PREFIX) && entry.getValue() instanceof String) {
                NoteUrgencyOption opt = NoteUrgencyOption.fromSettingValue((String) entry.getValue());
                if (opt != null) {
                    loaded.add(opt);
                }
            }
        }
        if (loaded.isEmpty()) {
            return NoteUrgencyOption.getDefaultOptions();
        }
        Collections.sort(loaded, (a, b) -> Integer.compare(b.getPriorityWeight(), a.getPriorityWeight()));
        return loaded;
    }

    public static List<String> getNoteUrgencyLabels(Context context) {
        List<NoteUrgencyOption> options = getNoteUrgencyOptions(context);
        List<String> labels = new ArrayList<>(options.size());
        for (NoteUrgencyOption opt : options) {
            labels.add(opt.getLabel());
        }
        return labels;
    }

    public static String getDefaultUrgencyLabel(Context context) {
        List<NoteUrgencyOption> options = getNoteUrgencyOptions(context);
        for (NoteUrgencyOption opt : options) {
            if (opt.isDefault()) {
                return opt.getLabel();
            }
        }
        for (NoteUrgencyOption opt : options) {
            if ("no urgent scale".equalsIgnoreCase(opt.getLabel())) {
                return opt.getLabel();
            }
        }
        return options.isEmpty() ? "no urgent scale" : options.get(options.size() - 1).getLabel();
    }

    public static NoteUrgencyOption findUrgencyOptionByLabel(Context context, String label) {
        if (context == null || label == null) return null;
        String trimmed = label.trim();
        if (trimmed.isEmpty()) return null;
        for (NoteUrgencyOption opt : getNoteUrgencyOptions(context)) {
            if (opt.getLabel().equalsIgnoreCase(trimmed)) {
                return opt;
            }
        }
        return null;
    }

    public static int getNoteUrgencySignature(Context context) {
        int hash = 17;
        for (NoteUrgencyOption opt : getNoteUrgencyOptions(context)) {
            hash = 31 * hash + opt.toSettingValue().hashCode();
        }
        return hash;
    }

    public static Map<String, String> saveNoteUrgencyOptionsLocal(Context context, List<NoteUrgencyOption> options) {
        Map<String, String> sqlMap = new LinkedHashMap<>();
        if (context == null) return sqlMap;

        List<NoteUrgencyOption> clean = new ArrayList<>();
        if (options != null) {
            for (NoteUrgencyOption opt : options) {
                if (opt != null && opt.getLabel() != null && !opt.getLabel().trim().isEmpty()) {
                    clean.add(opt.copy());
                }
            }
        }
        if (clean.isEmpty()) {
            clean.addAll(NoteUrgencyOption.getDefaultOptions());
        }
        Collections.sort(clean, (a, b) -> Integer.compare(b.getPriorityWeight(), a.getPriorityWeight()));

        boolean hasDefault = false;
        for (NoteUrgencyOption opt : clean) {
            if (opt.isDefault()) {
                if (!hasDefault) {
                    hasDefault = true;
                } else {
                    opt.setDefault(false);
                }
            }
        }
        if (!hasDefault) {
            clean.get(clean.size() - 1).setDefault(true);
        }

        SharedPreferences prefs = context.getSharedPreferences(PREF_NAME, Context.MODE_PRIVATE);
        SharedPreferences.Editor editor = prefs.edit();
        for (String existingKey : new ArrayList<>(prefs.getAll().keySet())) {
            if (existingKey.startsWith(KEY_NOTE_URGENCY_ITEM_PREFIX)) {
                editor.remove(existingKey);
            }
        }
        for (int i = 0; i < clean.size(); i++) {
            String key = KEY_NOTE_URGENCY_ITEM_PREFIX + i;
            String val = clean.get(i).toSettingValue();
            editor.putString(key, val);
            sqlMap.put(key, val);
        }
        editor.apply();
        return sqlMap;
    }

    public static void saveNoteUrgencyOptionsWithSync(Context context, List<NoteUrgencyOption> options,
                                                    Map<String, String> renamedLabels, SyncCallback callback) {
        final Context appContext = context.getApplicationContext();
        Map<String, String> sqlMap = saveNoteUrgencyOptionsLocal(appContext, options);
        appContext.getSharedPreferences(PREF_NAME, Context.MODE_PRIVATE)
                .edit().putBoolean(KEY_NOTE_URGENCY_DIRTY, true).apply();

        String query = QueryMaker.saveNoteUrgencySettingsQuery(sqlMap, renamedLabels);
        GetFromSQLDatabase.runAzureQueryAIChat(query, new AzureDataCallback() {
            @Override
            public void onSuccess(ArrayList<RowInTable> resultTable) {
                appContext.getSharedPreferences(PREF_NAME, Context.MODE_PRIVATE)
                        .edit().putBoolean(KEY_NOTE_URGENCY_DIRTY, false).apply();
                if (callback != null) callback.onComplete(true);
            }

            @Override
            public void onFailure(String errorMessage) {
                Log.e(TAG, "Failed to sync note urgency settings: " + errorMessage);
                if (callback != null) callback.onComplete(false);
            }
        });
    }

    public static void resetNoteUrgencyOptionsWithSync(Context context, SyncCallback callback) {
        saveNoteUrgencyOptionsWithSync(context, NoteUrgencyOption.getDefaultOptions(), null, callback);
    }

    // --- AZURE SQL SYNC ---
'@
    },
    @{
        Name = "Sync note_urgency_item_* in syncFromAzure"
        IdempotencyMarker = "cloudUrgencyEntries"
        Find = @'
                boolean hasWidgetBgInCloud = false;
                int cloudWidgetBg = Color.WHITE;

                if (resultTable != null) {
                    for (RowInTable row : resultTable) {
                        String key = row.getValue("setting_key");
                        String value = row.getValue("setting_value");

                        if (key == null || value == null || "null".equalsIgnoreCase(value)) continue;

                        try {
                            if (KEY_CALENDAR_SCALE.equals(key)) {
                                editor.putFloat(KEY_CALENDAR_SCALE, Float.parseFloat(value));
                            } else if (key.startsWith(KEY_NOTE_CATEGORY_COLOR_PREFIX)) {
                                editor.putInt(key, Color.parseColor(value));
                            } else if (key.startsWith(KEY_NOTES_UI_PREFIX)) {
                                NotesUiSizeConfig.SizeSpec spec = NotesUiSizeConfig.findByKey(key);
                                float parsedVal = Float.parseFloat(value);
                                if (spec != null) {
                                    parsedVal = NotesUiSizeConfig.clamp(spec, parsedVal);
                                }
                                editor.putFloat(key, parsedVal);
                            } else if (AppColorConfig.findByKey(key) != null) {
                                int parsedColor = Color.parseColor(value);
                                editor.putInt(key, parsedColor);
                                if (KEY_WIDGET_BG_COLOR.equals(key)) {
                                    hasWidgetBgInCloud = true;
                                    cloudWidgetBg = parsedColor;
                                }
                            }
                        } catch (Exception e) {
                            Log.e(TAG, "Skipping invalid setting value for " + key + ": " + value);
                        }
                    }
                }

                editor.apply();
'@
        Replace = @'
                boolean hasWidgetBgInCloud = false;
                int cloudWidgetBg = Color.WHITE;
                Map<String, String> cloudUrgencyEntries = new LinkedHashMap<>();

                if (resultTable != null) {
                    for (RowInTable row : resultTable) {
                        String key = row.getValue("setting_key");
                        String value = row.getValue("setting_value");

                        if (key == null || value == null || "null".equalsIgnoreCase(value)) continue;

                        try {
                            if (KEY_CALENDAR_SCALE.equals(key)) {
                                editor.putFloat(KEY_CALENDAR_SCALE, Float.parseFloat(value));
                            } else if (key.startsWith(KEY_NOTE_URGENCY_ITEM_PREFIX)) {
                                if (NoteUrgencyOption.fromSettingValue(value) != null) {
                                    cloudUrgencyEntries.put(key, value);
                                }
                            } else if (key.startsWith(KEY_NOTE_CATEGORY_COLOR_PREFIX)) {
                                editor.putInt(key, Color.parseColor(value));
                            } else if (key.startsWith(KEY_NOTES_UI_PREFIX)) {
                                NotesUiSizeConfig.SizeSpec spec = NotesUiSizeConfig.findByKey(key);
                                float parsedVal = Float.parseFloat(value);
                                if (spec != null) {
                                    parsedVal = NotesUiSizeConfig.clamp(spec, parsedVal);
                                }
                                editor.putFloat(key, parsedVal);
                            } else if (AppColorConfig.findByKey(key) != null) {
                                int parsedColor = Color.parseColor(value);
                                editor.putInt(key, parsedColor);
                                if (KEY_WIDGET_BG_COLOR.equals(key)) {
                                    hasWidgetBgInCloud = true;
                                    cloudWidgetBg = parsedColor;
                                }
                            }
                        } catch (Exception e) {
                            Log.e(TAG, "Skipping invalid setting value for " + key + ": " + value);
                        }
                    }
                }

                boolean urgencyDirty = prefs.getBoolean(KEY_NOTE_URGENCY_DIRTY, false);
                if (!urgencyDirty && !cloudUrgencyEntries.isEmpty()) {
                    for (String existingKey : new ArrayList<>(prefs.getAll().keySet())) {
                        if (existingKey.startsWith(KEY_NOTE_URGENCY_ITEM_PREFIX)) {
                            editor.remove(existingKey);
                        }
                    }
                    for (Map.Entry<String, String> uEntry : cloudUrgencyEntries.entrySet()) {
                        editor.putString(uEntry.getKey(), uEntry.getValue());
                    }
                }

                editor.apply();

                if (urgencyDirty) {
                    saveNoteUrgencyOptionsWithSync(appContext, getNoteUrgencyOptions(appContext), null, null);
                }
'@
    }
)

# 3.7 MyAdapter.java
Patch-ProjectFile "main\java\com\lukaszjag\diet_tracker_android\tools\notes_tool\MyAdapter.java" @(
    @{
        Name = "Track appContext and lastUrgency in MyAdapter"
        IdempotencyMarker = "private Context appContext;"
        Find = @'
    private String lastStatusFilter = "ALL";
    private Set<String> lastSelectedDates = null;
    private boolean isHistoryMode = false;

    private NotesUiHelper.ItemSizeSnapshot uiSizeSnapshot;
    private long uiSizeVersion = 1L;

    public MyAdapter() {
        this(false);
    }

    public MyAdapter(boolean isHistoryMode) {
        this.isHistoryMode = isHistoryMode;
        this.noteList = new ArrayList<>();
        this.originalList = new ArrayList<>();
    }

    public void refreshUiSizes(Context context) {
        if (context == null) return;
        uiSizeVersion++;
'@
        Replace = @'
    private String lastUrgency = "All Urgencies";
    private String lastStatusFilter = "ALL";
    private Set<String> lastSelectedDates = null;
    private boolean isHistoryMode = false;
    private Context appContext;

    private NotesUiHelper.ItemSizeSnapshot uiSizeSnapshot;
    private long uiSizeVersion = 1L;

    public MyAdapter() {
        this((Context) null, false);
    }

    public MyAdapter(boolean isHistoryMode) {
        this((Context) null, isHistoryMode);
    }

    public MyAdapter(Context context) {
        this(context, false);
    }

    public MyAdapter(Context context, boolean isHistoryMode) {
        if (context != null) {
            this.appContext = context.getApplicationContext();
        }
        this.isHistoryMode = isHistoryMode;
        this.noteList = new ArrayList<>();
        this.originalList = new ArrayList<>();
    }

    public void refreshUiSizes(Context context) {
        if (context == null) return;
        this.appContext = context.getApplicationContext();
        uiSizeVersion++;
'@
    },
    @{
        Name = "Pass lastUrgency in setSortCriteria"
        IdempotencyMarker = "lastSubcategory, lastUrgency,"
        Find = @'
        if (criteria == SORT_NONE) {
            filter(lastTitle, lastSubtitle, lastMainCategory, lastSubcategory,
                    lastShowLearningOnly, lastShowGeneralOnly, lastShowTodayOnly, lastShowToBuyOnly,
                    lastShowWeeklyOnly, lastShowMonthlyOnly,
                    lastStatusFilter, lastSelectedDates);
'@
        Replace = @'
        if (criteria == SORT_NONE) {
            filter(lastTitle, lastSubtitle, lastMainCategory, lastSubcategory, lastUrgency,
                    lastShowLearningOnly, lastShowGeneralOnly, lastShowTodayOnly, lastShowToBuyOnly,
                    lastShowWeeklyOnly, lastShowMonthlyOnly,
                    lastStatusFilter, lastSelectedDates);
'@
    },
    @{
        Name = "Resolve custom urgency weights in getUrgencyWeight"
        IdempotencyMarker = "AppSettings.findUrgencyOptionByLabel(appContext"
        Find = @'
    private int getUrgencyWeight(Note note) {
        if (note == null || note.getNoteUrgently() == null) return 0;
        String urgency = note.getNoteUrgently().trim().toLowerCase(Locale.ROOT);
        switch (urgency) {
'@
        Replace = @'
    private int getUrgencyWeight(Note note) {
        if (note == null || note.getNoteUrgently() == null) return 0;
        String raw = note.getNoteUrgently().trim();
        if (appContext != null) {
            NoteUrgencyOption direct = AppSettings.findUrgencyOptionByLabel(appContext, raw);
            if (direct != null) {
                return direct.getPriorityWeight();
            }
            String normalized = Note.normalizeRawUrgency(raw, appContext);
            NoteUrgencyOption opt = AppSettings.findUrgencyOptionByLabel(appContext, normalized);
            if (opt != null) {
                return opt.getPriorityWeight();
            }
        }
        String urgency = raw.toLowerCase(Locale.ROOT);
        switch (urgency) {
'@
    },
    @{
        Name = "Add selectedUrgency filter overloads"
        IdempotencyMarker = "boolean isAllUrgencies ="
        Find = @'
    public void filter(String title, String subtitle, String selectedMainCategory, String selectedSubcategory,
                       boolean showLearningOnly, boolean showGeneralOnly, boolean showTodayOnly, boolean showToBuyOnly,
                       boolean showWeeklyOnly, boolean showMonthlyOnly,
                       String statusFilter, Set<String> selectedDates) {
        this.lastTitle = title;
        this.lastSubtitle = subtitle;
        this.lastMainCategory = selectedMainCategory;
        this.lastSubcategory = selectedSubcategory;
        this.lastShowLearningOnly = showLearningOnly;
        this.lastShowGeneralOnly = showGeneralOnly;
        this.lastShowTodayOnly = showTodayOnly;
        this.lastShowToBuyOnly = showToBuyOnly;
        this.lastShowWeeklyOnly = showWeeklyOnly;
        this.lastShowMonthlyOnly = showMonthlyOnly;
        this.lastStatusFilter = statusFilter;
        this.lastSelectedDates = (selectedDates != null) ? new HashSet<>(selectedDates) : null;

        noteList.clear();
        String qTitle = (title != null) ? title.toLowerCase().trim() : "";
        String qSub = (subtitle != null) ? subtitle.toLowerCase().trim() : "";
        boolean isAllCategories = (selectedMainCategory == null || selectedMainCategory.equals("All Categories"));
        boolean isAllSubcategories = (selectedSubcategory == null || selectedSubcategory.equals("All Subcategories"));

        boolean hasDateFilter = (selectedDates != null && !selectedDates.isEmpty());

        for (Note note : originalList) {
            boolean matchTitle = qTitle.isEmpty() || (note.getNoteTitle() != null && note.getNoteTitle().toLowerCase().contains(qTitle));
            boolean matchSub = qSub.isEmpty() || (note.getNoteSubtitle() != null && note.getNoteSubtitle().toLowerCase().contains(qSub));

            boolean matchCat = true;
            if (!isAllCategories) {
                matchCat = note.getNoteCategory() != null && note.getNoteCategory().equalsIgnoreCase(selectedMainCategory.trim());
                if (matchCat && !isAllSubcategories) {
                    matchCat = note.getNoteSubcategory() != null && note.getNoteSubcategory().equalsIgnoreCase(selectedSubcategory.trim());
                }
            }

            boolean matchLearning = !showLearningOnly || note.isLearning();
            boolean matchGeneral = !showGeneralOnly || note.isGeneralToDo();
            boolean matchToday = !showTodayOnly || note.isTodayTask();
            boolean matchToBuy = !showToBuyOnly || note.isToBuyTask();
            boolean matchWeekly = !showWeeklyOnly || note.isWeeklyTask();
            boolean matchMonthly = !showMonthlyOnly || note.isMonthlyTask();

            boolean matchStatus = true;
            if ("DONE".equalsIgnoreCase(statusFilter)) {
                matchStatus = note.isDone();
            } else if ("DELETED".equalsIgnoreCase(statusFilter)) {
                matchStatus = note.isDeleted();
            }

            boolean matchDate = true;
            if (hasDateFilter) {
                String created = note.getDateCreated();
                if (created != null && created.length() >= 10) {
                    created = created.substring(0, 10);
                }
                matchDate = (created != null && selectedDates.contains(created));
            }

            if (matchTitle && matchSub && matchCat && matchLearning && matchGeneral
                    && matchToday && matchToBuy && matchWeekly && matchMonthly
                    && matchStatus && matchDate) {
                noteList.add(note);
            }
        }
        applySort();
        notifyDataSetChanged();
    }
'@
        Replace = @'
    public void filter(String title, String subtitle, String selectedMainCategory, String selectedSubcategory,
                       boolean showLearningOnly, boolean showGeneralOnly, boolean showTodayOnly, boolean showToBuyOnly,
                       boolean showWeeklyOnly, boolean showMonthlyOnly,
                       String statusFilter, Set<String> selectedDates) {
        filter(title, subtitle, selectedMainCategory, selectedSubcategory, "All Urgencies",
                showLearningOnly, showGeneralOnly, showTodayOnly, showToBuyOnly,
                showWeeklyOnly, showMonthlyOnly, statusFilter, selectedDates);
    }

    public void filter(String title, String subtitle, String selectedMainCategory, String selectedSubcategory,
                       String selectedUrgency,
                       boolean showLearningOnly, boolean showGeneralOnly, boolean showTodayOnly, boolean showToBuyOnly,
                       boolean showWeeklyOnly, boolean showMonthlyOnly,
                       Set<String> selectedDates) {
        filter(title, subtitle, selectedMainCategory, selectedSubcategory, selectedUrgency,
                showLearningOnly, showGeneralOnly, showTodayOnly, showToBuyOnly,
                showWeeklyOnly, showMonthlyOnly, "ALL", selectedDates);
    }

    public void filter(String title, String subtitle, String selectedMainCategory, String selectedSubcategory,
                       String selectedUrgency,
                       boolean showLearningOnly, boolean showGeneralOnly, boolean showTodayOnly, boolean showToBuyOnly,
                       boolean showWeeklyOnly, boolean showMonthlyOnly,
                       String statusFilter) {
        filter(title, subtitle, selectedMainCategory, selectedSubcategory, selectedUrgency,
                showLearningOnly, showGeneralOnly, showTodayOnly, showToBuyOnly,
                showWeeklyOnly, showMonthlyOnly, statusFilter, null);
    }

    public void filter(String title, String subtitle, String selectedMainCategory, String selectedSubcategory,
                       String selectedUrgency,
                       boolean showLearningOnly, boolean showGeneralOnly, boolean showTodayOnly, boolean showToBuyOnly,
                       boolean showWeeklyOnly, boolean showMonthlyOnly,
                       String statusFilter, Set<String> selectedDates) {
        this.lastTitle = title;
        this.lastSubtitle = subtitle;
        this.lastMainCategory = selectedMainCategory;
        this.lastSubcategory = selectedSubcategory;
        this.lastUrgency = (selectedUrgency != null && !selectedUrgency.trim().isEmpty()) ? selectedUrgency : "All Urgencies";
        this.lastShowLearningOnly = showLearningOnly;
        this.lastShowGeneralOnly = showGeneralOnly;
        this.lastShowTodayOnly = showTodayOnly;
        this.lastShowToBuyOnly = showToBuyOnly;
        this.lastShowWeeklyOnly = showWeeklyOnly;
        this.lastShowMonthlyOnly = showMonthlyOnly;
        this.lastStatusFilter = statusFilter;
        this.lastSelectedDates = (selectedDates != null) ? new HashSet<>(selectedDates) : null;

        noteList.clear();
        String qTitle = (title != null) ? title.toLowerCase().trim() : "";
        String qSub = (subtitle != null) ? subtitle.toLowerCase().trim() : "";
        boolean isAllCategories = (selectedMainCategory == null || selectedMainCategory.equals("All Categories"));
        boolean isAllSubcategories = (selectedSubcategory == null || selectedSubcategory.equals("All Subcategories"));
        boolean isAllUrgencies = (selectedUrgency == null || selectedUrgency.trim().isEmpty()
                || "All Urgencies".equalsIgnoreCase(selectedUrgency.trim()));

        boolean hasDateFilter = (selectedDates != null && !selectedDates.isEmpty());

        for (Note note : originalList) {
            boolean matchTitle = qTitle.isEmpty() || (note.getNoteTitle() != null && note.getNoteTitle().toLowerCase().contains(qTitle));
            boolean matchSub = qSub.isEmpty() || (note.getNoteSubtitle() != null && note.getNoteSubtitle().toLowerCase().contains(qSub));

            boolean matchCat = true;
            if (!isAllCategories) {
                matchCat = note.getNoteCategory() != null && note.getNoteCategory().equalsIgnoreCase(selectedMainCategory.trim());
                if (matchCat && !isAllSubcategories) {
                    matchCat = note.getNoteSubcategory() != null && note.getNoteSubcategory().equalsIgnoreCase(selectedSubcategory.trim());
                }
            }

            boolean matchUrgency = true;
            if (!isAllUrgencies) {
                String noteUrg = Note.normalizeRawUrgency(note.getNoteUrgently(), appContext);
                matchUrgency = noteUrg != null && noteUrg.equalsIgnoreCase(selectedUrgency.trim());
            }

            boolean matchLearning = !showLearningOnly || note.isLearning();
            boolean matchGeneral = !showGeneralOnly || note.isGeneralToDo();
            boolean matchToday = !showTodayOnly || note.isTodayTask();
            boolean matchToBuy = !showToBuyOnly || note.isToBuyTask();
            boolean matchWeekly = !showWeeklyOnly || note.isWeeklyTask();
            boolean matchMonthly = !showMonthlyOnly || note.isMonthlyTask();

            boolean matchStatus = true;
            if ("DONE".equalsIgnoreCase(statusFilter)) {
                matchStatus = note.isDone();
            } else if ("DELETED".equalsIgnoreCase(statusFilter)) {
                matchStatus = note.isDeleted();
            }

            boolean matchDate = true;
            if (hasDateFilter) {
                String created = note.getDateCreated();
                if (created != null && created.length() >= 10) {
                    created = created.substring(0, 10);
                }
                matchDate = (created != null && selectedDates.contains(created));
            }

            if (matchTitle && matchSub && matchCat && matchUrgency && matchLearning && matchGeneral
                    && matchToday && matchToBuy && matchWeekly && matchMonthly
                    && matchStatus && matchDate) {
                noteList.add(note);
            }
        }
        applySort();
        notifyDataSetChanged();
    }
'@
    },
    @{
        Name = "Capture appContext in onCreateViewHolder"
        IdempotencyMarker = "if (this.appContext == null)"
        Find = @'
    public MyViewHolder onCreateViewHolder(@NonNull ViewGroup parent, int viewType) {
        View view = LayoutInflater.from(parent.getContext()).inflate(R.layout.item_layout, parent, false);
        return new MyViewHolder(view);
    }
'@
        Replace = @'
    public MyViewHolder onCreateViewHolder(@NonNull ViewGroup parent, int viewType) {
        if (this.appContext == null) {
            this.appContext = parent.getContext().getApplicationContext();
        }
        View view = LayoutInflater.from(parent.getContext()).inflate(R.layout.item_layout, parent, false);
        return new MyViewHolder(view);
    }
'@
    },
    @{
        Name = "Render normalized urgency text and custom urgency color in onBindViewHolder"
        IdempotencyMarker = "NoteUrgencyOption urgOption = AppSettings.findUrgencyOptionByLabel"
        Find = @'
        holder.tvUrgently.setText("Urgently: " + (currentItem.getNoteUrgently() != null ? currentItem.getNoteUrgently() : "-"));
        holder.tvUrgently.setTextColor(urgColor);
'@
        Replace = @'
        String displayUrgency = Note.normalizeRawUrgency(currentItem.getNoteUrgently(), context);
        holder.tvUrgently.setText("Urgently: " + displayUrgency);
        NoteUrgencyOption urgOption = AppSettings.findUrgencyOptionByLabel(context, displayUrgency);
        if (urgOption != null && urgOption.hasCustomColor()) {
            int customUrgColor = urgOption.parseColorOrFallback(urgColor);
            holder.tvUrgently.setTextColor(ThemeHelper.ensureContrastOnNoteBg(customUrgColor, isDarkBg));
        } else {
            holder.tvUrgently.setTextColor(urgColor);
        }
'@
    }
)

# 3.8 dialog_note.xml
Patch-ProjectFile "main\res\layouts\notes\layout\dialog_note.xml" @(
    @{
        Name = "Add Urgency spinner row to dialog_note.xml"
        IdempotencyMarker = "dialogSpinnerUrgency"
        Find = @'
            <!-- Row 1, Column 1 -->
            <Spinner
                android:id="@+id/dialogSpinnerSubcategory"
                android:layout_width="0dp"
                android:layout_height="@dimen/notes_dialog_category_row_height"
                android:layout_rowWeight="1"
                android:layout_columnWeight="1"
                android:layout_gravity="fill" />

        </GridLayout>

        <GridLayout
            android:id="@+id/gridview2"
'@
        Replace = @'
            <!-- Row 1, Column 1 -->
            <Spinner
                android:id="@+id/dialogSpinnerSubcategory"
                android:layout_width="0dp"
                android:layout_height="@dimen/notes_dialog_category_row_height"
                android:layout_rowWeight="1"
                android:layout_columnWeight="1"
                android:layout_gravity="fill" />

        </GridLayout>

        <LinearLayout
            android:id="@+id/dialogUrgencyRow"
            android:layout_width="match_parent"
            android:layout_height="wrap_content"
            android:layout_marginTop="4dp"
            android:layout_marginBottom="4dp"
            android:gravity="center_vertical"
            android:orientation="horizontal">

            <TextView
                android:id="@+id/tvDialogUrgencyLabel"
                android:layout_width="0dp"
                android:layout_height="@dimen/notes_dialog_category_row_height"
                android:layout_weight="1"
                android:gravity="center_vertical"
                android:text="Urgency:"
                android:textColor="#555555"
                android:textSize="@dimen/notes_dialog_category_label_text_size" />

            <Spinner
                android:id="@+id/dialogSpinnerUrgency"
                android:layout_width="0dp"
                android:layout_height="@dimen/notes_dialog_category_row_height"
                android:layout_weight="1" />
        </LinearLayout>

        <GridLayout
            android:id="@+id/gridview2"
'@
    }
)

# 3.9 notes_view_layout.xml
Patch-ProjectFile "main\res\layouts\notes\layout\notes_view_layout.xml" @(
    @{
        Name = "Add Urgency filter row to notes_view_layout.xml"
        IdempotencyMarker = "filterUrgencyValueSpinner"
        Find = @'
        <!-- Sorting Section -->
        <LinearLayout
            android:id="@+id/filterRowSort"
'@
        Replace = @'
        <!-- Urgency Filter Section -->
        <LinearLayout
            android:id="@+id/filterRowUrgency"
            android:layout_width="match_parent"
            android:layout_height="wrap_content"
            android:layout_marginTop="@dimen/notes_filter_row_margin_top"
            android:gravity="center_vertical"
            android:orientation="horizontal">

            <TextView
                android:id="@+id/tvUrgencyFilterLabel"
                android:layout_width="wrap_content"
                android:layout_height="wrap_content"
                android:layout_gravity="center_vertical"
                android:text="Urgency:"
                android:textColor="#555555"
                android:textSize="@dimen/notes_filter_label_text_size"
                android:textStyle="bold" />

            <Spinner
                android:id="@+id/filterUrgencyValueSpinner"
                android:layout_width="match_parent"
                android:layout_height="@dimen/notes_filter_spinner_height"
                android:layout_marginStart="@dimen/notes_filter_spinner_margin_start"
                android:minHeight="@dimen/notes_filter_spinner_height" />
        </LinearLayout>

        <!-- Sorting Section -->
        <LinearLayout
            android:id="@+id/filterRowSort"
'@
    }
)

# 3.10 notes_history_layout.xml
Patch-ProjectFile "main\res\layouts\notes\layout\notes_history_layout.xml" @(
    @{
        Name = "Add Urgency filter row to notes_history_layout.xml"
        IdempotencyMarker = "historyFilterUrgencySpinner"
        Find = @'
        <!-- Sorting Section -->
        <LinearLayout
            android:id="@+id/historyFilterRowSort"
'@
        Replace = @'
        <!-- Urgency Filter Section -->
        <LinearLayout
            android:id="@+id/historyFilterRowUrgency"
            android:layout_width="match_parent"
            android:layout_height="wrap_content"
            android:layout_marginTop="@dimen/notes_filter_row_margin_top"
            android:gravity="center_vertical"
            android:orientation="horizontal">

            <TextView
                android:id="@+id/tvHistoryUrgencyLabel"
                android:layout_width="wrap_content"
                android:layout_height="wrap_content"
                android:layout_gravity="center_vertical"
                android:text="Urgency:"
                android:textColor="#555555"
                android:textSize="@dimen/notes_filter_label_text_size"
                android:textStyle="bold" />

            <Spinner
                android:id="@+id/historyFilterUrgencySpinner"
                android:layout_width="match_parent"
                android:layout_height="@dimen/notes_filter_spinner_height"
                android:layout_marginStart="@dimen/notes_filter_spinner_margin_start"
                android:minHeight="@dimen/notes_filter_spinner_height" />
        </LinearLayout>

        <!-- Sorting Section -->
        <LinearLayout
            android:id="@+id/historyFilterRowSort"
'@
    }
)

# 3.11 NotesUiHelper.java
Patch-ProjectFile "main\java\com\lukaszjag\diet_tracker_android\tools\notes_tool\NotesUiHelper.java" @(
    @{
        Name = "Size filterRowUrgency, tvUrgencyFilterLabel, filterUrgencyValueSpinner"
        IdempotencyMarker = "R.id.filterUrgencyValueSpinner"
        Find = @'
        setViewTopMargin(activity.findViewById(R.id.filterRowHide), rowGapPx);
        setViewTopMargin(activity.findViewById(R.id.filterRowSort), rowGapPx);

        // Labels
        float labelTextSp = AppSettings.getNotesUiSizeByKey(activity, NotesUiSizeConfig.KEY_FILTER_LABEL_TEXT);
        int[] labelIds = {
                R.id.tvFilterByLabel, R.id.tvNotesCount,
                R.id.tvDateFilterLabel, R.id.tvHideSectionLabel, R.id.tvSortByLabel
        };
'@
        Replace = @'
        setViewTopMargin(activity.findViewById(R.id.filterRowHide), rowGapPx);
        setViewTopMargin(activity.findViewById(R.id.filterRowUrgency), rowGapPx);
        setViewTopMargin(activity.findViewById(R.id.filterRowSort), rowGapPx);

        // Labels
        float labelTextSp = AppSettings.getNotesUiSizeByKey(activity, NotesUiSizeConfig.KEY_FILTER_LABEL_TEXT);
        int[] labelIds = {
                R.id.tvFilterByLabel, R.id.tvNotesCount,
                R.id.tvDateFilterLabel, R.id.tvHideSectionLabel, R.id.tvUrgencyFilterLabel, R.id.tvSortByLabel
        };
'@
    },
    @{
        Name = "Refresh filterUrgencyValueSpinner size"
        IdempotencyMarker = "filterUrgencyValueSpinner));"
        Find = @'
        refreshSpinnerSizes(activity, activity.findViewById(R.id.filterUrgentlySpinner));
        refreshSpinnerSizes(activity, activity.findViewById(R.id.sortSpinner));
'@
        Replace = @'
        refreshSpinnerSizes(activity, activity.findViewById(R.id.filterUrgentlySpinner));
        refreshSpinnerSizes(activity, activity.findViewById(R.id.filterUrgencyValueSpinner));
        refreshSpinnerSizes(activity, activity.findViewById(R.id.sortSpinner));
'@
    },
    @{
        Name = "Size historyFilterRowUrgency, tvHistoryUrgencyLabel, historyFilterUrgencySpinner"
        IdempotencyMarker = "R.id.historyFilterUrgencySpinner"
        Find = @'
        setViewTopMargin(activity.findViewById(R.id.historyFilterRowHide), rowGapPx);
        setViewTopMargin(activity.findViewById(R.id.historyFilterRowSort), rowGapPx);

        // Labels
        float labelTextSp = AppSettings.getNotesUiSizeByKey(activity, NotesUiSizeConfig.KEY_FILTER_LABEL_TEXT);
        int[] labelIds = {
                R.id.tvHistoryFilterByLabel, R.id.tvHistoryStatusLabel,
                R.id.tvHistoryHideSectionLabel, R.id.tvHistorySortByLabel
        };
'@
        Replace = @'
        setViewTopMargin(activity.findViewById(R.id.historyFilterRowHide), rowGapPx);
        setViewTopMargin(activity.findViewById(R.id.historyFilterRowUrgency), rowGapPx);
        setViewTopMargin(activity.findViewById(R.id.historyFilterRowSort), rowGapPx);

        // Labels
        float labelTextSp = AppSettings.getNotesUiSizeByKey(activity, NotesUiSizeConfig.KEY_FILTER_LABEL_TEXT);
        int[] labelIds = {
                R.id.tvHistoryFilterByLabel, R.id.tvHistoryStatusLabel,
                R.id.tvHistoryHideSectionLabel, R.id.tvHistoryUrgencyLabel, R.id.tvHistorySortByLabel
        };
'@
    },
    @{
        Name = "Refresh historyFilterUrgencySpinner size"
        IdempotencyMarker = "historyFilterUrgencySpinner));"
        Find = @'
        refreshSpinnerSizes(activity, activity.findViewById(R.id.historyStatusFilterSpinner));
        refreshSpinnerSizes(activity, activity.findViewById(R.id.historySortSpinner));
'@
        Replace = @'
        refreshSpinnerSizes(activity, activity.findViewById(R.id.historyStatusFilterSpinner));
        refreshSpinnerSizes(activity, activity.findViewById(R.id.historyFilterUrgencySpinner));
        refreshSpinnerSizes(activity, activity.findViewById(R.id.historySortSpinner));
'@
    },
    @{
        Name = "Refresh dialogSpinnerUrgency size"
        IdempotencyMarker = "dialogSpinnerUrgency));"
        Find = @'
        refreshSpinnerSizes(context, dialogView.findViewById(R.id.dialogSpinnerCategory));
        refreshSpinnerSizes(context, dialogView.findViewById(R.id.dialogSpinnerSubcategory));
'@
        Replace = @'
        refreshSpinnerSizes(context, dialogView.findViewById(R.id.dialogSpinnerCategory));
        refreshSpinnerSizes(context, dialogView.findViewById(R.id.dialogSpinnerSubcategory));
        refreshSpinnerSizes(context, dialogView.findViewById(R.id.dialogSpinnerUrgency));
'@
    }
)

# 3.12 ThemeHelper.java
Patch-ProjectFile "main\java\com\lukaszjag\diet_tracker_android\tools\theme\ThemeHelper.java" @(
    @{
        Name = "Theme tvUrgencyFilterLabel in Notes"
        IdempotencyMarker = "R.id.tvUrgencyFilterLabel"
        Find = @'
        int[] labelIds = {R.id.tvFilterByLabel, R.id.tvDateFilterLabel, R.id.tvHideSectionLabel, R.id.tvSortByLabel};
'@
        Replace = @'
        int[] labelIds = {R.id.tvFilterByLabel, R.id.tvDateFilterLabel, R.id.tvHideSectionLabel, R.id.tvUrgencyFilterLabel, R.id.tvSortByLabel};
'@
    },
    @{
        Name = "Theme tvHistoryUrgencyLabel in NotesHistory"
        IdempotencyMarker = "R.id.tvHistoryUrgencyLabel"
        Find = @'
                R.id.tvHistoryHideSectionLabel, R.id.tvHistorySortByLabel
'@
        Replace = @'
                R.id.tvHistoryHideSectionLabel, R.id.tvHistoryUrgencyLabel, R.id.tvHistorySortByLabel
'@
    },
    @{
        Name = "Theme tvDialogUrgencyLabel in Note Dialog"
        IdempotencyMarker = "R.id.tvDialogUrgencyLabel"
        Find = @'
        TextView headerTv = dialogView.findViewById(R.id.dialogHeaderTitle);
        if (headerTv != null) headerTv.setTextColor(primaryText);
'@
        Replace = @'
        TextView headerTv = dialogView.findViewById(R.id.dialogHeaderTitle);
        if (headerTv != null) headerTv.setTextColor(primaryText);

        TextView urgencyLabel = dialogView.findViewById(R.id.tvDialogUrgencyLabel);
        if (urgencyLabel != null) urgencyLabel.setTextColor(secondaryText);
'@
    },
    @{
        Name = "Preserve urgency swatch and meta colors in styleTextsInContainer"
        IdempotencyMarker = "R.id.tvUrgencyItemMeta"
        Find = @'
            if (id == R.id.tvSizeSettingDefault || id == R.id.tvColorDefault || id == R.id.tvCategoryHex || id == R.id.tvColorHex) {
                ((TextView) view).setTextColor(secondaryText);
            } else if (id != R.id.cpColorPreview && id != R.id.viewColorSwatch && id != R.id.viewCategoryColorPreview) {
                ((TextView) view).setTextColor(primaryText);
            }
'@
        Replace = @'
            if (id == R.id.tvSizeSettingDefault || id == R.id.tvColorDefault || id == R.id.tvCategoryHex || id == R.id.tvColorHex || id == R.id.tvUrgencyItemMeta || id == R.id.tvUrgencyDialogColorText) {
                ((TextView) view).setTextColor(secondaryText);
            } else if (id != R.id.cpColorPreview && id != R.id.viewColorSwatch && id != R.id.viewCategoryColorPreview && id != R.id.viewUrgencyColorSwatch && id != R.id.viewUrgencyDialogColorPreview) {
                ((TextView) view).setTextColor(primaryText);
            }
'@
    }
)

# 3.13 Notes.java
Patch-ProjectFile "main\java\com\lukaszjag\diet_tracker_android\gui\notes\Notes.java" @(
    @{
        Name = "Add filterUrgencyValueSpinner and urgency state fields"
        IdempotencyMarker = "filterUrgencyValueSpinner"
        Find = @'
    private Spinner filterCategorySpinner;
    private Spinner filterUrgentlySpinner;
    private Spinner sortSpinner;
'@
        Replace = @'
    private Spinner filterCategorySpinner;
    private Spinner filterUrgentlySpinner;
    private Spinner filterUrgencyValueSpinner;
    private Spinner sortSpinner;
    private int lastUrgencySignature = 0;
    private static boolean urgencySchemaChecked = false;
'@
    },
    @{
        Name = "Initialize urgency filter spinner, schema check, and sync refresh in onCreate"
        IdempotencyMarker = "ensureNotesUrgencySchemaOnce();"
        Find = @'
        filterCategorySpinner = findViewById(R.id.filterCategorySpinner);
        filterUrgentlySpinner = findViewById(R.id.filterUrgentlySpinner);
        sortSpinner = findViewById(R.id.sortSpinner);
        filterCbLearning = findViewById(R.id.filterCbLearning);
        filterCbGeneral = findViewById(R.id.filterCbGeneral);
        filterCbToday = findViewById(R.id.filterCbToday);
        filterCbToBuy = findViewById(R.id.filterCbToBuy);
        filterCbWeekly = findViewById(R.id.filterCbWeekly);
        filterCbMonthly = findViewById(R.id.filterCbMonthly);

        btnCalendarFilter = findViewById(R.id.btnCalendarFilter);
        btnClearDateFilter = findViewById(R.id.btnClearDateFilter);
        tvNotesCount = findViewById(R.id.tvNotesCount);

        recyclerView = findViewById(R.id.recyclerView);
        recyclerView.setLayoutManager(new LinearLayoutManager(this));
        adapter = new MyAdapter();
        recyclerView.setAdapter(adapter);

        findViewById(R.id.button).setOnClickListener(v -> showNoteDialog(null));
        adapter.setOnItemClickListener((position, note) -> showNoteDialog(note));

        setupCalendarFilterButton();
        setupVisibilityListeners();
        setupFilterSpinners();
        setupSortSpinner();
        setupFilterListeners();
        ThemeHelper.applyNotesScreenTheme(this);
        NotesUiHelper.applyNotesScreenSizes(this);
        fetchNotesFromAzure();

        AppSettings.syncFromAzure(this, success -> runOnUiThread(() -> {
            if (success) {
                ThemeHelper.applyNotesScreenTheme(Notes.this);
                NotesUiHelper.applyNotesScreenSizes(Notes.this);
                if (adapter != null) adapter.refreshUiSizes(Notes.this);
            }
        }));
'@
        Replace = @'
        filterCategorySpinner = findViewById(R.id.filterCategorySpinner);
        filterUrgentlySpinner = findViewById(R.id.filterUrgentlySpinner);
        filterUrgencyValueSpinner = findViewById(R.id.filterUrgencyValueSpinner);
        sortSpinner = findViewById(R.id.sortSpinner);
        filterCbLearning = findViewById(R.id.filterCbLearning);
        filterCbGeneral = findViewById(R.id.filterCbGeneral);
        filterCbToday = findViewById(R.id.filterCbToday);
        filterCbToBuy = findViewById(R.id.filterCbToBuy);
        filterCbWeekly = findViewById(R.id.filterCbWeekly);
        filterCbMonthly = findViewById(R.id.filterCbMonthly);

        btnCalendarFilter = findViewById(R.id.btnCalendarFilter);
        btnClearDateFilter = findViewById(R.id.btnClearDateFilter);
        tvNotesCount = findViewById(R.id.tvNotesCount);

        recyclerView = findViewById(R.id.recyclerView);
        recyclerView.setLayoutManager(new LinearLayoutManager(this));
        adapter = new MyAdapter(this);
        recyclerView.setAdapter(adapter);

        findViewById(R.id.button).setOnClickListener(v -> showNoteDialog(null));
        adapter.setOnItemClickListener((position, note) -> showNoteDialog(note));

        setupCalendarFilterButton();
        setupVisibilityListeners();
        setupFilterSpinners();
        setupSortSpinner();
        setupFilterListeners();
        lastUrgencySignature = AppSettings.getNoteUrgencySignature(this);
        ThemeHelper.applyNotesScreenTheme(this);
        NotesUiHelper.applyNotesScreenSizes(this);
        ensureNotesUrgencySchemaOnce();
        fetchNotesFromAzure();

        AppSettings.syncFromAzure(this, success -> runOnUiThread(() -> {
            if (success) {
                ThemeHelper.applyNotesScreenTheme(Notes.this);
                NotesUiHelper.applyNotesScreenSizes(Notes.this);
                setupUrgencyFilterSpinner();
                lastUrgencySignature = AppSettings.getNoteUrgencySignature(Notes.this);
                applyFilters();
                if (adapter != null) adapter.refreshUiSizes(Notes.this);
            }
        }));
'@
    },
    @{
        Name = "Refresh urgency filter and re-fetch if urgency settings changed in onResume"
        IdempotencyMarker = "int currentUrgSig = AppSettings.getNoteUrgencySignature(this);"
        Find = @'
    @Override
    protected void onResume() {
        super.onResume();
        ThemeHelper.applyNotesScreenTheme(this);
        NotesUiHelper.applyNotesScreenSizes(this);
        if (adapter != null) {
            adapter.refreshUiSizes(this);
        }
    }
'@
        Replace = @'
    @Override
    protected void onResume() {
        super.onResume();
        ThemeHelper.applyNotesScreenTheme(this);
        NotesUiHelper.applyNotesScreenSizes(this);
        int currentUrgSig = AppSettings.getNoteUrgencySignature(this);
        if (currentUrgSig != lastUrgencySignature) {
            lastUrgencySignature = currentUrgSig;
            setupUrgencyFilterSpinner();
            applyFilters();
            fetchNotesFromAzure();
        }
        if (adapter != null) {
            adapter.refreshUiSizes(this);
        }
    }
'@
    },
    @{
        Name = "Add setupUrgencyFilterSpinner and ensureNotesUrgencySchemaOnce"
        IdempotencyMarker = "private void setupUrgencyFilterSpinner()"
        Find = @'
        updateSubcategoryFilterSpinner("All Categories");
    }
'@
        Replace = @'
        updateSubcategoryFilterSpinner("All Categories");
        setupUrgencyFilterSpinner();
    }

    private void setupUrgencyFilterSpinner() {
        if (filterUrgencyValueSpinner == null) return;
        String previousSelection = filterUrgencyValueSpinner.getSelectedItem() != null
                ? filterUrgencyValueSpinner.getSelectedItem().toString()
                : "All Urgencies";

        List<String> urgencyFilters = new ArrayList<>();
        urgencyFilters.add("All Urgencies");
        urgencyFilters.addAll(AppSettings.getNoteUrgencyLabels(this));

        ArrayAdapter<String> urgAdapter = NotesUiHelper.createCompactSpinnerAdapter(this, urgencyFilters);
        filterUrgencyValueSpinner.setAdapter(urgAdapter);

        int idx = 0;
        for (int i = 0; i < urgencyFilters.size(); i++) {
            if (urgencyFilters.get(i).equalsIgnoreCase(previousSelection)) {
                idx = i;
                break;
            }
        }
        filterUrgencyValueSpinner.setSelection(idx);
    }

    private void ensureNotesUrgencySchemaOnce() {
        if (urgencySchemaChecked) return;
        urgencySchemaChecked = true;
        GetFromSQLDatabase.runAzureQueryAIChat(QueryMaker.ensureNotesUrgencySchemaQuery(), new AzureDataCallback() {
            @Override public void onSuccess(ArrayList<RowInTable> resultTable) {}
            @Override public void onFailure(String errorMessage) {}
        });
    }
'@
    },
    @{
        Name = "Normalize raw urgency value in fetchNotesFromAzure"
        IdempotencyMarker = "Note.normalizeRawUrgency(row.getValue(\"is_urgently\"), Notes.this)"
        Find = @'
                                cat,
                                subcat,
                                row.getValue("is_urgently"),
'@
        Replace = @'
                                cat,
                                subcat,
                                Note.normalizeRawUrgency(row.getValue("is_urgently"), Notes.this),
'@
    },
    @{
        Name = "Bind dialogSpinnerUrgency and save chosen urgency string in showNoteDialog"
        IdempotencyMarker = "dialogSpinnerUrgency"
        Find = @'
        final Spinner spinnerCategory = dialogView.findViewById(R.id.dialogSpinnerCategory);
        final Spinner spinnerSubcategory = dialogView.findViewById(R.id.dialogSpinnerSubcategory);
        final CheckBox cbLearn = dialogView.findViewById(R.id.dialogCbLearning);
'@
        Replace = @'
        final Spinner spinnerCategory = dialogView.findViewById(R.id.dialogSpinnerCategory);
        final Spinner spinnerSubcategory = dialogView.findViewById(R.id.dialogSpinnerSubcategory);
        final Spinner spinnerUrgency = dialogView.findViewById(R.id.dialogSpinnerUrgency);
        final CheckBox cbLearn = dialogView.findViewById(R.id.dialogCbLearning);
'@
    },
    @{
        Name = "Populate and pre-select dialogSpinnerUrgency"
        IdempotencyMarker = "List<String> urgencyLabels = new ArrayList<>(AppSettings.getNoteUrgencyLabels(this));"
        Find = @'
        boolean isEditMode = (note != null);

        List<String> mainCategories = NoteCategoryData.getMainCategories();
'@
        Replace = @'
        boolean isEditMode = (note != null);

        List<String> urgencyLabels = new ArrayList<>(AppSettings.getNoteUrgencyLabels(this));
        String targetUrgency = isEditMode
                ? Note.normalizeRawUrgency(note.getNoteUrgently(), this)
                : AppSettings.getDefaultUrgencyLabel(this);

        int selectedUrgencyIdx = -1;
        for (int i = 0; i < urgencyLabels.size(); i++) {
            if (urgencyLabels.get(i).equalsIgnoreCase(targetUrgency)) {
                selectedUrgencyIdx = i;
                break;
            }
        }
        if (selectedUrgencyIdx == -1 && targetUrgency != null && !targetUrgency.trim().isEmpty()) {
            urgencyLabels.add(targetUrgency);
            selectedUrgencyIdx = urgencyLabels.size() - 1;
        }
        if (selectedUrgencyIdx < 0) selectedUrgencyIdx = 0;

        ArrayAdapter<String> urgencyAdapter = NotesUiHelper.createCompactSpinnerAdapter(this, urgencyLabels);
        spinnerUrgency.setAdapter(urgencyAdapter);
        spinnerUrgency.setSelection(selectedUrgencyIdx);

        List<String> mainCategories = NoteCategoryData.getMainCategories();
'@
    },
    @{
        Name = "Save selected urgency string to Azure SQL with schema auto-retry"
        IdempotencyMarker = "saveNoteWithUrgencyRetry("
        Find = @'
            String q;
            if (isEditMode) {
                q = QueryMaker.updateNoteQuery(
                        note.getId(),
                        title.getText().toString(),
                        subtitle.getText().toString(),
                        desc.getText().toString(),
                        selectedMain,
                        selectedSub,
                        false,
                        cbLearn.isChecked(),
                        cbGen.isChecked(),
                        cbToday.isChecked(),
                        cbBuy.isChecked(),
                        cbWeekly.isChecked(),
                        cbMonthly.isChecked(),
                        null
                );
            } else {
                String currentDate = getCurrentUtcTimestampForSql();
                q = QueryMaker.insertNoteQuery(
                        title.getText().toString(),
                        subtitle.getText().toString(),
                        desc.getText().toString(),
                        selectedMain,
                        selectedSub,
                        false,
                        cbLearn.isChecked(),
                        cbGen.isChecked(),
                        cbToday.isChecked(),
                        cbBuy.isChecked(),
                        cbWeekly.isChecked(),
                        cbMonthly.isChecked(),
                        currentDate,
                        null
                );
            }

            GetFromSQLDatabase.runAzureQueryAIChat(q, new AzureDataCallback() {
                @Override public void onSuccess(ArrayList<RowInTable> res) {
                    runOnUiThread(() -> {
                        Toast.makeText(Notes.this, isEditMode ? "Updated!" : "Saved!", Toast.LENGTH_SHORT).show();
                        fetchNotesFromAzure();
                    });
                }
                @Override public void onFailure(String err) {
                    runOnUiThread(() -> Toast.makeText(Notes.this, "Error: " + err, Toast.LENGTH_SHORT).show());
                }
            });
'@
        Replace = @'
            String selectedUrgency = spinnerUrgency.getSelectedItem() != null
                    ? spinnerUrgency.getSelectedItem().toString()
                    : AppSettings.getDefaultUrgencyLabel(this);

            saveNoteWithUrgencyRetry(
                    isEditMode,
                    note,
                    title.getText().toString(),
                    subtitle.getText().toString(),
                    desc.getText().toString(),
                    selectedMain,
                    selectedSub,
                    selectedUrgency,
                    cbLearn.isChecked(),
                    cbGen.isChecked(),
                    cbToday.isChecked(),
                    cbBuy.isChecked(),
                    cbWeekly.isChecked(),
                    cbMonthly.isChecked(),
                    true
            );
'@
    },
    @{
        Name = "Listen to filterUrgencyValueSpinner and add saveNoteWithUrgencyRetry helper"
        IdempotencyMarker = "private void saveNoteWithUrgencyRetry("
        Find = @'
        filterUrgentlySpinner.setOnItemSelectedListener(new AdapterView.OnItemSelectedListener() {
            @Override
            public void onItemSelected(AdapterView<?> parent, View view, int position, long id) {
                applyFilters();
            }

            @Override
            public void onNothingSelected(AdapterView<?> parent) {}
        });
'@
        Replace = @'
        filterUrgentlySpinner.setOnItemSelectedListener(new AdapterView.OnItemSelectedListener() {
            @Override
            public void onItemSelected(AdapterView<?> parent, View view, int position, long id) {
                applyFilters();
            }

            @Override
            public void onNothingSelected(AdapterView<?> parent) {}
        });

        if (filterUrgencyValueSpinner != null) {
            filterUrgencyValueSpinner.setOnItemSelectedListener(new AdapterView.OnItemSelectedListener() {
                @Override
                public void onItemSelected(AdapterView<?> parent, View view, int position, long id) {
                    applyFilters();
                }

                @Override
                public void onNothingSelected(AdapterView<?> parent) {}
            });
        }
'@
    },
    @{
        Name = "Pass selectedUrgency in applyFilters and define saveNoteWithUrgencyRetry"
        IdempotencyMarker = "String selectedUrgency = (filterUrgencyValueSpinner != null"
        Find = @'
        String selectedSubcat = filterUrgentlySpinner.getSelectedItem() != null ?
                filterUrgentlySpinner.getSelectedItem().toString() : "All Subcategories";

        // Filter through adapter
        adapter.filter(
                title,
                subtitle,
                selectedCat,
                selectedSubcat,
                filterCbLearning.isChecked(),
                filterCbGeneral.isChecked(),
                filterCbToday.isChecked(),
                filterCbToBuy.isChecked(),
                filterCbWeekly.isChecked(),
                filterCbMonthly.isChecked(),
                selectedDates
        );
'@
        Replace = @'
        String selectedSubcat = filterUrgentlySpinner.getSelectedItem() != null ?
                filterUrgentlySpinner.getSelectedItem().toString() : "All Subcategories";

        String selectedUrgency = (filterUrgencyValueSpinner != null && filterUrgencyValueSpinner.getSelectedItem() != null)
                ? filterUrgencyValueSpinner.getSelectedItem().toString()
                : "All Urgencies";

        // Filter through adapter
        adapter.filter(
                title,
                subtitle,
                selectedCat,
                selectedSubcat,
                selectedUrgency,
                filterCbLearning.isChecked(),
                filterCbGeneral.isChecked(),
                filterCbToday.isChecked(),
                filterCbToBuy.isChecked(),
                filterCbWeekly.isChecked(),
                filterCbMonthly.isChecked(),
                selectedDates
        );
'@
    },
    @{
        Name = "Append saveNoteWithUrgencyRetry implementation"
        IdempotencyMarker = "private void saveNoteWithUrgencyRetry("
        Find = @'
    private static String getCurrentUtcTimestampForSql() {
'@
        Replace = @'
    private void saveNoteWithUrgencyRetry(
            boolean isEditMode,
            Note existingNote,
            String noteTitle,
            String noteSubtitle,
            String noteDescription,
            String selectedMain,
            String selectedSub,
            String selectedUrgency,
            boolean isLearning,
            boolean isGeneral,
            boolean isToday,
            boolean isToBuy,
            boolean isWeekly,
            boolean isMonthly,
            boolean allowSchemaRetry) {

        String q;
        if (isEditMode) {
            q = QueryMaker.updateNoteQuery(
                    existingNote.getId(),
                    noteTitle,
                    noteSubtitle,
                    noteDescription,
                    selectedMain,
                    selectedSub,
                    selectedUrgency,
                    isLearning,
                    isGeneral,
                    isToday,
                    isToBuy,
                    isWeekly,
                    isMonthly,
                    null
            );
        } else {
            String currentDate = getCurrentUtcTimestampForSql();
            q = QueryMaker.insertNoteQuery(
                    noteTitle,
                    noteSubtitle,
                    noteDescription,
                    selectedMain,
                    selectedSub,
                    selectedUrgency,
                    isLearning,
                    isGeneral,
                    isToday,
                    isToBuy,
                    isWeekly,
                    isMonthly,
                    currentDate,
                    null
            );
        }

        GetFromSQLDatabase.runAzureQueryAIChat(q, new AzureDataCallback() {
            @Override
            public void onSuccess(ArrayList<RowInTable> res) {
                runOnUiThread(() -> {
                    Toast.makeText(Notes.this, isEditMode ? "Updated!" : "Saved!", Toast.LENGTH_SHORT).show();
                    fetchNotesFromAzure();
                });
            }

            @Override
            public void onFailure(String err) {
                String lower = err != null ? err.toLowerCase(Locale.ROOT) : "";
                if (allowSchemaRetry && (lower.contains("bit") || lower.contains("conversion failed"))) {
                    GetFromSQLDatabase.runAzureQueryAIChat(QueryMaker.ensureNotesUrgencySchemaQuery(), new AzureDataCallback() {
                        @Override
                        public void onSuccess(ArrayList<RowInTable> r) {
                            saveNoteWithUrgencyRetry(isEditMode, existingNote, noteTitle, noteSubtitle, noteDescription,
                                    selectedMain, selectedSub, selectedUrgency,
                                    isLearning, isGeneral, isToday, isToBuy, isWeekly, isMonthly, false);
                        }

                        @Override
                        public void onFailure(String schemaErr) {
                            runOnUiThread(() -> Toast.makeText(Notes.this,
                                    "DB column [is_urgently] needs update_notes_urgency_azure.sql: " + err,
                                    Toast.LENGTH_LONG).show());
                        }
                    });
                } else {
                    runOnUiThread(() -> Toast.makeText(Notes.this, "Error: " + err, Toast.LENGTH_SHORT).show());
                }
            }
        });
    }

    private static String getCurrentUtcTimestampForSql() {
'@
    }
)

# 3.14 NotesHistory.java
Patch-ProjectFile "main\java\com\lukaszjag\diet_tracker_android\gui\notes\NotesHistory.java" @(
    @{
        Name = "Add historyFilterUrgencySpinner and lastUrgencySignature fields"
        IdempotencyMarker = "filterUrgencySpinner"
        Find = @'
    private Spinner filterStatusSpinner;
    private Spinner sortSpinner;
'@
        Replace = @'
    private Spinner filterStatusSpinner;
    private Spinner filterUrgencySpinner;
    private Spinner sortSpinner;
    private int lastUrgencySignature = 0;
'@
    },
    @{
        Name = "Initialize historyFilterUrgencySpinner and pass context to MyAdapter"
        IdempotencyMarker = "R.id.historyFilterUrgencySpinner"
        Find = @'
        filterStatusSpinner = findViewById(R.id.historyStatusFilterSpinner);
        sortSpinner = findViewById(R.id.historySortSpinner);
        filterCbLearning = findViewById(R.id.historyFilterCbLearning);
        filterCbGeneral = findViewById(R.id.historyFilterCbGeneral);
        filterCbToday = findViewById(R.id.historyFilterCbToday);
        filterCbToBuy = findViewById(R.id.historyFilterCbToBuy);
        filterCbWeekly = findViewById(R.id.historyFilterCbWeekly);
        filterCbMonthly = findViewById(R.id.historyFilterCbMonthly);

        recyclerView = findViewById(R.id.recyclerViewHistory);
        recyclerView.setLayoutManager(new LinearLayoutManager(this));
        adapter = new MyAdapter(true);
        recyclerView.setAdapter(adapter);

        adapter.setOnItemClickListener((position, note) -> showHistoryActionDialog(note));

        setupVisibilityListeners();
        setupFilterSpinners();
        setupSortSpinner();
        setupFilterListeners();
        ThemeHelper.applyNotesHistoryTheme(this);
        NotesUiHelper.applyNotesHistoryScreenSizes(this);
        fetchHistoryFromAzure();

        AppSettings.syncFromAzure(this, success -> runOnUiThread(() -> {
            if (success) {
                ThemeHelper.applyNotesHistoryTheme(NotesHistory.this);
                NotesUiHelper.applyNotesHistoryScreenSizes(NotesHistory.this);
                if (adapter != null) adapter.refreshUiSizes(NotesHistory.this);
            }
        }));
'@
        Replace = @'
        filterStatusSpinner = findViewById(R.id.historyStatusFilterSpinner);
        filterUrgencySpinner = findViewById(R.id.historyFilterUrgencySpinner);
        sortSpinner = findViewById(R.id.historySortSpinner);
        filterCbLearning = findViewById(R.id.historyFilterCbLearning);
        filterCbGeneral = findViewById(R.id.historyFilterCbGeneral);
        filterCbToday = findViewById(R.id.historyFilterCbToday);
        filterCbToBuy = findViewById(R.id.historyFilterCbToBuy);
        filterCbWeekly = findViewById(R.id.historyFilterCbWeekly);
        filterCbMonthly = findViewById(R.id.historyFilterCbMonthly);

        recyclerView = findViewById(R.id.recyclerViewHistory);
        recyclerView.setLayoutManager(new LinearLayoutManager(this));
        adapter = new MyAdapter(this, true);
        recyclerView.setAdapter(adapter);

        adapter.setOnItemClickListener((position, note) -> showHistoryActionDialog(note));

        setupVisibilityListeners();
        setupFilterSpinners();
        setupSortSpinner();
        setupFilterListeners();
        lastUrgencySignature = AppSettings.getNoteUrgencySignature(this);
        ThemeHelper.applyNotesHistoryTheme(this);
        NotesUiHelper.applyNotesHistoryScreenSizes(this);
        fetchHistoryFromAzure();

        AppSettings.syncFromAzure(this, success -> runOnUiThread(() -> {
            if (success) {
                ThemeHelper.applyNotesHistoryTheme(NotesHistory.this);
                NotesUiHelper.applyNotesHistoryScreenSizes(NotesHistory.this);
                setupUrgencyFilterSpinner();
                lastUrgencySignature = AppSettings.getNoteUrgencySignature(NotesHistory.this);
                applyFilters();
                if (adapter != null) adapter.refreshUiSizes(NotesHistory.this);
            }
        }));
'@
    },
    @{
        Name = "Refresh urgency filter in NotesHistory onResume"
        IdempotencyMarker = "int currentUrgSig = AppSettings.getNoteUrgencySignature(this);"
        Find = @'
    @Override
    protected void onResume() {
        super.onResume();
        ThemeHelper.applyNotesHistoryTheme(this);
        NotesUiHelper.applyNotesHistoryScreenSizes(this);
        if (adapter != null) {
            adapter.refreshUiSizes(this);
        }
    }
'@
        Replace = @'
    @Override
    protected void onResume() {
        super.onResume();
        ThemeHelper.applyNotesHistoryTheme(this);
        NotesUiHelper.applyNotesHistoryScreenSizes(this);
        int currentUrgSig = AppSettings.getNoteUrgencySignature(this);
        if (currentUrgSig != lastUrgencySignature) {
            lastUrgencySignature = currentUrgSig;
            setupUrgencyFilterSpinner();
            applyFilters();
            fetchHistoryFromAzure();
        }
        if (adapter != null) {
            adapter.refreshUiSizes(this);
        }
    }
'@
    },
    @{
        Name = "Populate historyFilterUrgencySpinner"
        IdempotencyMarker = "private void setupUrgencyFilterSpinner()"
        Find = @'
        List<String> statusList = Arrays.asList("All History", "Done Tasks", "Deleted Tasks");
        ArrayAdapter<String> statusAdapter = NotesUiHelper.createCompactSpinnerAdapter(this, statusList);
        filterStatusSpinner.setAdapter(statusAdapter);
    }
'@
        Replace = @'
        List<String> statusList = Arrays.asList("All History", "Done Tasks", "Deleted Tasks");
        ArrayAdapter<String> statusAdapter = NotesUiHelper.createCompactSpinnerAdapter(this, statusList);
        filterStatusSpinner.setAdapter(statusAdapter);

        setupUrgencyFilterSpinner();
    }

    private void setupUrgencyFilterSpinner() {
        if (filterUrgencySpinner == null) return;
        String previousSelection = filterUrgencySpinner.getSelectedItem() != null
                ? filterUrgencySpinner.getSelectedItem().toString()
                : "All Urgencies";

        List<String> urgencyFilters = new ArrayList<>();
        urgencyFilters.add("All Urgencies");
        urgencyFilters.addAll(AppSettings.getNoteUrgencyLabels(this));

        ArrayAdapter<String> urgAdapter = NotesUiHelper.createCompactSpinnerAdapter(this, urgencyFilters);
        filterUrgencySpinner.setAdapter(urgAdapter);

        int idx = 0;
        for (int i = 0; i < urgencyFilters.size(); i++) {
            if (urgencyFilters.get(i).equalsIgnoreCase(previousSelection)) {
                idx = i;
                break;
            }
        }
        filterUrgencySpinner.setSelection(idx);
    }
'@
    },
    @{
        Name = "Normalize raw urgency in fetchHistoryFromAzure"
        IdempotencyMarker = "Note.normalizeRawUrgency(row.getValue(\"is_urgently\"), NotesHistory.this)"
        Find = @'
                                cat,
                                subcat,
                                row.getValue("is_urgently"),
'@
        Replace = @'
                                cat,
                                subcat,
                                Note.normalizeRawUrgency(row.getValue("is_urgently"), NotesHistory.this),
'@
    },
    @{
        Name = "Display urgency in showHistoryActionDialog"
        IdempotencyMarker = "Urgency: "
        Find = @'
                        "\nCategory: " + note.getNoteCategory() + " / " + note.getNoteSubcategory())
'@
        Replace = @'
                        "\nCategory: " + note.getNoteCategory() + " / " + note.getNoteSubcategory() +
                        "\nUrgency: " + Note.normalizeRawUrgency(note.getNoteUrgently(), this))
'@
    },
    @{
        Name = "Listen to historyFilterUrgencySpinner and pass selectedUrgency in applyFilters"
        IdempotencyMarker = "String selectedUrgency = (filterUrgencySpinner != null"
        Find = @'
        filterStatusSpinner.setOnItemSelectedListener(new AdapterView.OnItemSelectedListener() {
            @Override
            public void onItemSelected(AdapterView<?> parent, View view, int position, long id) {
                applyFilters();
            }

            @Override
            public void onNothingSelected(AdapterView<?> parent) {}
        });
'@
        Replace = @'
        filterStatusSpinner.setOnItemSelectedListener(new AdapterView.OnItemSelectedListener() {
            @Override
            public void onItemSelected(AdapterView<?> parent, View view, int position, long id) {
                applyFilters();
            }

            @Override
            public void onNothingSelected(AdapterView<?> parent) {}
        });

        if (filterUrgencySpinner != null) {
            filterUrgencySpinner.setOnItemSelectedListener(new AdapterView.OnItemSelectedListener() {
                @Override
                public void onItemSelected(AdapterView<?> parent, View view, int position, long id) {
                    applyFilters();
                }

                @Override
                public void onNothingSelected(AdapterView<?> parent) {}
            });
        }
'@
    },
    @{
        Name = "Filter history notes by selectedUrgency in applyFilters"
        IdempotencyMarker = "selectedUrgency,\n                filterCbLearning.isChecked(),"
        Find = @'
        adapter.filter(
                title,
                subtitle,
                selectedCat,
                selectedSubcat,
                filterCbLearning.isChecked(),
                filterCbGeneral.isChecked(),
                filterCbToday.isChecked(),
                filterCbToBuy.isChecked(),
                filterCbWeekly.isChecked(),
                filterCbMonthly.isChecked(),
                selectedStatus
        );
'@
        Replace = @'
        String selectedUrgency = (filterUrgencySpinner != null && filterUrgencySpinner.getSelectedItem() != null)
                ? filterUrgencySpinner.getSelectedItem().toString()
                : "All Urgencies";

        adapter.filter(
                title,
                subtitle,
                selectedCat,
                selectedSubcat,
                selectedUrgency,
                filterCbLearning.isChecked(),
                filterCbGeneral.isChecked(),
                filterCbToday.isChecked(),
                filterCbToBuy.isChecked(),
                filterCbWeekly.isChecked(),
                filterCbMonthly.isChecked(),
                selectedStatus
        );
'@
    }
)

Write-Host ""
Write-Host "All code files created and patched successfully!" -ForegroundColor Green
Write-Host "Backup created at: $BackupRoot" -ForegroundColor Gray
Write-Host "SQL migration script saved at: $SqlFilePath" -ForegroundColor Gray

# ==============================================================================
# 4. OPTIONAL DIRECT EXECUTION AGAINST AZURE SQL REST ENDPOINT
# ==============================================================================
$shouldExecuteAzure = $ApplyToAzure.IsPresent
if (-not $shouldExecuteAzure -and -not $SkipPrompt.IsPresent) {
    Write-Host ""
    $answer = Read-Host "Do you want to apply 'update_notes_urgency_azure.sql' to your Azure SQL Database right now? (y/N)"
    if ($answer -match "^[yY]") {
        $shouldExecuteAzure = $true
    }
}

if ($shouldExecuteAzure) {
    $ApiUrl = "https://diettrackerandroidversionapi-grcbhva9e5gqhzhz.polandcentral-01.azurewebsites.net/api/AndroidAzure"
    Write-Host "Executing Azure SQL migration via $ApiUrl ..." -ForegroundColor Cyan
    try {
        $bodyJson = @{ sql_query = $SqlMigrationContent } | ConvertTo-Json -Compress
        $bodyBytes = [System.Text.Encoding]::UTF8.GetBytes($bodyJson)
        $response = Invoke-RestMethod -Uri $ApiUrl -Method Post -ContentType "application/json; charset=utf-8" -Body $bodyBytes -TimeoutSec 45
        Write-Host "Azure SQL migration completed successfully!" -ForegroundColor Green
        if ($response) {
            Write-Host ("Response: " + ($response | ConvertTo-Json -Compress)) -ForegroundColor Gray
        }
    } catch {
        Write-Host "Azure API execution failed: $($_.Exception.Message)" -ForegroundColor Red
        Write-Host "You can run '$SqlFilePath' manually in Azure Portal Query Editor / SSMS / Azure Data Studio." -ForegroundColor Yellow
    }
} else {
    Write-Host "Remember to execute '$SqlFilePath' in your Azure SQL Database (or re-run with -ApplyToAzure)." -ForegroundColor Yellow
}