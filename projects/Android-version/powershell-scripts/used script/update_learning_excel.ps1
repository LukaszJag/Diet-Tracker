# ==============================================================================
# update_learning_excel.ps1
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

$DailyStatsStoragePath = Join-MultiPath $AppRoot @("src", "main", "java", "com", "lukaszjag", "diet_tracker_android", "tools", "daily_stats_tools", "DailyStatsStorage.java")
if (-not (Test-Path $DailyStatsStoragePath)) {
    throw "Base Daily stats files were not found ($DailyStatsStoragePath). Please run install_daily_stats.ps1 first."
}

Write-Host "Using App Root: $AppRoot" -ForegroundColor Cyan

$LearningPkgDir = Join-MultiPath $AppRoot @("src", "main", "java", "com", "lukaszjag", "diet_tracker_android", "tools", "daily_stats_tools", "learning")
$GuiPkgDir      = Join-MultiPath $AppRoot @("src", "main", "java", "com", "lukaszjag", "diet_tracker_android", "gui", "daily_stats")
$LayoutDir      = Join-MultiPath $AppRoot @("src", "main", "res", "layout")
$TestDir        = Join-MultiPath $AppRoot @("src", "test", "java", "com", "lukaszjag", "diet_tracker_android")

$DailyStatsActPath = Join-Path $GuiPkgDir "DailyStatsActivity.java"
$DailyStatsXmlPath = Join-Path $LayoutDir "activity_daily_stats.xml"
$DailyStatsTestPath= Join-Path $TestDir "DailyStatsToolsTest.java"

# 2. Backup modified files
$Timestamp = Get-Date -Format "yyyyMMdd_HHmmss"
$BackupDir = Join-MultiPath $ScriptDir @("backups", "learning_excel_$Timestamp")
New-Item -ItemType Directory -Path $BackupDir -Force | Out-Null

foreach ($f in @($DailyStatsActPath, $DailyStatsXmlPath, $DailyStatsTestPath)) {
    Backup-IfExists -SourceFile $f -AppRoot $AppRoot -BackupRoot $BackupDir
}
Write-Host "[BACKUP] Created backup at $BackupDir" -ForegroundColor Yellow

# ==============================================================================
# 3. Learning Excel Data Models & Helpers
# ==============================================================================

# --- LearningMetric.java ---
Write-Utf8File -FilePath (Join-Path $LearningPkgDir "LearningMetric.java") -Content @'
package com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.learning;

import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.StatsDurationParser;

import org.json.JSONArray;
import org.json.JSONException;
import org.json.JSONObject;

import java.util.ArrayList;
import java.util.List;
import java.util.UUID;

public class LearningMetric {

    public enum MetricType {
        TIME,
        PAGES,
        COUNT
    }

    private String id;
    private MetricType type;
    private String target;
    private final List<Integer> entries = new ArrayList<>();
    private String customText;

    public LearningMetric(MetricType type, String target) {
        this(UUID.randomUUID().toString(), type, target, null, null);
    }

    public LearningMetric(String id, MetricType type, String target, List<Integer> entries, String customText) {
        this.id = (id != null && !id.trim().isEmpty()) ? id : UUID.randomUUID().toString();
        this.type = type != null ? type : MetricType.TIME;
        this.target = target != null ? target : "";
        if (entries != null) {
            this.entries.addAll(entries);
        }
        this.customText = (customText != null && !customText.trim().isEmpty()) ? customText : null;
    }

    public String getId() {
        return id;
    }

    public MetricType getType() {
        return type;
    }

    public void setType(MetricType type) {
        if (type != null) this.type = type;
    }

    public String getTarget() {
        return target;
    }

    public void setTarget(String target) {
        this.target = target != null ? target.trim() : "";
    }

    public List<Integer> getEntries() {
        return entries;
    }

    public String getCustomText() {
        return customText;
    }

    public void setCustomText(String customText) {
        this.customText = (customText != null && !customText.trim().isEmpty()) ? customText : null;
    }

    public void addEntry(int value) {
        if (value <= 0) return;
        this.customText = null;
        this.entries.add(value);
    }

    public boolean undoLastEntry() {
        if (!entries.isEmpty()) {
            entries.remove(entries.size() - 1);
            customText = null;
            return true;
        }
        if (customText != null) {
            customText = null;
            return true;
        }
        return false;
    }

    public void clearLogged() {
        entries.clear();
        customText = null;
    }

    public int getLoggedSum() {
        int sum = 0;
        for (int v : entries) {
            sum += v;
        }
        return sum;
    }

    public int getLoggedMinutes() {
        if (type == MetricType.TIME) {
            if (!entries.isEmpty()) {
                return getLoggedSum();
            }
            if (customText != null) {
                return StatsDurationParser.parseDurationMinutes(customText);
            }
        }
        return 0;
    }

    public int getLoggedPages() {
        if (type == MetricType.PAGES) {
            if (!entries.isEmpty()) {
                return getLoggedSum();
            }
            if (customText != null) {
                return StatsDurationParser.parsePagesNumerator(customText);
            }
        }
        return 0;
    }

    public boolean hasLoggedData() {
        return !entries.isEmpty() || (customText != null && !customText.trim().isEmpty());
    }

    public int parseGoalValue() {
        if (target == null || target.trim().isEmpty()) return 0;
        if (type == MetricType.TIME) {
            return StatsDurationParser.parseDurationMinutes(target);
        }
        return StatsDurationParser.parsePagesNumerator(target);
    }

    public boolean isTargetMet() {
        int goal = parseGoalValue();
        if (goal <= 0) return false;
        if (type == MetricType.TIME) {
            return getLoggedMinutes() >= goal;
        }
        return getLoggedSum() >= goal;
    }

    public String formatTerm(int value) {
        if (type == MetricType.TIME) {
            return StatsDurationParser.formatMinutes(value);
        }
        return String.valueOf(value);
    }

    public String getLoggedExpression() {
        if (entries.isEmpty()) {
            return "";
        }
        if (entries.size() == 1) {
            return formatTerm(entries.get(0));
        }
        StringBuilder sb = new StringBuilder();
        int sum = 0;
        for (int i = 0; i < entries.size(); i++) {
            int val = entries.get(i);
            sum += val;
            if (i > 0) sb.append(" + ");
            sb.append(formatTerm(val));
        }
        sb.append(" = ").append(formatTerm(sum));
        return sb.toString();
    }

    public String getDisplayText() {
        if (customText != null && !customText.trim().isEmpty()) {
            return customText;
        }
        String expr = getLoggedExpression();
        if (target == null || target.trim().isEmpty()) {
            return expr;
        }
        return expr + "/" + target;
    }

    public LearningMetric copyBlank() {
        return new LearningMetric(type, target);
    }

    public LearningMetric copyWithData() {
        return new LearningMetric(UUID.randomUUID().toString(), type, target, entries, customText);
    }

    public JSONObject toJsonObject() {
        JSONObject obj = new JSONObject();
        try {
            obj.put("id", id);
            obj.put("type", type.name());
            obj.put("target", target);
            JSONArray arr = new JSONArray();
            for (int v : entries) {
                arr.put(v);
            }
            obj.put("entries", arr);
            if (customText != null) {
                obj.put("customText", customText);
            }
        } catch (JSONException ignored) {}
        return obj;
    }

    public static LearningMetric fromJsonObject(JSONObject obj) {
        if (obj == null) return null;
        String id = obj.optString("id", UUID.randomUUID().toString());
        MetricType type = MetricType.TIME;
        try {
            type = MetricType.valueOf(obj.optString("type", "TIME"));
        } catch (Exception ignored) {}
        String target = obj.optString("target", "");
        List<Integer> list = new ArrayList<>();
        JSONArray arr = obj.optJSONArray("entries");
        if (arr != null) {
            for (int i = 0; i < arr.length(); i++) {
                list.add(arr.optInt(i, 0));
            }
        }
        String custom = obj.has("customText") ? obj.optString("customText", null) : null;
        return new LearningMetric(id, type, target, list, custom);
    }
}
'@

# --- LearningActivityRow.java ---
Write-Utf8File -FilePath (Join-Path $LearningPkgDir "LearningActivityRow.java") -Content @'
package com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.learning;

import org.json.JSONArray;
import org.json.JSONException;
import org.json.JSONObject;

import java.util.ArrayList;
import java.util.List;
import java.util.UUID;

public class LearningActivityRow {
    private String id;
    private String name;
    private String overrideBgHex;
    private final List<LearningMetric> metrics = new ArrayList<>();

    public LearningActivityRow(String name, String overrideBgHex, List<LearningMetric> metrics) {
        this(UUID.randomUUID().toString(), name, overrideBgHex, metrics);
    }

    public LearningActivityRow(String id, String name, String overrideBgHex, List<LearningMetric> metrics) {
        this.id = (id != null && !id.trim().isEmpty()) ? id : UUID.randomUUID().toString();
        this.name = name != null ? name : "";
        this.overrideBgHex = (overrideBgHex != null && !overrideBgHex.trim().isEmpty()) ? overrideBgHex : null;
        if (metrics != null) {
            this.metrics.addAll(metrics);
        }
        if (this.metrics.isEmpty()) {
            this.metrics.add(new LearningMetric(LearningMetric.MetricType.TIME, ""));
        }
    }

    public String getId() {
        return id;
    }

    public String getName() {
        return name;
    }

    public void setName(String name) {
        this.name = name != null ? name : "";
    }

    public String getOverrideBgHex() {
        return overrideBgHex;
    }

    public void setOverrideBgHex(String overrideBgHex) {
        this.overrideBgHex = overrideBgHex;
    }

    public List<LearningMetric> getMetrics() {
        return metrics;
    }

