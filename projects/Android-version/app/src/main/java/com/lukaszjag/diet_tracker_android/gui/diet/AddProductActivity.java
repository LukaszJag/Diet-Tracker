package com.lukaszjag.diet_tracker_android.gui.diet;

import android.content.Intent;
import android.os.Bundle;
import android.text.Editable;
import android.text.TextWatcher;
import android.view.View;
import android.widget.Button;
import android.widget.EditText;
import android.widget.ProgressBar;
import android.widget.TextView;
import android.widget.Toast;

import androidx.annotation.Nullable;
import androidx.appcompat.app.AlertDialog;
import androidx.appcompat.app.AppCompatActivity;

import com.lukaszjag.diet_tracker_android.R;
import com.lukaszjag.diet_tracker_android.tools.cloud_data_tools.AzureDataCallback;
import com.lukaszjag.diet_tracker_android.tools.cloud_data_tools.GetFromSQLDatabase;
import com.lukaszjag.diet_tracker_android.tools.sql_tools.QueryMaker;
import com.lukaszjag.diet_tracker_android.tools.sql_tools.RowInTable;
import com.lukaszjag.diet_tracker_android.tools.theme.ThemeHelper;

import java.util.ArrayList;
import java.util.Locale;

public class AddProductActivity extends AppCompatActivity {

    public static final String EXTRA_INITIAL_PRODUCT_NAME = "extra_initial_product_name";
    public static final String EXTRA_RETURN_TO_MEAL = "extra_return_to_meal";
    public static final String EXTRA_ADDED_PRODUCT_NAME = "extra_added_product_name";
    public static final String EXTRA_ADDED_PRODUCT_BRAND = "extra_added_product_brand";

    private EditText etProductName;
    private EditText etProductBrand;
    private EditText etPackageWeight;
    private EditText etMacroFor;
    private EditText etKcal;
    private EditText etProtein;
    private EditText etFat;
    private EditText etCarbs;
    private EditText etComment;
    private TextView tvMacroPreview;
    private ProgressBar progressBar;
    private Button btnSaveProduct;
    private Button btnClearForm;

    private boolean returnToMeal = false;
    private boolean isSaving = false;

    @Override
    protected void onCreate(@Nullable Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
        setContentView(R.layout.activity_add_product);

        initViews();
        handleIntentExtras();
        setupListeners();
        updateMacroPreview();
        ThemeHelper.applyAddProductTheme(this);
    }

    @Override
    protected void onResume() {
        super.onResume();
        ThemeHelper.applyAddProductTheme(this);
    }

    private void initViews() {
        etProductName = findViewById(R.id.etNewProductName);
        etProductBrand = findViewById(R.id.etNewProductBrand);
        etPackageWeight = findViewById(R.id.etNewProductPackageWeight);
        etMacroFor = findViewById(R.id.etNewProductMacroFor);
        etKcal = findViewById(R.id.etNewProductKcal);
        etProtein = findViewById(R.id.etNewProductProtein);
        etFat = findViewById(R.id.etNewProductFat);
        etCarbs = findViewById(R.id.etNewProductCarbs);
        etComment = findViewById(R.id.etNewProductComment);
        tvMacroPreview = findViewById(R.id.tvNewProductMacroPreview);
        progressBar = findViewById(R.id.progressAddProduct);
        btnSaveProduct = findViewById(R.id.btnSaveNewProduct);
        btnClearForm = findViewById(R.id.btnClearNewProductForm);

        etMacroFor.setText("100");
    }

    private void handleIntentExtras() {
        Intent intent = getIntent();
        if (intent != null) {
            returnToMeal = intent.getBooleanExtra(EXTRA_RETURN_TO_MEAL, false);
            String initialName = intent.getStringExtra(EXTRA_INITIAL_PRODUCT_NAME);
            if (initialName != null && !initialName.trim().isEmpty()) {
                etProductName.setText(initialName.trim());
                etProductName.setSelection(etProductName.getText().length());
            }
        }
    }

    private void setupListeners() {
        TextWatcher previewWatcher = new TextWatcher() {
            @Override public void beforeTextChanged(CharSequence s, int start, int count, int after) {}
            @Override public void onTextChanged(CharSequence s, int start, int before, int count) {
                updateMacroPreview();
            }
            @Override public void afterTextChanged(Editable s) {}
        };

        etPackageWeight.addTextChangedListener(previewWatcher);
        etMacroFor.addTextChangedListener(previewWatcher);
        etKcal.addTextChangedListener(previewWatcher);
        etProtein.addTextChangedListener(previewWatcher);
        etFat.addTextChangedListener(previewWatcher);
        etCarbs.addTextChangedListener(previewWatcher);

        btnSaveProduct.setOnClickListener(v -> validateAndSaveProduct());
        btnClearForm.setOnClickListener(v -> clearForm());
    }

