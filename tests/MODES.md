# Game modes

Where resetting the score has to work and how it is checked. "Bots" means the tests in this folder, which run in every pull request on Linux and Windows with AMX Mod X 1.9 and 1.10.

Every reset by a bot also checks that life, team, money, health, weapons and the VIP mark stay the same, and that the scoreboard is updated once with the real team.

| Mode or state | Has to work | What happens | Checked by |
| --- | --- | --- | --- |
| Bomb, `de_` | Yes | The bomb stays with the player, a planted bomb stays planted | Bots, `de_dust` |
| Hostages, `cs_` | Yes | The hostages are not affected | Bots, `cs_office` |
| VIP, `as_` | Yes | The VIP stays the VIP | Bots, `as_oilrig`; the mark in the scoreboard in the game |
| Map without a goal | Yes | As usual | Bots, `boot_camp` |
| Terrorist, Counter-Terrorist | Yes | The message has the color of the team | Bots, colors in the game |
| Spectator, player without a team | Yes | They keep their score, so they may reset it. It gives no advantage | Bots |
| Dead player | Yes | Stays dead | Bots |
| Start of a round, between rounds | Yes | As usual | Bots |
| `sv_restart` | Nothing to do | The game resets the score itself, the player is told that it is already zero | Bots |
| Change of the team | Yes | The new team is sent to the scoreboard | Bots |
| New player in the slot of another one | Yes | Does not inherit the cooldown | Bots |
| Change of the map | Yes | The game starts with a zero score, the settings are read again | Bots, five maps in a row |
| Full server | Yes | The last slot works too | Bots, 32 players |
| Config of an older version | Yes | The lines of `rs_hide_chat` and `rs_announce` are skipped, the settings after them are read | Bots, `de_dust` |
| Death with the score 0:0 | Yes | The score is reset after the game has counted the death, the killer keeps the frag. After a suicide it is done in the next frame, because the game gives the lost frag back to players who go to the spectators or are moved by another plugin | Bots: killed by an enemy, a teammate, the world, the own grenade and `kill` on `de_train`, by the world on the four maps above; the message and the scoreboard in the game |
| Death with another score | Nothing to do | The score stays as the game has counted it | Bots, `de_train` |
| Explosion of the bomb | Nothing to do | The game does not count this death, so 0:0 stays without a reset and without a message | Bots, `de_train` |
| Reset by an admin | Yes | The name, a part of it or the userid is enough. Admins with immunity are protected | Bots, `de_inferno` |
| HLTV | Not relevant | HLTV has no score and sends no commands | |

## Settings together

Settings that take part in one decision are checked in every combination by `resetscore_settings.sma`, with the values that matter: off, on, default and a wrong one. The messages and sounds for bots are caught there, so it also checks who gets which.

| Decision | Settings and states | What wins |
| --- | --- | --- |
| Whether players reset their own score | `rs_access`, `rs_cooldown`, a reset just before, the score, a plugin that cancels the reset | No access, then the cooldown, then a zero score, then the other plugin. The player gets one answer, about the first of them; the other plugin explains its reason itself. A refusal does not start the cooldown |
| Who hears about it | The same and `rs_sound` | The sound only after a real reset and only for the player. The others get neither a message nor a sound |
| Whether `/rs` is seen in the chat | The same | Always, whatever the answer is. The console commands never get to the chat |
| Automatic reset after a death | `rs_auto_reset`, `rs_access`, `rs_cooldown`, a reset just before, `rs_sound`, the score before the death, a plugin that cancels the reset, a suicide or not | Only 0:0, and only if it is turned on, the player has access and no plugin cancels it. Otherwise there is no answer at all. `rs_cooldown` neither prevents it nor is started by it, `rs_sound` works as usual |
| Reset by an admin | `amx_show_activity` and all the settings above | None of our settings matters: no waiting, no sound, and the cooldown of the player stays as it was. `amx_show_activity` decides who sees it |
| Tag before the messages | `rs_tag`, `chat_tag` of `slot32.ini` | `chat_tag`. Without both there are no brackets |
