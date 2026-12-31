#!/usr/bin/env bash
set -euo pipefail

rm -rf dist
pnpm exec esbuild --bundle --minify --sourcemap --target=es2020 --platform=node \
  --entry-names='[name]' --outdir=dist src/index.ts
