# End-to-End Project Workflow

## Purpose

This document explains how the project moves from synthetic data creation to business findings.

It answers one question:

```text
How did the project get from raw CSV files to data quality findings, funnel KPIs, and dashboard-ready outputs?
```

## Most important clarification

The current saved output files in `data/outputs/` are produced by Python, not by SQL.

The SQL files are companion investigation and validation scripts. They help test the same business rules in SQL Server style, but they are not the current producer of the committed output CSV files.

For exact file-by-file lineage, see:

```text
docs/result_lineage.md
```

## Actual result-producing workflow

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
```

## Supporting SQL workflow

```text
sql/01_create_tables.sql
        |
        v
SQL Server tables loaded from CSV
        |
        +--> sql/02_data_quality_checks.sql
        +--> sql/03_funnel_kpis.sql
        +--> sql/04_experiment_analysis.sql
        +--> sql/05_reconcile_python_outputs.sql
```

Use the SQL files to investigate, validate, and practice the same business rules. Use `sql/05_reconcile_python_outputs.sql` when you want SQL to mirror the Python output logic more closely.

## 1. Data acquisition / data creation

This project does not download real company data. It creates safe synthetic data using:

```text
scripts/generate_funnel_data.py
```

The generated data simulates a SaaS funnel:

```text
Visitor -> Conversation -> Demo -> Close
```

The script creates CSV files in:

```text
data/raw/
```

Main raw tables:

- `visitors.csv`
- `conversations.csv`
- `demos.csv`
- `deals.csv`
- `experiments.csv`
- `sales_reps.csv`
- `lead_sources.csv`

## 2. Intentional dirty data injection

The generator intentionally adds dirty records so the analyst has realistic issues to investigate.

Examples:

- Missing `visitor_id` in downstream tables.
- Orphan conversations that do not match a visitor.
- Inconsistent demo status values.
- Duplicate demo records.
- Invalid or blank countries.
- Future dates.
- Invalid experiment variants.
- Closed-won deals with missing or negative values.
- High-intent visitors with no conversation.

## 3. Raw data layer

Raw data lives in:

```text
data/raw/
```

This layer answers:

```text
What did the source system give us?
```

Rule:

Do not manually edit raw files. Raw files are evidence.

## 4. EDA / profiling layer

EDA means exploratory data analysis. In this project, beginner EDA means asking simple questions:

- How many rows are in each table?
- Which fields have missing values?
- How many unique values exist?
- Are there suspicious status values?
- Are there duplicate records?
- Are dates logical?

The preprocessing script creates a profile output:

```text
data/outputs/data_profile_summary.csv
```

This file summarizes row counts, missing counts, missing percentages, and unique counts.

## 5. Cleaning and transformation layer

Cleaning and transformation happen in:

```text
scripts/preprocess_funnel_data.py
```

This script reads from:

```text
data/raw/
```

Then writes cleaned/enriched files to:

```text
data/clean/
```

Important design choice:

The cleaned files keep original source columns and add clean columns.

Example:

```text
conversation_status       = raw/source value
conversation_status_clean = standardized reporting value
```

This is intentional. The raw value is evidence. The clean value is what reporting should use.

## 6. Cleaned/enriched data layer

Cleaned data lives in:

```text
data/clean/
```

This layer answers:

```text
What did we standardize, flag, or prepare for analysis?
```

Examples of clean fields:

- `lead_source_clean`
- `country_clean`
- `conversation_status_clean`
- `qualified_flag_clean`
- `demo_status_clean`
- `no_show_flag_clean`
- `revenue_value_clean`
- `variant_clean`
- `is_high_intent`
- `is_future_visit`
- `is_duplicate_demo_record`

## 7. Data quality issue register

The project creates:

```text
data/outputs/dq_issue_register.csv
```

This is the main data quality findings table.

It includes:

- Issue name.
- Data quality dimension.
- Affected table.
- Issue count.
- Business risk.
- Validation needed.

This file is important because it turns technical defects into business language.

Example mental model:

```text
Missing visitor_id
-> cannot connect visitor to conversation/demo/deal
-> attribution breaks
-> conversion and revenue reporting become unreliable
```

## 8. Funnel KPI output

The saved KPI output is:

```text
data/outputs/funnel_kpis.csv
```

It is produced by:

```text
scripts/preprocess_funnel_data.py
build_funnel_kpis()
```

The saved KPI output applies these Python rules:

- Exclude future visitors from the main KPI snapshot.
- Keep only conversations, demos, and deals linked to valid visitors.
- Exclude duplicate demo records from scheduled/completed demo counts.
- Count clean won revenue only when the deal is Closed Won and has positive deal value.

Current generated KPI snapshot:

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

## 9. Weekly recommendations output

The project creates:

```text
data/outputs/weekly_recommendations.csv
```

This file supports revenue-focused weekly reporting. It highlights weekly high-intent follow-up gaps and adds a recommendation.

## 10. SQL table layer

SQL table definitions are in:

```text
sql/01_create_tables.sql
```

This file creates SQL Server tables for loading the CSV files.

## 11. SQL data quality investigations

Data quality checks are in:

```text
sql/02_data_quality_checks.sql
```

This file uses the investigation frame:

```text
rule -> scope -> defect -> SQL evidence -> interpretation -> business risk -> validation needed
```

The SQL checks investigate issues such as:

- Missing visitor IDs.
- Orphan records.
- Non-standard statuses.
- Demo date before conversation date.
- No-show flag contradictions.
- Closed-won deals with bad values.
- Invalid experiment variants.
- High-intent visitors without conversation.

## 12. SQL KPI and reconciliation scripts

General SQL KPI queries are in:

```text
sql/03_funnel_kpis.sql
```

SQL reconciliation for the Python output layer is in:

```text
sql/05_reconcile_python_outputs.sql
```

Use `sql/05_reconcile_python_outputs.sql` when the goal is to mirror the saved Python KPI and DQ issue logic.

## 13. SQL experiment analysis

Experiment analysis is in:

```text
sql/04_experiment_analysis.sql
```

This file compares A/B test variants.

It answers:

```text
Did variant A or variant B show better funnel outcomes?
```

It compares:

- Assigned visitors.
- Visitors with conversation.
- Visitors with demo.
- Closed-won deals.
- Won revenue.
- Conversation rate.
- Demo rate.
- Win rate.
- Revenue per assigned visitor.

Important limitation:

This is descriptive analysis only. It compares observed rates. It does not prove statistical significance.

## 14. Dashboard planning layer

Dashboard planning is documented in:

```text
docs/dashboard_wireframe.md
```

Recommended first reporting data sources:

```text
data/outputs/funnel_kpis.csv
data/outputs/dq_issue_register.csv
data/outputs/weekly_recommendations.csv
```

The planned dashboard includes:

- Top KPI row.
- Funnel view.
- Data Quality Health Panel.
- Lead Source Performance.
- High-Intent Follow-Up Gap.
- A/B Experiment Readout.
- Recommendation Box.

## 15. Stakeholder communication layer

Business communication is documented in:

```text
docs/stakeholder_update.md
```

This file turns findings into:

- Summary.
- Key findings.
- Business risk.
- Recommendations.
- Validation questions.

## 16. Interview explanation layer

Interview preparation is documented in:

```text
docs/interview_talking_points.md
docs/workflows/06_interview_defense.md
```

Use these files to practice explaining:

- Why the project exists.
- What problem it solves.
- What data quality issues were investigated.
- What Python and SQL did.
- What the business risk is.
- What you would improve next.

## Correct explanation

Use this explanation:

```text
Python generates the raw synthetic SaaS funnel CSVs. Python preprocessing creates the cleaned files, profile summary, DQ issue register, funnel KPI output, and weekly recommendations. SQL is used as a companion investigation and validation layer to test the same business rules and explain the analysis in SQL Server style.
```
