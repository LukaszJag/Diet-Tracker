# ==============================================================================
# upgrade_gaming_feature.ps1
# Run from:
#   F:\Linux-Windows-Files\1-learning\1-Java-Ecosystem\1-Projects\Diet_Tracker\Diet-Tracker\projects\Android-version\powershell-scripts\current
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

function Replace-ExactBlock {
    param(
        [Parameter(Mandatory = $true)][string]$SourceText,
        [Parameter(Mandatory = $true)][string]$OldBlock,
        [Parameter(Mandatory = $true)][string]$NewBlock,
        [Parameter(Mandatory = $true)][string]$Label
    )
    $oldNorm = (Decode-UnicodePlaceholders -Text $OldBlock).Replace("`r`n", "`n")
    $newNorm = (Decode-UnicodePlaceholders -Text $NewBlock).Replace("`r`n", "`n")
    if (-not $SourceText.Contains($oldNorm)) {
        throw "Could not find expected block [$Label]"
    }
    return $SourceText.Replace($oldNorm, $newNorm)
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

$ToolsPkgDir    = Join-MultiPath $AppRoot @("src", "main", "java", "com", "lukaszjag", "diet_tracker_android", "tools", "daily_stats_tools")
$LearningPkgDir = Join-Path $ToolsPkgDir "learning"
$GeneralPkgDir  = Join-Path $ToolsPkgDir "general"
$GamingPkgDir   = Join-Path $ToolsPkgDir "gaming"
$GuiPkgDir      = Join-MultiPath $AppRoot @("src", "main", "java", "com", "lukaszjag", "diet_tracker_android", "gui", "daily_stats")
$TestDir        = Join-MultiPath $AppRoot @("src", "test", "java", "com", "lukaszjag", "diet_tracker_android")

$TablePath      = Join-Path $LearningPkgDir "LearningExcelTable.java"
$SyncHelperPath = Join-Path $GeneralPkgDir "GeneralStatsSyncHelper.java"
$GamingTempPath = Join-Path $GamingPkgDir "GamingTemplateProvider.java"
$GamingStorPath = Join-Path $GamingPkgDir "GamingStorage.java"
$AdapterPath    = Join-Path $GuiPkgDir "LearningExcelAdapter.java"
$ActPath        = Join-Path $GuiPkgDir "DailyStatsActivity.java"
$TestPath       = Join-Path $TestDir "DailyStatsToolsTest.java"

if (-not (Test-Path $SyncHelperPath)) {
    throw "GeneralStatsSyncHelper.java not found. Please run connect_learning_to_general_stats.ps1 first."
}

Write-Host "Using App Root: $AppRoot" -ForegroundColor Cyan

# 2. Backup modified files
$Timestamp = Get-Date -Format "yyyyMMdd_HHmmss"
$BackupDir = Join-MultiPath $ScriptDir @("backups", "gaming_upgrade_$Timestamp")
New-Item -ItemType Directory -Path $BackupDir -Force | Out-Null

foreach ($f in @($TablePath, $SyncHelperPath, $GamingTempPath, $GamingStorPath, $AdapterPath, $ActPath, $TestPath)) {
    Backup-IfExists -SourceFile $f -AppRoot $AppRoot -BackupRoot $BackupDir
}
Write-Host "[BACKUP] Created backup at $BackupDir" -ForegroundColor Yellow

# ==============================================================================
# 3. Create GamingTemplateProvider.java & GamingStorage.java
# ==============================================================================
Write-Utf8File -FilePath $GamingTempPath -Content @'
package com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.gaming;

import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.learning.LearningCategory;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.learning.LearningExcelTable;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.learning.LearningSubcategory;

import java.util.ArrayList;
import java.util.Collections;
import java.util.List;

public class GamingTemplateProvider {

    public static LearningExcelTable buildDefaultGamingTable() {
        List<LearningSubcategory> games = new ArrayList<>();
        LearningCategory category = new LearningCategory(1, "Gry", "#595959", false, games);

        LearningExcelTable table = new LearningExcelTable(Collections.singletonList(category), "");
        table.setGamingMode(true);
        table.setTopBannerText(LearningExcelTable.DEFAULT_GAMING_TOP_BANNER);
        table.setTopTotalTarget(LearningExcelTable.DEFAULT_GAMING_TOTAL_TARGET);
        return table;
    }
}
'@

Write-Utf8File -FilePath $GamingStorPath -Content @'
package com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.gaming;

import android.content.Context;
import android.util.Log;

import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.ColorNoteParser;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.DailyStatItem;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.DailyStatsTemplateProvider;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.StatsDurationParser;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.learning.LearningActivityRow;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.learning.LearningCategory;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.learning.LearningExcelTable;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.learning.LearningMetric;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.learning.LearningSubcategory;

import org.json.JSONObject;

import java.io.ByteArrayOutputStream;
import java.io.File;
import java.io.FileInputStream;
import java.io.FileOutputStream;
import java.nio.charset.StandardCharsets;
import java.util.Collections;
import java.util.List;
import java.util.regex.Matcher;
import java.util.regex.Pattern;

public class GamingStorage {

    private static final String TAG = "GamingStorage";
    private static final String DIR_NAME = "daily_stats/gaming_excel";
    private static final String TEMPLATE_DIR = "daily_stats/templates";
    private static final String TEMPLATE_FILE = "gaming_excel_template.json";
    private static final Pattern NUMBERED_GAME_PATTERN = Pattern.compile("^(\\d+)\\.\\s*(.+)$");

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
                loaded.setGamingMode(true);
                return loaded;
            }
        }
        LearningExcelTable fresh = loadTemplate(context).copyBlank();
        fresh.setGamingMode(true);
        return fresh;
    }

    public static void saveTable(Context context, String sqlDate, LearningExcelTable table) {
        if (table == null) return;
        table.setGamingMode(true);
        writeTable(getDayFile(context, sqlDate), table);
    }

    public static LearningExcelTable loadTemplate(Context context) {
        File tFile = getTemplateFile(context);
        if (tFile.exists()) {
            LearningExcelTable loaded = readTable(tFile);
            if (loaded != null && !loaded.getCategories().isEmpty()) {
                loaded.setGamingMode(true);
                return loaded;
            }
        }
        return GamingTemplateProvider.buildDefaultGamingTable();
    }

    public static void saveAsTemplate(Context context, LearningExcelTable currentTable) {
        if (currentTable == null) return;
        LearningExcelTable blank = currentTable.copyBlank();
        blank.setGamingMode(true);
        writeTable(getTemplateFile(context), blank);
    }

    public static LearningExcelTable resetDayToTemplate(Context context, String sqlDate) {
        File file = getDayFile(context, sqlDate);
        if (file.exists()) {
            file.delete();
        }
        LearningExcelTable fresh = loadTemplate(context).copyBlank();
        fresh.setGamingMode(true);
        return fresh;
    }

    public static void resetCustomTemplateToDefault(Context context) {
        File tFile = getTemplateFile(context);
        if (tFile.exists()) {
            tFile.delete();
        }
    }

    public static LearningExcelTable importFromColorNoteText(String rawText) {
        LearningExcelTable table = GamingTemplateProvider.buildDefaultGamingTable();
        List<LearningSubcategory> games = table.getCategories().get(0).getSubcategories();

        List<DailyStatItem> items = ColorNoteParser.parse(rawText);
        int autoNum = 1;
        for (DailyStatItem item : items) {
            if (item.isPureSeparatorLine() || item.isSummaryOrHeaderBlock()) continue;
            String trimmed = item.getText().trim();
            if (trimmed.isEmpty() || trimmed.equalsIgnoreCase("Granie")) continue;

            String[] lines = trimmed.split("\n", -1);
            String first = lines[0].trim();
            String num = String.valueOf(autoNum);
            String name = first;

            Matcher m = NUMBERED_GAME_PATTERN.matcher(first);
            if (m.matches()) {
                num = m.group(1);
                name = m.group(2).trim();
            }
            autoNum++;

            String target = "x'";
            int loggedMins = 0;
            if (lines.length > 1) {
                String timeLine = lines[1].trim();
                int slashIdx = timeLine.indexOf('/');
                if (slashIdx >= 0 && slashIdx + 1 < timeLine.length()) {
                    target = timeLine.substring(slashIdx + 1).trim();
                }
                loggedMins = StatsDurationParser.parseDurationMinutes(timeLine);
            }

            LearningMetric metric = new LearningMetric(LearningMetric.MetricType.TIME, target);
            if (loggedMins > 0) {
                metric.addEntry(loggedMins);
            }
            LearningSubcategory sub = new LearningSubcategory(
                    num, name,
                    Collections.singletonList(new LearningActivityRow("", null, Collections.singletonList(metric))));
            sub.setChecked(item.isChecked());
            games.add(sub);
        }
        return table;
    }

    public static String exportReadableText(String sqlDate, LearningExcelTable table) {
        if (table == null) return "";
        StringBuilder sb = new StringBuilder();
        sb.append("[ ] ").append(table.getTopBannerText()).append("\n");
        sb.append("[ ] ").append(DailyStatsTemplateProvider.formatSqlDateToShort(sqlDate)).append("\n");
        String expr = table.getFormattedTimeExpression();
        String tgt = table.getTopTotalTarget();
        sb.append("[ ] ").append(table.getTopTotalLabel()).append("\n-> ")
          .append(expr).append(tgt.isEmpty() ? "" : "/" + tgt).append("\n");

        for (LearningCategory cat : table.getCategories()) {
            for (LearningSubcategory sub : cat.getSubcategories()) {
                sb.append(sub.isChecked() ? "[V] " : "[ ] ")
                  .append(sub.getNumber()).append(". ").append(sub.getName());
                for (LearningActivityRow act : sub.getActivities()) {
                    for (LearningMetric m : act.getMetrics()) {
                        sb.append("\n").append(m.getDisplayText());
                    }
                }
                sb.append("\n");
            }
        }
        if (!table.getComment().trim().isEmpty()) {
            sb.append("[ ] ").append(table.getKomentarzLabel()).append(":\n-> ").append(table.getComment().trim()).append("\n");
        }
        return sb.toString().trim();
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
            Log.e(TAG, "Failed to read Gaming table: " + file.getName(), e);
            return null;
        }
    }

    private static void writeTable(File file, LearningExcelTable table) {
        try (FileOutputStream fos = new FileOutputStream(file)) {
            fos.write(table.toJsonObject().toString(2).getBytes(StandardCharsets.UTF_8));
        } catch (Exception e) {
            Log.e(TAG, "Failed to write Gaming table: " + file.getName(), e);
        }
    }
}
'@

