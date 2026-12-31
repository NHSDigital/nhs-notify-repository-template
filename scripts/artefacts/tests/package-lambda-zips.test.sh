#!/usr/bin/env bash
set -euo pipefail

script="$(git rev-parse --show-toplevel)/scripts/artefacts/examples/package-lambda-zips.sh"
scratch=$(mktemp -d)
trap 'rm -rf -- "$scratch"' EXIT
export TEST_REPO="$scratch/repo"
mkdir -p "$TEST_REPO/lambdas/zip/dist/handler" "$TEST_REPO/lambdas/image/docker"
printf '{"scripts":{"build:archive":"build"}}\n' > "$TEST_REPO/lambdas/zip/package.json"
printf '{"scripts":{"build:archive":"build"}}\n' > "$TEST_REPO/lambdas/image/package.json"
printf 'handler\n' > "$TEST_REPO/lambdas/zip/dist/handler/index.js"
for dir in test tests __tests__; do
  mkdir -p "$TEST_REPO/lambdas/zip/dist/$dir" "$TEST_REPO/lambdas/zip/dist/handler/nested/$dir"
  printf 'test\n' > "$TEST_REPO/lambdas/zip/dist/$dir/test.js"
  printf 'test\n' > "$TEST_REPO/lambdas/zip/dist/handler/nested/$dir/test.js"
done
touch "$TEST_REPO/lambdas/image/docker/Dockerfile"
git() { printf '%s\n' "$TEST_REPO"; }
pnpm() { [[ "${FAIL_BUILD:-false}" != true ]]; }
export -f git pnpm

bash "$script" "$scratch/first"
bash "$script" "$scratch/second"
cmp "$scratch/first/zip-handler.zip" "$scratch/second/zip-handler.zip"
unzip -Z -1 "$scratch/first/zip-handler.zip" | grep -Fxq 'index.js'
if unzip -Z -1 "$scratch/first/zip-handler.zip" | grep -Eq '(^|/)(test|tests|__tests__)/'; then
  echo "Test files were included in a Lambda archive" >&2
  exit 1
fi
for dir in test tests __tests__; do
  [[ ! -e "$scratch/first/zip-$dir.zip" ]]
done
[[ -s "$TEST_REPO/lambdas/zip-handler/dist/zip-handler.zip" ]]
[[ ! -e "$scratch/first/image.zip" ]]

if FAIL_BUILD=true bash "$script" "$scratch/failed" >/dev/null 2>&1; then
  echo "A failed Lambda build was accepted." >&2
  exit 1
fi
