# ==============================================================================
# remove_dashes_from_text.ps1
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
$GuiPkgDir      = Join-MultiPath $AppRoot @("src", "main", "java", "com", "lukaszjag", "diet_tracker_android", "gui", "daily_stats")
$LayoutDir      = Join-MultiPath $AppRoot @("src", "main", "res", "layout")
$TestDir        = Join-MultiPath $AppRoot @("src", "test", "java", "com", "lukaszjag", "diet_tracker_android")

$DailyStatItemPath   = Join-Path $ToolsPkgDir "DailyStatItem.java"
$TemplateProvPath    = Join-Path $ToolsPkgDir "DailyStatsTemplateProvider.java"
$DailyStoragePath    = Join-Path $ToolsPkgDir "DailyStatsStorage.java"
$DailyAdapterPath    = Join-Path $GuiPkgDir "DailyStatAdapter.java"
$LearningCatPath     = Join-Path $LearningPkgDir "LearningCategory.java"
$LearningTablePath   = Join-Path $LearningPkgDir "LearningExcelTable.java"
$LearningStoragePath = Join-Path $LearningPkgDir "LearningExcelStorage.java"
$LearningAdapterPath = Join-Path $GuiPkgDir "LearningExcelAdapter.java"
$DailyActPath        = Join-Path $GuiPkgDir "DailyStatsActivity.java"
$EditItemDialogXml   = Join-Path $LayoutDir "dialog_edit_daily_stat_item.xml"
$TestPath            = Join-Path $TestDir "DailyStatsToolsTest.java"

$Timestamp = Get-Date -Format "yyyyMMdd_HHmmss"
$BackupDir = Join-MultiPath $ScriptDir @("backups", "remove_dashes_$Timestamp")
New-Item -ItemType Directory -Path $BackupDir -Force | Out-Null

foreach ($f in @($DailyStatItemPath, $TemplateProvPath, $DailyStoragePath, $DailyAdapterPath,
                 $LearningCatPath, $LearningTablePath, $LearningStoragePath, $LearningAdapterPath,
                 $DailyActPath, $EditItemDialogXml, $TestPath)) {
    Backup-IfExists -SourceFile $f -AppRoot $AppRoot -BackupRoot $BackupDir
}
Write-Host "[BACKUP] Created backup at $BackupDir" -ForegroundColor Yellow

