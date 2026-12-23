# ==============================================================================
# upgrade_general_stats_to_learning.ps1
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

$ToolsPkgDir    = Join-MultiPath $AppRoot @("src", "main", "java", "com", "lukaszjag", "diet_tracker_android", "tools", "daily_stats_tools")
$LearningPkgDir = Join-Path $ToolsPkgDir "learning"
$GeneralPkgDir  = Join-Path $ToolsPkgDir "general"
$GuiPkgDir      = Join-MultiPath $AppRoot @("src", "main", "java", "com", "lukaszjag", "diet_tracker_android", "gui", "daily_stats")
$LayoutDir      = Join-MultiPath $AppRoot @("src", "main", "res", "layout")
$TestDir        = Join-MultiPath $AppRoot @("src", "test", "java", "com", "lukaszjag", "diet_tracker_android")

$TablePath          = Join-Path $LearningPkgDir "LearningExcelTable.java"
$GenTemplatePath    = Join-Path $GeneralPkgDir "GeneralStatsTemplateProvider.java"
$GenStoragePath     = Join-Path $GeneralPkgDir "GeneralStatsStorage.java"
$AdapterPath        = Join-Path $GuiPkgDir "LearningExcelAdapter.java"
$ActPath            = Join-Path $GuiPkgDir "DailyStatsActivity.java"
$ActivityXmlPath    = Join-Path $LayoutDir "activity_daily_stats.xml"
$SummaryBlockXml    = Join-Path $LayoutDir "item_general_stats_summary_block.xml"
$TestPath           = Join-Path $TestDir "DailyStatsToolsTest.java"

if (-not (Test-Path $TablePath)) {
    throw "LearningExcelTable.java not found. Please run the Learning scripts first."
}

Write-Host "Using App Root: $AppRoot" -ForegroundColor Cyan

# 2. Backup modified files
$Timestamp = Get-Date -Format "yyyyMMdd_HHmmss"
$BackupDir = Join-MultiPath $ScriptDir @("backups", "general_stats_upgrade_$Timestamp")
New-Item -ItemType Directory -Path $BackupDir -Force | Out-Null

foreach ($f in @($TablePath, $GenTemplatePath, $GenStoragePath, $AdapterPath, $ActPath, $ActivityXmlPath, $SummaryBlockXml, $TestPath)) {
    Backup-IfExists -SourceFile $f -AppRoot $AppRoot -BackupRoot $BackupDir
}
Write-Host "[BACKUP] Created backup at $BackupDir" -ForegroundColor Yellow

# ==============================================================================
# 3. Update LearningExcelTable.java (Supports both Learning and General stats)
# ==============================================================================
Write-Utf8File -FilePath $TablePath -Content @'
package com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.learning;

import org.json.JSONArray;
import org.json.JSONException;
import org.json.JSONObject;

import java.util.ArrayList;
import java.util.List;

public class LearningExcelTable {
    public static final String DEFAULT_TOP_BANNER = "Nauka - G{{u0142}}{{u00F3}}wne";
    public static final String DEFAULT_GENERAL_TOP_BANNER = "Statystyki";
    public static final String DEFAULT_TOP_TOTAL_LABEL = "{{u0141}}{{u0105}}czny czas:";
    public static final String DEFAULT_TOP_TOTAL_TARGET = "3\"";
    public static final String DEFAULT_SUMA_LABEL = "Suma";
    public static final String DEFAULT_KOMENTARZ_LABEL = "Komentarz";

    public static final String DEFAULT_CZAS_NAUKI_LABEL = "Czas nauki:";
    public static final String DEFAULT_CZAS_HOBBY_LABEL = "Czas hobby:";
    public static final String DEFAULT_CZYTANIE_STRON_LABEL = "Ilo{{u015B}}{{u0107}} przeczytanych stron:";
    public static final String DEFAULT_CZAS_GRANIA_LABEL = "Czas grania:";
    public static final String DEFAULT_NAUKA_GRANIE_LABEL = "Nauka - Granie:";
    public static final String DEFAULT_ROZNICA_LABEL = "R{{u00F3}}{{u017C}}nica:";
    public static final String DEFAULT_NAUKA_SECTION_LABEL = "Nauka";

    private boolean generalStatsMode = false;

    private final List<LearningCategory> categories = new ArrayList<>();
    private String comment = "";

    private String topBannerText = DEFAULT_TOP_BANNER;
    private String topDateOverride = "";
    private String topTotalLabel = DEFAULT_TOP_TOTAL_LABEL;
    private String topTotalTarget = DEFAULT_TOP_TOTAL_TARGET;
    private String sumaLabel = DEFAULT_SUMA_LABEL;
    private String komentarzLabel = DEFAULT_KOMENTARZ_LABEL;

    // General stats summary metrics & labels
    private LearningMetric czasNaukiMetric = new LearningMetric(LearningMetric.MetricType.TIME, "");
    private LearningMetric czasHobbyMetric = new LearningMetric(LearningMetric.MetricType.TIME, "");
    private LearningMetric czytanieStronMetric = new LearningMetric(LearningMetric.MetricType.PAGES, "");
    private LearningMetric czasGraniaMetric = new LearningMetric(LearningMetric.MetricType.TIME, "");

    private String czasNaukiLabel = DEFAULT_CZAS_NAUKI_LABEL;
    private String czasHobbyLabel = DEFAULT_CZAS_HOBBY_LABEL;
    private String czytanieStronLabel = DEFAULT_CZYTANIE_STRON_LABEL;
    private String czasGraniaLabel = DEFAULT_CZAS_GRANIA_LABEL;
    private String naukaGranieLabel = DEFAULT_NAUKA_GRANIE_LABEL;
    private String roznicaLabel = DEFAULT_ROZNICA_LABEL;
    private String naukaSectionLabel = DEFAULT_NAUKA_SECTION_LABEL;

    public LearningExcelTable() {}

    public LearningExcelTable(List<LearningCategory> categories, String comment) {
        if (categories != null) {
            this.categories.addAll(categories);
        }
        this.comment = comment != null ? comment : "";
    }

    public boolean isGeneralStatsMode() {
        return generalStatsMode;
    }

    public void setGeneralStatsMode(boolean generalStatsMode) {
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
    }

    public void setTopTotalTarget(String topTotalTarget) {
        this.topTotalTarget = topTotalTarget != null ? topTotalTarget.trim() : "";
    }

    public String getSumaLabel() {
        return (sumaLabel != null && !sumaLabel.trim().isEmpty()) ? sumaLabel : DEFAULT_SUMA_LABEL;
    }

    public void setSumaLabel(String sumaLabel) {
        this.sumaLabel = (sumaLabel != null && !sumaLabel.trim().isEmpty()) ? sumaLabel : DEFAULT_SUMA_LABEL;
    }

    public String getKomentarzLabel() {
        return (komentarzLabel != null && !komentarzLabel.trim().isEmpty()) ? komentarzLabel : DEFAULT_KOMENTARZ_LABEL;
    }

    public void setKomentarzLabel(String komentarzLabel) {
        this.komentarzLabel = (komentarzLabel != null && !komentarzLabel.trim().isEmpty()) ? komentarzLabel : DEFAULT_KOMENTARZ_LABEL;
    }

    public LearningMetric getCzasNaukiMetric() {
        return czasNaukiMetric;
    }

    public LearningMetric getCzasHobbyMetric() {
        return czasHobbyMetric;
    }

    public LearningMetric getCzytanieStronMetric() {
        return czytanieStronMetric;
    }

    public LearningMetric getCzasGraniaMetric() {
        return czasGraniaMetric;
    }

    public String getCzasNaukiLabel() {
        return (czasNaukiLabel != null && !czasNaukiLabel.trim().isEmpty()) ? czasNaukiLabel : DEFAULT_CZAS_NAUKI_LABEL;
    }

    public void setCzasNaukiLabel(String czasNaukiLabel) {
        this.czasNaukiLabel = (czasNaukiLabel != null && !czasNaukiLabel.trim().isEmpty()) ? czasNaukiLabel : DEFAULT_CZAS_NAUKI_LABEL;
    }

    public String getCzasHobbyLabel() {
        return (czasHobbyLabel != null && !czasHobbyLabel.trim().isEmpty()) ? czasHobbyLabel : DEFAULT_CZAS_HOBBY_LABEL;
    }

    public void setCzasHobbyLabel(String czasHobbyLabel) {
        this.czasHobbyLabel = (czasHobbyLabel != null && !czasHobbyLabel.trim().isEmpty()) ? czasHobbyLabel : DEFAULT_CZAS_HOBBY_LABEL;
    }

    public String getCzytanieStronLabel() {
        return (czytanieStronLabel != null && !czytanieStronLabel.trim().isEmpty()) ? czytanieStronLabel : DEFAULT_CZYTANIE_STRON_LABEL;
    }

    public void setCzytanieStronLabel(String czytanieStronLabel) {
        this.czytanieStronLabel = (czytanieStronLabel != null && !czytanieStronLabel.trim().isEmpty()) ? czytanieStronLabel : DEFAULT_CZYTANIE_STRON_LABEL;
    }

    public String getCzasGraniaLabel() {
        return (czasGraniaLabel != null && !czasGraniaLabel.trim().isEmpty()) ? czasGraniaLabel : DEFAULT_CZAS_GRANIA_LABEL;
    }

    public void setCzasGraniaLabel(String czasGraniaLabel) {
        this.czasGraniaLabel = (czasGraniaLabel != null && !czasGraniaLabel.trim().isEmpty()) ? czasGraniaLabel : DEFAULT_CZAS_GRANIA_LABEL;
    }

    public String getNaukaGranieLabel() {
        return (naukaGranieLabel != null && !naukaGranieLabel.trim().isEmpty()) ? naukaGranieLabel : DEFAULT_NAUKA_GRANIE_LABEL;
    }

    public void setNaukaGranieLabel(String naukaGranieLabel) {
        this.naukaGranieLabel = (naukaGranieLabel != null && !naukaGranieLabel.trim().isEmpty()) ? naukaGranieLabel : DEFAULT_NAUKA_GRANIE_LABEL;
    }

    public String getRoznicaLabel() {
        return (roznicaLabel != null && !roznicaLabel.trim().isEmpty()) ? roznicaLabel : DEFAULT_ROZNICA_LABEL;
    }

    public void setRoznicaLabel(String roznicaLabel) {
        this.roznicaLabel = (roznicaLabel != null && !roznicaLabel.trim().isEmpty()) ? roznicaLabel : DEFAULT_ROZNICA_LABEL;
    }

    public String getNaukaSectionLabel() {
        return (naukaSectionLabel != null && !naukaSectionLabel.trim().isEmpty()) ? naukaSectionLabel : DEFAULT_NAUKA_SECTION_LABEL;
    }

    public void setNaukaSectionLabel(String naukaSectionLabel) {
        this.naukaSectionLabel = (naukaSectionLabel != null && !naukaSectionLabel.trim().isEmpty()) ? naukaSectionLabel : DEFAULT_NAUKA_SECTION_LABEL;
    }

    public int getTotalMinutes() {
        int sum = 0;
        for (LearningCategory cat : categories) {
            sum += cat.getTotalMinutes();
        }
        return sum;
    }

    public int getNaukaSubcategoriesMinutes() {
        int sum = 0;
        for (LearningCategory cat : categories) {
            if (!generalStatsMode || cat.getNumber() > 0) {
                sum += cat.getTotalMinutes();
            }
        }
        return sum;
    }

    public int getEffectiveNaukaMinutes() {
        if (czasNaukiMetric != null && czasNaukiMetric.hasLoggedData()) {
            return czasNaukiMetric.getLoggedMinutes();
        }
        return getNaukaSubcategoriesMinutes();
    }

    public int getEffectiveHobbyMinutes() {
        if (czasHobbyMetric != null && czasHobbyMetric.hasLoggedData()) {
            return czasHobbyMetric.getLoggedMinutes();
        }
        for (LearningCategory cat : categories) {
            if (cat.getNumber() == 0 && cat.getSubcategories().size() >= 2) {
                return cat.getSubcategories().get(1).getTotalMinutes();
            }
        }
        return 0;
    }

    public int getEffectiveReadingPages() {
        if (czytanieStronMetric != null && czytanieStronMetric.hasLoggedData()) {
            return czytanieStronMetric.getLoggedPages();
        }
        for (LearningCategory cat : categories) {
            if (cat.getNumber() == 0 && !cat.getSubcategories().isEmpty()) {
                return cat.getSubcategories().get(0).getTotalPages();
            }
        }
        return 0;
    }

    public int getEffectiveGamingMinutes() {
        return czasGraniaMetric != null ? czasGraniaMetric.getLoggedMinutes() : 0;
    }

    public int getNaukaMinusGranieMinutes() {
        return getEffectiveNaukaMinutes() - getEffectiveGamingMinutes();
    }

    public int getOgolneCheckedCount() {
        int count = 0;
        for (LearningCategory cat : categories) {
            if (cat.getNumber() == 0) {
                for (LearningSubcategory sub : cat.getSubcategories()) {
                    if (sub.isChecked()) count++;
                }
            }
        }
        return count;
    }

    public int getOgolneTotalCount() {
        int count = 0;
        for (LearningCategory cat : categories) {
            if (cat.getNumber() == 0) {
                count += cat.getSubcategories().size();
            }
        }
        return count;
    }

    public int getNaukaCheckedCount() {
        int count = 0;
        for (LearningCategory cat : categories) {
            if (cat.getNumber() > 0) {
                for (LearningSubcategory sub : cat.getSubcategories()) {
                    if (sub.isChecked()) count++;
                }
            }
        }
        return count;
    }

    public int getNaukaTotalCount() {
        int count = 0;
        for (LearningCategory cat : categories) {
            if (cat.getNumber() > 0) {
                count += cat.getSubcategories().size();
            }
        }
        return count;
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
        if (generalStatsMode) {
            if (czasNaukiMetric.hasLoggedData()) count++;
            if (czasHobbyMetric.hasLoggedData()) count++;
            if (czytanieStronMetric.hasLoggedData()) count++;
            if (czasGraniaMetric.hasLoggedData()) count++;
        }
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
        LearningExcelTable t = new LearningExcelTable(copied, "");
        t.setGeneralStatsMode(generalStatsMode);
        t.setTopBannerText(topBannerText);
        t.setTopDateOverride("");
        t.setTopTotalLabel(topTotalLabel);
        t.setTopTotalTarget(topTotalTarget);
        t.setSumaLabel(sumaLabel);
        t.setKomentarzLabel(komentarzLabel);

        t.czasNaukiMetric = czasNaukiMetric.copyBlank();
        t.czasHobbyMetric = czasHobbyMetric.copyBlank();
        t.czytanieStronMetric = czytanieStronMetric.copyBlank();
        t.czasGraniaMetric = czasGraniaMetric.copyBlank();
        t.setCzasNaukiLabel(czasNaukiLabel);
        t.setCzasHobbyLabel(czasHobbyLabel);
        t.setCzytanieStronLabel(czytanieStronLabel);
        t.setCzasGraniaLabel(czasGraniaLabel);
        t.setNaukaGranieLabel(naukaGranieLabel);
        t.setRoznicaLabel(roznicaLabel);
        t.setNaukaSectionLabel(naukaSectionLabel);
        return t;
    }

    public LearningExcelTable copyWithData() {
        List<LearningCategory> copied = new ArrayList<>();
        for (LearningCategory cat : categories) {
            copied.add(cat.copyWithData());
        }
        LearningExcelTable t = new LearningExcelTable(copied, comment);
        t.setGeneralStatsMode(generalStatsMode);
        t.setTopBannerText(topBannerText);
        t.setTopDateOverride(topDateOverride);
        t.setTopTotalLabel(topTotalLabel);
        t.setTopTotalTarget(topTotalTarget);
        t.setSumaLabel(sumaLabel);
        t.setKomentarzLabel(komentarzLabel);

        t.czasNaukiMetric = czasNaukiMetric.copyWithData();
        t.czasHobbyMetric = czasHobbyMetric.copyWithData();
        t.czytanieStronMetric = czytanieStronMetric.copyWithData();
        t.czasGraniaMetric = czasGraniaMetric.copyWithData();
        t.setCzasNaukiLabel(czasNaukiLabel);
        t.setCzasHobbyLabel(czasHobbyLabel);
        t.setCzytanieStronLabel(czytanieStronLabel);
        t.setCzasGraniaLabel(czasGraniaLabel);
        t.setNaukaGranieLabel(naukaGranieLabel);
        t.setRoznicaLabel(roznicaLabel);
        t.setNaukaSectionLabel(naukaSectionLabel);
        return t;
    }

