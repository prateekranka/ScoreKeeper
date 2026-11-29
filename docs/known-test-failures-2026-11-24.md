# Known test failures before screen work

Date: 24 November 2026
Code version: commit `c27101dc` (16 November 2026). The app code did not change after this commit.
Source: the TesterArmy runs of 15–16 November, in `.design-system-evidence-20261115/swift/`. These tests were not run again for this list. The simulators are on the Mac only.

Use this list after each screen change. A failure that is in this list is not new. A failure that is not in this list is new: find its cause before you continue.

## Summary

| Run | Device | Passed | Failed | Skipped |
| --- | --- | --- | --- | --- |
| Full phone suite | iPhone simulator, iOS 26.5 | 6 | 21 | 2 |
| Duo suite | iPhone Duo simulator, iOS 27.1 | 0 | 5 | 0 |

19 of the 21 phone failures also failed on the older baseline commit `25610f0f`. The other 2 phone failures need a foldable device, so they cannot pass on a phone simulator. All 5 Duo failures also failed on the baseline.

These suites passed: component gallery (1), Doop Home (3), rotation (1), and 1 paywall test.

## Group A: the test looks for old text or old names (13 failures)

The redesigned screens do not show the text or the identifier that the test looks for. Update the test or the screen when you rebuild that screen.

| Test | File | What the test could not find |
| --- | --- | --- |
| capture every PipCount destination for the design comparison | `tests/native-glass-flows.ts:183` | Label "Round 1 running totals" (not in the Swift code now) |
| Duo at-rest rows, timer and results stay clear in light | `tests/native-glass-flows.ts:183` | Label "Round 1 running totals" |
| Duo at-rest rows, timer and results stay clear in dark | `tests/native-glass-flows.ts:183` | Label "Round 1 running totals" |
| legacy access completes a game and rematch through native scoring | `tests/native-glass-flows.ts:183` | Label "Round 1 running totals" |
| the last legacy start preserves the active game and gates its rematch | `tests/native-glass-flows.ts:183` | Label "Round 1 running totals" |
| break-ui multilingual 15-player scorecard at AX5 in light and dark | `tests/handwriting-helpers.ts:42` | Button `legal_support_button` |
| converted user can start a game without a paywall | `tests/handwriting-helpers.ts:42` | Button `legal_support_button` |
| More shows free-game counts only at the grandfathered three-game threshold | `tests/handwriting-helpers.ts:42` | Button `legal_support_button` |
| active trial grants access and gift launch opens only the gift paywall | `tests/handwriting-helpers.ts:42` | Button `legal_support_button` |
| break-ui empty one and 1284-row collections | `tests/handwriting-helpers.ts:16` | Button `BackButton` |
| empty Home has no zero statistics or floating upgrade and dark paywall is readable | `tests/native-glass-review.e2e.ts:96` | Expected the word "games" to be hidden, but it shows |
| fresh install shows onboarding, main paywall, one exit gift, then Home | `tests/paywall.e2e.ts:55` | Paywall button text is "unlock pipcount", not the expected text |
| largest Dynamic Type keeps paywall primary, close and restore reachable | `tests/paywall.e2e.ts:15` | Text "Stats & history" |

## Group B: possible real problems in the app (3 failures)

Do not ignore these. Each one can affect a real user.

| Test | File | Problem |
| --- | --- | --- |
| largest system text plus Reduce Transparency keeps every layout usable | `tests/native-glass-a11y.e2e.ts:158` | The sheet "Done" button is smaller than the 44-point touch target |
| break-ui invalid manual values and recoverable store failure | `tests/native-glass-break-ui.e2e.ts:173` | Typing the name "Đặng Thị Ngọc Hân" into the player name field gave "j". The field can block or change accented names, or the test typed too fast |
| capture utility sheets and the Pro offer | `tests/native-glass-extras.e2e.ts:13` | In the timer sheet, scrolling down does not move the content, so the "start" button stays hidden |

## Group C: fold and wide-screen tests (5 phone failures, 5 Duo failures)

| Test | File | Run | Problem |
| --- | --- | --- | --- |
| Duo exposes both required inner-display orientations | `tests/native-glass-duo-poses.e2e.ts:23` | Phone | A phone simulator cannot fold |
| Duo keeps the active game and manual score draft through folding | `tests/native-glass-duo-poses.e2e.ts:42` | Phone | A phone simulator cannot fold |
| wide roots use one bottom trailing island and folded roots use native tabs | `tests/handwriting-duo-input.ts:65` | Phone | No navigation island on a phone (needs a wide screen) |
| root navigation retains identifiers in folded and open Duo poses | `tests/native-glass-tabs.e2e.ts:15` | Phone | No navigation island on a phone |
| game route and manual score draft survive a Duo fold | `tests/native-glass-no-sidebar.e2e.ts:71` | Phone | `submit_round_button` not found |
| Duo exposes both required inner-display orientations | `tests/native-glass-duo-poses.e2e.ts:23` | Duo | The first hinge-angle read gave no value |
| Duo keeps the active game and manual score draft through folding | `tests/native-glass-duo-poses.e2e.ts:52` | Duo | `running_total_maya` not found |
| wide roots use one bottom trailing island and folded roots use native tabs | `tests/handwriting-duo-input.ts:74` | Duo | The island is 254 points wide, so the test says it is not compact |
| game route and manual score draft survive a Duo fold | `tests/native-glass-no-sidebar.e2e.ts:71` | Duo | `submit_round_button` not found |
| root navigation retains identifiers in folded and open Duo poses | `tests/native-glass-tabs.e2e.ts:17` | Duo | The island shows when the test expects it to be hidden |

Note: the 3 phone tests about the island and `submit_round_button` are counted in the 19 baseline failures. The Duo `running_total_maya` and `submit_round_button` failures can belong to Group A (old names) after the scoring redesign.

## After the canvas alignment (24 November 2026)

The floating island is retired, and the tabs are now Home, Games and You. These tests check the island or the old tabs, so they test retired behaviour. Rewrite them for the tab bar during screen work:

- `native-glass-tabs.e2e.ts`, `native-glass-no-sidebar.e2e.ts`, `native-glass-duo-poses.e2e.ts`, `handwriting-duo-input.ts`, `native-glass-review.e2e.ts` (island position), `native-glass-break-ui.e2e.ts` and `native-glass-flows.ts` (`island_back_button`).

`native-glass-doop-home.e2e.ts` was updated for the You tab.

## Not covered

- Fold transitions and the inner-portrait pose (no run reached them).
- A slow-motion or physical-device check of motion.
