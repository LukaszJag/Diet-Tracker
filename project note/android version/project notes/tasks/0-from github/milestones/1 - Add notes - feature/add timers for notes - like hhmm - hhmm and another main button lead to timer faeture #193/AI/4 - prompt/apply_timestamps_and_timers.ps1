$ErrorActionPreference = "Stop"

$SrcRoot = "F:\Linux-Windows-Files\1-learning\1-Java-Ecosystem\1-Projects\Diet_Tracker\Diet-Tracker\projects\Android-version\app\src"
$ScriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
if (-not $ScriptDir) {
    $ScriptDir = "F:\Linux-Windows-Files\1-learning\1-Java-Ecosystem\1-Projects\Diet_Tracker\Diet-Tracker\projects\Android-version\powershell-scripts\current"
}

if (-not (Test-Path $SrcRoot)) {
    throw "Project src root not found: $SrcRoot"
}

$Timestamp = Get-Date -Format "yyyyMMdd_HHmmss"
$BackupDir = Join-Path $ScriptDir ("backup_" + $Timestamp)
$Utf8NoBom = New-Object System.Text.UTF8Encoding($false)

function Write-ProjectFile {
 function Backup-ProjectFile {
    param([Parameter(Mandatory = $true)][string]$RelativePath)
    $fullPath = Join-Path $SrcRoot $RelativePath
    if (Test-Path $fullPath) {
        $backupTarget = Join-Path $BackupDir $RelativePath
        $backupParent = Split-Path -Parent $backupTarget
        if (-not (Test-Path $backupParent)) {
            New-Item -ItemType Directory -Path $backupParent -Force | Out-Null
        }
        Copy-Item -Path $fullPath -Destination $backupTarget -Force
    }
}

function Write-ProjectFile {
    param(
        [Parameter(Mandatory = $true)][string]$RelativePath,
        [Parameter(Mandatory = $true)][string]$Content,
        [string]$BaseRoot = $SrcRoot
    )
    $fullPath = Join-Path $BaseRoot $RelativePath
    $dir = Split-Path -Parent $fullPath
    if (-not (Test-Path $dir)) {
        New-Item -ItemType Directory -Path $dir -Force | Out-Null
    }
    if ($BaseRoot -eq $SrcRoot) {
        Backup-ProjectFile -RelativePath $RelativePath
    }
    $normalized = $Content.Replace("`r`n", "`n").Replace("`n", "`r`n")
    [System.IO.File]::WriteAllText($fullPath, $normalized, $Utf8NoBom)
    Write-Host "[OK] $RelativePath" -ForegroundColor Green
}

function Patch-ProjectFile {
    param(
        [Parameter(Mandatory = $true)][string]$RelativePath,
        [Parameter(Mandatory = $true)][array]$Replacements
    )
    $fullPath = Join-Path $SrcRoot $RelativePath
    if (-not (Test-Path $fullPath)) {
        throw "File to patch not found: $fullPath"
    }
    Backup-ProjectFile -RelativePath $RelativePath
    $text = [System.IO.File]::ReadAllText($fullPath, $Utf8NoBom)
    $usesCrlf = $text.Contains("`r`n")
    $work = $text.Replace("`r`n", "`n")

    for ($i = 0; $i -lt $Replacements.Count; $i++) {
        $find = $Replacements[$i].Find.Replace("`r`n", "`n")
        $replace = $Replacements[$i].Replace.Replace("`r`n", "`n")
        if (-not $work.Contains($find)) {
            throw "Patch #$i failed for $RelativePath. Anchor not found:`n$find"
        }
        $work = $work.Replace($find, $replace)
    }

    if ($usesCrlf) {
        $work = $work.Replace("`n", "`r`n")
    }
    [System.IO.File]::WriteAllText($fullPath, $work, $Utf8NoBom)
    Write-Host "[PATCH] $RelativePath" -ForegroundColor Cyan
}

Write-Host "Applying Daily Stats Timestamps, Timers, Section Colors & Azure Sync..." -ForegroundColor Cyan
Write-Host "Backup directory: $BackupDir" -ForegroundColor Yellow

# ==============================================================================
# 1. SQL MIGRATION SCRIPT (written into powershell-scripts\current)
# ==============================================================================
Write-ProjectFile -BaseRoot $ScriptDir -RelativePath "create_daily_stats_timestamps_and_timers.sql" -Content @'
-- Optional manual SQL migration for Azure SQL (also auto-created at runtime if DB permissions allow)
IF NOT EXISTS (SELECT 1 FROM sys.schemas WHERE name = N'diet_tracker_schema')
BEGIN
    EXEC(N'CREATE SCHEMA [diet_tracker_schema]');
END
GO

IF OBJECT_ID(N'[diet_tracker_schema].[daily_stats_timestamps]', N'U') IS NULL
BEGIN
    CREATE TABLE [diet_tracker_schema].[daily_stats_timestamps] (
        [id] BIGINT IDENTITY(1,1) NOT NULL PRIMARY KEY,
        [interval_id] NVARCHAR(64) NOT NULL,
        [day_date] DATE NOT NULL,
        [section_id] NVARCHAR(50) NOT NULL,
        [category_name] NVARCHAR(200) NULL,
        [item_number] NVARCHAR(20) NULL,
        [item_name] NVARCHAR(300) NOT NULL,
        [activity_name] NVARCHAR(300) NULL,
        [metric_id] NVARCHAR(64) NULL,
        [start_time] CHAR(5) NOT NULL,
        [end_time] CHAR(5) NOT NULL,
        [duration_minutes] INT NOT NULL,
        [created_at] DATETIME2 NOT NULL DEFAULT SYSUTCDATETIME()
    );

    CREATE INDEX [IX_daily_stats_timestamps_day_section]
        ON [diet_tracker_schema].[daily_stats_timestamps] ([day_date], [section_id]);
END
GO

IF OBJECT_ID(N'[diet_tracker_schema].[daily_stats_timers]', N'U') IS NULL
BEGIN
    CREATE TABLE [diet_tracker_schema].[daily_stats_timers] (
        [timer_id] NVARCHAR(64) NOT NULL PRIMARY KEY,
        [section_id] NVARCHAR(50) NOT NULL,
        [day_date] DATE NOT NULL,
        [title] NVARCHAR(300) NOT NULL,
        [category_name] NVARCHAR(200) NULL,
        [item_number] NVARCHAR(20) NULL,
        [item_name] NVARCHAR(300) NULL,
        [activity_name] NVARCHAR(300) NULL,
        [metric_id] NVARCHAR(64) NULL,
        [is_countdown] BIT NOT NULL DEFAULT 0,
        [target_seconds] INT NOT NULL DEFAULT 0,
        [initial_start_ms] BIGINT NOT NULL DEFAULT 0,
        [current_segment_start_ms] BIGINT NOT NULL DEFAULT 0,
        [is_running] BIT NOT NULL DEFAULT 0,
        [segments_json] NVARCHAR(MAX) NULL,
        [client_updated_ms] BIGINT NOT NULL DEFAULT 0,
        [updated_at] DATETIME2 NOT NULL DEFAULT SYSUTCDATETIME()
    );
END
GO
'@

# ==============================================================================
# 2. AndroidManifest.xml
# ==============================================================================
Write-ProjectFile -RelativePath "main\AndroidManifest.xml" -Content @'
<?xml version="1.0" encoding="utf-8"?>
<manifest xmlns:android="http://schemas.android.com/apk/res/android"
    xmlns:tools="http://schemas.android.com/tools">

    <uses-permission android:name="android.permission.INTERNET" />
    <uses-permission android:name="android.permission.READ_EXTERNAL_STORAGE" />
    <uses-permission android:name="android.permission.WRITE_EXTERNAL_STORAGE" />
    <uses-permission android:name="android.permission.MANAGE_EXTERNAL_STORAGE" />

    <application
        android:allowBackup="true"
        android:icon="@mipmap/ic_launcher"
        android:label="@string/app_name"
        android:roundIcon="@mipmap/ic_launcher_round"
        android:supportsRtl="true"
        android:theme="@style/Theme.Diettrackerandroid">

        <activity
            android:name=".gui.diet.day_data_view.DayData"
            android:exported="false" />

        <activity
            android:name=".gui.main.MainActivity"
            android:exported="true">
            <intent-filter>
                <action android:name="android.intent.action.MAIN" />
                <category android:name="android.intent.category.LAUNCHER" />
            </intent-filter>
        </activity>

        <activity
            android:name=".gui.diet.AddProductActivity"
            android:exported="false"
            android:label="Add New Product" />

        <activity
            android:name=".gui.settings.SettingsActivity"
            android:exported="false"
            android:label="Settings" />

        <activity
            android:name=".gui.settings.AllColorsSettingsActivity"
            android:exported="false"
            android:label="All App Colors" />

        <activity
            android:name=".gui.settings.TimerSettingsActivity"
            android:exported="false"
            android:label="Timer Section Colors" />

        <activity
            android:name=".gui.settings.NotesSettingsActivity"
            android:exported="false"
            android:label="Notes Settings" />

        <activity
            android:name=".gui.settings.NotesUrgencySettingsActivity"
            android:exported="false"
            android:label="Notes Urgency Values" />

        <activity
            android:name=".gui.settings.NotesUiSettingsActivity"
            android:exported="false"
            android:label="Notes UI &amp; CheckBox Sizes" />

        <activity
            android:name=".gui.diet.GetProductData"
            android:exported="true" />

        <activity
            android:name=".gui.notes.Notes"
            android:exported="true" />

        <activity
            android:name=".gui.notes.NotesHistory"
            android:exported="false"
            android:label="Notes History" />

        <!-- App Settings Activity -->
        <activity
            android:name=".gui.settings.AppSettingsActivity"
            android:exported="false"
            android:label="Settings" />

        <activity
            android:name=".tools.widget.WidgetColorSettingsActivity"
            android:exported="false"
            android:label="Widget Color Settings" />

        <receiver
            android:name="com.lukaszjag.diet_tracker_android.tools.widget.DietWidgetProvider"
            android:exported="true">
            <intent-filter>
                <action android:name="android.appwidget.action.APPWIDGET_UPDATE" />
                <action android:name="com.lukaszjag.diet_tracker_android.ACTION_WIDGET_REFRESH" />
                <action android:name="com.lukaszjag.diet_tracker_android.ACTION_WIDGET_PREV_DAY" />
                <action android:name="com.lukaszjag.diet_tracker_android.ACTION_WIDGET_NEXT_DAY" />
            </intent-filter>

            <meta-data
                android:name="android.appwidget.provider"
                android:resource="@xml/diet_widget_info" />
        </receiver>

        <service
            android:name="com.lukaszjag.diet_tracker_android.tools.widget.DietWidgetService"
            android:exported="false"
            android:permission="android.permission.BIND_REMOTEVIEWS" />

        <activity
            android:name=".gui.daily_stats.DailyStatsActivity"
            android:exported="false"
            android:label="Daily stats" />

        <activity
            android:name=".gui.timers.TimersActivity"
            android:exported="false"
            android:label="Timers" />

    </application>

</manifest>
'@

# ==============================================================================
# 3. XML RESOURCES (colors & layouts)
# ==============================================================================
Write-ProjectFile -RelativePath "main\res\values\colors.xml" -Content @'
<?xml version="1.0" encoding="utf-8"?>
<resources>
    <color name="black">#FF000000</color>
    <color name="white">#FFFFFFFF</color>

    <color name="get_product_data_main_background">#FFFFFF</color>
    <color name="get_product_data_table_border">#3E6A7A</color>

    <color name="day_statistic_main_background">#ED931C</color>
    <color name="day_statistic_table_background">#70B893</color>

    <color name="activity_main_background">#525654</color>

    <!-- =================================================================== -->
    <!-- APP DEFAULT THEME COLORS (Adjustable in Settings -> All App Colors) -->
    <!-- =================================================================== -->

    <!-- Global Theme -->
    <color name="app_button_bg">#4253A6</color>
    <color name="app_screen_bg">#F5F5F5</color>
    <color name="app_card_bg">#FFFFFF</color>
    <color name="app_header_bg">#4253A6</color>
    <color name="app_header_text">#FFFFFF</color>
    <color name="app_primary_text">#222222</color>
    <color name="app_secondary_text">#555555</color>
    <color name="app_accent">#1565C0</color>
    <color name="app_divider">#E0E0E0</color>
    <color name="app_btn_done">#2E7D32</color>
    <color name="app_btn_delete">#C62828</color>

    <!-- Notes & Filter Bar -->
    <color name="notes_filter_bg">#F5F5F5</color>
    <color name="notes_count_text">#1565C0</color>
    <color name="notes_checkbox_tint">#4253A6</color>
    <color name="notes_default_card_bg">#EEEEEE</color>
    <color name="notes_index_text">#1565C0</color>
    <color name="notes_title_text">#000000</color>
    <color name="notes_subtitle_text">#555555</color>
    <color name="notes_desc_text">#888888</color>
    <color name="notes_category_text">#2E7D32</color>
    <color name="notes_urgency_text">#C62828</color>
    <color name="notes_dates_text">#666666</color>
    <color name="notes_days_since_text">#D32F2F</color>
    <color name="notes_done_text">#2E7D32</color>
    <color name="notes_deleted_text">#C62828</color>

    <!-- Notes Calendar -->
    <color name="calendar_heatmap">#4CAF50</color>
    <color name="calendar_bg">#FFFFFF</color>
    <color name="calendar_empty_day_bg">#FFFFFF</color>
    <color name="calendar_day_text">#222222</color>
    <color name="calendar_sunday_text">#8B0000</color>
    <color name="calendar_selected_border">#1565C0</color>
    <color name="calendar_cell_border">#E0E0E0</color>

    <!-- Diet & Macros -->
    <color name="diet_summary_bg">#EEEEEE</color>
    <color name="diet_card_bg">#EEEEEE</color>
    <color name="diet_macro_box_border">#000000</color>
    <color name="diet_macro_kcal">#266278</color>
    <color name="diet_macro_protein">#8B0000</color>
    <color name="diet_macro_fat">#FF8C00</color>
    <color name="diet_macro_carbs">#2E8B57</color>

    <!-- Home Widget -->
    <color name="widget_bg_default">#FFFFFF</color>
    <color name="widget_item_title">#222222</color>
    <color name="widget_item_details">#666666</color>

    <!-- Daily Stats & Timers -->
    <color name="timer_color_learning">#4CAF50</color>
    <color name="timer_color_reading">#2196F3</color>
    <color name="timer_color_hobby">#FF9800</color>
    <color name="timer_color_gaming">#9C27B0</color>
</resources>
'@

Write-ProjectFile -RelativePath "main\res\layouts\main\layout\main_window.xml" -Content @'
<?xml version="1.0" encoding="utf-8"?>
<androidx.constraintlayout.widget.ConstraintLayout xmlns:android="http://schemas.android.com/apk/res/android"
    xmlns:app="http://schemas.android.com/apk/res-auto"
    android:layout_width="match_parent"
    android:layout_height="match_parent"
    android:background="#F5F5F5">

    <TextView
        android:id="@+id/headerTitle"
        android:layout_width="match_parent"
        android:layout_height="56dp"
        android:background="#4253a6"
        android:gravity="center_vertical"
        android:paddingStart="16dp"
        android:paddingEnd="16dp"
        android:text="Welcome to Diet tracker"
        android:textColor="#FFFFFF"
        android:textSize="20sp"
        android:textStyle="bold"
        app:layout_constraintTop_toTopOf="parent" />

    <ScrollView
        android:layout_width="0dp"
        android:layout_height="0dp"
        app:layout_constraintBottom_toBottomOf="parent"
        app:layout_constraintEnd_toEndOf="parent"
        app:layout_constraintStart_toStartOf="parent"
        app:layout_constraintTop_toBottomOf="@id/headerTitle">

        <LinearLayout
            android:layout_width="match_parent"
            android:layout_height="wrap_content"
            android:orientation="vertical"
            android:padding="16dp">

            <!-- SECTION 1: DIET -->
            <LinearLayout
                android:id="@+id/sectionDiet"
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
                    android:text="Diet"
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
                    android:id="@+id/addMealButton"
                    android:layout_width="match_parent"
                    android:layout_height="wrap_content"
                    android:background="@drawable/add_meal_button"
                    android:text="Add meal"
                    app:backgroundTint="@null" />

                <Button
                    android:id="@+id/addProductButton"
                    android:layout_width="match_parent"
                    android:layout_height="wrap_content"
                    android:layout_marginTop="10dp"
                    android:background="@drawable/buttons_main"
                    android:text="Add new product"
                    app:backgroundTint="@null" />

                <Button
                    android:id="@+id/getDayDataButton"
                    android:layout_width="match_parent"
                    android:layout_height="wrap_content"
                    android:layout_marginTop="10dp"
                    android:background="@drawable/get_day_data"
                    android:text="Get day data"
                    app:backgroundTint="@null" />
            </LinearLayout>

            <!-- SECTION 2: NOTES -->
            <LinearLayout
                android:id="@+id/sectionNotes"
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
                    android:text="Notes"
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
                    android:id="@+id/noteTaskButtonButton"
                    android:layout_width="match_parent"
                    android:layout_height="wrap_content"
                    android:background="@drawable/note_task_button"
                    android:text="Note - tasks"
                    app:backgroundTint="@null" />

                <Button
                    android:id="@+id/notesHistoryButton"
                    android:layout_width="match_parent"
                    android:layout_height="wrap_content"
                    android:layout_marginTop="10dp"
                    android:background="@drawable/buttons_main"
                    android:text="Notes History"
                    app:backgroundTint="@null" />
            </LinearLayout>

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

            <!-- SECTION 4: TIMERS -->
            <LinearLayout
                android:id="@+id/sectionTimers"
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
                    android:text="Timers"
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
                    android:id="@+id/timersButton"
                    android:layout_width="match_parent"
                    android:layout_height="wrap_content"
                    android:background="@drawable/buttons_main"
                    android:text="Timers"
                    app:backgroundTint="@null" />

                <LinearLayout
                    android:id="@+id/llMainTimersContainer"
                    android:layout_width="match_parent"
                    android:layout_height="wrap_content"
                    android:layout_marginTop="10dp"
                    android:orientation="vertical" />
            </LinearLayout>

            <!-- SECTION 5: SETTINGS -->
            <LinearLayout
                android:id="@+id/sectionSettings"
                android:layout_width="match_parent"
                android:layout_height="wrap_content"
                android:background="#FFFFFF"
                android:elevation="2dp"
                android:orientation="vertical"
                android:padding="16dp">

                <TextView
                    android:layout_width="match_parent"
                    android:layout_height="wrap_content"
                    android:text="Settings"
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
                    android:id="@+id/settingsButton"
                    android:layout_width="match_parent"
                    android:layout_height="wrap_content"
                    android:background="@drawable/buttons_main"
                    android:text="Settings"
                    app:backgroundTint="@null" />
            </LinearLayout>

        </LinearLayout>
    </ScrollView>

</androidx.constraintlayout.widget.ConstraintLayout>
'@

Write-ProjectFile -RelativePath "main\res\layout\activity_settings.xml" -Content @'
<?xml version="1.0" encoding="utf-8"?>
<LinearLayout xmlns:android="http://schemas.android.com/apk/res/android"
    android:layout_width="match_parent"
    android:layout_height="match_parent"
    android:orientation="vertical"
    android:padding="20dp"
    android:background="#F5F5F5">

    <TextView
        android:layout_width="match_parent"
        android:layout_height="wrap_content"
        android:text="Settings"
        android:textSize="22sp"
        android:textStyle="bold"
        android:textColor="#222222"
        android:layout_marginBottom="20dp" />

    <Button
        android:id="@+id/btnAllColorsSettings"
        android:layout_width="match_parent"
        android:layout_height="wrap_content"
        android:text="All App Colors"
        android:textSize="15sp"
        android:layout_marginBottom="12dp" />

    <Button
        android:id="@+id/btnTimerColorsSettings"
        android:layout_width="match_parent"
        android:layout_height="wrap_content"
        android:text="Timer Section Colors"
        android:textSize="15sp"
        android:layout_marginBottom="12dp" />

    <Button
        android:id="@+id/btnNotesSettings"
        android:layout_width="match_parent"
        android:layout_height="wrap_content"
        android:text="Notes settings"
        android:textSize="15sp"
        android:layout_marginBottom="12dp" />

    <Button
        android:id="@+id/btnNotesUrgencySettings"
        android:layout_width="match_parent"
        android:layout_height="wrap_content"
        android:text="Notes Urgency Values"
        android:textSize="15sp"
        android:layout_marginBottom="12dp" />

    <Button
        android:id="@+id/btnNotesUiSettings"
        android:layout_width="match_parent"
        android:layout_height="wrap_content"
        android:text="Notes UI &amp; CheckBox Sizes"
        android:textSize="15sp"
        android:layout_marginBottom="12dp" />

    <Button
        android:id="@+id/btnOpenAppSettings"
        android:layout_width="match_parent"
        android:layout_height="wrap_content"
        android:text="App &amp; Calendar Settings"
        android:textSize="15sp"
        android:layout_marginBottom="12dp" />

    <Button
        android:id="@+id/btnOpenWidgetSettings"
        android:layout_width="match_parent"
        android:layout_height="wrap_content"
        android:text="Widget Color Settings"
        android:textSize="15sp" />

</LinearLayout>
'@

Write-ProjectFile -RelativePath "main\res\layout\activity_timer_settings.xml" -Content @'
<?xml version="1.0" encoding="utf-8"?>
<LinearLayout xmlns:android="http://schemas.android.com/apk/res/android"
    android:layout_width="match_parent"
    android:layout_height="match_parent"
    android:background="#F5F5F5"
    android:orientation="vertical"
    android:padding="14dp">

    <TextView
        android:layout_width="match_parent"
        android:layout_height="wrap_content"
        android:text="Timer Section Colors"
        android:textColor="#222222"
        android:textSize="20sp"
        android:textStyle="bold" />

    <TextView
        android:layout_width="match_parent"
        android:layout_height="wrap_content"
        android:layout_marginTop="2dp"
        android:layout_marginBottom="12dp"
        android:text="Set ring, accent, and badge colors for each timer section. Syncs with Azure SQL."
        android:textColor="#666666"
        android:textSize="12sp" />

    <ScrollView
        android:layout_width="match_parent"
        android:layout_height="0dp"
        android:layout_weight="1">

        <LinearLayout
            android:id="@+id/llTimerColorsContainer"
            android:layout_width="match_parent"
            android:layout_height="wrap_content"
            android:orientation="vertical" />
    </ScrollView>

    <LinearLayout
        android:layout_width="match_parent"
        android:layout_height="wrap_content"
        android:layout_marginTop="10dp"
        android:orientation="horizontal">

        <Button
            android:id="@+id/btnResetAllTimerColors"
            android:layout_width="0dp"
            android:layout_height="wrap_content"
            android:layout_marginEnd="6dp"
            android:layout_weight="1"
            android:text="Reset All"
            android:textSize="13sp" />

        <Button
            android:id="@+id/btnSaveTimerColors"
            android:layout_width="0dp"
            android:layout_height="wrap_content"
            android:layout_weight="2"
            android:text="Save &amp; Sync to Azure"
            android:textSize="13sp" />
    </LinearLayout>

</LinearLayout>
'@

Write-ProjectFile -RelativePath "main\res\layout\activity_timers.xml" -Content @'
<?xml version="1.0" encoding="utf-8"?>
<LinearLayout xmlns:android="http://schemas.android.com/apk/res/android"
    xmlns:app="http://schemas.android.com/apk/res-auto"
    android:id="@+id/timersRoot"
    android:layout_width="match_parent"
    android:layout_height="match_parent"
    android:background="#12161B"
    android:orientation="vertical">

    <!-- Top Toolbar -->
    <LinearLayout
        android:id="@+id/timersToolbar"
        android:layout_width="match_parent"
        android:layout_height="48dp"
        android:background="#1C2229"
        android:gravity="center_vertical"
        android:orientation="horizontal"
        android:paddingStart="6dp"
        android:paddingEnd="6dp">

        <Button
            android:id="@+id/btnTimersBack"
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
            android:id="@+id/tvTimersTitle"
            android:layout_width="0dp"
            android:layout_height="wrap_content"
            android:layout_marginStart="8dp"
            android:layout_weight="1"
            android:ellipsize="end"
            android:maxLines="1"
            android:text="Timers"
            android:textColor="#FFFFFF"
            android:textSize="16sp"
            android:textStyle="bold" />

        <Button
            android:id="@+id/btnToggleTimerView"
            style="?android:attr/buttonStyleSmall"
            android:layout_width="wrap_content"
            android:layout_height="32dp"
            android:layout_marginEnd="6dp"
            android:insetTop="0dp"
            android:insetBottom="0dp"
            android:minWidth="0dp"
            android:minHeight="0dp"
            android:paddingStart="10dp"
            android:paddingTop="0dp"
            android:paddingEnd="10dp"
            android:paddingBottom="0dp"
            android:text="Tabs View"
            android:textAllCaps="false"
            android:textColor="#FFFFFF"
            android:textSize="11sp"
            app:backgroundTint="@null" />

        <Button
            android:id="@+id/btnTimersAdd"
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
            android:text="+ New"
            android:textAllCaps="false"
            android:textColor="#FFFFFF"
            android:textSize="11sp"
            app:backgroundTint="@null" />

        <Button
            android:id="@+id/btnTimersMenu"
            style="?android:attr/buttonStyleSmall"
            android:layout_width="34dp"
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

    <!-- Empty State -->
    <LinearLayout
        android:id="@+id/llTimersEmptyState"
        android:layout_width="match_parent"
        android:layout_height="0dp"
        android:layout_weight="1"
        android:gravity="center"
        android:orientation="vertical"
        android:padding="24dp"
        android:visibility="gone">

        <TextView
            android:id="@+id/tvTimersEmptyTitle"
            android:layout_width="wrap_content"
            android:layout_height="wrap_content"
            android:text="No active timers"
            android:textColor="#E8E8E8"
            android:textSize="18sp"
            android:textStyle="bold" />

        <TextView
            android:id="@+id/tvTimersEmptySub"
            android:layout_width="wrap_content"
            android:layout_height="wrap_content"
            android:layout_marginTop="6dp"
            android:layout_marginBottom="18dp"
            android:gravity="center"
            android:text="Start a timer for any Daily Stats section. Pausing splits timestamps into separate groups, and stopping logs them automatically."
            android:textColor="#9AA4AE"
            android:textSize="12sp" />

        <Button
            android:id="@+id/btnEmptyQuickLearning"
            android:layout_width="match_parent"
            android:layout_height="44dp"
            android:layout_marginBottom="8dp"
            android:text="+ Start Learning Timer"
            android:textAllCaps="false"
            app:backgroundTint="@null" />

        <Button
            android:id="@+id/btnEmptyQuickReading"
            android:layout_width="match_parent"
            android:layout_height="44dp"
            android:layout_marginBottom="8dp"
            android:text="+ Start Reading books Timer"
            android:textAllCaps="false"
            app:backgroundTint="@null" />

        <Button
            android:id="@+id/btnEmptyQuickHobby"
            android:layout_width="match_parent"
            android:layout_height="44dp"
            android:layout_marginBottom="8dp"
            android:text="+ Start Hobby Timer"
            android:textAllCaps="false"
            app:backgroundTint="@null" />

        <Button
            android:id="@+id/btnEmptyQuickGaming"
            android:layout_width="match_parent"
            android:layout_height="44dp"
            android:text="+ Start Gaming Timer"
            android:textAllCaps="false"
            app:backgroundTint="@null" />
    </LinearLayout>

    <!-- SPLIT VIEW (Fits all timers simultaneously) -->
    <FrameLayout
        android:id="@+id/flTimersSplitWrapper"
        android:layout_width="match_parent"
        android:layout_height="0dp"
        android:layout_weight="1"
        android:visibility="gone">

        <LinearLayout
            android:id="@+id/llTimersSplitFixed"
            android:layout_width="match_parent"
            android:layout_height="match_parent"
            android:orientation="vertical"
            android:padding="4dp" />

        <ScrollView
            android:id="@+id/svTimersSplitScroll"
            android:layout_width="match_parent"
            android:layout_height="match_parent"
            android:visibility="gone">

            <LinearLayout
                android:id="@+id/llTimersSplitScrollContent"
                android:layout_width="match_parent"
                android:layout_height="wrap_content"
                android:orientation="vertical"
                android:padding="4dp" />
        </ScrollView>
    </FrameLayout>

    <!-- TABS FULL VIEW (Each timer on its own tab + full-screen view) -->
    <LinearLayout
        android:id="@+id/llTimersTabsContainer"
        android:layout_width="match_parent"
        android:layout_height="0dp"
        android:layout_weight="1"
        android:orientation="vertical"
        android:visibility="gone">

        <HorizontalScrollView
            android:id="@+id/hsvTimerTabs"
            android:layout_width="match_parent"
            android:layout_height="wrap_content"
            android:background="#171C22"
            android:paddingStart="6dp"
            android:paddingTop="6dp"
            android:paddingEnd="6dp"
            android:paddingBottom="6dp"
            android:scrollbars="none">

            <LinearLayout
                android:id="@+id/llTimerTabsBar"
                android:layout_width="wrap_content"
                android:layout_height="wrap_content"
                android:orientation="horizontal" />
        </HorizontalScrollView>

        <ScrollView
            android:id="@+id/svTimerFullView"
            android:layout_width="match_parent"
            android:layout_height="0dp"
            android:layout_weight="1"
            android:fillViewport="true">

            <LinearLayout
                android:id="@+id/llFullTimerCard"
                android:layout_width="match_parent"
                android:layout_height="wrap_content"
                android:layout_margin="10dp"
                android:gravity="center_horizontal"
                android:orientation="vertical"
                android:padding="14dp">

                <LinearLayout
                    android:layout_width="match_parent"
                    android:layout_height="wrap_content"
                    android:gravity="center_vertical"
                    android:orientation="horizontal">

                    <TextView
                        android:id="@+id/tvFullTimerSectionBadge"
                        android:layout_width="wrap_content"
                        android:layout_height="wrap_content"
                        android:paddingStart="10dp"
                        android:paddingTop="3dp"
                        android:paddingEnd="10dp"
                        android:paddingBottom="3dp"
                        android:text="Learning"
                        android:textColor="#FFFFFF"
                        android:textSize="11sp"
                        android:textStyle="bold" />

                    <View
                        android:layout_width="0dp"
                        android:layout_height="1dp"
                        android:layout_weight="1" />

                    <TextView
                        android:id="@+id/tvFullTimerDate"
                        android:layout_width="wrap_content"
                        android:layout_height="wrap_content"
                        android:text="2026-12-28"
                        android:textColor="#9AA4AE"
                        android:textSize="11sp" />
                </LinearLayout>

                <TextView
                    android:id="@+id/tvFullTimerTitle"
                    android:layout_width="match_parent"
                    android:layout_height="wrap_content"
                    android:layout_marginTop="8dp"
                    android:gravity="center"
                    android:text="1. Java &gt; P+R"
                    android:textColor="#FFFFFF"
                    android:textSize="17sp"
                    android:textStyle="bold" />

                <TextView
                    android:id="@+id/tvFullTimerStartStamp"
                    android:layout_width="match_parent"
                    android:layout_height="wrap_content"
                    android:layout_marginTop="4dp"
                    android:gravity="center"
                    android:text="Start: 08:10:00"
                    android:textColor="#8AB4F8"
                    android:textSize="13sp"
                    android:textStyle="bold" />

                <TextView
                    android:id="@+id/tvFullTimerMode"
                    android:layout_width="match_parent"
                    android:layout_height="wrap_content"
                    android:layout_marginTop="2dp"
                    android:gravity="center"
                    android:text="Countdown (20:00)"
                    android:textColor="#9AA4AE"
                    android:textSize="11sp" />

                <FrameLayout
                    android:layout_width="220dp"
                    android:layout_height="220dp"
                    android:layout_marginTop="12dp"
                    android:layout_marginBottom="12dp">

                    <com.lukaszjag.diet_tracker_android.gui.timers.TimerCircleView
                        android:id="@+id/fullTimerCircleView"
                        android:layout_width="match_parent"
                        android:layout_height="match_parent" />

                    <LinearLayout
                        android:layout_width="match_parent"
                        android:layout_height="match_parent"
                        android:gravity="center"
                        android:orientation="vertical"
                        android:padding="16dp">

                        <TextView
                            android:id="@+id/tvFullTimerClock"
                            android:layout_width="wrap_content"
                            android:layout_height="wrap_content"
                            android:fontFamily="monospace"
                            android:text="20:00"
                            android:textColor="#FFFFFF"
                            android:textSize="34sp"
                            android:textStyle="bold" />

                        <Button
                            android:id="@+id/btnFullTimerPausePlay"
                            style="?android:attr/buttonStyleSmall"
                            android:layout_width="56dp"
                            android:layout_height="40dp"
                            android:layout_marginTop="6dp"
                            android:insetTop="0dp"
                            android:insetBottom="0dp"
                            android:minWidth="0dp"
                            android:minHeight="0dp"
                            android:padding="0dp"
                            android:text="||"
                            android:textColor="#FFFFFF"
                            android:textSize="18sp"
                            android:textStyle="bold"
                            app:backgroundTint="@null" />
                    </LinearLayout>
                </FrameLayout>

                <LinearLayout
                    android:layout_width="match_parent"
                    android:layout_height="wrap_content"
                    android:gravity="center"
                    android:orientation="horizontal">

                    <Button
                        android:id="@+id/btnFullTimerPlusOne"
                        style="?android:attr/buttonStyleSmall"
                        android:layout_width="0dp"
                        android:layout_height="40dp"
                        android:layout_marginEnd="6dp"
                        android:layout_weight="1"
                        android:insetTop="0dp"
                        android:insetBottom="0dp"
                        android:text="+1:00"
                        android:textColor="#FFFFFF"
                        android:textSize="12sp"
                        app:backgroundTint="@null" />

                    <Button
                        android:id="@+id/btnFullTimerReset"
                        style="?android:attr/buttonStyleSmall"
                        android:layout_width="46dp"
                        android:layout_height="40dp"
                        android:layout_marginEnd="6dp"
                        android:insetTop="0dp"
                        android:insetBottom="0dp"
                        android:minWidth="0dp"
                        android:padding="0dp"
                        android:text="&#x21BA;"
                        android:textColor="#FFFFFF"
                        android:textSize="16sp"
                        app:backgroundTint="@null" />

                    <Button
                        android:id="@+id/btnFullTimerStopSave"
                        style="?android:attr/buttonStyleSmall"
                        android:layout_width="0dp"
                        android:layout_height="40dp"
                        android:layout_marginEnd="6dp"
                        android:layout_weight="1.5"
                        android:insetTop="0dp"
                        android:insetBottom="0dp"
                        android:text="&#x25A0; Stop &amp; Save"
                        android:textAllCaps="false"
                        android:textColor="#FFFFFF"
                        android:textSize="12sp"
                        android:textStyle="bold"
                        app:backgroundTint="@null" />

                    <Button
                        android:id="@+id/btnFullTimerDiscard"
                        style="?android:attr/buttonStyleSmall"
                        android:layout_width="42dp"
                        android:layout_height="40dp"
                        android:insetTop="0dp"
                        android:insetBottom="0dp"
                        android:minWidth="0dp"
                        android:padding="0dp"
                        android:text="&#x2715;"
                        android:textColor="#FFFFFF"
                        android:textSize="14sp"
                        app:backgroundTint="@null" />
                </LinearLayout>

                <!-- Split Time Stamps Card -->
                <LinearLayout
                    android:layout_width="match_parent"
                    android:layout_height="wrap_content"
                    android:layout_marginTop="14dp"
                    android:background="#161B21"
                    android:orientation="vertical"
                    android:padding="10dp">

                    <LinearLayout
                        android:layout_width="match_parent"
                        android:layout_height="wrap_content"
                        android:gravity="center_vertical"
                        android:orientation="horizontal">

                        <TextView
                            android:layout_width="0dp"
                            android:layout_height="wrap_content"
                            android:layout_weight="1"
                            android:text="Time Stamp Groups (Pause splits groups):"
                            android:textColor="#D0D7DE"
                            android:textSize="12sp"
                            android:textStyle="bold" />

                        <TextView
                            android:id="@+id/tvFullTimerTotalSum"
                            android:layout_width="wrap_content"
                            android:layout_height="wrap_content"
                            android:text="Total: 0'"
                            android:textColor="#4DB6AC"
                            android:textSize="12sp"
                            android:textStyle="bold" />
                    </LinearLayout>

                    <LinearLayout
                        android:id="@+id/llFullTimerSegmentsList"
                        android:layout_width="match_parent"
                        android:layout_height="wrap_content"
                        android:layout_marginTop="6dp"
                        android:orientation="vertical" />
                </LinearLayout>

            </LinearLayout>
        </ScrollView>
    </LinearLayout>

</LinearLayout>
'@

Write-ProjectFile -RelativePath "main\res\layout\item_timer_card.xml" -Content @'
<?xml version="1.0" encoding="utf-8"?>
<LinearLayout xmlns:android="http://schemas.android.com/apk/res/android"
    xmlns:app="http://schemas.android.com/apk/res-auto"
    android:id="@+id/timerCardRoot"
    android:layout_width="match_parent"
    android:layout_height="match_parent"
    android:layout_margin="3dp"
    android:background="#1C2229"
    android:orientation="vertical"
    android:padding="8dp">

    <!-- Header: Section badge, Title, Discard X -->
    <LinearLayout
        android:layout_width="match_parent"
        android:layout_height="wrap_content"
        android:gravity="center_vertical"
        android:orientation="horizontal">

        <TextView
            android:id="@+id/tvCardSectionBadge"
            android:layout_width="wrap_content"
            android:layout_height="wrap_content"
            android:paddingStart="6dp"
            android:paddingTop="1dp"
            android:paddingEnd="6dp"
            android:paddingBottom="1dp"
            android:text="Learning"
            android:textColor="#FFFFFF"
            android:textSize="9sp"
            android:textStyle="bold" />

        <TextView
            android:id="@+id/tvCardTitle"
            android:layout_width="0dp"
            android:layout_height="wrap_content"
            android:layout_marginStart="6dp"
            android:layout_weight="1"
            android:ellipsize="end"
            android:maxLines="1"
            android:text="Java &gt; P+R"
            android:textColor="#E6EDF3"
            android:textSize="11sp"
            android:textStyle="bold" />

        <Button
            android:id="@+id/btnCardDiscard"
            style="?android:attr/buttonStyleSmall"
            android:layout_width="24dp"
            android:layout_height="24dp"
            android:insetTop="0dp"
            android:insetBottom="0dp"
            android:minWidth="0dp"
            android:minHeight="0dp"
            android:padding="0dp"
            android:text="&#x2715;"
            android:textColor="#9AA4AE"
            android:textSize="12sp"
            app:backgroundTint="@null" />
    </LinearLayout>

    <!-- Start Timestamp & Split Segments Summary -->
    <TextView
        android:id="@+id/tvCardStartStamp"
        android:layout_width="match_parent"
        android:layout_height="wrap_content"
        android:layout_marginTop="2dp"
        android:ellipsize="end"
        android:maxLines="1"
        android:text="Start: 08:10:15"
        android:textColor="#8AB4F8"
        android:textSize="10sp"
        android:textStyle="bold" />

    <TextView
        android:id="@+id/tvCardSegmentsMini"
        android:layout_width="match_parent"
        android:layout_height="wrap_content"
        android:ellipsize="end"
        android:maxLines="1"
        android:text=""
        android:textColor="#9AA4AE"
        android:textSize="9sp" />

    <!-- Center Circular Ring + Clock + Pause/Play -->
    <FrameLayout
        android:layout_width="match_parent"
        android:layout_height="0dp"
        android:layout_marginTop="2dp"
        android:layout_marginBottom="4dp"
        android:layout_weight="1"
        android:minHeight="86dp">

        <com.lukaszjag.diet_tracker_android.gui.timers.TimerCircleView
            android:id="@+id/cardCircleView"
            android:layout_width="match_parent"
            android:layout_height="match_parent" />

        <LinearLayout
            android:layout_width="match_parent"
            android:layout_height="match_parent"
            android:gravity="center"
            android:orientation="vertical"
            android:padding="8dp">

            <TextView
                android:id="@+id/tvCardClock"
                android:layout_width="wrap_content"
                android:layout_height="wrap_content"
                android:fontFamily="monospace"
                android:text="04:52"
                android:textColor="#FFFFFF"
                android:textSize="20sp"
                android:textStyle="bold" />

            <Button
                android:id="@+id/btnCardPausePlay"
                style="?android:attr/buttonStyleSmall"
                android:layout_width="40dp"
                android:layout_height="26dp"
                android:layout_marginTop="2dp"
                android:insetTop="0dp"
                android:insetBottom="0dp"
                android:minWidth="0dp"
                android:minHeight="0dp"
                android:padding="0dp"
                android:text="||"
                android:textColor="#FFFFFF"
                android:textSize="13sp"
                android:textStyle="bold"
                app:backgroundTint="@null" />
        </LinearLayout>
    </FrameLayout>

    <!-- Bottom Controls (+1:00, Reset, Stop & Save) -->
    <LinearLayout
        android:layout_width="match_parent"
        android:layout_height="wrap_content"
        android:gravity="center"
        android:orientation="horizontal">

        <Button
            android:id="@+id/btnCardPlusOne"
            style="?android:attr/buttonStyleSmall"
            android:layout_width="0dp"
            android:layout_height="28dp"
            android:layout_marginEnd="3dp"
            android:layout_weight="1"
            android:insetTop="0dp"
            android:insetBottom="0dp"
            android:minWidth="0dp"
            android:minHeight="0dp"
            android:padding="0dp"
            android:text="+1:00"
            android:textColor="#FFFFFF"
            android:textSize="10sp"
            app:backgroundTint="@null" />

        <Button
            android:id="@+id/btnCardReset"
            style="?android:attr/buttonStyleSmall"
            android:layout_width="30dp"
            android:layout_height="28dp"
            android:layout_marginEnd="3dp"
            android:insetTop="0dp"
            android:insetBottom="0dp"
            android:minWidth="0dp"
            android:minHeight="0dp"
            android:padding="0dp"
            android:text="&#x21BA;"
            android:textColor="#FFFFFF"
            android:textSize="13sp"
            app:backgroundTint="@null" />

        <Button
            android:id="@+id/btnCardStopSave"
            style="?android:attr/buttonStyleSmall"
            android:layout_width="0dp"
            android:layout_height="28dp"
            android:layout_weight="1.15"
            android:insetTop="0dp"
            android:insetBottom="0dp"
            android:minWidth="0dp"
            android:minHeight="0dp"
            android:padding="0dp"
            android:text="&#x25A0; Save"
            android:textAllCaps="false"
            android:textColor="#FFFFFF"
            android:textSize="10sp"
            android:textStyle="bold"
            app:backgroundTint="@null" />
    </LinearLayout>

</LinearLayout>
'@

Write-ProjectFile -RelativePath "main\res\layout\dialog_start_timer.xml" -Content @'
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
            android:id="@+id/tvStartTimerHeader"
            android:layout_width="match_parent"
            android:layout_height="wrap_content"
            android:layout_marginBottom="10dp"
            android:text="Start Timer"
            android:textSize="17sp"
            android:textStyle="bold" />

        <TextView
            android:id="@+id/tvStartTimerSectionLbl"
            android:layout_width="match_parent"
            android:layout_height="wrap_content"
            android:text="Daily Stats Section:"
            android:textSize="12sp"
            android:textStyle="bold" />

        <Spinner
            android:id="@+id/spStartTimerSection"
            android:layout_width="match_parent"
            android:layout_height="40dp"
            android:layout_marginTop="2dp"
            android:layout_marginBottom="8dp" />

        <TextView
            android:id="@+id/tvStartTimerTargetLbl"
            android:layout_width="match_parent"
            android:layout_height="wrap_content"
            android:text="Target Item:"
            android:textSize="12sp"
            android:textStyle="bold" />

        <Spinner
            android:id="@+id/spStartTimerTarget"
            android:layout_width="match_parent"
            android:layout_height="40dp"
            android:layout_marginTop="2dp"
            android:layout_marginBottom="8dp" />

        <EditText
            android:id="@+id/etStartTimerCustomName"
            android:layout_width="match_parent"
            android:layout_height="wrap_content"
            android:layout_marginBottom="10dp"
            android:hint="Custom label / new item name (optional)"
            android:inputType="textCapSentences"
            android:maxLines="1" />

        <TextView
            android:id="@+id/tvStartTimerModeLbl"
            android:layout_width="match_parent"
            android:layout_height="wrap_content"
            android:layout_marginBottom="4dp"
            android:text="Timer Mode:"
            android:textSize="12sp"
            android:textStyle="bold" />

        <LinearLayout
            android:layout_width="match_parent"
            android:layout_height="wrap_content"
            android:layout_marginBottom="10dp"
            android:orientation="horizontal">

            <Button
                android:id="@+id/btnStartModeStopwatch"
                style="?android:attr/buttonStyleSmall"
                android:layout_width="0dp"
                android:layout_height="34dp"
                android:layout_marginEnd="6dp"
                android:layout_weight="1"
                android:insetTop="0dp"
                android:insetBottom="0dp"
                android:text="Count-Up (Stopwatch)"
                android:textAllCaps="false"
                android:textSize="11sp" />

            <Button
                android:id="@+id/btnStartModeCountdown"
                style="?android:attr/buttonStyleSmall"
                android:layout_width="0dp"
                android:layout_height="34dp"
                android:layout_weight="1"
                android:insetTop="0dp"
                android:insetBottom="0dp"
                android:text="Countdown"
                android:textAllCaps="false"
                android:textSize="11sp" />
        </LinearLayout>

        <LinearLayout
            android:id="@+id/llStartTimerDurationRow"
            android:layout_width="match_parent"
            android:layout_height="wrap_content"
            android:orientation="horizontal"
            android:weightSum="3">

            <EditText
                android:id="@+id/etStartTimerHours"
                android:layout_width="0dp"
                android:layout_height="wrap_content"
                android:layout_marginEnd="4dp"
                android:layout_weight="1"
                android:hint="Hours"
                android:inputType="number"
                android:maxLines="1"
                android:text="0" />

            <EditText
                android:id="@+id/etStartTimerMinutes"
                android:layout_width="0dp"
                android:layout_height="wrap_content"
                android:layout_marginEnd="4dp"
                android:layout_weight="1"
                android:hint="Minutes"
                android:inputType="number"
                android:maxLines="1"
                android:text="20" />

            <EditText
                android:id="@+id/etStartTimerSeconds"
                android:layout_width="0dp"
                android:layout_height="wrap_content"
                android:layout_weight="1"
                android:hint="Seconds"
                android:inputType="number"
                android:maxLines="1"
                android:text="0" />
        </LinearLayout>

    </LinearLayout>
</ScrollView>
'@

Write-ProjectFile -RelativePath "main\res\layout\activity_daily_stats.xml" -Content @'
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
            android:id="@+id/btnDailyStatsTimers"
            style="?android:attr/buttonStyleSmall"
            android:layout_width="wrap_content"
            android:layout_height="32dp"
            android:layout_marginEnd="4dp"
            android:insetTop="0dp"
            android:insetBottom="0dp"
            android:minWidth="0dp"
            android:minHeight="0dp"
            android:paddingStart="8dp"
            android:paddingTop="0dp"
            android:paddingEnd="8dp"
            android:paddingBottom="0dp"
            android:text="&#x23F1; Timers"
            android:textAllCaps="false"
            android:textColor="#FFFFFF"
            android:textSize="11sp"
            app:backgroundTint="@null" />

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
            android:text="General stats | Og&#x00F3;lne: 0/2"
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

    <!-- Checklist RecyclerView (Legacy fallback) -->
    <androidx.recyclerview.widget.RecyclerView
        android:id="@+id/rvDailyStats"
        android:layout_width="match_parent"
        android:layout_height="0dp"
        android:layout_weight="1"
        android:scrollbars="vertical"
        android:visibility="gone" />

    <!-- Structured Table RecyclerView -->
    <androidx.recyclerview.widget.RecyclerView
        android:id="@+id/rvLearningExcel"
        android:layout_width="match_parent"
        android:layout_height="0dp"
        android:layout_weight="1"
        android:clipToPadding="false"
        android:scrollbars="vertical" />

</LinearLayout>
'@

Write-ProjectFile -RelativePath "main\res\layout\dialog_add_learning_time.xml" -Content @'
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
            android:id="@+id/tvAddLearningPath"
            android:layout_width="match_parent"
            android:layout_height="wrap_content"
            android:text="Category &gt; Subcategory &gt; Activity"
            android:textSize="12sp"
            android:textStyle="bold" />

        <TextView
            android:id="@+id/tvAddLearningPreview"
            android:layout_width="match_parent"
            android:layout_height="wrap_content"
            android:layout_marginTop="8dp"
            android:layout_marginBottom="8dp"
            android:background="#E8F5E9"
            android:gravity="center"
            android:padding="10dp"
            android:text="18' + 7' = 25'/20'"
            android:textColor="#1B5E20"
            android:textSize="15sp"
            android:textStyle="bold" />

        <!-- Start Timer directly for this metric -->
        <Button
            android:id="@+id/btnStartTimerForMetric"
            style="?android:attr/buttonStyleSmall"
            android:layout_width="match_parent"
            android:layout_height="36dp"
            android:layout_marginBottom="10dp"
            android:insetTop="0dp"
            android:insetBottom="0dp"
            android:text="&#x25B6; Start Timer for this item"
            android:textAllCaps="false"
            android:textColor="#FFFFFF"
            android:textSize="12sp"
            android:textStyle="bold" />

        <!-- Time Stamps Section (Learning, Reading books, Hobby, Gaming) -->
        <LinearLayout
            android:id="@+id/llTimeStampsSection"
            android:layout_width="match_parent"
            android:layout_height="wrap_content"
            android:layout_marginBottom="10dp"
            android:orientation="vertical"
            android:visibility="gone">

            <LinearLayout
                android:layout_width="match_parent"
                android:layout_height="wrap_content"
                android:gravity="center_vertical"
                android:orientation="horizontal">

                <TextView
                    android:id="@+id/tvTimeStampsSectionLabel"
                    android:layout_width="0dp"
                    android:layout_height="wrap_content"
                    android:layout_weight="1"
                    android:text="Time Stamps (hh:mm - hh:mm):"
                    android:textSize="12sp"
                    android:textStyle="bold" />

                <Button
                    android:id="@+id/btnAddTimeStampRange"
                    style="?android:attr/buttonStyleSmall"
                    android:layout_width="wrap_content"
                    android:layout_height="32dp"
                    android:insetTop="0dp"
                    android:insetBottom="0dp"
                    android:minWidth="0dp"
                    android:minHeight="0dp"
                    android:paddingStart="10dp"
                    android:paddingTop="0dp"
                    android:paddingEnd="10dp"
                    android:paddingBottom="0dp"
                    android:text="+ Pick hh:mm - hh:mm"
                    android:textAllCaps="false"
                    android:textSize="11sp" />
            </LinearLayout>

            <LinearLayout
                android:id="@+id/llTimeStampsList"
                android:layout_width="match_parent"
                android:layout_height="wrap_content"
                android:layout_marginTop="4dp"
                android:orientation="vertical" />
        </LinearLayout>

        <!-- Mode Selector -->
        <LinearLayout
            android:layout_width="match_parent"
            android:layout_height="wrap_content"
            android:layout_marginBottom="8dp"
            android:gravity="center_vertical"
            android:orientation="horizontal">

            <TextView
                android:id="@+id/tvAddLearningModeLabel"
                android:layout_width="wrap_content"
                android:layout_height="wrap_content"
                android:layout_marginEnd="6dp"
                android:text="Type:"
                android:textSize="12sp"
                android:textStyle="bold" />

            <Button
                android:id="@+id/btnModeTime"
                style="?android:attr/buttonStyleSmall"
                android:layout_width="0dp"
                android:layout_height="30dp"
                android:layout_marginEnd="4dp"
                android:layout_weight="1"
                android:insetTop="0dp"
                android:insetBottom="0dp"
                android:minHeight="0dp"
                android:text="Time ('/&quot;)"
                android:textAllCaps="false"
                android:textSize="10sp" />

            <Button
                android:id="@+id/btnModePages"
                style="?android:attr/buttonStyleSmall"
                android:layout_width="0dp"
                android:layout_height="30dp"
                android:layout_marginEnd="4dp"
                android:layout_weight="1"
                android:insetTop="0dp"
                android:insetBottom="0dp"
                android:minHeight="0dp"
                android:text="Pages (str.)"
                android:textAllCaps="false"
                android:textSize="10sp" />

            <Button
                android:id="@+id/btnModeCount"
                style="?android:attr/buttonStyleSmall"
                android:layout_width="0dp"
                android:layout_height="30dp"
                android:layout_weight="1"
                android:insetTop="0dp"
                android:insetBottom="0dp"
                android:minHeight="0dp"
                android:text="Count"
                android:textAllCaps="false"
                android:textSize="10sp" />
        </LinearLayout>

        <!-- TIME INPUT SECTION -->
        <LinearLayout
            android:id="@+id/llTimeInputContainer"
            android:layout_width="match_parent"
            android:layout_height="wrap_content"
            android:orientation="vertical">

            <TextView
                android:id="@+id/tvQuickTimeLabel"
                android:layout_width="wrap_content"
                android:layout_height="wrap_content"
                android:text="Quick add time:"
                android:textSize="11sp"
                android:textStyle="bold" />

            <LinearLayout
                android:layout_width="match_parent"
                android:layout_height="wrap_content"
                android:layout_marginTop="4dp"
                android:layout_marginBottom="8dp"
                android:orientation="horizontal"
                android:weightSum="6">

                <Button
                    android:id="@+id/btnQuickAdd5m"
                    style="?android:attr/buttonStyleSmall"
                    android:layout_width="0dp"
                    android:layout_height="32dp"
                    android:layout_marginEnd="2dp"
                    android:layout_weight="1"
                    android:insetTop="0dp"
                    android:insetBottom="0dp"
                    android:minWidth="0dp"
                    android:padding="0dp"
                    android:text="+5'"
                    android:textSize="11sp" />

                <Button
                    android:id="@+id/btnQuickAdd10m"
                    style="?android:attr/buttonStyleSmall"
                    android:layout_width="0dp"
                    android:layout_height="32dp"
                    android:layout_marginEnd="2dp"
                    android:layout_weight="1"
                    android:insetTop="0dp"
                    android:insetBottom="0dp"
                    android:minWidth="0dp"
                    android:padding="0dp"
                    android:text="+10'"
                    android:textSize="11sp" />

                <Button
                    android:id="@+id/btnQuickAdd15m"
                    style="?android:attr/buttonStyleSmall"
                    android:layout_width="0dp"
                    android:layout_height="32dp"
                    android:layout_marginEnd="2dp"
                    android:layout_weight="1"
                    android:insetTop="0dp"
                    android:insetBottom="0dp"
                    android:minWidth="0dp"
                    android:padding="0dp"
                    android:text="+15'"
                    android:textSize="11sp" />

                <Button
                    android:id="@+id/btnQuickAdd20m"
                    style="?android:attr/buttonStyleSmall"
                    android:layout_width="0dp"
                    android:layout_height="32dp"
                    android:layout_marginEnd="2dp"
                    android:layout_weight="1"
                    android:insetTop="0dp"
                    android:insetBottom="0dp"
                    android:minWidth="0dp"
                    android:padding="0dp"
                    android:text="+20'"
                    android:textSize="11sp" />

                <Button
                    android:id="@+id/btnQuickAdd30m"
                    style="?android:attr/buttonStyleSmall"
                    android:layout_width="0dp"
                    android:layout_height="32dp"
                    android:layout_marginEnd="2dp"
                    android:layout_weight="1"
                    android:insetTop="0dp"
                    android:insetBottom="0dp"
                    android:minWidth="0dp"
                    android:padding="0dp"
                    android:text="+30'"
                    android:textSize="11sp" />

                <Button
                    android:id="@+id/btnQuickAdd1h"
                    style="?android:attr/buttonStyleSmall"
                    android:layout_width="0dp"
                    android:layout_height="32dp"
                    android:layout_weight="1"
                    android:insetTop="0dp"
                    android:insetBottom="0dp"
                    android:minWidth="0dp"
                    android:padding="0dp"
                    android:text="+1&quot;"
                    android:textSize="11sp" />
            </LinearLayout>

            <LinearLayout
                android:layout_width="match_parent"
                android:layout_height="wrap_content"
                android:gravity="center_vertical"
                android:orientation="horizontal">

                <EditText
                    android:id="@+id/etAddHours"
                    android:layout_width="0dp"
                    android:layout_height="wrap_content"
                    android:layout_weight="1"
                    android:hint="Hours (&quot;)"
                    android:inputType="number"
                    android:maxLines="1" />

                <EditText
                    android:id="@+id/etAddMinutes"
                    android:layout_width="0dp"
                    android:layout_height="wrap_content"
                    android:layout_marginStart="6dp"
                    android:layout_weight="1"
                    android:hint="Minutes (')"
                    android:inputType="number"
                    android:maxLines="1" />

                <Button
                    android:id="@+id/btnAddTimeChunk"
                    style="?android:attr/buttonStyleSmall"
                    android:layout_width="wrap_content"
                    android:layout_height="38dp"
                    android:layout_marginStart="6dp"
                    android:text="+ Add"
                    android:textAllCaps="false" />
            </LinearLayout>
        </LinearLayout>

        <!-- NUMERIC (PAGES / COUNT) INPUT SECTION -->
        <LinearLayout
            android:id="@+id/llNumberInputContainer"
            android:layout_width="match_parent"
            android:layout_height="wrap_content"
            android:orientation="vertical"
            android:visibility="gone">

            <LinearLayout
                android:layout_width="match_parent"
                android:layout_height="wrap_content"
                android:layout_marginBottom="6dp"
                android:orientation="horizontal"
                android:weightSum="4">

                <Button
                    android:id="@+id/btnQuickNum1"
                    style="?android:attr/buttonStyleSmall"
                    android:layout_width="0dp"
                    android:layout_height="32dp"
                    android:layout_marginEnd="4dp"
                    android:layout_weight="1"
                    android:text="+1" />

                <Button
                    android:id="@+id/btnQuickNum2"
                    style="?android:attr/buttonStyleSmall"
                    android:layout_width="0dp"
                    android:layout_height="32dp"
                    android:layout_marginEnd="4dp"
                    android:layout_weight="1"
                    android:text="+2" />

                <Button
                    android:id="@+id/btnQuickNum4"
                    style="?android:attr/buttonStyleSmall"
                    android:layout_width="0dp"
                    android:layout_height="32dp"
                    android:layout_marginEnd="4dp"
                    android:layout_weight="1"
                    android:text="+4" />

                <Button
                    android:id="@+id/btnQuickNum10"
                    style="?android:attr/buttonStyleSmall"
                    android:layout_width="0dp"
                    android:layout_height="32dp"
                    android:layout_weight="1"
                    android:text="+10" />
            </LinearLayout>

            <LinearLayout
                android:layout_width="match_parent"
                android:layout_height="wrap_content"
                android:gravity="center_vertical"
                android:orientation="horizontal">

                <EditText
                    android:id="@+id/etAddNumericValue"
                    android:layout_width="0dp"
                    android:layout_height="wrap_content"
                    android:layout_weight="1"
                    android:hint="Amount (e.g. 4)"
                    android:inputType="number"
                    android:maxLines="1" />

                <Button
                    android:id="@+id/btnAddNumericChunk"
                    style="?android:attr/buttonStyleSmall"
                    android:layout_width="wrap_content"
                    android:layout_height="38dp"
                    android:layout_marginStart="6dp"
                    android:text="+ Add"
                    android:textAllCaps="false" />
            </LinearLayout>
        </LinearLayout>

        <!-- Editable Numeric Entries List (Modify or Remove after adding) -->
        <LinearLayout
            android:id="@+id/llEntriesChipsSection"
            android:layout_width="match_parent"
            android:layout_height="wrap_content"
            android:layout_marginTop="8dp"
            android:orientation="vertical"
            android:visibility="gone">

            <TextView
                android:id="@+id/tvEntriesChipsLabel"
                android:layout_width="match_parent"
                android:layout_height="wrap_content"
                android:text="Logged Values (tap to modify):"
                android:textSize="11sp"
                android:textStyle="bold" />

            <LinearLayout
                android:id="@+id/llEntriesChipsList"
                android:layout_width="match_parent"
                android:layout_height="wrap_content"
                android:layout_marginTop="4dp"
                android:orientation="vertical" />
        </LinearLayout>

        <!-- Undo / Clear Row -->
        <LinearLayout
            android:layout_width="match_parent"
            android:layout_height="wrap_content"
            android:layout_marginTop="8dp"
            android:orientation="horizontal">

            <Button
                android:id="@+id/btnUndoLearningEntry"
                style="?android:attr/buttonStyleSmall"
                android:layout_width="0dp"
                android:layout_height="34dp"
                android:layout_marginEnd="4dp"
                android:layout_weight="1"
                android:text="Undo last"
                android:textAllCaps="false" />

            <Button
                android:id="@+id/btnClearLearningEntries"
                style="?android:attr/buttonStyleSmall"
                android:layout_width="0dp"
                android:layout_height="34dp"
                android:layout_marginStart="4dp"
                android:layout_weight="1"
                android:text="Clear"
                android:textAllCaps="false" />
        </LinearLayout>

        <!-- Target & Optional Raw Override -->
        <EditText
            android:id="@+id/etEditMetricTarget"
            android:layout_width="match_parent"
            android:layout_height="wrap_content"
            android:layout_marginTop="10dp"
            android:hint="Target (e.g. 20', 2&quot;, 4 str., 2, or empty)"
            android:inputType="text"
            android:maxLines="1"
            android:textSize="12sp" />

        <EditText
            android:id="@+id/etEditMetricCustomRaw"
            android:layout_width="match_parent"
            android:layout_height="wrap_content"
            android:layout_marginTop="4dp"
            android:hint="Optional custom raw text override (leave empty for auto)"
            android:inputType="text"
            android:maxLines="1"
            android:textSize="12sp" />

    </LinearLayout>
</ScrollView>
'@

# ==============================================================================
# 4. DATA MODELS & TIMER ENGINE
# ==============================================================================
Write-ProjectFile -RelativePath "main\java\com\lukaszjag\diet_tracker_android\tools\daily_stats_tools\TimeStampInterval.java" -Content @'
package com.lukaszjag.diet_tracker_android.tools.daily_stats_tools;

import org.json.JSONException;
import org.json.JSONObject;

import java.util.Locale;
import java.util.UUID;

public class TimeStampInterval {
    private String id;
    private int startHour;
    private int startMinute;
    private int endHour;
    private int endMinute;
    private int durationMinutes;

    public TimeStampInterval(int startHour, int startMinute, int endHour, int endMinute) {
        this(UUID.randomUUID().toString(), startHour, startMinute, endHour, endMinute,
                calculateDurationMinutes(startHour, startMinute, endHour, endMinute));
    }

    public TimeStampInterval(String id, int startHour, int startMinute, int endHour, int endMinute, int durationMinutes) {
        this.id = (id != null && !id.trim().isEmpty()) ? id : UUID.randomUUID().toString();
        this.startHour = clampHour(startHour);
        this.startMinute = clampMinute(startMinute);
        this.endHour = clampHour(endHour);
        this.endMinute = clampMinute(endMinute);
        this.durationMinutes = Math.max(0, durationMinutes);
    }

    private static int clampHour(int h) {
        return Math.max(0, Math.min(23, h));
    }

    private static int clampMinute(int m) {
        return Math.max(0, Math.min(59, m));
    }

    public static int calculateDurationMinutes(int startH, int startM, int endH, int endM) {
        int s = clampHour(startH) * 60 + clampMinute(startM);
        int e = clampHour(endH) * 60 + clampMinute(endM);
        return e >= s ? (e - s) : (e + 24 * 60 - s);
    }

    public static String formatHHmm(int hour, int minute) {
        return String.format(Locale.US, "%02d:%02d", clampHour(hour), clampMinute(minute));
    }

    public String getId() {
        return id;
    }

    public int getStartHour() {
        return startHour;
    }

    public int getStartMinute() {
        return startMinute;
    }

    public int getEndHour() {
        return endHour;
    }

    public int getEndMinute() {
        return endMinute;
    }

    public int getDurationMinutes() {
        return durationMinutes;
    }

    public void setStartTime(int hour, int minute) {
        this.startHour = clampHour(hour);
        this.startMinute = clampMinute(minute);
        recalculateDurationFromTimes();
    }

    public void setEndTime(int hour, int minute) {
        this.endHour = clampHour(hour);
        this.endMinute = clampMinute(minute);
        recalculateDurationFromTimes();
    }

    public void setDurationMinutes(int durationMinutes) {
        this.durationMinutes = Math.max(0, durationMinutes);
    }

    public int computeRawMinutes() {
        return calculateDurationMinutes(startHour, startMinute, endHour, endMinute);
    }

    public void recalculateDurationFromTimes() {
        this.durationMinutes = computeRawMinutes();
    }

    public String getStartFormatted() {
        return formatHHmm(startHour, startMinute);
    }

    public String getEndFormatted() {
        return formatHHmm(endHour, endMinute);
    }

    public String getRangeFormatted() {
        return getStartFormatted() + " - " + getEndFormatted();
    }

    public String getRangeWithDuration() {
        return getRangeFormatted() + " (" + StatsDurationParser.formatMinutes(durationMinutes) + ")";
    }

    public String getSingleDisplay() {
        return getRangeFormatted() + " = " + StatsDurationParser.formatMinutes(durationMinutes);
    }

    public TimeStampInterval copy() {
        return new TimeStampInterval(UUID.randomUUID().toString(),
                startHour, startMinute, endHour, endMinute, durationMinutes);
    }

    public JSONObject toJsonObject() {
        JSONObject obj = new JSONObject();
        try {
            obj.put("id", id);
            obj.put("startHour", startHour);
            obj.put("startMinute", startMinute);
            obj.put("endHour", endHour);
            obj.put("endMinute", endMinute);
            obj.put("durationMinutes", durationMinutes);
        } catch (JSONException ignored) {}
        return obj;
    }

    public static TimeStampInterval fromJsonObject(JSONObject obj) {
        if (obj == null) return null;
        String id = obj.optString("id", UUID.randomUUID().toString());
        int sh = obj.optInt("startHour", 0);
        int sm = obj.optInt("startMinute", 0);
        int eh = obj.optInt("endHour", 0);
        int em = obj.optInt("endMinute", 0);
        int dur = obj.has("durationMinutes")
                ? obj.optInt("durationMinutes", calculateDurationMinutes(sh, sm, eh, em))
                : calculateDurationMinutes(sh, sm, eh, em);
        return new TimeStampInterval(id, sh, sm, eh, em, dur);
    }
}
'@

Write-ProjectFile -RelativePath "main\java\com\lukaszjag\diet_tracker_android\tools\daily_stats_tools\learning\LearningMetric.java" -Content @'
package com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.learning;

import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.StatsDurationParser;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.TimeStampInterval;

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
    private final List<TimeStampInterval> timeStamps = new ArrayList<>();
    private String customText;

    public LearningMetric(MetricType type, String target) {
        this(UUID.randomUUID().toString(), type, target, null, null, null);
    }

    public LearningMetric(String id, MetricType type, String target, List<Integer> entries, String customText) {
        this(id, type, target, entries, null, customText);
    }

    public LearningMetric(String id, MetricType type, String target, List<Integer> entries,
                          List<TimeStampInterval> timeStamps, String customText) {
        this.id = (id != null && !id.trim().isEmpty()) ? id : UUID.randomUUID().toString();
        this.type = type != null ? type : MetricType.TIME;
        this.target = target != null ? target : "";
        if (entries != null) {
            this.entries.addAll(entries);
        }
        if (timeStamps != null) {
            this.timeStamps.addAll(timeStamps);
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

    public List<TimeStampInterval> getTimeStamps() {
        return timeStamps;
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

    public void addTimeStamp(TimeStampInterval ts) {
        if (ts == null) return;
        this.customText = null;
        this.timeStamps.add(ts);
    }

    public boolean undoLastEntry() {
        if (!timeStamps.isEmpty()) {
            timeStamps.remove(timeStamps.size() - 1);
            customText = null;
            return true;
        }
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
        timeStamps.clear();
        customText = null;
    }

    public int getLoggedSum() {
        int sum = 0;
        for (int v : entries) {
            sum += v;
        }
        return sum;
    }

    public int getTimeStampTotalMinutes() {
        int sum = 0;
        for (TimeStampInterval ts : timeStamps) {
            sum += ts.getDurationMinutes();
        }
        return sum;
    }

    public int getLoggedMinutes() {
        if (type == MetricType.TIME) {
            if (!entries.isEmpty() || !timeStamps.isEmpty()) {
                return getLoggedSum() + getTimeStampTotalMinutes();
            }
            if (customText != null) {
                return StatsDurationParser.parseDurationMinutes(customText);
            }
            return 0;
        }
        return getTimeStampTotalMinutes();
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
        return !entries.isEmpty()
                || !timeStamps.isEmpty()
                || (customText != null && !customText.trim().isEmpty());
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

    public String getTimeStampsExpression() {
        if (timeStamps.isEmpty()) return "";
        if (timeStamps.size() == 1) {
            return timeStamps.get(0).getSingleDisplay();
        }
        StringBuilder sb = new StringBuilder();
        int total = 0;
        for (int i = 0; i < timeStamps.size(); i++) {
            TimeStampInterval ts = timeStamps.get(i);
            total += ts.getDurationMinutes();
            if (i > 0) sb.append(" + ");
            sb.append(ts.getRangeWithDuration());
        }
        sb.append(" = ").append(StatsDurationParser.formatMinutes(total));
        return sb.toString();
    }

    public String getLoggedExpression() {
        if (type == MetricType.TIME) {
            int count = entries.size() + timeStamps.size();
            if (count == 0) return "";
            if (entries.size() == 1 && timeStamps.isEmpty()) {
                return formatTerm(entries.get(0));
            }
            if (entries.isEmpty() && timeStamps.size() == 1) {
                return timeStamps.get(0).getSingleDisplay();
            }
            StringBuilder sb = new StringBuilder();
            int sum = 0;
            boolean first = true;
            for (int v : entries) {
                sum += v;
                if (!first) sb.append(" + ");
                sb.append(formatTerm(v));
                first = false;
            }
            for (TimeStampInterval ts : timeStamps) {
                sum += ts.getDurationMinutes();
                if (!first) sb.append(" + ");
                sb.append(ts.getRangeWithDuration());
                first = false;
            }
            sb.append(" = ").append(StatsDurationParser.formatMinutes(sum));
            return sb.toString();
        }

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
        String base = (target == null || target.trim().isEmpty()) ? expr : (expr + "/" + target);
        if (type != MetricType.TIME && !timeStamps.isEmpty()) {
            String tsExpr = getTimeStampsExpression();
            if (base.isEmpty()) return "\u23F1 " + tsExpr;
            return base + "\n   \u23F1 " + tsExpr;
        }
        return base;
    }

    public LearningMetric copyBlank() {
        return new LearningMetric(type, target);
    }

    public LearningMetric copyWithData() {
        List<TimeStampInterval> tsCopy = new ArrayList<>(timeStamps.size());
        for (TimeStampInterval ts : timeStamps) {
            tsCopy.add(ts.copy());
        }
        return new LearningMetric(UUID.randomUUID().toString(), type, target, entries, tsCopy, customText);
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
            if (!timeStamps.isEmpty()) {
                JSONArray tsArr = new JSONArray();
                for (TimeStampInterval ts : timeStamps) {
                    tsArr.put(ts.toJsonObject());
                }
                obj.put("timeStamps", tsArr);
            }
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
        List<TimeStampInterval> tsList = new ArrayList<>();
        JSONArray tsArr = obj.optJSONArray("timeStamps");
        if (tsArr != null) {
            for (int i = 0; i < tsArr.length(); i++) {
                TimeStampInterval ts = TimeStampInterval.fromJsonObject(tsArr.optJSONObject(i));
                if (ts != null) tsList.add(ts);
            }
        }
        String custom = (!obj.has("customText") || obj.isNull("customText"))
                ? null : obj.optString("customText", null);
        return new LearningMetric(id, type, target, list, tsList, custom);
    }
}
'@

Write-ProjectFile -RelativePath "main\java\com\lukaszjag\diet_tracker_android\tools\daily_stats_tools\learning\LearningExcelTable.java" -Content @'
package com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.learning;

import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.StatsDurationParser;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.TimeStampInterval;

import org.json.JSONArray;
import org.json.JSONException;
import org.json.JSONObject;

import java.util.ArrayList;
import java.util.List;

public class LearningExcelTable {
    public static final String DEFAULT_TOP_BANNER = "Nauka - G\u0142\u00F3wne";
    public static final String DEFAULT_GENERAL_TOP_BANNER = "Statystyki";
    public static final String DEFAULT_GAMING_TOP_BANNER = "Granie";
    public static final String DEFAULT_READING_TOP_BANNER = "Czytanie ksi\u0105\u017Cek";
    public static final String DEFAULT_HOBBY_TOP_BANNER = "Hobby";
    public static final String DEFAULT_TOP_TOTAL_LABEL = "\u0141\u0105czny czas:";
    public static final String DEFAULT_TOP_TOTAL_TARGET = "3\"";
    public static final String DEFAULT_GAMING_TOTAL_TARGET = "4\"";
    public static final String DEFAULT_READING_TOTAL_TARGET = "20";
    public static final String DEFAULT_HOBBY_TOTAL_TARGET = "20'";
    public static final String DEFAULT_SUMA_LABEL = "Suma";
    public static final String DEFAULT_KOMENTARZ_LABEL = "Komentarz";

    public static final String DEFAULT_CZAS_NAUKI_LABEL = "Czas nauki:";
    public static final String DEFAULT_CZAS_HOBBY_LABEL = "Czas hobby:";
    public static final String DEFAULT_CZYTANIE_STRON_LABEL = "Ilo\u015B\u0107 przeczytanych stron:";
    public static final String DEFAULT_CZAS_GRANIA_LABEL = "Czas grania:";
    public static final String DEFAULT_NAUKA_GRANIE_LABEL = "Nauka - Granie:";
    public static final String DEFAULT_ROZNICA_LABEL = "R\u00F3\u017Cnica:";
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
            this.topTotalLabel = "\u0141\u0105czna ilo\u015B\u0107 stron:";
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

    public int getTotalTimeStampMinutes() {
        int sum = 0;
        for (LearningCategory cat : categories) {
            for (LearningSubcategory sub : cat.getSubcategories()) {
                for (LearningActivityRow row : sub.getActivities()) {
                    for (LearningMetric m : row.getMetrics()) {
                        sum += m.getTimeStampTotalMinutes();
                    }
                }
            }
        }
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
                        if (!m.getEntries().isEmpty() || !m.getTimeStamps().isEmpty()) {
                            for (int v : m.getEntries()) if (v > 0) chunks.add(v);
                            for (TimeStampInterval ts : m.getTimeStamps()) {
                                if (ts.getDurationMinutes() > 0) chunks.add(ts.getDurationMinutes());
                            }
                        } else if (m.getLoggedMinutes() > 0) {
                            chunks.add(m.getLoggedMinutes());
                        }
                    } else if (!m.getTimeStamps().isEmpty()) {
                        for (TimeStampInterval ts : m.getTimeStamps()) {
                            if (ts.getDurationMinutes() > 0) chunks.add(ts.getDurationMinutes());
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

Write-ProjectFile -RelativePath "main\java\com\lukaszjag\diet_tracker_android\tools\daily_stats_tools\general\GeneralStatsSyncHelper.java" -Content @'
package com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.general;

import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.StatsDurationParser;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.TimeStampInterval;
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
            if (cat.getNumber() == 0 || catNorm.contains("og\u00F3ln") || catNorm.contains("ogoln")) {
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
                if (type == LearningMetric.MetricType.TIME && m.getType() != LearningMetric.MetricType.TIME) {
                    for (TimeStampInterval ts : m.getTimeStamps()) {
                        if (ts.getDurationMinutes() > 0) chunks.add(ts.getDurationMinutes());
                    }
                    continue;
                }
                if (m.getType() != type) continue;
                if (!m.getEntries().isEmpty() || (type == LearningMetric.MetricType.TIME && !m.getTimeStamps().isEmpty())) {
                    for (int val : m.getEntries()) {
                        if (val > 0) chunks.add(val);
                    }
                    if (type == LearningMetric.MetricType.TIME) {
                        for (TimeStampInterval ts : m.getTimeStamps()) {
                            if (ts.getDurationMinutes() > 0) chunks.add(ts.getDurationMinutes());
                        }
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

Write-ProjectFile -RelativePath "main\java\com\lukaszjag\diet_tracker_android\tools\daily_stats_tools\timer\TimerSegment.java" -Content @'
package com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.timer;

import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.TimeStampInterval;

import org.json.JSONException;
import org.json.JSONObject;

import java.util.Calendar;
import java.util.UUID;

public class TimerSegment {
    private final long startEpochMs;
    private final long endEpochMs;

    public TimerSegment(long startEpochMs, long endEpochMs) {
        this.startEpochMs = startEpochMs;
        this.endEpochMs = Math.max(startEpochMs, endEpochMs);
    }

    public long getStartEpochMs() {
        return startEpochMs;
    }

    public long getEndEpochMs() {
        return endEpochMs;
    }

    public long getElapsedMillis() {
        return Math.max(0L, endEpochMs - startEpochMs);
    }

    public TimeStampInterval toTimeStampInterval() {
        Calendar cStart = Calendar.getInstance();
        cStart.setTimeInMillis(startEpochMs);
        Calendar cEnd = Calendar.getInstance();
        cEnd.setTimeInMillis(endEpochMs);

        int sh = cStart.get(Calendar.HOUR_OF_DAY);
        int sm = cStart.get(Calendar.MINUTE);
        int eh = cEnd.get(Calendar.HOUR_OF_DAY);
        int em = cEnd.get(Calendar.MINUTE);

        int mins = TimeStampInterval.calculateDurationMinutes(sh, sm, eh, em);
        if (mins == 0 && getElapsedMillis() >= 1000L) {
            mins = 1;
        }
        return new TimeStampInterval(UUID.randomUUID().toString(), sh, sm, eh, em, mins);
    }

    public JSONObject toJsonObject() {
        JSONObject obj = new JSONObject();
        try {
            obj.put("startEpochMs", startEpochMs);
            obj.put("endEpochMs", endEpochMs);
        } catch (JSONException ignored) {}
        return obj;
    }

    public static TimerSegment fromJsonObject(JSONObject obj) {
        if (obj == null) return null;
        long start = obj.optLong("startEpochMs", 0L);
        long end = obj.optLong("endEpochMs", start);
        if (start <= 0L) return null;
        return new TimerSegment(start, end);
    }
}
'@

Write-ProjectFile -RelativePath "main\java\com\lukaszjag\diet_tracker_android\tools\daily_stats_tools\timer\TimerSession.java" -Content @'
package com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.timer;

import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.DailyStatSection;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.StatsDurationParser;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.TimeStampInterval;

import org.json.JSONArray;
import org.json.JSONException;
import org.json.JSONObject;

import java.text.SimpleDateFormat;
import java.util.ArrayList;
import java.util.Date;
import java.util.List;
import java.util.Locale;
import java.util.UUID;

public class TimerSession {
    private String id;
    private DailyStatSection section;
    private String sqlDate;
    private String categoryName;
    private String subcategoryNumber;
    private String subcategoryName;
    private String activityName;
    private String metricId;
    private String title;

    private boolean countDownMode;
    private long targetDurationMillis;

    private long initialStartEpochMs;
    private long currentSegmentStartEpochMs;
    private boolean running;
    private final List<TimerSegment> completedSegments = new ArrayList<>();
    private long lastUpdatedMs;

    public TimerSession(
            DailyStatSection section,
            String sqlDate,
            String categoryName,
            String subcategoryNumber,
            String subcategoryName,
            String activityName,
            String metricId,
            String title,
            boolean countDownMode,
            long targetDurationMillis) {
        this(UUID.randomUUID().toString(), section, sqlDate, categoryName, subcategoryNumber,
                subcategoryName, activityName, metricId, title, countDownMode,
                Math.max(0L, targetDurationMillis), 0L, 0L, false, null, System.currentTimeMillis());
    }

    public TimerSession(
            String id,
            DailyStatSection section,
            String sqlDate,
            String categoryName,
            String subcategoryNumber,
            String subcategoryName,
            String activityName,
            String metricId,
            String title,
            boolean countDownMode,
            long targetDurationMillis,
            long initialStartEpochMs,
            long currentSegmentStartEpochMs,
            boolean running,
            List<TimerSegment> completedSegments,
            long lastUpdatedMs) {
        this.id = (id != null && !id.trim().isEmpty()) ? id : UUID.randomUUID().toString();
        this.section = (section != null && section != DailyStatSection.GENERAL_STATS)
                ? section : DailyStatSection.LEARNING;
        this.sqlDate = sqlDate != null ? sqlDate : "";
        this.categoryName = categoryName != null ? categoryName : "";
        this.subcategoryNumber = subcategoryNumber != null ? subcategoryNumber : "";
        this.subcategoryName = subcategoryName != null ? subcategoryName : "";
        this.activityName = activityName != null ? activityName : "";
        this.metricId = metricId != null ? metricId : "";
        this.title = (title != null && !title.trim().isEmpty()) ? title.trim() : this.section.getDisplayName();
        this.countDownMode = countDownMode;
        this.targetDurationMillis = Math.max(0L, targetDurationMillis);
        this.initialStartEpochMs = initialStartEpochMs;
        this.currentSegmentStartEpochMs = currentSegmentStartEpochMs;
        this.running = running;
        if (completedSegments != null) {
            this.completedSegments.addAll(completedSegments);
        }
        this.lastUpdatedMs = lastUpdatedMs;
    }

    public String getId() { return id; }
    public DailyStatSection getSection() { return section; }
    public void setSection(DailyStatSection section) {
        if (section != null && section != DailyStatSection.GENERAL_STATS) {
            this.section = section;
        }
    }
    public String getSqlDate() { return sqlDate; }
    public void setSqlDate(String sqlDate) { this.sqlDate = sqlDate != null ? sqlDate : ""; }
    public String getCategoryName() { return categoryName; }
    public void setCategoryName(String categoryName) { this.categoryName = categoryName != null ? categoryName : ""; }
    public String getSubcategoryNumber() { return subcategoryNumber; }
    public void setSubcategoryNumber(String subcategoryNumber) { this.subcategoryNumber = subcategoryNumber != null ? subcategoryNumber : ""; }
    public String getSubcategoryName() { return subcategoryName; }
    public void setSubcategoryName(String subcategoryName) { this.subcategoryName = subcategoryName != null ? subcategoryName : ""; }
    public String getActivityName() { return activityName; }
    public void setActivityName(String activityName) { this.activityName = activityName != null ? activityName : ""; }
    public String getMetricId() { return metricId; }
    public void setMetricId(String metricId) { this.metricId = metricId != null ? metricId : ""; }
    public String getTitle() { return title; }
    public void setTitle(String title) { this.title = (title != null && !title.trim().isEmpty()) ? title.trim() : section.getDisplayName(); }
    public boolean isCountDownMode() { return countDownMode; }
    public long getTargetDurationMillis() { return targetDurationMillis; }
    public long getInitialStartEpochMs() { return initialStartEpochMs; }
    public long getCurrentSegmentStartEpochMs() { return currentSegmentStartEpochMs; }
    public boolean isRunning() { return running; }
    public List<TimerSegment> getCompletedSegments() { return completedSegments; }
    public long getLastUpdatedMs() { return lastUpdatedMs; }

    public void startOrResume(long nowMs) {
        if (running) return;
        if (initialStartEpochMs <= 0L) {
            initialStartEpochMs = nowMs;
        }
        currentSegmentStartEpochMs = nowMs;
        running = true;
        lastUpdatedMs = nowMs;
    }

    public void pause(long nowMs) {
        if (!running) return;
        if (currentSegmentStartEpochMs > 0L) {
            completedSegments.add(new TimerSegment(currentSegmentStartEpochMs, Math.max(currentSegmentStartEpochMs, nowMs)));
        }
        currentSegmentStartEpochMs = 0L;
        running = false;
        lastUpdatedMs = nowMs;
    }

    public void reset(long nowMs) {
        completedSegments.clear();
        currentSegmentStartEpochMs = 0L;
        initialStartEpochMs = 0L;
        running = false;
        lastUpdatedMs = nowMs;
    }

    public void addOneMinute() {
        targetDurationMillis += 60_000L;
        lastUpdatedMs = System.currentTimeMillis();
    }

    public List<TimeStampInterval> stopAndExtractIntervals(long nowMs) {
        if (running) {
            pause(nowMs);
        }
        List<TimeStampInterval> result = new ArrayList<>();
        for (TimerSegment seg : completedSegments) {
            result.add(seg.toTimeStampInterval());
        }
        if (result.isEmpty() && initialStartEpochMs > 0L) {
            result.add(new TimerSegment(initialStartEpochMs, Math.max(initialStartEpochMs, nowMs)).toTimeStampInterval());
        }
        return result;
    }

    public long getElapsedActiveMillis(long nowMs) {
        long total = 0L;
        for (TimerSegment seg : completedSegments) {
            total += seg.getElapsedMillis();
        }
        if (running && currentSegmentStartEpochMs > 0L) {
            total += Math.max(0L, nowMs - currentSegmentStartEpochMs);
        }
        return total;
    }

    public long getRemainingMillis(long nowMs) {
        return targetDurationMillis - getElapsedActiveMillis(nowMs);
    }

    public float getRingProgress(long nowMs) {
        if (countDownMode && targetDurationMillis > 0L) {
            long rem = getRemainingMillis(nowMs);
            return Math.max(0f, Math.min(1f, rem / (float) targetDurationMillis));
        }
        long elapsed = getElapsedActiveMillis(nowMs);
        if (targetDurationMillis > 0L) {
            return Math.max(0f, Math.min(1f, elapsed / (float) targetDurationMillis));
        }
        return (elapsed % 60_000L) / 60_000f;
    }

    public String getDisplayClockText(long nowMs) {
        if (countDownMode) {
            long rem = getRemainingMillis(nowMs);
            if (rem >= 0L) {
                long secs = running ? (rem + 999L) / 1000L : (rem / 1000L);
                return formatDurationHMS(secs);
            } else {
                long overSecs = Math.abs(rem) / 1000L;
                return "+" + formatDurationHMS(overSecs);
            }
        }
        return formatDurationHMS(getElapsedActiveMillis(nowMs) / 1000L);
    }

    public static String formatDurationHMS(long totalSeconds) {
        long safe = Math.max(0L, totalSeconds);
        long hours = safe / 3600L;
        long mins = (safe % 3600L) / 60L;
        long secs = safe % 60L;
        if (hours > 0L) {
            return String.format(Locale.US, "%d:%02d:%02d", hours, mins, secs);
        }
        return String.format(Locale.US, "%02d:%02d", mins, secs);
    }

    public String getStartTimestampFormatted() {
        if (initialStartEpochMs <= 0L) return "--:--";
        return new SimpleDateFormat("HH:mm:ss", Locale.US).format(new Date(initialStartEpochMs));
    }

    public String getStartHHmm() {
        if (initialStartEpochMs <= 0L) return "--:--";
        return new SimpleDateFormat("HH:mm", Locale.US).format(new Date(initialStartEpochMs));
    }

    public List<String> getLiveSegmentLines(long nowMs) {
        List<String> lines = new ArrayList<>();
        SimpleDateFormat hm = new SimpleDateFormat("HH:mm", Locale.US);
        int idx = 1;
        for (TimerSegment seg : completedSegments) {
            TimeStampInterval ts = seg.toTimeStampInterval();
            lines.add("#" + idx + "  " + ts.getRangeFormatted() + " (" + StatsDurationParser.formatMinutes(ts.getDurationMinutes()) + ")");
            idx++;
        }
        if (running && currentSegmentStartEpochMs > 0L) {
            String startStr = hm.format(new Date(currentSegmentStartEpochMs));
            String nowStr = hm.format(new Date(nowMs));
            long openSecs = Math.max(0L, nowMs - currentSegmentStartEpochMs) / 1000L;
            lines.add("#" + idx + "  " + startStr + " - " + nowStr + " (running " + formatDurationHMS(openSecs) + ")");
        }
        return lines;
    }

    public String getCompactSegmentsSummary(long nowMs) {
        List<String> parts = new ArrayList<>();
        SimpleDateFormat hm = new SimpleDateFormat("HH:mm", Locale.US);
        for (TimerSegment seg : completedSegments) {
            TimeStampInterval ts = seg.toTimeStampInterval();
            parts.add(ts.getRangeFormatted() + " (" + StatsDurationParser.formatMinutes(ts.getDurationMinutes()) + ")");
        }
        if (running && currentSegmentStartEpochMs > 0L) {
            parts.add(hm.format(new Date(currentSegmentStartEpochMs)) + "-...");
        }
        return String.join(" | ", parts);
    }

    public int getTotalDisplayMinutes(long nowMs) {
        int sum = 0;
        for (TimerSegment seg : completedSegments) {
            sum += seg.toTimeStampInterval().getDurationMinutes();
        }
        if (running && currentSegmentStartEpochMs > 0L) {
            sum += new TimerSegment(currentSegmentStartEpochMs, Math.max(currentSegmentStartEpochMs, nowMs))
                    .toTimeStampInterval().getDurationMinutes();
        }
        return sum;
    }

    public JSONObject toJsonObject() {
        JSONObject obj = new JSONObject();
        try {
            obj.put("id", id);
            obj.put("sectionId", section.getId());
            obj.put("sqlDate", sqlDate);
            obj.put("categoryName", categoryName);
            obj.put("subcategoryNumber", subcategoryNumber);
            obj.put("subcategoryName", subcategoryName);
            obj.put("activityName", activityName);
            obj.put("metricId", metricId);
            obj.put("title", title);
            obj.put("countDownMode", countDownMode);
            obj.put("targetDurationMillis", targetDurationMillis);
            obj.put("initialStartEpochMs", initialStartEpochMs);
            obj.put("currentSegmentStartEpochMs", currentSegmentStartEpochMs);
            obj.put("running", running);
            obj.put("lastUpdatedMs", lastUpdatedMs);

            JSONArray arr = new JSONArray();
            for (TimerSegment seg : completedSegments) {
                arr.put(seg.toJsonObject());
            }
            obj.put("completedSegments", arr);
        } catch (JSONException ignored) {}
        return obj;
    }

    public String segmentsToJsonString() {
        JSONArray arr = new JSONArray();
        for (TimerSegment seg : completedSegments) {
            arr.put(seg.toJsonObject());
        }
        return arr.toString();
    }

    public static List<TimerSegment> parseSegmentsJson(String json) {
        List<TimerSegment> list = new ArrayList<>();
        if (json == null || json.trim().isEmpty() || "null".equalsIgnoreCase(json.trim())) return list;
        try {
            JSONArray arr = new JSONArray(json);
            for (int i = 0; i < arr.length(); i++) {
                TimerSegment seg = TimerSegment.fromJsonObject(arr.optJSONObject(i));
                if (seg != null) list.add(seg);
            }
        } catch (Exception ignored) {}
        return list;
    }

    public static TimerSession fromJsonObject(JSONObject obj) {
        if (obj == null) return null;
        String id = obj.optString("id", UUID.randomUUID().toString());
        DailyStatSection sec = DailyStatSection.fromId(obj.optString("sectionId", "learning"));
        if (sec == DailyStatSection.GENERAL_STATS) sec = DailyStatSection.LEARNING;
        String sqlDate = obj.optString("sqlDate", "");
        String cat = obj.optString("categoryName", "");
        String subNum = obj.optString("subcategoryNumber", "");
        String subName = obj.optString("subcategoryName", "");
        String actName = obj.optString("activityName", "");
        String metricId = obj.optString("metricId", "");
        String title = obj.optString("title", sec.getDisplayName());
        boolean countDown = obj.optBoolean("countDownMode", false);
        long targetMs = obj.optLong("targetDurationMillis", 0L);
        long initStart = obj.optLong("initialStartEpochMs", 0L);
        long curStart = obj.optLong("currentSegmentStartEpochMs", 0L);
        boolean isRun = obj.optBoolean("running", false);
        long updated = obj.optLong("lastUpdatedMs", 0L);

        List<TimerSegment> segs = new ArrayList<>();
        JSONArray arr = obj.optJSONArray("completedSegments");
        if (arr != null) {
            for (int i = 0; i < arr.length(); i++) {
                TimerSegment seg = TimerSegment.fromJsonObject(arr.optJSONObject(i));
                if (seg != null) segs.add(seg);
            }
        }
        return new TimerSession(id, sec, sqlDate, cat, subNum, subName, actName, metricId,
                title, countDown, targetMs, initStart, curStart, isRun, segs, updated);
    }

    public TimerSession copy() {
        List<TimerSegment> segs = new ArrayList<>(completedSegments.size());
        for (TimerSegment s : completedSegments) {
            segs.add(new TimerSegment(s.getStartEpochMs(), s.getEndEpochMs()));
        }
        return new TimerSession(id, section, sqlDate, categoryName, subcategoryNumber,
                subcategoryName, activityName, metricId, title, countDownMode, targetDurationMillis,
                initialStartEpochMs, currentSegmentStartEpochMs, running, segs, lastUpdatedMs);
    }
}
'@

Write-ProjectFile -RelativePath "main\java\com\lukaszjag\diet_tracker_android\tools\daily_stats_tools\timer\TimerManager.java" -Content @'
package com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.timer;

import android.content.Context;
import android.content.SharedPreferences;
import android.util.Log;

import com.lukaszjag.diet_tracker_android.tools.cloud_data_tools.AzureDataCallback;
import com.lukaszjag.diet_tracker_android.tools.cloud_data_tools.GetFromSQLDatabase;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.DailyStatSection;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.TimeStampInterval;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.cloud.DailyStatsAzureSync;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.cloud.DailyStatsQueryMaker;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.gaming.GamingStorage;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.general.GeneralStatsStorage;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.general.GeneralStatsSyncHelper;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.hobby.HobbyStorage;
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
import com.lukaszjag.diet_tracker_android.tools.sql_tools.RowInTable;

import org.json.JSONArray;

import java.util.ArrayList;
import java.util.Collections;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

public class TimerManager {

    private static final String TAG = "TimerManager";
    private static final String PREFS_NAME = "DailyStatsTimersPrefs";
    private static final String KEY_TIMERS_JSON = "active_timers_json";
    private static final String KEY_VIEW_MODE_TAB_FULL = "timer_view_mode_tab_full";
    private static final String KEY_DELETED_IDS_JSON = "deleted_timer_ids_json";

    private static boolean schemaEnsured = false;
    private static List<TimerSession> cachedTimers = null;

    public interface AzureTimersCallback {
        void onComplete(boolean updated);
    }

    public static class StopSaveResult {
        public final DailyStatSection section;
        public final String sqlDate;
        public final String targetLabel;
        public final List<TimeStampInterval> intervals;
        public final int totalMinutes;

        public StopSaveResult(DailyStatSection section, String sqlDate, String targetLabel,
                              List<TimeStampInterval> intervals, int totalMinutes) {
            this.section = section;
            this.sqlDate = sqlDate;
            this.targetLabel = targetLabel;
            this.intervals = intervals;
            this.totalMinutes = totalMinutes;
        }
    }

    public static int getSectionTimerColor(Context context, DailyStatSection section) {
        if (context == null) return 0xFF4CAF50;
        if (section == null) return AppSettings.getAppColorByKey(context, AppColorConfig.KEY_ACCENT);
        switch (section) {
            case LEARNING:
                return AppSettings.getAppColorByKey(context, AppColorConfig.KEY_TIMER_COLOR_LEARNING);
            case READING_BOOKS:
                return AppSettings.getAppColorByKey(context, AppColorConfig.KEY_TIMER_COLOR_READING);
            case HOBBY:
                return AppSettings.getAppColorByKey(context, AppColorConfig.KEY_TIMER_COLOR_HOBBY);
            case GAMING:
                return AppSettings.getAppColorByKey(context, AppColorConfig.KEY_TIMER_COLOR_GAMING);
            default:
                return AppSettings.getAppColorByKey(context, AppColorConfig.KEY_ACCENT);
        }
    }

    public static boolean isTabFullView(Context context) {
        return context.getApplicationContext()
                .getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
                .getBoolean(KEY_VIEW_MODE_TAB_FULL, false);
    }

    public static void setTabFullView(Context context, boolean tabFullView) {
        context.getApplicationContext()
                .getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
                .edit()
                .putBoolean(KEY_VIEW_MODE_TAB_FULL, tabFullView)
                .apply();
    }

    public static synchronized List<TimerSession> getTimers(Context context) {
        ensureLoaded(context);
        List<TimerSession> copy = new ArrayList<>(cachedTimers.size());
        for (TimerSession s : cachedTimers) {
            copy.add(s.copy());
        }
        return copy;
    }

    public static synchronized int getActiveTimersCount(Context context) {
        ensureLoaded(context);
        return cachedTimers.size();
    }

    public static synchronized TimerSession getTimerById(Context context, String timerId) {
        ensureLoaded(context);
        if (timerId == null) return null;
        for (TimerSession s : cachedTimers) {
            if (timerId.equals(s.getId())) return s.copy();
        }
        return null;
    }

    private static void ensureLoaded(Context context) {
        if (cachedTimers != null) return;
        cachedTimers = new ArrayList<>();
        SharedPreferences prefs = context.getApplicationContext().getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE);
        String raw = prefs.getString(KEY_TIMERS_JSON, "");
        if (raw != null && !raw.trim().isEmpty()) {
            try {
                JSONArray arr = new JSONArray(raw);
                for (int i = 0; i < arr.length(); i++) {
                    TimerSession s = TimerSession.fromJsonObject(arr.optJSONObject(i));
                    if (s != null) cachedTimers.add(s);
                }
            } catch (Exception e) {
                Log.e(TAG, "Failed to load saved timers", e);
            }
        }
    }

    private static void persistLocal(Context context) {
        JSONArray arr = new JSONArray();
        for (TimerSession s : cachedTimers) {
            arr.put(s.toJsonObject());
        }
        context.getApplicationContext()
                .getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
                .edit()
                .putString(KEY_TIMERS_JSON, arr.toString())
                .apply();
    }

    public static synchronized TimerSession startNewTimer(
            Context context,
            DailyStatSection section,
            String sqlDate,
            String categoryName,
            String subcategoryNumber,
            String subcategoryName,
            String activityName,
            String metricId,
            String title,
            boolean countDownMode,
            long targetDurationMillis) {

        ensureLoaded(context);
        String safeDate = (sqlDate != null && !sqlDate.trim().isEmpty())
                ? sqlDate.trim() : MyDate.getCurrentDayInSQLFormat();

        TimerSession session = new TimerSession(
                section, safeDate, categoryName, subcategoryNumber,
                subcategoryName, activityName, metricId, title,
                countDownMode, targetDurationMillis);
        session.startOrResume(System.currentTimeMillis());

        cachedTimers.add(session);
        persistLocal(context);
        pushTimerToAzure(context, session);
        return session.copy();
    }

    public static synchronized void togglePauseResume(Context context, String timerId) {
        ensureLoaded(context);
        long now = System.currentTimeMillis();
        for (TimerSession s : cachedTimers) {
            if (s.getId().equals(timerId)) {
                if (s.isRunning()) s.pause(now);
                else s.startOrResume(now);
                persistLocal(context);
                pushTimerToAzure(context, s);
                break;
            }
        }
    }

    public static synchronized void pauseAll(Context context) {
        ensureLoaded(context);
        long now = System.currentTimeMillis();
        boolean changed = false;
        for (TimerSession s : cachedTimers) {
            if (s.isRunning()) {
                s.pause(now);
                pushTimerToAzure(context, s);
                changed = true;
            }
        }
        if (changed) persistLocal(context);
    }

    public static synchronized void resumeAll(Context context) {
        ensureLoaded(context);
        long now = System.currentTimeMillis();
        boolean changed = false;
        for (TimerSession s : cachedTimers) {
            if (!s.isRunning()) {
                s.startOrResume(now);
                pushTimerToAzure(context, s);
                changed = true;
            }
        }
        if (changed) persistLocal(context);
    }

    public static synchronized void addOneMinute(Context context, String timerId) {
        ensureLoaded(context);
        for (TimerSession s : cachedTimers) {
            if (s.getId().equals(timerId)) {
                s.addOneMinute();
                persistLocal(context);
                pushTimerToAzure(context, s);
                break;
            }
        }
    }

    public static synchronized void resetTimer(Context context, String timerId) {
        ensureLoaded(context);
        long now = System.currentTimeMillis();
        for (TimerSession s : cachedTimers) {
            if (s.getId().equals(timerId)) {
                s.reset(now);
                persistLocal(context);
                pushTimerToAzure(context, s);
                break;
            }
        }
    }

    public static synchronized void discardTimer(Context context, String timerId) {
        ensureLoaded(context);
        for (int i = 0; i < cachedTimers.size(); i++) {
            if (cachedTimers.get(i).getId().equals(timerId)) {
                cachedTimers.remove(i);
                persistLocal(context);
                recordDeletedTimerId(context, timerId);
                deleteTimerFromAzure(timerId);
                break;
            }
        }
    }

    public static synchronized StopSaveResult stopAndSaveTimer(
            Context context,
            String timerId,
            DailyStatSection overrideSection,
            String overrideSqlDate,
            String overrideCategoryName,
            String overrideSubNum,
            String overrideSubName,
            String overrideActName,
            String overrideMetricId) {

        ensureLoaded(context);
        TimerSession targetSession = null;
        int idx = -1;
        for (int i = 0; i < cachedTimers.size(); i++) {
            if (cachedTimers.get(i).getId().equals(timerId)) {
                targetSession = cachedTimers.get(i);
                idx = i;
                break;
            }
        }
        if (targetSession == null) return null;

        DailyStatSection sec = (overrideSection != null && overrideSection != DailyStatSection.GENERAL_STATS)
                ? overrideSection : targetSession.getSection();
        String sqlDate = (overrideSqlDate != null && !overrideSqlDate.trim().isEmpty())
                ? overrideSqlDate.trim() : targetSession.getSqlDate();
        if (sqlDate.isEmpty()) sqlDate = MyDate.getCurrentDayInSQLFormat();

        String catName = overrideCategoryName != null ? overrideCategoryName : targetSession.getCategoryName();
        String subNum = overrideSubNum != null ? overrideSubNum : targetSession.getSubcategoryNumber();
        String subName = overrideSubName != null ? overrideSubName : targetSession.getSubcategoryName();
        String actName = overrideActName != null ? overrideActName : targetSession.getActivityName();
        String metricId = overrideMetricId != null ? overrideMetricId : targetSession.getMetricId();

        List<TimeStampInterval> intervals = targetSession.stopAndExtractIntervals(System.currentTimeMillis());
        String savedTargetLabel = applyIntervalsToSection(
                context, sec, sqlDate, catName, subNum, subName, actName, metricId,
                targetSession.getTitle(), intervals);

        cachedTimers.remove(idx);
        persistLocal(context);
        recordDeletedTimerId(context, timerId);
        deleteTimerFromAzure(timerId);

        int totalMins = 0;
        for (TimeStampInterval ts : intervals) {
            totalMins += ts.getDurationMinutes();
        }
        return new StopSaveResult(sec, sqlDate, savedTargetLabel, intervals, totalMins);
    }

    private static String applyIntervalsToSection(
            Context context,
            DailyStatSection section,
            String sqlDate,
            String catName,
            String subNum,
            String subName,
            String actName,
            String metricId,
            String fallbackTitle,
            List<TimeStampInterval> intervals) {

        LearningExcelTable table;
        if (section == DailyStatSection.READING_BOOKS) {
            table = ReadingBooksStorage.loadTable(context, sqlDate);
        } else if (section == DailyStatSection.HOBBY) {
            table = HobbyStorage.loadTable(context, sqlDate);
        } else if (section == DailyStatSection.GAMING) {
            table = GamingStorage.loadTable(context, sqlDate);
        } else {
            section = DailyStatSection.LEARNING;
            table = LearningExcelStorage.loadTable(context, sqlDate);
        }

        LearningMetric matchedMetric = findMetricById(table, metricId);
        LearningSubcategory matchedSub = findSubcategoryForMetric(table, matchedMetric);

        if (matchedMetric == null) {
            matchedSub = findMatchingSubcategory(table, catName, subNum, subName);
            if (matchedSub != null) {
                matchedMetric = findBestMetricInSubcategory(matchedSub, actName, section);
            }
        }

        if (matchedMetric == null) {
            String newItemTitle = (subName != null && !subName.trim().isEmpty())
                    ? subName.trim() : (fallbackTitle != null ? fallbackTitle : section.getDisplayName());

            if (section == DailyStatSection.GAMING) {
                if (table.getCategories().isEmpty()) {
                    table.getCategories().add(new LearningCategory(1, "Gry", "#595959", false, new ArrayList<>()));
                }
                List<LearningSubcategory> games = table.getCategories().get(0).getSubcategories();
                String num = String.valueOf(games.size() + 1);
                LearningMetric m = new LearningMetric(LearningMetric.MetricType.TIME, "x'");
                matchedSub = new LearningSubcategory(num, newItemTitle,
                        Collections.singletonList(new LearningActivityRow("", null, Collections.singletonList(m))));
                games.add(matchedSub);
                matchedMetric = m;
            } else if (section == DailyStatSection.READING_BOOKS) {
                if (table.getCategories().isEmpty()) {
                    table.getCategories().add(new LearningCategory(1, "Ksi\u0105\u017Cki", "#4E6E8E", false, new ArrayList<>()));
                }
                List<LearningSubcategory> books = table.getCategories().get(0).getSubcategories();
                String num = String.valueOf(books.size() + 1);
                LearningMetric m = new LearningMetric(LearningMetric.MetricType.PAGES, "10");
                matchedSub = new LearningSubcategory(num, newItemTitle,
                        Collections.singletonList(new LearningActivityRow("", null, Collections.singletonList(m))));
                books.add(matchedSub);
                matchedMetric = m;
            } else if (section == DailyStatSection.HOBBY) {
                int nextNum = table.getCategories().size() + 1;
                String num = String.valueOf(nextNum);
                String rowAct = (actName != null && !actName.trim().isEmpty()) ? actName.trim() : "Research";
                LearningMetric m = new LearningMetric(LearningMetric.MetricType.TIME, "20'");
                matchedSub = new LearningSubcategory(num, newItemTitle,
                        Collections.singletonList(new LearningActivityRow(rowAct, null, Collections.singletonList(m))));
                table.getCategories().add(new LearningCategory(nextNum, num + " - " + newItemTitle,
                        "#3465A4", false, Collections.singletonList(matchedSub)));
                matchedMetric = m;
            } else {
                if (table.getCategories().isEmpty()) {
                    table.getCategories().add(new LearningCategory(1, "1 - Learning", "#54962B", false, new ArrayList<>()));
                }
                LearningCategory firstCat = table.getCategories().get(0);
                if (!firstCat.getSubcategories().isEmpty()) {
                    matchedSub = firstCat.getSubcategories().get(0);
                    matchedMetric = findBestMetricInSubcategory(matchedSub, actName, section);
                } else {
                    LearningMetric m = new LearningMetric(LearningMetric.MetricType.TIME, "20'");
                    matchedSub = new LearningSubcategory("1", newItemTitle,
                            Collections.singletonList(new LearningActivityRow("P+R", null, Collections.singletonList(m))));
                    firstCat.getSubcategories().add(matchedSub);
                    matchedMetric = m;
                }
            }
        }

        if (matchedMetric != null) {
            for (TimeStampInterval ts : intervals) {
                matchedMetric.addTimeStamp(ts);
            }
        }
        if (section == DailyStatSection.HOBBY && matchedSub != null) {
            matchedSub.setChecked(matchedSub.getTotalMinutes() >= 20);
        }

        LearningExcelTable genTable = GeneralStatsStorage.loadTable(context, sqlDate);
        if (section == DailyStatSection.READING_BOOKS) {
            ReadingBooksStorage.saveTable(context, sqlDate, table);
            GeneralStatsSyncHelper.syncReadingIntoGeneralStats(table, genTable);
        } else if (section == DailyStatSection.HOBBY) {
            HobbyStorage.saveTable(context, sqlDate, table);
            GeneralStatsSyncHelper.syncHobbyIntoGeneralStats(table, genTable);
        } else if (section == DailyStatSection.GAMING) {
            GamingStorage.saveTable(context, sqlDate, table);
            GeneralStatsSyncHelper.syncGamingIntoGeneralStats(table, genTable);
        } else {
            LearningExcelStorage.saveTable(context, sqlDate, table);
            GeneralStatsSyncHelper.syncLearningIntoGeneralStats(table, genTable);
        }
        GeneralStatsStorage.saveTable(context, sqlDate, genTable);

        DailyStatsAzureSync.pushSectionDebounced(context, sqlDate, section, table);
        DailyStatsAzureSync.pushSectionDebounced(context, sqlDate, DailyStatSection.GENERAL_STATS, genTable);
        DailyStatsAzureSync.flushPending(context);

        if (matchedSub != null && !matchedSub.getName().trim().isEmpty()) {
            return section.getDisplayName() + " > " + matchedSub.getName();
        }
        return section.getDisplayName();
    }

    private static LearningMetric findMetricById(LearningExcelTable table, String metricId) {
        if (table == null || metricId == null || metricId.trim().isEmpty()) return null;
        for (LearningCategory cat : table.getCategories()) {
            for (LearningSubcategory sub : cat.getSubcategories()) {
                for (LearningActivityRow act : sub.getActivities()) {
                    for (LearningMetric m : act.getMetrics()) {
                        if (metricId.equals(m.getId())) return m;
                    }
                }
            }
        }
        return null;
    }

    private static LearningSubcategory findSubcategoryForMetric(LearningExcelTable table, LearningMetric metric) {
        if (table == null || metric == null) return null;
        for (LearningCategory cat : table.getCategories()) {
            for (LearningSubcategory sub : cat.getSubcategories()) {
                for (LearningActivityRow act : sub.getActivities()) {
                    if (act.getMetrics().contains(metric)) return sub;
                }
            }
        }
        return null;
    }

    private static LearningSubcategory findMatchingSubcategory(
            LearningExcelTable table, String catName, String subNum, String subName) {
        if (table == null) return null;
        for (LearningCategory cat : table.getCategories()) {
            if (catName != null && !catName.trim().isEmpty() && !catName.equalsIgnoreCase(cat.getName())) {
                continue;
            }
            for (LearningSubcategory sub : cat.getSubcategories()) {
                if (subName != null && !subName.trim().isEmpty() && subName.trim().equalsIgnoreCase(sub.getName().trim())) {
                    return sub;
                }
                if (subNum != null && !subNum.trim().isEmpty() && subNum.trim().equalsIgnoreCase(sub.getNumber().trim())) {
                    return sub;
                }
            }
        }
        if (subName != null && !subName.trim().isEmpty()) {
            for (LearningCategory cat : table.getCategories()) {
                for (LearningSubcategory sub : cat.getSubcategories()) {
                    if (subName.trim().equalsIgnoreCase(sub.getName().trim())) return sub;
                }
            }
        }
        return null;
    }

    private static LearningMetric findBestMetricInSubcategory(
            LearningSubcategory sub, String actName, DailyStatSection section) {
        if (sub == null) return null;
        for (LearningActivityRow act : sub.getActivities()) {
            if (actName != null && !actName.trim().isEmpty()
                    && !actName.trim().equalsIgnoreCase(act.getName().trim())) {
                continue;
            }
            for (LearningMetric m : act.getMetrics()) {
                if (section != DailyStatSection.READING_BOOKS && m.getType() == LearningMetric.MetricType.TIME) {
                    return m;
                }
            }
            if (!act.getMetrics().isEmpty()) return act.getMetrics().get(0);
        }
        for (LearningActivityRow act : sub.getActivities()) {
            for (LearningMetric m : act.getMetrics()) {
                if (section != DailyStatSection.READING_BOOKS && m.getType() == LearningMetric.MetricType.TIME) {
                    return m;
                }
            }
        }
        if (!sub.getActivities().isEmpty() && !sub.getActivities().get(0).getMetrics().isEmpty()) {
            return sub.getActivities().get(0).getMetrics().get(0);
        }
        return null;
    }

    // --- AZURE SYNC FOR TIMERS & SCHEMA ---

    public static void ensureSchemaOnce(Context context) {
        if (schemaEnsured) return;
        schemaEnsured = true;
        GetFromSQLDatabase.runAzureQueryAIChat(
                DailyStatsQueryMaker.ensureTimersAndTimestampsSchemaQuery(),
                new AzureDataCallback() {
                    @Override public void onSuccess(ArrayList<RowInTable> resultTable) {}
                    @Override public void onFailure(String errorMessage) {
                        Log.w(TAG, "Schema check notice: " + errorMessage);
                    }
                });
    }

    private static void pushTimerToAzure(Context context, TimerSession session) {
        if (session == null) return;
        String q = DailyStatsQueryMaker.upsertTimerQuery(session);
        GetFromSQLDatabase.runAzureQueryAIChat(q, new AzureDataCallback() {
            @Override public void onSuccess(ArrayList<RowInTable> resultTable) {}
            @Override public void onFailure(String errorMessage) {
                Log.w(TAG, "Push timer failed: " + errorMessage);
            }
        });
    }

    private static void deleteTimerFromAzure(String timerId) {
        if (timerId == null || timerId.trim().isEmpty()) return;
        String q = DailyStatsQueryMaker.deleteTimerQuery(timerId);
        GetFromSQLDatabase.runAzureQueryAIChat(q, new AzureDataCallback() {
            @Override public void onSuccess(ArrayList<RowInTable> resultTable) {}
            @Override public void onFailure(String errorMessage) {
                Log.w(TAG, "Delete timer failed: " + errorMessage);
            }
        });
    }

    private static void recordDeletedTimerId(Context context, String timerId) {
        SharedPreferences prefs = context.getApplicationContext().getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE);
        List<String> list = loadDeletedIds(prefs);
        if (!list.contains(timerId)) {
            list.add(timerId);
            if (list.size() > 50) list.remove(0);
            JSONArray arr = new JSONArray();
            for (String id : list) arr.put(id);
            prefs.edit().putString(KEY_DELETED_IDS_JSON, arr.toString()).apply();
        }
    }

    private static List<String> loadDeletedIds(SharedPreferences prefs) {
        List<String> list = new ArrayList<>();
        String raw = prefs.getString(KEY_DELETED_IDS_JSON, "");
        if (raw != null && !raw.isEmpty()) {
            try {
                JSONArray arr = new JSONArray(raw);
                for (int i = 0; i < arr.length(); i++) list.add(arr.optString(i));
            } catch (Exception ignored) {}
        }
        return list;
    }

    public static void pullTimersFromAzure(Context context, AzureTimersCallback callback) {
        final Context appCtx = context.getApplicationContext();
        String query = DailyStatsQueryMaker.getAllActiveTimersQuery();
        GetFromSQLDatabase.runAzureQueryAIChat(query, new AzureDataCallback() {
            @Override
            public void onSuccess(ArrayList<RowInTable> resultTable) {
                boolean updated = false;
                if (resultTable != null && !resultTable.isEmpty()) {
                    synchronized (TimerManager.class) {
                        ensureLoaded(appCtx);
                        SharedPreferences prefs = appCtx.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE);
                        List<String> deletedIds = loadDeletedIds(prefs);
                        Map<String, TimerSession> localById = new LinkedHashMap<>();
                        for (TimerSession s : cachedTimers) localById.put(s.getId(), s);

                        for (RowInTable row : resultTable) {
                            String id = row.getValue("timer_id");
                            if (id == null || id.trim().isEmpty() || "null".equalsIgnoreCase(id) || deletedIds.contains(id)) {
                                continue;
                            }
                            long cloudTs = parseLongSafe(row.getValue("client_updated_ms"));
                            TimerSession existing = localById.get(id);
                            if (existing == null || cloudTs > existing.getLastUpdatedMs()) {
                                DailyStatSection sec = DailyStatSection.fromId(row.getValue("section_id"));
                                String dayDate = safeStr(row.getValue("day_date"), MyDate.getCurrentDayInSQLFormat());
                                String title = safeStr(row.getValue("title"), sec.getDisplayName());
                                String cat = safeStr(row.getValue("category_name"), "");
                                String subNum = safeStr(row.getValue("item_number"), "");
                                String subName = safeStr(row.getValue("item_name"), "");
                                String actName = safeStr(row.getValue("activity_name"), "");
                                String metricId = safeStr(row.getValue("metric_id"), "");
                                boolean isCountdown = "1".equals(row.getValue("is_countdown")) || "true".equalsIgnoreCase(row.getValue("is_countdown"));
                                long targetMs = parseLongSafe(row.getValue("target_seconds")) * 1000L;
                                long initStart = parseLongSafe(row.getValue("initial_start_ms"));
                                long curStart = parseLongSafe(row.getValue("current_segment_start_ms"));
                                boolean isRunning = "1".equals(row.getValue("is_running")) || "true".equalsIgnoreCase(row.getValue("is_running"));
                                List<TimerSegment> segs = TimerSession.parseSegmentsJson(row.getValue("segments_json"));

                                TimerSession cloudSession = new TimerSession(
                                        id, sec, dayDate, cat, subNum, subName, actName, metricId,
                                        title, isCountdown, targetMs, initStart, curStart, isRunning, segs, cloudTs);

                                if (existing != null) {
                                    int pos = cachedTimers.indexOf(existing);
                                    if (pos >= 0) cachedTimers.set(pos, cloudSession);
                                } else {
                                    cachedTimers.add(cloudSession);
                                }
                                updated = true;
                            }
                        }
                        if (updated) persistLocal(appCtx);
                    }
                }
                if (callback != null) callback.onComplete(updated);
            }

            @Override
            public void onFailure(String errorMessage) {
                Log.w(TAG, "Pull timers failed: " + errorMessage);
                if (callback != null) callback.onComplete(false);
            }
        });
    }

    private static String safeStr(String s, String fallback) {
        if (s == null || "null".equalsIgnoreCase(s.trim())) return fallback;
        return s;
    }

    private static long parseLongSafe(String s) {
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



# ==============================================================================
# 1. NEW CLASSES: TimerCircleView, TimerSettingsActivity, TimersActivity
# ==============================================================================
Write-ProjectFile -RelativePath "main\java\com\lukaszjag\diet_tracker_android\gui\timers\TimerCircleView.java" -Content @'
package com.lukaszjag.diet_tracker_android.gui.timers;

import android.content.Context;
import android.graphics.Canvas;
import android.graphics.Color;
import android.graphics.Paint;
import android.graphics.RectF;
import android.util.AttributeSet;
import android.util.TypedValue;
import android.view.View;

import androidx.annotation.Nullable;

public class TimerCircleView extends View {

    private final Paint trackPaint = new Paint(Paint.ANTI_ALIAS_FLAG);
    private final Paint progressPaint = new Paint(Paint.ANTI_ALIAS_FLAG);
    private final RectF arcRect = new RectF();

    private int ringColor = Color.parseColor("#8AB4F8");
    private int trackColor = Color.parseColor("#33414E");
    private float progress = 1.0f;
    private float strokeWidthPx;

    public TimerCircleView(Context context) {
        super(context);
        init(context);
    }

    public TimerCircleView(Context context, @Nullable AttributeSet attrs) {
        super(context, attrs);
        init(context);
    }

    public TimerCircleView(Context context, @Nullable AttributeSet attrs, int defStyleAttr) {
        super(context, attrs, defStyleAttr);
        init(context);
    }

    private void init(Context context) {
        strokeWidthPx = TypedValue.applyDimension(
                TypedValue.COMPLEX_UNIT_DIP, 5.5f, context.getResources().getDisplayMetrics());
        trackPaint.setStyle(Paint.Style.STROKE);
        trackPaint.setStrokeCap(Paint.Cap.ROUND);
        trackPaint.setStrokeWidth(strokeWidthPx);
        trackPaint.setColor(trackColor);

        progressPaint.setStyle(Paint.Style.STROKE);
        progressPaint.setStrokeCap(Paint.Cap.ROUND);
        progressPaint.setStrokeWidth(strokeWidthPx);
        progressPaint.setColor(ringColor);
    }

    public void setRingColor(int color) {
        this.ringColor = color;
        progressPaint.setColor(color);
        invalidate();
    }

    public void setTrackColor(int color) {
        this.trackColor = color;
        trackPaint.setColor(color);
        invalidate();
    }

    public void setProgress(float progress) {
        float clamped = Math.max(0f, Math.min(1f, progress));
        if (Math.abs(this.progress - clamped) > 0.001f) {
            this.progress = clamped;
            invalidate();
        }
    }

    public void setStrokeWidthDp(float dp) {
        strokeWidthPx = TypedValue.applyDimension(
                TypedValue.COMPLEX_UNIT_DIP, dp, getResources().getDisplayMetrics());
        trackPaint.setStrokeWidth(strokeWidthPx);
        progressPaint.setStrokeWidth(strokeWidthPx);
        invalidate();
    }

    @Override
    protected void onDraw(Canvas canvas) {
        super.onDraw(canvas);
        int w = getWidth() - getPaddingLeft() - getPaddingRight();
        int h = getHeight() - getPaddingTop() - getPaddingBottom();
        float size = Math.min(w, h) - strokeWidthPx;
        if (size <= 4f) return;

        float cx = getPaddingLeft() + w / 2f;
        float cy = getPaddingTop() + h / 2f;
        float half = size / 2f;
        arcRect.set(cx - half, cy - half, cx + half, cy + half);

        canvas.drawArc(arcRect, -85f, 350f, false, trackPaint);
        if (progress > 0f) {
            canvas.drawArc(arcRect, -85f, 350f * progress, false, progressPaint);
        }
    }
}
'@

Write-ProjectFile -RelativePath "main\java\com\lukaszjag\diet_tracker_android\gui\settings\TimerSettingsActivity.java" -Content @'
package com.lukaszjag.diet_tracker_android.gui.settings;

import android.graphics.Color;
import android.graphics.drawable.GradientDrawable;
import android.os.Bundle;
import android.text.Editable;
import android.text.TextWatcher;
import android.view.LayoutInflater;
import android.view.View;
import android.widget.Button;
import android.widget.EditText;
import android.widget.LinearLayout;
import android.widget.TextView;
import android.widget.Toast;

import androidx.annotation.Nullable;
import androidx.appcompat.app.AlertDialog;
import androidx.appcompat.app.AppCompatActivity;

import com.lukaszjag.diet_tracker_android.R;
import com.lukaszjag.diet_tracker_android.tools.settings.AppColorConfig;
import com.lukaszjag.diet_tracker_android.tools.settings.AppSettings;
import com.lukaszjag.diet_tracker_android.tools.theme.ThemeHelper;
import com.lukaszjag.diet_tracker_android.tools.widget.ColorHueBarView;
import com.lukaszjag.diet_tracker_android.tools.widget.ColorSatValView;

import java.util.Arrays;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

public class TimerSettingsActivity extends AppCompatActivity {

    private static final List<String> TIMER_KEYS = Arrays.asList(
            AppColorConfig.KEY_TIMER_COLOR_LEARNING,
            AppColorConfig.KEY_TIMER_COLOR_READING,
            AppColorConfig.KEY_TIMER_COLOR_HOBBY,
            AppColorConfig.KEY_TIMER_COLOR_GAMING
    );

    private LinearLayout container;
    private final Map<String, Integer> pendingColors = new LinkedHashMap<>();
    private final Map<String, View> swatchViews = new LinkedHashMap<>();
    private final Map<String, TextView> hexTextViews = new LinkedHashMap<>();

    @Override
    protected void onCreate(@Nullable Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
        setContentView(R.layout.activity_timer_settings);

        container = findViewById(R.id.llTimerColorsContainer);
        loadFromSettings();
        buildRows();
        setupButtons();
        ThemeHelper.applySettingsScreenTheme(this);

        AppSettings.syncFromAzure(this, success -> runOnUiThread(() -> {
            if (success) {
                loadFromSettings();
                refreshSwatches();
                ThemeHelper.applySettingsScreenTheme(TimerSettingsActivity.this);
            }
        }));
    }

    @Override
    protected void onResume() {
        super.onResume();
        ThemeHelper.applySettingsScreenTheme(this);
    }

    private void loadFromSettings() {
        pendingColors.clear();
        for (String key : TIMER_KEYS) {
            pendingColors.put(key, AppSettings.getAppColorByKey(this, key));
        }
    }

    private void buildRows() {
        container.removeAllViews();
        swatchViews.clear();
        hexTextViews.clear();

        int cardBg = AppSettings.getAppColorByKey(this, AppColorConfig.KEY_CARD_BG);
        LayoutInflater inflater = LayoutInflater.from(this);

        for (String key : TIMER_KEYS) {
            AppColorConfig.ColorSpec spec = AppColorConfig.findByKey(key);
            if (spec == null) continue;

            View row = inflater.inflate(R.layout.item_app_color_setting, container, false);
            row.setBackgroundColor(cardBg);
            LinearLayout.LayoutParams lp = new LinearLayout.LayoutParams(
                    LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT);
            lp.bottomMargin = Math.round(8 * getResources().getDisplayMetrics().density);
            int pad = Math.round(10 * getResources().getDisplayMetrics().density);
            row.setPadding(pad, pad, pad, pad);
            row.setLayoutParams(lp);

            View swatch = row.findViewById(R.id.viewColorSwatch);
            TextView tvLabel = row.findViewById(R.id.tvColorLabel);
            TextView tvDefault = row.findViewById(R.id.tvColorDefault);
            TextView tvHex = row.findViewById(R.id.tvColorHex);
            Button btnPick = row.findViewById(R.id.btnPickColor);
            Button btnReset = row.findViewById(R.id.btnResetSingleColor);

            int defColor = AppColorConfig.getDefaultColor(this, spec);
            Integer cur = pendingColors.get(key);
            int currentColor = cur != null ? cur : defColor;

            tvLabel.setText(spec.label);
            tvDefault.setText("Default: " + AppSettings.colorToHex(defColor));
            tvHex.setText(AppSettings.colorToHex(currentColor));
            applySwatchBackground(swatch, currentColor);

            swatchViews.put(key, swatch);
            hexTextViews.put(key, tvHex);

            View.OnClickListener openPicker = v -> showColorPickerDialog(spec);
            swatch.setOnClickListener(openPicker);
            btnPick.setOnClickListener(openPicker);
            btnReset.setOnClickListener(v -> {
                int def = AppColorConfig.getDefaultColor(TimerSettingsActivity.this, spec);
                pendingColors.put(key, def);
                updateSingleRow(key, def);
            });

            container.addView(row);
        }
    }

    private void updateSingleRow(String key, int color) {
        View swatch = swatchViews.get(key);
        if (swatch != null) applySwatchBackground(swatch, color);
        TextView tvHex = hexTextViews.get(key);
        if (tvHex != null) tvHex.setText(AppSettings.colorToHex(color));
    }

    private void refreshSwatches() {
        for (String key : TIMER_KEYS) {
            Integer c = pendingColors.get(key);
            if (c != null) updateSingleRow(key, c);
        }
    }

    private void setupButtons() {
        findViewById(R.id.btnResetAllTimerColors).setOnClickListener(v -> {
            for (String key : TIMER_KEYS) {
                AppColorConfig.ColorSpec spec = AppColorConfig.findByKey(key);
                if (spec != null) {
                    pendingColors.put(key, AppColorConfig.getDefaultColor(this, spec));
                }
            }
            refreshSwatches();
            AppSettings.saveAllAppColorsWithSync(this, pendingColors, success -> runOnUiThread(() -> {
                String msg = success ? "Timer colors reset & synced!" : "Reset locally (Azure sync failed)";
                Toast.makeText(TimerSettingsActivity.this, msg, Toast.LENGTH_SHORT).show();
            }));
        });

        findViewById(R.id.btnSaveTimerColors).setOnClickListener(v -> {
            AppSettings.saveAllAppColorsWithSync(this, pendingColors, success -> runOnUiThread(() -> {
                String msg = success ? "Timer colors saved & synced to Azure SQL!" : "Saved locally (Azure sync failed)";
                Toast.makeText(TimerSettingsActivity.this, msg, Toast.LENGTH_SHORT).show();
            }));
            finish();
        });
    }

    private void showColorPickerDialog(AppColorConfig.ColorSpec spec) {
        View dialogView = getLayoutInflater().inflate(R.layout.dialog_color_picker, null);

        TextView tvTitle = dialogView.findViewById(R.id.cpTitle);
        ColorSatValView satValPicker = dialogView.findViewById(R.id.cpSatValPicker);
        ColorHueBarView huePicker = dialogView.findViewById(R.id.cpHuePicker);
        View colorPreview = dialogView.findViewById(R.id.cpColorPreview);
        EditText etHex = dialogView.findViewById(R.id.cpEtHex);

        int cardBg = AppSettings.getAppColorByKey(this, AppColorConfig.KEY_CARD_BG);
        int primaryText = AppSettings.getAppColorByKey(this, AppColorConfig.KEY_PRIMARY_TEXT);
        int secondaryText = AppSettings.getAppColorByKey(this, AppColorConfig.KEY_SECONDARY_TEXT);
        int accent = AppSettings.getAppColorByKey(this, AppColorConfig.KEY_ACCENT);
        dialogView.setBackgroundColor(cardBg);
        tvTitle.setTextColor(primaryText);
        ThemeHelper.applyEditTextColors(etHex, primaryText, secondaryText, accent);
        tvTitle.setText(spec.label);

        final float[] hsv = new float[3];
        final boolean[] updating = {false};

        Runnable updateViews = () -> {
            int color = Color.HSVToColor(hsv);
            applySwatchBackground(colorPreview, color);
            updating[0] = true;
            etHex.setText(String.format("%06X", (0xFFFFFF & color)));
            updating[0] = false;
        };

        Integer cur = pendingColors.get(spec.key);
        int initialColor = (cur != null) ? cur : AppColorConfig.getDefaultColor(this, spec);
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
                        applySwatchBackground(colorPreview, parsed);
                    } catch (Exception ignored) {}
                }
            }
            @Override public void afterTextChanged(Editable s) {}
        });

        View.OnClickListener presetClick = v -> {
            int presetColor = AppColorConfig.getDefaultColor(TimerSettingsActivity.this, spec);
            int id = v.getId();
            if (id == R.id.cpPresetBlue) presetColor = Color.parseColor("#2196F3");
            else if (id == R.id.cpPresetGreen) presetColor = Color.parseColor("#4CAF50");
            else if (id == R.id.cpPresetYellow) presetColor = Color.parseColor("#FBC02D");
            else if (id == R.id.cpPresetOrange) presetColor = Color.parseColor("#FF9800");
            else if (id == R.id.cpPresetPurple) presetColor = Color.parseColor("#9C27B0");
            else if (id == R.id.cpPresetRed) presetColor = Color.parseColor("#F44336");

            Color.colorToHSV(presetColor, hsv);
            huePicker.setHue(hsv[0]);
            satValPicker.setHue(hsv[0]);
            satValPicker.setSatVal(hsv[1], hsv[2]);
            updateViews.run();
        };

        dialogView.findViewById(R.id.cpPresetDefault).setOnClickListener(presetClick);
        dialogView.findViewById(R.id.cpPresetBlue).setOnClickListener(presetClick);
        dialogView.findViewById(R.id.cpPresetGreen).setOnClickListener(presetClick);
        dialogView.findViewById(R.id.cpPresetYellow).setOnClickListener(presetClick);
        dialogView.findViewById(R.id.cpPresetOrange).setOnClickListener(presetClick);
        dialogView.findViewById(R.id.cpPresetPurple).setOnClickListener(presetClick);
        dialogView.findViewById(R.id.cpPresetRed).setOnClickListener(presetClick);

        AlertDialog dialog = new AlertDialog.Builder(this)
                .setView(dialogView)
                .setPositiveButton("Apply", (d, w) -> {
                    int chosen = Color.HSVToColor(hsv);
                    pendingColors.put(spec.key, chosen);
                    updateSingleRow(spec.key, chosen);
                })
                .setNegativeButton("Cancel", null)
                .create();
        dialog.show();
        ThemeHelper.styleAlertDialog(dialog);
    }

    private void applySwatchBackground(View view, int color) {
        GradientDrawable drawable = new GradientDrawable();
        drawable.setColor(color);
        drawable.setStroke(2, Color.parseColor("#9E9E9E"));
        view.setBackground(drawable);
    }
}
'@

Write-ProjectFile -RelativePath "main\java\com\lukaszjag\diet_tracker_android\gui\timers\TimersActivity.java" -Content @'
package com.lukaszjag.diet_tracker_android.gui.timers;

import android.content.Intent;
import android.graphics.Color;
import android.graphics.Typeface;
import android.graphics.drawable.GradientDrawable;
import android.os.Bundle;
import android.os.Handler;
import android.os.Looper;
import android.util.TypedValue;
import android.view.Gravity;
import android.view.LayoutInflater;
import android.view.View;
import android.widget.AdapterView;
import android.widget.ArrayAdapter;
import android.widget.Button;
import android.widget.EditText;
import android.widget.FrameLayout;
import android.widget.LinearLayout;
import android.widget.PopupMenu;
import android.widget.ScrollView;
import android.widget.Spinner;
import android.widget.TextView;
import android.widget.Toast;

import androidx.annotation.NonNull;
import androidx.annotation.Nullable;
import androidx.appcompat.app.AlertDialog;
import androidx.appcompat.app.AppCompatActivity;
import androidx.core.graphics.ColorUtils;

import com.lukaszjag.diet_tracker_android.R;
import com.lukaszjag.diet_tracker_android.gui.settings.TimerSettingsActivity;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.DailyStatSection;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.DailyStatsStorage;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.StatsDurationParser;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.TimeStampInterval;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.gaming.GamingStorage;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.hobby.HobbyStorage;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.learning.LearningActivityRow;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.learning.LearningCategory;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.learning.LearningExcelStorage;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.learning.LearningExcelTable;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.learning.LearningMetric;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.learning.LearningSubcategory;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.reading.ReadingBooksStorage;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.timer.TimerManager;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.timer.TimerSession;
import com.lukaszjag.diet_tracker_android.tools.date_tools.MyDate;
import com.lukaszjag.diet_tracker_android.tools.settings.AppColorConfig;
import com.lukaszjag.diet_tracker_android.tools.settings.AppSettings;
import com.lukaszjag.diet_tracker_android.tools.theme.ThemeHelper;

import java.util.ArrayList;
import java.util.Arrays;
import java.util.List;
import java.util.Locale;

public class TimersActivity extends AppCompatActivity {

    public static final String EXTRA_FOCUS_TIMER_ID = "extra_focus_timer_id";
    public static final String EXTRA_OPEN_START_DIALOG = "extra_open_start_dialog";
    public static final String EXTRA_PRESET_SECTION_ID = "extra_preset_section_id";
    public static final String EXTRA_PRESET_DATE = "extra_preset_date";

    private static final List<DailyStatSection> TIMER_SECTIONS = Arrays.asList(
            DailyStatSection.LEARNING,
            DailyStatSection.READING_BOOKS,
            DailyStatSection.HOBBY,
            DailyStatSection.GAMING
    );

    private View timersRoot;
    private View timersToolbar;
    private Button btnBack;
    private TextView tvTitle;
    private Button btnToggleView;
    private Button btnAdd;
    private Button btnMenu;

    private View llEmptyState;
    private Button btnEmptyLearning;
    private Button btnEmptyReading;
    private Button btnEmptyHobby;
    private Button btnEmptyGaming;

    private View flSplitWrapper;
    private LinearLayout llSplitFixed;
    private ScrollView svSplitScroll;
    private LinearLayout llSplitScrollContent;

    private View llTabsContainer;
    private LinearLayout llTimerTabsBar;
    private LinearLayout llFullTimerCard;
    private TextView tvFullSectionBadge;
    private TextView tvFullDate;
    private TextView tvFullTitle;
    private TextView tvFullStartStamp;
    private TextView tvFullMode;
    private TimerCircleView fullCircleView;
    private TextView tvFullClock;
    private Button btnFullPausePlay;
    private Button btnFullPlusOne;
    private Button btnFullReset;
    private Button btnFullStopSave;
    private Button btnFullDiscard;
    private TextView tvFullTotalSum;
    private LinearLayout llFullSegmentsList;

    private final List<TimerSession> activeTimers = new ArrayList<>();
    private final List<SplitCardBinding> splitBindings = new ArrayList<>();
    private String selectedTabTimerId = null;
    private boolean tabFullViewMode = false;

    private final Handler tickHandler = new Handler(Looper.getMainLooper());
    private final Runnable tickRunnable = new Runnable() {
        @Override
        public void run() {
            updateLiveClocksOnly();
            tickHandler.postDelayed(this, 250L);
        }
    };

    private static class SplitCardBinding {
        final String timerId;
        final TimerCircleView circleView;
        final TextView tvClock;
        final Button btnPausePlay;
        final TextView tvStartStamp;
        final TextView tvSegmentsMini;

        SplitCardBinding(String timerId, TimerCircleView circleView, TextView tvClock,
                         Button btnPausePlay, TextView tvStartStamp, TextView tvSegmentsMini) {
            this.timerId = timerId;
            this.circleView = circleView;
            this.tvClock = tvClock;
            this.btnPausePlay = btnPausePlay;
            this.tvStartStamp = tvStartStamp;
            this.tvSegmentsMini = tvSegmentsMini;
        }
    }

    private static class TimerTargetOption {
        final DailyStatSection section;
        final String categoryName;
        final String subNumber;
        final String subName;
        final String activityName;
        final String metricId;
        final String displayLabel;
        final int targetMinutes;
        final boolean customNew;

        TimerTargetOption(DailyStatSection section, String categoryName, String subNumber,
                          String subName, String activityName, String metricId,
                          String displayLabel, int targetMinutes, boolean customNew) {
            this.section = section;
            this.categoryName = categoryName;
            this.subNumber = subNumber;
            this.subName = subName;
            this.activityName = activityName;
            this.metricId = metricId;
            this.displayLabel = displayLabel;
            this.targetMinutes = targetMinutes;
            this.customNew = customNew;
        }

        @NonNull
        @Override
        public String toString() {
            return displayLabel;
        }
    }

    @Override
    protected void onCreate(@Nullable Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
        setContentView(R.layout.activity_timers);

        tabFullViewMode = TimerManager.isTabFullView(this);
        initViews();
        setupListeners();
        handleIntentExtras(getIntent());
        TimerManager.ensureSchemaOnce(this);
        TimerManager.pullTimersFromAzure(this, updated -> runOnUiThread(() -> {
            if (updated) rebuildUi();
        }));
        rebuildUi();
    }

    @Override
    protected void onResume() {
        super.onResume();
        rebuildUi();
        tickHandler.removeCallbacks(tickRunnable);
        tickHandler.post(tickRunnable);
    }

    @Override
    protected void onPause() {
        super.onPause();
        tickHandler.removeCallbacks(tickRunnable);
    }

    private void initViews() {
        timersRoot = findViewById(R.id.timersRoot);
        timersToolbar = findViewById(R.id.timersToolbar);
        btnBack = findViewById(R.id.btnTimersBack);
        tvTitle = findViewById(R.id.tvTimersTitle);
        btnToggleView = findViewById(R.id.btnToggleTimerView);
        btnAdd = findViewById(R.id.btnTimersAdd);
        btnMenu = findViewById(R.id.btnTimersMenu);

        llEmptyState = findViewById(R.id.llTimersEmptyState);
        btnEmptyLearning = findViewById(R.id.btnEmptyQuickLearning);
        btnEmptyReading = findViewById(R.id.btnEmptyQuickReading);
        btnEmptyHobby = findViewById(R.id.btnEmptyQuickHobby);
        btnEmptyGaming = findViewById(R.id.btnEmptyQuickGaming);

        flSplitWrapper = findViewById(R.id.flTimersSplitWrapper);
        llSplitFixed = findViewById(R.id.llTimersSplitFixed);
        svSplitScroll = findViewById(R.id.svTimersSplitScroll);
        llSplitScrollContent = findViewById(R.id.llTimersSplitScrollContent);

        llTabsContainer = findViewById(R.id.llTimersTabsContainer);
        llTimerTabsBar = findViewById(R.id.llTimerTabsBar);
        llFullTimerCard = findViewById(R.id.llFullTimerCard);
        tvFullSectionBadge = findViewById(R.id.tvFullTimerSectionBadge);
        tvFullDate = findViewById(R.id.tvFullTimerDate);
        tvFullTitle = findViewById(R.id.tvFullTimerTitle);
        tvFullStartStamp = findViewById(R.id.tvFullTimerStartStamp);
        tvFullMode = findViewById(R.id.tvFullTimerMode);
        fullCircleView = findViewById(R.id.fullTimerCircleView);
        tvFullClock = findViewById(R.id.tvFullTimerClock);
        btnFullPausePlay = findViewById(R.id.btnFullTimerPausePlay);
        btnFullPlusOne = findViewById(R.id.btnFullTimerPlusOne);
        btnFullReset = findViewById(R.id.btnFullTimerReset);
        btnFullStopSave = findViewById(R.id.btnFullTimerStopSave);
        btnFullDiscard = findViewById(R.id.btnFullTimerDiscard);
        tvFullTotalSum = findViewById(R.id.tvFullTimerTotalSum);
        llFullSegmentsList = findViewById(R.id.llFullTimerSegmentsList);
    }

    private void handleIntentExtras(Intent intent) {
        if (intent == null) return;
        String focusId = intent.getStringExtra(EXTRA_FOCUS_TIMER_ID);
        if (focusId != null && !focusId.trim().isEmpty()) {
            selectedTabTimerId = focusId.trim();
        }
        if (intent.getBooleanExtra(EXTRA_OPEN_START_DIALOG, false)) {
            String secId = intent.getStringExtra(EXTRA_PRESET_SECTION_ID);
            String date = intent.getStringExtra(EXTRA_PRESET_DATE);
            DailyStatSection sec = DailyStatSection.fromId(secId);
            if (sec == DailyStatSection.GENERAL_STATS) sec = DailyStatSection.LEARNING;
            DailyStatSection finalSec = sec;
            timersRoot.post(() -> showStartNewTimerDialog(finalSec, date));
        }
    }

    private void setupListeners() {
        btnBack.setOnClickListener(v -> finish());
        btnAdd.setOnClickListener(v -> showStartNewTimerDialog(DailyStatSection.LEARNING, null));
        btnToggleView.setOnClickListener(v -> {
            tabFullViewMode = !tabFullViewMode;
            TimerManager.setTabFullView(this, tabFullViewMode);
            rebuildUi();
        });
        btnMenu.setOnClickListener(this::showToolbarMenu);

        btnEmptyLearning.setOnClickListener(v -> showStartNewTimerDialog(DailyStatSection.LEARNING, null));
        btnEmptyReading.setOnClickListener(v -> showStartNewTimerDialog(DailyStatSection.READING_BOOKS, null));
        btnEmptyHobby.setOnClickListener(v -> showStartNewTimerDialog(DailyStatSection.HOBBY, null));
        btnEmptyGaming.setOnClickListener(v -> showStartNewTimerDialog(DailyStatSection.GAMING, null));
    }

    private void showToolbarMenu(View anchor) {
        PopupMenu menu = new PopupMenu(this, anchor);
        menu.getMenu().add(0, 1, 0, "Timer Section Colors");
        menu.getMenu().add(0, 2, 1, "Pause All Timers");
        menu.getMenu().add(0, 3, 2, "Resume All Timers");
        menu.getMenu().add(0, 4, 3, "Sync Timers from Azure");
        menu.setOnMenuItemClickListener(item -> {
            if (item.getItemId() == 1) {
                startActivity(new Intent(this, TimerSettingsActivity.class));
                return true;
            } else if (item.getItemId() == 2) {
                TimerManager.pauseAll(this);
                rebuildUi();
                return true;
            } else if (item.getItemId() == 3) {
                TimerManager.resumeAll(this);
                rebuildUi();
                return true;
            } else if (item.getItemId() == 4) {
                TimerManager.pullTimersFromAzure(this, updated -> runOnUiThread(() -> {
                    rebuildUi();
                    Toast.makeText(this, updated ? "Updated from Azure" : "Up to date", Toast.LENGTH_SHORT).show();
                }));
                return true;
            }
            return false;
        });
        menu.show();
    }

    private boolean isDarkThemeMode() {
        return DailyStatsStorage.getUiStyleMode(this) != DailyStatsStorage.STYLE_APP_THEME;
    }

    private void styleToolbarAndButtons() {
        boolean dark = isDarkThemeMode();
        int rootBg = dark ? Color.parseColor("#12161B") : AppSettings.getAppColorByKey(this, AppColorConfig.KEY_SCREEN_BG);
        int barBg = dark ? Color.parseColor("#1C2229") : AppSettings.getAppColorByKey(this, AppColorConfig.KEY_HEADER_BG);
        int barText = dark ? Color.WHITE : AppSettings.getAppColorByKey(this, AppColorConfig.KEY_HEADER_TEXT);
        int btnBg = dark ? Color.parseColor("#2A333D") : AppSettings.getButtonColor(this);
        int btnText = dark ? Color.WHITE : getContrastText(btnBg);

        timersRoot.setBackgroundColor(rootBg);
        timersToolbar.setBackgroundColor(barBg);
        tvTitle.setTextColor(barText);
        stylePillButton(btnBack, barBg, barText, 8f);
        stylePillButton(btnMenu, barBg, barText, 8f);
        stylePillButton(btnToggleView, btnBg, btnText, 10f);
        stylePillButton(btnAdd, AppSettings.getAppColorByKey(this, AppColorConfig.KEY_ACCENT), Color.WHITE, 10f);

        btnToggleView.setText(tabFullViewMode ? "Split View" : "Tabs View");

        styleEmptyQuickButton(btnEmptyLearning, DailyStatSection.LEARNING);
        styleEmptyQuickButton(btnEmptyReading, DailyStatSection.READING_BOOKS);
        styleEmptyQuickButton(btnEmptyHobby, DailyStatSection.HOBBY);
        styleEmptyQuickButton(btnEmptyGaming, DailyStatSection.GAMING);
    }

    private void styleEmptyQuickButton(Button btn, DailyStatSection section) {
        int col = TimerManager.getSectionTimerColor(this, section);
        stylePillButton(btn, col, getContrastText(col), 12f);
    }

    private void rebuildUi() {
        activeTimers.clear();
        activeTimers.addAll(TimerManager.getTimers(this));
        tvTitle.setText(activeTimers.isEmpty() ? "Timers" : "Timers (" + activeTimers.size() + ")");
        styleToolbarAndButtons();

        if (activeTimers.isEmpty()) {
            llEmptyState.setVisibility(View.VISIBLE);
            flSplitWrapper.setVisibility(View.GONE);
            llTabsContainer.setVisibility(View.GONE);
            selectedTabTimerId = null;
            return;
        }

        llEmptyState.setVisibility(View.GONE);

        if (tabFullViewMode) {
            flSplitWrapper.setVisibility(View.GONE);
            llTabsContainer.setVisibility(View.VISIBLE);
            ensureValidTabSelection();
            renderTabsFullView();
        } else {
            llTabsContainer.setVisibility(View.GONE);
            flSplitWrapper.setVisibility(View.VISIBLE);
            renderSplitView();
        }
        updateLiveClocksOnly();
    }

    private void ensureValidTabSelection() {
        if (selectedTabTimerId != null) {
            for (TimerSession s : activeTimers) {
                if (s.getId().equals(selectedTabTimerId)) return;
            }
        }
        selectedTabTimerId = activeTimers.get(0).getId();
    }

    private void renderSplitView() {
        splitBindings.clear();
        llSplitFixed.removeAllViews();
        llSplitScrollContent.removeAllViews();

        int count = activeTimers.size();
        boolean useFixedFit = (count <= 6);
        llSplitFixed.setVisibility(useFixedFit ? View.VISIBLE : View.GONE);
        svSplitScroll.setVisibility(useFixedFit ? View.GONE : View.VISIBLE);

        LinearLayout targetContainer = useFixedFit ? llSplitFixed : llSplitScrollContent;
        int cols = (count <= 2) ? 1 : 2;
        int rows = (int) Math.ceil(count / (double) cols);

        LayoutInflater inflater = LayoutInflater.from(this);
        long now = System.currentTimeMillis();
        boolean dark = isDarkThemeMode();

        int cardBg = dark ? Color.parseColor("#1C2229") : AppSettings.getAppColorByKey(this, AppColorConfig.KEY_CARD_BG);
        int textPrimary = dark ? Color.parseColor("#FFFFFF") : AppSettings.getAppColorByKey(this, AppColorConfig.KEY_PRIMARY_TEXT);
        int textMuted = dark ? Color.parseColor("#9AA4AE") : AppSettings.getAppColorByKey(this, AppColorConfig.KEY_SECONDARY_TEXT);
        int controlBg = dark ? Color.parseColor("#2B333C") : ColorUtils.blendARGB(cardBg, Color.BLACK, 0.08f);
        int trackCol = dark ? Color.parseColor("#2F3842") : ColorUtils.blendARGB(cardBg, Color.BLACK, 0.14f);

        for (int r = 0; r < rows; r++) {
            LinearLayout rowLayout = new LinearLayout(this);
            rowLayout.setOrientation(LinearLayout.HORIZONTAL);
            if (useFixedFit) {
                rowLayout.setLayoutParams(new LinearLayout.LayoutParams(
                        LinearLayout.LayoutParams.MATCH_PARENT, 0, 1f));
            } else {
                rowLayout.setLayoutParams(new LinearLayout.LayoutParams(
                        LinearLayout.LayoutParams.MATCH_PARENT, dpToPx(245)));
            }

            for (int c = 0; c < cols; c++) {
                int idx = r * cols + c;
                if (idx >= count) {
                    View spacer = new View(this);
                    spacer.setLayoutParams(new LinearLayout.LayoutParams(
                            0, LinearLayout.LayoutParams.MATCH_PARENT, 1f));
                    rowLayout.addView(spacer);
                    continue;
                }

                TimerSession session = activeTimers.get(idx);
                View card = inflater.inflate(R.layout.item_timer_card, rowLayout, false);
                card.setLayoutParams(new LinearLayout.LayoutParams(
                        0, LinearLayout.LayoutParams.MATCH_PARENT, 1f));
                int marginPx = dpToPx(3);
                ((LinearLayout.LayoutParams) card.getLayoutParams()).setMargins(marginPx, marginPx, marginPx, marginPx);

                int secColor = TimerManager.getSectionTimerColor(this, session.getSection());
                GradientDrawable bg = new GradientDrawable();
                bg.setCornerRadius(dpToPx(14));
                bg.setColor(cardBg);
                bg.setStroke(dpToPx(2), secColor);
                card.setBackground(bg);

                TextView tvBadge = card.findViewById(R.id.tvCardSectionBadge);
                TextView tvCardTitle = card.findViewById(R.id.tvCardTitle);
                Button btnDiscard = card.findViewById(R.id.btnCardDiscard);
                TextView tvStartStamp = card.findViewById(R.id.tvCardStartStamp);
                TextView tvSegMini = card.findViewById(R.id.tvCardSegmentsMini);
                TimerCircleView circleView = card.findViewById(R.id.cardCircleView);
                TextView tvClock = card.findViewById(R.id.tvCardClock);
                Button btnPausePlay = card.findViewById(R.id.btnCardPausePlay);
                Button btnPlusOne = card.findViewById(R.id.btnCardPlusOne);
                Button btnReset = card.findViewById(R.id.btnCardReset);
                Button btnStopSave = card.findViewById(R.id.btnCardStopSave);

                tvBadge.setText(session.getSection().getDisplayName());
                GradientDrawable badgeGd = new GradientDrawable();
                badgeGd.setColor(secColor);
                badgeGd.setCornerRadius(dpToPx(6));
                tvBadge.setBackground(badgeGd);
                tvBadge.setTextColor(getContrastText(secColor));

                tvCardTitle.setText(session.getTitle());
                tvCardTitle.setTextColor(textPrimary);

                tvStartStamp.setTextColor(secColor);
                tvSegMini.setTextColor(textMuted);

                circleView.setRingColor(secColor);
                circleView.setTrackColor(trackCol);
                circleView.setStrokeWidthDp(count <= 2 ? 7f : (count <= 4 ? 5f : 4f));

                tvClock.setTextColor(textPrimary);
                tvClock.setTextSize(TypedValue.COMPLEX_UNIT_SP, count == 1 ? 34f : (count == 2 ? 26f : (count <= 4 ? 20f : 16f)));

                stylePillButton(btnDiscard, Color.TRANSPARENT, textMuted, 6f);
                stylePillButton(btnPausePlay, Color.TRANSPARENT, textPrimary, 10f);
                stylePillButton(btnPlusOne, controlBg, textPrimary, 12f);
                stylePillButton(btnReset, controlBg, textPrimary, 12f);
                stylePillButton(btnStopSave, secColor, getContrastText(secColor), 12f);

                // Tap card title/ring header to inspect in full tab view
                tvCardTitle.setOnClickListener(v -> {
                    selectedTabTimerId = session.getId();
                    tabFullViewMode = true;
                    TimerManager.setTabFullView(this, true);
                    rebuildUi();
                });

                btnPausePlay.setOnClickListener(v -> {
                    TimerManager.togglePauseResume(this, session.getId());
                    rebuildUi();
                });
                btnPlusOne.setOnClickListener(v -> {
                    TimerManager.addOneMinute(this, session.getId());
                    rebuildUi();
                });
                btnReset.setOnClickListener(v -> confirmResetTimer(session));
                btnDiscard.setOnClickListener(v -> confirmDiscardTimer(session));
                btnStopSave.setOnClickListener(v -> showStopAndSaveDialog(session));

                splitBindings.add(new SplitCardBinding(
                        session.getId(), circleView, tvClock, btnPausePlay, tvStartStamp, tvSegMini));
                rowLayout.addView(card);
            }
            targetContainer.addView(rowLayout);
        }
    }

    private void renderTabsFullView() {
        llTimerTabsBar.removeAllViews();
        TimerSession selected = null;
        for (TimerSession s : activeTimers) {
            if (s.getId().equals(selectedTabTimerId)) {
                selected = s;
                break;
            }
        }
        if (selected == null) selected = activeTimers.get(0);

        boolean dark = isDarkThemeMode();
        int cardBg = dark ? Color.parseColor("#1C2229") : AppSettings.getAppColorByKey(this, AppColorConfig.KEY_CARD_BG);
        int textPrimary = dark ? Color.WHITE : AppSettings.getAppColorByKey(this, AppColorConfig.KEY_PRIMARY_TEXT);
        int textMuted = dark ? Color.parseColor("#9AA4AE") : AppSettings.getAppColorByKey(this, AppColorConfig.KEY_SECONDARY_TEXT);
        int controlBg = dark ? Color.parseColor("#2B333C") : ColorUtils.blendARGB(cardBg, Color.BLACK, 0.08f);
        int trackCol = dark ? Color.parseColor("#2F3842") : ColorUtils.blendARGB(cardBg, Color.BLACK, 0.14f);

        long now = System.currentTimeMillis();
        for (TimerSession s : activeTimers) {
            boolean isActiveTab = s.getId().equals(selected.getId());
            int secCol = TimerManager.getSectionTimerColor(this, s.getSection());

            Button tabBtn = new Button(this);
            tabBtn.setAllCaps(false);
            tabBtn.setTextSize(TypedValue.COMPLEX_UNIT_SP, 11.5f);
            tabBtn.setMinHeight(0);
            tabBtn.setMinimumHeight(0);
            tabBtn.setMinWidth(0);
            tabBtn.setMinimumWidth(0);
            tabBtn.setPadding(dpToPx(12), dpToPx(6), dpToPx(12), dpToPx(6));

            String shortTitle = s.getTitle();
            if (shortTitle.length() > 16) shortTitle = shortTitle.substring(0, 14) + "..";
            tabBtn.setText((s.isRunning() ? "\u25B6 " : "|| ") + shortTitle);

            GradientDrawable gd = new GradientDrawable();
            gd.setCornerRadius(dpToPx(14));
            if (isActiveTab) {
                gd.setColor(secCol);
                tabBtn.setTextColor(getContrastText(secCol));
                tabBtn.setTypeface(null, Typeface.BOLD);
            } else {
                gd.setColor(controlBg);
                gd.setStroke(dpToPx(1), secCol);
                tabBtn.setTextColor(textPrimary);
                tabBtn.setTypeface(null, Typeface.NORMAL);
            }
            tabBtn.setBackground(gd);

            LinearLayout.LayoutParams lp = new LinearLayout.LayoutParams(
                    LinearLayout.LayoutParams.WRAP_CONTENT, LinearLayout.LayoutParams.WRAP_CONTENT);
            lp.setMargins(0, 0, dpToPx(6), 0);
            tabBtn.setLayoutParams(lp);
            tabBtn.setOnClickListener(v -> {
                selectedTabTimerId = s.getId();
                renderTabsFullView();
                updateLiveClocksOnly();
            });
            llTimerTabsBar.addView(tabBtn);
        }

        final TimerSession active = selected;
        int secColor = TimerManager.getSectionTimerColor(this, active.getSection());

        GradientDrawable fullBg = new GradientDrawable();
        fullBg.setCornerRadius(dpToPx(16));
        fullBg.setColor(cardBg);
        fullBg.setStroke(dpToPx(2), secColor);
        llFullTimerCard.setBackground(fullBg);

        tvFullSectionBadge.setText(active.getSection().getDisplayName());
        GradientDrawable badgeGd = new GradientDrawable();
        badgeGd.setColor(secColor);
        badgeGd.setCornerRadius(dpToPx(8));
        tvFullSectionBadge.setBackground(badgeGd);
        tvFullSectionBadge.setTextColor(getContrastText(secColor));

        tvFullDate.setText(active.getSqlDate());
        tvFullDate.setTextColor(textMuted);
        tvFullTitle.setText(active.getTitle());
        tvFullTitle.setTextColor(textPrimary);

        tvFullStartStamp.setTextColor(secColor);
        tvFullMode.setText(active.isCountDownMode()
                ? "Countdown (" + TimerSession.formatDurationHMS(active.getTargetDurationMillis() / 1000L) + ")"
                : "Stopwatch (Count-Up)");
        tvFullMode.setTextColor(textMuted);

        fullCircleView.setRingColor(secColor);
        fullCircleView.setTrackColor(trackCol);
        fullCircleView.setStrokeWidthDp(8f);
        tvFullClock.setTextColor(textPrimary);

        stylePillButton(btnFullPausePlay, controlBg, textPrimary, 14f);
        stylePillButton(btnFullPlusOne, controlBg, textPrimary, 12f);
        stylePillButton(btnFullReset, controlBg, textPrimary, 12f);
        stylePillButton(btnFullStopSave, secColor, getContrastText(secColor), 12f);
        stylePillButton(btnFullDiscard, AppSettings.getAppColorByKey(this, AppColorConfig.KEY_BTN_DELETE), Color.WHITE, 12f);

        btnFullPausePlay.setOnClickListener(v -> {
            TimerManager.togglePauseResume(this, active.getId());
            rebuildUi();
        });
        btnFullPlusOne.setOnClickListener(v -> {
            TimerManager.addOneMinute(this, active.getId());
            rebuildUi();
        });
        btnFullReset.setOnClickListener(v -> confirmResetTimer(active));
        btnFullStopSave.setOnClickListener(v -> showStopAndSaveDialog(active));
        btnFullDiscard.setOnClickListener(v -> confirmDiscardTimer(active));

        renderFullSegmentsList(active, now, secColor);
    }

    private void renderFullSegmentsList(TimerSession session, long nowMs, int secColor) {
        llFullSegmentsList.removeAllViews();
        List<String> lines = session.getLiveSegmentLines(nowMs);
        if (lines.isEmpty()) {
            TextView tv = new TextView(this);
            tv.setText("Not started yet");
            tv.setTextColor(Color.parseColor("#888888"));
            tv.setTextSize(TypedValue.COMPLEX_UNIT_SP, 12f);
            llFullSegmentsList.addView(tv);
        } else {
            for (String ln : lines) {
                TextView tv = new TextView(this);
                tv.setText(ln);
                tv.setTextColor(ln.contains("running") ? secColor : Color.parseColor("#D0D7DE"));
                tv.setTextSize(TypedValue.COMPLEX_UNIT_SP, 12f);
                tv.setPadding(0, dpToPx(2), 0, dpToPx(2));
                llFullSegmentsList.addView(tv);
            }
        }
        int mins = session.getTotalDisplayMinutes(nowMs);
        tvFullTotalSum.setText("Total: " + (mins > 0 ? StatsDurationParser.formatMinutes(mins) : "0'"));
        tvFullTotalSum.setTextColor(secColor);
    }

    private void updateLiveClocksOnly() {
        if (activeTimers.isEmpty()) return;
        long now = System.currentTimeMillis();

        if (!tabFullViewMode) {
            for (SplitCardBinding b : splitBindings) {
                TimerSession s = findInActive(b.timerId);
                if (s == null) continue;
                b.circleView.setProgress(s.getRingProgress(now));
                b.tvClock.setText(s.getDisplayClockText(now));
                b.btnPausePlay.setText(s.isRunning() ? "||" : "\u25B6");
                int grpCount = s.getCompletedSegments().size() + (s.isRunning() ? 1 : 0);
                b.tvStartStamp.setText("Start: " + s.getStartTimestampFormatted()
                        + (grpCount > 1 ? " (" + grpCount + " grp)" : ""));
                String mini = s.getCompactSegmentsSummary(now);
                b.tvSegmentsMini.setText(mini);
                b.tvSegmentsMini.setVisibility(mini.isEmpty() ? View.GONE : View.VISIBLE);
            }
        } else {
            TimerSession active = findInActive(selectedTabTimerId);
            if (active != null) {
                fullCircleView.setProgress(active.getRingProgress(now));
                tvFullClock.setText(active.getDisplayClockText(now));
                btnFullPausePlay.setText(active.isRunning() ? "||" : "\u25B6");
                tvFullStartStamp.setText("Start: " + active.getStartTimestampFormatted());
                int secColor = TimerManager.getSectionTimerColor(this, active.getSection());
                renderFullSegmentsList(active, now, secColor);
            }
        }
    }

    private TimerSession findInActive(String id) {
        if (id == null) return null;
        for (TimerSession s : activeTimers) {
            if (id.equals(s.getId())) return s;
        }
        return null;
    }

    private void confirmResetTimer(TimerSession session) {
        if (session.getElapsedActiveMillis(System.currentTimeMillis()) < 4000L
                && session.getCompletedSegments().isEmpty()) {
            TimerManager.resetTimer(this, session.getId());
            rebuildUi();
            return;
        }
        AlertDialog dlg = new AlertDialog.Builder(this)
                .setTitle("Reset Timer")
                .setMessage("Reset \"" + session.getTitle() + "\" back to 0 and clear split timestamps?")
                .setPositiveButton("Reset", (d, w) -> {
                    TimerManager.resetTimer(this, session.getId());
                    rebuildUi();
                })
                .setNegativeButton("Cancel", null)
                .create();
        dlg.show();
        ThemeHelper.styleAlertDialog(dlg);
    }

    private void confirmDiscardTimer(TimerSession session) {
        if (session.getElapsedActiveMillis(System.currentTimeMillis()) < 4000L
                && session.getCompletedSegments().isEmpty()) {
            TimerManager.discardTimer(this, session.getId());
            rebuildUi();
            return;
        }
        AlertDialog dlg = new AlertDialog.Builder(this)
                .setTitle("Discard Timer")
                .setMessage("Discard \"" + session.getTitle() + "\" without saving time stamps to Daily stats?")
                .setPositiveButton("Discard", (d, w) -> {
                    TimerManager.discardTimer(this, session.getId());
                    rebuildUi();
                })
                .setNeutralButton("Stop & Save", (d, w) -> showStopAndSaveDialog(session))
                .setNegativeButton("Cancel", null)
                .create();
        dlg.show();
        ThemeHelper.styleAlertDialog(dlg);
    }

    private void showStopAndSaveDialog(TimerSession session) {
        long now = System.currentTimeMillis();
        TimerSession previewCopy = session.copy();
        List<TimeStampInterval> previewIntervals = previewCopy.stopAndExtractIntervals(now);

        StringBuilder msg = new StringBuilder();
        msg.append("Section: ").append(session.getSection().getDisplayName()).append("\n");
        msg.append("Target: ").append(session.getTitle()).append("\n");
        msg.append("Date: ").append(session.getSqlDate()).append("\n");
        msg.append("Started at: ").append(session.getStartTimestampFormatted()).append("\n\n");
        msg.append("Time Stamps to Add (").append(previewIntervals.size()).append("):\n");
        int totalMins = 0;
        for (int i = 0; i < previewIntervals.size(); i++) {
            TimeStampInterval ts = previewIntervals.get(i);
            totalMins += ts.getDurationMinutes();
            msg.append("  ").append(i + 1).append(". ").append(ts.getSingleDisplay()).append("\n");
        }
        msg.append("\nTotal: ").append(StatsDurationParser.formatMinutes(totalMins));

        AlertDialog dlg = new AlertDialog.Builder(this)
                .setTitle("Stop & Save to Daily stats")
                .setMessage(msg.toString())
                .setPositiveButton("Save to Section", (d, w) -> {
                    TimerManager.StopSaveResult res = TimerManager.stopAndSaveTimer(
                            this, session.getId(), null, null, null, null, null, null, null);
                    if (res != null) {
                        Toast.makeText(this, "Saved " + StatsDurationParser.formatMinutes(res.totalMinutes)
                                + " (" + res.intervals.size() + " stamp(s)) to " + res.targetLabel, Toast.LENGTH_LONG).show();
                    }
                    rebuildUi();
                })
                .setNeutralButton("Change Target", (d, w) -> showReassignTargetAndSaveDialog(session))
                .setNegativeButton("Keep Running", null)
                .create();
        dlg.show();
        ThemeHelper.styleAlertDialog(dlg);
    }

    private void showReassignTargetAndSaveDialog(TimerSession session) {
        int pad = dpToPx(16);
        LinearLayout ll = new LinearLayout(this);
        ll.setOrientation(LinearLayout.VERTICAL);
        ll.setPadding(pad, pad, pad, pad);

        Spinner spSec = new Spinner(this);
        Spinner spTarget = new Spinner(this);
        EditText etCustom = new EditText(this);
        etCustom.setHint("New item name (if creating)");
        ll.addView(spSec);
        ll.addView(spTarget);
        ll.addView(etCustom);

        List<String> secNames = new ArrayList<>();
        int initSecIdx = 0;
        for (int i = 0; i < TIMER_SECTIONS.size(); i++) {
            secNames.add(TIMER_SECTIONS.get(i).getDisplayName());
            if (TIMER_SECTIONS.get(i) == session.getSection()) initSecIdx = i;
        }
        ArrayAdapter<String> secAdapter = new ArrayAdapter<>(this, android.R.layout.simple_spinner_item, secNames);
        secAdapter.setDropDownViewResource(android.R.layout.simple_spinner_dropdown_item);
        spSec.setAdapter(secAdapter);
        spSec.setSelection(initSecIdx);

        final List<TimerTargetOption> options = new ArrayList<>();
        final String sqlDate = session.getSqlDate().isEmpty() ? MyDate.getCurrentDayInSQLFormat() : session.getSqlDate();

        spSec.setOnItemSelectedListener(new AdapterView.OnItemSelectedListener() {
            @Override public void onItemSelected(AdapterView<?> parent, View view, int pos, long id) {
                DailyStatSection chosen = TIMER_SECTIONS.get(pos);
                options.clear();
                options.addAll(loadTargetOptionsForSection(chosen, sqlDate));
                ArrayAdapter<TimerTargetOption> tAd = new ArrayAdapter<>(
                        TimersActivity.this, android.R.layout.simple_spinner_item, options);
                tAd.setDropDownViewResource(android.R.layout.simple_spinner_dropdown_item);
                spTarget.setAdapter(tAd);
            }
            @Override public void onNothingSelected(AdapterView<?> parent) {}
        });

        spTarget.setOnItemSelectedListener(new AdapterView.OnItemSelectedListener() {
            @Override public void onItemSelected(AdapterView<?> parent, View view, int pos, long id) {
                if (pos >= 0 && pos < options.size()) {
                    etCustom.setVisibility(options.get(pos).customNew ? View.VISIBLE : View.GONE);
                }
            }
            @Override public void onNothingSelected(AdapterView<?> parent) {}
        });

        AlertDialog dlg = new AlertDialog.Builder(this)
                .setTitle("Save Timer To...")
                .setView(ll)
                .setPositiveButton("Stop & Save", (d, w) -> {
                    DailyStatSection chosenSec = TIMER_SECTIONS.get(spSec.getSelectedItemPosition());
                    int tIdx = spTarget.getSelectedItemPosition();
                    TimerTargetOption opt = (tIdx >= 0 && tIdx < options.size()) ? options.get(tIdx) : null;
                    String subName = (opt != null && !opt.customNew) ? opt.subName : etCustom.getText().toString().trim();
                    TimerManager.StopSaveResult res = TimerManager.stopAndSaveTimer(
                            this,
                            session.getId(),
                            chosenSec,
                            sqlDate,
                            opt != null ? opt.categoryName : "",
                            opt != null ? opt.subNumber : "",
                            subName,
                            opt != null ? opt.activityName : "",
                            opt != null ? opt.metricId : ""
                    );
                    if (res != null) {
                        Toast.makeText(this, "Saved to " + res.targetLabel, Toast.LENGTH_LONG).show();
                    }
                    rebuildUi();
                })
                .setNegativeButton("Cancel", null)
                .create();
        dlg.show();
        ThemeHelper.styleAlertDialog(dlg);
    }

    private void showStartNewTimerDialog(DailyStatSection presetSection, @Nullable String presetDate) {
        View view = getLayoutInflater().inflate(R.layout.dialog_start_timer, null);
        Spinner spSection = view.findViewById(R.id.spStartTimerSection);
        Spinner spTarget = view.findViewById(R.id.spStartTimerTarget);
        EditText etCustomName = view.findViewById(R.id.etStartTimerCustomName);
        Button btnStopwatch = view.findViewById(R.id.btnStartModeStopwatch);
        Button btnCountdown = view.findViewById(R.id.btnStartModeCountdown);
        View llDurationRow = view.findViewById(R.id.llStartTimerDurationRow);
        EditText etHours = view.findViewById(R.id.etStartTimerHours);
        EditText etMinutes = view.findViewById(R.id.etStartTimerMinutes);
        EditText etSeconds = view.findViewById(R.id.etStartTimerSeconds);

        final String targetDate = (presetDate != null && !presetDate.trim().isEmpty())
                ? presetDate.trim() : MyDate.getCurrentDayInSQLFormat();

        List<String> secNames = new ArrayList<>();
        int initSec = 0;
        for (int i = 0; i < TIMER_SECTIONS.size(); i++) {
            secNames.add(TIMER_SECTIONS.get(i).getDisplayName());
            if (TIMER_SECTIONS.get(i) == presetSection) initSec = i;
        }
        ArrayAdapter<String> secAdapter = new ArrayAdapter<>(this, android.R.layout.simple_spinner_item, secNames);
        secAdapter.setDropDownViewResource(android.R.layout.simple_spinner_dropdown_item);
        spSection.setAdapter(secAdapter);
        spSection.setSelection(initSec);

        final List<TimerTargetOption> targetOptions = new ArrayList<>();
        final boolean[] isCountdown = {false};

        Runnable refreshModeUi = () -> {
            llDurationRow.setVisibility(isCountdown[0] ? View.VISIBLE : View.GONE);
            int activeBg = AppSettings.getAppColorByKey(this, AppColorConfig.KEY_ACCENT);
            int inactiveBg = Color.parseColor("#D8D8D8");
            stylePillButton(btnStopwatch, !isCountdown[0] ? activeBg : inactiveBg, !isCountdown[0] ? Color.WHITE : Color.BLACK, 8f);
            stylePillButton(btnCountdown, isCountdown[0] ? activeBg : inactiveBg, isCountdown[0] ? Color.WHITE : Color.BLACK, 8f);
        };
        refreshModeUi.run();

        btnStopwatch.setOnClickListener(v -> { isCountdown[0] = false; refreshModeUi.run(); });
        btnCountdown.setOnClickListener(v -> { isCountdown[0] = true; refreshModeUi.run(); });

        spSection.setOnItemSelectedListener(new AdapterView.OnItemSelectedListener() {
            @Override public void onItemSelected(AdapterView<?> parent, View v, int pos, long id) {
                DailyStatSection sec = TIMER_SECTIONS.get(pos);
                targetOptions.clear();
                targetOptions.addAll(loadTargetOptionsForSection(sec, targetDate));
                ArrayAdapter<TimerTargetOption> tAd = new ArrayAdapter<>(
                        TimersActivity.this, android.R.layout.simple_spinner_item, targetOptions);
                tAd.setDropDownViewResource(android.R.layout.simple_spinner_dropdown_item);
                spTarget.setAdapter(tAd);
            }
            @Override public void onNothingSelected(AdapterView<?> parent) {}
        });

        spTarget.setOnItemSelectedListener(new AdapterView.OnItemSelectedListener() {
            @Override public void onItemSelected(AdapterView<?> parent, View v, int pos, long id) {
                if (pos >= 0 && pos < targetOptions.size()) {
                    TimerTargetOption opt = targetOptions.get(pos);
                    if (opt.targetMinutes > 0) {
                        etHours.setText(String.valueOf(opt.targetMinutes / 60));
                        etMinutes.setText(String.valueOf(opt.targetMinutes % 60));
                        etSeconds.setText("0");
                    }
                    etCustomName.setHint(opt.customNew ? "Enter item name..." : "Optional custom title");
                }
            }
            @Override public void onNothingSelected(AdapterView<?> parent) {}
        });

        AlertDialog dialog = new AlertDialog.Builder(this)
                .setView(view)
                .setPositiveButton("Start Timer", (d, w) -> {
                    DailyStatSection sec = TIMER_SECTIONS.get(spSection.getSelectedItemPosition());
                    int tPos = spTarget.getSelectedItemPosition();
                    TimerTargetOption opt = (tPos >= 0 && tPos < targetOptions.size()) ? targetOptions.get(tPos) : null;
                    String customName = etCustomName.getText().toString().trim();

                    String catName = opt != null ? opt.categoryName : "";
                    String subNum = opt != null ? opt.subNumber : "";
                    String subName = (opt != null && !opt.customNew) ? opt.subName : customName;
                    String actName = opt != null ? opt.activityName : "";
                    String metricId = opt != null ? opt.metricId : "";
                    String title = !customName.isEmpty() ? customName
                            : ((opt != null && !opt.customNew) ? opt.displayLabel : sec.getDisplayName());

                    long targetMs = 0L;
                    if (isCountdown[0]) {
                        int h = parseIntSafe(etHours.getText().toString());
                        int m = parseIntSafe(etMinutes.getText().toString());
                        int s = parseIntSafe(etSeconds.getText().toString());
                        targetMs = ((h * 3600L) + (m * 60L) + s) * 1000L;
                        if (targetMs <= 0L) targetMs = 20 * 60_000L;
                    } else if (opt != null && opt.targetMinutes > 0) {
                        targetMs = opt.targetMinutes * 60_000L;
                    }

                    TimerSession created = TimerManager.startNewTimer(
                            this, sec, targetDate, catName, subNum, subName, actName, metricId,
                            title, isCountdown[0], targetMs);
                    selectedTabTimerId = created.getId();
                    rebuildUi();
                })
                .setNegativeButton("Cancel", null)
                .create();
        dialog.show();
        ThemeHelper.styleAlertDialog(dialog);

        int pText = AppSettings.getAppColorByKey(this, AppColorConfig.KEY_PRIMARY_TEXT);
        int sText = AppSettings.getAppColorByKey(this, AppColorConfig.KEY_SECONDARY_TEXT);
        int accent = AppSettings.getAppColorByKey(this, AppColorConfig.KEY_ACCENT);
        ThemeHelper.applyEditTextColors(etCustomName, pText, sText, accent);
        ThemeHelper.applyEditTextColors(etHours, pText, sText, accent);
        ThemeHelper.applyEditTextColors(etMinutes, pText, sText, accent);
        ThemeHelper.applyEditTextColors(etSeconds, pText, sText, accent);
    }

    private List<TimerTargetOption> loadTargetOptionsForSection(DailyStatSection section, String sqlDate) {
        List<TimerTargetOption> list = new ArrayList<>();
        LearningExcelTable table;
        if (section == DailyStatSection.READING_BOOKS) {
            table = ReadingBooksStorage.loadTable(this, sqlDate);
        } else if (section == DailyStatSection.HOBBY) {
            table = HobbyStorage.loadTable(this, sqlDate);
        } else if (section == DailyStatSection.GAMING) {
            table = GamingStorage.loadTable(this, sqlDate);
        } else {
            table = LearningExcelStorage.loadTable(this, sqlDate);
        }

        for (LearningCategory cat : table.getCategories()) {
            for (LearningSubcategory sub : cat.getSubcategories()) {
                for (LearningActivityRow act : sub.getActivities()) {
                    LearningMetric chosen = null;
                    for (LearningMetric m : act.getMetrics()) {
                        if (section != DailyStatSection.READING_BOOKS && m.getType() == LearningMetric.MetricType.TIME) {
                            chosen = m;
                            break;
                        }
                    }
                    if (chosen == null && !act.getMetrics().isEmpty()) {
                        chosen = act.getMetrics().get(0);
                    }
                    if (chosen == null) continue;

                    StringBuilder lbl = new StringBuilder();
                    if (!sub.getNumber().trim().isEmpty()) lbl.append(sub.getNumber()).append(". ");
                    lbl.append(sub.getName().trim().isEmpty() ? cat.getName() : sub.getName());
                    if (!act.getName().trim().isEmpty()) lbl.append(" > ").append(act.getName());
                    int tgtMins = (chosen.getType() == LearningMetric.MetricType.TIME) ? chosen.parseGoalValue() : 20;

                    list.add(new TimerTargetOption(
                            section, cat.getName(), sub.getNumber(), sub.getName(),
                            act.getName(), chosen.getId(), lbl.toString(), tgtMins, false));
                }
            }
        }
        list.add(new TimerTargetOption(
                section, "", "", "", "", "", "+ New / Custom Item...", 20, true));
        return list;
    }

    private void stylePillButton(Button btn, int bgColor, int textColor, float radiusDp) {
        if (btn == null) return;
        GradientDrawable gd = new GradientDrawable();
        gd.setColor(bgColor);
        gd.setCornerRadius(dpToPxFloat(radiusDp));
        btn.setBackgroundTintList(null);
        btn.setBackground(gd);
        btn.setTextColor(textColor);
    }

    private int getContrastText(int bgColor) {
        double darkness = 1 - (0.299 * Color.red(bgColor)
                + 0.587 * Color.green(bgColor)
                + 0.114 * Color.blue(bgColor)) / 255.0;
        return darkness > 0.45 ? Color.WHITE : Color.parseColor("#111111");
    }

    private int dpToPx(int dp) {
        return Math.round(dp * getResources().getDisplayMetrics().density);
    }

    private float dpToPxFloat(float dp) {
        return dp * getResources().getDisplayMetrics().density;
    }

    private int parseIntSafe(String raw) {
        if (raw == null || raw.trim().isEmpty()) return 0;
        try {
            return Integer.parseInt(raw.trim());
        } catch (NumberFormatException e) {
            return 0;
        }
    }
}
'@

# ==============================================================================
# 2. PATCH EXISTING FILES (AppColorConfig, ThemeHelper, SettingsActivity, MainActivity)
# ==============================================================================
Patch-ProjectFile -RelativePath "main\java\com\lukaszjag\diet_tracker_android\tools\settings\AppColorConfig.java" -Replacements @(
    @{
        Find = @'
    // Home Widget
    public static final String KEY_WIDGET_BG = AppSettings.KEY_WIDGET_BG_COLOR;
    public static final String KEY_WIDGET_ITEM_TITLE = "app_color_widget_item_title";
    public static final String KEY_WIDGET_ITEM_DETAILS = "app_color_widget_item_details";
'@
        Replace = @'
    // Home Widget
    public static final String KEY_WIDGET_BG = AppSettings.KEY_WIDGET_BG_COLOR;
    public static final String KEY_WIDGET_ITEM_TITLE = "app_color_widget_item_title";
    public static final String KEY_WIDGET_ITEM_DETAILS = "app_color_widget_item_details";

    // Daily Stats & Timers
    public static final String KEY_TIMER_COLOR_LEARNING = "app_color_timer_learning";
    public static final String KEY_TIMER_COLOR_READING = "app_color_timer_reading";
    public static final String KEY_TIMER_COLOR_HOBBY = "app_color_timer_hobby";
    public static final String KEY_TIMER_COLOR_GAMING = "app_color_timer_gaming";
'@
    },
    @{
        Find = @'
            // 5. Home Widget
            new ColorSpec(KEY_WIDGET_BG, R.color.widget_bg_default, Color.parseColor("#FFFFFF"),
                    "Home Widget", "Widget Background"),
            new ColorSpec(KEY_WIDGET_ITEM_TITLE, R.color.widget_item_title, Color.parseColor("#222222"),
                    "Home Widget", "Widget Meal Title Text"),
            new ColorSpec(KEY_WIDGET_ITEM_DETAILS, R.color.widget_item_details, Color.parseColor("#666666"),
                    "Home Widget", "Widget Meal Details Text")
    ));
'@
        Replace = @'
            // 5. Home Widget
            new ColorSpec(KEY_WIDGET_BG, R.color.widget_bg_default, Color.parseColor("#FFFFFF"),
                    "Home Widget", "Widget Background"),
            new ColorSpec(KEY_WIDGET_ITEM_TITLE, R.color.widget_item_title, Color.parseColor("#222222"),
                    "Home Widget", "Widget Meal Title Text"),
            new ColorSpec(KEY_WIDGET_ITEM_DETAILS, R.color.widget_item_details, Color.parseColor("#666666"),
                    "Home Widget", "Widget Meal Details Text"),

            // 6. Daily Stats & Timers
            new ColorSpec(KEY_TIMER_COLOR_LEARNING, R.color.timer_color_learning, Color.parseColor("#4CAF50"),
                    "Daily Stats & Timers", "Learning Timer Color"),
            new ColorSpec(KEY_TIMER_COLOR_READING, R.color.timer_color_reading, Color.parseColor("#2196F3"),
                    "Daily Stats & Timers", "Reading books Timer Color"),
            new ColorSpec(KEY_TIMER_COLOR_HOBBY, R.color.timer_color_hobby, Color.parseColor("#FF9800"),
                    "Daily Stats & Timers", "Hobby Timer Color"),
            new ColorSpec(KEY_TIMER_COLOR_GAMING, R.color.timer_color_gaming, Color.parseColor("#9C27B0"),
                    "Daily Stats & Timers", "Gaming Timer Color")
    ));
'@
    },
    @{
        Find = @'
        map.put(KEY_WIDGET_BG, amoled ? Color.parseColor("#000000") : Color.parseColor("#1E1E1E"));
        map.put(KEY_WIDGET_ITEM_TITLE, Color.parseColor("#F3F4F6"));
        map.put(KEY_WIDGET_ITEM_DETAILS, Color.parseColor("#9CA3AF"));
        return map;
'@
        Replace = @'
        map.put(KEY_WIDGET_BG, amoled ? Color.parseColor("#000000") : Color.parseColor("#1E1E1E"));
        map.put(KEY_WIDGET_ITEM_TITLE, Color.parseColor("#F3F4F6"));
        map.put(KEY_WIDGET_ITEM_DETAILS, Color.parseColor("#9CA3AF"));

        map.put(KEY_TIMER_COLOR_LEARNING, Color.parseColor("#66BB6A"));
        map.put(KEY_TIMER_COLOR_READING, Color.parseColor("#42A5F5"));
        map.put(KEY_TIMER_COLOR_HOBBY, Color.parseColor("#FFA726"));
        map.put(KEY_TIMER_COLOR_GAMING, Color.parseColor("#AB47BC"));
        return map;
'@
    },
    @{
        Find = @'
        map.put(KEY_WIDGET_BG, Color.parseColor("#EBF4FF"));
        map.put(KEY_WIDGET_ITEM_TITLE, Color.parseColor("#102A43"));
        map.put(KEY_WIDGET_ITEM_DETAILS, Color.parseColor("#486581"));
        return map;
'@
        Replace = @'
        map.put(KEY_WIDGET_BG, Color.parseColor("#EBF4FF"));
        map.put(KEY_WIDGET_ITEM_TITLE, Color.parseColor("#102A43"));
        map.put(KEY_WIDGET_ITEM_DETAILS, Color.parseColor("#486581"));

        map.put(KEY_TIMER_COLOR_LEARNING, Color.parseColor("#2E7D32"));
        map.put(KEY_TIMER_COLOR_READING, Color.parseColor("#0284C7"));
        map.put(KEY_TIMER_COLOR_HOBBY, Color.parseColor("#EA580C"));
        map.put(KEY_TIMER_COLOR_GAMING, Color.parseColor("#7E22CE"));
        return map;
'@
    }
)

