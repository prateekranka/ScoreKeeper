---
name: game-session-lifecycle
description: Model-check a game's life from first round to result (GameSession.isComplete, rounds, winnerID) across two iPad windows, with TLA+. Use before and after any change to round saving, undo, end game, auto-finish at a target score, the ten phases completion alert, the game engines' winner rules, or NavigationRouter, and when a finished game changes or shows the wrong winner.
---

# Game session lifecycle: formal check

A `GameSession` is "playing" until `isComplete` is set, by the end-game
alert (`ScoringView.endGame`, `Phase10ScoringView.finishGame`) or by the
scoreboard target (`GenericRoundPersistence.completeIfQualified`).
The app allows several iPad windows, each with its own `NavigationRouter`,
so the same game's scoring screen can be open in two windows at once. The
model checks every order of save, undo, end, window switch, and go-home for
all three game types.

## The rules

| Rule | Plain words | Harm if it breaks |
|---|---|---|
| `FinishedGameIsFrozen` | A finished game's rounds never change. | History, stats, and head-to-head use rounds that the result screen never saw. |
| `WinnerMatchesScores` | A finished game names the winner its final scores give. | The saved winner (`winnerID`) disagrees with the standings. |
| `TargetEndsTheGame` | A scoreboard game with a target ends as soon as a round reaches it. | Players keep scoring past the target. |

## Run it

From the repo root:

```sh
verification/tlc.sh verification/game-session-lifecycle            # every rule, findings included
verification/tlc.sh verification/game-session-lifecycle holds.cfg  # only rules that hold today
verification/drift.sh verification/game-session-lifecycle          # covered files changed since last sync?
```

Needs `mise`; the first run downloads pinned TLC and Java. About one second,
375k states. `holds.cfg` must pass. The full config passes too: no open findings.

Read every TLC result, and draw the flow, with the pstack `/statechart`
skill. The chart scope (one "what's for dinner" game) is
`verification/game-session-lifecycle/chart/` (`LifecycleChart.tla`,
`view.mjs`). `chart/GameSessionLifecycle.tla` is a copy of the main model;
copy the main model over it before you draw.

## Fixed finding (2026-11-10)

`FinishedGameIsFrozen` and `WinnerMatchesScores` used to break for "what's
for dinner" and "ten phases": with the same game open in two iPad windows,
ending it in one left the other free to score or undo. Fix: every round save,
undo, and end-game refuses a finished session, the scoring controls are
disabled for one, and `ScoringView.routeToResult` sends any scoring screen to
the result when `session.isComplete` turns true. UI tests:
`testGameFinishedElsewhereRoutes{Dinner,TenPhases}ScoringToResult` with the
`-end-game-elsewhere` launch seam. Proof the rules can fail: set
`Blocked == game = "scoreboard" /\ complete`.

Correction: the first version of this model let the user switch tabs on a
scoring screen. The app does not: tab buttons are only on tab roots and
`goHome` clears the stack. The two screens are two windows, not two tabs.

## Coverage

| Model action | Swift code |
|---|---|
| `YouSaveARound` | `GenericRoundPersistence.submit` (+ `completeIfQualified`), `WhatsForDinnerScoringView.submitRound`, `Phase10ScoringView.submitRound` (+ `pendingGameCompleteAlert`) |
| `YouUndoTheLastRound` | `GenericScoringView.undoLastRound`, `ScoringScreenLayout.undoLastRound` |
| `YouSaveARound` (again) | step 3: "Undo" in the "Round removed" toast → `GenericScoringView.restoreRemovedRound` → `GenericRoundPersistence.submit` (refuses a finished session) |
| `YouEndTheGame` | `ScoringView.endGame`, `Phase10ScoringView.finishGame` |
| `YouKeepPlaying` | "keep playing" in the ten phases alert |
| `TheScreenNoticesTheGameEnded` | `ScoringView.routeToResult` (`.onAppear`, `.onChange(of: session.isComplete)`) |
| `YouSwitchWindows`, `YouOpenTheGameFromHome`, `YouGoHome` | one `NavigationRouter` per window (`ScoreKeeperApp.swift`), `push`, `goHome`; `HomeView` in-progress list (`!isComplete` query) |
| `Winners`, `FirstWinner` | `GenericEngine.winners`, `WhatsForDinnerEngine.winners`, `Phase10Engine.winners`; `winnerIDs.first` uses the first tied winner in seat order |
| `TargetReached`, `PhasesDone` | `GenericEngine.isGameOver`, `Phase10Engine.isGameOver` |

Covered files and blob hashes: `verification/game-session-lifecycle/coverage.txt`.
Last confirmed: 2026-11-10 (after the fixes) at commit `25e66d07` plus the uncommitted working
tree of branch `test-audit-fixes-20261105`.

## Scope and bounds

- Two players, points 0 or 3 a round, target 5, at most 3 rounds.
- `MaxStage = 2` stands for stage 10: the phase rules depend on "reached the
  last stage", not on its number.
- Scoreboard win condition is "highest" only; the lowest-score option is not modeled.
- A save is one step and always succeeds. Save failure and rollback, the
  deck's own states, and SwiftData itself are out of scope (deck: see the
  `round-entry-deck` skill).
- Two windows. Tabs are not modeled: a scoring screen has no tab switcher.

## When the code changes

1. Run `drift.sh`; map each changed file to the table above.
2. Change the model to match the code, one Swift state change per action.
3. Run `holds.cfg`. Replay any new counterexample on the real code before
   you call it a bug or a model mistake. Never weaken a rule to make it pass.
4. When the model again describes the code, rewrite `coverage.txt`
   (`git hash-object <path>`) and update "Last confirmed". Only after step 3.
5. A new finding goes in the full config only, until the code is fixed.

Proof the check can fail: making the scoreboard save skip
`completeIfQualified` makes `TargetEndsTheGame` break.

For bringing the model back in line after unchecked changes, use
`/maintain-formal-verification-skill`.
