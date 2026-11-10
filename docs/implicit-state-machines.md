# Implicit state machines in ScoreKeeper (pipcount)

Read-only audit, 2026-11-02, at commit `25e66d07`. No code was changed.

An *implicit state machine* here means state that moves through distinct phases
but is spread over several booleans, optionals, counters, strings or ints
instead of one explicit type. Paths below are relative to the repo root.

Each entry lists:

- **Where** the state lives.
- **Real states** the feature actually has.
- **Transitions** and where they happen.
- **Invalid combinations** the current shape allows.
- **Risk** (high / medium / low) and why.

Ranked most risky first.

| # | Machine | Risk |
|---|---------|------|
| 1 | Paywall and purchase flow | High |
| 2 | Game lifecycle on `GameSession` | High |
| 3 | Round entry deck (handwriting → confirm → save) | High |
| 4 | Monetization funnel flags (persisted ints) | Medium |
| 5 | Start-game locks and rematch | Medium |
| 6 | Root modal presentation and entry points | Medium |
| 7 | Scoring screen round / end-game flow | Medium |
| 8 | Navigation router transition queue | Medium |
| 9 | Layout mode (Duo rail, island, size class, accessibility) | Medium |
| 10 | Product loading (`productState`) | Low |
| 11 | Delete confirmations (Home, Roster) | Low |
| 12 | Review ask | Low |
| 13 | Turn timer tool | Low |
| 14 | Onboarding and score-deck tutorial | Low |
| 15 | Theme mode string | Low |
| 16 | Startup store open | Low |
| 17 | Notification sync loop | Low |

---

## 1. Paywall and purchase flow - High

**Where**

- `ScoreKeeper/Services/StoreManager.swift:35` `purchaseState` (enum, but see below)
- `ScoreKeeper/Services/StoreManager.swift:38` `paywallRoute: PaywallRoute?`
- `ScoreKeeper/Services/StoreManager.swift:40` `paywallPresentedThisSession: Bool`
- `ScoreKeeper/Services/StoreManager.swift:69` `afterPurchase: (() -> Void)?`
- `ScoreKeeper/Services/StoreManager.swift:39` `hasPreparedLaunch: Bool`
- `ScoreKeeper/Views/Paywall/PaywallView.swift:8` `selectedPlan`

`PurchaseState` and `PaywallRoute` are enums, but the *flow* is the product of
four independent fields: route (none / main / gift) × purchase state × pending
"after purchase" action × "seen this session".

**Real states**

1. Hidden, nothing pending.
2. Main offer shown, idle.
3. Main offer shown, purchase or restore in flight.
4. Main offer shown, failed (with message) or Ask-to-Buy pending.
5. Gift (exit) offer shown, idle / in flight / failed.
6. Closed after success, pending action about to run.
7. Closed without purchase, pending action dropped.

**Transitions**

- Show: `presentPaywall` (`StoreManager.swift:291`), from launch
  (`StoreManager.swift:115-124`), Home / Game picker / Player setup / Game
  config / Game over "start" guards, and the gift entry point
  (`ContentView.swift:208`).
- Main → gift on first close: `closePaywall` (`StoreManager.swift:300-320`).
- Close: `closePaywall`, `dismissPaywallForNavigation`
  (`StoreManager.swift:322`), success paths (`StoreManager.swift:206`, `230`,
  `279`).
- Run pending action: `paywallDidDismiss` (`StoreManager.swift:327`) from the
  cover's `onDismiss` (`ContentView.swift:195`).
- Purchase: `purchase` (`StoreManager.swift:181-219`); restore
  (`StoreManager.swift:222-238`).

**Invalid combinations the shape allows**

- **Close while buying.** The close button (`PaywallView.swift:23`) is never
  disabled while `isBusy`. Closing the main offer mid-purchase moves to the
  gift route and sets `purchaseState = .idle` (`StoreManager.swift:305`) while
  the first `product.purchase()` is still awaiting. `isBusy` is now false, so a
  second purchase (gift) can start. Whichever finishes last overwrites
  `purchaseState`.
