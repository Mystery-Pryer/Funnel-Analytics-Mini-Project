/*
Load the raw CSV files from data/raw into the SQL Server tables created by
sql/01_create_tables.sql.

How to run
----------
  powershell -ExecutionPolicy Bypass -File sql\run_sql_layer.ps1

The wrapper finds the repository, fills in the data path below, and runs the
whole SQL layer in order. To run this file by hand, replace __DATA_ROOT__ with
the absolute path to your data\raw folder before running it.

Notes
-----
- Each file is loaded into a staging table where every column is text, the
  header row is removed explicitly, and only then are the values converted
  and inserted into the typed tables.
- This is done because:
  - a header row would otherwise be loaded as data for any all-text table,
  - the boolean columns hold "True" / "False" text, which BIT cannot accept,
  - an invalid value would otherwise abort the whole load instead of one row.
- The row terminator is a single LF so the script works for both Windows (CRLF)
  and Linux (LF) copies of the files. The CR that CRLF files leave on the last
  column of each row is removed with REPLACE(..., CHAR(13), '') before the
  values are converted.
- The conversion rules match pandas:
  - empty fields become NULL
  - "True" / "False" become 1 / 0 for the BIT columns
  - date and timestamp columns become DATETIME2 or DATE
  - deal_value becomes DECIMAL
*/

DECLARE @data_root NVARCHAR(400) = N'__DATA_ROOT__';

DECLARE @sql NVARCHAR(MAX);

-- Drop any staging tables left from a previous run.
IF OBJECT_ID(N'dbo.stg_visitors', N'U') IS NOT NULL DROP TABLE dbo.stg_visitors;
IF OBJECT_ID(N'dbo.stg_conversations', N'U') IS NOT NULL DROP TABLE dbo.stg_conversations;
IF OBJECT_ID(N'dbo.stg_demos', N'U') IS NOT NULL DROP TABLE dbo.stg_demos;
IF OBJECT_ID(N'dbo.stg_deals', N'U') IS NOT NULL DROP TABLE dbo.stg_deals;
IF OBJECT_ID(N'dbo.stg_experiments', N'U') IS NOT NULL DROP TABLE dbo.stg_experiments;
IF OBJECT_ID(N'dbo.stg_sales_reps', N'U') IS NOT NULL DROP TABLE dbo.stg_sales_reps;
IF OBJECT_ID(N'dbo.stg_lead_sources', N'U') IS NOT NULL DROP TABLE dbo.stg_lead_sources;

CREATE TABLE dbo.stg_visitors (
    visitor_id NVARCHAR(400) NULL, session_id NVARCHAR(400) NULL, visit_date NVARCHAR(400) NULL,
    lead_source NVARCHAR(400) NULL, country NVARCHAR(400) NULL, device_type NVARCHAR(400) NULL,
    page_viewed NVARCHAR(400) NULL, intent_score NVARCHAR(400) NULL
);
CREATE TABLE dbo.stg_conversations (
    conversation_id NVARCHAR(400) NULL, visitor_id NVARCHAR(400) NULL,
    conversation_started_at NVARCHAR(400) NULL, rep_id NVARCHAR(400) NULL,
    conversation_status NVARCHAR(400) NULL, qualified_flag NVARCHAR(400) NULL
);
CREATE TABLE dbo.stg_demos (
    demo_id NVARCHAR(400) NULL, visitor_id NVARCHAR(400) NULL,
    demo_scheduled_at NVARCHAR(400) NULL, demo_completed_at NVARCHAR(400) NULL,
    demo_status NVARCHAR(400) NULL, no_show_flag NVARCHAR(400) NULL
);
CREATE TABLE dbo.stg_deals (
    deal_id NVARCHAR(400) NULL, visitor_id NVARCHAR(400) NULL, close_date NVARCHAR(400) NULL,
    deal_status NVARCHAR(400) NULL, deal_value NVARCHAR(400) NULL
);
CREATE TABLE dbo.stg_experiments (
    experiment_id NVARCHAR(400) NULL, visitor_id NVARCHAR(400) NULL, variant NVARCHAR(400) NULL,
    experiment_name NVARCHAR(400) NULL, assigned_at NVARCHAR(400) NULL
);
CREATE TABLE dbo.stg_sales_reps (
    rep_id NVARCHAR(400) NULL, rep_name NVARCHAR(400) NULL,
    region NVARCHAR(400) NULL, team NVARCHAR(400) NULL
);
CREATE TABLE dbo.stg_lead_sources (
    lead_source NVARCHAR(400) NULL, source_category NVARCHAR(400) NULL,
    monthly_budget_usd NVARCHAR(400) NULL
);

