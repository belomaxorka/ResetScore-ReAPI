# What is special about this plugin. All the other files in ci/ come from the standards and are the same everywhere.

# The tests go through several maps
TEST_TIME=180

# tests/resetscore_settings.sma contains the source of the plugin
compile_tests() {
	for source in "$root"/tests/*.sma; do compile "$source" "$root/build/tests/$(basename "$source" .sma).amxx" "-i$root/addons/amxmodx/scripting"; done
}
