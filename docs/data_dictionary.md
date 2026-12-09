# Data Dictionary

This dictionary covers every table and column in the project:

- `data/raw/` — the source tables as the generator wrote them.
- `data/clean/` — the same tables with standardised columns and flags added.
- `data/outputs/` — the reporting files the dashboard and the alerts read.

Rule that applies to every table below:

```text
Raw column  = what the source system wrote (evidence, never edited)
Clean column = what reporting should use
Flag        = a yes/no quality judgement about the row
```

Two rules worth repeating:

- Conformity is tested on the **raw** value, not on the clean one, and all
  conformity checks are case-sensitive.
- Every output file is derived from one shared reporting frame (cutoff
  `2026-04-30`, duplicates removed by `demo_id`), so no two outputs disagree
  about which rows count.

## visitors

| Column | Meaning |
|---|---|
| visitor_id | Unique visitor identifier |
| session_id | Website session identifier |
| visit_date | Timestamp of the visit |
| lead_source | Marketing or referral source |
| country | Visitor country |
| device_type | Desktop, Mobile, or Tablet |
| page_viewed | Main page viewed during the session |
| intent_score | Synthetic score from 1 to 100 estimating buying intent |

### visitors_clean additions

| Column | Meaning |
|---|---|
| lead_source_clean | Standardised lead source name (case and spacing normalised) |
| country_clean | Country kept only when it is on the approved list, otherwise blank |
| is_future_visit | Visit date is after the reporting cutoff |
| is_high_intent | `intent_score` is 75 or higher |
| is_valid_lead_source | Raw `lead_source` matches an approved source (case-sensitive) |

### Intent score logic

`intent_score` is a synthetic score from 1 to 100 that estimates how interested a visitor appears to be.

It is not a machine learning model and it is not based on real customer behavior. It is a simulated scoring rule for this portfolio project.

The generator starts with the page the visitor viewed. Higher-value pages receive higher base intent scores:

| Page viewed | Base intent idea | Business interpretation |
|---|---|---|
| `/` | Low intent | General browsing |
| `/docs` | Research intent | Learning or technical exploration |
| `/case-studies` | Medium intent | Looking for proof or examples |
| `/pricing` | High commercial intent | Evaluating cost or buying fit |
| `/demo` | Very high demo intent | Strong interest in seeing the product |
| `/ai-agent-builder` | High product interest | Exploring a core product capability |

After assigning a base score, the generator adds random variation so the dataset feels more realistic. The final value is clipped between 1 and 100.

In preprocessing, a visitor is flagged as high-intent when:

```text
intent_score >= 75
```

Business meaning:

A high-intent visitor is someone who appears likely to be interested before checking whether sales actually followed up. This allows the project to identify high-intent visitors with no conversation.

Important distinction:

```text
High-intent visitor = visitor appears interested based on behavior/score.
Visitor with conversation = sales/chat follow-up actually happened.
```

Interview-safe explanation:

```text
Because this is synthetic data, I simulated intent score using page behavior. Higher-value pages like demo and pricing receive higher base scores, then random variation makes the dataset more realistic. In preprocessing, visitors with intent_score >= 75 are classified as high-intent so I can check whether those visitors received a sales conversation.
```

## conversations

| Column | Meaning |
|---|---|
| conversation_id | Unique conversation identifier |
| visitor_id | Visitor linked to the conversation |
| conversation_started_at | Timestamp when sales/chat conversation began |
| rep_id | Sales rep assigned |
| conversation_status | Conversation outcome/status |
| qualified_flag | Whether the visitor was considered qualified |

### conversations_clean additions

| Column | Meaning |
|---|---|
| conversation_status_clean | Standardised status (Qualified, Not Qualified, Booked, ...) |
| qualified_flag_clean | Qualification derived from the cleaned status, not from the source flag |
| is_future_conversation | Conversation happened after the reporting cutoff |
| is_approved_status | Raw `conversation_status` matches an approved value (case-sensitive) |
| flag_status_contradiction | Source `qualified_flag` disagrees with the cleaned status |

## demos

