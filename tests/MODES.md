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
| Reset by an admin | Yes | The name, a part of it or the userid is enough. Admins with immunity are protected | Bots, `de_inferno` |
| HLTV | Not relevant | HLTV has no score and sends no commands | |
