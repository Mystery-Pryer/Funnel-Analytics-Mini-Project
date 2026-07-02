"""
Clean and profile the synthetic SaaS funnel dataset.

This script is intentionally beginner-friendly:
- read raw CSVs from data/raw
- standardize common messy values
- create clean CSVs in data/clean
- create simple profiling and weekly recommendation outputs in data/outputs
"""

from pathlib import Path

import numpy as np
import pandas as pd


BASE_DIR = Path(__file__).resolve().parents[1]
RAW_DIR = BASE_DIR / "data" / "raw"
CLEAN_DIR = BASE_DIR / "data" / "clean"
OUTPUT_DIR = BASE_DIR / "data" / "outputs"
AS_OF_DATE = pd.Timestamp("2026-04-01")

VALID_COUNTRIES = {
    "United States",
    "United Kingdom",
    "United Arab Emirates",
    "India",
    "Canada",
    "Germany",
}

LEAD_SOURCE_MAP = {
    "organic search": "Organic Search",
    "paid search": "Paid Search",
    "linkedin ads": "LinkedIn Ads",
    "referral": "Referral",
    "webinar": "Webinar",
    "direct": "Direct",
}

DEMO_STATUS_MAP = {
    "completed": "Completed",
    "done": "Completed",
    "no show": "No Show",
    "no_show": "No Show",
    "missed": "No Show",
    "cancelled": "Cancelled",
    "canceled": "Cancelled",
}

CONVERSATION_STATUS_MAP = {
    "started": "Started",
    "qualified": "Qualified",
    "disqualified": "Disqualified",
    "unresponsive": "Unresponsive",
    "pending": "Pending Review",
    "booked": "Qualified",
}


def read_table(name):
    return pd.read_csv(RAW_DIR / f"{name}.csv")


def clean_text(value):
    if pd.isna(value):
        return np.nan
    value = str(value).strip()
    return value if value else np.nan


def standardize_lead_source(value):
    value = clean_text(value)
    if pd.isna(value):
        return np.nan
    return LEAD_SOURCE_MAP.get(value.lower(), value)


def standardize_demo_status(value):
    value = clean_text(value)
    if pd.isna(value):
        return np.nan
    return DEMO_STATUS_MAP.get(value.lower(), value)


def standardize_conversation_status(value):
    value = clean_text(value)
    if pd.isna(value):
        return np.nan
    return CONVERSATION_STATUS_MAP.get(value.lower(), value)


def profile_table(df, table_name):
    rows = []
    for column in df.columns:
        rows.append(
            {
                "table_name": table_name,
                "column_name": column,
                "row_count": len(df),
                "missing_count": int(df[column].isna().sum()),
                "missing_pct": round(float(df[column].isna().mean() * 100), 2),
                "unique_count": int(df[column].nunique(dropna=True)),
            }
        )
    return pd.DataFrame(rows)


def clean_visitors(visitors):
    visitors = visitors.copy()
    visitors["visit_date"] = pd.to_datetime(visitors["visit_date"], errors="coerce")
    visitors["lead_source_clean"] = visitors["lead_source"].apply(standardize_lead_source)
    visitors["country_clean"] = visitors["country"].apply(clean_text)
    visitors.loc[~visitors["country_clean"].isin(VALID_COUNTRIES), "country_clean"] = np.nan
    visitors["is_future_visit"] = visitors["visit_date"] > AS_OF_DATE
    visitors["is_high_intent"] = visitors["intent_score"] >= 75
    return visitors


def clean_conversations(conversations):
    conversations = conversations.copy()
    conversations["conversation_started_at"] = pd.to_datetime(
        conversations["conversation_started_at"], errors="coerce"
    )
    conversations["conversation_status_clean"] = conversations["conversation_status"].apply(
        standardize_conversation_status
    )
    conversations["qualified_flag_clean"] = conversations["conversation_status_clean"].eq("Qualified")
    return conversations


def clean_demos(demos):
    demos = demos.copy()
    demos["demo_scheduled_at"] = pd.to_datetime(demos["demo_scheduled_at"], errors="coerce")
    demos["demo_completed_at"] = pd.to_datetime(demos["demo_completed_at"], errors="coerce")
    demos["demo_status_clean"] = demos["demo_status"].apply(standardize_demo_status)
    demos["no_show_flag_clean"] = demos["demo_status_clean"].eq("No Show")
    demos["is_future_demo"] = demos["demo_scheduled_at"] > AS_OF_DATE
    demos["is_duplicate_demo_record"] = demos.duplicated(keep=False)
    return demos


def clean_deals(deals):
    deals = deals.copy()
    deals["close_date"] = pd.to_datetime(deals["close_date"], errors="coerce")
    deals["deal_value"] = pd.to_numeric(deals["deal_value"], errors="coerce")
    deals["revenue_value_clean"] = np.where(
        deals["deal_status"].eq("Closed Won") & deals["deal_value"].gt(0),
        deals["deal_value"],
        0,
    )
    return deals


