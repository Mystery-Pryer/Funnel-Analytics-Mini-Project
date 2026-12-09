# Interview Talking Points

## Project Pitch

I built a synthetic SaaS funnel data quality project to practise how data
quality work supports revenue analytics. The funnel follows Visitor ->
Conversation -> Demo -> Close. The goal was to find which data problems
distort conversion rates, A/B results, and weekly revenue recommendations,
and then to prove the corrected numbers two ways.

Everything in the repository is reproducible: the pipeline is seeded, the
tests rebuild it and compare it byte for byte, and a second implementation in
SQL Server produces the same numbers.

## What I Built

**Data and pipeline**

- A Python generator that creates the synthetic funnel data with deliberate
  defects: missing ids, inconsistent statuses, duplicated demos, invalid
  experiment variants, future dates, and bad revenue values.
- A pandas preprocessing script that defines the reporting rules once and
  builds one shared reporting frame, so the KPI, the weekly trend, the issue
  register, the lead source table, the segment analysis, and the experiment
  readout can never disagree with each other.
- A 15-row data quality issue register where every defect carries its
  dimension, business risk, and the validation still needed.
- A test suite that rebuilds the whole pipeline in a temporary folder and
  checks the committed outputs against it.

**SQL validation layer**

- A schema, a CSV loader that handles headers, booleans, and Windows line
  endings, and 15 data quality checks.
- The same reporting rules rewritten in T-SQL.
- A reconciliation script that reproduces the Python KPIs, issue counts,
  weekly totals, and lead source table. It currently matches on every figure.

**Analysis layer**

- A segment analysis that cuts the funnel by device, landing page, intent band,
  and country, so the project answers who converts and when, not only how much.
- A weekly trend with stage conversion rates and the week-over-week change,
  where a change from zero is left undefined instead of written as infinity.
- The finding I would lead with: high-intent visitors convert at 58.4% against
  21.5% for low intent, but the medium band earns three times the revenue per
  visitor, because it is both large and converts well.

**Output and presentation**

- A Power BI project with the funnel, the follow-up gap, the issue counts,
  the lead source table, the segment table, the weekly conversion trend, and
  the A/B readout.
- A dashboard image that is generated from the output files, so it cannot
  drift from the pipeline.
- Follow-up alerts and an AI-agent task queue built from the weekly
  recommendations.

## The Two Bugs I Found In My Own Project

The first version of this project had a deduplication rule that deleted both
copies of every duplicated demo instead of one, because it compared whole
rows rather than the business key. The SQL mirror repeated the same mistake,
so the two layers agreed with each other and were wrong together. Fixing it
moved the demo completion rate from 64.00% to 65.32%.

The second was a weekly output that applied none of the cleaning rules, so
the dashboard showed a different funnel than the KPI card above it. That is
why the project now builds one reporting frame and reads it everywhere.

## My Data Quality Mindset

I move from technical issue to business meaning:

```text
rule -> scope -> defect -> SQL evidence -> interpretation -> business risk -> validation needed
```

For example, an inconsistent demo status is not only a formatting problem. It
splits completed-demo reporting across several labels, which changes what
sales coaches see and what forecasting is built on.

Two habits came out of this project. First, test conformity on the raw source
value, never on the cleaned one, because the cleaned value always passes.
Second, report a count and its caveat together: 26 closed-won deals, of
which 22 carry a usable value, is more honest than either number alone.

## AI / Automation Angle

I included AI analysis prompts that could summarize data quality issues,
draft stakeholder updates, or propose follow-up questions, and I treat the
generated task queue as a prototype for an agent workflow rather than a
finished system. I would still validate any AI output against the SQL and
pandas evidence before using it in a business setting.

## How I Would Defend This in an Interview

- The data is synthetic, and I say so before anyone asks.
- The A/B readout is descriptive, not a significance test. With 342 usable
  assignments the experiment is underpowered, and I show the excluded rows
  rather than hiding them.
- The automation writes local files. Nothing is wired to a CRM yet.
- The segment views are descriptive too: they show where the money came from,
  they do not prove why.
- Every number in the README can be traced to a file in `data/outputs/`, and
  every file to the script that produced it.
