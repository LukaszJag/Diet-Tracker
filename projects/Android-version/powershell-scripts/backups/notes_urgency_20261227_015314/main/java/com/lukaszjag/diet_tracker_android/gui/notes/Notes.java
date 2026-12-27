package com.lukaszjag.diet_tracker_android.gui.notes;

import android.os.Bundle;
import android.view.View;
import android.widget.AdapterView;
import android.widget.ArrayAdapter;
import android.widget.Button;
import android.widget.CheckBox;
import android.widget.EditText;
import android.widget.LinearLayout;
import android.widget.Spinner;
import android.widget.TextView;
import android.widget.Toast;

import androidx.annotation.Nullable;
import androidx.appcompat.app.AlertDialog;
import androidx.appcompat.app.AppCompatActivity;
import androidx.recyclerview.widget.LinearLayoutManager;
import androidx.recyclerview.widget.RecyclerView;

import com.google.android.material.datepicker.MaterialDatePicker;
import com.lukaszjag.diet_tracker_android.R;
import com.lukaszjag.diet_tracker_android.gui.notes.calendar.NotesCalendarDialog;
import com.lukaszjag.diet_tracker_android.tools.cloud_data_tools.AzureDataCallback;
import com.lukaszjag.diet_tracker_android.tools.cloud_data_tools.GetFromSQLDatabase;
import com.lukaszjag.diet_tracker_android.tools.notes_tool.MyAdapter;
import com.lukaszjag.diet_tracker_android.tools.notes_tool.Note;
import com.lukaszjag.diet_tracker_android.tools.notes_tool.NotesUiHelper;
import com.lukaszjag.diet_tracker_android.tools.notes_tool.categories.NoteCategoryData;
import com.lukaszjag.diet_tracker_android.tools.settings.AppSettings;
import com.lukaszjag.diet_tracker_android.tools.sql_tools.QueryMaker;
import com.lukaszjag.diet_tracker_android.tools.sql_tools.RowInTable;
import com.lukaszjag.diet_tracker_android.tools.theme.ThemeHelper;

import java.text.SimpleDateFormat;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.Date;
import java.util.HashMap;
import java.util.HashSet;
import java.util.List;
import java.util.Locale;
import java.util.Map;
import java.util.Set;
import java.util.TimeZone;

public class Notes extends AppCompatActivity {
    private EditText filterTitle;
    private EditText filterSubtitle;
    private Spinner filterCategorySpinner;
    private Spinner filterUrgentlySpinner;
    private Spinner filterUrgencyValueSpinner;
    private Spinner sortSpinner;
    private int lastUrgencySignature = 0;
    private static boolean urgencySchemaChecked = false;
    private CheckBox filterCbLearning, filterCbGeneral, filterCbToday, filterCbToBuy, filterCbWeekly, filterCbMonthly;
    private Button btnCalendarFilter;
    private Button btnClearDateFilter;
    private TextView tvNotesCount; // Displayed notes count
    private RecyclerView recyclerView;

    private Button pickDateDeadlineButton;

    private EditText dialogDeadlineEditTextLocal;

    private MyAdapter adapter;

    // Set of selected creation dates (yyyy-MM-dd)
    private final Set<String> selectedDates = new HashSet<>();

