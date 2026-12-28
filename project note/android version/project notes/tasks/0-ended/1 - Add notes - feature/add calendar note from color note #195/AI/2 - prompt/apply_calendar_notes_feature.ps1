$ErrorActionPreference = "Stop"

# 1. Resolve app\src root
$ExplicitSrc = "F:\Linux-Windows-Files\1-learning\1-Java-Ecosystem\1-Projects\Diet_Tracker\Diet-Tracker\projects\Android-version\app\src"
if (Test-Path $ExplicitSrc) {
    $SrcRoot = $ExplicitSrc
} else {
    $BaseDir = if ($PSScriptRoot) { $PSScriptRoot } else { (Get-Location).Path }
    $Candidate = Join-Path $BaseDir "..\..\app\src"
    if (Test-Path $Candidate) {
        $SrcRoot = (Resolve-Path $Candidate).Path
    } else {
        throw "Could not find app\src root. Checked '$ExplicitSrc' and '$Candidate'."
    }
}

Write-Host "Using project src root: $SrcRoot" -ForegroundColor Cyan

# Backup directory inside current working directory
$Timestamp = Get-Date -Format "yyyyMMdd_HHmmss"
$BackupRoot = Join-Path (Get-Location).Path ("backup_calendar_notes_" + $Timestamp)
New-Item -ItemType Directory -Force -Path $BackupRoot | Out-Null
Write-Host "Backup directory: $BackupRoot" -ForegroundColor DarkGray

$Utf8NoBom = New-Object System.Text.UTF8Encoding($false)

function Backup-TargetFile {
    param([string]$RelativePath)
    $FullPath = Join-Path $SrcRoot $RelativePath
    if (-not (Test-Path $FullPath)) {
        throw "Expected existing file not found: $FullPath"
    }
    $BackupDest = Join-Path $BackupRoot $RelativePath
    $BackupParent = Split-Path -Parent $BackupDest
    if (-not (Test-Path $BackupParent)) {
        New-Item -ItemType Directory -Force -Path $BackupParent | Out-Null
    }
    Copy-Item -Path $FullPath -Destination $BackupDest -Force
}

function Write-NewFileUtf8NoBom {
    param(
        [string]$RelativePath,
        [string]$Content
    )
    $FullPath = Join-Path $SrcRoot $RelativePath
    $ParentDir = Split-Path -Parent $FullPath
    if (-not (Test-Path $ParentDir)) {
        New-Item -ItemType Directory -Force -Path $ParentDir | Out-Null
    }
    [System.IO.File]::WriteAllText($FullPath, $Content, $Utf8NoBom)
    Write-Host "[WRITE] $RelativePath" -ForegroundColor Green
}

function Get-LineEnding {
    param([string]$Text)
    if ($Text.Contains("`r`n")) { return "`r`n" }
    return "`n"
}

# ==============================================================================
# PART 1: PATCH EXISTING FILES (Idempotent)
# ==============================================================================

# 1.1 AndroidManifest.xml
$ManifestRel = "main\AndroidManifest.xml"
$ManifestPath = Join-Path $SrcRoot $ManifestRel
Backup-TargetFile $ManifestRel
$ManifestRaw = [System.IO.File]::ReadAllText($ManifestPath, $Utf8NoBom)
if ($ManifestRaw.Contains(".gui.calendar.CalendarActivity")) {
    Write-Host "[SKIP] $ManifestRel already contains CalendarActivity." -ForegroundColor Yellow
} else {
    $NL = Get-LineEnding $ManifestRaw
    $ActivityEntry = "        <activity$NL            android:name=`".gui.calendar.CalendarActivity`"$NL            android:exported=`"false`"$NL            android:label=`"Calendar`" />$NL$NL    </application>"
    if (-not $ManifestRaw.Contains("</application>")) {
        throw "Could not find </application> in $ManifestRel"
    }
    $UpdatedManifest = $ManifestRaw.Replace("</application>", $ActivityEntry)
    [System.IO.File]::WriteAllText($ManifestPath, $UpdatedManifest, $Utf8NoBom)
    Write-Host "[PATCH] $ManifestRel" -ForegroundColor Green
}

# 1.2 main_window.xml
$MainWinRel = "main\res\layouts\main\layout\main_window.xml"
$MainWinPath = Join-Path $SrcRoot $MainWinRel
Backup-TargetFile $MainWinRel
$MainWinRaw = [System.IO.File]::ReadAllText($MainWinPath, $Utf8NoBom)
if ($MainWinRaw.Contains("sectionCalendar") -and $MainWinRaw.Contains("calendarButton")) {
    Write-Host "[SKIP] $MainWinRel already contains sectionCalendar." -ForegroundColor Yellow
} else {
    $NL = Get-LineEnding $MainWinRaw
    $CalendarSectionBlock = @"
            <!-- SECTION: CALENDAR -->
            <LinearLayout
                android:id="@+id/sectionCalendar"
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
                    android:text="Calendar"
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
                    android:id="@+id/calendarButton"
                    android:layout_width="match_parent"
                    android:layout_height="wrap_content"
                    android:background="@drawable/buttons_main"
                    android:text="Calendar"
                    app:backgroundTint="@null" />
            </LinearLayout>


"@ -replace "`r?`n", $NL

    $Anchor1 = "<!-- SECTION 3: DAILY STATS -->"
    if ($MainWinRaw.Contains($Anchor1)) {
        $UpdatedMainWin = $MainWinRaw.Replace($Anchor1, ($CalendarSectionBlock + "            " + $Anchor1))
    } elseif ($MainWinRaw -match '(\s*<LinearLayout\s+android:id="@\+id/sectionDailyStats")') {
        $UpdatedMainWin = $MainWinRaw -replace '(\s*<LinearLayout\s+android:id="@\+id/sectionDailyStats")', ("$NL" + $CalendarSectionBlock + '$1')
    } else {
        throw "Could not find sectionDailyStats anchor in $MainWinRel"
    }
    [System.IO.File]::WriteAllText($MainWinPath, $UpdatedMainWin, $Utf8NoBom)
    Write-Host "[PATCH] $MainWinRel" -ForegroundColor Green
}

# 1.3 MainActivity.java
$MainActRel = "main\java\com\lukaszjag\diet_tracker_android\gui\main\MainActivity.java"
$MainActPath = Join-Path $SrcRoot $MainActRel
Backup-TargetFile $MainActRel
$MainActRaw = [System.IO.File]::ReadAllText($MainActPath, $Utf8NoBom)
if ($MainActRaw.Contains("CalendarActivity.class") -and $MainActRaw.Contains("calendarButton")) {
    Write-Host "[SKIP] $MainActRel already contains CalendarActivity wiring." -ForegroundColor Yellow
} else {
    $NL = Get-LineEnding $MainActRaw
    $UpdatedMainAct = $MainActRaw

    if (-not $UpdatedMainAct.Contains("import com.lukaszjag.diet_tracker_android.gui.calendar.CalendarActivity;")) {
        $ImportAnchor = "import com.lukaszjag.diet_tracker_android.gui.daily_stats.DailyStatsActivity;"
        $NewImports = "import com.lukaszjag.diet_tracker_android.gui.calendar.CalendarActivity;$NL" +
                      "import com.lukaszjag.diet_tracker_android.gui.daily_stats.DailyStatsActivity;$NL" +
                      "import com.lukaszjag.diet_tracker_android.tools.calendar_tools.cloud.CalendarNotesAzureSync;"
        if (-not $UpdatedMainAct.Contains($ImportAnchor)) {
            throw "Could not find DailyStatsActivity import anchor in $MainActRel"
        }
        $UpdatedMainAct = $UpdatedMainAct.Replace($ImportAnchor, $NewImports)
    }

    if (-not $UpdatedMainAct.Contains("private Button calendarButton;")) {
        $FieldAnchor = "    // Daily stats"
        $NewField = "    // Calendar$NL    private Button calendarButton;$NL$NL    // Daily stats"
        if (-not $UpdatedMainAct.Contains($FieldAnchor)) {
            throw "Could not find '// Daily stats' field anchor in $MainActRel"
        }
        $UpdatedMainAct = $UpdatedMainAct.Replace($FieldAnchor, $NewField)
    }

    if (-not $UpdatedMainAct.Contains("CalendarNotesAzureSync.ensureSchemaOnce(this);")) {
        $SchemaAnchor = "TimerManager.ensureSchemaOnce(this);"
        if ($UpdatedMainAct.Contains($SchemaAnchor)) {
            $UpdatedMainAct = $UpdatedMainAct.Replace($SchemaAnchor, "$SchemaAnchor$NL        CalendarNotesAzureSync.ensureSchemaOnce(this);")
        }
    }

    if (-not $UpdatedMainAct.Contains("findViewById(R.id.calendarButton)")) {
        $InitAnchor = "dailyStatsButton = findViewById(R.id.dailyStatsButton);"
        $NewInit = "calendarButton = findViewById(R.id.calendarButton);$NL$NL        // Daily stats$NL        dailyStatsButton = findViewById(R.id.dailyStatsButton);"
        $InitWithComment = "        // Daily stats$NL        dailyStatsButton = findViewById(R.id.dailyStatsButton);"
        if ($UpdatedMainAct.Contains($InitWithComment)) {
            $UpdatedMainAct = $UpdatedMainAct.Replace($InitWithComment, "        // Calendar$NL        calendarButton = findViewById(R.id.calendarButton);$NL$NL$InitWithComment")
        } elseif ($UpdatedMainAct.Contains($InitAnchor)) {
            $UpdatedMainAct = $UpdatedMainAct.Replace($InitAnchor, $NewInit)
        } else {
            throw "Could not find dailyStatsButton init anchor in $MainActRel"
        }
    }

    if (-not $UpdatedMainAct.Contains("CalendarActivity.class")) {
        $ListenerAnchor = "        // Daily stats$NL        if (dailyStatsButton != null) {"
        $CalendarListener = "        // Calendar$NL        if (calendarButton != null) {$NL            calendarButton.setOnClickListener(v -> {$NL                Intent intent = new Intent(MainActivity.this, CalendarActivity.class);$NL                startActivity(intent);$NL            });$NL        }$NL$NL$ListenerAnchor"
        if (-not $UpdatedMainAct.Contains($ListenerAnchor)) {
            throw "Could not find dailyStatsButton listener anchor in $MainActRel"
        }
        $UpdatedMainAct = $UpdatedMainAct.Replace($ListenerAnchor, $CalendarListener)
    }

    [System.IO.File]::WriteAllText($MainActPath, $UpdatedMainAct, $Utf8NoBom)
    Write-Host "[PATCH] $MainActRel" -ForegroundColor Green
}

# 1.4 ThemeHelper.java
$ThemeRel = "main\java\com\lukaszjag\diet_tracker_android\tools\theme\ThemeHelper.java"
$ThemePath = Join-Path $SrcRoot $ThemeRel
Backup-TargetFile $ThemeRel
$ThemeRaw = [System.IO.File]::ReadAllText($ThemePath, $Utf8NoBom)
if ($ThemeRaw.Contains("R.id.sectionCalendar")) {
    Write-Host "[SKIP] $ThemeRel already contains R.id.sectionCalendar." -ForegroundColor Yellow
} else {
    $SectionAnchor = "{R.id.sectionDiet, R.id.sectionNotes, R.id.sectionDailyStats, R.id.sectionTimers, R.id.sectionSettings}"
    if (-not $ThemeRaw.Contains($SectionAnchor)) {
        throw "Could not find sectionIds array in $ThemeRel"
    }
    $UpdatedTheme = $ThemeRaw.Replace($SectionAnchor, "{R.id.sectionDiet, R.id.sectionNotes, R.id.sectionCalendar, R.id.sectionDailyStats, R.id.sectionTimers, R.id.sectionSettings}")
    [System.IO.File]::WriteAllText($ThemePath, $UpdatedTheme, $Utf8NoBom)
    Write-Host "[PATCH] $ThemeRel" -ForegroundColor Green
}

# ==============================================================================
# PART 2: WRITE NEW JAVA FILES
# ==============================================================================

Write-NewFileUtf8NoBom "main\java\com\lukaszjag\diet_tracker_android\tools\calendar_tools\CalendarNote.java" @'
package com.lukaszjag.diet_tracker_android.tools.calendar_tools;

import android.graphics.Color;

import org.json.JSONException;
import org.json.JSONObject;

import java.util.Locale;
import java.util.Objects;
import java.util.UUID;

public class CalendarNote {

    public static final String DEFAULT_COLOR_HEX = "#E53935";

    public static final String[] PRESET_COLOR_HEXES = new String[]{
            "#E53935", // Red
            "#FB8C00", // Orange
            "#FDD835", // Yellow
            "#43A047", // Green
            "#26A69A", // Teal
            "#1E88E5", // Blue
            "#8E24AA", // Purple
            "#EC407A", // Pink
            "#757575"  // Gray
    };

    public static final String[] PRESET_COLOR_NAMES = new String[]{
            "Red", "Orange", "Yellow", "Green", "Teal", "Blue", "Purple", "Pink", "Gray"
    };

    private String id;
    private String date; // yyyy-MM-dd
    private String title;
    private String description;
    private String timeText;
    private String colorHex;
    private boolean done;
    private int sortOrder;
    private boolean deleted;
    private long clientUpdatedMs;

    public CalendarNote(String date, String title, String description, String timeText, String colorHex) {
        this(UUID.randomUUID().toString(), date, title, description, timeText,
                colorHex, false, 0, false, System.currentTimeMillis());
    }

    public CalendarNote(
            String id,
            String date,
            String title,
            String description,
            String timeText,
            String colorHex,
            boolean done,
            int sortOrder,
            boolean deleted,
            long clientUpdatedMs) {
        this.id = (id != null && !id.trim().isEmpty()) ? id.trim() : UUID.randomUUID().toString();
        this.date = (date != null) ? date.trim() : "";
        this.title = (title != null) ? title : "";
        this.description = (description != null) ? description : "";
        this.timeText = (timeText != null) ? timeText.trim() : "";
        this.colorHex = sanitizeColorHex(colorHex);
        this.done = done;
        this.sortOrder = sortOrder;
        this.deleted = deleted;
        this.clientUpdatedMs = clientUpdatedMs > 0L ? clientUpdatedMs : System.currentTimeMillis();
    }

    public static String sanitizeColorHex(String rawHex) {
        if (rawHex == null) return DEFAULT_COLOR_HEX;
        String trimmed = rawHex.trim();
        if (trimmed.isEmpty()) return DEFAULT_COLOR_HEX;
        if (!trimmed.startsWith("#")) {
            trimmed = "#" + trimmed;
        }
        if (trimmed.matches("^#([0-9A-Fa-f]{6}|[0-9A-Fa-f]{8})$")) {
            return trimmed.toUpperCase(Locale.US);
        }
        return DEFAULT_COLOR_HEX;
    }

    public String getId() { return id; }
    public void setId(String id) {
        if (id != null && !id.trim().isEmpty()) this.id = id.trim();
    }

    public String getDate() { return date; }
    public void setDate(String date) { this.date = date != null ? date.trim() : ""; }

    public String getTitle() { return title; }
    public void setTitle(String title) { this.title = title != null ? title : ""; }

    public String getDescription() { return description; }
    public void setDescription(String description) { this.description = description != null ? description : ""; }

    public String getTimeText() { return timeText; }
    public void setTimeText(String timeText) { this.timeText = timeText != null ? timeText.trim() : ""; }

    public String getColorHex() { return colorHex; }
    public void setColorHex(String colorHex) { this.colorHex = sanitizeColorHex(colorHex); }

    public boolean isDone() { return done; }
    public void setDone(boolean done) { this.done = done; }

    public int getSortOrder() { return sortOrder; }
    public void setSortOrder(int sortOrder) { this.sortOrder = sortOrder; }

    public boolean isDeleted() { return deleted; }
    public void setDeleted(boolean deleted) { this.deleted = deleted; }

    public long getClientUpdatedMs() { return clientUpdatedMs; }
    public void setClientUpdatedMs(long clientUpdatedMs) { this.clientUpdatedMs = clientUpdatedMs; }

    public int getColorInt() {
        try {
            return Color.parseColor(colorHex);
        } catch (Exception e) {
            return 0xFFE53935;
        }
    }

    public String getDisplayLine() {
        String t = title != null ? title.trim() : "";
        String tm = timeText != null ? timeText.trim() : "";
        if (!tm.isEmpty() && !t.isEmpty()) {
            if (t.startsWith(tm)) {
                return t;
            }
            return tm + " " + t;
        }
        if (!t.isEmpty()) return t;
        if (!tm.isEmpty()) return tm;
        return description != null ? description.trim() : "";
    }

