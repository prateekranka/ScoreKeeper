# Step 1b — Swift design tokens

The first pass aligned Swift role names with the Doop registry. It added 47 deprecated properties for older names. SwiftLint flags deprecated properties in feature code.

AppFonts now has the Doop weights, line heights and tracking. AppTheme has the icon, stroke, margin and breakpoint values. Existing screens use their existing type sizes and outer layout rules. AppTheme stores older dimensions where the Doop scale has no equivalent.

The seat fills and edges match the live Doop values in both modes. The disabled fill, disabled text and control border also match. The drift table in doop-recheck-2026-11-24.md gives the status of each item.

SwiftLint 0.65.1 came from Homebrew. Git revision c809baf0 supplied the original baseline.

| Check | Result |
| --- | --- |
| python3 scripts/check-color-roles.py | Pass |
| swiftlint lint --strict --baseline .swiftlint-baseline.json | Pass |
| xcodebuild build, ScoreKeeper, unsigned generic iOS | Pass with Xcode 27.2. |
| xcodebuild build, ScoreKeeper, iPhone | Pass on a Sim Guard iPhone 18 Pro simulator with iOS 27.2. |

Applying the new type role sizes, line heights and breakpoints to each live screen needs a visual review.

## Review correction

The first pass copied role names with a `--pc-` prefix from Doop into Swift. Doop had 47 tokens with this prefix. The table lists the 22 role names that changed.

| Old Doop name | Current Doop name | Swift name |
| --- | --- | --- |
| `--pc-leader-wash` | `--surface-leader-wash` | `PipColor.surfaceLeaderWash` |
| `--pc-selected` | `--surface-selected` | `PipColor.surfaceSelected` |
| `--pc-seat-edge` | `--border-seat-swatch` | `PipColor.borderSeatSwatch` |
| `--pc-on-selected` | `--text-on-selected` | `PipColor.textOnSelected` |
| `--pc-disabled` | `--surface-disabled` | `PipColor.surfaceDisabled` |
| `--pc-on-disabled` | `--text-on-disabled` | `PipColor.textOnDisabled` |
| `--pc-control-border` | `--border-control` | `PipColor.borderControl` |
| `--pc-pip-backdrop` | `--art-pip-backdrop` | `PipColor.artPipBackdrop` |
| `--pc-surface` | `--surface-scorecard` | `PipColor.surfaceScorecard` |
| `--pc-band-mix` | `--seat-band-mix` | `PipColor.seatBandMix` |
| `--pc-screen-margin-compact` | `--screen-margin-compact` | `AppTheme.screenMarginCompact` |
| `--pc-screen-margin-regular` | `--screen-margin-regular` | `AppTheme.screenMarginRegular` |
| `--pc-touch-min` | `--touch-minimum` | `AppTheme.touchMinimum` |
| `--pc-content-readable` | `--readable-width` | `AppTheme.readableWidth` |
| `--pc-sidebar-width` | `--sidebar-width` | `AppTheme.sidebarWidth` |
| `--pc-breakpoint-regular` | `--regular-breakpoint` | `AppTheme.regularBreakpoint` |
| `--pc-breakpoint-wide` | `--wide-breakpoint` | `AppTheme.wideBreakpoint` |
| `--pc-font-ui` | `--font-ui` | `PipFont.fontUI` |
| `--pc-line-body` | `--body-line-height` | `AppFonts.bodyLineHeight` |
| `--pc-line-heading` | `--heading-line-height` | `AppFonts.headingLineHeight` |
| `--pc-line-display` | `--display-line-height` | `AppFonts.displayLineHeight` |
| `--pc-line-caption` | `--caption-line-height` | `AppFonts.captionLineHeight` |

Doop updated live references in the rename operation. The control-border check confirmed this on AppTextField. A scan checked 208 frames, 117 component definitions, and 11 guides. It found old text labels on one frame and in four guides. These labels now use the current names. The registry retained all token values and theme values. [Doop evidence](../.base-cleanup-evidence-20261128/compare-fix/20261128T192652Z.LeCDky/doop-evidence.json)

The 25 remaining names identify scale values. They supply sizes, weights, and tracking for several roles.

| Scale | Names |
| --- | --- |
| Icon size | `--pc-icon-16`, `--pc-icon-20`, `--pc-icon-24`, `--pc-icon-28` |
| Stroke width | `--pc-stroke-1`, `--pc-stroke-1-5`, `--pc-stroke-3` |
| Weight | `--pc-weight-regular`, `--pc-weight-semibold`, `--pc-weight-bold`, `--pc-weight-heavy` |
| Text size | `--pc-text-11`, `--pc-text-12`, `--pc-text-13`, `--pc-text-15`, `--pc-text-16`, `--pc-text-17`, `--pc-text-20`, `--pc-text-22`, `--pc-text-28`, `--pc-text-34`, `--pc-text-48`, `--pc-text-60` |
| Tracking | `--pc-tracking-normal`, `--pc-tracking-tight` |

Swift keeps all ten former `PipColor.pc…` role properties as deprecated aliases. SwiftLint flagged each alias in a sample passed through standard input. `borderControl` is the current name. `bandMix` remains a deprecated alias for `seatBandMix`. The color role check and strict SwiftLint passed.
