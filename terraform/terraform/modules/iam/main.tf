resource "aws_iam_policy" "app_access" {
  name   = var.policy_name
  policy = jsonencode(var.policy)
}

resource "aws_iam_role" "this" {
  for_each = var.role_names

  name                 = each.value
  assume_role_policy   = jsonencode(var.assume_role_policy)
  permissions_boundary = var.permissions_boundary_arn

  tags = {
    Name      = each.value
    Component = var.component
    Role      = each.key
  }
}

resource "aws_iam_role_policy_attachment" "app_access" {
  for_each = var.role_names

  role       = aws_iam_role.this[each.key].name
  policy_arn = aws_iam_policy.app_access.arn
}

resource "aws_iam_instance_profile" "this" {
  for_each = var.instance_profile_names
  provider = aws.no_default_tags

  name = each.value
  role = aws_iam_role.this[each.key].name

  lifecycle {
    ignore_changes = [tags, tags_all]
  }
}
