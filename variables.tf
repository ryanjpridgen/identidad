variable "organization" {
  type = string
}

variable "organization-id" {
  type = number
}

variable "repository-name" {
  type = string
}

variable "repository-id" {
  type = number
}

variable "admin-principal-name" {
  type      = string
  sensitive = true

  validation {
    condition     = endswith(var.admin-principal-name, "@zaridias.com")
    error_message = "Invalid domain."
  }
}

variable "initial-user-password" {
  type      = string
  sensitive = true
}

variable "subscription-id-development" {
  type = string
}

variable "subscription-id-production" {
  type = string
}
