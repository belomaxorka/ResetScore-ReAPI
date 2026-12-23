# Tool versions, as "url sha256"
AMXX_DROP=https://www.amxmodx.org/amxxdrop
case "${PLATFORM:=linux} ${AMXX:=1.9}" in
	"linux 1.9") AMXX_PKG="$AMXX_DROP/1.9/amxmodx-1.9.0-git5294-base-linux.tar.gz b9467a63aa92fc22330c06817d9059c4462abc3ecb50d39538dda21c8f27bd58" ;;
	"linux 1.10") AMXX_PKG="$AMXX_DROP/1.10/amxmodx-1.10.0-git5491-base-linux.tar.gz 7f99cd07651eeaed15280ea99948b06798157ea96a4be3698919666f59a6c392" ;;
	"windows 1.9") AMXX_PKG="$AMXX_DROP/1.9/amxmodx-1.9.0-git5294-base-windows.zip 71b085eb46279aacb0edbe752083f5b4c97629cf1d635fb0b7afd51e5de444d2" ;;
	"windows 1.10") AMXX_PKG="$AMXX_DROP/1.10/amxmodx-1.10.0-git5491-base-windows.zip 31187b0cfd06ef8b6a39a68fd3bfb0212d4806003d378e315ec41b3ebfe43947" ;;
	*) echo "Unknown platform or AMX Mod X version: $PLATFORM $AMXX" >&2; exit 1 ;;
esac

GH=https://github.com/rehlds
REAPI_PKG="$GH/ReAPI/releases/download/5.29.0.358/reapi-bin-5.29.0.358.zip f33a7435540bea8706db3fa948e51a85b511f5b18c383b97402a204dc5419195"
REHLDS_PKG="$GH/ReHLDS/releases/download/3.15.0.896/rehlds-bin-3.15.0.896.zip 997baeb7ef3842dab3e034d82dc651ebfe560c23b158adce660a6b97976b4e2b"
REGAMEDLL_PKG="$GH/ReGameDLL_CS/releases/download/5.30.0.814/regamedll-bin-5.30.0.814.zip 457f5c96a4d10280fcad47f106cbd5be86363a47df1ccab91c514e9d1bc6fd18"
METAMOD_PKG="$GH/Metamod-R/releases/download/1.3.0.149/metamod-bin-1.3.0.149.zip ede7f59c4e0220afe8c02aa348a130cce527f87d36ffdb674e37a501ce57be94"
SLOT32_PKG="https://github.com/slot32-amxx/slot32-inc/releases/download/v1.0.0/slot32-1.0.0.zip 72aa29a0bae590071b7340463357aa5c988b997a4ff121eae2f395c4231e878c"
