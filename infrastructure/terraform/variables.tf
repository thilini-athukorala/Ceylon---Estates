variable "subscription_id" {
  description = "Azure subscription ID. Pass at plan time; do not commit it in a tfvars file."
  type        = string
}

variable "resource_group_name" {
  description = "Existing resource group to reuse."
  type        = string
  default     = "rg-ceylon-estates"
}

variable "location" {
  description = "VM/network region, chosen to colocate with the existing ACR and Container Apps environment."
  type        = string
  default     = "eastasia"
}

variable "acr_name" {
  description = "Existing Azure Container Registry name."
  type        = string
  default     = "ceylonestatesacr1203"
}

variable "acr_identity_name" {
  description = "Existing user-assigned identity with AcrPull on the ACR."
  type        = string
  default     = "id-ceylon-estates-acr"
}

variable "vm_name" {
  type    = string
  default = "ceylon-estates-vm"
}

variable "vm_size" {
  description = "East Asia B-series size; Standard_B2s is 2 vCPU / 4 GiB."
  type        = string
  default     = "Standard_B2s"
}

variable "admin_username" {
  type    = string
  default = "azureuser"
}

variable "admin_ssh_public_key" {
  description = "Public key for Linux VM login. Keep the private key outside this repository."
  type        = string

  validation {
    condition     = can(regex("^(ssh-ed25519|ssh-rsa|ecdsa-sha2-)", var.admin_ssh_public_key))
    error_message = "Provide an OpenSSH public key (ssh-ed25519, ssh-rsa, or ecdsa-sha2-*)."
  }
}

variable "ssh_source_cidr" {
  description = "Only this IPv4 CIDR may connect to SSH port 22; use the workstation's public IP with /32."
  type        = string

  validation {
    condition     = can(cidrnetmask(var.ssh_source_cidr))
    error_message = "Provide a valid IPv4 CIDR, preferably a single public address with /32."
  }
}

variable "os_disk_size_gb" {
  description = "Persistent Standard SSD OS disk size; MongoDB's named volume resides on this disk."
  type        = number
  default     = 64
}
