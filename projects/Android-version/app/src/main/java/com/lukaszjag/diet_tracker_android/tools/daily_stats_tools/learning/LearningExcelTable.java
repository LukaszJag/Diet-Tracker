package com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.learning;

import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.StatsDurationParser;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.TimeStampInterval;

import org.json.JSONArray;
import org.json.JSONException;
import org.json.JSONObject;

import java.util.ArrayList;
import java.util.List;

public class LearningExcelTable {
    public static final String DEFAULT_TOP_BANNER = "Nauka - G\u0142\u00F3wne";
    public static final String DEFAULT_GENERAL_TOP_BANNER = "Statystyki";
    public static final String DEFAULT_GAMING_TOP_BANNER = "Granie";
    public static final String DEFAULT_READING_TOP_BANNER = "Czytanie ksi\u0105\u017Cek";
    public static final String DEFAULT_HOBBY_TOP_BANNER = "Hobby";
    public static final String DEFAULT_TOP_TOTAL_LABEL = "\u0141\u0105czny czas:";
    public static final String DEFAULT_TOP_TOTAL_TARGET = "3\"";
    public static final String DEFAULT_GAMING_TOTAL_TARGET = "4\"";
    public static final String DEFAULT_READING_TOTAL_TARGET = "20";
    public static final String DEFAULT_HOBBY_TOTAL_TARGET = "20'";
    public static final String DEFAULT_SUMA_LABEL = "Suma";
    public static final String DEFAULT_KOMENTARZ_LABEL = "Komentarz";

    public static final String DEFAULT_CZAS_NAUKI_LABEL = "Czas nauki:";
    public static final String DEFAULT_CZAS_HOBBY_LABEL = "Czas hobby:";
    public static final String DEFAULT_CZYTANIE_STRON_LABEL = "Ilo\u015B\u0107 przeczytanych stron:";
    public static final String DEFAULT_CZAS_GRANIA_LABEL = "Czas grania:";
    public static final String DEFAULT_NAUKA_GRANIE_LABEL = "Nauka - Granie:";
    public static final String DEFAULT_ROZNICA_LABEL = "R\u00F3\u017Cnica:";
    public static final String DEFAULT_NAUKA_SECTION_LABEL = "Nauka";

    private boolean generalStatsMode = false;
    private boolean gamingMode = false;
    private boolean readingMode = false;
    private boolean hobbyMode = false;

    private final List<LearningCategory> categories = new ArrayList<>();
    private String comment = "";

    private String topBannerText = DEFAULT_TOP_BANNER;
    private String topDateOverride = "";
    private String topTotalLabel = DEFAULT_TOP_TOTAL_LABEL;
    private String topTotalTarget = DEFAULT_TOP_TOTAL_TARGET;
    private String sumaLabel = DEFAULT_SUMA_LABEL;
    private String komentarzLabel = DEFAULT_KOMENTARZ_LABEL;

    private LearningMetric czasNaukiMetric = new LearningMetric(LearningMetric.MetricType.TIME, "");
    private LearningMetric czasHobbyMetric = new LearningMetric(LearningMetric.MetricType.TIME, "");
    private LearningMetric czytanieStronMetric = new LearningMetric(LearningMetric.MetricType.PAGES, "");
    private LearningMetric czasGraniaMetric = new LearningMetric(LearningMetric.MetricType.TIME, "");

    private String czasNaukiLabel = DEFAULT_CZAS_NAUKI_LABEL;
    private String czasHobbyLabel = DEFAULT_CZAS_HOBBY_LABEL;
    private String czytanieStronLabel = DEFAULT_CZYTANIE_STRON_LABEL;
    private String czasGraniaLabel = DEFAULT_CZAS_GRANIA_LABEL;
    private String naukaGranieLabel = DEFAULT_NAUKA_GRANIE_LABEL;
    private String roznicaLabel = DEFAULT_ROZNICA_LABEL;
    private String naukaSectionLabel = DEFAULT_NAUKA_SECTION_LABEL;

    public LearningExcelTable() {}

    public LearningExcelTable(List<LearningCategory> categories, String comment) {
        if (categories != null) {
            this.categories.addAll(categories);
        }
        this.comment = comment != null ? comment : "";
    }

