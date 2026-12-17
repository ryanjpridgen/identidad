terraform {
  required_providers {
    azuread = {
      source  = "hashicorp/azuread"
      version = "~> 3"
    }
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 5"
    }
  }

  backend "azurerm" {
    use_oidc         = true
    use_azuread_auth = true
  }

  required_version = "~> 1.17.0"
}

provider "azuread" {}

provider "azurerm" {
  features {}
}

locals {
  oauth-subject = "repo:${var.organization}@${var.organization-id}/${var.repository-name}@${var.repository-id}"
}

### Source Control Automation Apps

module "production" {
  source = "./modules/azure-github"

  prefix = "prod"
  subject = local.oauth-subject
  branch-name = "main"
  environment = "Production"
}

module "development" {
  source = "./modules/azure-github"

  prefix = "dev"
  subject = local.oauth-subject
  branch-name = "development"
  environment = "Development"
}

### Management

resource "azurerm_management_group" "this" {
  display_name = "AutomationManagement"
}
