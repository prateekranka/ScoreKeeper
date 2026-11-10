import { test } from '@e2e-dev/mobile';
import { expect } from 'e2e';

test('home navigation and dice remain reachable', async ({ app, screen, device }) => {
  await device.installApp();
  await device.openApp('com.icequeen.scorekeeper', {
    relaunch: true,
    launchArguments: ['-in-memory-store', '-unlock-pro', '-force-light-theme'],
  });
  await expect(screen.getByTestId('new_game_button')).toBeVisible();
  await expect(screen.getByText('no games yet')).toBeVisible();
  await app.screenshot('home-empty');
  for (const id of ['tab_home', 'tab_games', 'tab_history', 'tab_stats']) {
    await expect(screen.getByTestId(id)).toBeVisible();
  }
  await screen.getByTestId('tab_stats').tap();
  await expect(screen.getByTestId('add_new_player_button')).toBeVisible();
  await screen.getByTestId('tab_history').tap();
  await expect(screen.getByText('good nights, kept')).toBeVisible();
  await screen.getByTestId('tab_home').tap();
  await screen.getByLabel('roll dice').tap();
  await expect(screen.getByTestId('dice_total')).toBeVisible();
  await expect(screen.getByRole('button', 'roll', { exact: true })).toBeVisible();
  await app.screenshot('dice-sheet');
  await screen.getByRole('button', 'roll', { exact: true }).tap();
  await expect(screen.getByText('no rolls yet')).toBeHidden();
});

test('active game and running timer are shown on home', async ({ app, screen, device }) => {
  await device.openApp('com.icequeen.scorekeeper', {
    relaunch: true,
    launchArguments: ['-in-memory-store', '-unlock-pro', '-force-light-theme', '-break-ui-data'],
  });
  await expect(screen.getByTestId(/^active_game_/).first()).toBeVisible();
  await app.screenshot('home-active');
  await screen.getByLabel('open game timer').tap();
  const start = screen.getByRole('button', 'start', { exact: true });
  await expect(start).toBeVisible();
  await start.tap();
  await screen.getByRole('button', 'done', { exact: true }).tap();
  await expect(screen.getByLabel(/^timer, .* remaining$/)).toBeVisible();
  await app.screenshot('home-timer-running');
});

test('home remains reachable in light and dark landscape', async ({ app, screen, device }) => {
  try {
    await device.setOrientation('landscape-left');
    for (const theme of ['light', 'dark']) {
      await device.openApp('com.icequeen.scorekeeper', {
        relaunch: true,
        launchArguments: ['-in-memory-store', '-unlock-pro', '-themeMode', theme, '-break-ui-data'],
      });
      await expect(screen.getByTestId(/^active_game_/).first()).toBeVisible();
      await expect(screen.getByTestId('tab_home')).toBeVisible();
      await expect(screen.getByLabel('open game timer')).toBeVisible();
      await expect(screen.getByLabel('roll dice')).toBeVisible();
      await app.screenshot(`home-${theme}-landscape`);
    }
  } finally {
    await device.setOrientation('portrait');
  }
});
