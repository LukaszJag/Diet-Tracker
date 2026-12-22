# ==============================================================================
# upgrade_reading_books_feature.ps1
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
$ReadingPkgDir  = Join-Path $ToolsPkgDir "reading"
$GuiPkgDir      = Join-MultiPath $AppRoot @("src", "main", "java", "com", "lukaszjag", "diet_tracker_android", "gui", "daily_stats")
$TestDir        = Join-MultiPath $AppRoot @("src", "test", "java", "com", "lukaszjag", "diet_tracker_android")

$MetricPath      = Join-Path $LearningPkgDir "LearningMetric.java"
$TablePath       = Join-Path $LearningPkgDir "LearningExcelTable.java"
$SyncHelperPath  = Join-Path $GeneralPkgDir "GeneralStatsSyncHelper.java"
$ReadingTempPath = Join-Path $ReadingPkgDir "ReadingBooksTemplateProvider.java"
$ReadingStorPath = Join-Path $ReadingPkgDir "ReadingBooksStorage.java"
$AdapterPath     = Join-Path $GuiPkgDir "LearningExcelAdapter.java"
$ActPath         = Join-Path $GuiPkgDir "DailyStatsActivity.java"
$TestPath        = Join-Path $TestDir "DailyStatsToolsTest.java"

if (-not (Test-Path (Join-Path $ToolsPkgDir "gaming\GamingStorage.java"))) {
    throw "GamingStorage.java not found. Please run upgrade_gaming_feature.ps1 first."
}

Write-Host "Using App Root: $AppRoot" -ForegroundColor Cyan

# 2. Backup modified files
$Timestamp = Get-Date -Format "yyyyMMdd_HHmmss"
$BackupDir = Join-MultiPath $ScriptDir @("backups", "reading_books_upgrade_$Timestamp")
New-Item -ItemType Directory -Path $BackupDir -Force | Out-Null

foreach ($f in @($MetricPath, $TablePath, $SyncHelperPath, $ReadingTempPath, $ReadingStorPath, $AdapterPath, $ActPath, $TestPath)) {
    Backup-IfExists -SourceFile $f -AppRoot $AppRoot -BackupRoot $BackupDir
}
Write-Host "[BACKUP] Created backup at $BackupDir" -ForegroundColor Yellow

# ==============================================================================
# 3. Create ReadingBooksTemplateProvider.java & ReadingBooksStorage.java
# ==============================================================================
Write-Utf8File -FilePath $ReadingTempPath -Content @'
package com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.reading;

import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.learning.LearningActivityRow;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.learning.LearningCategory;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.learning.LearningExcelTable;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.learning.LearningMetric;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.learning.LearningSubcategory;

import java.util.ArrayList;
import java.util.Collections;
import java.util.List;

public class ReadingBooksTemplateProvider {

    private static LearningSubcategory book(String num, String title) {
        return new LearningSubcategory(
                num,
                title,
                Collections.singletonList(new LearningActivityRow(
                        "",
                        null,
                        Collections.singletonList(new LearningMetric(LearningMetric.MetricType.PAGES, "10"))
                ))
        );
    }

    public static LearningExcelTable buildDefaultReadingBooksTable() {
        List<LearningSubcategory> books = new ArrayList<>();
        books.add(book("1", "\"Pu{{u0142}}apki my{{u015B}}lenia. O my{{u015B}}leniu szybkim i wolnym\""));
        books.add(book("2", "\"Ci sprytni S{{u0142}}owianie\""));
        books.add(book("3", "\"Przypadki Robinsona Kruzoe\""));
        books.add(book("4", "\"Blade Runner. Czy androidy marz{{u0105}} o elektrycznych owcach? \""));
        books.add(book("5", "\" Ludzie bezdomni \""));
        books.add(book("6", "\"Duch w sieci. Moje przygody jako najbardziej poszukiwanego hakera wszech czas{{u00F3}}w\""));
        books.add(book("7", "\" Z{{u0142}}oto, banki, ludzie - kr{{u00F3}}tka historia pieni{{u0105}}dza\""));
        books.add(book("8", "\"Umys{{u0142}} nieracjonalny\""));
        books.add(book("9", "\"Milion ma{{u0142}}ych kawa{{u0142}}k{{u00F3}}w\""));
        books.add(book("10", "\"Ekstremista\""));

        LearningCategory category = new LearningCategory(1, "Ksi{{u0105}}{{u017C}}ki", "#4E6E8E", false, books);
        LearningExcelTable table = new LearningExcelTable(Collections.singletonList(category), "");
        table.setReadingMode(true);
        table.setTopBannerText(LearningExcelTable.DEFAULT_READING_TOP_BANNER);
        table.setTopTotalLabel("{{u0141}}{{u0105}}czna ilo{{u015B}}{{u0107}} stron:");
        table.setTopTotalTarget(LearningExcelTable.DEFAULT_READING_TOTAL_TARGET);
        return table;
    }
}
'@

Write-Utf8File -FilePath $ReadingStorPath -Content @'
package com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.reading;

import android.content.Context;
import android.util.Log;

import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.ColorNoteParser;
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
import java.util.Collections;
import java.util.List;
import java.util.regex.Matcher;
import java.util.regex.Pattern;

public class ReadingBooksStorage {

