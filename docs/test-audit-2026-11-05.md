# Test audit, 2026-11-05

Audit of every test against the 8 testing rules in AGENTS.md and CLAUDE.md. Read-only: no tests were run and no files changed.
Written by Codex (gpt-6.1-sol, xhigh). Findings 1 to 5 were checked by hand against the code.

Read-only audit complete. No files edited. No tests run. These are source findings, not runtime results.

Rules 1 and 4 require evidence of work order. Current files cannot prove whether tests or failure lists came before implementation. I do not assign violations of those rules.

No active iOS unit-test target or Swift unit-test files exist. The project retains unused unit-test references, including ScoreRecognizerTests.swift and MonetizationTests.swift. Only four UI files belong to the test source phase (ScoreKeeper.xcodeproj/project.pbxproj:181-223, 508-542, 677-684). Three Python unit-test files exist under Tools/ScoreDigitModel/tests.

1. Summary table

Prefixes:
U = ScoreKeeperUITests/
N = tests/
H = previews/handwriting/tests/
M = Tools/ScoreDigitModel/tests/
P = /private/tmp/claude-501/-Users-prateekranka-Library-Application-Support-CodexBar-ClaudeProbe/7a9d7ba9-941e-4133-8a02-fcf938e0cd14/scratchpad/

E2E: UI = real UI flow; mixed = UI plus isolated calls; system = API/process checks without UI.
Artifact grades describe configured output, not verified runs. Native “yes” assumes the documented manifest setup or acceptance wrapper. “None” means no clear rule violation, not complete coverage.

```text
file | covers | E2E? | depth | artifact | rule problems | verdict
U/ScoreKeeperUITests.swift:22 | Setup, three modes, roster, history, retry, duplicate actions, tours | UI | high | partial | 5,7,8 | rewrite
U/ScoreRecognitionE2ETests.swift:333 | Draw 0/7, blank/scribble rejection, manual correction, redraw | UI | med | yes | 7 | improve
U/ScoreKeeperUITestsLaunchTests.swift:14 | Launch screenshot, without a destination assertion | UI | low | yes | none | improve
U/LegalSupportAndReviewUITests.swift:25 | Legal labels, obsolete Home upgrade, native-review eligibility | UI | med | partial | 5,6,7,8 | rewrite
N/native-glass-a11y.e2e.ts:81 | Large text, transparency, names, scoring, undo, utilities | UI | high | yes | none | improve
N/native-glass-break-ui.e2e.ts:56 | Huge collections, 15 players, invalid input, store recovery | UI | high | yes | none | improve
N/native-glass-duo-poses.e2e.ts:7 | Required viewports and score draft across folding | UI | med | yes | none | keep
N/native-glass-extras.e2e.ts:6 | Utility-sheet captures and main/gift paywall | UI | low | yes | 5,7 | improve
N/native-glass-gallery.e2e.ts:7 | Three formats, results, roster, stats, history, share sheet | UI | med | yes | 5 | improve
N/native-glass-no-sidebar.e2e.ts:13 | Navigation, control clearance, fold draft, completed game | UI | high | yes | none | keep
N/native-glass-review.e2e.ts:33 | Light/dark clearance, timer presets, results, empty Home | UI | med | yes | 7 | improve
N/native-glass-rotation.e2e.ts:5 | Rotated paywall close, Restore visibility, start gate | UI | med | yes | none | keep
N/native-glass-tabs.e2e.ts:7 | Four destinations in selected device poses | UI | med | yes | none | keep
N/native-release-smoke.e2e.ts:13 | Score, undo, rescore, winner, rematch, final allowance | UI | high | yes | none | keep
N/paywall.e2e.ts:38 | Onboarding, gift, entitlement states, allowance, large text | UI | high | yes | 7 | improve
H/digit-recognition.e2e.ts:8 | Draw/save 26 numbers, image corpus, invalid ink, segmentation | mixed | high | partial | 7 | improve
H/handwriting-collection.e2e.ts:32 | Writer drafts, save/undo, lost response, concurrency, export | mixed | high | yes | none | keep
H/handwriting-link.e2e.ts:5 | Collection landing page, layouts, contribution navigation | mixed | low | yes | 6 | improve
H/inline-scoring.e2e.ts:32 | Draw/type/save, replacement, undo, draft reload, correction | UI | high | yes | none | keep
H/jev.e2e.ts:37 | Simulated provider connection, failures, agreement, fallback | mixed | high | partial | none | keep
H/jev-connected.e2e.ts:5 | Previously measured provider totals and results page | mixed | low | partial | 7 | rewrite
H/jev-contributed-handwriting.e2e.ts:9 | Live provider evaluation, provenance, activation remains off | system | med | yes | none | improve
H/jev-live-advice.e2e.ts:9 | Live engineering advice and its results-page display | mixed | med | partial | none | improve
H/jev-live-evaluation.e2e.ts:9 | Live image panel, provider errors, inactive acceptance | system | med | yes | none | improve
H/jev-setup-live.e2e.ts:4 | Unconnected setup page, navigation, hidden test endpoints | mixed | med | partial | none | keep
H/local-contributed-handwriting.e2e.ts:9 | External local evaluator processes contributed images | system | med | partial | 5,6 | improve
H/local-decision.e2e.ts:8 | External advice script, model identity, allowed decision | system | low | partial | 5 | improve
H/local-recogniser-api.e2e.ts:12 | Image semantics, malformed input recovery, concurrency | system | high | yes | 7 | keep
H/local-stress.e2e.ts:14 | Alpha, synthetic stress, MNIST, frozen validation corpus | system | high | yes | none | keep
H/server-origin.e2e.ts:7 | Recognition/collection origin and host rejection | system | med | partial | none | keep
P/acc.mjs:11 | Seeded recognition benchmark and scribble rejection | isolated | med | partial | 2,3,5 | rewrite
P/e2e.mjs:35 | Five-player scores, negative input, scribble correction, typing | mixed | med | yes | 2,5 | rewrite
P/e2e-deck.mjs:35 | Player ranking, correction, typing, Escape, three variants | UI | med | yes | 5 | rewrite
P/hand.mjs:2 | Seeded synthetic handwriting generator, not a test | helper | n/a | partial | none | keep
M/test_validate_dataset.py:157 | Dataset leakage, hashes, licenses, malformed input, CLI | isolated | high | no | 6,7 | improve
M/test_safe_checkpoint_loading.py:27 | Restricted loading arguments in evaluator/exporter | isolated | low | no | none | keep
M/test_recording_fixtures.py:8 | Hash manifest for the missing ScoreKeeperTests fixtures | isolated | low | no | 7 | rewrite
```

