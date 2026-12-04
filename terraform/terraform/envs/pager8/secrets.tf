resource "random_password" "ingest_shared_secret" {
  length  = 48
  special = false
}

locals {
  rds_creds    = jsondecode(data.aws_secretsmanager_secret_version.rds_master.secret_string)
  rds_endpoint = data.terraform_remote_state.production.outputs.rds_endpoint
  rds_host     = split(":", local.rds_endpoint)[0]
  rds_port     = split(":", local.rds_endpoint)[1]

  pager8_database_url = format(
    "postgres://%s:%s@%s:%s/%s",
    local.rds_creds.username,
    urlencode(local.rds_creds.password),
    local.rds_host,
    local.rds_port,
    var.pager8_database_name,
  )
}

module "secret_backend" {
  source      = "../../modules/secrets"
  secret_name = "${local.name_prefix}-secret-backend"

  secrets_data = {
    database_url         = local.pager8_database_url
    ingest_shared_secret = random_password.ingest_shared_secret.result

    apns_private_key = "REPLACE_VIA_CONSOLE"
    apns_key_id      = "REPLACE_VIA_CONSOLE"
    apns_team_id     = "REPLACE_VIA_CONSOLE"
    apns_topic       = "online.darisadam.pager8"
    apns_voip_topic  = "online.darisadam.pager8.voip"
    apns_env         = "production"

    critical_alerts_enabled = "false"
    push_sound_name         = "saya_akan_lawan.caf"
  }
}
