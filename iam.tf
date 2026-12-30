
# #1. Read existing IAM Role
# data "aws_iam_role" "pavan_ec2_role" {
#   name = "PAVAN-EKS-EC2-ROLE"
# }

# #2. Attach EKS Describe Permission
# resource "aws_iam_role_policy" "eks_describe_policy" {
#   name = "eks-describe-permission"

#   role = data.aws_iam_role.pavan_ec2_role.name

#   policy = jsonencode({
#     Version = "2012-10-17"

#     Statement = [{
#       Effect = "Allow"

#       Action = [
#         "eks:DescribeCluster"
#       ]

#       Resource = "*"
#     }]
#   })
# }

# #3. Create Instance Profile
# resource "aws_iam_instance_profile" "pavan_ec2_profile" {
#   name = "Pavan-EKS-EC2-Profile"

#   role = data.aws_iam_role.pavan_ec2_role.name
# }


