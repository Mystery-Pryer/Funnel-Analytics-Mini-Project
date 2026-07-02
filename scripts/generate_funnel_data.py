"""
Generate synthetic SaaS funnel data for a beginner data quality portfolio project.

The dataset simulates this funnel:
Visitor -> Conversation -> Demo -> Close

The script intentionally injects realistic data quality issues so the project can
practice profiling, SQL checks, pandas cleaning, and business interpretation.
No credentials, real customer data, or external systems are used.
"""

from pathlib import Path
import random
from datetime import datetime, timedelta

import numpy as np
import pandas as pd


SEED = 42
BASE_DIR = Path(__file__).resolve().parents[1]
RAW_DIR = BASE_DIR / "data" / "raw"

random.seed(SEED)
np.random.seed(SEED)


def random_datetime(start, end):
    """Return a random datetime between start and end."""
    total_seconds = int((end - start).total_seconds())
    return start + timedelta(seconds=random.randint(0, total_seconds))


def choose_with_weights(options, weights):
    return random.choices(options, weights=weights, k=1)[0]


def build_reference_tables():
    sales_reps = pd.DataFrame(
        [
            {"rep_id": "REP001", "rep_name": "Maya Chen", "region": "North America", "team": "Inbound"},
            {"rep_id": "REP002", "rep_name": "Omar Haddad", "region": "Middle East", "team": "Inbound"},
            {"rep_id": "REP003", "rep_name": "Priya Shah", "region": "Europe", "team": "Outbound"},
            {"rep_id": "REP004", "rep_name": "Daniel Brooks", "region": "North America", "team": "Outbound"},
            {"rep_id": "REP005", "rep_name": "Sara Alvarez", "region": "Latin America", "team": "Inbound"},
        ]
    )

    lead_sources = pd.DataFrame(
        [
            {"lead_source": "Organic Search", "source_category": "Inbound", "monthly_budget_usd": 0},
            {"lead_source": "Paid Search", "source_category": "Paid", "monthly_budget_usd": 12000},
            {"lead_source": "LinkedIn Ads", "source_category": "Paid", "monthly_budget_usd": 9000},
            {"lead_source": "Referral", "source_category": "Partner", "monthly_budget_usd": 1500},
            {"lead_source": "Webinar", "source_category": "Campaign", "monthly_budget_usd": 5000},
            {"lead_source": "Direct", "source_category": "Inbound", "monthly_budget_usd": 0},
        ]
    )

    return sales_reps, lead_sources


def build_visitors(n_visitors, lead_sources):
    start = datetime(2026, 1, 1, 8, 0, 0)
    end = datetime(2026, 3, 31, 18, 0, 0)
    countries = ["United States", "United Kingdom", "United Arab Emirates", "India", "Canada", "Germany"]
    devices = ["Desktop", "Mobile", "Tablet"]
    pages = ["/", "/pricing", "/demo", "/ai-agent-builder", "/case-studies", "/docs"]

    rows = []
    for i in range(1, n_visitors + 1):
        source = choose_with_weights(
            lead_sources["lead_source"].tolist(),
            [25, 18, 12, 15, 14, 16],
        )
        page = choose_with_weights(pages, [18, 24, 22, 16, 12, 8])
        base_intent = {
            "/": 30,
            "/pricing": 68,
            "/demo": 82,
            "/ai-agent-builder": 72,
            "/case-studies": 55,
            "/docs": 45,
        }[page]
        intent_score = int(np.clip(np.random.normal(base_intent, 14), 1, 100))
        visit_dt = random_datetime(start, end)

        rows.append(
            {
                "visitor_id": f"VIS{i:05d}",
                "session_id": f"SES{100000 + i}",
                "visit_date": visit_dt.strftime("%Y-%m-%d %H:%M:%S"),
                "lead_source": source,
                "country": choose_with_weights(countries, [42, 14, 12, 12, 10, 10]),
                "device_type": choose_with_weights(devices, [62, 31, 7]),
                "page_viewed": page,
                "intent_score": intent_score,
            }
        )

    visitors = pd.DataFrame(rows)

    # Dirty injection: invalid country and blank country break geographic reporting.
    for idx in random.sample(list(visitors.index), 12):
        visitors.at[idx, "country"] = random.choice(["Atlantis", "N/A", "", " "])

    # Dirty injection: inconsistent lead source casing breaks grouping and joins to reference data.
    for idx in random.sample(list(visitors.index), 20):
        visitors.at[idx, "lead_source"] = random.choice(
            ["paid search", "PAID SEARCH", "organic search", "Linkedin Ads", " referral "]
        )

    # Dirty injection: future dates can make weekly funnel reporting misleading.
    for idx in random.sample(list(visitors.index), 8):
        future_date = random_datetime(datetime(2026, 8, 1), datetime(2026, 8, 20))
        visitors.at[idx, "visit_date"] = future_date.strftime("%Y-%m-%d %H:%M:%S")

    return visitors


