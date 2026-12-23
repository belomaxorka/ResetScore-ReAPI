// ResetScore: players reset their own score
// https://slot32-amxx.github.io/resetscore/
//
// Copyright (c) 2024 Roman Kelesidis (belomaxorka)
// MIT License: https://github.com/slot32-amxx/resetscore/blob/main/LICENSE

#include <amxmodx>
#include <amxmisc>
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

enum
{
	Place_Chat,
	Place_Center,
	Place_Hud
};

// A director message cannot be removed or replaced, so these two never share a line
enum
{
	Line_Success,
	Line_Refusal,
	Line_Count
};

new const HUD_COLOR[] = { 80, 180, 255 };
new const Float:HUD_Y[Line_Count] = { 0.28, 0.32 };
const Float:HUD_FADE_IN = 0.4;
const Float:HUD_HOLD = 2.0;
const Float:HUD_FADE_OUT = 0.6;

new g_iMsgScoreInfo;
new g_iForwardPre;
new g_iForwardPost;
new Float:g_flNextReset[MAX_PLAYERS + 1];
new Float:g_flHudEnd[MAX_PLAYERS + 1][Line_Count];

new Float:g_flCooldown;
new bool:g_bHideChat;
new bool:g_bSound;
new g_iPlace;
new g_szAccess[32];

public plugin_natives()
{
	register_library(RS_LIBRARY);
	register_native("rs_reset_player", "NativeResetPlayer");
}

public plugin_init()
{
	register_plugin(PLUGIN_NAME, PLUGIN_VERSION, PLUGIN_AUTHOR);
	register_dictionary("common.txt");
	register_dictionary("resetscore.txt");

	register_clcmd("resetscore", "CmdConsole");
	register_clcmd("rs", "CmdConsole");
	register_clcmd("say /rs", "CmdChat");
	register_clcmd("say_team /rs", "CmdChat");
	register_concmd("amx_resetscore", "CmdAdmin", ADMIN_SLAY, "<name or #userid> - resets the score of a player");

	s32_init("rs_tag", "ResetScore");
	bind_pcvar_float(create_cvar("rs_cooldown", "3.0", _, "Delay in seconds between two resets by the same player, 0 to disable", true, 0.0), g_flCooldown);
	bind_pcvar_num(create_cvar("rs_hide_chat", "0", _, "Hide the /rs command from the chat", true, 0.0, true, 1.0), g_bHideChat);
	bind_pcvar_string(create_cvar("rs_access", "", _, "Flags from users.ini that allow to reset the own score, any of them is enough. Empty for everyone"), g_szAccess, charsmax(g_szAccess));
	bind_pcvar_num(create_cvar("rs_sound", "1", _, "Play a sound after a reset", true, 0.0, true, 1.0), g_bSound);
	bind_pcvar_num(create_cvar("rs_message_place", "0", _, "Where the player sees the messages: 0 - chat, 1 - center of the screen, 2 - smooth blue text on the screen", true, 0.0, true, 2.0), g_iPlace);
	AutoExecConfig(true, "resetscore");

	g_iMsgScoreInfo = get_user_msgid("ScoreInfo");
	g_iForwardPre = CreateMultiForward("rs_reset_pre", ET_STOP, FP_CELL, FP_CELL);
	g_iForwardPost = CreateMultiForward("rs_reset_post", ET_IGNORE, FP_CELL, FP_CELL, FP_CELL, FP_CELL);
}

public client_putinserver(id)
{
	// The slot may have belonged to another player
	g_flNextReset[id] = 0.0;
	arrayset(g_flHudEnd[id], 0.0, Line_Count);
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

public CmdAdmin(const id, const iLevel, const iCommand)
{
	if (!cmd_access(id, iLevel, iCommand, 2))
	{
		return PLUGIN_HANDLED;
	}

	new szTarget[MAX_NAME_LENGTH];
	read_argv(1, szTarget, charsmax(szTarget));

	new iTarget = cmd_target(id, szTarget, CMDTARGET_OBEY_IMMUNITY | CMDTARGET_ALLOW_SELF);

	if (!iTarget)
	{
		return PLUGIN_HANDLED;
	}

	new szName[MAX_NAME_LENGTH];
	get_user_name(iTarget, szName, charsmax(szName));

	if (!HasScore(iTarget))
	{
		console_print(id, "%L", id, "RS_ADMIN_NOTHING", szName);
		return PLUGIN_HANDLED;
	}

	new iFrags = floatround(Float:get_entvar(iTarget, var_frags));
	new iDeaths = get_member(iTarget, m_iDeaths);

	if (!ResetScore(iTarget, id))
	{
		console_print(id, "%L", id, "RS_ADMIN_CANCELLED", szName);
		return PLUGIN_HANDLED;
	}

	new szAdmin[MAX_NAME_LENGTH];
	get_user_name(id, szAdmin, charsmax(szAdmin));

	log_amx("^"%N^" reset the score of ^"%N^" (frags %d, deaths %d)", id, iTarget, iFrags, iDeaths);
	show_activity_key("RS_ADMIN_RESET_1", "RS_ADMIN_RESET_2", szAdmin, szName);
	console_print(id, "%L", id, "RS_ADMIN_DONE", szName);

	return PLUGIN_HANDLED;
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

	if (!HasAccess(id))
	{
		PrintMessage(id, "NO_ACC_COM");
		return;
	}

	new Float:flTimeLeft = g_flNextReset[id] - get_gametime();

	if (flTimeLeft > 0.0)
	{
		PrintMessage(id, "RS_COOLDOWN", floatround(flTimeLeft, floatround_ceil));
		return;
	}

	if (!HasScore(id))
	{
		PrintMessage(id, "RS_NOTHING");
		return;
	}

	// The plugin that cancels the reset explains the reason to the player itself
	if (!ResetScore(id, 0))
	{
		return;
	}

	g_flNextReset[id] = get_gametime() + g_flCooldown;

	PrintMessage(id, "RS_SUCCESS", .iLine = Line_Success);

	if (g_bSound)
	{
		client_cmd(id, "spk %s", SOUND_RESET);
	}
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

PrintMessage(const id, const szKey[], const iSeconds = 0, const iLine = Line_Refusal)
{
	switch (g_iPlace)
	{
		case Place_Chat: s32_print(id, "%l", szKey, iSeconds);
		case Place_Center: client_print(id, print_center, "%L", id, szKey, iSeconds);
		case Place_Hud: ShowHudMessage(id, szKey, iSeconds, iLine);
	}
}

ShowHudMessage(const id, const szKey[], const iSeconds, const iLine)
{
	new Float:flTime = get_gametime();

	// The previous message is still there, a new one would be drawn over it
	if (flTime < g_flHudEnd[id][iLine])
	{
		return;
	}

	g_flHudEnd[id][iLine] = flTime + HUD_FADE_IN + HUD_HOLD + HUD_FADE_OUT;

	set_dhudmessage(HUD_COLOR[0], HUD_COLOR[1], HUD_COLOR[2], -1.0, HUD_Y[iLine], 0, 0.0, HUD_HOLD, HUD_FADE_IN, HUD_FADE_OUT);
	show_dhudmessage(id, "%L", id, szKey, iSeconds);
}

bool:HasAccess(const id)
{
	// read_flags() would take "0" for a real flag
	if (!g_szAccess[0] || g_szAccess[0] == '0')
	{
		return true;
	}

	return (get_user_flags(id) & read_flags(g_szAccess)) != 0;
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
