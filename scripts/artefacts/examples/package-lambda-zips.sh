#!/usr/bin/env bash
set -euo pipefail
shopt -s nullglob dotglob
# Keep ZIP metadata stable when build outputs have the same contents.
export LC_ALL=C TZ=UTC
unset ZIPOPT

repo_root=$(git -C "$(dirname "${BASH_SOURCE[0]}")" rev-parse --show-toplevel)
cd "$repo_root"
zip_directory=${1:-}
scratch=$(mktemp -d)
trap 'rm -rf -- "$scratch"' EXIT

pnpm run generate-dependencies
pnpm run build:archive

if [[ -n "$zip_directory" ]]; then
  mkdir -p "$zip_directory"
fi

packaged=false
for workspace in "$repo_root"/lambdas/*; do
  [[ -f "$workspace/package.json" ]] || continue
  builds_archive=$(jq -r '(.scripts // {}) | has("build:archive")' "$workspace/package.json")
  [[ "$builds_archive" == true ]] || continue

  name=${workspace##*/}
  if [[ ! "$name" =~ ^[a-z0-9]+([-_][a-z0-9]+)*$ ]]; then
    echo "Invalid Lambda workspace name: $name" >&2
    exit 1
  fi

  dist="$workspace/dist"
  payload="$scratch/$name"
  mkdir "$payload"
  : > "$scratch/entries"
  (
    cd "$dist"
    find . \( -type f -o -type l \) -print0 | sort -z > "$scratch/build-files"
    while IFS= read -r -d '' file; do
      [[ "$file" != "./$name.zip" && -f "$file" ]] || continue
      target="$payload/${file#./}"
      mkdir -p "${target%/*}"
      cp -pL "$file" "$target"
      chmod a=rX,u+w "$target"
      touch -t 198001010000 "$target"
      printf '%s\0' "$file" >> "$scratch/entries"
    done < "$scratch/build-files"
  )
  (
    cd "$payload"
    if [[ ! -s "$scratch/entries" ]]; then
      echo "No files to package in $dist." >&2
      exit 1
    fi
    LC_ALL=C.UTF-8 xargs -0 zip -q -X -D -nw "$scratch/$name.zip" < "$scratch/entries"
  )
  mv "$scratch/$name.zip" "$dist/$name.zip"
  if [[ -n "$zip_directory" ]]; then
    cp "$dist/$name.zip" "$zip_directory/$name.zip"
  fi
  packaged=true
done

if [[ "$packaged" == false ]]; then
  echo "No Lambda workspaces declare build:archive." >&2
  exit 1
fi
