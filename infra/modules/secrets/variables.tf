variable "environment" {
  description = "Ambiente de despliegue"
  type        = string
}

variable "msteams_webhook_url" {
  description = "MS Teams webhook URL para notificaciones"
  type        = string
  sensitive   = true
}

variable "secret_name" {
  description = "Nombre del secreto en Secrets Manager"
  type        = string
}