resource "aws_kinesis_firehose_delivery_stream" "finstream-firehose" {
  name = "finstream-firehose-delivery"
  destination = "extended_s3"
  kinesis_source_configuration {
   kinesis_stream_arn = aws_kinesis_stream.finstream.arn
   role_arn = aws_iam_role.kinesis-delivery.arn
  }

  extended_s3_configuration {
    bucket_arn = aws_s3_bucket.finstream-s3-data-lake.arn
    role_arn = aws_iam_role.kinesis-delivery.arn
    prefix = "raw/transactions/year=!{timestamp:yyyy}/month=!{timestamp:MM}/day=!{timestamp:dd}/hour=!{timestamp:HH}/"
    error_output_prefix = "raw/errors/!{firehose:error-output-type}/year=!{timestamp:yyyy}/month=!{timestamp:MM}/"
    buffering_size = 64
    buffering_interval = 60
    compression_format = "GZIP"
    kms_key_arn = aws_kms_key.finstream.arn
  }


}