Patch-ProjectFile -RelativePath "main\java\com\lukaszjag\diet_tracker_android\tools\theme\ThemeHelper.java" -Replacements @(
    @{
        Find = 'int[] sectionIds = {R.id.sectionDiet, R.id.sectionNotes, R.id.sectionDailyStats, R.id.sectionSettings};'
        Replace = 'int[] sectionIds = {R.id.sectionDiet, R.id.sectionNotes, R.id.sectionDailyStats, R.id.sectionTimers, R.id.sectionSettings};'
    }
)

Patch-ProjectFile -RelativePath "main\java\com\lukaszjag\diet_tracker_android\gui\settings\SettingsActivity.java" -Replacements @(
    @{
        Find = '        Button btnAllColorsSettings = findViewById(R.id.btnAllColorsSettings);'
        Replace = @'
        Button btnAllColorsSettings = findViewById(R.id.btnAllColorsSettings);
        Button btnTimerColorsSettings = findViewById(R.id.btnTimerColorsSettings);
'@
    },
    @{
        Find = @'
        btnAllColorsSettings.setOnClickListener(v ->
                startActivity(new Intent(SettingsActivity.this, AllColorsSettingsActivity.class)));
'@
        Replace = @'
        btnAllColorsSettings.setOnClickListener(v ->
                startActivity(new Intent(SettingsActivity.this, AllColorsSettingsActivity.class)));

        if (btnTimerColorsSettings != null) {
            btnTimerColorsSettings.setOnClickListener(v ->
                    startActivity(new Intent(SettingsActivity.this, TimerSettingsActivity.class)));
        }
'@
    }
)