    public int getTotalMinutes() {
        int sum = 0;
        for (LearningMetric m : metrics) {
            sum += m.getLoggedMinutes();
        }
        return sum;
    }

    public int getTotalPages() {
        int sum = 0;
        for (LearningMetric m : metrics) {
            sum += m.getLoggedPages();
        }
        return sum;
    }

    public boolean hasLoggedData() {
        for (LearningMetric m : metrics) {
            if (m.hasLoggedData()) return true;
        }
        return false;
    }

    public LearningActivityRow copyBlank() {
        List<LearningMetric> copied = new ArrayList<>();
        for (LearningMetric m : metrics) {
            copied.add(m.copyBlank());
        }
        return new LearningActivityRow(name, overrideBgHex, copied);
    }

    public LearningActivityRow copyWithData() {
        List<LearningMetric> copied = new ArrayList<>();
        for (LearningMetric m : metrics) {
            copied.add(m.copyWithData());
        }
        return new LearningActivityRow(UUID.randomUUID().toString(), name, overrideBgHex, copied);
    }

    public JSONObject toJsonObject() {
        JSONObject obj = new JSONObject();
        try {
            obj.put("id", id);
            obj.put("name", name);
            if (overrideBgHex != null) {
                obj.put("overrideBgHex", overrideBgHex);
            }
            JSONArray arr = new JSONArray();
            for (LearningMetric m : metrics) {
                arr.put(m.toJsonObject());
            }
            obj.put("metrics", arr);
        } catch (JSONException ignored) {}
        return obj;
    }

    public static LearningActivityRow fromJsonObject(JSONObject obj) {
        if (obj == null) return null;
        String id = obj.optString("id", UUID.randomUUID().toString());
        String name = obj.optString("name", "");
        String bg = obj.has("overrideBgHex") ? obj.optString("overrideBgHex", null) : null;
        List<LearningMetric> list = new ArrayList<>();
        JSONArray arr = obj.optJSONArray("metrics");
        if (arr != null) {
            for (int i = 0; i < arr.length(); i++) {
                LearningMetric m = LearningMetric.fromJsonObject(arr.optJSONObject(i));
                if (m != null) list.add(m);
            }
        }
        return new LearningActivityRow(id, name, bg, list);
    }
}
'@

# --- LearningSubcategory.java ---
Write-Utf8File -FilePath (Join-Path $LearningPkgDir "LearningSubcategory.java") -Content @'
package com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.learning;

import org.json.JSONArray;
import org.json.JSONException;
import org.json.JSONObject;

import java.util.ArrayList;
import java.util.List;
import java.util.UUID;

public class LearningSubcategory {
    private String id;
    private String number;
    private String name;
    private boolean checked;
    private final List<LearningActivityRow> activities = new ArrayList<>();

    public LearningSubcategory(String number, String name, List<LearningActivityRow> activities) {
        this(UUID.randomUUID().toString(), number, name, false, activities);
    }

    public LearningSubcategory(String id, String number, String name, boolean checked, List<LearningActivityRow> activities) {
        this.id = (id != null && !id.trim().isEmpty()) ? id : UUID.randomUUID().toString();
        this.number = number != null ? number : "";
        this.name = name != null ? name : "";
        this.checked = checked;
        if (activities != null) {
            this.activities.addAll(activities);
        }
    }

    public String getId() {
        return id;
    }

    public String getNumber() {
        return number;
    }

    public void setNumber(String number) {
        this.number = number != null ? number : "";
    }

    public String getName() {
        return name;
    }

    public void setName(String name) {
        this.name = name != null ? name : "";
    }

    public boolean isChecked() {
        return checked;
    }

    public void setChecked(boolean checked) {
        this.checked = checked;
    }

    public List<LearningActivityRow> getActivities() {
        return activities;
    }

    public int getTotalMinutes() {
        int sum = 0;
        for (LearningActivityRow row : activities) {
            sum += row.getTotalMinutes();
        }
        return sum;
    }

    public int getTotalPages() {
        int sum = 0;
        for (LearningActivityRow row : activities) {
            sum += row.getTotalPages();
        }
        return sum;
    }

    public boolean hasLoggedData() {
        for (LearningActivityRow row : activities) {
            if (row.hasLoggedData()) return true;
        }
        return false;
    }

    public LearningSubcategory copyBlank() {
        List<LearningActivityRow> copied = new ArrayList<>();
        for (LearningActivityRow row : activities) {
            copied.add(row.copyBlank());
        }
        return new LearningSubcategory(number, name, copied);
    }

    public LearningSubcategory copyWithData() {
        List<LearningActivityRow> copied = new ArrayList<>();
        for (LearningActivityRow row : activities) {
            copied.add(row.copyWithData());
        }
        return new LearningSubcategory(UUID.randomUUID().toString(), number, name, checked, copied);
    }

    public JSONObject toJsonObject() {
        JSONObject obj = new JSONObject();
        try {
            obj.put("id", id);
            obj.put("number", number);
            obj.put("name", name);
            obj.put("checked", checked);
            JSONArray arr = new JSONArray();
            for (LearningActivityRow row : activities) {
                arr.put(row.toJsonObject());
            }
            obj.put("activities", arr);
        } catch (JSONException ignored) {}
        return obj;
    }

    public static LearningSubcategory fromJsonObject(JSONObject obj) {
        if (obj == null) return null;
        String id = obj.optString("id", UUID.randomUUID().toString());
        String number = obj.optString("number", "");
        String name = obj.optString("name", "");
        boolean checked = obj.optBoolean("checked", false);
        List<LearningActivityRow> list = new ArrayList<>();
        JSONArray arr = obj.optJSONArray("activities");
        if (arr != null) {
            for (int i = 0; i < arr.length(); i++) {
                LearningActivityRow row = LearningActivityRow.fromJsonObject(arr.optJSONObject(i));
                if (row != null) list.add(row);
            }
        }
        return new LearningSubcategory(id, number, name, checked, list);
    }
}
'@

# --- LearningCategory.java ---
Write-Utf8File -FilePath (Join-Path $LearningPkgDir "LearningCategory.java") -Content @'
package com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.learning;

import org.json.JSONArray;
import org.json.JSONException;
import org.json.JSONObject;

import java.util.ArrayList;
import java.util.List;

public class LearningCategory {
    private int number;
    private String name;
    private String bgColorHex;
    private boolean collapsed;
    private final List<LearningSubcategory> subcategories = new ArrayList<>();

    public LearningCategory(int number, String name, String bgColorHex, boolean collapsed, List<LearningSubcategory> subcategories) {
        this.number = number;
        this.name = name != null ? name : "";
        this.bgColorHex = bgColorHex != null ? bgColorHex : "#808080";
        this.collapsed = collapsed;
        if (subcategories != null) {
            this.subcategories.addAll(subcategories);
        }
    }

    public int getNumber() {
        return number;
    }

    public String getName() {
        return name;
    }

    public String getBgColorHex() {
        return bgColorHex;
    }

    public boolean isCollapsed() {
        return collapsed;
    }

    public void setCollapsed(boolean collapsed) {
        this.collapsed = collapsed;
    }

    public List<LearningSubcategory> getSubcategories() {
        return subcategories;
    }

    public int getTotalMinutes() {
        int sum = 0;
        for (LearningSubcategory sub : subcategories) {
            sum += sub.getTotalMinutes();
        }
        return sum;
    }

    public int getTotalPages() {
        int sum = 0;
        for (LearningSubcategory sub : subcategories) {
            sum += sub.getTotalPages();
        }
        return sum;
    }

    public LearningCategory copyBlank() {
        List<LearningSubcategory> copied = new ArrayList<>();
        for (LearningSubcategory sub : subcategories) {
            copied.add(sub.copyBlank());
        }
        return new LearningCategory(number, name, bgColorHex, false, copied);
    }

    public LearningCategory copyWithData() {
        List<LearningSubcategory> copied = new ArrayList<>();
        for (LearningSubcategory sub : subcategories) {
            copied.add(sub.copyWithData());
        }
        return new LearningCategory(number, name, bgColorHex, collapsed, copied);
    }

    public JSONObject toJsonObject() {
        JSONObject obj = new JSONObject();
        try {
            obj.put("number", number);
            obj.put("name", name);
            obj.put("bgColorHex", bgColorHex);
            obj.put("collapsed", collapsed);
            JSONArray arr = new JSONArray();
            for (LearningSubcategory sub : subcategories) {
                arr.put(sub.toJsonObject());
            }
            obj.put("subcategories", arr);
        } catch (JSONException ignored) {}
        return obj;
    }

    public static LearningCategory fromJsonObject(JSONObject obj) {
        if (obj == null) return null;
        int num = obj.optInt("number", 0);
        String name = obj.optString("name", "");
        String bg = obj.optString("bgColorHex", "#808080");
        boolean collapsed = obj.optBoolean("collapsed", false);
        List<LearningSubcategory> list = new ArrayList<>();
        JSONArray arr = obj.optJSONArray("subcategories");
        if (arr != null) {
            for (int i = 0; i < arr.length(); i++) {
                LearningSubcategory sub = LearningSubcategory.fromJsonObject(arr.optJSONObject(i));
                if (sub != null) list.add(sub);
            }
        }
        return new LearningCategory(num, name, bg, collapsed, list);
    }
}
'@

# --- LearningExcelTable.java ---
Write-Utf8File -FilePath (Join-Path $LearningPkgDir "LearningExcelTable.java") -Content @'
package com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.learning;

import org.json.JSONArray;
import org.json.JSONException;
import org.json.JSONObject;

import java.util.ArrayList;
import java.util.List;

public class LearningExcelTable {
    private final List<LearningCategory> categories = new ArrayList<>();
    private String comment = "";

