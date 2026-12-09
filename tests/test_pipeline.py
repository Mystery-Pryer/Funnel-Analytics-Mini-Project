"""Consistency and reproducibility tests for the funnel project.

Run with:
    python -m pytest tests -q

The tests rebuild the pipeline in a temporary folder and check that the
committed outputs are exactly what the pipeline produces, then check that the
numbers in those outputs agree with each other.
"""

import importlib.util
import shutil
import subprocess
import sys
from pathlib import Path

import numpy as np
import pandas as pd
import pytest

REPO_ROOT = Path(__file__).resolve().parents[1]
OUTPUT_DIR = REPO_ROOT / "data" / "outputs"
RAW_DIR = REPO_ROOT / "data" / "raw"

PIPELINE_SCRIPTS = [
    "generate_funnel_data.py",
    "preprocess_funnel_data.py",
    "analyze_segments.py",
    "generate_followup_alerts.py",
    "generate_ai_agent_tasks.py",
]

OUTPUT_FILES = [
    "funnel_kpis.csv",
    "dq_issue_register.csv",
    "weekly_recommendations.csv",
    "lead_source_performance.csv",
    "experiment_readout.csv",
    "experiment_assignment_audit.csv",
    "data_profile_summary.csv",
    "segment_funnel_performance.csv",
    "weekly_funnel_trend.csv",
    "followup_alerts.csv",
    "ai_agent_tasks.csv",
]


def load_output(name):
    return pd.read_csv(OUTPUT_DIR / name)


def load_pipeline_module():
    path = REPO_ROOT / "scripts" / "preprocess_funnel_data.py"
    spec = importlib.util.spec_from_file_location("preprocess_funnel_data", path)
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


@pytest.fixture(scope="module")
def pipeline():
    return load_pipeline_module()


@pytest.fixture(scope="module")
def rebuilt(tmp_path_factory):
    """Run the whole pipeline in a clean copy of the repository."""
    workspace = tmp_path_factory.mktemp("rebuild")
    shutil.copytree(REPO_ROOT / "scripts", workspace / "scripts")
    (workspace / "data" / "raw").mkdir(parents=True)
    (workspace / "data" / "outputs").mkdir(parents=True)

    for script in PIPELINE_SCRIPTS:
        result = subprocess.run(
            [sys.executable, str(workspace / "scripts" / script)],
            capture_output=True,
            text=True,
            cwd=workspace,
        )
        assert result.returncode == 0, f"{script} failed:\n{result.stderr}"
    return workspace


def normalise_line_endings(raw: bytes) -> bytes:
    """Compare content, not the platform's line ending convention."""
    return raw.replace(b"\r\n", b"\n")


def test_rebuild_is_byte_identical_to_committed_outputs(rebuilt):
    """The committed outputs are exactly what the pipeline produces today."""
    for name in OUTPUT_FILES:
        committed = normalise_line_endings((OUTPUT_DIR / name).read_bytes())
        rebuilt_file = rebuilt / "data" / "outputs" / name
        assert rebuilt_file.exists(), f"{name} was not produced by the pipeline"
        assert normalise_line_endings(rebuilt_file.read_bytes()) == committed, (
            f"{name} differs from a fresh run"
        )


def test_run_metadata_records_the_run(tmp_path_factory):
    """The run metadata describes the run, so it is compared by value."""
    metadata = load_output("run_metadata.csv")
    fields = dict(zip(metadata["setting"], metadata["value"]))
    assert fields["as_of_date"] == "2026-04-30"
    assert int(fields["raw_visitors"]) == 650
    assert int(fields["raw_conversations"]) == 316
    assert int(fields["raw_demos"]) == 150
    assert int(fields["raw_deals"]) == 82
    assert int(fields["raw_experiments"]) == 360
    assert int(fields["reporting_visitors"]) == 642
    assert int(fields["generator_seed"]) == 42


def test_kpi_values_match_the_documented_snapshot():
    kpis = load_output("funnel_kpis.csv")
    expected = {
        "Visitors": 642,
        "Visitors with conversation": 302,
        "Visitors with demo scheduled": 124,
        "Visitors with demo completed": 81,
        "Closed won deals": 26,
        "Closed won deals with valid value": 22,
        "Clean won revenue": 204000,
        "Visitor to conversation rate": 0.4704,
        "Conversation to demo rate": 0.4106,
        "Demo completion rate": 0.6532,
        "Demo to close won rate": 0.3210,
    }
    values = dict(zip(kpis["metric"], kpis["value"]))
    assert set(expected) == set(values), "the KPI list changed"
    for metric, want in expected.items():
        assert values[metric] == pytest.approx(want, rel=1e-9), metric


