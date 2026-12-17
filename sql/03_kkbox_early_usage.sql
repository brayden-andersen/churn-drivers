-- Active days in each subscriber's first three weeks, read straight from the usage logs.
-- Week 1 (days 0-6 after the first payment) = activation.
-- Weeks 2-3 (days 7-20) = frequency.
CREATE OR REPLACE TABLE kkbox_early_usage AS
SELECT
    s.msno,
    COUNT(DISTINCT CASE WHEN l.log_date <  s.start_date + 7 THEN l.log_date END) AS active_days_week1,
    COUNT(DISTINCT CASE WHEN l.log_date >= s.start_date + 7 THEN l.log_date END) AS active_days_weeks2_3
FROM kkbox_survival AS s
LEFT JOIN (
    SELECT msno, strptime(date, '%Y%m%d')::DATE AS log_date
    FROM read_csv_auto('data/raw/kkbox/user_logs.csv', types = {'date': 'VARCHAR'})
) AS l
  ON  l.msno = s.msno
  AND l.log_date >= s.start_date
  AND l.log_date <  s.start_date + 21
GROUP BY s.msno;