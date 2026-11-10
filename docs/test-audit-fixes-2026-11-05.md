# Test audit repairs, 2026-11-05

These are source changes. No Xcode build, simulator, browser, or E2E run was made in the repair sandbox. The branch remains `test-audit-fixes-20261105`. No commit or push was made. Finding 3 and the four pre-existing untracked paths were left unchanged.

## Findings 1 and 2

- `ScoreKeeperUITests/ScoreKeeperUITestsLaunchTests.swift:4`: one shared launch helper requires an account state. All four Swift files use it. Ordinary behavior starts with Pro access. Exhausted access sets `-free-games-exhausted -exit-offer-seen`. The More upgrade case has 24 grandfathered starts.
- `ScoreKeeperUITests/ScoreRecognitionE2ETests.swift:324`: only its launch setup changed. Its shared score helpers and recognition cases remain intact.
- `ScoreKeeperUITests/ScoreKeeperUITests.swift:381`: exhausted access now tests the New Game gate, purchase-or-retry action, and return to Home. The current app gates before the game picker. It no longer attempts inaccessible player setup.
- `ScoreKeeperUITests/LegalSupportAndReviewUITests.swift:51`: the upgrade journey opens More, opens its paywall, closes it, and returns to a usable Home.
- `ScoreKeeperUITests/LegalSupportAndReviewUITests.swift:24`: each legal link must put Safari in the foreground and show its expected host in the address field. Each handoff retains a screenshot. This checks the destination handoff, without requiring a remote page to load. The checker must use Safari as the simulator's browser.
- `ScoreKeeperUITests/LegalSupportAndReviewUITests.swift:67`: this is the sole forced-review assertion case. It completes a round and game and checks the result without the retired custom review sheet. Apple's decision to display its native prompt remains outside deterministic acceptance.
- `ScoreKeeperUITests/ScoreKeeperUITests.swift:410`: the active-game test checks nonempty, on-screen, hittable resume/delete controls, separation between them, dock clearance, and successful resume. It no longer fixes their width ratio.
- `ScoreKeeperUITests/ScoreKeeperUITests.swift:771`: both screenshot tours always run. Without `SCREENSHOT_DIR`, they create separate UUID directories under `NSTemporaryDirectory()`. PNG write errors throw. Directory paths and every screenshot stay in the `.xcresult` attachments. The tours wait for page titles, current players, saved rounds, destinations, or hittable controls. They contain no fixed sleeps.
- `ScoreKeeperUITests/ScoreKeeperUITests.swift:539`: skipped-player confirmation, duplicate Start, failed-save retry, and Phase 10 rollback/retry remain. They cover failures that ordinary scoring does not cover.

Identifier and path changes:

- Removed the `home_upgrade_button` requirement. The new positive target is `more_upgrade_button`.
- Replaced `paywall_unlock_button` with `paywall_primary_button` or `paywall_retry_button`, according to loaded products. `paywall_main` identifies the gate.
- Removed the obsolete `sidebar_legal_support_button` fallback. More uses `legal_support_button`.
- Replaced the tour's `head to head` label lookup with `head_to_head_button`.
- Replaced capitalized Home utility labels with their current lower-case labels. Tool dismissal uses `home_tool_done_button` in an island, or the native `done` button. Tool readiness uses `home_tool_title`.
- Removed the duplicate review case and its duplicate retired-control checks from `ScoreKeeperUITests.swift`.

### Identifier source check

Every identifier used in the four Swift files was checked against `ScoreKeeper/`, including generated identifiers. Braces below describe the runtime suffix. Human names, navigation titles, alert actions, keyboard items, and visible score text are label queries, not custom identifiers.

