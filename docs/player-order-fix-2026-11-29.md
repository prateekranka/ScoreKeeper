# PipCount player order fix

November 29, 2026

PipCount shows players with equal standings in seat order. A seat is a player's position in the game setup list. Seat one has `Player.colorIndex == 0`. Players with equal standings have the same rank. The next rank skips the tied places, for example, 1, 1, 3.

## Seat check

| Source | Seat assignment |
| --- | --- |
| `PlayerSetupView` and `GameConfigView` | Each path takes the names in setup order. Each path assigns the index of each name to `Player.colorIndex`. |
| Saved players | The picker sends names in selection order. Setup fills empty seats first and then adds seats. `SavedPlayer.colorIndex` gives the saved name a color. Setup assigns a separate seat to each game player. |
| `GameOverView.playAgain` | The rematch copies each player's seat index. It creates players in seat order. |
| Onboarding | Sample rows have explicit colors and a fixed display order. They create no saved games. |
| Debug fixtures and previews | Game fixtures use separate indexes for each seat. The stress fixture assigns the index directly. Its saved roster can reuse colors. Debug fixtures use an in-memory store. Earlier stress fixtures could reuse indexes when the palette had eight colors. |
| Older game creation code | The stored-game creation paths in Git history assign indexes from the setup list. Rematches copy those indexes. |

`GameSession.playersInSeatOrder` sorts the existing relationship by `Player.colorIndex`. The SwiftData schema has the same stored properties. The game engines use the same score, stage, and winner rules. New completions save the first tied winner in seat order in `winnerID`. [Seat assignment search](../.player-order-evidence-20261129/proof/20261129T141559Z.VohKZY/seat-source-audit.txt)

## Player list audit

The search covers all Swift source files. Each row gives the decision for each search match in that file. The raw logs give the source line numbers.

| File or symbol | Previous order and current decision |
| --- | --- |
| `GameSession.players` | SwiftData stores the relationship. Use `playersInSeatOrder` when the game needs an ordered list. |
| `RoundEntryDeckView` | `entryOrder` used relationship indexes for equal totals. It now uses seat indexes. The player access, index checks, picker, band tap, labels, entry counts, and save checks all refer to the same ordered list. Draw score uses the score order on Scoreboard and seat order in the cover decks. |
| `GenericScoringView` | The Round saved cards used relationship indexes for equal old or new ranks. They now use seat indexes. The totals dictionary, score checks, and creation of score entries use player IDs. These uses need no order. |
| `GameEngine` | `rankedPlayers` used name order for equal standings. It now sorts the seat list by rank. The sort keeps the input order for equal standings. `rank(of:in:)` still counts players ahead. |
| `GenericEngine`, `WhatsForDinnerEngine`, and `Phase10Engine` | Winner arrays used relationship order. They now use seat order. Ten Phases applies stage progress before points. Target and progress checks still use order-independent searches. |
| `Phase10ScoringView` and `WhatsForDinnerScoringView` | Stage controls and Meal Reveal choices now use seat order. Score checks and writes use player IDs and need no order. |
| `ScoringComponents` | Score cards and round history rows now use seat order. Two labels only count players. The starting player tool still selects a player at random. |
| `GameOverView` | `sortedPlayers` uses the engine. Equal standings change from name order to seat order. The winner text and rematch used relationship order. They now use seat order. The new session still appends each copied player. |
| `GameDetailView` | `sortedPlayers` uses the engine. Equal standings change from name order to seat order. The winner text and round breakdown use seat order. The player count needs no order. |
| `StandingsList` | Game standings use the engine. Equal standings change from name order to seat order. |
| `ScorecardShareCard` | Rows use the engine. The text lists tied winners by seat. It used relationship order before. |
| `HomeComponents` | The active-game card uses the engine. The recent-game row now lists tied names and selects its first winner mark by seat. Both previously used relationship order. The fallback label only counts players. |
| `GameHistoryListView` | The result title and winner marks use seat order for ties. Both previously used relationship order. |
| `StatsCalculator` | A single-game first match now uses seat order. Searches for both players use membership checks. The names from all games still use alphabetical order because seats belong to one game. |
| `HeadToHeadView` and `PlayerStatsView` | A row that looks up one player in a game now selects the first matching seat. The matchup still shows the two players in the order the user selects. The session filter uses a membership check. |
| `HomeView` | The starter tool checks for players and selects one at random. The table overview takes a minimum or maximum score. These uses do not need seat order. |
| `PlayerSetupView` and `GameConfigView` | Both append players with indexes from the setup list. The saved-player picker sends its selected names in order. |
| `ScoreKeeperApp` | The debug fixture reads the ordered seat list to assign sample scores. Its winner comes from the same engine as a real game. The insert still appends players to the relationship. |
| `ComponentGallery` and `GameResultComponents` | The gallery sample, standings, and round breakdown use the ordered seat list. The gallery still builds the sample relationship from explicit indexes. |
| `PreviewSampleData` | The preview appends Alice with index 0 and Bob with index 1. |
| `ContentView`, `YouView`, and `ComponentGallery` | Route and gallery enum cases named `.players` do not read a game relationship. |

