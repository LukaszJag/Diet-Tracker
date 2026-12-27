package com.lukaszjag.diet_tracker_android.gui.diet.day_data_view;

import android.os.Bundle;
import android.text.Editable;
import android.text.TextWatcher;
import android.util.Log;
import android.view.View;
import android.widget.AdapterView;
import android.widget.ArrayAdapter;
import android.widget.Button;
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
import com.lukaszjag.diet_tracker_android.tools.cloud_data_tools.AzureDataCallback;
import com.lukaszjag.diet_tracker_android.tools.cloud_data_tools.GetFromSQLDatabase;
import com.lukaszjag.diet_tracker_android.tools.date_tools.MyDate;
import com.lukaszjag.diet_tracker_android.tools.products_tools.MyAdapterProduct;
import com.lukaszjag.diet_tracker_android.tools.products_tools.Product;
import com.lukaszjag.diet_tracker_android.tools.sql_tools.QueryMaker;
import com.lukaszjag.diet_tracker_android.tools.sql_tools.RowInTable;
import com.lukaszjag.diet_tracker_android.tools.theme.ThemeHelper;
import com.lukaszjag.diet_tracker_android.tools.widget.DietWidgetProvider;

import java.text.SimpleDateFormat;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.Calendar;
import java.util.Date;
import java.util.List;
import java.util.Locale;

public class DayData extends AppCompatActivity {

    public static final String EXTRA_DATE = "extra_date";

    private RecyclerView recyclerView;
    private MyAdapterProduct adapter;
    private Button dateDataButton;
    private Button prevDayButton;
    private Button nextDayButton;
    private TextView dateDataTextView;
    private TextView dayNameTextView;
    private TextView noDataTextView;

    // Summary views
    private LinearLayout summaryLayout;
    private TextView totalKcalTextView;
    private TextView totalProteinTextView;
    private TextView totalFatTextView;
    private TextView totalCarbsTextView;

    private ArrayList<RowInTable> products = new ArrayList<>();
    private String dateOfData;

    private final SimpleDateFormat sqlDateFormat = new SimpleDateFormat("yyyy-MM-dd", Locale.US);
    private final SimpleDateFormat dayNameFormat = new SimpleDateFormat("EEEE", Locale.getDefault());

    @Override
    protected void onCreate(@Nullable Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
        setContentView(R.layout.day_data_layout);

        String extraDate = getIntent() != null ? getIntent().getStringExtra(EXTRA_DATE) : null;
        if (extraDate != null && !extraDate.trim().isEmpty()) {
            dateOfData = extraDate.trim();
        } else {
            dateOfData = MyDate.getCurrentDayInSQLFormat();
        }

        setupAllElements();
        addListeners();
        ThemeHelper.applyDayDataTheme(this);

        // Initialize RecyclerView
        recyclerView = findViewById(R.id.recyclerView);
        recyclerView.setLayoutManager(new LinearLayoutManager(this));

        // Initialize and set Adapter
        adapter = new MyAdapterProduct();
        recyclerView.setAdapter(adapter);

        // Adapter Click Listener
        adapter.setOnProductClickListener(this::showFullProductDataDialog);

        // Pull active date records
        updateDateAndFetch();
    }

    @Override
    protected void onResume() {
        super.onResume();
        ThemeHelper.applyDayDataTheme(this);
        if (adapter != null) {
            adapter.notifyDataSetChanged();
        }
    }

    private void setupAllElements() {
        dateDataButton = findViewById(R.id.datePickButton);
        prevDayButton = findViewById(R.id.prevDayButton);
        nextDayButton = findViewById(R.id.nextDayButton);
        dateDataTextView = findViewById(R.id.dateTextView);
        dayNameTextView = findViewById(R.id.dayNameTextView);
        noDataTextView = findViewById(R.id.noDataTextView);

        // Summary components
        summaryLayout = findViewById(R.id.summaryLayout);
        totalKcalTextView = findViewById(R.id.totalKcalTextView);
        totalProteinTextView = findViewById(R.id.totalProteinTextView);
        totalFatTextView = findViewById(R.id.totalFatTextView);
        totalCarbsTextView = findViewById(R.id.totalCarbsTextView);
    }

