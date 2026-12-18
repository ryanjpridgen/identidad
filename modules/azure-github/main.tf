terraform {
  required_providers {
    azuread = {
      source = "hashicorp/azuread"
    }
  }
}

data "azuread_client_config" "current" {}

resource "azuread_application_registration" "management" {
  display_name = "${var.environment} Github Resource Manager"
}

resource "azuread_application_owner" "management" {
  application_id  = azuread_application_registration.management.id
  owner_object_id = data.azuread_client_config.current.object_id
}

resource "azuread_service_principal" "management" {
  client_id = azuread_application_registration.management.client_id
  owners    = [data.azuread_client_config.current.object_id]
}

resource "azuread_application_federated_identity_credential" "management" {
  application_id = azuread_application_registration.management.id
  display_name   = "cloud-infra-${lower(var.environment)}-deploy"
  description    = "Terraform apply for azure resources in the ${var.environment} environment."
  audiences      = ["api://AzureADTokenExchange"]
  issuer         = "https://token.actions.githubusercontent.com"
  subject        = "${var.subject}:branch:${var.branch-name}"

  lifecycle {
    create_before_destroy = true
  }
}

resource "azuread_application_registration" "reader" {
  display_name = "${var.environment} Github Resource Reader"
}

resource "azuread_application_owner" "reader" {
  application_id  = azuread_application_registration.reader.id
  owner_object_id = data.azuread_client_config.current.object_id
}

resource "azuread_service_principal" "reader" {
  client_id = azuread_application_registration.reader.client_id
  owners    = [data.azuread_client_config.current.object_id]
}

resource "azuread_application_federated_identity_credential" "reader" {
  application_id = azuread_application_registration.reader.id
  display_name   = "cloud-infra-${lower(var.environment)}-plan"
  description    = "Terraform plan for azure resources in the ${var.environment} environment."
  audiences      = ["api://AzureADTokenExchange"]
  issuer         = "https://token.actions.githubusercontent.com"
  subject        = "${var.subject}:environment:${var.environment}"

  lifecycle {
    create_before_destroy = true
  }
}

output "management_principal_id" {
  value = azuread_service_principal.management.object_id
}

output "reader_principal_id" {
  value = azuread_service_principal.reader.object_id
}
