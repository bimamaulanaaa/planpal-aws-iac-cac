#!/usr/bin/env bash
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

if [ -z "$(find . -maxdepth 1 -name '*.tf')" ]; then
  echo "terraform validate: no .tf at repo root, skipping"
  exit 0
fi

terraform init -backend=false -input=false >/dev/null
terraform validate
