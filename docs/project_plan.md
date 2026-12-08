# Project Plan

## Goal

Build a portfolio project that shows data quality work end to end: from a
messy dataset, through written reporting rules, to a dashboard that agrees
with an independent SQL implementation of the same rules.

The audience is a hiring manager looking for someone who can own data quality
for AI and analytics work: profiling, cleaning, rule definition, validation,
and clear business communication.

## Business Scenario

A SaaS company wants to understand its revenue funnel:

```text
Visitor -> Conversation -> Demo -> Close
```

The team has funnel data, but dashboard metrics are distorted by missing ids,
inconsistent statuses, duplicated demos, invalid experiment variants, and
revenue value problems.

## Deliverables

**Data and code**

- Synthetic raw funnel dataset with deliberately injected defects
- pandas preprocessing script with one shared reporting frame
- Follow-up alert and AI-agent task queue scripts
- Dashboard preview renderer
- pytest suite that rebuilds the project and checks it

**SQL validation layer**

- Table schema
- CSV loader with staging tables
- 14 data quality checks
- Funnel KPI queries
- A/B experiment analysis
- Reconciliation script that reproduces the Python numbers

**Analysis outputs**

- Funnel KPIs
- Data quality issue register
- Weekly recommendations
- Lead source performance
- A/B experiment readout and assignment audit
- Data profile summary
- Run metadata

**Presentation**

- Power BI project (`power_bi/`)
- Dashboard image
- Data dictionary, DQ rules, result lineage, end-to-end workflow
- Stakeholder update, interview talking points, repository review

## Investigation Flow

For each issue:

```text
rule -> scope -> defect -> SQL evidence -> interpretation -> business risk -> validation needed
```

## Build Order

1. Generate the raw synthetic CSVs with a fixed seed.
2. Profile the raw data for missing, invalid, duplicated, and inconsistent records.
3. Write the reporting rules down before writing the cleaning code.
4. Clean and standardise with pandas, keeping the raw columns beside the clean ones.
5. Build one shared reporting frame and reuse it for every output.
6. Register the defects with their business risk and the validation still needed.
7. Calculate the funnel KPIs, weekly trend, lead source performance, and the experiment readout.
8. Load the raw CSVs into SQL Server and write the same rules in T-SQL.
9. Reconcile the SQL results with the Python outputs and fix every difference.
10. Build the Power BI project on top of the output files.
11. Turn the weekly recommendations into follow-up alerts and an AI-agent task queue.
12. Document the workflow, the lineage, and the dashboard design.
13. Add tests that rebuild the project and check the committed outputs.
14. Publish: README, licence, topics, and CI that runs for anyone who clones it.

## Portfolio Positioning

This is a self-directed portfolio project on synthetic data. It should be
described as a synthetic SaaS funnel case study, not as client work.

The honest claims are:

- The numbers are reproducible and the second implementation agrees with the first.
- The defects are real defects in the data, not decoration.
- The limitations are written down.

The claims that should not be made:

- That it was production work, or that anyone else validated it.
- That the A/B result proves variant B wins.
- That the automation is connected to a live system.

## Success Criteria

| Criterion | Test |
|---|---|
| The pipeline is reproducible | `pytest tests` rebuilds and compares byte for byte |
| The two layers agree | The SQL reconciliation report matches on every figure |
| Every defect has a business meaning | `docs/dq_rules.md` gives each rule a risk and a validation step |
| A reviewer can follow the numbers | `docs/result_lineage.md` maps every output to the script that produces it |
| Nothing in the dashboard is hand typed | `power_bi/dashboard.png` is generated from `data/outputs/` |
