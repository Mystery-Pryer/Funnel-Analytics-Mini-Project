# Workflow 01: Data Generation

## Purpose

This note explains how the project creates its starting dataset.

The project does not use real company data. It creates safe synthetic data with Python so the project can show realistic SaaS funnel problems without exposing private information.

## Main file

```text
scripts/generate_funnel_data.py
```

## Output folder

```text
data/raw/
```

## Business story

The synthetic data simulates a SaaS sales funnel:

```text
Visitor -> Conversation -> Demo -> Close
```

In simple words:

- A visitor lands on the website.
- Some visitors start a conversation with sales.
- Some conversations lead to a demo.
- Some demos lead to a closed-won deal.

## Tables created

The generator creates these CSV files:

- `visitors.csv`
- `conversations.csv`
- `demos.csv`
- `deals.csv`
- `experiments.csv`
- `sales_reps.csv`
- `lead_sources.csv`

## What each table means

### `visitors`

People or sessions arriving on the website.

Important fields:

- `visitor_id`: the key that connects the funnel.
- `visit_date`: when the visit happened.
- `lead_source`: where the visitor came from.
- `country`: visitor country.
- `device_type`: Desktop, Mobile, or Tablet.
- `page_viewed`: main page visited.
- `intent_score`: synthetic score estimating buying intent.

### How `intent_score` is generated

The project uses a simple synthetic scoring idea:

```text
page viewed -> base intent score -> random variation -> final intent_score
```

The page viewed gives the visitor a starting level of intent. For example:

| Page viewed | Base intent idea |
|---|---|
| `/` | Low intent |
| `/docs` | Research intent |
| `/case-studies` | Medium intent |
| `/pricing` | High commercial intent |
| `/demo` | Very high demo intent |
| `/ai-agent-builder` | High product interest |

Then the generator adds random variation so not every visitor on the same page receives the same score.

This score is not a real predictive model. It is a safe, understandable simulation so the project can practice a business rule:

```text
High-intent visitors should receive sales follow-up.
```

In preprocessing, visitors with `intent_score >= 75` are flagged as high-intent.

This distinction matters:

```text
intent_score = estimated interest before follow-up
conversation record = evidence that follow-up happened
```

That is why the project can investigate:

```text
High-intent visitors with no conversation
```

### `conversations`

Sales/chat interactions after visitors show interest.

Important fields:

- `conversation_id`
- `visitor_id`
- `conversation_started_at`
- `rep_id`
- `conversation_status`
- `qualified_flag`

### `demos`

Product demos scheduled for potential customers.

Important fields:

- `demo_id`
- `visitor_id`
- `demo_scheduled_at`
- `demo_completed_at`
- `demo_status`
- `no_show_flag`

### `deals`

Sales outcomes and revenue.

Important fields:

- `deal_id`
- `visitor_id`
- `close_date`
- `deal_status`
- `deal_value`

### `experiments`

A/B test assignments.

Important fields:

- `experiment_id`
- `visitor_id`
- `variant`
- `experiment_name`
- `assigned_at`

## Dirty data intentionally injected

The generator intentionally creates problems such as:

- Missing `visitor_id` values.
- Orphan records that do not match a real visitor.
- Inconsistent status labels.
- Duplicate demo records.
- Future dates.
- Invalid experiment variants.
- Null or negative deal values.
- High-intent visitors with no conversation.

## Why this matters

Real business data is rarely clean. A data quality analyst must know how to investigate whether funnel metrics can be trusted.

## How to run

```bash
python scripts/generate_funnel_data.py
```

## What to check after running

Look inside:

```text
data/raw/
```

Confirm that the CSV files were generated.

## Interview explanation

Use this explanation:

```text
I generated synthetic SaaS funnel data so I could practice realistic data quality investigation without using private company data. The generator creates visitors, conversations, demos, deals, experiments, and reference tables, then intentionally injects defects such as missing IDs, inconsistent statuses, duplicate demos, invalid variants, and bad revenue values. The intent score is simulated from page behavior: high-value pages like demo and pricing receive higher base scores, then random variation makes the dataset more realistic.
```
