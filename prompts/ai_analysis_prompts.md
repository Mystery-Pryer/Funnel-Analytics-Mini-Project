# AI Analysis Prompts

Use these prompts as analysis support. Always validate AI output with SQL or pandas evidence.

## Summarize Data Quality Issues

```text
You are helping analyze a synthetic SaaS funnel dataset. Summarize the data quality issues in this CSV output for a non-technical stakeholder. Focus on business risk, not just technical defects. Do not invent facts outside the data.
```

## Turn SQL Evidence Into a Business Finding

```text
Given this SQL result, write a finding using this structure:
rule -> scope -> defect -> SQL evidence -> interpretation -> business risk -> validation needed.
Keep the language plain and revenue-focused, so a non-technical stakeholder can act on it.
```

## Weekly Revenue Recommendation

```text
Given weekly funnel metrics, identify one revenue-focused recommendation. Consider high-intent visitors without follow-up, demo no-shows, closed-won value completeness, and lead source performance. Include one validation question before action.
```

## A/B Test Readout

```text
Review this A/B experiment summary. Explain whether variant B appears better than variant A, but also list data quality reasons why the experiment result may not be trustworthy yet.
```

## Interview Practice

```text
Ask me 5 interview questions about this project for a Data Quality Engineer, Data Analyst, AI Evaluator, or Annotation Specialist role. Focus on SQL, pandas, funnel metrics, data quality, annotation and evaluation, automation, and communicating business risk.
```
