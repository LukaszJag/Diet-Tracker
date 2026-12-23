# ==============================================================================
# add_azure_daily_stats_sync.ps1
# Implements Option 3 (Hybrid: daily_stats_days + daily_stats_item_logs + daily_stats_templates)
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
    if (-not $m.Success) { throw "Could not find method signature for [$Label]" }
    $startIdx = $m.Index
    $openBraceIdx = $SourceText.IndexOf('{', $startIdx)
    if ($openBraceIdx -lt 0) { throw "Could not find opening brace for [$Label]" }

    $depth = 0; $inString = $false; $inChar = $false; $inLineComment = $false; $inBlockComment = $false; $escaped = $false; $endIdx = -1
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

$ToolsPkgDir = Join-MultiPath $AppRoot @("src", "main", "java", "com", "lukaszjag", "diet_tracker_android", "tools", "daily_stats_tools")
$CloudPkgDir = Join-Path $ToolsPkgDir "cloud"
$GuiPkgDir   = Join-MultiPath $AppRoot @("src", "main", "java", "com", "lukaszjag", "diet_tracker_android", "gui", "daily_stats")
$TestDir     = Join-MultiPath $AppRoot @("src", "test", "java", "com", "lukaszjag", "diet_tracker_android")

$SqlScriptPath   = Join-Path $ScriptDir "create_daily_stats_tables.sql"
$QueryMakerPath  = Join-Path $CloudPkgDir "DailyStatsQueryMaker.java"
$AzureSyncPath   = Join-Path $CloudPkgDir "DailyStatsAzureSync.java"
$ActPath         = Join-Path $GuiPkgDir "DailyStatsActivity.java"
$TestPath        = Join-Path $TestDir "DailyStatsToolsTest.java"

Write-Host "Using App Root: $AppRoot" -ForegroundColor Cyan

$Timestamp = Get-Date -Format "yyyyMMdd_HHmmss"
$BackupDir = Join-MultiPath $ScriptDir @("backups", "azure_daily_stats_$Timestamp")
New-Item -ItemType Directory -Path $BackupDir -Force | Out-Null
foreach ($f in @($QueryMakerPath, $AzureSyncPath, $ActPath, $TestPath)) {
    Backup-IfExists -SourceFile $f -AppRoot $AppRoot -BackupRoot $BackupDir
}
Write-Host "[BACKUP] Created backup at $BackupDir" -ForegroundColor Yellow

# ==============================================================================
# 1. Create T-SQL Script (Run once in SSMS / Azure Data Studio / Azure Portal)
# ==============================================================================
Write-Utf8File -FilePath $SqlScriptPath -Content @'
-- ============================================================================
-- Daily Stats Azure SQL Tables (Option 3: Hybrid JSON + Item Logs + Templates)
-- Run once against your Azure SQL database containing [diet_tracker_schema]
-- ============================================================================

IF NOT EXISTS (SELECT 1 FROM sys.schemas WHERE name = N'diet_tracker_schema')
BEGIN
    EXEC(N'CREATE SCHEMA [diet_tracker_schema]');
END
GO

-- 1. Full daily section state + summary columns
IF OBJECT_ID(N'[diet_tracker_schema].[daily_stats_days]', N'U') IS NULL
BEGIN
    CREATE TABLE [diet_tracker_schema].[daily_stats_days] (
        [id] INT IDENTITY(1,1) NOT NULL PRIMARY KEY,
        [day_date] DATE NOT NULL,
        [section_id] NVARCHAR(50) NOT NULL,
        [total_minutes] INT NOT NULL DEFAULT 0,
        [total_pages] INT NOT NULL DEFAULT 0,
        [hobby_minutes] INT NOT NULL DEFAULT 0,
        [gaming_minutes] INT NOT NULL DEFAULT 0,
        [diff_minutes] INT NOT NULL DEFAULT 0,
        [checked_count] INT NOT NULL DEFAULT 0,
        [total_count] INT NOT NULL DEFAULT 0,
        [comment_text] NVARCHAR(MAX) NULL,
        [payload_json] NVARCHAR(MAX) NOT NULL,
        [client_updated_ms] BIGINT NOT NULL DEFAULT 0,
        [updated_at] DATETIME2 NOT NULL DEFAULT SYSUTCDATETIME(),
        CONSTRAINT [UQ_daily_stats_days_date_section] UNIQUE ([day_date], [section_id])
    );
END
GO

-- 2. Normalized item logs for SQL queries & Power BI reporting
IF OBJECT_ID(N'[diet_tracker_schema].[daily_stats_item_logs]', N'U') IS NULL
BEGIN
    CREATE TABLE [diet_tracker_schema].[daily_stats_item_logs] (
        [id] BIGINT IDENTITY(1,1) NOT NULL PRIMARY KEY,
        [day_date] DATE NOT NULL,
        [section_id] NVARCHAR(50) NOT NULL,
        [category_name] NVARCHAR(200) NULL,
        [item_number] NVARCHAR(20) NULL,
        [item_name] NVARCHAR(300) NOT NULL,
        [activity_name] NVARCHAR(300) NULL,
        [metric_type] NVARCHAR(20) NOT NULL,
        [logged_value] INT NOT NULL DEFAULT 0,
        [logged_expression] NVARCHAR(200) NULL,
        [is_checked] BIT NOT NULL DEFAULT 0,
        [updated_at] DATETIME2 NOT NULL DEFAULT SYSUTCDATETIME()
    );
    CREATE INDEX [IX_daily_stats_item_logs_date_sec]
        ON [diet_tracker_schema].[daily_stats_item_logs] ([day_date], [section_id]);
END
GO

-- 3. Custom section templates synced across devices
IF OBJECT_ID(N'[diet_tracker_schema].[daily_stats_templates]', N'U') IS NULL
BEGIN
    CREATE TABLE [diet_tracker_schema].[daily_stats_templates] (
        [section_id] NVARCHAR(50) NOT NULL PRIMARY KEY,
        [payload_json] NVARCHAR(MAX) NOT NULL,
        [client_updated_ms] BIGINT NOT NULL DEFAULT 0,
        [updated_at] DATETIME2 NOT NULL DEFAULT SYSUTCDATETIME()
    );
END
GO
'@

# ==============================================================================
# 2. DailyStatsQueryMaker.java
# ==============================================================================
Write-Utf8File -FilePath $QueryMakerPath -Content @'
package com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.cloud;

import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.DailyStatSection;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.learning.LearningCategory;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.learning.LearningExcelTable;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.learning.LearningSubcategory;

import java.util.List;

public class DailyStatsQueryMaker {

    public static class ItemLogRow {
        public final String categoryName;
        public final String itemNumber;
        public final String itemName;
        public final String activityName;
        public final String metricType;
        public final int loggedValue;
        public final String loggedExpression;
        public final boolean checked;

