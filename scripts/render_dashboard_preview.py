"""Render the dashboard preview image from the pipeline outputs.

The interactive version of this dashboard is the Power BI project in
power_bi/. This script draws the same views straight from data/outputs so the
image that ships with the repository can never drift from the numbers the
pipeline produces.

Usage:
    python scripts/render_dashboard_preview.py
"""

from pathlib import Path

import matplotlib

matplotlib.use("Agg")

import matplotlib.dates as mdates
import matplotlib.pyplot as plt
import pandas as pd
from matplotlib.gridspec import GridSpec
from matplotlib.patches import Patch

REPO_ROOT = Path(__file__).resolve().parent.parent
OUTPUT_DIR = REPO_ROOT / "data" / "outputs"
IMAGE_PATH = REPO_ROOT / "power_bi" / "dashboard.png"

REPORTING_CUTOFF = "2026-04-30"

BLUE = "#1f6feb"
LIGHT = "#eef3fb"
TEXT = "#1b1f24"
MUTED = "#5b6572"
GRID = "#d7dee8"

CARD_METRICS = [
    ("Visitors", "Visitors"),
    ("Conversations", "Visitors with conversation"),
    ("Demos Scheduled", "Visitors with demo scheduled"),
    ("Demos Completed", "Visitors with demo completed"),
    ("Closed Won", "Closed won deals"),
    ("Clean Revenue", "Clean won revenue"),
]

FUNNEL_STEPS = [
    ("Visitors", "Visitors"),
    ("Conversations", "Visitors with conversation"),
    ("Demos scheduled", "Visitors with demo scheduled"),
    ("Demos completed", "Visitors with demo completed"),
    ("Closed won", "Closed won deals"),
]

SHORT_ISSUE = {
    "High-intent visitors with no conversation": "High-intent no follow-up",
    "Missing visitor_id in downstream tables": "Missing visitor_id",
    "Downstream records with no matching visitor": "No matching visitor",
    "Invalid or blank country": "Invalid country",
    "Non-standard lead source labels": "Lead source labels",
    "Non-approved conversation status values": "Conversation status",
    "Non-standard demo status values": "Demo status values",
    "Duplicate demo records": "Duplicate demo records",
    "no_show_flag contradicts demo_status": "no_show contradiction",
    "qualified_flag contradicts conversation_status": "qualified_flag conflict",
    "Demo scheduled before its conversation": "Demo before conversation",
    "Deal closed before its demo date": "Deal before demo",
    "Future visitor or demo dates": "Future dates",
    "Closed won deals with null or negative value": "Won deals bad value",
    "Experiment variants outside A/B": "Bad experiment variant",
}


def load(name):
    return pd.read_csv(OUTPUT_DIR / f"{name}.csv")


def kpi_value(kpis, metric):
    row = kpis.loc[kpis["metric"] == metric]
    return float(row["value"].iloc[0]) if len(row) else float("nan")


def format_card(value, metric):
    if metric == "Clean won revenue":
        return f"${value / 1000:,.0f}K"
    if value >= 1000:
        return f"{value:,.0f}"
    return f"{value:,.2f}".rstrip("0").rstrip(".")


def draw_cards(fig, gs, kpis):
    for index, (label, metric) in enumerate(CARD_METRICS):
        ax = fig.add_subplot(gs[0, index])
        ax.set_facecolor(LIGHT)
        for spine in ax.spines.values():
            spine.set_edgecolor(GRID)
        ax.set_xticks([])
        ax.set_yticks([])
        value = kpi_value(kpis, metric)
        ax.text(
            0.5,
            0.64,
            format_card(value, metric),
            ha="center",
            va="center",
            fontsize=17,
            color=TEXT,
            fontweight="bold",
        )
        ax.text(0.5, 0.25, label, ha="center", va="center", fontsize=8.5, color=MUTED)


