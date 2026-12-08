/*
A/B experiment analysis for Visitor -> Conversation -> Demo -> Close.

SQL dialect: SQL Server / T-SQL.

This is descriptive analysis only. It compares observed outcomes by variant,
but it does not prove statistical significance or causality.

The rules below match scripts/preprocess_funnel_data.py exactly:
- reporting cutoff 2026-04-30
- an assignment is usable only when the variant is A or B and the visitor
  exists inside the reporting window
- every usable visitor is counted once per variant
- a win is any closed-won deal; revenue only counts the deals that also
  carry a usable value
*/

DECLARE @as_of_date DATETIME2(0) = '2026-04-30 00:00:00';

-- Experiment outcome comparison by variant.
-- Mental model: create one row per visitor and variant first, then count.
WITH valid_visitors AS (
    SELECT DISTINCT visitor_id
    FROM dbo.visitors
    WHERE TRY_CONVERT(DATETIME2(0), visit_date) <= @as_of_date
      AND visitor_id IS NOT NULL
      AND LTRIM(RTRIM(visitor_id)) <> N''
),
usable_assignments AS (
    SELECT DISTINCT
        LTRIM(RTRIM(e.visitor_id)) AS visitor_id,
        LTRIM(RTRIM(e.variant)) AS variant
    FROM dbo.experiments e
    JOIN valid_visitors v ON LTRIM(RTRIM(e.visitor_id)) = v.visitor_id
    WHERE e.variant IS NOT NULL
      AND LTRIM(RTRIM(e.variant)) COLLATE Latin1_General_CS_AS IN (N'A', N'B')
      AND e.visitor_id IS NOT NULL
      AND LTRIM(RTRIM(e.visitor_id)) <> N''
),
conversation_by_visitor AS (
    SELECT DISTINCT LTRIM(RTRIM(c.visitor_id)) AS visitor_id
    FROM dbo.conversations c
    JOIN valid_visitors v ON LTRIM(RTRIM(c.visitor_id)) = v.visitor_id
    WHERE TRY_CONVERT(DATETIME2(0), c.conversation_started_at) <= @as_of_date
),
deduped_demos AS (
    SELECT d.*, ROW_NUMBER() OVER (PARTITION BY demo_id ORDER BY demo_id) AS duplicate_rank
    FROM dbo.demos d
),
demo_by_visitor AS (
    SELECT DISTINCT LTRIM(RTRIM(d.visitor_id)) AS visitor_id
    FROM deduped_demos d
    JOIN valid_visitors v ON LTRIM(RTRIM(d.visitor_id)) = v.visitor_id
    WHERE d.duplicate_rank = 1
      AND TRY_CONVERT(DATETIME2(0), d.demo_scheduled_at) <= @as_of_date
),
deal_by_visitor AS (
    SELECT
        LTRIM(RTRIM(de.visitor_id)) AS visitor_id,
        MAX(CASE WHEN de.deal_status COLLATE Latin1_General_CS_AS = N'Closed Won' THEN 1 ELSE 0 END) AS is_closed_won,
        SUM(CASE WHEN de.deal_status COLLATE Latin1_General_CS_AS = N'Closed Won'
                  AND TRY_CONVERT(DECIMAL(12, 2), de.deal_value) > 0
                 THEN TRY_CONVERT(DECIMAL(12, 2), de.deal_value) ELSE 0 END) AS won_revenue
    FROM dbo.deals de
    JOIN valid_visitors v ON LTRIM(RTRIM(de.visitor_id)) = v.visitor_id
    WHERE TRY_CONVERT(DATE, de.close_date) <= CAST(@as_of_date AS DATE)
    GROUP BY LTRIM(RTRIM(de.visitor_id))
),
visitor_outcomes AS (
    SELECT
        a.variant,
        a.visitor_id,
        CASE WHEN c.visitor_id IS NOT NULL THEN 1 ELSE 0 END AS has_conversation,
        CASE WHEN d.visitor_id IS NOT NULL THEN 1 ELSE 0 END AS has_demo,
        CASE WHEN de.is_closed_won = 1 THEN 1 ELSE 0 END AS is_closed_won,
        ISNULL(de.won_revenue, 0) AS won_revenue
    FROM usable_assignments a
    LEFT JOIN conversation_by_visitor c ON a.visitor_id = c.visitor_id
    LEFT JOIN demo_by_visitor d ON a.visitor_id = d.visitor_id
    LEFT JOIN deal_by_visitor de ON a.visitor_id = de.visitor_id
),
per_variant AS (
    SELECT
        variant,
        COUNT(DISTINCT visitor_id) AS assigned_visitors,
        SUM(has_conversation) AS visitors_with_conversation,
        SUM(has_demo) AS visitors_with_demo,
        SUM(is_closed_won) AS closed_won_deals,
        SUM(won_revenue) AS won_revenue
    FROM visitor_outcomes
    GROUP BY variant
)
SELECT
    p.variant,
    p.assigned_visitors,
    p.visitors_with_conversation,
    p.visitors_with_demo,
    p.closed_won_deals,
    p.won_revenue,
    ROUND(1.0 * p.visitors_with_conversation / NULLIF(p.assigned_visitors, 0), 4) AS conversation_rate,
    ROUND(1.0 * p.visitors_with_demo / NULLIF(p.assigned_visitors, 0), 4) AS demo_rate,
    ROUND(1.0 * p.closed_won_deals / NULLIF(p.assigned_visitors, 0), 4) AS win_rate,
    ROUND(1.0 * p.won_revenue / NULLIF(p.assigned_visitors, 0), 2) AS revenue_per_assigned_visitor,
    (
        SELECT COUNT(*)
        FROM dbo.experiments e
        WHERE LTRIM(RTRIM(e.variant)) = p.variant
    ) - p.assigned_visitors AS excluded_assignments
