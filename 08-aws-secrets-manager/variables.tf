variable "region" {
  description = "AWS region."
  type        = string
  default     = "eu-south-1"
}

variable "environment" {
  description = "Environment name, used in the secret's path."
  type        = string
  default     = "dev"
}

variable "secret_version" {
  description = "Raise this number to generate and store a new password."
  type        = number
  default     = 1
}
