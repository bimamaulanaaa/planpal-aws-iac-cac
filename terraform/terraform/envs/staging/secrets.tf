data "aws_secretsmanager_secret_version" "rds_master" {
  secret_id = module.rds.master_secret_arn
}

resource "random_password" "jwt_secret" {
  length  = 48
  special = false
}

locals {
  rds_creds = jsondecode(data.aws_secretsmanager_secret_version.rds_master.secret_string)

  database_url = format(
    "postgres://%s:%s@%s:%s/%s",
    local.rds_creds.username,
    urlencode(local.rds_creds.password),
    module.rds.address,
    module.rds.port,
    module.rds.database_name,
  )
}

module "secret_backend" {
  source      = "../../modules/secrets"
  secret_name = "${local.name_prefix}-secret-backend"

  secrets_data = {
    database_url = local.database_url
    redis_url    = "redis://${aws_route53_record.redis.fqdn}:6379"
    nats_url     = "nats://${aws_route53_record.nats.fqdn}:4222"
    jwt_secret   = random_password.jwt_secret.result
    ai_provider  = "bedrock"
    ai_model_id  = "anthropic.claude-haiku-4-5-20251001-v1:0"
    ai_region    = var.region

    google_client_id         = "REPLACE_VIA_CONSOLE"
    google_client_secret     = "REPLACE_VIA_CONSOLE"
    smtp_username            = "REPLACE_VIA_CONSOLE"
    smtp_password            = "REPLACE_VIA_CONSOLE"
    fcm_service_account_json = "REPLACE_VIA_CONSOLE"
    slack_signing_secret     = "REPLACE_VIA_CONSOLE"
    slack_bot_token          = "REPLACE_VIA_CONSOLE"
  }
}

module "secret_web" {
  source      = "../../modules/secrets"
  secret_name = "${local.name_prefix}-secret-web"

  secrets_data = {
    NEXT_PUBLIC_API_URL = "https://${var.public_fqdn}/api/v1"

    firebase_api_key             = "REPLACE_VIA_CONSOLE"
    firebase_auth_domain         = "REPLACE_VIA_CONSOLE"
    firebase_project_id          = "REPLACE_VIA_CONSOLE"
    firebase_storage_bucket      = "REPLACE_VIA_CONSOLE"
    firebase_messaging_sender_id = "REPLACE_VIA_CONSOLE"
    firebase_app_id              = "REPLACE_VIA_CONSOLE"
    firebase_measurement_id      = "REPLACE_VIA_CONSOLE"
    firebase_vapid_key           = "REPLACE_VIA_CONSOLE"
  }
}

