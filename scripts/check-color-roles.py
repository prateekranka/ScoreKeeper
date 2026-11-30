#!/usr/bin/env python3
"""Fail when feature code uses a colour primitive instead of a colour role.

Screens and components must use `PipColor` roles (Theme/ClubhouseTheme.swift).
`ClubhouseTheme` primitives are allowed only in Theme/ and inside artwork
regions listed in ART below. Run from the repository root:

    python3 scripts/check-color-roles.py
"""
import pathlib
import re
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent / "ScoreKeeper"

# File -> (first line marker of the artwork region, end marker or None for end of file)
ART = {
    "Views/Components/ClubhouseComponents.swift": ("enum PipCountIllustrationAsset", None),
    "Views/Components/GameTypeTile.swift": ("struct GameTypeArtwork", None),
    "Views/Components/ScoringComponents.swift": ("private struct ToolArtwork", "struct ScoreboardHeader"),
    "Views/Components/AppSurfaces.swift": ("private struct DieScene", "final class GameNightTimer"),
}
PRIMITIVE = re.compile(r"ClubhouseTheme\.\w+")
RAW = re.compile(r"Color\((?:red|hue|white|\.sRGB|light:)|Color\.(?:blue|red|yellow|green|orange|pink|purple|teal|gray)\b")

problems = []
for path in sorted(ROOT.rglob("*.swift")):
    rel = path.relative_to(ROOT).as_posix()
    if rel.startswith("Theme/"):
        continue
    art = ART.get(rel)
    in_art = False
    for number, line in enumerate(path.read_text().splitlines(), 1):
        if art:
            if art[0] in line:
                in_art = True
            if art[1] and art[1] in line:
                in_art = False
        if in_art:
            continue
        if PRIMITIVE.search(line) or RAW.search(line):
            problems.append(f"{rel}:{number}: {line.strip()[:120]}")

if problems:
    print("Use a PipColor role, not a primitive or a raw colour:")
    print("\n".join(problems))
    sys.exit(1)
print("Colour roles: no primitive or raw colour outside Theme/ and artwork.")
