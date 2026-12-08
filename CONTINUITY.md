# Repository Continuity Rules

## Purpose

This portfolio project must remain reproducible and understandable from any authorized machine. GitHub is the durable source of truth; chat history, local editor state, generated-but-uncommitted files, and one machine's Power BI or Python environment are temporary execution context only.

## Source-of-truth order

1. Verified remote repository state.
2. Committed README, data dictionary, workflow documents, lineage records, scripts, SQL, and approved outputs.
3. Verified external evidence referenced by the repository.
4. Current user instruction.
5. Chat or machine-local context only when it does not conflict with the repository.

Stop and reconcile conflicts instead of silently selecting the most convenient version.

## Session start

Before substantive work:

1. Confirm the repository, `origin`, branch, and requested scope.
2. Run `git fetch --prune` and inspect `git status -sb`.
3. Compare local and remote history; fast-forward only when the tree is clean and the branch is only behind.
4. Stop on dirty, divergent, unexpected-remote, conflict, or unresolved-ahead states.
5. Re-read `README.md`, `docs/result_lineage.md`, the relevant workflow document, scripts, SQL, and current generated findings.
6. Record the governing commit SHA in substantive run notes or handoffs.

Never use force push, hard reset, automatic rebase, automatic merge, or automatic stash/pop to hide synchronization problems.

## Reproducible project state

Another machine must be able to determine:

- which synthetic-data generator and parameters created the current dataset;
- which preprocessing, SQL, KPI, automation, and dashboard steps were used;
- the expected inputs and outputs for each step;
- where canonical raw, clean, and output files are stored;
- which metrics and findings correspond to which generated dataset;
- what validation and reconciliation were performed;
- what is incomplete, uncertain, or planned;
- the exact next action and durable commit.

When generated results change, update dependent documentation, findings, lineage, and dashboard evidence together or record the mismatch as a blocker.

## Accuracy and evidence

- Keep synthetic data clearly labelled; never imply production evidence.
- Preserve the distinction between raw, clean, and analysis outputs.
- Do not describe a rule-based intent score as a trained machine-learning model.
- Keep business rules, scope, defect logic, evidence, interpretation, risk, and validation needs explicit.
- Do not update README metrics manually without reconciling them to generated output files.
- Do not hide unresolved defects during cleaning; retain flags or review outputs where appropriate.
- Do not commit credentials, private customer data, local caches, temporary exports, or machine-specific configuration.

## Canonical locations

Use existing repository paths as the canonical structure:

- `data/raw/` for generated source data;
- `data/clean/` for cleaned datasets;
- `data/outputs/` for analytical and automation outputs;
- `scripts/` for deterministic generation and processing logic;
- `sql/` for SQL validation and reconciliation;
- `docs/` for definitions, workflows, lineage, decisions, and limitations;
- `power_bi/` for dashboard artifacts and source-control-friendly project files.

Do not create parallel folders with overlapping purpose. Stage or archive uncertain material explicitly rather than deleting provenance.

## Session end

A meaningful session is complete only when:

1. relevant scripts and checks have run;
2. generated outputs are reconciled with documentation and reported metrics;
3. limitations, assumptions, and incomplete work are recorded;
4. the exact next action is documented;
5. only scoped, non-sensitive files are committed;
6. the branch is pushed;
7. the remote is fetched again;
8. the intended commit and paths are confirmed remotely;
9. the issue or pull request is updated when applicable.

Do not claim completion when required outputs exist only locally, validation failed, or remote verification was not performed.

## Clean-machine test

Periodically clone the repository into an empty directory, install dependencies from committed instructions, regenerate the synthetic data and outputs, and compare results with documented lineage. Record missing dependencies, hidden manual steps, path assumptions, Power BI limitations, and non-reproducible outputs as continuity defects.


## Coordinated DQE safeguards

Read `governance/managed_repository_scope.md` and `governance/promotion_manifest_standard.md`. Safety, privacy, authorization, and non-destructive constraints always govern. Current explicit user intent governs intended changes; verified remote state governs facts and progress. For dirty checkouts, leave existing files untouched and use an isolated worktree when safe. Never reset, rebase, force-push, auto-stash, overwrite, discard, or silently merge work.

## Current project state

Verified on the working tree against the committed outputs.

| Item | State |
|---|---|
| Reporting cutoff | `2026-04-30` |
| Generator seed | 42 |
| Pipeline | `scripts/generate_funnel_data.py` -> `preprocess_funnel_data.py` -> alerts, tasks, dashboard render |
| Outputs | 13 files in `data/outputs/`, all regenerated and committed |
| Headline funnel | 642 visitors, 302 conversations, 124 demos scheduled, 81 completed, 26 closed won (22 with a usable value), 204,000 clean won revenue |
| Data quality register | 15 checks, every one of them firing |
| SQL layer | Executed against SQL Server Express; the reconciliation matches the Python outputs on all KPIs, all issue counts, the weekly totals, and the lead source table |
| Tests | `python -m pytest tests -q` rebuilds the pipeline in a temporary folder and compares it with the committed outputs |
| Dashboard | Power BI project `power_bi/funnel_analytic_dashboard.pbip`; the preview image is generated from `data/outputs/` |

## Exact next actions

1. Open the `.pbip` project in Power BI Desktop and save it back as a `.pbix` for reviewers without Power BI Desktop.
2. Add a significance test or a power calculation to the A/B readout.
3. Add a scheduled refresh so the dashboard is not refreshed by hand.
4. Post the follow-up alerts into a real workflow tool.

Until then, treat the dashboard as a `.pbip` project and the A/B result as
descriptive only.
