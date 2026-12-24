// Checks the command for admins and the access by flags. Bots get no messages, these are checked in the game. Starts after resetscore_api.sma
#include <amxmodx>
#include <fakemeta>
#include <reapi>
#include <resetscore>

#pragma semicolon 1

new bool:g_bCancel;
new g_iResets, g_iAdmin;

public plugin_init()
{
	register_plugin("Reset Score Admin Test", "1.0.0", "belomaxorka");

	new szMap[32];
	get_mapname(szMap, charsmax(szMap));

	if (equal(szMap, "de_inferno"))
	{
		set_task(3.0, "RunTests");
	}
}

public rs_reset_pre(const id, const iAdmin)
{
	return g_bCancel ? PLUGIN_HANDLED : PLUGIN_CONTINUE;
}

public rs_reset_post(const id, const iAdmin, const iFrags, const iDeaths)
{
	g_iResets++;
	g_iAdmin = iAdmin;
}

public RunTests()
{
	set_cvar_num("rs_cooldown", 0);

	TestAccess();
	TestAdmin();

	// Goes on in resetscore_settings.sma
	server_cmd("changelevel de_nuke");
}

TestAccess()
{
	new id = CreateBot("Player");
	SetFlags(id, ADMIN_USER);

	Check(ResetsOwnScore(id), "empty rs_access: everyone may reset");

	set_cvar_string("rs_access", "0");
	Check(ResetsOwnScore(id), "rs_access 0: everyone may reset");

	set_cvar_string("rs_access", "t");
	Check(!ResetsOwnScore(id), "player without the flag may not reset");
	Check(rs_reset_player(id), "other plugins do not need the flag");

	SetFlags(id, ADMIN_LEVEL_H);
	Check(ResetsOwnScore(id), "player with the flag may reset");

	SetFlags(id, ADMIN_USER);
	Check(!ResetsOwnScore(id), "losing the flag takes the access away at once");

	set_cvar_string("rs_access", "bt");
	Check(!ResetsOwnScore(id), "player without any of several flags may not reset");

	SetFlags(id, ADMIN_LEVEL_H);
	Check(ResetsOwnScore(id), "one flag of several is enough");

	set_cvar_num("rs_announce", 1);
	Check(ResetsOwnScore(id), "reset with the message to the other players");
	set_cvar_num("rs_announce", 0);

	set_cvar_string("rs_access", "");
}

TestAdmin()
{
	new iAdmin = CreateBot("Boss");
	new iVictim = CreateBot("Victim");
	new szUserId[16];
	formatex(szUserId, charsmax(szUserId), "#%d", get_user_userid(iVictim));

	SetFlags(iAdmin, ADMIN_USER);
	SetFlags(iVictim, ADMIN_USER);
	Check(!ResetsByCommand(iAdmin, iVictim, "Victim"), "player may not use the command");

	SetFlags(iAdmin, ADMIN_SLAY);
	Check(ResetsByCommand(iAdmin, iVictim, "Victim") && g_iAdmin == iAdmin, "admin resets by name, plugins know who did it");
	Check(ResetsByCommand(iAdmin, iVictim, "Vict"), "admin resets by a part of the name");
	Check(ResetsByCommand(iAdmin, iVictim, szUserId), "admin resets by userid");
	Check(!ResetsByCommand(iAdmin, iVictim, "Nobody"), "unknown name resets nobody");
	Check(!ResetsByCommand(iAdmin, iVictim, ""), "command without a name resets nobody");

	SetFlags(iVictim, ADMIN_IMMUNITY);
	Check(!ResetsByCommand(iAdmin, iVictim, "Victim"), "admin with immunity is protected");
	SetFlags(iVictim, ADMIN_USER);

	SetFlags(iAdmin, ADMIN_SLAY | ADMIN_IMMUNITY);
	Check(ResetsByCommand(iAdmin, iAdmin, "Boss"), "admin with immunity may reset the own score");

	g_bCancel = true;
	Check(!ResetsByCommand(iAdmin, iVictim, "Victim"), "another plugin may cancel the command");
	g_bCancel = false;

	SetScore(iVictim, 0, 0);
	g_iResets = 0;
	amxclient_cmd(iAdmin, "amx_resetscore", "Victim");
	Check(g_iResets == 0, "zero score is not reset again");

	set_cvar_string("rs_access", "t");
	Check(ResetsByCommand(iAdmin, iVictim, "Victim"), "rs_access does not limit the command");
	set_cvar_string("rs_access", "");

	SetScore(iVictim, 5, 5);
	g_iAdmin = -1;
	server_cmd("amx_resetscore Victim");
	server_exec();
	Check(IsScore(iVictim, 0, 0) && g_iAdmin == 0, "command works in the console of the server");
}

bool:ResetsOwnScore(const id)
{
	SetScore(id, 5, 5);
	amxclient_cmd(id, "rs");
	return IsScore(id, 0, 0);
}

bool:ResetsByCommand(const iAdmin, const iTarget, const szTarget[])
{
	SetScore(iTarget, 5, 5);
	amxclient_cmd(iAdmin, "amx_resetscore", szTarget);
	return IsScore(iTarget, 0, 0);
}

SetFlags(const id, const iFlags)
{
	remove_user_flags(id);
	set_user_flags(id, iFlags);
}

CreateBot(const szName[])
{
	new szReject[128];
	new id = engfunc(EngFunc_CreateFakeClient, szName);
	dllfunc(DLLFunc_ClientConnect, id, szName, "127.0.0.1", szReject);
	dllfunc(DLLFunc_ClientPutInServer, id);
	rg_join_team(id, TEAM_CT);
	return id;
}

SetScore(const id, const iFrags, const iDeaths)
{
	set_entvar(id, var_frags, float(iFrags));
	set_member(id, m_iDeaths, iDeaths);
}

bool:IsScore(const id, const iFrags, const iDeaths)
{
	return floatround(Float:get_entvar(id, var_frags)) == iFrags && get_member(id, m_iDeaths) == iDeaths;
}

Check(const bool:bPassed, const szName[])
{
	Write("%s ADMIN: %s", bPassed ? "PASS" : "FAIL", szName);
}

Write(const szFormat[], any:...)
{
	new szText[192];
	vformat(szText, charsmax(szText), szFormat, 2);
	write_file("test_results.txt", szText);
}
