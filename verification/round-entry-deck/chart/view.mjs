export const title = "Scoring a round in the handwriting deck";
const all = (v) => Object.values(v.scores).every((s) => s !== "none");
export const state = (v) => {
  if (!v.open) return v.saves > 0 ? "Round saved, deck gone" : "Deck closed, nothing saved";
  if (v.saves > 0) return "Round saved, deck still on screen";
  if (v.saveAlert) return "\"Couldn't save round\" alert";
  if (v.entry === "recognizing") return "Reading the ink";
  if (v.entry === "confirming") return "Checking what was read";
  if (v.entry === "manual") return "Typing a score";
  if (all(v)) return "Every score in";
  if (v.entry === "noInk" || v.entry === "unreadable") return "Asked to write again";
  return "Writing a score";
};
export const group = (v) =>
  !v.open ? "done" : v.saveAlert || v.saves > 0 ? "saving" : "entry";
export const colors = { entry: "blue", saving: "yellow", done: "teal" };
const labels = {
  YouAskToReadTheScore: "you tap read",
  TheCanvasIsCaptured: "the app takes the ink",
  TheReaderAnswers: "the reader answers",
  YouConfirmTheReading: "you confirm the number",
  YouTypeItInstead: "you choose to type it",
  YouConfirmTheTypedScore: "you confirm the typed number",
  YouRedraw: "you redraw",
  YouClearTheScore: "you clear a score",
  YouPickAnotherPlayer: "you pick another player",
  YouTapSaveRound: "you tap save round",
  YouRetryTheSave: "you tap try again",
  YouDismissTheSaveError: "you tap ok",
  YouCancel: "you tap X",
  TheDeckCloses: "the deck finishes closing",
  Done: null,
};
export const step = (a, from, to) => {
  const f = state(from), t = state(to);
  // After a save, show only the dismissal and the second save (the bug).
  if (from.saves > 0) {
    if (a === "TheDeckCloses") return labels[a];
    if (a === "YouTapSaveRound" && to.saves > from.saves) return "you tap save round again";
    return null;
  }
  if (a === "YouCancel") return f === "Writing a score" ? labels[a] : null;
  if (a === "YouPickAnotherPlayer" || a === "YouClearTheScore")
    return f === "Every score in" && t !== f ? "you clear a score" : null;
  // Re-reading a score after every score is in adds nothing to the flow.
  if (all(from) && ["YouRedraw", "TheCanvasIsCaptured", "TheReaderAnswers"].includes(a)) return null;
  if (a === "YouRedraw") return f === "Checking what was read" ? labels[a] : null;
  if ((a === "YouAskToReadTheScore" || a === "YouTypeItInstead") && f === "Every score in") return null;
  if (a === "YouDismissTheSaveError") return t === "Every score in" ? labels[a] : null;
  if (a === "YouConfirmTheReading" || a === "YouConfirmTheTypedScore") {
    if (to.saves > from.saves) return "you confirm the last score, and it saves";
    if (to.saveAlert && !from.saveAlert) return "you confirm the last score, and the save fails";
  }
  if (a === "YouTapSaveRound" || a === "YouRetryTheSave") {
    if (f !== "Every score in" && f !== "\"Couldn't save round\" alert") return null;
    return to.saveAlert ? "the save fails" : "the save works";
  }
  if (a === "TheCanvasIsCaptured" && to.entry === "noInk") return "the app finds no ink";
  if (a === "TheReaderAnswers")
    return to.entry === "confirming" ? "the reader finds a number" : "the reader can't read it";
  return labels[a];
};
