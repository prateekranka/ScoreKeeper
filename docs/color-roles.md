# Colour roles (step 1)

Date: 24 November 2026

PipCount colours now have two layers, as on the Doop canvas:

1. **Primitives** (`ClubhouseTheme`, Theme/ClubhouseTheme.swift): raw values named by hue or material, such as `blue`, `paper` and `brass`. Each has a light and a dark value.
2. **Roles** (`PipColor`, same file): names for a job, such as `accentPrimary` (main action fill) or `textSecondary`. Each role points to one primitive. The Swift names follow the canvas names: `PipColor.surfacePage` is `--surface-page`.

Screens and components use roles only. Artwork (Pip, game tile art, Bauhaus compositions, the 3D die) can use primitives, because there the colour is the art.

## Check

```sh
python3 scripts/check-color-roles.py
```

The check fails when a file outside Theme/ and the artwork regions uses a `ClubhouseTheme` primitive or a raw colour. The artwork regions are listed at the top of the script.

## Role list

| Role | Job | Canvas token |
| --- | --- | --- |
| `surfacePage`, `surfaceCard`, `surfaceSunken`, `surfaceRaised`, `surfaceTint` | Screen ground, cards, wells, raised surfaces, blue wells | `--surface-*` |
| `surfaceInverse`, `textOnInverse` | Solid ink fills and their text | `--surface-inverse`, `--text-on-inverse` |
| `surfaceDark` | Bars that stay dark in both modes | `--surface-dark` |
| `textPrimary`, `textSecondary` | Body and secondary text | `--text-primary`, `--text-secondary` |
| `textLink` | Blue text and links | `--text-link` |
| `textDanger` | Red text: errors, stamps, "end game" | `--text-danger` |
| `textOnAccent`, `textOnHighlight` | Text on blue or red fills, text on yellow fills | `--text-on-accent`, `--text-on-highlight` |
| `borderHairline`, `borderPanel`, `borderStrong`, `borderFocus` | Lines and outlines | `--border-*` |
| `borderBold` | Full ink outlines | `--border-bold` |
| `accentPrimary` | Main action fill | `--accent-primary` |
| `accentDanger` | Destructive fill | `--accent-danger` |
| `accentUrgent` | Last 10 seconds of the timer | `--accent-urgent` |
| `accentHighlight` | Yellow fill: Pro offer, running timer, save round | `--accent-highlight` |
| `accentSuccess` | A win | `--accent-success` |
| `accentLeader`, `surfaceLeaderWash` | Leader text and crown, leader row wash | `--accent-leader`, `--surface-leader-wash` |
| `surfaceSelected` | Selected chips and controls | `--surface-selected` |
| `tintBlue`, `tintRed`, `tintYellow`, `tintGreen` | Colours that name a thing: game types, tools, statistics, decorative rules | `--tint-*` |
| `seat(_:)`, `borderSeatSwatch`, `seatBandMix` | Player colours | `--seat-*`, `--border-seat-swatch`, `--seat-band-mix` |
| `shadowCard`, `shadowArt`, `effectSheen` | Effects | `--shadow-*`, `--effect-sheen` |

## Canvas alignment (24 November 2026)

Rule: the Doop canvas is always correct. The app now matches the canvas in these items:

| Item | Before | Now (canvas) |
| --- | --- | --- |
| Seat colours | 9 seats differed | All 15 seats match `--seat-*` |
| Player mark outline | Ink at 25%, 1 pt | Seat edge colour (`--seat-N-edge`), 1.5 pt |
| Card shadow, dark mode | Black at 17% | Black at 55% (`--shadow-card`) |
| Sheen, dark mode | White at 68% | Paper at 16% (`--effect-sheen`) |
| Deep blue | #1F44B5 / #2E54CC | #07349F / #7DA1FF (`--palette-blue-deep`) |
| UI font | Mallow | Allo (`--font-ui`, "Allo Variable") |
| Tabs | Home, Games, History, Stats, and a floating island on wide screens | Home, Games, You (`AppTabBar`); native tab bar, sidebar on iPad |

New roles from the canvas include `textOnSelected`, `textOnSuccess`, `borderControl`, `surfaceDisabled`, `textOnDisabled`, `seatEdge(_:)`, `effectGrain`, and `artPipBackdrop`.

### Font

Allo is by Josh Puckett, under the SIL Open Font Licence 1.1 (see `ScoreKeeper/Fonts/Allo/OFL.txt`). The app bundles 18 static instances made from the variable font: `Allo-*` (optical size 14) for text, and `AlloDisplay-*` (optical size 32) for sizes from 24 points. `PipFont` (was `MallowFont`) picks the instance. The Mallow files are still on disk but are not in the app.

### You tab

"You" holds three sections: history (all games), players and stats (players, head to head), and settings (Pro, support and legal). Browse screens keep the tab bar. Game screens (setup, scoring, game over) hide it.

The floating island is retired on the canvas, so the app does not show it on any screen now. Screens use their standard layout and the native navigation bar on wide screens too. The island code is still in the project, unused, until the screens are rebuilt.

## What changed on screen

The role values are the old values, so most screens do not change. Two text colours changed on purpose, because the 15 November critique found low contrast:

- Blue text (round number, links, section labels) uses `textLink`. Light mode does not change. Dark mode changes from #2E54CC to #7C9BFF.
- Red text (errors, "end game", "time's up", "live", stamps) uses `textDanger`: #B81D15 in light mode (was #E1251B) and #FF6B60 in dark mode (was #D2281F).

## Decisions for screen work

- **Red main actions.** "Play again" and the timer "start" button use `tintRed` to keep today's look. A main action normally uses `accentPrimary`. Decide when you rebuild Game Over and the timer sheet.
- **Blue setup screen.** Add Players uses `tintBlue` as its page colour. The canvas Add Players frame decides if this stays.
- **November 24 drift check:** see `docs/doop-recheck-2026-11-24.md`. Step 1 did not change these values.