# ==============================================================================
# 4. Patch LearningExcelTable.java (adds gamingMode + chained display chunks)
# ==============================================================================
$tableContent = ([System.IO.File]::ReadAllText($TablePath, $Utf8NoBom)).Replace("`r`n", "`n")

$tableContent = Replace-ExactBlock -SourceText $tableContent -Label "Table import" `
    -OldBlock 'package com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.learning;

import org.json.JSONArray;' `
    -NewBlock 'package com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.learning;

import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.StatsDurationParser;

import org.json.JSONArray;'

$tableContent = Replace-ExactBlock -SourceText $tableContent -Label "Table constants & mode" `
    -OldBlock '    public static final String DEFAULT_GENERAL_TOP_BANNER = "Statystyki";
    public static final String DEFAULT_TOP_TOTAL_LABEL = "{{u0141}}{{u0105}}czny czas:";
    public static final String DEFAULT_TOP_TOTAL_TARGET = "3\"";' `
    -NewBlock '    public static final String DEFAULT_GENERAL_TOP_BANNER = "Statystyki";
    public static final String DEFAULT_GAMING_TOP_BANNER = "Granie";
    public static final String DEFAULT_TOP_TOTAL_LABEL = "{{u0141}}{{u0105}}czny czas:";
    public static final String DEFAULT_TOP_TOTAL_TARGET = "3\"";
    public static final String DEFAULT_GAMING_TOTAL_TARGET = "4\"";'

$tableContent = Replace-ExactBlock -SourceText $tableContent -Label "Table gamingMode field" `
    -OldBlock '    private boolean generalStatsMode = false;' `
    -NewBlock '    private boolean generalStatsMode = false;
    private boolean gamingMode = false;'

$tableContent = Replace-ExactBlock -SourceText $tableContent -Label "Table gamingMode getter/setter & banner/target" `
    -OldBlock '    public void setGeneralStatsMode(boolean generalStatsMode) {
        this.generalStatsMode = generalStatsMode;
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

    public String getTopBannerText() {
        if (topBannerText != null && !topBannerText.trim().isEmpty()) {
            return topBannerText;
        }
        return generalStatsMode ? DEFAULT_GENERAL_TOP_BANNER : DEFAULT_TOP_BANNER;
    }

    public void setTopBannerText(String topBannerText) {
        String fallback = generalStatsMode ? DEFAULT_GENERAL_TOP_BANNER : DEFAULT_TOP_BANNER;
        this.topBannerText = (topBannerText != null && !topBannerText.trim().isEmpty()) ? topBannerText : fallback;
    }

    public String getTopDateOverride() {
        return topDateOverride != null ? topDateOverride : "";
    }

    public void setTopDateOverride(String topDateOverride) {
        this.topDateOverride = topDateOverride != null ? topDateOverride.trim() : "";
    }

    public String getTopTotalLabel() {
        return (topTotalLabel != null && !topTotalLabel.trim().isEmpty()) ? topTotalLabel : DEFAULT_TOP_TOTAL_LABEL;
    }

    public void setTopTotalLabel(String topTotalLabel) {
        this.topTotalLabel = (topTotalLabel != null && !topTotalLabel.trim().isEmpty()) ? topTotalLabel : DEFAULT_TOP_TOTAL_LABEL;
    }

    public String getTopTotalTarget() {
        return topTotalTarget != null ? topTotalTarget : DEFAULT_TOP_TOTAL_TARGET;
    }' `
    -NewBlock '    public void setGeneralStatsMode(boolean generalStatsMode) {
        this.generalStatsMode = generalStatsMode;
    }

    public boolean isGamingMode() {
        return gamingMode;
    }

    public void setGamingMode(boolean gamingMode) {
        this.gamingMode = gamingMode;
        if (gamingMode && (DEFAULT_TOP_BANNER.equals(topBannerText) || DEFAULT_GENERAL_TOP_BANNER.equals(topBannerText))) {
            this.topBannerText = DEFAULT_GAMING_TOP_BANNER;
        }
        if (gamingMode && DEFAULT_TOP_TOTAL_TARGET.equals(topTotalTarget)) {
            this.topTotalTarget = DEFAULT_GAMING_TOTAL_TARGET;
        }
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

    public String getTopBannerText() {
        if (topBannerText != null && !topBannerText.trim().isEmpty()) {
            return topBannerText;
        }
        if (gamingMode) return DEFAULT_GAMING_TOP_BANNER;
        return generalStatsMode ? DEFAULT_GENERAL_TOP_BANNER : DEFAULT_TOP_BANNER;
    }

    public void setTopBannerText(String topBannerText) {
        String fallback = gamingMode ? DEFAULT_GAMING_TOP_BANNER
                : (generalStatsMode ? DEFAULT_GENERAL_TOP_BANNER : DEFAULT_TOP_BANNER);
        this.topBannerText = (topBannerText != null && !topBannerText.trim().isEmpty()) ? topBannerText : fallback;
    }

    public String getTopDateOverride() {
        return topDateOverride != null ? topDateOverride : "";
    }

    public void setTopDateOverride(String topDateOverride) {
        this.topDateOverride = topDateOverride != null ? topDateOverride.trim() : "";
    }

    public String getTopTotalLabel() {
        return (topTotalLabel != null && !topTotalLabel.trim().isEmpty()) ? topTotalLabel : DEFAULT_TOP_TOTAL_LABEL;
    }

    public void setTopTotalLabel(String topTotalLabel) {
        this.topTotalLabel = (topTotalLabel != null && !topTotalLabel.trim().isEmpty()) ? topTotalLabel : DEFAULT_TOP_TOTAL_LABEL;
    }

    public String getTopTotalTarget() {
        if (topTotalTarget != null) return topTotalTarget;
        return gamingMode ? DEFAULT_GAMING_TOTAL_TARGET : DEFAULT_TOP_TOTAL_TARGET;
    }'

$tableContent = Replace-ExactBlock -SourceText $tableContent -Label "Table display time chunks" `
    -OldBlock '    public int getTotalMinutes() {
        int sum = 0;
        for (LearningCategory cat : categories) {
            sum += cat.getTotalMinutes();
        }
        return sum;
    }' `
    -NewBlock '    public int getTotalMinutes() {
        int sum = 0;
        for (LearningCategory cat : categories) {
            sum += cat.getTotalMinutes();
        }
        return sum;
    }

    public int getTotalSubcategoryCount() {
        int count = 0;
        for (LearningCategory cat : categories) {
            count += cat.getSubcategories().size();
        }
        return count;
    }

    public List<Integer> getDisplayTimeChunks() {
        List<Integer> chunks = new ArrayList<>();
        List<LearningSubcategory> nonEmptySubs = new ArrayList<>();
        for (LearningCategory cat : categories) {
            if (generalStatsMode && cat.getNumber() <= 0) continue;
            for (LearningSubcategory sub : cat.getSubcategories()) {
                if (sub.getTotalMinutes() > 0) {
                    nonEmptySubs.add(sub);
                }
            }
        }
        if (nonEmptySubs.size() == 1) {
            LearningSubcategory only = nonEmptySubs.get(0);
            for (LearningActivityRow act : only.getActivities()) {
                for (LearningMetric m : act.getMetrics()) {
                    if (m.getType() == LearningMetric.MetricType.TIME) {
                        if (!m.getEntries().isEmpty()) {
                            for (int v : m.getEntries()) {
                                if (v > 0) chunks.add(v);
                            }
                        } else if (m.getLoggedMinutes() > 0) {
                            chunks.add(m.getLoggedMinutes());
                        }
                    }
                }
            }
        } else {
            for (LearningSubcategory sub : nonEmptySubs) {
                chunks.add(sub.getTotalMinutes());
            }
        }
        return chunks;
    }

    public String getFormattedTimeExpression() {
        List<Integer> chunks = getDisplayTimeChunks();
        if (chunks.isEmpty()) return "";
        if (chunks.size() == 1) {
            return StatsDurationParser.formatMinutes(chunks.get(0));
        }
        StringBuilder sb = new StringBuilder();
        int sum = 0;
        for (int i = 0; i < chunks.size(); i++) {
            int v = chunks.get(i);
            sum += v;
            if (i > 0) sb.append(" + ");
            sb.append(StatsDurationParser.formatMinutes(v));
        }
        sb.append(" = ").append(StatsDurationParser.formatMinutes(sum));
        return sb.toString();
    }'

$tableContent = Replace-ExactBlock -SourceText $tableContent -Label "Table copyBlank & copyWithData & JSON" `
    -OldBlock '        LearningExcelTable t = new LearningExcelTable(copied, "");
        t.setGeneralStatsMode(generalStatsMode);
        t.setTopBannerText(topBannerText);' `
    -NewBlock '        LearningExcelTable t = new LearningExcelTable(copied, "");
        t.setGeneralStatsMode(generalStatsMode);
        t.setGamingMode(gamingMode);
        t.setTopBannerText(topBannerText);'

$tableContent = Replace-ExactBlock -SourceText $tableContent -Label "Table copyWithData" `
    -OldBlock '        LearningExcelTable t = new LearningExcelTable(copied, comment);
        t.setGeneralStatsMode(generalStatsMode);
        t.setTopBannerText(topBannerText);' `
    -NewBlock '        LearningExcelTable t = new LearningExcelTable(copied, comment);
        t.setGeneralStatsMode(generalStatsMode);
        t.setGamingMode(gamingMode);
        t.setTopBannerText(topBannerText);'