    public boolean contentEquals(CalendarNote other) {
        if (other == null) return false;
        return Objects.equals(date, other.date)
                && Objects.equals(title, other.title)
                && Objects.equals(description, other.description)
                && Objects.equals(timeText, other.timeText)
                && Objects.equals(colorHex, other.colorHex)
                && done == other.done
                && sortOrder == other.sortOrder
                && deleted == other.deleted;
    }

    public CalendarNote copy() {
        return new CalendarNote(id, date, title, description, timeText, colorHex,
                done, sortOrder, deleted, clientUpdatedMs);
    }

    public JSONObject toJsonObject() {
        JSONObject obj = new JSONObject();
        try {
            obj.put("id", id);
            obj.put("date", date);
            obj.put("title", title);
            obj.put("description", description);
            obj.put("timeText", timeText);
            obj.put("colorHex", colorHex);
            obj.put("done", done);
            obj.put("sortOrder", sortOrder);
            obj.put("deleted", deleted);
            obj.put("clientUpdatedMs", clientUpdatedMs);
        } catch (JSONException ignored) {}
        return obj;
    }

    public static CalendarNote fromJsonObject(JSONObject obj) {
        if (obj == null) return null;
        String id = obj.optString("id", UUID.randomUUID().toString());
        String date = obj.optString("date", "");
        if (date.trim().isEmpty()) return null;
        String title = obj.optString("title", "");
        String description = obj.optString("description", "");
        String timeText = obj.optString("timeText", "");
        String colorHex = obj.optString("colorHex", DEFAULT_COLOR_HEX);
        boolean done = obj.optBoolean("done", false);
        int sortOrder = obj.optInt("sortOrder", 0);
        boolean deleted = obj.optBoolean("deleted", false);
        long updatedMs = obj.optLong("clientUpdatedMs", System.currentTimeMillis());
        return new CalendarNote(id, date, title, description, timeText, colorHex,
                done, sortOrder, deleted, updatedMs);
    }
}
'@

Write-NewFileUtf8NoBom "main\java\com\lukaszjag\diet_tracker_android\tools\calendar_tools\CalendarNotesStorage.java" @'
package com.lukaszjag.diet_tracker_android.tools.calendar_tools;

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
import java.util.Collections;
import java.util.Comparator;
import java.util.HashSet;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Locale;
import java.util.Map;
import java.util.Set;

public class CalendarNotesStorage {

    private static final String TAG = "CalendarNotesStorage";
    private static final String DIR_NAME = "calendar_notes";
    private static final String FILE_NAME = "calendar_notes.json";
    private static final String PREFS_NAME = "CalendarNotesPrefs";
    private static final String KEY_UI_STYLE_MODE = "ui_style_mode";
    private static final String KEY_LAST_COLOR_HEX = "last_note_color_hex";
    private static final String KEY_DIRTY_IDS_JSON = "dirty_note_ids_json";

    public static final int STYLE_DARK_COLORNOTE = 0;
    public static final int STYLE_APP_THEME = 1;

    private static Map<String, CalendarNote> cachedNotes = null;

    private static SharedPreferences getPrefs(Context context) {
        return context.getApplicationContext().getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE);
    }

    private static File getStorageFile(Context context) {
        File dir = new File(context.getApplicationContext().getFilesDir(), DIR_NAME);
        if (!dir.exists()) dir.mkdirs();
        return new File(dir, FILE_NAME);
    }

    public static int getUiStyleMode(Context context) {
        return getPrefs(context).getInt(KEY_UI_STYLE_MODE, STYLE_DARK_COLORNOTE);
    }

    public static void setUiStyleMode(Context context, int mode) {
        getPrefs(context).edit().putInt(KEY_UI_STYLE_MODE, mode).apply();
    }

    public static String getLastUsedColorHex(Context context) {
        String raw = getPrefs(context).getString(KEY_LAST_COLOR_HEX, CalendarNote.DEFAULT_COLOR_HEX);
        return CalendarNote.sanitizeColorHex(raw);
    }

    public static void setLastUsedColorHex(Context context, String colorHex) {
        getPrefs(context).edit().putString(KEY_LAST_COLOR_HEX, CalendarNote.sanitizeColorHex(colorHex)).apply();
    }

    private static void ensureLoaded(Context context) {
        if (cachedNotes != null) return;
        cachedNotes = new LinkedHashMap<>();
        File file = getStorageFile(context);
        if (!file.exists()) return;

        try (FileInputStream fis = new FileInputStream(file);
             ByteArrayOutputStream baos = new ByteArrayOutputStream()) {
            byte[] buf = new byte[4096];
            int len;
            while ((len = fis.read(buf)) != -1) {
                baos.write(buf, 0, len);
            }
            String json = new String(baos.toByteArray(), StandardCharsets.UTF_8);
            if (!json.trim().isEmpty()) {
                JSONArray arr = new JSONArray(json);
                for (int i = 0; i < arr.length(); i++) {
                    CalendarNote note = CalendarNote.fromJsonObject(arr.optJSONObject(i));
                    if (note != null) {
                        cachedNotes.put(note.getId(), note);
                    }
                }
            }
        } catch (Exception e) {
            Log.e(TAG, "Failed to read calendar notes JSON", e);
        }
    }

    private static void persistLocal(Context context) {
        JSONArray arr = new JSONArray();
        for (CalendarNote note : cachedNotes.values()) {
            arr.put(note.toJsonObject());
        }
        try (FileOutputStream fos = new FileOutputStream(getStorageFile(context))) {
            fos.write(arr.toString(2).getBytes(StandardCharsets.UTF_8));
        } catch (Exception e) {
            Log.e(TAG, "Failed to write calendar notes JSON", e);
        }
    }

    private static Set<String> loadDirtyIds(Context context) {
        Set<String> set = new HashSet<>();
        String raw = getPrefs(context).getString(KEY_DIRTY_IDS_JSON, "");
        if (raw != null && !raw.trim().isEmpty()) {
            try {
                JSONArray arr = new JSONArray(raw);
                for (int i = 0; i < arr.length(); i++) {
                    String id = arr.optString(i, "");
                    if (!id.trim().isEmpty()) set.add(id.trim());
                }
            } catch (Exception ignored) {}
        }
        return set;
    }

    private static void saveDirtyIds(Context context, Set<String> ids) {
        JSONArray arr = new JSONArray();
        for (String id : ids) arr.put(id);
        getPrefs(context).edit().putString(KEY_DIRTY_IDS_JSON, arr.toString()).apply();
    }

    public static synchronized List<CalendarNote> getNotesForDate(Context context, String sqlDate) {
        ensureLoaded(context);
        List<CalendarNote> result = new ArrayList<>();
        if (sqlDate == null || sqlDate.trim().isEmpty()) return result;
        String target = sqlDate.trim();
        for (CalendarNote note : cachedNotes.values()) {
            if (!note.isDeleted() && target.equals(note.getDate())) {
                result.add(note.copy());
            }
        }
        sortNotes(result);
        return result;
    }

    public static synchronized Map<String, List<CalendarNote>> getNotesByDateRange(
            Context context, String startSqlDate, String endSqlDate) {
        ensureLoaded(context);
        Map<String, List<CalendarNote>> grouped = new LinkedHashMap<>();
        for (CalendarNote note : cachedNotes.values()) {
            if (note.isDeleted()) continue;
            String d = note.getDate();
            if (d.compareTo(startSqlDate) >= 0 && d.compareTo(endSqlDate) <= 0) {
                grouped.computeIfAbsent(d, k -> new ArrayList<>()).add(note.copy());
            }
        }
        for (List<CalendarNote> dayList : grouped.values()) {
            sortNotes(dayList);
        }
        return grouped;
    }

    public static synchronized List<CalendarNote> getAllActiveNotes(Context context) {
        ensureLoaded(context);
        List<CalendarNote> list = new ArrayList<>();
        for (CalendarNote note : cachedNotes.values()) {
            if (!note.isDeleted()) list.add(note.copy());
        }
        Collections.sort(list, (a, b) -> {
            int cmp = b.getDate().compareTo(a.getDate());
            if (cmp != 0) return cmp;
            return Integer.compare(a.getSortOrder(), b.getSortOrder());
        });
        return list;
    }

    public static synchronized List<CalendarNote> searchActiveNotes(Context context, String query) {
        ensureLoaded(context);
        String q = query != null ? query.trim().toLowerCase(Locale.ROOT) : "";
        List<CalendarNote> list = new ArrayList<>();
        for (CalendarNote note : cachedNotes.values()) {
            if (note.isDeleted()) continue;
            if (q.isEmpty()
                    || note.getDisplayLine().toLowerCase(Locale.ROOT).contains(q)
                    || note.getDescription().toLowerCase(Locale.ROOT).contains(q)
                    || note.getDate().contains(q)) {
                list.add(note.copy());
            }
        }
        Collections.sort(list, (a, b) -> {
            int cmp = b.getDate().compareTo(a.getDate());
            if (cmp != 0) return cmp;
            return Integer.compare(a.getSortOrder(), b.getSortOrder());
        });
        return list;
    }

    public static synchronized List<CalendarNote> getAllNotesIncludingDeleted(Context context) {
        ensureLoaded(context);
        List<CalendarNote> list = new ArrayList<>(cachedNotes.size());
        for (CalendarNote note : cachedNotes.values()) {
            list.add(note.copy());
        }
        return list;
    }

    public static synchronized CalendarNote saveOrUpdateNote(Context context, CalendarNote note) {
        ensureLoaded(context);
        if (note == null) return null;
        CalendarNote stored = note.copy();
        stored.setClientUpdatedMs(System.currentTimeMillis());
        stored.setDeleted(false);
        if (stored.getSortOrder() == 0 && !cachedNotes.containsKey(stored.getId())) {
            int maxOrder = 0;
            for (CalendarNote existing : cachedNotes.values()) {
                if (!existing.isDeleted() && stored.getDate().equals(existing.getDate())) {
                    maxOrder = Math.max(maxOrder, existing.getSortOrder() + 1);
                }
            }
            stored.setSortOrder(maxOrder);
        }
        cachedNotes.put(stored.getId(), stored);
        persistLocal(context);

        Set<String> dirty = loadDirtyIds(context);
        dirty.add(stored.getId());
        saveDirtyIds(context, dirty);

        setLastUsedColorHex(context, stored.getColorHex());
        return stored.copy();
    }

    public static synchronized CalendarNote softDeleteNote(Context context, String noteId) {
        ensureLoaded(context);
        if (noteId == null || noteId.trim().isEmpty()) return null;
        CalendarNote existing = cachedNotes.get(noteId.trim());
        if (existing == null) return null;

        existing.setDeleted(true);
        existing.setClientUpdatedMs(System.currentTimeMillis());
        persistLocal(context);

        Set<String> dirty = loadDirtyIds(context);
        dirty.add(existing.getId());
        saveDirtyIds(context, dirty);
        return existing.copy();
    }

    public static synchronized List<CalendarNote> getDirtyNotes(Context context) {
        ensureLoaded(context);
        Set<String> dirty = loadDirtyIds(context);
        List<CalendarNote> list = new ArrayList<>();
        for (String id : dirty) {
            CalendarNote note = cachedNotes.get(id);
            if (note != null) {
                list.add(note.copy());
            }
        }
        return list;
    }

    public static synchronized void markClean(Context context, String noteId) {
        if (noteId == null) return;
        Set<String> dirty = loadDirtyIds(context);
        if (dirty.remove(noteId.trim())) {
            saveDirtyIds(context, dirty);
        }
    }

    public static synchronized void markCleanBatch(Context context, List<String> noteIds) {
        if (noteIds == null || noteIds.isEmpty()) return;
        Set<String> dirty = loadDirtyIds(context);
        boolean changed = false;
        for (String id : noteIds) {
            if (id != null && dirty.remove(id.trim())) {
                changed = true;
            }
        }
        if (changed) {
            saveDirtyIds(context, dirty);
        }
    }

    public static synchronized boolean mergeFromCloud(Context context, List<CalendarNote> cloudNotes) {
        ensureLoaded(context);
        if (cloudNotes == null) return false;
        Set<String> dirty = loadDirtyIds(context);
        boolean changed = false;
        boolean dirtyChanged = false;

        for (CalendarNote cloud : cloudNotes) {
            if (cloud == null) continue;
            String id = cloud.getId();
            CalendarNote local = cachedNotes.get(id);
            boolean isDirty = dirty.contains(id);

            if (cloud.isDeleted()) {
                if (local != null) {
                    if (!isDirty || cloud.getClientUpdatedMs() > local.getClientUpdatedMs()) {
                        cachedNotes.remove(id);
                        if (dirty.remove(id)) dirtyChanged = true;
                        changed = true;
                    }
                }
            } else {
                if (local == null) {
                    if (!isDirty) {
                        cachedNotes.put(id, cloud.copy());
                        changed = true;
                    }
                } else if (isDirty) {
                    if (cloud.getClientUpdatedMs() > local.getClientUpdatedMs()) {
                        cachedNotes.put(id, cloud.copy());
                        dirty.remove(id);
                        dirtyChanged = true;
                        changed = true;
                    }
                } else {
                    if (cloud.getClientUpdatedMs() > local.getClientUpdatedMs() || !local.contentEquals(cloud)) {
                        cachedNotes.put(id, cloud.copy());
                        changed = true;
                    }
                }
            }
        }

        if (dirtyChanged) {
            saveDirtyIds(context, dirty);
        }
        if (changed) {
            persistLocal(context);
        }
        return changed;
    }

    private static void sortNotes(List<CalendarNote> list) {
        Collections.sort(list, new Comparator<CalendarNote>() {
            @Override
            public int compare(CalendarNote a, CalendarNote b) {
                int cmp = Integer.compare(a.getSortOrder(), b.getSortOrder());
                if (cmp != 0) return cmp;
                return Long.compare(a.getClientUpdatedMs(), b.getClientUpdatedMs());
            }
        });
    }
}
'@

Write-NewFileUtf8NoBom "main\java\com\lukaszjag\diet_tracker_android\tools\calendar_tools\cloud\CalendarNotesQueryMaker.java" @'
package com.lukaszjag.diet_tracker_android.tools.calendar_tools.cloud;

import com.lukaszjag.diet_tracker_android.tools.calendar_tools.CalendarNote;

import java.util.Collections;
import java.util.List;

public class CalendarNotesQueryMaker {

    public static String escapeSql(String input) {
        return input == null ? "" : input.replace("'", "''");
    }

    public static String toSqlNVarChar(String input, int maxLen) {
        if (input == null) return "N''";
        String trimmed = (maxLen > 0 && input.length() > maxLen) ? input.substring(0, maxLen) : input;
        return "N'" + escapeSql(trimmed) + "'";
    }

    public static String ensureCalendarNotesSchemaQuery() {
        return "SET NOCOUNT ON; BEGIN TRY "
                + "IF SCHEMA_ID(N'diet_tracker_schema') IS NULL "
                + "EXEC sp_executesql N'CREATE SCHEMA [diet_tracker_schema];'; "
                + "IF OBJECT_ID(N'[diet_tracker_schema].[calendar_notes]', N'U') IS NULL BEGIN "
                + "CREATE TABLE [diet_tracker_schema].[calendar_notes] ("
                + "[note_id] NVARCHAR(64) NOT NULL PRIMARY KEY, "
                + "[note_date] DATE NOT NULL, "
                + "[title] NVARCHAR(500) NOT NULL, "
                + "[description] NVARCHAR(MAX) NULL, "
                + "[note_time] NVARCHAR(50) NULL, "
                + "[color_hex] NVARCHAR(16) NOT NULL DEFAULT N'#E53935', "
                + "[is_done] BIT NOT NULL DEFAULT 0, "
                + "[sort_order] INT NOT NULL DEFAULT 0, "
                + "[is_deleted] BIT NOT NULL DEFAULT 0, "
                + "[client_updated_ms] BIGINT NOT NULL DEFAULT 0, "
                + "[created_at] DATETIME2 NOT NULL DEFAULT SYSUTCDATETIME(), "
                + "[updated_at] DATETIME2 NOT NULL DEFAULT SYSUTCDATETIME()); "
                + "EXEC sp_executesql N'CREATE INDEX [IX_calendar_notes_date] ON [diet_tracker_schema].[calendar_notes] ([note_date], [is_deleted]);'; "
                + "END; "
                + "END TRY BEGIN CATCH END CATCH; SELECT 1 AS success;";
    }

