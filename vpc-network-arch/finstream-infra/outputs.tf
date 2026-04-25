#vpc id
output "vpc_id" {
  value = aws_vpc.finstream-data-vpc.id
}

#subnet ids
output "public-subnet-ids" {
  value = [for s in aws_subnet.finstream-pub-subnet : s.id]
}

output "private-subnet-ids" {
  value = [for s in aws_subnet.finstream-private-subnet : s.id]
}

output "isolated-subnet-ids" {
  value = [for s in aws_subnet.Isolated-subnet : s.id]
}

output "data-lake-security-group-id" {
  value = aws_security_group.sg-data-lake.id
}

output "eks-workers-security-group-id" {
  value = aws_security_group.sg-eks-workers.id
}

output "api-layer-security-group-id" {
  value = aws_security_group.sg-api-layer.id
}

output "nat_gateway_id" {
  value = aws_nat_gateway.finstream-NGW.id
}

output "aws_internet_gateway_id" {
  value = aws_internet_gateway.finstream-IGW.id
}