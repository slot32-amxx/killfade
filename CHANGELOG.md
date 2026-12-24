# Changelog

Versions follow [semantic versioning](https://semver.org).

## Unreleased

### Added

- The screen of a player is tinted for a moment after they kill an enemy. Blue by default.
- `/fade` and `fade` open a menu with the color, the opacity and a switch. Every choice is shown at once and kept between maps and visits. `kfd_menu 0` turns the menu off.
- `configs/killfade.ini`: the server owner can add colors, with texts in several languages. `kfd_color` is the one by default.
- `kfd_access` limits the fade and the menu to players with certain flags.
- `kfd_fade_in`, `kfd_hold` and `kfd_fade_out` set the times, `kfd_opacity` and `kfd_max_opacity` the opacity.
- `kfd_show_pre` and `kfd_show_post` for other plugins.