2. Findings, most important first

1) Swift setup no longer establishes usable account access.
U/ScoreKeeperUITests.swift:11, U/ScoreRecognitionE2ETests.swift:324 and U/LegalSupportAndReviewUITests.swift:10 launch without an entitlement. StoreManager creates isolated defaults and presents a paywall for fresh locked users (ScoreKeeper/Services/StoreManager.swift:80-95, 115-124). Set the intended account state explicitly before each behavior flow.

2) Several Swift expectations describe removed UI.
U/LegalSupportAndReviewUITests.swift:43-46 requires home_upgrade_button, while N/native-glass-review.e2e.ts:98 requires it hidden. U/ScoreKeeperUITests.swift:391 expects paywall_unlock_button; the current action is paywall_primary_button (ScoreKeeper/Views/Paywall/PaywallView.swift:132). Replace obsolete paths with current behavior scenarios.

3) The prototype scripts can finish successfully with incorrect results.
P/acc.mjs:20-29 only counts and prints recognition failures. P/e2e.mjs:61-64 and P/e2e-deck.mjs:48-61 print rounds, states and errors without assertions or a failure exit. Convert them to TesterArmy scenarios with expected player totals, round contents, rejection and recovery assertions.

4) CI does not execute the strongest available native failure scenarios.
scripts/run_native_acceptance.py:70 selects only paywall, release smoke and rotation; CI uses that default (.github/workflows/pipcount-ios-build.yml:60-66). Add selected store-recovery and invalid-input cases from N/native-glass-break-ui.e2e.ts:158-200. The preview command similarly selects only three files (previews/handwriting/package.json:14).

5) Some assertions check input metadata or unrelated state rather than the claimed outcome.
H/local-contributed-handwriting.e2e.ts:24-26 never compares recognized values with expected labels. H/handwriting-link.e2e.ts:6-24 checks a random writer ID that is never attached to the opened UI. Add accuracy/error limits to the evaluator gate; check the UI’s actual writer and collection counts.

6) Change detectors are mixed with useful behavior checks.
H/jev-connected.e2e.ts:12-17 freezes old evaluation totals; H/digit-recognition.e2e.ts:105 and H/local-recogniser-api.e2e.ts:15 freeze model identity. U/ScoreKeeperUITests.swift:452 freezes a 90% layout ratio. Keep identity checks as explicit provenance gates; use behavior assertions for acceptance and clearance checks for layout.

7) Copy-only assertions add little protection.
U/LegalSupportAndReviewUITests.swift:39-40 repeats accessibility labels set literally in ScoreKeeper/Views/Settings/LegalSupportView.swift:257-273. It never opens either link. Test the destination. N/native-glass-review.e2e.ts:48,80 also forbids specific retired text without testing a user action.