    private void addListeners() {
        dateDataButton.setOnClickListener(v -> {
            MaterialDatePicker<Long> datePicker = MaterialDatePicker.Builder.datePicker()
                    .setTitleText("Select a Date")
                    .setSelection(MaterialDatePicker.todayInUtcMilliseconds())
                    .build();

            datePicker.addOnPositiveButtonClickListener(selection -> {
                dateOfData = sqlDateFormat.format(new Date(selection));
                updateDateAndFetch();
            });

            datePicker.show(getSupportFragmentManager(), "MATERIAL_DATE_PICKER");
        });

        prevDayButton.setOnClickListener(v -> shiftDate(-1));
        nextDayButton.setOnClickListener(v -> shiftDate(1));
    }

    private void shiftDate(int amount) {
        try {
            Date currentDate = sqlDateFormat.parse(dateOfData);
            if (currentDate != null) {
                Calendar cal = Calendar.getInstance();
                cal.setTime(currentDate);
                cal.add(Calendar.DATE, amount);
                dateOfData = sqlDateFormat.format(cal.getTime());
                updateDateAndFetch();
            }
        } catch (Exception e) {
            Log.e("DayData", "Error updating calendar selection offset: " + e.getMessage());
        }
    }

    private void updateDateAndFetch() {
        dateDataTextView.setText(dateOfData);
        updateDayOfWeekName(dateOfData);
        getDataForDate(dateOfData);
    }

    private void updateDayOfWeekName(String sqlDateStr) {
        try {
            Date date = sqlDateFormat.parse(sqlDateStr);
            if (date != null) {
                String nameOfDay = dayNameFormat.format(date);
                dayNameTextView.setText(nameOfDay);
            }
        } catch (Exception e) {
            dayNameTextView.setText("");
        }
    }

    private void getDataForDate(String dateInSQLFormat) {
        String query = QueryMaker.getAllProductsFromCalendarTableLikeDate(dateInSQLFormat);

        GetFromSQLDatabase.runAzureQueryAIChat(query, new AzureDataCallback() {
            @Override
            public void onSuccess(ArrayList<RowInTable> resultTable) {
                runOnUiThread(() -> {
                    products = resultTable;
                    setDataToView();
                });
            }

            @Override
            public void onFailure(String errorMessage) {
                runOnUiThread(() -> {
                    System.out.println("Failed to get data: " + errorMessage);
                    Toast.makeText(DayData.this, "Connection Error: " + errorMessage, Toast.LENGTH_SHORT).show();
                });
            }
        });
    }

    private void setDataToView() {
        adapter.clearItems();

        if (products == null || products.isEmpty()) {
            noDataTextView.setVisibility(View.VISIBLE);
            summaryLayout.setVisibility(View.GONE);
            recyclerView.setVisibility(View.GONE);
            return;
        }

        noDataTextView.setVisibility(View.GONE);
        summaryLayout.setVisibility(View.VISIBLE);
        recyclerView.setVisibility(View.VISIBLE);

        float totalKcal = 0;
        float totalProtein = 0;
        float totalFat = 0;
        float totalCarbs = 0;

        for (RowInTable row : products) {
            String productName = row.getValue("product_name");
            String mealName = row.getValue("meal_name");
            String amountOfProduct = row.getValue("amount_of_product");
            String kcalConsume = row.getValue("kcal_consume");
            String proteinConsume = row.getValue("protein_consume");
            String fatConsume = row.getValue("fat_consume");
            String carbsConsume = row.getValue("carbs_consume");
            String comment = row.getValue("comment_optional");

            float amount = safeParseFloat(amountOfProduct);
            float kcal = safeParseFloat(kcalConsume);
            float protein = safeParseFloat(proteinConsume);
            float fat = safeParseFloat(fatConsume);
            float carbs = safeParseFloat(carbsConsume);

            totalKcal += kcal;
            totalProtein += protein;
            totalFat += fat;
            totalCarbs += carbs;

            Product entry = new Product(productName, mealName, amount, kcal, protein, fat, carbs, comment);
            entry.setRowId(row.getValue("row_id"));
            String rowDate = row.getValue("day_date");
            entry.setDayDate((rowDate != null && !rowDate.equalsIgnoreCase("null")) ? rowDate : dateOfData);
            entry.setPer100Kcal(parsePer100Macro(row.getValue("kcal"), kcal, amount));
            entry.setPer100Protein(parsePer100Macro(row.getValue("protein"), protein, amount));
            entry.setPer100Fat(parsePer100Macro(row.getValue("fat"), fat, amount));
            entry.setPer100Carbs(parsePer100Macro(row.getValue("carbs"), carbs, amount));

            adapter.addItem(entry);
        }

        totalKcalTextView.setText(String.format(Locale.getDefault(), "Kcal: %.2f", totalKcal));
        totalProteinTextView.setText(String.format(Locale.getDefault(), "Prot: %.2fg", totalProtein));
        totalFatTextView.setText(String.format(Locale.getDefault(), "Fat: %.2fg", totalFat));
        totalCarbsTextView.setText(String.format(Locale.getDefault(), "Carb: %.2fg", totalCarbs));
    }

