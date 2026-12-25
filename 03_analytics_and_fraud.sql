
WITH gateway_buckets AS (
    SELECT
        pg.gateway_code,
        pg.bank_partner,

        DATE_TRUNC('hour', t.txn_time)
            + INTERVAL '15 minutes'
            * FLOOR(EXTRACT(MINUTE FROM t.txn_time) / 15.0)
            AS time_bucket,

        COUNT(*) AS total_txns,

        COUNT(*) FILTER (
            WHERE t.status <> 'SUCCESS'
        ) AS failed_txns,

        COUNT(*) FILTER (
            WHERE t.failure_code = 'CONNECTION_TIMEOUT'
        ) AS timeout_txns

    FROM transactions t

    JOIN payment_gateways pg
        ON t.gateway_id = pg.gateway_id

    GROUP BY
        pg.gateway_code,
        pg.bank_partner,
        time_bucket
)

SELECT
    gateway_code,
    bank_partner,
    time_bucket,
    total_txns,
    failed_txns,
    timeout_txns,

    ROUND(
        (failed_txns::NUMERIC / total_txns) * 100,
        2
    ) AS failure_rate_pct,

    CASE
        WHEN (failed_txns::NUMERIC / total_txns) >= 0.25
            THEN 'CRITICAL_REROUTING_RECOMMENDED'

        WHEN (failed_txns::NUMERIC / total_txns) >= 0.10
            THEN 'WARNING_DEGRADED'

        ELSE 'HEALTHY'
    END AS gateway_health_status

FROM gateway_buckets

WHERE total_txns >= 10

ORDER BY
    failure_rate_pct DESC,
    total_txns DESC

LIMIT 15;


WITH velocity_check AS (
    SELECT
        t.txn_id,
        t.user_id,
        u.upi_handle,
        t.amount,
        t.txn_time,
        t.status,
        t.device_id,

        COUNT(*) OVER (
            PARTITION BY t.user_id
            ORDER BY t.txn_time
            RANGE BETWEEN INTERVAL '5 minutes' PRECEDING
            AND CURRENT ROW
        ) AS txns_in_last_5min,

        SUM(t.amount) OVER (
            PARTITION BY t.user_id
            ORDER BY t.txn_time
            RANGE BETWEEN INTERVAL '5 minutes' PRECEDING
            AND CURRENT ROW
        ) AS spend_in_last_5min

    FROM transactions t

    JOIN users u
        ON t.user_id = u.user_id
)

SELECT
    txn_id,
    user_id,
    upi_handle,
    amount,
    txn_time,
    status,
    device_id,
    txns_in_last_5min,
    spend_in_last_5min

FROM velocity_check

WHERE txns_in_last_5min >= 5

ORDER BY
    user_id,
    txn_time;


WITH txn_sequence AS (
    SELECT
        t.txn_id,
        t.user_id,
        u.upi_handle,

        t.amount AS curr_amount,
        t.txn_time AS curr_txn_time,

        LAG(t.amount) OVER (
            PARTITION BY t.user_id
            ORDER BY t.txn_time, t.txn_id
        ) AS prev_amount,

        LAG(t.txn_time) OVER (
            PARTITION BY t.user_id
            ORDER BY t.txn_time, t.txn_id
        ) AS prev_txn_time

    FROM transactions t

    JOIN users u
        ON t.user_id = u.user_id

    WHERE t.status = 'SUCCESS'
)

SELECT
    txn_id,
    user_id,
    upi_handle,

    prev_amount AS test_probe_amt,
    curr_amount AS drain_amt,

    ROUND(
        EXTRACT(
            EPOCH FROM (curr_txn_time - prev_txn_time)
        ) / 60.0,
        2
    ) AS mins_between_txns

FROM txn_sequence

WHERE prev_amount BETWEEN 1 AND 10

  AND curr_amount >= 10000

  AND (curr_txn_time - prev_txn_time)
      <= INTERVAL '10 minutes';


SELECT
    m.merchant_id,
    m.merchant_name,
    m.category,

    COUNT(t.txn_id) FILTER (
        WHERE t.status = 'SUCCESS'
    ) AS successful_txns,

    COALESCE(
        SUM(t.amount) FILTER (
            WHERE t.status = 'SUCCESS'
        ),
        0
    ) AS gross_volume,

    ROUND(
        COALESCE(
            SUM(
                t.amount * (m.mdr_fee_pct / 100.0)
            ) FILTER (
                WHERE t.status = 'SUCCESS'
            ),
            0
        ),
        2
    ) AS mdr_fee_collected,

    ROUND(
        COALESCE(
            SUM(
                t.amount * (1 - m.mdr_fee_pct / 100.0)
            ) FILTER (
                WHERE t.status = 'SUCCESS'
            ),
            0
        ),
        2
    ) AS net_merchant_payout,

    COUNT(t.txn_id) FILTER (
        WHERE t.status = 'DEBIT_PENDING_REVERSAL'

          AND t.txn_time <
              TIMESTAMP '2027-01-10 00:00:00'
              - INTERVAL '24 hours'
    ) AS overdue_t1_reversals

FROM merchants m

LEFT JOIN transactions t
    ON m.merchant_id = t.merchant_id

GROUP BY
    m.merchant_id,
    m.merchant_name,
    m.category

ORDER BY
    gross_volume DESC

LIMIT 15;



WITH velocity_flagged AS (
    SELECT
        txn_id,
        txn_time,

        COUNT(*) OVER (
            PARTITION BY user_id
            ORDER BY txn_time
            RANGE BETWEEN INTERVAL '5 minutes' PRECEDING
            AND CURRENT ROW
        ) AS txns_in_5min

    FROM transactions
)

INSERT INTO fraud_alerts (
    txn_id,
    txn_time,
    rule_triggered,
    risk_score,
    resolution_status
)

SELECT
    vf.txn_id,
    vf.txn_time,
    'VELOCITY_5_IN_5MIN',
    92,
    'OPEN'

FROM velocity_flagged vf

WHERE vf.txns_in_5min >= 5

AND NOT EXISTS (
    SELECT 1

    FROM fraud_alerts fa

    WHERE fa.txn_id = vf.txn_id

      AND fa.rule_triggered = 'VELOCITY_5_IN_5MIN'
);


SELECT *
FROM fraud_alerts
ORDER BY flagged_at DESC;