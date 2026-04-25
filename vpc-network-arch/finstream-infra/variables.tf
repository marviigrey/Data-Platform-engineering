variable "cidr_block" {
  type = string
  default = "10.100.0.0/16"
}



variable "pub-sub-cidr" {
    type = set(string)
    default = ["10.100.1.0/24", "10.100.2.0/24"]
    description = "Public subnet for the finstream vpc"
  
}

variable "private-sub-cidr" {
  type = set(string)
  default = ["10.100.10.0/24", "10.100.11.0/24"]
  description = "Private subnet for Apps"
}

variable "isolated-sub-cidr" {
  type = set(string)
  default = ["10.100.30.0/24", "10.100.31.0/24"]
  description = "No internet for AWS internal services"
}

variable "buckets" {
  type =  list
  default = ["finstream-s3-data-lake", "finstream-s3-access-logs"]
}

variable "eks-roles" {
  type = list
  default = [
    "arn:aws:iam::aws:policy/AmazonEKSWorkerNodePolicy",
    "arn:aws:iam::aws:policy/AmazonEKS_CNI_Policy",
    "arn:aws:iam::aws:policy/AmazonEC2ContainerRegistryReadOnly"
  ]
}