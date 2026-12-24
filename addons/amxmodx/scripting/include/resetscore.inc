// API of ResetScore, available since version 1.2.0
// https://slot32-amxx.github.io/resetscore/
//
// Copyright (c) 2026 Roman Kelesidis (belomaxorka)
// MIT License: https://github.com/slot32-amxx/resetscore/blob/main/LICENSE

#if defined _resetscore_included
	#endinput
#endif
#define _resetscore_included

/** Library name for LibraryExists(). */
#define RS_LIBRARY "resetscore"

/**
 * Called before the score of a player is reset.
 * Do not call rs_reset_player() for the same player from here.
 *
 * @param id            Player whose score is about to be reset
 * @param iAdmin        Player who does it for them. 0 if they do it themselves, if a plugin asked for it
 *                      or if amx_resetscore was used in the console of the server
 *
 * @return              PLUGIN_CONTINUE to allow, PLUGIN_HANDLED to cancel the reset
 */
forward rs_reset_pre(const id, const iAdmin);

/**
 * Called after the score has been reset. Not called for a cancelled reset.
 *
 * @param id            Player whose score has been reset
 * @param iAdmin        Player who did it for them. 0 if they did it themselves, if a plugin asked for it
 *                      or if amx_resetscore was used in the console of the server
 * @param iFrags        Frags before the reset, may be negative
 * @param iDeaths       Deaths before the reset
 */
forward rs_reset_post(const id, const iAdmin, const iFrags, const iDeaths);

/**
 * Resets the frags and deaths of a player. Ignores the cooldown and prints nothing.
 *
 * While ResetScore is paused the call is an error, and AMX Mod X pauses the plugin that has made it.
 *
 * @param id            Player index
 * @param iAdmin        Player who does it, 0 for none. Passed to the forwards as it is, without a check
 *
 * @return              True if the score was reset, false if it was already zero or a plugin cancelled the reset
 * @error               The player is not connected
 */
native bool:rs_reset_player(const id, const iAdmin = 0);