def draw_funnel(fig, gs, kpis):
    ax = fig.add_subplot(gs[1, 0])
    values = [kpi_value(kpis, metric) for _, metric in FUNNEL_STEPS]
    labels = [label for label, _ in FUNNEL_STEPS]
    positions = range(len(values))
    ax.barh(positions, values, color=BLUE, height=0.6)
    ax.set_yticks(list(positions))
    ax.set_yticklabels(labels, fontsize=8.5)
    ax.invert_yaxis()
    ax.set_title("Funnel Progression", fontsize=11.5, color=TEXT, loc="left", pad=10)
    ax.grid(axis="x", color=GRID, linewidth=0.6)
    ax.set_axisbelow(True)
    for spine in ("top", "right", "left"):
        ax.spines[spine].set_visible(False)
    ax.tick_params(axis="x", labelsize=8, colors=MUTED)
    ax.set_xlabel("Visitors", fontsize=8.5, color=MUTED)


def draw_weekly_gap(fig, gs, weekly):
    ax = fig.add_subplot(gs[1, 1])
    ax.bar(weekly["week_start"], weekly["high_intent_no_followup"], color=BLUE, width=6)
    ax.set_title(
        "Weekly Follow-Up Gap", fontsize=11.5, color=TEXT, loc="left", pad=10
    )
    ax.grid(axis="y", color=GRID, linewidth=0.6)
    ax.set_axisbelow(True)
    for spine in ("top", "right"):
        ax.spines[spine].set_visible(False)
    ax.tick_params(labelsize=8, colors=MUTED)
    ax.xaxis.set_major_locator(mdates.WeekdayLocator(byweekday=mdates.MO, interval=6))
    ax.xaxis.set_major_formatter(mdates.DateFormatter("%d %b"))
    ax.set_xlabel("Week starting", fontsize=8.5, color=MUTED)
    ax.set_ylabel("High-intent visitors without a conversation", fontsize=8.5, color=MUTED)


def draw_quality(fig, gs, register):
    ax = fig.add_subplot(gs[1, 2])
    ordered = register.sort_values("issue_count", ascending=True).tail(10)
    names = [SHORT_ISSUE.get(name, name) for name in ordered["issue_name"]]
    ax.barh(names, ordered["issue_count"], color=BLUE, height=0.62)
    ax.set_title("Data Quality Issues", fontsize=11.5, color=TEXT, loc="left", pad=10)
    ax.grid(axis="x", color=GRID, linewidth=0.6)
    ax.set_axisbelow(True)
    for spine in ("top", "right", "left"):
        ax.spines[spine].set_visible(False)
    ax.tick_params(axis="y", labelsize=8.5, colors=MUTED)
    ax.tick_params(axis="x", labelsize=8, colors=MUTED)


def draw_segment_conversion(fig, gs, segments):
    """Conversion rate by segment, for the two segment views that matter most."""
    ax = fig.add_subplot(gs[3, slice(0, 3)])
    view = segments[
        segments["segment_type"].isin(["intent_band", "page_viewed"])
    ].copy()
    view["order"] = view["segment_type"].map({"intent_band": 0, "page_viewed": 1})
    view = view.sort_values(["order", "visitor_to_conversation_rate"])

    colours = {"intent_band": "#1f6feb", "page_viewed": "#7aa7e8"}
    ax.barh(
        view["segment_value"],
        view["visitor_to_conversation_rate"],
        color=[colours[t] for t in view["segment_type"]],
        height=0.62,
    )
    ax.set_title(
        "Conversion Rate by Segment", fontsize=11.5, color=TEXT, loc="left", pad=10
    )
    ax.grid(axis="x", color=GRID, linewidth=0.6)
    ax.set_axisbelow(True)
    for spine in ("top", "right", "left"):
        ax.spines[spine].set_visible(False)
    ax.tick_params(axis="y", labelsize=8, colors=MUTED)
    ax.tick_params(axis="x", labelsize=8, colors=MUTED)
    ax.xaxis.set_major_formatter(matplotlib.ticker.PercentFormatter(1.0))
    ax.set_xlabel("Visitor to conversation rate", fontsize=8.5, color=MUTED)
    ax.legend(
        handles=[
            Patch(facecolor=colours["intent_band"], label="Intent band"),
            Patch(facecolor=colours["page_viewed"], label="Landing page"),
        ],
        loc="lower right",
        bbox_to_anchor=(1.0, 1.0),
        ncol=2,
        frameon=False,
        fontsize=8,
    )


