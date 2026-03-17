variable "function_name" {
  description = "Nombre de la función Lambda"
  type        = string
}

variable "lambda_role_arn" {
  description = "ARN del IAM Role que asumirá la Lambda"
  type        = string
}

variable "zip_path" {
  description = "Ruta al archivo ZIP con el código de la Lambda"
  type        = string
}

variable "zip_hash" {
  description = "Hash del ZIP para detectar cambios en el código"
  type        = string
}

variable "teams_webhook_url" {
  description = "Webhook URL de MS Teams"
  type        = string
  sensitive   = true
}

variable "management_account_id" {
  description = "Account ID de la cuenta Management"
  type        = string
}

variable "org_reader_role" {
  description = "Nombre del rol en Management para leer la organización"
  type        = string
}

variable "audit_role" {
  description = "Nombre del rol a asumir en cuentas miembro"
  type        = string
}

variable "contact_name" {
  description = "Nombre del contacto de seguridad"
  type        = string
}

variable "contact_email" {
  description = "Email del contacto de seguridad"
  type        = string
}

variable "contact_phone" {
  description = "Teléfono del contacto de seguridad"
  type        = string
}

variable "secret_arn" {
  description = "ARN del secreto de Secrets Manager con el webhook URL"
  type        = string
}

variable "contact_title" {
  description = "Título del contacto de seguridad"
  type        = string
}