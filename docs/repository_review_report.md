# Repository Review Report

An honest review of this repository, written to be useful to a reviewer rather
than flattering. It lists what is strong, what was wrong and has been fixed,
and what is still not there.

Reviewed: the repository as committed on `main`.

## What the project actually does

It takes a messy synthetic SaaS funnel dataset, defines the reporting rules
once, applies them in Python, applies the same rules again in SQL Server, and
checks that the two implementations agree. It then turns the findings into a
dashboard, weekly recommendations, follow-up alerts, and a task queue.

The interesting part is not the funnel arithmetic. It is that every number on
the dashboard can be traced back to a rule, and every rule can be checked
against the data that was actually loaded.

## Strong points

**The rule frame is applied consistently.** Every issue is described as rule,
scope, defect, evidence, interpretation, business risk, and validation needed.
That structure appears in the code, the SQL, and the documentation, and it is
what makes the project reviewable.

**Reproducibility is real, not claimed.** The pipeline is seeded, the outputs
are committed, and `tests/test_pipeline.py` rebuilds the whole thing in a
temporary folder and compares it byte for byte with what is in the repository.
If the outputs drift from the code, the tests fail.

**The SQL layer is executed, not theoretical.** The scripts run against SQL
Server Express, load the raw CSVs through staging tables, and print a
reconciliation report. The current run matches the Python outputs exactly on
all eleven KPIs, all fifteen issue counts, the weekly totals, and the lead
source table.

**Raw evidence is preserved.** The clean files keep the raw columns next to
the standardised ones, so a reviewer can check a cleaning decision without
re-running anything.

**Defects are reported where they are found.** Counts are measured on the
source tables, not on the reporting population, so a record that is excluded
from the KPI is still counted as a defect.

## What was wrong and has been fixed

| Problem | Fix |
|---|---|
| Duplicate demos were deleted by every matching column, so both copies of each pair were removed. | Deduplication now uses `demo_id`, the business key, keeping the first occurrence. |
| The SQL mirror repeated the same bug, so it reconciled against an error instead of catching it. | The SQL now deduplicates on `demo_id` as well, and the two layers are checked against each other. |
| Future visits were excluded from the KPI but future demos were not, so 11 of 80 completed demos had not happened yet. | One reporting frame now applies the cutoff to every table. |
| The weekly output applied none of the cleaning rules, so it disagreed with the KPI on the same dashboard screen. | The weekly, KPI, issue register, lead source, and experiment outputs all read the same frame. |
| Five of the ten registered checks never fired, and one check was permanently zero. | The register now has 15 live checks, each one detecting a real defect class. |
| Two SQL checks compared case-insensitively and flagged nothing on casing-only defects. | Comparisons are explicitly case-sensitive, matching the Python behaviour. |
| The dashboard data sources pointed at another person's hardcoded drive path, so nobody else could open it. | The project resolves the data folder through a parameter with repository-relative fallbacks. |
| The weekly table was sorted by the recommendation text, so the weeks appeared out of order. | The table is sorted by week. |
| The dashboard image, the self-review, and the README claimed things the repository contradicted. | All three now match the code. |
| Two KPIs in the README had no output behind them: revenue by lead source and A/B win rates. | Both exist now, as `lead_source_performance.csv` and `experiment_readout.csv`. |
| The public CI workflow called a reusable workflow in a private repository, so it could not run for anyone else. | The checks are inlined in the public repository. |

## What is still weak

- **The A/B result is not a significance test.** With 342 usable assignments
  the experiment is underpowered, and the project says so instead of claiming
  a winner.
- **The SQL layer covers the KPI, issue, weekly, and lead source outputs.** It
  is a companion check, not a second platform.
- **The automation writes local CSV files.** Nothing is posted to a CRM, a
  ticketing system, or a messaging tool.
- **The dataset is synthetic.** It is good for demonstrating the method and
  useless for a business decision.
- **The Power BI project is text-sourced and engine-validated.** The `.pbip`
  is the source of truth, and the model and the report were parsed by the real
  Power BI engine, which caught and fixed three defects that would have stopped
  the project opening for anyone. A `.pbit` template is not shipped: the
  packaging tool available here cannot write a template that current Power BI
  Desktop builds open, and a file that errors on double-click is worse than no
  file. It has not been saved back as a data-bearing `.pbix` either, because
  that step needs one click in the Power BI Desktop interface.
- **The segment and trend layer is descriptive.** It shows which segments
  convert and how revenue moved week to week, but it does not test why, and it
  does not carry the A/B caveats into every view.
- **There is no alerting or refresh schedule.** The dashboard is refreshed by
  hand.

## What a reviewer should check first

1. `scripts/preprocess_funnel_data.py`, function `build_reporting_frame()`.
   This is where the reporting rules actually live.
2. `data/outputs/dq_issue_register.csv`. Every claim in the README about
   defects comes from this file.
3. `data/outputs/segment_funnel_performance.csv` and
   `data/outputs/weekly_funnel_trend.csv`. These are the analyst layer, and
   they add back up to the same visitors and revenue as the KPIs.
4. `tests/test_pipeline.py`. It rebuilds the project and checks that the
   committed numbers are the numbers the code produces.
5. `sql/05_reconcile_python_outputs.sql` together with
   `sql/run_sql_layer.ps1`. This is the independent check on the Python
   layer.

## Bottom line

The project is strongest where it is hardest to fake: the outputs are
reproducible, the rules are written down, and a second implementation agrees
with the first. It is weakest where a portfolio project is usually weakest,
which is that the data is synthetic and the automation stops at a local file.
