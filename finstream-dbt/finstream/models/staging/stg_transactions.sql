{{ config(materialized='table', format='parquet') }}

WITH source AS (
    SELECT * FROM {{ source('raw', 'transactions') }}
),

cleaned AS (
    SELECT
        transaction_id,
        CAST(CAST(from_iso8601_timestamp(timestamp) AS TIMESTAMP) AS TIMESTAMP) AS transaction_ts,
        account_id,
        merchant_id,
        CAST(amount AS DECIMAL(10, 2)) AS amount,
        currency,
        transaction_type,
        location_country,
        location_city,
        device_id,
        ip_address,
        is_international,
        risk_signals.velocity_flag AS velocity_flag,
        risk_signals.amount_zscore AS amount_zscore,
        risk_signals.geo_anomaly AS geo_anomaly,
        risk_signals.device_new AS is_new_device,
        -- Derived fields
        CASE 
            WHEN risk_signals.amount_zscore > 2.0 
              OR risk_signals.geo_anomaly = true 
            THEN true 
            ELSE false 
        END AS is_suspicious,
        DATE(CAST(from_iso8601_timestamp(timestamp) AS TIMESTAMP)) AS transaction_date,
        HOUR(CAST(from_iso8601_timestamp(timestamp) AS TIMESTAMP)) AS transaction_hour
    FROM source
    WHERE transaction_id IS NOT NULL
      AND amount > 0
)

SELECT * FROM cleaned