    @Override
    protected void onCreate(@Nullable Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
        setContentView(R.layout.notes_view_layout);

        filterTitle = findViewById(R.id.filterTitle);
        filterSubtitle = findViewById(R.id.filterSubtitle);
        filterCategorySpinner = findViewById(R.id.filterCategorySpinner);
        filterUrgentlySpinner = findViewById(R.id.filterUrgentlySpinner);
        filterUrgencyValueSpinner = findViewById(R.id.filterUrgencyValueSpinner);
        sortSpinner = findViewById(R.id.sortSpinner);
        filterCbLearning = findViewById(R.id.filterCbLearning);
        filterCbGeneral = findViewById(R.id.filterCbGeneral);
        filterCbToday = findViewById(R.id.filterCbToday);
        filterCbToBuy = findViewById(R.id.filterCbToBuy);
        filterCbWeekly = findViewById(R.id.filterCbWeekly);
        filterCbMonthly = findViewById(R.id.filterCbMonthly);

        btnCalendarFilter = findViewById(R.id.btnCalendarFilter);
        btnClearDateFilter = findViewById(R.id.btnClearDateFilter);
        tvNotesCount = findViewById(R.id.tvNotesCount);

        recyclerView = findViewById(R.id.recyclerView);
        recyclerView.setLayoutManager(new LinearLayoutManager(this));
        adapter = new MyAdapter(this);
        recyclerView.setAdapter(adapter);

        findViewById(R.id.button).setOnClickListener(v -> showNoteDialog(null));
        adapter.setOnItemClickListener((position, note) -> showNoteDialog(note));

        setupCalendarFilterButton();
        setupVisibilityListeners();
        setupFilterSpinners();
        setupSortSpinner();
        setupFilterListeners();
        lastUrgencySignature = AppSettings.getNoteUrgencySignature(this);
        ThemeHelper.applyNotesScreenTheme(this);
        NotesUiHelper.applyNotesScreenSizes(this);
        ensureNotesUrgencySchemaOnce();
        fetchNotesFromAzure();

        AppSettings.syncFromAzure(this, success -> runOnUiThread(() -> {
            if (success) {
                ThemeHelper.applyNotesScreenTheme(Notes.this);
                NotesUiHelper.applyNotesScreenSizes(Notes.this);
                setupUrgencyFilterSpinner();
                lastUrgencySignature = AppSettings.getNoteUrgencySignature(Notes.this);
                applyFilters();
                if (adapter != null) adapter.refreshUiSizes(Notes.this);
            }
        }));

    }

    @Override
    protected void onResume() {
        super.onResume();
        ThemeHelper.applyNotesScreenTheme(this);
        NotesUiHelper.applyNotesScreenSizes(this);
        int currentUrgSig = AppSettings.getNoteUrgencySignature(this);
        if (currentUrgSig != lastUrgencySignature) {
            lastUrgencySignature = currentUrgSig;
            setupUrgencyFilterSpinner();
            applyFilters();
            fetchNotesFromAzure();
        }
        if (adapter != null) {
            adapter.refreshUiSizes(this);
        }
    }

    private void setupSortSpinner() {
        List<String> sortOptions = Arrays.asList(
                "Default (None)",
                "Date: Descending (Newest first)",
                "Date: Ascending (Oldest first)",
                "Category: Descending (16 → 1)",
                "Category: Ascending (1 → 16)",
                "Urgency: Descending (High → Low)",
                "Urgency: Ascending (Low → High)"
        );

        ArrayAdapter<String> sortAdapter = NotesUiHelper.createCompactSpinnerAdapter(this, sortOptions);
        sortSpinner.setAdapter(sortAdapter);

        sortSpinner.setOnItemSelectedListener(new AdapterView.OnItemSelectedListener() {
            @Override
            public void onItemSelected(AdapterView<?> parent, View view, int position, long id) {
                int criteria;
                switch (position) {
                    case 1:
                        criteria = MyAdapter.SORT_DATE_NEWEST;
                        break;
                    case 2:
                        criteria = MyAdapter.SORT_DATE_OLDEST;
                        break;
                    case 3:
                        criteria = MyAdapter.SORT_CATEGORY_DESC;
                        break;
                    case 4:
                        criteria = MyAdapter.SORT_CATEGORY_ASC;
                        break;
                    case 5:
                        criteria = MyAdapter.SORT_URGENCY_HIGH;
                        break;
                    case 6:
                        criteria = MyAdapter.SORT_URGENCY_LOW;
                        break;
                    case 0:
                    default:
                        criteria = MyAdapter.SORT_NONE;
                        break;
                }
                adapter.setSortCriteria(criteria);
            }

            @Override
            public void onNothingSelected(AdapterView<?> parent) {}
        });
    }

    private void setupCalendarFilterButton() {
        btnCalendarFilter.setOnClickListener(v -> showCalendarDialog());

        btnClearDateFilter.setOnClickListener(v -> {
            selectedDates.clear();
            updateDateFilterButtonUI();
            applyFilters();
        });
    }

