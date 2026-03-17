variable "security_account_id" {
  description = "Account ID de la cuenta Security"
  type        = string
}

variable "management_account_id" {
  description = "Account ID de la cuenta Management"
  type        = string
}

variable "lambda_arn" {
  description = "ARN de la función Lambda a invocar"
  type        = string
}

variable "aws_region" {
  description = "Región AWS donde se despliega la infraestructura"
  type        = string
}