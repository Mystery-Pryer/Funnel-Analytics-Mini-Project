# SaaS Funnel Data Quality & Analytics Mini Project

A portfolio project that treats a messy sales-funnel dataset as a data quality
problem, not a reporting problem.

**Data Quality Engineer | AI Evaluator | Annotation Specialist | Data Analyst**

The synthetic dataset models a SaaS funnel where website visitors start a
conversation, book a demo, and sometimes become closed-won customers. The
project profiles the raw data, defines the reporting rules once, and then
proves that a second, independent implementation of the same rules (SQL
Server) produces the same numbers.

All data is synthetic. No company data, credentials, or production exports
are included.

![Funnel quality and revenue dashboard](power_bi/dashboard.png)

## The problem

Growth and sales teams report on the funnel every week. When the underlying
tracking data is inconsistent, the numbers look precise but are wrong:

- Which lead sources actually create closed-won revenue?
- Where do high-intent visitors silently drop off?
- Are demo and revenue figures inflated by duplicated records?
- Can an A/B result be trusted when 36 of 360 assignments are invalid?

The investigation frame used throughout the project:

```text
rule -> scope -> defect -> SQL evidence -> interpretation -> business risk -> validation needed
```

## Reporting rules (defined once, used everywhere)

| Rule | Decision | Why |
|---|---|---|
| Reporting cutoff | `2026-04-30` | Visits run 1 Jan - 31 Mar; conversations lag up to 96 h and demos up to 12 days, so legitimate activity completes in late April. |
| Duplicate demos | One row per `demo_id`, first occurrence kept | `demo_id` is the business key of one demo event. |
| Future records | Excluded from KPIs, still counted as a defect | A record dated after the cutoff has not happened yet. |
| Conformity | Tested on the raw source value | Testing the cleaned value always returns zero defects and hides the source problem. |
| Case sensitivity | Exact match for statuses, lead sources, and countries | `QUALIFIED` is a different source value from `Qualified`, and the difference is the defect. |
| Funnel population | One shared reporting frame | KPI, weekly trend, issue register, lead source, and experiment outputs all read the same population, so no two views can disagree. |

## Headline results

Reporting cutoff `2026-04-30`. Every number below is reproduced by both the
Python pipeline and the SQL Server validation layer.

### Funnel snapshot

| Metric | Value |
|---|---:|
| Valid visitors | 642 |
| Visitors with conversation | 302 |
| Visitors with demo scheduled | 124 |
| Visitors with demo completed | 81 |
| Closed-won deals | 26 |
| Closed-won deals with a valid value | 22 |
| Clean won revenue | 204,000 |
| Visitor-to-conversation rate | 47.04% |
| Conversation-to-demo rate | 41.06% |
| Demo completion rate | 65.32% |
| Demo-to-close-won rate | 32.10% |

### Data quality issue register

15 checks, every one of them detecting a real defect class in the data.

| Issue | Rows | Business risk |
|---|---:|---|
| High-intent visitors with no conversation | 82 | Revenue-ready visitors that sales never followed up with. |
| Missing `visitor_id` in downstream tables | 23 | Funnel events cannot be tied back to visitor source or intent. |
| `no_show_flag` contradicts `demo_status` | 22 | No-show reporting depends on which field is trusted. |
| Non-standard lead source labels | 20 | Revenue splits into duplicate groups, so budget comparison fails. |
| Future visitor or demo dates | 17 | Dashboards can include activity that has not happened yet. |
| Invalid or blank country | 12 | Regional performance and routing are misleading. |
| Non-approved conversation status values | 12 | Qualification rates shift when teams label the same state differently. |
| Non-standard demo status values | 12 | Completed-demo counts split across several labels for one meaning. |
| Downstream records with no matching visitor | 12 | Sales activity counted without a real visitor journey. |
| Experiment variants outside A/B | 9 | The experiment readout includes invalid treatment groups. |
| Duplicate demo records | 8 | Demo counts and demo conversion rates are inflated. |
| Demo scheduled before its conversation | 6 | Funnel sequence and sales cycle time become unreliable. |
| Deal closed before its demo date | 6 | Won revenue cannot be explained through the expected journey. |
| Closed-won deals with null or negative value | 5 | Revenue is understated or overstated and cannot be reconciled. |
| `qualified_flag` contradicts `conversation_status` | 3 | Qualified visitor counts differ depending on the source field. |

