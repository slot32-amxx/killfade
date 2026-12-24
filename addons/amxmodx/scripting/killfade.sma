// KillFade: tints the screen of a player after a kill
// https://slot32-amxx.github.io/killfade/
//
// Copyright (c) 2026 Roman Kelesidis (belomaxorka)
// MIT License: https://github.com/slot32-amxx/killfade/blob/main/LICENSE

#include <amxmodx>
#include <nvault>
#include <reapi>
#include <slot32>
#include <killfade>

#pragma semicolon 1

#if S32_VERSION < 10300
	#error This plugin needs slot32.inc 1.3.0 or newer
#endif

new const PLUGIN_NAME[] = "KillFade";
new const PLUGIN_VERSION[] = "1.0.0";
new const PLUGIN_AUTHOR[] = "belomaxorka";

new const VAULT[] = "killfade";
new const MENU_MAIN[] = "KillFade Main";
new const MENU_COLORS[] = "KillFade Colors";

// Translations of the colors that the owner of the server adds. An update replaces killfade.txt, but not this file
new const OWN_DICTIONARY[] = "killfade_custom.txt";

const MAX_COLORS = 35;

enum ColorInfo
{
	Color_Name[16], // written to the vault
	Color_Text[48], // language key or the text itself
	Color_Red,
	Color_Green,
	Color_Blue
};

// Written to killfade.ini when there is no such file. There is no white: it looks like a flashbang
new const DEFAULT_COLORS[][ColorInfo] =
{
	{ "blue", "KFD_COLOR_BLUE", 0, 0, 200 },
	{ "cyan", "KFD_COLOR_CYAN", 0, 210, 255 },
	{ "green", "KFD_COLOR_GREEN", 0, 200, 60 },
	{ "yellow", "KFD_COLOR_YELLOW", 255, 220, 0 },
	{ "orange", "KFD_COLOR_ORANGE", 255, 120, 0 },
	{ "red", "KFD_COLOR_RED", 230, 0, 0 },
	{ "purple", "KFD_COLOR_PURPLE", 150, 0, 255 }
};

const OPACITY_STEP = 10;

// Flags of the ScreenFade message, shake.h of the game
const FADE_IN = 0x0000;
const FADE_OUT = 0x0001;
const FADE_STAYOUT = 0x0004;

// Seconds are sent as 4.12 fixed point numbers
const FADE_SECOND = 1 << 12;

// The second message comes a bit late: tasks run every 0.1 seconds, and the network adds its delay.
// The color stays for this time longer, or it would blink before it starts to disappear
const Float:FADE_MARGIN = 0.3;

const Float:FOREVER = 999999.0;
const TASK_DISAPPEAR = 53000;
const NOT_CHOSEN = -1;

enum PlayerInfo
{
	bool:Player_Off,
	Player_Color, // NOT_CHOSEN: kfd_color is used
	Player_Opacity, // NOT_CHOSEN: kfd_opacity is used
	Player_Page, // of the list of colors
	Player_SteamId[MAX_AUTHID_LENGTH], // empty: nothing to save the choice with
	Float:Player_BusyUntil // the screen shows a fade of the game or of another plugin
};

new g_ePlayers[MAX_PLAYERS + 1][PlayerInfo];
new g_eColors[MAX_COLORS][ColorInfo];
new g_iColors;

new g_iVault = INVALID_HANDLE;
new g_iMsgScreenFade;
new g_iForwardPre;
new g_iForwardPost;
new bool:g_bOwnMessage;

new g_szAccess[32];
new bool:g_bMenu;
new g_szColor[16];
new g_iOpacity;
new g_iMaxOpacity;
new Float:g_flAppear;
new Float:g_flHold;
new Float:g_flDisappear;
new g_iKeepDays;
new bool:g_bHideChat;

public plugin_natives()
{
	register_library(KFD_LIBRARY);
}

