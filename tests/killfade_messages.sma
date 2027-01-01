// Checks the messages to the players and the tag before them.
// AMX Mod X never sends a message to a bot, so the source of the plugin is compiled into this test and they are caught here.
// Nothing else differs from the release. Starts after killfade_settings.sma and stops the server
#include "killfade_util.inc"

#define is_user_bot(%1) (!is_user_connected(%1))
#define client_print_color CatchChat
#define log_amx CatchLog
#define plugin_init StartPlugin
#define plugin_natives SkipNatives

// This directory is an include path of the compiler, see ci/plugin.sh
#include "../addons/amxmodx/scripting/killfade.sma"

#undef plugin_init

new g_iPlayer;
new g_iMessages, g_iReader;
new g_szMessage[192];

public plugin_init()
{
	register_plugin("KillFade Messages Test", "1.0.0", "belomaxorka");

	new szMap[32];
	get_mapname(szMap, charsmax(szMap));

	if (equal(szMap, "de_nuke"))
	{
		// Both would answer the same commands
		pause("ac", "killfade.amxx");
		StartPlugin();
		StartUtil();
		set_task(3.0, "TestStart");
	}
}

public TestStart()
{
	g_iPlayer = CreatePlayer("Player", TEAM_CT);
	set_cvar_string("kfd_access", "");
	TestTag();
	TestNotSaved();
	TestNoAccess();
	write_file(RESULTS, "DONE");
	server_cmd("quit");
}

TestTag()
{
	new szTag[32], iWrong;
	get_cvar_string("kfd_tag", szTag, charsmax(szTag));
	Check(bool:equal(szTag, "KillFade"), "kfd_tag is the name of the plugin by default (%s)", szTag);

	for (new iCase = 0; iCase < 4; iCase++)
	{
		new szOwn[16], szShared[16], szExpected[192];
		copy(szOwn, charsmax(szOwn), (iCase & 1) ? "Own" : "");
		copy(szShared, charsmax(szShared), (iCase & 2) ? "Shared" : "");
		set_cvar_string("kfd_tag", szOwn);
		copy(g_szS32SharedTag, charsmax(g_szS32SharedTag), szShared);
		formatex(szExpected, charsmax(szExpected), "%s^3%L", (iCase & 2) ? "^1[^4Shared^1] " : (iCase & 1) ? "^1[^4Own^1] " : "", g_iPlayer, "KFD_NOT_SAVED");

		g_iMessages = 0;
		CmdConsole(g_iPlayer);

		if (g_iMessages != 1 || !equal(g_szMessage, szExpected))
		{
			iWrong++;
			Check(false, "tag: kfd_tag ^"%s^", chat_tag ^"%s^": %s", szOwn, szShared, g_szMessage);
		}
	}

	Check(!iWrong, "4 combinations of kfd_tag and chat_tag");
	// The other checks compare the messages without a tag
	set_cvar_string("kfd_tag", "");
	g_szS32SharedTag[0] = EOS;
}

TestNotSaved()
{
	Check(IsTold("CmdConsole", "KFD_NOT_SAVED") && HasMenu(g_iPlayer, g_iMenuMain), "without a SteamID the player is told that the choice is not kept, the menu opens");
	Check(IsTold("CmdChat", "KFD_NOT_SAVED"), "the same for /fade");
	Check(IsTold("OnMainMenu", "", 1), "but not again after every key");

	set_user_info(g_iPlayer, "lang", "ru");
	Check(IsTold("CmdConsole", "KFD_NOT_SAVED") && contain(g_szMessage, "Without") == -1, "in the language of the player");
	set_user_info(g_iPlayer, "lang", "en");

	client_authorized(g_iPlayer, "STEAM_0:1:500");
	Check(IsTold("CmdConsole", "") && HasMenu(g_iPlayer, g_iMenuMain), "no message with a SteamID");

	new iVault = g_iVault;
	g_iVault = INVALID_HANDLE;
	Check(IsTold("CmdConsole", "KFD_NOT_SAVED"), "a message with a SteamID too if the vault could not be opened");
	g_iVault = iVault;
}

TestNoAccess()
{
	set_cvar_string("kfd_access", "t");
	Check(IsTold("CmdConsole", "NO_ACC_COM") && !HasMenu(g_iPlayer, g_iMenuMain), "without access the player is told why no menu opens");
	Check(IsTold("CmdChat", "NO_ACC_COM") && !HasMenu(g_iPlayer, g_iMenuMain), "the same for /fade");
	Check(IsTold("OnMainMenu", "NO_ACC_COM", 1) && IsTold("OnColorMenu", "NO_ACC_COM", 1), "and for a menu that was open when the flag was lost");
	Check(IsTold("OnMainMenu", "", S32_KEY_ZERO), "it can be closed without a message");

	g_iMessages = 0;
	OnPlayerKilled(CreatePlayer("Enemy", TEAM_TERRORIST), g_iPlayer);
	Check(!g_iMessages, "a kill without access gives no message");

	set_cvar_num("kfd_menu", 0);
	Check(IsTold("CmdConsole", "") && IsTold("CmdChat", "") && IsTold("OnMainMenu", "", 1), "kfd_menu 0: no message at all");
}

// Calls a function of the plugin. An empty key means that there must be no message
bool:IsTold(const szFunction[], const szKey[], const iKey = 0)
{
	CloseMenu(g_iPlayer);
	g_iMessages = 0;

	callfunc_begin(szFunction);
	callfunc_push_int(g_iPlayer);

	if (equal(szFunction, "On", 2))
	{
		callfunc_push_int(iKey);
	}

	callfunc_end();

	if (!szKey[0])
	{
		return !g_iMessages;
	}

	// Not fmt(): it gives bytes above 127 another sign, and equal() compares cells
	new szExpected[192];
	formatex(szExpected, charsmax(szExpected), "^3%L", g_iPlayer, szKey);
	return g_iMessages == 1 && g_iReader == g_iPlayer && equal(g_szMessage, szExpected);
}

stock CatchChat(const id, const iSender, const szFormat[], any:...)
{
	#pragma unused iSender
	vformat(g_szMessage, charsmax(g_szMessage), szFormat, 4);
	g_iReader = id;
	g_iMessages++;
}

stock CatchLog(const szFormat[], any:...)
{
	#pragma unused szFormat
}
