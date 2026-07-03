# Workflow 02: EDA and Profiling

## Purpose

This note explains how the project inspects the data before trusting or cleaning it.

EDA means exploratory data analysis. In this project, EDA is simple and practical: we inspect row counts, missing values, unique values, suspicious fields, and obvious quality risks.

## Main file

```text
scripts/preprocess_funnel_data.py
```

## Main output

```text
data/outputs/data_profile_summary.csv
```

## Beginner mental model

Before cleaning data, ask:

```text
What do we have?
What is missing?
What looks unusual?
What could break reporting?
```

## What the profiling output contains

The profile summary includes:

- `table_name`
- `column_name`
- `row_count`
- `missing_count`
- `missing_pct`
- `unique_count`

## Why these fields matter

### Row count

Shows how many records exist in a table.

If one table has far fewer rows than expected, the funnel may be incomplete.

### Missing count

Shows where values are absent.

Example:

```text
visitor_id missing in demos
```

This is serious because demo records cannot be connected back to visitor source, page, or intent.

### Unique count

Shows how many distinct values exist.

This helps detect suspicious standardization issues.

Example:

If `demo_status` should have 3 approved values but has 7 unique values, the field may have dirty labels.

## Questions this step answers

- Are IDs missing?
- Are key fields complete?
- Are status values controlled?
- Are there too many unexpected unique values?
- Which tables need deeper investigation?

## How this supports data quality

Profiling does not fix the data. It shows where to investigate.

A senior analyst does not clean blindly. They first profile the data, identify risk areas, and decide what rules need to be tested.

## Common beginner mistake

A beginner may jump straight into cleaning.

A better approach is:

```text
profile first -> understand risk -> define rules -> clean with purpose
```

## Interview explanation

Use this explanation:

```text
Before cleaning, I generated a profiling summary showing row counts, missing counts, missing percentages, and unique counts for each field. This helped me identify which fields could break funnel reporting, such as missing visitor IDs, inconsistent status values, and incomplete deal values.
```
