/*
Create SQL Server tables for the synthetic SaaS funnel project.

Notes:
- This script is written for SQL Server / T-SQL.
- It does not create or drop a database.
- Load CSV files from data/raw after creating the tables.
- Text columns use NVARCHAR so the project can safely handle multilingual values later.
- Run sql/06_load_csvs.sql afterwards to load data/raw into these tables.
*/

IF OBJECT_ID(N'dbo.deals', N'U') IS NOT NULL DROP TABLE dbo.deals;
IF OBJECT_ID(N'dbo.demos', N'U') IS NOT NULL DROP TABLE dbo.demos;
IF OBJECT_ID(N'dbo.conversations', N'U') IS NOT NULL DROP TABLE dbo.conversations;
IF OBJECT_ID(N'dbo.experiments', N'U') IS NOT NULL DROP TABLE dbo.experiments;
IF OBJECT_ID(N'dbo.visitors', N'U') IS NOT NULL DROP TABLE dbo.visitors;
IF OBJECT_ID(N'dbo.sales_reps', N'U') IS NOT NULL DROP TABLE dbo.sales_reps;
IF OBJECT_ID(N'dbo.lead_sources', N'U') IS NOT NULL DROP TABLE dbo.lead_sources;

CREATE TABLE dbo.visitors (
    visitor_id NVARCHAR(20) NULL,
    session_id NVARCHAR(30) NULL,
    visit_date DATETIME2(0) NULL,
    lead_source NVARCHAR(100) NULL,
    country NVARCHAR(100) NULL,
    device_type NVARCHAR(50) NULL,
    page_viewed NVARCHAR(100) NULL,
    intent_score INT NULL
);

CREATE TABLE dbo.conversations (
    conversation_id NVARCHAR(30) NULL,
    visitor_id NVARCHAR(20) NULL,
    conversation_started_at DATETIME2(0) NULL,
    rep_id NVARCHAR(20) NULL,
    conversation_status NVARCHAR(50) NULL,
    qualified_flag BIT NULL
);

CREATE TABLE dbo.demos (
    demo_id NVARCHAR(30) NULL,
    visitor_id NVARCHAR(20) NULL,
    demo_scheduled_at DATETIME2(0) NULL,
    demo_completed_at DATETIME2(0) NULL,
    demo_status NVARCHAR(50) NULL,
    no_show_flag BIT NULL
);

CREATE TABLE dbo.deals (
    deal_id NVARCHAR(30) NULL,
    visitor_id NVARCHAR(20) NULL,
    close_date DATE NULL,
    deal_status NVARCHAR(50) NULL,
    deal_value DECIMAL(12, 2) NULL
);

CREATE TABLE dbo.experiments (
    experiment_id NVARCHAR(30) NULL,
    visitor_id NVARCHAR(20) NULL,
    variant NVARCHAR(20) NULL,
    experiment_name NVARCHAR(100) NULL,
    assigned_at DATETIME2(0) NULL
);

CREATE TABLE dbo.sales_reps (
    rep_id NVARCHAR(20) NULL,
    rep_name NVARCHAR(100) NULL,
    region NVARCHAR(100) NULL,
    team NVARCHAR(100) NULL
);

CREATE TABLE dbo.lead_sources (
    lead_source NVARCHAR(100) NULL,
    source_category NVARCHAR(100) NULL,
    monthly_budget_usd DECIMAL(12, 2) NULL
);
