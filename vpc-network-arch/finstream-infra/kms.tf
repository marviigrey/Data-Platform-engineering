data "aws_caller_identity" "current" {}

resource "aws_kms_key" "finstream" {
  description = "CMK for encrypting data lake"
  enable_key_rotation = true
  policy = jsonencode({
    Version = "2012-10-17"
    Id      = "key-default-1"
    Statement = [
      {
        Sid    = "Enable IAM User Permissions"
        Effect = "Allow"
        Principal = {
          AWS = "arn:aws:iam::${data.aws_caller_identity.current.account_id}:root"
        },
        Action   = [
            "kms:*"
            ]
        Resource = "*"
      },
      {
        Sid    = "Allow administration of the key for S3"
        Effect = "Allow"
        Principal = {
          Service = "s3.amazonaws.com"
        },
        Action = [
          "kms:GenerateDataKey",
          "kms:Decrypt",
          "kms:DescribeKey"
        ],
        Resource = "*"
      },
      {
        Sid    = "Allow use of the key for athena"
        Effect = "Allow"
        Principal = {
          Service = "athena.amazonaws.com"
        },
        Action = [
          "kms:GenerateDataKey",
          "kms:Decrypt",
          "kms:DescribeKey"
        ],
        Resource = "*"
      },
      {
        Sid    = "Allow use of the key for aws glue"
        Effect = "Allow"
        Principal = {
          Service = "glue.amazonaws.com"
        },
        Action = [
          "kms:GenerateDataKey",
          "kms:Decrypt",
          "kms:DescribeKey"
        ],
        Resource = "*"
      },
      {
        Sid    = "Allow use of the key for firehose"
        Effect = "Allow"
        Principal = {
          Service = "firehose.amazonaws.com"
        },
        Action = [
          "kms:GenerateDataKey",
          "kms:Decrypt",
          "kms:DescribeKey"
        ],
        Resource = "*"
      },
      {
        Sid    = "Allow use of the key for Sagemaker"
        Effect = "Allow"
        Principal = {
          Service = "sagemaker.amazonaws.com"
        },
        Action = [
          "kms:GenerateDataKey",
          "kms:Decrypt",
          "kms:DescribeKey"
        ],
        Resource = "*"
      },
      {
        Sid    = "Allow use of the key for MWAA"
        Effect = "Allow"
        Principal = {
          Service = "airflow.amazonaws.com"
        },
        Action = [
          "kms:GenerateDataKey*",
          "kms:Decrypt",
          "kms:DescribeKey",
          "kms:CreateGrant"
        ],
        Resource = "*"
      }
    ]
  })
  deletion_window_in_days = 7
  
  
}

resource "aws_kms_alias" "finstream" {
  name          = "alias/finstream-data-lake-key"
  target_key_id = aws_kms_key.finstream.key_id
}