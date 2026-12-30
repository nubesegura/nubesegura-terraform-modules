#!/usr/bin/env bash
# Checks shared by .github/workflows/ci.yml and local runs, so the two cannot drift.
# Usage (Linux, from anywhere): bash scripts/ci_local.sh [fmt|validate|tflint|test|docs|actionlint|secrets]
#   no argument runs every job in that order; an unknown job exits 2.
# Pinned versions: scripts/ci/versions.env. The tools must be on PATH at exactly those versions (the script fails
# otherwise). PINNED_TOOLS_DIR (default ~/.local/share/pinned-tools/bin, when it exists) is put first on PATH.
# Blocks live in blocks/aws/<name>/ and blocks/gcp/<name>/. Any other folder under blocks/, a cloud folder without blocks
# or a block folder without main.tf stops the script. No cloud credentials are used.
set -euo pipefail

repo="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
# shellcheck source=/dev/null
. "$repo/scripts/ci/versions.env"
tools="${PINNED_TOOLS_DIR:-$HOME/.local/share/pinned-tools/bin}"
if [ -d "$tools" ]; then PATH="$tools:$PATH"; fi
export TF_IN_AUTOMATION=1
scratch="$(mktemp -d "${RUNNER_TEMP:-${TMPDIR:-/tmp}}/ci-local.XXXXXX")"
trap 'rm -rf "$scratch"' EXIT
export TF_PLUGIN_CACHE_DIR="${TF_PLUGIN_CACHE_DIR:-$scratch/plugin-cache}"
mkdir -p "$TF_PLUGIN_CACHE_DIR"

need() { # tool, expected version, actual output: the first x.y.z token must equal the pin
  local got
  got="$(grep -oE '[0-9]+(\.[0-9]+){2}' <<<"$3" | head -1 || true)"
  if [ "$got" != "$2" ]; then
    echo "::error::$1 $2 is required (see scripts/ci/versions.env), found: ${3:-not installed}" >&2
    exit 1
  fi
}
check_tool() { # tool, expected version
  local out
  case "$1" in
    terraform) out="$(terraform version 2>&1 | head -1 || true)"; need terraform "$2" "$out" ;;
    terragrunt) out="$(terragrunt --version 2>&1 | head -1 || true)"; need terragrunt "$2" "$out" ;;
    tflint) out="$(tflint --version 2>&1 | head -1 || true)"; need tflint "$2" "$out" ;;
    terraform-docs) out="$(terraform-docs --version 2>&1 | head -1 || true)"; need terraform-docs "$2" "$out" ;;
    actionlint) out="$(actionlint -version 2>&1 | head -1 || true)"; need actionlint "$2" "$out" ;;
    gitleaks) out="$(gitleaks version 2>&1 | head -1 || true)"; need gitleaks "$2" "$out" ;;
  esac
}

layout_error() { echo "::error::$1" >&2; exit 1; }
for d in "$repo"/blocks/*/; do
  case "$d" in
    */blocks/aws/ | */blocks/gcp/) ;;
    *) layout_error "unexpected folder ${d#"$repo"/}: blocks live in blocks/aws/<name>/ or blocks/gcp/<name>/" ;;
  esac
done
blocks=()
for cloud in aws gcp; do
  compgen -G "$repo/blocks/$cloud/*/" >/dev/null || layout_error "no blocks found in blocks/$cloud/"
  for d in "$repo/blocks/$cloud"/*/; do
    [ -f "${d}main.tf" ] || layout_error "${d#"$repo"/} has no main.tf, so it is not a block"
    blocks+=("${d%/}")
  done
done
each_block() { # job name, then the command to run with the block path appended
  local name="$1" b
  shift
  for b in "${blocks[@]}"; do
    echo "$name ${b#"$repo"/}"
    "$@" "$b"
  done
}
init_block() { terraform -chdir="$1" init -backend=false -input=false -no-color >/dev/null; }

job_fmt() {
  check_tool terraform "$TERRAFORM_VERSION"
  check_tool terragrunt "$TERRAGRUNT_VERSION"
  terraform fmt -check -recursive "$repo/blocks"
  if [ -d "$repo/templates/terragrunt" ]; then
    (cd "$repo/templates/terragrunt" && terragrunt hcl fmt --check)
  fi
}
validate_block() { # the block and each of its examples/*/
  local d
  for d in "$1" "$1"/examples/*/; do
    if [ -d "$d" ]; then
      # Separate statements: in `init && validate` a failed init would not stop the script
      init_block "${d%/}"
      terraform -chdir="${d%/}" validate -no-color
    fi
  done
}
job_validate() { check_tool terraform "$TERRAFORM_VERSION"; each_block validate validate_block; }
ruleset() { case "$1" in "$repo"/blocks/gcp/*) echo google ;; *) echo aws ;; esac; }
tflint_block() { # each block is linted only with the rules of its cloud
  init_block "$1"
  tflint --chdir="$1" --config="$scratch/tflint-$(ruleset "$1").hcl" --no-color
}
job_tflint() {
  check_tool tflint "$TFLINT_VERSION"
  check_tool terraform "$TERRAFORM_VERSION"
  local rules version
  for rules in aws google; do
    version="$TFLINT_AWS_RULESET_VERSION"
    if [ "$rules" = google ]; then version="$TFLINT_GOOGLE_RULESET_VERSION"; fi
    cat >"$scratch/tflint-$rules.hcl" <<HCL
plugin "$rules" {
  enabled = true
  version = "$version"
  source  = "github.com/terraform-linters/tflint-ruleset-$rules"
}
HCL
    tflint --init --config="$scratch/tflint-$rules.hcl" >/dev/null
  done
  each_block tflint tflint_block
}
test_block() { init_block "$1" && terraform -chdir="$1" test -no-color; }
job_test() { check_tool terraform "$TERRAFORM_VERSION"; each_block test test_block; }
# --lockfile=false: the lock files that earlier jobs leave must not change the generated tables (CI runs this job clean).
docs_block() { terraform-docs markdown table --lockfile=false --output-file README.md --output-mode inject --output-check "$1"; }
job_docs() { check_tool terraform-docs "$TERRAFORM_DOCS_VERSION"; each_block docs docs_block; }
job_actionlint() {
  check_tool actionlint "$ACTIONLINT_VERSION"
  command -v shellcheck >/dev/null || { echo "::error::shellcheck is required" >&2; exit 1; }
  if compgen -G "$repo/.github/workflows/*.yml" >/dev/null; then
    (cd "$repo" && actionlint -color=false)
  else
    echo "NOTICE: no workflow files yet"
  fi
}
job_secrets() {
  check_tool gitleaks "$GITLEAKS_VERSION"
  (cd "$repo" && gitleaks git --no-banner --redact .)
}

case "${1:-all}" in
  fmt | validate | tflint | test | docs | actionlint | secrets) "job_$1" ;;
  all) job_fmt; job_validate; job_tflint; job_test; job_docs; job_actionlint; job_secrets ;;
  *) echo "Usage: bash scripts/ci_local.sh [fmt|validate|tflint|test|docs|actionlint|secrets]" >&2; exit 2 ;;
esac
