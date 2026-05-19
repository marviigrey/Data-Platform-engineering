{{ config(materialized='table', format='parquet') }}

SELECT
    merchant_id,
    COUNT(*) AS total_transactions,
    SUM(amount) AS total_volume,
    AVG(amount) AS avg_transaction_amount,
    SUM(CASE WHEN is_suspicious THEN 1 ELSE 0 END) AS suspicious_count,
    ROUND(
        SUM(CASE WHEN is_suspicious THEN 1.0 ELSE 0.0 END) / COUNT(*) * 100, 2
    ) AS suspicious_pct,
    AVG(amount_zscore) AS avg_amount_zscore,
    MAX(location_country) AS primary_country
FROM {{ ref('stg_transactions') }}
GROUP BY merchant_id
