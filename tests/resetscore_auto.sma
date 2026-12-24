// Kills bots in every way and checks the automatic reset after a death. Messages and sounds are checked in resetscore_settings.sma
// Starts after resetscore_admin.sma
#include <amxmodx>
#include <fakemeta>
#include <reapi>

#pragma semicolon 1

enum Death
{
	Death_Enemy,
	Death_Teammate,
	Death_World,
	Death_Kill,
	Death_OwnGrenade
};

enum Condition
{
	Condition_Normal,
	Condition_Off,
	Condition_NoAccess,
	Condition_Cancelled
};

new const DEATHS[Death][] = { "killed by an enemy", "killed by a teammate", "killed by the world", "suicide", "killed by the own grenade" };
new const CONDITIONS[Condition][] = { "", ", rs_auto_reset 0", ", no flag from rs_access", ", cancelled by a plugin" };
new const SCORES[][] = { { 0, 0 }, { 1, 0 }, { 0, 1 }, { -1, 0 } };

new g_iVictim, g_iEnemy, g_iMate;
new g_iCase, g_iSpecial;
new bool:g_bCancel;
new g_iPre, g_iPost, g_iAdmin, g_iOldFrags, g_iOldDeaths;
new g_aSent[MAX_PLAYERS + 1][3];

public plugin_init()
{
	register_plugin("Reset Score Auto Test", "1.0.0", "belomaxorka");

	new szMap[32];
	get_mapname(szMap, charsmax(szMap));

	if (equal(szMap, "de_train"))
	{
		RegisterMessage(get_user_msgid("ScoreInfo"), "OnScoreInfo");
		set_task(2.0, "TestStart");
	}
}

public OnScoreInfo()
{
	new id = GetMessageData(MsgArg, 1);
	g_aSent[id][0] = Short(GetMessageData(MsgArg, 2));
	g_aSent[id][1] = Short(GetMessageData(MsgArg, 3));
	g_aSent[id][2] = GetMessageData(MsgArg, 5);
	return HC_CONTINUE;
}

public rs_reset_pre(const id, const iAdmin)
{
	g_iPre++;
	return g_bCancel ? PLUGIN_HANDLED : PLUGIN_CONTINUE;
}

public rs_reset_post(const id, const iAdmin, const iFrags, const iDeaths)
{
	g_iPost++;
	g_iAdmin = iAdmin;
	g_iOldFrags = iFrags;
	g_iOldDeaths = iDeaths;
}

public TestStart()
{
	Check(get_cvar_num("rs_auto_reset") == 1, "on by default");

	set_cvar_num("mp_round_infinite", 1);
	set_cvar_num("mp_friendlyfire", 1);
	set_cvar_num("mp_autokick", 0);
	set_cvar_num("mp_autoteambalance", 0);
	set_cvar_num("mp_limitteams", 0);
	set_cvar_num("allow_spectators", 1);
	set_cvar_num("rs_cooldown", 30);

	g_iVictim = CreateBot("Victim", TEAM_TERRORIST);
	g_iMate = CreateBot("Mate", TEAM_TERRORIST);
	g_iEnemy = CreateBot("Enemy", TEAM_CT);

	// The first players of both teams make the game start again, which resets the score
	set_task(5.0, "RunCase");
}

// Every death with every score, then the zero score with everything that prevents the reset
public RunCase()
{
	new Death:iDeath, Condition:iCondition, iScore;

	if (!GetCase(iDeath, iCondition, iScore))
	{
		RunSpecial();
		return;
	}

	Prepare(g_iVictim, SCORES[iScore][0], SCORES[iScore][1]);
	SetCondition(iCondition);
	KillVictim(iDeath);
	RequestFrame("CheckCase");
}

