
CREATE OR REPLACE VIEW user_ml_risk_features AS
WITH ref_clock AS (
    SELECT TIMESTAMP '2026-12-08 14:15:00' AS eval_time
)
SELECT
    u.user_id,
    u.upi_handle,
    u.kyc_status,
    u.risk_tier,
    COUNT(t.txn_id) FILTER (
        WHERE t.txn_time BETWEEN (rc.eval_time - INTERVAL '10 minutes') AND rc.eval_time
    ) AS txns_last_10m,
    COALESCE(SUM(t.amount) FILTER (
        WHERE t.txn_time BETWEEN (rc.eval_time - INTERVAL '10 minutes') AND rc.eval_time
    ), 0) AS spend_last_10m,
    COUNT(DISTINCT t.merchant_id) FILTER (
        WHERE t.txn_time BETWEEN (rc.eval_time - INTERVAL '1 hour') AND rc.eval_time
    ) AS distinct_merchants_1h,
    ROUND(
        COALESCE(AVG(t.amount) FILTER (
            WHERE t.txn_time BETWEEN (rc.eval_time - INTERVAL '30 days') AND rc.eval_time
              AND t.status = 'SUCCESS'
        ), 0), 2
    ) AS avg_txn_amt_30d
FROM users u
CROSS JOIN ref_clock rc
LEFT JOIN transactions t ON u.user_id = t.user_id
GROUP BY u.user_id, u.upi_handle, u.kyc_status, u.risk_tier;

SELECT *
FROM user_ml_risk_features
WHERE txns_last_10m > 0
ORDER BY txns_last_10m DESC, spend_last_10m DESC
LIMIT 10;

BEGIN TRANSACTION ISOLATION LEVEL REPEATABLE READ;

SELECT user_id, upi_handle, wallet_balance
FROM users
WHERE user_id = 1
FOR UPDATE;

UPDATE users
SET wallet_balance = wallet_balance - 500.00
WHERE user_id = 1
  AND wallet_balance >= 500.00;

COMMIT;

SELECT user_id, upi_handle, wallet_balance FROM users WHERE user_id = 1;

EXPLAIN ANALYZE
SELECT gateway_id, status, COUNT(*)
FROM transactions
WHERE gateway_id = 1
  AND txn_time BETWEEN '2026-12-05 20:00:00' AND '2026-12-05 20:30:00'
GROUP BY gateway_id, status;

CREATE INDEX IF NOT EXISTS idx_txn_gateway_time
    ON transactions (gateway_id, txn_time);

CREATE INDEX IF NOT EXISTS idx_txn_user_time
    ON transactions (user_id, txn_time);

ANALYZE transactions;

EXPLAIN ANALYZE
SELECT gateway_id, status, COUNT(*)
FROM transactions
WHERE gateway_id = 1
  AND txn_time BETWEEN '2026-12-05 20:00:00' AND '2026-12-05 20:30:00'
GROUP BY gateway_id, status;
