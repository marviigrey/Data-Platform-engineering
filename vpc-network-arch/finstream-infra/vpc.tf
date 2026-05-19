resource "aws_vpc" "finstream-data-vpc" {
    cidr_block           = var.cidr_block
    enable_dns_support   = true
    enable_dns_hostnames = true
    tags = {
      Name = "finstream-data-vpc"
    }
}

resource "aws_subnet" "finstream-pub-subnet" {
    vpc_id = aws_vpc.finstream-data-vpc.id  
    for_each = var.pub-sub-cidr
    cidr_block = each.value
    tags = {
        Name = "finstream-public-sub-${each.value}"
    }

}

resource "aws_subnet" "finstream-private-subnet" {
    vpc_id = aws_vpc.finstream-data-vpc.id
    for_each = var.private-sub-cidr
    cidr_block = each.value
    availability_zone = each.value == "10.100.10.0/24" ? "us-west-2a" : "us-west-2b"
    tags = {
      Name = "finstream-private-sub-${each.value}"
    }
}

resource "aws_subnet" "Isolated-subnet" {
  vpc_id = aws_vpc.finstream-data-vpc.id
  for_each = var.isolated-sub-cidr
  cidr_block = each.value
  tags = {
    Name = "finstream-isolated-sub-${each.value}"
  }
}

resource "aws_eip" "gw-eip" {
  domain = "vpc"

}

resource "aws_nat_gateway" "finstream-NGW" {
  subnet_id = aws_subnet.finstream-pub-subnet["10.100.1.0/24"].id
  allocation_id = aws_eip.gw-eip.id
}

resource "aws_internet_gateway" "finstream-IGW" {
  vpc_id = aws_vpc.finstream-data-vpc.id
  tags = {
    Name = "finstream-IGW"
  }
}

resource "aws_route_table" "public_finstream_route_table" {
  vpc_id = aws_vpc.finstream-data-vpc.id
}

resource "aws_route" "public_finstream_route" {
    destination_cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.finstream-IGW.id
    route_table_id = aws_route_table.public_finstream_route_table.id
    
}

resource "aws_route_table" "private_finstream_route_table" {
  vpc_id = aws_vpc.finstream-data-vpc.id
}

resource "aws_route" "private_finstream_route" {
  route_table_id = aws_route_table.private_finstream_route_table.id
  destination_cidr_block = "0.0.0.0/0"
  nat_gateway_id = aws_nat_gateway.finstream-NGW.id

}

resource "aws_route_table" "isolated_finstream_route_table" {
    vpc_id = aws_vpc.finstream-data-vpc.id
}

resource "aws_route_table_association" "pub-association" {
  route_table_id = aws_route_table.public_finstream_route_table.id
  for_each = aws_subnet.finstream-pub-subnet
  subnet_id = each.value.id
}

resource "aws_route_table_association" "private-association" {
  route_table_id = aws_route_table.private_finstream_route_table.id
  for_each = aws_subnet.finstream-private-subnet
  subnet_id = each.value.id
}

resource "aws_route_table_association" "isolated-association" {
  route_table_id = aws_route_table.isolated_finstream_route_table.id
  subnet_id = each.value.id
  for_each = aws_subnet.Isolated-subnet
}
