/*
Funnel KPI queries for Visitor -> Conversation -> Demo -> Close.

SQL dialect: SQL Server / T-SQL.
Use raw tables loaded from CSV, or adapt names to cleaned tables if preferred.
*/

-- Overall funnel KPI summary.
-- Mental model: create one row per visitor first, then calculate counts and rates.
WITH conversation_by_visitor AS (
    SELECT
        visitor_id,
        1 AS has_conversation
    FROM dbo.conversations
    WHERE visitor_id IS NOT NULL AND LTRIM(RTRIM(visitor_id)) <> N''
    GROUP BY visitor_id
),
demo_by_visitor AS (
    SELECT
        visitor_id,
        1 AS has_demo,
        MAX(CASE WHEN LOWER(LTRIM(RTRIM(demo_status))) IN (N'completed', N'done') THEN 1 ELSE 0 END) AS has_completed_demo
    FROM dbo.demos
    WHERE visitor_id IS NOT NULL AND LTRIM(RTRIM(visitor_id)) <> N''
    GROUP BY visitor_id
),
deal_by_visitor AS (
    SELECT
        visitor_id,
        MAX(CASE WHEN deal_status = N'Closed Won' THEN 1 ELSE 0 END) AS is_closed_won,
        SUM(CASE WHEN deal_status = N'Closed Won' AND deal_value > 0 THEN deal_value ELSE 0 END) AS won_revenue
    FROM dbo.deals
    WHERE visitor_id IS NOT NULL AND LTRIM(RTRIM(visitor_id)) <> N''
    GROUP BY visitor_id
),
base AS (
    SELECT
        v.visitor_id,
        v.visit_date,
        v.lead_source,
        v.device_type,
        v.intent_score,
        ISNULL(c.has_conversation, 0) AS has_conversation,
        ISNULL(d.has_demo, 0) AS has_demo,
        ISNULL(d.has_completed_demo, 0) AS has_completed_demo,
        ISNULL(de.is_closed_won, 0) AS is_closed_won,
        ISNULL(de.won_revenue, 0) AS won_revenue
    FROM dbo.visitors v
    LEFT JOIN conversation_by_visitor c
        ON v.visitor_id = c.visitor_id
    LEFT JOIN demo_by_visitor d
        ON v.visitor_id = d.visitor_id
    LEFT JOIN deal_by_visitor de
        ON v.visitor_id = de.visitor_id
)
SELECT
    COUNT(*) AS visitors,
    SUM(has_conversation) AS visitors_with_conversation,
    SUM(has_demo) AS visitors_with_demo,
    SUM(has_completed_demo) AS visitors_with_completed_demo,
    SUM(is_closed_won) AS closed_won_deals,
    SUM(won_revenue) AS won_revenue,
    ROUND(1.0 * SUM(has_conversation) / NULLIF(COUNT(*), 0), 4) AS visitor_to_conversation_rate,
    ROUND(1.0 * SUM(has_demo) / NULLIF(SUM(has_conversation), 0), 4) AS conversation_to_demo_rate,
    ROUND(1.0 * SUM(has_completed_demo) / NULLIF(SUM(has_demo), 0), 4) AS demo_completion_rate,
    ROUND(1.0 * SUM(is_closed_won) / NULLIF(SUM(has_completed_demo), 0), 4) AS demo_to_close_won_rate
FROM base;

-- Funnel performance by lead source.
WITH conversation_by_visitor AS (
    SELECT visitor_id, 1 AS has_conversation
    FROM dbo.conversations
    WHERE visitor_id IS NOT NULL AND LTRIM(RTRIM(visitor_id)) <> N''
    GROUP BY visitor_id
),
demo_by_visitor AS (
    SELECT visitor_id, 1 AS has_demo
    FROM dbo.demos
    WHERE visitor_id IS NOT NULL AND LTRIM(RTRIM(visitor_id)) <> N''
    GROUP BY visitor_id
),
deal_by_visitor AS (
    SELECT
        visitor_id,
        MAX(CASE WHEN deal_status = N'Closed Won' THEN 1 ELSE 0 END) AS is_closed_won,
        SUM(CASE WHEN deal_status = N'Closed Won' AND deal_value > 0 THEN deal_value ELSE 0 END) AS won_revenue
    FROM dbo.deals
    WHERE visitor_id IS NOT NULL AND LTRIM(RTRIM(visitor_id)) <> N''
    GROUP BY visitor_id
),
base AS (
    SELECT
        v.visitor_id,
        LTRIM(RTRIM(v.lead_source)) AS lead_source,
        ISNULL(c.has_conversation, 0) AS has_conversation,
        ISNULL(d.has_demo, 0) AS has_demo,
        ISNULL(de.is_closed_won, 0) AS is_closed_won,
        ISNULL(de.won_revenue, 0) AS won_revenue
    FROM dbo.visitors v
    LEFT JOIN conversation_by_visitor c
        ON v.visitor_id = c.visitor_id
    LEFT JOIN demo_by_visitor d
        ON v.visitor_id = d.visitor_id
    LEFT JOIN deal_by_visitor de
        ON v.visitor_id = de.visitor_id
)
SELECT
    lead_source,
    COUNT(*) AS visitors,
    SUM(has_conversation) AS visitors_with_conversation,
    SUM(has_demo) AS visitors_with_demo,
    SUM(is_closed_won) AS closed_won_deals,
    SUM(won_revenue) AS won_revenue,
    ROUND(1.0 * SUM(has_conversation) / NULLIF(COUNT(*), 0), 4) AS visitor_to_conversation_rate,
    ROUND(1.0 * SUM(is_closed_won) / NULLIF(SUM(has_demo), 0), 4) AS demo_to_close_won_rate
