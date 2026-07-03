# Workflow 03: Cleaning and Transformation

## Purpose

This note explains how raw values become cleaner, more useful analytical fields.

Cleaning does not mean deleting all dirty evidence. In this project, cleaning means adding standardized fields and flags while preserving the original source values.

## Main file

```text
scripts/preprocess_funnel_data.py
```

## Input folder

```text
data/raw/
```

## Output folder

```text
data/clean/
```

## Key principle

```text
Raw column = source evidence
Clean column = reporting version
```

Example:

```text
conversation_status       = QUALIFIED
conversation_status_clean = Qualified
```

The raw value shows what came from the source. The clean value shows what reporting should use.

## Why keep raw columns in clean files?

Because data quality work needs evidence.

If the analyst overwrites the raw value, the original defect disappears. By keeping both, the analyst can explain:

- What the source gave us.
- What the cleaning rule changed.
- Which fields should be used for reporting.

## Important transformations

### Lead source cleaning

Creates:

```text
lead_source_clean
```

Purpose:

Standardize source names such as paid search, PAID SEARCH, and Paid Search into one reporting value.

### Country cleaning

Creates:

```text
country_clean
```

Purpose:

Keep only approved countries and treat invalid/blank values as missing.

### Conversation status cleaning

Creates:

```text
conversation_status_clean
qualified_flag_clean
```

Purpose:

Standardize values such as `qualified`, `QUALIFIED`, and `booked` so qualification reporting is more reliable.

### Demo status cleaning

Creates:

```text
demo_status_clean
no_show_flag_clean
```

Purpose:

Standardize labels such as `done`, `completed`, `no_show`, and `missed` into approved reporting values.

### Revenue cleaning

Creates:

```text
revenue_value_clean
```

Purpose:

Count revenue only when a deal is Closed Won and has a positive value.

### Analytical flags

Creates useful flags such as:

- `is_high_intent`
- `is_future_visit`
- `is_future_demo`
- `is_duplicate_demo_record`
- `is_valid_variant`

These flags make investigation and reporting easier.

## Common beginner mistake

A beginner may think `data/clean/` means every dirty-looking value must disappear.

In this project, `data/clean/` means:

```text
processed and enriched for analysis
```

A future dashboard-only layer could be added later:

```text
data/reporting/
```

That layer would keep only the final approved fields.

## Interview explanation

Use this explanation:

```text
The cleaning script preserves raw source columns and adds clean analytical columns. This lets me keep evidence of the original data quality issue while giving reporting tools standardized fields such as demo_status_clean, qualified_flag_clean, and revenue_value_clean.
```
