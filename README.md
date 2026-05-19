In this repository, I'm working on a data engineering project that shows how data can be extracted, transformed and loaded into a storage 


The data stream:
from kinesis stream ---> firehose --> S3 raw/
                |
                crawler reads the s3 and creates table schema which can be queried using athena.
                |
                Then we have a glue etl job that transform the JSON data to parquet because its cheaper to query when the data is in parquet form for analytical purpose.

Here's why Parquet matters at scale:

Raw JSON (what you have now):

Athena scans the entire file even if you only need 2 columns
GZIP is not splittable — Spark/Athena can't parallelize reading it
At 10 TPS for a year, you'd have gigabytes of JSON to scan for every query
Cost: Athena charges $5 per TB scanned
Parquet (staging/):

Columnar — if you SELECT merchant_id, amount, Athena only reads those 2 columns, skips the rest
Splittable — multiple workers can read different parts in parallel
Compressed better — Parquet with Snappy is typically 3-5x smaller than JSON
Partitioned by year/month/day — a query like WHERE day=25 skips all other partitions entirely

Real world example:


Same query on 100GB of data:
- Raw JSON:    scans 100GB → costs $0.50, takes 45s
- Parquet:     scans 3GB  → costs $0.015, takes 4s
That's why the project has 3 layers:

raw/ — exact copy of what came from Kinesis (never modify this)
staging/ — Parquet, cleaned and partitioned (fast queries)
curated/ — dbt models, business-ready aggregations (what analysts use)


S3 raw/ (GZIP JSON)     ← Firehose writes here, never touch this
    ↓ Glue ETL
S3 staging/ (Parquet)   ← cheap archive copy, fast for ad-hoc queries
    ↓ dbt
Athena tables           ← cleaned, enriched, ready for applications
(also stored as Parquet in athena-results/)

What the dbt docs site shows you:

Open http://localhost:8080 in your browser and you'll see:

All your models — stg_transactions, int_daily_account_activity, int_merchant_risk_scores, fct_transactions, dim_merchants, rpt_fraud_summary listed with their columns and descriptions

The lineage DAG — click the graph icon at the bottom right. It shows a visual diagram of how models depend on each other:


source(transactions) → stg_transactions → int_daily_account_activity → fct_transactions
                                        → int_merchant_risk_scores → dim_merchants → fct_transactions
                                        → rpt_fraud_summary
Column-level documentation — what each column means, data types, tests applied

DAG: 
    Directed: arrows go in one direction( A feeds B, not B feeds A)
    Acyclic: No loops( A can't depend on B if B depends on A)
    Graph: nodes connected by edges.

n dbt, the DAG is your model dependency chain:


source → stg_transactions → int_merchant_risk_scores → dim_merchants
In Airflow, a DAG is a workflow where each node is a task:

run_crawler → dbt_run → send_report

Steps to create the aws managed airflow:
 - create an S3 bucket.
 - 