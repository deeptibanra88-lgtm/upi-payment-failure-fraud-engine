
INSERT INTO payment_gateways (gateway_code, bank_partner, status, avg_latency_ms) VALUES
('SBI_UPI_01',   'State Bank of India', 'ACTIVE', 180),
('HDFC_UPI_01',  'HDFC Bank',           'ACTIVE', 140),
('ICICI_UPI_01', 'ICICI Bank',          'ACTIVE', 150),
('AXIS_UPI_01',  'Axis Bank',           'ACTIVE', 165),
('YES_UPI_01',   'Yes Bank',            'ACTIVE', 195);

INSERT INTO users (full_name, upi_handle, city, kyc_status, risk_tier, wallet_balance, created_at)
SELECT
    'User_' || g AS full_name,
    'user' || g || (ARRAY['@ybl', '@ibl', '@axl'])[1 + (g % 3)] AS upi_handle,
    (ARRAY['Bengaluru', 'Mumbai', 'Delhi', 'Hyderabad', 'Pune', 'Kolkata', 'Ranchi', 'Jamshedpur'])[1 + (g % 8)] AS city,
    CASE WHEN g % 10 = 0 THEN 'MIN_KYC' WHEN g % 25 = 0 THEN 'PENDING' ELSE 'VERIFIED' END AS kyc_status,
    CASE WHEN g IN (10, 25, 42, 77, 88) THEN 'HIGH' WHEN g % 7 = 0 THEN 'MEDIUM' ELSE 'LOW' END AS risk_tier,
    ROUND((500 + random() * 45000)::numeric, 2) AS wallet_balance,
    TIMESTAMP '2025-01-01 00:00:00' + (random() * INTERVAL '650 days') AS created_at
FROM generate_series(1, 500) AS g;

INSERT INTO merchants (merchant_name, category, settlement_bank, mdr_fee_pct, is_active)
SELECT
    'Merchant_' || g || '_' || (ARRAY['Mart', 'Foods', 'Pay', 'Store', 'Digital'])[1 + (g % 5)],
    (ARRAY['Groceries', 'Food & Dining', 'E-Commerce', 'Utilities', 'Gaming', 'Travel'])[1 + (g % 6)],
    (ARRAY['HDFC Bank', 'ICICI Bank', 'Axis Bank', 'State Bank of India'])[1 + (g % 4)],
    CASE WHEN g % 6 = 0 THEN 0.00 ELSE ROUND((0.40 + random() * 1.40)::numeric, 2) END,
    TRUE
FROM generate_series(1, 50) AS g;

INSERT INTO transactions (user_id, merchant_id, gateway_id, amount, txn_time, status, failure_code, device_id)
SELECT
    1 + floor(random() * 500)::int AS user_id,
    1 + floor(random() * 50)::int AS merchant_id,
    1 + floor(random() * 5)::int AS gateway_id,
    ROUND((15 + (random() ^ 2) * 12000)::numeric, 2) AS amount,
    TIMESTAMP '2026-11-01 00:00:00' + (random() * INTERVAL '70 days') AS txn_time,
    CASE
        WHEN r < 0.92 THEN 'SUCCESS'
        WHEN r < 0.985 THEN 'FAILED'
        ELSE 'DEBIT_PENDING_REVERSAL'
    END AS status,
    CASE
        WHEN r < 0.92 THEN NULL
        WHEN r < 0.945 THEN 'TECHNICAL_ISSUE_BANK'
        WHEN r < 0.965 THEN 'INSUFFICIENT_FUNDS'
        WHEN r < 0.980 THEN 'CONNECTION_TIMEOUT'
        ELSE 'TRANSACTION_DECLINED_PG'
    END AS failure_code,
    'DEV_' || md5((1 + floor(random() * 600)::int)::text) AS device_id
FROM (
    SELECT random() AS r FROM generate_series(1, 20000)
) sub;

INSERT INTO transactions (user_id, merchant_id, gateway_id, amount, txn_time, status, failure_code, device_id)
SELECT
    1 + floor(random() * 500)::int,
    1 + floor(random() * 50)::int,
    1, -- SBI_UPI_01
    ROUND((100 + random() * 4000)::numeric, 2),
    TIMESTAMP '2026-12-05 20:00:00' + (random() * INTERVAL '30 minutes'),
    CASE WHEN random() < 0.65 THEN 'FAILED' ELSE 'DEBIT_PENDING_REVERSAL' END,
    CASE WHEN random() < 0.80 THEN 'CONNECTION_TIMEOUT' ELSE 'TECHNICAL_ISSUE_BANK' END,
    'DEV_OUTAGE_' || g
FROM generate_series(1, 180) AS g;

INSERT INTO transactions (user_id, merchant_id, gateway_id, amount, txn_time, status, failure_code, device_id)
SELECT
    u.uid,
    10 + burst_num,
    2, -- HDFC_UPI_01
    ROUND((2500 + burst_num * 1100)::numeric, 2),
    TIMESTAMP '2026-12-08 14:10:00' + (burst_num * INTERVAL '40 seconds'),
    CASE WHEN burst_num < 6 THEN 'SUCCESS' ELSE 'FAILED' END,
    CASE WHEN burst_num < 6 THEN NULL ELSE 'VELOCITY_LIMIT_EXCEEDED' END,
    'DEV_FRAUD_BOT_' || u.uid
FROM (VALUES (10), (25), (42)) AS u(uid)
CROSS JOIN generate_series(1, 6) AS burst_num;

INSERT INTO transactions (user_id, merchant_id, gateway_id, amount, txn_time, status, failure_code, device_id) VALUES
(77, 15, 3, 1.00,     '2026-12-09 02:15:00', 'SUCCESS', NULL, 'DEV_PROBE_77'),
(77, 15, 3, 28500.00, '2026-12-09 02:17:30', 'SUCCESS', NULL, 'DEV_PROBE_77'),
(88, 22, 4, 2.00,     '2026-12-10 03:40:00', 'SUCCESS', NULL, 'DEV_PROBE_88'),
(88, 22, 4, 34000.00, '2026-12-10 03:42:10', 'SUCCESS', NULL, 'DEV_PROBE_88');

SELECT status, COUNT(*) AS total_txns FROM transactions GROUP BY status ORDER BY total_txns DESC;
