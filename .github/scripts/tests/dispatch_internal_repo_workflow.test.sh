#!/usr/bin/env bash
set -euo pipefail

repo_root=$(git rev-parse --show-toplevel)
payload=$(mktemp)
output=$(mktemp)
request=$(mktemp)
trap 'rm -f -- "$payload" "$output" "$request"' EXIT
export CAPTURE_PAYLOAD="$payload" CAPTURE_REQUEST="$request" GH_TOKEN=test-token

curl() {
  local arg previous='' is_post=false include_error_body=false
  for arg in "$@"; do
    [[ "$arg" != POST ]] || is_post=true
    [[ "$arg" != --fail-with-body ]] || include_error_body=true
    [[ "$arg" != https://* ]] || printf '%s' "$arg" > "$CAPTURE_REQUEST"
    if [[ "$previous" == -d ]]; then
      printf '%s' "$arg" > "$CAPTURE_PAYLOAD"
    fi
    previous="$arg"
  done
  if [[ "$is_post" == true ]]; then
    if [[ "${MOCK_DISPATCH_FAIL:-false}" == true ]]; then
      if [[ "$include_error_body" == true ]]; then
        echo '{"message":"dispatch rejected by GitHub"}'
      fi
      echo "curl: HTTP 422" >&2
      return 22
    fi
    printf '%s' "${MOCK_DISPATCH_RESPONSE:-{\"workflow_run_id\":123}}"
  else
    printf '%s' "{\"status\":\"completed\",\"conclusion\":\"${MOCK_CONCLUSION:-success}\"}"
  fi
}
sleep() { :; }
export -f curl sleep

script="$repo_root/.github/scripts/dispatch_internal_repo_workflow.sh"
sha=0123456789012345678901234567890123456789
args=(--releaseVersion "$sha" --targetWorkflow test.yaml --targetEnvironment main \
  --targetAccountGroup nhs-notify-example-dev --targetComponent app --terraformAction apply)

bash "$script" "${args[@]}" --infraRepoName nhs-notify-example --sourceLabel main > "$output"
jq -e --arg sha "$sha" '.inputs.releaseVersion == $sha and .inputs.infraRepoName == "nhs-notify-example" and .inputs.sourceLabel == "main"' "$payload" > /dev/null
grep -q '/actions/runs/123$' "$request"

bash "$script" "${args[@]}" > "$output"
jq -e --arg sha "$sha" '.inputs.releaseVersion == $sha and (.inputs | has("infraRepoName") | not) and (.inputs | has("sourceLabel") | not)' "$payload" > /dev/null

if bash "$script" --releaseVersion main > "$output" 2>&1; then
  echo "Missing required arguments were accepted" >&2
  exit 1
fi

if MOCK_DISPATCH_FAIL=true bash "$script" "${args[@]}" > "$output" 2>&1; then
  echo "A failed dispatch was accepted" >&2
  exit 1
fi
grep -q 'dispatch rejected by GitHub' "$output"

if MOCK_DISPATCH_RESPONSE='{}' bash "$script" "${args[@]}" > "$output" 2>&1; then
  echo "A dispatch without a run ID was accepted" >&2
  exit 1
fi

if MOCK_CONCLUSION=failure bash "$script" "${args[@]}" > "$output" 2>&1; then
  echo "A failed dispatched workflow was accepted" >&2
  exit 1
fi