    private static final String TAG = "ReadingBooksStorage";
    private static final String DIR_NAME = "daily_stats/reading_books_excel";
    private static final String TEMPLATE_DIR = "daily_stats/templates";
    private static final String TEMPLATE_FILE = "reading_books_excel_template.json";
    private static final Pattern NUMBERED_BOOK_PATTERN = Pattern.compile("^(\\d+)\\.\\s*(.+)$");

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
                loaded.setReadingMode(true);
                return loaded;
            }
        }
        LearningExcelTable fresh = loadTemplate(context).copyBlank();
        fresh.setReadingMode(true);

        // Migrate any legacy flat reading_books checklist entries if present
        if (DailyStatsStorage.hasSavedDay(context, sqlDate, DailyStatSection.READING_BOOKS)) {
            migrateLegacyReadingItems(context, sqlDate, fresh);
        }
        return fresh;
    }

    private static void migrateLegacyReadingItems(Context context, String sqlDate, LearningExcelTable target) {
        List<DailyStatItem> legacy = DailyStatsStorage.loadItems(context, sqlDate, DailyStatSection.READING_BOOKS);
        List<LearningSubcategory> books = target.getCategories().get(0).getSubcategories();
        for (DailyStatItem old : legacy) {
            if (old.isPureSeparatorLine() || old.isSummaryOrHeaderBlock()) continue;
            String firstLine = old.getText().split("\n")[0].trim();
            for (LearningSubcategory book : books) {
                if (firstLine.startsWith(book.getNumber() + ".")) {
                    if (old.isChecked()) book.setChecked(true);
                    String[] lines = old.getText().split("\n");
                    if (lines.length > 1) {
                        int pages = StatsDurationParser.parsePagesNumerator(lines[1]);
                        if (pages > 0 && !book.getActivities().isEmpty()
                                && !book.getActivities().get(0).getMetrics().isEmpty()) {
                            book.getActivities().get(0).getMetrics().get(0).addEntry(pages);
                        }
                    }
                    break;
                }
            }
        }
    }

    public static void saveTable(Context context, String sqlDate, LearningExcelTable table) {
        if (table == null) return;
        table.setReadingMode(true);
        writeTable(getDayFile(context, sqlDate), table);
    }

    public static LearningExcelTable loadTemplate(Context context) {
        File tFile = getTemplateFile(context);
        if (tFile.exists()) {
            LearningExcelTable loaded = readTable(tFile);
            if (loaded != null && !loaded.getCategories().isEmpty()) {
                loaded.setReadingMode(true);
                return loaded;
            }
        }
        return ReadingBooksTemplateProvider.buildDefaultReadingBooksTable();
    }

    public static void saveAsTemplate(Context context, LearningExcelTable currentTable) {
        if (currentTable == null) return;
        LearningExcelTable blank = currentTable.copyBlank();
        blank.setReadingMode(true);
        writeTable(getTemplateFile(context), blank);
    }

    public static LearningExcelTable resetDayToTemplate(Context context, String sqlDate) {
        File file = getDayFile(context, sqlDate);
        if (file.exists()) {
            file.delete();
        }
        LearningExcelTable fresh = loadTemplate(context).copyBlank();
        fresh.setReadingMode(true);
        return fresh;
    }

    public static void resetCustomTemplateToDefault(Context context) {
        File tFile = getTemplateFile(context);
        if (tFile.exists()) {
            tFile.delete();
        }
    }

    public static LearningExcelTable importFromColorNoteText(String rawText) {
        LearningExcelTable table = ReadingBooksTemplateProvider.buildDefaultReadingBooksTable();
        List<LearningSubcategory> books = table.getCategories().get(0).getSubcategories();
        books.clear();

        List<DailyStatItem> items = ColorNoteParser.parse(rawText);
        int autoNum = 1;
        for (DailyStatItem item : items) {
            if (item.isPureSeparatorLine() || item.isSummaryOrHeaderBlock()) continue;
            String trimmed = item.getText().trim();
            if (trimmed.isEmpty()) continue;

            String[] lines = trimmed.split("\n", -1);
            String first = lines[0].trim();
            String num = String.valueOf(autoNum);
            String title = first;

            Matcher m = NUMBERED_BOOK_PATTERN.matcher(first);
            if (m.matches()) {
                num = m.group(1);
                title = m.group(2).trim();
            }
            autoNum++;

            String target = "10";
            int pages = 0;
            if (lines.length > 1) {
                String pLine = lines[1].trim();
                int slashIdx = pLine.indexOf('/');
                if (slashIdx >= 0 && slashIdx + 1 < pLine.length()) {
                    target = pLine.substring(slashIdx + 1).trim();
                }
                pages = StatsDurationParser.parsePagesNumerator(pLine);
            }

            LearningMetric metric = new LearningMetric(LearningMetric.MetricType.PAGES, target);
            if (pages > 0) {
                metric.addEntry(pages);
            }
            LearningSubcategory sub = new LearningSubcategory(
                    num, title,
                    Collections.singletonList(new LearningActivityRow("", null, Collections.singletonList(metric))));
            sub.setChecked(item.isChecked());
            books.add(sub);
        }
        return table;
    }

    public static String exportReadableText(String sqlDate, LearningExcelTable table) {
        if (table == null) return "";
        StringBuilder sb = new StringBuilder();
        sb.append("[ ] ").append(table.getTopBannerText()).append("\n");
        sb.append("[ ] ").append(DailyStatsTemplateProvider.formatSqlDateToShort(sqlDate)).append("\n");
        String expr = table.getFormattedPagesExpression();
        String tgt = table.getTopTotalTarget();
        sb.append("[ ] ").append(table.getTopTotalLabel()).append("\n-> ")
          .append(expr).append(tgt.isEmpty() ? "" : "/" + tgt).append("\n");

        for (LearningCategory cat : table.getCategories()) {
            for (LearningSubcategory sub : cat.getSubcategories()) {
                sb.append(sub.isChecked() ? "[V] " : "[ ] ")
                  .append(sub.getNumber()).append(". ").append(sub.getName());
                for (LearningActivityRow act : sub.getActivities()) {
                    for (LearningMetric m : act.getMetrics()) {
                        sb.append("\n-> ").append(m.getDisplayText());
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
            Log.e(TAG, "Failed to read ReadingBooks table: " + file.getName(), e);
            return null;
        }
    }

    private static void writeTable(File file, LearningExcelTable table) {
        try (FileOutputStream fos = new FileOutputStream(file)) {
            fos.write(table.toJsonObject().toString(2).getBytes(StandardCharsets.UTF_8));
        } catch (Exception e) {
            Log.e(TAG, "Failed to write ReadingBooks table: " + file.getName(), e);
        }
    }
}
'@

# ==============================================================================
# 4. Patch LearningMetric.java (Progressive running sum for PAGES: "1 + 2 = 3 + 5 = 8")
# ==============================================================================
$metricContent = ([System.IO.File]::ReadAllText($MetricPath, $Utf8NoBom)).Replace("`r`n", "`n")

$metricContent = Replace-ExactBlock -SourceText $metricContent -Label "LearningMetric getLoggedExpression" `
    -OldBlock '    public String getLoggedExpression() {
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
    }' `
    -NewBlock '    public String getLoggedExpression() {
        if (entries.isEmpty()) {
            return "";
        }
        if (entries.size() == 1) {
            return formatTerm(entries.get(0));
        }
        if (type == MetricType.PAGES) {
            int sum = entries.get(0);
            StringBuilder sb = new StringBuilder(formatTerm(sum));
            for (int i = 1; i < entries.size(); i++) {
                int val = entries.get(i);
                sum += val;
                sb.append(" + ").append(formatTerm(val)).append(" = ").append(formatTerm(sum));
            }
            return sb.toString();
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
    }'

[System.IO.File]::WriteAllText($MetricPath, $metricContent.Replace("`n", "`r`n"), $Utf8NoBom)
Write-Host "[PATCH] Updated LearningMetric.java" -ForegroundColor Green

# ==============================================================================
# 5. Patch LearningExcelTable.java (adds readingMode + getFormattedPagesExpression)
# ==============================================================================
$tableContent = ([System.IO.File]::ReadAllText($TablePath, $Utf8NoBom)).Replace("`r`n", "`n")

$tableContent = Replace-ExactBlock -SourceText $tableContent -Label "Table reading constants" `
    -OldBlock '    public static final String DEFAULT_GAMING_TOP_BANNER = "Granie";
    public static final String DEFAULT_TOP_TOTAL_LABEL = "{{u0141}}{{u0105}}czny czas:";
    public static final String DEFAULT_TOP_TOTAL_TARGET = "3\"";
    public static final String DEFAULT_GAMING_TOTAL_TARGET = "4\"";' `
    -NewBlock '    public static final String DEFAULT_GAMING_TOP_BANNER = "Granie";
    public static final String DEFAULT_READING_TOP_BANNER = "Czytanie ksi{{u0105}}{{u017C}}ek";
    public static final String DEFAULT_TOP_TOTAL_LABEL = "{{u0141}}{{u0105}}czny czas:";
    public static final String DEFAULT_TOP_TOTAL_TARGET = "3\"";
    public static final String DEFAULT_GAMING_TOTAL_TARGET = "4\"";
    public static final String DEFAULT_READING_TOTAL_TARGET = "20";'

$tableContent = Replace-ExactBlock -SourceText $tableContent -Label "Table readingMode field" `
    -OldBlock '    private boolean gamingMode = false;' `
    -NewBlock '    private boolean gamingMode = false;
    private boolean readingMode = false;'

$tableContent = Replace-ExactBlock -SourceText $tableContent -Label "Table readingMode getter/setter & banner/target" `
    -OldBlock '    public void setGamingMode(boolean gamingMode) {
        this.gamingMode = gamingMode;
        if (gamingMode && (DEFAULT_TOP_BANNER.equals(topBannerText) || DEFAULT_GENERAL_TOP_BANNER.equals(topBannerText))) {
            this.topBannerText = DEFAULT_GAMING_TOP_BANNER;
        }
        if (gamingMode && DEFAULT_TOP_TOTAL_TARGET.equals(topTotalTarget)) {
            this.topTotalTarget = DEFAULT_GAMING_TOTAL_TARGET;
        }
    }' `
    -NewBlock '    public void setGamingMode(boolean gamingMode) {
        this.gamingMode = gamingMode;
        if (gamingMode && (DEFAULT_TOP_BANNER.equals(topBannerText) || DEFAULT_GENERAL_TOP_BANNER.equals(topBannerText))) {
            this.topBannerText = DEFAULT_GAMING_TOP_BANNER;
        }
        if (gamingMode && DEFAULT_TOP_TOTAL_TARGET.equals(topTotalTarget)) {
            this.topTotalTarget = DEFAULT_GAMING_TOTAL_TARGET;
        }
    }

    public boolean isReadingMode() {
        return readingMode;
    }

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
    }'