$tableContent = Replace-ExactBlock -SourceText $tableContent -Label "Table toJsonObject" `
    -OldBlock '            obj.put("generalStatsMode", generalStatsMode);' `
    -NewBlock '            obj.put("generalStatsMode", generalStatsMode);
            obj.put("gamingMode", gamingMode);'

$tableContent = Replace-ExactBlock -SourceText $tableContent -Label "Table fromJsonObject" `
    -OldBlock '        table.setGeneralStatsMode(obj.optBoolean("generalStatsMode", false));' `
    -NewBlock '        table.setGeneralStatsMode(obj.optBoolean("generalStatsMode", false));
        table.setGamingMode(obj.optBoolean("gamingMode", false));'

[System.IO.File]::WriteAllText($TablePath, $tableContent.Replace("`n", "`r`n"), $Utf8NoBom)
Write-Host "[PATCH] Updated LearningExcelTable.java" -ForegroundColor Green

# ==============================================================================
# 5. Update GeneralStatsSyncHelper.java (Gaming + Learning chunk sync)
# ==============================================================================
Write-Utf8File -FilePath $SyncHelperPath -Content @'
package com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.general;

import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.StatsDurationParser;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.learning.LearningActivityRow;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.learning.LearningCategory;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.learning.LearningExcelTable;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.learning.LearningMetric;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.learning.LearningSubcategory;

import java.util.ArrayList;
import java.util.List;
import java.util.Locale;

public class GeneralStatsSyncHelper {

    public static void syncLearningIntoGeneralStats(
            LearningExcelTable learningTable,
            LearningExcelTable generalTable) {

        if (learningTable == null || generalTable == null) return;

        // 1. Update top "Czas nauki:" summary metric preserving chunks (e.g. 1" + 15' = 1"15')
        List<Integer> learningChunks = learningTable.getDisplayTimeChunks();
        LearningMetric czasNauki = generalTable.getCzasNaukiMetric();
        czasNauki.clearLogged();
        for (int v : learningChunks) {
            if (v > 0) czasNauki.addEntry(v);
        }

        // 2. Sync matching categories (1..16) and subcategories into General stats -> Nauka
        for (LearningCategory genCat : generalTable.getCategories()) {
            if (genCat.getNumber() <= 0) continue; // Keep Category 0 (Ogólne) untouched

            LearningCategory matchLearnCat = findMatchingCategory(learningTable, genCat);
            if (matchLearnCat == null) continue;

            for (LearningSubcategory genSub : genCat.getSubcategories()) {
                LearningSubcategory matchLearnSub = findMatchingSubcategory(matchLearnCat, genSub);
                if (matchLearnSub == null) continue;

                syncSubcategory(matchLearnSub, genSub);
            }
        }
    }

    public static void syncGamingIntoGeneralStats(
            LearningExcelTable gamingTable,
            LearningExcelTable generalTable) {

        if (gamingTable == null || generalTable == null) return;

        List<Integer> gameChunks = gamingTable.getDisplayTimeChunks();
        LearningMetric czasGrania = generalTable.getCzasGraniaMetric();
        czasGrania.clearLogged();
        for (int v : gameChunks) {
            if (v > 0) czasGrania.addEntry(v);
        }
    }

    private static void syncSubcategory(LearningSubcategory learnSub, LearningSubcategory genSub) {
        List<Integer> timeChunks = collectMetricChunks(learnSub, LearningMetric.MetricType.TIME);
        List<Integer> pageChunks = collectMetricChunks(learnSub, LearningMetric.MetricType.PAGES);

        LearningMetric firstTimeMetric = null;
        LearningMetric firstPageMetric = null;
        List<LearningMetric> countMetricsInGen = new ArrayList<>();
        List<LearningActivityRow> countActivitiesInGen = new ArrayList<>();

        for (LearningActivityRow act : genSub.getActivities()) {
            for (LearningMetric gm : act.getMetrics()) {
                if (gm.getType() == LearningMetric.MetricType.TIME && firstTimeMetric == null) {
                    firstTimeMetric = gm;
                } else if (gm.getType() == LearningMetric.MetricType.PAGES && firstPageMetric == null) {
                    firstPageMetric = gm;
                } else if (gm.getType() == LearningMetric.MetricType.COUNT) {
                    countMetricsInGen.add(gm);
                    countActivitiesInGen.add(act);
                }
            }
        }

        if (firstTimeMetric != null) {
            firstTimeMetric.clearLogged();
            for (int v : timeChunks) {
                firstTimeMetric.addEntry(v);
            }
        }

        if (firstPageMetric != null) {
            firstPageMetric.clearLogged();
            for (int v : pageChunks) {
                firstPageMetric.addEntry(v);
            }
        }

        if (countMetricsInGen.size() == 1) {
            List<Integer> countChunks = collectMetricChunks(learnSub, LearningMetric.MetricType.COUNT);
            LearningMetric gm = countMetricsInGen.get(0);
            gm.clearLogged();
            for (int v : countChunks) {
                gm.addEntry(v);
            }
        } else if (countMetricsInGen.size() > 1) {
            for (int i = 0; i < countMetricsInGen.size(); i++) {
                LearningMetric gm = countMetricsInGen.get(i);
                String genActName = normalizeName(countActivitiesInGen.get(i).getName());
                gm.clearLogged();
                for (LearningActivityRow lAct : learnSub.getActivities()) {
                    String lName = normalizeName(lAct.getName());
                    if (!genActName.isEmpty() && !lName.isEmpty()
                            && (lName.contains(genActName) || genActName.contains(lName)
                            || (genActName.startsWith("busu") && lName.startsWith("busu")))) {
                        for (LearningMetric lm : lAct.getMetrics()) {
                            if (lm.getType() == LearningMetric.MetricType.COUNT) {
                                addChunksFromMetric(lm, gm);
                            }
                        }
                    }
                }
            }
        }

        boolean hasTimeMetric = (firstTimeMetric != null);
        boolean timeMet = hasTimeMetric && firstTimeMetric.isTargetMet();
        boolean nonTimeMet = false;
        if (!hasTimeMetric) {
            for (LearningActivityRow act : genSub.getActivities()) {
                for (LearningMetric gm : act.getMetrics()) {
                    if (gm.isTargetMet()) {
                        nonTimeMet = true;
                        break;
                    }
                }
            }
        }
        genSub.setChecked(learnSub.isChecked() || timeMet || nonTimeMet);
    }

    private static List<Integer> collectMetricChunks(LearningSubcategory sub, LearningMetric.MetricType type) {
        List<Integer> chunks = new ArrayList<>();
        for (LearningActivityRow act : sub.getActivities()) {
            for (LearningMetric m : act.getMetrics()) {
                if (m.getType() != type) continue;
                if (!m.getEntries().isEmpty()) {
                    for (int val : m.getEntries()) {
                        if (val > 0) chunks.add(val);
                    }
                } else if (m.getCustomText() != null && !m.getCustomText().trim().isEmpty()) {
                    int parsed;
                    if (type == LearningMetric.MetricType.TIME) {
                        parsed = m.getLoggedMinutes();
                    } else if (type == LearningMetric.MetricType.PAGES) {
                        parsed = m.getLoggedPages();
                    } else {
                        parsed = StatsDurationParser.parsePagesNumerator(m.getCustomText());
                    }
                    if (parsed > 0) chunks.add(parsed);
                }
            }
        }
        return chunks;
    }

    private static void addChunksFromMetric(LearningMetric src, LearningMetric dest) {
        if (!src.getEntries().isEmpty()) {
            for (int v : src.getEntries()) {
                if (v > 0) dest.addEntry(v);
            }
        } else if (src.getCustomText() != null && !src.getCustomText().trim().isEmpty()) {
            int parsed = StatsDurationParser.parsePagesNumerator(src.getCustomText());
            if (parsed > 0) dest.addEntry(parsed);
        }
    }

    private static LearningCategory findMatchingCategory(LearningExcelTable learningTable, LearningCategory genCat) {
        for (LearningCategory lc : learningTable.getCategories()) {
            if (lc.getNumber() == genCat.getNumber()) {
                return lc;
            }
        }
        String genNorm = normalizeName(genCat.getName().replaceFirst("^\\d+\\s*[-\\u2013]\\s*", ""));
        for (LearningCategory lc : learningTable.getCategories()) {
            String lNorm = normalizeName(lc.getName().replaceFirst("^\\d+\\s*[-\\u2013]\\s*", ""));
            if (!genNorm.isEmpty() && genNorm.equals(lNorm)) {
                return lc;
            }
        }
        return null;
    }

    private static LearningSubcategory findMatchingSubcategory(LearningCategory learnCat, LearningSubcategory genSub) {
        for (LearningSubcategory ls : learnCat.getSubcategories()) {
            if (!genSub.getNumber().trim().isEmpty()
                    && genSub.getNumber().trim().equalsIgnoreCase(ls.getNumber().trim())) {
                return ls;
            }
        }
        String genNorm = normalizeName(genSub.getName());
        if (!genNorm.isEmpty()) {
            for (LearningSubcategory ls : learnCat.getSubcategories()) {
                if (genNorm.equals(normalizeName(ls.getName()))) {
                    return ls;
                }
            }
        }
        return null;
    }

    private static String normalizeName(String raw) {
        if (raw == null) return "";
        return raw.trim()
                .replace('\u2013', '-')
                .replace('\u2014', '-')
                .replaceAll("[^\\p{L}\\p{Nd}]+", "")
                .toLowerCase(Locale.ROOT);
    }
}
'@

