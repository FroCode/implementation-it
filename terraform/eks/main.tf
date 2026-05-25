################################################################################
# Oracle VM HA → AWS EKS Implementation
# File: terraform/eks/main.tf
#
# Concept Mapping (Oracle VM Server User's Guide §9, Release 2.1):
#
#   §9.1.2  Server Pool           → EKS Cluster
#   §9.1.2  Oracle VM Manager     → EKS Control Plane (kube-apiserver)
#   §9.1.2  Oracle VM Agent       → kubelet (on each EC2 node)
#   §9.1.2  Server Pool Master    → etcd leader (AWS-managed, 3-AZ quorum)
#   §9.1.2  Heartbeat mechanism   → kubelet Node Leases (kube-node-lease ns)
#   §9.2.3  NFS Shared Storage    → Amazon EFS (ReadWriteMany)
#   §9.2.1  iSCSI Block Storage   → Amazon EBS via EBS CSI Driver
#   §9.3    Cluster creation      → aws_eks_cluster + node group
#   §9.3    Quorum                → etcd Raft (3 nodes across 3 AZs)
#   §9.7    Redundant networks    → VPC with 3 private + 3 public subnets
#   §9.8    Min 3 nodes, odd #    → node_group desired_size = 3
################################################################################

terraform {
  required_version = ">= 1.5.0"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
    kubernetes = {
      source  = "hashicorp/kubernetes"
      version = "~> 2.0"
    }
  }
}

provider "aws" {
  region = var.aws_region
  default_tags {
    tags = var.tags
  }
}

################################################################################
# DATA SOURCES
################################################################################

data "aws_availability_zones" "available" {
  # Dynamically discover 3 AZs in the target region.
  # §9.8: Each AZ maps to a separate physical "rack" (Fault Domain).
  state = "available"
  filter {
    name   = "opt-in-status"
    values = ["opt-in-not-required"]
  }
}

# Fetch the EKS-optimised AMI for managed node groups
data "aws_ssm_parameter" "eks_ami" {
  name = "/aws/service/eks/optimized-ami/${var.cluster_version}/amazon-linux-2/recommended/image_id"
}

################################################################################
# LOCALS
################################################################################

locals {
  # Use the first 3 available AZs — one per fault domain (§9.8)
  azs = slice(data.aws_availability_zones.available.names, 0, 3)

  # CIDR planning for management and storage separation (§9.7)
  vpc_cidr            = "10.0.0.0/16"
  private_subnets     = ["10.0.1.0/24", "10.0.2.0/24", "10.0.3.0/24"] # Worker nodes (§9.7: storage network)
  public_subnets      = ["10.0.101.0/24", "10.0.102.0/24", "10.0.103.0/24"] # LB ingress (§9.7: management network)
}

################################################################################
# §9.7 — NETWORKING: Separate Management and Storage Networks
#
# Oracle VM best practice: separate management and storage network paths.
# Implementation:
#   - Private subnets → worker nodes + EFS mount targets (storage plane)
#   - Public subnets  → NLB + NAT Gateway egress (management/ingress plane)
################################################################################

resource "aws_vpc" "main" {
  cidr_block           = local.vpc_cidr
  enable_dns_hostnames = true
  enable_dns_support   = true

  tags = {
    Name        = "${var.cluster_name}-vpc"
    OVMConcept  = "Network Isolation"
    Section     = "9.7"
  }
}

# Private subnets — one per AZ (one per Fault Domain, §9.8)
resource "aws_subnet" "private" {
  count             = 3
  vpc_id            = aws_vpc.main.id
  cidr_block        = local.private_subnets[count.index]
  availability_zone = local.azs[count.index]

  tags = {
    Name                              = "${var.cluster_name}-private-${local.azs[count.index]}"
    "kubernetes.io/cluster/${var.cluster_name}" = "shared"
    "kubernetes.io/role/internal-elb" = "1"
    OVMConcept                        = "Fault Domain ${count.index}"
    Section                           = "9.8"
  }
}

