# Workflow 04: SQL Data Quality Investigation

## Purpose

This note explains how SQL is used to test business rules and produce evidence.

In this project, SQL is not only used to query data. It is used to investigate whether funnel metrics can be trusted.

## Main file

```text
sql/02_data_quality_checks.sql
```

## Supporting file

```text
sql/01_create_tables.sql
```

## Investigation frame

Each check should follow this mental model:

```text
rule -> scope -> defect -> SQL evidence -> interpretation -> business risk -> validation needed
```

## What each part means

### Rule

What should be true?

Example:

```text
Every downstream funnel event should keep visitor_id.
```

### Scope

Which rows are being investigated?

Example:

```text
conversations, demos, deals, and experiments
```

### Defect

What counts as a failure?

Example:

```text
visitor_id is NULL or blank
```

### SQL evidence

The query result that proves how often the issue appears.

### Interpretation

What the result means.

### Business risk

Why the business should care.

### Validation needed

What must be confirmed with a stakeholder or source-system owner.

## Main SQL cases

The project checks:

- Missing `visitor_id` in downstream events.
- Orphan conversations.
- Non-standard demo statuses.
- Non-approved conversation statuses.
- Demo scheduled before conversation.
- `no_show_flag` contradictions.
- Closed-won deals with missing or invalid value.
- Invalid experiment variants.
- High-intent visitors with no conversation.
- Close date before demo date.

## Example case

### Business rule

High-intent visitors should receive a follow-up conversation.

### Scope

Visitors where:

```text
intent_score >= 75
```

### Defect

No matching conversation record.

### Business risk

The company may miss revenue-ready visitors.

### Validation needed

Confirm the expected follow-up SLA and whether conversations are logged in another tool.

## Why SQL matters here

SQL lets the analyst create repeatable checks. A repeatable check is better than manually inspecting a spreadsheet because it can be rerun after new data arrives.

## Common beginner mistake

A beginner may write a query that only finds bad rows but does not explain the rule, scope, or risk.

A stronger analyst writes the query and documents:

```text
What rule is being tested?
Why does this defect matter?
What should the business validate next?
```

## Interview explanation

Use this explanation:

```text
I used SQL to turn business rules into evidence. For example, I checked whether downstream funnel events kept visitor_id, whether demos were scheduled after conversations, whether demo statuses followed approved values, and whether closed-won deals had valid revenue. Each check links a technical defect to a business risk and a validation question.
```
