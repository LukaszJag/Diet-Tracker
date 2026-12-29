package com.lukaszjag.diet_tracker_android.gui.timers;

import android.content.Intent;
import android.graphics.Color;
import android.graphics.Typeface;
import android.graphics.drawable.GradientDrawable;
import android.os.Bundle;
import android.os.Handler;
import android.os.Looper;
import android.text.InputType;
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
    private View llFullCommentBox;
    private TextView tvFullCommentTitle;
    private TextView tvFullComment;
    private Button btnFullEditComment;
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

    private static class TimerTargetOption {
        final DailyStatSection section;
        final String categoryName;
        final String subNumber;
        final String subName;
        final String activityName;
        final String metricId;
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
        llFullCommentBox = findViewById(R.id.llFullTimerCommentBox);
        tvFullCommentTitle = findViewById(R.id.tvFullTimerCommentTitle);
        tvFullComment = findViewById(R.id.tvFullTimerComment);
        btnFullEditComment = findViewById(R.id.btnFullTimerEditComment);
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
                TextView tvCardComment = card.findViewById(R.id.tvCardComment);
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
                        session.getId(), circleView, tvClock, btnPausePlay, tvStartStamp, tvSegMini, tvCardComment));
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
        EditText etStartComment = view.findViewById(R.id.etStartTimerComment);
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
                            act.getName(), chosen.getId(), lbl.toString(), sub.getComment(), tgtMins, false));
                }
            }
        }
        list.add(new TimerTargetOption(
                section, "", "", "", "", "", "+ New / Custom Item...", "", 20, true));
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