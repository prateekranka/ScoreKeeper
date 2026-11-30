# Feedback states (step 2)

Date: 25 November 2026
Source: canvas page "09 · States and feedback" and the components `UndoToast`, `LoadingState`, `EmptyState` and `ErrorState`.
Code: `ScoreKeeper/Views/Components/FeedbackStates.swift`.

| Component | Use it when | Swift |
| --- | --- | --- |
| UndoToast | An action can be reversed. Use it in place of an "Are you sure?" dialog. | `.undoToast(item: $toast) { item in … }`; set `toast = UndoToastItem(message: "Round removed")` after the action |
| LoadingState | Content is loading | `LoadingState(label: "Loading games…")` |
| EmptyState | A list has nothing yet, and there is a next step | `EmptyState(title:message:actionTitle:action:)`; the action is optional |
| ErrorState | Loading, saving or refreshing failed and people can try again | `ErrorState(title:message:retry:)` |

## Behaviour

- **Undo toast:** It shows at the bottom of the screen. It closes after 6 seconds, or after 10 seconds when VoiceOver is on, or when Undo is tapped. A new action starts a new toast and a new timer. VoiceOver reads the message once. It slides up and fades in; with Reduce Motion it only fades. At the largest text sizes, Undo moves under the message.
- **Loading:** The ring turns once a second. With Reduce Motion it does not turn. VoiceOver reads the label once.
- **Error:** VoiceOver reads the title and message once.
- All four use the colour roles and Allo, so they follow light and dark mode.

## Checks

- DEBUG component gallery (`-component-gallery`): the "feedback states" section shows all four, plus a button that shows a live undo toast.
- `tests/native-glass-feedback-states.e2e.ts`: light and dark, default and largest text; Undo runs once; the toast closes by itself. Passed on 25 November 2026 (iPhone 17 Pro simulator, iOS 26.5), with the existing gallery test.

## Not done yet

The components are not used on app screens yet. They go in during screen work, for example:

- Undo toast in place of the 3 "delete" confirmation dialogs (history and game detail). Run the `game-session-lifecycle` skill before you change round undo or game deletion.
- Empty state on History, Players and the scoring standings before round 1.
- Loading and error states where the app opens the game store or loads purchases.
