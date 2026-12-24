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

#if S32_VERSION < 10200
	#error This plugin needs slot32.inc 1.2.0 or newer
#endif

new const PLUGIN_NAME[] = "ResetScore";
new const PLUGIN_VERSION[] = "1.2.0";
new const PLUGIN_AUTHOR[] = "belomaxorka";

new const SOUND_RESET[] = "buttons/blip1.wav";

new g_iMsgScoreInfo;
new g_iForwardPre;
new g_iForwardPost;
new Float:g_flNextReset[MAX_PLAYERS + 1];
new bool:g_bHadScore[MAX_PLAYERS + 1];

new Float:g_flCooldown;
new bool:g_bHideChat;
new bool:g_bSound;
new bool:g_bAnnounce;
new bool:g_bAutoReset;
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
	bind_pcvar_num(create_cvar("rs_announce", "0", _, "Tell the other players in the chat who has reset the own score", true, 0.0, true, 1.0), g_bAnnounce);
	bind_pcvar_num(create_cvar("rs_auto_reset", "1", _, "Reset the score by itself when a player with the score 0:0 dies, 0 to turn it off", true, 0.0, true, 1.0), g_bAutoReset);
	AutoExecConfig(true, "resetscore");

	RegisterHookChain(RG_CSGameRules_PlayerKilled, "OnPlayerKilledPre", false);
	RegisterHookChain(RG_CSGameRules_PlayerKilled, "OnPlayerKilledPost", true);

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

public OnPlayerKilledPre(const id, const iKiller)
{
	// The game takes a frag for a suicide, so the score after the death does not tell what it was
	g_bHadScore[id] = HasScore(id);
}

// The game has counted the death and sent the scoreboard by now
public OnPlayerKilledPost(const id, const iKiller)
{
	if (g_bHadScore[id])
	{
		return;
	}

	if (id == iKiller)
	{
		// Some changes of the team are a suicide too, and the game gives the lost frag back after this call.
		// A reset right here would leave the player with a frag for nothing
		RequestFrame("OnFrameAfterSuicide", get_user_userid(id));
		return;
	}

	ResetAfterDeath(id);
}

public OnFrameAfterSuicide(const iUserId)
{
	new id = find_player("k", iUserId);

	// A positive score means a kill in the same frame, for example with a grenade thrown before
	if (id && Float:get_entvar(id, var_frags) <= 0.0)
	{
		ResetAfterDeath(id);
	}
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

	if (!s32_has_access(id, g_szAccess))
	{
		s32_print(id, "%l", "NO_ACC_COM");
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
	PlayResetSound(id);

	if (g_bAnnounce)
	{
		AnnounceReset(id);
	}
}

// Nobody has asked for this reset: a refusal is silent, the others are not told and the cooldown is left alone
ResetAfterDeath(const id)
{
	if (!g_bAutoReset || !s32_has_access(id, g_szAccess) || !ResetScore(id, 0))
	{
		return;
	}

	s32_print(id, "%l", "RS_AUTO");
	PlayResetSound(id);
}

PlayResetSound(const id)
{
	if (g_bSound)
	{
		client_cmd(id, "spk %s", SOUND_RESET);
	}
}

AnnounceReset(const id)
{
	new szName[MAX_NAME_LENGTH];
	get_user_name(id, szName, charsmax(szName));

	for (new iPlayer = 1; iPlayer <= MaxClients; iPlayer++)
	{
		// The player has already got RS_SUCCESS
		if (iPlayer != id && is_user_connected(iPlayer))
		{
			s32_print(iPlayer, "%l", "RS_ANNOUNCE", szName);
		}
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
