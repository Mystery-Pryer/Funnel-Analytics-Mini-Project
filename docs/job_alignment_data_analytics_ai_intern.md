# Job Alignment: Data Analytics and AI Agent Intern

## Why This Project Fits

This project was designed around a SaaS funnel where website visitors move through:

```text
Visitor -> Conversation -> Demo -> Close
```

That matches roles focused on funnel analytics, dashboarding, demo-booking conversion, and lightweight automation.

## Requirement Mapping

| Job requirement | Project evidence |
|---|---|
| Instrument the funnel | Synthetic Visitor -> Conversation -> Demo -> Close dataset and event-style tables. |
| Build dashboards | Power BI dashboard built from generated output CSVs. |
| Surface drop-offs and high-intent segments | High-intent visitors without follow-up are measured in weekly recommendations and dashboard outputs. |
| Run experiments | Experiment table and SQL/Python analysis for A/B variant quality and performance. |
| SQL | SQL Server scripts for table creation, DQ checks, funnel KPIs, experiment analysis, and reconciliation. |
| Python / pandas | Data generation, cleaning, profiling, KPI creation, weekly recommendations, and automation outputs. |
| AI-agent automation | Local AI-agent task queue prototype in `scripts/generate_ai_agent_tasks.py`. |
| Weekly reports | `data/outputs/weekly_recommendations.csv`, `followup_alerts.csv`, and `ai_agent_tasks.csv`. |
| Revenue-focused recommendations | README and output files connect data defects to pipeline, demo conversion, and revenue risk. |

## Strong Application Framing

This project demonstrates how I would approach the role:

1. Define the funnel events clearly.
2. Check whether the data can be trusted.
3. Build clean KPI outputs.
4. Create a dashboard for business review.
5. Convert findings into weekly recommendations.
6. Prototype automation tasks that could later connect to CRM or workflow tools.

## Interview Pitch

I built this project around a SaaS Visitor -> Conversation -> Demo -> Close funnel. It uses Python and pandas to generate and clean synthetic data, SQL Server scripts to investigate data quality and validate funnel logic, Power BI to visualize KPIs and drop-offs, and lightweight automation scripts to turn high-intent follow-up gaps into alert and AI-agent task queue outputs. The goal was to show not only dashboarding, but the full path from messy data to business action.
