/*
Data quality checks using the investigation frame:
rule -> scope -> defect -> SQL evidence -> interpretation -> business risk -> validation needed.

SQL dialect: SQL Server / T-SQL.

Reporting cutoff: 2026-04-30.
The same cutoff is used by scripts/preprocess_funnel_data.py so the SQL evidence
and the saved Python outputs describe the same reporting period.
*/

DECLARE @as_of_date DATETIME2(0) = '2026-04-30 00:00:00';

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

-- Case 002: Downstream records with no matching visitor
-- Business rule: Every downstream event should link to a valid visitor.
-- Scope / population: conversations, demos, deals, and experiments with a populated visitor_id.
-- Defect definition: visitor_id does not exist in dbo.visitors.
-- Business risk: sales activity may be counted without a real visitor journey.
-- Validation needed: check whether visitors are deleted, delayed, or imported from another system.
SELECT N'conversations' AS table_name, COUNT(*) AS orphan_record_count
FROM dbo.conversations c
WHERE c.visitor_id IS NOT NULL
  AND LTRIM(RTRIM(c.visitor_id)) <> N''
  AND NOT EXISTS (SELECT 1 FROM dbo.visitors v WHERE v.visitor_id = c.visitor_id)
UNION ALL
SELECT N'demos', COUNT(*)
FROM dbo.demos d
WHERE d.visitor_id IS NOT NULL
  AND LTRIM(RTRIM(d.visitor_id)) <> N''
  AND NOT EXISTS (SELECT 1 FROM dbo.visitors v WHERE v.visitor_id = d.visitor_id)
UNION ALL
SELECT N'deals', COUNT(*)
FROM dbo.deals de
WHERE de.visitor_id IS NOT NULL
  AND LTRIM(RTRIM(de.visitor_id)) <> N''
  AND NOT EXISTS (SELECT 1 FROM dbo.visitors v WHERE v.visitor_id = de.visitor_id)
UNION ALL
SELECT N'experiments', COUNT(*)
FROM dbo.experiments e
WHERE e.visitor_id IS NOT NULL
  AND LTRIM(RTRIM(e.visitor_id)) <> N''
  AND NOT EXISTS (SELECT 1 FROM dbo.visitors v WHERE v.visitor_id = e.visitor_id);

-- Case 003: Non-standard demo_status values
-- Business rule: demo_status should use the approved values Completed, No Show or Cancelled.
-- Scope / population: all demo records.
-- Defect definition: the raw status is not one of the approved values.
-- Note: the approved value list is the conformity rule. Comparing against the
-- full synonym list would report zero rows even when the source data uses
-- inconsistent labels, which is the exact defect this case must catch.
-- Business risk: completed-demo and no-show reporting may be split across several labels for one meaning.
-- Validation needed: confirm allowed status mappings with sales operations.
SELECT
    demo_status,
    COUNT(*) AS record_count
FROM dbo.demos
WHERE demo_status IS NULL
   OR LTRIM(RTRIM(demo_status)) COLLATE Latin1_General_CS_AS NOT IN (N'Completed', N'No Show', N'Cancelled')
GROUP BY demo_status
ORDER BY record_count DESC;

-- Case 004: Non-approved conversation_status values
-- Business rule: conversation_status should use Started, Qualified, Disqualified or Unresponsive.
-- Scope / population: all conversation records.
-- Defect definition: the raw status is not one of the approved values.
-- Note: the comparison is case sensitive on purpose. "QUALIFIED" is a different
-- source value from "Qualified" and is exactly what this case must detect.
-- Business risk: qualification rates may shift because teams use different labels.
-- Validation needed: confirm whether values such as booked or Pending should be mapped or treated as defects.
SELECT
    conversation_status,
    COUNT(*) AS suspicious_status_count
FROM dbo.conversations
WHERE conversation_status IS NULL
   OR LTRIM(RTRIM(conversation_status)) COLLATE Latin1_General_CS_AS NOT IN (N'Started', N'Qualified', N'Disqualified', N'Unresponsive')
GROUP BY conversation_status
ORDER BY suspicious_status_count DESC;

-- Case 005: Non-standard lead_source values
-- Business rule: lead_source should use the approved reporting names.
-- Scope / population: all visitor records.
-- Defect definition: the raw source value is not one of the approved values.
-- Business risk: revenue by lead source splits into duplicate groups and budget comparison becomes unreliable.
-- Validation needed: confirm the approved lead source list and where casing is entered.
SELECT
    lead_source,
    COUNT(*) AS non_standard_source_count