- **Pending action lost.** If the user closes the gift offer mid-purchase, the
  cover dismisses, `paywallDidDismiss` sees `isPro == false` and drops
  `afterPurchase`. When the purchase then succeeds, the user is Pro but the
  game they tried to start never starts.
- `purchaseState == .success` while `paywallRoute == nil` stays set until the
  next `presentPaywall`; any view that reads it later sees a stale success.
- Ask-to-Buy (`.pending`) is stored as `.failed("…waiting for approval")`
  (`StoreManager.swift:209`). "Waiting" and "failed" are different states but
  look the same to the UI.
- `afterPurchase != nil` with `paywallRoute == nil` is reachable when a
  presentation is replaced before dismiss runs.

**Why high:** money path. Double purchase attempts and silently dropped
"start game after buying" are user-visible and hard to reproduce.

---

## 2. Game lifecycle on `GameSession` - High

**Where**

- `ScoreKeeper/Models/GameSession.swift:9` `completedAt: Date?`
- `ScoreKeeper/Models/GameSession.swift:10` `isComplete: Bool`
- `ScoreKeeper/Models/GameSession.swift:11` `winnerID: UUID?`
- `ScoreKeeper/Models/GameSession.swift:7`, `:14` `gameTypeRaw`, `winConditionRaw` (strings)

**Real states**

1. Set up, no rounds yet.
2. In progress (one or more rounds).
3. Target reached / ten phases done, but not yet ended ("can end").
4. Completed with a single winner.
5. Completed with a tie or no winner.

**Transitions (three separate writers, three different rules)**

- Manual end: `ScoringView.endGame` (`ScoreKeeper/Views/Scoring/ScoringView.swift:81-95`)
  sets `completedAt = .now`.
- Phase 10 end: `Phase10ScoringView.finishGame`
  (`ScoreKeeper/Views/Scoring/Phase10ScoringView.swift:231-245`) sets `completedAt = .now`.
- Generic auto-end: `GenericRoundPersistence.completeIfQualified`
  (`ScoreKeeper/Views/Scoring/GenericScoringView.swift:150-155`) sets
  `completedAt = completedAt ?? lastRound.createdAt`, and restores all three
  fields by hand on save failure (`:116-121`, `:141-146`).
- Undo of the last round (`ScoreKeeper/Views/Components/ScoringComponents.swift:260-275`)
  never touches completion.

**Invalid combinations the shape allows**

- `isComplete == true` and `completedAt == nil` (the generic rule falls back to
  an optional). Home lists games by `isComplete`
  (`ScoreKeeper/Views/Home/HomeView.swift:19-25`), but history lists them by
  `completedAt != nil` (`ScoreKeeper/Views/Home/GameHistoryListView.swift:17-19`).
  Such a game would vanish from history but count as finished on Home.
- `isComplete == false` with `completedAt` or `winnerID` set (only prevented
  by every writer remembering to roll back).
- `winnerID` holds only `winners.first`, so ties collapse to one arbitrary
  player. Nothing reads `winnerID` (every screen and `StatsCalculator`
  recomputes winners from the engine), so it is dead, persisted state that can
  disagree with what the app shows.
- Unknown `gameTypeRaw` / `winConditionRaw` strings silently become
  `.generic` / `.highestScore` (`GameSession.swift:23`, `:62-66`).
- "Can end but not ended" (state 3) is not stored at all; see #7.

**Why high:** persisted data. Wrong combinations survive restarts and feed
history, stats and head-to-head.

---

## 3. Round entry deck - High

**Where:** `ScoreKeeper/Views/Scoring/RoundEntryDeckView.swift`

- `:4-10` `ScoreEntryState` (explicit: drawing / recognizing / confirming / manual / noInk)
- Side fields that belong to those states: `:32` `manualEntry`,
  `:36-38` `capturedImage`, `capturedPreviewImage`, `sourceImage`,
  `:43` `recognitionRequestID`, `:44` `manualFromRecognitionFailure`
