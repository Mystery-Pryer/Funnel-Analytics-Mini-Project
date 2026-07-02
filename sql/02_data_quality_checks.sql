/*
Data quality checks using the investigation frame:
rule -> scope -> defect -> SQL evidence -> interpretation -> business risk -> validation needed.

SQL dialect: SQL Server / T-SQL.
*/

-- Case 001: Missing visitor_id in downstream funnel events
-- Business rule: Every downstream funnel event should keep visitor_id.
-- Scope / population: conversations, demos, deals, and experiments.
-- Defect definition: visitor_id is NULL or blank.
-- Business risk: attribution and conversion rates cannot connect back to original visitor intent/source.
-- Validation needed: confirm whether IDs are lost during chat tracking, demo booking, CRM sync, or export.
SELECT N'conversations' AS table_name, COUNT(*) AS missing_visitor_id_count
FROM dbo.conversations
WHERE visitor_id IS NULL OR LTRIM(RTRIM(visitor_id)) = N''
UNION ALL
SELECT N'demos', COUNT(*)
FROM dbo.demos
WHERE visitor_id IS NULL OR LTRIM(RTRIM(visitor_id)) = N''
UNION ALL
SELECT N'deals', COUNT(*)
FROM dbo.deals
WHERE visitor_id IS NULL OR LTRIM(RTRIM(visitor_id)) = N''
UNION ALL
SELECT N'experiments', COUNT(*)
FROM dbo.experiments
WHERE visitor_id IS NULL OR LTRIM(RTRIM(visitor_id)) = N'';

-- Case 002: Orphan conversations
-- Business rule: Every conversation should link to a valid visitor.
-- Scope / population: conversations with a populated visitor_id.
-- Defect definition: conversation visitor_id does not exist in visitors.
-- Business risk: sales activity may be counted without a real visitor journey.
-- Validation needed: check whether visitors are deleted, delayed, or coming from another source system.
SELECT
    c.visitor_id,
    COUNT(*) AS orphan_conversation_count
FROM dbo.conversations c
LEFT JOIN dbo.visitors v
    ON c.visitor_id = v.visitor_id
WHERE c.visitor_id IS NOT NULL
  AND LTRIM(RTRIM(c.visitor_id)) <> N''
  AND v.visitor_id IS NULL
GROUP BY c.visitor_id
ORDER BY orphan_conversation_count DESC;

-- Case 003: Non-standard demo_status values
-- Business rule: demo_status should use Completed, No Show, or Cancelled after approved mapping.
-- Scope / population: all demo records.
-- Defect definition: raw demo_status values outside the approved set or known synonym set.
-- Business risk: no-show and completed-demo reporting may be undercounted.
-- Validation needed: confirm allowed status mappings with sales operations.
SELECT
    demo_status,
    COUNT(*) AS record_count
FROM dbo.demos
WHERE LOWER(LTRIM(RTRIM(demo_status))) NOT IN (
    N'completed', N'done', N'no show', N'no_show', N'missed', N'cancelled', N'canceled'
)
   OR demo_status IS NULL
   OR LTRIM(RTRIM(demo_status)) = N''
GROUP BY demo_status
ORDER BY record_count DESC;

-- Case 004: Non-approved conversation_status values
-- Business rule: conversation_status should be in an approved controlled list.
-- Scope / population: all conversation records.
-- Defect definition: status is not Started, Qualified, Disqualified, or Unresponsive.
-- Business risk: qualification rates may shift because teams use different labels.
-- Validation needed: confirm whether values such as booked or Pending should be mapped or treated as defects.
SELECT
    conversation_status,
    COUNT(*) AS suspicious_status_count
FROM dbo.conversations
WHERE LOWER(LTRIM(RTRIM(conversation_status))) NOT IN (
    N'started', N'qualified', N'disqualified', N'unresponsive'
)
   OR conversation_status IS NULL
   OR LTRIM(RTRIM(conversation_status)) = N''
GROUP BY conversation_status
ORDER BY suspicious_status_count DESC;

