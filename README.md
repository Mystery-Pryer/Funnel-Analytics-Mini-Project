# SaaS Funnel Data Quality & Analytics Mini Project

## Business Context

This portfolio project simulates a SaaS sales funnel where website visitors can start a conversation, schedule a demo, and eventually become closed-won customers.

The project uses synthetic data only. It is not real company data and does not contain credentials, private customer records, or production exports.

## Problem Statement

Sales and growth teams rely on funnel dashboards to answer revenue questions:

- Which lead sources create qualified pipeline?
- Where do high-intent visitors drop off?
- Are demos and closed-won revenue being reported accurately?
- Can an A/B test be trusted if the underlying tracking data is messy?

This project investigates those questions from a Data Quality / Data Wrangling Analyst point of view. The core mindset is:

```text
rule -> scope -> defect -> SQL evidence -> interpretation -> business risk -> validation needed
```

## Tools Used

- Python
- pandas
- NumPy
- SQL Server / T-SQL
- CSV files
- Markdown documentation
- Git and GitHub

## Dataset Summary

The synthetic dataset represents a SaaS funnel with these CSV tables:

- `visitors`
- `conversations`
- `demos`
- `deals`
- `experiments`
- `sales_reps`
- `lead_sources`

Raw CSVs are generated in `data/raw/`. Cleaned CSVs and analysis outputs are generated in `data/clean/` and `data/outputs/`.

## Funnel Stages

```text
Visitor -> Conversation -> Demo -> Close
```

- Visitor: a website session with source, country, device, page viewed, and intent score.
- Conversation: a chat or sales follow-up with status and qualification flag.
- Demo: a scheduled product demo with completion/no-show status.
- Close: a sales deal with status and deal value.

`intent_score` is a synthetic page-based score used to flag high-intent visitors before checking whether a sales conversation occurred.

## Data Quality Dimensions

This project includes checks for:

- Completeness
- Validity
- Conformity and standardization
- Referential integrity
- Uniqueness
- Timeliness
- Consistency

## Intentional Data Quality Problems

The synthetic data includes realistic issues such as:

- Missing `visitor_id` in downstream tables
- Conversations with no matching visitor
- Demos scheduled before conversations
- Inconsistent demo statuses such as `Completed`, `completed`, `done`, `No Show`, `no_show`, and `missed`
- Duplicate demo records
- Null or negative deal values
- Invalid or blank country values
- Inconsistent lead source casing
- Future dates
- Experiment variants outside A/B
- Contradictions between `no_show_flag` and `demo_status`
- Deals closed before demo dates
- High-intent visitors with no follow-up conversation
- Non-approved conversation statuses

## Key KPIs

- Visitor count
- Visitor-to-conversation rate
- Conversation-to-demo rate
- Demo completion rate
- Demo-to-close-won rate
- Closed-won deals
- Clean won revenue
- Revenue by lead source
- High-intent visitors without follow-up
- A/B test demo and win rates

## Current Generated Findings

These results come from the current generated synthetic dataset in `data/outputs/`.

### Funnel snapshot

| Metric | Value |
|---|---:|
| Valid visitors | 642 |
| Visitors with conversation | 302 |
| Visitors with demo scheduled | 125 |
| Visitors with demo completed | 80 |
| Closed-won deals | 27 |
| Clean won revenue | 204,000 |
| Visitor-to-conversation rate | 47.04% |
| Conversation-to-demo rate | 41.39% |
| Demo completion rate | 64.00% |
| Demo-to-close-won rate | 33.75% |

### Top data quality / business issues

| Issue | Count | Why it matters |
|---|---:|---|
| High-intent visitors with no conversation | 82 | Possible missed revenue-ready visitors. |
| Future visitor or demo dates | 28 | Current-period dashboard may include activity that has not happened yet. |
| Missing `visitor_id` in downstream tables | 23 | Later funnel events cannot be tied back to visitor source, intent, or experiment. |
| Invalid or blank country | 12 | Regional performance and routing analysis may be misleading. |
| Duplicate demo records | 10 | Demo counts and conversion rates may be inflated. |
| Closed-won deals with null or negative value | 9 | Revenue reporting may be understated, overstated, or hard to reconcile. |
| Experiment variants outside A/B | 9 | A/B test readout may include invalid treatment groups. |

## Project Workflow

1. Generate synthetic raw funnel data with Python.
2. Profile raw data for missing, invalid, duplicated, and inconsistent records.
3. Clean and standardize common fields with pandas.
4. Create the saved CSV outputs in `data/clean/` and `data/outputs/` with Python.
5. Use SQL scripts as a companion investigation and validation layer.
6. Calculate funnel KPIs and A/B experiment metrics.
7. Create stakeholder-ready findings and weekly recommendations.
8. Document talking points for internship interviews.

## Workflow Documentation

For a deeper explanation of how the project moves from raw CSVs to profiling, cleaning, SQL checks, KPI outputs, and dashboard planning, see:

- [Result lineage](docs/result_lineage.md)
- [End-to-end workflow](docs/end_to_end_workflow.md)
- [Data generation](docs/workflows/01_data_generation.md)
- [EDA and profiling](docs/workflows/02_eda_and_profiling.md)
- [Cleaning and transformation](docs/workflows/03_cleaning_and_transformation.md)
- [SQL data quality investigation](docs/workflows/04_sql_data_quality_investigation.md)
- [KPI reporting and dashboard](docs/workflows/05_kpi_reporting_and_dashboard.md)

SQL reconciliation for the Python-generated outputs is available in [`sql/05_reconcile_python_outputs.sql`](sql/05_reconcile_python_outputs.sql).

## Dashboard Plan

The dashboard design is documented in [docs/dashboard_wireframe.md](docs/dashboard_wireframe.md). A dashboard screenshot will be added later after building the Power BI, Looker Studio, or Excel view.

## How To Run

Install dependencies:

```bash
pip install -r requirements.txt
```

Generate raw synthetic data:

```bash
python scripts/generate_funnel_data.py
```

Clean and profile the data:

```bash
python scripts/preprocess_funnel_data.py
```

Review generated outputs:

- `data/outputs/data_profile_summary.csv`
- `data/outputs/dq_issue_register.csv`
- `data/outputs/funnel_kpis.csv`
- `data/outputs/weekly_recommendations.csv`

## What This Project Demonstrates

This project demonstrates portfolio-ready practice in:

- Building synthetic business data safely
- Data profiling and cleaning with pandas
- Writing SQL Server / T-SQL data quality checks
- Translating data defects into business risks
- Calculating funnel metrics
- Preparing dashboard requirements
- Using AI prompts as analysis support, not as a replacement for validation
- Explaining findings in a revenue-focused way

## Portfolio Review Status

This repository is a strong match for a Data Analytics / AI Agent Intern application because it mirrors a Visitor -> Conversation -> Demo -> Close funnel and connects SQL, pandas, data quality checks, KPI reporting, dashboard planning, and AI-assisted analysis prompts.

Next recommended polish items:

1. Add a Power BI / Looker Studio / Excel dashboard screenshot.
2. Run the SQL scripts in a SQL Server tool and save a result screenshot.
3. Add one small automation demo later using n8n, Zapier, Make, or Power Automate.

## Status

In Progress / Portfolio project
