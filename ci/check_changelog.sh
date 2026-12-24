#!/usr/bin/env bash
# The current version needs a section in CHANGELOG.md. Only a plugin without releases may have nothing but Unreleased
set -euo pipefail
cd "$(dirname "$0")/.."
version=$(bash ci/version.sh)
if grep -qE '^## [0-9]' CHANGELOG.md; then
	bash ci/notes.sh "$version" > /dev/null
	echo "CHANGELOG.md describes $version"
else
	grep -q '^## Unreleased' CHANGELOG.md
	echo "Nothing is released yet"
fi
