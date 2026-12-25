-- ============================================================
-- SUPPLY CHAIN & FINANCIAL PERFORMANCE ANALYSIS
-- SQL PROJECT
-- Database: Supply_Chain_Financial_Analysis
-- Dataset Period: January 2023 - December 2024
-- ============================================================


-- ============================================================
-- 1. TABLE ROW COUNT
-- ============================================================

SELECT 'dim_customer' AS table_name, COUNT(*) AS total_rows FROM dim_customer
UNION ALL
SELECT 'dim_date', COUNT(*) FROM dim_date
UNION ALL
SELECT 'dim_facility', COUNT(*) FROM dim_facility
UNION ALL
SELECT 'dim_product', COUNT(*) FROM dim_product
UNION ALL
SELECT 'dim_supplier', COUNT(*) FROM dim_supplier
UNION ALL
SELECT 'fact_inventory', COUNT(*) FROM fact_inventory
UNION ALL
SELECT 'fact_procurement', COUNT(*) FROM fact_procurement
UNION ALL
SELECT 'fact_production', COUNT(*) FROM fact_production
UNION ALL
SELECT 'fact_sales', COUNT(*) FROM fact_sales
UNION ALL
SELECT 'fact_shipment', COUNT(*) FROM fact_shipment;


-- ============================================================
-- 2. OVERALL FINANCIAL PERFORMANCE
-- ============================================================

SELECT
    COUNT(*) AS total_sales,
    SUM(quantity_sold) AS total_quantity_sold,
    ROUND(SUM(gross_revenue), 2) AS total_gross_revenue,
    ROUND(SUM(net_revenue), 2) AS total_net_revenue,
    ROUND(SUM(total_cost), 2) AS total_cost,
    ROUND(SUM(profit), 2) AS total_profit,
    ROUND(SUM(profit) / NULLIF(SUM(net_revenue), 0) * 100, 2) AS overall_profit_margin_pct
FROM fact_sales;


-- ============================================================
-- 3. MONTHLY REVENUE AND PROFIT
-- ============================================================

SELECT
    d.year,
    d.month,
    d.month_name,
    ROUND(SUM(s.net_revenue), 2) AS monthly_revenue,
    ROUND(SUM(s.profit), 2) AS monthly_profit
FROM fact_sales s
JOIN dim_date d
    ON s.date_key = d.date_key
GROUP BY d.year, d.month, d.month_name
ORDER BY d.year, d.month;


-- ============================================================
-- 4. YEAR-OVER-YEAR PERFORMANCE
-- ============================================================

SELECT
    d.year,
    ROUND(SUM(s.net_revenue), 2) AS total_revenue,
    ROUND(SUM(s.profit), 2) AS total_profit,
    ROUND(
        SUM(s.profit) / NULLIF(SUM(s.net_revenue), 0) * 100,
        2
    ) AS profit_margin_pct
FROM fact_sales s
JOIN dim_date d
    ON s.date_key = d.date_key
GROUP BY d.year
ORDER BY d.year;


-- ============================================================
-- 5. PRODUCT PERFORMANCE
-- ============================================================

SELECT
    p.product_name,
    p.category,
    SUM(s.quantity_sold) AS total_quantity_sold,
    ROUND(SUM(s.net_revenue), 2) AS total_revenue,
    ROUND(SUM(s.profit), 2) AS total_profit,
    ROUND(
        SUM(s.profit) / NULLIF(SUM(s.net_revenue), 0) * 100,
        2
    ) AS profit_margin_pct
FROM fact_sales s
JOIN dim_product p
    ON s.product_id = p.product_id
GROUP BY p.product_name, p.category
ORDER BY total_profit DESC;


-- ============================================================
-- 6. CATEGORY PERFORMANCE
-- ============================================================

SELECT
    p.category,
    SUM(s.quantity_sold) AS total_quantity_sold,
    ROUND(SUM(s.net_revenue), 2) AS total_revenue,
    ROUND(SUM(s.profit), 2) AS total_profit,
    ROUND(
        SUM(s.profit) / NULLIF(SUM(s.net_revenue), 0) * 100,
        2
    ) AS profit_margin_pct
