Analysis Log: Olist Delivery Analysis
Working log for the project. Newest entries at the bottom.
Each entry: goal, what I did, what I found, assumptions, open questions.

Business question: How does delivery timing relative to the estimated delivery
date affect customer review scores in Olist e-commerce orders (and how do delays
relate to review scores across timing groups, states, and categories)?

Environment: BigQuery, dataset olist_raw (8 tables loaded; geolocation is not loaded);
local project in PyCharm (~/data-analysis-projects/olist-delivery-analysis) with Python and matplotlib.

2026-11-28: Step 1. Data audit (orders and order_items)
Goal: Understand table sizes, keys and grain before joining anything.

What I did: Counted rows and distinct order_id in orders and order_items;
counted orders without items by order_status.

Findings

orders: 99,441 rows, 99,441 distinct order_id. Grain: 1 row = 1 order.

order_items: 112,650 rows, 98,666 distinct order_id (about 1.14 items per order).

Status distribution in orders: delivered 96,478; shipped 1,107; canceled 625;
unavailable 609; invoiced 314; processing 301; created 5; approved 2.

775 orders have no rows in order_items (99,441 - 98,666):
unavailable 603, canceled 164, created 5, invoiced 2, shipped 1.
No delivered order is missing items.

Anomaly: 1 order with status shipped has no items. Cause unknown, not explained by the data.

Assumptions and rules

Joining orders to order_items multiplies order rows (one per item).
Order-level metrics (for example delay) must be calculated at order level,
or orders must be counted with COUNT(DISTINCT order_id).
Averaging after the join would weight orders with many items more heavily.

Orders without items are not delivered, so they drop out of the delay analysis anyway.

Open questions

Why do almost all unavailable orders (603 of 609) have no items? (Likely: items
were never created for out-of-stock orders. This is a hypothesis, not a fact.)

2026-11-28: Step 2. Data types and setup checks
Findings

All date columns are TIMESTAMP (checked with INFORMATION_SCHEMA.COLUMNS).

Numeric columns in products are INT64.

Table geolocation is not loaded in BigQuery. Not needed for the current question
(state is available in customers and sellers).

product_category_name_translation: 71 rows, header row did not end up in the data.
Columns are named string_field_0 (Portuguese category) and string_field_1 (English).
Decision: keep the names as they are and document the mapping.

2026-11-28: Step 3. Delivery delay metric
Goal: Define "late delivery" in a way that matches what the customer was promised.

What I did: Checked missing dates among delivered orders; compared exact-time
and calendar-date differences on a sample of 10 orders.

Findings

Delivered orders: 96,478. 8 of them have no order_delivered_customer_date (0.008%).

order_estimated_delivery_date is a date only (time is always 00:00:00);
order_delivered_customer_date has a full time.

Without DATE(), DATE_DIFF on timestamps counts whole 24-hour periods, so early
deliveries are off by one day (for example, -10 instead of -11).

Definition

SQL
delivery_delay_days = DATE_DIFF(
  DATE(order_delivered_customer_date),
  DATE(order_estimated_delivery_date),
  DAY
)
Calendar days, UTC. delivery_delay_days > 0 means late (actual > estimated),0 means on the estimated date, < 0 means ahead of schedule (actual < estimated).

Population: order_status = 'delivered' with non-null delivery dates (96,470 orders;
the 8 orders without a delivery date are excluded).

Validation: Checked by hand on 10 rows (all match). The sample comes only from 2016
and is not representative; it was used only to test the formula.

Open questions

Share of late orders, average and maximum delay among late orders, and relationship with review scores.

2026-12-02: Step 4. Delivery timing buckets & review score metrics
Goal: Compare average review scores and share of low ratings (<= 2) across
delivery timing groups (< 0, = 0, > 0 days) on delivered orders.

What I did: Aggregated order_items and order_reviews by order_id in separate
CTEs before joining via LEFT JOIN to orders, computed calendar-day delivery metrics,
segmented orders into three timing groups, and calculated rated order counts,
average review scores, and low-score shares (<= 2).

Findings

Out of 96,470 delivered orders with valid delivery dates, 95,824 have review
scores across the three delivery timing buckets:

Ahead of Schedule (< 0 days): 88,163 rated orders | avg score 4.29 | low scores (<= 2): 9.19%.

On Time (= 0 days): 1,280 rated orders | avg score 4.04 | low scores (<= 2): 12.27%.

Delayed (> 0 days): 6,381 rated orders | avg score 2.27 | low scores (<= 2): 62.36%.

Late deliveries (> 0 days) show a sharp drop in average rating (2.27 vs. 4.29
ahead of schedule and 4.04 on time) and a jump in low ratings (62.36%).

Even among orders delivered ahead of schedule, 9.19% receive a score of <= 2,
indicating non-logistics factors (such as product quality or listing accuracy) also matter.

Assumptions and rules

Orders without review scores (reviews_mark_avg IS NULL) are retained via LEFT JOIN
and excluded from rated-order counts (COUNT(...)).

2026-12-02: Step 5. Chart generation & repository packaging
Goal: Create a clean portfolio chart (visuals/delivery_reviews_summary.png) and
prepare documentation (README.md and analysis_log.md) for GitHub and LinkedIn.

What I did: Created make_chart.py in PyCharm using matplotlib, added side-by-side
panels with value labels above bars, exported visuals/delivery_reviews_summary.png
at 300 dpi, removed the extra visual folder, and updated README.md.

Findings

visuals/delivery_reviews_summary.png generated cleanly and verified in PyCharm.

Open questions / next steps

Verify sql/olist_delivery_reviews_analysis.sql is saved in sql/ and check .gitignore
(e.g., excluding raw data files if not needed in the repo).

Push changes to GitHub and publish the LinkedIn summary post.

Optional follow-up analysis: break down delays and review scores by state and product category.