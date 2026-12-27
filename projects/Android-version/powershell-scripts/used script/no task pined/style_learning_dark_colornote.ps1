# ==============================================================================
# style_learning_dark_colornote.ps1
# Run from:
#   F:\Linux-Windows-Files\1-learning\1-Java-Ecosystem\1-Projects\Diet_Tracker\Diet-Tracker\projects\Android-version\powershell-scripts\current
# Target app root:
#   F:\Linux-Windows-Files\1-learning\1-Java-Ecosystem\1-Projects\Diet_Tracker\Diet-Tracker\projects\Android-version\app
# ==============================================================================

$ErrorActionPreference = "Stop"

function Join-MultiPath {
    param(
        [Parameter(Mandatory = $true)][string]$Base,
        [Parameter(Mandatory = $true)][string[]]$Parts
    )
    $result = $Base
    foreach ($part in $Parts) {
        $result = Join-Path $result $part
    }
    return $result
}

$Utf8NoBom = New-Object System.Text.UTF8Encoding($false)

function Decode-UnicodePlaceholders {
    param([string]$Text)
    return [System.Text.RegularExpressions.Regex]::Replace(
        $Text,
        '\{\{u([0-9A-Fa-f]{4})\}\}',
        { param($m) [string][char][Convert]::ToInt32($m.Groups[1].Value, 16) }
    )
}

function Write-Utf8File {
    param(
        [Parameter(Mandatory = $true)][string]$FilePath,
        [Parameter(Mandatory = $true)][string]$Content
    )
    $parentDir = Split-Path -Parent $FilePath
    if (-not (Test-Path $parentDir)) {
        New-Item -ItemType Directory -Path $parentDir -Force | Out-Null
    }
    $decoded = Decode-UnicodePlaceholders -Text $Content
    [System.IO.File]::WriteAllText($FilePath, $decoded, $Utf8NoBom)
    Write-Host "[WRITE] $FilePath" -ForegroundColor Green
}

function Backup-IfExists {
    param(
        [Parameter(Mandatory = $true)][string]$SourceFile,
        [Parameter(Mandatory = $true)][string]$AppRoot,
        [Parameter(Mandatory = $true)][string]$BackupRoot
    )
    if (Test-Path $SourceFile) {
        $rel = $SourceFile.Substring($AppRoot.Length).TrimStart('\', '/')
        $dest = Join-Path $BackupRoot $rel
        $destDir = Split-Path -Parent $dest
        if (-not (Test-Path $destDir)) {
            New-Item -ItemType Directory -Path $destDir -Force | Out-Null
        }
        Copy-Item -Path $SourceFile -Destination $dest -Force
    }
}

# 1. Resolve Paths
$ScriptDir = if ($PSScriptRoot) { $PSScriptRoot } else { (Get-Location).Path }
$ResolvedCandidate = Resolve-Path (Join-MultiPath $ScriptDir @("..", "..", "app")) -ErrorAction SilentlyContinue
$FallbackAppRoot = "F:\Linux-Windows-Files\1-learning\1-Java-Ecosystem\1-Projects\Diet_Tracker\Diet-Tracker\projects\Android-version\app"

if ($ResolvedCandidate -and (Test-Path (Join-MultiPath $ResolvedCandidate.Path @("src", "main", "AndroidManifest.xml")))) {
    $AppRoot = $ResolvedCandidate.Path
} elseif (Test-Path (Join-MultiPath $FallbackAppRoot @("src", "main", "AndroidManifest.xml"))) {
    $AppRoot = $FallbackAppRoot
} else {
    throw "Could not locate Android app root directory."
}

$LearningModelPath = Join-MultiPath $AppRoot @("src", "main", "java", "com", "lukaszjag", "diet_tracker_android", "tools", "daily_stats_tools", "learning", "LearningExcelTable.java")
if (-not (Test-Path $LearningModelPath)) {
    throw "Learning Excel files were not found ($LearningModelPath). Please run update_learning_excel.ps1 first."
}

Write-Host "Using App Root: $AppRoot" -ForegroundColor Cyan

$ToolsPkgDir = Join-MultiPath $AppRoot @("src", "main", "java", "com", "lukaszjag", "diet_tracker_android", "tools", "daily_stats_tools")
$GuiPkgDir   = Join-MultiPath $AppRoot @("src", "main", "java", "com", "lukaszjag", "diet_tracker_android", "gui", "daily_stats")
$LayoutDir   = Join-MultiPath $AppRoot @("src", "main", "res", "layout")

$StoragePath = Join-Path $ToolsPkgDir "DailyStatsStorage.java"
$AdapterPath = Join-Path $GuiPkgDir "LearningExcelAdapter.java"
$ActPath     = Join-Path $GuiPkgDir "DailyStatsActivity.java"
$DarkRowXml  = Join-Path $LayoutDir "item_learning_dark_subcategory.xml"

# 2. Backup modified files
$Timestamp = Get-Date -Format "yyyyMMdd_HHmmss"
$BackupDir = Join-MultiPath $ScriptDir @("backups", "learning_dark_style_$Timestamp")
New-Item -ItemType Directory -Path $BackupDir -Force | Out-Null

foreach ($f in @($StoragePath, $AdapterPath, $ActPath, $DarkRowXml)) {
    Backup-IfExists -SourceFile $f -AppRoot $AppRoot -BackupRoot $BackupDir
}
Write-Host "[BACKUP] Created backup at $BackupDir" -ForegroundColor Yellow

# ==============================================================================
# 3. Create item_learning_dark_subcategory.xml
# ==============================================================================

Write-Utf8File -FilePath $DarkRowXml -Content @'
<?xml version="1.0" encoding="utf-8"?>
<LinearLayout xmlns:android="http://schemas.android.com/apk/res/android"
    android:id="@+id/learningDarkSubRoot"
    android:layout_width="match_parent"
    android:layout_height="wrap_content"
    android:background="#000000"
    android:orientation="vertical">

    <!-- Topic Header Line (e.g. "1. Java:" + menu/check) -->
    <LinearLayout
        android:layout_width="match_parent"
        android:layout_height="wrap_content"
        android:gravity="center_vertical"
        android:orientation="horizontal"
        android:paddingStart="10dp"
        android:paddingTop="6dp"
        android:paddingEnd="6dp"
        android:paddingBottom="2dp">

        <TextView
            android:id="@+id/tvLearningDarkSubTitle"
            android:layout_width="0dp"
            android:layout_height="wrap_content"
            android:layout_weight="1"
            android:text="1. Java:"
            android:textColor="#E8E8E8"
            android:textSize="13sp" />

        <TextView
            android:id="@+id/tvLearningDarkSubCheck"
            android:layout_width="28dp"
            android:layout_height="28dp"
            android:gravity="center"
            android:text="&#x2713;"
            android:textColor="#6E6E6E"
            android:textSize="16sp"
            android:textStyle="bold"
            android:visibility="gone" />

        <ImageButton
            android:id="@+id/btnLearningDarkSubMenu"
            android:layout_width="28dp"
            android:layout_height="28dp"
            android:background="?attr/selectableItemBackgroundBorderless"
            android:contentDescription="Topic menu"
            android:src="@android:drawable/ic_menu_more" />
    </LinearLayout>

    <!-- Activities and -> time/page lines -->
    <LinearLayout
        android:id="@+id/llLearningDarkActivities"
        android:layout_width="match_parent"
        android:layout_height="wrap_content"
        android:orientation="vertical"
        android:paddingStart="10dp"
        android:paddingEnd="10dp"
        android:paddingBottom="6dp" />

    <!-- Optional Ogólnie summary when logged > 0 -->
    <TextView
        android:id="@+id/tvLearningDarkSubSummary"
        android:layout_width="match_parent"
        android:layout_height="wrap_content"
        android:lineSpacingExtra="2dp"
        android:paddingStart="10dp"
        android:paddingEnd="10dp"
        android:paddingBottom="6dp"
        android:textColor="#4DB6AC"
        android:textSize="12sp"
        android:visibility="gone" />

    <View
        android:id="@+id/viewLearningDarkSubDivider"
        android:layout_width="match_parent"
        android:layout_height="1dp"
        android:background="#262626" />

</LinearLayout>
'@

# ==============================================================================
# 4. Update DailyStatsStorage.java (3-mode style support, default Dark ColorNote)
# ==============================================================================

Write-Utf8File -FilePath $StoragePath -Content @'
package com.lukaszjag.diet_tracker_android.tools.daily_stats_tools;

import android.content.Context;
import android.content.SharedPreferences;
import android.util.Log;

import org.json.JSONArray;
import org.json.JSONObject;

import java.io.ByteArrayOutputStream;
import java.io.File;
import java.io.FileInputStream;
import java.io.FileOutputStream;
import java.nio.charset.StandardCharsets;
import java.util.ArrayList;
import java.util.List;

public class DailyStatsStorage {

    private static final String TAG = "DailyStatsStorage";
    private static final String ROOT_DIR = "daily_stats";
    private static final String TEMPLATES_DIR = "templates";
    private static final String PREFS_NAME = "DailyStatsPrefs";
    private static final String KEY_ORIGINAL_DARK_STYLE = "use_original_dark_style";
    private static final String KEY_UI_STYLE_MODE = "ui_style_mode";

    public static final int STYLE_DARK_COLORNOTE = 0;
    public static final int STYLE_EXCEL_COLORS = 1;
    public static final int STYLE_APP_THEME = 2;

    public static int getUiStyleMode(Context context) {
        SharedPreferences prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE);
        if (prefs.contains(KEY_UI_STYLE_MODE)) {
            return prefs.getInt(KEY_UI_STYLE_MODE, STYLE_DARK_COLORNOTE);
        }
        boolean oldDark = prefs.getBoolean(KEY_ORIGINAL_DARK_STYLE, true);
        return oldDark ? STYLE_DARK_COLORNOTE : STYLE_APP_THEME;
    }

    public static void setUiStyleMode(Context context, int mode) {
        context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
                .edit()
                .putInt(KEY_UI_STYLE_MODE, mode)
                .putBoolean(KEY_ORIGINAL_DARK_STYLE, mode != STYLE_APP_THEME)
                .apply();
    }

    public static boolean isOriginalDarkStyle(Context context) {
        return getUiStyleMode(context) != STYLE_APP_THEME;
    }

    public static void setOriginalDarkStyle(Context context, boolean enabled) {
        setUiStyleMode(context, enabled ? STYLE_DARK_COLORNOTE : STYLE_APP_THEME);
    }

    private static File getDailyFile(Context context, String sqlDate, DailyStatSection section) {
        File dir = new File(context.getFilesDir(), ROOT_DIR);
        if (!dir.exists()) dir.mkdirs();
        return new File(dir, sqlDate + "_" + section.getId() + ".json");
    }

    private static File getTemplateFile(Context context, DailyStatSection section) {
        File dir = new File(new File(context.getFilesDir(), ROOT_DIR), TEMPLATES_DIR);
        if (!dir.exists()) dir.mkdirs();
        return new File(dir, section.getId() + "_template.json");
    }

    public static boolean hasSavedDay(Context context, String sqlDate, DailyStatSection section) {
        return getDailyFile(context, sqlDate, section).exists();
    }

    public static List<DailyStatItem> loadItems(Context context, String sqlDate, DailyStatSection section) {
        File dayFile = getDailyFile(context, sqlDate, section);
        if (dayFile.exists()) {
            List<DailyStatItem> loaded = readJsonFile(dayFile);
            if (loaded != null) {
                return loaded;
            }
        }
        return DailyStatsTemplateProvider.instantiateTemplate(loadTemplate(context, section), sqlDate);
    }

    public static void saveItems(Context context, String sqlDate, DailyStatSection section, List<DailyStatItem> items) {
        File dayFile = getDailyFile(context, sqlDate, section);
        writeJsonFile(dayFile, items);
    }

    public static List<DailyStatItem> loadTemplate(Context context, DailyStatSection section) {
        File templateFile = getTemplateFile(context, section);
        if (templateFile.exists()) {
            List<DailyStatItem> loaded = readJsonFile(templateFile);
            if (loaded != null && !loaded.isEmpty()) {
                return loaded;
            }
        }
        return DailyStatsTemplateProvider.getDefaultTemplate(section);
    }

    public static void saveAsTemplate(Context context, DailyStatSection section, List<DailyStatItem> currentItems) {
        List<DailyStatItem> templateItems = new ArrayList<>();
        if (currentItems != null) {
            for (DailyStatItem item : currentItems) {
                String text = item.getText();
                text = text.replaceFirst(
                        "^(----------\\s+)\\d{2}\\.\\d{2}\\.\\d{2}\\s*$",
                        "$1" + DailyStatsTemplateProvider.DATE_PLACEHOLDER
                );
                templateItems.add(new DailyStatItem(text, false));
            }
        }
        writeJsonFile(getTemplateFile(context, section), templateItems);
    }

    public static List<DailyStatItem> resetDayToTemplate(Context context, String sqlDate, DailyStatSection section) {
        File dayFile = getDailyFile(context, sqlDate, section);
        if (dayFile.exists()) {
            dayFile.delete();
        }
        return DailyStatsTemplateProvider.instantiateTemplate(loadTemplate(context, section), sqlDate);
    }

    public static void resetCustomTemplateToDefault(Context context, DailyStatSection section) {
        File templateFile = getTemplateFile(context, section);
        if (templateFile.exists()) {
            templateFile.delete();
        }
    }

    private static List<DailyStatItem> readJsonFile(File file) {
        try (FileInputStream fis = new FileInputStream(file);
             ByteArrayOutputStream baos = new ByteArrayOutputStream()) {
            byte[] buffer = new byte[4096];
            int len;
            while ((len = fis.read(buffer)) != -1) {
                baos.write(buffer, 0, len);
            }
            String jsonStr = new String(baos.toByteArray(), StandardCharsets.UTF_8);
            JSONArray array = new JSONArray(jsonStr);
            List<DailyStatItem> list = new ArrayList<>();
            for (int i = 0; i < array.length(); i++) {
                JSONObject obj = array.getJSONObject(i);
                DailyStatItem item = DailyStatItem.fromJsonObject(obj);
                if (item != null) {
                    list.add(item);
                }
            }
            return list;
        } catch (Exception e) {
            Log.e(TAG, "Error reading file: " + file.getName(), e);
            return null;
        }
    }

    private static void writeJsonFile(File file, List<DailyStatItem> items) {
        try {
            JSONArray array = new JSONArray();
            if (items != null) {
                for (DailyStatItem item : items) {
                    array.put(item.toJsonObject());
                }
            }
            try (FileOutputStream fos = new FileOutputStream(file)) {
                fos.write(array.toString(2).getBytes(StandardCharsets.UTF_8));
            }
        } catch (Exception e) {
            Log.e(TAG, "Error writing file: " + file.getName(), e);
        }
    }
}
'@