public plugin_init()
{
	register_plugin(PLUGIN_NAME, PLUGIN_VERSION, PLUGIN_AUTHOR);
	register_dictionary("common.txt");
	register_dictionary("killfade.txt");
	RegisterOwnDictionary();

	ReadColors();

	register_clcmd("fade", "CmdConsole");
	register_clcmd("say /fade", "CmdChat");
	register_clcmd("say_team /fade", "CmdChat");
	s32_menu_register(MENU_MAIN, "OnMainMenu");
	s32_menu_register(MENU_COLORS, "OnColorMenu");

	s32_init("kfd_tag", "KillFade");
	bind_pcvar_string(create_cvar("kfd_access", "t", _, "Flags from users.ini that allow the fade and its menu, any of them is enough. Empty or 0 for everyone"), g_szAccess, charsmax(g_szAccess));
	bind_pcvar_num(create_cvar("kfd_menu", "1", _, "Let players choose the color and the opacity with /fade. 0 turns the menu off, then everyone has kfd_color and kfd_opacity", true, 0.0, true, 1.0), g_bMenu);
	bind_pcvar_string(create_cvar("kfd_color", "blue", _, "Color for players who have not chosen it, a name from configs/killfade.ini"), g_szColor, charsmax(g_szColor));
	bind_pcvar_num(create_cvar("kfd_opacity", "30", _, "Opacity in percent for players who have not chosen it, not above kfd_max_opacity", true, 10.0, true, 80.0), g_iOpacity);
	bind_pcvar_num(create_cvar("kfd_max_opacity", "50", _, "Highest opacity in percent that players can choose", true, 10.0, true, 80.0), g_iMaxOpacity);
	bind_pcvar_float(create_cvar("kfd_fade_in", "0.1", _, "Seconds in which the color appears, 0 for at once", true, 0.0, true, 2.0), g_flAppear);
	bind_pcvar_float(create_cvar("kfd_hold", "0.1", _, "Seconds for which the color stays, 0 to start disappearing at once", true, 0.0, true, 2.0), g_flHold);
	bind_pcvar_float(create_cvar("kfd_fade_out", "0.4", _, "Seconds in which the color disappears, 0 for at once", true, 0.0, true, 2.0), g_flDisappear);
	bind_pcvar_num(create_cvar("kfd_keep_days", "90", _, "Days after the last visit for which the choice of a player is kept, 0 to keep it forever", true, 0.0, true, 3650.0), g_iKeepDays);
	bind_pcvar_num(create_cvar("kfd_hide_chat", "0", _, "Hide the message /fade of a player from the chat, the menu still opens. Other messages stay", true, 0.0, true, 1.0), g_bHideChat);
	AutoExecConfig(true, "killfade");

	RegisterHookChain(RG_CSGameRules_PlayerKilled, "OnPlayerKilled", true);
	g_iMsgScreenFade = get_user_msgid("ScreenFade");
	// The hook of the engine also sees the messages of other plugins, register_message() does not
	RegisterMessage(g_iMsgScreenFade, "OnScreenFade", true);

	g_iForwardPre = CreateMultiForward("kfd_show_pre", ET_STOP, FP_CELL, FP_CELL);
	g_iForwardPost = CreateMultiForward("kfd_show_post", ET_IGNORE, FP_CELL, FP_CELL);

	g_iVault = nvault_open(VAULT);

	if (g_iVault == INVALID_HANDLE)
	{
		log_amx("Cannot open the vault ^"%s^": the choice of the players is lost when they leave", VAULT);
	}
}

public OnConfigsExecuted()
{
	if (FindColor(g_szColor) == NOT_CHOSEN)
	{
		log_amx("kfd_color: there is no color ^"%s^" in killfade.ini, ^"%s^" is used", g_szColor, g_eColors[0][Color_Name]);
	}

	if (g_iVault != INVALID_HANDLE && g_iKeepDays > 0)
	{
		nvault_prune(g_iVault, 0, get_systime() - g_iKeepDays * 86400);
	}
}

public plugin_end()
{
	if (g_iVault != INVALID_HANDLE)
	{
		nvault_close(g_iVault);
	}
}

// Not in client_putinserver(): the SteamID may be known before it
public client_connect(id)
{
	ResetPlayer(id);
}

public client_disconnected(id)
{
	ResetPlayer(id);
}

public client_authorized(id, const szSteamId[])
{
	if (IsRealSteamId(szSteamId))
	{
		copy(g_ePlayers[id][Player_SteamId], charsmax(g_ePlayers[][Player_SteamId]), szSteamId);
		LoadPlayer(id);
	}
}

// The game does not know this command: without PLUGIN_HANDLED it answers "Unknown command".
// That is right when the menu is turned off
public CmdConsole(const id)
{
	if (!g_bMenu)
	{
		return PLUGIN_CONTINUE;
	}

	OpenMenu(id);
	return PLUGIN_HANDLED;
}

public CmdChat(const id)
{
	if (!g_bMenu)
	{
		return PLUGIN_CONTINUE;
	}

	OpenMenu(id);

	// HANDLED_MAIN hides the message, but lets other plugins see it
	return g_bHideChat ? PLUGIN_HANDLED_MAIN : PLUGIN_CONTINUE;
}

