-- One row per NEW KKBox subscriber (first payment on or after 1 Feb 2015),
-- with how long they stayed before their first churn.
-- Churn = no new payment within 30 days after the membership ran out.
-- The data ends on 28 Feb 2017: anyone we can't judge by then is "censored".
CREATE OR REPLACE TABLE kkbox_survival AS
WITH payments AS (
    SELECT
        msno,
        strptime(CAST(transaction_date AS VARCHAR), '%Y%m%d')::DATE       AS paid_on,
        strptime(CAST(membership_expire_date AS VARCHAR), '%Y%m%d')::DATE AS expires_on,
        payment_plan_days,
        plan_list_price,
        actual_amount_paid,
        is_auto_renew
    FROM transactions
    WHERE membership_expire_date >= transaction_date          -- drop impossible rows
),
ordered AS (
    SELECT
        *,
        ROW_NUMBER() OVER (PARTITION BY msno ORDER BY paid_on, expires_on) AS payment_number,
        MAX(expires_on) OVER (
            PARTITION BY msno ORDER BY paid_on, expires_on
            ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
        )                                                                  AS covered_until,
        LEAD(paid_on) OVER (PARTITION BY msno ORDER BY paid_on, expires_on) AS next_paid_on
    FROM payments
),
first_lapse AS (
    -- The first time the membership ran out and no payment followed within 30 days
    SELECT msno, MIN(covered_until) AS churn_date
    FROM ordered
    WHERE (next_paid_on IS NOT NULL AND next_paid_on > covered_until + 30)
       OR (next_paid_on IS NULL     AND covered_until + 30 <= DATE '2017-02-28')
    GROUP BY msno
)
SELECT
    f.msno,
    f.paid_on                                       AS start_date,
    f.payment_plan_days                             AS first_plan_days,
    f.plan_list_price                               AS first_list_price,
    f.actual_amount_paid                            AS first_amount_paid,
    f.plan_list_price - f.actual_amount_paid        AS first_discount,
    f.is_auto_renew                                 AS first_auto_renew,
    CASE WHEN l.churn_date IS NULL THEN 0 ELSE 1 END AS churned,
    COALESCE(l.churn_date, DATE '2017-02-28')       AS end_date,
    date_diff('day', f.paid_on, COALESCE(l.churn_date, DATE '2017-02-28')) AS days_subscribed
FROM ordered AS f
JOIN members AS m
  ON m.msno = f.msno
LEFT JOIN first_lapse AS l
  ON l.msno = f.msno
WHERE f.payment_number = 1
  AND f.paid_on >= DATE '2015-02-01'                 -- first payment seen after the data began
  AND m.registration_init_time >= 20150101;          -- and registered in 2015 or later: truly new