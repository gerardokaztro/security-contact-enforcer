output "lambda_arn" {
  description = "ARN de la función Lambda security-contact-enforcer"
  value       = module.lambda.lambda_arn
}

output "event_bus_arn" {
  description = "ARN del Event Bus de seguridad en la cuenta Security"
  value       = module.eventbridge.event_bus_arn
}