# CONTEXT.md - the pipeline in one screen

One job: state how raw synthetic data becomes dashboard-ready findings, and what
must pass at each step. The narrative version is [README.md](README.md); the
folder-level contracts are the `CONTEXT.md` files beside the code.

## Inputs

- Reference (every run): [DQ rules](docs/dq_rules.md)
- Reference (every run): [Data dictionary](docs/data_dictionary.md)
- Working (this run): `data/raw/*.csv`
- Working (this run): `data/clean/*.csv`

Do NOT load: the whole of `data/clean/` or `data/outputs/`. Load the one output
the task needs.

## The reporting frame

Every output is computed from one shared reporting frame, so no two views can
disagree. The rules are stated once in [DQ rules](docs/dq_rules.md) and written
twice: in pandas, described in [scripts/CONTEXT.md](scripts/CONTEXT.md), and in
T-SQL, described in [sql/CONTEXT.md](sql/CONTEXT.md).

## The flow

```
scripts/generate_funnel_data.py      -> data/raw/*.csv
scripts/preprocess_funnel_data.py     -> data/clean/*.csv
                                      -> data/outputs/*.csv
scripts/analyze_segments.py           -> data/outputs/segment_funnel_performance.csv
                                      -> data/outputs/weekly_funnel_trend.csv
scripts/generate_followup_alerts.py   -> data/outputs/followup_alerts.csv
scripts/generate_ai_agent_tasks.py    -> data/outputs/ai_agent_tasks.csv
scripts/render_dashboard_preview.py   -> power_bi/dashboard.png
sql/01..06 (see sql/CONTEXT.md)       -> the same rules, reconciled
```

Each arrow is a file on disk, not a variable in memory. The next step reads
whatever is in the file.

## Checks

| Check | Command | What it proves |
|---|---|---|
| Structure and hygiene | `python scripts/validate_repository.py` | Tracked files are UTF-8, Python compiles, CSV headers are well formed, no secrets or local databases are committed |
| Outputs are reproducible | `python -m pytest tests -q` | A clean rebuild reproduces every committed output byte for byte, and the numbers agree with each other and with the documented snapshot |
| A second implementation agrees | `powershell -ExecutionPolicy Bypass -File sql/run_sql_layer.ps1` | SQL Server reproduces the same KPIs, issue counts, weekly totals and lead source table |
| Routing still resolves | `python scripts/check_workspace_links.py` | Every link and every contract input path in this repository still points at a file that exists |

## Do not load

- The whole of `data/clean/` or `data/outputs/` - load the one output the task needs.
- `power_bi/funnel_analytic_dashboard.Report/` or `.SemanticModel/` - they are the
  report definition and the model, not the data.
- The internals of the synthetic generator unless the task is about the generator.
