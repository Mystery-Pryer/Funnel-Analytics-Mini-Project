# Stakeholder Update

## Subject

Weekly SaaS Funnel Data Quality and Revenue Review

## Summary

This week I reviewed the synthetic SaaS funnel data across visitor, conversation, demo, deal, and experiment tables. The main finding is that funnel metrics should be interpreted carefully until visitor ID linkage, demo status standardization, and revenue value completeness are improved.

## Key Findings

1. Some downstream records are missing `visitor_id`, which prevents full funnel attribution.
2. Demo statuses use multiple labels for the same business meaning, such as `Completed`, `completed`, `done`, `No Show`, `no_show`, and `missed`.
3. Duplicate demo records may inflate demo volume.
4. Some closed-won deals have missing or invalid deal values.
5. High-intent visitors without follow-up represent a possible revenue opportunity.

## Numbers Behind This Update

Reporting cutoff `2026-04-30`.

| Measure | Value |
|---|---:|
| Visitors in the reporting period | 642 |
| Visitors with a conversation | 302 |
| Demos scheduled | 124 |
| Demos completed | 81 |
| Closed-won deals | 26 |
| Closed-won deals with a usable value | 22 |
| Clean won revenue | 204,000 |
| High-intent visitors with no conversation | 82 |
| Rows in the data quality issue register | 15 checks, all of them firing |

## Business Risk

The biggest risk is not just dirty data. The business risk is that leadership could make budget or sales decisions from funnel metrics that overcount demos, understate revenue, or miss high-intent visitors who should have received follow-up.

## Recommendation

Before scaling paid traffic, prioritize data fixes and sales follow-up rules:

- Require `visitor_id` in conversation, demo, deal, and experiment records.
- Standardize demo status values at the source or in the transformation layer.
- Review closed-won deals with missing or negative values before revenue reporting.
- Create a weekly alert for high-intent visitors with no conversation within the expected SLA.

## Validation Needed

Confirm approved status mappings, visitor ID ownership, timezone rules, and whether negative deal values represent refunds or entry errors.