FROM base
GROUP BY lead_source
ORDER BY won_revenue DESC, visitors DESC;

-- Funnel performance by device type.
WITH conversation_by_visitor AS (
    SELECT visitor_id, 1 AS has_conversation
    FROM dbo.conversations
    WHERE visitor_id IS NOT NULL AND LTRIM(RTRIM(visitor_id)) <> N''
    GROUP BY visitor_id
),
demo_by_visitor AS (
    SELECT visitor_id, 1 AS has_demo
    FROM dbo.demos
    WHERE visitor_id IS NOT NULL AND LTRIM(RTRIM(visitor_id)) <> N''
    GROUP BY visitor_id
),
deal_by_visitor AS (
    SELECT visitor_id, MAX(CASE WHEN deal_status = N'Closed Won' THEN 1 ELSE 0 END) AS is_closed_won
    FROM dbo.deals
    WHERE visitor_id IS NOT NULL AND LTRIM(RTRIM(visitor_id)) <> N''
    GROUP BY visitor_id
),
base AS (
    SELECT
        v.visitor_id,
        v.device_type,
        ISNULL(c.has_conversation, 0) AS has_conversation,
        ISNULL(d.has_demo, 0) AS has_demo,
        ISNULL(de.is_closed_won, 0) AS is_closed_won
    FROM dbo.visitors v
    LEFT JOIN conversation_by_visitor c ON v.visitor_id = c.visitor_id
    LEFT JOIN demo_by_visitor d ON v.visitor_id = d.visitor_id
    LEFT JOIN deal_by_visitor de ON v.visitor_id = de.visitor_id
)
SELECT
    device_type,
    COUNT(*) AS visitors,
    SUM(has_conversation) AS visitors_with_conversation,
    SUM(has_demo) AS visitors_with_demo,
    SUM(is_closed_won) AS closed_won_deals,
    ROUND(1.0 * SUM(has_conversation) / NULLIF(COUNT(*), 0), 4) AS visitor_to_conversation_rate,
    ROUND(1.0 * SUM(is_closed_won) / NULLIF(SUM(has_demo), 0), 4) AS demo_to_close_won_rate
FROM base
GROUP BY device_type
ORDER BY visitors DESC;

-- Weekly revenue-focused trend support.
WITH conversation_by_visitor AS (
    SELECT visitor_id, 1 AS has_conversation
    FROM dbo.conversations
    WHERE visitor_id IS NOT NULL AND LTRIM(RTRIM(visitor_id)) <> N''
    GROUP BY visitor_id
),
demo_by_visitor AS (
    SELECT visitor_id, 1 AS has_demo
    FROM dbo.demos
    WHERE visitor_id IS NOT NULL AND LTRIM(RTRIM(visitor_id)) <> N''
    GROUP BY visitor_id
),
deal_by_visitor AS (
    SELECT
        visitor_id,
        MAX(CASE WHEN deal_status = N'Closed Won' THEN 1 ELSE 0 END) AS is_closed_won,
        SUM(CASE WHEN deal_status = N'Closed Won' AND deal_value > 0 THEN deal_value ELSE 0 END) AS won_revenue
    FROM dbo.deals
    WHERE visitor_id IS NOT NULL AND LTRIM(RTRIM(visitor_id)) <> N''
    GROUP BY visitor_id
),
base AS (
    SELECT
        v.visitor_id,
        DATEADD(WEEK, DATEDIFF(WEEK, 0, CAST(v.visit_date AS DATE)), 0) AS visit_week_start,
        CASE WHEN v.intent_score >= 75 THEN 1 ELSE 0 END AS is_high_intent,
        ISNULL(c.has_conversation, 0) AS has_conversation,
        ISNULL(d.has_demo, 0) AS has_demo,
        ISNULL(de.is_closed_won, 0) AS is_closed_won,
        ISNULL(de.won_revenue, 0) AS won_revenue
    FROM dbo.visitors v
    LEFT JOIN conversation_by_visitor c ON v.visitor_id = c.visitor_id
    LEFT JOIN demo_by_visitor d ON v.visitor_id = d.visitor_id
    LEFT JOIN deal_by_visitor de ON v.visitor_id = de.visitor_id
)
SELECT
    visit_week_start,
    COUNT(*) AS visitors,
    SUM(is_high_intent) AS high_intent_visitors,
    SUM(CASE WHEN is_high_intent = 1 AND has_conversation = 1 THEN 1 ELSE 0 END) AS high_intent_with_conversation,
    SUM(CASE WHEN is_high_intent = 1 AND has_conversation = 0 THEN 1 ELSE 0 END) AS high_intent_no_followup,
    SUM(has_conversation) AS visitors_with_conversation,
    SUM(has_demo) AS visitors_with_demo,
    SUM(is_closed_won) AS closed_won_deals,
    SUM(won_revenue) AS won_revenue
FROM base
GROUP BY visit_week_start
ORDER BY visit_week_start;
