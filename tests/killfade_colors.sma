// Checks the default color, the menu that is turned off and the colors of the server owner. Starts after killfade_maps.sma
#include "killfade_util.inc"
#include <nvault>

#pragma semicolon 1

new const MAPS[][] = { "de_aztec", "cs_italy", "de_inferno" };
new const COLORS_FILE[] = "addons/amxmodx/configs/killfade.ini";
new const CONFIG[] = "addons/amxmodx/configs/plugins/killfade.cfg";
new const DICTIONARY[] = "addons/amxmodx/data/lang/killfade_custom.txt";

new const LONG_TEXT[] = "A text of the owner with more than 47 bytes in it, so its end is cut";
const TEXT_BYTES = 47;

// The plugin takes 191 bytes of a line
new const LONG_LINES[] = { 190, 191, 192, 382 };
// Of killfade.ini that is written for cs_italy
const FIRST_WRONG_LINE = 11;
const LAST_WRONG_LINE = 20;
const TWICE_LINE = 21;

new g_iMap = -1;
new g_iKiller, g_iEnemy;
new g_iChat, g_iUnknown;

public plugin_init()
{
	register_plugin("KillFade Colors Test", "1.0.0", "belomaxorka");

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
		RegisterHookChain(RG_SendSayMessage, "OnSay");
		register_message(get_user_msgid("TextMsg"), "OnTextMsg");
	}
}

