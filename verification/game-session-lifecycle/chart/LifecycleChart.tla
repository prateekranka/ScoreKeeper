---- MODULE LifecycleChart ----
\* Chart scope for /statechart: one "what's for dinner" game. The VIEW keeps
\* only how many rounds there are and who leads, not every point total.
EXTENDS GameSessionLifecycle
ScopeInit == Init /\ game = "dinner"
ScopeSpec == ScopeInit /\ [][Next]_vars
ScopeView == <<Len(rounds), FirstWinner(rounds), complete, winner = FirstWinner(rounds),
               roundsAtEnd, tab, scoring, over>>
ScopeBound == Len(rounds) <= 2
====
