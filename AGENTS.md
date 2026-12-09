# AGENTS.md - entry point

One job: route a task to the right file. Nothing else lives here. Every number is
in `data/outputs/`; every rule is in [DQ rules](docs/dq_rules.md); the project
state is in [CONTINUITY.md](CONTINUITY.md).

## Where am I

Repository root of the funnel data quality project. Synthetic SaaS funnel data,
profiled and cleaned with pandas, then validated by an independent SQL Server
implementation of the same rules. No real customer data is involved.

## Where do I go

| Task | Go to |
|---|---|
| Read the pipeline end to end | [CONTEXT.md](CONTEXT.md) |
| Understand what a script does | [scripts/CONTEXT.md](scripts/CONTEXT.md) |
| Understand the SQL validation layer | [sql/CONTEXT.md](sql/CONTEXT.md) |
| Understand the three data layers | [data/CONTEXT.md](data/CONTEXT.md) |
| Understand a document | [docs/CONTEXT.md](docs/CONTEXT.md) |
| Change or check a reporting rule | [DQ rules](docs/dq_rules.md) |
| Look up a column | [Data dictionary](docs/data_dictionary.md) |
| Trace a number back to its source | [Result lineage](docs/result_lineage.md) |
| Know what is allowed in this repository | [Repository scope](governance/managed_repository_scope.md), [Promotion manifest standard](governance/promotion_manifest_standard.md) |
| Know where the project stands | [CONTINUITY.md](CONTINUITY.md) |
| Read it as a portfolio piece | [README.md](README.md) |

## Ground rules

- `data/raw/` is evidence: never edit a raw file by hand, regenerate it.
- `data/outputs/` is generated: never hand-edit an output, rerun the pipeline.
- A number is true only when the Python pipeline and the SQL layer agree.
- A check that never fires is dead weight: every check must catch a real defect.
- Say what is uncertain. The A/B readout is descriptive, not a significance test.
