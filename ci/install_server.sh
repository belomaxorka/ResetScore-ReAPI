#!/usr/bin/env bash
# Installs the original game server into .server/ with SteamCMD
set -euo pipefail
cd "$(dirname "$0")/.."
[ -f .server/cstrike/maps/de_dust2.bsp ] && { echo "Already installed"; exit 0; }

steamcmd=$(mktemp -d)
curl -fsSL --retry 3 https://steamcdn-a.akamaihd.net/client/installer/steamcmd_linux.tar.gz | tar xz -C "$steamcmd"

# App 90 is known to need several attempts to install completely
for attempt in 1 2 3 4 5 6; do
	echo "Attempt $attempt"
	timeout 300 "$steamcmd/steamcmd.sh" +force_install_dir "$PWD/.server" +login anonymous \
		+app_set_config 90 mod cstrike +app_update 90 -beta steam_legacy validate +quit | tail -n 5 || true
	if [ -f .server/cstrike/maps/de_dust2.bsp ] && [ -f .server/libsteam_api.so ]; then
		# The server does not start without the Steam client library
		cp "$steamcmd/linux32/steamclient.so" .server/steamclient.so
		exit 0
	fi
done
echo "Failed to install the server" >&2
exit 1
