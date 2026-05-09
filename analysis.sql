-- ============================================================
-- ONLINE SHOPPING BEHAVIOR — SQL ANALYTICS
-- Dataset: 200 transactions | 35 columns | India e-commerce
-- Compatible: PostgreSQL / MySQL / SQLite (minor dialect notes)
-- ============================================================

-- ─────────────────────────────────────────────────────────────
-- TABLE DEFINITION
-- ─────────────────────────────────────────────────────────────

CREATE TABLE online_shopping (
    customer_id               INT,
    customer_code             VARCHAR(20),
    gender                    VARCHAR(10),
    age                       INT,
    location                  VARCHAR(50),
    platform                  VARCHAR(50),
    device_used               VARCHAR(20),
    browser                   VARCHAR(30),
    membership_type           VARCHAR(20),
    purchase_date             DATE,
    day_of_week               VARCHAR(15),
    time_slot                 VARCHAR(30),
    product_category          VARCHAR(30),
    product_id                VARCHAR(20),
    quantity                  INT,
    unit_price_inr            DECIMAL(12, 2),
    discount_pct              INT,
    discount_amount_inr       DECIMAL(12, 2),
    total_before_discount_inr DECIMAL(12, 2),
    total_after_discount_inr  DECIMAL(12, 2),
    shipping_cost_inr         DECIMAL(12, 2),
    final_amount_paid_inr     DECIMAL(12, 2),
    payment_method            VARCHAR(30),
    product_rating            INT,
    reviews_written           INT,
    delivery_days             INT,
    delivery_date             DATE,
    returned                  VARCHAR(5),    -- 'Yes' / 'No'
    return_reason             VARCHAR(50),
    session_duration_mins     INT,
    pages_viewed              INT,
    cart_abandonment          VARCHAR(5),    -- 'Yes' / 'No'
    wishlist_items            INT,
    repeat_customer           VARCHAR(5),    -- 'Yes' / 'No'
    prior_orders_count        INT
);


-- ─────────────────────────────────────────────────────────────
-- SECTION 1: OVERALL KPIs
-- ─────────────────────────────────────────────────────────────