### Lead source performance

| Lead source | Visitors | Conversations | Demos | Won | Won revenue | Conv. rate |
|---|---:|---:|---:|---:|---:|---:|
| Organic Search | 172 | 76 | 32 | 6 | 43,200 | 44.2% |
| Paid Search | 108 | 48 | 15 | 2 | 12,000 | 44.4% |
| Referral | 101 | 54 | 24 | 6 | 28,800 | 53.5% |
| Direct | 94 | 45 | 24 | 7 | 72,000 | 47.9% |
| Webinar | 94 | 48 | 19 | 2 | 36,000 | 51.1% |
| LinkedIn Ads | 73 | 31 | 10 | 3 | 12,000 | 42.5% |

### A/B experiment readout

| Variant | Assigned | Conversations | Demos | Won | Won revenue | Win rate | Excluded assignments |
|---|---:|---:|---:|---:|---:|---:|---:|
| A | 175 | 77 | 35 | 7 | 48,000 | 4.00% | 6 |
| B | 167 | 82 | 34 | 11 | 98,400 | 6.59% | 3 |

The readout is reported with a caveat on purpose: variant B looks roughly
1.6 times better on win rate, but with 342 usable assignments, 18 excluded
rows, and no significance test, the honest statement is that the experiment is
underpowered, not that B won. `data/outputs/experiment_assignment_audit.csv`
accounts for every one of the 360 assignment rows.

### Segment and trend analysis

The headline KPIs say what happened. The segment and trend layer says who and
when. Both views are built from the same reporting frame, so each one describes
the same 642 visitors and the same 204,000 of clean revenue.

**By intent band**

| Intent band | Visitors | Conversation rate | Won | Revenue | Revenue per visitor |
|---|---:|---:|---:|---:|---:|
| High (75-100) | 197 | 58.4% | 9 | 49,200 | $250 |
| Medium (50-74) | 268 | 55.6% | 16 | 150,000 | $560 |
| Low (1-49) | 177 | 21.5% | 1 | 4,800 | $27 |

The intent score is the strongest signal in the data: high-intent visitors
convert 2.7 times better than low-intent ones. The commercially interesting
part is the opposite of the intuition: the medium band produces three times
the revenue per visitor, because it is both large and converts well.

**By landing page**

| Landing page | Visitors | Conversation rate | Won | Revenue per visitor |
|---|---:|---:|---:|---:|
| `/demo` | 149 | 57.1% | 7 | $467 |
| `/ai-agent-builder` | 115 | 55.7% | 4 | $188 |
| `/pricing` | 143 | 52.5% | 8 | $386 |
| `/case-studies` | 71 | 50.7% | 6 | $642 |
| `/docs` | 49 | 42.9% | 0 | $0 |
| `/` (homepage) | 115 | 18.3% | 1 | $104 |

Two findings a business would act on. The homepage is the weakest entry point
in the funnel: it converts at 18.3% against 57.1% for `/demo`. And
`/case-studies` has the best revenue per visitor of any page ($642) on only 71
visitors, which makes it the clearest candidate for more traffic.

**Week over week**

Across the 14 reporting weeks the visitor-to-conversation rate stayed inside a
37% to 57% band, so the top of the funnel was stable. Revenue was not: three
weeks fell by more than half against the previous week, one week closed with
no revenue at all, and five weeks grew. That pattern says the problem is not
traffic volume, it is how much of the traffic converts late in the month.

## Tools Used

| Tool | What it is used for |
|---|---|
| Python 3.12+ | The whole pipeline: generation, cleaning, outputs, tests. |
| pandas | Cleaning, aggregation, and the shared reporting frame. |
| NumPy | Reproducible generation and array handling. |
| pytest | Rebuilds the pipeline and checks the committed outputs. |
| SQL Server 2022 Express | The validation layer: schema, loader, checks, reconciliation. |
| T-SQL | The same reporting rules written a second time. |
| Power BI Desktop | The dashboard project and the rendered preview. |
| pbi-tools | Validates the model against the real Power BI engine (the TMDL parser). |
| matplotlib | Renders the dashboard preview image from the output files. |
| Git and GitHub | Version control and CI. |

