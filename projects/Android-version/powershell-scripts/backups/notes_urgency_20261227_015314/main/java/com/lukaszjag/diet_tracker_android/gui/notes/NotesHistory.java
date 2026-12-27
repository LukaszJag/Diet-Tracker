package com.lukaszjag.diet_tracker_android.gui.notes;

import android.os.Bundle;
import android.view.View;
import android.widget.AdapterView;
import android.widget.ArrayAdapter;
import android.widget.CheckBox;
import android.widget.EditText;
import android.widget.Spinner;
import android.widget.Toast;

import androidx.annotation.Nullable;
import androidx.appcompat.app.AlertDialog;
import androidx.appcompat.app.AppCompatActivity;
import androidx.recyclerview.widget.LinearLayoutManager;
import androidx.recyclerview.widget.RecyclerView;

import com.lukaszjag.diet_tracker_android.R;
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

import java.util.ArrayList;
import java.util.Arrays;
import java.util.List;

public class NotesHistory extends AppCompatActivity {

    private EditText filterTitle;
    private EditText filterSubtitle;
    private Spinner filterCategorySpinner;
    private Spinner filterSubcategorySpinner;
    private Spinner filterStatusSpinner;
    private Spinner filterUrgencySpinner;
    private Spinner sortSpinner;
    private int lastUrgencySignature = 0;
    private CheckBox filterCbLearning, filterCbGeneral, filterCbToday, filterCbToBuy, filterCbWeekly, filterCbMonthly;
    private RecyclerView recyclerView;
    private MyAdapter adapter;

    @Override
    protected void onCreate(@Nullable Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
        setContentView(R.layout.notes_history_layout);

        filterTitle = findViewById(R.id.historyFilterTitle);
        filterSubtitle = findViewById(R.id.historyFilterSubtitle);
        filterCategorySpinner = findViewById(R.id.historyFilterCategorySpinner);
        filterSubcategorySpinner = findViewById(R.id.historyFilterSubcategorySpinner);
        filterStatusSpinner = findViewById(R.id.historyStatusFilterSpinner);
        filterUrgencySpinner = findViewById(R.id.historyFilterUrgencySpinner);
        sortSpinner = findViewById(R.id.historySortSpinner);
        filterCbLearning = findViewById(R.id.historyFilterCbLearning);
        filterCbGeneral = findViewById(R.id.historyFilterCbGeneral);
        filterCbToday = findViewById(R.id.historyFilterCbToday);
        filterCbToBuy = findViewById(R.id.historyFilterCbToBuy);
        filterCbWeekly = findViewById(R.id.historyFilterCbWeekly);
        filterCbMonthly = findViewById(R.id.historyFilterCbMonthly);

        recyclerView = findViewById(R.id.recyclerViewHistory);
        recyclerView.setLayoutManager(new LinearLayoutManager(this));
        adapter = new MyAdapter(this, true);
        recyclerView.setAdapter(adapter);

        adapter.setOnItemClickListener((position, note) -> showHistoryActionDialog(note));

        setupVisibilityListeners();
        setupFilterSpinners();
        setupSortSpinner();
        setupFilterListeners();
        lastUrgencySignature = AppSettings.getNoteUrgencySignature(this);
        ThemeHelper.applyNotesHistoryTheme(this);
        NotesUiHelper.applyNotesHistoryScreenSizes(this);
        fetchHistoryFromAzure();

        AppSettings.syncFromAzure(this, success -> runOnUiThread(() -> {
            if (success) {
                ThemeHelper.applyNotesHistoryTheme(NotesHistory.this);
                NotesUiHelper.applyNotesHistoryScreenSizes(NotesHistory.this);
                setupUrgencyFilterSpinner();
                lastUrgencySignature = AppSettings.getNoteUrgencySignature(NotesHistory.this);
                applyFilters();
                if (adapter != null) adapter.refreshUiSizes(NotesHistory.this);
            }
        }));
    }

