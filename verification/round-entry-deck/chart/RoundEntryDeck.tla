---- MODULE RoundEntryDeck ----
\* Model of the handwriting score deck: RoundEntryDeckView
\* (ScoreKeeper/Views/Scoring/RoundEntryDeckView.swift) plus the parent that
\* presents it (GenericScoringView inline; WhatsForDinner/Phase10 as a cover).
\* Each action names the Swift function it stands for.
EXTENDS Integers, FiniteSets

Players == {"ann", "bo"}           \* session.players (minimum is 2)
Order   == <<"ann", "bo">>          \* playersInSeatOrder, for firstIndex(where:)
Idx     == 1..2
MaxReq  == 4                        \* bound on recognitionRequestID (CONSTRAINT)

States == {"drawing", "recognizing", "confirming", "manual", "noInk", "unreadable"}

VARIABLES
  inline,       \* RoundEntryDeckView.inline (true only for the scoreboard game)
  reduceMotion, \* accessibilityReduceMotion
  idx,          \* currentIndex
  scores,       \* scores[player]: "none", "typed", or the player whose ink was read
  entry,        \* entryState case
  active,       \* requestID carried by .recognizing(requestID:)
  owner,        \* whose ink produced the value shown in .confirming
  req,          \* recognitionRequestID
  capture,      \* captureTrigger fired, captureEvent not yet handled (0 = none)
  inflight,     \* ScoreRecognizer.recognize tasks still running
  exiting,      \* isExiting
  saveAlert,    \* submissionErrorMessage != nil
  saves,        \* rounds this deck instance has saved through onSubmit
  open          \* the deck is still on screen (cover shown / inline deck not rebuilt)

vars == <<inline, reduceMotion, idx, scores, entry, active, owner, req, capture,
          inflight, exiting, saveAlert, saves, open>>

Cur == Order[idx]
AllScored == \A p \in Players : scores[p] # "none"
CanRecognize == entry \in {"drawing", "noInk", "unreadable"}
Live == open /\ ~saveAlert

TypeOK ==
  /\ inline \in BOOLEAN /\ reduceMotion \in BOOLEAN
  /\ idx \in Idx
  /\ scores \in [Players -> Players \cup {"none", "typed"}]
  /\ entry \in States
  /\ req \in Nat /\ active \in Nat /\ capture \in Nat
  /\ owner \in Players \cup {"none"}
  /\ inflight \subseteq [r : Nat, p : Players, i : Idx]
  /\ exiting \in BOOLEAN /\ saveAlert \in BOOLEAN /\ open \in BOOLEAN
  /\ saves \in Nat

Init ==
  /\ inline \in BOOLEAN
  /\ reduceMotion \in BOOLEAN
  /\ idx = 1
  /\ scores = [p \in Players |-> "none"]
  /\ entry = "drawing" /\ active = 0 /\ owner = "none"
  /\ req = 0 /\ capture = 0 /\ inflight = {}
  /\ exiting = FALSE /\ saveAlert = FALSE /\ saves = 0 /\ open = TRUE

\* invalidateRecognition(): bump the id; a recognizing card drops back to drawing.
Invalidated(e) == IF e = "recognizing" THEN "drawing" ELSE e

\* switchPlayer(to:) body, used by several actions.
SwitchEffect(i) ==
  /\ idx' = i /\ entry' = "drawing" /\ owner' = "none"

\* onSubmit succeeded: submitRetainingDraftOnFailure -> invalidateRecognition ->
\* performExit {}. performExit sets isExiting with either motion setting.
\* The inline deck is rebuilt at once (entryRevision += 1 inside onSubmit);
\* a cover deck stays on screen until SwiftUI finishes dismissing it.
SaveSucceeds ==
  /\ saves' = saves + 1
  /\ exiting' = TRUE
  /\ open' = ~inline
  /\ saveAlert' = FALSE

SaveFails ==
  /\ saveAlert' = TRUE
  /\ UNCHANGED <<saves, exiting, open>>

\* ---- actions ----

