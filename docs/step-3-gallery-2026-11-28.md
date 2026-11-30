# Step 3 — DEBUG component gallery

Start PipCount with -component-gallery. Select a section with Jump to section. Use Dark appearance and Text size to change the appearance of the gallery. Use Players to show one, eight or fifteen score bands.

The gallery shows player identity, controls, scoring, tiles, navigation, motion, onboarding, feedback, adaptive layouts, Home and purchase. Specimens include selected and disabled controls, empty fields and lists, validation errors, negative scores, and long names in several scripts. Press a button to see its pressed state. Use the Undo trigger to see the live toast.

Component files with a view have Xcode previews. ConfettiOverlay.swift contains no view. Low-level drawing shapes and private implementation views appear in their parent specimens.

All seven TesterArmy gallery and feedback cases passed on the final build. The gallery tests saved 52 section screenshots in light and dark at default and largest text. The player count test reached the last score band for one, eight and fifteen players. The comparison has 36 before-and-after pairs for the eight requested screens and the gallery at four settings.

Home, scoring and the regression flows passed at all four appearance and text settings. Dinner at largest text passed after the test waited for the score action to stop moving before it tapped. The TypeScript syntax check passed. The evidence index links the reports, comparison images and build logs.

## Review correction

The live Scoreboard uses `RoundEntryDeckView.entryOrder`. It sorts by total and uses the index in the SwiftData `session.players` relationship when totals are equal. `GameEngine.rankedPlayers` sorts tied players by name for the final standings.

The start build showed both orders in the same light and default text test. The first game showed Leo first. A second game with the same names and seats showed Maya first. Both totals were zero. The test now accepts a round-one capture only when the first card matches the reference for that appearance and text size. It also checks that Draw score opens for that player. The test keeps the rejected captures in its manifest and stops after eight attempts.

`ScoreBand` uses the player's seat to select `PlayerMark`. Seat 1 is a circle and seat 2 is a square in both Swift captures. The named Doop Scoreboard frame uses Player Score Card with the older PlayerMark Legacy artwork. The Doop ScoreBand specimen with explicit seats shows the same circle and square as Swift. [Doop Scoreboard](https://doop.design/c/1mitlnGOiK?frame=Hzd1j13CrW) · [Doop ScoreBand states](https://doop.design/c/1mitlnGOiK?frame=log1rX8wAz)

The Swift call sites are Scoreboard, Draw score, Round saved, and the DEBUG gallery. The gallery also shows PlayerSetupRow and all 15 seat marks. Game Over and Add Players show the same seat mapping through their own renderers. [Same-build order captures](../.base-cleanup-evidence-20261128/compare-fix/20261128T192652Z.LeCDky/same-build-tied-order.png) · [Gallery mark captures](../.base-cleanup-evidence-20261128/compare-fix/20261128T192652Z.LeCDky/gallery-player-marks.png) · [Scoring mark captures](../.base-cleanup-evidence-20261128/compare-fix/20261128T192652Z.LeCDky/scoring-player-marks.png)

The corrected comparison contains 36 sets of three captures. Each set shows the original before-source build, the run-start build, and the final build. The visual review lists the original differences and the differences caused by capture timing. [Comparison and visual review](../.base-cleanup-evidence-20261128/compare-fix/20261128T192652Z.LeCDky/visual-review.md)

The final build passed seven gallery and feedback cases and two scoring cases. Design comparison, Home, and step 3 regression passed in all four settings. Home timer and Dinner at light/largest passed on a focused retry. The final build passed 45 cases in total. [Commands and results](../.base-cleanup-evidence-20261128/compare-fix/20261128T192652Z.LeCDky/verification.md)