[Original search](../.player-order-evidence-20261129/proof/20261129T141559Z.VohKZY/players-before.txt) · [Remaining raw reads](../.player-order-evidence-20261129/proof/20261129T141559Z.VohKZY/players-after.txt) · [Seat-order reads](../.player-order-evidence-20261129/proof/20261129T141559Z.VohKZY/seat-reads-after.txt)

## Verification

Both TLA+ models passed their full and `holds.cfg` checks before and after the fix. The lifecycle model checks the first winner. Its `Order` represents seats. The deck model uses seat indexes. It can select any unscored player next, so it does not check the visual order. The model rules and state transitions are the same. The final drift reports contain the existing drift paths. The lifecycle coverage list records five verified model and engine changes.

| Command | Result |
| --- | --- |
| `python3 scripts/check-color-roles.py` | Pass. [Output](../.player-order-evidence-20261129/proof/20261129T141559Z.VohKZY/color-roles.log) |
| `swiftlint lint --strict --baseline .swiftlint-baseline.json` | Pass. Zero violations in 73 Swift files. [Output](../.player-order-evidence-20261129/proof/20261129T141559Z.VohKZY/swiftlint.err) |
| `xcodebuild build -project ScoreKeeper.xcodeproj -scheme ScoreKeeper -configuration Debug -destination id=$PIPCOUNT_DEVICE -derivedDataPath "$EVIDENCE/DerivedData"` | Pass before and after on the Sim Guard iPhone 18 Pro with iOS 27.2. [Before](../.player-order-evidence-20261129/proof/20261129T141559Z.VohKZY/build-before.log) · [After](../.player-order-evidence-20261129/proof/20261129T141559Z.VohKZY/build-after.log) |
| `verification/tlc.sh verification/round-entry-deck` and the same command with `holds.cfg` | Both pass. [Before](../.player-order-evidence-20261129/proof/20261129T141559Z.VohKZY/model-before/) · [After](../.player-order-evidence-20261129/proof/20261129T141559Z.VohKZY/model-after/) |
| `verification/tlc.sh verification/game-session-lifecycle` and the same command with `holds.cfg` | Both pass. [Before](../.player-order-evidence-20261129/proof/20261129T141559Z.VohKZY/model-before/) · [After](../.player-order-evidence-20261129/proof/20261129T141559Z.VohKZY/model-after/) |
| `verification/drift.sh verification/round-entry-deck` and `verification/drift.sh verification/game-session-lifecycle` | The final paths match the paths from before the fix. [Deck drift](../.player-order-evidence-20261129/proof/20261129T141559Z.VohKZY/model-after/round-entry-deck-drift-final.log) · [Lifecycle drift](../.player-order-evidence-20261129/proof/20261129T141559Z.VohKZY/model-after/game-session-lifecycle-drift-final.log) |
| `git diff --check` | Pass. |
| Unit tests | The project has a UI-test target and no unit-test target. App tests use TesterArmy. |

### TesterArmy

The tests used two Sim Guard iPhone 18 Pro simulators with iOS 27.2. Each run used an in-memory SwiftData store and a separate evidence directory. The new test opens one game three times after a 5–5 round. It checks the two seat positions, the first Draw score player, and both rank 1 rows at Game Over. Maya is seat one. Leo is seat two. The test passed on the fixed build. [Fixed-build report](../.player-order-evidence-20261129/proof/20261129T141559Z.VohKZY/after-order/artifacts/summary.md)

The baseline failed at the Game Over order assertion. In that run, the reopened Scoreboard showed Leo first at 5–5. Game Over also showed Leo first at 10–10. [Baseline report](../.player-order-evidence-20261129/proof/20261129T141559Z.VohKZY/before-reproduction/artifacts/summary.md) · [Earlier same-build Scoreboard proof](../.player-order-evidence-20261129/proof/20261129T141559Z.VohKZY/before-scoreboard-supplied.png)

