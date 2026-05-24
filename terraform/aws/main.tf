terraform {
  required_version = ">= 1.0.0"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

provider "aws" {
  region = var.aws_region
}

# 1. VPC
resource "aws_vpc" "main" {
  cidr_block           = "10.0.0.0/16"
  enable_dns_hostnames = true
  enable_dns_support   = true

  tags = {
    Name = "my-vpc"
  }
}

# 2. Internet Gateway (for public access to the Load Balancer)
resource "aws_internet_gateway" "gw" {
  vpc_id = aws_vpc.main.id

  tags = {
    Name = "my-igw"
  }
}

# 3. Subnets (in different Availability Zones for AZ-level redundancy)
resource "aws_subnet" "subnet_a" {
  vpc_id            = aws_vpc.main.id
  cidr_block        = "10.0.1.0/24"
  availability_zone = "${var.aws_region}a"
  map_public_ip_on_launch = true

  tags = {
    Name = "my-subnet-a"
  }
}

resource "aws_subnet" "subnet_b" {
  vpc_id            = aws_vpc.main.id
  cidr_block        = "10.0.2.0/24"
  availability_zone = "${var.aws_region}b"
  map_public_ip_on_launch = true

  tags = {
    Name = "my-subnet-b"
  }
}

# 4. Route Tables & Associations
resource "aws_route_table" "rt" {
  vpc_id = aws_vpc.main.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.gw.id
  }

  tags = {
    Name = "my-route-table"
  }
}

resource "aws_route_table_association" "a" {
  subnet_id      = aws_subnet.subnet_a.id
  route_table_id = aws_route_table.rt.id
}

resource "aws_route_table_association" "b" {
  subnet_id      = aws_subnet.subnet_b.id
  route_table_id = aws_route_table.rt.id
}

# 5. Security Group (Allow SSH and HTTP to VMs, and HTTP to Load Balancer)
resource "aws_security_group" "web_sg" {
  name        = "my-web-sg"
  description = "Allow inbound SSH and HTTP"
  vpc_id      = aws_vpc.main.id

  ingress {
    description = "HTTP access"
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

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
    Name = "my-web-sg"
  }
}

# 6. AWS Placement Group (Spread Strategy)
# A spread placement group places instances on distinct physical hardware racks,
# ensuring rack-level redundancy. This is the direct equivalent of an Azure Availability Set.
resource "aws_placement_group" "spread_pg" {
  name     = "my-spread-placement-group"
  strategy = "spread"
}

# 7. Application Load Balancer (ALB)
resource "aws_lb" "alb" {
  name               = "my-alb"
  internal           = false
  load_balancer_type = "application"
  security_groups    = [aws_security_group.web_sg.id]
  subnets            = [aws_subnet.subnet_a.id, aws_subnet.subnet_b.id]

  tags = {
    Name = "my-alb"
  }
}

# 8. ALB Target Group
resource "aws_lb_target_group" "tg" {
  name     = "my-alb-target-group"
  port     = 80
  protocol = "HTTP"
  vpc_id   = aws_vpc.main.id

  health_check {
    path                = "/"
    port                = "80"
    protocol            = "HTTP"
    healthy_threshold   = 2
    unhealthy_threshold = 2
    timeout             = 5
    interval            = 10
  }
}

# 9. ALB Listener
resource "aws_lb_listener" "http" {
  load_balancer_arn = aws_lb.alb.arn
  port              = "80"
  protocol          = "HTTP"

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.tg.arn
  }
}

# Cloud-init User Data
locals {
  user_data = <<EOF
#!/bin/bash
apt-get update -y
apt-get install -y nginx
systemctl start nginx
systemctl enable nginx
echo "<h1>Hello from HA Web App Backend - $(hostname)</h1>" > /var/www/html/index.html
EOF
}

# 10. Get latest Ubuntu 20.04 LTS AMI
data "aws_ami" "ubuntu" {
  most_recent = true
  owners      = ["099720109477"] # Canonical

  filter {
    name   = "name"
    values = ["ubuntu/images/hvm-ssd/ubuntu-focal-20.04-amd64-server-*"]
  }

  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }
}

# 11. EC2 Instance 1 (deployed in Subnet A, inside Spread Placement Group)
resource "aws_instance" "vm1" {
  ami                  = data.aws_ami.ubuntu.id
  instance_type        = var.instance_type
  subnet_id            = aws_subnet.subnet_a.id
  vpc_security_group_ids = [aws_security_group.web_sg.id]
  placement_group      = aws_placement_group.spread_pg.id
  user_data            = local.user_data

  tags = {
    Name = "my-vm1"
  }
}

# 12. EC2 Instance 2 (deployed in Subnet B, inside Spread Placement Group)
resource "aws_instance" "vm2" {
  ami                  = data.aws_ami.ubuntu.id
  instance_type        = var.instance_type
  subnet_id            = aws_subnet.subnet_b.id
  vpc_security_group_ids = [aws_security_group.web_sg.id]
  placement_group      = aws_placement_group.spread_pg.id
  user_data            = local.user_data

  tags = {
    Name = "my-vm2"
  }
}

# 13. Load Balancer Target Group Attachment
resource "aws_lb_target_group_attachment" "vm1_attachment" {
  target_group_arn = aws_lb_target_group.tg.arn
  target_id        = aws_instance.vm1.id
  port             = 80
}

resource "aws_lb_target_group_attachment" "vm2_attachment" {
  target_group_arn = aws_lb_target_group.tg.arn
  target_id        = aws_instance.vm2.id
  port             = 80
}

# Outputs
output "alb_dns_name" {
  description = "Public DNS name of the ALB"
  value       = aws_lb.alb.dns_name
}

output "vm1_private_ip" {
  description = "Private IP of VM 1"
  value       = aws_instance.vm1.private_ip
}

output "vm2_private_ip" {
  description = "Private IP of VM 2"
  value       = aws_instance.vm2.private_ip
}
