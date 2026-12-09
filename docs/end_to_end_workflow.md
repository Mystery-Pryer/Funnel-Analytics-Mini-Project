# End-to-End Project Workflow

## Purpose

This document explains how the project moves from synthetic data creation to business findings.

It answers one question:

```text
How did the project get from raw CSV files to data quality findings, funnel KPIs, dashboard-ready outputs, and automation-ready tasks?
```

## Most important clarification

The committed output files in `data/outputs/` are produced by Python.

The SQL files are a companion investigation and validation layer. They
implement the same reporting rules in SQL Server style, and they are actually
executed: `sql/run_sql_layer.ps1` loads the raw CSVs and prints a
reconciliation report that currently matches the Python outputs on every
figure.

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
                    |       +--> data/outputs/ai_agent_tasks.csv
                    |
                    +--> scripts/render_dashboard_preview.py
                            +--> power_bi/dashboard.png
```

## Supporting SQL workflow

```text
sql/01_create_tables.sql
        |
        v
sql/06_load_csvs.sql   (loads data/raw/*.csv into the tables)
        |
        +--> sql/02_data_quality_checks.sql
        +--> sql/03_funnel_kpis.sql
        +--> sql/04_experiment_analysis.sql
        +--> sql/05_reconcile_python_outputs.sql
```

Use the SQL files to investigate, validate, and practice the same business
rules. `sql/05_reconcile_python_outputs.sql` is the SQL version of the Python
output logic, and `sql/run_sql_layer.ps1` runs the whole layer and prints the
comparison.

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

### Conformity is tested on the raw value

Every conformity check runs against the value the source system actually
wrote, not against the standardised column. The clean column is normalised by
definition, so testing it would report zero defects and hide the source
problem. Checks are also case-sensitive, because `qualified` and `QUALIFIED`
are not the same source value.

### One shared reporting frame

After cleaning, `build_reporting_frame()` builds a single reporting
population, and every output file is derived from it:

```text
1. A visitor counts only if the visit happened on or before the cutoff.
2. A conversation, demo, or deal counts only if it happened on or before the
   cutoff and it links to a visitor that counts.
3. A demo counts only if it is not a redundant duplicate row.
```

The cutoff is `2026-04-30`. The generator produces visits from 1 January to
31 March, and real funnel activity (a conversation up to 96 hours after the
visit, a demo up to 12 days after the conversation) finishes in late April, so
that date keeps every genuine event and drops only the deliberately future-dated
defects. Duplicate demos are removed by `demo_id`, keeping the first
occurrence.

One frame means one population, so the dashboard, the KPI file, and the
experiment readout cannot quietly disagree about who counts. The SQL layer
reimplements the same frame, which is why the two implementations reconcile
exactly.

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
- `is_future_conversation`
- `is_future_demo`
- `is_future_deal`
- `is_duplicate_demo_record`
- `is_valid_variant`
- `is_valid_lead_source`
- `is_approved_status`
- `flag_status_contradiction`
- `no_show_status_contradiction`
- `has_invalid_value`

Every column added in this layer is listed in `docs/data_dictionary.md`.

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

## 8. KPI and recommendation layer

The project creates:

```text
data/outputs/funnel_kpis.csv
data/outputs/weekly_recommendations.csv
```

These files support the Power BI dashboard and weekly business review.

## 9. Segment and trend analysis layer

The KPI layer answers "how much". The analysis layer answers "who" and
"when". It runs in:

```text
scripts/analyze_segments.py
```

The script imports the cleaning rules and the reporting frame from
`preprocess_funnel_data.py` instead of reimplementing them, so the analysis
describes exactly the same population as the headline KPIs.

Outputs:

```text
data/outputs/segment_funnel_performance.csv
data/outputs/weekly_funnel_trend.csv
```

The segment output cuts the funnel by device, landing page, intent band, and
country. The trend output gives the weekly counts, the stage conversion rates,
and the week-over-week change, with the change left empty where it is
undefined rather than being written as zero.

## 10. Dashboard layer

The Power BI dashboard uses the generated output files first:

```text
data/outputs/funnel_kpis.csv
data/outputs/dq_issue_register.csv
data/outputs/weekly_recommendations.csv
```

The dashboard is stored in:

```text
power_bi/
```

## 11. Automation layer

The automation layer turns weekly recommendations into operational review files:

```text
scripts/generate_followup_alerts.py
scripts/generate_ai_agent_tasks.py
```

Outputs:

```text
data/outputs/followup_alerts.csv
data/outputs/ai_agent_tasks.csv
```

Business meaning:

```text
Analytics finding -> alert/task queue -> human review -> follow-up action
```

The automation is intentionally local and lightweight. In production, the same logic could connect to a CRM, Zapier, Make, n8n, Slack/email, or an LLM workflow.
