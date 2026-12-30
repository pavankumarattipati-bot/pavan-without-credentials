
# ==========================================
# 1. CREATE EKS CLUSTER
# ==========================================

resource "aws_eks_cluster" "pavan_eks" {
  name     = var.cluster_name
  role_arn = aws_iam_role.eks_cluster_role.arn
  version  = var.kubernetes_version

  vpc_config {
    subnet_ids = [
      aws_subnet.private_subnet1.id,
      aws_subnet.private_subnet2.id
    ]

    endpoint_private_access = true
    endpoint_public_access  = true
  }

  access_config {
    authentication_mode                         = "API_AND_CONFIG_MAP"
    bootstrap_cluster_creator_admin_permissions = true
  }

  tags = {
    Name        = "pavan-eks-cluster"
    Environment = "dev"
  }

  depends_on = [
    aws_iam_role_policy_attachment.cluster_policy
  ]
}


# ==========================================
# 2. CREATE IAM ROLE FOR EKS CLUSTER
# ==========================================

resource "aws_iam_role" "eks_cluster_role" {
  name = "pavan-eks-cluster-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"

    Statement = [{
      Effect = "Allow"

      Principal = {
        Service = "eks.amazonaws.com"
      }

      Action = "sts:AssumeRole"
    }]
  })
}


# ==========================================
# 3. ATTACH EKS CLUSTER POLICY
# ==========================================

resource "aws_iam_role_policy_attachment" "cluster_policy" {
  role = aws_iam_role.eks_cluster_role.name

  policy_arn = "arn:aws:iam::aws:policy/AmazonEKSClusterPolicy"
}


# ==========================================
# 4. READ EXISTING EC2 IAM ROLE
# ==========================================

data "aws_iam_role" "pavan_ec2_role" {
  name = "PAVAN-EKS-EC2-ROLE"
}


# ==========================================
# 5. ATTACH EKS DESCRIBE PERMISSION
# ==========================================

resource "aws_iam_role_policy" "eks_describe_policy" {
  name = "eks-describe-permission"

  role = data.aws_iam_role.pavan_ec2_role.name

  policy = jsonencode({
    Version = "2012-10-17"

    Statement = [{
      Effect = "Allow"

      Action = [
        "eks:DescribeCluster"
      ]

      Resource = "*"
    }]
  })
}


# ==========================================
# 6. CREATE EC2 INSTANCE PROFILE
# ==========================================

resource "aws_iam_instance_profile" "pavan_ec2_profile" {
  name = "Pavan-EKS-EC2-Profile"

  role = data.aws_iam_role.pavan_ec2_role.name
}


# ==========================================
# 7. CREATE EKS ACCESS ENTRY FOR EC2 ROLE
# ==========================================

resource "aws_eks_access_entry" "pavan_ec2_access" {
  cluster_name  = aws_eks_cluster.pavan_eks.name
  principal_arn = data.aws_iam_role.pavan_ec2_role.arn
  type          = "STANDARD"
}


# ==========================================
# 8. ASSOCIATE EKS READ-ONLY ACCESS POLICY
# ==========================================

resource "aws_eks_access_policy_association" "pavan_ec2_view_access" {
  cluster_name  = aws_eks_cluster.pavan_eks.name
  principal_arn = data.aws_iam_role.pavan_ec2_role.arn

  policy_arn = "arn:aws:eks::aws:cluster-access-policy/AmazonEKSAdminViewPolicy"

  access_scope {
    type = "cluster"
  }

  depends_on = [
    aws_eks_access_entry.pavan_ec2_access
  ]
}

