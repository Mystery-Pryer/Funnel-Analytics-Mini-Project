"""Segment and trend analysis built on the shared reporting frame.

This is the analyst layer of the project. The data quality layer asks whether
the numbers can be trusted; this layer asks what the numbers say.

It answers two questions that the headline KPIs cannot:

1. Which segments convert? Funnel performance by device, landing page, intent
   band, and country.
2. When does the funnel move? A weekly table with counts, stage conversion
   rates, and the week-over-week change.

The cleaning rules and the reporting frame are imported from
preprocess_funnel_data.py rather than reimplemented, so every number here is
built on the same population as the headline KPIs and the issue register.

Outputs:
    data/outputs/segment_funnel_performance.csv
    data/outputs/weekly_funnel_trend.csv
"""

import importlib.util
from pathlib import Path

import numpy as np
import pandas as pd

BASE_DIR = Path(__file__).resolve().parents[1]
OUTPUT_DIR = BASE_DIR / "data" / "outputs"


def load_pipeline_module():
    """Import the preprocessing module so the rules are shared, not copied."""
    path = Path(__file__).resolve().parent / "preprocess_funnel_data.py"
    spec = importlib.util.spec_from_file_location("preprocess_funnel_data", path)
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


def build_visitor_funnel(frame):
    """One row per reporting visitor with the funnel outcome flags."""
    visitors = frame["visitors"]
    conversations = frame["conversations"]
    demos = frame["demos"]
    deals = frame["deals"]

    funnel = visitors[
        [
            "visitor_id",
            "visit_date",
            "device_type",
            "page_viewed",
            "intent_score",
            "country_clean",
            "is_high_intent",
        ]
    ].copy()

    conversation_ids = set(conversations["visitor_id"].dropna())
    demo_ids = set(demos["visitor_id"].dropna())
    won = deals[deals["deal_status"].eq("Closed Won")]
    won_ids = set(won["visitor_id"].dropna())
    revenue_wins = deals[
        deals["deal_status"].eq("Closed Won") & deals["revenue_value_clean"].gt(0)
    ]

    funnel["has_conversation"] = funnel["visitor_id"].isin(conversation_ids)
    funnel["has_demo"] = funnel["visitor_id"].isin(demo_ids)
    funnel["is_closed_won"] = funnel["visitor_id"].isin(won_ids)
    funnel["high_intent_without_followup"] = (
        funnel["is_high_intent"] & ~funnel["has_conversation"]
    )

    revenue_by_visitor = revenue_wins.groupby("visitor_id", dropna=True)[
        "revenue_value_clean"
    ].sum()
    funnel["won_revenue"] = funnel["visitor_id"].map(revenue_by_visitor).fillna(0)
    return funnel


def intent_band(score):
    """Group the intent score into the three bands the business talks about."""
    if score >= 75:
        return "High intent (75-100)"
    if score >= 50:
        return "Medium intent (50-74)"
    return "Low intent (1-49)"


def country_segment(value):
    """Keep approved countries separate and group the unusable ones."""
    if isinstance(value, str) and value.strip():
        return value.strip()
    return "Unknown or invalid"


def build_segment_funnel_performance(funnel):
    """Funnel performance and revenue for every segment the data supports."""
    segments = {
        "device_type": funnel["device_type"].astype(str),
        "page_viewed": funnel["page_viewed"].astype(str),
        "intent_band": funnel["intent_score"].apply(intent_band),
        "country": funnel["country_clean"].apply(country_segment),
    }

    rows = []
    for segment_type, values in segments.items():
        grouped = (
            funnel.assign(segment_value=values)
            .groupby("segment_value", dropna=False)
            .agg(
                visitors=("visitor_id", "nunique"),
                visitors_with_conversation=("has_conversation", "sum"),
                visitors_with_demo=("has_demo", "sum"),
                closed_won_deals=("is_closed_won", "sum"),
                won_revenue=("won_revenue", "sum"),
            )
            .reset_index()
        )
        for row in grouped.itertuples():
            rows.append(
                {
                    "segment_type": segment_type,
                    "segment_value": row.segment_value,
                    "visitors": int(row.visitors),
                    "visitors_with_conversation": int(row.visitors_with_conversation),
                    "visitors_with_demo": int(row.visitors_with_demo),
                    "closed_won_deals": int(row.closed_won_deals),
                    "won_revenue": float(row.won_revenue),
                    "visitor_to_conversation_rate": round(
                        row.visitors_with_conversation / row.visitors, 4
                    )
                    if row.visitors
                    else 0.0,
                    "demo_to_close_won_rate": round(
                        row.closed_won_deals / row.visitors_with_demo, 4
                    )
                    if row.visitors_with_demo
                    else 0.0,
                    "revenue_per_visitor": round(row.won_revenue / row.visitors, 2)
                    if row.visitors
                    else 0.0,
                }
            )

    table = pd.DataFrame(rows)
    return table.sort_values(
        ["segment_type", "won_revenue"], ascending=[True, False]
    ).reset_index(drop=True)