public CheckCase()
{
	new Death:iDeath, Condition:iCondition, iScore;
	GetCase(iDeath, iCondition, iScore);

	new iFrags = SCORES[iScore][0] - (iDeath == Death_Kill || iDeath == Death_OwnGrenade ? 1 : 0);
	new iDeaths = SCORES[iScore][1] + 1;
	new bool:bReset = !iScore && iCondition == Condition_Normal;
	new bool:bForwards = g_iPost == (bReset ? 1 : 0) && g_iPre == (bReset || iCondition == Condition_Cancelled ? 1 : 0);

	if (bReset)
	{
		bForwards = bForwards && g_iAdmin == 0 && g_iOldFrags == iFrags && g_iOldDeaths == iDeaths;
		iFrags = iDeaths = 0;
	}

	new bool:bScore = IsScore(g_iVictim, iFrags, iDeaths);
	new bool:bSent = IsSent(g_iVictim);
	new bool:bKiller = true;

	if (iDeath == Death_Enemy)
	{
		bKiller = IsScore(g_iEnemy, 1, 0) && IsSent(g_iEnemy);
	}
	else if (iDeath == Death_Teammate)
	{
		bKiller = IsScore(g_iMate, -1, 0) && IsSent(g_iMate);
	}

	Check(!is_user_alive(g_iVictim) && bForwards && bScore && bSent && bKiller, "%s, score %d:%d%s: %s%s%s%s%s", DEATHS[iDeath], SCORES[iScore][0], SCORES[iScore][1], CONDITIONS[iCondition],
		bReset ? "reset" : "no reset", bForwards ? "" : ", wrong forwards", bScore ? "" : ", wrong score", bSent ? "" : ", wrong scoreboard", bKiller ? "" : ", wrong score of the killer");

	g_iCase++;
	RunCase();
}

bool:GetCase(&Death:iDeath, &Condition:iCondition, &iScore)
{
	new iRow = g_iCase / _:Death;
	iDeath = Death:(g_iCase % _:Death);
	iScore = iRow < sizeof(SCORES) ? iRow : 0;
	iCondition = iRow < sizeof(SCORES) ? Condition_Normal : Condition:(iRow - sizeof(SCORES) + 1);
	return iRow < sizeof(SCORES) + _:Condition - 1;
}

RunSpecial()
{
	SetCondition(Condition_Normal);
	RequestFrame(fmt("Special%d", ++g_iSpecial));
}

// The second death without a frag in between, by an enemy and by the own hand
public Special1()
{
	Prepare(g_iVictim, 0, 0);
	KillVictim(Death_Enemy);
	new bool:bFirst = g_iPost == 1 && IsScore(g_iVictim, 0, 0);
	rg_round_respawn(g_iVictim);
	KillVictim(Death_Enemy);
	Check(bFirst && g_iPost == 2 && IsScore(g_iVictim, 0, 0) && IsSent(g_iVictim), "two deaths in a row: reset both times");
	Check(IsScore(g_iEnemy, 2, 0), "two deaths in a row: the enemy has both frags");

	rg_round_respawn(g_iVictim);
	set_entvar(g_iVictim, var_frags, 1.0);
	KillVictim(Death_Enemy);
	Check(g_iPost == 2 && IsScore(g_iVictim, 1, 1), "no reset after the first frag");

	// The command may be used at once, and a running cooldown does not stop the next automatic reset
	Prepare(g_iVictim, 0, 0);
	KillVictim(Death_Enemy);
	SetScore(g_iVictim, 5, 5);
	amxclient_cmd(g_iVictim, "rs");
	Check(g_iPost == 2 && IsScore(g_iVictim, 0, 0), "rs works right after an automatic reset");
	SetScore(g_iVictim, 5, 5);
	amxclient_cmd(g_iVictim, "rs");
	Check(IsScore(g_iVictim, 5, 5), "rs has a cooldown after rs");
	Prepare(g_iVictim, 0, 0);
	KillVictim(Death_Enemy);
	Check(g_iPost == 1 && IsScore(g_iVictim, 0, 0), "the cooldown of rs does not prevent an automatic reset");

	// The game does not count a death from the bomb
	Prepare(g_iVictim, 0, 0);
	Hit(g_iVictim, 0, DMG_BLAST);
	Check(!is_user_alive(g_iVictim) && !g_iPre && IsScore(g_iVictim, 0, 0), "explosion of the bomb: nothing to reset");

	Prepare(g_iVictim, 0, 0);
	KillVictim(Death_Kill);
	set_entvar(g_iVictim, var_frags, 1.0);
	RunSpecial();
}

public Special2()
{
	Check(!g_iPre && IsScore(g_iVictim, 1, 1), "a frag in the frame of the suicide is kept");

	// The game gives the frag for the suicide back in these two
	Prepare(g_iVictim, 0, 0);
	set_member_game(m_bFreezePeriod, true);
	rg_internal_cmd(g_iVictim, "jointeam", "6");
	set_member_game(m_bFreezePeriod, false);
	Check(get_member(g_iVictim, m_iTeam) == TEAM_SPECTATOR && IsScore(g_iVictim, 0, 1), "the game gives the frag back to a new spectator");
	RunSpecial();
}

