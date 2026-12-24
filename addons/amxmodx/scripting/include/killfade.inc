// API of KillFade
// https://slot32-amxx.github.io/killfade/
//
// Copyright (c) 2026 Roman Kelesidis (belomaxorka)
// MIT License: https://github.com/slot32-amxx/killfade/blob/main/LICENSE

#if defined _killfade_included
	#endinput
#endif
#define _killfade_included

/** Library name for LibraryExists(). */
#define KFD_LIBRARY "killfade"

/**
 * Called before the screen of a player is tinted after a kill.
 * Not called if nothing would be shown: the player has no access, has turned the fade off, is dead or a bot,
 * or their screen is taken by a flashbang or another fade. Not called for the preview in the menu.
 *
 * @param id            Player who has killed an enemy
 * @param iVictim       Player who has been killed
 *
 * @return              PLUGIN_CONTINUE to allow, PLUGIN_HANDLED to cancel the fade
 * @since 1.0.0
 */
forward kfd_show_pre(const id, const iVictim);

/**
 * Called after the fade has been sent to the player. Not called for a cancelled fade.
 *
 * @param id            Player who has killed an enemy
 * @param iVictim       Player who has been killed
 * @since 1.0.0
 */
forward kfd_show_post(const id, const iVictim);
