package com.lukaszjag.diet_tracker_android.tools.calendar_tools.cloud;

import com.lukaszjag.diet_tracker_android.tools.calendar_tools.CalendarNote;

import java.util.Collections;
import java.util.List;

public class CalendarNotesQueryMaker {

    public static String escapeSql(String input) {
        return input == null ? "" : input.replace("'", "''");
    }

    public static String toSqlNVarChar(String input, int maxLen) {
        if (input == null) return "N''";
        String trimmed = (maxLen > 0 && input.length() > maxLen) ? input.substring(0, maxLen) : input;
        return "N'" + escapeSql(trimmed) + "'";
    }

    public static String ensureCalendarNotesSchemaQuery() {
        return "SET NOCOUNT ON; BEGIN TRY "
                + "IF SCHEMA_ID(N'diet_tracker_schema') IS NULL "
                + "EXEC sp_executesql N'CREATE SCHEMA [diet_tracker_schema];'; "
                + "IF OBJECT_ID(N'[diet_tracker_schema].[calendar_notes]', N'U') IS NULL BEGIN "
                + "CREATE TABLE [diet_tracker_schema].[calendar_notes] ("
                + "[note_id] NVARCHAR(64) NOT NULL PRIMARY KEY, "
                + "[note_date] DATE NOT NULL, "
                + "[title] NVARCHAR(500) NOT NULL, "
                + "[description] NVARCHAR(MAX) NULL, "
                + "[note_time] NVARCHAR(50) NULL, "
                + "[color_hex] NVARCHAR(16) NOT NULL DEFAULT N'#E53935', "
                + "[is_done] BIT NOT NULL DEFAULT 0, "
                + "[sort_order] INT NOT NULL DEFAULT 0, "
                + "[is_deleted] BIT NOT NULL DEFAULT 0, "
                + "[client_updated_ms] BIGINT NOT NULL DEFAULT 0, "
                + "[created_at] DATETIME2 NOT NULL DEFAULT SYSUTCDATETIME(), "
                + "[updated_at] DATETIME2 NOT NULL DEFAULT SYSUTCDATETIME()); "
                + "EXEC sp_executesql N'CREATE INDEX [IX_calendar_notes_date] ON [diet_tracker_schema].[calendar_notes] ([note_date], [is_deleted]);'; "
                + "END; "
                + "END TRY BEGIN CATCH END CATCH; SELECT 1 AS success;";
    }

    public static String getAllNotesQuery() {
        return "IF OBJECT_ID(N'[diet_tracker_schema].[calendar_notes]', N'U') IS NOT NULL "
                + "BEGIN EXEC sp_executesql N'"
                + "SELECT [note_id], "
                + "CONVERT(VARCHAR(10), [note_date], 23) AS [note_date], "
                + "[title], [description], [note_time], [color_hex], "
                + "CAST([is_done] AS INT) AS [is_done], "
                + "[sort_order], "
                + "CAST([is_deleted] AS INT) AS [is_deleted], "
                + "CAST([client_updated_ms] AS NVARCHAR(30)) AS [client_updated_ms] "
                + "FROM [diet_tracker_schema].[calendar_notes] "
                + "ORDER BY [note_date] ASC, [sort_order] ASC, [client_updated_ms] ASC;"
                + "'; END";
    }

    public static String upsertNoteQuery(CalendarNote note) {
        if (note == null) return "SELECT 1 AS success;";
        return upsertMultipleNotesQuery(Collections.singletonList(note));
    }

    public static String upsertMultipleNotesQuery(List<CalendarNote> notes) {
        if (notes == null || notes.isEmpty()) return "SELECT 1 AS success;";

        StringBuilder sb = new StringBuilder();
        sb.append("SET NOCOUNT ON; BEGIN TRANSACTION; ");

        for (CalendarNote note : notes) {
            if (note == null) continue;
            String sqlId = toSqlNVarChar(note.getId(), 64);
            String sqlDate = "CAST('" + escapeSql(note.getDate()) + "' AS DATE)";
            String sqlTitle = toSqlNVarChar(note.getTitle(), 500);
            String descText = note.getDescription() != null ? note.getDescription() : "";
            String sqlDesc = descText.trim().isEmpty() ? "NULL" : "N'" + escapeSql(descText) + "'";
            String timeText = note.getTimeText() != null ? note.getTimeText().trim() : "";
            String sqlTime = timeText.isEmpty() ? "NULL" : toSqlNVarChar(timeText, 50);
            String sqlColor = toSqlNVarChar(CalendarNote.sanitizeColorHex(note.getColorHex()), 16);
            int doneBit = note.isDone() ? 1 : 0;
            int delBit = note.isDeleted() ? 1 : 0;
            long ts = note.getClientUpdatedMs();

            sb.append("MERGE [diet_tracker_schema].[calendar_notes] AS target ")
              .append("USING (SELECT ").append(sqlId).append(" AS [note_id]) AS src ")
              .append("ON target.[note_id] = src.[note_id] ")
              .append("WHEN MATCHED AND ").append(ts).append(" >= target.[client_updated_ms] THEN UPDATE SET ")
              .append("[note_date] = ").append(sqlDate).append(", ")
              .append("[title] = ").append(sqlTitle).append(", ")
              .append("[description] = ").append(sqlDesc).append(", ")
              .append("[note_time] = ").append(sqlTime).append(", ")
              .append("[color_hex] = ").append(sqlColor).append(", ")
              .append("[is_done] = ").append(doneBit).append(", ")
              .append("[sort_order] = ").append(note.getSortOrder()).append(", ")
              .append("[is_deleted] = ").append(delBit).append(", ")
              .append("[client_updated_ms] = ").append(ts).append(", ")
              .append("[updated_at] = SYSUTCDATETIME() ")
              .append("WHEN NOT MATCHED THEN INSERT (")
              .append("[note_id], [note_date], [title], [description], [note_time], ")
              .append("[color_hex], [is_done], [sort_order], [is_deleted], [client_updated_ms]) VALUES (")
              .append(sqlId).append(", ").append(sqlDate).append(", ").append(sqlTitle).append(", ")
              .append(sqlDesc).append(", ").append(sqlTime).append(", ").append(sqlColor).append(", ")
              .append(doneBit).append(", ").append(note.getSortOrder()).append(", ").append(delBit).append(", ")
              .append(ts).append("); ");
        }

        sb.append("COMMIT TRANSACTION; SELECT 1 AS success;");
        return sb.toString();
    }

    public static String softDeleteNoteQuery(String noteId, long clientUpdatedMs) {
        if (noteId == null || noteId.trim().isEmpty()) return "SELECT 1 AS success;";
        String sqlId = toSqlNVarChar(noteId.trim(), 64);
        return "SET NOCOUNT ON; UPDATE [diet_tracker_schema].[calendar_notes] "
                + "SET [is_deleted] = 1, [client_updated_ms] = " + clientUpdatedMs + ", [updated_at] = SYSUTCDATETIME() "
                + "WHERE [note_id] = " + sqlId + "; SELECT 1 AS success;";
    }
}