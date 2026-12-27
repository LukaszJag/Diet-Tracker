SET NOCOUNT ON;

-- 1. Convert [diet_tracker_schema].[notes].[is_urgently] from BIT/INT to NVARCHAR(100) if needed
IF EXISTS (
    SELECT 1
    FROM INFORMATION_SCHEMA.COLUMNS
    WHERE TABLE_SCHEMA = 'diet_tracker_schema'
      AND TABLE_NAME = 'notes'
      AND COLUMN_NAME = 'is_urgently'
      AND DATA_TYPE NOT IN ('nvarchar', 'varchar')
)
BEGIN
    DECLARE @dropSql NVARCHAR(MAX) = N'';

    SELECT @dropSql = @dropSql + N'ALTER TABLE [diet_tracker_schema].[notes] DROP CONSTRAINT [' + dc.name + N']; '
    FROM sys.default_constraints dc
    INNER JOIN sys.columns c ON dc.parent_object_id = c.object_id AND dc.parent_column_id = c.column_id
    INNER JOIN sys.tables t ON t.object_id = c.object_id
    INNER JOIN sys.schemas s ON s.schema_id = t.schema_id
    WHERE s.name = 'diet_tracker_schema' AND t.name = 'notes' AND c.name = 'is_urgently';

    SELECT @dropSql = @dropSql + N'ALTER TABLE [diet_tracker_schema].[notes] DROP CONSTRAINT [' + cc.name + N']; '
    FROM sys.check_constraints cc
    INNER JOIN sys.columns c ON cc.parent_object_id = c.object_id AND cc.parent_column_id = c.column_id
    INNER JOIN sys.tables t ON t.object_id = c.object_id
    INNER JOIN sys.schemas s ON s.schema_id = t.schema_id
    WHERE s.name = 'diet_tracker_schema' AND t.name = 'notes' AND c.name = 'is_urgently';

    IF LEN(@dropSql) > 0
        EXEC sp_executesql @dropSql;

    EXEC sp_executesql N'ALTER TABLE [diet_tracker_schema].[notes] ALTER COLUMN [is_urgently] NVARCHAR(100) NULL;';

    EXEC sp_executesql N'
        UPDATE [diet_tracker_schema].[notes]
        SET [is_urgently] = CASE
            WHEN [is_urgently] IN (N''1'', N''true'', N''True'', N''TRUE'') THEN N''ASAP''
            WHEN [is_urgently] IN (N''0'', N''false'', N''False'', N''FALSE'') OR [is_urgently] IS NULL OR LTRIM(RTRIM([is_urgently])) = N'''' THEN N''no urgent scale''
            ELSE [is_urgently]
        END;';

    EXEC sp_executesql N'ALTER TABLE [diet_tracker_schema].[notes] ADD CONSTRAINT [DF_notes_is_urgently] DEFAULT N''no urgent scale'' FOR [is_urgently];';
END
ELSE IF EXISTS (
    SELECT 1
    FROM INFORMATION_SCHEMA.COLUMNS
    WHERE TABLE_SCHEMA = 'diet_tracker_schema'
      AND TABLE_NAME = 'notes'
      AND COLUMN_NAME = 'is_urgently'
      AND DATA_TYPE IN ('nvarchar', 'varchar')
      AND (CHARACTER_MAXIMUM_LENGTH IS NOT NULL AND CHARACTER_MAXIMUM_LENGTH < 100 AND CHARACTER_MAXIMUM_LENGTH <> -1)
)
BEGIN
    EXEC sp_executesql N'ALTER TABLE [diet_tracker_schema].[notes] ALTER COLUMN [is_urgently] NVARCHAR(100) NULL;';
END;

IF EXISTS (
    SELECT 1
    FROM INFORMATION_SCHEMA.COLUMNS
    WHERE TABLE_SCHEMA = 'diet_tracker_schema'
      AND TABLE_NAME = 'notes'
      AND COLUMN_NAME = 'is_urgently'
      AND DATA_TYPE IN ('nvarchar', 'varchar')
)
BEGIN
    EXEC sp_executesql N'
        UPDATE [diet_tracker_schema].[notes]
        SET [is_urgently] = N''no urgent scale''
        WHERE [is_urgently] IS NULL OR LTRIM(RTRIM([is_urgently])) = N'''';';
END;

-- 2. Seed default customizable urgency options in [diet_tracker_schema].[app_settings] if none exist yet
IF EXISTS (
    SELECT 1
    FROM INFORMATION_SCHEMA.TABLES
    WHERE TABLE_SCHEMA = 'diet_tracker_schema'
      AND TABLE_NAME = 'app_settings'
)
AND NOT EXISTS (
    SELECT 1
    FROM [diet_tracker_schema].[app_settings]
    WHERE CHARINDEX(N'note_urgency_item_', [setting_key]) = 1
)
BEGIN
    INSERT INTO [diet_tracker_schema].[app_settings] ([setting_key], [setting_value])
    VALUES
        (N'note_urgency_item_0', N'60||0|ASAP'),
        (N'note_urgency_item_1', N'50||0|Day task'),
        (N'note_urgency_item_2', N'40||0|Week to done'),
        (N'note_urgency_item_3', N'30||0|To end of month'),
        (N'note_urgency_item_4', N'20||0|Optional'),
        (N'note_urgency_item_5', N'0||1|no urgent scale');
END;

SELECT 1 AS success;