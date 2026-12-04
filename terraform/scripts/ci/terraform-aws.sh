#!/bin/sh
set -eu

. ./scripts/ci/logging.sh

ci_context
ci_versions terraform
ci_run apk add --no-cache bash aws-cli
ci_versions aws
ci_run mkdir -p "$HOME/.terraform.d/plugin-cache"
export TF_PLUGIN_CACHE_DIR="$HOME/.terraform.d/plugin-cache"
export AWS_REGION="${AWS_REGION:-ap-southeast-3}"
export AWS_DEFAULT_REGION="$AWS_REGION"
printf 'TF_PLUGIN_CACHE_DIR=%s\n' "$TF_PLUGIN_CACHE_DIR"
printf 'AWS_REGION=%s\n' "$AWS_REGION"

configure_bitbucket_oidc_role() {
  role_arn="$1"
  role_label="$2"
  test -n "$role_arn" || { echo "$role_label is required"; exit 1; }
  export AWS_ROLE_ARN="$role_arn"
  export AWS_WEB_IDENTITY_TOKEN_FILE="$(pwd)/web-identity-token"
  printf '%s' "$BITBUCKET_STEP_OIDC_TOKEN" > "$AWS_WEB_IDENTITY_TOKEN_FILE"
  ci_note "Configured Bitbucket OIDC web identity token file"
  ci_note "Using AWS role from $role_label"
  ci_run aws sts get-caller-identity
}
