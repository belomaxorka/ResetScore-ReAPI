# ResetScore

[![Download](https://img.shields.io/github/v/release/slot32-amxx/resetscore?label=download&color=ffb000)](https://github.com/slot32-amxx/resetscore/releases/latest)
[![AMX Mod X](https://img.shields.io/badge/AMX%20Mod%20X-1.9%20%7C%201.10-555)](#requirements)
[![Translations](https://img.shields.io/endpoint?url=https%3A%2F%2Fslot32-amxx.github.io%2Fresetscore%2Ftranslations.json)](addons/amxmodx/data/lang/resetscore.txt)
[![Build](https://github.com/slot32-amxx/resetscore/actions/workflows/build.yml/badge.svg?branch=main)](https://github.com/slot32-amxx/resetscore/actions/workflows/build.yml)
[![Downloads](https://img.shields.io/github/downloads/slot32-amxx/resetscore/total?label=downloads&color=555)](https://github.com/slot32-amxx/resetscore/releases)

AMX Mod X plugin for Counter-Strike 1.6 that lets players reset their own score (frags and deaths) without reconnecting. Built on ReAPI.

## Features

- Resets frags and deaths and updates the scoreboard for everyone at once
- Works from the console, the chat and the team chat
- Resets the score by itself when a player dies before the first frag
- Admins can reset the score of another player
- Resetting the own score can be limited to players with certain flags
- Cooldown, sound and the tag before the messages can be changed
- Messages in the language of the player

## Screenshots

| Before `/rs` | After `/rs` |
| --- | --- |
| ![Scoreboard before the reset](.github/images/before.png) | ![Scoreboard after the reset](.github/images/after.png) |

The message has the color of the player's team:

| Counter-Terrorist | Terrorist |
| --- | --- |
| ![Chat message for a Counter-Terrorist](.github/images/chat-ct.png) | ![Chat message for a Terrorist](.github/images/chat-t.png) |

## Requirements

A server on Linux or Windows with:

- [ReHLDS](https://github.com/rehlds/ReHLDS)
- [ReGameDLL_CS](https://github.com/rehlds/ReGameDLL_CS)
- [Metamod-r](https://github.com/rehlds/Metamod-R)
- [AMX Mod X](https://www.amxmodx.org/downloads-new.php) 1.9 or 1.10
- [ReAPI](https://github.com/rehlds/ReAPI) (tested with 5.29)

## Installation

1. Download `resetscore-<version>.zip` from the [releases page](https://github.com/slot32-amxx/resetscore/releases).
2. Extract it into the `cstrike` directory of the server.
3. Add this line to `addons/amxmodx/configs/plugins.ini`:

    ```
    resetscore.amxx
    ```

4. Change the map or restart the server.

When updating, replace both `resetscore.amxx` and `data/lang/resetscore.txt`, and read the [changelog](CHANGELOG.md).

To try changes that are not released yet, take the [development build](https://github.com/slot32-amxx/resetscore/releases/tag/dev). It is for testing, not for a normal server.

## Commands

| Command | Where |
| --- | --- |
| `/rs` | Chat and team chat |
| `rs`, `resetscore` | Console |
| `amx_resetscore <name or #userid>` | Console of an admin or of the server |

`amx_resetscore` works like the other commands of AMX Mod X:

- it needs the flag `e`, which can be changed in `configs/cmdaccess.ini`;
- admins with immunity are protected;
- `amx_show_activity` decides whether the players see who did it;
- every use is written to the log.

It does not depend on `rs_access` and `rs_cooldown`.

## Configuration

The plugin creates `addons/amxmodx/configs/plugins/resetscore.cfg` on the first start. Changes take effect after a map change.

| Cvar | Default | Description |
| --- | --- | --- |
| `rs_cooldown` | `3.0` | Delay in seconds between two resets by the same player, `0` to disable |
| `rs_hide_chat` | `0` | Hide the `/rs` command from the chat |
| `rs_access` | | Flags from `users.ini` that allow to reset the own score, for example `t`. With several flags any of them is enough. Empty or `0` for everyone |
| `rs_sound` | `1` | Play a sound after a reset, `0` to turn it off |
| `rs_announce` | `0` | `1` to tell the other players in the chat who has reset their score. Resets by an admin are shown according to `amx_show_activity` |
| `rs_auto_reset` | `1` | Reset the score by itself when a player with the score 0:0 dies, `0` to turn it off |
| `rs_tag` | `ResetScore` | Tag before the messages, up to 31 bytes. The brackets are added by the plugin. Empty for no tag. Not used if all Slot32 plugins on the server have one tag, see below |

How the settings work together:

- A player who may not reset the score is told the first reason that applies: no flag from `rs_access`, `rs_cooldown` is not over yet, the score is already zero. A reset that was refused does not start the cooldown.
- `rs_sound` and `rs_announce` are only for players who reset their own score, and only if it was really reset. `rs_sound` is also for the automatic reset, `rs_announce` is not.
- `rs_auto_reset` looks at the score before the death: only 0:0 is reset, after every such death until the first frag. The player is told about it in the chat. Players without a flag from `rs_access` keep their score and get no message. `rs_cooldown` does not prevent this reset and is not started by it.
- `rs_hide_chat` hides `/rs` always, also when the reset is refused. The player still gets the answer.
- `amx_resetscore` does not depend on any of these settings and does not start the cooldown of the player.

An existing config is never overwritten. To get cvars added by a newer version, delete the file or add them by hand.

Important events are written to the usual log of AMX Mod X. To see more details while looking for a mistake, add the word `debug` after `resetscore.amxx` in `plugins.ini`.

## Shared settings

What all Slot32 plugins on the server have in common is set up once, in `addons/amxmodx/configs/slot32.ini`. The settings are [described on the website](https://slot32-amxx.github.io/settings/).

For example, `chat_tag` sets one tag in the chat for all plugins, and `console_ad = 0` turns off the line with a link to the project in the console of the players.

## For developers

Other plugins can reset the score, cancel a reset or learn about it. Everything is described in [resetscore.inc](addons/amxmodx/scripting/include/resetscore.inc), which is also in the archive.

| Function | Description |
| --- | --- |
| `rs_reset_pre` | Called before a reset, `PLUGIN_HANDLED` cancels it |
| `rs_reset_post` | Called after a reset, gets the old frags and deaths |
| `rs_reset_player` | Resets the score of a player |

For example, the score of players with less than 10 deaths may be reset only by an admin in the game. The console of the server, other plugins and the automatic reset after a death have `iAdmin` 0 too, like a player who does it without help:

```pawn
#include <amxmodx>
#include <reapi>
#include <resetscore>

public rs_reset_pre(const id, const iAdmin)
{
	return !iAdmin && get_member(id, m_iDeaths) < 10 ? PLUGIN_HANDLED : PLUGIN_CONTINUE;
}
```

`rs_reset_pre` is also called for the automatic reset. A plugin that cancels resets and tells the player the reason will do so after a death too, although the player has not used `/rs`.

[api_example.sma](tests/api_example.sma) shows a plugin that works with ResetScore and without it.

## Translations

All messages are in `addons/amxmodx/data/lang/resetscore.txt`. Corrections and new languages are welcome, see [CONTRIBUTING.md](CONTRIBUTING.md#translations).

## Building

Builds, tests and releases are automated, see [CONTRIBUTING.md](CONTRIBUTING.md).

## License

[MIT](LICENSE), Copyright (c) 2024 Roman Kelesidis ([belomaxorka](https://github.com/belomaxorka))