# ==============================================================================
# 6. Patch LearningExcelAdapter.java (Supports Gaming mode cleanly)
# ==============================================================================
$adapterContent = ([System.IO.File]::ReadAllText($AdapterPath, $Utf8NoBom)).Replace("`r`n", "`n")

$adapterContent = Replace-ExactBlock -SourceText $adapterContent -Label "Adapter view type" `
    -OldBlock '    private static final int TYPE_GENERAL_NAUKA_SECTION_HEADER = 22;' `
    -NewBlock '    private static final int TYPE_GENERAL_NAUKA_SECTION_HEADER = 22;
    private static final int TYPE_GAMING_EMPTY_HINT = 23;'

$adapterContent = Replace-ExactBlock -SourceText $adapterContent -Label "Adapter listener method" `
    -OldBlock '        void onKomentarzClicked();
    }' `
    -NewBlock '        void onKomentarzClicked();
        void onGamingAddGameClicked();
    }'

$adapterContent = Replace-ExactBlock -SourceText $adapterContent -Label "Adapter rebuildDisplayRows gaming branch" `
    -OldBlock '            displayRows.add(new DisplayRow(
                    isExcel ? TYPE_EXCEL_FOOTER_KOMENTARZ : TYPE_DARK_FOOTER_KOMENTARZ, null, null));
        } else if (uiStyleMode == DailyStatsStorage.STYLE_EXCEL_COLORS) {' `
    -NewBlock '            displayRows.add(new DisplayRow(
                    isExcel ? TYPE_EXCEL_FOOTER_KOMENTARZ : TYPE_DARK_FOOTER_KOMENTARZ, null, null));
        } else if (table.isGamingMode()) {
            boolean isExcel = (uiStyleMode == DailyStatsStorage.STYLE_EXCEL_COLORS);
            if (!isExcel) {
                displayRows.add(new DisplayRow(TYPE_DARK_TOP_BANNER, null, null));
            }
            displayRows.add(new DisplayRow(TYPE_DARK_TOP_DATE, null, null));
            displayRows.add(new DisplayRow(TYPE_DARK_TOP_TOTAL, null, null));

            boolean anyGames = false;
            for (LearningCategory cat : table.getCategories()) {
                if (isExcel) {
                    displayRows.add(new DisplayRow(TYPE_EXCEL_CATEGORY_HEADER, cat, null));
                }
                if (!cat.isCollapsed() || !isExcel) {
                    for (LearningSubcategory sub : cat.getSubcategories()) {
                        anyGames = true;
                        displayRows.add(new DisplayRow(
                                isExcel ? TYPE_EXCEL_SUBCATEGORY_CARD : TYPE_DARK_SUBCATEGORY, cat, sub));
                    }
                }
            }
            if (!anyGames) {
                displayRows.add(new DisplayRow(TYPE_GAMING_EMPTY_HINT, null, null));
            }
            displayRows.add(new DisplayRow(
                    isExcel ? TYPE_EXCEL_FOOTER_SUMA : TYPE_DARK_FOOTER_SUMA, null, null));
            displayRows.add(new DisplayRow(
                    isExcel ? TYPE_EXCEL_FOOTER_KOMENTARZ : TYPE_DARK_FOOTER_KOMENTARZ, null, null));
        } else if (uiStyleMode == DailyStatsStorage.STYLE_EXCEL_COLORS) {'

$adapterContent = Replace-ExactBlock -SourceText $adapterContent -Label "Adapter TYPE_DARK_TOP_TOTAL & TYPE_GAMING_EMPTY_HINT" `
    -OldBlock '        } else if (type == TYPE_DARK_TOP_TOTAL) {
            int mins = table.getTotalMinutes();
            String valStr = mins > 0 ? StatsDurationParser.formatMinutes(mins) : "";
            String tgt = table.getTopTotalTarget();
            String line2 = "-> " + valStr + (tgt.isEmpty() ? "" : "/" + tgt);
            String full = table.getTopTotalLabel() + "\n" + line2;' `
    -NewBlock '        } else if (type == TYPE_GAMING_EMPTY_HINT) {
            h.btnMenu.setVisibility(View.GONE);
            h.tvText.setText("No games added yet {{u2014}} tap here or \"+ Add Game\" to add a game (e.g. 1. CS2 -> /x'')");
            h.tvText.setTextColor(accentColor);
            h.itemView.setOnClickListener(v -> {
                if (listener != null) listener.onGamingAddGameClicked();
            });
        } else if (type == TYPE_DARK_TOP_TOTAL) {
            if (isExcel) {
                h.itemView.setBackgroundColor(Color.parseColor("#FFF9D6"));
                h.tvText.setTextColor(Color.parseColor("#111111"));
                h.btnMenu.setColorFilter(Color.parseColor("#555555"));
            }
            int mins = table.getTotalMinutes();
            String valStr = table.isGamingMode()
                    ? table.getFormattedTimeExpression()
                    : (mins > 0 ? StatsDurationParser.formatMinutes(mins) : "");
            String tgt = table.getTopTotalTarget();
            String line2 = "-> " + valStr + (tgt.isEmpty() ? "" : "/" + tgt);
            String full = table.getTopTotalLabel() + "\n" + line2;'

$adapterContent = Replace-ExactBlock -SourceText $adapterContent -Label "Adapter TYPE_DARK_FOOTER_SUMA" `
    -OldBlock '        } else if (type == TYPE_DARK_FOOTER_SUMA) {
            int mins = table.isGeneralStatsMode() ? table.getNaukaSubcategoriesMinutes() : table.getTotalMinutes();
            int pages = table.getTotalPages();
            String tgt = table.getTopTotalTarget();
            String valStr = (mins > 0 ? StatsDurationParser.formatMinutes(mins) : "0''") + (tgt.isEmpty() ? "" : "/" + tgt);' `
    -NewBlock '        } else if (type == TYPE_DARK_FOOTER_SUMA) {
            int mins = table.isGeneralStatsMode() ? table.getNaukaSubcategoriesMinutes() : table.getTotalMinutes();
            int pages = table.getTotalPages();
            String tgt = table.getTopTotalTarget();
            String expr = (table.isGamingMode() && mins > 0)
                    ? table.getFormattedTimeExpression()
                    : (mins > 0 ? StatsDurationParser.formatMinutes(mins) : "0''");
            String valStr = expr + (tgt.isEmpty() ? "" : "/" + tgt);'

$adapterContent = Replace-ExactBlock -SourceText $adapterContent -Label "Adapter bindDarkSubcategory gaming format" `
    -OldBlock '        String subTitle;
        if (sub.getName().trim().isEmpty()) {
            subTitle = sub.getNumber();
        } else if (sub.getNumber().trim().isEmpty()) {
            subTitle = sub.getName() + ":";
        } else {
            subTitle = sub.getNumber() + ". " + sub.getName() + ":";
        }' `
    -NewBlock '        String subTitle;
        String suffix = table.isGamingMode() ? "" : ":";
        if (sub.getName().trim().isEmpty()) {
            subTitle = sub.getNumber();
        } else if (sub.getNumber().trim().isEmpty()) {
            subTitle = sub.getName() + suffix;
        } else {
            subTitle = sub.getNumber() + ". " + sub.getName() + suffix;
        }'

$adapterContent = Replace-ExactBlock -SourceText $adapterContent -Label "Adapter bindDarkSubcategory ogolne check" `
    -OldBlock '        boolean showOgolne = (subMins > 0 || subPages > 0) && (!table.isGeneralStatsMode() || acts.size() > 1);' `
    -NewBlock '        boolean showOgolne = (subMins > 0 || subPages > 0) && !table.isGamingMode() && (!table.isGeneralStatsMode() || acts.size() > 1);'

$adapterContent = Replace-ExactBlock -SourceText $adapterContent -Label "Adapter bindExcelFooter gaming expression" `
    -OldBlock '            int totalMins = table.isGeneralStatsMode() ? table.getNaukaSubcategoriesMinutes() : table.getTotalMinutes();
            int totalPages = table.getTotalPages();
            String tgt = table.getTopTotalTarget();
            StringBuilder sb = new StringBuilder();
            sb.append(totalMins > 0 ? StatsDurationParser.formatMinutes(totalMins) : "0''");' `
    -NewBlock '            int totalMins = table.isGeneralStatsMode() ? table.getNaukaSubcategoriesMinutes() : table.getTotalMinutes();
            int totalPages = table.getTotalPages();
            String tgt = table.getTopTotalTarget();
            String expr = (table.isGamingMode() && totalMins > 0)
                    ? table.getFormattedTimeExpression()
                    : (totalMins > 0 ? StatsDurationParser.formatMinutes(totalMins) : "0''");
            StringBuilder sb = new StringBuilder();
            sb.append(expr);'

[System.IO.File]::WriteAllText($AdapterPath, $adapterContent.Replace("`n", "`r`n"), $Utf8NoBom)
Write-Host "[PATCH] Updated LearningExcelAdapter.java" -ForegroundColor Green

# ==============================================================================
# 7. Patch DailyStatsActivity.java (Gaming UI + Add Game + Auto-sync to General stats)
# ==============================================================================
$actContent = ([System.IO.File]::ReadAllText($ActPath, $Utf8NoBom)).Replace("`r`n", "`n")

$actContent = Replace-ExactBlock -SourceText $actContent -Label "Activity imports" `
    -OldBlock 'import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.general.GeneralStatsSyncHelper;' `
    -NewBlock 'import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.gaming.GamingStorage;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.general.GeneralStatsSyncHelper;'

$actContent = Replace-ExactBlock -SourceText $actContent -Label "Activity fields" `
    -OldBlock '    private RecyclerView structuredRecyclerView;
    private LearningExcelAdapter generalAdapter;
    private LearningExcelAdapter learningAdapter;

    private String currentSqlDate;
    private DailyStatSection activeSection = DailyStatSection.GENERAL_STATS;
    private List<DailyStatItem> currentItems = new ArrayList<>();
    private LearningExcelTable currentGeneralTable = new LearningExcelTable();
    private LearningExcelTable currentLearningTable = new LearningExcelTable();' `
    -NewBlock '    private RecyclerView structuredRecyclerView;
    private LearningExcelAdapter generalAdapter;
    private LearningExcelAdapter learningAdapter;
    private LearningExcelAdapter gamingAdapter;

    private String currentSqlDate;
    private DailyStatSection activeSection = DailyStatSection.GENERAL_STATS;
    private List<DailyStatItem> currentItems = new ArrayList<>();
    private LearningExcelTable currentGeneralTable = new LearningExcelTable();
    private LearningExcelTable currentLearningTable = new LearningExcelTable();
    private LearningExcelTable currentGamingTable = new LearningExcelTable();'

$actContent = Replace-ExactBlock -SourceText $actContent -Label "Activity structured helpers" `
    -OldBlock '    private boolean isStructuredSection() {
        return activeSection == DailyStatSection.GENERAL_STATS || activeSection == DailyStatSection.LEARNING;
    }

    private LearningExcelTable getActiveTable() {
        return activeSection == DailyStatSection.GENERAL_STATS ? currentGeneralTable : currentLearningTable;
    }

    private LearningExcelAdapter getActiveStructuredAdapter() {
        return activeSection == DailyStatSection.GENERAL_STATS ? generalAdapter : learningAdapter;
    }' `
    -NewBlock '    private boolean isStructuredSection() {
        return activeSection == DailyStatSection.GENERAL_STATS
                || activeSection == DailyStatSection.LEARNING
                || activeSection == DailyStatSection.GAMING;
    }

    private LearningExcelTable getActiveTable() {
        if (activeSection == DailyStatSection.GENERAL_STATS) return currentGeneralTable;
        if (activeSection == DailyStatSection.GAMING) return currentGamingTable;
        return currentLearningTable;
    }

    private LearningExcelAdapter getActiveStructuredAdapter() {
        if (activeSection == DailyStatSection.GENERAL_STATS) return generalAdapter;
        if (activeSection == DailyStatSection.GAMING) return gamingAdapter;
        return learningAdapter;
    }'

