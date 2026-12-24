#!/usr/bin/env bash
set -euo pipefail
shopt -s nullglob

cd "${1:?Repository root is required}"
repository=${2:?ECR repository name is required}
source scripts/docker/docker.lib.sh
images='{}'
dockerfiles=(lambdas/*/docker/Dockerfile)
if (( ${#dockerfiles[@]} == 0 )); then
  printf '%s\n' "$images"
  exit 0
fi

commit=$(git rev-parse HEAD)
registry="${AWS_ACCOUNT_ID}.dkr.ecr.${REGION}.amazonaws.com"
scratch=$(mktemp -d)
trap 'rm -rf -- "$scratch"' EXIT

if [[ "$ACTION" == apply ]]; then
  aws ecr get-login-password --region "$REGION" |
    docker login --username AWS --password-stdin "$registry" >&2
fi

for dockerfile in "${dockerfiles[@]}"; do
  folder=${dockerfile%/docker/Dockerfile}
  name=${folder##*/}
  docker build --load --platform linux/amd64 --provenance=false \
    --build-arg "BUILD_COMMIT=$commit" --iidfile "$scratch/$name.id" \
    --file "$dockerfile" "$folder" >&2
  image_id=$(cat "$scratch/$name.id")
  image_hash=${image_id#sha256:}
  uri=$(AWS_REGION="$REGION" ECR_REPO="$repository" CONTAINER_NAME="$name" \
    CONTAINER_IMAGE_PREFIX="$PROJECT-$ENVIRONMENT-$COMPONENT" \
    CONTAINER_IMAGE_SUFFIX="sha-${commit:0:9}-local-${image_hash:0:12}" docker-calculate-image-name)
  docker tag "$image_id" "$uri"
  if [[ "$ACTION" == apply ]]; then
    docker push "$uri" >&2
  fi
  images=$(jq -c --arg name "$name" --arg uri "$uri" '.[$name] = $uri' <<< "$images")
done

printf '%s\n' "$images"