public OnMainMenu(const id, const iKey)
{
	if (iKey == S32_KEY_ZERO || !g_bMenu || !CheckAccess(id))
	{
		return PLUGIN_HANDLED;
	}

	switch (iKey)
	{
		case 0:
		{
			g_ePlayers[id][Player_Page] = GetColor(id) / S32_PAGE_ITEMS;
			ShowColorMenu(id);
			return PLUGIN_HANDLED;
		}
		case 1:
		{
			g_ePlayers[id][Player_Opacity] = GetNextOpacity(GetOpacity(id));
		}
		case 2:
		{
			g_ePlayers[id][Player_Off] = !g_ePlayers[id][Player_Off];
		}
	}

	ApplyChoice(id);
	ShowMainMenu(id);
	return PLUGIN_HANDLED;
}

public OnColorMenu(const id, const iKey)
{
	if (!g_bMenu || !CheckAccess(id))
	{
		return PLUGIN_HANDLED;
	}

	switch (iKey)
	{
		case S32_KEY_ZERO:
		{
			ShowMainMenu(id);
			return PLUGIN_HANDLED;
		}
		case S32_KEY_PREVIOUS:
		{
			g_ePlayers[id][Player_Page]--;
		}
		case S32_KEY_NEXT:
		{
			g_ePlayers[id][Player_Page]++;
		}
		default:
		{
			g_ePlayers[id][Player_Color] = g_ePlayers[id][Player_Page] * S32_PAGE_ITEMS + iKey;
			g_ePlayers[id][Player_Off] = false;
			ApplyChoice(id);
		}
	}

	ShowColorMenu(id);
	return PLUGIN_HANDLED;
}

// Not called for the victims of the planted bomb
public OnPlayerKilled(const iVictim, const iKiller)
{
	if (iKiller == iVictim || !is_user_alive(iKiller) || !IsEnemy(iVictim, iKiller))
	{
		return;
	}

	if (IsOff(iKiller) || !CanShowFade(iKiller) || !s32_has_access(iKiller, g_szAccess))
	{
		return;
	}

	new iResult;
	ExecuteForward(g_iForwardPre, iResult, iKiller, iVictim);

	if (iResult >= PLUGIN_HANDLED)
	{
		return;
	}

	ShowFade(iKiller);
	ExecuteForward(g_iForwardPost, iResult, iKiller, iVictim);
}

// Flashbangs, mp_fadetoblack, env_fade of the map and other plugins use the same message, and a new one replaces
// the old one. Remember how long their fade lasts to not give the sight back to a blinded player
public OnScreenFade(const iMessage, const iDest, const iEntity)
{
	if (g_bOwnMessage)
	{
		return;
	}

	new iDuration = GetMessageData(MsgArg, 1) & 0xFFFF;
	new iHold = GetMessageData(MsgArg, 2) & 0xFFFF;
	new iFlags = GetMessageData(MsgArg, 3);
	new iAlpha = GetMessageData(MsgArg, 7) & 0xFF;
	new Float:flUntil;

	// Without alpha it clears the screen, the game does it at every spawn
	if (iAlpha)
	{
		flUntil = (iFlags & FADE_STAYOUT) ? FOREVER : get_gametime() + float(iDuration + iHold) / FADE_SECOND;
	}

	if (1 <= iEntity <= MaxClients)
	{
		SetBusy(iEntity, flUntil);
		return;
	}

	for (new id = 1; id <= MaxClients; id++)
	{
		SetBusy(id, flUntil);
	}
}

public TaskDisappear(const iTask)
{
	new id = iTask - TASK_DISAPPEAR;

	if (is_user_connected(id))
	{
		SendFade(id, g_flDisappear, 0.0, FADE_IN);
	}
}

RegisterOwnDictionary()
{
	new szPath[PLATFORM_MAX_PATH];
	get_localinfo("amxx_datadir", szPath, charsmax(szPath));
	format(szPath, charsmax(szPath), "%s/lang/%s", szPath, OWN_DICTIONARY);

	// AMX Mod X writes an error to the log about a missing file
	if (file_exists(szPath))
	{
		register_dictionary(OWN_DICTIONARY);
	}
}

ResetPlayer(const id)
{
	remove_task(id + TASK_DISAPPEAR);

	g_ePlayers[id][Player_Off] = false;
	g_ePlayers[id][Player_Color] = NOT_CHOSEN;
	g_ePlayers[id][Player_Opacity] = NOT_CHOSEN;
	g_ePlayers[id][Player_Page] = 0;
	g_ePlayers[id][Player_SteamId][0] = EOS;
	g_ePlayers[id][Player_BusyUntil] = 0.0;
}

