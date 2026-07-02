# Repository Review Report

## Verdict

This repository is a strong beginner portfolio project for a Data Quality / Data Wrangling Analyst. It matches a funnel analytics internship because it models:

```text
Visitor -> Conversation -> Demo -> Close
```

The project is strongest where it connects dirty data to business risk.

## Strong evidence already in the repo

- Synthetic SaaS funnel dataset.
- Python generator for raw data.
- pandas preprocessing script for cleaning and profiling.
- SQL data quality checks.
- SQL funnel KPI queries.
- SQL Server-compatible A/B experiment analysis.
- Dashboard wireframe.
- Stakeholder update.
- Interview talking points.
- AI-assisted analysis prompts.
- Cover letter draft.

## Current generated findings

| Finding | Value |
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

## Top issues worth reporting

| Issue | Count | Business risk |
|---|---:|---|
| High-intent visitors with no conversation | 82 | Possible missed revenue-ready visitors. |
| Future visitor or demo dates | 28 | Current-period reports may include future activity. |
| Missing visitor_id in downstream tables | 23 | Attribution breaks across funnel stages. |
| Invalid or blank country | 12 | Regional analysis may be misleading. |
| Duplicate demo records | 10 | Demo counts and conversion rates may be inflated. |
| Closed-won deals with null or negative value | 9 | Revenue reporting may be unreliable. |
| Experiment variants outside A/B | 9 | Experiment readout may include invalid groups. |

## Changes applied during review

### README

Added a generated findings section so recruiters can see the strongest numbers quickly.

### `sql/01_create_tables.sql`

Updated the table definitions to better match SQL Server:

- `DATETIME2(0)` instead of generic timestamp style.
- `BIT` for boolean flags.
- `NVARCHAR` for text fields.
- `dbo.` schema names.

### `sql/02_data_quality_checks.sql`

Polished the checks for SQL Server and clearer investigation language.

### `sql/03_funnel_kpis.sql`

Improved the KPI logic by aggregating to one row per visitor before calculating rates. This reduces the risk of inflated counts from one-to-many joins.

### `sql/04_experiment_analysis.sql`

Updated the experiment analysis to SQL Server / T-SQL style and one-row-per-visitor logic. It now filters valid A/B assignments, compares funnel outcomes by variant, and includes a second query for records that should be reviewed before trusting experiment results.

## Remaining polish items

1. Add one dashboard screenshot.
2. Run the SQL scripts in SQL Server or DBeaver and save a screenshot.
3. Personalize the cover letter before applying.
4. Add a small automation demo later.
5. Add an API practice file later if time allows.

## Fit for the target role

The project is not perfect, but it is relevant and strong for an intern application.

Fully demonstrated:

- Funnel analytics thinking.
- SQL checks.
- Python and pandas cleaning.
- KPI reporting.
- Stakeholder communication.
- Data quality investigation.
- Descriptive A/B experiment comparison.

Partially demonstrated:

- Dashboarding, because there is a wireframe but no screenshot yet.
- A/B testing, because the project compares variants but does not test statistical significance.
- AI automation, because prompts exist but no working workflow exists yet.

Missing:

- Working automation demo.
- Basic API practice.
- BI dashboard screenshot.

## Final recommendation

Show this project as a synthetic portfolio case study. Do not call it professional SaaS experience. The strongest pitch is:

```text
I built a synthetic SaaS funnel data quality project to investigate whether Visitor -> Conversation -> Demo -> Close metrics can be trusted.
```