    private void showCalendarDialog() {
        Map<String, Integer> countMap = new HashMap<>();
        for (Note note : adapter.getOriginalList()) {
            String created = note.getDateCreated();
            if (created != null && created.length() >= 10) {
                created = created.substring(0, 10);
                countMap.put(created, countMap.getOrDefault(created, 0) + 1);
            }
        }

        NotesCalendarDialog dialog = new NotesCalendarDialog(this, countMap, selectedDates, newSelectedDates -> {
            selectedDates.clear();
            selectedDates.addAll(newSelectedDates);
            updateDateFilterButtonUI();
            applyFilters();
        });
        dialog.show();
    }

    private void updateDateFilterButtonUI() {
        if (selectedDates.isEmpty()) {
            btnCalendarFilter.setText("📅 Choose Dates (All)");
            btnClearDateFilter.setVisibility(View.GONE);
        } else {
            btnCalendarFilter.setText("📅 Dates: " + selectedDates.size() + " selected");
            btnClearDateFilter.setVisibility(View.VISIBLE);
        }
    }

    private void setupFilterSpinners() {
        List<String> mainCategoriesFilter = new ArrayList<>();
        mainCategoriesFilter.add("All Categories");
        mainCategoriesFilter.addAll(NoteCategoryData.getMainCategories());

        ArrayAdapter<String> mainCatAdapter = NotesUiHelper.createCompactSpinnerAdapter(this, mainCategoriesFilter);
        filterCategorySpinner.setAdapter(mainCatAdapter);

        updateSubcategoryFilterSpinner("All Categories");
        setupUrgencyFilterSpinner();
    }

    private void setupUrgencyFilterSpinner() {
        if (filterUrgencyValueSpinner == null) return;
        String previousSelection = filterUrgencyValueSpinner.getSelectedItem() != null
                ? filterUrgencyValueSpinner.getSelectedItem().toString()
                : "All Urgencies";

        List<String> urgencyFilters = new ArrayList<>();
        urgencyFilters.add("All Urgencies");
        urgencyFilters.addAll(AppSettings.getNoteUrgencyLabels(this));

        ArrayAdapter<String> urgAdapter = NotesUiHelper.createCompactSpinnerAdapter(this, urgencyFilters);
        filterUrgencyValueSpinner.setAdapter(urgAdapter);

        int idx = 0;
        for (int i = 0; i < urgencyFilters.size(); i++) {
            if (urgencyFilters.get(i).equalsIgnoreCase(previousSelection)) {
                idx = i;
                break;
            }
        }
        filterUrgencyValueSpinner.setSelection(idx);
    }

    private void ensureNotesUrgencySchemaOnce() {
        if (urgencySchemaChecked) return;
        urgencySchemaChecked = true;
        GetFromSQLDatabase.runAzureQueryAIChat(QueryMaker.ensureNotesUrgencySchemaQuery(), new AzureDataCallback() {
            @Override public void onSuccess(ArrayList<RowInTable> resultTable) {}
            @Override public void onFailure(String errorMessage) {}
        });
    }

    private void updateSubcategoryFilterSpinner(String mainCategory) {
        List<String> subcategoriesFilter = new ArrayList<>();
        subcategoriesFilter.add("All Subcategories");

        if (mainCategory != null && !mainCategory.equals("All Categories")) {
            List<String> subs = NoteCategoryData.getSubcategories(mainCategory);
            if (subs != null && !subs.isEmpty()) {
                subcategoriesFilter.addAll(subs);
            }
        }

        ArrayAdapter<String> subcatAdapter = NotesUiHelper.createCompactSpinnerAdapter(this, subcategoriesFilter);
        filterUrgentlySpinner.setAdapter(subcatAdapter);
    }

