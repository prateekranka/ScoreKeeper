# PipCount (ScoreKeeper) — rules for agents

PipCount is a native SwiftUI + SwiftData app for iPhone and iPad (iOS 26+).
Users keep score for card and board games. They write each round's score by hand.

Read `Learnings.md` for project context, build commands and past decisions.
This file covers the design system. Follow it for every UI change.

## The 5 rules

1. Use only **role tokens** for color. Never use a palette color, a hex value or an Apple system color in feature code.
2. Use only **AppFonts**, **AppTheme** and **AppMotion** for type, spacing, radius, shape and motion. Never type a number for a font size, a gap, a padding or a corner. Artwork and the handwriting canvas can use their own geometry.
3. Use an **existing component** before you build a new one. See "Components" below.
4. A component must not take a free `Color`. It takes a `PipTint` or a small enum.
5. Before you say the work is done, run `swiftlint lint --strict --baseline .swiftlint-baseline.json` and fix every error. CI runs the same check.

## Where the tokens live

| What | Swift | File |
|---|---|---|
| Color | `PipColor.<role>` | `ScoreKeeper/Theme/ClubhouseTheme.swift` |
| Game, round and player tints | `PipTint` | `ScoreKeeper/Theme/ClubhouseTheme.swift` |
| Seat colors | `PipColor.seat(_:)`, `PipColor.seatEdge(_:)` | `ScoreKeeper/Theme/PlayerColors.swift` |
| Type | `AppFonts.<style>` | `ScoreKeeper/Theme/AppFonts.swift` |
| Space, radius, widths | `AppTheme.<token>` | `ScoreKeeper/Theme/AppTheme.swift` |
| Motion | `AppMotion.<value>` | `ScoreKeeper/Theme/AppTheme.swift` |

**The Doop file is the source of truth for the design.** The PipCount screens and
components live on the Doop canvas. Doop's pinned frames, decisions and style rules
win over anything else. If Doop and this file disagree, follow Doop and tell the user.

Token names in Doop use CSS form: `accentPrimary` in Swift is `--accent-primary` in Doop.
The old claude.ai "PipCount Component Library" page is retired. Do not use it or update it.

## Color: role tokens

A role token names a **job**, not a look. Pick the token by what the thing does.

| Role token | Use it for | Do not use it for |
|---|---|---|
| `surfacePage` | The page behind everything | Cards |
| `surfaceCard` | Cards, sheets, rows | The page background |
| `surfaceSunken` | Wells, tracks, input backgrounds | Raised cards |
| `surfaceRaised` | Popovers and menus above cards | Normal cards |
| `textPrimary` | Body text, titles, icons | Text on a blue, red or yellow fill |
| `textSecondary` | Subtitles, hints, column headers | Important values |
| `textOnAccent` | Text on `accentPrimary` or `accentDanger` fills | Text on yellow |
| `textOnHighlight` | Text on `accentHighlight` (yellow) fills | Text on blue or red |
| `textOn(_ fill:)`, `textOn(_ tint:)` | Text on an action fill or on any `PipTint` fill | — |
| `textLink` | Links inside text | Buttons |
| `borderHairline` | Rules between rows, card edges | Focus |
| `borderStrong` | Strong dividers, selected outlines | Normal row rules |
| `borderPanel` | Panel edges | — |
| `borderWood` | The wood edge decoration | Plain borders |
| `borderFocus` | Keyboard focus rings | Selection |
| `accentPrimary` | The one main action on a screen, selected chips and tabs | More than one main button per screen |
| `accentPrimaryStrong` | Pressed state of `accentPrimary` | Resting state |
| `accentDanger` | Actions that delete or end something | Decoration, losing players |
| `accentLacquer` | Red decoration: stamps, starbursts | Warnings and errors |
| `accentHighlight` | Yellow buttons, highlight marks | Text |
| `accentLeader` | The player in first place: crown, score, outline | Anything else |
| `shadowCard` | Card shadows | — |
| `shadowArt` | Shadows inside artwork | Cards |
| `effectSheen` | The small top highlight on paper | — |
| `artBackdrop` | The area behind tile artwork | Cards |

### Palette names (blue, red, yellow, green, sky, coral, lilac, blueDeep)

The palette is raw. It feeds the role tokens. Palette names may appear only in:

