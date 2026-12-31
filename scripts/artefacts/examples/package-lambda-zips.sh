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

if [[ -n "$zip_directory" ]]; then
  mkdir -p "$zip_directory"
fi

package_archive() {
  local name=$1 dist=$2 payload destination
  if [[ ! "$name" =~ ^[a-z0-9]+([-_][a-z0-9]+)*$ ]]; then
    echo "Invalid Lambda workspace name: $name" >&2
    exit 1
  fi

  payload="$scratch/$name"
  mkdir "$payload"
  : > "$scratch/entries"
  (
    cd "$dist"
    find . \( -type d \( -name test -o -name tests -o -name __tests__ \) -prune \) -o \
      \( \( -type f -o -type l \) -print0 \) | sort -z > "$scratch/build-files"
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
  destination="$repo_root/lambdas/$name/dist"
  mkdir -p "$destination"
  cp "$scratch/$name.zip" "$destination/$name.zip"
  if [[ -n "$zip_directory" ]]; then
    cp "$scratch/$name.zip" "$zip_directory/$name.zip"
  fi
}

packaged=false
for workspace in "$repo_root"/lambdas/*; do
  [[ -f "$workspace/package.json" ]] || continue
  [[ ! -f "$workspace/docker/Dockerfile" ]] || continue
  build_script=$(jq -r '(.scripts // {}) |
    if has("build:archive") then "build:archive"
    elif has("build-lambda") then "build-lambda"
    elif has("lambda-build") then "lambda-build"
    else "none" end' "$workspace/package.json")
  [[ "$build_script" != none ]] || continue
  pnpm --dir "$workspace" run "$build_script"
  name=${workspace##*/}
  dist="$workspace/dist"
  [[ -d "$dist" ]] || { echo "Missing Lambda source directory: $dist" >&2; exit 1; }
  has_root_files=false
  for entry in "$dist"/*; do
    if [[ -f "$entry" && "$entry" != *.zip ]]; then
      has_root_files=true
      break
    fi
  done
  if [[ "$has_root_files" == true ]]; then
    package_archive "$name" "$dist"
    packaged=true
  else
    found=false
    for entry in "$dist"/*; do
      [[ -d "$entry" ]] || continue
      case "${entry##*/}" in test|tests|__tests__) continue ;; esac
      package_archive "$name-${entry##*/}" "$entry"
      found=true
      packaged=true
    done
    [[ "$found" == true ]] || { echo "No files to package in $dist." >&2; exit 1; }
  fi
done

if [[ "$packaged" == false ]]; then
  echo "No Lambda archive packages were found." >&2
  exit 1
fi
