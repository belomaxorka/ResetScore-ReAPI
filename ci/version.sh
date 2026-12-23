#!/usr/bin/env bash
# Prints PLUGIN_VERSION from the source
set -euo pipefail
cd "$(dirname "$0")/.."
version=$(sed -nE 's/^new const PLUGIN_VERSION\[\] = "([^"]+)";.*/\1/p' addons/amxmodx/scripting/*.sma)
[[ $version =~ ^[0-9]+\.[0-9]+\.[0-9]+(\+[0-9a-f]{7})?$ ]] || { echo "Expected one PLUGIN_VERSION like 1.2.3, got: '$version'" >&2; exit 1; }
echo "$version"
