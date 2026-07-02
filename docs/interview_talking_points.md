# Interview Talking Points

## Project Pitch

I built a synthetic SaaS funnel data quality project to practice how a Data Quality / Data Wrangling Analyst can support revenue analytics. The funnel follows Visitor -> Conversation -> Demo -> Close, and the goal is to find which data issues could distort conversion rates, A/B test results, and weekly revenue recommendations.

## What I Built

- A Python script that generates synthetic funnel data.
- Intentional dirty records such as missing IDs, inconsistent statuses, duplicate demos, invalid experiment variants, and revenue value issues.
- A pandas preprocessing script that standardizes fields and creates cleaned outputs.
- SQL checks for completeness, validity, referential integrity, timeliness, consistency, and uniqueness.
- KPI and experiment queries for funnel performance.
- Documentation that explains business rules, risks, and validation needs.

## My Data Quality Mindset

I try to move from technical issue to business meaning:

```text
rule -> scope -> defect -> SQL evidence -> interpretation -> business risk -> validation needed
```

For example, an inconsistent demo status is not only a formatting problem. It can cause dashboards to undercount completed demos or no-shows, which affects sales coaching and revenue forecasting.

## AI / Automation Angle

I included AI analysis prompts that could help summarize data quality issues, draft stakeholder updates, or propose follow-up questions. I would still validate outputs with SQL and pandas evidence before using them in a real business setting.

## Beginner-Friendly Honesty

This is a synthetic learning project, not professional client work. I used it to demonstrate practical thinking, clean documentation, and the ability to connect data quality issues to business outcomes.
