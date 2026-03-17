terraform {
  required_providers {
    aws = {
      source = "hashicorp/aws"
    }
  }
}

resource "aws_secretsmanager_secret" "msteams_webhook" {
  name                    = var.secret_name
  description             = "MSTeams webhook URL para notificaciones de Security Contact Enforcer"
  recovery_window_in_days = 0

  tags = {
    Project     = "security-contact-enforcer"
    Environment = var.environment
    ManagedBy   = "terraform"
  }
}

resource "aws_secretsmanager_secret_version" "msteams_webhook" {
  secret_id     = aws_secretsmanager_secret.msteams_webhook.id
  secret_string = var.msteams_webhook_url
}