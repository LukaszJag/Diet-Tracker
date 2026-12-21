package com.lukaszjag.diet_tracker_android.tools.daily_stats_tools;

import java.util.List;
import java.util.Locale;
import java.util.regex.Matcher;
import java.util.regex.Pattern;

public class StatsDurationParser {

    private static final Pattern DURATION_TOKEN_PATTERN =
            Pattern.compile("([+-])?\\s*(?:(\\d+)\\s*\"(?:\\s*(\\d+)\\s*')?|(\\d+)\\s*')");
    private static final Pattern PLAIN_INT_PATTERN = Pattern.compile("(\\d+)");

    public static int parseDurationMinutes(String rawLine) {
        if (rawLine == null || rawLine.trim().isEmpty()) return 0;

        String cleaned = stripLeadingArrow(rawLine);

        int eqIdx = cleaned.lastIndexOf('=');
        if (eqIdx >= 0 && eqIdx + 1 < cleaned.length()) {
            String rhs = cleaned.substring(eqIdx + 1).trim();
            if (!rhs.isEmpty()) {
                cleaned = rhs;
            }
        }

        boolean hasTimeUnit = cleaned.contains("'") || cleaned.contains("\"");
        if (!hasTimeUnit) {
            return 0;
        }

        int slashIdx = cleaned.indexOf('/');
        String targetPart = cleaned;
        String denomPart = "";
        if (slashIdx >= 0) {
            targetPart = cleaned.substring(0, slashIdx).trim();
            denomPart = cleaned.substring(slashIdx + 1).trim();
            if (targetPart.isEmpty()) {
                return 0;
            }
            if (!(denomPart.contains("'") || denomPart.contains("\""))
                    && !(targetPart.contains("'") || targetPart.contains("\""))) {
                return 0;
            }
        }

        String[] parts = targetPart.split("\\+");
        int totalMinutes = 0;
        boolean parsedAny = false;

        for (String part : parts) {
            String p = part.trim();
            if (p.isEmpty()) continue;

            Matcher m = DURATION_TOKEN_PATTERN.matcher(p);
            if (m.find()) {
                int sign = "-".equals(m.group(1)) ? -1 : 1;
                int hours = 0;
                int mins = 0;
                if (m.group(2) != null) {
                    hours = safeInt(m.group(2));
                    if (m.group(3) != null) {
                        mins = safeInt(m.group(3));
                    }
                } else if (m.group(4) != null) {
                    mins = safeInt(m.group(4));
                }
                totalMinutes += sign * (hours * 60 + mins);
                parsedAny = true;
            } else if (slashIdx >= 0 && (denomPart.contains("'") || denomPart.contains("\""))) {
                Matcher plain = PLAIN_INT_PATTERN.matcher(p);
                if (plain.find()) {
                    int val = safeInt(plain.group(1));
                    totalMinutes += denomPart.contains("\"") && !denomPart.contains("'") ? val * 60 : val;
                    parsedAny = true;
                }
            }
        }

        return parsedAny ? totalMinutes : 0;
    }

    public static int parsePagesNumerator(String rawLine) {
        if (rawLine == null || rawLine.trim().isEmpty()) return 0;
        String cleaned = stripLeadingArrow(rawLine);
        if (cleaned.contains("'") || cleaned.contains("\"")) {
            return 0;
        }
        int eqIdx = cleaned.lastIndexOf('=');
        if (eqIdx >= 0 && eqIdx + 1 < cleaned.length()) {
            cleaned = cleaned.substring(eqIdx + 1).trim();
        }
        int slashIdx = cleaned.indexOf('/');
        String target = (slashIdx >= 0) ? cleaned.substring(0, slashIdx).trim() : cleaned.trim();
        if (target.isEmpty()) return 0;

        String[] parts = target.split("\\+");
        int sum = 0;
        for (String p : parts) {
            Matcher m = PLAIN_INT_PATTERN.matcher(p.trim());
            if (m.find()) {
                sum += safeInt(m.group(1));
            }
        }
        return sum;
    }

