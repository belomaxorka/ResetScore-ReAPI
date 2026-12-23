"""Checks the language files: same keys and format specifiers everywhere, nothing too long for the chat."""
import re
import sys
from pathlib import Path

CHAT_LIMIT = 187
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
    if used != set(english):
        errors.append(f"{path.name}: keys used in the code and present in [en] differ: {sorted(used ^ set(english))}")
    for code, texts in languages.items():
        if texts.keys() != english.keys():
            errors.append(f"{path.name}: [{code}] keys differ from [en]: {sorted(texts.keys() ^ english.keys())}")
        tag = max((chat_length(t) + 1 for k, t in texts.items() if k.endswith("_TAG")), default=0)
        for key, text in texts.items():
            if SPECIFIER.findall(text) != SPECIFIER.findall(english.get(key, text)):
                errors.append(f"{path.name}: [{code}] {key}: format specifiers differ from [en]")
            if tag + chat_length(text) > CHAT_LIMIT:
                errors.append(f"{path.name}: [{code}] {key}: longer than {CHAT_LIMIT} bytes")
    print(f"{path.name}: {len(languages)} languages, {len(english)} keys")


for file in sorted((ROOT / "data/lang").glob("*.txt")):
    check(file)
print("\n".join(errors))
sys.exit(bool(errors))