    public LearningExcelTable() {}

    public LearningExcelTable(List<LearningCategory> categories, String comment) {
        if (categories != null) {
            this.categories.addAll(categories);
        }
        this.comment = comment != null ? comment : "";
    }

    public List<LearningCategory> getCategories() {
        return categories;
    }

    public String getComment() {
        return comment;
    }

    public void setComment(String comment) {
        this.comment = comment != null ? comment : "";
    }

    public int getTotalMinutes() {
        int sum = 0;
        for (LearningCategory cat : categories) {
            sum += cat.getTotalMinutes();
        }
        return sum;
    }

    public int getTotalPages() {
        int sum = 0;
        for (LearningCategory cat : categories) {
            sum += cat.getTotalPages();
        }
        return sum;
    }

    public int getLoggedMetricCount() {
        int count = 0;
        for (LearningCategory cat : categories) {
            for (LearningSubcategory sub : cat.getSubcategories()) {
                for (LearningActivityRow row : sub.getActivities()) {
                    for (LearningMetric m : row.getMetrics()) {
                        if (m.hasLoggedData()) count++;
                    }
                }
            }
        }
        return count;
    }

    public LearningExcelTable copyBlank() {
        List<LearningCategory> copied = new ArrayList<>();
        for (LearningCategory cat : categories) {
            copied.add(cat.copyBlank());
        }
        return new LearningExcelTable(copied, "");
    }

    public LearningExcelTable copyWithData() {
        List<LearningCategory> copied = new ArrayList<>();
        for (LearningCategory cat : categories) {
            copied.add(cat.copyWithData());
        }
        return new LearningExcelTable(copied, comment);
    }

    public JSONObject toJsonObject() {
        JSONObject obj = new JSONObject();
        try {
            obj.put("comment", comment);
            JSONArray arr = new JSONArray();
            for (LearningCategory cat : categories) {
                arr.put(cat.toJsonObject());
            }
            obj.put("categories", arr);
        } catch (JSONException ignored) {}
        return obj;
    }

    public static LearningExcelTable fromJsonObject(JSONObject obj) {
        if (obj == null) return null;
        String comment = obj.optString("comment", "");
        List<LearningCategory> list = new ArrayList<>();
        JSONArray arr = obj.optJSONArray("categories");
        if (arr != null) {
            for (int i = 0; i < arr.length(); i++) {
                LearningCategory cat = LearningCategory.fromJsonObject(arr.optJSONObject(i));
                if (cat != null) list.add(cat);
            }
        }
        return new LearningExcelTable(list, comment);
    }
}
'@

# --- LearningExcelTemplateProvider.java ---
Write-Utf8File -FilePath (Join-Path $LearningPkgDir "LearningExcelTemplateProvider.java") -Content @'
package com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.learning;

import java.util.ArrayList;
import java.util.Arrays;
import java.util.Collections;
import java.util.List;

public class LearningExcelTemplateProvider {

    private static LearningMetric mTime(String target) {
        return new LearningMetric(LearningMetric.MetricType.TIME, target);
    }

    private static LearningMetric mPages(String target) {
        return new LearningMetric(LearningMetric.MetricType.PAGES, target);
    }

    private static LearningMetric mCount(String target) {
        return new LearningMetric(LearningMetric.MetricType.COUNT, target);
    }

    private static LearningMetric mBlank() {
        return new LearningMetric(LearningMetric.MetricType.TIME, "");
    }

    private static LearningActivityRow act(String name, LearningMetric... metrics) {
        return new LearningActivityRow(name, null, Arrays.asList(metrics));
    }

    private static LearningActivityRow actWhite(String name, LearningMetric... metrics) {
        return new LearningActivityRow(name, "#FFFFFF", Arrays.asList(metrics));
    }

    private static LearningSubcategory sub(String num, String name, LearningActivityRow... acts) {
        return new LearningSubcategory(num, name, Arrays.asList(acts));
    }

    private static LearningCategory cat(int num, String name, String bgHex, LearningSubcategory... subs) {
        return new LearningCategory(num, name, bgHex, false, Arrays.asList(subs));
    }

    public static LearningExcelTable buildDefaultExcelTable() {
        List<LearningCategory> categories = new ArrayList<>();

        // 1 - Java ecosystem (Green)
        categories.add(cat(1, "1 - Java ecosystem", "#54962B",
                sub("1", "Java",
                        act("Ksi{{u0105}}{{u017C}}ka", mPages("4 str."), mTime("20'")),
                        act("P+R", mTime("20'"))
                ),
                sub("2", "Spring",
                        act("Ksi{{u0105}}{{u017C}}ka", mPages("4 str."), mTime("20'")),
                        act("Udemy", mCount("2"), mTime("20'")),
                        act("P+R", mTime("20'"))
                ),
                sub("3", "JUNIT",
                        act("Ksi{{u0105}}{{u017C}}ka", mPages("4 str."), mTime("20'")),
                        act("P+R", mTime("20'"))
                ),
                sub("4", "Android",
                        act("Ksi{{u0105}}{{u017C}}ka", mPages("4 str."), mTime("20'")),
                        act("P+R", mTime("20'"))
                ),
                sub("5", "Java {{u2013}} Web Scraping",
                        act("Ksi{{u0105}}{{u017C}}ka???", mPages("4 str."), mTime("20'")),
                        act("Youtube-scraper", mTime("20'")),
                        act("Job {{u2013}} Finder", mTime("20'")),
                        act("Firefox Bookmarks Manager", mTime("20'")),
                        act("Tikrow Scraper", mBlank()),
                        act("P+R", mTime("20'"))
                ),
                sub("6", "Java Diet Tracker",
                        act("Projekt", mCount("4"), mTime("20'")),
                        act("Android version", mBlank())
                )
        ));

        // 2 - Frontend (Indigo-purple)
        categories.add(cat(2, "2 {{u2013}} Frontend", "#7A73B5",
                sub("1", "HTML, CSS",
                        act("Udemy", mCount("2"), mTime("20'")),
                        act("P+R", mTime("20'"))
                ),
                sub("2", "JavaScript",
                        act("Ksia{{u017C}}ka???", mPages("4 str."), mTime("20'")),
                        act("YouTube", mTime("20'")),
                        act("P+R", mTime("20'"))
                )
        ));

        // 3 - Cloud and Infrastructure (Medium Gray)
        categories.add(cat(3, "3 - Cloud and Infrastructure", "#888888",
                sub("1", "Linux",
                        act("CompTIA Linux +", mCount("2"), mTime("20'")),
                        act("Ksi{{u0105}}{{u017C}}ka - ???", mPages("4 str."), mTime("20'")),
                        act("P+R", mTime("20'"))
                ),
                sub("2", "PowerShell",
                        act("Ksi{{u0105}}{{u017C}}ka", mPages("4 str."), mTime("20'")),
                        act("P+R", mTime("20'"))
                ),
                sub("3", "Network",
                        act("CompTIA Network+", mCount("2"), mTime("20'")),
                        act("Cisco", mTime("20'")),
                        act("Ksi{{u0105}}{{u017C}}ka ???", mPages("4 str."), mTime("20'")),
                        act("P+R", mTime("20'"))
                ),
                sub("4", "Cloud",
                        act("CompTIA Cloud +", mCount("2"), mTime("20'")),
                        act("Cloud Providers", mTime("20'")),
                        act("Ksi{{u0105}}{{u017C}}ka???", mPages("4 str."), mTime("20'")),
                        act("P+R", mTime("20'"))
                ),
                sub("5", "Windows Server",
                        act("Ksi{{u0105}}{{u017C}}ka", mPages("4 str."), mTime("20'")),
                        act("P+R", mTime("20'"))
                ),
                sub("6", "Windows",
                        act("P+R", mTime("20'"))
                ),
                sub("7", "Containers",
                        act("Docker", mTime("20'")),
                        act("Kubernetes", mTime("20'")),
                        act("P+R", mTime("20'"))
                ),
                sub("8", "SCCM - System Center Configuration Manager\n(MECM - Microsoft Endpoint Configuration Manager)",
                        act("P+R", mTime("20'"))
                )
        ));

        // 4 - GameDev (Dark Gray)
        categories.add(cat(4, "4 - GameDev", "#595959",
                sub("1", "UE5",
                        act("Tanks Wars", mTime("20'")),
                        act("Space Invaders", mTime("20'")),
                        act("Pong", mTime("20'")),
                        act("Sandbox", mTime("20'")),
                        act("Projekty z githuba", mTime("20'")),
                        act("P+R", mTime("20'"))
                )
        ));

        // 5 - Computer Science (Orange, with white rows for Moblie hardware / PC hardware)
        categories.add(cat(5, "5 - Computer Science", "#FF9900",
                sub("1", "Algorytmy",
                        act("Codingame", mTime("20'")),
                        act("Spoj", mTime("20'")),
                        act("Code Wars", mTime("20'")),
                        act("P+R", mTime("20'"))
                ),
                sub("2", "General IT Knowledge",
                        act("CompTIA A+", mCount("2"), mTime("20'")),
                        act("P+R", mTime("20'")),
                        actWhite("Moblie hardware", mBlank()),
                        actWhite("PC hardware", mBlank())
                )
        ));

        // 6 - Soft Skills (Purple)
        categories.add(cat(6, "6 - Soft Skills", "#836CB5",
                sub("1", "Szukanie pracy",
                        act("Szukanie ofert", mTime("20'")),
                        act("Przygotowanie CV", mTime("20'")),
                        act("Portfolio", mTime("20'")),
                        act("Aplikowanie", mTime("20'")),
                        act("P+R", mTime("20'")),
                        act("Inne", mTime("20'"))
                ),
                sub("2", "Japo{{u0144}}ski",
                        act("Busu", mCount("2"), mTime("20'")),
                        act("Duolingo", mCount("2"), mTime("20'")),
                        act("P+R", mTime("20'"))
                ),
                sub("3", "Angielski",
                        act("P+R", mTime("20'"))
                )
        ));

        // 7 - Versatile Frameworks (Yellow)
        categories.add(cat(7, "7 - Versatile Frameworks", "#FFFF00",
                sub("1", "Python", act("P+R", mTime("20'"))),
                sub("2", ".NET(C#)", act("P+R", mTime("20'")))
        ));

        // 8 - WSB (Blue)
        categories.add(cat(8, "8 - WSB", "#4A86E8",
                sub("1", "WSB",
                        act("Bazy danych i Big Data", mTime("20'")),
                        act("Us{{u0142}}ugi (...)Chmurze", mTime("20'")),
                        act("Projekt kierunkowy", mTime("20'")),
                        act("Architektura system{{u00F3}}w komputerowych", mTime("20'")),
                        act("P+R", mTime("20'"))
                )
        ));

        // 9 - Certs (Orange)
        categories.add(cat(9, "9 - Certs", "#F69322",
                sub("1", "CompTIA A+", act("P+R", mTime("20'"))),
                sub("2", "CompTIA Network +", act("P+R", mTime("20'"))),
                sub("3", "CompTIA Linux +", act("P+R", mTime("20'")))
        ));

        // 10 - Backend (Slate Blue)
        categories.add(cat(10, "10 - Backend", "#5E728E",
                sub("1", "x", act("???", mBlank()))
        ));

        // 11 - Microsoft Office (Yellow)
        categories.add(cat(11, "11 - Microsoft Office", "#FFFF00",
                sub("1", "Microsoft Office",
                        act("Excel", mTime("20'")),
                        act("Word", mTime("20'")),
                        act("PowerPoint", mTime("20'")),
                        act("OneNote", mTime("20'")),
                        act("Outlook", mTime("20'")),
                        act("P + R", mTime("20'"))
                )
        ));

        // 12 - Low-Level Languages (Steel Blue)
        categories.add(cat(12, "12 - Low-Level Languages", "#5A8BB5",
                sub("1", "C", act("???", mBlank())),
                sub("2", "C++", act("???", mBlank()))
        ));

        // 13 - Dev Tools (Dark Gray)
        categories.add(cat(13, "13 - Dev Tools", "#595959",
                sub("1", "Git", act("P+R", mTime("20'"))),
                sub("2", "Jira", act("P+R", mTime("20'"))),
                sub("3", "Postman", act("???", mBlank())),
                sub("4", "IDE",
                        act("Visual Studio Code", mTime("20'")),
                        act("IntelliJ", mTime("20'")),
                        act("Android Studio", mTime("20'")),
                        act("P+R", mTime("20'"))
                )
        ));

        // 14 - AI & Machine Learning (Purple)
        categories.add(cat(14, "14 - AI & Machine Learning", "#765FA6",
                sub("1", "AI Assistants", act("P+R", mTime("20'"))),
                sub("2", "Machine Learning Basics",
                        act("Ksi{{u0105}}{{u017C}}ka - ???", mPages("4 str."), mTime("20'")),
                        act("P+R", mTime("20'"))
                )
        ));

        // 15 - UWR (White)
        categories.add(cat(15, "15 - UWR", "#FFFFFF",
                sub("x", "", new LearningActivityRow("", null, Collections.singletonList(mBlank())))
        ));

        // 16 - Data and Business Intelligence (Lavender Gray)
        categories.add(cat(16, "16 - Data and Business Intelligence", "#9A8FB8",
                sub("1", "Power BI", act("P+R", mTime("20'"))),
                sub("2", "SQL", act("P+R", mTime("20'")))
        ));

        return new LearningExcelTable(categories, "");
    }
}
'@