    private double parsePer100Macro(String rawVal, float consumedVal, float amountVal) {
        if (rawVal != null && !rawVal.trim().isEmpty() && !rawVal.equalsIgnoreCase("null")) {
            try {
                return Double.parseDouble(rawVal);
            } catch (NumberFormatException ignored) {}
        }
        if (amountVal > 0f) {
            return (consumedVal * 100.0) / amountVal;
        }
        return 0.0;
    }

    private float safeParseFloat(String value) {
        if (value == null || value.trim().isEmpty() || value.equalsIgnoreCase("null")) {
            return 0f;
        }
        try {
            return Float.parseFloat(value);
        } catch (NumberFormatException e) {
            return 0f;
        }
    }

    private double safeParseDouble(String value) {
        if (value == null || value.trim().isEmpty() || value.equalsIgnoreCase("null")) {
            return 0.0;
        }
        try {
            return Double.parseDouble(value.trim().replace(',', '.'));
        } catch (NumberFormatException e) {
            return 0.0;
        }
    }

    private void showFullProductDataDialog(Product product) {
        AlertDialog.Builder builder = new AlertDialog.Builder(this);
        builder.setTitle(product.getProductName());

        StringBuilder text = new StringBuilder();
        text.append("Meal: ").append(product.getMealName() != null ? product.getMealName() : "N/A").append("\n");
        text.append("Amount: ").append(product.getProductMeasureOfProductWeightToCalculateMacro()).append(" g\n\n");

        text.append("Macro Calculations Consumed:\n");
        text.append("- Calories: ").append(product.getConsumedKcal()).append(" kcal\n");
        text.append("- Protein: ").append(product.getConsumedProtein()).append(" g\n");
        text.append("- Fat: ").append(product.getConsumedFat()).append(" g\n");
        text.append("- Carbohydrates: ").append(product.getConsumedCarbs()).append(" g\n\n");

        if (product.getCommentOptional() != null && !product.getCommentOptional().isEmpty() && !product.getCommentOptional().equalsIgnoreCase("null")) {
            text.append("Comment: ").append(product.getCommentOptional());
        }

        builder.setMessage(text.toString());
        builder.setPositiveButton("Edit", (dialog, which) -> showEditMealDialog(product));
        builder.setNegativeButton("Close", null);
        AlertDialog infoDialog = builder.create();
        infoDialog.show();
        ThemeHelper.styleAlertDialog(infoDialog);
    }

