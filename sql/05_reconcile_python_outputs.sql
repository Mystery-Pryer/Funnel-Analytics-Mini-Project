/*
Reconcile Python-generated outputs in SQL Server / T-SQL.

Purpose:
The saved CSV outputs in data/outputs/ are produced by scripts/preprocess_funnel_data.py.
This script mirrors the Python output rules so the KPI and data quality logic
can be validated after loading the raw CSV tables into SQL Server.

Setup:
1. sql/01_create_tables.sql
2. sql/06_load_csvs.sql
3. this script

Reporting cutoff: 2026-04-30.
Both layers use the same cutoff and the same deduplication key (demo_id), so
the two sets of numbers should match exactly.

Important:
Exact numeric matching depends on loading CSV values into SQL Server with the
same null, date, number, and boolean interpretation used by pandas.
sql/06_load_csvs.sql handles that conversion.
*/

DECLARE @as_of_date DATETIME2(0) = '2026-04-30 00:00:00';

-- Shared reporting frame, matching build_reporting_frame() in Python.
-- One CTE block is defined once and reused by every check below.
-- (CTEs are scoped to a statement, so the same definition is repeated in the
--  checks that need it.)

/*
Section 1: Reproduce data/outputs/funnel_kpis.csv
*/
WITH valid_visitors AS (
    SELECT DISTINCT LTRIM(RTRIM(visitor_id)) AS visitor_id
    FROM dbo.visitors
    WHERE TRY_CONVERT(DATETIME2(0), visit_date) <= @as_of_date
      AND visitor_id IS NOT NULL
      AND LTRIM(RTRIM(visitor_id)) <> N''
),
valid_conversations AS (
    SELECT DISTINCT LTRIM(RTRIM(c.visitor_id)) AS visitor_id
    FROM dbo.conversations c
    JOIN valid_visitors v ON LTRIM(RTRIM(c.visitor_id)) = v.visitor_id
    WHERE TRY_CONVERT(DATETIME2(0), c.conversation_started_at) <= @as_of_date
),
deduped_demos AS (
    SELECT
        d.*,
        ROW_NUMBER() OVER (PARTITION BY demo_id ORDER BY demo_id) AS duplicate_rank
    FROM dbo.demos d
),
valid_demos AS (
    SELECT
        LTRIM(RTRIM(d.visitor_id)) AS visitor_id,
        CASE
            WHEN LOWER(LTRIM(RTRIM(d.demo_status))) IN (N'completed', N'done') THEN N'Completed'
            WHEN LOWER(LTRIM(RTRIM(d.demo_status))) IN (N'no show', N'no_show', N'missed') THEN N'No Show'
            WHEN LOWER(LTRIM(RTRIM(d.demo_status))) IN (N'cancelled', N'canceled') THEN N'Cancelled'
            ELSE LTRIM(RTRIM(d.demo_status))
        END AS demo_status_clean
    FROM deduped_demos d
    JOIN valid_visitors v ON LTRIM(RTRIM(d.visitor_id)) = v.visitor_id
    WHERE d.duplicate_rank = 1
      AND TRY_CONVERT(DATETIME2(0), d.demo_scheduled_at) <= @as_of_date
),
valid_deals AS (
    SELECT
        LTRIM(RTRIM(de.visitor_id)) AS visitor_id,
        de.deal_status,
        TRY_CONVERT(DECIMAL(12, 2), de.deal_value) AS deal_value,
        CASE
            WHEN de.deal_status COLLATE Latin1_General_CS_AS = N'Closed Won'
             AND TRY_CONVERT(DECIMAL(12, 2), de.deal_value) > 0
            THEN TRY_CONVERT(DECIMAL(12, 2), de.deal_value)
            ELSE 0
        END AS revenue_value_clean
    FROM dbo.deals de
    JOIN valid_visitors v ON LTRIM(RTRIM(de.visitor_id)) = v.visitor_id
    WHERE TRY_CONVERT(DATE, de.close_date) <= CAST(@as_of_date AS DATE)
),
kpi_counts AS (
    SELECT
        (SELECT COUNT(*) FROM valid_visitors) AS visitors,
        (SELECT COUNT(*) FROM valid_conversations) AS visitors_with_conversation,
        (SELECT COUNT(DISTINCT visitor_id) FROM valid_demos) AS visitors_with_demo_scheduled,
        (SELECT COUNT(DISTINCT visitor_id) FROM valid_demos WHERE demo_status_clean = N'Completed') AS visitors_with_demo_completed,
        (SELECT COUNT(DISTINCT visitor_id) FROM valid_deals WHERE deal_status COLLATE Latin1_General_CS_AS = N'Closed Won') AS closed_won_deals,
        (SELECT COUNT(DISTINCT visitor_id) FROM valid_deals WHERE deal_status COLLATE Latin1_General_CS_AS = N'Closed Won' AND revenue_value_clean > 0) AS closed_won_deals_valid_value,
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
SELECT N'Closed won deals with valid value', CAST(closed_won_deals_valid_value AS DECIMAL(18, 4)) FROM kpi_counts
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
Section 2: Reproduce the issue counts in data/outputs/dq_issue_register.csv

Python source logic:
- build_dq_issue_register() in scripts/preprocess_funnel_data.py
*/
WITH visitor_ids AS (
    SELECT DISTINCT LTRIM(RTRIM(visitor_id)) AS visitor_id
    FROM dbo.visitors
    WHERE visitor_id IS NOT NULL AND LTRIM(RTRIM(visitor_id)) <> N''
),
conversation_times AS (
    SELECT
        LTRIM(RTRIM(visitor_id)) AS visitor_id,
        MIN(TRY_CONVERT(DATETIME2(0), conversation_started_at)) AS first_conversation_at
    FROM dbo.conversations
    WHERE visitor_id IS NOT NULL AND LTRIM(RTRIM(visitor_id)) <> N''
    GROUP BY LTRIM(RTRIM(visitor_id))
),
deduped_demos AS (
    SELECT
        d.*,
        ROW_NUMBER() OVER (PARTITION BY demo_id ORDER BY demo_id) AS duplicate_rank
    FROM dbo.demos d
),
demo_times AS (
    SELECT
        LTRIM(RTRIM(visitor_id)) AS visitor_id,
        MIN(TRY_CONVERT(DATETIME2(0), demo_scheduled_at)) AS first_demo_at
    FROM deduped_demos
    WHERE duplicate_rank = 1
      AND visitor_id IS NOT NULL
      AND LTRIM(RTRIM(visitor_id)) <> N''
    GROUP BY LTRIM(RTRIM(visitor_id))
),
valid_visitors AS (
    SELECT DISTINCT LTRIM(RTRIM(visitor_id)) AS visitor_id
    FROM dbo.visitors
    WHERE TRY_CONVERT(DATETIME2(0), visit_date) <= @as_of_date
      AND visitor_id IS NOT NULL
      AND LTRIM(RTRIM(visitor_id)) <> N''
),
valid_conversations AS (
    SELECT DISTINCT LTRIM(RTRIM(c.visitor_id)) AS visitor_id
    FROM dbo.conversations c
    JOIN valid_visitors v ON LTRIM(RTRIM(c.visitor_id)) = v.visitor_id
    WHERE TRY_CONVERT(DATETIME2(0), c.conversation_started_at) <= @as_of_date
)
SELECT N'Missing visitor_id in downstream tables' AS issue_name,
    CAST((SELECT COUNT(*) FROM dbo.conversations WHERE visitor_id IS NULL OR LTRIM(RTRIM(visitor_id)) = N'')
       + (SELECT COUNT(*) FROM dbo.demos WHERE visitor_id IS NULL OR LTRIM(RTRIM(visitor_id)) = N'')
       + (SELECT COUNT(*) FROM dbo.deals WHERE visitor_id IS NULL OR LTRIM(RTRIM(visitor_id)) = N'')
       + (SELECT COUNT(*) FROM dbo.experiments WHERE visitor_id IS NULL OR LTRIM(RTRIM(visitor_id)) = N'') AS INT) AS issue_count
UNION ALL
SELECT N'Downstream records with no matching visitor',
    CAST((SELECT COUNT(*) FROM dbo.conversations c WHERE c.visitor_id IS NOT NULL AND LTRIM(RTRIM(c.visitor_id)) <> N'' AND NOT EXISTS (SELECT 1 FROM visitor_ids v WHERE v.visitor_id = c.visitor_id))
       + (SELECT COUNT(*) FROM dbo.demos d WHERE d.visitor_id IS NOT NULL AND LTRIM(RTRIM(d.visitor_id)) <> N'' AND NOT EXISTS (SELECT 1 FROM visitor_ids v WHERE v.visitor_id = d.visitor_id))
       + (SELECT COUNT(*) FROM dbo.deals de WHERE de.visitor_id IS NOT NULL AND LTRIM(RTRIM(de.visitor_id)) <> N'' AND NOT EXISTS (SELECT 1 FROM visitor_ids v WHERE v.visitor_id = de.visitor_id))
       + (SELECT COUNT(*) FROM dbo.experiments e WHERE e.visitor_id IS NOT NULL AND LTRIM(RTRIM(e.visitor_id)) <> N'' AND NOT EXISTS (SELECT 1 FROM visitor_ids v WHERE v.visitor_id = e.visitor_id)) AS INT)
UNION ALL
SELECT N'Invalid or blank country',
    CAST((SELECT COUNT(*) FROM dbo.visitors WHERE country IS NULL OR LTRIM(RTRIM(country)) COLLATE Latin1_General_CS_AS NOT IN (N'United States', N'United Kingdom', N'United Arab Emirates', N'India', N'Canada', N'Germany')) AS INT)
UNION ALL
SELECT N'Non-standard lead source labels',
    CAST((SELECT COUNT(*) FROM dbo.visitors WHERE lead_source IS NULL OR LTRIM(RTRIM(lead_source)) COLLATE Latin1_General_CS_AS NOT IN (N'Organic Search', N'Paid Search', N'LinkedIn Ads', N'Referral', N'Webinar', N'Direct')) AS INT)
UNION ALL
SELECT N'Non-approved conversation status values',
    CAST((SELECT COUNT(*) FROM dbo.conversations WHERE conversation_status IS NULL OR LTRIM(RTRIM(conversation_status)) COLLATE Latin1_General_CS_AS NOT IN (N'Started', N'Qualified', N'Disqualified', N'Unresponsive')) AS INT)
UNION ALL
SELECT N'Non-standard demo status values',
    CAST((SELECT COUNT(*) FROM dbo.demos WHERE demo_status IS NULL OR LTRIM(RTRIM(demo_status)) COLLATE Latin1_General_CS_AS NOT IN (N'Completed', N'No Show', N'Cancelled')) AS INT)
UNION ALL
SELECT N'Duplicate demo records',
    CAST((SELECT COALESCE(SUM(record_count - 1), 0) FROM (SELECT COUNT(*) AS record_count FROM dbo.demos GROUP BY demo_id HAVING COUNT(*) > 1) x) AS INT)
UNION ALL
SELECT N'no_show_flag contradicts demo_status',
    CAST((SELECT COUNT(*) FROM dbo.demos WHERE (LOWER(LTRIM(RTRIM(demo_status))) IN (N'no show', N'no_show', N'missed') AND ISNULL(no_show_flag, 0) = 0)
        OR (LOWER(LTRIM(RTRIM(demo_status))) NOT IN (N'no show', N'no_show', N'missed') AND ISNULL(no_show_flag, 0) = 1)) AS INT)
UNION ALL
SELECT N'qualified_flag contradicts conversation_status',
    CAST((SELECT COUNT(*) FROM dbo.conversations WHERE ISNULL(qualified_flag, 0) <> CASE WHEN LOWER(LTRIM(RTRIM(conversation_status))) IN (N'qualified', N'booked') THEN 1 ELSE 0 END) AS INT)
UNION ALL
SELECT N'Demo scheduled before its conversation',
    CAST((SELECT COUNT(*) FROM deduped_demos d JOIN conversation_times c ON d.visitor_id = c.visitor_id
          WHERE d.duplicate_rank = 1 AND TRY_CONVERT(DATETIME2(0), d.demo_scheduled_at) < c.first_conversation_at) AS INT)
UNION ALL
SELECT N'Deal closed before its demo date',
    CAST((SELECT COUNT(*) FROM dbo.deals de JOIN demo_times d ON de.visitor_id = d.visitor_id
          WHERE TRY_CONVERT(DATE, de.close_date) < CAST(d.first_demo_at AS DATE)) AS INT)
UNION ALL
SELECT N'Future visitor or demo dates',
    CAST((SELECT COUNT(*) FROM dbo.visitors WHERE TRY_CONVERT(DATETIME2(0), visit_date) > @as_of_date)
       + (SELECT COUNT(*) FROM dbo.conversations WHERE TRY_CONVERT(DATETIME2(0), conversation_started_at) > @as_of_date)
       + (SELECT COUNT(*) FROM dbo.demos WHERE TRY_CONVERT(DATETIME2(0), demo_scheduled_at) > @as_of_date)
       + (SELECT COUNT(*) FROM dbo.deals WHERE TRY_CONVERT(DATE, close_date) > CAST(@as_of_date AS DATE)) AS INT)
UNION ALL
SELECT N'Closed won deals with null or negative value',
    CAST((SELECT COUNT(*) FROM dbo.deals WHERE deal_status COLLATE Latin1_General_CS_AS = N'Closed Won' AND (deal_value IS NULL OR deal_value <= 0)) AS INT)
UNION ALL
SELECT N'Experiment variants outside A/B',
    CAST((SELECT COUNT(*) FROM dbo.experiments WHERE variant IS NULL OR LTRIM(RTRIM(variant)) COLLATE Latin1_General_CS_AS NOT IN (N'A', N'B')) AS INT)
UNION ALL
SELECT N'High-intent visitors with no conversation',
    CAST((SELECT COUNT(*) FROM dbo.visitors v WHERE v.intent_score >= 75
          AND TRY_CONVERT(DATETIME2(0), v.visit_date) <= @as_of_date
          AND NOT EXISTS (SELECT 1 FROM valid_conversations c WHERE c.visitor_id = v.visitor_id)) AS INT);


/*
Section 3: Weekly trend reconciliation

The Python weekly output groups reporting visitors by visit week and counts
conversations, demos, wins and revenue. The totals below must equal the KPI
values in Section 1.
*/
WITH valid_visitors AS (
    SELECT
        LTRIM(RTRIM(visitor_id)) AS visitor_id,
        TRY_CONVERT(DATETIME2(0), visit_date) AS visit_date,
        intent_score
    FROM dbo.visitors
    WHERE TRY_CONVERT(DATETIME2(0), visit_date) <= @as_of_date
      AND visitor_id IS NOT NULL
      AND LTRIM(RTRIM(visitor_id)) <> N''
),
valid_conversations AS (
    SELECT DISTINCT LTRIM(RTRIM(c.visitor_id)) AS visitor_id
    FROM dbo.conversations c
    JOIN valid_visitors v ON LTRIM(RTRIM(c.visitor_id)) = v.visitor_id
    WHERE TRY_CONVERT(DATETIME2(0), c.conversation_started_at) <= @as_of_date
),
deduped_demos AS (
    SELECT d.*, ROW_NUMBER() OVER (PARTITION BY demo_id ORDER BY demo_id) AS duplicate_rank
    FROM dbo.demos d
),
valid_demos AS (
    SELECT DISTINCT LTRIM(RTRIM(d.visitor_id)) AS visitor_id
    FROM deduped_demos d
    JOIN valid_visitors v ON LTRIM(RTRIM(d.visitor_id)) = v.visitor_id
    WHERE d.duplicate_rank = 1
      AND TRY_CONVERT(DATETIME2(0), d.demo_scheduled_at) <= @as_of_date
),
valid_deals AS (
    SELECT
        LTRIM(RTRIM(de.visitor_id)) AS visitor_id,
        MAX(CASE WHEN de.deal_status COLLATE Latin1_General_CS_AS = N'Closed Won' THEN 1 ELSE 0 END) AS is_closed_won,
        SUM(CASE WHEN de.deal_status COLLATE Latin1_General_CS_AS = N'Closed Won' AND TRY_CONVERT(DECIMAL(12, 2), de.deal_value) > 0
                 THEN TRY_CONVERT(DECIMAL(12, 2), de.deal_value) ELSE 0 END) AS won_revenue
    FROM dbo.deals de
    JOIN valid_visitors v ON LTRIM(RTRIM(de.visitor_id)) = v.visitor_id
    WHERE TRY_CONVERT(DATE, de.close_date) <= CAST(@as_of_date AS DATE)
    GROUP BY LTRIM(RTRIM(de.visitor_id))
),
base AS (
    SELECT
        v.visitor_id,
        v.intent_score,
        CASE WHEN c.visitor_id IS NOT NULL THEN 1 ELSE 0 END AS has_conversation,
        CASE WHEN d.visitor_id IS NOT NULL THEN 1 ELSE 0 END AS has_demo,
        CASE WHEN de.is_closed_won = 1 THEN 1 ELSE 0 END AS is_won,
        ISNULL(de.won_revenue, 0) AS won_revenue
    FROM valid_visitors v
    LEFT JOIN valid_conversations c ON v.visitor_id = c.visitor_id
    LEFT JOIN valid_demos d ON v.visitor_id = d.visitor_id
    LEFT JOIN valid_deals de ON v.visitor_id = de.visitor_id
)
SELECT
    COUNT(*) AS weekly_visitors_total,
    SUM(CASE WHEN intent_score >= 75 AND has_conversation = 0 THEN 1 ELSE 0 END) AS high_intent_no_followup_total,
    SUM(has_conversation) AS weekly_conversations_total,
    SUM(has_demo) AS weekly_demos_total,
    SUM(is_won) AS weekly_wins_total,
    SUM(won_revenue) AS weekly_revenue_total
FROM base;


/*
Section 4: Reproduce data/outputs/lead_source_performance.csv

The lead source is standardised the same way the Python cleaning layer
standardises it, so revenue is not split across casing variants.
*/
WITH valid_visitors AS (
    SELECT
        LTRIM(RTRIM(v.visitor_id)) AS visitor_id,
        CASE
            WHEN LOWER(LTRIM(RTRIM(v.lead_source))) IN (N'organic search') THEN N'Organic Search'
            WHEN LOWER(LTRIM(RTRIM(v.lead_source))) IN (N'paid search') THEN N'Paid Search'
            WHEN LOWER(LTRIM(RTRIM(v.lead_source))) IN (N'linkedin ads') THEN N'LinkedIn Ads'
            WHEN LOWER(LTRIM(RTRIM(v.lead_source))) IN (N'referral') THEN N'Referral'
            WHEN LOWER(LTRIM(RTRIM(v.lead_source))) IN (N'webinar') THEN N'Webinar'
            WHEN LOWER(LTRIM(RTRIM(v.lead_source))) IN (N'direct') THEN N'Direct'
            ELSE LTRIM(RTRIM(v.lead_source))
        END AS lead_source
    FROM dbo.visitors v
    WHERE TRY_CONVERT(DATETIME2(0), v.visit_date) <= @as_of_date
      AND v.visitor_id IS NOT NULL
      AND LTRIM(RTRIM(v.visitor_id)) <> N''
),
valid_conversations AS (
    SELECT DISTINCT LTRIM(RTRIM(c.visitor_id)) AS visitor_id
    FROM dbo.conversations c
    JOIN valid_visitors v ON LTRIM(RTRIM(c.visitor_id)) = v.visitor_id
    WHERE TRY_CONVERT(DATETIME2(0), c.conversation_started_at) <= @as_of_date
),
deduped_demos AS (
    SELECT d.*, ROW_NUMBER() OVER (PARTITION BY demo_id ORDER BY demo_id) AS duplicate_rank
    FROM dbo.demos d
),
valid_demos AS (
    SELECT DISTINCT LTRIM(RTRIM(d.visitor_id)) AS visitor_id
    FROM deduped_demos d
    JOIN valid_visitors v ON LTRIM(RTRIM(d.visitor_id)) = v.visitor_id
    WHERE d.duplicate_rank = 1
      AND TRY_CONVERT(DATETIME2(0), d.demo_scheduled_at) <= @as_of_date
),
valid_deals AS (
    SELECT
        LTRIM(RTRIM(de.visitor_id)) AS visitor_id,
        MAX(CASE WHEN de.deal_status COLLATE Latin1_General_CS_AS = N'Closed Won' THEN 1 ELSE 0 END) AS is_closed_won,
        SUM(CASE WHEN de.deal_status COLLATE Latin1_General_CS_AS = N'Closed Won' AND TRY_CONVERT(DECIMAL(12, 2), de.deal_value) > 0
                 THEN TRY_CONVERT(DECIMAL(12, 2), de.deal_value) ELSE 0 END) AS won_revenue
    FROM dbo.deals de
    JOIN valid_visitors v ON LTRIM(RTRIM(de.visitor_id)) = v.visitor_id
    WHERE TRY_CONVERT(DATE, de.close_date) <= CAST(@as_of_date AS DATE)
    GROUP BY LTRIM(RTRIM(de.visitor_id))
),
base AS (
    SELECT
        v.visitor_id,
        v.lead_source,
        CASE WHEN c.visitor_id IS NOT NULL THEN 1 ELSE 0 END AS has_conversation,
        CASE WHEN d.visitor_id IS NOT NULL THEN 1 ELSE 0 END AS has_demo,
        CASE WHEN de.is_closed_won = 1 THEN 1 ELSE 0 END AS is_closed_won,
        ISNULL(de.won_revenue, 0) AS won_revenue
    FROM valid_visitors v
    LEFT JOIN valid_conversations c ON v.visitor_id = c.visitor_id
    LEFT JOIN valid_demos d ON v.visitor_id = d.visitor_id
    LEFT JOIN valid_deals de ON v.visitor_id = de.visitor_id
)
SELECT
    lead_source,
    COUNT(DISTINCT visitor_id) AS visitors,
    SUM(has_conversation) AS visitors_with_conversation,
    SUM(has_demo) AS visitors_with_demo,
    SUM(is_closed_won) AS closed_won_deals,
    SUM(won_revenue) AS won_revenue,
    ROUND(1.0 * SUM(has_conversation) / NULLIF(COUNT(DISTINCT visitor_id), 0), 4) AS visitor_to_conversation_rate,
    ROUND(1.0 * SUM(is_closed_won) / NULLIF(SUM(has_demo), 0), 4) AS demo_to_close_won_rate
FROM base
GROUP BY lead_source
ORDER BY won_revenue DESC, visitors DESC;
