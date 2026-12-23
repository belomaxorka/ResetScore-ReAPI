#!/usr/bin/env bash
# Compiles the plugins into build/plugins and the tests into build/tests
set -euo pipefail
cd "$(dirname "$0")/.."
root=$PWD
scripting=$root/.deps/amxx/addons/amxmodx/scripting

compile() { # source, output directory
	local out log
	out=$2/$(basename "$1" .sma).amxx
	mkdir -p "$2"
	# The compiler looks for its library in the current directory
	log=$(cd "$scripting" && ./amxxpc "$1" "-i$scripting/include" "-i$root/.deps/reapi/addons/amxmodx/scripting/include" "-o$out" 2>&1) || true
	echo "$log"
	if [ ! -s "$out" ] || grep -qE ' : (warning|error|fatal error) ' <<< "$log"; then
		echo "Failed to compile $1 without warnings" >&2
		exit 1
	fi
}

rm -rf build
chmod +x "$scripting/amxxpc"
for source in "$root"/addons/amxmodx/scripting/*.sma; do compile "$source" "$root/build/plugins"; done
for source in "$root"/tests/*.sma; do compile "$source" "$root/build/tests"; done