$tableContent = Replace-ExactBlock -SourceText $tableContent -Label "Table readingMode banner/target" `
    -OldBlock '        if (gamingMode) return DEFAULT_GAMING_TOP_BANNER;
        return generalStatsMode ? DEFAULT_GENERAL_TOP_BANNER : DEFAULT_TOP_BANNER;
    }

    public void setTopBannerText(String topBannerText) {
        String fallback = gamingMode ? DEFAULT_GAMING_TOP_BANNER
                : (generalStatsMode ? DEFAULT_GENERAL_TOP_BANNER : DEFAULT_TOP_BANNER);' `
    -NewBlock '        if (gamingMode) return DEFAULT_GAMING_TOP_BANNER;
        if (readingMode) return DEFAULT_READING_TOP_BANNER;
        return generalStatsMode ? DEFAULT_GENERAL_TOP_BANNER : DEFAULT_TOP_BANNER;
    }

    public void setTopBannerText(String topBannerText) {
        String fallback = gamingMode ? DEFAULT_GAMING_TOP_BANNER
                : (readingMode ? DEFAULT_READING_TOP_BANNER
                : (generalStatsMode ? DEFAULT_GENERAL_TOP_BANNER : DEFAULT_TOP_BANNER));'

$tableContent = Replace-ExactBlock -SourceText $tableContent -Label "Table readingMode topTotalTarget" `
    -OldBlock '    public String getTopTotalTarget() {
        if (topTotalTarget != null) return topTotalTarget;
        return gamingMode ? DEFAULT_GAMING_TOTAL_TARGET : DEFAULT_TOP_TOTAL_TARGET;
    }' `
    -NewBlock '    public String getTopTotalTarget() {
        if (topTotalTarget != null) return topTotalTarget;
        if (readingMode) return DEFAULT_READING_TOTAL_TARGET;
        return gamingMode ? DEFAULT_GAMING_TOTAL_TARGET : DEFAULT_TOP_TOTAL_TARGET;
    }'

$tableContent = Replace-ExactBlock -SourceText $tableContent -Label "Table display page chunks" `
    -OldBlock '        sb.append(" = ").append(StatsDurationParser.formatMinutes(sum));
        return sb.toString();
    }' `
    -NewBlock '        sb.append(" = ").append(StatsDurationParser.formatMinutes(sum));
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
                                for (int v : m.getEntries()) {
                                    if (v > 0) chunks.add(v);
                                }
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
        if (chunks.size() == 1) {
            return String.valueOf(chunks.get(0));
        }
        int sum = chunks.get(0);
        StringBuilder sb = new StringBuilder(String.valueOf(sum));
        for (int i = 1; i < chunks.size(); i++) {
            int v = chunks.get(i);
            sum += v;
            sb.append(" + ").append(v).append(" = ").append(sum);
        }
        return sb.toString();
    }'

$tableContent = Replace-ExactBlock -SourceText $tableContent -Label "Table copyBlank readingMode" `
    -OldBlock '        t.setGamingMode(gamingMode);
        t.setTopBannerText(topBannerText);' `
    -NewBlock '        t.setGamingMode(gamingMode);
        t.setReadingMode(readingMode);
        t.setTopBannerText(topBannerText);'

$tableContent = Replace-ExactBlock -SourceText $tableContent -Label "Table copyWithData readingMode" `
    -OldBlock '        LearningExcelTable t = new LearningExcelTable(copied, comment);
        t.setGeneralStatsMode(generalStatsMode);
        t.setGamingMode(gamingMode);
        t.setTopBannerText(topBannerText);' `
    -NewBlock '        LearningExcelTable t = new LearningExcelTable(copied, comment);
        t.setGeneralStatsMode(generalStatsMode);
        t.setGamingMode(gamingMode);
        t.setReadingMode(readingMode);
        t.setTopBannerText(topBannerText);'

$tableContent = Replace-ExactBlock -SourceText $tableContent -Label "Table toJsonObject readingMode" `
    -OldBlock '            obj.put("gamingMode", gamingMode);' `
    -NewBlock '            obj.put("gamingMode", gamingMode);
            obj.put("readingMode", readingMode);'

$tableContent = Replace-ExactBlock -SourceText $tableContent -Label "Table fromJsonObject readingMode" `
    -OldBlock '        table.setGamingMode(obj.optBoolean("gamingMode", false));' `
    -NewBlock '        table.setGamingMode(obj.optBoolean("gamingMode", false));
        table.setReadingMode(obj.optBoolean("readingMode", false));'

[System.IO.File]::WriteAllText($TablePath, $tableContent.Replace("`n", "`r`n"), $Utf8NoBom)
Write-Host "[PATCH] Updated LearningExcelTable.java" -ForegroundColor Green

# ==============================================================================
# 6. Patch GeneralStatsSyncHelper.java (Add syncReadingIntoGeneralStats)
# ==============================================================================
$syncContent = ([System.IO.File]::ReadAllText($SyncHelperPath, $Utf8NoBom)).Replace("`r`n", "`n")

$syncContent = Replace-ExactBlock -SourceText $syncContent -Label "SyncHelper add syncReadingIntoGeneralStats" `
    -OldBlock '    public static void syncGamingIntoGeneralStats(
            LearningExcelTable gamingTable,
            LearningExcelTable generalTable) {

        if (gamingTable == null || generalTable == null) return;

        List<Integer> gameChunks = gamingTable.getDisplayTimeChunks();
        LearningMetric czasGrania = generalTable.getCzasGraniaMetric();
        czasGrania.clearLogged();
        for (int v : gameChunks) {
            if (v > 0) czasGrania.addEntry(v);
        }
    }' `
    -NewBlock '    public static void syncGamingIntoGeneralStats(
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

        // Update Ogólne (Category 0) -> 1. Czytanie książek -> .../20str and auto-check when >= 20
        for (LearningCategory cat : generalTable.getCategories()) {
            if (cat.getNumber() != 0) continue;
            for (LearningSubcategory sub : cat.getSubcategories()) {
                if ("1".equals(sub.getNumber()) && !sub.getActivities().isEmpty()) {
                    LearningMetric targetMetric = null;
                    for (LearningMetric m : sub.getActivities().get(0).getMetrics()) {
                        if (m.getType() == LearningMetric.MetricType.PAGES) {
                            targetMetric = m;
                            break;
                        }
                    }
                    if (targetMetric != null) {
                        targetMetric.clearLogged();
                        for (int v : pageChunks) {
                            if (v > 0) targetMetric.addEntry(v);
                        }
                        sub.setChecked(targetMetric.isTargetMet() || totalPages >= 20);
                    }
                    break;
                }
            }
            break;
        }
    }'

[System.IO.File]::WriteAllText($SyncHelperPath, $syncContent.Replace("`n", "`r`n"), $Utf8NoBom)
Write-Host "[PATCH] Updated GeneralStatsSyncHelper.java" -ForegroundColor Green

# ==============================================================================
# 7. Patch LearningExcelAdapter.java (Supports readingMode)
# ==============================================================================
$adapterContent = ([System.IO.File]::ReadAllText($AdapterPath, $Utf8NoBom)).Replace("`r`n", "`n")

$adapterContent = Replace-ExactBlock -SourceText $adapterContent -Label "Adapter reading viewType" `
    -OldBlock '    private static final int TYPE_GAMING_EMPTY_HINT = 23;' `
    -NewBlock '    private static final int TYPE_GAMING_EMPTY_HINT = 23;
    private static final int TYPE_READING_EMPTY_HINT = 24;'

$adapterContent = Replace-ExactBlock -SourceText $adapterContent -Label "Adapter reading callback" `
    -OldBlock '        void onGamingAddGameClicked();
    }' `
    -NewBlock '        void onGamingAddGameClicked();
        void onReadingAddBookClicked();
    }'

