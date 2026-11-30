# PipCount portrait light redesign plan (Doop)

Date: 2026-11-11
Canvas: https://doop.design/c/1mitlnGOiK
Scope: **Light Portrait frames only** (402 × 874). Do not change Dark or Landscape frames, or the `· rebuild` frames.
Implementer: GPT 6.1 Terra (high effort, fast tier) through Codex, using the Doop MCP and Computer Use.
Doop agent name: `GPT 6.1 Terra`.

## Goal

Get the portrait light screens ready to drive the App Store build:

1. Bold Bauhaus throughout. Keep the current system: paper `#F6F5F0`, ink `#141414`, red `#E1251B`, blue `#1F44B5`, yellow `#F7C400`, Archivo 400–900, lowercase copy, 4px ink gutters, quarter-circle corners, player identity = colour + shape (priya yellow triangle, maya red circle, theo blue square, sam black arch).
2. Four game formats: **What's for Dinner**, **Phase 10**, **Catan**, and a generic **Scoreboard**. Remove "rummy" everywhere in the Light Portrait frames (use Scoreboard for the generic game).
3. Friends scoreboard is a **card view**, not a ledger list.
4. A space to **draw** a score to enter it.
5. **Animations** that show who changed position and who leads.
6. The mascot **Pip** (red die with arms and legs, from the Game Over frame) on **every** Light Portrait screen.
7. Every implicit state machine is **explicit and visible on the same page** as the designs, built from editable, movable layers.

## Rules for the implementer

- Read `get_guide("doop-instructions")` first. Narrate with `set_status`. Screenshot every frame you create or change with `get_frame_screenshot` and fix what looks wrong.
- Keep the existing frame idiom: Tailwind classes plus `data-node-id` / `data-node-label` on every element. Every new element gets a descriptive `data-node-label` (this is how layers show up named in the editor). Keep all existing `data-doop-*` and `data-node-*` attributes.
- Edit frames in place (`edit_frame_html`, or `set_frame_html` / `append_frame_html` for heavy reworks). Never delete and recreate an existing frame.
- Every design element must be a real DOM layer. No flattened screenshots, no `data:` images, no single SVG holding a whole screen or a whole diagram.
- No emoji or Unicode symbols as icons. Use inline SVG.
- Motion: follow `docs/pipcount-bauhaus-motion-system.md` tokens. Rows and cards stay still while a round is being entered. Movement happens only after a round is saved.
- 44pt minimum touch targets. Do not use colour alone for meaning (rank changes also carry an arrow and a number).

## Part A — Pip, the mascot

Create a Doop component **`Pip`** from the die SVG in `Game Over Light Portrait` (`Roll Winner Die 6 2 3`).

Props:

- `pose` (enum): `wave`, `point`, `peek`, `think`, `shrug`, `cheer`, `sleep`, `timer`, `roll`, `key`.
- `size` (enum): `s` (40px), `m` (72px), `l` (140px).

Each pose changes only arms, legs, eyes/pips and one small prop (stopwatch for `timer`, key for `key`, "z" marks drawn as SVG paths for `sleep`). Keep the die body identical so Pip reads as one character. Describe the component so later agents know when to use each pose. Set `code` to `ScoreKeeper/Views/Components/PipMascot.swift` / `PipMascot` (to be built).

Placement: one `<doop-use component="Pip">` per screen, tied to that screen's job, never covering scores or controls.

| Frame | Pose | Size | Where |
|---|---|---|---|
| Welcome | wave | l | hero field |
| Free Trial | key | m | beside the price |
| Home | point | m | pointing at "resume game" |
| Home Empty | sleep | l | empty field above "start a game" |
| Timer Running | timer | m | beside the countdown |
| Picker | peek | m | over the top edge of the first game card |
| Add Players | wave | s | beside the "add name" row |
| Scoring (card view) | peek | s | in the round header |
| Draw Score (new) | think | s | on the top edge of the draw sheet |
| Type It | point | s | at the number field |
| Could Not Read | shrug | m | in the error field |
| Trial Ended | key | m | in the paywall sheet |
| Game Over | cheer | l | replace the static die |
| History | roll | s | heading |
| Stats | roll | s | heading |
| Rank Shift (new) | cheer | s | rides on the new leader card |

## Part B — Game set

- **Picker Light Portrait** (`4Gg4oMlaz-`): four game cards, each with its own Bauhaus geometry and one-line rule:
  - Scoreboard — blue — "any game, round by round".
  - What's for Dinner — red — "lowest hand wins the night".
  - Phase 10 — yellow — "ten phases, fewest points".
  - Catan — ink/black with yellow — "first to 10 victory points".
  Fit all four plus Pip without scrolling (cards about 150px tall).
