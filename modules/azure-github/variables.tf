variable "prefix" {
  type = string
}

variable "subject" {
  type = string
}

variable "branch-name" {
  type = string

  validation {
    condition = contains(["development", "main"], var.branch-name)
    error_message = "Must be one of the protected branches development,main."
  }
}

variable "environment" {
  type = string

  validation {
    condition     = contains(["Development", "Production"], var.environment)
    error_message = "Must be one of Development,Production."
  }
}
