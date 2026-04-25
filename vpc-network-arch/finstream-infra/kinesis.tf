resource "aws_kinesis_stream" "finstream" {
  name = "finstream-transactions"
  encryption_type = "KMS"
  kms_key_id = aws_kms_key.finstream.id
  retention_period = 48
  stream_mode_details {
    stream_mode = "ON_DEMAND"
  }
  tags = {
    Name = "finstream-transactions"
  }
}