| Column | Meaning |
|---|---|
| demo_id | Unique demo identifier |
| visitor_id | Visitor linked to the demo |
| demo_scheduled_at | Timestamp when demo was scheduled |
| demo_completed_at | Timestamp when demo was completed, if applicable |
| demo_status | Demo outcome/status |
| no_show_flag | Boolean flag for no-show reporting |

### demos_clean additions

| Column | Meaning |
|---|---|
| demo_status_clean | Standardised status (Completed, No Show, Scheduled, ...) |
| no_show_flag_clean | No-show derived from the cleaned status |
| is_future_demo | Demo scheduled after the reporting cutoff |
| is_approved_status | Raw `demo_status` matches an approved value (case-sensitive) |
| is_duplicate_demo_record | Redundant copy of an earlier `demo_id`; excluded from reporting |
| no_show_status_contradiction | Source `no_show_flag` disagrees with the cleaned status |

## deals

| Column | Meaning |
|---|---|
| deal_id | Unique deal identifier |
| visitor_id | Visitor linked to the deal |
| close_date | Date when deal was closed or updated |
| deal_status | Closed Won, Closed Lost, or Open |
| deal_value | Deal value in USD |

### deals_clean additions

| Column | Meaning |
|---|---|
| revenue_value_clean | Deal value counted only when the deal is Closed Won and the value is positive, otherwise 0 |
| is_future_deal | Close date is after the reporting cutoff |
| has_invalid_value | Closed-won deal with a missing or non-positive value |

## experiments

| Column | Meaning |
|---|---|
| experiment_id | Unique experiment assignment identifier |
| visitor_id | Visitor assigned to experiment |
| variant | A/B test group |
| experiment_name | Name of the experiment |
| assigned_at | Timestamp of assignment |

### experiments_clean additions

| Column | Meaning |
|---|---|
| variant_clean | Trimmed variant label |
| is_valid_variant | Variant is A or B; anything else is an invalid assignment |

## sales_reps

| Column | Meaning |
|---|---|
| rep_id | Sales rep identifier |
| rep_name | Synthetic rep name |
| region | Rep region |
| team | Rep team |

## lead_sources

| Column | Meaning |
|---|---|
| lead_source | Approved lead source |
| source_category | Inbound, Paid, Partner, or Campaign |
| monthly_budget_usd | Synthetic monthly spend estimate |

`sales_reps.csv` and `lead_sources.csv` are reference tables. They carry no
clean columns because nothing in them needs standardising.

## Output files

These files live in `data/outputs/`. They are the only inputs the dashboard
and the alert scripts read, so every number shown anywhere in the project
comes from here.

### data_profile_summary.csv

| Column | Meaning |
|---|---|
| table_name | Clean table the profile row describes |
| column_name | Column profiled |
| row_count | Rows in the table |
| missing_count | Null values in the column |
| missing_pct | Missing share as a percentage |
| unique_count | Distinct non-null values |

### dq_issue_register.csv

| Column | Meaning |
|---|---|
| issue_name | Name of the defect |
| dimension | Completeness, Consistency, Validity, Uniqueness, or Timeliness |
| affected_table | Table the defect was found in |
| issue_count | Rows affected |
| business_risk | Why the defect distorts a business decision |
| validation_needed | What must be checked before acting |

### funnel_kpis.csv

| Column | Meaning |
|---|---|
| metric | KPI name |
| value | KPI value for the reporting window |

### weekly_recommendations.csv

| Column | Meaning |
|---|---|
| visit_week | Week of the visit |
| visitors | Visitors counted that week |
| high_intent_visitors | Visitors with `intent_score` >= 75 |
| high_intent_with_conversation | High-intent visitors who had a conversation |
| high_intent_no_followup | High-intent visitors with no conversation |
| conversations | Conversations linked to counted visitors |
| demos | Demos counted (duplicates removed) |
| wins | Closed-won deals |
| revenue | Clean revenue from closed-won deals with a valid value |
| recommendation | One revenue-focused action for that week |

### lead_source_performance.csv

