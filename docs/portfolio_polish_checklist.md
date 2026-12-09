# Portfolio Polish Checklist

The state of the project as committed. Anything still open is written as an
open item rather than ticked.

## Data and pipeline

- [x] `python scripts/generate_funnel_data.py` runs from a fixed seed.
- [x] `python scripts/preprocess_funnel_data.py` produces the clean and output files.
- [x] `python scripts/analyze_segments.py` produces the segment and weekly trend analysis.
- [x] `python scripts/generate_followup_alerts.py` and `python scripts/generate_ai_agent_tasks.py` run.
- [x] `python scripts/render_dashboard_preview.py` regenerates the dashboard image from the outputs.
- [x] `python -m pytest tests -q` passes, and the tests rebuild the pipeline and compare it with the committed outputs.
- [x] `data/outputs/run_metadata.csv` records the cutoff, row counts, seed, and library versions of each run.

## Data quality

- [x] The issue register has 15 live checks and no check that always returns zero.
- [x] Every check states the rule, the scope, the defect, the evidence, the business risk, and the validation still needed.
- [x] The rule frame is applied in the Python code, in the SQL, and in `docs/dq_rules.md`.
- [x] Duplicate demos are removed using `demo_id`, and the removed rows are counted as a defect.
- [x] Future-dated records are excluded from the reporting population and counted as a timeliness defect.

## SQL validation layer

- [x] `sql/01_create_tables.sql` builds the schema.
- [x] `sql/06_load_csvs.sql` loads the raw CSVs and handles headers, booleans, and Windows line endings.
- [x] `sql/02_data_quality_checks.sql` runs 15 checks.
- [x] `sql/03_funnel_kpis.sql`, `sql/04_experiment_analysis.sql`, and `sql/05_reconcile_python_outputs.sql` reproduce the Python numbers.
- [x] `sql/run_sql_layer.ps1` runs the layer end to end and prints the reconciliation report.
- [x] The reconciliation currently matches on all eleven KPIs, all fifteen issue counts, the weekly totals, and the lead source table.

## Analysis layer

- [x] `scripts/analyze_segments.py` answers who converts and when, not only how much.
- [x] The segment output covers device, landing page, intent band, and country.
- [x] Every segment view adds back up to the same visitors and the same revenue as the KPIs.
- [x] The weekly trend carries the stage conversion rates and the week-over-week change.
- [x] A percent change is left empty where it is undefined, instead of being written as zero or infinity.
- [x] The README reports the findings in plain words, not only the tables.

## Dashboard

- [x] The data sources resolve without a hardcoded path from another machine.
- [x] The weekly table is sorted by week.
- [x] The lead source and A/B experiment tables are on the dashboard.
- [x] The segment performance table and the weekly conversion trend are on the dashboard.
- [x] `power_bi/dashboard.png` is generated from `data/outputs/`, so it cannot disagree with the pipeline.
- [x] The model and the report are validated against the real Power BI engine, not only by eye.
- [ ] Open the project in Power BI Desktop and refresh it, then save it back as a `.pbix` for reviewers who prefer a file with the data already inside it.
- [x] The `.pbit` template was removed: the packaging tool available here cannot write a template that current Power BI Desktop builds open, and the project folder plus the generated preview cover the same ground.

## Documentation

- [x] The README states the reporting rules before the numbers.
- [x] Every KPI in the README has an output file behind it.
- [x] `docs/result_lineage.md` lists every output file and the script that produces it.
- [x] `docs/repository_review_report.md` is an honest review, not a list of claims.
- [x] `docs/dashboard_wireframe.md` describes the dashboard as built.
- [x] `docs/interview_talking_points.md` mentions the dashboard, the SQL layer, and the automation.

## Publishing

- [x] The README does not claim real company data.
- [x] No credentials, `.env` files, or private paths are committed.
- [x] The repository has a licence, a description, and topics.
- [x] CI runs on pushes and pull requests and does not depend on a private repository.
- [ ] Add a short LinkedIn or GitHub project summary when the project is published.
- [ ] Practice the 60-second explanation and one deeper rule-to-evidence-to-risk example.

## Open items worth doing next

- Open the project in Power BI Desktop, refresh it, and save the `.pbix` export.
- Add a significance test, or state the power calculation, for the A/B readout.
- Add a scheduled refresh so the dashboard is not refreshed by hand.
- Post the follow-up alerts into a real workflow tool.
