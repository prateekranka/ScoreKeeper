# PipCount design-system report

This report records the completed component-library and standalone Swift work under the clarified scope. Screen frame HTML and layout were not directly edited. Component-main changes were allowed to propagate to screen instances; the affected screens were captured under `canvas/`.

## Phase 0: inventory and status

`inventory.md` records the read-only inventory of 14 landscape and 19 portrait screens. The canvas component register uses `in app`, `planned`, and `canvas only`; `components-code-audit.json` records the current 48 active components.

## Phase 1: foundations

Seats 1–15 have distinct light and dark colours and shapes. Existing seats 1–8 were preserved. The minimum simulated CIEDE2000 distances are 12.484 / 2.053 / 6.442 for light and 9.143 / 4.429 / 5.811 for dark, in normal / protanopia / deuteranopia order. The smallest simulated distances are among fixed existing seats, so the shapes and names remain necessary. Every band uses 35% seat colour on paper; minimum full-ink contrast is 7.656:1 light and 7.157:1 dark. The edge exception is required for light seats 3 and 14 and dark seats 1 and 12. Methods and all values are in `palette-report.md` and `contrast-2.stdout`.

The scope contains seat, band, stamp, accessible blue text, focus, leader wash, selection and edge tokens. Spacing, radii, scoreHero 48/60 and elevated paper were reconciled with Swift. `PipCountEffectsScope` supplies the accepted inheritable CSS motion, easing and shadow properties; component fallbacks cover unwrapped instances. Pages 01 and 07 document this source (`canvas/0wbBe5oE2F-token-source.png`, `canvas/npPmfPA0UA-token-source.png`); `effects-scope-diagnostic-v2.stdout` verifies inheritance in light and dark. Doop does not provide typed duration, easing or shadow tokens.

The final scan of all active component mains found no wrong-category, raw-hex, transition-all, ease-in or overshoot matches (`css-lint-3.stdout`, zero bytes). PlayerSetupRow Legacy now uses a 16px radius, ink selection and no colour transition; its screen instance is `canvas/dzRVBD6K4A-setup-main-fix.png`. The unused PipCountIslandButton Legacy component was removed from the catalog after confirming zero instances; its frame was retained (`canvas/jRofUgC8Kz-retained-frame.png`).

## Phases 2–5: identity, scoring and states

PlayerMark has 15 seat colours and 15 silhouettes, including a simple small variant. Seat props and small marks were added to the requested library components. ScoreBand has collapsed, tie and negative-delta specimens, and the 8- and 15-player stacks show long names, large text and scrolling. The library includes the revised action button, status and choice chips, dice, tab, surface and banner components; the states and accessibility pages include the requested examples and notes. Standalone Swift PlayerMark, PlayerSetupRow, ScoreBand and PlayerBandStack exist without wiring them into app screens.

## Retained mains and Phase 8 screen migration

Doop's instance-update API changes props or overrides but does not swap an instance to another component main. The retained mains have incompatible props, slots or visual structure, and changing screen frame HTML or layout is outside this task. Their token categories were checked; the setup row, legacy yellow action, legacy onboarding text and legacy score-card leader treatment were corrected in their mains. The following screen instances remain for Phase 8 migration; `legacy-instance-inventory.json` also lists nested component uses.

| Retained main | Screen frames using it |
| --- | --- |
| AppActionButton Legacy | Welcome Light Portrait; Free Trial Light Portrait; Trial Ended Light Portrait; Add Players Light Portrait; Scoring · Scoreboard Card View Light Portrait; Scoring · What's for Dinner Light Portrait; Scoring · Phase 10 Light Portrait; Scoring · Catan Light Portrait; Draw Score Light Portrait; Type It Light Portrait; Could Not Read Light Portrait; Game Over Light Portrait |
| GameTypeTile Compact Legacy | Picker Light Portrait |
| OnboardingStep Legacy | Welcome Light Portrait |
| PaperChip Legacy | Home Empty Light Portrait; Home Light Portrait; Timer Running Light Portrait |
| PipCountIslandButton Labelled Legacy | Home Empty Light Portrait; Home Light Portrait; Timer Running Light Portrait; History Light Portrait; Stats Light Portrait |
| PlayerMark Legacy | Home Light Portrait; Timer Running Light Portrait; Add Players Light Portrait; Scoring · Scoreboard Card View Light Portrait; Scoring · What's for Dinner Light Portrait; Scoring · Phase 10 Light Portrait; Scoring · Catan Light Portrait; Draw Score Light Portrait; Type It Light Portrait; Could Not Read Light Portrait; History Light Portrait |
| PlayerSetupRow Legacy | Add Players Light Portrait |
| Recent Game Row Legacy | Home Light Portrait; Timer Running Light Portrait; History Light Portrait |
| Player Score Card | Scoring · Scoreboard Card View Light Portrait; Scoring · What's for Dinner Light Portrait; Scoring · Phase 10 Light Portrait; Scoring · Catan Light Portrait; Draw Score Light Portrait; Type It Light Portrait; Could Not Read Light Portrait |

