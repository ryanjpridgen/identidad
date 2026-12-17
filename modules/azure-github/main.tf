terraform {
  required_providers {
    azuread = {
      source = "hashicorp/azuread"
    }
  }
}

data "azuread_client_config" "current" {}

data "azuread_application_published_app_ids" "well_known" {}

data "azuread_service_principal" "msgraph" {
  client_id = local.microsoftGraphClientId
}

locals {
  microsoftGraphClientId = data.azuread_application_published_app_ids.well_known.result["MicrosoftGraph"]
  microsoftGraphOauthIds = data.azuread_service_principal.msgraph.oauth2_permission_scope_ids
}

resource "azuread_application_registration" "management" {
  display_name = "${var.environment} Github Resource Manager"
}

resource "azuread_application_owner" "management" {
  application_id  = azuread_application_registration.management.id
  owner_object_id = data.azuread_client_config.current.object_id
}

resource "azuread_application_federated_identity_credential" "management" {
  application_id = azuread_application_registration.management.id
  display_name   = "cloud-infra-${var.branch-name}-deploy"
  description    = "Terraform apply for azure resources in the ${var.environment} environment."
  audiences      = ["api://AzureADTokenExchange"]
  issuer         = "https://token.actions.githubusercontent.com"
  subject        = "${var.subject}:branch:${var.environment}"
}

resource "azuread_application_registration" "reader" {
  display_name = "${var.environment} Github Resource Reader"
}

resource "azuread_application_owner" "reader" {
  application_id  = azuread_application_registration.reader.id
  owner_object_id = data.azuread_client_config.current.object_id
}

resource "azuread_application_federated_identity_credential" "reader" {
  application_id = azuread_application_registration.reader.id
  display_name   = "cloud-infra-${var.branch-name}-plan"
  description    = "Terraform plan for azure resources in the ${var.environment} environment."
  audiences      = ["api://AzureADTokenExchange"]
  issuer         = "https://token.actions.githubusercontent.com"
  subject        = "${var.subject}:environment:${var.environment}"
}

output "management-principle-id" {
  value = azuread_application_registration.management.client_id
}

output "reader-principle-id" {
  value = azuread_application_registration.reader.client_id
}