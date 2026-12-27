# ==============================================================================
# upgrade_hobby_merged.ps1
# Auto-merged from response part files
# ==============================================================================

# ------------------------------------------------------------------------------
# MERGED PART 1 (from response part 1.txt)
# ------------------------------------------------------------------------------
# ==============================================================================
# upgrade_hobby_part1.ps1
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
$HobbyPkgDir    = Join-Path $ToolsPkgDir "hobby"

$HobbyTempPath  = Join-Path $HobbyPkgDir "HobbyTemplateProvider.java"
$HobbyStorPath  = Join-Path $HobbyPkgDir "HobbyStorage.java"
$SyncHelperPath = Join-Path $GeneralPkgDir "GeneralStatsSyncHelper.java"
$TablePath      = Join-Path $LearningPkgDir "LearningExcelTable.java"

Write-Host "Using App Root: $AppRoot" -ForegroundColor Cyan

$Timestamp = Get-Date -Format "yyyyMMdd_HHmmss"
$BackupDir = Join-MultiPath $ScriptDir @("backups", "hobby_part1_$Timestamp")
New-Item -ItemType Directory -Path $BackupDir -Force | Out-Null
foreach ($f in @($HobbyTempPath, $HobbyStorPath, $SyncHelperPath, $TablePath)) {
    Backup-IfExists -SourceFile $f -AppRoot $AppRoot -BackupRoot $BackupDir
}
Write-Host "[BACKUP] Created backup at $BackupDir" -ForegroundColor Yellow

# ==============================================================================
# 1. HobbyTemplateProvider.java (7 categories/topics matching Excel + ColorNote)
# ==============================================================================
Write-Utf8File -FilePath $HobbyTempPath -Content @'
package com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.hobby;

import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.learning.LearningActivityRow;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.learning.LearningCategory;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.learning.LearningExcelTable;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.learning.LearningMetric;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.learning.LearningSubcategory;

import java.util.ArrayList;
import java.util.Arrays;
import java.util.Collections;
import java.util.List;

public class HobbyTemplateProvider {

    private static LearningActivityRow act(String name) {
        return new LearningActivityRow(
                name,
                null,
                Collections.singletonList(new LearningMetric(LearningMetric.MetricType.TIME, "20'"))
        );
    }

    private static LearningCategory hobbyCat(int num, String name, String bgHex, LearningActivityRow... acts) {
        LearningSubcategory sub = new LearningSubcategory(String.valueOf(num), name, Arrays.asList(acts));
        return new LearningCategory(num, num + " - " + name, bgHex, false, Collections.singletonList(sub));
    }

    public static LearningExcelTable buildDefaultHobbyTable() {
        List<LearningCategory> categories = new ArrayList<>();

        categories.add(hobbyCat(1, "Rysowanie i kolorowanie", "#3465A4",
                act("Ksi{{u0105}}{{u017C}}ka - \"Szko{{u0142}}a rysowania - (...)\" Natalia Berlik"),
                act("Rysowanie"),
                act("Kolorowanie - Mythomorphia - Kerby Rosanes")
        ));

        categories.add(hobbyCat(2, "Modelowanie 3D - Blender", "#5BB52E",
                act("Tutorial {{u2013}} youtube"),
                act("W{{u0142}}asne projekty"),
                act("Research")
        ));

        categories.add(hobbyCat(3, "Muzyka", "#F57900",
                act("Bas"),
                act("Pianino")
        ));

        categories.add(hobbyCat(4, "Szachy", "#5BB52E",
                act("Granie z komputerem"),
                act("Granie z Graczem")
        ));

        categories.add(hobbyCat(5, "Drony", "#B5B5B5",
                act("Symulator"),
                act("Latanie dronem - kominiarska/stadion/dom/bzb/na dworze sam"),
                act("Research/konfiguracja/naprawa itp.")
        ));

        categories.add(hobbyCat(6, "Kostka Rubika", "#F5E400",
                act("Metoda LBL"),
                act("Research")
        ));

        categories.add(hobbyCat(7, "Motoryzacja", "#3465A4",
                act("Youtube"),
                act("Research")
        ));

        LearningExcelTable table = new LearningExcelTable(categories, "");
        table.setHobbyMode(true);
        table.setTopBannerText(LearningExcelTable.DEFAULT_HOBBY_TOP_BANNER);
        table.setTopTotalLabel("{{u0141}}{{u0105}}czny czas:");
        table.setTopTotalTarget(LearningExcelTable.DEFAULT_HOBBY_TOTAL_TARGET);
        return table;
    }
}
'@

# ==============================================================================
# 2. HobbyStorage.java
# ==============================================================================
Write-Utf8File -FilePath $HobbyStorPath -Content @'
package com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.hobby;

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
import java.util.ArrayList;
import java.util.Collections;
import java.util.List;
import java.util.regex.Matcher;
import java.util.regex.Pattern;

public class HobbyStorage {

    private static final String TAG = "HobbyStorage";
    private static final String DIR_NAME = "daily_stats/hobby_excel";
    private static final String TEMPLATE_DIR = "daily_stats/templates";
    private static final String TEMPLATE_FILE = "hobby_excel_template.json";
    private static final Pattern NUMBERED_HOBBY_PATTERN = Pattern.compile("^(\\d+)\\.\\s*(.+)$");
    private static final String[] PALETTE = new String[]{
            "#3465A4", "#5BB52E", "#F57900", "#5BB52E", "#B5B5B5", "#F5E400", "#3465A4"
    };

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
                loaded.setHobbyMode(true);
                return loaded;
            }
        }
        LearningExcelTable fresh = loadTemplate(context).copyBlank();
        fresh.setHobbyMode(true);
        return fresh;
    }

    public static void saveTable(Context context, String sqlDate, LearningExcelTable table) {
        if (table == null) return;
        table.setHobbyMode(true);
        writeTable(getDayFile(context, sqlDate), table);
    }

    public static LearningExcelTable loadTemplate(Context context) {
        File tFile = getTemplateFile(context);
        if (tFile.exists()) {
            LearningExcelTable loaded = readTable(tFile);
            if (loaded != null && !loaded.getCategories().isEmpty()) {
                loaded.setHobbyMode(true);
                return loaded;
            }
        }
        return HobbyTemplateProvider.buildDefaultHobbyTable();
    }

    public static void saveAsTemplate(Context context, LearningExcelTable currentTable) {
        if (currentTable == null) return;
        LearningExcelTable blank = currentTable.copyBlank();
        blank.setHobbyMode(true);
        writeTable(getTemplateFile(context), blank);
    }

    public static LearningExcelTable resetDayToTemplate(Context context, String sqlDate) {
        File file = getDayFile(context, sqlDate);
        if (file.exists()) {
            file.delete();
        }
        LearningExcelTable fresh = loadTemplate(context).copyBlank();
        fresh.setHobbyMode(true);
        return fresh;
    }

    public static void resetCustomTemplateToDefault(Context context) {
        File tFile = getTemplateFile(context);
        if (tFile.exists()) {
            tFile.delete();
        }
    }

    public static LearningExcelTable importFromColorNoteText(String rawText) {
        LearningExcelTable table = new LearningExcelTable();
        table.setHobbyMode(true);
        table.setTopBannerText(LearningExcelTable.DEFAULT_HOBBY_TOP_BANNER);
        table.setTopTotalLabel("{{u0141}}{{u0105}}czny czas:");
        table.setTopTotalTarget(LearningExcelTable.DEFAULT_HOBBY_TOTAL_TARGET);

        List<DailyStatItem> items = ColorNoteParser.parse(rawText);
        int autoNum = 1;
        for (DailyStatItem item : items) {
            if (item.isPureSeparatorLine() || item.isSummaryOrHeaderBlock()) continue;
            String trimmed = item.getText().trim();
            if (trimmed.isEmpty() || trimmed.equalsIgnoreCase("Hobby")) continue;

            String[] lines = trimmed.split("\n", -1);
            String first = lines[0].trim();
            if (first.endsWith(":")) first = first.substring(0, first.length() - 1).trim();

            String num = String.valueOf(autoNum);
            String hobbyName = first;
            Matcher m = NUMBERED_HOBBY_PATTERN.matcher(first);
            if (m.matches()) {
                num = m.group(1);
                hobbyName = m.group(2).trim();
            }

            List<LearningActivityRow> activities = new ArrayList<>();
            String pendingActName = "";
            for (int i = 1; i < lines.length; i++) {
                String ln = lines[i].trim();
                if (ln.isEmpty()) continue;
                if (ln.contains("Og{{u00F3}}lnie")) break;
                if (ln.startsWith("->") || ln.startsWith("-->")) {
                    String target = "20'";
                    int slashIdx = ln.indexOf('/');
                    if (slashIdx >= 0 && slashIdx + 1 < ln.length()) {
                        target = ln.substring(slashIdx + 1).trim();
                    }
                    LearningMetric metric = new LearningMetric(LearningMetric.MetricType.TIME, target);
                    int mins = StatsDurationParser.parseDurationMinutes(ln);
                    if (mins > 0) metric.addEntry(mins);
                    activities.add(new LearningActivityRow(pendingActName, null, Collections.singletonList(metric)));
                    pendingActName = "";
                } else {
                    pendingActName = ln.endsWith(":") ? ln.substring(0, ln.length() - 1).trim() : ln;
                }
            }
            if (activities.isEmpty()) {
                activities.add(new LearningActivityRow("", null,
                        Collections.singletonList(new LearningMetric(LearningMetric.MetricType.TIME, "20'"))));
            }

            int numInt;
            try { numInt = Integer.parseInt(num); } catch (Exception e) { numInt = autoNum; }
            String hex = PALETTE[(Math.max(1, numInt) - 1) % PALETTE.length];

            LearningSubcategory sub = new LearningSubcategory(num, hobbyName, activities);
            sub.setChecked(item.isChecked());
            table.getCategories().add(new LearningCategory(numInt, num + " - " + hobbyName, hex, false, Collections.singletonList(sub)));
            autoNum++;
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
                  .append(sub.getNumber()).append(". ").append(sub.getName()).append(":\n");
                for (LearningActivityRow act : sub.getActivities()) {
                    if (!act.getName().trim().isEmpty()) {
                        sb.append(act.getName()).append(":\n");
                    }
                    for (LearningMetric m : act.getMetrics()) {
                        sb.append("-> ").append(m.getDisplayText()).append("\n");
                    }
                }
                int mins = sub.getTotalMinutes();
                if (mins > 0) {
                    sb.append("-> ").append(sub.getOgolneLabel()).append("\n--> ")
                      .append(StatsDurationParser.formatMinutes(mins)).append("/20'\n");
                }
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
            Log.e(TAG, "Failed to read Hobby table: " + file.getName(), e);
            return null;
        }
    }

    private static void writeTable(File file, LearningExcelTable table) {
        try (FileOutputStream fos = new FileOutputStream(file)) {
            fos.write(table.toJsonObject().toString(2).getBytes(StandardCharsets.UTF_8));
        } catch (Exception e) {
            Log.e(TAG, "Failed to write Hobby table: " + file.getName(), e);
        }
    }
}
'@