-- Raw loads into the staging tables.
SET @sql = N'BULK INSERT dbo.stg_visitors FROM ''' + @data_root + N'\visitors.csv'' WITH (FIELDTERMINATOR = '','', ROWTERMINATOR = ''0x0a'', CODEPAGE = ''65001'', TABLOCK);';
EXEC sp_executesql @sql;
SET @sql = N'BULK INSERT dbo.stg_conversations FROM ''' + @data_root + N'\conversations.csv'' WITH (FIELDTERMINATOR = '','', ROWTERMINATOR = ''0x0a'', CODEPAGE = ''65001'', TABLOCK);';
EXEC sp_executesql @sql;
SET @sql = N'BULK INSERT dbo.stg_demos FROM ''' + @data_root + N'\demos.csv'' WITH (FIELDTERMINATOR = '','', ROWTERMINATOR = ''0x0a'', CODEPAGE = ''65001'', TABLOCK);';
EXEC sp_executesql @sql;
SET @sql = N'BULK INSERT dbo.stg_deals FROM ''' + @data_root + N'\deals.csv'' WITH (FIELDTERMINATOR = '','', ROWTERMINATOR = ''0x0a'', CODEPAGE = ''65001'', TABLOCK);';
EXEC sp_executesql @sql;
SET @sql = N'BULK INSERT dbo.stg_experiments FROM ''' + @data_root + N'\experiments.csv'' WITH (FIELDTERMINATOR = '','', ROWTERMINATOR = ''0x0a'', CODEPAGE = ''65001'', TABLOCK);';
EXEC sp_executesql @sql;
SET @sql = N'BULK INSERT dbo.stg_sales_reps FROM ''' + @data_root + N'\sales_reps.csv'' WITH (FIELDTERMINATOR = '','', ROWTERMINATOR = ''0x0a'', CODEPAGE = ''65001'', TABLOCK);';
EXEC sp_executesql @sql;
SET @sql = N'BULK INSERT dbo.stg_lead_sources FROM ''' + @data_root + N'\lead_sources.csv'' WITH (FIELDTERMINATOR = '','', ROWTERMINATOR = ''0x0a'', CODEPAGE = ''65001'', TABLOCK);';
EXEC sp_executesql @sql;

-- Remove the header row from each staging table.
DELETE FROM dbo.stg_visitors WHERE visitor_id = N'visitor_id';
DELETE FROM dbo.stg_conversations WHERE conversation_id = N'conversation_id';
DELETE FROM dbo.stg_demos WHERE demo_id = N'demo_id';
DELETE FROM dbo.stg_deals WHERE deal_id = N'deal_id';
DELETE FROM dbo.stg_experiments WHERE experiment_id = N'experiment_id';
DELETE FROM dbo.stg_sales_reps WHERE rep_id = N'rep_id';
DELETE FROM dbo.stg_lead_sources WHERE lead_source = N'lead_source';

-- Convert and insert into the typed tables.
-- REPLACE(..., CHAR(13), '') removes the carriage return left by Windows line
-- endings on the last column of each row; LTRIM/RTRIM then clears whitespace.
INSERT INTO dbo.visitors (visitor_id, session_id, visit_date, lead_source, country, device_type, page_viewed, intent_score)
SELECT
    NULLIF(LTRIM(RTRIM(REPLACE(visitor_id, CHAR(13), N''))), N''),
    NULLIF(LTRIM(RTRIM(REPLACE(session_id, CHAR(13), N''))), N''),
    TRY_CONVERT(DATETIME2(0), REPLACE(visit_date, CHAR(13), N'')),
    NULLIF(LTRIM(RTRIM(REPLACE(lead_source, CHAR(13), N''))), N''),
    NULLIF(LTRIM(RTRIM(REPLACE(country, CHAR(13), N''))), N''),
    NULLIF(LTRIM(RTRIM(REPLACE(device_type, CHAR(13), N''))), N''),
    NULLIF(LTRIM(RTRIM(REPLACE(page_viewed, CHAR(13), N''))), N''),
    TRY_CONVERT(INT, REPLACE(intent_score, CHAR(13), N''))
FROM dbo.stg_visitors;

INSERT INTO dbo.conversations (conversation_id, visitor_id, conversation_started_at, rep_id, conversation_status, qualified_flag)
SELECT
    NULLIF(LTRIM(RTRIM(REPLACE(conversation_id, CHAR(13), N''))), N''),
    NULLIF(LTRIM(RTRIM(REPLACE(visitor_id, CHAR(13), N''))), N''),
    TRY_CONVERT(DATETIME2(0), REPLACE(conversation_started_at, CHAR(13), N'')),
    NULLIF(LTRIM(RTRIM(REPLACE(rep_id, CHAR(13), N''))), N''),
    NULLIF(LTRIM(RTRIM(REPLACE(conversation_status, CHAR(13), N''))), N''),
    CASE
        WHEN LTRIM(RTRIM(REPLACE(qualified_flag, CHAR(13), N''))) IN (N'True', N'true', N'1') THEN 1
        WHEN LTRIM(RTRIM(REPLACE(qualified_flag, CHAR(13), N''))) IN (N'False', N'false', N'0') THEN 0
        ELSE NULL
    END