    private void fetchNotesFromAzure() {
        String query = QueryMaker.getAllNotesQuery();
        GetFromSQLDatabase.runAzureQueryAIChat(query, new AzureDataCallback() {
            @Override
            public void onSuccess(ArrayList<RowInTable> resultTable) {
                runOnUiThread(() -> {
                    List<Note> loadedNotes = new ArrayList<>();
                    for (RowInTable row : resultTable) {
                        String cat = row.getValue("category");
                        if (cat == null || "null".equalsIgnoreCase(cat.trim())) {
                            cat = null;
                        }

                        String subcat = row.getValue("subcategory");
                        if (subcat == null || "null".equalsIgnoreCase(subcat.trim())) {
                            subcat = "";
                        }

                        boolean isDone = "true".equalsIgnoreCase(row.getValue("is_done")) || "1".equals(row.getValue("is_done"));
                        boolean isDeleted = "true".equalsIgnoreCase(row.getValue("is_deleted")) || "1".equals(row.getValue("is_deleted"));

                        Note note = new Note(
                                Long.parseLong(row.getValue("id")),
                                row.getValue("title"),
                                row.getValue("subtitle"),
                                row.getValue("description"),
                                cat,
                                subcat,
                                Note.normalizeRawUrgency(row.getValue("is_urgently"), Notes.this),
                                "true".equalsIgnoreCase(row.getValue("is_learning")) || "1".equals(row.getValue("is_learning")),
                                "true".equalsIgnoreCase(row.getValue("is_general_to_do")) || "1".equals(row.getValue("is_general_to_do")),
                                "true".equalsIgnoreCase(row.getValue("is_today_task")) || "1".equals(row.getValue("is_today_task")),
                                "true".equalsIgnoreCase(row.getValue("is_to_buy_task")) || "1".equals(row.getValue("is_to_buy_task")),
                                "true".equalsIgnoreCase(row.getValue("is_weekly_task")) || "1".equals(row.getValue("is_weekly_task")),
                                "true".equalsIgnoreCase(row.getValue("is_monthly_task")) || "1".equals(row.getValue("is_monthly_task")),
                                isDone,
                                isDeleted,
                                null,
                                row.getValue("date_created"),
                                row.getValue("date_deadline")
                        );
                        loadedNotes.add(note);
                    }
                    adapter.setNotes(loadedNotes);
                    applyFilters();
                });
            }

            @Override
            public void onFailure(String errorMessage) {
                runOnUiThread(() -> Toast.makeText(Notes.this, "Failed: " + errorMessage, Toast.LENGTH_SHORT).show());
            }
        });
    }

