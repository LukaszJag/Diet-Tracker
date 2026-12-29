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
$timestamp = Get-Date -Format "yyyyMMdd_HHmmss"
$backupRoot = Join-Path $scriptDir ("backups\gaming_comments_" + $timestamp)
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
    # 1. LearningSubcategory.java
    # =========================================================================
    Apply-FilePatch -RelativePath "main\java\com\lukaszjag\diet_tracker_android\tools\daily_stats_tools\learning\LearningSubcategory.java" -Replacements @(
        @{
            Name = "Add comment field and constructors"
            Old  = @'
    private String id;
    private String number;
    private String name;
    private String ogolneLabel;
    private boolean checked;
    private final List<LearningActivityRow> activities = new ArrayList<>();

    public LearningSubcategory(String number, String name, List<LearningActivityRow> activities) {
        this(UUID.randomUUID().toString(), number, name, DEFAULT_OGOLNE_LABEL, false, activities);
    }

    public LearningSubcategory(String id, String number, String name, boolean checked, List<LearningActivityRow> activities) {
        this(id, number, name, DEFAULT_OGOLNE_LABEL, checked, activities);
    }

    public LearningSubcategory(String id, String number, String name, String ogolneLabel, boolean checked, List<LearningActivityRow> activities) {
        this.id = (id != null && !id.trim().isEmpty()) ? id : UUID.randomUUID().toString();
        this.number = number != null ? number : "";
        this.name = name != null ? name : "";
        this.ogolneLabel = (ogolneLabel != null && !ogolneLabel.trim().isEmpty()) ? ogolneLabel : DEFAULT_OGOLNE_LABEL;
        this.checked = checked;
        if (activities != null) {
            this.activities.addAll(activities);
        }
    }
'@
            New  = @'
    private String id;
    private String number;
    private String name;
    private String ogolneLabel;
    private String comment;
    private boolean checked;
    private final List<LearningActivityRow> activities = new ArrayList<>();

    public LearningSubcategory(String number, String name, List<LearningActivityRow> activities) {
        this(UUID.randomUUID().toString(), number, name, DEFAULT_OGOLNE_LABEL, "", false, activities);
    }

    public LearningSubcategory(String id, String number, String name, boolean checked, List<LearningActivityRow> activities) {
        this(id, number, name, DEFAULT_OGOLNE_LABEL, "", checked, activities);
    }

    public LearningSubcategory(String id, String number, String name, String ogolneLabel, boolean checked, List<LearningActivityRow> activities) {
        this(id, number, name, ogolneLabel, "", checked, activities);
    }

    public LearningSubcategory(String id, String number, String name, String ogolneLabel, String comment, boolean checked, List<LearningActivityRow> activities) {
        this.id = (id != null && !id.trim().isEmpty()) ? id : UUID.randomUUID().toString();
        this.number = number != null ? number : "";
        this.name = name != null ? name : "";
        this.ogolneLabel = (ogolneLabel != null && !ogolneLabel.trim().isEmpty()) ? ogolneLabel : DEFAULT_OGOLNE_LABEL;
        this.comment = comment != null ? comment : "";
        this.checked = checked;
        if (activities != null) {
            this.activities.addAll(activities);
        }
    }
'@
        },
        @{
            Name = "Add getComment/setComment/hasComment"
            Old  = @'
    public void setOgolneLabel(String ogolneLabel) {
        this.ogolneLabel = (ogolneLabel != null && !ogolneLabel.trim().isEmpty())
                ? ogolneLabel : DEFAULT_OGOLNE_LABEL;
    }
'@
            New  = @'
    public void setOgolneLabel(String ogolneLabel) {
        this.ogolneLabel = (ogolneLabel != null && !ogolneLabel.trim().isEmpty())
                ? ogolneLabel : DEFAULT_OGOLNE_LABEL;
    }

    public String getComment() {
        return comment != null ? comment : "";
    }

    public void setComment(String comment) {
        this.comment = comment != null ? comment : "";
    }

    public boolean hasComment() {
        return comment != null && !comment.trim().isEmpty();
    }
'@
        },
        @{
            Name = "Update copy and JSON serialization"
            Old  = @'
    public LearningSubcategory copyBlank() {
        List<LearningActivityRow> copied = new ArrayList<>();
        for (LearningActivityRow row : activities) {
            copied.add(row.copyBlank());
        }
        return new LearningSubcategory(UUID.randomUUID().toString(), number, name, ogolneLabel, false, copied);
    }

    public LearningSubcategory copyWithData() {
        List<LearningActivityRow> copied = new ArrayList<>();
        for (LearningActivityRow row : activities) {
            copied.add(row.copyWithData());
        }
        return new LearningSubcategory(UUID.randomUUID().toString(), number, name, ogolneLabel, checked, copied);
    }

    public JSONObject toJsonObject() {
        JSONObject obj = new JSONObject();
        try {
            obj.put("id", id);
            obj.put("number", number);
            obj.put("name", name);
            obj.put("ogolneLabel", ogolneLabel);
            obj.put("checked", checked);
            JSONArray arr = new JSONArray();
            for (LearningActivityRow row : activities) {
                arr.put(row.toJsonObject());
            }
            obj.put("activities", arr);
        } catch (JSONException ignored) {}
        return obj;
    }

    public static LearningSubcategory fromJsonObject(JSONObject obj) {
        if (obj == null) return null;
        String id = obj.optString("id", UUID.randomUUID().toString());
        String number = obj.optString("number", "");
        String name = obj.optString("name", "");
        String ogLabel = (!obj.has("ogolneLabel") || obj.isNull("ogolneLabel"))
                ? DEFAULT_OGOLNE_LABEL : obj.optString("ogolneLabel", DEFAULT_OGOLNE_LABEL);
        boolean checked = obj.optBoolean("checked", false);
        List<LearningActivityRow> list = new ArrayList<>();
        JSONArray arr = obj.optJSONArray("activities");
        if (arr != null) {
            for (int i = 0; i < arr.length(); i++) {
                LearningActivityRow row = LearningActivityRow.fromJsonObject(arr.optJSONObject(i));
                if (row != null) list.add(row);
            }
        }
        return new LearningSubcategory(id, number, name, ogLabel, checked, list);
    }
'@
            New  = @'
    public LearningSubcategory copyBlank() {
        List<LearningActivityRow> copied = new ArrayList<>();
        for (LearningActivityRow row : activities) {
            copied.add(row.copyBlank());
        }
        return new LearningSubcategory(UUID.randomUUID().toString(), number, name, ogolneLabel, "", false, copied);
    }

    public LearningSubcategory copyWithData() {
        List<LearningActivityRow> copied = new ArrayList<>();
        for (LearningActivityRow row : activities) {
            copied.add(row.copyWithData());
        }
        return new LearningSubcategory(UUID.randomUUID().toString(), number, name, ogolneLabel, comment, checked, copied);
    }

    public JSONObject toJsonObject() {
        JSONObject obj = new JSONObject();
        try {
            obj.put("id", id);
            obj.put("number", number);
            obj.put("name", name);
            obj.put("ogolneLabel", ogolneLabel);
            if (comment != null && !comment.isEmpty()) {
                obj.put("comment", comment);
            }
            obj.put("checked", checked);
            JSONArray arr = new JSONArray();
            for (LearningActivityRow row : activities) {
                arr.put(row.toJsonObject());
            }
            obj.put("activities", arr);
        } catch (JSONException ignored) {}
        return obj;
    }

    public static LearningSubcategory fromJsonObject(JSONObject obj) {
        if (obj == null) return null;
        String id = obj.optString("id", UUID.randomUUID().toString());
        String number = obj.optString("number", "");
        String name = obj.optString("name", "");
        String ogLabel = (!obj.has("ogolneLabel") || obj.isNull("ogolneLabel"))
                ? DEFAULT_OGOLNE_LABEL : obj.optString("ogolneLabel", DEFAULT_OGOLNE_LABEL);
        String comment = (!obj.has("comment") || obj.isNull("comment"))
                ? "" : obj.optString("comment", "");
        boolean checked = obj.optBoolean("checked", false);
        List<LearningActivityRow> list = new ArrayList<>();
        JSONArray arr = obj.optJSONArray("activities");
        if (arr != null) {
            for (int i = 0; i < arr.length(); i++) {
                LearningActivityRow row = LearningActivityRow.fromJsonObject(arr.optJSONObject(i));
                if (row != null) list.add(row);
            }
        }
        return new LearningSubcategory(id, number, name, ogLabel, comment, checked, list);
    }
'@
        }
    )

    # =========================================================================
    # 2. item_learning_dark_subcategory.xml
    # =========================================================================
    Apply-FilePatch -RelativePath "main\res\layout\item_learning_dark_subcategory.xml" -Replacements @(
        @{
            Name = "Add tvLearningDarkSubComment"
            Old  = @'
    <!-- Activities and -> time/page lines -->
    <LinearLayout
        android:id="@+id/llLearningDarkActivities"
        android:layout_width="match_parent"
        android:layout_height="wrap_content"
        android:orientation="vertical"
        android:paddingStart="10dp"
        android:paddingEnd="10dp"
        android:paddingBottom="6dp" />
'@
            New  = @'
    <!-- Activities and -> time/page lines -->
    <LinearLayout
        android:id="@+id/llLearningDarkActivities"
        android:layout_width="match_parent"
        android:layout_height="wrap_content"
        android:orientation="vertical"
        android:paddingStart="10dp"
        android:paddingEnd="10dp"
        android:paddingBottom="6dp" />

    <!-- Optional Game Comment (Gaming mode) -->
    <TextView
        android:id="@+id/tvLearningDarkSubComment"
        android:layout_width="match_parent"
        android:layout_height="wrap_content"
        android:background="?attr/selectableItemBackground"
        android:lineSpacingExtra="2dp"
        android:paddingStart="10dp"
        android:paddingTop="2dp"
        android:paddingEnd="10dp"
        android:paddingBottom="6dp"
        android:textColor="#B5B5B5"
        android:textSize="12sp"
        android:visibility="gone" />
'@
        }
    )

    # =========================================================================
    # 3. LearningExcelAdapter.java
    # =========================================================================
    Apply-FilePatch -RelativePath "main\java\com\lukaszjag\diet_tracker_android\gui\daily_stats\LearningExcelAdapter.java" -Replacements @(
        @{
            Name = "Import ColorUtils"
            Old  = @'
import androidx.annotation.NonNull;
import androidx.recyclerview.widget.RecyclerView;
'@
            New  = @'
import androidx.annotation.NonNull;
import androidx.core.graphics.ColorUtils;
import androidx.recyclerview.widget.RecyclerView;
'@
        },
        @{
            Name = "Add onGameCommentClicked to listener"
            Old  = @'
        void onSubcategoryOgolneEditClicked(LearningCategory category, LearningSubcategory subcategory);
        void onSumaClicked();
'@
            New  = @'
        void onSubcategoryOgolneEditClicked(LearningCategory category, LearningSubcategory subcategory);
        void onGameCommentClicked(LearningCategory category, LearningSubcategory subcategory);
        void onSumaClicked();
'@
        },
        @{
            Name = "Bind game comment in bindDarkSubcategory"
            Old  = @'
                mRow.setOnClickListener(v -> { if (listener != null) listener.onMetricClicked(cat, sub, act, metric); });
                h.llActivities.addView(mRow);
            }
        }

        int subMins = sub.getTotalMinutes();
        int subPages = sub.getTotalPages();
