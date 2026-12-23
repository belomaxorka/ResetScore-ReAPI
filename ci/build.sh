#!/usr/bin/env bash
# Compiles the plugin into build/plugins and the test plugins into build/tests. A library has no plugin
set -euo pipefail
shopt -s nullglob
cd "$(dirname "$0")/.."
root=$PWD
scripting=$root/.deps/amxx/addons/amxmodx/scripting
[ ! -f ci/plugin.sh ] || source ci/plugin.sh

compile() { # source, output file, more options of the compiler...
	local source=$1 out=$2 log includes=("-i$root/addons/amxmodx/scripting/include")
	shift 2
	for directory in "$root"/.deps/*/addons/amxmodx/scripting/include; do includes+=("-i$directory"); done
	mkdir -p "$(dirname "$out")"
	# The compiler looks for its library in the current directory
	log=$(cd "$scripting" && ./amxxpc "$source" "${includes[@]}" "-o$out" "$@" 2>&1) || true
	echo "$log"
	if [ ! -s "$out" ] || grep -qE ' : (warning|error|fatal error) ' <<< "$log"; then
		echo "Failed to compile $source without warnings" >&2
		exit 1
	fi
}

rm -rf build/plugins build/tests && mkdir -p build/plugins build/tests
chmod +x "$scripting/amxxpc"
for source in "$root"/addons/amxmodx/scripting/*.sma; do
	compile "$source" "$root/build/plugins/$(basename "$source" .sma).amxx"
done
if declare -F compile_tests > /dev/null; then
	compile_tests
else
	for source in "$root"/tests/*.sma; do compile "$source" "$root/build/tests/$(basename "$source" .sma).amxx"; done
fi
