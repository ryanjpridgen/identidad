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

data "azuread_client_config" "current" {}

locals {
  oauth-subject = "repo:${var.organization}@${var.organization-id}/${var.repository-name}@${var.repository-id}"
}

### AD

data "azuread_service_principal" "apply" {
  display_name = "github-automation"
}

resource "azuread_user" "jeremy-dev" {
  display_name          = "(Dev) Ryan Jeremy Pridgen"
  user_principal_name   = "ryan-dev@zaridias.com"
  mail_nickname         = "ryan-dev"
  password              = var.initial-user-password
  force_password_change = true
}

resource "azuread_group" "ingenieria" {
  display_name     = "Ingeniería"
  security_enabled = true
  owners = [
    data.azuread_service_principal.apply.object_id
  ]
  members = [
    azuread_user.jeremy-dev.object_id
  ]
}

resource "azurerm_role_definition" "web-operator-production" {
  name        = "Production Web Operator"
  description = "Website operation role for production HTTP services."
  scope       = data.azurerm_subscription.production.id

  permissions {
    actions = [
      "Microsoft.Web/sites/read",
      "Microsoft.Web/sites/config/read",
      "Microsoft.Web/sites/config/list/action",
      "Microsoft.Web/sites/functions/read",
      "Microsoft.Web/sites/hostruntime/host/read",
      "Microsoft.Web/sites/hostruntime/functions/keys/read"
    ]
  }

  assignable_scopes = [
    data.azurerm_subscription.production.id
  ]
}

resource "azurerm_role_definition" "pc-operator-development" {
  name        = "Development PC Operator"
  description = "Basic operation and control over development PCs."
  scope       = data.azurerm_subscription.development.id

  permissions {
    actions = [
      "Microsoft.Compute/virtualMachines/read",
      "Microsoft.Compute/virtualMachines/instanceView/read",
      "Microsoft.Compute/virtualMachines/start/action",
      "Microsoft.Compute/virtualMachines/powerOff/action",
      "Microsoft.Compute/virtualMachines/deallocate/action"
    ]
  }

  assignable_scopes = [
    data.azurerm_subscription.development.id
  ]
}

resource "azurerm_role_assignment" "ingenieria-web-operator" {
  scope              = data.azurerm_subscription.production.id
  role_definition_id = azurerm_role_definition.web-operator-production.role_definition_resource_id
  principal_id       = azuread_group.ingenieria.object_id
}

resource "azurerm_role_assignment" "ingenieria-pc-operator" {
  scope              = data.azurerm_subscription.development.id
  role_definition_id = azurerm_role_definition.pc-operator-development.role_definition_resource_id
  principal_id       = azuread_group.ingenieria.object_id
}

### Function API authentication

# This app registration is the token audience for the Function App. The app-only
# access policy is enforced by App Service Authentication using the calling
# GitHub workflow application's client ID.
resource "azuread_application_registration" "function_api" {
  display_name = "${var.repository-name} Function API"
}

resource "azuread_service_principal" "function_api" {
  client_id = azuread_application_registration.function_api.client_id
  owners    = [data.azuread_service_principal.apply.object_id]
}

resource "azuread_application_identifier_uri" "function_api" {
  application_id = azuread_application_registration.function_api.id
  identifier_uri = "api://${azuread_application_registration.function_api.client_id}"
}

output "function_api_client_id" {
  description = "The Entra application ID used as the Function API token audience."
  value       = azuread_application_registration.function_api.client_id
}

### Source Control Automation Apps

module "production" {
  source = "./modules/azure-github"

  subject     = local.oauth-subject
  branch-name = "main"
  environment = "Production"
}

module "development" {
  source = "./modules/azure-github"

  subject     = local.oauth-subject
  branch-name = "development"
  environment = "Development"
}

### Management

data "azurerm_subscription" "development" {
  subscription_id = var.subscription-id-development
}

data "azurerm_subscription" "production" {
  subscription_id = var.subscription-id-production
}

resource "azurerm_management_group" "this" {
  display_name = "Workloads"

  subscription_ids = [
    data.azurerm_subscription.development.subscription_id,
    data.azurerm_subscription.production.subscription_id
  ]
}

resource "azurerm_role_assignment" "development-subscription-owner" {
  scope                = data.azurerm_subscription.development.id
  role_definition_name = "Owner"
  principal_id         = data.azuread_service_principal.apply.object_id

  depends_on = [azurerm_management_group.this]
}

resource "azurerm_role_assignment" "production-subscription-owner" {
  scope                = data.azurerm_subscription.production.id
  role_definition_name = "Owner"
  principal_id         = data.azuread_service_principal.apply.object_id

  depends_on = [azurerm_management_group.this]
}

# resource "azurerm_role_assignment" "owner" {
#   scope                = azurerm_management_group.this.id
#   role_definition_name = "Owner"
#   principal_id         = data.azuread_client_config.current.object_id
# }

# ### Azure subscriptions

# data "azurerm_billing_mca_account_scope" "this" {
#   billing_account_name = var.mca_billing_account_name
#   billing_profile_name = var.mca_billing_profile_name
#   invoice_section_name = var.mca_invoice_section_name
# }

# resource "azurerm_subscription" "development" {
#   subscription_name = "Development"
#   billing_scope_id  = data.azurerm_billing_mca_account_scope.this.id

#   lifecycle {
#     prevent_destroy = true
#   }
# }

# resource "azurerm_subscription" "production" {
#   subscription_name = "Production"
#   billing_scope_id  = data.azurerm_billing_mca_account_scope.this.id

#   lifecycle {
#     prevent_destroy = true
#   }
# }

# resource "azurerm_role_assignment" "development_deployer" {
#   scope                            = "/subscriptions/${azurerm_subscription.development.subscription_id}"
#   role_definition_name             = "Contributor"
#   principal_id                     = module.development.management_principal_id
#   principal_type                   = "ServicePrincipal"
#   skip_service_principal_aad_check = true
# }

# resource "azurerm_role_assignment" "development_reader" {
#   scope                            = "/subscriptions/${azurerm_subscription.development.subscription_id}"
#   role_definition_name             = "Reader"
#   principal_id                     = module.development.reader_principal_id
#   principal_type                   = "ServicePrincipal"
#   skip_service_principal_aad_check = true
# }

# resource "azurerm_role_assignment" "production_deployer" {
#   scope                            = "/subscriptions/${azurerm_subscription.production.subscription_id}"
#   role_definition_name             = "Contributor"
#   principal_id                     = module.production.management_principal_id
#   principal_type                   = "ServicePrincipal"
#   skip_service_principal_aad_check = true
# }

# resource "azurerm_role_assignment" "production_reader" {
#   scope                            = "/subscriptions/${azurerm_subscription.production.subscription_id}"
#   role_definition_name             = "Reader"
#   principal_id                     = module.production.reader_principal_id
#   principal_type                   = "ServicePrincipal"
#   skip_service_principal_aad_check = true
# }