The design capture runs one game in each setting. It checks Maya first on Scoreboard and in Draw score. The setting no longer determines the expected first player.

```sh
npx e2e run tests/native-glass-player-order.e2e.ts
npx e2e run tests/native-glass-scoring-capture.e2e.ts
npx e2e run tests/native-glass-component-gallery.e2e.ts
npx e2e run tests/native-glass-design-comparison.e2e.ts \
  tests/native-glass-doop-home.e2e.ts tests/native-glass-step3-regression.e2e.ts \
  --grep '^(capture Add Players|home navigation|active game|home remains|scoreboard target|whatsForDinner still|phase10 still)'
```

Set `PIPCOUNT_DEVICE` and `PIPCOUNT_APP` to the simulator and app for the run. The matrix sets `PIPCOUNT_TEST_THEME` to light or dark and `PIPCOUNT_TEST_TEXT` to default or largest. [Run script](../.player-order-evidence-20261129/proof/20261129T141559Z.VohKZY/run-e2e.sh)

| Setting | Design capture | Home | Step 3 | Report |
| --- | --- | --- | --- | --- |
| Light, default | 1 pass | 3 passes | 3 passes | [Report](../.player-order-evidence-20261129/proof/20261129T141559Z.VohKZY/after-light-default/artifacts/summary.md) |
| Light, largest | 1 pass | 3 passes | 3 passes with one retry | [Initial run](../.player-order-evidence-20261129/proof/20261129T141559Z.VohKZY/after-light-largest/artifacts/summary.md) · [Dinner retry](../.player-order-evidence-20261129/proof/20261129T141559Z.VohKZY/after-retry-light-largest-dinner/artifacts/summary.md) |
| Dark, default | 1 pass | 3 passes | 3 passes | [Report](../.player-order-evidence-20261129/proof/20261129T141559Z.VohKZY/after-dark-default/artifacts/summary.md) |
| Dark, largest | 1 pass | 3 passes | 3 passes | [Report](../.player-order-evidence-20261129/proof/20261129T141559Z.VohKZY/after-dark-largest/artifacts/summary.md) |

The first light largest-text run failed to open Dinner's score deck after a tap. The focused retry passed on the same build. It opened the deck and saved the typed round.

```sh
PIPCOUNT_TEST_THEME=light PIPCOUNT_TEST_TEXT=largest \
  npx e2e run tests/native-glass-step3-regression.e2e.ts --grep 'whatsForDinner still saves'
```

- Scoring capture passed both cases. One covers all four settings. One covers Reduce Motion. [Report](../.player-order-evidence-20261129/proof/20261129T141559Z.VohKZY/after-scoring/artifacts/summary.md)
- The component gallery passed all five cases. Four cover the appearance and text settings. One covers 1, 8, and 15 players. [Report](../.player-order-evidence-20261129/proof/20261129T141559Z.VohKZY/after-gallery/artifacts/summary.md)
- The fixed build passed all 36 selected cases, including the focused retry.
- Sim Guard shut down both simulators with `--keep-apps` to preserve simulator data. The final audit shows zero booted simulators. [Audit](../.player-order-evidence-20261129/proof/20261129T141559Z.VohKZY/sim-audit-final.log)
- The worktree check compared the tracked changes outside this task with the original changes. They match. [Worktree check](../.player-order-evidence-20261129/proof/20261129T141559Z.VohKZY/worktree-scope-check.txt) · [Task diff](../.player-order-evidence-20261129/proof/20261129T141559Z.VohKZY/task-diff.patch)

### Screen captures

| Screen | Before | After |
| --- | --- | --- |
| Scoreboard after round 1, 5–5 | [Leo first](../.player-order-evidence-20261129/proof/20261129T141559Z.VohKZY/pictures/before-tied-scoreboard.png) | [Maya first](../.player-order-evidence-20261129/proof/20261129T141559Z.VohKZY/pictures/after-tied-scoreboard.png) |
| Game Over after round 2, 10–10 | [Leo first in the tie text and final scores](../.player-order-evidence-20261129/proof/20261129T141559Z.VohKZY/pictures/before-tied-game-over.png) | [Maya first in the tie text and final scores](../.player-order-evidence-20261129/proof/20261129T141559Z.VohKZY/pictures/after-tied-game-over.png) |

Both captures show rank 1 for each player. Maya keeps the blue circle. Leo keeps the red square.