$adapterContent = Replace-ExactBlock -SourceText $adapterContent -Label "Adapter rebuildDisplayRows reading branch" `
    -OldBlock '        } else if (table.isGamingMode()) {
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
        } else if (uiStyleMode == DailyStatsStorage.STYLE_EXCEL_COLORS) {' `
    -NewBlock '        } else if (table.isGamingMode() || table.isReadingMode()) {
            boolean isExcel = (uiStyleMode == DailyStatsStorage.STYLE_EXCEL_COLORS);
            if (!isExcel) {
                displayRows.add(new DisplayRow(TYPE_DARK_TOP_BANNER, null, null));
            }
            displayRows.add(new DisplayRow(TYPE_DARK_TOP_DATE, null, null));
            displayRows.add(new DisplayRow(TYPE_DARK_TOP_TOTAL, null, null));

            boolean anyItems = false;
            for (LearningCategory cat : table.getCategories()) {
                if (isExcel) {
                    displayRows.add(new DisplayRow(TYPE_EXCEL_CATEGORY_HEADER, cat, null));
                }
                if (!cat.isCollapsed() || !isExcel) {
                    for (LearningSubcategory sub : cat.getSubcategories()) {
                        anyItems = true;
                        displayRows.add(new DisplayRow(
                                isExcel ? TYPE_EXCEL_SUBCATEGORY_CARD : TYPE_DARK_SUBCATEGORY, cat, sub));
                    }
                }
            }
            if (!anyItems) {
                displayRows.add(new DisplayRow(
                        table.isReadingMode() ? TYPE_READING_EMPTY_HINT : TYPE_GAMING_EMPTY_HINT, null, null));
            }
            displayRows.add(new DisplayRow(
                    isExcel ? TYPE_EXCEL_FOOTER_SUMA : TYPE_DARK_FOOTER_SUMA, null, null));
            displayRows.add(new DisplayRow(
                    isExcel ? TYPE_EXCEL_FOOTER_KOMENTARZ : TYPE_DARK_FOOTER_KOMENTARZ, null, null));
        } else if (uiStyleMode == DailyStatsStorage.STYLE_EXCEL_COLORS) {'

$adapterContent = Replace-ExactBlock -SourceText $adapterContent -Label "Adapter TYPE_READING_EMPTY_HINT & TYPE_DARK_TOP_TOTAL" `
    -OldBlock '        } else if (type == TYPE_GAMING_EMPTY_HINT) {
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
            String full = table.getTopTotalLabel() + "\n" + line2;

            if (mins > 0) {' `
    -NewBlock '        } else if (type == TYPE_GAMING_EMPTY_HINT) {
            h.btnMenu.setVisibility(View.GONE);
            h.tvText.setText("No games added yet {{u2014}} tap here or \"+ Add Game\" to add a game (e.g. 1. CS2 -> /x'')");
            h.tvText.setTextColor(accentColor);
            h.itemView.setOnClickListener(v -> {
                if (listener != null) listener.onGamingAddGameClicked();
            });
        } else if (type == TYPE_READING_EMPTY_HINT) {
            h.btnMenu.setVisibility(View.GONE);
            h.tvText.setText("No books added yet {{u2014}} tap here or \"+ Add Book\" to add a book");
            h.tvText.setTextColor(accentColor);
            h.itemView.setOnClickListener(v -> {
                if (listener != null) listener.onReadingAddBookClicked();
            });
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
                    : (table.isGamingMode()
                        ? table.getFormattedTimeExpression()
                        : (totalVal > 0 ? StatsDurationParser.formatMinutes(totalVal) : ""));
            String tgt = table.getTopTotalTarget();
            String line2 = "-> " + valStr + (tgt.isEmpty() ? "" : "/" + tgt);
            String full = table.getTopTotalLabel() + "\n" + line2;

            if (totalVal > 0) {'

$adapterContent = Replace-ExactBlock -SourceText $adapterContent -Label "Adapter TYPE_DARK_FOOTER_SUMA reading" `
    -OldBlock '        } else if (type == TYPE_DARK_FOOTER_SUMA) {
            int mins = table.isGeneralStatsMode() ? table.getNaukaSubcategoriesMinutes() : table.getTotalMinutes();
            int pages = table.getTotalPages();
            String tgt = table.getTopTotalTarget();
            String expr = (table.isGamingMode() && mins > 0)
                    ? table.getFormattedTimeExpression()
                    : (mins > 0 ? StatsDurationParser.formatMinutes(mins) : "0''");
            String valStr = expr + (tgt.isEmpty() ? "" : "/" + tgt);
            if (pages > 0) valStr += "  (" + pages + " str.)";
            String label = table.getSumaLabel();
            String full = (label.endsWith(":") ? label : label + ":") + "\n-> " + valStr;
            SpannableString span = new SpannableString(full);
            int idx = full.indexOf(valStr);
            if (idx >= 0 && mins > 0) {
                span.setSpan(new ForegroundColorSpan(accentColor), idx, idx + valStr.length(), Spanned.SPAN_EXCLUSIVE_EXCLUSIVE);
            }' `
    -NewBlock '        } else if (type == TYPE_DARK_FOOTER_SUMA) {
            boolean isReading = table.isReadingMode();
            int mins = table.isGeneralStatsMode() ? table.getNaukaSubcategoriesMinutes() : table.getTotalMinutes();
            int pages = table.getTotalPages();
            String tgt = table.getTopTotalTarget();
            String valStr;
            if (isReading) {
                String pExpr = pages > 0 ? table.getFormattedPagesExpression() : "0";
                valStr = pExpr + (tgt.isEmpty() ? "" : "/" + tgt) + " str.";
            } else {
                String expr = (table.isGamingMode() && mins > 0)
                        ? table.getFormattedTimeExpression()
                        : (mins > 0 ? StatsDurationParser.formatMinutes(mins) : "0''");
                valStr = expr + (tgt.isEmpty() ? "" : "/" + tgt);
                if (pages > 0) valStr += "  (" + pages + " str.)";
            }
            String label = table.getSumaLabel();
            String full = (label.endsWith(":") ? label : label + ":") + "\n-> " + valStr;
            SpannableString span = new SpannableString(full);
            int idx = full.indexOf(valStr);
            if (idx >= 0 && (mins > 0 || (isReading && pages > 0))) {
                span.setSpan(new ForegroundColorSpan(accentColor), idx, idx + valStr.length(), Spanned.SPAN_EXCLUSIVE_EXCLUSIVE);
            }'

$adapterContent = Replace-ExactBlock -SourceText $adapterContent -Label "Adapter bindDarkSubcategory reading title & ogolne" `
    -OldBlock '        String suffix = table.isGamingMode() ? "" : ":";' `
    -NewBlock '        String suffix = (table.isGamingMode() || table.isReadingMode()) ? "" : ":";'

$adapterContent = Replace-ExactBlock -SourceText $adapterContent -Label "Adapter bindDarkSubcategory ogolne check" `
    -OldBlock '        boolean showOgolne = (subMins > 0 || subPages > 0) && !table.isGamingMode() && (!table.isGeneralStatsMode() || acts.size() > 1);' `
    -NewBlock '        boolean showOgolne = (subMins > 0 || subPages > 0) && !table.isGamingMode() && !table.isReadingMode() && (!table.isGeneralStatsMode() || acts.size() > 1);'

$adapterContent = Replace-ExactBlock -SourceText $adapterContent -Label "Adapter bindExcelFooter reading" `
    -OldBlock '            int totalMins = table.isGeneralStatsMode() ? table.getNaukaSubcategoriesMinutes() : table.getTotalMinutes();
            int totalPages = table.getTotalPages();
            String tgt = table.getTopTotalTarget();
            String expr = (table.isGamingMode() && totalMins > 0)
                    ? table.getFormattedTimeExpression()
                    : (totalMins > 0 ? StatsDurationParser.formatMinutes(totalMins) : "0''");
            StringBuilder sb = new StringBuilder();
            sb.append(expr);
            if (!tgt.isEmpty()) sb.append(" / ").append(tgt);
            if (totalPages > 0) {
                sb.append("  (").append(totalPages).append(" str.)");
            }' `
    -NewBlock '            int totalMins = table.isGeneralStatsMode() ? table.getNaukaSubcategoriesMinutes() : table.getTotalMinutes();
            int totalPages = table.getTotalPages();
            String tgt = table.getTopTotalTarget();
            StringBuilder sb = new StringBuilder();
            if (table.isReadingMode()) {
                sb.append(totalPages > 0 ? table.getFormattedPagesExpression() : "0");
                if (!tgt.isEmpty()) sb.append(" / ").append(tgt);
                sb.append(" str.");
            } else {
                String expr = (table.isGamingMode() && totalMins > 0)
                        ? table.getFormattedTimeExpression()
                        : (totalMins > 0 ? StatsDurationParser.formatMinutes(totalMins) : "0''");
                sb.append(expr);
                if (!tgt.isEmpty()) sb.append(" / ").append(tgt);
                if (totalPages > 0) {
                    sb.append("  (").append(totalPages).append(" str.)");
                }
            }'

[System.IO.File]::WriteAllText($AdapterPath, $adapterContent.Replace("`n", "`r`n"), $Utf8NoBom)
Write-Host "[PATCH] Updated LearningExcelAdapter.java" -ForegroundColor Green

# ==============================================================================
# 8. Patch DailyStatsActivity.java (Reading books + Add Book + Auto-sync to General stats)
# ==============================================================================
$actContent = ([System.IO.File]::ReadAllText($ActPath, $Utf8NoBom)).Replace("`r`n", "`n")

$actContent = Replace-ExactBlock -SourceText $actContent -Label "Activity ReadingBooksStorage import" `
    -OldBlock 'import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.general.GeneralStatsSyncHelper;' `
    -NewBlock 'import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.general.GeneralStatsSyncHelper;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.reading.ReadingBooksStorage;'

$actContent = Replace-ExactBlock -SourceText $actContent -Label "Activity Reading fields" `
    -OldBlock '    private LearningExcelAdapter learningAdapter;
    private LearningExcelAdapter gamingAdapter;

    private String currentSqlDate;
    private DailyStatSection activeSection = DailyStatSection.GENERAL_STATS;
    private List<DailyStatItem> currentItems = new ArrayList<>();
    private LearningExcelTable currentGeneralTable = new LearningExcelTable();
    private LearningExcelTable currentLearningTable = new LearningExcelTable();
    private LearningExcelTable currentGamingTable = new LearningExcelTable();' `
    -NewBlock '    private LearningExcelAdapter learningAdapter;
    private LearningExcelAdapter gamingAdapter;
    private LearningExcelAdapter readingAdapter;

    private String currentSqlDate;
    private DailyStatSection activeSection = DailyStatSection.GENERAL_STATS;
    private List<DailyStatItem> currentItems = new ArrayList<>();
    private LearningExcelTable currentGeneralTable = new LearningExcelTable();
    private LearningExcelTable currentLearningTable = new LearningExcelTable();
    private LearningExcelTable currentGamingTable = new LearningExcelTable();
    private LearningExcelTable currentReadingTable = new LearningExcelTable();'

$actContent = Replace-ExactBlock -SourceText $actContent -Label "Activity structured helpers reading" `
    -OldBlock '    private boolean isStructuredSection() {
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
    }' `
    -NewBlock '    private boolean isStructuredSection() {
        return activeSection == DailyStatSection.GENERAL_STATS
                || activeSection == DailyStatSection.LEARNING
                || activeSection == DailyStatSection.READING_BOOKS
                || activeSection == DailyStatSection.GAMING;
    }

    private LearningExcelTable getActiveTable() {
        if (activeSection == DailyStatSection.GENERAL_STATS) return currentGeneralTable;
        if (activeSection == DailyStatSection.READING_BOOKS) return currentReadingTable;
        if (activeSection == DailyStatSection.GAMING) return currentGamingTable;
        return currentLearningTable;
    }

    private LearningExcelAdapter getActiveStructuredAdapter() {
        if (activeSection == DailyStatSection.GENERAL_STATS) return generalAdapter;
        if (activeSection == DailyStatSection.READING_BOOKS) return readingAdapter;
        if (activeSection == DailyStatSection.GAMING) return gamingAdapter;
        return learningAdapter;
    }'

$actContent = Replace-ExactBlock -SourceText $actContent -Label "Activity initViews readingAdapter" `
    -OldBlock '        learningAdapter = new LearningExcelAdapter();
        gamingAdapter = new LearningExcelAdapter();' `
    -NewBlock '        learningAdapter = new LearningExcelAdapter();
        gamingAdapter = new LearningExcelAdapter();
        readingAdapter = new LearningExcelAdapter();'

$actContent = Replace-ExactBlock -SourceText $actContent -Label "Activity btnAddItem & btnQuickAction reading" `
    -OldBlock '        btnAddItem.setOnClickListener(v -> {
            if (activeSection == DailyStatSection.GAMING) {
                showAddGameDialog();
            } else if (isStructuredSection()) {
                showStructuredAddChooserDialog();
            } else {
                showEditItemDialog(-1, null, true);
            }
        });' `
    -NewBlock '        btnAddItem.setOnClickListener(v -> {
            if (activeSection == DailyStatSection.GAMING) {
                showAddGameDialog();
            } else if (activeSection == DailyStatSection.READING_BOOKS) {
                showAddBookDialog();
            } else if (isStructuredSection()) {
                showStructuredAddChooserDialog();
            } else {
                showEditItemDialog(-1, null, true);
            }
        });'

