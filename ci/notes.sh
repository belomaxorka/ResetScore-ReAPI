#!/usr/bin/env bash
# Prints the section of one version from CHANGELOG.md, the text of the release
set -euo pipefail
cd "$(dirname "$0")/.."
version=${1:?Usage: notes.sh 1.2.3}
notes=$(awk -v v="$version" '/^## /{ found = ($2 == v); next } found' CHANGELOG.md | sed -e '/./,$!d')
[ -n "$notes" ] || { echo "CHANGELOG.md has no section for $version" >&2; exit 1; }
echo "$notes"
