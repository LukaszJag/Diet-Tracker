# ==============================================================================
# install_daily_stats.ps1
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

function Backup-TargetFile {
    param(
        [Parameter(Mandatory = $true)][string]$SourceFile,
        [Parameter(Mandatory = $true)][string]$AppRoot,
        [Parameter(Mandatory = $true)][string]$BackupRoot
    )
    $rel = $SourceFile.Substring($AppRoot.Length).TrimStart('\', '/')
    $dest = Join-Path $BackupRoot $rel
    $destDir = Split-Path -Parent $dest
    if (-not (Test-Path $destDir)) {
        New-Item -ItemType Directory -Path $destDir -Force | Out-Null
    }
    Copy-Item -Path $SourceFile -Destination $dest -Force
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
    throw "Could not locate Android app root directory. Checked relative '../../app' from '$ScriptDir' and '$FallbackAppRoot'."
}

Write-Host "Using App Root: $AppRoot" -ForegroundColor Cyan

# Existing files to patch
$ManifestPath   = Join-MultiPath $AppRoot @("src", "main", "AndroidManifest.xml")
$MainWindowPath = Join-MultiPath $AppRoot @("src", "main", "res", "layouts", "main", "layout", "main_window.xml")
$MainActPath    = Join-MultiPath $AppRoot @("src", "main", "java", "com", "lukaszjag", "diet_tracker_android", "gui", "main", "MainActivity.java")
$ThemeHelperPath= Join-MultiPath $AppRoot @("src", "main", "java", "com", "lukaszjag", "diet_tracker_android", "tools", "theme", "ThemeHelper.java")

foreach ($reqFile in @($ManifestPath, $MainWindowPath, $MainActPath, $ThemeHelperPath)) {
    if (-not (Test-Path $reqFile)) {
        throw "Required existing file not found: $reqFile"
    }
}

# 2. Backup existing files before editing
$Timestamp = Get-Date -Format "yyyyMMdd_HHmmss"
$BackupDir = Join-MultiPath $ScriptDir @("backups", "daily_stats_$Timestamp")
New-Item -ItemType Directory -Path $BackupDir -Force | Out-Null

foreach ($f in @($ManifestPath, $MainWindowPath, $MainActPath, $ThemeHelperPath)) {
    Backup-TargetFile -SourceFile $f -AppRoot $AppRoot -BackupRoot $BackupDir
}
Write-Host "[BACKUP] Created backup at $BackupDir" -ForegroundColor Yellow

# ==============================================================================
# 3. Create New Java Classes
# ==============================================================================

$ToolsPkgDir = Join-MultiPath $AppRoot @("src", "main", "java", "com", "lukaszjag", "diet_tracker_android", "tools", "daily_stats_tools")
$GuiPkgDir   = Join-MultiPath $AppRoot @("src", "main", "java", "com", "lukaszjag", "diet_tracker_android", "gui", "daily_stats")
$LayoutDir   = Join-MultiPath $AppRoot @("src", "main", "res", "layout")
$TestDir     = Join-MultiPath $AppRoot @("src", "test", "java", "com", "lukaszjag", "diet_tracker_android")

# --- DailyStatSection.java ---
Write-Utf8File -FilePath (Join-Path $ToolsPkgDir "DailyStatSection.java") -Content @'
package com.lukaszjag.diet_tracker_android.tools.daily_stats_tools;

public enum DailyStatSection {
    GENERAL_STATS("general_stats", "General stats"),
    LEARNING("learning", "Learning"),
    READING_BOOKS("reading_books", "Reading books"),
    HOBBY("hobby", "Hobby"),
    GAMING("gaming", "Gaming");

    private final String id;
    private final String displayName;

    DailyStatSection(String id, String displayName) {
        this.id = id;
        this.displayName = displayName;
    }

    public String getId() {
        return id;
    }

    public String getDisplayName() {
        return displayName;
    }

    public static DailyStatSection fromId(String id) {
        for (DailyStatSection s : values()) {
            if (s.id.equals(id)) {
                return s;
            }
        }
        return GENERAL_STATS;
    }
}
'@

# --- DailyStatItem.java ---
Write-Utf8File -FilePath (Join-Path $ToolsPkgDir "DailyStatItem.java") -Content @'
package com.lukaszjag.diet_tracker_android.tools.daily_stats_tools;

import org.json.JSONException;
import org.json.JSONObject;

import java.util.UUID;

public class DailyStatItem {
    private String id;
    private String text;
    private boolean checked;

    public DailyStatItem(String text, boolean checked) {
        this(UUID.randomUUID().toString(), text, checked);
    }

    public DailyStatItem(String id, String text, boolean checked) {
        this.id = (id != null && !id.trim().isEmpty()) ? id : UUID.randomUUID().toString();
        this.text = text != null ? text : "";
        this.checked = checked;
    }

    public String getId() {
        return id;
    }

    public void setId(String id) {
        this.id = id;
    }

    public String getText() {
        return text;
    }

    public void setText(String text) {
        this.text = text != null ? text : "";
    }

    public boolean isChecked() {
        return checked;
    }

    public void setChecked(boolean checked) {
        this.checked = checked;
    }

    public boolean isPureSeparatorLine() {
        if (text == null) return false;
        String trimmed = text.trim();
        return !trimmed.isEmpty() && trimmed.matches("^[-\\s]{5,}$");
    }

    public boolean isCategoryDividerLine() {
        if (text == null) return false;
        String trimmed = text.trim();
        return trimmed.matches("^(?:-\\s*->\\s*)?\\d+\\s*-{4,}.*")
                || trimmed.matches("^-{4,}.*-{4,}$");
    }

    public boolean isSummaryOrHeaderBlock() {
        if (text == null) return false;
        String trimmed = text.trim();
        if (isPureSeparatorLine() || isCategoryDividerLine()) return true;
        if (trimmed.matches("^-{4,}\\s*\\d{2}\\.\\d{2}\\.\\d{2}\\s*$")) return true;
        return trimmed.startsWith("Og{{u00F3}}lne\n")
                || trimmed.startsWith("Nauka\n")
                || trimmed.startsWith("Czas nauki:")
                || trimmed.startsWith("Nauka - Granie:")
                || trimmed.startsWith("{{u0141}}{{u0105}}czny czas:")
                || trimmed.startsWith("{{u0141}}{{u0105}}czna ilo{{u015B}}{{u0107}} stron:");
    }

    public JSONObject toJsonObject() {
        JSONObject obj = new JSONObject();
        try {
            obj.put("id", id);
            obj.put("text", text);
            obj.put("checked", checked);
        } catch (JSONException ignored) {}
        return obj;
    }

    public static DailyStatItem fromJsonObject(JSONObject obj) {
        if (obj == null) return null;
        String id = obj.optString("id", UUID.randomUUID().toString());
        String text = obj.optString("text", "");
        boolean checked = obj.optBoolean("checked", false);
        return new DailyStatItem(id, text, checked);
    }
}
'@

# --- ColorNoteParser.java ---
Write-Utf8File -FilePath (Join-Path $ToolsPkgDir "ColorNoteParser.java") -Content @'
package com.lukaszjag.diet_tracker_android.tools.daily_stats_tools;

import java.util.ArrayList;
import java.util.List;

public class ColorNoteParser {

    public static List<DailyStatItem> parse(String rawText) {
        List<DailyStatItem> items = new ArrayList<>();
        if (rawText == null || rawText.trim().isEmpty()) {
            return items;
        }

        String normalized = rawText.replace("\r\n", "\n").replace("\r", "\n");
        String[] lines = normalized.split("\n", -1);

        StringBuilder currentBlock = null;
        boolean currentChecked = false;

        for (String line : lines) {
            if (line.startsWith("--- START OF FILE") || line.startsWith("--- END OF FILE")) {
                continue;
            }

            boolean startsUnchecked = line.startsWith("[ ] ");
            boolean startsChecked = line.startsWith("[V] ") || line.startsWith("[v] ")
                    || line.startsWith("[X] ") || line.startsWith("[x] ");

            if (startsUnchecked || startsChecked) {
                if (currentBlock != null) {
                    items.add(new DailyStatItem(trimTrailingNewlines(currentBlock.toString()), currentChecked));
                }
                currentChecked = startsChecked;
                currentBlock = new StringBuilder(line.substring(4));
            } else if (currentBlock != null) {
                currentBlock.append("\n").append(line);
            } else if (!line.trim().isEmpty()) {
                currentChecked = false;
                currentBlock = new StringBuilder(line);
            }
        }

        if (currentBlock != null) {
            items.add(new DailyStatItem(trimTrailingNewlines(currentBlock.toString()), currentChecked));
        }

        return items;
    }

    public static String export(List<DailyStatItem> items) {
        StringBuilder sb = new StringBuilder();
        if (items == null) return "";
        for (int i = 0; i < items.size(); i++) {
            DailyStatItem item = items.get(i);
            sb.append(item.isChecked() ? "[V] " : "[ ] ").append(item.getText());
            if (i < items.size() - 1) {
                sb.append("\n");
            }
        }
        return sb.toString();
    }

    private static String trimTrailingNewlines(String input) {
        int end = input.length();
        while (end > 0 && input.charAt(end - 1) == '\n') {
            end--;
        }
        return input.substring(0, end);
    }
}
'@

# --- StatsDurationParser.java ---
Write-Utf8File -FilePath (Join-Path $ToolsPkgDir "StatsDurationParser.java") -Content @'
package com.lukaszjag.diet_tracker_android.tools.daily_stats_tools;

import java.util.List;
import java.util.Locale;
import java.util.regex.Matcher;
import java.util.regex.Pattern;

public class StatsDurationParser {

    private static final Pattern DURATION_TOKEN_PATTERN =
            Pattern.compile("([+-])?\\s*(?:(\\d+)\\s*\"(?:\\s*(\\d+)\\s*')?|(\\d+)\\s*')");
    private static final Pattern PLAIN_INT_PATTERN = Pattern.compile("(\\d+)");

    public static int parseDurationMinutes(String rawLine) {
        if (rawLine == null || rawLine.trim().isEmpty()) return 0;

        String cleaned = stripLeadingArrow(rawLine);

        int eqIdx = cleaned.lastIndexOf('=');
        if (eqIdx >= 0 && eqIdx + 1 < cleaned.length()) {
            String rhs = cleaned.substring(eqIdx + 1).trim();
            if (!rhs.isEmpty()) {
                cleaned = rhs;
            }
        }

        boolean hasTimeUnit = cleaned.contains("'") || cleaned.contains("\"");
        if (!hasTimeUnit) {
            return 0;
        }

        int slashIdx = cleaned.indexOf('/');
        String targetPart = cleaned;
        String denomPart = "";
        if (slashIdx >= 0) {
            targetPart = cleaned.substring(0, slashIdx).trim();
            denomPart = cleaned.substring(slashIdx + 1).trim();
            if (targetPart.isEmpty()) {
                return 0;
            }
            if (!(denomPart.contains("'") || denomPart.contains("\""))
                    && !(targetPart.contains("'") || targetPart.contains("\""))) {
                return 0;
            }
        }

        String[] parts = targetPart.split("\\+");
        int totalMinutes = 0;
        boolean parsedAny = false;

        for (String part : parts) {
            String p = part.trim();
            if (p.isEmpty()) continue;

            Matcher m = DURATION_TOKEN_PATTERN.matcher(p);
            if (m.find()) {
                int sign = "-".equals(m.group(1)) ? -1 : 1;
                int hours = 0;
                int mins = 0;
                if (m.group(2) != null) {
                    hours = safeInt(m.group(2));
                    if (m.group(3) != null) {
                        mins = safeInt(m.group(3));
                    }
                } else if (m.group(4) != null) {
                    mins = safeInt(m.group(4));
                }
                totalMinutes += sign * (hours * 60 + mins);
                parsedAny = true;
            } else if (slashIdx >= 0 && (denomPart.contains("'") || denomPart.contains("\""))) {
                Matcher plain = PLAIN_INT_PATTERN.matcher(p);
                if (plain.find()) {
                    int val = safeInt(plain.group(1));
                    totalMinutes += denomPart.contains("\"") && !denomPart.contains("'") ? val * 60 : val;
                    parsedAny = true;
                }
            }
        }

        return parsedAny ? totalMinutes : 0;
    }

    public static int parsePagesNumerator(String rawLine) {
        if (rawLine == null || rawLine.trim().isEmpty()) return 0;
        String cleaned = stripLeadingArrow(rawLine);
        if (cleaned.contains("'") || cleaned.contains("\"")) {
            return 0;
        }
        int eqIdx = cleaned.lastIndexOf('=');
        if (eqIdx >= 0 && eqIdx + 1 < cleaned.length()) {
            cleaned = cleaned.substring(eqIdx + 1).trim();
        }
        int slashIdx = cleaned.indexOf('/');
        String target = (slashIdx >= 0) ? cleaned.substring(0, slashIdx).trim() : cleaned.trim();
        if (target.isEmpty()) return 0;

        String[] parts = target.split("\\+");
        int sum = 0;
        for (String p : parts) {
            Matcher m = PLAIN_INT_PATTERN.matcher(p.trim());
            if (m.find()) {
                sum += safeInt(m.group(1));
            }
        }
        return sum;
    }

    public static String formatMinutes(int totalMinutes) {
        if (totalMinutes == 0) return "0'";
        String sign = totalMinutes < 0 ? "-" : "";
        int abs = Math.abs(totalMinutes);
        int hours = abs / 60;
        int mins = abs % 60;
        if (hours > 0 && mins > 0) {
            return String.format(Locale.US, "%s%d\"%d'", sign, hours, mins);
        } else if (hours > 0) {
            return String.format(Locale.US, "%s%d\"", sign, hours);
        } else {
            return String.format(Locale.US, "%s%d'", sign, mins);
        }
    }

    public static String formatSignedMinutes(int diffMinutes) {
        if (diffMinutes > 0) {
            return "+" + formatMinutes(diffMinutes);
        }
        return formatMinutes(diffMinutes);
    }

    public static int extractSectionTotalMinutes(DailyStatSection section, List<DailyStatItem> items) {
        if (items == null || items.isEmpty()) return 0;

        for (DailyStatItem item : items) {
            String text = item.getText();
            if (text != null && text.trim().startsWith("{{u0141}}{{u0105}}czny czas:")) {
                String[] lines = text.split("\n");
                for (int i = 1; i < lines.length; i++) {
                    int mins = parseDurationMinutes(lines[i]);
                    if (mins > 0) return mins;
                }
            }
        }

        return sumItemsMinutes(section, items);
    }

    public static int sumItemsMinutes(DailyStatSection section, List<DailyStatItem> items) {
        if (items == null) return 0;
        int total = 0;
        for (DailyStatItem item : items) {
            if (item.isSummaryOrHeaderBlock()) continue;
            total += extractItemMinutes(section, item.getText());
        }
        return total;
    }

    public static int extractItemMinutes(DailyStatSection section, String text) {
        if (text == null || text.trim().isEmpty()) return 0;
        String[] lines = text.split("\n");

        if (section == DailyStatSection.LEARNING) {
            int summaryStart = -1;
            for (int i = 0; i < lines.length; i++) {
                String t = lines[i].trim();
                if (t.contains("Og{{u00F3}}lnie:") || t.contains("{{u0141}}{{u0105}}czny czas:") || t.contains("{{u0141}}{{u0105}}czne czas:")) {
                    summaryStart = i;
                }
            }
            if (summaryStart >= 0) {
                int sum = 0;
                for (int i = summaryStart + 1; i < lines.length; i++) {
                    sum += parseDurationMinutes(lines[i]);
                }
                if (sum > 0) return sum;
            }
        }

        int sum = 0;
        for (String line : lines) {
            String t = line.trim();
            if (t.startsWith("->") || t.startsWith("-->") || t.startsWith("- ->")) {
                sum += parseDurationMinutes(t);
            }
        }
        return sum;
    }

    public static int extractReadingTotalPages(List<DailyStatItem> items) {
        if (items == null || items.isEmpty()) return 0;

        for (DailyStatItem item : items) {
            String text = item.getText();
            if (text != null && text.trim().startsWith("{{u0141}}{{u0105}}czna ilo{{u015B}}{{u0107}} stron:")) {
                String[] lines = text.split("\n");
                for (int i = 1; i < lines.length; i++) {
                    int pages = parsePagesNumerator(lines[i]);
                    if (pages > 0) return pages;
                }
            }
        }

        return sumReadingBooksPages(items);
    }

    public static int sumReadingBooksPages(List<DailyStatItem> items) {
        if (items == null) return 0;
        int total = 0;
        for (DailyStatItem item : items) {
            if (item.isSummaryOrHeaderBlock()) continue;
            String[] lines = item.getText().split("\n");
            for (String line : lines) {
                String t = line.trim();
                if (t.startsWith("->") || t.startsWith("-->") || t.startsWith("- ->")) {
                    total += parsePagesNumerator(t);
                }
            }
        }
        return total;
    }

    private static String stripLeadingArrow(String raw) {
        String s = raw.trim();
        s = s.replaceFirst("^-{1,2}\\s*->\\s*", "");
        s = s.replaceFirst("^-->\\s*", "");
        s = s.replaceFirst("^->\\s*", "");
        return s.trim();
    }

    private static int safeInt(String val) {
        try {
            return Integer.parseInt(val.trim());
        } catch (Exception e) {
            return 0;
        }
    }
}
'@

# --- DailyStatsTemplateProvider.java ---
Write-Utf8File -FilePath (Join-Path $ToolsPkgDir "DailyStatsTemplateProvider.java") -Content @'
package com.lukaszjag.diet_tracker_android.tools.daily_stats_tools;

import java.text.SimpleDateFormat;
import java.util.ArrayList;
import java.util.Date;
import java.util.List;
import java.util.Locale;

public class DailyStatsTemplateProvider {

    public static final String DATE_PLACEHOLDER = "{DATE_SHORT}";

    public static String formatSqlDateToShort(String sqlDate) {
        if (sqlDate == null || sqlDate.length() < 10) {
            return new SimpleDateFormat("dd.MM.yy", Locale.US).format(new Date());
        }
        try {
            SimpleDateFormat in = new SimpleDateFormat("yyyy-MM-dd", Locale.US);
            SimpleDateFormat out = new SimpleDateFormat("dd.MM.yy", Locale.US);
            Date parsed = in.parse(sqlDate.substring(0, 10));
            return parsed != null ? out.format(parsed) : sqlDate;
        } catch (Exception e) {
            return sqlDate;
        }
    }

    public static List<DailyStatItem> instantiateTemplate(List<DailyStatItem> template, String sqlDate) {
        String shortDate = formatSqlDateToShort(sqlDate);
        List<DailyStatItem> result = new ArrayList<>();
        for (DailyStatItem item : template) {
            String resolvedText = item.getText().replace(DATE_PLACEHOLDER, shortDate);
            resolvedText = resolvedText.replaceFirst(
                    "^(----------\\s+)\\d{2}\\.\\d{2}\\.\\d{2}\\s*$",
                    "$1" + shortDate
            );
            result.add(new DailyStatItem(resolvedText, item.isChecked()));
        }
        return result;
    }

    public static List<DailyStatItem> getDefaultTemplate(DailyStatSection section) {
        switch (section) {
            case GENERAL_STATS:
                return buildGeneralStatsTemplate();
            case LEARNING:
                return buildLearningTemplate();
            case READING_BOOKS:
                return buildReadingBooksTemplate();
            case HOBBY:
                return buildHobbyTemplate();
            case GAMING:
                return buildGamingTemplate();
            default:
                return new ArrayList<>();
        }
    }

    private static DailyStatItem item(String text) {
        return new DailyStatItem(text, false);
    }

    private static List<DailyStatItem> buildGeneralStatsTemplate() {
        List<DailyStatItem> list = new ArrayList<>();
        list.add(item("--------------------------------------------------------------------"));
        list.add(item("---------- " + DATE_PLACEHOLDER));
        list.add(item("--------------------------------------------------------------------"));
        list.add(item("Czas nauki:\n-> \nCzas hobby:\n-> \nIlo{{u015B}}{{u0107}} przeczytanych stron:\n-> \nCzas grania:\n-> "));
        list.add(item("--------------------------------------------------------------------"));
        list.add(item("Nauka - Granie:\n-> \n-> \n\nR{{u00F3}}{{u017C}}nica:\n-> "));
        list.add(item("--------------------------------------------------------------------"));
        list.add(item("Og{{u00F3}}lne\n- - -> 0/2"));
        list.add(item("1. Czytanie ksi{{u0105}}{{u017C}}ek -> /20str"));
        list.add(item("2. Hobby -> /20'"));
        list.add(item("--------------------------------------------------------------------"));
        list.add(item("Nauka\n- - -> 0/39"));

        list.add(item("1 -------------------------------------------------------------------- Java ecosystem"));
        list.add(item("1. Java:\n-> /4 str.\n-> /20'"));
        list.add(item("2. Spring\n-> /4str.\n-> /20'\n-> /2"));
        list.add(item("3. JUnit:\n-> /4 str.\n-> /20'"));
        list.add(item("4. Android:\n-> /4 str\n-> /20'"));
        list.add(item("5. Java {{u2013}} Web Scraping\n-> /4str.\n-> /20'"));
        list.add(item("6. Java - Diet Tracker \nWprowadzi{{u0107}} dni:\n-> /4 dni\n-> /20'"));

        list.add(item("2 -------------------------------------------------------------------- Frontend"));
        list.add(item("1. HTML, CSS:.\n-> /20'\n-> /2"));
        list.add(item("2. JavaScript:\n-> /20'"));

        list.add(item("3 -------------------------------------------------------------------- Cloud and Infrastructure"));
        list.add(item("1. Linux:\n-> /2\n-> /4str.\n-> /20'"));
        list.add(item("2. PowerShell:\n-> /4str.\n-> /20'"));
        list.add(item("3. Network:\n-> /2\n-> /4 str.\n-> /20'"));
        list.add(item("4. Cloud:\n-> /2\n-> /4 str.\n-> /20'"));
        list.add(item("5. Windows Server:\n-> /4str.\n-> /20'"));
        list.add(item("6. Windows:\n-> /20'"));
        list.add(item("7. Containers:\n-> /20'"));
        list.add(item("8. SCCM - System Center Configuration Manager \n(MECM - Microsoft Endpoint Configuration Manager):\n-> /20'"));

        list.add(item("4 -------------------------------------------------------------------- Gamedev"));
        list.add(item("1. UE5 - w{{u0142}}asne projekty:\n-> /20'"));

        list.add(item("5 -------------------------------------------------------------------- Computer Science"));
        list.add(item("1. Algorytmy:\n-> /20'"));
        list.add(item("2. General IT Knowledge:\n-> /2\n-> /20'"));

        list.add(item("6 -------------------------------------------------------------------- Soft Skills"));
        list.add(item("1. Szukanie pracy \n-> /20'"));
        list.add(item("2. Japo{{u0144}}ski:\nBusuu\nlub\nDuolingo\n-> /3\nlub\n-> /15"));
        list.add(item("3. Angielski:\n-> /20'"));

        list.add(item("7 -------------------------------------------------------------------- Versatile Frameworks"));
        list.add(item("1. Python:\n-> /20'"));
        list.add(item("2. .NET(C#):\n-> /20'"));

        list.add(item("8 -------------------------------------------------------------------- WSB"));
        list.add(item("1. WSB \n-> /20'"));

        list.add(item("9 -------------------------------------------------------------------- Certs"));
        list.add(item("1. CompTIA A+:\n-> /20'"));
        list.add(item("2. CompTIA Network +:\n-> /20'"));
        list.add(item("3. CompTIA Linux +:\n-> /20'"));

        list.add(item("10 -------------------------------------------------------------------- Backend"));
        list.add(item("x"));

        list.add(item("11 -------------------------------------------------------------------- Microsoft Office"));
        list.add(item("1. Microsoft Office:\n-> /20'"));

        list.add(item("12 --------------------------------------------------------------------  Low-Level Languages"));
        list.add(item("1. C:\n-> /20'"));
        list.add(item("2. C++:\n-> /20'"));

        list.add(item("13 -------------------------------------------------------------------- Dev Tools"));
        list.add(item("1. Git:\n-> /20'"));
        list.add(item("2. Jira:\n-> /20'"));
        list.add(item("3. Postman:\n-> /20'"));

        list.add(item("14 -------------------------------------------------------------------- AI & Machine Learning"));
        list.add(item("1. AI Assistants:\n-> /20'"));
        list.add(item("2. Machine Learning Basics:\n-> /4str.\n-> /20'"));

        list.add(item("16 -------------------------------------------------------------------- Data and Business Intelligence"));
        list.add(item("1. Power BI:\n-> /20'"));
        list.add(item("2. SQL:\n-> /20'"));

        return list;
    }

    private static List<DailyStatItem> buildLearningTemplate() {
        List<DailyStatItem> list = new ArrayList<>();
        list.add(item("------------------------ Nauka - G{{u0142}}{{u00F3}}wne ----------------------------"));
        list.add(item("---------- " + DATE_PLACEHOLDER));
        list.add(item("{{u0141}}{{u0105}}czny czas:\n-> /3\""));

        list.add(item("- -> 1 ------------------------------------------------------------------------------ Java ecosystem"));
        list.add(item("1. Java:\nKsi{{u0105}}{{u017C}}ka - ???:\n-> /4 str.\n-> /20'\n\nP+R:\n-> /20'\n\nOg{{u00F3}}lnie:\n-> /4 str.\n-> /20'"));
        list.add(item("2. Spring:\nKsi{{u0105}}{{u017C}}ka - \"Spring Start Here - Laurentiu Splica\" :\n-> /4 str.\n-> /20'\n\nUdemy :\n-> /2\n-> /x'\n\nP+R:\n-> /20'\n\nOg{{u00F3}}lnie:\n-> /4 str\n-> /20'\n-> /2"));
        list.add(item("3. JUnit:\nKsi{{u0105}}{{u017C}}ka -Spring Start Here:\n-> /4 str.\n-> /20'\n\nUdemy:\n-> /2\n-> /20'\n\nP+R:\n-> /20'\n\nOg{{u00F3}}lnie:\n-> /4str.\n-> /20'"));
        list.add(item("4. Android:\nKsi{{u0105}}{{u017C}}ka - Android Programming for Beginners 3rd Edition:\n-> /4 str.\n-> /20'\n\nP+R:\n-> /20'\n\n-> Og{{u00F3}}lnie:\n--> /4str.\n--> /20'"));
        list.add(item("5. Java {{u2013}} Web Scraping:\nKsi{{u0105}}{{u017C}}ka ???:\n-> /8 str.\n-> /20'\n\nYoutube-scraper:\n-> /20'\n\nJob-finder:\n-> /20'\n\nFirefox Bookmarks Manager:\n-> /20'\n\nP+R:\n-> /20'\n\n-> Og{{u00F3}}lnie:\n--> /8str.\n--> /20'"));
        list.add(item("6. Java Diet Tracker:\nWype{{u0142}}nione dni:\n-> /4 dni\nCzas:\n-> /20'\n\nAndroid version:\n-> /20'\n\nOg{{u00F3}}lnie:\n-> /4 dni\n-> /20'"));

        list.add(item("- -> 2 ------------------------------------------------------------------------------ Frontend"));
        list.add(item("1. HTML, CSS ->\nUdemy:\n-> /2\n-> /20'\n\nP+R:\n-> /20'\n\nOg{{u00F3}}lnie:\n-> /2\n-> /20'"));
        list.add(item("2. JavaScript:\nKsi{{u0105}}{{u017C}}ka - ???:\n-> /4 str.\n-> /20'\n\nP+R:\n-> /20'\n\n-> Og{{u00F3}}lnie:\n--> /4str.\n--> /20'"));

        list.add(item("- -> 3 ------------------------------------------------------------------------------ Cloud and Infrastructure"));
        list.add(item("1. Linux:\nCompTIA Linux+ - Udemy:\n-> /2\n-> /x'\n\nKsi{{u0105}}{{u017C}}ka - ???:\n-> /4 str.\n-> /20'\n\nP+R:\n-> /20'\n\nOg{{u00F3}}lnie:\n-> /2\n-> /4 str.\n-> /20'"));
        list.add(item("2. PowerShell\nKsi{{u0105}}{{u017C}}ka - \"PowerShell Scripting in a Month\":\n-> /4 str\n-> /20'\n\nP+R:\n-> /20'\n\nOg{{u00F3}}lnie:\n-> /4str.\n-> /20'"));
        list.add(item("3. Network:\nCompTIA Network+:\n-> /2\n-> /20'\n\nKsi{{u0105}}{{u017C}}ka - ???:\n-> /4 str.\n-> /20'\n\nP+R:\n-> /20'\n\n-> Og{{u00F3}}lnie:\n--> /2\n--> /4 str.\n--> /20'"));
        list.add(item("4. Cloud:\nCompTIA Cloud +:\n-> /2\n-> /x'\n\nCloud Providers:\n-> /20'\n\nKsi{{u0105}}{{u017C}}ka -???:\n-> /4 str.\n-> /20'\n\nP+R:\n-> /20'\n\nOg{{u00F3}}lnie:\n-> /2\n-> /4 str\n-> /20'"));
        list.add(item("5. Windows Server:\nKsi{{u0105}}{{u017C}}ka:\n-> /4str.\n-> /20'\n\nP+R:\n-> /20'\n\nOg{{u00F3}}lnie:\n- -> /4str.\n- -> /20'"));
        list.add(item("6. Windows:\nP+R:\n-> /20'\n\nOg{{u00F3}}lnie:\n- -> /20'"));
        list.add(item("7. Containers:\nDocker:\n-> /20'\n\nKubernetes:\n-> /20'\n\nP+R:\n-> /20'\n\nOg{{u00F3}}lnie:\n-> /20'"));
        list.add(item("8. SCCM - System Center Configuration Manager \n(MECM - Microsoft Endpoint Configuration Manager):\nP+R:\n-> /20'"));

        list.add(item("- -> 4 ------------------------------------------------------------------------------ Gamedev"));
        list.add(item("1.UE5:\nTanks wars\n-> /x'\n\nSpace Invaders\n-> /x'\n\nPong:\n-> /x'\n\nSandbox:\n-> /x'\n\nProjekty z githuba:\n-> /x'\n\nP+R:\n-> /20'\n\n{{u0141}}{{u0105}}czny czas:\n-> /20'"));

        list.add(item("- -> 5 ------------------------------------------------------------------------------ Computer Science"));
        list.add(item("1. Algorytmy:\n-> Codin game:\n--> /20'\n\n-> Spoj:\n--> /20'\n\n-> Codewars\n--> /20'\n\n-> P+R:\n-> /20'\n\n-> Og{{u00F3}}lnie:\n--> /20'"));
        list.add(item("2. General IT Knowledge:\nCompTIA A+ - Udemy:\n-> /2\n-> /20'\n\nP+R:\n-> /20'\n\nOg{{u00F3}}lnie:\n- -> /2 \n- -> /20'"));

        list.add(item("- -> 6 ------------------------------------------------------------------------------ Soft Skills"));
        list.add(item("1. Szukanie pracy:\nSzukanie ofert:\n-> /20'\n\nPrzygotowanie CV:\n-> /20'\n\nPortfolio:\n-> /20'\n\nAplikowanie:\n-> /20'\n\nP+R:\n-> /20'\n\nInne:\n-> /x'\n\n{{u0141}}{{u0105}}czny czas:\n - -> /20'"));
        list.add(item("2. Japo{{u0144}}ski:\nBusuu:\n-> /2\n-> /x' \n\nDuolingo:\n-> /2\n-> /20'\n\nP+R:\n-> /20'\n\nOg{{u00F3}}lnie:\n-> /2\n-> /20'"));
        list.add(item("3. Angielski:\nP+R:\n-> /20'\n\nOg{{u00F3}}lnie:\n-> /20'"));

        list.add(item("- -> 7 ------------------------------------------------------------------------------ Versatile Frameworks"));
        list.add(item("1. Python:\nP+R:\n-> /20'\n\nOg{{u00F3}}lnie:\n-> /20'"));
        list.add(item("2. .NET(C#):\nP+R:\n-> /20'\n\nOg{{u00F3}}lnie:\n-> /20'"));

        list.add(item("- -> 8 ------------------------------------------------------------------------------ WSB"));
        list.add(item("1. WSB:\nBazy danych i Big Data:\n-> /20'\n\nUs{{u0142}}ugi (...)Chmurze:\n-> /20'\n\nProjekt kierunkowy:\n-> /20'\n\nArchitektura system{{u00F3}}w komputerowych:\n-> /20'\n\n-> P+R:\n-> /20'\n\nOg{{u00F3}}lnie:\n-> /20'"));

        list.add(item("- -> 9 ------------------------------------------------------------------------------ Certs"));
        list.add(item("1. CompTIa A+:\nP+R:\n-> /20'\n\nOg{{u00F3}}lnie:\n- -> /20'"));
        list.add(item("2. CompTIA Network +:\nP+R:\n-> /20'\n\nOg{{u00F3}}lnie:\n- -> /20'"));
        list.add(item("3. CompTIA Linux +:\nP+R:\n-> /20'\n\nOg{{u00F3}}lnie:\n- -> /20'"));

        list.add(item("- -> 10 ------------------------------------------------------------------------------ Backend"));
        list.add(item("x"));

        list.add(item("- -> 11 ------------------------------------------------------------------------------ Microsoft Office"));
        list.add(item("1. Excel:\n-> /20'\n\nWord:\n-> /20'\n\nPowerPoint:\n-> /20'\n\nOneNote:\n-> /20'\n\nOutlook:\n-> /20'\n\nP+R:\n-> /20'\n\nOg{{u00F3}}lnie:\n- -> /20'"));

        list.add(item("- -> 12 ------------------------------------------------------------------------------ Low-Level Languages"));
        list.add(item("1. C:\nP+R:\n-> /20'\n\nOg{{u00F3}}lnie:\n- -> /20'"));
        list.add(item("2. C++:\nP+R:\n-> /20'\n\nOg{{u00F3}}lnie:\n- -> /20'"));

        list.add(item("- -> 13 ------------------------------------------------------------------------------ Dev Tools"));
        list.add(item("1. Git:\nP+R:\n-> /20'"));
        list.add(item("2. Jira:\nP+R:\n-> /20'"));
        list.add(item("3. Postman?"));

        list.add(item("- -> 14 ------------------------------------------------------------------------------ AI & Machine Learning"));
        list.add(item("1. AI Assistants:\nP+R:\n-> /20'\n\nOg{{u00F3}}lnie:\n- -> /20'"));
        list.add(item("2. Machine Learning Basics:\nKsi{{u0105}}{{u017C}}ka - ???:\n-> /4 str.\n-> /20'\n\nP+R:\n-> /20'\n\nOg{{u00F3}}lnie:\n-> /4 str.\n-> /20'"));

        list.add(item("- -> 16 ------------------------------------------------------------------------------ Data and Business Intelligence"));
        list.add(item("1. Power BI:\nP+R:\n-> /20'\n\nOg{{u00F3}}lnie:\n- -> /20'"));
        list.add(item("2. SQL:\nP+R:\n-> /20'\n\nOg{{u00F3}}lnie:\n- -> /20'"));

        return list;
    }

    private static List<DailyStatItem> buildReadingBooksTemplate() {
        List<DailyStatItem> list = new ArrayList<>();
        list.add(item("------------------------------------------------------------------------------"));
        list.add(item("----------------- Czytanie ksi{{u0105}}{{u017C}}ek -----------------------"));
        list.add(item("---------- " + DATE_PLACEHOLDER));
        list.add(item("{{u0141}}{{u0105}}czna ilo{{u015B}}{{u0107}} stron:\n-> /20"));
        list.add(item("------------------------------------------------------------------------------"));
        list.add(item("1. \"Pu{{u0142}}apki my{{u015B}}lenia. O my{{u015B}}leniu szybkim i wolnym\"\n-> /10"));
        list.add(item("2. \"Ci sprytni S{{u0142}}owianie\"\n-> /10"));
        list.add(item("3. \"Przypadki Robinsona Kruzoe\"\n-> /10"));
        list.add(item("4. \"Blade Runner. Czy androidy marz{{u0105}} o elektrycznych owcach? \"\n-> /10"));
        list.add(item("5. \" Ludzie bezdomni \"\n-> /10"));
        list.add(item("6. \"Duch w sieci. Moje przygody jako najbardziej poszukiwanego hakera wszech czas{{u00F3}}w\"\n-> /10"));
        list.add(item("7. \" Z{{u0142}}oto, banki, ludzie - kr{{u00F3}}tka historia pieni{{u0105}}dza\"\n-> /10"));
        list.add(item("8. \"Umys{{u0142}} nieracjonalny\"\n-> /10"));
        list.add(item("9. \"Milion ma{{u0142}}ych kawa{{u0142}}k{{u00F3}}w\"\n-> /10"));
        list.add(item("10. \"Ekstremista\"\n-> /10"));
        list.add(item("-----------------------------------------------------------------------------------"));
        return list;
    }

    private static List<DailyStatItem> buildHobbyTemplate() {
        List<DailyStatItem> list = new ArrayList<>();
        list.add(item("------------------------------------------------------------------------------"));
        list.add(item("------------------------- Hobby ------------------------------"));
        list.add(item("---------- " + DATE_PLACEHOLDER));
        list.add(item("{{u0141}}{{u0105}}czny czas:\n-> /20'"));
        list.add(item("------------------------------------------------------------------------------"));
        list.add(item("1. Hobby 1:\n-> /20'"));
        list.add(item("2. Hobby 2:\n-> /20'"));
        list.add(item("------------------------------------------------------------------------------"));
        return list;
    }

    private static List<DailyStatItem> buildGamingTemplate() {
        List<DailyStatItem> list = new ArrayList<>();
        list.add(item("------------------------------------------------------------------------------"));
        list.add(item("------------------------- Granie -----------------------------"));
        list.add(item("---------- " + DATE_PLACEHOLDER));
        list.add(item("{{u0141}}{{u0105}}czny czas:\n-> "));
        list.add(item("------------------------------------------------------------------------------"));
        list.add(item("1. Gra 1:\n-> "));
        list.add(item("2. Gra 2:\n-> "));
        list.add(item("------------------------------------------------------------------------------"));
        return list;
    }
}
'@

# --- DailyStatsStorage.java ---
Write-Utf8File -FilePath (Join-Path $ToolsPkgDir "DailyStatsStorage.java") -Content @'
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

    public static boolean isOriginalDarkStyle(Context context) {
        SharedPreferences prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE);
        return prefs.getBoolean(KEY_ORIGINAL_DARK_STYLE, true);
    }

    public static void setOriginalDarkStyle(Context context, boolean enabled) {
        context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
                .edit()
                .putBoolean(KEY_ORIGINAL_DARK_STYLE, enabled)
                .apply();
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

# --- DailyStatAdapter.java ---
Write-Utf8File -FilePath (Join-Path $GuiPkgDir "DailyStatAdapter.java") -Content @'
package com.lukaszjag.diet_tracker_android.gui.daily_stats;

import android.content.Context;
import android.graphics.Color;
import android.graphics.Paint;
import android.text.SpannableString;
import android.text.Spanned;
import android.text.style.ForegroundColorSpan;
import android.view.LayoutInflater;
import android.view.View;
import android.view.ViewGroup;
import android.widget.ImageButton;
import android.widget.TextView;

import androidx.annotation.NonNull;
import androidx.recyclerview.widget.RecyclerView;

import com.lukaszjag.diet_tracker_android.R;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.DailyStatItem;
import com.lukaszjag.diet_tracker_android.tools.settings.AppColorConfig;
import com.lukaszjag.diet_tracker_android.tools.settings.AppSettings;

import java.util.ArrayList;
import java.util.List;
import java.util.regex.Matcher;
import java.util.regex.Pattern;

public class DailyStatAdapter extends RecyclerView.Adapter<DailyStatAdapter.ViewHolder> {

    private static final Pattern DATE_LINE_PATTERN = Pattern.compile("^-{4,}\\s*(\\d{2}\\.\\d{2}\\.\\d{2})\\s*$");

    public interface OnItemInteractionListener {
        void onItemClick(int position, DailyStatItem item);
        void onItemMenuClick(View anchor, int position, DailyStatItem item);
        void onItemLongClick(int position, DailyStatItem item);
    }

    private final List<DailyStatItem> items = new ArrayList<>();
    private OnItemInteractionListener listener;
    private boolean originalDarkStyle = true;

    public void setListener(OnItemInteractionListener listener) {
        this.listener = listener;
    }

    public void setOriginalDarkStyle(boolean originalDarkStyle) {
        this.originalDarkStyle = originalDarkStyle;
        notifyDataSetChanged();
    }

    public void setItems(List<DailyStatItem> newItems) {
        items.clear();
        if (newItems != null) {
            items.addAll(newItems);
        }
        notifyDataSetChanged();
    }

    public List<DailyStatItem> getItems() {
        return items;
    }

    @NonNull
    @Override
    public ViewHolder onCreateViewHolder(@NonNull ViewGroup parent, int viewType) {
        View v = LayoutInflater.from(parent.getContext())
                .inflate(R.layout.item_daily_stat_row, parent, false);
        return new ViewHolder(v);
    }

    @Override
    public void onBindViewHolder(@NonNull ViewHolder holder, int position) {
        DailyStatItem item = items.get(position);
        Context ctx = holder.itemView.getContext();

        int bgColor;
        int normalTextColor;
        int checkedTextColor;
        int dividerColor;
        int dateHighlightColor;
        int iconColor;

        if (originalDarkStyle) {
            bgColor = Color.parseColor("#000000");
            normalTextColor = Color.parseColor("#E8E8E8");
            checkedTextColor = Color.parseColor("#6E6E6E");
            dividerColor = Color.parseColor("#2A2A2A");
            dateHighlightColor = Color.parseColor("#26A69A");
            iconColor = Color.parseColor("#B0B0B0");
        } else {
            bgColor = AppSettings.getAppColorByKey(ctx, AppColorConfig.KEY_CARD_BG);
            normalTextColor = AppSettings.getAppColorByKey(ctx, AppColorConfig.KEY_PRIMARY_TEXT);
            checkedTextColor = AppSettings.getAppColorByKey(ctx, AppColorConfig.KEY_SECONDARY_TEXT);
            dividerColor = AppSettings.getAppColorByKey(ctx, AppColorConfig.KEY_DIVIDER);
            dateHighlightColor = AppSettings.getAppColorByKey(ctx, AppColorConfig.KEY_ACCENT);
            iconColor = AppSettings.getAppColorByKey(ctx, AppColorConfig.KEY_SECONDARY_TEXT);
        }

        holder.itemView.setBackgroundColor(bgColor);
        holder.divider.setBackgroundColor(dividerColor);

        String rawText = item.getText();
        Matcher dateMatcher = DATE_LINE_PATTERN.matcher(rawText.trim());

        if (item.isChecked()) {
            holder.tvText.setPaintFlags(holder.tvText.getPaintFlags() | Paint.STRIKE_THRU_TEXT_FLAG);
            holder.tvText.setTextColor(checkedTextColor);
            holder.tvText.setText(rawText);

            holder.tvCheckedMark.setVisibility(View.VISIBLE);
            holder.tvCheckedMark.setTextColor(checkedTextColor);
            holder.btnMenu.setVisibility(View.GONE);
        } else {
            holder.tvText.setPaintFlags(holder.tvText.getPaintFlags() & (~Paint.STRIKE_THRU_TEXT_FLAG));
            holder.tvText.setTextColor(normalTextColor);

            if (dateMatcher.matches()) {
                SpannableString span = new SpannableString(rawText);
                String datePart = dateMatcher.group(1);
                int idx = rawText.indexOf(datePart);
                if (idx >= 0) {
                    span.setSpan(
                            new ForegroundColorSpan(dateHighlightColor),
                            idx,
                            idx + datePart.length(),
                            Spanned.SPAN_EXCLUSIVE_EXCLUSIVE
                    );
                }
                holder.tvText.setText(span);
            } else {
                holder.tvText.setText(rawText);
            }

            holder.tvCheckedMark.setVisibility(View.GONE);
            holder.btnMenu.setVisibility(View.VISIBLE);
            holder.btnMenu.setColorFilter(iconColor);
        }

        holder.itemView.setOnClickListener(v -> {
            int pos = holder.getAdapterPosition();
            if (listener != null && pos != RecyclerView.NO_POSITION) {
                listener.onItemClick(pos, items.get(pos));
            }
        });

        holder.itemView.setOnLongClickListener(v -> {
            int pos = holder.getAdapterPosition();
            if (listener != null && pos != RecyclerView.NO_POSITION) {
                listener.onItemLongClick(pos, items.get(pos));
                return true;
            }
            return false;
        });

        holder.btnMenu.setOnClickListener(v -> {
            int pos = holder.getAdapterPosition();
            if (listener != null && pos != RecyclerView.NO_POSITION) {
                listener.onItemMenuClick(v, pos, items.get(pos));
            }
        });

        holder.tvCheckedMark.setOnClickListener(v -> {
            int pos = holder.getAdapterPosition();
            if (listener != null && pos != RecyclerView.NO_POSITION) {
                listener.onItemClick(pos, items.get(pos));
            }
        });
    }

    @Override
    public int getItemCount() {
        return items.size();
    }

    static class ViewHolder extends RecyclerView.ViewHolder {
        final TextView tvText;
        final TextView tvCheckedMark;
        final ImageButton btnMenu;
        final View divider;

        ViewHolder(@NonNull View itemView) {
            super(itemView);
            tvText = itemView.findViewById(R.id.tvDailyStatItemText);
            tvCheckedMark = itemView.findViewById(R.id.tvDailyStatCheckedMark);
            btnMenu = itemView.findViewById(R.id.btnDailyStatItemMenu);
            divider = itemView.findViewById(R.id.viewDailyStatDivider);
        }
    }
}
'@

# --- DailyStatsActivity.java ---
Write-Utf8File -FilePath (Join-Path $GuiPkgDir "DailyStatsActivity.java") -Content @'
package com.lukaszjag.diet_tracker_android.gui.daily_stats;

import android.content.ClipData;
import android.content.ClipboardManager;
import android.content.Context;
import android.graphics.Color;
import android.graphics.Typeface;
import android.graphics.drawable.GradientDrawable;
import android.net.Uri;
import android.os.Bundle;
import android.view.View;
import android.widget.Button;
import android.widget.CheckBox;
import android.widget.EditText;
import android.widget.PopupMenu;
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

    private String currentSqlDate;
    private DailyStatSection activeSection = DailyStatSection.GENERAL_STATS;
    private List<DailyStatItem> currentItems = new ArrayList<>();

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
    }

    private void setupListeners() {
        btnBack.setOnClickListener(v -> finish());
        btnAddItem.setOnClickListener(v -> showEditItemDialog(-1, null, true));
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
        currentItems = DailyStatsStorage.loadItems(this, currentSqlDate, activeSection);
        if (activeSection == DailyStatSection.GENERAL_STATS) {
            updateGeneralStatsCounters(false);
        }
        adapter.setItems(currentItems);
        updateHeaderAndSectionButtons();
        recyclerView.scrollToPosition(0);
    }

    private void onListMutated() {
        if (activeSection == DailyStatSection.GENERAL_STATS) {
            updateGeneralStatsCounters(true);
        }
        DailyStatsStorage.saveItems(this, currentSqlDate, activeSection, currentItems);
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

        styleSectionTabs();
    }

    private void applyStyle() {
        boolean darkStyle = DailyStatsStorage.isOriginalDarkStyle(this);
        adapter.setOriginalDarkStyle(darkStyle);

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

    private void showToolbarPopupMenu(View anchor) {
        PopupMenu menu = new PopupMenu(this, anchor);
        menu.getMenu().add(0, 1, 0, "Sync General stats from sections");
        menu.getMenu().add(0, 2, 1, "Copy section from previous day");
        menu.getMenu().add(0, 3, 2, "Import ColorNote .txt / Paste");
        menu.getMenu().add(0, 4, 3, "Copy list as ColorNote .txt");
        menu.getMenu().add(0, 5, 4, "Save current list as template");
        menu.getMenu().add(0, 6, 5, "Reset day to template");
        menu.getMenu().add(0, 7, 6, "Reset custom template to original");
        menu.getMenu().add(0, 8, 7, "Uncheck all items");
        menu.getMenu().add(0, 9, 8, DailyStatsStorage.isOriginalDarkStyle(this)
                ? "Switch to App Theme colors"
                : "Switch to Original Dark Style");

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
                    copyListAsColorNoteText();
                    return true;
                case 5:
                    saveCurrentAsTemplate();
                    return true;
                case 6:
                    confirmResetDay();
                    return true;
                case 7:
                    DailyStatsStorage.resetCustomTemplateToDefault(this, activeSection);
                    Toast.makeText(this, "Custom template cleared; original restored", Toast.LENGTH_SHORT).show();
                    return true;
                case 8:
                    for (DailyStatItem s : currentItems) {
                        s.setChecked(false);
                    }
                    onListMutated();
                    adapter.notifyDataSetChanged();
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

    private void copyFromPreviousDay() {
        String prevDate = MyDate.getPreviousDayDateSQLFriendlyFormat(currentSqlDate);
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

    private void copyListAsColorNoteText() {
        String exported = ColorNoteParser.export(currentItems);
        ClipboardManager clipboard = (ClipboardManager) getSystemService(Context.CLIPBOARD_SERVICE);
        if (clipboard != null) {
            clipboard.setPrimaryClip(ClipData.newPlainText(activeSection.getDisplayName(), exported));
            Toast.makeText(this, "Copied ColorNote checklist to clipboard!", Toast.LENGTH_SHORT).show();
        }
    }

    private void saveCurrentAsTemplate() {
        DailyStatsStorage.saveAsTemplate(this, activeSection, currentItems);
        Toast.makeText(this, activeSection.getDisplayName() + " saved as default template for new days!", Toast.LENGTH_SHORT).show();
    }

    private void confirmResetDay() {
        AlertDialog dialog = new AlertDialog.Builder(this)
                .setTitle("Reset " + activeSection.getDisplayName())
                .setMessage("Reset " + currentSqlDate + " back to template? Your edits for this day will be cleared.")
                .setPositiveButton("Reset", (d, w) -> {
                    currentItems = DailyStatsStorage.resetDayToTemplate(this, currentSqlDate, activeSection);
                    adapter.setItems(currentItems);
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
                    if (activeSection == DailyStatSection.LEARNING) {
                        item.setText("{{u0141}}{{u0105}}czny czas:\n-> " + formatted + "/3\"");
                    } else if (activeSection == DailyStatSection.HOBBY) {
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
        List<DailyStatItem> learningItems = (activeSection == DailyStatSection.LEARNING)
                ? currentItems : DailyStatsStorage.loadItems(this, currentSqlDate, DailyStatSection.LEARNING);
        List<DailyStatItem> readingItems = (activeSection == DailyStatSection.READING_BOOKS)
                ? currentItems : DailyStatsStorage.loadItems(this, currentSqlDate, DailyStatSection.READING_BOOKS);
        List<DailyStatItem> hobbyItems = (activeSection == DailyStatSection.HOBBY)
                ? currentItems : DailyStatsStorage.loadItems(this, currentSqlDate, DailyStatSection.HOBBY);
        List<DailyStatItem> gamingItems = (activeSection == DailyStatSection.GAMING)
                ? currentItems : DailyStatsStorage.loadItems(this, currentSqlDate, DailyStatSection.GAMING);

        int learnMins = StatsDurationParser.extractSectionTotalMinutes(DailyStatSection.LEARNING, learningItems);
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
                + "Update General stats summary rows with these values?";

        AlertDialog dialog = new AlertDialog.Builder(this)
                .setTitle("Sync General stats")
                .setMessage(previewMsg)
                .setPositiveButton("Apply", (d, w) -> {
                    if (activeSection != DailyStatSection.GENERAL_STATS) {
                        activeSection = DailyStatSection.GENERAL_STATS;
                        currentItems = DailyStatsStorage.loadItems(this, currentSqlDate, DailyStatSection.GENERAL_STATS);
                    }
                    applySyncedValuesToGeneralStats(hobbyMins, pages, learnStr, hobbyStr, pagesStr, gamingStr, diffStr);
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
# 4. Create XML Layouts
# ==============================================================================

# --- activity_daily_stats.xml ---
Write-Utf8File -FilePath (Join-Path $LayoutDir "activity_daily_stats.xml") -Content @'
<?xml version="1.0" encoding="utf-8"?>
<LinearLayout xmlns:android="http://schemas.android.com/apk/res/android"
    xmlns:app="http://schemas.android.com/apk/res-auto"
    android:id="@+id/dailyStatsRoot"
    android:layout_width="match_parent"
    android:layout_height="match_parent"
    android:background="#000000"
    android:orientation="vertical">

    <!-- Top Toolbar (ColorNote-style green header) -->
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
            android:text="Today &#x2022; 20.12.26"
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

    <!-- Checklist RecyclerView -->
    <androidx.recyclerview.widget.RecyclerView
        android:id="@+id/rvDailyStats"
        android:layout_width="match_parent"
        android:layout_height="0dp"
        android:layout_weight="1"
        android:scrollbars="vertical" />

</LinearLayout>
'@

# --- item_daily_stat_row.xml ---
Write-Utf8File -FilePath (Join-Path $LayoutDir "item_daily_stat_row.xml") -Content @'
<?xml version="1.0" encoding="utf-8"?>
<LinearLayout xmlns:android="http://schemas.android.com/apk/res/android"
    android:layout_width="match_parent"
    android:layout_height="wrap_content"
    android:background="#000000"
    android:orientation="vertical">

    <LinearLayout
        android:layout_width="match_parent"
        android:layout_height="wrap_content"
        android:gravity="center_vertical"
        android:minHeight="36dp"
        android:orientation="horizontal"
        android:paddingStart="10dp"
        android:paddingTop="7dp"
        android:paddingEnd="6dp"
        android:paddingBottom="7dp">

        <TextView
            android:id="@+id/tvDailyStatItemText"
            android:layout_width="0dp"
            android:layout_height="wrap_content"
            android:layout_weight="1"
            android:lineSpacingExtra="2dp"
            android:textColor="#E8E8E8"
            android:textSize="13sp" />

        <TextView
            android:id="@+id/tvDailyStatCheckedMark"
            android:layout_width="32dp"
            android:layout_height="32dp"
            android:gravity="center"
            android:text="&#x2713;"
            android:textColor="#6E6E6E"
            android:textSize="18sp"
            android:textStyle="bold"
            android:visibility="gone" />

        <ImageButton
            android:id="@+id/btnDailyStatItemMenu"
            android:layout_width="32dp"
            android:layout_height="32dp"
            android:background="?attr/selectableItemBackgroundBorderless"
            android:contentDescription="Item menu"
            android:src="@android:drawable/ic_menu_more" />
    </LinearLayout>

    <View
        android:id="@+id/viewDailyStatDivider"
        android:layout_width="match_parent"
        android:layout_height="1dp"
        android:background="#2A2A2A" />

</LinearLayout>
'@

# --- dialog_edit_daily_stat_item.xml ---
Write-Utf8File -FilePath (Join-Path $LayoutDir "dialog_edit_daily_stat_item.xml") -Content @'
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
            android:id="@+id/tvEditDailyItemTitle"
            android:layout_width="match_parent"
            android:layout_height="wrap_content"
            android:layout_marginBottom="8dp"
            android:text="Edit Item"
            android:textSize="16sp"
            android:textStyle="bold" />

        <HorizontalScrollView
            android:layout_width="match_parent"
            android:layout_height="wrap_content"
            android:layout_marginBottom="8dp"
            android:scrollbars="none">

            <LinearLayout
                android:layout_width="wrap_content"
                android:layout_height="wrap_content"
                android:orientation="horizontal">

                <Button
                    android:id="@+id/chipInsertArrow"
                    style="?android:attr/buttonStyleSmall"
                    android:layout_width="wrap_content"
                    android:layout_height="30dp"
                    android:layout_marginEnd="4dp"
                    android:insetTop="0dp"
                    android:insetBottom="0dp"
                    android:minWidth="0dp"
                    android:text="-&gt;"
                    android:textSize="11sp" />

                <Button
                    android:id="@+id/chipInsertHour"
                    style="?android:attr/buttonStyleSmall"
                    android:layout_width="wrap_content"
                    android:layout_height="30dp"
                    android:layout_marginEnd="4dp"
                    android:insetTop="0dp"
                    android:insetBottom="0dp"
                    android:minWidth="0dp"
                    android:text="&quot;"
                    android:textSize="12sp" />

                <Button
                    android:id="@+id/chipInsertMin"
                    style="?android:attr/buttonStyleSmall"
                    android:layout_width="wrap_content"
                    android:layout_height="30dp"
                    android:layout_marginEnd="4dp"
                    android:insetTop="0dp"
                    android:insetBottom="0dp"
                    android:minWidth="0dp"
                    android:text="'"
                    android:textSize="12sp" />

                <Button
                    android:id="@+id/chipInsert20m"
                    style="?android:attr/buttonStyleSmall"
                    android:layout_width="wrap_content"
                    android:layout_height="30dp"
                    android:layout_marginEnd="4dp"
                    android:insetTop="0dp"
                    android:insetBottom="0dp"
                    android:minWidth="0dp"
                    android:text="/20'"
                    android:textAllCaps="false"
                    android:textSize="11sp" />

                <Button
                    android:id="@+id/chipInsert4p"
                    style="?android:attr/buttonStyleSmall"
                    android:layout_width="wrap_content"
                    android:layout_height="30dp"
                    android:layout_marginEnd="4dp"
                    android:insetTop="0dp"
                    android:insetBottom="0dp"
                    android:minWidth="0dp"
                    android:text="/4 str."
                    android:textAllCaps="false"
                    android:textSize="11sp" />

                <Button
                    android:id="@+id/chipInsert10"
                    style="?android:attr/buttonStyleSmall"
                    android:layout_width="wrap_content"
                    android:layout_height="30dp"
                    android:layout_marginEnd="4dp"
                    android:insetTop="0dp"
                    android:insetBottom="0dp"
                    android:minWidth="0dp"
                    android:text="/10"
                    android:textSize="11sp" />

                <Button
                    android:id="@+id/chipInsertSep"
                    style="?android:attr/buttonStyleSmall"
                    android:layout_width="wrap_content"
                    android:layout_height="30dp"
                    android:insetTop="0dp"
                    android:insetBottom="0dp"
                    android:minWidth="0dp"
                    android:text="----"
                    android:textSize="11sp" />
            </LinearLayout>
        </HorizontalScrollView>

        <EditText
            android:id="@+id/etEditDailyItemText"
            android:layout_width="match_parent"
            android:layout_height="wrap_content"
            android:gravity="top|start"
            android:hint="Enter item text..."
            android:inputType="textMultiLine|textCapSentences"
            android:minLines="5"
            android:textSize="13sp" />

        <CheckBox
            android:id="@+id/cbEditDailyItemChecked"
            android:layout_width="wrap_content"
            android:layout_height="wrap_content"
            android:layout_marginTop="8dp"
            android:text="Done (Checked)" />

    </LinearLayout>
</ScrollView>
'@

# --- dialog_import_colornote.xml ---
Write-Utf8File -FilePath (Join-Path $LayoutDir "dialog_import_colornote.xml") -Content @'
<?xml version="1.0" encoding="utf-8"?>
<LinearLayout xmlns:android="http://schemas.android.com/apk/res/android"
    android:layout_width="match_parent"
    android:layout_height="wrap_content"
    android:orientation="vertical"
    android:padding="14dp">

    <Button
        android:id="@+id/btnPickColorNoteFile"
        android:layout_width="match_parent"
        android:layout_height="wrap_content"
        android:layout_marginBottom="8dp"
        android:text="Pick .txt file from device" />

    <EditText
        android:id="@+id/etImportColorNoteText"
        android:layout_width="match_parent"
        android:layout_height="220dp"
        android:gravity="top|start"
        android:hint="Or paste ColorNote checklist text here ([ ] ... / [V] ...)..."
        android:inputType="textMultiLine"
        android:scrollbars="vertical"
        android:textSize="12sp" />

</LinearLayout>
'@

# ==============================================================================
# 5. Create Unit Tests
# ==============================================================================

Write-Utf8File -FilePath (Join-Path $TestDir "DailyStatsToolsTest.java") -Content @'
package com.lukaszjag.diet_tracker_android;

import static org.junit.Assert.assertEquals;
import static org.junit.Assert.assertFalse;
import static org.junit.Assert.assertTrue;

import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.ColorNoteParser;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.DailyStatItem;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.StatsDurationParser;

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
}
'@

# ==============================================================================
# 6. Patch Existing Files (Idempotently)
# ==============================================================================

# --- A. AndroidManifest.xml ---
$manifestContent = [System.IO.File]::ReadAllText($ManifestPath, $Utf8NoBom)
if ($manifestContent -notmatch 'gui\.daily_stats\.DailyStatsActivity') {
    if ($manifestContent -notmatch '</application>') {
        throw "Could not find '</application>' in $ManifestPath"
    }
    $activityXml = @"
        <activity
            android:name=".gui.daily_stats.DailyStatsActivity"
            android:exported="false"
            android:label="Daily stats" />

    </application>
"@
    $manifestContent = [System.Text.RegularExpressions.Regex]::Replace(
        $manifestContent,
        '\s*</application>',
        "`r`n`r`n$activityXml",
        [System.Text.RegularExpressions.RegexOptions]::None
    )
    [System.IO.File]::WriteAllText($ManifestPath, $manifestContent, $Utf8NoBom)
    Write-Host "[PATCH] Updated AndroidManifest.xml" -ForegroundColor Green
} else {
    Write-Host "[SKIP]  AndroidManifest.xml already contains DailyStatsActivity" -ForegroundColor DarkGray
}

# --- B. main_window.xml ---
$mainWinContent = [System.IO.File]::ReadAllText($MainWindowPath, $Utf8NoBom)
if ($mainWinContent -notmatch 'dailyStatsButton') {
    $dailyStatsSectionXml = @'
            <!-- SECTION 3: DAILY STATS -->
            <LinearLayout
                android:id="@+id/sectionDailyStats"
                android:layout_width="match_parent"
                android:layout_height="wrap_content"
                android:layout_marginBottom="16dp"
                android:background="#FFFFFF"
                android:elevation="2dp"
                android:orientation="vertical"
                android:padding="16dp">

                <TextView
                    android:layout_width="match_parent"
                    android:layout_height="wrap_content"
                    android:text="Daily stats"
                    android:textColor="#222222"
                    android:textSize="16sp"
                    android:textStyle="bold" />

                <View
                    android:layout_width="match_parent"
                    android:layout_height="1dp"
                    android:layout_marginTop="6dp"
                    android:layout_marginBottom="12dp"
                    android:background="#E0E0E0" />

                <Button
                    android:id="@+id/dailyStatsButton"
                    android:layout_width="match_parent"
                    android:layout_height="wrap_content"
                    android:background="@drawable/buttons_main"
                    android:text="Daily stats"
                    app:backgroundTint="@null" />
            </LinearLayout>

'@
    if ($mainWinContent -match '(?m)^[ \t]*<!--\s*SECTION\s*\d*:\s*SETTINGS\s*-->') {
        $mainWinContent = [System.Text.RegularExpressions.Regex]::Replace(
            $mainWinContent,
            '(?m)^([ \t]*<!--\s*SECTION\s*\d*:\s*SETTINGS\s*-->)',
            { param($m) $dailyStatsSectionXml + "`r`n" + $m.Groups[1].Value }
        )
    } elseif ($mainWinContent -match '(?m)^[ \t]*<LinearLayout\b[^>]*android:id="@\+id/sectionSettings"') {
        $mainWinContent = [System.Text.RegularExpressions.Regex]::Replace(
            $mainWinContent,
            '(?m)^([ \t]*<LinearLayout\b[^>]*android:id="@\+id/sectionSettings")',
            { param($m) $dailyStatsSectionXml + "`r`n" + $m.Groups[1].Value }
        )
    } else {
        throw "Could not find sectionSettings anchor in $MainWindowPath"
    }
    [System.IO.File]::WriteAllText($MainWindowPath, $mainWinContent, $Utf8NoBom)
    Write-Host "[PATCH] Updated main_window.xml" -ForegroundColor Green
} else {
    Write-Host "[SKIP]  main_window.xml already contains dailyStatsButton" -ForegroundColor DarkGray
}

# --- C. MainActivity.java ---
$mainActContent = [System.IO.File]::ReadAllText($MainActPath, $Utf8NoBom)
$mainActModified = $false

if ($mainActContent -notmatch 'gui\.daily_stats\.DailyStatsActivity') {
    if ($mainActContent -notmatch 'import\s+com\.lukaszjag\.diet_tracker_android\.R;') {
        throw "Could not find R import anchor in $MainActPath"
    }
    $mainActContent = [System.Text.RegularExpressions.Regex]::Replace(
        $mainActContent,
        '(import\s+com\.lukaszjag\.diet_tracker_android\.R;)',
        { param($m) $m.Groups[1].Value + "`r`nimport com.lukaszjag.diet_tracker_android.gui.daily_stats.DailyStatsActivity;" }
    )
    $mainActModified = $true
}

if ($mainActContent -notmatch 'private\s+Button\s+dailyStatsButton;') {
    if ($mainActContent -match '(?m)^[ \t]*private\s+Button\s+notesHistoryButton;') {
        $mainActContent = [System.Text.RegularExpressions.Regex]::Replace(
            $mainActContent,
            '(?m)^([ \t]*private\s+Button\s+notesHistoryButton;)',
            { param($m) $m.Groups[1].Value + "`r`n`r`n    // Daily stats`r`n    private Button dailyStatsButton;" }
        )
    } elseif ($mainActContent -match '(?m)^[ \t]*private\s+Button\s+settingsButton;') {
        $mainActContent = [System.Text.RegularExpressions.Regex]::Replace(
            $mainActContent,
            '(?m)^([ \t]*private\s+Button\s+settingsButton;)',
            { param($m) "    // Daily stats`r`n    private Button dailyStatsButton;`r`n`r`n" + $m.Groups[1].Value }
        )
    } else {
        throw "Could not find button fields anchor in $MainActPath"
    }
    $mainActModified = $true
}

if ($mainActContent -notmatch 'findViewById\s*\(\s*R\.id\.dailyStatsButton\s*\)') {
    if ($mainActContent -notmatch 'notesHistoryButton\s*=\s*findViewById\s*\(\s*R\.id\.notesHistoryButton\s*\)\s*;') {
        throw "Could not find notesHistoryButton findViewById anchor in $MainActPath"
    }
    $mainActContent = [System.Text.RegularExpressions.Regex]::Replace(
        $mainActContent,
        '(notesHistoryButton\s*=\s*findViewById\s*\(\s*R\.id\.notesHistoryButton\s*\)\s*;)',
        { param($m) $m.Groups[1].Value + "`r`n`r`n        // Daily stats`r`n        dailyStatsButton = findViewById(R.id.dailyStatsButton);" }
    )
    $mainActModified = $true
}

if ($mainActContent -notmatch 'DailyStatsActivity\.class') {
    if ($mainActContent -notmatch '(?s)notesHistoryButton\.setOnClickListener\s*\(.*?\}\s*\)\s*;') {
        throw "Could not find notesHistoryButton listener anchor in $MainActPath"
    }
    $listenerBlock = @"


        // Daily stats
        if (dailyStatsButton != null) {
            dailyStatsButton.setOnClickListener(v -> {
                Intent intent = new Intent(MainActivity.this, DailyStatsActivity.class);
                startActivity(intent);
            });
        }
"@
    $mainActContent = [System.Text.RegularExpressions.Regex]::Replace(
        $mainActContent,
        '(?s)(notesHistoryButton\.setOnClickListener\s*\(.*?\}\s*\)\s*;)',
        { param($m) $m.Groups[1].Value + $listenerBlock }
    )
    $mainActModified = $true
}

if ($mainActModified) {
    [System.IO.File]::WriteAllText($MainActPath, $mainActContent, $Utf8NoBom)
    Write-Host "[PATCH] Updated MainActivity.java" -ForegroundColor Green
} else {
    Write-Host "[SKIP]  MainActivity.java already contains DailyStatsActivity wiring" -ForegroundColor DarkGray
}

# --- D. ThemeHelper.java ---
$themeContent = [System.IO.File]::ReadAllText($ThemeHelperPath, $Utf8NoBom)
if ($themeContent -notmatch 'R\.id\.sectionDailyStats') {
    if ($themeContent -notmatch '\{[^}]*R\.id\.sectionNotes\s*,\s*R\.id\.sectionSettings[^}]*\}') {
        throw "Could not find sectionIds array in $ThemeHelperPath"
    }
    $themeContent = [System.Text.RegularExpressions.Regex]::Replace(
        $themeContent,
        '(\{[^}]*R\.id\.sectionNotes\s*,\s*)(R\.id\.sectionSettings[^}]*\})',
        { param($m) $m.Groups[1].Value + "R.id.sectionDailyStats, " + $m.Groups[2].Value }
    )
    [System.IO.File]::WriteAllText($ThemeHelperPath, $themeContent, $Utf8NoBom)
    Write-Host "[PATCH] Updated ThemeHelper.java" -ForegroundColor Green
} else {
    Write-Host "[SKIP]  ThemeHelper.java already includes R.id.sectionDailyStats" -ForegroundColor DarkGray
}

Write-Host ""
Write-Host "=================================================================" -ForegroundColor Cyan
Write-Host " All Daily stats files created & existing files patched cleanly! " -ForegroundColor Cyan
Write-Host "=================================================================" -ForegroundColor Cyan
Write-Host "Next step (optional build & unit test check):" -ForegroundColor Yellow
Write-Host "  cd ..\.." -ForegroundColor White
Write-Host "  .\gradlew.bat testDebugUnitTest assembleDebug" -ForegroundColor White