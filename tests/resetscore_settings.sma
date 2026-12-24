// Goes through the combinations of the settings and compares each with what the README promises.
// Bots get no messages and no sounds, so the source of the plugin is compiled into this test and they are caught here.
// Nothing else differs from the release. Starts after resetscore_auto.sma and stops the server
#include <amxmodx>
#include <fakemeta>

#define is_user_bot(%1) (!is_user_connected(%1))
#define client_print_color CatchChat
#define client_print CatchActivity
#define console_print CatchConsole
#define client_cmd CatchSound
#define plugin_init StartPlugin
#define plugin_natives SkipNatives

#include "resetscore.sma"

#undef plugin_init

const PER_FRAME = 120;
const COOLDOWN = 30;

new const ACCESS[][] = { "", "0", "t", "mt", "m" }; // the player has the flag "t", so only the last one keeps them out
new const COOLDOWNS[] = { 0, COOLDOWN, -5 };
new const SCORES[][] = { { 0, 0 }, { 5, 3 }, { -2, 0 }, { 0, 4 } };

new g_iPlayer, g_iOther, g_iBoss;
new g_iChats[MAX_PLAYERS + 1], g_iActivities[MAX_PLAYERS + 1], g_iSounds[MAX_PLAYERS + 1];
new g_szChat[MAX_PLAYERS + 1][192], g_szActivity[MAX_PLAYERS + 1][192], g_szConsole[192];
new bool:g_bCancel;
new g_iCase, g_iWrong;

public plugin_init()
{
	register_plugin("Reset Score Settings Test", "1.0.0", "tests");

	new szMap[32];
	get_mapname(szMap, charsmax(szMap));

	if (equal(szMap, "de_nuke"))
	{
		// Both would answer the same commands
		pause("ac", "resetscore.amxx");
		StartPlugin();
		set_task(3.0, "TestStart");
	}
}

public rs_reset_pre(const id, const iAdmin)
{
	return g_bCancel ? PLUGIN_HANDLED : PLUGIN_CONTINUE;
}

public TestStart()
{
	// It belongs to a standard plugin that is not on this server
	register_cvar("amx_show_activity", "2");

	// Thousands of deaths: no new round, nothing to drop, and a suicide takes a frame
	set_cvar_num("mp_round_infinite", 1);
	set_cvar_num("mp_ct_give_player_knife", 0);
	set_cvar_string("mp_ct_default_weapons_secondary", "");
	server_cmd("sys_ticrate 1000");

	g_iPlayer = CreateBot("Player", "t");
	g_iOther = CreateBot("Other", "z");
	g_iBoss = CreateBot("Boss", "e");

	TestTag();
	TestOwnResets();
}

TestTag()
{
	new iWrong;

	for (new iCase = 0; iCase < 4; iCase++)
	{
		new szOwn[16], szShared[16], szExpected[192];
		copy(szOwn, charsmax(szOwn), (iCase & 1) ? "Own" : "");
		copy(szShared, charsmax(szShared), (iCase & 2) ? "Shared" : "");
		set_cvar_string("rs_tag", szOwn);
		copy(g_szS32SharedTag, charsmax(g_szS32SharedTag), szShared);

		Forget();
		SetScore(0, 0);
		CmdConsole(g_iPlayer);
		formatex(szExpected, charsmax(szExpected), "%s^3%L", (iCase & 2) ? "^1[^4Shared^1] " : (iCase & 1) ? "^1[^4Own^1] " : "", g_iPlayer, "RS_NOTHING");

		if (!equal(g_szChat[g_iPlayer], szExpected))
		{
			iWrong++;
			Check(false, "tag: rs_tag ^"%s^", chat_tag ^"%s^": %s", szOwn, szShared, g_szChat[g_iPlayer]);
		}
	}

	// The other checks compare the messages without a tag
	set_cvar_string("rs_tag", "");
	g_szS32SharedTag[0] = EOS;
	Check(!iWrong, "4 combinations of rs_tag and chat_tag");
}

