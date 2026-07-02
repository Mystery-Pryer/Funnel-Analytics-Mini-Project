# SaaS Funnel Data Quality & Analytics Mini Project

## Business Context

This beginner portfolio project simulates a SaaS sales funnel where website visitors can start a conversation, schedule a demo, and eventually become closed-won customers.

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
- SQL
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

## Project Workflow

1. Generate synthetic raw funnel data.
2. Profile raw data for missing, invalid, duplicated, and inconsistent records.
3. Clean and standardize common fields with pandas.
4. Write SQL checks that turn business rules into evidence.
5. Calculate funnel KPIs and A/B experiment metrics.
6. Create stakeholder-ready findings and weekly recommendations.
7. Document talking points for internship interviews.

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

This project demonstrates beginner-friendly, portfolio-ready practice in:

- Building synthetic business data safely
- Data profiling and cleaning with pandas
- Writing SQL data quality checks
- Translating data defects into business risks
- Calculating funnel metrics
- Preparing dashboard requirements
- Using AI prompts as analysis support, not as a replacement for validation
- Explaining findings in a revenue-focused way

## Status

In Progress / Portfolio project
