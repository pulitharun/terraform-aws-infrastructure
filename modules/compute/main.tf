
resource "aws_key_pair" "terraform_lab_key" {
  key_name   = "terraform-lab-key"
  public_key = var.ssh_public_key

  tags = {
    Name = "terraform-lab-key"
  }
}

resource "aws_instance" "terraform_lab_ec2" {
  #checkov:skip=CKV_AWS_135:t3.micro provides EBS optimisation by default; enabling the explicit flag would force replacement.
  #checkov:skip=CKV_AWS_126:Basic CloudWatch monitoring is intentionally used to minimise lab costs.
  #checkov:skip=CKV_AWS_88:Public IP is required for direct lab access; inbound SSH and HTTP are restricted to a trusted IP.

  ami                         = "ami-04b938437b69a2c9c"
  instance_type               = "t3.micro"
  monitoring                  = false
  subnet_id                   = var.subnet_id
  vpc_security_group_ids      = [var.security_group_id]
  key_name                    = aws_key_pair.terraform_lab_key.key_name
  associate_public_ip_address = true
  iam_instance_profile        = aws_iam_instance_profile.terraform_lab_ec2_profile.name


  user_data                   = file("${path.module}/scripts/install_nginx.sh")
  user_data_replace_on_change = false

  root_block_device {
    volume_size = 8
    volume_type = "gp3"
  }

  metadata_options {
    http_endpoint = "enabled"
    http_tokens   = "required"
  }

  lifecycle {
    prevent_destroy = true

    ignore_changes = [
      associate_public_ip_address
    ]
  }

  tags = {
    Name = "terraform-lab-ec2"
  }

  credit_specification {
    cpu_credits = "standard"
  }
}

resource "aws_iam_role" "terraform_lab_ec2_role" {
  name = "terraform-lab-ec2-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Principal = {
          Service = "ec2.amazonaws.com"
        }
        Action = "sts:AssumeRole"
      }
    ]
  })

  tags = {
    Name = "terraform-lab-ec2-role"
  }
}

resource "aws_iam_instance_profile" "terraform_lab_ec2_profile" {
  name = "terraform-lab-ec2-profile"
  role = aws_iam_role.terraform_lab_ec2_role.name
}