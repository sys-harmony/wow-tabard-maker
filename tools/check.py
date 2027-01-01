#!/usr/bin/env python3
"""Checks the emblem themes and the 9 language files of Tabard Maker.

    python3 tools/check.py

Stops with an error (exit code 1) when something would break or look wrong in game;
prints warnings for things worth a look. Uses only the Python standard library.
"""
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent / "TabardMaker"
LOCALES = ["enUS", "frFR", "deDE", "esES", "itIT", "ptBR", "ruRU", "koKR", "zhTW"]

errors, warnings = [], []


def read(name):
    return (ROOT / name).read_text(encoding="utf-8")


# --- Game data and themes ----------------------------------------------------
data = read("Data.lua")
counts = [int(n) for n in re.search(r"ns\.COUNTS = \{ ([\d, ]+) \}", data).group(1).split(",")]
for name, count in (("EMBLEM_FILES", counts[0]), ("BORDER_FILES", counts[2])):
    block = re.search(name + r" = \{\n(.*?)\n\}", data, re.S).group(1)
    covered = [value for first, many in re.findall(r"\{ (\d+), \d+, \d+, (\d+) \}", block)
               for value in range(int(first), int(first) + int(many))]
    if covered != list(range(count)):
        errors.append(f"Data.lua: {name} does not cover its {count} values once each")
for part, block in re.findall(r"\[(\d)\] = \{(.*?)\n    \}", data, re.S):
    found = len(re.findall(r'"[0-9a-f]{6}"', block))
    if found != counts[int(part) - 1]:
        errors.append(f"Data.lua: {found} colors for part {part}, expected {counts[int(part) - 1]}")

themes = re.findall(r'\{ "([A-Z]+)", (\d+), \{([\d,\s]+)\} \}', read("Themes.lua"))
listed = []
for name, icon, numbers in themes:
    emblems = [int(n) for n in re.findall(r"\d+", numbers)]
    listed += emblems
    if int(icon) not in emblems:
        errors.append(f"theme {name}: its button shows emblem {icon}, which is not in it")
for emblem in sorted({e for e in listed if listed.count(e) > 1}):
    errors.append(f"emblem {emblem} is in two themes")
for emblem in sorted(set(range(counts[0])) ^ set(listed)):
    errors.append(f"emblem {emblem} is in no theme, or does not exist")

# --- Languages ---------------------------------------------------------------
STRING = r'"((?:[^"\\]|\\.)*)"'


def parse(locale):
    text = read(f"Locales/{locale}.lua")
    strings = {}
    for key, value in re.findall(r"^L\.(\w+)\s*=\s*" + STRING + r"\s*$", text, re.M):
        if key in strings:
            errors.append(f"{locale}: L.{key} defined twice")
        strings[key] = value
    lines = len(re.findall(r"^L\.\w+\s*=", text, re.M))
    if lines != len(strings):
        errors.append(f"{locale}: {lines - len(strings)} line(s) this script cannot read")
    return strings


def placeholders(text):
    return re.findall(r"%[%\w]", text)


english = parse("enUS")
for locale in LOCALES:
    strings = parse(locale) if locale != "enUS" else english
    for key in sorted(set(english) - set(strings) - {"ADDON_NAME"}):
        errors.append(f"{locale}: L.{key} missing")
    for key in sorted(set(strings) - set(english)):
        errors.append(f"{locale}: L.{key} does not exist in English")
    for key, value in strings.items():
        if key in english and placeholders(value) != placeholders(english[key]):
            errors.append(f"{locale}: L.{key} has {placeholders(value)}, English has {placeholders(english[key])}")
        if not value.strip():
            errors.append(f"{locale}: L.{key} is empty")
        if locale not in ("enUS", "frFR") and value == english.get(key) and len(value) > 12:
            warnings.append(f"{locale}: L.{key} is still in English")
        # In French, : ! ? and % take a space before them; the texts of the game follow it too.
        if locale == "frFR" and re.search(r"\w[:!?](?:\s|$)", value):
            errors.append(f"frFR: L.{key}: space missing before : ! or ?")
for name, _, _ in themes:
    if f"THEME_{name}" not in english:
        errors.append(f"L.THEME_{name} missing")

# --- Texts used by the code --------------------------------------------------
code = "\n".join(p.read_text(encoding="utf-8") for p in sorted(ROOT.glob("*.lua")))
used = {key for key in english if key.endswith("_TT") and key[:-3] in english}
used |= set(re.findall(r"\bL\.([A-Z]\w+)", code)) | set(re.findall(r'"([A-Z]+_[A-Z_]+)"', code)) & set(english)
for prefix in re.findall(r'L\["([A-Z]+_)"', code):
    used |= {key for key in english if key.startswith(prefix)}
for key in sorted(set(re.findall(r"\bL\.([A-Z]\w*[A-Z])\b", code)) - set(english)):
    errors.append(f"the code uses L.{key}, which does not exist")
for key in sorted(set(english) - used):
    warnings.append(f"L.{key} is not used by the code")

for binding in re.findall(r'<Binding name="(\w+)"', read("Bindings.xml")):
    if f"BINDING_NAME_{binding}" not in code:
        errors.append(f"Bindings.xml: {binding} has no name")
toc = read("TabardMaker.toc")
for path in sorted(ROOT.rglob("*.lua")):
    if str(path.relative_to(ROOT)).replace("/", "\\") not in toc.splitlines():
        errors.append(f"{path.name} is not in TabardMaker.toc")

for message in warnings:
    print("warning:", message)
for message in errors:
    print("ERROR:", message)
print(f"{len(listed)} emblems in {len(themes)} themes, {len(english)} texts, "
      f"{len(LOCALES)} languages: {len(errors)} error(s), {len(warnings)} warning(s)")
sys.exit(1 if errors else 0)
