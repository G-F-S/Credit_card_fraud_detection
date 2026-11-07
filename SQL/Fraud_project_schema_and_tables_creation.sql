/* 
Project: Credit Card Fraud Detection & Relational Schema Design
Script 1: Database Creation and Staging Table Setup
 Description: Initializes the MySQL database and creates the raw staging table to ingest unnormalized transaction logs
*/

-- 1. Database creation
CREATE DATABASE IF NOT EXISTS fraud_db;
USE fraud_db;

-- 2. Creating staging table (Raw Data)
CREATE TABLE IF NOT EXISTS raw_transactions (
    trans_date_trans_time DATETIME,
    cc_num BIGINT,
    merchant VARCHAR(255),
    category VARCHAR(100),
    amt DECIMAL(10, 2),
    first VARCHAR(100),
    last VARCHAR(100),
    gender CHAR(1),
    street VARCHAR(255),
    city VARCHAR(100),
    state CHAR(2),
    zip VARCHAR(10),
    lat DECIMAL(10, 6),
    longitude DECIMAL(10, 6), 
    city_pop INT,
    job VARCHAR(255),
    dob DATE,
    trans_num VARCHAR(100),
    unix_time BIGINT,
    merch_lat DECIMAL(10, 6),
    merch_long DECIMAL(10, 6),
    is_fraud TINYINT(1)
);


-- 3. Check Secure File Directory (Required for LOAD DATA INFILE)
-- Note: Use the path returned here to place your raw CSV file if loading via script
SHOW VARIABLES LIKE 'secure_file_priv';

-- 4. Load Raw CSV Data into Staging Table
-- Note: Ensure the CSV file is placed in your MySQL server's designated secure upload directory.
LOAD DATA INFILE 'C:/ProgramData/MySQL/MySQL Server 8.0/Uploads/fraudTest.csv'
INTO TABLE raw_transactions
FIELDS TERMINATED BY ',' 
ENCLOSED BY '"'
LINES TERMINATED BY '\r\n'
IGNORE 1 LINES
(
    @dummy,                  -- Discard the very first column with the progressive index (0, 1, 2...)
    trans_date_trans_time,
    cc_num,
    merchant,
    category,
    amt,
    first,
    last,
    gender,
    street,
    city,
    state,
    zip,
    lat,
    longitude,
    city_pop,
    job,
    dob,
    trans_num,
    unix_time,
    merch_lat,
    merch_long,
    is_fraud
);

-- 5. checking that data has been loaded successfully
SELECT COUNT(*) FROM raw_transactions;


-- 6. Create Customers Dimension Table
-- A dimension table holds descriptive context (the "who", "what", "where") about your business entities.
CREATE TABLE customers (
    customer_id INT AUTO_INCREMENT PRIMARY KEY,
    cc_num VARCHAR(20) UNIQUE,
    first_name VARCHAR(100),
    last_name VARCHAR(100),
    gender VARCHAR(10),
    street VARCHAR(255),
    city VARCHAR(100),
    state VARCHAR(50),
    zip INT,
    lat DECIMAL(9,6),
    long_ DECIMAL(9,6),
    city_pop INT,
    job VARCHAR(255),
    dob DATE
);

-- 7. Create Merchants Dimension Table
CREATE TABLE merchants (
    merchant_id INT AUTO_INCREMENT PRIMARY KEY,
    merchant_name VARCHAR(255) UNIQUE,
    category VARCHAR(100)
);

-- 8. Create Transactions Fact Table
-- A fact table holds the measurable, quantitative events (the "how much", "when", "did fraud happen?") of your business
CREATE TABLE transactions (
    trans_num VARCHAR(100) PRIMARY KEY,
    trans_date_trans_time DATETIME,
    customer_id INT,
    merchant_id INT,
    amt DECIMAL(10,2),
    unix_time BIGINT,
    merch_lat DECIMAL(9,6),
    merch_long DECIMAL(9,6),
    is_fraud TINYINT,
    FOREIGN KEY (customer_id) REFERENCES customers(customer_id),
    FOREIGN KEY (merchant_id) REFERENCES merchants(merchant_id)
);


-- 9. Populate Customers table
-- The MIN() function serves two main purposes: satisfying SQL grouping rules and acting as a deduplication tool to extract a single, clean profile for each unique customer (cc_num)
INSERT INTO customers (
    cc_num, first_name, last_name, gender, street, 
    city, state, zip, lat, long_, city_pop, job, dob
)
SELECT 
    cc_num,
    MIN(first) AS first_name,
    MIN(last) AS last_name,
    MIN(gender) AS gender,
    MIN(street) AS street,
    MIN(city) AS city,
    MIN(state) AS state,
    MIN(zip) AS zip,
    MIN(lat) AS lat,
    MIN(longitude) AS long_,
    MIN(city_pop) AS city_pop,
    MIN(job) AS job,
    MIN(dob) AS dob
