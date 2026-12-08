# Dashboard Wireframe

The dashboard as built. The interactive version is the Power BI project in
`power_bi/`; the preview image `power_bi/dashboard.png` is rendered from the
same output files by `scripts/render_dashboard_preview.py`.

## Page Title

```text
SaaS Funnel Quality & Revenue Dashboard
Visitor -> Conversation -> Demo -> Close | reporting cutoff 2026-04-30
```

## Top KPI Row

Six cards, all driven by `data/outputs/funnel_kpis.csv`:

| Card | Value |
|---|---:|
| Visitors | 642 |
| Conversations | 302 |
| Demos Scheduled | 124 |
| Demos Completed | 81 |
| Closed Won | 26 |
| Clean Revenue | $204K |

## Funnel Progression

Horizontal bar chart, one bar per funnel stage:

```text
Visitors -> Conversations -> Demos scheduled -> Demos completed -> Closed won
```

Source: `funnel_kpis.csv`, first five metrics.

## Weekly Follow-Up Gap

Column chart of `high_intent_no_followup` per week, from
`weekly_recommendations.csv`.

This is the operational question behind the whole project: which weeks did
sales leave revenue-ready visitors without a conversation.

## Data Quality Issues

Horizontal bar chart of the ten largest issues by row count, from
`dq_issue_register.csv`.

## Weekly Recommendations

Table, sorted by week:

| Column | Source |
|---|---|
| Week | `visit_week` |
| High-intent no follow-up | `high_intent_no_followup` |
| Demos | `demos` |
| Wins | `wins` |
| Revenue | `revenue` |

## Lead Source Performance

Table, from `lead_source_performance.csv`:

| Column | Source |
|---|---|
| Lead source | `lead_source` |
| Visitors | `visitors` |
| Conversations | `visitors_with_conversation` |
| Demos | `visitors_with_demo` |
| Won | `closed_won_deals` |
| Revenue | `won_revenue` |
| Conv. rate | `visitor_to_conversation_rate` |

## A/B Experiment Readout

Table, from `experiment_readout.csv`:

| Column | Source |
|---|---|
| Variant | `variant` |
| Assigned | `assigned_visitors` |
| Conversations | `visitors_with_conversation` |
| Demos | `visitors_with_demo` |
| Won | `closed_won_deals` |
| Revenue | `won_revenue` |
| Win rate | `win_rate` |

## Data Quality Issue Register

Table with the issue, its dimension, and the number of rows affected, from
`dq_issue_register.csv`.

## Recommendation Text

Each week carries one recommended action, for example:

```text
Prioritize same-week follow-up for high-intent visitors before adding more paid traffic.
```

The rule behind it is in `scripts/preprocess_funnel_data.py`:
`high_intent_no_followup > 5` picks the follow-up message, otherwise the
message is about demo and revenue value completeness.

## Rules the Dashboard Follows

- Every figure comes from a file in `data/outputs/`. Nothing is typed in.
- A win is any closed-won deal. Revenue only counts the deals that also carry
  a usable value, which is why `Closed Won` (26) and `Clean Revenue` (204K)
  are different numbers.
- The reporting cutoff is `2026-04-30`. Future-dated records are excluded
  from every view and counted as a defect.
- The weekly table is sorted by week, not by the recommendation text.
