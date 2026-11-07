/* 
Project: Credit Card Fraud Detection & Relational Schema Design
Script 2: Analytical & Visualization Queries
Description: Performance indexing and business intelligence queries used to drive insights and Power BI dashboards.
*/

-- 1. Performance Optimization: Indexing Foreign Keys and Filters
-- Adding indexes on frequently joined and filtered columns ensures that analytical queries run instantly.
CREATE INDEX idx_trans_customer ON transactions(customer_id);
CREATE INDEX idx_trans_merchant ON transactions(merchant_id);
CREATE INDEX idx_trans_fraud ON transactions(is_fraud);


-- 2. Overall Fraud Metrics & Financial Impact
-- Calculates high-level KPIs including total transaction counts, overall fraud volume, financial loss, and the global fraud rate percentage.
SELECT 
    COUNT(*) AS total_transactions,
    SUM(is_fraud) AS total_fraud_cases,
    CONCAT( ROUND(AVG(is_fraud) * 100, 2), '%') AS fraud_rate_percentage,
    ROUND(SUM(amt), 2) AS total_volume_usd,
    ROUND(SUM(CASE WHEN is_fraud = 1 THEN amt ELSE 0 END), 2) AS total_fraud_loss_usd
FROM transactions;


-- 3. Fraud Risk by Merchant Category (Using INNER JOIN)
-- Aggregates transaction volumes and fraud rates broken down by merchant category, ordered from highest risk to lowest.
SELECT 
    m.category,
    COUNT(t.trans_num) AS total_transactions,
    SUM(t.is_fraud) AS fraud_count,
    CONCAT( ROUND(AVG(t.is_fraud) * 100, 2), '%') AS fraud_rate_pct,
    ROUND(SUM(CASE WHEN t.is_fraud = 1 THEN t.amt ELSE 0 END), 2) AS total_fraud_amount
FROM transactions t
JOIN merchants m ON t.merchant_id = m.merchant_id
GROUP BY m.category
ORDER BY fraud_rate_pct DESC;


-- 4. Top 10 Highest-Risk Customers (Most Fraudulent Transactions)
-- Identifies individual customers with the highest frequency of fraudulent transactions, combining names, locations, and total financial exposure
SELECT 
    c.customer_id,
    CONCAT(c.first_name, ' ', c.last_name) AS customer_name,
    c.city,
    c.state,
    COUNT(t.trans_num) AS total_txns,
    SUM(t.is_fraud) AS fraud_count,
    ROUND(SUM(t.amt), 2) AS total_spent
FROM transactions t
JOIN customers c ON t.customer_id = c.customer_id
GROUP BY c.customer_id, customer_name, c.city, c.state
HAVING fraud_count > 0
ORDER BY fraud_count DESC
LIMIT 10;


-- 5. Geographic Risk Matrix: Top Fraudulent States & Average Loss
-- Which states suffer the highest financial exposure?
SELECT 
    c.state,
    COUNT(t.trans_num) AS total_transactions,
    SUM(t.is_fraud) AS fraud_cases,
    ROUND(SUM(CASE WHEN t.is_fraud = 1 THEN t.amt ELSE 0 END), 2) as total_fraud_loss_usd,
    ROUND(AVG(CASE WHEN t.is_fraud = 1 THEN t.amt END), 2) as avg_fraud_transaction_size
FROM transactions t
JOIN customers c ON t.customer_id = c.customer_id
GROUP BY c.state
ORDER BY total_fraud_loss_usd DESC
LIMIT 10;


-- 6. Transaction Amount Tier Analysis: Fraud Distribution by Amount Brackets
-- Do fraudsters target micro-transactions to stay undetected, or high-ticket items?
SELECT 
    CASE 
        WHEN t.amt < 20 THEN '1. Micro (<$20)'
        WHEN t.amt BETWEEN 20 AND 100 THEN '2. Small ($20-$100)'
        WHEN t.amt BETWEEN 100.01 AND 500 THEN '3. Medium ($100.01-$500)'
        ELSE '4. Large (>$500)'
    END AS amount_tier,
    COUNT(t.trans_num) AS total_transactions,
    SUM(t.is_fraud) AS fraud_cases,
    CONCAT( ROUND(AVG(t.is_fraud) * 100, 2), '%') AS fraud_rate_pct,
    ROUND(SUM(CASE WHEN t.is_fraud = 1 THEN t.amt ELSE 0 END), 2) AS total_fraud_loss_usd
FROM transactions t
GROUP BY amount_tier
ORDER BY amount_tier;


-- 7. Fraud Distribution & Financial Loss by City Size
-- Aggregates total fraud cases and monetary losses categorized by customer city population density tiers
SELECT 
 COUNT(t.trans_num) AS total_fraud_cases,
 SUM(t.amt) AS total_fraud_amount,
 CASE WHEN city_pop BETWEEN 1 AND 1000 THEN 'Small City'
 WHEN city_pop BETWEEN 1001 AND 10000 THEN 'Medium City'
 ELSE 'Large City'
 END AS Fraud_per_Cities
FROM transactions t
INNER JOIN customers c
 ON t.customer_id = c.customer_id
 WHERE t.is_fraud > 0
 GROUP BY CASE WHEN city_pop BETWEEN 1 AND 1000 THEN 'Small City'
 WHEN city_pop BETWEEN 1001 AND 10000 THEN 'Medium City'
 ELSE 'Large City'
 END
 ORDER BY total_fraud_cases
;