def test_funnel_stages_are_nested(pipeline):
    """Every funnel stage is a subset of the stage before it."""
    module = pipeline
    tables = {name: module.read_table(name) for name in
              ("visitors", "conversations", "demos", "deals")}
    cleaned = {
        "visitors": module.clean_visitors(tables["visitors"]),
        "conversations": module.clean_conversations(tables["conversations"]),
        "demos": module.clean_demos(tables["demos"]),
        "deals": module.clean_deals(tables["deals"]),
    }
    frame = module.build_reporting_frame(
        cleaned["visitors"],
        cleaned["conversations"],
        cleaned["demos"],
        cleaned["deals"],
    )

    visitors = set(frame["visitors"]["visitor_id"])
    conversations = set(frame["conversations"]["visitor_id"])
    demos = set(frame["demos"]["visitor_id"])
    completed = set(
        frame["demos"].loc[frame["demos"]["demo_status_clean"] == "Completed", "visitor_id"]
    )
    won = set(
        frame["deals"].loc[frame["deals"]["deal_status"] == "Closed Won", "visitor_id"]
    )

    assert conversations <= visitors
    assert demos <= conversations
    assert completed <= demos
    assert won <= completed


def test_weekly_trend_reconciles_with_the_headline_kpis():
    kpis = load_output("funnel_kpis.csv")
    weekly = load_output("weekly_recommendations.csv")
    values = dict(zip(kpis["metric"], kpis["value"]))

    assert weekly["visitors"].sum() == values["Visitors"]
    assert weekly["conversations"].sum() == values["Visitors with conversation"]
    assert weekly["demos"].sum() == values["Visitors with demo scheduled"]
    assert weekly["wins"].sum() == values["Closed won deals"]
    assert weekly["revenue"].sum() == values["Clean won revenue"]

    register = load_output("dq_issue_register.csv")
    counts = dict(zip(register["issue_name"], register["issue_count"]))
    assert weekly["high_intent_no_followup"].sum() == counts[
        "High-intent visitors with no conversation"
    ]


def test_lead_source_totals_reconcile_with_the_headline_kpis():
    kpis = load_output("funnel_kpis.csv")
    lead = load_output("lead_source_performance.csv")
    values = dict(zip(kpis["metric"], kpis["value"]))

    assert lead["visitors"].sum() == values["Visitors"]
    assert lead["visitors_with_conversation"].sum() == values["Visitors with conversation"]
    assert lead["visitors_with_demo"].sum() == values["Visitors with demo scheduled"]
    assert lead["closed_won_deals"].sum() == values["Closed won deals"]
    assert lead["won_revenue"].sum() == values["Clean won revenue"]


def test_every_output_counts_wins_the_same_way():
    """Closed-won counts must mean the same thing in every output file."""
    kpis = load_output("funnel_kpis.csv")
    weekly = load_output("weekly_recommendations.csv")
    lead = load_output("lead_source_performance.csv")
    values = dict(zip(kpis["metric"], kpis["value"]))

    closed_won = values["Closed won deals"]
    assert weekly["wins"].sum() == closed_won
    assert lead["closed_won_deals"].sum() == closed_won
    assert values["Clean won revenue"] == weekly["revenue"].sum()
    assert values["Clean won revenue"] == lead["won_revenue"].sum()
    assert values["Closed won deals with valid value"] <= closed_won


def test_issue_register_covers_every_injected_defect():
    register = load_output("dq_issue_register.csv")
    counts = dict(zip(register["issue_name"], register["issue_count"]))

    expected = {
        "High-intent visitors with no conversation": 82,
        "Missing visitor_id in downstream tables": 23,
        "no_show_flag contradicts demo_status": 22,
        "Non-standard lead source labels": 20,
        "Future visitor or demo dates": 17,
        "Invalid or blank country": 12,
        "Non-approved conversation status values": 12,
        "Non-standard demo status values": 12,
        "Downstream records with no matching visitor": 12,
        "Experiment variants outside A/B": 9,
        "Duplicate demo records": 8,
        "Demo scheduled before its conversation": 6,
        "Deal closed before its demo date": 6,
        "Closed won deals with null or negative value": 5,
        "qualified_flag contradicts conversation_status": 3,
    }
    assert set(expected) == set(counts), "the issue register changed"
    for issue, want in expected.items():
        assert counts[issue] == want, issue


def test_issue_register_has_no_permanent_zero_rows():
    register = load_output("dq_issue_register.csv")
    assert (register["issue_count"] > 0).all(), "a check that never fires is dead weight"
    assert register["issue_name"].is_unique
    assert register["dimension"].notna().all()
    assert register["business_risk"].str.len().gt(0).all()
    assert register["validation_needed"].str.len().gt(0).all()


def test_duplicate_demos_are_removed_by_demo_id():
    raw = pd.read_csv(RAW_DIR / "demos.csv")
    distinct_ids = raw["demo_id"].nunique()
    redundant_rows = len(raw) - distinct_ids
    assert redundant_rows == 8

    register = load_output("dq_issue_register.csv")
    counts = dict(zip(register["issue_name"], register["issue_count"]))
    assert counts["Duplicate demo records"] == redundant_rows


