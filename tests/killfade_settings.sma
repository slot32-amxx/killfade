// Goes through the combinations of the settings and compares each with what players should get according to the README.
// Starts after killfade_colors.sma, goes on in killfade_messages.sma
#include "killfade_util.inc"
#include <nvault>

#pragma semicolon 1

const PER_FRAME = 120;
const TASK_DISAPPEAR = 53000;

new const ACCESS[][] = { "", "0", "t", "mt" };
new const FLAGS[][] = { "z", "t" }; // without flags and with one that the last two let in
new const CHOSEN_COLORS[][] = { "-", "red", "gone" }; // the last one is not in killfade.ini
new const CHOSEN_OPACITIES[][] = { "-", "20", "70" };
new const DEFAULT_COLORS[][] = { "cyan", "nope" };
new const DEFAULT_OPACITIES[] = { 10, 80 };
new const LIMITS[] = { 10, 50, 80 };
new const Float:TIMES[] = { 0.0, 0.1, 0.5, 2.0 };

new bool:g_bActive;
new g_iPlayer, g_iEnemy;
new g_iCase, g_iWrong;

public plugin_init()
{
	register_plugin("KillFade Settings Test", "1.0.0", "belomaxorka");

	new szMap[32];
	get_mapname(szMap, charsmax(szMap));

	if (equal(szMap, "cs_assault"))
	{
		g_bActive = true;
		StartUtil();
	}
}

public OnConfigsExecuted()
{
	if (g_bActive)
	{
		set_task(0.5, "TestStart");
	}
}

public TestStart()
{
	g_iPlayer = CreatePlayer("Player", TEAM_CT);
	g_iEnemy = CreatePlayer("Enemy", TEAM_TERRORIST);
	TestOldConfig();
	TestCommands();
	TestOpacitySteps();
	TestTimes();
	TestKeepDays();
	TestChoices();
}

// killfade_colors.sma has left a config of version 1.0.0 for this map
TestOldConfig()
{
	new iFlagged = CreatePlayer("Flagged", TEAM_CT, "t");
	Check(Kill(g_iPlayer, g_iEnemy) == 0, "an old config with kfd_access t: still no fade without the flag");
	Check(Kill(iFlagged, g_iEnemy) == 1 && g_eFades[iFlagged][Fade_Alpha] == 51, "an old config is read to the end");
	Check(!cvar_exists("kfd_hide_chat"), "the removed setting does not come back with it");
	server_cmd("kick #%d", get_user_userid(iFlagged));

	set_cvar_string("kfd_access", "");
	set_cvar_num("kfd_opacity", 30);
	rg_round_respawn(g_iEnemy);
}

// Who sees the fade, in which color and how strong
public TestChoices()
{
	new iTotal = 2 * sizeof(ACCESS) * sizeof(FLAGS) * sizeof(CHOSEN_COLORS) * sizeof(CHOSEN_OPACITIES) * 2 * sizeof(DEFAULT_COLORS) * sizeof(DEFAULT_OPACITIES) * sizeof(LIMITS);

	for (new i = 0; i < PER_FRAME && g_iCase < iTotal; i++)
	{
		TestChoice(g_iCase++);
	}

	if (g_iCase < iTotal)
	{
		set_task(0.1, "TestChoices");
		return;
	}

	Check(!g_iWrong, "%d combinations of access, flags, menu, choice, defaults and limit (%d wrong)", iTotal, g_iWrong);
	server_cmd("changelevel de_nuke");
}