-- Case 005: Demo scheduled before conversation
-- Business rule: a demo should not be scheduled before the related conversation.
-- Scope / population: visitors with both conversation and demo events.
-- Defect definition: demo_scheduled_at is earlier than conversation_started_at.
-- Business risk: funnel sequence and sales cycle time become unreliable.
-- Validation needed: confirm timezone rules and whether records are backfilled.
SELECT
    d.demo_id,
    d.visitor_id,
    c.conversation_started_at,
    d.demo_scheduled_at
FROM dbo.demos d
JOIN dbo.conversations c
    ON d.visitor_id = c.visitor_id
WHERE d.demo_scheduled_at < c.conversation_started_at
ORDER BY d.demo_scheduled_at;

-- Case 006: no_show_flag contradicts demo_status
-- Business rule: no_show_flag should agree with demo_status.
-- Scope / population: all demo records.
-- Defect definition: no_show_flag does not match whether status means No Show.
-- Business risk: operational no-show metrics may be wrong.
-- Validation needed: confirm whether no_show_flag or demo_status is the authoritative field.
SELECT
    demo_id,
    visitor_id,
    demo_status,
    no_show_flag
FROM dbo.demos
WHERE (
        LOWER(LTRIM(RTRIM(demo_status))) IN (N'no show', N'no_show', N'missed')
        AND ISNULL(no_show_flag, 0) = 0
      )
   OR (
        LOWER(LTRIM(RTRIM(demo_status))) NOT IN (N'no show', N'no_show', N'missed')
        AND ISNULL(no_show_flag, 0) = 1
      );

-- Case 007: Closed Won deals with missing or invalid value
-- Business rule: closed-won deals should have a positive deal_value.
-- Scope / population: all Closed Won deals.
-- Defect definition: deal_value is NULL, zero, or negative.
-- Business risk: won revenue may be understated or not reconcilable.
-- Validation needed: confirm whether negative values represent refunds, credits, or entry errors.
SELECT
    deal_id,
    visitor_id,
    deal_status,
    deal_value
FROM dbo.deals
WHERE deal_status = N'Closed Won'
  AND (deal_value IS NULL OR deal_value <= 0);

-- Case 008: Experiment variants outside A/B
-- Business rule: experiment variant should be A or B.
-- Scope / population: all experiment assignment records.
-- Defect definition: variant outside A/B or visitor_id missing.
-- Business risk: experiment readout may include invalid treatment groups or unlinked outcomes.
-- Validation needed: confirm approved experiment design and assignment logging rules.
SELECT
    variant,
    COUNT(*) AS invalid_variant_count
FROM dbo.experiments
WHERE variant NOT IN (N'A', N'B')
   OR variant IS NULL
   OR LTRIM(RTRIM(variant)) = N''
   OR visitor_id IS NULL
   OR LTRIM(RTRIM(visitor_id)) = N''
GROUP BY variant
ORDER BY invalid_variant_count DESC;

-- Case 009: High-intent visitors with no follow-up conversation
-- Business rule: high-intent visitors should receive a follow-up conversation.
-- Scope / population: visitors with intent_score >= 75.
-- Defect definition: no matching conversation.
-- Business risk: sales may miss revenue-ready visitors.
-- Validation needed: confirm follow-up SLA and whether conversations are logged in another tool.
SELECT
    v.visitor_id,
    v.visit_date,
    v.lead_source,
    v.intent_score
FROM dbo.visitors v
LEFT JOIN dbo.conversations c
    ON v.visitor_id = c.visitor_id
WHERE v.intent_score >= 75
  AND c.conversation_id IS NULL
ORDER BY v.intent_score DESC;

-- Case 010: Close date before demo date
-- Business rule: close_date should not happen before a demo was scheduled.
-- Scope / population: deals linked to visitors with demo records.
-- Defect definition: close_date is before demo_scheduled_at.
-- Business risk: sales cycle reporting and pipeline attribution may be wrong.
-- Validation needed: confirm whether some deals skip demos or whether demo timestamps are wrong.
SELECT
    de.deal_id,
    de.visitor_id,
    d.demo_scheduled_at,
    de.close_date,
    de.deal_status,
    de.deal_value
FROM dbo.deals de
JOIN dbo.demos d
    ON de.visitor_id = d.visitor_id
WHERE de.close_date < CAST(d.demo_scheduled_at AS DATE)
ORDER BY de.close_date;
