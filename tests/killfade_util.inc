// What the test plugins have in common: bots that are treated like players, kills, menus and the fades that were sent
#include <amxmodx>
#include <fakemeta>
#include <hlsdk_const>
#include <reapi>
#include <killfade>

new const RESULTS[] = "test_results.txt";
new const PLUGIN[] = "killfade.amxx";

const FFADE_IN = 0;
const FFADE_OUT = 1;

enum Fade
{
	Fade_Count,
	Float:Fade_Duration,
	Float:Fade_Hold,
	Fade_Flags,
	Fade_Color[3],
	Fade_Alpha
};

new g_eFades[MAX_PLAYERS + 1][Fade];
new g_iPre, g_iPost;
stock g_iPreId, g_iPreVictim, g_iPostId, g_iPostVictim;
new bool:g_bCancel;
new g_iMenuMain, g_iMenuColors;
stock g_szMenu[512];

StartUtil()
{
	RegisterMessage(get_user_msgid("ScreenFade"), "OnTestFade");
	RegisterMessage(get_user_msgid("ShowMenu"), "OnTestMenu");
	g_iMenuMain = register_menuid("KillFade Main", 1);
	g_iMenuColors = register_menuid("KillFade Colors", 1);

	set_cvar_num("mp_round_infinite", 1);
	set_cvar_num("mp_autoteambalance", 0);
	set_cvar_num("mp_limitteams", 0);
	set_cvar_num("mp_freezetime", 0);
	set_cvar_num("mp_autokick", 0);
	set_cvar_num("mp_friendlyfire", 1);
}

public OnTestFade(const iMessage, const iDest, const iEntity)
{
	// The game clears the screen with an empty fade at every spawn
	if (1 <= iEntity <= MaxClients && (GetMessageData(MsgArg, 7) & 0xFF))
	{
		g_eFades[iEntity][Fade_Count]++;
		g_eFades[iEntity][Fade_Duration] = float(GetMessageData(MsgArg, 1) & 0xFFFF) / 4096.0;
		g_eFades[iEntity][Fade_Hold] = float(GetMessageData(MsgArg, 2) & 0xFFFF) / 4096.0;
		g_eFades[iEntity][Fade_Flags] = GetMessageData(MsgArg, 3);
		g_eFades[iEntity][Fade_Color][0] = GetMessageData(MsgArg, 4) & 0xFF;
		g_eFades[iEntity][Fade_Color][1] = GetMessageData(MsgArg, 5) & 0xFF;
		g_eFades[iEntity][Fade_Color][2] = GetMessageData(MsgArg, 6) & 0xFF;
		g_eFades[iEntity][Fade_Alpha] = GetMessageData(MsgArg, 7) & 0xFF;
	}

	return HC_CONTINUE;
}

// A long menu is sent in parts, the title starts the first one
public OnTestMenu(const iMessage, const iDest, const iEntity)
{
	new szPart[192];
	GetMessageData(MsgArg, 4, szPart, charsmax(szPart));

	if (equal(szPart, "\r[\yKillFade", 13))
	{
		g_szMenu[0] = EOS;
	}

	add(g_szMenu, charsmax(g_szMenu), szPart);

	return HC_CONTINUE;
}

public kfd_show_pre(const id, const iVictim)
{
	g_iPre++;
	g_iPreId = id;
	g_iPreVictim = iVictim;
	return g_bCancel ? PLUGIN_HANDLED : PLUGIN_CONTINUE;
}

public kfd_show_post(const id, const iVictim)
{
	g_iPost++;
	g_iPostId = id;
	g_iPostVictim = iVictim;
}

// The engine sends nothing to fake clients, without the flag it treats the bot like a player.
// "z" is what AMX Mod X gives to everyone who is not in users.ini
stock CreatePlayer(const szName[], const TeamName:iTeam, const szFlags[] = "z")
{
	new id = CreateBot(szName, iTeam);
	set_entvar(id, var_flags, get_entvar(id, var_flags) & ~FL_FAKECLIENT);
	remove_user_flags(id);
	set_user_flags(id, read_flags(szFlags));
	return id;
}