FROM dbo.visitors
WHERE lead_source IS NULL
   OR LTRIM(RTRIM(lead_source)) COLLATE Latin1_General_CS_AS NOT IN (
       N'Organic Search', N'Paid Search', N'LinkedIn Ads', N'Referral', N'Webinar', N'Direct'
   )
GROUP BY lead_source
ORDER BY non_standard_source_count DESC;

-- Case 006: Duplicate demo records
-- Business rule: demo_id identifies one demo event.
-- Scope / population: all demo records.
-- Defect definition: the demo_id appears more than once, so one row is redundant.
-- Business risk: demo counts and demo conversion rates are inflated by redundant copies.
-- Validation needed: confirm demo_id as the business key for one demo event before deduplication.
SELECT
    demo_id,
    COUNT(*) AS record_count
FROM dbo.demos
GROUP BY demo_id
HAVING COUNT(*) > 1
ORDER BY record_count DESC;

-- Case 007: no_show_flag contradicts demo_status
-- Business rule: no_show_flag should agree with demo_status.
-- Scope / population: all demo records.
-- Defect definition: no_show_flag does not match whether the status means No Show.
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

-- Case 008: qualified_flag contradicts conversation_status
-- Business rule: qualified_flag should agree with the conversation status.
-- Scope / population: all conversation records.
-- Defect definition: qualified_flag does not match whether the cleaned status is Qualified.
-- Business risk: qualified visitor counts differ depending on which field reporting trusts.
-- Validation needed: confirm whether qualified_flag or conversation_status is authoritative.
SELECT
    conversation_id,
    visitor_id,
    conversation_status,
    qualified_flag
FROM dbo.conversations
WHERE ISNULL(qualified_flag, 0) <> CASE
        WHEN LOWER(LTRIM(RTRIM(conversation_status))) IN (N'qualified', N'booked') THEN 1
        ELSE 0
      END;

-- Case 009: Demo scheduled before its conversation
-- Business rule: a demo should not be scheduled before the related conversation.
-- Scope / population: demos that are not redundant duplicate rows.
-- Defect definition: demo_scheduled_at is earlier than the earliest conversation for that visitor.
-- Business risk: funnel sequence and sales cycle time become unreliable.
-- Validation needed: confirm timezone rules and whether demo dates are backfilled.
WITH deduped_demos AS (
    SELECT
        d.*,
        ROW_NUMBER() OVER (PARTITION BY demo_id ORDER BY demo_id) AS duplicate_rank
    FROM dbo.demos d
),
earliest_conversation AS (
    SELECT
        visitor_id,
        MIN(conversation_started_at) AS first_conversation_at
    FROM dbo.conversations
    WHERE visitor_id IS NOT NULL
      AND LTRIM(RTRIM(visitor_id)) <> N''
    GROUP BY visitor_id
)
SELECT
    d.demo_id,
    d.visitor_id,
    c.first_conversation_at,
    d.demo_scheduled_at
FROM deduped_demos d
JOIN earliest_conversation c
    ON d.visitor_id = c.visitor_id
WHERE d.duplicate_rank = 1
  AND d.demo_scheduled_at < c.first_conversation_at
ORDER BY d.demo_scheduled_at;

-- Case 010: Close date before demo date
-- Business rule: close_date should not happen before a demo was scheduled.
-- Scope / population: deals linked to a visitor with demo records.
-- Defect definition: close_date is before the earliest demo for that visitor.
-- Business risk: sales cycle reporting and pipeline attribution may be wrong.
-- Validation needed: confirm whether some deals skip demos or whether demo timestamps are wrong.
WITH deduped_demos AS (
    SELECT
        d.*,
        ROW_NUMBER() OVER (PARTITION BY demo_id ORDER BY demo_id) AS duplicate_rank
    FROM dbo.demos d
),
earliest_demo AS (
    SELECT
        visitor_id,
        MIN(demo_scheduled_at) AS first_demo_at
    FROM deduped_demos
    WHERE duplicate_rank = 1
      AND visitor_id IS NOT NULL
      AND LTRIM(RTRIM(visitor_id)) <> N''
    GROUP BY visitor_id
)
SELECT
    de.deal_id,
    de.visitor_id,
    d.first_demo_at,
    de.close_date,
    de.deal_status,
    de.deal_value
