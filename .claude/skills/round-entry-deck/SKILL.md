---
name: round-entry-deck
description: Model-check the handwriting score deck (RoundEntryDeckView and the scoring views that present it) with TLA+. Use before and after any change to RoundEntryDeckView.swift, ScoreRecognizer.swift, or the submitRound/onSubmit/onCancel code in GenericScoringView, WhatsForDinnerScoringView, or Phase10ScoringView, and when a round saves twice, a score lands on the wrong player, or the deck gets stuck.
---

# Round entry deck: formal check

The deck is a state machine hidden in `@State` vars of
`ScoreKeeper/Views/Scoring/RoundEntryDeckView.swift`: `entryState`
(drawing, recognizing, confirming, manual, noInk, unreadable),
`recognitionRequestID`, `currentIndex`, `scores`, `isExiting`, and
`submissionErrorMessage`. Handwriting recognition is async, so a result can
come back after the user moved on. The model checks every order of taps and
async returns for two players.

## The rules

| Rule | Plain words | Harm if it breaks |
|---|---|---|
| `ScoreComesFromOwnInk` | A player's round score is either typed, or read from that player's own ink. | One player's handwriting is saved as another player's score. |
| `OneRoundPerDeck` | One deck saves one round. | A duplicate round is saved; totals and the winner are wrong. |

## Run it

From the repo root:

```sh
verification/tlc.sh verification/round-entry-deck            # every rule, findings included
verification/tlc.sh verification/round-entry-deck holds.cfg  # only rules that hold today
verification/drift.sh verification/round-entry-deck          # covered files changed since last sync?
```

Needs `mise` (`brew install mise`); the first run downloads pinned TLC 1.7.4
and Temurin 25. A run takes about one second. `holds.cfg` must pass. The full config passes too: no open findings.


Read every TLC result, and draw the flow, with the pstack `/statechart`
skill. The chart scope is `verification/round-entry-deck/chart/`
(`RoundEntryDeckChart.tla` plus `view.mjs`, which hold the reader's labels).
`chart/RoundEntryDeck.tla` is a copy of the main model; copy the main model
over it before you draw. Write the output folder outside the repo.

## Fixed finding (2026-11-10)

`OneRoundPerDeck` used to break with Reduce Motion on: a cover deck could
save the same round twice while its cover dismissed. Fix: `performExit` now
sets `isExiting = true` with either motion setting, before the completion
runs. Proof the rule can fail: put `exiting' = ~reduceMotion` back in
`SaveSucceeds`. It was never replayed on a device.

## Coverage

| Model action | Swift code |
|---|---|
| `YouAskToReadTheScore` | `recognizeCurrent()`; footer button when the current player has no score |
| `TheCanvasIsCaptured` | `handleCaptureEvent(_:)` up to the `Task` |
| `TheReaderAnswers` + `ResultGuard` | the `Task` in `handleCaptureEvent`: every guard after `await ScoreRecognizer.recognize` |
| `YouConfirmTheReading` / `YouConfirmTheTypedScore` (`AcceptEffect`) | `accept(_:)`, including the auto-submit when `!inline` |
| `YouTypeItInstead`, `YouRedraw`, `YouClearTheScore`, `YouPickAnotherPlayer` | `showManualEntry()`, `redraw()`, `clear(for:)`, `switchPlayer(to:)` with `canRecognize`/`canClear`/`canSwitchPlayer` |
| `YouTapSaveRound`, `YouRetryTheSave`, `SaveSucceeds`/`SaveFails` | footer button, `submitRetainingDraftOnFailure()`, `retrySubmission()`, `performExit` |
| `open` / `TheDeckCloses` | inline deck rebuilt by `.id(entryRevision)` in `GenericScoringView`; `showDeck = false` in the two cover views |
| `YouCancel` | X button → `performExit(onCancel)` |
| `YouCloseTheSheet` | scoreboard layout (`scoreboard: true`, step 3): sheet `onDismiss` → `closeSheet()` → `redraw()`; dismiss is disabled while recognizing |
| (scoreboard taps) | band tap and "save round" with a missing score → `openSheet(for:)` → `switchPlayer(to:)` (`YouPickAnotherPlayer`); "next: name" → `switchPlayer(to:)`; `accept(_:)` picks `nextUnscoredIndex` (any unscored player in the model) |

Covered files and their blob hashes at the last sync are in
`verification/round-entry-deck/coverage.txt`.
Last confirmed: 2026-11-10 (after the fixes) at commit `25e66d07` plus the uncommitted working
tree of branch `test-audit-fixes-20261105` (the hashes are exact).

## Scope and bounds

- Two players; request ids up to 4 (`Bound`). `Order` gives the seat indexes.
  The model allows any unscored player next. It does not check total scores
  or the display order of tied cards.
- `ScoreRecognizer` itself is not checked; its result is any of success,
  no ink, unreadable.
- Undo, the Phase 10 stage toggle, and the persistence code are out of scope
  (see the `game-session-lifecycle` skill).
- `ScoreComesFromOwnInk` has two guards: the UI blocks switching and clearing
  while recognizing, and the result `Task` re-checks request id, player, and
  index. Only removing both breaks the rule. Keep both.

## When the code changes

1. Run `drift.sh`. For each changed file, read the diff and find the model
   action in the table above.
2. Change the model to match the code: one Swift state change = one model
   action. Do not merge steps that the code does across an `await`, a `Task`,
   or a SwiftUI dismissal.
3. Run `holds.cfg`. A new break is either a real bug or a modeling mistake.
   Replay the counterexample on the real code before you decide. Never weaken
   a rule to make it pass.
4. When the model again describes the code, rewrite `coverage.txt`
   (`git hash-object <path>` for each covered file) and update "Last
   confirmed" above. Do this only after step 3.
5. A new finding goes in the full config only, until the code is fixed.

Proof the check can fail: removing the four request/player/index checks in
`ResultGuard` and the `entry # "recognizing"` guard in
`YouPickAnotherPlayer` makes `ScoreComesFromOwnInk` break.

For bringing the model back in line after changes nobody rechecked, use
`/maintain-formal-verification-skill`.