\* recognizeCurrent(): the "read" button, or the footer button when the
\* current player has no score yet.
YouAskToReadTheScore ==
  /\ Live /\ ~exiting /\ CanRecognize
  /\ req' = req + 1 /\ active' = req + 1 /\ capture' = req + 1
  /\ entry' = "recognizing" /\ owner' = "none"
  /\ UNCHANGED <<inline, reduceMotion, idx, scores, inflight, exiting, saveAlert, saves, open>>

\* handleCaptureEvent(_:): the canvas reports its snapshot.
TheCanvasIsCaptured ==
  /\ open /\ capture # 0
  /\ capture' = 0
  /\ IF ~exiting /\ entry = "recognizing" /\ active = capture /\ capture = req
       THEN \/ /\ entry' = "noInk"                          \* capturedImage == nil
               /\ UNCHANGED inflight
            \/ /\ inflight' = inflight \cup {[r |-> capture, p |-> Cur, i |-> idx]}
               /\ UNCHANGED entry
       ELSE UNCHANGED <<entry, inflight>>
  /\ UNCHANGED <<inline, reduceMotion, idx, scores, active, owner, req, exiting, saveAlert, saves, open>>

\* The Task inside handleCaptureEvent: ScoreRecognizer.recognize returns and
\* the result lands only if every guard still matches.
ResultGuard(t) ==
  /\ ~exiting
  /\ t.r = req          \* requestID == recognitionRequestID
  /\ t.p = Cur          \* targetPlayerID == player.id
  /\ t.i = idx          \* targetIndex == currentIndex
  /\ entry = "recognizing" /\ active = t.r

TheReaderAnswers ==
  /\ open
  /\ \E t \in inflight :
       /\ inflight' = inflight \ {t}
       /\ IF ResultGuard(t)
            THEN \/ entry' = "confirming" /\ owner' = t.p   \* .success
                 \/ entry' = "noInk" /\ owner' = "none"     \* .noInk
                 \/ entry' = "unreadable" /\ owner' = "none" \* .unreadable/.error
            ELSE UNCHANGED <<entry, owner>>
  /\ UNCHANGED <<inline, reduceMotion, idx, scores, active, req, capture, exiting, saveAlert, saves, open>>

\* accept(_:) from .confirming or .manual. Moves to the next player without a
\* score, or (cover deck only) saves the round at once.
AcceptEffect(value) ==
  LET s == [scores EXCEPT ![Cur] = value]
      next == {i \in Idx : s[Order[i]] = "none"}
  IN /\ scores' = s
     /\ req' = req + 1
     /\ IF next # {}
          \* Cover decks pick the first unscored seat; the scoreboard sheet
          \* picks the next unscored player in standings order. Any unscored
          \* player covers both.
          THEN /\ \E i \in next : SwitchEffect(i)
               /\ UNCHANGED <<exiting, saveAlert, saves, open>>
          ELSE /\ entry' = "drawing" /\ owner' = "none" /\ UNCHANGED idx
               /\ IF inline
                    THEN UNCHANGED <<exiting, saveAlert, saves, open>>
                    ELSE SaveSucceeds \/ SaveFails

YouConfirmTheReading ==
  /\ Live /\ ~exiting /\ entry = "confirming"
  /\ AcceptEffect(owner)
  /\ UNCHANGED <<inline, reduceMotion, active, capture, inflight>>

YouTypeItInstead ==   \* showManualEntry()
  /\ Live /\ ~exiting /\ CanRecognize
  /\ req' = req + 1 /\ entry' = "manual" /\ owner' = "none"
  /\ UNCHANGED <<inline, reduceMotion, idx, scores, active, capture, inflight, exiting, saveAlert, saves, open>>

YouConfirmTheTypedScore ==
  /\ Live /\ ~exiting /\ entry = "manual"
  /\ AcceptEffect("typed")
  /\ UNCHANGED <<inline, reduceMotion, active, capture, inflight>>

YouRedraw ==          \* redraw()
  /\ Live /\ ~exiting /\ entry \in {"confirming", "manual"}
  /\ req' = req + 1 /\ entry' = "drawing" /\ owner' = "none"
  /\ UNCHANGED <<inline, reduceMotion, idx, scores, active, capture, inflight, exiting, saveAlert, saves, open>>