| Identifiers used by the Swift files | Current source |
| --- | --- |
| `onboarding_skip_button`, `onboarding_primary_button`, `onboarding_page_title` | `ScoreKeeper/App/ContentView.swift` |
| `new_game_button`, `active_games_list`, `active_games_carousel`, `active_game_{uuid}`, `delete_active_game_{uuid}` | `ScoreKeeper/Views/Home/HomeView.swift` |
| `see_all_button`, `head_to_head_button`, `add_new_player_button`, `saved_player_taylor` | `ScoreKeeper/Views/Home/HomeView.swift`; saved-player suffix uses `player.name` |
| `home_tool_title`, `home_tool_done_button` | `ScoreKeeper/Views/Home/HomeView.swift` |
| `legal_support_button`, `tab_home`, `tab_players` | `ScoreKeeper/Views/Components/AppSurfaces.swift`; navigation destination generates its identifier |
| `navigation_island` | `ScoreKeeper/Views/Components/AppSurfaces.swift` |
| `game_tile_generic`, `game_tile_phase10`, `game_tile_whatsForDinner` | `ScoreKeeper/Views/Setup/GamePickerView.swift`; suffix comes from `GameType.rawValue` |
| `player_name_field_0`, `player_name_field_1`, `player_name_field_{index}`, `add_player_button`, `roster_button`, `start_game_button` | `ScoreKeeper/Views/Setup/PlayerSetupView.swift` |
| `roster_player_alice`, `roster_player_bob`, `roster_player_riley`, `roster_player_sam`, `delete_roster_player_alice` | `ScoreKeeper/Views/Setup/PlayerRosterSheet.swift`; suffix uses the saved name |
| `win_condition_picker`, `target_score_field`, `start_game_button` | `ScoreKeeper/Views/Setup/GameConfigView.swift` |
| `theme_light_button`, `theme_dark_button`, `theme_system_button`, `more_upgrade_button`, `privacy_policy_link`, `support_link` | `ScoreKeeper/Views/Settings/LegalSupportView.swift`; theme mode generates its identifier |
| `paywall_main`, `paywall_primary_button`, `paywall_retry_button`, `paywall_close_button` | `ScoreKeeper/Views/Paywall/PaywallView.swift` |
| `scoring_home_button`, `end_game_button` | `ScoreKeeper/Views/Scoring/ScoringView.swift` |
| `submit_round_button`, `end_game_button` | `ScoreKeeper/Views/Components/ScoringComponents.swift` |
| `meal_reveal_mina` | `ScoreKeeper/Views/Scoring/WhatsForDinnerScoringView.swift`; suffix uses `player.name` |
| `stage_toggle_{name}` | `ScoreKeeper/Views/Scoring/Phase10ScoringView.swift` |
| `round_entry_deck`, `round_deck_cancel_button`, `recognize_score_button` | `ScoreKeeper/Views/Scoring/RoundEntryDeckView.swift` |
| `deck_accept_{name}`, `deck_manual_use_{name}`, `deck_retry_{name}` | `ScoreKeeper/Views/Scoring/RoundEntryDeckView.swift` |
| `deck_invalid_value`, `deck_no_ink_hint`, `deck_manual_value`, `deck_type_score_button`, `deck_source_thumbnail` | `ScoreKeeper/Views/Scoring/RoundEntryDeckView.swift` |
| `score_writing_canvas` | `ScoreKeeper/Views/Components/ScoreWritingCanvas.swift` |
| `winner_text`, `play_again_button`, `home_button` | `ScoreKeeper/Views/Summary/GameOverView.swift` |
| `history_card_0` | `ScoreKeeper/Views/Home/GameHistoryListView.swift`; index generates its identifier |
| `game_detail_view` | `ScoreKeeper/Views/Summary/GameDetailView.swift` |

Absent identifiers retained on purpose: `review_ask_rate_button` and `review_ask_later_button` occur only in the consolidated negative review check. `theme_button` occurs only in the existing negative Home check. `sidebar_new_game_button` remains an optional fallback in the protected recognition helper; the current source does not define it. That helper falls back to the supplied current button and never requires the sidebar identifier. Safari's `URL`/`Address` fields belong to the OS, so the app source cannot verify them.

## Finding 4 and the small finding 9 repair

