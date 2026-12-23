#!/usr/bin/env bash
# Puts the committed files without export-ignore and the compiled plugin into dist/
set -euo pipefail
cd "$(dirname "$0")/.."
name=$(basename addons/amxmodx/scripting/*.sma .sma)
version=$(bash ci/version.sh)

rm -rf dist && mkdir -p dist/package
git archive HEAD | tar x -C dist/package
mkdir -p dist/package/addons/amxmodx/plugins
cp build/plugins/*.amxx dist/package/addons/amxmodx/plugins/
cp build/plugins/*.amxx dist/
(cd dist/package && zip -qr "../$name-$version.zip" .)
rm -rf dist/package
unzip -l "dist/$name-$version.zip"
