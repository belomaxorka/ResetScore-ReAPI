// Runs the plugin's commands on behalf of bots and writes the results to test_results.txt
#include <amxmodx>
#include <fakemeta>
#include <reapi>

#pragma semicolon 1

new const RESULTS[] = "test_results.txt";
new const CONFIG[] = "addons/amxmodx/configs/plugins/resetscore.cfg";

new g_iBroadcasts, g_iTeamSent, g_iUnknown, g_iChat;
new g_iT, g_iCT;
new bool:g_bActive;

public plugin_init()
{
	register_plugin("Reset Score Test", "1.0.0", "belomaxorka");

	new szMap[32];
	get_mapname(szMap, charsmax(szMap));

	if (equal(szMap, "de_dust"))
	{
		// Before resetscore_modes.sma changes the settings
		set_task(1.0, "TestOldConfig");
		return;
	}

	g_bActive = bool:equal(szMap, "de_dust2");

	if (!g_bActive)
	{
		return;
	}

	delete_file(RESULTS);

	RegisterMessage(get_user_msgid("ScoreInfo"), "OnScoreInfo");
	RegisterHookChain(RG_SendSayMessage, "OnSay");
	register_message(get_user_msgid("TextMsg"), "OnTextMsg");
}

public OnConfigsExecuted()
{
	if (g_bActive)
	{
		set_task(2.0, "TestCommands");
	}
}

public OnScoreInfo(const iMsg, const iDest, const iEntity)
{
	g_iBroadcasts++;
	g_iTeamSent = GetMessageData(MsgArg, 5);
	return HC_CONTINUE;
}

public OnSay()
{
	g_iChat++;
}

public OnTextMsg()
{
	new szText[64];
	get_msg_arg_string(2, szText, charsmax(szText));
	if (equal(szText, "#Game_unknown_command"))
	{
		g_iUnknown++;
	}
}

public TestCommands()
{
	Check(bool:file_exists(CONFIG), "config is created");
	Check(get_cvar_float("rs_cooldown") == 3.0, "default cooldown is 3 seconds");

	new szTag[32], szAccess[32];
	get_cvar_string("rs_access", szAccess, charsmax(szAccess));
	Check(!szAccess[0], "everyone has access by default (%s)", szAccess);
	get_cvar_string("rs_tag", szTag, charsmax(szTag));
	Check(bool:equal(szTag, "ResetScore"), "default tag is ResetScore (%s)", szTag);

	set_cvar_float("rs_cooldown", 0.0);
	g_iT = CreateBot("Terrorist", TEAM_TERRORIST);
	g_iCT = CreateBot("CounterTerrorist", TEAM_CT);

	TestReset(g_iT, 7, 5, "rs", "", "T: rs");
	TestReset(g_iCT, 9, 2, "resetscore", "", "CT: resetscore");
	TestReset(g_iCT, -3, 0, "say", "/rs", "negative score: say /rs");
	Check(g_iChat == 1, "say /rs is visible in the chat");
	TestReset(g_iCT, 0, 4, "say_team", "/rs", "deaths only: say_team /rs");
	TestReset(CreateBot("Spectator", TEAM_SPECTATOR), 2, 2, "rs", "", "spectator: rs");
	TestReset(CreateBot("Unassigned", TEAM_UNASSIGNED), 2, 2, "rs", "", "unassigned: rs");

	user_kill(g_iCT);
	TestReset(g_iCT, 4, 4, "rs", "", "dead: rs");

	Run(g_iT, 0, 0, "rs");
	Check(g_iBroadcasts == 0, "nothing is broadcast for a zero score");

	Run(g_iT, 0, 0, "no_such_command");
	Check(g_iUnknown == 1, "the test notices unknown commands");

	TestCooldown();
}

