---
name: paywall-game-allowance
description: Model-check the PipCount Pro paywall, the 50% gift exit offer, and the free-game allowance with TLA+. Use before and after any change to StoreManager (presentPaywall, closePaywall, paywallDidDismiss, purchase, restore, entitlements, recordGameStarted), GameAccessPolicy, MonetizationPreferences, ContentView entry-point handling, or any "start game" / "play again" button, and when a free user gets an extra game, a Pro user sees the paywall, or one tap makes two games.
---

# Paywall and free-game allowance: formal check

Hidden state machines: `StoreManager.paywallRoute` (none, main, gift),
the paywall cover's dismissal and `afterPurchase` continuation, the
`accessPolicy` preference (unset, new user, grandfathered), the Keychain
`gamesStartedCount`, `exitOfferSeen`, the Pro entitlement (which can arrive
or lapse at any time), and each start button's `isStartingGame` lock plus
`NavigationRouter`'s 175 ms transition. The model checks every order of
these.

## The rules

| Rule | Plain words | Harm if it breaks |
|---|---|---|
| `NoGameWithoutAllowance` | Nobody without Pro starts a game after the free games run out. | Lost revenue; the paywall can be skipped. |
| `NoPaywallForPro` | A Pro user never sees the paywall. | A paying user is asked to pay again. |
| `GiftOfferedOnce` | Closing the paywall offers the 50% gift at most once per device. | The "one-time" offer repeats and loses trust. |
| `OneGamePerStart` | One tap on a start screen makes one game. | Duplicate games, and two free games used for one. |

## Run it

From the repo root:

```sh
verification/tlc.sh verification/paywall-game-allowance            # every rule, findings included
verification/tlc.sh verification/paywall-game-allowance holds.cfg  # only rules that hold today
verification/drift.sh verification/paywall-game-allowance          # covered files changed since last sync?
```

Needs `mise`; the first run downloads pinned TLC and Java. Under a second.
`holds.cfg` must pass. The full config passes too: no open findings.


Read every TLC result, and draw the flow, with the pstack `/statechart`
skill. The chart scope (a grandfathered free user with two free games, Reduce
Motion off) is `verification/paywall-game-allowance/chart/`
(`PaywallChart.tla`, `view.mjs`). `chart/PaywallGameAllowance.tla` is a copy
of the main model; copy the main model over it before you draw.

## Fixed finding (2026-11-10)

`OneGamePerStart` used to break: a second tap on "play again" inside the
175 ms navigation window made two games. Fix: `GameOverView.playAgain` has an
`isStartingGame` lock like the setup screens (PC17-004), released only when
creation fails. Proof the rule can fail: remove `~locked` from
`YouTapPlayAgain`. No UI test covers it: XCUITest's `doubleTap()` lands after
the 175 ms window, so such a test passes with and without the lock.

## Coverage

| Model action | Swift code |
|---|---|
| `TheAppPrepares` | `StoreManager.prepareForLaunch` + `MonetizationPreferences.establishAccessPolicy` |
| `YouTapStartGame` | `PlayerSetupView.startGame`, `GameConfigView.startConfiguredGame` (with `isStartingGame`) |
| `YouTapPlayAgain` | `GameOverView.playAgain` |
| `CreateGame`, `moving`, `TheNavigationEnds` | `createSession` + `recordGameStarted` + `router.push`; `NavigationRouter.transition` (instant when Reduce Motion is on) |
| `AskToPay` | `presentPaywall(afterPurchase:)` when `canStartNewGame` is false |
| `YouCloseThePaywall` | `closePaywall()` with `claimExitOffer()` |
| `YouOpenTheGiftOffer`, `ANotificationTakesYouHome` | `ContentView.handleEntryPoint` (.gift, .home), `AppEntryPoint` |
| `YouBuyPro`, `ProArrivesInTheBackground`, `ProLapses` | `purchase`, `restore`, `Transaction.updates`, expiration task → `applyEntitlementSnapshot` |
| `ThePaywallCloses` | cover `onDismiss` → `paywallDidDismiss()` runs `afterPurchase` only when Pro |
| `Grandfathered`, `Remaining`, `CanStart` | `StoreManager.isGrandfathered`, `GameAccessPolicy` |

Covered files and blob hashes: `verification/paywall-game-allowance/coverage.txt`.
Last confirmed: 2026-11-10 (after the fixes) at commit `25e66d07` plus the uncommitted working
tree of branch `test-audit-fixes-20261105`.

## Scope and bounds

- `Limit = 2` stands for 25 free games; games started up to `Limit + 2`.
- StoreKit itself, product loading, trial eligibility, receipts, and
  notification scheduling are out of scope. A purchase or restore is one
  step that either makes the user Pro or changes nothing.
- The Home and History "new game" buttons only navigate; they are not modeled.
- The launch-argument test seams (`-in-memory-store`, `-grandfathered`, …) are not modeled.

## When the code changes

1. Run `drift.sh`; map each changed file to the table above.
2. Change the model to match the code, one Swift state change per action.
3. Run `holds.cfg`. Replay any new counterexample on the real code before
   you call it a bug or a model mistake. Never weaken a rule to make it pass.
4. When the model again describes the code, rewrite `coverage.txt`
   (`git hash-object <path>`) and update "Last confirmed". Only after step 3.
5. A new finding goes in the full config only, until the code is fixed.

Proof the check can fail: skipping the `canStartNewGame` check in
`YouTapStartGame` breaks `NoGameWithoutAllowance`; not clearing the route on
purchase breaks `NoPaywallForPro`; dropping `exitOfferSeen` from
`closePaywall` breaks `GiftOfferedOnce`.

For bringing the model back in line after unchecked changes, use
`/maintain-formal-verification-skill`.
