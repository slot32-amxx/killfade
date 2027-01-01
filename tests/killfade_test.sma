// Checks who sees the fade, the menu and the protection of blinded players. Goes on in killfade_maps.sma
#include "killfade_util.inc"

#pragma semicolon 1

new const CONFIG[] = "addons/amxmodx/configs/plugins/killfade.cfg";

new g_iKiller, g_iMate, g_iEnemy, g_iFlagged, g_iBot;
new g_iChat;
new bool:g_bActive;

public plugin_init()
{
	register_plugin("KillFade Test", "1.0.0", "belomaxorka");

	new szMap[32];
	get_mapname(szMap, charsmax(szMap));

	if (!equal(szMap, "de_dust2"))
	{
		return;
	}

	delete_file(RESULTS);
	StartUtil();
	RegisterHookChain(RG_SendSayMessage, "OnSay");
	g_bActive = true;
}

public OnConfigsExecuted()
{
	if (g_bActive)
	{
		set_task(0.5, "TestDefaults");
	}
}

public OnSay()
{
	g_iChat++;
}

public TestDefaults()
{
	new szAccess[32];
	get_cvar_string("kfd_access", szAccess, charsmax(szAccess));
	Check(bool:file_exists(CONFIG), "the config is created");
	Check(!szAccess[0], "everyone has access by default (%s)", szAccess);
	Check(bool:LibraryExists(KFD_LIBRARY, LibType_Library), "other plugins can find the library");

	g_iKiller = CreatePlayer("Killer", TEAM_CT);
	g_iMate = CreatePlayer("Mate", TEAM_CT);
	g_iEnemy = CreatePlayer("Enemy", TEAM_TERRORIST);
	g_iFlagged = CreatePlayer("Flagged", TEAM_CT, "t");
	g_iBot = CreateBot("Bot", TEAM_CT);

	Check(Kill(g_iKiller, g_iEnemy) == 1, "a kill shows the fade to a player without flags");
	Check(IsColor(g_iKiller, 0, 0, 200) && g_eFades[g_iKiller][Fade_Alpha] == 76, "blue with 30%% opacity for a player who has not chosen anything");
	Check(g_eFades[g_iKiller][Fade_Flags] == FFADE_OUT && IsNear(g_eFades[g_iKiller][Fade_Duration], 0.1), "the color appears in 0.1 seconds");
	Check(g_iPre == 1 && g_iPreId == g_iKiller && g_iPreVictim == g_iEnemy, "kfd_show_pre is called with the killer and the victim");
	Check(g_iPost == 1 && g_iPostId == g_iKiller && g_iPostVictim == g_iEnemy, "kfd_show_post is called with the killer and the victim");
	Check(g_eFades[g_iEnemy][Fade_Count] == 0 && g_eFades[g_iMate][Fade_Count] == 0, "nobody else sees it");

	set_task(0.6, "TestDisappear");
}

