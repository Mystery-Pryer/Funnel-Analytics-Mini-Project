/*
Create tables for the synthetic SaaS funnel project.

These definitions are intentionally portable beginner SQL. Data can be loaded
from the CSV files in data/raw or data/clean depending on the exercise.
*/

DROP TABLE IF EXISTS deals;
DROP TABLE IF EXISTS demos;
DROP TABLE IF EXISTS conversations;
DROP TABLE IF EXISTS experiments;
DROP TABLE IF EXISTS visitors;
DROP TABLE IF EXISTS sales_reps;
DROP TABLE IF EXISTS lead_sources;

CREATE TABLE visitors (
    visitor_id VARCHAR(20),
    session_id VARCHAR(30),
    visit_date TIMESTAMP,
    lead_source VARCHAR(100),
    country VARCHAR(100),
    device_type VARCHAR(50),
    page_viewed VARCHAR(100),
    intent_score INTEGER
);

CREATE TABLE conversations (
    conversation_id VARCHAR(30),
    visitor_id VARCHAR(20),
    conversation_started_at TIMESTAMP,
    rep_id VARCHAR(20),
    conversation_status VARCHAR(50),
    qualified_flag BOOLEAN
);

CREATE TABLE demos (
    demo_id VARCHAR(30),
    visitor_id VARCHAR(20),
    demo_scheduled_at TIMESTAMP,
    demo_completed_at TIMESTAMP,
    demo_status VARCHAR(50),
    no_show_flag BOOLEAN
);

CREATE TABLE deals (
    deal_id VARCHAR(30),
    visitor_id VARCHAR(20),
    close_date DATE,
    deal_status VARCHAR(50),
    deal_value DECIMAL(12, 2)
);

CREATE TABLE experiments (
    experiment_id VARCHAR(30),
    visitor_id VARCHAR(20),
    variant VARCHAR(20),
    experiment_name VARCHAR(100),
    assigned_at TIMESTAMP
);

CREATE TABLE sales_reps (
    rep_id VARCHAR(20),
    rep_name VARCHAR(100),
    region VARCHAR(100),
    team VARCHAR(100)
);

CREATE TABLE lead_sources (
    lead_source VARCHAR(100),
    source_category VARCHAR(100),
    monthly_budget_usd DECIMAL(12, 2)
);