    private void showNoteDialog(Note note) {
        AlertDialog.Builder builder = new AlertDialog.Builder(this);
        View dialogView = getLayoutInflater().inflate(R.layout.dialog_note, null);
        NotesUiHelper.applyNoteDialogSizes(this, dialogView);
        builder.setView(dialogView);

        final EditText title = dialogView.findViewById(R.id.dialogTitle);
        final EditText subtitle = dialogView.findViewById(R.id.dialogSubtitle);
        final EditText desc = dialogView.findViewById(R.id.dialogDescription);
        final View categoryGrid = dialogView.findViewById(R.id.gridview);
        final Spinner spinnerCategory = dialogView.findViewById(R.id.dialogSpinnerCategory);
        final Spinner spinnerSubcategory = dialogView.findViewById(R.id.dialogSpinnerSubcategory);
        final Spinner spinnerUrgency = dialogView.findViewById(R.id.dialogSpinnerUrgency);
        final CheckBox cbLearn = dialogView.findViewById(R.id.dialogCbLearning);
        final CheckBox cbGen = dialogView.findViewById(R.id.dialogCbGeneral);
        final CheckBox cbToday = dialogView.findViewById(R.id.dialogCbToday);
        final CheckBox cbBuy = dialogView.findViewById(R.id.dialogCbToBuy);
        final CheckBox cbWeekly = dialogView.findViewById(R.id.dialogCbWeekly);
        final CheckBox cbMonthly = dialogView.findViewById(R.id.dialogCbMonthly);

        dialogDeadlineEditTextLocal = dialogView.findViewById(R.id.dialogDeadline);
        pickDateDeadlineButton = dialogView.findViewById(R.id.pickDaedlineButton);

        final LinearLayout actionButtonsLayout = dialogView.findViewById(R.id.dialogActionButtonsLayout);
        final Button btnMarkAsDone = dialogView.findViewById(R.id.dialogBtnMarkAsDone);
        final Button btnDelete = dialogView.findViewById(R.id.dialogBtnDelete);

        boolean isEditMode = (note != null);

        List<String> urgencyLabels = new ArrayList<>(AppSettings.getNoteUrgencyLabels(this));
        String targetUrgency = isEditMode
                ? Note.normalizeRawUrgency(note.getNoteUrgently(), this)
                : AppSettings.getDefaultUrgencyLabel(this);

        int selectedUrgencyIdx = -1;
        for (int i = 0; i < urgencyLabels.size(); i++) {
            if (urgencyLabels.get(i).equalsIgnoreCase(targetUrgency)) {
                selectedUrgencyIdx = i;
                break;
            }
        }
        if (selectedUrgencyIdx == -1 && targetUrgency != null && !targetUrgency.trim().isEmpty()) {
            urgencyLabels.add(targetUrgency);
            selectedUrgencyIdx = urgencyLabels.size() - 1;
        }
        if (selectedUrgencyIdx < 0) selectedUrgencyIdx = 0;

        ArrayAdapter<String> urgencyAdapter = NotesUiHelper.createCompactSpinnerAdapter(this, urgencyLabels);
        spinnerUrgency.setAdapter(urgencyAdapter);
        spinnerUrgency.setSelection(selectedUrgencyIdx);

        List<String> mainCategories = NoteCategoryData.getMainCategories();
        ArrayAdapter<String> catAdapter = NotesUiHelper.createCompactSpinnerAdapter(this, mainCategories);
        spinnerCategory.setAdapter(catAdapter);

        spinnerCategory.setOnItemSelectedListener(new AdapterView.OnItemSelectedListener() {
            @Override
            public void onItemSelected(AdapterView<?> parent, View view, int position, long id) {
                String chosenMain = mainCategories.get(position);
                List<String> subcategories = NoteCategoryData.getSubcategories(chosenMain);
                List<String> displaySubs = new ArrayList<>();
                if (subcategories.isEmpty()) {
                    displaySubs.add("None");
                } else {
                    displaySubs.addAll(subcategories);
                }

                ArrayAdapter<String> subAdapter = NotesUiHelper.createCompactSpinnerAdapter(Notes.this, displaySubs);
                spinnerSubcategory.setAdapter(subAdapter);

                if (isEditMode && note.getNoteSubcategory() != null) {
                    int subIndex = displaySubs.indexOf(note.getNoteSubcategory());
                    if (subIndex != -1) {
                        spinnerSubcategory.setSelection(subIndex);
                    }
                }
            }

            @Override
            public void onNothingSelected(AdapterView<?> parent) {}
        });

        if (isEditMode) {
            actionButtonsLayout.setVisibility(View.VISIBLE);

            title.setText(note.getNoteTitle());
            subtitle.setText(note.getNoteSubtitle());
            desc.setText(note.getNoteDescription());

            if (note.getNoteCategory() != null) {
                int catIndex = mainCategories.indexOf(note.getNoteCategory());
                if (catIndex != -1) {
                    spinnerCategory.setSelection(catIndex);
                }
            }

            cbLearn.setChecked(note.isLearning());
            cbGen.setChecked(note.isGeneralToDo());
            cbToday.setChecked(note.isTodayTask());
            cbBuy.setChecked(note.isToBuyTask());
            cbWeekly.setChecked(note.isWeeklyTask());
            cbMonthly.setChecked(note.isMonthlyTask());
        }

        // Show Main Category & Subcategory only when "Is Learning Task" is checked
        categoryGrid.setVisibility(cbLearn.isChecked() ? View.VISIBLE : View.GONE);

        cbLearn.setOnCheckedChangeListener((buttonView, isChecked) ->
                categoryGrid.setVisibility(isChecked ? View.VISIBLE : View.GONE)
        );

        // 1. Configure the dialog positive and negative buttons on builder FIRST
        builder.setPositiveButton(isEditMode ? "Update" : "Create", (d, which) -> {
            String selectedMain = null;
            String selectedSub = null;

            if (cbLearn.isChecked()) {
                selectedMain = spinnerCategory.getSelectedItem() != null ?
                        spinnerCategory.getSelectedItem().toString() : null;
                selectedSub = spinnerSubcategory.getSelectedItem() != null ?
                        spinnerSubcategory.getSelectedItem().toString() : null;
                if ("None".equals(selectedSub) || (selectedSub != null && selectedSub.trim().isEmpty())) {
                    selectedSub = null;
                }
            }

            String selectedUrgency = spinnerUrgency.getSelectedItem() != null
                    ? spinnerUrgency.getSelectedItem().toString()
                    : AppSettings.getDefaultUrgencyLabel(this);

            saveNoteWithUrgencyRetry(
                    isEditMode,
                    note,
                    title.getText().toString(),
                    subtitle.getText().toString(),
                    desc.getText().toString(),
                    selectedMain,
                    selectedSub,
                    selectedUrgency,
                    cbLearn.isChecked(),
                    cbGen.isChecked(),
                    cbToday.isChecked(),
                    cbBuy.isChecked(),
                    cbWeekly.isChecked(),
                    cbMonthly.isChecked(),
                    true
            );
        });

        builder.setNegativeButton("Cancel", null);

        // 2. CREATE the dialog instance HERE (now it is initialized before being used in listeners)
        AlertDialog dialog = builder.create();

        // 3. Attach listeners to the custom view buttons (dialog.dismiss() works with no error)
        if (isEditMode) {
            btnMarkAsDone.setOnClickListener(v -> {
                String completedDate = getCurrentUtcTimestampForSql();
                String markDoneQuery = QueryMaker.markNoteAsDoneQuery(note.getId(), completedDate);
                GetFromSQLDatabase.runAzureQueryAIChat(markDoneQuery, new AzureDataCallback() {
                    @Override
                    public void onSuccess(ArrayList<RowInTable> resultTable) {
                        runOnUiThread(() -> {
                            Toast.makeText(Notes.this, "Marked as done!", Toast.LENGTH_SHORT).show();
                            dialog.dismiss();
                            fetchNotesFromAzure();
                        });
                    }

                    @Override
                    public void onFailure(String errorMessage) {
                        runOnUiThread(() -> Toast.makeText(Notes.this, "Error: " + errorMessage, Toast.LENGTH_SHORT).show());
                    }
                });
            });

            btnDelete.setOnClickListener(v -> {
                AlertDialog confirmDialog = new AlertDialog.Builder(Notes.this)
                        .setTitle("Delete Note")
                        .setMessage("Move this note to deleted history?")
                        .setPositiveButton("Yes, Delete", (d, w) -> {
                            String deletedDate = getCurrentUtcTimestampForSql();
                            String deleteQuery = QueryMaker.markNoteAsDeletedQuery(note.getId(), deletedDate);
                            GetFromSQLDatabase.runAzureQueryAIChat(deleteQuery, new AzureDataCallback() {
                                @Override
                                public void onSuccess(ArrayList<RowInTable> resultTable) {
                                    runOnUiThread(() -> {
                                        Toast.makeText(Notes.this, "Note deleted!", Toast.LENGTH_SHORT).show();
                                        dialog.dismiss();
                                        fetchNotesFromAzure();
                                    });
                                }

                                @Override
                                public void onFailure(String errorMessage) {
                                    runOnUiThread(() -> Toast.makeText(Notes.this, "Error: " + errorMessage, Toast.LENGTH_SHORT).show());
                                }
                            });
                        })
                        .setNegativeButton("Cancel", null)
                        .create();
                confirmDialog.show();
                ThemeHelper.styleAlertDialog(confirmDialog);
            });
        }

        // 4. Finally show the dialog and apply custom theme
        dialog.show();
        ThemeHelper.applyNoteDialogTheme(dialog, dialogView);

        addListeners();
    }

