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

### Intent score logic

`intent_score` is a synthetic score from 1 to 100 that estimates how interested a visitor appears to be.

It is not a machine learning model and it is not based on real customer behavior. It is a simulated scoring rule for this portfolio project.

The generator starts with the page the visitor viewed. Higher-value pages receive higher base intent scores:

| Page viewed | Base intent idea | Business interpretation |
|---|---|---|
| `/` | Low intent | General browsing |
| `/docs` | Research intent | Learning or technical exploration |
| `/case-studies` | Medium intent | Looking for proof or examples |
| `/pricing` | High commercial intent | Evaluating cost or buying fit |
| `/demo` | Very high demo intent | Strong interest in seeing the product |
| `/ai-agent-builder` | High product interest | Exploring a core product capability |

After assigning a base score, the generator adds random variation so the dataset feels more realistic. The final value is clipped between 1 and 100.

In preprocessing, a visitor is flagged as high-intent when:

```text
intent_score >= 75
```

Business meaning:

A high-intent visitor is someone who appears likely to be interested before checking whether sales actually followed up. This allows the project to identify high-intent visitors with no conversation.

Important distinction:

```text
High-intent visitor = visitor appears interested based on behavior/score.
Visitor with conversation = sales/chat follow-up actually happened.
```

Interview-safe explanation:

```text
Because this is synthetic data, I simulated intent score using page behavior. Higher-value pages like demo and pricing receive higher base scores, then random variation makes the dataset more realistic. In preprocessing, visitors with intent_score >= 75 are classified as high-intent so I can check whether those visitors received a sales conversation.
```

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
