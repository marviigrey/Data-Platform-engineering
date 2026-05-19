{{ config(materialized='table', format='parquet') }}

SELECT
    transaction_date,
    COUNT(*) AS total_transactions,
    SUM(CASE WHEN is_suspicious THEN 1 ELSE 0 END) AS suspicious_count,
    ROUND(
        SUM(CASE WHEN is_suspicious THEN 1.0 ELSE 0.0 END) / COUNT(*) * 100, 2
    ) AS suspicious_pct,
    SUM(amount) AS total_volume,
    SUM(CASE WHEN is_suspicious THEN amount ELSE 0 END) AS suspicious_volume,
    AVG(CASE WHEN is_suspicious THEN amount END) AS avg_suspicious_amount
FROM {{ ref('stg_transactions') }}
GROUP BY transaction_date
ORDER BY transaction_date DESC