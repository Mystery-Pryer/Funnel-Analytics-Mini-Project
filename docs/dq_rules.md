# Data Quality Rules

Every rule below is implemented twice: once in Python
(`scripts/preprocess_funnel_data.py`) and once in SQL Server
(`sql/02_data_quality_checks.sql`). The counts in the right column are the
numbers the current dataset produces.

Each rule follows the same frame:

```text
rule -> scope -> defect -> evidence -> business risk -> validation needed
```

Reporting cutoff: `2026-04-30`.

## Rule 1: Downstream Events Need `visitor_id`

Scope: conversations, demos, deals, experiments.

Defect: `visitor_id` is null or blank.

| Evidence | Rows |
|---|---:|
| `sql/02_data_quality_checks.sql` Case 001 | 23 |

Business risk: later funnel events cannot be tied back to visitor source,
intent, or experiment assignment.

Validation needed: confirm whether the ids are lost during chat tracking,
form submission, CRM sync, or export.

## Rule 2: Downstream Events Must Match a Visitor

Scope: conversations, demos, deals, experiments with a populated `visitor_id`.

Defect: `visitor_id` does not exist in `visitors`.

| Evidence | Rows |
|---|---:|
| `sql/02_data_quality_checks.sql` Case 002 | 12 |

Business risk: sales activity may be counted without a real visitor journey.

Validation needed: check whether visitors are deleted, delayed, or imported
from another system.

## Rule 3: Country Must Be One Of The Approved Values

Scope: visitors.

Defect: `country` is null, blank, or outside the approved list.

| Evidence | Rows |
|---|---:|
| `sql/02_data_quality_checks.sql` Case 002 (validity section) | 12 |

Business risk: regional performance and routing analysis may be misleading.

Validation needed: confirm the approved country list and where the source
form validates it.

## Rule 4: Lead Source Must Use The Approved Reporting Names

Scope: visitors.

Defect: the raw `lead_source` value is not one of `Organic Search`,
`Paid Search`, `LinkedIn Ads`, `Referral`, `Webinar`, `Direct`.

| Evidence | Rows |
|---|---:|
| `sql/02_data_quality_checks.sql` Case 005 | 20 |

Business risk: revenue splits into duplicate groups and budget comparison
becomes unreliable.

Validation needed: confirm the approved list and where casing is entered.

Note: conformity is tested on the raw value, not on the standardised one.
Testing the cleaned value always returns zero defects and hides the problem.

## Rule 5: Conversation Status Must Be Approved

Scope: conversations.

Defect: the raw `conversation_status` is not `Started`, `Qualified`,
`Disqualified`, or `Unresponsive`.

| Evidence | Rows |
|---|---:|
| `sql/02_data_quality_checks.sql` Case 004 | 12 |

Business risk: qualification rates shift when teams label the same state
in different ways.

Validation needed: confirm whether values such as `booked` or `Pending`
should be mapped or treated as defects.

## Rule 6: Demo Status Must Be Approved

Scope: demos.

Defect: the raw `demo_status` is not `Completed`, `No Show`, or `Cancelled`.

| Evidence | Rows |
|---|---:|
| `sql/02_data_quality_checks.sql` Case 003 | 12 |

Business risk: completed-demo counts split across several labels for the
same meaning.

Validation needed: confirm the approved list and the sales operations
mapping.

## Rule 7: `demo_id` Identifies One Demo Event

Scope: demos.

Defect: the same `demo_id` appears more than once, so one row is a
redundant copy.

| Evidence | Rows |
|---|---:|
| `sql/02_data_quality_checks.sql` Case 006 | 8 |

Business risk: demo counts and demo conversion rates are inflated by the
copies.

Validation needed: confirm `demo_id` as the business key for one demo event
before deduplication. The reporting layer keeps the first row per id.

## Rule 8: `no_show_flag` Must Agree With `demo_status`

Scope: demos.

Defect: the flag does not match whether the status means a no-show.

| Evidence | Rows |
|---|---:|
| `sql/02_data_quality_checks.sql` Case 007 | 22 |

Business risk: operational no-show metrics and sales coaching may use the
wrong field.

Validation needed: confirm whether `no_show_flag` or `demo_status` is the
authoritative field.

## Rule 9: `qualified_flag` Must Agree With `conversation_status`

