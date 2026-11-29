import { test } from '@e2e-dev/mobile';
import { expect } from 'e2e';
import { captureState, tapNativeControl } from './handwriting-helpers';
import { completeStartedTargetTie, startGameFromHome } from './native-glass-flows';

const bundle = 'com.icequeen.scorekeeper';
const theme = process.env.PIPCOUNT_TEST_THEME === 'dark' ? 'dark' : 'light';
const size = process.env.PIPCOUNT_TEST_TEXT === 'largest' ? 'largest' : 'default';
const argumentsForAppearance = [
  '-in-memory-store',
  '-themeMode', theme,
  '-UIPreferredContentSizeCategoryName',
  size === 'largest' ? 'UICTContentSizeCategoryAccessibilityXXXL' : 'UICTContentSizeCategoryL',
];
const prefix = 'design-' + theme + '-' + size;
const players = ['Maya', 'Leo'] as const;

test('capture Home and You', async ({ app, screen, device }) => {
  await device.installApp();
  await device.openApp(bundle, { relaunch: true, launchArguments: [...argumentsForAppearance, '-unlock-pro'] });
  await device.setOrientation('portrait');
  await expect(screen.getByTestId('new_game_button')).toBeVisible();
  await captureState(app, prefix + '-home', 'Home with no games');
  await tapNativeControl(screen, screen.getByTestId('tab_you'));
  await expect(screen.getByTestId('you_history_row')).toBeVisible();
  await captureState(app, prefix + '-you', 'You before a game');
});

test('capture Add Players, Game settings, Scoreboard, Draw score, and Game over', { timeout: 900_000 }, async ({ app, screen, device }) => {
  await device.installApp();
  await device.openApp(bundle, { relaunch: true, launchArguments: [...argumentsForAppearance, '-unlock-pro'] });
  await device.setOrientation('portrait');
  await startGameFromHome(app, screen, 'generic', players, prefix, { targetScore: '10' });

  const tiedCards = screen.getByTestId(/^deck_player_(maya|leo)$/);
  await expect(tiedCards.first()).toContainText('maya');
  await captureState(app, prefix + '-tied-scoreboard', 'Round one starts with Maya in seat one');
  await completeStartedTargetTie(app, screen, players, prefix, players[0]);
});

test('capture Paywall and component gallery', async ({ app, screen, device }) => {
  await device.installApp();
  await device.openApp(bundle, { relaunch: true, launchArguments: [...argumentsForAppearance, '-exit-offer-seen'] });
  await expect(screen.getByTestId('paywall_main')).toBeVisible();
  const content = screen.getByTestId('paywall_content_scroll');
  const purchase = screen.getByTestId(/^paywall_(?:primary|retry)_button$/);
  if (!(await purchase.isVisible())) await content.scrollUntilVisible(purchase);
  await expect.poll(async () => (await purchase.isVisible()) && (await purchase.isEnabled())).toBe(true);
  const title = screen.getByTestId('paywall_title');
  await content.scrollUntilVisible(title, { direction: 'up' });
  await captureState(app, prefix + '-paywall', 'Main paywall after the store responds');

  await device.setAppearance(theme);
  await device.openApp(bundle, { relaunch: true, launchArguments: [...argumentsForAppearance, '-component-gallery'] });
  await expect(screen.getByTestId('component_gallery_title')).toBeVisible();
  await captureState(app, prefix + '-gallery', 'DEBUG component gallery');
});