        public ItemLogRow(String categoryName, String itemNumber, String itemName,
                          String activityName, String metricType, int loggedValue,
                          String loggedExpression, boolean checked) {
            this.categoryName = categoryName != null ? categoryName : "";
            this.itemNumber = itemNumber != null ? itemNumber : "";
            this.itemName = itemName != null ? itemName : "";
            this.activityName = activityName != null ? activityName : "";
            this.metricType = metricType != null ? metricType : "TIME";
            this.loggedValue = loggedValue;
            this.loggedExpression = loggedExpression != null ? loggedExpression : "";
            this.checked = checked;
        }
    }

    public static String escapeSql(String input) {
        return input == null ? "" : input.replace("'", "''");
    }

    public static String toSqlNVarChar(String input, int maxLen) {
        if (input == null) return "N''";
        String trimmed = (maxLen > 0 && input.length() > maxLen) ? input.substring(0, maxLen) : input;
        return "N'" + escapeSql(trimmed) + "'";
    }

    public static String getDaySectionsQuery(String sqlDate) {
        return "SELECT CONVERT(VARCHAR(10), [day_date], 23) AS [day_date], "
                + "[section_id], [payload_json], "
                + "CAST([client_updated_ms] AS NVARCHAR(30)) AS [client_updated_ms] "
                + "FROM [diet_tracker_schema].[daily_stats_days] "
                + "WHERE [day_date] = '" + escapeSql(sqlDate) + "'";
    }

    public static String getAllTemplatesQuery() {
        return "SELECT [section_id], [payload_json], "
                + "CAST([client_updated_ms] AS NVARCHAR(30)) AS [client_updated_ms] "
                + "FROM [diet_tracker_schema].[daily_stats_templates]";
    }

    public static String upsertTemplateQuery(DailyStatSection section, String payloadJson, long clientUpdatedMs) {
        String sqlSec = toSqlNVarChar(section.getId(), 50);
        String sqlJson = "N'" + escapeSql(payloadJson) + "'";

        return "SET NOCOUNT ON; "
                + "MERGE [diet_tracker_schema].[daily_stats_templates] AS target "
                + "USING (SELECT " + sqlSec + " AS [section_id], " + sqlJson + " AS [payload_json], "
                + clientUpdatedMs + " AS [client_updated_ms]) AS src "
                + "ON target.[section_id] = src.[section_id] "
                + "WHEN MATCHED THEN UPDATE SET "
                + "[payload_json] = src.[payload_json], "
                + "[client_updated_ms] = src.[client_updated_ms], "
                + "[updated_at] = SYSUTCDATETIME() "
                + "WHEN NOT MATCHED THEN INSERT ([section_id], [payload_json], [client_updated_ms]) "
                + "VALUES (src.[section_id], src.[payload_json], src.[client_updated_ms]); "
                + "SELECT 1 AS success;";
    }

    public static String upsertDayAndLogsQuery(
            String sqlDate,
            DailyStatSection section,
            LearningExcelTable table,
            List<ItemLogRow> itemLogs,
            long clientUpdatedMs) {

        int totalMinutes = 0;
        int totalPages = 0;
        int hobbyMinutes = 0;
        int gamingMinutes = 0;
        int diffMinutes = 0;
        int checkedCount = 0;
        int totalCount = 0;

        if (section == DailyStatSection.GENERAL_STATS) {
            totalMinutes = table.getEffectiveNaukaMinutes();
            totalPages = table.getEffectiveReadingPages();
            hobbyMinutes = table.getEffectiveHobbyMinutes();
            gamingMinutes = table.getEffectiveGamingMinutes();
            diffMinutes = table.getNaukaMinusGranieMinutes();
            checkedCount = table.getOgolneCheckedCount() + table.getNaukaCheckedCount();
            totalCount = table.getOgolneTotalCount() + table.getNaukaTotalCount();
        } else {
            totalMinutes = table.getTotalMinutes();
            totalPages = table.getTotalPages();
            if (section == DailyStatSection.HOBBY) hobbyMinutes = totalMinutes;
            if (section == DailyStatSection.GAMING) gamingMinutes = totalMinutes;
            for (LearningCategory cat : table.getCategories()) {
                for (LearningSubcategory sub : cat.getSubcategories()) {
                    totalCount++;
                    if (sub.isChecked()) checkedCount++;
                }
            }
        }

        String safeDate = "'" + escapeSql(sqlDate) + "'";
        String sqlSec = toSqlNVarChar(section.getId(), 50);
        String commentText = table.getComment() != null ? table.getComment().trim() : "";
        String sqlComment = commentText.isEmpty() ? "NULL" : "N'" + escapeSql(commentText) + "'";
        String sqlPayload = "N'" + escapeSql(table.toJsonObject().toString()) + "'";

        StringBuilder sb = new StringBuilder();
        sb.append("SET NOCOUNT ON; BEGIN TRANSACTION; ");

        sb.append("MERGE [diet_tracker_schema].[daily_stats_days] AS target ")
          .append("USING (SELECT CAST(").append(safeDate).append(" AS DATE) AS [day_date], ")
          .append(sqlSec).append(" AS [section_id]) AS src ")
          .append("ON target.[day_date] = src.[day_date] AND target.[section_id] = src.[section_id] ")
          .append("WHEN MATCHED THEN UPDATE SET ")
          .append("[total_minutes] = ").append(totalMinutes).append(", ")
          .append("[total_pages] = ").append(totalPages).append(", ")
          .append("[hobby_minutes] = ").append(hobbyMinutes).append(", ")
          .append("[gaming_minutes] = ").append(gamingMinutes).append(", ")
          .append("[diff_minutes] = ").append(diffMinutes).append(", ")
          .append("[checked_count] = ").append(checkedCount).append(", ")
          .append("[total_count] = ").append(totalCount).append(", ")
          .append("[comment_text] = ").append(sqlComment).append(", ")
          .append("[payload_json] = ").append(sqlPayload).append(", ")
          .append("[client_updated_ms] = ").append(clientUpdatedMs).append(", ")
          .append("[updated_at] = SYSUTCDATETIME() ")
          .append("WHEN NOT MATCHED THEN INSERT ")
          .append("([day_date], [section_id], [total_minutes], [total_pages], [hobby_minutes], ")
          .append("[gaming_minutes], [diff_minutes], [checked_count], [total_count], [comment_text], ")
          .append("[payload_json], [client_updated_ms]) VALUES (")
          .append("src.[day_date], src.[section_id], ")
          .append(totalMinutes).append(", ").append(totalPages).append(", ").append(hobbyMinutes).append(", ")
          .append(gamingMinutes).append(", ").append(diffMinutes).append(", ").append(checkedCount).append(", ")
          .append(totalCount).append(", ").append(sqlComment).append(", ").append(sqlPayload).append(", ")
          .append(clientUpdatedMs).append("); ");

        sb.append("DELETE FROM [diet_tracker_schema].[daily_stats_item_logs] ")
          .append("WHERE [day_date] = CAST(").append(safeDate).append(" AS DATE) ")
          .append("AND [section_id] = ").append(sqlSec).append("; ");

        if (itemLogs != null && !itemLogs.isEmpty()) {
            int batchSize = 200;
            for (int start = 0; start < itemLogs.size(); start += batchSize) {
                int end = Math.min(start + batchSize, itemLogs.size());
                sb.append("INSERT INTO [diet_tracker_schema].[daily_stats_item_logs] ")
                  .append("([day_date], [section_id], [category_name], [item_number], [item_name], ")
                  .append("[activity_name], [metric_type], [logged_value], [logged_expression], [is_checked]) VALUES ");
                for (int i = start; i < end; i++) {
                    ItemLogRow row = itemLogs.get(i);
                    if (i > start) sb.append(", ");
                    sb.append("(")
                      .append("CAST(").append(safeDate).append(" AS DATE), ")
                      .append(sqlSec).append(", ")
                      .append(toSqlNVarChar(row.categoryName, 200)).append(", ")
                      .append(toSqlNVarChar(row.itemNumber, 20)).append(", ")
                      .append(toSqlNVarChar(row.itemName, 300)).append(", ")
                      .append(toSqlNVarChar(row.activityName, 300)).append(", ")
                      .append(toSqlNVarChar(row.metricType, 20)).append(", ")
                      .append(row.loggedValue).append(", ")
                      .append(toSqlNVarChar(row.loggedExpression, 200)).append(", ")
                      .append(row.checked ? 1 : 0)
                      .append(")");
                }
                sb.append("; ");
            }
        }

        sb.append("COMMIT TRANSACTION; SELECT 1 AS success;");
        return sb.toString();
    }
}
'@

