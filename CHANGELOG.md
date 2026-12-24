# Changelog

Versions follow [semantic versioning](https://semver.org).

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