$actContent = Replace-ExactBlock -SourceText $actContent -Label "Activity btnQuickAction reading" `
    -OldBlock '            } else if (activeSection == DailyStatSection.GAMING) {
                showAddGameDialog();
            } else {' `
    -NewBlock '            } else if (activeSection == DailyStatSection.GAMING) {
                showAddGameDialog();
            } else if (activeSection == DailyStatSection.READING_BOOKS) {
                showAddBookDialog();
            } else {'

$actContent = Replace-ExactBlock -SourceText $actContent -Label "Activity structuredListener reading callbacks" `
    -OldBlock '            @Override
            public void onSubcategoryLongPressed(LearningCategory category, LearningSubcategory subcategory) {
                if (activeSection == DailyStatSection.GAMING) {
                    showGamingActionsDialog(category, subcategory);
                } else {
                    showSubcategoryActionsDialog(category, subcategory);
                }
            }' `
    -NewBlock '            @Override
            public void onSubcategoryLongPressed(LearningCategory category, LearningSubcategory subcategory) {
                if (activeSection == DailyStatSection.GAMING) {
                    showGamingActionsDialog(category, subcategory);
                } else if (activeSection == DailyStatSection.READING_BOOKS) {
                    showReadingBookActionsDialog(category, subcategory);
                } else {
                    showSubcategoryActionsDialog(category, subcategory);
                }
            }'

$actContent = Replace-ExactBlock -SourceText $actContent -Label "Activity structuredListener onReadingAddBookClicked" `
    -OldBlock '            @Override
            public void onGamingAddGameClicked() {
                showAddGameDialog();
            }
        };

        generalAdapter.setListener(structuredListener);
        learningAdapter.setListener(structuredListener);
        gamingAdapter.setListener(structuredListener);' `
    -NewBlock '            @Override
            public void onGamingAddGameClicked() {
                showAddGameDialog();
            }

            @Override
            public void onReadingAddBookClicked() {
                showAddBookDialog();
            }
        };

        generalAdapter.setListener(structuredListener);
        learningAdapter.setListener(structuredListener);
        gamingAdapter.setListener(structuredListener);
        readingAdapter.setListener(structuredListener);'

