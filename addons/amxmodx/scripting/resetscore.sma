// ResetScore: players reset their own score
// https://slot32-amxx.github.io/resetscore/
//
// Copyright (c) 2024 Roman Kelesidis (belomaxorka)
// MIT License: https://github.com/slot32-amxx/resetscore/blob/main/LICENSE

#include <amxmodx>
#include <reapi>
#include <slot32>
#include <resetscore>

#pragma semicolon 1

#if S32_VERSION < 10000
	#error This plugin needs slot32.inc 1.0.0 or newer
#endif

new const PLUGIN_NAME[] = "ResetScore";
new const PLUGIN_VERSION[] = "1.1.0";
new const PLUGIN_AUTHOR[] = "belomaxorka";

new const SOUND_RESET[] = "buttons/blip1.wav";

new g_iMsgScoreInfo;
new g_iForwardPre;
new g_iForwardPost;
new Float:g_flNextReset[MAX_PLAYERS + 1];

new Float:g_flCooldown;
new bool:g_bHideChat;

public plugin_natives()
{
	register_library(RS_LIBRARY);
	register_native("rs_reset_player", "NativeResetPlayer");
}

public plugin_init()
{
	register_plugin(PLUGIN_NAME, PLUGIN_VERSION, PLUGIN_AUTHOR);
	register_dictionary("resetscore.txt");

	register_clcmd("resetscore", "CmdConsole");
	register_clcmd("rs", "CmdConsole");
	register_clcmd("say /rs", "CmdChat");
	register_clcmd("say_team /rs", "CmdChat");

	s32_init("rs_tag", "ResetScore");
	bind_pcvar_float(create_cvar("rs_cooldown", "3.0", _, "Delay in seconds between two resets by the same player, 0 to disable", true, 0.0), g_flCooldown);
	bind_pcvar_num(create_cvar("rs_hide_chat", "0", _, "Hide the /rs command from the chat", true, 0.0, true, 1.0), g_bHideChat);
	AutoExecConfig(true, "resetscore");

	g_iMsgScoreInfo = get_user_msgid("ScoreInfo");
	g_iForwardPre = CreateMultiForward("rs_reset_pre", ET_STOP, FP_CELL, FP_CELL);
	g_iForwardPost = CreateMultiForward("rs_reset_post", ET_IGNORE, FP_CELL, FP_CELL, FP_CELL, FP_CELL);
}

public client_putinserver(id)
{
	// The slot may have belonged to another player
	g_flNextReset[id] = 0.0;
}

// The game does not know these commands: without PLUGIN_HANDLED it answers "Unknown command"
public CmdConsole(const id)
{
	ResetOwnScore(id);
	return PLUGIN_HANDLED;
}

public CmdChat(const id)
{
	ResetOwnScore(id);

	// HANDLED_MAIN hides the message, but lets other plugins see it
	return g_bHideChat ? PLUGIN_HANDLED_MAIN : PLUGIN_CONTINUE;
}

public bool:NativeResetPlayer(const iPlugin, const iParams)
{
	enum { ArgPlayer = 1, ArgAdmin };

	new id = get_param(ArgPlayer);

	if (!is_user_connected(id))
	{
		log_error(AMX_ERR_NATIVE, "Player %d is not connected", id);
		return false;
	}

	return ResetScore(id, get_param(ArgAdmin));
}

ResetOwnScore(const id)
{
	if (!is_user_connected(id))
	{
		return;
	}

	new Float:flTimeLeft = g_flNextReset[id] - get_gametime();

	if (flTimeLeft > 0.0)
	{
		s32_print(id, "%l", "RS_COOLDOWN", floatround(flTimeLeft, floatround_ceil));
		return;
	}

	if (!HasScore(id))
	{
		s32_print(id, "%l", "RS_NOTHING");
		return;
	}

	// The plugin that cancels the reset explains the reason to the player itself
	if (!ResetScore(id, 0))
	{
		return;
	}

	g_flNextReset[id] = get_gametime() + g_flCooldown;

	s32_print(id, "%l", "RS_SUCCESS");
	client_cmd(id, "spk %s", SOUND_RESET);
}

bool:ResetScore(const id, const iAdmin)
{
	if (!HasScore(id))
	{
		return false;
	}

	new iResult;
	ExecuteForward(g_iForwardPre, iResult, id, iAdmin);

	if (iResult >= PLUGIN_HANDLED)
	{
		return false;
	}

	new iFrags = floatround(Float:get_entvar(id, var_frags));
	new iDeaths = get_member(id, m_iDeaths);

	set_entvar(id, var_frags, 0.0);
	set_member(id, m_iDeaths, 0);
	UpdateScoreboard(id);

	ExecuteForward(g_iForwardPost, iResult, id, iAdmin, iFrags, iDeaths);
	return true;
}

bool:HasScore(const id)
{
	return Float:get_entvar(id, var_frags) != 0.0 || get_member(id, m_iDeaths) != 0;
}

UpdateScoreboard(const id)
{
	message_begin(MSG_ALL, g_iMsgScoreInfo);
	write_byte(id);
	write_short(0); // frags
	write_short(0); // deaths
	write_short(0); // class, unused in Counter-Strike
	write_short(get_member(id, m_iTeam));
	message_end();
}
