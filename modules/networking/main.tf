
resource "aws_vpc" "terraform_lab" {
  cidr_block           = "10.0.0.0/16"
  enable_dns_support   = true
  enable_dns_hostnames = true

  tags = {
    Name    = "terraform-lab-vpc"
    Project = "terraform-aws-infrastructure"
  }
}

# Secure the VPC default security group
resource "aws_default_security_group" "default" {
  vpc_id = aws_vpc.terraform_lab.id

  tags = {
    Name = "terraform-lab-default-sg"
  }
}

resource "aws_subnet" "public_subnet" {
  vpc_id                  = aws_vpc.terraform_lab.id
  cidr_block              = "10.0.1.0/24"
  availability_zone       = "us-east-1a"
  map_public_ip_on_launch = false

  tags = {
    Name    = "terraform-lab-public-subnet"
    Project = "terraform-aws-infrastructure"
  }
}

resource "aws_internet_gateway" "terraform_lab_igw" {
  vpc_id = aws_vpc.terraform_lab.id

  tags = {
    Name    = "terraform-lab-igw"
    Project = "terraform-aws-infrastructure"
  }
}

resource "aws_route_table" "public_rt" {
  vpc_id = aws_vpc.terraform_lab.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.terraform_lab_igw.id
  }

  tags = {
    Name    = "terraform-lab-public-rt"
    Project = "terraform-aws-infrastructure"
  }
}

resource "aws_route_table_association" "public_assoc" {
  subnet_id      = aws_subnet.public_subnet.id
  route_table_id = aws_route_table.public_rt.id
}

resource "aws_security_group" "terraform_lab_sg" {
  #checkov:skip=CKV2_AWS_5:Security group attachment to EC2 verified using AWS CLI; cross-module reference is not recognised by Checkov.

  name        = "terraform-lab-sg"
  description = "Security group for Terraform AWS lab"
  vpc_id      = aws_vpc.terraform_lab.id

  tags = {
    Name    = "terraform-lab-sg"
    Project = "terraform-aws-infrastructure"
  }
}

resource "aws_vpc_security_group_egress_rule" "allow_outbound_ipv4" {
  security_group_id = aws_security_group.terraform_lab_sg.id
  description       = "Allow outbound IPv4 traffic"
  ip_protocol       = "-1"
  cidr_ipv4         = "0.0.0.0/0"
}

resource "aws_vpc_security_group_ingress_rule" "allow_ssh_my_ip" {
  security_group_id = aws_security_group.terraform_lab_sg.id
  cidr_ipv4         = "195.112.56.244/32"
  from_port         = 22
  to_port           = 22
  ip_protocol       = "tcp"

  description = "SSH access from my current public IP"
}

resource "aws_vpc_security_group_ingress_rule" "allow_http" {
  security_group_id = aws_security_group.terraform_lab_sg.id

  description = "Allow HTTP access to Nginx from my trusted IP"
  ip_protocol = "tcp"
  from_port   = 80
  to_port     = 80
  cidr_ipv4   = "195.112.56.244/32"

  tags = {
    Name = "terraform-lab-http"
  }
}

resource "aws_cloudwatch_log_group" "vpc_flow_logs" {

  #checkov:skip=CKV_AWS_158:Default CloudWatch Logs encryption is used to avoid customer-managed KMS key costs in this lab.
  #checkov:skip=CKV_AWS_338:One-day retention is intentionally configured to minimise lab storage costs.

  name              = "/aws/vpc/terraform-lab-flow-logs"
  retention_in_days = 1

  tags = {
    Name    = "terraform-lab-vpc-flow-logs"
    Project = "terraform-aws-infrastructure"
  }
}

resource "aws_iam_role" "vpc_flow_logs_role" {
  name = "terraform-lab-vpc-flow-logs-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Principal = {
          Service = "vpc-flow-logs.amazonaws.com"
        }
        Action = "sts:AssumeRole"
      }
    ]
  })

  tags = {
    Name    = "terraform-lab-vpc-flow-logs-role"
    Project = "terraform-aws-infrastructure"
  }
}

resource "aws_iam_role_policy" "vpc_flow_logs_policy" {
  name = "terraform-lab-vpc-flow-logs-policy"
  role = aws_iam_role.vpc_flow_logs_role.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "logs:CreateLogStream",
          "logs:PutLogEvents"
        ]
        Resource = "${aws_cloudwatch_log_group.vpc_flow_logs.arn}:*"
      },
      {
        Effect   = "Allow"
        Action   = "logs:DescribeLogStreams"
        Resource = "${aws_cloudwatch_log_group.vpc_flow_logs.arn}:*"
      },
      {
        Effect   = "Allow"
        Action   = "logs:DescribeLogGroups"
        Resource = "*"
      }
    ]
  })
}
resource "aws_flow_log" "terraform_lab_vpc_flow_log" {
  vpc_id               = aws_vpc.terraform_lab.id
  traffic_type         = "REJECT"
  log_destination_type = "cloud-watch-logs"
  log_destination      = aws_cloudwatch_log_group.vpc_flow_logs.arn
  iam_role_arn         = aws_iam_role.vpc_flow_logs_role.arn

  max_aggregation_interval = 600

  tags = {
    Name    = "terraform-lab-vpc-flow-logs"
    Project = "terraform-aws-infrastructure"
  }

  depends_on = [
    aws_iam_role_policy.vpc_flow_logs_policy
  ]
}