SetBusy(const id, const Float:flUntil)
{
	g_ePlayers[id][Player_BusyUntil] = flUntil;
	remove_task(id + TASK_DISAPPEAR);
}

bool:CheckAccess(const id)
{
	if (s32_has_access(id, g_szAccess))
	{
		return true;
	}

	s32_print(id, "%l", "NO_ACC_COM");
	return false;
}

bool:IsEnemy(const id, const iOther)
{
	return get_member(id, m_iTeam) != get_member(iOther, m_iTeam) || get_cvar_num("mp_freeforall");
}

OpenMenu(const id)
{
	if (!is_user_connected(id) || !CheckAccess(id))
	{
		return;
	}

	if (g_iVault == INVALID_HANDLE || !g_ePlayers[id][Player_SteamId][0])
	{
		s32_print(id, "%l", "KFD_NOT_SAVED");
	}

	ShowMainMenu(id);
}

ShowMainMenu(const id)
{
	s32_menu_start(id, PLUGIN_NAME, "%l", "KFD_MENU_TITLE");
	s32_menu_item(fmt("%l", "KFD_MENU_COLOR"), GetColorText(id, GetColor(id)));
	s32_menu_item(fmt("%l", "KFD_MENU_OPACITY"), fmt("%d%%", GetOpacity(id)));
	s32_menu_item(fmt("%l", "KFD_MENU_STATUS"), fmt("%l", g_ePlayers[id][Player_Off] ? "KFD_STATUS_OFF" : "KFD_STATUS_ON"));
	s32_menu_show(MENU_MAIN);
}

ShowColorMenu(const id)
{
	new iPages = (g_iColors + S32_PAGE_ITEMS - 1) / S32_PAGE_ITEMS;
	new iFirst = g_ePlayers[id][Player_Page] * S32_PAGE_ITEMS;
	new iChosen = GetColor(id);

	s32_menu_start(id, PLUGIN_NAME, "%l", "KFD_MENU_CHOOSE");
	s32_menu_pages(g_ePlayers[id][Player_Page], iPages);

	for (new i = iFirst; i < min(iFirst + S32_PAGE_ITEMS, g_iColors); i++)
	{
		s32_menu_item(GetColorText(id, i), .iState = i == iChosen ? S32_ITEM_CHOSEN : S32_ITEM_NORMAL);
	}

	// "8. Back" on the pages turns them, so "0" needs other words there
	s32_menu_show(MENU_COLORS, iPages > 1 ? "KFD_MENU_RETURN" : "BACK");
}

ApplyChoice(const id)
{
	SavePlayer(id);

	if (!IsOff(id) && CanShowFade(id))
	{
		ShowFade(id);
	}
}

// While the menu is turned off, nobody can change their choice, so it is not used. It stays in the vault
bool:IsOff(const id)
{
	return g_bMenu && g_ePlayers[id][Player_Off];
}

GetColor(const id)
{
	if (g_bMenu && g_ePlayers[id][Player_Color] != NOT_CHOSEN)
	{
		return g_ePlayers[id][Player_Color];
	}

	return max(FindColor(g_szColor), 0);
}

GetOpacity(const id)
{
	new iOpacity = g_bMenu && g_ePlayers[id][Player_Opacity] != NOT_CHOSEN ? g_ePlayers[id][Player_Opacity] : g_iOpacity;
	return min(iOpacity, g_iMaxOpacity);
}

GetColorText(const id, const iColor)
{
	new szText[48];

	if (!LookupLangKey(szText, charsmax(szText), g_eColors[iColor][Color_Text], id))
	{
		copy(szText, charsmax(szText), g_eColors[iColor][Color_Text]);
	}

	return szText;
}

FindColor(const szName[])
{
	for (new i = 0; i < g_iColors; i++)
	{
		if (equali(szName, g_eColors[i][Color_Name]))
		{
			return i;
		}
	}

	return NOT_CHOSEN;
}

