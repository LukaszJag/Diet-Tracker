# ==============================================================================
# connect_learning_to_general_stats.ps1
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

$GeneralPkgDir = Join-MultiPath $AppRoot @("src", "main", "java", "com", "lukaszjag", "diet_tracker_android", "tools", "daily_stats_tools", "general")
$GuiPkgDir     = Join-MultiPath $AppRoot @("src", "main", "java", "com", "lukaszjag", "diet_tracker_android", "gui", "daily_stats")
$TestDir       = Join-MultiPath $AppRoot @("src", "test", "java", "com", "lukaszjag", "diet_tracker_android")

$SyncHelperPath = Join-Path $GeneralPkgDir "GeneralStatsSyncHelper.java"
$ActPath        = Join-Path $GuiPkgDir "DailyStatsActivity.java"
$TestPath       = Join-Path $TestDir "DailyStatsToolsTest.java"

if (-not (Test-Path (Join-Path $GeneralPkgDir "GeneralStatsStorage.java"))) {
    throw "GeneralStatsStorage.java not found. Please run upgrade_general_stats_to_learning.ps1 first."
}

Write-Host "Using App Root: $AppRoot" -ForegroundColor Cyan

# 2. Backup modified files
$Timestamp = Get-Date -Format "yyyyMMdd_HHmmss"
$BackupDir = Join-MultiPath $ScriptDir @("backups", "connect_learning_general_$Timestamp")
New-Item -ItemType Directory -Path $BackupDir -Force | Out-Null

foreach ($f in @($SyncHelperPath, $ActPath, $TestPath)) {
    Backup-IfExists -SourceFile $f -AppRoot $AppRoot -BackupRoot $BackupDir
}
Write-Host "[BACKUP] Created backup at $BackupDir" -ForegroundColor Yellow

# ==============================================================================
# 3. Create GeneralStatsSyncHelper.java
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

        // 1. Update top "Czas nauki:" summary metric
        int totalLearningMins = learningTable.getTotalMinutes();
        LearningMetric czasNauki = generalTable.getCzasNaukiMetric();
        czasNauki.clearLogged();
        if (totalLearningMins > 0) {
            czasNauki.addEntry(totalLearningMins);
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
            // Multiple COUNT activities (e.g. Japoński: Busuu / Duolingo)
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

        // Update topic checked state cleanly based on Learning state or target met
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
# 4. Patch DailyStatsActivity.java so Learning edits auto-update General stats
# ==============================================================================
$actContent = [System.IO.File]::ReadAllText($ActPath, $Utf8NoBom)

# 4a. Add GeneralStatsSyncHelper import
if ($actContent -notmatch 'GeneralStatsSyncHelper') {
    $actContent = [System.Text.RegularExpressions.Regex]::Replace(
        $actContent,
        '(import\s+com\.lukaszjag\.diet_tracker_android\.tools\.daily_stats_tools\.general\.GeneralStatsStorage;)',
        { param($m) $m.Groups[1].Value + "`r`nimport com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.general.GeneralStatsSyncHelper;" }
    )
}

# 4b. Auto-sync in loadActiveSection when General stats is opened for a day that already has Learning data
$oldLoadGeneral = @'
        if (activeSection == DailyStatSection.GENERAL_STATS) {
            recyclerView.setVisibility(View.GONE);
            structuredRecyclerView.setVisibility(View.VISIBLE);
            currentGeneralTable = GeneralStatsStorage.loadTable(this, currentSqlDate);
            structuredRecyclerView.setAdapter(generalAdapter);
            generalAdapter.setTable(currentGeneralTable, currentSqlDate);
        }
'@
$newLoadGeneral = @'
        if (activeSection == DailyStatSection.GENERAL_STATS) {
            recyclerView.setVisibility(View.GONE);
            structuredRecyclerView.setVisibility(View.VISIBLE);
            currentGeneralTable = GeneralStatsStorage.loadTable(this, currentSqlDate);
            if (!GeneralStatsStorage.hasSavedDay(this, currentSqlDate)
                    && LearningExcelStorage.hasSavedDay(this, currentSqlDate)) {
                LearningExcelTable lt = LearningExcelStorage.loadTable(this, currentSqlDate);
                GeneralStatsSyncHelper.syncLearningIntoGeneralStats(lt, currentGeneralTable);
            }
            structuredRecyclerView.setAdapter(generalAdapter);
            generalAdapter.setTable(currentGeneralTable, currentSqlDate);
        }
'@
$actNormalized = $actContent.Replace("`r`n", "`n")
$oldLoadGeneralNorm = $oldLoadGeneral.Replace("`r`n", "`n")
$newLoadGeneralNorm = $newLoadGeneral.Replace("`r`n", "`n")
if ($actNormalized.Contains($oldLoadGeneralNorm)) {
    $actNormalized = $actNormalized.Replace($oldLoadGeneralNorm, $newLoadGeneralNorm)
} else {
    throw "Could not find loadActiveSection GENERAL_STATS block in DailyStatsActivity.java"
}

# 4c. Auto-sync in onStructuredTableMutated + add syncLearningIntoGeneralStatsForCurrentDate()
$oldOnMutated = @'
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
'@
$newOnMutated = @'
    private void onStructuredTableMutated() {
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
    }
'@
$oldOnMutatedNorm = $oldOnMutated.Replace("`r`n", "`n")
$newOnMutatedNorm = $newOnMutated.Replace("`r`n", "`n")
if ($actNormalized.Contains($oldOnMutatedNorm)) {
    $actNormalized = $actNormalized.Replace($oldOnMutatedNorm, $newOnMutatedNorm)
} else {
    throw "Could not find onStructuredTableMutated block in DailyStatsActivity.java"
}

# 4d. Also sync when resetting Learning day back to template
$oldResetLearning = @'
                    } else if (activeSection == DailyStatSection.LEARNING) {
                        currentLearningTable = LearningExcelStorage.resetDayToTemplate(this, currentSqlDate);
                        learningAdapter.setTable(currentLearningTable, currentSqlDate);
                    }
