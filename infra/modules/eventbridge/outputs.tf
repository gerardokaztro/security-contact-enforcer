output "event_bus_arn" {
  description = "ARN del Event Bus de seguridad en la cuenta Security"
  value       = aws_cloudwatch_event_bus.security_bus.arn
}