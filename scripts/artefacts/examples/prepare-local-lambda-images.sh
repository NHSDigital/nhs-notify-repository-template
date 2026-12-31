#!/usr/bin/env bash
set -euo pipefail
shopt -s nullglob

cd "${1:?Repository root is required}"
repository=${2:?ECR repository name is required}
images='{}'
dockerfiles=(lambdas/*/docker/Dockerfile)
if (( ${#dockerfiles[@]} == 0 )); then
  printf '%s\n' "$images"
  exit 0
fi

case "${ACTION:?Terraform action is required}" in
  plan|apply) ;;
  *) echo "Unsupported Terraform action: $ACTION" >&2; exit 1 ;;
esac

commit=$(git rev-parse HEAD)
registry="${AWS_ACCOUNT_ID}.dkr.ecr.${REGION}.amazonaws.com"
if [[ -n "${GITHUB_TOKEN:-}" ]]; then
  ghcr_username="${GITHUB_ACTOR:-$(git config user.name || true)}"
  if [[ -z "$ghcr_username" ]]; then
    echo "Set GITHUB_ACTOR or configure git user.name for GHCR authentication." >&2
    exit 1
  fi
  printf '%s\n' "$GITHUB_TOKEN" | docker login ghcr.io --username "$ghcr_username" --password-stdin >&2
fi

if [[ "$ACTION" == apply ]]; then
  aws ecr get-login-password --region "$REGION" |
    docker login --username AWS --password-stdin "$registry" >&2
fi

for dockerfile in "${dockerfiles[@]}"; do
  folder=${dockerfile%/docker/Dockerfile}
  name=${folder##*/}
  build_image="lambda-local-$name:$commit"
  LAMBDA_IMAGE_URI="$build_image" LAMBDA_IMAGE_REVISION="$commit" \
    pnpm --dir "$folder" run build:container >&2
  image_id=$(docker image inspect --format '{{.Id}}' "$build_image")
  image_hash=${image_id#sha256:}
  tag="${PROJECT}-${ENVIRONMENT}-${COMPONENT}-$name-sha-${commit:0:9}-local-${image_hash:0:12}"
  uri="$registry/$repository:$tag"
  docker tag "$image_id" "$uri"
  if [[ "$ACTION" == apply ]]; then
    docker push "$uri" >&2
  fi
  images=$(jq -c --arg name "$name" --arg uri "$uri" '.[$name] = $uri' <<< "$images")
done

printf '%s\n' "$images"
