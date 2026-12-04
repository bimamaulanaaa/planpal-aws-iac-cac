

resource "aws_security_group" "openvpn" {
  name        = "${var.project}-sg-openvpn"
  description = "OpenVPN server. Accepts client UDP from internet."
  vpc_id      = module.network.vpc_id

  tags = {
    Name      = "${var.project}-sg-openvpn"
    Component = "network"
  }
}

resource "aws_vpc_security_group_ingress_rule" "openvpn_udp_1194" {
  security_group_id = aws_security_group.openvpn.id
  description       = "OpenVPN UDP from anywhere"
  ip_protocol       = "udp"
  from_port         = 1194
  to_port           = 1194
  cidr_ipv4         = "0.0.0.0/0"
}

resource "aws_vpc_security_group_egress_rule" "openvpn_all" {
  security_group_id = aws_security_group.openvpn.id
  description       = "All outbound: reach package mirrors, SSM, and route VPN client traffic to internet"
  ip_protocol       = "-1"
  cidr_ipv4         = "0.0.0.0/0"
}

resource "aws_security_group" "ai_runner" {
  name        = "${var.project}-sg-ai-runner"
  description = "AI CI runner (Jenkins agent). Outbound only: institute VPN, ECR/pkg pull, Jenkins controller, LiteLLM over VPN."
  vpc_id      = module.network.vpc_id

  tags = {
    Name      = "${var.project}-sg-ai-runner"
    Component = "ci"
  }
}

resource "aws_vpc_security_group_egress_rule" "ai_runner_all" {
  security_group_id = aws_security_group.ai_runner.id
  description       = "All outbound: OpenVPN to institute, ECR/apt pull, Jenkins JNLP, AWS APIs, LiteLLM via tunnel"
  ip_protocol       = "-1"
  cidr_ipv4         = "0.0.0.0/0"
}

resource "aws_security_group" "sonarqube" {
  name        = "${var.project}-sg-sonarqube"
  description = "SonarQube UI. Accessible from VPN client subnet and runner SG."
  vpc_id      = module.network.vpc_id

  tags = {
    Name      = "${var.project}-sg-sonarqube"
    Component = "compute"
  }
}

resource "aws_vpc_security_group_ingress_rule" "sonarqube_from_vpn_clients" {
  security_group_id = aws_security_group.sonarqube.id
  description       = "SonarQube UI from VPN client CIDR"
  ip_protocol       = "tcp"
  from_port         = 9000
  to_port           = 9000
  cidr_ipv4         = var.vpn_client_cidr
}

resource "aws_vpc_security_group_egress_rule" "sonarqube_all" {
  security_group_id = aws_security_group.sonarqube.id
  description       = "All outbound: apt updates, plugin registry, AWS Secrets/SSM access"
  ip_protocol       = "-1"
  cidr_ipv4         = "0.0.0.0/0"
}

resource "aws_security_group" "observability" {
  name        = "${var.project}-sg-observability"
  description = "Observability stack (Grafana + VictoriaMetrics/Loki/Tempo). Grafana UI from VPN; metrics/logs pushed from the VPC over mTLS."
  vpc_id      = module.network.vpc_id

  tags = {
    Name      = "${var.project}-sg-observability"
    Component = "observability"
  }
}

resource "aws_vpc_security_group_ingress_rule" "observability_grafana_from_openvpn" {
  security_group_id            = aws_security_group.observability.id
  description                  = "Grafana UI (nginx TLS) from the OpenVPN server (MASQUERADE source)"
  ip_protocol                  = "tcp"
  from_port                    = 443
  to_port                      = 443
  referenced_security_group_id = aws_security_group.openvpn.id
}

resource "aws_vpc_security_group_ingress_rule" "observability_push_mtls_from_vpc" {
  security_group_id = aws_security_group.observability.id
  description       = "Metrics/logs push (nginx mTLS proxy to VictoriaMetrics + Loki) from the VPC"
  ip_protocol       = "tcp"
  from_port         = 8443
  to_port           = 8443
  cidr_ipv4         = var.vpc_cidr
}

resource "aws_vpc_security_group_ingress_rule" "observability_otlp_grpc_from_vpc" {
  security_group_id = aws_security_group.observability.id
  description       = "Tempo OTLP gRPC traces from the VPC"
  ip_protocol       = "tcp"
  from_port         = 4317
  to_port           = 4317
  cidr_ipv4         = var.vpc_cidr
}

resource "aws_vpc_security_group_ingress_rule" "observability_otlp_http_from_vpc" {
  security_group_id = aws_security_group.observability.id
  description       = "Tempo OTLP HTTP traces from the VPC"
  ip_protocol       = "tcp"
  from_port         = 4318
  to_port           = 4318
  cidr_ipv4         = var.vpc_cidr
}