# --- LearningExcelStorage.java ---
Write-Utf8File -FilePath (Join-Path $LearningPkgDir "LearningExcelStorage.java") -Content @'
package com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.learning;

import android.content.Context;
import android.util.Log;

import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.StatsDurationParser;

import org.json.JSONObject;

import java.io.ByteArrayOutputStream;
import java.io.File;
import java.io.FileInputStream;
import java.io.FileOutputStream;
import java.nio.charset.StandardCharsets;

public class LearningExcelStorage {

    private static final String TAG = "LearningExcelStorage";
    private static final String DIR_NAME = "daily_stats/learning_excel";
    private static final String TEMPLATE_DIR = "daily_stats/templates";
    private static final String TEMPLATE_FILE = "learning_excel_template.json";

    private static File getDayFile(Context context, String sqlDate) {
        File dir = new File(context.getFilesDir(), DIR_NAME);
        if (!dir.exists()) dir.mkdirs();
        return new File(dir, sqlDate + ".json");
    }

    private static File getTemplateFile(Context context) {
        File dir = new File(context.getFilesDir(), TEMPLATE_DIR);
        if (!dir.exists()) dir.mkdirs();
        return new File(dir, TEMPLATE_FILE);
    }

    public static boolean hasSavedDay(Context context, String sqlDate) {
        return getDayFile(context, sqlDate).exists();
    }

    public static LearningExcelTable loadTable(Context context, String sqlDate) {
        File file = getDayFile(context, sqlDate);
        if (file.exists()) {
            LearningExcelTable loaded = readTable(file);
            if (loaded != null && !loaded.getCategories().isEmpty()) {
                return loaded;
            }
        }
        return loadTemplate(context).copyBlank();
    }

    public static void saveTable(Context context, String sqlDate, LearningExcelTable table) {
        writeTable(getDayFile(context, sqlDate), table);
    }

    public static LearningExcelTable loadTemplate(Context context) {
        File tFile = getTemplateFile(context);
        if (tFile.exists()) {
            LearningExcelTable loaded = readTable(tFile);
            if (loaded != null && !loaded.getCategories().isEmpty()) {
                return loaded;
            }
        }
        return LearningExcelTemplateProvider.buildDefaultExcelTable();
    }

    public static void saveAsTemplate(Context context, LearningExcelTable currentTable) {
        if (currentTable == null) return;
        writeTable(getTemplateFile(context), currentTable.copyBlank());
    }

    public static LearningExcelTable resetDayToTemplate(Context context, String sqlDate) {
        File file = getDayFile(context, sqlDate);
        if (file.exists()) {
            file.delete();
        }
        return loadTemplate(context).copyBlank();
    }

    public static void resetCustomTemplateToDefault(Context context) {
        File tFile = getTemplateFile(context);
        if (tFile.exists()) {
            tFile.delete();
        }
    }

    public static String exportReadableText(String sqlDate, LearningExcelTable table) {
        if (table == null) return "";
        StringBuilder sb = new StringBuilder();
        sb.append("Nauka (Excel) - ").append(sqlDate).append("\n");
        sb.append("Suma: ").append(StatsDurationParser.formatMinutes(table.getTotalMinutes())).append("\n");
        if (!table.getComment().trim().isEmpty()) {
            sb.append("Komentarz: ").append(table.getComment().trim()).append("\n");
        }
        sb.append("\n");

        for (LearningCategory cat : table.getCategories()) {
            int catMins = cat.getTotalMinutes();
            sb.append(cat.getName());
            if (catMins > 0) {
                sb.append(" (").append(StatsDurationParser.formatMinutes(catMins)).append(")");
            }
            sb.append("\n");
            for (LearningSubcategory sub : cat.getSubcategories()) {
                for (LearningActivityRow act : sub.getActivities()) {
                    for (LearningMetric m : act.getMetrics()) {
                        if (m.hasLoggedData()) {
                            sb.append("  ")
                              .append(sub.getNumber()).append(". ").append(sub.getName())
                              .append(" -> ").append(act.getName())
                              .append(": ").append(m.getDisplayText()).append("\n");
                        }
                    }
                }
            }
        }
        return sb.toString();
    }

    private static LearningExcelTable readTable(File file) {
        try (FileInputStream fis = new FileInputStream(file);
             ByteArrayOutputStream baos = new ByteArrayOutputStream()) {
            byte[] buf = new byte[4096];
            int len;
            while ((len = fis.read(buf)) != -1) {
                baos.write(buf, 0, len);
            }
            String json = new String(baos.toByteArray(), StandardCharsets.UTF_8);
            return LearningExcelTable.fromJsonObject(new JSONObject(json));
        } catch (Exception e) {
            Log.e(TAG, "Failed to read LearningExcelTable: " + file.getName(), e);
            return null;
        }
    }

    private static void writeTable(File file, LearningExcelTable table) {
        try (FileOutputStream fos = new FileOutputStream(file)) {
            fos.write(table.toJsonObject().toString(2).getBytes(StandardCharsets.UTF_8));
        } catch (Exception e) {
            Log.e(TAG, "Failed to write LearningExcelTable: " + file.getName(), e);
        }
    }
}
'@

# ==============================================================================
# 4. LearningExcelAdapter.java
# ==============================================================================

Write-Utf8File -FilePath (Join-Path $GuiPkgDir "LearningExcelAdapter.java") -Content @'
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
'@

# ==============================================================================
# 5. New & Updated XML Layouts
# ==============================================================================

