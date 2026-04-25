resource "aws_iam_role" "test-ec2-role" {
  name = "finstream-test-ec2-role"
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { Service = "ec2.amazonaws.com" }
      Action    = "sts:AssumeRole"
    }]
  })
}

resource "aws_iam_role_policy_attachment" "test-ec2-ssm" {
  role       = aws_iam_role.test-ec2-role.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

resource "aws_iam_role_policy_attachment" "test-ec2-s3" {
  role       = aws_iam_role.test-ec2-role.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonS3ReadOnlyAccess"
}

resource "aws_iam_instance_profile" "test-ec2-profile" {
  name = "finstream-test-ec2-profile"
  role = aws_iam_role.test-ec2-role.name
}

data "aws_ami" "amazon-linux-2023" {
  most_recent = true
  owners      = ["amazon"]

  filter {
    name   = "name"
    values = ["al2023-ami-2023*-x86_64"]
  }

  filter {
    name   = "state"
    values = ["available"]
  }
}

resource "aws_instance" "test-ec2" {
  ami                    = data.aws_ami.amazon-linux-2023.id
  instance_type          = "t3.micro"
  subnet_id              = aws_subnet.finstream-private-subnet["10.100.10.0/24"].id
  iam_instance_profile   = aws_iam_instance_profile.test-ec2-profile.name
  vpc_security_group_ids = [aws_security_group.sg-eks-workers.id]

  tags = {
    Name = "finstream-test-ec2"
  }
}