# ==============================================================================
# 3. DailyStatsAzureSync.java
# ==============================================================================
Write-Utf8File -FilePath $AzureSyncPath -Content @'
package com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.cloud;

import android.content.Context;
import android.content.SharedPreferences;
import android.os.Handler;
import android.os.Looper;
import android.util.Log;

import com.lukaszjag.diet_tracker_android.tools.cloud_data_tools.AzureDataCallback;
import com.lukaszjag.diet_tracker_android.tools.cloud_data_tools.GetFromSQLDatabase;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.DailyStatSection;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.gaming.GamingStorage;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.general.GeneralStatsStorage;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.hobby.HobbyStorage;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.learning.LearningActivityRow;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.learning.LearningCategory;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.learning.LearningExcelStorage;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.learning.LearningExcelTable;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.learning.LearningMetric;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.learning.LearningSubcategory;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.reading.ReadingBooksStorage;
import com.lukaszjag.diet_tracker_android.tools.sql_tools.RowInTable;

import org.json.JSONObject;

import java.io.ByteArrayOutputStream;
import java.io.File;
import java.io.FileInputStream;
import java.io.FileOutputStream;
import java.nio.charset.StandardCharsets;
import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

public class DailyStatsAzureSync {

    private static final String TAG = "DailyStatsAzureSync";
    private static final String SYNC_PREFS = "DailyStatsSyncMeta";
    private static final long DEBOUNCE_MS = 450L;

    public interface PullCallback {
        void onComplete(boolean anyUpdated, String errorMessage);
    }

    public interface BulkUploadCallback {
        void onComplete(int succeeded, int failed, String firstError);
    }

    private static class PendingPush {
        final String sqlDate;
        final DailyStatSection section;
        final LearningExcelTable tableSnapshot;
        final long timestampMs;
        Runnable runnable;

        PendingPush(String sqlDate, DailyStatSection section, LearningExcelTable tableSnapshot, long timestampMs) {
            this.sqlDate = sqlDate;
            this.section = section;
            this.tableSnapshot = tableSnapshot;
            this.timestampMs = timestampMs;
        }
    }

    private static final Handler MAIN_HANDLER = new Handler(Looper.getMainLooper());
    private static final Map<String, PendingPush> PENDING_MAP = new LinkedHashMap<>();

    private static SharedPreferences getPrefs(Context context) {
        return context.getApplicationContext().getSharedPreferences(SYNC_PREFS, Context.MODE_PRIVATE);
    }

    public static void markLocalSaved(Context context, String sqlDate, DailyStatSection section) {
        long now = System.currentTimeMillis();
        String key = sqlDate + "_" + section.getId();
        getPrefs(context).edit()
                .putLong("ts_" + key, now)
                .putBoolean("dirty_" + key, true)
                .apply();
    }

    private static long getLocalTimestamp(Context context, String sqlDate, DailyStatSection section) {
        return getPrefs(context).getLong("ts_" + sqlDate + "_" + section.getId(), 0L);
    }

    private static boolean isLocalDirty(Context context, String sqlDate, DailyStatSection section) {
        return getPrefs(context).getBoolean("dirty_" + sqlDate + "_" + section.getId(), false);
    }

    private static void setCleanSynced(Context context, String sqlDate, DailyStatSection section, long ts) {
        String key = sqlDate + "_" + section.getId();
        getPrefs(context).edit()
                .putLong("ts_" + key, ts)
                .putBoolean("dirty_" + key, false)
                .apply();
    }

    public static void pushSectionDebounced(Context context, String sqlDate, DailyStatSection section, LearningExcelTable table) {
        if (context == null || sqlDate == null || section == null || table == null) return;
        final Context appCtx = context.getApplicationContext();
        long now = System.currentTimeMillis();
        String key = sqlDate + "_" + section.getId();

        getPrefs(appCtx).edit()
                .putLong("ts_" + key, now)
                .putBoolean("dirty_" + key, true)
                .apply();

        PendingPush existing = PENDING_MAP.get(key);
        if (existing != null && existing.runnable != null) {
            MAIN_HANDLER.removeCallbacks(existing.runnable);
        }

        final PendingPush next = new PendingPush(sqlDate, section, table.copyWithData(), now);
        next.runnable = () -> {
            PENDING_MAP.remove(key);
            pushSectionNow(appCtx, next.sqlDate, next.section, next.tableSnapshot, next.timestampMs, null);
        };
        PENDING_MAP.put(key, next);
        MAIN_HANDLER.postDelayed(next.runnable, DEBOUNCE_MS);
    }

    public static void flushPending(Context context) {
        if (context == null || PENDING_MAP.isEmpty()) return;
        final Context appCtx = context.getApplicationContext();
        List<PendingPush> list = new ArrayList<>(PENDING_MAP.values());
        PENDING_MAP.clear();
        for (PendingPush p : list) {
            if (p.runnable != null) MAIN_HANDLER.removeCallbacks(p.runnable);
            pushSectionNow(appCtx, p.sqlDate, p.section, p.tableSnapshot, p.timestampMs, null);
        }
    }

