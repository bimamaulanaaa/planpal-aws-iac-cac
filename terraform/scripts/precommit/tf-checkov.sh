#!/usr/bin/env bash
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"
checkov -d . --config-file .checkov.yaml --compact --quiet