    public JSONObject toJsonObject() {
        JSONObject obj = new JSONObject();
        try {
            obj.put("generalStatsMode", generalStatsMode);
            obj.put("comment", comment);
            obj.put("topBannerText", getTopBannerText());
            obj.put("topDateOverride", getTopDateOverride());
            obj.put("topTotalLabel", getTopTotalLabel());
            obj.put("topTotalTarget", getTopTotalTarget());
            obj.put("sumaLabel", getSumaLabel());
            obj.put("komentarzLabel", getKomentarzLabel());

            if (generalStatsMode) {
                obj.put("czasNaukiMetric", czasNaukiMetric.toJsonObject());
                obj.put("czasHobbyMetric", czasHobbyMetric.toJsonObject());
                obj.put("czytanieStronMetric", czytanieStronMetric.toJsonObject());
                obj.put("czasGraniaMetric", czasGraniaMetric.toJsonObject());
                obj.put("czasNaukiLabel", getCzasNaukiLabel());
                obj.put("czasHobbyLabel", getCzasHobbyLabel());
                obj.put("czytanieStronLabel", getCzytanieStronLabel());
                obj.put("czasGraniaLabel", getCzasGraniaLabel());
                obj.put("naukaGranieLabel", getNaukaGranieLabel());
                obj.put("roznicaLabel", getRoznicaLabel());
                obj.put("naukaSectionLabel", getNaukaSectionLabel());
            }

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
        LearningExcelTable table = new LearningExcelTable(list, comment);
        table.setGeneralStatsMode(obj.optBoolean("generalStatsMode", false));

        if (obj.has("topBannerText") && !obj.isNull("topBannerText")) {
            String banner = obj.optString("topBannerText", table.generalStatsMode ? DEFAULT_GENERAL_TOP_BANNER : DEFAULT_TOP_BANNER);
            banner = banner.replaceAll("-{4,}", "").replaceAll("\\s{2,}", " ").trim();
            table.setTopBannerText(banner);
        }
        if (obj.has("topDateOverride") && !obj.isNull("topDateOverride")) {
            String dateOv = obj.optString("topDateOverride", "");
            dateOv = dateOv.replaceAll("-{4,}", "").trim();
            table.setTopDateOverride(dateOv);
        }
        if (obj.has("topTotalLabel") && !obj.isNull("topTotalLabel")) {
            table.setTopTotalLabel(obj.optString("topTotalLabel", DEFAULT_TOP_TOTAL_LABEL));
        }
        if (obj.has("topTotalTarget") && !obj.isNull("topTotalTarget")) {
            table.setTopTotalTarget(obj.optString("topTotalTarget", DEFAULT_TOP_TOTAL_TARGET));
        }
        if (obj.has("sumaLabel") && !obj.isNull("sumaLabel")) {
            table.setSumaLabel(obj.optString("sumaLabel", DEFAULT_SUMA_LABEL));
        }
        if (obj.has("komentarzLabel") && !obj.isNull("komentarzLabel")) {
            table.setKomentarzLabel(obj.optString("komentarzLabel", DEFAULT_KOMENTARZ_LABEL));
        }

        if (obj.has("czasNaukiMetric") && !obj.isNull("czasNaukiMetric")) {
            LearningMetric m = LearningMetric.fromJsonObject(obj.optJSONObject("czasNaukiMetric"));
            if (m != null) table.czasNaukiMetric = m;
        }
        if (obj.has("czasHobbyMetric") && !obj.isNull("czasHobbyMetric")) {
            LearningMetric m = LearningMetric.fromJsonObject(obj.optJSONObject("czasHobbyMetric"));
            if (m != null) table.czasHobbyMetric = m;
        }
        if (obj.has("czytanieStronMetric") && !obj.isNull("czytanieStronMetric")) {
            LearningMetric m = LearningMetric.fromJsonObject(obj.optJSONObject("czytanieStronMetric"));
            if (m != null) table.czytanieStronMetric = m;
        }
        if (obj.has("czasGraniaMetric") && !obj.isNull("czasGraniaMetric")) {
            LearningMetric m = LearningMetric.fromJsonObject(obj.optJSONObject("czasGraniaMetric"));
            if (m != null) table.czasGraniaMetric = m;
        }

        if (obj.has("czasNaukiLabel") && !obj.isNull("czasNaukiLabel")) {
            table.setCzasNaukiLabel(obj.optString("czasNaukiLabel", DEFAULT_CZAS_NAUKI_LABEL));
        }
        if (obj.has("czasHobbyLabel") && !obj.isNull("czasHobbyLabel")) {
            table.setCzasHobbyLabel(obj.optString("czasHobbyLabel", DEFAULT_CZAS_HOBBY_LABEL));
        }
        if (obj.has("czytanieStronLabel") && !obj.isNull("czytanieStronLabel")) {
            table.setCzytanieStronLabel(obj.optString("czytanieStronLabel", DEFAULT_CZYTANIE_STRON_LABEL));
        }
        if (obj.has("czasGraniaLabel") && !obj.isNull("czasGraniaLabel")) {
            table.setCzasGraniaLabel(obj.optString("czasGraniaLabel", DEFAULT_CZAS_GRANIA_LABEL));
        }
        if (obj.has("naukaGranieLabel") && !obj.isNull("naukaGranieLabel")) {
            table.setNaukaGranieLabel(obj.optString("naukaGranieLabel", DEFAULT_NAUKA_GRANIE_LABEL));
        }
        if (obj.has("roznicaLabel") && !obj.isNull("roznicaLabel")) {
            table.setRoznicaLabel(obj.optString("roznicaLabel", DEFAULT_ROZNICA_LABEL));
        }
        if (obj.has("naukaSectionLabel") && !obj.isNull("naukaSectionLabel")) {
            table.setNaukaSectionLabel(obj.optString("naukaSectionLabel", DEFAULT_NAUKA_SECTION_LABEL));
        }
        return table;
    }
}
'@

# ==============================================================================
# 4. GeneralStatsTemplateProvider.java
# ==============================================================================
Write-Utf8File -FilePath $GenTemplatePath -Content @'
package com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.general;

import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.learning.LearningActivityRow;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.learning.LearningCategory;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.learning.LearningExcelTable;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.learning.LearningMetric;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.learning.LearningSubcategory;

import java.util.ArrayList;
import java.util.Arrays;
import java.util.Collections;
import java.util.List;

public class GeneralStatsTemplateProvider {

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

    private static LearningActivityRow plainMetrics(LearningMetric... metrics) {
        return new LearningActivityRow("", null, Arrays.asList(metrics));
    }

    private static LearningSubcategory sub(String num, String name, LearningActivityRow... acts) {
        return new LearningSubcategory(num, name, Arrays.asList(acts));
    }

    private static LearningCategory cat(int num, String name, String bgHex, LearningSubcategory... subs) {
        return new LearningCategory(num, name, bgHex, false, Arrays.asList(subs));
    }

    public static LearningExcelTable buildDefaultGeneralStatsTable() {
        List<LearningCategory> categories = new ArrayList<>();

        // Category 0: Ogólne
        categories.add(cat(0, "Og{{u00F3}}lne", "#3C78D8",
                sub("1", "Czytanie ksi{{u0105}}{{u017C}}ek", plainMetrics(mPages("20str"))),
                sub("2", "Hobby", plainMetrics(mTime("20'")))
        ));

        // 1 - Java ecosystem
        categories.add(cat(1, "1 - Java ecosystem", "#54962B",
                sub("1", "Java", plainMetrics(mPages("4 str."), mTime("20'"))),
                sub("2", "Spring", plainMetrics(mPages("4str."), mTime("20'"), mCount("2"))),
                sub("3", "JUnit", plainMetrics(mPages("4 str."), mTime("20'"))),
                sub("4", "Android", plainMetrics(mPages("4 str"), mTime("20'"))),
                sub("5", "Java {{u2013}} Web Scraping", plainMetrics(mPages("4str."), mTime("20'"))),
                sub("6", "Java - Diet Tracker",
                        act("Wprowadzi{{u0107}} dni", mCount("4 dni"), mTime("20'")))
        ));

        // 2 - Frontend
        categories.add(cat(2, "2 - Frontend", "#7A73B5",
                sub("1", "HTML, CSS:.", plainMetrics(mTime("20'"), mCount("2"))),
                sub("2", "JavaScript", plainMetrics(mTime("20'")))
        ));

        // 3 - Cloud and Infrastructure
        categories.add(cat(3, "3 - Cloud and Infrastructure", "#888888",
                sub("1", "Linux", plainMetrics(mCount("2"), mPages("4str."), mTime("20'"))),
                sub("2", "PowerShell", plainMetrics(mPages("4str."), mTime("20'"))),
                sub("3", "Network", plainMetrics(mCount("2"), mPages("4 str."), mTime("20'"))),
                sub("4", "Cloud", plainMetrics(mCount("2"), mPages("4 str."), mTime("20'"))),
                sub("5", "Windows Server", plainMetrics(mPages("4str."), mTime("20'"))),
                sub("6", "Windows", plainMetrics(mTime("20'"))),
                sub("7", "Containers", plainMetrics(mTime("20'"))),
                sub("8", "SCCM - System Center Configuration Manager \n(MECM - Microsoft Endpoint Configuration Manager)",
                        plainMetrics(mTime("20'")))
        ));

        // 4 - Gamedev
        categories.add(cat(4, "4 - Gamedev", "#595959",
                sub("1", "UE5 - w{{u0142}}asne projekty", plainMetrics(mTime("20'")))
        ));

        // 5 - Computer Science
        categories.add(cat(5, "5 - Computer Science", "#FF9900",
                sub("1", "Algorytmy", plainMetrics(mTime("20'"))),
                sub("2", "General IT Knowledge", plainMetrics(mCount("2"), mTime("20'")))
        ));

        // 6 - Soft Skills
        categories.add(cat(6, "6 - Soft Skills", "#836CB5",
                sub("1", "Szukanie pracy", plainMetrics(mTime("20'"))),
                sub("2", "Japo{{u0144}}ski",
                        act("Busuu", mCount("3")),
                        act("Duolingo", mCount("15"))),
                sub("3", "Angielski", plainMetrics(mTime("20'")))
        ));

        // 7 - Versatile Frameworks
        categories.add(cat(7, "7 - Versatile Frameworks", "#FFFF00",
                sub("1", "Python", plainMetrics(mTime("20'"))),
                sub("2", ".NET(C#)", plainMetrics(mTime("20'")))
        ));

        // 8 - WSB
        categories.add(cat(8, "8 - WSB", "#4A86E8",
                sub("1", "WSB", plainMetrics(mTime("20'")))
        ));

        // 9 - Certs
        categories.add(cat(9, "9 - Certs", "#F69322",
                sub("1", "CompTIA A+", plainMetrics(mTime("20'"))),
                sub("2", "CompTIA Network +", plainMetrics(mTime("20'"))),
                sub("3", "CompTIA Linux +", plainMetrics(mTime("20'")))
        ));

        // 10 - Backend
        categories.add(cat(10, "10 - Backend", "#5E728E",
                sub("x", "", new LearningActivityRow("", null, Collections.singletonList(mBlank())))
        ));

        // 11 - Microsoft Office
        categories.add(cat(11, "11 - Microsoft Office", "#FFFF00",
                sub("1", "Microsoft Office", plainMetrics(mTime("20'")))
        ));

        // 12 - Low-Level Languages
        categories.add(cat(12, "12 - Low-Level Languages", "#5A8BB5",
                sub("1", "C", plainMetrics(mTime("20'"))),
                sub("2", "C++", plainMetrics(mTime("20'")))
        ));

        // 13 - Dev Tools
        categories.add(cat(13, "13 - Dev Tools", "#595959",
                sub("1", "Git", plainMetrics(mTime("20'"))),
                sub("2", "Jira", plainMetrics(mTime("20'"))),
                sub("3", "Postman", plainMetrics(mTime("20'")))
        ));

        // 14 - AI & Machine Learning
        categories.add(cat(14, "14 - AI & Machine Learning", "#765FA6",
                sub("1", "AI Assistants", plainMetrics(mTime("20'"))),
                sub("2", "Machine Learning Basics", plainMetrics(mPages("4str."), mTime("20'")))
        ));

        // 16 - Data and Business Intelligence
        categories.add(cat(16, "16 - Data and Business Intelligence", "#9A8FB8",
                sub("1", "Power BI", plainMetrics(mTime("20'"))),
                sub("2", "SQL", plainMetrics(mTime("20'")))
        ));

        LearningExcelTable table = new LearningExcelTable(categories, "");
        table.setGeneralStatsMode(true);
        table.setTopBannerText(LearningExcelTable.DEFAULT_GENERAL_TOP_BANNER);
        return table;
    }
}
'@

# ==============================================================================
# 5. GeneralStatsStorage.java
# ==============================================================================
Write-Utf8File -FilePath $GenStoragePath -Content @'
package com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.general;

import android.content.Context;
import android.util.Log;

import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.DailyStatItem;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.DailyStatSection;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.DailyStatsStorage;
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
import java.util.List;

public class GeneralStatsStorage {

