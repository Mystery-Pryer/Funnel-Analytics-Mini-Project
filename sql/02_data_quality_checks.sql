/*
Data quality checks using the investigation frame:
rule -> scope -> defect -> SQL evidence -> interpretation -> business risk -> validation needed.
*/

-- 1. Completeness
-- Rule: Every downstream funnel event should keep visitor_id.
-- Scope: conversations, demos, deals, and experiments.
-- Defect: visitor_id is NULL or blank.
-- Business risk: attribution and conversion rates cannot connect back to original visitor intent/source.
SELECT 'conversations' AS table_name, COUNT(*) AS missing_visitor_id_count
FROM conversations
WHERE visitor_id IS NULL OR TRIM(visitor_id) = ''
UNION ALL
SELECT 'demos', COUNT(*)
FROM demos
WHERE visitor_id IS NULL OR TRIM(visitor_id) = ''
UNION ALL
SELECT 'deals', COUNT(*)
FROM deals
WHERE visitor_id IS NULL OR TRIM(visitor_id) = ''
UNION ALL
SELECT 'experiments', COUNT(*)
FROM experiments
WHERE visitor_id IS NULL OR TRIM(visitor_id) = '';

-- 2. Referential integrity
-- Rule: Every conversation should link to a valid visitor.
-- Scope: conversations with a populated visitor_id.
-- Defect: conversation visitor_id does not exist in visitors.
-- Business risk: sales activity may be counted without a real visitor journey.
SELECT
    c.visitor_id,
    COUNT(*) AS orphan_conversation_count
FROM conversations c
LEFT JOIN visitors v
    ON c.visitor_id = v.visitor_id
WHERE c.visitor_id IS NOT NULL
  AND v.visitor_id IS NULL
GROUP BY c.visitor_id
ORDER BY orphan_conversation_count DESC;

-- 3. Conformity / standardization
-- Rule: demo_status should use Completed, No Show, or Cancelled after mapping synonyms.
-- Scope: all demo records.
-- Defect: raw demo_status values outside the approved set or known synonym set.
-- Business risk: no-show and completed-demo reporting may be undercounted.
SELECT
    demo_status,
    COUNT(*) AS record_count
FROM demos
WHERE LOWER(TRIM(demo_status)) NOT IN (
    'completed', 'done', 'no show', 'no_show', 'missed', 'cancelled', 'canceled'
)
   OR demo_status IS NULL
   OR TRIM(demo_status) = ''
GROUP BY demo_status
ORDER BY record_count DESC;

-- 4. Validity
-- Rule: conversation_status should be in an approved controlled list.
-- Scope: all conversation records.
-- Defect: status is not Started, Qualified, Disqualified, or Unresponsive.
-- Business risk: qualification rates may shift because teams use different labels.
SELECT
    conversation_status,
    COUNT(*) AS suspicious_status_count
FROM conversations
WHERE TRIM(conversation_status) NOT IN ('Started', 'Qualified', 'Disqualified', 'Unresponsive')
   OR conversation_status IS NULL
   OR TRIM(conversation_status) = ''
GROUP BY conversation_status
ORDER BY suspicious_status_count DESC;

-- 5. Timeliness / chronology
-- Rule: a demo should not be scheduled before the related conversation.
-- Scope: visitors with both conversation and demo events.
-- Defect: demo_scheduled_at is earlier than conversation_started_at.
-- Business risk: funnel sequence and sales cycle time become unreliable.
SELECT
    d.demo_id,
    d.visitor_id,
    c.conversation_started_at,
    d.demo_scheduled_at
FROM demos d
JOIN conversations c
    ON d.visitor_id = c.visitor_id
WHERE d.demo_scheduled_at < c.conversation_started_at
ORDER BY d.demo_scheduled_at;

-- 6. Consistency
-- Rule: no_show_flag should agree with demo_status.
-- Scope: all demo records.
-- Defect: no_show_flag does not match whether status means No Show.
-- Business risk: operational no-show metrics may be wrong.
SELECT
    demo_id,
    visitor_id,
    demo_status,
    no_show_flag
FROM demos
WHERE (
        LOWER(TRIM(demo_status)) IN ('no show', 'no_show', 'missed')
        AND no_show_flag = FALSE
      )
   OR (
        LOWER(TRIM(demo_status)) NOT IN ('no show', 'no_show', 'missed')
        AND no_show_flag = TRUE
      );

-- 7. Revenue validity
-- Rule: closed won deals should have a positive deal_value.
-- Scope: all Closed Won deals.
-- Defect: deal_value is NULL, zero, or negative.
-- Business risk: won revenue may be understated or not reconcilable.
SELECT
    deal_id,
    visitor_id,
    deal_status,
    deal_value
FROM deals
WHERE deal_status = 'Closed Won'
  AND (deal_value IS NULL OR deal_value <= 0);

-- 8. Validity
-- Rule: experiment variant should be A or B.
-- Scope: all experiment assignment records.
-- Defect: variant outside A/B.
-- Business risk: experiment readout may include invalid treatment groups.
SELECT
    variant,
    COUNT(*) AS invalid_variant_count
FROM experiments
WHERE variant NOT IN ('A', 'B')
   OR variant IS NULL
   OR TRIM(variant) = ''
GROUP BY variant
ORDER BY invalid_variant_count DESC;

-- 9. Business opportunity completeness
-- Rule: high-intent visitors should receive a follow-up conversation.
-- Scope: visitors with intent_score >= 75.
-- Defect: no matching conversation.
-- Business risk: sales may miss revenue-ready visitors.
SELECT
    v.visitor_id,
    v.visit_date,
    v.lead_source,
    v.intent_score
FROM visitors v
LEFT JOIN conversations c
    ON v.visitor_id = c.visitor_id
WHERE v.intent_score >= 75
  AND c.conversation_id IS NULL
ORDER BY v.intent_score DESC;

-- 10. Chronology
-- Rule: close_date should not happen before a demo was scheduled.
-- Scope: deals linked to visitors with demo records.
-- Defect: close_date is before demo_scheduled_at.
-- Business risk: sales cycle reporting and pipeline attribution may be wrong.
SELECT
    de.deal_id,
    de.visitor_id,
    d.demo_scheduled_at,
    de.close_date,
    de.deal_status,
    de.deal_value
FROM deals de
JOIN demos d
    ON de.visitor_id = d.visitor_id
WHERE de.close_date < CAST(d.demo_scheduled_at AS DATE)
ORDER BY de.close_date;
