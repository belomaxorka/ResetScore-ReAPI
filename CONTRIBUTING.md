# Development guide

These rules are the same for all plugins of the Slot32 line. In the examples `myplugin` and `mp_` stand for the name and the prefix of this plugin.

## Repository layout

| Path | Contents |
| --- | --- |
| `addons/` | Everything that goes to the server, in the same layout as on the server |
| `ci/` | Scripts that download the tools, build and package the plugin |
| `tests/` | Translation check and the test plugin that runs on a real server |
| `.github/workflows/` | `build.yml` runs on every pull request, `release.yml` on every version tag |

Only `addons/` gets into the archives; everything else is marked `export-ignore` in `.gitattributes`. Mark new top-level files the same way.

## Code

- Start with `#pragma semicolon 1`. The build fails on any compiler warning.
- Put the copyright and license in the first lines of the source.
- Keep the name, version and author in `PLUGIN_NAME`, `PLUGIN_VERSION` and `PLUGIN_AUTHOR`. The release takes the version from there.
- Indent with tabs, put braces on their own lines.
- Name functions in `PascalCase` and globals with a prefix: `g_i` integer, `g_fl` float, `g_b` boolean.
- Comments are in English and only where the code cannot explain itself: the reason for a decision, a limit of the game or AMX Mod X, an order that matters. Never retell the code. Natives, forwards and shared functions are always documented.

## Sources

Before using a native, forward or game message, look it up in the original source. Memory, forums and other plugins do not count.