ReadColors()
{
	new szPath[PLATFORM_MAX_PATH], szLine[192], iLine;
	get_localinfo("amxx_configsdir", szPath, charsmax(szPath));
	add(szPath, charsmax(szPath), "/killfade.ini");

	if (!file_exists(szPath))
	{
		CreateColors(szPath);
	}

	new iFile = fopen(szPath, "rt");

	while (iFile && fgets(iFile, szLine, charsmax(szLine)))
	{
		iLine++;

		// Notepad may put this mark at the start of the file
		if (iLine == 1)
		{
			replace_string(szLine, charsmax(szLine), "^xEF^xBB^xBF", "");
		}

		trim(szLine);

		if (szLine[0] && szLine[0] != ';')
		{
			AddColor(szLine, iLine);
		}
	}

	if (iFile)
	{
		fclose(iFile);
	}

	if (!g_iColors)
	{
		log_amx("There are no colors in killfade.ini, the usual ones are used");

		for (new i = 0; i < sizeof(DEFAULT_COLORS); i++)
		{
			g_eColors[g_iColors++] = DEFAULT_COLORS[i];
		}
	}
}

// name = red green blue text
AddColor(const szLine[], const iLine)
{
	new szName[32], szRest[160], szPart[3][8], aColor[3], bool:bValid = true;
	strtok2(szLine, szName, charsmax(szName), szRest, charsmax(szRest), '=', TRIM_FULL);

	for (new i = 0; i < 3; i++)
	{
		strtok2(szRest, szPart[i], charsmax(szPart[]), szRest, charsmax(szRest), ' ', TRIM_FULL);
		aColor[i] = str_to_num(szPart[i]);
		bValid = bValid && is_str_num(szPart[i]) && 0 <= aColor[i] <= 255;
	}

	if (!bValid || !IsColorName(szName))
	{
		log_amx("killfade.ini, line %d is skipped: it has to look like ^"pink = 255 105 180 Pink^", the name up to 15 letters a-z, digits or _", iLine);
		return;
	}

	if (FindColor(szName) != NOT_CHOSEN)
	{
		log_amx("killfade.ini, line %d is skipped: the color ^"%s^" is already there", iLine, szName);
		return;
	}

	if (g_iColors == MAX_COLORS)
	{
		log_amx("killfade.ini, line %d is skipped: there can be %d colors", iLine, MAX_COLORS);
		return;
	}

	copy(g_eColors[g_iColors][Color_Name], charsmax(g_eColors[][Color_Name]), szName);
	copy(g_eColors[g_iColors][Color_Text], charsmax(g_eColors[][Color_Text]), szRest[0] ? szRest : szName);
	g_eColors[g_iColors][Color_Red] = aColor[0];
	g_eColors[g_iColors][Color_Green] = aColor[1];
	g_eColors[g_iColors][Color_Blue] = aColor[2];
	g_iColors++;
}

// The name is written to the vault with spaces around it
bool:IsColorName(const szName[])
{
	new i;

	while (szName[i] == '_' || 'a' <= szName[i] <= 'z' || isdigit(szName[i]))
	{
		i++;
	}

	return i && !szName[i] && i <= charsmax(g_eColors[][Color_Name]);
}

CreateColors(const szPath[])
{
	new iFile = fopen(szPath, "wt");

	if (!iFile)
	{
		return;
	}

	fputs(iFile, "; Colors in the menu of KillFade, in this order. Changes take effect after a map change.^n;^n");
	fputs(iFile, "; name = red green blue text^n;^n");
	fputs(iFile, "; name: up to 15 letters a-z, digits or _. The choice of the players is saved with it: a new name is a new color^n");
	fputs(iFile, "; red green blue: from 0 to 255^n");
	fputs(iFile, "; text: what players see. A text as it is or a language key^n;^n");
	fputs(iFile, "; Write your own language keys to data/lang/killfade_custom.txt, an update does not touch that file^n");
	fputs(iFile, "; Example: pink = 255 105 180 Pink^n^n");

	for (new i = 0; i < sizeof(DEFAULT_COLORS); i++)
	{
		fprintf(iFile, "%s = %d %d %d %s^n", DEFAULT_COLORS[i][Color_Name], DEFAULT_COLORS[i][Color_Red], DEFAULT_COLORS[i][Color_Green], DEFAULT_COLORS[i][Color_Blue], DEFAULT_COLORS[i][Color_Text]);
	}

	fclose(iFile);
}

GetNextOpacity(const iOpacity)
{
	return iOpacity >= g_iMaxOpacity ? OPACITY_STEP : min((iOpacity / OPACITY_STEP + 1) * OPACITY_STEP, g_iMaxOpacity);
}

bool:CanShowFade(const id)
{
	// The engine drops messages to fake clients
	return !(get_entvar(id, var_flags) & FL_FAKECLIENT) && g_ePlayers[id][Player_BusyUntil] <= get_gametime();
}

