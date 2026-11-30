import { test } from '@e2e-dev/mobile';
import { expect } from 'e2e';
import { execFileSync } from 'node:child_process';
import { captureState, drawSeven, tapNativeControl, visibleDeckPlayer } from './handwriting-helpers';

// Step 3: the Scoreboard scoring flow from the Doop canvas (Scoreboard, Draw
// Score, Type It, Could Not Read, Round Saved · Rank Shift, UndoToast), in
// light and dark, at the default and the largest text size.
const bundle = 'com.icequeen.scorekeeper';
const players = ['maya', 'leo'] as const;

function simctl(...args: string[]): string {
  const udid = process.env.PIPCOUNT_DEVICE;
  if (!udid) throw new Error('PIPCOUNT_DEVICE is required');
  return execFileSync('xcrun', ['simctl', ...args.map((arg) => (arg === 'DEVICE' ? udid : arg))], {
    encoding: 'utf8',
    timeout: 15_000,
  }).trim();
}

/** At the largest text the sheet scrolls: bring the control on screen first. */
async function tapId(screen: any, id: string) {
  const target = screen.getByTestId(id);
  // Swipe on the lower part of the sheet (buttons), never on the drawing pad,
  // which takes the touch as ink.
  for (let attempt = 0; attempt < 6 && !(await target.isVisible()); attempt += 1) {
    const sheet = await screen.getByTestId('round_entry_sheet').boundingBox();
    if (!sheet) break;
    const x = sheet.x + sheet.width * 0.5;
    await screen.swipe({ from: { x, y: sheet.y + sheet.height - 40 }, to: { x, y: sheet.y + sheet.height * 0.55 } });
  }
  await tapNativeControl(screen, target);
}

async function typeScore(screen: any, player: string, value: number) {
  await tapId(screen, 'deck_type_score_button');
  await expect(screen.getByTestId('deck_manual_value')).toBeVisible();
  for (const digit of String(value)) await tapId(screen, `deck_key_${digit}`);
  await expect(screen.getByTestId('deck_manual_value')).toHaveValue(String(value));
}