| Column | Meaning |
|---|---|
| lead_source | Standardised lead source |
| visitors | Visitors from that source |
| visitors_with_conversation | Of those, how many had a conversation |
| visitors_with_demo | Of those, how many had a demo |
| closed_won_deals | Closed-won deals |
| won_revenue | Clean revenue from that source |
| visitor_to_conversation_rate | Conversation rate for the source |
| demo_to_close_won_rate | Close rate from demo to won |

### experiment_readout.csv

| Column | Meaning |
|---|---|
| variant | Experiment variant (A or B) |
| assigned_visitors | Valid visitors assigned to the variant |
| visitors_with_conversation | Assigned visitors with a conversation |
| visitors_with_demo | Assigned visitors with a demo |
| closed_won_deals | Closed-won deals among them |
| won_revenue | Clean revenue from them |
| conversation_rate | Conversation rate |
| demo_rate | Demo rate |
| win_rate | Closed-won rate |
| revenue_per_assigned_visitor | Revenue per assigned visitor |
| excluded_assignments | Assignments excluded for that variant, and why |

### experiment_assignment_audit.csv

| Column | Meaning |
|---|---|
| stage | Step of the assignment filtering |
| assignment_rows | Rows remaining at that step |
| explanation | What the step removed and why |

Every assignment row is accounted for in this file, so the readout can be
audited back to the raw experiment table.

### followup_alerts.csv

| Column | Meaning |
|---|---|
| visit_week | Week of the visit |
| high_intent_visitors | High-intent visitors that week |
| high_intent_with_conversation | Of those, how many were followed up |
| high_intent_no_followup | Of those, how many were not |
| gap_rate | Share of high-intent visitors with no follow-up |
| priority | Priority assigned to the week |
| recommended_action | The action a rep should take |

### ai_agent_tasks.csv

| Column | Meaning |
|---|---|
| task_id | Task identifier |
| visit_week | Week the task came from |
| task_type | Type of follow-up task |
| priority | Priority assigned to the task |
| trigger_metric | Metric that triggered the task |
| trigger_value | Value of that metric |
| agent_goal | What the task is trying to achieve |
| suggested_workflow | Steps an agent would follow |
| human_review_needed | Whether a human must approve before acting |

### run_metadata.csv

| Column | Meaning |
|---|---|
| setting | Run setting name |
| value | Value used for that run |

Records the reporting cutoff, the reporting window, and the row counts of each
input, so any output can be traced back to the run that produced it.

### segment_funnel_performance.csv

| Column | Meaning |
|---|---|
| segment_type | Which cut is being shown: device_type, page_viewed, intent_band, or country |
| segment_value | The member of that group |
| visitors | Reporting visitors in the group |
| visitors_with_conversation | Of those, how many had a conversation |
| visitors_with_demo | Of those, how many had a demo scheduled |
| closed_won_deals | Closed-won deals in the group |
| won_revenue | Clean revenue from the group |
| visitor_to_conversation_rate | Conversation rate inside the group |
| demo_to_close_won_rate | Close rate from demo to won inside the group |
| revenue_per_visitor | Clean revenue divided by visitors |

Every segment type describes the same population: the visitors, conversations,
demos, wins, and revenue add up to the headline KPI values in each cut.

### weekly_funnel_trend.csv

| Column | Meaning |
|---|---|
| visit_week | The week the visitors belong to |
| visitors | Visitors counted that week |
| visitors_change_pct | Change against the previous week, empty in the first week |
| conversations | Conversations linked to counted visitors |
| visitor_to_conversation_rate | Conversation rate that week |
| demos | Demos counted that week |
| conversation_to_demo_rate | Demo rate that week |
| wins | Closed-won deals that week |
| demo_to_close_won_rate | Close rate that week |
| revenue | Clean revenue that week |
| revenue_change_pct | Change against the previous week, empty when the previous week had no revenue |
| high_intent_no_followup | High-intent visitors with no conversation that week |
| high_intent_gap_rate | Share of that week's visitors with no conversation |

A percent change is left empty when it is undefined: the first week has no
previous week, and a week that follows a zero-revenue week has no base to
compare against.