# Public subnets — NLB and NAT Gateway (management plane, §9.7)
resource "aws_subnet" "public" {
  count                   = 3
  vpc_id                  = aws_vpc.main.id
  cidr_block              = local.public_subnets[count.index]
  availability_zone       = local.azs[count.index]
  map_public_ip_on_launch = true

  tags = {
    Name                              = "${var.cluster_name}-public-${local.azs[count.index]}"
    "kubernetes.io/cluster/${var.cluster_name}" = "shared"
    "kubernetes.io/role/elb"          = "1"
    OVMConcept                        = "Management Network"
    Section                           = "9.7"
  }
}

resource "aws_internet_gateway" "igw" {
  vpc_id = aws_vpc.main.id
  tags   = { Name = "${var.cluster_name}-igw" }
}

# NAT Gateway — one per AZ for AZ-independent outbound connectivity
resource "aws_eip" "nat" {
  count  = 3
  domain = "vpc"
  tags   = { Name = "${var.cluster_name}-nat-eip-${count.index}" }
}

resource "aws_nat_gateway" "nat" {
  count         = 3
  allocation_id = aws_eip.nat[count.index].id
  subnet_id     = aws_subnet.public[count.index].id
  tags          = { Name = "${var.cluster_name}-nat-${count.index}" }
  depends_on    = [aws_internet_gateway.igw]
}

# Route tables
resource "aws_route_table" "public" {
  vpc_id = aws_vpc.main.id
  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.igw.id
  }
  tags = { Name = "${var.cluster_name}-public-rt" }
}

resource "aws_route_table" "private" {
  count  = 3
  vpc_id = aws_vpc.main.id
  route {
    cidr_block     = "0.0.0.0/0"
    nat_gateway_id = aws_nat_gateway.nat[count.index].id
  }
  tags = { Name = "${var.cluster_name}-private-rt-${count.index}" }
}

resource "aws_route_table_association" "public" {
  count          = 3
  subnet_id      = aws_subnet.public[count.index].id
  route_table_id = aws_route_table.public.id
}

resource "aws_route_table_association" "private" {
  count          = 3
  subnet_id      = aws_subnet.private[count.index].id
  route_table_id = aws_route_table.private[count.index].id
}

################################################################################
# §9.1.2 — ORACLE VM MANAGER → EKS CONTROL PLANE (IAM)
#
# The EKS control plane hosts:
#   - kube-apiserver    = Oracle VM Manager API
#   - kube-scheduler    = guest placement decisions
#   - etcd              = cluster state / Server Pool Master role
#   - controller-manager = HA failover controller (§9.1.3)
################################################################################

resource "aws_iam_role" "cluster" {
  name = "${var.cluster_name}-cluster-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Action    = "sts:AssumeRole"
      Effect    = "Allow"
      Principal = { Service = "eks.amazonaws.com" }
    }]
  })

  tags = {
    OVMConcept = "Oracle VM Manager"
    Section    = "9.1.2"
  }
}

resource "aws_iam_role_policy_attachment" "cluster_policy" {
  policy_arn = "arn:aws:iam::aws:policy/AmazonEKSClusterPolicy"
  role       = aws_iam_role.cluster.name
}

################################################################################
# §9.1.2 — SERVER POOL → EKS CLUSTER
#
# The EKS cluster IS the Oracle VM Server Pool.
# - Multi-AZ control plane = etcd quorum across 3 AZs (§9.3 quorum)
# - endpoint_private_access = nodes communicate over private network (§9.7)
################################################################################

resource "aws_security_group" "cluster" {
  name        = "${var.cluster_name}-cluster-sg"
  description = "EKS cluster control plane security group"
  vpc_id      = aws_vpc.main.id

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name       = "${var.cluster_name}-cluster-sg"
    OVMConcept = "Server Pool Network Boundary"
    Section    = "9.1.2"
  }
}

resource "aws_eks_cluster" "main" {
  name     = var.cluster_name
  role_arn = aws_iam_role.cluster.arn
  version  = var.cluster_version

  vpc_config {
    # Worker nodes in private subnets (§9.7 storage plane)
    subnet_ids              = aws_subnet.private[*].id
    security_group_ids      = [aws_security_group.cluster.id]
    endpoint_private_access = true  # Internal API access only (§9.7)
    endpoint_public_access  = true  # Allow kubectl from admin workstation
  }

  # Enable envelope encryption for Kubernetes Secrets
  encryption_config {
    provider {
      key_arn = aws_kms_key.eks.arn
    }
    resources = ["secrets"]
  }

  # Control plane logging — equivalent to Oracle VM Manager audit logs
  enabled_cluster_log_types = ["api", "audit", "authenticator", "controllerManager", "scheduler"]

  depends_on = [aws_iam_role_policy_attachment.cluster_policy]

  tags = {
    Name       = var.cluster_name
    OVMConcept = "Server Pool"
    Section    = "9.1.2"
  }
}

