# Development guide

These rules apply to this plugin and are meant to be reused in other plugins by the same author.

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
- Comments explain why, not what.

## Practices

- **Commands.** Console commands return `PLUGIN_HANDLED`, otherwise the game answers "Unknown command". Chat commands return `PLUGIN_CONTINUE`, or `PLUGIN_HANDLED_MAIN` to hide the message without taking it from other plugins.
- **Per-player data.** Size arrays as `MAX_PLAYERS + 1` and clear the slot in `client_putinserver`: slots are reused.
- **Messages.** Get ids with `get_user_msgid`, never hardcode them. Fill every field with the value the game itself would send.
- **Flooding.** Anything a player can trigger that is sent to everyone needs a cooldown.
- **Settings.** Use `create_cvar` with a description and limits, `bind_pcvar_*` to read it, and `AutoExecConfig` to create the config. Prefix cvars with a short plugin name.

## Translations

- Every message goes through the language file, printed with `%l`.
- Chat messages look the same in all plugins: `^1[^4PluginName^1] ^3Message`. The brackets have the default chat color, the plugin name is green, the message has the color of the player's team.
- The plugin name in the tag is a cvar. The brackets and colors are added by the code, so language files contain only text.
- `[en]` has every message, the other languages are translated from it with the same format specifiers. All languages AMX Mod X ships with are complete before a release.
- New languages are welcome, an unfinished one too: AMX Mod X shows the server language or English instead of a missing text. Leave a missing key out, do not copy the English text.
- A chat line is at most 187 bytes. Cyrillic letters take two bytes each, Chinese characters three.

`python tests/check_lang.py` checks this and shows what is not translated.

## Tests

Every pull request is built with AMX Mod X 1.9 and 1.10. The plugin is then started on a real ReHLDS server, where `tests/resetscore_test.sma` runs the commands on behalf of bots and checks the result. Add a check there for every fixed bug.

Bots do not receive chat messages or sounds, so look at those in the game before a release.

To run everything locally on Linux (or WSL) with 32-bit libraries installed:

```bash
export AMXX=1.9
bash ci/fetch.sh
bash ci/build.sh
bash ci/install_server.sh
bash tests/run_server.sh
```

Versions and checksums of the tools are in `ci/versions.sh`.

## Releases

1. Change `PLUGIN_VERSION` ([semantic versioning](https://semver.org)) and merge it into `main`.
2. Push a tag with the same version:

    ```bash
    git tag v1.1.0
    git push origin v1.1.0
    ```

The workflow checks that the tag matches `PLUGIN_VERSION`, runs all the tests and publishes a release with the archive and the compiled plugin. Release builds use AMX Mod X 1.9, so they work on 1.10 as well.
