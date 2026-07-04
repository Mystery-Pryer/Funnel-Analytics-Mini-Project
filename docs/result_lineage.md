# Result Lineage

## Purpose

This document explains exactly which files produce the saved project results.

It exists to avoid one common misunderstanding:

```text
The main saved CSV results in data/outputs/ are produced by Python, not by the SQL scripts.
```

The SQL scripts are still valuable. They are companion investigation and validation scripts. The current committed output CSV files come from Python workflows.

## Current result-producing workflow

```text
scripts/generate_funnel_data.py
        |
        v
data/raw/*.csv
        |
        v
scripts/preprocess_funnel_data.py
        |
        +--> data/clean/*.csv
        +--> data/outputs/data_profile_summary.csv
        +--> data/outputs/dq_issue_register.csv
        +--> data/outputs/funnel_kpis.csv
        +--> data/outputs/weekly_recommendations.csv
                    |
                    +--> scripts/generate_followup_alerts.py
                    |       +--> data/outputs/followup_alerts.csv
                    |
                    +--> scripts/generate_ai_agent_tasks.py
                            +--> data/outputs/ai_agent_tasks.csv
```

## File-by-file lineage

| Output file | Produced by | Function / step |
|---|---|---|
| `data/raw/visitors.csv` | `scripts/generate_funnel_data.py` | `build_visitors()` |
| `data/raw/conversations.csv` | `scripts/generate_funnel_data.py` | `build_conversations()` |
| `data/raw/demos.csv` | `scripts/generate_funnel_data.py` | `build_demos()` |
| `data/raw/deals.csv` | `scripts/generate_funnel_data.py` | `build_deals()` |
| `data/raw/experiments.csv` | `scripts/generate_funnel_data.py` | `build_experiments()` |
| `data/raw/sales_reps.csv` | `scripts/generate_funnel_data.py` | `build_reference_tables()` |
| `data/raw/lead_sources.csv` | `scripts/generate_funnel_data.py` | `build_reference_tables()` |
| `data/clean/visitors_clean.csv` | `scripts/preprocess_funnel_data.py` | `clean_visitors()` |
| `data/clean/conversations_clean.csv` | `scripts/preprocess_funnel_data.py` | `clean_conversations()` |
| `data/clean/demos_clean.csv` | `scripts/preprocess_funnel_data.py` | `clean_demos()` |
| `data/clean/deals_clean.csv` | `scripts/preprocess_funnel_data.py` | `clean_deals()` |
| `data/clean/experiments_clean.csv` | `scripts/preprocess_funnel_data.py` | `clean_experiments()` |
| `data/outputs/data_profile_summary.csv` | `scripts/preprocess_funnel_data.py` | `profile_table()` |
| `data/outputs/dq_issue_register.csv` | `scripts/preprocess_funnel_data.py` | `build_dq_issue_register()` |
| `data/outputs/funnel_kpis.csv` | `scripts/preprocess_funnel_data.py` | `build_funnel_kpis()` |
| `data/outputs/weekly_recommendations.csv` | `scripts/preprocess_funnel_data.py` | `build_weekly_recommendations()` |
| `data/outputs/followup_alerts.csv` | `scripts/generate_followup_alerts.py` | `build_followup_alerts()` |
| `data/outputs/ai_agent_tasks.csv` | `scripts/generate_ai_agent_tasks.py` | `build_tasks()` |

## Important distinction

### Python output layer

The Python output layer creates the saved CSV results used in the README and Power BI dashboard.

Use these files first for Power BI, Looker Studio, Excel, or portfolio screenshots:

```text
data/outputs/funnel_kpis.csv
data/outputs/dq_issue_register.csv
data/outputs/weekly_recommendations.csv
```

Automation outputs are generated from `weekly_recommendations.csv`:

```text
data/outputs/followup_alerts.csv
data/outputs/ai_agent_tasks.csv
```

### SQL investigation layer

The SQL files are companion scripts for SQL practice, repeatable checks, and validation.

| SQL file | Purpose |
|---|---|
| `sql/01_create_tables.sql` | Create SQL Server tables for loading the CSV data. |
| `sql/02_data_quality_checks.sql` | Investigate business-rule defects with SQL evidence. |
| `sql/03_funnel_kpis.sql` | Calculate funnel KPIs and performance slices in SQL. |
| `sql/04_experiment_analysis.sql` | Compare A/B experiment outcomes by variant. |
| `sql/05_reconcile_python_outputs.sql` | Recreate the Python KPI and DQ summary logic in SQL for validation. |

## Why SQL may not always match the saved output unless rules are aligned

The saved KPI output applies Python rules such as:

- Exclude future visitors from the main KPI snapshot.
- Keep only conversations, demos, and deals linked to valid visitors.
- Exclude duplicate demo records from scheduled/completed demo counts.
- Count clean won revenue only when the deal is Closed Won and has positive deal value.

A SQL query must apply the same rules to reproduce the same KPI numbers.

That is why `sql/05_reconcile_python_outputs.sql` exists: it documents the SQL version of the current Python output logic.

## Current committed KPI snapshot

The current saved KPI output is:

| Metric | Value |
|---|---:|
| Visitors | 642 |
| Visitors with conversation | 302 |
| Visitors with demo scheduled | 125 |
| Visitors with demo completed | 80 |
| Closed won deals | 27 |
| Clean won revenue | 204,000 |
| Visitor to conversation rate | 0.4704 |
| Conversation to demo rate | 0.4139 |
| Demo completion rate | 0.6400 |
| Demo to close won rate | 0.3375 |

## Correct way to explain the project

Use this explanation:

```text
The saved project results are generated by Python. The generator creates raw synthetic SaaS funnel CSVs. The preprocessing script cleans the data, profiles it, creates the DQ issue register, calculates the main funnel KPIs, and produces weekly recommendations. Additional automation scripts turn the weekly recommendations into follow-up alerts and an AI-agent task queue prototype. The SQL files are companion investigation scripts used to test the same business rules and validate the logic in a SQL Server style.
```

## What not to say

Do not say:

```text
SQL produced all saved output CSVs.
```

That is inaccurate for the current repository.

Say instead:

```text
Python produced the saved outputs, and SQL provides repeatable investigation and validation queries.
```