    public boolean isGeneralStatsMode() { return generalStatsMode; }
    public void setGeneralStatsMode(boolean generalStatsMode) { this.generalStatsMode = generalStatsMode; }
    public boolean isGamingMode() { return gamingMode; }

    public void setGamingMode(boolean gamingMode) {
        this.gamingMode = gamingMode;
        if (gamingMode && (DEFAULT_TOP_BANNER.equals(topBannerText) || DEFAULT_GENERAL_TOP_BANNER.equals(topBannerText))) {
            this.topBannerText = DEFAULT_GAMING_TOP_BANNER;
        }
        if (gamingMode && DEFAULT_TOP_TOTAL_TARGET.equals(topTotalTarget)) {
            this.topTotalTarget = DEFAULT_GAMING_TOTAL_TARGET;
        }
    }

    public boolean isReadingMode() { return readingMode; }

    public void setReadingMode(boolean readingMode) {
        this.readingMode = readingMode;
        if (readingMode && (DEFAULT_TOP_BANNER.equals(topBannerText) || DEFAULT_GENERAL_TOP_BANNER.equals(topBannerText))) {
            this.topBannerText = DEFAULT_READING_TOP_BANNER;
        }
        if (readingMode && DEFAULT_TOP_TOTAL_LABEL.equals(topTotalLabel)) {
            this.topTotalLabel = "\u0141\u0105czna ilo\u015B\u0107 stron:";
        }
        if (readingMode && DEFAULT_TOP_TOTAL_TARGET.equals(topTotalTarget)) {
            this.topTotalTarget = DEFAULT_READING_TOTAL_TARGET;
        }
    }

    public boolean isHobbyMode() { return hobbyMode; }

    public void setHobbyMode(boolean hobbyMode) {
        this.hobbyMode = hobbyMode;
        if (hobbyMode && (DEFAULT_TOP_BANNER.equals(topBannerText) || DEFAULT_GENERAL_TOP_BANNER.equals(topBannerText))) {
            this.topBannerText = DEFAULT_HOBBY_TOP_BANNER;
        }
        if (hobbyMode && DEFAULT_TOP_TOTAL_TARGET.equals(topTotalTarget)) {
            this.topTotalTarget = DEFAULT_HOBBY_TOTAL_TARGET;
        }
    }

    public List<LearningCategory> getCategories() { return categories; }
    public String getComment() { return comment; }
    public void setComment(String comment) { this.comment = comment != null ? comment : ""; }

    public String getTopBannerText() {
        if (topBannerText != null && !topBannerText.trim().isEmpty()) return topBannerText;
        if (gamingMode) return DEFAULT_GAMING_TOP_BANNER;
        if (readingMode) return DEFAULT_READING_TOP_BANNER;
        if (hobbyMode) return DEFAULT_HOBBY_TOP_BANNER;
        return generalStatsMode ? DEFAULT_GENERAL_TOP_BANNER : DEFAULT_TOP_BANNER;
    }

    public void setTopBannerText(String topBannerText) {
        String fallback = gamingMode ? DEFAULT_GAMING_TOP_BANNER
                : (readingMode ? DEFAULT_READING_TOP_BANNER
                : (hobbyMode ? DEFAULT_HOBBY_TOP_BANNER
                : (generalStatsMode ? DEFAULT_GENERAL_TOP_BANNER : DEFAULT_TOP_BANNER)));
        this.topBannerText = (topBannerText != null && !topBannerText.trim().isEmpty()) ? topBannerText : fallback;
    }

    public String getTopDateOverride() { return topDateOverride != null ? topDateOverride : ""; }
    public void setTopDateOverride(String topDateOverride) { this.topDateOverride = topDateOverride != null ? topDateOverride.trim() : ""; }
    public String getTopTotalLabel() { return (topTotalLabel != null && !topTotalLabel.trim().isEmpty()) ? topTotalLabel : DEFAULT_TOP_TOTAL_LABEL; }
    public void setTopTotalLabel(String topTotalLabel) { this.topTotalLabel = (topTotalLabel != null && !topTotalLabel.trim().isEmpty()) ? topTotalLabel : DEFAULT_TOP_TOTAL_LABEL; }

    public String getTopTotalTarget() {
        if (topTotalTarget != null) return topTotalTarget;
        if (readingMode) return DEFAULT_READING_TOTAL_TARGET;
        if (hobbyMode) return DEFAULT_HOBBY_TOTAL_TARGET;
        return gamingMode ? DEFAULT_GAMING_TOTAL_TARGET : DEFAULT_TOP_TOTAL_TARGET;
    }

