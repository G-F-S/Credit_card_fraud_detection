## 📂 Dataset Source
The raw data used for this project is sourced from Kaggle: [Credit Card Fraud Detection Dataset](https://www.kaggle.com/datasets/kartik2112/fraud-detection). 

# 💳 Credit Card Fraud Detection Pipeline & SQL Analytics

A relational database project designed to ingest, model, and analyze credit card transaction data to identify fraud patterns, high-risk merchant categories, geographic vulnerabilities, and financial losses.

---

## 📌 Project Overview
This project establishes an end-to-end relational data model for monitoring and detecting fraudulent transactions. It processes raw transactional logs into a structured dimensional star schema to power  SQL analytics.

---

## 📐 Database Architecture & ERD

The data architecture transitions from an unnormalized staging layer to a normalized Star Schema optimized for analytical reporting:

*Staging Layer (`raw_transactions`): Preserves raw transactional logs for audit trails and initial ingestion.
*Fact Table (`transactions`): Stores core transactional metrics (`amt`, `is_fraud`, timestamps, location coordinates) and relational foreign keys.
*Dimension Tables (`customers`, `merchants`): Stores demographic, geographic, and business metadata.

## ⚙️ Data Pipeline & Engineering Workflow
The project is split into two modular, production-ready SQL scripts:

### 1. Schema Creation & ETL (`Fraud project - schema and tables creation.sql`)
1. Staging Layer: Initialized `raw_transactions` table to ingest raw CSV data.
2. Bulk Ingestion: Handled secure file paths and deployed `LOAD DATA INFILE` with `@dummy` variable mapping for missing columns.
3. Data Cleansing & Normalization: Extracted unique entities using `MIN()` deduplication algorithms to populate the `customers` and `merchants` dimensions.
4. Performance Tuning: Added staging indexes and chunked batch migration (`LIMIT 100000 OFFSET ...`) with expanded `net_read_timeout` to safely migrate 555k+ rows into the fact table without server crashes.

### 2. Analytical & Visualization Queries (`Fraud project - visualization queries.sql`)

1. Performance Optimization (`CREATE INDEX`): Implements targeted indexes on foreign keys and filter columns to ensure high-performance querying.
2. Overall Fraud Metrics & Financial KPIs: Computes global transaction volume, overall fraud counts, exact financial loss in USD, and global fraud rate percentages.
3. Merchant Category Risk: Evaluates which merchant categories carry the highest frequency and risk of fraudulent activities.
4. Top 10 High-Risk Customers: Identifies individual accounts exhibiting frequent fraudulent behavior, paired with geographic exposure.
5. Geographic Risk Matrix: Highlights states suffering the highest total financial losses and average transaction sizes due to fraud.
6. Transaction Amount Tier Analysis: Categorizes transactions into financial brackets (Micro, Small, Medium, Large) to evaluate whether fraudsters target low-value micro-transactions or high-ticket purchases. 
7. City Population Density Segmentation: Analyzes fraud distribution across urban centers versus small towns using conditional logic.