def clean_experiments(experiments):
    experiments = experiments.copy()
    experiments["assigned_at"] = pd.to_datetime(experiments["assigned_at"], errors="coerce")
    experiments["variant_clean"] = experiments["variant"].apply(clean_text)
    experiments["is_valid_variant"] = experiments["variant_clean"].isin(["A", "B"])
    return experiments


def build_dq_issue_register(visitors, conversations, demos, deals, experiments):
    issues = []

    def add_issue(issue_name, dimension, affected_table, count, business_risk, validation_needed):
        issues.append(
            {
                "issue_name": issue_name,
                "dimension": dimension,
                "affected_table": affected_table,
                "issue_count": int(count),
                "business_risk": business_risk,
                "validation_needed": validation_needed,
            }
        )

    visitor_ids = set(visitors["visitor_id"].dropna())
    conv_ids = set(conversations["visitor_id"].dropna())
    demo_ids = set(demos["visitor_id"].dropna())

    add_issue(
        "Missing visitor_id in downstream tables",
        "Completeness",
        "conversations, demos, deals, experiments",
        conversations["visitor_id"].isna().sum()
        + demos["visitor_id"].isna().sum()
        + deals["visitor_id"].isna().sum()
        + experiments["visitor_id"].isna().sum(),
        "Cannot connect later funnel events back to visitor source, intent, or experiment.",
        "Confirm whether IDs are lost during tracking, form submission, CRM sync, or export.",
    )
    add_issue(
        "Downstream records with no matching visitor",
        "Referential integrity",
        "conversations",
        (~conversations["visitor_id"].isin(visitor_ids) & conversations["visitor_id"].notna()).sum(),
        "Funnel rates may count sales activity that cannot be tied to an original visitor.",
        "Check whether orphan visitors are deleted, delayed, or coming from another source system.",
    )
    add_issue(
        "Invalid or blank country",
        "Validity",
        "visitors",
        visitors["country_clean"].isna().sum(),
        "Regional performance and routing analysis may be misleading.",
        "Confirm approved country list and source form validation.",
    )
    add_issue(
        "Future visitor or demo dates",
        "Timeliness",
        "visitors, demos",
        visitors["is_future_visit"].sum() + demos["is_future_demo"].sum(),
        "Current-period dashboard may include activity that has not happened yet.",
        "Validate timezone settings and whether test data is mixed with production extracts.",
    )
    add_issue(
        "Duplicate demo records",
        "Uniqueness",
        "demos",
        demos["is_duplicate_demo_record"].sum(),
        "Demo counts and demo conversion rates may be inflated.",
        "Confirm the business key for one demo event before deduplication.",
    )
    add_issue(
        "Closed won deals with null or negative value",
        "Completeness / validity",
        "deals",
        (deals["deal_status"].eq("Closed Won") & deals["deal_value"].isna()).sum()
        + deals["deal_value"].lt(0).sum(),
        "Revenue won may be understated, overstated, or impossible to reconcile.",
        "Confirm whether negative values represent refunds, credits, or entry errors.",
    )
    add_issue(
        "Experiment variants outside A/B",
        "Validity",
        "experiments",
        (~experiments["is_valid_variant"]).sum(),
        "Experiment readout may include invalid treatment groups.",
        "Confirm approved experiment design and exclude non A/B rows until mapped.",
    )
    add_issue(
        "High-intent visitors with no conversation",
        "Completeness",
        "visitors, conversations",
        (visitors["is_high_intent"] & ~visitors["visitor_id"].isin(conv_ids)).sum(),
        "Sales may miss qualified buying intent and lose revenue opportunities.",
        "Validate follow-up SLA and check whether conversations are logged in another tool.",
    )
    add_issue(
        "Deals without a matching demo",
        "Referential integrity",
        "deals, demos",
        (~deals["visitor_id"].isin(demo_ids) & deals["visitor_id"].notna()).sum(),
        "Closed revenue may not be explainable through the expected funnel journey.",
        "Confirm whether some deals skip demos or whether demo data is missing.",
    )

    return pd.DataFrame(issues)


