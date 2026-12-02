# ScoreKeeper Learnings

Shared memory for the ScoreKeeper Codex team. Keep this concise, factual, and durable.

## Operating Model

- Chief of Staff / Orchestrator owns task intake, thread coordination, quality bars, commit messages, and review pressure.
- QA Tester is used for commit-ready work only. Testing should be targeted, adversarial, and based on real UI interaction, not broad full regressions by default.
- Bugs should get regression tests when the codebase has a fitting test surface.
- If the same error appears twice, stop retrying blindly. Research 3-5 plausible fixes, choose the most efficient one, and implement it.
- Any change to OpenAI API interaction must be escalated with before-and-after behavior and must not ship without explicit user review.

## Project Context

- ScoreKeeper is a native iOS scorekeeping app built with SwiftUI and SwiftData.
- User-facing game types currently include Scoreboard, What's for Dinner, and Ten Phases. Internal model/file names may still use `phase10` for persistence compatibility.
- Navigation is centralized through `NavigationRouter` and `AppDestination` in `ScoreKeeper/App/ContentView.swift`.
- The UI screen network artifact for redesign prep lives at `docs/ui-screen-network.md`, with a generated route-strip PNG at `docs/ui-screen-network-route-strips.png`.
- Head-to-Head and Player Stats are centralized `AppDestination` routes; Home exposes Game History whenever at least one completed game exists.
- Persistent gameplay state centers on `GameSession`, `Player`, `Round`, and `ScoreEntry` models under `ScoreKeeper/Models`.
- Scoring behavior is split through engines under `ScoreKeeper/Engines`.
- SwiftData route loaders should resolve stored `PersistentIdentifier` values with typed fetches against `persistentModelID`; do not use `ModelContext.model(for:)` as an optional existence check because missing or invalid IDs can trap when a faulted model property is accessed.
- App verification uses TesterArmy `tests/*.e2e.ts` with `-in-memory-store`.
- Simulator preview/control tooling is available through `npm run sim`, which launches ScoreKeeper and serves the simulator at `http://localhost:3200`.
- Project environment: native SwiftUI/SwiftData, scheme `ScoreKeeper`, iOS 26.0+, bundle id `com.icequeen.scorekeeper`, team `4JRB53LG5C` (Debug automatic signing; Release manual App Store profile).

## Current Worktree Snapshot

- Canonical worktree: `/Users/prateekranka/Cowork/ScoreKeeper`. The remote default branch now includes the complete trophy-mascot pixel redesign through merged PR #1 (`9246145`).
- The former default UI is preserved locally under `archive/pre-pixel-release-20260712` and `archive/old-default-20260712`; do not use those branches for release builds.
- App Store release work continues on `codex/app-store-release` from the merged canonical redesign.

## App Store Readiness

- Product-screen readiness is tracked in `docs/app-store-readiness.md`; required in-app release screens are onboarding, paywall, and review ask.
- Onboarding is redesigned and marked done for App Store readiness; remaining release screens are paywall and review ask.
- `ScoreKeeper/PrivacyInfo.xcprivacy` is present and declares UserDefaults required-reason API usage with reason `CA92.1`.
- Unsigned generic iOS Release archive passed local archive validation. Signed Release archive succeeds locally only with an Apple Development identity/profile.
- Local keychain did not have an Apple Distribution identity available during the July 7, 2026 readiness pass; App Store upload/distribution needs that account/certificate/profile path resolved.
- Full one-shot `xcodebuild test` UI-suite runs can stall at `Testing started` on the iOS 26.4/26.5 simulator runner. Use bounded `-only-testing` slices on the isolated `ScoreKeeper App Store Review 26.4` simulator when this occurs.
- On July 7, 2026, all ScoreKeeper UI tests passed via bounded `-only-testing` slices on `ScoreKeeper App Store Review 26.4`; `testPlayerStatsNavigationFromStatsEntry` also passed focused after the test helper cleanup.

## Task And Commit Flow