def test_reporting_cutoff_is_applied_to_the_kpi_population(pipeline):
    module = pipeline
    assert str(module.AS_OF_DATE.date()) == "2026-04-30"

    kpis = load_output("funnel_kpis.csv")
    values = dict(zip(kpis["metric"], kpis["value"]))
    visitors = module.read_table("visitors")
    future_visitors = int((pd.to_datetime(visitors["visit_date"]) > module.AS_OF_DATE).sum())
    assert values["Visitors"] == len(visitors) - future_visitors


def test_segment_analysis_partitions_the_reporting_population():
    """Every segment view must describe the same population as the KPIs."""
    kpis = load_output("funnel_kpis.csv")
    segments = load_output("segment_funnel_performance.csv")
    values = dict(zip(kpis["metric"], kpis["value"]))

    expected = {
        "visitors": values["Visitors"],
        "visitors_with_conversation": values["Visitors with conversation"],
        "visitors_with_demo": values["Visitors with demo scheduled"],
        "closed_won_deals": values["Closed won deals"],
        "won_revenue": values["Clean won revenue"],
    }

    assert set(segments["segment_type"]) == {
        "device_type",
        "page_viewed",
        "intent_band",
        "country",
    }
    for segment_type, group in segments.groupby("segment_type"):
        for column, want in expected.items():
            assert group[column].sum() == want, f"{segment_type}.{column}"


def test_segment_rates_agree_with_the_counts_in_the_same_row():
    segments = load_output("segment_funnel_performance.csv")
    for row in segments.itertuples():
        if row.visitors:
            assert row.visitor_to_conversation_rate == pytest.approx(
                round(row.visitors_with_conversation / row.visitors, 4), rel=1e-9
            )
        if row.visitors_with_demo:
            assert row.demo_to_close_won_rate == pytest.approx(
                round(row.closed_won_deals / row.visitors_with_demo, 4), rel=1e-9
            )


def test_weekly_trend_reconciles_with_the_headline_kpis():
    kpis = load_output("funnel_kpis.csv")
    trend = load_output("weekly_funnel_trend.csv")
    values = dict(zip(kpis["metric"], kpis["value"]))

    assert trend["visitors"].sum() == values["Visitors"]
    assert trend["conversations"].sum() == values["Visitors with conversation"]
    assert trend["demos"].sum() == values["Visitors with demo scheduled"]
    assert trend["wins"].sum() == values["Closed won deals"]
    assert trend["revenue"].sum() == values["Clean won revenue"]

    weekly = load_output("weekly_recommendations.csv")
    assert list(trend["visit_week"]) == list(weekly["visit_week"])


def test_weekly_change_columns_are_defined_only_where_they_mean_something():
    """A percent change from zero is undefined, not infinite."""
    trend = load_output("weekly_funnel_trend.csv")

    # the first week has no previous week
    assert pd.isna(trend["visitors_change_pct"].iloc[0])
    assert pd.isna(trend["revenue_change_pct"].iloc[0])

    # every later week has a visitor count, so the visitor change is defined
    later = trend.iloc[1:]
    assert later["visitors_change_pct"].notna().all()
    assert later["visitors_change_pct"].map(np.isfinite).all()

    # a revenue change is only defined when the previous week had revenue
    previous_revenue = trend["revenue"].shift(1)
    undefined = previous_revenue.eq(0) | previous_revenue.isna()
    assert trend.loc[undefined, "revenue_change_pct"].isna().all()
    defined = ~undefined
    assert trend.loc[defined, "revenue_change_pct"].notna().all()
    assert trend.loc[defined, "revenue_change_pct"].map(np.isfinite).all()


def test_experiment_readout_excludes_invalid_assignments():
    experiment = load_output("experiment_readout.csv")
    assert set(experiment["variant"]) == {"A", "B"}
    assert (experiment["excluded_assignments"] > 0).all()
    raw = pd.read_csv(RAW_DIR / "experiments.csv")
    invalid_variant = int((~raw["variant"].isin(["A", "B"])).sum())

    # every raw assignment row is accounted for exactly once
    audit = load_output("experiment_assignment_audit.csv")
    assert audit["assignment_rows"].sum() == len(raw)
    stages = dict(zip(audit["stage"], audit["assignment_rows"]))
    assert stages["Excluded, variant outside A/B"] == invalid_variant
    assert stages["Used in the A/B readout"] == experiment["assigned_visitors"].sum()
    assert experiment["excluded_assignments"].sum() == (
        stages["Excluded, missing visitor_id"]
        + stages["Excluded, visitor outside the reporting window"]
    )

    kpis = load_output("funnel_kpis.csv")
    values = dict(zip(kpis["metric"], kpis["value"]))
    # the readout only covers experiment-assigned visitors, so its revenue is
    # a part of the funnel revenue, not the whole of it
    assert 0 < experiment["won_revenue"].sum() <= values["Clean won revenue"]