# ==============================================================================
# 1. DailyStatItem.java
# ==============================================================================
Write-Utf8File -FilePath $DailyStatItemPath -Content @'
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
        return !trimmed.isEmpty() && trimmed.matches("^[-\\s]{4,}$");
    }

    public boolean isCategoryDividerLine() {
        if (text == null) return false;
        String trimmed = text.trim();
        return trimmed.matches("^(?:-\\s*->\\s*)?\\d+\\s*-{4,}.*")
                || trimmed.matches("^\\d+\\s+[-\\u2013]\\s+.+")
                || trimmed.matches("^-{4,}.*-{4,}$");
    }

    public boolean isSummaryOrHeaderBlock() {
        if (text == null) return false;
        String trimmed = text.trim();
        if (isPureSeparatorLine() || isCategoryDividerLine()) return true;
        if (trimmed.matches("^(?:-{4,}\\s*)?\\d{2}\\.\\d{2}\\.\\d{2}\\s*$")) return true;
        return trimmed.equals("Czytanie ksi{{u0105}}{{u017C}}ek")
                || trimmed.equals("Hobby")
                || trimmed.equals("Granie")
                || trimmed.equals("Nauka - G{{u0142}}{{u00F3}}wne")
                || trimmed.startsWith("Og{{u00F3}}lne\n")
                || trimmed.equals("Og{{u00F3}}lne")
                || trimmed.startsWith("Nauka\n")
                || trimmed.equals("Nauka")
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

# ==============================================================================
# 2. DailyStatsTemplateProvider.java (No long ---- dashes)
# ==============================================================================
Write-Utf8File -FilePath $TemplateProvPath -Content @'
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
                    "^(?:----------\\s+)?\\d{2}\\.\\d{2}\\.\\d{2}\\s*$",
                    shortDate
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
        list.add(item(DATE_PLACEHOLDER));
        list.add(item("Czas nauki:\n-> \nCzas hobby:\n-> \nIlo{{u015B}}{{u0107}} przeczytanych stron:\n-> \nCzas grania:\n-> "));
        list.add(item("Nauka - Granie:\n-> \n-> \n\nR{{u00F3}}{{u017C}}nica:\n-> "));
        list.add(item("Og{{u00F3}}lne\n- - -> 0/2"));
        list.add(item("1. Czytanie ksi{{u0105}}{{u017C}}ek -> /20str"));
        list.add(item("2. Hobby -> /20'"));
        list.add(item("Nauka\n- - -> 0/39"));

        list.add(item("1 - Java ecosystem"));
        list.add(item("1. Java:\n-> /4 str.\n-> /20'"));
        list.add(item("2. Spring\n-> /4str.\n-> /20'\n-> /2"));
        list.add(item("3. JUnit:\n-> /4 str.\n-> /20'"));
        list.add(item("4. Android:\n-> /4 str\n-> /20'"));
        list.add(item("5. Java {{u2013}} Web Scraping\n-> /4str.\n-> /20'"));
        list.add(item("6. Java - Diet Tracker \nWprowadzi{{u0107}} dni:\n-> /4 dni\n-> /20'"));

        list.add(item("2 - Frontend"));
        list.add(item("1. HTML, CSS:.\n-> /20'\n-> /2"));
        list.add(item("2. JavaScript:\n-> /20'"));

        list.add(item("3 - Cloud and Infrastructure"));
        list.add(item("1. Linux:\n-> /2\n-> /4str.\n-> /20'"));
        list.add(item("2. PowerShell:\n-> /4str.\n-> /20'"));
        list.add(item("3. Network:\n-> /2\n-> /4 str.\n-> /20'"));
        list.add(item("4. Cloud:\n-> /2\n-> /4 str.\n-> /20'"));
        list.add(item("5. Windows Server:\n-> /4str.\n-> /20'"));
        list.add(item("6. Windows:\n-> /20'"));
        list.add(item("7. Containers:\n-> /20'"));
        list.add(item("8. SCCM - System Center Configuration Manager \n(MECM - Microsoft Endpoint Configuration Manager):\n-> /20'"));

        list.add(item("4 - Gamedev"));
        list.add(item("1. UE5 - w{{u0142}}asne projekty:\n-> /20'"));

        list.add(item("5 - Computer Science"));
        list.add(item("1. Algorytmy:\n-> /20'"));
        list.add(item("2. General IT Knowledge:\n-> /2\n-> /20'"));

        list.add(item("6 - Soft Skills"));
        list.add(item("1. Szukanie pracy \n-> /20'"));
        list.add(item("2. Japo{{u0144}}ski:\nBusuu\nlub\nDuolingo\n-> /3\nlub\n-> /15"));
        list.add(item("3. Angielski:\n-> /20'"));

        list.add(item("7 - Versatile Frameworks"));
        list.add(item("1. Python:\n-> /20'"));
        list.add(item("2. .NET(C#):\n-> /20'"));

        list.add(item("8 - WSB"));
        list.add(item("1. WSB \n-> /20'"));

        list.add(item("9 - Certs"));
        list.add(item("1. CompTIA A+:\n-> /20'"));
        list.add(item("2. CompTIA Network +:\n-> /20'"));
        list.add(item("3. CompTIA Linux +:\n-> /20'"));

        list.add(item("10 - Backend"));
        list.add(item("x"));

        list.add(item("11 - Microsoft Office"));
        list.add(item("1. Microsoft Office:\n-> /20'"));

        list.add(item("12 - Low-Level Languages"));
        list.add(item("1. C:\n-> /20'"));
        list.add(item("2. C++:\n-> /20'"));

        list.add(item("13 - Dev Tools"));
        list.add(item("1. Git:\n-> /20'"));
        list.add(item("2. Jira:\n-> /20'"));
        list.add(item("3. Postman:\n-> /20'"));

        list.add(item("14 - AI & Machine Learning"));
        list.add(item("1. AI Assistants:\n-> /20'"));
        list.add(item("2. Machine Learning Basics:\n-> /4str.\n-> /20'"));

        list.add(item("16 - Data and Business Intelligence"));
        list.add(item("1. Power BI:\n-> /20'"));
        list.add(item("2. SQL:\n-> /20'"));

        return list;
    }

    private static List<DailyStatItem> buildLearningTemplate() {
        List<DailyStatItem> list = new ArrayList<>();
        list.add(item("Nauka - G{{u0142}}{{u00F3}}wne"));
        list.add(item(DATE_PLACEHOLDER));
        list.add(item("{{u0141}}{{u0105}}czny czas:\n-> /3\""));
        list.add(item("1 - Java ecosystem"));
        list.add(item("1. Java:\nKsi{{u0105}}{{u017C}}ka - ???:\n-> /4 str.\n-> /20'\n\nP+R:\n-> /20'\n\nOg{{u00F3}}lnie:\n-> /4 str.\n-> /20'"));
        return list;
    }

    private static List<DailyStatItem> buildReadingBooksTemplate() {
        List<DailyStatItem> list = new ArrayList<>();
        list.add(item("Czytanie ksi{{u0105}}{{u017C}}ek"));
        list.add(item(DATE_PLACEHOLDER));
        list.add(item("{{u0141}}{{u0105}}czna ilo{{u015B}}{{u0107}} stron:\n-> /20"));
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
        return list;
    }

    private static List<DailyStatItem> buildHobbyTemplate() {
        List<DailyStatItem> list = new ArrayList<>();
        list.add(item("Hobby"));
        list.add(item(DATE_PLACEHOLDER));
        list.add(item("{{u0141}}{{u0105}}czny czas:\n-> /20'"));
        list.add(item("1. Hobby 1:\n-> /20'"));
        list.add(item("2. Hobby 2:\n-> /20'"));
        return list;
    }

    private static List<DailyStatItem> buildGamingTemplate() {
        List<DailyStatItem> list = new ArrayList<>();
        list.add(item("Granie"));
        list.add(item(DATE_PLACEHOLDER));
        list.add(item("{{u0141}}{{u0105}}czny czas:\n-> "));
        list.add(item("1. Gra 1:\n-> "));
        list.add(item("2. Gra 2:\n-> "));
        return list;
    }
}
'@