FROM raw_transactions
GROUP BY cc_num;


-- 10. Populate Merchants Table Uniquely
-- Extracts unique merchant names and categories from the raw data using MIN() for grouping compliance.
INSERT INTO merchants (merchant_name, category)
SELECT 
    merchant,
    MIN(category) AS category
FROM raw_transactions
GROUP BY merchant;

-- 11. Performance Optimization: Indexing the Staging Table
-- Creating indexes on foreign key look-up columns significantly speeds up the upcoming data migration queries when joining raw data to dimension tables
CREATE INDEX idx_raw_cc ON raw_transactions(cc_num);
CREATE INDEX idx_raw_merchant ON raw_transactions(merchant);

-- 12. Increasing timeout 
SET GLOBAL net_read_timeout = 800;
SET GLOBAL net_write_timeout = 800;

-- 13. Populate Transactions Table
-- Insert your data in manageable batches of 100,000 rows using LIMIT and OFFSET
INSERT INTO transactions (trans_num, trans_date_trans_time, customer_id, merchant_id, amt, unix_time, merch_lat, merch_long, is_fraud)
SELECT rt.trans_num, rt.trans_date_trans_time, c.customer_id, m.merchant_id, rt.amt, rt.unix_time, rt.merch_lat, rt.merch_long, rt.is_fraud
FROM raw_transactions rt
JOIN customers c ON rt.cc_num = c.cc_num
JOIN merchants m ON rt.merchant = m.merchant_name
LIMIT 100000;

-- Batch 2 (Rows 100,001 to 200,000)
INSERT INTO transactions (trans_num, trans_date_trans_time, customer_id, merchant_id, amt, unix_time, merch_lat, merch_long, is_fraud)
SELECT rt.trans_num, rt.trans_date_trans_time, c.customer_id, m.merchant_id, rt.amt, rt.unix_time, rt.merch_lat, rt.merch_long, rt.is_fraud
FROM raw_transactions rt
JOIN customers c ON rt.cc_num = c.cc_num
JOIN merchants m ON rt.merchant = m.merchant_name
LIMIT 100000 OFFSET 100000;

-- Batch 3 (Rows 200,001 to 300,000)
INSERT INTO transactions (trans_num, trans_date_trans_time, customer_id, merchant_id, amt, unix_time, merch_lat, merch_long, is_fraud)
SELECT rt.trans_num, rt.trans_date_trans_time, c.customer_id, m.merchant_id, rt.amt, rt.unix_time, rt.merch_lat, rt.merch_long, rt.is_fraud
FROM raw_transactions rt
JOIN customers c ON rt.cc_num = c.cc_num
JOIN merchants m ON rt.merchant = m.merchant_name
LIMIT 100000 OFFSET 200000;

-- Batch 4 (Rows 300,001 to 400,000)
INSERT INTO transactions (trans_num, trans_date_trans_time, customer_id, merchant_id, amt, unix_time, merch_lat, merch_long, is_fraud)
SELECT rt.trans_num, rt.trans_date_trans_time, c.customer_id, m.merchant_id, rt.amt, rt.unix_time, rt.merch_lat, rt.merch_long, rt.is_fraud
FROM raw_transactions rt
JOIN customers c ON rt.cc_num = c.cc_num
JOIN merchants m ON rt.merchant = m.merchant_name
LIMIT 100000 OFFSET 300000;

-- Batch 5 (Rows 400,001 to 500,000)
INSERT INTO transactions (trans_num, trans_date_trans_time, customer_id, merchant_id, amt, unix_time, merch_lat, merch_long, is_fraud)
SELECT rt.trans_num, rt.trans_date_trans_time, c.customer_id, m.merchant_id, rt.amt, rt.unix_time, rt.merch_lat, rt.merch_long, rt.is_fraud
FROM raw_transactions rt
JOIN customers c ON rt.cc_num = c.cc_num
JOIN merchants m ON rt.merchant = m.merchant_name
LIMIT 100000 OFFSET 400000;


-- Batch 6 (Rows 500,001 to the End)
INSERT INTO transactions (trans_num, trans_date_trans_time, customer_id, merchant_id, amt, unix_time, merch_lat, merch_long, is_fraud)
SELECT rt.trans_num, rt.trans_date_trans_time, c.customer_id, m.merchant_id, rt.amt, rt.unix_time, rt.merch_lat, rt.merch_long, rt.is_fraud
FROM raw_transactions rt
JOIN customers c ON rt.cc_num = c.cc_num
JOIN merchants m ON rt.merchant = m.merchant_name
LIMIT 100000 OFFSET 500000;

-- checking that data has been loaded successfully in Merchants table
SELECT COUNT(*) AS total_merchants FROM merchants;

-- checking that data has been loaded successfully in Transactions table
SELECT COUNT(*) AS total_transactions FROM transactions;

-- checking that data has been loaded successfully in Customers table
SELECT COUNT(*) AS total_customers FROM customers;