// Who may reset the own score, and who sees and hears what
public TestOwnResets()
{
	new iTotal = sizeof(ACCESS) * sizeof(COOLDOWNS) * 2 * sizeof(SCORES) * 2 * 2 * 2 * 2 * 2;

	for (new i = 0; i < PER_FRAME && g_iCase < iTotal; i++)
	{
		TestOwnReset(g_iCase++);
	}

	if (g_iCase < iTotal)
	{
		set_task(0.1, "TestOwnResets");
		return;
	}

	Check(!g_iWrong, "%d combinations for a reset of the own score (%d wrong)", iTotal, g_iWrong);
	g_iCase = g_iWrong = 0;
	TestAutoResets();
}

TestOwnReset(iCase)
{
	new iAccess = Next(iCase, sizeof(ACCESS)), iCooldown = Next(iCase, sizeof(COOLDOWNS)), iRecent = Next(iCase, 2);
	new iScore = Next(iCase, sizeof(SCORES)), iCancel = Next(iCase, 2), iSound = Next(iCase, 2), iAnnounce = Next(iCase, 2);
	new iChat = Next(iCase, 2), iHide = Next(iCase, 2);

	Prepare(COOLDOWNS[iCooldown], bool:iRecent);
	set_cvar_string("rs_access", ACCESS[iAccess]);
	set_cvar_num("rs_sound", iSound);
	set_cvar_num("rs_announce", iAnnounce);
	set_cvar_num("rs_hide_chat", iHide);
	SetScore(SCORES[iScore][0], SCORES[iScore][1]);
	g_bCancel = bool:iCancel;
	Forget();

	new iResult = iChat ? CmdChat(g_iPlayer) : CmdConsole(g_iPlayer);

	// What the README promises
	new szAnswer[192], szRounded[192], szAnnounce[192];
	new bool:bWaits = iRecent && COOLDOWNS[iCooldown] > 0;
	new bool:bReset;

	if (equal(ACCESS[iAccess], "m"))
	{
		formatex(szAnswer, charsmax(szAnswer), "^3%L", g_iPlayer, "NO_ACC_COM");
	}
	else if (bWaits)
	{
		formatex(szAnswer, charsmax(szAnswer), "^3%L", g_iPlayer, "RS_COOLDOWN", COOLDOWN);
		// Both tries are in one frame here, and a float is not exact: 30.000002 seconds are rounded up
		formatex(szRounded, charsmax(szRounded), "^3%L", g_iPlayer, "RS_COOLDOWN", COOLDOWN + 1);
	}
	else if (!iScore)
	{
		formatex(szAnswer, charsmax(szAnswer), "^3%L", g_iPlayer, "RS_NOTHING");
	}
	else if (!iCancel)
	{
		bReset = true;
		formatex(szAnswer, charsmax(szAnswer), "^3%L", g_iPlayer, "RS_SUCCESS");
	}

	if (bReset && iAnnounce)
	{
		formatex(szAnnounce, charsmax(szAnnounce), "^3%L", g_iOther, "RS_ANNOUNCE", "Player");
	}

	new bool:bScore = bReset ? IsScore(0, 0) : IsScore(SCORES[iScore][0], SCORES[iScore][1]);
	new bool:bAnswer = IsChat(g_iPlayer, szAnswer) || (bWaits && IsChat(g_iPlayer, szRounded));
	new bool:bOthers = IsChat(g_iOther, szAnnounce) && IsChat(g_iBoss, szAnnounce);
	new bool:bSound = g_iSounds[g_iPlayer] == (bReset && iSound ? 1 : 0) && !g_iSounds[g_iOther] && !g_iSounds[g_iBoss];
	new bool:bHidden = iResult == (!iChat ? PLUGIN_HANDLED : iHide ? PLUGIN_HANDLED_MAIN : PLUGIN_CONTINUE);
	new bool:bCooldown = MustWait() == (COOLDOWNS[iCooldown] > 0 && (iRecent || bReset));

	if (!(bScore && bAnswer && bOthers && bSound && bHidden && bCooldown) && ++g_iWrong <= 5)
	{
		Check(false, "%s, rs_access ^"%s^", rs_cooldown %d, rs_sound %d, rs_announce %d, rs_hide_chat %d, %s, score %d:%d%s. Wrong:%s%s%s%s%s%s", iChat ? "/rs" : "rs",
			ACCESS[iAccess], COOLDOWNS[iCooldown], iSound, iAnnounce, iHide, iRecent ? "second try" : "first try", SCORES[iScore][0], SCORES[iScore][1], iCancel ? ", cancelled by a plugin" : "",
			bScore ? "" : " score", bAnswer ? "" : " answer", bOthers ? "" : " announcement", bSound ? "" : " sound", bHidden ? "" : " chat", bCooldown ? "" : " next try");
	}
}