    public static String getAllNotesQuery() {
        return "IF OBJECT_ID(N'[diet_tracker_schema].[calendar_notes]', N'U') IS NOT NULL "
                + "BEGIN EXEC sp_executesql N'"
                + "SELECT [note_id], "
                + "CONVERT(VARCHAR(10), [note_date], 23) AS [note_date], "
                + "[title], [description], [note_time], [color_hex], "
                + "CAST([is_done] AS INT) AS [is_done], "
                + "[sort_order], "
                + "CAST([is_deleted] AS INT) AS [is_deleted], "
                + "CAST([client_updated_ms] AS NVARCHAR(30)) AS [client_updated_ms] "
                + "FROM [diet_tracker_schema].[calendar_notes] "
                + "ORDER BY [note_date] ASC, [sort_order] ASC, [client_updated_ms] ASC;"
                + "'; END";
    }

    public static String upsertNoteQuery(CalendarNote note) {
        if (note == null) return "SELECT 1 AS success;";
        return upsertMultipleNotesQuery(Collections.singletonList(note));
    }

    public static String upsertMultipleNotesQuery(List<CalendarNote> notes) {
        if (notes == null || notes.isEmpty()) return "SELECT 1 AS success;";

        StringBuilder sb = new StringBuilder();
        sb.append("SET NOCOUNT ON; BEGIN TRANSACTION; ");

        for (CalendarNote note : notes) {
            if (note == null) continue;
            String sqlId = toSqlNVarChar(note.getId(), 64);
            String sqlDate = "CAST('" + escapeSql(note.getDate()) + "' AS DATE)";
            String sqlTitle = toSqlNVarChar(note.getTitle(), 500);
            String descText = note.getDescription() != null ? note.getDescription() : "";
            String sqlDesc = descText.trim().isEmpty() ? "NULL" : "N'" + escapeSql(descText) + "'";
            String timeText = note.getTimeText() != null ? note.getTimeText().trim() : "";
            String sqlTime = timeText.isEmpty() ? "NULL" : toSqlNVarChar(timeText, 50);
            String sqlColor = toSqlNVarChar(CalendarNote.sanitizeColorHex(note.getColorHex()), 16);
            int doneBit = note.isDone() ? 1 : 0;
            int delBit = note.isDeleted() ? 1 : 0;
            long ts = note.getClientUpdatedMs();

            sb.append("MERGE [diet_tracker_schema].[calendar_notes] AS target ")
              .append("USING (SELECT ").append(sqlId).append(" AS [note_id]) AS src ")
              .append("ON target.[note_id] = src.[note_id] ")
              .append("WHEN MATCHED AND ").append(ts).append(" >= target.[client_updated_ms] THEN UPDATE SET ")
              .append("[note_date] = ").append(sqlDate).append(", ")
              .append("[title] = ").append(sqlTitle).append(", ")
              .append("[description] = ").append(sqlDesc).append(", ")
              .append("[note_time] = ").append(sqlTime).append(", ")
              .append("[color_hex] = ").append(sqlColor).append(", ")
              .append("[is_done] = ").append(doneBit).append(", ")
              .append("[sort_order] = ").append(note.getSortOrder()).append(", ")
              .append("[is_deleted] = ").append(delBit).append(", ")
              .append("[client_updated_ms] = ").append(ts).append(", ")
              .append("[updated_at] = SYSUTCDATETIME() ")
              .append("WHEN NOT MATCHED THEN INSERT (")
              .append("[note_id], [note_date], [title], [description], [note_time], ")
              .append("[color_hex], [is_done], [sort_order], [is_deleted], [client_updated_ms]) VALUES (")
              .append(sqlId).append(", ").append(sqlDate).append(", ").append(sqlTitle).append(", ")
              .append(sqlDesc).append(", ").append(sqlTime).append(", ").append(sqlColor).append(", ")
              .append(doneBit).append(", ").append(note.getSortOrder()).append(", ").append(delBit).append(", ")
              .append(ts).append("); ");
        }

        sb.append("COMMIT TRANSACTION; SELECT 1 AS success;");
        return sb.toString();
    }

    public static String softDeleteNoteQuery(String noteId, long clientUpdatedMs) {
        if (noteId == null || noteId.trim().isEmpty()) return "SELECT 1 AS success;";
        String sqlId = toSqlNVarChar(noteId.trim(), 64);
        return "SET NOCOUNT ON; UPDATE [diet_tracker_schema].[calendar_notes] "
                + "SET [is_deleted] = 1, [client_updated_ms] = " + clientUpdatedMs + ", [updated_at] = SYSUTCDATETIME() "
                + "WHERE [note_id] = " + sqlId + "; SELECT 1 AS success;";
    }
}
'@

Write-NewFileUtf8NoBom "main\java\com\lukaszjag\diet_tracker_android\tools\calendar_tools\cloud\CalendarNotesAzureSync.java" @'
package com.lukaszjag.diet_tracker_android.tools.calendar_tools.cloud;

import android.content.Context;
import android.util.Log;

import com.lukaszjag.diet_tracker_android.tools.calendar_tools.CalendarNote;
import com.lukaszjag.diet_tracker_android.tools.calendar_tools.CalendarNotesStorage;
import com.lukaszjag.diet_tracker_android.tools.cloud_data_tools.AzureDataCallback;
import com.lukaszjag.diet_tracker_android.tools.cloud_data_tools.GetFromSQLDatabase;
import com.lukaszjag.diet_tracker_android.tools.sql_tools.RowInTable;

import java.util.ArrayList;
import java.util.List;
import java.util.Locale;

public class CalendarNotesAzureSync {

    private static final String TAG = "CalendarNotesAzureSync";
    private static boolean schemaEnsured = false;

    public interface SyncCallback {
        void onComplete(boolean updatedOrSuccess, String errorMessage);
    }

    public static void ensureSchemaOnce(Context context) {
        if (schemaEnsured) return;
        ensureSchema(context, null);
    }

    public static void ensureSchema(Context context, SyncCallback callback) {
        String q = CalendarNotesQueryMaker.ensureCalendarNotesSchemaQuery();
        GetFromSQLDatabase.runAzureQueryAIChat(q, new AzureDataCallback() {
            @Override
            public void onSuccess(ArrayList<RowInTable> resultTable) {
                schemaEnsured = true;
                if (callback != null) callback.onComplete(true, null);
            }

            @Override
            public void onFailure(String errorMessage) {
                Log.w(TAG, "Ensure schema failed: " + errorMessage);
                if (callback != null) callback.onComplete(false, errorMessage);
            }
        });
    }

    public static void pushNote(Context context, CalendarNote note, SyncCallback callback) {
        if (context == null || note == null) return;
        final Context appCtx = context.getApplicationContext();
        pushNoteInternal(appCtx, note, true, callback);
    }

    private static void pushNoteInternal(Context appCtx, CalendarNote note, boolean allowSchemaRetry, SyncCallback callback) {
        String query = CalendarNotesQueryMaker.upsertNoteQuery(note);
        GetFromSQLDatabase.runAzureQueryAIChat(query, new AzureDataCallback() {
            @Override
            public void onSuccess(ArrayList<RowInTable> resultTable) {
                schemaEnsured = true;
                CalendarNotesStorage.markClean(appCtx, note.getId());
                if (callback != null) callback.onComplete(true, null);
            }

            @Override
            public void onFailure(String errorMessage) {
                String lower = errorMessage != null ? errorMessage.toLowerCase(Locale.ROOT) : "";
                if (allowSchemaRetry && (lower.contains("invalid object name") || lower.contains("calendar_notes"))) {
                    ensureSchema(appCtx, (ok, err) -> {
                        if (ok) {
                            pushNoteInternal(appCtx, note, false, callback);
                        } else if (callback != null) {
                            callback.onComplete(false, err != null ? err : errorMessage);
                        }
                    });
                } else {
                    Log.e(TAG, "Push note failed: " + errorMessage);
                    if (callback != null) callback.onComplete(false, errorMessage);
                }
            }
        });
    }

    public static void pushDirtyNotes(Context context, SyncCallback callback) {
        if (context == null) return;
        final Context appCtx = context.getApplicationContext();
        List<CalendarNote> dirty = CalendarNotesStorage.getDirtyNotes(appCtx);
        if (dirty.isEmpty()) {
            if (callback != null) callback.onComplete(true, null);
            return;
        }
        pushBatchInternal(appCtx, dirty, 0, true, callback);
    }

    public static void uploadAllLocalNotes(Context context, SyncCallback callback) {
        if (context == null) return;
        final Context appCtx = context.getApplicationContext();
        List<CalendarNote> all = CalendarNotesStorage.getAllNotesIncludingDeleted(appCtx);
        if (all.isEmpty()) {
            if (callback != null) callback.onComplete(true, null);
            return;
        }
        ensureSchema(appCtx, (ok, err) -> {
            if (!ok) {
                if (callback != null) callback.onComplete(false, err);
                return;
            }
            pushBatchInternal(appCtx, all, 0, false, callback);
        });
    }

    private static void pushBatchInternal(
            Context appCtx, List<CalendarNote> notes, int offset, boolean allowSchemaRetry, SyncCallback callback) {
        if (offset >= notes.size()) {
            if (callback != null) callback.onComplete(true, null);
            return;
        }
        int end = Math.min(offset + 50, notes.size());
        List<CalendarNote> chunk = notes.subList(offset, end);
        String query = CalendarNotesQueryMaker.upsertMultipleNotesQuery(chunk);

        GetFromSQLDatabase.runAzureQueryAIChat(query, new AzureDataCallback() {
            @Override
            public void onSuccess(ArrayList<RowInTable> resultTable) {
                schemaEnsured = true;
                List<String> ids = new ArrayList<>(chunk.size());
                for (CalendarNote n : chunk) ids.add(n.getId());
                CalendarNotesStorage.markCleanBatch(appCtx, ids);
                pushBatchInternal(appCtx, notes, end, allowSchemaRetry, callback);
            }

            @Override
            public void onFailure(String errorMessage) {
                String lower = errorMessage != null ? errorMessage.toLowerCase(Locale.ROOT) : "";
                if (allowSchemaRetry && (lower.contains("invalid object name") || lower.contains("calendar_notes"))) {
                    ensureSchema(appCtx, (ok, err) -> {
                        if (ok) {
                            pushBatchInternal(appCtx, notes, offset, false, callback);
                        } else if (callback != null) {
                            callback.onComplete(false, err != null ? err : errorMessage);
                        }
                    });
                } else {
                    Log.e(TAG, "Push batch failed: " + errorMessage);
                    if (callback != null) callback.onComplete(false, errorMessage);
                }
            }
        });
    }

    public static void pullFromAzure(Context context, SyncCallback callback) {
        if (context == null) return;
        final Context appCtx = context.getApplicationContext();
        String query = CalendarNotesQueryMaker.getAllNotesQuery();

        GetFromSQLDatabase.runAzureQueryAIChat(query, new AzureDataCallback() {
            @Override
            public void onSuccess(ArrayList<RowInTable> resultTable) {
                List<CalendarNote> cloudList = new ArrayList<>();
                if (resultTable != null) {
                    for (RowInTable row : resultTable) {
                        String id = safeStr(row.getValue("note_id"), "");
                        String date = safeStr(row.getValue("note_date"), "");
                        if (id.isEmpty() || date.isEmpty()) continue;
                        if (date.length() > 10) date = date.substring(0, 10);

                        String title = safeStr(row.getValue("title"), "");
                        String desc = safeStr(row.getValue("description"), "");
                        String timeTxt = safeStr(row.getValue("note_time"), "");
                        String colorHex = safeStr(row.getValue("color_hex"), CalendarNote.DEFAULT_COLOR_HEX);
                        boolean isDone = parseBool(row.getValue("is_done"));
                        int sortOrder = parseInt(row.getValue("sort_order"));
                        boolean isDeleted = parseBool(row.getValue("is_deleted"));
                        long updatedMs = parseLong(row.getValue("client_updated_ms"));

                        cloudList.add(new CalendarNote(
                                id, date, title, desc, timeTxt, colorHex,
                                isDone, sortOrder, isDeleted, updatedMs));
                    }
                }
                boolean anyChanged = CalendarNotesStorage.mergeFromCloud(appCtx, cloudList);
                if (callback != null) callback.onComplete(anyChanged, null);
            }

            @Override
            public void onFailure(String errorMessage) {
                Log.e(TAG, "Pull from Azure failed: " + errorMessage);
                if (callback != null) callback.onComplete(false, errorMessage);
            }
        });
    }

    public static void syncNow(Context context, SyncCallback callback) {
        if (context == null) return;
        final Context appCtx = context.getApplicationContext();

        Runnable doPushAndPull = () -> pushDirtyNotes(appCtx, (pushOk, pushErr) ->
                pullFromAzure(appCtx, (updated, pullErr) -> {
                    String err = pushErr != null ? pushErr : pullErr;
                    if (callback != null) callback.onComplete(updated, err);
                }));

        if (!schemaEnsured) {
            ensureSchema(appCtx, (ok, err) -> doPushAndPull.run());
        } else {
            doPushAndPull.run();
        }
    }

    private static String safeStr(String s, String fallback) {
        if (s == null || "null".equalsIgnoreCase(s.trim())) return fallback;
        return s;
    }

    private static boolean parseBool(String s) {
        if (s == null) return false;
        String t = s.trim();
        return "1".equals(t) || "1.0".equals(t) || "true".equalsIgnoreCase(t);
    }

    private static int parseInt(String s) {
        if (s == null || s.trim().isEmpty() || "null".equalsIgnoreCase(s.trim())) return 0;
        try {
            return Integer.parseInt(s.trim());
        } catch (Exception e) {
            try {
                return (int) Double.parseDouble(s.trim());
            } catch (Exception ignored) {
                return 0;
            }
        }
    }

    private static long parseLong(String s) {
        if (s == null || s.trim().isEmpty() || "null".equalsIgnoreCase(s.trim())) return 0L;
        try {
            return Long.parseLong(s.trim());
        } catch (Exception e) {
            try {
                return (long) Double.parseDouble(s.trim());
            } catch (Exception ignored) {
                return 0L;
            }
        }
    }
}
'@

Write-NewFileUtf8NoBom "main\java\com\lukaszjag\diet_tracker_android\gui\calendar\CalendarActivity.java" @'
package com.lukaszjag.diet_tracker_android.gui.calendar;

import android.app.Dialog;
import android.graphics.Color;
import android.graphics.Paint;
import android.graphics.Typeface;
import android.graphics.drawable.ColorDrawable;
import android.graphics.drawable.GradientDrawable;
import android.os.Bundle;
import android.text.Editable;
import android.text.TextWatcher;
import android.util.DisplayMetrics;
import android.util.TypedValue;
import android.view.Gravity;
import android.view.LayoutInflater;
import android.view.View;
import android.view.ViewGroup;
import android.view.Window;
import android.widget.ArrayAdapter;
import android.widget.Button;
import android.widget.CheckBox;
import android.widget.EditText;
import android.widget.FrameLayout;
import android.widget.LinearLayout;
import android.widget.PopupMenu;
import android.widget.ScrollView;
import android.widget.Spinner;
import android.widget.TextView;
import android.widget.Toast;

import androidx.annotation.Nullable;
import androidx.appcompat.app.AlertDialog;
import androidx.appcompat.app.AppCompatActivity;
import androidx.core.graphics.ColorUtils;

import com.google.android.material.timepicker.MaterialTimePicker;
import com.google.android.material.timepicker.TimeFormat;
import com.lukaszjag.diet_tracker_android.R;
import com.lukaszjag.diet_tracker_android.tools.calendar_tools.CalendarNote;
import com.lukaszjag.diet_tracker_android.tools.calendar_tools.CalendarNotesStorage;
import com.lukaszjag.diet_tracker_android.tools.calendar_tools.cloud.CalendarNotesAzureSync;
import com.lukaszjag.diet_tracker_android.tools.date_tools.MyDate;
import com.lukaszjag.diet_tracker_android.tools.settings.AppColorConfig;
import com.lukaszjag.diet_tracker_android.tools.settings.AppSettings;
import com.lukaszjag.diet_tracker_android.tools.theme.ThemeHelper;
import com.lukaszjag.diet_tracker_android.tools.widget.ColorHueBarView;
import com.lukaszjag.diet_tracker_android.tools.widget.ColorSatValView;