TestChoice(iCase)
{
	new iMenu = Next(iCase, 2), iAccess = Next(iCase, sizeof(ACCESS)), iFlags = Next(iCase, sizeof(FLAGS)), iColor = Next(iCase, sizeof(CHOSEN_COLORS));
	new iOpacity = Next(iCase, sizeof(CHOSEN_OPACITIES)), iOff = Next(iCase, 2), iDefaultColor = Next(iCase, sizeof(DEFAULT_COLORS));
	new iDefaultOpacity = Next(iCase, sizeof(DEFAULT_OPACITIES)), iLimit = Next(iCase, sizeof(LIMITS));

	set_cvar_num("kfd_menu", iMenu);
	SetAccess(iAccess, iFlags);
	set_cvar_string("kfd_color", DEFAULT_COLORS[iDefaultColor]);
	set_cvar_num("kfd_opacity", DEFAULT_OPACITIES[iDefaultOpacity]);
	set_cvar_num("kfd_max_opacity", LIMITS[iLimit]);
	SetChoice(fmt("%s %s %s", CHOSEN_COLORS[iColor], CHOSEN_OPACITIES[iOpacity], iOff ? "off" : "on"));

	// What the README promises
	new bool:bShown = MayUse(iAccess, iFlags) && !(iMenu && iOff);
	new iStrength = iMenu && iOpacity ? str_to_num(CHOSEN_OPACITIES[iOpacity]) : DEFAULT_OPACITIES[iDefaultOpacity];
	new iAlpha = min(iStrength, LIMITS[iLimit]) * 255 / 100;
	new bool:bRight = CallKill() == (bShown ? 1 : 0);

	if (bRight && bShown)
	{
		if (iMenu && iColor == 1)
		{
			bRight = IsColor(g_iPlayer, 230, 0, 0);
		}
		else
		{
			bRight = iDefaultColor ? IsColor(g_iPlayer, 0, 0, 200) : IsColor(g_iPlayer, 0, 210, 255);
		}

		bRight = bRight && g_eFades[g_iPlayer][Fade_Alpha] == iAlpha;
	}

	if (!bRight && ++g_iWrong <= 5)
	{
		Check(false, "menu %d, access ^"%s^", flags ^"%s^", choice %s %s %s, kfd_color %s, kfd_opacity %d, kfd_max_opacity %d: %d fades, alpha %d instead of %d", iMenu, ACCESS[iAccess], FLAGS[iFlags], CHOSEN_COLORS[iColor],
			CHOSEN_OPACITIES[iOpacity], iOff ? "off" : "on", DEFAULT_COLORS[iDefaultColor], DEFAULT_OPACITIES[iDefaultOpacity], LIMITS[iLimit], g_eFades[g_iPlayer][Fade_Count], g_eFades[g_iPlayer][Fade_Alpha], iAlpha);
	}
}

SetAccess(const iAccess, const iFlags)
{
	set_cvar_string("kfd_access", ACCESS[iAccess]);
	remove_user_flags(g_iPlayer);
	set_user_flags(g_iPlayer, read_flags(FLAGS[iFlags]));
}

// What the README promises: everyone if there are no flags in the setting, otherwise any of them is enough
bool:MayUse(const iAccess, const iFlags)
{
	return iAccess < 2 || iFlags == 1;
}

// Takes one digit of the number of the case
Next(&iCase, const iCount)
{
	new iDigit = iCase % iCount;
	iCase /= iCount;
	return iDigit;
}

TestCommands()
{
	new iWrong, iKeys, iCurrent, iTotal = 2 * sizeof(ACCESS) * sizeof(FLAGS);

	for (new i = 0; i < iTotal; i++)
	{
		new iCase = i, iMenu = Next(iCase, 2), iAccess = Next(iCase, sizeof(ACCESS)), iFlags = Next(iCase, sizeof(FLAGS));
		new bool:bOpens = iMenu && MayUse(iAccess, iFlags);
		set_cvar_num("kfd_menu", iMenu);
		SetAccess(iAccess, iFlags);

		CloseMenu(g_iPlayer);
		new iResult = Call("CmdChat", g_iPlayer);
		get_user_menu(g_iPlayer, iCurrent, iKeys);
		new bool:bRight = (iCurrent == g_iMenuMain) == bOpens && iResult == PLUGIN_CONTINUE;

		CloseMenu(g_iPlayer);
		iResult = Call("CmdConsole", g_iPlayer);
		get_user_menu(g_iPlayer, iCurrent, iKeys);
		bRight = bRight && (iCurrent == g_iMenuMain) == bOpens && iResult == (iMenu ? PLUGIN_HANDLED : PLUGIN_CONTINUE);

		if (!bRight)
		{
			iWrong++;
			Check(false, "commands: kfd_menu %d, kfd_access ^"%s^", flags ^"%s^"", iMenu, ACCESS[iAccess], FLAGS[iFlags]);
		}
	}

	set_cvar_num("kfd_menu", 1);
	SetAccess(0, 0);
	Check(!iWrong, "%d combinations of kfd_menu, kfd_access and flags for both commands", iTotal);
}