## What is in the repository

```text
AGENTS.md      entry point for an agent: where am I, where do I go
CONTEXT.md     the pipeline in one screen, and the check table
scripts/      Python pipeline: generate, clean, analyze, score, alert, render, validate
sql/          T-SQL validation layer (schema, loader, 15 checks, KPIs, experiment, reconciliation)
data/raw/     synthetic source data (generated, committed)
data/clean/   cleaned tables (generated)
data/outputs/ analysis outputs (generated)
power_bi/     Power BI project and the rendered dashboard preview
tests/        pytest checks for reproducibility and internal consistency
docs/         data dictionary, lineage, rules, workflows, interview notes
governance/   repository scope and promotion manifest
```

Each working folder carries its own `CONTEXT.md` contract: what it reads, what it
writes, and how it is checked. `scripts/check_workspace_links.py` proves that every
link and every named input path still resolves, and CI runs it.

### Generated outputs

| File | Contents |
|---|---|
| `data/outputs/funnel_kpis.csv` | The 11 headline funnel metrics and rates. |
| `data/outputs/dq_issue_register.csv` | 15 issues with dimension, affected table, count, business risk, and the validation still needed. |
| `data/outputs/weekly_recommendations.csv` | Weekly funnel counts plus a recommended action per week. |
| `data/outputs/lead_source_performance.csv` | Visitors, conversations, demos, wins, revenue, and rates per lead source. |
| `data/outputs/experiment_readout.csv` | A/B variant performance with excluded assignment counts. |
| `data/outputs/experiment_assignment_audit.csv` | Every experiment assignment row accounted for: used, invalid variant, missing visitor, outside the window. |
| `data/outputs/segment_funnel_performance.csv` | Funnel performance and revenue by device, landing page, intent band, and country. |
| `data/outputs/weekly_funnel_trend.csv` | Weekly counts, stage conversion rates, and the week-over-week change. |
| `data/outputs/data_profile_summary.csv` | Column-level profile of every raw table. |
| `data/outputs/run_metadata.csv` | Cutoff, row counts, seed, and library versions of the run that produced the outputs. |
| `data/outputs/followup_alerts.csv` | Weeks that need a sales follow-up review. |
| `data/outputs/ai_agent_tasks.csv` | The same findings expressed as a task queue. |

## How to run it

Install dependencies:

```bash
pip install -r requirements.txt
```

Regenerate everything from the raw data:

```bash
python scripts/generate_funnel_data.py
python scripts/preprocess_funnel_data.py
python scripts/analyze_segments.py
python scripts/generate_followup_alerts.py
python scripts/generate_ai_agent_tasks.py
python scripts/render_dashboard_preview.py
```

Run the consistency tests:

```bash
python -m pytest tests -q
```

The tests regenerate the pipeline in a temporary folder and check that the
results are reproducible, that the funnel stages are properly nested, that the
weekly trend reconciles with the headline KPI, and that the issue register
detects every injected defect class.

### SQL validation layer

The SQL scripts are a genuine second implementation of the reporting rules,
not decoration. They run against SQL Server and reconcile with the Python
outputs.

```bash
powershell -ExecutionPolicy Bypass -File sql/run_sql_layer.ps1
```

The wrapper finds the repository, creates the database if needed, builds the
tables, loads `data/raw/*.csv`, and prints the reconciliation report. It
expects a local SQL Server Express instance at `localhost\SQLEXPRESS` and
uses the `sqlcmd` command line tool. If the `localhost` alias times out, the
script falls back automatically to the instance's named pipe
(`\\.\pipe\MSSQL$SQLEXPRESS\sql\query`), so the same command works on machines
where the local alias is not resolving.

| Script | Purpose |
|---|---|
| `sql/01_create_tables.sql` | Schema for the seven source tables. |
| `sql/06_load_csvs.sql` | Loads the raw CSVs through staging tables so headers, booleans, and Windows line endings are handled correctly. |
| `sql/02_data_quality_checks.sql` | 15 data quality checks, each with rule, scope, defect, risk, and validation. |
| `sql/03_funnel_kpis.sql` | The funnel KPIs from the same reporting rules. |
| `sql/04_experiment_analysis.sql` | The A/B readout. |
| `sql/05_reconcile_python_outputs.sql` | Reproduces the Python KPI, issue, and weekly numbers in SQL. |