import java.text.DateFormatSymbols;
import java.text.SimpleDateFormat;
import java.util.ArrayList;
import java.util.Calendar;
import java.util.Date;
import java.util.List;
import java.util.Locale;
import java.util.Map;

public class CalendarActivity extends AppCompatActivity {

    private View rootLayout;
    private View toolbarLayout;
    private View monthBarLayout;
    private View weekdayBarLayout;
    private View topGridDivider;
    private LinearLayout gridContainer;

    private Button btnBack;
    private TextView tvToolbarTitle;
    private Button btnToday;
    private Button btnMenu;

    private Button btnPrevMonth;
    private TextView tvMonthYear;
    private Button btnNextMonth;

    private Button btnFabAdd;

    private final TextView[] weekdayHeaders = new TextView[7];
    private final List<DayCellViews> cellViewsList = new ArrayList<>(42);

    private Calendar currentDisplayCalendar;
    private String selectedSqlDate;

    private Dialog activeDayDialog;
    private String activeDayDialogDate;
    private Runnable activeDayDialogRefresh;

    private final SimpleDateFormat sqlDateFormat = new SimpleDateFormat("yyyy-MM-dd", Locale.US);
    private final SimpleDateFormat monthYearFormat = new SimpleDateFormat("MMMM yyyy", Locale.ENGLISH);
    private final SimpleDateFormat dayDialogFormat = new SimpleDateFormat("EEE, MMMM d", Locale.ENGLISH);

    private static class DayCellViews {
        final FrameLayout root;
        final TextView tvDayNum;
        final LinearLayout llDots;

        DayCellViews(FrameLayout root, TextView tvDayNum, LinearLayout llDots) {
            this.root = root;
            this.tvDayNum = tvDayNum;
            this.llDots = llDots;
        }
    }

    @Override
    protected void onCreate(@Nullable Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
        setContentView(R.layout.activity_calendar);

        selectedSqlDate = MyDate.getCurrentDayInSQLFormat();
        currentDisplayCalendar = Calendar.getInstance();
        currentDisplayCalendar.set(Calendar.DAY_OF_MONTH, 1);

        initViews();
        buildCalendarGridCells();
        setupListeners();
        applyStyle();
        renderCalendarGrid();

        CalendarNotesAzureSync.syncNow(this, (updated, err) -> runOnUiThread(() -> {
            if (updated) {
                renderCalendarGrid();
                if (activeDayDialogRefresh != null) {
                    activeDayDialogRefresh.run();
                }
            }
        }));
    }

    @Override
    protected void onResume() {
        super.onResume();
        applyStyle();
        renderCalendarGrid();
        CalendarNotesAzureSync.syncNow(this, (updated, err) -> runOnUiThread(() -> {
            if (updated) {
                renderCalendarGrid();
                if (activeDayDialogRefresh != null) {
                    activeDayDialogRefresh.run();
                }
            }
        }));
    }

    private void initViews() {
        rootLayout = findViewById(R.id.calNotesRoot);
        toolbarLayout = findViewById(R.id.calNotesToolbar);
        monthBarLayout = findViewById(R.id.calNotesMonthBar);
        weekdayBarLayout = findViewById(R.id.calNotesWeekdayBar);
        topGridDivider = findViewById(R.id.calNotesTopDivider);
        gridContainer = findViewById(R.id.calNotesGridContainer);

        btnBack = findViewById(R.id.btnCalendarBack);
        tvToolbarTitle = findViewById(R.id.tvCalendarToolbarTitle);
        btnToday = findViewById(R.id.btnCalendarToday);
        btnMenu = findViewById(R.id.btnCalendarMenu);

        btnPrevMonth = findViewById(R.id.btnCalendarPrevMonth);
        tvMonthYear = findViewById(R.id.tvCalendarMonthYear);
        btnNextMonth = findViewById(R.id.btnCalendarNextMonth);

        btnFabAdd = findViewById(R.id.btnCalendarFabAdd);

        weekdayHeaders[0] = findViewById(R.id.tvWeekdayMon);
        weekdayHeaders[1] = findViewById(R.id.tvWeekdayTue);
        weekdayHeaders[2] = findViewById(R.id.tvWeekdayWed);
        weekdayHeaders[3] = findViewById(R.id.tvWeekdayThu);
        weekdayHeaders[4] = findViewById(R.id.tvWeekdayFri);
        weekdayHeaders[5] = findViewById(R.id.tvWeekdaySat);
        weekdayHeaders[6] = findViewById(R.id.tvWeekdaySun);
    }

    private void buildCalendarGridCells() {
        gridContainer.removeAllViews();
        cellViewsList.clear();
        LayoutInflater inflater = LayoutInflater.from(this);

        for (int row = 0; row < 6; row++) {
            LinearLayout rowLayout = new LinearLayout(this);
            rowLayout.setOrientation(LinearLayout.HORIZONTAL);
            rowLayout.setLayoutParams(new LinearLayout.LayoutParams(
                    LinearLayout.LayoutParams.MATCH_PARENT, 0, 1f));
            rowLayout.setWeightSum(7f);

            for (int col = 0; col < 7; col++) {
                View cell = inflater.inflate(R.layout.item_calendar_note_day_cell, rowLayout, false);
                FrameLayout root = cell.findViewById(R.id.calDayCellRoot);
                TextView tvNum = cell.findViewById(R.id.tvCalDayCellNumber);
                LinearLayout llDots = cell.findViewById(R.id.llCalDayCellDots);
                cellViewsList.add(new DayCellViews(root, tvNum, llDots));
                rowLayout.addView(cell);
            }
            gridContainer.addView(rowLayout);
        }
    }

    private void setupListeners() {
        btnBack.setOnClickListener(v -> finish());
        btnPrevMonth.setOnClickListener(v -> shiftMonth(-1));
        btnNextMonth.setOnClickListener(v -> shiftMonth(1));
        tvMonthYear.setOnClickListener(v -> showMonthYearPickerDialog());

        btnToday.setOnClickListener(v -> jumpToToday());
        btnMenu.setOnClickListener(this::showToolbarPopupMenu);

        btnFabAdd.setOnClickListener(v -> {
            String targetDate = (selectedSqlDate != null && !selectedSqlDate.trim().isEmpty())
                    ? selectedSqlDate : MyDate.getCurrentDayInSQLFormat();
            showAddOrEditNoteDialog(targetDate, null, () -> renderCalendarGrid());
        });
    }

    private void shiftMonth(int delta) {
        currentDisplayCalendar.add(Calendar.MONTH, delta);
        currentDisplayCalendar.set(Calendar.DAY_OF_MONTH, 1);
        renderCalendarGrid();
    }

    private void jumpToToday() {
        String today = MyDate.getCurrentDayInSQLFormat();
        selectedSqlDate = today;
        currentDisplayCalendar = Calendar.getInstance();
        currentDisplayCalendar.set(Calendar.DAY_OF_MONTH, 1);
        renderCalendarGrid();
    }

    private void syncDisplayedMonthToSqlDate(String sqlDate) {
        try {
            Date parsed = sqlDateFormat.parse(sqlDate);
            if (parsed != null) {
                Calendar c = Calendar.getInstance();
                c.setTime(parsed);
                int y = c.get(Calendar.YEAR);
                int m = c.get(Calendar.MONTH);
                if (y != currentDisplayCalendar.get(Calendar.YEAR)
                        || m != currentDisplayCalendar.get(Calendar.MONTH)) {
                    currentDisplayCalendar.set(Calendar.YEAR, y);
                    currentDisplayCalendar.set(Calendar.MONTH, m);
                    currentDisplayCalendar.set(Calendar.DAY_OF_MONTH, 1);
                }
            }
        } catch (Exception ignored) {}
    }

    private boolean isDarkColorNoteStyle() {
        return CalendarNotesStorage.getUiStyleMode(this) == CalendarNotesStorage.STYLE_DARK_COLORNOTE;
    }

    private void applyStyle() {
        boolean dark = isDarkColorNoteStyle();

        int screenBg = dark ? Color.parseColor("#000000") : AppSettings.getAppColorByKey(this, AppColorConfig.KEY_CAL_BG);
        int toolbarBg = dark ? Color.parseColor("#1F1F1F") : AppSettings.getAppColorByKey(this, AppColorConfig.KEY_HEADER_BG);
        int toolbarText = dark ? Color.parseColor("#E8E8E8") : AppSettings.getAppColorByKey(this, AppColorConfig.KEY_HEADER_TEXT);
        int monthBarBg = dark ? Color.parseColor("#2B2B2B") : AppSettings.getAppColorByKey(this, AppColorConfig.KEY_CARD_BG);
        int monthBarText = dark ? Color.parseColor("#D8D8D8") : AppSettings.getAppColorByKey(this, AppColorConfig.KEY_PRIMARY_TEXT);
        int weekdayBg = dark ? Color.parseColor("#000000") : AppSettings.getAppColorByKey(this, AppColorConfig.KEY_CAL_BG);
        int dividerCol = dark ? Color.parseColor("#282828") : AppSettings.getAppColorByKey(this, AppColorConfig.KEY_DIVIDER);
        int weekdayText = dark ? Color.parseColor("#A0A0A0") : AppSettings.getAppColorByKey(this, AppColorConfig.KEY_SECONDARY_TEXT);
        int satColor = dark ? Color.parseColor("#29B6F6") : AppSettings.getAppColorByKey(this, AppColorConfig.KEY_ACCENT);
        int sunColor = dark ? Color.parseColor("#E53935") : AppSettings.getAppColorByKey(this, AppColorConfig.KEY_CAL_SUNDAY_TEXT);
        int fabBg = dark ? Color.parseColor("#7AC7C4") : AppSettings.getAppColorByKey(this, AppColorConfig.KEY_ACCENT);
        int fabText = dark ? Color.parseColor("#111111") : Color.WHITE;

        rootLayout.setBackgroundColor(screenBg);
        toolbarLayout.setBackgroundColor(toolbarBg);
        monthBarLayout.setBackgroundColor(monthBarBg);
        weekdayBarLayout.setBackgroundColor(weekdayBg);
        topGridDivider.setBackgroundColor(dividerCol);

        tvToolbarTitle.setTextColor(toolbarText);
        styleTransparentBtn(btnBack, toolbarText);
        styleTransparentBtn(btnToday, toolbarText);
        styleTransparentBtn(btnMenu, toolbarText);

        tvMonthYear.setTextColor(monthBarText);
        styleTransparentBtn(btnPrevMonth, monthBarText);
        styleTransparentBtn(btnNextMonth, monthBarText);

        for (int i = 0; i < 7; i++) {
            if (weekdayHeaders[i] == null) continue;
            if (i == 5) weekdayHeaders[i].setTextColor(satColor);
            else if (i == 6) weekdayHeaders[i].setTextColor(sunColor);
            else weekdayHeaders[i].setTextColor(weekdayText);
        }

        GradientDrawable fabGd = new GradientDrawable();
        fabGd.setColor(fabBg);
        fabGd.setCornerRadius(dpToPxFloat(16f));
        btnFabAdd.setBackgroundTintList(null);
        btnFabAdd.setBackground(fabGd);
        btnFabAdd.setTextColor(fabText);
    }

    private void renderCalendarGrid() {
        tvMonthYear.setText(monthYearFormat.format(currentDisplayCalendar.getTime()));

        int displayedYear = currentDisplayCalendar.get(Calendar.YEAR);
        int displayedMonth = currentDisplayCalendar.get(Calendar.MONTH);
        String todaySql = MyDate.getCurrentDayInSQLFormat();

        Calendar startCal = (Calendar) currentDisplayCalendar.clone();
        startCal.set(Calendar.DAY_OF_MONTH, 1);
        int firstDow = startCal.get(Calendar.DAY_OF_WEEK);
        int offsetFromMonday = (firstDow == Calendar.SUNDAY) ? 6 : (firstDow - Calendar.MONDAY);
        startCal.add(Calendar.DAY_OF_MONTH, -offsetFromMonday);

        String firstGridDate = sqlDateFormat.format(startCal.getTime());
        Calendar endCal = (Calendar) startCal.clone();
        endCal.add(Calendar.DAY_OF_MONTH, 41);
        String lastGridDate = sqlDateFormat.format(endCal.getTime());

        Map<String, List<CalendarNote>> notesByDate =
                CalendarNotesStorage.getNotesByDateRange(this, firstGridDate, lastGridDate);

        boolean dark = isDarkColorNoteStyle();
        int inMonthBg = dark ? Color.parseColor("#000000") : AppSettings.getAppColorByKey(this, AppColorConfig.KEY_CAL_EMPTY_DAY_BG);
        int outMonthBg = dark ? Color.parseColor("#242424") : ColorUtils.blendARGB(inMonthBg, Color.GRAY, 0.16f);
        int inTextNormal = dark ? Color.parseColor("#E6E6E6") : AppSettings.getAppColorByKey(this, AppColorConfig.KEY_CAL_DAY_TEXT);
        int outTextNormal = dark ? Color.parseColor("#757575") : ColorUtils.setAlphaComponent(inTextNormal, 110);
        int satColor = dark ? Color.parseColor("#29B6F6") : AppSettings.getAppColorByKey(this, AppColorConfig.KEY_ACCENT);
        int sunColor = dark ? Color.parseColor("#E53935") : AppSettings.getAppColorByKey(this, AppColorConfig.KEY_CAL_SUNDAY_TEXT);
        int satOutColor = ColorUtils.setAlphaComponent(satColor, 115);
        int sunOutColor = ColorUtils.setAlphaComponent(sunColor, 115);
        int cellBorder = dark ? Color.parseColor("#262626") : AppSettings.getAppColorByKey(this, AppColorConfig.KEY_CAL_CELL_BORDER);
        int todayBorder = dark ? Color.parseColor("#448AFF") : AppSettings.getAppColorByKey(this, AppColorConfig.KEY_CAL_SELECTED_BORDER);
        int selectedBorder = dark ? Color.parseColor("#4DB6AC") : AppSettings.getAppColorByKey(this, AppColorConfig.KEY_ACCENT);

        Calendar iter = (Calendar) startCal.clone();
        int dotSizePx = dpToPx(7);
        int dotMarginPx = dpToPx(1.5f);

        for (int i = 0; i < 42 && i < cellViewsList.size(); i++) {
            DayCellViews cell = cellViewsList.get(i);
            final String cellDate = sqlDateFormat.format(iter.getTime());
            int dayNum = iter.get(Calendar.DAY_OF_MONTH);
            boolean inCurrentMonth = (iter.get(Calendar.YEAR) == displayedYear
                    && iter.get(Calendar.MONTH) == displayedMonth);
            int dow = iter.get(Calendar.DAY_OF_WEEK);
            boolean isSat = (dow == Calendar.SATURDAY);
            boolean isSun = (dow == Calendar.SUNDAY);
            boolean isToday = cellDate.equals(todaySql);
            boolean isSelected = cellDate.equals(selectedSqlDate);

            cell.tvDayNum.setText(String.valueOf(dayNum));
            if (isSat) {
                cell.tvDayNum.setTextColor(inCurrentMonth ? satColor : satOutColor);
            } else if (isSun) {
                cell.tvDayNum.setTextColor(inCurrentMonth ? sunColor : sunOutColor);
            } else {
                cell.tvDayNum.setTextColor(inCurrentMonth ? inTextNormal : outTextNormal);
            }
            cell.tvDayNum.setTypeface(null, isToday ? Typeface.BOLD : Typeface.NORMAL);

            GradientDrawable bg = new GradientDrawable();
            bg.setColor(inCurrentMonth ? inMonthBg : outMonthBg);
            if (isToday) {
                bg.setStroke(dpToPx(2f), todayBorder);
            } else if (isSelected) {
                bg.setStroke(dpToPx(1.5f), selectedBorder);
            } else {
                bg.setStroke(1, cellBorder);
            }
            cell.root.setBackground(bg);

            // Render color indicators for notes on this day
            cell.llDots.removeAllViews();
            List<CalendarNote> dayNotes = notesByDate.get(cellDate);
            if (dayNotes != null && !dayNotes.isEmpty()) {
                int maxDots = dayNotes.size() > 5 ? 4 : dayNotes.size();
                for (int nIdx = 0; nIdx < maxDots; nIdx++) {
                    CalendarNote n = dayNotes.get(nIdx);
                    View sq = new View(this);
                    LinearLayout.LayoutParams lp = new LinearLayout.LayoutParams(dotSizePx, dotSizePx);
                    lp.setMargins(dotMarginPx, 0, 0, 0);
                    sq.setLayoutParams(lp);

                    GradientDrawable sqGd = new GradientDrawable();
                    sqGd.setShape(GradientDrawable.RECTANGLE);
                    sqGd.setCornerRadius(dpToPxFloat(1f));
                    int noteCol = n.getColorInt();
                    if (!inCurrentMonth) {
                        noteCol = ColorUtils.setAlphaComponent(noteCol, 140);
                    }
                    if (n.isDone()) {
                        sqGd.setColor(Color.TRANSPARENT);
                        sqGd.setStroke(dpToPx(1.2f), noteCol);
                    } else {
                        sqGd.setColor(noteCol);
                    }
                    sq.setBackground(sqGd);
                    cell.llDots.addView(sq);
                }

                if (dayNotes.size() > 5) {
                    TextView tvMore = new TextView(this);
                    tvMore.setText("+" + (dayNotes.size() - 4));
                    tvMore.setTextSize(TypedValue.COMPLEX_UNIT_SP, 8f);
                    tvMore.setTextColor(inCurrentMonth ? inTextNormal : outTextNormal);
                    tvMore.setPadding(dotMarginPx, 0, 0, 0);
                    cell.llDots.addView(tvMore);
                }
            }

            cell.root.setOnClickListener(v -> {
                selectedSqlDate = cellDate;
                renderCalendarGrid();
                showDayNotesDialog(cellDate);
            });

            cell.root.setOnLongClickListener(v -> {
                selectedSqlDate = cellDate;
                renderCalendarGrid();
                showAddOrEditNoteDialog(cellDate, null, this::renderCalendarGrid);
                return true;
            });

            iter.add(Calendar.DAY_OF_MONTH, 1);
        }
    }