// What happens after a death. A suicide is the last digit of the case: the first half are deaths by the world
public TestAutoResets()
{
	new iHalf = 2 * sizeof(ACCESS) * sizeof(COOLDOWNS) * 2 * sizeof(SCORES) * 2 * 2 * 2;

	for (new i = 0; i < PER_FRAME && g_iCase < iHalf; i++)
	{
		DieInCase(g_iCase);
		CheckAutoReset(g_iCase++);
	}

	if (g_iCase < iHalf)
	{
		set_task(0.1, "TestAutoResets");
		return;
	}

	DieInCase(g_iCase);
	RequestFrame("TestAutoResetsAfterSuicide", iHalf * 2);
}

public TestAutoResetsAfterSuicide(const iTotal)
{
	CheckAutoReset(g_iCase++);

	if (g_iCase < iTotal)
	{
		DieInCase(g_iCase);
		RequestFrame("TestAutoResetsAfterSuicide", iTotal);
		return;
	}

	Check(!g_iWrong, "%d combinations for an automatic reset (%d wrong)", iTotal, g_iWrong);
	g_iCase = g_iWrong = 0;
	TestAdminResets();
}

DieInCase(iCase)
{
	new iAuto = Next(iCase, 2), iAccess = Next(iCase, sizeof(ACCESS)), iCooldown = Next(iCase, sizeof(COOLDOWNS)), iRecent = Next(iCase, 2);
	new iScore = Next(iCase, sizeof(SCORES)), iCancel = Next(iCase, 2), iSound = Next(iCase, 2), iAnnounce = Next(iCase, 2);

	rg_round_respawn(g_iPlayer);
	Prepare(COOLDOWNS[iCooldown], bool:iRecent);
	set_cvar_num("rs_auto_reset", iAuto);
	set_cvar_string("rs_access", ACCESS[iAccess]);
	set_cvar_num("rs_sound", iSound);
	set_cvar_num("rs_announce", iAnnounce);
	SetScore(SCORES[iScore][0], SCORES[iScore][1]);
	g_bCancel = bool:iCancel;
	Forget();

	if (iCase)
	{
		set_member(g_iPlayer, m_fNextSuicideTime, 0.0);
		dllfunc(DLLFunc_ClientKill, g_iPlayer);
		return;
	}

	rg_multidmg_clear();
	rg_multidmg_add(0, g_iPlayer, 1000.0, DMG_FALL);
	rg_multidmg_apply(0, 0);
}

CheckAutoReset(iCase)
{
	new iAuto = Next(iCase, 2), iAccess = Next(iCase, sizeof(ACCESS)), iCooldown = Next(iCase, sizeof(COOLDOWNS)), iRecent = Next(iCase, 2);
	new iScore = Next(iCase, sizeof(SCORES)), iCancel = Next(iCase, 2), iSound = Next(iCase, 2), iAnnounce = Next(iCase, 2);

	// What the README promises
	new bool:bReset = iAuto && !equal(ACCESS[iAccess], "m") && !iScore && !iCancel;
	new szAnswer[192];

	if (bReset)
	{
		formatex(szAnswer, charsmax(szAnswer), "^3%L", g_iPlayer, "RS_AUTO");
	}

	new bool:bScore = !is_user_alive(g_iPlayer) && (bReset ? IsScore(0, 0) : IsScore(SCORES[iScore][0] - (iCase ? 1 : 0), SCORES[iScore][1] + 1));
	new bool:bAnswer = IsChat(g_iPlayer, szAnswer);
	new bool:bOthers = !g_iChats[g_iOther] && !g_iChats[g_iBoss];
	new bool:bSound = g_iSounds[g_iPlayer] == (bReset && iSound ? 1 : 0) && !g_iSounds[g_iOther] && !g_iSounds[g_iBoss];
	new bool:bCooldown = MustWait() == (COOLDOWNS[iCooldown] > 0 && iRecent);

	if (!(bScore && bAnswer && bOthers && bSound && bCooldown) && ++g_iWrong <= 5)
	{
		Check(false, "%s, rs_auto_reset %d, rs_access ^"%s^", rs_cooldown %d%s, rs_sound %d, rs_announce %d, score %d:%d%s. Wrong:%s%s%s%s%s", iCase ? "suicide" : "death by the world", iAuto,
			ACCESS[iAccess], COOLDOWNS[iCooldown], iRecent ? " after an own reset" : "", iSound, iAnnounce, SCORES[iScore][0], SCORES[iScore][1], iCancel ? ", cancelled by a plugin" : "",
			bScore ? "" : " score", bAnswer ? "" : " answer", bOthers ? "" : " announcement", bSound ? "" : " sound", bCooldown ? "" : " next try");
	}
}

