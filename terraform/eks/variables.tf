variable "aws_region" {
  description = "AWS region for all resources. Must support EKS and EFS."
  type        = string
  default     = "us-east-1"
}

variable "cluster_name" {
  description = <<-EOT
    Name of the EKS cluster.
    Maps to §9.1.2: the Oracle VM Server Pool name.
  EOT
  type    = string
  default = "oracle-ha-pool"
}

variable "cluster_version" {
  description = "Kubernetes version for the EKS control plane."
  type        = string
  default     = "1.29"
}

variable "node_instance_type" {
  description = <<-EOT
    EC2 instance type for each worker node.
    Maps to §9.1.2: each node is an 'Oracle VM Server' in the pool.
    t3.medium provides 2 vCPUs / 4 GiB RAM — suitable for demo workloads.
  EOT
  type    = string
  default = "t3.medium"
}

variable "node_min_count" {
  description = <<-EOT
    Minimum number of worker nodes in the pool.
    Maps to §9.8: 'Cluster Size — Minimum 3 nodes'.
    Must be an odd number to guarantee etcd quorum (§9.3 — quorum).
  EOT
  type    = number
  default = 3
}

variable "node_desired_count" {
  description = "Desired steady-state node count (one per AZ for fault-domain isolation)."
  type        = number
  default     = 3
}

variable "node_max_count" {
  description = "Maximum nodes allowed during autoscaling."
  type        = number
  default     = 6
}

variable "efs_throughput_mode" {
  description = <<-EOT
    EFS throughput mode.
    Maps to §9.2.3: NFS-Based Shared Storage.
    'bursting' is cost-effective for labs; use 'provisioned' in production SAN equivalents.
  EOT
  type    = string
  default = "bursting"
}

variable "tags" {
  description = "Common resource tags applied to all AWS resources."
  type        = map(string)
  default = {
    Project     = "oracle-ha-lab"
    ManagedBy   = "Terraform"
    OVMConcept  = "Server Pool"
    Section     = "9.1.2"
  }
}
