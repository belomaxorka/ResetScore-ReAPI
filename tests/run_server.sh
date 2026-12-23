#!/usr/bin/env bash
# Runs the compiled plugin and the test plugin on a real server
set -euo pipefail
cd "$(dirname "$0")/.."
run=$PWD/build/server
game=$run/cstrike
amxx=$game/addons/amxmodx

case "${PLATFORM:=linux}" in
	linux) bin=linux32 ;;
	windows) bin=win32 ;;
esac

rm -rf "$run" && mkdir -p build && cp -r .server "$run"
cp -r .deps/rehlds/bin/$bin/. .deps/regamedll/bin/$bin/. "$run/"
mkdir -p "$game/addons"
cp -r .deps/metamod/addons/. .deps/amxx/addons/. .deps/reapi/addons/. "$game/addons/"
cp -r addons/. "$game/addons/"
cp build/plugins/*.amxx build/tests/*.amxx "$amxx/plugins/"

sed -i -E 's#^gamedll_linux.*#gamedll_linux "addons/metamod/metamod_i386.so"#; s#^gamedll .*#gamedll "addons/metamod/metamod.dll"#' "$game/liblist.gam"
printf 'linux addons/amxmodx/dlls/amxmodx_mm_i386.so\nwin32 addons/amxmodx/dlls/amxmodx_mm.dll\n' > "$game/addons/metamod/plugins.ini"
printf 'fakemeta\nreapi\n' > "$amxx/configs/modules.ini"
(cd build && ls plugins/*.amxx tests/*.amxx) | xargs -n 1 basename | sed 's/$/ debug/' > "$amxx/configs/plugins.ini"

options=(-game cstrike -insecure -nomaster +ip 127.0.0.1 +sv_lan 1 +maxplayers 16 +map de_dust2)
if [ "$PLATFORM" = windows ]; then
	# Without the number of the game the server hangs where Steam is not installed
	echo 10 > "$run/steam_appid.txt"
	(cd "$run" && python ../../tests/run_windows.py 60 ../server.log '.\hlds.exe' -console -condebug "${options[@]}")
	# The console window writes its text here, not to the output
	cat "$run/qconsole.log" "$game/qconsole.log" >> build/server.log 2> /dev/null || true
else
	chmod +x "$run/hlds_linux"
	# The server looks for the Steam client library in the home directory
	mkdir -p build/home/.steam/sdk32
	cp .server/steamclient.so build/home/.steam/sdk32/
	(cd "$run" && HOME=$run/../home LD_LIBRARY_PATH=. timeout 60 ./hlds_linux "${options[@]}") > build/server.log 2>&1 < /dev/null || true
fi

failed=0
if errors=$(cat "$amxx"/logs/error_*.log 2> /dev/null); then
	echo "$errors"
	failed=1
fi
cat "$game/test_results.txt" || true
grep -q '^FAIL' "$game/test_results.txt" && failed=1
grep -q '^DONE$' "$game/test_results.txt" || { echo "The tests did not finish, end of the server log:"; tail -n 60 build/server.log; failed=1; }
exit $failed