resource "aws_kms_key" "eks" {
  description             = "EKS cluster encryption key"
  deletion_window_in_days = 7
  enable_key_rotation     = true
  tags                    = { Name = "${var.cluster_name}-kms" }
}

################################################################################
# §9.1.2 — ORACLE VM AGENT → kubelet (EC2 Worker Nodes)
#
# Each EC2 node runs the kubelet daemon, which is the direct equivalent
# of the Oracle VM Agent:
#   - Reports health to the control plane (heartbeat, §9.5)
#   - Starts/stops guest containers (starts/stops VMs, §9.1.1)
#   - Executes failover restart commands from the controller (§9.1.3)
#
# §9.8: Minimum 3 nodes. One per AZ = one per Fault Domain.
# §9.3: Quorum requires odd number of nodes.
################################################################################

resource "aws_iam_role" "node" {
  name = "${var.cluster_name}-node-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Action    = "sts:AssumeRole"
      Effect    = "Allow"
      Principal = { Service = "ec2.amazonaws.com" }
    }]
  })

  tags = {
    OVMConcept = "Oracle VM Agent (kubelet)"
    Section    = "9.1.2"
  }
}

resource "aws_iam_role_policy_attachment" "node_worker" {
  policy_arn = "arn:aws:iam::aws:policy/AmazonEKSWorkerNodePolicy"
  role       = aws_iam_role.node.name
}

resource "aws_iam_role_policy_attachment" "node_cni" {
  policy_arn = "arn:aws:iam::aws:policy/AmazonEKS_CNI_Policy"
  role       = aws_iam_role.node.name
}

resource "aws_iam_role_policy_attachment" "node_ecr" {
  policy_arn = "arn:aws:iam::aws:policy/AmazonEC2ContainerRegistryReadOnly"
  role       = aws_iam_role.node.name
}

# Additional policy for EFS CSI driver on nodes
resource "aws_iam_role_policy_attachment" "node_efs" {
  policy_arn = "arn:aws:iam::aws:policy/AmazonElasticFileSystemClientReadWriteAccess"
  role       = aws_iam_role.node.name
}

resource "aws_security_group" "nodes" {
  name        = "${var.cluster_name}-nodes-sg"
  description = "Worker node security group"
  vpc_id      = aws_vpc.main.id

  ingress {
    description = "Node to node communication"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    self        = true
  }

  ingress {
    description     = "Control plane to node kubelet"
    from_port       = 10250
    to_port         = 10250
    protocol        = "tcp"
    security_groups = [aws_security_group.cluster.id]
  }

  ingress {
    description     = "NLB health probes (§9.5 heartbeat equivalent)"
    from_port       = 30000
    to_port         = 32767
    protocol        = "tcp"
    cidr_blocks     = ["0.0.0.0/0"]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name       = "${var.cluster_name}-nodes-sg"
    OVMConcept = "Oracle VM Server Network Interface"
    Section    = "9.7"
  }
}

resource "aws_eks_node_group" "workers" {
  cluster_name    = aws_eks_cluster.main.name
  node_group_name = "${var.cluster_name}-workers"
  node_role_arn   = aws_iam_role.node.arn

  # One subnet per AZ = one node per Fault Domain (§9.8)
  subnet_ids = aws_subnet.private[*].id

  instance_types = [var.node_instance_type]

  scaling_config {
    min_size     = var.node_min_count     # §9.8: Minimum 3 nodes
    desired_size = var.node_desired_count # One per AZ for fault isolation
    max_size     = var.node_max_count     # Allow autoscaling after a node failure
  }

  update_config {
    # During updates (§9.1.3 Scenario 1), update one node at a time.
    # Combined with PodDisruptionBudget this prevents service interruption.
    max_unavailable = 1
  }

  # Force nodes to spread across all 3 AZs — distinct Fault Domains (§9.8)
  labels = {
    "ovm.role"    = "worker"
    "ovm.section" = "9.1.2"
  }

  tags = {
    OVMConcept = "Oracle VM Server"
    Section    = "9.1.2"
  }

  depends_on = [
    aws_iam_role_policy_attachment.node_worker,
    aws_iam_role_policy_attachment.node_cni,
    aws_iam_role_policy_attachment.node_ecr,
    aws_iam_role_policy_attachment.node_efs,
  ]

  lifecycle {
    ignore_changes = [scaling_config[0].desired_size]
  }
}

