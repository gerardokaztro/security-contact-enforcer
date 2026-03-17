terraform {
  required_providers {
    aws = {
      source = "hashicorp/aws"
    }
  }
}

resource "aws_lambda_function" "this" {
  function_name    = var.function_name
  role             = var.lambda_role_arn
  filename         = var.zip_path
  source_code_hash = var.zip_hash
  runtime          = "python3.12"
  handler          = "security_contact_enforcer.lambda_handler"
  timeout          = 300

  environment {
    variables = {
      MSTEAMS_WEBHOOK_URL      = var.secret_arn
      MANAGEMENT_ACCOUNT_ID    = var.management_account_id
      ORGANIZATION_READER_ROLE = var.org_reader_role
      AUDIT_ROLE               = var.audit_role
      CONTACT_NAME             = var.contact_name
      CONTACT_TITLE            = var.contact_title
      CONTACT_EMAIL            = var.contact_email
      CONTACT_PHONE            = var.contact_phone
    }
  }
}

resource "aws_cloudwatch_log_group" "this" {
  name              = "/aws/lambda/${var.function_name}"
  retention_in_days = 30
}