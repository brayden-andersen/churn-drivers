-- First-time Hacker News posters per month
WITH first_posts AS (
  SELECT
    `by` AS username,
    MIN(timestamp) AS first_post_at      -- each user's earliest post
  FROM `bigquery-public-data.hacker_news.full`
  WHERE `by` IS NOT NULL
    AND type IN ('story', 'comment')
  GROUP BY username
)
SELECT
  DATE_TRUNC(DATE(first_post_at), MONTH) AS month,
  COUNT(*) AS new_posters
FROM first_posts
GROUP BY month
ORDER BY month;