'@
            New  = @'
                mRow.setOnClickListener(v -> { if (listener != null) listener.onMetricClicked(cat, sub, act, metric); });
                h.llActivities.addView(mRow);
            }
        }

        if (h.tvComment != null) {
            if (table.isGamingMode()) {
                String gameComment = sub.getComment() != null ? sub.getComment().trim() : "";
                h.tvComment.setVisibility(View.VISIBLE);
                if (gameComment.isEmpty()) {
                    h.tvComment.setText("+ Add comment...");
                    h.tvComment.setTextColor(sub.isChecked() ? dimmedChecked : plusColor);
                    h.tvComment.setTextSize(TypedValue.COMPLEX_UNIT_SP, 11.5f);
                    h.tvComment.setPaintFlags(h.tvComment.getPaintFlags() & (~Paint.STRIKE_THRU_TEXT_FLAG));
                } else {
                    String prefix = "Komentarz: ";
                    String full = prefix + gameComment;
                    SpannableString span = new SpannableString(full);
                    int prefixColor = sub.isChecked() ? dimmedChecked : accentColor;
                    span.setSpan(new ForegroundColorSpan(prefixColor), 0, prefix.length(), Spanned.SPAN_EXCLUSIVE_EXCLUSIVE);
                    h.tvComment.setTextColor(sub.isChecked() ? dimmedChecked : activityText);
                    h.tvComment.setText(span);
                    h.tvComment.setTextSize(TypedValue.COMPLEX_UNIT_SP, 12f);
                    if (sub.isChecked()) {
                        h.tvComment.setPaintFlags(h.tvComment.getPaintFlags() | Paint.STRIKE_THRU_TEXT_FLAG);
                    } else {
                        h.tvComment.setPaintFlags(h.tvComment.getPaintFlags() & (~Paint.STRIKE_THRU_TEXT_FLAG));
                    }
                }
                h.tvComment.setOnClickListener(v -> {
                    if (listener != null) listener.onGameCommentClicked(cat, sub);
                });
            } else {
                h.tvComment.setVisibility(View.GONE);
                h.tvComment.setOnClickListener(null);
            }
        }

        int subMins = sub.getTotalMinutes();
        int subPages = sub.getTotalPages();
