output "secret_arn" {
  value = aws_secretsmanager_secret.msteams_webhook.arn
}