    public static String formatMinutes(int totalMinutes) {
        if (totalMinutes == 0) return "0'";
        String sign = totalMinutes < 0 ? "-" : "";
        int abs = Math.abs(totalMinutes);
        int hours = abs / 60;
        int mins = abs % 60;
        if (hours > 0 && mins > 0) {
            return String.format(Locale.US, "%s%d\"%d'", sign, hours, mins);
        } else if (hours > 0) {
            return String.format(Locale.US, "%s%d\"", sign, hours);
        } else {
            return String.format(Locale.US, "%s%d'", sign, mins);
        }
    }

    public static String formatSignedMinutes(int diffMinutes) {
        if (diffMinutes > 0) {
            return "+" + formatMinutes(diffMinutes);
        }
        return formatMinutes(diffMinutes);
    }

    public static int extractSectionTotalMinutes(DailyStatSection section, List<DailyStatItem> items) {
        if (items == null || items.isEmpty()) return 0;

        for (DailyStatItem item : items) {
            String text = item.getText();
            if (text != null && text.trim().startsWith("Łączny czas:")) {
                String[] lines = text.split("\n");
                for (int i = 1; i < lines.length; i++) {
                    int mins = parseDurationMinutes(lines[i]);
                    if (mins > 0) return mins;
                }
            }
        }

        return sumItemsMinutes(section, items);
    }

    public static int sumItemsMinutes(DailyStatSection section, List<DailyStatItem> items) {
        if (items == null) return 0;
        int total = 0;
        for (DailyStatItem item : items) {
            if (item.isSummaryOrHeaderBlock()) continue;
            total += extractItemMinutes(section, item.getText());
        }
        return total;
    }

    public static int extractItemMinutes(DailyStatSection section, String text) {
        if (text == null || text.trim().isEmpty()) return 0;
        String[] lines = text.split("\n");

        if (section == DailyStatSection.LEARNING) {
            int summaryStart = -1;
            for (int i = 0; i < lines.length; i++) {
                String t = lines[i].trim();
                if (t.contains("Ogólnie:") || t.contains("Łączny czas:") || t.contains("Łączne czas:")) {
                    summaryStart = i;
                }
            }
            if (summaryStart >= 0) {
                int sum = 0;
                for (int i = summaryStart + 1; i < lines.length; i++) {
                    sum += parseDurationMinutes(lines[i]);
                }
                if (sum > 0) return sum;
            }
        }

        int sum = 0;
        for (String line : lines) {
            String t = line.trim();
            if (t.startsWith("->") || t.startsWith("-->") || t.startsWith("- ->")) {
                sum += parseDurationMinutes(t);
            }
        }
        return sum;
    }

    public static int extractReadingTotalPages(List<DailyStatItem> items) {
        if (items == null || items.isEmpty()) return 0;

        for (DailyStatItem item : items) {
            String text = item.getText();
            if (text != null && text.trim().startsWith("Łączna ilość stron:")) {
                String[] lines = text.split("\n");
                for (int i = 1; i < lines.length; i++) {
                    int pages = parsePagesNumerator(lines[i]);
                    if (pages > 0) return pages;
                }
            }
        }

        return sumReadingBooksPages(items);
    }

    public static int sumReadingBooksPages(List<DailyStatItem> items) {
        if (items == null) return 0;
        int total = 0;
        for (DailyStatItem item : items) {
            if (item.isSummaryOrHeaderBlock()) continue;
            String[] lines = item.getText().split("\n");
            for (String line : lines) {
                String t = line.trim();
                if (t.startsWith("->") || t.startsWith("-->") || t.startsWith("- ->")) {
                    total += parsePagesNumerator(t);
                }
            }
        }
        return total;
    }

    private static String stripLeadingArrow(String raw) {
        String s = raw.trim();
        s = s.replaceFirst("^-{1,2}\\s*->\\s*", "");
        s = s.replaceFirst("^-->\\s*", "");
        s = s.replaceFirst("^->\\s*", "");
        return s.trim();
    }

    private static int safeInt(String val) {
        try {
            return Integer.parseInt(val.trim());
        } catch (Exception e) {
            return 0;
        }
    }
}