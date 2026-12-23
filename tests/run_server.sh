#!/usr/bin/env bash
# Runs the compiled plugin and the test plugin on a real server
set -euo pipefail
cd "$(dirname "$0")/.."
run=$PWD/build/server
game=$run/cstrike
amxx=$game/addons/amxmodx

rm -rf "$run" && cp -r .server "$run"
cp -r .deps/rehlds/bin/linux32/. "$run/"
cp -r .deps/regamedll/bin/linux32/. "$run/"
mkdir -p "$game/addons"
cp -r .deps/metamod/addons/. .deps/amxx/addons/. .deps/reapi/addons/. "$game/addons/"
cp -r addons/. "$game/addons/"
cp build/plugins/*.amxx build/tests/*.amxx "$amxx/plugins/"

sed -i 's#^gamedll_linux.*#gamedll_linux "addons/metamod/metamod_i386.so"#' "$game/liblist.gam"
echo 'linux addons/amxmodx/dlls/amxmodx_mm_i386.so' > "$game/addons/metamod/plugins.ini"
printf 'fakemeta\nreapi\n' > "$amxx/configs/modules.ini"
(cd build && ls plugins/*.amxx tests/*.amxx) | xargs -n 1 basename | sed 's/$/ debug/' > "$amxx/configs/plugins.ini"
chmod +x "$run/hlds_linux"

# The server looks for the Steam client library in the home directory
mkdir -p build/home/.steam/sdk32
cp .server/steamclient.so build/home/.steam/sdk32/

(cd "$run" && HOME=$run/../home LD_LIBRARY_PATH=. timeout 60 ./hlds_linux -game cstrike -insecure -nomaster +ip 127.0.0.1 +sv_lan 1 +maxplayers 16 +map de_dust2) \
	> build/server.log 2>&1 < /dev/null || true

failed=0
if errors=$(cat "$amxx"/logs/error_*.log 2> /dev/null); then
	echo "$errors"
	failed=1
fi
cat "$game/test_results.txt" || true
grep -q '^FAIL' "$game/test_results.txt" && failed=1
grep -q '^DONE$' "$game/test_results.txt" || { echo "The tests did not finish, end of the server log:"; tail -n 60 build/server.log; failed=1; }
exit $failed