    public static void pushSectionNow(Context context, String sqlDate, DailyStatSection section,
                                      LearningExcelTable table, long timestampMs, PullCallback callback) {
        final Context appCtx = context.getApplicationContext();
        List<DailyStatsQueryMaker.ItemLogRow> logs = extractItemLogRows(section, table);
        String query = DailyStatsQueryMaker.upsertDayAndLogsQuery(sqlDate, section, table, logs, timestampMs);

        GetFromSQLDatabase.runAzureQueryAIChat(query, new AzureDataCallback() {
            @Override
            public void onSuccess(ArrayList<RowInTable> resultTable) {
                setCleanSynced(appCtx, sqlDate, section, timestampMs);
                if (callback != null) callback.onComplete(true, null);
            }

            @Override
            public void onFailure(String errorMessage) {
                Log.e(TAG, "Push failed for " + sqlDate + " / " + section.getId() + ": " + errorMessage);
                if (callback != null) callback.onComplete(false, errorMessage);
            }
        });
    }

    public static void pullDayFromAzure(Context context, String sqlDate, PullCallback callback) {
        final Context appCtx = context.getApplicationContext();
        String query = DailyStatsQueryMaker.getDaySectionsQuery(sqlDate);

        GetFromSQLDatabase.runAzureQueryAIChat(query, new AzureDataCallback() {
            @Override
            public void onSuccess(ArrayList<RowInTable> resultTable) {
                boolean anyUpdated = false;
                if (resultTable != null) {
                    for (RowInTable row : resultTable) {
                        String secId = row.getValue("section_id");
                        String json = row.getValue("payload_json");
                        long cloudTs = parseSafeLong(row.getValue("client_updated_ms"));
                        if (secId == null || json == null || json.trim().isEmpty() || "null".equalsIgnoreCase(json)) {
                            continue;
                        }
                        DailyStatSection sec = DailyStatSection.fromId(secId);
                        boolean localExists = hasLocalSavedDay(appCtx, sqlDate, sec);
                        long localTs = getLocalTimestamp(appCtx, sqlDate, sec);
                        boolean dirty = isLocalDirty(appCtx, sqlDate, sec);

                        // Prefer cloud if local doesn't exist yet OR cloud is newer and local isn't dirty
                        if (!localExists || (!dirty && cloudTs > localTs)) {
                            try {
                                LearningExcelTable parsed = LearningExcelTable.fromJsonObject(new JSONObject(json));
                                if (parsed != null && !parsed.getCategories().isEmpty()) {
                                    applyModeFlag(sec, parsed);
                                    saveLocalTable(appCtx, sqlDate, sec, parsed);
                                    setCleanSynced(appCtx, sqlDate, sec, cloudTs);
                                    anyUpdated = true;
                                }
                            } catch (Exception e) {
                                Log.e(TAG, "Failed parsing cloud payload for " + secId, e);
                            }
                        } else if (dirty) {
                            // Push dirty local changes up to Azure
                            LearningExcelTable localTable = loadLocalTable(appCtx, sqlDate, sec);
                            pushSectionNow(appCtx, sqlDate, sec, localTable, Math.max(localTs, System.currentTimeMillis()), null);
                        }
                    }
                }
                if (callback != null) callback.onComplete(anyUpdated, null);
            }

            @Override
            public void onFailure(String errorMessage) {
                Log.e(TAG, "Pull failed for " + sqlDate + ": " + errorMessage);
                if (callback != null) callback.onComplete(false, errorMessage);
            }
        });
    }

    public static void pushTemplate(Context context, DailyStatSection section, LearningExcelTable table) {
        if (context == null || section == null || table == null) return;
        final Context appCtx = context.getApplicationContext();
        long now = System.currentTimeMillis();
        getPrefs(appCtx).edit().putLong("tpl_ts_" + section.getId(), now).apply();

        LearningExcelTable blank = table.copyBlank();
        applyModeFlag(section, blank);
        String query = DailyStatsQueryMaker.upsertTemplateQuery(section, blank.toJsonObject().toString(), now);
        GetFromSQLDatabase.runAzureQueryAIChat(query, new AzureDataCallback() {
            @Override public void onSuccess(ArrayList<RowInTable> resultTable) {}
            @Override public void onFailure(String errorMessage) {
                Log.e(TAG, "Push template failed for " + section.getId() + ": " + errorMessage);
            }
        });
    }

    public static void pullTemplatesFromAzure(Context context, PullCallback callback) {
        final Context appCtx = context.getApplicationContext();
        String query = DailyStatsQueryMaker.getAllTemplatesQuery();

        GetFromSQLDatabase.runAzureQueryAIChat(query, new AzureDataCallback() {
            @Override
            public void onSuccess(ArrayList<RowInTable> resultTable) {
                boolean updated = false;
                if (resultTable != null) {
                    for (RowInTable row : resultTable) {
                        String secId = row.getValue("section_id");
                        String json = row.getValue("payload_json");
                        long cloudTs = parseSafeLong(row.getValue("client_updated_ms"));
                        if (secId == null || json == null || json.trim().isEmpty() || "null".equalsIgnoreCase(json)) continue;

                        DailyStatSection sec = DailyStatSection.fromId(secId);
                        long localTs = getPrefs(appCtx).getLong("tpl_ts_" + sec.getId(), 0L);
                        if (cloudTs > localTs) {
                            try {
                                LearningExcelTable parsed = LearningExcelTable.fromJsonObject(new JSONObject(json));
                                if (parsed != null && !parsed.getCategories().isEmpty()) {
                                    applyModeFlag(sec, parsed);
                                    saveLocalTemplate(appCtx, sec, parsed);
                                    getPrefs(appCtx).edit().putLong("tpl_ts_" + sec.getId(), cloudTs).apply();
                                    updated = true;
                                }
                            } catch (Exception e) {
                                Log.e(TAG, "Failed parsing template for " + secId, e);
                            }
                        }
                    }
                }
                if (callback != null) callback.onComplete(updated, null);
            }

            @Override
            public void onFailure(String errorMessage) {
                if (callback != null) callback.onComplete(false, errorMessage);
            }
        });
    }

