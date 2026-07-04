"""
Generate a lightweight follow-up alert from the weekly funnel recommendation output.

Input:
    data/outputs/weekly_recommendations.csv

Output:
    data/outputs/followup_alerts.csv
"""

from pathlib import Path

import pandas as pd


BASE_DIR = Path(__file__).resolve().parents[1]
OUTPUT_DIR = BASE_DIR / "data" / "outputs"
INPUT_FILE = OUTPUT_DIR / "weekly_recommendations.csv"
ALERT_FILE = OUTPUT_DIR / "followup_alerts.csv"

REQUIRED_COLUMNS = [
    "visit_week",
    "high_intent_visitors",
    "high_intent_with_conversation",
    "high_intent_no_followup",
]

ALERT_COLUMNS = [
    "visit_week",
    "high_intent_visitors",
    "high_intent_with_conversation",
    "high_intent_no_followup",
    "gap_rate",
    "priority",
    "recommended_action",
]

PRIORITY_RANK = {"High": 1, "Medium": 2, "Low": 3}


def assign_priority(high_intent_no_followup: int) -> str:
    if high_intent_no_followup >= 8:
        return "High"
    if high_intent_no_followup >= 4:
        return "Medium"
    return "Low"


def validate_columns(df: pd.DataFrame) -> None:
    missing_columns = [column for column in REQUIRED_COLUMNS if column not in df.columns]
    if missing_columns:
        raise ValueError(
            "weekly_recommendations.csv is missing required columns: "
            + ", ".join(missing_columns)
        )


def build_followup_alerts(weekly_recommendations: pd.DataFrame) -> pd.DataFrame:
    validate_columns(weekly_recommendations)

    alerts = weekly_recommendations.loc[
        weekly_recommendations["high_intent_no_followup"] > 0,
        REQUIRED_COLUMNS,
    ].copy()

    alerts["gap_rate"] = (
        alerts["high_intent_no_followup"] / alerts["high_intent_visitors"]
    ).round(4)
    alerts["priority"] = alerts["high_intent_no_followup"].apply(assign_priority)
    alerts["priority_rank"] = alerts["priority"].map(PRIORITY_RANK)
    alerts["recommended_action"] = (
        "Review missed high-intent visitors and assign sales follow-up before weekly pipeline review."
    )

    alerts = alerts.sort_values(
        by=["priority_rank", "high_intent_no_followup", "gap_rate", "visit_week"],
        ascending=[True, False, False, True],
    )

    return alerts[ALERT_COLUMNS]


def main() -> None:
    if not INPUT_FILE.exists():
        raise FileNotFoundError(
            f"Input file not found: {INPUT_FILE}. Run scripts/preprocess_funnel_data.py first."
        )

    OUTPUT_DIR.mkdir(parents=True, exist_ok=True)
    weekly_recommendations = pd.read_csv(INPUT_FILE)
    alerts = build_followup_alerts(weekly_recommendations)
    alerts.to_csv(ALERT_FILE, index=False)

    print(f"Saved {len(alerts)} follow-up alert rows to {ALERT_FILE}")


if __name__ == "__main__":
    main()