def build_conversations(visitors, sales_reps):
    statuses = ["Started", "Qualified", "Disqualified", "Unresponsive"]
    rows = []
    eligible = visitors[visitors["intent_score"] >= 35].sample(310, random_state=SEED)

    for i, visitor in enumerate(eligible.itertuples(index=False), start=1):
        visit_dt = pd.to_datetime(visitor.visit_date)
        conv_dt = visit_dt + timedelta(hours=random.randint(1, 96))
        status = choose_with_weights(statuses, [22, 45, 18, 15])

        rows.append(
            {
                "conversation_id": f"CONV{i:05d}",
                "visitor_id": visitor.visitor_id,
                "conversation_started_at": conv_dt.strftime("%Y-%m-%d %H:%M:%S"),
                "rep_id": random.choice(sales_reps["rep_id"].tolist()),
                "conversation_status": status,
                "qualified_flag": status == "Qualified",
            }
        )

    conversations = pd.DataFrame(rows)

    # Dirty injection: missing visitor_id in downstream table breaks funnel linkage.
    for idx in random.sample(list(conversations.index), 8):
        conversations.at[idx, "visitor_id"] = np.nan

    # Dirty injection: conversations with no matching visitor indicate orphan records or integration issues.
    orphan_rows = []
    for j in range(1, 7):
        orphan_rows.append(
            {
                "conversation_id": f"CONV_ORPHAN_{j:02d}",
                "visitor_id": f"VIS_MISSING_{j:02d}",
                "conversation_started_at": random_datetime(datetime(2026, 2, 1), datetime(2026, 2, 10)).strftime(
                    "%Y-%m-%d %H:%M:%S"
                ),
                "rep_id": random.choice(sales_reps["rep_id"].tolist()),
                "conversation_status": "Qualified",
                "qualified_flag": True,
            }
        )
    conversations = pd.concat([conversations, pd.DataFrame(orphan_rows)], ignore_index=True)

    # Dirty injection: non-approved conversation statuses break consistent qualification reporting.
    for idx in random.sample(list(conversations.index), 12):
        conversations.at[idx, "conversation_status"] = random.choice(["qualified", "QUALIFIED", "booked", "Pending"])

    return conversations


def build_demos(conversations):
    qualified = conversations[conversations["qualified_flag"] == True].copy()
    qualified = qualified.dropna(subset=["visitor_id"])
    qualified = qualified.sample(min(170, len(qualified)), random_state=SEED)

    rows = []
    for i, conv in enumerate(qualified.itertuples(index=False), start=1):
        conv_dt = pd.to_datetime(conv.conversation_started_at)
        scheduled_dt = conv_dt + timedelta(days=random.randint(1, 12), hours=random.randint(0, 6))
        completed_dt = scheduled_dt + timedelta(hours=random.randint(1, 3))
        status = choose_with_weights(["Completed", "No Show", "Cancelled"], [68, 20, 12])
        if status != "Completed":
            completed_value = pd.NaT
        else:
            completed_value = completed_dt

        rows.append(
            {
                "demo_id": f"DEMO{i:05d}",
                "visitor_id": conv.visitor_id,
                "demo_scheduled_at": scheduled_dt.strftime("%Y-%m-%d %H:%M:%S"),
                "demo_completed_at": "" if pd.isna(completed_value) else completed_value.strftime("%Y-%m-%d %H:%M:%S"),
                "demo_status": status,
                "no_show_flag": status == "No Show",
            }
        )

    demos = pd.DataFrame(rows)

    # Dirty injection: missing visitor_id in demos prevents full funnel conversion tracking.
    for idx in random.sample(list(demos.index), 6):
        demos.at[idx, "visitor_id"] = np.nan

    # Dirty injection: demo scheduled before conversation suggests timestamp or workflow order errors.
    bad_order = conversations.dropna(subset=["visitor_id"]).sample(7, random_state=17)
    extra_rows = []
    start_id = len(demos) + 1
    for offset, conv in enumerate(bad_order.itertuples(index=False), start=0):
        conv_dt = pd.to_datetime(conv.conversation_started_at)
        scheduled_dt = conv_dt - timedelta(days=random.randint(1, 5))
        extra_rows.append(
            {
                "demo_id": f"DEMO{start_id + offset:05d}",
                "visitor_id": conv.visitor_id,
                "demo_scheduled_at": scheduled_dt.strftime("%Y-%m-%d %H:%M:%S"),
                "demo_completed_at": (scheduled_dt + timedelta(hours=1)).strftime("%Y-%m-%d %H:%M:%S"),
                "demo_status": "Completed",
                "no_show_flag": False,
            }
        )
    demos = pd.concat([demos, pd.DataFrame(extra_rows)], ignore_index=True)

    # Dirty injection: inconsistent demo status labels require standardization before KPI use.
    for idx in random.sample(list(demos.index), 22):
        demos.at[idx, "demo_status"] = random.choice(["completed", "done", "No Show", "no_show", "missed", "Cancelled"])

    # Dirty injection: duplicate demo records can inflate demo volume and conversion rates.
    duplicate_rows = demos.sample(8, random_state=22).copy()
    demos = pd.concat([demos, duplicate_rows], ignore_index=True)

    # Dirty injection: no_show_flag contradicts demo_status and needs rule-based validation.
    for idx in random.sample(list(demos.index), 10):
        demos.at[idx, "no_show_flag"] = not bool(demos.at[idx, "no_show_flag"])

    # Dirty injection: future demo dates can distort current pipeline views.
    for idx in random.sample(list(demos.index), 6):
        demos.at[idx, "demo_scheduled_at"] = random_datetime(datetime(2026, 9, 1), datetime(2026, 9, 10)).strftime(
            "%Y-%m-%d %H:%M:%S"
        )

    return demos