$actContent = Replace-ExactBlock -SourceText $actContent -Label "Activity initViews gamingAdapter" `
    -OldBlock '        generalAdapter = new LearningExcelAdapter();
        learningAdapter = new LearningExcelAdapter();' `
    -NewBlock '        generalAdapter = new LearningExcelAdapter();
        learningAdapter = new LearningExcelAdapter();
        gamingAdapter = new LearningExcelAdapter();'

$actContent = Replace-ExactBlock -SourceText $actContent -Label "Activity btnAddItem & btnQuickAction" `
    -OldBlock '        btnAddItem.setOnClickListener(v -> {
            if (isStructuredSection()) {
                showStructuredAddChooserDialog();
            } else {
                showEditItemDialog(-1, null, true);
            }
        });' `
    -NewBlock '        btnAddItem.setOnClickListener(v -> {
            if (activeSection == DailyStatSection.GAMING) {
                showAddGameDialog();
            } else if (isStructuredSection()) {
                showStructuredAddChooserDialog();
            } else {
                showEditItemDialog(-1, null, true);
            }
        });'

$actContent = Replace-ExactBlock -SourceText $actContent -Label "Activity btnQuickAction gaming" `
    -OldBlock '        btnQuickAction.setOnClickListener(v -> {
            if (activeSection == DailyStatSection.GENERAL_STATS) {
                showSyncGeneralStatsDialog();
            } else if (activeSection == DailyStatSection.LEARNING) {
                toggleCollapseAllCategories();
            } else {
                recalculateCurrentSectionHeader();
            }
        });' `
    -NewBlock '        btnQuickAction.setOnClickListener(v -> {
            if (activeSection == DailyStatSection.GENERAL_STATS) {
                showSyncGeneralStatsDialog();
            } else if (activeSection == DailyStatSection.LEARNING) {
                toggleCollapseAllCategories();
            } else if (activeSection == DailyStatSection.GAMING) {
                showAddGameDialog();
            } else {
                recalculateCurrentSectionHeader();
            }
        });'

$actContent = Replace-ExactBlock -SourceText $actContent -Label "Activity structuredListener gaming callbacks" `
    -OldBlock '            @Override
            public void onSubcategoryLongPressed(LearningCategory category, LearningSubcategory subcategory) {
                showSubcategoryActionsDialog(category, subcategory);
            }' `
    -NewBlock '            @Override
            public void onSubcategoryLongPressed(LearningCategory category, LearningSubcategory subcategory) {
                if (activeSection == DailyStatSection.GAMING) {
                    showGamingActionsDialog(category, subcategory);
                } else {
                    showSubcategoryActionsDialog(category, subcategory);
                }
            }'

$actContent = Replace-ExactBlock -SourceText $actContent -Label "Activity structuredListener onGamingAddGameClicked" `
    -OldBlock '            @Override
            public void onKomentarzClicked() {
                showEditCommentDialog();
            }
        };

        generalAdapter.setListener(structuredListener);
        learningAdapter.setListener(structuredListener);' `
    -NewBlock '            @Override
            public void onKomentarzClicked() {
                showEditCommentDialog();
            }

            @Override
            public void onGamingAddGameClicked() {
                showAddGameDialog();
            }
        };

        generalAdapter.setListener(structuredListener);
        learningAdapter.setListener(structuredListener);
        gamingAdapter.setListener(structuredListener);'

$actContent = Replace-ExactBlock -SourceText $actContent -Label "Activity loadActiveSection" `
    -OldBlock '            if (!GeneralStatsStorage.hasSavedDay(this, currentSqlDate)
                    && LearningExcelStorage.hasSavedDay(this, currentSqlDate)) {
                LearningExcelTable lt = LearningExcelStorage.loadTable(this, currentSqlDate);
                GeneralStatsSyncHelper.syncLearningIntoGeneralStats(lt, currentGeneralTable);
            }
            structuredRecyclerView.setAdapter(generalAdapter);
            generalAdapter.setTable(currentGeneralTable, currentSqlDate);
        } else if (activeSection == DailyStatSection.LEARNING) {
            recyclerView.setVisibility(View.GONE);
            structuredRecyclerView.setVisibility(View.VISIBLE);
            currentLearningTable = LearningExcelStorage.loadTable(this, currentSqlDate);
            structuredRecyclerView.setAdapter(learningAdapter);
            learningAdapter.setTable(currentLearningTable, currentSqlDate);
        } else {' `
    -NewBlock '            if (!GeneralStatsStorage.hasSavedDay(this, currentSqlDate)) {
                if (LearningExcelStorage.hasSavedDay(this, currentSqlDate)) {
                    LearningExcelTable lt = LearningExcelStorage.loadTable(this, currentSqlDate);
                    GeneralStatsSyncHelper.syncLearningIntoGeneralStats(lt, currentGeneralTable);
                }
                if (GamingStorage.hasSavedDay(this, currentSqlDate)) {
                    LearningExcelTable gt = GamingStorage.loadTable(this, currentSqlDate);
                    GeneralStatsSyncHelper.syncGamingIntoGeneralStats(gt, currentGeneralTable);
                }
            }
            structuredRecyclerView.setAdapter(generalAdapter);
            generalAdapter.setTable(currentGeneralTable, currentSqlDate);
        } else if (activeSection == DailyStatSection.LEARNING) {
            recyclerView.setVisibility(View.GONE);
            structuredRecyclerView.setVisibility(View.VISIBLE);
            currentLearningTable = LearningExcelStorage.loadTable(this, currentSqlDate);
            structuredRecyclerView.setAdapter(learningAdapter);
            learningAdapter.setTable(currentLearningTable, currentSqlDate);
        } else if (activeSection == DailyStatSection.GAMING) {
            recyclerView.setVisibility(View.GONE);
            structuredRecyclerView.setVisibility(View.VISIBLE);
            currentGamingTable = GamingStorage.loadTable(this, currentSqlDate);
            structuredRecyclerView.setAdapter(gamingAdapter);
            gamingAdapter.setTable(currentGamingTable, currentSqlDate);
        } else {'

$actContent = Replace-ExactBlock -SourceText $actContent -Label "Activity onStructuredTableMutated" `
    -OldBlock '    private void onStructuredTableMutated() {
        if (activeSection == DailyStatSection.GENERAL_STATS) {
            GeneralStatsStorage.saveTable(this, currentSqlDate, currentGeneralTable);
            generalAdapter.rebuildDisplayRows();
        } else {
            LearningExcelStorage.saveTable(this, currentSqlDate, currentLearningTable);
            learningAdapter.rebuildDisplayRows();
            syncLearningIntoGeneralStatsForCurrentDate();
        }
        updateHeaderAndSectionButtons();
    }

    private void syncLearningIntoGeneralStatsForCurrentDate() {
        LearningExcelTable genTable = GeneralStatsStorage.loadTable(this, currentSqlDate);
        GeneralStatsSyncHelper.syncLearningIntoGeneralStats(currentLearningTable, genTable);
        GeneralStatsStorage.saveTable(this, currentSqlDate, genTable);
        currentGeneralTable = genTable;
    }' `
    -NewBlock '    private void onStructuredTableMutated() {
        if (activeSection == DailyStatSection.GENERAL_STATS) {
            GeneralStatsStorage.saveTable(this, currentSqlDate, currentGeneralTable);
            generalAdapter.rebuildDisplayRows();
        } else if (activeSection == DailyStatSection.GAMING) {
            GamingStorage.saveTable(this, currentSqlDate, currentGamingTable);
            gamingAdapter.rebuildDisplayRows();
            syncGamingIntoGeneralStatsForCurrentDate();
        } else {
            LearningExcelStorage.saveTable(this, currentSqlDate, currentLearningTable);
            learningAdapter.rebuildDisplayRows();
            syncLearningIntoGeneralStatsForCurrentDate();
        }
        updateHeaderAndSectionButtons();
    }

    private void syncLearningIntoGeneralStatsForCurrentDate() {
        LearningExcelTable genTable = GeneralStatsStorage.loadTable(this, currentSqlDate);
        GeneralStatsSyncHelper.syncLearningIntoGeneralStats(currentLearningTable, genTable);
        GeneralStatsStorage.saveTable(this, currentSqlDate, genTable);
        currentGeneralTable = genTable;
    }

    private void syncGamingIntoGeneralStatsForCurrentDate() {
        LearningExcelTable genTable = GeneralStatsStorage.loadTable(this, currentSqlDate);
        GeneralStatsSyncHelper.syncGamingIntoGeneralStats(currentGamingTable, genTable);
        GeneralStatsStorage.saveTable(this, currentSqlDate, genTable);
        currentGeneralTable = genTable;
    }'

