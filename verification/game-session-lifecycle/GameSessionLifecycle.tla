---- MODULE GameSessionLifecycle ----
\* Model of one GameSession from its first round to its result, across two
\* iPad windows of the app (UIApplicationSupportsMultipleScenes). Inside one
\* window a scoring screen has no tab switcher and goHome clears the stack,
\* so only a second window can show a second scoring screen for the game. Code: Models/GameSession.swift, Engines/*.swift,
\* Views/Scoring/{ScoringView,GenericScoringView,WhatsForDinnerScoringView,
\* Phase10ScoringView}.swift, Views/Components/ScoringComponents.swift (undo),
\* App/ScoreKeeperApp.swift (one NavigationRouter per window).
\* A round save is one step; the deck itself is the round-entry-deck model.
EXTENDS Naturals, Sequences, FiniteSets

Players  == {"ann", "bo"}
Order    == <<"ann", "bo">>
Points   == {0, 3}       \* round points per player
Target   == 5            \* scoreboard target score when one is set
MaxStage == 2            \* stands for stage 10 in "ten phases"
MaxRounds == 3           \* CONSTRAINT bound

VARIABLES
  game,        \* session.gameType: "scoreboard", "dinner", "phases"
  hasTarget,   \* scoreboard: session.targetScore != nil
  rounds,      \* session.rounds, oldest first: [pts |-> [P -> Points], done |-> [P -> BOOLEAN]]
  complete,    \* session.isComplete
  winner,      \* session.winnerID ("none" when nil)
  roundsAtEnd, \* Len(rounds) when the game was completed (0 before)
  tab,         \* the window in front: "w1" or "w2"
  scoring,     \* windows whose stack shows ScoringView for this session
  over,        \* windows whose stack shows GameOverView on top of it
  stageAlert   \* Phase10ScoringView "ten phases complete" alert shown

vars == <<game, hasTarget, rounds, complete, winner, roundsAtEnd, tab, scoring, over, stageAlert>>

\* ---- engine rules (GameEngine.swift and the three engines) ----
RECURSIVE SumPts(_, _)
SumPts(s, p) == IF s = <<>> THEN 0 ELSE Head(s).pts[p] + SumPts(Tail(s), p)
Total(p) == SumPts(rounds, p)

RECURSIVE StageOf(_, _)   \* Phase10Engine.currentPhase: completed stages
StageOf(s, p) == IF s = <<>> THEN 0
                 ELSE IF Head(s).done[p] THEN 1 + StageOf(Tail(s), p) ELSE StageOf(Tail(s), p)
Stage(p) == StageOf(rounds, p)

MinOf(S) == CHOOSE x \in S : \A y \in S : x <= y
MaxOf(S) == CHOOSE x \in S : \A y \in S : x >= y

\* engine.winners(session) for the rounds s
Winners(s) ==
  IF game = "phases" THEN
    IF \A p \in Players : StageOf(s, p) = 0 /\ SumPts(s, p) = 0 THEN {}
    ELSE LET fin  == {p \in Players : StageOf(s, p) >= MaxStage}
             pool == IF fin # {} THEN fin
                     ELSE {p \in Players : StageOf(s, p) = MaxOf({StageOf(s, q) : q \in Players})}
             low  == MinOf({SumPts(s, q) : q \in pool})
         IN {p \in pool : SumPts(s, p) = low}
  ELSE
    IF \A p \in Players : SumPts(s, p) = 0 THEN {}
    ELSE LET best == IF game = "scoreboard" THEN MaxOf({SumPts(s, q) : q \in Players})  \* highestScore default
                     ELSE MinOf({SumPts(s, q) : q \in Players})
         IN {p \in Players : SumPts(s, p) = best}

\* winners(session).first, in session.players order
FirstWinner(s) == IF Winners(s) = {} THEN "none"
                  ELSE Order[CHOOSE i \in 1..2 : Order[i] \in Winners(s) /\ \A j \in 1..2 : Order[j] \in Winners(s) => i <= j]

TargetReached == game = "scoreboard" /\ hasTarget /\ rounds # <<>> /\ \E p \in Players : Total(p) >= Target
PhasesDone    == game = "phases" /\ \E p \in Players : Stage(p) >= MaxStage

TypeOK ==
  /\ game \in {"scoreboard", "dinner", "phases"} /\ hasTarget \in BOOLEAN
  /\ complete \in BOOLEAN /\ winner \in Players \cup {"none"}
  /\ tab \in {"w1", "w2"} /\ scoring \subseteq {"w1", "w2"} /\ over \subseteq scoring
  /\ stageAlert \in BOOLEAN /\ roundsAtEnd \in Nat

\* The scoring screen is on top in the front window.
OnScoring == tab \in scoring /\ tab \notin over

\* Every round save, undo and end-game refuses a finished session, and the
\* scoring controls are disabled for one (all three game types).
Blocked == complete

Init ==
  /\ game \in {"scoreboard", "dinner", "phases"}
  /\ hasTarget \in (IF game = "scoreboard" THEN BOOLEAN ELSE {FALSE})
  /\ rounds = <<>> /\ complete = FALSE /\ winner = "none" /\ roundsAtEnd = 0
  /\ tab = "w1" /\ scoring = {"w1"} /\ over = {}   \* started in the first window
  /\ stageAlert = FALSE

\* ---- actions ----

YouSaveARound ==
  /\ OnScoring /\ ~stageAlert /\ ~Blocked
  /\ Len(rounds) < MaxRounds
  /\ \E pts \in [Players -> Points], done \in [Players -> BOOLEAN] :
       LET d == IF game = "phases"
                  THEN [p \in Players |-> Stage(p) < MaxStage /\ done[p]]
                  ELSE [p \in Players |-> FALSE]
       IN rounds' = Append(rounds, [pts |-> pts, done |-> d])
  /\ IF game = "scoreboard"
       THEN \* GenericRoundPersistence.submit, then completeIfQualified
            LET reached == \E p \in Players : SumPts(rounds', p) >= Target
            IN IF hasTarget /\ reached
                 THEN /\ complete' = TRUE /\ roundsAtEnd' = Len(rounds')
                      /\ winner' = FirstWinner(rounds')
                      /\ over' = over \cup {tab}
                 ELSE UNCHANGED <<complete, roundsAtEnd, winner, over>>
       ELSE UNCHANGED <<complete, roundsAtEnd, winner, over>>
  /\ stageAlert' = (game = "phases" /\ \E p \in Players : StageOf(rounds', p) >= MaxStage)
  /\ UNCHANGED <<game, hasTarget, tab, scoring>>

YouUndoTheLastRound ==  \* GenericScoringView.undoLastRound / ScoringScreenLayout.undoLastRound
  /\ OnScoring /\ ~stageAlert /\ ~Blocked
  /\ rounds # <<>>
  /\ rounds' = SubSeq(rounds, 1, Len(rounds) - 1)
  /\ UNCHANGED <<game, hasTarget, complete, winner, roundsAtEnd, tab, scoring, over, stageAlert>>

YouEndTheGame ==        \* ScoringView.endGame / Phase10ScoringView.finishGame
  /\ OnScoring /\ ~Blocked
  /\ complete' = TRUE /\ roundsAtEnd' = Len(rounds)
  /\ winner' = FirstWinner(rounds)
  /\ over' = over \cup {tab} /\ stageAlert' = FALSE
  /\ UNCHANGED <<game, hasTarget, rounds, tab, scoring>>

YouKeepPlaying ==       \* "keep playing" in the ten phases alert
  /\ stageAlert /\ OnScoring
  /\ stageAlert' = FALSE
  /\ UNCHANGED <<game, hasTarget, rounds, complete, winner, roundsAtEnd, tab, scoring, over>>

YouSwitchWindows ==     \* each window keeps its own NavigationRouter
  /\ ~stageAlert
  /\ tab' = IF tab = "w1" THEN "w2" ELSE "w1"
  /\ UNCHANGED <<game, hasTarget, rounds, complete, winner, roundsAtEnd, scoring, over, stageAlert>>

YouOpenTheGameFromHome == \* HomeView in-progress list -> router.push(.scoring)
  /\ tab \notin scoring /\ ~complete
  /\ scoring' = scoring \cup {tab}
  /\ UNCHANGED <<game, hasTarget, rounds, complete, winner, roundsAtEnd, tab, over, stageAlert>>

YouGoHome ==            \* house button / "back home": router.goHome clears this window's stack
  /\ ~stageAlert /\ (OnScoring \/ tab \in over)
  /\ scoring' = scoring \ {tab} /\ over' = over \ {tab}
  /\ UNCHANGED <<game, hasTarget, rounds, complete, winner, roundsAtEnd, tab, stageAlert>>

TheScreenNoticesTheGameEnded == \* ScoringView.routeToResult on session.isComplete -> push(.gameOver)
  /\ tab \in scoring /\ tab \notin over /\ Blocked
  /\ over' = over \cup {tab}
  /\ UNCHANGED <<game, hasTarget, rounds, complete, winner, roundsAtEnd, tab, scoring, stageAlert>>

Done == complete /\ tab \in over /\ UNCHANGED vars

Next ==
  \/ YouSaveARound \/ YouUndoTheLastRound \/ YouEndTheGame \/ YouKeepPlaying
  \/ YouSwitchWindows \/ YouOpenTheGameFromHome \/ YouGoHome
  \/ TheScreenNoticesTheGameEnded \/ Done

Spec == Init /\ [][Next]_vars

Bound == Len(rounds) <= MaxRounds

\* ---- rules ----

\* A finished game's rounds never change.
FinishedGameIsFrozen == complete => Len(rounds) = roundsAtEnd

\* A finished game names the winner its final scores give.
WinnerMatchesScores == complete => winner = FirstWinner(rounds)

\* A scoreboard game with a target ends as soon as a round reaches it.
TargetEndsTheGame == TargetReached => complete

====