# --- item_learning_category_header.xml ---
Write-Utf8File -FilePath (Join-Path $LayoutDir "item_learning_category_header.xml") -Content @'
<?xml version="1.0" encoding="utf-8"?>
<LinearLayout xmlns:android="http://schemas.android.com/apk/res/android"
    android:id="@+id/learningCatHeaderRoot"
    android:layout_width="match_parent"
    android:layout_height="wrap_content"
    android:background="#000000"
    android:orientation="vertical"
    android:paddingStart="1dp"
    android:paddingTop="1dp"
    android:paddingEnd="1dp">

    <LinearLayout
        android:id="@+id/learningCatHeaderInner"
        android:layout_width="match_parent"
        android:layout_height="wrap_content"
        android:gravity="center_vertical"
        android:orientation="horizontal"
        android:paddingStart="8dp"
        android:paddingTop="6dp"
        android:paddingEnd="8dp"
        android:paddingBottom="6dp">

        <TextView
            android:id="@+id/tvLearningCatHeaderTitle"
            android:layout_width="0dp"
            android:layout_height="wrap_content"
            android:layout_weight="1"
            android:text="1 - Java ecosystem"
            android:textColor="#111111"
            android:textSize="13sp"
            android:textStyle="bold" />

        <TextView
            android:id="@+id/tvLearningCatHeaderSummary"
            android:layout_width="wrap_content"
            android:layout_height="wrap_content"
            android:text=""
            android:textColor="#111111"
            android:textSize="12sp"
            android:textStyle="bold" />
    </LinearLayout>

</LinearLayout>
'@

# --- item_learning_excel_subcategory.xml ---
Write-Utf8File -FilePath (Join-Path $LayoutDir "item_learning_excel_subcategory.xml") -Content @'
<?xml version="1.0" encoding="utf-8"?>
<LinearLayout xmlns:android="http://schemas.android.com/apk/res/android"
    android:id="@+id/learningSubRoot"
    android:layout_width="match_parent"
    android:layout_height="wrap_content"
    android:background="#000000"
    android:orientation="vertical"
    android:paddingStart="1dp"
    android:paddingTop="1dp"
    android:paddingEnd="1dp">

    <LinearLayout
        android:id="@+id/learningSubRowContainer"
        android:layout_width="match_parent"
        android:layout_height="wrap_content"
        android:orientation="horizontal">

        <!-- Column 1: Subcategory Number -->
        <TextView
            android:id="@+id/tvLearningSubNum"
            android:layout_width="28dp"
            android:layout_height="match_parent"
            android:gravity="center"
            android:padding="3dp"
            android:text="1"
            android:textColor="#111111"
            android:textSize="12sp"
            android:textStyle="bold" />

        <View
            android:id="@+id/learningSubDiv1"
            android:layout_width="1dp"
            android:layout_height="match_parent"
            android:background="#000000" />

        <!-- Column 2: Subcategory Name -->
        <TextView
            android:id="@+id/tvLearningSubName"
            android:layout_width="0dp"
            android:layout_height="match_parent"
            android:layout_weight="0.95"
            android:gravity="center"
            android:paddingStart="4dp"
            android:paddingTop="4dp"
            android:paddingEnd="4dp"
            android:paddingBottom="4dp"
            android:text="Java"
            android:textColor="#111111"
            android:textSize="12sp"
            android:textStyle="bold" />

        <View
            android:id="@+id/learningSubDiv2"
            android:layout_width="1dp"
            android:layout_height="match_parent"
            android:background="#000000" />

        <!-- Columns 3 & 4: Activities + Metrics -->
        <LinearLayout
            android:id="@+id/llLearningActivitiesContainer"
            android:layout_width="0dp"
            android:layout_height="wrap_content"
            android:layout_weight="2.15"
            android:orientation="vertical" />
    </LinearLayout>

</LinearLayout>
'@

# --- item_learning_footer_row.xml ---
Write-Utf8File -FilePath (Join-Path $LayoutDir "item_learning_footer_row.xml") -Content @'
<?xml version="1.0" encoding="utf-8"?>
<LinearLayout xmlns:android="http://schemas.android.com/apk/res/android"
    android:id="@+id/learningFooterRoot"
    android:layout_width="match_parent"
    android:layout_height="wrap_content"
    android:background="#000000"
    android:orientation="vertical"
    android:paddingStart="1dp"
    android:paddingTop="1dp"
    android:paddingEnd="1dp"
    android:paddingBottom="1dp">

    <LinearLayout
        android:id="@+id/learningFooterRowContainer"
        android:layout_width="match_parent"
        android:layout_height="wrap_content"
        android:background="#FFF9D6"
        android:gravity="center_vertical"
        android:minHeight="36dp"
        android:orientation="horizontal">

        <TextView
            android:id="@+id/tvLearningFooterLabel"
            android:layout_width="110dp"
            android:layout_height="match_parent"
            android:gravity="center_vertical"
            android:paddingStart="8dp"
            android:paddingTop="6dp"
            android:paddingEnd="8dp"
            android:paddingBottom="6dp"
            android:text="Suma"
            android:textColor="#111111"
            android:textSize="13sp"
            android:textStyle="bold" />

        <View
            android:id="@+id/learningFooterDiv"
            android:layout_width="1dp"
            android:layout_height="match_parent"
            android:background="#000000" />

        <TextView
            android:id="@+id/tvLearningFooterValue"
            android:layout_width="0dp"
            android:layout_height="wrap_content"
            android:layout_weight="1"
            android:paddingStart="10dp"
            android:paddingTop="6dp"
            android:paddingEnd="10dp"
            android:paddingBottom="6dp"
            android:text="0' / 3&quot;"
            android:textColor="#111111"
            android:textSize="13sp"
            android:textStyle="bold" />
    </LinearLayout>

</LinearLayout>
'@