- `.github/workflows/pipcount-ios-build.yml:60`: the nine-case release selection keeps its 75-minute job. A separate 35-minute job reuses the built app and runs only `break-ui invalid manual values and recoverable store failure` on iPhone and iPad, in order. It excludes the 15-minute collection and 15-player tours. Each selected recovery case has a 10-minute bound. This follows the budget described by commit `df3128cb`.
- `tests/native-glass-break-ui.e2e.ts:158`: that case proves store-open retry, duplicate-name rejection and correction, invalid target rejection, valid large-target start, invalid manual score rejection, and exact saved scores 0 and 99. Its former 402-by-874 PNG and fixed tap point were removed. Start must have a 44-point target above the current keyboard before the test taps its current frame.
- `scripts/run_native_acceptance.py:120`: acceptance now uses the evidence wrapper. Its 27-minute E2E deadline leaves report and cleanup time within the existing 30-minute subprocess bound. Per-case budgets and behavioral assertions remain.
- `scripts/run_e2e.mjs:1` and root `package.json:11`: `npm run test:e2e` creates a unique `.e2e-runs/` directory, or uses an explicit unused output directory. It records the invocation, runtime version, selected device/app, exit state, runner log, and manifest. E2E retains its report, screenshots, and failure trace. Missing reports, screenshots, invalid PNG signatures, broken capture references, and missing failure traces cause failure. An early tool/startup failure may prevent UI evidence; it remains a failed run with its available logs.
- Both CI jobs upload their complete `.e2e-ci` trees with `if: always()`, hidden files included, and missing evidence treated as an error. The simulator app is transferred as a ZIP to preserve executable permissions.
- `previews/handwriting/package.json:14` and `recognition-preview.e2e.config.ts:17`: the preview default adds the offline collection suite and enables its opt-in flag. It uses a new isolated QA database, export directory, server log, report, and trace per run. A unique Jev Keychain account prevents reuse of live credentials.

The full `native-glass-a11y.e2e.ts` journey does not fit the added recovery budget. It has a 30-minute test bound, system Settings setup/restoration, and a beta-specific Xcode path. It remains a separate acceptance run. The original release scoring/Undo journey remains in CI.

Preview suite selection:

| Suite | Default decision |
| --- | --- |
| `inline-scoring`, `handwriting-link`, `server-origin` | Keep. They run against the isolated local server. |
| `handwriting-collection` | Add. Real drawing, draft recovery, uncertain saves, concurrent requests, invalid submissions, Undo, and export need no provider or external image corpus. |
| `digit-recognition`, `local-recogniser-api`, `local-stress`, `local-contributed-handwriting` | Offline, but need external image manifests, frozen data, or an external evaluator. Keep opt-in until those inputs are supplied. |
| `jev` | Uses a simulated provider, but the current preview server has no `/api/test/jev` control endpoint. It also needs external digit fixtures. Keep outside this server's default. |
| `jev-connected` | Needs stored historical evaluation state. It is not a self-contained offline acceptance case. |
| `jev-live-*`, `jev-contributed-*`, `jev-setup-live` | Exclude as requested. They depend on live or prior provider setup. |
| `local-decision` | Exclude. Despite its name, it requests live Jev advice through an external script. |

## Finding 5

- `previews/handwriting/tests/local-contributed-handwriting.e2e.ts:9`: join evaluator rows to source manifest labels by unique sample ID. Reject missing, duplicate, or unknown rows. Count correct accepted readings and wrong accepted readings from actual `local.status` and `local.value`. Require coverage at least `64 / 65` (about 98.46%) and zero wrong accepted scores. This uses the existing frozen contributed-validation gate in `tests/local-stress.e2e.ts`, not a new arbitrary model-identity or metadata limit. Rejection counts against coverage. Store the source manifest, evaluator hash, report, and computed accuracy details. This is regression evidence, not a claim about new writers.
- `previews/handwriting/tests/handwriting-link.e2e.ts:6`: observe the session requested by the opened page. Check that the writer picker shows that writer. Compare its real writer and collection counts with the UI, then re-read the same writer after viewport changes. Opening the page must not save a sample or add a contributing writer. Store the before/after counts and screenshots.

The contributed manifest, image files, and external evaluator are not in this checkout. Its runtime gate requires those inputs. The existing `expected` label format is defined by `server/jev_evaluate.py` and collection export in `server/handwriting.py`.

## Source checks made here

- `node --check scripts/run_e2e.mjs`: passed.
- Node syntax checks with type stripping for the three changed TypeScript suites and preview config: passed. These do not check types or run imports.
- Python AST parse of `scripts/run_native_acceptance.py`: passed.
- Both package JSON parses and workflow YAML syntax parse: passed.
- `git diff --check`: passed.
- Source identifier and launch-path review: complete, with the exceptions listed above.
- Xcode compilation, TypeScript type checks, Swift UI behavior, Safari handoff, CI duration, and E2E behavior: not run in this sandbox.

## Checker commands

Run from the repository root. Use one dedicated, already-booted simulator with Safari as its browser. Set `PIPCOUNT_DEVICE` to its exact UDID. Do not run two drivers on it. These commands create new evidence paths and do not change branches.

