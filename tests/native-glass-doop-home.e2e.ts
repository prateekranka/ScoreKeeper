import { test } from '@e2e-dev/mobile';
import { expect, type Screen } from 'e2e';
import { scrollControlAboveTabDock, tapNativeControl } from './handwriting-helpers';

const appearanceArguments = process.env.PIPCOUNT_TEST_THEME === 'dark' ? ['-themeMode', 'dark'] : ['-force-light-theme'];
const textArguments = [
  '-UIPreferredContentSizeCategoryName',
  process.env.PIPCOUNT_TEST_TEXT === 'largest' ? 'UICTContentSizeCategoryAccessibilityXXXL' : 'UICTContentSizeCategoryL',
];

async function openHomeTool(screen: Screen, label: string) {
  const tool = screen.getByLabel(label, { exact: true });
  await scrollControlAboveTabDock(screen, tool, 'tab_home', label);
  await tapNativeControl(screen, tool);
}

test('home navigation and dice remain reachable', async ({ app, screen, device }) => {
  await device.installApp();
  await device.openApp('com.icequeen.scorekeeper', {
    relaunch: true,
    launchArguments: ['-in-memory-store', '-unlock-pro', ...appearanceArguments, ...textArguments],
  });
  await expect(screen.getByTestId('new_game_button')).toBeVisible();
  const empty = screen.getByText('no games yet');
  await screen.getByTestId('home_content_scroll').scrollUntilVisible(empty);
  await expect(empty).toBeVisible();
  await app.screenshot('home-empty');
  for (const id of ['tab_home', 'tab_games', 'tab_you']) {
    await expect(screen.getByTestId(id)).toBeVisible();
  }
  await screen.getByTestId('tab_you').tap();
  await expect(screen.getByTestId('you_history_row')).toBeVisible();
  await app.screenshot('you');
  await screen.getByTestId('you_players_row').tap();
  const addPlayer = screen.getByTestId('add_new_player_button');
  if (!(await addPlayer.isVisible())) await screen.getByTestId('players_content_scroll').scrollUntilVisible(addPlayer);
  await expect(addPlayer).toBeVisible();
  await device.openApp('com.icequeen.scorekeeper', {
    relaunch: true,
    launchArguments: ['-in-memory-store', '-unlock-pro', ...appearanceArguments, ...textArguments],
  });
  await screen.getByTestId('tab_you').tap();
  await screen.getByTestId('you_history_row').tap();
  const history = screen.getByText('good nights, kept');
  if (!(await history.isVisible())) await screen.scrollUntilVisible(history);
  await expect(history).toBeVisible();
  await screen.getByTestId('tab_home').tap();
  await openHomeTool(screen, 'roll dice');
  const total = screen.getByTestId('dice_total');
  if (!(await total.isVisible())) await screen.scrollUntilVisible(total);
  await expect(total).toBeVisible();
  const roll = screen.getByRole('button', 'roll', { exact: true });
  if (!(await roll.isVisible())) await screen.scrollUntilVisible(roll);
  await expect(roll).toBeVisible();
  await app.screenshot('dice-sheet');
  await tapNativeControl(screen, roll);
  await expect(screen.getByText('no rolls yet')).toBeHidden();
});

test('active game and running timer are shown on home', async ({ app, screen, device }) => {
  await device.openApp('com.icequeen.scorekeeper', {
    relaunch: true,
    launchArguments: ['-in-memory-store', '-unlock-pro', ...appearanceArguments, ...textArguments, '-break-ui-data'],
  });
  await expect(screen.getByTestId(/^active_game_/).first()).toBeVisible();
  await app.screenshot('home-active');
  await openHomeTool(screen, 'open game timer');
  const start = screen.getByRole('button', 'start', { exact: true });
  if (!(await start.isVisible())) await screen.scrollUntilVisible(start);
  await tapNativeControl(screen, start);
  await screen.getByRole('button', 'done', { exact: true }).tap();
  const timer = screen.getByLabel(/^timer, .* remaining$/);
  if (!(await timer.isVisible())) await screen.getByTestId('home_content_scroll').scrollUntilVisible(timer);
  await expect(timer).toBeVisible();
  await app.screenshot('home-timer-running');
});

test('home remains reachable in light and dark landscape', async ({ app, screen, device }) => {
  await device.installApp();
  for (const theme of ['light', 'dark']) {
    await device.openApp('com.icequeen.scorekeeper', {
      relaunch: true,
      launchArguments: ['-in-memory-store', '-unlock-pro', '-themeMode', theme, '-break-ui-data'],
    });
    try {
      await device.setOrientation('landscape-left');
      await expect(screen.getByTestId(/^active_game_/).first()).toBeVisible();
      await expect(screen.getByTestId('tab_home', { visible: true }).last()).toBeVisible();
      await expect(screen.getByLabel('open game timer')).toBeVisible();
      await expect(screen.getByLabel('roll dice')).toBeVisible();
      await app.screenshot(`home-${theme}-landscape`);
    } finally {
      await device.setOrientation('portrait');
    }
  }
});
