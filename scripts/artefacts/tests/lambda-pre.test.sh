#!/usr/bin/env bash
set -euo pipefail

script="$(git rev-parse --show-toplevel)/infrastructure/terraform/components/examplecomponent/pre.sh.disabled"
scratch=$(mktemp -d)
trap 'rm -rf -- "$scratch"' EXIT
mkdir -p "$scratch/lambdas" "$scratch/scripts/artefacts/examples"
printf '#!/bin/sh\nprintf "%%s %%s\\n" "$ACTION" "$2" >> "$IMAGE_LOG"\nprintf "{}\\n"\n' > "$scratch/scripts/artefacts/examples/prepare-local-lambda-images.sh"
export TEST_ROOT="$scratch" TEST_LOG="$scratch/pnpm.log" IMAGE_LOG="$scratch/images.log"
export TEST_COMMIT=0123456789012345678901234567890123456789
export GITHUB_ACTIONS=true ACTION=plan TF_VAR_lambda_ecr_repository_name=test-repository
git() {
  if [[ "${1:-}" == -C ]]; then printf '%s\n' "$TEST_COMMIT"; else printf '%s\n' "$TEST_ROOT"; fi
}
pnpm() { printf '%s\n' "$*" >> "$TEST_LOG"; }
export -f git pnpm

if bash -c 'source "$1"' _ "$script" >/dev/null 2>&1; then
  echo "Deployment without a manifest was accepted" >&2
  exit 1
fi
printf '{"commit":"%s","images":{"example":"ecr/image"}}\n' "$TEST_COMMIT" > "$scratch/lambdas/deployment-manifest.json"
bash -c 'source "$1"; [[ "$TF_VAR_lambda_image_uris" == *ecr/image* ]]' _ "$script"
[[ ! -e "$TEST_LOG" ]]
rm "$scratch/lambdas/deployment-manifest.json"
LAMBDA_DESTROYING=true bash -c 'source "$1"' _ "$script"
grep -Fxq 'plan test-repository' "$IMAGE_LOG"
GITHUB_ACTIONS=false ACTION=destroy bash -c 'source "$1"' _ "$script"
grep -Fxq 'plan test-repository' "$IMAGE_LOG"
GITHUB_ACTIONS=false ACTION=apply bash -c 'source "$1"' _ "$script"
grep -Fxq 'apply test-repository' "$IMAGE_LOG"
grep -q 'run package:lambdas' "$TEST_LOG"
