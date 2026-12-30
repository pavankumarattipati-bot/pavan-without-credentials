provider "aws" {
  region = "ap-southeast-2"
}

# 1. Create VPC
resource "aws_vpc" "pavan_vpc" {
  cidr_block = "10.0.0.0/16"

  tags = {
    Name = "pavan-vpc"
  }
}

# 2. Create Public Subnet 1
resource "aws_subnet" "pavan_subnet" {
  vpc_id                  = aws_vpc.pavan_vpc.id
  cidr_block              = "10.0.1.0/24"
  map_public_ip_on_launch = true
  availability_zone       = data.aws_availability_zones.available.names[0]

  tags = {
    Name                                = "pavan-public-subnet"
    "kubernetes.io/cluster/dev-cluster" = "shared"
    "kubernetes.io/role/elb"            = "1"
  }
}

# 3. Get Available Availability Zones
data "aws_availability_zones" "available" {
  state = "available"

  filter {
    name   = "opt-in-status"
    values = ["opt-in-not-required"]
  }
}

# 4. Create Private Subnet 1
resource "aws_subnet" "private_subnet1" {
  vpc_id            = aws_vpc.pavan_vpc.id
  cidr_block        = "10.0.2.0/24"
  availability_zone = data.aws_availability_zones.available.names[0]

  tags = {
    Name                                = "pavan-private-subnet-1"
    "kubernetes.io/cluster/dev-cluster" = "shared"
    "kubernetes.io/role/internal-elb"   = "1"
  }
}

# 5. Create Private Subnet 2
resource "aws_subnet" "private_subnet2" {
  vpc_id            = aws_vpc.pavan_vpc.id
  cidr_block        = "10.0.3.0/24"
  availability_zone = data.aws_availability_zones.available.names[1]

  tags = {
    Name                                = "pavan-private-subnet-2"
    "kubernetes.io/cluster/dev-cluster" = "shared"
    "kubernetes.io/role/internal-elb"   = "1"
  }
}

# 6. Create Public Subnet 2
resource "aws_subnet" "public_subnet2" {
  vpc_id            = aws_vpc.pavan_vpc.id
  cidr_block        = "10.0.4.0/24"
  availability_zone = data.aws_availability_zones.available.names[1]

  map_public_ip_on_launch = true

  tags = {
    Name                                = "pavan-public-subnet-2"
    "kubernetes.io/cluster/dev-cluster" = "shared"
    "kubernetes.io/role/elb"            = "1"
  }
}

# 7. Create Internet Gateway
resource "aws_internet_gateway" "pavan_igw" {
  vpc_id = aws_vpc.pavan_vpc.id
}

# 8. Create Public Route Table
resource "aws_route_table" "pavan_rt" {
  vpc_id = aws_vpc.pavan_vpc.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.pavan_igw.id
  }
}

# 9. Associate Public Subnet 1
resource "aws_route_table_association" "pavan_association" {
  subnet_id      = aws_subnet.pavan_subnet.id
  route_table_id = aws_route_table.pavan_rt.id
}

# 10. Associate Public Subnet 2
resource "aws_route_table_association" "public_association2" {
  subnet_id      = aws_subnet.public_subnet2.id
  route_table_id = aws_route_table.pavan_rt.id
}

# 11. Create Security Group
resource "aws_security_group" "pavan_sg" {
  name        = "pavan-sg"
  description = "Security group for Pavan management EC2"
  vpc_id      = aws_vpc.pavan_vpc.id

  ingress {
    description = "SSH access"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "pavan-sg"
  }
}


# 12. Create EC2
resource "aws_instance" "pavan_ec2" {
  ami                         = "ami-0edd0480cb423ddb7"
  instance_type               = "t3.micro"
  subnet_id                   = aws_subnet.pavan_subnet.id
  vpc_security_group_ids      = [aws_security_group.pavan_sg.id]
  associate_public_ip_address = true

  # Attach IAM instance profile
  iam_instance_profile = aws_iam_instance_profile.pavan_ec2_profile.name

  depends_on = [
    aws_route_table_association.pavan_association
  ]

  user_data                   = trimspace(file("${path.module}/userdata.sh"))
  user_data_replace_on_change = true
  tags = {
    Name = "pavan-ec2"
  }
}


# 13. Allocate Elastic IP for NAT Gateway
resource "aws_eip" "pavan_nat_eip" {
  domain = "vpc"

  tags = {
    Name = "pavan-nat-eip"
  }
}

# 14. Create NAT Gateway in Public Subnet 1
resource "aws_nat_gateway" "pavan_nat" {
  allocation_id = aws_eip.pavan_nat_eip.id
  subnet_id     = aws_subnet.pavan_subnet.id

  tags = {
    Name = "pavan-nat-gateway"
  }

  depends_on = [
    aws_internet_gateway.pavan_igw
  ]
}

# 15. Create Private Route Table
resource "aws_route_table" "private_rt" {
  vpc_id = aws_vpc.pavan_vpc.id

  route {
    cidr_block     = "0.0.0.0/0"
    nat_gateway_id = aws_nat_gateway.pavan_nat.id
  }

  tags = {
    Name = "pavan-private-rt"
  }
}

# 16. Associate Private Subnet 1
resource "aws_route_table_association" "private_association1" {
  subnet_id      = aws_subnet.private_subnet1.id
  route_table_id = aws_route_table.private_rt.id
}

# 17. Associate Private Subnet 2
resource "aws_route_table_association" "private_association2" {
  subnet_id      = aws_subnet.private_subnet2.id
  route_table_id = aws_route_table.private_rt.id
}

# 18. Output Available Availability Zones
output "available_azs" {
  description = "List of available AZ names"
  value       = data.aws_availability_zones.available.names
}

# 19. Output VPC ID
output "vpc_id" {
  value = aws_vpc.pavan_vpc.id
}