TestCooldown()
{
	set_cvar_float("rs_cooldown", 2.0);
	TestReset(g_iT, 1, 1, "rs", "", "first reset with a cooldown");
	Run(g_iT, 6, 6, "rs");
	Check(g_iBroadcasts == 0 && Frags(g_iT) == 6 && Deaths(g_iT) == 6, "second reset is refused");
	Check(g_iUnknown == 0, "refused command is still handled");

	TestReset(g_iCT, 1, 1, "rs", "", "cooldown is separate for each player");
	server_cmd("kick #%d", get_user_userid(g_iCT));

	set_task(0.5, "TestNewPlayer");
	set_task(2.5, "TestCooldownEnd");
}

public TestNewPlayer()
{
	new iBot = CreateBot("Newcomer", TEAM_CT);
	Check(iBot == g_iCT, "new player takes the same slot");
	TestReset(iBot, 5, 5, "rs", "", "new player does not inherit the cooldown");
}

public TestCooldownEnd()
{
	TestReset(g_iT, 6, 6, "rs", "", "reset works after the cooldown");

	// A config of version 1.2.0, the removed settings stand before the others
	delete_file(CONFIG);
	write_file(CONFIG, "rs_hide_chat ^"1^"");
	write_file(CONFIG, "rs_announce ^"1^"");
	write_file(CONFIG, "rs_cooldown ^"7.0^"");
	write_file(CONFIG, "rs_access ^"t^"");
	write_file(CONFIG, "rs_sound ^"0^"");

	// Goes on in resetscore_modes.sma
	server_cmd("changelevel de_dust");
}

public TestOldConfig()
{
	new szAccess[32];
	get_cvar_string("rs_access", szAccess, charsmax(szAccess));
	Check(get_cvar_float("rs_cooldown") == 7.0 && equal(szAccess, "t") && !get_cvar_num("rs_sound"), "an old config is read to the end");
	Check(!cvar_exists("rs_hide_chat") && !cvar_exists("rs_announce"), "the removed settings do not come back with it");

	// The next maps start with a new one
	delete_file(CONFIG);
	set_cvar_string("rs_access", "");
	set_cvar_num("rs_sound", 1);
}

TestReset(const id, const iFrags, const iDeaths, const szCommand[], const szArg[], const szName[])
{
	Run(id, iFrags, iDeaths, szCommand, szArg);
	Check(Frags(id) == 0 && Deaths(id) == 0, "%s: score is zero", szName);
	Check(g_iBroadcasts == 1, "%s: scoreboard is updated once (%d)", szName, g_iBroadcasts);
	Check(g_iTeamSent == get_member(id, m_iTeam), "%s: real team is sent (%d)", szName, g_iTeamSent);
	Check(g_iUnknown == 0, "%s: no unknown command reply", szName);
}

Run(const id, const iFrags, const iDeaths, const szCommand[], const szArg[] = "")
{
	set_entvar(id, var_frags, float(iFrags));
	set_member(id, m_iDeaths, iDeaths);

	g_iBroadcasts = g_iUnknown = g_iChat = 0;
	g_iTeamSent = -1;

	if (szArg[0])
	{
		amxclient_cmd(id, szCommand, szArg);
	}
	else
	{
		amxclient_cmd(id, szCommand);
	}
}

CreateBot(const szName[], const TeamName:iTeam)
{
	new szReject[128];
	new id = engfunc(EngFunc_CreateFakeClient, szName);
	dllfunc(DLLFunc_ClientConnect, id, szName, "127.0.0.1", szReject);
	dllfunc(DLLFunc_ClientPutInServer, id);

	if (iTeam != TEAM_UNASSIGNED)
	{
		rg_join_team(id, iTeam);
	}

	if (iTeam == TEAM_TERRORIST || iTeam == TEAM_CT)
	{
		rg_round_respawn(id);
	}

	return id;
}

Frags(const id)
{
	return floatround(Float:get_entvar(id, var_frags));
}

Deaths(const id)
{
	return get_member(id, m_iDeaths);
}

Check(const bool:bPassed, const szName[], any:...)
{
	new szText[192];
	vformat(szText, charsmax(szText), szName, 3);
	Write("%s %s", bPassed ? "PASS" : "FAIL", szText);
}

Write(const szFormat[], any:...)
{
	new szText[256];
	vformat(szText, charsmax(szText), szFormat, 2);
	write_file(RESULTS, szText);
}
