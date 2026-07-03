/*
Reconcile Python-generated outputs in SQL Server / T-SQL.

Purpose:
The saved CSV outputs in data/outputs/ are produced by scripts/preprocess_funnel_data.py.
This SQL file mirrors the most important Python output rules so the KPI and DQ logic can be validated after loading the raw CSV tables into SQL Server.

Important:
Exact numeric matching depends on loading CSV values into SQL Server with the same null, date, number, and boolean interpretation used by pandas.
*/

DECLARE @as_of_date DATETIME2(0) = '2026-04-01 00:00:00';

/*
Section 1: Reproduce data/outputs/funnel_kpis.csv

Python source logic:
- build_funnel_kpis() in scripts/preprocess_funnel_data.py
- Exclude future visitors.
- Keep conversations, demos, and deals linked to valid visitors.
- Exclude duplicate demo records.
- Count clean won revenue only when deal_status = Closed Won and deal_value > 0.
*/
WITH visitors_clean AS (
    SELECT
        LTRIM(RTRIM(visitor_id)) AS visitor_id,
        TRY_CONVERT(DATETIME2(0), visit_date) AS visit_date,
        intent_score,
        CASE
            WHEN TRY_CONVERT(DATETIME2(0), visit_date) > @as_of_date THEN 1
            ELSE 0
        END AS is_future_visit
    FROM dbo.visitors
),
valid_visitors AS (
    SELECT visitor_id
    FROM visitors_clean
    WHERE is_future_visit = 0
      AND visitor_id IS NOT NULL
      AND visitor_id <> N''
),
valid_conversations AS (
    SELECT DISTINCT LTRIM(RTRIM(c.visitor_id)) AS visitor_id
    FROM dbo.conversations c
    JOIN valid_visitors v
        ON LTRIM(RTRIM(c.visitor_id)) = v.visitor_id
),
demos_with_flags AS (
    SELECT
        LTRIM(RTRIM(visitor_id)) AS visitor_id,
        demo_id,
        demo_scheduled_at,
        demo_completed_at,
        demo_status,
        no_show_flag,
        CASE
            WHEN LOWER(LTRIM(RTRIM(demo_status))) IN (N'completed', N'done') THEN N'Completed'
            WHEN LOWER(LTRIM(RTRIM(demo_status))) IN (N'no show', N'no_show', N'missed') THEN N'No Show'
            WHEN LOWER(LTRIM(RTRIM(demo_status))) IN (N'cancelled', N'canceled') THEN N'Cancelled'
            ELSE LTRIM(RTRIM(demo_status))
        END AS demo_status_clean,
        CASE
            WHEN COUNT(*) OVER (
                PARTITION BY
                    demo_id,
                    LTRIM(RTRIM(visitor_id)),
                    demo_scheduled_at,
                    demo_completed_at,
                    demo_status,
                    no_show_flag
            ) > 1 THEN 1
            ELSE 0
        END AS is_duplicate_demo_record
    FROM dbo.demos
),
valid_demos AS (
    SELECT d.*
    FROM demos_with_flags d
    JOIN valid_visitors v
        ON d.visitor_id = v.visitor_id
    WHERE d.is_duplicate_demo_record = 0
),
valid_deals AS (
    SELECT
        LTRIM(RTRIM(d.visitor_id)) AS visitor_id,
        d.deal_status,
        TRY_CONVERT(DECIMAL(18, 2), d.deal_value) AS deal_value,
        CASE
            WHEN d.deal_status = N'Closed Won'
             AND TRY_CONVERT(DECIMAL(18, 2), d.deal_value) > 0
            THEN TRY_CONVERT(DECIMAL(18, 2), d.deal_value)
            ELSE 0
        END AS revenue_value_clean
    FROM dbo.deals d
    JOIN valid_visitors v
        ON LTRIM(RTRIM(d.visitor_id)) = v.visitor_id
),
kpi_counts AS (
    SELECT
        (SELECT COUNT(DISTINCT visitor_id) FROM valid_visitors) AS visitors,
        (SELECT COUNT(DISTINCT visitor_id) FROM valid_conversations) AS visitors_with_conversation,
        (SELECT COUNT(DISTINCT visitor_id) FROM valid_demos) AS visitors_with_demo_scheduled,
        (SELECT COUNT(DISTINCT visitor_id) FROM valid_demos WHERE demo_status_clean = N'Completed') AS visitors_with_demo_completed,
        (SELECT COUNT(DISTINCT visitor_id) FROM valid_deals WHERE deal_status = N'Closed Won') AS closed_won_deals,
        (SELECT SUM(revenue_value_clean) FROM valid_deals) AS clean_won_revenue
)
SELECT N'Visitors' AS metric, CAST(visitors AS DECIMAL(18, 4)) AS value FROM kpi_counts
UNION ALL
SELECT N'Visitors with conversation', CAST(visitors_with_conversation AS DECIMAL(18, 4)) FROM kpi_counts
UNION ALL
SELECT N'Visitors with demo scheduled', CAST(visitors_with_demo_scheduled AS DECIMAL(18, 4)) FROM kpi_counts
UNION ALL
SELECT N'Visitors with demo completed', CAST(visitors_with_demo_completed AS DECIMAL(18, 4)) FROM kpi_counts
UNION ALL
SELECT N'Closed won deals', CAST(closed_won_deals AS DECIMAL(18, 4)) FROM kpi_counts
UNION ALL
SELECT N'Clean won revenue', CAST(clean_won_revenue AS DECIMAL(18, 4)) FROM kpi_counts
UNION ALL
SELECT N'Visitor to conversation rate', ROUND(1.0 * visitors_with_conversation / NULLIF(visitors, 0), 4) FROM kpi_counts
UNION ALL
SELECT N'Conversation to demo rate', ROUND(1.0 * visitors_with_demo_scheduled / NULLIF(visitors_with_conversation, 0), 4) FROM kpi_counts
UNION ALL
SELECT N'Demo completion rate', ROUND(1.0 * visitors_with_demo_completed / NULLIF(visitors_with_demo_scheduled, 0), 4) FROM kpi_counts
UNION ALL
SELECT N'Demo to close won rate', ROUND(1.0 * closed_won_deals / NULLIF(visitors_with_demo_completed, 0), 4) FROM kpi_counts;