    public void setTopTotalTarget(String topTotalTarget) { this.topTotalTarget = topTotalTarget != null ? topTotalTarget.trim() : ""; }
    public String getSumaLabel() { return (sumaLabel != null && !sumaLabel.trim().isEmpty()) ? sumaLabel : DEFAULT_SUMA_LABEL; }
    public void setSumaLabel(String sumaLabel) { this.sumaLabel = (sumaLabel != null && !sumaLabel.trim().isEmpty()) ? sumaLabel : DEFAULT_SUMA_LABEL; }
    public String getKomentarzLabel() { return (komentarzLabel != null && !komentarzLabel.trim().isEmpty()) ? komentarzLabel : DEFAULT_KOMENTARZ_LABEL; }
    public void setKomentarzLabel(String komentarzLabel) { this.komentarzLabel = (komentarzLabel != null && !komentarzLabel.trim().isEmpty()) ? komentarzLabel : DEFAULT_KOMENTARZ_LABEL; }

    public LearningMetric getCzasNaukiMetric() { return czasNaukiMetric; }
    public LearningMetric getCzasHobbyMetric() { return czasHobbyMetric; }
    public LearningMetric getCzytanieStronMetric() { return czytanieStronMetric; }
    public LearningMetric getCzasGraniaMetric() { return czasGraniaMetric; }

    public String getCzasNaukiLabel() { return (czasNaukiLabel != null && !czasNaukiLabel.trim().isEmpty()) ? czasNaukiLabel : DEFAULT_CZAS_NAUKI_LABEL; }
    public void setCzasNaukiLabel(String s) { this.czasNaukiLabel = (s != null && !s.trim().isEmpty()) ? s : DEFAULT_CZAS_NAUKI_LABEL; }
    public String getCzasHobbyLabel() { return (czasHobbyLabel != null && !czasHobbyLabel.trim().isEmpty()) ? czasHobbyLabel : DEFAULT_CZAS_HOBBY_LABEL; }
    public void setCzasHobbyLabel(String s) { this.czasHobbyLabel = (s != null && !s.trim().isEmpty()) ? s : DEFAULT_CZAS_HOBBY_LABEL; }
    public String getCzytanieStronLabel() { return (czytanieStronLabel != null && !czytanieStronLabel.trim().isEmpty()) ? czytanieStronLabel : DEFAULT_CZYTANIE_STRON_LABEL; }
    public void setCzytanieStronLabel(String s) { this.czytanieStronLabel = (s != null && !s.trim().isEmpty()) ? s : DEFAULT_CZYTANIE_STRON_LABEL; }
    public String getCzasGraniaLabel() { return (czasGraniaLabel != null && !czasGraniaLabel.trim().isEmpty()) ? czasGraniaLabel : DEFAULT_CZAS_GRANIA_LABEL; }
    public void setCzasGraniaLabel(String s) { this.czasGraniaLabel = (s != null && !s.trim().isEmpty()) ? s : DEFAULT_CZAS_GRANIA_LABEL; }
    public String getNaukaGranieLabel() { return (naukaGranieLabel != null && !naukaGranieLabel.trim().isEmpty()) ? naukaGranieLabel : DEFAULT_NAUKA_GRANIE_LABEL; }
    public void setNaukaGranieLabel(String s) { this.naukaGranieLabel = (s != null && !s.trim().isEmpty()) ? s : DEFAULT_NAUKA_GRANIE_LABEL; }
    public String getRoznicaLabel() { return (roznicaLabel != null && !roznicaLabel.trim().isEmpty()) ? roznicaLabel : DEFAULT_ROZNICA_LABEL; }
    public void setRoznicaLabel(String s) { this.roznicaLabel = (s != null && !s.trim().isEmpty()) ? s : DEFAULT_ROZNICA_LABEL; }
    public String getNaukaSectionLabel() { return (naukaSectionLabel != null && !naukaSectionLabel.trim().isEmpty()) ? naukaSectionLabel : DEFAULT_NAUKA_SECTION_LABEL; }
    public void setNaukaSectionLabel(String s) { this.naukaSectionLabel = (s != null && !s.trim().isEmpty()) ? s : DEFAULT_NAUKA_SECTION_LABEL; }

