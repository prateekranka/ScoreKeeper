# Step 3: Scoreboard scoring screen from the canvas

Date: 25 November 2026. Branch `test-audit-fixes-20261105`. Not committed.
Evidence: `.scoring-step3-evidence-20261125/` (canvas pictures in `canvas/`, app screenshots in `after/`, contact sheets in `compare/`, model runs in `model-before/` and `model-after/`).

## What changed

| Part | Change | Canvas source |
| --- | --- | --- |
| Scoreboard screen | "round N", win rule, one `PlayerBandStack` of `ScoreBand`s in rank order, "undo" and "save round N" (`AppActionButton`). | Scoreboard `Hzd1j13CrW` |
| ScoreBand | Rebuilt from the library: rank badge, name, last-round arrow (open band), "Writing" bar, "+N entered", "Total score / round N", total, move arrow, "leading" / "tied for lead", mono PlayerMark. Under 400 pt and at accessibility sizes, the total column goes under the name. | ScoreBand, ScoreBand · narrow states |
| Draw score sheet | Tap a band (or "save round" with a missing score) to open a bottom sheet for one player: mark, name, total, "1 of 4", dots, ruled pad, "7? confirm / redraw", "minus / clear / type it", "next: name". | Draw Score `rgdmjHllI-` |
| Type it | Number keys 1–9, minus, 0, done; "write instead". | Type It `D0Wfqzl1YQ` |
| Could not read | Title, red notice "write again, or tap type it", pad "write it once more", "clear" and "type it". | Could Not Read `vz9AjuzauT` |
| Round saved | After a save: cards start in the old order with old totals, then show new totals, "+N", "up 1" / "down 1", "leads" / "tied", and move to the new order. Tap a card to settle; tap again to go back. Reduce Motion: settled at once. | Round Saved · Rank Shift `DdUtr7IVam` |
| Undo | Undo removes the last round at once and shows the toast "Round removed · Undo". Undo in the toast saves the same scores again. | 09 · States and feedback |
| AppActionButton | Now radius 18, 1 pt sheen edge (secondary: control border) and a soft shadow, as in the library. This also changes the buttons on Home and onboarding. | AppActionButton |
| Keyboard | ⌘Z undo, ⌘↩ save round, ⌘] next player. | 17 · Keyboard and pointer |

Files: `Views/Scoring/RoundEntryDeckView.swift` (new `scoreboard` layout; the deck state machine is the same), `Views/Scoring/GenericScoringView.swift` (Round saved, undo toast), `Views/Components/PlayerBandComponents.swift` (ScoreBand, PlayerBandStack), `Views/Components/AppSurfaces.swift` (AppActionButton), `Views/Components/FeedbackStates.swift` (toast bottom padding).

## Where the app is different from the canvas, and why

- **"round 5 of 8"**: the app has no round limit, only a target score. The screen shows "round N" and "first to X · highest wins" when there is a target.
- **"read score" button**: the canvas does not show how a drawing is read. The app reads only when you tap "read score" (the deck model needs one clear read action). Then "N? confirm / redraw" shows.
- **"type it" while "N?" shows**: it is disabled until you tap "redraw". The model allows "type it" only before a reading.
- **Type it**: no delete key (the canvas has none). Tap "write instead", then "type it" to start again.
- **Round saved**: one column of cards (the frame's card style). The Pip hop and the "show tied-first scenario" control are not built; the tied case shows "tied" on both leaders.
- **Seat colours**: bands use each player's own seat colour, so colours do not follow rank.

## Checks

- TLA+ `round-entry-deck` and `game-session-lifecycle`: pass before and after (full and holds configs). The deck model has one new action, `YouCloseTheSheet`, and the "next player after a confirm" choice is now any unscored player (cover deck: first seat; scoreboard: next in rank order). `coverage.txt` is not rewritten: the drift from steps 1–2 (Dinner, Phase 10, ScoringView, Home) is still not reviewed.
- `python3 scripts/check-color-roles.py`: pass.
- Build: pass. `tests/native-glass-scoring-capture.e2e.ts`: the full flow in light, dark, default and largest text, plus a Reduce Motion test. Both pass. Side-by-side pictures: `compare/canvas-vs-app.png`, `compare/dark-and-largest.png`.
- `tests/native-glass-step3-regression.e2e.ts` (run with `PIPCOUNT_NO_FOLD=1`): scoreboard target tie to the result; Dinner and Ten Phases still save a typed round. All 3 pass.
- Test helpers in `tests/native-glass-flows.ts` now use the sheet and leave the Round saved screen.

## What is left

1. What's for Dinner and Ten Phases: same pattern (they still use the cover deck).
2. Landscape and iPad frames: Scoring `bD8eDcY3Co`, Type It `gO8vkurqbS`, Could Not Read `X77zS1FRoh`.
3. Game Over `u7aiQQA9K1`.
4. XCTest UI tests in `ScoreKeeperUITests/` still use the old inline layout in places; not run.
5. Review the steps 1–2 drift, then rewrite both `coverage.txt` files.
