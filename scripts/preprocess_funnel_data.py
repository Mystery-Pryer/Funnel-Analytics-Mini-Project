"""
Clean and profile the synthetic SaaS funnel dataset.

This script is intentionally beginner-friendly:
- read raw CSVs from data/raw
- standardize common messy values
- create clean CSVs in data/clean
- create profiling, data quality, KPI and recommendation outputs in data/outputs

One rule set is used everywhere. The reporting frame below is built once and
then reused by the KPI calculation, the weekly recommendations and the data
quality register, so the saved outputs cannot disagree with each other.
"""

from pathlib import Path

import numpy as np
import pandas as pd


BASE_DIR = Path(__file__).resolve().parents[1]
RAW_DIR = BASE_DIR / "data" / "raw"
CLEAN_DIR = BASE_DIR / "data" / "clean"
OUTPUT_DIR = BASE_DIR / "data" / "outputs"

# Reporting cutoff.
#
# The generator produces visits from 1 Jan to 31 Mar. A conversation can happen
# up to 96 hours after the visit and a demo up to 12 days after the
# conversation, so legitimate funnel activity completes in late April.
#
# 30 Apr is therefore the last day of the reporting period: it includes every
# real funnel event and excludes only the records that were deliberately moved
# into the future as a data quality defect.
AS_OF_DATE = pd.Timestamp("2026-04-30")

# Approved reference values used for conformity checks.
VALID_COUNTRIES = {
    "United States",
    "United Kingdom",
    "United Arab Emirates",
    "India",
    "Canada",
    "Germany",
}

APPROVED_LEAD_SOURCES = {
    "Organic Search",
    "Paid Search",
    "LinkedIn Ads",
    "Referral",
    "Webinar",
    "Direct",
}

APPROVED_CONVERSATION_STATUSES = {
    "Started",
    "Qualified",
    "Disqualified",
    "Unresponsive",
}