public TestDisappear()
{
	Check(g_eFades[g_iKiller][Fade_Count] == 2 && g_eFades[g_iKiller][Fade_Flags] == FFADE_IN && IsNear(g_eFades[g_iKiller][Fade_Duration], 0.4), "then it disappears in 0.4 seconds");

	set_cvar_string("kfd_access", "t");
	Check(Kill(g_iKiller, g_iEnemy) == 0 && g_iPre == 0, "kfd_access t: no fade without the flag");
	Check(Kill(g_iFlagged, g_iEnemy) == 1, "kfd_access t: a player with the flag has the fade");
	remove_user_flags(g_iFlagged);
	Check(Kill(g_iFlagged, g_iEnemy) == 0, "a player who has lost the flag has no fade");
	set_user_flags(g_iFlagged, read_flags("t"));
	set_cvar_string("kfd_access", "0");
	Check(Kill(g_iKiller, g_iEnemy) == 1, "kfd_access 0 is for everyone");
	set_cvar_string("kfd_access", "");
	Check(Kill(g_iKiller, g_iEnemy) == 1, "an empty kfd_access is for everyone");

	MakeFake(g_iBot);
	Kill(g_iBot, g_iEnemy);
	Check(g_iPre == 0 && g_iPost == 0, "nothing happens for a bot");

	Check(Kill(g_iKiller, g_iMate) == 0, "no fade for a teammate");
	set_cvar_num("mp_freeforall", 1);
	Check(Kill(g_iKiller, g_iMate) == 1, "everyone is an enemy with mp_freeforall");
	Kill(g_iKiller, g_iKiller);
	Check(!is_user_alive(g_iKiller) && g_iPre == 0, "no fade for a suicide with mp_freeforall");
	set_cvar_num("mp_freeforall", 0);
	rg_round_respawn(g_iKiller);

	// The team is changed without a death here
	rg_set_user_team(g_iKiller, TEAM_TERRORIST);
	Check(Kill(g_iKiller, g_iEnemy) == 0 && g_iPre == 0 && Kill(g_iKiller, g_iMate) == 1, "the teams are compared at the moment of the kill");
	rg_set_user_team(g_iKiller, TEAM_CT);
	Check(Kill(g_iKiller, g_iEnemy) == 1 && Kill(g_iKiller, g_iMate) == 0, "a former teammate is an enemy again");

	g_bCancel = true;
	Check(Kill(g_iKiller, g_iEnemy) == 0 && g_iPre == 1 && g_iPost == 0, "another plugin can cancel the fade");
	g_bCancel = false;

	new iGrenade = rg_create_entity("grenade");
	Check(Kill(g_iKiller, g_iEnemy, iGrenade, DMG_GRENADE) == 1, "a kill with a grenade shows the fade");

	Kill(g_iKiller, g_iKiller);
	Check(!is_user_alive(g_iKiller) && g_iPre == 0 && g_iPost == 0, "no fade for a suicide");
	Kill(g_iKiller, g_iEnemy, iGrenade, DMG_GRENADE);
	Check(!is_user_alive(g_iKiller) && g_iPre == 0, "no fade for a grenade that kills after the death of its owner");
	rg_remove_entity(iGrenade);

	rg_round_respawn(g_iKiller);
	set_task(1.0, "TestSeveralKills");
}

public TestSeveralKills()
{
	Kill(g_iKiller, g_iEnemy);
	Kill(g_iKiller, g_iEnemy);
	Check(Kill(g_iKiller, g_iEnemy) == 1 && g_eFades[g_iKiller][Fade_Alpha] == 76, "several kills start the fade again with the same opacity");
	set_task(0.7, "TestTimes");
}

public TestTimes()
{
	Check(g_eFades[g_iKiller][Fade_Count] == 2, "after several kills the color disappears once (%d)", g_eFades[g_iKiller][Fade_Count]);

	set_cvar_float("kfd_fade_in", 0.0);
	set_cvar_float("kfd_hold", 0.5);
	Kill(g_iKiller, g_iEnemy);
	Check(g_eFades[g_iKiller][Fade_Flags] == FFADE_IN && IsNear(g_eFades[g_iKiller][Fade_Duration], 0.4) && IsNear(g_eFades[g_iKiller][Fade_Hold], 0.5), "kfd_fade_in 0: one message with the hold and the end");

	set_cvar_float("kfd_fade_in", 0.2);
	set_cvar_float("kfd_fade_out", 0.0);
	Kill(g_iKiller, g_iEnemy);
	Check(g_eFades[g_iKiller][Fade_Flags] == FFADE_OUT && IsNear(g_eFades[g_iKiller][Fade_Duration], 0.2) && IsNear(g_eFades[g_iKiller][Fade_Hold], 0.5), "kfd_fade_out 0: one message with the start and the hold");

	set_cvar_float("kfd_fade_in", 0.1);
	set_cvar_float("kfd_hold", 0.1);
	set_cvar_float("kfd_fade_out", 0.4);

	TestMenu();
	set_task(1.0, "TestForeignFade");
}

