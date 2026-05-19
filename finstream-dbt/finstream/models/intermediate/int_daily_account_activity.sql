{{ config(materialized='table', format='parquet') }}

SELECT
    account_id,
    transaction_date,
    COUNT(*) AS daily_txn_count,
    SUM(amount) AS daily_total_amount,
    AVG(amount) AS daily_avg_amount,
    SUM(CASE WHEN is_suspicious THEN 1 ELSE 0 END) AS daily_suspicious_count,
    COUNT(DISTINCT merchant_id) AS distinct_merchants,
    COUNT(DISTINCT location_country) AS distinct_countries
FROM {{ ref('stg_transactions') }}
GROUP BY account_id, transaction_date
