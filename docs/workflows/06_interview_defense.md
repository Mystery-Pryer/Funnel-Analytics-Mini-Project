# Workflow 06: Interview Defense

## Purpose

This note helps explain the project in interviews.

The goal is to sound honest, clear, and confident without overclaiming.

## Short project pitch

```text
I built a synthetic SaaS funnel data quality project to investigate whether Visitor -> Conversation -> Demo -> Close metrics can be trusted. I generated realistic dirty data, cleaned and profiled it with pandas, implemented the same business rules again in SQL and ran them in SQL Server to confirm both versions agree, then turned the results into a Power BI dashboard and an alert queue for high-intent visitors with no follow-up.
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
SQL is my independent second implementation of the same business rules. I wrote 15 data quality checks, the KPI queries, the lead-source performance query, and the experiment readout in T-SQL, then actually ran them in SQL Server 2022 Express through a loader script that pulls the raw CSVs into staging tables. The script prints a reconciliation report, and it matches the Python outputs on every figure: the same 642 visitors, the same 26 closed-won deals, the same 15 issue counts. I did that on purpose, because a rule implemented in one language is a rule nobody has checked. The checks are also case-sensitive, since conformity has to be tested on the raw source value, not on the standardised value.
```

## Strong answer: What is the most important finding?

```text
The strongest business finding is that 82 high-intent visitors had no conversation. That could mean sales missed follow-up opportunities. Before increasing traffic spend, the business should validate the follow-up process and check whether conversations are missing from the extract or logged in another tool.
```

## Strong answer: What would you improve next?

```text
The dashboard, the executed SQL layer, and the alerting demo are already built and in the repository. What I would add next is statistical significance testing for the A/B experiment, because the readout is descriptive only and the two variants do not have equal exposure after invalid assignments are removed. After that I would move the alerting step from local CSV output to a real channel such as a CRM or Slack, and I would add a second reporting period so the funnel can be compared week over week instead of only inside one window.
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

### 6. How do you know the Python and SQL results are actually right?

Answer:

```text
I implemented the same rules twice, in pandas and in T-SQL, and wrote a reconciliation script that compares the two outputs figure by figure. It currently reports a match on all KPI values, all 15 issue counts, the weekly totals, and the lead-source breakdown. If one implementation had a bug, the two would disagree and I would see it immediately instead of shipping a wrong number. I also keep the raw dirty columns so I can always go back and check what the source actually said.
```

### 7. What did Power BI actually do in this project, and what did it not do?

Answer:

```text
Power BI is the reporting surface: the model reads the generated output files and holds 17 visuals across the funnel, the issue register, the lead-source table, the segment performance table, the weekly conversion trend, and the A/B readout. It does not calculate anything. Every number on the canvas comes from the outputs, so the Power BI layer and the SQL layer cannot drift apart. I validated the model with the real Power BI engine rather than assuming it was valid, and I checked the rendered preview against the output files so the image a reviewer sees cannot disagree with the pipeline.
```

## Final interview rule

Always connect technical work back to business meaning:

```text
technical defect -> reporting risk -> business decision risk -> validation needed
```
