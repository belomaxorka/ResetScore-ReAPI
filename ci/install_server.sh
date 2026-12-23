#!/usr/bin/env bash
# Installs the original game server into .server/ with SteamCMD
set -euo pipefail
cd "$(dirname "$0")/.."

steam=https://steamcdn-a.akamaihd.net/client/installer
case "${PLATFORM:=linux}" in
	linux) archive=steamcmd_linux.tar.gz steamcmd=steamcmd.sh library=libsteam_api.so ;;
	windows) archive=steamcmd.zip steamcmd=steamcmd.exe library=steam_api.dll ;;
esac
installed() { [ -f .server/cstrike/maps/de_dust2.bsp ] && [ -f ".server/$library" ]; }
installed && { echo "Already installed"; exit 0; }

tools=$(mktemp -d)
curl -fsSL --retry 3 --max-time 120 -o "$tools/$archive" "$steam/$archive"
case "$archive" in
	*.zip) python -m zipfile -e "$tools/$archive" "$tools"; target=$(cygpath -w "$PWD/.server") ;;
	*) tar xzf "$tools/$archive" -C "$tools"; target=$PWD/.server ;;
esac

# App 90 is known to need several attempts to install completely
for attempt in 1 2 3 4 5 6; do
	echo "Attempt $attempt"
	timeout 300 "$tools/$steamcmd" +force_install_dir "$target" +login anonymous \
		+app_set_config 90 mod cstrike +app_update 90 -beta steam_legacy validate +quit | tail -n 5 || true
	if installed; then
		ls .server/*.dll 2> /dev/null || true
		# The Linux server does not start without the Steam client library
		[ "$PLATFORM" = windows ] || cp "$tools/linux32/steamclient.so" .server/steamclient.so
		exit 0
	fi
done
echo "Failed to install the server" >&2
exit 1