    // =========================================================================
    // DAY NOTES POPUP DIALOG (Matches Screenshots 2 & 3)
    // =========================================================================

    private void showDayNotesDialog(String initialSqlDate) {
        if (activeDayDialog != null && activeDayDialog.isShowing()) {
            activeDayDialog.dismiss();
        }

        final Dialog dialog = new Dialog(this);
        dialog.requestWindowFeature(Window.FEATURE_NO_TITLE);
        dialog.setContentView(R.layout.dialog_calendar_day_notes);

        activeDayDialog = dialog;
        activeDayDialogDate = initialSqlDate;

        LinearLayout llRoot = dialog.findViewById(R.id.llDayDialogRoot);
        Button btnPrev = dialog.findViewById(R.id.btnDayDialogPrev);
        TextView tvTitle = dialog.findViewById(R.id.tvDayDialogTitle);
        Button btnNext = dialog.findViewById(R.id.btnDayDialogNext);
        ScrollView svScroll = dialog.findViewById(R.id.svDayDialogScroll);
        LinearLayout llList = dialog.findViewById(R.id.llDayDialogNotesList);
        TextView tvEmpty = dialog.findViewById(R.id.tvDayDialogEmpty);
        View divider = dialog.findViewById(R.id.viewDayDialogDivider);
        Button btnAdd = dialog.findViewById(R.id.btnDayDialogAdd);

        boolean dark = isDarkColorNoteStyle();
        int dialogBg = dark ? Color.parseColor("#2B2B2B") : AppSettings.getAppColorByKey(this, AppColorConfig.KEY_CARD_BG);
        int rowBg = dark ? Color.parseColor("#0A0A0A") : AppSettings.getAppColorByKey(this, AppColorConfig.KEY_SCREEN_BG);
        int primaryText = dark ? Color.parseColor("#FFFFFF") : AppSettings.getAppColorByKey(this, AppColorConfig.KEY_PRIMARY_TEXT);
        int secondaryText = dark ? Color.parseColor("#9E9E9E") : AppSettings.getAppColorByKey(this, AppColorConfig.KEY_SECONDARY_TEXT);
        int accentCol = dark ? Color.parseColor("#4DB6AC") : AppSettings.getAppColorByKey(this, AppColorConfig.KEY_ACCENT);
        int divCol = dark ? Color.parseColor("#3B3B3B") : AppSettings.getAppColorByKey(this, AppColorConfig.KEY_DIVIDER);

        GradientDrawable rootGd = new GradientDrawable();
        rootGd.setColor(dialogBg);
        rootGd.setCornerRadius(dpToPxFloat(18f));
        llRoot.setBackground(rootGd);

        divider.setBackgroundColor(divCol);
        tvTitle.setTextColor(primaryText);
        tvEmpty.setTextColor(secondaryText);
        styleTransparentBtn(btnPrev, primaryText);
        styleTransparentBtn(btnNext, primaryText);
        styleTransparentBtn(btnAdd, accentCol);

        final DisplayMetrics dm = getResources().getDisplayMetrics();
        final int maxListHeightPx = Math.round(dm.heightPixels * 0.45f);

        final Runnable[] refreshHolder = new Runnable[1];
        refreshHolder[0] = () -> {
            tvTitle.setText(formatDayDialogTitle(activeDayDialogDate));
            List<CalendarNote> notes = CalendarNotesStorage.getNotesForDate(this, activeDayDialogDate);
            llList.removeAllViews();

            if (notes.isEmpty()) {
                tvEmpty.setVisibility(View.VISIBLE);
                svScroll.getLayoutParams().height = ViewGroup.LayoutParams.WRAP_CONTENT;
            } else {
                tvEmpty.setVisibility(View.GONE);
                LayoutInflater inflater = LayoutInflater.from(this);

                for (CalendarNote note : notes) {
                    View row = inflater.inflate(R.layout.item_calendar_day_note, llList, false);
                    LinearLayout rowRoot = row.findViewById(R.id.llDayNoteItemRoot);
                    View colorStrip = row.findViewById(R.id.viewDayNoteColorStrip);
                    LinearLayout textArea = row.findViewById(R.id.llDayNoteTextArea);
                    TextView tvNoteTitle = row.findViewById(R.id.tvDayNoteTitle);
                    TextView tvNoteDesc = row.findViewById(R.id.tvDayNoteDesc);
                    View colorDot = row.findViewById(R.id.viewDayNoteColorDot);
                    View rightDiv = row.findViewById(R.id.viewDayNoteRightDivider);
                    Button btnDelete = row.findViewById(R.id.btnDayNoteDelete);

                    rowRoot.setBackgroundColor(rowBg);
                    rightDiv.setBackgroundColor(divCol);

                    int noteColor = note.getColorInt();
                    colorStrip.setBackgroundColor(noteColor);

                    GradientDrawable dotGd = new GradientDrawable();
                    dotGd.setShape(GradientDrawable.OVAL);
                    dotGd.setColor(noteColor);
                    dotGd.setStroke(dpToPx(1), Color.parseColor("#888888"));
                    colorDot.setBackground(dotGd);

                    tvNoteTitle.setText(note.getDisplayLine());
                    if (note.isDone()) {
                        tvNoteTitle.setTextColor(secondaryText);
                        tvNoteTitle.setPaintFlags(tvNoteTitle.getPaintFlags() | Paint.STRIKE_THRU_TEXT_FLAG);
                    } else {
                        tvNoteTitle.setTextColor(primaryText);
                        tvNoteTitle.setPaintFlags(tvNoteTitle.getPaintFlags() & (~Paint.STRIKE_THRU_TEXT_FLAG));
                    }

                    String desc = note.getDescription().trim();
                    if (!desc.isEmpty()) {
                        tvNoteDesc.setVisibility(View.VISIBLE);
                        tvNoteDesc.setText(desc);
                        tvNoteDesc.setTextColor(secondaryText);
                    } else {
                        tvNoteDesc.setVisibility(View.GONE);
                    }

                    styleTransparentBtn(btnDelete, secondaryText);

                    // Tap strip or color dot -> quick color picker
                    View.OnClickListener quickColorAction = v ->
                            showQuickColorPickerDialog(note, () -> {
                                renderCalendarGrid();
                                refreshHolder[0].run();
                            });
                    colorStrip.setOnClickListener(quickColorAction);
                    colorDot.setOnClickListener(quickColorAction);

                    // Tap text -> full edit note dialog
                    textArea.setOnClickListener(v ->
                            showAddOrEditNoteDialog(note.getDate(), note, () -> {
                                renderCalendarGrid();
                                refreshHolder[0].run();
                            }));

                    // Long tap text -> quick toggle Done
                    textArea.setOnLongClickListener(v -> {
                        note.setDone(!note.isDone());
                        CalendarNote saved = CalendarNotesStorage.saveOrUpdateNote(this, note);
                        CalendarNotesAzureSync.pushNote(this, saved, null);
                        renderCalendarGrid();
                        refreshHolder[0].run();
                        return true;
                    });

                    // Delete button
                    btnDelete.setOnClickListener(v -> confirmDeleteNote(note, () -> {
                        renderCalendarGrid();
                        refreshHolder[0].run();
                    }));

                    llList.addView(row);
                }

                // Cap scroll height when many notes exist
                if (notes.size() > 5) {
                    svScroll.getLayoutParams().height = maxListHeightPx;
                } else {
                    svScroll.getLayoutParams().height = ViewGroup.LayoutParams.WRAP_CONTENT;
                }
            }
            svScroll.requestLayout();
        };

        activeDayDialogRefresh = refreshHolder[0];

        btnPrev.setOnClickListener(v -> {
            activeDayDialogDate = MyDate.getPreviousDayDateSQLFriendlyFormat(activeDayDialogDate);
            selectedSqlDate = activeDayDialogDate;
            syncDisplayedMonthToSqlDate(activeDayDialogDate);
            renderCalendarGrid();
            refreshHolder[0].run();
        });

        btnNext.setOnClickListener(v -> {
            activeDayDialogDate = MyDate.getNextDayDateSQLFriendlyFormat(activeDayDialogDate);
            selectedSqlDate = activeDayDialogDate;
            syncDisplayedMonthToSqlDate(activeDayDialogDate);
            renderCalendarGrid();
            refreshHolder[0].run();
        });

        btnAdd.setOnClickListener(v ->
                showAddOrEditNoteDialog(activeDayDialogDate, null, () -> {
                    renderCalendarGrid();
                    refreshHolder[0].run();
                }));

        dialog.setOnDismissListener(d -> {
            if (activeDayDialog == dialog) {
                activeDayDialog = null;
                activeDayDialogRefresh = null;
            }
        });

        refreshHolder[0].run();
        dialog.show();

        int targetWidth = Math.min(Math.round(dm.widthPixels * 0.90f), dpToPx(480));
        if (dialog.getWindow() != null) {
            dialog.getWindow().setLayout(targetWidth, ViewGroup.LayoutParams.WRAP_CONTENT);
            dialog.getWindow().setBackgroundDrawable(new ColorDrawable(Color.TRANSPARENT));
        }
    }

    private void confirmDeleteNote(CalendarNote note, Runnable onDeleted) {
        AlertDialog dlg = new AlertDialog.Builder(this)
                .setTitle("Delete Note")
                .setMessage("Delete \"" + note.getDisplayLine() + "\"?")
                .setPositiveButton("Delete", (d, w) -> {
                    CalendarNote deleted = CalendarNotesStorage.softDeleteNote(this, note.getId());
                    if (deleted != null) {
                        CalendarNotesAzureSync.pushNote(this, deleted, null);
                    }
                    if (onDeleted != null) onDeleted.run();
                    Toast.makeText(this, "Note deleted", Toast.LENGTH_SHORT).show();
                })
                .setNegativeButton("Cancel", null)
                .create();
        dlg.show();
        ThemeHelper.styleAlertDialog(dlg);
    }

    // =========================================================================
    // QUICK COLOR PICKER & FULL ADD / EDIT NOTE DIALOG
    // =========================================================================

    private void showQuickColorPickerDialog(CalendarNote note, Runnable onUpdated) {
        int pad = dpToPx(14);
        LinearLayout ll = new LinearLayout(this);
        ll.setOrientation(LinearLayout.VERTICAL);
        ll.setPadding(pad, pad, pad, pad);

        LinearLayout swatchesRow = new LinearLayout(this);
        swatchesRow.setOrientation(LinearLayout.HORIZONTAL);
        swatchesRow.setGravity(Gravity.CENTER);
        ll.addView(swatchesRow);

        final AlertDialog[] dlgHolder = new AlertDialog[1];

        for (int i = 0; i < CalendarNote.PRESET_COLOR_HEXES.length; i++) {
            final String hex = CalendarNote.PRESET_COLOR_HEXES[i];
            int col = Color.parseColor(hex);
            boolean isSel = hex.equalsIgnoreCase(note.getColorHex());

            TextView swatch = new TextView(this);
            swatch.setText(isSel ? "\u2713" : "");
            swatch.setGravity(Gravity.CENTER);
            swatch.setTextColor(getContrastTextForColor(col));
            swatch.setTextSize(TypedValue.COMPLEX_UNIT_SP, 14f);
            swatch.setTypeface(null, Typeface.BOLD);

            int size = dpToPx(30);
            LinearLayout.LayoutParams lp = new LinearLayout.LayoutParams(size, size);
            lp.setMargins(dpToPx(3), dpToPx(4), dpToPx(3), dpToPx(4));
            swatch.setLayoutParams(lp);

            GradientDrawable gd = new GradientDrawable();
            gd.setShape(GradientDrawable.OVAL);
            gd.setColor(col);
            if (isSel) gd.setStroke(dpToPx(2.5f), AppSettings.getAppColorByKey(this, AppColorConfig.KEY_PRIMARY_TEXT));
            swatch.setBackground(gd);

            swatch.setOnClickListener(v -> {
                note.setColorHex(hex);
                CalendarNote saved = CalendarNotesStorage.saveOrUpdateNote(this, note);
                CalendarNotesAzureSync.pushNote(this, saved, null);
                if (dlgHolder[0] != null) dlgHolder[0].dismiss();
                if (onUpdated != null) onUpdated.run();
            });
            swatchesRow.addView(swatch);
        }

        AlertDialog dialog = new AlertDialog.Builder(this)
                .setTitle("Note Color")
                .setView(ll)
                .setNeutralButton("Custom RGB...", (d, w) -> showCustomRgbColorDialog(note.getColorInt(), chosenHex -> {
                    note.setColorHex(chosenHex);
                    CalendarNote saved = CalendarNotesStorage.saveOrUpdateNote(this, note);
                    CalendarNotesAzureSync.pushNote(this, saved, null);
                    if (onUpdated != null) onUpdated.run();
                }))
                .setNegativeButton("Cancel", null)
                .create();
        dlgHolder[0] = dialog;
        dialog.show();
        ThemeHelper.styleAlertDialog(dialog);
    }