- Convert loose notes, voice notes, or walking thoughts into structured tasks before implementation.
- Commit straight to `main` and push. Do not create branches or pull requests.
- Before you push, run `swiftlint lint --strict --baseline .swiftlint-baseline.json` and the tests for the changed flow. GitHub runs the lint and build workflows on every push to `main`.
- Route every change through the Chief of Staff thread for review before it is pushed.
- QA Tester should run only after implementation is ready to commit and should focus on the changed workflow plus likely adjacent breakpoints.

## Clubhouse Scorecard Redesign (July 2026)

- Branch `redesign/ios26-scorecard` carries the full visual redesign (spec: `docs/redesign-spec.md`): ClubhouseTheme paper/ink/felt/lacquer/brass tokens, selective Press Start 2P/VT323 accents with SF task typography, ledger components, onboarding, StoreKit 2 paywall ($0.99 one-time after 25 free games), and the personal review ask.
- `ScoreKeeperUITests/testScreenshotTour` is an env-gated design-QA tour: set `SCREENSHOT_DIR=<dir>` in the test-run environment (or the generated `.xctestrun` `TestingEnvironmentVariables`) and run it with `-only-testing` to capture the main flows. The review milestone captures the eligible Game Over screen because Apple's native review prompt is not deterministic in UI tests.
- Monetization test hooks (honored only with `-in-memory-store`): `-unlock-pro`, `-free-games-exhausted`, `-force-review-ask`.
- Premium-polish verification captures live under `screenshots/premium-polish/`; the July 12 tour passed on `ScoreKeeper App Store Review` (iOS 26.5).
- Motion uses the shared `AppMotion` tokens in `AppTheme.swift`: 100/140ms press feedback, 160ms fades, 180ms state changes, 240ms page changes, and a critically damped spring only for rare entrance emphasis. Frequent navigation and page loads arrive immediately.
- Every custom motion path must honor Reduce Motion. Keep scale entrances at 0.96 or above, avoid decorative bounce, and reserve long-running animation for the game-over confetti celebration.
- The official Emil Kowalski `apple-design`, `emil-design-eng`, `improve-animations`, and `review-animations` skills are installed in `~/.codex/skills`; restart Codex before relying on automatic discovery in a fresh session.
- Motion-polish verification captures live under `screenshots/motion-polish/`; the 14-screen July 12 tour and focused onboarding, score-stepper, paywall, and review-ask flows pass on iOS 26.5.
- Paywall and review-ask release sheets now share the product's scorecard vocabulary: compact native section headers, ledger-style rows, 18pt surfaces, and gameplay-style bottom actions. Light-mode proof lives under `screenshots/sheet-alignment/`.
- Do not attach an `accessibilityIdentifier` to the root of a SwiftUI sheet: on iOS 26 it can propagate over descendant identifiers. Identify the meaningful title and controls individually instead.
- `scripts/serve-sim.mjs` must launch `com.icequeen.scorekeeper`; the older `com.prateekranka.scorekeeper` value was stale.

## App Store Submission Prep (July 12, 2026)