    public static void uploadAllLocalDataToAzure(Context context, BulkUploadCallback callback) {
        final Context appCtx = context.getApplicationContext();
        flushPending(appCtx);

        List<Runnable> tasks = new ArrayList<>();
        final int[] counts = new int[]{0, 0}; // [0]=success, [1]=fail
        final String[] firstErr = new String[]{null};

        // 1. Collect all saved day files across all 5 sections
        for (DailyStatSection sec : DailyStatSection.values()) {
            File dir = new File(appCtx.getFilesDir(), getLocalSubdirForSection(sec));
            File[] files = dir.exists() ? dir.listFiles((d, name) -> name.endsWith(".json")) : null;
            if (files != null) {
                for (File f : files) {
                    String sqlDate = f.getName().replace(".json", "");
                    LearningExcelTable table = loadLocalTable(appCtx, sqlDate, sec);
                    long ts = Math.max(getLocalTimestamp(appCtx, sqlDate, sec), f.lastModified());
                    tasks.add(() -> {
                        List<DailyStatsQueryMaker.ItemLogRow> logs = extractItemLogRows(sec, table);
                        String q = DailyStatsQueryMaker.upsertDayAndLogsQuery(sqlDate, sec, table, logs, ts);
                        GetFromSQLDatabase.runAzureQueryAIChat(q, new AzureDataCallback() {
                            @Override public void onSuccess(ArrayList<RowInTable> r) {
                                setCleanSynced(appCtx, sqlDate, sec, ts);
                                counts[0]++;
                                runNextTask(tasks, counts, firstErr, callback);
                            }
                            @Override public void onFailure(String err) {
                                counts[1]++;
                                if (firstErr[0] == null) firstErr[0] = err;
                                runNextTask(tasks, counts, firstErr, callback);
                            }
                        });
                    });
                }
            }

            // 2. Collect custom template if saved locally
            File tplFile = getTemplateFileForSection(appCtx, sec);
            if (tplFile.exists()) {
                LearningExcelTable tpl = loadLocalTemplate(appCtx, sec);
                long ts = Math.max(getPrefs(appCtx).getLong("tpl_ts_" + sec.getId(), 0L), tplFile.lastModified());
                tasks.add(() -> {
                    String q = DailyStatsQueryMaker.upsertTemplateQuery(sec, tpl.copyBlank().toJsonObject().toString(), ts);
                    GetFromSQLDatabase.runAzureQueryAIChat(q, new AzureDataCallback() {
                        @Override public void onSuccess(ArrayList<RowInTable> r) {
                            getPrefs(appCtx).edit().putLong("tpl_ts_" + sec.getId(), ts).apply();
                            counts[0]++;
                            runNextTask(tasks, counts, firstErr, callback);
                        }
                        @Override public void onFailure(String err) {
                            counts[1]++;
                            if (firstErr[0] == null) firstErr[0] = err;
                            runNextTask(tasks, counts, firstErr, callback);
                        }
                    });
                });
            }
        }

        if (tasks.isEmpty()) {
            if (callback != null) callback.onComplete(0, 0, null);
            return;
        }
        runNextTask(tasks, counts, firstErr, callback);
    }

    private static void runNextTask(List<Runnable> queue, int[] counts, String[] firstErr, BulkUploadCallback callback) {
        if (queue.isEmpty()) {
            if (callback != null) callback.onComplete(counts[0], counts[1], firstErr[0]);
            return;
        }
        Runnable next = queue.remove(0);
        next.run();
    }

    public static List<DailyStatsQueryMaker.ItemLogRow> extractItemLogRows(
            DailyStatSection section, LearningExcelTable table) {
        List<DailyStatsQueryMaker.ItemLogRow> rows = new ArrayList<>();
        if (table == null) return rows;

        if (section == DailyStatSection.GENERAL_STATS) {
            addSummaryLogIfPresent(rows, "Summary", table.getCzasNaukiLabel(), table.getCzasNaukiMetric());
            addSummaryLogIfPresent(rows, "Summary", table.getCzasHobbyLabel(), table.getCzasHobbyMetric());
            addSummaryLogIfPresent(rows, "Summary", table.getCzytanieStronLabel(), table.getCzytanieStronMetric());
            addSummaryLogIfPresent(rows, "Summary", table.getCzasGraniaLabel(), table.getCzasGraniaMetric());
        }

        for (LearningCategory cat : table.getCategories()) {
            for (LearningSubcategory sub : cat.getSubcategories()) {
                boolean addedAnyForSub = false;
                String itemTitle = sub.getName().trim().isEmpty() ? sub.getNumber() : sub.getName();

                for (LearningActivityRow act : sub.getActivities()) {
                    for (LearningMetric m : act.getMetrics()) {
                        if (m.hasLoggedData()) {
                            int val = m.getType() == LearningMetric.MetricType.TIME
                                    ? m.getLoggedMinutes()
                                    : (m.getType() == LearningMetric.MetricType.PAGES
                                        ? m.getLoggedPages()
                                        : m.getLoggedSum());
                            rows.add(new DailyStatsQueryMaker.ItemLogRow(
                                    cat.getName(),
                                    sub.getNumber(),
                                    itemTitle,
                                    act.getName(),
                                    m.getType().name(),
                                    val,
                                    m.getDisplayText(),
                                    sub.isChecked()
                            ));
                            addedAnyForSub = true;
                        }
                    }
                }
                if (!addedAnyForSub && sub.isChecked()) {
                    rows.add(new DailyStatsQueryMaker.ItemLogRow(
                            cat.getName(), sub.getNumber(), itemTitle, "", "COUNT", 0, "Done", true));
                }
            }
        }
        return rows;
    }

    private static void addSummaryLogIfPresent(
            List<DailyStatsQueryMaker.ItemLogRow> rows, String catName, String label, LearningMetric m) {
        if (m == null || !m.hasLoggedData()) return;
        int val = m.getType() == LearningMetric.MetricType.TIME
                ? m.getLoggedMinutes()
                : (m.getType() == LearningMetric.MetricType.PAGES ? m.getLoggedPages() : m.getLoggedSum());
        rows.add(new DailyStatsQueryMaker.ItemLogRow(
                catName, "", label, "", m.getType().name(), val, m.getDisplayText(), false));
    }

    private static boolean hasLocalSavedDay(Context ctx, String sqlDate, DailyStatSection sec) {
        switch (sec) {
            case GENERAL_STATS: return GeneralStatsStorage.hasSavedDay(ctx, sqlDate);
            case LEARNING: return LearningExcelStorage.hasSavedDay(ctx, sqlDate);
            case READING_BOOKS: return ReadingBooksStorage.hasSavedDay(ctx, sqlDate);
            case HOBBY: return HobbyStorage.hasSavedDay(ctx, sqlDate);
            case GAMING: return GamingStorage.hasSavedDay(ctx, sqlDate);
            default: return false;
        }
    }

    private static LearningExcelTable loadLocalTable(Context ctx, String sqlDate, DailyStatSection sec) {
        switch (sec) {
            case GENERAL_STATS: return GeneralStatsStorage.loadTable(ctx, sqlDate);
            case LEARNING: return LearningExcelStorage.loadTable(ctx, sqlDate);
            case READING_BOOKS: return ReadingBooksStorage.loadTable(ctx, sqlDate);
            case HOBBY: return HobbyStorage.loadTable(ctx, sqlDate);
            case GAMING: return GamingStorage.loadTable(ctx, sqlDate);
            default: return new LearningExcelTable();
        }
    }

    private static void saveLocalTable(Context ctx, String sqlDate, DailyStatSection sec, LearningExcelTable table) {
        switch (sec) {
            case GENERAL_STATS: GeneralStatsStorage.saveTable(ctx, sqlDate, table); break;
            case LEARNING: LearningExcelStorage.saveTable(ctx, sqlDate, table); break;
            case READING_BOOKS: ReadingBooksStorage.saveTable(ctx, sqlDate, table); break;
            case HOBBY: HobbyStorage.saveTable(ctx, sqlDate, table); break;
            case GAMING: GamingStorage.saveTable(ctx, sqlDate, table); break;
        }
    }

