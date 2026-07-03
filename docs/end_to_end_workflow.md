# End-to-End Project Workflow

## Purpose of this document

This document explains how the project moves from synthetic data creation to business findings.

It answers one question:

```text
How did the project get from raw CSV files to data quality findings, funnel KPIs, and dashboard-ready outputs?
```

## Simple mental model

```text
Generate raw data
-> Inspect and profile
-> Clean and standardize
-> Create evidence outputs
-> Run SQL investigations
-> Calculate KPIs
-> Prepare dashboard and stakeholder findings
```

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

### Why synthetic data?

Synthetic data allows the project to show realistic data quality problems without exposing private customer data, real company exports, or credentials.

## 2. Intentional dirty data injection

The generator intentionally adds dirty records so the analyst has something realistic to investigate.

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

### Why add dirty data?

Real business data is rarely perfect. The goal is not only to make a clean dataset. The goal is to practice finding which problems affect business trust, reporting, and revenue decisions.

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

- Issue name
- Data quality dimension
- Affected table
- Issue count
- Business risk
- Validation needed

This file is important because it turns technical defects into business language.

Example mental model:

```text
Missing visitor_id
-> cannot connect visitor to conversation/demo/deal
-> attribution breaks
-> conversion and revenue reporting become unreliable
```

## 8. SQL table layer

SQL table definitions are in:

```text
sql/01_create_tables.sql
```

This file creates SQL Server tables for the project.

It is useful when loading the CSV files into SQL Server or DBeaver for SQL practice.

## 9. SQL data quality investigations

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

## 10. SQL KPI calculations

Funnel KPI queries are in:

```text
sql/03_funnel_kpis.sql
```

This file calculates business metrics such as:

- Visitors
- Visitors with conversation
- Visitors with demo
- Visitors with completed demo
- Closed-won deals
- Won revenue
- Visitor-to-conversation rate
- Conversation-to-demo rate
- Demo completion rate
- Demo-to-close-won rate

Important logic:

The KPI file uses a one-row-per-visitor pattern before calculating rates. This avoids inflated counts from joining tables with multiple records per visitor.

## 11. SQL experiment analysis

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

- Assigned visitors
- Visitors with conversation
- Visitors with demo
- Closed-won deals
- Won revenue
- Conversation rate
- Demo rate
- Win rate
- Revenue per assigned visitor

Important limitation:

This is descriptive analysis only. It compares observed rates. It does not prove statistical significance.

## 12. Output layer

Final generated outputs live in:

```text
data/outputs/
```

Key files:

- `data_profile_summary.csv`
- `dq_issue_register.csv`
- `funnel_kpis.csv`
- `weekly_recommendations.csv`

These outputs are used for documentation, dashboard planning, and interview discussion.

## 13. Dashboard planning layer

Dashboard planning is documented in:

```text
docs/dashboard_wireframe.md
```

The planned dashboard includes:

- Top KPI row
- Funnel view
- Data Quality Health Panel
- Lead Source Performance
- High-Intent Follow-Up Gap
- A/B Experiment Readout
- Recommendation Box

Recommended reporting data source:

Start Power BI with the output files first, especially:

- `funnel_kpis.csv`
- `dq_issue_register.csv`
- `weekly_recommendations.csv`

## 14. Stakeholder communication layer

Business communication is documented in:

```text
docs/stakeholder_update.md
```

This file turns findings into:

- Summary
- Key findings
- Business risk
- Recommendations
- Validation questions

This is what shows that the analyst can communicate beyond code.

## 15. Interview explanation layer

Interview preparation is documented in:

```text
docs/interview_talking_points.md
```

Use this file to practice explaining:

- Why the project exists.
- What problem it solves.
- What data quality issues were investigated.
- What Python and SQL did.
- What the business risk is.
- What you would improve next.

## Full workflow diagram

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
        |
        +--> data/outputs/data_profile_summary.csv
        +--> data/outputs/dq_issue_register.csv
        +--> data/outputs/funnel_kpis.csv
        +--> data/outputs/weekly_recommendations.csv

sql/01_create_tables.sql
        |
        v
SQL Server tables
        |
        +--> sql/02_data_quality_checks.sql
        +--> sql/03_funnel_kpis.sql
        +--> sql/04_experiment_analysis.sql

docs/dashboard_wireframe.md
        |
        v
Power BI / dashboard screenshot later

docs/stakeholder_update.md
        |
        v
Business-ready findings
```

## What a recruiter should understand

This project shows that I can:

- Build a safe synthetic dataset.
- Profile and clean data using pandas.
- Preserve raw evidence while creating clean analytical fields.
- Write SQL checks based on business rules.
- Calculate funnel KPIs.
- Connect data defects to business risk.
- Prepare dashboard requirements and stakeholder updates.

## What is still missing

The main missing piece is a dashboard screenshot. The project already has the data and the dashboard plan, but a visual screenshot would make the portfolio easier for recruiters to understand quickly.