def build_deals(demos):
    completed_demos = demos[demos["demo_status"].astype(str).str.lower().isin(["completed", "done"])].copy()
    completed_demos = completed_demos.dropna(subset=["visitor_id"]).drop_duplicates(subset=["visitor_id"])
    completed_demos = completed_demos.sample(min(82, len(completed_demos)), random_state=SEED)

    rows = []
    for i, demo in enumerate(completed_demos.itertuples(index=False), start=1):
        scheduled_dt = pd.to_datetime(demo.demo_scheduled_at)
        status = choose_with_weights(["Closed Won", "Closed Lost", "Open"], [38, 42, 20])
        close_dt = scheduled_dt + timedelta(days=random.randint(2, 25))
        value = 0 if status != "Closed Won" else random.choice([2400, 4800, 7200, 12000, 18000, 24000])

        rows.append(
            {
                "deal_id": f"DEAL{i:05d}",
                "visitor_id": demo.visitor_id,
                "close_date": close_dt.strftime("%Y-%m-%d"),
                "deal_status": status,
                "deal_value": value,
            }
        )

    deals = pd.DataFrame(rows)

    won_idx = deals[deals["deal_status"] == "Closed Won"].index.tolist()

    # Dirty injection: null deal values for closed won deals understate revenue.
    for idx in random.sample(won_idx, min(5, len(won_idx))):
        deals.at[idx, "deal_value"] = np.nan

    # Dirty injection: negative deal values indicate refund logic, manual entry, or pipeline errors to investigate.
    for idx in random.sample(list(deals.index), 5):
        deals.at[idx, "deal_value"] = -random.choice([500, 1200, 2500])

    # Dirty injection: close_date before demo date violates funnel chronology.
    for idx in random.sample(list(deals.index), 6):
        visitor_id = deals.at[idx, "visitor_id"]
        matching_demo = demos[demos["visitor_id"] == visitor_id].head(1)
        if not matching_demo.empty:
            demo_dt = pd.to_datetime(matching_demo.iloc[0]["demo_scheduled_at"])
            deals.at[idx, "close_date"] = (demo_dt - timedelta(days=random.randint(1, 4))).strftime("%Y-%m-%d")

    # Dirty injection: missing visitor_id in deals blocks attribution to visitor source and journey.
    for idx in random.sample(list(deals.index), 4):
        deals.at[idx, "visitor_id"] = np.nan

    return deals


def build_experiments(visitors):
    sample_visitors = visitors.sample(360, random_state=SEED)
    rows = []
    for i, visitor in enumerate(sample_visitors.itertuples(index=False), start=1):
        rows.append(
            {
                "experiment_id": f"EXP{i:05d}",
                "visitor_id": visitor.visitor_id,
                "variant": random.choice(["A", "B"]),
                "experiment_name": "homepage_demo_cta_test",
                "assigned_at": pd.to_datetime(visitor.visit_date).strftime("%Y-%m-%d %H:%M:%S"),
            }
        )

    experiments = pd.DataFrame(rows)

    # Dirty injection: variants outside A/B should be excluded or remediated before experiment readout.
    for idx in random.sample(list(experiments.index), 9):
        experiments.at[idx, "variant"] = random.choice(["C", "control", "", "Beta"])

    # Dirty injection: missing visitor_id prevents experiment-to-funnel attribution.
    for idx in random.sample(list(experiments.index), 5):
        experiments.at[idx, "visitor_id"] = np.nan

    return experiments


def main():
    RAW_DIR.mkdir(parents=True, exist_ok=True)

    sales_reps, lead_sources = build_reference_tables()
    visitors = build_visitors(n_visitors=650, lead_sources=lead_sources)
    conversations = build_conversations(visitors, sales_reps)
    demos = build_demos(conversations)
    deals = build_deals(demos)
    experiments = build_experiments(visitors)

    tables = {
        "visitors": visitors,
        "conversations": conversations,
        "demos": demos,
        "deals": deals,
        "experiments": experiments,
        "sales_reps": sales_reps,
        "lead_sources": lead_sources,
    }

    for table_name, df in tables.items():
        output_path = RAW_DIR / f"{table_name}.csv"
        df.to_csv(output_path, index=False)
        print(f"Saved {len(df):>4} rows -> {output_path.relative_to(BASE_DIR)}")


if __name__ == "__main__":
    main()
