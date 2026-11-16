# Motion review after component-main updates

Reviewed the canvas component CSS snapshots and the existing Swift motion source against `review-animations` and `STANDARDS.md`. The user-approved 400 ms SwiftUI page spring takes precedence over the general 300 ms UI budget. `css-lint-final.stdout` is empty; `animated-component-audit.txt` identifies all six animated canvas mains and confirms a reduced-motion rule; `press-style-final.stdout` checks their computed press styles and the now-static legacy setup row. These are source and computed-style checks, not a slow-motion or physical-device feel review.

| Before | After | Why |
| --- | --- | --- |
| `ScoreKeeper/Views/Stats/HeadToHeadView.swift:341` animates a width fraction with `AppMotion.fade` when Reduce Motion is enabled | Make the reduced-motion update immediate or fade a non-layout layer | A fade curve still interpolates the layout width. This is existing screen code outside the authorized Swift change scope. |
| `ScoreKeeper/Views/Components/GameTypeTile.swift:298` and `ScoreKeeper/Views/Components/ClubhouseComponents.swift:1072` apply transforms in artwork modifiers without their own reduced-motion branch | Verify each caller prevents spatial animation under Reduce Motion; use settled geometry and a fade where it does not | Parent behavior must be checked for every caller; this review did not establish that coverage. |
| `ScoreKeeper/Views/Components/AppSurfaces.swift:614` uses a 1.76-second die rotation and locks repeat input during the roll | Consider a shorter interruptible roll and a shared lock duration | The interaction is repeatable and the duration is long. This is existing screen behavior outside the requested standalone gallery scope. |
| `ScoreKeeper/Views/Setup/PlayerSetupView.swift:405` and `ScoreKeeper/Views/Stats/HeadToHeadView.swift:403` declare move transitions | Verify the reduced-motion paths cannot inherit an animation transaction; use opacity only if they can | The setup removal path itself avoids `withAnimation` under Reduce Motion, but the declared transitions still contain movement. |

## Verdict

**Block for whole-app motion approval.** The component-main CSS recheck found no `transition: all`, ease-in, overshoot curves or missing reduced-motion rule among the animated component mains. Existing Swift screen motion findings remain, and no slow-motion or physical-device feel review has been performed. They are recorded for future screen work; this task does not change the excluded screen layouts.