FROM fact_sales s
JOIN dim_product p
    ON s.product_id = p.product_id
GROUP BY p.category
ORDER BY total_profit DESC;


-- ============================================================
-- 7. CUSTOMER PERFORMANCE
-- ============================================================

SELECT
    c.customer_name,
    c.country,
    c.channel_type,
    SUM(s.quantity_sold) AS total_quantity_sold,
    ROUND(SUM(s.net_revenue), 2) AS total_revenue,
    ROUND(SUM(s.profit), 2) AS total_profit
FROM fact_sales s
JOIN dim_customer c
    ON s.customer_id = c.customer_id
GROUP BY c.customer_name, c.country, c.channel_type
ORDER BY total_revenue DESC;


-- ============================================================
-- 8. COUNTRY PERFORMANCE
-- ============================================================

SELECT
    c.country,
    SUM(s.quantity_sold) AS total_quantity_sold,
    ROUND(SUM(s.net_revenue), 2) AS total_revenue,
    ROUND(SUM(s.profit), 2) AS total_profit,
    ROUND(
        SUM(s.profit) / NULLIF(SUM(s.net_revenue), 0) * 100,
        2
    ) AS profit_margin_pct
FROM fact_sales s
JOIN dim_customer c
    ON s.customer_id = c.customer_id
GROUP BY c.country
ORDER BY total_revenue DESC;


-- ============================================================
-- 9. CHANNEL-WISE PERFORMANCE
-- ============================================================

SELECT
    c.channel_type,
    SUM(s.quantity_sold) AS total_quantity_sold,
    ROUND(SUM(s.net_revenue), 2) AS total_revenue,
    ROUND(SUM(s.profit), 2) AS total_profit,
    ROUND(
        SUM(s.profit) / NULLIF(SUM(s.net_revenue), 0) * 100,
        2
    ) AS profit_margin_pct
FROM fact_sales s
JOIN dim_customer c
    ON s.customer_id = c.customer_id
GROUP BY c.channel_type
ORDER BY total_revenue DESC;


-- ============================================================
-- 10. SUPPLIER PERFORMANCE
-- ============================================================

SELECT
    sp.supplier_name,
    sp.country,
    COUNT(pr.procurement_id) AS total_orders,
    SUM(pr.order_quantity) AS total_quantity,
    ROUND(SUM(pr.total_cost), 2) AS total_procurement_cost,
    ROUND(AVG(pr.lead_time_days), 2) AS avg_lead_time,
    ROUND(AVG(pr.quality_score), 2) AS avg_quality_score
FROM fact_procurement pr
JOIN dim_supplier sp
    ON pr.supplier_id = sp.supplier_id
GROUP BY sp.supplier_name, sp.country
ORDER BY total_procurement_cost DESC;


-- ============================================================
-- 11. SUPPLIER LEAD TIME ANALYSIS
-- ============================================================

SELECT
    sp.supplier_name,
    COUNT(pr.procurement_id) AS total_orders,
    ROUND(AVG(pr.lead_time_days), 2) AS avg_lead_time_days,
    ROUND(AVG(pr.quality_score), 2) AS avg_quality_score
FROM fact_procurement pr
JOIN dim_supplier sp
    ON pr.supplier_id = sp.supplier_id
GROUP BY sp.supplier_name
ORDER BY avg_lead_time_days DESC;


-- ============================================================
-- 12. LATEST INVENTORY ANALYSIS
-- ============================================================

WITH latest_inventory AS (
    SELECT
        i.*,
        d.date,
        ROW_NUMBER() OVER (
            PARTITION BY i.product_id, i.facility_id
            ORDER BY d.date DESC, i.inventory_id DESC
        ) AS rn
    FROM fact_inventory i
    JOIN dim_date d
        ON i.date_key = d.date_key
)
SELECT
    p.product_name,
    f.facility_name,
    li.date,
    li.stock_level,
    li.safety_stock_level,
    li.reorder_point,
    CASE
        WHEN li.stock_level < li.safety_stock_level
            THEN 'Below Safety Stock'
        WHEN li.stock_level < li.reorder_point
            THEN 'Below Reorder Point'
        ELSE 'Sufficient Stock'
    END AS stock_status
