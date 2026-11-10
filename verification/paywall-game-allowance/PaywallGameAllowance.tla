---- MODULE PaywallGameAllowance ----
\* Model of the Pro paywall and the free-game allowance.
\* Code: Services/StoreManager.swift (presentPaywall, closePaywall,
\* paywallDidDismiss, dismissPaywallForNavigation, purchase, restore,
\* applyEntitlementSnapshot, prepareForLaunch, recordGameStarted),
\* Services/ProEntitlement.swift (GameAccessPolicy), Services/MonetizationPreferences.swift
\* (establishAccessPolicy, claimExitOffer), App/ContentView.swift (cover,
\* handleEntryPoint), and the two start buttons:
\* PlayerSetupView.startGame / GameConfigView.startConfiguredGame (locked by
\* isStartingGame) and GameOverView.playAgain (no lock).
EXTENDS Naturals

Limit == 2   \* stands for GameAccessPolicy.freeGameLimit (25)

VARIABLES
  pro,          \* entitlement.isPro
  policy,       \* preferences .accessPolicy: 0 unset, 1 new user, 2 grandfathered
  started,      \* gamesStartedCount (Keychain, never goes down)
  prepared,     \* hasPreparedLaunch
  route,        \* paywallRoute: "none", "main", "gift"
  cover,        \* the paywall fullScreenCover is on screen
  exitSeen,     \* preferences .exitOfferSeen
  autoGift,     \* times closing the main paywall turned into the gift offer
  after,        \* afterPurchase continuation: "none" or the screen that will start a game
  screen,       \* "setup" (start game) or "gameOver" (play again) or "scoring"
  locked,       \* isStartingGame on the start screen (setup or game over)
  moving,       \* a NavigationRouter transition is in flight (175 ms, Reduce Motion off)
  madeHere,     \* games created since this start screen appeared
  freeMade,     \* games created while not Pro and without free games left
  reduceMotion  \* accessibilityReduceMotion: router transitions run at once

vars == <<pro, policy, started, prepared, route, cover, exitSeen, autoGift, after,
          screen, locked, moving, madeHere, freeMade, reduceMotion>>

Grandfathered == policy = 2 \/ (policy = 0 /\ started > 0)
Remaining == IF Grandfathered THEN (IF started >= Limit THEN 0 ELSE Limit - started) ELSE 0
CanStart == pro \/ Remaining > 0

TypeOK ==
  /\ pro \in BOOLEAN /\ policy \in 0..2 /\ started \in Nat /\ prepared \in BOOLEAN
  /\ route \in {"none", "main", "gift"} /\ cover \in BOOLEAN /\ exitSeen \in BOOLEAN
  /\ autoGift \in Nat /\ after \in {"none", "setup", "gameOver"}
  /\ screen \in {"setup", "gameOver", "scoring"} /\ locked \in BOOLEAN /\ moving \in BOOLEAN
  /\ madeHere \in Nat /\ freeMade \in Nat /\ reduceMotion \in BOOLEAN

Init ==
  /\ pro \in BOOLEAN
  /\ policy \in 0..2
  /\ started \in {0, 1, Limit}
  /\ prepared = FALSE
  /\ route = "none" /\ cover = FALSE /\ exitSeen = FALSE /\ autoGift = 0 /\ after = "none"
  /\ screen \in {"setup", "gameOver"}
  /\ locked = FALSE /\ moving = FALSE /\ madeHere = 0 /\ freeMade = 0
  /\ reduceMotion \in BOOLEAN

\* The screen takes taps: no paywall cover, not mid-way through the
\* setup lock. (TabView.allowsHitTesting(paywallRoute == nil).)
Tappable == prepared /\ route = "none" /\ ~cover /\ screen # "scoring"

\* createSession + storeManager.recordGameStarted + router.push(.scoring).
\* The push is deferred 175 ms (NavigationRouter.transition), so the start
\* screen stays on screen and keeps taking taps until NavigationEnds.
CreateGame ==
  /\ started' = started + 1
  /\ policy' = IF policy = 0 THEN (IF started > 0 THEN 2 ELSE 1) ELSE policy
  /\ madeHere' = madeHere + 1
  /\ freeMade' = IF CanStart THEN freeMade ELSE freeMade + 1
  /\ IF reduceMotion
       THEN moving' = FALSE /\ screen' = "scoring"
       ELSE moving' = TRUE /\ UNCHANGED screen

\* presentPaywall(afterPurchase:) from a start button when canStartNewGame is false.
AskToPay(s) ==
  /\ route' = "main" /\ cover' = TRUE /\ after' = s
  /\ UNCHANGED <<started, policy, madeHere, freeMade, moving, locked, screen>>

\* ---- launch ----

TheAppPrepares ==   \* prepareForLaunch(hasSavedGames:)
  /\ ~prepared
  /\ \E hasSaved \in BOOLEAN :
       LET p == IF policy # 0 THEN policy ELSE IF started > 0 \/ hasSaved THEN 2 ELSE 1
           gf == p = 2
       IN /\ policy' = p
          /\ IF ~pro /\ ~gf
               THEN route' = "main" /\ cover' = TRUE
               ELSE UNCHANGED <<route, cover>>
  /\ prepared' = TRUE
  /\ UNCHANGED <<pro, started, exitSeen, autoGift, after, screen, locked, moving, madeHere, freeMade, reduceMotion>>