- Replace every "rummy" in Light Portrait frames: Home resume card becomes "scoreboard · round 5 of 8", Game Over metadata "scoreboard · final", recent games keep Phase 10 and Catan and add What's for Dinner.

## Part C — Friends scoreboard card view

Rework **Scoring Round 5 Light Portrait** (`Hzd1j13CrW`) into the card view and rename it `Scoring · Scoreboard Card View Light Portrait`.

- Create a component **`Player Score Card`** with props: `name`, `total`, `round` (this round's entry or "—"), `rank`, `shape` (triangle | circle | square | arch), `tone` (yellow | red | blue | ink), `state` (enum: `waiting`, `writing`, `entered`, `leader`, `moved-up`, `moved-down`, `tied`), `delta` (rank change text, e.g. "2"). Variants are CSS keyed on `data-state`.
- Layout: the leader card full width at the top (yellow, "leads" tab, big total), other players in a 2-column grid below. Must work for 2–8 players; show 4 here.
- Tap a card to write that player's score (opens Draw Score). The card being written shows `writing`.
- Bottom shelf keeps undo + "save round 5".

Add three game-specific card-view frames (new, Light Portrait, same component):

- `Scoring · What's for Dinner Light Portrait`: lowest wins; "caller" marker on the player who called; cards show hand value this round.
- `Scoring · Phase 10 Light Portrait`: each card shows a 10-peg phase strip (filled pegs = completed phases) and leftover points; lowest points breaks ties.
- `Scoring · Catan Light Portrait`: cards show victory points out of 10 as a 10-pip bar, with chips for settlements (1), cities (2), longest road (2), largest army (2), VP cards (1). Longest road and largest army are each held by at most one player; show who holds them. First to 10 wins.

## Part D — Draw to enter

New frame `Draw Score Light Portrait` (402 × 874): the scoring card view dimmed behind a bottom sheet (about 62% height).

- Sheet header: player shape, name, current total, "1 of 4" progress dots.
- A large ruled pad with a handwritten "27" in ink (SVG strokes, round caps).
- Recognition chip: "27?" with confirm (primary blue) and redraw.
- Controls: minus toggle, clear, "type it" fallback.
- Next action: "next: maya" (moves to the next player's card).
- Pip `think` peeking over the sheet's top edge.

Keep `Type It` and `Could Not Read` as the fallback and failure states, restyled to match the sheet.

## Part E — Rank and leader animation

New frame `Round Saved · Rank Shift Light Portrait` (402 × 874), with real CSS keyframes that loop in the Doop render, plus a storyboard frame `Rank Shift Storyboard` (1280 × 874) showing four keyframes side by side with timing labels.

Scenario: after round 5, maya (142 → 171) passes priya (155 → 166) and takes the lead; theo drops from 3rd to 4th; sam climbs from 4th to 3rd.

Sequence after "save round" (Reduce Motion off):

| Time | What happens |
|---|---|
| 0 ms | Round committed. Light haptic. Deck closes natively. |
| 0–180 ms | Round chips ("+29") appear beside each total, never on top of it. |
| 180–420 ms | Totals change with a numeric text transition. |
| 420–760 ms | Cards move to their new rank positions (FLIP, spring response 0.34, damping 0.86). Cards that climbed show a blue "up 2" badge with an up arrow; cards that dropped show a muted "down 1" badge. |
| 760–1000 ms | The yellow leader field and "leads" tab move from the old leader to the new leader. Pip hops once on the new leader card. Success haptic only when the leader changes. |
| 1000–2600 ms | Badges stay, then fade (160 ms). |

Reduce Motion: no movement. 160 ms crossfade to the new order; badges stay 2 s. Ties for first: both cards get a "tied" tab, no leader move. If the user taps a card while it plays, jump to the settled state at once.

## Part F — State machines on the sheet

Put every machine below on the **same page** as the designs, to the left of the Light Portrait column, aligned with the screen rows they belong to, plus one `State Machines · Index` frame at the top that lists them all with their risk.

Diagram rules (each machine is its own frame, sized to fit, about 1200 × 874):

- Each state is its own absolutely positioned layer named `State · <name>`. Initial state = circle, normal = hard rectangle, terminal = double ink border.
- Colour by role: blue = waiting on the user, yellow = success or leader, red = error or destructive, paper/ink = neutral.
- Each transition is its own SVG layer named `Edge · <from> → <to>` with its event/guard label as a separate text layer.
- A side panel per machine: **where it lives in code** (file:line from `docs/implicit-state-machines.md`), **design frames** it drives (by frame name), and **invalid combinations the current code allows**, marked in red.
- Node labels use the proposed explicit enum case names (e.g. `confirming(value, image)`).
- No scripts, no single flattened SVG for the whole diagram. A human must be able to click and drag any state or edge in the Doop editor.

The audit doc is from 2026-11-02; some fixes landed since. For #1, #2, #3 and #4, the TLA+ models in `verification/paywall-game-allowance/`, `verification/game-session-lifecycle/` and `verification/round-entry-deck/` are newer: use their state names (for example the deck's `unreadable` state) and check line numbers against the current code before writing them on the canvas. Mark an invalid combination "fixed" if the current code no longer allows it.

Machines (source: `docs/implicit-state-machines.md`, plus the new design-driven ones marked NEW):

1. Paywall session — `hidden | showing(route, idle | buying | restoring | waitingApproval | failed) | closing(afterPurchase)`.
2. Game lifecycle — `setUp → inProgress → canEnd → completed(at, winners)`; manual end, Phase 10 end, auto-end.
3. Round entry deck — deck phase `entering | active | submitting | failed(msg) | exiting`.
4. Score card recognition (NEW split from #3) — `drawing → capturing → recognizing(id) → confirming(value, image) | noInk | manual(text, afterFailure) → accepted`.
5. Monetization funnel — `fresh → policyDecided → paywallSeen → dismissed → giftOffered → giftClosed → notificationsAsked → converted (→ lapsed)`.
6. Start-game lock and rematch — `idle → checkingAllowance → paywall → creating → navigating → idle`.
7. Root presentation — `launching → onboarding → paywall → app`, with `deepLinkWaiting`, `manageSheetWaiting`, `manageSheetShown`.
8. Scoring round and end-game flow — `scoreboard → deckOpen → roundSaved → canEndPrompt → ended → gameOver | saveFailed`.
9. Leaderboard reveal (NEW) — `stable → committing → deltasShown → totalsRolling → reordering → leaderHandoff → settled`, plus `reduceMotionCrossfade` and `skipToSettled` on tap.
10. Leader status (NEW) — `noLeader | leader(p) | tiedForFirst([p])`, transitions on each committed round, respecting highest/lowest win.
11. Pip mascot pose (NEW) — poses driven by app events (empty → sleep, recognizing → think, could not read → shrug, leader change → cheer, game over → cheer, timer running → timer).
12. Catan special cards (NEW) — longest road and largest army: `unclaimed → held(p) → held(q)`; win at 10 VP.
13. Phase 10 progress (NEW) — per player `phase(n) → phase(n+1)`, game `inProgress → tenComplete → completed`, fixing the "alert repeats after keep playing" loop.
14. What's for Dinner caller (NEW) — `noCaller → caller(p) → revealed → nextRound`.
15. Scoreboard win condition (NEW) — `highestWins | lowestWins`, optional target, `targetReached`.
16. Navigation router queue — `idle → exiting(175 ms) → applying → idle`, Reduce Motion bypass.
17. Layout mode — `phonePortrait | duoRail | regularWidth | accessibilityText`, single precedence.
18. Product loading — `loading | refreshing | loaded | unavailable`.
19. Delete confirmation — `idle → confirming(id) → deleting → idle | failed`.
20. Review ask — `notEligible → eligible → asked`.
21. Turn timer — `idle → running → paused → finished`.
22. Dice tool (NEW) — `idle → rolling → result(faces)`.
23. Onboarding and deck tutorial — page enum, `notShown → showing → done`.
24. Theme mode — `system | light | dark`.
25. Startup store open — `opening → ready(container) | failed(message)`.
26. Notification sync — `idle → syncing → rerunPending → idle`.

## Part G — Verification (Computer Use)

1. Open https://doop.design/c/1mitlnGOiK in the browser with Computer Use.
2. Confirm every Light Portrait frame shows Pip and no "rummy".
3. On one state-machine frame, open the editor, select a `State ·` layer and drag it; confirm it moves, then undo. Do the same for one layer in a design frame.
4. Watch the Rank Shift frame play and confirm cards move, badges show, and the leader field moves.
5. Save screenshots and a short `report.md` to `.doop-portrait-light-evidence-20261111/` in the PipCount repo: one PNG per changed or new frame (use `export_frame`), the drag check, and a frame-ID table.

## Out of scope here

- Swift code. Catan has no engine yet (`ScoreKeeper/Engines/` has Generic, Phase 10 and What's for Dinner). Building it, the card view, the rank animation and the `PipMascot` view are follow-ups after these designs are approved.
- Dark and landscape frames.
