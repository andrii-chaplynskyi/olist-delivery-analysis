# Olist Delivery Delay & Customer Review Analysis (BigQuery SQL & Python)

**Stack:** Google BigQuery SQL · Python · Matplotlib · e-commerce logistics analytics

## 1. Business Problem & Objective
How does delivery timing relative to the estimated delivery date affect customer review scores in Olist e-commerce orders?

This project segments delivered Olist orders into three delivery timing groups—**Ahead of Schedule (`< 0` days)**, **On Time (`= 0` days)**, and **Delayed (`> 0` days)**—and compares average review scores and the share of low ratings (`<= 2`) across each group.

## 2. Dataset & Scope
- **Source tables:** `olist_raw.orders`, `olist_raw.order_items`, `olist_raw.order_reviews` (Google BigQuery).
- **Order scope:** `96,478` orders with status `delivered`; after filtering out `8` rows with missing delivery dates, `96,470` delivered orders remain (`95,824` with review scores across the three timing buckets).
- **Grain:** `1` row = `1` order (`order_id`).

## 3. Methodology: SQL Pipeline (`sql/olist_delivery_reviews_analysis.sql`)
1. `orders_base` — selects core order fields and timestamps (`order_purchase_timestamp`, `order_delivered_customer_date`, `order_estimated_delivery_date`).
2. `items_agg` — aggregates order items (`order_id_cnt`, `total_price`, `delivery_cost`) prior to joining to prevent row multiplication.
3. `reviews_agg` — aggregates review scores by `order_id` (`reviews_cnt`, `reviews_mark_avg`).
4. `joined_orders` — joins order, item, and review aggregates via `LEFT JOIN`.
5. `delivery_metrics` — filters to `order_status = 'delivered'` with non-null delivery dates and computes calendar-day metrics via `DATE()` and `DATE_DIFF(..., DAY)`:
   - `actual_delivery_days` — calendar days from purchase to customer delivery.
   - `delivery_delay_days` — calendar days between actual delivery and estimated delivery (`< 0` ahead of schedule, `= 0` on estimated date, `> 0` delayed).
6. `delay_groups` & final `SELECT` — separates review scores by timing group and computes rated order counts, average review score, and percentage of low scores (`<= 2`).

## 4. Key Findings
![Delivery Timing vs. Customer Review Scores](visuals/delivery_reviews_summary.png)

| Delivery Timing (`delivery_delay_days`) | Rated Orders | Avg. Review Score | Low Scores (`<= 2`) |
| :--- | ---: | ---: | ---: |
| Ahead of Schedule (`< 0`) | 88,163 | 4.29 | 9.19% |
| On Time (`= 0`) | 1,280 | 4.04 | 12.27% |
| Delayed (`> 0`) | 6,381 | 2.27 | 62.36% |

- **Severe drop on late deliveries:** Delayed orders (`> 0` days) drop to a **2.27** average score vs. **4.29** ahead of schedule and **4.04** on time, while low ratings (`<= 2`) jump to **62.36%**.
- **Ahead vs. on-time gap:** Delivering ahead of the estimated date yields a slightly higher average score (**4.29** vs. **4.04**) and lower share of low ratings (**9.19%** vs. **12.27%**) than delivering right on the estimated day.
- **Non-logistics factors still matter:** Even among orders delivered ahead of schedule, **9.19%** receive a score of `<= 2`, pointing to product quality, listing accuracy, or packaging outside delivery speed.

## 5. Recommendations & Business Impact
- **Protect the estimated delivery date:** late orders are the main driver of low ratings, so on-time delivery should be tracked as a core KPI.
- **Monitor delayed orders proactively:** orders at risk of passing the estimated date are candidates for customer notifications or service recovery.
- **Look beyond logistics:** the 9.19% low-score share among early deliveries points to product, listing and packaging quality checks.

## 6. Caveats & Limitations
- **Sign convention:** In `delivery_delay_days`, negative values (`< 0`) mean delivery ahead of the estimated date (`actual < estimated`), `0` means on the estimated date, and positive values (`> 0`) mean late delivery (`actual > estimated`).
- **Missing reviews:** Orders without reviews (`reviews_mark_avg IS NULL`) are retained via `LEFT JOIN` and excluded from rated-order counts (`COUNT(...)`).
- **Calendar granularity:** Day differences use `DATE()` calendar days rather than exact timestamps.

## 7. Repository Structure
- `sql/olist_delivery_reviews_analysis.sql` — BigQuery SQL query for aggregation and group metrics.
- `make_chart.py` — Python (`matplotlib`) script generating the summary chart.
- `visuals/delivery_reviews_summary.png` — exported chart image with data labels.
- `analysis_log.md` — working notes from the analysis.

## Author
**Andrii Chaplynskyi**, Data Analyst · [GitHub](https://github.com/andrii-chaplynskyi) · [LinkedIn](https://www.linkedin.com/in/andrii-chaplynskyi)