\* ---- start buttons ----

YouTapStartGame ==      \* PlayerSetupView.startGame / GameConfigView.startConfiguredGame
  /\ Tappable /\ screen = "setup" /\ ~locked
  /\ IF CanStart
       THEN CreateGame /\ locked' = TRUE /\ UNCHANGED <<route, cover, after>>
       ELSE AskToPay("setup")
  /\ UNCHANGED <<pro, prepared, exitSeen, autoGift, reduceMotion>>

YouTapPlayAgain ==      \* GameOverView.playAgain (isStartingGame lock)
  /\ Tappable /\ screen = "gameOver" /\ ~locked
  /\ IF CanStart
       THEN CreateGame /\ locked' = TRUE /\ UNCHANGED <<route, cover, after>>
       ELSE AskToPay("gameOver")
  /\ UNCHANGED <<pro, prepared, exitSeen, autoGift, reduceMotion>>

TheNavigationEnds ==
  /\ moving
  /\ moving' = FALSE /\ screen' = "scoring" /\ locked' = FALSE
  /\ UNCHANGED <<pro, policy, started, prepared, route, cover, exitSeen, autoGift, after, madeHere, freeMade, reduceMotion>>

YouFinishAndComeBack == \* later: the user is on a start screen again
  /\ screen = "scoring" /\ route = "none" /\ ~cover
  /\ \E s \in {"setup", "gameOver"} : screen' = s
  /\ madeHere' = 0
  /\ UNCHANGED <<pro, policy, started, prepared, route, cover, exitSeen, autoGift, after, locked, moving, freeMade, reduceMotion>>

\* ---- paywall ----

YouCloseThePaywall ==   \* closePaywall(): main -> gift once, else close
  /\ route # "none"
  /\ IF route = "main" /\ ~pro /\ ~exitSeen
       THEN route' = "gift" /\ exitSeen' = TRUE /\ autoGift' = autoGift + 1
       ELSE route' = "none" /\ UNCHANGED <<exitSeen, autoGift>>
  /\ UNCHANGED <<pro, policy, started, prepared, cover, after, screen, locked, moving, madeHere, freeMade, reduceMotion>>

YouOpenTheGiftOffer ==  \* quick action or notification -> handleEntryPoint -> presentPaywall(.gift)
  /\ prepared /\ ~pro
  /\ route' = "gift" /\ cover' = TRUE /\ exitSeen' = TRUE /\ after' = "none"
  /\ UNCHANGED <<pro, policy, started, prepared, autoGift, screen, locked, moving, madeHere, freeMade, reduceMotion>>

ANotificationTakesYouHome == \* handleEntryPoint(.home): dismissPaywallForNavigation
  /\ prepared /\ route # "none"
  /\ route' = "none" /\ after' = "none"
  /\ UNCHANGED <<pro, policy, started, prepared, cover, exitSeen, autoGift, screen, locked, moving, madeHere, freeMade, reduceMotion>>

YouBuyPro ==            \* purchase(_:) or restore() succeeds: refreshEntitlements -> route = nil
  /\ route # "none"
  /\ pro' = TRUE /\ route' = "none"
  /\ UNCHANGED <<policy, started, prepared, cover, exitSeen, autoGift, after, screen, locked, moving, madeHere, freeMade, reduceMotion>>

ProArrivesInTheBackground == \* Transaction.updates (Ask to Buy, Family Sharing)
  /\ ~pro
  /\ pro' = TRUE /\ route' = "none"
  /\ UNCHANGED <<policy, started, prepared, cover, exitSeen, autoGift, after, screen, locked, moving, madeHere, freeMade, reduceMotion>>

ProLapses ==            \* the expiration task refreshes a lapsed subscription
  /\ pro
  /\ pro' = FALSE
  /\ UNCHANGED <<policy, started, prepared, route, cover, exitSeen, autoGift, after, screen, locked, moving, madeHere, freeMade, reduceMotion>>

\* The cover finishes dismissing: paywallDidDismiss runs afterPurchase only if Pro.
ThePaywallCloses ==
  /\ cover /\ route = "none"
  /\ cover' = FALSE /\ after' = "none"
  /\ IF pro /\ after # "none" /\ after = screen /\ ~locked
       THEN CreateGame /\ locked' = TRUE
       ELSE UNCHANGED <<started, policy, madeHere, freeMade, moving, locked, screen>>
  /\ UNCHANGED <<pro, prepared, route, exitSeen, autoGift, reduceMotion>>

Done == FALSE

Next ==
  \/ TheAppPrepares \/ YouTapStartGame \/ YouTapPlayAgain \/ TheNavigationEnds
  \/ YouFinishAndComeBack \/ YouCloseThePaywall \/ YouOpenTheGiftOffer
  \/ ANotificationTakesYouHome \/ YouBuyPro \/ ProArrivesInTheBackground
  \/ ProLapses \/ ThePaywallCloses

Spec == Init /\ [][Next]_vars

Bound == started <= Limit + 2

\* ---- rules ----

\* Nobody without Pro starts a game after the free games run out.
NoGameWithoutAllowance == freeMade = 0

\* A Pro user never sees the paywall.
NoPaywallForPro == pro => route = "none"

\* Closing the paywall offers the 50% gift at most once per device.
GiftOfferedOnce == autoGift <= 1

\* One tap on a start screen makes one game.
OneGamePerStart == madeHere <= 1

====
