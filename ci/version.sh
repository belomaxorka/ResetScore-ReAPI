#!/usr/bin/env bash
# Prints the version: PLUGIN_VERSION of a plugin, or the number from the only include file of a library
set -euo pipefail
cd "$(dirname "$0")/.."
scripting=addons/amxmodx/scripting
if compgen -G "$scripting/*.sma" > /dev/null; then
	version=$(sed -nE 's/^new const PLUGIN_VERSION\[\] = "([^"]+)";.*/\1/p' $scripting/*.sma)
else
	# 10203 is 1.2.3
	number=$(sed -nE 's/^#define [A-Z0-9]+_VERSION ([0-9]+)$/\1/p' $scripting/include/*.inc)
	version=$((number / 10000)).$((number / 100 % 100)).$((number % 100))
fi
[[ $version =~ ^[0-9]+\.[0-9]+\.[0-9]+(\+[0-9a-f]{7})?$ ]] || { echo "Expected one version like 1.2.3, got: '$version'" >&2; exit 1; }
echo "$version"
