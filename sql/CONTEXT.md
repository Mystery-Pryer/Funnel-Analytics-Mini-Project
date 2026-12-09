# sql/CONTEXT.md - the SQL Server validation layer

One job: write the reporting rules a second time, in T-SQL, and prove the two
implementations agree.

## Inputs

- Reference (every run): [DQ rules](../docs/dq_rules.md)
- Reference (every run): [Result lineage](../docs/result_lineage.md)
- Working (this run): `../data/raw/*.csv`

Do NOT load: the Python pipeline. The point of this layer is that it was written
independently of the Python implementation.

## Process

1. `01_create_tables.sql` builds the schema for the seven source tables.
2. `06_load_csvs.sql` loads the raw CSVs through staging tables, so headers,
   booleans and Windows line endings are handled the same way every time.
3. `02_data_quality_checks.sql` writes the 15 checks, each with rule, scope,
   defect, business risk and validation needed.
4. `03_funnel_kpis.sql` and `04_experiment_analysis.sql` recompute the KPIs and
   the A/B readout from the same reporting frame.
5. `05_reconcile_python_outputs.sql` reproduces the Python numbers so the two can
   be compared directly.
6. `run_sql_layer.ps1` finds the repository, creates the database if needed, loads
   the raw CSVs and prints the reconciliation report.

## Outputs

- A printed reconciliation report on the console.

Nothing is written to disk: this layer produces a comparison, not a second set of
committed files.

## Check

`powershell -ExecutionPolicy Bypass -File sql/run_sql_layer.ps1` prints the
reconciliation. Every KPI, issue count, weekly total and lead source row must
match the Python outputs. The layer needs a local SQL Server Express instance at
`localhost\SQLEXPRESS` and the `sqlcmd` command line tool. If the `localhost`
alias does not resolve, the script falls back to the instance's named pipe
(`\\.\pipe\MSSQL$SQLEXPRESS\sql\query`) and prints the connection it used.

This layer is a companion check, not a second full platform. It covers the KPI,
issue, weekly and lead source outputs.