    @Override
    protected void onResume() {
        super.onResume();
        ThemeHelper.applyNotesHistoryTheme(this);
        NotesUiHelper.applyNotesHistoryScreenSizes(this);
        int currentUrgSig = AppSettings.getNoteUrgencySignature(this);
        if (currentUrgSig != lastUrgencySignature) {
            lastUrgencySignature = currentUrgSig;
            setupUrgencyFilterSpinner();
            applyFilters();
            fetchHistoryFromAzure();
        }
        if (adapter != null) {
            adapter.refreshUiSizes(this);
        }
    }

    private void setupFilterSpinners() {
        List<String> mainCategoriesFilter = new ArrayList<>();
        mainCategoriesFilter.add("All Categories");
        mainCategoriesFilter.addAll(NoteCategoryData.getMainCategories());

        ArrayAdapter<String> mainCatAdapter = NotesUiHelper.createCompactSpinnerAdapter(this, mainCategoriesFilter);
        filterCategorySpinner.setAdapter(mainCatAdapter);

        updateSubcategoryFilterSpinner("All Categories");

        // Status Filter: All, Done, Deleted
        List<String> statusList = Arrays.asList("All History", "Done Tasks", "Deleted Tasks");
        ArrayAdapter<String> statusAdapter = NotesUiHelper.createCompactSpinnerAdapter(this, statusList);
        filterStatusSpinner.setAdapter(statusAdapter);

        setupUrgencyFilterSpinner();
    }

    private void setupUrgencyFilterSpinner() {
        if (filterUrgencySpinner == null) return;
        String previousSelection = filterUrgencySpinner.getSelectedItem() != null
                ? filterUrgencySpinner.getSelectedItem().toString()
                : "All Urgencies";

        List<String> urgencyFilters = new ArrayList<>();
        urgencyFilters.add("All Urgencies");
        urgencyFilters.addAll(AppSettings.getNoteUrgencyLabels(this));

        ArrayAdapter<String> urgAdapter = NotesUiHelper.createCompactSpinnerAdapter(this, urgencyFilters);
        filterUrgencySpinner.setAdapter(urgAdapter);

        int idx = 0;
        for (int i = 0; i < urgencyFilters.size(); i++) {
            if (urgencyFilters.get(i).equalsIgnoreCase(previousSelection)) {
                idx = i;
                break;
            }
        }
        filterUrgencySpinner.setSelection(idx);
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
        filterSubcategorySpinner.setAdapter(subcatAdapter);
    }