TestMenu()
{
	set_cvar_string("kfd_access", "t");
	CloseMenu(g_iKiller);
	amxclient_cmd(g_iKiller, "fade");
	Check(!HasMenu(g_iKiller, g_iMenuMain), "kfd_access t: no menu without the flag");
	amxclient_cmd(g_iFlagged, "fade");
	Check(HasMenu(g_iFlagged, g_iMenuMain), "kfd_access t: a player with the flag opens the menu");
	remove_user_flags(g_iFlagged);
	Check(Press(g_iFlagged, 2) == 0 && !HasMenu(g_iFlagged, g_iMenuMain), "an open menu does not work after the flag is lost");
	set_cvar_string("kfd_access", "");

	amxclient_cmd(g_iKiller, "fade");
	Check(HasMenu(g_iKiller, g_iMenuMain), "fade opens the menu for a player without flags");
	Check(bool:equal(g_szMenu, "\r[\yKillFade\r]\w Fade after a kill^n^n\r1.\w Color: \yblue^n\r2.\w Opacity: \y30%^n\r3.\w Status: \yenabled^n^n\r0.\w Exit"), "the menu has the common look");
	CloseMenu(g_iKiller);
	g_iChat = 0;
	amxclient_cmd(g_iKiller, "say", "/fade");
	Check(HasMenu(g_iKiller, g_iMenuMain) && g_iChat == 1, "/fade opens the menu and is visible in the chat");

	Check(Press(g_iKiller, 2) == 1 && g_eFades[g_iKiller][Fade_Alpha] == 102, "the next opacity is 40%% and is shown at once");
	Check(Press(g_iKiller, 2) == 1 && g_eFades[g_iKiller][Fade_Alpha] == 127, "then 50%%");
	Check(Press(g_iKiller, 2) == 1 && g_eFades[g_iKiller][Fade_Alpha] == 25, "after kfd_max_opacity it starts from 10%%");

	Press(g_iKiller, 1);
	Check(HasMenu(g_iKiller, g_iMenuColors), "the list of colors opens");
	Check(bool:equal(g_szMenu, "\r[\yKillFade\r]\w Choose a color^n^n\r1.\y blue^n\r2.\w cyan^n", 59), "the chosen color is yellow in the list");
	Check(Press(g_iKiller, 6) == 1 && IsColor(g_iKiller, 230, 0, 0), "red is shown at once");
	Check(HasMenu(g_iKiller, g_iMenuColors), "the list stays open to try another color");
	Press(g_iKiller, 0);
	Check(HasMenu(g_iKiller, g_iMenuMain), "0 goes back to the first menu");

	Check(Press(g_iKiller, 3) == 0 && Kill(g_iKiller, g_iEnemy) == 0, "a player can turn the fade off");
	Check(Press(g_iKiller, 3) == 1 && Kill(g_iKiller, g_iEnemy) == 1, "and on again");
	Check(IsColor(g_iKiller, 230, 0, 0) && g_eFades[g_iKiller][Fade_Alpha] == 25, "a kill shows the chosen color and opacity");

	Press(g_iKiller, 2);
	set_cvar_num("kfd_max_opacity", 15);
	Kill(g_iKiller, g_iEnemy);
	Check(g_eFades[g_iKiller][Fade_Alpha] == 38, "a lower kfd_max_opacity works for those who have chosen more");
	set_cvar_num("kfd_max_opacity", 200);
	set_cvar_num("kfd_opacity", 200);
	rg_round_respawn(g_iMate);
	Kill(g_iMate, g_iEnemy);
	Check(g_eFades[g_iMate][Fade_Alpha] == 204, "the screen is never covered completely (%d)", g_eFades[g_iMate][Fade_Alpha]);
	set_cvar_num("kfd_max_opacity", 50);
	set_cvar_num("kfd_opacity", 30);
}

public TestForeignFade()
{
	g_iChat = 0;
	amxclient_cmd(g_iMate, "say_team", "/fade");
	Check(HasMenu(g_iMate, g_iMenuMain) && g_iChat == 1, "/fade in the team chat opens the menu and is visible too");

	// The fade of another plugin comes while ours is on the screen
	Kill(g_iKiller, g_iEnemy);
	SendForeignFade(g_iKiller, 1.5);
	set_task(0.6, "TestDuringForeignFade");
}

public TestDuringForeignFade()
{
	Check(g_eFades[g_iKiller][Fade_Count] == 0, "our second message does not replace the fade of another plugin");
	Check(Kill(g_iKiller, g_iEnemy) == 0 && g_iPre == 0, "a kill does not replace it either");
	SendForeignFade(g_iMate, 5.0);
	Check(Press(g_iMate, 2) == 0, "a choice in the menu does not replace it");
	SendForeignFade(g_iMate, 0.001, 0);
	Check(Press(g_iMate, 2) == 1, "after the screen is cleared the choice is shown");
	set_task(1.2, "TestAfterForeignFade");
}

