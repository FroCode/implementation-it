variable "resource_group_name" {
  description = "The name of the resource group in which to create the resources."
  type        = string
  default     = "myresource"
}

variable "location" {
  description = "The Azure region where resources will be created."
  type        = string
  default     = "East US"
}

variable "availability_set_name" {
  description = "The name of the Availability Set."
  type        = string
  default     = "my-availability-set"
}

variable "vm_size" {
  description = "The size of the virtual machines to deploy."
  type        = string
  default     = "Standard_B2s"
}

variable "admin_username" {
  description = "The admin username for the virtual machines."
  type        = string
  default     = "admin-myself"
}

variable "admin_password" {
  description = "The admin password for the virtual machines."
  type        = string
  default     = "Adminadmin123"
  sensitive   = true
}
