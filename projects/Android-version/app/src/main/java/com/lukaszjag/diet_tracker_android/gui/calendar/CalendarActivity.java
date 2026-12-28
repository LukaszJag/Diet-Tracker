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

                    View.OnClickListener quickColorAction = v ->
                            showQuickColorPickerDialog(note, () -> {
                                renderCalendarGrid();
                                refreshHolder[0].run();
                            });
                    colorStrip.setOnClickListener(quickColorAction);
                    colorDot.setOnClickListener(quickColorAction);

                    textArea.setOnClickListener(v ->
                            showAddOrEditNoteDialog(note.getDate(), note, () -> {
                                renderCalendarGrid();
                                refreshHolder[0].run();
                            }));

                    textArea.setOnLongClickListener(v -> {
                        note.setDone(!note.isDone());
                        CalendarNote saved = CalendarNotesStorage.saveOrUpdateNote(this, note);
                        CalendarNotesAzureSync.pushNote(this, saved, null);
                        renderCalendarGrid();
                        refreshHolder[0].run();
                        return true;
                    });

                    btnDelete.setOnClickListener(v -> confirmDeleteNote(note, () -> {
                        renderCalendarGrid();
                        refreshHolder[0].run();
                    }));

                    llList.addView(row);
                }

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