## Dashboard

The interactive dashboard is the Power BI project in `power_bi/`:

- `power_bi/funnel_analytic_dashboard.pbip` - the project file, and the source
  of truth for the report and the model
- `power_bi/funnel_analytic_dashboard.Report/` - report definition, 17 visuals
- `power_bi/funnel_analytic_dashboard.SemanticModel/` - model definition, 7 tables
- `power_bi/dashboard.png` - the preview image at the top of this page

Open the project folder in Power BI Desktop and refresh. The model reads the
CSVs in `data/outputs/`, and the data folder is resolved through an
`OutputFolder` parameter that falls back to the repository layout, so the
project opens without editing a hardcoded path.

The model and the report were validated against the real Power BI engine (the
TMDL parser), not only by eye. The repository does not ship a `.pbit` template:
the packaging tool available here cannot write a template that current Power BI
Desktop builds open, and shipping a file that errors on double-click is worse
than not shipping it. The project folder and the generated preview are the
deliverables.

`power_bi/dashboard.png` is generated by `scripts/render_dashboard_preview.py`
directly from `data/outputs/`, so the image can never disagree with the
pipeline. It shows the KPI cards, the funnel, the weekly follow-up gap, the
issue counts, the segment conversion rates, the weekly conversion trend, and
the lead source, experiment, and issue-register tables.

## Automation layer

The weekly output feeds two lightweight automation scripts:

```text
data/outputs/weekly_recommendations.csv
        |
        +-> scripts/generate_followup_alerts.py  -> data/outputs/followup_alerts.csv
        +-> scripts/generate_ai_agent_tasks.py   -> data/outputs/ai_agent_tasks.csv
```

Business rules:

```text
high_intent_no_followup > 0        -> follow-up review
demos > 0 and wins == 0             -> demo conversion or no-show review
```

## Documentation

| Document | What it covers |
|---|---|
| [Data dictionary](docs/data_dictionary.md) | Every table, column, and the synthetic generation logic. |
| [Result lineage](docs/result_lineage.md) | Which script produced which number, and where Python and SQL agree. |
| [DQ rules](docs/dq_rules.md) | Each rule, scope, defect definition, risk, and validation step. |
| [End-to-end workflow](docs/end_to_end_workflow.md) | The full path from raw CSVs to the dashboard. |
| [Workflows 01-06](docs/workflows/) | Data generation, profiling, cleaning, SQL investigation, KPI reporting, interview defence. |
| [Dashboard wireframe](docs/dashboard_wireframe.md) | The dashboard as built. |
| [Stakeholder update](docs/stakeholder_update.md) | The findings written for a non-technical audience. |
| [Interview talking points](docs/interview_talking_points.md) | How to talk about the project in an interview. |
| [Automation demo](docs/automation_demo.md) | The alert and task-queue output explained. |
| [Repository review](docs/repository_review_report.md) | An honest self-review of what is strong and what is still missing. |
| [Continuity](CONTINUITY.md) | Where the project stands and what the next step is. |

## What this project demonstrates

- Profiling and cleaning messy data with pandas, and writing the rules down.
- Turning the headline KPIs into segment and trend analysis that says who
  converts and when, not only how much.
- Writing SQL Server checks that mean the same thing as the Python rules.
- Translating a data defect into a business risk and a validation step.
- Building a dashboard from generated outputs, with no manual copying.
- Keeping the numbers honest: duplicated records, future dates, and
  contradictory flags are removed from the funnel and counted as defects.
- Turning analysis findings into operational follow-up files.
- Using AI prompts as analysis support, not as a substitute for validation.

## Limitations

- The dataset is synthetic and built for portfolio demonstration, not for
  production decisions.
- The automation scripts write local CSV files; they do not post to a CRM,
  ticketing system, or messaging tool.
- The A/B result is not a significance test, and the project says so.
- The SQL layer covers the KPI, issue, weekly, and lead-source outputs. It is a
  companion check, not a second full platform.
- The segment and trend layer covers the same visitors as the KPIs, but it does
  not test statistical significance either.

## License

MIT - see [LICENSE](LICENSE).
