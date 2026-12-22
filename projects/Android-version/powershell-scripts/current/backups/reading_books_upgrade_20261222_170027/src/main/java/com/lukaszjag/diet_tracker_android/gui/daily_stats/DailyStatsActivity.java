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
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.general.GeneralStatsStorage;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.gaming.GamingStorage;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.general.GeneralStatsSyncHelper;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.learning.LearningActivityRow;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.learning.LearningCategory;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.learning.LearningExcelStorage;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.learning.LearningExcelTable;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.learning.LearningMetric;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.learning.LearningSubcategory;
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
    private LearningExcelAdapter gamingAdapter;

    private String currentSqlDate;
    private DailyStatSection activeSection = DailyStatSection.GENERAL_STATS;
    private List<DailyStatItem> currentItems = new ArrayList<>();
    private LearningExcelTable currentGeneralTable = new LearningExcelTable();
    private LearningExcelTable currentLearningTable = new LearningExcelTable();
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
        gamingAdapter = new LearningExcelAdapter();
    }

    private void setupListeners() {
        btnBack.setOnClickListener(v -> finish());
        btnAddItem.setOnClickListener(v -> {
            if (activeSection == DailyStatSection.GAMING) {
                showAddGameDialog();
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
                String path = category.getName() + " > " + subcategory.getNumber()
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
        };

        generalAdapter.setListener(structuredListener);
        learningAdapter.setListener(structuredListener);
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
                    LearningExcelTable lt = LearningExcelStorage.loadTable(this, currentSqlDate);
                    GeneralStatsSyncHelper.syncLearningIntoGeneralStats(lt, currentGeneralTable);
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
            int ogC = currentGeneralTable.getOgolneCheckedCount();
            int ogT = currentGeneralTable.getOgolneTotalCount();
            int nkC = currentGeneralTable.getNaukaCheckedCount();
            int nkT = currentGeneralTable.getNaukaTotalCount();
            int mins = currentGeneralTable.getEffectiveNaukaMinutes();
            String savedTag = GeneralStatsStorage.hasSavedDay(this, currentSqlDate) ? "Saved" : "Template";
            tvSectionStatsInfo.setText(String.format(Locale.getDefault(),
                    "Ogólne: %d/%d | Nauka: %d/%d | %s (%s)",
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
            info.append("Łączny czas: ").append(totalMins > 0 ? StatsDurationParser.formatMinutes(totalMins) : "0'");
            if (!tgt.isEmpty()) info.append("/").append(tgt);
            if (totalPages > 0) {
                info.append(" | ").append(totalPages).append(" str.");
            }
            info.append(" | Logged: ").append(loggedCells).append(" (").append(savedTag).append(")");
            tvSectionStatsInfo.setText(info.toString());

            btnSecondaryAction.setVisibility(View.GONE);
            btnQuickAction.setText(areAllCategoriesCollapsed(currentLearningTable) ? "Expand All" : "Collapse All");
        } else if (activeSection == DailyStatSection.GAMING) {
            int totalMins = currentGamingTable.getTotalMinutes();
            int gameCount = currentGamingTable.getTotalSubcategoryCount();
            String savedTag = GamingStorage.hasSavedDay(this, currentSqlDate) ? "Saved" : "Template";
            String tgt = currentGamingTable.getTopTotalTarget();
            String expr = totalMins > 0 ? currentGamingTable.getFormattedTimeExpression() : "0'";
            tvSectionStatsInfo.setText(String.format(Locale.getDefault(),
                    "Łączny czas: %s%s | Games: %d (%s)",
                    expr,
                    tgt.isEmpty() ? "" : "/" + tgt,
                    gameCount,
                    savedTag));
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

        int activeBg = isDarkMode
                ? Color.parseColor("#2A2A2A")
                : AppSettings.getAppColorByKey(this, AppColorConfig.KEY_ACCENT);
        int inactiveBg = isDarkMode
                ? Color.parseColor("#181818")
                : AppSettings.getAppColorByKey(this, AppColorConfig.KEY_CARD_BG);
        int activeBorder = isDarkMode
                ? Color.parseColor("#4DB6AC")
                : AppSettings.getAppColorByKey(this, AppColorConfig.KEY_ACCENT);
        int inactiveBorder = isDarkMode
                ? Color.parseColor("#2D2D2D")
                : AppSettings.getAppColorByKey(this, AppColorConfig.KEY_DIVIDER);
        int activeText = isDarkMode ? Color.parseColor("#4DB6AC") : Color.WHITE;
        int inactiveText = isDarkMode
                ? Color.parseColor("#A8A8A8")
                : AppSettings.getAppColorByKey(this, AppColorConfig.KEY_PRIMARY_TEXT);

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

    // =========================================================================
    // STRUCTURED SECTION DIALOGS (SHARED BY BOTH GENERAL STATS & LEARNING)
    // =========================================================================

    private void showEditGeneralSummaryLabelsDialog() {
        int pad = Math.round(16 * getResources().getDisplayMetrics().density);
        ScrollView sv = new ScrollView(this);
        LinearLayout ll = new LinearLayout(this);
        ll.setOrientation(LinearLayout.VERTICAL);
        ll.setPadding(pad, pad, pad, pad);
        sv.addView(ll);

        EditText etLearn = new EditText(this);
        etLearn.setText(currentGeneralTable.getCzasNaukiLabel());
        ll.addView(etLearn);

        EditText etHobby = new EditText(this);
        etHobby.setText(currentGeneralTable.getCzasHobbyLabel());
        ll.addView(etHobby);

        EditText etPages = new EditText(this);
        etPages.setText(currentGeneralTable.getCzytanieStronLabel());
        ll.addView(etPages);

        EditText etGame = new EditText(this);
        etGame.setText(currentGeneralTable.getCzasGraniaLabel());
        ll.addView(etGame);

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

        int pText = AppSettings.getAppColorByKey(this, AppColorConfig.KEY_PRIMARY_TEXT);
        int sText = AppSettings.getAppColorByKey(this, AppColorConfig.KEY_SECONDARY_TEXT);
        int accent = AppSettings.getAppColorByKey(this, AppColorConfig.KEY_ACCENT);
        for (EditText et : new EditText[]{etLearn, etHobby, etPages, etGame}) ThemeHelper.applyEditTextColors(et, pText, sText, accent);
    }

    private void showEditNaukaGranieLabelsDialog() {
        int pad = Math.round(16 * getResources().getDisplayMetrics().density);
        LinearLayout ll = new LinearLayout(this);
        ll.setOrientation(LinearLayout.VERTICAL);
        ll.setPadding(pad, pad, pad, pad);

        EditText etTop = new EditText(this);
        etTop.setText(currentGeneralTable.getNaukaGranieLabel());
        ll.addView(etTop);

        EditText etDiff = new EditText(this);
        etDiff.setText(currentGeneralTable.getRoznicaLabel());
        ll.addView(etDiff);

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

        int pText = AppSettings.getAppColorByKey(this, AppColorConfig.KEY_PRIMARY_TEXT);
        int sText = AppSettings.getAppColorByKey(this, AppColorConfig.KEY_SECONDARY_TEXT);
        int accent = AppSettings.getAppColorByKey(this, AppColorConfig.KEY_ACCENT);
        ThemeHelper.applyEditTextColors(etTop, pText, sText, accent);
        ThemeHelper.applyEditTextColors(etDiff, pText, sText, accent);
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
        ThemeHelper.applyEditTextColors(et, AppSettings.getAppColorByKey(this, AppColorConfig.KEY_PRIMARY_TEXT),
                AppSettings.getAppColorByKey(this, AppColorConfig.KEY_SECONDARY_TEXT),
                AppSettings.getAppColorByKey(this, AppColorConfig.KEY_ACCENT));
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
                    if (which == 0) {
                        showAddActivityDialog(null, null);
                    } else if (which == 1) {
                        showAddSubcategoryDialog(null);
                    } else if (which == 2) {
                        showAddMainCategoryDialog();
                    }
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
                    if (which == 0) {
                        showEditMainCategoryDialog(category);
                    } else if (which == 1) {
                        showAddSubcategoryDialog(category);
                    } else if (which == 2) {
                        category.setCollapsed(!category.isCollapsed());
                        getActiveStructuredAdapter().rebuildDisplayRows();
                        updateHeaderAndSectionButtons();
                    } else if (which == 3) {
                        if (idx > 0) {
                            Collections.swap(cats, idx, idx - 1);
                            onStructuredTableMutated();
                        }
                    } else if (which == 4) {
                        if (idx >= 0 && idx < cats.size() - 1) {
                            Collections.swap(cats, idx, idx + 1);
                            onStructuredTableMutated();
                        }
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

        TextView lblNum = new TextView(this);
        lblNum.setText("Category Number:");
        ll.addView(lblNum);

        EditText etNum = new EditText(this);
        etNum.setInputType(InputType.TYPE_CLASS_NUMBER);
        etNum.setText(String.valueOf(category.getNumber()));
        ll.addView(etNum);

        TextView lblName = new TextView(this);
        lblName.setText("Main Category Name:");
        lblName.setPadding(0, pad / 2, 0, 0);
        ll.addView(lblName);

        EditText etName = new EditText(this);
        etName.setInputType(InputType.TYPE_CLASS_TEXT | InputType.TYPE_TEXT_FLAG_MULTI_LINE | InputType.TYPE_TEXT_FLAG_CAP_SENTENCES);
        etName.setText(category.getName());
        ll.addView(etName);

        TextView lblDark = new TextView(this);
        lblDark.setText("Dark List Header Text:");
        lblDark.setPadding(0, pad / 2, 0, 0);
        ll.addView(lblDark);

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
                if (!updatingDarkFromCode[0]) {
                    darkManuallyEdited[0] = true;
                }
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
                    String nextAuto = n + " - " + clean;
                    updatingDarkFromCode[0] = true;
                    etDark.setText(nextAuto);
                    updatingDarkFromCode[0] = false;
                }
            }
            @Override public void afterTextChanged(Editable s) {}
        };
        etNum.addTextChangedListener(autoSyncWatcher);
        etName.addTextChangedListener(autoSyncWatcher);

        TextView lblColor = new TextView(this);
        lblColor.setText("Excel Background Color (#HEX):");
        lblColor.setPadding(0, pad / 2, 0, 0);
        ll.addView(lblColor);

        EditText etColor = new EditText(this);
        etColor.setInputType(InputType.TYPE_CLASS_TEXT);
        etColor.setText(category.getBgColorHex());
        ll.addView(etColor);

        AlertDialog dialog = new AlertDialog.Builder(this)
                .setTitle("Edit Main Category")
                .setView(sv)
                .setPositiveButton("Save", (d, w) -> {
                    int newNum = parseSafeInt(etNum.getText().toString());
                    if (newNum >= 0 && !etNum.getText().toString().trim().isEmpty()) {
                        category.setNumber(newNum);
                    }
                    String newName = etName.getText().toString().trim();
                    if (!newName.isEmpty()) category.setName(newName);

                    String enteredDark = etDark.getText().toString().trim();
                    String expectedAuto = category.getAutoDarkDisplayText();
                    if (enteredDark.isEmpty() || enteredDark.equals(expectedAuto)) {
                        category.setDarkDisplayOverride(null);
                    } else {
                        category.setDarkDisplayOverride(enteredDark);
                    }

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
                    if (newNum >= 0 && !etNum.getText().toString().trim().isEmpty()) {
                        category.setNumber(newNum);
                    }
                    String newName = etName.getText().toString().trim();
                    if (!newName.isEmpty()) category.setName(newName);
                    category.setDarkDisplayOverride(null);
                    onStructuredTableMutated();
                })
                .setNegativeButton("Cancel", null)
                .create();
        dialog.show();
        ThemeHelper.styleAlertDialog(dialog);

        int pText = AppSettings.getAppColorByKey(this, AppColorConfig.KEY_PRIMARY_TEXT);
        int sText = AppSettings.getAppColorByKey(this, AppColorConfig.KEY_SECONDARY_TEXT);
        int accent = AppSettings.getAppColorByKey(this, AppColorConfig.KEY_ACCENT);
        for (TextView tv : new TextView[]{lblNum, lblName, lblDark, lblColor}) tv.setTextColor(sText);
        for (EditText et : new EditText[]{etNum, etName, etDark, etColor}) ThemeHelper.applyEditTextColors(et, pText, sText, accent);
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
        etName.setHint("Main Category name (e.g. " + nextNum + " - Architecture)");
        etName.setInputType(InputType.TYPE_CLASS_TEXT | InputType.TYPE_TEXT_FLAG_CAP_SENTENCES);
        ll.addView(etName);

        EditText etFirstTopic = new EditText(this);
        etFirstTopic.setHint("First topic name (optional, e.g. Clean Code)");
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

        int pText = AppSettings.getAppColorByKey(this, AppColorConfig.KEY_PRIMARY_TEXT);
        int sText = AppSettings.getAppColorByKey(this, AppColorConfig.KEY_SECONDARY_TEXT);
        int accent = AppSettings.getAppColorByKey(this, AppColorConfig.KEY_ACCENT);
        for (EditText et : new EditText[]{etNum, etName, etFirstTopic}) ThemeHelper.applyEditTextColors(et, pText, sText, accent);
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

            String defaultBanner = table.isGeneralStatsMode()
                    ? LearningExcelTable.DEFAULT_GENERAL_TOP_BANNER
                    : LearningExcelTable.DEFAULT_TOP_BANNER;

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
            ThemeHelper.applyEditTextColors(et, AppSettings.getAppColorByKey(this, AppColorConfig.KEY_PRIMARY_TEXT),
                    AppSettings.getAppColorByKey(this, AppColorConfig.KEY_SECONDARY_TEXT),
                    AppSettings.getAppColorByKey(this, AppColorConfig.KEY_ACCENT));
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
                        if (val.isEmpty() || val.equals(autoLine)) {
                            table.setTopDateOverride("");
                        } else {
                            table.setTopDateOverride(val);
                        }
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
            ThemeHelper.applyEditTextColors(et, AppSettings.getAppColorByKey(this, AppColorConfig.KEY_PRIMARY_TEXT),
                    AppSettings.getAppColorByKey(this, AppColorConfig.KEY_SECONDARY_TEXT),
                    AppSettings.getAppColorByKey(this, AppColorConfig.KEY_ACCENT));
        } else {
            EditText etLabel = new EditText(this);
            etLabel.setHint("Label (e.g. Łączny czas:)");
            etLabel.setText(table.getTopTotalLabel());
            ll.addView(etLabel);

            EditText etTarget = new EditText(this);
            etTarget.setHint("Target (e.g. 3\")");
            etTarget.setText(table.getTopTotalTarget());
            ll.addView(etTarget);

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
            int pText = AppSettings.getAppColorByKey(this, AppColorConfig.KEY_PRIMARY_TEXT);
            int sText = AppSettings.getAppColorByKey(this, AppColorConfig.KEY_SECONDARY_TEXT);
            int accent = AppSettings.getAppColorByKey(this, AppColorConfig.KEY_ACCENT);
            ThemeHelper.applyEditTextColors(etLabel, pText, sText, accent);
            ThemeHelper.applyEditTextColors(etTarget, pText, sText, accent);
        }
    }

    private void showEditSubcategoryTextDialog(LearningSubcategory subcategory) {
        int pad = Math.round(16 * getResources().getDisplayMetrics().density);
        LinearLayout ll = new LinearLayout(this);
        ll.setOrientation(LinearLayout.VERTICAL);
        ll.setPadding(pad, pad, pad, pad);

        TextView lblNum = new TextView(this);
        lblNum.setText("Topic # (e.g. 1, 2, x):");
        ll.addView(lblNum);

        EditText etNum = new EditText(this);
        etNum.setText(subcategory.getNumber());
        ll.addView(etNum);

        TextView lblName = new TextView(this);
        lblName.setText("Topic Name:");
        lblName.setPadding(0, pad / 2, 0, 0);
        ll.addView(lblName);

        EditText etName = new EditText(this);
        etName.setInputType(InputType.TYPE_CLASS_TEXT | InputType.TYPE_TEXT_FLAG_MULTI_LINE | InputType.TYPE_TEXT_FLAG_CAP_SENTENCES);
        etName.setText(subcategory.getName());
        ll.addView(etName);

        TextView lblOg = new TextView(this);
        lblOg.setText("Summary Label (e.g. Ogólnie:):");
        lblOg.setPadding(0, pad / 2, 0, 0);
        ll.addView(lblOg);

        EditText etOg = new EditText(this);
        etOg.setText(subcategory.getOgolneLabel());
        ll.addView(etOg);

        AlertDialog dialog = new AlertDialog.Builder(this)
                .setTitle("Edit Topic")
                .setView(ll)
                .setPositiveButton("Save", (d, w) -> {
                    subcategory.setNumber(etNum.getText().toString().trim());
                    subcategory.setName(etName.getText().toString().trim());
                    subcategory.setOgolneLabel(etOg.getText().toString().trim());
                    onStructuredTableMutated();
                })
                .setNegativeButton("Cancel", null)
                .create();
        dialog.show();
        ThemeHelper.styleAlertDialog(dialog);

        int pText = AppSettings.getAppColorByKey(this, AppColorConfig.KEY_PRIMARY_TEXT);
        int sText = AppSettings.getAppColorByKey(this, AppColorConfig.KEY_SECONDARY_TEXT);
        int accent = AppSettings.getAppColorByKey(this, AppColorConfig.KEY_ACCENT);
        for (TextView tv : new TextView[]{lblNum, lblName, lblOg}) tv.setTextColor(sText);
        for (EditText et : new EditText[]{etNum, etName, etOg}) ThemeHelper.applyEditTextColors(et, pText, sText, accent);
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

        EditText etNum = new EditText(this);
        etNum.setHint("Topic # (e.g. 7)");
        ll.addView(etNum);

        EditText etName = new EditText(this);
        etName.setHint("Topic name (e.g. Kotlin)");
        etName.setInputType(InputType.TYPE_CLASS_TEXT | InputType.TYPE_TEXT_FLAG_CAP_SENTENCES);
        ll.addView(etName);

        EditText etFirstAct = new EditText(this);
        etFirstAct.setHint("First activity name (optional, e.g. P+R)");
        etFirstAct.setText(activeSection == DailyStatSection.LEARNING ? "P+R" : "");
        ll.addView(etFirstAct);

        EditText etTarget = new EditText(this);
        etTarget.setHint("Target (e.g. 20', 4 str., or empty)");
        etTarget.setText("20'");
        ll.addView(etTarget);

        spCat.setOnItemSelectedListener(new AdapterView.OnItemSelectedListener() {
            @Override
            public void onItemSelected(AdapterView<?> parent, View view, int position, long id) {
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
                    LearningMetric.MetricType mType = detectMetricTypeFromTarget(target);
                    LearningActivityRow row = new LearningActivityRow(
                            actName, null, Collections.singletonList(new LearningMetric(mType, target)));
                    targetCat.getSubcategories().add(new LearningSubcategory(num, name, Collections.singletonList(row)));
                    targetCat.setCollapsed(false);
                    onStructuredTableMutated();
                })
                .setNegativeButton("Cancel", null)
                .create();
        dialog.show();
        ThemeHelper.styleAlertDialog(dialog);

        int pText = AppSettings.getAppColorByKey(this, AppColorConfig.KEY_PRIMARY_TEXT);
        int sText = AppSettings.getAppColorByKey(this, AppColorConfig.KEY_SECONDARY_TEXT);
        int accent = AppSettings.getAppColorByKey(this, AppColorConfig.KEY_ACCENT);
        for (EditText et : new EditText[]{etNum, etName, etFirstAct, etTarget}) ThemeHelper.applyEditTextColors(et, pText, sText, accent);
    }

    private void showEditActivityDialog(
            LearningCategory category,
            LearningSubcategory subcategory,
            LearningActivityRow activity) {

        int pad = Math.round(16 * getResources().getDisplayMetrics().density);
        LinearLayout ll = new LinearLayout(this);
        ll.setOrientation(LinearLayout.VERTICAL);
        ll.setPadding(pad, pad, pad, pad);

        TextView lblName = new TextView(this);
        lblName.setText("Activity Name:");
        ll.addView(lblName);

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
                                if (which == 0) {
                                    showAddMetricSlotToActivityDialog(activity);
                                } else if (which == 1) {
                                    if (idx > 0) {
                                        Collections.swap(acts, idx, idx - 1);
                                        onStructuredTableMutated();
                                    }
                                } else if (which == 2) {
                                    if (idx >= 0 && idx < acts.size() - 1) {
                                        Collections.swap(acts, idx, idx + 1);
                                        onStructuredTableMutated();
                                    }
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

        int pText = AppSettings.getAppColorByKey(this, AppColorConfig.KEY_PRIMARY_TEXT);
        int sText = AppSettings.getAppColorByKey(this, AppColorConfig.KEY_SECONDARY_TEXT);
        int accent = AppSettings.getAppColorByKey(this, AppColorConfig.KEY_ACCENT);
        lblName.setTextColor(sText);
        ThemeHelper.applyEditTextColors(etName, pText, sText, accent);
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
        ThemeHelper.applyEditTextColors(et, AppSettings.getAppColorByKey(this, AppColorConfig.KEY_PRIMARY_TEXT),
                AppSettings.getAppColorByKey(this, AppColorConfig.KEY_SECONDARY_TEXT),
                AppSettings.getAppColorByKey(this, AppColorConfig.KEY_ACCENT));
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
        ThemeHelper.applyEditTextColors(et, AppSettings.getAppColorByKey(this, AppColorConfig.KEY_PRIMARY_TEXT),
                AppSettings.getAppColorByKey(this, AppColorConfig.KEY_SECONDARY_TEXT),
                AppSettings.getAppColorByKey(this, AppColorConfig.KEY_ACCENT));
    }

    private void showEditSumaLabelDialog() {
        LearningExcelTable table = getActiveTable();
        int pad = Math.round(16 * getResources().getDisplayMetrics().density);
        LinearLayout ll = new LinearLayout(this);
        ll.setOrientation(LinearLayout.VERTICAL);
        ll.setPadding(pad, pad, pad, pad);

        EditText etLabel = new EditText(this);
        etLabel.setHint("Suma label");
        etLabel.setText(table.getSumaLabel());
        ll.addView(etLabel);

        EditText etTarget = new EditText(this);
        etTarget.setHint("Daily time target (e.g. 3\")");
        etTarget.setText(table.getTopTotalTarget());
        ll.addView(etTarget);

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
        int pText = AppSettings.getAppColorByKey(this, AppColorConfig.KEY_PRIMARY_TEXT);
        int sText = AppSettings.getAppColorByKey(this, AppColorConfig.KEY_SECONDARY_TEXT);
        int accent = AppSettings.getAppColorByKey(this, AppColorConfig.KEY_ACCENT);
        ThemeHelper.applyEditTextColors(etLabel, pText, sText, accent);
        ThemeHelper.applyEditTextColors(etTarget, pText, sText, accent);
    }

    private LearningMetric.MetricType detectMetricTypeFromTarget(String target) {
        if (target != null) {
            if (target.toLowerCase(Locale.ROOT).contains("str")) {
                return LearningMetric.MetricType.PAGES;
            }
            if (!target.trim().isEmpty() && !target.contains("'") && !target.contains("\"")) {
                return LearningMetric.MetricType.COUNT;
            }
        }
        return LearningMetric.MetricType.TIME;
    }

    // =========================================================================
    // CHAINED TIME / PROGRESS DIALOG (18'/20' -> 18' + 7' = 25'/20')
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
        if (draft.getCustomText() != null) {
            etCustomRaw.setText(draft.getCustomText());
        }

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

        btnModeTime.setOnClickListener(v -> {
            draft.setType(LearningMetric.MetricType.TIME);
            refreshDialogUi.run();
        });
        btnModePages.setOnClickListener(v -> {
            draft.setType(LearningMetric.MetricType.PAGES);
            refreshDialogUi.run();
        });
        btnModeCount.setOnClickListener(v -> {
            draft.setType(LearningMetric.MetricType.COUNT);
            refreshDialogUi.run();
        });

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
                isUpdatingFromCode[0] = true;
                etCustomRaw.setText("");
                isUpdatingFromCode[0] = false;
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
            int h = parseSafeInt(etHours.getText().toString());
            int m = parseSafeInt(etMinutes.getText().toString());
            int totalToAdd = h * 60 + m;
            if (totalToAdd > 0) {
                draft.addEntry(totalToAdd);
                etHours.setText("");
                etMinutes.setText("");
                isUpdatingFromCode[0] = true;
                etCustomRaw.setText("");
                isUpdatingFromCode[0] = false;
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
                isUpdatingFromCode[0] = true;
                etCustomRaw.setText("");
                isUpdatingFromCode[0] = false;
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
                isUpdatingFromCode[0] = true;
                etCustomRaw.setText("");
                isUpdatingFromCode[0] = false;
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
            etHours.setText("");
            etMinutes.setText("");
            etNumVal.setText("");
            isUpdatingFromCode[0] = true;
            etCustomRaw.setText("");
            isUpdatingFromCode[0] = false;
            refreshDialogUi.run();
        });

        etTarget.addTextChangedListener(new TextWatcher() {
            @Override public void beforeTextChanged(CharSequence s, int start, int count, int after) {}
            @Override public void onTextChanged(CharSequence s, int start, int before, int count) {
                draft.setTarget(s.toString());
                refreshDialogUi.run();
            }
            @Override public void afterTextChanged(Editable s) {}
        });

        etCustomRaw.addTextChangedListener(new TextWatcher() {
            @Override public void beforeTextChanged(CharSequence s, int start, int count, int after) {}
            @Override public void onTextChanged(CharSequence s, int start, int before, int count) {
                if (isUpdatingFromCode[0]) return;
                draft.setCustomText(s.toString());
                refreshDialogUi.run();
            }
            @Override public void afterTextChanged(Editable s) {}
        });

        AlertDialog dialog = new AlertDialog.Builder(this)
                .setTitle("Add Time / Progress")
                .setView(dialogView)
                .setPositiveButton("Save", (d, w) -> {
                    if (draft.getType() == LearningMetric.MetricType.TIME) {
                        flushPendingTimeInputs.run();
                    } else {
                        flushPendingNumInputs.run();
                    }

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
        int accent = AppSettings.getAppColorByKey(this, AppColorConfig.KEY_ACCENT);
        tvPath.setTextColor(primaryText);
        ((TextView) dialogView.findViewById(R.id.tvAddLearningModeLabel)).setTextColor(primaryText);
        ((TextView) dialogView.findViewById(R.id.tvQuickTimeLabel)).setTextColor(secondaryText);
        ThemeHelper.applyEditTextColors(etHours, primaryText, secondaryText, accent);
        ThemeHelper.applyEditTextColors(etMinutes, primaryText, secondaryText, accent);
        ThemeHelper.applyEditTextColors(etNumVal, primaryText, secondaryText, accent);
        ThemeHelper.applyEditTextColors(etTarget, primaryText, secondaryText, accent);
        ThemeHelper.applyEditTextColors(etCustomRaw, primaryText, secondaryText, accent);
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
                    if (which == 0) {
                        showEditSubcategoryTextDialog(subcategory);
                    } else if (which == 1) {
                        showAddActivityDialog(category, subcategory);
                    } else if (which == 2) {
                        subcategory.setChecked(!subcategory.isChecked());
                        onStructuredTableMutated();
                    } else if (which == 3) {
                        if (idx > 0) {
                            Collections.swap(subs, idx, idx - 1);
                            onStructuredTableMutated();
                        }
                    } else if (which == 4) {
                        if (idx >= 0 && idx < subs.size() - 1) {
                            Collections.swap(subs, idx, idx + 1);
                            onStructuredTableMutated();
                        }
                    } else if (which == 5) {
                        for (LearningActivityRow act : subcategory.getActivities()) {
                            for (LearningMetric m : act.getMetrics()) {
                                m.clearLogged();
                            }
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
            if (presetCategory != null && cats.get(i) == presetCategory) {
                presetCatIdx = i;
            }
        }
        ArrayAdapter<String> catAdapter = new ArrayAdapter<>(this, android.R.layout.simple_spinner_item, catNames);
        catAdapter.setDropDownViewResource(android.R.layout.simple_spinner_dropdown_item);
        spCat.setAdapter(catAdapter);
        spCat.setSelection(presetCatIdx);

        final List<LearningSubcategory> currentSubs = new ArrayList<>();
        spCat.setOnItemSelectedListener(new AdapterView.OnItemSelectedListener() {
            @Override
            public void onItemSelected(AdapterView<?> parent, View v, int position, long id) {
                currentSubs.clear();
                currentSubs.addAll(cats.get(position).getSubcategories());
                List<String> subNames = new ArrayList<>();
                int subIdx = 0;
                for (int i = 0; i < currentSubs.size(); i++) {
                    LearningSubcategory s = currentSubs.get(i);
                    subNames.add(s.getNumber() + ". " + s.getName());
                    if (presetSub != null && s == presetSub) {
                        subIdx = i;
                    }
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
                        LearningMetric.MetricType mType = detectMetricTypeFromTarget(target);
                        LearningActivityRow newRow = new LearningActivityRow(
                                actName, null, Collections.singletonList(new LearningMetric(mType, target)));
                        currentSubs.get(subPos).getActivities().add(newRow);
                        onStructuredTableMutated();
                    }
                })
                .setNegativeButton("Cancel", null)
                .create();
        dialog.show();
        ThemeHelper.styleAlertDialog(dialog);
        int primaryText = AppSettings.getAppColorByKey(this, AppColorConfig.KEY_PRIMARY_TEXT);
        int secondaryText = AppSettings.getAppColorByKey(this, AppColorConfig.KEY_SECONDARY_TEXT);
        int accent = AppSettings.getAppColorByKey(this, AppColorConfig.KEY_ACCENT);
        ThemeHelper.applyEditTextColors(etActName, primaryText, secondaryText, accent);
        ThemeHelper.applyEditTextColors(etTarget, primaryText, secondaryText, accent);
    }

    private void showSumaBreakdownDialog() {
        LearningExcelTable table = getActiveTable();
        StringBuilder sb = new StringBuilder();
        int totalMins = table.isGeneralStatsMode() ? table.getNaukaSubcategoriesMinutes() : table.getTotalMinutes();
        int totalPages = table.getTotalPages();
        String tgt = table.getTopTotalTarget();

        sb.append("Total Time: ")
          .append(totalMins > 0 ? StatsDurationParser.formatMinutes(totalMins) : "0'");
        if (!tgt.isEmpty()) sb.append(" / ").append(tgt);
        sb.append("\n");
        if (totalPages > 0) {
            sb.append("Total Pages: ").append(totalPages).append(" str.\n");
        }
        sb.append("\nBy Category:\n");

        boolean any = false;
        for (LearningCategory cat : table.getCategories()) {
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
        if (!any) {
            sb.append("(No time or pages logged yet today)");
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

        EditText etLabel = new EditText(this);
        etLabel.setHint("Label (e.g. Komentarz)");
        etLabel.setText(table.getKomentarzLabel());
        ll.addView(etLabel);

        EditText et = new EditText(this);
        et.setMinLines(3);
        et.setHint("Write comment...");
        et.setText(table.getComment());
        ll.addView(et);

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
        int pText = AppSettings.getAppColorByKey(this, AppColorConfig.KEY_PRIMARY_TEXT);
        int sText = AppSettings.getAppColorByKey(this, AppColorConfig.KEY_SECONDARY_TEXT);
        int accent = AppSettings.getAppColorByKey(this, AppColorConfig.KEY_ACCENT);
        ThemeHelper.applyEditTextColors(etLabel, pText, sText, accent);
        ThemeHelper.applyEditTextColors(et, pText, sText, accent);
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
    // GAMING DIALOGS (ADD GAME: "1. S2 -> 4\"45'/x'" + RE-NUMBER)
    // =========================================================================

    private void showAddGameDialog() {
        if (currentGamingTable.getCategories().isEmpty()) {
            currentGamingTable.getCategories().add(new LearningCategory(1, "Gry", "#595959", false, new ArrayList<>()));
        }
        LearningCategory gamesCat = currentGamingTable.getCategories().get(0);
        List<LearningSubcategory> games = gamesCat.getSubcategories();

        int pad = Math.round(16 * getResources().getDisplayMetrics().density);
        ScrollView sv = new ScrollView(this);
        LinearLayout ll = new LinearLayout(this);
        ll.setOrientation(LinearLayout.VERTICAL);
        ll.setPadding(pad, pad, pad, pad);
        sv.addView(ll);

        int nextNum = games.size() + 1;
        TextView lblNum = new TextView(this);
        lblNum.setText("Game #:");
        ll.addView(lblNum);

        EditText etNum = new EditText(this);
        etNum.setInputType(InputType.TYPE_CLASS_NUMBER);
        etNum.setText(String.valueOf(nextNum));
        ll.addView(etNum);

        TextView lblName = new TextView(this);
        lblName.setText("Game Name:");
        lblName.setPadding(0, pad / 2, 0, 0);
        ll.addView(lblName);

        EditText etName = new EditText(this);
        etName.setHint("e.g. S2, CS2, GTAV");
        etName.setInputType(InputType.TYPE_CLASS_TEXT | InputType.TYPE_TEXT_FLAG_CAP_SENTENCES);
        ll.addView(etName);

        TextView lblTime = new TextView(this);
        lblTime.setText("Initial Time (optional):");
        lblTime.setPadding(0, pad / 2, 0, 0);
        ll.addView(lblTime);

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

        TextView lblTarget = new TextView(this);
        lblTarget.setText("Target:");
        lblTarget.setPadding(0, pad / 2, 0, 0);
        ll.addView(lblTarget);

        EditText etTarget = new EditText(this);
        etTarget.setText("x'");
        ll.addView(etTarget);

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
                    if (totalMins > 0) {
                        metric.addEntry(totalMins);
                    }
                    LearningSubcategory gameSub = new LearningSubcategory(
                            num, name,
                            Collections.singletonList(new LearningActivityRow("", null, Collections.singletonList(metric))));
                    games.add(gameSub);
                    onStructuredTableMutated();
                })
                .setNegativeButton("Cancel", null)
                .create();
        dialog.show();
        ThemeHelper.styleAlertDialog(dialog);

        int pText = AppSettings.getAppColorByKey(this, AppColorConfig.KEY_PRIMARY_TEXT);
        int sText = AppSettings.getAppColorByKey(this, AppColorConfig.KEY_SECONDARY_TEXT);
        int accent = AppSettings.getAppColorByKey(this, AppColorConfig.KEY_ACCENT);
        for (TextView tv : new TextView[]{lblNum, lblName, lblTime, lblTarget}) tv.setTextColor(sText);
        for (EditText et : new EditText[]{etNum, etName, etHours, etMinutes, etTarget}) ThemeHelper.applyEditTextColors(et, pText, sText, accent);
    }

    private void showGamingActionsDialog(LearningCategory category, LearningSubcategory gameSub) {
        List<LearningSubcategory> games = category.getSubcategories();
        int idx = games.indexOf(gameSub);

        String[] options = new String[]{
                "Add time",
                "Edit game (# & name)",
                gameSub.isChecked() ? "Unmark Done" : "Mark Game Done ✓",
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
                    } else if (which == 1) {
                        showEditSubcategoryTextDialog(gameSub);
                    } else if (which == 2) {
                        gameSub.setChecked(!gameSub.isChecked());
                        onStructuredTableMutated();
                    } else if (which == 3) {
                        if (idx > 0) {
                            Collections.swap(games, idx, idx - 1);
                            onStructuredTableMutated();
                        }
                    } else if (which == 4) {
                        if (idx >= 0 && idx < games.size() - 1) {
                            Collections.swap(games, idx, idx + 1);
                            onStructuredTableMutated();
                        }
                    } else if (which == 5) {
                        for (LearningActivityRow act : gameSub.getActivities()) {
                            for (LearningMetric m : act.getMetrics()) {
                                m.clearLogged();
                            }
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
    // CHECKLIST ITEM DIALOGS (READING BOOKS, HOBBY)
    //=========================================================================

    private void showItemContextMenu(View anchor, int position, DailyStatItem item) {
        PopupMenu popup = new PopupMenu(this, anchor);
        popup.getMenu().add(0, 1, 0, "Edit item");
        popup.getMenu().add(0, 2, 1, item.isChecked() ? "Uncheck" : "Mark as Done ✓");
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

    // =========================================================================
    // TOOLBAR MENU & CROSS-SECTION ACTIONS
    // =========================================================================

    private void showToolbarPopupMenu(View anchor) {
        PopupMenu menu = new PopupMenu(this, anchor);
        menu.getMenu().add(0, 1, 0, "Sync General stats from sections");
        menu.getMenu().add(0, 2, 1, "Copy section from previous day");
        if (!isStructuredSection() || activeSection == DailyStatSection.GAMING) {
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
        }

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
                    copySectionToClipboard();
                    return true;
                case 5:
                    saveCurrentAsTemplate();
                    return true;
                case 6:
                    confirmResetDay();
                    return true;
                case 7:
                    if (activeSection == DailyStatSection.GENERAL_STATS) {
                        GeneralStatsStorage.resetCustomTemplateToDefault(this);
                    } else if (activeSection == DailyStatSection.LEARNING) {
                        LearningExcelStorage.resetCustomTemplateToDefault(this);
                    } else if (activeSection == DailyStatSection.GAMING) {
                        GamingStorage.resetCustomTemplateToDefault(this);
                    } else {
                        DailyStatsStorage.resetCustomTemplateToDefault(this, activeSection);
                    }
                    Toast.makeText(this, "Custom template cleared; original restored", Toast.LENGTH_SHORT).show();
                    return true;
                case 8:
                    clearOrUncheckSection();
                    return true;
                case 9:
                    showStylePickerDialog();
                    return true;
                case 10:
                    renumberGames();
                    return true;
                default:
                    return false;
            }
        });
        menu.show();
    }

    private void showStylePickerDialog() {
        String[] modes = new String[]{
                "Dark ColorNote Style (Default)",
                "Excel Table Colors",
                "App Theme Colors"
        };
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
                        for (LearningMetric m : act.getMetrics()) {
                            m.clearLogged();
                        }
                    }
                }
            }
            table.setComment("");
            onStructuredTableMutated();
        } else {
            for (DailyStatItem s : currentItems) {
                s.setChecked(false);
            }
            onListMutated();
            adapter.notifyDataSetChanged();
        }
    }

    private void copyFromPreviousDay() {
        String prevDate = MyDate.getPreviousDayDateSQLFriendlyFormat(currentSqlDate);
        if (activeSection == DailyStatSection.GENERAL_STATS) {
            if (!GeneralStatsStorage.hasSavedDay(this, prevDate)) {
                Toast.makeText(this, "No saved General stats on " + prevDate, Toast.LENGTH_SHORT).show();
                return;
            }
            currentGeneralTable = GeneralStatsStorage.loadTable(this, prevDate).copyWithData();
            currentGeneralTable.setTopDateOverride("");
            onStructuredTableMutated();
            generalAdapter.setTable(currentGeneralTable, currentSqlDate);
            Toast.makeText(this, "Copied General stats from " + prevDate, Toast.LENGTH_SHORT).show();
            return;
        }
        if (activeSection == DailyStatSection.LEARNING) {
            if (!LearningExcelStorage.hasSavedDay(this, prevDate)) {
                Toast.makeText(this, "No saved Learning data on " + prevDate, Toast.LENGTH_SHORT).show();
                return;
            }
            currentLearningTable = LearningExcelStorage.loadTable(this, prevDate).copyWithData();
            currentLearningTable.setTopDateOverride("");
            onStructuredTableMutated();
            learningAdapter.setTable(currentLearningTable, currentSqlDate);
            Toast.makeText(this, "Copied Learning from " + prevDate, Toast.LENGTH_SHORT).show();
            return;
        }
        if (activeSection == DailyStatSection.GAMING) {
            if (!GamingStorage.hasSavedDay(this, prevDate)) {
                Toast.makeText(this, "No saved Gaming data on " + prevDate, Toast.LENGTH_SHORT).show();
                return;
            }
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
            String txt = item.getText().replaceFirst(
                    "^(?:----------\\s+)?\\d{2}\\.\\d{2}\\.\\d{2}\\s*$",
                    shortDate
            );
            cloned.add(new DailyStatItem(txt, item.isChecked()));
        }
        currentItems = cloned;
        onListMutated();
        adapter.setItems(currentItems);
        Toast.makeText(this, "Copied from " + prevDate, Toast.LENGTH_SHORT).show();
    }

    private void copySectionToClipboard() {
        String exported;
        if (activeSection == DailyStatSection.GENERAL_STATS) {
            exported = GeneralStatsStorage.exportReadableText(currentSqlDate, currentGeneralTable);
        } else if (activeSection == DailyStatSection.LEARNING) {
            exported = LearningExcelStorage.exportReadableText(currentSqlDate, currentLearningTable);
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
                    }
                    List<DailyStatItem> parsed = DailyStatsStorage.cleanLegacyDashes(ColorNoteParser.parse(raw));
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
                if (item.getText().trim().startsWith("Łączna ilość stron:")) {
                    item.setText("Łączna ilość stron:\n-> " + (pages > 0 ? pages : "") + "/20");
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
                if (item.getText().trim().startsWith("Łączny czas:")) {
                    if (activeSection == DailyStatSection.HOBBY) {
                        item.setText("Łączny czas:\n-> " + formatted + "/20'");
                    } else {
                        item.setText("Łączny czas:\n-> " + formatted);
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
        LearningExcelTable learningTable = (activeSection == DailyStatSection.LEARNING)
                ? currentLearningTable : LearningExcelStorage.loadTable(this, currentSqlDate);
        List<DailyStatItem> readingItems = (activeSection == DailyStatSection.READING_BOOKS)
                ? currentItems : DailyStatsStorage.loadItems(this, currentSqlDate, DailyStatSection.READING_BOOKS);
        List<DailyStatItem> hobbyItems = (activeSection == DailyStatSection.HOBBY)
                ? currentItems : DailyStatsStorage.loadItems(this, currentSqlDate, DailyStatSection.HOBBY);
        LearningExcelTable gamingTable = (activeSection == DailyStatSection.GAMING)
                ? currentGamingTable : GamingStorage.loadTable(this, currentSqlDate);

        int learnMins = learningTable.getTotalMinutes();
        int hobbyMins = StatsDurationParser.extractSectionTotalMinutes(DailyStatSection.HOBBY, hobbyItems);
        int gamingMins = gamingTable.getTotalMinutes();
        int pages = StatsDurationParser.extractReadingTotalPages(readingItems);

        int diffMins = learnMins - gamingMins;
        String learnStr = learnMins > 0 ? StatsDurationParser.formatMinutes(learnMins) : "";
        String hobbyStr = hobbyMins > 0 ? StatsDurationParser.formatMinutes(hobbyMins) : "";
        String gamingStr = gamingMins > 0 ? StatsDurationParser.formatMinutes(gamingMins) : "";
        String pagesStr = pages > 0 ? String.valueOf(pages) : "";
        String diffStr = (learnMins > 0 || gamingMins > 0) ? StatsDurationParser.formatSignedMinutes(diffMins) : "";

        String previewMsg = "Calculated from your 4 sections for " + currentSqlDate + ":\n\n"
                + "• Czas nauki: " + (learnStr.isEmpty() ? "-" : learnStr) + "\n"
                + "• Czas hobby: " + (hobbyStr.isEmpty() ? "-" : hobbyStr) + "\n"
                + "• Przeczytane strony: " + (pagesStr.isEmpty() ? "0" : pagesStr + " str.") + "\n"
                + "• Czas grania: " + (gamingStr.isEmpty() ? "-" : gamingStr) + "\n"
                + "• Nauka - Granie (Różnica): " + (diffStr.isEmpty() ? "-" : diffStr) + "\n\n"
                + "Update General stats summary & matching Learning topics?";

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
                    applySyncedValuesToStructuredGeneralStats(learningTable, gamingTable, hobbyMins, pages);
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
    }
}