APPROVED_DEMO_STATUSES = {
    "Completed",
    "No Show",
    "Cancelled",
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
    # Conformity is tested on the value the source system actually wrote, not on
    # the cleaned value. The cleaned column is always standardised, so testing
    # it would report zero defects and hide the source problem.
    visitors["is_valid_lead_source"] = (
        visitors["lead_source"].apply(clean_text).isin(APPROVED_LEAD_SOURCES)
    )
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
    conversations["is_future_conversation"] = conversations["conversation_started_at"] > AS_OF_DATE
    conversations["is_approved_status"] = conversations["conversation_status"].isin(
        APPROVED_CONVERSATION_STATUSES
    )
    conversations["flag_status_contradiction"] = (
        conversations["qualified_flag"].astype(str).str.lower().isin(["true", "1"])
        != conversations["qualified_flag_clean"]
    )
    return conversations


def clean_demos(demos):
    demos = demos.copy()
    demos["demo_scheduled_at"] = pd.to_datetime(demos["demo_scheduled_at"], errors="coerce")
    demos["demo_completed_at"] = pd.to_datetime(demos["demo_completed_at"], errors="coerce")
    demos["demo_status_clean"] = demos["demo_status"].apply(standardize_demo_status)
    demos["no_show_flag_clean"] = demos["demo_status_clean"].eq("No Show")
    demos["is_future_demo"] = demos["demo_scheduled_at"] > AS_OF_DATE
    demos["is_approved_status"] = demos["demo_status"].isin(APPROVED_DEMO_STATUSES)

    # The business key of one demo event is demo_id. A redundant copy keeps the
    # same demo_id, so the first occurrence is the real event and every later
    # occurrence with that id is the duplicate row that must be removed.
    demos["is_duplicate_demo_record"] = demos.duplicated(subset=["demo_id"], keep="first")

    demos["no_show_status_contradiction"] = (
        demos["no_show_flag"].astype(str).str.lower().isin(["true", "1"])
        != demos["no_show_flag_clean"]
    )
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
    deals["is_future_deal"] = deals["close_date"] > AS_OF_DATE
    deals["has_invalid_value"] = (
        deals["deal_status"].eq("Closed Won")
        & (deals["deal_value"].isna() | deals["deal_value"].le(0))
    )
    return deals


def clean_experiments(experiments):
    experiments = experiments.copy()
    experiments["assigned_at"] = pd.to_datetime(experiments["assigned_at"], errors="coerce")
    experiments["variant_clean"] = experiments["variant"].apply(clean_text)
    experiments["is_valid_variant"] = experiments["variant_clean"].isin(["A", "B"])
    return experiments


def build_reporting_frame(visitors, conversations, demos, deals):
    """Apply the reporting rules once, so every output uses the same population.

    Rules:
    1. A visitor counts only if the visit happened on or before the cutoff.
    2. A conversation, demo or deal counts only if it happened on or before the
       cutoff and it links to a visitor that counts.
    3. A demo counts only if it is not a redundant duplicate row.
    """
    valid_visitors = visitors[~visitors["is_future_visit"]].copy()
    visitor_ids = set(valid_visitors["visitor_id"].dropna())

    valid_conversations = conversations[
        conversations["visitor_id"].isin(visitor_ids)
        & ~conversations["is_future_conversation"]
    ].copy()

    valid_demos = demos[
        demos["visitor_id"].isin(visitor_ids)
        & ~demos["is_future_demo"]
        & ~demos["is_duplicate_demo_record"]
    ].copy()

    valid_deals = deals[
        deals["visitor_id"].isin(visitor_ids) & ~deals["is_future_deal"]
    ].copy()

    return {
        "visitors": valid_visitors,
        "conversations": valid_conversations,
        "demos": valid_demos,
        "deals": valid_deals,
        "visitor_ids": visitor_ids,
    }


def build_dq_issue_register(visitors, conversations, demos, deals, experiments, frame):
    """Register every data quality defect the project actually detects.

    Counts are measured on the source tables, not on the reporting frame, so a
    defect is still reported when the reporting rules already excluded it.
    """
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
        "conversations, demos, deals, experiments",
        sum(
            (
                (~table["visitor_id"].isin(visitor_ids)) & table["visitor_id"].notna()
            ).sum()
            for table in (conversations, demos, deals, experiments)
        ),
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
        "Non-standard lead source labels",
        "Conformity",
        "visitors",
        (~visitors["is_valid_lead_source"]).sum(),
        "Revenue by lead source splits into duplicate groups and budget comparison becomes unreliable.",
        "Confirm the approved lead source list and where casing is entered.",
    )
    add_issue(
        "Non-approved conversation status values",
        "Conformity",
        "conversations",
        (~conversations["is_approved_status"]).sum(),
        "Qualification reporting shifts when the same status is written in different ways.",
        "Confirm whether values such as booked or Pending should be mapped or treated as defects.",
    )
    add_issue(
        "Non-standard demo status values",
        "Conformity",
        "demos",
        (~demos["is_approved_status"]).sum(),
        "Completed-demo and no-show metrics can be split across several labels for the same meaning.",
        "Confirm the approved demo status list and sales operations mapping.",
    )
    add_issue(
        "Duplicate demo records",
        "Uniqueness",
        "demos",
        demos["is_duplicate_demo_record"].sum(),
        "Demo counts and demo conversion rates are inflated by redundant copies.",
        "Confirm demo_id as the business key for one demo event before deduplication.",
    )
    add_issue(
        "no_show_flag contradicts demo_status",
        "Consistency",
        "demos",
        demos["no_show_status_contradiction"].sum(),
        "Operational no-show metrics and sales coaching may use the wrong field.",
        "Confirm whether no_show_flag or demo_status is the authoritative field.",
    )
    add_issue(
        "qualified_flag contradicts conversation_status",
        "Consistency",
        "conversations",
        conversations["flag_status_contradiction"].sum(),
        "Qualified visitor counts differ depending on which field reporting trusts.",
        "Confirm whether qualified_flag or conversation_status is authoritative.",
    )
    add_issue(
        "Demo scheduled before its conversation",
        "Consistency",
        "demos",
        count_demo_before_conversation(demos, conversations),
        "Funnel sequence, sales cycle time and pipeline aging become unreliable.",
        "Confirm timezone rules and whether demo dates are backfilled.",
    )
    add_issue(
        "Deal closed before its demo date",
        "Consistency",
        "deals",
        count_deal_before_demo(deals, demos),
        "Won revenue cannot be explained through the expected funnel journey.",
        "Confirm whether some deals skip demos or whether demo dates are wrong.",
    )
    add_issue(
        "Future visitor or demo dates",
        "Timeliness",
        "visitors, conversations, demos, deals",
        visitors["is_future_visit"].sum()
        + conversations["is_future_conversation"].sum()
        + demos["is_future_demo"].sum()
        + deals["is_future_deal"].sum(),
        "Current-period dashboards can include activity that has not happened yet.",
        "Validate timezone settings and whether test data is mixed with production extracts.",
    )
    add_issue(
        "Closed won deals with null or negative value",
        "Completeness / validity",
        "deals",
        deals["has_invalid_value"].sum(),
        "Won revenue is understated or overstated and cannot be reconciled to the pipeline.",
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
        count_high_intent_without_conversation(frame),
        "Sales may miss qualified buying intent and lose revenue opportunities.",
        "Validate follow-up SLA and check whether conversations are logged in another tool.",
    )

    return pd.DataFrame(issues)