    private static LearningExcelTable loadLocalTemplate(Context ctx, DailyStatSection sec) {
        switch (sec) {
            case GENERAL_STATS: return GeneralStatsStorage.loadTemplate(ctx);
            case LEARNING: return LearningExcelStorage.loadTemplate(ctx);
            case READING_BOOKS: return ReadingBooksStorage.loadTemplate(ctx);
            case HOBBY: return HobbyStorage.loadTemplate(ctx);
            case GAMING: return GamingStorage.loadTemplate(ctx);
            default: return new LearningExcelTable();
        }
    }

    private static void saveLocalTemplate(Context ctx, DailyStatSection sec, LearningExcelTable table) {
        switch (sec) {
            case GENERAL_STATS: GeneralStatsStorage.saveAsTemplate(ctx, table); break;
            case LEARNING: LearningExcelStorage.saveAsTemplate(ctx, table); break;
            case READING_BOOKS: ReadingBooksStorage.saveAsTemplate(ctx, table); break;
            case HOBBY: HobbyStorage.saveAsTemplate(ctx, table); break;
            case GAMING: GamingStorage.saveAsTemplate(ctx, table); break;
        }
    }

    private static void applyModeFlag(DailyStatSection sec, LearningExcelTable table) {
        table.setGeneralStatsMode(sec == DailyStatSection.GENERAL_STATS);
        table.setReadingMode(sec == DailyStatSection.READING_BOOKS);
        table.setHobbyMode(sec == DailyStatSection.HOBBY);
        table.setGamingMode(sec == DailyStatSection.GAMING);
    }

    private static String getLocalSubdirForSection(DailyStatSection sec) {
        switch (sec) {
            case GENERAL_STATS: return "daily_stats/general_stats_excel";
            case LEARNING: return "daily_stats/learning_excel";
            case READING_BOOKS: return "daily_stats/reading_books_excel";
            case HOBBY: return "daily_stats/hobby_excel";
            case GAMING: return "daily_stats/gaming_excel";
            default: return "daily_stats";
        }
    }

    private static File getTemplateFileForSection(Context ctx, DailyStatSection sec) {
        String name;
        switch (sec) {
            case GENERAL_STATS: name = "general_stats_excel_template.json"; break;
            case LEARNING: name = "learning_excel_template.json"; break;
            case READING_BOOKS: name = "reading_books_excel_template.json"; break;
            case HOBBY: name = "hobby_excel_template.json"; break;
            case GAMING: name = "gaming_excel_template.json"; break;
            default: name = sec.getId() + "_template.json";
        }
        return new File(new File(ctx.getFilesDir(), "daily_stats/templates"), name);
    }

    private static long parseSafeLong(String s) {
        if (s == null || s.trim().isEmpty() || "null".equalsIgnoreCase(s.trim())) return 0L;
        try {
            return Long.parseLong(s.trim());
        } catch (NumberFormatException e) {
            try {
                return (long) Double.parseDouble(s.trim());
            } catch (Exception ignored) {
                return 0L;
            }
        }
    }
}
'@

# ==============================================================================
# 4. Patch DailyStatsActivity.java (Wire live Azure sync + Pull + Bulk Upload)
# ==============================================================================
$actContent = ([System.IO.File]::ReadAllText($ActPath, $Utf8NoBom)).Replace("`r`n", "`n")

if ($actContent -notmatch 'DailyStatsAzureSync') {
    $actContent = [System.Text.RegularExpressions.Regex]::Replace(
        $actContent,
        '(import\s+com\.lukaszjag\.diet_tracker_android\.tools\.daily_stats_tools\.hobby\.HobbyStorage;)',
        { param($m) $m.Groups[1].Value + "`nimport com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.cloud.DailyStatsAzureSync;" }
    )
}

