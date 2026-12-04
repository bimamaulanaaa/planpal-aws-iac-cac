# Policy-as-code gate (conftest / OPA / Rego)

Offline enforcement of PlanPal / Platform Terraform conventions that checkov and
trivy do **not** cover. Policies run against the HCL itself via conftest's
`hcl2` parser — no `terraform plan`, no cloud, no state.

Each `.tf` file is parsed into one JSON document and evaluated. Rules live in two files:
`main.rego` (`package main`, applies to every file fed in) and `modules.rego`
(`package modules`, evaluated only against a module's own `.tf` files).

## Policies

| File | Namespace | Rule | `deny` when |
|------|-----------|------|-------------|
| `main.rego` | `main` | **Component tag present** | a resource sets a top-level `tags` argument but the tags lack a `Component` key. A type listed in `component_tag_exceptions` (currently `aws_subnet` -> `Tier`) may carry its alternate key instead. |
| `main.rego` | `main` | **Encryption at rest** | a resource in `encryption_attribute` does not set its required flag to `true` (`aws_db_instance` -> `storage_encrypted`, `aws_ebs_volume` -> `encrypted`; a missing attribute counts as not-encrypted). |
| `main.rego` | `main` | **IMDSv2 required** | an `aws_instance` or `aws_launch_template` declares a `metadata_options` block whose `http_tokens` is not `"required"`. |
| `main.rego` | `main` | **Generic `name_prefix`** | a `variable "name_prefix"` has a `validation` `condition` that hardcodes a project literal (`planpal` / `planpal` / `planpal`). Modules are registry-grade — validate `name_prefix` only as non-empty. |
| `modules.rego` | `modules` | **No provider blocks in modules** | a module `.tf` contains a `provider "..."` block. Modules declare `required_providers` / `configuration_aliases` in `versions.tf` only; provider config belongs to the env layer. |

`main.rego` also holds the `tags_have_key` helper, which matches whether `tags`
parsed as a literal object (`tags = { Component = "db" }`) or as a `merge(...)`
interpolation string (`tags = merge({ Component = var.component }, var.tags)`). The
data-driven tables (`component_tag_exceptions`, `encryption_attribute`,
`imds_resource_types`, `project_literals`) make each rule a one-line edit to extend.

## Run

The gate is wired into pre-commit (`terraform-conftest` hook) and
`scripts/precommit/tf-conftest.sh`. To run it by hand:

```sh
# package main — all .tf at the repo root, excluding examples/tests/.terraform
conftest test --parser hcl2 --policy policy --namespace main \
  --ignore '(/examples/|/tests/|/\.terraform/)' \
  $(find . -name '*.tf' \
      -not -path '*/examples/*' -not -path '*/tests/*' -not -path '*/.terraform/*')

# package modules — module-own .tf only (the no-provider rule in modules.rego)
conftest test --parser hcl2 --policy policy --namespace modules \
  --ignore '(/examples/|/tests/|/\.terraform/)' \
  $(find terraform/modules -name '*.tf' \
      -not -path '*/examples/*' -not -path '*/tests/*' -not -path '*/.terraform/*')
```

Or simply:

```sh
bash scripts/precommit/tf-conftest.sh
```

> Heads-up: the pre-commit hook and
> `tf-conftest.sh` currently run only the `main` namespace (`scan main .`). The
> `modules.rego` rule is exercised solely by the manual `--namespace modules`
> command above.

Inspect the parsed input a policy sees with:

```sh
conftest parse --parser hcl2 <your-file>.tf
```

> `examples/` and `tests/` are excluded on purpose: a module's `examples/basic`
> and `*.tftest.hcl` legitimately configure a `provider`, which the no-provider
> rule in `modules.rego` forbids in module code itself.