# ==============================================================================
# 3. GeneralStatsSyncHelper.java (Adds syncHobbyIntoGeneralStats)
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

    public static void syncHobbyIntoGeneralStats(
            LearningExcelTable hobbyTable,
            LearningExcelTable generalTable) {

        if (hobbyTable == null || generalTable == null) return;

        List<Integer> hobbyChunks = hobbyTable.getDisplayTimeChunks();
        int totalHobbyMins = hobbyTable.getTotalMinutes();

        LearningMetric czasHobby = generalTable.getCzasHobbyMetric();
        czasHobby.clearLogged();
        for (int v : hobbyChunks) {
            if (v > 0) czasHobby.addEntry(v);
        }

        updateOgolneHobbyItem(generalTable, totalHobbyMins);
    }

    public static void syncSummaryPagesToOgolne(LearningExcelTable generalTable) {
        if (generalTable == null) return;
        int totalPages = generalTable.getCzytanieStronMetric().getLoggedPages();
        updateOgolneReadingItem(generalTable, totalPages);
    }

    public static void syncSummaryHobbyToOgolne(LearningExcelTable generalTable) {
        if (generalTable == null) return;
        int hobbyMins = generalTable.getCzasHobbyMetric().getLoggedMinutes();
        updateOgolneHobbyItem(generalTable, hobbyMins);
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

    private static void updateOgolneHobbyItem(LearningExcelTable generalTable, int hobbyMins) {
        LearningSubcategory hobbySub = findOgolneSubcategory(generalTable, "2", "hobby");
        if (hobbySub == null) return;

        LearningMetric targetMetric = findOrCreateMetric(hobbySub, LearningMetric.MetricType.TIME, "20'");
        targetMetric.setType(LearningMetric.MetricType.TIME);
        if (targetMetric.getTarget().isEmpty()) {
            targetMetric.setTarget("20'");
        }
        targetMetric.clearLogged();
        if (hobbyMins > 0) {
            targetMetric.addEntry(hobbyMins);
        }

        int goal = targetMetric.parseGoalValue();
        if (goal <= 0) goal = 20;
        hobbySub.setChecked(hobbyMins >= goal);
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
# 4. LearningExcelTable.java (Complete file adding hobbyMode)
# ==============================================================================
Write-Utf8File -FilePath $TablePath -Content @'
package com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.learning;

import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.StatsDurationParser;

import org.json.JSONArray;
import org.json.JSONException;
import org.json.JSONObject;

import java.util.ArrayList;
import java.util.List;

public class LearningExcelTable {
    public static final String DEFAULT_TOP_BANNER = "Nauka - G{{u0142}}{{u00F3}}wne";
    public static final String DEFAULT_GENERAL_TOP_BANNER = "Statystyki";
    public static final String DEFAULT_GAMING_TOP_BANNER = "Granie";
    public static final String DEFAULT_READING_TOP_BANNER = "Czytanie ksi{{u0105}}{{u017C}}ek";
    public static final String DEFAULT_HOBBY_TOP_BANNER = "Hobby";
    public static final String DEFAULT_TOP_TOTAL_LABEL = "{{u0141}}{{u0105}}czny czas:";
    public static final String DEFAULT_TOP_TOTAL_TARGET = "3\"";
    public static final String DEFAULT_GAMING_TOTAL_TARGET = "4\"";
    public static final String DEFAULT_READING_TOTAL_TARGET = "20";
    public static final String DEFAULT_HOBBY_TOTAL_TARGET = "20'";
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
    private boolean gamingMode = false;
    private boolean readingMode = false;
    private boolean hobbyMode = false;

    private final List<LearningCategory> categories = new ArrayList<>();
    private String comment = "";

    private String topBannerText = DEFAULT_TOP_BANNER;
    private String topDateOverride = "";
    private String topTotalLabel = DEFAULT_TOP_TOTAL_LABEL;
    private String topTotalTarget = DEFAULT_TOP_TOTAL_TARGET;
    private String sumaLabel = DEFAULT_SUMA_LABEL;
    private String komentarzLabel = DEFAULT_KOMENTARZ_LABEL;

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

    public boolean isGeneralStatsMode() { return generalStatsMode; }
    public void setGeneralStatsMode(boolean generalStatsMode) { this.generalStatsMode = generalStatsMode; }
    public boolean isGamingMode() { return gamingMode; }

    public void setGamingMode(boolean gamingMode) {
        this.gamingMode = gamingMode;
        if (gamingMode && (DEFAULT_TOP_BANNER.equals(topBannerText) || DEFAULT_GENERAL_TOP_BANNER.equals(topBannerText))) {
            this.topBannerText = DEFAULT_GAMING_TOP_BANNER;
        }
        if (gamingMode && DEFAULT_TOP_TOTAL_TARGET.equals(topTotalTarget)) {
            this.topTotalTarget = DEFAULT_GAMING_TOTAL_TARGET;
        }
    }

    public boolean isReadingMode() { return readingMode; }

    public void setReadingMode(boolean readingMode) {
        this.readingMode = readingMode;
        if (readingMode && (DEFAULT_TOP_BANNER.equals(topBannerText) || DEFAULT_GENERAL_TOP_BANNER.equals(topBannerText))) {
            this.topBannerText = DEFAULT_READING_TOP_BANNER;
        }
        if (readingMode && DEFAULT_TOP_TOTAL_LABEL.equals(topTotalLabel)) {
            this.topTotalLabel = "{{u0141}}{{u0105}}czna ilo{{u015B}}{{u0107}} stron:";
        }
        if (readingMode && DEFAULT_TOP_TOTAL_TARGET.equals(topTotalTarget)) {
            this.topTotalTarget = DEFAULT_READING_TOTAL_TARGET;
        }
    }

    public boolean isHobbyMode() { return hobbyMode; }

    public void setHobbyMode(boolean hobbyMode) {
        this.hobbyMode = hobbyMode;
        if (hobbyMode && (DEFAULT_TOP_BANNER.equals(topBannerText) || DEFAULT_GENERAL_TOP_BANNER.equals(topBannerText))) {
            this.topBannerText = DEFAULT_HOBBY_TOP_BANNER;
        }
        if (hobbyMode && DEFAULT_TOP_TOTAL_TARGET.equals(topTotalTarget)) {
            this.topTotalTarget = DEFAULT_HOBBY_TOTAL_TARGET;
        }
    }

    public List<LearningCategory> getCategories() { return categories; }
    public String getComment() { return comment; }
    public void setComment(String comment) { this.comment = comment != null ? comment : ""; }

    public String getTopBannerText() {
        if (topBannerText != null && !topBannerText.trim().isEmpty()) return topBannerText;
        if (gamingMode) return DEFAULT_GAMING_TOP_BANNER;
        if (readingMode) return DEFAULT_READING_TOP_BANNER;
        if (hobbyMode) return DEFAULT_HOBBY_TOP_BANNER;
        return generalStatsMode ? DEFAULT_GENERAL_TOP_BANNER : DEFAULT_TOP_BANNER;
    }

    public void setTopBannerText(String topBannerText) {
        String fallback = gamingMode ? DEFAULT_GAMING_TOP_BANNER
                : (readingMode ? DEFAULT_READING_TOP_BANNER
                : (hobbyMode ? DEFAULT_HOBBY_TOP_BANNER
                : (generalStatsMode ? DEFAULT_GENERAL_TOP_BANNER : DEFAULT_TOP_BANNER)));
        this.topBannerText = (topBannerText != null && !topBannerText.trim().isEmpty()) ? topBannerText : fallback;
    }

    public String getTopDateOverride() { return topDateOverride != null ? topDateOverride : ""; }
    public void setTopDateOverride(String topDateOverride) { this.topDateOverride = topDateOverride != null ? topDateOverride.trim() : ""; }
    public String getTopTotalLabel() { return (topTotalLabel != null && !topTotalLabel.trim().isEmpty()) ? topTotalLabel : DEFAULT_TOP_TOTAL_LABEL; }
    public void setTopTotalLabel(String topTotalLabel) { this.topTotalLabel = (topTotalLabel != null && !topTotalLabel.trim().isEmpty()) ? topTotalLabel : DEFAULT_TOP_TOTAL_LABEL; }

    public String getTopTotalTarget() {
        if (topTotalTarget != null) return topTotalTarget;
        if (readingMode) return DEFAULT_READING_TOTAL_TARGET;
        if (hobbyMode) return DEFAULT_HOBBY_TOTAL_TARGET;
        return gamingMode ? DEFAULT_GAMING_TOTAL_TARGET : DEFAULT_TOP_TOTAL_TARGET;
    }

    public void setTopTotalTarget(String topTotalTarget) { this.topTotalTarget = topTotalTarget != null ? topTotalTarget.trim() : ""; }
    public String getSumaLabel() { return (sumaLabel != null && !sumaLabel.trim().isEmpty()) ? sumaLabel : DEFAULT_SUMA_LABEL; }
    public void setSumaLabel(String sumaLabel) { this.sumaLabel = (sumaLabel != null && !sumaLabel.trim().isEmpty()) ? sumaLabel : DEFAULT_SUMA_LABEL; }
    public String getKomentarzLabel() { return (komentarzLabel != null && !komentarzLabel.trim().isEmpty()) ? komentarzLabel : DEFAULT_KOMENTARZ_LABEL; }
    public void setKomentarzLabel(String komentarzLabel) { this.komentarzLabel = (komentarzLabel != null && !komentarzLabel.trim().isEmpty()) ? komentarzLabel : DEFAULT_KOMENTARZ_LABEL; }

    public LearningMetric getCzasNaukiMetric() { return czasNaukiMetric; }
    public LearningMetric getCzasHobbyMetric() { return czasHobbyMetric; }
    public LearningMetric getCzytanieStronMetric() { return czytanieStronMetric; }
    public LearningMetric getCzasGraniaMetric() { return czasGraniaMetric; }

    public String getCzasNaukiLabel() { return (czasNaukiLabel != null && !czasNaukiLabel.trim().isEmpty()) ? czasNaukiLabel : DEFAULT_CZAS_NAUKI_LABEL; }
    public void setCzasNaukiLabel(String s) { this.czasNaukiLabel = (s != null && !s.trim().isEmpty()) ? s : DEFAULT_CZAS_NAUKI_LABEL; }
    public String getCzasHobbyLabel() { return (czasHobbyLabel != null && !czasHobbyLabel.trim().isEmpty()) ? czasHobbyLabel : DEFAULT_CZAS_HOBBY_LABEL; }
    public void setCzasHobbyLabel(String s) { this.czasHobbyLabel = (s != null && !s.trim().isEmpty()) ? s : DEFAULT_CZAS_HOBBY_LABEL; }
    public String getCzytanieStronLabel() { return (czytanieStronLabel != null && !czytanieStronLabel.trim().isEmpty()) ? czytanieStronLabel : DEFAULT_CZYTANIE_STRON_LABEL; }
    public void setCzytanieStronLabel(String s) { this.czytanieStronLabel = (s != null && !s.trim().isEmpty()) ? s : DEFAULT_CZYTANIE_STRON_LABEL; }
    public String getCzasGraniaLabel() { return (czasGraniaLabel != null && !czasGraniaLabel.trim().isEmpty()) ? czasGraniaLabel : DEFAULT_CZAS_GRANIA_LABEL; }
    public void setCzasGraniaLabel(String s) { this.czasGraniaLabel = (s != null && !s.trim().isEmpty()) ? s : DEFAULT_CZAS_GRANIA_LABEL; }
    public String getNaukaGranieLabel() { return (naukaGranieLabel != null && !naukaGranieLabel.trim().isEmpty()) ? naukaGranieLabel : DEFAULT_NAUKA_GRANIE_LABEL; }
    public void setNaukaGranieLabel(String s) { this.naukaGranieLabel = (s != null && !s.trim().isEmpty()) ? s : DEFAULT_NAUKA_GRANIE_LABEL; }
    public String getRoznicaLabel() { return (roznicaLabel != null && !roznicaLabel.trim().isEmpty()) ? roznicaLabel : DEFAULT_ROZNICA_LABEL; }
    public void setRoznicaLabel(String s) { this.roznicaLabel = (s != null && !s.trim().isEmpty()) ? s : DEFAULT_ROZNICA_LABEL; }
    public String getNaukaSectionLabel() { return (naukaSectionLabel != null && !naukaSectionLabel.trim().isEmpty()) ? naukaSectionLabel : DEFAULT_NAUKA_SECTION_LABEL; }
    public void setNaukaSectionLabel(String s) { this.naukaSectionLabel = (s != null && !s.trim().isEmpty()) ? s : DEFAULT_NAUKA_SECTION_LABEL; }

    public int getTotalMinutes() {
        int sum = 0;
        for (LearningCategory cat : categories) sum += cat.getTotalMinutes();
        return sum;
    }

    public int getTotalSubcategoryCount() {
        int count = 0;
        for (LearningCategory cat : categories) count += cat.getSubcategories().size();
        return count;
    }

    public List<Integer> getDisplayTimeChunks() {
        List<Integer> chunks = new ArrayList<>();
        List<LearningSubcategory> nonEmptySubs = new ArrayList<>();
        for (LearningCategory cat : categories) {
            if (generalStatsMode && cat.getNumber() <= 0) continue;
            for (LearningSubcategory sub : cat.getSubcategories()) {
                if (sub.getTotalMinutes() > 0) nonEmptySubs.add(sub);
            }
        }
        if (nonEmptySubs.size() == 1) {
            LearningSubcategory only = nonEmptySubs.get(0);
            for (LearningActivityRow act : only.getActivities()) {
                for (LearningMetric m : act.getMetrics()) {
                    if (m.getType() == LearningMetric.MetricType.TIME) {
                        if (!m.getEntries().isEmpty()) {
                            for (int v : m.getEntries()) if (v > 0) chunks.add(v);
                        } else if (m.getLoggedMinutes() > 0) {
                            chunks.add(m.getLoggedMinutes());
                        }
                    }
                }
            }
        } else {
            for (LearningSubcategory sub : nonEmptySubs) chunks.add(sub.getTotalMinutes());
        }
        return chunks;
    }

    public String getFormattedTimeExpression() {
        List<Integer> chunks = getDisplayTimeChunks();
        if (chunks.isEmpty()) return "";
        if (chunks.size() == 1) return StatsDurationParser.formatMinutes(chunks.get(0));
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
    }

    public List<Integer> getDisplayPageChunks() {
        List<Integer> chunks = new ArrayList<>();
        for (LearningCategory cat : categories) {
            if (generalStatsMode && cat.getNumber() <= 0) continue;
            for (LearningSubcategory sub : cat.getSubcategories()) {
                for (LearningActivityRow act : sub.getActivities()) {
                    for (LearningMetric m : act.getMetrics()) {
                        if (m.getType() == LearningMetric.MetricType.PAGES) {
                            if (!m.getEntries().isEmpty()) {
                                for (int v : m.getEntries()) if (v > 0) chunks.add(v);
                            } else if (m.getLoggedPages() > 0) {
                                chunks.add(m.getLoggedPages());
                            }
                        }
                    }
                }
            }
        }
        return chunks;
    }

    public String getFormattedPagesExpression() {
        List<Integer> chunks = getDisplayPageChunks();
        if (chunks.isEmpty()) return "";
        if (chunks.size() == 1) return String.valueOf(chunks.get(0));
        int sum = chunks.get(0);
        StringBuilder sb = new StringBuilder(String.valueOf(sum));
        for (int i = 1; i < chunks.size(); i++) {
            int v = chunks.get(i);
            sum += v;
            sb.append(" + ").append(v).append(" = ").append(sum);
        }
        return sb.toString();
    }

    public int getNaukaSubcategoriesMinutes() {
        int sum = 0;
        for (LearningCategory cat : categories) {
            if (!generalStatsMode || cat.getNumber() > 0) sum += cat.getTotalMinutes();
        }
        return sum;
    }

    public int getEffectiveNaukaMinutes() {
        if (czasNaukiMetric != null && czasNaukiMetric.hasLoggedData()) return czasNaukiMetric.getLoggedMinutes();
        return getNaukaSubcategoriesMinutes();
    }

    public int getEffectiveHobbyMinutes() {
        if (czasHobbyMetric != null && czasHobbyMetric.hasLoggedData()) return czasHobbyMetric.getLoggedMinutes();
        for (LearningCategory cat : categories) {
            if (cat.getNumber() == 0 && cat.getSubcategories().size() >= 2) {
                return cat.getSubcategories().get(1).getTotalMinutes();
            }
        }
        return 0;
    }

    public int getEffectiveReadingPages() {
        if (czytanieStronMetric != null && czytanieStronMetric.hasLoggedData()) return czytanieStronMetric.getLoggedPages();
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
                for (LearningSubcategory sub : cat.getSubcategories()) if (sub.isChecked()) count++;
            }
        }
        return count;
    }

    public int getOgolneTotalCount() {
        int count = 0;
        for (LearningCategory cat : categories) {
            if (cat.getNumber() == 0) count += cat.getSubcategories().size();
        }
        return count;
    }

    public int getNaukaCheckedCount() {
        int count = 0;
        for (LearningCategory cat : categories) {
            if (cat.getNumber() > 0) {
                for (LearningSubcategory sub : cat.getSubcategories()) if (sub.isChecked()) count++;
            }
        }
        return count;
    }

    public int getNaukaTotalCount() {
        int count = 0;
        for (LearningCategory cat : categories) {
            if (cat.getNumber() > 0) count += cat.getSubcategories().size();
        }
        return count;
    }

    public int getTotalPages() {
        int sum = 0;
        for (LearningCategory cat : categories) sum += cat.getTotalPages();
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
                    for (LearningMetric m : row.getMetrics()) if (m.hasLoggedData()) count++;
                }
            }
        }
        return count;
    }

    public LearningExcelTable copyBlank() {
        List<LearningCategory> copied = new ArrayList<>();
        for (LearningCategory cat : categories) copied.add(cat.copyBlank());
        LearningExcelTable t = new LearningExcelTable(copied, "");
        t.setGeneralStatsMode(generalStatsMode);
        t.setGamingMode(gamingMode);
        t.setReadingMode(readingMode);
        t.setHobbyMode(hobbyMode);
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
        for (LearningCategory cat : categories) copied.add(cat.copyWithData());
        LearningExcelTable t = new LearningExcelTable(copied, comment);
        t.setGeneralStatsMode(generalStatsMode);
        t.setGamingMode(gamingMode);
        t.setReadingMode(readingMode);
        t.setHobbyMode(hobbyMode);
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
            obj.put("gamingMode", gamingMode);
            obj.put("readingMode", readingMode);
            obj.put("hobbyMode", hobbyMode);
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
            for (LearningCategory cat : categories) arr.put(cat.toJsonObject());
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
        table.setGamingMode(obj.optBoolean("gamingMode", false));
        table.setReadingMode(obj.optBoolean("readingMode", false));
        table.setHobbyMode(obj.optBoolean("hobbyMode", false));

        if (obj.has("topBannerText") && !obj.isNull("topBannerText")) {
            String banner = obj.optString("topBannerText", table.getTopBannerText());
            banner = banner.replaceAll("-{4,}", "").replaceAll("\\s{2,}", " ").trim();
            table.setTopBannerText(banner);
        }
        if (obj.has("topDateOverride") && !obj.isNull("topDateOverride")) {
            String dateOv = obj.optString("topDateOverride", "");
            dateOv = dateOv.replaceAll("-{4,}", "").trim();
            table.setTopDateOverride(dateOv);
        }
        if (obj.has("topTotalLabel") && !obj.isNull("topTotalLabel")) table.setTopTotalLabel(obj.optString("topTotalLabel", DEFAULT_TOP_TOTAL_LABEL));
        if (obj.has("topTotalTarget") && !obj.isNull("topTotalTarget")) table.setTopTotalTarget(obj.optString("topTotalTarget", table.getTopTotalTarget()));
        if (obj.has("sumaLabel") && !obj.isNull("sumaLabel")) table.setSumaLabel(obj.optString("sumaLabel", DEFAULT_SUMA_LABEL));
        if (obj.has("komentarzLabel") && !obj.isNull("komentarzLabel")) table.setKomentarzLabel(obj.optString("komentarzLabel", DEFAULT_KOMENTARZ_LABEL));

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

        if (obj.has("czasNaukiLabel") && !obj.isNull("czasNaukiLabel")) table.setCzasNaukiLabel(obj.optString("czasNaukiLabel"));
        if (obj.has("czasHobbyLabel") && !obj.isNull("czasHobbyLabel")) table.setCzasHobbyLabel(obj.optString("czasHobbyLabel"));
        if (obj.has("czytanieStronLabel") && !obj.isNull("czytanieStronLabel")) table.setCzytanieStronLabel(obj.optString("czytanieStronLabel"));
        if (obj.has("czasGraniaLabel") && !obj.isNull("czasGraniaLabel")) table.setCzasGraniaLabel(obj.optString("czasGraniaLabel"));
        if (obj.has("naukaGranieLabel") && !obj.isNull("naukaGranieLabel")) table.setNaukaGranieLabel(obj.optString("naukaGranieLabel"));
        if (obj.has("roznicaLabel") && !obj.isNull("roznicaLabel")) table.setRoznicaLabel(obj.optString("roznicaLabel"));
        if (obj.has("naukaSectionLabel") && !obj.isNull("naukaSectionLabel")) table.setNaukaSectionLabel(obj.optString("naukaSectionLabel"));
        return table;
    }
}
'@