    private void showEditMealDialog(Product product) {
        View dialogView = getLayoutInflater().inflate(R.layout.dialog_edit_meal, null);

        Spinner mealSpinner = dialogView.findViewById(R.id.editMealSpinner);
        TextView selectedProductTv = dialogView.findViewById(R.id.editSelectedProductTextView);
        TextView per100Tv = dialogView.findViewById(R.id.editProductMacrosPer100TextView);
        EditText searchEt = dialogView.findViewById(R.id.editProductSearchEditText);
        Button searchBtn = dialogView.findViewById(R.id.editProductSearchButton);
        Spinner productSpinner = dialogView.findViewById(R.id.editProductSpinner);
        EditText amountEt = dialogView.findViewById(R.id.editAmountEditText);
        TextView previewTv = dialogView.findViewById(R.id.editConsumedPreviewTextView);
        Button deleteBtn = dialogView.findViewById(R.id.editDeleteButton);

        // Setup Meal Spinner
        ArrayList<String> mealNamesList = new ArrayList<>(Arrays.asList(
                "None", "Breakfast", "Second Breakfast", "Snack 1",
                "Dinner", "Snack 2", "Supper", "After workout", "Night snack"
        ));
        String currentMeal = product.getMealName();
        if (currentMeal != null && !currentMeal.trim().isEmpty() && !"null".equalsIgnoreCase(currentMeal) && !mealNamesList.contains(currentMeal)) {
            mealNamesList.add(currentMeal);
        }
        ArrayAdapter<String> mealAdapter = new ArrayAdapter<>(this, android.R.layout.simple_spinner_item, mealNamesList);
        mealAdapter.setDropDownViewResource(android.R.layout.simple_spinner_dropdown_item);
        mealSpinner.setAdapter(mealAdapter);
        int mealIdx = mealNamesList.indexOf(currentMeal);
        if (mealIdx >= 0) {
            mealSpinner.setSelection(mealIdx);
        }

        // Track currently selected product state (0=name, 1=comment), macros [kcal, protein, fat, carbs]
        final String[] selectedProdInfo = new String[]{
                product.getProductName(),
                product.getCommentOptional()
        };
        final double[] selectedPer100 = new double[]{
                product.getPer100Kcal(),
                product.getPer100Protein(),
                product.getPer100Fat(),
                product.getPer100Carbs()
        };
        final ArrayList<RowInTable> searchedProducts = new ArrayList<>();

        Runnable refreshPreview = () -> {
            selectedProductTv.setText(selectedProdInfo[0] != null ? selectedProdInfo[0] : "-");
            per100Tv.setText(String.format(Locale.getDefault(),
                    "Per 100g: %.0f kcal | P: %.1fg | F: %.1fg | C: %.1fg",
                    selectedPer100[0], selectedPer100[1], selectedPer100[2], selectedPer100[3]));

            double amt = safeParseDouble(amountEt.getText().toString());
            previewTv.setText(String.format(Locale.getDefault(),
                    "Consumed: %.1f kcal | P: %.1fg | F: %.1fg | C: %.1fg",
                    (selectedPer100[0] * amt) / 100.0,
                    (selectedPer100[1] * amt) / 100.0,
                    (selectedPer100[2] * amt) / 100.0,
                    (selectedPer100[3] * amt) / 100.0));
        };

        amountEt.setText(String.format(Locale.US, "%.2f", product.getProductMeasureOfProductWeightToCalculateMacro()));
        refreshPreview.run();

        amountEt.addTextChangedListener(new TextWatcher() {
            @Override public void beforeTextChanged(CharSequence s, int start, int count, int after) {}
            @Override public void onTextChanged(CharSequence s, int start, int before, int count) { refreshPreview.run(); }
            @Override public void afterTextChanged(Editable s) {}
        });

        // Search products in product_table
        searchBtn.setOnClickListener(v -> {
            String searchText = searchEt.getText().toString().trim();
            String query = QueryMaker.getAllProductTableLikeProductNameCaseInsensitive(searchText);
            GetFromSQLDatabase.runAzureQueryAIChat(query, new AzureDataCallback() {
                @Override
                public void onSuccess(ArrayList<RowInTable> resultTable) {
                    runOnUiThread(() -> {
                        searchedProducts.clear();
                        if (resultTable != null) {
                            searchedProducts.addAll(resultTable);
                        }
                        Toast.makeText(DayData.this, "Found " + searchedProducts.size() + " products", Toast.LENGTH_SHORT).show();

                        if (searchedProducts.isEmpty()) {
                            return;
                        }

                        List<String> names = new ArrayList<>();
                        for (RowInTable row : searchedProducts) {
                            names.add(row.getValue("product_name"));
                        }

                        ArrayAdapter<String> prodAdapter = new ArrayAdapter<>(
                                DayData.this, android.R.layout.simple_spinner_item, names);
                        prodAdapter.setDropDownViewResource(android.R.layout.simple_spinner_dropdown_item);
                        productSpinner.setAdapter(prodAdapter);
                        productSpinner.setVisibility(View.VISIBLE);
                    });
                }

                @Override
                public void onFailure(String errorMessage) {
                    runOnUiThread(() ->
                            Toast.makeText(DayData.this, "Search failed: " + errorMessage, Toast.LENGTH_SHORT).show());
                }
            });
        });

        productSpinner.setOnItemSelectedListener(new AdapterView.OnItemSelectedListener() {
            @Override
            public void onItemSelected(AdapterView<?> parent, View view, int position, long id) {
                if (position >= 0 && position < searchedProducts.size()) {
                    RowInTable row = searchedProducts.get(position);
                    selectedProdInfo[0] = row.getValue("product_name");
                    selectedProdInfo[1] = row.getValue("comment_optional");
                    selectedPer100[0] = safeParseDouble(row.getValue("product_kcal"));
                    selectedPer100[1] = safeParseDouble(row.getValue("product_protein"));
                    selectedPer100[2] = safeParseDouble(row.getValue("product_fat"));
                    selectedPer100[3] = safeParseDouble(row.getValue("product_carbs"));
                    refreshPreview.run();
                }
            }

            @Override
            public void onNothingSelected(AdapterView<?> parent) {}
        });

        AlertDialog dialog = new AlertDialog.Builder(this)
                .setTitle("Edit Meal")
                .setView(dialogView)
                .setPositiveButton("Save", null)
                .setNegativeButton("Cancel", null)
                .create();

        deleteBtn.setOnClickListener(v -> {
            AlertDialog confirmDelete = new AlertDialog.Builder(DayData.this)
                    .setTitle("Delete from database")
                    .setMessage("Are you sure you want to delete \"" + product.getProductName() + "\" from the database?")
                    .setPositiveButton("Yes, Delete", (d, w) -> {
                        String deleteQuery = QueryMaker.deleteMealFromCalendarTable(
                                product.getRowId(),
                                product.getDayDate(),
                                product.getMealName(),
                                product.getProductName(),
                                product.getProductMeasureOfProductWeightToCalculateMacro()
                        );
                        GetFromSQLDatabase.runAzureQueryAIChat(deleteQuery, new AzureDataCallback() {
                            @Override
                            public void onSuccess(ArrayList<RowInTable> resultTable) {
                                runOnUiThread(() -> {
                                    Toast.makeText(DayData.this, "Deleted from database!", Toast.LENGTH_SHORT).show();
                                    dialog.dismiss();
                                    getDataForDate(dateOfData);
                                    DietWidgetProvider.forceWidgetUpdate(DayData.this);
                                });
                            }

                            @Override
                            public void onFailure(String errorMessage) {
                                runOnUiThread(() ->
                                        Toast.makeText(DayData.this, "Failed to delete: " + errorMessage, Toast.LENGTH_LONG).show());
                            }
                        });
                    })
                    .setNegativeButton("Cancel", null)
                    .create();
            confirmDelete.show();
            ThemeHelper.styleAlertDialog(confirmDelete);
        });

        dialog.show();
        ThemeHelper.applyEditMealDialogTheme(dialog, dialogView);

        // Override Save click so invalid amount does not dismiss the dialog
        dialog.getButton(AlertDialog.BUTTON_POSITIVE).setOnClickListener(v -> {
            double newAmount = safeParseDouble(amountEt.getText().toString());
            if (newAmount <= 0) {
                Toast.makeText(DayData.this, "Please enter a valid amount", Toast.LENGTH_SHORT).show();
                return;
            }
            if (selectedProdInfo[0] == null || selectedProdInfo[0].trim().isEmpty()) {
                Toast.makeText(DayData.this, "Please select a product", Toast.LENGTH_SHORT).show();
                return;
            }

            String newMeal = mealSpinner.getSelectedItem() != null
                    ? mealSpinner.getSelectedItem().toString()
                    : product.getMealName();

            double newKcalConsume = (selectedPer100[0] * newAmount) / 100.0;
            double newProteinConsume = (selectedPer100[1] * newAmount) / 100.0;
            double newFatConsume = (selectedPer100[2] * newAmount) / 100.0;
            double newCarbsConsume = (selectedPer100[3] * newAmount) / 100.0;

            String updateQuery = QueryMaker.updateMealInCalendarTable(
                    product.getRowId(),
                    product.getDayDate(),
                    product.getMealName(),
                    product.getProductName(),
                    product.getProductMeasureOfProductWeightToCalculateMacro(),
                    newMeal,
                    newAmount,
                    selectedProdInfo[0],
                    selectedPer100[0],
                    selectedPer100[1],
                    selectedPer100[2],
                    selectedPer100[3],
                    selectedProdInfo[1],
                    newKcalConsume,
                    newCarbsConsume,
                    newFatConsume,
                    newProteinConsume
            );

            GetFromSQLDatabase.runAzureQueryAIChat(updateQuery, new AzureDataCallback() {
                @Override
                public void onSuccess(ArrayList<RowInTable> resultTable) {
                    runOnUiThread(() -> {
                        Toast.makeText(DayData.this, "Meal updated!", Toast.LENGTH_SHORT).show();
                        dialog.dismiss();
                        getDataForDate(dateOfData);
                        DietWidgetProvider.forceWidgetUpdate(DayData.this);
                    });
                }

                @Override
                public void onFailure(String errorMessage) {
                    runOnUiThread(() ->
                            Toast.makeText(DayData.this, "Failed to update: " + errorMessage, Toast.LENGTH_LONG).show());
                }
            });
        });
    }
}