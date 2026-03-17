variable "environment" {
  description = "Ambiente de despliegue"
  type        = string
}

variable "account_id" {
  description = "AWS Account ID"
  type        = string
}

variable "aws_region" {
  description = "AWS Region"
  type        = string
}

variable "audit_role" {
  description = "Nombre del rol a asumir en cuentas miembro"
  type        = string
  default     = "AWSControlTowerExecution"
}

variable "org_reader_role" {
  description = "Nombre del rol a asumir en cuentas miembro"
  type        = string
}

variable "management_account_id" {
  description = "Account ID de la cuenta Management de AWS Organizations"
  type        = string
}