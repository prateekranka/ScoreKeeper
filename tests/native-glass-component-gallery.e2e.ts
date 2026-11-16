import { test } from '@e2e-dev/mobile';
import { expect } from 'e2e';
import { execFileSync } from 'node:child_process';
import { captureState } from './handwriting-helpers';

const bundle = 'com.icequeen.scorekeeper';

function contentSize(value?: string): string {
  const udid = process.env.PIPCOUNT_DEVICE;
  if (!udid) throw new Error('PIPCOUNT_DEVICE is required');
  return execFileSync('xcrun', ['simctl', 'ui', udid, 'content_size', ...(value ? [value] : [])], {
    encoding: 'utf8',
    timeout: 10_000,
  }).trim();
}

function appearance(): 'light' | 'dark' {
  const udid = process.env.PIPCOUNT_DEVICE;
  if (!udid) throw new Error('PIPCOUNT_DEVICE is required');
  const value = execFileSync('xcrun', ['simctl', 'ui', udid, 'appearance'], { encoding: 'utf8', timeout: 10_000 }).trim();
  if (value !== 'light' && value !== 'dark') throw new Error(`Unknown simulator appearance: ${value}`);
  return value;
}

test('component gallery supports eight and fifteen seats in both appearances at largest text', { timeout: 600_000 }, async ({ app, screen, device }) => {
  const originalSize = contentSize();
  const originalAppearance = appearance();
  await device.installApp();
  try {
    contentSize('accessibility-extra-extra-extra-large');
    expect(contentSize()).toBe('accessibility-extra-extra-extra-large');
    for (const appearance of ['light', 'dark'] as const) {
      await device.setAppearance(appearance);
      for (const count of [8, 15]) {
        const launchArguments = ['-in-memory-store', '-component-gallery'];
        if (count === 15) launchArguments.push('-gallery-15');
        await device.openApp(bundle, { relaunch: true, launchArguments });
        await expect(screen.getByTestId('component_gallery_title')).toBeVisible();
        for (let seat = 1; seat <= 15; seat++) {
          await expect(screen.getByTestId(`component_gallery_seat_${seat}`)).toBeVisible();
        }
        await captureState(app, `component-gallery-${appearance}-${count}-top`, `Gallery at largest system text with ${count} players in ${appearance}`);
        const bands = screen.getByTestId('component_gallery_bands');
        await screen.scrollUntilVisible(bands);
        const leader = screen.getByLabel(/Alexandria Longname.*rank 1.*score.*1,250.*leading/i);
        await expect(leader).toBeVisible();
        await captureState(app, `component-gallery-${appearance}-${count}-leader`, 'Long name, negative total and leader label');
        await screen.getByTestId('component_gallery_scroll').scrollUntilVisible(screen.getByTestId('component_gallery_end'));
        const last = screen.getByLabel(new RegExp(`Player ${count}.*rank ${count}.*score`, 'i'));
        await bands.scrollUntilVisible(last);
        await expect(last).toBeVisible();
        await captureState(app, `component-gallery-${appearance}-${count}-last`, `Last of ${count} player bands is reachable`);
      }
    }
  } finally {
    contentSize(originalSize);
    await device.setAppearance(originalAppearance);
  }
});
