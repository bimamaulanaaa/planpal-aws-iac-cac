#!/usr/bin/env bash
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

POLICY_DIR="policy"
IGNORE='(/examples/|/tests/|/\.terraform/)'

scan() {
  local namespace="$1"
  shift
  local roots=()
  local r
  for r in "$@"; do
    [ -d "$r" ] && roots+=("$r")
  done
  if [ "${#roots[@]}" -eq 0 ]; then
    echo "conftest ($namespace): no roots present"
    return 0
  fi
  local files=()
  while IFS= read -r f; do
    files+=("$f")
  done < <(find "${roots[@]}" -name '*.tf' \
    -not -path '*/examples/*' -not -path '*/tests/*' -not -path '*/.terraform/*' \
    | sort)
  if [ "${#files[@]}" -eq 0 ]; then
    echo "conftest ($namespace): no .tf files under ${roots[*]}"
    return 0
  fi
  echo "== conftest [$namespace]: ${#files[@]} file(s) under ${roots[*]} =="
  conftest test --parser hcl2 --policy "$POLICY_DIR" --namespace "$namespace" \
    --ignore "$IGNORE" "${files[@]}"
}

scan main .
scan modules terraform/modules
