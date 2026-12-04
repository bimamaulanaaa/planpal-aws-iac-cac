# AI CI smoke test — harmless comment to trigger an Atlantis plan (no resource change).
# Safe to remove before merging.
data "aws_ami" "planpal_base" {
  most_recent = true
  owners      = ["self"]

  filter {
    name   = "name"
    values = ["planpal-base-*"]
  }

  filter {
    name   = "state"
    values = ["available"]
  }
}
