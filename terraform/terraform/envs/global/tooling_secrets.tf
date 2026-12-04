resource "random_password" "sonarqube_db" {
  length  = 32
  special = false

}

resource "aws_secretsmanager_secret" "sonarqube_db" {
  name                    = "${var.project}-sonarqube-db-credentials"
  description             = "PostgreSQL credentials for SonarQube (consumed by Ansible + SonarQube app)"
  recovery_window_in_days = 7

  tags = {
    Component = "observability"
  }
}

resource "aws_secretsmanager_secret_version" "sonarqube_db" {
  secret_id = aws_secretsmanager_secret.sonarqube_db.id
  secret_string = jsonencode({
    db_username = "sonarqube"
    db_password = random_password.sonarqube_db.result
    db_name     = "sonarqube"
  })
}

resource "random_password" "grafana_admin" {
  length  = 32
  special = false
}

resource "aws_secretsmanager_secret" "grafana_admin" {
  name                    = "${var.project}-grafana-admin-credentials"
  description             = "Grafana admin login (fetched by the Ansible observability role on first provision)"
  recovery_window_in_days = 7

  tags = {
    Component = "observability"
  }
}

resource "aws_secretsmanager_secret_version" "grafana_admin" {
  secret_id = aws_secretsmanager_secret.grafana_admin.id
  secret_string = jsonencode({
    admin_user     = "admin"
    admin_password = random_password.grafana_admin.result
  })
}

resource "aws_secretsmanager_secret" "observability_pager8_ingest" {
  name                    = "${var.project}-observability-pager8-ingest"
  description             = "Pager8 webhook ingest token for Grafana Unified Alerting. Store the raw token matching the Pager8 backend ingest_shared_secret."
  recovery_window_in_days = 7

  tags = {
    Component = "observability"
  }
}

resource "aws_secretsmanager_secret_version" "observability_pager8_ingest" {
  secret_id     = aws_secretsmanager_secret.observability_pager8_ingest.id
  secret_string = "PLACEHOLDER"

  lifecycle {
    ignore_changes = [secret_string]
  }
}

resource "tls_private_key" "observability_mtls_ca" {
  algorithm = "RSA"
  rsa_bits  = 4096
}

resource "tls_self_signed_cert" "observability_mtls_ca" {
  private_key_pem = tls_private_key.observability_mtls_ca.private_key_pem

  is_ca_certificate     = true
  validity_period_hours = 87600
  early_renewal_hours   = 720

  subject {
    common_name  = "${var.project}-observability-mtls-ca"
    organization = var.project
  }

  allowed_uses = [
    "cert_signing",
    "crl_signing",
  ]
}

resource "tls_private_key" "observability_mtls_server" {
  algorithm = "RSA"
  rsa_bits  = 2048
}

resource "tls_cert_request" "observability_mtls_server" {
  private_key_pem = tls_private_key.observability_mtls_server.private_key_pem

  dns_names = ["observability.${var.private_domain}"]

  subject {
    common_name  = "observability.${var.private_domain}"
    organization = var.project
  }
}

resource "tls_locally_signed_cert" "observability_mtls_server" {
  cert_request_pem   = tls_cert_request.observability_mtls_server.cert_request_pem
  ca_private_key_pem = tls_private_key.observability_mtls_ca.private_key_pem
  ca_cert_pem        = tls_self_signed_cert.observability_mtls_ca.cert_pem

  validity_period_hours = 87600
  early_renewal_hours   = 720

  allowed_uses = [
    "server_auth",
    "key_encipherment",
    "digital_signature",
  ]
}

resource "tls_private_key" "observability_mtls_client" {
  algorithm = "RSA"
  rsa_bits  = 2048
}

resource "tls_cert_request" "observability_mtls_client" {
  private_key_pem = tls_private_key.observability_mtls_client.private_key_pem

  subject {
    common_name  = "${var.project}-observability-mtls-client"
    organization = var.project
  }
}

resource "tls_locally_signed_cert" "observability_mtls_client" {
  cert_request_pem   = tls_cert_request.observability_mtls_client.cert_request_pem
  ca_private_key_pem = tls_private_key.observability_mtls_ca.private_key_pem
  ca_cert_pem        = tls_self_signed_cert.observability_mtls_ca.cert_pem

  validity_period_hours = 87600
  early_renewal_hours   = 720

  allowed_uses = [
    "client_auth",
    "key_encipherment",
    "digital_signature",
  ]
}