8) One regression is duplicated; the named PC17 cases cover distinct gaps.
The forced-review checks repeat the same outcome in U/ScoreKeeperUITests.swift:410-420 and U/LegalSupportAndReviewUITests.swift:49-79. Consolidate them. Preserve skipped-player confirmation, duplicate Start and failed-save retry coverage at U/ScoreKeeperUITests.swift:542-689; ordinary scoring does not cover those failures.

9) Artifact production has avoidable gaps.
The root npm command supplies no manifest, but captureState requires one (package.json:11; N/handwriting-helpers.ts:99-103). Swift tours skip without SCREENSHOT_DIR and suppress PNG-write errors (U/ScoreKeeperUITests.swift:779-786, 897-906). Make the standard entry point create a unique evidence directory and fail if evidence cannot be saved.

10) Reproducibility depends on timing, external state and unrecorded setup.
Swift tours use fixed sleeps (U/ScoreKeeperUITests.swift:793-795, 848-856); prototype drawing waits a fixed 600 ms (P/e2e.mjs:31; P/e2e-deck.mjs:27). Live suites require existing provider state, while native capture can reuse an existing game (N/native-glass-extras.e2e.ts:8). Use observable readiness and record fixtures, provider mode, device pose and runtime versions. The prototype numeric generators already use fixed seeds.

11) Unit-test cleanup is incomplete.
M/test_recording_fixtures.py:10-11 reads a fixture directory absent from the current tree. M/test_validate_dataset.py:387-391 checks schema constants without exercising validation. Remove obsolete project references; restore a maintained fixture source or retire its broken check. Replace the schema-only check with a system-level validation case.

3. Coverage gaps

These gaps apply to the audited native suites. Browser-preview coverage does not establish native coverage.

- Persistent recovery: save several rounds, terminate, relaunch, resume and verify history and totals. All native suites use in-memory storage, which bypasses disk persistence (ScoreKeeper/App/ScoreKeeperApp.swift:60-64).

- Full game rules: highest/lowest target boundaries and ties; ten-stage completion, skip-on-fail and point tie-breaks; multi-round Dinner winners. The rules exist in ScoreKeeper/Engines/Phase10Engine.swift:23-67 and WhatsForDinnerEngine.swift:14-24. The ten-round branch and target-tie flow exist only in helpers, without callers in the audited tests (N/native-glass-flows.ts:319-342, 499-506).

- Native two-digit handwriting: draw varied two-digit scores for several players, correct a rejection, save and verify player-specific totals. Native recognition tests exercise drawn 0 and 7; broad two-digit coverage belongs to the web preview (U/ScoreRecognitionE2ETests.swift:333-387; H/digit-recognition.e2e.ts:54).

- Round history and undo consistency: several nonzero rounds, repeated undo, Phase10 progress rollback and save-failure recovery. Current release smoke undoes one generic round (N/native-release-smoke.e2e.ts:18-26); undo has a separate persistence rollback path (ScoreKeeper/Views/Components/ScoringComponents.swift:260-273).

- Player/history/statistics consistency: delete a completed game or roster entry, then verify retained games, wins, averages and head-to-head totals. Existing checks mostly prove navigation (U/ScoreKeeperUITests.swift:344-377; N/native-glass-gallery.e2e.ts:23-30). Relevant calculations and deletion exist in ScoreKeeper/Services/StatsCalculator.swift:6-83 and Views/Home/GameHistoryListView.swift:256-266.

- StoreKit lifecycle: purchase success, cancellation, pending approval, restore, expiry and revocation. Existing tests inject entitlement states or check button visibility (N/paywall.e2e.ts:97-172). Actual transaction branches exist in ScoreKeeper/Services/StoreManager.swift:181-265.

- OS entry points and utility results: notification permission/delivery, notification and quick-action navigation, dice output and starter selection. Code exists in ScoreKeeper/Services/AppEntryPoint.swift:25-66 and NotificationScheduler.swift:85-146; gallery utilities mostly open and close sheets (N/native-glass-gallery.e2e.ts:53-58).

4. The 5 changes that would most improve the suite

1) Repair the Swift scenarios’ account setup and obsolete UI paths. Preserve their useful failure assertions when moving coverage into TesterArmy.

2) Add a persistent, multi-player, multi-round native journey covering relaunch, undo, history, statistics and a tied result.

3) Add a StoreKit lifecycle journey covering purchase, cancellation, restore and entitlement changes.

4) Make the standard CI selection run the strongest failure/recovery cases and always retain a report, screenshots and failure trace.

5) Convert the scratchpad scripts into asserted TesterArmy scenarios. Remove duplicated regressions and replace copy/layout detectors with outcome checks.