def count_demo_before_conversation(demos, conversations):
    """Count demos scheduled before the conversation that produced them."""
    demo_rows = demos[~demos["is_duplicate_demo_record"]]
    conversation_times = (
        conversations.dropna(subset=["visitor_id", "conversation_started_at"])
        .groupby("visitor_id")["conversation_started_at"]
        .min()
    )
    joined = demo_rows.join(conversation_times, on="visitor_id")
    return int((joined["demo_scheduled_at"] < joined["conversation_started_at"]).sum())


def count_deal_before_demo(deals, demos):
    """Count deals closed before the demo date of the same visitor."""
    demo_dates = (
        demos[~demos["is_duplicate_demo_record"]]
        .dropna(subset=["visitor_id", "demo_scheduled_at"])
        .groupby("visitor_id")["demo_scheduled_at"]
        .min()
    )
    joined = deals.join(demo_dates, on="visitor_id")
    return int(
        (
            joined["close_date"]
            < joined["demo_scheduled_at"].dt.normalize()
        ).sum()
    )


def count_high_intent_without_conversation(frame):
    """Count high-intent reporting visitors with no conversation in the period."""
    visitors = frame["visitors"]
    conversation_ids = set(frame["conversations"]["visitor_id"].dropna())
    high_intent = visitors[visitors["is_high_intent"]]
    return int((~high_intent["visitor_id"].isin(conversation_ids)).sum())


def build_funnel_kpis(frame):
    """Calculate the funnel KPIs from the shared reporting frame."""
    visitors = frame["visitors"]
    conversations = frame["conversations"]
    demos = frame["demos"]
    deals = frame["deals"]

    visitor_count = visitors["visitor_id"].nunique()
    conversation_count = conversations["visitor_id"].nunique()
    demo_scheduled_count = demos["visitor_id"].nunique()
    demo_completed_count = demos.loc[
        demos["demo_status_clean"].eq("Completed"), "visitor_id"
    ].nunique()
    closed_won_count = deals.loc[deals["deal_status"].eq("Closed Won"), "visitor_id"].nunique()
    clean_won_count = deals.loc[
        deals["deal_status"].eq("Closed Won") & deals["revenue_value_clean"].gt(0),
        "visitor_id",
    ].nunique()
    revenue = deals["revenue_value_clean"].sum()

    metrics = pd.DataFrame(
        [
            {"metric": "Visitors", "value": visitor_count},
            {"metric": "Visitors with conversation", "value": conversation_count},
            {"metric": "Visitors with demo scheduled", "value": demo_scheduled_count},
            {"metric": "Visitors with demo completed", "value": demo_completed_count},
            {"metric": "Closed won deals", "value": closed_won_count},
            {"metric": "Closed won deals with valid value", "value": clean_won_count},
            {"metric": "Clean won revenue", "value": revenue},
            {"metric": "Visitor to conversation rate", "value": round(conversation_count / visitor_count, 4)},
            {"metric": "Conversation to demo rate", "value": round(demo_scheduled_count / conversation_count, 4)},
            {"metric": "Demo completion rate", "value": round(demo_completed_count / demo_scheduled_count, 4)},
            {"metric": "Demo to close won rate", "value": round(closed_won_count / demo_completed_count, 4)},
        ]
    )
    return metrics


