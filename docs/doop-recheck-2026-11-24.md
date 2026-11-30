# Doop canvas recheck

Date: 24 November 2026
Canvas: https://doop.design/c/1mitlnGOiK
Method: read-only, through the signed-in Doop web app in the Claude browser pane (`/api/canvases/1mitlnGOiK`, `/tokens` and `/components`). The Doop MCP was not connected in this session. Nothing on the canvas was changed.

## What changed after the 16 November report

Codex changed the canvas on 20 November 2026: 136 frames and 97 tokens. The report in `.design-system-evidence-20261115/` is out of date for these items.

| Item | 16 November report | Canvas now |
| --- | --- | --- |
| Frames | 33 screens plus library pages | 170 frames on 6 pages: Design system, Components, Screens · portrait, Screens · landscape, Logic · state machines, Archive · review and delete |
| Components | 48 active | 81, of which 11 are marked retired |
| Missing states | Undo, loading and empty state were missing | `UndoToast`, `LoadingState`, `EmptyState`, `ErrorState`, `DeleteConfirmation`, `SettingsRow`, `ValidationMessage` and others exist, all "library only" (not in Swift) |
| Navigation | Liquid Glass island | `PipCountIsland` and its buttons are retired: "Replaced by AppTabBar" |
| Tokens | One layer, `--pc-*` names | Two layers: `--palette-*` primitives and semantic roles (`--surface-*`, `--text-*`, `--accent-*`, `--border-*`, `--tint-*`, `--seat-*`) |
| Font token | Mallow | `--pc-font-ui` is "Allo Variable" |

## Status on 28 November 2026

The live Doop registry defines the values. The November 24 values in the table are historical.

| Item | Status | Evidence |
| --- | --- | --- |
| Portrait screens use retired components | Open | Component library work did not replace instances in existing screens. |
| Landscape screens use local palettes | Open | The design token guide still lists these local palettes. |
| Duplicate role names | Fixed | The live registry uses the names in the November 28 migration table. |
| Role tokens with raw values or the old seat prefix | Fixed | The live registry uses primitive references and seat names use the seat prefix. |

## Canvas and Swift values

| Token | Canvas light / dark | Swift status |
| --- | --- | --- |
| Seat 1 | #1F44B5 / #5478FF | Fixed. |
| Seat 2 | #E1251B / #E6463E | Fixed. |
| Seat 5 | #B94C00 / #FF9940 | Fixed. |
| Seat 6 | #89501E / #B97D48 | Fixed. |
| Seat 8 | #D43A73 / #FF9DB2 | Fixed. |
| Seat 9 | #8B48BE / #B89AEE | Fixed. |
| Seat 11 | #14234E / #5C91D2 | Fixed. |
| Seat 14 | #BD9A61 / #D9C08A | Fixed. |
| Seat 15 | #A10093 / #D85ACF | Fixed. |
| Card shadow | rgba(65,53,42,.17) / rgba(0,0,0,.55) | Fixed. |
| Sheen | rgba(255,255,255,.68) / rgba(246,245,240,.16) | Fixed. |
| UI font | Allo Variable | Fixed. Swift uses bundled Allo text and display instances. |
| Seat edges | All fifteen seat-specific values | Fixed. Swift exposes individual edge tokens and uses them in PlayerMark. |
| Control border | #767676 / #969696 | Fixed. Swift uses pcControlBorder. |
| Disabled fill and text | #E9E7E0 and #5E5D58 / #303030 and #B7B6AE | Fixed. Swift uses pcDisabled and pcOnDisabled. |
| Type weights and line heights | 400/600/700/900 and 1.1/1.2/1.3/1.4 | Fixed in AppFonts. Applying the line heights to existing screens remains open. |
| Icon sizes and breakpoints | 16/20/24/28 pt and 600/1000 pt | Fixed in AppTheme. Existing screen width rules remain open. |