    private static final String TAG = "GeneralStatsStorage";
    private static final String DIR_NAME = "daily_stats/general_stats_excel";
    private static final String TEMPLATE_DIR = "daily_stats/templates";
    private static final String TEMPLATE_FILE = "general_stats_excel_template.json";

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
                loaded.setGeneralStatsMode(true);
                return loaded;
            }
        }

        LearningExcelTable fresh = loadTemplate(context).copyBlank();
        fresh.setGeneralStatsMode(true);

        // Migrate checked status from legacy flat General stats file if present
        if (DailyStatsStorage.hasSavedDay(context, sqlDate, DailyStatSection.GENERAL_STATS)) {
            migrateLegacyCheckedStates(context, sqlDate, fresh);
        }

        return fresh;
    }

    private static void migrateLegacyCheckedStates(Context context, String sqlDate, LearningExcelTable target) {
        List<DailyStatItem> legacy = DailyStatsStorage.loadItems(context, sqlDate, DailyStatSection.GENERAL_STATS);
        for (DailyStatItem oldItem : legacy) {
            if (!oldItem.isChecked()) continue;
            String firstLine = oldItem.getText().split("\n")[0].trim();
            for (LearningCategory cat : target.getCategories()) {
                for (LearningSubcategory sub : cat.getSubcategories()) {
                    String prefix = sub.getNumber().isEmpty() ? sub.getName() : (sub.getNumber() + ". " + sub.getName());
                    if (!prefix.isEmpty() && firstLine.startsWith(prefix)) {
                        sub.setChecked(true);
                    }
                }
            }
        }
    }

    public static void saveTable(Context context, String sqlDate, LearningExcelTable table) {
        if (table == null) return;
        table.setGeneralStatsMode(true);
        writeTable(getDayFile(context, sqlDate), table);
    }

    public static LearningExcelTable loadTemplate(Context context) {
        File tFile = getTemplateFile(context);
        if (tFile.exists()) {
            LearningExcelTable loaded = readTable(tFile);
            if (loaded != null && !loaded.getCategories().isEmpty()) {
                loaded.setGeneralStatsMode(true);
                return loaded;
            }
        }
        return GeneralStatsTemplateProvider.buildDefaultGeneralStatsTable();
    }

    public static void saveAsTemplate(Context context, LearningExcelTable currentTable) {
        if (currentTable == null) return;
        LearningExcelTable blank = currentTable.copyBlank();
        blank.setGeneralStatsMode(true);
        writeTable(getTemplateFile(context), blank);
    }

    public static LearningExcelTable resetDayToTemplate(Context context, String sqlDate) {
        File file = getDayFile(context, sqlDate);
        if (file.exists()) {
            file.delete();
        }
        LearningExcelTable fresh = loadTemplate(context).copyBlank();
        fresh.setGeneralStatsMode(true);
        return fresh;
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
        sb.append("[ ] ").append(DailyStatsTemplateProvider.formatSqlDateToShort(sqlDate)).append("\n");

        int learnMins = table.getEffectiveNaukaMinutes();
        int hobbyMins = table.getEffectiveHobbyMinutes();
        int pages = table.getEffectiveReadingPages();
        int gamingMins = table.getEffectiveGamingMinutes();
        int diffMins = learnMins - gamingMins;

        sb.append("[ ] ").append(table.getCzasNaukiLabel()).append("\n-> ")
          .append(learnMins > 0 ? StatsDurationParser.formatMinutes(learnMins) : "").append("\n");
        sb.append(table.getCzasHobbyLabel()).append("\n-> ")
          .append(hobbyMins > 0 ? StatsDurationParser.formatMinutes(hobbyMins) : "").append("\n");
        sb.append(table.getCzytanieStronLabel()).append("\n-> ")
          .append(pages > 0 ? pages : "").append("\n");
        sb.append(table.getCzasGraniaLabel()).append("\n-> ")
          .append(gamingMins > 0 ? StatsDurationParser.formatMinutes(gamingMins) : "").append("\n");

        sb.append("[ ] ").append(table.getNaukaGranieLabel()).append("\n-> ")
          .append(learnMins > 0 ? StatsDurationParser.formatMinutes(learnMins) : "").append("\n-> ")
          .append(gamingMins > 0 ? StatsDurationParser.formatMinutes(gamingMins) : "").append("\n\n")
          .append(table.getRoznicaLabel()).append("\n-> ")
          .append((learnMins > 0 || gamingMins > 0) ? StatsDurationParser.formatSignedMinutes(diffMins) : "").append("\n");

        boolean emittedNaukaHeader = false;
        for (LearningCategory cat : table.getCategories()) {
            if (cat.getNumber() == 0) {
                sb.append("[ ] ").append(cat.getName()).append("\n- - -> ")
                  .append(table.getOgolneCheckedCount()).append("/").append(table.getOgolneTotalCount()).append("\n");
            } else {
                if (!emittedNaukaHeader) {
                    emittedNaukaHeader = true;
                    sb.append("[ ] ").append(table.getNaukaSectionLabel()).append("\n- - -> ")
                      .append(table.getNaukaCheckedCount()).append("/").append(table.getNaukaTotalCount()).append("\n");
                }
                sb.append("[ ] ").append(cat.getDarkDisplayText()).append("\n");
            }

            for (LearningSubcategory sub : cat.getSubcategories()) {
                sb.append(sub.isChecked() ? "[V] " : "[ ] ");
                if (!sub.getName().trim().isEmpty()) {
                    sb.append(sub.getNumber()).append(". ").append(sub.getName());
                } else {
                    sb.append(sub.getNumber());
                }
                for (LearningActivityRow act : sub.getActivities()) {
                    if (!act.getName().trim().isEmpty()) {
                        sb.append("\n").append(act.getName()).append(":");
                    }
                    for (LearningMetric m : act.getMetrics()) {
                        if (cat.getNumber() == 0 && sub.getActivities().size() == 1 && act.getMetrics().size() == 1) {
                            sb.append(" -> ").append(m.getDisplayText());
                        } else {
                            sb.append("\n-> ").append(m.getDisplayText());
                        }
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
            Log.e(TAG, "Failed to read GeneralStats table: " + file.getName(), e);
            return null;
        }
    }

    private static void writeTable(File file, LearningExcelTable table) {
        try (FileOutputStream fos = new FileOutputStream(file)) {
            fos.write(table.toJsonObject().toString(2).getBytes(StandardCharsets.UTF_8));
        } catch (Exception e) {
            Log.e(TAG, "Failed to write GeneralStats table: " + file.getName(), e);
        }
    }
}
'@

# ==============================================================================
# 6. Create item_general_stats_summary_block.xml & Update activity_daily_stats.xml
# ==============================================================================
Write-Utf8File -FilePath $SummaryBlockXml -Content @'
<?xml version="1.0" encoding="utf-8"?>
<LinearLayout xmlns:android="http://schemas.android.com/apk/res/android"
    android:id="@+id/generalSummaryRoot"
    android:layout_width="match_parent"
    android:layout_height="wrap_content"
    android:background="#000000"
    android:orientation="vertical">

    <LinearLayout
        android:layout_width="match_parent"
        android:layout_height="wrap_content"
        android:gravity="top"
        android:orientation="horizontal"
        android:paddingStart="10dp"
        android:paddingTop="6dp"
        android:paddingEnd="6dp"
        android:paddingBottom="6dp">

        <LinearLayout
            android:id="@+id/llGeneralSummaryRows"
            android:layout_width="0dp"
            android:layout_height="wrap_content"
            android:layout_weight="1"
            android:orientation="vertical" />

        <ImageButton
            android:id="@+id/btnGeneralSummaryMenu"
            android:layout_width="28dp"
            android:layout_height="28dp"
            android:background="?attr/selectableItemBackgroundBorderless"
            android:contentDescription="Edit summary labels"
            android:src="@android:drawable/ic_menu_more" />
    </LinearLayout>

    <View
        android:id="@+id/viewGeneralSummaryDivider"
        android:layout_width="match_parent"
        android:layout_height="1dp"
        android:background="#262626" />

</LinearLayout>
'@

Write-Utf8File -FilePath $ActivityXmlPath -Content @'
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
        android:background="#2B2B2B"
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
        android:background="#111111"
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
            android:text="Today &#x2022; 22.12.26"
            android:textColor="#4DB6AC"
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
        android:background="#111111"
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

    <!-- Active Section Info & Quick Action Strip -->
    <LinearLayout
        android:id="@+id/dailyStatsSummaryBar"
        android:layout_width="match_parent"
        android:layout_height="wrap_content"
        android:background="#171717"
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
            android:text="General stats | Og&#243;lne: 0/2"
            android:textColor="#9E9E9E"
            android:textSize="11sp" />

        <Button
            android:id="@+id/btnSectionSecondaryAction"
            style="?android:attr/buttonStyleSmall"
            android:layout_width="wrap_content"
            android:layout_height="26dp"
            android:layout_marginEnd="6dp"
            android:insetTop="0dp"
            android:insetBottom="0dp"
            android:minWidth="0dp"
            android:minHeight="0dp"
            android:paddingStart="8dp"
            android:paddingTop="0dp"
            android:paddingEnd="8dp"
            android:paddingBottom="0dp"
            android:text="Collapse All"
            android:textAllCaps="false"
            android:textSize="10sp"
            android:visibility="gone"
            app:backgroundTint="@null" />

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

    <!-- Checklist RecyclerView (Reading books, Hobby, Gaming) -->
    <androidx.recyclerview.widget.RecyclerView
        android:id="@+id/rvDailyStats"
        android:layout_width="match_parent"
        android:layout_height="0dp"
        android:layout_weight="1"
        android:scrollbars="vertical"
        android:visibility="gone" />

    <!-- Structured Table RecyclerView (General stats & Learning) -->
    <androidx.recyclerview.widget.RecyclerView
        android:id="@+id/rvLearningExcel"
        android:layout_width="match_parent"
        android:layout_height="0dp"
        android:layout_weight="1"
        android:clipToPadding="false"
        android:scrollbars="vertical" />

</LinearLayout>
'@

# ==============================================================================
# 7. Update LearningExcelAdapter.java (Supports General stats & Learning!)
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
import java.util.regex.Matcher;
import java.util.regex.Pattern;

public class LearningExcelAdapter extends RecyclerView.Adapter<RecyclerView.ViewHolder> {

    private static final Pattern SHORT_DATE_PATTERN = Pattern.compile("(\\d{2}\\.\\d{2}\\.\\d{2})");

    public static final int TOP_ROW_BANNER = 1;
    public static final int TOP_ROW_DATE = 2;
    public static final int TOP_ROW_TOTAL = 3;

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

    // General stats specific blocks
    private static final int TYPE_GENERAL_TIME_SUMMARY = 20;
    private static final int TYPE_GENERAL_NAUKA_GRANIE = 21;
    private static final int TYPE_GENERAL_NAUKA_SECTION_HEADER = 22;

    public interface OnExcelInteractionListener {
        void onToggleCategoryCollapse(LearningCategory category);
        void onCategoryMenuClicked(View anchor, LearningCategory category);
        void onTopRowEditClicked(int topRowKind);
        void onMetricClicked(LearningCategory category, LearningSubcategory subcategory,
                             LearningActivityRow activity, LearningMetric metric);
        void onGeneralSummaryMetricClicked(String label, LearningMetric metric);
        void onGeneralSummaryLabelsEditClicked();
        void onGeneralNaukaGranieEditClicked();
        void onGeneralNaukaSectionLabelEditClicked();
        void onActivityEditClicked(LearningCategory category, LearningSubcategory subcategory,
                                   LearningActivityRow activity);
        void onSubcategoryLongPressed(LearningCategory category, LearningSubcategory subcategory);
        void onSubcategoryCheckToggled(LearningCategory category, LearningSubcategory subcategory);
        void onSubcategoryOgolneEditClicked(LearningCategory category, LearningSubcategory subcategory);
        void onSumaClicked();
        void onSumaEditClicked();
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

        if (table.isGeneralStatsMode()) {
            if (uiStyleMode != DailyStatsStorage.STYLE_EXCEL_COLORS) {
                displayRows.add(new DisplayRow(TYPE_DARK_TOP_BANNER, null, null));
            }
            displayRows.add(new DisplayRow(TYPE_DARK_TOP_DATE, null, null));
            displayRows.add(new DisplayRow(TYPE_GENERAL_TIME_SUMMARY, null, null));
            displayRows.add(new DisplayRow(TYPE_GENERAL_NAUKA_GRANIE, null, null));

            boolean emittedNaukaHeader = false;
            boolean isExcel = (uiStyleMode == DailyStatsStorage.STYLE_EXCEL_COLORS);

            for (LearningCategory cat : table.getCategories()) {
                if (cat.getNumber() > 0 && !emittedNaukaHeader) {
                    emittedNaukaHeader = true;
                    displayRows.add(new DisplayRow(TYPE_GENERAL_NAUKA_SECTION_HEADER, null, null));
                }
                displayRows.add(new DisplayRow(
                        isExcel ? TYPE_EXCEL_CATEGORY_HEADER : TYPE_DARK_CATEGORY_HEADER, cat, null));
                if (!cat.isCollapsed()) {
                    for (LearningSubcategory sub : cat.getSubcategories()) {
                        displayRows.add(new DisplayRow(
                                isExcel ? TYPE_EXCEL_SUBCATEGORY_CARD : TYPE_DARK_SUBCATEGORY, cat, sub));
                    }
                }
            }
            displayRows.add(new DisplayRow(
                    isExcel ? TYPE_EXCEL_FOOTER_SUMA : TYPE_DARK_FOOTER_SUMA, null, null));
            displayRows.add(new DisplayRow(
                    isExcel ? TYPE_EXCEL_FOOTER_KOMENTARZ : TYPE_DARK_FOOTER_KOMENTARZ, null, null));
        } else if (uiStyleMode == DailyStatsStorage.STYLE_EXCEL_COLORS) {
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
            case TYPE_GENERAL_TIME_SUMMARY:
            case TYPE_GENERAL_NAUKA_GRANIE:
                return new GeneralSummaryVH(inflater.inflate(R.layout.item_general_stats_summary_block, parent, false));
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
        } else if (holder instanceof GeneralSummaryVH) {
            if (row.viewType == TYPE_GENERAL_TIME_SUMMARY) {
                bindGeneralTimeSummaryBlock((GeneralSummaryVH) holder);
            } else {
                bindGeneralNaukaGranieBlock((GeneralSummaryVH) holder);
            }
        } else if (holder instanceof DarkSimpleRowVH) {
            bindDarkSimpleRow((DarkSimpleRowVH) holder, row);
        }
    }

    // =========================================================================
    // GENERAL STATS SUMMARY BLOCKS
    // =========================================================================

    private void bindGeneralTimeSummaryBlock(GeneralSummaryVH h) {
        Context ctx = h.itemView.getContext();
        boolean isExcel = (uiStyleMode == DailyStatsStorage.STYLE_EXCEL_COLORS);
        boolean isAppTheme = (uiStyleMode == DailyStatsStorage.STYLE_APP_THEME);

        int bgColor = isExcel ? Color.parseColor("#FFF9D6")
                : (isAppTheme ? AppSettings.getAppColorByKey(ctx, AppColorConfig.KEY_CARD_BG) : Color.parseColor("#000000"));
        int textColor = isExcel ? Color.parseColor("#111111")
                : (isAppTheme ? AppSettings.getAppColorByKey(ctx, AppColorConfig.KEY_PRIMARY_TEXT) : Color.parseColor("#E0E0E0"));
        int mutedColor = isExcel ? Color.parseColor("#444444")
                : (isAppTheme ? AppSettings.getAppColorByKey(ctx, AppColorConfig.KEY_SECONDARY_TEXT) : Color.parseColor("#B5B5B5"));
        int accentColor = isExcel ? Color.parseColor("#0D520D")
                : (isAppTheme ? AppSettings.getAppColorByKey(ctx, AppColorConfig.KEY_ACCENT) : Color.parseColor("#4DB6AC"));
        int dividerColor = isExcel ? Color.BLACK
                : (isAppTheme ? AppSettings.getAppColorByKey(ctx, AppColorConfig.KEY_DIVIDER) : Color.parseColor("#262626"));

        h.root.setBackgroundColor(bgColor);
        h.divider.setBackgroundColor(dividerColor);
        h.btnMenu.setColorFilter(mutedColor);
        h.btnMenu.setOnClickListener(v -> {
            if (listener != null) listener.onGeneralSummaryLabelsEditClicked();
        });

        h.llRows.removeAllViews();
        addGeneralMetricRow(ctx, h.llRows, table.getCzasNaukiLabel(), table.getCzasNaukiMetric(),
                table.getEffectiveNaukaMinutes(), true, textColor, mutedColor, accentColor);
        addGeneralMetricRow(ctx, h.llRows, table.getCzasHobbyLabel(), table.getCzasHobbyMetric(),
                table.getEffectiveHobbyMinutes(), true, textColor, mutedColor, accentColor);
        addGeneralMetricRow(ctx, h.llRows, table.getCzytanieStronLabel(), table.getCzytanieStronMetric(),
                table.getEffectiveReadingPages(), false, textColor, mutedColor, accentColor);
        addGeneralMetricRow(ctx, h.llRows, table.getCzasGraniaLabel(), table.getCzasGraniaMetric(),
                table.getEffectiveGamingMinutes(), true, textColor, mutedColor, accentColor);
    }

    private void addGeneralMetricRow(Context ctx, LinearLayout container, String label,
                                     LearningMetric metric, int effectiveFallbackVal, boolean isTime,
                                     int textColor, int mutedColor, int accentColor) {
        TextView tvLabel = new TextView(ctx);
        tvLabel.setText(label);
        tvLabel.setTextColor(textColor);
        tvLabel.setTextSize(TypedValue.COMPLEX_UNIT_SP, 12.5f);
        tvLabel.setPadding(0, dpToPx(ctx, 2), 0, 0);
        container.addView(tvLabel);

        LinearLayout valRow = new LinearLayout(ctx);
        valRow.setOrientation(LinearLayout.HORIZONTAL);
        valRow.setGravity(Gravity.CENTER_VERTICAL);
        valRow.setMinimumHeight(dpToPx(ctx, 26));
        valRow.setPadding(0, dpToPx(ctx, 2), 0, dpToPx(ctx, 3));

        TypedValue outVal = new TypedValue();
        ctx.getTheme().resolveAttribute(android.R.attr.selectableItemBackground, outVal, true);
        valRow.setBackgroundResource(outVal.resourceId);

        String disp = metric.getDisplayText();
        boolean hasDirectData = metric.hasLoggedData();
        boolean hasFallback = !hasDirectData && effectiveFallbackVal > 0;
        String shownText;
        if (hasDirectData) {
            shownText = "-> " + disp;
        } else if (hasFallback) {
            String autoVal = isTime
                    ? StatsDurationParser.formatMinutes(effectiveFallbackVal)
                    : String.valueOf(effectiveFallbackVal);
            shownText = "-> " + autoVal + " (auto)";
        } else {
            shownText = "-> ";
        }

        TextView tvVal = new TextView(ctx);
        tvVal.setText(shownText);
        tvVal.setTextSize(TypedValue.COMPLEX_UNIT_SP, 12.5f);
        if (hasDirectData || hasFallback) {
            tvVal.setTextColor(accentColor);
            tvVal.setTypeface(null, Typeface.BOLD);
        } else {
            tvVal.setTextColor(mutedColor);
        }
        tvVal.setLayoutParams(new LinearLayout.LayoutParams(
                0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f));
        valRow.addView(tvVal);

        TextView tvPlus = new TextView(ctx);
        tvPlus.setText("+");
        tvPlus.setTextSize(TypedValue.COMPLEX_UNIT_SP, 12.5f);
        tvPlus.setTypeface(null, Typeface.BOLD);
        tvPlus.setTextColor(mutedColor);
        tvPlus.setPadding(dpToPx(ctx, 8), 0, dpToPx(ctx, 4), 0);
        valRow.addView(tvPlus);

        valRow.setOnClickListener(v -> {
            if (listener != null) listener.onGeneralSummaryMetricClicked(label, metric);
        });
        tvLabel.setOnClickListener(v -> {
            if (listener != null) listener.onGeneralSummaryMetricClicked(label, metric);
        });

        container.addView(valRow);
    }

    private void bindGeneralNaukaGranieBlock(GeneralSummaryVH h) {
        Context ctx = h.itemView.getContext();
        boolean isExcel = (uiStyleMode == DailyStatsStorage.STYLE_EXCEL_COLORS);
        boolean isAppTheme = (uiStyleMode == DailyStatsStorage.STYLE_APP_THEME);

        int bgColor = isExcel ? Color.parseColor("#E8F5E9")
                : (isAppTheme ? AppSettings.getAppColorByKey(ctx, AppColorConfig.KEY_CARD_BG) : Color.parseColor("#000000"));
        int textColor = isExcel ? Color.parseColor("#111111")
                : (isAppTheme ? AppSettings.getAppColorByKey(ctx, AppColorConfig.KEY_PRIMARY_TEXT) : Color.parseColor("#E0E0E0"));
        int accentColor = isExcel ? Color.parseColor("#0D520D")
                : (isAppTheme ? AppSettings.getAppColorByKey(ctx, AppColorConfig.KEY_ACCENT) : Color.parseColor("#4DB6AC"));
        int dividerColor = isExcel ? Color.BLACK
                : (isAppTheme ? AppSettings.getAppColorByKey(ctx, AppColorConfig.KEY_DIVIDER) : Color.parseColor("#262626"));

        h.root.setBackgroundColor(bgColor);
        h.divider.setBackgroundColor(dividerColor);
        h.btnMenu.setColorFilter(textColor);

        int learnMins = table.getEffectiveNaukaMinutes();
        int gamingMins = table.getEffectiveGamingMinutes();
        int diffMins = learnMins - gamingMins;

        String learnStr = learnMins > 0 ? StatsDurationParser.formatMinutes(learnMins) : "";
        String gamingStr = gamingMins > 0 ? StatsDurationParser.formatMinutes(gamingMins) : "";
        String diffStr = (learnMins > 0 || gamingMins > 0) ? StatsDurationParser.formatSignedMinutes(diffMins) : "";

        h.llRows.removeAllViews();
        TextView tvBlock = new TextView(ctx);
        String full = table.getNaukaGranieLabel()
                + "\n-> " + learnStr
                + "\n-> " + gamingStr
                + "\n\n" + table.getRoznicaLabel()
                + "\n-> " + diffStr;
        tvBlock.setTextSize(TypedValue.COMPLEX_UNIT_SP, 12.5f);
        tvBlock.setTextColor(textColor);
        tvBlock.setLineSpacing(dpToPx(ctx, 2), 1f);

        if (!diffStr.isEmpty()) {
            SpannableString span = new SpannableString(full);
            int idx = full.lastIndexOf(diffStr);
            if (idx >= 0) {
                int diffColor = diffMins >= 0 ? accentColor : Color.parseColor("#EF5350");
                span.setSpan(new ForegroundColorSpan(diffColor), idx, idx + diffStr.length(), Spanned.SPAN_EXCLUSIVE_EXCLUSIVE);
            }
            tvBlock.setText(span);
        } else {
            tvBlock.setText(full);
        }
        h.llRows.addView(tvBlock);

        View.OnClickListener editAction = v -> {
            if (listener != null) listener.onGeneralNaukaGranieEditClicked();
        };
        h.itemView.setOnClickListener(editAction);
        h.btnMenu.setOnClickListener(editAction);
    }

    // =========================================================================
    // DARK COLORNOTE (AND APP THEME) STYLE BINDERS
    // =========================================================================

    private void bindDarkSimpleRow(DarkSimpleRowVH h, DisplayRow row) {
        Context ctx = h.itemView.getContext();
        boolean isExcel = (uiStyleMode == DailyStatsStorage.STYLE_EXCEL_COLORS);
        boolean isAppTheme = (uiStyleMode == DailyStatsStorage.STYLE_APP_THEME);

        int bgColor = isExcel ? Color.parseColor("#1F4E78")
                : (isAppTheme ? AppSettings.getAppColorByKey(ctx, AppColorConfig.KEY_CARD_BG) : Color.parseColor("#000000"));
        int textColor = isExcel ? Color.WHITE
                : (isAppTheme ? AppSettings.getAppColorByKey(ctx, AppColorConfig.KEY_PRIMARY_TEXT) : Color.parseColor("#E0E0E0"));
        int accentColor = isExcel ? Color.parseColor("#AED581")
                : (isAppTheme ? AppSettings.getAppColorByKey(ctx, AppColorConfig.KEY_ACCENT) : Color.parseColor("#4DB6AC"));
        int dividerColor = isExcel ? Color.BLACK
                : (isAppTheme ? AppSettings.getAppColorByKey(ctx, AppColorConfig.KEY_DIVIDER) : Color.parseColor("#262626"));
        int iconColor = isExcel ? Color.WHITE
                : (isAppTheme ? AppSettings.getAppColorByKey(ctx, AppColorConfig.KEY_SECONDARY_TEXT) : Color.parseColor("#9E9E9E"));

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
            h.tvText.setText(table.getTopBannerText());
            View.OnClickListener editBanner = v -> {
                if (listener != null) listener.onTopRowEditClicked(TOP_ROW_BANNER);
            };
            h.itemView.setOnClickListener(editBanner);
            h.btnMenu.setOnClickListener(editBanner);
        } else if (type == TYPE_DARK_TOP_DATE) {
            if (isExcel) {
                h.itemView.setBackgroundColor(Color.parseColor("#FFF9D6"));
                h.tvText.setTextColor(Color.parseColor("#111111"));
                h.btnMenu.setColorFilter(Color.parseColor("#555555"));
            }
            String override = table.getTopDateOverride();
            String full = !override.isEmpty()
                    ? override
                    : DailyStatsTemplateProvider.formatSqlDateToShort(currentSqlDate);
            Matcher m = SHORT_DATE_PATTERN.matcher(full);
            if (m.find() && !isExcel) {
                SpannableString span = new SpannableString(full);
                span.setSpan(new ForegroundColorSpan(accentColor), m.start(1), m.end(1), Spanned.SPAN_EXCLUSIVE_EXCLUSIVE);
                h.tvText.setText(span);
            } else {
                h.tvText.setText(full);
            }
            View.OnClickListener editDate = v -> {
                if (listener != null) listener.onTopRowEditClicked(TOP_ROW_DATE);
            };
            h.itemView.setOnClickListener(editDate);
            h.btnMenu.setOnClickListener(editDate);
        } else if (type == TYPE_DARK_TOP_TOTAL) {
            int mins = table.getTotalMinutes();
            String valStr = mins > 0 ? StatsDurationParser.formatMinutes(mins) : "";
            String tgt = table.getTopTotalTarget();
            String line2 = "-> " + valStr + (tgt.isEmpty() ? "" : "/" + tgt);
            String full = table.getTopTotalLabel() + "\n" + line2;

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
            h.itemView.setOnClickListener(v -> {
                if (listener != null) listener.onSumaClicked();
            });
            h.btnMenu.setOnClickListener(v -> {
                if (listener != null) listener.onTopRowEditClicked(TOP_ROW_TOTAL);
            });
            h.itemView.setOnLongClickListener(v -> {
                if (listener != null) listener.onTopRowEditClicked(TOP_ROW_TOTAL);
                return true;
            });
        } else if (type == TYPE_GENERAL_NAUKA_SECTION_HEADER) {
            int checked = table.getNaukaCheckedCount();
            int total = table.getNaukaTotalCount();
            int naukaMins = table.getNaukaSubcategoriesMinutes();
            String countStr = "- - -> " + checked + "/" + total;
            String timeSuffix = naukaMins > 0 ? "  (" + StatsDurationParser.formatMinutes(naukaMins) + ")" : "";
            String full = table.getNaukaSectionLabel() + "\n" + countStr + timeSuffix;
            SpannableString span = new SpannableString(full);
            if (naukaMins > 0) {
                String tStr = StatsDurationParser.formatMinutes(naukaMins);
                int idx = full.lastIndexOf(tStr);
                if (idx >= 0) {
                    span.setSpan(new ForegroundColorSpan(accentColor), idx, idx + tStr.length(), Spanned.SPAN_EXCLUSIVE_EXCLUSIVE);
                }
            }
            h.tvText.setText(span);
            View.OnClickListener editLabel = v -> {
                if (listener != null) listener.onGeneralNaukaSectionLabelEditClicked();
            };
            h.itemView.setOnClickListener(editLabel);
            h.btnMenu.setOnClickListener(editLabel);
        } else if (type == TYPE_DARK_CATEGORY_HEADER) {
            LearningCategory cat = row.category;
            String baseLine;
            if (table.isGeneralStatsMode() && cat.getNumber() == 0) {
                baseLine = cat.getName() + "\n- - -> "
                        + table.getOgolneCheckedCount() + "/" + table.getOgolneTotalCount();
            } else {
                baseLine = cat.getDarkDisplayText();
            }
            String collapseTag = cat.isCollapsed() ? " [+]" : "";
            int catMins = cat.getTotalMinutes();
            String catTimeSuffix = catMins > 0 ? "  (" + StatsDurationParser.formatMinutes(catMins) + ")" : "";
            String full = baseLine + catTimeSuffix + collapseTag;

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
            h.itemView.setOnClickListener(v -> {
                if (listener != null) listener.onToggleCategoryCollapse(cat);
            });
            h.itemView.setOnLongClickListener(v -> {
                if (listener != null) listener.onCategoryMenuClicked(h.btnMenu, cat);
                return true;
            });
            h.btnMenu.setOnClickListener(v -> {
                if (listener != null) listener.onCategoryMenuClicked(v, cat);
            });
        } else if (type == TYPE_DARK_FOOTER_SUMA) {
            int mins = table.isGeneralStatsMode() ? table.getNaukaSubcategoriesMinutes() : table.getTotalMinutes();
            int pages = table.getTotalPages();
            String tgt = table.getTopTotalTarget();
            String valStr = (mins > 0 ? StatsDurationParser.formatMinutes(mins) : "0'") + (tgt.isEmpty() ? "" : "/" + tgt);
            if (pages > 0) valStr += "  (" + pages + " str.)";
            String label = table.getSumaLabel();
            String full = (label.endsWith(":") ? label : label + ":") + "\n-> " + valStr;
            SpannableString span = new SpannableString(full);
            int idx = full.indexOf(valStr);
            if (idx >= 0 && mins > 0) {
                span.setSpan(new ForegroundColorSpan(accentColor), idx, idx + valStr.length(), Spanned.SPAN_EXCLUSIVE_EXCLUSIVE);
            }
            h.tvText.setText(span);
            h.itemView.setOnClickListener(v -> {
                if (listener != null) listener.onSumaClicked();
            });
            h.btnMenu.setOnClickListener(v -> {
                if (listener != null) listener.onSumaEditClicked();
            });
        } else if (type == TYPE_DARK_FOOTER_KOMENTARZ) {
            String comment = table.getComment() != null ? table.getComment().trim() : "";
            String valStr = comment.isEmpty() ? "(tap to add comment...)" : comment;
            String label = table.getKomentarzLabel();
            h.tvText.setText((label.endsWith(":") ? label : label + ":") + "\n-> " + valStr);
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

        TypedValue outVal = new TypedValue();
        ctx.getTheme().resolveAttribute(android.R.attr.selectableItemBackground, outVal, true);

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
                tvAct.setPadding(0, i == 0 ? dpToPx(ctx, 2) : padTopAct, 0, dpToPx(ctx, 2));
                tvAct.setBackgroundResource(outVal.resourceId);
                tvAct.setOnClickListener(v -> {
                    if (listener != null) listener.onActivityEditClicked(cat, sub, act);
                });
                tvAct.setOnLongClickListener(v -> {
                    if (listener != null) listener.onActivityEditClicked(cat, sub, act);
                    return true;
                });
                h.llActivities.addView(tvAct);
            }

            for (LearningMetric metric : act.getMetrics()) {
                LinearLayout mRow = new LinearLayout(ctx);
                mRow.setOrientation(LinearLayout.HORIZONTAL);
                mRow.setGravity(Gravity.CENTER_VERTICAL);
                mRow.setPadding(0, padMetricV, padEnd, padMetricV);
                mRow.setMinimumHeight(dpToPx(ctx, 26));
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
                tvLine.setLayoutParams(new LinearLayout.LayoutParams(
                        0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f));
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
        boolean showOgolne = (subMins > 0 || subPages > 0) && (!table.isGeneralStatsMode() || acts.size() > 1);
        if (showOgolne) {
            String ogLabel = sub.getOgolneLabel();
            StringBuilder sb = new StringBuilder(ogLabel.endsWith(":") ? ogLabel : ogLabel + ":");
            if (subPages > 0) {
                sb.append("\n-> ").append(subPages).append(" str.");
            }
            if (subMins > 0) {
                sb.append("\n-> ").append(StatsDurationParser.formatMinutes(subMins)).append("/20'");
            }
            h.tvSummary.setText(sb.toString());
            h.tvSummary.setTextColor(sub.isChecked() ? dimmedChecked : accentColor);
            h.tvSummary.setVisibility(View.VISIBLE);
            h.tvSummary.setOnClickListener(v -> {
                if (listener != null) listener.onSubcategoryOgolneEditClicked(cat, sub);
            });
        } else {
            h.tvSummary.setVisibility(View.GONE);
            h.tvSummary.setOnClickListener(null);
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
        String title = (table.isGeneralStatsMode() && cat.getNumber() == 0)
                ? cat.getName() + " (- - -> " + table.getOgolneCheckedCount() + "/" + table.getOgolneTotalCount() + ")"
                : cat.getName();
        h.tvTitle.setText(arrow + title);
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
        h.itemView.setOnLongClickListener(v -> {
            if (listener != null) listener.onCategoryMenuClicked(h.itemView, cat);
            return true;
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

        View.OnClickListener openSubMenu = v -> {
            if (listener != null) listener.onSubcategoryLongPressed(cat, sub);
        };
        View.OnLongClickListener subLongClick = v -> {
            if (listener != null) listener.onSubcategoryLongPressed(cat, sub);
            return true;
        };
        h.tvNum.setOnClickListener(openSubMenu);
        h.tvNum.setOnLongClickListener(subLongClick);
        h.tvName.setOnClickListener(openSubMenu);
        h.tvName.setOnLongClickListener(subLongClick);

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

            boolean showActivityCol = !act.getName().trim().isEmpty();
            if (showActivityCol) {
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
                    if (listener != null) listener.onActivityEditClicked(cat, sub, act);
                });
                tvAct.setOnLongClickListener(subLongClick);
                actRow.addView(tvAct);

                View vDiv = new View(ctx);
                vDiv.setBackgroundColor(borderColor);
                actRow.addView(vDiv, new LinearLayout.LayoutParams(oneDp, LinearLayout.LayoutParams.MATCH_PARENT));
            }

            LinearLayout metricsCol = new LinearLayout(ctx);
            metricsCol.setOrientation(LinearLayout.VERTICAL);
            metricsCol.setLayoutParams(new LinearLayout.LayoutParams(
                    0, LinearLayout.LayoutParams.WRAP_CONTENT, showActivityCol ? 1.15f : 2.2f));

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
            h.tvLabel.setText(table.getSumaLabel());
            int totalMins = table.isGeneralStatsMode() ? table.getNaukaSubcategoriesMinutes() : table.getTotalMinutes();
            int totalPages = table.getTotalPages();
            String tgt = table.getTopTotalTarget();
            StringBuilder sb = new StringBuilder();
            sb.append(totalMins > 0 ? StatsDurationParser.formatMinutes(totalMins) : "0'");
            if (!tgt.isEmpty()) sb.append(" / ").append(tgt);
            if (totalPages > 0) {
                sb.append("  (").append(totalPages).append(" str.)");
            }
            h.tvValue.setText(sb.toString());
            h.itemView.setOnClickListener(v -> {
                if (listener != null) listener.onSumaClicked();
            });
            h.itemView.setOnLongClickListener(v -> {
                if (listener != null) listener.onSumaEditClicked();
                return true;
            });
        } else {
            h.tvLabel.setText(table.getKomentarzLabel());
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

    static class GeneralSummaryVH extends RecyclerView.ViewHolder {
        final View root;
        final LinearLayout llRows;
        final ImageButton btnMenu;
        final View divider;

        GeneralSummaryVH(@NonNull View itemView) {
            super(itemView);
            root = itemView.findViewById(R.id.generalSummaryRoot);
            llRows = itemView.findViewById(R.id.llGeneralSummaryRows);
            btnMenu = itemView.findViewById(R.id.btnGeneralSummaryMenu);
            divider = itemView.findViewById(R.id.viewGeneralSummaryDivider);
        }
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
# 8. Update DailyStatsActivity.java (General stats shares full Learning feature set)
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
import android.text.InputType;
import android.text.TextWatcher;
import android.view.View;
import android.widget.AdapterView;
import android.widget.ArrayAdapter;
import android.widget.Button;
import android.widget.CheckBox;
import android.widget.EditText;
import android.widget.LinearLayout;
import android.widget.PopupMenu;
import android.widget.ScrollView;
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
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.general.GeneralStatsStorage;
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
    private Button btnSecondaryAction;
    private Button btnQuickAction;

    private RecyclerView recyclerView;
    private DailyStatAdapter adapter;

    private RecyclerView structuredRecyclerView;
    private LearningExcelAdapter generalAdapter;
    private LearningExcelAdapter learningAdapter;

    private String currentSqlDate;
    private DailyStatSection activeSection = DailyStatSection.GENERAL_STATS;
    private List<DailyStatItem> currentItems = new ArrayList<>();
    private LearningExcelTable currentGeneralTable = new LearningExcelTable();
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

    private boolean isStructuredSection() {
        return activeSection == DailyStatSection.GENERAL_STATS || activeSection == DailyStatSection.LEARNING;
    }

    private LearningExcelTable getActiveTable() {
        return activeSection == DailyStatSection.GENERAL_STATS ? currentGeneralTable : currentLearningTable;
    }

    private LearningExcelAdapter getActiveStructuredAdapter() {
        return activeSection == DailyStatSection.GENERAL_STATS ? generalAdapter : learningAdapter;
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
        btnSecondaryAction = findViewById(R.id.btnSectionSecondaryAction);
        btnQuickAction = findViewById(R.id.btnSectionQuickAction);

        recyclerView = findViewById(R.id.rvDailyStats);
        recyclerView.setLayoutManager(new LinearLayoutManager(this));
        adapter = new DailyStatAdapter();
        recyclerView.setAdapter(adapter);

        structuredRecyclerView = findViewById(R.id.rvLearningExcel);
        structuredRecyclerView.setLayoutManager(new LinearLayoutManager(this));
        generalAdapter = new LearningExcelAdapter();
        learningAdapter = new LearningExcelAdapter();
    }

    private void setupListeners() {
        btnBack.setOnClickListener(v -> finish());
        btnAddItem.setOnClickListener(v -> {
            if (isStructuredSection()) {
                showStructuredAddChooserDialog();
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

        btnSecondaryAction.setOnClickListener(v -> toggleCollapseAllCategories());

        btnQuickAction.setOnClickListener(v -> {
            if (activeSection == DailyStatSection.GENERAL_STATS) {
                showSyncGeneralStatsDialog();
            } else if (activeSection == DailyStatSection.LEARNING) {
                toggleCollapseAllCategories();
            } else {
                recalculateCurrentSectionHeader();
            }
        });

        adapter.setListener(new DailyStatAdapter.OnItemInteractionListener() {
            @Override
            public void onItemClick(int position, DailyStatItem item) {
                if (item.isPureSeparatorLine()) {
                    showEditItemDialog(position, item, false);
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

        LearningExcelAdapter.OnExcelInteractionListener structuredListener = new LearningExcelAdapter.OnExcelInteractionListener() {
            @Override
            public void onToggleCategoryCollapse(LearningCategory category) {
                category.setCollapsed(!category.isCollapsed());
                getActiveStructuredAdapter().rebuildDisplayRows();
                updateHeaderAndSectionButtons();
            }

            @Override
            public void onCategoryMenuClicked(View anchor, LearningCategory category) {
                showCategoryActionsDialog(category);
            }

            @Override
            public void onTopRowEditClicked(int topRowKind) {
                showEditTopRowDialog(topRowKind);
            }

            @Override
            public void onMetricClicked(LearningCategory category, LearningSubcategory subcategory,
                                        LearningActivityRow activity, LearningMetric metric) {
                String path = category.getName() + " > " + subcategory.getNumber()
                        + (subcategory.getName().isEmpty() ? "" : ". " + subcategory.getName())
                        + (activity.getName().isEmpty() ? "" : " > " + activity.getName());
                showAddMetricDialog(path, metric);
            }

            @Override
            public void onGeneralSummaryMetricClicked(String label, LearningMetric metric) {
                showAddMetricDialog("General stats > " + label, metric);
            }

            @Override
            public void onGeneralSummaryLabelsEditClicked() {
                showEditGeneralSummaryLabelsDialog();
            }

            @Override
            public void onGeneralNaukaGranieEditClicked() {
                showEditNaukaGranieLabelsDialog();
            }

            @Override
            public void onGeneralNaukaSectionLabelEditClicked() {
                showEditNaukaSectionLabelDialog();
            }

            @Override
            public void onActivityEditClicked(LearningCategory category, LearningSubcategory subcategory,
                                              LearningActivityRow activity) {
                showEditActivityDialog(category, subcategory, activity);
            }

            @Override
            public void onSubcategoryLongPressed(LearningCategory category, LearningSubcategory subcategory) {
                showSubcategoryActionsDialog(category, subcategory);
            }

            @Override
            public void onSubcategoryCheckToggled(LearningCategory category, LearningSubcategory subcategory) {
                subcategory.setChecked(!subcategory.isChecked());
                onStructuredTableMutated();
            }

            @Override
            public void onSubcategoryOgolneEditClicked(LearningCategory category, LearningSubcategory subcategory) {
                showEditOgolneLabelDialog(subcategory);
            }

            @Override
            public void onSumaClicked() {
                showSumaBreakdownDialog();
            }

            @Override
            public void onSumaEditClicked() {
                showEditSumaLabelDialog();
            }

            @Override
            public void onKomentarzClicked() {
                showEditCommentDialog();
            }
        };

        generalAdapter.setListener(structuredListener);
        learningAdapter.setListener(structuredListener);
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
        if (activeSection == DailyStatSection.GENERAL_STATS) {
            recyclerView.setVisibility(View.GONE);
            structuredRecyclerView.setVisibility(View.VISIBLE);
            currentGeneralTable = GeneralStatsStorage.loadTable(this, currentSqlDate);
            structuredRecyclerView.setAdapter(generalAdapter);
            generalAdapter.setTable(currentGeneralTable, currentSqlDate);
        } else if (activeSection == DailyStatSection.LEARNING) {
            recyclerView.setVisibility(View.GONE);
            structuredRecyclerView.setVisibility(View.VISIBLE);
            currentLearningTable = LearningExcelStorage.loadTable(this, currentSqlDate);
            structuredRecyclerView.setAdapter(learningAdapter);
            learningAdapter.setTable(currentLearningTable, currentSqlDate);
        } else {
            structuredRecyclerView.setVisibility(View.GONE);
            recyclerView.setVisibility(View.VISIBLE);
            currentItems = DailyStatsStorage.loadItems(this, currentSqlDate, activeSection);
            adapter.setItems(currentItems);
            recyclerView.scrollToPosition(0);
        }
        updateHeaderAndSectionButtons();
    }

    private void onListMutated() {
        DailyStatsStorage.saveItems(this, currentSqlDate, activeSection, currentItems);
        updateHeaderAndSectionButtons();
    }

    private void onStructuredTableMutated() {
        if (activeSection == DailyStatSection.GENERAL_STATS) {
            GeneralStatsStorage.saveTable(this, currentSqlDate, currentGeneralTable);
            generalAdapter.rebuildDisplayRows();
        } else {
            LearningExcelStorage.saveTable(this, currentSqlDate, currentLearningTable);
            learningAdapter.rebuildDisplayRows();
        }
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

        if (activeSection == DailyStatSection.GENERAL_STATS) {
            int ogC = currentGeneralTable.getOgolneCheckedCount();
            int ogT = currentGeneralTable.getOgolneTotalCount();
            int nkC = currentGeneralTable.getNaukaCheckedCount();
            int nkT = currentGeneralTable.getNaukaTotalCount();
            int mins = currentGeneralTable.getEffectiveNaukaMinutes();
            String savedTag = GeneralStatsStorage.hasSavedDay(this, currentSqlDate) ? "Saved" : "Template";
            tvSectionStatsInfo.setText(String.format(Locale.getDefault(),
                    "Og{{u00F3}}lne: %d/%d | Nauka: %d/%d | %s (%s)",
                    ogC, ogT, nkC, nkT,
                    mins > 0 ? StatsDurationParser.formatMinutes(mins) : "0'",
                    savedTag));

            btnSecondaryAction.setVisibility(View.VISIBLE);
            btnSecondaryAction.setText(areAllCategoriesCollapsed(currentGeneralTable) ? "Expand All" : "Collapse All");
            btnQuickAction.setText("Sync Totals");
        } else if (activeSection == DailyStatSection.LEARNING) {
            int totalMins = currentLearningTable.getTotalMinutes();
            int totalPages = currentLearningTable.getTotalPages();
            int loggedCells = currentLearningTable.getLoggedMetricCount();
            String savedTag = LearningExcelStorage.hasSavedDay(this, currentSqlDate) ? "Saved" : "Template";
            String tgt = currentLearningTable.getTopTotalTarget();
            StringBuilder info = new StringBuilder();
            info.append("{{u0141}}{{u0105}}czny czas: ").append(totalMins > 0 ? StatsDurationParser.formatMinutes(totalMins) : "0'");
            if (!tgt.isEmpty()) info.append("/").append(tgt);
            if (totalPages > 0) {
                info.append(" | ").append(totalPages).append(" str.");
            }
            info.append(" | Logged: ").append(loggedCells).append(" (").append(savedTag).append(")");
            tvSectionStatsInfo.setText(info.toString());

            btnSecondaryAction.setVisibility(View.GONE);
            btnQuickAction.setText(areAllCategoriesCollapsed(currentLearningTable) ? "Expand All" : "Collapse All");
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

            btnSecondaryAction.setVisibility(View.GONE);
            btnQuickAction.setText("Calc Total");
        }

        styleSectionTabs();
    }

    private boolean areAllCategoriesCollapsed(LearningExcelTable table) {
        for (LearningCategory cat : table.getCategories()) {
            if (!cat.isCollapsed()) return false;
        }
        return true;
    }

    private void toggleCollapseAllCategories() {
        LearningExcelTable table = getActiveTable();
        boolean anyExpanded = !areAllCategoriesCollapsed(table);
        for (LearningCategory cat : table.getCategories()) {
            cat.setCollapsed(anyExpanded);
        }
        getActiveStructuredAdapter().rebuildDisplayRows();
        updateHeaderAndSectionButtons();
    }

    private void applyStyle() {
        int styleMode = DailyStatsStorage.getUiStyleMode(this);
        boolean isDarkMode = (styleMode != DailyStatsStorage.STYLE_APP_THEME);
        adapter.setOriginalDarkStyle(isDarkMode);
        generalAdapter.setUiStyleMode(styleMode);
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
            styleCompactControlButton(btnSecondaryAction, btnDarkBg, textLight);
            styleCompactControlButton(btnQuickAction, btnDarkBg, Color.parseColor("#4DB6AC"));

            structuredRecyclerView.setPadding(0, 0, 0, 0);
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
            styleCompactControlButton(btnSecondaryAction, btnColor, btnTextColor);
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
    // STRUCTURED SECTION DIALOGS (SHARED BY BOTH GENERAL STATS & LEARNING)
    // =========================================================================

    private void showEditGeneralSummaryLabelsDialog() {
        int pad = Math.round(16 * getResources().getDisplayMetrics().density);
        ScrollView sv = new ScrollView(this);
        LinearLayout ll = new LinearLayout(this);
        ll.setOrientation(LinearLayout.VERTICAL);
        ll.setPadding(pad, pad, pad, pad);
        sv.addView(ll);

        EditText etLearn = new EditText(this);
        etLearn.setText(currentGeneralTable.getCzasNaukiLabel());
        ll.addView(etLearn);

        EditText etHobby = new EditText(this);
        etHobby.setText(currentGeneralTable.getCzasHobbyLabel());
        ll.addView(etHobby);

        EditText etPages = new EditText(this);
        etPages.setText(currentGeneralTable.getCzytanieStronLabel());
        ll.addView(etPages);

        EditText etGame = new EditText(this);
        etGame.setText(currentGeneralTable.getCzasGraniaLabel());
        ll.addView(etGame);

        AlertDialog dialog = new AlertDialog.Builder(this)
                .setTitle("Edit Summary Labels")
                .setView(sv)
                .setPositiveButton("Save", (d, w) -> {
                    currentGeneralTable.setCzasNaukiLabel(etLearn.getText().toString().trim());
                    currentGeneralTable.setCzasHobbyLabel(etHobby.getText().toString().trim());
                    currentGeneralTable.setCzytanieStronLabel(etPages.getText().toString().trim());
                    currentGeneralTable.setCzasGraniaLabel(etGame.getText().toString().trim());
                    onStructuredTableMutated();
                })
                .setNegativeButton("Cancel", null)
                .create();
        dialog.show();
        ThemeHelper.styleAlertDialog(dialog);

        int pText = AppSettings.getAppColorByKey(this, AppColorConfig.KEY_PRIMARY_TEXT);
        int sText = AppSettings.getAppColorByKey(this, AppColorConfig.KEY_SECONDARY_TEXT);
        int accent = AppSettings.getAppColorByKey(this, AppColorConfig.KEY_ACCENT);
        for (EditText et : new EditText[]{etLearn, etHobby, etPages, etGame}) ThemeHelper.applyEditTextColors(et, pText, sText, accent);
    }

    private void showEditNaukaGranieLabelsDialog() {
        int pad = Math.round(16 * getResources().getDisplayMetrics().density);
        LinearLayout ll = new LinearLayout(this);
        ll.setOrientation(LinearLayout.VERTICAL);
        ll.setPadding(pad, pad, pad, pad);

        EditText etTop = new EditText(this);
        etTop.setText(currentGeneralTable.getNaukaGranieLabel());
        ll.addView(etTop);

        EditText etDiff = new EditText(this);
        etDiff.setText(currentGeneralTable.getRoznicaLabel());
        ll.addView(etDiff);

        AlertDialog dialog = new AlertDialog.Builder(this)
                .setTitle("Edit Diff Labels")
                .setView(ll)
                .setPositiveButton("Save", (d, w) -> {
                    currentGeneralTable.setNaukaGranieLabel(etTop.getText().toString().trim());
                    currentGeneralTable.setRoznicaLabel(etDiff.getText().toString().trim());
                    onStructuredTableMutated();
                })
                .setNegativeButton("Cancel", null)
                .create();
        dialog.show();
        ThemeHelper.styleAlertDialog(dialog);

        int pText = AppSettings.getAppColorByKey(this, AppColorConfig.KEY_PRIMARY_TEXT);
        int sText = AppSettings.getAppColorByKey(this, AppColorConfig.KEY_SECONDARY_TEXT);
        int accent = AppSettings.getAppColorByKey(this, AppColorConfig.KEY_ACCENT);
        ThemeHelper.applyEditTextColors(etTop, pText, sText, accent);
        ThemeHelper.applyEditTextColors(etDiff, pText, sText, accent);
    }

    private void showEditNaukaSectionLabelDialog() {
        int pad = Math.round(16 * getResources().getDisplayMetrics().density);
        EditText et = new EditText(this);
        et.setText(currentGeneralTable.getNaukaSectionLabel());
        et.setPadding(pad, pad, pad, pad);

        AlertDialog dialog = new AlertDialog.Builder(this)
                .setTitle("Edit Section Title")
                .setView(et)
                .setPositiveButton("Save", (d, w) -> {
                    currentGeneralTable.setNaukaSectionLabel(et.getText().toString().trim());
                    onStructuredTableMutated();
                })
                .setNegativeButton("Cancel", null)
                .create();
        dialog.show();
        ThemeHelper.styleAlertDialog(dialog);
        ThemeHelper.applyEditTextColors(et, AppSettings.getAppColorByKey(this, AppColorConfig.KEY_PRIMARY_TEXT),
                AppSettings.getAppColorByKey(this, AppColorConfig.KEY_SECONDARY_TEXT),
                AppSettings.getAppColorByKey(this, AppColorConfig.KEY_ACCENT));
    }

    private void showStructuredAddChooserDialog() {
        String[] options = new String[]{
                "Add Activity Row (to existing topic)",
                "Add Topic / Subcategory (to main category)",
                "Add New Main Category"
        };
        AlertDialog dialog = new AlertDialog.Builder(this)
                .setTitle("Add to " + activeSection.getDisplayName())
                .setItems(options, (d, which) -> {
                    if (which == 0) {
                        showAddActivityDialog(null, null);
                    } else if (which == 1) {
                        showAddSubcategoryDialog(null);
                    } else if (which == 2) {
                        showAddMainCategoryDialog();
                    }
                })
                .setNegativeButton("Cancel", null)
                .create();
        dialog.show();
        ThemeHelper.styleAlertDialog(dialog);
    }

    private void showCategoryActionsDialog(LearningCategory category) {
        List<LearningCategory> cats = getActiveTable().getCategories();
        int idx = cats.indexOf(category);

        String[] options = new String[]{
                "Edit main category text",
                "Add topic (subcategory) here",
                category.isCollapsed() ? "Expand category" : "Collapse category",
                "Move main category up",
                "Move main category down",
                "Delete main category"
        };

        AlertDialog dialog = new AlertDialog.Builder(this)
                .setTitle(category.getName())
                .setItems(options, (d, which) -> {
                    if (which == 0) {
                        showEditMainCategoryDialog(category);
                    } else if (which == 1) {
                        showAddSubcategoryDialog(category);
                    } else if (which == 2) {
                        category.setCollapsed(!category.isCollapsed());
                        getActiveStructuredAdapter().rebuildDisplayRows();
                        updateHeaderAndSectionButtons();
                    } else if (which == 3) {
                        if (idx > 0) {
                            Collections.swap(cats, idx, idx - 1);
                            onStructuredTableMutated();
                        }
                    } else if (which == 4) {
                        if (idx >= 0 && idx < cats.size() - 1) {
                            Collections.swap(cats, idx, idx + 1);
                            onStructuredTableMutated();
                        }
                    } else if (which == 5) {
                        confirmDeleteMainCategory(category);
                    }
                })
                .setNegativeButton("Close", null)
                .create();
        dialog.show();
        ThemeHelper.styleAlertDialog(dialog);
    }

    private void showEditMainCategoryDialog(LearningCategory category) {
        int pad = Math.round(16 * getResources().getDisplayMetrics().density);
        ScrollView sv = new ScrollView(this);
        LinearLayout ll = new LinearLayout(this);
        ll.setOrientation(LinearLayout.VERTICAL);
        ll.setPadding(pad, pad, pad, pad);
        sv.addView(ll);

        TextView lblNum = new TextView(this);
        lblNum.setText("Category Number:");
        ll.addView(lblNum);

        EditText etNum = new EditText(this);
        etNum.setInputType(InputType.TYPE_CLASS_NUMBER);
        etNum.setText(String.valueOf(category.getNumber()));
        ll.addView(etNum);

        TextView lblName = new TextView(this);
        lblName.setText("Main Category Name:");
        lblName.setPadding(0, pad / 2, 0, 0);
        ll.addView(lblName);

        EditText etName = new EditText(this);
        etName.setInputType(InputType.TYPE_CLASS_TEXT | InputType.TYPE_TEXT_FLAG_MULTI_LINE | InputType.TYPE_TEXT_FLAG_CAP_SENTENCES);
        etName.setText(category.getName());
        ll.addView(etName);

        TextView lblDark = new TextView(this);
        lblDark.setText("Dark List Header Text:");
        lblDark.setPadding(0, pad / 2, 0, 0);
        ll.addView(lblDark);

        final boolean[] darkManuallyEdited = {
                category.getDarkDisplayOverride() != null && !category.getDarkDisplayOverride().trim().isEmpty()
        };
        final boolean[] updatingDarkFromCode = {false};

        EditText etDark = new EditText(this);
        etDark.setInputType(InputType.TYPE_CLASS_TEXT | InputType.TYPE_TEXT_FLAG_MULTI_LINE);
        etDark.setMinLines(2);
        etDark.setText(category.getDarkDisplayText());
        ll.addView(etDark);

        etDark.addTextChangedListener(new TextWatcher() {
            @Override public void beforeTextChanged(CharSequence s, int start, int count, int after) {}
            @Override public void onTextChanged(CharSequence s, int start, int before, int count) {
                if (!updatingDarkFromCode[0]) {
                    darkManuallyEdited[0] = true;
                }
            }
            @Override public void afterTextChanged(Editable s) {}
        });

        TextWatcher autoSyncWatcher = new TextWatcher() {
            @Override public void beforeTextChanged(CharSequence s, int start, int count, int after) {}
            @Override public void onTextChanged(CharSequence s, int start, int before, int count) {
                if (!darkManuallyEdited[0]) {
                    int n = parseSafeInt(etNum.getText().toString());
                    if (n <= 0) n = category.getNumber();
                    String nm = etName.getText().toString().trim();
                    String clean = nm.replaceFirst("^\\d+\\s*[-\\u2013]\\s*", "");
                    String nextAuto = n + " - " + clean;
                    updatingDarkFromCode[0] = true;
                    etDark.setText(nextAuto);
                    updatingDarkFromCode[0] = false;
                }
            }
            @Override public void afterTextChanged(Editable s) {}
        };
        etNum.addTextChangedListener(autoSyncWatcher);
        etName.addTextChangedListener(autoSyncWatcher);

        TextView lblColor = new TextView(this);
        lblColor.setText("Excel Background Color (#HEX):");
        lblColor.setPadding(0, pad / 2, 0, 0);
        ll.addView(lblColor);

        EditText etColor = new EditText(this);
        etColor.setInputType(InputType.TYPE_CLASS_TEXT);
        etColor.setText(category.getBgColorHex());
        ll.addView(etColor);

        AlertDialog dialog = new AlertDialog.Builder(this)
                .setTitle("Edit Main Category")
                .setView(sv)
                .setPositiveButton("Save", (d, w) -> {
                    int newNum = parseSafeInt(etNum.getText().toString());
                    if (newNum >= 0 && !etNum.getText().toString().trim().isEmpty()) {
                        category.setNumber(newNum);
                    }
                    String newName = etName.getText().toString().trim();
                    if (!newName.isEmpty()) category.setName(newName);

                    String enteredDark = etDark.getText().toString().trim();
                    String expectedAuto = category.getAutoDarkDisplayText();
                    if (enteredDark.isEmpty() || enteredDark.equals(expectedAuto)) {
                        category.setDarkDisplayOverride(null);
                    } else {
                        category.setDarkDisplayOverride(enteredDark);
                    }

                    String hex = etColor.getText().toString().trim();
                    if (!hex.isEmpty()) {
                        try {
                            Color.parseColor(hex);
                            category.setBgColorHex(hex);
                        } catch (Exception ignored) {}
                    }
                    onStructuredTableMutated();
                })
                .setNeutralButton("Reset Auto", (d, w) -> {
                    int newNum = parseSafeInt(etNum.getText().toString());
                    if (newNum >= 0 && !etNum.getText().toString().trim().isEmpty()) {
                        category.setNumber(newNum);
                    }
                    String newName = etName.getText().toString().trim();
                    if (!newName.isEmpty()) category.setName(newName);
                    category.setDarkDisplayOverride(null);
                    onStructuredTableMutated();
                })
                .setNegativeButton("Cancel", null)
                .create();
        dialog.show();
        ThemeHelper.styleAlertDialog(dialog);

        int pText = AppSettings.getAppColorByKey(this, AppColorConfig.KEY_PRIMARY_TEXT);
        int sText = AppSettings.getAppColorByKey(this, AppColorConfig.KEY_SECONDARY_TEXT);
        int accent = AppSettings.getAppColorByKey(this, AppColorConfig.KEY_ACCENT);
        for (TextView tv : new TextView[]{lblNum, lblName, lblDark, lblColor}) tv.setTextColor(sText);
        for (EditText et : new EditText[]{etNum, etName, etDark, etColor}) ThemeHelper.applyEditTextColors(et, pText, sText, accent);
    }

    private void showAddMainCategoryDialog() {
        LearningExcelTable table = getActiveTable();
        int pad = Math.round(16 * getResources().getDisplayMetrics().density);
        LinearLayout ll = new LinearLayout(this);
        ll.setOrientation(LinearLayout.VERTICAL);
        ll.setPadding(pad, pad, pad, pad);

        int nextNum = table.getCategories().size() + 1;
        EditText etNum = new EditText(this);
        etNum.setInputType(InputType.TYPE_CLASS_NUMBER);
        etNum.setHint("Category number");
        etNum.setText(String.valueOf(nextNum));
        ll.addView(etNum);

        EditText etName = new EditText(this);
        etName.setHint("Main Category name (e.g. " + nextNum + " - Architecture)");
        etName.setInputType(InputType.TYPE_CLASS_TEXT | InputType.TYPE_TEXT_FLAG_CAP_SENTENCES);
        ll.addView(etName);

        EditText etFirstTopic = new EditText(this);
        etFirstTopic.setHint("First topic name (optional, e.g. Clean Code)");
        etFirstTopic.setInputType(InputType.TYPE_CLASS_TEXT | InputType.TYPE_TEXT_FLAG_CAP_SENTENCES);
        ll.addView(etFirstTopic);

        AlertDialog dialog = new AlertDialog.Builder(this)
                .setTitle("Add Main Category")
                .setView(ll)
                .setPositiveButton("Add", (d, w) -> {
                    int num = parseSafeInt(etNum.getText().toString());
                    if (num <= 0) num = nextNum;
                    String name = etName.getText().toString().trim();
                    if (name.isEmpty()) {
                        Toast.makeText(this, "Enter category name", Toast.LENGTH_SHORT).show();
                        return;
                    }
                    List<LearningSubcategory> subs = new ArrayList<>();
                    String firstTopic = etFirstTopic.getText().toString().trim();
                    if (!firstTopic.isEmpty()) {
                        subs.add(new LearningSubcategory("1", firstTopic,
                                Collections.singletonList(new LearningActivityRow("P+R", null,
                                        Collections.singletonList(new LearningMetric(LearningMetric.MetricType.TIME, "20'"))))));
                    }
                    table.getCategories().add(new LearningCategory(num, name, "#607D8B", false, subs));
                    onStructuredTableMutated();
                })
                .setNegativeButton("Cancel", null)
                .create();
        dialog.show();
        ThemeHelper.styleAlertDialog(dialog);

        int pText = AppSettings.getAppColorByKey(this, AppColorConfig.KEY_PRIMARY_TEXT);
        int sText = AppSettings.getAppColorByKey(this, AppColorConfig.KEY_SECONDARY_TEXT);
        int accent = AppSettings.getAppColorByKey(this, AppColorConfig.KEY_ACCENT);
        for (EditText et : new EditText[]{etNum, etName, etFirstTopic}) ThemeHelper.applyEditTextColors(et, pText, sText, accent);
    }

    private void confirmDeleteMainCategory(LearningCategory category) {
        AlertDialog dialog = new AlertDialog.Builder(this)
                .setTitle("Delete Main Category")
                .setMessage("Delete \"" + category.getName() + "\" and all its topics?")
                .setPositiveButton("Delete", (d, w) -> {
                    getActiveTable().getCategories().remove(category);
                    onStructuredTableMutated();
                })
                .setNegativeButton("Cancel", null)
                .create();
        dialog.show();
        ThemeHelper.styleAlertDialog(dialog);
    }

    private void showEditTopRowDialog(int topRowKind) {
        LearningExcelTable table = getActiveTable();
        int pad = Math.round(16 * getResources().getDisplayMetrics().density);
        LinearLayout ll = new LinearLayout(this);
        ll.setOrientation(LinearLayout.VERTICAL);
        ll.setPadding(pad, pad, pad, pad);

        if (topRowKind == LearningExcelAdapter.TOP_ROW_BANNER) {
            EditText et = new EditText(this);
            et.setInputType(InputType.TYPE_CLASS_TEXT | InputType.TYPE_TEXT_FLAG_MULTI_LINE);
            et.setMinLines(2);
            et.setText(table.getTopBannerText());
            ll.addView(et);

            String defaultBanner = table.isGeneralStatsMode()
                    ? LearningExcelTable.DEFAULT_GENERAL_TOP_BANNER
                    : LearningExcelTable.DEFAULT_TOP_BANNER;

            AlertDialog dialog = new AlertDialog.Builder(this)
                    .setTitle("Edit Header Banner")
                    .setView(ll)
                    .setPositiveButton("Save", (d, w) -> {
                        table.setTopBannerText(et.getText().toString());
                        onStructuredTableMutated();
                    })
                    .setNeutralButton("Reset", (d, w) -> {
                        table.setTopBannerText(defaultBanner);
                        onStructuredTableMutated();
                    })
                    .setNegativeButton("Cancel", null)
                    .create();
            dialog.show();
            ThemeHelper.styleAlertDialog(dialog);
            ThemeHelper.applyEditTextColors(et, AppSettings.getAppColorByKey(this, AppColorConfig.KEY_PRIMARY_TEXT),
                    AppSettings.getAppColorByKey(this, AppColorConfig.KEY_SECONDARY_TEXT),
                    AppSettings.getAppColorByKey(this, AppColorConfig.KEY_ACCENT));
        } else if (topRowKind == LearningExcelAdapter.TOP_ROW_DATE) {
            String autoLine = DailyStatsTemplateProvider.formatSqlDateToShort(currentSqlDate);
            String override = table.getTopDateOverride();

            EditText et = new EditText(this);
            et.setInputType(InputType.TYPE_CLASS_TEXT | InputType.TYPE_TEXT_FLAG_MULTI_LINE);
            et.setText(!override.isEmpty() ? override : autoLine);
            ll.addView(et);

            AlertDialog dialog = new AlertDialog.Builder(this)
                    .setTitle("Edit Date Header Text")
                    .setView(ll)
                    .setPositiveButton("Save", (d, w) -> {
                        String val = et.getText().toString().trim();
                        if (val.isEmpty() || val.equals(autoLine)) {
                            table.setTopDateOverride("");
                        } else {
                            table.setTopDateOverride(val);
                        }
                        onStructuredTableMutated();
                    })
                    .setNeutralButton("Auto Date", (d, w) -> {
                        table.setTopDateOverride("");
                        onStructuredTableMutated();
                    })
                    .setNegativeButton("Cancel", null)
                    .create();
            dialog.show();
            ThemeHelper.styleAlertDialog(dialog);
            ThemeHelper.applyEditTextColors(et, AppSettings.getAppColorByKey(this, AppColorConfig.KEY_PRIMARY_TEXT),
                    AppSettings.getAppColorByKey(this, AppColorConfig.KEY_SECONDARY_TEXT),
                    AppSettings.getAppColorByKey(this, AppColorConfig.KEY_ACCENT));
        } else {
            EditText etLabel = new EditText(this);
            etLabel.setHint("Label (e.g. {{u0141}}{{u0105}}czny czas:)");
            etLabel.setText(table.getTopTotalLabel());
            ll.addView(etLabel);

            EditText etTarget = new EditText(this);
            etTarget.setHint("Target (e.g. 3\")");
            etTarget.setText(table.getTopTotalTarget());
            ll.addView(etTarget);

            AlertDialog dialog = new AlertDialog.Builder(this)
                    .setTitle("Edit Total Header & Target")
                    .setView(ll)
                    .setPositiveButton("Save", (d, w) -> {
                        table.setTopTotalLabel(etLabel.getText().toString());
                        table.setTopTotalTarget(etTarget.getText().toString());
                        onStructuredTableMutated();
                    })
                    .setNegativeButton("Cancel", null)
                    .create();
            dialog.show();
            ThemeHelper.styleAlertDialog(dialog);
            int pText = AppSettings.getAppColorByKey(this, AppColorConfig.KEY_PRIMARY_TEXT);
            int sText = AppSettings.getAppColorByKey(this, AppColorConfig.KEY_SECONDARY_TEXT);
            int accent = AppSettings.getAppColorByKey(this, AppColorConfig.KEY_ACCENT);
            ThemeHelper.applyEditTextColors(etLabel, pText, sText, accent);
            ThemeHelper.applyEditTextColors(etTarget, pText, sText, accent);
        }
    }

    private void showEditSubcategoryTextDialog(LearningSubcategory subcategory) {
        int pad = Math.round(16 * getResources().getDisplayMetrics().density);
        LinearLayout ll = new LinearLayout(this);
        ll.setOrientation(LinearLayout.VERTICAL);
        ll.setPadding(pad, pad, pad, pad);

        TextView lblNum = new TextView(this);
        lblNum.setText("Topic # (e.g. 1, 2, x):");
        ll.addView(lblNum);

        EditText etNum = new EditText(this);
        etNum.setText(subcategory.getNumber());
        ll.addView(etNum);

        TextView lblName = new TextView(this);
        lblName.setText("Topic Name:");
        lblName.setPadding(0, pad / 2, 0, 0);
        ll.addView(lblName);

        EditText etName = new EditText(this);
        etName.setInputType(InputType.TYPE_CLASS_TEXT | InputType.TYPE_TEXT_FLAG_MULTI_LINE | InputType.TYPE_TEXT_FLAG_CAP_SENTENCES);
        etName.setText(subcategory.getName());
        ll.addView(etName);

        TextView lblOg = new TextView(this);
        lblOg.setText("Summary Label (e.g. Og{{u00F3}}lnie:):");
        lblOg.setPadding(0, pad / 2, 0, 0);
        ll.addView(lblOg);

        EditText etOg = new EditText(this);
        etOg.setText(subcategory.getOgolneLabel());
        ll.addView(etOg);

        AlertDialog dialog = new AlertDialog.Builder(this)
                .setTitle("Edit Topic")
                .setView(ll)
                .setPositiveButton("Save", (d, w) -> {
                    subcategory.setNumber(etNum.getText().toString().trim());
                    subcategory.setName(etName.getText().toString().trim());
                    subcategory.setOgolneLabel(etOg.getText().toString().trim());
                    onStructuredTableMutated();
                })
                .setNegativeButton("Cancel", null)
                .create();
        dialog.show();
        ThemeHelper.styleAlertDialog(dialog);

        int pText = AppSettings.getAppColorByKey(this, AppColorConfig.KEY_PRIMARY_TEXT);
        int sText = AppSettings.getAppColorByKey(this, AppColorConfig.KEY_SECONDARY_TEXT);
        int accent = AppSettings.getAppColorByKey(this, AppColorConfig.KEY_ACCENT);
        for (TextView tv : new TextView[]{lblNum, lblName, lblOg}) tv.setTextColor(sText);
        for (EditText et : new EditText[]{etNum, etName, etOg}) ThemeHelper.applyEditTextColors(et, pText, sText, accent);
    }

    private void showAddSubcategoryDialog(@Nullable LearningCategory presetCategory) {
        LearningExcelTable table = getActiveTable();
        if (table.getCategories().isEmpty()) return;

        int pad = Math.round(16 * getResources().getDisplayMetrics().density);
        LinearLayout ll = new LinearLayout(this);
        ll.setOrientation(LinearLayout.VERTICAL);
        ll.setPadding(pad, pad, pad, pad);

        List<LearningCategory> cats = table.getCategories();
        List<String> catNames = new ArrayList<>();
        int presetIdx = 0;
        for (int i = 0; i < cats.size(); i++) {
            catNames.add(cats.get(i).getName());
            if (presetCategory != null && cats.get(i) == presetCategory) presetIdx = i;
        }

        Spinner spCat = new Spinner(this);
        ArrayAdapter<String> catAdapter = new ArrayAdapter<>(this, android.R.layout.simple_spinner_item, catNames);
        catAdapter.setDropDownViewResource(android.R.layout.simple_spinner_dropdown_item);
        spCat.setAdapter(catAdapter);
        spCat.setSelection(presetIdx);
        ll.addView(spCat);

        EditText etNum = new EditText(this);
        etNum.setHint("Topic # (e.g. 7)");
        ll.addView(etNum);

        EditText etName = new EditText(this);
        etName.setHint("Topic name (e.g. Kotlin)");
        etName.setInputType(InputType.TYPE_CLASS_TEXT | InputType.TYPE_TEXT_FLAG_CAP_SENTENCES);
        ll.addView(etName);

        EditText etFirstAct = new EditText(this);
        etFirstAct.setHint("First activity name (optional, e.g. P+R)");
        etFirstAct.setText(activeSection == DailyStatSection.LEARNING ? "P+R" : "");
        ll.addView(etFirstAct);

        EditText etTarget = new EditText(this);
        etTarget.setHint("Target (e.g. 20', 4 str., or empty)");
        etTarget.setText("20'");
        ll.addView(etTarget);

        spCat.setOnItemSelectedListener(new AdapterView.OnItemSelectedListener() {
            @Override
            public void onItemSelected(AdapterView<?> parent, View view, int position, long id) {
                if (etNum.getText().toString().trim().isEmpty()) {
                    etNum.setText(String.valueOf(cats.get(position).getSubcategories().size() + 1));
                }
            }
            @Override public void onNothingSelected(AdapterView<?> parent) {}
        });

        AlertDialog dialog = new AlertDialog.Builder(this)
                .setTitle("Add Topic (Subcategory)")
                .setView(ll)
                .setPositiveButton("Add", (d, w) -> {
                    int cIdx = spCat.getSelectedItemPosition();
                    if (cIdx < 0 || cIdx >= cats.size()) return;
                    LearningCategory targetCat = cats.get(cIdx);
                    String num = etNum.getText().toString().trim();
                    if (num.isEmpty()) num = String.valueOf(targetCat.getSubcategories().size() + 1);
                    String name = etName.getText().toString().trim();
                    if (name.isEmpty()) {
                        Toast.makeText(this, "Enter topic name", Toast.LENGTH_SHORT).show();
                        return;
                    }
                    String actName = etFirstAct.getText().toString().trim();
                    String target = etTarget.getText().toString().trim();
                    LearningMetric.MetricType mType = detectMetricTypeFromTarget(target);
                    LearningActivityRow row = new LearningActivityRow(
                            actName, null, Collections.singletonList(new LearningMetric(mType, target)));
                    targetCat.getSubcategories().add(new LearningSubcategory(num, name, Collections.singletonList(row)));
                    targetCat.setCollapsed(false);
                    onStructuredTableMutated();
                })
                .setNegativeButton("Cancel", null)
                .create();
        dialog.show();
        ThemeHelper.styleAlertDialog(dialog);

        int pText = AppSettings.getAppColorByKey(this, AppColorConfig.KEY_PRIMARY_TEXT);
        int sText = AppSettings.getAppColorByKey(this, AppColorConfig.KEY_SECONDARY_TEXT);
        int accent = AppSettings.getAppColorByKey(this, AppColorConfig.KEY_ACCENT);
        for (EditText et : new EditText[]{etNum, etName, etFirstAct, etTarget}) ThemeHelper.applyEditTextColors(et, pText, sText, accent);
    }

    private void showEditActivityDialog(
            LearningCategory category,
            LearningSubcategory subcategory,
            LearningActivityRow activity) {

        int pad = Math.round(16 * getResources().getDisplayMetrics().density);
        LinearLayout ll = new LinearLayout(this);
        ll.setOrientation(LinearLayout.VERTICAL);
        ll.setPadding(pad, pad, pad, pad);

        TextView lblName = new TextView(this);
        lblName.setText("Activity Name:");
        ll.addView(lblName);

        EditText etName = new EditText(this);
        etName.setInputType(InputType.TYPE_CLASS_TEXT | InputType.TYPE_TEXT_FLAG_MULTI_LINE | InputType.TYPE_TEXT_FLAG_CAP_SENTENCES);
        etName.setText(activity.getName());
        etName.setSelection(etName.getText().length());
        ll.addView(etName);

        List<LearningActivityRow> acts = subcategory.getActivities();
        int idx = acts.indexOf(activity);

        String[] quickActions = new String[]{
                "Add extra metric slot (e.g. /20' or /4 str.)",
                "Move activity up",
                "Move activity down",
                "Delete activity"
        };

        AlertDialog dialog = new AlertDialog.Builder(this)
                .setTitle(subcategory.getNumber() + ". " + subcategory.getName() + " > Activity")
                .setView(ll)
                .setPositiveButton("Save Name", (d, w) -> {
                    activity.setName(etName.getText().toString().trim());
                    onStructuredTableMutated();
                })
                .setNeutralButton("More...", (d, w) -> {
                    activity.setName(etName.getText().toString().trim());
                    AlertDialog moreDialog = new AlertDialog.Builder(this)
                            .setTitle(activity.getName().isEmpty() ? "Activity options" : activity.getName())
                            .setItems(quickActions, (d2, which) -> {
                                if (which == 0) {
                                    showAddMetricSlotToActivityDialog(activity);
                                } else if (which == 1) {
                                    if (idx > 0) {
                                        Collections.swap(acts, idx, idx - 1);
                                        onStructuredTableMutated();
                                    }
                                } else if (which == 2) {
                                    if (idx >= 0 && idx < acts.size() - 1) {
                                        Collections.swap(acts, idx, idx + 1);
                                        onStructuredTableMutated();
                                    }
                                } else if (which == 3) {
                                    acts.remove(activity);
                                    onStructuredTableMutated();
                                }
                            })
                            .setNegativeButton("Close", null)
                            .create();
                    moreDialog.show();
                    ThemeHelper.styleAlertDialog(moreDialog);
                })
                .setNegativeButton("Cancel", null)
                .create();
        dialog.show();
        ThemeHelper.styleAlertDialog(dialog);

        int pText = AppSettings.getAppColorByKey(this, AppColorConfig.KEY_PRIMARY_TEXT);
        int sText = AppSettings.getAppColorByKey(this, AppColorConfig.KEY_SECONDARY_TEXT);
        int accent = AppSettings.getAppColorByKey(this, AppColorConfig.KEY_ACCENT);
        lblName.setTextColor(sText);
        ThemeHelper.applyEditTextColors(etName, pText, sText, accent);
    }

    private void showAddMetricSlotToActivityDialog(LearningActivityRow activity) {
        int pad = Math.round(16 * getResources().getDisplayMetrics().density);
        EditText et = new EditText(this);
        et.setHint("Target (e.g. 20', 4 str., 2, or empty)");
        et.setText("20'");
        et.setPadding(pad, pad, pad, pad);

        AlertDialog dialog = new AlertDialog.Builder(this)
                .setTitle("Add Metric Slot" + (activity.getName().isEmpty() ? "" : " to " + activity.getName()))
                .setView(et)
                .setPositiveButton("Add", (d, w) -> {
                    String target = et.getText().toString().trim();
                    activity.getMetrics().add(new LearningMetric(detectMetricTypeFromTarget(target), target));
                    onStructuredTableMutated();
                })
                .setNegativeButton("Cancel", null)
                .create();
        dialog.show();
        ThemeHelper.styleAlertDialog(dialog);
        ThemeHelper.applyEditTextColors(et, AppSettings.getAppColorByKey(this, AppColorConfig.KEY_PRIMARY_TEXT),
                AppSettings.getAppColorByKey(this, AppColorConfig.KEY_SECONDARY_TEXT),
                AppSettings.getAppColorByKey(this, AppColorConfig.KEY_ACCENT));
    }

    private void showEditOgolneLabelDialog(LearningSubcategory subcategory) {
        int pad = Math.round(16 * getResources().getDisplayMetrics().density);
        EditText et = new EditText(this);
        et.setText(subcategory.getOgolneLabel());
        et.setPadding(pad, pad, pad, pad);

        AlertDialog dialog = new AlertDialog.Builder(this)
                .setTitle("Edit Summary Label")
                .setView(et)
                .setPositiveButton("Save", (d, w) -> {
                    subcategory.setOgolneLabel(et.getText().toString());
                    onStructuredTableMutated();
                })
                .setNegativeButton("Cancel", null)
                .create();
        dialog.show();
        ThemeHelper.styleAlertDialog(dialog);
        ThemeHelper.applyEditTextColors(et, AppSettings.getAppColorByKey(this, AppColorConfig.KEY_PRIMARY_TEXT),
                AppSettings.getAppColorByKey(this, AppColorConfig.KEY_SECONDARY_TEXT),
                AppSettings.getAppColorByKey(this, AppColorConfig.KEY_ACCENT));
    }

    private void showEditSumaLabelDialog() {
        LearningExcelTable table = getActiveTable();
        int pad = Math.round(16 * getResources().getDisplayMetrics().density);
        LinearLayout ll = new LinearLayout(this);
        ll.setOrientation(LinearLayout.VERTICAL);
        ll.setPadding(pad, pad, pad, pad);

        EditText etLabel = new EditText(this);
        etLabel.setHint("Suma label");
        etLabel.setText(table.getSumaLabel());
        ll.addView(etLabel);

        EditText etTarget = new EditText(this);
        etTarget.setHint("Daily time target (e.g. 3\")");
        etTarget.setText(table.getTopTotalTarget());
        ll.addView(etTarget);

        AlertDialog dialog = new AlertDialog.Builder(this)
                .setTitle("Edit Suma Label & Target")
                .setView(ll)
                .setPositiveButton("Save", (d, w) -> {
                    table.setSumaLabel(etLabel.getText().toString());
                    table.setTopTotalTarget(etTarget.getText().toString());
                    onStructuredTableMutated();
                })
                .setNegativeButton("Cancel", null)
                .create();
        dialog.show();
        ThemeHelper.styleAlertDialog(dialog);
        int pText = AppSettings.getAppColorByKey(this, AppColorConfig.KEY_PRIMARY_TEXT);
        int sText = AppSettings.getAppColorByKey(this, AppColorConfig.KEY_SECONDARY_TEXT);
        int accent = AppSettings.getAppColorByKey(this, AppColorConfig.KEY_ACCENT);
        ThemeHelper.applyEditTextColors(etLabel, pText, sText, accent);
        ThemeHelper.applyEditTextColors(etTarget, pText, sText, accent);
    }

    private LearningMetric.MetricType detectMetricTypeFromTarget(String target) {
        if (target != null) {
            if (target.toLowerCase(Locale.ROOT).contains("str")) {
                return LearningMetric.MetricType.PAGES;
            }
            if (!target.trim().isEmpty() && !target.contains("'") && !target.contains("\"")) {
                return LearningMetric.MetricType.COUNT;
            }
        }
        return LearningMetric.MetricType.TIME;
    }

    // =========================================================================
    // CHAINED TIME / PROGRESS DIALOG (18'/20' -> 18' + 7' = 25'/20')
    // =========================================================================

    private void showAddMetricDialog(String pathTitle, LearningMetric originalMetric) {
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

        tvPath.setText(pathTitle);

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

                    onStructuredTableMutated();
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

    private void showSubcategoryActionsDialog(LearningCategory category, LearningSubcategory subcategory) {
        List<LearningSubcategory> subs = category.getSubcategories();
        int idx = subs.indexOf(subcategory);

        String[] options = new String[]{
                "Edit topic text (# & name)",
                "Add activity row to " + (subcategory.getName().isEmpty() ? subcategory.getNumber() : subcategory.getName()),
                subcategory.isChecked() ? "Unmark Done" : "Mark Topic Done {{u2713}}",
                "Move topic up",
                "Move topic down",
                "Clear logged values in this topic",
                "Delete this topic"
        };

        AlertDialog dialog = new AlertDialog.Builder(this)
                .setTitle(category.getName() + " > " + subcategory.getNumber() + ". " + subcategory.getName())
                .setItems(options, (d, which) -> {
                    if (which == 0) {
                        showEditSubcategoryTextDialog(subcategory);
                    } else if (which == 1) {
                        showAddActivityDialog(category, subcategory);
                    } else if (which == 2) {
                        subcategory.setChecked(!subcategory.isChecked());
                        onStructuredTableMutated();
                    } else if (which == 3) {
                        if (idx > 0) {
                            Collections.swap(subs, idx, idx - 1);
                            onStructuredTableMutated();
                        }
                    } else if (which == 4) {
                        if (idx >= 0 && idx < subs.size() - 1) {
                            Collections.swap(subs, idx, idx + 1);
                            onStructuredTableMutated();
                        }
                    } else if (which == 5) {
                        for (LearningActivityRow act : subcategory.getActivities()) {
                            for (LearningMetric m : act.getMetrics()) {
                                m.clearLogged();
                            }
                        }
                        subcategory.setChecked(false);
                        onStructuredTableMutated();
                    } else if (which == 6) {
                        subs.remove(subcategory);
                        onStructuredTableMutated();
                    }
                })
                .setNegativeButton("Close", null)
                .create();
        dialog.show();
        ThemeHelper.styleAlertDialog(dialog);
    }

    private void showAddActivityDialog(@Nullable LearningCategory presetCategory, @Nullable LearningSubcategory presetSub) {
        LearningExcelTable table = getActiveTable();
        if (table.getCategories().isEmpty()) return;

        View view = getLayoutInflater().inflate(R.layout.dialog_add_learning_item, null);
        Spinner spCat = view.findViewById(R.id.spAddLearningCategory);
        Spinner spSub = view.findViewById(R.id.spAddLearningSubcategory);
        EditText etActName = view.findViewById(R.id.etAddLearningActivityName);
        EditText etTarget = view.findViewById(R.id.etAddLearningTarget);

        List<LearningCategory> cats = table.getCategories();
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
                        LearningMetric.MetricType mType = detectMetricTypeFromTarget(target);
                        LearningActivityRow newRow = new LearningActivityRow(
                                actName, null, Collections.singletonList(new LearningMetric(mType, target)));
                        currentSubs.get(subPos).getActivities().add(newRow);
                        onStructuredTableMutated();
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

    private void showSumaBreakdownDialog() {
        LearningExcelTable table = getActiveTable();
        StringBuilder sb = new StringBuilder();
        int totalMins = table.isGeneralStatsMode() ? table.getNaukaSubcategoriesMinutes() : table.getTotalMinutes();
        int totalPages = table.getTotalPages();
        String tgt = table.getTopTotalTarget();

        sb.append("Total Time: ")
          .append(totalMins > 0 ? StatsDurationParser.formatMinutes(totalMins) : "0'");
        if (!tgt.isEmpty()) sb.append(" / ").append(tgt);
        sb.append("\n");
        if (totalPages > 0) {
            sb.append("Total Pages: ").append(totalPages).append(" str.\n");
        }
        sb.append("\nBy Category:\n");

        boolean any = false;
        for (LearningCategory cat : table.getCategories()) {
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
                .setTitle(table.getSumaLabel() + " - " + currentSqlDate)
                .setMessage(sb.toString())
                .setPositiveButton("OK", null)
                .setNeutralButton("Edit Label", (d, w) -> showEditSumaLabelDialog())
                .create();
        dialog.show();
        ThemeHelper.styleAlertDialog(dialog);
    }

    private void showEditCommentDialog() {
        LearningExcelTable table = getActiveTable();
        int pad = Math.round(16 * getResources().getDisplayMetrics().density);
        LinearLayout ll = new LinearLayout(this);
        ll.setOrientation(LinearLayout.VERTICAL);
        ll.setPadding(pad, pad, pad, pad);

        EditText etLabel = new EditText(this);
        etLabel.setHint("Label (e.g. Komentarz)");
        etLabel.setText(table.getKomentarzLabel());
        ll.addView(etLabel);

        EditText et = new EditText(this);
        et.setMinLines(3);
        et.setHint("Write comment...");
        et.setText(table.getComment());
        ll.addView(et);

        AlertDialog dialog = new AlertDialog.Builder(this)
                .setTitle(table.getKomentarzLabel() + " (" + currentSqlDate + ")")
                .setView(ll)
                .setPositiveButton("Save", (d, w) -> {
                    table.setKomentarzLabel(etLabel.getText().toString().trim());
                    table.setComment(et.getText().toString().trim());
                    onStructuredTableMutated();
                })
                .setNegativeButton("Cancel", null)
                .create();
        dialog.show();
        ThemeHelper.styleAlertDialog(dialog);
        int pText = AppSettings.getAppColorByKey(this, AppColorConfig.KEY_PRIMARY_TEXT);
        int sText = AppSettings.getAppColorByKey(this, AppColorConfig.KEY_SECONDARY_TEXT);
        int accent = AppSettings.getAppColorByKey(this, AppColorConfig.KEY_ACCENT);
        ThemeHelper.applyEditTextColors(etLabel, pText, sText, accent);
        ThemeHelper.applyEditTextColors(et, pText, sText, accent);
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
    // CHECKLIST ITEM DIALOGS (READING BOOKS, HOBBY, GAMING)
    //=========================================================================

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
        if (!isStructuredSection()) {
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
                    if (activeSection == DailyStatSection.GENERAL_STATS) {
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
                "Excel Table Colors",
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
        if (isStructuredSection()) {
            LearningExcelTable table = getActiveTable();
            if (table.isGeneralStatsMode()) {
                table.getCzasNaukiMetric().clearLogged();
                table.getCzasHobbyMetric().clearLogged();
                table.getCzytanieStronMetric().clearLogged();
                table.getCzasGraniaMetric().clearLogged();
            }
            for (LearningCategory cat : table.getCategories()) {
                for (LearningSubcategory sub : cat.getSubcategories()) {
                    sub.setChecked(false);
                    for (LearningActivityRow act : sub.getActivities()) {
                        for (LearningMetric m : act.getMetrics()) {
                            m.clearLogged();
                        }
                    }
                }
            }
            table.setComment("");
            onStructuredTableMutated();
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
        if (activeSection == DailyStatSection.GENERAL_STATS) {
            if (!GeneralStatsStorage.hasSavedDay(this, prevDate)) {
                Toast.makeText(this, "No saved General stats on " + prevDate, Toast.LENGTH_SHORT).show();
                return;
            }
            currentGeneralTable = GeneralStatsStorage.loadTable(this, prevDate).copyWithData();
            currentGeneralTable.setTopDateOverride("");
            onStructuredTableMutated();
            generalAdapter.setTable(currentGeneralTable, currentSqlDate);
            Toast.makeText(this, "Copied General stats from " + prevDate, Toast.LENGTH_SHORT).show();
            return;
        }
        if (activeSection == DailyStatSection.LEARNING) {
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

        if (!DailyStatsStorage.hasSavedDay(this, prevDate, activeSection)) {
            Toast.makeText(this, "No saved data on " + prevDate + " for " + activeSection.getDisplayName(), Toast.LENGTH_SHORT).show();
            return;
        }
        List<DailyStatItem> prevItems = DailyStatsStorage.loadItems(this, prevDate, activeSection);
        String shortDate = DailyStatsTemplateProvider.formatSqlDateToShort(currentSqlDate);
        List<DailyStatItem> cloned = new ArrayList<>();
        for (DailyStatItem item : prevItems) {
            String txt = item.getText().replaceFirst(
                    "^(?:----------\\s+)?\\d{2}\\.\\d{2}\\.\\d{2}\\s*$",
                    shortDate
            );
            cloned.add(new DailyStatItem(txt, item.isChecked()));
        }
        currentItems = cloned;
        onListMutated();
        adapter.setItems(currentItems);
        Toast.makeText(this, "Copied from " + prevDate, Toast.LENGTH_SHORT).show();
    }

    private void copySectionToClipboard() {
        String exported;
        if (activeSection == DailyStatSection.GENERAL_STATS) {
            exported = GeneralStatsStorage.exportReadableText(currentSqlDate, currentGeneralTable);
        } else if (activeSection == DailyStatSection.LEARNING) {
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
                    List<DailyStatItem> parsed = DailyStatsStorage.cleanLegacyDashes(ColorNoteParser.parse(raw));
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
                        recyclerView.setVisibility(View.GONE);
                        structuredRecyclerView.setVisibility(View.VISIBLE);
                        currentGeneralTable = GeneralStatsStorage.loadTable(this, currentSqlDate);
                        structuredRecyclerView.setAdapter(generalAdapter);
                    }
                    applySyncedValuesToStructuredGeneralStats(learningTable, learnMins, hobbyMins, pages, gamingMins);
                    GeneralStatsStorage.saveTable(this, currentSqlDate, currentGeneralTable);
                    generalAdapter.setTable(currentGeneralTable, currentSqlDate);
                    updateHeaderAndSectionButtons();
                    Toast.makeText(this, "General stats updated!", Toast.LENGTH_SHORT).show();
                })
                .setNegativeButton("Cancel", null)
                .create();
        dialog.show();
        ThemeHelper.styleAlertDialog(dialog);
    }

    private void applySyncedValuesToStructuredGeneralStats(
            LearningExcelTable learningTable,
            int learnMins, int hobbyMins, int pages, int gamingMins) {

        currentGeneralTable.getCzasNaukiMetric().clearLogged();
        if (learnMins > 0) currentGeneralTable.getCzasNaukiMetric().addEntry(learnMins);

        currentGeneralTable.getCzasHobbyMetric().clearLogged();
        if (hobbyMins > 0) currentGeneralTable.getCzasHobbyMetric().addEntry(hobbyMins);

        currentGeneralTable.getCzytanieStronMetric().clearLogged();
        if (pages > 0) currentGeneralTable.getCzytanieStronMetric().addEntry(pages);

        currentGeneralTable.getCzasGraniaMetric().clearLogged();
        if (gamingMins > 0) currentGeneralTable.getCzasGraniaMetric().addEntry(gamingMins);

        // Update Ogólne (Category 0)
        for (LearningCategory cat : currentGeneralTable.getCategories()) {
            if (cat.getNumber() == 0) {
                for (LearningSubcategory sub : cat.getSubcategories()) {
                    if ("1".equals(sub.getNumber()) && !sub.getActivities().isEmpty()) {
                        for (LearningMetric m : sub.getActivities().get(0).getMetrics()) {
                            if (m.getType() == LearningMetric.MetricType.PAGES) {
                                m.clearLogged();
                                if (pages > 0) m.addEntry(pages);
                                if (pages >= 20) sub.setChecked(true);
                                break;
                            }
                        }
                    } else if ("2".equals(sub.getNumber()) && !sub.getActivities().isEmpty()) {
                        for (LearningMetric m : sub.getActivities().get(0).getMetrics()) {
                            if (m.getType() == LearningMetric.MetricType.TIME) {
                                m.clearLogged();
                                if (hobbyMins > 0) m.addEntry(hobbyMins);
                                if (hobbyMins >= 20) sub.setChecked(true);
                                break;
                            }
                        }
                    }
                }
                continue;
            }

            // Update Nauka subcategories (Categories 1..16)
            LearningCategory matchLearnCat = null;
            for (LearningCategory lc : learningTable.getCategories()) {
                if (lc.getNumber() == cat.getNumber()) {
                    matchLearnCat = lc;
                    break;
                }
            }
            if (matchLearnCat == null) continue;

            for (LearningSubcategory genSub : cat.getSubcategories()) {
                LearningSubcategory matchLearnSub = null;
                for (LearningSubcategory ls : matchLearnCat.getSubcategories()) {
                    if (genSub.getNumber().equalsIgnoreCase(ls.getNumber())) {
                        matchLearnSub = ls;
                        break;
                    }
                }
                if (matchLearnSub == null) continue;

                int subMins = matchLearnSub.getTotalMinutes();
                int subPages = matchLearnSub.getTotalPages();

                boolean updatedTime = false;
                boolean updatedPages = false;
                for (LearningActivityRow act : genSub.getActivities()) {
                    for (LearningMetric gm : act.getMetrics()) {
                        if (gm.getType() == LearningMetric.MetricType.TIME && !updatedTime) {
                            gm.clearLogged();
                            if (subMins > 0) gm.addEntry(subMins);
                            updatedTime = true;
                        } else if (gm.getType() == LearningMetric.MetricType.PAGES && !updatedPages) {
                            gm.clearLogged();
                            if (subPages > 0) gm.addEntry(subPages);
                            updatedPages = true;
                        }
                    }
                }
                if (matchLearnSub.isChecked() || subMins >= 20) {
                    genSub.setChecked(true);
                }
            }
        }
    }
}
'@

# ==============================================================================
# 9. Update Unit Tests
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
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.general.GeneralStatsTemplateProvider;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.learning.LearningCategory;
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
    public void learningExcelTemplateAndEditableFieldsRoundtrip() {
        LearningExcelTable table = LearningExcelTemplateProvider.buildDefaultExcelTable();
        assertEquals(16, table.getCategories().size());
        assertEquals("1 - Java ecosystem", table.getCategories().get(0).getDarkDisplayText());

        table.setTopBannerText("Custom Banner");
        table.setTopTotalLabel("Total Time:");
        table.setTopTotalTarget("4\"");
        table.setSumaLabel("Sum");
        table.setKomentarzLabel("Notes");

        LearningCategory cat0 = table.getCategories().get(0);
        cat0.setName("1 - Java Custom");
        cat0.setDarkDisplayOverride("1 - Java Override");
        cat0.getSubcategories().get(0).setName("Core Java");
        cat0.getSubcategories().get(0).setOgolneLabel("Summary:");
        cat0.getSubcategories().get(0).getActivities().get(0).setName("Book");

        LearningExcelTable blankCopy = table.copyBlank();
        assertEquals("Custom Banner", blankCopy.getTopBannerText());
        assertEquals("Total Time:", blankCopy.getTopTotalLabel());
        assertEquals("4\"", blankCopy.getTopTotalTarget());
        assertEquals("Sum", blankCopy.getSumaLabel());
        assertEquals("Notes", blankCopy.getKomentarzLabel());
        assertEquals("1 - Java Override", blankCopy.getCategories().get(0).getDarkDisplayText());
        assertEquals("Core Java", blankCopy.getCategories().get(0).getSubcategories().get(0).getName());
        assertEquals("Summary:", blankCopy.getCategories().get(0).getSubcategories().get(0).getOgolneLabel());
        assertEquals("Book", blankCopy.getCategories().get(0).getSubcategories().get(0).getActivities().get(0).getName());
    }

    @Test
    public void generalStatsTemplateSupportsLearningFeaturesAndDiffMath() {
        LearningExcelTable gen = GeneralStatsTemplateProvider.buildDefaultGeneralStatsTable();
        assertTrue(gen.isGeneralStatsMode());
        assertEquals(2, gen.getOgolneTotalCount());
        assertEquals(39, gen.getNaukaTotalCount());

        // Add 18' then 7' to 1. Java inside General stats Nauka
        LearningMetric javaTime = gen.getCategories().get(1).getSubcategories().get(0).getActivities().get(0).getMetrics().get(1);
        javaTime.addEntry(18);
        javaTime.addEntry(7);
        assertEquals("18' + 7' = 25'/20'", javaTime.getDisplayText());
        assertEquals(25, gen.getEffectiveNaukaMinutes());

        // Gaming 12' -> Nauka - Granie difference = +13'
        gen.getCzasGraniaMetric().addEntry(12);
        assertEquals(13, gen.getNaukaMinusGranieMinutes());
        assertEquals("+13'", StatsDurationParser.formatSignedMinutes(gen.getNaukaMinusGranieMinutes()));

        // JSON roundtrip preserves General stats metrics & mode
        LearningExcelTable restored = LearningExcelTable.fromJsonObject(gen.toJsonObject());
        assertTrue(restored.isGeneralStatsMode());
        assertEquals(25, restored.getEffectiveNaukaMinutes());
        assertEquals(12, restored.getEffectiveGamingMinutes());
        assertEquals(13, restored.getNaukaMinusGranieMinutes());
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
Write-Host " General stats upgraded with all Learning features cleanly!      " -ForegroundColor Cyan
Write-Host "=================================================================" -ForegroundColor Cyan
Write-Host "Next step:" -ForegroundColor Yellow
Write-Host "  cd ..\.." -ForegroundColor White
Write-Host "  .\gradlew.bat testDebugUnitTest assembleDebug" -ForegroundColor White





















    