$actContent = Replace-ExactBlock -SourceText $actContent -Label "Activity loadActiveSection reading" `
    -OldBlock '                if (GamingStorage.hasSavedDay(this, currentSqlDate)) {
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
        } else if (activeSection == DailyStatSection.GAMING) {' `
    -NewBlock '                if (ReadingBooksStorage.hasSavedDay(this, currentSqlDate)) {
                    LearningExcelTable rt = ReadingBooksStorage.loadTable(this, currentSqlDate);
                    GeneralStatsSyncHelper.syncReadingIntoGeneralStats(rt, currentGeneralTable);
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
        } else if (activeSection == DailyStatSection.READING_BOOKS) {
            recyclerView.setVisibility(View.GONE);
            structuredRecyclerView.setVisibility(View.VISIBLE);
            currentReadingTable = ReadingBooksStorage.loadTable(this, currentSqlDate);
            structuredRecyclerView.setAdapter(readingAdapter);
            readingAdapter.setTable(currentReadingTable, currentSqlDate);
        } else if (activeSection == DailyStatSection.GAMING) {'

$actContent = Replace-ExactBlock -SourceText $actContent -Label "Activity onStructuredTableMutated reading" `
    -OldBlock '        } else if (activeSection == DailyStatSection.GAMING) {
            GamingStorage.saveTable(this, currentSqlDate, currentGamingTable);
            gamingAdapter.rebuildDisplayRows();
            syncGamingIntoGeneralStatsForCurrentDate();
        } else {' `
    -NewBlock '        } else if (activeSection == DailyStatSection.READING_BOOKS) {
            ReadingBooksStorage.saveTable(this, currentSqlDate, currentReadingTable);
            readingAdapter.rebuildDisplayRows();
            syncReadingIntoGeneralStatsForCurrentDate();
        } else if (activeSection == DailyStatSection.GAMING) {
            GamingStorage.saveTable(this, currentSqlDate, currentGamingTable);
            gamingAdapter.rebuildDisplayRows();
            syncGamingIntoGeneralStatsForCurrentDate();
        } else {'

$actContent = Replace-ExactBlock -SourceText $actContent -Label "Activity syncReadingIntoGeneralStatsForCurrentDate" `
    -OldBlock '    private void syncGamingIntoGeneralStatsForCurrentDate() {
        LearningExcelTable genTable = GeneralStatsStorage.loadTable(this, currentSqlDate);
        GeneralStatsSyncHelper.syncGamingIntoGeneralStats(currentGamingTable, genTable);
        GeneralStatsStorage.saveTable(this, currentSqlDate, genTable);
        currentGeneralTable = genTable;
    }' `
    -NewBlock '    private void syncGamingIntoGeneralStatsForCurrentDate() {
        LearningExcelTable genTable = GeneralStatsStorage.loadTable(this, currentSqlDate);
        GeneralStatsSyncHelper.syncGamingIntoGeneralStats(currentGamingTable, genTable);
        GeneralStatsStorage.saveTable(this, currentSqlDate, genTable);
        currentGeneralTable = genTable;
    }

    private void syncReadingIntoGeneralStatsForCurrentDate() {
        LearningExcelTable genTable = GeneralStatsStorage.loadTable(this, currentSqlDate);
        GeneralStatsSyncHelper.syncReadingIntoGeneralStats(currentReadingTable, genTable);
        GeneralStatsStorage.saveTable(this, currentSqlDate, genTable);
        currentGeneralTable = genTable;
    }'

$actContent = Replace-ExactBlock -SourceText $actContent -Label "Activity updateHeaderAndSectionButtons reading" `
    -OldBlock '        } else if (activeSection == DailyStatSection.GAMING) {' `
    -NewBlock '        } else if (activeSection == DailyStatSection.READING_BOOKS) {
            int totalPages = currentReadingTable.getTotalPages();
            int bookCount = currentReadingTable.getTotalSubcategoryCount();
            String savedTag = ReadingBooksStorage.hasSavedDay(this, currentSqlDate) ? "Saved" : "Template";
            String tgt = currentReadingTable.getTopTotalTarget();
            String expr = totalPages > 0 ? currentReadingTable.getFormattedPagesExpression() : "0";
            tvSectionStatsInfo.setText(String.format(Locale.getDefault(),
                    "Strony: %s%s | Books: %d (%s)",
                    expr,
                    tgt.isEmpty() ? "" : "/" + tgt,
                    bookCount,
                    savedTag));
            btnSecondaryAction.setVisibility(View.GONE);
            btnQuickAction.setText("+ Add Book");
        } else if (activeSection == DailyStatSection.GAMING) {'

$actContent = Replace-ExactBlock -SourceText $actContent -Label "Activity applyStyle readingAdapter" `
    -OldBlock '        gamingAdapter.setUiStyleMode(styleMode);' `
    -NewBlock '        gamingAdapter.setUiStyleMode(styleMode);
        readingAdapter.setUiStyleMode(styleMode);'

$actContent = Replace-ExactBlock -SourceText $actContent -Label "Activity showToolbarPopupMenu reading" `
    -OldBlock '        if (!isStructuredSection() || activeSection == DailyStatSection.GAMING) {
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
        }' `
    -NewBlock '        if (!isStructuredSection() || activeSection == DailyStatSection.GAMING || activeSection == DailyStatSection.READING_BOOKS) {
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
        } else if (activeSection == DailyStatSection.READING_BOOKS) {
            menu.getMenu().add(0, 10, 9, "Re-number books (1..N)");
        }'

$actContent = Replace-ExactBlock -SourceText $actContent -Label "Activity menu case 7 & 10 reading" `
    -OldBlock '                    } else if (activeSection == DailyStatSection.GAMING) {
                        GamingStorage.resetCustomTemplateToDefault(this);
                    } else {' `
    -NewBlock '                    } else if (activeSection == DailyStatSection.READING_BOOKS) {
                        ReadingBooksStorage.resetCustomTemplateToDefault(this);
                    } else if (activeSection == DailyStatSection.GAMING) {
                        GamingStorage.resetCustomTemplateToDefault(this);
                    } else {'

$actContent = Replace-ExactBlock -SourceText $actContent -Label "Activity renumber reading" `
    -OldBlock '                case 10:
                    renumberGames();
                    return true;' `
    -NewBlock '                case 10:
                    if (activeSection == DailyStatSection.READING_BOOKS) {
                        renumberBooks();
                    } else {
                        renumberGames();
                    }
                    return true;'

$actContent = Replace-ExactBlock -SourceText $actContent -Label "Activity copyFromPreviousDay reading" `
    -OldBlock '        if (activeSection == DailyStatSection.GAMING) {' `
    -NewBlock '        if (activeSection == DailyStatSection.READING_BOOKS) {
            if (!ReadingBooksStorage.hasSavedDay(this, prevDate)) {
                Toast.makeText(this, "No saved Reading books on " + prevDate, Toast.LENGTH_SHORT).show();
                return;
            }
            currentReadingTable = ReadingBooksStorage.loadTable(this, prevDate).copyWithData();
            currentReadingTable.setTopDateOverride("");
            onStructuredTableMutated();
            readingAdapter.setTable(currentReadingTable, currentSqlDate);
            Toast.makeText(this, "Copied Reading books from " + prevDate, Toast.LENGTH_SHORT).show();
            return;
        }
        if (activeSection == DailyStatSection.GAMING) {'

$actContent = Replace-ExactBlock -SourceText $actContent -Label "Activity copySection & saveTemplate & resetDay reading" `
    -OldBlock '        } else if (activeSection == DailyStatSection.GAMING) {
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
                    } else if (activeSection == DailyStatSection.GAMING) {' `
    -NewBlock '        } else if (activeSection == DailyStatSection.READING_BOOKS) {
            exported = ReadingBooksStorage.exportReadableText(currentSqlDate, currentReadingTable);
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
        } else if (activeSection == DailyStatSection.READING_BOOKS) {
            ReadingBooksStorage.saveAsTemplate(this, currentReadingTable);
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
                    } else if (activeSection == DailyStatSection.READING_BOOKS) {
                        currentReadingTable = ReadingBooksStorage.resetDayToTemplate(this, currentSqlDate);
                        readingAdapter.setTable(currentReadingTable, currentSqlDate);
                        syncReadingIntoGeneralStatsForCurrentDate();
                    } else if (activeSection == DailyStatSection.GAMING) {'

$actContent = Replace-ExactBlock -SourceText $actContent -Label "Activity import reading support" `
    -OldBlock '                    if (activeSection == DailyStatSection.GAMING) {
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
                    }' `
    -NewBlock '                    if (activeSection == DailyStatSection.READING_BOOKS) {
                        LearningExcelTable imported = ReadingBooksStorage.importFromColorNoteText(raw);
                        if (imported.getTotalSubcategoryCount() == 0) {
                            Toast.makeText(this, "No books found", Toast.LENGTH_SHORT).show();
                            return;
                        }
                        currentReadingTable = imported;
                        onStructuredTableMutated();
                        readingAdapter.setTable(currentReadingTable, currentSqlDate);
                        Toast.makeText(this, "Imported " + imported.getTotalSubcategoryCount() + " books!", Toast.LENGTH_SHORT).show();
                        return;
                    }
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
                    }'

