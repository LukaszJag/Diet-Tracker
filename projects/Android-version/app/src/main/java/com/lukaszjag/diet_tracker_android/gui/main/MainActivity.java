package com.lukaszjag.diet_tracker_android.gui.main;

import android.content.Intent;
import android.os.Bundle;
import android.view.Menu;
import android.view.MenuItem;
import android.widget.Button;

import androidx.appcompat.app.AppCompatActivity;

import com.lukaszjag.diet_tracker_android.R;
import com.lukaszjag.diet_tracker_android.gui.diet.GetProductData;
import com.lukaszjag.diet_tracker_android.gui.diet.day_data_view.DayData;
import com.lukaszjag.diet_tracker_android.gui.notes.Notes;
import com.lukaszjag.diet_tracker_android.gui.notes.NotesHistory;
import com.lukaszjag.diet_tracker_android.gui.settings.AppSettingsActivity;
import com.lukaszjag.diet_tracker_android.tools.settings.AppSettings;
import com.lukaszjag.diet_tracker_android.tools.theme.ThemeHelper;
import com.lukaszjag.diet_tracker_android.tools.widget.WidgetColorSettingsActivity;
import com.lukaszjag.diet_tracker_android.gui.settings.SettingsActivity;
import com.lukaszjag.diet_tracker_android.gui.diet.AddProductActivity;
public class MainActivity extends AppCompatActivity {

    // Diet
    private Button addMealButton;
    private Button addProductButton;
    private Button getDayDataButton;

    // Notes
    private Button noteTasksButton;
    private Button notesHistoryButton;

    // Settings
    private Button widgetSettingsButton;
    private Button appSettingsButton;
    private Button settingsButton;


    @Override
    protected void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
        setContentView(R.layout.main_window);

        setupUIComponents();
        addListeners();

        AppSettings.syncFromAzure(this, success -> runOnUiThread(() -> {
            if (success) {
                ThemeHelper.applyButtonTheme(MainActivity.this);
            }
        }));
    }

    @Override
    protected void onResume() {
        super.onResume();
        // Dynamically applies the chosen button theme color
        ThemeHelper.applyButtonTheme(this);
    }

    private void setupUIComponents() {
        // Diet
        addMealButton = findViewById(R.id.addMealButton);
        addProductButton = findViewById(R.id.addProductButton);
        getDayDataButton = findViewById(R.id.getDayDataButton);

        // Notes
        noteTasksButton = findViewById(R.id.noteTaskButtonButton);
        notesHistoryButton = findViewById(R.id.notesHistoryButton);

        // Settings
        widgetSettingsButton = findViewById(R.id.widgetSettingsButton);
        appSettingsButton = findViewById(R.id.appSettingsButton);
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

        addProductButton.setOnClickListener(v -> {
            Intent intent = new Intent(MainActivity.this, AddProductActivity.class);
            startActivity(intent);
        });

        // Settings
        if (widgetSettingsButton != null) {
            widgetSettingsButton.setOnClickListener(v -> {
                Intent intent = new Intent(MainActivity.this, WidgetColorSettingsActivity.class);
                startActivity(intent);
            });
        }

        if (appSettingsButton != null) {
            appSettingsButton.setOnClickListener(v -> {
                Intent intent = new Intent(MainActivity.this, AppSettingsActivity.class);
                startActivity(intent);
            });
        }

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
            startActivity(new Intent(MainActivity.this, AppSettingsActivity.class));
            return true;
        }
        return super.onOptionsItemSelected(item);
    }
}