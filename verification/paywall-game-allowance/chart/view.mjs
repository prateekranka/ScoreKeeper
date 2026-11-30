export const title = "Starting a game: free games, paywall, and Pro";
export const state = (v) => {
  const screen = !v.prepared ? "Launching"
    : v.moving ? "Opening the new game"
    : v.screen === "setup" ? "Setup screen"
    : v.screen === "gameOver" ? "Game over screen" : "Playing";
  const pay = v.route === "main" ? "Pro paywall"
    : v.route === "gift" ? "50% gift offer"
    : v.cover ? "Paywall closing" : "No paywall";
  return { Screen: screen, Paywall: pay, Pro: v.pro ? "Pro" : "Free" };
};
export const group = (v) => (v.pro ? "pro" : "free");
export const colors = { free: "tan", pro: "teal" };
const labels = {
  TheAppPrepares: "the app opens",
  YouTapStartGame: "you tap start game",
  YouTapPlayAgain: "you tap play again",
  TheNavigationEnds: "the new game opens",
  YouFinishAndComeBack: "you finish and come back",
  YouCloseThePaywall: "you close the paywall",
  YouOpenTheGiftOffer: "you open the gift offer",
  ANotificationTakesYouHome: "a reminder takes you home",
  YouBuyPro: "you buy or restore Pro",
  ProArrivesInTheBackground: "Pro arrives in the background",
  ProLapses: "Pro lapses",
  ThePaywallCloses: "the paywall finishes closing",
};
export const step = (a, from, to) => {
  if (a === "YouTapStartGame" || a === "YouTapPlayAgain") {
    const what = a === "YouTapStartGame" ? "you tap start game" : "you tap play again";
    return to.route === "main" && from.route !== "main" ? `${what}, with no free games left` : what;
  }
  if (a === "ThePaywallCloses") return to.madeHere > from.madeHere ? "the paywall closes and your game starts" : labels[a];
  return labels[a];
};
