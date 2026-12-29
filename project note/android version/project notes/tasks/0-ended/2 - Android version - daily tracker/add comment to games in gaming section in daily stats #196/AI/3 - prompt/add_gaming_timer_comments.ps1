# Run from:
# F:\Linux-Windows-Files\1-learning\1-Java-Ecosystem\1-Projects\Diet_Tracker\Diet-Tracker\projects\Android-version\powershell-scripts\current
# Target root:
# F:\Linux-Windows-Files\1-learning\1-Java-Ecosystem\1-Projects\Diet_Tracker\Diet-Tracker\projects\Android-version\app\src

$ErrorActionPreference = "Stop"

$scriptDir = if ($PSScriptRoot) { $PSScriptRoot } else { (Get-Location).Path }
$relativeSrcRoot = [System.IO.Path]::GetFullPath((Join-Path $scriptDir "..\..\app\src"))
$explicitSrcRoot = "F:\Linux-Windows-Files\1-learning\1-Java-Ecosystem\1-Projects\Diet_Tracker\Diet-Tracker\projects\Android-version\app\src"

if (Test-Path $relativeSrcRoot) {
    $srcRoot = $relativeSrcRoot
} elseif (Test-Path $explicitSrcRoot) {
    $srcRoot = $explicitSrcRoot
} else {
    throw "Could not find app\src directory at '$relativeSrcRoot' or '$explicitSrcRoot'."
}

$utf8NoBom = New-Object System.Text.UTF8Encoding($false)

# Pre-flight check: verify add_gaming_comments.ps1 was already applied
$subcatCheckPath = Join-Path $srcRoot "main\java\com\lukaszjag\diet_tracker_android\tools\daily_stats_tools\learning\LearningSubcategory.java"
if (-not (Test-Path $subcatCheckPath)) {
    throw "LearningSubcategory.java not found at $subcatCheckPath"
}
$subcatCheckText = [System.IO.File]::ReadAllText($subcatCheckPath, $utf8NoBom)
if (-not $subcatCheckText.Contains("getComment()")) {
    throw "Prerequisite missing: please run add_gaming_comments.ps1 first (LearningSubcategory.getComment() not found)."
}

$timestamp = Get-Date -Format "yyyyMMdd_HHmmss"
$backupRoot = Join-Path $scriptDir ("backups\gaming_timer_comments_" + $timestamp)
New-Item -ItemType Directory -Path $backupRoot -Force | Out-Null

$backedUpFiles = New-Object System.Collections.Generic.List[object]

function Backup-TargetFile {
    param(
        [string]$RelativePath,
        [string]$FullPath
    )
    $already = $backedUpFiles | Where-Object { $_.FullPath -eq $FullPath }
    if ($null -eq $already) {
        $backupPath = Join-Path $backupRoot $RelativePath
        $backupDir = Split-Path -Parent $backupPath
        if (-not (Test-Path $backupDir)) {
            New-Item -ItemType Directory -Path $backupDir -Force | Out-Null
        }
        Copy-Item -Path $FullPath -Destination $backupPath -Force
        $backedUpFiles.Add([PSCustomObject]@{
            FullPath   = $FullPath
            BackupPath = $backupPath
        })
    }
}

function Restore-AllBackups {
    foreach ($entry in $backedUpFiles) {
        if (Test-Path $entry.BackupPath) {
            Copy-Item -Path $entry.BackupPath -Destination $entry.FullPath -Force
        }
    }
}

function Apply-FilePatch {
    param(
        [string]$RelativePath,
        [array]$Replacements
    )

    $fullPath = Join-Path $srcRoot $RelativePath
    if (-not (Test-Path $fullPath)) {
        throw "Target file not found: $fullPath"
    }

    $rawText = [System.IO.File]::ReadAllText($fullPath, $utf8NoBom)
    $usesCrLf = $rawText.Contains("`r`n")
    $normalized = $rawText.Replace("`r`n", "`n")

    Backup-TargetFile -RelativePath $RelativePath -FullPath $fullPath

    $appliedCount = 0
    $skippedCount = 0

    foreach ($rep in $Replacements) {
        $oldNorm = $rep.Old.Replace("`r`n", "`n")
        $newNorm = $rep.New.Replace("`r`n", "`n")

        if ($normalized.Contains($oldNorm)) {
            $firstIdx = $normalized.IndexOf($oldNorm, [System.StringComparison]::Ordinal)
            $secondIdx = $normalized.IndexOf($oldNorm, $firstIdx + $oldNorm.Length, [System.StringComparison]::Ordinal)
            if ($secondIdx -ge 0) {
                throw "Ambiguous patch anchor '$($rep.Name)' in $RelativePath (matched multiple locations)."
            }
            $normalized = $normalized.Substring(0, $firstIdx) + $newNorm + $normalized.Substring($firstIdx + $oldNorm.Length)
            $appliedCount++
        } elseif ($normalized.Contains($newNorm)) {
            $skippedCount++
        } else {
            throw "Patch anchor '$($rep.Name)' not found in $RelativePath."
        }
    }

    $finalText = if ($usesCrLf) { $normalized.Replace("`n", "`r`n") } else { $normalized }
    [System.IO.File]::WriteAllText($fullPath, $finalText, $utf8NoBom)

    Write-Host ("[OK] {0} (applied: {1}, already present: {2})" -f $RelativePath, $appliedCount, $skippedCount) -ForegroundColor Green
}

Write-Host "Using app\src root: $srcRoot" -ForegroundColor Cyan
Write-Host "Backups saved to:   $backupRoot" -ForegroundColor Cyan

try {
    # =========================================================================
    # 1. TimerSession.java
    # =========================================================================
    Apply-FilePatch -RelativePath "main\java\com\lukaszjag\diet_tracker_android\tools\daily_stats_tools\timer\TimerSession.java" -Replacements @(
        @{
            Name = "Add comment field and constructors to TimerSession"
            Old  = @'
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
'@
            New  = @'
    private long initialStartEpochMs;
    private long currentSegmentStartEpochMs;
    private boolean running;
    private final List<TimerSegment> completedSegments = new ArrayList<>();
    private String comment;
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
                Math.max(0L, targetDurationMillis), 0L, 0L, false, null, "", System.currentTimeMillis());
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
        this(id, section, sqlDate, categoryName, subcategoryNumber,
                subcategoryName, activityName, metricId, title, countDownMode,
                targetDurationMillis, initialStartEpochMs, currentSegmentStartEpochMs,
                running, completedSegments, "", lastUpdatedMs);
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
            String comment,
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
        this.comment = comment != null ? comment : "";
        this.lastUpdatedMs = lastUpdatedMs;
    }
'@
        },
        @{
            Name = "Add getComment and setComment to TimerSession"
            Old  = @'
    public List<TimerSegment> getCompletedSegments() { return completedSegments; }
    public long getLastUpdatedMs() { return lastUpdatedMs; }
'@
            New  = @'
    public List<TimerSegment> getCompletedSegments() { return completedSegments; }
    public String getComment() { return comment != null ? comment : ""; }
    public void setComment(String comment) {
        this.comment = comment != null ? comment : "";
        this.lastUpdatedMs = System.currentTimeMillis();
    }
    public long getLastUpdatedMs() { return lastUpdatedMs; }
'@
        },
        @{
            Name = "Serialize comment in TimerSession.toJsonObject"
            Old  = @'
            obj.put("running", running);
            obj.put("lastUpdatedMs", lastUpdatedMs);
'@
            New  = @'
            obj.put("running", running);
            if (comment != null && !comment.isEmpty()) {
                obj.put("comment", comment);
            }
            obj.put("lastUpdatedMs", lastUpdatedMs);
'@
        },
        @{
            Name = "Deserialize and copy comment in TimerSession"
            Old  = @'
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
'@
            New  = @'
        boolean isRun = obj.optBoolean("running", false);
        String comment = (!obj.has("comment") || obj.isNull("comment"))
                ? "" : obj.optString("comment", "");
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
                title, countDown, targetMs, initStart, curStart, isRun, segs, comment, updated);
    }

    public TimerSession copy() {
        List<TimerSegment> segs = new ArrayList<>(completedSegments.size());
        for (TimerSegment s : completedSegments) {
            segs.add(new TimerSegment(s.getStartEpochMs(), s.getEndEpochMs()));
        }
        return new TimerSession(id, section, sqlDate, categoryName, subcategoryNumber,
                subcategoryName, activityName, metricId, title, countDownMode, targetDurationMillis,
                initialStartEpochMs, currentSegmentStartEpochMs, running, segs, comment, lastUpdatedMs);
    }
