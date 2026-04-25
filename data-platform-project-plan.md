# Data Platform Engineering on AWS — 24-Day Project Plan
## April 3 – April 26, 2026

**Goal:** Build a production-grade data platform on AWS that covers data streaming, lakehouse architecture, ML model serving, networking, security, and observability — directly aligned with the Cloud Data Platform Engineer role (Job #10784).


**Region:** us-west-2 (keep it consistent with your existing Bloom work)

---

## Architecture Overview

You'll build a **simulated fintech transaction platform** called "FinStream" that:

- Generates realistic financial transaction data (payments, transfers, fraud signals)
- Streams data through Kinesis into a data lake on S3
- Transforms data using dbt + Databricks (or Glue as alternative)
- Serves an ML fraud detection model via SageMaker
- Exposes results through an API behind API Gateway + WAF
- Is fully monitored with CloudWatch, Datadog, and Grafana

---

## SPRINT 1: Data Platform Foundation (Apr 3–10)

### Theme: "Build the house before you furnish it"

Everything lives on infrastructure. This week you'll build the network, the data lake, and get your first data flowing.

---

### Day 1–2 (Apr 3–4): VPC & Network Architecture for Data Workloads

**Why this matters for the role:** The JD says "share responsibility for provisioning and operating application networking capabilities" and "VPC architectures."

**What you'll build:**
A purpose-built VPC for data workloads with proper segmentation.

```
VPC: 10.100.0.0/16 (finstream-data-vpc)
├── Public Subnets (10.100.1.0/24, 10.100.2.0/24)
│   ├── NAT Gateway
│   ├── ALB (for API layer later)
│   └── Bastion Host (optional)
├── Private App Subnets (10.100.10.0/24, 10.100.11.0/24)
│   ├── EKS Worker Nodes
│   └── Application containers
├── Private Data Subnets (10.100.20.0/24, 10.100.21.0/24)
│   ├── RDS (metadata store)
│   ├── ElastiCache (optional)
│   └── Databricks workspace endpoints
└── Isolated Subnets (10.100.30.0/24, 10.100.31.0/24) — NO internet
    └── S3 Gateway Endpoint, KMS, Secrets Manager VPC Endpoints
```

**Terraform structure (single flat file as you prefer):**

```
finstream-infra/
├── main.tf          # provider, backend
├── vpc.tf           # VPC, subnets, route tables, NAT GW
├── endpoints.tf     # VPC endpoints for S3, KMS, STS, Secrets Manager
├── security.tf      # Security groups, NACLs
├── variables.tf
├── outputs.tf
└── terraform.tfvars
```

**Key Terraform resources:**
- `aws_vpc` with DNS hostnames enabled
- 8 subnets across 2 AZs (4 tiers x 2 AZs)
- `aws_vpc_endpoint` for S3 (Gateway type), KMS, STS, Secrets Manager, CloudWatch Logs (Interface type)
- Security groups: `sg-data-lake`, `sg-eks-workers`, `sg-api-layer`
- Flow Logs enabled to S3 (you know this well from Bloom)

**Tasks:**
1. Write and apply the Terraform
2. Validate VPC endpoints work by launching a test EC2 in the isolated subnet and confirming S3 access via endpoint (no internet)
3. Verify flow logs are capturing

**Checkpoint question:** *Why do we separate data subnets from app subnets? What attack vector does this mitigate?*

---

### Day 3–4 (Apr 5–6): S3 Data Lake + IAM Foundation

**Why this matters:** "Deep expertise in AWS resource management and provisioning, including IAM roles and permissions"

**What you'll build:**
A structured S3 data lake with proper IAM boundaries.

**S3 Bucket Structure:**
```
finstream-data-lake-{account_id}/
├── raw/                    # Landing zone — raw JSON from Kinesis
│   └── transactions/
│       └── year=2026/month=04/day=03/hour=12/
├── staging/                # Cleaned, validated, partitioned Parquet
│   └── transactions/
│       └── year=2026/month=04/day=03/
├── curated/                # Business-ready, aggregated datasets
│   ├── fraud_scores/
│   └── daily_summaries/
├── models/                 # ML model artifacts
│   └── fraud-detection/
│       └── v1/
└── athena-results/         # Query results
```

**IAM Roles (principle of least privilege):**

| Role | Purpose | Permissions |
|------|---------|-------------|
| `finstream-kinesis-delivery` | Firehose to S3 | s3:PutObject on raw/* only |
| `finstream-glue-etl` | Glue/dbt jobs | s3:GetObject on raw/*, s3:PutObject on staging/* |
| `finstream-sagemaker-exec` | ML training/inference | s3:GetObject on staging/*, s3:PutObject on models/* |
| `finstream-athena-query` | Analysts/API queries | s3:GetObject on curated/*, s3:PutObject on athena-results/* |
| `finstream-eks-app` | EKS pods (IRSA) | Scoped per service |

**Terraform additions:**
```
s3.tf           # Buckets, lifecycle policies, encryption (SSE-KMS)
iam.tf          # Roles, policies, trust relationships
kms.tf          # CMK for data lake encryption
```

**Tasks:**
1. Create the S3 structure with Terraform
2. Enable default encryption with a dedicated KMS key
3. Set lifecycle policies (raw → Glacier after 90 days, staging retained 1 year)
4. Create IAM roles with properly scoped policies
5. Enable S3 access logging
6. Test: Assume each role and verify you can ONLY access the intended paths

**Checkpoint question:** *If a Glue job gets compromised, what's the blast radius with this IAM setup vs. a single "data-admin" role?*

---

### Day 5–6 (Apr 7–8): Transaction Data Generator App

**Why this matters:** You need realistic data to work with. This also covers "data ingestion" from the JD.

**What you'll build:**
A Python application that generates realistic fintech transaction data and pushes it to Kinesis Data Streams.

**Application: `finstream-generator/`**

```python
# generator/models.py — Data models
from dataclasses import dataclass, asdict
from datetime import datetime
from enum import Enum
import random
import uuid
import json

class TransactionType(str, Enum):
    PURCHASE = "purchase"
    TRANSFER = "transfer"
    WITHDRAWAL = "withdrawal"
    DEPOSIT = "deposit"
    REFUND = "refund"

class RiskLevel(str, Enum):
    LOW = "low"
    MEDIUM = "medium"
    HIGH = "high"
    CRITICAL = "critical"

@dataclass
class Transaction:
    transaction_id: str
    timestamp: str
    account_id: str
    merchant_id: str
    amount: float
    currency: str
    transaction_type: str
    location_country: str
    location_city: str
    device_id: str
    ip_address: str
    is_international: bool
    risk_signals: dict  # velocity, amount anomaly, geo anomaly
    
    @classmethod
    def generate(cls, fraud_probability: float = 0.03):
        """Generate a single realistic transaction"""
        is_fraud = random.random() < fraud_probability
        
        # Normal transactions
        merchants = [
            ("MCH001", "Amazon", "US", "Seattle"),
            ("MCH002", "Walmart", "US", "Dallas"),
            ("MCH003", "Target", "US", "Minneapolis"),
            ("MCH004", "Starbucks", "US", "Chicago"),
            ("MCH005", "Shell Gas", "US", "Houston"),
        ]
        
        # Fraud patterns
        fraud_merchants = [
            ("MCH999", "Unknown Retailer", "NG", "Lagos"),
            ("MCH998", "CryptoExchange", "RO", "Bucharest"),
            ("MCH997", "GiftCardStore", "CN", "Shenzhen"),
        ]
        
        if is_fraud:
            merchant = random.choice(fraud_merchants)
            amount = round(random.uniform(500, 10000), 2)
            risk_signals = {
                "velocity_flag": True,
                "amount_zscore": round(random.uniform(2.5, 5.0), 2),
                "geo_anomaly": True,
                "device_new": True,
            }
        else:
            merchant = random.choice(merchants)
            amount = round(random.uniform(2.50, 250.00), 2)
            risk_signals = {
                "velocity_flag": False,
                "amount_zscore": round(random.uniform(-1.0, 1.5), 2),
                "geo_anomaly": False,
                "device_new": random.random() < 0.05,
            }
        
        return cls(
            transaction_id=str(uuid.uuid4()),
            timestamp=datetime.utcnow().isoformat() + "Z",
            account_id=f"ACC{random.randint(10000, 99999)}",
            merchant_id=merchant[0],
            amount=amount,
            currency="USD",
            transaction_type=random.choice(list(TransactionType)).value,
            location_country=merchant[2],
            location_city=merchant[3],
            device_id=f"DEV{random.randint(1000, 9999)}",
            ip_address=f"{random.randint(1,255)}.{random.randint(0,255)}.{random.randint(0,255)}.{random.randint(0,255)}",
            is_international=(merchant[2] != "US"),
            risk_signals=risk_signals,
        )
    
    def to_json(self):
        return json.dumps(asdict(self))
```

```python
# generator/stream.py — Kinesis producer
import boto3
import time
import logging
from models import Transaction

logging.basicConfig(level=logging.INFO)
logger = logging.getLogger(__name__)

class TransactionProducer:
    def __init__(self, stream_name: str, region: str = "us-west-2"):
        self.kinesis = boto3.client("kinesis", region_name=region)
        self.stream_name = stream_name
    
    def send_transaction(self, transaction: Transaction):
        response = self.kinesis.put_record(
            StreamName=self.stream_name,
            Data=transaction.to_json(),
            PartitionKey=transaction.account_id,  # Partition by account for ordering
        )
        return response
    
    def run(self, tps: int = 10, duration_seconds: int = 3600):
        """Generate transactions at a given rate (transactions per second)"""
        logger.info(f"Starting producer: {tps} TPS for {duration_seconds}s")
        count = 0
        start = time.time()
        
        while time.time() - start < duration_seconds:
            batch_start = time.time()
            
            for _ in range(tps):
                txn = Transaction.generate(fraud_probability=0.03)
                self.send_transaction(txn)
                count += 1
            
            # Sleep to maintain rate
            elapsed = time.time() - batch_start
            if elapsed < 1.0:
                time.sleep(1.0 - elapsed)
            
            if count % 100 == 0:
                logger.info(f"Sent {count} transactions")
        
        logger.info(f"Done. Sent {count} total transactions.")

if __name__ == "__main__":
    producer = TransactionProducer(stream_name="finstream-transactions")
    producer.run(tps=10, duration_seconds=300)  # 10 TPS for 5 minutes
```

**Infrastructure for this:**
```
kinesis.tf      # Kinesis Data Stream (on-demand mode to save costs)
firehose.tf     # Kinesis Firehose delivery to S3 raw/
```

**Tasks:**
1. Create Kinesis Data Stream via Terraform (`finstream-transactions`, on-demand capacity)
2. Create Kinesis Firehose delivery stream → S3 `raw/transactions/` with dynamic partitioning by date
3. Write the generator app
4. Run the generator locally for 5 minutes
5. Verify data lands in S3 in the correct partition structure
6. Check CloudWatch metrics for the stream (IncomingRecords, WriteProvisionedThroughputExceeded)

**Checkpoint question:** *Why do we partition by account_id in the Kinesis put_record call? What would happen if we used a random partition key instead?*

---

### Day 7–8 (Apr 9–10): Athena + Glue Catalog — Query Your Data Lake

**Why this matters:** "Enable and improve data ingestion, transformation, and model execution workflows"

**What you'll build:**
Set up AWS Glue Data Catalog and Athena so you can query raw transaction data with SQL.

**Components:**
- Glue Crawler to auto-discover schema from raw JSON in S3
- Glue Data Catalog database: `finstream_db`
- Athena workgroup: `finstream-analysts`
- Named queries for common analytics

**Terraform:**
```
glue.tf         # Crawler, catalog database, classifier
athena.tf       # Workgroup, named queries, result bucket config
```

**Sample Athena Queries to Run:**

```sql
-- Total transaction volume by day
SELECT 
    DATE(from_iso8601_timestamp(timestamp)) as txn_date,
    COUNT(*) as txn_count,
    SUM(amount) as total_amount,
    AVG(amount) as avg_amount
FROM finstream_db.raw_transactions
GROUP BY DATE(from_iso8601_timestamp(timestamp))
ORDER BY txn_date;

-- Fraud signal analysis
SELECT 
    risk_signals.velocity_flag,
    risk_signals.geo_anomaly,
    COUNT(*) as count,
    AVG(amount) as avg_amount,
    MAX(amount) as max_amount
FROM finstream_db.raw_transactions
WHERE risk_signals.amount_zscore > 2.0
GROUP BY risk_signals.velocity_flag, risk_signals.geo_anomaly;

-- Top merchants by volume
SELECT 
    merchant_id,
    COUNT(*) as txn_count,
    SUM(amount) as total_volume
FROM finstream_db.raw_transactions
GROUP BY merchant_id
ORDER BY total_volume DESC
LIMIT 10;
```

**Tasks:**
1. Deploy Glue Crawler and Catalog via Terraform
2. Run the crawler and verify it detects the schema
3. Run at least 5 analytical queries in Athena
4. Set up a scheduled crawler (every 6 hours) to pick up new partitions
5. Create a Glue ETL job (Python shell) that converts raw JSON → Parquet in `staging/`

**Checkpoint question:** *What's the performance and cost difference between querying raw JSON in Athena vs. querying Parquet? Why does this matter at scale?*

---

## SPRINT 2: Data Engineering & Transformation (Apr 11–17)

### Theme: "Clean data is the foundation of everything"

This week you'll learn proper data engineering — transformations, orchestration, and the lakehouse pattern.

---

### Day 9–10 (Apr 11–12): dbt on AWS — Transform Your Data

**Why this matters:** "data ingestion, transformation, and model execution workflows"

**What is dbt?** dbt (data build tool) lets you write SQL SELECT statements that become materialized tables/views. It handles dependencies, testing, and documentation. Think of it as "Terraform for data transformations."

**Setup: dbt-core with Athena adapter**

```
finstream-dbt/
├── dbt_project.yml
├── profiles.yml          # Connection to Athena
├── models/
│   ├── staging/
│   │   ├── stg_transactions.sql       # Clean + type cast
│   │   └── stg_transactions.yml       # Tests + docs
│   ├── intermediate/
│   │   ├── int_daily_account_activity.sql
│   │   └── int_merchant_risk_scores.sql
│   └── marts/
│       ├── fct_transactions.sql       # Fact table
│       ├── dim_merchants.sql          # Dimension table
│       └── rpt_fraud_summary.sql      # Report table
├── tests/
│   └── assert_no_negative_amounts.sql
├── macros/
│   └── generate_schema_name.sql
└── seeds/
    └── merchant_categories.csv        # Static reference data
```

**Example model — `models/staging/stg_transactions.sql`:**

```sql
{{ config(materialized='table', format='parquet') }}

WITH source AS (
    SELECT * FROM {{ source('raw', 'transactions') }}
),

cleaned AS (
    SELECT
        transaction_id,
        from_iso8601_timestamp(timestamp) AS transaction_ts,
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
        DATE(from_iso8601_timestamp(timestamp)) AS transaction_date,
        HOUR(from_iso8601_timestamp(timestamp)) AS transaction_hour
    FROM source
    WHERE transaction_id IS NOT NULL
      AND amount > 0
)

SELECT * FROM cleaned
```

**Example model — `models/marts/rpt_fraud_summary.sql`:**

```sql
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
```

**Tasks:**
1. Install dbt-core and dbt-athena-community
2. Set up the project structure
3. Write staging, intermediate, and mart models
4. Add dbt tests (unique, not_null, accepted_values, custom)
5. Run `dbt run` and `dbt test`
6. Generate docs with `dbt docs generate` and explore the DAG

**Checkpoint question:** *What's the difference between `materialized='view'` and `materialized='table'` in dbt? When would you choose one over the other?*

---

### Day 11–12 (Apr 13–14): Apache Airflow on EKS — Orchestrate Everything

**Why this matters:** "CI/CD pipelines for model deployment" and workflow orchestration

**What you'll build:**
Deploy Apache Airflow on your EKS cluster (or use MWAA — Managed Workflows for Apache Airflow — if you want AWS-managed).

**Option A: MWAA (Recommended for learning)**
- Faster setup, AWS manages the infra
- Terraform resource: `aws_mwaa_environment`
- DAGs stored in S3

**Option B: Airflow on EKS via Helm**
- More hands-on Kubernetes experience
- Uses your existing EKS knowledge

**DAG: `finstream_daily_pipeline.py`:**

```python
from airflow import DAG
from airflow.operators.python import PythonOperator
from airflow.providers.amazon.aws.operators.glue_crawler import GlueCrawlerOperator
from airflow.providers.amazon.aws.operators.athena import AthenaOperator
from airflow.operators.bash import BashOperator
from datetime import datetime, timedelta

default_args = {
    "owner": "finstream",
    "depends_on_past": False,
    "email_on_failure": True,
    "email": ["your-email@example.com"],
    "retries": 2,
    "retry_delay": timedelta(minutes=5),
}

with DAG(
    dag_id="finstream_daily_pipeline",
    default_args=default_args,
    description="Daily FinStream data pipeline: crawl → transform → validate → report",
    schedule_interval="0 6 * * *",  # 6 AM UTC daily
    start_date=datetime(2026, 4, 11),
    catchup=False,
    tags=["finstream", "production"],
) as dag:

    # Step 1: Crawl new raw data
    crawl_raw = GlueCrawlerOperator(
        task_id="crawl_raw_transactions",
        config={"Name": "finstream-raw-crawler"},
        aws_conn_id="aws_default",
    )

    # Step 2: Run dbt transformations
    dbt_run = BashOperator(
        task_id="dbt_transform",
        bash_command="cd /opt/airflow/dags/dbt/finstream && dbt run --profiles-dir .",
    )

    # Step 3: Run dbt tests
    dbt_test = BashOperator(
        task_id="dbt_test",
        bash_command="cd /opt/airflow/dags/dbt/finstream && dbt test --profiles-dir .",
    )

    # Step 4: Generate fraud summary report
    fraud_report = AthenaOperator(
        task_id="generate_fraud_report",
        query="""
            SELECT transaction_date, suspicious_count, suspicious_pct, suspicious_volume
            FROM finstream_db.rpt_fraud_summary
            WHERE transaction_date = DATE '{{ ds }}'
        """,
        database="finstream_db",
        output_location="s3://finstream-data-lake/athena-results/",
    )

    # Step 5: Data quality check
    def check_data_freshness(**context):
        """Verify we have data for today"""
        # This would query Athena and raise if no data
        pass

    freshness_check = PythonOperator(
        task_id="check_data_freshness",
        python_callable=check_data_freshness,
    )

    # Pipeline flow
    crawl_raw >> dbt_run >> dbt_test >> [fraud_report, freshness_check]
```

**Tasks:**
1. Deploy MWAA (or Airflow on EKS)
2. Write the daily pipeline DAG
3. Trigger it manually and watch it execute
4. Add error handling and alerting (SNS notification on failure)
5. Add a second DAG for hourly streaming data quality checks

**Checkpoint question:** *In Airflow, what's the difference between `schedule_interval` and `catchup=True`? What happens if your DAG was paused for 3 days and you re-enable it?*

---

### Day 13–14 (Apr 15–16): Databricks on AWS (Free Trial)

**Why this matters:** Databricks is explicitly called out in the JD multiple times.

**What you'll do:**
Set up a Databricks workspace on AWS (they offer a 14-day free trial) and explore the lakehouse architecture.

**Exercises:**
1. Create a Databricks workspace linked to your AWS account
2. Mount your S3 data lake buckets
3. Create a Delta Lake table from your raw transaction data
4. Run transformations in a Databricks notebook (PySpark)
5. Compare: Databricks notebook vs. dbt for transformations
6. Set up a simple Databricks job (scheduled notebook run)

**Databricks Notebook — Delta Lake:**

```python
# Cell 1: Read raw JSON from S3
raw_df = (spark.read
    .json("s3://finstream-data-lake/raw/transactions/")
)
raw_df.printSchema()
raw_df.show(5)

# Cell 2: Transform and write as Delta Lake
from pyspark.sql.functions import col, from_json, to_timestamp, when

transformed = (raw_df
    .withColumn("transaction_ts", to_timestamp(col("timestamp")))
    .withColumn("is_suspicious",
        when(
            (col("risk_signals.amount_zscore") > 2.0) |
            (col("risk_signals.geo_anomaly") == True),
            True
        ).otherwise(False)
    )
    .drop("timestamp")
)

# Write as Delta Lake table
(transformed.write
    .format("delta")
    .mode("overwrite")
    .partitionBy("transaction_date")
    .save("s3://finstream-data-lake/delta/transactions")
)

# Cell 3: Time travel — query previous versions
spark.read.format("delta").option("versionAsOf", 0).load("s3://finstream-data-lake/delta/transactions").count()

# Cell 4: Schema enforcement — try inserting bad data
bad_data = spark.createDataFrame([{"transaction_id": "bad", "amount": "not_a_number"}])
# This will FAIL because Delta enforces schema — that's the point
bad_data.write.format("delta").mode("append").save("s3://finstream-data-lake/delta/transactions")
```

**Tasks:**
1. Sign up for Databricks trial, link to AWS
2. Create a cluster (smallest instance type, auto-terminate after 30 min)
3. Run the notebook exercises
4. Understand: Delta Lake vs. Parquet (ACID transactions, time travel, schema enforcement)
5. Create a simple Databricks workflow

**Checkpoint question:** *What does "ACID transactions on a data lake" mean? Why can't plain Parquet files on S3 give you this?*

---

### Day 15 (Apr 17): Glue ETL Deep Dive + Data Quality

**Why this matters:** Glue is AWS-native ETL — you'll encounter it everywhere.

**What you'll build:**
A Glue ETL job that implements data quality checks and writes to the curated layer.

```python
# Glue ETL job — finstream_curate.py
import sys
from awsglue.transforms import *
from awsglue.utils import getResolvedOptions
from pyspark.context import SparkContext
from awsglue.context import GlueContext
from awsglue.job import Job
from awsglue.dynamicframe import DynamicFrame
from pyspark.sql.functions import col, count, sum as spark_sum, avg, lit, current_timestamp

args = getResolvedOptions(sys.argv, ["JOB_NAME", "source_path", "target_path"])
sc = SparkContext()
glueContext = GlueContext(sc)
spark = glueContext.spark_session
job = Job(glueContext)
job.init(args["JOB_NAME"], args)

# Read staged Parquet data
df = spark.read.parquet(args["source_path"])

# Data quality checks
total_records = df.count()
null_ids = df.filter(col("transaction_id").isNull()).count()
negative_amounts = df.filter(col("amount") < 0).count()
duplicate_ids = total_records - df.dropDuplicates(["transaction_id"]).count()

print(f"Total records: {total_records}")
print(f"Null IDs: {null_ids}")
print(f"Negative amounts: {negative_amounts}")
print(f"Duplicates: {duplicate_ids}")

# Fail if quality thresholds breached
assert null_ids == 0, f"Found {null_ids} null transaction IDs"
assert negative_amounts == 0, f"Found {negative_amounts} negative amounts"
assert duplicate_ids / total_records < 0.01, f"Duplicate rate {duplicate_ids/total_records:.2%} exceeds 1%"

# Curate: aggregate daily summaries
daily_summary = (df
    .groupBy("transaction_date", "transaction_type", "location_country")
    .agg(
        count("*").alias("transaction_count"),
        spark_sum("amount").alias("total_amount"),
        avg("amount").alias("avg_amount"),
        spark_sum(col("is_suspicious").cast("int")).alias("suspicious_count"),
    )
    .withColumn("etl_timestamp", current_timestamp())
)

# Write to curated layer
(daily_summary.write
    .mode("overwrite")
    .partitionBy("transaction_date")
    .parquet(args["target_path"])
)

job.commit()
```

**Tasks:**
1. Create and run the Glue job via Terraform
2. Implement data quality checks that halt the pipeline on failure
3. Set up Glue job bookmarks for incremental processing
4. Add CloudWatch metrics for job duration and record counts

---

## SPRINT 3: ML Platform & API Layer (Apr 18–22)

### Theme: "From data to decisions"

Now your data is flowing and transformed. Time to build the ML serving and API layers.

---

### Day 16–17 (Apr 18–19): SageMaker — Train & Deploy a Fraud Detection Model

**Why this matters:** "Provision, maintain, and optimize compute clusters for ML workloads (SageMaker)"

**What you'll build:**
A fraud detection model using SageMaker's built-in XGBoost algorithm (no ML knowledge needed — SageMaker handles the heavy lifting).

```python
# sagemaker/train_fraud_model.py
import sagemaker
from sagemaker import get_execution_role
from sagemaker.inputs import TrainingInput
from sagemaker.estimator import Estimator
import boto3
import pandas as pd
from sklearn.model_selection import train_test_split

# Setup
role = get_execution_role()
session = sagemaker.Session()
bucket = "finstream-data-lake"

# Step 1: Prepare training data from curated layer
# Read your transformed Parquet data
df = pd.read_parquet(f"s3://{bucket}/staging/transactions/")

# Feature engineering (simple for now)
features = df[["amount", "is_international", "velocity_flag",
               "amount_zscore", "geo_anomaly", "is_new_device"]].copy()
features["is_international"] = features["is_international"].astype(int)
features["velocity_flag"] = features["velocity_flag"].astype(int)
features["geo_anomaly"] = features["geo_anomaly"].astype(int)
features["is_new_device"] = features["is_new_device"].astype(int)

# Target variable
target = df["is_suspicious"].astype(int)

# Split
X_train, X_test, y_train, y_test = train_test_split(
    features, target, test_size=0.2, random_state=42, stratify=target
)

# Save as CSV (SageMaker XGBoost format: target first column)
train_data = pd.concat([y_train, X_train], axis=1)
test_data = pd.concat([y_test, X_test], axis=1)

train_data.to_csv(f"s3://{bucket}/models/fraud-detection/train/train.csv",
                  index=False, header=False)
test_data.to_csv(f"s3://{bucket}/models/fraud-detection/test/test.csv",
                 index=False, header=False)

# Step 2: Train with XGBoost
xgb_image = sagemaker.image_uris.retrieve("xgboost", boto3.Session().region_name, "1.7-1")

estimator = Estimator(
    image_uri=xgb_image,
    role=role,
    instance_count=1,
    instance_type="ml.m5.large",
    output_path=f"s3://{bucket}/models/fraud-detection/output",
    sagemaker_session=session,
)

estimator.set_hyperparameters(
    objective="binary:logistic",
    num_round=100,
    max_depth=5,
    eta=0.2,
    eval_metric="auc",
)

estimator.fit({
    "train": TrainingInput(f"s3://{bucket}/models/fraud-detection/train/", content_type="csv"),
    "validation": TrainingInput(f"s3://{bucket}/models/fraud-detection/test/", content_type="csv"),
})

# Step 3: Deploy endpoint
predictor = estimator.deploy(
    initial_instance_count=1,
    instance_type="ml.m5.large",
    endpoint_name="finstream-fraud-detector",
)

# Step 4: Test inference
test_payload = "50.00,0,0,0.5,0,0"  # Normal transaction
result = predictor.predict(test_payload, initial_args={"ContentType": "text/csv"})
print(f"Fraud probability: {result}")

# IMPORTANT: Delete endpoint when not using to save costs!
# predictor.delete_endpoint()
```

**Terraform:**
```
sagemaker.tf    # IAM role, model, endpoint config, endpoint
```

**Tasks:**
1. Prepare training data from your curated data
2. Train XGBoost model on SageMaker
3. Deploy to a real-time endpoint
4. Test with sample transactions
5. **DELETE THE ENDPOINT when not testing** (SageMaker endpoints are expensive)
6. Set up auto-scaling for the endpoint

**Cost warning:** SageMaker ml.m5.large is ~$0.115/hr. Deploy only when testing, tear down after.

**Checkpoint question:** *What's the difference between a SageMaker real-time endpoint and batch transform? When would you use each?*

---

### Day 18–19 (Apr 20–21): API Gateway + Lambda — Serve Predictions

**Why this matters:** "API gateways, CDNs, application load balancers, TLS, and WAFs"

**What you'll build:**
A REST API that accepts transaction data and returns a fraud score.

```
Client → API Gateway (REST) → Lambda → SageMaker Endpoint
                                    → DynamoDB (audit log)
```

**Lambda function:**

```python
# lambda/fraud_scorer/handler.py
import json
import boto3
import os
from datetime import datetime
import uuid

sagemaker_runtime = boto3.client("sagemaker-runtime")
dynamodb = boto3.resource("dynamodb")

ENDPOINT_NAME = os.environ["SAGEMAKER_ENDPOINT"]
AUDIT_TABLE = os.environ["AUDIT_TABLE"]

def handler(event, context):
    try:
        body = json.loads(event["body"])
        
        # Validate required fields
        required = ["amount", "is_international", "velocity_flag",
                     "amount_zscore", "geo_anomaly", "is_new_device"]
        missing = [f for f in required if f not in body]
        if missing:
            return {
                "statusCode": 400,
                "body": json.dumps({"error": f"Missing fields: {missing}"})
            }
        
        # Format for SageMaker
        features = ",".join(str(body[f]) for f in required)
        
        # Invoke SageMaker
        response = sagemaker_runtime.invoke_endpoint(
            EndpointName=ENDPOINT_NAME,
            ContentType="text/csv",
            Body=features,
        )
        
        fraud_score = float(response["Body"].read().decode())
        risk_level = (
            "critical" if fraud_score > 0.9 else
            "high" if fraud_score > 0.7 else
            "medium" if fraud_score > 0.4 else
            "low"
        )
        
        # Audit log
        audit = {
            "request_id": str(uuid.uuid4()),
            "timestamp": datetime.utcnow().isoformat(),
            "input": body,
            "fraud_score": str(fraud_score),
            "risk_level": risk_level,
        }
        
        table = dynamodb.Table(AUDIT_TABLE)
        table.put_item(Item=audit)
        
        return {
            "statusCode": 200,
            "headers": {"Content-Type": "application/json"},
            "body": json.dumps({
                "fraud_score": round(fraud_score, 4),
                "risk_level": risk_level,
                "request_id": audit["request_id"],
            })
        }
        
    except Exception as e:
        return {
            "statusCode": 500,
            "body": json.dumps({"error": str(e)})
        }
```

**Terraform:**
```
api_gateway.tf  # REST API, resources, methods, stage
lambda.tf       # Function, IAM role, layers
dynamodb.tf     # Audit table (on-demand capacity)
waf.tf          # WAF WebACL attached to API Gateway
```

**Tasks:**
1. Create the Lambda function
2. Set up API Gateway (REST API) with proper request validation
3. Deploy a stage (dev, prod)
4. Test with curl/Postman
5. Add WAF rules (rate limiting, IP reputation, SQL injection protection)
6. Enable API Gateway access logging

---

### Day 20 (Apr 22): EKS Data API Service

**Why this matters:** "Container orchestration (EKS/Kubernetes)"

**What you'll build:**
A containerized FastAPI service on EKS that queries the curated data layer via Athena and serves dashboards.

```python
# api/main.py
from fastapi import FastAPI, HTTPException
from fastapi.middleware.cors import CORSMiddleware
import boto3
import time
import json

app = FastAPI(title="FinStream Data API", version="1.0.0")

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_methods=["GET"],
    allow_headers=["*"],
)

athena = boto3.client("athena", region_name="us-west-2")
WORKGROUP = "finstream-analysts"
DATABASE = "finstream_db"

def run_query(query: str) -> list:
    """Execute Athena query and return results"""
    response = athena.start_query_execution(
        QueryString=query,
        QueryExecutionContext={"Database": DATABASE},
        WorkGroup=WORKGROUP,
    )
    query_id = response["QueryExecutionId"]
    
    # Poll for completion
    while True:
        status = athena.get_query_execution(QueryExecutionId=query_id)
        state = status["QueryExecution"]["Status"]["State"]
        if state in ("SUCCEEDED", "FAILED", "CANCELLED"):
            break
        time.sleep(0.5)
    
    if state != "SUCCEEDED":
        raise HTTPException(500, f"Query {state}")
    
    results = athena.get_query_results(QueryExecutionId=query_id)
    columns = [c["Label"] for c in results["ResultSet"]["ResultSetMetadata"]["ColumnInfo"]]
    rows = []
    for row in results["ResultSet"]["Rows"][1:]:  # Skip header
        rows.append({col: val.get("VarCharValue", "") for col, val in zip(columns, row["Data"])})
    return rows

@app.get("/api/v1/summary/daily")
async def daily_summary(days: int = 7):
    query = f"""
        SELECT * FROM rpt_fraud_summary
        WHERE transaction_date >= DATE_ADD('day', -{days}, current_date)
        ORDER BY transaction_date DESC
    """
    return {"data": run_query(query)}

@app.get("/api/v1/merchants/risk")
async def merchant_risk(limit: int = 20):
    query = f"""
        SELECT merchant_id, COUNT(*) as txn_count,
               SUM(CASE WHEN is_suspicious THEN 1 ELSE 0 END) as suspicious_count,
               ROUND(SUM(CASE WHEN is_suspicious THEN 1.0 ELSE 0.0 END) / COUNT(*) * 100, 2) as suspicious_pct
        FROM stg_transactions
        GROUP BY merchant_id
        ORDER BY suspicious_pct DESC
        LIMIT {limit}
    """
    return {"data": run_query(query)}

@app.get("/health")
async def health():
    return {"status": "healthy"}
```

**Dockerfile:**
```dockerfile
FROM python:3.11-slim
WORKDIR /app
COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt
COPY . .
EXPOSE 8000
CMD ["uvicorn", "main:app", "--host", "0.0.0.0", "--port", "8000"]
```

**Kubernetes manifests (or Helm chart):**
- Deployment with IRSA service account
- Service (ClusterIP)
- Ingress (ALB Ingress Controller)
- HPA (Horizontal Pod Autoscaler)

**Tasks:**
1. Build and push Docker image to ECR
2. Deploy to EKS with IRSA (you already know this from Bloom)
3. Set up ALB ingress with TLS
4. Add HPA based on CPU/request metrics
5. Test the API endpoints

---

## SPRINT 4: Observability, Security & Portfolio (Apr 23–26)

### Theme: "Production-ready means observable and secure"

---

### Day 21 (Apr 23): Full-Stack Observability

**Why this matters:** "Build monitoring, alerting, and logging systems for cloud and ML infrastructure"

**What you'll set up:**
- CloudWatch dashboards for Kinesis, Glue, SageMaker, Lambda, EKS
- Custom CloudWatch metrics from the data pipeline
- CloudWatch alarms → SNS → your email
- (Optional) Datadog integration for the EKS service — you already know Datadog

**Dashboard widgets:**
1. Kinesis: IncomingRecords, Iterator Age, Write/Read throughput
2. Data Pipeline: Records processed, transformation errors, data freshness
3. SageMaker: Invocations, latency (p50, p90, p99), errors, model drift
4. API: Request count, error rate, latency by endpoint
5. Cost: Daily estimated spend

**Alarms:**
| Alarm | Threshold | Action |
|-------|-----------|--------|
| Kinesis Iterator Age | > 60 seconds | SNS alert |
| Glue Job Failure | Any failure | SNS alert |
| SageMaker Latency p99 | > 500ms | SNS alert |
| API 5xx Rate | > 1% | SNS alert |
| Data Freshness | > 2 hours stale | SNS alert |

---

### Day 22 (Apr 24): Security Hardening

**Why this matters:** "security and compliance controls" and "secure handling of sensitive financial data"

**Checklist:**
1. Enable AWS Config rules for compliance
2. Enable GuardDuty
3. Enable Security Hub with CIS benchmark
4. Review all IAM roles — no wildcards, no inline policies
5. Enable S3 bucket policies — deny unencrypted uploads
6. KMS key rotation enabled
7. VPC endpoint policies — restrict to your account only
8. API Gateway: mutual TLS or API key authentication
9. WAF rules reviewed and tested
10. Secrets in Secrets Manager (not environment variables)
11. Enable CloudTrail data events for S3

**Terraform:**
```
security_hub.tf
guardduty.tf
config_rules.tf
```

---

### Day 23–24 (Apr 25–26): Documentation & Portfolio

**What you'll produce:**
1. Architecture diagram (draw.io or Lucidchart)
2. README with setup instructions
3. Runbook: "How to operate the FinStream platform"
4. Cost analysis document
5. Security posture summary
6. Push everything to a GitHub repo

**GitHub repo structure:**
```
finstream-data-platform/
├── README.md
├── docs/
│   ├── architecture.png
│   ├── runbook.md
│   └── cost-analysis.md
├── infra/                  # All Terraform
│   ├── vpc.tf
│   ├── s3.tf
│   ├── kinesis.tf
│   ├── ...
│   └── security_hub.tf
├── generator/              # Transaction generator app
├── dbt/                    # dbt project
├── airflow/                # DAGs
├── sagemaker/              # Training scripts
├── lambda/                 # Lambda functions
├── api/                    # FastAPI service
│   ├── Dockerfile
│   └── k8s/
└── .github/
    └── workflows/
        └── ci.yml          # GitHub Actions for linting + terraform plan
```

---

## Cost Estimation (Keep It Cheap)

| Service | Estimated Daily Cost | Notes |
|---------|---------------------|-------|
| VPC + NAT Gateway | ~$1.10 | NAT GW is $0.045/hr |
| Kinesis (on-demand) | ~$0.50 | Low volume |
| S3 | < $0.10 | Small datasets |
| Glue | ~$0.44/run | DPU-hours |
| Athena | ~$0.05 | Per query scan |
| SageMaker Endpoint | ~$2.76 | ml.m5.large — ONLY when testing |
| MWAA | ~$9.60 | Smallest environment — consider tearing down when not using |
| EKS | ~$2.40 | Control plane |
| Lambda | < $0.01 | Free tier likely covers it |
| API Gateway | < $0.01 | Free tier |
| Databricks | Free | 14-day trial |

**Estimated total for 24 days: $150–300** (depending on how diligent you are about tearing down SageMaker and MWAA when not using them)

**Cost saving tips:**
- Use `terraform destroy` on expensive resources at end of each day
- SageMaker: deploy endpoint only when testing, delete after
- MWAA: consider using it for 3–4 days then destroying
- Use Kinesis on-demand mode (no idle costs)
- Set S3 Intelligent-Tiering

---

## Skills You'll Demonstrate for Job #10784

| JD Requirement | Project Component |
|----------------|-------------------|
| Cloud Infrastructure & Operations | VPC, EKS, S3, IAM |
| CI/CD pipelines | GitHub Actions, Airflow DAGs |
| Monitoring & alerting | CloudWatch, Datadog, alarms |
| IaC (Terraform) | Entire infrastructure |
| Data platform support | Kinesis, Glue, Athena, dbt |
| ML workloads | SageMaker training + endpoints |
| Security & compliance | WAF, Security Hub, GuardDuty, KMS |
| Networking | VPC, endpoints, ALB, API Gateway |
| Container orchestration | EKS, Docker, Helm |
| Databricks | Delta Lake, notebooks, jobs |
| Python/Bash scripting | Generator app, Lambda, Glue ETL |
| Financial services | Fintech transaction domain |
