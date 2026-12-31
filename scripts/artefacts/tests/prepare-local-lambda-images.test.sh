#!/usr/bin/env bash
set -euo pipefail

script="$(git rev-parse --show-toplevel)/scripts/artefacts/examples/prepare-local-lambda-images.sh"
scratch=$(mktemp -d)
trap 'rm -rf -- "$scratch"' EXIT
export TEST_LOG="$scratch/calls"
git() { printf '%s\n' 0123456789012345678901234567890123456789; }
aws() { echo aws >> "$TEST_LOG"; echo password; }
pnpm() {
  printf 'package %s %s %s\n' "$*" "$LAMBDA_IMAGE_URI" "$LAMBDA_IMAGE_REVISION" >> "$TEST_LOG"
  [[ "${PACKAGE_FAIL:-false}" != true ]]
}
docker() {
  local command=$1
  echo "$*" >> "$TEST_LOG"
  case "$command" in
    image) printf '%s\n' sha256:abcdef0123456789 ;;
    login) read -r _ ;;
    tag|push) ;;
    *) return 1 ;;
  esac
}
export -f git aws docker pnpm

[[ "$(bash "$script" "$scratch" test-repository)" == '{}' ]]
[[ ! -e "$TEST_LOG" ]]
mkdir -p "$scratch/lambdas/example/docker"
touch "$scratch/lambdas/example/docker/Dockerfile"
export AWS_ACCOUNT_ID=123456789012 REGION=eu-west-2 PROJECT=nhs ENVIRONMENT=pr123 COMPONENT=ping
uri='123456789012.dkr.ecr.eu-west-2.amazonaws.com/test-repository:nhs-pr123-ping-example-sha-012345678-local-abcdef012345'
result=$(ACTION=plan bash "$script" "$scratch" test-repository)
jq -e --arg uri "$uri" '. == {example: $uri}' <<< "$result" > /dev/null
grep -Fxq 'package --dir lambdas/example run build:container lambda-local-example:0123456789012345678901234567890123456789 0123456789012345678901234567890123456789' "$TEST_LOG"
grep -q '^tag ' "$TEST_LOG"
if grep -Eq '^(aws|login|push)( |$)' "$TEST_LOG"; then
  echo "Plan unexpectedly logged in or pushed an image" >&2
  exit 1
fi
: > "$TEST_LOG"
result=$(ACTION=apply bash "$script" "$scratch" test-repository)
jq -e --arg uri "$uri" '. == {example: $uri}' <<< "$result" > /dev/null
grep -Fxq 'aws' "$TEST_LOG"
grep -Fxq "push $uri" "$TEST_LOG"
grep -q '^login ' "$TEST_LOG"
if ACTION=destroy bash "$script" "$scratch" test-repository > /dev/null 2>&1; then
  echo "An unsupported action was accepted" >&2
  exit 1
fi
: > "$TEST_LOG"
if PACKAGE_FAIL=true ACTION=plan bash "$script" "$scratch" test-repository > /dev/null 2>&1; then
  echo "A failed package build was accepted" >&2
  exit 1
fi
if grep -Eq '^(image|tag|push)( |$)' "$TEST_LOG"; then
  echo "Image processing continued after the package build failed" >&2
  exit 1
fi
: > "$TEST_LOG"
GITHUB_TOKEN=test-token GITHUB_ACTOR=test-actor ACTION=plan bash "$script" "$scratch" test-repository > /dev/null
grep -Fxq 'login ghcr.io --username test-actor --password-stdin' "$TEST_LOG"
if grep -Eq '^(aws|push)( |$)' "$TEST_LOG"; then
  echo "Plan unexpectedly pushed an image" >&2
  exit 1
fi
