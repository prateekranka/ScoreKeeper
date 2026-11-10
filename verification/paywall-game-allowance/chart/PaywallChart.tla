---- MODULE PaywallChart ----
\* Chart scope for /statechart: a grandfathered free user with two free games
\* left, Reduce Motion off, on a start screen after launch.
EXTENDS PaywallGameAllowance
ScopeInit == Init /\ ~pro /\ policy = 2 /\ started = 0 /\ ~reduceMotion
ScopeSpec == ScopeInit /\ [][Next]_vars
ScopeBound == started <= Limit + 1 /\ madeHere <= 1
====
