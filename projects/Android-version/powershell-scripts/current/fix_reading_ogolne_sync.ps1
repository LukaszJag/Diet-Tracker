# ==============================================================================
# fix_reading_ogolne_sync.ps1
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

function Replace-JavaMethod {
    param(
        [Parameter(Mandatory = $true)][string]$SourceText,
        [Parameter(Mandatory = $true)][string]$SignaturePattern,
        [Parameter(Mandatory = $true)][string]$NewMethodCode,
        [Parameter(Mandatory = $true)][string]$Label
    )
    $m = [System.Text.RegularExpressions.Regex]::Match($SourceText, $SignaturePattern)
    if (-not $m.Success) {
        throw "Could not find method signature for [$Label]"
    }
    $startIdx = $m.Index
    $openBraceIdx = $SourceText.IndexOf('{', $startIdx)
    if ($openBraceIdx -lt 0) {
        throw "Could not find opening brace for [$Label]"
    }

    $depth = 0
    $inString = $false
    $inChar = $false
    $inLineComment = $false
    $inBlockComment = $false
    $escaped = $false
    $endIdx = -1

    for ($i = $openBraceIdx; $i -lt $SourceText.Length; $i++) {
        $ch = $SourceText[$i]
        $nextCh = if ($i + 1 -lt $SourceText.Length) { $SourceText[$i + 1] } else { [char]0 }

        if ($inLineComment) {
            if ($ch -eq "`n") { $inLineComment = $false }
            continue
        }
        if ($inBlockComment) {
            if ($ch -eq '*' -and $nextCh -eq '/') {
                $inBlockComment = $false
                $i++
            }
            continue
        }
        if ($escaped) {
            $escaped = $false
            continue
        }
        if ($inString -or $inChar) {
            if ($ch -eq '\') { $escaped = $true; continue }
            if ($inString -and $ch -eq '"') { $inString = $false }
            elseif ($inChar -and $ch -eq "'") { $inChar = $false }
            continue
        }

        if ($ch -eq '/' -and $nextCh -eq '/') { $inLineComment = $true; $i++; continue }
        if ($ch -eq '/' -and $nextCh -eq '*') { $inBlockComment = $true; $i++; continue }
        if ($ch -eq '"') { $inString = $true; continue }
        if ($ch -eq "'") { $inChar = $true; continue }

        if ($ch -eq '{') { $depth++ }
        elseif ($ch -eq '}') {
            $depth--
            if ($depth -eq 0) {
                $endIdx = $i
                break
            }
        }
    }

    if ($endIdx -lt 0) {
        throw "Could not find closing brace for [$Label]"
    }

    $newMethodNorm = (Decode-UnicodePlaceholders -Text $NewMethodCode).Replace("`r`n", "`n")
    return $SourceText.Substring(0, $startIdx) + $newMethodNorm + $SourceText.Substring($endIdx + 1)
}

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

$GeneralPkgDir  = Join-MultiPath $AppRoot @("src", "main", "java", "com", "lukaszjag", "diet_tracker_android", "tools", "daily_stats_tools", "general")
$GuiPkgDir      = Join-MultiPath $AppRoot @("src", "main", "java", "com", "lukaszjag", "diet_tracker_android", "gui", "daily_stats")
$TestDir        = Join-MultiPath $AppRoot @("src", "test", "java", "com", "lukaszjag", "diet_tracker_android")

$SyncHelperPath = Join-Path $GeneralPkgDir "GeneralStatsSyncHelper.java"
$ActPath        = Join-Path $GuiPkgDir "DailyStatsActivity.java"
$TestPath       = Join-Path $TestDir "DailyStatsToolsTest.java"

Write-Host "Using App Root: $AppRoot" -ForegroundColor Cyan

$Timestamp = Get-Date -Format "yyyyMMdd_HHmmss"
$BackupDir = Join-MultiPath $ScriptDir @("backups", "fix_reading_ogolne_$Timestamp")
New-Item -ItemType Directory -Path $BackupDir -Force | Out-Null
foreach ($f in @($SyncHelperPath, $ActPath, $TestPath)) {
    Backup-IfExists -SourceFile $f -AppRoot $AppRoot -BackupRoot $BackupDir
}
Write-Host "[BACKUP] Created backup at $BackupDir" -ForegroundColor Yellow

# ==============================================================================
# 1. GeneralStatsSyncHelper.java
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
import java.util.Collections;
import java.util.List;
import java.util.Locale;

public class GeneralStatsSyncHelper {

    public static void syncLearningIntoGeneralStats(
            LearningExcelTable learningTable,
            LearningExcelTable generalTable) {

        if (learningTable == null || generalTable == null) return;

        List<Integer> learningChunks = learningTable.getDisplayTimeChunks();
        LearningMetric czasNauki = generalTable.getCzasNaukiMetric();
        czasNauki.clearLogged();
        for (int v : learningChunks) {
            if (v > 0) czasNauki.addEntry(v);
        }

        for (LearningCategory genCat : generalTable.getCategories()) {
            if (genCat.getNumber() <= 0) continue;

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

    public static void syncReadingIntoGeneralStats(
            LearningExcelTable readingTable,
            LearningExcelTable generalTable) {

        if (readingTable == null || generalTable == null) return;

        List<Integer> pageChunks = readingTable.getDisplayPageChunks();
        int totalPages = readingTable.getTotalPages();

        LearningMetric czytanieStron = generalTable.getCzytanieStronMetric();
        czytanieStron.clearLogged();
        for (int v : pageChunks) {
            if (v > 0) czytanieStron.addEntry(v);
        }

        updateOgolneReadingItem(generalTable, totalPages);
    }

    public static void syncSummaryPagesToOgolne(LearningExcelTable generalTable) {
        if (generalTable == null) return;
        int totalPages = generalTable.getCzytanieStronMetric().getLoggedPages();
        updateOgolneReadingItem(generalTable, totalPages);
    }

    public static void syncSummaryHobbyToOgolne(LearningExcelTable generalTable) {
        if (generalTable == null) return;
        int hobbyMins = generalTable.getCzasHobbyMetric().getLoggedMinutes();
        LearningSubcategory hobbySub = findOgolneSubcategory(generalTable, "2", "hobby");
        if (hobbySub == null) return;

        LearningMetric targetMetric = findOrCreateMetric(hobbySub, LearningMetric.MetricType.TIME, "20'");
        targetMetric.clearLogged();
        if (hobbyMins > 0) {
            targetMetric.addEntry(hobbyMins);
        }
        int goal = targetMetric.parseGoalValue();
        if (goal <= 0) goal = 20;
        hobbySub.setChecked(hobbyMins >= goal);
    }

    private static void updateOgolneReadingItem(LearningExcelTable generalTable, int totalPages) {
        LearningSubcategory readingSub = findOgolneSubcategory(generalTable, "1", "czytanie");
        if (readingSub == null) return;

        LearningMetric targetMetric = findOrCreateMetric(readingSub, LearningMetric.MetricType.PAGES, "20str");
        targetMetric.setType(LearningMetric.MetricType.PAGES);
        if (targetMetric.getTarget().isEmpty()) {
            targetMetric.setTarget("20str");
        }
        targetMetric.clearLogged();
        if (totalPages > 0) {
            targetMetric.addEntry(totalPages);
        }

        int goal = targetMetric.parseGoalValue();
        if (goal <= 0) goal = 20;
        readingSub.setChecked(totalPages >= goal);
    }

    private static LearningSubcategory findOgolneSubcategory(
            LearningExcelTable generalTable, String targetNum, String nameKeyword) {
        if (generalTable == null) return null;

        for (LearningCategory cat : generalTable.getCategories()) {
            String catNorm = normalizeName(cat.getName());
            if (cat.getNumber() == 0 || catNorm.contains("og{{u00F3}}ln") || catNorm.contains("ogoln")) {
                for (LearningSubcategory sub : cat.getSubcategories()) {
                    String subNorm = normalizeName(sub.getName());
                    if (targetNum.equals(sub.getNumber().trim()) || subNorm.contains(nameKeyword)) {
                        return sub;
                    }
                }
            }
        }
        return null;
    }

    private static LearningMetric findOrCreateMetric(
            LearningSubcategory sub, LearningMetric.MetricType preferredType, String defaultTarget) {
        LearningMetric fallback = null;
        for (LearningActivityRow act : sub.getActivities()) {
            for (LearningMetric m : act.getMetrics()) {
                if (m.getType() == preferredType) return m;
                if (fallback == null) fallback = m;
            }
        }
        if (fallback != null) return fallback;

        LearningMetric created = new LearningMetric(preferredType, defaultTarget);
        sub.getActivities().add(new LearningActivityRow("", null, Collections.singletonList(created)));
        return created;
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
# 2. Patch DailyStatsActivity.java (using brace-safe method replacement)
# ==============================================================================
$actContent = ([System.IO.File]::ReadAllText($ActPath, $Utf8NoBom)).Replace("`r`n", "`n")

$newLoadActiveSection = @'
    private void loadActiveSection() {
        if (activeSection == DailyStatSection.GENERAL_STATS) {
            recyclerView.setVisibility(View.GONE);
            structuredRecyclerView.setVisibility(View.VISIBLE);
            currentGeneralTable = GeneralStatsStorage.loadTable(this, currentSqlDate);

            boolean updated = false;
            if (LearningExcelStorage.hasSavedDay(this, currentSqlDate)
                    && !currentGeneralTable.getCzasNaukiMetric().hasLoggedData()
                    && currentGeneralTable.getNaukaCheckedCount() == 0) {
                GeneralStatsSyncHelper.syncLearningIntoGeneralStats(
                        LearningExcelStorage.loadTable(this, currentSqlDate), currentGeneralTable);
                updated = true;
            }
            if (ReadingBooksStorage.hasSavedDay(this, currentSqlDate)) {
                LearningExcelTable rt = ReadingBooksStorage.loadTable(this, currentSqlDate);
                if (rt.getTotalPages() > 0) {
                    GeneralStatsSyncHelper.syncReadingIntoGeneralStats(rt, currentGeneralTable);
                    updated = true;
                }
            } else if (currentGeneralTable.getCzytanieStronMetric().hasLoggedData()) {
                GeneralStatsSyncHelper.syncSummaryPagesToOgolne(currentGeneralTable);
                updated = true;
            }
            if (GamingStorage.hasSavedDay(this, currentSqlDate)
                    && !currentGeneralTable.getCzasGraniaMetric().hasLoggedData()) {
                GeneralStatsSyncHelper.syncGamingIntoGeneralStats(
                        GamingStorage.loadTable(this, currentSqlDate), currentGeneralTable);
                updated = true;
            }
            if (updated) {
                GeneralStatsStorage.saveTable(this, currentSqlDate, currentGeneralTable);
            }

            structuredRecyclerView.setAdapter(generalAdapter);
            generalAdapter.setTable(currentGeneralTable, currentSqlDate);
        } else if (activeSection == DailyStatSection.LEARNING) {
            recyclerView.setVisibility(View.GONE);
            structuredRecyclerView.setVisibility(View.VISIBLE);
            currentLearningTable = LearningExcelStorage.loadTable(this, currentSqlDate);
            structuredRecyclerView.setAdapter(learningAdapter);
            learningAdapter.setTable(currentLearningTable, currentSqlDate);
        } else if (activeSection == DailyStatSection.READING_BOOKS) {
            recyclerView.setVisibility(View.GONE);
            structuredRecyclerView.setVisibility(View.VISIBLE);
            currentReadingTable = ReadingBooksStorage.loadTable(this, currentSqlDate);
            structuredRecyclerView.setAdapter(readingAdapter);
            readingAdapter.setTable(currentReadingTable, currentSqlDate);
        } else if (activeSection == DailyStatSection.GAMING) {
            recyclerView.setVisibility(View.GONE);
            structuredRecyclerView.setVisibility(View.VISIBLE);
            currentGamingTable = GamingStorage.loadTable(this, currentSqlDate);
            structuredRecyclerView.setAdapter(gamingAdapter);
            gamingAdapter.setTable(currentGamingTable, currentSqlDate);
        } else {
            structuredRecyclerView.setVisibility(View.GONE);
            recyclerView.setVisibility(View.VISIBLE);
            currentItems = DailyStatsStorage.loadItems(this, currentSqlDate, activeSection);
            adapter.setItems(currentItems);
            recyclerView.scrollToPosition(0);
        }
        updateHeaderAndSectionButtons();
    }
'@

$actContent = Replace-JavaMethod `
    -SourceText $actContent `
    -SignaturePattern '(?m)^[ \t]*private\s+void\s+loadActiveSection\s*\(\s*\)\s*\{' `
    -NewMethodCode $newLoadActiveSection `
    -Label "loadActiveSection"

# Also update showAddMetricDialog Save action so editing summary Czas hobby / Ilosc przeczytanych stron syncs Ogolne too
if ($actContent -notmatch 'syncSummaryPagesToOgolne') {
    $actContent = [System.Text.RegularExpressions.Regex]::Replace(
        $actContent,
        '(originalMetric\.setCustomText\s*\(\s*draft\.getCustomText\(\)\s*\)\s*;)',
        { param($m) $m.Groups[1].Value + "`n                    if (activeSection == DailyStatSection.GENERAL_STATS) {`n                        if (originalMetric == currentGeneralTable.getCzytanieStronMetric()) {`n                            GeneralStatsSyncHelper.syncSummaryPagesToOgolne(currentGeneralTable);`n                        } else if (originalMetric == currentGeneralTable.getCzasHobbyMetric()) {`n                            GeneralStatsSyncHelper.syncSummaryHobbyToOgolne(currentGeneralTable);`n                        }`n                    }" }
    )
}

[System.IO.File]::WriteAllText($ActPath, $actContent.Replace("`n", "`r`n"), $Utf8NoBom)
Write-Host "[PATCH] Updated DailyStatsActivity.java" -ForegroundColor Green

# ==============================================================================
# 3. Update DailyStatsToolsTest.java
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
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.learning.LearningExcelTable;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.learning.LearningExcelTemplateProvider;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.learning.LearningMetric;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.learning.LearningSubcategory;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.reading.ReadingBooksTemplateProvider;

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
        assertEquals(8, StatsDurationParser.parsePagesNumerator("-> 1 + 2 = 3 + 5 = 8"));
        assertEquals(12, StatsDurationParser.parsePagesNumerator("1 + 11 = 12/20str"));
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
    public void pagesRunningSumFormattingMatchesSpec() {
        LearningMetric single = new LearningMetric(LearningMetric.MetricType.PAGES, "");
        single.addEntry(10);
        assertEquals("10", single.getDisplayText());

        LearningMetric two = new LearningMetric(LearningMetric.MetricType.PAGES, "");
        two.addEntry(1);
        two.addEntry(11);
        assertEquals("1 + 11 = 12", two.getDisplayText());

        LearningMetric three = new LearningMetric(LearningMetric.MetricType.PAGES, "");
        three.addEntry(1);
        three.addEntry(2);
        three.addEntry(5);
        assertEquals("1 + 2 = 3 + 5 = 8", three.getDisplayText());

        LearningMetric book = new LearningMetric(LearningMetric.MetricType.PAGES, "10");
        book.addEntry(2);
        book.addEntry(5);
        assertEquals("2 + 5 = 7/10", book.getDisplayText());
        assertFalse(book.isTargetMet());
    }

    @Test
    public void readingBooksAutoSyncToGeneralStatsUpdatesPagesAndOgolneCounter() {
        LearningExcelTable reading = ReadingBooksTemplateProvider.buildDefaultReadingBooksTable();
        LearningExcelTable general = GeneralStatsTemplateProvider.buildDefaultGeneralStatsTable();

        // Book 1: 6 pages, Book 2: 22 pages -> total 28 pages
        reading.getCategories().get(0).getSubcategories().get(0)
                .getActivities().get(0).getMetrics().get(0).addEntry(6);
        reading.getCategories().get(0).getSubcategories().get(1)
                .getActivities().get(0).getMetrics().get(0).addEntry(22);

        GeneralStatsSyncHelper.syncReadingIntoGeneralStats(reading, general);

        assertEquals("6 + 22 = 28", general.getCzytanieStronMetric().getDisplayText());
        assertEquals("28/20str", general.getCategories().get(0).getSubcategories().get(0)
                .getActivities().get(0).getMetrics().get(0).getDisplayText());
        assertTrue(general.getCategories().get(0).getSubcategories().get(0).isChecked());
        assertEquals(1, general.getOgolneCheckedCount());

        // Clear Book 2 -> total 6 pages < 20 -> unchecks and drops Ogólne back to 0/2
        reading.getCategories().get(0).getSubcategories().get(1)
                .getActivities().get(0).getMetrics().get(0).clearLogged();
        GeneralStatsSyncHelper.syncReadingIntoGeneralStats(reading, general);

        assertEquals("6", general.getCzytanieStronMetric().getDisplayText());
        assertEquals("6/20str", general.getCategories().get(0).getSubcategories().get(0)
                .getActivities().get(0).getMetrics().get(0).getDisplayText());
        assertFalse(general.getCategories().get(0).getSubcategories().get(0).isChecked());
        assertEquals(0, general.getOgolneCheckedCount());
    }

    @Test
    public void gamingAndLearningAutoSyncToGeneralStatsMatchesUserExample() {
        LearningExcelTable learning = LearningExcelTemplateProvider.buildDefaultExcelTable();
        LearningExcelTable gaming = GamingTemplateProvider.buildDefaultGamingTable();
        LearningExcelTable general = GeneralStatsTemplateProvider.buildDefaultGeneralStatsTable();

        LearningSubcategory learnJava = learning.getCategories().get(0).getSubcategories().get(0);
        learnJava.getActivities().get(0).getMetrics().get(1).addEntry(60);
        learnJava.getActivities().get(0).getMetrics().get(1).addEntry(15);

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

        GeneralStatsSyncHelper.syncLearningIntoGeneralStats(learning, general);
        GeneralStatsSyncHelper.syncGamingIntoGeneralStats(gaming, general);

        assertEquals("1\" + 15' = 1\"15'", general.getCzasNaukiMetric().getDisplayText());
        assertEquals("1\"20' + 10' = 1\"30'", general.getCzasGraniaMetric().getDisplayText());
        assertEquals(-15, general.getNaukaMinusGranieMinutes());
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
Write-Host " Fixed Reading -> General stats (28/20str & Ogólne 1/2)!         " -ForegroundColor Cyan
Write-Host "=================================================================" -ForegroundColor Cyan
Write-Host "Next step:" -ForegroundColor Yellow
Write-Host "  cd ..\.." -ForegroundColor White
Write-Host "  .\gradlew.bat testDebugUnitTest assembleDebug" -ForegroundColor White