"""Checks the language files: known keys, same format specifiers, nothing too long for the chat. Shows how much is translated."""
import re
import sys
from pathlib import Path

# The languages AMX Mod X ships with. Others are welcome too
LANGUAGES = "en de sr tr fr sv da pl nl es bp cz fi bg ro hu lt sk mk hr bs ru cn al pt".split()
# Texts of common.txt, a dictionary of AMX Mod X itself. A plugin that registers it needs no translations of them
COMMON = {"NO_ACC_COM", "MORE_CL_MATCHT", "CL_NOT_FOUND", "CLIENT_IMM", "CANT_PERF_DEAD", "CANT_PERF_BOT"}
CHAT_LIMIT = 187
TAG_LENGTH = 38  # longest tag, brackets, four color codes and a space
# console_print() shows a player 125 bytes. The rest is for long names and for what stands before the text
CONSOLE_LIMIT = 125 - 23
MAX_NUMBER = len("-2147483648")
ROOT = Path(__file__).resolve().parent.parent / "addons/amxmodx"
SPECIFIER = re.compile(r"%(?:%|[-+0-9.]*[a-zA-Z])")

errors = []


def parse(path):
    languages, current = {}, None
    for number, line in enumerate(path.read_bytes().decode("utf-8").splitlines(), 1):
        if not line.strip() or line.startswith(";"):
            continue
        if section := re.fullmatch(r"\[(\w\w)\]", line):
            if section[1] in languages:
                errors.append(f"{path.name}:{number}: duplicate language {section[1]}")
            current = languages[section[1]] = {}
        elif (entry := re.fullmatch(r"(\w+) = (.+)", line)) and current is not None:
            if entry[1] in current:
                errors.append(f"{path.name}:{number}: duplicate key {entry[1]}")
            current[entry[1]] = entry[2]
        else:
            errors.append(f"{path.name}:{number}: cannot parse: {line}")
    return languages


def chat_length(text):
    text = re.sub(r"\^[1-4]", "\1", text)
    return len(SPECIFIER.sub("0" * MAX_NUMBER, text).encode())


def check(path):
    languages = parse(path)
    english = languages.get("en")
    if not english:
        errors.append(f"{path.name}: no [en] section")
        return
    source = "".join(f.read_text("utf-8") for f in (ROOT / "scripting").glob("*.sma"))
    used = set(re.findall(r'"([A-Z]{2,}_[A-Z0-9_]+)"', source))
    if 'register_dictionary("common.txt")' in source:
        used -= COMMON
    if used != set(english):
        errors.append(f"{path.name}: keys used in the code and present in [en] differ: {sorted(used ^ set(english))}")
    for code, texts in languages.items():
        if unknown := texts.keys() - english.keys():
            errors.append(f"{path.name}: [{code}] keys that [en] does not have: {sorted(unknown)}")
        for key, text in texts.items():
            if SPECIFIER.findall(text) != SPECIFIER.findall(english.get(key, text)):
                errors.append(f"{path.name}: [{code}] {key}: format specifiers differ from [en]")
            if TAG_LENGTH + chat_length(text) > CHAT_LIMIT:
                errors.append(f"{path.name}: [{code}] {key}: longer than {CHAT_LIMIT} bytes")
            elif chat_length(text) > CONSOLE_LIMIT:
                errors.append(f"{path.name}: [{code}] {key}: longer than {CONSOLE_LIMIT} bytes, a player would not see the end in the console")
    # AMX Mod X shows the server language or English instead of a missing text
    codes = dict.fromkeys([*LANGUAGES, *languages])
    missing = {code: sorted(english.keys() - languages.get(code, {}).keys()) for code in codes}
    total = len(codes) * len(english)
    done = total - sum(map(len, missing.values()))
    print(f"{path.name}: {done * 100 // total}% translated")
    for code, keys in missing.items():
        if keys:
            print(f"  [{code}] not translated: {', '.join(keys)}")


# A file with a wrong name would be missing in the release, and the bots of the tests do not read messages
sources = "".join(f.read_text("utf-8") for f in (ROOT / "scripting").glob("*.sma"))
registered = set(re.findall(r'register_dictionary\("([^"]+)"\)', sources)) - {"common.txt"}
existing = {file.name for file in (ROOT / "data/lang").glob("*.txt")}
errors += [f"{name}: the plugin uses it, but there is no such file in data/lang" for name in sorted(registered - existing)]
errors += [f"{name}: the plugin does not use it" for name in sorted(existing - registered)]

for file in sorted((ROOT / "data/lang").glob("*.txt")):
    check(file)
print("\n".join(errors))
sys.exit(bool(errors))
