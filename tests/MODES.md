# Game modes

Where the plugin has to work and how it is checked. "Bots" means the tests that run in every pull request on Linux and Windows with AMX Mod X 1.9 and 1.10.

| Mode or state | Has to work | What happens | Checked by |
| --- | --- | --- | --- |
| Bomb, `de_` | Yes | As usual. The victims of the planted bomb give no fade: the game does not count them as kills | Bots, `de_dust2`; the bomb by the source of the game |
| Hostages, `cs_` | Yes | As usual, only killed players count | Bots, `cs_office` |
| VIP, `as_` | Yes | The VIP sees the fade too | Bots, `as_oilrig` |
| Map without a goal | Yes | As usual | Bots, `boot_camp` |
| Terrorist, Counter-Terrorist | Yes | The same for both, a teammate gives no fade. With `mp_freeforall` everyone is an enemy | Bots |
| Spectator, player without a team | Menu only | They can choose and see the preview. The fade of the player they watch is not shown to them | Bots, spectator |
| Dead player | Menu only | No fade for a grenade that kills after the death of its owner. The preview does not uncover the screen with `mp_fadetoblack` | Bots, and in the game |
| Player blinded by a flashbang | No | Neither a kill nor the menu gives the sight back, the choice is saved | Bots with a real flashbang, and in the game |
| Fade of the map or of another plugin | No | It is not replaced | Bots |
| Several kills in a row | Yes | The fade starts again, the opacity does not add up | Bots |
| Start of a round, between rounds | Yes | The game clears the screen at a spawn, the fade ends there | Bots |
| `sv_restart` | Yes | As usual | Bots |
| Change of the team | Yes | The teams are compared at the moment of the kill | Bots kill in both teams |
| New player in the slot of another one | Yes | Does not inherit the choice | Bots |
| Change of the map | Yes | The choice is kept, a fade on the screen ends. The colors are read again | Bots, seven maps in a row |
| Menu turned off | Fade only | Everyone has the color and the opacity of the server, `/fade` is an ordinary message | Bots, `de_aztec`; in the game |
| Full server | Yes | The last slot works too | Bots, 32 players |
| Empty server | Nothing to do | There is nobody to show the fade to | |
| Bots, HLTV | No | They get no messages. HLTV never kills | Bots |