resource "aws_secretsmanager_secret" "observability_mtls" {
  name                    = "${var.project}-observability-mtls"
  description             = "mTLS PKI (CA + server + client PEMs) for the observability push endpoint (fetched by the Ansible observability role)"
  recovery_window_in_days = 7

  tags = {
    Component = "observability"
  }
}

resource "aws_secretsmanager_secret_version" "observability_mtls" {
  secret_id = aws_secretsmanager_secret.observability_mtls.id
  secret_string = jsonencode({
    ca_cert     = tls_self_signed_cert.observability_mtls_ca.cert_pem
    server_cert = tls_locally_signed_cert.observability_mtls_server.cert_pem
    server_key  = tls_private_key.observability_mtls_server.private_key_pem
    client_cert = tls_locally_signed_cert.observability_mtls_client.cert_pem
    client_key  = tls_private_key.observability_mtls_client.private_key_pem
  })
}


resource "random_password" "jenkins_admin" {
  length  = 32
  special = false
}

resource "aws_secretsmanager_secret" "jenkins_admin" {
  name                    = "${var.project}-jenkins-admin"
  description             = "Jenkins admin login (rendered into JCasC by the Ansible jenkins role)"
  recovery_window_in_days = 7

  tags = {
    Component = "ci-cd"
  }
}

resource "aws_secretsmanager_secret_version" "jenkins_admin" {
  secret_id = aws_secretsmanager_secret.jenkins_admin.id
  secret_string = jsonencode({
    jenkins_username = "admin"
    admin_password   = random_password.jenkins_admin.result
  })
}

resource "aws_secretsmanager_secret" "jenkins_bitbucket_token" {
  name                    = "${var.project}-jenkins-bitbucket-token"
  description             = "Atlassian API token for Bitbucket polling (populated out-of-band; JSON: {email, api_token})"
  recovery_window_in_days = 7

  tags = {
    Component = "ci-cd"
  }
}

resource "aws_secretsmanager_secret_version" "jenkins_bitbucket_token" {
  secret_id = aws_secretsmanager_secret.jenkins_bitbucket_token.id
  secret_string = jsonencode({
    email     = "PLACEHOLDER"
    api_token = "PLACEHOLDER"
  })

  lifecycle {
    ignore_changes = [secret_string]
  }
}

resource "aws_secretsmanager_secret" "jenkins_sonarqube_token" {
  name                    = "${var.project}-jenkins-sonarqube-token"
  description             = "SonarQube Global Analysis Token used by Jenkins (populated out-of-band; plain sqa_ string)"
  recovery_window_in_days = 7

  tags = {
    Component = "ci-cd"
  }
}

resource "aws_secretsmanager_secret_version" "jenkins_sonarqube_token" {
  secret_id     = aws_secretsmanager_secret.jenkins_sonarqube_token.id
  secret_string = "PLACEHOLDER"

  lifecycle {
    ignore_changes = [secret_string]
  }
}

resource "aws_secretsmanager_secret" "ai_runner_vpn" {
  name                    = "${var.project}-ai-runner-vpn"
  description             = "OpenVPN client config (.ovpn) for the AI runner to join the institute network reaching LiteLLM. Populated out-of-band; JSON: {ovpn_config}."
  recovery_window_in_days = 7

  tags = {
    Component = "ci"
  }
}

resource "aws_secretsmanager_secret_version" "ai_runner_vpn" {
  secret_id = aws_secretsmanager_secret.ai_runner_vpn.id
  secret_string = jsonencode({
    ovpn_config = "PLACEHOLDER"
  })

  lifecycle {
    ignore_changes = [secret_string]
  }
}

resource "aws_secretsmanager_secret" "ai_runner_jenkins" {
  name                    = "${var.project}-ai-runner-jenkins"
  description             = "Jenkins JNLP inbound-agent secret for the AI runner node. Populated out-of-band after registering the node in Jenkins; JSON: {agent_secret}."
  recovery_window_in_days = 7

  tags = {
    Component = "ci"
  }
}

resource "aws_secretsmanager_secret_version" "ai_runner_jenkins" {
  secret_id = aws_secretsmanager_secret.ai_runner_jenkins.id
  secret_string = jsonencode({
    agent_secret = "PLACEHOLDER"
  })

  lifecycle {
    ignore_changes = [secret_string]
  }
}
