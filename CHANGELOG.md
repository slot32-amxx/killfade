# Changelog

Versions follow [semantic versioning](https://semver.org).

## 2.1.0 - 2027-01-02

### Added

- `data/lang/killfade_custom.txt` can have any text of the plugin, not only the names of your colors. Every line is checked, and a wrong one is skipped and named in the log. See [Own texts and languages](https://slot32-amxx.github.io/settings/).

### Fixed

- With AMX Mod X 1.9 an official text that was changed in `killfade_custom.txt` came back after an update of `killfade.txt` and stayed until the server was restarted.

## 2.0.0 - 2027-01-02

### Upgrading

- PluginUpdater does not install this version by itself, because `kfd_hide_chat` is gone. PluginUpdater 1.1.0 or newer installs it after the command `amx_plugin_updater install killfade 2.0.0`. Older versions only report it: update PluginUpdater first, or replace the files by hand.
- An existing `configs/plugins/killfade.cfg` is not changed. It still has `kfd_access "t"`, so only players with this flag have the fade and the menu. To open them to everyone, write `kfd_access ""` there and change the map.
- If you have deleted the line `kfd_access` from the config, everyone has access after the update. To keep the limit, add `kfd_access "t"`.
- The line `kfd_hide_chat` in the config does nothing any more and does no harm. You can delete it. If it was `1`, `/fade` is seen in the chat again.

### Changed

- The fade and the menu are for everyone by default: `kfd_access` is empty.
- The German, Dutch, Spanish, Finnish, Hungarian, Polish and Romanian texts address the player politely.

### Fixed

- A long `kfd_tag` is no longer cut in the middle of a letter.
- A setting on the first line of `configs/slot32.ini` works when Notepad has saved the file as UTF-8 with BOM.

### Removed

- `kfd_hide_chat`: `/fade` is always seen in the chat, as it was by default.

## 1.0.0 - 2026-12-24

First release.

### Added

- The screen of a player is tinted for a moment after they kill an enemy. A player blinded by a flashbang or by `mp_fadetoblack` stays blinded.
- `/fade` and `fade` open a menu with the color, the opacity and a switch. Every choice is shown at once and kept between maps and visits for `kfd_keep_days`.
- `kfd_menu 0` turns the menu off: everyone has the color and the opacity of the server.
- `kfd_color`, `kfd_opacity` and `kfd_max_opacity` set the color and the opacity by default and the limit for players.
- `configs/killfade.ini`: the server owner can add colors, with texts in several languages.
- `kfd_access` limits the fade and the menu to players with certain flags, `t` by default.
- `kfd_fade_in`, `kfd_hold` and `kfd_fade_out` set the times.
- For developers: `kfd_show_pre` and `kfd_show_post`, see `killfade.inc`.
