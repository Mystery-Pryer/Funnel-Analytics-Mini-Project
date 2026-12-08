# Automation Demo: Follow-Up Alerts and AI-Agent Task Queue

## Business Purpose

The funnel analysis identifies high-intent visitors who did not receive a follow-up conversation.

This matters because these visitors may represent missed pipeline opportunities. The automation layer turns the analytics finding into reviewable operational files.

## Automation 1: Follow-Up Alerts

Input file:

```text
data/outputs/weekly_recommendations.csv
```

Script:

```text
scripts/generate_followup_alerts.py
```

Rule:

```text
high_intent_no_followup > 0
```

Output file:

```text
data/outputs/followup_alerts.csv
```

This file highlights weeks where high-intent visitors did not receive a conversation.

## Automation 2: AI-Agent Task Queue Prototype

Input file:

```text
data/outputs/weekly_recommendations.csv
```

Script:

```text
scripts/generate_ai_agent_tasks.py
```

Output file:

```text
data/outputs/ai_agent_tasks.csv
```

This file prepares a simple task queue that could later be connected to a workflow tool, CRM, email system, or LLM-powered agent.

## Task Types

| Task type | Trigger | Purpose |
|---|---|---|
| `outreach_followup` | `high_intent_no_followup > 0` | Prepare a follow-up queue for high-intent visitors without a conversation. |
| `demo_conversion_review` | `demos > 0` and `wins == 0` | Review demo outcomes and identify next-step gaps. |

`wins` counts every closed-won deal for the week. Revenue is a separate
column, because a closed-won deal can still carry an unusable value.

## Priority Logic

```text
8 or more missed follow-ups = High
4 to 7 missed follow-ups = Medium
1 to 3 missed follow-ups = Low
```

## How To Run

```bash
python scripts/preprocess_funnel_data.py
python scripts/generate_followup_alerts.py
python scripts/generate_ai_agent_tasks.py
```

## Portfolio Framing

This is a lightweight local automation prototype. It does not call external APIs. It shows how analytics outputs can become operational tasks.

In a production environment, the same logic could connect to a CRM, Slack/email, Zapier, Make, n8n, or an OpenAI/LangChain workflow.

## Strong Interview Answer

**Question:** Why did you add this automation demo?

**Answer:** I added it to show that the project does not stop at dashboard reporting. The dashboard identifies a business risk: high-intent visitors with no follow-up. The automation turns that finding into alert and task-queue files that a team could review before a weekly pipeline meeting. It is intentionally lightweight for a portfolio project, but it demonstrates how analytics can support action and future AI-agent workflows.