    public int getTotalMinutes() {
        int sum = 0;
        for (LearningCategory cat : categories) sum += cat.getTotalMinutes();
        return sum;
    }

    public int getTotalTimeStampMinutes() {
        int sum = 0;
        for (LearningCategory cat : categories) {
            for (LearningSubcategory sub : cat.getSubcategories()) {
                for (LearningActivityRow row : sub.getActivities()) {
                    for (LearningMetric m : row.getMetrics()) {
                        sum += m.getTimeStampTotalMinutes();
                    }
                }
            }
        }
        return sum;
    }

    public int getTotalSubcategoryCount() {
        int count = 0;
        for (LearningCategory cat : categories) count += cat.getSubcategories().size();
        return count;
    }

    public List<Integer> getDisplayTimeChunks() {
        List<Integer> chunks = new ArrayList<>();
        List<LearningSubcategory> nonEmptySubs = new ArrayList<>();
        for (LearningCategory cat : categories) {
            if (generalStatsMode && cat.getNumber() <= 0) continue;
            for (LearningSubcategory sub : cat.getSubcategories()) {
                if (sub.getTotalMinutes() > 0) nonEmptySubs.add(sub);
            }
        }
        if (nonEmptySubs.size() == 1) {
            LearningSubcategory only = nonEmptySubs.get(0);
            for (LearningActivityRow act : only.getActivities()) {
                for (LearningMetric m : act.getMetrics()) {
                    if (m.getType() == LearningMetric.MetricType.TIME) {
                        if (!m.getEntries().isEmpty() || !m.getTimeStamps().isEmpty()) {
                            for (int v : m.getEntries()) if (v > 0) chunks.add(v);
                            for (TimeStampInterval ts : m.getTimeStamps()) {
                                if (ts.getDurationMinutes() > 0) chunks.add(ts.getDurationMinutes());
                            }
                        } else if (m.getLoggedMinutes() > 0) {
                            chunks.add(m.getLoggedMinutes());
                        }
                    } else if (!m.getTimeStamps().isEmpty()) {
                        for (TimeStampInterval ts : m.getTimeStamps()) {
                            if (ts.getDurationMinutes() > 0) chunks.add(ts.getDurationMinutes());
                        }
                    }
                }
            }
        } else {
            for (LearningSubcategory sub : nonEmptySubs) chunks.add(sub.getTotalMinutes());
        }
        return chunks;
    }

    public String getFormattedTimeExpression() {
        List<Integer> chunks = getDisplayTimeChunks();
        if (chunks.isEmpty()) return "";
        if (chunks.size() == 1) return StatsDurationParser.formatMinutes(chunks.get(0));
        StringBuilder sb = new StringBuilder();
        int sum = 0;
        for (int i = 0; i < chunks.size(); i++) {
            int v = chunks.get(i);
            sum += v;
            if (i > 0) sb.append(" + ");
            sb.append(StatsDurationParser.formatMinutes(v));
        }
        sb.append(" = ").append(StatsDurationParser.formatMinutes(sum));
        return sb.toString();
    }

    public List<Integer> getDisplayPageChunks() {
        List<Integer> chunks = new ArrayList<>();
        for (LearningCategory cat : categories) {
            if (generalStatsMode && cat.getNumber() <= 0) continue;
            for (LearningSubcategory sub : cat.getSubcategories()) {
                for (LearningActivityRow act : sub.getActivities()) {
                    for (LearningMetric m : act.getMetrics()) {
                        if (m.getType() == LearningMetric.MetricType.PAGES) {
                            if (!m.getEntries().isEmpty()) {
                                for (int v : m.getEntries()) if (v > 0) chunks.add(v);
                            } else if (m.getLoggedPages() > 0) {
                                chunks.add(m.getLoggedPages());
                            }
                        }
                    }
                }
            }
        }
        return chunks;
    }

    public String getFormattedPagesExpression() {
        List<Integer> chunks = getDisplayPageChunks();
        if (chunks.isEmpty()) return "";
        if (chunks.size() == 1) return String.valueOf(chunks.get(0));
        int sum = chunks.get(0);
        StringBuilder sb = new StringBuilder(String.valueOf(sum));
        for (int i = 1; i < chunks.size(); i++) {
            int v = chunks.get(i);
            sum += v;
            sb.append(" + ").append(v).append(" = ").append(sum);
        }
        return sb.toString();
    }

