
DROP TABLE IF EXISTS fraud_alerts CASCADE;
DROP TABLE IF EXISTS transactions CASCADE;
DROP TABLE IF EXISTS payment_gateways CASCADE;
DROP TABLE IF EXISTS merchants CASCADE;
DROP TABLE IF EXISTS users CASCADE;

CREATE TABLE users (
    user_id SERIAL PRIMARY KEY,
    full_name VARCHAR(100) NOT NULL,
    upi_handle VARCHAR(60) UNIQUE NOT NULL,
    city VARCHAR(50) NOT NULL,
    kyc_status VARCHAR(20) NOT NULL CHECK (kyc_status IN ('VERIFIED', 'MIN_KYC', 'PENDING')),
    risk_tier VARCHAR(15) NOT NULL DEFAULT 'LOW' CHECK (risk_tier IN ('LOW', 'MEDIUM', 'HIGH')),
    wallet_balance NUMERIC(12, 2) NOT NULL DEFAULT 0.00 CHECK (wallet_balance >= 0),
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE merchants (
    merchant_id SERIAL PRIMARY KEY,
    merchant_name VARCHAR(100) NOT NULL,
    category VARCHAR(50) NOT NULL, -- e.g., 'E-Commerce', 'Utilities', 'Gaming', 'Groceries'
    settlement_bank VARCHAR(50) NOT NULL,
    mdr_fee_pct NUMERIC(4, 2) NOT NULL DEFAULT 0.00 CHECK (mdr_fee_pct >= 0 AND mdr_fee_pct <= 5.00),
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    onboarded_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE payment_gateways (
    gateway_id SERIAL PRIMARY KEY,
    gateway_code VARCHAR(30) UNIQUE NOT NULL, -- e.g., 'SBI_UPI_01', 'HDFC_UPI_01'
    bank_partner VARCHAR(50) NOT NULL,
    status VARCHAR(20) NOT NULL DEFAULT 'ACTIVE' CHECK (status IN ('ACTIVE', 'DEGRADED', 'DOWN')),
    avg_latency_ms INT NOT NULL DEFAULT 150 CHECK (avg_latency_ms >= 0)
);

CREATE TABLE transactions (
    txn_id BIGSERIAL,
    user_id INT NOT NULL REFERENCES users(user_id),
    merchant_id INT NOT NULL REFERENCES merchants(merchant_id),
    gateway_id INT NOT NULL REFERENCES payment_gateways(gateway_id),
    amount NUMERIC(12, 2) NOT NULL CHECK (amount > 0),
    txn_time TIMESTAMP NOT NULL,
    status VARCHAR(25) NOT NULL CHECK (
        status IN ('SUCCESS', 'FAILED', 'DEBIT_PENDING_REVERSAL', 'REVERSED')
    ),
    failure_code VARCHAR(50), -- NULL when status = 'SUCCESS'
    device_id VARCHAR(64) NOT NULL,
    PRIMARY KEY (txn_id, txn_time),
    -- Enforce realistic error codes based on transaction status
    CONSTRAINT chk_failure_code_logic CHECK (
        (status = 'SUCCESS' AND failure_code IS NULL) OR
        (status <> 'SUCCESS' AND failure_code IN (
            'TECHNICAL_ISSUE_BANK',
            'CONNECTION_TIMEOUT',
            'AUTHENTICATION_FAILED',
            'INSUFFICIENT_FUNDS',
            'TRANSACTION_DECLINED_PG',
            'VELOCITY_LIMIT_EXCEEDED'
        ))
    )
) PARTITION BY RANGE (txn_time);

CREATE TABLE transactions_2026_11 PARTITION OF transactions
    FOR VALUES FROM ('2026-11-01 00:00:00') TO ('2026-12-01 00:00:00');

CREATE TABLE transactions_2026_12 PARTITION OF transactions
    FOR VALUES FROM ('2026-12-01 00:00:00') TO ('2027-01-01 00:00:00');

CREATE TABLE transactions_2027_01 PARTITION OF transactions
    FOR VALUES FROM ('2027-01-01 00:00:00') TO ('2027-02-01 00:00:00');

-- 5. FRAUD ALERTS TABLE (Audit Log for Flagged Transactions)
CREATE TABLE fraud_alerts (
    alert_id SERIAL PRIMARY KEY,
    txn_id BIGINT NOT NULL,
    txn_time TIMESTAMP NOT NULL,
    rule_triggered VARCHAR(50) NOT NULL, -- e.g., 'VELOCITY_5_IN_5MIN', 'MICRO_PROBING'
    risk_score INT NOT NULL CHECK (risk_score BETWEEN 1 AND 100),
    resolution_status VARCHAR(20) NOT NULL DEFAULT 'OPEN' CHECK (
        resolution_status IN ('OPEN', 'CONFIRMED_FRAUD', 'FALSE_POSITIVE')
    ),
    flagged_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (txn_id, txn_time) REFERENCES transactions(txn_id, txn_time)
);