FROM dbo.deals de
JOIN earliest_demo d
    ON de.visitor_id = d.visitor_id
WHERE de.close_date < CAST(d.first_demo_at AS DATE)
ORDER BY de.close_date;

-- Case 011: Future dates in the reporting period
-- Business rule: a record dated after the reporting cutoff has not happened yet.
-- Scope / population: visits, conversations, demos, and deals.
-- Defect definition: the event date is later than 2026-04-30.
-- Business risk: current-period dashboards can include activity that has not happened yet.
-- Validation needed: validate timezone settings and whether test data is mixed with production extracts.
SELECT N'visitors' AS table_name, COUNT(*) AS future_dated_count
FROM dbo.visitors
WHERE TRY_CONVERT(DATETIME2(0), visit_date) > @as_of_date
UNION ALL
SELECT N'conversations', COUNT(*)
FROM dbo.conversations
WHERE TRY_CONVERT(DATETIME2(0), conversation_started_at) > @as_of_date
UNION ALL
SELECT N'demos', COUNT(*)
FROM dbo.demos
WHERE TRY_CONVERT(DATETIME2(0), demo_scheduled_at) > @as_of_date
UNION ALL
SELECT N'deals', COUNT(*)
FROM dbo.deals
WHERE TRY_CONVERT(DATE, close_date) > CAST(@as_of_date AS DATE);

-- Case 012: Closed Won deals with missing or invalid value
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
WHERE deal_status COLLATE Latin1_General_CS_AS = N'Closed Won'
  AND (deal_value IS NULL OR deal_value <= 0);

-- Case 013: Experiment variants outside A/B
-- Business rule: experiment variant should be A or B.
-- Scope / population: all experiment assignment records.
-- Defect definition: variant outside A/B or visitor_id missing.
-- Business risk: experiment readout may include invalid treatment groups or unlinked outcomes.
-- Validation needed: confirm approved experiment design and assignment logging rules.
SELECT
    variant,
    COUNT(*) AS invalid_variant_count
FROM dbo.experiments
WHERE variant COLLATE Latin1_General_CS_AS NOT IN (N'A', N'B')
   OR variant IS NULL
   OR LTRIM(RTRIM(variant)) = N''
   OR visitor_id IS NULL
   OR LTRIM(RTRIM(visitor_id)) = N''
GROUP BY variant
ORDER BY invalid_variant_count DESC;

-- Case 014: High-intent visitors with no follow-up conversation
-- Business rule: high-intent visitors should receive a follow-up conversation.
-- Scope / population: visitors with intent_score >= 75 who visited on or before the cutoff.
-- Defect definition: no matching conversation.
-- Business risk: sales may miss qualified buying intent.
-- Validation needed: confirm follow-up SLA and whether conversations are logged in another tool.
SELECT
    v.visitor_id,
    v.visit_date,
    v.lead_source,
    v.intent_score
FROM dbo.visitors v
WHERE v.intent_score >= 75
  AND TRY_CONVERT(DATETIME2(0), v.visit_date) <= @as_of_date
  AND NOT EXISTS (
      SELECT 1 FROM dbo.conversations c
      WHERE c.visitor_id = v.visitor_id
        AND TRY_CONVERT(DATETIME2(0), c.conversation_started_at) <= @as_of_date
  )
ORDER BY v.intent_score DESC;

-- Case 015: Country must use an approved value
-- Business rule: country must use one of the approved country names.
-- Scope / population: all visitor records.
-- Defect definition: country is null, blank, or outside the approved list.
-- Note: the comparison is case sensitive, so a differently cased country
-- name is a defect like any other non-standard label.
-- Business risk: regional performance and routing analysis may be misleading.
-- Validation needed: confirm the approved country list and where the source form validates it.
SELECT
    country,
    COUNT(*) AS invalid_country_count
FROM dbo.visitors
WHERE country IS NULL
   OR LTRIM(RTRIM(country)) = N''
   OR LTRIM(RTRIM(country)) COLLATE Latin1_General_CS_AS NOT IN (
       N'United States', N'United Kingdom', N'United Arab Emirates',
       N'India', N'Canada', N'Germany'
   )
GROUP BY country
ORDER BY invalid_country_count DESC;
