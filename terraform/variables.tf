variable "aws_region" {
  description = "AWS region"
  type        = string
  default     = "us-east-1"
}

variable "project_name" {
  description = "Name of the project"
  type        = string
  default     = "nft-marketplace"
}

variable "environment" {
  description = "Environment name"
  type        = string
  default     = "production"
}

variable "domain_name" {
  description = "Domain name for the application"
  type        = string
}

variable "deployment_type" {
  description = "Deployment type: lightsail or ecs"
  type        = string
  default     = "lightsail"
  validation {
    condition     = contains(["lightsail", "ecs"], var.deployment_type)
    error_message = "Deployment type must be either 'lightsail' or 'ecs'."
  }
}
