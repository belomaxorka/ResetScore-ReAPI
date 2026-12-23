# ResetScore-ReAPI

**[ReAPI] Reset score plugin** - A plugin for resetting player scores in Counter-Strike 1.6

## Description

A simple and convenient plugin that allows players to reset their score (frags and deaths) at any time during the game. Uses modern ReAPI for maximum performance and stability.

## Features

- ✅ Complete statistics reset (frags and deaths)
- ✅ Multiple activation commands
- ✅ Localization support (25 languages, every language AMX Mod X ships with)
- ✅ Cooldown between resets
- ✅ Audio confirmation
- ✅ Real-time scoreboard updates
- ✅ Built on ReAPI for better performance

## Commands

The plugin supports the following commands:

- `resetscore` - reset score via console
- `rs` - short version of the command
- `say /rs` - command in global chat
- `say_team /rs` - command in team chat

## Settings

The config `addons/amxmodx/configs/plugins/resetscore.cfg` is created on the first start:

| Cvar | Default | Description |
| --- | --- | --- |
| `rs_cooldown` | `3.0` | Delay in seconds between two resets by the same player, `0` to disable |
| `rs_hide_chat` | `0` | Hide the `/rs` command from the chat |

## Installation

1. **Requirements:**
   - AMX Mod X 1.9.0 or higher
   - ReHLDS and ReGameDLL_CS
   - ReAPI module

2. **Files to install:**
   ```
   addons/amxmodx/plugins/resetscore.amxx
   addons/amxmodx/data/lang/resetscore.txt
   ```

3. **Add to plugins.ini:**
   ```
   resetscore.amxx
   ```

## Language Files

The plugin supports multilanguage functionality. Required language files:

**resetscore.txt** (place in `addons/amxmodx/data/lang/`)

### How it works

1. Player enters one of the available commands
2. Plugin checks the cooldown and whether there is anything to reset
3. Resets frags (`var_frags`) and deaths (`m_iDeaths`) to 0
4. Sends a success message to the player
5. Plays confirmation sound
6. Updates scoreboard for all players

## Compilation

To compile the source code you need:
- AMX Mod X 1.9.0+ SDK
- ReAPI include files

```bash
amxxpc resetscore.sma
```

## Compatibility

- ✅ Counter-Strike 1.6
- ✅ AMX Mod X 1.9.0+
- ✅ ReHLDS + ReGameDLL_CS
- ✅ ReAPI (tested with 5.29)

## Support

If you have questions or issues with the plugin:

1. Check AMX Mod X logs for errors
2. Make sure ReAPI is properly installed
3. Verify language files are present

---

**Developed by community for community** 🎮