public TestAfterForeignFade()
{
	Check(Kill(g_iKiller, g_iEnemy) == 1, "the fade works after the other one has ended");
	TestFadeForEveryone(MSG_ALL, "MSG_ALL");
	TestFadeForEveryone(MSG_BROADCAST, "MSG_BROADCAST");

	new Float:vecOrigin[3], Float:vecAngles[3];
	get_entvar(g_iKiller, var_origin, vecOrigin);
	get_entvar(g_iKiller, var_v_angle, vecAngles);
	angle_vector(vecAngles, ANGLEVECTOR_FORWARD, vecAngles);

	for (new i = 0; i < 3; i++)
	{
		vecOrigin[i] += vecAngles[i] * 60.0;
	}

	rg_spawn_grenade(WEAPON_FLASHBANG, g_iEnemy, vecOrigin, Float:{ 0.0, 0.0, 0.0 }, 0.5, TEAM_TERRORIST);
	set_task(1.0, "TestFlashbang");
}

TestFadeForEveryone(const iDest, const szName[])
{
	SendForeignFade(0, 5.0, _, iDest);
	Check(Kill(g_iKiller, g_iEnemy) == 0 && Kill(g_iFlagged, g_iEnemy) == 0 && g_iPre == 0, "%s: a fade that another plugin sends to everyone is not replaced", szName);
	SendForeignFade(0, 0.001, 0, iDest);
	Check(Kill(g_iKiller, g_iEnemy) == 1 && Kill(g_iFlagged, g_iEnemy) == 1, "%s: the fade works again after the screens of all players are cleared", szName);
}

public TestFlashbang()
{
	Check(get_member(g_iKiller, m_blindAlpha) == 255 && g_eFades[g_iKiller][Fade_Color][1] == 255, "a real flashbang has blinded the player");
	Check(Kill(g_iKiller, g_iEnemy) == 0, "a kill does not give the sight back");
	amxclient_cmd(g_iKiller, "fade");
	Check(Press(g_iKiller, 2) == 0, "the menu does not give the sight back");

	// The game calls the player blind for a third of this time only
	new Float:flUntil = Float:get_member(g_iKiller, m_blindUntilTime);
	new Float:flEnd = Float:get_member(g_iKiller, m_blindStartTime) + Float:get_member(g_iKiller, m_blindHoldTime) + Float:get_member(g_iKiller, m_blindFadeTime);
	Check(flEnd - flUntil > 3.0, "the screen is white for %.1f seconds more than m_blindUntilTime", flEnd - flUntil);
	set_task(flEnd - get_gametime() - 0.5, "TestEndOfBlindness");
	set_task(flEnd - get_gametime() + 0.2, "TestAfterBlindness");
}

public TestEndOfBlindness()
{
	Check(Kill(g_iKiller, g_iEnemy) == 0, "still nothing half a second before the end of the blindness");
}

public TestAfterBlindness()
{
	Check(Kill(g_iKiller, g_iEnemy) == 1, "the fade works after the blindness");

	set_cvar_num("mp_fadetoblack", 1);
	Kill(g_iKiller, g_iKiller);
	set_task(1.0, "TestFadeToBlack");
}

public TestFadeToBlack()
{
	Check(!is_user_alive(g_iKiller) && g_eFades[g_iKiller][Fade_Flags] == 5, "mp_fadetoblack has covered the screen of the dead player");
	amxclient_cmd(g_iKiller, "fade");
	Check(Press(g_iKiller, 2) == 0, "the menu does not uncover it");
	rg_round_respawn(g_iKiller);
	Check(Kill(g_iKiller, g_iEnemy) == 1, "the fade works after the next spawn");
	set_cvar_num("mp_fadetoblack", 0);

	new iSpectator = CreatePlayer("Spectator", TEAM_SPECTATOR);
	amxclient_cmd(iSpectator, "fade");
	Check(Press(iSpectator, 2) == 1, "a spectator can use the menu");

	set_member(iSpectator, m_hObserverTarget, g_iKiller);
	rg_set_observer_mode(iSpectator, OBS_IN_EYE);
	g_eFades[iSpectator][Fade_Count] = 0;
	Check(Kill(g_iKiller, g_iEnemy) == 1 && g_eFades[iSpectator][Fade_Count] == 0, "a spectator does not see the fade of the player they watch");
	Check(get_entvar(iSpectator, var_iuser1) == OBS_IN_EYE && get_entvar(iSpectator, var_iuser2) == g_iKiller, "the spectator has watched the killer");

	server_cmd("changelevel cs_office");
}