'@
$newResetLearning = @'
                    } else if (activeSection == DailyStatSection.LEARNING) {
                        currentLearningTable = LearningExcelStorage.resetDayToTemplate(this, currentSqlDate);
                        learningAdapter.setTable(currentLearningTable, currentSqlDate);
                        syncLearningIntoGeneralStatsForCurrentDate();
                    }
'@
$oldResetNorm = $oldResetLearning.Replace("`r`n", "`n")
$newResetNorm = $newResetLearning.Replace("`r`n", "`n")
if ($actNormalized.Contains($oldResetNorm)) {
    $actNormalized = $actNormalized.Replace($oldResetNorm, $newResetNorm)
} else {
    throw "Could not find confirmResetDay LEARNING block in DailyStatsActivity.java"
}

# 4e. Reuse GeneralStatsSyncHelper inside manual Sync Totals too
$oldSyncHelperTarget = @'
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
'@
$newSyncHelperTarget = @'
        GeneralStatsSyncHelper.syncLearningIntoGeneralStats(learningTable, currentGeneralTable);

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
                break;
            }
        }
'@
$oldSyncNorm = (Decode-UnicodePlaceholders -Text $oldSyncHelperTarget).Replace("`r`n", "`n")
$newSyncNorm = (Decode-UnicodePlaceholders -Text $newSyncHelperTarget).Replace("`r`n", "`n")
if ($actNormalized.Contains($oldSyncNorm)) {
    $actNormalized = $actNormalized.Replace($oldSyncNorm, $newSyncNorm)
} else {
    throw "Could not find applySyncedValuesToStructuredGeneralStats body in DailyStatsActivity.java"
}

$actFinal = $actNormalized.Replace("`n", "`r`n")
[System.IO.File]::WriteAllText($ActPath, $actFinal, $Utf8NoBom)
Write-Host "[PATCH] Updated DailyStatsActivity.java with live Learning -> General stats sync" -ForegroundColor Green