- files in `ScoreKeeper/Theme/`
- artwork files (`*TileArt.swift`, artwork previews, confetti)
- `PipTint`, when a component needs a game, round or player color

### Current role names

Use the camelCase form of the Doop token. SwiftLint rejects the deprecated Swift names.

| Deprecated Swift name | Current role |
| --- | --- |
| `selected`, `pcSelected` | `surfaceSelected` |
| `pcOnSelected` | `textOnSelected` |
| `disabled`, `pcDisabled` | `surfaceDisabled` |
| `pcOnDisabled` | `textOnDisabled` |
| `pcControlBorder` | `borderControl` |
| `leaderWash`, `pcLeaderWash` | `surfaceLeaderWash` |
| `seatEdge` (property), `pcSeatEdge` | `borderSeatSwatch` |
| `bandMix`, `pcBandMix` | `seatBandMix` |
| `pipBackdrop`, `pcPipBackdrop` | `artPipBackdrop` |
| `pcSurface` | `surfaceScorecard` |
| `pcAction` | `accentPrimary` |
| `pcDestructive` | `accentDanger` |
| `pcSuccess` | `accentSuccess` |
| `pcWarning` | `accentHighlight` |

The seat and edge functions select an individual token for a zero-based seat index.

### Old ClubhouseTheme name → PipColor role

Some old names are now palette primitives, and some no longer exist. Use primitives only in `ScoreKeeper/Theme/` and artwork. In feature code, use the `PipColor` role.

| Old | New |
|---|---|
| `paper` | `surfacePage` |
| `paperCard` | `surfaceCard` |
| `paperSunken` | `surfaceSunken` |
| `paperElevated` | `surfaceRaised` |
| `ink` | `textPrimary` |
| `inkMuted` | `textSecondary` |
| `rule` | `borderHairline` |
| `ruleStrong` | `borderStrong` |
| `onPrimary`, `onFelt` | `textOnAccent` |
| `onYellow` | `textOnHighlight` |
| `onButton(_:)` | `textOn(_:)` with a `PipTint` |
| `felt`, `primaryFill`, `blue` | `accentPrimary` (or `textLink`, `borderFocus`) |
| `feltDeep`, `blueDeep` | `accentPrimaryStrong` |
| `danger`, `red` (for delete or end) | `accentDanger` |
| `lacquer`, `red` (for decoration) | `accentLacquer` |
| `yellow` | `accentHighlight` |
| `brass` | `accentLeader` |
| `panelBorder` | `borderPanel` |
| `woodgrain` | `borderWood` |
| `paperShadow` | `shadowCard` |
| `artShadow` | `shadowArt` |
| `warmHighlight` | `effectSheen` |
| `sky` | `artBackdrop` |

If no role fits, do not invent a color. Add a new role token to `ClubhouseTheme.swift`,
add it to the Doop file, and say so in your summary.

## Type, space, shape, motion

- **Type:** `AppFonts.display`, `hero`, `largeTitle`, `title`, `tileTitle`, `headline`, `body`, `label`, `caption`, `columnHeader`, `scoreDisplay`, `scoreMedium`, `scoreSmall`. Use `.columnHeaderStyle()` for column headers. Score digits use monospaced numbers. Display copy is lowercase ("scoreboard", "rounds").
- **Space:** `AppTheme.spacingXSmall` 6, `spacingSmall` 10, `spacingMedium` 16, `spacingLarge` 24, `spacingXLarge` 32, `spacingXXLarge` 44. `0` is allowed.
- **Radius:** `AppTheme.cornerRadiusSmall` 12, `cornerRadiusMedium` 18, `cornerRadiusLarge` 28, `cornerRadiusXLarge` 36.
- **Width:** content stops at `AppTheme.contentMaxWidth` (1,080) on iPad, forms at `formMaxWidth` (760). Phone layouts go edge to edge.
- **Motion:** `AppMotion.pressIn`, `pressOut`, `fade`, `state`, `page`, `theme`, `celebration`, `artEntrance`, `artExit`. Under Reduce Motion, use a fade.

## Components

Use the shared Swift component before you add a new view. Review its Doop source
and its DEBUG gallery specimen. Source files are in ScoreKeeper/Views/Components/
except for the page background.

