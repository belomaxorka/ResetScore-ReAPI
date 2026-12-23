#!/usr/bin/env bash
# Puts the committed files without export-ignore and the compiled plugin into dist/
set -euo pipefail
cd "$(dirname "$0")/.."
shopt -s nullglob
plugins=(build/plugins/*.amxx)
sources=(addons/amxmodx/scripting/*.sma addons/amxmodx/scripting/include/*.inc)
name=$(basename "${sources[0]%.*}")
version=$(bash ci/version.sh)

rm -rf dist && mkdir -p dist/package
git archive HEAD | tar x -C dist/package
if [ ${#plugins[@]} -gt 0 ]; then
	mkdir -p dist/package/addons/amxmodx/plugins
	cp "${plugins[@]}" dist/package/addons/amxmodx/plugins/
	cp "${plugins[@]}" dist/
fi
# The shared include goes into the archive for those who compile the source themselves
if [ -d .deps/slot32 ]; then
	mkdir -p dist/package/addons/amxmodx/scripting/include
	cp .deps/slot32/addons/amxmodx/scripting/include/*.inc dist/package/addons/amxmodx/scripting/include/
fi
(cd dist/package && zip -qr "../$name-$version.zip" .)
rm -rf dist/package
unzip -l "dist/$name-$version.zip"