def build_funnel_kpis(visitors, conversations, demos, deals):
    valid_visitors = visitors[~visitors["is_future_visit"]].copy()
    valid_conversations = conversations[conversations["visitor_id"].isin(valid_visitors["visitor_id"])].copy()
    valid_demos = demos[
        demos["visitor_id"].isin(valid_visitors["visitor_id"]) & ~demos["is_duplicate_demo_record"]
    ].copy()
    valid_deals = deals[deals["visitor_id"].isin(valid_visitors["visitor_id"])].copy()

    visitor_count = valid_visitors["visitor_id"].nunique()
    conversation_count = valid_conversations["visitor_id"].nunique()
    demo_scheduled_count = valid_demos["visitor_id"].nunique()
    demo_completed_count = valid_demos.loc[valid_demos["demo_status_clean"].eq("Completed"), "visitor_id"].nunique()
    closed_won_count = valid_deals.loc[valid_deals["deal_status"].eq("Closed Won"), "visitor_id"].nunique()
    revenue = valid_deals["revenue_value_clean"].sum()

    metrics = pd.DataFrame(
        [
            {"metric": "Visitors", "value": visitor_count},
            {"metric": "Visitors with conversation", "value": conversation_count},
            {"metric": "Visitors with demo scheduled", "value": demo_scheduled_count},
            {"metric": "Visitors with demo completed", "value": demo_completed_count},
            {"metric": "Closed won deals", "value": closed_won_count},
            {"metric": "Clean won revenue", "value": revenue},
            {"metric": "Visitor to conversation rate", "value": round(conversation_count / visitor_count, 4)},
            {"metric": "Conversation to demo rate", "value": round(demo_scheduled_count / conversation_count, 4)},
            {"metric": "Demo completion rate", "value": round(demo_completed_count / demo_scheduled_count, 4)},
            {"metric": "Demo to close won rate", "value": round(closed_won_count / demo_completed_count, 4)},
        ]
    )
    return metrics


def build_weekly_recommendations(visitors, conversations, demos, deals):
    funnel = visitors[["visitor_id", "visit_date", "lead_source_clean", "intent_score", "is_high_intent"]].copy()
    funnel["visit_week"] = funnel["visit_date"].dt.to_period("W").astype(str)
    funnel["has_conversation"] = funnel["visitor_id"].isin(conversations["visitor_id"].dropna())
    funnel["has_demo"] = funnel["visitor_id"].isin(demos["visitor_id"].dropna())
    funnel["is_won"] = funnel["visitor_id"].isin(
        deals.loc[deals["deal_status"].eq("Closed Won"), "visitor_id"].dropna()
    )
    funnel["high_intent_with_conversation"] = funnel["is_high_intent"] & funnel["has_conversation"]
    funnel["high_intent_without_followup"] = funnel["is_high_intent"] & ~funnel["has_conversation"]
    revenue_by_visitor = deals.groupby("visitor_id", dropna=True)["revenue_value_clean"].sum()
    funnel["revenue"] = funnel["visitor_id"].map(revenue_by_visitor).fillna(0)

    weekly = (
        funnel.groupby("visit_week")
        .agg(
            visitors=("visitor_id", "nunique"),
            high_intent_visitors=("is_high_intent", "sum"),
            high_intent_with_conversation=("high_intent_with_conversation", "sum"),
            high_intent_no_followup=("high_intent_without_followup", "sum"),
            conversations=("has_conversation", "sum"),
            demos=("has_demo", "sum"),
            wins=("is_won", "sum"),
            revenue=("revenue", "sum"),
        )
        .reset_index()
    )
    weekly["recommendation"] = np.where(
        weekly["high_intent_no_followup"] > 5,
        "Prioritize same-week follow-up for high-intent visitors before adding more paid traffic.",
        "Review demo no-shows and closed-won value completeness before weekly revenue reporting.",
    )
    return weekly


def main():
    CLEAN_DIR.mkdir(parents=True, exist_ok=True)
    OUTPUT_DIR.mkdir(parents=True, exist_ok=True)

    visitors = clean_visitors(read_table("visitors"))
    conversations = clean_conversations(read_table("conversations"))
    demos = clean_demos(read_table("demos"))
    deals = clean_deals(read_table("deals"))
    experiments = clean_experiments(read_table("experiments"))
    sales_reps = read_table("sales_reps")
    lead_sources = read_table("lead_sources")

    clean_tables = {
        "visitors_clean": visitors,
        "conversations_clean": conversations,
        "demos_clean": demos,
        "deals_clean": deals,
        "experiments_clean": experiments,
        "sales_reps_clean": sales_reps,
        "lead_sources_clean": lead_sources,
    }

    for table_name, df in clean_tables.items():
        df.to_csv(CLEAN_DIR / f"{table_name}.csv", index=False)
        print(f"Saved {table_name}.csv")

    profiles = pd.concat(
        [
            profile_table(visitors, "visitors_clean"),
            profile_table(conversations, "conversations_clean"),
            profile_table(demos, "demos_clean"),
            profile_table(deals, "deals_clean"),
            profile_table(experiments, "experiments_clean"),
        ],
        ignore_index=True,
    )
    dq_issue_register = build_dq_issue_register(visitors, conversations, demos, deals, experiments)
    funnel_kpis = build_funnel_kpis(visitors, conversations, demos, deals)
    weekly_recommendations = build_weekly_recommendations(visitors, conversations, demos, deals)

    profiles.to_csv(OUTPUT_DIR / "data_profile_summary.csv", index=False)
    dq_issue_register.to_csv(OUTPUT_DIR / "dq_issue_register.csv", index=False)
    funnel_kpis.to_csv(OUTPUT_DIR / "funnel_kpis.csv", index=False)
    weekly_recommendations.to_csv(OUTPUT_DIR / "weekly_recommendations.csv", index=False)
    print("Saved output summaries in data/outputs")


if __name__ == "__main__":
    main()
