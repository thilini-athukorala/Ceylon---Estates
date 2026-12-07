terraform {
  required_version = ">= 1.6.0, < 2.0.0"

  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 4.0"
    }
  }
}

provider "azurerm" {
  # Keep terraform plan read-only with respect to subscription provider registration.
  resource_provider_registrations = "none"
  features {}

  subscription_id = var.subscription_id
}
