# Changelog

Versions follow [semantic versioning](https://semver.org).

## Unreleased

### Upgrading

- PluginUpdater only reports this version: `rs_hide_chat` and `rs_announce` are gone, so replace the files by hand.
- The lines `rs_hide_chat` and `rs_announce` in `configs/plugins/resetscore.cfg` do nothing any more and do no harm. You can delete them. If `rs_hide_chat` was `1`, `/rs` is seen in the chat again.
- The new automatic reset is on after the update, also if the existing config does not have `rs_auto_reset`. To turn it off, add `rs_auto_reset "0"` to `configs/plugins/resetscore.cfg` and change the map.
- Replace both `resetscore.amxx` and `data/lang/resetscore.txt`: the old language file does not have the new message.

### Added

- `rs_auto_reset`: when a player with the score 0:0 dies, the score is reset without `/rs`, and the player is told about it in the chat. This happens after every such death until the first frag. On by default.
- For developers: `rs_reset_pre` and `rs_reset_post` are called for the automatic reset too, with `iAdmin` 0.

### Fixed

- For developers: `resetscore.inc` and the README say that `iAdmin` is also 0 when `amx_resetscore` is used in the console of the server, and what happens while ResetScore is paused.
- Long messages in Bulgarian and Macedonian are no longer cut in the console.

### Removed

- `rs_hide_chat`: `/rs` is always seen in the chat, as it was by default.
- `rs_announce`: the other players are not told who has reset their own score, as it was by default. A reset by an admin is still shown according to `amx_show_activity`.

## 1.2.0 - 2026-12-24

### Upgrading

- Replace both `resetscore.amxx` and `data/lang/resetscore.txt`: the old language file does not have the new messages.
- The existing config stays as it is. To change the new settings, add `rs_access`, `rs_sound` and `rs_announce` to `configs/plugins/resetscore.cfg`.

### Added

- `amx_resetscore <name or #userid>`: admins reset the score of another player.
- `rs_access`: only players with one of these flags may reset their score. Everyone may by default.
- `rs_sound`: turns the sound off.
- `rs_announce`: tells the other players in the chat who has reset their score. Off by default.
- For developers: other plugins can reset the score, cancel a reset and learn about it, see `resetscore.inc`.
- `chat_tag` in `configs/slot32.ini`: one tag in the chat for all Slot32 plugins on the server, instead of `rs_tag`. Empty by default.
- A line with a link to the project in the console of the players, once in 5 minutes. To turn it off, set `console_ad = 0` in `configs/slot32.ini`.

### Changed

- The plugin is called `ResetScore` in the list of plugins, without `[ReAPI]`.

## 1.1.0 - 2026-12-23

### Upgrading

- Replace both `resetscore.amxx` and `data/lang/resetscore.txt`: the old language file does not have the new messages.
- The tag before the messages has moved from the language file to the `rs_tag` cvar.

### Added

- `rs_cooldown`: delay between two resets by the same player, 3 seconds by default.
- `rs_hide_chat`: hides the `/rs` command from the chat.
- `rs_tag`: tag before the messages.
- Translations into the languages AMX Mod X ships with.
- A message when there is nothing to reset. The scoreboard is not sent to everyone in that case.

### Changed

- Messages have the color of the player's team.
- The plugin is now released under the MIT license.

### Fixed

- `rs` and `resetscore` in the console no longer answer "Unknown command".
- The scoreboard update contains the real team of the player.

## 1.0.1 - 2024-03-24

### Added

- Console commands `rs` and `resetscore`.

## 1.0.0 - 2024-01-04

First release: `/rs` in the chat, colored messages, language file, sound after a reset.