# ==============================================================================
# 5. Update LearningExcelAdapter.java (Dark ColorNote Style Default + Excel Grid option)
# ==============================================================================

Write-Utf8File -FilePath $AdapterPath -Content @'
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
import androidx.recyclerview.widget.RecyclerView;

import com.lukaszjag.diet_tracker_android.R;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.DailyStatsStorage;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.DailyStatsTemplateProvider;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.StatsDurationParser;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.learning.LearningActivityRow;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.learning.LearningCategory;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.learning.LearningExcelTable;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.learning.LearningMetric;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.learning.LearningSubcategory;
import com.lukaszjag.diet_tracker_android.tools.settings.AppColorConfig;
import com.lukaszjag.diet_tracker_android.tools.settings.AppSettings;

import java.util.ArrayList;
import java.util.List;

public class LearningExcelAdapter extends RecyclerView.Adapter<RecyclerView.ViewHolder> {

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

    public interface OnExcelInteractionListener {
        void onToggleCategoryCollapse(LearningCategory category);
        void onMetricClicked(LearningCategory category, LearningSubcategory subcategory,
                             LearningActivityRow activity, LearningMetric metric);
        void onSubcategoryLongPressed(LearningCategory category, LearningSubcategory subcategory);
        void onSubcategoryCheckToggled(LearningCategory category, LearningSubcategory subcategory);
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

    public void setUseExcelColors(boolean useExcel) {
        setUiStyleMode(useExcel ? DailyStatsStorage.STYLE_EXCEL_COLORS : DailyStatsStorage.STYLE_DARK_COLORNOTE);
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

        if (uiStyleMode == DailyStatsStorage.STYLE_EXCEL_COLORS) {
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
        } else if (holder instanceof DarkSimpleRowVH) {
            bindDarkSimpleRow((DarkSimpleRowVH) holder, row);
        }
    }

    // =========================================================================
    // DARK COLORNOTE (AND APP THEME) STYLE BINDERS
    // =========================================================================

    private void bindDarkSimpleRow(DarkSimpleRowVH h, DisplayRow row) {
        Context ctx = h.itemView.getContext();
        boolean isAppTheme = (uiStyleMode == DailyStatsStorage.STYLE_APP_THEME);

        int bgColor = isAppTheme ? AppSettings.getAppColorByKey(ctx, AppColorConfig.KEY_CARD_BG) : Color.parseColor("#000000");
        int textColor = isAppTheme ? AppSettings.getAppColorByKey(ctx, AppColorConfig.KEY_PRIMARY_TEXT) : Color.parseColor("#E0E0E0");
        int accentColor = isAppTheme ? AppSettings.getAppColorByKey(ctx, AppColorConfig.KEY_ACCENT) : Color.parseColor("#4DB6AC");
        int dividerColor = isAppTheme ? AppSettings.getAppColorByKey(ctx, AppColorConfig.KEY_DIVIDER) : Color.parseColor("#262626");
        int iconColor = isAppTheme ? AppSettings.getAppColorByKey(ctx, AppColorConfig.KEY_SECONDARY_TEXT) : Color.parseColor("#9E9E9E");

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
            h.tvText.setText("------------------------ Nauka - G{{u0142}}{{u00F3}}wne ----------------------------");
            h.itemView.setOnClickListener(null);
            h.btnMenu.setOnClickListener(null);
        } else if (type == TYPE_DARK_TOP_DATE) {
            String shortDate = DailyStatsTemplateProvider.formatSqlDateToShort(currentSqlDate);
            String full = "---------- " + shortDate;
            SpannableString span = new SpannableString(full);
            int idx = full.indexOf(shortDate);
            if (idx >= 0) {
                span.setSpan(new ForegroundColorSpan(accentColor), idx, idx + shortDate.length(), Spanned.SPAN_EXCLUSIVE_EXCLUSIVE);
            }
            h.tvText.setText(span);
            h.itemView.setOnClickListener(null);
            h.btnMenu.setOnClickListener(null);
        } else if (type == TYPE_DARK_TOP_TOTAL) {
            int mins = table.getTotalMinutes();
            String valStr = mins > 0 ? StatsDurationParser.formatMinutes(mins) : "";
            String full = "{{u0141}}{{u0105}}czny czas:\n-> " + valStr + "/3\"";
            if (mins > 0) {
                SpannableString span = new SpannableString(full);
                int idx = full.indexOf(valStr);
                if (idx >= 0) {
                    span.setSpan(new ForegroundColorSpan(accentColor), idx, idx + valStr.length(), Spanned.SPAN_EXCLUSIVE_EXCLUSIVE);
                }
                h.tvText.setText(span);
            } else {
                h.tvText.setText(full);
            }
            View.OnClickListener openSuma = v -> {
                if (listener != null) listener.onSumaClicked();
            };
            h.itemView.setOnClickListener(openSuma);
            h.btnMenu.setOnClickListener(openSuma);
        } else if (type == TYPE_DARK_CATEGORY_HEADER) {
            LearningCategory cat = row.category;
            String rawTitle = cat.getName();
            String cleanName = rawTitle.replaceFirst("^\\d+\\s*[-\u2013]\\s*", "");
            String prefix = "- -> " + cat.getNumber() + " ----------------------------------------------------- ";
            String collapseTag = cat.isCollapsed() ? " [+]" : "";
            int catMins = cat.getTotalMinutes();
            String catTimeSuffix = catMins > 0 ? "  (" + StatsDurationParser.formatMinutes(catMins) + ")" : "";
            String full = prefix + cleanName + catTimeSuffix + collapseTag;

            if (catMins > 0) {
                SpannableString span = new SpannableString(full);
                String tStr = StatsDurationParser.formatMinutes(catMins);
                int idx = full.lastIndexOf(tStr);
                if (idx >= 0) {
                    span.setSpan(new ForegroundColorSpan(accentColor), idx, idx + tStr.length(), Spanned.SPAN_EXCLUSIVE_EXCLUSIVE);
                }
                h.tvText.setText(span);
            } else {
                h.tvText.setText(full);
            }
            View.OnClickListener toggleCat = v -> {
                if (listener != null) listener.onToggleCategoryCollapse(cat);
            };
            h.itemView.setOnClickListener(toggleCat);
            h.btnMenu.setOnClickListener(toggleCat);
        } else if (type == TYPE_DARK_FOOTER_SUMA) {
            int mins = table.getTotalMinutes();
            int pages = table.getTotalPages();
            String valStr = (mins > 0 ? StatsDurationParser.formatMinutes(mins) : "0'") + "/3\"";
            if (pages > 0) valStr += "  (" + pages + " str.)";
            String full = "Suma:\n-> " + valStr;
            SpannableString span = new SpannableString(full);
            int idx = full.indexOf(valStr);
            if (idx >= 0 && mins > 0) {
                span.setSpan(new ForegroundColorSpan(accentColor), idx, idx + valStr.length(), Spanned.SPAN_EXCLUSIVE_EXCLUSIVE);
            }
            h.tvText.setText(span);
            View.OnClickListener openSuma = v -> {
                if (listener != null) listener.onSumaClicked();
            };
            h.itemView.setOnClickListener(openSuma);
            h.btnMenu.setOnClickListener(openSuma);
        } else if (type == TYPE_DARK_FOOTER_KOMENTARZ) {
            String comment = table.getComment() != null ? table.getComment().trim() : "";
            String valStr = comment.isEmpty() ? "(tap to add comment...)" : comment;
            h.tvText.setText("Komentarz:\n-> " + valStr);
            View.OnClickListener openComment = v -> {
                if (listener != null) listener.onKomentarzClicked();
            };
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

        String subTitle;
        if (sub.getName().trim().isEmpty()) {
            subTitle = sub.getNumber();
        } else if (sub.getNumber().trim().isEmpty()) {
            subTitle = sub.getName() + ":";
        } else {
            subTitle = sub.getNumber() + ". " + sub.getName() + ":";
        }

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

        View.OnClickListener openActions = v -> {
            if (listener != null) listener.onSubcategoryLongPressed(cat, sub);
        };
        h.tvTitle.setOnClickListener(openActions);
        h.tvTitle.setOnLongClickListener(v -> {
            if (listener != null) listener.onSubcategoryLongPressed(cat, sub);
            return true;
        });
        h.btnMenu.setOnClickListener(openActions);
        h.tvCheck.setOnClickListener(v -> {
            if (listener != null) listener.onSubcategoryCheckToggled(cat, sub);
        });

        h.llActivities.removeAllViews();
        int padTopAct = dpToPx(ctx, 5);
        int padMetricV = dpToPx(ctx, 3);
        int padEnd = dpToPx(ctx, 2);

        List<LearningActivityRow> acts = sub.getActivities();
        for (int i = 0; i < acts.size(); i++) {
            LearningActivityRow act = acts.get(i);
            String actName = act.getName().trim();
            if (!actName.isEmpty()) {
                TextView tvAct = new TextView(ctx);
                tvAct.setText(actName.endsWith(":") ? actName : actName + ":");
                tvAct.setTextSize(TypedValue.COMPLEX_UNIT_SP, 12.5f);
                tvAct.setTextColor(sub.isChecked() ? dimmedChecked : activityText);
                if (sub.isChecked()) {
                    tvAct.setPaintFlags(tvAct.getPaintFlags() | Paint.STRIKE_THRU_TEXT_FLAG);
                }
                tvAct.setPadding(0, i == 0 ? dpToPx(ctx, 2) : padTopAct, 0, dpToPx(ctx, 1));
                h.llActivities.addView(tvAct);
            }

            for (LearningMetric metric : act.getMetrics()) {
                LinearLayout mRow = new LinearLayout(ctx);
                mRow.setOrientation(LinearLayout.HORIZONTAL);
                mRow.setGravity(Gravity.CENTER_VERTICAL);
                mRow.setPadding(0, padMetricV, padEnd, padMetricV);
                mRow.setMinimumHeight(dpToPx(ctx, 26));

                TypedValue outVal = new TypedValue();
                ctx.getTheme().resolveAttribute(android.R.attr.selectableItemBackground, outVal, true);
                mRow.setBackgroundResource(outVal.resourceId);

                boolean hasData = metric.hasLoggedData();
                boolean met = metric.isTargetMet();

                TextView tvLine = new TextView(ctx);
                String display = metric.getDisplayText();
                tvLine.setText("-> " + display);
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
                LinearLayout.LayoutParams lineLp = new LinearLayout.LayoutParams(
                        0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f);
                tvLine.setLayoutParams(lineLp);
                mRow.addView(tvLine);

                TextView tvCue = new TextView(ctx);
                tvCue.setText(met ? "{{u2713}}" : "+");
                tvCue.setTextSize(TypedValue.COMPLEX_UNIT_SP, 12.5f);
                tvCue.setTypeface(null, Typeface.BOLD);
                tvCue.setTextColor(met ? accentColor : plusColor);
                tvCue.setPadding(dpToPx(ctx, 8), 0, dpToPx(ctx, 4), 0);
                mRow.addView(tvCue);

                mRow.setOnClickListener(v -> {
                    if (listener != null) {
                        listener.onMetricClicked(cat, sub, act, metric);
                    }
                });

                h.llActivities.addView(mRow);
            }
        }

        int subMins = sub.getTotalMinutes();
        int subPages = sub.getTotalPages();
        if (subMins > 0 || subPages > 0) {
            StringBuilder sb = new StringBuilder("Og{{u00F3}}lnie:");
            if (subPages > 0) {
                sb.append("\n-> ").append(subPages).append(" str.");
            }
            if (subMins > 0) {
                sb.append("\n-> ").append(StatsDurationParser.formatMinutes(subMins)).append("/20'");
            }
            h.tvSummary.setText(sb.toString());
            h.tvSummary.setTextColor(sub.isChecked() ? dimmedChecked : accentColor);
            h.tvSummary.setVisibility(View.VISIBLE);
        } else {
            h.tvSummary.setVisibility(View.GONE);
        }
    }