Patch-ProjectFile -RelativePath "main\java\com\lukaszjag\diet_tracker_android\gui\main\MainActivity.java" -Replacements @(
    @{
        Find = @'
import android.content.Intent;
import android.os.Bundle;
import android.view.Menu;
import android.view.MenuItem;
import android.widget.Button;

import androidx.appcompat.app.AppCompatActivity;

import com.lukaszjag.diet_tracker_android.R;
import com.lukaszjag.diet_tracker_android.gui.daily_stats.DailyStatsActivity;
'@
        Replace = @'
import android.content.Intent;
import android.graphics.Color;
import android.graphics.Typeface;
import android.graphics.drawable.GradientDrawable;
import android.os.Bundle;
import android.os.Handler;
import android.os.Looper;
import android.util.TypedValue;
import android.view.Gravity;
import android.view.Menu;
import android.view.MenuItem;
import android.view.View;
import android.widget.Button;
import android.widget.LinearLayout;
import android.widget.TextView;
import android.widget.Toast;

import androidx.appcompat.app.AppCompatActivity;

import com.lukaszjag.diet_tracker_android.R;
import com.lukaszjag.diet_tracker_android.gui.daily_stats.DailyStatsActivity;
import com.lukaszjag.diet_tracker_android.gui.timers.TimersActivity;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.StatsDurationParser;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.timer.TimerManager;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.timer.TimerSession;
import com.lukaszjag.diet_tracker_android.tools.settings.AppColorConfig;
'@
    },
    @{
        Find = @'
import com.lukaszjag.diet_tracker_android.tools.widget.DietWidgetProvider;

public class MainActivity extends AppCompatActivity {
'@
        Replace = @'
import com.lukaszjag.diet_tracker_android.tools.widget.DietWidgetProvider;

import java.util.List;

public class MainActivity extends AppCompatActivity {
'@
    },
    @{
        Find = @'
    // Daily stats
    private Button dailyStatsButton;

    // Settings
    private Button settingsButton;
'@
        Replace = @'
    // Daily stats
    private Button dailyStatsButton;

    // Timers
    private Button timersButton;
    private LinearLayout llMainTimersContainer;
    private final Handler timerTickHandler = new Handler(Looper.getMainLooper());
    private String lastTimerListSignature = "";
    private final Runnable timerTickRunnable = new Runnable() {
        @Override
        public void run() {
            refreshMainTimersSection();
            timerTickHandler.postDelayed(this, 500L);
        }
    };

    // Settings
    private Button settingsButton;
'@
    },
    @{
        Find = @'
        AppSettings.syncFromAzure(this, success -> runOnUiThread(() -> {
            if (success) {
                ThemeHelper.applyMainActivityTheme(MainActivity.this);
                DietWidgetProvider.forceWidgetUpdate(MainActivity.this);
            }
        }));
    }

    @Override
    protected void onResume() {
        super.onResume();
        ThemeHelper.applyMainActivityTheme(this);
    }
'@
        Replace = @'
        TimerManager.ensureSchemaOnce(this);
        TimerManager.pullTimersFromAzure(this, updated -> runOnUiThread(() -> {
            if (updated) {
                lastTimerListSignature = "";
                refreshMainTimersSection();
            }
        }));

        AppSettings.syncFromAzure(this, success -> runOnUiThread(() -> {
            if (success) {
                ThemeHelper.applyMainActivityTheme(MainActivity.this);
                DietWidgetProvider.forceWidgetUpdate(MainActivity.this);
                lastTimerListSignature = "";
                refreshMainTimersSection();
            }
        }));
    }

    @Override
    protected void onResume() {
        super.onResume();
        ThemeHelper.applyMainActivityTheme(this);
        lastTimerListSignature = "";
        timerTickHandler.removeCallbacks(timerTickRunnable);
        timerTickHandler.post(timerTickRunnable);
    }

    @Override
    protected void onPause() {
        super.onPause();
        timerTickHandler.removeCallbacks(timerTickRunnable);
    }
'@
    },
    @{
        Find = @'
        // Daily stats
        dailyStatsButton = findViewById(R.id.dailyStatsButton);

        // Settings
        settingsButton = findViewById(R.id.settingsButton);
'@
        Replace = @'
        // Daily stats
        dailyStatsButton = findViewById(R.id.dailyStatsButton);

        // Timers
        timersButton = findViewById(R.id.timersButton);
        llMainTimersContainer = findViewById(R.id.llMainTimersContainer);

        // Settings
        settingsButton = findViewById(R.id.settingsButton);
'@
    },
    @{
        Find = @'
        // Daily stats
        if (dailyStatsButton != null) {
            dailyStatsButton.setOnClickListener(v -> {
                Intent intent = new Intent(MainActivity.this, DailyStatsActivity.class);
                startActivity(intent);
            });
        }
'@
        Replace = @'
        // Daily stats
        if (dailyStatsButton != null) {
            dailyStatsButton.setOnClickListener(v -> {
                Intent intent = new Intent(MainActivity.this, DailyStatsActivity.class);
                startActivity(intent);
            });
        }

        // Timers
        if (timersButton != null) {
            timersButton.setOnClickListener(v -> {
                Intent intent = new Intent(MainActivity.this, TimersActivity.class);
                startActivity(intent);
            });
        }
'@
    },
    @{
        Find = @'
        if (item.getItemId() == R.id.action_settings) {
            startActivity(new Intent(MainActivity.this, SettingsActivity.class));
            return true;
        }
        return super.onOptionsItemSelected(item);
    }
}
'@
        Replace = @'
        if (item.getItemId() == R.id.action_settings) {
            startActivity(new Intent(MainActivity.this, SettingsActivity.class));
            return true;
        }
        return super.onOptionsItemSelected(item);
    }

    private void refreshMainTimersSection() {
        if (llMainTimersContainer == null) return;
        List<TimerSession> timers = TimerManager.getTimers(this);

        if (timersButton != null) {
            timersButton.setText(timers.isEmpty() ? "Timers" : "Timers (" + timers.size() + " active)");
        }

        StringBuilder sig = new StringBuilder();
        for (TimerSession s : timers) {
            sig.append(s.getId()).append(':').append(s.isRunning()).append(':')
               .append(s.getCompletedSegments().size()).append(':')
               .append(TimerManager.getSectionTimerColor(this, s.getSection())).append(';');
        }
        String nextSig = sig.toString();

        if (!nextSig.equals(lastTimerListSignature)) {
            lastTimerListSignature = nextSig;
            rebuildMainTimersRows(timers);
        }

        long now = System.currentTimeMillis();
        for (int i = 0; i < timers.size() && i < llMainTimersContainer.getChildCount(); i++) {
            View row = llMainTimersContainer.getChildAt(i);
            TimerSession s = timers.get(i);
            TextView tvClock = row.findViewWithTag("clock");
            TextView tvSub = row.findViewWithTag("sub");
            if (tvClock != null) tvClock.setText(s.getDisplayClockText(now));
            if (tvSub != null) {
                int grps = s.getCompletedSegments().size() + (s.isRunning() ? 1 : 0);
                tvSub.setText(s.getSection().getDisplayName()
                        + " \u2022 Start: " + s.getStartHHmm()
                        + (grps > 1 ? " (" + grps + " grp)" : ""));
            }
        }
    }

    private void rebuildMainTimersRows(List<TimerSession> timers) {
        llMainTimersContainer.removeAllViews();
        if (timers.isEmpty()) {
            llMainTimersContainer.setVisibility(View.GONE);
            return;
        }
        llMainTimersContainer.setVisibility(View.VISIBLE);

        int cardBg = AppSettings.getAppColorByKey(this, AppColorConfig.KEY_SCREEN_BG);
        int primaryText = AppSettings.getAppColorByKey(this, AppColorConfig.KEY_PRIMARY_TEXT);
        int secondaryText = AppSettings.getAppColorByKey(this, AppColorConfig.KEY_SECONDARY_TEXT);
        float density = getResources().getDisplayMetrics().density;
        int pad8 = Math.round(8 * density);

        for (TimerSession s : timers) {
            int secColor = TimerManager.getSectionTimerColor(this, s.getSection());

            LinearLayout row = new LinearLayout(this);
            row.setOrientation(LinearLayout.HORIZONTAL);
            row.setGravity(Gravity.CENTER_VERTICAL);
            row.setPadding(pad8, pad8, pad8, pad8);

            GradientDrawable gd = new GradientDrawable();
            gd.setCornerRadius(8 * density);
            gd.setColor(cardBg);
            gd.setStroke(Math.round(1.5f * density), secColor);
            row.setBackground(gd);

            LinearLayout.LayoutParams rowLp = new LinearLayout.LayoutParams(
                    LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT);
            rowLp.bottomMargin = Math.round(6 * density);
            row.setLayoutParams(rowLp);

            View dot = new View(this);
            GradientDrawable dotGd = new GradientDrawable();
            dotGd.setColor(secColor);
            dotGd.setCornerRadius(4 * density);
            dot.setBackground(dotGd);
            LinearLayout.LayoutParams dotLp = new LinearLayout.LayoutParams(
                    Math.round(6 * density), Math.round(32 * density));
            dotLp.rightMargin = Math.round(8 * density);
            dot.setLayoutParams(dotLp);
            row.addView(dot);

            LinearLayout textCol = new LinearLayout(this);
            textCol.setOrientation(LinearLayout.VERTICAL);
            textCol.setLayoutParams(new LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f));

            TextView tvName = new TextView(this);
            tvName.setText(s.getTitle());
            tvName.setTextColor(primaryText);
            tvName.setTextSize(TypedValue.COMPLEX_UNIT_SP, 12.5f);
            tvName.setTypeface(null, Typeface.BOLD);
            tvName.setMaxLines(1);
            textCol.addView(tvName);

            TextView tvSub = new TextView(this);
            tvSub.setTag("sub");
            tvSub.setTextColor(secondaryText);
            tvSub.setTextSize(TypedValue.COMPLEX_UNIT_SP, 10.5f);
            textCol.addView(tvSub);

            row.addView(textCol);

            TextView tvClock = new TextView(this);
            tvClock.setTag("clock");
            tvClock.setTextColor(secColor);
            tvClock.setTextSize(TypedValue.COMPLEX_UNIT_SP, 14f);
            tvClock.setTypeface(Typeface.MONOSPACE, Typeface.BOLD);
            tvClock.setPadding(Math.round(6 * density), 0, Math.round(8 * density), 0);
            row.addView(tvClock);

            Button btnToggle = new Button(this);
            btnToggle.setText(s.isRunning() ? "||" : "\u25B6");
            btnToggle.setTextSize(TypedValue.COMPLEX_UNIT_SP, 11f);
            btnToggle.setMinWidth(0);
            btnToggle.setMinimumWidth(0);
            btnToggle.setMinHeight(0);
            btnToggle.setMinimumHeight(0);
            btnToggle.setPadding(0, 0, 0, 0);
            GradientDrawable tGd = new GradientDrawable();
            tGd.setColor(secColor);
            tGd.setCornerRadius(6 * density);
            btnToggle.setBackgroundTintList(null);
            btnToggle.setBackground(tGd);
            btnToggle.setTextColor(Color.WHITE);
            LinearLayout.LayoutParams tLp = new LinearLayout.LayoutParams(
                    Math.round(32 * density), Math.round(30 * density));
            tLp.rightMargin = Math.round(4 * density);
            btnToggle.setLayoutParams(tLp);
            btnToggle.setOnClickListener(v -> {
                TimerManager.togglePauseResume(this, s.getId());
                lastTimerListSignature = "";
                refreshMainTimersSection();
            });
            row.addView(btnToggle);

            Button btnStop = new Button(this);
            btnStop.setText("\u25A0");
            btnStop.setTextSize(TypedValue.COMPLEX_UNIT_SP, 11f);
            btnStop.setMinWidth(0);
            btnStop.setMinimumWidth(0);
            btnStop.setMinHeight(0);
            btnStop.setMinimumHeight(0);
            btnStop.setPadding(0, 0, 0, 0);
            GradientDrawable sGd = new GradientDrawable();
            sGd.setColor(AppSettings.getAppColorByKey(this, AppColorConfig.KEY_BTN_DELETE));
            sGd.setCornerRadius(6 * density);
            btnStop.setBackgroundTintList(null);
            btnStop.setBackground(sGd);
            btnStop.setTextColor(Color.WHITE);
            btnStop.setLayoutParams(new LinearLayout.LayoutParams(
                    Math.round(30 * density), Math.round(30 * density)));
            btnStop.setOnClickListener(v -> {
                TimerManager.StopSaveResult res = TimerManager.stopAndSaveTimer(
                        this, s.getId(), null, null, null, null, null, null, null);
                if (res != null) {
                    Toast.makeText(this, "Saved " + StatsDurationParser.formatMinutes(res.totalMinutes)
                            + " to " + res.targetLabel, Toast.LENGTH_SHORT).show();
                }
                lastTimerListSignature = "";
                refreshMainTimersSection();
            });
            row.addView(btnStop);

            row.setOnClickListener(v -> {
                Intent intent = new Intent(MainActivity.this, TimersActivity.class);
                intent.putExtra(TimersActivity.EXTRA_FOCUS_TIMER_ID, s.getId());
                startActivity(intent);
            });

            llMainTimersContainer.addView(row);
        }
    }
}
'@
    }
)