    private void updateMacroPreview() {
        double macroFor = parseOptionalDouble(etMacroFor.getText().toString(), 100.0);
        double packageWeight = parseOptionalDouble(etPackageWeight.getText().toString(), 0.0);
        double kcal = parseOptionalDouble(etKcal.getText().toString(), 0.0);
        double protein = parseOptionalDouble(etProtein.getText().toString(), 0.0);
        double fat = parseOptionalDouble(etFat.getText().toString(), 0.0);
        double carbs = parseOptionalDouble(etCarbs.getText().toString(), 0.0);

        if (macroFor <= 0) {
            tvMacroPreview.setText("Reference weight (Nutrition per) must be greater than 0.");
            return;
        }

        double factor = 100.0 / macroFor;
        double kcal100 = round2(kcal * factor);
        double protein100 = round2(protein * factor);
        double fat100 = round2(fat * factor);
        double carbs100 = round2(carbs * factor);

        StringBuilder sb = new StringBuilder();
        if (Math.abs(macroFor - 100.0) > 0.001) {
            sb.append(String.format(Locale.getDefault(),
                    "Normalized & saved per 100g: %.1f kcal | P: %.1fg | F: %.1fg | C: %.1fg",
                    kcal100, protein100, fat100, carbs100));
        } else {
            sb.append(String.format(Locale.getDefault(),
                    "Saved per 100g: %.1f kcal | P: %.1fg | F: %.1fg | C: %.1fg",
                    kcal100, protein100, fat100, carbs100));
        }

        if (packageWeight > 0) {
            double packFactor = packageWeight / 100.0;
            sb.append(String.format(Locale.getDefault(),
                    "\nWhole package (%.0fg): %.1f kcal | P: %.1fg | F: %.1fg | C: %.1fg",
                    packageWeight,
                    kcal100 * packFactor,
                    protein100 * packFactor,
                    fat100 * packFactor,
                    carbs100 * packFactor));
        }

        tvMacroPreview.setText(sb.toString());
    }

    private void validateAndSaveProduct() {
        if (isSaving) return;

        String name = etProductName.getText().toString().trim();
        String brand = etProductBrand.getText().toString().trim();
        String comment = etComment.getText().toString().trim();

        if (name.isEmpty()) {
            etProductName.setError("Product name is required");
            etProductName.requestFocus();
            return;
        }

        Double packageWeight = parseNonNegativeDouble(etPackageWeight, 0.0, false);
        if (packageWeight == null) return;

        Double macroFor = parseNonNegativeDouble(etMacroFor, 100.0, false);
        if (macroFor == null) return;
        if (macroFor <= 0) {
            etMacroFor.setError("Must be greater than 0");
            etMacroFor.requestFocus();
            return;
        }

        Double kcal = parseNonNegativeDouble(etKcal, null, true);
        if (kcal == null) return;

        Double protein = parseNonNegativeDouble(etProtein, 0.0, false);
        if (protein == null) return;

        Double fat = parseNonNegativeDouble(etFat, 0.0, false);
        if (fat == null) return;

        Double carbs = parseNonNegativeDouble(etCarbs, 0.0, false);
        if (carbs == null) return;

        // Normalize to per 100g so GetProductData and DayData compute meals accurately
        double factor = 100.0 / macroFor;
        double kcalPer100 = round2(kcal * factor);
        double proteinPer100 = round2(protein * factor);
        double fatPer100 = round2(fat * factor);
        double carbsPer100 = round2(carbs * factor);
        double normalizedMacroFor = 100.0;

        setSavingState(true);

        // Check if a product with the exact same name already exists before inserting
        String checkQuery = QueryMaker.getProductByExactNameCaseInsensitive(name);
        GetFromSQLDatabase.runAzureQueryAIChat(checkQuery, new AzureDataCallback() {
            @Override
            public void onSuccess(ArrayList<RowInTable> resultTable) {
                runOnUiThread(() -> {
                    if (resultTable != null && !resultTable.isEmpty()) {
                        showDuplicateConfirmDialog(
                                resultTable, name, brand, packageWeight,
                                normalizedMacroFor, kcalPer100, proteinPer100,
                                fatPer100, carbsPer100, comment
                        );
                    } else {
                        insertProductToAzure(
                                name, brand, packageWeight, normalizedMacroFor,
                                kcalPer100, proteinPer100, fatPer100, carbsPer100, comment
                        );
                    }
                });
            }

            @Override
            public void onFailure(String errorMessage) {
                runOnUiThread(() -> {
                    setSavingState(false);
                    Toast.makeText(AddProductActivity.this,
                            "Connection error: " + errorMessage, Toast.LENGTH_LONG).show();
                });
            }
        });
    }