    // =========================================================================
    // EXCEL GRID COLOR STYLE BINDERS
    // =========================================================================

    private void bindExcelCategoryHeader(CategoryHeaderVH h, LearningCategory cat) {
        int bgColor = safeParseColor(cat.getBgColorHex(), Color.GRAY);
        int textColor = getContrastTextColor(bgColor);

        h.root.setBackgroundColor(Color.BLACK);
        h.inner.setBackgroundColor(bgColor);

        String arrow = cat.isCollapsed() ? "{{u25B6}} " : "{{u25BC}} ";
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

            int rowBg = (act.getOverrideBgHex() != null)
                    ? safeParseColor(act.getOverrideBgHex(), catBg)
                    : catBg;
            int rowTextColor = getContrastTextColor(rowBg);

            LinearLayout actRow = new LinearLayout(ctx);
            actRow.setOrientation(LinearLayout.HORIZONTAL);
            actRow.setBackgroundColor(rowBg);
            actRow.setLayoutParams(new LinearLayout.LayoutParams(
                    LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT));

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
                if (listener != null && !act.getMetrics().isEmpty()) {
                    LearningMetric preferred = act.getMetrics().get(act.getMetrics().size() - 1);
                    listener.onMetricClicked(cat, sub, act, preferred);
                }
            });
            tvAct.setOnLongClickListener(subLongClick);
            actRow.addView(tvAct);

            View vDiv = new View(ctx);
            vDiv.setBackgroundColor(borderColor);
            actRow.addView(vDiv, new LinearLayout.LayoutParams(oneDp, LinearLayout.LayoutParams.MATCH_PARENT));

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
                tvPlus.setText(met ? "{{u2713}}" : "+");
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