################################################################################
# §9.5 — HEARTBEAT / CLUSTER ROOT → AMAZON EFS (NFS)
#
# Oracle VM HA requires:
#   1. Shared cluster root mounted at /OVS (all servers access the same FS)
#   2. Heartbeat file: fileserver.example.com:/OVS/.server_pool_hb
#
# Kubernetes / AWS Equivalent:
#   1. Amazon EFS = the shared NFS cluster root (/OVS)
#      - Multi-AZ: EFS mount targets in each AZ ensure no single AZ outage
#        can cut off storage access (unlike OCFS2 on single iSCSI target)
#      - ReadWriteMany access mode = all nodes mount the same filesystem
#        simultaneously, identical to OCFS2 shared mount semantics
#   2. kubelet Node Leases (kube-node-lease namespace) = heartbeat file
#      - kubelet renews a Lease object every 10s (default)
#      - Node Lifecycle Controller marks node NotReady if no heartbeat
#        for node-monitor-grace-period (40s default)
#
# §9.2.3 NFS-Based Shared Storage:
#   "fileserver.example.com:/OVS" → EFS DNS: <fs-id>.efs.<region>.amazonaws.com:/
################################################################################

resource "aws_security_group" "efs" {
  name        = "${var.cluster_name}-efs-sg"
  description = "Allow NFS traffic from worker nodes to EFS (§9.2.3 storage network)"
  vpc_id      = aws_vpc.main.id

  ingress {
    description     = "NFS port 2049 from worker nodes (§9.2.3)"
    from_port       = 2049
    to_port         = 2049
    protocol        = "tcp"
    security_groups = [aws_security_group.nodes.id]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name       = "${var.cluster_name}-efs-sg"
    OVMConcept = "Storage Network (§9.7 separation)"
    Section    = "9.2.3"
  }
}

# §9.2.3 — NFS Shared Storage (EFS filesystem = cluster root /OVS)
resource "aws_efs_file_system" "cluster_root" {
  creation_token   = "${var.cluster_name}-cluster-root"
  throughput_mode  = var.efs_throughput_mode
  encrypted        = true

  lifecycle_policy {
    transition_to_ia = "AFTER_30_DAYS"
  }

  tags = {
    Name       = "${var.cluster_name}-cluster-root"
    OVMConcept = "Shared Cluster Root (/OVS)"
    Section    = "9.5"
  }
}

# Mount target in each AZ — ensures no single AZ can block storage access
# This is the EFS equivalent of having redundant NFS export paths (§9.7)
resource "aws_efs_mount_target" "cluster_root" {
  count           = 3
  file_system_id  = aws_efs_file_system.cluster_root.id
  subnet_id       = aws_subnet.private[count.index].id
  security_groups = [aws_security_group.efs.id]
}

# EFS Access Point — scoped directory equivalent to /OVS/Repositories (§9.5)
resource "aws_efs_access_point" "app_data" {
  file_system_id = aws_efs_file_system.cluster_root.id

  posix_user {
    uid = 1000
    gid = 1000
  }

  root_directory {
    path = "/data"
    creation_info {
      owner_uid   = 1000
      owner_gid   = 1000
      permissions = "755"
    }
  }

  tags = {
    Name       = "${var.cluster_name}-app-data"
    OVMConcept = "Guest VM Disk Repository (/OVS/Repositories)"
    Section    = "9.5"
  }
}

################################################################################
# EKS ADD-ONS: CSI DRIVERS
#
# §9.2.1 iSCSI (block) → EBS CSI Driver (block storage per node)
# §9.2.3 NFS           → EFS CSI Driver (shared ReadWriteMany storage)
# §9.2   Shared storage→ Both drivers enable PersistentVolume provisioning
################################################################################

