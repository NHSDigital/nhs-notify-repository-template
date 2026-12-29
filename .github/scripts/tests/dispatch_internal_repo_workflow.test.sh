#!/usr/bin/env bash
set -euo pipefail

repo_root=$(git rev-parse --show-toplevel)
payload=$(mktemp)
output=$(mktemp)
trap 'rm -f -- "$payload" "$output"' EXIT
export CAPTURE_PAYLOAD="$payload" GH_TOKEN=test-token

curl() {
  local arg previous='' is_post=false is_list=false
  for arg in "$@"; do
    [[ "$arg" != POST ]] || is_post=true
    [[ "$arg" != *'actions/runs?event=workflow_dispatch'* ]] || is_list=true
    if [[ "$previous" == -d ]]; then
      printf '%s' "$arg" > "$CAPTURE_PAYLOAD"
    fi
    previous="$arg"
  done
  if [[ "$is_post" == true ]]; then
    if [[ "${MOCK_DISPATCH_FAIL:-false}" == true ]]; then
      echo "dispatch rejected" >&2
      return 22
    fi
    printf '{}'
  elif [[ "$is_list" == true ]]; then
    printf '%s' '{"workflow_runs":[{"path":".github/workflows/test.yaml","name":"main nhs-notify-example-dev app apply","url":"https://api.github.com/repos/org/repo/actions/runs/1"}]}'
  else
    printf '%s' '{"status":"completed","conclusion":"success"}'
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
grep -q 'Failed to trigger workflow.*dispatch rejected' "$output"