Write-Host ""
Write-Host "Part 1 complete! Reply 'next' for Part 2 (Adapter, Activity, and Unit Tests)." -ForegroundColor Cyan

# ------------------------------------------------------------------------------
# MERGED PART 2 (from response part 2.txt)
# ------------------------------------------------------------------------------
# ==============================================================================
# upgrade_hobby_part2.ps1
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

        if ($inLineComment) { if ($ch -eq "`n") { $inLineComment = $false }; continue }
        if ($inBlockComment) { if ($ch -eq '*' -and $nextCh -eq '/') { $inBlockComment = $false; $i++ }; continue }
        if ($escaped) { $escaped = $false; continue }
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
            if ($depth -eq 0) { $endIdx = $i; break }
        }
    }
    if ($endIdx -lt 0) { throw "Could not find closing brace for [$Label]" }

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

$HobbyStorPath = Join-MultiPath $AppRoot @("src", "main", "java", "com", "lukaszjag", "diet_tracker_android", "tools", "daily_stats_tools", "hobby", "HobbyStorage.java")
if (-not (Test-Path $HobbyStorPath)) {
    throw "HobbyStorage.java not found. Please run upgrade_hobby_part1.ps1 first."
}

$GuiPkgDir   = Join-MultiPath $AppRoot @("src", "main", "java", "com", "lukaszjag", "diet_tracker_android", "gui", "daily_stats")
$TestDir     = Join-MultiPath $AppRoot @("src", "test", "java", "com", "lukaszjag", "diet_tracker_android")
$AdapterPath = Join-Path $GuiPkgDir "LearningExcelAdapter.java"
$ActPath     = Join-Path $GuiPkgDir "DailyStatsActivity.java"
$TestPath    = Join-Path $TestDir "DailyStatsToolsTest.java"

Write-Host "Using App Root: $AppRoot" -ForegroundColor Cyan

$Timestamp = Get-Date -Format "yyyyMMdd_HHmmss"
$BackupDir = Join-MultiPath $ScriptDir @("backups", "hobby_part2_$Timestamp")
New-Item -ItemType Directory -Path $BackupDir -Force | Out-Null
foreach ($f in @($AdapterPath, $ActPath, $TestPath)) {
    Backup-IfExists -SourceFile $f -AppRoot $AppRoot -BackupRoot $BackupDir
}
Write-Host "[BACKUP] Created backup at $BackupDir" -ForegroundColor Yellow

# ==============================================================================
# 1. Patch LearningExcelAdapter.java for hobbyMode
# ==============================================================================
$adContent = ([System.IO.File]::ReadAllText($AdapterPath, $Utf8NoBom)).Replace("`r`n", "`n")

if ($adContent -notmatch 'TYPE_HOBBY_EMPTY_HINT') {
    $adContent = [System.Text.RegularExpressions.Regex]::Replace(
        $adContent,
        '(TYPE_READING_EMPTY_HINT\s*=\s*24\s*;)',
        { param($m) $m.Groups[1].Value + "`n    private static final int TYPE_HOBBY_EMPTY_HINT = 25;" }
    )
}
if ($adContent -notmatch 'onHobbyAddClicked') {
    $adContent = [System.Text.RegularExpressions.Regex]::Replace(
        $adContent,
        '(void\s+onReadingAddBookClicked\s*\(\s*\)\s*;)',
        { param($m) $m.Groups[1].Value + "`n        void onHobbyAddClicked();" }
    )
}

