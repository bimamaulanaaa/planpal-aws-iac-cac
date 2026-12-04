terraform {
  backend "s3" {
    bucket       = "planpal-tfstate-123456789012"
    key          = "production/terraform.tfstate"
    region       = "ap-southeast-3"
    encrypt      = true
    use_lockfile = true
  }
}