stock CreateBot(const szName[], const TeamName:iTeam)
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

// Bots have no SteamID. This is what AMX Mod X calls when a player gets one
stock Authorize(const id, const szSteamId[])
{
	callfunc_begin("client_authorized", PLUGIN);
	callfunc_push_int(id);
	callfunc_push_str(szSteamId, false);
	callfunc_end();
}

// The game takes this flag away at every spawn, bots of the game and of bot plugins put it back
stock MakeFake(const id)
{
	set_entvar(id, var_flags, get_entvar(id, var_flags) | FL_FAKECLIENT);
}

// The damage of the game itself. Returns the number of fades that the killer got at once
stock Kill(const iKiller, const iVictim, const iInflictor = 0, const iDamageType = DMG_BULLET)
{
	if (!is_user_alive(iVictim))
	{
		rg_round_respawn(iVictim);
	}

	g_eFades[iKiller][Fade_Count] = g_iPre = g_iPost = 0;

	new iFrom = iInflictor ? iInflictor : iKiller;
	rg_multidmg_clear();
	rg_multidmg_add(iFrom, iVictim, 1000.0, iDamageType);
	rg_multidmg_apply(iFrom, iKiller);

	if (is_user_alive(iVictim))
	{
		Check(false, "the test could not kill %n", iVictim);
	}

	return g_eFades[iKiller][Fade_Count];
}

// 0 and MSG_ALL or MSG_BROADCAST for everyone
stock SendForeignFade(const id, const Float:flSeconds, const iAlpha = 255, const iDest = MSG_ONE)
{
	message_begin(iDest, get_user_msgid("ScreenFade"), .player = id);
	write_short(floatround(flSeconds * 4096));
	write_short(0);
	write_short(FFADE_IN);
	write_byte(255);
	write_byte(255);
	write_byte(255);
	write_byte(iAlpha);
	message_end();
	g_eFades[id][Fade_Count] = 0;
}

stock bool:HasMenu(const id, const iMenu)
{
	new iCurrent, iKeys;
	get_user_menu(id, iCurrent, iKeys);
	return iCurrent == iMenu;
}

stock CloseMenu(const id)
{
	show_menu(id, 0, "^n", 1);
}

// Returns the number of fades that the key has shown
stock Press(const id, const iNumber)
{
	new iMenu, iKeys;
	new iKey = iNumber ? iNumber - 1 : 9;
	get_user_menu(id, iMenu, iKeys);
	g_eFades[id][Fade_Count] = 0;

	if (!(iKeys & (1 << iKey)) || (iMenu != g_iMenuMain && iMenu != g_iMenuColors))
	{
		Check(false, "key %d is not in the open menu", iNumber);
		return 0;
	}

	CloseMenu(id);
	callfunc_begin(iMenu == g_iMenuMain ? "OnMainMenu" : "OnColorMenu", PLUGIN);
	callfunc_push_int(id);
	callfunc_push_int(iKey);
	callfunc_end();
	return g_eFades[id][Fade_Count];
}

stock bool:IsColor(const id, const iRed, const iGreen, const iBlue)
{
	return g_eFades[id][Fade_Color][0] == iRed && g_eFades[id][Fade_Color][1] == iGreen && g_eFades[id][Fade_Color][2] == iBlue;
}

stock bool:IsNear(const Float:flValue, const Float:flExpected)
{
	return floatabs(flValue - flExpected) < 0.002;
}

stock Check(const bool:bPassed, const szName[], any:...)
{
	new szText[192];
	vformat(szText, charsmax(szText), szName, 3);
	write_file(RESULTS, fmt("%s %s", bPassed ? "PASS" : "FAIL", szText));
}