    private void showAddOrEditNoteDialog(
            String sqlDate,
            @Nullable CalendarNote existingNote,
            @Nullable Runnable onSaved) {

        View view = getLayoutInflater().inflate(R.layout.dialog_calendar_note_edit, null);
        TextView tvHeader = view.findViewById(R.id.tvCalEditHeader);
        EditText etTime = view.findViewById(R.id.etCalNoteTime);
        Button btnPickTime = view.findViewById(R.id.btnCalNotePickTime);
        EditText etTitle = view.findViewById(R.id.etCalNoteTitle);
        EditText etDesc = view.findViewById(R.id.etCalNoteDesc);
        TextView tvColorLbl = view.findViewById(R.id.tvCalEditColorLabel);
        View viewColorPreview = view.findViewById(R.id.viewCalEditColorPreview);
        TextView tvColorHex = view.findViewById(R.id.tvCalEditColorHex);
        Button btnCustomColor = view.findViewById(R.id.btnCalEditCustomColor);
        LinearLayout llSwatches = view.findViewById(R.id.llCalEditSwatches);
        CheckBox cbDone = view.findViewById(R.id.cbCalNoteDone);

        boolean isEdit = (existingNote != null);
        tvHeader.setText((isEdit ? "Edit Note" : "Add Note") + " \u2022 " + formatDayDialogTitle(sqlDate));

        final String[] selectedHex = new String[]{
                isEdit ? existingNote.getColorHex() : CalendarNotesStorage.getLastUsedColorHex(this)
        };

        if (isEdit) {
            etTime.setText(existingNote.getTimeText());
            etTitle.setText(existingNote.getTitle());
            etDesc.setText(existingNote.getDescription());
            cbDone.setChecked(existingNote.isDone());
            etTitle.setSelection(etTitle.getText().length());
        } else {
            cbDone.setChecked(false);
        }

        int primaryText = AppSettings.getAppColorByKey(this, AppColorConfig.KEY_PRIMARY_TEXT);
        int secondaryText = AppSettings.getAppColorByKey(this, AppColorConfig.KEY_SECONDARY_TEXT);
        int accent = AppSettings.getAppColorByKey(this, AppColorConfig.KEY_ACCENT);
        int btnColor = AppSettings.getButtonColor(this);
        int cbTint = AppSettings.getAppColorByKey(this, AppColorConfig.KEY_NOTES_CHECKBOX_TINT);

        tvHeader.setTextColor(primaryText);
        tvColorLbl.setTextColor(secondaryText);
        tvColorHex.setTextColor(secondaryText);
        ThemeHelper.applyEditTextColors(etTime, primaryText, secondaryText, accent);
        ThemeHelper.applyEditTextColors(etTitle, primaryText, secondaryText, accent);
        ThemeHelper.applyEditTextColors(etDesc, primaryText, secondaryText, accent);
        ThemeHelper.applyCheckBoxColors(cbDone, primaryText, cbTint);
        ThemeHelper.applyColorToButton(btnPickTime, btnColor);
        ThemeHelper.applyColorToButton(btnCustomColor, btnColor);

        final Runnable[] refreshSwatches = new Runnable[1];
        refreshSwatches[0] = () -> {
            int selColor = parseColorSafe(selectedHex[0], Color.parseColor(CalendarNote.DEFAULT_COLOR_HEX));
            GradientDrawable prevGd = new GradientDrawable();
            prevGd.setColor(selColor);
            prevGd.setCornerRadius(dpToPxFloat(6f));
            prevGd.setStroke(dpToPx(1), secondaryText);
            viewColorPreview.setBackground(prevGd);
            tvColorHex.setText(selectedHex[0]);

            llSwatches.removeAllViews();
            int size = dpToPx(28);
            int margin = dpToPx(3);
            for (String hex : CalendarNote.PRESET_COLOR_HEXES) {
                int c = Color.parseColor(hex);
                boolean isSel = hex.equalsIgnoreCase(selectedHex[0]);

                TextView sw = new TextView(this);
                sw.setText(isSel ? "\u2713" : "");
                sw.setGravity(Gravity.CENTER);
                sw.setTextColor(getContrastTextForColor(c));
                sw.setTextSize(TypedValue.COMPLEX_UNIT_SP, 13f);
                sw.setTypeface(null, Typeface.BOLD);

                LinearLayout.LayoutParams lp = new LinearLayout.LayoutParams(size, size);
                lp.setMargins(margin, 0, margin, 0);
                sw.setLayoutParams(lp);

                GradientDrawable gd = new GradientDrawable();
                gd.setShape(GradientDrawable.OVAL);
                gd.setColor(c);
                if (isSel) gd.setStroke(dpToPx(2.5f), primaryText);
                sw.setBackground(gd);

                sw.setOnClickListener(v -> {
                    selectedHex[0] = hex;
                    refreshSwatches[0].run();
                });
                llSwatches.addView(sw);
            }
        };
        refreshSwatches[0].run();

        btnCustomColor.setOnClickListener(v -> {
            int curCol = parseColorSafe(selectedHex[0], Color.parseColor(CalendarNote.DEFAULT_COLOR_HEX));
            showCustomRgbColorDialog(curCol, chosenHex -> {
                selectedHex[0] = chosenHex;
                refreshSwatches[0].run();
            });
        });

        btnPickTime.setOnClickListener(v -> showTimeModeChooser(etTime));

        AlertDialog.Builder builder = new AlertDialog.Builder(this)
                .setView(view)
                .setPositiveButton(isEdit ? "Save" : "Add", null)
                .setNegativeButton("Cancel", null);

        if (isEdit) {
            builder.setNeutralButton("Delete", (d, w) -> confirmDeleteNote(existingNote, onSaved));
        }

        AlertDialog dialog = builder.create();
        dialog.show();
        ThemeHelper.styleAlertDialog(dialog);

        dialog.getButton(AlertDialog.BUTTON_POSITIVE).setOnClickListener(v -> {
            String timeTxt = etTime.getText().toString().trim();
            String titleTxt = etTitle.getText().toString().trim();
            String descTxt = etDesc.getText().toString().trim();

            if (titleTxt.isEmpty() && descTxt.isEmpty() && timeTxt.isEmpty()) {
                etTitle.setError("Enter note title or text");
                etTitle.requestFocus();
                return;
            }

            CalendarNote noteToSave;
            if (isEdit) {
                noteToSave = existingNote.copy();
                noteToSave.setDate(sqlDate);
                noteToSave.setTimeText(timeTxt);
                noteToSave.setTitle(titleTxt);
                noteToSave.setDescription(descTxt);
                noteToSave.setColorHex(selectedHex[0]);
                noteToSave.setDone(cbDone.isChecked());
            } else {
                noteToSave = new CalendarNote(sqlDate, titleTxt, descTxt, timeTxt, selectedHex[0]);
                noteToSave.setDone(cbDone.isChecked());
            }

            CalendarNote saved = CalendarNotesStorage.saveOrUpdateNote(this, noteToSave);
            CalendarNotesAzureSync.pushNote(this, saved, null);

            selectedSqlDate = sqlDate;
            syncDisplayedMonthToSqlDate(sqlDate);
            renderCalendarGrid();
            if (onSaved != null) onSaved.run();
            dialog.dismiss();
            Toast.makeText(this, isEdit ? "Note updated" : "Note added", Toast.LENGTH_SHORT).show();
        });
    }

    private void showTimeModeChooser(EditText etTime) {
        String[] options = new String[]{
                "Time Range (HH:mm - HH:mm)",
                "Single Time (HH:mm)",
                "Clear Time"
        };
        AlertDialog dlg = new AlertDialog.Builder(this)
                .setTitle("Select Note Time")
                .setItems(options, (d, which) -> {
                    Calendar now = Calendar.getInstance();
                    int h = now.get(Calendar.HOUR_OF_DAY);
                    int m = now.get(Calendar.MINUTE);
                    if (which == 0) {
                        openTimePicker("Start Time", h, m, (sh, sm) ->
                                openTimePicker("End Time", (sh + 1) % 24, sm, (eh, em) ->
                                        etTime.setText(String.format(Locale.US, "%02d:%02d - %02d:%02d", sh, sm, eh, em))));
                    } else if (which == 1) {
                        openTimePicker("Select Time", h, m, (sh, sm) ->
                                etTime.setText(String.format(Locale.US, "%02d:%02d", sh, sm)));
                    } else {
                        etTime.setText("");
                    }
                })
                .setNegativeButton("Cancel", null)
                .create();
        dlg.show();
        ThemeHelper.styleAlertDialog(dlg);
    }

    private interface OnTimePicked {
        void onPicked(int hour, int minute);
    }

    private void openTimePicker(String title, int initHour, int initMin, OnTimePicked cb) {
        MaterialTimePicker picker = new MaterialTimePicker.Builder()
                .setTimeFormat(TimeFormat.CLOCK_24H)
                .setInputMode(MaterialTimePicker.INPUT_MODE_CLOCK)
                .setHour(Math.max(0, Math.min(23, initHour)))
                .setMinute(Math.max(0, Math.min(59, initMin)))
                .setTitleText(title)
                .build();
        picker.addOnPositiveButtonClickListener(v -> {
            if (cb != null) cb.onPicked(picker.getHour(), picker.getMinute());
        });
        picker.show(getSupportFragmentManager(), "CALENDAR_NOTE_TIME_PICKER");
    }

    private interface OnColorHexPicked {
        void onColorHexPicked(String colorHex);
    }

    private void showCustomRgbColorDialog(int initialColor, OnColorHexPicked listener) {
        View pickerView = getLayoutInflater().inflate(R.layout.dialog_color_picker, null);
        TextView tvTitle = pickerView.findViewById(R.id.cpTitle);
        ColorSatValView satValPicker = pickerView.findViewById(R.id.cpSatValPicker);
        ColorHueBarView huePicker = pickerView.findViewById(R.id.cpHuePicker);
        View colorPreview = pickerView.findViewById(R.id.cpColorPreview);
        EditText etHex = pickerView.findViewById(R.id.cpEtHex);

        int cardBg = AppSettings.getAppColorByKey(this, AppColorConfig.KEY_CARD_BG);
        int primaryText = AppSettings.getAppColorByKey(this, AppColorConfig.KEY_PRIMARY_TEXT);
        int secondaryText = AppSettings.getAppColorByKey(this, AppColorConfig.KEY_SECONDARY_TEXT);
        int accent = AppSettings.getAppColorByKey(this, AppColorConfig.KEY_ACCENT);

        pickerView.setBackgroundColor(cardBg);
        tvTitle.setTextColor(primaryText);
        tvTitle.setText("Pick Calendar Note Color");
        ThemeHelper.applyEditTextColors(etHex, primaryText, secondaryText, accent);

        final float[] hsv = new float[3];
        final boolean[] updating = {false};

        Runnable updateViews = () -> {
            int color = Color.HSVToColor(hsv);
            GradientDrawable gd = new GradientDrawable();
            gd.setColor(color);
            gd.setStroke(2, Color.parseColor("#9E9E9E"));
            colorPreview.setBackground(gd);
            updating[0] = true;
            etHex.setText(String.format("%06X", (0xFFFFFF & color)));
            updating[0] = false;
        };

        Color.colorToHSV(initialColor, hsv);
        huePicker.setHue(hsv[0]);
        satValPicker.setHue(hsv[0]);
        satValPicker.setSatVal(hsv[1], hsv[2]);
        updateViews.run();

        satValPicker.setListener((sat, val) -> {
            hsv[1] = sat;
            hsv[2] = val;
            updateViews.run();
        });

        huePicker.setListener(hue -> {
            hsv[0] = hue;
            satValPicker.setHue(hue);
            updateViews.run();
        });

        etHex.addTextChangedListener(new TextWatcher() {
            @Override public void beforeTextChanged(CharSequence s, int start, int count, int after) {}
            @Override public void onTextChanged(CharSequence s, int start, int before, int count) {
                if (updating[0]) return;
                String hex = s.toString().trim();
                if (hex.length() == 6) {
                    try {
                        int parsed = Color.parseColor("#" + hex);
                        Color.colorToHSV(parsed, hsv);
                        huePicker.setHue(hsv[0]);
                        satValPicker.setHue(hsv[0]);
                        satValPicker.setSatVal(hsv[1], hsv[2]);
                        GradientDrawable gd = new GradientDrawable();
                        gd.setColor(parsed);
                        gd.setStroke(2, Color.parseColor("#9E9E9E"));
                        colorPreview.setBackground(gd);
                    } catch (Exception ignored) {}
                }
            }
            @Override public void afterTextChanged(Editable s) {}
        });

        View.OnClickListener presetClick = v -> {
            int presetColor = Color.parseColor(CalendarNote.DEFAULT_COLOR_HEX);
            int id = v.getId();
            if (id == R.id.cpPresetBlue) presetColor = Color.parseColor("#1E88E5");
            else if (id == R.id.cpPresetGreen) presetColor = Color.parseColor("#43A047");
            else if (id == R.id.cpPresetYellow) presetColor = Color.parseColor("#FDD835");
            else if (id == R.id.cpPresetOrange) presetColor = Color.parseColor("#FB8C00");
            else if (id == R.id.cpPresetPurple) presetColor = Color.parseColor("#8E24AA");
            else if (id == R.id.cpPresetRed) presetColor = Color.parseColor("#E53935");

            Color.colorToHSV(presetColor, hsv);
            huePicker.setHue(hsv[0]);
            satValPicker.setHue(hsv[0]);
            satValPicker.setSatVal(hsv[1], hsv[2]);
            updateViews.run();
        };

        pickerView.findViewById(R.id.cpPresetDefault).setOnClickListener(presetClick);
        pickerView.findViewById(R.id.cpPresetBlue).setOnClickListener(presetClick);
        pickerView.findViewById(R.id.cpPresetGreen).setOnClickListener(presetClick);
        pickerView.findViewById(R.id.cpPresetYellow).setOnClickListener(presetClick);
        pickerView.findViewById(R.id.cpPresetOrange).setOnClickListener(presetClick);
        pickerView.findViewById(R.id.cpPresetPurple).setOnClickListener(presetClick);
        pickerView.findViewById(R.id.cpPresetRed).setOnClickListener(presetClick);

        AlertDialog colorDlg = new AlertDialog.Builder(this)
                .setView(pickerView)
                .setPositiveButton("Select", (d, w) -> {
                    int chosen = Color.HSVToColor(hsv);
                    if (listener != null) {
                        listener.onColorHexPicked(AppSettings.colorToHex(chosen));
                    }
                })
                .setNegativeButton("Cancel", null)
                .create();
        colorDlg.show();
        ThemeHelper.styleAlertDialog(colorDlg);
    }

    // =========================================================================
    // TOOLBAR MENU, MONTH/YEAR PICKER, SEARCH, STYLE, AZURE SYNC
    // =========================================================================

    private void showToolbarPopupMenu(View anchor) {
        PopupMenu menu = new PopupMenu(this, anchor);
        menu.getMenu().add(0, 1, 0, "Jump to Today");
        menu.getMenu().add(0, 2, 1, "Pick Month / Year");
        menu.getMenu().add(0, 3, 2, "Search Calendar Notes");
        menu.getMenu().add(0, 4, 3, "UI Style (Dark ColorNote / App Theme)");
        menu.getMenu().add(0, 5, 4, "Sync with Azure Now");
        menu.getMenu().add(0, 6, 5, "Upload All Local Notes to Azure");

        menu.setOnMenuItemClickListener(item -> {
            switch (item.getItemId()) {
                case 1:
                    jumpToToday();
                    return true;
                case 2:
                    showMonthYearPickerDialog();
                    return true;
                case 3:
                    showSearchNotesDialog();
                    return true;
                case 4:
                    showStylePickerDialog();
                    return true;
                case 5:
                    syncWithAzureNow();
                    return true;
                case 6:
                    uploadAllToAzure();
                    return true;
                default:
                    return false;
            }
        });
        menu.show();
    }

    private void showMonthYearPickerDialog() {
        int pad = dpToPx(16);
        LinearLayout ll = new LinearLayout(this);
        ll.setOrientation(LinearLayout.VERTICAL);
        ll.setPadding(pad, pad, pad, pad);

        String[] months = new DateFormatSymbols(Locale.ENGLISH).getMonths();
        List<String> monthNames = new ArrayList<>();
        for (int i = 0; i < 12; i++) monthNames.add(months[i]);

        Spinner spMonth = new Spinner(this);
        ArrayAdapter<String> mAdapter = new ArrayAdapter<>(this, android.R.layout.simple_spinner_item, monthNames);
        mAdapter.setDropDownViewResource(android.R.layout.simple_spinner_dropdown_item);
        spMonth.setAdapter(mAdapter);
        spMonth.setSelection(currentDisplayCalendar.get(Calendar.MONTH));
        ll.addView(spMonth);

        List<String> years = new ArrayList<>();
        int curYear = currentDisplayCalendar.get(Calendar.YEAR);
        int yearSelIdx = 0;
        for (int y = 2020; y <= 2035; y++) {
            if (y == curYear) yearSelIdx = years.size();
            years.add(String.valueOf(y));
        }

        Spinner spYear = new Spinner(this);
        ArrayAdapter<String> yAdapter = new ArrayAdapter<>(this, android.R.layout.simple_spinner_item, years);
        yAdapter.setDropDownViewResource(android.R.layout.simple_spinner_dropdown_item);
        spYear.setAdapter(yAdapter);
        spYear.setSelection(yearSelIdx);
        LinearLayout.LayoutParams yLp = new LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT);
        yLp.topMargin = dpToPx(10);
        spYear.setLayoutParams(yLp);
        ll.addView(spYear);