# ==============================================================================
# 5. Update DailyStatsToolsTest.java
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
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.general.GeneralStatsSyncHelper;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.general.GeneralStatsTemplateProvider;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.learning.LearningCategory;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.learning.LearningExcelTable;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.learning.LearningExcelTemplateProvider;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.learning.LearningMetric;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.learning.LearningSubcategory;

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

        LearningMetric javaTime = gen.getCategories().get(1).getSubcategories().get(0).getActivities().get(0).getMetrics().get(1);
        javaTime.addEntry(18);
        javaTime.addEntry(7);
        assertEquals("18' + 7' = 25'/20'", javaTime.getDisplayText());
        assertEquals(25, gen.getEffectiveNaukaMinutes());

        gen.getCzasGraniaMetric().addEntry(12);
        assertEquals(13, gen.getNaukaMinusGranieMinutes());
        assertEquals("+13'", StatsDurationParser.formatSignedMinutes(gen.getNaukaMinusGranieMinutes()));

        LearningExcelTable restored = LearningExcelTable.fromJsonObject(gen.toJsonObject());
        assertTrue(restored.isGeneralStatsMode());
        assertEquals(25, restored.getEffectiveNaukaMinutes());
        assertEquals(12, restored.getEffectiveGamingMinutes());
        assertEquals(13, restored.getNaukaMinusGranieMinutes());
    }

    @Test
    public void learningDataAutomaticallyUpdatesGeneralStats() {
        LearningExcelTable learning = LearningExcelTemplateProvider.buildDefaultExcelTable();
        LearningExcelTable general = GeneralStatsTemplateProvider.buildDefaultGeneralStatsTable();

        // Log 18' + 7' in Learning -> 1. Java (Książka) and 4 pages
        LearningSubcategory learnJava = learning.getCategories().get(0).getSubcategories().get(0);
        learnJava.getActivities().get(0).getMetrics().get(0).addEntry(4);
        learnJava.getActivities().get(0).getMetrics().get(1).addEntry(18);
        learnJava.getActivities().get(0).getMetrics().get(1).addEntry(7);

        // Sync Learning -> General stats
        GeneralStatsSyncHelper.syncLearningIntoGeneralStats(learning, general);

        // Verify top Czas nauki updated
        assertEquals(25, general.getEffectiveNaukaMinutes());
        assertEquals("25'", general.getCzasNaukiMetric().getDisplayText());

        // Verify 1. Java under General stats -> Nauka updated with chained 18' + 7' = 25'/20', 4/4 str., and checked
        LearningSubcategory genJava = general.getCategories().get(1).getSubcategories().get(0);
        assertEquals("4/4 str.", genJava.getActivities().get(0).getMetrics().get(0).getDisplayText());
        assertEquals("18' + 7' = 25'/20'", genJava.getActivities().get(0).getMetrics().get(1).getDisplayText());
        assertTrue(genJava.isChecked());
        assertEquals(1, general.getNaukaCheckedCount());

        // Clearing Learning clears General stats too
        learnJava.getActivities().get(0).getMetrics().get(0).clearLogged();
        learnJava.getActivities().get(0).getMetrics().get(1).clearLogged();
        GeneralStatsSyncHelper.syncLearningIntoGeneralStats(learning, general);

        assertEquals(0, general.getEffectiveNaukaMinutes());
        assertFalse(genJava.isChecked());
        assertEquals(0, general.getNaukaCheckedCount());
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
Write-Host " Connected Learning -> General stats live synchronization!       " -ForegroundColor Cyan
Write-Host "=================================================================" -ForegroundColor Cyan
Write-Host "Next step:" -ForegroundColor Yellow
Write-Host "  cd ..\.." -ForegroundColor White
Write-Host "  .\gradlew.bat testDebugUnitTest assembleDebug" -ForegroundColor White