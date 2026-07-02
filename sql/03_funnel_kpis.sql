/*
Funnel KPI queries for Visitor -> Conversation -> Demo -> Close.
Use clean tables if loaded; otherwise adapt the table names to raw tables.
*/

WITH base AS (
    SELECT
        v.visitor_id,
        v.visit_date,
        v.lead_source,
        v.intent_score,
        CASE WHEN c.visitor_id IS NOT NULL THEN 1 ELSE 0 END AS has_conversation,
        CASE WHEN d.visitor_id IS NOT NULL THEN 1 ELSE 0 END AS has_demo,
        CASE
            WHEN LOWER(TRIM(d.demo_status)) IN ('completed', 'done') THEN 1
            ELSE 0
        END AS has_completed_demo,
        CASE WHEN de.deal_status = 'Closed Won' THEN 1 ELSE 0 END AS is_closed_won,
        CASE
            WHEN de.deal_status = 'Closed Won' AND de.deal_value > 0 THEN de.deal_value
            ELSE 0
        END AS won_revenue
    FROM visitors v
    LEFT JOIN conversations c
        ON v.visitor_id = c.visitor_id
    LEFT JOIN demos d
        ON v.visitor_id = d.visitor_id
    LEFT JOIN deals de
        ON v.visitor_id = de.visitor_id
)
SELECT
    COUNT(DISTINCT visitor_id) AS visitors,
    COUNT(DISTINCT CASE WHEN has_conversation = 1 THEN visitor_id END) AS visitors_with_conversation,
    COUNT(DISTINCT CASE WHEN has_demo = 1 THEN visitor_id END) AS visitors_with_demo,
    COUNT(DISTINCT CASE WHEN has_completed_demo = 1 THEN visitor_id END) AS visitors_with_completed_demo,
    COUNT(DISTINCT CASE WHEN is_closed_won = 1 THEN visitor_id END) AS closed_won_deals,
    SUM(won_revenue) AS won_revenue,
    ROUND(
        1.0 * COUNT(DISTINCT CASE WHEN has_conversation = 1 THEN visitor_id END)
        / NULLIF(COUNT(DISTINCT visitor_id), 0),
        4
    ) AS visitor_to_conversation_rate,
    ROUND(
        1.0 * COUNT(DISTINCT CASE WHEN has_demo = 1 THEN visitor_id END)
        / NULLIF(COUNT(DISTINCT CASE WHEN has_conversation = 1 THEN visitor_id END), 0),
        4
    ) AS conversation_to_demo_rate,
    ROUND(
        1.0 * COUNT(DISTINCT CASE WHEN has_completed_demo = 1 THEN visitor_id END)
        / NULLIF(COUNT(DISTINCT CASE WHEN has_demo = 1 THEN visitor_id END), 0),
        4
    ) AS demo_completion_rate,
    ROUND(
        1.0 * COUNT(DISTINCT CASE WHEN is_closed_won = 1 THEN visitor_id END)
        / NULLIF(COUNT(DISTINCT CASE WHEN has_completed_demo = 1 THEN visitor_id END), 0),
        4
    ) AS demo_to_close_won_rate
FROM base;

-- Funnel performance by lead source.
WITH base AS (
    SELECT
        v.visitor_id,
        TRIM(v.lead_source) AS lead_source,
        MAX(CASE WHEN c.visitor_id IS NOT NULL THEN 1 ELSE 0 END) AS has_conversation,
        MAX(CASE WHEN d.visitor_id IS NOT NULL THEN 1 ELSE 0 END) AS has_demo,
        MAX(CASE WHEN de.deal_status = 'Closed Won' THEN 1 ELSE 0 END) AS is_closed_won,
        SUM(CASE WHEN de.deal_status = 'Closed Won' AND de.deal_value > 0 THEN de.deal_value ELSE 0 END) AS won_revenue
    FROM visitors v
    LEFT JOIN conversations c
        ON v.visitor_id = c.visitor_id
    LEFT JOIN demos d
        ON v.visitor_id = d.visitor_id
    LEFT JOIN deals de
        ON v.visitor_id = de.visitor_id
    GROUP BY v.visitor_id, TRIM(v.lead_source)
)
SELECT
    lead_source,
    COUNT(*) AS visitors,
    SUM(has_conversation) AS conversations,
    SUM(has_demo) AS demos,
    SUM(is_closed_won) AS closed_won_deals,
    SUM(won_revenue) AS won_revenue,
    ROUND(1.0 * SUM(has_conversation) / NULLIF(COUNT(*), 0), 4) AS visitor_to_conversation_rate,
    ROUND(1.0 * SUM(is_closed_won) / NULLIF(SUM(has_demo), 0), 4) AS demo_to_close_won_rate
FROM base
GROUP BY lead_source
ORDER BY won_revenue DESC, visitors DESC;

-- Weekly revenue-focused recommendation support.
SELECT
    DATE_TRUNC('week', v.visit_date) AS visit_week,
    COUNT(DISTINCT v.visitor_id) AS visitors,
    COUNT(DISTINCT CASE WHEN v.intent_score >= 75 THEN v.visitor_id END) AS high_intent_visitors,
    COUNT(DISTINCT c.visitor_id) AS visitors_with_conversation,
    COUNT(DISTINCT d.visitor_id) AS visitors_with_demo,
    COUNT(DISTINCT CASE WHEN de.deal_status = 'Closed Won' THEN de.visitor_id END) AS closed_won_deals,
    SUM(CASE WHEN de.deal_status = 'Closed Won' AND de.deal_value > 0 THEN de.deal_value ELSE 0 END) AS won_revenue
FROM visitors v
LEFT JOIN conversations c
    ON v.visitor_id = c.visitor_id
LEFT JOIN demos d
    ON v.visitor_id = d.visitor_id
LEFT JOIN deals de
    ON v.visitor_id = de.visitor_id
GROUP BY DATE_TRUNC('week', v.visit_date)
ORDER BY visit_week;