- Live App Store Connect verification on July 22 confirmed `com.icequeen.scorekeeper.unlimited` is already a Non-Consumable. The App Review message's “consumable item” wording was generic; the actual issue was that the IAP was omitted from the original version submission. The existing product was restored to Ready for Review and added to the draft submission, and the app/catalog continue to use that verified identifier.
- Version `1.0` build `7` is valid in ASC, has export compliance set to no non-exempt encryption, and is attached to App Store version 1.0. The target/project signing team is `4JRB53LG5C`.
- `.asc/metadata` contains English PipCount app-info/version drafts. Support and privacy URLs are live. The Paid Apps Agreement, banking, and tax forms were active on July 22; the existing non-consumable must be submitted together with version 1.0.
- `docs/privacy-policy.md` reflects the implementation: SwiftData/UserDefaults and a device-only Keychain allowance counter, StoreKit purchases, and no analytics, tracking, ads, developer server, or cloud sync.
- `screenshots/app-store-raw/` contains a 14-screen iPhone 17 Pro Max tour; `screenshots/app-store-69/` is the curated 10-screen upload set. Both use 1320×2868 PNGs and pass `asc screenshots validate --device-type IPHONE_69`.
- Distribution signing uses Apple Distribution identity `7A3BD74D6E377B4512D66FCBF8C3701F3B4CF297` and installed profile `ScoreKeeper App Store Build 3`; archive only from the canonical trophy-mascot code.
- ASC CLI authentication uses issuer `50b76771-2e18-454c-81fd-845e94864820` and Admin key ID `Y3G56JD647`; the separate subscription key is for IAP server APIs, not ASC uploads.
- The sibling `ColorFlow` GitHub repository (`prateekranka/Coloringbook`) has Actions secrets named `ASC_KEY_ID`, `ASC_ISSUER_ID`, and `ASC_KEY_P8_BASE64`; GitHub does not expose secret values locally, and no public support/privacy URLs were found there.
- Final PipCount marketing screenshots are generated with the ParthJadhav screenshot editor under `release/app-store-screenshots/`; the upload-ready 6.9-inch English set lives at [screenshots/app-store-final/iphone-6.9-en/](https://github.com/prateekranka/ScoreKeeper/tree/8c5354f272328ae9def2ccb5c27f522ec5594334/screenshots/app-store-final/iphone-6.9-en).
- On July 15, the six 1320×2868 storefront screenshots were regenerated from build 7's PipCount/Ten Phases UI, validated with zero errors or warnings, and replaced successfully in App Store Connect.
- Build 3 must not ship: release QA found that a refunded/revoked purchase could remain unlocked from cached UserDefaults. `StoreManager` now treats verified `Transaction.currentEntitlements` as authoritative, maps thrown user cancellation back to idle, and has four deterministic unit regressions. The corrected release binary starts at build 4.
- Use stable Xcode 26.6 for release archives. Xcode 27 beta StoreKitTest is unreliable across suites; its isolated purchase case passed, but deterministic StoreManager tests are the durable CI surface. On July 12, 2026, those tests passed 4/4 on the iOS 26.4 review simulator.
- Paid Apps agreement, banking, and tax status must be rechecked in App Store Connect immediately before paid submission because the public API does not expose a reliable final status.

## PipCount Hero Icon Release Handoff (July 15, 2026)

- PipCount Hero is the approved shipping icon. Its pixel-exact 1024px source is [design/icon-concepts/apple-icon-composer/PipCount-Hero-Cup.icon/Assets/reference-hero-cup.png](https://github.com/prateekranka/ScoreKeeper/blob/8c5354f272328ae9def2ccb5c27f522ec5594334/design/icon-concepts/apple-icon-composer/PipCount-Hero-Cup.icon/Assets/reference-hero-cup.png); the complete Apple Icon Composer package is [design/icon-concepts/apple-icon-composer/PipCount-Hero-Cup.icon](https://github.com/prateekranka/ScoreKeeper/tree/8c5354f272328ae9def2ccb5c27f522ec5594334/design/icon-concepts/apple-icon-composer/PipCount-Hero-Cup.icon).
- `ScoreKeeper/Assets.xcassets/AppIcon.appiconset` now uses that artwork. `Icon-1024.png` is byte-for-byte identical to the approved source; smaller iPhone/iPad slots were regenerated with nearest-neighbor scaling to preserve the pixel treatment.
- PipCount 1.0 build 7 was archived from pushed commit `dfb1f66` with stable Xcode 26.6, verified as signed by team `4JRB53LG5C`, uploaded through the ASC Admin-key profile, processed as valid, and attached to App Store version 1.0.
- Build 7 is in the `PipCount External Testers` group and is `WAITING_FOR_REVIEW` in Beta App Review. Enable the public link only after approval. App Store version review remains separate and must wait for the privacy, agreements, and first-IAP-with-version gates.