/*
Section 2: Reproduce the main issue counts in data/outputs/dq_issue_register.csv

Python source logic:
- build_dq_issue_register() in scripts/preprocess_funnel_data.py
*/
WITH visitors_clean AS (
    SELECT
        LTRIM(RTRIM(visitor_id)) AS visitor_id,
        TRY_CONVERT(DATETIME2(0), visit_date) AS visit_date,
        country,
        CASE
            WHEN TRY_CONVERT(DATETIME2(0), visit_date) > @as_of_date THEN 1
            ELSE 0
        END AS is_future_visit,
        CASE
            WHEN intent_score >= 75 THEN 1
            ELSE 0
        END AS is_high_intent,
        CASE
            WHEN NULLIF(LTRIM(RTRIM(country)), N'') IN (
                N'United States',
                N'United Kingdom',
                N'United Arab Emirates',
                N'India',
                N'Canada',
                N'Germany'
            ) THEN NULLIF(LTRIM(RTRIM(country)), N'')
            ELSE NULL
        END AS country_clean
    FROM dbo.visitors
),
conversation_ids AS (
    SELECT DISTINCT LTRIM(RTRIM(visitor_id)) AS visitor_id
    FROM dbo.conversations
    WHERE visitor_id IS NOT NULL AND LTRIM(RTRIM(visitor_id)) <> N''
),
demo_ids AS (
    SELECT DISTINCT LTRIM(RTRIM(visitor_id)) AS visitor_id
    FROM dbo.demos
    WHERE visitor_id IS NOT NULL AND LTRIM(RTRIM(visitor_id)) <> N''
),
demos_with_flags AS (
    SELECT
        LTRIM(RTRIM(visitor_id)) AS visitor_id,
        TRY_CONVERT(DATETIME2(0), demo_scheduled_at) AS demo_scheduled_at,
        CASE
            WHEN TRY_CONVERT(DATETIME2(0), demo_scheduled_at) > @as_of_date THEN 1
            ELSE 0
        END AS is_future_demo,
        CASE
            WHEN COUNT(*) OVER (
                PARTITION BY
                    demo_id,
                    LTRIM(RTRIM(visitor_id)),
                    demo_scheduled_at,
                    demo_completed_at,
                    demo_status,
                    no_show_flag
            ) > 1 THEN 1
            ELSE 0
        END AS is_duplicate_demo_record
    FROM dbo.demos
),
experiments_clean AS (
    SELECT
        LTRIM(RTRIM(visitor_id)) AS visitor_id,
        NULLIF(LTRIM(RTRIM(variant)), N'') AS variant_clean,
        CASE
            WHEN NULLIF(LTRIM(RTRIM(variant)), N'') IN (N'A', N'B') THEN 1
            ELSE 0
        END AS is_valid_variant
    FROM dbo.experiments
),
deals_clean AS (
    SELECT
        LTRIM(RTRIM(visitor_id)) AS visitor_id,
        deal_status,
        TRY_CONVERT(DECIMAL(18, 2), deal_value) AS deal_value
    FROM dbo.deals
)
SELECT
    N'Missing visitor_id in downstream tables' AS issue_name,
    CAST((
        SELECT COUNT(*) FROM dbo.conversations WHERE visitor_id IS NULL OR LTRIM(RTRIM(visitor_id)) = N''
    ) + (
        SELECT COUNT(*) FROM dbo.demos WHERE visitor_id IS NULL OR LTRIM(RTRIM(visitor_id)) = N''
    ) + (
        SELECT COUNT(*) FROM dbo.deals WHERE visitor_id IS NULL OR LTRIM(RTRIM(visitor_id)) = N''
    ) + (
        SELECT COUNT(*) FROM dbo.experiments WHERE visitor_id IS NULL OR LTRIM(RTRIM(visitor_id)) = N''
    ) AS INT) AS issue_count
