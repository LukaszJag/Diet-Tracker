package com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.cloud;

import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.DailyStatSection;
import com.lukaszjag.diet_tracker_android.tools.daily_stats_tools.timer.TimerSession;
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
        public final String itemComment;

        public ItemLogRow(String categoryName, String itemNumber, String itemName,
                          String activityName, String metricType, int loggedValue,
                          String loggedExpression, boolean checked) {
            this(categoryName, itemNumber, itemName, activityName, metricType,
                    loggedValue, loggedExpression, checked, "");
        }

        public ItemLogRow(String categoryName, String itemNumber, String itemName,
                          String activityName, String metricType, int loggedValue,
                          String loggedExpression, boolean checked, String itemComment) {
            this.categoryName = categoryName != null ? categoryName : "";
            this.itemNumber = itemNumber != null ? itemNumber : "";
            this.itemName = itemName != null ? itemName : "";
            this.activityName = activityName != null ? activityName : "";
            this.metricType = metricType != null ? metricType : "TIME";
            this.loggedValue = loggedValue;
            this.loggedExpression = loggedExpression != null ? loggedExpression : "";
            this.checked = checked;
            this.itemComment = itemComment != null ? itemComment.trim() : "";
        }
    }

    public static class TimeStampLogRow {
        public final String intervalId;
        public final String categoryName;
        public final String itemNumber;
        public final String itemName;
        public final String activityName;
        public final String metricId;
        public final String startTime;
        public final String endTime;
        public final int durationMinutes;

        public TimeStampLogRow(String intervalId, String categoryName, String itemNumber,
                               String itemName, String activityName, String metricId,
                               String startTime, String endTime, int durationMinutes) {
            this.intervalId = intervalId != null ? intervalId : "";
            this.categoryName = categoryName != null ? categoryName : "";
            this.itemNumber = itemNumber != null ? itemNumber : "";
            this.itemName = itemName != null ? itemName : "";
            this.activityName = activityName != null ? activityName : "";
            this.metricId = metricId != null ? metricId : "";
            this.startTime = startTime != null ? startTime : "00:00";
            this.endTime = endTime != null ? endTime : "00:00";
            this.durationMinutes = durationMinutes;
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
        return upsertDayAndLogsQuery(sqlDate, section, table, itemLogs, null, clientUpdatedMs);
    }

    public static String upsertDayAndLogsQuery(
            String sqlDate,
            DailyStatSection section,
            LearningExcelTable table,
            List<ItemLogRow> itemLogs,
            List<TimeStampLogRow> timeStampLogs,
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
                  .append("[activity_name], [metric_type], [logged_value], [logged_expression], [is_checked], [comment_text]) VALUES ");
                for (int i = start; i < end; i++) {
                    ItemLogRow row = itemLogs.get(i);
                    if (i > start) sb.append(", ");
                    String sqlItemComment = (row.itemComment == null || row.itemComment.trim().isEmpty())
                            ? "NULL" : "N'" + escapeSql(row.itemComment.trim()) + "'";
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
                      .append(row.checked ? 1 : 0).append(", ")
                      .append(sqlItemComment)
                      .append(")");
                }
                sb.append("; ");
            }
        }

        StringBuilder tsDynSql = new StringBuilder();
        tsDynSql.append("DELETE FROM [diet_tracker_schema].[daily_stats_timestamps] ")
                .append("WHERE [day_date] = CAST(").append(safeDate).append(" AS DATE) ")
                .append("AND [section_id] = ").append(sqlSec).append("; ");

        if (timeStampLogs != null && !timeStampLogs.isEmpty()) {
            int batchSize = 150;
            for (int start = 0; start < timeStampLogs.size(); start += batchSize) {
                int end = Math.min(start + batchSize, timeStampLogs.size());
                tsDynSql.append("INSERT INTO [diet_tracker_schema].[daily_stats_timestamps] ")
                        .append("([interval_id], [day_date], [section_id], [category_name], [item_number], ")
                        .append("[item_name], [activity_name], [metric_id], [start_time], [end_time], [duration_minutes]) VALUES ");
                for (int i = start; i < end; i++) {
                    TimeStampLogRow r = timeStampLogs.get(i);
                    if (i > start) tsDynSql.append(", ");
                    tsDynSql.append("(")
                            .append(toSqlNVarChar(r.intervalId, 64)).append(", ")
                            .append("CAST(").append(safeDate).append(" AS DATE), ")
                            .append(sqlSec).append(", ")
                            .append(toSqlNVarChar(r.categoryName, 200)).append(", ")
                            .append(toSqlNVarChar(r.itemNumber, 20)).append(", ")
                            .append(toSqlNVarChar(r.itemName, 300)).append(", ")
                            .append(toSqlNVarChar(r.activityName, 300)).append(", ")
                            .append(toSqlNVarChar(r.metricId, 64)).append(", ")
                            .append("'").append(escapeSql(r.startTime)).append("', ")
                            .append("'").append(escapeSql(r.endTime)).append("', ")
                            .append(r.durationMinutes)
                            .append(")");
                }
                tsDynSql.append("; ");
            }
        }

        sb.append("IF OBJECT_ID(N'[diet_tracker_schema].[daily_stats_timestamps]', N'U') IS NOT NULL ")
          .append("BEGIN EXEC sp_executesql N'").append(escapeSql(tsDynSql.toString())).append("'; END; ");

        sb.append("COMMIT TRANSACTION; SELECT 1 AS success;");
        return sb.toString();
    }

    public static String ensureDailyStatsItemCommentSchemaQuery() {
        return "SET NOCOUNT ON; BEGIN TRY "
                + "IF OBJECT_ID(N'[diet_tracker_schema].[daily_stats_item_logs]', N'U') IS NOT NULL "
                + "AND NOT EXISTS ("
                + "SELECT 1 FROM INFORMATION_SCHEMA.COLUMNS "
                + "WHERE TABLE_SCHEMA = 'diet_tracker_schema' "
                + "AND TABLE_NAME = 'daily_stats_item_logs' "
                + "AND COLUMN_NAME = 'comment_text'"
                + ") BEGIN "
                + "EXEC sp_executesql N'ALTER TABLE [diet_tracker_schema].[daily_stats_item_logs] ADD [comment_text] NVARCHAR(MAX) NULL;'; "
                + "END; "
                + "IF OBJECT_ID(N'[diet_tracker_schema].[daily_stats_timers]', N'U') IS NOT NULL "
                + "AND NOT EXISTS ("
                + "SELECT 1 FROM INFORMATION_SCHEMA.COLUMNS "
                + "WHERE TABLE_SCHEMA = 'diet_tracker_schema' "
                + "AND TABLE_NAME = 'daily_stats_timers' "
                + "AND COLUMN_NAME = 'comment_text'"
                + ") BEGIN "
                + "EXEC sp_executesql N'ALTER TABLE [diet_tracker_schema].[daily_stats_timers] ADD [comment_text] NVARCHAR(MAX) NULL;'; "
                + "END; "
                + "END TRY BEGIN CATCH END CATCH; SELECT 1 AS success;";
    }

    public static String ensureTimersAndTimestampsSchemaQuery() {
        return "SET NOCOUNT ON; BEGIN TRY "
                + "IF OBJECT_ID(N'[diet_tracker_schema].[daily_stats_timestamps]', N'U') IS NULL BEGIN "
                + "CREATE TABLE [diet_tracker_schema].[daily_stats_timestamps] ("
                + "[id] BIGINT IDENTITY(1,1) NOT NULL PRIMARY KEY, "
                + "[interval_id] NVARCHAR(64) NOT NULL, "
                + "[day_date] DATE NOT NULL, "
                + "[section_id] NVARCHAR(50) NOT NULL, "
                + "[category_name] NVARCHAR(200) NULL, "
                + "[item_number] NVARCHAR(20) NULL, "
                + "[item_name] NVARCHAR(300) NOT NULL, "
                + "[activity_name] NVARCHAR(300) NULL, "
                + "[metric_id] NVARCHAR(64) NULL, "
                + "[start_time] CHAR(5) NOT NULL, "
                + "[end_time] CHAR(5) NOT NULL, "
                + "[duration_minutes] INT NOT NULL, "
                + "[created_at] DATETIME2 NOT NULL DEFAULT SYSUTCDATETIME()); "
                + "EXEC sp_executesql N'CREATE INDEX [IX_daily_stats_timestamps_day_section] ON [diet_tracker_schema].[daily_stats_timestamps] ([day_date], [section_id]);'; "
                + "END; "
                + "IF OBJECT_ID(N'[diet_tracker_schema].[daily_stats_timers]', N'U') IS NULL BEGIN "
                + "CREATE TABLE [diet_tracker_schema].[daily_stats_timers] ("
                + "[timer_id] NVARCHAR(64) NOT NULL PRIMARY KEY, "
                + "[section_id] NVARCHAR(50) NOT NULL, "
                + "[day_date] DATE NOT NULL, "
                + "[title] NVARCHAR(300) NOT NULL, "
                + "[category_name] NVARCHAR(200) NULL, "
                + "[item_number] NVARCHAR(20) NULL, "
                + "[item_name] NVARCHAR(300) NULL, "
                + "[activity_name] NVARCHAR(300) NULL, "
                + "[metric_id] NVARCHAR(64) NULL, "
                + "[is_countdown] BIT NOT NULL DEFAULT 0, "
                + "[target_seconds] INT NOT NULL DEFAULT 0, "
                + "[initial_start_ms] BIGINT NOT NULL DEFAULT 0, "
                + "[current_segment_start_ms] BIGINT NOT NULL DEFAULT 0, "
                + "[is_running] BIT NOT NULL DEFAULT 0, "
                + "[segments_json] NVARCHAR(MAX) NULL, "
                + "[comment_text] NVARCHAR(MAX) NULL, "
                + "[client_updated_ms] BIGINT NOT NULL DEFAULT 0, "
                + "[updated_at] DATETIME2 NOT NULL DEFAULT SYSUTCDATETIME()); "
                + "END; "
                + "IF OBJECT_ID(N'[diet_tracker_schema].[daily_stats_timers]', N'U') IS NOT NULL "
                + "AND NOT EXISTS ("
                + "SELECT 1 FROM INFORMATION_SCHEMA.COLUMNS "
                + "WHERE TABLE_SCHEMA = 'diet_tracker_schema' "
                + "AND TABLE_NAME = 'daily_stats_timers' "
                + "AND COLUMN_NAME = 'comment_text'"
                + ") BEGIN "
                + "EXEC sp_executesql N'ALTER TABLE [diet_tracker_schema].[daily_stats_timers] ADD [comment_text] NVARCHAR(MAX) NULL;'; "
                + "END; "
                + "IF OBJECT_ID(N'[diet_tracker_schema].[daily_stats_item_logs]', N'U') IS NOT NULL "
                + "AND NOT EXISTS ("
                + "SELECT 1 FROM INFORMATION_SCHEMA.COLUMNS "
                + "WHERE TABLE_SCHEMA = 'diet_tracker_schema' "
                + "AND TABLE_NAME = 'daily_stats_item_logs' "
                + "AND COLUMN_NAME = 'comment_text'"
                + ") BEGIN "
                + "EXEC sp_executesql N'ALTER TABLE [diet_tracker_schema].[daily_stats_item_logs] ADD [comment_text] NVARCHAR(MAX) NULL;'; "
                + "END; "
                + "END TRY BEGIN CATCH END CATCH; SELECT 1 AS success;";
    }

    public static String getAllActiveTimersQuery() {
        return "IF OBJECT_ID(N'[diet_tracker_schema].[daily_stats_timers]', N'U') IS NOT NULL "
                + "BEGIN "
                + "IF COL_LENGTH(N'diet_tracker_schema.daily_stats_timers', N'comment_text') IS NULL "
                + "EXEC sp_executesql N'ALTER TABLE [diet_tracker_schema].[daily_stats_timers] ADD [comment_text] NVARCHAR(MAX) NULL;'; "
                + "EXEC sp_executesql N'SELECT [timer_id], [section_id], "
                + "CONVERT(VARCHAR(10), [day_date], 23) AS [day_date], "
                + "[title], [category_name], [item_number], [item_name], [activity_name], [metric_id], "
                + "CAST([is_countdown] AS INT) AS [is_countdown], [target_seconds], "
                + "CAST([initial_start_ms] AS NVARCHAR(30)) AS [initial_start_ms], "
                + "CAST([current_segment_start_ms] AS NVARCHAR(30)) AS [current_segment_start_ms], "
                + "CAST([is_running] AS INT) AS [is_running], "
                + "[segments_json], [comment_text], "
                + "CAST([client_updated_ms] AS NVARCHAR(30)) AS [client_updated_ms] "
                + "FROM [diet_tracker_schema].[daily_stats_timers];'; END";
    }

    public static String upsertTimerQuery(TimerSession s) {
        if (s == null) return "SELECT 1 AS success;";
        long targetSecs = Math.max(0L, s.getTargetDurationMillis() / 1000L);
        String commentText = s.getComment() != null ? s.getComment().trim() : "";
        String sqlComment = commentText.isEmpty() ? "NULL" : "N'" + escapeSql(commentText) + "'";

        String innerSql = "MERGE [diet_tracker_schema].[daily_stats_timers] AS target "
                + "USING (SELECT " + toSqlNVarChar(s.getId(), 64) + " AS [timer_id]) AS src "
                + "ON target.[timer_id] = src.[timer_id] "
                + "WHEN MATCHED THEN UPDATE SET "
                + "[section_id] = " + toSqlNVarChar(s.getSection().getId(), 50) + ", "
                + "[day_date] = CAST('" + escapeSql(s.getSqlDate()) + "' AS DATE), "
                + "[title] = " + toSqlNVarChar(s.getTitle(), 300) + ", "
                + "[category_name] = " + toSqlNVarChar(s.getCategoryName(), 200) + ", "
                + "[item_number] = " + toSqlNVarChar(s.getSubcategoryNumber(), 20) + ", "
                + "[item_name] = " + toSqlNVarChar(s.getSubcategoryName(), 300) + ", "
                + "[activity_name] = " + toSqlNVarChar(s.getActivityName(), 300) + ", "
                + "[metric_id] = " + toSqlNVarChar(s.getMetricId(), 64) + ", "
                + "[is_countdown] = " + (s.isCountDownMode() ? 1 : 0) + ", "
                + "[target_seconds] = " + targetSecs + ", "
                + "[initial_start_ms] = " + s.getInitialStartEpochMs() + ", "
                + "[current_segment_start_ms] = " + s.getCurrentSegmentStartEpochMs() + ", "
                + "[is_running] = " + (s.isRunning() ? 1 : 0) + ", "
                + "[segments_json] = N'" + escapeSql(s.segmentsToJsonString()) + "', "
                + "[comment_text] = " + sqlComment + ", "
                + "[client_updated_ms] = " + s.getLastUpdatedMs() + ", "
                + "[updated_at] = SYSUTCDATETIME() "
                + "WHEN NOT MATCHED THEN INSERT ("
                + "[timer_id], [section_id], [day_date], [title], [category_name], [item_number], "
                + "[item_name], [activity_name], [metric_id], [is_countdown], [target_seconds], "
                + "[initial_start_ms], [current_segment_start_ms], [is_running], [segments_json], [comment_text], [client_updated_ms]"
                + ") VALUES ("
                + toSqlNVarChar(s.getId(), 64) + ", "
                + toSqlNVarChar(s.getSection().getId(), 50) + ", "
                + "CAST('" + escapeSql(s.getSqlDate()) + "' AS DATE), "
                + toSqlNVarChar(s.getTitle(), 300) + ", "
                + toSqlNVarChar(s.getCategoryName(), 200) + ", "
                + toSqlNVarChar(s.getSubcategoryNumber(), 20) + ", "
                + toSqlNVarChar(s.getSubcategoryName(), 300) + ", "
                + toSqlNVarChar(s.getActivityName(), 300) + ", "
                + toSqlNVarChar(s.getMetricId(), 64) + ", "
                + (s.isCountDownMode() ? 1 : 0) + ", "
                + targetSecs + ", "
                + s.getInitialStartEpochMs() + ", "
                + s.getCurrentSegmentStartEpochMs() + ", "
                + (s.isRunning() ? 1 : 0) + ", "
                + "N'" + escapeSql(s.segmentsToJsonString()) + "', "
                + sqlComment + ", "
                + s.getLastUpdatedMs()
                + ");";

        return "SET NOCOUNT ON; IF OBJECT_ID(N'[diet_tracker_schema].[daily_stats_timers]', N'U') IS NOT NULL "
                + "BEGIN "
                + "IF COL_LENGTH(N'diet_tracker_schema.daily_stats_timers', N'comment_text') IS NULL "
                + "EXEC sp_executesql N'ALTER TABLE [diet_tracker_schema].[daily_stats_timers] ADD [comment_text] NVARCHAR(MAX) NULL;'; "
                + "EXEC sp_executesql N'" + escapeSql(innerSql) + "'; END; SELECT 1 AS success;";
    }

    public static String deleteTimerQuery(String timerId) {
        String inner = "DELETE FROM [diet_tracker_schema].[daily_stats_timers] WHERE [timer_id] = "
                + toSqlNVarChar(timerId, 64) + ";";
        return "SET NOCOUNT ON; IF OBJECT_ID(N'[diet_tracker_schema].[daily_stats_timers]', N'U') IS NOT NULL "
                + "BEGIN EXEC sp_executesql N'" + escapeSql(inner) + "'; END; SELECT 1 AS success;";
    }
}