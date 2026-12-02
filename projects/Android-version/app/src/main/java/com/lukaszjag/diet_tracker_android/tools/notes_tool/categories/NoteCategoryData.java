package com.lukaszjag.diet_tracker_android.tools.notes_tool.categories;

import java.util.ArrayList;
import java.util.Arrays;
import java.util.Collections;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Locale;
import java.util.Map;

public class NoteCategoryData {
    public static final Map<String, List<String>> CATEGORY_MAP = new LinkedHashMap<>();

    static {
        CATEGORY_MAP.put("Java ecosystem", Arrays.asList(
                "Java", "Spring", "JUNIT", "Android", "Java – Web Scraping", "Java Diet Tracker"
        ));
        CATEGORY_MAP.put("Frontend", Arrays.asList(
                "HTML, CSS", "JavaScript"
        ));
        CATEGORY_MAP.put("Cloud and Infrastructure", Arrays.asList(
                "Linux", "PowerShell", "Network", "Cloud", "Windows Server",
                "Windows", "Containers", "SCCM - System Center Configuration Manager (MECM - Microsoft Endpoint Configuration Manager)"
        ));
        CATEGORY_MAP.put("GameDev", Arrays.asList(
                "UE5"
        ));
        CATEGORY_MAP.put("Computer Science", Arrays.asList(
                "Algorytmy", "General IT Knowledge"
        ));
        CATEGORY_MAP.put("Soft Skills", Arrays.asList(
                "Szukanie pracy", "Japoński", "Angielski"
        ));
        CATEGORY_MAP.put("Versatile Frameworks", Arrays.asList(
                "Python", ".NET (C#)"
        ));
        CATEGORY_MAP.put("WSB", Arrays.asList(
                "WSB"
        ));
        CATEGORY_MAP.put("Certs", Arrays.asList(
                "CompTIA A+", "CompTIA Network+", "CompTIA Linux+"
        ));
        CATEGORY_MAP.put("Backend", Arrays.asList(
                "x"
        ));
        CATEGORY_MAP.put("Microsoft Office", Arrays.asList(
                "Microsoft Office"
        ));
        CATEGORY_MAP.put("Low-Level Languages", Arrays.asList(
                "C", "C++"
        ));
        CATEGORY_MAP.put("Dev Tools", Arrays.asList(
                "Git", "Jira", "Postman", "IDE"
        ));
        CATEGORY_MAP.put("AI & Machine Learning", Arrays.asList(
                "AI Assistants", "Machine Learning Basics"
        ));
        CATEGORY_MAP.put("UWR", Collections.emptyList());
        CATEGORY_MAP.put("Data and Business Intelligence", Arrays.asList(
                "Power BI", "SQL"
        ));
    }

    public static List<String> getMainCategories() {
        return new ArrayList<>(CATEGORY_MAP.keySet());
    }

    public static List<String> getSubcategories(String mainCategory) {
        if (mainCategory == null || !CATEGORY_MAP.containsKey(mainCategory)) {
            return Collections.emptyList();
        }
        return CATEGORY_MAP.get(mainCategory);
    }

    /**
     * Returns 0..15 for known categories matching the 1..16 learning order,
     * -1 for empty/null/no category, or CATEGORY_MAP.size() for unknown non-empty categories.
     */
    public static int getMainCategoryOrder(String mainCategory) {
        if (isEmptyOrNull(mainCategory)) {
            return -1;
        }
        String trimmed = mainCategory.trim();
        int index = 0;
        for (String key : CATEGORY_MAP.keySet()) {
            if (key.equalsIgnoreCase(trimmed)) {
                return index;
            }
            index++;
        }

        String normalizedInput = normalizeCategoryName(trimmed);
        index = 0;
        for (String key : CATEGORY_MAP.keySet()) {
            if (normalizeCategoryName(key).equals(normalizedInput)) {
                return index;
            }
            index++;
        }

        return CATEGORY_MAP.size();
    }

    /**
     * Returns 0..N for known subcategories within the given main category,
     * -1 for empty/none, or subcategories.size() for unknown non-empty subcategories.
     */
    public static int getSubcategoryOrder(String mainCategory, String subcategory) {
        if (isEmptyOrNull(subcategory) || "none".equalsIgnoreCase(subcategory.trim())) {
            return -1;
        }
        String canonicalMain = findCanonicalMainCategory(mainCategory);
        if (canonicalMain == null) {
            return Integer.MAX_VALUE;
        }

        List<String> subcategories = CATEGORY_MAP.get(canonicalMain);
        if (subcategories == null || subcategories.isEmpty()) {
            return 0;
        }

        String trimmedSub = subcategory.trim();
        for (int i = 0; i < subcategories.size(); i++) {
            if (subcategories.get(i).equalsIgnoreCase(trimmedSub)) {
                return i;
            }
        }

        String normalizedSub = normalizeCategoryName(trimmedSub);
        for (int i = 0; i < subcategories.size(); i++) {
            if (normalizeCategoryName(subcategories.get(i)).equals(normalizedSub)) {
                return i;
            }
        }

        return subcategories.size();
    }

    private static String findCanonicalMainCategory(String mainCategory) {
        if (isEmptyOrNull(mainCategory)) {
            return null;
        }
        String trimmed = mainCategory.trim();
        for (String key : CATEGORY_MAP.keySet()) {
            if (key.equalsIgnoreCase(trimmed)) {
                return key;
            }
        }
        String normalizedInput = normalizeCategoryName(trimmed);
        for (String key : CATEGORY_MAP.keySet()) {
            if (normalizeCategoryName(key).equals(normalizedInput)) {
                return key;
            }
        }
        return null;
    }

    private static boolean isEmptyOrNull(String value) {
        if (value == null) return true;
        String trimmed = value.trim();
        return trimmed.isEmpty() || "null".equalsIgnoreCase(trimmed) || "-".equals(trimmed);
    }

    private static String normalizeCategoryName(String value) {
        return value.trim()
                .replace('\u2013', '-')
                .replace('\u2014', '-')
                .replaceAll("\\s+", "")
                .toLowerCase(Locale.ROOT);
    }
}