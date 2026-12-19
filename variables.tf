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
