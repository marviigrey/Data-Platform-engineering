# FinStream Project — IAM Roles Request

**AWS Account:** 688600819893  
**Project:** FinStream Data Platform  
**Requested by:** Linuxinator24  
**Date:** April 14, 2026  

---

## Context

This is a data platform engineering project built on AWS. The roles below follow the principle of least privilege — each role is scoped only to the S3 paths and actions its service requires.

---

## Roles Required

### 1. `finstream-test-ec2-role`
**Purpose:** Test EC2 instance in isolated subnet to validate VPC endpoint connectivity  
**Trust Principal:** `ec2.amazonaws.com`  
**Permissions:**
- AWS Managed: `AmazonSSMManagedInstanceCore` (for SSM Session Manager access)
- AWS Managed: `AmazonS3ReadOnlyAccess` (for testing S3 access via VPC endpoint)

---

### 2. `finstream-kinesis-delivery`
**Purpose:** Kinesis Firehose delivery stream writing raw transaction data to S3  
**Trust Principal:** `firehose.amazonaws.com`  
**Custom Permissions:**
```json
{
  "Effect": "Allow",
  "Action": ["s3:PutObject"],
  "Resource": "arn:aws:s3:::finstream-data-lake-688600819893/raw/*"
}
```

---

### 3. `finstream-glue-etl`
**Purpose:** AWS Glue / dbt ETL jobs transforming raw JSON to Parquet  
**Trust Principal:** `glue.amazonaws.com`  
**Custom Permissions:**
```json
{
  "Effect": "Allow",
  "Action": ["s3:GetObject"],
  "Resource": "arn:aws:s3:::finstream-data-lake-688600819893/raw/*"
},
{
  "Effect": "Allow",
  "Action": ["s3:PutObject"],
  "Resource": "arn:aws:s3:::finstream-data-lake-688600819893/staging/*"
}
```

---

### 4. `finstream-sagemaker-exec`
**Purpose:** SageMaker ML model training and inference (fraud detection)  
**Trust Principal:** `sagemaker.amazonaws.com`  
**Custom Permissions:**
```json
{
  "Effect": "Allow",
  "Action": ["s3:GetObject"],
  "Resource": "arn:aws:s3:::finstream-data-lake-688600819893/staging/*"
},
{
  "Effect": "Allow",
  "Action": ["s3:PutObject"],
  "Resource": "arn:aws:s3:::finstream-data-lake-688600819893/models/*"
}
```

---

### 5. `finstream-athena-query`
**Purpose:** Athena queries for analysts and API layer  
**Trust Principal:** `athena.amazonaws.com`  
**Custom Permissions:**
```json
{
  "Effect": "Allow",
  "Action": ["s3:GetObject"],
  "Resource": "arn:aws:s3:::finstream-data-lake-688600819893/curated/*"
},
{
  "Effect": "Allow",
  "Action": ["s3:PutObject"],
  "Resource": "arn:aws:s3:::finstream-data-lake-688600819893/athena-results/*"
}
```

---

### 6. `finstream-eks-app`
**Purpose:** EKS worker nodes and pod execution via IRSA  
**Trust Principal:** `eks.amazonaws.com`  
**Permissions:**
- AWS Managed: `AmazonEKSWorkerNodePolicy`
- AWS Managed: `AmazonEKS_CNI_Policy`
- AWS Managed: `AmazonEC2ContainerRegistryReadOnly`

---

## Additional Permission Request

To allow Terraform to manage these roles going forward without requiring Administrator credentials each time, please grant the following to the `AWSPowerUserAccess` SSO permission set, scoped to `finstream-*` prefixed roles only:

```json
{
  "Effect": "Allow",
  "Action": [
    "iam:CreateRole",
    "iam:DeleteRole",
    "iam:AttachRolePolicy",
    "iam:DetachRolePolicy",
    "iam:PassRole",
    "iam:GetRole",
    "iam:ListRolePolicies",
    "iam:ListAttachedRolePolicies",
    "iam:CreateInstanceProfile",
    "iam:DeleteInstanceProfile",
    "iam:AddRoleToInstanceProfile",
    "iam:RemoveRoleFromInstanceProfile",
    "iam:GetInstanceProfile"
  ],
  "Resource": [
    "arn:aws:iam::688600819893:role/finstream-*",
    "arn:aws:iam::688600819893:instance-profile/finstream-*"
  ]
}
```

---

*Generated for FinStream Data Platform Engineering Project*