```sh
set -euo pipefail
cd /Users/prateekranka/Cowork/ScoreKeeper
: "${PIPCOUNT_DEVICE:?Set the dedicated already-booted simulator UDID}"
export QA_RUN_ID="test-audit-$(date -u +%Y%m%dT%H%M%SZ)-$(uuidgen)"
export QA_EVIDENCE="$PWD/.build/$QA_RUN_ID"
mkdir -p "$QA_EVIDENCE"
/Users/prateekranka/.codex/bin/workspace-guard.sh --root "$PWD" --branch test-audit-fixes-20261105
/Users/prateekranka/.codex/bin/disk-preflight.sh
/Users/prateekranka/.codex/bin/simulator-preflight.sh --udid "$PIPCOUNT_DEVICE"
/Users/prateekranka/.codex/bin/xcode-proof-preflight.sh \
  --source-root "$PWD" --evidence-dir "$QA_EVIDENCE" \
  --branch test-audit-fixes-20261105 --udid "$PIPCOUNT_DEVICE" \
  --derived-data-path "$QA_EVIDENCE/DerivedData" \
  --result-bundle "$QA_EVIDENCE/build.xcresult"
npm ci
xcodebuild -project ScoreKeeper.xcodeproj -scheme ScoreKeeper \
  -configuration Debug -sdk iphonesimulator \
  -destination "platform=iOS Simulator,id=$PIPCOUNT_DEVICE" \
  -derivedDataPath "$QA_EVIDENCE/DerivedData" \
  -resultBundlePath "$QA_EVIDENCE/build.xcresult" \
  CODE_SIGNING_ALLOWED=NO build-for-testing
export PIPCOUNT_APP="$QA_EVIDENCE/DerivedData/Build/Products/Debug-iphonesimulator/ScoreKeeper.app"
python3 scripts/run_native_acceptance.py \
  --udid "$PIPCOUNT_DEVICE" --app "$PIPCOUNT_APP" \
  --output ".e2e-checker/$QA_RUN_ID/release"
python3 scripts/run_native_acceptance.py \
  --udid "$PIPCOUNT_DEVICE" --app "$PIPCOUNT_APP" \
  --files tests/native-glass-break-ui.e2e.ts \
  --grep '^break-ui invalid manual values and recoverable store failure$' \
  --output ".e2e-checker/$QA_RUN_ID/recovery"
unset SCREENSHOT_DIR
xcodebuild -project ScoreKeeper.xcodeproj -scheme ScoreKeeper \
  -configuration Debug -sdk iphonesimulator \
  -destination "platform=iOS Simulator,id=$PIPCOUNT_DEVICE" \
  -derivedDataPath "$QA_EVIDENCE/DerivedData" \
  -resultBundlePath "$QA_EVIDENCE/ui-tests.xcresult" \
  -parallel-testing-enabled NO -only-testing:ScoreKeeperUITests \
  CODE_SIGNING_ALLOWED=NO test-without-building
npm --prefix previews/handwriting ci
npm --prefix previews/handwriting run setup:python
npm --prefix previews/handwriting run build
npm --prefix previews/handwriting run test:e2e
```

The default XCUITest target includes all four files and both tours. The unset screenshot variable specifically checks fallback directory creation. Keep both `.xcresult` bundles, `.e2e-checker/$QA_RUN_ID/`, and the preview's printed `.e2e-runs/` directory. Repeat native acceptance on a dedicated iPad if the first selected device was an iPhone. Hosted CI runs both device kinds.

To check finding 5's contributed-sample gate, supply the reviewed source manifest and external local evaluator first. This tools-only E2E run retains JSON evidence rather than UI screenshots.

```sh
: "${PIPCOUNT_JEV_MANIFEST:?Set the absolute reviewed contributed manifest path}"
: "${PIPCOUNT_LOCAL_EVALUATOR:?Set the absolute local evaluator script path}"
cd previews/handwriting
PIPCOUNT_CONTRIBUTED_LOCAL=1 \
PIPCOUNT_JEV_EVIDENCE="$QA_EVIDENCE/contributed-results" \
npx --no-install e2e run tests/local-contributed-handwriting.e2e.ts \
  --config recognition.e2e.config.ts --target local \
  --output "$QA_EVIDENCE/contributed-run" \
  --reporter list,markdown --trace retain-on-failure
```