| Component | File | Use |
| --- | --- | --- |
| AppToggle | AppControls.swift | Change a setting with two states. |
| AppSegmentedControl | AppControls.swift | Select one of a few visible choices. |
| AppPicker | AppControls.swift | Select one item from a native menu. |
| AppTextField | AppControls.swift | Edit a name, a target score, or other text. |
| AppSlider | AppControls.swift | Adjust a value across a range. |
| AppTabBar | AppControls.swift | Switch between root destinations. The system adapts the tab bar to a sidebar. |
| AppActionButton | AppSurfaces.swift | Show a main, secondary, or destructive action with a shared tone. |
| AppSectionHeader | AppSurfaces.swift | Show a section title with optional help text and a symbol. |
| ReleaseSheetHeader | AppSurfaces.swift | Show a tool sheet title and optional trailing controls. |
| AppGlassModifier, glassGroup | AppSurfaces.swift | Group controls on an adaptive glass surface. |
| StaggeredEntranceModifier | AppSurfaces.swift | Apply the shared entrance motion to a list of views. |
| PipCountIsland, PipCountIslandButton, PipCountIslandLabel, PipCountBackButton | AppSurfaces.swift | Support the older island presentation and its controls on compatible layouts. |
| PipCountTimerTool | AppSurfaces.swift | Set, start, and reset the shared game timer. |
| PipCountDiceTool, PipCountDie | AppSurfaces.swift | Roll one or two dice or show an individual die. |
| ScorecardSurface / .scorecardSurface | ClubhouseComponents.swift | Show content on a standard paper card. |
| LedgerRow | ClubhouseComponents.swift | Show a score with a rank, name, and seat mark. |
| PlayerColorPip | ClubhouseComponents.swift | Mark a seat when a separate label already gives the identity. |
| StampBadge | ClubhouseComponents.swift | Mark a finished state. |
| BrassCrown | ClubhouseComponents.swift | Mark the leader. |
| PaperChip | ClubhouseComponents.swift | Show a compact choice or status. |
| PipCountAssetArtwork, PipCountGeometricArtwork | ClubhouseComponents.swift | Show bundled or procedural PipCount illustrations. |
| BauhausPlayerShape, TriangleShape | ClubhouseComponents.swift | Draw a seat silhouette or an artwork triangle. |
| BauhausStarburst | ClubhouseComponents.swift | Show a celebration mark. |
| UndoToast / .undoToast | FeedbackStates.swift | Offer a way to reverse an action. |
| LoadingState | FeedbackStates.swift | Show that the app is waiting for content. |
| EmptyState | FeedbackStates.swift | Explain an empty list and offer a next action when available. |
| ErrorState | FeedbackStates.swift | Explain a failure and offer a retry. |
| ValidationMessage | FeedbackStates.swift | Explain how to correct a field. |
| StatMetricCard | GameResultComponents.swift | Show one statistic and its label. |
| RoundBreakdownCard | GameResultComponents.swift | Show points per player for one completed round in game detail. |
| FinalScoreDigits | GameResultComponents.swift | Align digits in final scores. |
| GameTypeTile | GameTypeTile.swift | Select a game and see its title and description. |
| GameTypeArtwork | GameTypeTile.swift | Draw the artwork above the game tile label. |
| DinnerTileArt | DinnerTileArt.swift | Draw the Dinner tile image and its entrance. |
| Phase10TileArt | Phase10TileArt.swift | Draw the Ten Phases tile image and its entrance. |
| HomeEmptyHero | HomeComponents.swift | Offer a game start when there is no game to resume. |
| HomeEmptyGames | HomeComponents.swift | Show the history placeholder before a game is complete. |
| NewGameButton | HomeComponents.swift | Offer a new game beside an active game. |
| ActiveGameRow | HomeComponents.swift | Resume or delete an active game. |
| HomeRecentGamesSection | HomeComponents.swift | Show up to five recent games and a link to all history. |
| RecentGameRow | HomeComponents.swift | Show a completed game, result, and relative date. |
| QuietLinkRow | HomeComponents.swift | Show a ruled link to a related screen. |
| SavedPlayerCard | HomeComponents.swift | Open statistics for one saved player. |
| HomeToolButton | HomeComponents.swift | Open a Home tool and show the current timer when it runs. |
| OnboardingGameCover | OnboardingComponents.swift | Show a sample game choice. |
| OnboardingRosterLine | OnboardingComponents.swift | Show a sample player and seat mark. |
| OnboardingPegStrip | OnboardingComponents.swift | Show sample stage progress. |
| OnboardingWritingMock | OnboardingComponents.swift | Show a sample written score and recognition result. |
| OnboardingStatsLine | OnboardingComponents.swift | Show a sample player result. |
| OnboardingPageDots | OnboardingComponents.swift | Show onboarding page progress. |
| PlayerBadge | PlayerBadge.swift | Show a seat shape and optionally a player name. |
| PlayerGlyph | PlayerBadge.swift | Show the seat glyph in a small space. |
| PlayerSetupRow | PlayerBandComponents.swift | Show one seat with its name and setup actions. |
| ScoreBand | PlayerBandComponents.swift | Show or edit the score for one player. |
| PlayerBandStack | PlayerBandComponents.swift | Show the bands of the players in order. |
| SetupPlayerHeader | PlayerEntryComponents.swift | Name the current game above the Add Players form. |
| SavedPlayersBar | PlayerEntryComponents.swift | Add saved players to the roster. |
| PlayerNameFields | PlayerEntryComponents.swift | Lay out the editable names for the current roster. |
| PlayerNameRow | PlayerEntryComponents.swift | Edit or remove one roster name. |
| AddPlayerControls | PlayerEntryComponents.swift | Offer a new seat or open the saved roster. |
| PlayerMark | PlayerMark.swift | Show a seat-specific color and shape. |
| PressableButtonStyle | PressableButtonStyle.swift | Apply shared press feedback to a tappable element. |
| ScoreCard | ScoreCard.swift | Show a compact running score in the scoring header. |
| ScoreWritingCanvas | ScoreWritingCanvas.swift | Capture a handwritten score and return the drawing to the scoring flow. |
| ScorecardShareCard | ScorecardShareCard.swift | Render a finished game as a share image. |
| ScoringScreenLayout | ScoringComponents.swift | Arrange scoring content, actions, and the round log. |
| ScoreboardHeader | ScoringComponents.swift | Show the running scores in a horizontal strip. |
| RoundBanner | ScoringComponents.swift | Show a round number and its scoring rule. |
| RoundHistoryStrip | ScoringComponents.swift | Show recent rounds and their scores. |
| PegBoardStrip | ScoringComponents.swift | Show stage progress in Ten Phases. |
| DeckActionStyle | ScoringComponents.swift | Apply press feedback to small actions in the round entry deck. |
| AppSettingsSection | SettingsComponents.swift | Group related settings rows. |
| SettingsRow | SettingsComponents.swift | Show a setting, an optional current value, and a disclosure action. |
| LegalSupportLink | SettingsComponents.swift | Show a link to support or policy information. |
| PaywallBenefit | SettingsComponents.swift | Show one benefit of the paid plan. |
| PlanOption | SettingsComponents.swift | Select one purchase plan and show its price and any trial. |
| StandingsList | StandingsList.swift | Show ranked final results. |
| PipCountArtworkCatalogPreview | PipCountArtworkCatalogPreview.swift | Review artwork in the DEBUG catalog. |
| PipCountPaperBackground / .appBackground | ../../Theme/AppTheme.swift | Apply the standard page surface. |

### Rules for new components

- Take a `PipTint` (or a small enum) for color. Never `let tint: Color` or `var color: Color`.
- Take an enum for size and style (like `PlayerBadge` sizes), not raw numbers.
- Keep tap targets at 44 pt or more.
- Support Dynamic Type up to accessibility sizes. Support light and dark mode, Reduce Motion and Reduce Transparency.
- Never show a player by color alone. Use the seat shape or glyph too.
- Add the new component to the Doop file, with a "use it when" and "do not use it when" decision.

## Lint and CI

- Rules: `.swiftlint.yml`. Every rule message says what to use instead.
- Old code is listed in `.swiftlint-baseline.json`, so it does not fail. If you change a line that has an old violation, fix that line too.
- Do not edit `.swiftlint-baseline.json` to hide a new violation. Do not add `swiftlint:disable` comments unless the user agrees.
- CI: `.github/workflows/pipcount-design-lint.yml` runs on every pull request to `main`.
