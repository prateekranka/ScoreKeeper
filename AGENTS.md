# PipCount (ScoreKeeper) agent rules

## iOS simulators (sim-guard)

Every simulator build, run, screenshot or e2e run uses the shared sim-guard pool. Do not make simulators for a task.

- First run `~/.claude/skills/sim-guard/sim-guard.sh preflight`. Exit 1 means blocked: wait, reuse the pool sim you already hold, or ask the owner.
- Get a sim: `UDID=$(~/.claude/skills/sim-guard/sim-guard.sh acquire | awk '/^ACQUIRED/{print $2}')`. Pass that UDID everywhere: `xcodebuild -destination id=$UDID`, simctl, simulator MCP tools, and `PIPCOUNT_DEVICE=$UDID` for `npx e2e run` (the e2e config refuses any other simulator).
- Never `simctl create`, `clone`, `erase` or `delete` a simulator, and never name one after a task or date.
- When done: `~/.claude/skills/sim-guard/sim-guard.sh release $UDID` (add `--keep-apps` only if the owner wants to keep using the app).
- One agent per sim. The pool is two iPhone 18 Pro sims, one iPhone Duo and one iPad Pro 13-inch (M5) on iOS 27.2, all slim, with at most 2 booted at once: `sim-guard.sh acquire` gives a regular iPhone; use `acquire ipad` or `acquire duo` for the others.
