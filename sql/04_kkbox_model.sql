-- The table the models will use: subscribers still with KKBox after their first 21 days.
-- Their first three weeks are the "before"; the churn clock starts on day 21.
CREATE OR REPLACE TABLE kkbox_model AS
SELECT
    s.*,
    u.active_days_week1,
    u.active_days_weeks2_3,
    s.days_subscribed - 21 AS days_after_week3
FROM kkbox_survival AS s
JOIN kkbox_early_usage AS u
  ON u.msno = s.msno
WHERE s.days_subscribed > 21;