terraform {
  backend "s3" {
    bucket       = "planpal-tfstate-123456789012"
    key          = "pager8-global/terraform.tfstate"
    region       = "ap-southeast-3"
    encrypt      = true
    use_lockfile = true
  }
}