$adContent = Replace-JavaMethod -SourceText $adContent -Label "Adapter rebuildDisplayRows" `
    -SignaturePattern '(?m)^[ \t]*public\s+void\s+rebuildDisplayRows\s*\(\s*\)\s*\{' -NewMethodCode @'
    public void rebuildDisplayRows() {
        displayRows.clear();
        boolean isExcel = (uiStyleMode == DailyStatsStorage.STYLE_EXCEL_COLORS);

        if (table.isGeneralStatsMode()) {
            if (!isExcel) displayRows.add(new DisplayRow(TYPE_DARK_TOP_BANNER, null, null));
            displayRows.add(new DisplayRow(TYPE_DARK_TOP_DATE, null, null));
            displayRows.add(new DisplayRow(TYPE_GENERAL_TIME_SUMMARY, null, null));
            displayRows.add(new DisplayRow(TYPE_GENERAL_NAUKA_GRANIE, null, null));

            boolean emittedNaukaHeader = false;
            for (LearningCategory cat : table.getCategories()) {
                if (cat.getNumber() > 0 && !emittedNaukaHeader) {
                    emittedNaukaHeader = true;
                    displayRows.add(new DisplayRow(TYPE_GENERAL_NAUKA_SECTION_HEADER, null, null));
                }
                displayRows.add(new DisplayRow(isExcel ? TYPE_EXCEL_CATEGORY_HEADER : TYPE_DARK_CATEGORY_HEADER, cat, null));
                if (!cat.isCollapsed()) {
                    for (LearningSubcategory sub : cat.getSubcategories()) {
                        displayRows.add(new DisplayRow(isExcel ? TYPE_EXCEL_SUBCATEGORY_CARD : TYPE_DARK_SUBCATEGORY, cat, sub));
                    }
                }
            }
            displayRows.add(new DisplayRow(isExcel ? TYPE_EXCEL_FOOTER_SUMA : TYPE_DARK_FOOTER_SUMA, null, null));
            displayRows.add(new DisplayRow(isExcel ? TYPE_EXCEL_FOOTER_KOMENTARZ : TYPE_DARK_FOOTER_KOMENTARZ, null, null));
        } else if (table.isGamingMode() || table.isReadingMode() || table.isHobbyMode()) {
            if (!isExcel) displayRows.add(new DisplayRow(TYPE_DARK_TOP_BANNER, null, null));
            displayRows.add(new DisplayRow(TYPE_DARK_TOP_DATE, null, null));
            displayRows.add(new DisplayRow(TYPE_DARK_TOP_TOTAL, null, null));

            boolean anyItems = false;
            for (LearningCategory cat : table.getCategories()) {
                if (isExcel && !table.isHobbyMode()) {
                    displayRows.add(new DisplayRow(TYPE_EXCEL_CATEGORY_HEADER, cat, null));
                }
                if (!cat.isCollapsed() || !isExcel || table.isHobbyMode()) {
                    for (LearningSubcategory sub : cat.getSubcategories()) {
                        anyItems = true;
                        displayRows.add(new DisplayRow(isExcel ? TYPE_EXCEL_SUBCATEGORY_CARD : TYPE_DARK_SUBCATEGORY, cat, sub));
                    }
                }
            }
            if (!anyItems) {
                int hintType = table.isReadingMode() ? TYPE_READING_EMPTY_HINT
                        : (table.isHobbyMode() ? TYPE_HOBBY_EMPTY_HINT : TYPE_GAMING_EMPTY_HINT);
                displayRows.add(new DisplayRow(hintType, null, null));
            }
            displayRows.add(new DisplayRow(isExcel ? TYPE_EXCEL_FOOTER_SUMA : TYPE_DARK_FOOTER_SUMA, null, null));
            displayRows.add(new DisplayRow(isExcel ? TYPE_EXCEL_FOOTER_KOMENTARZ : TYPE_DARK_FOOTER_KOMENTARZ, null, null));
        } else if (isExcel) {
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
'@

$adContent = Replace-JavaMethod -SourceText $adContent -Label "Adapter bindDarkSimpleRow" `
    -SignaturePattern '(?m)^[ \t]*private\s+void\s+bindDarkSimpleRow\s*\([^)]*\)\s*\{' -NewMethodCode @'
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
            View.OnClickListener editBanner = v -> { if (listener != null) listener.onTopRowEditClicked(TOP_ROW_BANNER); };
            h.itemView.setOnClickListener(editBanner);
            h.btnMenu.setOnClickListener(editBanner);
        } else if (type == TYPE_DARK_TOP_DATE) {
            if (isExcel) {
                h.itemView.setBackgroundColor(Color.parseColor("#FFF9D6"));
                h.tvText.setTextColor(Color.parseColor("#111111"));
                h.btnMenu.setColorFilter(Color.parseColor("#555555"));
            }
            String override = table.getTopDateOverride();
            String full = !override.isEmpty() ? override : DailyStatsTemplateProvider.formatSqlDateToShort(currentSqlDate);
            Matcher m = SHORT_DATE_PATTERN.matcher(full);
            if (m.find() && !isExcel) {
                SpannableString span = new SpannableString(full);
                span.setSpan(new ForegroundColorSpan(accentColor), m.start(1), m.end(1), Spanned.SPAN_EXCLUSIVE_EXCLUSIVE);
                h.tvText.setText(span);
            } else {
                h.tvText.setText(full);
            }
            View.OnClickListener editDate = v -> { if (listener != null) listener.onTopRowEditClicked(TOP_ROW_DATE); };
            h.itemView.setOnClickListener(editDate);
            h.btnMenu.setOnClickListener(editDate);
        } else if (type == TYPE_GAMING_EMPTY_HINT) {
            h.btnMenu.setVisibility(View.GONE);
            h.tvText.setText("No games added yet {{u2014}} tap here or \"+ Add Game\" to add a game (e.g. 1. CS2 -> /x')");
            h.tvText.setTextColor(accentColor);
            h.itemView.setOnClickListener(v -> { if (listener != null) listener.onGamingAddGameClicked(); });
        } else if (type == TYPE_READING_EMPTY_HINT) {
            h.btnMenu.setVisibility(View.GONE);
            h.tvText.setText("No books added yet {{u2014}} tap here or \"+ Add Book\" to add a book");
            h.tvText.setTextColor(accentColor);
            h.itemView.setOnClickListener(v -> { if (listener != null) listener.onReadingAddBookClicked(); });
        } else if (type == TYPE_HOBBY_EMPTY_HINT) {
            h.btnMenu.setVisibility(View.GONE);
            h.tvText.setText("No hobbies added yet {{u2014}} tap here or \"+ Add Hobby\" to add one");
            h.tvText.setTextColor(accentColor);
            h.itemView.setOnClickListener(v -> { if (listener != null) listener.onHobbyAddClicked(); });
        } else if (type == TYPE_DARK_TOP_TOTAL) {
            if (isExcel) {
                h.itemView.setBackgroundColor(Color.parseColor("#FFF9D6"));
                h.tvText.setTextColor(Color.parseColor("#111111"));
                h.btnMenu.setColorFilter(Color.parseColor("#555555"));
            }
            boolean isReading = table.isReadingMode();
            int totalVal = isReading ? table.getTotalPages() : table.getTotalMinutes();
            String valStr = isReading
                    ? table.getFormattedPagesExpression()
                    : ((table.isGamingMode() || table.isHobbyMode())
                        ? table.getFormattedTimeExpression()
                        : (totalVal > 0 ? StatsDurationParser.formatMinutes(totalVal) : ""));
            String tgt = table.getTopTotalTarget();
            String full = table.getTopTotalLabel() + "\n-> " + valStr + (tgt.isEmpty() ? "" : "/" + tgt);

            if (totalVal > 0) {
                SpannableString span = new SpannableString(full);
                int idx = full.indexOf(valStr);
                if (idx >= 0) {
                    int spanColor = isExcel ? Color.parseColor("#0D520D") : accentColor;
                    span.setSpan(new ForegroundColorSpan(spanColor), idx, idx + valStr.length(), Spanned.SPAN_EXCLUSIVE_EXCLUSIVE);
                }
                h.tvText.setText(span);
            } else {
                h.tvText.setText(full);
            }
            h.itemView.setOnClickListener(v -> { if (listener != null) listener.onSumaClicked(); });
            h.btnMenu.setOnClickListener(v -> { if (listener != null) listener.onTopRowEditClicked(TOP_ROW_TOTAL); });
            h.itemView.setOnLongClickListener(v -> { if (listener != null) listener.onTopRowEditClicked(TOP_ROW_TOTAL); return true; });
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
                if (idx >= 0) span.setSpan(new ForegroundColorSpan(accentColor), idx, idx + tStr.length(), Spanned.SPAN_EXCLUSIVE_EXCLUSIVE);
            }
            h.tvText.setText(span);
            View.OnClickListener editLabel = v -> { if (listener != null) listener.onGeneralNaukaSectionLabelEditClicked(); };
            h.itemView.setOnClickListener(editLabel);
            h.btnMenu.setOnClickListener(editLabel);
        } else if (type == TYPE_DARK_CATEGORY_HEADER) {
            LearningCategory cat = row.category;
            String baseLine = (table.isGeneralStatsMode() && cat.getNumber() == 0)
                    ? cat.getName() + "\n- - -> " + table.getOgolneCheckedCount() + "/" + table.getOgolneTotalCount()
                    : cat.getDarkDisplayText();
            String collapseTag = cat.isCollapsed() ? " [+]" : "";
            int catMins = cat.getTotalMinutes();
            String catTimeSuffix = catMins > 0 ? "  (" + StatsDurationParser.formatMinutes(catMins) + ")" : "";
            String full = baseLine + catTimeSuffix + collapseTag;

            if (catMins > 0) {
                SpannableString span = new SpannableString(full);
                String tStr = StatsDurationParser.formatMinutes(catMins);
                int idx = full.lastIndexOf(tStr);
                if (idx >= 0) span.setSpan(new ForegroundColorSpan(accentColor), idx, idx + tStr.length(), Spanned.SPAN_EXCLUSIVE_EXCLUSIVE);
                h.tvText.setText(span);
            } else {
                h.tvText.setText(full);
            }
            h.itemView.setOnClickListener(v -> { if (listener != null) listener.onToggleCategoryCollapse(cat); });
            h.itemView.setOnLongClickListener(v -> { if (listener != null) listener.onCategoryMenuClicked(h.btnMenu, cat); return true; });
            h.btnMenu.setOnClickListener(v -> { if (listener != null) listener.onCategoryMenuClicked(v, cat); });
        } else if (type == TYPE_DARK_FOOTER_SUMA) {
            boolean isReading = table.isReadingMode();
            int mins = table.isGeneralStatsMode() ? table.getNaukaSubcategoriesMinutes() : table.getTotalMinutes();
            int pages = table.getTotalPages();
            String tgt = table.getTopTotalTarget();
            String valStr;
            if (isReading) {
                String pExpr = pages > 0 ? table.getFormattedPagesExpression() : "0";
                valStr = pExpr + (tgt.isEmpty() ? "" : "/" + tgt) + " str.";
            } else {
                String expr = ((table.isGamingMode() || table.isHobbyMode()) && mins > 0)
                        ? table.getFormattedTimeExpression()
                        : (mins > 0 ? StatsDurationParser.formatMinutes(mins) : "0'");
                valStr = expr + (tgt.isEmpty() ? "" : "/" + tgt);
                if (pages > 0) valStr += "  (" + pages + " str.)";
            }
            String label = table.getSumaLabel();
            String full = (label.endsWith(":") ? label : label + ":") + "\n-> " + valStr;
            SpannableString span = new SpannableString(full);
            int idx = full.indexOf(valStr);
            if (idx >= 0 && (mins > 0 || (isReading && pages > 0))) {
                span.setSpan(new ForegroundColorSpan(accentColor), idx, idx + valStr.length(), Spanned.SPAN_EXCLUSIVE_EXCLUSIVE);
            }
            h.tvText.setText(span);
            h.itemView.setOnClickListener(v -> { if (listener != null) listener.onSumaClicked(); });
            h.btnMenu.setOnClickListener(v -> { if (listener != null) listener.onSumaEditClicked(); });
        } else if (type == TYPE_DARK_FOOTER_KOMENTARZ) {
            String comment = table.getComment() != null ? table.getComment().trim() : "";
            String valStr = comment.isEmpty() ? "(tap to add comment...)" : comment;
            String label = table.getKomentarzLabel();
            h.tvText.setText((label.endsWith(":") ? label : label + ":") + "\n-> " + valStr);
            View.OnClickListener openComment = v -> { if (listener != null) listener.onKomentarzClicked(); };
            h.itemView.setOnClickListener(openComment);
            h.btnMenu.setOnClickListener(openComment);
        }
    }
'@

$adContent = Replace-JavaMethod -SourceText $adContent -Label "Adapter bindDarkSubcategory" `
    -SignaturePattern '(?m)^[ \t]*private\s+void\s+bindDarkSubcategory\s*\([^)]*\)\s*\{' -NewMethodCode @'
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

        String suffix = (table.isGamingMode() || table.isReadingMode()) ? "" : ":";
        String subTitle;
        if (sub.getName().trim().isEmpty()) subTitle = sub.getNumber();
        else if (sub.getNumber().trim().isEmpty()) subTitle = sub.getName() + suffix;
        else subTitle = sub.getNumber() + ". " + sub.getName() + suffix;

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

        View.OnClickListener openActions = v -> { if (listener != null) listener.onSubcategoryLongPressed(cat, sub); };
        h.tvTitle.setOnClickListener(openActions);
        h.tvTitle.setOnLongClickListener(v -> { if (listener != null) listener.onSubcategoryLongPressed(cat, sub); return true; });
        h.btnMenu.setOnClickListener(openActions);
        h.tvCheck.setOnClickListener(v -> { if (listener != null) listener.onSubcategoryCheckToggled(cat, sub); });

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
                if (sub.isChecked()) tvAct.setPaintFlags(tvAct.getPaintFlags() | Paint.STRIKE_THRU_TEXT_FLAG);
                tvAct.setPadding(0, i == 0 ? dpToPx(ctx, 2) : padTopAct, 0, dpToPx(ctx, 2));
                tvAct.setBackgroundResource(outVal.resourceId);
                tvAct.setOnClickListener(v -> { if (listener != null) listener.onActivityEditClicked(cat, sub, act); });
                tvAct.setOnLongClickListener(v -> { if (listener != null) listener.onActivityEditClicked(cat, sub, act); return true; });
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
                tvLine.setText("-> " + metric.getDisplayText());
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
                tvLine.setLayoutParams(new LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f));
                mRow.addView(tvLine);

                TextView tvCue = new TextView(ctx);
                tvCue.setText(met ? "{{u2713}}" : "+");
                tvCue.setTextSize(TypedValue.COMPLEX_UNIT_SP, 12.5f);
                tvCue.setTypeface(null, Typeface.BOLD);
                tvCue.setTextColor(met ? accentColor : plusColor);
                tvCue.setPadding(dpToPx(ctx, 8), 0, dpToPx(ctx, 4), 0);
                mRow.addView(tvCue);

                mRow.setOnClickListener(v -> { if (listener != null) listener.onMetricClicked(cat, sub, act, metric); });
                h.llActivities.addView(mRow);
            }
        }

        int subMins = sub.getTotalMinutes();
        int subPages = sub.getTotalPages();
        boolean showOgolne = (subMins > 0 || subPages > 0)
                && !table.isGamingMode()
                && !table.isReadingMode()
                && (table.isHobbyMode() || !table.isGeneralStatsMode() || acts.size() > 1);
        if (showOgolne) {
            String ogLabel = sub.getOgolneLabel();
            StringBuilder sb = new StringBuilder(ogLabel.endsWith(":") ? ogLabel : ogLabel + ":");
            if (subPages > 0) sb.append("\n-> ").append(subPages).append(" str.");
            if (subMins > 0) sb.append("\n-> ").append(StatsDurationParser.formatMinutes(subMins)).append("/20'");
            h.tvSummary.setText(sb.toString());
            h.tvSummary.setTextColor(sub.isChecked() ? dimmedChecked : accentColor);
            h.tvSummary.setVisibility(View.VISIBLE);
            h.tvSummary.setOnClickListener(v -> { if (listener != null) listener.onSubcategoryOgolneEditClicked(cat, sub); });
        } else {
            h.tvSummary.setVisibility(View.GONE);
            h.tvSummary.setOnClickListener(null);
        }
    }
'@

$adContent = Replace-JavaMethod -SourceText $adContent -Label "Adapter bindExcelFooter" `
    -SignaturePattern '(?m)^[ \t]*private\s+void\s+bindExcelFooter\s*\([^)]*\)\s*\{' -NewMethodCode @'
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
            if (table.isReadingMode()) {
                sb.append(totalPages > 0 ? table.getFormattedPagesExpression() : "0");
                if (!tgt.isEmpty()) sb.append(" / ").append(tgt);
                sb.append(" str.");
            } else {
                String expr = ((table.isGamingMode() || table.isHobbyMode()) && totalMins > 0)
                        ? table.getFormattedTimeExpression()
                        : (totalMins > 0 ? StatsDurationParser.formatMinutes(totalMins) : "0'");
                sb.append(expr);
                if (!tgt.isEmpty()) sb.append(" / ").append(tgt);
                if (totalPages > 0) sb.append("  (").append(totalPages).append(" str.)");
            }
            h.tvValue.setText(sb.toString());
            h.itemView.setOnClickListener(v -> { if (listener != null) listener.onSumaClicked(); });
            h.itemView.setOnLongClickListener(v -> { if (listener != null) listener.onSumaEditClicked(); return true; });
        } else {
            h.tvLabel.setText(table.getKomentarzLabel());
            String c = table.getComment() != null ? table.getComment().trim() : "";
            h.tvValue.setText(c.isEmpty() ? "(Tap to add comment...)" : c);
            h.itemView.setOnClickListener(v -> { if (listener != null) listener.onKomentarzClicked(); });
        }
    }