def build_weekly_recommendations(frame):
    """Weekly funnel trend using the same reporting frame as the KPI output."""
    visitors = frame["visitors"]
    conversations = frame["conversations"]
    demos = frame["demos"]
    deals = frame["deals"]

    funnel = visitors[
        ["visitor_id", "visit_date", "lead_source_clean", "intent_score", "is_high_intent"]
    ].copy()
    funnel["visit_week"] = funnel["visit_date"].dt.to_period("W").astype(str)

    conversation_ids = set(conversations["visitor_id"].dropna())
    demo_ids = set(demos["visitor_id"].dropna())
    # A win is any closed-won deal. Revenue only counts the ones that also
    # carry a usable value, so the two numbers are reported separately.
    closed_won = deals[deals["deal_status"].eq("Closed Won")]
    won_ids = set(closed_won["visitor_id"].dropna())
    won_deals = deals[deals["deal_status"].eq("Closed Won") & deals["revenue_value_clean"].gt(0)]

    funnel["has_conversation"] = funnel["visitor_id"].isin(conversation_ids)
    funnel["has_demo"] = funnel["visitor_id"].isin(demo_ids)
    funnel["is_won"] = funnel["visitor_id"].isin(won_ids)
    funnel["high_intent_with_conversation"] = funnel["is_high_intent"] & funnel["has_conversation"]
    funnel["high_intent_without_followup"] = funnel["is_high_intent"] & ~funnel["has_conversation"]

    revenue_by_visitor = won_deals.groupby("visitor_id", dropna=True)["revenue_value_clean"].sum()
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


def build_lead_source_performance(frame):
    """Funnel performance and revenue by lead source."""
    visitors = frame["visitors"]
    conversations = frame["conversations"]
    demos = frame["demos"]
    deals = frame["deals"]

    funnel = visitors[["visitor_id", "lead_source_clean"]].copy()
    funnel["has_conversation"] = funnel["visitor_id"].isin(set(conversations["visitor_id"].dropna()))
    funnel["has_demo"] = funnel["visitor_id"].isin(set(demos["visitor_id"].dropna()))
    won = deals[deals["deal_status"].eq("Closed Won")]
    funnel["is_closed_won"] = funnel["visitor_id"].isin(set(won["visitor_id"].dropna()))
    revenue_wins = deals[deals["deal_status"].eq("Closed Won") & deals["revenue_value_clean"].gt(0)]
    revenue_by_visitor = revenue_wins.groupby("visitor_id", dropna=True)["revenue_value_clean"].sum()
    funnel["won_revenue"] = funnel["visitor_id"].map(revenue_by_visitor).fillna(0)

    grouped = (
        funnel.groupby("lead_source_clean")
        .agg(
            visitors=("visitor_id", "nunique"),
            visitors_with_conversation=("has_conversation", "sum"),
            visitors_with_demo=("has_demo", "sum"),
            closed_won_deals=("is_closed_won", "sum"),
            won_revenue=("won_revenue", "sum"),
        )
        .reset_index()
        .rename(columns={"lead_source_clean": "lead_source"})
    )
    grouped["visitor_to_conversation_rate"] = np.where(
        grouped["visitors"].gt(0),
        (grouped["visitors_with_conversation"] / grouped["visitors"]).round(4),
        0.0,
    )
    grouped["demo_to_close_won_rate"] = np.where(
        grouped["visitors_with_demo"].gt(0),
        (grouped["closed_won_deals"] / grouped["visitors_with_demo"]).round(4),
        0.0,
    )
    return grouped.sort_values("won_revenue", ascending=False).reset_index(drop=True)


