

resource "aws_route53_record" "sonarqube_private" {
  zone_id = aws_route53_zone.private.zone_id
  name    = "sonarqube.${var.private_domain}"
  type    = "A"
  ttl     = 60
  records = module.ec2_sonarqube.private_ips
}

resource "aws_route53_record" "observability_private" {
  zone_id = aws_route53_zone.private.zone_id
  name    = "observability.${var.private_domain}"
  type    = "A"
  ttl     = 60
  records = module.ec2_observability.private_ips
}


resource "aws_route53_record" "jenkins_private" {
  zone_id = aws_route53_zone.private.zone_id
  name    = "jenkins.${var.private_domain}"
  type    = "A"
  ttl     = 60
  records = module.ec2_jenkins.private_ips
}