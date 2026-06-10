variable "aws_region" {
  description = "AWS region to deploy into"
  type        = string
  default     = "ap-southeast-2"   # Sydney — closest to NZ
}

variable "project" {
  description = "Project name prefix for all resources"
  type        = string
  default     = "orderflow"
}

variable "environment" {
  description = "dev | staging | prod"
  type        = string
  default     = "dev"
}

variable "notification_email" {
  description = "Email address for order notifications"
  type        = string
  default     = "raj@example.com"
}
