package com.lukaszjag.diet_tracker_android.tools.daily_stats_tools;

import java.util.ArrayList;
import java.util.List;

public class ColorNoteParser {

    public static List<DailyStatItem> parse(String rawText) {
        List<DailyStatItem> items = new ArrayList<>();
        if (rawText == null || rawText.trim().isEmpty()) {
            return items;
        }

        String normalized = rawText.replace("\r\n", "\n").replace("\r", "\n");
        String[] lines = normalized.split("\n", -1);

        StringBuilder currentBlock = null;
        boolean currentChecked = false;

        for (String line : lines) {
            if (line.startsWith("--- START OF FILE") || line.startsWith("--- END OF FILE")) {
                continue;
            }

            boolean startsUnchecked = line.startsWith("[ ] ");
            boolean startsChecked = line.startsWith("[V] ") || line.startsWith("[v] ")
                    || line.startsWith("[X] ") || line.startsWith("[x] ");

            if (startsUnchecked || startsChecked) {
                if (currentBlock != null) {
                    items.add(new DailyStatItem(trimTrailingNewlines(currentBlock.toString()), currentChecked));
                }
                currentChecked = startsChecked;
                currentBlock = new StringBuilder(line.substring(4));
            } else if (currentBlock != null) {
                currentBlock.append("\n").append(line);
            } else if (!line.trim().isEmpty()) {
                currentChecked = false;
                currentBlock = new StringBuilder(line);
            }
        }

        if (currentBlock != null) {
            items.add(new DailyStatItem(trimTrailingNewlines(currentBlock.toString()), currentChecked));
        }

        return items;
    }

    public static String export(List<DailyStatItem> items) {
        StringBuilder sb = new StringBuilder();
        if (items == null) return "";
        for (int i = 0; i < items.size(); i++) {
            DailyStatItem item = items.get(i);
            sb.append(item.isChecked() ? "[V] " : "[ ] ").append(item.getText());
            if (i < items.size() - 1) {
                sb.append("\n");
            }
        }
        return sb.toString();
    }

    private static String trimTrailingNewlines(String input) {
        int end = input.length();
        while (end > 0 && input.charAt(end - 1) == '\n') {
            end--;
        }
        return input.substring(0, end);
    }
}