$actContent = Replace-ExactBlock -SourceText $actContent -Label "Activity showSyncGeneralStatsDialog reading source" `
    -OldBlock '        List<DailyStatItem> readingItems = (activeSection == DailyStatSection.READING_BOOKS)
                ? currentItems : DailyStatsStorage.loadItems(this, currentSqlDate, DailyStatSection.READING_BOOKS);
        List<DailyStatItem> hobbyItems = (activeSection == DailyStatSection.HOBBY)
                ? currentItems : DailyStatsStorage.loadItems(this, currentSqlDate, DailyStatSection.HOBBY);
        LearningExcelTable gamingTable = (activeSection == DailyStatSection.GAMING)
                ? currentGamingTable : GamingStorage.loadTable(this, currentSqlDate);

        int learnMins = learningTable.getTotalMinutes();
        int hobbyMins = StatsDurationParser.extractSectionTotalMinutes(DailyStatSection.HOBBY, hobbyItems);
        int gamingMins = gamingTable.getTotalMinutes();
        int pages = StatsDurationParser.extractReadingTotalPages(readingItems);' `
    -NewBlock '        LearningExcelTable readingTable = (activeSection == DailyStatSection.READING_BOOKS)
                ? currentReadingTable : ReadingBooksStorage.loadTable(this, currentSqlDate);
        List<DailyStatItem> hobbyItems = (activeSection == DailyStatSection.HOBBY)
                ? currentItems : DailyStatsStorage.loadItems(this, currentSqlDate, DailyStatSection.HOBBY);
        LearningExcelTable gamingTable = (activeSection == DailyStatSection.GAMING)
                ? currentGamingTable : GamingStorage.loadTable(this, currentSqlDate);

        int learnMins = learningTable.getTotalMinutes();
        int hobbyMins = StatsDurationParser.extractSectionTotalMinutes(DailyStatSection.HOBBY, hobbyItems);
        int gamingMins = gamingTable.getTotalMinutes();
        int pages = readingTable.getTotalPages();'

$actContent = Replace-ExactBlock -SourceText $actContent -Label "Activity applySyncedValues reading" `
    -OldBlock '                    applySyncedValuesToStructuredGeneralStats(learningTable, gamingTable, hobbyMins, pages);' `
    -NewBlock '                    applySyncedValuesToStructuredGeneralStats(learningTable, readingTable, gamingTable, hobbyMins);'

$actContent = Replace-ExactBlock -SourceText $actContent -Label "Activity applySyncedValuesToStructuredGeneralStats reading body" `
    -OldBlock '    private void applySyncedValuesToStructuredGeneralStats(
            LearningExcelTable learningTable,
            LearningExcelTable gamingTable,
            int hobbyMins, int pages) {

        GeneralStatsSyncHelper.syncLearningIntoGeneralStats(learningTable, currentGeneralTable);
        GeneralStatsSyncHelper.syncGamingIntoGeneralStats(gamingTable, currentGeneralTable);

        currentGeneralTable.getCzasHobbyMetric().clearLogged();
        if (hobbyMins > 0) currentGeneralTable.getCzasHobbyMetric().addEntry(hobbyMins);

        currentGeneralTable.getCzytanieStronMetric().clearLogged();
        if (pages > 0) currentGeneralTable.getCzytanieStronMetric().addEntry(pages);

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
    }' `
    -NewBlock '    private void applySyncedValuesToStructuredGeneralStats(
            LearningExcelTable learningTable,
            LearningExcelTable readingTable,
            LearningExcelTable gamingTable,
            int hobbyMins) {

        GeneralStatsSyncHelper.syncLearningIntoGeneralStats(learningTable, currentGeneralTable);
        GeneralStatsSyncHelper.syncReadingIntoGeneralStats(readingTable, currentGeneralTable);
        GeneralStatsSyncHelper.syncGamingIntoGeneralStats(gamingTable, currentGeneralTable);

        currentGeneralTable.getCzasHobbyMetric().clearLogged();
        if (hobbyMins > 0) currentGeneralTable.getCzasHobbyMetric().addEntry(hobbyMins);

        // Update Ogólne -> 2. Hobby
        for (LearningCategory cat : currentGeneralTable.getCategories()) {
            if (cat.getNumber() == 0) {
                for (LearningSubcategory sub : cat.getSubcategories()) {
                    if ("2".equals(sub.getNumber()) && !sub.getActivities().isEmpty()) {
                        for (LearningMetric m : sub.getActivities().get(0).getMetrics()) {
                            if (m.getType() == LearningMetric.MetricType.TIME) {
                                m.clearLogged();
                                if (hobbyMins > 0) m.addEntry(hobbyMins);
                                if (hobbyMins >= 20) sub.setChecked(true);
                                break;
                            }
                        }
                        break;
                    }
                }
                break;
            }
        }
    }'

