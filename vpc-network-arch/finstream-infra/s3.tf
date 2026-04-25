resource "aws_s3_bucket" "finstream-s3-data-lake" {
  bucket = "finstream-data-lake-688600819893"
}

resource "aws_s3_bucket_ownership_controls" "datalake-control" {
  bucket = aws_s3_bucket.finstream-s3-data-lake.id
  rule {
    object_ownership = "BucketOwnerPreferred"
  }
}

resource "aws_s3_bucket_acl" "datalake-acl" {
  depends_on = [aws_s3_bucket_ownership_controls.datalake-control]
  bucket = aws_s3_bucket.finstream-s3-data-lake.id
  acl = "private"
}

resource "aws_s3_bucket_versioning" "datalake-versioning" {
  bucket = aws_s3_bucket.finstream-s3-data-lake.id
  versioning_configuration {
    status = "Enabled"
  }
}

data "aws_iam_policy_document" "logging_bucket_policy" {
  statement {
    principals {
      identifiers = ["logging.s3.amazonaws.com"]
      type        = "Service"
    }
    actions   = ["s3:PutObject"]
    resources = ["${aws_s3_bucket.finstream-s3-access-logs.arn}/*"]
    condition {
      test     = "StringEquals"
      variable = "aws:SourceAccount"
      values   = [data.aws_caller_identity.current.account_id]
    }
  }
}

resource "aws_s3_bucket_policy" "attach_bucket_policy" {
  bucket = aws_s3_bucket.finstream-s3-access-logs.id
  policy = data.aws_iam_policy_document.logging_bucket_policy.json
}

resource "aws_s3_bucket_logging" "datalake-logging" {
  target_bucket = aws_s3_bucket.finstream-s3-access-logs.id
  target_prefix = "log/"
  bucket = aws_s3_bucket.finstream-s3-data-lake.id
}

resource "aws_s3_bucket" "finstream-s3-access-logs" {
  bucket = "finstream-data-access-logs-688600819893"
}

resource "aws_s3_bucket_public_access_block" "datalake-block" {
  bucket                  = aws_s3_bucket.finstream-s3-data-lake.id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_public_access_block" "access-logs-block" {
  bucket                  = aws_s3_bucket.finstream-s3-access-logs.id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}


resource "aws_s3_bucket_lifecycle_configuration" "finstream-s3-lifecyle" {
  bucket = aws_s3_bucket.finstream-s3-data-lake.id

  rule {
    id = "rule-1"

    filter {
      prefix = "raw/"
    }

    transition {
    days          = 90
    storage_class = "GLACIER"
    }


    status = "Enabled"
  }

  rule {
    id = "rule-2"

    filter {
      prefix = "staging/"
    }

        expiration {
    days = 365
    }
    

    status = "Enabled"
  }
}

resource "aws_s3_bucket_server_side_encryption_configuration" "data-lake-s3-sse" {
  bucket = aws_s3_bucket.finstream-s3-data-lake.id
  rule {
    apply_server_side_encryption_by_default {
      kms_master_key_id = aws_kms_key.finstream.id
      sse_algorithm     = "aws:kms"
    }
  }
}

resource "aws_s3_bucket_server_side_encryption_configuration" "access-logs-s3-sse" {
  bucket = aws_s3_bucket.finstream-s3-access-logs.id
  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm     = "AES256"
    }
  }
}