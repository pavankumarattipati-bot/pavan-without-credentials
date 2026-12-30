

# 1. Create IAM Role for EKS Worker Nodes
resource "aws_iam_role" "eks_node_role" {
  name = "pavan-eks-worker-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"

    Statement = [{
      Effect = "Allow"

      Principal = {
        Service = "ec2.amazonaws.com"
      }

      Action = "sts:AssumeRole"
    }]
  })
}

# 2. Attach Worker Node Policy
resource "aws_iam_role_policy_attachment" "worker_policy" {
  role = aws_iam_role.eks_node_role.name

  policy_arn = "arn:aws:iam::aws:policy/AmazonEKSWorkerNodePolicy"
}

# 3. Attach CNI Policy
resource "aws_iam_role_policy_attachment" "cni_policy" {
  role = aws_iam_role.eks_node_role.name

  policy_arn = "arn:aws:iam::aws:policy/AmazonEKS_CNI_Policy"
}

# 4. Attach ECR Read Only Policy
resource "aws_iam_role_policy_attachment" "ecr_policy" {
  role = aws_iam_role.eks_node_role.name

  policy_arn = "arn:aws:iam::aws:policy/AmazonEC2ContainerRegistryReadOnly"
}

# 5. Create EKS Worker Node Group
resource "aws_eks_node_group" "pavan_workers" {

  cluster_name = aws_eks_cluster.pavan_eks.name

  node_group_name = "pavan-worker-group"

  node_role_arn = aws_iam_role.eks_node_role.arn

  subnet_ids = [
    aws_subnet.pavan_subnet.id,
    aws_subnet.public_subnet2.id
  ]

  instance_types = [
    var.instance_type
  ]

  ami_type = "AL2023_x86_64_STANDARD"

  capacity_type = "SPOT"

  scaling_config {
    desired_size = 2
    min_size     = 2
    max_size     = 2
  }

  update_config {
    max_unavailable = 1
  }

  labels = {
    role        = "worker"
    environment = "development"
  }

  tags = {
    Name = "pavan-private-subnet"
  }
  depends_on = [
    aws_iam_role_policy_attachment.worker_policy,
    aws_iam_role_policy_attachment.cni_policy,
    aws_iam_role_policy_attachment.ecr_policy,
    aws_route_table_association.private_association1,
    aws_route_table_association.private_association2
  ]
}