def build_weekly_funnel_trend(funnel):
    """Weekly counts, stage conversion rates, and the week-over-week change."""
    weekly = funnel.copy()
    weekly["visit_week"] = weekly["visit_date"].dt.to_period("W").astype(str)

    grouped = (
        weekly.groupby("visit_week")
        .agg(
            visitors=("visitor_id", "nunique"),
            conversations=("has_conversation", "sum"),
            demos=("has_demo", "sum"),
            wins=("is_closed_won", "sum"),
            revenue=("won_revenue", "sum"),
            high_intent_no_followup=("high_intent_without_followup", "sum"),
        )
        .reset_index()
        .sort_values("visit_week")
        .reset_index(drop=True)
    )

    grouped["visitor_to_conversation_rate"] = np.where(
        grouped["visitors"].gt(0),
        (grouped["conversations"] / grouped["visitors"]).round(4),
        0.0,
    )
    grouped["conversation_to_demo_rate"] = np.where(
        grouped["conversations"].gt(0),
        (grouped["demos"] / grouped["conversations"]).round(4),
        0.0,
    )
    grouped["demo_to_close_won_rate"] = np.where(
        grouped["demos"].gt(0),
        (grouped["wins"] / grouped["demos"]).round(4),
        0.0,
    )
    grouped["high_intent_gap_rate"] = np.where(
        grouped["visitors"].gt(0),
        (grouped["high_intent_no_followup"] / grouped["visitors"]).round(4),
        0.0,
    )

    # The first week has no previous week, so its change columns stay empty
    # rather than being filled with a misleading zero. The same applies when
    # the previous week had no revenue: the change is undefined, not infinite.
    grouped["visitors_change_pct"] = grouped["visitors"].pct_change().round(4)
    grouped["revenue_change_pct"] = grouped["revenue"].pct_change().round(4)
    grouped.loc[grouped["revenue"].shift(1).eq(0), "revenue_change_pct"] = np.nan
    grouped.loc[grouped["visitors"].shift(1).eq(0), "visitors_change_pct"] = np.nan
    grouped["visitors_change_pct"] = grouped["visitors_change_pct"].replace(
        [np.inf, -np.inf], np.nan
    )
    grouped["revenue_change_pct"] = grouped["revenue_change_pct"].replace(
        [np.inf, -np.inf], np.nan
    )

    columns = [
        "visit_week",
        "visitors",
        "visitors_change_pct",
        "conversations",
        "visitor_to_conversation_rate",
        "demos",
        "conversation_to_demo_rate",
        "wins",
        "demo_to_close_won_rate",
        "revenue",
        "revenue_change_pct",
        "high_intent_no_followup",
        "high_intent_gap_rate",
    ]
    return grouped[columns]


def main():
    pipeline = load_pipeline_module()
    OUTPUT_DIR.mkdir(parents=True, exist_ok=True)

    visitors = pipeline.clean_visitors(pipeline.read_table("visitors"))
    conversations = pipeline.clean_conversations(pipeline.read_table("conversations"))
    demos = pipeline.clean_demos(pipeline.read_table("demos"))
    deals = pipeline.clean_deals(pipeline.read_table("deals"))

    frame = pipeline.build_reporting_frame(visitors, conversations, demos, deals)
    funnel = build_visitor_funnel(frame)

    segments = build_segment_funnel_performance(funnel)
    trend = build_weekly_funnel_trend(funnel)

    segments.to_csv(OUTPUT_DIR / "segment_funnel_performance.csv", index=False)
    trend.to_csv(OUTPUT_DIR / "weekly_funnel_trend.csv", index=False)

    print(f"Segment rows: {len(segments)}")
    print(f"Weekly rows:   {len(trend)}")
    print("Saved segment and trend analysis in data/outputs")


if __name__ == "__main__":
    main()
