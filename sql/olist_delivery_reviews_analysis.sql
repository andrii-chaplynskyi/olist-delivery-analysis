WITH orders_base AS (
  SELECT
    o.order_id,
    o.customer_id,
    o.order_status,
    o.order_purchase_timestamp,
    o.order_delivered_customer_date,
    o.order_estimated_delivery_date
  FROM `peak-comfort-513207-i1.olist_raw.orders` o
),

items_agg AS (
  SELECT
    oi.order_id,
    COUNT(oi.order_id) AS order_id_cnt,
    ROUND(SUM(oi.price), 2) AS total_price,
    ROUND(SUM(oi.freight_value), 2) AS delivery_cost
  FROM `peak-comfort-513207-i1.olist_raw.order_items` oi
  GROUP BY oi.order_id
),

reviews_agg AS (
  SELECT
    o_r.order_id,
    COUNT(*) AS reviews_cnt,
    ROUND(AVG(o_r.review_score), 2) AS reviews_mark_avg
  FROM `peak-comfort-513207-i1.olist_raw.order_reviews` o_r
  GROUP BY o_r.order_id
),

joined_orders AS (
  SELECT
    ob.order_id,
    ob.customer_id,
    ob.order_status,
    ob.order_purchase_timestamp,
    ob.order_delivered_customer_date,
    ob.order_estimated_delivery_date,
    ia.order_id_cnt,
    ia.total_price,
    ia.delivery_cost,
    ra.reviews_cnt,
    ra.reviews_mark_avg
  FROM orders_base ob
  LEFT JOIN items_agg ia
    ON ob.order_id = ia.order_id
  LEFT JOIN reviews_agg ra
    ON ob.order_id = ra.order_id
),

delivery_metrics AS (
  SELECT
    jo.order_id,
    jo.customer_id,
    jo.order_status,
    jo.order_purchase_timestamp,
    jo.order_delivered_customer_date,
    jo.order_estimated_delivery_date,
    jo.order_id_cnt,
    jo.total_price,
    jo.delivery_cost,
    jo.reviews_cnt,
    jo.reviews_mark_avg,
    DATE_DIFF(DATE(jo.order_delivered_customer_date), DATE(jo.order_purchase_timestamp), DAY) AS actual_delivery_days,
    DATE_DIFF(DATE(jo.order_delivered_customer_date), DATE(jo.order_estimated_delivery_date), DAY) AS delivery_delay_days
  FROM joined_orders jo
  WHERE jo.order_status = 'delivered'
    AND jo.order_delivered_customer_date IS NOT NULL
    AND jo.order_estimated_delivery_date IS NOT NULL
),

delay_groups AS (
  SELECT
    dm.order_id,
    dm.delivery_delay_days,
    dm.reviews_mark_avg,
    CASE WHEN dm.delivery_delay_days > 0 THEN dm.reviews_mark_avg END AS reviews_mark_delay_avg,
    CASE WHEN dm.delivery_delay_days = 0 THEN dm.reviews_mark_avg END AS reviews_mark_on_time,
    CASE WHEN dm.delivery_delay_days < 0 THEN dm.reviews_mark_avg END AS reviews_mark_in_advance
  FROM delivery_metrics dm
)

SELECT
  -- С опозданием (> 0)
  COUNT(reviews_mark_delay_avg) AS delayed_rated_orders,
  ROUND(AVG(reviews_mark_delay_avg), 2) AS delayed_avg_score,
  ROUND(SAFE_DIVIDE(COUNTIF(reviews_mark_delay_avg <= 2), COUNT(reviews_mark_delay_avg)) * 100, 2) AS delayed_low_score_pct,

  -- В плановый день (= 0)
  COUNT(reviews_mark_on_time) AS on_time_rated_orders,
  ROUND(AVG(reviews_mark_on_time), 2) AS on_time_avg_score,
  ROUND(SAFE_DIVIDE(COUNTIF(reviews_mark_on_time <= 2), COUNT(reviews_mark_on_time)) * 100, 2) AS on_time_low_score_pct,

  -- На опережение (< 0)
  COUNT(reviews_mark_in_advance) AS ahead_rated_orders,
  ROUND(AVG(reviews_mark_in_advance), 2) AS ahead_avg_score,
  ROUND(SAFE_DIVIDE(COUNTIF(reviews_mark_in_advance <= 2), COUNT(reviews_mark_in_advance)) * 100, 2) AS ahead_low_score_pct
FROM delay_groups