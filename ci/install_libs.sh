#!/usr/bin/env bash
# Installs the 32-bit libraries for the compiler and the server on Ubuntu
set -euo pipefail

# The package servers sometimes stop answering in the middle of a download, a new attempt usually helps
for attempt in 1 2 3 4; do
	echo "Attempt $attempt"
	if sudo dpkg --add-architecture i386 &&
		sudo timeout -k 5 60 apt-get update -q &&
		sudo timeout -k 5 60 apt-get install -qy lib32gcc-s1 lib32stdc++6 zlib1g:i386; then
		exit 0
	fi
	sudo dpkg --configure -a
done
echo "Failed to install the libraries" >&2
exit 1