# OIDC provider — required for IAM Roles for Service Accounts (IRSA)
data "aws_iam_openid_connect_provider" "eks" {
  url        = aws_eks_cluster.main.identity[0].oidc[0].issuer
  depends_on = [aws_eks_cluster.main]
}

# EFS CSI Driver IAM role (IRSA pattern)
resource "aws_iam_role" "efs_csi" {
  name = "${var.cluster_name}-efs-csi-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect = "Allow"
      Principal = {
        Federated = data.aws_iam_openid_connect_provider.eks.arn
      }
      Action = "sts:AssumeRoleWithWebIdentity"
      Condition = {
        StringEquals = {
          "${replace(aws_eks_cluster.main.identity[0].oidc[0].issuer, "https://", "")}:sub" = "system:serviceaccount:kube-system:efs-csi-controller-sa"
          "${replace(aws_eks_cluster.main.identity[0].oidc[0].issuer, "https://", "")}:aud" = "sts.amazonaws.com"
        }
      }
    }]
  })

  tags = {
    OVMConcept = "Storage Driver (§9.2.3 NFS)"
    Section    = "9.2.3"
  }
}

resource "aws_iam_role_policy_attachment" "efs_csi" {
  role       = aws_iam_role.efs_csi.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AmazonEFSCSIDriverPolicy"
}

# EBS CSI Driver IAM role (iSCSI/block equivalent, §9.2.1)
resource "aws_iam_role" "ebs_csi" {
  name = "${var.cluster_name}-ebs-csi-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect = "Allow"
      Principal = {
        Federated = data.aws_iam_openid_connect_provider.eks.arn
      }
      Action = "sts:AssumeRoleWithWebIdentity"
      Condition = {
        StringEquals = {
          "${replace(aws_eks_cluster.main.identity[0].oidc[0].issuer, "https://", "")}:sub" = "system:serviceaccount:kube-system:ebs-csi-controller-sa"
          "${replace(aws_eks_cluster.main.identity[0].oidc[0].issuer, "https://", "")}:aud" = "sts.amazonaws.com"
        }
      }
    }]
  })

  tags = {
    OVMConcept = "Storage Driver (§9.2.1 iSCSI Block)"
    Section    = "9.2.1"
  }
}

resource "aws_iam_role_policy_attachment" "ebs_csi" {
  role       = aws_iam_role.ebs_csi.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AmazonEBSCSIDriverPolicy"
}

# EFS CSI EKS add-on (§9.2.3 NFS driver)
resource "aws_eks_addon" "efs_csi" {
  cluster_name             = aws_eks_cluster.main.name
  addon_name               = "aws-efs-csi-driver"
  service_account_role_arn = aws_iam_role.efs_csi.arn

  tags = {
    OVMConcept = "NFS Storage Driver"
    Section    = "9.2.3"
  }

  depends_on = [aws_eks_node_group.workers]
}

# EBS CSI EKS add-on (§9.2.1 iSCSI block equivalent)
resource "aws_eks_addon" "ebs_csi" {
  cluster_name             = aws_eks_cluster.main.name
  addon_name               = "aws-ebs-csi-driver"
  service_account_role_arn = aws_iam_role.ebs_csi.arn

  tags = {
    OVMConcept = "Block Storage Driver (iSCSI equivalent)"
    Section    = "9.2.1"
  }

  depends_on = [aws_eks_node_group.workers]
}

# CoreDNS add-on
resource "aws_eks_addon" "coredns" {
  cluster_name = aws_eks_cluster.main.name
  addon_name   = "coredns"
  depends_on   = [aws_eks_node_group.workers]
}

# kube-proxy add-on
resource "aws_eks_addon" "kube_proxy" {
  cluster_name = aws_eks_cluster.main.name
  addon_name   = "kube-proxy"
  depends_on   = [aws_eks_node_group.workers]
}

# VPC CNI add-on
resource "aws_eks_addon" "vpc_cni" {
  cluster_name = aws_eks_cluster.main.name
  addon_name   = "vpc-cni"
  depends_on   = [aws_eks_node_group.workers]
}