    private void bindExcelFooter(FooterRowVH h, boolean isSuma) {
        h.root.setBackgroundColor(Color.BLACK);
        h.rowContainer.setBackgroundColor(Color.parseColor("#FFF9D6"));
        h.div.setBackgroundColor(Color.BLACK);
        h.tvLabel.setTextColor(Color.parseColor("#111111"));
        h.tvValue.setTextColor(Color.parseColor("#111111"));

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
        final TextView tvSummary;
        final View divider;

        DarkSubcategoryVH(@NonNull View itemView) {
            super(itemView);
            root = itemView.findViewById(R.id.learningDarkSubRoot);
            tvTitle = itemView.findViewById(R.id.tvLearningDarkSubTitle);
            tvCheck = itemView.findViewById(R.id.tvLearningDarkSubCheck);
            btnMenu = itemView.findViewById(R.id.btnLearningDarkSubMenu);
            llActivities = itemView.findViewById(R.id.llLearningDarkActivities);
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
'@

# ==============================================================================
# 6. Update DailyStatsActivity.java (Sleek Dark Charcoal ColorNote Header + 3-style switcher)
# ==============================================================================

Write-Utf8File -FilePath $ActPath -Content @'
package com.lukaszjag.diet_tracker_android.gui.daily_stats;

import android.content.ClipData;
import android.content.ClipboardManager;
import android.content.Context;
import android.graphics.Color;
import android.graphics.Typeface;
import android.graphics.drawable.GradientDrawable;
import android.net.Uri;
import android.os.Bundle;
import android.text.Editable;
import android.text.TextWatcher;
import android.view.View;
import android.widget.AdapterView;
import android.widget.ArrayAdapter;
import android.widget.Button;
import android.widget.CheckBox;
import android.widget.EditText;
import android.widget.PopupMenu;
import android.widget.Spinner;
import android.widget.TextView;
import android.widget.Toast;

import androidx.activity.result.ActivityResultLauncher;
import androidx.activity.result.contract.ActivityResultContracts;
import androidx.annotation.Nullable;
import androidx.appcompat.app.AlertDialog;
import androidx.appcompat.app.AppCompatActivity;
import androidx.recyclerview.widget.LinearLayoutManager;
import androidx.recyclerview.widget.RecyclerView;

import com.google.android.material.datepicker.MaterialDatePicker;
import com.lukaszjag.diet_tracker_android.R;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.ColorNoteParser;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.DailyStatItem;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.DailyStatSection;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.DailyStatsStorage;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.DailyStatsTemplateProvider;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.StatsDurationParser;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.learning.LearningActivityRow;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.learning.LearningCategory;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.learning.LearningExcelStorage;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.learning.LearningExcelTable;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.learning.LearningMetric;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.learning.LearningSubcategory;
import com.lukaszjag.diet_tracker_android.tools.date_tools.MyDate;
import com.lukaszjag.diet_tracker_android.tools.settings.AppColorConfig;
import com.lukaszjag.diet_tracker_android.tools.settings.AppSettings;
import com.lukaszjag.diet_tracker_android.tools.theme.ThemeHelper;

import java.io.BufferedReader;
import java.io.InputStream;
import java.io.InputStreamReader;
import java.nio.charset.StandardCharsets;
import java.text.SimpleDateFormat;
import java.util.ArrayList;
import java.util.Calendar;
import java.util.Collections;
import java.util.Date;
import java.util.EnumMap;
import java.util.List;
import java.util.Locale;
import java.util.Map;
import java.util.TimeZone;

public class DailyStatsActivity extends AppCompatActivity {

    private View rootLayout;
    private View toolbarLayout;
    private View dateBarLayout;
    private View sectionsBarLayout;
    private View summaryBarLayout;

    private Button btnBack;
    private TextView tvToolbarTitle;
    private Button btnAddItem;
    private Button btnMenu;

    private Button btnPrevDay;
    private TextView tvDateDisplay;
    private Button btnNextDay;
    private Button btnToday;

    private final Map<DailyStatSection, Button> sectionButtons = new EnumMap<>(DailyStatSection.class);

    private TextView tvSectionStatsInfo;
    private Button btnQuickAction;

    private RecyclerView recyclerView;
    private DailyStatAdapter adapter;

    private RecyclerView learningRecyclerView;
    private LearningExcelAdapter learningAdapter;

    private String currentSqlDate;
    private DailyStatSection activeSection = DailyStatSection.GENERAL_STATS;
    private List<DailyStatItem> currentItems = new ArrayList<>();
    private LearningExcelTable currentLearningTable = new LearningExcelTable();

    private final SimpleDateFormat sqlDateFormat = new SimpleDateFormat("yyyy-MM-dd", Locale.US);
    private final SimpleDateFormat displayDateFormat = new SimpleDateFormat("dd.MM.yy (EEE)", Locale.getDefault());

    private EditText pendingImportEditText;
    private ActivityResultLauncher<String[]> openTxtLauncher;

    @Override
    protected void onCreate(@Nullable Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
        setContentView(R.layout.activity_daily_stats);

        currentSqlDate = MyDate.getCurrentDayInSQLFormat();

        openTxtLauncher = registerForActivityResult(
                new ActivityResultContracts.OpenDocument(),
                this::handlePickedTxtUri
        );

        initViews();
        setupListeners();
        loadActiveSection();
        applyStyle();
    }

    @Override
    protected void onResume() {
        super.onResume();
        applyStyle();
    }

    private void initViews() {
        rootLayout = findViewById(R.id.dailyStatsRoot);
        toolbarLayout = findViewById(R.id.dailyStatsToolbar);
        dateBarLayout = findViewById(R.id.dailyStatsDateBar);
        sectionsBarLayout = findViewById(R.id.dailyStatsSectionsBar);
        summaryBarLayout = findViewById(R.id.dailyStatsSummaryBar);

        btnBack = findViewById(R.id.btnDailyStatsBack);
        tvToolbarTitle = findViewById(R.id.tvDailyStatsTitle);
        btnAddItem = findViewById(R.id.btnDailyStatsAdd);
        btnMenu = findViewById(R.id.btnDailyStatsMenu);

        btnPrevDay = findViewById(R.id.btnDailyStatsPrevDay);
        tvDateDisplay = findViewById(R.id.tvDailyStatsDate);
        btnNextDay = findViewById(R.id.btnDailyStatsNextDay);
        btnToday = findViewById(R.id.btnDailyStatsToday);

        sectionButtons.put(DailyStatSection.GENERAL_STATS, findViewById(R.id.btnSectionGeneral));
        sectionButtons.put(DailyStatSection.LEARNING, findViewById(R.id.btnSectionLearning));
        sectionButtons.put(DailyStatSection.READING_BOOKS, findViewById(R.id.btnSectionReading));
        sectionButtons.put(DailyStatSection.HOBBY, findViewById(R.id.btnSectionHobby));
        sectionButtons.put(DailyStatSection.GAMING, findViewById(R.id.btnSectionGaming));

        tvSectionStatsInfo = findViewById(R.id.tvSectionStatsInfo);
        btnQuickAction = findViewById(R.id.btnSectionQuickAction);

        recyclerView = findViewById(R.id.rvDailyStats);
        recyclerView.setLayoutManager(new LinearLayoutManager(this));
        adapter = new DailyStatAdapter();
        recyclerView.setAdapter(adapter);

        learningRecyclerView = findViewById(R.id.rvLearningExcel);
        learningRecyclerView.setLayoutManager(new LinearLayoutManager(this));
        learningAdapter = new LearningExcelAdapter();
        learningRecyclerView.setAdapter(learningAdapter);
    }

    private void setupListeners() {
        btnBack.setOnClickListener(v -> finish());
        btnAddItem.setOnClickListener(v -> {
            if (activeSection == DailyStatSection.LEARNING) {
                showAddLearningActivityDialog(null, null);
            } else {
                showEditItemDialog(-1, null, true);
            }
        });
        btnMenu.setOnClickListener(this::showToolbarPopupMenu);

        btnPrevDay.setOnClickListener(v -> shiftDate(-1));
        btnNextDay.setOnClickListener(v -> shiftDate(1));
        btnToday.setOnClickListener(v -> {
            currentSqlDate = MyDate.getCurrentDayInSQLFormat();
            loadActiveSection();
        });

        tvDateDisplay.setOnClickListener(v -> openDatePicker());

        for (Map.Entry<DailyStatSection, Button> entry : sectionButtons.entrySet()) {
            DailyStatSection section = entry.getKey();
            entry.getValue().setOnClickListener(v -> {
                if (activeSection != section) {
                    activeSection = section;
                    loadActiveSection();
                }
            });
        }

        btnQuickAction.setOnClickListener(v -> {
            if (activeSection == DailyStatSection.GENERAL_STATS) {
                showSyncGeneralStatsDialog();
            } else if (activeSection == DailyStatSection.LEARNING) {
                toggleCollapseAllLearningCategories();
            } else {
                recalculateCurrentSectionHeader();
            }
        });

        adapter.setListener(new DailyStatAdapter.OnItemInteractionListener() {
            @Override
            public void onItemClick(int position, DailyStatItem item) {
                if (item.isPureSeparatorLine()) {
                    return;
                }
                item.setChecked(!item.isChecked());
                onListMutated();
                adapter.notifyItemChanged(position);
            }

            @Override
            public void onItemMenuClick(View anchor, int position, DailyStatItem item) {
                showItemContextMenu(anchor, position, item);
            }

            @Override
            public void onItemLongClick(int position, DailyStatItem item) {
                showEditItemDialog(position, item, false);
            }
        });

        learningAdapter.setListener(new LearningExcelAdapter.OnExcelInteractionListener() {
            @Override
            public void onToggleCategoryCollapse(LearningCategory category) {
                category.setCollapsed(!category.isCollapsed());
                learningAdapter.rebuildDisplayRows();
                updateHeaderAndSectionButtons();
            }

            @Override
            public void onMetricClicked(LearningCategory category, LearningSubcategory subcategory,
                                        LearningActivityRow activity, LearningMetric metric) {
                showAddLearningMetricDialog(category, subcategory, activity, metric);
            }

            @Override
            public void onSubcategoryLongPressed(LearningCategory category, LearningSubcategory subcategory) {
                showLearningSubcategoryActionsDialog(category, subcategory);
            }

            @Override
            public void onSubcategoryCheckToggled(LearningCategory category, LearningSubcategory subcategory) {
                subcategory.setChecked(!subcategory.isChecked());
                onLearningTableMutated();
            }

            @Override
            public void onSumaClicked() {
                showLearningSumaBreakdownDialog();
            }

            @Override
            public void onKomentarzClicked() {
                showEditLearningCommentDialog();
            }
        });
    }

    private void shiftDate(int deltaDays) {
        try {
            Date date = sqlDateFormat.parse(currentSqlDate);
            if (date != null) {
                Calendar cal = Calendar.getInstance();
                cal.setTime(date);
                cal.add(Calendar.DATE, deltaDays);
                currentSqlDate = sqlDateFormat.format(cal.getTime());
                loadActiveSection();
            }
        } catch (Exception ignored) {}
    }

    private void openDatePicker() {
        MaterialDatePicker<Long> picker = MaterialDatePicker.Builder.datePicker()
                .setTitleText("Select Date")
                .setSelection(MaterialDatePicker.todayInUtcMilliseconds())
                .build();

        picker.addOnPositiveButtonClickListener(selection -> {
            SimpleDateFormat utcFormat = new SimpleDateFormat("yyyy-MM-dd", Locale.US);
            utcFormat.setTimeZone(TimeZone.getTimeZone("UTC"));
            currentSqlDate = utcFormat.format(new Date(selection));
            loadActiveSection();
        });

        picker.show(getSupportFragmentManager(), "DAILY_STATS_DATE_PICKER");
    }

    private void loadActiveSection() {
        if (activeSection == DailyStatSection.LEARNING) {
            recyclerView.setVisibility(View.GONE);
            learningRecyclerView.setVisibility(View.VISIBLE);
            currentLearningTable = LearningExcelStorage.loadTable(this, currentSqlDate);
            learningAdapter.setTable(currentLearningTable, currentSqlDate);
        } else {
            learningRecyclerView.setVisibility(View.GONE);
            recyclerView.setVisibility(View.VISIBLE);
            currentItems = DailyStatsStorage.loadItems(this, currentSqlDate, activeSection);
            if (activeSection == DailyStatSection.GENERAL_STATS) {
                updateGeneralStatsCounters(false);
            }
            adapter.setItems(currentItems);
            recyclerView.scrollToPosition(0);
        }
        updateHeaderAndSectionButtons();
    }

    private void onListMutated() {
        if (activeSection == DailyStatSection.GENERAL_STATS) {
            updateGeneralStatsCounters(true);
        }
        DailyStatsStorage.saveItems(this, currentSqlDate, activeSection, currentItems);
        updateHeaderAndSectionButtons();
    }

    private void onLearningTableMutated() {
        LearningExcelStorage.saveTable(this, currentSqlDate, currentLearningTable);
        learningAdapter.rebuildDisplayRows();
        updateHeaderAndSectionButtons();
    }

    private void updateHeaderAndSectionButtons() {
        tvToolbarTitle.setText("Daily stats {{u2022}} " + activeSection.getDisplayName());

        try {
            Date parsed = sqlDateFormat.parse(currentSqlDate);
            String formatted = parsed != null ? displayDateFormat.format(parsed) : currentSqlDate;
            String today = MyDate.getCurrentDayInSQLFormat();
            tvDateDisplay.setText(currentSqlDate.equals(today) ? "Today {{u2022}} " + formatted : formatted);
        } catch (Exception e) {
            tvDateDisplay.setText(currentSqlDate);
        }

        if (activeSection == DailyStatSection.LEARNING) {
            int totalMins = currentLearningTable.getTotalMinutes();
            int totalPages = currentLearningTable.getTotalPages();
            int loggedCells = currentLearningTable.getLoggedMetricCount();
            String savedTag = LearningExcelStorage.hasSavedDay(this, currentSqlDate) ? "Saved" : "Template";
            StringBuilder info = new StringBuilder();
            info.append("{{u0141}}{{u0105}}czny czas: ").append(totalMins > 0 ? StatsDurationParser.formatMinutes(totalMins) : "0'")
                .append("/3\"");
            if (totalPages > 0) {
                info.append(" | ").append(totalPages).append(" str.");
            }
            info.append(" | Logged: ").append(loggedCells).append(" (").append(savedTag).append(")");
            tvSectionStatsInfo.setText(info.toString());

            boolean allCollapsed = true;
            for (LearningCategory cat : currentLearningTable.getCategories()) {
                if (!cat.isCollapsed()) {
                    allCollapsed = false;
                    break;
                }
            }
            btnQuickAction.setText(allCollapsed ? "Expand All" : "Collapse All");
        } else {
            int checkedCount = 0;
            int totalTaskCount = 0;
            for (DailyStatItem item : currentItems) {
                if (!item.isSummaryOrHeaderBlock()) {
                    totalTaskCount++;
                    if (item.isChecked()) checkedCount++;
                }
            }
            String savedTag = DailyStatsStorage.hasSavedDay(this, currentSqlDate, activeSection) ? "Saved" : "Template";
            tvSectionStatsInfo.setText(String.format(Locale.getDefault(),
                    "%s  |  Checked: %d / %d  (%s)",
                    activeSection.getDisplayName(), checkedCount, totalTaskCount, savedTag));

            btnQuickAction.setText(activeSection == DailyStatSection.GENERAL_STATS
                    ? "Sync Totals"
                    : "Calc Total");
        }

        styleSectionTabs();
    }

    private void toggleCollapseAllLearningCategories() {
        boolean anyExpanded = false;
        for (LearningCategory cat : currentLearningTable.getCategories()) {
            if (!cat.isCollapsed()) {
                anyExpanded = true;
                break;
            }
        }
        boolean targetCollapsed = anyExpanded;
        for (LearningCategory cat : currentLearningTable.getCategories()) {
            cat.setCollapsed(targetCollapsed);
        }
        learningAdapter.rebuildDisplayRows();
        updateHeaderAndSectionButtons();
    }

    private void applyStyle() {
        int styleMode = DailyStatsStorage.getUiStyleMode(this);
        boolean isDarkMode = (styleMode != DailyStatsStorage.STYLE_APP_THEME);
        adapter.setOriginalDarkStyle(isDarkMode);
        learningAdapter.setUiStyleMode(styleMode);

        if (isDarkMode) {
            int darkToolbar = Color.parseColor("#2B2B2B");
            int blackBg = Color.parseColor("#000000");
            int barBg = Color.parseColor("#111111");
            int subBarBg = Color.parseColor("#171717");
            int textLight = Color.parseColor("#FFFFFF");
            int textSecondary = Color.parseColor("#9E9E9E");
            int btnDarkBg = Color.parseColor("#242424");

            rootLayout.setBackgroundColor(blackBg);
            toolbarLayout.setBackgroundColor(darkToolbar);
            dateBarLayout.setBackgroundColor(barBg);
            sectionsBarLayout.setBackgroundColor(barBg);
            summaryBarLayout.setBackgroundColor(subBarBg);

            tvToolbarTitle.setTextColor(textLight);
            tvDateDisplay.setTextColor(Color.parseColor("#4DB6AC"));
            tvSectionStatsInfo.setTextColor(textSecondary);

            styleCompactControlButton(btnBack, darkToolbar, textLight);
            styleCompactControlButton(btnAddItem, Color.parseColor("#383838"), textLight);
            styleCompactControlButton(btnMenu, darkToolbar, textLight);

            styleCompactControlButton(btnPrevDay, btnDarkBg, textLight);
            styleCompactControlButton(btnNextDay, btnDarkBg, textLight);
            styleCompactControlButton(btnToday, btnDarkBg, textLight);
            styleCompactControlButton(btnQuickAction, Color.parseColor("#242424"), Color.parseColor("#4DB6AC"));

            int padZero = 0;
            learningRecyclerView.setPadding(padZero, padZero, padZero, padZero);
        } else {
            int screenBg = AppSettings.getAppColorByKey(this, AppColorConfig.KEY_SCREEN_BG);
            int cardBg = AppSettings.getAppColorByKey(this, AppColorConfig.KEY_CARD_BG);
            int headerBg = AppSettings.getAppColorByKey(this, AppColorConfig.KEY_HEADER_BG);
            int headerText = AppSettings.getAppColorByKey(this, AppColorConfig.KEY_HEADER_TEXT);
            int secondaryText = AppSettings.getAppColorByKey(this, AppColorConfig.KEY_SECONDARY_TEXT);
            int accent = AppSettings.getAppColorByKey(this, AppColorConfig.KEY_ACCENT);
            int btnColor = AppSettings.getButtonColor(this);

            double darkness = 1 - (0.299 * Color.red(btnColor) + 0.587 * Color.green(btnColor) + 0.114 * Color.blue(btnColor)) / 255.0;
            int btnTextColor = darkness > 0.4 ? Color.WHITE : Color.BLACK;

            rootLayout.setBackgroundColor(screenBg);
            toolbarLayout.setBackgroundColor(headerBg);
            dateBarLayout.setBackgroundColor(cardBg);
            sectionsBarLayout.setBackgroundColor(cardBg);
            summaryBarLayout.setBackgroundColor(screenBg);

            tvToolbarTitle.setTextColor(headerText);
            tvDateDisplay.setTextColor(accent);
            tvSectionStatsInfo.setTextColor(secondaryText);

            styleCompactControlButton(btnBack, headerBg, headerText);
            styleCompactControlButton(btnAddItem, btnColor, btnTextColor);
            styleCompactControlButton(btnMenu, headerBg, headerText);

            styleCompactControlButton(btnPrevDay, btnColor, btnTextColor);
            styleCompactControlButton(btnNextDay, btnColor, btnTextColor);
            styleCompactControlButton(btnToday, btnColor, btnTextColor);
            styleCompactControlButton(btnQuickAction, btnColor, btnTextColor);
        }

        styleSectionTabs();
    }

    private void styleCompactControlButton(Button btn, int bgColor, int textColor) {
        GradientDrawable gd = new GradientDrawable();
        gd.setColor(bgColor);
        gd.setCornerRadius(8f);
        btn.setBackgroundTintList(null);
        btn.setBackground(gd);
        btn.setTextColor(textColor);
    }

    private void styleSectionTabs() {
        int styleMode = DailyStatsStorage.getUiStyleMode(this);
        boolean isDarkMode = (styleMode != DailyStatsStorage.STYLE_APP_THEME);

        int activeBg = isDarkMode
                ? Color.parseColor("#2A2A2A")
                : AppSettings.getAppColorByKey(this, AppColorConfig.KEY_ACCENT);
        int inactiveBg = isDarkMode
                ? Color.parseColor("#181818")
                : AppSettings.getAppColorByKey(this, AppColorConfig.KEY_CARD_BG);
        int activeBorder = isDarkMode
                ? Color.parseColor("#4DB6AC")
                : AppSettings.getAppColorByKey(this, AppColorConfig.KEY_ACCENT);
        int inactiveBorder = isDarkMode
                ? Color.parseColor("#2D2D2D")
                : AppSettings.getAppColorByKey(this, AppColorConfig.KEY_DIVIDER);
        int activeText = isDarkMode ? Color.parseColor("#4DB6AC") : Color.WHITE;
        int inactiveText = isDarkMode
                ? Color.parseColor("#A8A8A8")
                : AppSettings.getAppColorByKey(this, AppColorConfig.KEY_PRIMARY_TEXT);

        for (Map.Entry<DailyStatSection, Button> entry : sectionButtons.entrySet()) {
            DailyStatSection sec = entry.getKey();
            Button btn = entry.getValue();
            boolean isActive = (sec == activeSection);

            GradientDrawable gd = new GradientDrawable();
            gd.setCornerRadius(8f);
            gd.setColor(isActive ? activeBg : inactiveBg);
            gd.setStroke(isActive ? 2 : 1, isActive ? activeBorder : inactiveBorder);
            btn.setBackgroundTintList(null);
            btn.setBackground(gd);
            btn.setTextColor(isActive ? activeText : inactiveText);
            btn.setTypeface(null, isActive ? Typeface.BOLD : Typeface.NORMAL);
        }
    }

    // =========================================================================
    // LEARNING DIALOGS (CHAINED TIME ADDITION: 18'/20' -> 18' + 7' = 25'/20')
    // =========================================================================

    private void showAddLearningMetricDialog(
            LearningCategory category,
            LearningSubcategory subcategory,
            LearningActivityRow activity,
            LearningMetric originalMetric) {

        View dialogView = getLayoutInflater().inflate(R.layout.dialog_add_learning_time, null);

        TextView tvPath = dialogView.findViewById(R.id.tvAddLearningPath);
        TextView tvPreview = dialogView.findViewById(R.id.tvAddLearningPreview);
        Button btnModeTime = dialogView.findViewById(R.id.btnModeTime);
        Button btnModePages = dialogView.findViewById(R.id.btnModePages);
        Button btnModeCount = dialogView.findViewById(R.id.btnModeCount);

        View timeContainer = dialogView.findViewById(R.id.llTimeInputContainer);
        View numContainer = dialogView.findViewById(R.id.llNumberInputContainer);

        EditText etHours = dialogView.findViewById(R.id.etAddHours);
        EditText etMinutes = dialogView.findViewById(R.id.etAddMinutes);
        Button btnAddTimeChunk = dialogView.findViewById(R.id.btnAddTimeChunk);

        EditText etNumVal = dialogView.findViewById(R.id.etAddNumericValue);
        Button btnAddNumChunk = dialogView.findViewById(R.id.btnAddNumericChunk);

        Button btnUndo = dialogView.findViewById(R.id.btnUndoLearningEntry);
        Button btnClear = dialogView.findViewById(R.id.btnClearLearningEntries);

        EditText etTarget = dialogView.findViewById(R.id.etEditMetricTarget);
        EditText etCustomRaw = dialogView.findViewById(R.id.etEditMetricCustomRaw);

        final LearningMetric draft = originalMetric.copyWithData();

        String subTitle = subcategory.getNumber() + (subcategory.getName().isEmpty() ? "" : ". " + subcategory.getName());
        String actTitle = activity.getName().isEmpty() ? "" : " > " + activity.getName();
        tvPath.setText(category.getName() + " > " + subTitle + actTitle);

        etTarget.setText(draft.getTarget());
        if (draft.getCustomText() != null) {
            etCustomRaw.setText(draft.getCustomText());
        }

        final boolean[] isUpdatingFromCode = {false};

        Runnable refreshDialogUi = () -> {
            boolean isTime = (draft.getType() == LearningMetric.MetricType.TIME);
            timeContainer.setVisibility(isTime ? View.VISIBLE : View.GONE);
            numContainer.setVisibility(isTime ? View.GONE : View.VISIBLE);

            int activeBg = Color.parseColor("#26A69A");
            int inactiveBg = Color.parseColor("#E0E0E0");
            styleCompactControlButton(btnModeTime, draft.getType() == LearningMetric.MetricType.TIME ? activeBg : inactiveBg,
                    draft.getType() == LearningMetric.MetricType.TIME ? Color.WHITE : Color.BLACK);
            styleCompactControlButton(btnModePages, draft.getType() == LearningMetric.MetricType.PAGES ? activeBg : inactiveBg,
                    draft.getType() == LearningMetric.MetricType.PAGES ? Color.WHITE : Color.BLACK);
            styleCompactControlButton(btnModeCount, draft.getType() == LearningMetric.MetricType.COUNT ? activeBg : inactiveBg,
                    draft.getType() == LearningMetric.MetricType.COUNT ? Color.WHITE : Color.BLACK);

            String disp = draft.getDisplayText();
            tvPreview.setText(disp.isEmpty() ? "(empty)" : disp);
        };

        refreshDialogUi.run();

        btnModeTime.setOnClickListener(v -> {
            draft.setType(LearningMetric.MetricType.TIME);
            refreshDialogUi.run();
        });
        btnModePages.setOnClickListener(v -> {
            draft.setType(LearningMetric.MetricType.PAGES);
            refreshDialogUi.run();
        });
        btnModeCount.setOnClickListener(v -> {
            draft.setType(LearningMetric.MetricType.COUNT);
            refreshDialogUi.run();
        });

        View.OnClickListener quickTimeListener = v -> {
            int mins = 0;
            int id = v.getId();
            if (id == R.id.btnQuickAdd5m) mins = 5;
            else if (id == R.id.btnQuickAdd10m) mins = 10;
            else if (id == R.id.btnQuickAdd15m) mins = 15;
            else if (id == R.id.btnQuickAdd20m) mins = 20;
            else if (id == R.id.btnQuickAdd30m) mins = 30;
            else if (id == R.id.btnQuickAdd1h) mins = 60;

            if (mins > 0) {
                draft.addEntry(mins);
                isUpdatingFromCode[0] = true;
                etCustomRaw.setText("");
                isUpdatingFromCode[0] = false;
                refreshDialogUi.run();
            }
        };
        dialogView.findViewById(R.id.btnQuickAdd5m).setOnClickListener(quickTimeListener);
        dialogView.findViewById(R.id.btnQuickAdd10m).setOnClickListener(quickTimeListener);
        dialogView.findViewById(R.id.btnQuickAdd15m).setOnClickListener(quickTimeListener);
        dialogView.findViewById(R.id.btnQuickAdd20m).setOnClickListener(quickTimeListener);
        dialogView.findViewById(R.id.btnQuickAdd30m).setOnClickListener(quickTimeListener);
        dialogView.findViewById(R.id.btnQuickAdd1h).setOnClickListener(quickTimeListener);

        Runnable flushPendingTimeInputs = () -> {
            int h = parseSafeInt(etHours.getText().toString());
            int m = parseSafeInt(etMinutes.getText().toString());
            int totalToAdd = h * 60 + m;
            if (totalToAdd > 0) {
                draft.addEntry(totalToAdd);
                etHours.setText("");
                etMinutes.setText("");
                isUpdatingFromCode[0] = true;
                etCustomRaw.setText("");
                isUpdatingFromCode[0] = false;
                refreshDialogUi.run();
            }
        };

        btnAddTimeChunk.setOnClickListener(v -> flushPendingTimeInputs.run());

        View.OnClickListener quickNumListener = v -> {
            int val = 0;
            int id = v.getId();
            if (id == R.id.btnQuickNum1) val = 1;
            else if (id == R.id.btnQuickNum2) val = 2;
            else if (id == R.id.btnQuickNum4) val = 4;
            else if (id == R.id.btnQuickNum10) val = 10;
            if (val > 0) {
                draft.addEntry(val);
                isUpdatingFromCode[0] = true;
                etCustomRaw.setText("");
                isUpdatingFromCode[0] = false;
                refreshDialogUi.run();
            }
        };
        dialogView.findViewById(R.id.btnQuickNum1).setOnClickListener(quickNumListener);
        dialogView.findViewById(R.id.btnQuickNum2).setOnClickListener(quickNumListener);
        dialogView.findViewById(R.id.btnQuickNum4).setOnClickListener(quickNumListener);
        dialogView.findViewById(R.id.btnQuickNum10).setOnClickListener(quickNumListener);

        Runnable flushPendingNumInputs = () -> {
            int val = parseSafeInt(etNumVal.getText().toString());
            if (val > 0) {
                draft.addEntry(val);
                etNumVal.setText("");
                isUpdatingFromCode[0] = true;
                etCustomRaw.setText("");
                isUpdatingFromCode[0] = false;
                refreshDialogUi.run();
            }
        };
        btnAddNumChunk.setOnClickListener(v -> flushPendingNumInputs.run());

        btnUndo.setOnClickListener(v -> {
            draft.undoLastEntry();
            isUpdatingFromCode[0] = true;
            etCustomRaw.setText(draft.getCustomText() != null ? draft.getCustomText() : "");
            isUpdatingFromCode[0] = false;
            refreshDialogUi.run();
        });

        btnClear.setOnClickListener(v -> {
            draft.clearLogged();
            etHours.setText("");
            etMinutes.setText("");
            etNumVal.setText("");
            isUpdatingFromCode[0] = true;
            etCustomRaw.setText("");
            isUpdatingFromCode[0] = false;
            refreshDialogUi.run();
        });

        etTarget.addTextChangedListener(new TextWatcher() {
            @Override public void beforeTextChanged(CharSequence s, int start, int count, int after) {}
            @Override public void onTextChanged(CharSequence s, int start, int before, int count) {
                draft.setTarget(s.toString());
                refreshDialogUi.run();
            }
            @Override public void afterTextChanged(Editable s) {}
        });

        etCustomRaw.addTextChangedListener(new TextWatcher() {
            @Override public void beforeTextChanged(CharSequence s, int start, int count, int after) {}
            @Override public void onTextChanged(CharSequence s, int start, int before, int count) {
                if (isUpdatingFromCode[0]) return;
                draft.setCustomText(s.toString());
                refreshDialogUi.run();
            }
            @Override public void afterTextChanged(Editable s) {}
        });

        AlertDialog dialog = new AlertDialog.Builder(this)
                .setTitle("Add Time / Progress")
                .setView(dialogView)
                .setPositiveButton("Save", (d, w) -> {
                    if (draft.getType() == LearningMetric.MetricType.TIME) {
                        flushPendingTimeInputs.run();
                    } else {
                        flushPendingNumInputs.run();
                    }

                    originalMetric.setType(draft.getType());
                    originalMetric.setTarget(draft.getTarget());
                    originalMetric.getEntries().clear();
                    originalMetric.getEntries().addAll(draft.getEntries());
                    originalMetric.setCustomText(draft.getCustomText());

                    onLearningTableMutated();
                })
                .setNegativeButton("Cancel", null)
                .create();

        dialog.show();
        ThemeHelper.styleAlertDialog(dialog);
        int primaryText = AppSettings.getAppColorByKey(this, AppColorConfig.KEY_PRIMARY_TEXT);
        int secondaryText = AppSettings.getAppColorByKey(this, AppColorConfig.KEY_SECONDARY_TEXT);
        int accent = AppSettings.getAppColorByKey(this, AppColorConfig.KEY_ACCENT);
        tvPath.setTextColor(primaryText);
        ((TextView) dialogView.findViewById(R.id.tvAddLearningModeLabel)).setTextColor(primaryText);
        ((TextView) dialogView.findViewById(R.id.tvQuickTimeLabel)).setTextColor(secondaryText);
        ThemeHelper.applyEditTextColors(etHours, primaryText, secondaryText, accent);
        ThemeHelper.applyEditTextColors(etMinutes, primaryText, secondaryText, accent);
        ThemeHelper.applyEditTextColors(etNumVal, primaryText, secondaryText, accent);
        ThemeHelper.applyEditTextColors(etTarget, primaryText, secondaryText, accent);
        ThemeHelper.applyEditTextColors(etCustomRaw, primaryText, secondaryText, accent);
    }

    private void showLearningSubcategoryActionsDialog(LearningCategory category, LearningSubcategory subcategory) {
        String[] options = new String[]{
                "Add activity row to " + subcategory.getName(),
                subcategory.isChecked() ? "Unmark Done" : "Mark Topic Done {{u2713}}",
                "Clear logged values in this topic",
                "Delete this topic"
        };

        AlertDialog dialog = new AlertDialog.Builder(this)
                .setTitle(category.getName() + " > " + subcategory.getNumber() + ". " + subcategory.getName())
                .setItems(options, (d, which) -> {
                    if (which == 0) {
                        showAddLearningActivityDialog(category, subcategory);
                    } else if (which == 1) {
                        subcategory.setChecked(!subcategory.isChecked());
                        onLearningTableMutated();
                    } else if (which == 2) {
                        for (LearningActivityRow act : subcategory.getActivities()) {
                            for (LearningMetric m : act.getMetrics()) {
                                m.clearLogged();
                            }
                        }
                        subcategory.setChecked(false);
                        onLearningTableMutated();
                    } else if (which == 3) {
                        category.getSubcategories().remove(subcategory);
                        onLearningTableMutated();
                    }
                })
                .setNegativeButton("Close", null)
                .create();
        dialog.show();
        ThemeHelper.styleAlertDialog(dialog);
    }

    private void showAddLearningActivityDialog(@Nullable LearningCategory presetCategory, @Nullable LearningSubcategory presetSub) {
        if (currentLearningTable.getCategories().isEmpty()) return;

        View view = getLayoutInflater().inflate(R.layout.dialog_add_learning_item, null);
        Spinner spCat = view.findViewById(R.id.spAddLearningCategory);
        Spinner spSub = view.findViewById(R.id.spAddLearningSubcategory);
        EditText etActName = view.findViewById(R.id.etAddLearningActivityName);
        EditText etTarget = view.findViewById(R.id.etAddLearningTarget);

        List<LearningCategory> cats = currentLearningTable.getCategories();
        List<String> catNames = new ArrayList<>();
        int presetCatIdx = 0;
        for (int i = 0; i < cats.size(); i++) {
            catNames.add(cats.get(i).getName());
            if (presetCategory != null && cats.get(i) == presetCategory) {
                presetCatIdx = i;
            }
        }
        ArrayAdapter<String> catAdapter = new ArrayAdapter<>(this, android.R.layout.simple_spinner_item, catNames);
        catAdapter.setDropDownViewResource(android.R.layout.simple_spinner_dropdown_item);
        spCat.setAdapter(catAdapter);
        spCat.setSelection(presetCatIdx);

        final List<LearningSubcategory> currentSubs = new ArrayList<>();
        spCat.setOnItemSelectedListener(new AdapterView.OnItemSelectedListener() {
            @Override
            public void onItemSelected(AdapterView<?> parent, View v, int position, long id) {
                currentSubs.clear();
                currentSubs.addAll(cats.get(position).getSubcategories());
                List<String> subNames = new ArrayList<>();
                int subIdx = 0;
                for (int i = 0; i < currentSubs.size(); i++) {
                    LearningSubcategory s = currentSubs.get(i);
                    subNames.add(s.getNumber() + ". " + s.getName());
                    if (presetSub != null && s == presetSub) {
                        subIdx = i;
                    }
                }
                ArrayAdapter<String> subAdapter = new ArrayAdapter<>(
                        DailyStatsActivity.this, android.R.layout.simple_spinner_item, subNames);
                subAdapter.setDropDownViewResource(android.R.layout.simple_spinner_dropdown_item);
                spSub.setAdapter(subAdapter);
                if (!subNames.isEmpty()) spSub.setSelection(subIdx);
            }
            @Override public void onNothingSelected(AdapterView<?> parent) {}
        });

        AlertDialog dialog = new AlertDialog.Builder(this)
                .setView(view)
                .setPositiveButton("Add", (d, w) -> {
                    String actName = etActName.getText().toString().trim();
                    String target = etTarget.getText().toString().trim();
                    if (actName.isEmpty()) {
                        Toast.makeText(this, "Enter activity name", Toast.LENGTH_SHORT).show();
                        return;
                    }
                    int subPos = spSub.getSelectedItemPosition();
                    if (subPos >= 0 && subPos < currentSubs.size()) {
                        LearningMetric.MetricType mType = LearningMetric.MetricType.TIME;
                        if (target.toLowerCase(Locale.ROOT).contains("str")) {
                            mType = LearningMetric.MetricType.PAGES;
                        } else if (!target.isEmpty() && !target.contains("'") && !target.contains("\"")) {
                            mType = LearningMetric.MetricType.COUNT;
                        }
                        LearningActivityRow newRow = new LearningActivityRow(
                                actName, null, Collections.singletonList(new LearningMetric(mType, target)));
                        currentSubs.get(subPos).getActivities().add(newRow);
                        onLearningTableMutated();
                    }
                })
                .setNegativeButton("Cancel", null)
                .create();
        dialog.show();
        ThemeHelper.styleAlertDialog(dialog);
        int primaryText = AppSettings.getAppColorByKey(this, AppColorConfig.KEY_PRIMARY_TEXT);
        int secondaryText = AppSettings.getAppColorByKey(this, AppColorConfig.KEY_SECONDARY_TEXT);
        int accent = AppSettings.getAppColorByKey(this, AppColorConfig.KEY_ACCENT);
        ThemeHelper.applyEditTextColors(etActName, primaryText, secondaryText, accent);
        ThemeHelper.applyEditTextColors(etTarget, primaryText, secondaryText, accent);
    }

    private void showLearningSumaBreakdownDialog() {
        StringBuilder sb = new StringBuilder();
        int totalMins = currentLearningTable.getTotalMinutes();
        int totalPages = currentLearningTable.getTotalPages();

        sb.append("Total Learning Time: ")
          .append(totalMins > 0 ? StatsDurationParser.formatMinutes(totalMins) : "0'")
          .append(" / 3\"\n");
        if (totalPages > 0) {
            sb.append("Total Book Pages: ").append(totalPages).append(" str.\n");
        }
        sb.append("\nBy Category:\n");

        boolean any = false;
        for (LearningCategory cat : currentLearningTable.getCategories()) {
            int cMins = cat.getTotalMinutes();
            int cPages = cat.getTotalPages();
            if (cMins > 0 || cPages > 0) {
                any = true;
                sb.append("{{u2022}} ").append(cat.getName()).append(": ");
                if (cMins > 0) sb.append(StatsDurationParser.formatMinutes(cMins));
                if (cPages > 0) {
                    if (cMins > 0) sb.append(" | ");
                    sb.append(cPages).append(" str.");
                }
                sb.append("\n");
            }
        }
        if (!any) {
            sb.append("(No time or pages logged yet today)");
        }

        AlertDialog dialog = new AlertDialog.Builder(this)
                .setTitle("Suma - " + currentSqlDate)
                .setMessage(sb.toString())
                .setPositiveButton("OK", null)
                .create();
        dialog.show();
        ThemeHelper.styleAlertDialog(dialog);
    }

    private void showEditLearningCommentDialog() {
        EditText et = new EditText(this);
        et.setMinLines(3);
        et.setHint("Write comment...");
        et.setText(currentLearningTable.getComment());
        int pad = Math.round(16 * getResources().getDisplayMetrics().density);
        et.setPadding(pad, pad, pad, pad);

        AlertDialog dialog = new AlertDialog.Builder(this)
                .setTitle("Komentarz (" + currentSqlDate + ")")
                .setView(et)
                .setPositiveButton("Save", (d, w) -> {
                    currentLearningTable.setComment(et.getText().toString().trim());
                    onLearningTableMutated();
                })
                .setNegativeButton("Cancel", null)
                .create();
        dialog.show();
        ThemeHelper.styleAlertDialog(dialog);
        ThemeHelper.applyEditTextColors(
                et,
                AppSettings.getAppColorByKey(this, AppColorConfig.KEY_PRIMARY_TEXT),
                AppSettings.getAppColorByKey(this, AppColorConfig.KEY_SECONDARY_TEXT),
                AppSettings.getAppColorByKey(this, AppColorConfig.KEY_ACCENT)
        );
    }

    private int parseSafeInt(String s) {
        if (s == null || s.trim().isEmpty()) return 0;
        try {
            return Integer.parseInt(s.trim());
        } catch (NumberFormatException e) {
            return 0;
        }
    }

    // =========================================================================
    // CHECKLIST ITEM DIALOGS (GENERAL STATS, READING BOOKS, HOBBY, GAMING)
    // =========================================================================

    private void showItemContextMenu(View anchor, int position, DailyStatItem item) {
        PopupMenu popup = new PopupMenu(this, anchor);
        popup.getMenu().add(0, 1, 0, "Edit item");
        popup.getMenu().add(0, 2, 1, item.isChecked() ? "Uncheck" : "Mark as Done {{u2713}}");
        popup.getMenu().add(0, 3, 2, "Insert new item above");
        popup.getMenu().add(0, 4, 3, "Insert new item below");
        popup.getMenu().add(0, 5, 4, "Move up");
        popup.getMenu().add(0, 6, 5, "Move down");
        popup.getMenu().add(0, 7, 6, "Delete item");

        popup.setOnMenuItemClickListener(menuItem -> {
            switch (menuItem.getItemId()) {
                case 1:
                    showEditItemDialog(position, item, false);
                    return true;
                case 2:
                    item.setChecked(!item.isChecked());
                    onListMutated();
                    adapter.notifyItemChanged(position);
                    return true;
                case 3:
                    showEditItemDialog(position, null, true);
                    return true;
                case 4:
                    showEditItemDialog(position + 1, null, true);
                    return true;
                case 5:
                    if (position > 0) {
                        Collections.swap(currentItems, position, position - 1);
                        onListMutated();
                        adapter.notifyDataSetChanged();
                    }
                    return true;
                case 6:
                    if (position < currentItems.size() - 1) {
                        Collections.swap(currentItems, position, position + 1);
                        onListMutated();
                        adapter.notifyDataSetChanged();
                    }
                    return true;
                case 7:
                    confirmDeleteItem(position);
                    return true;
                default:
                    return false;
            }
        });
        popup.show();
    }

    private void confirmDeleteItem(int position) {
        if (position < 0 || position >= currentItems.size()) return;
        AlertDialog dialog = new AlertDialog.Builder(this)
                .setTitle("Delete item")
                .setMessage("Remove this item from " + activeSection.getDisplayName() + "?")
                .setPositiveButton("Delete", (d, w) -> {
                    currentItems.remove(position);
                    onListMutated();
                    adapter.notifyDataSetChanged();
                })
                .setNegativeButton("Cancel", null)
                .create();
        dialog.show();
        ThemeHelper.styleAlertDialog(dialog);
    }

    private void showEditItemDialog(int targetIndex, @Nullable DailyStatItem existingItem, boolean isInsertMode) {
        View dialogView = getLayoutInflater().inflate(R.layout.dialog_edit_daily_stat_item, null);

        TextView tvTitle = dialogView.findViewById(R.id.tvEditDailyItemTitle);
        EditText etText = dialogView.findViewById(R.id.etEditDailyItemText);
        CheckBox cbChecked = dialogView.findViewById(R.id.cbEditDailyItemChecked);

        tvTitle.setText(isInsertMode
                ? "Add item (" + activeSection.getDisplayName() + ")"
                : "Edit item (" + activeSection.getDisplayName() + ")");

        if (existingItem != null) {
            etText.setText(existingItem.getText());
            etText.setSelection(etText.getText().length());
            cbChecked.setChecked(existingItem.isChecked());
        } else {
            cbChecked.setChecked(false);
        }

        setupQuickChip(dialogView.findViewById(R.id.chipInsertArrow), etText, "-> ");
        setupQuickChip(dialogView.findViewById(R.id.chipInsertHour), etText, "\"");
        setupQuickChip(dialogView.findViewById(R.id.chipInsertMin), etText, "'");
        setupQuickChip(dialogView.findViewById(R.id.chipInsert20m), etText, "-> /20'");
        setupQuickChip(dialogView.findViewById(R.id.chipInsert4p), etText, "-> /4 str.");
        setupQuickChip(dialogView.findViewById(R.id.chipInsert10), etText, "-> /10");
        setupQuickChip(dialogView.findViewById(R.id.chipInsertSep), etText, "--------------------------------------------------------------------");

        AlertDialog dialog = new AlertDialog.Builder(this)
                .setView(dialogView)
                .setPositiveButton("Save", (d, w) -> {
                    String updatedText = etText.getText().toString();
                    if (updatedText.trim().isEmpty()) {
                        Toast.makeText(this, "Text cannot be empty", Toast.LENGTH_SHORT).show();
                        return;
                    }
                    boolean checked = cbChecked.isChecked();
                    if (isInsertMode) {
                        DailyStatItem newItem = new DailyStatItem(updatedText, checked);
                        if (targetIndex >= 0 && targetIndex <= currentItems.size()) {
                            currentItems.add(targetIndex, newItem);
                        } else {
                            currentItems.add(newItem);
                        }
                    } else if (existingItem != null) {
                        existingItem.setText(updatedText);
                        existingItem.setChecked(checked);
                    }
                    onListMutated();
                    adapter.notifyDataSetChanged();
                })
                .setNegativeButton("Cancel", null)
                .create();

        if (!isInsertMode && existingItem != null && targetIndex >= 0) {
            dialog.setButton(AlertDialog.BUTTON_NEUTRAL, "Delete", (d, w) -> confirmDeleteItem(targetIndex));
        }

        dialog.show();
        ThemeHelper.styleAlertDialog(dialog);
        ThemeHelper.applyEditTextColors(
                etText,
                AppSettings.getAppColorByKey(this, AppColorConfig.KEY_PRIMARY_TEXT),
                AppSettings.getAppColorByKey(this, AppColorConfig.KEY_SECONDARY_TEXT),
                AppSettings.getAppColorByKey(this, AppColorConfig.KEY_ACCENT)
        );
        tvTitle.setTextColor(AppSettings.getAppColorByKey(this, AppColorConfig.KEY_PRIMARY_TEXT));
        cbChecked.setTextColor(AppSettings.getAppColorByKey(this, AppColorConfig.KEY_PRIMARY_TEXT));
    }

    private void setupQuickChip(Button chip, EditText target, String insertValue) {
        if (chip == null) return;
        chip.setOnClickListener(v -> {
            int start = Math.max(target.getSelectionStart(), 0);
            int end = Math.max(target.getSelectionEnd(), 0);
            target.getText().replace(Math.min(start, end), Math.max(start, end), insertValue);
        });
    }

    // =========================================================================
    // TOOLBAR MENU & CROSS-SECTION ACTIONS
    // =========================================================================

    private void showToolbarPopupMenu(View anchor) {
        PopupMenu menu = new PopupMenu(this, anchor);
        menu.getMenu().add(0, 1, 0, "Sync General stats from sections");
        menu.getMenu().add(0, 2, 1, "Copy section from previous day");
        if (activeSection != DailyStatSection.LEARNING) {
            menu.getMenu().add(0, 3, 2, "Import ColorNote .txt / Paste");
            menu.getMenu().add(0, 4, 3, "Copy list as ColorNote .txt");
        } else {
            menu.getMenu().add(0, 4, 3, "Copy Learning summary as text");
        }
        menu.getMenu().add(0, 5, 4, "Save current as template");
        menu.getMenu().add(0, 6, 5, "Reset day to template");
        menu.getMenu().add(0, 7, 6, "Reset custom template to original");
        menu.getMenu().add(0, 8, 7, activeSection == DailyStatSection.LEARNING
                ? "Clear all logged entries"
                : "Uncheck all items");
        menu.getMenu().add(0, 9, 8, "UI Style (Dark / Excel / App Theme)");

        menu.setOnMenuItemClickListener(item -> {
            switch (item.getItemId()) {
                case 1:
                    showSyncGeneralStatsDialog();
                    return true;
                case 2:
                    copyFromPreviousDay();
                    return true;
                case 3:
                    showImportColorNoteDialog();
                    return true;
                case 4:
                    copySectionToClipboard();
                    return true;
                case 5:
                    saveCurrentAsTemplate();
                    return true;
                case 6:
                    confirmResetDay();
                    return true;
                case 7:
                    if (activeSection == DailyStatSection.LEARNING) {
                        LearningExcelStorage.resetCustomTemplateToDefault(this);
                    } else {
                        DailyStatsStorage.resetCustomTemplateToDefault(this, activeSection);
                    }
                    Toast.makeText(this, "Custom template cleared; original restored", Toast.LENGTH_SHORT).show();
                    return true;
                case 8:
                    clearOrUncheckSection();
                    return true;
                case 9:
                    showStylePickerDialog();
                    return true;
                default:
                    return false;
            }
        });
        menu.show();
    }

    private void showStylePickerDialog() {
        String[] modes = new String[]{
                "Dark ColorNote Style (Default)",
                "Excel Table Colors (Learning)",
                "App Theme Colors"
        };
        int current = DailyStatsStorage.getUiStyleMode(this);
        AlertDialog dialog = new AlertDialog.Builder(this)
                .setTitle("Choose Daily stats style")
                .setSingleChoiceItems(modes, current, (d, which) -> {
                    DailyStatsStorage.setUiStyleMode(this, which);
                    applyStyle();
                    d.dismiss();
                })
                .setNegativeButton("Cancel", null)
                .create();
        dialog.show();
        ThemeHelper.styleAlertDialog(dialog);
    }

    private void clearOrUncheckSection() {
        if (activeSection == DailyStatSection.LEARNING) {
            for (LearningCategory cat : currentLearningTable.getCategories()) {
                for (LearningSubcategory sub : cat.getSubcategories()) {
                    sub.setChecked(false);
                    for (LearningActivityRow act : sub.getActivities()) {
                        for (LearningMetric m : act.getMetrics()) {
                            m.clearLogged();
                        }
                    }
                }
            }
            currentLearningTable.setComment("");
            onLearningTableMutated();
        } else {
            for (DailyStatItem s : currentItems) {
                s.setChecked(false);
            }
            onListMutated();
            adapter.notifyDataSetChanged();
        }
    }

    private void copyFromPreviousDay() {
        String prevDate = MyDate.getPreviousDayDateSQLFriendlyFormat(currentSqlDate);
        if (activeSection == DailyStatSection.LEARNING) {
            if (!LearningExcelStorage.hasSavedDay(this, prevDate)) {
                Toast.makeText(this, "No saved Learning data on " + prevDate, Toast.LENGTH_SHORT).show();
                return;
            }
            currentLearningTable = LearningExcelStorage.loadTable(this, prevDate).copyWithData();
            onLearningTableMutated();
            learningAdapter.setTable(currentLearningTable, currentSqlDate);
            Toast.makeText(this, "Copied Learning from " + prevDate, Toast.LENGTH_SHORT).show();
            return;
        }

        if (!DailyStatsStorage.hasSavedDay(this, prevDate, activeSection)) {
            Toast.makeText(this, "No saved data on " + prevDate + " for " + activeSection.getDisplayName(), Toast.LENGTH_SHORT).show();
            return;
        }
        List<DailyStatItem> prevItems = DailyStatsStorage.loadItems(this, prevDate, activeSection);
        String shortDate = DailyStatsTemplateProvider.formatSqlDateToShort(currentSqlDate);
        List<DailyStatItem> cloned = new ArrayList<>();
        for (DailyStatItem item : prevItems) {
            String txt = item.getText().replaceFirst(
                    "^(----------\\s+)\\d{2}\\.\\d{2}\\.\\d{2}\\s*$",
                    "$1" + shortDate
            );
            cloned.add(new DailyStatItem(txt, item.isChecked()));
        }
        currentItems = cloned;
        onListMutated();
        adapter.setItems(currentItems);
        Toast.makeText(this, "Copied from " + prevDate, Toast.LENGTH_SHORT).show();
    }

    private void copySectionToClipboard() {
        String exported = (activeSection == DailyStatSection.LEARNING)
                ? LearningExcelStorage.exportReadableText(currentSqlDate, currentLearningTable)
                : ColorNoteParser.export(currentItems);
        ClipboardManager clipboard = (ClipboardManager) getSystemService(Context.CLIPBOARD_SERVICE);
        if (clipboard != null) {
            clipboard.setPrimaryClip(ClipData.newPlainText(activeSection.getDisplayName(), exported));
            Toast.makeText(this, "Copied to clipboard!", Toast.LENGTH_SHORT).show();
        }
    }

    private void saveCurrentAsTemplate() {
        if (activeSection == DailyStatSection.LEARNING) {
            LearningExcelStorage.saveAsTemplate(this, currentLearningTable);
        } else {
            DailyStatsStorage.saveAsTemplate(this, activeSection, currentItems);
        }
        Toast.makeText(this, activeSection.getDisplayName() + " saved as default template for new days!", Toast.LENGTH_SHORT).show();
    }

    private void confirmResetDay() {
        AlertDialog dialog = new AlertDialog.Builder(this)
                .setTitle("Reset " + activeSection.getDisplayName())
                .setMessage("Reset " + currentSqlDate + " back to template? Your edits for this day will be cleared.")
                .setPositiveButton("Reset", (d, w) -> {
                    if (activeSection == DailyStatSection.LEARNING) {
                        currentLearningTable = LearningExcelStorage.resetDayToTemplate(this, currentSqlDate);
                        learningAdapter.setTable(currentLearningTable, currentSqlDate);
                    } else {
                        currentItems = DailyStatsStorage.resetDayToTemplate(this, currentSqlDate, activeSection);
                        adapter.setItems(currentItems);
                    }
                    updateHeaderAndSectionButtons();
                    Toast.makeText(this, "Reset to template", Toast.LENGTH_SHORT).show();
                })
                .setNegativeButton("Cancel", null)
                .create();
        dialog.show();
        ThemeHelper.styleAlertDialog(dialog);
    }

    private void showImportColorNoteDialog() {
        View view = getLayoutInflater().inflate(R.layout.dialog_import_colornote, null);
        EditText etImport = view.findViewById(R.id.etImportColorNoteText);
        Button btnPickFile = view.findViewById(R.id.btnPickColorNoteFile);
        pendingImportEditText = etImport;

        btnPickFile.setOnClickListener(v -> openTxtLauncher.launch(new String[]{"text/plain", "*/*"}));

        AlertDialog dialog = new AlertDialog.Builder(this)
                .setTitle("Import into " + activeSection.getDisplayName())
                .setView(view)
                .setPositiveButton("Import", (d, w) -> {
                    String raw = etImport.getText().toString();
                    List<DailyStatItem> parsed = ColorNoteParser.parse(raw);
                    if (parsed.isEmpty()) {
                        Toast.makeText(this, "No checklist items found", Toast.LENGTH_SHORT).show();
                        return;
                    }
                    currentItems = parsed;
                    onListMutated();
                    adapter.setItems(currentItems);
                    Toast.makeText(this, "Imported " + parsed.size() + " items!", Toast.LENGTH_SHORT).show();
                })
                .setNegativeButton("Cancel", null)
                .setOnDismissListener(d -> pendingImportEditText = null)
                .create();
        dialog.show();
        ThemeHelper.styleAlertDialog(dialog);
        ThemeHelper.applyEditTextColors(
                etImport,
                AppSettings.getAppColorByKey(this, AppColorConfig.KEY_PRIMARY_TEXT),
                AppSettings.getAppColorByKey(this, AppColorConfig.KEY_SECONDARY_TEXT),
                AppSettings.getAppColorByKey(this, AppColorConfig.KEY_ACCENT)
        );
    }

    private void handlePickedTxtUri(@Nullable Uri uri) {
        if (uri == null || pendingImportEditText == null) return;
        try (InputStream is = getContentResolver().openInputStream(uri);
             BufferedReader reader = new BufferedReader(new InputStreamReader(is, StandardCharsets.UTF_8))) {
            StringBuilder sb = new StringBuilder();
            String line;
            while ((line = reader.readLine()) != null) {
                sb.append(line).append("\n");
            }
            String content = sb.toString();
            if (content.startsWith("\uFEFF")) {
                content = content.substring(1);
            }
            pendingImportEditText.setText(content);
            Toast.makeText(this, "File loaded! Tap Import to apply.", Toast.LENGTH_SHORT).show();
        } catch (Exception e) {
            Toast.makeText(this, "Failed to read file: " + e.getMessage(), Toast.LENGTH_SHORT).show();
        }
    }

    private void recalculateCurrentSectionHeader() {
        if (activeSection == DailyStatSection.READING_BOOKS) {
            int pages = StatsDurationParser.sumReadingBooksPages(currentItems);
            boolean updated = false;
            for (DailyStatItem item : currentItems) {
                if (item.getText().trim().startsWith("{{u0141}}{{u0105}}czna ilo{{u015B}}{{u0107}} stron:")) {
                    item.setText("{{u0141}}{{u0105}}czna ilo{{u015B}}{{u0107}} stron:\n-> " + (pages > 0 ? pages : "") + "/20");
                    updated = true;
                    break;
                }
            }
            if (updated) {
                onListMutated();
                adapter.notifyDataSetChanged();
                Toast.makeText(this, "Reading total: " + pages + "/20 str.", Toast.LENGTH_SHORT).show();
            }
        } else {
            int mins = StatsDurationParser.sumItemsMinutes(activeSection, currentItems);
            String formatted = mins > 0 ? StatsDurationParser.formatMinutes(mins) : "";
            boolean updated = false;
            for (DailyStatItem item : currentItems) {
                if (item.getText().trim().startsWith("{{u0141}}{{u0105}}czny czas:")) {
                    if (activeSection == DailyStatSection.HOBBY) {
                        item.setText("{{u0141}}{{u0105}}czny czas:\n-> " + formatted + "/20'");
                    } else {
                        item.setText("{{u0141}}{{u0105}}czny czas:\n-> " + formatted);
                    }
                    updated = true;
                    break;
                }
            }
            if (updated) {
                onListMutated();
                adapter.notifyDataSetChanged();
                Toast.makeText(this, "Section total: " + (formatted.isEmpty() ? "0'" : formatted), Toast.LENGTH_SHORT).show();
            }
        }
    }

    private void showSyncGeneralStatsDialog() {
        LearningExcelTable learningTable = (activeSection == DailyStatSection.LEARNING)
                ? currentLearningTable : LearningExcelStorage.loadTable(this, currentSqlDate);
        List<DailyStatItem> readingItems = (activeSection == DailyStatSection.READING_BOOKS)
                ? currentItems : DailyStatsStorage.loadItems(this, currentSqlDate, DailyStatSection.READING_BOOKS);
        List<DailyStatItem> hobbyItems = (activeSection == DailyStatSection.HOBBY)
                ? currentItems : DailyStatsStorage.loadItems(this, currentSqlDate, DailyStatSection.HOBBY);
        List<DailyStatItem> gamingItems = (activeSection == DailyStatSection.GAMING)
                ? currentItems : DailyStatsStorage.loadItems(this, currentSqlDate, DailyStatSection.GAMING);

        int learnMins = learningTable.getTotalMinutes();
        int hobbyMins = StatsDurationParser.extractSectionTotalMinutes(DailyStatSection.HOBBY, hobbyItems);
        int gamingMins = StatsDurationParser.extractSectionTotalMinutes(DailyStatSection.GAMING, gamingItems);
        int pages = StatsDurationParser.extractReadingTotalPages(readingItems);

        int diffMins = learnMins - gamingMins;
        String learnStr = learnMins > 0 ? StatsDurationParser.formatMinutes(learnMins) : "";
        String hobbyStr = hobbyMins > 0 ? StatsDurationParser.formatMinutes(hobbyMins) : "";
        String gamingStr = gamingMins > 0 ? StatsDurationParser.formatMinutes(gamingMins) : "";
        String pagesStr = pages > 0 ? String.valueOf(pages) : "";
        String diffStr = (learnMins > 0 || gamingMins > 0) ? StatsDurationParser.formatSignedMinutes(diffMins) : "";

        String previewMsg = "Calculated from your 4 sections for " + currentSqlDate + ":\n\n"
                + "{{u2022}} Czas nauki: " + (learnStr.isEmpty() ? "-" : learnStr) + "\n"
                + "{{u2022}} Czas hobby: " + (hobbyStr.isEmpty() ? "-" : hobbyStr) + "\n"
                + "{{u2022}} Przeczytane strony: " + (pagesStr.isEmpty() ? "0" : pagesStr + " str.") + "\n"
                + "{{u2022}} Czas grania: " + (gamingStr.isEmpty() ? "-" : gamingStr) + "\n"
                + "{{u2022}} Nauka - Granie (R{{u00F3}}{{u017C}}nica): " + (diffStr.isEmpty() ? "-" : diffStr) + "\n\n"
                + "Update General stats summary & matching Learning topics?";

        AlertDialog dialog = new AlertDialog.Builder(this)
                .setTitle("Sync General stats")
                .setMessage(previewMsg)
                .setPositiveButton("Apply", (d, w) -> {
                    if (activeSection != DailyStatSection.GENERAL_STATS) {
                        activeSection = DailyStatSection.GENERAL_STATS;
                        learningRecyclerView.setVisibility(View.GONE);
                        recyclerView.setVisibility(View.VISIBLE);
                        currentItems = DailyStatsStorage.loadItems(this, currentSqlDate, DailyStatSection.GENERAL_STATS);
                    }
                    applySyncedValuesToGeneralStats(
                            learningTable, hobbyMins, pages,
                            learnStr, hobbyStr, pagesStr, gamingStr, diffStr
                    );
                    onListMutated();
                    adapter.setItems(currentItems);
                    Toast.makeText(this, "General stats updated!", Toast.LENGTH_SHORT).show();
                })
                .setNegativeButton("Cancel", null)
                .create();
        dialog.show();
        ThemeHelper.styleAlertDialog(dialog);
    }

    private void applySyncedValuesToGeneralStats(
            LearningExcelTable learningTable,
            int hobbyMins, int pages,
            String learnStr, String hobbyStr, String pagesStr, String gamingStr, String diffStr) {

        for (DailyStatItem item : currentItems) {
            String txt = item.getText().trim();
            if (txt.startsWith("Czas nauki:")) {
                item.setText("Czas nauki:\n-> " + learnStr
                        + "\nCzas hobby:\n-> " + hobbyStr
                        + "\nIlo{{u015B}}{{u0107}} przeczytanych stron:\n-> " + pagesStr
                        + "\nCzas grania:\n-> " + gamingStr);
            } else if (txt.startsWith("Nauka - Granie:")) {
                item.setText("Nauka - Granie:\n-> " + learnStr
                        + "\n-> " + gamingStr
                        + "\n\nR{{u00F3}}{{u017C}}nica:\n-> " + diffStr);
            } else if (txt.startsWith("1. Czytanie ksi{{u0105}}{{u017C}}ek")) {
                item.setText("1. Czytanie ksi{{u0105}}{{u017C}}ek -> " + pagesStr + "/20str");
                if (pages >= 20) item.setChecked(true);
            } else if (txt.startsWith("2. Hobby")) {
                item.setText("2. Hobby -> " + hobbyStr + "/20'");
                if (hobbyMins >= 20) item.setChecked(true);
            }
        }

        int currentCatNum = -1;
        for (DailyStatItem item : currentItems) {
            String txt = item.getText().trim();
            if (txt.matches("^\\d+\\s*-{4,}.*")) {
                try {
                    currentCatNum = Integer.parseInt(txt.split("\\s+")[0]);
                } catch (Exception ignored) {}
                continue;
            }
            if (currentCatNum <= 0 || item.isPureSeparatorLine()) continue;

            LearningCategory cat = null;
            for (LearningCategory c : learningTable.getCategories()) {
                if (c.getNumber() == currentCatNum) {
                    cat = c;
                    break;
                }
            }
            if (cat == null) continue;

            String firstLine = txt.split("\n")[0].trim();
            for (LearningSubcategory sub : cat.getSubcategories()) {
                if (firstLine.startsWith(sub.getNumber() + ".")) {
                    int subMins = sub.getTotalMinutes();
                    int subPages = sub.getTotalPages();
                    if (subMins > 0 || subPages > 0) {
                        String[] lines = item.getText().split("\n", -1);
                        for (int li = 0; li < lines.length; li++) {
                            if (lines[li].contains("/20'") && subMins > 0) {
                                lines[li] = "-> " + StatsDurationParser.formatMinutes(subMins) + "/20'";
                            } else if ((lines[li].contains("/4 str") || lines[li].contains("/4str")) && subPages > 0) {
                                lines[li] = "-> " + subPages + "/4str.";
                            }
                        }
                        item.setText(String.join("\n", lines));
                        if (subMins >= 20) item.setChecked(true);
                    }
                    break;
                }
            }
        }

        updateGeneralStatsCounters(false);
    }

    private void updateGeneralStatsCounters(boolean onlyIfMatchingItemsExist) {
        int ogolneIdx = -1;
        int naukaIdx = -1;
        for (int i = 0; i < currentItems.size(); i++) {
            String t = currentItems.get(i).getText().trim();
            if (t.startsWith("Og{{u00F3}}lne\n") || t.equals("Og{{u00F3}}lne")) {
                ogolneIdx = i;
            } else if (t.startsWith("Nauka\n") || t.equals("Nauka")) {
                naukaIdx = i;
            }
        }

        if (ogolneIdx >= 0) {
            int ogolneTotal = 0;
            int ogolneChecked = 0;
            for (int i = ogolneIdx + 1; i < currentItems.size(); i++) {
                DailyStatItem it = currentItems.get(i);
                if (it.isPureSeparatorLine() || i == naukaIdx) break;
                ogolneTotal++;
                if (it.isChecked()) ogolneChecked++;
            }
            if (!onlyIfMatchingItemsExist || ogolneTotal > 0) {
                currentItems.get(ogolneIdx).setText("Og{{u00F3}}lne\n- - -> " + ogolneChecked + "/" + ogolneTotal);
            }
        }

        if (naukaIdx >= 0) {
            int naukaTotal = 0;
            int naukaChecked = 0;
            for (int i = naukaIdx + 1; i < currentItems.size(); i++) {
                DailyStatItem it = currentItems.get(i);
                if (it.isPureSeparatorLine() || it.isCategoryDividerLine()) continue;
                naukaTotal++;
                if (it.isChecked()) naukaChecked++;
            }
            if (!onlyIfMatchingItemsExist || naukaTotal > 0) {
                currentItems.get(naukaIdx).setText("Nauka\n- - -> " + naukaChecked + "/" + naukaTotal);
            }
        }
    }
}
'@

Write-Host ""
Write-Host "=================================================================" -ForegroundColor Cyan
Write-Host " Dark ColorNote Learning style applied cleanly!                  " -ForegroundColor Cyan
Write-Host "=================================================================" -ForegroundColor Cyan
Write-Host "Next step:" -ForegroundColor Yellow
Write-Host "  cd ..\.." -ForegroundColor White
Write-Host "  .\gradlew.bat testDebugUnitTest assembleDebug" -ForegroundColor White