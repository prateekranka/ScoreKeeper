# Seat palette QA

Seats 1–8 retain their existing colours. Seats 9–15 use distinct everyday colour families. Both light and dark values are documented in the canvas token table and in Swift. The swatches and simulated vision are in `palette-simulation.png`.

| Seat | Name | Light | Dark |
| --- | --- | --- | --- |
| 1 | blue | #1F44B5 | #2E54CC |
| 2 | red | #E1251B | #D2281F |
| 3 | yellow | #F7C400 | #EDBB00 |
| 4 | green | #005D2D | #76D69D |
| 5 | orange | #E75C16 | #FF8B4A |
| 6 | brown | #8A4B24 | #D99762 |
| 7 | teal | #00838F | #56C8D2 |
| 8 | pink | #D43A73 | #F27AA4 |
| 9 | violet | #7145B8 | #B89AEE |
| 10 | lime | #8CB51D | #81A800 |
| 11 | navy | #14234E | #355487 |
| 12 | wine | #722239 | #C45B68 |
| 13 | slate | #63717B | #A7B5C2 |
| 14 | sand | #BD9A61 | #BB9B6C |
| 15 | magenta | #A10093 | #E35FCF |

Bands mix 35% seat colour and 65% paper in sRGB. Primary and secondary text use full ink. The lowest text ratios are 8.062:1 in light and 7.157:1 in dark, exceeding the 7:1 primary and 4.5:1 secondary requirements. Graphics below 3:1 against paper use the specified 1px ink-at-25% edge: light seats 3, 10 and 14; dark seats 1 and 11. The edge is the specified exception, not a claim that the edge itself has 3:1 contrast. See `contrast-qa3.stdout` for each pair.

| Palette | Normal minimum ΔE2000 | Protanopia minimum ΔE2000 | Deuteranopia minimum ΔE2000 |
| --- | --- | --- | --- |
| Light | 12.051, seats 1–9 | 2.053, seats 4–6 | 5.885, seats 5–10 |
| Dark | 8.878, seats 1–11 | 2.698, seats 6–14 | 4.446, seats 6–14 |

Simulations show that colour alone does not reliably identify every seat. The distinct silhouette and player name remain necessary, particularly for the closest simulated pairs. These figures are simulated estimates, not user testing.

Calculation: WCAG relative luminance; Machado, Oliveira and Fernandes 2009 matrices at severity 1.0 applied to linear sRGB and clipped to the display gamut; CIEDE2000 in D65 Lab after simulation. `contrast.py` checks the published Sharma test pair in D50 Lab (2.0425). Computation uses ColorAide 8.15 in the task-local vendor directory. Sources: [Machado et al.](https://www.lume.ufrgs.br/bitstream/handle/10183/27630/000751721.pdf), [Sharma test data](https://hajim.rochester.edu/ece/sites/gsharma/ciede2000/).
