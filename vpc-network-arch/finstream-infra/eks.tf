resource "aws_eks_cluster" "finstream-cluster" {
  name = "finstream-cluster"
  role_arn = aws_iam_role.eks-cluster.arn
  version = "1.33"
  vpc_config {
    subnet_ids = [for s in aws_subnet.finstream-private-subnet : s.id]
  }
}

resource "aws_eks_node_group" "finstream-node-group" {
  cluster_name = aws_eks_cluster.finstream-cluster.name
  node_group_name = "finstream-ng"
  subnet_ids = [for s in aws_subnet.finstream-private-subnet : s.id]
  node_role_arn = aws_iam_role.eks-app.arn
  scaling_config {
    desired_size = 2
    max_size = 3
    min_size = 1
  }
  instance_types = [ "t3.medium" ]
}

data "tls_certificate" "eks" {
  url = aws_eks_cluster.finstream-cluster.identity[0].oidc[0].issuer
}
resource "aws_iam_openid_connect_provider" "eks" {
  client_id_list  = ["sts.amazonaws.com"]
  thumbprint_list = [data.tls_certificate.eks.certificates[0].sha1_fingerprint]
  url             = aws_eks_cluster.finstream-cluster.identity[0].oidc[0].issuer
}

resource "aws_eks_addon" "finstream-eks-addons-vpc-cni" {
  cluster_name = aws_eks_cluster.finstream-cluster.name
  addon_name = "vpc-cni"
}

resource "aws_eks_addon" "finstream-eks-addons-coredns" {
  cluster_name = aws_eks_cluster.finstream-cluster.name
  addon_name = "coredns"
}

resource "aws_eks_addon" "finstream-eks-addons-kube-proxy" {
  cluster_name = aws_eks_cluster.finstream-cluster.name
  addon_name = "kube-proxy"
}