// Every limit can be reached in the menu and never exceeded, whatever the default is
TestOpacitySteps()
{
	new iWrong, iTotal;

	for (new iLimit = 10; iLimit <= 80; iLimit += 5)
	{
		for (new iDefault = 10; iDefault <= 80; iDefault += 7)
		{
			set_cvar_num("kfd_max_opacity", iLimit);
			set_cvar_num("kfd_opacity", iDefault);
			SetChoice("- - on");

			new bool:bLimit, bool:bLowest, bool:bRight = true;

			for (new i = 0; i < 10; i++)
			{
				g_eFades[g_iPlayer][Fade_Count] = 0;
				Call("OnMainMenu", g_iPlayer, 1);
				new iAlpha = g_eFades[g_iPlayer][Fade_Alpha];
				bRight = bRight && g_eFades[g_iPlayer][Fade_Count] == 1 && 10 * 255 / 100 <= iAlpha <= iLimit * 255 / 100;
				bLimit = bLimit || iAlpha == iLimit * 255 / 100;
				bLowest = bLowest || iAlpha == 10 * 255 / 100;
			}

			iTotal++;

			if (!bRight || !bLimit || !bLowest)
			{
				iWrong++;
				Check(false, "steps of the opacity: kfd_max_opacity %d, kfd_opacity %d", iLimit, iDefault);
			}
		}
	}

	set_cvar_num("kfd_max_opacity", 50);
	set_cvar_num("kfd_opacity", 30);
	Check(!iWrong, "%d combinations of kfd_opacity and kfd_max_opacity in the menu", iTotal);
}

TestTimes()
{
	new iWrong;
	SetChoice("- - on");

	for (new iCase = 0; iCase < 64; iCase++)
	{
		new Float:flIn = TIMES[iCase & 3], Float:flHold = TIMES[(iCase >> 2) & 3], Float:flOut = TIMES[(iCase >> 4) & 3];
		set_cvar_float("kfd_fade_in", flIn);
		set_cvar_float("kfd_hold", flHold);
		set_cvar_float("kfd_fade_out", flOut);

		new iFades = CallKill();
		new bool:bSecond = flIn > 0.0 && flOut > 0.0;
		// The color appears first if it has to, and stays a bit longer when the second message follows
		new bool:bRight = iFades == 1 && g_eFades[g_iPlayer][Fade_Flags] == (flIn > 0.0 ? FFADE_OUT : FFADE_IN)
			&& IsNear(g_eFades[g_iPlayer][Fade_Duration], flIn > 0.0 ? flIn : flOut)
			&& IsNear(g_eFades[g_iPlayer][Fade_Hold], bSecond ? flHold + 0.3 : flHold)
			&& bool:task_exists(TASK_DISAPPEAR + g_iPlayer, 1) == bSecond;

		if (!bRight)
		{
			iWrong++;
			Check(false, "times: kfd_fade_in %.1f, kfd_hold %.1f, kfd_fade_out %.1f", flIn, flHold, flOut);
		}
	}

	set_cvar_float("kfd_fade_in", 0.1);
	set_cvar_float("kfd_hold", 0.1);
	set_cvar_float("kfd_fade_out", 0.4);
	Check(!iWrong, "64 combinations of the times");
}

TestKeepDays()
{
	new iVault = nvault_open("killfade");
	nvault_set(iVault, "STEAM_0:1:400", "red 40 on");
	nvault_touch(iVault, "STEAM_0:1:400", get_systime() - 4000 * 86400);
	set_cvar_num("kfd_keep_days", 0);
	Call("OnConfigsExecuted");
	Check(IsKept("STEAM_0:1:400"), "kfd_keep_days 0 keeps the choices forever");

	nvault_set(iVault, "STEAM_0:1:401", "red 40 on");
	nvault_touch(iVault, "STEAM_0:1:401", get_systime() - 86400 / 2);
	set_cvar_num("kfd_keep_days", 1);
	Call("OnConfigsExecuted");
	Check(!IsKept("STEAM_0:1:400") && IsKept("STEAM_0:1:401"), "kfd_keep_days 1 deletes only what is older");
	set_cvar_num("kfd_keep_days", 90);
}

bool:IsKept(const szSteamId[])
{
	new szValue[32];
	return nvault_get(nvault_open("killfade"), szSteamId, szValue, charsmax(szValue)) > 0;
}

// The player comes to the server with this choice in the vault
SetChoice(const szValue[])
{
	nvault_set(nvault_open("killfade"), "STEAM_0:1:402", szValue);
	Call("client_connect", g_iPlayer);
	Authorize(g_iPlayer, "STEAM_0:1:402");
}

// Thousands of real deaths would take too long, killfade_test.sma has them
CallKill()
{
	g_eFades[g_iPlayer][Fade_Count] = 0;
	Call("OnPlayerKilled", g_iEnemy, g_iPlayer);
	return g_eFades[g_iPlayer][Fade_Count];
}

Call(const szFunction[], const iFirst = 0, const iSecond = 0)
{
	callfunc_begin(szFunction, PLUGIN);

	if (iFirst)
	{
		callfunc_push_int(iFirst);
		callfunc_push_int(iSecond);
	}

	return callfunc_end();
}
