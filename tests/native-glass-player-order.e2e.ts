import { test } from '@e2e-dev/mobile';
import { expect } from 'e2e';
import { captureState, tapNativeControl, visibleDeckPlayer } from './handwriting-helpers';
import { scoreManualRound, startGameFromHome } from './native-glass-flows';

const players = ['Maya', 'Leo'] as const;

test('a tied game keeps its non-alphabetical seat order when reopened and completed', { timeout: 360_000 }, async ({ app, screen, device }) => {
  await device.installApp();
  await device.setAppearance('light');
  await device.openApp('com.icequeen.scorekeeper', {
    relaunch: true,
    launchArguments: ['-in-memory-store', '-unlock-pro', '-force-light-theme',
      '-UIPreferredContentSizeCategoryName', 'UICTContentSizeCategoryL'],
  });
  await device.setOrientation('portrait');
  await startGameFromHome(app, screen, 'generic', players, 'player-order');
  const submit = screen.getByTestId('submit_round_button').last();
  await tapNativeControl(screen, submit);
  await scoreManualRound(app, screen, players, { maya: 5, leo: 5 }, 'player-order-round-1');

  const maya = screen.getByLabel(/^maya, rank 1, total 5\b/i);
  const leo = screen.getByLabel(/^leo, rank 1, total 5\b/i);
  const observedFirstSeats: string[] = [];
  for (let opening = 1; opening <= 3; opening += 1) {
    await tapNativeControl(screen, screen.getByTestId('scoring_home_button'));
    const resume = screen.getByTestId(/^active_game_[0-9a-f-]+$/i);
    await expect(resume).toBeVisible();
    await tapNativeControl(screen, resume);
    await expect(screen.getByTestId('inline_round_heading')).toHaveText('round 2');
    await expect(maya).toBeVisible();
    await expect(leo).toBeVisible();
    const mayaFrame = await maya.boundingBox();
    const leoFrame = await leo.boundingBox();
    if (!mayaFrame || !leoFrame) throw new Error('Both tied scoreboard cards must have frames');
    observedFirstSeats.push(mayaFrame.y < leoFrame.y ? 'maya' : 'leo');
    await captureState(app, `tied-scoreboard-reopen-${opening}`, 'Same saved round with two players tied at 5 points');
  }

  await tapNativeControl(screen, submit);
  const drawFirst = await visibleDeckPlayer(screen, players);
  await scoreManualRound(app, screen, players, { maya: 5, leo: 5 }, 'player-order-round-2');
  await tapNativeControl(screen, screen.getByTestId('end_game_button').last());
  await tapNativeControl(screen, screen.getByRole('button', 'end game', { exact: true }).last());
  await expect(screen.getByTestId('winner_text').first()).toContainText('tie');
  await captureState(app, 'tied-game-over-hero', 'Tie after two rounds with 10 points each');

  const standings = screen.getByLabel('Game over standings', { exact: true });
  const firstSeat = standings.getByLabel(/^1\b.*\bmaya\b.*\b10\b/i);
  const secondSeat = standings.getByLabel(/^1\b.*\bleo\b.*\b10\b/i);
  if (!(await secondSeat.isVisible())) {
    await screen.getByTestId('game_over_content_scroll').scrollUntilVisible(secondSeat);
  }
  await captureState(app, 'tied-game-over-standings', 'Final scores for the tied game');
  await expect(firstSeat).toBeVisible();
  await expect(secondSeat).toBeVisible();
  const firstFrame = await firstSeat.boundingBox();
  const secondFrame = await secondSeat.boundingBox();
  if (!firstFrame || !secondFrame) throw new Error('Both tied Game Over rows must have frames');
  expect(firstFrame.y).toBeLessThan(secondFrame.y);
  expect(observedFirstSeats).toEqual(['maya', 'maya', 'maya']);
  expect(drawFirst).toBe('maya');
});