test('scoreboard scoring flow matches the canvas states', { timeout: 1_800_000 }, async ({ app, screen, device }) => {
  const originalSize = simctl('ui', 'DEVICE', 'content_size');
  await device.installApp();
  try {
    for (const size of ['large', 'accessibility-extra-extra-extra-large']) {
      simctl('ui', 'DEVICE', 'content_size', size);
      for (const theme of ['light', 'dark'] as const) {
        const tag = `${theme}-${size === 'large' ? 'default' : 'largest'}`;
        await device.setAppearance(theme);
        await device.openApp(bundle, {
          relaunch: true,
          launchArguments: ['-in-memory-store', '-unlock-pro', '-themeMode', theme, '-break-ui-data'],
        });
        await screen.getByTestId(/^active_game_/).first().tap();
        await expect(screen.getByTestId('inline_round_heading')).toBeVisible();
        const round = Number(((await screen.getByTestId('inline_round_heading').textContent()) ?? '').replace(/\D/g, ''));
        await captureState(app, `step3-${tag}-01-scoreboard`, `Scoreboard, ${tag}`);

        // Draw score sheet for the first player in standings order.
        await tapNativeControl(screen, screen.getByTestId('submit_round_button').last());
        await expect(screen.getByTestId('round_entry_sheet')).toBeVisible();
        const first = await visibleDeckPlayer(screen, players);
        const second = players.find((name) => name !== first)!;
        await captureState(app, `step3-${tag}-02-draw-blank`, `Draw score sheet, blank, ${first}, ${tag}`);

        await drawSeven(screen);
        await tapId(screen, 'recognize_score_button');
        const confirm = screen.getByTestId(`deck_accept_${first}`);
        await expect(confirm).toBeVisible();
        await expect(confirm).toHaveAccessibleName('Use 7');
        await captureState(app, `step3-${tag}-03-draw-confirm`, `Draw score sheet, "7?" confirm, ${tag}`);
        await tapId(screen, `deck_retry_${first}`);

        // Could not read: a leading minus stroke before a digit is refused
        // by ScoreRecognizer (signed scores use the minus button).
        const canvas = screen.getByTestId('score_writing_canvas');
        const frame = await canvas.boundingBox();
        if (frame) {
          await screen.swipe({
            from: { x: frame.x + frame.width * 0.2, y: frame.y + frame.height * 0.5 },
            to: { x: frame.x + frame.width * 0.4, y: frame.y + frame.height * 0.5 },
          });
          await screen.swipe({
            from: { x: frame.x + frame.width * 0.6, y: frame.y + frame.height * 0.2 },
            to: { x: frame.x + frame.width * 0.6, y: frame.y + frame.height * 0.8 },
          });
          await tapId(screen, 'recognize_score_button');
          if (await screen.getByTestId('deck_invalid_value').isVisible()) {
            await captureState(app, `step3-${tag}-04-could-not-read`, `Could not read, ${tag}`);
          } else if (await screen.getByTestId(`deck_accept_${first}`).isVisible()) {
            await tapId(screen, `deck_retry_${first}`);
          }
        }

        await typeScore(screen, first, 27);
        await captureState(app, `step3-${tag}-05-type-it`, `Type it, 27, ${tag}`);
        await tapId(screen, `deck_manual_use_${first}`);
        await expect(screen.getByLabel(`Drawing area for ${second}'s score`, { exact: true })).toBeVisible();
        await typeScore(screen, second, 5);
        await tapId(screen, `deck_manual_use_${second}`);
        await expect(screen.getByTestId('round_entry_sheet')).toBeHidden();
        await captureState(app, `step3-${tag}-06-scoreboard-entered`, `Scoreboard, both scores entered, ${tag}`);

        // Save round → Round saved · rank shift → back to the scoreboard.
        await tapNativeControl(screen, screen.getByTestId('submit_round_button').last());
        const saved = screen.getByTestId('round_saved_screen');
        await expect(saved).toBeVisible();
        await captureState(app, `step3-${tag}-07-round-saved`, `Round saved, moving, ${tag}`);
        await tapNativeControl(screen, screen.getByTestId(/^round_saved_card_/).first());
        if (await saved.isVisible()) {
          await captureState(app, `step3-${tag}-08-round-saved-settled`, `Round saved, settled, ${tag}`);
          await tapNativeControl(screen, screen.getByTestId(/^round_saved_card_/).first());
        }
        await expect(saved).toBeHidden();
        await expect(screen.getByLabel(`Round ${round + 1} running totals`, { exact: true })).toBeVisible();
        await captureState(app, `step3-${tag}-09-scoreboard-after`, `Scoreboard after the save, ${tag}`);

        // Undo: the round goes at once, the toast can bring it back.
        const firstTotal = await screen.getByTestId(`running_total_${first}`).textContent();
        await tapNativeControl(screen, screen.getByTestId('undo_last_round_button'));
        await expect(screen.getByTestId('undo_toast')).toBeVisible();
        await expect(screen.getByLabel(`Round ${round} running totals`, { exact: true })).toBeVisible();
        await captureState(app, `step3-${tag}-10-undo-toast`, `Round removed · Undo, ${tag}`);
        await tapNativeControl(screen, screen.getByTestId('undo_toast_action'));
        await expect(screen.getByLabel(`Round ${round + 1} running totals`, { exact: true })).toBeVisible();
        await expect(screen.getByTestId(`running_total_${first}`)).toHaveText(firstTotal ?? '');
      }
    }
  } finally {
    simctl('ui', 'DEVICE', 'content_size', originalSize);
    await device.setAppearance('light');
  }
});

test('round saved settles at once with Reduce Motion', { timeout: 600_000 }, async ({ app, screen, device }) => {
  const set = (on: boolean) =>
    simctl('spawn', 'DEVICE', 'defaults', 'write', 'com.apple.Accessibility', 'ReduceMotionEnabled', '-bool', on ? 'YES' : 'NO');
  await device.installApp();
  set(true);
  try {
    await device.setAppearance('light');
    await device.openApp(bundle, {
      relaunch: true,
      launchArguments: ['-in-memory-store', '-unlock-pro', '-themeMode', 'light', '-break-ui-data'],
    });
    await screen.getByTestId(/^active_game_/).first().tap();
    await tapNativeControl(screen, screen.getByTestId('submit_round_button').last());
    const first = await visibleDeckPlayer(screen, players);
    const second = players.find((name) => name !== first)!;
    await typeScore(screen, first, 3);
    await tapId(screen, `deck_manual_use_${first}`);
    await typeScore(screen, second, 40);
    await tapId(screen, `deck_manual_use_${second}`);
    await tapNativeControl(screen, screen.getByTestId('submit_round_button').last());
    const saved = screen.getByTestId('round_saved_screen');
    await expect(saved).toBeVisible();
    await expect(screen.getByText('tap a card to go back', { exact: true })).toBeVisible();
    await captureState(app, 'step3-reduce-motion-round-saved', 'Round saved with Reduce Motion: settled at once, rank change shown');
    await tapNativeControl(screen, screen.getByTestId(/^round_saved_card_/).first());
    await expect(saved).toBeHidden();
  } finally {
    set(false);
  }
});
