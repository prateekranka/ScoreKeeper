import { test } from '@e2e-dev/mobile';
import { expect } from 'e2e';
import { captureState, tapNativeControl } from './handwriting-helpers';

// Canvas "09 · States and feedback": UndoToast, LoadingState, EmptyState and
// ErrorState in the DEBUG component gallery.
const bundle = 'com.icequeen.scorekeeper';

async function openGallery(screen: any, device: any, largest = false) {
  await device.openApp(bundle, { relaunch: true, launchArguments: ['-in-memory-store', '-component-gallery'] });
  await expect(screen.getByTestId('component_gallery_title')).toBeVisible();
  if (largest) {
    const option = screen.getByTestId('component_gallery_text_size').getByRole('tab', 'Largest text', { exact: true });
    await option.tap();
    await expect(option).toBeSelected();
  }
  await screen.getByTestId('component_gallery_jump').tap();
  const jumpList = screen.getByTestId('component_gallery_jump_list');
  await expect(jumpList).toBeVisible();
  const feedback = screen.getByTestId('component_gallery_open_feedback');
  if (!(await feedback.isVisible())) await jumpList.scrollUntilVisible(feedback);
  await tapNativeControl(screen, feedback);
  await expect(screen.getByTestId('component_gallery_feedback')).toBeVisible();
}

async function scrollTo(screen: any, id: string) {
  const target = screen.getByTestId(id);
  await screen.getByTestId('component_gallery_scroll').scrollUntilVisible(target);
  await expect(target).toBeVisible();
}

test('feedback states render in light and dark at default and largest text', { timeout: 600_000 }, async ({ app, screen, device }) => {
  await device.installApp();
  try {
    for (const size of ['default', 'largest']) {
      for (const appearance of ['light', 'dark'] as const) {
        await device.setAppearance(appearance);
        await openGallery(screen, device, size === 'largest');
        await scrollTo(screen, 'component_gallery_undo_toast');
        await scrollTo(screen, 'component_gallery_loading');
        await captureState(app, `feedback-${appearance}-${size}-toast-loading`, `Undo toast and loading, ${appearance}, text size ${size}`);
        const emptyAction = screen.getByRole('button', 'Start a game', { exact: true });
        if (!(await emptyAction.isVisible())) await screen.getByTestId('component_gallery_scroll').scrollUntilVisible(emptyAction);
        await expect(emptyAction).toBeVisible();
        await captureState(app, `feedback-${appearance}-${size}-empty`, `Empty state, ${appearance}, text size ${size}`);
        await scrollTo(screen, 'error_state_retry');
        await expect(screen.getByText('Could not load games')).toBeVisible();
        await captureState(app, `feedback-${appearance}-${size}-error`, `Error state, ${appearance}, text size ${size}`);
      }
    }
  } finally {
    await device.setAppearance('light');
  }
});

test('undo toast runs undo once and closes by itself', { timeout: 300_000 }, async ({ app, screen, device }) => {
  await device.setAppearance('light');
  await openGallery(screen, device);
  await scrollTo(screen, 'component_gallery_undo_count');
  await expect(screen.getByText('undo taps: 0')).toBeVisible();

  await screen.getByTestId('component_gallery_show_toast').tap();
  await expect(screen.getByTestId('undo_toast')).toBeVisible();
  await captureState(app, 'undo-toast-shown', 'Undo toast after an action');
  await screen.getByTestId('undo_toast_action').last().tap();
  await expect(screen.getByText('undo taps: 1')).toBeVisible();
  await expect(screen.getByTestId('undo_toast')).toBeHidden();

  await screen.getByTestId('component_gallery_show_toast').tap();
  await expect(screen.getByTestId('undo_toast')).toBeVisible();
  await expect(screen.getByTestId('undo_toast')).toBeHidden({ timeout: 12_000 });
  await expect(screen.getByText('undo taps: 1')).toBeVisible();
});