def draw_weekly_conversion(fig, gs, trend):
    """Weekly stage conversion rates from the trend analysis."""
    ax = fig.add_subplot(gs[3, slice(3, 6)])
    weeks = pd.to_datetime(
        trend["visit_week"].str.split("/").str[0], errors="coerce"
    )
    ax.plot(
        weeks,
        trend["visitor_to_conversation_rate"],
        color=BLUE,
        marker="o",
        markersize=3.5,
        linewidth=1.8,
        label="Visitor to conversation",
    )
    ax.plot(
        weeks,
        trend["demo_to_close_won_rate"],
        color="#e07b39",
        marker="o",
        markersize=3.5,
        linewidth=1.8,
        label="Demo to closed won",
    )
    ax.set_title(
        "Weekly Conversion Trend", fontsize=11.5, color=TEXT, loc="left", pad=10
    )
    ax.grid(axis="y", color=GRID, linewidth=0.6)
    ax.set_axisbelow(True)
    for spine in ("top", "right"):
        ax.spines[spine].set_visible(False)
    ax.tick_params(labelsize=8, colors=MUTED)
    ax.yaxis.set_major_formatter(matplotlib.ticker.PercentFormatter(1.0))
    ax.xaxis.set_major_locator(mdates.WeekdayLocator(byweekday=mdates.MO, interval=4))
    ax.xaxis.set_major_formatter(mdates.DateFormatter("%d %b"))
    ax.set_ylabel("Rate", fontsize=8.5, color=MUTED)
    ax.legend(loc="lower right", frameon=False, fontsize=8)


def draw_text_table(fig, gs, position, title, headers, rows, align_right_from=1):
    """Draw a table as aligned monospace text so the font size stays readable."""
    ax = fig.add_subplot(gs[position])
    ax.axis("off")
    ax.set_title(title, fontsize=11.5, color=TEXT, loc="left", pad=10)

    widths = []
    for index, header in enumerate(headers):
        width = len(header)
        for row in rows:
            width = max(width, len(str(row[index])))
        widths.append(width)

    def line(cells):
        parts = []
        for index, cell in enumerate(cells):
            text = str(cell)
            if index >= align_right_from:
                parts.append(text.rjust(widths[index]))
            else:
                parts.append(text.ljust(widths[index]))
        return "  ".join(parts)

    lines = [line(headers)] + [line(row) for row in rows]
    total_chars = sum(widths) + 2 * (len(widths) - 1)

    figure_width_in = fig.get_size_inches()[0]
    axes_fraction = gs[position].get_position(fig).width
    available_points = figure_width_in * 72 * axes_fraction
    font_size = min(9.0, max(5.0, available_points / (total_chars * 0.62)))

    top = 0.94
    step = min(top / max(len(lines), 1), 0.055)
    for index, text in enumerate(lines):
        ax.text(
            0.0,
            top - index * step,
            text,
            ha="left",
            va="top",
            family="monospace",
            fontsize=font_size,
            color=MUTED if index == 0 else TEXT,
            fontweight="bold" if index == 0 else "normal",
        )
    return ax


