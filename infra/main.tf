terraform {
  required_version = ">= 1.14.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }

  backend "s3" {}
}

provider "aws" {
  alias   = "security"
  region  = var.aws_region
  profile = var.security_profile
}

provider "aws" {
  alias   = "management"
  region  = var.aws_region
  profile = var.management_profile
}

data "archive_file" "lambda_zip" {
  type        = "zip"
  source_dir  = "${path.module}/../src/package"
  output_path = "${path.module}/../src/security_contact_enforcer.zip"
}

module "iam" {
  source = "./modules/iam"

  providers = {
    aws = aws.security
  }

  environment           = "sandbox"
  account_id            = var.security_account_id
  aws_region            = var.aws_region
  org_reader_role       = var.org_reader_role
  management_account_id = var.management_account_id
  audit_role            = var.audit_role
}

module "secrets" {
  source = "./modules/secrets"

  providers = {
    aws = aws.security
  }

  environment         = "sandbox"
  secret_name         = var.secret_name
  msteams_webhook_url = var.teams_webhook_url
}

module "lambda" {
  source = "./modules/lambda"

  providers = {
    aws = aws.security
  }

  function_name         = var.function_name
  lambda_role_arn       = module.iam.lambda_role_arn
  zip_path              = data.archive_file.lambda_zip.output_path
  zip_hash              = data.archive_file.lambda_zip.output_base64sha256
  secret_arn            = module.secrets.secret_arn
  teams_webhook_url     = var.teams_webhook_url
  management_account_id = var.management_account_id
  org_reader_role       = var.org_reader_role
  audit_role            = var.audit_role
  contact_name          = var.contact_name
  contact_title         = var.contact_title
  contact_email         = var.contact_email
  contact_phone         = var.contact_phone
}

module "eventbridge" {
  source = "./modules/eventbridge"

  providers = {
    aws.security   = aws.security
    aws.management = aws.management
  }

  lambda_arn            = module.lambda.lambda_arn
  management_account_id = var.management_account_id
  security_account_id   = var.security_account_id
  aws_region            = var.aws_region
}