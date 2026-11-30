# Step 3 brief: rebuild the Scoreboard scoring screen from the canvas

Written 25 November 2026 for a new session. Read this whole file first.

## How to work with Bobby

- Reply in ASD-STE100 Simplified Technical English. Bobby is not technical: explain technical words. Use pictures and diagrams when they help.
- Keep replies between tool calls to one line; end-of-turn summaries to 1–2 sentences.
- Rule: **the Doop canvas is always correct.** When a canvas screen frame uses a component that the canvas library marks "retired", use the replacement that the library names.
- Do not commit unless Bobby asks. Nothing from steps 1–2 is committed yet (branch `test-audit-fixes-20261105`, HEAD `c27101dc`).

## Decisions already made (24–25 November)

1. Player rows use **ScoreBand** / **PlayerBandStack** (the library replacement for the retired "Player Score Card"). Take the screen layout from the frame, and the parts from the current library: ScoreBand, the new PlayerMark, AppActionButton (not "Legacy").
2. Rebuild **Scoreboard only** now (generic game type, `GenericScoringView`). What's for Dinner and Phase 10 follow later with the same pattern. Catan is canvas-only; skip it.
3. **Include the "Round saved" screen** (canvas "Round Saved · Rank Shift"): after "save round", show who moved up or down, then go back to the scoreboard.

## Target flow (canvas)

Scoreboard (player bands, "round N of M", "highest wins", undo, save round N) → tap a player → **Draw score** bottom sheet for one player (pad, "27?" confirm / redraw / minus / clear / type it, "next: maya", "1 of 4" dots) → side states **Type it** (number keys) and **Could not read** ("write it once more") → **save round** → **Round saved** (rank shift cards, "↑ up 1" / "↓ down 1", "leads", tied-first case) → back to the scoreboard.

Today the app puts the rows and an inline drawing pad on one screen (`RoundEntryDeckView(inline: true)`), with a yellow "save round" bar at the bottom. See `.scoring-step3-evidence-20261125/capture/` for current screenshots.

## Canvas access

- No Doop MCP in claude.ai sessions. Read the canvas through the built-in browser (Bobby is signed in to doop.design there). Use `javascript_tool` with `fetch` on these same-origin endpoints:
  - `/api/canvases/1mitlnGOiK` (pages, frames with HTML), `/api/canvases/1mitlnGOiK/tokens`, `/api/canvases/1mitlnGOiK/components` (signature, css, template, description).
  - Frame or component picture: open `https://doop.design/i/<frameId>.png?scale=1` in the browser (one per page load; images render on demand).
- Frames: Scoreboard `Hzd1j13CrW`, Draw Score `rgdmjHllI-`, Type It `D0Wfqzl1YQ`, Could Not Read `vz9AjuzauT`, Round Saved · Rank Shift `DdUtr7IVam`, Game Over `u7aiQQA9K1`; landscape Scoring `bD8eDcY3Co`, Type It `gO8vkurqbS`, Could Not Read `X77zS1FRoh`; library: 04 Scoring component library `yGfQr5x3kB`, ScoreBand narrow states `log1rX8wAz`, 07 Motion choreography, 09 States and feedback, 17 Keyboard and pointer (⌘Z undo, ⌘↩ save round, focus order).
- Components to read: ScoreBand, PlayerBandStack, PlayerMark, AppActionButton, ScoreDrawPad, ScoreConfirm, TypedScoreEntry, NumericScoreEntry, ScoreReadRecovery, ScoreboardHeader, RoundBanner, StandingsList, UndoToast, AppNavigationBar.
- Open question to check on the canvas: does "undo" on the scoreboard remove the last round at once and show an UndoToast ("Round removed · Undo"), as on page 09?

## Code map

- `ScoreKeeper/Views/Scoring/GenericScoringView.swift` (save, undo, reconcile), `RoundEntryDeckView.swift` (738 lines, the handwriting deck state machine), `ScoringView.swift` (router per game type).
- `ScoreKeeper/Views/Components/PlayerBandComponents.swift` (`ScoreBandData`, `ScoreBand`, `PlayerBandStack`, standalone, not used on screens yet), `PlayerMark.swift`, `ScoringComponents.swift` (`ScoringScreenLayout`, headers, tools), `FeedbackStates.swift` (UndoToast, LoadingState, EmptyState, ErrorState from step 2), `AppSurfaces.swift` (`AppActionButton`).
- Theme: `Theme/ClubhouseTheme.swift` (`ClubhouseTheme` primitives, `PipColor` roles named like canvas tokens), `Theme/AppFonts.swift` (`PipFont`, Allo), `Theme/PlayerColors.swift`.
- Notes: `docs/color-roles.md`, `docs/feedback-states.md`, `docs/doop-recheck-2026-11-24.md`, `docs/known-test-failures-2026-11-24.md`.

## Required checks

1. **Model checks before and after** changing the deck, round saving or undo: run the project skills `round-entry-deck` and `game-session-lifecycle` (`.claude/skills/`, TLA+). Do the "before" run first and keep the result.
2. `python3 scripts/check-color-roles.py` must pass (roles only; primitives only in artwork).
3. Build and test on Bobby's Mac. `device_bash` is a Linux VM with no Xcode; run Mac commands with the `Control_your_Mac__osascript` tool, in the background, and poll the log:
   `do shell script "cd /Users/prateekranka/Cowork/ScoreKeeper; (/bin/bash <script> > <log> 2>&1 < /dev/null) > /dev/null 2>&1 & echo started"`
   - Build script pattern: `.feedback-states-evidence-20261125/build-and-e2e.sh` (xcodebuild to `.build/DerivedData-roles`).
   - e2e pattern: `.feedback-states-evidence-20261125/run-e2e.sh` (simulator `A9A5BA1E-3869-4165-8EE5-F631217E49CA`, iPhone 17 Pro, iOS 26.5; `npx e2e run <files> --output <dir>`).
   - `tests/native-glass-scoring-capture.e2e.ts` opens the active game from Home with `-break-ui-data` and takes screenshots. Extend it for the new flow.
4. Tests that use the old scoring names (`submit_round_button`, `Round 1 running totals`, `running_total_*`) must be updated to the new screen. Keep accessibility identifiers where the job is the same.
5. Compare screenshots with the canvas frames in light, dark and the largest text size, and check Reduce Motion.
6. Deletion is off in Bobby's folder: move unwanted files to a `_to_delete/` folder.

## Done means

- Scoreboard games use the new screen; Dinner and Phase 10 still work as before.
- The deck rules still hold (model checks pass before and after).
- Build passes; the scoring e2e flow passes; the screenshots match the canvas.
- A short note in `docs/` lists what changed and what is left (Dinner, Phase 10, landscape).
