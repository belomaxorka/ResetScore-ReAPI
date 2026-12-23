# Instructions for coding agents

Read [CONTRIBUTING.md](CONTRIBUTING.md) first: it has all the rules for code, API, translations, tests and releases. This file only adds what matters for agents.

If the private `standards` repository is next to this one (`../standards`), read its `STANDARDS.md` as well. Files that exist in its `shared/` directory are copies: change them there, not here.

## Before changing anything

- Read the plugin source, its language file and `tests/`. Follow what is already there.
- Look for a function in `slot32.inc` and in AMX Mod X or ReAPI before writing your own.
- Open the documentation of every native, forward and game message you are going to use, see Sources in `CONTRIBUTING.md`. Do not rely on memory. Check that it exists in AMX Mod X 1.9.

## While working

- Start a branch from the latest `main`, never commit to `main`. After the merge switch back to `main`, pull and delete your local branch.
- One pull request, one topic. List unrelated problems, do not fix them on the way.
- Do not add anything to `slot32.inc` without two named users. If you think a function belongs there, say so in the pull request instead.
- Comments only in English and only where the code needs an explanation.
- Do not rename or change a published cvar, language key, native or forward. Add a new one.
- Do not copy code, texts or API names from closed or paid plugins, or from code without a compatible license.
- Every new message needs all languages that the file already has. Say in the pull request which ones are machine translated.

## Before finishing

- Run `python tests/check_lang.py` and build without warnings.
- Add a server test for every fixed bug and every new native or forward.
- Everything has to pass on every AMX Mod X version from Requirements. Never treat one version as proof for another.
- Say plainly what was not tested. Bots receive no chat, sounds or HUD: those need a check in the game.

## Only when the owner asks

- Merging, tags, releases.
- Repository settings that differ from the standard. The standard ones are applied with `../standards/tools/setup_repo.py`, the rest in the browser, see `STANDARDS.md`.
- New required dependencies.
- Raising the version of a tool in `ci/versions.sh`.
