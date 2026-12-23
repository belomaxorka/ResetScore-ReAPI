#!/usr/bin/env bash
# Downloads the tools into .deps/ and checks them against the known checksums
set -euo pipefail
cd "$(dirname "$0")/.."
source ci/versions.sh

fetch() { # name url sha256
	local file=".deps/$1.pkg"
	curl -fsSL --retry 3 --max-time 120 -o "$file" "$2"
	echo "$3  $file" | sha256sum -c - || { sha256sum "$file"; exit 1; }
	mkdir -p ".deps/$1"
	case "$2" in
		*.zip) unzip -q "$file" -d ".deps/$1" ;;
		*) tar xzf "$file" -C ".deps/$1" ;;
	esac
}

rm -rf .deps && mkdir .deps
fetch amxx $AMXX_PKG
fetch reapi $REAPI_PKG
fetch rehlds $REHLDS_PKG
fetch regamedll $REGAMEDLL_PKG
fetch metamod $METAMOD_PKG