FROM per_variant p
ORDER BY p.variant;


-- Assignment audit: every raw assignment row is accounted for exactly once.
WITH valid_visitors AS (
    SELECT DISTINCT visitor_id
    FROM dbo.visitors
    WHERE TRY_CONVERT(DATETIME2(0), visit_date) <= @as_of_date
      AND visitor_id IS NOT NULL
      AND LTRIM(RTRIM(visitor_id)) <> N''
)
SELECT
    N'Used in the A/B readout' AS stage,
    COUNT(*) AS assignment_rows,
    N'Valid A or B variant for a visitor inside the reporting window.' AS explanation
FROM dbo.experiments e
JOIN valid_visitors v ON LTRIM(RTRIM(e.visitor_id)) = v.visitor_id
WHERE e.variant IS NOT NULL
  AND LTRIM(RTRIM(e.variant)) COLLATE Latin1_General_CS_AS IN (N'A', N'B')
  AND e.visitor_id IS NOT NULL
  AND LTRIM(RTRIM(e.visitor_id)) <> N''
UNION ALL
SELECT
    N'Excluded, variant outside A/B',
    COUNT(*),
    N'The variant value is not A or B, so the row cannot be read as a treatment group.'
FROM dbo.experiments
WHERE variant IS NULL
   OR LTRIM(RTRIM(variant)) = N''
   OR LTRIM(RTRIM(variant)) COLLATE Latin1_General_CS_AS NOT IN (N'A', N'B')
UNION ALL
SELECT
    N'Excluded, missing visitor_id',
    COUNT(*),
    N'Without a visitor_id the assignment cannot be joined to any funnel outcome.'
FROM dbo.experiments
WHERE visitor_id IS NULL OR LTRIM(RTRIM(visitor_id)) = N''
UNION ALL
SELECT
    N'Excluded, visitor outside the reporting window',
    COUNT(*),
    N'The visitor has no row inside the reporting window, so no outcome can be measured.'
FROM dbo.experiments e
WHERE e.visitor_id IS NOT NULL
  AND LTRIM(RTRIM(e.visitor_id)) <> N''
  AND e.variant IS NOT NULL
  AND LTRIM(RTRIM(e.variant)) COLLATE Latin1_General_CS_AS IN (N'A', N'B')
  AND NOT EXISTS (SELECT 1 FROM valid_visitors v WHERE v.visitor_id = LTRIM(RTRIM(e.visitor_id)));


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
        WHEN LTRIM(RTRIM(variant)) COLLATE Latin1_General_CS_AS NOT IN (N'A', N'B') THEN N'Invalid variant'
        ELSE N'Review'
    END AS review_reason
FROM dbo.experiments
WHERE visitor_id IS NULL
   OR LTRIM(RTRIM(visitor_id)) = N''
   OR variant IS NULL
   OR LTRIM(RTRIM(variant)) = N''
   OR LTRIM(RTRIM(variant)) COLLATE Latin1_General_CS_AS NOT IN (N'A', N'B')
ORDER BY review_reason, assigned_at, experiment_id;