if ($actContent -notmatch 'lastAzurePulledDate') {
    $actContent = [System.Text.RegularExpressions.Regex]::Replace(
        $actContent,
        '(private\s+String\s+currentSqlDate\s*;)',
        { param($m) $m.Groups[1].Value + "`n    private String lastAzurePulledDate = `"`";" }
    )
}

$actContent = Replace-JavaMethod -SourceText $actContent -Label "Activity onCreate" `
    -SignaturePattern '(?m)^[ \t]*@Override\s*\n[ \t]*protected\s+void\s+onCreate\s*\([^)]*\)\s*\{' -NewMethodCode @'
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

        DailyStatsAzureSync.pullTemplatesFromAzure(this, (anyUpdated, err) -> runOnUiThread(() -> {
            if (anyUpdated) {
                loadActiveSection();
            }
        }));
    }
'@

if ($actContent -notmatch 'protected void onPause') {
    $actContent = Replace-JavaMethod -SourceText $actContent -Label "Activity onResume" `
        -SignaturePattern '(?m)^[ \t]*@Override\s*\n[ \t]*protected\s+void\s+onResume\s*\(\s*\)\s*\{' -NewMethodCode @'
    @Override
    protected void onResume() {
        super.onResume();
        applyStyle();
    }

    @Override
    protected void onPause() {
        super.onPause();
        DailyStatsAzureSync.flushPending(this);
    }
'@
}

# Trigger Azure pull on date load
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

        if (!currentSqlDate.equals(lastAzurePulledDate)) {
            final String requestedDate = currentSqlDate;
            lastAzurePulledDate = requestedDate;
            DailyStatsAzureSync.pullDayFromAzure(this, requestedDate, (anyUpdated, err) -> runOnUiThread(() -> {
                if (anyUpdated && requestedDate.equals(currentSqlDate)) {
                    loadActiveSection();
                }
            }));
        }
    }
'@

# Push to Azure whenever structured data changes
$actContent = Replace-JavaMethod -SourceText $actContent -Label "Activity onStructuredTableMutated" `
    -SignaturePattern '(?m)^[ \t]*private\s+void\s+onStructuredTableMutated\s*\(\s*\)\s*\{' -NewMethodCode @'
    private void onStructuredTableMutated() {
        if (activeSection == DailyStatSection.GENERAL_STATS) {
            GeneralStatsStorage.saveTable(this, currentSqlDate, currentGeneralTable);
            generalAdapter.rebuildDisplayRows();
            DailyStatsAzureSync.pushSectionDebounced(this, currentSqlDate, DailyStatSection.GENERAL_STATS, currentGeneralTable);
        } else if (activeSection == DailyStatSection.READING_BOOKS) {
            ReadingBooksStorage.saveTable(this, currentSqlDate, currentReadingTable);
            readingAdapter.rebuildDisplayRows();
            syncReadingIntoGeneralStatsForCurrentDate();
            DailyStatsAzureSync.pushSectionDebounced(this, currentSqlDate, DailyStatSection.READING_BOOKS, currentReadingTable);
            DailyStatsAzureSync.pushSectionDebounced(this, currentSqlDate, DailyStatSection.GENERAL_STATS, currentGeneralTable);
        } else if (activeSection == DailyStatSection.HOBBY) {
            HobbyStorage.saveTable(this, currentSqlDate, currentHobbyTable);
            hobbyAdapter.rebuildDisplayRows();
            syncHobbyIntoGeneralStatsForCurrentDate();
            DailyStatsAzureSync.pushSectionDebounced(this, currentSqlDate, DailyStatSection.HOBBY, currentHobbyTable);
            DailyStatsAzureSync.pushSectionDebounced(this, currentSqlDate, DailyStatSection.GENERAL_STATS, currentGeneralTable);
        } else if (activeSection == DailyStatSection.GAMING) {
            GamingStorage.saveTable(this, currentSqlDate, currentGamingTable);
            gamingAdapter.rebuildDisplayRows();
            syncGamingIntoGeneralStatsForCurrentDate();
            DailyStatsAzureSync.pushSectionDebounced(this, currentSqlDate, DailyStatSection.GAMING, currentGamingTable);
            DailyStatsAzureSync.pushSectionDebounced(this, currentSqlDate, DailyStatSection.GENERAL_STATS, currentGeneralTable);
        } else {
            LearningExcelStorage.saveTable(this, currentSqlDate, currentLearningTable);
            learningAdapter.rebuildDisplayRows();
            syncLearningIntoGeneralStatsForCurrentDate();
            DailyStatsAzureSync.pushSectionDebounced(this, currentSqlDate, DailyStatSection.LEARNING, currentLearningTable);
            DailyStatsAzureSync.pushSectionDebounced(this, currentSqlDate, DailyStatSection.GENERAL_STATS, currentGeneralTable);
        }
        updateHeaderAndSectionButtons();
    }
'@

# Push templates to Azure too
$actContent = Replace-JavaMethod -SourceText $actContent -Label "Activity saveCurrentAsTemplate" `
    -SignaturePattern '(?m)^[ \t]*private\s+void\s+saveCurrentAsTemplate\s*\(\s*\)\s*\{' -NewMethodCode @'
    private void saveCurrentAsTemplate() {
        if (activeSection == DailyStatSection.GENERAL_STATS) GeneralStatsStorage.saveAsTemplate(this, currentGeneralTable);
        else if (activeSection == DailyStatSection.LEARNING) LearningExcelStorage.saveAsTemplate(this, currentLearningTable);
        else if (activeSection == DailyStatSection.READING_BOOKS) ReadingBooksStorage.saveAsTemplate(this, currentReadingTable);
        else if (activeSection == DailyStatSection.HOBBY) HobbyStorage.saveAsTemplate(this, currentHobbyTable);
        else GamingStorage.saveAsTemplate(this, currentGamingTable);

        DailyStatsAzureSync.pushTemplate(this, activeSection, getActiveTable());
        Toast.makeText(this, activeSection.getDisplayName() + " saved as template & synced to Azure!", Toast.LENGTH_SHORT).show();
    }
'@

# Push reset day to Azure too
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
                        DailyStatsAzureSync.pushSectionDebounced(this, currentSqlDate, DailyStatSection.GENERAL_STATS, currentGeneralTable);
                    } else if (activeSection == DailyStatSection.LEARNING) {
                        currentLearningTable = LearningExcelStorage.resetDayToTemplate(this, currentSqlDate);
                        learningAdapter.setTable(currentLearningTable, currentSqlDate);
                        syncLearningIntoGeneralStatsForCurrentDate();
                        DailyStatsAzureSync.pushSectionDebounced(this, currentSqlDate, DailyStatSection.LEARNING, currentLearningTable);
                        DailyStatsAzureSync.pushSectionDebounced(this, currentSqlDate, DailyStatSection.GENERAL_STATS, currentGeneralTable);
                    } else if (activeSection == DailyStatSection.READING_BOOKS) {
                        currentReadingTable = ReadingBooksStorage.resetDayToTemplate(this, currentSqlDate);
                        readingAdapter.setTable(currentReadingTable, currentSqlDate);
                        syncReadingIntoGeneralStatsForCurrentDate();
                        DailyStatsAzureSync.pushSectionDebounced(this, currentSqlDate, DailyStatSection.READING_BOOKS, currentReadingTable);
                        DailyStatsAzureSync.pushSectionDebounced(this, currentSqlDate, DailyStatSection.GENERAL_STATS, currentGeneralTable);
                    } else if (activeSection == DailyStatSection.HOBBY) {
                        currentHobbyTable = HobbyStorage.resetDayToTemplate(this, currentSqlDate);
                        hobbyAdapter.setTable(currentHobbyTable, currentSqlDate);
                        syncHobbyIntoGeneralStatsForCurrentDate();
                        DailyStatsAzureSync.pushSectionDebounced(this, currentSqlDate, DailyStatSection.HOBBY, currentHobbyTable);
                        DailyStatsAzureSync.pushSectionDebounced(this, currentSqlDate, DailyStatSection.GENERAL_STATS, currentGeneralTable);
                    } else {
                        currentGamingTable = GamingStorage.resetDayToTemplate(this, currentSqlDate);
                        gamingAdapter.setTable(currentGamingTable, currentSqlDate);
                        syncGamingIntoGeneralStatsForCurrentDate();
                        DailyStatsAzureSync.pushSectionDebounced(this, currentSqlDate, DailyStatSection.GAMING, currentGamingTable);
                        DailyStatsAzureSync.pushSectionDebounced(this, currentSqlDate, DailyStatSection.GENERAL_STATS, currentGeneralTable);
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

# Push General stats when Sync Totals applies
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
        DailyStatsAzureSync.pushSectionDebounced(this, currentSqlDate, DailyStatSection.GENERAL_STATS, currentGeneralTable);
    }
'@

# Add Azure Sync menu options in showToolbarPopupMenu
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
        menu.getMenu().add(0, 11, 10, "Sync with Azure Now");
        menu.getMenu().add(0, 12, 11, "Upload all local days to Azure");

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
                case 8: clearAllSectionEntries(); return true;
                case 9: showStylePickerDialog(); return true;
                case 10:
                    if (activeSection == DailyStatSection.READING_BOOKS) renumberBooks();
                    else if (activeSection == DailyStatSection.HOBBY) renumberHobbies();
                    else renumberGames();
                    return true;
                case 11:
                    syncWithAzureNow();
                    return true;
                case 12:
                    uploadAllLocalDaysToAzure();
                    return true;
                default: return false;
            }
        });
        menu.show();
    }

    private void syncWithAzureNow() {
        DailyStatsAzureSync.flushPending(this);
        Toast.makeText(this, "Syncing with Azure SQL...", Toast.LENGTH_SHORT).show();
        lastAzurePulledDate = "";
        DailyStatsAzureSync.pullTemplatesFromAzure(this, (tplUpdated, tplErr) ->
                DailyStatsAzureSync.pullDayFromAzure(this, currentSqlDate, (dayUpdated, dayErr) -> runOnUiThread(() -> {
                    String err = dayErr != null ? dayErr : tplErr;
                    if (err != null) {
                        Toast.makeText(this, "Azure sync error: " + err, Toast.LENGTH_LONG).show();
                    } else {
                        loadActiveSection();
                        Toast.makeText(this, dayUpdated || tplUpdated ? "Updated from Azure SQL!" : "Already up to date with Azure!", Toast.LENGTH_SHORT).show();
                    }
                }))
        );
    }

    private void uploadAllLocalDaysToAzure() {
        Toast.makeText(this, "Uploading all local Daily stats to Azure...", Toast.LENGTH_SHORT).show();
        DailyStatsAzureSync.uploadAllLocalDataToAzure(this, (succeeded, failed, firstError) -> runOnUiThread(() -> {
            if (failed == 0) {
                Toast.makeText(this, "Uploaded " + succeeded + " section/template record(s) to Azure!", Toast.LENGTH_LONG).show();
            } else {
                AlertDialog dlg = new AlertDialog.Builder(this)
                        .setTitle("Azure Upload Summary")
                        .setMessage("Uploaded: " + succeeded + "\nFailed: " + failed
                                + "\n\nError: " + firstError
                                + "\n\nMake sure you executed create_daily_stats_tables.sql in Azure SQL first.")
                        .setPositiveButton("OK", null)
                        .create();
                dlg.show();
                ThemeHelper.styleAlertDialog(dlg);
            }
        }));
    }
'@

[System.IO.File]::WriteAllText($ActPath, $actContent.Replace("`n", "`r`n"), $Utf8NoBom)
Write-Host "[PATCH] Updated DailyStatsActivity.java with Option 3 Azure SQL sync" -ForegroundColor Green

# ==============================================================================
# 5. Update DailyStatsToolsTest.java (Include Azure QueryMaker & ItemLog tests)
# ==============================================================================
Write-Utf8File -FilePath $TestPath -Content @'
package com.lukaszjag.diet_tracker_android;

import static org.junit.Assert.assertEquals;
import static org.junit.Assert.assertFalse;
import static org.junit.Assert.assertTrue;

import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.ColorNoteParser;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.DailyStatItem;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.DailyStatSection;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.DailyStatsStorage;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.StatsDurationParser;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.cloud.DailyStatsAzureSync;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.cloud.DailyStatsQueryMaker;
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
        three.addEntry(1); three.addEntry(2); three.addEntry(5);
        assertEquals("1 + 2 = 3 + 5 = 8", three.getDisplayText());
    }

    @Test
    public void readingHobbyGamingLearningAutoSyncToGeneralStats() {
        LearningExcelTable learning = LearningExcelTemplateProvider.buildDefaultExcelTable();
        LearningExcelTable reading = ReadingBooksTemplateProvider.buildDefaultReadingBooksTable();
        LearningExcelTable hobby = HobbyTemplateProvider.buildDefaultHobbyTable();
        LearningExcelTable gaming = GamingTemplateProvider.buildDefaultGamingTable();
        LearningExcelTable general = GeneralStatsTemplateProvider.buildDefaultGeneralStatsTable();

        learning.getCategories().get(0).getSubcategories().get(0).getActivities().get(0).getMetrics().get(1).addEntry(75);
        reading.getCategories().get(0).getSubcategories().get(0).getActivities().get(0).getMetrics().get(0).addEntry(6);
        reading.getCategories().get(0).getSubcategories().get(1).getActivities().get(0).getMetrics().get(0).addEntry(22);
        hobby.getCategories().get(3).getSubcategories().get(0).getActivities().get(1).getMetrics().get(0).addEntry(29);

        LearningMetric g1 = new LearningMetric(LearningMetric.MetricType.TIME, "x'"); g1.addEntry(80);
        gaming.getCategories().get(0).getSubcategories().add(new LearningSubcategory("1", "S2",
                Collections.singletonList(new LearningActivityRow("", null, Collections.singletonList(g1)))));

        GeneralStatsSyncHelper.syncLearningIntoGeneralStats(learning, general);
        GeneralStatsSyncHelper.syncReadingIntoGeneralStats(reading, general);
        GeneralStatsSyncHelper.syncHobbyIntoGeneralStats(hobby, general);
        GeneralStatsSyncHelper.syncGamingIntoGeneralStats(gaming, general);

        assertEquals("28/20str", general.getCategories().get(0).getSubcategories().get(0).getActivities().get(0).getMetrics().get(0).getDisplayText());
        assertEquals("29'/20'", general.getCategories().get(0).getSubcategories().get(1).getActivities().get(0).getMetrics().get(0).getDisplayText());
        assertEquals(2, general.getOgolneCheckedCount());
        assertEquals(-5, general.getNaukaMinusGranieMinutes());
    }

    @Test
    public void azureOption3QueryMakerBuildsValidMergeAndItemLogs() {
        LearningExcelTable hobby = HobbyTemplateProvider.buildDefaultHobbyTable();
        hobby.getCategories().get(3).getSubcategories().get(0).getActivities().get(1).getMetrics().get(0).addEntry(29);
        hobby.getCategories().get(3).getSubcategories().get(0).setChecked(true);
        hobby.setComment("Szachy z O'Connor");

        List<DailyStatsQueryMaker.ItemLogRow> logs = DailyStatsAzureSync.extractItemLogRows(DailyStatSection.HOBBY, hobby);
        assertEquals(1, logs.size());
        assertEquals("Szachy", logs.get(0).itemName);
        assertEquals(29, logs.get(0).loggedValue);
        assertEquals("29'/20'", logs.get(0).loggedExpression);
        assertTrue(logs.get(0).checked);

        String sql = DailyStatsQueryMaker.upsertDayAndLogsQuery("2026-12-23", DailyStatSection.HOBBY, hobby, logs, 1766510000123L);
        assertTrue(sql.contains("MERGE [diet_tracker_schema].[daily_stats_days]"));
        assertTrue(sql.contains("DELETE FROM [diet_tracker_schema].[daily_stats_item_logs]"));
        assertTrue(sql.contains("INSERT INTO [diet_tracker_schema].[daily_stats_item_logs]"));
        assertTrue(sql.contains("N'Szachy z O''Connor'"));
        assertTrue(sql.contains("N'29''/20'''"));
    }

    @Test
    public void legacyDashStrippingPreservesContent() {
        assertEquals("1 - Java ecosystem", DailyStatsStorage.stripLongDashes("1 -------------------------------------------------------------------- Java ecosystem"));
    }
}
'@

Write-Host ""
Write-Host "=================================================================" -ForegroundColor Cyan
Write-Host " Option 3 Azure SQL sync applied cleanly!                        " -ForegroundColor Cyan
Write-Host "=================================================================" -ForegroundColor Cyan
Write-Host "IMPORTANT - Step 1: Run this SQL script once in SSMS / Azure Data Studio:" -ForegroundColor Yellow
Write-Host "  $SqlScriptPath" -ForegroundColor White
Write-Host "Step 2: Verify unit tests & build:" -ForegroundColor Yellow
Write-Host "  cd ..\.." -ForegroundColor White
Write-Host "  .\gradlew.bat testDebugUnitTest assembleDebug" -ForegroundColor White