#!/bin/sh
set -eu

ci_section() {
  printf '\n========== %s ==========\n' "$*"
}

ci_note() {
  printf 'INFO: %s\n' "$*"
}

ci_context() {
  ci_section "CI context"
  commit="${GIT_COMMIT:-${BITBUCKET_COMMIT:-${GITHUB_SHA:-unknown}}}"
  if [ "$commit" != "unknown" ]; then
    commit="$(printf '%.12s' "$commit")"
  fi
  printf 'Repository: %s\n' "${JOB_NAME:-${BITBUCKET_REPO_FULL_NAME:-${GITHUB_REPOSITORY:-unknown}}}"
  printf 'Branch: %s\n' "${BRANCH_NAME:-${GIT_BRANCH:-${BITBUCKET_BRANCH:-${GITHUB_REF_NAME:-unknown}}}}"
  printf 'Commit: %s\n' "$commit"
  printf 'Pipeline: %s\n' "${BUILD_TAG:-${BITBUCKET_BUILD_NUMBER:-${GITHUB_RUN_ID:-local}}}"
  printf 'Workspace: %s\n' "$(pwd)"
}

ci_run() {
  ci_section "Run: $*"
  "$@"
}

ci_versions() {
  for tool in "$@"; do
    ci_section "$tool version"
    if ! command -v "$tool" >/dev/null 2>&1; then
      ci_note "$tool is not installed"
      continue
    fi
    case "$tool" in
      xcodebuild)
        "$tool" -version 2>&1 || true
        ;;
      sw_vers)
        "$tool" 2>&1 || true
        ;;
      *)
        "$tool" --version 2>&1 || "$tool" version 2>&1 || true
        ;;
    esac
  done
}