    public int getNaukaSubcategoriesMinutes() {
        int sum = 0;
        for (LearningCategory cat : categories) {
            if (!generalStatsMode || cat.getNumber() > 0) sum += cat.getTotalMinutes();
        }
        return sum;
    }

    public int getEffectiveNaukaMinutes() {
        if (czasNaukiMetric != null && czasNaukiMetric.hasLoggedData()) return czasNaukiMetric.getLoggedMinutes();
        return getNaukaSubcategoriesMinutes();
    }

    public int getEffectiveHobbyMinutes() {
        if (czasHobbyMetric != null && czasHobbyMetric.hasLoggedData()) return czasHobbyMetric.getLoggedMinutes();
        for (LearningCategory cat : categories) {
            if (cat.getNumber() == 0 && cat.getSubcategories().size() >= 2) {
                return cat.getSubcategories().get(1).getTotalMinutes();
            }
        }
        return 0;
    }

    public int getEffectiveReadingPages() {
        if (czytanieStronMetric != null && czytanieStronMetric.hasLoggedData()) return czytanieStronMetric.getLoggedPages();
        for (LearningCategory cat : categories) {
            if (cat.getNumber() == 0 && !cat.getSubcategories().isEmpty()) {
                return cat.getSubcategories().get(0).getTotalPages();
            }
        }
        return 0;
    }

    public int getEffectiveGamingMinutes() {
        return czasGraniaMetric != null ? czasGraniaMetric.getLoggedMinutes() : 0;
    }

    public int getNaukaMinusGranieMinutes() {
        return getEffectiveNaukaMinutes() - getEffectiveGamingMinutes();
    }

    public int getOgolneCheckedCount() {
        int count = 0;
        for (LearningCategory cat : categories) {
            if (cat.getNumber() == 0) {
                for (LearningSubcategory sub : cat.getSubcategories()) if (sub.isChecked()) count++;
            }
        }
        return count;
    }

    public int getOgolneTotalCount() {
        int count = 0;
        for (LearningCategory cat : categories) {
            if (cat.getNumber() == 0) count += cat.getSubcategories().size();
        }
        return count;
    }

    public int getNaukaCheckedCount() {
        int count = 0;
        for (LearningCategory cat : categories) {
            if (cat.getNumber() > 0) {
                for (LearningSubcategory sub : cat.getSubcategories()) if (sub.isChecked()) count++;
            }
        }
        return count;
    }

    public int getNaukaTotalCount() {
        int count = 0;
        for (LearningCategory cat : categories) {
            if (cat.getNumber() > 0) count += cat.getSubcategories().size();
        }
        return count;
    }

    public int getTotalPages() {
        int sum = 0;
        for (LearningCategory cat : categories) sum += cat.getTotalPages();
        return sum;
    }

    public int getLoggedMetricCount() {
        int count = 0;
        if (generalStatsMode) {
            if (czasNaukiMetric.hasLoggedData()) count++;
            if (czasHobbyMetric.hasLoggedData()) count++;
            if (czytanieStronMetric.hasLoggedData()) count++;
            if (czasGraniaMetric.hasLoggedData()) count++;
        }
        for (LearningCategory cat : categories) {
            for (LearningSubcategory sub : cat.getSubcategories()) {
                for (LearningActivityRow row : sub.getActivities()) {
                    for (LearningMetric m : row.getMetrics()) if (m.hasLoggedData()) count++;
                }
            }
        }
        return count;
    }

