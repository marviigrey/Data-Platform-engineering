resource "aws_s3_object" "mwaa-dag" {
  bucket = aws_s3_bucket.finstream-s3-data-lake.bucket
  key = "dags/finstream_daily_pipeline.py"
  source = "${path.module}/dags/finstream_daily_pipeline.py"
  etag = filemd5("${path.module}/dags/finstream_daily_pipeline.py")
}

resource "aws_iam_role" "mwaa-role" {
  name = "finstream-mwaa-role"
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { Service = ["airflow.amazonaws.com", "airflow-env.amazonaws.com"] }
      Action    = "sts:AssumeRole"
    }]
  })
}

resource "aws_iam_policy" "mwaa-policy" {
     name = "mwaa-policy"
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
  {
    Effect   = "Allow"
    Action   = ["s3:GetObject"]
    Resource = ["${aws_s3_bucket.finstream-s3-data-lake.arn}/raw/*", "${aws_s3_bucket.finstream-s3-data-lake.arn}/scripts/*"]
  },
  {
    Effect   = "Allow"
    Action   = ["s3:PutObject"]
    Resource = "${aws_s3_bucket.finstream-s3-data-lake.arn}/staging/*"
  },
  {
    Effect   = "Allow"
    Action   = ["s3:ListBucket", "s3:GetAccountPublicAccessBlock", "s3:GetBucketPublicAccessBlock", "s3:GetBucketVersioning"]
    Resource = aws_s3_bucket.finstream-s3-data-lake.arn
  },
  {
    Effect   = "Allow"
    Action   = ["s3:GetAccountPublicAccessBlock"]
    Resource = "*"
  },
  {
    Effect   = "Allow"
    Action   = ["kms:GenerateDataKey", "kms:Decrypt", "kms:DescribeKey"]
    Resource = aws_kms_key.finstream.arn
  },
  {
    Effect   = "Allow"
    Action   = ["logs:CreateLogGroup", "logs:CreateLogStream", "logs:PutLogEvents", "logs:GetLogEvents", "logs:GetLogRecord", "logs:GetLogGroupFields", "logs:GetQueryResults", "logs:DescribeLogGroups"]
    Resource = ["arn:aws:logs:us-west-2:688600819893:log-group:/aws/mwaa/*", "arn:aws:logs:us-west-2:688600819893:log-group:/aws-glue/*"]
  },
  {
    Effect   = "Allow"
    Action   = ["sqs:ChangeMessageVisibility", "sqs:DeleteMessage", "sqs:GetQueueAttributes", "sqs:GetQueueUrl", "sqs:ReceiveMessage", "sqs:SendMessage"]
    Resource = "arn:aws:sqs:us-west-2:*:airflow-celery-*"
  },
  {
    Effect   = "Allow"
    Action   = ["kms:GenerateDataKey*", "kms:Decrypt", "kms:DescribeKey", "kms:CreateGrant"]
    Resource = "*"
    Condition = {
      StringLike = {
        "kms:ViaService" = ["sqs.us-west-2.amazonaws.com", "s3.us-west-2.amazonaws.com"]
      }
    }
  },
  {
    Effect   = "Allow"
    Action   = ["glue:GetDatabase", "glue:GetTable", "glue:CreateTable", "glue:UpdateTable", "glue:BatchCreatePartition", "glue:GetPartition", "glue:BatchGetPartition"]
    Resource = "*"
  },
  {
  Effect = "Allow"
  Action = ["athena:StartQueryExecution", "athena:GetQueryExecution", "athena:GetQueryResults", "athena:StopQueryExecution"]
  Resource = "*"
},
{
  Effect = "Allow"
  Action = ["airflow:PublishMetrics"]
  Resource = "arn:aws:airflow:us-west-2:688600819893:environment/finstream-mwaa"
},
{
  Effect   = "Allow"
  Action   = ["s3:GetObject", "s3:PutObject", "s3:ListBucket", "s3:GetAccountPublicAccessBlock"]
  Resource = ["${aws_s3_bucket.finstream-s3-data-lake.arn}", "${aws_s3_bucket.finstream-s3-data-lake.arn}/dags/*", "${aws_s3_bucket.finstream-s3-data-lake.arn}/athena-results/*"]
}

]
  })
}

resource "aws_iam_role_policy_attachment" "mwaa_aws_iam_policy_attachment" {
  policy_arn = aws_iam_policy.mwaa-policy.arn
  role       = aws_iam_role.mwaa-role.name
}


# MWAA environment disabled — deploying Airflow on EKS instead
# resource "aws_mwaa_environment" "finstream-mwaa" { ... }