'@

[System.IO.File]::WriteAllText($AdapterPath, $adContent.Replace("`n", "`r`n"), $Utf8NoBom)
Write-Host "[PATCH] Updated LearningExcelAdapter.java" -ForegroundColor Green

# ==============================================================================
# 2. Patch DailyStatsActivity.java for Hobby (all 5 sections now structured!)
# ==============================================================================
$actContent = ([System.IO.File]::ReadAllText($ActPath, $Utf8NoBom)).Replace("`r`n", "`n")

if ($actContent -notmatch 'HobbyStorage') {
    $actContent = [System.Text.RegularExpressions.Regex]::Replace(
        $actContent,
        '(import\s+com\.lukaszjag\.diet_tracker_android\.tools\.daily_stats_tools\.general\.GeneralStatsSyncHelper;)',
        { param($m) $m.Groups[1].Value + "`nimport com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.hobby.HobbyStorage;" }
    )
}
if ($actContent -notmatch 'private\s+LearningExcelAdapter\s+hobbyAdapter;') {
    $actContent = [System.Text.RegularExpressions.Regex]::Replace(
        $actContent,
        '(private\s+LearningExcelAdapter\s+gamingAdapter;)',
        { param($m) $m.Groups[1].Value + "`n    private LearningExcelAdapter hobbyAdapter;" }
    )
}
if ($actContent -notmatch 'private\s+LearningExcelTable\s+currentHobbyTable') {
    $actContent = [System.Text.RegularExpressions.Regex]::Replace(
        $actContent,
        '(private\s+LearningExcelTable\s+currentGamingTable\s*=\s*new\s+LearningExcelTable\(\)\s*;)',
        { param($m) $m.Groups[1].Value + "`n    private LearningExcelTable currentHobbyTable = new LearningExcelTable();" }
    )
}

$actContent = Replace-JavaMethod -SourceText $actContent -Label "Activity isStructuredSection" `
    -SignaturePattern '(?m)^[ \t]*private\s+boolean\s+isStructuredSection\s*\(\s*\)\s*\{' -NewMethodCode @'
    private boolean isStructuredSection() {
        return true;
    }
'@

$actContent = Replace-JavaMethod -SourceText $actContent -Label "Activity getActiveTable" `
    -SignaturePattern '(?m)^[ \t]*private\s+LearningExcelTable\s+getActiveTable\s*\(\s*\)\s*\{' -NewMethodCode @'
    private LearningExcelTable getActiveTable() {
        if (activeSection == DailyStatSection.GENERAL_STATS) return currentGeneralTable;
        if (activeSection == DailyStatSection.READING_BOOKS) return currentReadingTable;
        if (activeSection == DailyStatSection.HOBBY) return currentHobbyTable;
        if (activeSection == DailyStatSection.GAMING) return currentGamingTable;
        return currentLearningTable;
    }
'@

$actContent = Replace-JavaMethod -SourceText $actContent -Label "Activity getActiveStructuredAdapter" `
    -SignaturePattern '(?m)^[ \t]*private\s+LearningExcelAdapter\s+getActiveStructuredAdapter\s*\(\s*\)\s*\{' -NewMethodCode @'
    private LearningExcelAdapter getActiveStructuredAdapter() {
        if (activeSection == DailyStatSection.GENERAL_STATS) return generalAdapter;
        if (activeSection == DailyStatSection.READING_BOOKS) return readingAdapter;
        if (activeSection == DailyStatSection.HOBBY) return hobbyAdapter;
        if (activeSection == DailyStatSection.GAMING) return gamingAdapter;
        return learningAdapter;
    }
'@

if ($actContent -notmatch 'hobbyAdapter\s*=\s*new\s+LearningExcelAdapter\(\)\s*;') {
    $actContent = [System.Text.RegularExpressions.Regex]::Replace(
        $actContent,
        '(gamingAdapter\s*=\s*new\s+LearningExcelAdapter\(\)\s*;)',
        { param($m) $m.Groups[1].Value + "`n        hobbyAdapter = new LearningExcelAdapter();" }
    )
}

$actContent = Replace-JavaMethod -SourceText $actContent -Label "Activity setupListeners" `
    -SignaturePattern '(?m)^[ \t]*private\s+void\s+setupListeners\s*\(\s*\)\s*\{' -NewMethodCode @'
    private void setupListeners() {
        btnBack.setOnClickListener(v -> finish());
        btnAddItem.setOnClickListener(v -> {
            if (activeSection == DailyStatSection.GAMING) showAddGameDialog();
            else if (activeSection == DailyStatSection.READING_BOOKS) showAddBookDialog();
            else if (activeSection == DailyStatSection.HOBBY) showHobbyAddChooserDialog();
            else showStructuredAddChooserDialog();
        });
        btnMenu.setOnClickListener(this::showToolbarPopupMenu);

        btnPrevDay.setOnClickListener(v -> shiftDate(-1));
        btnNextDay.setOnClickListener(v -> shiftDate(1));
        btnToday.setOnClickListener(v -> { currentSqlDate = MyDate.getCurrentDayInSQLFormat(); loadActiveSection(); });
        tvDateDisplay.setOnClickListener(v -> openDatePicker());

        for (Map.Entry<DailyStatSection, Button> entry : sectionButtons.entrySet()) {
            DailyStatSection section = entry.getKey();
            entry.getValue().setOnClickListener(v -> {
                if (activeSection != section) { activeSection = section; loadActiveSection(); }
            });
        }

        btnSecondaryAction.setOnClickListener(v -> toggleCollapseAllCategories());
        btnQuickAction.setOnClickListener(v -> {
            if (activeSection == DailyStatSection.GENERAL_STATS) showSyncGeneralStatsDialog();
            else if (activeSection == DailyStatSection.LEARNING) toggleCollapseAllCategories();
            else if (activeSection == DailyStatSection.READING_BOOKS) showAddBookDialog();
            else if (activeSection == DailyStatSection.HOBBY) showAddHobbyDialog();
            else if (activeSection == DailyStatSection.GAMING) showAddGameDialog();
        });

        LearningExcelAdapter.OnExcelInteractionListener structuredListener = new LearningExcelAdapter.OnExcelInteractionListener() {
            @Override public void onToggleCategoryCollapse(LearningCategory category) {
                category.setCollapsed(!category.isCollapsed());
                getActiveStructuredAdapter().rebuildDisplayRows();
                updateHeaderAndSectionButtons();
            }
            @Override public void onCategoryMenuClicked(View anchor, LearningCategory category) { showCategoryActionsDialog(category); }
            @Override public void onTopRowEditClicked(int topRowKind) { showEditTopRowDialog(topRowKind); }
            @Override public void onMetricClicked(LearningCategory category, LearningSubcategory subcategory,
                                        LearningActivityRow activity, LearningMetric metric) {
                String path = (category.getName().isEmpty() ? activeSection.getDisplayName() : category.getName())
                        + " > " + subcategory.getNumber()
                        + (subcategory.getName().isEmpty() ? "" : ". " + subcategory.getName())
                        + (activity.getName().isEmpty() ? "" : " > " + activity.getName());
                showAddMetricDialog(path, metric);
            }
            @Override public void onGeneralSummaryMetricClicked(String label, LearningMetric metric) { showAddMetricDialog("General stats > " + label, metric); }
            @Override public void onGeneralSummaryLabelsEditClicked() { showEditGeneralSummaryLabelsDialog(); }
            @Override public void onGeneralNaukaGranieEditClicked() { showEditNaukaGranieLabelsDialog(); }
            @Override public void onGeneralNaukaSectionLabelEditClicked() { showEditNaukaSectionLabelDialog(); }
            @Override public void onActivityEditClicked(LearningCategory category, LearningSubcategory subcategory, LearningActivityRow activity) {
                showEditActivityDialog(category, subcategory, activity);
            }
            @Override public void onSubcategoryLongPressed(LearningCategory category, LearningSubcategory subcategory) {
                if (activeSection == DailyStatSection.GAMING) showGamingActionsDialog(category, subcategory);
                else if (activeSection == DailyStatSection.READING_BOOKS) showReadingBookActionsDialog(category, subcategory);
                else if (activeSection == DailyStatSection.HOBBY) showHobbyActionsDialog(category, subcategory);
                else showSubcategoryActionsDialog(category, subcategory);
            }
            @Override public void onSubcategoryCheckToggled(LearningCategory category, LearningSubcategory subcategory) {
                subcategory.setChecked(!subcategory.isChecked());
                onStructuredTableMutated();
            }
            @Override public void onSubcategoryOgolneEditClicked(LearningCategory category, LearningSubcategory subcategory) { showEditOgolneLabelDialog(subcategory); }
            @Override public void onSumaClicked() { showSumaBreakdownDialog(); }
            @Override public void onSumaEditClicked() { showEditSumaLabelDialog(); }
            @Override public void onKomentarzClicked() { showEditCommentDialog(); }
            @Override public void onGamingAddGameClicked() { showAddGameDialog(); }
            @Override public void onReadingAddBookClicked() { showAddBookDialog(); }
            @Override public void onHobbyAddClicked() { showAddHobbyDialog(); }
        };

        generalAdapter.setListener(structuredListener);
        learningAdapter.setListener(structuredListener);
        readingAdapter.setListener(structuredListener);
        hobbyAdapter.setListener(structuredListener);
        gamingAdapter.setListener(structuredListener);
    }
'@

$actContent = Replace-JavaMethod -SourceText $actContent -Label "Activity loadActiveSection" `
    -SignaturePattern '(?m)^[ \t]*private\s+void\s+loadActiveSection\s*\(\s*\)\s*\{' -NewMethodCode @'
    private void loadActiveSection() {
        recyclerView.setVisibility(View.GONE);
        structuredRecyclerView.setVisibility(View.VISIBLE);

        if (activeSection == DailyStatSection.GENERAL_STATS) {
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
            if (HobbyStorage.hasSavedDay(this, currentSqlDate)) {
                LearningExcelTable ht = HobbyStorage.loadTable(this, currentSqlDate);
                if (ht.getTotalMinutes() > 0) {
                    GeneralStatsSyncHelper.syncHobbyIntoGeneralStats(ht, currentGeneralTable);
                    updated = true;
                }
            } else if (currentGeneralTable.getCzasHobbyMetric().hasLoggedData()) {
                GeneralStatsSyncHelper.syncSummaryHobbyToOgolne(currentGeneralTable);
                updated = true;
            }
            if (GamingStorage.hasSavedDay(this, currentSqlDate)
                    && !currentGeneralTable.getCzasGraniaMetric().hasLoggedData()) {
                GeneralStatsSyncHelper.syncGamingIntoGeneralStats(
                        GamingStorage.loadTable(this, currentSqlDate), currentGeneralTable);
                updated = true;
            }
            if (updated) GeneralStatsStorage.saveTable(this, currentSqlDate, currentGeneralTable);
            structuredRecyclerView.setAdapter(generalAdapter);
            generalAdapter.setTable(currentGeneralTable, currentSqlDate);
        } else if (activeSection == DailyStatSection.LEARNING) {
            currentLearningTable = LearningExcelStorage.loadTable(this, currentSqlDate);
            structuredRecyclerView.setAdapter(learningAdapter);
            learningAdapter.setTable(currentLearningTable, currentSqlDate);
        } else if (activeSection == DailyStatSection.READING_BOOKS) {
            currentReadingTable = ReadingBooksStorage.loadTable(this, currentSqlDate);
            structuredRecyclerView.setAdapter(readingAdapter);
            readingAdapter.setTable(currentReadingTable, currentSqlDate);
        } else if (activeSection == DailyStatSection.HOBBY) {
            currentHobbyTable = HobbyStorage.loadTable(this, currentSqlDate);
            structuredRecyclerView.setAdapter(hobbyAdapter);
            hobbyAdapter.setTable(currentHobbyTable, currentSqlDate);
        } else {
            currentGamingTable = GamingStorage.loadTable(this, currentSqlDate);
            structuredRecyclerView.setAdapter(gamingAdapter);
            gamingAdapter.setTable(currentGamingTable, currentSqlDate);
        }
        updateHeaderAndSectionButtons();
    }