# ==============================================================================
# 3. PATCH AZURE QUERY MAKER & AZURE SYNC
# ==============================================================================
Patch-ProjectFile -RelativePath "main\java\com\lukaszjag\diet_tracker_android\tools\daily_stats_tools\cloud\DailyStatsQueryMaker.java" -Replacements @(
    @{
        Find = @'
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.DailyStatSection;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.learning.LearningCategory;
'@
        Replace = @'
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.DailyStatSection;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.timer.TimerSession;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.learning.LearningCategory;
'@
    },
    @{
        Find = @'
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
'@
        Replace = @'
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

    public static class TimeStampLogRow {
        public final String intervalId;
        public final String categoryName;
        public final String itemNumber;
        public final String itemName;
        public final String activityName;
        public final String metricId;
        public final String startTime;
        public final String endTime;
        public final int durationMinutes;

        public TimeStampLogRow(String intervalId, String categoryName, String itemNumber,
                               String itemName, String activityName, String metricId,
                               String startTime, String endTime, int durationMinutes) {
            this.intervalId = intervalId != null ? intervalId : "";
            this.categoryName = categoryName != null ? categoryName : "";
            this.itemNumber = itemNumber != null ? itemNumber : "";
            this.itemName = itemName != null ? itemName : "";
            this.activityName = activityName != null ? activityName : "";
            this.metricId = metricId != null ? metricId : "";
            this.startTime = startTime != null ? startTime : "00:00";
            this.endTime = endTime != null ? endTime : "00:00";
            this.durationMinutes = durationMinutes;
        }
    }
'@
    },
    @{
        Find = @'
    public static String upsertDayAndLogsQuery(
            String sqlDate,
            DailyStatSection section,
            LearningExcelTable table,
            List<ItemLogRow> itemLogs,
            long clientUpdatedMs) {
'@
        Replace = @'
    public static String upsertDayAndLogsQuery(
            String sqlDate,
            DailyStatSection section,
            LearningExcelTable table,
            List<ItemLogRow> itemLogs,
            long clientUpdatedMs) {
        return upsertDayAndLogsQuery(sqlDate, section, table, itemLogs, null, clientUpdatedMs);
    }

    public static String upsertDayAndLogsQuery(
            String sqlDate,
            DailyStatSection section,
            LearningExcelTable table,
            List<ItemLogRow> itemLogs,
            List<TimeStampLogRow> timeStampLogs,
            long clientUpdatedMs) {
'@
    },
    @{
        Find = @'
        sb.append("COMMIT TRANSACTION; SELECT 1 AS success;");
        return sb.toString();
    }
}
'@
        Replace = @'
        StringBuilder tsDynSql = new StringBuilder();
        tsDynSql.append("DELETE FROM [diet_tracker_schema].[daily_stats_timestamps] ")
                .append("WHERE [day_date] = CAST(").append(safeDate).append(" AS DATE) ")
                .append("AND [section_id] = ").append(sqlSec).append("; ");

        if (timeStampLogs != null && !timeStampLogs.isEmpty()) {
            int batchSize = 150;
            for (int start = 0; start < timeStampLogs.size(); start += batchSize) {
                int end = Math.min(start + batchSize, timeStampLogs.size());
                tsDynSql.append("INSERT INTO [diet_tracker_schema].[daily_stats_timestamps] ")
                        .append("([interval_id], [day_date], [section_id], [category_name], [item_number], ")
                        .append("[item_name], [activity_name], [metric_id], [start_time], [end_time], [duration_minutes]) VALUES ");
                for (int i = start; i < end; i++) {
                    TimeStampLogRow r = timeStampLogs.get(i);
                    if (i > start) tsDynSql.append(", ");
                    tsDynSql.append("(")
                            .append(toSqlNVarChar(r.intervalId, 64)).append(", ")
                            .append("CAST(").append(safeDate).append(" AS DATE), ")
                            .append(sqlSec).append(", ")
                            .append(toSqlNVarChar(r.categoryName, 200)).append(", ")
                            .append(toSqlNVarChar(r.itemNumber, 20)).append(", ")
                            .append(toSqlNVarChar(r.itemName, 300)).append(", ")
                            .append(toSqlNVarChar(r.activityName, 300)).append(", ")
                            .append(toSqlNVarChar(r.metricId, 64)).append(", ")
                            .append("'").append(escapeSql(r.startTime)).append("', ")
                            .append("'").append(escapeSql(r.endTime)).append("', ")
                            .append(r.durationMinutes)
                            .append(")");
                }
                tsDynSql.append("; ");
            }
        }

        sb.append("IF OBJECT_ID(N'[diet_tracker_schema].[daily_stats_timestamps]', N'U') IS NOT NULL ")
          .append("BEGIN EXEC sp_executesql N'").append(escapeSql(tsDynSql.toString())).append("'; END; ");

        sb.append("COMMIT TRANSACTION; SELECT 1 AS success;");
        return sb.toString();
    }

    public static String ensureTimersAndTimestampsSchemaQuery() {
        return "SET NOCOUNT ON; BEGIN TRY "
                + "IF OBJECT_ID(N'[diet_tracker_schema].[daily_stats_timestamps]', N'U') IS NULL BEGIN "
                + "CREATE TABLE [diet_tracker_schema].[daily_stats_timestamps] ("
                + "[id] BIGINT IDENTITY(1,1) NOT NULL PRIMARY KEY, "
                + "[interval_id] NVARCHAR(64) NOT NULL, "
                + "[day_date] DATE NOT NULL, "
                + "[section_id] NVARCHAR(50) NOT NULL, "
                + "[category_name] NVARCHAR(200) NULL, "
                + "[item_number] NVARCHAR(20) NULL, "
                + "[item_name] NVARCHAR(300) NOT NULL, "
                + "[activity_name] NVARCHAR(300) NULL, "
                + "[metric_id] NVARCHAR(64) NULL, "
                + "[start_time] CHAR(5) NOT NULL, "
                + "[end_time] CHAR(5) NOT NULL, "
                + "[duration_minutes] INT NOT NULL, "
                + "[created_at] DATETIME2 NOT NULL DEFAULT SYSUTCDATETIME()); "
                + "EXEC sp_executesql N'CREATE INDEX [IX_daily_stats_timestamps_day_section] ON [diet_tracker_schema].[daily_stats_timestamps] ([day_date], [section_id]);'; "
                + "END; "
                + "IF OBJECT_ID(N'[diet_tracker_schema].[daily_stats_timers]', N'U') IS NULL BEGIN "
                + "CREATE TABLE [diet_tracker_schema].[daily_stats_timers] ("
                + "[timer_id] NVARCHAR(64) NOT NULL PRIMARY KEY, "
                + "[section_id] NVARCHAR(50) NOT NULL, "
                + "[day_date] DATE NOT NULL, "
                + "[title] NVARCHAR(300) NOT NULL, "
                + "[category_name] NVARCHAR(200) NULL, "
                + "[item_number] NVARCHAR(20) NULL, "
                + "[item_name] NVARCHAR(300) NULL, "
                + "[activity_name] NVARCHAR(300) NULL, "
                + "[metric_id] NVARCHAR(64) NULL, "
                + "[is_countdown] BIT NOT NULL DEFAULT 0, "
                + "[target_seconds] INT NOT NULL DEFAULT 0, "
                + "[initial_start_ms] BIGINT NOT NULL DEFAULT 0, "
                + "[current_segment_start_ms] BIGINT NOT NULL DEFAULT 0, "
                + "[is_running] BIT NOT NULL DEFAULT 0, "
                + "[segments_json] NVARCHAR(MAX) NULL, "
                + "[client_updated_ms] BIGINT NOT NULL DEFAULT 0, "
                + "[updated_at] DATETIME2 NOT NULL DEFAULT SYSUTCDATETIME()); "
                + "END; "
                + "END TRY BEGIN CATCH END CATCH; SELECT 1 AS success;";
    }

    public static String getAllActiveTimersQuery() {
        return "IF OBJECT_ID(N'[diet_tracker_schema].[daily_stats_timers]', N'U') IS NOT NULL "
                + "BEGIN EXEC sp_executesql N'SELECT [timer_id], [section_id], "
                + "CONVERT(VARCHAR(10), [day_date], 23) AS [day_date], "
                + "[title], [category_name], [item_number], [item_name], [activity_name], [metric_id], "
                + "CAST([is_countdown] AS INT) AS [is_countdown], [target_seconds], "
                + "CAST([initial_start_ms] AS NVARCHAR(30)) AS [initial_start_ms], "
                + "CAST([current_segment_start_ms] AS NVARCHAR(30)) AS [current_segment_start_ms], "
                + "CAST([is_running] AS INT) AS [is_running], "
                + "[segments_json], "
                + "CAST([client_updated_ms] AS NVARCHAR(30)) AS [client_updated_ms] "
                + "FROM [diet_tracker_schema].[daily_stats_timers];'; END";
    }

    public static String upsertTimerQuery(TimerSession s) {
        if (s == null) return "SELECT 1 AS success;";
        long targetSecs = Math.max(0L, s.getTargetDurationMillis() / 1000L);
        String innerSql = "MERGE [diet_tracker_schema].[daily_stats_timers] AS target "
                + "USING (SELECT " + toSqlNVarChar(s.getId(), 64) + " AS [timer_id]) AS src "
                + "ON target.[timer_id] = src.[timer_id] "
                + "WHEN MATCHED THEN UPDATE SET "
                + "[section_id] = " + toSqlNVarChar(s.getSection().getId(), 50) + ", "
                + "[day_date] = CAST('" + escapeSql(s.getSqlDate()) + "' AS DATE), "
                + "[title] = " + toSqlNVarChar(s.getTitle(), 300) + ", "
                + "[category_name] = " + toSqlNVarChar(s.getCategoryName(), 200) + ", "
                + "[item_number] = " + toSqlNVarChar(s.getSubcategoryNumber(), 20) + ", "
                + "[item_name] = " + toSqlNVarChar(s.getSubcategoryName(), 300) + ", "
                + "[activity_name] = " + toSqlNVarChar(s.getActivityName(), 300) + ", "
                + "[metric_id] = " + toSqlNVarChar(s.getMetricId(), 64) + ", "
                + "[is_countdown] = " + (s.isCountDownMode() ? 1 : 0) + ", "
                + "[target_seconds] = " + targetSecs + ", "
                + "[initial_start_ms] = " + s.getInitialStartEpochMs() + ", "
                + "[current_segment_start_ms] = " + s.getCurrentSegmentStartEpochMs() + ", "
                + "[is_running] = " + (s.isRunning() ? 1 : 0) + ", "
                + "[segments_json] = N'" + escapeSql(s.segmentsToJsonString()) + "', "
                + "[client_updated_ms] = " + s.getLastUpdatedMs() + ", "
                + "[updated_at] = SYSUTCDATETIME() "
                + "WHEN NOT MATCHED THEN INSERT ("
                + "[timer_id], [section_id], [day_date], [title], [category_name], [item_number], "
                + "[item_name], [activity_name], [metric_id], [is_countdown], [target_seconds], "
                + "[initial_start_ms], [current_segment_start_ms], [is_running], [segments_json], [client_updated_ms]"
                + ") VALUES ("
                + toSqlNVarChar(s.getId(), 64) + ", "
                + toSqlNVarChar(s.getSection().getId(), 50) + ", "
                + "CAST('" + escapeSql(s.getSqlDate()) + "' AS DATE), "
                + toSqlNVarChar(s.getTitle(), 300) + ", "
                + toSqlNVarChar(s.getCategoryName(), 200) + ", "
                + toSqlNVarChar(s.getSubcategoryNumber(), 20) + ", "
                + toSqlNVarChar(s.getSubcategoryName(), 300) + ", "
                + toSqlNVarChar(s.getActivityName(), 300) + ", "
                + toSqlNVarChar(s.getMetricId(), 64) + ", "
                + (s.isCountDownMode() ? 1 : 0) + ", "
                + targetSecs + ", "
                + s.getInitialStartEpochMs() + ", "
                + s.getCurrentSegmentStartEpochMs() + ", "
                + (s.isRunning() ? 1 : 0) + ", "
                + "N'" + escapeSql(s.segmentsToJsonString()) + "', "
                + s.getLastUpdatedMs()
                + ");";

        return "SET NOCOUNT ON; IF OBJECT_ID(N'[diet_tracker_schema].[daily_stats_timers]', N'U') IS NOT NULL "
                + "BEGIN EXEC sp_executesql N'" + escapeSql(innerSql) + "'; END; SELECT 1 AS success;";
    }

    public static String deleteTimerQuery(String timerId) {
        String inner = "DELETE FROM [diet_tracker_schema].[daily_stats_timers] WHERE [timer_id] = "
                + toSqlNVarChar(timerId, 64) + ";";
        return "SET NOCOUNT ON; IF OBJECT_ID(N'[diet_tracker_schema].[daily_stats_timers]', N'U') IS NOT NULL "
                + "BEGIN EXEC sp_executesql N'" + escapeSql(inner) + "'; END; SELECT 1 AS success;";
    }
}
'@
    }
)

