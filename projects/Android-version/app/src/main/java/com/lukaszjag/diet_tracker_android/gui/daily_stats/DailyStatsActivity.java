package com.lukaszjag.diet_tracker_android.gui.daily_stats;

import android.content.ClipData;
import android.content.ClipboardManager;
import android.content.Context;
import android.content.Intent;
import android.graphics.Color;
import android.graphics.Typeface;
import android.graphics.drawable.GradientDrawable;
import android.net.Uri;
import android.os.Bundle;
import android.text.Editable;
import android.text.InputType;
import android.text.TextWatcher;
import android.view.Gravity;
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
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.gaming.GamingStorage;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.general.GeneralStatsStorage;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.general.GeneralStatsSyncHelper;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.hobby.HobbyStorage;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.cloud.DailyStatsAzureSync;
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
    private Button btnTimers;
    private Button btnAddItem;
    private Button btnMenu;
    private boolean hasCompletedInitialLoad = false;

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
    private LearningExcelAdapter hobbyAdapter;
    private LearningExcelAdapter gamingAdapter;

    private String currentSqlDate;
    private String lastAzurePulledDate = "";
    private DailyStatSection activeSection = DailyStatSection.GENERAL_STATS;
    private List<DailyStatItem> currentItems = new ArrayList<>();
    private LearningExcelTable currentGeneralTable = new LearningExcelTable();
    private LearningExcelTable currentLearningTable = new LearningExcelTable();
    private LearningExcelTable currentReadingTable = new LearningExcelTable();
    private LearningExcelTable currentHobbyTable = new LearningExcelTable();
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
        hasCompletedInitialLoad = true;
        applyStyle();

        TimerManager.ensureSchemaOnce(this);
        DailyStatsAzureSync.ensureSchemaOnce(this);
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

    @Override
    protected void onPause() {
        super.onPause();
        DailyStatsAzureSync.flushPending(this);
    }

    private boolean isStructuredSection() {
        return true;
    }

    private LearningExcelTable getActiveTable() {
        if (activeSection == DailyStatSection.GENERAL_STATS) return currentGeneralTable;
        if (activeSection == DailyStatSection.READING_BOOKS) return currentReadingTable;
        if (activeSection == DailyStatSection.HOBBY) return currentHobbyTable;
        if (activeSection == DailyStatSection.GAMING) return currentGamingTable;
        return currentLearningTable;
    }

    private LearningExcelAdapter getActiveStructuredAdapter() {
        if (activeSection == DailyStatSection.GENERAL_STATS) return generalAdapter;
        if (activeSection == DailyStatSection.READING_BOOKS) return readingAdapter;
        if (activeSection == DailyStatSection.HOBBY) return hobbyAdapter;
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
        btnTimers = findViewById(R.id.btnDailyStatsTimers);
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
        hobbyAdapter = new LearningExcelAdapter();
        gamingAdapter = new LearningExcelAdapter();
    }

    private void setupListeners() {
        btnBack.setOnClickListener(v -> finish());
        btnAddItem.setOnClickListener(v -> {
            if (activeSection == DailyStatSection.GAMING) showAddGameDialog();
            else if (activeSection == DailyStatSection.READING_BOOKS) showAddBookDialog();
            else if (activeSection == DailyStatSection.HOBBY) showHobbyAddChooserDialog();
            else showStructuredAddChooserDialog();
        });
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
                showAddMetricDialog(path, metric, category, subcategory, activity);
            }
            @Override public void onStartTimerClicked(LearningCategory category, LearningSubcategory subcategory,
                                            LearningActivityRow activity, LearningMetric metric) {
                showStartTimerDialogForMetric(category, subcategory, activity, metric);
            }
            @Override public void onGeneralSummaryMetricClicked(String label, LearningMetric metric) { showAddMetricDialog("General stats > " + label, metric, null, null, null); }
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
            @Override public void onGameCommentClicked(LearningCategory category, LearningSubcategory subcategory) { showEditGameCommentDialog(subcategory); }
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

    private void syncHobbyIntoGeneralStatsForCurrentDate() {
        LearningExcelTable genTable = GeneralStatsStorage.loadTable(this, currentSqlDate);
        GeneralStatsSyncHelper.syncHobbyIntoGeneralStats(currentHobbyTable, genTable);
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
        tvToolbarTitle.setText("Daily stats • " + activeSection.getDisplayName());
        try {
            Date parsed = sqlDateFormat.parse(currentSqlDate);
            String formatted = parsed != null ? displayDateFormat.format(parsed) : currentSqlDate;
            String today = MyDate.getCurrentDayInSQLFormat();
            tvDateDisplay.setText(currentSqlDate.equals(today) ? "Today • " + formatted : formatted);
        } catch (Exception e) {
            tvDateDisplay.setText(currentSqlDate);
        }

        if (activeSection == DailyStatSection.GENERAL_STATS) {
            int mins = currentGeneralTable.getEffectiveNaukaMinutes();
            String savedTag = GeneralStatsStorage.hasSavedDay(this, currentSqlDate) ? "Saved" : "Template";
            tvSectionStatsInfo.setText(String.format(Locale.getDefault(),
                    "Ogólne: %d/%d | Nauka: %d/%d | %s (%s)",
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
            info.append("Łączny czas: ").append(totalMins > 0 ? StatsDurationParser.formatMinutes(totalMins) : "0'");
            if (!tgt.isEmpty()) info.append("/").append(tgt);
            if (totalPages > 0) info.append(" | ").append(totalPages).append(" str.");
            info.append(" | Logged: ").append(currentLearningTable.getLoggedMetricCount()).append(" (").append(savedTag).append(")");
            tvSectionStatsInfo.setText(info.toString());
            btnSecondaryAction.setVisibility(View.GONE);
            btnQuickAction.setText(areAllCategoriesCollapsed(currentLearningTable) ? "Expand All" : "Collapse All");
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
            btnSecondaryAction.setVisibility(View.GONE);
            btnQuickAction.setText("+ Add Book");
        } else if (activeSection == DailyStatSection.HOBBY) {
            int totalMins = currentHobbyTable.getTotalMinutes();
            String savedTag = HobbyStorage.hasSavedDay(this, currentSqlDate) ? "Saved" : "Template";
            String tgt = currentHobbyTable.getTopTotalTarget();
            String expr = totalMins > 0 ? currentHobbyTable.getFormattedTimeExpression() : "0'";
            tvSectionStatsInfo.setText(String.format(Locale.getDefault(),
                    "Łączny czas: %s%s | Hobbies: %d (%s)", expr, tgt.isEmpty() ? "" : "/" + tgt,
                    currentHobbyTable.getTotalSubcategoryCount(), savedTag));
            btnSecondaryAction.setVisibility(View.GONE);
            btnQuickAction.setText("+ Add Hobby");
        } else {
            int totalMins = currentGamingTable.getTotalMinutes();
            String savedTag = GamingStorage.hasSavedDay(this, currentSqlDate) ? "Saved" : "Template";
            String tgt = currentGamingTable.getTopTotalTarget();
            String expr = totalMins > 0 ? currentGamingTable.getFormattedTimeExpression() : "0'";
            tvSectionStatsInfo.setText(String.format(Locale.getDefault(),
                    "Łączny czas: %s%s | Games: %d (%s)", expr, tgt.isEmpty() ? "" : "/" + tgt,
                    currentGamingTable.getTotalSubcategoryCount(), savedTag));
            btnSecondaryAction.setVisibility(View.GONE);
            btnQuickAction.setText("+ Add Game");
        }
        updateTimersToolbarButton();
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
        hobbyAdapter.setUiStyleMode(styleMode);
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

        updateTimersToolbarButton();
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
    // STRUCTURED SECTION DIALOGS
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
                    if (name.isEmpty()) { Toast.makeText(this, "Enter category name", Toast.LENGTH_SHORT).show(); return; }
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

            String defaultBanner = table.isHobbyMode() ? LearningExcelTable.DEFAULT_HOBBY_TOP_BANNER
                    : (table.isGamingMode() ? LearningExcelTable.DEFAULT_GAMING_TOP_BANNER
                    : (table.isReadingMode() ? LearningExcelTable.DEFAULT_READING_TOP_BANNER
                    : (table.isGeneralStatsMode() ? LearningExcelTable.DEFAULT_GENERAL_TOP_BANNER : LearningExcelTable.DEFAULT_TOP_BANNER)));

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
                    if (showGameComment) {
                        subcategory.setComment(etComment.getText().toString().trim());
                        TimerManager.syncGamingCommentToActiveTimers(this, currentSqlDate, subcategory);
                    }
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
                    if (name.isEmpty()) { Toast.makeText(this, "Enter topic name", Toast.LENGTH_SHORT).show(); return; }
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
                                else if (which == 1 && idx > 0) { Collections.swap(acts, idx, idx - 1); onStructuredTableMutated(); }
                                else if (which == 2 && idx >= 0 && idx < acts.size() - 1) { Collections.swap(acts, idx, idx + 1); onStructuredTableMutated(); }
                                else if (which == 3) { acts.remove(activity); onStructuredTableMutated(); }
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
        EditText etTarget = new EditText(this); etTarget.setHint("Target (e.g. 3\", 4\", 20, 20')"); etTarget.setText(table.getTopTotalTarget()); ll.addView(etTarget);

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
                    originalMetric.getTimeStamps().clear();
                    originalMetric.getTimeStamps().addAll(draft.getTimeStamps());
                    originalMetric.setCustomText(draft.getCustomText());

                    if (activeSection == DailyStatSection.GENERAL_STATS) {
                        if (originalMetric == currentGeneralTable.getCzytanieStronMetric()) {
                            GeneralStatsSyncHelper.syncSummaryPagesToOgolne(currentGeneralTable);
                        } else if (originalMetric == currentGeneralTable.getCzasHobbyMetric()) {
                            GeneralStatsSyncHelper.syncSummaryHobbyToOgolne(currentGeneralTable);
                        }
                    } else if (activeSection == DailyStatSection.HOBBY) {
                        for (LearningCategory hc : currentHobbyTable.getCategories()) {
                            for (LearningSubcategory hs : hc.getSubcategories()) {
                                for (LearningActivityRow ha : hs.getActivities()) {
                                    if (ha.getMetrics().contains(originalMetric)) {
                                        hs.setChecked(hs.getTotalMinutes() >= 20);
                                    }
                                }
                            }
                        }
                    }

                    onStructuredTableMutated();
                })
                .setNegativeButton("Cancel", null)
                .create();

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

    private void showSubcategoryActionsDialog(LearningCategory category, LearningSubcategory subcategory) {
        List<LearningSubcategory> subs = category.getSubcategories();
        int idx = subs.indexOf(subcategory);

        String[] options = new String[]{
                "Edit topic text (# & name)",
                "Add activity row to " + (subcategory.getName().isEmpty() ? subcategory.getNumber() : subcategory.getName()),
                subcategory.isChecked() ? "Unmark Done" : "Mark Topic Done ✓",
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
                    if (actName.isEmpty()) { Toast.makeText(this, "Enter activity name", Toast.LENGTH_SHORT).show(); return; }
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
                        sb.append("• ").append(book.getNumber()).append(". ").append(book.getName())
                          .append(": ").append(book.getActivities().get(0).getMetrics().get(0).getDisplayText()).append("\n");
                    }
                }
            }
            if (!any) sb.append("(No pages logged yet today)");
        } else {
            int totalMins = table.isGeneralStatsMode() ? table.getNaukaSubcategoriesMinutes() : table.getTotalMinutes();
            int totalPages = table.getTotalPages();
            String timeExpr = (table.isGamingMode() || table.isHobbyMode()) && totalMins > 0
                    ? table.getFormattedTimeExpression()
                    : (totalMins > 0 ? StatsDurationParser.formatMinutes(totalMins) : "0'");
            sb.append("Total Time: ").append(timeExpr);
            if (!tgt.isEmpty()) sb.append(" / ").append(tgt);
            sb.append("\n");
            if (totalPages > 0) sb.append("Total Pages: ").append(totalPages).append(" str.\n");
            sb.append("\nBreakdown:\n");
            boolean any = false;
            for (LearningCategory cat : table.getCategories()) {
                if (table.isGamingMode() || table.isHobbyMode()) {
                    for (LearningSubcategory g : cat.getSubcategories()) {
                        if (g.getTotalMinutes() > 0) {
                            any = true;
                            sb.append("• ").append(g.getNumber()).append(". ").append(g.getName())
                              .append(": ").append(StatsDurationParser.formatMinutes(g.getTotalMinutes())).append("\n");
                        }
                    }
                } else {
                    int cMins = cat.getTotalMinutes();
                    int cPages = cat.getTotalPages();
                    if (cMins > 0 || cPages > 0) {
                        any = true;
                        sb.append("• ").append(cat.getName()).append(": ");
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
    // READING BOOKS, HOBBY, GAMING DIALOGS
    // =========================================================================

    private void showAddBookDialog() {
        if (currentReadingTable.getCategories().isEmpty()) {
            currentReadingTable.getCategories().add(new LearningCategory(1, "Książki", "#4E6E8E", false, new ArrayList<>()));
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
                    if (title.isEmpty()) { Toast.makeText(this, "Enter book title", Toast.LENGTH_SHORT).show(); return; }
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
                "Add pages", "Edit book (# & title)",
                bookSub.isChecked() ? "Unmark Done" : "Mark Book Done ✓",
                "Move book up", "Move book down", "Clear logged pages", "Delete book"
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
            for (int i = 0; i < books.size(); i++) books.get(i).setNumber(String.valueOf(i + 1));
        }
        onStructuredTableMutated();
        Toast.makeText(this, "Books re-numbered 1..N", Toast.LENGTH_SHORT).show();
    }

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
                hobbySub.isChecked() ? "Unmark Done" : "Mark Hobby Done ✓",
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
    }

    private void showGamingActionsDialog(LearningCategory category, LearningSubcategory gameSub) {
        List<LearningSubcategory> games = category.getSubcategories();
        int idx = games.indexOf(gameSub);

        String[] options = new String[]{
                "Add time", "Add / Edit comment", "Edit game (#, name & comment)",
                gameSub.isChecked() ? "Unmark Done" : "Mark Game Done ✓",
                "Move game up", "Move game down", "Clear logged time", "Delete game"
        };

        AlertDialog dialog = new AlertDialog.Builder(this)
                .setTitle(gameSub.getNumber() + ". " + gameSub.getName())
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
                    TimerManager.syncGamingCommentToActiveTimers(this, currentSqlDate, gameSub);
                    onStructuredTableMutated();
                })
                .setNeutralButton("Clear", (d, w) -> {
                    gameSub.setComment("");
                    TimerManager.syncGamingCommentToActiveTimers(this, currentSqlDate, gameSub);
                    onStructuredTableMutated();
                })
                .setNegativeButton("Cancel", null)
                .create();
        dialog.show();
        ThemeHelper.styleAlertDialog(dialog);
        styleDialogLabels(lbl);
        styleDialogEditTexts(et);
    }

    private void renumberGames() {
        for (LearningCategory cat : currentGamingTable.getCategories()) {
            List<LearningSubcategory> games = cat.getSubcategories();
            for (int i = 0; i < games.size(); i++) games.get(i).setNumber(String.valueOf(i + 1));
        }
        onStructuredTableMutated();
        Toast.makeText(this, "Games re-numbered 1..N", Toast.LENGTH_SHORT).show();
    }

    // =========================================================================
    // TOOLBAR MENU & CROSS-SECTION ACTIONS
    // =========================================================================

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

    private void clearAllSectionEntries() {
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
                sub.setComment("");
                if (activeSection == DailyStatSection.GAMING) {
                    TimerManager.syncGamingCommentToActiveTimers(this, currentSqlDate, sub);
                }
                for (LearningActivityRow act : sub.getActivities()) {
                    for (LearningMetric m : act.getMetrics()) m.clearLogged();
                }
            }
        }
        table.setComment("");
        onStructuredTableMutated();
    }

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

    private void saveCurrentAsTemplate() {
        if (activeSection == DailyStatSection.GENERAL_STATS) GeneralStatsStorage.saveAsTemplate(this, currentGeneralTable);
        else if (activeSection == DailyStatSection.LEARNING) LearningExcelStorage.saveAsTemplate(this, currentLearningTable);
        else if (activeSection == DailyStatSection.READING_BOOKS) ReadingBooksStorage.saveAsTemplate(this, currentReadingTable);
        else if (activeSection == DailyStatSection.HOBBY) HobbyStorage.saveAsTemplate(this, currentHobbyTable);
        else GamingStorage.saveAsTemplate(this, currentGamingTable);

        DailyStatsAzureSync.pushTemplate(this, activeSection, getActiveTable());
        Toast.makeText(this, activeSection.getDisplayName() + " saved as template & synced to Azure!", Toast.LENGTH_SHORT).show();
    }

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
                + "• Czas nauki: " + (learnStr.isEmpty() ? "-" : learnStr) + "\n"
                + "• Czas hobby: " + (hobbyStr.isEmpty() ? "-" : hobbyStr) + "\n"
                + "• Przeczytane strony: " + (pagesStr.isEmpty() ? "0" : pagesStr + " str.") + "\n"
                + "• Czas grania: " + (gamingStr.isEmpty() ? "-" : gamingStr) + "\n"
                + "• Nauka - Granie (Różnica): " + (diffStr.isEmpty() ? "-" : diffStr) + "\n\n"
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