def build_experiment_readout(frame, experiments):
    """Descriptive A/B comparison by variant.

    This is descriptive only. It compares observed outcomes between A and B and
    does not test statistical significance.
    """
    visitors = frame["visitors"]
    visitor_ids = set(visitors["visitor_id"].dropna())

    valid_assignments = experiments[
        experiments["is_valid_variant"] & experiments["visitor_id"].isin(visitor_ids)
    ].copy()

    conversation_ids = set(frame["conversations"]["visitor_id"].dropna())
    demo_ids = set(frame["demos"]["visitor_id"].dropna())
    closed_won = frame["deals"][frame["deals"]["deal_status"].eq("Closed Won")]
    won_ids = set(closed_won["visitor_id"].dropna())
    revenue_wins = frame["deals"][
        frame["deals"]["deal_status"].eq("Closed Won")
        & frame["deals"]["revenue_value_clean"].gt(0)
    ]
    revenue_by_visitor = revenue_wins.groupby("visitor_id", dropna=True)["revenue_value_clean"].sum()

    valid_assignments["has_conversation"] = valid_assignments["visitor_id"].isin(conversation_ids)
    valid_assignments["has_demo"] = valid_assignments["visitor_id"].isin(demo_ids)
    valid_assignments["is_closed_won"] = valid_assignments["visitor_id"].isin(won_ids)
    valid_assignments["won_revenue"] = valid_assignments["visitor_id"].map(revenue_by_visitor).fillna(0)

    # One row per visitor and variant, so every count in the readout is a
    # visitor count and a visitor with two assignments cannot be counted twice.
    per_visitor = (
        valid_assignments.groupby(["variant_clean", "visitor_id"], as_index=False)
        .agg(
            has_conversation=("has_conversation", "max"),
            has_demo=("has_demo", "max"),
            is_closed_won=("is_closed_won", "max"),
            won_revenue=("won_revenue", "max"),
        )
    )

    grouped = (
        per_visitor.groupby("variant_clean")
        .agg(
            assigned_visitors=("visitor_id", "nunique"),
            visitors_with_conversation=("has_conversation", "sum"),
            visitors_with_demo=("has_demo", "sum"),
            closed_won_deals=("is_closed_won", "sum"),
            won_revenue=("won_revenue", "sum"),
        )
        .reset_index()
        .rename(columns={"variant_clean": "variant"})
    )
    grouped["conversation_rate"] = np.where(
        grouped["assigned_visitors"].gt(0),
        (grouped["visitors_with_conversation"] / grouped["assigned_visitors"]).round(4),
        0.0,
    )
    grouped["demo_rate"] = np.where(
        grouped["assigned_visitors"].gt(0),
        (grouped["visitors_with_demo"] / grouped["assigned_visitors"]).round(4),
        0.0,
    )
    grouped["win_rate"] = np.where(
        grouped["assigned_visitors"].gt(0),
        (grouped["closed_won_deals"] / grouped["assigned_visitors"]).round(4),
        0.0,
    )
    grouped["revenue_per_assigned_visitor"] = np.where(
        grouped["assigned_visitors"].gt(0),
        (grouped["won_revenue"] / grouped["assigned_visitors"]).round(2),
        0.0,
    )
    # Excluded assignments are counted per variant: raw rows that named this
    # variant but could not be used. Rows with an unusable variant are not
    # attributed to A or B and are reported in the assignment audit.
    raw_variant_counts = experiments["variant_clean"].value_counts()
    valid_variant_counts = valid_assignments["variant_clean"].value_counts()
    grouped["excluded_assignments"] = [
        int(raw_variant_counts.get(variant, 0)) - int(valid_variant_counts.get(variant, 0))
        for variant in grouped["variant"]
    ]
    return grouped


