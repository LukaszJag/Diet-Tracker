package com.lukaszjag.diet_tracker_android.tools.daily_stats_tools;

public enum DailyStatSection {
    GENERAL_STATS("general_stats", "General stats"),
    LEARNING("learning", "Learning"),
    READING_BOOKS("reading_books", "Reading books"),
    HOBBY("hobby", "Hobby"),
    GAMING("gaming", "Gaming");

    private final String id;
    private final String displayName;

    DailyStatSection(String id, String displayName) {
        this.id = id;
        this.displayName = displayName;
    }

    public String getId() {
        return id;
    }

    public String getDisplayName() {
        return displayName;
    }

    public static DailyStatSection fromId(String id) {
        for (DailyStatSection s : values()) {
            if (s.id.equals(id)) {
                return s;
            }
        }
        return GENERAL_STATS;
    }
}