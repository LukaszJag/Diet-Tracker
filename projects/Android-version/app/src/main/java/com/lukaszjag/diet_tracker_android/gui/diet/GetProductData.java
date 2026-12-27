package com.lukaszjag.diet_tracker_android.gui.diet;

import android.content.Intent;
import android.os.Bundle;
import android.text.Editable;
import android.text.TextWatcher;
import android.util.Log;
import android.view.View;
import android.view.ViewGroup;
import android.view.inputmethod.EditorInfo;
import android.widget.AdapterView;
import android.widget.ArrayAdapter;
import android.widget.Button;
import android.widget.EditText;
import android.widget.LinearLayout;
import android.widget.Spinner;
import android.widget.TextView;
import android.widget.Toast;

import androidx.activity.result.ActivityResultLauncher;
import androidx.activity.result.contract.ActivityResultContracts;
import androidx.annotation.NonNull;
import androidx.annotation.Nullable;
import androidx.appcompat.app.AlertDialog;
import androidx.appcompat.app.AppCompatActivity;

import com.google.android.material.datepicker.MaterialDatePicker;
import com.lukaszjag.diet_tracker_android.R;
import com.lukaszjag.diet_tracker_android.gui.diet.day_data_view.DayData;
import com.lukaszjag.diet_tracker_android.tools.cloud_data_tools.AzureDataCallback;
import com.lukaszjag.diet_tracker_android.tools.cloud_data_tools.GetFromSQLDatabase;
import com.lukaszjag.diet_tracker_android.tools.date_tools.MyDate;
import com.lukaszjag.diet_tracker_android.tools.settings.AppColorConfig;
import com.lukaszjag.diet_tracker_android.tools.settings.AppSettings;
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
import java.util.TimeZone;

public class GetProductData extends AppCompatActivity {

    //<editor-fold desc="Global variables">
    ArrayList<RowInTable> products = new ArrayList<>();
    int counter = 0;
    String productComment = "none";

    //<editor-fold desc="UI components">
    private Spinner productSpinner;
    private Spinner mealNameSpinner;

    //<editor-fold desc="Button">
    private Button getProductFromDatabase;
    private Button addNewProductButton;
    private Button previousButton;
    private Button nextButton;
    private Button dateDataButton;
    private Button prevDayButton;
    private Button nextDayButton;
    private Button btnRefreshDayMacros;
    private Button btnUsePackageWeight;

    private Button productCommentButton;
    private Button acceptButton;
    //</editor-fold>

    //<editor-fold desc="EditText">
    private EditText productNameEditText;
    private EditText weightEditText;
    //</editor-fold>

    //<editor-fold desc="TextView & Macro View">
    private LinearLayout dayMacroSummaryLayout;
    private TextView tvDayMacroSummaryTitle;
    private TextView tvDayTotalKcal;
    private TextView tvDayTotalProtein;
    private TextView tvDayTotalFat;
    private TextView tvDayTotalCarbs;

    private LinearLayout dayMacroProjectedLayout;
    private TextView tvDayProjectedLabel;
    private TextView tvProjectedKcal;
    private TextView tvProjectedProtein;
    private TextView tvProjectedFat;
    private TextView tvProjectedCarbs;

    private TextView productNameTextView;
    private TextView brandValueTextView;
    private TextView packageWeightTextView;
    private TextView macroTableHeaderMeal;

    private TextView kcalValueTextView;
    private TextView proteinValueTextView;
    private TextView fatValueTextView;
    private TextView carbsValueTextView;

    private TextView kcalMealValueTextView;
    private TextView proteinMealValueTextView;
    private TextView fatMealValueTextView;
    private TextView carbsMealValueTextView;

    private TextView dateDataTextView;
    private TextView addMealDayNameTextView;
    //</editor-fold>
    //</editor-fold>

    private ActivityResultLauncher<Intent> addProductLauncher;

    //<editor-fold desc="Gather Information From UI - Variables">
    String dayDate;
    String dayName;
    String mealName;
    double amountOfProduct;
    String productName;
    String productBrand = "";
    String timeOptional;
    String commentOptional;

    //<editor-fold desc="Macro variables">
    double packageWeight;
    double kcal;
    double protein;
    double fat;
    double carbs;

    double kcalConsume;
    double carbsConsume;
    double proteinConsume;
    double fatConsume;
    //</editor-fold>