YouClearTheScore ==   \* clear(for:), only while canClear
  /\ Live /\ ~exiting /\ entry # "recognizing"
  /\ req' = req + 1 /\ entry' = "drawing" /\ owner' = "none"
  /\ scores' = [scores EXCEPT ![Cur] = "none"]
  /\ UNCHANGED <<inline, reduceMotion, idx, active, capture, inflight, exiting, saveAlert, saves, open>>

\* Scoreboard sheet closes (swipe down or "done"): closeSheet() calls
\* redraw() when a reading or ink is left. The sheet cannot close while
\* recognizing (interactiveDismissDisabled). Confirmed scores stay.
YouCloseTheSheet ==
  /\ Live /\ ~exiting /\ inline /\ entry # "recognizing"
  /\ req' = req + 1 /\ entry' = "drawing" /\ owner' = "none"
  /\ UNCHANGED <<inline, reduceMotion, idx, scores, active, capture, inflight, exiting, saveAlert, saves, open>>

YouPickAnotherPlayer == \* switchPlayer(to:), only while canSwitchPlayer
  /\ Live /\ ~exiting /\ entry # "recognizing"
  /\ \E i \in Idx \ {idx} : SwitchEffect(i)
  /\ req' = req + 1
  /\ UNCHANGED <<inline, reduceMotion, scores, active, capture, inflight, exiting, saveAlert, saves, open>>

\* Footer "save round N" with every score in: submitRetainingDraftOnFailure().
\* Disabled while recognizing, exiting, or in manual entry.
YouTapSaveRound ==
  /\ Live /\ ~exiting /\ entry \notin {"recognizing", "manual"}
  /\ AllScored
  /\ req' = req + 1
  /\ SaveSucceeds \/ SaveFails
  /\ UNCHANGED <<inline, reduceMotion, idx, scores, entry, active, owner, capture, inflight>>

YouRetryTheSave ==    \* "try again" in the "couldn't save round" alert
  /\ open /\ saveAlert /\ ~exiting
  /\ req' = req + 1
  /\ SaveSucceeds \/ SaveFails
  /\ UNCHANGED <<inline, reduceMotion, idx, scores, entry, active, owner, capture, inflight>>

YouDismissTheSaveError ==
  /\ open /\ saveAlert
  /\ saveAlert' = FALSE
  /\ UNCHANGED <<inline, reduceMotion, idx, scores, entry, active, owner, req, capture, inflight, exiting, saves, open>>

YouCancel ==          \* the X button: performExit(onCancel)
  /\ Live /\ ~exiting
  /\ req' = req + 1 /\ entry' = Invalidated(entry)
  /\ exiting' = TRUE /\ open' = FALSE
  /\ UNCHANGED <<inline, reduceMotion, idx, scores, active, owner, capture, inflight, saveAlert, saves>>

\* WhatsForDinner/Phase10: the fullScreenCover finishes its dismissal.
TheDeckCloses ==
  /\ open /\ ~inline /\ saves > 0
  /\ open' = FALSE
  /\ UNCHANGED <<inline, reduceMotion, idx, scores, entry, active, owner, req, capture, inflight, exiting, saveAlert, saves>>

Done == ~open /\ UNCHANGED vars

Next ==
  \/ YouAskToReadTheScore \/ TheCanvasIsCaptured \/ TheReaderAnswers
  \/ YouConfirmTheReading \/ YouTypeItInstead \/ YouConfirmTheTypedScore
  \/ YouRedraw \/ YouClearTheScore \/ YouPickAnotherPlayer \/ YouCloseTheSheet
  \/ YouTapSaveRound \/ YouRetryTheSave \/ YouDismissTheSaveError
  \/ YouCancel \/ TheDeckCloses \/ Done

Spec == Init /\ [][Next]_vars

Bound == req <= MaxReq

\* ---- rules ----

\* A player's round score is either typed, or read from that player's own ink.
ScoreComesFromOwnInk == \A p \in Players : scores[p] \in {"none", "typed", p}

\* One deck saves one round. A second save adds a duplicate round.
OneRoundPerDeck == saves <= 1

====