// amx_resetscore depends on none of the settings for players, only on amx_show_activity
public TestAdminResets()
{
	new iTotal = 2 * sizeof(COOLDOWNS) * 2 * 2 * 2 * 2 * 2 * 6;

	for (new i = 0; i < PER_FRAME && g_iCase < iTotal; i++)
	{
		TestAdminReset(g_iCase++);
	}

	if (g_iCase < iTotal)
	{
		set_task(0.1, "TestAdminResets");
		return;
	}

	Check(!g_iWrong, "%d combinations for a reset by an admin (%d wrong)", iTotal, g_iWrong);
	write_file("test_results.txt", "DONE");
	server_cmd("quit");
}

TestAdminReset(iCase)
{
	new iDenied = Next(iCase, 2), iCooldown = Next(iCase, sizeof(COOLDOWNS)), iRecent = Next(iCase, 2), iScore = Next(iCase, 2);
	new iCancel = Next(iCase, 2), iSound = Next(iCase, 2), iAnnounce = Next(iCase, 2), iActivity = Next(iCase, 6);

	Prepare(COOLDOWNS[iCooldown], bool:iRecent);
	set_cvar_string("rs_access", iDenied ? "m" : "");
	set_cvar_num("rs_sound", iSound);
	set_cvar_num("rs_announce", iAnnounce);
	set_cvar_num("amx_show_activity", iActivity);
	SetScore(SCORES[iScore][0], SCORES[iScore][1]);
	g_bCancel = bool:iCancel;
	Forget();

	amxclient_cmd(g_iBoss, "amx_resetscore", "Player");

	// What the README and the description of amx_show_activity promise
	new bool:bReset = iScore && !iCancel;
	new szAnswer[192], szNamed[192], szNameless[192];
	formatex(szAnswer, charsmax(szAnswer), "%L", g_iBoss, !iScore ? "RS_ADMIN_NOTHING" : iCancel ? "RS_ADMIN_CANCELLED" : "RS_ADMIN_DONE", "Player");
	formatex(szNamed, charsmax(szNamed), "%L", g_iOther, "RS_ADMIN_RESET_2", "Boss", "Player");
	formatex(szNameless, charsmax(szNameless), "%L", g_iOther, "RS_ADMIN_RESET_1", "Player");

	new bool:bScore = IsScore(0, 0) == (bReset || !iScore);
	new bool:bAnswer = bool:equal(g_szConsole, szAnswer);
	new bool:bQuiet = !g_iChats[g_iPlayer] && !g_iChats[g_iOther] && !g_iChats[g_iBoss] && !g_iSounds[g_iPlayer] && !g_iSounds[g_iOther] && !g_iSounds[g_iBoss];
	new bool:bPlayers = IsActivity(g_iOther, !bReset ? "" : iActivity == 2 ? szNamed : (iActivity == 1 || iActivity == 3) ? szNameless : "");
	new bool:bAdmins = IsActivity(g_iBoss, (!bReset || !iActivity) ? "" : (iActivity == 1 || iActivity == 5) ? szNameless : szNamed);
	new bool:bCooldown = MustWait() == (COOLDOWNS[iCooldown] > 0 && iRecent);

	if (!(bScore && bAnswer && bQuiet && bPlayers && bAdmins && bCooldown) && ++g_iWrong <= 5)
	{
		Check(false, "amx_resetscore, rs_access ^"%s^", rs_cooldown %d%s, rs_sound %d, rs_announce %d, amx_show_activity %d, score %d:%d%s. Wrong:%s%s%s%s%s%s", iDenied ? "m" : "",
			COOLDOWNS[iCooldown], iRecent ? " after an own reset" : "", iSound, iAnnounce, iActivity, SCORES[iScore][0], SCORES[iScore][1], iCancel ? ", cancelled by a plugin" : "",
			bScore ? "" : " score", bAnswer ? "" : " answer", bQuiet ? "" : " message or sound", bPlayers ? "" : " activity for players", bAdmins ? "" : " activity for admins", bCooldown ? "" : " next try");
	}
}

