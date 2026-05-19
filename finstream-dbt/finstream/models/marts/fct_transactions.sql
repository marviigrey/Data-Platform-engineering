{{ config(materialized='table', format='parquet') }}

SELECT
    t.transaction_id,
    t.transaction_ts,
    t.transaction_date,
    t.transaction_hour,
    t.account_id,
    t.merchant_id,
    t.amount,
    t.currency,
    t.transaction_type,
    t.location_country,
    t.location_city,
    t.is_international,
    t.velocity_flag,
    t.amount_zscore,
    t.geo_anomaly,
    t.is_new_device,
    t.is_suspicious,
    m.suspicious_pct AS merchant_suspicious_pct,
    m.avg_amount_zscore AS merchant_avg_zscore,
    a.daily_txn_count AS account_daily_txn_count,
    a.daily_suspicious_count AS account_daily_suspicious_count
FROM {{ ref('stg_transactions') }} t
LEFT JOIN {{ ref('int_merchant_risk_scores') }} m ON t.merchant_id = m.merchant_id
LEFT JOIN {{ ref('int_daily_account_activity') }} a
    ON t.account_id = a.account_id AND t.transaction_date = a.transaction_date
