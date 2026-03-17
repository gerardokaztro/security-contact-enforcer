terraform {
  required_providers {
    aws = {
      source                = "hashicorp/aws"
      configuration_aliases = [aws.security, aws.management]
    }
  }
}

resource "aws_cloudwatch_event_rule" "ct_account_created" {
  provider    = aws.management
  name        = "security-contact-enforcer-ct-trigger"
  description = "Captura cuando Control Tower termina de provisionar una cuenta"

  event_pattern = jsonencode({
    source      = ["aws.controltower"]
    detail-type = ["AWS Service Event via CloudTrail"]
    detail = {
      eventName = ["CreateManagedAccount"]
    }
  })
}

resource "aws_cloudwatch_event_target" "to_security_bus" {
  provider  = aws.management
  rule      = aws_cloudwatch_event_rule.ct_account_created.name
  target_id = "SecurityEventBus"
  arn       = "arn:aws:events:${var.aws_region}:${var.security_account_id}:event-bus/security-event-bus"

  role_arn  = aws_iam_role.eventbridge_role.arn
}

resource "aws_iam_role" "eventbridge_role" {
  provider = aws.management
  name     = "security-contact-enforcer-eventbridge-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { Service = "events.amazonaws.com" }
      Action    = "sts:AssumeRole"
    }]
  })
}

resource "aws_iam_role_policy" "eventbridge_policy" {
  provider = aws.management
  name     = "security-contact-enforcer-eventbridge-policy"
  role     = aws_iam_role.eventbridge_role.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect   = "Allow"
      Action   = "events:PutEvents"
      Resource = "arn:aws:events:${var.aws_region}:${var.security_account_id}:event-bus/security-event-bus"
    }]
  })
}

resource "aws_cloudwatch_event_bus" "security_bus" {
  provider = aws.security
  name     = "security-event-bus"
}

resource "aws_cloudwatch_event_bus_policy" "allow_management" {
  provider       = aws.security
  event_bus_name = aws_cloudwatch_event_bus.security_bus.name

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Sid       = "AllowManagementAccountPutEvents"
      Effect    = "Allow"
      Principal = {
        AWS = "arn:aws:iam::${var.management_account_id}:root"
      }
      Action   = "events:PutEvents"
      Resource = aws_cloudwatch_event_bus.security_bus.arn
    }]
  })
}

resource "aws_cloudwatch_event_rule" "trigger_lambda" {
  provider       = aws.security
  name           = "security-contact-enforcer-trigger"
  event_bus_name = aws_cloudwatch_event_bus.security_bus.name
  description    = "Dispara la Lambda cuando llega un evento de CT desde Management"

  event_pattern = jsonencode({
    source      = ["aws.controltower"]
    detail-type = ["AWS Service Event via CloudTrail"]
    detail = {
      eventName = ["CreateManagedAccount"]
    }
  })
}

resource "aws_cloudwatch_event_target" "trigger_lambda" {
  provider       = aws.security
  rule           = aws_cloudwatch_event_rule.trigger_lambda.name
  event_bus_name = aws_cloudwatch_event_bus.security_bus.name
  target_id      = "SecurityContactEnforcerLambda"
  arn            = var.lambda_arn
}