    public LearningExcelTable copyBlank() {
        List<LearningCategory> copied = new ArrayList<>();
        for (LearningCategory cat : categories) copied.add(cat.copyBlank());
        LearningExcelTable t = new LearningExcelTable(copied, "");
        t.setGeneralStatsMode(generalStatsMode);
        t.setGamingMode(gamingMode);
        t.setReadingMode(readingMode);
        t.setHobbyMode(hobbyMode);
        t.setTopBannerText(topBannerText);
        t.setTopDateOverride("");
        t.setTopTotalLabel(topTotalLabel);
        t.setTopTotalTarget(topTotalTarget);
        t.setSumaLabel(sumaLabel);
        t.setKomentarzLabel(komentarzLabel);

        t.czasNaukiMetric = czasNaukiMetric.copyBlank();
        t.czasHobbyMetric = czasHobbyMetric.copyBlank();
        t.czytanieStronMetric = czytanieStronMetric.copyBlank();
        t.czasGraniaMetric = czasGraniaMetric.copyBlank();
        t.setCzasNaukiLabel(czasNaukiLabel);
        t.setCzasHobbyLabel(czasHobbyLabel);
        t.setCzytanieStronLabel(czytanieStronLabel);
        t.setCzasGraniaLabel(czasGraniaLabel);
        t.setNaukaGranieLabel(naukaGranieLabel);
        t.setRoznicaLabel(roznicaLabel);
        t.setNaukaSectionLabel(naukaSectionLabel);
        return t;
    }

    public LearningExcelTable copyWithData() {
        List<LearningCategory> copied = new ArrayList<>();
        for (LearningCategory cat : categories) copied.add(cat.copyWithData());
        LearningExcelTable t = new LearningExcelTable(copied, comment);
        t.setGeneralStatsMode(generalStatsMode);
        t.setGamingMode(gamingMode);
        t.setReadingMode(readingMode);
        t.setHobbyMode(hobbyMode);
        t.setTopBannerText(topBannerText);
        t.setTopDateOverride(topDateOverride);
        t.setTopTotalLabel(topTotalLabel);
        t.setTopTotalTarget(topTotalTarget);
        t.setSumaLabel(sumaLabel);
        t.setKomentarzLabel(komentarzLabel);

        t.czasNaukiMetric = czasNaukiMetric.copyWithData();
        t.czasHobbyMetric = czasHobbyMetric.copyWithData();
        t.czytanieStronMetric = czytanieStronMetric.copyWithData();
        t.czasGraniaMetric = czasGraniaMetric.copyWithData();
        t.setCzasNaukiLabel(czasNaukiLabel);
        t.setCzasHobbyLabel(czasHobbyLabel);
        t.setCzytanieStronLabel(czytanieStronLabel);
        t.setCzasGraniaLabel(czasGraniaLabel);
        t.setNaukaGranieLabel(naukaGranieLabel);
        t.setRoznicaLabel(roznicaLabel);
        t.setNaukaSectionLabel(naukaSectionLabel);
        return t;
    }

    public JSONObject toJsonObject() {
        JSONObject obj = new JSONObject();
        try {
            obj.put("generalStatsMode", generalStatsMode);
            obj.put("gamingMode", gamingMode);
            obj.put("readingMode", readingMode);
            obj.put("hobbyMode", hobbyMode);
            obj.put("comment", comment);
            obj.put("topBannerText", getTopBannerText());
            obj.put("topDateOverride", getTopDateOverride());
            obj.put("topTotalLabel", getTopTotalLabel());
            obj.put("topTotalTarget", getTopTotalTarget());
            obj.put("sumaLabel", getSumaLabel());
            obj.put("komentarzLabel", getKomentarzLabel());

            if (generalStatsMode) {
                obj.put("czasNaukiMetric", czasNaukiMetric.toJsonObject());
                obj.put("czasHobbyMetric", czasHobbyMetric.toJsonObject());
                obj.put("czytanieStronMetric", czytanieStronMetric.toJsonObject());
                obj.put("czasGraniaMetric", czasGraniaMetric.toJsonObject());
                obj.put("czasNaukiLabel", getCzasNaukiLabel());
                obj.put("czasHobbyLabel", getCzasHobbyLabel());
                obj.put("czytanieStronLabel", getCzytanieStronLabel());
                obj.put("czasGraniaLabel", getCzasGraniaLabel());
                obj.put("naukaGranieLabel", getNaukaGranieLabel());
                obj.put("roznicaLabel", getRoznicaLabel());
                obj.put("naukaSectionLabel", getNaukaSectionLabel());
            }

            JSONArray arr = new JSONArray();
            for (LearningCategory cat : categories) arr.put(cat.toJsonObject());
            obj.put("categories", arr);
        } catch (JSONException ignored) {}
        return obj;
    }