'@
        }
    )

    # =========================================================================
    # 2. TimerManager.java
    # =========================================================================
    Apply-FilePatch -RelativePath "main\java\com\lukaszjag\diet_tracker_android\tools\daily_stats_tools\timer\TimerManager.java" -Replacements @(
        @{
            Name = "Support initialComment in startNewTimer"
            Old  = @'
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
'@
            New  = @'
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
        return startNewTimer(context, section, sqlDate, categoryName, subcategoryNumber,
                subcategoryName, activityName, metricId, title, countDownMode, targetDurationMillis, null);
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
            long targetDurationMillis,
            String initialComment) {

        ensureLoaded(context);
        String safeDate = (sqlDate != null && !sqlDate.trim().isEmpty())
                ? sqlDate.trim() : MyDate.getCurrentDayInSQLFormat();

        TimerSession session = new TimerSession(
                section, safeDate, categoryName, subcategoryNumber,
                subcategoryName, activityName, metricId, title,
                countDownMode, targetDurationMillis);

        if (section == DailyStatSection.GAMING) {
            if (initialComment != null) {
                String clean = initialComment.trim();
                session.setComment(clean);
                syncTimerCommentToGamingStorage(context, session);
            } else {
                LearningExcelTable gamingTable = GamingStorage.loadTable(context, safeDate);
                LearningSubcategory existing = findMatchingGameInTable(
                        gamingTable, metricId, categoryName, subcategoryNumber, subcategoryName);
                if (existing != null && !existing.getComment().trim().isEmpty()) {
                    session.setComment(existing.getComment().trim());
                }
            }
        } else if (initialComment != null && !initialComment.trim().isEmpty()) {
            session.setComment(initialComment.trim());
        }

        session.startOrResume(System.currentTimeMillis());

        cachedTimers.add(session);
        persistLocal(context);
        pushTimerToAzure(context, session);
        return session.copy();
    }
'@
        },
        @{
            Name = "Add updateTimerComment and syncGamingCommentToActiveTimers"
            Old  = @'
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
'@
            New  = @'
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

    public static synchronized void updateTimerComment(Context context, String timerId, String comment) {
        ensureLoaded(context);
        String clean = comment != null ? comment.trim() : "";
        for (TimerSession s : cachedTimers) {
            if (s.getId().equals(timerId)) {
                s.setComment(clean);
                persistLocal(context);
                pushTimerToAzure(context, s);
                if (s.getSection() == DailyStatSection.GAMING) {
                    syncTimerCommentToGamingStorage(context, s);
                }
                break;
            }
        }
    }

    public static synchronized void syncGamingCommentToActiveTimers(
            Context context, String sqlDate, LearningSubcategory gameSub) {
        if (context == null || sqlDate == null || gameSub == null) return;
        ensureLoaded(context);
        String targetDate = sqlDate.trim();
        String newComment = gameSub.getComment() != null ? gameSub.getComment().trim() : "";
        String subNum = gameSub.getNumber() != null ? gameSub.getNumber().trim() : "";
        String subName = gameSub.getName() != null ? gameSub.getName().trim() : "";
        boolean anyChanged = false;

        for (TimerSession s : cachedTimers) {
            if (s.getSection() != DailyStatSection.GAMING) continue;
            if (!targetDate.equals(s.getSqlDate())) continue;

            boolean match = false;
            String tMetricId = s.getMetricId() != null ? s.getMetricId().trim() : "";
            if (!tMetricId.isEmpty()) {
                for (LearningActivityRow act : gameSub.getActivities()) {
                    for (LearningMetric m : act.getMetrics()) {
                        if (tMetricId.equals(m.getId())) {
                            match = true;
                            break;
                        }
                    }
                    if (match) break;
                }
            }
            if (!match && !subName.isEmpty() && subName.equalsIgnoreCase(s.getSubcategoryName().trim())) {
                match = true;
            }
            if (!match && !subNum.isEmpty() && s.getSubcategoryName().trim().isEmpty()
                    && subNum.equalsIgnoreCase(s.getSubcategoryNumber().trim())) {
                match = true;
            }

            if (match && !newComment.equals(s.getComment().trim())) {
                s.setComment(newComment);
                pushTimerToAzure(context, s);
                anyChanged = true;
            }
        }

        if (anyChanged) {
            persistLocal(context);
        }
    }

    private static void syncTimerCommentToGamingStorage(Context context, TimerSession session) {
        if (context == null || session == null) return;
        String sqlDate = (session.getSqlDate() != null && !session.getSqlDate().trim().isEmpty())
                ? session.getSqlDate().trim() : MyDate.getCurrentDayInSQLFormat();
        LearningExcelTable gamingTable = GamingStorage.loadTable(context, sqlDate);
        LearningSubcategory matchedSub = findMatchingGameInTable(
                gamingTable,
                session.getMetricId(),
                session.getCategoryName(),
                session.getSubcategoryNumber(),
                session.getSubcategoryName());
        if (matchedSub != null) {
            String clean = session.getComment() != null ? session.getComment().trim() : "";
            if (!clean.equals(matchedSub.getComment().trim())) {
                matchedSub.setComment(clean);
                GamingStorage.saveTable(context, sqlDate, gamingTable);
                DailyStatsAzureSync.pushSectionDebounced(context, sqlDate, DailyStatSection.GAMING, gamingTable);
                DailyStatsAzureSync.flushPending(context);
            }
        }
    }

    private static LearningSubcategory findMatchingGameInTable(
            LearningExcelTable table, String metricId, String catName, String subNum, String subName) {
        LearningMetric matchedMetric = findMetricById(table, metricId);
        LearningSubcategory matchedSub = findSubcategoryForMetric(table, matchedMetric);
        if (matchedSub == null) {
            matchedSub = findMatchingSubcategory(table, catName, subNum, subName);
        }
        return matchedSub;
    }
'@
        },
        @{
            Name = "Apply game comment on stopAndSaveTimer"
            Old  = @'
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
'@
            New  = @'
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
        return stopAndSaveTimer(context, timerId, overrideSection, overrideSqlDate,
                overrideCategoryName, overrideSubNum, overrideSubName,
                overrideActName, overrideMetricId, null);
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
            String overrideMetricId,
            String overrideComment) {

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
        boolean hasExplicitComment = (overrideComment != null);
        String effectiveComment = hasExplicitComment ? overrideComment.trim() : targetSession.getComment().trim();

        List<TimeStampInterval> intervals = targetSession.stopAndExtractIntervals(System.currentTimeMillis());
        String savedTargetLabel = applyIntervalsToSection(
                context, sec, sqlDate, catName, subNum, subName, actName, metricId,
                targetSession.getTitle(), effectiveComment, hasExplicitComment, intervals);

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
            String sessionComment,
            boolean hasExplicitComment,
            List<TimeStampInterval> intervals) {
'@
        },
        @{
            Name = "Persist game comment inside applyIntervalsToSection"
            Old  = @'
        if (matchedMetric == null) {
            String newItemTitle = (subName != null && !subName.trim().isEmpty())
'@
            New  = @'
        boolean wasCreatedNow = (matchedMetric == null);
        if (matchedMetric == null) {
            String newItemTitle = (subName != null && !subName.trim().isEmpty())
'@
        },
        @{
            Name = "Save matchedSub comment in GAMING branch of applyIntervalsToSection"
            Old  = @'
        if (matchedMetric != null) {
            for (TimeStampInterval ts : intervals) {
                matchedMetric.addTimeStamp(ts);
            }
        }
        if (section == DailyStatSection.HOBBY && matchedSub != null) {
            matchedSub.setChecked(matchedSub.getTotalMinutes() >= 20);
        }
'@
            New  = @'
        if (matchedMetric != null) {
            for (TimeStampInterval ts : intervals) {
                matchedMetric.addTimeStamp(ts);
            }
        }
        if (section == DailyStatSection.GAMING && matchedSub != null) {
            String cleanComment = sessionComment != null ? sessionComment.trim() : "";
            if (hasExplicitComment || wasCreatedNow
                    || (!cleanComment.isEmpty() && !cleanComment.equals(matchedSub.getComment().trim()))) {
                matchedSub.setComment(cleanComment);
            }
        }
        if (section == DailyStatSection.HOBBY && matchedSub != null) {
            matchedSub.setChecked(matchedSub.getTotalMinutes() >= 20);
        }
'@
        },
        @{
            Name = "Pull comment_text in pullTimersFromAzure"
            Old  = @'
                                boolean isRunning = "1".equals(row.getValue("is_running")) || "true".equalsIgnoreCase(row.getValue("is_running"));
                                List<TimerSegment> segs = TimerSession.parseSegmentsJson(row.getValue("segments_json"));

                                TimerSession cloudSession = new TimerSession(
                                        id, sec, dayDate, cat, subNum, subName, actName, metricId,
                                        title, isCountdown, targetMs, initStart, curStart, isRunning, segs, cloudTs);
'@
            New  = @'
                                boolean isRunning = "1".equals(row.getValue("is_running")) || "true".equalsIgnoreCase(row.getValue("is_running"));
                                List<TimerSegment> segs = TimerSession.parseSegmentsJson(row.getValue("segments_json"));
                                String comment = safeStr(row.getValue("comment_text"), "");

                                TimerSession cloudSession = new TimerSession(
                                        id, sec, dayDate, cat, subNum, subName, actName, metricId,
                                        title, isCountdown, targetMs, initStart, curStart, isRunning, segs, comment, cloudTs);
'@
        }
    )

    # =========================================================================
    # 3. DailyStatsQueryMaker.java
    # =========================================================================
    Apply-FilePatch -RelativePath "main\java\com\lukaszjag\diet_tracker_android\tools\daily_stats_tools\cloud\DailyStatsQueryMaker.java" -Replacements @(
        @{
            Name = "Ensure daily_stats_timers.comment_text in ensureDailyStatsItemCommentSchemaQuery"
            Old  = @'
    public static String ensureDailyStatsItemCommentSchemaQuery() {
        return "SET NOCOUNT ON; BEGIN TRY "
                + "IF OBJECT_ID(N'[diet_tracker_schema].[daily_stats_item_logs]', N'U') IS NOT NULL "
                + "AND NOT EXISTS ("
                + "SELECT 1 FROM INFORMATION_SCHEMA.COLUMNS "
                + "WHERE TABLE_SCHEMA = 'diet_tracker_schema' "
                + "AND TABLE_NAME = 'daily_stats_item_logs' "
                + "AND COLUMN_NAME = 'comment_text'"
                + ") BEGIN "
                + "EXEC sp_executesql N'ALTER TABLE [diet_tracker_schema].[daily_stats_item_logs] ADD [comment_text] NVARCHAR(MAX) NULL;'; "
                + "END; "
                + "END TRY BEGIN CATCH END CATCH; SELECT 1 AS success;";
    }
'@
            New  = @'
    public static String ensureDailyStatsItemCommentSchemaQuery() {
        return "SET NOCOUNT ON; BEGIN TRY "
                + "IF OBJECT_ID(N'[diet_tracker_schema].[daily_stats_item_logs]', N'U') IS NOT NULL "
                + "AND NOT EXISTS ("
                + "SELECT 1 FROM INFORMATION_SCHEMA.COLUMNS "
                + "WHERE TABLE_SCHEMA = 'diet_tracker_schema' "
                + "AND TABLE_NAME = 'daily_stats_item_logs' "
                + "AND COLUMN_NAME = 'comment_text'"
                + ") BEGIN "
                + "EXEC sp_executesql N'ALTER TABLE [diet_tracker_schema].[daily_stats_item_logs] ADD [comment_text] NVARCHAR(MAX) NULL;'; "
                + "END; "
                + "IF OBJECT_ID(N'[diet_tracker_schema].[daily_stats_timers]', N'U') IS NOT NULL "
                + "AND NOT EXISTS ("
                + "SELECT 1 FROM INFORMATION_SCHEMA.COLUMNS "
                + "WHERE TABLE_SCHEMA = 'diet_tracker_schema' "
                + "AND TABLE_NAME = 'daily_stats_timers' "
                + "AND COLUMN_NAME = 'comment_text'"
                + ") BEGIN "
                + "EXEC sp_executesql N'ALTER TABLE [diet_tracker_schema].[daily_stats_timers] ADD [comment_text] NVARCHAR(MAX) NULL;'; "
                + "END; "
                + "END TRY BEGIN CATCH END CATCH; SELECT 1 AS success;";
    }
'@
        },
        @{
            Name = "Include comment_text in daily_stats_timers DDL and migration"
            Old  = @'
                + "[segments_json] NVARCHAR(MAX) NULL, "
                + "[client_updated_ms] BIGINT NOT NULL DEFAULT 0, "
                + "[updated_at] DATETIME2 NOT NULL DEFAULT SYSUTCDATETIME()); "
                + "END; "
                + "IF OBJECT_ID(N'[diet_tracker_schema].[daily_stats_item_logs]', N'U') IS NOT NULL "
                + "AND NOT EXISTS ("
                + "SELECT 1 FROM INFORMATION_SCHEMA.COLUMNS "
                + "WHERE TABLE_SCHEMA = 'diet_tracker_schema' "
                + "AND TABLE_NAME = 'daily_stats_item_logs' "
                + "AND COLUMN_NAME = 'comment_text'"
                + ") BEGIN "
                + "EXEC sp_executesql N'ALTER TABLE [diet_tracker_schema].[daily_stats_item_logs] ADD [comment_text] NVARCHAR(MAX) NULL;'; "
                + "END; "
                + "END TRY BEGIN CATCH END CATCH; SELECT 1 AS success;";
'@
            New  = @'
                + "[segments_json] NVARCHAR(MAX) NULL, "
                + "[comment_text] NVARCHAR(MAX) NULL, "
                + "[client_updated_ms] BIGINT NOT NULL DEFAULT 0, "
                + "[updated_at] DATETIME2 NOT NULL DEFAULT SYSUTCDATETIME()); "
                + "END; "
                + "IF OBJECT_ID(N'[diet_tracker_schema].[daily_stats_timers]', N'U') IS NOT NULL "
                + "AND NOT EXISTS ("
                + "SELECT 1 FROM INFORMATION_SCHEMA.COLUMNS "
                + "WHERE TABLE_SCHEMA = 'diet_tracker_schema' "
                + "AND TABLE_NAME = 'daily_stats_timers' "
                + "AND COLUMN_NAME = 'comment_text'"
                + ") BEGIN "
                + "EXEC sp_executesql N'ALTER TABLE [diet_tracker_schema].[daily_stats_timers] ADD [comment_text] NVARCHAR(MAX) NULL;'; "
                + "END; "
                + "IF OBJECT_ID(N'[diet_tracker_schema].[daily_stats_item_logs]', N'U') IS NOT NULL "
                + "AND NOT EXISTS ("
                + "SELECT 1 FROM INFORMATION_SCHEMA.COLUMNS "
                + "WHERE TABLE_SCHEMA = 'diet_tracker_schema' "
                + "AND TABLE_NAME = 'daily_stats_item_logs' "
                + "AND COLUMN_NAME = 'comment_text'"
                + ") BEGIN "
                + "EXEC sp_executesql N'ALTER TABLE [diet_tracker_schema].[daily_stats_item_logs] ADD [comment_text] NVARCHAR(MAX) NULL;'; "
                + "END; "
                + "END TRY BEGIN CATCH END CATCH; SELECT 1 AS success;";
'@
        },
        @{
            Name = "Include comment_text in getAllActiveTimersQuery and upsertTimerQuery"
            Old  = @'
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
'@
            New  = @'
    public static String getAllActiveTimersQuery() {
        return "IF OBJECT_ID(N'[diet_tracker_schema].[daily_stats_timers]', N'U') IS NOT NULL "
                + "BEGIN "
                + "IF COL_LENGTH(N'diet_tracker_schema.daily_stats_timers', N'comment_text') IS NULL "
                + "EXEC sp_executesql N'ALTER TABLE [diet_tracker_schema].[daily_stats_timers] ADD [comment_text] NVARCHAR(MAX) NULL;'; "
                + "EXEC sp_executesql N'SELECT [timer_id], [section_id], "
                + "CONVERT(VARCHAR(10), [day_date], 23) AS [day_date], "
                + "[title], [category_name], [item_number], [item_name], [activity_name], [metric_id], "
                + "CAST([is_countdown] AS INT) AS [is_countdown], [target_seconds], "
                + "CAST([initial_start_ms] AS NVARCHAR(30)) AS [initial_start_ms], "
                + "CAST([current_segment_start_ms] AS NVARCHAR(30)) AS [current_segment_start_ms], "
                + "CAST([is_running] AS INT) AS [is_running], "
                + "[segments_json], [comment_text], "
                + "CAST([client_updated_ms] AS NVARCHAR(30)) AS [client_updated_ms] "
                + "FROM [diet_tracker_schema].[daily_stats_timers];'; END";
    }

    public static String upsertTimerQuery(TimerSession s) {
        if (s == null) return "SELECT 1 AS success;";
        long targetSecs = Math.max(0L, s.getTargetDurationMillis() / 1000L);
        String commentText = s.getComment() != null ? s.getComment().trim() : "";
        String sqlComment = commentText.isEmpty() ? "NULL" : "N'" + escapeSql(commentText) + "'";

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
                + "[comment_text] = " + sqlComment + ", "
                + "[client_updated_ms] = " + s.getLastUpdatedMs() + ", "
                + "[updated_at] = SYSUTCDATETIME() "
                + "WHEN NOT MATCHED THEN INSERT ("
                + "[timer_id], [section_id], [day_date], [title], [category_name], [item_number], "
                + "[item_name], [activity_name], [metric_id], [is_countdown], [target_seconds], "
                + "[initial_start_ms], [current_segment_start_ms], [is_running], [segments_json], [comment_text], [client_updated_ms]"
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
                + sqlComment + ", "
                + s.getLastUpdatedMs()
                + ");";

        return "SET NOCOUNT ON; IF OBJECT_ID(N'[diet_tracker_schema].[daily_stats_timers]', N'U') IS NOT NULL "
                + "BEGIN "
                + "IF COL_LENGTH(N'diet_tracker_schema.daily_stats_timers', N'comment_text') IS NULL "
                + "EXEC sp_executesql N'ALTER TABLE [diet_tracker_schema].[daily_stats_timers] ADD [comment_text] NVARCHAR(MAX) NULL;'; "
                + "EXEC sp_executesql N'" + escapeSql(innerSql) + "'; END; SELECT 1 AS success;";
    }
'@
        }
    )

    # =========================================================================
    # 4. item_timer_card.xml
    # =========================================================================
    Apply-FilePatch -RelativePath "main\res\layout\item_timer_card.xml" -Replacements @(
        @{
            Name = "Add tvCardComment to split timer card"
            Old  = @'
    <TextView
        android:id="@+id/tvCardSegmentsMini"
        android:layout_width="match_parent"
        android:layout_height="wrap_content"
        android:ellipsize="end"
        android:maxLines="1"
        android:text=""
        android:textColor="#9AA4AE"
        android:textSize="9sp" />
'@
            New  = @'
    <TextView
        android:id="@+id/tvCardSegmentsMini"
        android:layout_width="match_parent"
        android:layout_height="wrap_content"
        android:ellipsize="end"
        android:maxLines="1"
        android:text=""
        android:textColor="#9AA4AE"
        android:textSize="9sp" />

    <TextView
        android:id="@+id/tvCardComment"
        android:layout_width="match_parent"
        android:layout_height="wrap_content"
        android:layout_marginTop="2dp"
        android:background="?attr/selectableItemBackground"
        android:ellipsize="end"
        android:maxLines="1"
        android:paddingTop="1dp"
        android:paddingBottom="1dp"
        android:text="+ Add comment..."
        android:textColor="#9AA4AE"
        android:textSize="10sp"
        android:visibility="gone" />
'@
        }
    )

    # =========================================================================
    # 5. activity_timers.xml
    # =========================================================================
    Apply-FilePatch -RelativePath "main\res\layout\activity_timers.xml" -Replacements @(
        @{
            Name = "Add llFullTimerCommentBox to full timer view"
            Old  = @'
                <!-- Split Time Stamps Card -->
                <LinearLayout
'@
            New  = @'
                <!-- Optional Game Comment Card (Gaming timers) -->
                <LinearLayout
                    android:id="@+id/llFullTimerCommentBox"
                    android:layout_width="match_parent"
                    android:layout_height="wrap_content"
                    android:layout_marginTop="12dp"
                    android:background="#161B21"
                    android:clickable="true"
                    android:focusable="true"
                    android:foreground="?attr/selectableItemBackground"
                    android:gravity="center_vertical"
                    android:orientation="horizontal"
                    android:padding="10dp"
                    android:visibility="gone">

                    <LinearLayout
                        android:layout_width="0dp"
                        android:layout_height="wrap_content"
                        android:layout_weight="1"
                        android:orientation="vertical"
                        android:paddingEnd="8dp">

                        <TextView
                            android:id="@+id/tvFullTimerCommentTitle"
                            android:layout_width="match_parent"
                            android:layout_height="wrap_content"
                            android:text="Game Comment:"
                            android:textColor="#9AA4AE"
                            android:textSize="11sp"
                            android:textStyle="bold" />

                        <TextView
                            android:id="@+id/tvFullTimerComment"
                            android:layout_width="match_parent"
                            android:layout_height="wrap_content"
                            android:layout_marginTop="2dp"
                            android:text="+ Tap to add comment..."
                            android:textColor="#D0D7DE"
                            android:textSize="12.5sp" />
                    </LinearLayout>

                    <Button
                        android:id="@+id/btnFullTimerEditComment"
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
                        android:text="Edit"
                        android:textAllCaps="false"
                        android:textColor="#FFFFFF"
                        android:textSize="11sp"
                        app:backgroundTint="@null" />
                </LinearLayout>

                <!-- Split Time Stamps Card -->
                <LinearLayout
'@
        }
    )

    # =========================================================================
    # 6. dialog_start_timer.xml
    # =========================================================================
    Apply-FilePatch -RelativePath "main\res\layout\dialog_start_timer.xml" -Replacements @(
        @{
            Name = "Add etStartTimerComment to start timer dialog"
            Old  = @'
        <EditText
            android:id="@+id/etStartTimerCustomName"
            android:layout_width="match_parent"
            android:layout_height="wrap_content"
            android:layout_marginBottom="10dp"
            android:hint="Custom label / new item name (optional)"
            android:inputType="textCapSentences"
            android:maxLines="1" />
'@
            New  = @'
        <EditText
            android:id="@+id/etStartTimerCustomName"
            android:layout_width="match_parent"
            android:layout_height="wrap_content"
            android:layout_marginBottom="8dp"
            android:hint="Custom label / new item name (optional)"
            android:inputType="textCapSentences"
            android:maxLines="1" />

        <EditText
            android:id="@+id/etStartTimerComment"
            android:layout_width="match_parent"
            android:layout_height="wrap_content"
            android:layout_marginBottom="10dp"
            android:hint="Game comment (optional)"
            android:inputType="textCapSentences|textMultiLine"
            android:minLines="1"
            android:visibility="gone" />
'@
        }
    )

    # =========================================================================
    # 7. TimersActivity.java
    # =========================================================================
    Apply-FilePatch -RelativePath "main\java\com\lukaszjag\diet_tracker_android\gui\timers\TimersActivity.java" -Replacements @(
        @{
            Name = "Import InputType in TimersActivity"
            Old  = @'
import android.os.Handler;
import android.os.Looper;
import android.util.TypedValue;
'@
            New  = @'
import android.os.Handler;
import android.os.Looper;
import android.text.InputType;
import android.util.TypedValue;
'@
        },
        @{
            Name = "Add full timer comment view fields"
            Old  = @'
    private Button btnFullDiscard;
    private TextView tvFullTotalSum;
    private LinearLayout llFullSegmentsList;
'@
            New  = @'
    private Button btnFullDiscard;
    private View llFullCommentBox;
    private TextView tvFullCommentTitle;
    private TextView tvFullComment;
    private Button btnFullEditComment;
    private TextView tvFullTotalSum;
    private LinearLayout llFullSegmentsList;
'@
        },
        @{
            Name = "Add tvComment to SplitCardBinding"
            Old  = @'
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
'@
            New  = @'
    private static class SplitCardBinding {
        final String timerId;
        final TimerCircleView circleView;
        final TextView tvClock;
        final Button btnPausePlay;
        final TextView tvStartStamp;
        final TextView tvSegmentsMini;
        final TextView tvComment;

        SplitCardBinding(String timerId, TimerCircleView circleView, TextView tvClock,
                         Button btnPausePlay, TextView tvStartStamp, TextView tvSegmentsMini,
                         TextView tvComment) {
            this.timerId = timerId;
            this.circleView = circleView;
            this.tvClock = tvClock;
            this.btnPausePlay = btnPausePlay;
            this.tvStartStamp = tvStartStamp;
            this.tvSegmentsMini = tvSegmentsMini;
            this.tvComment = tvComment;
        }
    }
'@
        },
        @{
            Name = "Add comment field to TimerTargetOption"
            Old  = @'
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
'@
            New  = @'
        final String displayLabel;
        final String comment;
        final int targetMinutes;
        final boolean customNew;

        TimerTargetOption(DailyStatSection section, String categoryName, String subNumber,
                          String subName, String activityName, String metricId,
                          String displayLabel, String comment, int targetMinutes, boolean customNew) {
            this.section = section;
            this.categoryName = categoryName;
            this.subNumber = subNumber;
            this.subName = subName;
            this.activityName = activityName;
            this.metricId = metricId;
            this.displayLabel = displayLabel;
            this.comment = comment != null ? comment : "";
            this.targetMinutes = targetMinutes;
            this.customNew = customNew;
        }
'@
        },
        @{
            Name = "Bind full timer comment views in initViews"
            Old  = @'
        btnFullDiscard = findViewById(R.id.btnFullTimerDiscard);
        tvFullTotalSum = findViewById(R.id.tvFullTimerTotalSum);
        llFullSegmentsList = findViewById(R.id.llFullTimerSegmentsList);
'@
            New  = @'
        btnFullDiscard = findViewById(R.id.btnFullTimerDiscard);
        llFullCommentBox = findViewById(R.id.llFullTimerCommentBox);
        tvFullCommentTitle = findViewById(R.id.tvFullTimerCommentTitle);
        tvFullComment = findViewById(R.id.tvFullTimerComment);
        btnFullEditComment = findViewById(R.id.btnFullTimerEditComment);
        tvFullTotalSum = findViewById(R.id.tvFullTimerTotalSum);
        llFullSegmentsList = findViewById(R.id.llFullTimerSegmentsList);
'@
        },
        @{
            Name = "Bind tvCardComment in renderSplitView"
            Old  = @'
                TextView tvStartStamp = card.findViewById(R.id.tvCardStartStamp);
                TextView tvSegMini = card.findViewById(R.id.tvCardSegmentsMini);
                TimerCircleView circleView = card.findViewById(R.id.cardCircleView);
'@
            New  = @'
                TextView tvStartStamp = card.findViewById(R.id.tvCardStartStamp);
                TextView tvSegMini = card.findViewById(R.id.tvCardSegmentsMini);
                TextView tvCardComment = card.findViewById(R.id.tvCardComment);
                TimerCircleView circleView = card.findViewById(R.id.cardCircleView);
'@
        },
        @{
            Name = "Wire tvCardComment click listener in renderSplitView"
            Old  = @'
                tvStartStamp.setTextColor(secColor);
                tvSegMini.setTextColor(textMuted);

                circleView.setRingColor(secColor);
'@
            New  = @'
                tvStartStamp.setTextColor(secColor);
                tvSegMini.setTextColor(textMuted);

                if (tvCardComment != null) {
                    if (session.getSection() == DailyStatSection.GAMING) {
                        tvCardComment.setVisibility(View.VISIBLE);
                        String cTxt = session.getComment().trim();
                        tvCardComment.setText(cTxt.isEmpty() ? "+ Add comment..." : ("Komentarz: " + cTxt));
                        tvCardComment.setTextColor(cTxt.isEmpty() ? textMuted : textPrimary);
                        tvCardComment.setOnClickListener(v -> showEditRunningTimerCommentDialog(session));
                    } else {
                        tvCardComment.setVisibility(View.GONE);
                        tvCardComment.setOnClickListener(null);
                    }
                }

                circleView.setRingColor(secColor);
'@
        },
        @{
            Name = "Pass tvCardComment into SplitCardBinding"
            Old  = @'
                splitBindings.add(new SplitCardBinding(
                        session.getId(), circleView, tvClock, btnPausePlay, tvStartStamp, tvSegMini));
'@
            New  = @'
                splitBindings.add(new SplitCardBinding(
                        session.getId(), circleView, tvClock, btnPausePlay, tvStartStamp, tvSegMini, tvCardComment));
'@
        },
        @{
            Name = "Bind llFullCommentBox in renderTabsFullView"
            Old  = @'
        btnFullStopSave.setOnClickListener(v -> showStopAndSaveDialog(active));
        btnFullDiscard.setOnClickListener(v -> confirmDiscardTimer(active));

        renderFullSegmentsList(active, now, secColor);
'@
            New  = @'
        btnFullStopSave.setOnClickListener(v -> showStopAndSaveDialog(active));
        btnFullDiscard.setOnClickListener(v -> confirmDiscardTimer(active));

        if (llFullCommentBox != null) {
            if (active.getSection() == DailyStatSection.GAMING) {
                llFullCommentBox.setVisibility(View.VISIBLE);
                int boxBg = dark ? Color.parseColor("#161B21") : controlBg;
                GradientDrawable cBoxGd = new GradientDrawable();
                cBoxGd.setCornerRadius(dpToPxFloat(8f));
                cBoxGd.setColor(boxBg);
                llFullCommentBox.setBackground(cBoxGd);
                if (tvFullCommentTitle != null) tvFullCommentTitle.setTextColor(secColor);
                if (tvFullComment != null) {
                    String cTxt = active.getComment().trim();
                    tvFullComment.setText(cTxt.isEmpty() ? "+ Tap to add comment..." : cTxt);
                    tvFullComment.setTextColor(cTxt.isEmpty() ? textMuted : textPrimary);
                }
                if (btnFullEditComment != null) {
                    stylePillButton(btnFullEditComment, secColor, getContrastText(secColor), 8f);
                    btnFullEditComment.setOnClickListener(v -> showEditRunningTimerCommentDialog(active));
                }
                llFullCommentBox.setOnClickListener(v -> showEditRunningTimerCommentDialog(active));
            } else {
                llFullCommentBox.setVisibility(View.GONE);
                llFullCommentBox.setOnClickListener(null);
            }
        }

        renderFullSegmentsList(active, now, secColor);
'@
        },
        @{
            Name = "Keep comment text updated in updateLiveClocksOnly"
            Old  = @'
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
'@
            New  = @'
                String mini = s.getCompactSegmentsSummary(now);
                b.tvSegmentsMini.setText(mini);
                b.tvSegmentsMini.setVisibility(mini.isEmpty() ? View.GONE : View.VISIBLE);
                if (b.tvComment != null && s.getSection() == DailyStatSection.GAMING) {
                    String cTxt = s.getComment().trim();
                    b.tvComment.setText(cTxt.isEmpty() ? "+ Add comment..." : ("Komentarz: " + cTxt));
                }
            }
        } else {
            TimerSession active = findInActive(selectedTabTimerId);
            if (active != null) {
                fullCircleView.setProgress(active.getRingProgress(now));
                tvFullClock.setText(active.getDisplayClockText(now));
                btnFullPausePlay.setText(active.isRunning() ? "||" : "\u25B6");
                tvFullStartStamp.setText("Start: " + active.getStartTimestampFormatted());
                if (tvFullComment != null && active.getSection() == DailyStatSection.GAMING) {
                    String cTxt = active.getComment().trim();
                    tvFullComment.setText(cTxt.isEmpty() ? "+ Tap to add comment..." : cTxt);
                }
                int secColor = TimerManager.getSectionTimerColor(this, active.getSection());
                renderFullSegmentsList(active, now, secColor);
            }
        }
'@
        },
        @{
            Name = "Add showEditRunningTimerCommentDialog and editable comment in showStopAndSaveDialog"
            Old  = @'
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
'@
            New  = @'
    private void showEditRunningTimerCommentDialog(TimerSession session) {
        if (session == null) return;
        int pad = dpToPx(16);
        LinearLayout ll = new LinearLayout(this);
        ll.setOrientation(LinearLayout.VERTICAL);
        ll.setPadding(pad, pad, pad, pad);

        TextView lbl = new TextView(this);
        lbl.setText("Comment for " + session.getTitle() + ":");
        ll.addView(lbl);

        EditText et = new EditText(this);
        et.setMinLines(3);
        et.setHint("Write comment about this game...");
        et.setInputType(InputType.TYPE_CLASS_TEXT | InputType.TYPE_TEXT_FLAG_MULTI_LINE | InputType.TYPE_TEXT_FLAG_CAP_SENTENCES);
        et.setText(session.getComment());
        et.setSelection(et.getText().length());
        ll.addView(et);

        AlertDialog dlg = new AlertDialog.Builder(this)
                .setTitle("Game Comment (Timer Running)")
                .setView(ll)
                .setPositiveButton("Save", (d, w) -> {
                    TimerManager.updateTimerComment(this, session.getId(), et.getText().toString().trim());
                    rebuildUi();
                })
                .setNeutralButton("Clear", (d, w) -> {
                    TimerManager.updateTimerComment(this, session.getId(), "");
                    rebuildUi();
                })
                .setNegativeButton("Cancel", null)
                .create();
        dlg.show();
        ThemeHelper.styleAlertDialog(dlg);
        int pText = AppSettings.getAppColorByKey(this, AppColorConfig.KEY_PRIMARY_TEXT);
        int sText = AppSettings.getAppColorByKey(this, AppColorConfig.KEY_SECONDARY_TEXT);
        int accent = AppSettings.getAppColorByKey(this, AppColorConfig.KEY_ACCENT);
        lbl.setTextColor(sText);
        ThemeHelper.applyEditTextColors(et, pText, sText, accent);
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

        if (session.getSection() == DailyStatSection.GAMING) {
            int pad = dpToPx(16);
            ScrollView sv = new ScrollView(this);
            LinearLayout ll = new LinearLayout(this);
            ll.setOrientation(LinearLayout.VERTICAL);
            ll.setPadding(pad, pad / 2, pad, pad / 2);
            sv.addView(ll);

            TextView tvMsg = new TextView(this);
            tvMsg.setText(msg.toString());
            tvMsg.setTextSize(TypedValue.COMPLEX_UNIT_SP, 13f);
            ll.addView(tvMsg);

            TextView lblComment = new TextView(this);
            lblComment.setText("Game Comment (optional):");
            lblComment.setPadding(0, pad / 2, 0, 0);
            ll.addView(lblComment);

            EditText etComment = new EditText(this);
            etComment.setMinLines(2);
            etComment.setHint("Write comment about this game...");
            etComment.setInputType(InputType.TYPE_CLASS_TEXT | InputType.TYPE_TEXT_FLAG_MULTI_LINE | InputType.TYPE_TEXT_FLAG_CAP_SENTENCES);
            etComment.setText(session.getComment());
            etComment.setSelection(etComment.getText().length());
            ll.addView(etComment);

            AlertDialog dlg = new AlertDialog.Builder(this)
                    .setTitle("Stop & Save to Daily stats")
                    .setView(sv)
                    .setPositiveButton("Save to Section", (d, w) -> {
                        String editedComment = etComment.getText().toString().trim();
                        TimerManager.StopSaveResult res = TimerManager.stopAndSaveTimer(
                                this, session.getId(), null, null, null, null, null, null, null, editedComment);
                        if (res != null) {
                            Toast.makeText(this, "Saved " + StatsDurationParser.formatMinutes(res.totalMinutes)
                                    + " (" + res.intervals.size() + " stamp(s)) to " + res.targetLabel, Toast.LENGTH_LONG).show();
                        }
                        rebuildUi();
                    })
                    .setNeutralButton("Change Target", (d, w) -> {
                        TimerManager.updateTimerComment(this, session.getId(), etComment.getText().toString().trim());
                        showReassignTargetAndSaveDialog(session);
                    })
                    .setNegativeButton("Keep Running", null)
                    .create();
            dlg.show();
            ThemeHelper.styleAlertDialog(dlg);
            int pText = AppSettings.getAppColorByKey(this, AppColorConfig.KEY_PRIMARY_TEXT);
            int sText = AppSettings.getAppColorByKey(this, AppColorConfig.KEY_SECONDARY_TEXT);
            int accent = AppSettings.getAppColorByKey(this, AppColorConfig.KEY_ACCENT);
            tvMsg.setTextColor(sText);
            lblComment.setTextColor(sText);
            ThemeHelper.applyEditTextColors(etComment, pText, sText, accent);
            return;
        }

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
'@
        },
        @{
            Name = "Wire etStartTimerComment in showStartNewTimerDialog"
            Old  = @'
        EditText etCustomName = view.findViewById(R.id.etStartTimerCustomName);
        Button btnStopwatch = view.findViewById(R.id.btnStartModeStopwatch);
'@
            New  = @'
        EditText etCustomName = view.findViewById(R.id.etStartTimerCustomName);
        EditText etStartComment = view.findViewById(R.id.etStartTimerComment);
        Button btnStopwatch = view.findViewById(R.id.btnStartModeStopwatch);
'@
        },
        @{
            Name = "Toggle and prefill etStartComment in showStartNewTimerDialog"
            Old  = @'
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
'@
            New  = @'
        spSection.setOnItemSelectedListener(new AdapterView.OnItemSelectedListener() {
            @Override public void onItemSelected(AdapterView<?> parent, View v, int pos, long id) {
                DailyStatSection sec = TIMER_SECTIONS.get(pos);
                if (etStartComment != null) {
                    etStartComment.setVisibility(sec == DailyStatSection.GAMING ? View.VISIBLE : View.GONE);
                }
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
                    if (etStartComment != null) {
                        etStartComment.setText(opt.customNew ? "" : opt.comment);
                    }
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
                    String initialComment = (sec == DailyStatSection.GAMING && etStartComment != null)
                            ? etStartComment.getText().toString().trim() : null;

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
                            title, isCountdown[0], targetMs, initialComment);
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
        if (etStartComment != null) ThemeHelper.applyEditTextColors(etStartComment, pText, sText, accent);
'@
        },
        @{
            Name = "Include sub.getComment() in loadTargetOptionsForSection"
            Old  = @'
                    list.add(new TimerTargetOption(
                            section, cat.getName(), sub.getNumber(), sub.getName(),
                            act.getName(), chosen.getId(), lbl.toString(), tgtMins, false));
                }
            }
        }
        list.add(new TimerTargetOption(
                section, "", "", "", "", "", "+ New / Custom Item...", 20, true));
'@
            New  = @'
                    list.add(new TimerTargetOption(
                            section, cat.getName(), sub.getNumber(), sub.getName(),
                            act.getName(), chosen.getId(), lbl.toString(), sub.getComment(), tgtMins, false));
                }
            }
        }
        list.add(new TimerTargetOption(
                section, "", "", "", "", "", "+ New / Custom Item...", "", 20, true));
