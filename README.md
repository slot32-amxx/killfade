# KillFade

[![Download](https://img.shields.io/github/v/release/slot32-amxx/killfade?label=download&color=ffb000)](https://github.com/slot32-amxx/killfade/releases/latest)
[![AMX Mod X](https://img.shields.io/badge/AMX%20Mod%20X-1.9%20%7C%201.10-555)](#requirements)
[![Translations](https://img.shields.io/endpoint?url=https%3A%2F%2Fslot32-amxx.github.io%2Fkillfade%2Ftranslations.json)](addons/amxmodx/data/lang/killfade.txt)
[![Build](https://github.com/slot32-amxx/killfade/actions/workflows/build.yml/badge.svg?branch=main)](https://github.com/slot32-amxx/killfade/actions/workflows/build.yml)
[![Downloads](https://img.shields.io/github/downloads/slot32-amxx/killfade/total?label=downloads&color=555)](https://github.com/slot32-amxx/killfade/releases)

AMX Mod X plugin for Counter-Strike 1.6 that tints the screen of a player for a moment after they kill an enemy. Players choose the color and the opacity in a menu. Built on ReAPI.

## Features

- The color appears smoothly, stays for a moment and disappears, the times can be changed
- With `/fade` players choose a color and the opacity, see the result at once, or turn the fade off
- The server owner can add colors, set the ones by default or turn the menu off
- The choice is kept between maps and visits, no database is needed
- The fade and the menu can be limited to players with certain flags
- A player blinded by a flashbang or by `mp_fadetoblack` stays blinded

## Screenshots

| Before a kill | Right after a kill |
| --- | --- |
| ![View of a player before a kill](.github/images/before.png) | ![The same view with a blue tint after a kill](.github/images/fade.png) |

| Menu | Colors |
| --- | --- |
| ![Menu with the color, the opacity and a switch](.github/images/menu.png) | ![List of the colors, the chosen one is shown at once](.github/images/colors.png) |

## Requirements

A server on Linux or Windows with:

- [ReHLDS](https://github.com/rehlds/ReHLDS)
- [ReGameDLL_CS](https://github.com/rehlds/ReGameDLL_CS)
- [Metamod-r](https://github.com/rehlds/Metamod-R)
- [AMX Mod X](https://www.amxmodx.org/downloads-new.php) 1.9 or 1.10
- [ReAPI](https://github.com/rehlds/ReAPI) (tested with 5.29)

The module nVault, which comes with AMX Mod X, is loaded automatically.

## Installation

1. Download `killfade-<version>.zip` from the [releases page](https://github.com/slot32-amxx/killfade/releases).
2. Extract it into the `cstrike` directory of the server.
3. Add this line to `addons/amxmodx/configs/plugins.ini`:

    ```
    killfade.amxx
    ```

4. Change the map or restart the server.

When updating, replace both `killfade.amxx` and `data/lang/killfade.txt`, and read the [changelog](CHANGELOG.md).

To try changes that are not released yet, take the [development build](https://github.com/slot32-amxx/killfade/releases/tag/dev). It is for testing, not for a normal server.

## Commands

| Command | Where |
| --- | --- |
| `/fade` | Chat and team chat |
| `fade` | Console |

Both open the menu, also for dead players and spectators. If `kfd_access` is set, only players with one of its flags can use it.

The fade is shown to the killer only. There is none for killing a teammate, for a suicide, for the victims of the bomb and for a grenade that kills after the death of its owner. With `mp_freeforall 1` teammates count as enemies.

## Configuration

The plugin creates `addons/amxmodx/configs/plugins/killfade.cfg` on the first start. Changes take effect after a map change.

| Cvar | Default | Description |
| --- | --- | --- |
| `kfd_access` | | Flags from `users.ini` that allow the fade and its menu, for example `t`. With several flags any of them is enough. Empty or `0` for everyone |
| `kfd_menu` | `1` | Let players choose with `/fade`. `0` turns the menu off: everyone has `kfd_color` and `kfd_opacity`, choices made before are kept but not used |
| `kfd_color` | `blue` | Color for players who have not chosen it, a name from `killfade.ini` |
| `kfd_opacity` | `30` | Opacity in percent for players who have not chosen it, from 10 to 80. Not above `kfd_max_opacity` |
| `kfd_max_opacity` | `50` | Highest opacity in percent that players can choose, from 10 to 80. The screen is never covered completely |
| `kfd_fade_in` | `0.1` | Seconds in which the color appears, up to 2, `0` for at once |
| `kfd_hold` | `0.1` | Seconds for which the color stays, up to 2 |
| `kfd_fade_out` | `0.4` | Seconds in which the color disappears, up to 2, `0` for at once |
| `kfd_keep_days` | `90` | Days after the last visit for which the choice of a player is kept, up to 3650, `0` to keep it forever |
| `kfd_tag` | `KillFade` | Tag before the messages, up to 31 bytes. The brackets are added by the plugin. Empty for no tag. Not used if all Slot32 plugins on the server have one tag, see below |

Until a player chooses something in the menu, their fade has the color `kfd_color` and the opacity `kfd_opacity`.

The choice of the players is stored by SteamID in `addons/amxmodx/data/vault/killfade.vault`. It survives map changes, restarts of the server and long breaks: every visit starts the days of `kfd_keep_days` again. To forget all choices, stop the server and delete the file. Players without a real SteamID, for example `STEAM_ID_LAN`, keep their choice until they leave or the map changes, because they all have the same one. If the server crashes, choices made on the last map may be lost.

An existing config is never overwritten. To get cvars added by a newer version, delete the file or add them by hand.

### Colors

The colors of the menu are in `addons/amxmodx/configs/killfade.ini`, which the plugin creates on the first start. Add, change, remove or reorder the lines, up to 35 colors:

```ini
; name = red green blue text
blue = 0 0 200 KFD_COLOR_BLUE
pink = 255 105 180 Pink
gold = 212 175 55 KFD_COLOR_GOLD
```

- **Name:** up to 15 letters `a-z`, digits or `_`. The choice of a player is saved with it. If a color is removed, players who had chosen it get `kfd_color`.
- **Red, green, blue:** from 0 to 255. A color close to white looks like a flashbang.
- **Text:** what players see, as it is or as a language key. Up to 47 bytes, the rest is cut off. A Cyrillic letter takes two bytes, a Chinese character three.

For a text in several languages write a key of your own and put its translations into the new file `addons/amxmodx/data/lang/killfade_custom.txt`, see [Translations](#translations). Do not add them to `killfade.txt`: an update replaces that file.

```ini
[en]
KFD_COLOR_GOLD = gold

[ru]
KFD_COLOR_GOLD = золотой
```

Lines with mistakes are skipped and named in the log.

Important events are written to the usual log of AMX Mod X. To see more details while looking for a mistake, add the word `debug` after `killfade.amxx` in `plugins.ini`.

## Shared settings

What all Slot32 plugins on the server have in common is set up once, in `addons/amxmodx/configs/slot32.ini`. The settings are [described on the website](https://slot32-amxx.github.io/settings/).

For example, `chat_tag` sets one tag in the chat for all plugins, and `console_ad = 0` turns off the line with a link to the project in the console of the players.

## For developers

The API is described in [killfade.inc](addons/amxmodx/scripting/include/killfade.inc).

| Function | Description |
| --- | --- |
| `kfd_show_pre` | Called before the fade after a kill, can cancel it |
| `kfd_show_post` | Called after the fade has been shown |

```pawn
#include <amxmodx>
#include <killfade>

public kfd_show_pre(const id, const iVictim)
{
	// No fade for killing a bot
	return is_user_bot(iVictim) ? PLUGIN_HANDLED : PLUGIN_CONTINUE;
}
```

## Translations

All messages are in `addons/amxmodx/data/lang/killfade.txt`. Corrections and new languages are welcome, see [CONTRIBUTING.md](CONTRIBUTING.md#translations).

To change a text or add a language only on your server, write it to the new file `killfade_custom.txt` next to it. An update replaces `killfade.txt`, but never your file. The format is [described on the website](https://slot32-amxx.github.io/settings/).

## Building

Builds, tests and releases are automated, see [CONTRIBUTING.md](CONTRIBUTING.md).

## License

[MIT](LICENSE), Copyright (c) 2026 Roman Kelesidis ([belomaxorka](https://github.com/belomaxorka))
