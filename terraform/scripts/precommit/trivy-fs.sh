#!/usr/bin/env bash
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"
trivy fs \
  --scanners vuln \
  --severity CRITICAL,HIGH \
  --quiet \
  --exit-code 1 \
  .