'@

$actContent = Replace-JavaMethod -SourceText $actContent -Label "Activity onStructuredTableMutated" `
    -SignaturePattern '(?m)^[ \t]*private\s+void\s+onStructuredTableMutated\s*\(\s*\)\s*\{' -NewMethodCode @'
    private void onStructuredTableMutated() {
        if (activeSection == DailyStatSection.GENERAL_STATS) {
            GeneralStatsStorage.saveTable(this, currentSqlDate, currentGeneralTable);
            generalAdapter.rebuildDisplayRows();
        } else if (activeSection == DailyStatSection.READING_BOOKS) {
            ReadingBooksStorage.saveTable(this, currentSqlDate, currentReadingTable);
            readingAdapter.rebuildDisplayRows();
            syncReadingIntoGeneralStatsForCurrentDate();
        } else if (activeSection == DailyStatSection.HOBBY) {
            HobbyStorage.saveTable(this, currentSqlDate, currentHobbyTable);
            hobbyAdapter.rebuildDisplayRows();
            syncHobbyIntoGeneralStatsForCurrentDate();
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
'@

if ($actContent -notmatch 'syncHobbyIntoGeneralStatsForCurrentDate') {
    $actContent = [System.Text.RegularExpressions.Regex]::Replace(
        $actContent,
        '(private\s+void\s+syncReadingIntoGeneralStatsForCurrentDate\s*\(\s*\)\s*\{[^}]*\})',
        { param($m) $m.Groups[1].Value + "`n`n    private void syncHobbyIntoGeneralStatsForCurrentDate() {`n        LearningExcelTable genTable = GeneralStatsStorage.loadTable(this, currentSqlDate);`n        GeneralStatsSyncHelper.syncHobbyIntoGeneralStats(currentHobbyTable, genTable);`n        GeneralStatsStorage.saveTable(this, currentSqlDate, genTable);`n        currentGeneralTable = genTable;`n    }" }
    )
}

$actContent = Replace-JavaMethod -SourceText $actContent -Label "Activity updateHeaderAndSectionButtons" `
    -SignaturePattern '(?m)^[ \t]*private\s+void\s+updateHeaderAndSectionButtons\s*\(\s*\)\s*\{' -NewMethodCode @'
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
            int mins = currentGeneralTable.getEffectiveNaukaMinutes();
            String savedTag = GeneralStatsStorage.hasSavedDay(this, currentSqlDate) ? "Saved" : "Template";
            tvSectionStatsInfo.setText(String.format(Locale.getDefault(),
                    "Og{{u00F3}}lne: %d/%d | Nauka: %d/%d | %s (%s)",
                    currentGeneralTable.getOgolneCheckedCount(), currentGeneralTable.getOgolneTotalCount(),
                    currentGeneralTable.getNaukaCheckedCount(), currentGeneralTable.getNaukaTotalCount(),
                    mins > 0 ? StatsDurationParser.formatMinutes(mins) : "0'", savedTag));
            btnSecondaryAction.setVisibility(View.VISIBLE);
            btnSecondaryAction.setText(areAllCategoriesCollapsed(currentGeneralTable) ? "Expand All" : "Collapse All");
            btnQuickAction.setText("Sync Totals");
        } else if (activeSection == DailyStatSection.LEARNING) {
            int totalMins = currentLearningTable.getTotalMinutes();
            int totalPages = currentLearningTable.getTotalPages();
            String savedTag = LearningExcelStorage.hasSavedDay(this, currentSqlDate) ? "Saved" : "Template";
            String tgt = currentLearningTable.getTopTotalTarget();
            StringBuilder info = new StringBuilder();
            info.append("{{u0141}}{{u0105}}czny czas: ").append(totalMins > 0 ? StatsDurationParser.formatMinutes(totalMins) : "0'");
            if (!tgt.isEmpty()) info.append("/").append(tgt);
            if (totalPages > 0) info.append(" | ").append(totalPages).append(" str.");
            info.append(" | Logged: ").append(currentLearningTable.getLoggedMetricCount()).append(" (").append(savedTag).append(")");
            tvSectionStatsInfo.setText(info.toString());
            btnSecondaryAction.setVisibility(View.GONE);
            btnQuickAction.setText(areAllCategoriesCollapsed(currentLearningTable) ? "Expand All" : "Collapse All");
        } else if (activeSection == DailyStatSection.READING_BOOKS) {
            int totalPages = currentReadingTable.getTotalPages();
            String savedTag = ReadingBooksStorage.hasSavedDay(this, currentSqlDate) ? "Saved" : "Template";
            String tgt = currentReadingTable.getTopTotalTarget();
            String expr = totalPages > 0 ? currentReadingTable.getFormattedPagesExpression() : "0";
            tvSectionStatsInfo.setText(String.format(Locale.getDefault(),
                    "Strony: %s%s | Books: %d (%s)", expr, tgt.isEmpty() ? "" : "/" + tgt,
                    currentReadingTable.getTotalSubcategoryCount(), savedTag));
            btnSecondaryAction.setVisibility(View.GONE);
            btnQuickAction.setText("+ Add Book");
        } else if (activeSection == DailyStatSection.HOBBY) {
            int totalMins = currentHobbyTable.getTotalMinutes();
            String savedTag = HobbyStorage.hasSavedDay(this, currentSqlDate) ? "Saved" : "Template";
            String tgt = currentHobbyTable.getTopTotalTarget();
            String expr = totalMins > 0 ? currentHobbyTable.getFormattedTimeExpression() : "0'";
            tvSectionStatsInfo.setText(String.format(Locale.getDefault(),
                    "{{u0141}}{{u0105}}czny czas: %s%s | Hobbies: %d (%s)", expr, tgt.isEmpty() ? "" : "/" + tgt,
                    currentHobbyTable.getTotalSubcategoryCount(), savedTag));
            btnSecondaryAction.setVisibility(View.GONE);
            btnQuickAction.setText("+ Add Hobby");
        } else {
            int totalMins = currentGamingTable.getTotalMinutes();
            String savedTag = GamingStorage.hasSavedDay(this, currentSqlDate) ? "Saved" : "Template";
            String tgt = currentGamingTable.getTopTotalTarget();
            String expr = totalMins > 0 ? currentGamingTable.getFormattedTimeExpression() : "0'";
            tvSectionStatsInfo.setText(String.format(Locale.getDefault(),
                    "{{u0141}}{{u0105}}czny czas: %s%s | Games: %d (%s)", expr, tgt.isEmpty() ? "" : "/" + tgt,
                    currentGamingTable.getTotalSubcategoryCount(), savedTag));
            btnSecondaryAction.setVisibility(View.GONE);
            btnQuickAction.setText("+ Add Game");
        }
        styleSectionTabs();
    }
'@

if ($actContent -notmatch 'hobbyAdapter\.setUiStyleMode') {
    $actContent = [System.Text.RegularExpressions.Regex]::Replace(
        $actContent,
        '(readingAdapter\.setUiStyleMode\s*\(\s*styleMode\s*\)\s*;)',
        { param($m) $m.Groups[1].Value + "`n        hobbyAdapter.setUiStyleMode(styleMode);" }
    )
}

if ($actContent -notmatch 'table\.isHobbyMode\(\)') {
    $actContent = [System.Text.RegularExpressions.Regex]::Replace(
        $actContent,
        '(String defaultBanner\s*=\s*table\.isGamingMode\(\)\s*\?\s*LearningExcelTable\.DEFAULT_GAMING_TOP_BANNER)',
        { param($m) "String defaultBanner = table.isHobbyMode() ? LearningExcelTable.DEFAULT_HOBBY_TOP_BANNER`n                    : (table.isGamingMode() ? LearningExcelTable.DEFAULT_GAMING_TOP_BANNER" }
    )
    $actContent = $actContent.Replace(
        '                    : (table.isGeneralStatsMode() ? LearningExcelTable.DEFAULT_GENERAL_TOP_BANNER : LearningExcelTable.DEFAULT_TOP_BANNER));',
        '                    : (table.isGeneralStatsMode() ? LearningExcelTable.DEFAULT_GENERAL_TOP_BANNER : LearningExcelTable.DEFAULT_TOP_BANNER)));'
    )
}

# Auto-check Hobby topic when >= 20' inside showAddMetricDialog Save handler
if ($actContent -notmatch 'activeSection == DailyStatSection\.HOBBY') {
    $actContent = [System.Text.RegularExpressions.Regex]::Replace(
        $actContent,
        '(GeneralStatsSyncHelper\.syncSummaryHobbyToOgolne\s*\(\s*currentGeneralTable\s*\)\s*;\s*\})',
        { param($m) $m.Groups[1].Value + "`n                    } else if (activeSection == DailyStatSection.HOBBY) {`n                        for (LearningCategory hc : currentHobbyTable.getCategories()) {`n                            for (LearningSubcategory hs : hc.getSubcategories()) {`n                                for (LearningActivityRow ha : hs.getActivities()) {`n                                    if (ha.getMetrics().contains(originalMetric)) {`n                                        hs.setChecked(hs.getTotalMinutes() >= 20);`n                                    }`n                                }`n                            }`n                        }" }
    )
}