'@
        },
        @{
            Name = "Bind game comment in bindExcelSubcategoryCard"
            Old  = @'
            actRow.addView(metricsCol);
            h.llActivities.addView(actRow);
        }
    }

    private void bindExcelFooter(FooterRowVH h, boolean isSuma) {
'@
            New  = @'
            actRow.addView(metricsCol);
            h.llActivities.addView(actRow);
        }

        if (table.isGamingMode()) {
            View cDiv = new View(ctx);
            cDiv.setBackgroundColor(borderColor);
            h.llActivities.addView(cDiv, new LinearLayout.LayoutParams(
                    LinearLayout.LayoutParams.MATCH_PARENT, oneDp));

            String gameComment = sub.getComment() != null ? sub.getComment().trim() : "";
            TextView tvCommentCell = new TextView(ctx);
            tvCommentCell.setText(gameComment.isEmpty() ? "+ Add comment..." : ("Komentarz: " + gameComment));
            tvCommentCell.setTextColor(gameComment.isEmpty()
                    ? ColorUtils.setAlphaComponent(baseTextColor, 175)
                    : baseTextColor);
            tvCommentCell.setTextSize(TypedValue.COMPLEX_UNIT_SP, 11f);
            tvCommentCell.setPadding(padH, padV, padH, padV);
            tvCommentCell.setMinimumHeight(dpToPx(ctx, 26));
            tvCommentCell.setGravity(Gravity.CENTER_VERTICAL);
            tvCommentCell.setBackgroundColor(catBg);
            if (sub.isChecked() && !gameComment.isEmpty()) {
                tvCommentCell.setPaintFlags(tvCommentCell.getPaintFlags() | Paint.STRIKE_THRU_TEXT_FLAG);
            }
            tvCommentCell.setOnClickListener(v -> {
                if (listener != null) listener.onGameCommentClicked(cat, sub);
            });
            h.llActivities.addView(tvCommentCell, new LinearLayout.LayoutParams(
                    LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT));
        }
    }

    private void bindExcelFooter(FooterRowVH h, boolean isSuma) {
'@
        },
        @{
            Name = "Add tvComment to DarkSubcategoryVH"
            Old  = @'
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
'@
            New  = @'
    static class DarkSubcategoryVH extends RecyclerView.ViewHolder {
        final View root;
        final TextView tvTitle;
        final TextView tvCheck;
        final ImageButton btnMenu;
        final LinearLayout llActivities;
        final TextView tvComment;
        final TextView tvSummary;
        final View divider;

        DarkSubcategoryVH(@NonNull View itemView) {
            super(itemView);
            root = itemView.findViewById(R.id.learningDarkSubRoot);
            tvTitle = itemView.findViewById(R.id.tvLearningDarkSubTitle);
            tvCheck = itemView.findViewById(R.id.tvLearningDarkSubCheck);
            btnMenu = itemView.findViewById(R.id.btnLearningDarkSubMenu);
            llActivities = itemView.findViewById(R.id.llLearningDarkActivities);
            tvComment = itemView.findViewById(R.id.tvLearningDarkSubComment);
            tvSummary = itemView.findViewById(R.id.tvLearningDarkSubSummary);
            divider = itemView.findViewById(R.id.viewLearningDarkSubDivider);
        }
    }
'@
        }
    )

    # =========================================================================
    # 4. DailyStatsActivity.java
    # =========================================================================
    Apply-FilePatch -RelativePath "main\java\com\lukaszjag\diet_tracker_android\gui\daily_stats\DailyStatsActivity.java" -Replacements @(
        @{
            Name = "Ensure DailyStatsAzureSync schema onCreate"
            Old  = @'
        TimerManager.ensureSchemaOnce(this);
        DailyStatsAzureSync.pullTemplatesFromAzure(this, (anyUpdated, err) -> runOnUiThread(() -> {
'@
            New  = @'
        TimerManager.ensureSchemaOnce(this);
        DailyStatsAzureSync.ensureSchemaOnce(this);
        DailyStatsAzureSync.pullTemplatesFromAzure(this, (anyUpdated, err) -> runOnUiThread(() -> {
'@
        },
        @{
            Name = "Handle onGameCommentClicked in listener"
            Old  = @'
            @Override public void onSubcategoryOgolneEditClicked(LearningCategory category, LearningSubcategory subcategory) { showEditOgolneLabelDialog(subcategory); }
            @Override public void onSumaClicked() { showSumaBreakdownDialog(); }
'@
            New  = @'
            @Override public void onSubcategoryOgolneEditClicked(LearningCategory category, LearningSubcategory subcategory) { showEditOgolneLabelDialog(subcategory); }
            @Override public void onGameCommentClicked(LearningCategory category, LearningSubcategory subcategory) { showEditGameCommentDialog(subcategory); }
            @Override public void onSumaClicked() { showSumaBreakdownDialog(); }
'@
        },
        @{
            Name = "Add comment field in showEditSubcategoryTextDialog"
            Old  = @'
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
                    if (activeSection == DailyStatSection.HOBBY) {
                        for (LearningCategory hc : currentHobbyTable.getCategories()) {
                            if (hc.getSubcategories().contains(subcategory)) {
                                int n = parseSafeInt(subcategory.getNumber());
                                if (n > 0) hc.setNumber(n);
                                hc.setName(subcategory.getNumber() + " - " + subcategory.getName());
                                break;
                            }
                        }
                    }
                    onStructuredTableMutated();
                })
                .setNegativeButton("Cancel", null)
                .create();
        dialog.show();
        ThemeHelper.styleAlertDialog(dialog);
        styleDialogLabels(lblNum, lblName, lblOg);
        styleDialogEditTexts(etNum, etName, etOg);
'@
            New  = @'
        boolean hideOgolne = (activeSection == DailyStatSection.GAMING || activeSection == DailyStatSection.READING_BOOKS);
        if (hideOgolne) {
            lblOg.setVisibility(View.GONE);
            etOg.setVisibility(View.GONE);
        }

        boolean showGameComment = (activeSection == DailyStatSection.GAMING);
        TextView lblComment = new TextView(this);
        lblComment.setText("Comment:");
        lblComment.setPadding(0, pad / 2, 0, 0);
        EditText etComment = new EditText(this);
        etComment.setHint("Write comment about this game...");
        etComment.setInputType(InputType.TYPE_CLASS_TEXT | InputType.TYPE_TEXT_FLAG_MULTI_LINE | InputType.TYPE_TEXT_FLAG_CAP_SENTENCES);
        etComment.setMinLines(2);
        etComment.setText(subcategory.getComment());
        if (showGameComment) {
            ll.addView(lblComment);
            ll.addView(etComment);
        }

        AlertDialog dialog = new AlertDialog.Builder(this)
                .setTitle("Edit Item")
                .setView(ll)
                .setPositiveButton("Save", (d, w) -> {
                    subcategory.setNumber(etNum.getText().toString().trim());
                    subcategory.setName(etName.getText().toString().trim());
                    if (!hideOgolne) subcategory.setOgolneLabel(etOg.getText().toString().trim());
                    if (showGameComment) subcategory.setComment(etComment.getText().toString().trim());
                    if (activeSection == DailyStatSection.HOBBY) {
                        for (LearningCategory hc : currentHobbyTable.getCategories()) {
                            if (hc.getSubcategories().contains(subcategory)) {
                                int n = parseSafeInt(subcategory.getNumber());
                                if (n > 0) hc.setNumber(n);
                                hc.setName(subcategory.getNumber() + " - " + subcategory.getName());
                                break;
                            }
                        }
                    }
                    onStructuredTableMutated();
                })
                .setNegativeButton("Cancel", null)
                .create();
        dialog.show();
        ThemeHelper.styleAlertDialog(dialog);
        styleDialogLabels(lblNum, lblName, lblOg, lblComment);
        styleDialogEditTexts(etNum, etName, etOg, etComment);
'@
        },
        @{
            Name = "Add comment field in showAddGameDialog"
            Old  = @'
        TextView lblTarget = new TextView(this); lblTarget.setText("Target:"); lblTarget.setPadding(0, pad / 2, 0, 0); ll.addView(lblTarget);
        EditText etTarget = new EditText(this); etTarget.setText("x'"); ll.addView(etTarget);

        AlertDialog dialog = new AlertDialog.Builder(this)
                .setTitle("Add Game")
                .setView(sv)
                .setPositiveButton("Add", (d, w) -> {
                    String num = etNum.getText().toString().trim();
                    if (num.isEmpty()) num = String.valueOf(nextNum);
                    String name = etName.getText().toString().trim();
                    if (name.isEmpty()) { Toast.makeText(this, "Enter game name", Toast.LENGTH_SHORT).show(); return; }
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
'@
            New  = @'
        TextView lblTarget = new TextView(this); lblTarget.setText("Target:"); lblTarget.setPadding(0, pad / 2, 0, 0); ll.addView(lblTarget);
        EditText etTarget = new EditText(this); etTarget.setText("x'"); ll.addView(etTarget);

        TextView lblComment = new TextView(this); lblComment.setText("Comment (optional):"); lblComment.setPadding(0, pad / 2, 0, 0); ll.addView(lblComment);
        EditText etComment = new EditText(this);
        etComment.setHint("Write comment about this game...");
        etComment.setInputType(InputType.TYPE_CLASS_TEXT | InputType.TYPE_TEXT_FLAG_MULTI_LINE | InputType.TYPE_TEXT_FLAG_CAP_SENTENCES);
        etComment.setMinLines(2);
        ll.addView(etComment);

        AlertDialog dialog = new AlertDialog.Builder(this)
                .setTitle("Add Game")
                .setView(sv)
                .setPositiveButton("Add", (d, w) -> {
                    String num = etNum.getText().toString().trim();
                    if (num.isEmpty()) num = String.valueOf(nextNum);
                    String name = etName.getText().toString().trim();
                    if (name.isEmpty()) { Toast.makeText(this, "Enter game name", Toast.LENGTH_SHORT).show(); return; }
                    String target = etTarget.getText().toString().trim();
                    if (target.isEmpty()) target = "x'";
                    LearningMetric metric = new LearningMetric(LearningMetric.MetricType.TIME, target);
                    int totalMins = parseSafeInt(etHours.getText().toString()) * 60 + parseSafeInt(etMinutes.getText().toString());
                    if (totalMins > 0) metric.addEntry(totalMins);
                    LearningSubcategory gameSub = new LearningSubcategory(num, name,
                            Collections.singletonList(new LearningActivityRow("", null, Collections.singletonList(metric))));
                    gameSub.setComment(etComment.getText().toString().trim());
                    games.add(gameSub);
                    onStructuredTableMutated();
                })
                .setNegativeButton("Cancel", null)
                .create();
        dialog.show();
        ThemeHelper.styleAlertDialog(dialog);
        styleDialogLabels(lblNum, lblName, lblTime, lblTarget, lblComment);
        styleDialogEditTexts(etNum, etName, etHours, etMinutes, etTarget, etComment);
'@
        },
        @{
            Name = "Add comment menu option in showGamingActionsDialog"
            Old  = @'
                "Add time", "Edit game (# & name)",
'@
            New  = @'
                "Add time", "Add / Edit comment", "Edit game (#, name & comment)",
'@
        },
        @{
            Name = "Update showGamingActionsDialog click indices and add showEditGameCommentDialog"
            Old  = @'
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
'@
            New  = @'
                .setItems(options, (d, which) -> {
                    if (which == 0) {
                        if (!gameSub.getActivities().isEmpty() && !gameSub.getActivities().get(0).getMetrics().isEmpty()) {
                            showAddMetricDialog("Gaming > " + gameSub.getNumber() + ". " + gameSub.getName(),
                                    gameSub.getActivities().get(0).getMetrics().get(0));
                        }
                    } else if (which == 1) showEditGameCommentDialog(gameSub);
                    else if (which == 2) showEditSubcategoryTextDialog(gameSub);
                    else if (which == 3) { gameSub.setChecked(!gameSub.isChecked()); onStructuredTableMutated(); }
                    else if (which == 4 && idx > 0) { Collections.swap(games, idx, idx - 1); onStructuredTableMutated(); }
                    else if (which == 5 && idx >= 0 && idx < games.size() - 1) { Collections.swap(games, idx, idx + 1); onStructuredTableMutated(); }
                    else if (which == 6) {
                        for (LearningActivityRow act : gameSub.getActivities()) {
                            for (LearningMetric m : act.getMetrics()) m.clearLogged();
                        }
                        gameSub.setChecked(false);
                        onStructuredTableMutated();
                    } else if (which == 7) {
                        games.remove(gameSub);
                        onStructuredTableMutated();
                    }
                })
                .setNegativeButton("Close", null)
                .create();
        dialog.show();
        ThemeHelper.styleAlertDialog(dialog);
    }

    private void showEditGameCommentDialog(LearningSubcategory gameSub) {
        if (gameSub == null) return;
        int pad = Math.round(16 * getResources().getDisplayMetrics().density);
        LinearLayout ll = new LinearLayout(this);
        ll.setOrientation(LinearLayout.VERTICAL);
        ll.setPadding(pad, pad, pad, pad);

        TextView lbl = new TextView(this);
        lbl.setText("Comment for " + gameSub.getNumber() + ". " + gameSub.getName() + ":");
        ll.addView(lbl);

        EditText et = new EditText(this);
        et.setMinLines(3);
        et.setHint("Write comment about this game...");
        et.setInputType(InputType.TYPE_CLASS_TEXT | InputType.TYPE_TEXT_FLAG_MULTI_LINE | InputType.TYPE_TEXT_FLAG_CAP_SENTENCES);
        et.setText(gameSub.getComment());
        et.setSelection(et.getText().length());
        ll.addView(et);

        AlertDialog dialog = new AlertDialog.Builder(this)
                .setTitle("Game Comment (" + currentSqlDate + ")")
                .setView(ll)
                .setPositiveButton("Save", (d, w) -> {
                    gameSub.setComment(et.getText().toString().trim());
                    onStructuredTableMutated();
                })
                .setNeutralButton("Clear", (d, w) -> {
                    gameSub.setComment("");
                    onStructuredTableMutated();
                })
                .setNegativeButton("Cancel", null)
                .create();
        dialog.show();
        ThemeHelper.styleAlertDialog(dialog);
        styleDialogLabels(lbl);
        styleDialogEditTexts(et);
    }
'@
        },
        @{
            Name = "Clear item comments in clearAllSectionEntries"
            Old  = @'
        for (LearningCategory cat : table.getCategories()) {
            for (LearningSubcategory sub : cat.getSubcategories()) {
                sub.setChecked(false);
                for (LearningActivityRow act : sub.getActivities()) {
'@
            New  = @'
        for (LearningCategory cat : table.getCategories()) {
            for (LearningSubcategory sub : cat.getSubcategories()) {
                sub.setChecked(false);
                sub.setComment("");
                for (LearningActivityRow act : sub.getActivities()) {
'@
        }
    )

    # =========================================================================
    # 5. GamingStorage.java
    # =========================================================================
    Apply-FilePatch -RelativePath "main\java\com\lukaszjag\diet_tracker_android\tools\daily_stats_tools\gaming\GamingStorage.java" -Replacements @(
        @{
            Name = "Import Locale"
            Old  = @'
import java.util.Collections;
import java.util.List;
'@
            New  = @'
import java.util.Collections;
import java.util.List;
import java.util.Locale;
'@
        },
        @{
            Name = "Parse game comments in importFromColorNoteText"
            Old  = @'
            String target = "x'";
            int loggedMins = 0;
            if (lines.length > 1) {
                String timeLine = lines[1].trim();
                int slashIdx = timeLine.indexOf('/');
                if (slashIdx >= 0 && slashIdx + 1 < timeLine.length()) {
                    target = timeLine.substring(slashIdx + 1).trim();
                }
                loggedMins = StatsDurationParser.parseDurationMinutes(timeLine);
            }

            LearningMetric metric = new LearningMetric(LearningMetric.MetricType.TIME, target);
            if (loggedMins > 0) {
                metric.addEntry(loggedMins);
            }
            LearningSubcategory sub = new LearningSubcategory(
                    num, name,
                    Collections.singletonList(new LearningActivityRow("", null, Collections.singletonList(metric))));
            sub.setChecked(item.isChecked());
            games.add(sub);
'@
            New  = @'
            String target = "x'";
            int loggedMins = 0;
            boolean parsedTimeLine = false;
            StringBuilder commentSb = new StringBuilder();
            for (int i = 1; i < lines.length; i++) {
                String ln = lines[i].trim();
                if (ln.isEmpty()) continue;

                String lower = ln.toLowerCase(Locale.ROOT);
                if (lower.startsWith("komentarz:") || lower.startsWith("comment:")) {
                    String cVal = ln.substring(ln.indexOf(':') + 1).trim();
                    if (!cVal.isEmpty()) {
                        if (commentSb.length() > 0) commentSb.append("\n");
                        commentSb.append(cVal);
                    }
                    continue;
                }

                if (!parsedTimeLine && (ln.contains("'") || ln.contains("\"") || ln.contains("/") || ln.startsWith("->"))) {
                    int slashIdx = ln.indexOf('/');
                    if (slashIdx >= 0 && slashIdx + 1 < ln.length()) {
                        target = ln.substring(slashIdx + 1).trim();
                    }
                    loggedMins = StatsDurationParser.parseDurationMinutes(ln);
                    parsedTimeLine = true;
                } else {
                    String cLine = ln.startsWith("->") ? ln.substring(2).trim() : ln;
                    if (!cLine.isEmpty()) {
                        if (commentSb.length() > 0) commentSb.append("\n");
                        commentSb.append(cLine);
                    }
                }
            }

            LearningMetric metric = new LearningMetric(LearningMetric.MetricType.TIME, target);
            if (loggedMins > 0) {
                metric.addEntry(loggedMins);
            }
            LearningSubcategory sub = new LearningSubcategory(
                    num, name,
                    Collections.singletonList(new LearningActivityRow("", null, Collections.singletonList(metric))));
            sub.setComment(commentSb.toString().trim());
            sub.setChecked(item.isChecked());
            games.add(sub);
'@
        },
        @{
            Name = "Export game comments in exportReadableText"
            Old  = @'
        for (LearningCategory cat : table.getCategories()) {
            for (LearningSubcategory sub : cat.getSubcategories()) {
                sb.append(sub.isChecked() ? "[V] " : "[ ] ")
                  .append(sub.getNumber()).append(". ").append(sub.getName());
                for (LearningActivityRow act : sub.getActivities()) {
                    for (LearningMetric m : act.getMetrics()) {
                        sb.append("\n").append(m.getDisplayText());
                    }
                }
                sb.append("\n");
            }
        }
'@
            New  = @'
        for (LearningCategory cat : table.getCategories()) {
            for (LearningSubcategory sub : cat.getSubcategories()) {
                sb.append(sub.isChecked() ? "[V] " : "[ ] ")
                  .append(sub.getNumber()).append(". ").append(sub.getName());
                for (LearningActivityRow act : sub.getActivities()) {
                    for (LearningMetric m : act.getMetrics()) {
                        sb.append("\n").append(m.getDisplayText());
                    }
                }
                if (!sub.getComment().trim().isEmpty()) {
                    sb.append("\nKomentarz: ").append(sub.getComment().trim());
                }
                sb.append("\n");
            }
        }
'@
        }
    )

    # =========================================================================
    # 6. DailyStatsQueryMaker.java
    # =========================================================================
    Apply-FilePatch -RelativePath "main\java\com\lukaszjag\diet_tracker_android\tools\daily_stats_tools\cloud\DailyStatsQueryMaker.java" -Replacements @(
        @{
            Name = "Add itemComment to ItemLogRow"
            Old  = @'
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
'@
            New  = @'
    public static class ItemLogRow {
        public final String categoryName;
        public final String itemNumber;
        public final String itemName;
        public final String activityName;
        public final String metricType;
        public final int loggedValue;
        public final String loggedExpression;
        public final boolean checked;
        public final String itemComment;

        public ItemLogRow(String categoryName, String itemNumber, String itemName,
                          String activityName, String metricType, int loggedValue,
                          String loggedExpression, boolean checked) {
            this(categoryName, itemNumber, itemName, activityName, metricType,
                    loggedValue, loggedExpression, checked, "");
        }

        public ItemLogRow(String categoryName, String itemNumber, String itemName,
                          String activityName, String metricType, int loggedValue,
                          String loggedExpression, boolean checked, String itemComment) {
            this.categoryName = categoryName != null ? categoryName : "";
            this.itemNumber = itemNumber != null ? itemNumber : "";
            this.itemName = itemName != null ? itemName : "";
            this.activityName = activityName != null ? activityName : "";
            this.metricType = metricType != null ? metricType : "TIME";
            this.loggedValue = loggedValue;
            this.loggedExpression = loggedExpression != null ? loggedExpression : "";
            this.checked = checked;
            this.itemComment = itemComment != null ? itemComment.trim() : "";
        }
    }
'@
        },
        @{
            Name = "Include comment_text in daily_stats_item_logs INSERT"
            Old  = @'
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
'@
            New  = @'
                sb.append("INSERT INTO [diet_tracker_schema].[daily_stats_item_logs] ")
                  .append("([day_date], [section_id], [category_name], [item_number], [item_name], ")
                  .append("[activity_name], [metric_type], [logged_value], [logged_expression], [is_checked], [comment_text]) VALUES ");
                for (int i = start; i < end; i++) {
                    ItemLogRow row = itemLogs.get(i);
                    if (i > start) sb.append(", ");
                    String sqlItemComment = (row.itemComment == null || row.itemComment.trim().isEmpty())
                            ? "NULL" : "N'" + escapeSql(row.itemComment.trim()) + "'";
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
                      .append(row.checked ? 1 : 0).append(", ")
                      .append(sqlItemComment)
                      .append(")");
                }
                sb.append("; ");
'@
        },
        @{
            Name = "Add ensureDailyStatsItemCommentSchemaQuery"
            Old  = @'
    public static String ensureTimersAndTimestampsSchemaQuery() {
        return "SET NOCOUNT ON; BEGIN TRY "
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
                + "END TRY BEGIN CATCH END CATCH; SELECT 1 AS success;";
    }

    public static String ensureTimersAndTimestampsSchemaQuery() {
        return "SET NOCOUNT ON; BEGIN TRY "
'@
        },
        @{
            Name = "Also ensure comment_text column in ensureTimersAndTimestampsSchemaQuery"
            Old  = @'
                + "[client_updated_ms] BIGINT NOT NULL DEFAULT 0, "
                + "[updated_at] DATETIME2 NOT NULL DEFAULT SYSUTCDATETIME()); "
                + "END; "
                + "END TRY BEGIN CATCH END CATCH; SELECT 1 AS success;";
'@
            New  = @'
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
        }
    )

    # =========================================================================
    # 7. DailyStatsAzureSync.java
    # =========================================================================
    Apply-FilePatch -RelativePath "main\java\com\lukaszjag\diet_tracker_android\tools\daily_stats_tools\cloud\DailyStatsAzureSync.java" -Replacements @(
        @{
            Name = "Import Locale"
            Old  = @'
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
'@
            New  = @'
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Locale;
import java.util.Map;
'@
        },
        @{
            Name = "Add schemaEnsured and ensureSchema methods"
            Old  = @'
    private static final String SYNC_PREFS = "DailyStatsSyncMeta";
    private static final long DEBOUNCE_MS = 450L;
'@
            New  = @'
    private static final String SYNC_PREFS = "DailyStatsSyncMeta";
    private static final long DEBOUNCE_MS = 450L;
    private static boolean schemaEnsured = false;

    public static void ensureSchemaOnce(Context context) {
        if (schemaEnsured) return;
        ensureSchema(context, null);
    }

    public static void ensureSchema(Context context, PullCallback callback) {
        String q = DailyStatsQueryMaker.ensureDailyStatsItemCommentSchemaQuery();
        GetFromSQLDatabase.runAzureQueryAIChat(q, new AzureDataCallback() {
            @Override
            public void onSuccess(ArrayList<RowInTable> resultTable) {
                schemaEnsured = true;
                if (callback != null) callback.onComplete(true, null);
            }

            @Override
            public void onFailure(String errorMessage) {
                Log.w(TAG, "Ensure daily_stats_item_logs schema notice: " + errorMessage);
                if (callback != null) callback.onComplete(false, errorMessage);
            }
        });
    }
'@
        },
        @{
            Name = "Auto-migrate and retry on pushSectionNow"
            Old  = @'
    public static void pushSectionNow(Context context, String sqlDate, DailyStatSection section,
                                      LearningExcelTable table, long timestampMs, PullCallback callback) {
        final Context appCtx = context.getApplicationContext();
        List<DailyStatsQueryMaker.ItemLogRow> logs = extractItemLogRows(section, table);
        List<DailyStatsQueryMaker.TimeStampLogRow> tsLogs = extractTimeStampLogs(section, table);
        String query = DailyStatsQueryMaker.upsertDayAndLogsQuery(sqlDate, section, table, logs, tsLogs, timestampMs);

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
'@
            New  = @'
    public static void pushSectionNow(Context context, String sqlDate, DailyStatSection section,
                                      LearningExcelTable table, long timestampMs, PullCallback callback) {
        pushSectionNowInternal(context, sqlDate, section, table, timestampMs, true, callback);
    }

    private static void pushSectionNowInternal(Context context, String sqlDate, DailyStatSection section,
                                               LearningExcelTable table, long timestampMs,
                                               boolean allowSchemaRetry, PullCallback callback) {
        final Context appCtx = context.getApplicationContext();
        List<DailyStatsQueryMaker.ItemLogRow> logs = extractItemLogRows(section, table);
        List<DailyStatsQueryMaker.TimeStampLogRow> tsLogs = extractTimeStampLogs(section, table);
        String query = DailyStatsQueryMaker.upsertDayAndLogsQuery(sqlDate, section, table, logs, tsLogs, timestampMs);

        GetFromSQLDatabase.runAzureQueryAIChat(query, new AzureDataCallback() {
            @Override
            public void onSuccess(ArrayList<RowInTable> resultTable) {
                schemaEnsured = true;
                setCleanSynced(appCtx, sqlDate, section, timestampMs);
                if (callback != null) callback.onComplete(true, null);
            }

            @Override
            public void onFailure(String errorMessage) {
                String lower = errorMessage != null ? errorMessage.toLowerCase(Locale.ROOT) : "";
                if (allowSchemaRetry && (lower.contains("comment_text") || lower.contains("invalid column name"))) {
                    ensureSchema(appCtx, (ok, err) -> {
                        if (ok) {
                            pushSectionNowInternal(appCtx, sqlDate, section, table, timestampMs, false, callback);
                        } else {
                            Log.e(TAG, "Push failed after schema retry for " + sqlDate + " / " + section.getId() + ": " + errorMessage);
                            if (callback != null) callback.onComplete(false, errorMessage);
                        }
                    });
                } else {
                    Log.e(TAG, "Push failed for " + sqlDate + " / " + section.getId() + ": " + errorMessage);
                    if (callback != null) callback.onComplete(false, errorMessage);
                }
            }
        });
    }
'@
        },
        @{
            Name = "Ensure schema before bulk upload"
            Old  = @'
        if (tasks.isEmpty()) {
            if (callback != null) callback.onComplete(0, 0, null);
            return;
        }
        runNextTask(tasks, counts, firstErr, callback);
'@
            New  = @'
        if (tasks.isEmpty()) {
            if (callback != null) callback.onComplete(0, 0, null);
            return;
        }
        ensureSchema(appCtx, (ok, err) -> runNextTask(tasks, counts, firstErr, callback));
'@
        },
        @{
            Name = "Extract item comments into ItemLogRow"
            Old  = @'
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
'@
            New  = @'
        for (LearningCategory cat : table.getCategories()) {
            for (LearningSubcategory sub : cat.getSubcategories()) {
                boolean addedAnyForSub = false;
                String itemTitle = sub.getName().trim().isEmpty() ? sub.getNumber() : sub.getName();
                String itemComment = sub.getComment() != null ? sub.getComment().trim() : "";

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
                                    sub.isChecked(),
                                    itemComment
                            ));
                            addedAnyForSub = true;
                        }
                    }
                }
                if (!addedAnyForSub && (sub.isChecked() || !itemComment.isEmpty())) {
                    rows.add(new DailyStatsQueryMaker.ItemLogRow(
                            cat.getName(), sub.getNumber(), itemTitle, "", "COUNT", 0,
                            sub.isChecked() ? "Done" : "", sub.isChecked(), itemComment));
                }
            }
        }
'@
        }
    )

    # =========================================================================
    # 8. DailyStatsToolsTest.java
    # =========================================================================
    Apply-FilePatch -RelativePath "test\java\com\lukaszjag\diet_tracker_android\DailyStatsToolsTest.java" -Replacements @(
        @{
            Name = "Import GamingStorage"
            Old  = @'
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.gaming.GamingTemplateProvider;
'@
            New  = @'
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.gaming.GamingStorage;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.gaming.GamingTemplateProvider;
'@
        },
        @{
            Name = "Add gamingItemCommentRoundTripsInJsonColorNoteAndAzureSql test"
            Old  = @'
        String fullSql = DailyStatsQueryMaker.upsertDayAndLogsQuery(
                "2026-12-28", DailyStatSection.LEARNING, learning,
                DailyStatsAzureSync.extractItemLogRows(DailyStatSection.LEARNING, learning),
                tsLogs, 1766908200000L);
        assertTrue(fullSql.contains("daily_stats_timestamps"));
    }
}
'@
            New  = @'
        String fullSql = DailyStatsQueryMaker.upsertDayAndLogsQuery(
                "2026-12-28", DailyStatSection.LEARNING, learning,
                DailyStatsAzureSync.extractItemLogRows(DailyStatSection.LEARNING, learning),
                tsLogs, 1766908200000L);
        assertTrue(fullSql.contains("daily_stats_timestamps"));
    }

    @Test
    public void gamingItemCommentRoundTripsInJsonColorNoteAndAzureSql() {
        LearningExcelTable gaming = GamingTemplateProvider.buildDefaultGamingTable();

        LearningMetric m1 = new LearningMetric(LearningMetric.MetricType.TIME, "x'");
        m1.addEntry(45);
        LearningSubcategory game1 = new LearningSubcategory("1", "CS2",
                Collections.singletonList(new LearningActivityRow("", null, Collections.singletonList(m1))));
        game1.setComment("Premier z O'Connorem");

        LearningMetric m2 = new LearningMetric(LearningMetric.MetricType.TIME, "x'");
        LearningSubcategory game2 = new LearningSubcategory("2", "Wied\u017Amin 3",
                Collections.singletonList(new LearningActivityRow("", null, Collections.singletonList(m2))));
        game2.setComment("Nowy quest");

        gaming.getCategories().get(0).getSubcategories().add(game1);
        gaming.getCategories().get(0).getSubcategories().add(game2);

        LearningExcelTable decoded = LearningExcelTable.fromJsonObject(gaming.toJsonObject());
        assertEquals("Premier z O'Connorem", decoded.getCategories().get(0).getSubcategories().get(0).getComment());
        assertEquals("Nowy quest", decoded.getCategories().get(0).getSubcategories().get(1).getComment());

        LearningExcelTable copiedWithData = gaming.copyWithData();
        assertEquals("Premier z O'Connorem", copiedWithData.getCategories().get(0).getSubcategories().get(0).getComment());

        LearningExcelTable copiedBlank = gaming.copyBlank();
        assertEquals("", copiedBlank.getCategories().get(0).getSubcategories().get(0).getComment());

        String exported = GamingStorage.exportReadableText("2026-12-29", gaming);
        assertTrue(exported.contains("Komentarz: Premier z O'Connorem"));
        assertTrue(exported.contains("Komentarz: Nowy quest"));

        LearningExcelTable reimported = GamingStorage.importFromColorNoteText(exported);
        assertEquals(2, reimported.getTotalSubcategoryCount());
        assertEquals("Premier z O'Connorem", reimported.getCategories().get(0).getSubcategories().get(0).getComment());
        assertEquals(45, reimported.getCategories().get(0).getSubcategories().get(0).getTotalMinutes());
        assertEquals("Nowy quest", reimported.getCategories().get(0).getSubcategories().get(1).getComment());
        assertEquals(0, reimported.getCategories().get(0).getSubcategories().get(1).getTotalMinutes());

        List<DailyStatsQueryMaker.ItemLogRow> logs = DailyStatsAzureSync.extractItemLogRows(DailyStatSection.GAMING, gaming);
        assertEquals(2, logs.size());
        assertEquals("Premier z O'Connorem", logs.get(0).itemComment);
        assertEquals("Nowy quest", logs.get(1).itemComment);

        String upsertSql = DailyStatsQueryMaker.upsertDayAndLogsQuery(
                "2026-12-29", DailyStatSection.GAMING, gaming, logs, 1766990000000L);
        assertTrue(upsertSql.contains("[comment_text]"));
        assertTrue(upsertSql.contains("N'Premier z O''Connorem'"));
        assertTrue(upsertSql.contains("N'Nowy quest'"));

        String schemaSql = DailyStatsQueryMaker.ensureDailyStatsItemCommentSchemaQuery();
        assertTrue(schemaSql.contains("ALTER TABLE [diet_tracker_schema].[daily_stats_item_logs] ADD [comment_text] NVARCHAR(MAX) NULL"));
    }
}
'@
        }
    )

    Write-Host ""
    Write-Host "All gaming comment changes were applied successfully!" -ForegroundColor Cyan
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