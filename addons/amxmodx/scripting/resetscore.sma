// ResetScore: players reset their own score
// https://slot32-amxx.github.io/resetscore/
//
// Copyright (c) 2024 Roman Kelesidis (belomaxorka)
// MIT License: https://github.com/slot32-amxx/resetscore/blob/main/LICENSE

#include <amxmodx>
#include <reapi>
#include <slot32>

#pragma semicolon 1

#if S32_VERSION < 10000
	#error This plugin needs slot32.inc 1.0.0 or newer
#endif

new const PLUGIN_NAME[] = "ResetScore";
new const PLUGIN_VERSION[] = "1.1.0";
new const PLUGIN_AUTHOR[] = "belomaxorka";

new const SOUND_RESET[] = "buttons/blip1.wav";

new g_iMsgScoreInfo;
new Float:g_flNextReset[MAX_PLAYERS + 1];

new Float:g_flCooldown;
new bool:g_bHideChat;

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
}

public client_putinserver(id)
{
	// The slot may have belonged to another player
	g_flNextReset[id] = 0.0;
}

// The game does not know these commands: without PLUGIN_HANDLED it answers "Unknown command"
public CmdConsole(const id)
{
	ResetScore(id);
	return PLUGIN_HANDLED;
}

public CmdChat(const id)
{
	ResetScore(id);

	// HANDLED_MAIN hides the message, but lets other plugins see it
	return g_bHideChat ? PLUGIN_HANDLED_MAIN : PLUGIN_CONTINUE;
}

ResetScore(const id)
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

	set_entvar(id, var_frags, 0.0);
	set_member(id, m_iDeaths, 0);
	UpdateScoreboard(id);

	g_flNextReset[id] = get_gametime() + g_flCooldown;

	s32_print(id, "%l", "RS_SUCCESS");
	client_cmd(id, "spk %s", SOUND_RESET);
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
