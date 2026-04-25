resource "aws_glue_catalog_database" "finstream_db" {
  name = "finstream_db"

}
resource "aws_glue_classifier" "finstream-json" {
  name = "finstream-json-classifier"
  json_classifier {
    json_path = "$[*]"
  }
}


resource "aws_glue_crawler" "finstream-glue-crawler" {
  name = "finstream-transaction-crawler"
  classifiers = [aws_glue_classifier.finstream-json.name]
  database_name = aws_glue_catalog_database.finstream_db.name
  role = aws_iam_role.glue-etl.arn
  s3_target {
  path = "s3://finstream-data-lake-688600819893/raw/transactions/"
    }
  schedule = "cron(0 */6 * * ? *)"
}

resource "aws_s3_object" "glue-etl-script" {
  bucket = aws_s3_bucket.finstream-s3-data-lake.bucket
  key    = "scripts/glue_etl_job.py"
  source = "${path.module}/scripts/glue_etl_job.py"
  etag   = filemd5("${path.module}/scripts/glue_etl_job.py")
}

resource "aws_glue_job" "finstream-etl" {
  name     = "finstream-json-to-parquet"
  role_arn = aws_iam_role.glue-etl.arn

  command {
    name            = "glueetl"
    script_location = "s3://${aws_s3_bucket.finstream-s3-data-lake.bucket}/scripts/glue_etl_job.py"
    python_version  = "3"
  }

  default_arguments = {
    "--job-bookmark-option" = "job-bookmark-enable"
    "--enable-metrics"      = "true"
  }

  glue_version      = "4.0"
  number_of_workers = 2
  worker_type       = "G.1X"
}
