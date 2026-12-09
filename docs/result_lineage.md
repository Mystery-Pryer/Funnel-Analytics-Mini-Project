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
        +--> data/outputs/lead_source_performance.csv
        +--> data/outputs/experiment_readout.csv
        +--> data/outputs/experiment_assignment_audit.csv
        +--> data/outputs/run_metadata.csv
                    |
                    +--> scripts/analyze_segments.py
                    |       +--> data/outputs/segment_funnel_performance.csv
                    |       +--> data/outputs/weekly_funnel_trend.csv
                    |
                    +--> scripts/generate_followup_alerts.py
                    |       +--> data/outputs/followup_alerts.csv
                    |
                    +--> scripts/generate_ai_agent_tasks.py
                            +--> data/outputs/ai_agent_tasks.csv

scripts/render_dashboard_preview.py
        |
        +--> power_bi/dashboard.png
```

The SQL layer reads the same raw files and reproduces the same numbers:

```text
data/raw/*.csv
        |
        v
sql/01_create_tables.sql  ->  sql/06_load_csvs.sql
        |
        v
sql/02_data_quality_checks.sql
sql/03_funnel_kpis.sql
sql/04_experiment_analysis.sql
sql/05_reconcile_python_outputs.sql   -> compares SQL with the Python outputs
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
| `data/outputs/lead_source_performance.csv` | `scripts/preprocess_funnel_data.py` | `build_lead_source_performance()` |
| `data/outputs/experiment_readout.csv` | `scripts/preprocess_funnel_data.py` | `build_experiment_readout()` |
| `data/outputs/experiment_assignment_audit.csv` | `scripts/preprocess_funnel_data.py` | `build_experiment_assignment_audit()` |
| `data/outputs/run_metadata.csv` | `scripts/preprocess_funnel_data.py` | `build_run_metadata()` |
| `data/outputs/segment_funnel_performance.csv` | `scripts/analyze_segments.py` | `build_segment_funnel_performance()` |
| `data/outputs/weekly_funnel_trend.csv` | `scripts/analyze_segments.py` | `build_weekly_funnel_trend()` |
| `data/outputs/followup_alerts.csv` | `scripts/generate_followup_alerts.py` | `build_followup_alerts()` |
| `data/outputs/ai_agent_tasks.csv` | `scripts/generate_ai_agent_tasks.py` | `build_tasks()` |
| `power_bi/dashboard.png` | `scripts/render_dashboard_preview.py` | `main()` |

## Important distinction

### Python output layer

The Python output layer creates the saved CSV results used in the README and Power BI dashboard.

Use these files first for Power BI, Looker Studio, Excel, or portfolio screenshots:

```text
data/outputs/funnel_kpis.csv
data/outputs/dq_issue_register.csv
data/outputs/weekly_recommendations.csv
data/outputs/lead_source_performance.csv
data/outputs/experiment_readout.csv
data/outputs/segment_funnel_performance.csv
data/outputs/weekly_funnel_trend.csv
```

Automation outputs are generated from `weekly_recommendations.csv`:

```text
data/outputs/followup_alerts.csv
data/outputs/ai_agent_tasks.csv
```

### SQL investigation layer

The SQL files are companion scripts for SQL practice, repeatable checks, and
validation. They are executed against SQL Server Express, not left as
untested theory.

| SQL file | Purpose |
|---|---|
| `sql/01_create_tables.sql` | Create SQL Server tables for loading the CSV data. |
| `sql/06_load_csvs.sql` | Load the raw CSV files through staging tables, handling headers, booleans, and Windows line endings. |
| `sql/02_data_quality_checks.sql` | Investigate business-rule defects with SQL evidence. |
| `sql/03_funnel_kpis.sql` | Calculate funnel KPIs and performance slices in SQL. |
| `sql/04_experiment_analysis.sql` | Compare A/B experiment outcomes by variant. |
| `sql/05_reconcile_python_outputs.sql` | Recreate the Python KPI, issue, weekly, and lead source numbers in SQL for validation. |
| `sql/run_sql_layer.ps1` | Run the whole SQL layer end to end and print the reconciliation report. |

## How the two layers are kept in agreement

The saved KPI output applies these rules:

- Reporting cutoff `2026-04-30`; later records are excluded and counted as
  a timeliness defect.
- Keep only conversations, demos, and deals linked to valid visitors.
- Exclude duplicate demo records, keeping the first row per `demo_id`.
- Test conformity on the raw source value, not on the cleaned value.
- Compare statuses, lead sources, and countries case sensitively.
- Count a win as any closed-won deal, and count revenue only when the deal
  also carries a positive value.

A SQL query must apply the same rules to reproduce the same numbers.
`sql/05_reconcile_python_outputs.sql` is that SQL version of the Python
output logic, and `sql/run_sql_layer.ps1` runs it and prints the comparison.
The current run matches exactly on all eleven KPIs, all fifteen issue
counts, the weekly trend totals, and the lead source table.

## Current committed KPI snapshot

The current saved KPI output is:

| Metric | Value |
|---|---:|
| Visitors | 642 |
| Visitors with conversation | 302 |
| Visitors with demo scheduled | 124 |
| Visitors with demo completed | 81 |
| Closed won deals | 26 |
| Closed won deals with valid value | 22 |
| Clean won revenue | 204,000 |
| Visitor to conversation rate | 0.4704 |
| Conversation to demo rate | 0.4106 |
| Demo completion rate | 0.6532 |
| Demo to close won rate | 0.3210 |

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