Patch-ProjectFile -RelativePath "main\java\com\lukaszjag\diet_tracker_android\tools\daily_stats_tools\cloud\DailyStatsAzureSync.java" -Replacements @(
    @{
        Find = @'
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.DailyStatSection;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.gaming.GamingStorage;
'@
        Replace = @'
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.DailyStatSection;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.TimeStampInterval;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.gaming.GamingStorage;
'@
    },
    @{
        Find = @'
        List<DailyStatsQueryMaker.ItemLogRow> logs = extractItemLogRows(section, table);
        String query = DailyStatsQueryMaker.upsertDayAndLogsQuery(sqlDate, section, table, logs, timestampMs);
'@
        Replace = @'
        List<DailyStatsQueryMaker.ItemLogRow> logs = extractItemLogRows(section, table);
        List<DailyStatsQueryMaker.TimeStampLogRow> tsLogs = extractTimeStampLogs(section, table);
        String query = DailyStatsQueryMaker.upsertDayAndLogsQuery(sqlDate, section, table, logs, tsLogs, timestampMs);
'@
    },
    @{
        Find = @'
                        List<DailyStatsQueryMaker.ItemLogRow> logs = extractItemLogRows(sec, table);
                        String q = DailyStatsQueryMaker.upsertDayAndLogsQuery(sqlDate, sec, table, logs, ts);
'@
        Replace = @'
                        List<DailyStatsQueryMaker.ItemLogRow> logs = extractItemLogRows(sec, table);
                        List<DailyStatsQueryMaker.TimeStampLogRow> tsLogs = extractTimeStampLogs(sec, table);
                        String q = DailyStatsQueryMaker.upsertDayAndLogsQuery(sqlDate, sec, table, logs, tsLogs, ts);
'@
    },
    @{
        Find = @'
        return rows;
    }

    private static void addSummaryLogIfPresent(
'@
        Replace = @'
        return rows;
    }

    public static List<DailyStatsQueryMaker.TimeStampLogRow> extractTimeStampLogs(
            DailyStatSection section, LearningExcelTable table) {
        List<DailyStatsQueryMaker.TimeStampLogRow> rows = new ArrayList<>();
        if (table == null || section == DailyStatSection.GENERAL_STATS) return rows;

        for (LearningCategory cat : table.getCategories()) {
            for (LearningSubcategory sub : cat.getSubcategories()) {
                String itemTitle = sub.getName().trim().isEmpty() ? sub.getNumber() : sub.getName();
                for (LearningActivityRow act : sub.getActivities()) {
                    for (LearningMetric m : act.getMetrics()) {
                        for (TimeStampInterval ts : m.getTimeStamps()) {
                            rows.add(new DailyStatsQueryMaker.TimeStampLogRow(
                                    ts.getId(),
                                    cat.getName(),
                                    sub.getNumber(),
                                    itemTitle,
                                    act.getName(),
                                    m.getId(),
                                    ts.getStartFormatted(),
                                    ts.getEndFormatted(),
                                    ts.getDurationMinutes()
                            ));
                        }
                    }
                }
            }
        }
        return rows;
    }

    private static void addSummaryLogIfPresent(
'@
    }
)

