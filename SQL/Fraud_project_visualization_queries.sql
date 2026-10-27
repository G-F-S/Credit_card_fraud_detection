/* 
Project: Credit Card Fraud Detection & Relational Schema Design
Script 2: Analytical & Visualization Queries
Description: Performance indexing and business intelligence queries used to drive insights and Power BI dashboards.
*/

-- 1. Performance Optimization: Indexing Foreign Keys and Filters
-- Adding indexes on frequently joined and filtered columns ensures that analytical queries and Power BI dashboards run instantly.
CREATE INDEX idx_trans_customer ON transactions(customer_id);
CREATE INDEX idx_trans_merchant ON transactions(merchant_id);
CREATE INDEX idx_trans_fraud ON transactions(is_fraud);


-- 2. Overall Fraud Metrics & Financial Impact
-- Calculates high-level KPIs including total transaction counts, overall fraud volume, financial loss, and the global fraud rate percentage.
SELECT 
    COUNT(*) AS total_transactions,
    SUM(is_fraud) AS total_fraud_cases,
    ROUND(AVG(is_fraud) * 100, 2) AS fraud_rate_percentage,
    ROUND(SUM(amt), 2) AS total_volume_usd,
    ROUND(SUM(CASE WHEN is_fraud = 1 THEN amt ELSE 0 END), 2) AS total_fraud_loss_usd
FROM transactions;

-- 3. Fraud Risk by Merchant Category (Using INNER JOIN)
-- Aggregates transaction volumes and fraud rates broken down by merchant category, ordered from highest risk to lowest.
SELECT 
    m.category,
    COUNT(t.trans_num) AS total_transactions,
    SUM(t.is_fraud) AS fraud_count,
    ROUND(AVG(t.is_fraud) * 100, 2) AS fraud_rate_pct,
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

-- 6. High-Risk Merchant Categories vs. Average Transaction Amount
-- Are fraudsters exploiting high-ticket categories (like travel or electronics) or low-ticket everyday categories (like groceries or gas)?
SELECT 
    m.category,
    COUNT(t.trans_num) AS total_transactions,
    SUM(t.is_fraud) AS fraud_cases,
    ROUND(AVG(CASE WHEN t.is_fraud = 1 THEN t.amt END), 2) AS avg_fraud_amt,
    ROUND(AVG(CASE WHEN t.is_fraud = 0 THEN t.amt END), 2) AS avg_legit_amt
FROM transactions t
JOIN merchants m ON t.merchant_id = m.merchant_id
GROUP BY m.category
ORDER BY fraud_cases DESC;

-- 7. Transaction Amount Tier Analysis: Fraud Distribution by Amount Brackets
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
    ROUND(AVG(t.is_fraud) * 100, 2) AS fraud_rate_pct,
    ROUND(SUM(CASE WHEN t.is_fraud = 1 THEN t.amt ELSE 0 END), 2) AS total_fraud_loss_usd
FROM transactions t
GROUP BY amount_tier
ORDER BY amount_tier;

-- 8. Velocity & Card Testing Detection: Rapid Successive Transactions
-- Identifies potential card-testing behavior by finding transactions occurring within a very short timeframe (e.g., <= 5 minutes apart) for the same customer.
WITH RankedTransactions AS (
    SELECT 
        t.customer_id,
        c.first_name,
        c.last_name,
        t.trans_num,
        t.trans_date_trans_time,
        t.amt,
        t.is_fraud,
        LAG(t.trans_date_trans_time) OVER (PARTITION BY t.customer_id ORDER BY t.trans_date_trans_time) AS prev_trans_time
    FROM transactions t
    JOIN customers c ON t.customer_id = c.customer_id
)
SELECT 
    customer_id,
    CONCAT(first_name, ' ', last_name) AS customer_name,
    trans_num,
    trans_date_trans_time,
    prev_trans_time,
    TIMESTAMPDIFF(MINUTE, prev_trans_time, trans_date_trans_time) AS diff_minutes,
    amt,
    CASE 
        WHEN is_fraud = 1 THEN 'Yes' 
        ELSE 'No' 
    END AS fraud_status
FROM RankedTransactions
WHERE TIMESTAMPDIFF(MINUTE, prev_trans_time, trans_date_trans_time) <= 5
ORDER BY trans_date_trans_time DESC
LIMIT 20;