FROM latest_inventory li
JOIN dim_product p
    ON li.product_id = p.product_id
JOIN dim_facility f
    ON li.facility_id = f.facility_id
WHERE li.rn = 1
ORDER BY li.stock_level;


-- ============================================================
-- 13. POTENTIAL EXCESS INVENTORY ANALYSIS
-- ============================================================

WITH latest_inventory AS (
    SELECT
        i.*,
        ROW_NUMBER() OVER (
            PARTITION BY i.product_id, i.facility_id
            ORDER BY d.date DESC, i.inventory_id DESC
        ) AS rn
    FROM fact_inventory i
    JOIN dim_date d
        ON i.date_key = d.date_key
)
SELECT
    p.product_name,
    f.facility_name,
    li.stock_level,
    li.reorder_point,
    CASE
        WHEN li.stock_level > li.reorder_point * 2
            THEN 'Potential Excess Stock'
        ELSE 'Normal Stock'
    END AS stock_status
FROM latest_inventory li
JOIN dim_product p
    ON li.product_id = p.product_id
JOIN dim_facility f
    ON li.facility_id = f.facility_id
WHERE li.rn = 1
ORDER BY li.stock_level DESC;


-- ============================================================
-- 14. COMBINED INVENTORY STATUS ANALYSIS
-- ============================================================

WITH latest_inventory AS (
    SELECT
        i.*,
        d.date,
        ROW_NUMBER() OVER (
            PARTITION BY i.product_id, i.facility_id
            ORDER BY d.date DESC, i.inventory_id DESC
        ) AS rn
    FROM fact_inventory i
    JOIN dim_date d
        ON i.date_key = d.date_key
)
SELECT
    p.product_name,
    f.facility_name,
    li.stock_level,
    li.safety_stock_level,
    li.reorder_point,
    CASE
        WHEN li.stock_level < li.safety_stock_level
            THEN 'Below Safety Stock'
        WHEN li.stock_level < li.reorder_point
            THEN 'Below Reorder Point'
        WHEN li.stock_level > li.reorder_point * 2
            THEN 'Potential Excess Stock'
        ELSE 'Sufficient Stock'
    END AS stock_status
FROM latest_inventory li
JOIN dim_product p
    ON li.product_id = p.product_id
JOIN dim_facility f
    ON li.facility_id = f.facility_id
WHERE li.rn = 1
ORDER BY li.stock_level;


-- ============================================================
-- 15. PRODUCT-WISE PRODUCTION QUALITY
-- ============================================================

SELECT
    p.product_name,
    f.facility_name,
    SUM(pr.quantity_produced) AS total_produced,
    SUM(pr.defective_units) AS total_defective,
    ROUND(
        SUM(pr.defective_units)::NUMERIC /
        NULLIF(SUM(pr.quantity_produced), 0) * 100,
        2
    ) AS defect_rate_pct
FROM fact_production pr
JOIN dim_product p
    ON pr.product_id = p.product_id
JOIN dim_facility f
    ON pr.facility_id = f.facility_id
GROUP BY p.product_name, f.facility_name
ORDER BY defect_rate_pct DESC;


-- ============================================================
-- 16. FACILITY-WISE PRODUCTION PERFORMANCE
-- ============================================================

SELECT
    f.facility_name,
    SUM(pr.quantity_produced) AS total_produced,
    SUM(pr.defective_units) AS total_defective,
    ROUND(
        SUM(pr.defective_units)::NUMERIC /
        NULLIF(SUM(pr.quantity_produced), 0) * 100,
        2
    ) AS defect_rate_pct
FROM fact_production pr
JOIN dim_facility f
    ON pr.facility_id = f.facility_id
