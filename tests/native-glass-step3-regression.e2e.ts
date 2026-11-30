import { test, type Device } from '@e2e-dev/mobile';
import { expect } from 'e2e';
import { captureState, tapNativeControl } from './handwriting-helpers';
import {
  completeTargetTie,
  manualScoreForCurrentPlayer,
  openRoundDeck,
  startGameFromHome,
} from './native-glass-flows';

// Step 3 regression: the new Scoreboard flow reaches the result at a target,
// and What's for Dinner and Ten Phases still save a typed round as before.
const players = ['Maya', 'Leo'] as const;
const theme = process.env.PIPCOUNT_TEST_THEME === 'dark' ? 'dark' : 'light';
const textSize = process.env.PIPCOUNT_TEST_TEXT === 'largest' ? 'largest' : 'default';

async function launchRegression(device: Device) {
  await device.installApp();
  await device.openApp('com.icequeen.scorekeeper', {
    relaunch: true,
    launchArguments: [
      '-in-memory-store', '-unlock-pro', '-themeMode', theme,
      '-UIPreferredContentSizeCategoryName',
      textSize === 'largest' ? 'UICTContentSizeCategoryAccessibilityXXXL' : 'UICTContentSizeCategoryL',
    ],
  });
  await device.setOrientation('portrait');
}

test('scoreboard target tie ends the game through the new flow', { timeout: 900_000 }, async ({ app, screen, device }) => {
  await launchRegression(device);
  await completeTargetTie(app, screen, players, 'step3-generic-tie');
});

for (const kind of ['whatsForDinner', 'phase10'] as const) {
  test(`${kind} still saves a typed round`, { timeout: 900_000 }, async ({ app, screen, device }) => {
    await launchRegression(device);
    await startGameFromHome(app, screen, kind, players, `step3-${kind}`, { device });
    if (kind === 'whatsForDinner') {
      const caller = screen.getByTestId('meal_reveal_maya');
      if (!(await caller.isVisible())) await screen.scrollUntilVisible(caller);
      await tapNativeControl(screen, caller);
    }
    const first = await openRoundDeck(app, screen, players, `step3-${kind}`);
    const second = first === 'maya' ? 'leo' : 'maya';
    await manualScoreForCurrentPlayer(app, screen, first, 4, `step3-${kind}`, false);
    await manualScoreForCurrentPlayer(app, screen, second, 6, `step3-${kind}`, false);
    await expect(screen.getByTestId('round_entry_deck')).toBeHidden();
    await expect(screen.getByTestId('submit_round_button').last()).toBeVisible();
    await captureState(app, `step3-${kind}-after-round`, `${kind} round saved through the cover deck`);
  });
}