    private void setupVisibilityListeners() {
        CheckBox cb1 = findViewById(R.id.hideCbSection1);
        CheckBox cb2 = findViewById(R.id.hideCbSection2);
        CheckBox cb3 = findViewById(R.id.hideCbSection3);
        CheckBox cb4 = findViewById(R.id.hideCbSection4);

        android.widget.CompoundButton.OnCheckedChangeListener listener = (buttonView, isChecked) -> {
            adapter.setSectionVisibilities(
                    cb1.isChecked(),
                    cb2.isChecked(),
                    cb3.isChecked(),
                    cb4.isChecked()
            );
        };

        cb1.setOnCheckedChangeListener(listener);
        cb2.setOnCheckedChangeListener(listener);
        cb3.setOnCheckedChangeListener(listener);
        cb4.setOnCheckedChangeListener(listener);
    }

    private void setupFilterListeners() {
        android.text.TextWatcher textFilterWatcher = new android.text.TextWatcher() {
            public void beforeTextChanged(CharSequence s, int start, int count, int after) {}
            public void onTextChanged(CharSequence s, int start, int before, int count) { applyFilters(); }
            public void afterTextChanged(android.text.Editable s) {}
        };
        filterTitle.addTextChangedListener(textFilterWatcher);
        filterSubtitle.addTextChangedListener(textFilterWatcher);

        filterCategorySpinner.setOnItemSelectedListener(new AdapterView.OnItemSelectedListener() {
            @Override
            public void onItemSelected(AdapterView<?> parent, View view, int position, long id) {
                String selectedMainCat = parent.getItemAtPosition(position).toString();
                updateSubcategoryFilterSpinner(selectedMainCat);
                applyFilters();
            }

            @Override
            public void onNothingSelected(AdapterView<?> parent) {}
        });

        filterUrgentlySpinner.setOnItemSelectedListener(new AdapterView.OnItemSelectedListener() {
            @Override
            public void onItemSelected(AdapterView<?> parent, View view, int position, long id) {
                applyFilters();
            }

            @Override
            public void onNothingSelected(AdapterView<?> parent) {}
        });

        if (filterUrgencyValueSpinner != null) {
            filterUrgencyValueSpinner.setOnItemSelectedListener(new AdapterView.OnItemSelectedListener() {
                @Override
                public void onItemSelected(AdapterView<?> parent, View view, int position, long id) {
                    applyFilters();
                }

                @Override
                public void onNothingSelected(AdapterView<?> parent) {}
            });
        }

        android.widget.CompoundButton.OnCheckedChangeListener cbListener = (buttonView, isChecked) -> applyFilters();
        filterCbLearning.setOnCheckedChangeListener(cbListener);
        filterCbGeneral.setOnCheckedChangeListener(cbListener);
        filterCbToday.setOnCheckedChangeListener(cbListener);
        filterCbToBuy.setOnCheckedChangeListener(cbListener);
        filterCbWeekly.setOnCheckedChangeListener(cbListener);
        filterCbMonthly.setOnCheckedChangeListener(cbListener);
    }