        AlertDialog dlg = new AlertDialog.Builder(this)
                .setTitle("Select Month & Year")
                .setView(ll)
                .setPositiveButton("Go", (d, w) -> {
                    int m = spMonth.getSelectedItemPosition();
                    int y = Integer.parseInt(years.get(spYear.getSelectedItemPosition()));
                    currentDisplayCalendar.set(Calendar.YEAR, y);
                    currentDisplayCalendar.set(Calendar.MONTH, m);
                    currentDisplayCalendar.set(Calendar.DAY_OF_MONTH, 1);
                    renderCalendarGrid();
                })
                .setNegativeButton("Cancel", null)
                .create();
        dlg.show();
        ThemeHelper.styleAlertDialog(dlg);
    }

    private void showSearchNotesDialog() {
        int pad = dpToPx(14);
        LinearLayout ll = new LinearLayout(this);
        ll.setOrientation(LinearLayout.VERTICAL);
        ll.setPadding(pad, pad, pad, pad);

        EditText etQuery = new EditText(this);
        etQuery.setHint("Search notes by text or date (YYYY-MM-DD)...");
        etQuery.setMaxLines(1);
        ll.addView(etQuery);

        ScrollView sv = new ScrollView(this);
        LinearLayout.LayoutParams svLp = new LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT, dpToPx(260));
        svLp.topMargin = dpToPx(8);
        sv.setLayoutParams(svLp);
        LinearLayout llResults = new LinearLayout(this);
        llResults.setOrientation(LinearLayout.VERTICAL);
        sv.addView(llResults);
        ll.addView(sv);

        int pText = AppSettings.getAppColorByKey(this, AppColorConfig.KEY_PRIMARY_TEXT);
        int sText = AppSettings.getAppColorByKey(this, AppColorConfig.KEY_SECONDARY_TEXT);
        int accent = AppSettings.getAppColorByKey(this, AppColorConfig.KEY_ACCENT);
        ThemeHelper.applyEditTextColors(etQuery, pText, sText, accent);

        final AlertDialog[] dlgHolder = new AlertDialog[1];

        Runnable refreshSearch = () -> {
            llResults.removeAllViews();
            List<CalendarNote> matches = CalendarNotesStorage.searchActiveNotes(this, etQuery.getText().toString());
            if (matches.isEmpty()) {
                TextView empty = new TextView(this);
                empty.setText("No matching calendar notes.");
                empty.setTextColor(sText);
                empty.setPadding(dpToPx(4), dpToPx(12), dpToPx(4), dpToPx(12));
                llResults.addView(empty);
                return;
            }
            for (CalendarNote n : matches) {
                LinearLayout row = new LinearLayout(this);
                row.setOrientation(LinearLayout.HORIZONTAL);
                row.setGravity(Gravity.CENTER_VERTICAL);
                row.setPadding(dpToPx(4), dpToPx(7), dpToPx(4), dpToPx(7));

                View bar = new View(this);
                bar.setBackgroundColor(n.getColorInt());
                LinearLayout.LayoutParams bLp = new LinearLayout.LayoutParams(dpToPx(4), dpToPx(28));
                bLp.rightMargin = dpToPx(8);
                bar.setLayoutParams(bLp);
                row.addView(bar);

                LinearLayout col = new LinearLayout(this);
                col.setOrientation(LinearLayout.VERTICAL);
                col.setLayoutParams(new LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f));

                TextView tvDate = new TextView(this);
                tvDate.setText(n.getDate() + " (" + formatDayDialogTitle(n.getDate()) + ")");
                tvDate.setTextColor(accent);
                tvDate.setTextSize(TypedValue.COMPLEX_UNIT_SP, 11f);
                col.addView(tvDate);

                TextView tvText = new TextView(this);
                tvText.setText(n.getDisplayLine());
                tvText.setTextColor(n.isDone() ? sText : pText);
                tvText.setTextSize(TypedValue.COMPLEX_UNIT_SP, 13f);
                col.addView(tvText);

                row.addView(col);
                row.setOnClickListener(v -> {
                    if (dlgHolder[0] != null) dlgHolder[0].dismiss();
                    selectedSqlDate = n.getDate();
                    syncDisplayedMonthToSqlDate(n.getDate());
                    renderCalendarGrid();
                    showDayNotesDialog(n.getDate());
                });
                llResults.addView(row);
            }
        };

        etQuery.addTextChangedListener(new TextWatcher() {
            @Override public void beforeTextChanged(CharSequence s, int start, int count, int after) {}
            @Override public void onTextChanged(CharSequence s, int start, int before, int count) { refreshSearch.run(); }
            @Override public void afterTextChanged(Editable s) {}
        });
        refreshSearch.run();

        AlertDialog dialog = new AlertDialog.Builder(this)
                .setTitle("Search Calendar Notes")
                .setView(ll)
                .setNegativeButton("Close", null)
                .create();
        dlgHolder[0] = dialog;
        dialog.show();
        ThemeHelper.styleAlertDialog(dialog);
    }

    private void showStylePickerDialog() {
        String[] modes = new String[]{"Dark ColorNote Style (Default)", "App Theme Colors"};
        int current = CalendarNotesStorage.getUiStyleMode(this);
        AlertDialog dialog = new AlertDialog.Builder(this)
                .setTitle("Choose Calendar UI Style")
                .setSingleChoiceItems(modes, current, (d, which) -> {
                    CalendarNotesStorage.setUiStyleMode(this, which);
                    applyStyle();
                    renderCalendarGrid();
                    d.dismiss();
                })
                .setNegativeButton("Cancel", null)
                .create();
        dialog.show();
        ThemeHelper.styleAlertDialog(dialog);
    }

    private void syncWithAzureNow() {
        Toast.makeText(this, "Syncing calendar notes with Azure SQL...", Toast.LENGTH_SHORT).show();
        CalendarNotesAzureSync.syncNow(this, (updated, err) -> runOnUiThread(() -> {
            if (err != null) {
                Toast.makeText(this, "Azure sync error: " + err, Toast.LENGTH_LONG).show();
            } else {
                renderCalendarGrid();
                if (activeDayDialogRefresh != null) {
                    activeDayDialogRefresh.run();
                }
                Toast.makeText(this, updated ? "Calendar updated from Azure SQL!" : "Calendar up to date!", Toast.LENGTH_SHORT).show();
            }
        }));
    }

    private void uploadAllToAzure() {
        Toast.makeText(this, "Uploading all calendar notes to Azure SQL...", Toast.LENGTH_SHORT).show();
        CalendarNotesAzureSync.uploadAllLocalNotes(this, (ok, err) -> runOnUiThread(() -> {
            if (ok) {
                Toast.makeText(this, "All local calendar notes uploaded to Azure!", Toast.LENGTH_SHORT).show();
            } else {
                Toast.makeText(this, "Upload error: " + err, Toast.LENGTH_LONG).show();
            }
        }));
    }

    // =========================================================================
    // HELPERS
    // =========================================================================

    private String formatDayDialogTitle(String sqlDate) {
        try {
            Date parsed = sqlDateFormat.parse(sqlDate);
            if (parsed != null) {
                return dayDialogFormat.format(parsed);
            }
        } catch (Exception ignored) {}
        return sqlDate;
    }

    private void styleTransparentBtn(Button btn, int textColor) {
        if (btn == null) return;
        TypedValue outVal = new TypedValue();
        getTheme().resolveAttribute(android.R.attr.selectableItemBackgroundBorderless, outVal, true);
        btn.setBackgroundTintList(null);
        btn.setBackgroundResource(outVal.resourceId);
        btn.setTextColor(textColor);
    }

    private int parseColorSafe(String hex, int fallback) {
        try {
            return Color.parseColor(hex);
        } catch (Exception e) {
            return fallback;
        }
    }

    private int getContrastTextForColor(int bgColor) {
        double darkness = 1 - (0.299 * Color.red(bgColor)
                + 0.587 * Color.green(bgColor)
                + 0.114 * Color.blue(bgColor)) / 255.0;
        return darkness > 0.45 ? Color.WHITE : Color.BLACK;
    }

    private int dpToPx(float dp) {
        return Math.round(dp * getResources().getDisplayMetrics().density);
    }

    private float dpToPxFloat(float dp) {
        return dp * getResources().getDisplayMetrics().density;
    }
}
'@

# ==============================================================================
# PART 3: WRITE NEW XML LAYOUTS
# ==============================================================================

Write-NewFileUtf8NoBom "main\res\layout\activity_calendar.xml" @'
<?xml version="1.0" encoding="utf-8"?>
<FrameLayout xmlns:android="http://schemas.android.com/apk/res/android"
    xmlns:app="http://schemas.android.com/apk/res-auto"
    android:id="@+id/calNotesRoot"
    android:layout_width="match_parent"
    android:layout_height="match_parent"
    android:background="#000000">

    <LinearLayout
        android:layout_width="match_parent"
        android:layout_height="match_parent"
        android:orientation="vertical">

        <!-- Top Toolbar -->
        <LinearLayout
            android:id="@+id/calNotesToolbar"
            android:layout_width="match_parent"
            android:layout_height="48dp"
            android:background="#1F1F1F"
            android:gravity="center_vertical"
            android:orientation="horizontal"
            android:paddingStart="4dp"
            android:paddingEnd="4dp">

            <Button
                android:id="@+id/btnCalendarBack"
                style="?android:attr/buttonStyleSmall"
                android:layout_width="40dp"
                android:layout_height="40dp"
                android:insetTop="0dp"
                android:insetBottom="0dp"
                android:minWidth="0dp"
                android:minHeight="0dp"
                android:padding="0dp"
                android:text="&#x2190;"
                android:textColor="#E8E8E8"
                android:textSize="18sp"
                android:textStyle="bold"
                app:backgroundTint="@null" />

            <TextView
                android:id="@+id/tvCalendarToolbarTitle"
                android:layout_width="0dp"
                android:layout_height="wrap_content"
                android:layout_marginStart="6dp"
                android:layout_weight="1"
                android:fontFamily="monospace"
                android:text="Calendar"
                android:textColor="#E8E8E8"
                android:textSize="18sp"
                android:textStyle="bold" />

            <Button
                android:id="@+id/btnCalendarToday"
                style="?android:attr/buttonStyleSmall"
                android:layout_width="wrap_content"
                android:layout_height="36dp"
                android:insetTop="0dp"
                android:insetBottom="0dp"
                android:minWidth="0dp"
                android:minHeight="0dp"
                android:paddingStart="10dp"
                android:paddingTop="0dp"
                android:paddingEnd="10dp"
                android:paddingBottom="0dp"
                android:text="Today"
                android:textAllCaps="false"
                android:textColor="#E8E8E8"
                android:textSize="12sp"
                app:backgroundTint="@null" />

            <Button
                android:id="@+id/btnCalendarMenu"
                style="?android:attr/buttonStyleSmall"
                android:layout_width="38dp"
                android:layout_height="40dp"
                android:insetTop="0dp"
                android:insetBottom="0dp"
                android:minWidth="0dp"
                android:minHeight="0dp"
                android:padding="0dp"
                android:text="&#x22EE;"
                android:textColor="#E8E8E8"
                android:textSize="18sp"
                android:textStyle="bold"
                app:backgroundTint="@null" />
        </LinearLayout>

        <!-- Month Navigation Bar -->
        <LinearLayout
            android:id="@+id/calNotesMonthBar"
            android:layout_width="match_parent"
            android:layout_height="36dp"
            android:background="#2B2B2B"
            android:gravity="center_vertical"
            android:orientation="horizontal"
            android:paddingStart="12dp"
            android:paddingEnd="12dp">

            <Button
                android:id="@+id/btnCalendarPrevMonth"
                style="?android:attr/buttonStyleSmall"
                android:layout_width="60dp"
                android:layout_height="32dp"
                android:insetTop="0dp"
                android:insetBottom="0dp"
                android:minWidth="0dp"
                android:minHeight="0dp"
                android:padding="0dp"
                android:text="&#x25B2;"
                android:textColor="#D8D8D8"
                android:textSize="12sp"
                app:backgroundTint="@null" />

            <TextView
                android:id="@+id/tvCalendarMonthYear"
                android:layout_width="0dp"
                android:layout_height="match_parent"
                android:layout_weight="1"
                android:gravity="center"
                android:text="December 2026"
                android:textColor="#D8D8D8"
                android:textSize="14sp"
                android:textStyle="bold" />

            <Button
                android:id="@+id/btnCalendarNextMonth"
                style="?android:attr/buttonStyleSmall"
                android:layout_width="60dp"
                android:layout_height="32dp"
                android:insetTop="0dp"
                android:insetBottom="0dp"
                android:minWidth="0dp"
                android:minHeight="0dp"
                android:padding="0dp"
                android:text="&#x25BC;"
                android:textColor="#D8D8D8"
                android:textSize="12sp"
                app:backgroundTint="@null" />
        </LinearLayout>

        <!-- Weekday Headers Row -->
        <LinearLayout
            android:id="@+id/calNotesWeekdayBar"
            android:layout_width="match_parent"
            android:layout_height="24dp"
            android:background="#000000"
            android:gravity="center_vertical"
            android:orientation="horizontal"
            android:weightSum="7">

            <TextView
                android:id="@+id/tvWeekdayMon"
                android:layout_width="0dp"
                android:layout_height="wrap_content"
                android:layout_weight="1"
                android:paddingStart="4dp"
                android:text="MON"
                android:textColor="#A0A0A0"
                android:textSize="11sp" />

            <TextView
                android:id="@+id/tvWeekdayTue"
                android:layout_width="0dp"
                android:layout_height="wrap_content"
                android:layout_weight="1"
                android:paddingStart="4dp"
                android:text="TUE"
                android:textColor="#A0A0A0"
                android:textSize="11sp" />

            <TextView
                android:id="@+id/tvWeekdayWed"
                android:layout_width="0dp"
                android:layout_height="wrap_content"
                android:layout_weight="1"
                android:paddingStart="4dp"
                android:text="WED"
                android:textColor="#A0A0A0"
                android:textSize="11sp" />

            <TextView
                android:id="@+id/tvWeekdayThu"
                android:layout_width="0dp"
                android:layout_height="wrap_content"
                android:layout_weight="1"
                android:paddingStart="4dp"
                android:text="THU"
                android:textColor="#A0A0A0"
                android:textSize="11sp" />

            <TextView
                android:id="@+id/tvWeekdayFri"
                android:layout_width="0dp"
                android:layout_height="wrap_content"
                android:layout_weight="1"
                android:paddingStart="4dp"
                android:text="FRI"
                android:textColor="#A0A0A0"
                android:textSize="11sp" />

            <TextView
                android:id="@+id/tvWeekdaySat"
                android:layout_width="0dp"
                android:layout_height="wrap_content"
                android:layout_weight="1"
                android:paddingStart="4dp"
                android:text="SAT"
                android:textColor="#29B6F6"
                android:textSize="11sp" />

            <TextView
                android:id="@+id/tvWeekdaySun"
                android:layout_width="0dp"
                android:layout_height="wrap_content"
                android:layout_weight="1"
                android:paddingStart="4dp"
                android:text="SUN"
                android:textColor="#E53935"
                android:textSize="11sp" />
        </LinearLayout>

        <View
            android:id="@+id/calNotesTopDivider"
            android:layout_width="match_parent"
            android:layout_height="1dp"
            android:background="#282828" />

        <!-- 6x7 Calendar Grid -->
        <LinearLayout
            android:id="@+id/calNotesGridContainer"
            android:layout_width="match_parent"
            android:layout_height="0dp"
            android:layout_weight="1"
            android:orientation="vertical" />
    </LinearLayout>

    <!-- Floating + Button -->
    <Button
        android:id="@+id/btnCalendarFabAdd"
        style="?android:attr/buttonStyleSmall"
        android:layout_width="52dp"
        android:layout_height="52dp"
        android:layout_gravity="bottom|end"
        android:layout_margin="16dp"
        android:elevation="6dp"
        android:insetTop="0dp"
        android:insetBottom="0dp"
        android:minWidth="0dp"
        android:minHeight="0dp"
        android:padding="0dp"
        android:text="+"
        android:textColor="#111111"
        android:textSize="24sp"
        app:backgroundTint="@null" />

</FrameLayout>
'@

Write-NewFileUtf8NoBom "main\res\layout\item_calendar_note_day_cell.xml" @'
<?xml version="1.0" encoding="utf-8"?>
<FrameLayout xmlns:android="http://schemas.android.com/apk/res/android"
    android:id="@+id/calDayCellRoot"
    android:layout_width="0dp"
    android:layout_height="match_parent"
    android:layout_weight="1"
    android:clickable="true"
    android:focusable="true"
    android:foreground="?attr/selectableItemBackground">

    <TextView
        android:id="@+id/tvCalDayCellNumber"
        android:layout_width="wrap_content"
        android:layout_height="wrap_content"
        android:layout_gravity="top|start"
        android:paddingStart="5dp"
        android:paddingTop="3dp"
        android:paddingEnd="2dp"
        android:text="1"
        android:textColor="#E6E6E6"
        android:textSize="12sp" />

    <LinearLayout
        android:id="@+id/llCalDayCellDots"
        android:layout_width="match_parent"
        android:layout_height="wrap_content"
        android:layout_gravity="bottom|end"
        android:gravity="end|center_vertical"
        android:orientation="horizontal"
        android:paddingStart="3dp"
        android:paddingEnd="4dp"
        android:paddingBottom="4dp" />

