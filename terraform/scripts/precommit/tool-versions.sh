#!/usr/bin/env bash
set -uo pipefail
cd "$(git rev-parse --show-toplevel)" || exit 1

terraform_pin="1.13"
tflint_pin="0.63.1"
checkov_pin="3.2.533"
conftest_pin="0.68.2"
gitleaks_pin="8.28.0"
trivy_pin="0.71.2"
shellcheck_pin="0.11.0"
infracost_pin="2.5.3"

drift=0

check() {
  local tool="$1" pin="$2" raw="$3"
  if ! command -v "$tool" >/dev/null 2>&1; then
    echo "skip  $tool (not installed locally)"
    return
  fi
  if printf '%s' "$raw" | grep -q -- "$pin"; then
    echo "ok    $tool matches CI pin $pin"
  else
    echo "DRIFT $tool: CI pins $pin, local is $(printf '%s' "$raw" | head -1)"
    drift=1
  fi
}

check terraform  "$terraform_pin"  "$(terraform version 2>/dev/null)"
check tflint     "$tflint_pin"     "$(tflint --version 2>/dev/null)"
check checkov    "$checkov_pin"    "$(checkov --version 2>/dev/null)"
check conftest   "$conftest_pin"   "$(conftest --version 2>/dev/null)"
check gitleaks   "$gitleaks_pin"   "$(gitleaks version 2>/dev/null)"
check trivy      "$trivy_pin"      "$(trivy --version 2>/dev/null)"
check shellcheck "$shellcheck_pin" "$(shellcheck --version 2>/dev/null)"
check infracost  "$infracost_pin"  "$(infracost --version 2>/dev/null)"

if [ "$drift" -ne 0 ]; then
  echo
  echo "Local tool versions differ from the CI-pinned versions above."
  echo "Run the pinned CI images locally for an exact match: /mirror-ci (pipeline-mirror)."
fi
exit 0