    private void applyFilters() {
        String title = filterTitle.getText().toString();
        String subtitle = filterSubtitle.getText().toString();

        String selectedCat = filterCategorySpinner.getSelectedItem() != null ?
                filterCategorySpinner.getSelectedItem().toString() : "All Categories";

        String selectedSubcat = filterUrgentlySpinner.getSelectedItem() != null ?
                filterUrgentlySpinner.getSelectedItem().toString() : "All Subcategories";

        String selectedUrgency = (filterUrgencyValueSpinner != null && filterUrgencyValueSpinner.getSelectedItem() != null)
                ? filterUrgencyValueSpinner.getSelectedItem().toString()
                : "All Urgencies";

        // Filter through adapter
        adapter.filter(
                title,
                subtitle,
                selectedCat,
                selectedSubcat,
                selectedUrgency,
                filterCbLearning.isChecked(),
                filterCbGeneral.isChecked(),
                filterCbToday.isChecked(),
                filterCbToBuy.isChecked(),
                filterCbWeekly.isChecked(),
                filterCbMonthly.isChecked(),
                selectedDates
        );

        // Update the displayed notes counter
        updateNotesCountDisplay();
    }

    private void updateNotesCountDisplay() {
        if (tvNotesCount != null && adapter != null) {
            int displayedCount = adapter.getItemCount();
            int totalCount = adapter.getOriginalList().size();
            tvNotesCount.setText("Displayed: " + displayedCount + " (Total: " + totalCount + ")");
        }
    }