def build_experiment_assignment_audit(experiments, frame):
    """Explain every experiment assignment that did not make it into the readout.

    The readout can only use an assignment when the variant is A or B and the
    visitor exists inside the reporting window. This output accounts for every
    remaining row, so the numbers add up.
    """
    visitor_ids = set(frame["visitors"]["visitor_id"].dropna())
    raw_rows = len(experiments)

    invalid_variant = int((~experiments["is_valid_variant"]).sum())
    missing_visitor = int(experiments["visitor_id"].isna().sum())
    visitor_outside_window = int(
        (
            experiments["is_valid_variant"]
            & experiments["visitor_id"].notna()
            & ~experiments["visitor_id"].isin(visitor_ids)
        ).sum()
    )
    used = raw_rows - invalid_variant - missing_visitor - visitor_outside_window

    return pd.DataFrame(
        [
            {
                "stage": "Used in the A/B readout",
                "assignment_rows": used,
                "explanation": "Valid A or B variant for a visitor inside the reporting window.",
            },
            {
                "stage": "Excluded, variant outside A/B",
                "assignment_rows": invalid_variant,
                "explanation": "The variant value is not A or B, so the row cannot be read as a treatment group.",
            },
            {
                "stage": "Excluded, missing visitor_id",
                "assignment_rows": missing_visitor,
                "explanation": "Without a visitor_id the assignment cannot be joined to any funnel outcome.",
            },
            {
                "stage": "Excluded, visitor outside the reporting window",
                "assignment_rows": visitor_outside_window,
                "explanation": "The visitor has no row inside the reporting window, so no outcome can be measured.",
            },
        ]
    )


def build_run_metadata(visitors, conversations, demos, deals, experiments, frame):
    """Record the run settings so a reader can reproduce the saved outputs."""
    return pd.DataFrame(
        [
            {"setting": "as_of_date", "value": AS_OF_DATE.strftime("%Y-%m-%d")},
            {"setting": "raw_visitors", "value": len(visitors)},
            {"setting": "raw_conversations", "value": len(conversations)},
            {"setting": "raw_demos", "value": len(demos)},
            {"setting": "raw_deals", "value": len(deals)},
            {"setting": "raw_experiments", "value": len(experiments)},
            {"setting": "reporting_visitors", "value": len(frame["visitors"])},
            {"setting": "reporting_conversations", "value": len(frame["conversations"])},
            {"setting": "reporting_demos", "value": len(frame["demos"])},
            {"setting": "reporting_deals", "value": len(frame["deals"])},
            {"setting": "generator_seed", "value": 42},
            {"setting": "pandas_version", "value": pd.__version__},
            {"setting": "numpy_version", "value": np.__version__},
        ]
    )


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

    frame = build_reporting_frame(visitors, conversations, demos, deals)

    dq_issue_register = build_dq_issue_register(
        visitors, conversations, demos, deals, experiments, frame
    )
    funnel_kpis = build_funnel_kpis(frame)
    weekly_recommendations = build_weekly_recommendations(frame)
    lead_source_performance = build_lead_source_performance(frame)
    experiment_readout = build_experiment_readout(frame, experiments)
    experiment_assignment_audit = build_experiment_assignment_audit(experiments, frame)
    run_metadata = build_run_metadata(
        visitors, conversations, demos, deals, experiments, frame
    )

    profiles.to_csv(OUTPUT_DIR / "data_profile_summary.csv", index=False)
    dq_issue_register.to_csv(OUTPUT_DIR / "dq_issue_register.csv", index=False)
    funnel_kpis.to_csv(OUTPUT_DIR / "funnel_kpis.csv", index=False)
    weekly_recommendations.to_csv(OUTPUT_DIR / "weekly_recommendations.csv", index=False)
    lead_source_performance.to_csv(OUTPUT_DIR / "lead_source_performance.csv", index=False)
    experiment_readout.to_csv(OUTPUT_DIR / "experiment_readout.csv", index=False)
    experiment_assignment_audit.to_csv(
        OUTPUT_DIR / "experiment_assignment_audit.csv", index=False
    )
    run_metadata.to_csv(OUTPUT_DIR / "run_metadata.csv", index=False)
    print("Saved output summaries in data/outputs")


if __name__ == "__main__":
    main()
