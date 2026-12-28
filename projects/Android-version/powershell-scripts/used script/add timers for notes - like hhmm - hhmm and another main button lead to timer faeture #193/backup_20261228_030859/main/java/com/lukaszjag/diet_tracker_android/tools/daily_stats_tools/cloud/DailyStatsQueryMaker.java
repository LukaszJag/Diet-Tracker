package com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.cloud;

import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.DailyStatSection;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.learning.LearningCategory;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.learning.LearningExcelTable;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.learning.LearningSubcategory;

import java.util.List;

public class DailyStatsQueryMaker {

    public static class ItemLogRow {
        public final String categoryName;
        public final String itemNumber;
        public final String itemName;
        public final String activityName;
        public final String metricType;
        public final int loggedValue;
        public final String loggedExpression;
        public final boolean checked;

        public ItemLogRow(String categoryName, String itemNumber, String itemName,
                          String activityName, String metricType, int loggedValue,
                          String loggedExpression, boolean checked) {
            this.categoryName = categoryName != null ? categoryName : "";
            this.itemNumber = itemNumber != null ? itemNumber : "";
            this.itemName = itemName != null ? itemName : "";
            this.activityName = activityName != null ? activityName : "";
            this.metricType = metricType != null ? metricType : "TIME";
            this.loggedValue = loggedValue;
            this.loggedExpression = loggedExpression != null ? loggedExpression : "";
            this.checked = checked;
        }
    }

    public static String escapeSql(String input) {
        return input == null ? "" : input.replace("'", "''");
    }

    public static String toSqlNVarChar(String input, int maxLen) {
        if (input == null) return "N''";
        String trimmed = (maxLen > 0 && input.length() > maxLen) ? input.substring(0, maxLen) : input;
        return "N'" + escapeSql(trimmed) + "'";
    }

    public static String getDaySectionsQuery(String sqlDate) {
        return "SELECT CONVERT(VARCHAR(10), [day_date], 23) AS [day_date], "
                + "[section_id], [payload_json], "
                + "CAST([client_updated_ms] AS NVARCHAR(30)) AS [client_updated_ms] "
                + "FROM [diet_tracker_schema].[daily_stats_days] "
                + "WHERE [day_date] = '" + escapeSql(sqlDate) + "'";
    }

    public static String getAllTemplatesQuery() {
        return "SELECT [section_id], [payload_json], "
                + "CAST([client_updated_ms] AS NVARCHAR(30)) AS [client_updated_ms] "
                + "FROM [diet_tracker_schema].[daily_stats_templates]";
    }

    public static String upsertTemplateQuery(DailyStatSection section, String payloadJson, long clientUpdatedMs) {
        String sqlSec = toSqlNVarChar(section.getId(), 50);
        String sqlJson = "N'" + escapeSql(payloadJson) + "'";

        return "SET NOCOUNT ON; "
                + "MERGE [diet_tracker_schema].[daily_stats_templates] AS target "
                + "USING (SELECT " + sqlSec + " AS [section_id], " + sqlJson + " AS [payload_json], "
                + clientUpdatedMs + " AS [client_updated_ms]) AS src "
                + "ON target.[section_id] = src.[section_id] "
                + "WHEN MATCHED THEN UPDATE SET "
                + "[payload_json] = src.[payload_json], "
                + "[client_updated_ms] = src.[client_updated_ms], "
                + "[updated_at] = SYSUTCDATETIME() "
                + "WHEN NOT MATCHED THEN INSERT ([section_id], [payload_json], [client_updated_ms]) "
                + "VALUES (src.[section_id], src.[payload_json], src.[client_updated_ms]); "
                + "SELECT 1 AS success;";
    }

