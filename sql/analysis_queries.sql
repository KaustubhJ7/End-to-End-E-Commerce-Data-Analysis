-- Monthly order volume trend (Sept 2016 - Aug 2018)
-- Excludes canceled orders to reflect genuine purchase activity
-- Used to observe overall growth pattern before calculating month-over-month growth rate
SELECT
    DATE_FORMAT(order_purchase_timestamp, '%Y-%m') AS order_month,
    COUNT(*) AS total_orders
FROM orders
WHERE order_status != 'canceled'
GROUP BY order_month
ORDER BY order_month;

-- Month-over-month order growth rate
-- Uses LAG() to compare each month's order count to the previous month's,
-- then calculates the percentage change between them
-- Filter out the pilot period and the incomplete final month
-- (2016-09/10 were pre-launch pilot; 2018-09 is a partial month due to dataset extraction cutoff)
WITH monthly_orders AS (
    SELECT
        DATE_FORMAT(order_purchase_timestamp, '%Y-%m') AS order_month,
        COUNT(*) AS total_orders
    FROM orders
    WHERE order_status != 'canceled'
    GROUP BY order_month
)
SELECT
    order_month,
    total_orders,
    LAG(total_orders) OVER (ORDER BY order_month) AS previous_month_orders,
    ROUND(
        (total_orders - LAG(total_orders) OVER (ORDER BY order_month))
        / LAG(total_orders) OVER (ORDER BY order_month) * 100,
        2
    ) AS growth_rate_pct
FROM monthly_orders
WHERE order_month BETWEEN '2016-12' AND '2018-08'
ORDER BY order_month;

-- Delivery time vs. review score
-- Calculates actual delivery duration (purchase to customer delivery)
-- and compares it against the review score customers gave
SELECT
    r.review_score,
    COUNT(*) AS num_orders,
    ROUND(AVG(DATEDIFF(o.order_delivered_customer_date, o.order_purchase_timestamp)), 1) AS avg_delivery_days
FROM orders o
JOIN reviews r ON o.order_id = r.order_id
WHERE o.order_status = 'delivered'
  AND o.order_delivered_customer_date IS NOT NULL
GROUP BY r.review_score
ORDER BY r.review_score;

-- Seller performance segmentation
-- Ranks sellers by total revenue and average review score,
-- segmenting them into performance tiers
SELECT
    s.seller_id,
    s.seller_state,
    COUNT(DISTINCT oi.order_id) AS total_orders,
    ROUND(SUM(oi.price), 2) AS total_revenue,
    ROUND(AVG(r.review_score), 2) AS avg_review_score,
    CASE
        WHEN SUM(oi.price) >= 20000 AND AVG(r.review_score) >= 4 THEN 'Top Performer'
        WHEN SUM(oi.price) >= 20000 AND AVG(r.review_score) < 4 THEN 'High Volume, Low Satisfaction'
        WHEN SUM(oi.price) < 20000 AND AVG(r.review_score) >= 4 THEN 'Low Volume, High Satisfaction'
        ELSE 'Needs Attention'
    END AS performance_tier
FROM sellers s
JOIN order_items oi ON s.seller_id = oi.seller_id
JOIN orders o ON oi.order_id = o.order_id
JOIN reviews r ON o.order_id = r.order_id
WHERE o.order_status = 'delivered'
GROUP BY s.seller_id, s.seller_state
HAVING COUNT(DISTINCT oi.order_id) >= 5
ORDER BY total_revenue DESC;

-- Summary: how many sellers fall into each performance tier
SELECT
    performance_tier,
    COUNT(*) AS num_sellers,
    ROUND(AVG(total_revenue), 2) AS avg_revenue_in_tier,
    ROUND(AVG(avg_review_score), 2) AS avg_review_in_tier
FROM (
    SELECT
        s.seller_id,
        COUNT(DISTINCT oi.order_id) AS total_orders,
        ROUND(SUM(oi.price), 2) AS total_revenue,
        ROUND(AVG(r.review_score), 2) AS avg_review_score,
        CASE
            WHEN SUM(oi.price) >= 20000 AND AVG(r.review_score) >= 4 THEN 'Top Performer'
            WHEN SUM(oi.price) >= 20000 AND AVG(r.review_score) < 4 THEN 'High Volume, Low Satisfaction'
            WHEN SUM(oi.price) < 20000 AND AVG(r.review_score) >= 4 THEN 'Low Volume, High Satisfaction'
            ELSE 'Needs Attention'
        END AS performance_tier
    FROM sellers s
    JOIN order_items oi ON s.seller_id = oi.seller_id
    JOIN orders o ON oi.order_id = o.order_id
    JOIN reviews r ON o.order_id = r.order_id
    WHERE o.order_status = 'delivered'
    GROUP BY s.seller_id
    HAVING COUNT(DISTINCT oi.order_id) >= 5
) AS seller_summary
GROUP BY performance_tier
ORDER BY num_sellers DESC;

-- Regional analysis: order volume, delivery time, and satisfaction by customer state
SELECT
    c.customer_state,
    COUNT(DISTINCT o.order_id) AS total_orders,
    ROUND(AVG(DATEDIFF(o.order_delivered_customer_date, o.order_purchase_timestamp)), 1) AS avg_delivery_days,
    ROUND(AVG(r.review_score), 2) AS avg_review_score
FROM orders o
JOIN customers c ON o.customer_id = c.customer_id
JOIN reviews r ON o.order_id = r.order_id
WHERE o.order_status = 'delivered'
GROUP BY c.customer_state
ORDER BY avg_delivery_days DESC;

-- Representative lat/lng per state, for mapping in Power BI
-- (geolocation is keyed by zip prefix, so we average down to one point per state)
SELECT
    geolocation_state,
    ROUND(AVG(geolocation_lat), 4) AS state_lat,
    ROUND(AVG(geolocation_lng), 4) AS state_lng
FROM geolocation
GROUP BY geolocation_state;