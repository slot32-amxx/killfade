// Checks the saved choice and the fade in the other modes of the game. Starts after killfade_test.sma
#include "killfade_util.inc"
#include <nvault>

#pragma semicolon 1

new const MAPS[][] = { "cs_office", "as_oilrig", "boot_camp" };
new const VAULT_FILE[] = "addons/amxmodx/data/vault/killfade.vault";
new const DAY = 86400;

new g_iMap = -1;
new g_iKiller, g_iEnemy;

public plugin_init()
{
	register_plugin("KillFade Maps Test", "1.0.0", "belomaxorka");

	new szMap[32];
	get_mapname(szMap, charsmax(szMap));

	for (new i = 0; i < sizeof(MAPS); i++)
	{
		if (equal(szMap, MAPS[i]))
		{
			g_iMap = i;
		}
	}

	if (g_iMap != -1)
	{
		StartUtil();
	}
}

public OnConfigsExecuted()
{
	if (g_iMap != -1)
	{
		// killfade.amxx deletes the old records in the same forward
		set_task(0.5, "TestMap");
	}
}

// killfade.amxx is before this plugin in plugins.ini, so it has already closed the vault
public plugin_end()
{
	if (g_iMap == 1)
	{
		delete_file(VAULT_FILE);
		write_file(VAULT_FILE, "This is not a vault");
	}
}

public TestMap()
{
	g_iKiller = CreatePlayer("Killer", TEAM_CT);
	g_iEnemy = CreatePlayer("Enemy", TEAM_TERRORIST);
	Check(Kill(g_iKiller, g_iEnemy) == 1 && IsColor(g_iKiller, 0, 0, 200), "%s: a kill shows the fade", MAPS[g_iMap]);
	Check(g_iPostId == g_iKiller && g_iPostVictim == g_iEnemy, "%s: other plugins learn about it", MAPS[g_iMap]);

	switch (g_iMap)
	{
		case 0: TestSaving();
		case 1: TestNextMap();
		case 2: TestBrokenVault();
	}
}

TestSaving()
{
	Authorize(g_iKiller, "STEAM_0:1:100");
	Choose(g_iKiller, 3);
	Check(IsValue("STEAM_0:1:100", "green 40 on"), "the choice is saved at once");

	new iOther = CreatePlayer("Lan", TEAM_CT);
	Authorize(iOther, "STEAM_ID_LAN");
	Choose(iOther, 5);
	Authorize(iOther, "VALVE_ID_LAN");
	Choose(iOther, 5);
	Authorize(iOther, "STEAM_ID_PENDING");
	Choose(iOther, 5);
	Authorize(iOther, "STEAM_0:0:0");
	Choose(iOther, 5);
	Check(IsValue("STEAM_ID_LAN", "") && IsValue("VALVE_ID_LAN", "") && IsValue("STEAM_ID_PENDING", "") && IsValue("STEAM_0:0:0", ""), "nothing is saved without a real SteamID");
	Check(Kill(iOther, g_iEnemy) == 1 && IsColor(iOther, 255, 120, 0), "but the choice works until the player leaves");

	TestValue("pink 40 on", 0, 0, 200, 102, "an unknown color");
	TestValue("red 900 on", 230, 0, 0, 76, "a wrong opacity");
	TestValue("red -5 on", 230, 0, 0, 76, "a negative opacity");
	TestValue("red", 230, 0, 0, 76, "a value that is cut off");
	TestValue("", 0, 0, 200, 76, "an empty value");
	TestValue("%s%n%d 40 40 40 40 40 40 40 40 40 40 40", 0, 0, 200, 102, "garbage");

	new iVault = nvault_open("killfade");
	nvault_touch(iVault, "STEAM_0:1:100", get_systime() - 85 * DAY);
	nvault_set(iVault, "STEAM_0:1:101", "red 40 on");
	nvault_touch(iVault, "STEAM_0:1:101", get_systime() - 95 * DAY);

	server_cmd("kick #%d", get_user_userid(g_iKiller));
	set_task(0.5, "TestNewPlayer");
}

// The value stands in the vault when the player comes
TestValue(const szValue[], const iRed, const iGreen, const iBlue, const iAlpha, const szName[])
{
	new iVault = nvault_open("killfade");
	nvault_set(iVault, "STEAM_0:1:200", szValue);

	new id = CreatePlayer("Value", TEAM_CT);
	Authorize(id, "STEAM_0:1:200");
	Check(Kill(id, g_iEnemy) == 1 && IsColor(id, iRed, iGreen, iBlue) && g_eFades[id][Fade_Alpha] == iAlpha, "%s: the default value is used instead", szName);
	server_cmd("kick #%d", get_user_userid(id));
	server_exec();
}

public TestNewPlayer()
{
	new id = CreatePlayer("Newcomer", TEAM_CT);
	Check(id == g_iKiller, "a new player takes the same slot");
	Check(Kill(id, g_iEnemy) == 1 && IsColor(id, 0, 0, 200), "and does not inherit the choice");

	// The map changes while the color is on the screen
	server_cmd("changelevel as_oilrig");
}

TestNextMap()
{
	Check(IsValue("STEAM_0:1:101", ""), "a record older than kfd_keep_days is deleted");
	Authorize(g_iKiller, "STEAM_0:1:100");
	Check(Kill(g_iKiller, g_iEnemy) == 1 && IsColor(g_iKiller, 0, 200, 60) && g_eFades[g_iKiller][Fade_Alpha] == 102, "the choice is kept on the next map");

	new szValue[32], iTime;
	nvault_lookup(nvault_open("killfade"), "STEAM_0:1:100", szValue, charsmax(szValue), iTime);
	Check(get_systime() - iTime < DAY, "the days are counted from the last visit");

	// The game chooses the VIP at the start of a round
	set_cvar_num("mp_round_infinite", 0);
	set_cvar_num("sv_restart", 1);
	set_task(4.0, "TestVip");
}

public TestVip()
{
	Check(bool:get_member(g_iKiller, m_bIsVIP), "the Counter-Terrorist is the VIP");
	Check(Kill(g_iKiller, g_iEnemy) == 1, "the VIP sees the fade after a restart");
	server_cmd("changelevel boot_camp");
}

TestBrokenVault()
{
	Authorize(g_iKiller, "STEAM_0:1:100");
	Check(Kill(g_iKiller, g_iEnemy) == 1 && IsColor(g_iKiller, 0, 0, 200), "the plugin works with a broken vault, the choice is lost");
	Choose(g_iKiller, 3);
	Check(IsValue("STEAM_0:1:100", "green 40 on"), "and saves new choices");

	new szName[16], iLast;

	while (get_playersnum() < MaxClients)
	{
		formatex(szName, charsmax(szName), "Player%d", get_playersnum());
		iLast = CreatePlayer(szName, TEAM_CT);
	}

	Check(iLast == MaxClients && Kill(iLast, g_iEnemy) == 1, "the last slot of a full server sees the fade");

	// Goes on in killfade_colors.sma
	server_cmd("changelevel de_aztec");
}

// 40% and the color with this number
Choose(const id, const iColor)
{
	amxclient_cmd(id, "fade");

	for (new i = 0; i < 5 && g_eFades[id][Fade_Alpha] != 102; i++)
	{
		Press(id, 2);
	}

	Press(id, 1);
	Press(id, iColor);
}

bool:IsValue(const szSteamId[], const szExpected[])
{
	new szValue[32];
	nvault_get(nvault_open("killfade"), szSteamId, szValue, charsmax(szValue));
	return bool:equal(szValue, szExpected);
}