# --- dialog_add_learning_time.xml ---
Write-Utf8File -FilePath (Join-Path $LayoutDir "dialog_add_learning_time.xml") -Content @'
<?xml version="1.0" encoding="utf-8"?>
<ScrollView xmlns:android="http://schemas.android.com/apk/res/android"
    android:layout_width="match_parent"
    android:layout_height="wrap_content"
    android:padding="14dp">

    <LinearLayout
        android:layout_width="match_parent"
        android:layout_height="wrap_content"
        android:orientation="vertical">

        <TextView
            android:id="@+id/tvAddLearningPath"
            android:layout_width="match_parent"
            android:layout_height="wrap_content"
            android:text="Category > Subcategory > Activity"
            android:textSize="12sp"
            android:textStyle="bold" />

        <TextView
            android:id="@+id/tvAddLearningPreview"
            android:layout_width="match_parent"
            android:layout_height="wrap_content"
            android:layout_marginTop="8dp"
            android:layout_marginBottom="10dp"
            android:background="#E8F5E9"
            android:gravity="center"
            android:padding="10dp"
            android:text="18' + 7' = 25'/20'"
            android:textColor="#1B5E20"
            android:textSize="17sp"
            android:textStyle="bold" />

        <!-- Mode Selector -->
        <LinearLayout
            android:layout_width="match_parent"
            android:layout_height="wrap_content"
            android:layout_marginBottom="8dp"
            android:gravity="center_vertical"
            android:orientation="horizontal">

            <TextView
                android:id="@+id/tvAddLearningModeLabel"
                android:layout_width="wrap_content"
                android:layout_height="wrap_content"
                android:layout_marginEnd="6dp"
                android:text="Type:"
                android:textSize="12sp"
                android:textStyle="bold" />

            <Button
                android:id="@+id/btnModeTime"
                style="?android:attr/buttonStyleSmall"
                android:layout_width="0dp"
                android:layout_height="30dp"
                android:layout_marginEnd="4dp"
                android:layout_weight="1"
                android:insetTop="0dp"
                android:insetBottom="0dp"
                android:minHeight="0dp"
                android:text="Time ('/&quot;)"
                android:textAllCaps="false"
                android:textSize="10sp" />

            <Button
                android:id="@+id/btnModePages"
                style="?android:attr/buttonStyleSmall"
                android:layout_width="0dp"
                android:layout_height="30dp"
                android:layout_marginEnd="4dp"
                android:layout_weight="1"
                android:insetTop="0dp"
                android:insetBottom="0dp"
                android:minHeight="0dp"
                android:text="Pages (str.)"
                android:textAllCaps="false"
                android:textSize="10sp" />

            <Button
                android:id="@+id/btnModeCount"
                style="?android:attr/buttonStyleSmall"
                android:layout_width="0dp"
                android:layout_height="30dp"
                android:layout_weight="1"
                android:insetTop="0dp"
                android:insetBottom="0dp"
                android:minHeight="0dp"
                android:text="Count"
                android:textAllCaps="false"
                android:textSize="10sp" />
        </LinearLayout>

        <!-- TIME INPUT SECTION -->
        <LinearLayout
            android:id="@+id/llTimeInputContainer"
            android:layout_width="match_parent"
            android:layout_height="wrap_content"
            android:orientation="vertical">

            <TextView
                android:id="@+id/tvQuickTimeLabel"
                android:layout_width="wrap_content"
                android:layout_height="wrap_content"
                android:text="Quick add time:"
                android:textSize="11sp"
                android:textStyle="bold" />

            <LinearLayout
                android:layout_width="match_parent"
                android:layout_height="wrap_content"
                android:layout_marginTop="4dp"
                android:layout_marginBottom="8dp"
                android:orientation="horizontal"
                android:weightSum="6">

                <Button
                    android:id="@+id/btnQuickAdd5m"
                    style="?android:attr/buttonStyleSmall"
                    android:layout_width="0dp"
                    android:layout_height="32dp"
                    android:layout_marginEnd="2dp"
                    android:layout_weight="1"
                    android:insetTop="0dp"
                    android:insetBottom="0dp"
                    android:minWidth="0dp"
                    android:padding="0dp"
                    android:text="+5'"
                    android:textSize="11sp" />

                <Button
                    android:id="@+id/btnQuickAdd10m"
                    style="?android:attr/buttonStyleSmall"
                    android:layout_width="0dp"
                    android:layout_height="32dp"
                    android:layout_marginEnd="2dp"
                    android:layout_weight="1"
                    android:insetTop="0dp"
                    android:insetBottom="0dp"
                    android:minWidth="0dp"
                    android:padding="0dp"
                    android:text="+10'"
                    android:textSize="11sp" />

                <Button
                    android:id="@+id/btnQuickAdd15m"
                    style="?android:attr/buttonStyleSmall"
                    android:layout_width="0dp"
                    android:layout_height="32dp"
                    android:layout_marginEnd="2dp"
                    android:layout_weight="1"
                    android:insetTop="0dp"
                    android:insetBottom="0dp"
                    android:minWidth="0dp"
                    android:padding="0dp"
                    android:text="+15'"
                    android:textSize="11sp" />

                <Button
                    android:id="@+id/btnQuickAdd20m"
                    style="?android:attr/buttonStyleSmall"
                    android:layout_width="0dp"
                    android:layout_height="32dp"
                    android:layout_marginEnd="2dp"
                    android:layout_weight="1"
                    android:insetTop="0dp"
                    android:insetBottom="0dp"
                    android:minWidth="0dp"
                    android:padding="0dp"
                    android:text="+20'"
                    android:textSize="11sp" />

                <Button
                    android:id="@+id/btnQuickAdd30m"
                    style="?android:attr/buttonStyleSmall"
                    android:layout_width="0dp"
                    android:layout_height="32dp"
                    android:layout_marginEnd="2dp"
                    android:layout_weight="1"
                    android:insetTop="0dp"
                    android:insetBottom="0dp"
                    android:minWidth="0dp"
                    android:padding="0dp"
                    android:text="+30'"
                    android:textSize="11sp" />

                <Button
                    android:id="@+id/btnQuickAdd1h"
                    style="?android:attr/buttonStyleSmall"
                    android:layout_width="0dp"
                    android:layout_height="32dp"
                    android:layout_weight="1"
                    android:insetTop="0dp"
                    android:insetBottom="0dp"
                    android:minWidth="0dp"
                    android:padding="0dp"
                    android:text="+1&quot;"
                    android:textSize="11sp" />
            </LinearLayout>

            <LinearLayout
                android:layout_width="match_parent"
                android:layout_height="wrap_content"
                android:gravity="center_vertical"
                android:orientation="horizontal">

                <EditText
                    android:id="@+id/etAddHours"
                    android:layout_width="0dp"
                    android:layout_height="wrap_content"
                    android:layout_weight="1"
                    android:hint="Hours (&quot;)"
                    android:inputType="number"
                    android:maxLines="1" />

                <EditText
                    android:id="@+id/etAddMinutes"
                    android:layout_width="0dp"
                    android:layout_height="wrap_content"
                    android:layout_marginStart="6dp"
                    android:layout_weight="1"
                    android:hint="Minutes (')"
                    android:inputType="number"
                    android:maxLines="1" />

                <Button
                    android:id="@+id/btnAddTimeChunk"
                    style="?android:attr/buttonStyleSmall"
                    android:layout_width="wrap_content"
                    android:layout_height="38dp"
                    android:layout_marginStart="6dp"
                    android:text="+ Add"
                    android:textAllCaps="false" />
            </LinearLayout>
        </LinearLayout>

        <!-- NUMERIC (PAGES / COUNT) INPUT SECTION -->
        <LinearLayout
            android:id="@+id/llNumberInputContainer"
            android:layout_width="match_parent"
            android:layout_height="wrap_content"
            android:orientation="vertical"
            android:visibility="gone">

            <LinearLayout
                android:layout_width="match_parent"
                android:layout_height="wrap_content"
                android:layout_marginBottom="6dp"
                android:orientation="horizontal"
                android:weightSum="4">

                <Button
                    android:id="@+id/btnQuickNum1"
                    style="?android:attr/buttonStyleSmall"
                    android:layout_width="0dp"
                    android:layout_height="32dp"
                    android:layout_marginEnd="4dp"
                    android:layout_weight="1"
                    android:text="+1" />

                <Button
                    android:id="@+id/btnQuickNum2"
                    style="?android:attr/buttonStyleSmall"
                    android:layout_width="0dp"
                    android:layout_height="32dp"
                    android:layout_marginEnd="4dp"
                    android:layout_weight="1"
                    android:text="+2" />

                <Button
                    android:id="@+id/btnQuickNum4"
                    style="?android:attr/buttonStyleSmall"
                    android:layout_width="0dp"
                    android:layout_height="32dp"
                    android:layout_marginEnd="4dp"
                    android:layout_weight="1"
                    android:text="+4" />

                <Button
                    android:id="@+id/btnQuickNum10"
                    style="?android:attr/buttonStyleSmall"
                    android:layout_width="0dp"
                    android:layout_height="32dp"
                    android:layout_weight="1"
                    android:text="+10" />
            </LinearLayout>

            <LinearLayout
                android:layout_width="match_parent"
                android:layout_height="wrap_content"
                android:gravity="center_vertical"
                android:orientation="horizontal">

                <EditText
                    android:id="@+id/etAddNumericValue"
                    android:layout_width="0dp"
                    android:layout_height="wrap_content"
                    android:layout_weight="1"
                    android:hint="Amount (e.g. 4)"
                    android:inputType="number"
                    android:maxLines="1" />

                <Button
                    android:id="@+id/btnAddNumericChunk"
                    style="?android:attr/buttonStyleSmall"
                    android:layout_width="wrap_content"
                    android:layout_height="38dp"
                    android:layout_marginStart="6dp"
                    android:text="+ Add"
                    android:textAllCaps="false" />
            </LinearLayout>
        </LinearLayout>

        <!-- Undo / Clear Row -->
        <LinearLayout
            android:layout_width="match_parent"
            android:layout_height="wrap_content"
            android:layout_marginTop="8dp"
            android:orientation="horizontal">

            <Button
                android:id="@+id/btnUndoLearningEntry"
                style="?android:attr/buttonStyleSmall"
                android:layout_width="0dp"
                android:layout_height="34dp"
                android:layout_marginEnd="4dp"
                android:layout_weight="1"
                android:text="Undo last"
                android:textAllCaps="false" />

            <Button
                android:id="@+id/btnClearLearningEntries"
                style="?android:attr/buttonStyleSmall"
                android:layout_width="0dp"
                android:layout_height="34dp"
                android:layout_marginStart="4dp"
                android:layout_weight="1"
                android:text="Clear"
                android:textAllCaps="false" />
        </LinearLayout>

        <!-- Target & Optional Raw Override -->
        <EditText
            android:id="@+id/etEditMetricTarget"
            android:layout_width="match_parent"
            android:layout_height="wrap_content"
            android:layout_marginTop="10dp"
            android:hint="Target (e.g. 20', 2&quot;, 4 str., 2, or empty)"
            android:inputType="text"
            android:maxLines="1"
            android:textSize="12sp" />

        <EditText
            android:id="@+id/etEditMetricCustomRaw"
            android:layout_width="match_parent"
            android:layout_height="wrap_content"
            android:layout_marginTop="4dp"
            android:hint="Optional custom raw text override (leave empty for auto)"
            android:inputType="text"
            android:maxLines="1"
            android:textSize="12sp" />

    </LinearLayout>
</ScrollView>
'@

# --- dialog_add_learning_item.xml ---
Write-Utf8File -FilePath (Join-Path $LayoutDir "dialog_add_learning_item.xml") -Content @'
<?xml version="1.0" encoding="utf-8"?>
<LinearLayout xmlns:android="http://schemas.android.com/apk/res/android"
    android:layout_width="match_parent"
    android:layout_height="wrap_content"
    android:orientation="vertical"
    android:padding="14dp">

    <TextView
        android:id="@+id/tvAddLearningItemHeader"
        android:layout_width="match_parent"
        android:layout_height="wrap_content"
        android:layout_marginBottom="8dp"
        android:text="Add Activity Row"
        android:textSize="15sp"
        android:textStyle="bold" />

    <Spinner
        android:id="@+id/spAddLearningCategory"
        android:layout_width="match_parent"
        android:layout_height="40dp"
        android:layout_marginBottom="6dp" />

    <Spinner
        android:id="@+id/spAddLearningSubcategory"
        android:layout_width="match_parent"
        android:layout_height="40dp"
        android:layout_marginBottom="8dp" />

    <EditText
        android:id="@+id/etAddLearningActivityName"
        android:layout_width="match_parent"
        android:layout_height="wrap_content"
        android:hint="Activity name (e.g. Kurs, Ksi{{u0105}}{{u017C}}ka, P+R)"
        android:inputType="textCapSentences"
        android:maxLines="1" />

    <EditText
        android:id="@+id/etAddLearningTarget"
        android:layout_width="match_parent"
        android:layout_height="wrap_content"
        android:layout_marginTop="6dp"
        android:hint="Target (e.g. 20', 4 str., 2, or empty)"
        android:inputType="text"
        android:maxLines="1"
        android:text="20'" />

</LinearLayout>
'@

