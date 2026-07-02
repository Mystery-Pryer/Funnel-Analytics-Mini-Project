# Data Dictionary

## visitors

| Column | Meaning |
|---|---|
| visitor_id | Unique visitor identifier |
| session_id | Website session identifier |
| visit_date | Timestamp of the visit |
| lead_source | Marketing or referral source |
| country | Visitor country |
| device_type | Desktop, Mobile, or Tablet |
| page_viewed | Main page viewed during the session |
| intent_score | Synthetic score from 1 to 100 estimating buying intent |

## conversations

| Column | Meaning |
|---|---|
| conversation_id | Unique conversation identifier |
| visitor_id | Visitor linked to the conversation |
| conversation_started_at | Timestamp when sales/chat conversation began |
| rep_id | Sales rep assigned |
| conversation_status | Conversation outcome/status |
| qualified_flag | Whether the visitor was considered qualified |

## demos

| Column | Meaning |
|---|---|
| demo_id | Unique demo identifier |
| visitor_id | Visitor linked to the demo |
| demo_scheduled_at | Timestamp when demo was scheduled |
| demo_completed_at | Timestamp when demo was completed, if applicable |
| demo_status | Demo outcome/status |
| no_show_flag | Boolean flag for no-show reporting |

## deals

| Column | Meaning |
|---|---|
| deal_id | Unique deal identifier |
| visitor_id | Visitor linked to the deal |
| close_date | Date when deal was closed or updated |
| deal_status | Closed Won, Closed Lost, or Open |
| deal_value | Deal value in USD |

## experiments

| Column | Meaning |
|---|---|
| experiment_id | Unique experiment assignment identifier |
| visitor_id | Visitor assigned to experiment |
| variant | A/B test group |
| experiment_name | Name of the experiment |
| assigned_at | Timestamp of assignment |

## sales_reps

| Column | Meaning |
|---|---|
| rep_id | Sales rep identifier |
| rep_name | Synthetic rep name |
| region | Rep region |
| team | Rep team |

## lead_sources

| Column | Meaning |
|---|---|
| lead_source | Approved lead source |
| source_category | Inbound, Paid, Partner, or Campaign |
| monthly_budget_usd | Synthetic monthly spend estimate |
