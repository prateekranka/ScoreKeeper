---- MODULE RoundEntryDeckChart ----
\* Chart scope for /statechart: the cover deck (what's for dinner, ten phases).
\* The VIEW keeps request ids only relative to recognitionRequestID, which is
\* all the guards compare, so the ever-growing counter adds no chart states.
\* It also keeps only whether each player has a score, not whose ink it was:
\* the full model (../RoundEntryDeck.cfg) checks ScoreComesFromOwnInk.
EXTENDS RoundEntryDeck
ScopeInit == Init /\ inline = FALSE
ScopeSpec == ScopeInit /\ [][Next]_vars
Rel(n) == IF n = 0 THEN -1 ELSE req - n
ScopeView == <<inline, reduceMotion, idx, [p \in Players |-> scores[p] # "none"], entry,
               IF entry = "recognizing" THEN Rel(active) ELSE -1, Rel(capture),
               {[r |-> req - t.r, p |-> t.p, i |-> t.i] : t \in inflight},
               exiting, saveAlert, saves, open>>
ScopeBound == saves <= 1
====
