// Resets the score in every mode of the game and checks that nothing else changes. See MODES.md
// Starts after resetscore_test.sma, which changes the map to the first one of the list
#include <amxmodx>
#include <fakemeta>
#include <reapi>

#pragma semicolon 1

new const RESULTS[] = "test_results.txt";
new const MAPS[][] = { "de_dust", "cs_office", "as_oilrig", "boot_camp" };

enum State
{
	State_Alive,
	State_Team,
	State_Money,
	State_Health,
	State_Weapons,
	State_Vip,
	State_Observer
};

new g_szMap[32];
new g_iMap = -1;
new g_iT, g_iCT;
new g_iBroadcasts, g_iTeamSent;

public plugin_init()
{
	register_plugin("Reset Score Modes Test", "1.0.0", "belomaxorka");
	get_mapname(g_szMap, charsmax(g_szMap));

	for (new i = 0; i < sizeof(MAPS); i++)
	{
		if (equal(g_szMap, MAPS[i]))
		{
			g_iMap = i;
		}
	}

	if (g_iMap != -1)
	{
		RegisterMessage(get_user_msgid("ScoreInfo"), "OnScoreInfo");
		set_task(2.0, "TestStart");
	}
}

public OnScoreInfo()
{
	g_iBroadcasts++;
	g_iTeamSent = GetMessageData(MsgArg, 5);
	return HC_CONTINUE;
}

public TestStart()
{
	set_cvar_num("rs_cooldown", 0);
	set_cvar_num("mp_autoteambalance", 0);
	set_cvar_num("mp_limitteams", 0);
	set_cvar_num("mp_freezetime", 0);

	g_iT = CreateBot("T", TEAM_TERRORIST);
	g_iCT = CreateBot("CT", TEAM_CT);

	TestReset(g_iT, "alive Terrorist");
	TestReset(g_iCT, "alive Counter-Terrorist");

	switch (g_iMap)
	{
		case 0: TestBomb();
		case 1: TestHostages();
		case 2: Check(bool:get_member_game(m_bMapHasVIPSafetyZone), "the map has a VIP zone");
		case 3: TestFullServer();
	}

	TestAutoReset(g_iCT);
	TestReset(g_iCT, "dead Counter-Terrorist");
	TestReset(CreateBot("Spectator", TEAM_SPECTATOR), "spectator");

	// The game resets the score itself, and it chooses the VIP at the start of a round
	SetScore(g_iT, 5, 3);
	set_cvar_num("sv_restart", 1);
	set_task(3.0, "TestAfterRestart");
}

TestBomb()
{
	Check(bool:get_member_game(m_bMapHasBombTarget), "the map has a bomb target");
	rg_give_item(g_iT, "weapon_c4");
	Check(bool:user_has_weapon(g_iT, CSW_C4), "the Terrorist has the bomb");
	TestReset(g_iT, "with the bomb");

	new Float:vecOrigin[3];
	get_entvar(g_iT, var_origin, vecOrigin);
	new iBomb = rg_plant_bomb(g_iT, vecOrigin);
	TestReset(g_iT, "after planting the bomb");
	Check(is_entity(iBomb) && bool:get_member(iBomb, m_Grenade_bIsC4), "the bomb is still planted");
	rg_remove_entity(iBomb);

	SetScore(g_iT, 5, 3);
	rg_set_user_team(g_iT, TEAM_CT);
	TestReset(g_iT, "after a change of the team");
	rg_set_user_team(g_iT, TEAM_TERRORIST);
}

TestHostages()
{
	new iBefore = CountHostages();
	Check(iBefore > 0, "the map has hostages (%d)", iBefore);
	TestReset(g_iCT, "Counter-Terrorist near hostages");
	Check(CountHostages() == iBefore, "the hostages are in place");
}

TestFullServer()
{
	Check(!get_member_game(m_bMapHasBombTarget) && !get_member_game(m_bMapHasRescueZone) && !get_member_game(m_bMapHasVIPSafetyZone), "the map has no goal");

	new szName[16], iLast;
	while (get_playersnum() < MaxClients)
	{
		formatex(szName, charsmax(szName), "Bot%d", get_playersnum());
		iLast = CreateBot(szName, TEAM_SPECTATOR);
	}

	Check(iLast == MaxClients, "the server is full (%d players)", get_playersnum());
	TestReset(iLast, "the last slot of a full server");
	server_cmd("kick #%d", get_user_userid(iLast));
	server_exec();
}