$actContent = Replace-ExactBlock -SourceText $actContent -Label "Activity updateHeaderAndSectionButtons gaming" `
    -OldBlock '            btnSecondaryAction.setVisibility(View.GONE);
            btnQuickAction.setText(areAllCategoriesCollapsed(currentLearningTable) ? "Expand All" : "Collapse All");
        } else {' `
    -NewBlock '            btnSecondaryAction.setVisibility(View.GONE);
            btnQuickAction.setText(areAllCategoriesCollapsed(currentLearningTable) ? "Expand All" : "Collapse All");
        } else if (activeSection == DailyStatSection.GAMING) {
            int totalMins = currentGamingTable.getTotalMinutes();
            int gameCount = currentGamingTable.getTotalSubcategoryCount();
            String savedTag = GamingStorage.hasSavedDay(this, currentSqlDate) ? "Saved" : "Template";
            String tgt = currentGamingTable.getTopTotalTarget();
            String expr = totalMins > 0 ? currentGamingTable.getFormattedTimeExpression() : "0''";
            tvSectionStatsInfo.setText(String.format(Locale.getDefault(),
                    "{{u0141}}{{u0105}}czny czas: %s%s | Games: %d (%s)",
                    expr,
                    tgt.isEmpty() ? "" : "/" + tgt,
                    gameCount,
                    savedTag));
            btnSecondaryAction.setVisibility(View.GONE);
            btnQuickAction.setText("+ Add Game");
        } else {'

$actContent = Replace-ExactBlock -SourceText $actContent -Label "Activity applyStyle gamingAdapter" `
    -OldBlock '        generalAdapter.setUiStyleMode(styleMode);
        learningAdapter.setUiStyleMode(styleMode);' `
    -NewBlock '        generalAdapter.setUiStyleMode(styleMode);
        learningAdapter.setUiStyleMode(styleMode);
        gamingAdapter.setUiStyleMode(styleMode);'

$actContent = Replace-ExactBlock -SourceText $actContent -Label "Activity showToolbarPopupMenu" `
    -OldBlock '        if (!isStructuredSection()) {
            menu.getMenu().add(0, 3, 2, "Import ColorNote .txt / Paste");
            menu.getMenu().add(0, 4, 3, "Copy list as ColorNote .txt");
        } else {
            menu.getMenu().add(0, 4, 3, "Copy " + activeSection.getDisplayName() + " as text");
        }
        menu.getMenu().add(0, 5, 4, "Save current as template");
        menu.getMenu().add(0, 6, 5, "Reset day to template");
        menu.getMenu().add(0, 7, 6, "Reset custom template to original");
        menu.getMenu().add(0, 8, 7, isStructuredSection()
                ? "Clear all logged entries"
                : "Uncheck all items");
        menu.getMenu().add(0, 9, 8, "UI Style (Dark / Excel / App Theme)");' `
    -NewBlock '        if (!isStructuredSection() || activeSection == DailyStatSection.GAMING) {
            menu.getMenu().add(0, 3, 2, "Import ColorNote .txt / Paste");
            menu.getMenu().add(0, 4, 3, "Copy list as ColorNote .txt");
        } else {
            menu.getMenu().add(0, 4, 3, "Copy " + activeSection.getDisplayName() + " as text");
        }
        menu.getMenu().add(0, 5, 4, "Save current as template");
        menu.getMenu().add(0, 6, 5, "Reset day to template");
        menu.getMenu().add(0, 7, 6, "Reset custom template to original");
        menu.getMenu().add(0, 8, 7, isStructuredSection()
                ? "Clear all logged entries"
                : "Uncheck all items");
        menu.getMenu().add(0, 9, 8, "UI Style (Dark / Excel / App Theme)");
        if (activeSection == DailyStatSection.GAMING) {
            menu.getMenu().add(0, 10, 9, "Re-number games (1..N)");
        }'

$actContent = Replace-ExactBlock -SourceText $actContent -Label "Activity menu case 7 & 10" `
    -OldBlock '                    if (activeSection == DailyStatSection.GENERAL_STATS) {
                        GeneralStatsStorage.resetCustomTemplateToDefault(this);
                    } else if (activeSection == DailyStatSection.LEARNING) {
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
                    return true;' `
    -NewBlock '                    if (activeSection == DailyStatSection.GENERAL_STATS) {
                        GeneralStatsStorage.resetCustomTemplateToDefault(this);
                    } else if (activeSection == DailyStatSection.LEARNING) {
                        LearningExcelStorage.resetCustomTemplateToDefault(this);
                    } else if (activeSection == DailyStatSection.GAMING) {
                        GamingStorage.resetCustomTemplateToDefault(this);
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
                case 10:
                    renumberGames();
                    return true;'

$actContent = Replace-ExactBlock -SourceText $actContent -Label "Activity copyFromPreviousDay gaming" `
    -OldBlock '        if (activeSection == DailyStatSection.LEARNING) {
            if (!LearningExcelStorage.hasSavedDay(this, prevDate)) {
                Toast.makeText(this, "No saved Learning data on " + prevDate, Toast.LENGTH_SHORT).show();
                return;
            }
            currentLearningTable = LearningExcelStorage.loadTable(this, prevDate).copyWithData();
            currentLearningTable.setTopDateOverride("");
            onStructuredTableMutated();
            learningAdapter.setTable(currentLearningTable, currentSqlDate);
            Toast.makeText(this, "Copied Learning from " + prevDate, Toast.LENGTH_SHORT).show();
            return;
        }' `
    -NewBlock '        if (activeSection == DailyStatSection.LEARNING) {
            if (!LearningExcelStorage.hasSavedDay(this, prevDate)) {
                Toast.makeText(this, "No saved Learning data on " + prevDate, Toast.LENGTH_SHORT).show();
                return;
            }
            currentLearningTable = LearningExcelStorage.loadTable(this, prevDate).copyWithData();
            currentLearningTable.setTopDateOverride("");
            onStructuredTableMutated();
            learningAdapter.setTable(currentLearningTable, currentSqlDate);
            Toast.makeText(this, "Copied Learning from " + prevDate, Toast.LENGTH_SHORT).show();
            return;
        }
        if (activeSection == DailyStatSection.GAMING) {
            if (!GamingStorage.hasSavedDay(this, prevDate)) {
                Toast.makeText(this, "No saved Gaming data on " + prevDate, Toast.LENGTH_SHORT).show();
                return;
            }
            currentGamingTable = GamingStorage.loadTable(this, prevDate).copyWithData();
            currentGamingTable.setTopDateOverride("");
            onStructuredTableMutated();
            gamingAdapter.setTable(currentGamingTable, currentSqlDate);
            Toast.makeText(this, "Copied Gaming from " + prevDate, Toast.LENGTH_SHORT).show();
            return;
        }'

