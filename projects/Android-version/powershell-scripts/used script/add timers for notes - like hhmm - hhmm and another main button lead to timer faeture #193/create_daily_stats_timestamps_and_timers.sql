-- Optional manual SQL migration for Azure SQL (also auto-created at runtime if DB permissions allow)
IF NOT EXISTS (SELECT 1 FROM sys.schemas WHERE name = N'diet_tracker_schema')
BEGIN
    EXEC(N'CREATE SCHEMA [diet_tracker_schema]');
END
GO

IF OBJECT_ID(N'[diet_tracker_schema].[daily_stats_timestamps]', N'U') IS NULL
BEGIN
    CREATE TABLE [diet_tracker_schema].[daily_stats_timestamps] (
        [id] BIGINT IDENTITY(1,1) NOT NULL PRIMARY KEY,
        [interval_id] NVARCHAR(64) NOT NULL,
        [day_date] DATE NOT NULL,
        [section_id] NVARCHAR(50) NOT NULL,
        [category_name] NVARCHAR(200) NULL,
        [item_number] NVARCHAR(20) NULL,
        [item_name] NVARCHAR(300) NOT NULL,
        [activity_name] NVARCHAR(300) NULL,
        [metric_id] NVARCHAR(64) NULL,
        [start_time] CHAR(5) NOT NULL,
        [end_time] CHAR(5) NOT NULL,
        [duration_minutes] INT NOT NULL,
        [created_at] DATETIME2 NOT NULL DEFAULT SYSUTCDATETIME()
    );

    CREATE INDEX [IX_daily_stats_timestamps_day_section]
        ON [diet_tracker_schema].[daily_stats_timestamps] ([day_date], [section_id]);
END
GO

IF OBJECT_ID(N'[diet_tracker_schema].[daily_stats_timers]', N'U') IS NULL
BEGIN
    CREATE TABLE [diet_tracker_schema].[daily_stats_timers] (
        [timer_id] NVARCHAR(64) NOT NULL PRIMARY KEY,
        [section_id] NVARCHAR(50) NOT NULL,
        [day_date] DATE NOT NULL,
        [title] NVARCHAR(300) NOT NULL,
        [category_name] NVARCHAR(200) NULL,
        [item_number] NVARCHAR(20) NULL,
        [item_name] NVARCHAR(300) NULL,
        [activity_name] NVARCHAR(300) NULL,
        [metric_id] NVARCHAR(64) NULL,
        [is_countdown] BIT NOT NULL DEFAULT 0,
        [target_seconds] INT NOT NULL DEFAULT 0,
        [initial_start_ms] BIGINT NOT NULL DEFAULT 0,
        [current_segment_start_ms] BIGINT NOT NULL DEFAULT 0,
        [is_running] BIT NOT NULL DEFAULT 0,
        [segments_json] NVARCHAR(MAX) NULL,
        [client_updated_ms] BIGINT NOT NULL DEFAULT 0,
        [updated_at] DATETIME2 NOT NULL DEFAULT SYSUTCDATETIME()
    );
END
GO