resource "aws_security_group" "sg-data-lake" {
  name   = "finstream-data-lake"
  vpc_id = aws_vpc.finstream-data-vpc.id

}

resource "aws_vpc_security_group_ingress_rule" "data-lake-from-eks" {
  security_group_id = aws_security_group.sg-data-lake.id
  referenced_security_group_id = aws_security_group.sg-eks-workers.id
  from_port = 443
  to_port = 443
  ip_protocol = "tcp"
}

resource "aws_vpc_security_group_egress_rule" "outbound-from-data-lake-to-eks" {
  security_group_id = aws_security_group.sg-data-lake.id
  ip_protocol = "tcp"
  from_port = 443
  to_port = 443
  referenced_security_group_id = aws_security_group.sg-eks-workers.id
}

resource "aws_vpc_security_group_egress_rule" "data-lake-all-outbound" {
  security_group_id = aws_security_group.sg-data-lake.id
  cidr_ipv4         = "0.0.0.0/0"
  ip_protocol       = "-1"
}

resource "aws_vpc_security_group_ingress_rule" "data-lake-self" {
  security_group_id            = aws_security_group.sg-data-lake.id
  referenced_security_group_id = aws_security_group.sg-data-lake.id
  ip_protocol                  = "-1"
}

resource "aws_security_group" "sg-eks-workers" {
  name   = "finstream-eks-workers"
  vpc_id = aws_vpc.finstream-data-vpc.id
}

resource "aws_vpc_security_group_ingress_rule" "eks-workers-from-api-layer" {
  security_group_id = aws_security_group.sg-eks-workers.id
  ip_protocol = "tcp"
  from_port = 443
  to_port = 443
  referenced_security_group_id = aws_security_group.sg-api-layer.id
}

resource "aws_vpc_security_group_egress_rule" "outbound-from-eks" {
  security_group_id = aws_security_group.sg-eks-workers.id
  ip_protocol = "tcp"
  from_port = 443
  to_port = 443
  referenced_security_group_id = aws_security_group.sg-data-lake.id
}

resource "aws_security_group" "sg-api-layer" {
  name   = "finstream-api-layer"
  vpc_id = aws_vpc.finstream-data-vpc.id
}

resource "aws_vpc_security_group_egress_rule" "outbound-sg-api-layer-to-eks" {
  ip_protocol = "tcp"
  from_port = 443
  to_port = 443
  security_group_id = aws_security_group.sg-api-layer.id
  referenced_security_group_id = aws_security_group.sg-eks-workers.id
}

resource "aws_vpc_security_group_ingress_rule" "inbound-sg-api-layer-to-eks" {
  ip_protocol = "tcp"
  cidr_ipv4 = "0.0.0.0/0"
  from_port = 443
  to_port = 443
  security_group_id = aws_security_group.sg-api-layer.id
}

resource "aws_vpc_security_group_ingress_rule" "sg-EKS-node" {
  security_group_id = aws_security_group.sg-eks-workers.id
  ip_protocol = "tcp"
  from_port = 443
  to_port = 443
  referenced_security_group_id = aws_security_group.sg-eks-workers.id
}

resource "aws_vpc_security_group_egress_rule" "sg-EKS-to-internet" {
  security_group_id = aws_security_group.sg-eks-workers.id
  cidr_ipv4 = "0.0.0.0/0"
  ip_protocol = "-1"
}


