#!/usr/bin/env python3
"""Writes TabardMaker/Data.lua: the numbers and colors of the guild tabards, from the game's tables.

  python3 tools/data.py 1.60.1.71619      (the build of the game, needs the network)

Every texture comes in pairs, one pair per color: the lower half of the tabard, then the upper one.
The script stops if a new build breaks that rule.
"""
import csv
import io
import sys
import urllib.request
from pathlib import Path

OUT = Path(__file__).resolve().parent.parent / "TabardMaker" / "Data.lua"
UPPER, LOWER = 3, 4      # Component
STYLES = 6               # border styles 6 to 9 are blank textures


def table(name, build):
    request = urllib.request.Request(f"https://wago.tools/db2/{name}/csv?build={build}", headers={"User-Agent": "curl/8"})
    with urllib.request.urlopen(request, timeout=60) as answer:
        return list(csv.DictReader(io.StringIO(answer.read().decode("utf-8-sig"))))


def first_files(rows, key, colors):
    """value -> file of its lower half in color 0, once the rule is checked."""
    files = {}
    for row in rows:
        value = int(row[key]) if key else 0
        files.setdefault(value, {})[int(row["Component"]), int(row["Color"])] = int(row["FileDataID"])
    for value, found in files.items():
        for color in range(colors):
            for component in (LOWER, UPPER):
                assert found[component, color] == found[LOWER, 0] + 2 * color + (component == UPPER), (key, value, color)
    return [files[value][LOWER, 0] for value in sorted(files)]


def runs(files):
    """Regular stretches: (first value, its file, files between two values, how many)."""
    found, i = [], 0
    while i < len(files):
        j = i + 1
        step = files[j] - files[i] if j < len(files) else 2
        while j < len(files) and files[j] - files[j - 1] == step:
            j += 1
        found.append((i, files[i], step, j - i))
        i = j
    return found


def colors(rows):
    return [f'{int(r["Red"]):02x}{int(r["Green"]):02x}{int(r["Blue"]):02x}' for r in sorted(rows, key=lambda r: int(r["ID"]))]


def main(build):
    emblem = colors(table("GuildColorEmblem", build))
    border = colors(table("GuildColorBorder", build))
    background = colors(table("GuildColorBackground", build))
    emblems = first_files(table("GuildTabardEmblem", build), "EmblemID", len(emblem))
    plain = [r for r in table("GuildTabardBorder", build) if r["Tier"] == "0" and int(r["BorderID"]) < STYLES]
    borders = first_files(plain, "BorderID", len(border))
    cloth = first_files([r for r in table("GuildTabardBackground", build) if r["Tier"] == "0"], None, len(background))

    def stretch(name, files):
        lines = "".join("    { %d, %d, %d, %d },\n" % run for run in runs(files))
        return f"ns.{name} = {{\n{lines}}}\n"

    def palette(values):
        lines = [values[i:i + 10] for i in range(0, len(values), 10)]
        return "{\n" + "".join("        " + " ".join(f'"{v}",' for v in line) + "\n" for line in lines) + "    }"

    OUT.write_text(
        f"-- Tabard Maker - Data: the game's tabard textures and colors. Made by tools/data.py, build {build}.\n"
        "local ADDON, ns = ...\n\n"
        "-- How many emblems, emblem colors, borders, border colors and backgrounds\n"
        f"ns.COUNTS = {{ {len(emblems)}, {len(emblem)}, {len(borders)}, {len(border)}, {len(background)} }}\n\n"
        "-- { first value, its file, files from one value to the next, how many values }\n"
        "-- The file is the lower half in the first color; each color then takes two files, lower and upper half.\n"
        + stretch("EMBLEM_FILES", emblems) + stretch("BORDER_FILES", borders)
        + f"ns.BACKGROUND_FILE = {cloth[0]}\n\n"
        "-- [part] = its colors, in the game's order\n"
        f"ns.COLORS = {{\n    [2] = {palette(emblem)},\n    [4] = {palette(border)},\n    [5] = {palette(background)},\n}}\n",
        encoding="utf-8", newline="\n")
    print(f"{len(emblems)} emblems, {len(borders)} borders, {len(emblem)}/{len(border)}/{len(background)} colors")


if __name__ == "__main__":
    if len(sys.argv) != 2:
        sys.exit(__doc__)
    main(sys.argv[1])