resource "aws_vpc_security_group_egress_rule" "observability_all" {
  security_group_id = aws_security_group.observability.id
  description       = "All outbound: apt updates, Grafana plugin registry, AWS Secrets/SSM access"
  ip_protocol       = "-1"
  cidr_ipv4         = "0.0.0.0/0"
}


resource "aws_security_group" "jenkins" {
  name        = "${var.project}-sg-jenkins"
  description = "Jenkins Server "
  vpc_id      = module.network.vpc_id


  tags = {
    Name      = "${var.project}-sg-jenkins"
    Component = "network"
  }
}

resource "aws_vpc_security_group_ingress_rule" "jenkins_from_vpn_clients" {
  security_group_id = aws_security_group.jenkins.id
  description       = "Jenkins UI (direct :8080) from VPN client CIDR - diagnostic"
  ip_protocol       = "tcp"
  from_port         = 8080
  to_port           = 8080
  cidr_ipv4         = var.vpn_client_cidr
}

resource "aws_vpc_security_group_ingress_rule" "jenkins_http_from_vpn_clients" {
  security_group_id = aws_security_group.jenkins.id
  description       = "Jenkins nginx :80 (redirects to :443) from VPN client CIDR"
  ip_protocol       = "tcp"
  from_port         = 80
  to_port           = 80
  cidr_ipv4         = var.vpn_client_cidr
}

resource "aws_vpc_security_group_ingress_rule" "jenkins_https_from_vpn_clients" {
  security_group_id = aws_security_group.jenkins.id
  description       = "Jenkins nginx :443 (TLS) from VPN client CIDR"
  ip_protocol       = "tcp"
  from_port         = 443
  to_port           = 443
  cidr_ipv4         = var.vpn_client_cidr
}

resource "aws_vpc_security_group_ingress_rule" "jenkins_https_from_ai_runner" {
  security_group_id            = aws_security_group.jenkins.id
  description                  = "Jenkins nginx :443 from AI runner (inbound agent connects over webSocket)"
  ip_protocol                  = "tcp"
  from_port                    = 443
  to_port                      = 443
  referenced_security_group_id = aws_security_group.ai_runner.id
}

resource "aws_vpc_security_group_ingress_rule" "jenkins_jnlp_from_ai_runner" {
  security_group_id            = aws_security_group.jenkins.id
  description                  = "Jenkins :8080 from AI runner (JNLP/TCP fallback + agent.jar)"
  ip_protocol                  = "tcp"
  from_port                    = 8080
  to_port                      = 8080
  referenced_security_group_id = aws_security_group.ai_runner.id
}


resource "aws_vpc_security_group_egress_rule" "jenkins_all" {
  security_group_id = aws_security_group.jenkins.id
  description       = "All outbound: apt updates, plugin registry , AWS Secrets/SSM access"
  ip_protocol       = "-1"
  cidr_ipv4         = "0.0.0.0/0"
}

resource "aws_vpc_security_group_ingress_rule" "sonarqube_from_jenkins" {
  security_group_id            = aws_security_group.sonarqube.id
  description                  = "SonarQube direct (9000) from Jenkins - diagnostic"
  ip_protocol                  = "tcp"
  from_port                    = 9000
  to_port                      = 9000
  referenced_security_group_id = aws_security_group.jenkins.id
}

resource "aws_vpc_security_group_ingress_rule" "sonarqube_from_ai_runner" {
  security_group_id            = aws_security_group.sonarqube.id
  description                  = "SonarQube direct (9000) from ai-runner - scanner submission during CI"
  ip_protocol                  = "tcp"
  from_port                    = 9000
  to_port                      = 9000
  referenced_security_group_id = aws_security_group.ai_runner.id
}

resource "aws_vpc_security_group_ingress_rule" "sonarqube_https_from_jenkins" {
  security_group_id            = aws_security_group.sonarqube.id
  description                  = "SonarQube nginx (443) from Jenkins for scanner analysis submission"
  ip_protocol                  = "tcp"
  from_port                    = 443
  to_port                      = 443
  referenced_security_group_id = aws_security_group.jenkins.id
}

resource "aws_vpc_security_group_ingress_rule" "jenkins_webhook_from_sonarqube" {
  security_group_id            = aws_security_group.jenkins.id
  description                  = "SonarQube quality-gate webhook back to Jenkins"
  ip_protocol                  = "tcp"
  from_port                    = 8080
  to_port                      = 8080
  referenced_security_group_id = aws_security_group.sonarqube.id
}


