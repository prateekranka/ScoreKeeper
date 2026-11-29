import { test } from '@e2e-dev/mobile';
import { expect, type Screen } from 'e2e';
import { captureState, tapNativeControl } from './handwriting-helpers';

const bundle = 'com.icequeen.scorekeeper';
const sections = [
  ['colors', 'Colors'],
  ['typography', 'Type and spacing'],
  ['players', 'Player identity'],
  ['controls', 'Surfaces, actions and controls'],
  ['scoring', 'Scoring'],
  ['games', 'Game type tiles'],
  ['navigation', 'Tools, headers and navigation'],
  ['motion', 'Motion'],
  ['onboarding', 'Pip and onboarding'],
  ['feedback', 'Feedback states'],
  ['adaptive', 'Adaptive layout'],
  ['home', 'Home, history and settings'],
  ['purchase', 'Purchase'],
] as const;

async function jumpTo(screen: Screen, section: string) {
  await screen.getByTestId('component_gallery_jump').tap();
  const jumpList = screen.getByTestId('component_gallery_jump_list');
  await expect(jumpList).toBeVisible();
  const target = screen.getByTestId('component_gallery_open_' + section);
  if (!(await target.isVisible())) await jumpList.scrollUntilVisible(target);
  await tapNativeControl(screen, target);
}

for (const appearance of ['light', 'dark'] as const) {
  for (const size of ['default', 'largest'] as const) {
    test('component gallery opens every section in ' + appearance + ' at ' + size + ' text', { timeout: 600_000 }, async ({ app, screen, device }) => {
      await device.installApp();
      await device.setAppearance('light');
      await device.openApp(bundle, {
        relaunch: true,
        launchArguments: ['-in-memory-store', '-component-gallery', '-force-light-theme'],
      });
      await expect(screen.getByTestId('component_gallery_title')).toBeVisible();

      if (appearance === 'dark') {
        const appearanceSwitch = screen.getByTestId('component_gallery_appearance');
        await tapNativeControl(screen, appearanceSwitch.getByRole('switch'));
        await expect(appearanceSwitch).toHaveValue('1');
      }
      const textPicker = screen.getByTestId('component_gallery_text_size');
      const textOption = textPicker.getByRole('tab', size === 'default' ? 'Default text' : 'Largest text', { exact: true });
      if (size === 'largest') await textOption.tap();
      await expect(textOption).toBeSelected();
      await captureState(app, ['component-gallery', appearance, size, 'controls-top'].join('-'), 'Gallery settings');

      for (const [id, title] of sections) {
        await jumpTo(screen, id);
        const identifier = id === 'feedback' ? 'component_gallery_feedback' : 'component_gallery_section_' + id;
        await expect(screen.getByTestId(identifier)).toBeVisible();
        await captureState(app, ['component-gallery', appearance, size, id].join('-'), title + ', ' + appearance + ', ' + size + ' text');
      }
    });
  }
}

test('component gallery reaches one, eight, and fifteen players', { timeout: 480_000 }, async ({ app, screen, device }) => {
  for (const count of [1, 8, 15]) {
    const launchArguments = ['-in-memory-store', '-component-gallery', '-force-light-theme'];
    if (count === 15) launchArguments.push('-gallery-15');
    await device.openApp(bundle, { relaunch: true, launchArguments });
    if (count === 1) {
      const option = screen.getByTestId('component_gallery_player_count').getByRole('tab', '1 player', { exact: true });
      await option.tap();
      await expect(option).toBeSelected();
    }
    await jumpTo(screen, 'players');
    await expect(screen.getByTestId('component_gallery_section_players')).toBeVisible();
    const marks = screen.getByTestId('component_gallery_marks');
    await expect(marks).toBeVisible();
    for (let seat = 1; seat <= 15; seat++) {
      await expect(marks.getByLabel('Seat ' + seat, { exact: true })).toBeVisible();
    }
    await jumpTo(screen, 'scoring');
    await expect(screen.getByTestId('component_gallery_section_scoring')).toBeVisible();
    const bands = screen.getByTestId('component_gallery_bands');
    await expect(bands).toBeVisible();
    const leader = bands.getByLabel(/Alexandria Longname.*rank 1.*total.*1,250.*leading/i);
    await expect(leader).toBeVisible();
    const last = count === 1 ? leader : bands.getByLabel(new RegExp('Player ' + count + '.*rank ' + count + '.*total', 'i'));
    if (!(await last.isVisible())) await bands.scrollUntilVisible(last);
    await expect(last).toBeVisible();
    await captureState(app, 'component-gallery-' + count + '-players', 'Last player is reachable in a stack of ' + count);
  }
});