    private void fetchHistoryFromAzure() {
        String query = QueryMaker.getAllHistoryNotesQuery();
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
                                Note.normalizeRawUrgency(row.getValue("is_urgently"), NotesHistory.this),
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
                                row.getValue("date_deadline"),
                                row.getValue("date_completed"),
                                row.getValue("date_deleted")
                        );
                        loadedNotes.add(note);
                    }
                    adapter.setNotes(loadedNotes);
                    applyFilters();
                });
            }

            @Override
            public void onFailure(String errorMessage) {
                runOnUiThread(() -> Toast.makeText(NotesHistory.this, "Failed: " + errorMessage, Toast.LENGTH_SHORT).show());
            }
        });
    }

    private void showHistoryActionDialog(Note note) {
        String statusInfo;
        if (note.isDeleted()) {
            String deletedDate = MyAdapter.formatNoteDate(note.getDateDeleted(), "Unknown");
            statusInfo = "Status: DELETED\nDeleted Date: " + deletedDate;
        } else {
            String completedDate = MyAdapter.formatNoteDate(note.getDateCompleted(), "Unknown");
            statusInfo = "Status: DONE\nCompleted Date: " + completedDate;
        }

        AlertDialog dialog = new AlertDialog.Builder(this)
                .setTitle(note.getNoteTitle())
                .setMessage(statusInfo + "\n\nSubtitle: " + note.getNoteSubtitle() +
                        "\nDescription: " + note.getNoteDescription() +
                        "\nCategory: " + note.getNoteCategory() + " / " + note.getNoteSubcategory() +
                        "\nUrgency: " + Note.normalizeRawUrgency(note.getNoteUrgently(), this))
                .setPositiveButton("Restore to Active", (d, which) -> {
                    String restoreQuery = QueryMaker.restoreNoteQuery(note.getId());
                    GetFromSQLDatabase.runAzureQueryAIChat(restoreQuery, new AzureDataCallback() {
                        @Override
                        public void onSuccess(ArrayList<RowInTable> resultTable) {
                            runOnUiThread(() -> {
                                Toast.makeText(NotesHistory.this, "Restored to active notes!", Toast.LENGTH_SHORT).show();
                                fetchHistoryFromAzure();
                            });
                        }

                        @Override
                        public void onFailure(String errorMessage) {
                            runOnUiThread(() -> Toast.makeText(NotesHistory.this, "Error: " + errorMessage, Toast.LENGTH_SHORT).show());
                        }
                    });
                })
                .setNeutralButton("Delete Permanently", (d, which) -> {
                    AlertDialog confirmDialog = new AlertDialog.Builder(NotesHistory.this)
                            .setTitle("Permanent Delete")
                            .setMessage("Are you sure? This cannot be undone.")
                            .setPositiveButton("Yes, Delete", (d2, w) -> {
                                String permanentDeleteQuery = QueryMaker.deleteNotePermanentlyQuery(note.getId());
                                GetFromSQLDatabase.runAzureQueryAIChat(permanentDeleteQuery, new AzureDataCallback() {
                                    @Override
                                    public void onSuccess(ArrayList<RowInTable> resultTable) {
                                        runOnUiThread(() -> {
                                            Toast.makeText(NotesHistory.this, "Permanently deleted", Toast.LENGTH_SHORT).show();
                                            fetchHistoryFromAzure();
                                        });
                                    }

                                    @Override
                                    public void onFailure(String errorMessage) {
                                        runOnUiThread(() -> Toast.makeText(NotesHistory.this, "Error: " + errorMessage, Toast.LENGTH_SHORT).show());
                                    }
                                });
                            })
                            .setNegativeButton("Cancel", null)
                            .create();
                    confirmDialog.show();
                    ThemeHelper.styleAlertDialog(confirmDialog);
                })
                .setNegativeButton("Close", null)
                .create();
        dialog.show();
        ThemeHelper.styleAlertDialog(dialog);
    }

    private void setupVisibilityListeners() {
        CheckBox cb1 = findViewById(R.id.historyHideCbSection1);
        CheckBox cb2 = findViewById(R.id.historyHideCbSection2);
        CheckBox cb3 = findViewById(R.id.historyHideCbSection3);
        CheckBox cb4 = findViewById(R.id.historyHideCbSection4);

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

        filterSubcategorySpinner.setOnItemSelectedListener(new AdapterView.OnItemSelectedListener() {
            @Override
            public void onItemSelected(AdapterView<?> parent, View view, int position, long id) {
                applyFilters();
            }

            @Override
            public void onNothingSelected(AdapterView<?> parent) {}
        });

        filterStatusSpinner.setOnItemSelectedListener(new AdapterView.OnItemSelectedListener() {
            @Override
            public void onItemSelected(AdapterView<?> parent, View view, int position, long id) {
                applyFilters();
            }

            @Override
            public void onNothingSelected(AdapterView<?> parent) {}
        });

        if (filterUrgencySpinner != null) {
            filterUrgencySpinner.setOnItemSelectedListener(new AdapterView.OnItemSelectedListener() {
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

        String selectedSubcat = filterSubcategorySpinner.getSelectedItem() != null ?
                filterSubcategorySpinner.getSelectedItem().toString() : "All Subcategories";

        String selectedStatus = "ALL";
        if (filterStatusSpinner.getSelectedItem() != null) {
            String choice = filterStatusSpinner.getSelectedItem().toString();
            if ("Done Tasks".equalsIgnoreCase(choice)) {
                selectedStatus = "DONE";
            } else if ("Deleted Tasks".equalsIgnoreCase(choice)) {
                selectedStatus = "DELETED";
            }
        }

        String selectedUrgency = (filterUrgencySpinner != null && filterUrgencySpinner.getSelectedItem() != null)
                ? filterUrgencySpinner.getSelectedItem().toString()
                : "All Urgencies";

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
                selectedStatus
        );
    }
}