    public static LearningExcelTable fromJsonObject(JSONObject obj) {
        if (obj == null) return null;
        String comment = obj.optString("comment", "");
        List<LearningCategory> list = new ArrayList<>();
        JSONArray arr = obj.optJSONArray("categories");
        if (arr != null) {
            for (int i = 0; i < arr.length(); i++) {
                LearningCategory cat = LearningCategory.fromJsonObject(arr.optJSONObject(i));
                if (cat != null) list.add(cat);
            }
        }
        LearningExcelTable table = new LearningExcelTable(list, comment);
        table.setGeneralStatsMode(obj.optBoolean("generalStatsMode", false));
        table.setGamingMode(obj.optBoolean("gamingMode", false));
        table.setReadingMode(obj.optBoolean("readingMode", false));
        table.setHobbyMode(obj.optBoolean("hobbyMode", false));

        if (obj.has("topBannerText") && !obj.isNull("topBannerText")) {
            String banner = obj.optString("topBannerText", table.getTopBannerText());
            banner = banner.replaceAll("-{4,}", "").replaceAll("\\s{2,}", " ").trim();
            table.setTopBannerText(banner);
        }
        if (obj.has("topDateOverride") && !obj.isNull("topDateOverride")) {
            String dateOv = obj.optString("topDateOverride", "");
            dateOv = dateOv.replaceAll("-{4,}", "").trim();
            table.setTopDateOverride(dateOv);
        }
        if (obj.has("topTotalLabel") && !obj.isNull("topTotalLabel")) table.setTopTotalLabel(obj.optString("topTotalLabel", DEFAULT_TOP_TOTAL_LABEL));
        if (obj.has("topTotalTarget") && !obj.isNull("topTotalTarget")) table.setTopTotalTarget(obj.optString("topTotalTarget", table.getTopTotalTarget()));
        if (obj.has("sumaLabel") && !obj.isNull("sumaLabel")) table.setSumaLabel(obj.optString("sumaLabel", DEFAULT_SUMA_LABEL));
        if (obj.has("komentarzLabel") && !obj.isNull("komentarzLabel")) table.setKomentarzLabel(obj.optString("komentarzLabel", DEFAULT_KOMENTARZ_LABEL));

        if (obj.has("czasNaukiMetric") && !obj.isNull("czasNaukiMetric")) {
            LearningMetric m = LearningMetric.fromJsonObject(obj.optJSONObject("czasNaukiMetric"));
            if (m != null) table.czasNaukiMetric = m;
        }
        if (obj.has("czasHobbyMetric") && !obj.isNull("czasHobbyMetric")) {
            LearningMetric m = LearningMetric.fromJsonObject(obj.optJSONObject("czasHobbyMetric"));
            if (m != null) table.czasHobbyMetric = m;
        }
        if (obj.has("czytanieStronMetric") && !obj.isNull("czytanieStronMetric")) {
            LearningMetric m = LearningMetric.fromJsonObject(obj.optJSONObject("czytanieStronMetric"));
            if (m != null) table.czytanieStronMetric = m;
        }
        if (obj.has("czasGraniaMetric") && !obj.isNull("czasGraniaMetric")) {
            LearningMetric m = LearningMetric.fromJsonObject(obj.optJSONObject("czasGraniaMetric"));
            if (m != null) table.czasGraniaMetric = m;
        }

        if (obj.has("czasNaukiLabel") && !obj.isNull("czasNaukiLabel")) table.setCzasNaukiLabel(obj.optString("czasNaukiLabel"));
        if (obj.has("czasHobbyLabel") && !obj.isNull("czasHobbyLabel")) table.setCzasHobbyLabel(obj.optString("czasHobbyLabel"));
        if (obj.has("czytanieStronLabel") && !obj.isNull("czytanieStronLabel")) table.setCzytanieStronLabel(obj.optString("czytanieStronLabel"));
        if (obj.has("czasGraniaLabel") && !obj.isNull("czasGraniaLabel")) table.setCzasGraniaLabel(obj.optString("czasGraniaLabel"));
        if (obj.has("naukaGranieLabel") && !obj.isNull("naukaGranieLabel")) table.setNaukaGranieLabel(obj.optString("naukaGranieLabel"));
        if (obj.has("roznicaLabel") && !obj.isNull("roznicaLabel")) table.setRoznicaLabel(obj.optString("roznicaLabel"));
        if (obj.has("naukaSectionLabel") && !obj.isNull("naukaSectionLabel")) table.setNaukaSectionLabel(obj.optString("naukaSectionLabel"));
        return table;
    }
}