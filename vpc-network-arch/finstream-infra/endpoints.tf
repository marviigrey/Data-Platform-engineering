#vpc endpoint for S3
resource "aws_vpc_endpoint" "finstream-s3-endpoint" {
  vpc_id            = aws_vpc.finstream-data-vpc.id
  service_name      = "com.amazonaws.us-west-2.s3"
  vpc_endpoint_type = "Gateway"
  route_table_ids   = [
    aws_route_table.isolated_finstream_route_table.id,
    aws_route_table.private_finstream_route_table.id
  ]
}

resource "aws_vpc_endpoint" "finstream-kms-endpoint" {
  vpc_endpoint_type   = "Interface"
  vpc_id              = aws_vpc.finstream-data-vpc.id
  service_name        = "com.amazonaws.us-west-2.kms"
  subnet_ids          = [for s in aws_subnet.Isolated-subnet : s.id]
  security_group_ids  = [aws_security_group.sg-data-lake.id]
  private_dns_enabled = true
}

resource "aws_vpc_endpoint" "finstream-STS-endpoint" {
  vpc_endpoint_type   = "Interface"
  vpc_id              = aws_vpc.finstream-data-vpc.id
  service_name        = "com.amazonaws.us-west-2.sts"
  subnet_ids          = [for s in aws_subnet.Isolated-subnet : s.id]
  security_group_ids  = [aws_security_group.sg-data-lake.id]
  private_dns_enabled = true
}

resource "aws_vpc_endpoint" "finstream-Secrets-manager-endpoint" {
  vpc_endpoint_type   = "Interface"
  vpc_id              = aws_vpc.finstream-data-vpc.id
  service_name        = "com.amazonaws.us-west-2.secretsmanager"
  subnet_ids          = [for s in aws_subnet.Isolated-subnet : s.id]
  security_group_ids  = [aws_security_group.sg-data-lake.id]
  private_dns_enabled = true
}

resource "aws_vpc_endpoint" "finstream-logs-endpoint" {
  vpc_endpoint_type   = "Interface"
  vpc_id              = aws_vpc.finstream-data-vpc.id
  service_name        = "com.amazonaws.us-west-2.logs"
  subnet_ids          = [for s in aws_subnet.Isolated-subnet : s.id]
  security_group_ids  = [aws_security_group.sg-data-lake.id]
  private_dns_enabled = true
}