</FrameLayout>
'@

Write-NewFileUtf8NoBom "main\res\layout\dialog_calendar_day_notes.xml" @'
<?xml version="1.0" encoding="utf-8"?>
<LinearLayout xmlns:android="http://schemas.android.com/apk/res/android"
    xmlns:app="http://schemas.android.com/apk/res-auto"
    android:id="@+id/llDayDialogRoot"
    android:layout_width="match_parent"
    android:layout_height="wrap_content"
    android:background="#2B2B2B"
    android:orientation="vertical">

    <!-- Header: < Wed, December 9 > -->
    <LinearLayout
        android:id="@+id/llDayDialogHeader"
        android:layout_width="match_parent"
        android:layout_height="48dp"
        android:gravity="center_vertical"
        android:orientation="horizontal"
        android:paddingStart="8dp"
        android:paddingEnd="8dp">

        <Button
            android:id="@+id/btnDayDialogPrev"
            style="?android:attr/buttonStyleSmall"
            android:layout_width="42dp"
            android:layout_height="40dp"
            android:insetTop="0dp"
            android:insetBottom="0dp"
            android:minWidth="0dp"
            android:minHeight="0dp"
            android:padding="0dp"
            android:text="&lt;"
            android:textColor="#FFFFFF"
            android:textSize="18sp"
            app:backgroundTint="@null" />

        <TextView
            android:id="@+id/tvDayDialogTitle"
            android:layout_width="0dp"
            android:layout_height="wrap_content"
            android:layout_weight="1"
            android:gravity="center"
            android:text="Wed, December 9"
            android:textColor="#FFFFFF"
            android:textSize="15sp"
            android:textStyle="bold" />

        <Button
            android:id="@+id/btnDayDialogNext"
            style="?android:attr/buttonStyleSmall"
            android:layout_width="42dp"
            android:layout_height="40dp"
            android:insetTop="0dp"
            android:insetBottom="0dp"
            android:minWidth="0dp"
            android:minHeight="0dp"
            android:padding="0dp"
            android:text="&gt;"
            android:textColor="#FFFFFF"
            android:textSize="18sp"
            app:backgroundTint="@null" />
    </LinearLayout>

    <!-- Notes List Area -->
    <ScrollView
        android:id="@+id/svDayDialogScroll"
        android:layout_width="match_parent"
        android:layout_height="wrap_content"
        android:fillViewport="false">

        <LinearLayout
            android:layout_width="match_parent"
            android:layout_height="wrap_content"
            android:orientation="vertical"
            android:paddingStart="6dp"
            android:paddingEnd="6dp"
            android:paddingBottom="4dp">

            <LinearLayout
                android:id="@+id/llDayDialogNotesList"
                android:layout_width="match_parent"
                android:layout_height="wrap_content"
                android:orientation="vertical" />

            <TextView
                android:id="@+id/tvDayDialogEmpty"
                android:layout_width="match_parent"
                android:layout_height="42dp"
                android:gravity="center"
                android:text="No notes for this day"
                android:textColor="#787878"
                android:textSize="12sp"
                android:visibility="gone" />
        </LinearLayout>
    </ScrollView>

    <View
        android:id="@+id/viewDayDialogDivider"
        android:layout_width="match_parent"
        android:layout_height="1dp"
        android:background="#3B3B3B" />

    <!-- Bottom Add Button -->
    <Button
        android:id="@+id/btnDayDialogAdd"
        style="?android:attr/buttonStyleSmall"
        android:layout_width="match_parent"
        android:layout_height="46dp"
        android:insetTop="0dp"
        android:insetBottom="0dp"
        android:minHeight="0dp"
        android:text="Add"
        android:textAllCaps="false"
        android:textColor="#4DB6AC"
        android:textSize="14sp"
        android:textStyle="bold"
        app:backgroundTint="@null" />

</LinearLayout>
'@

Write-NewFileUtf8NoBom "main\res\layout\item_calendar_day_note.xml" @'
<?xml version="1.0" encoding="utf-8"?>
<LinearLayout xmlns:android="http://schemas.android.com/apk/res/android"
    xmlns:app="http://schemas.android.com/apk/res-auto"
    android:id="@+id/llDayNoteItemRoot"
    android:layout_width="match_parent"
    android:layout_height="wrap_content"
    android:layout_marginBottom="4dp"
    android:background="#0A0A0A"
    android:gravity="center_vertical"
    android:minHeight="44dp"
    android:orientation="horizontal">

    <!-- Left Colored Vertical Strip -->
    <View
        android:id="@+id/viewDayNoteColorStrip"
        android:layout_width="5dp"
        android:layout_height="match_parent"
        android:minHeight="44dp"
        android:background="#E53935" />

    <!-- Note Text Content -->
    <LinearLayout
        android:id="@+id/llDayNoteTextArea"
        android:layout_width="0dp"
        android:layout_height="wrap_content"
        android:layout_weight="1"
        android:clickable="true"
        android:focusable="true"
        android:foreground="?attr/selectableItemBackground"
        android:orientation="vertical"
        android:paddingStart="10dp"
        android:paddingTop="8dp"
        android:paddingEnd="6dp"
        android:paddingBottom="8dp">

        <TextView
            android:id="@+id/tvDayNoteTitle"
            android:layout_width="match_parent"
            android:layout_height="wrap_content"
            android:text="15:00 - 15:30 Rozmowa o prace"
            android:textColor="#FFFFFF"
            android:textSize="13.5sp" />

        <TextView
            android:id="@+id/tvDayNoteDesc"
            android:layout_width="match_parent"
            android:layout_height="wrap_content"
            android:layout_marginTop="2dp"
            android:maxLines="2"
            android:ellipsize="end"
            android:textColor="#9E9E9E"
            android:textSize="11sp"
            android:visibility="gone" />
    </LinearLayout>

    <!-- Quick 1-tap Color Swatch -->
    <View
        android:id="@+id/viewDayNoteColorDot"
        android:layout_width="18dp"
        android:layout_height="18dp"
        android:layout_marginEnd="8dp"
        android:clickable="true"
        android:focusable="true" />

    <!-- Vertical Divider -->
    <View
        android:id="@+id/viewDayNoteRightDivider"
        android:layout_width="1dp"
        android:layout_height="26dp"
        android:background="#3B3B3B" />

    <!-- Delete Button -->
    <Button
        android:id="@+id/btnDayNoteDelete"
        style="?android:attr/buttonStyleSmall"
        android:layout_width="38dp"
        android:layout_height="38dp"
        android:insetTop="0dp"
        android:insetBottom="0dp"
        android:minWidth="0dp"
        android:minHeight="0dp"
        android:padding="0dp"
        android:text="&#x2715;"
        android:textColor="#9E9E9E"
        android:textSize="14sp"
        android:textStyle="bold"
        app:backgroundTint="@null" />

</LinearLayout>
'@

Write-NewFileUtf8NoBom "main\res\layout\dialog_calendar_note_edit.xml" @'
<?xml version="1.0" encoding="utf-8"?>
<ScrollView xmlns:android="http://schemas.android.com/apk/res/android"
    android:layout_width="match_parent"
    android:layout_height="wrap_content"
    android:padding="16dp">

    <LinearLayout
        android:layout_width="match_parent"
        android:layout_height="wrap_content"
        android:orientation="vertical">

        <TextView
            android:id="@+id/tvCalEditHeader"
            android:layout_width="match_parent"
            android:layout_height="wrap_content"
            android:layout_marginBottom="10dp"
            android:text="Add Note"
            android:textSize="16sp"
            android:textStyle="bold" />

        <!-- Optional Time Row -->
        <LinearLayout
            android:layout_width="match_parent"
            android:layout_height="wrap_content"
            android:gravity="center_vertical"
            android:orientation="horizontal">

            <EditText
                android:id="@+id/etCalNoteTime"
                android:layout_width="0dp"
                android:layout_height="wrap_content"
                android:layout_weight="1"
                android:hint="Time (optional, e.g. 15:00 - 15:30)"
                android:inputType="text"
                android:maxLines="1"
                android:textSize="13sp" />

            <Button
                android:id="@+id/btnCalNotePickTime"
                style="?android:attr/buttonStyleSmall"
                android:layout_width="wrap_content"
                android:layout_height="34dp"
                android:layout_marginStart="6dp"
                android:insetTop="0dp"
                android:insetBottom="0dp"
                android:text="Pick Time"
                android:textAllCaps="false"
                android:textSize="11sp" />
        </LinearLayout>

        <!-- Note Title -->
        <EditText
            android:id="@+id/etCalNoteTitle"
            android:layout_width="match_parent"
            android:layout_height="wrap_content"
            android:layout_marginTop="8dp"
            android:hint="Note title (e.g. Rozmowa o prace)"
            android:inputType="textCapSentences|textMultiLine"
            android:minLines="1"
            android:textSize="14sp" />

        <!-- Note Description -->
        <EditText
            android:id="@+id/etCalNoteDesc"
            android:layout_width="match_parent"
            android:layout_height="wrap_content"
            android:layout_marginTop="8dp"
            android:gravity="top|start"
            android:hint="Description / details (optional)"
            android:inputType="textCapSentences|textMultiLine"
            android:minLines="2"
            android:textSize="13sp" />

        <!-- Color Selector Header -->
        <LinearLayout
            android:layout_width="match_parent"
            android:layout_height="wrap_content"
            android:layout_marginTop="12dp"
            android:gravity="center_vertical"
            android:orientation="horizontal">

            <TextView
                android:id="@+id/tvCalEditColorLabel"
                android:layout_width="wrap_content"
                android:layout_height="wrap_content"
                android:text="Note Color:"
                android:textSize="12sp"
                android:textStyle="bold" />

            <View
                android:id="@+id/viewCalEditColorPreview"
                android:layout_width="28dp"
                android:layout_height="20dp"
                android:layout_marginStart="8dp"
                android:background="#E53935" />

            <TextView
                android:id="@+id/tvCalEditColorHex"
                android:layout_width="0dp"
                android:layout_height="wrap_content"
                android:layout_marginStart="6dp"
                android:layout_weight="1"
                android:text="#E53935"
                android:textSize="11sp" />

            <Button
                android:id="@+id/btnCalEditCustomColor"
                style="?android:attr/buttonStyleSmall"
                android:layout_width="wrap_content"
                android:layout_height="30dp"
                android:insetTop="0dp"
                android:insetBottom="0dp"
                android:minHeight="0dp"
                android:text="Custom RGB"
                android:textAllCaps="false"
                android:textSize="11sp" />
        </LinearLayout>

        <!-- Preset Color Swatches Row -->
        <HorizontalScrollView
            android:layout_width="match_parent"
            android:layout_height="wrap_content"
            android:layout_marginTop="8dp"
            android:scrollbars="none">

            <LinearLayout
                android:id="@+id/llCalEditSwatches"
                android:layout_width="wrap_content"
                android:layout_height="wrap_content"
                android:orientation="horizontal" />
        </HorizontalScrollView>

        <!-- Done CheckBox -->
        <CheckBox
            android:id="@+id/cbCalNoteDone"
            android:layout_width="wrap_content"
            android:layout_height="wrap_content"
            android:layout_marginTop="10dp"
            android:text="Mark as done (completed)"
            android:textSize="13sp" />

    </LinearLayout>
</ScrollView>
'@

# ==============================================================================
# PART 4: WRITE UNIT TEST
# ==============================================================================

Write-NewFileUtf8NoBom "test\java\com\lukaszjag\diet_tracker_android\CalendarNotesTest.java" @'
package com.lukaszjag.diet_tracker_android;

import static org.junit.Assert.assertEquals;
import static org.junit.Assert.assertFalse;
import static org.junit.Assert.assertNotNull;
import static org.junit.Assert.assertTrue;

import com.lukaszjag.diet_tracker_android.tools.calendar_tools.CalendarNote;
import com.lukaszjag.diet_tracker_android.tools.calendar_tools.cloud.CalendarNotesQueryMaker;

import org.junit.Test;

public class CalendarNotesTest {

    @Test
    public void calendarNoteSerializationAndFormattingWork() {
        CalendarNote note = new CalendarNote(
                "2026-12-09",
                "Rozmowa o prace",
                "Spotkanie online - Zespół O'Connor",
                "15:00 - 15:30",
                "ff1e88e5"
        );
        note.setDone(true);

        assertEquals("#E53935", CalendarNote.sanitizeColorHex(null));
        assertEquals("#1E88E5", CalendarNote.sanitizeColorHex("1e88e5"));
        assertEquals("15:00 - 15:30 Rozmowa o prace", note.getDisplayLine());

        CalendarNote decoded = CalendarNote.fromJsonObject(note.toJsonObject());
        assertNotNull(decoded);
        assertEquals(note.getId(), decoded.getId());
        assertEquals("2026-12-09", decoded.getDate());
        assertEquals("Rozmowa o prace", decoded.getTitle());
        assertEquals("15:00 - 15:30", decoded.getTimeText());
        assertTrue(decoded.isDone());
        assertFalse(decoded.isDeleted());
    }

    @Test
    public void queryMakerBuildsSafeAzureMergeAndSchemaSql() {
        String schemaSql = CalendarNotesQueryMaker.ensureCalendarNotesSchemaQuery();
        assertTrue(schemaSql.contains("[diet_tracker_schema].[calendar_notes]"));
        assertTrue(schemaSql.contains("CREATE TABLE"));

        CalendarNote note = new CalendarNote(
                "2026-12-09",
                "Rozmowa o prace",
                "Notatka z 'apostrofem' i ąęółśżźćń",
                "15:00 - 15:30",
                "#E53935"
        );
        String mergeSql = CalendarNotesQueryMaker.upsertNoteQuery(note);
        assertTrue(mergeSql.contains("MERGE [diet_tracker_schema].[calendar_notes]"));
        assertTrue(mergeSql.contains("N'Rozmowa o prace'"));
        assertTrue(mergeSql.contains("N'Notatka z ''apostrofem'' i ąęółśżźćń'"));
        assertTrue(mergeSql.contains("N'#E53935'"));

        String selectSql = CalendarNotesQueryMaker.getAllNotesQuery();
        assertTrue(selectSql.contains("CONVERT(VARCHAR(10), [note_date], 23)"));
    }
}
'@

# ==============================================================================
# PART 5: VERIFICATION SUMMARY
# ==============================================================================

$ExpectedFiles = @(
    "main\AndroidManifest.xml",
    "main\res\layouts\main\layout\main_window.xml",
    "main\java\com\lukaszjag\diet_tracker_android\gui\main\MainActivity.java",
    "main\java\com\lukaszjag\diet_tracker_android\tools\theme\ThemeHelper.java",
    "main\java\com\lukaszjag\diet_tracker_android\tools\calendar_tools\CalendarNote.java",
    "main\java\com\lukaszjag\diet_tracker_android\tools\calendar_tools\CalendarNotesStorage.java",
    "main\java\com\lukaszjag\diet_tracker_android\tools\calendar_tools\cloud\CalendarNotesQueryMaker.java",
    "main\java\com\lukaszjag\diet_tracker_android\tools\calendar_tools\cloud\CalendarNotesAzureSync.java",
    "main\java\com\lukaszjag\diet_tracker_android\gui\calendar\CalendarActivity.java",
    "main\res\layout\activity_calendar.xml",
    "main\res\layout\item_calendar_note_day_cell.xml",
    "main\res\layout\dialog_calendar_day_notes.xml",
    "main\res\layout\item_calendar_day_note.xml",
    "main\res\layout\dialog_calendar_note_edit.xml",
    "test\java\com\lukaszjag\diet_tracker_android\CalendarNotesTest.java"
)

Write-Host ""
Write-Host "Verifying all 15 files..." -ForegroundColor Cyan
foreach ($rel in $ExpectedFiles) {
    $p = Join-Path $SrcRoot $rel
    if (-not (Test-Path $p)) {
        throw "Verification failed - missing file: $p"
    }
}

Write-Host "SUCCESS: All Calendar Notes files & patches applied cleanly!" -ForegroundColor Green
Write-Host "Note: Azure table [diet_tracker_schema].[calendar_notes] is created automatically on first run." -ForegroundColor Cyan