// The player has just come to the server. If they have already used the command, it was allowed then
Prepare(const iCooldown, const bool:bRecent)
{
	client_putinserver(g_iPlayer);
	set_cvar_num("rs_cooldown", iCooldown);

	if (bRecent)
	{
		MustWait();
	}
}

// Tries to reset a score when nothing but the cooldown can prevent it
bool:MustWait()
{
	set_cvar_string("rs_access", "");
	g_bCancel = false;
	SetScore(1, 1);
	CmdConsole(g_iPlayer);
	return !IsScore(0, 0);
}

// Takes one digit of the number of the case
Next(&iCase, const iCount)
{
	new iDigit = iCase % iCount;
	iCase /= iCount;
	return iDigit;
}

Forget()
{
	arrayset(g_iChats, 0, sizeof(g_iChats));
	arrayset(g_iActivities, 0, sizeof(g_iActivities));
	arrayset(g_iSounds, 0, sizeof(g_iSounds));
	g_szConsole[0] = EOS;
}

// An empty text means that there must be no message
bool:IsChat(const id, const szText[])
{
	return szText[0] ? (g_iChats[id] == 1 && equal(g_szChat[id], szText)) : !g_iChats[id];
}

bool:IsActivity(const id, const szText[])
{
	return szText[0] ? (g_iActivities[id] == 1 && equal(g_szActivity[id], szText)) : !g_iActivities[id];
}

SetScore(const iFrags, const iDeaths)
{
	set_entvar(g_iPlayer, var_frags, float(iFrags));
	set_member(g_iPlayer, m_iDeaths, iDeaths);
}

bool:IsScore(const iFrags, const iDeaths)
{
	return floatround(Float:get_entvar(g_iPlayer, var_frags)) == iFrags && get_member(g_iPlayer, m_iDeaths) == iDeaths;
}

CreateBot(const szName[], const szFlags[])
{
	new szReject[128];
	new id = engfunc(EngFunc_CreateFakeClient, szName);
	dllfunc(DLLFunc_ClientConnect, id, szName, "127.0.0.1", szReject);
	dllfunc(DLLFunc_ClientPutInServer, id);
	rg_join_team(id, TEAM_CT);
	// A bot does not get there by itself, and the game would refuse to kill it on its own command
	set_member(id, m_iJoiningState, JOINED);
	remove_user_flags(id);
	set_user_flags(id, read_flags(szFlags));
	return id;
}

stock CatchChat(const id, const iSender, const szFormat[], any:...)
{
	#pragma unused iSender
	vformat(g_szChat[id], charsmax(g_szChat[]), szFormat, 4);
	g_iChats[id]++;
}

stock CatchActivity(const id, const iType, const szFormat[], any:...)
{
	#pragma unused iType
	vformat(g_szActivity[id], charsmax(g_szActivity[]), szFormat, 4);
	g_iActivities[id]++;
}

stock CatchConsole(const id, const szFormat[], any:...)
{
	#pragma unused id
	vformat(g_szConsole, charsmax(g_szConsole), szFormat, 3);
}

stock CatchSound(const id, const szCommand[], any:...)
{
	#pragma unused szCommand
	g_iSounds[id]++;
}

Check(const bool:bPassed, const szName[], any:...)
{
	new szText[384];
	vformat(szText, charsmax(szText), szName, 3);
	write_file("test_results.txt", fmt("%s SETTINGS: %s", bPassed ? "PASS" : "FAIL", szText));
}
