// Copyright (c) 2026 Roman Kelesidis (belomaxorka)
// Released under the MIT License
//
// Example for developers: a plugin that uses ResetScore if it is installed and works without it too.
// "opt_reset <userid>" in the server console resets the score of a player.

#include <amxmodx>
#include <resetscore>

#pragma semicolon 1

new bool:g_bResetScore;

public plugin_natives()
{
	set_native_filter("NativeFilter");
}

// Lets the plugin load when the natives of ResetScore do not exist.
// Only these natives: a missing native of any other plugin has to stay an error
public NativeFilter(const szNative[], const iNative, const iTrap)
{
	// iTrap is 0 while the plugin is loading and 1 when a missing native is called
	return (!iTrap && equal(szNative, "rs_", 3)) ? PLUGIN_HANDLED : PLUGIN_CONTINUE;
}

public plugin_init()
{
	register_plugin("ResetScore API Example", "1.0.0", "belomaxorka");
	register_srvcmd("opt_reset", "CmdReset");
}

// All plugins have registered their libraries by now, so the order in plugins.ini does not matter
public plugin_cfg()
{
	g_bResetScore = bool:LibraryExists(RS_LIBRARY, LibType_Library);
	server_print("[Example] ResetScore: %s", g_bResetScore ? "found" : "not found");
}

public CmdReset()
{
	if (!g_bResetScore)
	{
		server_print("[Example] ResetScore is not installed");
		return PLUGIN_HANDLED;
	}

	new id = find_player("k", read_argv_int(1));

	if (id)
	{
		server_print("[Example] %s", rs_reset_player(id) ? "Done" : "Nothing to reset or cancelled");
	}

	return PLUGIN_HANDLED;
}

public rs_reset_post(const id, const iAdmin, const iFrags, const iDeaths)
{
	server_print("[Example] %n lost %d frags and %d deaths", id, iFrags, iDeaths);
}