def main():
    kpis = load("funnel_kpis")
    weekly = load("weekly_recommendations")
    register = load("dq_issue_register")
    lead = load("lead_source_performance")
    experiment = load("experiment_readout")
    segments = load("segment_funnel_performance")
    trend = load("weekly_funnel_trend")

    weekly = weekly.sort_values("visit_week")
    weekly["week_start"] = pd.to_datetime(
        weekly["visit_week"].str.split("/").str[0], errors="coerce"
    )

    fig = plt.figure(figsize=(16, 16.5), facecolor="white")
    grid = GridSpec(
        5,
        6,
        figure=fig,
        height_ratios=[0.8, 1.85, 1.5, 1.55, 1.55],
        hspace=0.45,
        wspace=1.25,
        left=0.085,
        right=0.98,
        top=0.945,
        bottom=0.03,
    )

    fig.text(
        0.085,
        0.965,
        "SaaS Funnel Quality & Revenue Dashboard",
        fontsize=21,
        color=TEXT,
        fontweight="bold",
    )
    fig.text(
        0.085,
        0.944,
        "Visitor -> Conversation -> Demo -> Close   |   reporting cutoff "
        f"{REPORTING_CUTOFF}",
        fontsize=10.5,
        color=MUTED,
    )

    draw_cards(fig, grid, kpis)
    draw_funnel(fig, grid, kpis)
    draw_weekly_gap(fig, grid, weekly)
    draw_quality(fig, grid, register)
    draw_segment_conversion(fig, grid, segments)
    draw_weekly_conversion(fig, grid, trend)

    draw_text_table(
        fig,
        grid,
        (2, slice(0, 3)),
        "Weekly Recommendations",
        ["Week", "No follow-up", "Demos", "Wins", "Revenue"],
        [
            [
                row.visit_week,
                f"{int(row.high_intent_no_followup)}",
                f"{int(row.demos)}",
                f"{int(row.wins)}",
                f"{int(row.revenue):,}",
            ]
            for row in weekly.itertuples()
        ],
    )

    draw_text_table(
        fig,
        grid,
        (2, slice(3, 6)),
        "Lead Source Performance",
        ["Lead source", "Visitors", "Conv.", "Demos", "Won", "Revenue", "Conv. rate"],
        [
            [
                row.lead_source,
                f"{int(row.visitors)}",
                f"{int(row.visitors_with_conversation)}",
                f"{int(row.visitors_with_demo)}",
                f"{int(row.closed_won_deals)}",
                f"{int(row.won_revenue):,}",
                f"{row.visitor_to_conversation_rate:.1%}",
            ]
            for row in lead.sort_values("visitors", ascending=False).itertuples()
        ],
    )

    draw_text_table(
        fig,
        grid,
        (4, slice(0, 3)),
        "A/B Experiment Readout",
        ["Variant", "Assigned", "Conv.", "Demos", "Won", "Revenue", "Win rate"],
        [
            [
                row.variant,
                f"{int(row.assigned_visitors)}",
                f"{int(row.visitors_with_conversation)}",
                f"{int(row.visitors_with_demo)}",
                f"{int(row.closed_won_deals)}",
                f"{int(row.won_revenue):,}",
                f"{row.win_rate:.2%}",
            ]
            for row in experiment.itertuples()
        ],
    )

    draw_text_table(
        fig,
        grid,
        (4, slice(3, 6)),
        "Data Quality Issue Register",
        ["Issue", "Dimension", "Rows"],
        [
            [
                SHORT_ISSUE.get(row.issue_name, row.issue_name),
                row.dimension,
                f"{int(row.issue_count)}",
            ]
            for row in register.sort_values("issue_count", ascending=False).itertuples()
        ],
    )

    fig.text(
        0.085,
        0.012,
        "Rendered from data/outputs by scripts/render_dashboard_preview.py. "
        "The interactive dashboard is the Power BI project in power_bi/.",
        fontsize=8,
        color=MUTED,
    )

    IMAGE_PATH.parent.mkdir(parents=True, exist_ok=True)
    fig.savefig(IMAGE_PATH, dpi=100, facecolor="white")
    print(f"wrote {IMAGE_PATH}")


if __name__ == "__main__":
    main()