$actContent = Replace-ExactBlock -SourceText $actContent -Label "Activity copySectionToClipboard & saveTemplate & resetDay" `
    -OldBlock '        } else if (activeSection == DailyStatSection.LEARNING) {
            exported = LearningExcelStorage.exportReadableText(currentSqlDate, currentLearningTable);
        } else {
            exported = ColorNoteParser.export(currentItems);
        }
        ClipboardManager clipboard = (ClipboardManager) getSystemService(Context.CLIPBOARD_SERVICE);
        if (clipboard != null) {
            clipboard.setPrimaryClip(ClipData.newPlainText(activeSection.getDisplayName(), exported));
            Toast.makeText(this, "Copied to clipboard!", Toast.LENGTH_SHORT).show();
        }
    }

    private void saveCurrentAsTemplate() {
        if (activeSection == DailyStatSection.GENERAL_STATS) {
            GeneralStatsStorage.saveAsTemplate(this, currentGeneralTable);
        } else if (activeSection == DailyStatSection.LEARNING) {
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
                    if (activeSection == DailyStatSection.GENERAL_STATS) {
                        currentGeneralTable = GeneralStatsStorage.resetDayToTemplate(this, currentSqlDate);
                        generalAdapter.setTable(currentGeneralTable, currentSqlDate);
                    } else if (activeSection == DailyStatSection.LEARNING) {
                        currentLearningTable = LearningExcelStorage.resetDayToTemplate(this, currentSqlDate);
                        learningAdapter.setTable(currentLearningTable, currentSqlDate);
                        syncLearningIntoGeneralStatsForCurrentDate();
                    } else {
                        currentItems = DailyStatsStorage.resetDayToTemplate(this, currentSqlDate, activeSection);
                        adapter.setItems(currentItems);
                    }' `
    -NewBlock '        } else if (activeSection == DailyStatSection.LEARNING) {
            exported = LearningExcelStorage.exportReadableText(currentSqlDate, currentLearningTable);
        } else if (activeSection == DailyStatSection.GAMING) {
            exported = GamingStorage.exportReadableText(currentSqlDate, currentGamingTable);
        } else {
            exported = ColorNoteParser.export(currentItems);
        }
        ClipboardManager clipboard = (ClipboardManager) getSystemService(Context.CLIPBOARD_SERVICE);
        if (clipboard != null) {
            clipboard.setPrimaryClip(ClipData.newPlainText(activeSection.getDisplayName(), exported));
            Toast.makeText(this, "Copied to clipboard!", Toast.LENGTH_SHORT).show();
        }
    }

    private void saveCurrentAsTemplate() {
        if (activeSection == DailyStatSection.GENERAL_STATS) {
            GeneralStatsStorage.saveAsTemplate(this, currentGeneralTable);
        } else if (activeSection == DailyStatSection.LEARNING) {
            LearningExcelStorage.saveAsTemplate(this, currentLearningTable);
        } else if (activeSection == DailyStatSection.GAMING) {
            GamingStorage.saveAsTemplate(this, currentGamingTable);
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
                    if (activeSection == DailyStatSection.GENERAL_STATS) {
                        currentGeneralTable = GeneralStatsStorage.resetDayToTemplate(this, currentSqlDate);
                        generalAdapter.setTable(currentGeneralTable, currentSqlDate);
                    } else if (activeSection == DailyStatSection.LEARNING) {
                        currentLearningTable = LearningExcelStorage.resetDayToTemplate(this, currentSqlDate);
                        learningAdapter.setTable(currentLearningTable, currentSqlDate);
                        syncLearningIntoGeneralStatsForCurrentDate();
                    } else if (activeSection == DailyStatSection.GAMING) {
                        currentGamingTable = GamingStorage.resetDayToTemplate(this, currentSqlDate);
                        gamingAdapter.setTable(currentGamingTable, currentSqlDate);
                        syncGamingIntoGeneralStatsForCurrentDate();
                    } else {
                        currentItems = DailyStatsStorage.resetDayToTemplate(this, currentSqlDate, activeSection);
                        adapter.setItems(currentItems);
                    }'

$actContent = Replace-ExactBlock -SourceText $actContent -Label "Activity import gaming support" `
    -OldBlock '                    String raw = etImport.getText().toString();
                    List<DailyStatItem> parsed = DailyStatsStorage.cleanLegacyDashes(ColorNoteParser.parse(raw));
                    if (parsed.isEmpty()) {
                        Toast.makeText(this, "No checklist items found", Toast.LENGTH_SHORT).show();
                        return;
                    }
                    currentItems = parsed;
                    onListMutated();
                    adapter.setItems(currentItems);
                    Toast.makeText(this, "Imported " + parsed.size() + " items!", Toast.LENGTH_SHORT).show();' `
    -NewBlock '                    String raw = etImport.getText().toString();
                    if (activeSection == DailyStatSection.GAMING) {
                        LearningExcelTable imported = GamingStorage.importFromColorNoteText(raw);
                        if (imported.getTotalSubcategoryCount() == 0) {
                            Toast.makeText(this, "No games found", Toast.LENGTH_SHORT).show();
                            return;
                        }
                        currentGamingTable = imported;
                        onStructuredTableMutated();
                        gamingAdapter.setTable(currentGamingTable, currentSqlDate);
                        Toast.makeText(this, "Imported " + imported.getTotalSubcategoryCount() + " games!", Toast.LENGTH_SHORT).show();
                        return;
                    }
                    List<DailyStatItem> parsed = DailyStatsStorage.cleanLegacyDashes(ColorNoteParser.parse(raw));
                    if (parsed.isEmpty()) {
                        Toast.makeText(this, "No checklist items found", Toast.LENGTH_SHORT).show();
                        return;
                    }
                    currentItems = parsed;
                    onListMutated();
                    adapter.setItems(currentItems);
                    Toast.makeText(this, "Imported " + parsed.size() + " items!", Toast.LENGTH_SHORT).show();'

$actContent = Replace-ExactBlock -SourceText $actContent -Label "Activity showSyncGeneralStatsDialog gaming source" `
    -OldBlock '        List<DailyStatItem> gamingItems = (activeSection == DailyStatSection.GAMING)
                ? currentItems : DailyStatsStorage.loadItems(this, currentSqlDate, DailyStatSection.GAMING);

        int learnMins = learningTable.getTotalMinutes();
        int hobbyMins = StatsDurationParser.extractSectionTotalMinutes(DailyStatSection.HOBBY, hobbyItems);
        int gamingMins = StatsDurationParser.extractSectionTotalMinutes(DailyStatSection.GAMING, gamingItems);' `
    -NewBlock '        LearningExcelTable gamingTable = (activeSection == DailyStatSection.GAMING)
                ? currentGamingTable : GamingStorage.loadTable(this, currentSqlDate);

        int learnMins = learningTable.getTotalMinutes();
        int hobbyMins = StatsDurationParser.extractSectionTotalMinutes(DailyStatSection.HOBBY, hobbyItems);
        int gamingMins = gamingTable.getTotalMinutes();'

$actContent = Replace-ExactBlock -SourceText $actContent -Label "Activity applySyncedValuesToStructuredGeneralStats gaming" `
    -OldBlock '                    applySyncedValuesToStructuredGeneralStats(learningTable, learnMins, hobbyMins, pages, gamingMins);' `
    -NewBlock '                    applySyncedValuesToStructuredGeneralStats(learningTable, gamingTable, hobbyMins, pages);'

$actContent = Replace-ExactBlock -SourceText $actContent -Label "Activity applySyncedValuesToStructuredGeneralStats signature & body" `
    -OldBlock '    private void applySyncedValuesToStructuredGeneralStats(
            LearningExcelTable learningTable,
            int learnMins, int hobbyMins, int pages, int gamingMins) {

        GeneralStatsSyncHelper.syncLearningIntoGeneralStats(learningTable, currentGeneralTable);

        currentGeneralTable.getCzasHobbyMetric().clearLogged();
        if (hobbyMins > 0) currentGeneralTable.getCzasHobbyMetric().addEntry(hobbyMins);

        currentGeneralTable.getCzytanieStronMetric().clearLogged();
        if (pages > 0) currentGeneralTable.getCzytanieStronMetric().addEntry(pages);

        currentGeneralTable.getCzasGraniaMetric().clearLogged();
        if (gamingMins > 0) currentGeneralTable.getCzasGraniaMetric().addEntry(gamingMins);' `
    -NewBlock '    private void applySyncedValuesToStructuredGeneralStats(
            LearningExcelTable learningTable,
            LearningExcelTable gamingTable,
            int hobbyMins, int pages) {

        GeneralStatsSyncHelper.syncLearningIntoGeneralStats(learningTable, currentGeneralTable);
        GeneralStatsSyncHelper.syncGamingIntoGeneralStats(gamingTable, currentGeneralTable);

        currentGeneralTable.getCzasHobbyMetric().clearLogged();
        if (hobbyMins > 0) currentGeneralTable.getCzasHobbyMetric().addEntry(hobbyMins);

        currentGeneralTable.getCzytanieStronMetric().clearLogged();
        if (pages > 0) currentGeneralTable.getCzytanieStronMetric().addEntry(pages);'

$addGameDialogCode = @'
    // =========================================================================
    // GAMING DIALOGS (ADD GAME: "1. S2 -> 4\"45'/x'" + RE-NUMBER)
    // =========================================================================

    private void showAddGameDialog() {
        if (currentGamingTable.getCategories().isEmpty()) {
            currentGamingTable.getCategories().add(new LearningCategory(1, "Gry", "#595959", false, new ArrayList<>()));
        }
        LearningCategory gamesCat = currentGamingTable.getCategories().get(0);
        List<LearningSubcategory> games = gamesCat.getSubcategories();

        int pad = Math.round(16 * getResources().getDisplayMetrics().density);
        ScrollView sv = new ScrollView(this);
        LinearLayout ll = new LinearLayout(this);
        ll.setOrientation(LinearLayout.VERTICAL);
        ll.setPadding(pad, pad, pad, pad);
        sv.addView(ll);

        int nextNum = games.size() + 1;
        TextView lblNum = new TextView(this);
        lblNum.setText("Game #:");
        ll.addView(lblNum);

        EditText etNum = new EditText(this);
        etNum.setInputType(InputType.TYPE_CLASS_NUMBER);
        etNum.setText(String.valueOf(nextNum));
        ll.addView(etNum);

        TextView lblName = new TextView(this);
        lblName.setText("Game Name:");
        lblName.setPadding(0, pad / 2, 0, 0);
        ll.addView(lblName);

        EditText etName = new EditText(this);
        etName.setHint("e.g. S2, CS2, GTAV");
        etName.setInputType(InputType.TYPE_CLASS_TEXT | InputType.TYPE_TEXT_FLAG_CAP_SENTENCES);
        ll.addView(etName);

        TextView lblTime = new TextView(this);
        lblTime.setText("Initial Time (optional):");
        lblTime.setPadding(0, pad / 2, 0, 0);
        ll.addView(lblTime);

        LinearLayout timeRow = new LinearLayout(this);
        timeRow.setOrientation(LinearLayout.HORIZONTAL);
        EditText etHours = new EditText(this);
        etHours.setHint("Hours (\")");
        etHours.setInputType(InputType.TYPE_CLASS_NUMBER);
        etHours.setLayoutParams(new LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f));
        EditText etMinutes = new EditText(this);
        etMinutes.setHint("Minutes (')");
        etMinutes.setInputType(InputType.TYPE_CLASS_NUMBER);
        etMinutes.setLayoutParams(new LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f));
        timeRow.addView(etHours);
        timeRow.addView(etMinutes);
        ll.addView(timeRow);

        TextView lblTarget = new TextView(this);
        lblTarget.setText("Target:");
        lblTarget.setPadding(0, pad / 2, 0, 0);
        ll.addView(lblTarget);

        EditText etTarget = new EditText(this);
        etTarget.setText("x'");
        ll.addView(etTarget);

        AlertDialog dialog = new AlertDialog.Builder(this)
                .setTitle("Add Game")
                .setView(sv)
                .setPositiveButton("Add", (d, w) -> {
                    String num = etNum.getText().toString().trim();
                    if (num.isEmpty()) num = String.valueOf(nextNum);
                    String name = etName.getText().toString().trim();
                    if (name.isEmpty()) {
                        Toast.makeText(this, "Enter game name", Toast.LENGTH_SHORT).show();
                        return;
                    }
                    String target = etTarget.getText().toString().trim();
                    if (target.isEmpty()) target = "x'";
                    LearningMetric metric = new LearningMetric(LearningMetric.MetricType.TIME, target);
                    int totalMins = parseSafeInt(etHours.getText().toString()) * 60 + parseSafeInt(etMinutes.getText().toString());
                    if (totalMins > 0) {
                        metric.addEntry(totalMins);
                    }
                    LearningSubcategory gameSub = new LearningSubcategory(
                            num, name,
                            Collections.singletonList(new LearningActivityRow("", null, Collections.singletonList(metric))));
                    games.add(gameSub);
                    onStructuredTableMutated();
                })
                .setNegativeButton("Cancel", null)
                .create();
        dialog.show();
        ThemeHelper.styleAlertDialog(dialog);

        int pText = AppSettings.getAppColorByKey(this, AppColorConfig.KEY_PRIMARY_TEXT);
        int sText = AppSettings.getAppColorByKey(this, AppColorConfig.KEY_SECONDARY_TEXT);
        int accent = AppSettings.getAppColorByKey(this, AppColorConfig.KEY_ACCENT);
        for (TextView tv : new TextView[]{lblNum, lblName, lblTime, lblTarget}) tv.setTextColor(sText);
        for (EditText et : new EditText[]{etNum, etName, etHours, etMinutes, etTarget}) ThemeHelper.applyEditTextColors(et, pText, sText, accent);
    }

    private void showGamingActionsDialog(LearningCategory category, LearningSubcategory gameSub) {
        List<LearningSubcategory> games = category.getSubcategories();
        int idx = games.indexOf(gameSub);

        String[] options = new String[]{
                "Add time",
                "Edit game (# & name)",
                gameSub.isChecked() ? "Unmark Done" : "Mark Game Done {{u2713}}",
                "Move game up",
                "Move game down",
                "Clear logged time",
                "Delete game"
        };

        AlertDialog dialog = new AlertDialog.Builder(this)
                .setTitle(gameSub.getNumber() + ". " + gameSub.getName())
                .setItems(options, (d, which) -> {
                    if (which == 0) {
                        if (!gameSub.getActivities().isEmpty() && !gameSub.getActivities().get(0).getMetrics().isEmpty()) {
                            showAddMetricDialog("Gaming > " + gameSub.getNumber() + ". " + gameSub.getName(),
                                    gameSub.getActivities().get(0).getMetrics().get(0));
                        }
                    } else if (which == 1) {
                        showEditSubcategoryTextDialog(gameSub);
                    } else if (which == 2) {
                        gameSub.setChecked(!gameSub.isChecked());
                        onStructuredTableMutated();
                    } else if (which == 3) {
                        if (idx > 0) {
                            Collections.swap(games, idx, idx - 1);
                            onStructuredTableMutated();
                        }
                    } else if (which == 4) {
                        if (idx >= 0 && idx < games.size() - 1) {
                            Collections.swap(games, idx, idx + 1);
                            onStructuredTableMutated();
                        }
                    } else if (which == 5) {
                        for (LearningActivityRow act : gameSub.getActivities()) {
                            for (LearningMetric m : act.getMetrics()) {
                                m.clearLogged();
                            }
                        }
                        gameSub.setChecked(false);
                        onStructuredTableMutated();
                    } else if (which == 6) {
                        games.remove(gameSub);
                        onStructuredTableMutated();
                    }
                })
                .setNegativeButton("Close", null)
                .create();
        dialog.show();
        ThemeHelper.styleAlertDialog(dialog);
    }

    private void renumberGames() {
        for (LearningCategory cat : currentGamingTable.getCategories()) {
            List<LearningSubcategory> games = cat.getSubcategories();
            for (int i = 0; i < games.size(); i++) {
                games.get(i).setNumber(String.valueOf(i + 1));
            }
        }
        onStructuredTableMutated();
        Toast.makeText(this, "Games re-numbered 1..N", Toast.LENGTH_SHORT).show();
    }

    // =========================================================================
    // CHECKLIST ITEM DIALOGS (READING BOOKS, HOBBY)