Scope: conversations.

Defect: the flag does not match whether the standardised status is
`Qualified`.

| Evidence | Rows |
|---|---:|
| `sql/02_data_quality_checks.sql` Case 008 | 3 |

Business risk: qualified visitor counts differ depending on which field
reporting trusts.

Validation needed: confirm which field is authoritative.

## Rule 10: A Demo Cannot Precede Its Conversation

Scope: demos that are not redundant duplicates.

Defect: `demo_scheduled_at` is earlier than the earliest conversation for
that visitor.

| Evidence | Rows |
|---|---:|
| `sql/02_data_quality_checks.sql` Case 009 | 6 |

Business risk: funnel sequence, sales cycle time, and pipeline aging become
unreliable.

Validation needed: confirm timezone rules and whether demo dates are
backfilled.

## Rule 11: A Deal Cannot Close Before The Demo

Scope: deals linked to a visitor with demo records.

Defect: `close_date` is before the earliest demo for that visitor.

| Evidence | Rows |
|---|---:|
| `sql/02_data_quality_checks.sql` Case 010 | 6 |

Business risk: won revenue cannot be explained through the expected funnel
journey.

Validation needed: confirm whether some deals skip demos or whether demo
timestamps are wrong.

## Rule 12: Nothing In The Period Can Be Dated In The Future

Scope: visits, conversations, demos, and deals.

Defect: the event date is later than the reporting cutoff.

| Evidence | Rows |
|---|---:|
| `sql/02_data_quality_checks.sql` Case 011 | 17 |

Business risk: current-period dashboards can include activity that has not
happened yet.

Validation needed: validate timezone settings and whether test data is mixed
with production extracts.

Note: these rows are excluded from the KPI population and counted here at
the same time. Excluding them is not the same as fixing them.

## Rule 13: Closed Won Deals Need A Usable Value

Scope: closed-won deals.

Defect: `deal_value` is null, zero, or negative.

| Evidence | Rows |
|---|---:|
| `sql/02_data_quality_checks.sql` Case 012 | 5 |

Business risk: won revenue is understated or overstated and cannot be
reconciled to the pipeline.

Validation needed: confirm whether negative values represent refunds,
credits, or entry errors.

Note: the KPI reports two separate numbers for this reason. `Closed won
deals` counts every closed-won deal (26). `Closed won deals with valid
value` counts only the ones that also carry a usable value (22). Revenue is
calculated from the second group.

## Rule 14: Experiment Variant Must Be A Or B

Scope: experiment assignments.

Defect: the variant is outside A/B, or the visitor id is missing.

| Evidence | Rows |
|---|---:|
| `sql/02_data_quality_checks.sql` Case 013 | 9 |

Business risk: the experiment readout may include invalid treatment groups.

Validation needed: confirm the approved experiment design and exclude
non-A/B rows until they are mapped.

Note: `data/outputs/experiment_assignment_audit.csv` accounts for all 360
assignment rows: 342 used, 9 with an invalid variant, 5 with a missing
visitor id, and 4 whose visitor falls outside the reporting window.

## Rule 15: High-Intent Visitors Need A Follow-Up Conversation

Scope: visitors with `intent_score >= 75` whose visit is inside the
reporting window.

Defect: no matching conversation.

| Evidence | Rows |
|---|---:|
| `sql/02_data_quality_checks.sql` Case 014 | 82 |

Business risk: sales may miss qualified buying intent and lose revenue
opportunities.

Validation needed: validate the follow-up SLA and check whether
conversations are logged in another tool.

## Rules That Are Not Checks

These are decisions, not defects. They are listed so a reviewer can see the
reasoning behind every number.

| Decision | Rule | Reason |
|---|---|---|
| Reporting cutoff | `2026-04-30` | Visits run from 1 January to 31 March; conversations lag up to 96 hours and demos up to 12 days, so legitimate activity completes in late April. |
| Demo deduplication | First row per `demo_id` | `demo_id` is the business key of one demo event. |
| Win counting | Any closed-won deal is a win; revenue needs a valid value | Keeps the win count and the revenue count from disagreeing. |
| Case sensitivity | Exact match for statuses, lead sources, countries | `QUALIFIED` is a different source value from `Qualified`, and the difference is the defect. |
