package com.lukaszjag.diet_tracker_android.tools.notes_tool;

import android.graphics.Color;

import java.util.ArrayList;
import java.util.List;

public class NoteUrgencyOption {

    private String label;
    private int priorityWeight;
    private String colorHex;
    private boolean isDefault;

    public NoteUrgencyOption(String label, int priorityWeight, String colorHex, boolean isDefault) {
        this.label = label != null ? label.trim() : "";
        this.priorityWeight = priorityWeight;
        this.colorHex = sanitizeColorHex(colorHex);
        this.isDefault = isDefault;
    }

    public String getLabel() {
        return label;
    }

    public void setLabel(String label) {
        this.label = label != null ? label.trim() : "";
    }

    public int getPriorityWeight() {
        return priorityWeight;
    }

    public void setPriorityWeight(int priorityWeight) {
        this.priorityWeight = priorityWeight;
    }

    public String getColorHex() {
        return colorHex;
    }

    public void setColorHex(String colorHex) {
        this.colorHex = sanitizeColorHex(colorHex);
    }

    public boolean isDefault() {
        return isDefault;
    }

    public void setDefault(boolean aDefault) {
        isDefault = aDefault;
    }

    public boolean hasCustomColor() {
        return colorHex != null && !colorHex.trim().isEmpty();
    }

    public int parseColorOrFallback(int fallbackColor) {
        if (!hasCustomColor()) {
            return fallbackColor;
        }
        try {
            return Color.parseColor(colorHex.trim());
        } catch (Exception e) {
            return fallbackColor;
        }
    }

    public NoteUrgencyOption copy() {
        return new NoteUrgencyOption(label, priorityWeight, colorHex, isDefault);
    }

    public String toSettingValue() {
        return priorityWeight + "|" + sanitizeColorHex(colorHex) + "|" + (isDefault ? "1" : "0") + "|" + (label != null ? label : "");
    }

    public static NoteUrgencyOption fromSettingValue(String rawValue) {
        if (rawValue == null || rawValue.trim().isEmpty()) {
            return null;
        }
        String[] parts = rawValue.split("\\|", 4);
        if (parts.length < 4) {
            return null;
        }
        int weight = 0;
        try {
            weight = Integer.parseInt(parts[0].trim());
        } catch (NumberFormatException ignored) {}

        String hex = sanitizeColorHex(parts[1]);
        boolean def = "1".equals(parts[2].trim()) || "true".equalsIgnoreCase(parts[2].trim());
        String lbl = parts[3] != null ? parts[3].trim() : "";
        if (lbl.isEmpty()) {
            return null;
        }
        return new NoteUrgencyOption(lbl, weight, hex, def);
    }

    private static String sanitizeColorHex(String rawHex) {
        if (rawHex == null) return "";
        String trimmed = rawHex.trim();
        if (trimmed.isEmpty()) return "";
        if (!trimmed.startsWith("#")) {
            trimmed = "#" + trimmed;
        }
        if (trimmed.length() == 7 || trimmed.length() == 9) {
            return trimmed.toUpperCase();
        }
        return "";
    }

    public static List<NoteUrgencyOption> getDefaultOptions() {
        List<NoteUrgencyOption> list = new ArrayList<>();
        list.add(new NoteUrgencyOption("ASAP", 60, "", false));
        list.add(new NoteUrgencyOption("Day task", 50, "", false));
        list.add(new NoteUrgencyOption("Week to done", 40, "", false));
        list.add(new NoteUrgencyOption("To end of month", 30, "", false));
        list.add(new NoteUrgencyOption("Optional", 20, "", false));
        list.add(new NoteUrgencyOption("no urgent scale", 0, "", true));
        return list;
    }
}