- AMX Mod X: the include files in `.deps/` for the version you build with, [the API reference](https://www.amxmodx.org/api/), and [the source code](https://github.com/alliedmodders/amxmodx) when the description is not enough. The reference shows the newest version, so check that the native exists in 1.9. Do not use `is_user_authorized`: only the builds of 1.9 since the end of 2025 have it, and servers may run an older one.
- ReAPI: [its include files](https://github.com/rehlds/ReAPI/tree/master/reapi/extra/amxmodx/scripting/include).
- What the game really does: [ReGameDLL_CS](https://github.com/rehlds/ReGameDLL_CS) and [ReHLDS](https://github.com/rehlds/ReHLDS).
- Pawn: [the language guide](https://www.compuphase.com/pawn/pawn.htm). AMX Mod X uses an old branch of the language.

The documentation has mistakes too. If files or scores depend on the answer, check it with a test on the server. Link the source of an unusual solution in the pull request.

## Log

- Write with `log_amx` what an admin did and what the server owner has to know. In English, players as `%N`, never IP addresses or passwords.
- Details for finding mistakes only when the plugin runs in debug mode: `if (plugin_flags() & AMX_FLAG_DEBUG)`.
- No log files or log settings of our own: server owners already have `amxx_logging`, `amx_debug` and the word `debug` in `plugins.ini`.

## Shared code

`slot32.inc` is compiled into the plugin, servers do not need it. Its version is pinned in `ci/versions.sh`.

- Call `s32_init()` once in `plugin_init`, before `AutoExecConfig()`, without parameters if the plugin prints nothing to the chat. Print to the chat with `s32_print()`, check an `_access` cvar with `s32_has_access()`, build menus with `s32_menu_*()`. The rest of the file is internal.
- All plugins share one console message, server owners change it in `configs/slot32.ini`. Never print links anywhere else.
- State the oldest suitable version with `#if S32_VERSION < 10000` and `#error`.
- A function moves there only with two named users: one plugin that already has it and another one that is planned. No wrappers around what AMX Mod X or ReAPI already does, no new dependencies.
- Never edit the downloaded copy, change it in its own repository.

## Practices

- **Commands.** Console commands return `PLUGIN_HANDLED`, otherwise the game answers "Unknown command". Chat commands return `PLUGIN_CONTINUE`, or `PLUGIN_HANDLED_MAIN` to hide the message without taking it from other plugins.
- **Per-player data.** Size arrays as `MAX_PLAYERS + 1` and clear the slot in `client_putinserver`: slots are reused.
- **Messages.** Get ids with `get_user_msgid`, never hardcode them. Fill every field with the value the game itself would send.
- **Text on the screen.** Only short events a player has to notice at once, answers to commands stay in the chat. Use the usual HUD with `CreateHudSyncObj` and `ShowSyncHudMsg`, not DHUD: a new text replaces the old one of the same plugin and takes one of the four channels. Cvars: `_hud`, `_hud_color`, `_hud_position`, `_hud_time`.
- **Menus.** Build them with `s32_menu_start`, `s32_menu_item` and `s32_menu_show`: all menus look the same, the colors, brackets and numbers are added there and never written into language files. The title says what the menu controls, what to choose or asks a question. An item shows its current value: `Color: blue`, `Status: enabled`. A price, condition or property goes into round brackets with `s32_menu_note`, a command, counter or time left into square ones with `s32_menu_box`, anything else important is marked with `s32_menu_accent`. The menu stays open after a choice, `0` in a submenu goes back. Check the access again in the handler.
- **Choices of players.** Keep them in nVault by SteamID, for 90 days after the last visit by default, with a `_keep_days` cvar. Never save under `STEAM_ID_LAN` and the like: many players share them.
- **Flooding.** Anything a player can trigger that is sent to everyone needs a cooldown.
- **Settings.** Use `create_cvar` with a description and limits, `bind_pcvar_*` to read it, and `AutoExecConfig` to create the config. Prefix cvars with a short plugin name. The description in `create_cvar` is the documentation: say what the values mean and how to turn the feature off.

## Translations

- Every message goes through the language file, printed with `%l`.
- Chat messages look the same in all plugins: `^1[^4PluginName^1] ^3Message`. The brackets have the default chat color, the plugin name is green, the message has the color of the player's team.
- Print with `s32_print`.
- The plugin name in the tag is a cvar. The brackets and colors are added by the code, so language files contain only text.
- `[en]` has every message, the other languages are translated from it with the same format specifiers. All languages AMX Mod X ships with are complete before a release.
- New languages are welcome, an unfinished one too: AMX Mod X shows the server language or English instead of a missing text. Leave a missing key out, do not copy the English text.
- A chat line is at most 187 bytes, a line in the console of a player 125. Cyrillic letters take two bytes each, Chinese characters three.

`python tests/check_lang.py` checks this and shows what is not translated.

## API for other plugins

- Declare it in `addons/amxmodx/scripting/include/myplugin.inc`. Only declarations and constants, no code.
- One prefix for cvars, natives and forwards: `mp_`. Prefixes are unique in the line, `s32_` belongs to `slot32.inc`.
- Natives: `mp_verb_object`, at most 31 characters. They print nothing. An invalid player is `log_error`, an ordinary refusal is `false`.
- Forwards: `mp_event_pre` can be cancelled with `PLUGIN_HANDLED`, `mp_event_post` is called only if the action happened and gets the old values.
- Call `register_library("myplugin")` in `plugin_natives`.
- Document every parameter, the return value, the errors and the version it appeared in.
- Published names, parameters and meaning never change. Add a new native, mark the old one with `#pragma deprecated`, remove it only in a major version.

## Dependencies

- Other plugins of the line are optional. The plugin must load and work without them.
- Use a native filter that lets through only the natives of that plugin, and check `LibraryExists` in `plugin_cfg`.
- The order in `plugins.ini` must not matter.
- A required plugin goes first in the Requirements section of the README.

## Tests

Every pull request goes through the same steps as a release:

1. **Build.** The release files are built with AMX Mod X 1.9. There is only one set of files, it works on 1.9 and 1.10, on Linux and Windows. A build with 1.10 checks that the source compiles there too.
2. **Test.** The release archive is installed on a real ReHLDS server and started with 1.9 and 1.10, on Linux and Windows. `tests/myplugin_test.sma` runs the commands on behalf of bots and checks the result.

Add a check for every fixed bug and call every native and forward at least once.

Server owners combine settings in every way. Settings that take part in one decision are tested in all combinations, with the values that matter: off, on, default, both limits, a wrong one, and with what a player may have chosen. The test works out the expected result from the README, not from the code, and names the combination that is wrong. A new cvar joins this test in the same pull request. A version or a system is supported only if all of this passes on it.

Before a release `tests/MODES.md` lists the game modes and states: bomb, hostage and VIP maps, maps without a goal, both teams, spectators, dead players, round restarts, team and map changes, a full server. For each of them it says whether the feature has to work there, what happens, and whether bots or a person checked it.

Bots do not receive chat, sounds, menus, HUD or console messages. Check them with the game client on both versions of AMX Mod X before a release and in every pull request that changes them. Write down in the pull request what was checked, on which version, and what was not.

To run everything locally on Linux (or WSL) with 32-bit libraries installed:

```bash
export AMXX=1.9
bash ci/fetch.sh
bash ci/build.sh
bash ci/install_server.sh
bash tests/run_server.sh
```

On Windows the last two steps and `fetch.sh` work in Git Bash with `PLATFORM=windows`. The compiler scripts are for Linux.

Versions and checksums of the tools are in `ci/versions.sh`.

The files in `ci/`, `.github/` and the scripts in `tests/` are the same in all plugins, do not change them here. What is special about this plugin goes into `ci/plugin.sh`.

## Branches and builds

- `main` is the current development and always works. Changes get there only through pull requests with all checks green. There is no `develop` branch.
- Work in `feature/<what>` or `fix/<what>`. The branch is deleted when the pull request is merged.
- **Stable:** a tag `vX.Y.Z` publishes a release. Only these versions are for normal servers.
- **Development:** every merge into `main` replaces the files of the pre-release `dev`. Its version looks like `1.2.0+a1b2c3d`. It is for testing and is not on the website.
- An urgent fix of an older version is made in `release/1.2.x`, started from the tag, when `main` already has changes that are too early to release. The same fix also goes to `main`.

## Changelog and pull requests

- A change that users notice gets an entry in `CHANGELOG.md` under `Unreleased`, in the same pull request. Sections: Upgrading, Added, Changed, Fixed, Removed.
- Write what changed for the user, not which code was edited.
- One pull request, one topic. They are squashed into one commit. The title is imperative, up to 72 characters, for example `Add a cooldown between resets`.

## Releases

1. Change `PLUGIN_VERSION`, rename `Unreleased` in `CHANGELOG.md` to the version with the date, and merge it into `main`. By [semantic versioning](https://semver.org): fixes raise the last number, new cvars, natives and forwards the middle one, removed or changed ones the first one.
2. Push a tag with the same version:

    ```bash
    git tag -a v1.1.0 -m "v1.1.0"
    git push origin v1.1.0
    ```

Requirements or manual steps for server owners also raise the first number. A published release is never changed, mistakes are fixed in a new version. The release contains `manifest.json`, which the updater reads.

The workflow checks that the tag matches `PLUGIN_VERSION`, runs all the tests and publishes a release with the archive, the compiled plugin and the notes from the changelog. Release builds use AMX Mod X 1.9, so they work on 1.10 as well.