    private void showDuplicateConfirmDialog(
            ArrayList<RowInTable> existingRows,
            String name, String brand, double packageWeight, double macroFor,
            double kcal, double protein, double fat, double carbs, String comment) {

        StringBuilder msg = new StringBuilder("A product with this name already exists:\n\n");
        int limit = Math.min(existingRows.size(), 5);
        for (int i = 0; i < limit; i++) {
            RowInTable row = existingRows.get(i);
            String existingName = row.getValue("product_name");
            String existingBrand = row.getValue("brand_name");
            if (existingBrand == null || "null".equalsIgnoreCase(existingBrand)) {
                existingBrand = row.getValue("product_brand");
            }
            if (existingBrand == null || "null".equalsIgnoreCase(existingBrand) || existingBrand.trim().isEmpty()) {
                existingBrand = "No brand";
            }
            String existingKcal = row.getValue("product_kcal");
            msg.append("• ").append(existingName)
                    .append(" (").append(existingBrand).append(") - ")
                    .append(existingKcal != null ? existingKcal : "0").append(" kcal\n");
        }
        msg.append("\nDo you still want to add this product?");

        AlertDialog dialog = new AlertDialog.Builder(this)
                .setTitle("Product Already Exists")
                .setMessage(msg.toString())
                .setPositiveButton("Add Anyway", (d, which) -> insertProductToAzure(
                        name, brand, packageWeight, macroFor,
                        kcal, protein, fat, carbs, comment
                ))
                .setNegativeButton("Cancel", (d, which) -> setSavingState(false))
                .setOnCancelListener(d -> setSavingState(false))
                .create();
        dialog.show();
        ThemeHelper.styleAlertDialog(dialog);
    }

    private void insertProductToAzure(
            String name, String brand, double packageWeight, double macroFor,
            double kcal, double protein, double fat, double carbs, String comment) {

        String insertQuery = QueryMaker.insertProductToProductTable(
                name, brand, packageWeight, macroFor,
                kcal, protein, fat, carbs, comment
        );

        GetFromSQLDatabase.runAzureQueryAIChat(insertQuery, new AzureDataCallback() {
            @Override
            public void onSuccess(ArrayList<RowInTable> resultTable) {
                runOnUiThread(() -> {
                    setSavingState(false);
                    Toast.makeText(AddProductActivity.this,
                            "Product added to Azure SQL!", Toast.LENGTH_SHORT).show();

                    if (returnToMeal) {
                        Intent resultIntent = new Intent();
                        resultIntent.putExtra(EXTRA_ADDED_PRODUCT_NAME, name);
                        resultIntent.putExtra(EXTRA_ADDED_PRODUCT_BRAND, brand);
                        setResult(RESULT_OK, resultIntent);
                        finish();
                    } else {
                        clearForm();
                    }
                });
            }

            @Override
            public void onFailure(String errorMessage) {
                runOnUiThread(() -> {
                    setSavingState(false);
                    Toast.makeText(AddProductActivity.this,
                            "Failed to add product: " + errorMessage, Toast.LENGTH_LONG).show();
                });
            }
        });
    }

    private void clearForm() {
        etProductName.setText("");
        etProductBrand.setText("");
        etPackageWeight.setText("");
        etMacroFor.setText("100");
        etKcal.setText("");
        etProtein.setText("");
        etFat.setText("");
        etCarbs.setText("");
        etComment.setText("");
        etProductName.requestFocus();
        updateMacroPreview();
    }

    private void setSavingState(boolean saving) {
        isSaving = saving;
        btnSaveProduct.setEnabled(!saving);
        btnClearForm.setEnabled(!saving);
        progressBar.setVisibility(saving ? View.VISIBLE : View.GONE);
    }

    @Nullable
    private Double parseNonNegativeDouble(EditText editText, @Nullable Double defaultValue, boolean required) {
        String raw = editText.getText().toString().trim().replace(',', '.');
        if (raw.isEmpty()) {
            if (required || defaultValue == null) {
                editText.setError("Required");
                editText.requestFocus();
                return null;
            }
            return defaultValue;
        }
        try {
            double val = Double.parseDouble(raw);
            if (val < 0) {
                editText.setError("Cannot be negative");
                editText.requestFocus();
                return null;
            }
            return val;
        } catch (NumberFormatException e) {
            editText.setError("Invalid number");
            editText.requestFocus();
            return null;
        }
    }

    private double parseOptionalDouble(String rawText, double fallback) {
        if (rawText == null || rawText.trim().isEmpty()) return fallback;
        try {
            return Double.parseDouble(rawText.trim().replace(',', '.'));
        } catch (NumberFormatException e) {
            return fallback;
        }
    }

    private double round2(double value) {
        return Math.round(value * 100.0) / 100.0;
    }
}