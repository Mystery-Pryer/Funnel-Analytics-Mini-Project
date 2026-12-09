# docs/CONTEXT.md - the written shelf

One job: hold every written explanation of this project, so that a reader can
answer a question about it without running anything.

## Inputs

- Reference (every run): [Result lineage](result_lineage.md)
- Reference (every run): [DQ rules](dq_rules.md)

Do NOT load: every document at once. Load the one the task names.

## Process

The documents divide into four kinds, and each kind has one home:

- **Definition**: what a table, column or rule means.
  [Data dictionary](data_dictionary.md), [DQ rules](dq_rules.md).
- **Lineage**: which script produced which number, and where Python and SQL
  agree. [Result lineage](result_lineage.md).
- **Workflow**: how the work is done, step by step.
  [End-to-end workflow](end_to_end_workflow.md), and the numbered walkthroughs in
  `workflows/01_data_generation.md` through `workflows/06_interview_defense.md`.
- **Audience**: the same project written for a different reader.
  [Stakeholder update](stakeholder_update.md),
  [Interview talking points](interview_talking_points.md),
  [Dashboard wireframe](dashboard_wireframe.md),
  [Automation demo](automation_demo.md),
  [Portfolio polish checklist](portfolio_polish_checklist.md),
  [Repository review report](repository_review_report.md),
  [Project plan](project_plan.md).

## Outputs

- Eleven documents, each with one job, none duplicating another's content.

## Check

Every number quoted in a document must also appear in the output file that
produced it. The [result lineage](result_lineage.md) maps the documents to their
output files, and `python -m pytest tests -q` proves the output files are what
the pipeline produces today.

Do not hand-edit a number in a document to make it match a new run. Regenerate
the output, then update the document from the output.