FROM dbo.stg_conversations;

INSERT INTO dbo.demos (demo_id, visitor_id, demo_scheduled_at, demo_completed_at, demo_status, no_show_flag)
SELECT
    NULLIF(LTRIM(RTRIM(REPLACE(demo_id, CHAR(13), N''))), N''),
    NULLIF(LTRIM(RTRIM(REPLACE(visitor_id, CHAR(13), N''))), N''),
    TRY_CONVERT(DATETIME2(0), REPLACE(demo_scheduled_at, CHAR(13), N'')),
    TRY_CONVERT(DATETIME2(0), REPLACE(demo_completed_at, CHAR(13), N'')),
    NULLIF(LTRIM(RTRIM(REPLACE(demo_status, CHAR(13), N''))), N''),
    CASE
        WHEN LTRIM(RTRIM(REPLACE(no_show_flag, CHAR(13), N''))) IN (N'True', N'true', N'1') THEN 1
        WHEN LTRIM(RTRIM(REPLACE(no_show_flag, CHAR(13), N''))) IN (N'False', N'false', N'0') THEN 0
        ELSE NULL
    END
FROM dbo.stg_demos;

INSERT INTO dbo.deals (deal_id, visitor_id, close_date, deal_status, deal_value)
SELECT
    NULLIF(LTRIM(RTRIM(REPLACE(deal_id, CHAR(13), N''))), N''),
    NULLIF(LTRIM(RTRIM(REPLACE(visitor_id, CHAR(13), N''))), N''),
    TRY_CONVERT(DATE, REPLACE(close_date, CHAR(13), N'')),
    NULLIF(LTRIM(RTRIM(REPLACE(deal_status, CHAR(13), N''))), N''),
    TRY_CONVERT(DECIMAL(12, 2), REPLACE(deal_value, CHAR(13), N''))
FROM dbo.stg_deals;

INSERT INTO dbo.experiments (experiment_id, visitor_id, variant, experiment_name, assigned_at)
SELECT
    NULLIF(LTRIM(RTRIM(REPLACE(experiment_id, CHAR(13), N''))), N''),
    NULLIF(LTRIM(RTRIM(REPLACE(visitor_id, CHAR(13), N''))), N''),
    NULLIF(LTRIM(RTRIM(REPLACE(variant, CHAR(13), N''))), N''),
    NULLIF(LTRIM(RTRIM(REPLACE(experiment_name, CHAR(13), N''))), N''),
    TRY_CONVERT(DATETIME2(0), REPLACE(assigned_at, CHAR(13), N''))
FROM dbo.stg_experiments;

INSERT INTO dbo.sales_reps (rep_id, rep_name, region, team)
SELECT
    NULLIF(LTRIM(RTRIM(REPLACE(rep_id, CHAR(13), N''))), N''),
    NULLIF(LTRIM(RTRIM(REPLACE(rep_name, CHAR(13), N''))), N''),
    NULLIF(LTRIM(RTRIM(REPLACE(region, CHAR(13), N''))), N''),
    NULLIF(LTRIM(RTRIM(REPLACE(team, CHAR(13), N''))), N'')
FROM dbo.stg_sales_reps;

INSERT INTO dbo.lead_sources (lead_source, source_category, monthly_budget_usd)
SELECT
    NULLIF(LTRIM(RTRIM(REPLACE(lead_source, CHAR(13), N''))), N''),
    NULLIF(LTRIM(RTRIM(REPLACE(source_category, CHAR(13), N''))), N''),
    TRY_CONVERT(DECIMAL(12, 2), REPLACE(monthly_budget_usd, CHAR(13), N''))
FROM dbo.stg_lead_sources;

-- Row counts, to confirm the load succeeded.
SELECT N'visitors' AS table_name, COUNT(*) AS row_count FROM dbo.visitors
UNION ALL SELECT N'conversations', COUNT(*) FROM dbo.conversations
UNION ALL SELECT N'demos', COUNT(*) FROM dbo.demos
UNION ALL SELECT N'deals', COUNT(*) FROM dbo.deals
UNION ALL SELECT N'experiments', COUNT(*) FROM dbo.experiments
UNION ALL SELECT N'sales_reps', COUNT(*) FROM dbo.sales_reps
UNION ALL SELECT N'lead_sources', COUNT(*) FROM dbo.lead_sources;

-- Clean up the staging tables.
DROP TABLE dbo.stg_visitors;
DROP TABLE dbo.stg_conversations;
DROP TABLE dbo.stg_demos;
DROP TABLE dbo.stg_deals;
DROP TABLE dbo.stg_experiments;
DROP TABLE dbo.stg_sales_reps;
DROP TABLE dbo.stg_lead_sources;
