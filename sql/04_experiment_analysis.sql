/*
Simple A/B experiment analysis for Visitor -> Conversation -> Demo -> Close.

SQL dialect: SQL Server / T-SQL.

This is descriptive analysis only. It compares observed outcomes by variant,
but it does not prove statistical significance or causality.

Invalid assignment records should be excluded or reviewed before trusting
experiment results.
*/

-- Experiment outcome comparison by variant.
-- Mental model: create one row per assigned visitor first, then calculate rates.
WITH valid_assignments AS (
    SELECT DISTINCT
        LTRIM(RTRIM(visitor_id)) AS visitor_id,
        LTRIM(RTRIM(variant)) AS variant
    FROM dbo.experiments
    WHERE variant IS NOT NULL
      AND LTRIM(RTRIM(variant)) IN (N'A', N'B')
      AND visitor_id IS NOT NULL
      AND LTRIM(RTRIM(visitor_id)) <> N''
),
conversation_by_visitor AS (
    SELECT
        LTRIM(RTRIM(visitor_id)) AS visitor_id,
        1 AS has_conversation
    FROM dbo.conversations
    WHERE visitor_id IS NOT NULL
      AND LTRIM(RTRIM(visitor_id)) <> N''
    GROUP BY LTRIM(RTRIM(visitor_id))
),
demo_by_visitor AS (
    SELECT
        LTRIM(RTRIM(visitor_id)) AS visitor_id,
        1 AS has_demo
    FROM dbo.demos
    WHERE visitor_id IS NOT NULL
      AND LTRIM(RTRIM(visitor_id)) <> N''
    GROUP BY LTRIM(RTRIM(visitor_id))
),
deal_by_visitor AS (
    SELECT
        LTRIM(RTRIM(visitor_id)) AS visitor_id,
        MAX(CASE WHEN deal_status = N'Closed Won' THEN 1 ELSE 0 END) AS is_closed_won,
        SUM(CASE WHEN deal_status = N'Closed Won' AND deal_value > 0 THEN deal_value ELSE 0 END) AS won_revenue
    FROM dbo.deals
    WHERE visitor_id IS NOT NULL
      AND LTRIM(RTRIM(visitor_id)) <> N''
    GROUP BY LTRIM(RTRIM(visitor_id))
),
visitor_outcomes AS (
    SELECT
        a.variant,
        a.visitor_id,
        ISNULL(c.has_conversation, 0) AS has_conversation,
        ISNULL(d.has_demo, 0) AS has_demo,
        ISNULL(de.is_closed_won, 0) AS is_closed_won,
        ISNULL(de.won_revenue, 0) AS won_revenue
    FROM valid_assignments a
    LEFT JOIN conversation_by_visitor c
        ON a.visitor_id = c.visitor_id
    LEFT JOIN demo_by_visitor d
        ON a.visitor_id = d.visitor_id
    LEFT JOIN deal_by_visitor de
        ON a.visitor_id = de.visitor_id
)
SELECT
    variant,
    COUNT(*) AS assigned_visitors,
    SUM(has_conversation) AS visitors_with_conversation,
    SUM(has_demo) AS visitors_with_demo,
    SUM(is_closed_won) AS closed_won_deals,
    SUM(won_revenue) AS won_revenue,
    ROUND(1.0 * SUM(has_conversation) / NULLIF(COUNT(*), 0), 4) AS conversation_rate,
    ROUND(1.0 * SUM(has_demo) / NULLIF(COUNT(*), 0), 4) AS demo_rate,
    ROUND(1.0 * SUM(is_closed_won) / NULLIF(COUNT(*), 0), 4) AS win_rate,
    ROUND(1.0 * SUM(won_revenue) / NULLIF(COUNT(*), 0), 2) AS revenue_per_assigned_visitor
FROM visitor_outcomes
GROUP BY variant
ORDER BY variant;

-- Experiment assignment records to review before trusting the A/B results.
-- These records have invalid variants, missing variants, or missing visitor IDs.
SELECT
    experiment_id,
    experiment_name,
    visitor_id,
    variant,
    assigned_at,
    CASE
        WHEN visitor_id IS NULL OR LTRIM(RTRIM(visitor_id)) = N'' THEN N'Missing visitor_id'
        WHEN variant IS NULL OR LTRIM(RTRIM(variant)) = N'' THEN N'Missing variant'
        WHEN LTRIM(RTRIM(variant)) NOT IN (N'A', N'B') THEN N'Invalid variant'
        ELSE N'Review'
    END AS review_reason
FROM dbo.experiments
WHERE visitor_id IS NULL
   OR LTRIM(RTRIM(visitor_id)) = N''
   OR variant IS NULL
   OR LTRIM(RTRIM(variant)) = N''
   OR LTRIM(RTRIM(variant)) NOT IN (N'A', N'B')
ORDER BY review_reason, assigned_at, experiment_id;