ShowFade(const id)
{
	remove_task(id + TASK_DISAPPEAR);

	// One message can either make the color appear or make it disappear
	if (g_flAppear <= 0.0)
	{
		SendFade(id, g_flDisappear, g_flHold, FADE_IN);
		return;
	}

	if (g_flDisappear <= 0.0)
	{
		SendFade(id, g_flAppear, g_flHold, FADE_OUT);
		return;
	}

	SendFade(id, g_flAppear, g_flHold + FADE_MARGIN, FADE_OUT);
	set_task(g_flAppear + g_flHold, "TaskDisappear", id + TASK_DISAPPEAR);
}

SendFade(const id, const Float:flDuration, const Float:flHold, const iFlags)
{
	new iColor = GetColor(id);

	g_bOwnMessage = true;
	message_begin(MSG_ONE_UNRELIABLE, g_iMsgScreenFade, .player = id);
	// Not 0: the client divides by it
	write_short(max(floatround(flDuration * FADE_SECOND), 1));
	write_short(floatround(flHold * FADE_SECOND));
	write_short(iFlags);
	write_byte(g_eColors[iColor][Color_Red]);
	write_byte(g_eColors[iColor][Color_Green]);
	write_byte(g_eColors[iColor][Color_Blue]);
	write_byte(GetOpacity(id) * 255 / 100);
	message_end();
	g_bOwnMessage = false;
}

// STEAM_ID_LAN, STEAM_ID_PENDING, BOT, HLTV and the like are shared by many players
bool:IsRealSteamId(const szSteamId[])
{
	if (!equal(szSteamId, "STEAM_", 6) && !equal(szSteamId, "VALVE_", 6))
	{
		return false;
	}

	// STEAM_0:1:23
	return isdigit(szSteamId[6]) && szSteamId[7] == ':' && isdigit(szSteamId[8]) && szSteamId[9] == ':' && str_to_num(szSteamId[10]) != 0;
}

LoadPlayer(const id)
{
	if (g_iVault == INVALID_HANDLE)
	{
		return;
	}

	new szValue[32], iTime;

	if (!nvault_lookup(g_iVault, g_ePlayers[id][Player_SteamId], szValue, charsmax(szValue), iTime))
	{
		return;
	}

	new szColor[16], szOpacity[8], szOff[4];
	parse(szValue, szColor, charsmax(szColor), szOpacity, charsmax(szOpacity), szOff, charsmax(szOff));

	// A wrong part keeps its default value, the others are used
	g_ePlayers[id][Player_Color] = FindColor(szColor);

	new iOpacity = str_to_num(szOpacity);

	if (OPACITY_STEP <= iOpacity <= 100)
	{
		g_ePlayers[id][Player_Opacity] = iOpacity;
	}

	g_ePlayers[id][Player_Off] = bool:equal(szOff, "off");

	if (plugin_flags() & AMX_FLAG_DEBUG)
	{
		new szUsed[32];
		FormatChoice(id, szUsed, charsmax(szUsed));

		if (!equal(szUsed, szValue))
		{
			log_amx("Wrong choice in the vault for %s: ^"%s^", used as ^"%s^"", g_ePlayers[id][Player_SteamId], szValue, szUsed);
		}
	}

	// The days of kfd_keep_days are counted from the last visit
	nvault_touch(g_iVault, g_ePlayers[id][Player_SteamId]);
}

SavePlayer(const id)
{
	if (g_iVault == INVALID_HANDLE || !g_ePlayers[id][Player_SteamId][0])
	{
		return;
	}

	new szValue[32];
	FormatChoice(id, szValue, charsmax(szValue));
	nvault_set(g_iVault, g_ePlayers[id][Player_SteamId], szValue);
}

// "blue 30 on". A color or an opacity that is not chosen is "-"
FormatChoice(const id, szValue[], const iLength)
{
	new iColor = g_ePlayers[id][Player_Color], iOpacity = g_ePlayers[id][Player_Opacity];
	new szColor[16] = "-", szOpacity[8] = "-";

	if (iColor != NOT_CHOSEN)
	{
		copy(szColor, charsmax(szColor), g_eColors[iColor][Color_Name]);
	}

	if (iOpacity != NOT_CHOSEN)
	{
		num_to_str(iOpacity, szOpacity, charsmax(szOpacity));
	}

	formatex(szValue, iLength, "%s %s %s", szColor, szOpacity, g_ePlayers[id][Player_Off] ? "off" : "on");
}