    private void addListeners(){
        pickDateDeadlineButton.setOnClickListener(v -> {
            MaterialDatePicker<Long> datePicker = MaterialDatePicker.Builder.datePicker()
                    .setTitleText("Select a Date")
                    .setSelection(MaterialDatePicker.todayInUtcMilliseconds())
                    .build();

            datePicker.addOnPositiveButtonClickListener(selection -> {
                // Ensure date formatting uses UTC to prevent 1-day timezone shifting
                SimpleDateFormat sdf = new SimpleDateFormat("yyyy-MM-dd", Locale.getDefault());
                sdf.setTimeZone(TimeZone.getTimeZone("UTC"));
                String formattedDate = sdf.format(new Date(selection));

                dialogDeadlineEditTextLocal.setText(formattedDate);
            });

            datePicker.show(getSupportFragmentManager(), "MATERIAL_DATE_PICKER");
        });
    }

    private void saveNoteWithUrgencyRetry(
            boolean isEditMode,
            Note existingNote,
            String noteTitle,
            String noteSubtitle,
            String noteDescription,
            String selectedMain,
            String selectedSub,
            String selectedUrgency,
            boolean isLearning,
            boolean isGeneral,
            boolean isToday,
            boolean isToBuy,
            boolean isWeekly,
            boolean isMonthly,
            boolean allowSchemaRetry) {

        String q;
        if (isEditMode) {
            q = QueryMaker.updateNoteQuery(
                    existingNote.getId(),
                    noteTitle,
                    noteSubtitle,
                    noteDescription,
                    selectedMain,
                    selectedSub,
                    selectedUrgency,
                    isLearning,
                    isGeneral,
                    isToday,
                    isToBuy,
                    isWeekly,
                    isMonthly,
                    null
            );
        } else {
            String currentDate = getCurrentUtcTimestampForSql();
            q = QueryMaker.insertNoteQuery(
                    noteTitle,
                    noteSubtitle,
                    noteDescription,
                    selectedMain,
                    selectedSub,
                    selectedUrgency,
                    isLearning,
                    isGeneral,
                    isToday,
                    isToBuy,
                    isWeekly,
                    isMonthly,
                    currentDate,
                    null
            );
        }

        GetFromSQLDatabase.runAzureQueryAIChat(q, new AzureDataCallback() {
            @Override
            public void onSuccess(ArrayList<RowInTable> res) {
                runOnUiThread(() -> {
                    Toast.makeText(Notes.this, isEditMode ? "Updated!" : "Saved!", Toast.LENGTH_SHORT).show();
                    fetchNotesFromAzure();
                });
            }

            @Override
            public void onFailure(String err) {
                String lower = err != null ? err.toLowerCase(Locale.ROOT) : "";
                if (allowSchemaRetry && (lower.contains("bit") || lower.contains("conversion failed"))) {
                    GetFromSQLDatabase.runAzureQueryAIChat(QueryMaker.ensureNotesUrgencySchemaQuery(), new AzureDataCallback() {
                        @Override
                        public void onSuccess(ArrayList<RowInTable> r) {
                            saveNoteWithUrgencyRetry(isEditMode, existingNote, noteTitle, noteSubtitle, noteDescription,
                                    selectedMain, selectedSub, selectedUrgency,
                                    isLearning, isGeneral, isToday, isToBuy, isWeekly, isMonthly, false);
                        }

                        @Override
                        public void onFailure(String schemaErr) {
                            runOnUiThread(() -> Toast.makeText(Notes.this,
                                    "DB column [is_urgently] needs update_notes_urgency_azure.sql: " + err,
                                    Toast.LENGTH_LONG).show());
                        }
                    });
                } else {
                    runOnUiThread(() -> Toast.makeText(Notes.this, "Error: " + err, Toast.LENGTH_SHORT).show());
                }
            }
        });
    }

    private static String getCurrentUtcTimestampForSql() {
        SimpleDateFormat sdf = new SimpleDateFormat("yyyy-MM-dd HH:mm:ss", Locale.US);
        sdf.setTimeZone(TimeZone.getTimeZone("UTC"));
        return sdf.format(new Date());
    }
}