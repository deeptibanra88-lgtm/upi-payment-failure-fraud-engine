# title 
UPI Payment Failure Analysis & Fraud Detection Engine (SQL Simulation Module).

 # overview

This project is a standalone PostgreSQL database and analytics module built to study how UPI payment failures and fraud patterns work behind the scenes.

 It is not connected to any live banks or real payment gateways—instead, it runs on a synthetic dataset of 20,202 simulated transactions that I generated to test SQL queries, catch simulated gateway outages, and flag suspicious activity like velocity bursts and micro-probing.

## Tools & Technologies

- **Database:** PostgreSQL 14+
- **Database Client:** pgAdmin 4
- **Query Language:** SQL
- **Core Concepts:**
  - Relational Database Design
  - Primary Keys and Foreign Keys
  - CHECK Constraints
  - Database Normalisation
  - Table Partitioning
  - Common Table Expressions (CTEs)
  - Window Functions (LAG, COUNT, SUM, RANGE BETWEEN)
  - Aggregate Functions
  - Conditional Logic (CASE WHEN)
  - Transaction Management and Row-Level Locking (FOR UPDATE)
  - Composite Indexing
  - Query Performance Analysis (EXPLAIN ANALYZE)

## What This Project Does

### 1. Bank Gateway Health Monitoring

Analyses payment gateway performance using 15-minute time intervals.

- Monitors total and failed transactions.
- Identifies bank connection timeouts and technical failures.
- Calculates gateway failure percentages.
- Classifies gateway health into HEALTHY, WARNING_DEGRADED, and CRITICAL_REROUTING_NOW categories.

### 2. SQL-Based Fraud Pattern Detection

Identifies suspicious transaction behaviour using predefined SQL rules.

**Velocity-Based Detection**
- Uses sliding five-minute time windows.
- Identifies users performing five or more transactions within five minutes.
- Calculates transaction counts and spending amounts within the window.

**Micro-Transaction Probing Detection**
- Uses the LAG() window function to examine previous transactions.
- Identifies small successful transactions between ₹1 and ₹10 followed by large transactions of ₹10,000 or more.
- Checks whether the transactions occurred within ten minutes.

### 3. Merchant Settlement & Reversal Auditing

Analyses merchant transactions and settlement amounts.

- Calculates successful transaction counts.
- Determines gross transaction volume.
- Calculates Merchant Discount Rate (MDR) fees.
- Calculates net merchant payouts after MDR deductions.
- Identifies pending reversals exceeding the project's simulated 24-hour monitoring threshold.

### 4. Database Concurrency & Wallet Management

Demonstrates database transaction management and concurrency control.

- Uses REPEATABLE READ transaction isolation.
- Implements row-level locking using FOR UPDATE.
- Demonstrates conditional wallet balance deduction.
- Uses COMMIT to complete the transaction.

### 5. ML-Ready Behavioural Feature View

Creates a SQL VIEW named `user_ml_risk_features` to prepare behavioural metrics for potential machine learning applications.

The view calculates:

- Number of transactions within the last 10 minutes.
- Total spending within the last 10 minutes.
- Number of distinct merchants used within one hour.
- Average successful transaction amount over 30 days.

The evaluation uses a predefined reference timestamp to analyse the simulated transaction scenario.

### 6. Query Performance Analysis

Demonstrates query performance investigation using PostgreSQL.

- Uses EXPLAIN ANALYZE to inspect query execution.
- Creates composite indexes on gateway_id and txn_time.
- Creates composite indexes on user_id and txn_time.
- Updates database statistics using ANALYZE.
- Compares execution plans before and after indexing.

## Database Schema

The database consists of five relational tables:

| Table | Description |
|---|---|
| users | Stores customer profiles, KYC information, risk tiers and wallet balances. |
| merchants | Stores merchant details, business categories and MDR fee percentages. |
| payment_gateways | Stores bank gateway information, status and average latency. |
| transactions | Stores UPI transaction details, amounts, timestamps and payment statuses. |
| fraud_alerts | Maintains an audit record of transactions flagged by the velocity detection query. |

### Entity Relationship Diagram

The ER diagram illustrates the relationships between users, merchants, payment gateways, transactions and fraud alerts.

![UPI Database ER Diagram](ER DIAGRAM.png)

## Project Structure

```text
upi-fraud-gateway-engine/
│
├── 01_schema.sql
├── 02_seed_data.sql
├── 03_analytics_and_fraud.sql
├── 04_ml_view_and_tuning.sql
│
├── README.md
└── er_diagram.png
```

## Files in This Repository

| File | Description |
|---|---|
| 01_schema.sql | Creates five relational tables, constraints, foreign keys and monthly transaction partitions. |
| 02_seed_data.sql | Generates 500 users, 50 merchants, 5 payment gateways and 20,202 simulated transactions. |
| 03_analytics_and_fraud.sql | Performs gateway health analysis, velocity detection, micro-transaction probing analysis, merchant settlement calculations and velocity alert logging. |
| 04_ml_view_and_tuning.sql | Creates behavioural feature views, demonstrates transaction locking and performs query performance comparisons using indexes. |
| er_diagram.png | Visual representation of the database schema and relationships. |
| README.md | Project documentation. |

## How to Run the Project Locally

### Prerequisites

- PostgreSQL 14 or later.
- pgAdmin 4.

### Execution Steps

1. Open pgAdmin 4 and connect to your PostgreSQL server.
2. Create a new database named `upi_engine_db`.
3. Open the Query Tool inside the newly created database.
4. Execute the SQL scripts in the following order:

```text
01_schema.sql
02_seed_data.sql
03_analytics_and_fraud.sql
04_ml_view_and_tuning.sql
```

5. Explore the generated tables and execute the analytical queries.
6. Examine the fraud detection results, gateway health reports and merchant settlement calculations.

**Important:** Execute the schema script in a fresh, dedicated project database. It contains DROP TABLE IF EXISTS statements with CASCADE, which can remove existing project tables and dependent objects.

## Project Scope & Limitations

- All transaction records are simulated and do not represent actual UPI payment data.
- Fraud detection uses predefined SQL rules and simulated suspicious transaction patterns.
- Gateway health analysis generates routing recommendations but does not implement automatic payment rerouting.
- The fraud alert logging query records velocity-based alerts; the micro-transaction probing query produces analytical results separately.
- The ML feature view prepares behavioural metrics for future machine learning applications. No ML model is trained or deployed.
- The wallet locking section demonstrates database concurrency concepts using a simulated balance deduction.
- The 24-hour pending reversal check uses a predefined project reference timestamp and is not a live regulatory compliance check.
- Query performance improvements should be evaluated using actual execution plans and execution times.

## Key Learning Outcomes

Through this project, I explored:

- Designing relational databases using PostgreSQL.
- Creating tables with primary keys, foreign keys and constraints.
- Generating and managing simulated transaction datasets.
- Writing analytical SQL queries using CTEs and window functions.
- Identifying suspicious transaction patterns using SQL.
- Analysing payment gateway failures.
- Calculating merchant settlements and MDR fees.
- Understanding transaction isolation and row-level locking.
- Investigating query performance using indexing and EXPLAIN ANALYZE.

## Future Improvements

- Integrating a machine learning model for behavioural risk prediction.
- Developing a dashboard for transaction and gateway monitoring.
- Implementing automated transaction monitoring.
- Exploring real-time payment failure alerts.
- Improving fraud alert management and duplicate prevention.