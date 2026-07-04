# Automation Demo: Follow-Up Alerts

## Business Purpose

The funnel analysis identifies high-intent visitors who did not receive a follow-up conversation.

This matters because these visitors may represent missed pipeline opportunities. The automation turns that analytics finding into a simple operational alert file.

## What The Automation Does

Input file:

```text
data/outputs/weekly_recommendations.csv
```

Rule:

```text
high_intent_no_followup > 0
```

Output file:

```text
data/outputs/followup_alerts.csv
```

## Output Columns

| Column | Meaning |
|---|---|
| `visit_week` | Week where the follow-up gap occurred. |
| `high_intent_visitors` | Visitors with strong intent signals. |
| `high_intent_with_conversation` | High-intent visitors who received a conversation. |
| `high_intent_no_followup` | High-intent visitors with no conversation. |
| `gap_rate` | Share of high-intent visitors without follow-up. |
| `priority` | Alert priority based on missed follow-up count. |
| `recommended_action` | Suggested next action. |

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
```

## Interview Framing

This is a lightweight local automation prototype. It shows how an analytics output can become an operational alert. In a production environment, the same logic could be connected to a workflow tool, CRM, email, or team notification channel.

## Strong Interview Answer

**Question:** Why did you add this automation demo?

**Answer:** I added it to show that the project does not stop at dashboard reporting. The dashboard identifies a business risk: high-intent visitors with no follow-up. The automation turns that finding into an alert file that a team could review before a weekly pipeline meeting. It is intentionally lightweight for a portfolio project, but it shows how analytics can support action.
