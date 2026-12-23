#!/usr/bin/env bash
# Downloads the tools into .deps/ and checks them against the known checksums
set -euo pipefail
cd "$(dirname "$0")/.."
EXTRA_PACKAGES=()
source ci/versions.sh
[ ! -f ci/plugin.sh ] || source ci/plugin.sh

# Git Bash on the Windows runners has no unzip
extract_zip() { # archive, directory
	if command -v unzip > /dev/null; then unzip -q "$1" -d "$2"; else python -m zipfile -e "$1" "$2"; fi
}

fetch() { # name url sha256
	local file=".deps/$1.pkg"
	curl -fsSL --retry 3 --max-time 120 -o "$file" "$2"
	echo "$3  $file" | sha256sum -c - || { sha256sum "$file"; exit 1; }
	mkdir -p ".deps/$1"
	case "$2" in
		*.zip) extract_zip "$file" ".deps/$1" ;;
		*) tar xzf "$file" -C ".deps/$1" ;;
	esac
}

rm -rf .deps && mkdir .deps
fetch amxx $AMXX_PKG
fetch reapi $REAPI_PKG
fetch rehlds $REHLDS_PKG
fetch regamedll $REGAMEDLL_PKG
fetch metamod $METAMOD_PKG
# The repository of the include itself has it already
[ -f addons/amxmodx/scripting/include/slot32.inc ] || fetch slot32 $SLOT32_PKG
for package in "${EXTRA_PACKAGES[@]}"; do fetch $package; done