    public static String upsertDayAndLogsQuery(
            String sqlDate,
            DailyStatSection section,
            LearningExcelTable table,
            List<ItemLogRow> itemLogs,
            long clientUpdatedMs) {

        int totalMinutes = 0;
        int totalPages = 0;
        int hobbyMinutes = 0;
        int gamingMinutes = 0;
        int diffMinutes = 0;
        int checkedCount = 0;
        int totalCount = 0;

        if (section == DailyStatSection.GENERAL_STATS) {
            totalMinutes = table.getEffectiveNaukaMinutes();
            totalPages = table.getEffectiveReadingPages();
            hobbyMinutes = table.getEffectiveHobbyMinutes();
            gamingMinutes = table.getEffectiveGamingMinutes();
            diffMinutes = table.getNaukaMinusGranieMinutes();
            checkedCount = table.getOgolneCheckedCount() + table.getNaukaCheckedCount();
            totalCount = table.getOgolneTotalCount() + table.getNaukaTotalCount();
        } else {
            totalMinutes = table.getTotalMinutes();
            totalPages = table.getTotalPages();
            if (section == DailyStatSection.HOBBY) hobbyMinutes = totalMinutes;
            if (section == DailyStatSection.GAMING) gamingMinutes = totalMinutes;
            for (LearningCategory cat : table.getCategories()) {
                for (LearningSubcategory sub : cat.getSubcategories()) {
                    totalCount++;
                    if (sub.isChecked()) checkedCount++;
                }
            }
        }

        String safeDate = "'" + escapeSql(sqlDate) + "'";
        String sqlSec = toSqlNVarChar(section.getId(), 50);
        String commentText = table.getComment() != null ? table.getComment().trim() : "";
        String sqlComment = commentText.isEmpty() ? "NULL" : "N'" + escapeSql(commentText) + "'";
        String sqlPayload = "N'" + escapeSql(table.toJsonObject().toString()) + "'";

        StringBuilder sb = new StringBuilder();
        sb.append("SET NOCOUNT ON; BEGIN TRANSACTION; ");

        sb.append("MERGE [diet_tracker_schema].[daily_stats_days] AS target ")
          .append("USING (SELECT CAST(").append(safeDate).append(" AS DATE) AS [day_date], ")
          .append(sqlSec).append(" AS [section_id]) AS src ")
          .append("ON target.[day_date] = src.[day_date] AND target.[section_id] = src.[section_id] ")
          .append("WHEN MATCHED THEN UPDATE SET ")
          .append("[total_minutes] = ").append(totalMinutes).append(", ")
          .append("[total_pages] = ").append(totalPages).append(", ")
          .append("[hobby_minutes] = ").append(hobbyMinutes).append(", ")
          .append("[gaming_minutes] = ").append(gamingMinutes).append(", ")
          .append("[diff_minutes] = ").append(diffMinutes).append(", ")
          .append("[checked_count] = ").append(checkedCount).append(", ")
          .append("[total_count] = ").append(totalCount).append(", ")
          .append("[comment_text] = ").append(sqlComment).append(", ")
          .append("[payload_json] = ").append(sqlPayload).append(", ")
          .append("[client_updated_ms] = ").append(clientUpdatedMs).append(", ")
          .append("[updated_at] = SYSUTCDATETIME() ")
          .append("WHEN NOT MATCHED THEN INSERT ")
          .append("([day_date], [section_id], [total_minutes], [total_pages], [hobby_minutes], ")
          .append("[gaming_minutes], [diff_minutes], [checked_count], [total_count], [comment_text], ")
          .append("[payload_json], [client_updated_ms]) VALUES (")
          .append("src.[day_date], src.[section_id], ")
          .append(totalMinutes).append(", ").append(totalPages).append(", ").append(hobbyMinutes).append(", ")
          .append(gamingMinutes).append(", ").append(diffMinutes).append(", ").append(checkedCount).append(", ")
          .append(totalCount).append(", ").append(sqlComment).append(", ").append(sqlPayload).append(", ")
          .append(clientUpdatedMs).append("); ");

        sb.append("DELETE FROM [diet_tracker_schema].[daily_stats_item_logs] ")
          .append("WHERE [day_date] = CAST(").append(safeDate).append(" AS DATE) ")
          .append("AND [section_id] = ").append(sqlSec).append("; ");

        if (itemLogs != null && !itemLogs.isEmpty()) {
            int batchSize = 200;
            for (int start = 0; start < itemLogs.size(); start += batchSize) {
                int end = Math.min(start + batchSize, itemLogs.size());
                sb.append("INSERT INTO [diet_tracker_schema].[daily_stats_item_logs] ")
                  .append("([day_date], [section_id], [category_name], [item_number], [item_name], ")
                  .append("[activity_name], [metric_type], [logged_value], [logged_expression], [is_checked]) VALUES ");
                for (int i = start; i < end; i++) {
                    ItemLogRow row = itemLogs.get(i);
                    if (i > start) sb.append(", ");
                    sb.append("(")
                      .append("CAST(").append(safeDate).append(" AS DATE), ")
                      .append(sqlSec).append(", ")
                      .append(toSqlNVarChar(row.categoryName, 200)).append(", ")
                      .append(toSqlNVarChar(row.itemNumber, 20)).append(", ")
                      .append(toSqlNVarChar(row.itemName, 300)).append(", ")
                      .append(toSqlNVarChar(row.activityName, 300)).append(", ")
                      .append(toSqlNVarChar(row.metricType, 20)).append(", ")
                      .append(row.loggedValue).append(", ")
                      .append(toSqlNVarChar(row.loggedExpression, 200)).append(", ")
                      .append(row.checked ? 1 : 0)
                      .append(")");
                }
                sb.append("; ");
            }
        }

        sb.append("COMMIT TRANSACTION; SELECT 1 AS success;");
        return sb.toString();
    }
}