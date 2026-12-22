# ==============================================================================
# upgrade_reading_books_merged.ps1
# Auto-merged from response part 1.txt, response part 2.txt, response part 3.txt
# ==============================================================================

# ------------------------------------------------------------------------------
# MERGED PART 1 (from response part 1.txt)
# ------------------------------------------------------------------------------
# ==============================================================================
# upgrade_reading_books_part1.ps1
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
$ReadingPkgDir  = Join-Path $ToolsPkgDir "reading"

$ReadingTempPath = Join-Path $ReadingPkgDir "ReadingBooksTemplateProvider.java"
$ReadingStorPath = Join-Path $ReadingPkgDir "ReadingBooksStorage.java"
$MetricPath      = Join-Path $LearningPkgDir "LearningMetric.java"
$TablePath       = Join-Path $LearningPkgDir "LearningExcelTable.java"
$SyncHelperPath  = Join-Path $GeneralPkgDir "GeneralStatsSyncHelper.java"

Write-Host "Using App Root: $AppRoot" -ForegroundColor Cyan

$Timestamp = Get-Date -Format "yyyyMMdd_HHmmss"
$BackupDir = Join-MultiPath $ScriptDir @("backups", "reading_part1_$Timestamp")
New-Item -ItemType Directory -Path $BackupDir -Force | Out-Null
foreach ($f in @($ReadingTempPath, $ReadingStorPath, $MetricPath, $TablePath, $SyncHelperPath)) {
    Backup-IfExists -SourceFile $f -AppRoot $AppRoot -BackupRoot $BackupDir
}
Write-Host "[BACKUP] Created backup at $BackupDir" -ForegroundColor Yellow

# ==============================================================================
# 1. ReadingBooksTemplateProvider.java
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

# ==============================================================================
# 2. ReadingBooksStorage.java
# ==============================================================================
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
# 3. LearningMetric.java (Complete file with running-sum for PAGES)
# ==============================================================================
Write-Utf8File -FilePath $MetricPath -Content @'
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
        String custom = (!obj.has("customText") || obj.isNull("customText"))
                ? null : obj.optString("customText", null);
        return new LearningMetric(id, type, target, list, custom);
    }
}
'@

