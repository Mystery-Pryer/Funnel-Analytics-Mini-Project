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

These flags make investigation and reporting easier.

Two of them are worth calling out, because they are the checks that catch the
quiet defects:

```text
flag_status_contradiction       = the source qualified_flag disagrees with the status
no_show_status_contradiction   = the source no_show_flag disagrees with the demo status
```

A status can be perfectly clean and still be reported wrongly, because a second
column in the same row says the opposite. Comparing the two is what turns a
clean-looking field into a trustworthy one.

## Conformity is tested on the raw value

This is the rule the whole project depends on:

```text
Test conformity on the value the source actually wrote.
```

For example, `is_valid_lead_source` checks the raw `lead_source` value against
the approved list, not `lead_source_clean`. The cleaned column is standardised
by definition, so testing it would report zero defects every time and hide the
source problem completely.

The same rule applies to `is_approved_status` on conversations and demos, and
to the country check in the SQL layer. Every conformity check in this project
is case-sensitive for the same reason: `qualified` and `QUALIFIED` are not the
same source value, and the case difference is part of the defect.

## The reporting frame

Cleaning produces the flags. The reporting frame decides what gets counted.

The frame is built once, in `build_reporting_frame()`, and every output file is
then derived from that same population. It applies three rules:

```text
1. A visitor counts only if the visit happened on or before the cutoff.
2. A conversation, demo, or deal counts only if it happened on or before the
   cutoff and it links to a visitor that counts.
3. A demo counts only if it is not a redundant duplicate row.
```

The cutoff is `2026-04-30`. It is not arbitrary: the generator produces visits
from 1 January to 31 March, and a conversation can legitimately happen up to 96
hours after the visit while a demo can happen up to 12 days after the
conversation. Real funnel activity therefore finishes in late April, so
30 April includes every genuine event and excludes only the records that were
deliberately pushed into the future as a defect.

Duplicate demos are removed by `demo_id`, keeping the first occurrence. The
business key of one demo event is `demo_id`, so a later row carrying the same
id is a redundant copy, not a second demo.

Why one shared frame matters:

```text
If each output filtered on its own rules, the dashboard, the KPI file, and the
experiment readout could quietly disagree about who counts. One frame means one
population, so the numbers cannot drift apart.
```

This is also the rule the SQL layer reimplements, which is why the two
implementations reconcile exactly.

## Common beginner mistake

A beginner may think `data/clean/` means every dirty-looking value must disappear.

In this project, `data/clean/` means:

```text
processed and enriched for analysis
```

There is no separate `data/reporting/` folder. The reporting layer exists, but
it is the shared frame described above, applied inside the preprocessing script
so that every output is derived from the same population instead of from
separate filters that could disagree.

## Interview explanation

Use this explanation:

```text
The cleaning script preserves raw source columns and adds clean analytical columns. This lets me keep evidence of the original data quality issue while giving reporting tools standardized fields such as demo_status_clean, qualified_flag_clean, and revenue_value_clean.
```
