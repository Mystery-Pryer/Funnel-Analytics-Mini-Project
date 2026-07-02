# Data Quality Rules

## Rule 1: Downstream Events Need `visitor_id`

Scope: conversations, demos, deals, experiments.

Defect: `visitor_id` is missing or blank.

Business risk: funnel attribution breaks because later events cannot be tied back to visitor source, page, or intent.

Validation needed: confirm where visitor IDs are created and whether they are lost in chat, CRM, demo booking, or experiment tracking.

## Rule 2: Conversations Must Match a Visitor

Scope: conversations with populated `visitor_id`.

Defect: `visitor_id` does not exist in `visitors`.

Business risk: reports may count sales activity that does not belong to a known visitor journey.

Validation needed: check whether visitors are deleted, delayed, or imported from another system.

## Rule 3: Demo Status Must Be Standardized

Scope: all demos.

Approved clean values:

```text
Completed
No Show
Cancelled
```

Candidate mappings:

```text
completed -> Completed
done -> Completed
no_show -> No Show
missed -> No Show
Cancelled -> Cancelled
```

Business risk: completed-demo and no-show metrics may be undercounted.

Validation needed: confirm mappings with sales operations.

## Rule 4: Closed Won Deals Need Positive Value

Scope: deals where `deal_status = 'Closed Won'`.

Defect: `deal_value` is null, zero, or negative.

Business risk: revenue reporting and ROI analysis become unreliable.

Validation needed: confirm whether negative values are refunds, discounts, credits, or entry errors.

## Rule 5: Funnel Dates Must Follow the Business Sequence

Scope: visitors with conversations, demos, and deals.

Expected order:

```text
visit_date <= conversation_started_at <= demo_scheduled_at <= close_date
```

Business risk: sales cycle time, conversion timing, and pipeline aging become misleading.

Validation needed: confirm timezone rules and whether backfilled events use original or sync timestamps.

## Rule 6: Experiment Variants Must Be A or B

Scope: experiment assignment records.

Defect: `variant` is not `A` or `B`, or `visitor_id` is missing.

Business risk: A/B test readouts may include invalid groups or unlinked outcomes.

Validation needed: confirm approved experiment design and assignment logging rules.

## Rule 7: High-Intent Visitors Need Follow-Up

Scope: visitors with `intent_score >= 75`.

Defect: no matching conversation.

Business risk: the company may lose revenue-ready visitors.

Validation needed: confirm follow-up SLA and whether conversations are logged outside this extract.