$actContent = Replace-JavaMethod -SourceText $actContent -Label "Activity showToolbarPopupMenu" `
    -SignaturePattern '(?m)^[ \t]*private\s+void\s+showToolbarPopupMenu\s*\([^)]*\)\s*\{' -NewMethodCode @'
    private void showToolbarPopupMenu(View anchor) {
        PopupMenu menu = new PopupMenu(this, anchor);
        menu.getMenu().add(0, 1, 0, "Sync General stats from sections");
        menu.getMenu().add(0, 2, 1, "Copy section from previous day");
        if (activeSection == DailyStatSection.GAMING || activeSection == DailyStatSection.READING_BOOKS
                || activeSection == DailyStatSection.HOBBY) {
            menu.getMenu().add(0, 3, 2, "Import ColorNote .txt / Paste");
            menu.getMenu().add(0, 4, 3, "Copy list as ColorNote .txt");
        } else {
            menu.getMenu().add(0, 4, 3, "Copy " + activeSection.getDisplayName() + " as text");
        }
        menu.getMenu().add(0, 5, 4, "Save current as template");
        menu.getMenu().add(0, 6, 5, "Reset day to template");
        menu.getMenu().add(0, 7, 6, "Reset custom template to original");
        menu.getMenu().add(0, 8, 7, "Clear all logged entries");
        menu.getMenu().add(0, 9, 8, "UI Style (Dark / Excel / App Theme)");
        if (activeSection == DailyStatSection.GAMING) menu.getMenu().add(0, 10, 9, "Re-number games (1..N)");
        else if (activeSection == DailyStatSection.READING_BOOKS) menu.getMenu().add(0, 10, 9, "Re-number books (1..N)");
        else if (activeSection == DailyStatSection.HOBBY) menu.getMenu().add(0, 10, 9, "Re-number hobbies (1..N)");

        menu.setOnMenuItemClickListener(item -> {
            switch (item.getItemId()) {
                case 1: showSyncGeneralStatsDialog(); return true;
                case 2: copyFromPreviousDay(); return true;
                case 3: showImportColorNoteDialog(); return true;
                case 4: copySectionToClipboard(); return true;
                case 5: saveCurrentAsTemplate(); return true;
                case 6: confirmResetDay(); return true;
                case 7:
                    if (activeSection == DailyStatSection.GENERAL_STATS) GeneralStatsStorage.resetCustomTemplateToDefault(this);
                    else if (activeSection == DailyStatSection.LEARNING) LearningExcelStorage.resetCustomTemplateToDefault(this);
                    else if (activeSection == DailyStatSection.READING_BOOKS) ReadingBooksStorage.resetCustomTemplateToDefault(this);
                    else if (activeSection == DailyStatSection.HOBBY) HobbyStorage.resetCustomTemplateToDefault(this);
                    else GamingStorage.resetCustomTemplateToDefault(this);
                    Toast.makeText(this, "Custom template cleared; original restored", Toast.LENGTH_SHORT).show();
                    return true;
                case 8: clearOrUncheckSection(); return true;
                case 9: showStylePickerDialog(); return true;
                case 10:
                    if (activeSection == DailyStatSection.READING_BOOKS) renumberBooks();
                    else if (activeSection == DailyStatSection.HOBBY) renumberHobbies();
                    else renumberGames();
                    return true;
                default: return false;
            }
        });
        menu.show();
    }
'@

$actContent = Replace-JavaMethod -SourceText $actContent -Label "Activity copyFromPreviousDay" `
    -SignaturePattern '(?m)^[ \t]*private\s+void\s+copyFromPreviousDay\s*\(\s*\)\s*\{' -NewMethodCode @'
    private void copyFromPreviousDay() {
        String prevDate = MyDate.getPreviousDayDateSQLFriendlyFormat(currentSqlDate);
        if (activeSection == DailyStatSection.GENERAL_STATS) {
            if (!GeneralStatsStorage.hasSavedDay(this, prevDate)) { Toast.makeText(this, "No saved General stats on " + prevDate, Toast.LENGTH_SHORT).show(); return; }
            currentGeneralTable = GeneralStatsStorage.loadTable(this, prevDate).copyWithData();
            currentGeneralTable.setTopDateOverride("");
            onStructuredTableMutated();
            generalAdapter.setTable(currentGeneralTable, currentSqlDate);
        } else if (activeSection == DailyStatSection.LEARNING) {
            if (!LearningExcelStorage.hasSavedDay(this, prevDate)) { Toast.makeText(this, "No saved Learning data on " + prevDate, Toast.LENGTH_SHORT).show(); return; }
            currentLearningTable = LearningExcelStorage.loadTable(this, prevDate).copyWithData();
            currentLearningTable.setTopDateOverride("");
            onStructuredTableMutated();
            learningAdapter.setTable(currentLearningTable, currentSqlDate);
        } else if (activeSection == DailyStatSection.READING_BOOKS) {
            if (!ReadingBooksStorage.hasSavedDay(this, prevDate)) { Toast.makeText(this, "No saved Reading books on " + prevDate, Toast.LENGTH_SHORT).show(); return; }
            currentReadingTable = ReadingBooksStorage.loadTable(this, prevDate).copyWithData();
            currentReadingTable.setTopDateOverride("");
            onStructuredTableMutated();
            readingAdapter.setTable(currentReadingTable, currentSqlDate);
        } else if (activeSection == DailyStatSection.HOBBY) {
            if (!HobbyStorage.hasSavedDay(this, prevDate)) { Toast.makeText(this, "No saved Hobby data on " + prevDate, Toast.LENGTH_SHORT).show(); return; }
            currentHobbyTable = HobbyStorage.loadTable(this, prevDate).copyWithData();
            currentHobbyTable.setTopDateOverride("");
            onStructuredTableMutated();
            hobbyAdapter.setTable(currentHobbyTable, currentSqlDate);
        } else {
            if (!GamingStorage.hasSavedDay(this, prevDate)) { Toast.makeText(this, "No saved Gaming data on " + prevDate, Toast.LENGTH_SHORT).show(); return; }
            currentGamingTable = GamingStorage.loadTable(this, prevDate).copyWithData();
            currentGamingTable.setTopDateOverride("");
            onStructuredTableMutated();
            gamingAdapter.setTable(currentGamingTable, currentSqlDate);
        }
        Toast.makeText(this, "Copied from " + prevDate, Toast.LENGTH_SHORT).show();
    }
'@

$actContent = Replace-JavaMethod -SourceText $actContent -Label "Activity copySectionToClipboard" `
    -SignaturePattern '(?m)^[ \t]*private\s+void\s+copySectionToClipboard\s*\(\s*\)\s*\{' -NewMethodCode @'
    private void copySectionToClipboard() {
        String exported;
        if (activeSection == DailyStatSection.GENERAL_STATS) exported = GeneralStatsStorage.exportReadableText(currentSqlDate, currentGeneralTable);
        else if (activeSection == DailyStatSection.LEARNING) exported = LearningExcelStorage.exportReadableText(currentSqlDate, currentLearningTable);
        else if (activeSection == DailyStatSection.READING_BOOKS) exported = ReadingBooksStorage.exportReadableText(currentSqlDate, currentReadingTable);
        else if (activeSection == DailyStatSection.HOBBY) exported = HobbyStorage.exportReadableText(currentSqlDate, currentHobbyTable);
        else exported = GamingStorage.exportReadableText(currentSqlDate, currentGamingTable);

        ClipboardManager clipboard = (ClipboardManager) getSystemService(Context.CLIPBOARD_SERVICE);
        if (clipboard != null) {
            clipboard.setPrimaryClip(ClipData.newPlainText(activeSection.getDisplayName(), exported));
            Toast.makeText(this, "Copied to clipboard!", Toast.LENGTH_SHORT).show();
        }
    }
'@

$actContent = Replace-JavaMethod -SourceText $actContent -Label "Activity saveCurrentAsTemplate" `
    -SignaturePattern '(?m)^[ \t]*private\s+void\s+saveCurrentAsTemplate\s*\(\s*\)\s*\{' -NewMethodCode @'
    private void saveCurrentAsTemplate() {
        if (activeSection == DailyStatSection.GENERAL_STATS) GeneralStatsStorage.saveAsTemplate(this, currentGeneralTable);
        else if (activeSection == DailyStatSection.LEARNING) LearningExcelStorage.saveAsTemplate(this, currentLearningTable);
        else if (activeSection == DailyStatSection.READING_BOOKS) ReadingBooksStorage.saveAsTemplate(this, currentReadingTable);
        else if (activeSection == DailyStatSection.HOBBY) HobbyStorage.saveAsTemplate(this, currentHobbyTable);
        else GamingStorage.saveAsTemplate(this, currentGamingTable);
        Toast.makeText(this, activeSection.getDisplayName() + " saved as default template for new days!", Toast.LENGTH_SHORT).show();
    }
'@

$actContent = Replace-JavaMethod -SourceText $actContent -Label "Activity confirmResetDay" `
    -SignaturePattern '(?m)^[ \t]*private\s+void\s+confirmResetDay\s*\(\s*\)\s*\{' -NewMethodCode @'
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
                    } else if (activeSection == DailyStatSection.READING_BOOKS) {
                        currentReadingTable = ReadingBooksStorage.resetDayToTemplate(this, currentSqlDate);
                        readingAdapter.setTable(currentReadingTable, currentSqlDate);
                        syncReadingIntoGeneralStatsForCurrentDate();
                    } else if (activeSection == DailyStatSection.HOBBY) {
                        currentHobbyTable = HobbyStorage.resetDayToTemplate(this, currentSqlDate);
                        hobbyAdapter.setTable(currentHobbyTable, currentSqlDate);
                        syncHobbyIntoGeneralStatsForCurrentDate();
                    } else {
                        currentGamingTable = GamingStorage.resetDayToTemplate(this, currentSqlDate);
                        gamingAdapter.setTable(currentGamingTable, currentSqlDate);
                        syncGamingIntoGeneralStatsForCurrentDate();
                    }
                    updateHeaderAndSectionButtons();
                    Toast.makeText(this, "Reset to template", Toast.LENGTH_SHORT).show();
                })
                .setNegativeButton("Cancel", null)
                .create();
        dialog.show();
        ThemeHelper.styleAlertDialog(dialog);
    }
'@

$actContent = Replace-JavaMethod -SourceText $actContent -Label "Activity showImportColorNoteDialog" `
    -SignaturePattern '(?m)^[ \t]*private\s+void\s+showImportColorNoteDialog\s*\(\s*\)\s*\{' -NewMethodCode @'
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
                    if (activeSection == DailyStatSection.READING_BOOKS) {
                        LearningExcelTable imported = ReadingBooksStorage.importFromColorNoteText(raw);
                        if (imported.getTotalSubcategoryCount() == 0) { Toast.makeText(this, "No books found", Toast.LENGTH_SHORT).show(); return; }
                        currentReadingTable = imported;
                        onStructuredTableMutated();
                        readingAdapter.setTable(currentReadingTable, currentSqlDate);
                        Toast.makeText(this, "Imported " + imported.getTotalSubcategoryCount() + " books!", Toast.LENGTH_SHORT).show();
                    } else if (activeSection == DailyStatSection.HOBBY) {
                        LearningExcelTable imported = HobbyStorage.importFromColorNoteText(raw);
                        if (imported.getTotalSubcategoryCount() == 0) { Toast.makeText(this, "No hobbies found", Toast.LENGTH_SHORT).show(); return; }
                        currentHobbyTable = imported;
                        onStructuredTableMutated();
                        hobbyAdapter.setTable(currentHobbyTable, currentSqlDate);
                        Toast.makeText(this, "Imported " + imported.getTotalSubcategoryCount() + " hobbies!", Toast.LENGTH_SHORT).show();
                    } else if (activeSection == DailyStatSection.GAMING) {
                        LearningExcelTable imported = GamingStorage.importFromColorNoteText(raw);
                        if (imported.getTotalSubcategoryCount() == 0) { Toast.makeText(this, "No games found", Toast.LENGTH_SHORT).show(); return; }
                        currentGamingTable = imported;
                        onStructuredTableMutated();
                        gamingAdapter.setTable(currentGamingTable, currentSqlDate);
                        Toast.makeText(this, "Imported " + imported.getTotalSubcategoryCount() + " games!", Toast.LENGTH_SHORT).show();
                    }
                })
                .setNegativeButton("Cancel", null)
                .setOnDismissListener(d -> pendingImportEditText = null)
                .create();
        dialog.show();
        ThemeHelper.styleAlertDialog(dialog);
        styleDialogEditTexts(etImport);
    }
'@

$actContent = Replace-JavaMethod -SourceText $actContent -Label "Activity showSyncGeneralStatsDialog" `
    -SignaturePattern '(?m)^[ \t]*private\s+void\s+showSyncGeneralStatsDialog\s*\(\s*\)\s*\{' -NewMethodCode @'
    private void showSyncGeneralStatsDialog() {
        LearningExcelTable learningTable = (activeSection == DailyStatSection.LEARNING)
                ? currentLearningTable : LearningExcelStorage.loadTable(this, currentSqlDate);
        LearningExcelTable readingTable = (activeSection == DailyStatSection.READING_BOOKS)
                ? currentReadingTable : ReadingBooksStorage.loadTable(this, currentSqlDate);
        LearningExcelTable hobbyTable = (activeSection == DailyStatSection.HOBBY)
                ? currentHobbyTable : HobbyStorage.loadTable(this, currentSqlDate);
        LearningExcelTable gamingTable = (activeSection == DailyStatSection.GAMING)
                ? currentGamingTable : GamingStorage.loadTable(this, currentSqlDate);

        int learnMins = learningTable.getTotalMinutes();
        int hobbyMins = hobbyTable.getTotalMinutes();
        int gamingMins = gamingTable.getTotalMinutes();
        int pages = readingTable.getTotalPages();

        int diffMins = learnMins - gamingMins;
        String learnStr = learnMins > 0 ? learningTable.getFormattedTimeExpression() : "";
        String hobbyStr = hobbyMins > 0 ? hobbyTable.getFormattedTimeExpression() : "";
        String gamingStr = gamingMins > 0 ? gamingTable.getFormattedTimeExpression() : "";
        String pagesStr = pages > 0 ? readingTable.getFormattedPagesExpression() : "";
        String diffStr = (learnMins > 0 || gamingMins > 0) ? StatsDurationParser.formatSignedMinutes(diffMins) : "";

        String previewMsg = "Calculated from your 4 sections for " + currentSqlDate + ":\n\n"
                + "{{u2022}} Czas nauki: " + (learnStr.isEmpty() ? "-" : learnStr) + "\n"
                + "{{u2022}} Czas hobby: " + (hobbyStr.isEmpty() ? "-" : hobbyStr) + "\n"
                + "{{u2022}} Przeczytane strony: " + (pagesStr.isEmpty() ? "0" : pagesStr + " str.") + "\n"
                + "{{u2022}} Czas grania: " + (gamingStr.isEmpty() ? "-" : gamingStr) + "\n"
                + "{{u2022}} Nauka - Granie (R{{u00F3}}{{u017C}}nica): " + (diffStr.isEmpty() ? "-" : diffStr) + "\n\n"
                + "Update General stats summary & matching topics?";

        AlertDialog dialog = new AlertDialog.Builder(this)
                .setTitle("Sync General stats")
                .setMessage(previewMsg)
                .setPositiveButton("Apply", (d, w) -> {
                    if (activeSection != DailyStatSection.GENERAL_STATS) {
                        activeSection = DailyStatSection.GENERAL_STATS;
                        currentGeneralTable = GeneralStatsStorage.loadTable(this, currentSqlDate);
                        structuredRecyclerView.setAdapter(generalAdapter);
                    }
                    applySyncedValuesToStructuredGeneralStats(learningTable, readingTable, hobbyTable, gamingTable);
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
'@

$actContent = Replace-JavaMethod -SourceText $actContent -Label "Activity applySyncedValuesToStructuredGeneralStats" `
    -SignaturePattern '(?m)^[ \t]*private\s+void\s+applySyncedValuesToStructuredGeneralStats\s*\([^)]*\)\s*\{' -NewMethodCode @'
    private void applySyncedValuesToStructuredGeneralStats(
            LearningExcelTable learningTable,
            LearningExcelTable readingTable,
            LearningExcelTable hobbyTable,
            LearningExcelTable gamingTable) {

        GeneralStatsSyncHelper.syncLearningIntoGeneralStats(learningTable, currentGeneralTable);
        GeneralStatsSyncHelper.syncReadingIntoGeneralStats(readingTable, currentGeneralTable);
        GeneralStatsSyncHelper.syncHobbyIntoGeneralStats(hobbyTable, currentGeneralTable);
        GeneralStatsSyncHelper.syncGamingIntoGeneralStats(gamingTable, currentGeneralTable);
    }