public Special3()
{
	Check(g_iPost == 1 && IsScore(g_iVictim, 0, 0) && IsSent(g_iVictim), "to the spectators in the freeze time: reset, no extra frag");

	Prepare(g_iMate, 0, 0);
	rg_join_team(g_iMate, TEAM_CT);
	Check(get_member(g_iMate, m_iTeam) == TEAM_CT && IsScore(g_iMate, 0, 1), "the game gives the frag back after rg_join_team");
	RunSpecial();
}

public Special4()
{
	Check(g_iPost == 1 && IsScore(g_iMate, 0, 0) && IsSent(g_iMate), "moved by another plugin: reset, no extra frag");

	Prepare(g_iEnemy, 0, 0);
	rg_internal_cmd(g_iEnemy, "jointeam", "1");
	Check(get_member(g_iEnemy, m_iTeam) == TEAM_TERRORIST && !is_user_alive(g_iEnemy), "a player changes the team in the menu");
	RunSpecial();
}

public Special5()
{
	Check(g_iPost == 1 && IsScore(g_iEnemy, 0, 0) && IsSent(g_iEnemy), "change of the team in the menu: reset");

	new id = CreateBot("Leaver", TEAM_CT);
	Prepare(id, 0, 0);
	set_member(id, m_fNextSuicideTime, 0.0);
	dllfunc(DLLFunc_ClientKill, id);
	server_cmd("kick #%d", get_user_userid(id));
	server_exec();
	g_iVictim = CreateBot("Newcomer", TEAM_CT);
	Check(g_iVictim == id, "a new player takes the slot in the frame of a suicide");
	SetScore(g_iVictim, 0, 3);
	RunSpecial();
}

public Special6()
{
	Check(!g_iPre && IsScore(g_iVictim, 0, 3), "the new player keeps the score");

	// Goes on in resetscore_settings.sma
	server_cmd("changelevel de_nuke");
}

Prepare(const id, const iFrags, const iDeaths)
{
	if (!is_user_alive(id))
	{
		rg_round_respawn(id);
	}

	SetScore(id, iFrags, iDeaths);

	if (id != g_iEnemy)
	{
		SetScore(g_iEnemy, 0, 0);
	}

	if (id != g_iMate)
	{
		SetScore(g_iMate, 0, 0);
	}

	g_iPre = g_iPost = 0;
	g_iAdmin = -1;
}

SetCondition(const Condition:iCondition)
{
	set_cvar_num("rs_auto_reset", iCondition != Condition_Off);
	set_cvar_string("rs_access", iCondition == Condition_NoAccess ? "m" : "");
	g_bCancel = iCondition == Condition_Cancelled;
}

KillVictim(const Death:iDeath)
{
	switch (iDeath)
	{
		case Death_Enemy: Hit(g_iVictim, g_iEnemy, DMG_BULLET);
		case Death_Teammate: Hit(g_iVictim, g_iMate, DMG_BULLET);
		case Death_World: Hit(g_iVictim, 0, DMG_FALL);
		case Death_OwnGrenade: Hit(g_iVictim, g_iVictim, DMG_GRENADE);
		case Death_Kill:
		{
			set_member(g_iVictim, m_fNextSuicideTime, 0.0);
			dllfunc(DLLFunc_ClientKill, g_iVictim);
		}
	}
}

Hit(const id, const iAttacker, const iType)
{
	rg_multidmg_clear();
	rg_multidmg_add(iAttacker, id, 1000.0, iType);
	rg_multidmg_apply(iAttacker, iAttacker);
}

// The scoreboard of the players shows the last message
bool:IsSent(const id)
{
	return IsScore(id, g_aSent[id][0], g_aSent[id][1]) && g_aSent[id][2] == get_member(id, m_iTeam);
}

Short(const iValue)
{
	return (iValue << 16) >> 16;
}

CreateBot(const szName[], const TeamName:iTeam)
{
	new szReject[128];
	new id = engfunc(EngFunc_CreateFakeClient, szName);
	dllfunc(DLLFunc_ClientConnect, id, szName, "127.0.0.1", szReject);
	dllfunc(DLLFunc_ClientPutInServer, id);
	rg_join_team(id, iTeam);
	rg_round_respawn(id);
	// A bot does not get there by itself, and the game would refuse to kill it on its own command
	set_member(id, m_iJoiningState, JOINED);
	remove_user_flags(id);
	set_user_flags(id, ADMIN_USER);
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

Check(const bool:bPassed, const szName[], any:...)
{
	new szText[256];
	vformat(szText, charsmax(szText), szName, 3);
	write_file("test_results.txt", fmt("%s AUTO: %s", bPassed ? "PASS" : "FAIL", szText));
}
