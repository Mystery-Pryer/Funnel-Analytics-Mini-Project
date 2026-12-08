/*
Funnel KPI queries for Visitor -> Conversation -> Demo -> Close.

SQL dialect: SQL Server / T-SQL.
Mental model: create one row per visitor first, then calculate counts and rates.

Reporting cutoff: 2026-04-30.
The rules below match scripts/preprocess_funnel_data.py exactly, so the SQL
results and the saved Python outputs should agree. See
sql/05_reconcile_python_outputs.sql for the side-by-side reconciliation.
*/

DECLARE @as_of_date DATETIME2(0) = '2026-04-30 00:00:00';

-- Overall funnel KPI summary.
WITH valid_visitors AS (
    -- Rule 1: a visitor counts only if the visit happened on or before the cutoff.
    SELECT DISTINCT visitor_id
    FROM dbo.visitors
    WHERE TRY_CONVERT(DATETIME2(0), visit_date) <= @as_of_date
      AND visitor_id IS NOT NULL
      AND LTRIM(RTRIM(visitor_id)) <> N''
),
valid_conversations AS (
    -- Rule 2: a conversation counts only if it links to a valid visitor and
    -- happened on or before the cutoff.
    SELECT DISTINCT LTRIM(RTRIM(c.visitor_id)) AS visitor_id
    FROM dbo.conversations c
    JOIN valid_visitors v ON LTRIM(RTRIM(c.visitor_id)) = v.visitor_id
    WHERE TRY_CONVERT(DATETIME2(0), c.conversation_started_at) <= @as_of_date
),
deduped_demos AS (
    -- Rule 3: demo_id identifies one demo event, so only the first row per
    -- demo_id is the real event and later copies are redundant.
    SELECT
        d.*,
        ROW_NUMBER() OVER (PARTITION BY demo_id ORDER BY demo_id) AS duplicate_rank
    FROM dbo.demos d
),
valid_demos AS (
    -- Rule 4: a demo counts only if it links to a valid visitor, happened on
    -- or before the cutoff, and is not a redundant copy.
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
    -- Rule 5: a deal counts only if it links to a valid visitor and closed on
    -- or before the cutoff.
    SELECT
        LTRIM(RTRIM(de.visitor_id)) AS visitor_id,
        de.deal_status,
        TRY_CONVERT(DECIMAL(12, 2), de.deal_value) AS deal_value,
        CASE
            WHEN de.deal_status = N'Closed Won'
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
        (SELECT COUNT(DISTINCT visitor_id) FROM valid_deals WHERE deal_status = N'Closed Won') AS closed_won_deals,
        (SELECT COUNT(DISTINCT visitor_id) FROM valid_deals WHERE deal_status = N'Closed Won' AND revenue_value_clean > 0) AS closed_won_deals_valid_value,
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


-- Funnel performance by lead source.
-- Note: the raw lead source is standardised in the same way the Python
-- cleaning layer standardises it, so revenue is not split across casing
-- variants of the same source.
-- A win is any closed-won deal. Revenue only counts the deals that also carry
-- a usable value, which is why the two can differ.
WITH valid_visitors AS (
    SELECT DISTINCT visitor_id
    FROM dbo.visitors
    WHERE TRY_CONVERT(DATETIME2(0), visit_date) <= @as_of_date
      AND visitor_id IS NOT NULL
      AND LTRIM(RTRIM(visitor_id)) <> N''
),
conversation_by_visitor AS (
    SELECT DISTINCT LTRIM(RTRIM(c.visitor_id)) AS visitor_id
    FROM dbo.conversations c
    JOIN valid_visitors vv ON LTRIM(RTRIM(c.visitor_id)) = vv.visitor_id
    WHERE TRY_CONVERT(DATETIME2(0), c.conversation_started_at) <= @as_of_date
),
deduped_demos AS (
    SELECT d.*, ROW_NUMBER() OVER (PARTITION BY demo_id ORDER BY demo_id) AS duplicate_rank
    FROM dbo.demos d
),
demo_by_visitor AS (
    SELECT
        LTRIM(RTRIM(d.visitor_id)) AS visitor_id,
        MAX(CASE WHEN TRY_CONVERT(DATETIME2(0), d.demo_scheduled_at) <= @as_of_date THEN 1 ELSE 0 END) AS has_demo
    FROM deduped_demos d
    JOIN valid_visitors vv ON LTRIM(RTRIM(d.visitor_id)) = vv.visitor_id
    WHERE d.duplicate_rank = 1
    GROUP BY LTRIM(RTRIM(d.visitor_id))
),
deal_by_visitor AS (
    SELECT
        LTRIM(RTRIM(de.visitor_id)) AS visitor_id,
        MAX(CASE WHEN de.deal_status COLLATE Latin1_General_CS_AS = N'Closed Won' THEN 1 ELSE 0 END) AS is_closed_won,
        SUM(CASE WHEN de.deal_status COLLATE Latin1_General_CS_AS = N'Closed Won'
                  AND TRY_CONVERT(DECIMAL(12, 2), de.deal_value) > 0
                 THEN TRY_CONVERT(DECIMAL(12, 2), de.deal_value) ELSE 0 END) AS won_revenue
    FROM dbo.deals de
    JOIN valid_visitors vv ON LTRIM(RTRIM(de.visitor_id)) = vv.visitor_id
    WHERE TRY_CONVERT(DATE, de.close_date) <= CAST(@as_of_date AS DATE)
    GROUP BY LTRIM(RTRIM(de.visitor_id))
),
base AS (
    SELECT
        v.visitor_id,
        CASE
            WHEN LOWER(LTRIM(RTRIM(v.lead_source))) IN (N'organic search') THEN N'Organic Search'
            WHEN LOWER(LTRIM(RTRIM(v.lead_source))) IN (N'paid search') THEN N'Paid Search'
            WHEN LOWER(LTRIM(RTRIM(v.lead_source))) IN (N'linkedin ads') THEN N'LinkedIn Ads'
            WHEN LOWER(LTRIM(RTRIM(v.lead_source))) IN (N'referral') THEN N'Referral'
            WHEN LOWER(LTRIM(RTRIM(v.lead_source))) IN (N'webinar') THEN N'Webinar'
            WHEN LOWER(LTRIM(RTRIM(v.lead_source))) IN (N'direct') THEN N'Direct'
            ELSE LTRIM(RTRIM(v.lead_source))
        END AS lead_source,
        ISNULL(c.visitor_id, N'') AS conversation_key,
        ISNULL(d.has_demo, 0) AS has_demo,
        ISNULL(de.is_closed_won, 0) AS is_closed_won,
        ISNULL(de.won_revenue, 0) AS won_revenue
    FROM dbo.visitors v
    JOIN valid_visitors vv ON v.visitor_id = vv.visitor_id
    LEFT JOIN conversation_by_visitor c ON v.visitor_id = c.visitor_id
    LEFT JOIN demo_by_visitor d ON v.visitor_id = d.visitor_id
    LEFT JOIN deal_by_visitor de ON v.visitor_id = de.visitor_id
)
SELECT
    lead_source,
    COUNT(DISTINCT visitor_id) AS visitors,
    COUNT(DISTINCT CASE WHEN conversation_key <> N'' THEN visitor_id END) AS visitors_with_conversation,
    COUNT(DISTINCT CASE WHEN has_demo = 1 THEN visitor_id END) AS visitors_with_demo,
    COUNT(DISTINCT CASE WHEN is_closed_won = 1 THEN visitor_id END) AS closed_won_deals,
    SUM(won_revenue) AS won_revenue,
    ROUND(1.0 * COUNT(DISTINCT CASE WHEN conversation_key <> N'' THEN visitor_id END) / NULLIF(COUNT(DISTINCT visitor_id), 0), 4) AS visitor_to_conversation_rate,
    ROUND(1.0 * COUNT(DISTINCT CASE WHEN is_closed_won = 1 THEN visitor_id END) / NULLIF(COUNT(DISTINCT CASE WHEN has_demo = 1 THEN visitor_id END), 0), 4) AS demo_to_close_won_rate
FROM base
GROUP BY lead_source
ORDER BY won_revenue DESC, visitors DESC;


-- Funnel performance by device type.
WITH valid_visitors AS (
    SELECT DISTINCT visitor_id
    FROM dbo.visitors
    WHERE TRY_CONVERT(DATETIME2(0), visit_date) <= @as_of_date
      AND visitor_id IS NOT NULL
      AND LTRIM(RTRIM(visitor_id)) <> N''
),
conversation_by_visitor AS (
    SELECT DISTINCT LTRIM(RTRIM(visitor_id)) AS visitor_id
    FROM dbo.conversations
    WHERE TRY_CONVERT(DATETIME2(0), conversation_started_at) <= @as_of_date
),
deduped_demos AS (
    SELECT d.*, ROW_NUMBER() OVER (PARTITION BY demo_id ORDER BY demo_id) AS duplicate_rank
    FROM dbo.demos d
),
demo_by_visitor AS (
    SELECT
        LTRIM(RTRIM(visitor_id)) AS visitor_id,
        MAX(CASE WHEN LOWER(LTRIM(RTRIM(demo_status))) IN (N'completed', N'done') THEN 1 ELSE 0 END) AS has_completed_demo
    FROM deduped_demos
    WHERE duplicate_rank = 1
      AND TRY_CONVERT(DATETIME2(0), demo_scheduled_at) <= @as_of_date
    GROUP BY LTRIM(RTRIM(visitor_id))
),
deal_by_visitor AS (
    SELECT
        LTRIM(RTRIM(visitor_id)) AS visitor_id,
        MAX(CASE WHEN deal_status = N'Closed Won' THEN 1 ELSE 0 END) AS is_closed_won
    FROM dbo.deals
    WHERE TRY_CONVERT(DATE, close_date) <= CAST(@as_of_date AS DATE)
    GROUP BY LTRIM(RTRIM(visitor_id))
),
base AS (
    SELECT
        v.visitor_id,
        v.device_type,
        ISNULL(c.visitor_id, N'') AS conversation_key,
        ISNULL(d.has_completed_demo, 0) AS has_completed_demo,
        ISNULL(de.is_closed_won, 0) AS is_closed_won
    FROM dbo.visitors v
    JOIN valid_visitors vv ON v.visitor_id = vv.visitor_id
    LEFT JOIN conversation_by_visitor c ON v.visitor_id = c.visitor_id
    LEFT JOIN demo_by_visitor d ON v.visitor_id = d.visitor_id
    LEFT JOIN deal_by_visitor de ON v.visitor_id = de.visitor_id
)
SELECT
    device_type,
    COUNT(DISTINCT visitor_id) AS visitors,
    COUNT(DISTINCT CASE WHEN conversation_key <> N'' THEN visitor_id END) AS visitors_with_conversation,
    COUNT(DISTINCT CASE WHEN has_completed_demo = 1 THEN visitor_id END) AS visitors_with_completed_demo,
    COUNT(DISTINCT CASE WHEN is_closed_won = 1 THEN visitor_id END) AS closed_won_deals,
    ROUND(1.0 * COUNT(DISTINCT CASE WHEN conversation_key <> N'' THEN visitor_id END) / NULLIF(COUNT(DISTINCT visitor_id), 0), 4) AS visitor_to_conversation_rate,
    ROUND(1.0 * COUNT(DISTINCT CASE WHEN is_closed_won = 1 THEN visitor_id END) / NULLIF(COUNT(DISTINCT CASE WHEN has_completed_demo = 1 THEN visitor_id END), 0), 4) AS demo_to_close_won_rate
FROM base
GROUP BY device_type
ORDER BY visitors DESC;
