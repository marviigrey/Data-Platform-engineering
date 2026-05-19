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
    crawler_name="finstream-transaction-crawler",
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
        output_location="s3://finstream-data-lake-688600819893/athena-results/",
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