-- Q1: Top-line business metrics
SELECT
    COUNT(*)                                              AS total_orders,
    ROUND(SUM(final_amount_paid_inr), 0)                 AS total_revenue_inr,
    ROUND(AVG(final_amount_paid_inr), 2)                 AS avg_order_value,
    ROUND(SUM(discount_amount_inr), 0)                   AS total_discounts_given,
    ROUND(AVG(discount_pct), 1)                          AS avg_discount_pct,
    ROUND(AVG(product_rating), 2)                        AS avg_rating,
    ROUND(AVG(delivery_days), 1)                         AS avg_delivery_days,
    ROUND(AVG(session_duration_mins), 1)                 AS avg_session_mins,
    ROUND(SUM(CASE WHEN returned = 'Yes' THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 1)        AS return_rate_pct,
    ROUND(SUM(CASE WHEN cart_abandonment = 'Yes' THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 1) AS cart_abandon_rate_pct,
    ROUND(SUM(CASE WHEN repeat_customer = 'Yes' THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 1)  AS repeat_customer_rate_pct
FROM online_shopping;


-- ─────────────────────────────────────────────────────────────
-- SECTION 2: PLATFORM ANALYSIS
-- ─────────────────────────────────────────────────────────────

-- Q2: Platform-level performance scorecard
SELECT
    platform,
    COUNT(*)                                                                          AS orders,
    ROUND(SUM(final_amount_paid_inr), 0)                                              AS revenue,
    ROUND(AVG(final_amount_paid_inr), 0)                                              AS avg_order_value,
    ROUND(SUM(final_amount_paid_inr) * 100.0 / SUM(SUM(final_amount_paid_inr)) OVER (), 1) AS revenue_share_pct,
    ROUND(AVG(product_rating), 2)                                                     AS avg_rating,
    ROUND(AVG(discount_pct), 1)                                                       AS avg_discount_pct,
    ROUND(AVG(delivery_days), 1)                                                      AS avg_delivery_days,
    ROUND(SUM(CASE WHEN returned = 'Yes' THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 1)   AS return_rate_pct,
    ROUND(SUM(CASE WHEN repeat_customer = 'Yes' THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 1) AS repeat_rate_pct
FROM online_shopping
GROUP BY platform
ORDER BY revenue DESC;


-- Q3: Best and worst platform by each KPI
WITH platform_kpi AS (
    SELECT
        platform,
        ROUND(AVG(final_amount_paid_inr), 0)                                               AS avg_order_value,
        ROUND(AVG(product_rating), 2)                                                      AS avg_rating,
        ROUND(SUM(CASE WHEN returned = 'Yes' THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 1)    AS return_rate_pct,
        ROUND(AVG(delivery_days), 1)                                                       AS avg_delivery_days
    FROM online_shopping
    GROUP BY platform
)
SELECT 'Highest AOV'      AS kpi, platform, avg_order_value AS value FROM platform_kpi WHERE avg_order_value = (SELECT MAX(avg_order_value) FROM platform_kpi)
UNION ALL
SELECT 'Best Rating',     platform, avg_rating             FROM platform_kpi WHERE avg_rating = (SELECT MAX(avg_rating) FROM platform_kpi)
UNION ALL
SELECT 'Lowest Returns',  platform, return_rate_pct        FROM platform_kpi WHERE return_rate_pct = (SELECT MIN(return_rate_pct) FROM platform_kpi)
UNION ALL
SELECT 'Fastest Delivery',platform, avg_delivery_days      FROM platform_kpi WHERE avg_delivery_days = (SELECT MIN(avg_delivery_days) FROM platform_kpi);


-- ─────────────────────────────────────────────────────────────
-- SECTION 3: PRODUCT CATEGORY ANALYSIS
-- ─────────────────────────────────────────────────────────────

-- Q4: Category revenue & return analysis
SELECT
    product_category,
    COUNT(*)                                                                               AS orders,
    ROUND(SUM(final_amount_paid_inr), 0)                                                   AS revenue,
    ROUND(SUM(final_amount_paid_inr) * 100.0 / SUM(SUM(final_amount_paid_inr)) OVER (), 1) AS revenue_share_pct,
    ROUND(AVG(unit_price_inr), 0)                                                          AS avg_unit_price,
    ROUND(AVG(quantity), 2)                                                                AS avg_quantity,
    ROUND(AVG(discount_pct), 1)                                                            AS avg_discount_pct,
    ROUND(AVG(product_rating), 2)                                                          AS avg_rating,
    ROUND(AVG(delivery_days), 1)                                                           AS avg_delivery_days,
    ROUND(SUM(CASE WHEN returned = 'Yes' THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 1)        AS return_rate_pct
FROM online_shopping
GROUP BY product_category
ORDER BY revenue DESC;


-- Q5: Top product category per city
WITH cat_city AS (
    SELECT
        location,
        product_category,
        SUM(final_amount_paid_inr) AS revenue,
        RANK() OVER (PARTITION BY location ORDER BY SUM(final_amount_paid_inr) DESC) AS rnk
    FROM online_shopping
    GROUP BY location, product_category
)
SELECT location, product_category AS top_category, ROUND(revenue, 0) AS revenue
FROM cat_city
WHERE rnk = 1
ORDER BY location;


-- ─────────────────────────────────────────────────────────────
-- SECTION 4: CUSTOMER SEGMENTATION
-- ─────────────────────────────────────────────────────────────

-- Q6: Age-group segmentation
SELECT
    CASE
        WHEN age BETWEEN 18 AND 25 THEN '18-25'
        WHEN age BETWEEN 26 AND 35 THEN '26-35'
        WHEN age BETWEEN 36 AND 45 THEN '36-45'
        WHEN age BETWEEN 46 AND 55 THEN '46-55'
        ELSE '55+'
    END                                                                                    AS age_group,
    COUNT(*)                                                                               AS customers,
    ROUND(AVG(final_amount_paid_inr), 0)                                                   AS avg_spend,
    ROUND(AVG(product_rating), 2)                                                          AS avg_rating,
    ROUND(SUM(CASE WHEN returned = 'Yes' THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 1)        AS return_rate_pct,
    ROUND(SUM(CASE WHEN repeat_customer = 'Yes' THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 1) AS repeat_rate_pct,
    ROUND(AVG(session_duration_mins), 1)                                                   AS avg_session_mins,
    ROUND(AVG(pages_viewed), 1)                                                            AS avg_pages_viewed
FROM online_shopping
GROUP BY age_group
ORDER BY
    CASE age_group
        WHEN '18-25' THEN 1 WHEN '26-35' THEN 2 WHEN '36-45' THEN 3
        WHEN '46-55' THEN 4 ELSE 5
    END;


-- Q7: Gender × Membership cross-tab
SELECT
    gender,
    membership_type,
    COUNT(*)                                                                               AS orders,
    ROUND(AVG(final_amount_paid_inr), 0)                                                   AS avg_spend,
    ROUND(AVG(product_rating), 2)                                                          AS avg_rating,
    ROUND(SUM(CASE WHEN returned = 'Yes' THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 1)        AS return_rate_pct,
    ROUND(SUM(CASE WHEN cart_abandonment = 'Yes' THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 1) AS cart_abandon_pct
FROM online_shopping
GROUP BY gender, membership_type
ORDER BY gender, membership_type;


-- Q8: Membership tier comparison
SELECT
    membership_type,
    COUNT(*)                                                                               AS customers,
    ROUND(SUM(final_amount_paid_inr), 0)                                                   AS total_revenue,
    ROUND(AVG(final_amount_paid_inr), 0)                                                   AS avg_spend,
    ROUND(AVG(discount_pct), 1)                                                            AS avg_discount_pct,
    ROUND(AVG(prior_orders_count), 1)                                                      AS avg_prior_orders,
    ROUND(AVG(product_rating), 2)                                                          AS avg_rating,
    ROUND(SUM(CASE WHEN returned = 'Yes' THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 1)        AS return_rate_pct,
    ROUND(SUM(CASE WHEN wishlist_items > 0 THEN wishlist_items ELSE 0 END) * 1.0 / COUNT(*), 1) AS avg_wishlist_items
FROM online_shopping
GROUP BY membership_type
ORDER BY avg_spend DESC;


-- ─────────────────────────────────────────────────────────────
-- SECTION 5: CITY / LOCATION ANALYSIS
-- ─────────────────────────────────────────────────────────────

-- Q9: City scorecard
SELECT
    location                                                                               AS city,
    COUNT(*)                                                                               AS orders,
    ROUND(SUM(final_amount_paid_inr), 0)                                                   AS revenue,
    ROUND(AVG(final_amount_paid_inr), 0)                                                   AS avg_order_value,
    ROUND(SUM(final_amount_paid_inr) * 100.0 / SUM(SUM(final_amount_paid_inr)) OVER (), 1) AS revenue_share_pct,
    ROUND(AVG(product_rating), 2)                                                          AS avg_rating,
    ROUND(AVG(delivery_days), 1)                                                           AS avg_delivery_days,
    ROUND(SUM(CASE WHEN returned = 'Yes' THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 1)        AS return_rate_pct,
    ROUND(SUM(CASE WHEN cart_abandonment = 'Yes' THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 1) AS cart_abandon_pct
FROM online_shopping
GROUP BY location
ORDER BY revenue DESC;


-- Q10: City × Platform top combo
SELECT
    location,
    platform,
    COUNT(*)                              AS orders,
    ROUND(SUM(final_amount_paid_inr), 0) AS revenue
FROM online_shopping
GROUP BY location, platform
ORDER BY location, revenue DESC;


-- ─────────────────────────────────────────────────────────────
-- SECTION 6: PAYMENT METHOD
-- ─────────────────────────────────────────────────────────────

-- Q11: Payment method usage & performance
SELECT
    payment_method,
    COUNT(*)                                                                               AS transactions,
    ROUND(COUNT(*) * 100.0 / SUM(COUNT(*)) OVER (), 1)                                    AS usage_pct,
    ROUND(SUM(final_amount_paid_inr), 0)                                                   AS revenue,
    ROUND(AVG(final_amount_paid_inr), 0)                                                   AS avg_order_value,
    ROUND(AVG(product_rating), 2)                                                          AS avg_rating,
    ROUND(SUM(CASE WHEN returned = 'Yes' THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 1)        AS return_rate_pct
FROM online_shopping
GROUP BY payment_method
ORDER BY transactions DESC;


-- Q12: Payment method preference by membership tier
SELECT
    membership_type,
    payment_method,
    COUNT(*)                                                     AS count,
    ROUND(COUNT(*) * 100.0 / SUM(COUNT(*)) OVER (PARTITION BY membership_type), 1) AS pct_within_tier
FROM online_shopping
GROUP BY membership_type, payment_method
ORDER BY membership_type, count DESC;


-- ─────────────────────────────────────────────────────────────
-- SECTION 7: DEVICE & BROWSER
-- ─────────────────────────────────────────────────────────────

-- Q13: Device performance
SELECT
    device_used,
    COUNT(*)                                                                               AS orders,
    ROUND(AVG(final_amount_paid_inr), 0)                                                   AS avg_order_value,
    ROUND(AVG(session_duration_mins), 1)                                                   AS avg_session_mins,
    ROUND(AVG(pages_viewed), 1)                                                            AS avg_pages,
    ROUND(SUM(CASE WHEN cart_abandonment = 'Yes' THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 1) AS cart_abandon_pct,
    ROUND(SUM(CASE WHEN returned = 'Yes' THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 1)        AS return_rate_pct,
    ROUND(AVG(product_rating), 2)                                                          AS avg_rating
FROM online_shopping
GROUP BY device_used
ORDER BY orders DESC;


-- Q14: Browser × Device cart abandonment matrix
SELECT
    browser,
    device_used,
    COUNT(*)                                                                               AS sessions,
    ROUND(SUM(CASE WHEN cart_abandonment = 'Yes' THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 1) AS cart_abandon_pct,
    ROUND(AVG(session_duration_mins), 1)                                                   AS avg_session_mins
FROM online_shopping
GROUP BY browser, device_used
ORDER BY cart_abandon_pct DESC;


-- ─────────────────────────────────────────────────────────────
-- SECTION 8: TEMPORAL TRENDS
-- ─────────────────────────────────────────────────────────────

-- Q15: Monthly revenue and order trend
-- PostgreSQL syntax (use MONTH(purchase_date) for MySQL)
SELECT
    EXTRACT(YEAR  FROM purchase_date)  AS yr,
    EXTRACT(MONTH FROM purchase_date)  AS mo,
    COUNT(*)                                              AS orders,
    ROUND(SUM(final_amount_paid_inr), 0)                  AS revenue,
    ROUND(AVG(final_amount_paid_inr), 0)                  AS avg_order_value,
    ROUND(SUM(CASE WHEN returned = 'Yes' THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 1) AS return_rate_pct
FROM online_shopping
GROUP BY yr, mo
ORDER BY yr, mo;


-- Q16: Day-of-week buying patterns
SELECT
    day_of_week,
    COUNT(*)                                                                               AS orders,
    ROUND(AVG(final_amount_paid_inr), 0)                                                   AS avg_order_value,
    ROUND(SUM(CASE WHEN cart_abandonment = 'Yes' THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 1) AS cart_abandon_pct,
    ROUND(AVG(session_duration_mins), 1)                                                   AS avg_session_mins
FROM online_shopping
GROUP BY day_of_week
ORDER BY
    CASE day_of_week
        WHEN 'Monday' THEN 1 WHEN 'Tuesday' THEN 2 WHEN 'Wednesday' THEN 3
        WHEN 'Thursday' THEN 4 WHEN 'Friday' THEN 5 WHEN 'Saturday' THEN 6
        WHEN 'Sunday' THEN 7
    END;


-- Q17: Time slot analysis
SELECT
    time_slot,
    COUNT(*)                                                                               AS orders,
    ROUND(SUM(final_amount_paid_inr), 0)                                                   AS revenue,
    ROUND(AVG(final_amount_paid_inr), 0)                                                   AS avg_order_value,
    ROUND(AVG(session_duration_mins), 1)                                                   AS avg_session_mins,
    ROUND(SUM(CASE WHEN cart_abandonment = 'Yes' THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 1) AS cart_abandon_pct
FROM online_shopping
GROUP BY time_slot
ORDER BY orders DESC;


-- Q18: Quarter-over-quarter comparison
SELECT
    EXTRACT(YEAR    FROM purchase_date) AS yr,
    EXTRACT(QUARTER FROM purchase_date) AS qtr,
    COUNT(*)                                              AS orders,
    ROUND(SUM(final_amount_paid_inr), 0)                  AS revenue,
    ROUND(AVG(product_rating), 2)                         AS avg_rating
FROM online_shopping
GROUP BY yr, qtr
ORDER BY yr, qtr;


-- ─────────────────────────────────────────────────────────────
-- SECTION 9: DISCOUNT ANALYSIS
-- ─────────────────────────────────────────────────────────────

-- Q19: Discount band impact on behaviour
SELECT
    CASE
        WHEN discount_pct = 0           THEN '0% (No Discount)'
        WHEN discount_pct BETWEEN 1 AND 10  THEN '1-10%'
        WHEN discount_pct BETWEEN 11 AND 20 THEN '11-20%'
        WHEN discount_pct BETWEEN 21 AND 30 THEN '21-30%'
        ELSE '30%+'
    END                                                                                    AS discount_band,
    COUNT(*)                                                                               AS orders,
    ROUND(SUM(final_amount_paid_inr), 0)                                                   AS revenue,
    ROUND(AVG(final_amount_paid_inr), 0)                                                   AS avg_order_value,
    ROUND(AVG(product_rating), 2)                                                          AS avg_rating,
    ROUND(SUM(CASE WHEN returned = 'Yes' THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 1)        AS return_rate_pct,
    ROUND(SUM(CASE WHEN cart_abandonment = 'Yes' THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 1) AS cart_abandon_pct
FROM online_shopping
GROUP BY discount_band
ORDER BY MIN(discount_pct);


-- Q20: Most discounted categories
SELECT
    product_category,
    ROUND(AVG(discount_pct), 1)                     AS avg_discount_pct,
    ROUND(SUM(discount_amount_inr), 0)               AS total_discount_given,
    COUNT(*)                                         AS orders,
    ROUND(AVG(product_rating), 2)                    AS avg_rating
FROM online_shopping
GROUP BY product_category
ORDER BY avg_discount_pct DESC;


-- ─────────────────────────────────────────────────────────────
-- SECTION 10: RETURN ANALYSIS
-- ─────────────────────────────────────────────────────────────

-- Q21: Return rate by category and platform
SELECT
    product_category,
    platform,
    COUNT(*)                                                                               AS orders,
    SUM(CASE WHEN returned = 'Yes' THEN 1 ELSE 0 END)                                     AS returns,
    ROUND(SUM(CASE WHEN returned = 'Yes' THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 1)        AS return_rate_pct
FROM online_shopping
GROUP BY product_category, platform
HAVING COUNT(*) >= 3
ORDER BY return_rate_pct DESC;


-- Q22: Return reasons breakdown
SELECT
    return_reason,
    COUNT(*)                                              AS count,
    ROUND(COUNT(*) * 100.0 / SUM(COUNT(*)) OVER (), 1)   AS share_pct,
    ROUND(AVG(final_amount_paid_inr), 0)                  AS avg_order_value,
    ROUND(AVG(product_rating), 2)                         AS avg_rating
FROM online_shopping
WHERE returned = 'Yes'
GROUP BY return_reason
ORDER BY count DESC;


-- Q23: Profile of returned orders
SELECT
    'Returned'     AS segment,
    COUNT(*)                                    AS orders,
    ROUND(AVG(final_amount_paid_inr), 0)         AS avg_spend,
    ROUND(AVG(discount_pct), 1)                  AS avg_discount_pct,
    ROUND(AVG(product_rating), 2)                AS avg_rating,
    ROUND(AVG(delivery_days), 1)                 AS avg_delivery_days,
    ROUND(AVG(session_duration_mins), 1)         AS avg_session_mins
FROM online_shopping WHERE returned = 'Yes'
UNION ALL
SELECT
    'Not Returned',
    COUNT(*), ROUND(AVG(final_amount_paid_inr), 0),
    ROUND(AVG(discount_pct), 1),
    ROUND(AVG(product_rating), 2),
    ROUND(AVG(delivery_days), 1),
    ROUND(AVG(session_duration_mins), 1)
FROM online_shopping WHERE returned = 'No';


-- ─────────────────────────────────────────────────────────────
-- SECTION 11: CART ABANDONMENT
-- ─────────────────────────────────────────────────────────────

-- Q24: Cart abandonment rate by platform, device, membership
SELECT
    platform,
    device_used,
    membership_type,
    COUNT(*)                                                                               AS sessions,
    ROUND(SUM(CASE WHEN cart_abandonment = 'Yes' THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 1) AS cart_abandon_pct
FROM online_shopping
GROUP BY platform, device_used, membership_type
HAVING COUNT(*) >= 3
ORDER BY cart_abandon_pct DESC
LIMIT 15;


-- Q25: Cart abandonment by time slot and day
SELECT
    day_of_week,
    time_slot,
    COUNT(*)                                                                               AS sessions,
    ROUND(SUM(CASE WHEN cart_abandonment = 'Yes' THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 1) AS cart_abandon_pct
FROM online_shopping
GROUP BY day_of_week, time_slot
ORDER BY cart_abandon_pct DESC
LIMIT 10;


-- ─────────────────────────────────────────────────────────────
-- SECTION 12: ENGAGEMENT ANALYSIS
-- ─────────────────────────────────────────────────────────────

-- Q26: Session length bands vs purchase behaviour
SELECT
    CASE
        WHEN session_duration_mins BETWEEN 0  AND 30  THEN '0-30 min'
        WHEN session_duration_mins BETWEEN 31 AND 60  THEN '31-60 min'
        WHEN session_duration_mins BETWEEN 61 AND 90  THEN '61-90 min'
        ELSE '91-120 min'
    END                                                                                    AS session_band,
    COUNT(*)                                                                               AS orders,
    ROUND(AVG(final_amount_paid_inr), 0)                                                   AS avg_order_value,
    ROUND(AVG(pages_viewed), 1)                                                            AS avg_pages,
    ROUND(SUM(CASE WHEN cart_abandonment = 'Yes' THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 1) AS cart_abandon_pct,
    ROUND(SUM(CASE WHEN returned = 'Yes' THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 1)        AS return_rate_pct
FROM online_shopping
GROUP BY session_band
ORDER BY MIN(session_duration_mins);


-- Q27: Pages viewed vs conversion proxy
SELECT
    CASE
        WHEN pages_viewed BETWEEN 1  AND 10 THEN '1-10 pages'
        WHEN pages_viewed BETWEEN 11 AND 20 THEN '11-20 pages'
        WHEN pages_viewed BETWEEN 21 AND 30 THEN '21-30 pages'
        WHEN pages_viewed BETWEEN 31 AND 40 THEN '31-40 pages'
        ELSE '41+ pages'
    END                                                                                    AS pages_band,
    COUNT(*)                                                                               AS orders,
    ROUND(AVG(final_amount_paid_inr), 0)                                                   AS avg_order_value,
    ROUND(SUM(CASE WHEN cart_abandonment = 'Yes' THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 1) AS cart_abandon_pct
FROM online_shopping
GROUP BY pages_band
ORDER BY MIN(pages_viewed);


-- ─────────────────────────────────────────────────────────────
-- SECTION 13: REPEAT vs NEW CUSTOMER
-- ─────────────────────────────────────────────────────────────

-- Q28: Repeat vs new customer comparison
SELECT
    repeat_customer,
    COUNT(*)                                                                               AS customers,
    ROUND(AVG(final_amount_paid_inr), 0)                                                   AS avg_spend,
    ROUND(AVG(prior_orders_count), 1)                                                      AS avg_prior_orders,
    ROUND(AVG(product_rating), 2)                                                          AS avg_rating,
    ROUND(SUM(CASE WHEN returned = 'Yes' THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 1)        AS return_rate_pct,
    ROUND(SUM(CASE WHEN cart_abandonment = 'Yes' THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 1) AS cart_abandon_pct,
    ROUND(AVG(session_duration_mins), 1)                                                   AS avg_session_mins,
    ROUND(AVG(wishlist_items), 1)                                                          AS avg_wishlist_items
FROM online_shopping
GROUP BY repeat_customer;


-- Q29: Repeat customer distribution by platform
SELECT
    platform,
    COUNT(*)                                                                               AS total_orders,
    SUM(CASE WHEN repeat_customer = 'Yes' THEN 1 ELSE 0 END)                              AS repeat_orders,
    ROUND(SUM(CASE WHEN repeat_customer = 'Yes' THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 1) AS repeat_rate_pct
FROM online_shopping
GROUP BY platform
ORDER BY repeat_rate_pct DESC;


-- ─────────────────────────────────────────────────────────────
-- SECTION 14: DELIVERY PERFORMANCE
-- ─────────────────────────────────────────────────────────────

-- Q30: Delivery days distribution
SELECT
    CASE
        WHEN delivery_days <= 2  THEN 'Same/Next Day (≤2)'
        WHEN delivery_days <= 5  THEN 'Standard (3-5 days)'
        WHEN delivery_days <= 7  THEN 'Slow (6-7 days)'
        ELSE 'Very Slow (8+ days)'
    END                                                                                    AS delivery_band,
    COUNT(*)                                                                               AS orders,
    ROUND(COUNT(*) * 100.0 / SUM(COUNT(*)) OVER (), 1)                                    AS share_pct,
    ROUND(AVG(product_rating), 2)                                                          AS avg_rating,
    ROUND(SUM(CASE WHEN returned = 'Yes' THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 1)        AS return_rate_pct
FROM online_shopping
GROUP BY delivery_band
ORDER BY MIN(delivery_days);


-- Q31: Platform × delivery speed vs rating
SELECT
    platform,
    ROUND(AVG(delivery_days), 1)           AS avg_delivery_days,
    ROUND(AVG(product_rating), 2)          AS avg_rating,
    SUM(CASE WHEN delivery_days <= 2 THEN 1 ELSE 0 END)  AS express_deliveries,
    SUM(CASE WHEN delivery_days >= 8 THEN 1 ELSE 0 END)  AS slow_deliveries
FROM online_shopping
GROUP BY platform
ORDER BY avg_delivery_days;


-- ─────────────────────────────────────────────────────────────
-- SECTION 15: ADVANCED WINDOW FUNCTIONS
-- ─────────────────────────────────────────────────────────────

-- Q32: Running revenue total by purchase date
SELECT
    purchase_date,
    COUNT(*)                                              AS daily_orders,
    ROUND(SUM(final_amount_paid_inr), 0)                  AS daily_revenue,
    ROUND(SUM(SUM(final_amount_paid_inr)) OVER (
        ORDER BY purchase_date
        ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
    ), 0)                                                 AS cumulative_revenue
FROM online_shopping
GROUP BY purchase_date
ORDER BY purchase_date;


-- Q33: Rank customers by spend within each city
SELECT
    location,
    customer_code,
    age,
    gender,
    membership_type,
    final_amount_paid_inr,
    RANK() OVER (
        PARTITION BY location
        ORDER BY final_amount_paid_inr DESC
    )                                                    AS rank_in_city
FROM online_shopping
ORDER BY location, rank_in_city;


-- Q34: Platform revenue rank by month (PostgreSQL)
SELECT
    EXTRACT(MONTH FROM purchase_date) AS month,
    platform,
    ROUND(SUM(final_amount_paid_inr), 0) AS revenue,
    RANK() OVER (
        PARTITION BY EXTRACT(MONTH FROM purchase_date)
        ORDER BY SUM(final_amount_paid_inr) DESC
    ) AS monthly_rank
FROM online_shopping
GROUP BY EXTRACT(MONTH FROM purchase_date), platform
ORDER BY month, monthly_rank;


-- Q35: Category-level avg spend vs overall avg (comparison)
SELECT
    product_category,
    ROUND(AVG(final_amount_paid_inr), 0)                                                  AS category_avg,
    ROUND(AVG(AVG(final_amount_paid_inr)) OVER (), 0)                                     AS overall_avg,
    ROUND(AVG(final_amount_paid_inr) - AVG(AVG(final_amount_paid_inr)) OVER (), 0)        AS diff_from_avg,
    ROUND((AVG(final_amount_paid_inr) - AVG(AVG(final_amount_paid_inr)) OVER ())
          / AVG(AVG(final_amount_paid_inr)) OVER () * 100, 1)                             AS pct_diff
FROM online_shopping
GROUP BY product_category
ORDER BY category_avg DESC;


-- ─────────────────────────────────────────────────────────────
-- SECTION 16: HIGH-VALUE INSIGHTS (CTEs)
-- ─────────────────────────────────────────────────────────────

-- Q36: High-value order threshold (top 20% by spend)
WITH spend_percentile AS (
    SELECT
        final_amount_paid_inr,
        NTILE(5) OVER (ORDER BY final_amount_paid_inr) AS spend_quintile
    FROM online_shopping
),
top_quintile_orders AS (
    SELECT os.*
    FROM online_shopping os
    JOIN spend_percentile sp
        ON os.final_amount_paid_inr = sp.final_amount_paid_inr
    WHERE sp.spend_quintile = 5
)
SELECT
    platform,
    product_category,
    membership_type,
    COUNT(*)                              AS high_value_orders,
    ROUND(AVG(final_amount_paid_inr), 0)  AS avg_spend,
    ROUND(AVG(product_rating), 2)         AS avg_rating
FROM top_quintile_orders
GROUP BY platform, product_category, membership_type
ORDER BY high_value_orders DESC
LIMIT 10;


-- Q37: Customer loyalty cohort — repeat + low return
SELECT
    membership_type,
    platform,
    COUNT(*)                                              AS loyal_customers,
    ROUND(AVG(final_amount_paid_inr), 0)                  AS avg_spend,
    ROUND(AVG(prior_orders_count), 1)                     AS avg_prior_orders
FROM online_shopping
WHERE repeat_customer = 'Yes'
  AND returned = 'No'
  AND cart_abandonment = 'No'
GROUP BY membership_type, platform
ORDER BY loyal_customers DESC;


-- Q38: Risk customers — abandoned cart + not returned + low rating
SELECT
    platform,
    product_category,
    location,
    COUNT(*)                                              AS at_risk_count,
    ROUND(AVG(final_amount_paid_inr), 0)                  AS avg_spend
FROM online_shopping
WHERE cart_abandonment = 'Yes'
  AND product_rating <= 2
GROUP BY platform, product_category, location
HAVING COUNT(*) >= 2
ORDER BY at_risk_count DESC;


-- Q39: Wishlist-to-purchase correlation by membership
SELECT
    membership_type,
    CASE
        WHEN wishlist_items = 0            THEN 'No Wishlist'
        WHEN wishlist_items BETWEEN 1 AND 5  THEN '1-5 items'
        WHEN wishlist_items BETWEEN 6 AND 10 THEN '6-10 items'
        ELSE '11+ items'
    END                                                   AS wishlist_band,
    COUNT(*)                                              AS orders,
    ROUND(AVG(final_amount_paid_inr), 0)                  AS avg_spend,
    ROUND(AVG(product_rating), 2)                         AS avg_rating
FROM online_shopping
GROUP BY membership_type, wishlist_band
ORDER BY membership_type, MIN(wishlist_items);


-- Q40: Full customer scorecard (summary per customer code)
SELECT
    customer_code,
    gender,
    age,
    location,
    membership_type,
    repeat_customer,
    prior_orders_count,
    final_amount_paid_inr                                 AS order_value,
    discount_pct,
    product_rating,
    delivery_days,
    returned,
    cart_abandonment,
    session_duration_mins,
    pages_viewed,
    wishlist_items
FROM online_shopping
ORDER BY final_amount_paid_inr DESC;

-- ============================================================
-- END OF SQL ANALYTICS SCRIPT
-- ============================================================