# ==============================================================================
# 3. DailyStatsStorage.java (strips legacy ---- on load without losing saved progress)
# ==============================================================================
Write-Utf8File -FilePath $DailyStoragePath -Content @'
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
                return cleanLegacyDashes(loaded);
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
                return cleanLegacyDashes(loaded);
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
                        "^(?:----------\\s+)?\\d{2}\\.\\d{2}\\.\\d{2}\\s*$",
                        DailyStatsTemplateProvider.DATE_PLACEHOLDER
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

    public static List<DailyStatItem> cleanLegacyDashes(List<DailyStatItem> items) {
        List<DailyStatItem> cleaned = new ArrayList<>();
        if (items == null) return cleaned;
        for (DailyStatItem item : items) {
            if (item.isPureSeparatorLine()) continue;
            String t = stripLongDashes(item.getText());
            if (!t.isEmpty()) {
                cleaned.add(new DailyStatItem(item.getId(), t, item.isChecked()));
            }
        }
        return cleaned;
    }

    public static String stripLongDashes(String text) {
        if (text == null) return "";
        String[] lines = text.split("\n", -1);
        for (int i = 0; i < lines.length; i++) {
            String line = lines[i];
            if (line.matches(".*-{4,}.*")) {
                String trimmed = line.trim();
                if (trimmed.matches("^(?:-\\s*->\\s*)?(\\d+)\\s+-{4,}\\s*(.+)$")) {
                    line = trimmed.replaceFirst("^(?:-\\s*->\\s*)?(\\d+)\\s+-{4,}\\s*(.+)$", "$1 - $2");
                } else {
                    line = trimmed.replaceAll("-{4,}", "").replaceAll("\\s{2,}", " ").trim();
                }
                lines[i] = line;
            }
        }
        return String.join("\n", lines).trim();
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
# 4. DailyStatAdapter.java (highlight date without needing ---- prefix)
# ==============================================================================
Write-Utf8File -FilePath $DailyAdapterPath -Content @'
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

    private static final Pattern DATE_LINE_PATTERN = Pattern.compile("^(?:-{4,}\\s*)?(\\d{2}\\.\\d{2}\\.\\d{2})\\s*$");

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

# ==============================================================================
# 5. LearningCategory.java (clean "1 - Java ecosystem" without long ----)
# ==============================================================================
Write-Utf8File -FilePath $LearningCatPath -Content @'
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
    private String darkDisplayOverride;
    private boolean collapsed;
    private final List<LearningSubcategory> subcategories = new ArrayList<>();

    public LearningCategory(int number, String name, String bgColorHex, boolean collapsed, List<LearningSubcategory> subcategories) {
        this(number, name, bgColorHex, null, collapsed, subcategories);
    }

    public LearningCategory(int number, String name, String bgColorHex, String darkDisplayOverride, boolean collapsed, List<LearningSubcategory> subcategories) {
        this.number = number;
        this.name = name != null ? name : "";
        this.bgColorHex = bgColorHex != null ? bgColorHex : "#808080";
        this.darkDisplayOverride = (darkDisplayOverride != null && !darkDisplayOverride.trim().isEmpty()) ? darkDisplayOverride : null;
        this.collapsed = collapsed;
        if (subcategories != null) {
            this.subcategories.addAll(subcategories);
        }
    }

    public int getNumber() {
        return number;
    }

    public void setNumber(int number) {
        this.number = number;
    }

    public String getName() {
        return name;
    }

    public void setName(String name) {
        this.name = name != null ? name : "";
    }

    public String getBgColorHex() {
        return bgColorHex;
    }

    public void setBgColorHex(String bgColorHex) {
        if (bgColorHex != null && !bgColorHex.trim().isEmpty()) {
            this.bgColorHex = bgColorHex.trim();
        }
    }

    public String getDarkDisplayOverride() {
        return darkDisplayOverride;
    }

    public void setDarkDisplayOverride(String darkDisplayOverride) {
        this.darkDisplayOverride = (darkDisplayOverride != null && !darkDisplayOverride.trim().isEmpty())
                ? darkDisplayOverride : null;
    }

    public String getAutoDarkDisplayText() {
        String cleanName = name.replaceFirst("^\\d+\\s*[-\\u2013]\\s*", "");
        return number + " - " + cleanName;
    }

    public String getDarkDisplayText() {
        if (darkDisplayOverride != null && !darkDisplayOverride.trim().isEmpty()) {
            return darkDisplayOverride;
        }
        return getAutoDarkDisplayText();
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
        return new LearningCategory(number, name, bgColorHex, darkDisplayOverride, false, copied);
    }

    public LearningCategory copyWithData() {
        List<LearningSubcategory> copied = new ArrayList<>();
        for (LearningSubcategory sub : subcategories) {
            copied.add(sub.copyWithData());
        }
        return new LearningCategory(number, name, bgColorHex, darkDisplayOverride, collapsed, copied);
    }

    public JSONObject toJsonObject() {
        JSONObject obj = new JSONObject();
        try {
            obj.put("number", number);
            obj.put("name", name);
            obj.put("bgColorHex", bgColorHex);
            if (darkDisplayOverride != null) {
                obj.put("darkDisplayOverride", darkDisplayOverride);
            }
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
        String darkOverride = (!obj.has("darkDisplayOverride") || obj.isNull("darkDisplayOverride"))
                ? null : obj.optString("darkDisplayOverride", "");
        if (darkOverride != null && darkOverride.matches(".*-{4,}.*")) {
            darkOverride = darkOverride.replaceAll("-{4,}", "").replaceFirst("^-\\s*->\\s*\\d+\\s*", num + " - ").trim();
            if (darkOverride.isEmpty()) darkOverride = null;
        }
        boolean collapsed = obj.optBoolean("collapsed", false);
        List<LearningSubcategory> list = new ArrayList<>();
        JSONArray arr = obj.optJSONArray("subcategories");
        if (arr != null) {
            for (int i = 0; i < arr.length(); i++) {
                LearningSubcategory sub = LearningSubcategory.fromJsonObject(arr.optJSONObject(i));
                if (sub != null) list.add(sub);
            }
        }
        return new LearningCategory(num, name, bg, darkOverride, collapsed, list);
    }
}
'@

# ==============================================================================
# 6. LearningExcelTable.java (clean "Nauka - Główne" without long ----)
# ==============================================================================
Write-Utf8File -FilePath $LearningTablePath -Content @'
package com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.learning;

import org.json.JSONArray;
import org.json.JSONException;
import org.json.JSONObject;

import java.util.ArrayList;
import java.util.List;

public class LearningExcelTable {
    public static final String DEFAULT_TOP_BANNER = "Nauka - G{{u0142}}{{u00F3}}wne";
    public static final String DEFAULT_TOP_TOTAL_LABEL = "{{u0141}}{{u0105}}czny czas:";
    public static final String DEFAULT_TOP_TOTAL_TARGET = "3\"";
    public static final String DEFAULT_SUMA_LABEL = "Suma";
    public static final String DEFAULT_KOMENTARZ_LABEL = "Komentarz";

    private final List<LearningCategory> categories = new ArrayList<>();
    private String comment = "";

    private String topBannerText = DEFAULT_TOP_BANNER;
    private String topDateOverride = "";
    private String topTotalLabel = DEFAULT_TOP_TOTAL_LABEL;
    private String topTotalTarget = DEFAULT_TOP_TOTAL_TARGET;
    private String sumaLabel = DEFAULT_SUMA_LABEL;
    private String komentarzLabel = DEFAULT_KOMENTARZ_LABEL;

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

    public String getTopBannerText() {
        return (topBannerText != null && !topBannerText.trim().isEmpty()) ? topBannerText : DEFAULT_TOP_BANNER;
    }

    public void setTopBannerText(String topBannerText) {
        this.topBannerText = (topBannerText != null && !topBannerText.trim().isEmpty()) ? topBannerText : DEFAULT_TOP_BANNER;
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
        LearningExcelTable t = new LearningExcelTable(copied, "");
        t.setTopBannerText(topBannerText);
        t.setTopDateOverride("");
        t.setTopTotalLabel(topTotalLabel);
        t.setTopTotalTarget(topTotalTarget);
        t.setSumaLabel(sumaLabel);
        t.setKomentarzLabel(komentarzLabel);
        return t;
    }

    public LearningExcelTable copyWithData() {
        List<LearningCategory> copied = new ArrayList<>();
        for (LearningCategory cat : categories) {
            copied.add(cat.copyWithData());
        }
        LearningExcelTable t = new LearningExcelTable(copied, comment);
        t.setTopBannerText(topBannerText);
        t.setTopDateOverride(topDateOverride);
        t.setTopTotalLabel(topTotalLabel);
        t.setTopTotalTarget(topTotalTarget);
        t.setSumaLabel(sumaLabel);
        t.setKomentarzLabel(komentarzLabel);
        return t;
    }

    public JSONObject toJsonObject() {
        JSONObject obj = new JSONObject();
        try {
            obj.put("comment", comment);
            obj.put("topBannerText", getTopBannerText());
            obj.put("topDateOverride", getTopDateOverride());
            obj.put("topTotalLabel", getTopTotalLabel());
            obj.put("topTotalTarget", getTopTotalTarget());
            obj.put("sumaLabel", getSumaLabel());
            obj.put("komentarzLabel", getKomentarzLabel());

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
        if (obj.has("topBannerText") && !obj.isNull("topBannerText")) {
            String banner = obj.optString("topBannerText", DEFAULT_TOP_BANNER);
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
        return table;
    }
}
'@

# ==============================================================================
# 7. LearningExcelAdapter.java (clean date header without "---------- ")
# ==============================================================================
$adapterContent = [System.IO.File]::ReadAllText($LearningAdapterPath, $Utf8NoBom)
$adapterContent = $adapterContent.Replace('"---------- " + DailyStatsTemplateProvider.formatSqlDateToShort(currentSqlDate)', 'DailyStatsTemplateProvider.formatSqlDateToShort(currentSqlDate)')
[System.IO.File]::WriteAllText($LearningAdapterPath, $adapterContent, $Utf8NoBom)
Write-Host "[PATCH] Updated LearningExcelAdapter.java" -ForegroundColor Green

# ==============================================================================
# 8. DailyStatsActivity.java (remove all ---- from dialogs, date sync, and chips)
# ==============================================================================
$actContent = [System.IO.File]::ReadAllText($DailyActPath, $Utf8NoBom)

# 8a. autoSyncWatcher in showEditMainCategoryDialog
$actContent = $actContent.Replace(
    'String nextAuto = "- -> " + n + " ----------------------------------------------------- " + clean;',
    'String nextAuto = n + " - " + clean;'
)

# 8b. TOP_ROW_DATE autoLine
$actContent = $actContent.Replace(
    'String autoLine = "---------- " + DailyStatsTemplateProvider.formatSqlDateToShort(currentSqlDate);',
    'String autoLine = DailyStatsTemplateProvider.formatSqlDateToShort(currentSqlDate);'
)

# 8c. Remove chipInsertSep reference
$actContent = [System.Text.RegularExpressions.Regex]::Replace(
    $actContent,
    '(?m)^[ \t]*setupQuickChip\(dialogView\.findViewById\(R\.id\.chipInsertSep\).*\r?\n',
    ''
)

# 8d. copyFromPreviousDay date regex
$actContent = $actContent.Replace(
    '"^(----------\\\\s+)\\\\d{2}\\\\.\\\\d{2}\\\\.\\\\d{2}\\\\s*$"',
    '"^(?:----------\\\\s+)?\\\\d{2}\\\\.\\\\d{2}\\\\.\\\\d{2}\\\\s*$"'
)

# 8e. applySyncedValuesToGeneralStats category detection (supports both "1 - Java" and legacy "1 ---- Java")
$actContent = $actContent.Replace(
    'if (txt.matches("^\\\\d+\\\\s*-{4,}.*")) {',
    'if (item.isCategoryDividerLine() && txt.matches("^\\\\d+\\\\s+.*")) {'
)

[System.IO.File]::WriteAllText($DailyActPath, $actContent, $Utf8NoBom)
Write-Host "[PATCH] Updated DailyStatsActivity.java" -ForegroundColor Green

# ==============================================================================
# 9. dialog_edit_daily_stat_item.xml (remove ---- quick chip)
# ==============================================================================
$editDlgContent = [System.IO.File]::ReadAllText($EditItemDialogXml, $Utf8NoBom)
$editDlgContent = [System.Text.RegularExpressions.Regex]::Replace(
    $editDlgContent,
    '(?s)\s*<Button\s+android:id="@\+id/chipInsertSep".*?/>',
    ''
)
[System.IO.File]::WriteAllText($EditItemDialogXml, $editDlgContent, $Utf8NoBom)
Write-Host "[PATCH] Updated dialog_edit_daily_stat_item.xml" -ForegroundColor Green

# ==============================================================================
# 10. Update DailyStatsToolsTest.java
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
Write-Host " All long ---- dashes removed across templates, code, and cache! " -ForegroundColor Cyan
Write-Host "=================================================================" -ForegroundColor Cyan
Write-Host "Next step:" -ForegroundColor Yellow
Write-Host "  cd ..\.." -ForegroundColor White
Write-Host "  .\gradlew.bat testDebugUnitTest assembleDebug" -ForegroundColor White