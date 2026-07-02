/*
Simple A/B experiment analysis.

Experiment: homepage_demo_cta_test
Question: Did variant B improve demo scheduling and closed-won revenue?
Important DQ guardrail: exclude variants outside A/B and records with missing visitor_id.
*/

WITH valid_assignments AS (
    SELECT
        experiment_id,
        visitor_id,
        variant,
        experiment_name,
        assigned_at
    FROM experiments
    WHERE variant IN ('A', 'B')
      AND visitor_id IS NOT NULL
),
visitor_outcomes AS (
    SELECT
        e.variant,
        e.visitor_id,
        MAX(CASE WHEN c.visitor_id IS NOT NULL THEN 1 ELSE 0 END) AS had_conversation,
        MAX(CASE WHEN d.visitor_id IS NOT NULL THEN 1 ELSE 0 END) AS had_demo,
        MAX(CASE WHEN de.deal_status = 'Closed Won' THEN 1 ELSE 0 END) AS closed_won,
        SUM(CASE WHEN de.deal_status = 'Closed Won' AND de.deal_value > 0 THEN de.deal_value ELSE 0 END) AS won_revenue
    FROM valid_assignments e
    LEFT JOIN conversations c
        ON e.visitor_id = c.visitor_id
    LEFT JOIN demos d
        ON e.visitor_id = d.visitor_id
    LEFT JOIN deals de
        ON e.visitor_id = de.visitor_id
    GROUP BY e.variant, e.visitor_id
)
SELECT
    variant,
    COUNT(*) AS assigned_visitors,
    SUM(had_conversation) AS conversations,
    SUM(had_demo) AS demos,
    SUM(closed_won) AS closed_won_deals,
    SUM(won_revenue) AS won_revenue,
    ROUND(1.0 * SUM(had_conversation) / NULLIF(COUNT(*), 0), 4) AS conversation_rate,
    ROUND(1.0 * SUM(had_demo) / NULLIF(COUNT(*), 0), 4) AS demo_rate,
    ROUND(1.0 * SUM(closed_won) / NULLIF(COUNT(*), 0), 4) AS win_rate,
    ROUND(1.0 * SUM(won_revenue) / NULLIF(COUNT(*), 0), 2) AS revenue_per_assigned_visitor
FROM visitor_outcomes
GROUP BY variant
ORDER BY variant;

-- Data quality evidence for experiment exclusions.
SELECT
    variant,
    COUNT(*) AS records_to_review
FROM experiments
WHERE variant NOT IN ('A', 'B')
   OR variant IS NULL
   OR TRIM(variant) = ''
   OR visitor_id IS NULL
GROUP BY variant
ORDER BY records_to_review DESC;
