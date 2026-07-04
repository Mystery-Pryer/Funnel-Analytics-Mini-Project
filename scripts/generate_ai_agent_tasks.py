"""
Create a lightweight AI-agent task queue from weekly funnel recommendations.

This script does not call any external API. It prepares a reviewable task queue that
could later be sent to a CRM, Zapier, Make, n8n, Slack, or an LLM-powered workflow.

Input:
    data/outputs/weekly_recommendations.csv

Output:
    data/outputs/ai_agent_tasks.csv
"""

from pathlib import Path

import pandas as pd


BASE_DIR = Path(__file__).resolve().parents[1]
OUTPUT_DIR = BASE_DIR / "data" / "outputs"
INPUT_FILE = OUTPUT_DIR / "weekly_recommendations.csv"
OUTPUT_FILE = OUTPUT_DIR / "ai_agent_tasks.csv"

REQUIRED_COLUMNS = [
    "visit_week",
    "high_intent_visitors",
    "high_intent_with_conversation",
    "high_intent_no_followup",
    "demos",
    "wins",
    "revenue",
]

OUTPUT_COLUMNS = [
    "task_id",
    "visit_week",
    "task_type",
    "priority",
    "trigger_metric",
    "trigger_value",
    "agent_goal",
    "suggested_workflow",
    "human_review_needed",
]


def priority_from_gap(missed_followups: int) -> str:
    if missed_followups >= 8:
        return "High"
    if missed_followups >= 4:
        return "Medium"
    return "Low"


def validate_columns(df: pd.DataFrame) -> None:
    missing = [column for column in REQUIRED_COLUMNS if column not in df.columns]
    if missing:
        raise ValueError("Missing required columns: " + ", ".join(missing))


def build_tasks(weekly: pd.DataFrame) -> pd.DataFrame:
    validate_columns(weekly)

    task_rows = []
    task_number = 1

    followup_weeks = weekly[weekly["high_intent_no_followup"] > 0].copy()
    for _, row in followup_weeks.iterrows():
        missed = int(row["high_intent_no_followup"])
        task_rows.append(
            {
                "task_id": f"TASK-{task_number:03d}",
                "visit_week": row["visit_week"],
                "task_type": "outreach_followup",
                "priority": priority_from_gap(missed),
                "trigger_metric": "high_intent_no_followup",
                "trigger_value": missed,
                "agent_goal": "Prepare follow-up queue for high-intent visitors without a conversation.",
                "suggested_workflow": "Review segment, draft outreach, assign owner, log follow-up status.",
                "human_review_needed": True,
            }
        )
        task_number += 1

    demo_weeks = weekly[(weekly["demos"] > 0) & (weekly["wins"] == 0)].copy()
    for _, row in demo_weeks.iterrows():
        task_rows.append(
            {
                "task_id": f"TASK-{task_number:03d}",
                "visit_week": row["visit_week"],
                "task_type": "demo_conversion_review",
                "priority": "Medium",
                "trigger_metric": "demos_without_wins",
                "trigger_value": int(row["demos"]),
                "agent_goal": "Review demo outcomes and identify follow-up or scheduling gaps.",
                "suggested_workflow": "Check demo status, no-show patterns, and next-step follow-up action.",
                "human_review_needed": True,
            }
        )
        task_number += 1

    tasks = pd.DataFrame(task_rows, columns=OUTPUT_COLUMNS)
    if tasks.empty:
        return tasks

    priority_order = {"High": 1, "Medium": 2, "Low": 3}
    tasks["priority_rank"] = tasks["priority"].map(priority_order)
    tasks = tasks.sort_values(
        by=["priority_rank", "trigger_value", "visit_week"],
        ascending=[True, False, True],
    )
    return tasks[OUTPUT_COLUMNS]


def main() -> None:
    if not INPUT_FILE.exists():
        raise FileNotFoundError(
            f"Input file not found: {INPUT_FILE}. Run scripts/preprocess_funnel_data.py first."
        )

    weekly = pd.read_csv(INPUT_FILE)
    tasks = build_tasks(weekly)
    OUTPUT_DIR.mkdir(parents=True, exist_ok=True)
    tasks.to_csv(OUTPUT_FILE, index=False)
    print(f"Saved {len(tasks)} AI-agent task rows to {OUTPUT_FILE}")


if __name__ == "__main__":
    main()