    //<editor-fold desc="Day Macro View state">
    private double dayTotalKcal = 0.0;
    private double dayTotalProtein = 0.0;
    private double dayTotalFat = 0.0;
    private double dayTotalCarbs = 0.0;
    private final ArrayList<RowInTable> dayMealsList = new ArrayList<>();
    private int dayFetchRequestSeq = 0;
    private boolean isDayMacrosLoaded = false;
    private boolean isDayMacrosLoading = false;
    private boolean skipNextResumeFetch = false;

    private final SimpleDateFormat sqlDateFormat = new SimpleDateFormat("yyyy-MM-dd", Locale.US);
    private final SimpleDateFormat dayNameFormat = new SimpleDateFormat("EEEE", Locale.getDefault());
    //</editor-fold>
    //</editor-fold>
    //</editor-fold>

    @Override
    protected void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
        setContentView(R.layout.get_product_data);

        addProductLauncher = registerForActivityResult(
                new ActivityResultContracts.StartActivityForResult(),
                result -> {
                    if (result.getResultCode() == RESULT_OK && result.getData() != null) {
                        String addedName = result.getData().getStringExtra(AddProductActivity.EXTRA_ADDED_PRODUCT_NAME);
                        String addedBrand = result.getData().getStringExtra(AddProductActivity.EXTRA_ADDED_PRODUCT_BRAND);
                        if (addedName != null && !addedName.trim().isEmpty()) {
                            productNameEditText.setText(addedName);
                            fetchProductsFromDatabase(addedName, addedName, addedBrand);
                        }
                    }
                }
        );