- Presentation phase: `:39` `isPresented`, `:40` `isExiting`
- Submit phase: `:45` `submissionErrorMessage`
- Capture handshake counters: `:30` `clearTriggers`, `:34` `captureTrigger`,
  `:35` `captureEvent`, mirrored in
  `ScoreKeeper/Views/Components/ScoreWritingCanvas.swift:5-9`, `:23-57`
- Cursor: `:28` `currentIndex`, `:29` `scores`
- Tutorial: `:33` `showTutorial` (see #14)

**Real states**

Per card: drawing → capturing → recognizing → confirming(value, image) or
noInk or manual(reason) → accepted. Per deck: entering → active → submitting →
submit failed → exiting.

**Transitions**

`recognizeCurrent` (`:853`), `handleCaptureEvent` (`:775-819`),
`showManualEntry` (`:841`), `redraw` (`:867`), `accept` (`:879-916`),
`clear` (`:828`), `switchPlayer` (`:936-957`),
`submitRetainingDraftOnFailure` (`:918-929`), `performExit` (`:973-990`).

**Invalid combinations the shape allows**

- The same five side fields are reset by hand in six functions (`clear`,
  `showManualEntry`, `recognizeCurrent`, `redraw`, `accept`, `switchPlayer`).
  Missing one reset in a future edit leaks an old image or "couldn't read
  that" label into the next card.
- `.confirming` with `sourceImage == nil`; `.manual` with a stale
  `manualFromRecognitionFailure`; `.drawing` with a leftover `capturedImage`.
- `recognitionRequestID` duplicates the ID inside `.recognizing(requestID:)`;
  the two must be kept equal by hand (`:777-780`, `:796-800`).
- `isPresented == false && isExiting == true` has no meaning.
- With Reduce Motion on, `performExit` never sets `isExiting` (`:977-980`), so
  a second cancel tap can call the completion twice.
- `currentIndex` indexes `session.players`, a SwiftData to-many relationship
  whose order is not guaranteed; the "current card" can point at a different
  player after a reload while `scores` (keyed by ID) stays correct.

**Why high:** this is the core action of the app. It is well guarded today,
but its correctness depends on many hand-written resets staying in sync.

---

## 4. Monetization funnel flags - Medium

**Where:** `ScoreKeeper/Services/MonetizationPreferences.swift:5-52` (ints in
UserDefaults and Keychain, only ever increase, via `max`).

- `accessPolicy`: 0 = unknown, 1 = new user (no free games), 2 = grandfathered
  (magic numbers; read at `StoreManager.swift:50`, written at
  `MonetizationPreferences.swift:49-52` and `StoreManager.swift:370`, `:374`).
- `exitOfferSeen`, `paywallDismissed`, `converted`, `permissionAsked` (0/1).
- `exitOfferClosedAt`, `weeklyAnchor` (epoch seconds as Int).

**Real states:** fresh → policy decided → paywall seen → dismissed → gift
offered → gift closed → notifications asked → converted.

**Transitions:** `StoreManager.closePaywall` (`:300-320`), `presentPaywall`
(`:296`), `applyEntitlementSnapshot` (`:275`),
`NotificationScheduler.askPermissionIfNeeded` / `synchronize`
(`ScoreKeeper/Services/NotificationScheduler.swift:85-106`).

**Invalid combinations the shape allows**

- `converted == 1` can never go back to 0. A subscriber who lapses or is
  refunded keeps `converted`, so all reminders are removed forever
  (`NotificationScheduler.swift:109-112`) and permission is never asked again.
  `closePaywall` uses the live `hasConverted` instead (`StoreManager.swift:309`),
  so the two disagree.
- Any int other than 0/1/2 for `accessPolicy` is treated as "not
  grandfathered".
- `exitOfferSeen` is set by two paths (`presentPaywall(.gift)` and
  `claimExitOffer`), so "gift seen via quick action" and "gift seen via exit"
  cannot be told apart.

**Why medium:** persisted and cannot be undone, but each flag is simple and
the effect is mostly on reminders and offers.

---

## 5. Start-game locks and rematch - Medium

**Where**

- `ScoreKeeper/Views/Setup/PlayerSetupView.swift:20` `isStartingGame`;
  reset in `onAppear` (`:110-115`); set in `startGame` (`:232-256`).
- `ScoreKeeper/Views/Setup/GameConfigView.swift:19` `isStartingGame`; set in
  `startConfiguredGame` (`:315-334`); **never reset on success**, and
  `onAppear` (`:75-78`) does not reset it.
- `ScoreKeeper/Views/Summary/GameOverView.swift:436-466` `playAgain`: **no lock**.
- `StoreManager.gamesStartedCount` (`StoreManager.swift:37`, `:333-339`).

**Real states:** idle → checking allowance → paywall → creating → created and
navigating → (back) idle.

**Invalid combinations the shape allows**

- In island / Duo rail mode the scoring screen shows a Back button
  (`ScoringComponents.swift:91`). Popping back to Game config leaves
  `isStartingGame == true`, so "start game" stays disabled with no way out but
  leaving the screen.
- Rematch has no lock. Two fast taps on "play again" create two games, record
  two free-game starts, and queue two scoring pushes in the same router batch.
- The free-game count is recorded in three places after three different saves.

**Why medium:** a double tap can use up a free game and create a duplicate
game; the stuck button is a dead end on Duo / iPad.

---

## 6. Root modal presentation and entry points - Medium

**Where:** `ScoreKeeper/App/ContentView.swift`

- `:126` `hasCompletedOnboarding` (@AppStorage)
- `:118` `showProManagement`, `:119` `pendingProManagement`
- `:117` `AppEntryPoint.shared.destination` (`ScoreKeeper/Services/AppEntryPoint.swift:19`)
- `:188-193` one `fullScreenCover` whose Bool is
  `shouldShowOnboarding || paywallRoute != nil` and whose setter does nothing
- `StoreManager.hasPreparedLaunch`

**Real states:** launching → onboarding → paywall → app; plus "deep link
waiting", "manage-subscription sheet waiting for cover to close", "manage
sheet shown".

**Transitions:** `.task` launch (`:158-161`), scene active (`:162-169`),
`handleEntryPoint` (`:203-222`), `presentationDidDismiss` (`:195-201`),
onboarding finish (`:150`, `:171-173`).

**Invalid combinations the shape allows**

- Onboarding and paywall can both be "on". The cover shows onboarding, and the
  paywall silently waits behind it. When onboarding ends the content swaps to
  the paywall without a dismiss, so no `onDismiss` runs between them.
- `pendingProManagement == true` relies on the cover's `onDismiss`. If
  `paywallRoute` was set but the cover never actually appeared, `onDismiss`
  never fires and the manage sheet never opens.
- `.home` and `.proManagement` deep links close the paywall through
  `dismissPaywallForNavigation`, which skips the bookkeeping `closePaywall`
  does (dismiss flag, exit offer).
- `destination` is a one-slot queue; a second notification tap before the
  first is handled replaces it.

**Why medium:** affects first launch and notification taps; failures look
like "nothing happened".

---

## 7. Scoring screen round / end-game flow - Medium

**Where**

- `ScoreKeeper/Views/Scoring/ScoringView.swift:9-10` `showEndGameAlert`, `saveError`
- `ScoreKeeper/Views/Scoring/GenericScoringView.swift:9-11` `saveError`,
  `didRouteToGameOver`, `showDeck`
- `ScoreKeeper/Views/Scoring/Phase10ScoringView.swift:9-14` `completedPhase`,
  `showGameCompleteAlert`, `pendingGameCompleteAlert`, `saveError`, `showDeck`
- `ScoreKeeper/Views/Scoring/WhatsForDinnerScoringView.swift:8-10` `callerID`, `showDeck`
- `ScoreKeeper/Views/Components/ScoringComponents.swift:39-40` `isActionLocked`,
  `actionUnlockTask`

**Real states:** scoreboard → deck open → round saved → (deck closing) →
"game can end" prompt → ended → game over screen; or save failed.

**Transitions:** deck open (`ScoringComponents.swift:246-258`), submit
(`GenericScoringView.swift:55-69`, `Phase10ScoringView.swift:171-223`), deck
dismiss (`GenericScoringView.swift:30`, `Phase10ScoringView.swift:35-38`),
route to game over (`GenericScoringView.swift:81-85`), Phase 10 alert hand-off
(`Phase10ScoringView.swift:216-229`).

**Invalid combinations the shape allows**

- Phase 10: after "keep playing", the game is over by the engine
  (`ScoreKeeper/Engines/Phase10Engine.swift:23-28`) but not complete, so the
  "ten phases complete" alert comes back after every later round.
- `pendingGameCompleteAlert == true` while `showDeck == false` and no cover is
  dismissing: the alert only shows on the next deck dismiss.
- Each game type ends a game a different way (auto for generic, prompt for
  Phase 10, manual only for What's for Dinner), and each keeps its own copy of
  the same flags.
- `completedPhase` is cleared in four places by hand.

**Why medium:** visible but recoverable; the loop in Phase 10 is the clearest
user-facing symptom.

---

## 8. Navigation router transition queue - Medium

**Where:** `ScoreKeeper/App/ContentView.swift:8-95`

- `:9` `selectedTab`, `:10` `paths` per tab
- `:23` `isPageExiting`
- `:26` `pendingMutations`, `:27` `transitionTask`

**Real states:** idle → exiting (175 ms, mutations queue up) → applying →
idle. Reduce Motion skips the queue.

**Invalid combinations the shape allows**

- Queued mutations read `selectedTab` when they *run*, not when they were
  asked for (`:12-15`). A push queued just before a tab switch lands on the
  new tab's stack.
- If Reduce Motion changes while a transition is queued, a new call runs
  immediately and then the older queued calls run after it (order flips).
- If `transitionTask` were ever cancelled, the `guard` at `:82` returns
  without clearing `isPageExiting` or `transitionTask`, and all later
  navigation would queue forever. Nothing cancels it today.
- Taps during the 175 ms exit still queue more mutations (see the rematch
  double tap in #5).

**Why medium:** central to every screen change; bugs here look like random
wrong screens.

---

## 9. Layout mode (Duo rail, island, size class, accessibility) - Medium

**Where**

- `ScoreKeeper/App/ContentView.swift:256-260` derives `railInset`
  (`trailing >= 60 && leading <= 1`) and `pipCountUsesIsland`
  (`regular || railInset > 0`).
- Each screen re-derives its own mode from usesIsland, railInset, size class,
  Dynamic Type and width, in its own order:
  `ScoringComponents.swift:47-88` (island > accessibility > default),
  `RoundEntryDeckView.swift:76-86` (accessibility > width ≥ 760 > phone),
  `HomeView.swift:91-117`, `:119-140` (width ≥ form width and not
  accessibility; railInset moves the New Game button),
  `AppSurfaces.swift:404-429` (island overlay).

**Real states:** phone portrait, phone with Duo rail, regular width (iPad /
Duo open), accessibility text, plus mixes of these.

**Invalid combinations the shape allows**

- Screens disagree on precedence: the scoring screen picks the island layout
  over accessibility layout, the deck picks accessibility first. One device
  pose can show two different "modes" on two screens.
- The rail is detected from safe-area numbers. Any other device or rotation
  whose insets match the rule is treated as a Duo rail.
- `islandHeight` (`AppSurfaces.swift:407`) starts at a guess (68) until
  measured.

**Why medium:** derived, not stored, so it cannot get stuck, but rotation and
Duo bugs in the git history come from exactly this spread.

---

## 10. Product loading - Low

**Where:** `ScoreKeeper/Services/StoreManager.swift:27-34`, `:134-160`;
`ScoreKeeper/Views/Paywall/PaywallView.swift:120`, `:133-138`.

- `productState` is an enum, but `.loading` means both "first load" and
  "refreshing trial eligibility while already loaded" (`:136-141`). During the
  refresh, buttons switch to "Please wait" and trial text disappears.
- `guard productState != .loading` drops a reload asked for by a route change
  (main → gift) while one is in flight.
- `products` and `trialEligibleProducts` can be non-empty while state is
  `.unavailable` from an earlier run.

---

## 11. Delete confirmations - Low

- `ScoreKeeper/Views/Home/HomeView.swift:15-17` `pendingDeletionID` +
  `showDeleteConfirmation` + `saveError`; transitions at `:167-185`.
- `ScoreKeeper/Views/Setup/PlayerRosterSheet.swift:11-13` same pattern; `:132-150`.

Two fields encode one "confirming delete of X" state. After cancel or a
failed save, `pendingDeletionID` / `pendingDeleteName` stay set while the
dialog is closed. `GameHistoryListView.swift:14` already uses the better shape
(one optional drives the dialog).

---

## 12. Review ask - Low

`ScoreKeeper/Services/ReviewAskManager.swift:9-14`, `:34-67`.

`reviewRequestPending`, `forceReviewAskPending`, `didConsumeForceReviewAsk`,
plus defaults keys `hasLaunchedBefore`, `lastReviewAskDate`,
`didAcceptReviewAsk`. Two flags model the same "test force" state.
`didAcceptReviewAsk` is read (`:48`) but never written, so that branch is
dead. `GameOverView.swift:20` adds its own `didEvaluateReviewAsk`.

---

## 13. Turn timer tool - Low

`ScoreKeeper/Views/Components/ScoringComponents.swift:494-495`
(`pausedTimerSeconds`, `timerEndDate`), transitions `:641-642`, `:670-682`.

States are idle / running / paused / finished. "Finished" is not modelled:
at 0:00 `timerEndDate` is still set, so the button still says "pause";
pressing it stores 0 and then "start" does nothing until reset.

---

## 14. Onboarding and score-deck tutorial - Low

- `ScoreKeeper/App/ContentView.swift:125-126`, `:224-239`:
  `hasCompletedOnboarding`, `didApplyOnboardingReset`, plus launch arguments.
- `ScoreKeeper/App/ContentView.swift:555` `selectedPage: Int` (page enum
  exists at `:967`, but the index is an Int).
- `ScoreKeeper/Views/Scoring/RoundEntryDeckView.swift:33`, `:761-766`
  `showTutorial` read once from UserDefaults.

Simple, but test-argument logic is mixed into the real decision.

---

## 15. Theme mode string - Low

`ScoreKeeper/Theme/ThemeManager.swift:5` `mode: String` with values
"system" / "light" / "dark", switched on in three places. Any other string
falls through to "system". A three-case enum would remove the default
branches.

---

## 16. Startup store open - Low

`ScoreKeeper/App/ScoreKeeperApp.swift:11`, `:40-43`
`ModelContainerResult(container: ModelContainer?, message: String?)`.
"Both nil" and "both set" are representable but never produced. A
`Result`-style enum would make it exact.

---

## 17. Notification sync loop - Low

`ScoreKeeper/Services/NotificationScheduler.swift:75-106` `revision`,
`isSynchronizing`, `latestEntitlement`, `latestDate`. A small hand-rolled
"coalesce and re-run" loop. It looks correct; listed for completeness.

---

## Top 3 worth turning into explicit types

1. **Paywall session** (#1). One enum such as
   `hidden | showing(route, phase: idle | buying | restoring | waitingApproval | failed(msg)) | closing(afterPurchase)`
   owned by `StoreManager`. Disable close while buying, and keep the
   "after purchase" action attached to the purchase, not the screen.
2. **Game status** (#2). Replace `isComplete` + `completedAt` + `winnerID`
   with one stored status (`inProgress | completed(at:, winners: [UUID])`)
   written by one function used by all three end paths. Use it for both Home
   and history filters.
3. **Entry card state** (#3). Move the side fields into the enum cases:
   `recognizing(id)`, `confirming(value, image)`, `manual(text, afterFailure)`,
   plus a deck phase `entering | active | submitting | failed(msg) | exiting`.
   One "reset card" path then replaces the six hand-written resets.