GROUP BY f.facility_name
ORDER BY total_produced DESC;


-- ============================================================
-- 17. SHIPMENT STATUS ANALYSIS
-- ============================================================

SELECT
    status,
    COUNT(*) AS total_shipments,
    SUM(quantity) AS total_quantity,
    ROUND(AVG(shipping_cost), 2) AS avg_shipping_cost
FROM fact_shipment
GROUP BY status
ORDER BY total_shipments DESC;


-- ============================================================
-- 18. CARRIER PERFORMANCE
-- ============================================================

SELECT
    carrier,
    COUNT(*) AS total_shipments,
    COUNT(*) FILTER (
        WHERE status = 'Delivered'
    ) AS delivered_shipments,
    COUNT(*) FILTER (
        WHERE status = 'Delayed'
    ) AS delayed_shipments,
    ROUND(AVG(shipping_cost), 2) AS avg_shipping_cost
FROM fact_shipment
GROUP BY carrier
ORDER BY total_shipments DESC;


-- ============================================================
-- 19. CARRIER-WISE DELIVERY AND DELAY RATE
-- ============================================================

SELECT
    carrier,
    COUNT(*) AS total_shipments,
    COUNT(*) FILTER (
        WHERE status = 'Delivered'
    ) AS delivered_shipments,
    COUNT(*) FILTER (
        WHERE status = 'Delayed'
    ) AS delayed_shipments,
    ROUND(
        COUNT(*) FILTER (WHERE status = 'Delivered')::NUMERIC
        / NULLIF(COUNT(*), 0) * 100,
        2
    ) AS delivered_rate_pct,
    ROUND(
        COUNT(*) FILTER (WHERE status = 'Delayed')::NUMERIC
        / NULLIF(COUNT(*), 0) * 100,
        2
    ) AS delayed_rate_pct,
    ROUND(AVG(shipping_cost), 2) AS avg_shipping_cost
FROM fact_shipment
GROUP BY carrier
ORDER BY delayed_rate_pct ASC;


-- ============================================================
-- 20. SHIPMENT DELAY REASONS
-- ============================================================

SELECT
    delay_reason,
    COUNT(*) AS delayed_shipments,
    SUM(quantity) AS total_quantity
FROM fact_shipment
WHERE status = 'Delayed'
GROUP BY delay_reason
ORDER BY delayed_shipments DESC;


-- ============================================================
-- 21. TOTAL SHIPPING COST ANALYSIS
-- ============================================================

SELECT
    COUNT(*) AS total_shipments,
    SUM(quantity) AS total_quantity_shipped,
    ROUND(SUM(shipping_cost), 2) AS total_shipping_cost,
    ROUND(AVG(shipping_cost), 2) AS average_shipping_cost,
    ROUND(MAX(shipping_cost), 2) AS highest_shipping_cost,
    ROUND(MIN(shipping_cost), 2) AS lowest_shipping_cost
FROM fact_shipment;

-- ============================================================
-- 22. INVENTORY TURNOVER ANALYSIS
-- ============================================================

WITH daily_inventory_value AS (
    SELECT
        d.date,
        SUM(i.stock_level * p.unit_cost) AS inventory_value
    FROM fact_inventory i
    JOIN dim_product p
        ON i.product_id = p.product_id
    JOIN dim_date d
        ON i.date_key = d.date_key
    GROUP BY d.date
),
average_inventory AS (
    SELECT
        AVG(inventory_value) AS avg_inventory_value
    FROM daily_inventory_value
),
total_cogs AS (
    SELECT
        SUM(total_cost) AS total_cost
    FROM fact_sales
)
SELECT
    ROUND(t.total_cost, 2) AS total_cogs,
    ROUND(a.avg_inventory_value, 2) AS average_inventory_value,
    ROUND(
        t.total_cost / NULLIF(a.avg_inventory_value, 0),
        2
    ) AS inventory_turnover_ratio
FROM total_cogs t
CROSS JOIN average_inventory a;


-- ============================================================
-- END OF SQL ANALYSIS
-- ============================================================