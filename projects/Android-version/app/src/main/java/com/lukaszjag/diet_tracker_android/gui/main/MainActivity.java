package com.lukaszjag.diet_tracker_android.gui.main;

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
import com.lukaszjag.diet_tracker_android.gui.calendar.CalendarActivity;
import com.lukaszjag.diet_tracker_android.tools.calendar_tools.cloud.CalendarNotesAzureSync;
import com.lukaszjag.diet_tracker_android.gui.timers.TimersActivity;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.DailyStatSection;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.StatsDurationParser;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.timer.TimerManager;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.timer.TimerSession;
import com.lukaszjag.diet_tracker_android.tools.settings.AppColorConfig;
import com.lukaszjag.diet_tracker_android.gui.diet.AddProductActivity;
import com.lukaszjag.diet_tracker_android.gui.diet.GetProductData;
import com.lukaszjag.diet_tracker_android.gui.diet.day_data_view.DayData;
import com.lukaszjag.diet_tracker_android.gui.notes.Notes;
import com.lukaszjag.diet_tracker_android.gui.notes.NotesHistory;
import com.lukaszjag.diet_tracker_android.gui.settings.SettingsActivity;
import com.lukaszjag.diet_tracker_android.tools.settings.AppSettings;
import com.lukaszjag.diet_tracker_android.tools.theme.ThemeHelper;
import com.lukaszjag.diet_tracker_android.tools.widget.DietWidgetProvider;

import java.util.List;

public class MainActivity extends AppCompatActivity {

    // Diet
    private Button addMealButton;
    private Button addProductButton;
    private Button getDayDataButton;

    // Notes
    private Button noteTasksButton;
    private Button notesHistoryButton;

    // Daily stats
    // Calendar
    private Button calendarButton;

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

    @Override
    protected void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
        setContentView(R.layout.main_window);

        setupUIComponents();
        addListeners();
        ThemeHelper.applyMainActivityTheme(this);

        TimerManager.ensureSchemaOnce(this);
        CalendarNotesAzureSync.ensureSchemaOnce(this);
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

    private void setupUIComponents() {
        // Diet
        addMealButton = findViewById(R.id.addMealButton);
        addProductButton = findViewById(R.id.addProductButton);
        getDayDataButton = findViewById(R.id.getDayDataButton);

        // Notes
        noteTasksButton = findViewById(R.id.noteTaskButtonButton);
        notesHistoryButton = findViewById(R.id.notesHistoryButton);

        // Daily stats
        calendarButton = findViewById(R.id.calendarButton);
        dailyStatsButton = findViewById(R.id.dailyStatsButton);

        // Timers
        timersButton = findViewById(R.id.timersButton);
        llMainTimersContainer = findViewById(R.id.llMainTimersContainer);

        // Settings
        settingsButton = findViewById(R.id.settingsButton);
    }

    private void addListeners() {
        // Diet
        addMealButton.setOnClickListener(v -> {
            Intent intent = new Intent(MainActivity.this, GetProductData.class);
            startActivity(intent);
        });

        getDayDataButton.setOnClickListener(v -> {
            Intent intent = new Intent(MainActivity.this, DayData.class);
            startActivity(intent);
        });

        // Notes
        noteTasksButton.setOnClickListener(v -> {
            Intent intent = new Intent(MainActivity.this, Notes.class);
            startActivity(intent);
        });

        notesHistoryButton.setOnClickListener(v -> {
            Intent intent = new Intent(MainActivity.this, NotesHistory.class);
            startActivity(intent);
        });

        // Daily stats
        // Calendar
        if (calendarButton != null) {
            calendarButton.setOnClickListener(v -> {
                Intent intent = new Intent(MainActivity.this, CalendarActivity.class);
                startActivity(intent);
            });
        }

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

        addProductButton.setOnClickListener(v -> {
            Intent intent = new Intent(MainActivity.this, AddProductActivity.class);
            startActivity(intent);
        });

        // Settings
        if (settingsButton != null) {
            settingsButton.setOnClickListener(v -> {
                Intent intent = new Intent(MainActivity.this, SettingsActivity.class);
                startActivity(intent);
            });
        }
    }

    @Override
    public boolean onCreateOptionsMenu(Menu menu) {
        getMenuInflater().inflate(R.menu.menu_main, menu);
        return true;
    }

    @Override
    public boolean onOptionsItemSelected(MenuItem item) {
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
            tvSub.setMaxLines(2);
            tvSub.setEllipsize(android.text.TextUtils.TruncateAt.END);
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