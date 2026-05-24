variable "aws_region" {
  description = "The AWS region to deploy resources into."
  type        = string
  default     = "us-east-1"
}

variable "instance_type" {
  description = "The EC2 instance type for the web servers."
  type        = string
  default     = "t3.micro"
}

variable "admin_username" {
  description = "The default user for Ubuntu instances."
  type        = string
  default     = "ubuntu"
}