'@

if ($actContent -notmatch 'showHobbyActionsDialog') {
    $hobbyDialogsCode = @'
    private void showHobbyAddChooserDialog() {
        String[] options = new String[]{
                "Add Activity Row (to existing hobby)",
                "Add New Hobby"
        };
        AlertDialog dialog = new AlertDialog.Builder(this)
                .setTitle("Add to Hobby")
                .setItems(options, (d, which) -> {
                    if (which == 0) showAddActivityDialog(null, null);
                    else showAddHobbyDialog();
                })
                .setNegativeButton("Cancel", null)
                .create();
        dialog.show();
        ThemeHelper.styleAlertDialog(dialog);
    }

    private void showAddHobbyDialog() {
        List<LearningCategory> cats = currentHobbyTable.getCategories();
        int pad = Math.round(16 * getResources().getDisplayMetrics().density);
        ScrollView sv = new ScrollView(this);
        LinearLayout ll = new LinearLayout(this);
        ll.setOrientation(LinearLayout.VERTICAL);
        ll.setPadding(pad, pad, pad, pad);
        sv.addView(ll);

        int nextNum = cats.size() + 1;
        TextView lblNum = new TextView(this); lblNum.setText("Hobby #:"); ll.addView(lblNum);
        EditText etNum = new EditText(this); etNum.setInputType(InputType.TYPE_CLASS_NUMBER); etNum.setText(String.valueOf(nextNum)); ll.addView(etNum);

        TextView lblName = new TextView(this); lblName.setText("Hobby Name:"); lblName.setPadding(0, pad / 2, 0, 0); ll.addView(lblName);
        EditText etName = new EditText(this); etName.setHint("e.g. Fotografia"); etName.setInputType(InputType.TYPE_CLASS_TEXT | InputType.TYPE_TEXT_FLAG_CAP_SENTENCES); ll.addView(etName);

        TextView lblAct = new TextView(this); lblAct.setText("First Activity Name:"); lblAct.setPadding(0, pad / 2, 0, 0); ll.addView(lblAct);
        EditText etAct = new EditText(this); etAct.setHint("e.g. Research"); etAct.setText("Research"); ll.addView(etAct);

        TextView lblTarget = new TextView(this); lblTarget.setText("Target:"); lblTarget.setPadding(0, pad / 2, 0, 0); ll.addView(lblTarget);
        EditText etTarget = new EditText(this); etTarget.setText("20'"); ll.addView(etTarget);

        AlertDialog dialog = new AlertDialog.Builder(this)
                .setTitle("Add Hobby")
                .setView(sv)
                .setPositiveButton("Add", (d, w) -> {
                    String num = etNum.getText().toString().trim();
                    if (num.isEmpty()) num = String.valueOf(nextNum);
                    String name = etName.getText().toString().trim();
                    if (name.isEmpty()) { Toast.makeText(this, "Enter hobby name", Toast.LENGTH_SHORT).show(); return; }
                    String actName = etAct.getText().toString().trim();
                    String target = etTarget.getText().toString().trim();
                    if (target.isEmpty()) target = "20'";
                    LearningMetric metric = new LearningMetric(LearningMetric.MetricType.TIME, target);
                    LearningSubcategory sub = new LearningSubcategory(num, name,
                            Collections.singletonList(new LearningActivityRow(actName, null, Collections.singletonList(metric))));
                    int numInt = parseSafeInt(num);
                    if (numInt <= 0) numInt = nextNum;
                    cats.add(new LearningCategory(numInt, num + " - " + name, "#3465A4", false, Collections.singletonList(sub)));
                    onStructuredTableMutated();
                })
                .setNegativeButton("Cancel", null)
                .create();
        dialog.show();
        ThemeHelper.styleAlertDialog(dialog);
        styleDialogLabels(lblNum, lblName, lblAct, lblTarget);
        styleDialogEditTexts(etNum, etName, etAct, etTarget);
    }

    private void showHobbyActionsDialog(LearningCategory category, LearningSubcategory hobbySub) {
        List<LearningCategory> cats = currentHobbyTable.getCategories();
        int idx = cats.indexOf(category);

        String[] options = new String[]{
                "Add activity row to " + hobbySub.getName(),
                "Edit hobby (# & name)",
                hobbySub.isChecked() ? "Unmark Done" : "Mark Hobby Done {{u2713}}",
                "Move hobby up",
                "Move hobby down",
                "Clear logged time",
                "Delete hobby"
        };

        AlertDialog dialog = new AlertDialog.Builder(this)
                .setTitle(hobbySub.getNumber() + ". " + hobbySub.getName())
                .setItems(options, (d, which) -> {
                    if (which == 0) showAddActivityDialog(category, hobbySub);
                    else if (which == 1) showEditSubcategoryTextDialog(hobbySub);
                    else if (which == 2) { hobbySub.setChecked(!hobbySub.isChecked()); onStructuredTableMutated(); }
                    else if (which == 3 && idx > 0) { Collections.swap(cats, idx, idx - 1); onStructuredTableMutated(); }
                    else if (which == 4 && idx >= 0 && idx < cats.size() - 1) { Collections.swap(cats, idx, idx + 1); onStructuredTableMutated(); }
                    else if (which == 5) {
                        for (LearningActivityRow act : hobbySub.getActivities()) {
                            for (LearningMetric m : act.getMetrics()) m.clearLogged();
                        }
                        hobbySub.setChecked(false);
                        onStructuredTableMutated();
                    } else if (which == 6) {
                        cats.remove(category);
                        onStructuredTableMutated();
                    }
                })
                .setNegativeButton("Close", null)
                .create();
        dialog.show();
        ThemeHelper.styleAlertDialog(dialog);
    }

    private void renumberHobbies() {
        List<LearningCategory> cats = currentHobbyTable.getCategories();
        for (int i = 0; i < cats.size(); i++) {
            LearningCategory c = cats.get(i);
            c.setNumber(i + 1);
            for (LearningSubcategory s : c.getSubcategories()) {
                s.setNumber(String.valueOf(i + 1));
                c.setName((i + 1) + " - " + s.getName());
            }
        }
        onStructuredTableMutated();
        Toast.makeText(this, "Hobbies re-numbered 1..N", Toast.LENGTH_SHORT).show();
    }

    private void renumberGames() {
'@
    $actContent = $actContent.Replace("    private void renumberGames() {", (Decode-UnicodePlaceholders -Text $hobbyDialogsCode).Replace("`r`n", "`n"))
}

[System.IO.File]::WriteAllText($ActPath, $actContent.Replace("`n", "`r`n"), $Utf8NoBom)
Write-Host "[PATCH] Updated DailyStatsActivity.java with Hobby & live General stats sync" -ForegroundColor Green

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
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.hobby.HobbyTemplateProvider;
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
        assertEquals(12, StatsDurationParser.parseDurationMinutes("-> 12'"));
        assertEquals("+1\"", StatsDurationParser.formatSignedMinutes(72 - 12));
        assertEquals(8, StatsDurationParser.parsePagesNumerator("-> 1 + 2 = 3 + 5 = 8"));
    }

    @Test
    public void colorNoteParserPreservesMultilineAndCheckedState() {
        String sample = "[ ] Czas nauki:\n-> 1\"12'\nCzas hobby:\n-> 48'\n[V] 2. Hobby -> 1\"11'/20'\n";
        List<DailyStatItem> parsed = ColorNoteParser.parse(sample);
        assertEquals(2, parsed.size());
        assertFalse(parsed.get(0).isChecked());
        assertTrue(parsed.get(1).isChecked());
    }

    @Test
    public void pagesRunningSumFormattingMatchesSpec() {
        LearningMetric three = new LearningMetric(LearningMetric.MetricType.PAGES, "");
        three.addEntry(1);
        three.addEntry(2);
        three.addEntry(5);
        assertEquals("1 + 2 = 3 + 5 = 8", three.getDisplayText());
    }

    @Test
    public void readingBooksAutoSyncToGeneralStatsUpdatesPagesAndOgolneCounter() {
        LearningExcelTable reading = ReadingBooksTemplateProvider.buildDefaultReadingBooksTable();
        LearningExcelTable general = GeneralStatsTemplateProvider.buildDefaultGeneralStatsTable();

        reading.getCategories().get(0).getSubcategories().get(0).getActivities().get(0).getMetrics().get(0).addEntry(6);
        reading.getCategories().get(0).getSubcategories().get(1).getActivities().get(0).getMetrics().get(0).addEntry(22);

        GeneralStatsSyncHelper.syncReadingIntoGeneralStats(reading, general);

        assertEquals("6 + 22 = 28", general.getCzytanieStronMetric().getDisplayText());
        assertEquals("28/20str", general.getCategories().get(0).getSubcategories().get(0)
                .getActivities().get(0).getMetrics().get(0).getDisplayText());
        assertTrue(general.getCategories().get(0).getSubcategories().get(0).isChecked());
        assertEquals(1, general.getOgolneCheckedCount());
    }

    @Test
    public void hobbyTemplateAndAutoSyncToGeneralStatsUpdatesOgolne() {
        LearningExcelTable hobby = HobbyTemplateProvider.buildDefaultHobbyTable();
        LearningExcelTable general = GeneralStatsTemplateProvider.buildDefaultGeneralStatsTable();

        assertTrue(hobby.isHobbyMode());
        assertEquals(7, hobby.getCategories().size());
        assertEquals("20'", hobby.getTopTotalTarget());

        // 4. Szachy -> Granie z Graczem: 29'
        hobby.getCategories().get(3).getSubcategories().get(0)
                .getActivities().get(1).getMetrics().get(0).addEntry(29);
        assertEquals("29'", hobby.getFormattedTimeExpression());

        GeneralStatsSyncHelper.syncHobbyIntoGeneralStats(hobby, general);

        assertEquals("29'", general.getCzasHobbyMetric().getDisplayText());
        assertEquals("29'/20'", general.getCategories().get(0).getSubcategories().get(1)
                .getActivities().get(0).getMetrics().get(0).getDisplayText());
        assertTrue(general.getCategories().get(0).getSubcategories().get(1).isChecked());
        assertEquals(1, general.getOgolneCheckedCount());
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
        LearningMetric g2Metric = new LearningMetric(LearningMetric.MetricType.TIME, "x'");
        g2Metric.addEntry(10);
        gaming.getCategories().get(0).getSubcategories().add(new LearningSubcategory("1", "S2",
                Collections.singletonList(new LearningActivityRow("", null, Collections.singletonList(g1Metric)))));
        gaming.getCategories().get(0).getSubcategories().add(new LearningSubcategory("2", "CS2",
                Collections.singletonList(new LearningActivityRow("", null, Collections.singletonList(g2Metric)))));

        GeneralStatsSyncHelper.syncLearningIntoGeneralStats(learning, general);
        GeneralStatsSyncHelper.syncGamingIntoGeneralStats(gaming, general);

        assertEquals("1\" + 15' = 1\"15'", general.getCzasNaukiMetric().getDisplayText());
        assertEquals("1\"20' + 10' = 1\"30'", general.getCzasGraniaMetric().getDisplayText());
        assertEquals(-15, general.getNaukaMinusGranieMinutes());
    }

    @Test
    public void legacyDashStrippingPreservesContent() {
        assertEquals("1 - Java ecosystem", DailyStatsStorage.stripLongDashes("1 -------------------------------------------------------------------- Java ecosystem"));
    }
}
'@

Write-Host ""
Write-Host "=================================================================" -ForegroundColor Cyan
Write-Host " Hobby section & live General stats sync applied cleanly!        " -ForegroundColor Cyan
Write-Host "=================================================================" -ForegroundColor Cyan
Write-Host "Next step:" -ForegroundColor Yellow
Write-Host "  cd ..\.." -ForegroundColor White
Write-Host "  .\gradlew.bat testDebugUnitTest assembleDebug" -ForegroundColor White