# ==============================================================================
# 4. PATCH LearningExcelAdapter & DailyStatsActivity
# ==============================================================================
Patch-ProjectFile -RelativePath "main\java\com\lukaszjag\diet_tracker_android\gui\daily_stats\LearningExcelAdapter.java" -Replacements @(
    @{
        Find = @'
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.learning.LearningMetric;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.learning.LearningSubcategory;
'@
        Replace = @'
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.DailyStatSection;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.learning.LearningMetric;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.learning.LearningSubcategory;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.timer.TimerManager;
'@
    },
    @{
        Find = @'
        void onMetricClicked(LearningCategory category, LearningSubcategory subcategory,
                             LearningActivityRow activity, LearningMetric metric);
'@
        Replace = @'
        void onMetricClicked(LearningCategory category, LearningSubcategory subcategory,
                             LearningActivityRow activity, LearningMetric metric);
        void onStartTimerClicked(LearningCategory category, LearningSubcategory subcategory,
                                 LearningActivityRow activity, LearningMetric metric);
'@
    },
    @{
        Find = @'
            if (isReading) {
                String pExpr = pages > 0 ? table.getFormattedPagesExpression() : "0";
                valStr = pExpr + (tgt.isEmpty() ? "" : "/" + tgt) + " str.";
            } else {
'@
        Replace = @'
            if (isReading) {
                String pExpr = pages > 0 ? table.getFormattedPagesExpression() : "0";
                valStr = pExpr + (tgt.isEmpty() ? "" : "/" + tgt) + " str.";
                int tsMins = table.getTotalTimeStampMinutes();
                if (tsMins > 0) valStr += "  (" + StatsDurationParser.formatMinutes(tsMins) + ")";
            } else {
'@
    },
    @{
        Find = @'
                mRow.addView(tvCue);

                mRow.setOnClickListener(v -> { if (listener != null) listener.onMetricClicked(cat, sub, act, metric); });
                h.llActivities.addView(mRow);
'@
        Replace = @'
                mRow.addView(tvCue);

                if (!table.isGeneralStatsMode()) {
                    TextView tvTimerBtn = new TextView(ctx);
                    tvTimerBtn.setText("\u23F1");
                    tvTimerBtn.setTextSize(TypedValue.COMPLEX_UNIT_SP, 14f);
                    tvTimerBtn.setTextColor(getTimerAccentForTable(ctx));
                    tvTimerBtn.setPadding(dpToPx(ctx, 10), dpToPx(ctx, 2), dpToPx(ctx, 6), dpToPx(ctx, 2));
                    tvTimerBtn.setBackgroundResource(outVal.resourceId);
                    tvTimerBtn.setOnClickListener(v -> {
                        if (listener != null) listener.onStartTimerClicked(cat, sub, act, metric);
                    });
                    mRow.addView(tvTimerBtn);
                }

                mRow.setOnClickListener(v -> { if (listener != null) listener.onMetricClicked(cat, sub, act, metric); });
                h.llActivities.addView(mRow);
'@
    },
    @{
        Find = @'
                metricCell.addView(tvPlus);

                metricCell.setOnClickListener(v -> {
                    if (listener != null) {
                        listener.onMetricClicked(cat, sub, act, metric);
                    }
                });
'@
        Replace = @'
                metricCell.addView(tvPlus);

                if (!table.isGeneralStatsMode()) {
                    TextView tvTimerBtn = new TextView(ctx);
                    tvTimerBtn.setText("\u23F1");
                    tvTimerBtn.setTextSize(TypedValue.COMPLEX_UNIT_SP, 13f);
                    tvTimerBtn.setTextColor(rowTextColor);
                    tvTimerBtn.setPadding(dpToPx(ctx, 8), dpToPx(ctx, 2), dpToPx(ctx, 4), dpToPx(ctx, 2));
                    tvTimerBtn.setOnClickListener(v -> {
                        if (listener != null) listener.onStartTimerClicked(cat, sub, act, metric);
                    });
                    metricCell.addView(tvTimerBtn);
                }

                metricCell.setOnClickListener(v -> {
                    if (listener != null) {
                        listener.onMetricClicked(cat, sub, act, metric);
                    }
                });
'@
    },
    @{
        Find = @'
            if (table.isReadingMode()) {
                sb.append(totalPages > 0 ? table.getFormattedPagesExpression() : "0");
                if (!tgt.isEmpty()) sb.append(" / ").append(tgt);
                sb.append(" str.");
            } else {
'@
        Replace = @'
            if (table.isReadingMode()) {
                sb.append(totalPages > 0 ? table.getFormattedPagesExpression() : "0");
                if (!tgt.isEmpty()) sb.append(" / ").append(tgt);
                sb.append(" str.");
                int tsMins = table.getTotalTimeStampMinutes();
                if (tsMins > 0) sb.append("  (").append(StatsDurationParser.formatMinutes(tsMins)).append(")");
            } else {
'@
    },
    @{
        Find = '    private int safeParseColor(String hex, int fallback) {'
        Replace = @'
    private int getTimerAccentForTable(Context ctx) {
        if (table.isReadingMode()) return TimerManager.getSectionTimerColor(ctx, DailyStatSection.READING_BOOKS);
        if (table.isHobbyMode()) return TimerManager.getSectionTimerColor(ctx, DailyStatSection.HOBBY);
        if (table.isGamingMode()) return TimerManager.getSectionTimerColor(ctx, DailyStatSection.GAMING);
        return TimerManager.getSectionTimerColor(ctx, DailyStatSection.LEARNING);
    }

    private int safeParseColor(String hex, int fallback) {
'@
    }
)

Patch-ProjectFile -RelativePath "main\java\com\lukaszjag\diet_tracker_android\gui\daily_stats\DailyStatsActivity.java" -Replacements @(
    @{
        Find = @'
import android.content.ClipData;
import android.content.ClipboardManager;
import android.content.Context;
'@
        Replace = @'
import android.content.ClipData;
import android.content.ClipboardManager;
import android.content.Context;
import android.content.Intent;
'@
    },
    @{
        Find = @'
import android.text.TextWatcher;
import android.view.View;
'@
        Replace = @'
import android.text.TextWatcher;
import android.view.Gravity;
import android.view.View;
'@
    },
    @{
        Find = @'
import com.google.android.material.datepicker.MaterialDatePicker;
import com.lukaszjag.diet_tracker_android.R;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.ColorNoteParser;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.DailyStatItem;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.DailyStatSection;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.DailyStatsStorage;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.DailyStatsTemplateProvider;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.StatsDurationParser;
'@
        Replace = @'
import com.google.android.material.datepicker.MaterialDatePicker;
import com.google.android.material.timepicker.MaterialTimePicker;
import com.google.android.material.timepicker.TimeFormat;
import com.lukaszjag.diet_tracker_android.R;
import com.lukaszjag.diet_tracker_android.gui.timers.TimersActivity;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.ColorNoteParser;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.DailyStatItem;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.DailyStatSection;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.DailyStatsStorage;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.DailyStatsTemplateProvider;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.StatsDurationParser;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.TimeStampInterval;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.timer.TimerManager;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.timer.TimerSession;
'@
    },
    @{
        Find = @'
    private Button btnAddItem;
    private Button btnMenu;
'@
        Replace = @'
    private Button btnTimers;
    private Button btnAddItem;
    private Button btnMenu;
    private boolean hasCompletedInitialLoad = false;
'@
    },
    @{
        Find = @'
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

    @Override
    protected void onResume() {
        super.onResume();
        applyStyle();
    }
'@
        Replace = @'
        initViews();
        setupListeners();
        loadActiveSection();
        hasCompletedInitialLoad = true;
        applyStyle();

        TimerManager.ensureSchemaOnce(this);
        DailyStatsAzureSync.pullTemplatesFromAzure(this, (anyUpdated, err) -> runOnUiThread(() -> {
            if (anyUpdated) {
                loadActiveSection();
            }
        }));
    }

    @Override
    protected void onResume() {
        super.onResume();
        if (hasCompletedInitialLoad) {
            reloadActiveSectionLocal();
        }
        applyStyle();
        updateTimersToolbarButton();
    }
'@
    },
    @{
        Find = @'
        btnAddItem = findViewById(R.id.btnDailyStatsAdd);
        btnMenu = findViewById(R.id.btnDailyStatsMenu);
'@
        Replace = @'
        btnTimers = findViewById(R.id.btnDailyStatsTimers);
        btnAddItem = findViewById(R.id.btnDailyStatsAdd);
        btnMenu = findViewById(R.id.btnDailyStatsMenu);
'@
    },
    @{
        Find = @'
        btnMenu.setOnClickListener(this::showToolbarPopupMenu);
'@
        Replace = @'
        if (btnTimers != null) {
            btnTimers.setOnClickListener(v -> {
                Intent intent = new Intent(DailyStatsActivity.this, TimersActivity.class);
                if (TimerManager.getActiveTimersCount(DailyStatsActivity.this) == 0
                        && activeSection != DailyStatSection.GENERAL_STATS) {
                    intent.putExtra(TimersActivity.EXTRA_OPEN_START_DIALOG, true);
                    intent.putExtra(TimersActivity.EXTRA_PRESET_SECTION_ID, activeSection.getId());
                    intent.putExtra(TimersActivity.EXTRA_PRESET_DATE, currentSqlDate);
                }
                startActivity(intent);
            });
        }
        btnMenu.setOnClickListener(this::showToolbarPopupMenu);
'@
    },
    @{
        Find = @'
            @Override public void onMetricClicked(LearningCategory category, LearningSubcategory subcategory,
                                        LearningActivityRow activity, LearningMetric metric) {
                String path = (category.getName().isEmpty() ? activeSection.getDisplayName() : category.getName())
                        + " > " + subcategory.getNumber()
                        + (subcategory.getName().isEmpty() ? "" : ". " + subcategory.getName())
                        + (activity.getName().isEmpty() ? "" : " > " + activity.getName());
                showAddMetricDialog(path, metric);
            }
            @Override public void onGeneralSummaryMetricClicked(String label, LearningMetric metric) { showAddMetricDialog("General stats > " + label, metric); }
'@
        Replace = @'
            @Override public void onMetricClicked(LearningCategory category, LearningSubcategory subcategory,
                                        LearningActivityRow activity, LearningMetric metric) {
                String path = (category.getName().isEmpty() ? activeSection.getDisplayName() : category.getName())
                        + " > " + subcategory.getNumber()
                        + (subcategory.getName().isEmpty() ? "" : ". " + subcategory.getName())
                        + (activity.getName().isEmpty() ? "" : " > " + activity.getName());
                showAddMetricDialog(path, metric, category, subcategory, activity);
            }
            @Override public void onStartTimerClicked(LearningCategory category, LearningSubcategory subcategory,
                                            LearningActivityRow activity, LearningMetric metric) {
                showStartTimerDialogForMetric(category, subcategory, activity, metric);
            }
            @Override public void onGeneralSummaryMetricClicked(String label, LearningMetric metric) { showAddMetricDialog("General stats > " + label, metric, null, null, null); }
'@
    },
    @{
        Find = @'
        } else if (activeSection == DailyStatSection.READING_BOOKS) {
            int totalPages = currentReadingTable.getTotalPages();
            String savedTag = ReadingBooksStorage.hasSavedDay(this, currentSqlDate) ? "Saved" : "Template";
            String tgt = currentReadingTable.getTopTotalTarget();
            String expr = totalPages > 0 ? currentReadingTable.getFormattedPagesExpression() : "0";
            tvSectionStatsInfo.setText(String.format(Locale.getDefault(),
                    "Strony: %s%s | Books: %d (%s)", expr, tgt.isEmpty() ? "" : "/" + tgt,
                    currentReadingTable.getTotalSubcategoryCount(), savedTag));
'@
        Replace = @'
        } else if (activeSection == DailyStatSection.READING_BOOKS) {
            int totalPages = currentReadingTable.getTotalPages();
            int tsMins = currentReadingTable.getTotalTimeStampMinutes();
            String savedTag = ReadingBooksStorage.hasSavedDay(this, currentSqlDate) ? "Saved" : "Template";
            String tgt = currentReadingTable.getTopTotalTarget();
            String expr = totalPages > 0 ? currentReadingTable.getFormattedPagesExpression() : "0";
            String timeTag = tsMins > 0 ? (" | " + StatsDurationParser.formatMinutes(tsMins)) : "";
            tvSectionStatsInfo.setText(String.format(Locale.getDefault(),
                    "Strony: %s%s%s | Books: %d (%s)", expr, tgt.isEmpty() ? "" : "/" + tgt,
                    timeTag, currentReadingTable.getTotalSubcategoryCount(), savedTag));
'@
    },
    @{
        Find = '        styleSectionTabs();'
        Replace = @'
        updateTimersToolbarButton();
        styleSectionTabs();
'@
    },
    @{
        Find = @'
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
'@
        Replace = @'
    private void showAddMetricDialog(String pathTitle, LearningMetric originalMetric) {
        showAddMetricDialog(pathTitle, originalMetric, null, null, null);
    }

    private void showAddMetricDialog(
            String pathTitle,
            LearningMetric originalMetric,
            @Nullable LearningCategory cat,
            @Nullable LearningSubcategory sub,
            @Nullable LearningActivityRow act) {
        View dialogView = getLayoutInflater().inflate(R.layout.dialog_add_learning_time, null);

        TextView tvPath = dialogView.findViewById(R.id.tvAddLearningPath);
        TextView tvPreview = dialogView.findViewById(R.id.tvAddLearningPreview);
        Button btnStartTimer = dialogView.findViewById(R.id.btnStartTimerForMetric);
        View llTimeStampsSection = dialogView.findViewById(R.id.llTimeStampsSection);
        Button btnAddTimeStampRange = dialogView.findViewById(R.id.btnAddTimeStampRange);
        LinearLayout llTimeStampsList = dialogView.findViewById(R.id.llTimeStampsList);
        View llEntriesChipsSection = dialogView.findViewById(R.id.llEntriesChipsSection);
        LinearLayout llEntriesChipsList = dialogView.findViewById(R.id.llEntriesChipsList);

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

        boolean supportsTimersAndStamps = (activeSection != DailyStatSection.GENERAL_STATS);
        if (llTimeStampsSection != null) {
            llTimeStampsSection.setVisibility(supportsTimersAndStamps ? View.VISIBLE : View.GONE);
        }
        if (btnStartTimer != null) {
            if (supportsTimersAndStamps && sub != null) {
                btnStartTimer.setVisibility(View.VISIBLE);
                int secCol = TimerManager.getSectionTimerColor(this, activeSection);
                styleCompactControlButton(btnStartTimer, secCol, getContrastTextForColor(secCol));
            } else {
                btnStartTimer.setVisibility(View.GONE);
            }
        }

        final boolean[] isUpdatingFromCode = {false};

        final Runnable[] refreshHolder = new Runnable[1];
        refreshHolder[0] = () -> {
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

            int pText = AppSettings.getAppColorByKey(this, AppColorConfig.KEY_PRIMARY_TEXT);
            int sText = AppSettings.getAppColorByKey(this, AppColorConfig.KEY_SECONDARY_TEXT);
            int chipBg = AppSettings.getAppColorByKey(this, AppColorConfig.KEY_SCREEN_BG);
            int accentCol = AppSettings.getAppColorByKey(this, AppColorConfig.KEY_ACCENT);
            int delCol = AppSettings.getAppColorByKey(this, AppColorConfig.KEY_BTN_DELETE);
            float density = getResources().getDisplayMetrics().density;

            if (llTimeStampsList != null) {
                llTimeStampsList.removeAllViews();
                for (int i = 0; i < draft.getTimeStamps().size(); i++) {
                    final int idx = i;
                    TimeStampInterval ts = draft.getTimeStamps().get(i);
                    LinearLayout row = new LinearLayout(this);
                    row.setOrientation(LinearLayout.HORIZONTAL);
                    row.setGravity(Gravity.CENTER_VERTICAL);
                    LinearLayout.LayoutParams rLp = new LinearLayout.LayoutParams(
                            LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT);
                    rLp.bottomMargin = Math.round(4 * density);
                    row.setLayoutParams(rLp);

                    Button btnS = new Button(this);
                    btnS.setText(ts.getStartFormatted());
                    btnS.setTextSize(11f);
                    btnS.setMinWidth(0); btnS.setMinimumWidth(0); btnS.setMinHeight(0); btnS.setMinimumHeight(0);
                    btnS.setPadding(Math.round(8 * density), Math.round(4 * density), Math.round(8 * density), Math.round(4 * density));
                    styleCompactControlButton(btnS, chipBg, pText);
                    btnS.setOnClickListener(v -> openMaterialTimePicker("Edit Start Time", ts.getStartHour(), ts.getStartMinute(), (h, m) -> {
                        ts.setStartTime(h, m);
                        isUpdatingFromCode[0] = true; etCustomRaw.setText(""); isUpdatingFromCode[0] = false;
                        draft.setCustomText(null);
                        refreshHolder[0].run();
                    }));
                    row.addView(btnS);

                    TextView tvDash = new TextView(this);
                    tvDash.setText(" - ");
                    tvDash.setTextColor(pText);
                    row.addView(tvDash);

                    Button btnE = new Button(this);
                    btnE.setText(ts.getEndFormatted());
                    btnE.setTextSize(11f);
                    btnE.setMinWidth(0); btnE.setMinimumWidth(0); btnE.setMinHeight(0); btnE.setMinimumHeight(0);
                    btnE.setPadding(Math.round(8 * density), Math.round(4 * density), Math.round(8 * density), Math.round(4 * density));
                    styleCompactControlButton(btnE, chipBg, pText);
                    btnE.setOnClickListener(v -> openMaterialTimePicker("Edit Stop Time", ts.getEndHour(), ts.getEndMinute(), (h, m) -> {
                        ts.setEndTime(h, m);
                        isUpdatingFromCode[0] = true; etCustomRaw.setText(""); isUpdatingFromCode[0] = false;
                        draft.setCustomText(null);
                        refreshHolder[0].run();
                    }));
                    row.addView(btnE);

                    Button btnDur = new Button(this);
                    btnDur.setText("= " + StatsDurationParser.formatMinutes(ts.getDurationMinutes()));
                    btnDur.setAllCaps(false);
                    btnDur.setTextSize(11f);
                    btnDur.setMinWidth(0); btnDur.setMinimumWidth(0); btnDur.setMinHeight(0); btnDur.setMinimumHeight(0);
                    btnDur.setPadding(Math.round(8 * density), Math.round(4 * density), Math.round(8 * density), Math.round(4 * density));
                    LinearLayout.LayoutParams dLp = new LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f);
                    dLp.setMargins(Math.round(4 * density), 0, Math.round(4 * density), 0);
                    btnDur.setLayoutParams(dLp);
                    styleCompactControlButton(btnDur, chipBg, accentCol);
                    btnDur.setOnClickListener(v -> showEditTimeStampMinutesDialog(ts, () -> {
                        isUpdatingFromCode[0] = true; etCustomRaw.setText(""); isUpdatingFromCode[0] = false;
                        draft.setCustomText(null);
                        refreshHolder[0].run();
                    }));
                    row.addView(btnDur);

                    Button btnDel = new Button(this);
                    btnDel.setText("\u2715");
                    btnDel.setTextSize(11f);
                    btnDel.setMinWidth(0); btnDel.setMinimumWidth(0); btnDel.setMinHeight(0); btnDel.setMinimumHeight(0);
                    btnDel.setPadding(Math.round(8 * density), Math.round(4 * density), Math.round(8 * density), Math.round(4 * density));
                    styleCompactControlButton(btnDel, delCol, Color.WHITE);
                    btnDel.setOnClickListener(v -> {
                        draft.getTimeStamps().remove(idx);
                        refreshHolder[0].run();
                    });
                    row.addView(btnDel);

                    llTimeStampsList.addView(row);
                }
            }

            if (llEntriesChipsSection != null && llEntriesChipsList != null) {
                llEntriesChipsList.removeAllViews();
                List<Integer> entries = draft.getEntries();
                llEntriesChipsSection.setVisibility(entries.isEmpty() ? View.GONE : View.VISIBLE);
                for (int i = 0; i < entries.size(); i++) {
                    final int idx = i;
                    int val = entries.get(i);
                    LinearLayout row = new LinearLayout(this);
                    row.setOrientation(LinearLayout.HORIZONTAL);
                    row.setGravity(Gravity.CENTER_VERTICAL);
                    LinearLayout.LayoutParams rLp = new LinearLayout.LayoutParams(
                            LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT);
                    rLp.bottomMargin = Math.round(3 * density);
                    row.setLayoutParams(rLp);

                    TextView tvVal = new TextView(this);
                    tvVal.setText("Entry #" + (i + 1) + ": " + draft.formatTerm(val));
                    tvVal.setTextColor(pText);
                    tvVal.setTextSize(12f);
                    tvVal.setLayoutParams(new LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f));
                    row.addView(tvVal);

                    Button btnEdit = new Button(this);
                    btnEdit.setText("Edit");
                    btnEdit.setAllCaps(false);
                    btnEdit.setTextSize(10.5f);
                    btnEdit.setMinWidth(0); btnEdit.setMinimumWidth(0); btnEdit.setMinHeight(0); btnEdit.setMinimumHeight(0);
                    btnEdit.setPadding(Math.round(8 * density), Math.round(3 * density), Math.round(8 * density), Math.round(3 * density));
                    styleCompactControlButton(btnEdit, chipBg, accentCol);
                    btnEdit.setOnClickListener(v -> showEditIntValueDialog("Edit Entry #" + (idx + 1), val, newVal -> {
                        if (newVal <= 0) {
                            draft.getEntries().remove(idx);
                        } else {
                            draft.getEntries().set(idx, newVal);
                        }
                        isUpdatingFromCode[0] = true; etCustomRaw.setText(""); isUpdatingFromCode[0] = false;
                        draft.setCustomText(null);
                        refreshHolder[0].run();
                    }));
                    LinearLayout.LayoutParams eLp = new LinearLayout.LayoutParams(
                            LinearLayout.LayoutParams.WRAP_CONTENT, LinearLayout.LayoutParams.WRAP_CONTENT);
                    eLp.rightMargin = Math.round(4 * density);
                    btnEdit.setLayoutParams(eLp);
                    row.addView(btnEdit);

                    Button btnDel = new Button(this);
                    btnDel.setText("\u2715");
                    btnDel.setTextSize(10.5f);
                    btnDel.setMinWidth(0); btnDel.setMinimumWidth(0); btnDel.setMinHeight(0); btnDel.setMinimumHeight(0);
                    btnDel.setPadding(Math.round(8 * density), Math.round(3 * density), Math.round(8 * density), Math.round(3 * density));
                    styleCompactControlButton(btnDel, delCol, Color.WHITE);
                    btnDel.setOnClickListener(v -> {
                        draft.getEntries().remove(idx);
                        refreshHolder[0].run();
                    });
                    row.addView(btnDel);

                    llEntriesChipsList.addView(row);
                }
            }
        };
        Runnable refreshDialogUi = refreshHolder[0];

        if (btnAddTimeStampRange != null) {
            styleCompactControlButton(btnAddTimeStampRange,
                    TimerManager.getSectionTimerColor(this, activeSection),
                    getContrastTextForColor(TimerManager.getSectionTimerColor(this, activeSection)));
            btnAddTimeStampRange.setOnClickListener(v -> {
                Calendar nowCal = Calendar.getInstance();
                Calendar startCal = (Calendar) nowCal.clone();
                startCal.add(Calendar.MINUTE, -20);
                openMaterialTimePicker("Select Start Time (hh:mm)",
                        startCal.get(Calendar.HOUR_OF_DAY), startCal.get(Calendar.MINUTE),
                        (sh, sm) -> openMaterialTimePicker("Select Stop Time (hh:mm)",
                                nowCal.get(Calendar.HOUR_OF_DAY), nowCal.get(Calendar.MINUTE),
                                (eh, em) -> {
                                    draft.addTimeStamp(new TimeStampInterval(sh, sm, eh, em));
                                    isUpdatingFromCode[0] = true; etCustomRaw.setText(""); isUpdatingFromCode[0] = false;
                                    refreshDialogUi.run();
                                }));
            });
        }

        refreshDialogUi.run();
'@
    },
    @{
        Find = @'
                    originalMetric.setType(draft.getType());
                    originalMetric.setTarget(draft.getTarget());
                    originalMetric.getEntries().clear();
                    originalMetric.getEntries().addAll(draft.getEntries());
                    originalMetric.setCustomText(draft.getCustomText());
'@
        Replace = @'
                    originalMetric.setType(draft.getType());
                    originalMetric.setTarget(draft.getTarget());
                    originalMetric.getEntries().clear();
                    originalMetric.getEntries().addAll(draft.getEntries());
                    originalMetric.getTimeStamps().clear();
                    originalMetric.getTimeStamps().addAll(draft.getTimeStamps());
                    originalMetric.setCustomText(draft.getCustomText());
'@
    },
    @{
        Find = @'
        dialog.show();
        ThemeHelper.styleAlertDialog(dialog);
        int primaryText = AppSettings.getAppColorByKey(this, AppColorConfig.KEY_PRIMARY_TEXT);
        int secondaryText = AppSettings.getAppColorByKey(this, AppColorConfig.KEY_SECONDARY_TEXT);
        tvPath.setTextColor(primaryText);
        ((TextView) dialogView.findViewById(R.id.tvAddLearningModeLabel)).setTextColor(primaryText);
        ((TextView) dialogView.findViewById(R.id.tvQuickTimeLabel)).setTextColor(secondaryText);
        styleDialogEditTexts(etHours, etMinutes, etNumVal, etTarget, etCustomRaw);
    }
'@
        Replace = @'
        if (btnStartTimer != null) {
            btnStartTimer.setOnClickListener(v -> {
                dialog.dismiss();
                showStartTimerDialogForMetric(cat, sub, act, originalMetric);
            });
        }

        dialog.show();
        ThemeHelper.styleAlertDialog(dialog);
        int primaryText = AppSettings.getAppColorByKey(this, AppColorConfig.KEY_PRIMARY_TEXT);
        int secondaryText = AppSettings.getAppColorByKey(this, AppColorConfig.KEY_SECONDARY_TEXT);
        tvPath.setTextColor(primaryText);
        ((TextView) dialogView.findViewById(R.id.tvAddLearningModeLabel)).setTextColor(primaryText);
        ((TextView) dialogView.findViewById(R.id.tvQuickTimeLabel)).setTextColor(secondaryText);
        TextView tvTsLbl = dialogView.findViewById(R.id.tvTimeStampsSectionLabel);
        if (tvTsLbl != null) tvTsLbl.setTextColor(primaryText);
        TextView tvChipsLbl = dialogView.findViewById(R.id.tvEntriesChipsLabel);
        if (tvChipsLbl != null) tvChipsLbl.setTextColor(secondaryText);
        styleDialogEditTexts(etHours, etMinutes, etNumVal, etTarget, etCustomRaw);
    }
'@
    },
    @{
        Find = @'
        GeneralStatsSyncHelper.syncGamingIntoGeneralStats(gamingTable, currentGeneralTable);
        DailyStatsAzureSync.pushSectionDebounced(this, currentSqlDate, DailyStatSection.GENERAL_STATS, currentGeneralTable);
    }
}
'@
        Replace = @'
        GeneralStatsSyncHelper.syncGamingIntoGeneralStats(gamingTable, currentGeneralTable);
        DailyStatsAzureSync.pushSectionDebounced(this, currentSqlDate, DailyStatSection.GENERAL_STATS, currentGeneralTable);
    }

    private interface OnTimePickedCallback {
        void onPicked(int hour, int minute);
    }

    private interface OnIntPickedCallback {
        void onPicked(int value);
    }

    private void openMaterialTimePicker(String title, int initHour, int initMinute, OnTimePickedCallback cb) {
        MaterialTimePicker picker = new MaterialTimePicker.Builder()
                .setTimeFormat(TimeFormat.CLOCK_24H)
                .setInputMode(MaterialTimePicker.INPUT_MODE_CLOCK)
                .setHour(Math.max(0, Math.min(23, initHour)))
                .setMinute(Math.max(0, Math.min(59, initMinute)))
                .setTitleText(title)
                .setPositiveButtonText("Confirm selection")
                .setNegativeButtonText("Dismiss picker")
                .build();

        picker.addOnPositiveButtonClickListener(v -> {
            if (cb != null) cb.onPicked(picker.getHour(), picker.getMinute());
        });
        picker.show(getSupportFragmentManager(), "DAILY_STATS_TIME_PICKER");
    }

    private void showEditTimeStampMinutesDialog(TimeStampInterval ts, Runnable onUpdated) {
        int pad = Math.round(16 * getResources().getDisplayMetrics().density);
        EditText et = new EditText(this);
        et.setInputType(InputType.TYPE_CLASS_NUMBER);
        et.setText(String.valueOf(ts.getDurationMinutes()));
        et.setSelection(et.getText().length());
        et.setPadding(pad, pad, pad, pad);

        int autoMins = ts.computeRawMinutes();
        AlertDialog dlg = new AlertDialog.Builder(this)
                .setTitle("Edit Duration (" + ts.getRangeFormatted() + ")")
                .setMessage("Minutes (calculated: " + autoMins + "'):")
                .setView(et)
                .setPositiveButton("Save", (d, w) -> {
                    int m = parseSafeInt(et.getText().toString());
                    ts.setDurationMinutes(m);
                    if (onUpdated != null) onUpdated.run();
                })
                .setNeutralButton("Auto (" + autoMins + "')", (d, w) -> {
                    ts.recalculateDurationFromTimes();
                    if (onUpdated != null) onUpdated.run();
                })
                .setNegativeButton("Cancel", null)
                .create();
        dlg.show();
        ThemeHelper.styleAlertDialog(dlg);
        styleDialogEditTexts(et);
    }

    private void showEditIntValueDialog(String title, int initialVal, OnIntPickedCallback cb) {
        int pad = Math.round(16 * getResources().getDisplayMetrics().density);
        EditText et = new EditText(this);
        et.setInputType(InputType.TYPE_CLASS_NUMBER);
        et.setText(String.valueOf(initialVal));
        et.setSelection(et.getText().length());
        et.setPadding(pad, pad, pad, pad);

        AlertDialog dlg = new AlertDialog.Builder(this)
                .setTitle(title)
                .setView(et)
                .setPositiveButton("Save", (d, w) -> {
                    if (cb != null) cb.onPicked(parseSafeInt(et.getText().toString()));
                })
                .setNegativeButton("Cancel", null)
                .create();
        dlg.show();
        ThemeHelper.styleAlertDialog(dlg);
        styleDialogEditTexts(et);
    }

    private void showStartTimerDialogForMetric(
            @Nullable LearningCategory cat,
            @Nullable LearningSubcategory sub,
            @Nullable LearningActivityRow act,
            LearningMetric metric) {
        if (activeSection == DailyStatSection.GENERAL_STATS) return;

        onStructuredTableMutated();

        StringBuilder labelSb = new StringBuilder();
        if (sub != null) {
            if (!sub.getNumber().trim().isEmpty()) labelSb.append(sub.getNumber()).append(". ");
            labelSb.append(sub.getName().trim().isEmpty() && cat != null ? cat.getName() : sub.getName());
        } else if (cat != null) {
            labelSb.append(cat.getName());
        } else {
            labelSb.append(activeSection.getDisplayName());
        }
        if (act != null && !act.getName().trim().isEmpty()) {
            labelSb.append(" > ").append(act.getName().trim());
        }
        final String title = labelSb.toString();

        int pad = Math.round(16 * getResources().getDisplayMetrics().density);
        LinearLayout ll = new LinearLayout(this);
        ll.setOrientation(LinearLayout.VERTICAL);
        ll.setPadding(pad, pad, pad, pad);

        TextView tvInfo = new TextView(this);
        tvInfo.setText(activeSection.getDisplayName() + " \u2022 " + currentSqlDate + "\n" + title);
        tvInfo.setPadding(0, 0, 0, pad / 2);
        ll.addView(tvInfo);

        LinearLayout modeRow = new LinearLayout(this);
        modeRow.setOrientation(LinearLayout.HORIZONTAL);
        Button btnStopwatch = new Button(this);
        btnStopwatch.setText("Count-Up");
        btnStopwatch.setAllCaps(false);
        btnStopwatch.setLayoutParams(new LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f));
        Button btnCountdown = new Button(this);
        btnCountdown.setText("Countdown");
        btnCountdown.setAllCaps(false);
        btnCountdown.setLayoutParams(new LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f));
        modeRow.addView(btnStopwatch);
        modeRow.addView(btnCountdown);
        ll.addView(modeRow);

        int defMins = (metric.getType() == LearningMetric.MetricType.TIME && metric.parseGoalValue() > 0)
                ? metric.parseGoalValue() : 20;
        LinearLayout durRow = new LinearLayout(this);
        durRow.setOrientation(LinearLayout.HORIZONTAL);
        durRow.setPadding(0, pad / 2, 0, 0);
        EditText etHrs = new EditText(this);
        etHrs.setHint("Hours");
        etHrs.setInputType(InputType.TYPE_CLASS_NUMBER);
        etHrs.setText(String.valueOf(defMins / 60));
        etHrs.setLayoutParams(new LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f));
        EditText etMin = new EditText(this);
        etMin.setHint("Minutes");
        etMin.setInputType(InputType.TYPE_CLASS_NUMBER);
        etMin.setText(String.valueOf(defMins % 60));
        etMin.setLayoutParams(new LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f));
        durRow.addView(etHrs);
        durRow.addView(etMin);
        ll.addView(durRow);

        final boolean[] isCountdown = {true};
        int secColor = TimerManager.getSectionTimerColor(this, activeSection);
        Runnable refresh = () -> {
            durRow.setVisibility(isCountdown[0] ? View.VISIBLE : View.GONE);
            styleCompactControlButton(btnStopwatch, !isCountdown[0] ? secColor : Color.parseColor("#E0E0E0"),
                    !isCountdown[0] ? getContrastTextForColor(secColor) : Color.BLACK);
            styleCompactControlButton(btnCountdown, isCountdown[0] ? secColor : Color.parseColor("#E0E0E0"),
                    isCountdown[0] ? getContrastTextForColor(secColor) : Color.BLACK);
        };
        refresh.run();
        btnStopwatch.setOnClickListener(v -> { isCountdown[0] = false; refresh.run(); });
        btnCountdown.setOnClickListener(v -> { isCountdown[0] = true; refresh.run(); });

        AlertDialog dlg = new AlertDialog.Builder(this)
                .setTitle("Start Timer")
                .setView(ll)
                .setPositiveButton("Start", (d, w) -> {
                    long targetMs = 0L;
                    if (isCountdown[0]) {
                        int mins = parseSafeInt(etHrs.getText().toString()) * 60 + parseSafeInt(etMin.getText().toString());
                        if (mins <= 0) mins = 20;
                        targetMs = mins * 60_000L;
                    } else if (defMins > 0) {
                        targetMs = defMins * 60_000L;
                    }

                    TimerSession created = TimerManager.startNewTimer(
                            this,
                            activeSection,
                            currentSqlDate,
                            cat != null ? cat.getName() : "",
                            sub != null ? sub.getNumber() : "",
                            sub != null ? sub.getName() : "",
                            act != null ? act.getName() : "",
                            metric != null ? metric.getId() : "",
                            title,
                            isCountdown[0],
                            targetMs
                    );
                    updateTimersToolbarButton();
                    Intent intent = new Intent(DailyStatsActivity.this, TimersActivity.class);
                    intent.putExtra(TimersActivity.EXTRA_FOCUS_TIMER_ID, created.getId());
                    startActivity(intent);
                })
                .setNegativeButton("Cancel", null)
                .create();
        dlg.show();
        ThemeHelper.styleAlertDialog(dlg);
        styleDialogLabels(tvInfo);
        styleDialogEditTexts(etHrs, etMin);
    }

    private void updateTimersToolbarButton() {
        if (btnTimers == null) return;
        int count = TimerManager.getActiveTimersCount(this);
        btnTimers.setText(count > 0 ? ("\u23F1 " + count) : "\u23F1");
        int col = TimerManager.getSectionTimerColor(this, activeSection);
        styleCompactControlButton(btnTimers, col, getContrastTextForColor(col));
    }

    private int getContrastTextForColor(int bgColor) {
        double darkness = 1 - (0.299 * Color.red(bgColor)
                + 0.587 * Color.green(bgColor)
                + 0.114 * Color.blue(bgColor)) / 255.0;
        return darkness > 0.45 ? Color.WHITE : Color.BLACK;
    }

    private void reloadActiveSectionLocal() {
        if (activeSection == DailyStatSection.GENERAL_STATS) {
            currentGeneralTable = GeneralStatsStorage.loadTable(this, currentSqlDate);
            generalAdapter.setTable(currentGeneralTable, currentSqlDate);
        } else if (activeSection == DailyStatSection.LEARNING) {
            currentLearningTable = LearningExcelStorage.loadTable(this, currentSqlDate);
            learningAdapter.setTable(currentLearningTable, currentSqlDate);
        } else if (activeSection == DailyStatSection.READING_BOOKS) {
            currentReadingTable = ReadingBooksStorage.loadTable(this, currentSqlDate);
            readingAdapter.setTable(currentReadingTable, currentSqlDate);
        } else if (activeSection == DailyStatSection.HOBBY) {
            currentHobbyTable = HobbyStorage.loadTable(this, currentSqlDate);
            hobbyAdapter.setTable(currentHobbyTable, currentSqlDate);
        } else {
            currentGamingTable = GamingStorage.loadTable(this, currentSqlDate);
            gamingAdapter.setTable(currentGamingTable, currentSqlDate);
        }
        updateHeaderAndSectionButtons();
    }
}
'@
    }
)

