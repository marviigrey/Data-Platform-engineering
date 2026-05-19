{{ config(materialized='table', format='parquet') }}

SELECT
    merchant_id,
    total_transactions,
    total_volume,
    avg_transaction_amount,
    suspicious_count,
    suspicious_pct,
    avg_amount_zscore,
    primary_country,
    CASE
        WHEN suspicious_pct >= 50 THEN 'HIGH'
        WHEN suspicious_pct >= 20 THEN 'MEDIUM'
        ELSE 'LOW'
    END AS risk_tier
FROM {{ ref('int_merchant_risk_scores') }}
