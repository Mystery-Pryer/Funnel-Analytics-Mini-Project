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
- Can analytics findings be turned into a simple operational follow-up alert or AI-agent task queue?

This project investigates those questions from a Data Quality / Data Wrangling Analyst point of view. The core mindset is:

```text
rule -> scope -> defect -> SQL evidence -> interpretation -> business risk -> validation needed
```

## Tools Used

- Python
- pandas
- NumPy
- SQL Server / T-SQL
- Power BI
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

`intent_score` is a synthetic page-based score used to flag high-intent visitors before checking whether a sales conversation occurred. It is not a machine learning model; it is a transparent simulation rule for this portfolio dataset. More detail is available in the [data dictionary](docs/data_dictionary.md).

## Synthetic Intent Score Logic

The project simulates buying intent from website behavior before checking whether sales follow-up happened.

The scoring pattern is:

```text
page viewed -> base intent score -> random variation -> final intent_score
```

Example scoring logic:

| Visitor behavior | Intent idea |
|---|---|
| Homepage visit | Low general interest |
| Docs or FAQ page | Research intent |
| Case studies page | Looking for proof or examples |
| Pricing page | High commercial intent |
| Demo page | Very high demo intent |
| Product/AI-agent page | High product interest |

After assigning the page-based base score, the generator adds random variation so visitors on the same page do not all receive the exact same score. The final score is kept between 1 and 100.

In preprocessing, visitors are flagged as high-intent when:

```text
intent_score >= 75
```

Conversation records are intentionally kept separate from `intent_score`. The score estimates interest before follow-up, while a conversation record shows that follow-up actually happened. This lets the project identify high-intent visitors who did not receive a sales conversation.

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
8. Build a Power BI dashboard from the generated CSV outputs.
9. Generate follow-up alerts and an AI-agent task queue prototype from the weekly recommendations.
10. Document the workflow, result lineage, and dashboard design.

## Workflow Documentation

For a deeper explanation of how the project moves from raw CSVs to profiling, cleaning, SQL checks, KPI outputs, dashboarding, and automation, see:

- [Data dictionary](docs/data_dictionary.md)
- [Result lineage](docs/result_lineage.md)
- [End-to-end workflow](docs/end_to_end_workflow.md)
- [Data generation](docs/workflows/01_data_generation.md)
- [EDA and profiling](docs/workflows/02_eda_and_profiling.md)
- [Cleaning and transformation](docs/workflows/03_cleaning_and_transformation.md)
- [SQL data quality investigation](docs/workflows/04_sql_data_quality_investigation.md)
- [KPI reporting and dashboard](docs/workflows/05_kpi_reporting_and_dashboard.md)
- [Automation demo](docs/automation_demo.md)

SQL reconciliation for the Python-generated outputs is available in [`sql/05_reconcile_python_outputs.sql`](sql/05_reconcile_python_outputs.sql).

## Power BI Dashboard

The Power BI dashboard was built manually from the Python-generated output files:

- `data/outputs/funnel_kpis.csv`
- `data/outputs/dq_issue_register.csv`
- `data/outputs/weekly_recommendations.csv`

Dashboard artifacts are stored in:

```text
power_bi/
```

Key files:

- `power_bi/funnle_analytic_dashboard.pbix`
- `power_bi/funnle_analytic_dashboard.pbip`
- `power_bi/funnle_analytic_dashboard.Report/`
- `power_bi/funnle_analytic_dashboard.SemanticModel/`
- `power_bi/dashboard.png`

Dashboard preview:

![Power BI Funnel Dashboard](power_bi/dashboard.png)

The `.pbix` file is the editable Power BI Desktop artifact. The `.pbip`, `.Report`, and `.SemanticModel` files provide a source-control-friendly Power BI project structure.

The dashboard design is documented in [docs/dashboard_wireframe.md](docs/dashboard_wireframe.md).

## Automation and AI-Agent Task Queue Demo

The automation layer turns weekly recommendation output into operational review files.

Input:

```text
data/outputs/weekly_recommendations.csv
```

Scripts:

```text
scripts/generate_followup_alerts.py
scripts/generate_ai_agent_tasks.py
```

Outputs:

```text
data/outputs/followup_alerts.csv
data/outputs/ai_agent_tasks.csv
```

Business rules:

```text
high_intent_no_followup > 0

demos > 0 and wins == 0
```

Business meaning: high-intent visitors with no conversation may represent missed sales follow-up. Demo weeks with no wins may need conversion or no-show review. The automation converts those findings into alert and task-queue files for weekly review.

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

Generate automation outputs:

```bash
python scripts/generate_followup_alerts.py
python scripts/generate_ai_agent_tasks.py
```

Review generated outputs:

- `data/outputs/data_profile_summary.csv`
- `data/outputs/dq_issue_register.csv`
- `data/outputs/funnel_kpis.csv`
- `data/outputs/weekly_recommendations.csv`
- `data/outputs/followup_alerts.csv`
- `data/outputs/ai_agent_tasks.csv`

## What This Project Demonstrates

This project demonstrates practice in:

- Building synthetic business data safely
- Data profiling and cleaning with pandas
- Writing SQL Server / T-SQL data quality checks
- Translating data defects into business risks
- Calculating funnel metrics
- Building a Power BI dashboard from generated analytics outputs
- Creating lightweight automation outputs from analytics findings
- Prototyping an AI-agent task queue for future workflow integration
- Using AI prompts as analysis support, not as a replacement for validation
- Explaining findings in a revenue-focused way

## Limitations and Future Improvements

- The dataset is synthetic and designed for portfolio demonstration, not production decision-making.
- The automation scripts create local CSV outputs and do not currently send tasks to a CRM or workflow tool.
- A production version could connect the task queue to HubSpot, Pipedrive, Slack/email, Zapier, Make, n8n, or an LLM workflow.
- A future version could add predictive lead scoring, transcript analysis, or deployed dashboard refresh automation.