public OnConfigsExecuted()
{
	if (g_iMap != -1)
	{
		set_task(0.5, "TestMap");
	}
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

// The files for the next map
public plugin_end()
{
	if (g_iMap == 0)
	{
		delete_file(COLORS_FILE);
		// With the mark of Notepad at the start
		write_file(COLORS_FILE, "^xEF;^xBB;^xBF;blue = 0 0 200 KFD_COLOR_BLUE");
		write_file(COLORS_FILE, "; a comment");
		WriteLongLines();
		write_file(COLORS_FILE, "pink = 255 105 180 KFD_COLOR_PINK");
		write_file(COLORS_FILE, "  lime=10  250   10    Лайм яркий  ");
		write_file(COLORS_FILE, "plain_1 = 1 2 3");
		// All of these are wrong
		write_file(COLORS_FILE, "bright = 256 0 0 Text");
		write_file(COLORS_FILE, "minus = -1 0 0 Text");
		write_file(COLORS_FILE, "short = 1 2 Text");
		write_file(COLORS_FILE, "Big = 1 2 3 Text");
		write_file(COLORS_FILE, "two words = 1 2 3 Text");
		write_file(COLORS_FILE, "sixteen_letters_ = 1 2 3 Text");
		write_file(COLORS_FILE, "- = 1 2 3 Text");
		write_file(COLORS_FILE, "= 1 2 3 Text");
		write_file(COLORS_FILE, "nothing");
		write_file(COLORS_FILE, "%s%n%d = 1 2 3 %s%n");
		write_file(COLORS_FILE, "blue = 9 9 9 Twice");

		for (new i = 1; i <= 40; i++)
		{
			// These seven are the third page: a text that is too long, with "8" and "9" under it
			if (11 <= i <= 17)
			{
				write_file(COLORS_FILE, fmt("n%d = %d 0 0 %s", i, i, LONG_TEXT));
			}
			else
			{
				write_file(COLORS_FILE, fmt("n%d = %d 0 0 Color %d%%", i, i, i));
			}
		}

		write_file(DICTIONARY, "[en]^nKFD_COLOR_PINK = Pink color^n^n[ru]^nKFD_COLOR_PINK = Розовый");
	}
	else if (g_iMap == 1)
	{
		delete_file(COLORS_FILE);
		write_file(COLORS_FILE, "nothing useful");
	}
	else if (g_iMap == 2)
	{
		// A config of version 1.0.0, the removed setting stands before another one
		delete_file(CONFIG);
		write_file(CONFIG, "kfd_access ^"t^"");
		write_file(CONFIG, "kfd_hide_chat ^"1^"");
		write_file(CONFIG, "kfd_opacity ^"20^"");
	}
}

// Whatever stands at the end of a long line must not be read as a line of its own
WriteLongLines()
{
	new iFile = fopen(COLORS_FILE, "at");
	fputs(iFile, "; ");

	for (new i = 0; i < 120; i++)
	{
		fputs(iFile, "ж");
	}

	fputs(iFile, "^n");

	for (new i = 0; i < sizeof(LONG_LINES); i++)
	{
		for (new iByte = 0; iByte < LONG_LINES[i]; iByte++)
		{
			fputs(iFile, ";");
		}

		fputs(iFile, "tail = 7 7 7 Tail^n");
	}

	fclose(iFile);
}

public TestMap()
{
	g_iKiller = CreatePlayer("Killer", TEAM_CT);
	g_iEnemy = CreatePlayer("Enemy", TEAM_TERRORIST);

	switch (g_iMap)
	{
		case 0: TestDefaults();
		case 1: TestOwnColors();
		case 2: TestBrokenColors();
	}
}

TestDefaults()
{
	new szLine[96], bool:bFound;

	for (new iLine = 0; read_file(COLORS_FILE, iLine, szLine, charsmax(szLine)); iLine++)
	{
		bFound = bFound || equal(szLine, "blue = 0 0 200 KFD_COLOR_BLUE");
	}

	Check(bFound, "killfade.ini is created with the usual colors");

	set_cvar_string("kfd_color", "red");
	set_cvar_num("kfd_opacity", 20);
	Check(Kill(g_iKiller, g_iEnemy) == 1 && IsColor(g_iKiller, 230, 0, 0) && g_eFades[g_iKiller][Fade_Alpha] == 51, "kfd_color and kfd_opacity are for those who have not chosen");
	set_cvar_string("kfd_color", "GREEN");
	Kill(g_iKiller, g_iEnemy);
	Check(IsColor(g_iKiller, 0, 200, 60), "kfd_color may be in capital letters");
	set_cvar_string("kfd_color", "nope");
	Kill(g_iKiller, g_iEnemy);
	Check(IsColor(g_iKiller, 0, 0, 200), "the first color is used for a wrong kfd_color");
	set_cvar_string("kfd_color", "red");

	// Only the opacity is chosen: the color follows the setting
	Authorize(g_iKiller, "STEAM_0:1:300");
	amxclient_cmd(g_iKiller, "fade");
	Press(g_iKiller, 2);
	Check(IsValue("STEAM_0:1:300", "- 30 on") && IsColor(g_iKiller, 230, 0, 0), "a choice of the opacity does not fix the color");
	set_cvar_string("kfd_color", "cyan");
	Kill(g_iKiller, g_iEnemy);
	Check(IsColor(g_iKiller, 0, 210, 255) && g_eFades[g_iKiller][Fade_Alpha] == 76, "a new kfd_color works for those who have chosen the opacity only");

	Press(g_iKiller, 1);
	Press(g_iKiller, 4);
	Check(IsValue("STEAM_0:1:300", "yellow 30 on"), "then the color is chosen too");

	CloseMenu(g_iKiller);
	g_iChat = 0;
	amxclient_cmd(g_iKiller, "say", "hello /fade");
	Check(g_iChat == 1 && !HasMenu(g_iKiller, g_iMenuMain), "/fade inside of another message opens nothing");
	// The flood protection of the game would stop the next message
	set_task(1.5, "TestMenuOff");
}

public TestMenuOff()
{
	new iOff = CreatePlayer("Off", TEAM_CT);
	Authorize(iOff, "STEAM_0:1:301");
	amxclient_cmd(iOff, "fade");
	Press(iOff, 3);
	Check(Kill(iOff, g_iEnemy) == 0, "a player has turned the fade off");
	CloseMenu(g_iKiller);
	amxclient_cmd(g_iKiller, "fade");

	set_cvar_num("kfd_menu", 0);
	Check(Press(g_iKiller, 2) == 0 && !HasMenu(g_iKiller, g_iMenuMain) && IsValue("STEAM_0:1:300", "yellow 30 on"), "kfd_menu 0: a menu that is already open does nothing");

	g_iUnknown = g_iChat = 0;
	amxclient_cmd(g_iKiller, "fade");
	Check(!HasMenu(g_iKiller, g_iMenuMain) && g_iUnknown == 1, "kfd_menu 0: fade is an unknown command");
	amxclient_cmd(g_iKiller, "say", "/fade");
	Check(!HasMenu(g_iKiller, g_iMenuMain) && g_iChat == 1, "kfd_menu 0: /fade is an ordinary message");

	Check(Kill(g_iKiller, g_iEnemy) == 1 && IsColor(g_iKiller, 0, 210, 255) && g_eFades[g_iKiller][Fade_Alpha] == 51, "kfd_menu 0: the color and the opacity of the server are used");
	Check(Kill(iOff, g_iEnemy) == 1 && IsColor(iOff, 0, 210, 255), "kfd_menu 0: also for a player who has turned the fade off");
	Check(IsValue("STEAM_0:1:300", "yellow 30 on") && IsValue("STEAM_0:1:301", "- - off"), "kfd_menu 0: the choices stay in the vault");

	set_cvar_num("kfd_menu", 1);
	Check(Kill(g_iKiller, g_iEnemy) == 1 && IsColor(g_iKiller, 255, 220, 0) && Kill(iOff, g_iEnemy) == 0, "with the menu the choices are back");
	server_cmd("changelevel cs_italy");
}

TestOwnColors()
{
	Authorize(g_iKiller, "STEAM_0:1:300");
	Check(Kill(g_iKiller, g_iEnemy) == 1 && IsColor(g_iKiller, 0, 0, 200) && g_eFades[g_iKiller][Fade_Alpha] == 76, "a chosen color that was removed becomes kfd_color, the opacity stays");
	Check(IsValue("STEAM_0:1:300", "yellow 30 on"), "and is remembered in case it comes back");

	amxclient_cmd(g_iKiller, "fade");
	Press(g_iKiller, 1);
	CheckMenu("\r[\yKillFade\r]\w Choose a color\R1/5^n^n\r1.\y blue^n\r2.\w Pink color^n\r3.\w Лайм яркий^n\r4.\w plain_1^n\r5.\w Color 1%^n\r6.\w Color 2%^n\r7.\w Color 3%^n^n\d8. Back^n\r9.\w More^n\r0.\w Main menu",
		"own colors: a key, a text and a name, the wrong lines are skipped, 35 colors are read");

	TestLineNumbers();
	Check(Press(g_iKiller, 2) == 1 && IsColor(g_iKiller, 255, 105, 180) && IsValue("STEAM_0:1:300", "pink 30 on"), "an own color is shown and saved");
	Check(Press(g_iKiller, 3) == 1 && IsColor(g_iKiller, 10, 250, 10), "extra spaces in the file do no harm");

	set_user_info(g_iKiller, "lang", "ru");
	Press(g_iKiller, 2);
	Check(HasText("Розовый"), "the own key is in the language of the player");
	set_user_info(g_iKiller, "lang", "en");

	Check(Press(g_iKiller, 9) == 0 && contain(g_szMenu, "\R2/5") != -1, "9 opens the next page and shows no fade");
	Check(Press(g_iKiller, 7) == 1 && IsColor(g_iKiller, 10, 0, 0), "the last item of the second page is the right color");
	Press(g_iKiller, 8);
	Check(contain(g_szMenu, "\R1/5") != -1, "8 goes back");
	Press(g_iKiller, 0);
	Check(HasMenu(g_iKiller, g_iMenuMain) && contain(g_szMenu, "Color 10%") != -1, "0 opens the main menu, it shows the own color");
	Press(g_iKiller, 1);
	Check(contain(g_szMenu, "\R2/5") != -1 && contain(g_szMenu, "\r7.\y Color 10%") != -1, "the list opens on the page with the chosen color");

	Press(g_iKiller, 9);
	TestLongestMenu();
	Press(g_iKiller, 9);
	Press(g_iKiller, 9);
	Check(contain(g_szMenu, "\R5/5") != -1 && contain(g_szMenu, "\d9. More") != -1, "there is nothing after the last page");
	Check(Press(g_iKiller, 7) == 1 && IsColor(g_iKiller, 31, 0, 0) && IsValue("STEAM_0:1:300", "n31 30 on"), "the 35th color works");

	set_cvar_string("kfd_color", "pink");
	rg_round_respawn(g_iEnemy);
	Kill(g_iEnemy, g_iKiller);
	Check(IsColor(g_iEnemy, 255, 105, 180), "kfd_color can be an own color");

	server_cmd("changelevel de_inferno");
}

// The numbers in the log are those that the server owner sees in an editor
TestLineNumbers()
{
	new bool:bRight = true;

	for (new iLine = 1; iLine <= TWICE_LINE; iLine++)
	{
		if (CountInLog(fmt("killfade.ini, line %d is skipped: it has to look", iLine)) != (FIRST_WRONG_LINE <= iLine <= LAST_WRONG_LINE ? 1 : 0))
		{
			bRight = false;
			Check(false, "line %d of killfade.ini in the log", iLine);
		}
	}

	Check(bRight && CountInLog(fmt("killfade.ini, line %d is skipped: the color ^"blue^"", TWICE_LINE)) == 1, "the wrong lines are named with their numbers, long lines before them do no harm");
}

CountInLog(const szText[])
{
	new szPath[64], szFile[64], szLine[256], iCount;
	get_localinfo("amxx_logs", szPath, charsmax(szPath));
	new iDirectory = open_dir(szPath, szFile, charsmax(szFile));

	if (!iDirectory)
	{
		return 0;
	}

	do
	{
		new iFile = szFile[0] == 'L' ? fopen(fmt("%s/%s", szPath, szFile), "rt") : 0;

		while (iFile && fgets(iFile, szLine, charsmax(szLine)))
		{
			iCount += contain(szLine, szText) != -1 ? 1 : 0;
		}

		if (iFile)
		{
			fclose(iFile);
		}
	}
	while (next_file(iDirectory, szFile, charsmax(szFile)));

	close_dir(iDirectory);
	return iCount;
}

// Seven texts that are as long as they can be, both keys that turn the pages, and the longest words of all languages.
// slot32.inc cuts what does not fit into its buffer, so the item "0" would be gone
TestLongestMenu()
{
	new szText[TEXT_BYTES + 1], szLanguage[3], szLongest[3], iLongest, iLanguages = get_langsnum(), iWrong;
	copy(szText, charsmax(szText), LONG_TEXT);

	for (new i = 0; i < iLanguages; i++)
	{
		get_lang(i, szLanguage);
		set_user_info(g_iKiller, "lang", szLanguage);
		// The second page and back, this shows the menu again
		Press(g_iKiller, 8);
		Press(g_iKiller, 9);

		new bool:bRight = contain(g_szMenu, "\R3/5") != -1 && HasText(fmt("^n\r0.\w %L", g_iKiller, "KFD_MENU_RETURN"));

		for (new iItem = 1; iItem <= 7; iItem++)
		{
			bRight = bRight && contain(g_szMenu, fmt("\r%d.\w %s^n", iItem, szText)) != -1;
		}

		if (!bRight)
		{
			iWrong++;
			Check(false, "the longest menu in the language %s: %d bytes", szLanguage, strlen(g_szMenu));
		}

		if (strlen(g_szMenu) > iLongest)
		{
			iLongest = strlen(g_szMenu);
			szLongest = szLanguage;
		}
	}

	set_user_info(g_iKiller, "lang", "en");
	Check(iLanguages > 1 && !iWrong, "seven texts of %d bytes fit into the menu in %d languages, the longest one is %s with %d bytes", TEXT_BYTES, iLanguages, szLongest, iLongest);
}

TestBrokenColors()
{
	Check(Kill(g_iKiller, g_iEnemy) == 1 && IsColor(g_iKiller, 0, 0, 200), "without a single right line the usual colors are used");
	amxclient_cmd(g_iKiller, "fade");
	Press(g_iKiller, 1);
	Check(Press(g_iKiller, 7) == 1 && IsColor(g_iKiller, 150, 0, 255) && contain(g_szMenu, "\R") == -1, "all seven, without pages");

	// Goes on in killfade_settings.sma
	server_cmd("changelevel cs_assault");
}

CheckMenu(const szExpected[], const szName[])
{
	new bool:bSame = HasText(szExpected) && strlen(szExpected) == strlen(g_szMenu);
	Check(bSame, "%s", szName);

	if (!bSame)
	{
		write_file(RESULTS, g_szMenu);
	}
}

// Compares bytes: the natives compare cells, and the same letter may have another sign in a string of the compiler
bool:HasText(const szText[])
{
	for (new iStart = 0; g_szMenu[iStart]; iStart++)
	{
		new i;

		while (szText[i] && (szText[i] & 0xFF) == (g_szMenu[iStart + i] & 0xFF))
		{
			i++;
		}

		if (!szText[i])
		{
			return true;
		}
	}

	return false;
}

bool:IsValue(const szSteamId[], const szExpected[])
{
	new szValue[32];
	nvault_get(nvault_open("killfade"), szSteamId, szValue, charsmax(szValue));
	return bool:equal(szValue, szExpected);
}
