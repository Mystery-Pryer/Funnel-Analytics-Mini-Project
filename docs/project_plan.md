# Project Plan

## Goal

Build a beginner-friendly portfolio project for a Data Quality / Data Wrangling Analyst applying to a Data Analytics & AI Agent Intern role.

## Business Scenario

A SaaS company wants to understand its revenue funnel:

```text
Visitor -> Conversation -> Demo -> Close
```

The team has funnel data, but dashboard metrics may be distorted by missing IDs, inconsistent statuses, duplicate demos, invalid experiment variants, and revenue value issues.

## Deliverables

- Synthetic raw funnel dataset
- pandas preprocessing script
- SQL DQ checks
- SQL funnel KPI queries
- SQL A/B experiment analysis
- Data dictionary
- DQ rules document
- Dashboard wireframe
- Stakeholder update
- Interview talking points
- AI analysis prompts

## Investigation Flow

For each issue:

```text
rule -> scope -> defect -> SQL evidence -> interpretation -> business risk -> validation needed
```

## Suggested Build Order

1. Generate raw CSVs.
2. Run profiling and cleaning.
3. Review `dq_issue_register.csv`.
4. Load CSVs into a SQL tool if desired.
5. Run SQL checks and KPI queries.
6. Update stakeholder recommendations based on the evidence.
7. Polish README and interview talking points.

## Portfolio Positioning

This is a learning project. It should be described as a synthetic SaaS funnel case study, not professional client work.