# --- activity_daily_stats.xml (updated to include rvLearningExcel) ---
Write-Utf8File -FilePath $DailyStatsXmlPath -Content @'
<?xml version="1.0" encoding="utf-8"?>
<LinearLayout xmlns:android="http://schemas.android.com/apk/res/android"
    xmlns:app="http://schemas.android.com/apk/res-auto"
    android:id="@+id/dailyStatsRoot"
    android:layout_width="match_parent"
    android:layout_height="match_parent"
    android:background="#000000"
    android:orientation="vertical">

    <!-- Top Toolbar -->
    <LinearLayout
        android:id="@+id/dailyStatsToolbar"
        android:layout_width="match_parent"
        android:layout_height="48dp"
        android:background="#0A6E0A"
        android:gravity="center_vertical"
        android:orientation="horizontal"
        android:paddingStart="6dp"
        android:paddingEnd="6dp">

        <Button
            android:id="@+id/btnDailyStatsBack"
            style="?android:attr/buttonStyleSmall"
            android:layout_width="38dp"
            android:layout_height="36dp"
            android:insetTop="0dp"
            android:insetBottom="0dp"
            android:minWidth="0dp"
            android:minHeight="0dp"
            android:padding="0dp"
            android:text="&#x2190;"
            android:textColor="#FFFFFF"
            android:textSize="18sp"
            android:textStyle="bold"
            app:backgroundTint="@null" />

        <TextView
            android:id="@+id/tvDailyStatsTitle"
            android:layout_width="0dp"
            android:layout_height="wrap_content"
            android:layout_marginStart="8dp"
            android:layout_weight="1"
            android:ellipsize="end"
            android:maxLines="1"
            android:text="Daily stats"
            android:textColor="#FFFFFF"
            android:textSize="16sp"
            android:textStyle="bold" />

        <Button
            android:id="@+id/btnDailyStatsAdd"
            style="?android:attr/buttonStyleSmall"
            android:layout_width="wrap_content"
            android:layout_height="32dp"
            android:layout_marginEnd="4dp"
            android:insetTop="0dp"
            android:insetBottom="0dp"
            android:minWidth="0dp"
            android:minHeight="0dp"
            android:paddingStart="10dp"
            android:paddingTop="0dp"
            android:paddingEnd="10dp"
            android:paddingBottom="0dp"
            android:text="+ Add"
            android:textColor="#FFFFFF"
            android:textSize="11sp"
            app:backgroundTint="@null" />

        <Button
            android:id="@+id/btnDailyStatsMenu"
            style="?android:attr/buttonStyleSmall"
            android:layout_width="36dp"
            android:layout_height="36dp"
            android:insetTop="0dp"
            android:insetBottom="0dp"
            android:minWidth="0dp"
            android:minHeight="0dp"
            android:padding="0dp"
            android:text="&#x22EE;"
            android:textColor="#FFFFFF"
            android:textSize="18sp"
            android:textStyle="bold"
            app:backgroundTint="@null" />
    </LinearLayout>

    <!-- Date Selector Bar -->
    <LinearLayout
        android:id="@+id/dailyStatsDateBar"
        android:layout_width="match_parent"
        android:layout_height="wrap_content"
        android:background="#141414"
        android:gravity="center_vertical"
        android:orientation="horizontal"
        android:paddingStart="8dp"
        android:paddingTop="5dp"
        android:paddingEnd="8dp"
        android:paddingBottom="5dp">

        <Button
            android:id="@+id/btnDailyStatsPrevDay"
            style="?android:attr/buttonStyleSmall"
            android:layout_width="34dp"
            android:layout_height="30dp"
            android:insetTop="0dp"
            android:insetBottom="0dp"
            android:minWidth="0dp"
            android:minHeight="0dp"
            android:padding="0dp"
            android:text="&lt;"
            android:textSize="13sp"
            android:textStyle="bold"
            app:backgroundTint="@null" />

        <TextView
            android:id="@+id/tvDailyStatsDate"
            android:layout_width="0dp"
            android:layout_height="wrap_content"
            android:layout_weight="1"
            android:gravity="center"
            android:paddingTop="4dp"
            android:paddingBottom="4dp"
            android:text="Today &#x2022; 21.12.26"
            android:textColor="#26A69A"
            android:textSize="13sp"
            android:textStyle="bold" />

        <Button
            android:id="@+id/btnDailyStatsNextDay"
            style="?android:attr/buttonStyleSmall"
            android:layout_width="34dp"
            android:layout_height="30dp"
            android:layout_marginEnd="6dp"
            android:insetTop="0dp"
            android:insetBottom="0dp"
            android:minWidth="0dp"
            android:minHeight="0dp"
            android:padding="0dp"
            android:text="&gt;"
            android:textSize="13sp"
            android:textStyle="bold"
            app:backgroundTint="@null" />

        <Button
            android:id="@+id/btnDailyStatsToday"
            style="?android:attr/buttonStyleSmall"
            android:layout_width="wrap_content"
            android:layout_height="30dp"
            android:insetTop="0dp"
            android:insetBottom="0dp"
            android:minWidth="0dp"
            android:minHeight="0dp"
            android:paddingStart="10dp"
            android:paddingTop="0dp"
            android:paddingEnd="10dp"
            android:paddingBottom="0dp"
            android:text="Today"
            android:textSize="11sp"
            app:backgroundTint="@null" />
    </LinearLayout>

    <!-- 5 Sections Bar -->
    <LinearLayout
        android:id="@+id/dailyStatsSectionsBar"
        android:layout_width="match_parent"
        android:layout_height="wrap_content"
        android:background="#141414"
        android:orientation="vertical"
        android:paddingStart="8dp"
        android:paddingTop="2dp"
        android:paddingEnd="8dp"
        android:paddingBottom="6dp">

        <LinearLayout
            android:layout_width="match_parent"
            android:layout_height="wrap_content"
            android:orientation="horizontal"
            android:weightSum="3">

            <Button
                android:id="@+id/btnSectionGeneral"
                style="?android:attr/buttonStyleSmall"
                android:layout_width="0dp"
                android:layout_height="32dp"
                android:layout_marginEnd="4dp"
                android:layout_weight="1"
                android:insetTop="0dp"
                android:insetBottom="0dp"
                android:maxLines="1"
                android:minHeight="0dp"
                android:padding="2dp"
                android:text="General stats"
                android:textAllCaps="false"
                android:textSize="11sp"
                app:backgroundTint="@null" />

            <Button
                android:id="@+id/btnSectionLearning"
                style="?android:attr/buttonStyleSmall"
                android:layout_width="0dp"
                android:layout_height="32dp"
                android:layout_marginEnd="4dp"
                android:layout_weight="1"
                android:insetTop="0dp"
                android:insetBottom="0dp"
                android:maxLines="1"
                android:minHeight="0dp"
                android:padding="2dp"
                android:text="Learning"
                android:textAllCaps="false"
                android:textSize="11sp"
                app:backgroundTint="@null" />

            <Button
                android:id="@+id/btnSectionReading"
                style="?android:attr/buttonStyleSmall"
                android:layout_width="0dp"
                android:layout_height="32dp"
                android:layout_weight="1"
                android:insetTop="0dp"
                android:insetBottom="0dp"
                android:maxLines="1"
                android:minHeight="0dp"
                android:padding="2dp"
                android:text="Reading books"
                android:textAllCaps="false"
                android:textSize="11sp"
                app:backgroundTint="@null" />
        </LinearLayout>

        <LinearLayout
            android:layout_width="match_parent"
            android:layout_height="wrap_content"
            android:layout_marginTop="4dp"
            android:orientation="horizontal"
            android:weightSum="2">

            <Button
                android:id="@+id/btnSectionHobby"
                style="?android:attr/buttonStyleSmall"
                android:layout_width="0dp"
                android:layout_height="32dp"
                android:layout_marginEnd="4dp"
                android:layout_weight="1"
                android:insetTop="0dp"
                android:insetBottom="0dp"
                android:maxLines="1"
                android:minHeight="0dp"
                android:padding="2dp"
                android:text="Hobby"
                android:textAllCaps="false"
                android:textSize="11sp"
                app:backgroundTint="@null" />

            <Button
                android:id="@+id/btnSectionGaming"
                style="?android:attr/buttonStyleSmall"
                android:layout_width="0dp"
                android:layout_height="32dp"
                android:layout_weight="1"
                android:insetTop="0dp"
                android:insetBottom="0dp"
                android:maxLines="1"
                android:minHeight="0dp"
                android:padding="2dp"
                android:text="Gaming"
                android:textAllCaps="false"
                android:textSize="11sp"
                app:backgroundTint="@null" />
        </LinearLayout>
    </LinearLayout>

    <!-- Active Section Info & Quick Sync/Total Strip -->
    <LinearLayout
        android:id="@+id/dailyStatsSummaryBar"
        android:layout_width="match_parent"
        android:layout_height="wrap_content"
        android:background="#1B1B1B"
        android:gravity="center_vertical"
        android:orientation="horizontal"
        android:paddingStart="10dp"
        android:paddingTop="4dp"
        android:paddingEnd="10dp"
        android:paddingBottom="4dp">

        <TextView
            android:id="@+id/tvSectionStatsInfo"
            android:layout_width="0dp"
            android:layout_height="wrap_content"
            android:layout_weight="1"
            android:text="General stats | Checked: 0/0"
            android:textColor="#B0B0B0"
            android:textSize="11sp" />

        <Button
            android:id="@+id/btnSectionQuickAction"
            style="?android:attr/buttonStyleSmall"
            android:layout_width="wrap_content"
            android:layout_height="26dp"
            android:insetTop="0dp"
            android:insetBottom="0dp"
            android:minWidth="0dp"
            android:minHeight="0dp"
            android:paddingStart="8dp"
            android:paddingTop="0dp"
            android:paddingEnd="8dp"
            android:paddingBottom="0dp"
            android:text="Sync Totals"
            android:textAllCaps="false"
            android:textSize="10sp"
            app:backgroundTint="@null" />
    </LinearLayout>

    <!-- Checklist RecyclerView (General stats, Reading books, Hobby, Gaming) -->
    <androidx.recyclerview.widget.RecyclerView
        android:id="@+id/rvDailyStats"
        android:layout_width="match_parent"
        android:layout_height="0dp"
        android:layout_weight="1"
        android:scrollbars="vertical" />

    <!-- Learning Excel Table RecyclerView -->
    <androidx.recyclerview.widget.RecyclerView
        android:id="@+id/rvLearningExcel"
        android:layout_width="match_parent"
        android:layout_height="0dp"
        android:layout_weight="1"
        android:padding="4dp"
        android:clipToPadding="false"
        android:scrollbars="vertical"
        android:visibility="gone" />