        setupAllElements();
    }

    @Override
    protected void onResume() {
        super.onResume();
        ThemeHelper.applyGetProductDataTheme(this);
        if (skipNextResumeFetch) {
            skipNextResumeFetch = false;
        } else {
            fetchDayMacros(getSelectedDate());
        }
    }

    private void setupAllElements() {
        initUIComponents();
        setupComponents();
        addListeners();
        ThemeHelper.applyGetProductDataTheme(this);

        String today = new SimpleDateFormat("yyyy-MM-dd", Locale.US).format(new Date());
        skipNextResumeFetch = true;
        setSelectedDate(today);
        setValuesToMacroUITable();
    }

    private void setupComponents() {
        ArrayList<String> mealNamesList = new ArrayList<>(Arrays.asList(
                "None", "Breakfast", "Second Breakfast", "Snack 1",
                "Dinner", "Snack 2", "Supper", "After workout", "Night snack"
        ));

        ArrayAdapter<String> adapter = createThemedSpinnerAdapter(mealNamesList);
        mealNameSpinner.setAdapter(adapter);
    }

    private ArrayAdapter<String> createThemedSpinnerAdapter(List<String> items) {
        ArrayAdapter<String> adapter = new ArrayAdapter<String>(
                GetProductData.this,
                android.R.layout.simple_spinner_item,
                items
        ) {
            @NonNull
            @Override
            public View getView(int position, @Nullable View convertView, @NonNull ViewGroup parent) {
                View v = super.getView(position, convertView, parent);
                if (v instanceof TextView) {
                    ((TextView) v).setTextColor(
                            AppSettings.getAppColorByKey(GetProductData.this, AppColorConfig.KEY_PRIMARY_TEXT));
                }
                return v;
            }

            @Override
            public View getDropDownView(int position, @Nullable View convertView, @NonNull ViewGroup parent) {
                View v = super.getDropDownView(position, convertView, parent);
                if (v instanceof TextView) {
                    TextView tv = (TextView) v;
                    tv.setBackgroundColor(
                            AppSettings.getAppColorByKey(GetProductData.this, AppColorConfig.KEY_CARD_BG));
                    tv.setTextColor(
                            AppSettings.getAppColorByKey(GetProductData.this, AppColorConfig.KEY_PRIMARY_TEXT));
                }
                return v;
            }
        };
        adapter.setDropDownViewResource(android.R.layout.simple_spinner_dropdown_item);
        return adapter;
    }

    private void initUIComponents() {
        productSpinner = findViewById(R.id.productSpinner);
        mealNameSpinner = findViewById(R.id.mealNameSpinner);

        getProductFromDatabase = findViewById(R.id.getProductFromDatabase);
        addNewProductButton = findViewById(R.id.addNewProductButton);
        previousButton = findViewById(R.id.previousButton);
        nextButton = findViewById(R.id.nextButton);
        dateDataButton = findViewById(R.id.datePickButton);
        prevDayButton = findViewById(R.id.addMealPrevDayButton);
        nextDayButton = findViewById(R.id.addMealNextDayButton);
        btnRefreshDayMacros = findViewById(R.id.btnRefreshDayMacros);
        btnUsePackageWeight = findViewById(R.id.btnUsePackageWeight);

        productCommentButton = findViewById(R.id.productCommentButton);
        acceptButton = findViewById(R.id.acceptButton);

        productNameEditText = findViewById(R.id.productNameEditText);
        weightEditText = findViewById(R.id.weightEditText);

        dayMacroSummaryLayout = findViewById(R.id.dayMacroSummaryLayout);
        tvDayMacroSummaryTitle = findViewById(R.id.tvDayMacroSummaryTitle);
        tvDayTotalKcal = findViewById(R.id.tvDayTotalKcal);
        tvDayTotalProtein = findViewById(R.id.tvDayTotalProtein);
        tvDayTotalFat = findViewById(R.id.tvDayTotalFat);
        tvDayTotalCarbs = findViewById(R.id.tvDayTotalCarbs);

        dayMacroProjectedLayout = findViewById(R.id.dayMacroProjectedLayout);
        tvDayProjectedLabel = findViewById(R.id.tvDayProjectedLabel);
        tvProjectedKcal = findViewById(R.id.tvProjectedKcal);
        tvProjectedProtein = findViewById(R.id.tvProjectedProtein);
        tvProjectedFat = findViewById(R.id.tvProjectedFat);
        tvProjectedCarbs = findViewById(R.id.tvProjectedCarbs);

        productNameTextView = findViewById(R.id.productNameTextView);
        brandValueTextView = findViewById(R.id.brandValueTextView);
        packageWeightTextView = findViewById(R.id.packageWeightTextView);
        macroTableHeaderMeal = findViewById(R.id.macroTableHeaderMeal);

        kcalValueTextView = findViewById(R.id.kcalValueTextView);
        proteinValueTextView = findViewById(R.id.proteinValueTextView);
        fatValueTextView = findViewById(R.id.fatValueTextView);
        carbsValueTextView = findViewById(R.id.carbsValueTextView);

        kcalMealValueTextView = findViewById(R.id.kcalMealValueTextView);
        proteinMealValueTextView = findViewById(R.id.proteinMealValueTextView);
        fatMealValueTextView = findViewById(R.id.fatMealValueTextView);
        carbsMealValueTextView = findViewById(R.id.carbsMealValueTextView);

        dateDataTextView = findViewById(R.id.dateDataTextView);
        addMealDayNameTextView = findViewById(R.id.addMealDayNameTextView);
    }

    private String getSelectedDate() {
        return dateDataTextView.getText().toString().trim();
    }

    private void setSelectedDate(String sqlDate) {
        if (sqlDate == null || sqlDate.trim().isEmpty()) return;
        String cleanDate = sqlDate.trim();
        dateDataTextView.setText(cleanDate);

        String today = new SimpleDateFormat("yyyy-MM-dd", Locale.US).format(new Date());
        String formattedDayName = getFormattedDayName(cleanDate);
        if (cleanDate.equals(today)) {
            addMealDayNameTextView.setText(formattedDayName.isEmpty() ? "Today" : "Today \u2022 " + formattedDayName);
        } else {
            addMealDayNameTextView.setText(formattedDayName);
        }

        fetchDayMacros(cleanDate);
    }

    private String getFormattedDayName(String sqlDateStr) {
        try {
            Date parsed = sqlDateFormat.parse(sqlDateStr);
            return parsed != null ? dayNameFormat.format(parsed) : "";
        } catch (Exception e) {
            return "";
        }
    }

    private void shiftDate(int deltaDays) {
        try {
            Date current = sqlDateFormat.parse(getSelectedDate());
            if (current != null) {
                Calendar cal = Calendar.getInstance();
                cal.setTime(current);
                cal.add(Calendar.DATE, deltaDays);
                setSelectedDate(sqlDateFormat.format(cal.getTime()));
            }
        } catch (Exception ignored) {}
    }

    private void fetchDayMacros(String dateStr) {
        if (dateStr == null || dateStr.trim().isEmpty()) return;
        final String requestedDate = dateStr.trim();
        final int requestId = ++dayFetchRequestSeq;

        isDayMacrosLoading = true;
        isDayMacrosLoaded = false;
        tvDayMacroSummaryTitle.setText("Day Macros \u2022 Loading...");

        String query = QueryMaker.getAllProductsFromCalendarTableLikeDate(requestedDate);
        GetFromSQLDatabase.runAzureQueryAIChat(query, new AzureDataCallback() {
            @Override
            public void onSuccess(ArrayList<RowInTable> resultTable) {
                runOnUiThread(() -> {
                    if (requestId != dayFetchRequestSeq || !requestedDate.equals(getSelectedDate())) {
                        return;
                    }

                    isDayMacrosLoading = false;
                    isDayMacrosLoaded = true;
                    dayMealsList.clear();
                    if (resultTable != null) {
                        dayMealsList.addAll(resultTable);
                    }

                    double kcalSum = 0.0;
                    double proteinSum = 0.0;
                    double fatSum = 0.0;
                    double carbsSum = 0.0;

                    for (RowInTable row : dayMealsList) {
                        kcalSum += safeParseDouble(row.getValue("kcal_consume"));
                        proteinSum += safeParseDouble(row.getValue("protein_consume"));
                        fatSum += safeParseDouble(row.getValue("fat_consume"));
                        carbsSum += safeParseDouble(row.getValue("carbs_consume"));
                    }

                    dayTotalKcal = kcalSum;
                    dayTotalProtein = proteinSum;
                    dayTotalFat = fatSum;
                    dayTotalCarbs = carbsSum;

                    updateDayMacroView();
                });
            }

            @Override
            public void onFailure(String errorMessage) {
                runOnUiThread(() -> {
                    if (requestId != dayFetchRequestSeq || !requestedDate.equals(getSelectedDate())) {
                        return;
                    }

                    isDayMacrosLoading = false;
                    isDayMacrosLoaded = false;
                    tvDayMacroSummaryTitle.setText("Day Macros (error / tap \u27F3)");
                    updateDayMacroView();
                });
            }
        });
    }

    private void updateDayMacroView() {
        if (isDayMacrosLoaded) {
            int count = dayMealsList.size();
            tvDayMacroSummaryTitle.setText(String.format(
                    Locale.getDefault(),
                    "Day Macros (%d %s)",
                    count,
                    count == 1 ? "meal" : "meals"
            ));
        }

        tvDayTotalKcal.setText(String.format(Locale.getDefault(), "Kcal: %.1f", dayTotalKcal));
        tvDayTotalProtein.setText(String.format(Locale.getDefault(), "P: %.1fg", dayTotalProtein));
        tvDayTotalFat.setText(String.format(Locale.getDefault(), "F: %.1fg", dayTotalFat));
        tvDayTotalCarbs.setText(String.format(Locale.getDefault(), "C: %.1fg", dayTotalCarbs));

        updateMealAndProjectedMacros();
    }

    private void updateMealAndProjectedMacros() {
        boolean hasSelectedProduct = !products.isEmpty() && counter >= 0 && counter < products.size();
        double enteredWeight = parseEnteredWeight();

        double mealKcal = 0.0;
        double mealProtein = 0.0;
        double mealFat = 0.0;
        double mealCarbs = 0.0;

        if (hasSelectedProduct && enteredWeight > 0) {
            mealKcal = (kcal * enteredWeight) / 100.0;
            mealProtein = (protein * enteredWeight) / 100.0;
            mealFat = (fat * enteredWeight) / 100.0;
            mealCarbs = (carbs * enteredWeight) / 100.0;
        }

        String weightLabel = formatWeightLabel(enteredWeight);
        macroTableHeaderMeal.setText("Meal (" + weightLabel + "g)");

        kcalMealValueTextView.setText(String.format(Locale.getDefault(), "%.1f", mealKcal));
        proteinMealValueTextView.setText(String.format(Locale.getDefault(), "%.1f g", mealProtein));
        fatMealValueTextView.setText(String.format(Locale.getDefault(), "%.1f g", mealFat));
        carbsMealValueTextView.setText(String.format(Locale.getDefault(), "%.1f g", mealCarbs));

        if (hasSelectedProduct && enteredWeight > 0) {
            dayMacroProjectedLayout.setVisibility(View.VISIBLE);
            tvDayProjectedLabel.setText("After adding meal (+" + weightLabel + "g):");
            tvProjectedKcal.setText(String.format(Locale.getDefault(), "Kcal: %.1f", dayTotalKcal + mealKcal));
            tvProjectedProtein.setText(String.format(Locale.getDefault(), "P: %.1fg", dayTotalProtein + mealProtein));
            tvProjectedFat.setText(String.format(Locale.getDefault(), "F: %.1fg", dayTotalFat + mealFat));
            tvProjectedCarbs.setText(String.format(Locale.getDefault(), "C: %.1fg", dayTotalCarbs + mealCarbs));
        } else {
            dayMacroProjectedLayout.setVisibility(View.GONE);
        }
    }

    private void setValuesToMacroUITable() {
        brandValueTextView.setText((productBrand != null && !productBrand.trim().isEmpty()) ? productBrand : "-");
        kcalValueTextView.setText(formatMacroKcal(kcal));
        proteinValueTextView.setText(String.format(Locale.getDefault(), "%.1f g", protein));
        fatValueTextView.setText(String.format(Locale.getDefault(), "%.1f g", fat));
        carbsValueTextView.setText(String.format(Locale.getDefault(), "%.1f g", carbs));

        if (packageWeight > 0) {
            String packStr = formatWeightLabel(packageWeight) + "g";
            packageWeightTextView.setText("Pack: " + packStr);
            packageWeightTextView.setVisibility(View.VISIBLE);
            btnUsePackageWeight.setText("Pack " + packStr);
            btnUsePackageWeight.setVisibility(View.VISIBLE);
        } else {
            packageWeightTextView.setVisibility(View.GONE);
            btnUsePackageWeight.setVisibility(View.GONE);
        }

        updateMealAndProjectedMacros();
    }

    private double parseEnteredWeight() {
        String raw = weightEditText.getText().toString().trim().replace(',', '.');
        if (raw.isEmpty()) return 0.0;
        try {
            double val = Double.parseDouble(raw);
            return val > 0 ? val : 0.0;
        } catch (NumberFormatException e) {
            return 0.0;
        }
    }

    private double safeParseDouble(String value) {
        if (value == null || value.trim().isEmpty() || "null".equalsIgnoreCase(value.trim())) {
            return 0.0;
        }
        try {
            return Double.parseDouble(value.trim().replace(',', '.'));
        } catch (NumberFormatException e) {
            return 0.0;
        }
    }

    private String formatWeightLabel(double weight) {
        if (weight <= 0) return "0";
        if (Math.abs(weight - Math.rint(weight)) < 0.001) {
            return String.format(Locale.getDefault(), "%.0f", weight);
        }
        return String.format(Locale.getDefault(), "%.1f", weight);
    }

    private String formatMacroKcal(double value) {
        if (Math.abs(value - Math.rint(value)) < 0.05) {
            return String.format(Locale.getDefault(), "%.0f", value);
        }
        return String.format(Locale.getDefault(), "%.1f", value);
    }

    private void getMacroValues() {
        dayDate = getSelectedDate();
        try {
            dayName = MyDate.getDayNameInLowerCase(dayDate);
        } catch (Exception e) {
            dayName = "";
        }

        if (mealNameSpinner.getSelectedItem() != null) {
            mealName = mealNameSpinner.getSelectedItem().toString();
        }

        amountOfProduct = parseEnteredWeight();

        if (products.isEmpty() || counter < 0 || counter >= products.size()) {
            packageWeight = 0.0;
            return;
        }

        RowInTable selectedRow = products.get(counter);

        String fetchedBrand = selectedRow.getValue("brand_name");
        if (fetchedBrand == null || "null".equalsIgnoreCase(fetchedBrand.trim()) || fetchedBrand.trim().isEmpty()) {
            fetchedBrand = selectedRow.getValue("product_brand");
        }
        productBrand = (fetchedBrand != null && !"null".equalsIgnoreCase(fetchedBrand.trim()) && !fetchedBrand.trim().isEmpty())
                ? fetchedBrand : "-";

        productComment = selectedRow.getValue("comment_optional");
        if (productComment == null || "null".equalsIgnoreCase(productComment.trim()) || productComment.trim().isEmpty()) {
            productComment = "none";
        }

        if (productSpinner.getSelectedItem() != null) {
            productName = productSpinner.getSelectedItem().toString();
        } else {
            productName = selectedRow.getValue("product_name");
        }

        packageWeight = safeParseDouble(selectedRow.getValue("product_package_has"));
        kcal = safeParseDouble(selectedRow.getValue("product_kcal"));
        protein = safeParseDouble(selectedRow.getValue("product_protein"));
        fat = safeParseDouble(selectedRow.getValue("product_fat"));
        carbs = safeParseDouble(selectedRow.getValue("product_carbs"));
    }

    private void showSimpleDialog() {
        if (products.isEmpty() || counter < 0 || counter >= products.size()) {
            Toast.makeText(GetProductData.this, "No product selected to view comments.", Toast.LENGTH_SHORT).show();
            return;
        }

        AlertDialog dialog = new AlertDialog.Builder(GetProductData.this)
                .setTitle(products.get(counter).getValue("product_name"))
                .setMessage(productComment != null ? productComment : "No comment")
                .setPositiveButton("OK", (d, which) -> d.dismiss())
                .create();
        dialog.show();
        ThemeHelper.styleAlertDialog(dialog);
    }

    private void showDayMealsDialog() {
        String selectedDate = getSelectedDate();
        String formattedDayName = getFormattedDayName(selectedDate);
        StringBuilder msg = new StringBuilder();

        if (isDayMacrosLoading) {
            msg.append("Loading meals for ").append(selectedDate).append("...");
        } else if (!isDayMacrosLoaded) {
            msg.append("Day data not loaded yet. Tap Refresh to try again.");
        } else if (dayMealsList.isEmpty()) {
            msg.append("No meals logged yet for ").append(selectedDate).append(".");
        } else {
            msg.append(String.format(Locale.getDefault(),
                    "Total: %.1f kcal | P: %.1fg | F: %.1fg | C: %.1fg\n\n",
                    dayTotalKcal, dayTotalProtein, dayTotalFat, dayTotalCarbs));

            for (int i = 0; i < dayMealsList.size(); i++) {
                RowInTable row = dayMealsList.get(i);
                String pName = row.getValue("product_name");
                String mName = row.getValue("meal_name");
                double amt = safeParseDouble(row.getValue("amount_of_product"));
                double k = safeParseDouble(row.getValue("kcal_consume"));
                double p = safeParseDouble(row.getValue("protein_consume"));
                double f = safeParseDouble(row.getValue("fat_consume"));
                double c = safeParseDouble(row.getValue("carbs_consume"));

                msg.append(i + 1).append(". ")
                        .append(pName != null && !"null".equalsIgnoreCase(pName) ? pName : "Unknown");
                if (mName != null && !mName.trim().isEmpty()
                        && !"null".equalsIgnoreCase(mName) && !"None".equalsIgnoreCase(mName)) {
                    msg.append(" [").append(mName).append("]");
                }
                msg.append(" (").append(formatWeightLabel(amt)).append("g)\n")
                        .append(String.format(Locale.getDefault(),
                                "   %.1f kcal | P: %.1fg | F: %.1fg | C: %.1fg\n",
                                k, p, f, c));
            }
        }

        AlertDialog dialog = new AlertDialog.Builder(this)
                .setTitle("Day Macros \u2022 " + selectedDate + (formattedDayName.isEmpty() ? "" : " (" + formattedDayName + ")"))
                .setMessage(msg.toString().trim())
                .setPositiveButton("Open Day View", (d, w) -> {
                    Intent intent = new Intent(GetProductData.this, DayData.class);
                    intent.putExtra(DayData.EXTRA_DATE, selectedDate);
                    startActivity(intent);
                })
                .setNeutralButton("Refresh", (d, w) -> fetchDayMacros(selectedDate))
                .setNegativeButton("Close", null)
                .create();
        dialog.show();
        ThemeHelper.styleAlertDialog(dialog);
    }

    private void gatherInformationFromUIPrintValues() {
        Log.d("DIET_DEBUG", "dayDate: " + dayDate);
        Log.d("DIET_DEBUG", "dayName: " + dayName);
        Log.d("DIET_DEBUG", "mealName: " + mealName);
        Log.d("DIET_DEBUG", "productBrand: " + productBrand);
        Log.d("DIET_DEBUG", "productComment: " + productComment);
        Log.d("DIET_DEBUG", "productName: " + productName);
        Log.d("DIET_DEBUG", "amountOfProduct: " + amountOfProduct);
        Log.d("DIET_DEBUG", "kcal: " + kcal + " | protein: " + protein + " | fat: " + fat + " | carbs: " + carbs);
    }

    private void fetchProductsFromDatabase(String searchText, String exactNameToSelect, String exactBrandToSelect) {
        String query = QueryMaker.getAllProductTableLikeProductNameCaseInsensitive(searchText);

        GetFromSQLDatabase.runAzureQueryAIChat(query, new AzureDataCallback() {
            @Override
            public void onSuccess(ArrayList<RowInTable> resultTable) {
                runOnUiThread(() -> {
                    products = resultTable != null ? resultTable : new ArrayList<>();
                    counter = 0;

                    Toast.makeText(GetProductData.this, "Found " + products.size() + " products", Toast.LENGTH_SHORT).show();

                    List<String> productList = new ArrayList<>();
                    for (int i = 0; i < products.size(); i++) {
                        productList.add(products.get(i).getValue("product_name"));
                    }

                    ArrayAdapter<String> adapter = createThemedSpinnerAdapter(productList);
                    productSpinner.setAdapter(adapter);

                    if (!products.isEmpty()) {
                        if (exactNameToSelect != null) {
                            for (int i = 0; i < products.size(); i++) {
                                String rowName = products.get(i).getValue("product_name");
                                if (rowName != null && rowName.equalsIgnoreCase(exactNameToSelect.trim())) {
                                    counter = i;
                                    String rowBrand = products.get(i).getValue("brand_name");
                                    if (rowBrand == null || "null".equalsIgnoreCase(rowBrand.trim()) || rowBrand.trim().isEmpty()) {
                                        rowBrand = products.get(i).getValue("product_brand");
                                    }
                                    if (exactBrandToSelect == null || exactBrandToSelect.trim().isEmpty()
                                            || (rowBrand != null && rowBrand.equalsIgnoreCase(exactBrandToSelect.trim()))) {
                                        break;
                                    }
                                }
                            }
                        }

                        productSpinner.setSelection(counter);
                        productNameTextView.setText(products.get(counter).getValue("product_name"));
                        getMacroValues();
                        setValuesToMacroUITable();
                    } else {
                        productName = null;
                        productNameTextView.setText("No product found");
                        productBrand = "-";
                        productComment = "none";
                        packageWeight = 0.0;
                        kcal = 0.0;
                        protein = 0.0;
                        fat = 0.0;
                        carbs = 0.0;
                        setValuesToMacroUITable();
                    }
                });
            }

            @Override
            public void onFailure(String errorMessage) {
                runOnUiThread(() ->
                        Toast.makeText(GetProductData.this, "Failed to get data: " + errorMessage, Toast.LENGTH_SHORT).show()
                );
            }
        });
    }

    private void addListeners() {
        prevDayButton.setOnClickListener(v -> shiftDate(-1));
        nextDayButton.setOnClickListener(v -> shiftDate(1));
        btnRefreshDayMacros.setOnClickListener(v -> fetchDayMacros(getSelectedDate()));
        dayMacroSummaryLayout.setOnClickListener(v -> showDayMealsDialog());

        productCommentButton.setOnClickListener(v -> showSimpleDialog());

        btnUsePackageWeight.setOnClickListener(v -> {
            if (packageWeight > 0) {
                String val = (Math.abs(packageWeight - Math.rint(packageWeight)) < 0.001)
                        ? String.format(Locale.US, "%.0f", packageWeight)
                        : String.format(Locale.US, "%.1f", packageWeight);
                weightEditText.setText(val);
                weightEditText.setSelection(weightEditText.getText().length());
            }
        });

        weightEditText.addTextChangedListener(new TextWatcher() {
            @Override public void beforeTextChanged(CharSequence s, int start, int count, int after) {}
            @Override public void onTextChanged(CharSequence s, int start, int before, int count) {
                updateMealAndProjectedMacros();
            }
            @Override public void afterTextChanged(Editable s) {}
        });

        productNameEditText.setOnEditorActionListener((v, actionId, event) -> {
            if (actionId == EditorInfo.IME_ACTION_SEARCH) {
                String searchText = productNameEditText.getText().toString().trim();
                fetchProductsFromDatabase(searchText, null, null);
                return true;
            }
            return false;
        });

        addNewProductButton.setOnClickListener(v -> {
            Intent intent = new Intent(GetProductData.this, AddProductActivity.class);
            intent.putExtra(AddProductActivity.EXTRA_RETURN_TO_MEAL, true);
            intent.putExtra(AddProductActivity.EXTRA_INITIAL_PRODUCT_NAME,
                    productNameEditText.getText().toString().trim());
            addProductLauncher.launch(intent);
        });

        getProductFromDatabase.setOnClickListener(v -> {
            String searchText = productNameEditText.getText().toString().trim();
            fetchProductsFromDatabase(searchText, null, null);
        });

        nextButton.setOnClickListener(view -> {
            if (!products.isEmpty()) {
                if (counter < products.size() - 1) {
                    counter++;
                } else {
                    counter = 0;
                }
                productSpinner.setSelection(counter);
                productNameTextView.setText(products.get(counter).getValue("product_name"));
                getMacroValues();
                setValuesToMacroUITable();
            }
        });

        previousButton.setOnClickListener(view -> {
            if (!products.isEmpty()) {
                if (counter > 0) {
                    counter--;
                } else {
                    counter = products.size() - 1;
                }
                productSpinner.setSelection(counter);
                productNameTextView.setText(products.get(counter).getValue("product_name"));
                getMacroValues();
                setValuesToMacroUITable();
            }
        });

        dateDataButton.setOnClickListener(v -> {
            long initialSelection = MaterialDatePicker.todayInUtcMilliseconds();
            try {
                SimpleDateFormat utcParse = new SimpleDateFormat("yyyy-MM-dd", Locale.US);
                utcParse.setTimeZone(TimeZone.getTimeZone("UTC"));
                Date parsed = utcParse.parse(getSelectedDate());
                if (parsed != null) {
                    initialSelection = parsed.getTime();
                }
            } catch (Exception ignored) {}

            MaterialDatePicker<Long> datePicker = MaterialDatePicker.Builder.datePicker()
                    .setTitleText("Select a Date")
                    .setSelection(initialSelection)
                    .build();

            datePicker.addOnPositiveButtonClickListener(selection -> {
                SimpleDateFormat sdf = new SimpleDateFormat("yyyy-MM-dd", Locale.US);
                sdf.setTimeZone(TimeZone.getTimeZone("UTC"));
                String formattedDate = sdf.format(new Date(selection));
                setSelectedDate(formattedDate);
            });

            datePicker.show(getSupportFragmentManager(), "MATERIAL_DATE_PICKER");
        });

        productSpinner.setOnItemSelectedListener(new AdapterView.OnItemSelectedListener() {
            @Override
            public void onItemSelected(AdapterView<?> parent, View view, int position, long id) {
                if (!products.isEmpty() && position < products.size()) {
                    counter = position;
                    productNameTextView.setText(products.get(counter).getValue("product_name"));
                    getMacroValues();
                    setValuesToMacroUITable();
                }
            }

            @Override
            public void onNothingSelected(AdapterView<?> parent) {}
        });

        acceptButton.setOnClickListener(v -> {
            getMacroValues();

            if (products.isEmpty() || productName == null || productName.trim().isEmpty()) {
                Toast.makeText(GetProductData.this, "Please select a product first", Toast.LENGTH_SHORT).show();
                return;
            }

            if (amountOfProduct <= 0) {
                Toast.makeText(GetProductData.this, "Please enter a valid weight", Toast.LENGTH_SHORT).show();
                return;
            }

            // Consumed macros based on standard 100g product nutrition values
            kcalConsume = (kcal * amountOfProduct) / 100.0;
            carbsConsume = (carbs * amountOfProduct) / 100.0;
            fatConsume = (fat * amountOfProduct) / 100.0;
            proteinConsume = (protein * amountOfProduct) / 100.0;

            timeOptional = "none";
            commentOptional = (productComment != null && !productComment.trim().isEmpty()) ? productComment : "none";

            gatherInformationFromUIPrintValues();

            final String insertedDayDate = dayDate;
            acceptButton.setEnabled(false);

            String myInsertQuery = QueryMaker.insertMealToCalendarTable(
                    dayDate,
                    dayName,
                    mealName,
                    amountOfProduct,
                    productName,
                    kcal,
                    protein,
                    fat,
                    carbs,
                    timeOptional,
                    commentOptional,
                    kcalConsume,
                    carbsConsume,
                    fatConsume,
                    proteinConsume
            );

            Log.d("AZURE_INSERT_SQL", "Executing: " + myInsertQuery);

            GetFromSQLDatabase.runAzureQueryAIChat(myInsertQuery, new AzureDataCallback() {
                @Override
                public void onSuccess(ArrayList<RowInTable> resultTable) {
                    runOnUiThread(() -> {
                        acceptButton.setEnabled(true);
                        Toast.makeText(GetProductData.this, "Meal added successfully!", Toast.LENGTH_SHORT).show();
                        weightEditText.setText("");
                        DietWidgetProvider.forceWidgetUpdate(GetProductData.this);
                        if (insertedDayDate != null && insertedDayDate.equals(getSelectedDate())) {
                            fetchDayMacros(insertedDayDate);
                        }
                    });
                }

                @Override
                public void onFailure(String errorMessage) {
                    runOnUiThread(() -> {
                        acceptButton.setEnabled(true);
                        Toast.makeText(GetProductData.this, "Failed to add meal: " + errorMessage, Toast.LENGTH_LONG).show();
                        Log.e("AZURE_INSERT_ERROR", errorMessage);
                    });
                }
            });
        });
    }
}