'@
        }
    )

    # =========================================================================
    # 8. DailyStatsActivity.java
    # =========================================================================
    Apply-FilePatch -RelativePath "main\java\com\lukaszjag\diet_tracker_android\gui\daily_stats\DailyStatsActivity.java" -Replacements @(
        @{
            Name = "Sync comment to active timers in showEditSubcategoryTextDialog"
            Old  = @'
                    if (showGameComment) subcategory.setComment(etComment.getText().toString().trim());
'@
            New  = @'
                    if (showGameComment) {
                        subcategory.setComment(etComment.getText().toString().trim());
                        TimerManager.syncGamingCommentToActiveTimers(this, currentSqlDate, subcategory);
                    }
'@
        },
        @{
            Name = "Sync comment to active timers in showEditGameCommentDialog"
            Old  = @'
                .setPositiveButton("Save", (d, w) -> {
                    gameSub.setComment(et.getText().toString().trim());
                    onStructuredTableMutated();
                })
                .setNeutralButton("Clear", (d, w) -> {
                    gameSub.setComment("");
                    onStructuredTableMutated();
                })
'@
            New  = @'
                .setPositiveButton("Save", (d, w) -> {
                    gameSub.setComment(et.getText().toString().trim());
                    TimerManager.syncGamingCommentToActiveTimers(this, currentSqlDate, gameSub);
                    onStructuredTableMutated();
                })
                .setNeutralButton("Clear", (d, w) -> {
                    gameSub.setComment("");
                    TimerManager.syncGamingCommentToActiveTimers(this, currentSqlDate, gameSub);
                    onStructuredTableMutated();
                })
'@
        },
        @{
            Name = "Sync cleared comment to active timers in clearAllSectionEntries"
            Old  = @'
        for (LearningCategory cat : table.getCategories()) {
            for (LearningSubcategory sub : cat.getSubcategories()) {
                sub.setChecked(false);
                sub.setComment("");
                for (LearningActivityRow act : sub.getActivities()) {
'@
            New  = @'
        for (LearningCategory cat : table.getCategories()) {
            for (LearningSubcategory sub : cat.getSubcategories()) {
                sub.setChecked(false);
                sub.setComment("");
                if (activeSection == DailyStatSection.GAMING) {
                    TimerManager.syncGamingCommentToActiveTimers(this, currentSqlDate, sub);
                }
                for (LearningActivityRow act : sub.getActivities()) {
'@
        },
        @{
            Name = "Allow setting/updating comment in showStartTimerDialogForMetric"
            Old  = @'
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
'@
            New  = @'
        durRow.addView(etHrs);
        durRow.addView(etMin);
        ll.addView(durRow);

        final EditText etGameComment;
        final TextView lblGameComment;
        if (activeSection == DailyStatSection.GAMING && sub != null) {
            lblGameComment = new TextView(this);
            lblGameComment.setText("Game Comment (optional):");
            lblGameComment.setPadding(0, pad / 2, 0, 0);
            ll.addView(lblGameComment);

            etGameComment = new EditText(this);
            etGameComment.setHint("Write comment about this game...");
            etGameComment.setInputType(InputType.TYPE_CLASS_TEXT | InputType.TYPE_TEXT_FLAG_MULTI_LINE | InputType.TYPE_TEXT_FLAG_CAP_SENTENCES);
            etGameComment.setMinLines(2);
            etGameComment.setText(sub.getComment());
            ll.addView(etGameComment);
        } else {
            lblGameComment = null;
            etGameComment = null;
        }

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

                    String initialComment = (etGameComment != null) ? etGameComment.getText().toString().trim() : null;
                    if (activeSection == DailyStatSection.GAMING && sub != null && initialComment != null
                            && !initialComment.equals(sub.getComment().trim())) {
                        sub.setComment(initialComment);
                        onStructuredTableMutated();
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
                            targetMs,
                            initialComment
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
        if (lblGameComment != null) {
            styleDialogLabels(tvInfo, lblGameComment);
        } else {
            styleDialogLabels(tvInfo);
        }
        if (etGameComment != null) {
            styleDialogEditTexts(etHrs, etMin, etGameComment);
        } else {
            styleDialogEditTexts(etHrs, etMin);
        }
'@
        }
    )

    # =========================================================================
    # 9. MainActivity.java
    # =========================================================================
    Apply-FilePatch -RelativePath "main\java\com\lukaszjag\diet_tracker_android\gui\main\MainActivity.java" -Replacements @(
        @{
            Name = "Import DailyStatSection in MainActivity"
            Old  = @'
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.StatsDurationParser;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.timer.TimerManager;
'@
            New  = @'
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.DailyStatSection;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.StatsDurationParser;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.timer.TimerManager;
'@
        },
        @{
            Name = "Include running Gaming timer comment in MainActivity signature and subtitle"
            Old  = @'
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
'@
            New  = @'
        StringBuilder sig = new StringBuilder();
        for (TimerSession s : timers) {
            sig.append(s.getId()).append(':').append(s.isRunning()).append(':')
               .append(s.getCompletedSegments().size()).append(':')
               .append(s.getComment()).append(':')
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
                String baseSub = s.getSection().getDisplayName()
                        + " \u2022 Start: " + s.getStartHHmm()
                        + (grps > 1 ? " (" + grps + " grp)" : "");
                String gComment = (s.getSection() == DailyStatSection.GAMING) ? s.getComment().trim() : "";
                tvSub.setText(gComment.isEmpty() ? baseSub : (baseSub + "\nKomentarz: " + gComment));
            }
        }
'@
        },
        @{
            Name = "Allow two lines for comment preview in MainActivity timer row"
            Old  = @'
            TextView tvSub = new TextView(this);
            tvSub.setTag("sub");
            tvSub.setTextColor(secondaryText);
            tvSub.setTextSize(TypedValue.COMPLEX_UNIT_SP, 10.5f);
            textCol.addView(tvSub);
'@
            New  = @'
            TextView tvSub = new TextView(this);
            tvSub.setTag("sub");
            tvSub.setTextColor(secondaryText);
            tvSub.setTextSize(TypedValue.COMPLEX_UNIT_SP, 10.5f);
            tvSub.setMaxLines(2);
            tvSub.setEllipsize(android.text.TextUtils.TruncateAt.END);
            textCol.addView(tvSub);
'@
        }
    )

    # =========================================================================
    # 10. DailyStatsToolsTest.java
    # =========================================================================
    Apply-FilePatch -RelativePath "test\java\com\lukaszjag\diet_tracker_android\DailyStatsToolsTest.java" -Replacements @(
        @{
            Name = "Add runningTimerPreservesAndSerializesGamingCommentInJsonAndSql test"
            Old  = @'
        String schemaSql = DailyStatsQueryMaker.ensureDailyStatsItemCommentSchemaQuery();
        assertTrue(schemaSql.contains("ALTER TABLE [diet_tracker_schema].[daily_stats_item_logs] ADD [comment_text] NVARCHAR(MAX) NULL"));
    }
}
'@
            New  = @'
        String schemaSql = DailyStatsQueryMaker.ensureDailyStatsItemCommentSchemaQuery();
        assertTrue(schemaSql.contains("ALTER TABLE [diet_tracker_schema].[daily_stats_item_logs] ADD [comment_text] NVARCHAR(MAX) NULL"));
    }

    @Test
    public void runningTimerPreservesAndSerializesGamingCommentInJsonAndSql() {
        TimerSession session = new TimerSession(
                DailyStatSection.GAMING, "2026-12-29", "Gry", "1", "CS2", "",
                "m-g1", "1. CS2", false, 0L);
        session.startOrResume(1766990000000L);
        session.setComment("Grane z O'Connorem podczas timera");

        TimerSession copied = session.copy();
        assertEquals("Grane z O'Connorem podczas timera", copied.getComment());

        TimerSession decoded = TimerSession.fromJsonObject(session.toJsonObject());
        assertEquals("Grane z O'Connorem podczas timera", decoded.getComment());

        String upsertTimerSql = DailyStatsQueryMaker.upsertTimerQuery(session);
        assertTrue(upsertTimerSql.contains("daily_stats_timers"));
        assertTrue(upsertTimerSql.contains("[comment_text]"));
        assertTrue(upsertTimerSql.contains("Grane z O''''Connorem podczas timera"));

        String selectTimersSql = DailyStatsQueryMaker.getAllActiveTimersQuery();
        assertTrue(selectTimersSql.contains("[comment_text]"));

        String schemaSql = DailyStatsQueryMaker.ensureDailyStatsItemCommentSchemaQuery();
        assertTrue(schemaSql.contains("ALTER TABLE [diet_tracker_schema].[daily_stats_timers] ADD [comment_text] NVARCHAR(MAX) NULL"));
    }
}
'@
        }
    )

    Write-Host ""
    Write-Host "All running-timer gaming comment changes were applied successfully!" -ForegroundColor Cyan
    Write-Host "Backup location: $backupRoot" -ForegroundColor Gray
}
catch {
    Write-Host ""
    Write-Host ("ERROR: " + $_.Exception.Message) -ForegroundColor Red
    Write-Host "Restoring original files from backup..." -ForegroundColor Yellow
    Restore-AllBackups
    Write-Host "Rollback complete. No files were left partially modified." -ForegroundColor Yellow
    exit 1
}