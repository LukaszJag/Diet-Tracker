-- ============================================================================
-- Daily Stats Azure SQL Tables (Option 3: Hybrid JSON + Item Logs + Templates)
-- Run once against your Azure SQL database containing [diet_tracker_schema]
-- ============================================================================

IF NOT EXISTS (SELECT 1 FROM sys.schemas WHERE name = N'diet_tracker_schema')
BEGIN
    EXEC(N'CREATE SCHEMA [diet_tracker_schema]');
END
GO

-- 1. Full daily section state + summary columns
IF OBJECT_ID(N'[diet_tracker_schema].[daily_stats_days]', N'U') IS NULL
BEGIN
    CREATE TABLE [diet_tracker_schema].[daily_stats_days] (
        [id] INT IDENTITY(1,1) NOT NULL PRIMARY KEY,
        [day_date] DATE NOT NULL,
        [section_id] NVARCHAR(50) NOT NULL,
        [total_minutes] INT NOT NULL DEFAULT 0,
        [total_pages] INT NOT NULL DEFAULT 0,
        [hobby_minutes] INT NOT NULL DEFAULT 0,
        [gaming_minutes] INT NOT NULL DEFAULT 0,
        [diff_minutes] INT NOT NULL DEFAULT 0,
        [checked_count] INT NOT NULL DEFAULT 0,
        [total_count] INT NOT NULL DEFAULT 0,
        [comment_text] NVARCHAR(MAX) NULL,
        [payload_json] NVARCHAR(MAX) NOT NULL,
        [client_updated_ms] BIGINT NOT NULL DEFAULT 0,
        [updated_at] DATETIME2 NOT NULL DEFAULT SYSUTCDATETIME(),
        CONSTRAINT [UQ_daily_stats_days_date_section] UNIQUE ([day_date], [section_id])
    );
END
GO

-- 2. Normalized item logs for SQL queries & Power BI reporting
IF OBJECT_ID(N'[diet_tracker_schema].[daily_stats_item_logs]', N'U') IS NULL
BEGIN
    CREATE TABLE [diet_tracker_schema].[daily_stats_item_logs] (
        [id] BIGINT IDENTITY(1,1) NOT NULL PRIMARY KEY,
        [day_date] DATE NOT NULL,
        [section_id] NVARCHAR(50) NOT NULL,
        [category_name] NVARCHAR(200) NULL,
        [item_number] NVARCHAR(20) NULL,
        [item_name] NVARCHAR(300) NOT NULL,
        [activity_name] NVARCHAR(300) NULL,
        [metric_type] NVARCHAR(20) NOT NULL,
        [logged_value] INT NOT NULL DEFAULT 0,
        [logged_expression] NVARCHAR(200) NULL,
        [is_checked] BIT NOT NULL DEFAULT 0,
        [updated_at] DATETIME2 NOT NULL DEFAULT SYSUTCDATETIME()
    );
    CREATE INDEX [IX_daily_stats_item_logs_date_sec]
        ON [diet_tracker_schema].[daily_stats_item_logs] ([day_date], [section_id]);
END
GO

-- 3. Custom section templates synced across devices
IF OBJECT_ID(N'[diet_tracker_schema].[daily_stats_templates]', N'U') IS NULL
BEGIN
    CREATE TABLE [diet_tracker_schema].[daily_stats_templates] (
        [section_id] NVARCHAR(50) NOT NULL PRIMARY KEY,
        [payload_json] NVARCHAR(MAX) NOT NULL,
        [client_updated_ms] BIGINT NOT NULL DEFAULT 0,
        [updated_at] DATETIME2 NOT NULL DEFAULT SYSUTCDATETIME()
    );
END
GO