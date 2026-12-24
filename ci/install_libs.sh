#!/usr/bin/env bash
# Installs the 32-bit libraries for the compiler and the server on Ubuntu
set -euo pipefail

libraries=/usr/lib32
has_libraries() { [ -e $libraries/libc.so.6 ] && [ -e $libraries/libstdc++.so.6 ] && [ -e $libraries/libgcc_s.so.1 ]; }

install() {
	sudo dpkg --add-architecture i386 && sudo timeout -k 5 60 apt-get update -q || return 1
	if ! has_libraries; then
		sudo timeout -k 5 300 apt-get install -qy lib32gcc-s1 lib32stdc++6 zlib1g:i386
		return
	fi
	# GitHub has everything but zlib. Installing it the usual way would also upgrade the C library and all compilers, 100 MB
	local directory
	directory=$(mktemp -d)
	(cd "$directory" && timeout -k 5 60 apt-get download -q zlib1g:i386 && dpkg-deb -x zlib1g_*.deb .) &&
		sudo cp -P "$directory"/usr/lib/i386-linux-gnu/libz.so.1* $libraries/ && sudo ldconfig
}

# The package servers sometimes stop answering in the middle of a download, a new attempt usually helps
for attempt in 1 2 3 4; do
	echo "Attempt $attempt"
	install && exit 0
	sudo dpkg --configure -a
done
echo "Failed to install the libraries" >&2
exit 1
