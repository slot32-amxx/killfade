# Game modes

Where the plugin has to work and how it is checked. "Bots" means the tests that run in every pull request on Linux and Windows with AMX Mod X 1.9 and 1.10.

| Mode or state | Has to work | What happens | Checked by |
| --- | --- | --- | --- |
| Bomb, `de_` | Yes | As usual. The victims of the planted bomb give no fade: the game does not count them as kills | Bots, `de_dust2`; the bomb by the source of the game |
| Hostages, `cs_` | Yes | As usual, only killed players count | Bots, `cs_office` |
| VIP, `as_` | Yes | The VIP sees the fade too | Bots, `as_oilrig` |
| Map without a goal | Yes | As usual | Bots, `boot_camp` |
| Terrorist, Counter-Terrorist | Yes | The same for both, a teammate gives no fade. With `mp_freeforall` everyone is an enemy | Bots |
| Spectator, player without a team | Menu only | They can choose and see the preview. The fade of the player they watch is not shown to them | Bots, a spectator who watches the killer |
| Dead player | Menu only | No fade for a grenade that kills after the death of its owner. The preview does not uncover the screen with `mp_fadetoblack` | Bots, and in the game |
| Player blinded by a flashbang | No | Neither a kill nor the menu gives the sight back, the choice is saved | Bots with a real flashbang, and in the game |
| Fade of the map or of another plugin | No | It is not replaced, also if it was sent to everyone at once | Bots |
| Several kills in a row | Yes | The fade starts again, the opacity does not add up | Bots |
| Start of a round, between rounds | Yes | The game clears the screen at a spawn, the fade ends there | Bots |
| `sv_restart` | Yes | As usual | Bots |
| Change of the team | Yes | The teams are compared at the moment of the kill | Bots change the team between two kills |
| New player in the slot of another one | Yes | Does not inherit the choice | Bots |
| Change of the map | Yes | The choice is kept, a fade on the screen ends. The colors are read again | Bots, nine maps in a row |
| Config of version 1.0.0 | Yes | `kfd_access "t"` stays in it and limits the fade to this flag. The line `kfd_hide_chat` is skipped, the settings after it are read | Bots, `cs_assault` |
| Menu turned off | Fade only | Everyone has the color and the opacity of the server, `/fade` is an ordinary message | Bots, `de_aztec`; in the game |
| Full server | Yes | The last slot works too | Bots, 32 players |
| Empty server | Nothing to do | There is nobody to show the fade to | |
| Bots, HLTV | No | They get no messages. HLTV never kills | Bots |

## Settings together

Settings that take part in one decision are checked in every combination by `killfade_settings.sma`, the tag by `killfade_messages.sma`, with the values that matter: off, on, default, both limits and a wrong one.

| Decision | Settings and states | What wins |
| --- | --- | --- |
| Who sees the fade, its color and opacity | `kfd_access` and the flags of the player, `kfd_menu`, `kfd_color`, `kfd_opacity`, `kfd_max_opacity`, and the choice of the player: none, made, or a color that is gone, turned off or on | Empty `kfd_access`: everyone. No access: nothing. Then the choice of the player, each part on its own, but only while the menu is turned on. Then the defaults. `kfd_max_opacity` limits everyone |
| Steps of the opacity in the menu | `kfd_opacity`, `kfd_max_opacity` | Every limit can be reached and is never exceeded |
| Commands | `kfd_menu`, `kfd_access` and the flags of the player | With the menu turned off `/fade` is an ordinary message and `fade` an unknown command. Without access no menu opens, and the player is told why. `/fade` is always seen in the chat |
| Course of the fade | `kfd_fade_in`, `kfd_hold`, `kfd_fade_out` | Any of them can be 0. If all are, nothing can be seen |
| Saved choices | `kfd_keep_days` | `0` keeps them forever |
| Tag before the messages | `kfd_tag`, `chat_tag` of `slot32.ini` | `chat_tag`. Without both there are no brackets |

## Messages

AMX Mod X sends no messages to bots. `killfade_messages.sma` contains the source of the plugin and catches them there, on `de_nuke`: who is told that they have no access or that their choice is not kept, in which language and with which tag. The colors are checked in the game.

## Lengths

The longest list of colors has seven texts of 47 bytes and both keys that turn the pages. `killfade_colors.sma` opens it in every language and checks that nothing is cut off. The client shows about 500 bytes of a menu, so the end of the longest one has to be looked at in the game.