$readingDialogsCode = @'
    // =========================================================================
    // READING BOOKS DIALOGS (ADD BOOK + ADD PAGES + RE-NUMBER)
    // =========================================================================

    private void showAddBookDialog() {
        if (currentReadingTable.getCategories().isEmpty()) {
            currentReadingTable.getCategories().add(new LearningCategory(1, "Ksi{{u0105}}{{u017C}}ki", "#4E6E8E", false, new ArrayList<>()));
        }
        LearningCategory booksCat = currentReadingTable.getCategories().get(0);
        List<LearningSubcategory> books = booksCat.getSubcategories();

        int pad = Math.round(16 * getResources().getDisplayMetrics().density);
        ScrollView sv = new ScrollView(this);
        LinearLayout ll = new LinearLayout(this);
        ll.setOrientation(LinearLayout.VERTICAL);
        ll.setPadding(pad, pad, pad, pad);
        sv.addView(ll);

        int nextNum = books.size() + 1;
        TextView lblNum = new TextView(this);
        lblNum.setText("Book #:");
        ll.addView(lblNum);

        EditText etNum = new EditText(this);
        etNum.setInputType(InputType.TYPE_CLASS_NUMBER);
        etNum.setText(String.valueOf(nextNum));
        ll.addView(etNum);

        TextView lblTitle = new TextView(this);
        lblTitle.setText("Book Title:");
        lblTitle.setPadding(0, pad / 2, 0, 0);
        ll.addView(lblTitle);

        EditText etTitle = new EditText(this);
        etTitle.setHint("e.g. \"Clean Code\"");
        etTitle.setInputType(InputType.TYPE_CLASS_TEXT | InputType.TYPE_TEXT_FLAG_MULTI_LINE | InputType.TYPE_TEXT_FLAG_CAP_SENTENCES);
        ll.addView(etTitle);

        TextView lblPages = new TextView(this);
        lblPages.setText("Initial Pages Read (optional):");
        lblPages.setPadding(0, pad / 2, 0, 0);
        ll.addView(lblPages);

        EditText etPages = new EditText(this);
        etPages.setHint("e.g. 5");
        etPages.setInputType(InputType.TYPE_CLASS_NUMBER);
        ll.addView(etPages);

        TextView lblTarget = new TextView(this);
        lblTarget.setText("Target Pages:");
        lblTarget.setPadding(0, pad / 2, 0, 0);
        ll.addView(lblTarget);

        EditText etTarget = new EditText(this);
        etTarget.setText("10");
        ll.addView(etTarget);

        AlertDialog dialog = new AlertDialog.Builder(this)
                .setTitle("Add Book")
                .setView(sv)
                .setPositiveButton("Add", (d, w) -> {
                    String num = etNum.getText().toString().trim();
                    if (num.isEmpty()) num = String.valueOf(nextNum);
                    String title = etTitle.getText().toString().trim();
                    if (title.isEmpty()) {
                        Toast.makeText(this, "Enter book title", Toast.LENGTH_SHORT).show();
                        return;
                    }
                    String target = etTarget.getText().toString().trim();
                    if (target.isEmpty()) target = "10";
                    LearningMetric metric = new LearningMetric(LearningMetric.MetricType.PAGES, target);
                    int initialPages = parseSafeInt(etPages.getText().toString());
                    if (initialPages > 0) {
                        metric.addEntry(initialPages);
                    }
                    LearningSubcategory bookSub = new LearningSubcategory(
                            num, title,
                            Collections.singletonList(new LearningActivityRow("", null, Collections.singletonList(metric))));
                    books.add(bookSub);
                    onStructuredTableMutated();
                })
                .setNegativeButton("Cancel", null)
                .create();
        dialog.show();
        ThemeHelper.styleAlertDialog(dialog);

        int pText = AppSettings.getAppColorByKey(this, AppColorConfig.KEY_PRIMARY_TEXT);
        int sText = AppSettings.getAppColorByKey(this, AppColorConfig.KEY_SECONDARY_TEXT);
        int accent = AppSettings.getAppColorByKey(this, AppColorConfig.KEY_ACCENT);
        for (TextView tv : new TextView[]{lblNum, lblTitle, lblPages, lblTarget}) tv.setTextColor(sText);
        for (EditText et : new EditText[]{etNum, etTitle, etPages, etTarget}) ThemeHelper.applyEditTextColors(et, pText, sText, accent);
    }

    private void showReadingBookActionsDialog(LearningCategory category, LearningSubcategory bookSub) {
        List<LearningSubcategory> books = category.getSubcategories();
        int idx = books.indexOf(bookSub);

        String[] options = new String[]{
                "Add pages",
                "Edit book (# & title)",
                bookSub.isChecked() ? "Unmark Done" : "Mark Book Done {{u2713}}",
                "Move book up",
                "Move book down",
                "Clear logged pages",
                "Delete book"
        };

        AlertDialog dialog = new AlertDialog.Builder(this)
                .setTitle(bookSub.getNumber() + ". " + bookSub.getName())
                .setItems(options, (d, which) -> {
                    if (which == 0) {
                        if (!bookSub.getActivities().isEmpty() && !bookSub.getActivities().get(0).getMetrics().isEmpty()) {
                            showAddMetricDialog("Reading books > " + bookSub.getNumber() + ". " + bookSub.getName(),
                                    bookSub.getActivities().get(0).getMetrics().get(0));
                        }
                    } else if (which == 1) {
                        showEditSubcategoryTextDialog(bookSub);
                    } else if (which == 2) {
                        bookSub.setChecked(!bookSub.isChecked());
                        onStructuredTableMutated();
                    } else if (which == 3) {
                        if (idx > 0) {
                            Collections.swap(books, idx, idx - 1);
                            onStructuredTableMutated();
                        }
                    } else if (which == 4) {
                        if (idx >= 0 && idx < books.size() - 1) {
                            Collections.swap(books, idx, idx + 1);
                            onStructuredTableMutated();
                        }
                    } else if (which == 5) {
                        for (LearningActivityRow act : bookSub.getActivities()) {
                            for (LearningMetric m : act.getMetrics()) {
                                m.clearLogged();
                            }
                        }
                        bookSub.setChecked(false);
                        onStructuredTableMutated();
                    } else if (which == 6) {
                        books.remove(bookSub);
                        onStructuredTableMutated();
                    }
                })
                .setNegativeButton("Close", null)
                .create();
        dialog.show();
        ThemeHelper.styleAlertDialog(dialog);
    }

    private void renumberBooks() {
        for (LearningCategory cat : currentReadingTable.getCategories()) {
            List<LearningSubcategory> books = cat.getSubcategories();
            for (int i = 0; i < books.size(); i++) {
                books.get(i).setNumber(String.valueOf(i + 1));
            }
        }
        onStructuredTableMutated();
        Toast.makeText(this, "Books re-numbered 1..N", Toast.LENGTH_SHORT).show();
    }

    // =========================================================================
    // CHECKLIST ITEM DIALOGS (HOBBY)
'@

$actContent = Replace-ExactBlock -SourceText $actContent -Label "Activity insert Reading dialogs" `
    -OldBlock '    // =========================================================================
    // CHECKLIST ITEM DIALOGS (READING BOOKS, HOBBY)' `
    -NewBlock $readingDialogsCode

[System.IO.File]::WriteAllText($ActPath, $actContent.Replace("`n", "`r`n"), $Utf8NoBom)
Write-Host "[PATCH] Updated DailyStatsActivity.java with Reading books & live General stats sync" -ForegroundColor Green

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
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.gaming.GamingTemplateProvider;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.general.GeneralStatsSyncHelper;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.general.GeneralStatsTemplateProvider;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.learning.LearningActivityRow;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.learning.LearningCategory;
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

        assertTrue(reading.isReadingMode());
        assertEquals(10, reading.getTotalSubcategoryCount());
        assertEquals("20", reading.getTopTotalTarget());

        // Add 2 + 5 pages to book 3 ("Przypadki Robinsona Kruzoe")
        LearningMetric book3Metric = reading.getCategories().get(0).getSubcategories().get(2)
                .getActivities().get(0).getMetrics().get(0);
        book3Metric.addEntry(2);
        book3Metric.addEntry(5);
        assertEquals("2 + 5 = 7/10", book3Metric.getDisplayText());
        assertEquals("2 + 5 = 7", reading.getFormattedPagesExpression());

        GeneralStatsSyncHelper.syncReadingIntoGeneralStats(reading, general);

        assertEquals("2 + 5 = 7", general.getCzytanieStronMetric().getDisplayText());
        assertEquals("2 + 5 = 7/20str", general.getCategories().get(0).getSubcategories().get(0)
                .getActivities().get(0).getMetrics().get(0).getDisplayText());
        assertFalse(general.getCategories().get(0).getSubcategories().get(0).isChecked());
        assertEquals(0, general.getOgolneCheckedCount());

        // Add 13 pages to book 1 -> total = 20, reaches 20str target -> Ogólne goes from 0/2 to 1/2
        reading.getCategories().get(0).getSubcategories().get(0)
                .getActivities().get(0).getMetrics().get(0).addEntry(13);
        GeneralStatsSyncHelper.syncReadingIntoGeneralStats(reading, general);

        assertEquals(20, reading.getTotalPages());
        assertEquals("13 + 2 = 15 + 5 = 20", general.getCzytanieStronMetric().getDisplayText());
        assertEquals("13 + 2 = 15 + 5 = 20/20str", general.getCategories().get(0).getSubcategories().get(0)
                .getActivities().get(0).getMetrics().get(0).getDisplayText());
        assertTrue(general.getCategories().get(0).getSubcategories().get(0).isChecked());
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
Write-Host " Reading books & live General stats sync applied cleanly!        " -ForegroundColor Cyan
Write-Host "=================================================================" -ForegroundColor Cyan
Write-Host "Next step:" -ForegroundColor Yellow
Write-Host "  cd ..\.." -ForegroundColor White
Write-Host "  .\gradlew.bat testDebugUnitTest assembleDebug" -ForegroundColor White