These lists are not a claim that screen layouts have been rebuilt. Earlier in the run, changing p4–p7 aliases propagated a token block to Add Players despite the then stricter screen restriction; the resolved colours did not change. The clarified instruction permits main-component propagation.

## Phase 6: motion

Canvas and Swift values follow the plan: 160/280 ms press, 180 ms fade and art exit, 300 ms state spring, 400 ms page spring without bounce, and a 40 ms history stagger with a 200 ms fade. The canvas spring preview is an approximation. Page 07 documents the corrected Stays still and Reduce Motion guidance. `motion-script-final.stdout` shows the inline library scripts passed syntax checks.

All six animated component mains have reduced-motion rules (`animated-component-audit.txt`). `press-style-final.stdout` verifies the planned curve, durations and reduced-motion transform removal in computed CSS; the legacy setup row no longer animates. `motion-review-2.md` records a fresh review and a **Block for whole-app motion approval**: existing Swift screen motion still has findings, and slow-motion and physical-device feel were not verified. The requested screen-layout exclusion prevented changes to those existing screens.

## Phase 9: Swift build and UI evidence

The unsigned simulator build succeeded (`build-accessibility.stdout`). The DEBUG gallery is launched with `-component-gallery`. The TesterArmy gallery test passed on iOS 26.5 (`swift/gallery-run-2.stdout`) and saved light/dark, 8/15-player and AX5 screenshots in `swift/gallery-e2e-2/`.

The full existing phone suite ran: 6 tests passed, 21 failed and 2 skipped (`swift/full-e2e/summary.md`, `swift/full-e2e.stdout`). Nineteen failing cases were reproduced on baseline commit 25610f0f, with some differing failure details (`swift/baseline-a11y.stdout`, `swift/baseline-data.stdout`, `swift/baseline-rest.stdout`, `swift/baseline-comparison.md`). The other two phone failures require a foldable device. Five Duo cases failed on both the changed and baseline builds on iOS 27.1 (`swift/duo-e2e/summary.md`, `swift/duo-baseline/summary.md`); one retry reached an orientation-size mismatch, while a prepared inner-landscape check passed at 951 × 669 (`swift/duo-retry/summary.md`, `swift/duo-prepared/summary.md`). These results do not establish fold-transition or inner-portrait coverage.

## Final verification and Phase 8 contrast

The component-main and library snapshot check found no WCAG failures in 2,442 enum/Boolean configurations per theme at 375, 600, 601 and 1,080 px (`variant-final-*.stdout`). The 60px bold urgent timer is 4.292:1 light and 3.502:1 dark, above the 3:1 large-text threshold. The separate visible-snapshot scan checked 1,270 text observations per theme and found none below 4.5:1 (`computed-library-final.stdout`). The checkerboard gradient was sampled at 21 steps. These are computed checks with fallback fonts and blocked scripts; arbitrary content/slot overrides, all interaction states, and every breakpoint are not exhausted. Doop dark screenshots were not available; dark values were computed from tokens.

A read-only scan of the 33 screen frames found 2 light and 20 computed-dark WCAG failures, plus 57 unresolved text observations per theme. They are listed by screen and text in `phase8-contrast.md` and `screen-contrast.json`; these screen-only findings are Phase 8 and were not edited. The final contrast script (`contrast-final.stdout`), empty CSS lint (`css-lint-3.stdout`), and motion review (`motion-review-2.md`) were rerun. `manifest-2.json` records the six clarified checklist items and their evidence.


## QA round

Seats 1–8 remain unchanged. Seats 9–15 now use violet, lime, navy, wine, slate, sand and magenta in both canvas tokens and Swift. Page 00 names all 15 colour families; page 02 uses the revised real component instances. `palette-report.md` and `palette-simulation.png` record the values, the edge rule and the normal, protanopia and deuteranopia comparisons. The lowest band-text ratios are 8.062:1 light and 7.157:1 dark. The lowest CVD distances remain small, so silhouettes and player names are necessary for identification. Dark values are computed from the published tokens because the canvas screenshot service does not render its dark theme reliably.

The canvas and Swift PlayerMark now use a trapezoid for seat 9, a thick L for 10, a thicker X for 13, a thick T for 14 and a filled arrow for 15. The real-component shape sheet `canvas/q4GwjkUr0D-shape-sheet.png` shows all 15 silhouettes at 24px and 12px. The existing scrollable 15-player specimen is in `canvas/gKrqHzfQyi-qa-shapes.png`; the expanded real-component reference `canvas/k6oUTv2vJ1-qa-15-stack-final.png` exposes every seat without changing its 600pt scrolling rule.

The DEBUG gallery wraps all 15 full and small marks into six columns. TesterArmy e2e passed on the booted iOS 26.5 simulator at the largest Dynamic Type size, asserting all 15 marks are visible for light and dark appearances with 8 and 15 players. Four top screenshots and the other test captures are under `swift/gallery-qa3/results/`; `swift/gallery-qa3.stdout` has the result. The simulator Debug build passed: `build-qa3.stdout`. No app screen frames or Swift screen layouts were changed in this QA round.
