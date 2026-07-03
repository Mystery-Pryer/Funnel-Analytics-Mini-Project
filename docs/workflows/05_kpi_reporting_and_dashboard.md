# Workflow 05: KPI Reporting and Dashboard

## Purpose

This note explains how the project turns cleaned evidence into business-facing metrics and dashboard planning.

The goal is not only to show numbers. The goal is to show whether the funnel is working and whether the data behind the funnel can be trusted.

## Main SQL file

```text
sql/03_funnel_kpis.sql
```

## Main output files

```text
data/outputs/funnel_kpis.csv
data/outputs/weekly_recommendations.csv
data/outputs/dq_issue_register.csv
```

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

The KPI SQL uses a one-row-per-visitor pattern before calculating rates.

Why?

If a visitor has multiple demos or multiple deal rows, a direct join can inflate counts. Aggregating each table to visitor level first makes the funnel metrics safer.

## Dashboard design

The planned dashboard should include:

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
Demos scheduled: 125
Demos completed: 80
Closed-won deals: 27
Clean won revenue: 204,000
```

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
DQ checks first -> KPI calculation second -> dashboard third
```

## Interview explanation

Use this explanation:

```text
I created funnel KPIs to show how visitors move from website activity to sales conversation, demo, and closed-won revenue. Before trusting the dashboard, I also created DQ checks and an issue register so the business can see which metrics may be affected by missing IDs, duplicate demos, invalid statuses, or bad deal values.
```