# ==============================================================================
# 5. PATCH UNIT TESTS (DailyStatsToolsTest.java)
# ==============================================================================
Patch-ProjectFile -RelativePath "test\java\com\lukaszjag\diet_tracker_android\DailyStatsToolsTest.java" -Replacements @(
    @{
        Find = @'
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.StatsDurationParser;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.cloud.DailyStatsAzureSync;
'@
        Replace = @'
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.StatsDurationParser;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.TimeStampInterval;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.timer.TimerSession;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.cloud.DailyStatsAzureSync;
'@
    },
    @{
        Find = @'
    @Test
    public void legacyDashStrippingPreservesContent() {
        assertEquals("1 - Java ecosystem", DailyStatsStorage.stripLongDashes("1 -------------------------------------------------------------------- Java ecosystem"));
    }
}
'@
        Replace = @'
    @Test
    public void legacyDashStrippingPreservesContent() {
        assertEquals("1 - Java ecosystem", DailyStatsStorage.stripLongDashes("1 -------------------------------------------------------------------- Java ecosystem"));
    }

    @Test
    public void timeStampIntervalCalculatesSumAndModifiesCleanly() {
        TimeStampInterval ts1 = new TimeStampInterval(8, 10, 8, 35);
        assertEquals("08:10 - 08:35", ts1.getRangeFormatted());
        assertEquals(25, ts1.getDurationMinutes());

        ts1.setEndTime(8, 45);
        assertEquals(35, ts1.getDurationMinutes());

        TimeStampInterval midnight = new TimeStampInterval(23, 50, 0, 15);
        assertEquals(25, midnight.getDurationMinutes());

        LearningMetric metric = new LearningMetric(LearningMetric.MetricType.TIME, "1\"");
        metric.addTimeStamp(ts1);
        metric.addTimeStamp(new TimeStampInterval(10, 0, 10, 25));
        assertEquals(60, metric.getLoggedMinutes());
        assertEquals("08:10 - 08:45 (35') + 10:00 - 10:25 (25') = 1\"/1\"", metric.getDisplayText());

        LearningMetric roundTrip = LearningMetric.fromJsonObject(metric.toJsonObject());
        assertEquals(2, roundTrip.getTimeStamps().size());
        assertEquals(60, roundTrip.getLoggedMinutes());
    }

    @Test
    public void timerSessionPauseSplitsIntoTimestampGroupsAndBuildsSql() {
        TimerSession session = new TimerSession(
                DailyStatSection.LEARNING, "2026-12-28", "1 - Java ecosystem", "1", "Java", "P+R",
                "m-1", "1. Java > P+R", true, 20 * 60_000L);

        long t0 = 1766905800000L;
        session.startOrResume(t0);
        session.pause(t0 + 15 * 60_000L);
        session.startOrResume(t0 + 25 * 60_000L);

        List<TimeStampInterval> intervals = session.stopAndExtractIntervals(t0 + 40 * 60_000L);
        assertEquals(2, intervals.size());
        assertEquals(15, intervals.get(0).getDurationMinutes());
        assertEquals(15, intervals.get(1).getDurationMinutes());

        String timerSql = DailyStatsQueryMaker.upsertTimerQuery(session);
        assertTrue(timerSql.contains("daily_stats_timers"));
        assertTrue(timerSql.contains("1. Java > P+R"));

        LearningExcelTable learning = LearningExcelTemplateProvider.buildDefaultExcelTable();
        learning.getCategories().get(0).getSubcategories().get(0).getActivities().get(1).getMetrics().get(0)
                .addTimeStamp(intervals.get(0));
        List<DailyStatsQueryMaker.TimeStampLogRow> tsLogs =
                DailyStatsAzureSync.extractTimeStampLogs(DailyStatSection.LEARNING, learning);
        assertEquals(1, tsLogs.size());

        String fullSql = DailyStatsQueryMaker.upsertDayAndLogsQuery(
                "2026-12-28", DailyStatSection.LEARNING, learning,
                DailyStatsAzureSync.extractItemLogRows(DailyStatSection.LEARNING, learning),
                tsLogs, 1766908200000L);
        assertTrue(fullSql.contains("daily_stats_timestamps"));
    }
}
'@
    }
)

Write-Host ""
Write-Host "ALL PART 2 CHANGES APPLIED SUCCESSFULLY!" -ForegroundColor Green
Write-Host "Backups saved in: $BackupDir" -ForegroundColor Yellow
Write-Host "Optional manual SQL file (also auto-created at runtime): $(Join-Path $ScriptDir 'create_daily_stats_timestamps_and_timers.sql')" -ForegroundColor Cyan