# ==============================================================================
# 4. LearningExcelTable.java (Complete file supporting Learning, General, Gaming, Reading)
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
    public static final String DEFAULT_TOP_TOTAL_LABEL = "{{u0141}}{{u0105}}czny czas:";
    public static final String DEFAULT_TOP_TOTAL_TARGET = "3\"";
    public static final String DEFAULT_GAMING_TOTAL_TARGET = "4\"";
    public static final String DEFAULT_READING_TOTAL_TARGET = "20";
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

    public boolean isGeneralStatsMode() {
        return generalStatsMode;
    }

    public void setGeneralStatsMode(boolean generalStatsMode) {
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
        if (readingMode) return DEFAULT_READING_TOP_BANNER;
        return generalStatsMode ? DEFAULT_GENERAL_TOP_BANNER : DEFAULT_TOP_BANNER;
    }

    public void setTopBannerText(String topBannerText) {
        String fallback = gamingMode ? DEFAULT_GAMING_TOP_BANNER
                : (readingMode ? DEFAULT_READING_TOP_BANNER
                : (generalStatsMode ? DEFAULT_GENERAL_TOP_BANNER : DEFAULT_TOP_BANNER));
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
        if (readingMode) return DEFAULT_READING_TOTAL_TARGET;
        return gamingMode ? DEFAULT_GAMING_TOTAL_TARGET : DEFAULT_TOP_TOTAL_TARGET;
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
        t.setGamingMode(gamingMode);
        t.setReadingMode(readingMode);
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
        t.setGamingMode(gamingMode);
        t.setReadingMode(readingMode);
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
        table.setGamingMode(obj.optBoolean("gamingMode", false));
        table.setReadingMode(obj.optBoolean("readingMode", false));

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
        if (obj.has("topTotalLabel") && !obj.isNull("topTotalLabel")) {
            table.setTopTotalLabel(obj.optString("topTotalLabel", DEFAULT_TOP_TOTAL_LABEL));
        }
        if (obj.has("topTotalTarget") && !obj.isNull("topTotalTarget")) {
            table.setTopTotalTarget(obj.optString("topTotalTarget", table.getTopTotalTarget()));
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

# ==============================================================================
# 5. GeneralStatsSyncHelper.java (Complete file with Learning, Gaming & Reading sync)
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

Write-Host ""
Write-Host "Part 1 complete! Now reply 'next' for Part 2 (Adapter + Unit Tests)." -ForegroundColor Cyan

# ------------------------------------------------------------------------------
# MERGED PART 2 (from response part 2.txt)
# ------------------------------------------------------------------------------
# ==============================================================================
# upgrade_reading_books_part2.ps1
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

$GuiPkgDir   = Join-MultiPath $AppRoot @("src", "main", "java", "com", "lukaszjag", "diet_tracker_android", "gui", "daily_stats")
$TestDir     = Join-MultiPath $AppRoot @("src", "test", "java", "com", "lukaszjag", "diet_tracker_android")
$AdapterPath = Join-Path $GuiPkgDir "LearningExcelAdapter.java"
$TestPath    = Join-Path $TestDir "DailyStatsToolsTest.java"

Write-Host "Using App Root: $AppRoot" -ForegroundColor Cyan

$Timestamp = Get-Date -Format "yyyyMMdd_HHmmss"
$BackupDir = Join-MultiPath $ScriptDir @("backups", "reading_part2_$Timestamp")
New-Item -ItemType Directory -Path $BackupDir -Force | Out-Null
foreach ($f in @($AdapterPath, $TestPath)) {
    Backup-IfExists -SourceFile $f -AppRoot $AppRoot -BackupRoot $BackupDir
}
Write-Host "[BACKUP] Created backup at $BackupDir" -ForegroundColor Yellow

# ==============================================================================
# 1. LearningExcelAdapter.java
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

    private static final int TYPE_GENERAL_TIME_SUMMARY = 20;
    private static final int TYPE_GENERAL_NAUKA_GRANIE = 21;
    private static final int TYPE_GENERAL_NAUKA_SECTION_HEADER = 22;
    private static final int TYPE_GAMING_EMPTY_HINT = 23;
    private static final int TYPE_READING_EMPTY_HINT = 24;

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
        void onGamingAddGameClicked();
        void onReadingAddBookClicked();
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
        boolean isExcel = (uiStyleMode == DailyStatsStorage.STYLE_EXCEL_COLORS);

        if (table.isGeneralStatsMode()) {
            if (!isExcel) {
                displayRows.add(new DisplayRow(TYPE_DARK_TOP_BANNER, null, null));
            }
            displayRows.add(new DisplayRow(TYPE_DARK_TOP_DATE, null, null));
            displayRows.add(new DisplayRow(TYPE_GENERAL_TIME_SUMMARY, null, null));
            displayRows.add(new DisplayRow(TYPE_GENERAL_NAUKA_GRANIE, null, null));

            boolean emittedNaukaHeader = false;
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
        } else if (table.isGamingMode() || table.isReadingMode()) {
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
        } else if (type == TYPE_GAMING_EMPTY_HINT) {
            h.btnMenu.setVisibility(View.GONE);
            h.tvText.setText("No games added yet {{u2014}} tap here or \"+ Add Game\" to add a game (e.g. 1. CS2 -> /x')");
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
        String suffix = (table.isGamingMode() || table.isReadingMode()) ? "" : ":";
        if (sub.getName().trim().isEmpty()) {
            subTitle = sub.getNumber();
        } else if (sub.getNumber().trim().isEmpty()) {
            subTitle = sub.getName() + suffix;
        } else {
            subTitle = sub.getNumber() + ". " + sub.getName() + suffix;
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
        boolean showOgolne = (subMins > 0 || subPages > 0)
                && !table.isGamingMode()
                && !table.isReadingMode()
                && (!table.isGeneralStatsMode() || acts.size() > 1);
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
            if (table.isReadingMode()) {
                sb.append(totalPages > 0 ? table.getFormattedPagesExpression() : "0");
                if (!tgt.isEmpty()) sb.append(" / ").append(tgt);
                sb.append(" str.");
            } else {
                String expr = (table.isGamingMode() && totalMins > 0)
                        ? table.getFormattedTimeExpression()
                        : (totalMins > 0 ? StatsDurationParser.formatMinutes(totalMins) : "0'");
                sb.append(expr);
                if (!tgt.isEmpty()) sb.append(" / ").append(tgt);
                if (totalPages > 0) {
                    sb.append("  (").append(totalPages).append(" str.)");
                }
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
# 2. DailyStatsToolsTest.java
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

        assertTrue(reading.isReadingMode());
        assertEquals(10, reading.getTotalSubcategoryCount());
        assertEquals("20", reading.getTopTotalTarget());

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
Write-Host "Part 2 complete! Now reply 'next' for Part 3 (DailyStatsActivity.java)." -ForegroundColor Cyan

# ------------------------------------------------------------------------------
# MERGED PART 3 (from response part 3.txt)
# ------------------------------------------------------------------------------
# ==============================================================================
# upgrade_reading_books_part3.ps1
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

$GuiPkgDir = Join-MultiPath $AppRoot @("src", "main", "java", "com", "lukaszjag", "diet_tracker_android", "gui", "daily_stats")
$ActPath   = Join-Path $GuiPkgDir "DailyStatsActivity.java"

Write-Host "Using App Root: $AppRoot" -ForegroundColor Cyan

$Timestamp = Get-Date -Format "yyyyMMdd_HHmmss"
$BackupDir = Join-MultiPath $ScriptDir @("backups", "reading_part3_$Timestamp")
New-Item -ItemType Directory -Path $BackupDir -Force | Out-Null
if (Test-Path $ActPath) {
    Copy-Item -Path $ActPath -Destination (Join-Path $BackupDir "DailyStatsActivity.java") -Force
    Write-Host "[BACKUP] Created backup at $BackupDir" -ForegroundColor Yellow
}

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
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.gaming.GamingStorage;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.general.GeneralStatsStorage;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.general.GeneralStatsSyncHelper;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.learning.LearningActivityRow;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.learning.LearningCategory;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.learning.LearningExcelStorage;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.learning.LearningExcelTable;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.learning.LearningMetric;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.learning.LearningSubcategory;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.reading.ReadingBooksStorage;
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
    private LearningExcelAdapter readingAdapter;
    private LearningExcelAdapter gamingAdapter;

    private String currentSqlDate;
    private DailyStatSection activeSection = DailyStatSection.GENERAL_STATS;
    private List<DailyStatItem> currentItems = new ArrayList<>();
    private LearningExcelTable currentGeneralTable = new LearningExcelTable();
    private LearningExcelTable currentLearningTable = new LearningExcelTable();
    private LearningExcelTable currentReadingTable = new LearningExcelTable();
    private LearningExcelTable currentGamingTable = new LearningExcelTable();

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
        readingAdapter = new LearningExcelAdapter();
        gamingAdapter = new LearningExcelAdapter();
    }

    private void setupListeners() {
        btnBack.setOnClickListener(v -> finish());
        btnAddItem.setOnClickListener(v -> {
            if (activeSection == DailyStatSection.GAMING) {
                showAddGameDialog();
            } else if (activeSection == DailyStatSection.READING_BOOKS) {
                showAddBookDialog();
            } else if (isStructuredSection()) {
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
            } else if (activeSection == DailyStatSection.READING_BOOKS) {
                showAddBookDialog();
            } else if (activeSection == DailyStatSection.GAMING) {
                showAddGameDialog();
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
                String path = (category.getName().isEmpty() ? activeSection.getDisplayName() : category.getName())
                        + " > " + subcategory.getNumber()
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
                if (activeSection == DailyStatSection.GAMING) {
                    showGamingActionsDialog(category, subcategory);
                } else if (activeSection == DailyStatSection.READING_BOOKS) {
                    showReadingBookActionsDialog(category, subcategory);
                } else {
                    showSubcategoryActionsDialog(category, subcategory);
                }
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

            @Override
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
        readingAdapter.setListener(structuredListener);
        gamingAdapter.setListener(structuredListener);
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
            if (!GeneralStatsStorage.hasSavedDay(this, currentSqlDate)) {
                if (LearningExcelStorage.hasSavedDay(this, currentSqlDate)) {
                    GeneralStatsSyncHelper.syncLearningIntoGeneralStats(
                            LearningExcelStorage.loadTable(this, currentSqlDate), currentGeneralTable);
                }
                if (ReadingBooksStorage.hasSavedDay(this, currentSqlDate)) {
                    GeneralStatsSyncHelper.syncReadingIntoGeneralStats(
                            ReadingBooksStorage.loadTable(this, currentSqlDate), currentGeneralTable);
                }
                if (GamingStorage.hasSavedDay(this, currentSqlDate)) {
                    GeneralStatsSyncHelper.syncGamingIntoGeneralStats(
                            GamingStorage.loadTable(this, currentSqlDate), currentGeneralTable);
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

    private void onListMutated() {
        DailyStatsStorage.saveItems(this, currentSqlDate, activeSection, currentItems);
        updateHeaderAndSectionButtons();
    }

    private void onStructuredTableMutated() {
        if (activeSection == DailyStatSection.GENERAL_STATS) {
            GeneralStatsStorage.saveTable(this, currentSqlDate, currentGeneralTable);
            generalAdapter.rebuildDisplayRows();
        } else if (activeSection == DailyStatSection.READING_BOOKS) {
            ReadingBooksStorage.saveTable(this, currentSqlDate, currentReadingTable);
            readingAdapter.rebuildDisplayRows();
            syncReadingIntoGeneralStatsForCurrentDate();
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

    private void syncReadingIntoGeneralStatsForCurrentDate() {
        LearningExcelTable genTable = GeneralStatsStorage.loadTable(this, currentSqlDate);
        GeneralStatsSyncHelper.syncReadingIntoGeneralStats(currentReadingTable, genTable);
        GeneralStatsStorage.saveTable(this, currentSqlDate, genTable);
        currentGeneralTable = genTable;
    }

    private void syncGamingIntoGeneralStatsForCurrentDate() {
        LearningExcelTable genTable = GeneralStatsStorage.loadTable(this, currentSqlDate);
        GeneralStatsSyncHelper.syncGamingIntoGeneralStats(currentGamingTable, genTable);
        GeneralStatsStorage.saveTable(this, currentSqlDate, genTable);
        currentGeneralTable = genTable;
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
            if (totalPages > 0) info.append(" | ").append(totalPages).append(" str.");
            info.append(" | Logged: ").append(loggedCells).append(" (").append(savedTag).append(")");
            tvSectionStatsInfo.setText(info.toString());

            btnSecondaryAction.setVisibility(View.GONE);
            btnQuickAction.setText(areAllCategoriesCollapsed(currentLearningTable) ? "Expand All" : "Collapse All");
        } else if (activeSection == DailyStatSection.READING_BOOKS) {
            int totalPages = currentReadingTable.getTotalPages();
            int bookCount = currentReadingTable.getTotalSubcategoryCount();
            String savedTag = ReadingBooksStorage.hasSavedDay(this, currentSqlDate) ? "Saved" : "Template";
            String tgt = currentReadingTable.getTopTotalTarget();
            String expr = totalPages > 0 ? currentReadingTable.getFormattedPagesExpression() : "0";
            tvSectionStatsInfo.setText(String.format(Locale.getDefault(),
                    "Strony: %s%s | Books: %d (%s)",
                    expr, tgt.isEmpty() ? "" : "/" + tgt, bookCount, savedTag));
            btnSecondaryAction.setVisibility(View.GONE);
            btnQuickAction.setText("+ Add Book");
        } else if (activeSection == DailyStatSection.GAMING) {
            int totalMins = currentGamingTable.getTotalMinutes();
            int gameCount = currentGamingTable.getTotalSubcategoryCount();
            String savedTag = GamingStorage.hasSavedDay(this, currentSqlDate) ? "Saved" : "Template";
            String tgt = currentGamingTable.getTopTotalTarget();
            String expr = totalMins > 0 ? currentGamingTable.getFormattedTimeExpression() : "0'";
            tvSectionStatsInfo.setText(String.format(Locale.getDefault(),
                    "{{u0141}}{{u0105}}czny czas: %s%s | Games: %d (%s)",
                    expr, tgt.isEmpty() ? "" : "/" + tgt, gameCount, savedTag));
            btnSecondaryAction.setVisibility(View.GONE);
            btnQuickAction.setText("+ Add Game");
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
        readingAdapter.setUiStyleMode(styleMode);
        gamingAdapter.setUiStyleMode(styleMode);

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

        int activeBg = isDarkMode ? Color.parseColor("#2A2A2A") : AppSettings.getAppColorByKey(this, AppColorConfig.KEY_ACCENT);
        int inactiveBg = isDarkMode ? Color.parseColor("#181818") : AppSettings.getAppColorByKey(this, AppColorConfig.KEY_CARD_BG);
        int activeBorder = isDarkMode ? Color.parseColor("#4DB6AC") : AppSettings.getAppColorByKey(this, AppColorConfig.KEY_ACCENT);
        int inactiveBorder = isDarkMode ? Color.parseColor("#2D2D2D") : AppSettings.getAppColorByKey(this, AppColorConfig.KEY_DIVIDER);
        int activeText = isDarkMode ? Color.parseColor("#4DB6AC") : Color.WHITE;
        int inactiveText = isDarkMode ? Color.parseColor("#A8A8A8") : AppSettings.getAppColorByKey(this, AppColorConfig.KEY_PRIMARY_TEXT);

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

    private void styleDialogEditTexts(EditText... edits) {
        int pText = AppSettings.getAppColorByKey(this, AppColorConfig.KEY_PRIMARY_TEXT);
        int sText = AppSettings.getAppColorByKey(this, AppColorConfig.KEY_SECONDARY_TEXT);
        int accent = AppSettings.getAppColorByKey(this, AppColorConfig.KEY_ACCENT);
        for (EditText et : edits) {
            ThemeHelper.applyEditTextColors(et, pText, sText, accent);
        }
    }

    private void styleDialogLabels(TextView... labels) {
        int sText = AppSettings.getAppColorByKey(this, AppColorConfig.KEY_SECONDARY_TEXT);
        for (TextView tv : labels) {
            tv.setTextColor(sText);
        }
    }

    // =========================================================================
    // STRUCTURED SECTION DIALOGS (GENERAL STATS, LEARNING, READING BOOKS, GAMING)
    // =========================================================================

    private void showEditGeneralSummaryLabelsDialog() {
        int pad = Math.round(16 * getResources().getDisplayMetrics().density);
        ScrollView sv = new ScrollView(this);
        LinearLayout ll = new LinearLayout(this);
        ll.setOrientation(LinearLayout.VERTICAL);
        ll.setPadding(pad, pad, pad, pad);
        sv.addView(ll);

        EditText etLearn = new EditText(this); etLearn.setText(currentGeneralTable.getCzasNaukiLabel()); ll.addView(etLearn);
        EditText etHobby = new EditText(this); etHobby.setText(currentGeneralTable.getCzasHobbyLabel()); ll.addView(etHobby);
        EditText etPages = new EditText(this); etPages.setText(currentGeneralTable.getCzytanieStronLabel()); ll.addView(etPages);
        EditText etGame = new EditText(this); etGame.setText(currentGeneralTable.getCzasGraniaLabel()); ll.addView(etGame);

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
        styleDialogEditTexts(etLearn, etHobby, etPages, etGame);
    }

    private void showEditNaukaGranieLabelsDialog() {
        int pad = Math.round(16 * getResources().getDisplayMetrics().density);
        LinearLayout ll = new LinearLayout(this);
        ll.setOrientation(LinearLayout.VERTICAL);
        ll.setPadding(pad, pad, pad, pad);

        EditText etTop = new EditText(this); etTop.setText(currentGeneralTable.getNaukaGranieLabel()); ll.addView(etTop);
        EditText etDiff = new EditText(this); etDiff.setText(currentGeneralTable.getRoznicaLabel()); ll.addView(etDiff);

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
        styleDialogEditTexts(etTop, etDiff);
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
        styleDialogEditTexts(et);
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
                    if (which == 0) showAddActivityDialog(null, null);
                    else if (which == 1) showAddSubcategoryDialog(null);
                    else if (which == 2) showAddMainCategoryDialog();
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
                    if (which == 0) showEditMainCategoryDialog(category);
                    else if (which == 1) showAddSubcategoryDialog(category);
                    else if (which == 2) {
                        category.setCollapsed(!category.isCollapsed());
                        getActiveStructuredAdapter().rebuildDisplayRows();
                        updateHeaderAndSectionButtons();
                    } else if (which == 3 && idx > 0) {
                        Collections.swap(cats, idx, idx - 1);
                        onStructuredTableMutated();
                    } else if (which == 4 && idx >= 0 && idx < cats.size() - 1) {
                        Collections.swap(cats, idx, idx + 1);
                        onStructuredTableMutated();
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

        TextView lblNum = new TextView(this); lblNum.setText("Category Number:"); ll.addView(lblNum);
        EditText etNum = new EditText(this);
        etNum.setInputType(InputType.TYPE_CLASS_NUMBER);
        etNum.setText(String.valueOf(category.getNumber()));
        ll.addView(etNum);

        TextView lblName = new TextView(this); lblName.setText("Main Category Name:"); lblName.setPadding(0, pad / 2, 0, 0); ll.addView(lblName);
        EditText etName = new EditText(this);
        etName.setInputType(InputType.TYPE_CLASS_TEXT | InputType.TYPE_TEXT_FLAG_MULTI_LINE | InputType.TYPE_TEXT_FLAG_CAP_SENTENCES);
        etName.setText(category.getName());
        ll.addView(etName);

        TextView lblDark = new TextView(this); lblDark.setText("Dark List Header Text:"); lblDark.setPadding(0, pad / 2, 0, 0); ll.addView(lblDark);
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
                if (!updatingDarkFromCode[0]) darkManuallyEdited[0] = true;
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
                    updatingDarkFromCode[0] = true;
                    etDark.setText(n + " - " + clean);
                    updatingDarkFromCode[0] = false;
                }
            }
            @Override public void afterTextChanged(Editable s) {}
        };
        etNum.addTextChangedListener(autoSyncWatcher);
        etName.addTextChangedListener(autoSyncWatcher);

        TextView lblColor = new TextView(this); lblColor.setText("Excel Background Color (#HEX):"); lblColor.setPadding(0, pad / 2, 0, 0); ll.addView(lblColor);
        EditText etColor = new EditText(this);
        etColor.setInputType(InputType.TYPE_CLASS_TEXT);
        etColor.setText(category.getBgColorHex());
        ll.addView(etColor);

        AlertDialog dialog = new AlertDialog.Builder(this)
                .setTitle("Edit Main Category")
                .setView(sv)
                .setPositiveButton("Save", (d, w) -> {
                    int newNum = parseSafeInt(etNum.getText().toString());
                    if (newNum >= 0 && !etNum.getText().toString().trim().isEmpty()) category.setNumber(newNum);
                    String newName = etName.getText().toString().trim();
                    if (!newName.isEmpty()) category.setName(newName);

                    String enteredDark = etDark.getText().toString().trim();
                    String expectedAuto = category.getAutoDarkDisplayText();
                    category.setDarkDisplayOverride(enteredDark.isEmpty() || enteredDark.equals(expectedAuto) ? null : enteredDark);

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
                    if (newNum >= 0 && !etNum.getText().toString().trim().isEmpty()) category.setNumber(newNum);
                    String newName = etName.getText().toString().trim();
                    if (!newName.isEmpty()) category.setName(newName);
                    category.setDarkDisplayOverride(null);
                    onStructuredTableMutated();
                })
                .setNegativeButton("Cancel", null)
                .create();
        dialog.show();
        ThemeHelper.styleAlertDialog(dialog);
        styleDialogLabels(lblNum, lblName, lblDark, lblColor);
        styleDialogEditTexts(etNum, etName, etDark, etColor);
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
        etName.setHint("Main Category name");
        etName.setInputType(InputType.TYPE_CLASS_TEXT | InputType.TYPE_TEXT_FLAG_CAP_SENTENCES);
        ll.addView(etName);

        EditText etFirstTopic = new EditText(this);
        etFirstTopic.setHint("First topic name (optional)");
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
        styleDialogEditTexts(etNum, etName, etFirstTopic);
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

            String defaultBanner = table.isGamingMode() ? LearningExcelTable.DEFAULT_GAMING_TOP_BANNER
                    : (table.isReadingMode() ? LearningExcelTable.DEFAULT_READING_TOP_BANNER
                    : (table.isGeneralStatsMode() ? LearningExcelTable.DEFAULT_GENERAL_TOP_BANNER : LearningExcelTable.DEFAULT_TOP_BANNER));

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
            styleDialogEditTexts(et);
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
                        table.setTopDateOverride(val.isEmpty() || val.equals(autoLine) ? "" : val);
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
            styleDialogEditTexts(et);
        } else {
            EditText etLabel = new EditText(this); etLabel.setText(table.getTopTotalLabel()); ll.addView(etLabel);
            EditText etTarget = new EditText(this); etTarget.setText(table.getTopTotalTarget()); ll.addView(etTarget);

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
            styleDialogEditTexts(etLabel, etTarget);
        }
    }

    private void showEditSubcategoryTextDialog(LearningSubcategory subcategory) {
        int pad = Math.round(16 * getResources().getDisplayMetrics().density);
        LinearLayout ll = new LinearLayout(this);
        ll.setOrientation(LinearLayout.VERTICAL);
        ll.setPadding(pad, pad, pad, pad);

        TextView lblNum = new TextView(this); lblNum.setText("#:"); ll.addView(lblNum);
        EditText etNum = new EditText(this); etNum.setText(subcategory.getNumber()); ll.addView(etNum);

        TextView lblName = new TextView(this); lblName.setText("Name:"); lblName.setPadding(0, pad / 2, 0, 0); ll.addView(lblName);
        EditText etName = new EditText(this);
        etName.setInputType(InputType.TYPE_CLASS_TEXT | InputType.TYPE_TEXT_FLAG_MULTI_LINE | InputType.TYPE_TEXT_FLAG_CAP_SENTENCES);
        etName.setText(subcategory.getName());
        ll.addView(etName);

        TextView lblOg = new TextView(this); lblOg.setText("Summary Label:"); lblOg.setPadding(0, pad / 2, 0, 0); ll.addView(lblOg);
        EditText etOg = new EditText(this); etOg.setText(subcategory.getOgolneLabel()); ll.addView(etOg);

        boolean hideOgolne = (activeSection == DailyStatSection.GAMING || activeSection == DailyStatSection.READING_BOOKS);
        if (hideOgolne) {
            lblOg.setVisibility(View.GONE);
            etOg.setVisibility(View.GONE);
        }

        AlertDialog dialog = new AlertDialog.Builder(this)
                .setTitle("Edit Item")
                .setView(ll)
                .setPositiveButton("Save", (d, w) -> {
                    subcategory.setNumber(etNum.getText().toString().trim());
                    subcategory.setName(etName.getText().toString().trim());
                    if (!hideOgolne) subcategory.setOgolneLabel(etOg.getText().toString().trim());
                    onStructuredTableMutated();
                })
                .setNegativeButton("Cancel", null)
                .create();
        dialog.show();
        ThemeHelper.styleAlertDialog(dialog);
        styleDialogLabels(lblNum, lblName, lblOg);
        styleDialogEditTexts(etNum, etName, etOg);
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

        EditText etNum = new EditText(this); etNum.setHint("Topic # (e.g. 7)"); ll.addView(etNum);
        EditText etName = new EditText(this);
        etName.setHint("Topic name");
        etName.setInputType(InputType.TYPE_CLASS_TEXT | InputType.TYPE_TEXT_FLAG_CAP_SENTENCES);
        ll.addView(etName);

        EditText etFirstAct = new EditText(this);
        etFirstAct.setHint("First activity name (optional)");
        etFirstAct.setText(activeSection == DailyStatSection.LEARNING ? "P+R" : "");
        ll.addView(etFirstAct);

        EditText etTarget = new EditText(this);
        etTarget.setHint("Target (e.g. 20', 4 str., or empty)");
        etTarget.setText("20'");
        ll.addView(etTarget);

        spCat.setOnItemSelectedListener(new AdapterView.OnItemSelectedListener() {
            @Override public void onItemSelected(AdapterView<?> parent, View view, int position, long id) {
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
                    LearningActivityRow row = new LearningActivityRow(
                            actName, null, Collections.singletonList(new LearningMetric(detectMetricTypeFromTarget(target), target)));
                    targetCat.getSubcategories().add(new LearningSubcategory(num, name, Collections.singletonList(row)));
                    targetCat.setCollapsed(false);
                    onStructuredTableMutated();
                })
                .setNegativeButton("Cancel", null)
                .create();
        dialog.show();
        ThemeHelper.styleAlertDialog(dialog);
        styleDialogEditTexts(etNum, etName, etFirstAct, etTarget);
    }

    private void showEditActivityDialog(
            LearningCategory category,
            LearningSubcategory subcategory,
            LearningActivityRow activity) {

        int pad = Math.round(16 * getResources().getDisplayMetrics().density);
        LinearLayout ll = new LinearLayout(this);
        ll.setOrientation(LinearLayout.VERTICAL);
        ll.setPadding(pad, pad, pad, pad);

        TextView lblName = new TextView(this); lblName.setText("Activity Name:"); ll.addView(lblName);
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
                                if (which == 0) showAddMetricSlotToActivityDialog(activity);
                                else if (which == 1 && idx > 0) {
                                    Collections.swap(acts, idx, idx - 1);
                                    onStructuredTableMutated();
                                } else if (which == 2 && idx >= 0 && idx < acts.size() - 1) {
                                    Collections.swap(acts, idx, idx + 1);
                                    onStructuredTableMutated();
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
        styleDialogLabels(lblName);
        styleDialogEditTexts(etName);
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
        styleDialogEditTexts(et);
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
        styleDialogEditTexts(et);
    }

    private void showEditSumaLabelDialog() {
        LearningExcelTable table = getActiveTable();
        int pad = Math.round(16 * getResources().getDisplayMetrics().density);
        LinearLayout ll = new LinearLayout(this);
        ll.setOrientation(LinearLayout.VERTICAL);
        ll.setPadding(pad, pad, pad, pad);

        EditText etLabel = new EditText(this); etLabel.setHint("Suma label"); etLabel.setText(table.getSumaLabel()); ll.addView(etLabel);
        EditText etTarget = new EditText(this); etTarget.setHint("Target (e.g. 3\", 4\", 20)"); etTarget.setText(table.getTopTotalTarget()); ll.addView(etTarget);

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
        styleDialogEditTexts(etLabel, etTarget);
    }

    private LearningMetric.MetricType detectMetricTypeFromTarget(String target) {
        if (target != null) {
            if (target.toLowerCase(Locale.ROOT).contains("str")) return LearningMetric.MetricType.PAGES;
            if (!target.trim().isEmpty() && !target.contains("'") && !target.contains("\"")) return LearningMetric.MetricType.COUNT;
        }
        return LearningMetric.MetricType.TIME;
    }

    // =========================================================================
    // CHAINED TIME / PAGES / COUNT DIALOG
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
        if (draft.getCustomText() != null) etCustomRaw.setText(draft.getCustomText());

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

        btnModeTime.setOnClickListener(v -> { draft.setType(LearningMetric.MetricType.TIME); refreshDialogUi.run(); });
        btnModePages.setOnClickListener(v -> { draft.setType(LearningMetric.MetricType.PAGES); refreshDialogUi.run(); });
        btnModeCount.setOnClickListener(v -> { draft.setType(LearningMetric.MetricType.COUNT); refreshDialogUi.run(); });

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
                isUpdatingFromCode[0] = true; etCustomRaw.setText(""); isUpdatingFromCode[0] = false;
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
            int totalToAdd = parseSafeInt(etHours.getText().toString()) * 60 + parseSafeInt(etMinutes.getText().toString());
            if (totalToAdd > 0) {
                draft.addEntry(totalToAdd);
                etHours.setText(""); etMinutes.setText("");
                isUpdatingFromCode[0] = true; etCustomRaw.setText(""); isUpdatingFromCode[0] = false;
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
                isUpdatingFromCode[0] = true; etCustomRaw.setText(""); isUpdatingFromCode[0] = false;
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
                isUpdatingFromCode[0] = true; etCustomRaw.setText(""); isUpdatingFromCode[0] = false;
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
            etHours.setText(""); etMinutes.setText(""); etNumVal.setText("");
            isUpdatingFromCode[0] = true; etCustomRaw.setText(""); isUpdatingFromCode[0] = false;
            refreshDialogUi.run();
        });

        etTarget.addTextChangedListener(new TextWatcher() {
            @Override public void beforeTextChanged(CharSequence s, int start, int count, int after) {}
            @Override public void onTextChanged(CharSequence s, int start, int before, int count) {
                draft.setTarget(s.toString()); refreshDialogUi.run();
            }
            @Override public void afterTextChanged(Editable s) {}
        });

        etCustomRaw.addTextChangedListener(new TextWatcher() {
            @Override public void beforeTextChanged(CharSequence s, int start, int count, int after) {}
            @Override public void onTextChanged(CharSequence s, int start, int before, int count) {
                if (isUpdatingFromCode[0]) return;
                draft.setCustomText(s.toString()); refreshDialogUi.run();
            }
            @Override public void afterTextChanged(Editable s) {}
        });

        AlertDialog dialog = new AlertDialog.Builder(this)
                .setTitle("Add Time / Progress")
                .setView(dialogView)
                .setPositiveButton("Save", (d, w) -> {
                    if (draft.getType() == LearningMetric.MetricType.TIME) flushPendingTimeInputs.run();
                    else flushPendingNumInputs.run();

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
        tvPath.setTextColor(primaryText);
        ((TextView) dialogView.findViewById(R.id.tvAddLearningModeLabel)).setTextColor(primaryText);
        ((TextView) dialogView.findViewById(R.id.tvQuickTimeLabel)).setTextColor(secondaryText);
        styleDialogEditTexts(etHours, etMinutes, etNumVal, etTarget, etCustomRaw);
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
                    if (which == 0) showEditSubcategoryTextDialog(subcategory);
                    else if (which == 1) showAddActivityDialog(category, subcategory);
                    else if (which == 2) { subcategory.setChecked(!subcategory.isChecked()); onStructuredTableMutated(); }
                    else if (which == 3 && idx > 0) { Collections.swap(subs, idx, idx - 1); onStructuredTableMutated(); }
                    else if (which == 4 && idx >= 0 && idx < subs.size() - 1) { Collections.swap(subs, idx, idx + 1); onStructuredTableMutated(); }
                    else if (which == 5) {
                        for (LearningActivityRow act : subcategory.getActivities()) {
                            for (LearningMetric m : act.getMetrics()) m.clearLogged();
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
            if (presetCategory != null && cats.get(i) == presetCategory) presetCatIdx = i;
        }
        ArrayAdapter<String> catAdapter = new ArrayAdapter<>(this, android.R.layout.simple_spinner_item, catNames);
        catAdapter.setDropDownViewResource(android.R.layout.simple_spinner_dropdown_item);
        spCat.setAdapter(catAdapter);
        spCat.setSelection(presetCatIdx);

        final List<LearningSubcategory> currentSubs = new ArrayList<>();
        spCat.setOnItemSelectedListener(new AdapterView.OnItemSelectedListener() {
            @Override public void onItemSelected(AdapterView<?> parent, View v, int position, long id) {
                currentSubs.clear();
                currentSubs.addAll(cats.get(position).getSubcategories());
                List<String> subNames = new ArrayList<>();
                int subIdx = 0;
                for (int i = 0; i < currentSubs.size(); i++) {
                    LearningSubcategory s = currentSubs.get(i);
                    subNames.add(s.getNumber() + ". " + s.getName());
                    if (presetSub != null && s == presetSub) subIdx = i;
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
                        LearningActivityRow newRow = new LearningActivityRow(
                                actName, null, Collections.singletonList(new LearningMetric(detectMetricTypeFromTarget(target), target)));
                        currentSubs.get(subPos).getActivities().add(newRow);
                        onStructuredTableMutated();
                    }
                })
                .setNegativeButton("Cancel", null)
                .create();
        dialog.show();
        ThemeHelper.styleAlertDialog(dialog);
        styleDialogEditTexts(etActName, etTarget);
    }

    private void showSumaBreakdownDialog() {
        LearningExcelTable table = getActiveTable();
        StringBuilder sb = new StringBuilder();
        String tgt = table.getTopTotalTarget();

        if (table.isReadingMode()) {
            int totalPages = table.getTotalPages();
            String expr = totalPages > 0 ? table.getFormattedPagesExpression() : "0";
            sb.append("Total Pages Read: ").append(expr);
            if (!tgt.isEmpty()) sb.append(" / ").append(tgt);
            sb.append(" str.\n\nBy Book:\n");
            boolean any = false;
            for (LearningCategory cat : table.getCategories()) {
                for (LearningSubcategory book : cat.getSubcategories()) {
                    if (book.getTotalPages() > 0 && !book.getActivities().isEmpty()) {
                        any = true;
                        sb.append("{{u2022}} ").append(book.getNumber()).append(". ").append(book.getName())
                          .append(": ").append(book.getActivities().get(0).getMetrics().get(0).getDisplayText()).append("\n");
                    }
                }
            }
            if (!any) sb.append("(No pages logged yet today)");
        } else {
            int totalMins = table.isGeneralStatsMode() ? table.getNaukaSubcategoriesMinutes() : table.getTotalMinutes();
            int totalPages = table.getTotalPages();
            String timeExpr = table.isGamingMode() && totalMins > 0
                    ? table.getFormattedTimeExpression()
                    : (totalMins > 0 ? StatsDurationParser.formatMinutes(totalMins) : "0'");
            sb.append("Total Time: ").append(timeExpr);
            if (!tgt.isEmpty()) sb.append(" / ").append(tgt);
            sb.append("\n");
            if (totalPages > 0) sb.append("Total Pages: ").append(totalPages).append(" str.\n");
            sb.append("\nBreakdown:\n");
            boolean any = false;
            for (LearningCategory cat : table.getCategories()) {
                if (table.isGamingMode()) {
                    for (LearningSubcategory g : cat.getSubcategories()) {
                        if (g.getTotalMinutes() > 0) {
                            any = true;
                            sb.append("{{u2022}} ").append(g.getNumber()).append(". ").append(g.getName())
                              .append(": ").append(StatsDurationParser.formatMinutes(g.getTotalMinutes())).append("\n");
                        }
                    }
                } else {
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
            }
            if (!any) sb.append("(No time or pages logged yet today)");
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

        EditText etLabel = new EditText(this); etLabel.setHint("Label"); etLabel.setText(table.getKomentarzLabel()); ll.addView(etLabel);
        EditText et = new EditText(this); et.setMinLines(3); et.setHint("Write comment..."); et.setText(table.getComment()); ll.addView(et);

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
        styleDialogEditTexts(etLabel, et);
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
    // READING BOOKS DIALOGS
    // =========================================================================

    private void showAddBookDialog() {
        if (currentReadingTable.getCategories().isEmpty()) {
            currentReadingTable.getCategories().add(new LearningCategory(1, "Ksi{{u0105}}{{u017C}}ki", "#4E6E8E", false, new ArrayList<>()));
        }
        List<LearningSubcategory> books = currentReadingTable.getCategories().get(0).getSubcategories();

        int pad = Math.round(16 * getResources().getDisplayMetrics().density);
        ScrollView sv = new ScrollView(this);
        LinearLayout ll = new LinearLayout(this);
        ll.setOrientation(LinearLayout.VERTICAL);
        ll.setPadding(pad, pad, pad, pad);
        sv.addView(ll);

        int nextNum = books.size() + 1;
        TextView lblNum = new TextView(this); lblNum.setText("Book #:"); ll.addView(lblNum);
        EditText etNum = new EditText(this); etNum.setInputType(InputType.TYPE_CLASS_NUMBER); etNum.setText(String.valueOf(nextNum)); ll.addView(etNum);

        TextView lblTitle = new TextView(this); lblTitle.setText("Book Title:"); lblTitle.setPadding(0, pad / 2, 0, 0); ll.addView(lblTitle);
        EditText etTitle = new EditText(this);
        etTitle.setHint("e.g. \"Clean Code\"");
        etTitle.setInputType(InputType.TYPE_CLASS_TEXT | InputType.TYPE_TEXT_FLAG_MULTI_LINE | InputType.TYPE_TEXT_FLAG_CAP_SENTENCES);
        ll.addView(etTitle);

        TextView lblPages = new TextView(this); lblPages.setText("Initial Pages Read (optional):"); lblPages.setPadding(0, pad / 2, 0, 0); ll.addView(lblPages);
        EditText etPages = new EditText(this); etPages.setHint("e.g. 5"); etPages.setInputType(InputType.TYPE_CLASS_NUMBER); ll.addView(etPages);

        TextView lblTarget = new TextView(this); lblTarget.setText("Target Pages:"); lblTarget.setPadding(0, pad / 2, 0, 0); ll.addView(lblTarget);
        EditText etTarget = new EditText(this); etTarget.setText("10"); ll.addView(etTarget);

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
                    if (initialPages > 0) metric.addEntry(initialPages);
                    books.add(new LearningSubcategory(num, title,
                            Collections.singletonList(new LearningActivityRow("", null, Collections.singletonList(metric)))));
                    onStructuredTableMutated();
                })
                .setNegativeButton("Cancel", null)
                .create();
        dialog.show();
        ThemeHelper.styleAlertDialog(dialog);
        styleDialogLabels(lblNum, lblTitle, lblPages, lblTarget);
        styleDialogEditTexts(etNum, etTitle, etPages, etTarget);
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
                    } else if (which == 1) showEditSubcategoryTextDialog(bookSub);
                    else if (which == 2) { bookSub.setChecked(!bookSub.isChecked()); onStructuredTableMutated(); }
                    else if (which == 3 && idx > 0) { Collections.swap(books, idx, idx - 1); onStructuredTableMutated(); }
                    else if (which == 4 && idx >= 0 && idx < books.size() - 1) { Collections.swap(books, idx, idx + 1); onStructuredTableMutated(); }
                    else if (which == 5) {
                        for (LearningActivityRow act : bookSub.getActivities()) {
                            for (LearningMetric m : act.getMetrics()) m.clearLogged();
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
    // GAMING DIALOGS
    // =========================================================================

    private void showAddGameDialog() {
        if (currentGamingTable.getCategories().isEmpty()) {
            currentGamingTable.getCategories().add(new LearningCategory(1, "Gry", "#595959", false, new ArrayList<>()));
        }
        List<LearningSubcategory> games = currentGamingTable.getCategories().get(0).getSubcategories();

        int pad = Math.round(16 * getResources().getDisplayMetrics().density);
        ScrollView sv = new ScrollView(this);
        LinearLayout ll = new LinearLayout(this);
        ll.setOrientation(LinearLayout.VERTICAL);
        ll.setPadding(pad, pad, pad, pad);
        sv.addView(ll);

        int nextNum = games.size() + 1;
        TextView lblNum = new TextView(this); lblNum.setText("Game #:"); ll.addView(lblNum);
        EditText etNum = new EditText(this); etNum.setInputType(InputType.TYPE_CLASS_NUMBER); etNum.setText(String.valueOf(nextNum)); ll.addView(etNum);

        TextView lblName = new TextView(this); lblName.setText("Game Name:"); lblName.setPadding(0, pad / 2, 0, 0); ll.addView(lblName);
        EditText etName = new EditText(this);
        etName.setHint("e.g. S2, CS2, GTAV");
        etName.setInputType(InputType.TYPE_CLASS_TEXT | InputType.TYPE_TEXT_FLAG_CAP_SENTENCES);
        ll.addView(etName);

        TextView lblTime = new TextView(this); lblTime.setText("Initial Time (optional):"); lblTime.setPadding(0, pad / 2, 0, 0); ll.addView(lblTime);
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

        TextView lblTarget = new TextView(this); lblTarget.setText("Target:"); lblTarget.setPadding(0, pad / 2, 0, 0); ll.addView(lblTarget);
        EditText etTarget = new EditText(this); etTarget.setText("x'"); ll.addView(etTarget);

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
                    if (totalMins > 0) metric.addEntry(totalMins);
                    games.add(new LearningSubcategory(num, name,
                            Collections.singletonList(new LearningActivityRow("", null, Collections.singletonList(metric)))));
                    onStructuredTableMutated();
                })
                .setNegativeButton("Cancel", null)
                .create();
        dialog.show();
        ThemeHelper.styleAlertDialog(dialog);
        styleDialogLabels(lblNum, lblName, lblTime, lblTarget);
        styleDialogEditTexts(etNum, etName, etHours, etMinutes, etTarget);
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
                    } else if (which == 1) showEditSubcategoryTextDialog(gameSub);
                    else if (which == 2) { gameSub.setChecked(!gameSub.isChecked()); onStructuredTableMutated(); }
                    else if (which == 3 && idx > 0) { Collections.swap(games, idx, idx - 1); onStructuredTableMutated(); }
                    else if (which == 4 && idx >= 0 && idx < games.size() - 1) { Collections.swap(games, idx, idx + 1); onStructuredTableMutated(); }
                    else if (which == 5) {
                        for (LearningActivityRow act : gameSub.getActivities()) {
                            for (LearningMetric m : act.getMetrics()) m.clearLogged();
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
    // CHECKLIST ITEM DIALOGS (HOBBY)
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
                case 1: showEditItemDialog(position, item, false); return true;
                case 2: item.setChecked(!item.isChecked()); onListMutated(); adapter.notifyItemChanged(position); return true;
                case 3: showEditItemDialog(position, null, true); return true;
                case 4: showEditItemDialog(position + 1, null, true); return true;
                case 5: if (position > 0) { Collections.swap(currentItems, position, position - 1); onListMutated(); adapter.notifyDataSetChanged(); } return true;
                case 6: if (position < currentItems.size() - 1) { Collections.swap(currentItems, position, position + 1); onListMutated(); adapter.notifyDataSetChanged(); } return true;
                case 7: confirmDeleteItem(position); return true;
                default: return false;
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

        tvTitle.setText(isInsertMode ? "Add item (" + activeSection.getDisplayName() + ")" : "Edit item (" + activeSection.getDisplayName() + ")");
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
                        if (targetIndex >= 0 && targetIndex <= currentItems.size()) currentItems.add(targetIndex, newItem);
                        else currentItems.add(newItem);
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
        styleDialogEditTexts(etText);
        int pText = AppSettings.getAppColorByKey(this, AppColorConfig.KEY_PRIMARY_TEXT);
        tvTitle.setTextColor(pText);
        cbChecked.setTextColor(pText);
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
        if (!isStructuredSection() || activeSection == DailyStatSection.GAMING || activeSection == DailyStatSection.READING_BOOKS) {
            menu.getMenu().add(0, 3, 2, "Import ColorNote .txt / Paste");
            menu.getMenu().add(0, 4, 3, "Copy list as ColorNote .txt");
        } else {
            menu.getMenu().add(0, 4, 3, "Copy " + activeSection.getDisplayName() + " as text");
        }
        menu.getMenu().add(0, 5, 4, "Save current as template");
        menu.getMenu().add(0, 6, 5, "Reset day to template");
        menu.getMenu().add(0, 7, 6, "Reset custom template to original");
        menu.getMenu().add(0, 8, 7, isStructuredSection() ? "Clear all logged entries" : "Uncheck all items");
        menu.getMenu().add(0, 9, 8, "UI Style (Dark / Excel / App Theme)");
        if (activeSection == DailyStatSection.GAMING) {
            menu.getMenu().add(0, 10, 9, "Re-number games (1..N)");
        } else if (activeSection == DailyStatSection.READING_BOOKS) {
            menu.getMenu().add(0, 10, 9, "Re-number books (1..N)");
        }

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
                    else if (activeSection == DailyStatSection.GAMING) GamingStorage.resetCustomTemplateToDefault(this);
                    else DailyStatsStorage.resetCustomTemplateToDefault(this, activeSection);
                    Toast.makeText(this, "Custom template cleared; original restored", Toast.LENGTH_SHORT).show();
                    return true;
                case 8: clearOrUncheckSection(); return true;
                case 9: showStylePickerDialog(); return true;
                case 10:
                    if (activeSection == DailyStatSection.READING_BOOKS) renumberBooks();
                    else renumberGames();
                    return true;
                default: return false;
            }
        });
        menu.show();
    }

    private void showStylePickerDialog() {
        String[] modes = new String[]{"Dark ColorNote Style (Default)", "Excel Table Colors", "App Theme Colors"};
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
                        for (LearningMetric m : act.getMetrics()) m.clearLogged();
                    }
                }
            }
            table.setComment("");
            onStructuredTableMutated();
        } else {
            for (DailyStatItem s : currentItems) s.setChecked(false);
            onListMutated();
            adapter.notifyDataSetChanged();
        }
    }

    private void copyFromPreviousDay() {
        String prevDate = MyDate.getPreviousDayDateSQLFriendlyFormat(currentSqlDate);
        if (activeSection == DailyStatSection.GENERAL_STATS) {
            if (!GeneralStatsStorage.hasSavedDay(this, prevDate)) { Toast.makeText(this, "No saved General stats on " + prevDate, Toast.LENGTH_SHORT).show(); return; }
            currentGeneralTable = GeneralStatsStorage.loadTable(this, prevDate).copyWithData();
            currentGeneralTable.setTopDateOverride("");
            onStructuredTableMutated();
            generalAdapter.setTable(currentGeneralTable, currentSqlDate);
            Toast.makeText(this, "Copied General stats from " + prevDate, Toast.LENGTH_SHORT).show();
            return;
        }
        if (activeSection == DailyStatSection.LEARNING) {
            if (!LearningExcelStorage.hasSavedDay(this, prevDate)) { Toast.makeText(this, "No saved Learning data on " + prevDate, Toast.LENGTH_SHORT).show(); return; }
            currentLearningTable = LearningExcelStorage.loadTable(this, prevDate).copyWithData();
            currentLearningTable.setTopDateOverride("");
            onStructuredTableMutated();
            learningAdapter.setTable(currentLearningTable, currentSqlDate);
            Toast.makeText(this, "Copied Learning from " + prevDate, Toast.LENGTH_SHORT).show();
            return;
        }
        if (activeSection == DailyStatSection.READING_BOOKS) {
            if (!ReadingBooksStorage.hasSavedDay(this, prevDate)) { Toast.makeText(this, "No saved Reading books on " + prevDate, Toast.LENGTH_SHORT).show(); return; }
            currentReadingTable = ReadingBooksStorage.loadTable(this, prevDate).copyWithData();
            currentReadingTable.setTopDateOverride("");
            onStructuredTableMutated();
            readingAdapter.setTable(currentReadingTable, currentSqlDate);
            Toast.makeText(this, "Copied Reading books from " + prevDate, Toast.LENGTH_SHORT).show();
            return;
        }
        if (activeSection == DailyStatSection.GAMING) {
            if (!GamingStorage.hasSavedDay(this, prevDate)) { Toast.makeText(this, "No saved Gaming data on " + prevDate, Toast.LENGTH_SHORT).show(); return; }
            currentGamingTable = GamingStorage.loadTable(this, prevDate).copyWithData();
            currentGamingTable.setTopDateOverride("");
            onStructuredTableMutated();
            gamingAdapter.setTable(currentGamingTable, currentSqlDate);
            Toast.makeText(this, "Copied Gaming from " + prevDate, Toast.LENGTH_SHORT).show();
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
            String txt = item.getText().replaceFirst("^(?:----------\\s+)?\\d{2}\\.\\d{2}\\.\\d{2}\\s*$", shortDate);
            cloned.add(new DailyStatItem(txt, item.isChecked()));
        }
        currentItems = cloned;
        onListMutated();
        adapter.setItems(currentItems);
        Toast.makeText(this, "Copied from " + prevDate, Toast.LENGTH_SHORT).show();
    }

    private void copySectionToClipboard() {
        String exported;
        if (activeSection == DailyStatSection.GENERAL_STATS) exported = GeneralStatsStorage.exportReadableText(currentSqlDate, currentGeneralTable);
        else if (activeSection == DailyStatSection.LEARNING) exported = LearningExcelStorage.exportReadableText(currentSqlDate, currentLearningTable);
        else if (activeSection == DailyStatSection.READING_BOOKS) exported = ReadingBooksStorage.exportReadableText(currentSqlDate, currentReadingTable);
        else if (activeSection == DailyStatSection.GAMING) exported = GamingStorage.exportReadableText(currentSqlDate, currentGamingTable);
        else exported = ColorNoteParser.export(currentItems);

        ClipboardManager clipboard = (ClipboardManager) getSystemService(Context.CLIPBOARD_SERVICE);
        if (clipboard != null) {
            clipboard.setPrimaryClip(ClipData.newPlainText(activeSection.getDisplayName(), exported));
            Toast.makeText(this, "Copied to clipboard!", Toast.LENGTH_SHORT).show();
        }
    }

    private void saveCurrentAsTemplate() {
        if (activeSection == DailyStatSection.GENERAL_STATS) GeneralStatsStorage.saveAsTemplate(this, currentGeneralTable);
        else if (activeSection == DailyStatSection.LEARNING) LearningExcelStorage.saveAsTemplate(this, currentLearningTable);
        else if (activeSection == DailyStatSection.READING_BOOKS) ReadingBooksStorage.saveAsTemplate(this, currentReadingTable);
        else if (activeSection == DailyStatSection.GAMING) GamingStorage.saveAsTemplate(this, currentGamingTable);
        else DailyStatsStorage.saveAsTemplate(this, activeSection, currentItems);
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
                    } else if (activeSection == DailyStatSection.GAMING) {
                        currentGamingTable = GamingStorage.resetDayToTemplate(this, currentSqlDate);
                        gamingAdapter.setTable(currentGamingTable, currentSqlDate);
                        syncGamingIntoGeneralStatsForCurrentDate();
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
                    if (activeSection == DailyStatSection.READING_BOOKS) {
                        LearningExcelTable imported = ReadingBooksStorage.importFromColorNoteText(raw);
                        if (imported.getTotalSubcategoryCount() == 0) { Toast.makeText(this, "No books found", Toast.LENGTH_SHORT).show(); return; }
                        currentReadingTable = imported;
                        onStructuredTableMutated();
                        readingAdapter.setTable(currentReadingTable, currentSqlDate);
                        Toast.makeText(this, "Imported " + imported.getTotalSubcategoryCount() + " books!", Toast.LENGTH_SHORT).show();
                        return;
                    }
                    if (activeSection == DailyStatSection.GAMING) {
                        LearningExcelTable imported = GamingStorage.importFromColorNoteText(raw);
                        if (imported.getTotalSubcategoryCount() == 0) { Toast.makeText(this, "No games found", Toast.LENGTH_SHORT).show(); return; }
                        currentGamingTable = imported;
                        onStructuredTableMutated();
                        gamingAdapter.setTable(currentGamingTable, currentSqlDate);
                        Toast.makeText(this, "Imported " + imported.getTotalSubcategoryCount() + " games!", Toast.LENGTH_SHORT).show();
                        return;
                    }
                    List<DailyStatItem> parsed = DailyStatsStorage.cleanLegacyDashes(ColorNoteParser.parse(raw));
                    if (parsed.isEmpty()) { Toast.makeText(this, "No checklist items found", Toast.LENGTH_SHORT).show(); return; }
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
        styleDialogEditTexts(etImport);
    }

    private void handlePickedTxtUri(@Nullable Uri uri) {
        if (uri == null || pendingImportEditText == null) return;
        try (InputStream is = getContentResolver().openInputStream(uri);
             BufferedReader reader = new BufferedReader(new InputStreamReader(is, StandardCharsets.UTF_8))) {
            StringBuilder sb = new StringBuilder();
            String line;
            while ((line = reader.readLine()) != null) sb.append(line).append("\n");
            String content = sb.toString();
            if (content.startsWith("\uFEFF")) content = content.substring(1);
            pendingImportEditText.setText(content);
            Toast.makeText(this, "File loaded! Tap Import to apply.", Toast.LENGTH_SHORT).show();
        } catch (Exception e) {
            Toast.makeText(this, "Failed to read file: " + e.getMessage(), Toast.LENGTH_SHORT).show();
        }
    }

    private void recalculateCurrentSectionHeader() {
        int mins = StatsDurationParser.sumItemsMinutes(activeSection, currentItems);
        String formatted = mins > 0 ? StatsDurationParser.formatMinutes(mins) : "";
        boolean updated = false;
        for (DailyStatItem item : currentItems) {
            if (item.getText().trim().startsWith("{{u0141}}{{u0105}}czny czas:")) {
                item.setText("{{u0141}}{{u0105}}czny czas:\n-> " + formatted + (activeSection == DailyStatSection.HOBBY ? "/20'" : ""));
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

    private void showSyncGeneralStatsDialog() {
        LearningExcelTable learningTable = (activeSection == DailyStatSection.LEARNING)
                ? currentLearningTable : LearningExcelStorage.loadTable(this, currentSqlDate);
        LearningExcelTable readingTable = (activeSection == DailyStatSection.READING_BOOKS)
                ? currentReadingTable : ReadingBooksStorage.loadTable(this, currentSqlDate);
        List<DailyStatItem> hobbyItems = (activeSection == DailyStatSection.HOBBY)
                ? currentItems : DailyStatsStorage.loadItems(this, currentSqlDate, DailyStatSection.HOBBY);
        LearningExcelTable gamingTable = (activeSection == DailyStatSection.GAMING)
                ? currentGamingTable : GamingStorage.loadTable(this, currentSqlDate);

        int learnMins = learningTable.getTotalMinutes();
        int hobbyMins = StatsDurationParser.extractSectionTotalMinutes(DailyStatSection.HOBBY, hobbyItems);
        int gamingMins = gamingTable.getTotalMinutes();
        int pages = readingTable.getTotalPages();

        int diffMins = learnMins - gamingMins;
        String learnStr = learnMins > 0 ? learningTable.getFormattedTimeExpression() : "";
        String hobbyStr = hobbyMins > 0 ? StatsDurationParser.formatMinutes(hobbyMins) : "";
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
                        recyclerView.setVisibility(View.GONE);
                        structuredRecyclerView.setVisibility(View.VISIBLE);
                        currentGeneralTable = GeneralStatsStorage.loadTable(this, currentSqlDate);
                        structuredRecyclerView.setAdapter(generalAdapter);
                    }
                    applySyncedValuesToStructuredGeneralStats(learningTable, readingTable, gamingTable, hobbyMins);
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
            LearningExcelTable readingTable,
            LearningExcelTable gamingTable,
            int hobbyMins) {

        GeneralStatsSyncHelper.syncLearningIntoGeneralStats(learningTable, currentGeneralTable);
        GeneralStatsSyncHelper.syncReadingIntoGeneralStats(readingTable, currentGeneralTable);
        GeneralStatsSyncHelper.syncGamingIntoGeneralStats(gamingTable, currentGeneralTable);

        currentGeneralTable.getCzasHobbyMetric().clearLogged();
        if (hobbyMins > 0) currentGeneralTable.getCzasHobbyMetric().addEntry(hobbyMins);

        for (LearningCategory cat : currentGeneralTable.getCategories()) {
            if (cat.getNumber() == 0) {
                for (LearningSubcategory sub : cat.getSubcategories()) {
                    if ("2".equals(sub.getNumber()) && !sub.getActivities().isEmpty()) {
                        for (LearningMetric m : sub.getActivities().get(0).getMetrics()) {
                            if (m.getType() == LearningMetric.MetricType.TIME) {
                                m.clearLogged();
                                if (hobbyMins > 0) m.addEntry(hobbyMins);
                                sub.setChecked(m.isTargetMet() || hobbyMins >= 20);
                                break;
                            }
                        }
                        break;
                    }
                }
                break;
            }
        }
    }
}
'@

Write-Host ""
Write-Host "=================================================================" -ForegroundColor Cyan
Write-Host " All 3 Reading books scripts applied cleanly!                    " -ForegroundColor Cyan
Write-Host "=================================================================" -ForegroundColor Cyan
Write-Host "Next step (verify unit tests & build):" -ForegroundColor Yellow
Write-Host "  cd ..\.." -ForegroundColor White
Write-Host "  .\gradlew.bat testDebugUnitTest assembleDebug" -ForegroundColor White
