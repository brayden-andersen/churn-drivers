-- One row per KKBox subscriber in the March 2017 churn sample.
-- Plan details come from each member's last payment before 1 March 2017,
-- so nothing from the outcome month leaks in.
CREATE OR REPLACE TABLE kkbox_users AS
WITH last_payment AS (
    SELECT
        *,
        ROW_NUMBER() OVER (
            PARTITION BY msno
            ORDER BY transaction_date DESC, membership_expire_date DESC
        ) AS payment_rank
    FROM transactions
    WHERE transaction_date < 20170301
)
SELECT
    t.msno,
    t.is_churn,
    p.payment_plan_days                      AS plan_days,
    p.plan_list_price                        AS list_price,
    p.actual_amount_paid                     AS amount_paid,
    p.plan_list_price - p.actual_amount_paid AS discount,
    p.is_auto_renew,
    p.is_cancel,
    strptime(CAST(p.transaction_date AS VARCHAR), '%Y%m%d')::DATE       AS last_payment_date,
    strptime(CAST(m.registration_init_time AS VARCHAR), '%Y%m%d')::DATE AS registration_date
FROM train AS t
JOIN last_payment AS p
  ON p.msno = t.msno
 AND p.payment_rank = 1
LEFT JOIN members AS m
  ON m.msno = t.msno;