</LinearLayout>
'@

# ==============================================================================
# 6. Updated DailyStatsActivity.java
# ==============================================================================

Write-Utf8File -FilePath $DailyStatsActPath -Content @'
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
            learningAdapter.setTable(currentLearningTable);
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
            info.append("Suma: ").append(totalMins > 0 ? StatsDurationParser.formatMinutes(totalMins) : "0'")
                .append("/3\"");
            if (totalPages > 0) {
                info.append(" | ").append(totalPages).append(" str.");
            }
            info.append(" | Entries: ").append(loggedCells).append(" (").append(savedTag).append(")");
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
        boolean darkStyle = DailyStatsStorage.isOriginalDarkStyle(this);
        adapter.setOriginalDarkStyle(darkStyle);
        learningAdapter.setUseExcelColors(darkStyle);

        if (darkStyle) {
            int greenHeader = Color.parseColor("#0A6E0A");
            int blackBg = Color.parseColor("#000000");
            int barBg = Color.parseColor("#141414");
            int subBarBg = Color.parseColor("#1B1B1B");
            int textLight = Color.parseColor("#FFFFFF");
            int textSecondary = Color.parseColor("#B0B0B0");
            int btnDarkBg = Color.parseColor("#252525");

            rootLayout.setBackgroundColor(blackBg);
            toolbarLayout.setBackgroundColor(greenHeader);
            dateBarLayout.setBackgroundColor(barBg);
            sectionsBarLayout.setBackgroundColor(barBg);
            summaryBarLayout.setBackgroundColor(subBarBg);

            tvToolbarTitle.setTextColor(textLight);
            tvDateDisplay.setTextColor(Color.parseColor("#26A69A"));
            tvSectionStatsInfo.setTextColor(textSecondary);

            styleCompactControlButton(btnBack, greenHeader, textLight);
            styleCompactControlButton(btnAddItem, Color.parseColor("#0D520D"), textLight);
            styleCompactControlButton(btnMenu, greenHeader, textLight);

            styleCompactControlButton(btnPrevDay, btnDarkBg, textLight);
            styleCompactControlButton(btnNextDay, btnDarkBg, textLight);
            styleCompactControlButton(btnToday, btnDarkBg, textLight);
            styleCompactControlButton(btnQuickAction, Color.parseColor("#1E3A2F"), textLight);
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
        boolean darkStyle = DailyStatsStorage.isOriginalDarkStyle(this);
        int activeBg = darkStyle
                ? Color.parseColor("#0A6E0A")
                : AppSettings.getAppColorByKey(this, AppColorConfig.KEY_ACCENT);
        int inactiveBg = darkStyle
                ? Color.parseColor("#242424")
                : AppSettings.getAppColorByKey(this, AppColorConfig.KEY_CARD_BG);
        int activeBorder = darkStyle
                ? Color.parseColor("#4CAF50")
                : AppSettings.getAppColorByKey(this, AppColorConfig.KEY_ACCENT);
        int inactiveBorder = darkStyle
                ? Color.parseColor("#3D3D3D")
                : AppSettings.getAppColorByKey(this, AppColorConfig.KEY_DIVIDER);
        int activeText = Color.WHITE;
        int inactiveText = darkStyle
                ? Color.parseColor("#CCCCCC")
                : AppSettings.getAppColorByKey(this, AppColorConfig.KEY_PRIMARY_TEXT);

        for (Map.Entry<DailyStatSection, Button> entry : sectionButtons.entrySet()) {
            DailyStatSection sec = entry.getKey();
            Button btn = entry.getValue();
            boolean isActive = (sec == activeSection);

            GradientDrawable gd = new GradientDrawable();
            gd.setCornerRadius(10f);
            gd.setColor(isActive ? activeBg : inactiveBg);
            gd.setStroke(isActive ? 3 : 1, isActive ? activeBorder : inactiveBorder);
            btn.setBackgroundTintList(null);
            btn.setBackground(gd);
            btn.setTextColor(isActive ? activeText : inactiveText);
            btn.setTypeface(null, isActive ? Typeface.BOLD : Typeface.NORMAL);
        }
    }

    // =========================================================================
    // LEARNING EXCEL DIALOGS (CHAINED TIME ADDITION: 18'/20' -> 18' + 7' = 25'/20')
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

        // Work on a draft copy so Cancel discards changes safely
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

            int activeBg = Color.parseColor("#0A6E0A");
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

        // Quick Time Buttons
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

        // Quick Numeric Buttons (Pages / Count)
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
                    // Auto-apply any unsubmitted value left in input fields when tapping Save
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
        menu.getMenu().add(0, 9, 8, DailyStatsStorage.isOriginalDarkStyle(this)
                ? "Switch to App Theme colors"
                : "Switch to Original / Excel Style");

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
                    boolean nextDark = !DailyStatsStorage.isOriginalDarkStyle(this);
                    DailyStatsStorage.setOriginalDarkStyle(this, nextDark);
                    applyStyle();
                    return true;
                default:
                    return false;
            }
        });
        menu.show();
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
            learningAdapter.setTable(currentLearningTable);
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
                        learningAdapter.setTable(currentLearningTable);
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

        // Sync individual Learning topics into General stats under Nauka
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

# ==============================================================================
# 7. Update Unit Tests
# ==============================================================================

Write-Utf8File -FilePath $DailyStatsTestPath -Content @'
package com.lukaszjag.diet_tracker_android;

import static org.junit.Assert.assertEquals;
import static org.junit.Assert.assertFalse;
import static org.junit.Assert.assertTrue;

import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.ColorNoteParser;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.DailyStatItem;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.StatsDurationParser;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.learning.LearningExcelTable;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.learning.LearningExcelTemplateProvider;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.learning.LearningMetric;

import org.junit.Test;

import java.util.List;

public class DailyStatsToolsTest {

    @Test
    public void durationParsingMatchesOriginalFormats() {
        assertEquals(72, StatsDurationParser.parseDurationMinutes("-> 1\"12'"));
        assertEquals(71, StatsDurationParser.parseDurationMinutes("-> 48' + 23' = 1\"11'"));
        assertEquals(71, StatsDurationParser.parseDurationMinutes("-> 48' + 23'"));
        assertEquals(12, StatsDurationParser.parseDurationMinutes("-> 12'"));
        assertEquals(72, StatsDurationParser.parseDurationMinutes("-> 1\"12'/20'"));
        assertEquals(0, StatsDurationParser.parseDurationMinutes("-> /20'"));
        assertEquals(0, StatsDurationParser.parseDurationMinutes("-> 4/4 str."));
        assertEquals("+1\"", StatsDurationParser.formatSignedMinutes(72 - 12));
    }

    @Test
    public void colorNoteParserPreservesMultilineAndCheckedState() {
        String sample = "[ ] Czas nauki:\n-> 1\"12'\nCzas hobby:\n-> 48'\n[V] 2. Hobby -> 1\"11'/20'\n";
        List<DailyStatItem> parsed = ColorNoteParser.parse(sample);

        assertEquals(2, parsed.size());
        assertFalse(parsed.get(0).isChecked());
        assertTrue(parsed.get(0).getText().contains("Czas hobby:"));
        assertTrue(parsed.get(1).isChecked());
        assertEquals("2. Hobby -> 1\"11'/20'", parsed.get(1).getText());
    }

    @Test
    public void learningMetricChainedTimeAdditionMatchesSpec() {
        LearningMetric m = new LearningMetric(LearningMetric.MetricType.TIME, "20'");
        assertEquals("/20'", m.getDisplayText());
        assertFalse(m.isTargetMet());

        m.addEntry(18);
        assertEquals("18'/20'", m.getDisplayText());
        assertEquals(18, m.getLoggedMinutes());
        assertFalse(m.isTargetMet());

        m.addEntry(7);
        assertEquals("18' + 7' = 25'/20'", m.getDisplayText());
        assertEquals(25, m.getLoggedMinutes());
        assertTrue(m.isTargetMet());

        LearningMetric blankMetric = new LearningMetric(LearningMetric.MetricType.TIME, "");
        blankMetric.addEntry(18);
        assertEquals("18'", blankMetric.getDisplayText());
        blankMetric.addEntry(7);
        assertEquals("18' + 7' = 25'", blankMetric.getDisplayText());

        LearningMetric twoHourTest = new LearningMetric(LearningMetric.MetricType.TIME, "2\"");
        twoHourTest.addEntry(72);
        twoHourTest.addEntry(48);
        assertEquals("1\"12' + 48' = 2\"/2\"", twoHourTest.getDisplayText());
        assertTrue(twoHourTest.isTargetMet());
    }

    @Test
    public void learningExcelTemplateHasAll16Categories() {
        LearningExcelTable table = LearningExcelTemplateProvider.buildDefaultExcelTable();
        assertEquals(16, table.getCategories().size());
        assertEquals(15, table.getCategories().get(14).getNumber());
        assertTrue(table.getCategories().get(14).getName().contains("UWR"));
        assertEquals(16, table.getCategories().get(15).getNumber());
    }
}
'@

Write-Host ""
Write-Host "=================================================================" -ForegroundColor Cyan
Write-Host " Learning Excel table upgrade applied cleanly!                   " -ForegroundColor Cyan
Write-Host "=================================================================" -ForegroundColor Cyan
Write-Host "Next step:" -ForegroundColor Yellow
Write-Host "  cd ..\.." -ForegroundColor White
Write-Host "  .\gradlew.bat testDebugUnitTest assembleDebug" -ForegroundColor White