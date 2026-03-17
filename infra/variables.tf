variable "aws_region" {
  description = "Región AWS donde se despliega la infraestructura"
  type        = string
}

variable "teams_webhook_url" {
  description = "Webhook URL de MS Teams"
  type        = string
  sensitive   = true
}

variable "function_name" {
  description = "Nombre de la funcion lambda"
  type        = string
}

variable "management_account_id" {
  description = "Nombre de la cuenta MGMT"
  type        = string
}

variable "org_reader_role" {
  description = "Role IAM capaz de leer las cuentas de la organizacion"
  type        = string
}

variable "audit_role" {
  description = "Role IAM con el que se abre la sesion"
  type        = string
}

variable "secret_name" {
  description = "Nombre del secreto"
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
  description = "Telefono del contacto de seguridad"
  type        = string
}

variable "security_account_id" {
  description = "Cuenta de Seguridad donde se desplegara la infraestructura"
  type        = string
}

variable "security_profile" {
  description = "AWS CLI profile para la cuenta Security"
  type        = string
}

variable "management_profile" {
  description = "AWS CLI profile para la cuenta Management"
  type        = string
}

variable "contact_title" {
  description = "Título del contacto de seguridad"
  type        = string
}