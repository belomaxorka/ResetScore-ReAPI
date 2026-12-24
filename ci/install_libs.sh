#!/usr/bin/env bash
# Installs the 32-bit libraries for the compiler and the server on Ubuntu
set -euo pipefail

libraries=/usr/lib32
has_libraries() { [ -e $libraries/libc.so.6 ] && [ -e $libraries/libstdc++.so.6 ] && [ -e $libraries/libgcc_s.so.1 ]; }

# The machines of GitHub have everything but zlib. It is taken without apt-get, which would first download
# 18 MB of package lists: the package servers are sometimes so slow that this never ends
zlib=zlib1g_1.3.dfsg-3.1ubuntu2_i386.deb
zlib_sha256=96bfd120cff8a4811154b80a177723d914dda190f295b857a931e924c978edc4
zlib_sources=(
	http://azure.archive.ubuntu.com/ubuntu/pool/main/z/zlib
	http://archive.ubuntu.com/ubuntu/pool/main/z/zlib
	https://launchpad.net/ubuntu/+archive/primary/+files
)

install_zlib() {
	local directory source
	directory=$(mktemp -d)
	for source in "${zlib_sources[@]}"; do
		if curl -fsSL --retry 2 --max-time 30 -o "$directory/zlib.deb" "$source/$zlib" &&
			echo "$zlib_sha256  $directory/zlib.deb" | sha256sum -c - &&
			dpkg-deb -x "$directory/zlib.deb" "$directory" &&
			sudo cp -P "$directory"/usr/lib/i386-linux-gnu/libz.so.1* $libraries/ && sudo ldconfig; then
			return 0
		fi
		echo "No zlib from $source"
	done
	return 1
}

if has_libraries; then
	install_zlib && exit 0
else
	for attempt in 1 2 3; do
		echo "Attempt $attempt"
		sudo dpkg --add-architecture i386 && sudo timeout -k 5 300 apt-get update -q &&
			sudo timeout -k 5 300 apt-get install -qy lib32gcc-s1 lib32stdc++6 zlib1g:i386 && exit 0
		sudo dpkg --configure -a
	done
fi
echo "Failed to install the libraries" >&2
exit 1
