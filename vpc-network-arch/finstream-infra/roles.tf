#role for finstream kinesis delivery

resource "aws_iam_role" "kinesis-delivery" {
  name = "finstream-kinesis-delivery"
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { Service = "firehose.amazonaws.com" }
      Action    = "sts:AssumeRole"
    }]
  })
}

resource "aws_iam_policy" "kinesis-delivery-policy" {
  name = "finstream-kinesis-delivery-policy"
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
  {
    Effect   = "Allow"
    Action   = ["s3:PutObject"]
    Resource = "${aws_s3_bucket.finstream-s3-data-lake.arn}/raw/*"
  },
  {
    Effect   = "Allow"
    Action   = ["kinesis:GetRecords", "kinesis:GetShardIterator", "kinesis:DescribeStream", "kinesis:ListShards"]
    Resource = aws_kinesis_stream.finstream.arn
  },
  {
    Effect   = "Allow"
    Action   = ["kms:GenerateDataKey", "kms:Decrypt"]
    Resource = aws_kms_key.finstream.arn
  }
]

  })
}

resource "aws_iam_role_policy_attachment" "kinesis-delivery-attach" {
  role       = aws_iam_role.kinesis-delivery.name
  policy_arn = aws_iam_policy.kinesis-delivery-policy.arn
}

resource "aws_iam_role" "glue-etl" {
  name = "finstream-glue-etl"
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { Service = "glue.amazonaws.com" }
      Action    = "sts:AssumeRole"
    }]
  })
}

resource "aws_iam_policy" "glue-etl-policy" {
  name = "glue-etl-delivery-policy"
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
    Action   = ["s3:ListBucket"]
    Resource = aws_s3_bucket.finstream-s3-data-lake.arn
  },
  {
    Effect   = "Allow"
    Action   = ["kms:GenerateDataKey", "kms:Decrypt", "kms:DescribeKey"]
    Resource = aws_kms_key.finstream.arn
  },
  {
    Effect   = "Allow"
    Action   = ["logs:CreateLogGroup", "logs:CreateLogStream", "logs:PutLogEvents"]
    Resource = "arn:aws:logs:us-west-2:688600819893:log-group:/aws-glue/*"
  },
  {
    Effect   = "Allow"
    Action   = ["glue:GetDatabase", "glue:GetTable", "glue:CreateTable", "glue:UpdateTable", "glue:BatchCreatePartition", "glue:GetPartition", "glue:BatchGetPartition"]
    Resource = "*"
  }
]
  })
}

resource "aws_iam_role_policy_attachment" "glue-etl-attach" {
  role       = aws_iam_role.glue-etl.name
  policy_arn = aws_iam_policy.glue-etl-policy.arn
}

resource "aws_iam_role" "sagemaker-exec" {
  name = "finstream-sagemaker"
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { Service = "sagemaker.amazonaws.com" }
      Action    = "sts:AssumeRole"
    }]
  })
}

resource "aws_iam_policy" "sagemaker-policy" {
  name = "sagemaker-policy"
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
  {
    Effect   = "Allow"
    Action   = ["s3:GetObject"]
    Resource = "${aws_s3_bucket.finstream-s3-data-lake.arn}/staging/*"
  },
  {
    Effect   = "Allow"
    Action   = ["s3:PutObject"]
    Resource = "${aws_s3_bucket.finstream-s3-data-lake.arn}/models/*"
  },
  {
    Effect   = "Allow"
    Action   = ["kms:GenerateDataKey", "kms:Decrypt"]
    Resource = aws_kms_key.finstream.arn
  }
]
  })
}

resource "aws_iam_role_policy_attachment" "sagemaker-attach" {
  role       = aws_iam_role.sagemaker-exec.name
  policy_arn = aws_iam_policy.sagemaker-policy.arn
}

resource "aws_iam_role" "athena-query" {
  name = "finstream-athena-query"
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { Service = "athena.amazonaws.com" }
      Action    = "sts:AssumeRole"
    }]
  })
}

resource "aws_iam_policy" "athena-query-policy" {
  name = "athena-query-policy"
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
  {
    Effect   = "Allow"
    Action   = ["s3:GetObject"]
    Resource = "${aws_s3_bucket.finstream-s3-data-lake.arn}/curated/*"
  },
  {
    Effect   = "Allow"
    Action   = ["s3:PutObject"]
    Resource = "${aws_s3_bucket.finstream-s3-data-lake.arn}/athena-results/*"
  },
  {
    Effect   = "Allow"
    Action   = ["kms:GenerateDataKey", "kms:Decrypt"]
    Resource = aws_kms_key.finstream.arn
  }
]
  })
}

resource "aws_iam_role_policy_attachment" "athena-query-attach" {
  role       = aws_iam_role.athena-query.name
  policy_arn = aws_iam_policy.athena-query-policy.arn
}



resource "aws_iam_role" "eks-app" {
  name = "finstream-eks-app"
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { Service = "ec2.amazonaws.com" }
      Action    = "sts:AssumeRole"
    }]
  })
}

resource "aws_iam_role_policy_attachment" "eks-worker-node-a" {
  role       = aws_iam_role.eks-app.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonEKSWorkerNodePolicy"
}

resource "aws_iam_role_policy_attachment" "eks-worker-node-b" {
  role       = aws_iam_role.eks-app.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonEKS_CNI_Policy"
}

resource "aws_iam_role_policy_attachment" "eks-worker-node-c" {
  role       = aws_iam_role.eks-app.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonEC2ContainerRegistryReadOnly"
}

resource "aws_iam_role" "eks-cluster" {
  name = "finstream-eks-cluster"
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{ Effect = "Allow", Principal = { Service = "eks.amazonaws.com" }, Action = "sts:AssumeRole" }]
  })
}
resource "aws_iam_role_policy_attachment" "eks-cluster-policy" {
  role       = aws_iam_role.eks-cluster.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonEKSClusterPolicy"
}