'@

$actContent = Replace-ExactBlock -SourceText $actContent -Label "Activity insert Gaming dialogs" `
    -OldBlock '    // =========================================================================
    // CHECKLIST ITEM DIALOGS (READING BOOKS, HOBBY, GAMING)' `
    -NewBlock $addGameDialogCode

[System.IO.File]::WriteAllText($ActPath, $actContent.Replace("`n", "`r`n"), $Utf8NoBom)
Write-Host "[PATCH] Updated DailyStatsActivity.java with Gaming & live General stats sync" -ForegroundColor Green

# ==============================================================================
# 8. Update Unit Tests
# ==============================================================================
Write-Utf8File -FilePath $TestPath -Content @'
package com.lukaszjag.diet_tracker_android;

import static org.junit.Assert.assertEquals;
import static org.junit.Assert.assertFalse;
import static org.junit.Assert.assertTrue;

import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.ColorNoteParser;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.DailyStatItem;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.DailyStatsStorage;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.StatsDurationParser;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.gaming.GamingTemplateProvider;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.general.GeneralStatsSyncHelper;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.general.GeneralStatsTemplateProvider;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.learning.LearningActivityRow;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.learning.LearningCategory;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.learning.LearningExcelTable;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.learning.LearningExcelTemplateProvider;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.learning.LearningMetric;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.learning.LearningSubcategory;

import org.junit.Test;

import java.util.Collections;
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

        LearningMetric gameMetric = new LearningMetric(LearningMetric.MetricType.TIME, "x'");
        gameMetric.addEntry(285); // 4"45'
        assertEquals("4\"45'/x'", gameMetric.getDisplayText());
    }

    @Test
    public void gamingAndLearningAutoSyncToGeneralStatsMatchesUserExample() {
        LearningExcelTable learning = LearningExcelTemplateProvider.buildDefaultExcelTable();
        LearningExcelTable gaming = GamingTemplateProvider.buildDefaultGamingTable();
        LearningExcelTable general = GeneralStatsTemplateProvider.buildDefaultGeneralStatsTable();

        // Learning: 1" (60') + 15' = 1"15' (75')
        LearningSubcategory learnJava = learning.getCategories().get(0).getSubcategories().get(0);
        learnJava.getActivities().get(0).getMetrics().get(1).addEntry(60);
        learnJava.getActivities().get(0).getMetrics().get(1).addEntry(15);

        // Gaming: Game 1 (1"20' = 80') + Game 2 (10') -> 1"20' + 10' = 1"30' (90') / 4"
        LearningMetric g1Metric = new LearningMetric(LearningMetric.MetricType.TIME, "x'");
        g1Metric.addEntry(80);
        LearningSubcategory game1 = new LearningSubcategory("1", "S2",
                Collections.singletonList(new LearningActivityRow("", null, Collections.singletonList(g1Metric))));

        LearningMetric g2Metric = new LearningMetric(LearningMetric.MetricType.TIME, "x'");
        g2Metric.addEntry(10);
        LearningSubcategory game2 = new LearningSubcategory("2", "CS2",
                Collections.singletonList(new LearningActivityRow("", null, Collections.singletonList(g2Metric))));

        gaming.getCategories().get(0).getSubcategories().add(game1);
        gaming.getCategories().get(0).getSubcategories().add(game2);

        assertEquals("1\"20' + 10' = 1\"30'", gaming.getFormattedTimeExpression());
        assertEquals("4\"", gaming.getTopTotalTarget());

        GeneralStatsSyncHelper.syncLearningIntoGeneralStats(learning, general);
        GeneralStatsSyncHelper.syncGamingIntoGeneralStats(gaming, general);

        assertEquals("1\" + 15' = 1\"15'", general.getCzasNaukiMetric().getDisplayText());
        assertEquals("1\"20' + 10' = 1\"30'", general.getCzasGraniaMetric().getDisplayText());
        assertEquals(75, general.getEffectiveNaukaMinutes());
        assertEquals(90, general.getEffectiveGamingMinutes());
        assertEquals(-15, general.getNaukaMinusGranieMinutes());
        assertEquals("-15'", StatsDurationParser.formatSignedMinutes(general.getNaukaMinusGranieMinutes()));

        // JSON roundtrip preserves gamingMode
        LearningExcelTable restoredGaming = LearningExcelTable.fromJsonObject(gaming.toJsonObject());
        assertTrue(restoredGaming.isGamingMode());
        assertEquals("1\"20' + 10' = 1\"30'", restoredGaming.getFormattedTimeExpression());
    }

    @Test
    public void legacyDashStrippingPreservesContent() {
        assertEquals("1 - Java ecosystem", DailyStatsStorage.stripLongDashes("1 -------------------------------------------------------------------- Java ecosystem"));
        assertEquals("22.12.26", DailyStatsStorage.stripLongDashes("---------- 22.12.26"));
        assertEquals("Czytanie ksi{{u0105}}{{u017C}}ek", DailyStatsStorage.stripLongDashes("----------------- Czytanie ksi{{u0105}}{{u017C}}ek -----------------------"));
        assertEquals("1. Java:\n-> 18'/20'", DailyStatsStorage.stripLongDashes("1. Java:\n-> 18'/20'"));
    }
}
'@

Write-Host ""
Write-Host "=================================================================" -ForegroundColor Cyan
Write-Host " Gaming section & live General stats sync applied cleanly!       " -ForegroundColor Cyan
Write-Host "=================================================================" -ForegroundColor Cyan
Write-Host "Next step:" -ForegroundColor Yellow
Write-Host "  cd ..\.." -ForegroundColor White
Write-Host "  .\gradlew.bat testDebugUnitTest assembleDebug" -ForegroundColor White