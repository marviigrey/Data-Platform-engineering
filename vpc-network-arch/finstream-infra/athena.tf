resource "aws_athena_workgroup" "finstream-analysts" {
  name = "finstream-analysts"

  configuration {
    enforce_workgroup_configuration    = true
    publish_cloudwatch_metrics_enabled = true

    result_configuration {
      output_location = "s3://${aws_s3_bucket.finstream-s3-data-lake.bucket}/athena-results/"
      encryption_configuration {
        encryption_option = "SSE_KMS"
        kms_key_arn       = aws_kms_key.finstream.arn
      }
    }
  }
}

resource "aws_athena_named_query" "fraud-transaction" {
 name = "fraud-transaction"
 database = aws_glue_catalog_database.finstream_db.name
 workgroup = aws_athena_workgroup.finstream-analysts.id
 query = "SELECT * FROM transactions WHERE json_extract_scalar(risk_signals, '$.velocity_flag') = 'true' LIMIT 100;" 
}

resource "aws_athena_named_query" "merchant_total_transactions" {
  name      = "merchant-total-transactions"
  workgroup = aws_athena_workgroup.finstream-analysts.id
  database  = aws_glue_catalog_database.finstream_db.name
  query     = "SELECT merchant_id, COUNT(*) AS total_transactions, SUM(amount) AS total_amount FROM transactions GROUP BY merchant_id ORDER BY total_transactions DESC;"
}

resource "aws_athena_named_query" "top_merchants" {
  name      = "top-merchants"
  workgroup = aws_athena_workgroup.finstream-analysts.id
  database  = aws_glue_catalog_database.finstream_db.name
  query     = "SELECT merchant_id, COUNT(*) AS total_transactions, SUM(amount) AS total_amount FROM transactions GROUP BY merchant_id ORDER BY total_amount DESC LIMIT 10;"
}