UNION ALL
SELECT
    N'Downstream records with no matching visitor',
    CAST((
        SELECT COUNT(*)
        FROM dbo.conversations c
        LEFT JOIN visitors_clean v
            ON LTRIM(RTRIM(c.visitor_id)) = v.visitor_id
        WHERE c.visitor_id IS NOT NULL
          AND LTRIM(RTRIM(c.visitor_id)) <> N''
          AND v.visitor_id IS NULL
    ) AS INT)
UNION ALL
SELECT N'Invalid or blank country', CAST((SELECT COUNT(*) FROM visitors_clean WHERE country_clean IS NULL) AS INT)
UNION ALL
SELECT N'Future visitor or demo dates', CAST((SELECT COUNT(*) FROM visitors_clean WHERE is_future_visit = 1) + (SELECT COUNT(*) FROM demos_with_flags WHERE is_future_demo = 1) AS INT)
UNION ALL
SELECT N'Duplicate demo records', CAST((SELECT COUNT(*) FROM demos_with_flags WHERE is_duplicate_demo_record = 1) AS INT)
UNION ALL
SELECT N'Closed won deals with null or negative value', CAST((SELECT COUNT(*) FROM deals_clean WHERE deal_status = N'Closed Won' AND deal_value IS NULL) + (SELECT COUNT(*) FROM deals_clean WHERE deal_value < 0) AS INT)
UNION ALL
SELECT N'Experiment variants outside A/B', CAST((SELECT COUNT(*) FROM experiments_clean WHERE is_valid_variant = 0) AS INT)
UNION ALL
SELECT N'High-intent visitors with no conversation', CAST((SELECT COUNT(*) FROM visitors_clean v WHERE v.is_high_intent = 1 AND v.visitor_id NOT IN (SELECT visitor_id FROM conversation_ids)) AS INT)
UNION ALL
SELECT N'Deals without a matching demo', CAST((SELECT COUNT(*) FROM deals_clean d WHERE d.visitor_id IS NOT NULL AND d.visitor_id <> N'' AND d.visitor_id NOT IN (SELECT visitor_id FROM demo_ids)) AS INT);
