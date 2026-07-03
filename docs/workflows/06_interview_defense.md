# Workflow 06: Interview Defense

## Purpose

This note helps explain the project in interviews.

The goal is to sound honest, clear, and confident without overclaiming.

## Short project pitch

```text
I built a synthetic SaaS funnel data quality project to investigate whether Visitor -> Conversation -> Demo -> Close metrics can be trusted. I generated realistic dirty data, cleaned and profiled it with pandas, wrote SQL checks, calculated funnel KPIs, and documented business risks and recommendations.
```

## What problem does the project solve?

The project simulates a business that wants to understand its sales funnel.

The business wants to know:

- Are visitors turning into conversations?
- Are conversations turning into demos?
- Are demos turning into closed-won deals?
- Are high-intent visitors being followed up?
- Can dashboard metrics be trusted?
- Can A/B experiment results be trusted?

## What makes this a data quality project?

The project does not only calculate KPIs. It checks whether those KPIs are reliable.

Examples:

- Missing visitor IDs can break attribution.
- Duplicate demos can inflate demo rates.
- Inconsistent statuses can distort no-show and completion reporting.
- Bad deal values can make revenue unreliable.
- Invalid experiment variants can weaken A/B test readouts.

## Strong answer: Why did you build it?

```text
I wanted to build a project close to a real business analytics problem, but without using private company data. I chose a SaaS funnel because it connects directly to revenue. My focus was data quality: finding whether the funnel data was complete, consistent, valid, and reliable enough for reporting.
```

## Strong answer: What did Python do?

```text
Python generated the synthetic data and then pandas cleaned and profiled it. The preprocessing script standardized messy fields, created clean analytical columns, flagged issues, and produced outputs such as the DQ issue register, funnel KPIs, and weekly recommendations.
```

## Strong answer: What did SQL do?

```text
SQL was used to turn business rules into evidence. I wrote checks for missing visitor IDs, orphan records, non-standard statuses, bad date sequences, duplicate demos, invalid experiment variants, and revenue value issues. I also wrote SQL KPI queries using a one-row-per-visitor pattern to reduce inflated counts from joins.
```

## Strong answer: What is the most important finding?

```text
The strongest business finding is that 82 high-intent visitors had no conversation. That could mean sales missed follow-up opportunities. Before increasing traffic spend, the business should validate the follow-up process and check whether conversations are missing from the extract or logged in another tool.
```

## Strong answer: What would you improve next?

```text
I would add a Power BI dashboard screenshot, run the SQL scripts in SQL Server and capture result evidence, and build a small automation demo for alerting when high-intent visitors have no follow-up. I would also add basic statistical testing for the A/B experiment later.
```

## How to avoid overclaiming

Say:

```text
This is a synthetic portfolio project.
```

Do not say:

```text
This was professional SaaS client work.
```

Say:

```text
I built it to demonstrate how I think through data quality and funnel analytics problems.
```

## Interview questions to practice

### 1. Explain the project in 60 seconds.

Focus on:

- Synthetic SaaS funnel.
- Data quality defects.
- pandas cleaning.
- SQL checks.
- KPI reporting.
- Business risk.

### 2. Why did you keep raw dirty columns in clean files?

Answer:

```text
Because raw values are evidence. Clean files preserve the source value and add standardized reporting columns so I can compare what came from the source with what should be used in reporting.
```

### 3. What does one-row-per-visitor mean?

Answer:

```text
Before calculating rates, I summarize conversations, demos, and deals by visitor. This avoids inflating counts when joins create multiple rows for the same visitor.
```

### 4. What is a high-intent visitor?

Answer:

```text
In this synthetic project, a high-intent visitor is one with intent_score >= 75. These visitors likely showed stronger buying signals, so missing follow-up may represent lost sales opportunity.
```

### 5. What is the difference between descriptive A/B analysis and statistical significance?

Answer:

```text
Descriptive analysis compares observed rates between A and B. Statistical significance testing checks whether the difference is likely meaningful rather than random. This project currently does descriptive comparison only.
```

## Final interview rule

Always connect technical work back to business meaning:

```text
technical defect -> reporting risk -> business decision risk -> validation needed
```
