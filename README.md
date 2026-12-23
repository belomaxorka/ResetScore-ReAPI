# ResetScore

[![Build](https://github.com/slot32-amxx/resetscore/actions/workflows/build.yml/badge.svg)](https://github.com/slot32-amxx/resetscore/actions/workflows/build.yml)

AMX Mod X plugin for Counter-Strike 1.6 that lets players reset their own score (frags and deaths) without reconnecting. Built on ReAPI.

## Features

- Resets frags and deaths and updates the scoreboard for everyone at once
- Works from the console, the chat and the team chat
- Configurable cooldown between resets and message tag
- Messages in 25 languages, every language AMX Mod X ships with

## Screenshots

| Before `/rs` | After `/rs` |
| --- | --- |
| ![Scoreboard before the reset](.github/images/before.png) | ![Scoreboard after the reset](.github/images/after.png) |

The message has the color of the player's team:

| Counter-Terrorist | Terrorist |
| --- | --- |
| ![Chat message for a Counter-Terrorist](.github/images/chat-ct.png) | ![Chat message for a Terrorist](.github/images/chat-t.png) |

## Requirements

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

## Configuration

The plugin creates `addons/amxmodx/configs/plugins/resetscore.cfg` on the first start. Changes take effect after a map change.

| Cvar | Default | Description |
| --- | --- | --- |
| `rs_cooldown` | `3.0` | Delay in seconds between two resets by the same player, `0` to disable |
| `rs_hide_chat` | `0` | Hide the `/rs` command from the chat |
| `rs_tag` | `ResetScore` | Tag before the messages, up to 31 bytes. The brackets are added by the plugin. Empty for no tag |

An existing config is never overwritten. To get cvars added by a newer version, delete the file or add them by hand.

## Translations

All messages are in `addons/amxmodx/data/lang/resetscore.txt`. Corrections from native speakers are welcome.

## Building

Builds, tests and releases are automated, see [CONTRIBUTING.md](CONTRIBUTING.md).

## License

[MIT](LICENSE), Copyright (c) 2024 Roman Kelesidis ([belomaxorka](https://github.com/belomaxorka))
