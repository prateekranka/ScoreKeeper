export const title = "A what's for dinner game, from first round to result";
const len = (s) => Object.keys(s ?? {}).length;
const screen = (v, t) =>
  v.over.includes(t) ? "Result" : v.scoring.includes(t) ? "Scoring" : "Game list";
export const state = (v) => {
  if (v.complete && len(v.rounds) !== v.roundsAtEnd) return "Finished game changed after its result";
  const game = !v.complete ? "Playing" : "Finished";
  const other = v.tab === "w1" ? "w2" : "w1";
  const here = screen(v, v.tab).toLowerCase();
  const twin = screen(v, other) === "Scoring" ? ", other window still on scoring" : "";
  return `${game}: ${here}${twin}`;
};
export const group = (v) => (v.complete ? "done" : "playing");
export const colors = { playing: "blue", done: "teal" };
const labels = {
  YouSaveARound: "you save a round",
  YouUndoTheLastRound: "you undo a round",
  YouEndTheGame: "you end the game",
  YouSwitchWindows: "you switch windows",
  YouOpenTheGameFromHome: "you open the game from Home",
  YouGoHome: "you go home",
  Done: null,
};
export const step = (a, from, to) => {
  if (a === "YouUndoTheLastRound") return null;          // stays in the same chart state
  // Past the bug, only "end the game again" matters to the reader.
  if (state(from) === "Finished game changed after its result" && a !== "YouEndTheGame") return null;
  return labels[a];
};