public TestAfterRestart()
{
	Check(IsScore(g_iT, 0, 0), "%s: the game resets the score on a restart", g_szMap);
	g_iBroadcasts = 0;
	amxclient_cmd(g_iT, "rs");
	Check(g_iBroadcasts == 0, "%s: nothing is left to reset after a restart", g_szMap);
	TestReset(g_iT, "in the new round");

	if (g_iMap == 2)
	{
		Check(bool:get_member(g_iCT, m_bIsVIP), "the Counter-Terrorist is the VIP");
		TestReset(g_iCT, "VIP");
	}

	rg_round_end(5.0, WINSTATUS_CTS, ROUND_CTS_WIN);
	TestReset(g_iT, "between rounds");

	if (g_iMap + 1 < sizeof(MAPS))
	{
		server_cmd("changelevel %s", MAPS[g_iMap + 1]);
	}
	else
	{
		// Goes on in resetscore_api.sma
		server_cmd("changelevel de_aztec");
	}
}

TestReset(const id, const szName[])
{
	new aBefore[State], aAfter[State];
	SetScore(id, 5, 3);
	GetState(id, aBefore);
	g_iBroadcasts = 0;
	g_iTeamSent = -1;

	amxclient_cmd(id, "rs");
	GetState(id, aAfter);

	Check(IsScore(id, 0, 0) && g_iBroadcasts == 1 && g_iTeamSent == get_member(id, m_iTeam), "%s: %s: the score is reset and sent once", g_szMap, szName);

	new bool:bSame = true;
	for (new State:i = State_Alive; i < State; i++)
	{
		bSame = bSame && aBefore[i] == aAfter[i];
	}

	Check(bSame, "%s: %s: life, team, money, health, weapons and VIP are the same", g_szMap, szName);
}

TestAutoReset(const id)
{
	SetScore(id, 0, 0);
	g_iBroadcasts = 0;
	g_iTeamSent = -1;

	rg_multidmg_clear();
	rg_multidmg_add(0, id, 1000.0, DMG_FALL);
	rg_multidmg_apply(0, 0);

	// The game sends the score with the death first
	Check(!is_user_alive(id) && IsScore(id, 0, 0) && g_iBroadcasts == 2 && g_iTeamSent == get_member(id, m_iTeam), "%s: a death with a zero score is reset", g_szMap);
}

GetState(const id, aState[State])
{
	aState[State_Alive] = is_user_alive(id);
	aState[State_Team] = get_member(id, m_iTeam);
	aState[State_Money] = get_member(id, m_iAccount);
	aState[State_Health] = get_user_health(id);
	aState[State_Weapons] = pev(id, pev_weapons);
	aState[State_Vip] = get_member(id, m_bIsVIP);
	aState[State_Observer] = pev(id, pev_iuser1);
}

CountHostages()
{
	new iCount, iEntity = NULLENT;
	while ((iEntity = rg_find_ent_by_class(iEntity, "hostage_entity")) > 0)
	{
		iCount++;
	}
	return iCount;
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

CreateBot(const szName[], const TeamName:iTeam)
{
	new szReject[128];
	new id = engfunc(EngFunc_CreateFakeClient, szName);
	dllfunc(DLLFunc_ClientConnect, id, szName, "127.0.0.1", szReject);
	dllfunc(DLLFunc_ClientPutInServer, id);
	rg_join_team(id, iTeam);

	if (iTeam == TEAM_TERRORIST || iTeam == TEAM_CT)
	{
		rg_round_respawn(id);
	}

	return id;
}

Check(const bool:bPassed, const szName[], any:...)
{
	new szText[192];
	vformat(szText, charsmax(szText), szName, 3);
	write_file(RESULTS, fmt("%s %s", bPassed ? "PASS" : "FAIL", szText));
}
