# Step 2 — Shared library

The Swift components own their visual styles. Screens pass data, bindings or actions. AppButtonRole, PipTint and GameType select the colors of components.

| Old place | Shared file | Parts |
| --- | --- | --- |
| HomeView.swift | HomeComponents.swift | HomeEmptyHero, HomeEmptyGames, NewGameButton, ActiveGameRow, HomeRecentGamesSection, RecentGameRow, QuietLinkRow, SavedPlayerCard, HomeToolButton |
| PlayerSetupView.swift | PlayerEntryComponents.swift | SetupPlayerHeader, SavedPlayersBar, PlayerNameFields, PlayerNameRow, AddPlayerControls |
| YouView.swift and LegalSupportView.swift | SettingsComponents.swift | AppSettingsSection (YouSection), SettingsRow (YouRow), LegalSupportLink |
| PaywallView.swift | SettingsComponents.swift | PlanOption and PaywallBenefit |
| GameDetailView.swift, PlayerStatsView.swift, GameOverView.swift | GameResultComponents.swift | RoundBreakdownCard (RoundCard), StatMetricCard (DetailMetricCard and PlayerStatMetricCard), FinalScoreDigits |
| ContentView.swift | OnboardingComponents.swift | OnboardingGameCover, OnboardingRosterLine, OnboardingPegStrip, OnboardingWritingMock, OnboardingStatsLine, OnboardingPageDots |
| Phase10ScoringView.swift, RoundEntryDeckView.swift | ScoringComponents.swift | PegBoardStrip and DeckActionStyle |
| ContentView, GameConfig, HeadToHead, Home, Phase 10 and Player Setup | AppControls.swift | AppTabBar, AppToggle, AppPicker, AppSegmentedControl and AppTextField. AppSlider is available for future screens. |
| GameConfigView.swift | FeedbackStates.swift | ValidationMessage |

HomeHeader, HomeActiveGamesSection, HomeStatsSection and HomeQuickToolsRow arrange the Home screen. HomeToolSheet, ToolSheetContent and AddSavedPlayerSheet keep their screen workflows in HomeView. GamePickerHero and GameConfigHero arrange their screen content. RoundBreakdownSection groups all the rounds in game detail. GameHistoryEntranceModifier applies the history screen entrance. RoundSavedView is the complete round result. SessionLoader loads data for a route. PipCountRootSurface, PipCountStatusCapsule, PipCountStatusCapsuleHost and PipCountNavigationRoot own the root layout. OnboardingView, WelcomeScreen, OnboardingPageView and OnboardingArtwork arrange the onboarding screens.

There are 38 new component mains on the [Doop Components page](https://doop.design/c/1mitlnGOiK?page=xLT8jJJ5V6). The evidence folder contains their IDs and representative screenshots. Sixteen existing mains have current Swift source links. All 33 screen frames retained their original layout, size and edit timestamp. CLAUDE.md lists the Swift components and their uses.

Doop shows the artwork in its resting state. Swift runs the artwork motion. The artwork catalog is a DEBUG screen for reviewing those assets.

The full and holds models for the round entry deck and game session lifecycle pass before and after the change. Both drift checks list files that differ from their approved source snapshots. The before checks already reported drift.

Five uses of pure black now use the Doop near-black token. These uses are in Welcome, Paywall, the round entry deck and Game Over. The gallery has a new layout and controls. The evidence folder contains the before-and-after screenshots and the visible differences.

## Numeric values after review

The requested search found 38 explicit zero gaps. The first pass left zero gaps in the stack layout. Each gap now uses `AppTheme.spacingNone`, which has a value of zero.

| Source | Zero gaps replaced |
| --- | --- |
| RoundEntryDeckView.swift | 7 |
| ContentView.swift | 7 |
| PlayerBandComponents.swift | 5 |
| GameOverView.swift | 2 |
| FeedbackStates.swift | 2 |
| ComponentGallery.swift | 2 |
| AppSurfaces, GameConfig, GameHistoryList, GameResultComponents, GenericScoring, HeadToHead, HomeComponents, LegalSupport, Paywall, PlayerRosterSheet, ScorecardShareCard, ScoringComponents, SettingsComponents | 1 each |

The search found no literal font size in `.system(size:)`, padding, spacing, or corner radius in app Swift files after the change. `ToolArtwork` still sets a 32-point symbol size inside a fixed artwork composition.

ScoreWritingCanvas uses numeric drawing dimensions for PencilKit and handwriting recognition. The four drawing settings below stay local to the drawing code.

| Setting | Reason |
| --- | --- |
| Pen width of 8 points | It sets the width of the captured ink stroke. |
| Recognition crop margin of 5 percent or 24 points | It leaves room around ink before the code fits it to the recognition image. |
| Recognition image of 512 by 256 pixels with a 16-pixel inset | It sets the image dimensions and border for the recognizer. |
| Preview crop margin of 5 percent or 24 points | It leaves room around ink in the preview thumbnail. |

Both full and holds models passed for the round entry deck and game session lifecycle before and after the correction. The drift reports list the same files as before. The Swift changes retain the original values.
