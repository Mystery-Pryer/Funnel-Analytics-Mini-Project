# Workflow 05: KPI Reporting, Dashboard, and Automation Handoff

## Purpose

This note explains how the project turns cleaned evidence into business-facing metrics, dashboard planning, and automation-ready follow-up actions.

The goal is not only to show numbers. The goal is to show whether the funnel is working, whether the data behind the funnel can be trusted, and what action the team should take next.

## Important lineage note

The saved KPI CSV output is produced by Python, not by SQL.

```text
data/outputs/funnel_kpis.csv
```

is produced by:

```text
scripts/preprocess_funnel_data.py
build_funnel_kpis()
```

The SQL KPI files are still useful, but they are companion investigation and validation scripts. They help practice and validate the logic in SQL Server style.

## Main result-producing files

```text
scripts/preprocess_funnel_data.py
scripts/generate_followup_alerts.py
scripts/generate_ai_agent_tasks.py
```

## Main SQL validation files

```text
sql/03_funnel_kpis.sql
sql/05_reconcile_python_outputs.sql
```

Use `sql/05_reconcile_python_outputs.sql` when you want SQL to mirror the exact Python output rules more closely.

## Main output files

```text
data/outputs/funnel_kpis.csv
data/outputs/weekly_recommendations.csv
data/outputs/dq_issue_register.csv
data/outputs/followup_alerts.csv
data/outputs/ai_agent_tasks.csv
data/outputs/segment_funnel_performance.csv
data/outputs/weekly_funnel_trend.csv
```

## From KPIs to analysis

The KPI file answers how much. It does not answer who or when, and a business
question such as "which campaign should get more budget?" needs both.

`scripts/analyze_segments.py` closes that gap. It imports the cleaning rules
and the reporting frame from the preprocessing script, so it cannot drift from
the KPI file, and it writes two outputs:

| Output | What it answers |
|---|---|
| `segment_funnel_performance.csv` | Which segments convert: device, landing page, intent band, country. |
| `weekly_funnel_trend.csv` | When the funnel moves: weekly counts, stage conversion rates, week-over-week change. |

Two rules make the analysis usable rather than decorative:

- Every segment view adds back up to the same visitors, conversations, demos,
  wins, and revenue as the KPI file. A cut that does not add up is a wrong cut.
- A percent change is left empty where it is undefined: no previous week, or
  a previous week with zero revenue. Writing zero or infinity there would turn
  a missing comparison into a false trend line.

## Main dashboard planning file

```text
docs/dashboard_wireframe.md
```

## Funnel KPIs

The project calculates:

- Visitors
- Visitors with conversation
- Visitors with demo scheduled
- Visitors with demo completed
- Closed-won deals
- Clean won revenue
- Visitor-to-conversation rate
- Conversation-to-demo rate
- Demo completion rate
- Demo-to-close-won rate

## Why these KPIs matter

### Visitor-to-conversation rate

Shows whether website traffic is turning into sales conversations.

### Conversation-to-demo rate

Shows whether conversations are strong enough to create demo bookings.

### Demo completion rate

Shows whether scheduled demos are actually happening.

### Demo-to-close-won rate

Shows whether completed demos are turning into revenue.

### Clean won revenue

Shows revenue after applying a basic trust rule:

```text
Closed Won + positive deal value
```

## Important technical idea

The saved Python KPI output applies these rules before calculating rates:

- Exclude future visitors from the main KPI snapshot.
- Keep only conversations, demos, and deals linked to valid visitors.
- Exclude duplicate demo records from scheduled/completed demo counts.
- Count clean won revenue only when the deal is Closed Won and has positive deal value.

A SQL query must use the same rules if it wants to reproduce the saved KPI output.

## Dashboard design

The dashboard includes:

- Top KPI row.
- Funnel view.
- Data Quality Health Panel.
- Lead Source Performance.
- High-Intent Follow-Up Gap.
- A/B Experiment Readout.
- Recommendation Box.

## Best first Power BI version

For the first dashboard, use only these files:

```text
data/outputs/funnel_kpis.csv
data/outputs/dq_issue_register.csv
data/outputs/weekly_recommendations.csv
```

Do not start with all raw tables. The output files are already easier to visualize.

## Automation handoff

The dashboard identifies business risks. The automation scripts turn those risks into reviewable outputs:

```text
data/outputs/followup_alerts.csv
data/outputs/ai_agent_tasks.csv
```

This follows the pattern:

```text
Dashboard insight -> alert/task queue -> human review -> sales follow-up action
```

The current automation is local and lightweight. In production, the same logic could connect to a CRM, workflow automation tool, Slack/email, or an LLM-powered agent.

## Recommended first dashboard page

Title:

```text
SaaS Funnel Quality & Revenue Dashboard
```

Top KPI cards:

- Valid visitors
- Visitors with conversation
- Demos scheduled
- Demos completed
- Closed-won deals
- Clean won revenue

Middle section:

- Funnel bar chart.
- Data quality issue count bar chart.

Bottom section:

- Weekly high-intent follow-up gap.
- Recommendation table.

## Current generated KPI snapshot

```text
Valid visitors: 642
Visitors with conversation: 302
Demos scheduled: 124
Demos completed: 81
Closed-won deals: 26
Closed-won deals with valid value: 22
Clean won revenue: 204,000
```

The two closed-won numbers are reported separately on purpose. A win is any
closed-won deal; revenue only counts the deals that also carry a usable
value. Reporting one number without the other was the mistake that made the
earlier version of this project ambiguous.

## Main business finding

The strongest business finding is:

```text
82 high-intent visitors had no conversation.
```

This may represent missed follow-up opportunities before spending more money on traffic.

## Common beginner mistake

A beginner may create a beautiful dashboard before checking if the data is reliable.

A better approach is:

```text
DQ checks first -> KPI calculation second -> dashboard third -> automation handoff fourth
```

## Interview explanation

Use this explanation:

```text
The saved KPI CSV is produced by the Python preprocessing script. SQL is used as a companion validation layer to test the same funnel logic and business rules. The dashboard starts from output files because those files already apply the project cleaning and KPI rules. The automation layer then turns weekly recommendations into alerts and AI-agent task queue outputs for review.
```
