package com.lukaszjag.diet_tracker_android.gui.settings;

import android.content.Intent;
import android.os.Bundle;
import android.widget.Button;

import androidx.annotation.Nullable;
import androidx.appcompat.app.AppCompatActivity;

import com.lukaszjag.diet_tracker_android.R;
import com.lukaszjag.diet_tracker_android.tools.theme.ThemeHelper;
import com.lukaszjag.diet_tracker_android.tools.widget.WidgetColorSettingsActivity;

public class SettingsActivity extends AppCompatActivity {

    @Override
    protected void onCreate(@Nullable Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
        setContentView(R.layout.activity_settings);

        Button btnAllColorsSettings = findViewById(R.id.btnAllColorsSettings);
        Button btnTimerColorsSettings = findViewById(R.id.btnTimerColorsSettings);
        Button btnNotesSettings = findViewById(R.id.btnNotesSettings);
        Button btnNotesUrgencySettings = findViewById(R.id.btnNotesUrgencySettings);
        Button btnNotesUiSettings = findViewById(R.id.btnNotesUiSettings);
        Button btnOpenAppSettings = findViewById(R.id.btnOpenAppSettings);
        Button btnOpenWidgetSettings = findViewById(R.id.btnOpenWidgetSettings);

        btnAllColorsSettings.setOnClickListener(v ->
                startActivity(new Intent(SettingsActivity.this, AllColorsSettingsActivity.class)));

        if (btnTimerColorsSettings != null) {
            btnTimerColorsSettings.setOnClickListener(v ->
                    startActivity(new Intent(SettingsActivity.this, TimerSettingsActivity.class)));
        }

        btnNotesSettings.setOnClickListener(v ->
                startActivity(new Intent(SettingsActivity.this, NotesSettingsActivity.class)));

        if (btnNotesUrgencySettings != null) {
            btnNotesUrgencySettings.setOnClickListener(v ->
                    startActivity(new Intent(SettingsActivity.this, NotesUrgencySettingsActivity.class)));
        }

        btnNotesUiSettings.setOnClickListener(v ->
                startActivity(new Intent(SettingsActivity.this, NotesUiSettingsActivity.class)));

        btnOpenAppSettings.setOnClickListener(v ->
                startActivity(new Intent(SettingsActivity.this, AppSettingsActivity.class)));

        btnOpenWidgetSettings.setOnClickListener(v ->
                startActivity(new Intent(SettingsActivity.this, WidgetColorSettingsActivity.class)));
    }

    @Override
    protected void onResume() {
        super.onResume();
        ThemeHelper.applySettingsScreenTheme(this);
    }
}