import type { E2EConfig } from 'e2e';
import { mobile } from '@e2e-dev/mobile';
import { readFileSync } from 'node:fs';
import { homedir } from 'node:os';

// sim-guard: every run uses a shared pool simulator (or a real device), never a
// new simulator. Get one with sim-guard.sh acquire; release it after the run.
function poolDevice(envName: string): string {
  const udid = process.env[envName]?.trim();
  const acquire = `export ${envName}=$(~/.claude/skills/sim-guard/sim-guard.sh acquire | awk '/^ACQUIRED/{print $2}')`;
  if (!udid) {
    throw new Error(`${envName} is not set. Get a pool simulator first:\n  ${acquire}\nNever create or clone a simulator for a run.`);
  }
  if (/^[0-9A-F]{8}-[0-9A-F]{16}$/i.test(udid)) return udid; // physical device
  // GitHub Actions runners are temporary machines that set up their own simulator; the pool is only for local Macs.
  if (process.env.GITHUB_ACTIONS === 'true') return udid;
  let pool: string[] = [];
  try {
    pool = readFileSync(`${homedir()}/.config/sim-guard/pool`, 'utf8')
      .match(/[0-9A-F]{8}(?:-[0-9A-F]{4}){3}-[0-9A-F]{12}/gi) ?? [];
  } catch { /* no pool file: fall through to the error below */ }
  if (!pool.some((p) => p.toUpperCase() === udid.toUpperCase())) {
    throw new Error(`${envName}=${udid} is not a sim-guard pool simulator (pool: ${pool.join(', ') || 'missing'}).\nUse:\n  ${acquire}`);
  }
  return udid;
}

// Runs on a sim-guard pool simulator. This suite never erases an app or device.
export default {
  tests: ['tests/native-glass-*.e2e.ts', 'tests/paywall.e2e.ts', 'tests/native-release-smoke.e2e.ts'],
  targets: [{
    name: 'ios',
    engine: mobile({
      platform: 'ios',
      device: poolDevice('PIPCOUNT_DEVICE'),
      session: process.env.PIPCOUNT_SESSION ?? 'pipcount-release',
      transition: 1200,
      settle: 250,
    }),
    app: {
      bundleId: 'com.icequeen.scorekeeper',
      appPath: process.env.PIPCOUNT_APP ?? '.build/DerivedData/Build/Products/Debug-iphonesimulator/ScoreKeeper.app',
      launchArguments: ['-in-memory-store', '-force-light-theme'],
    },
  }],
  workers: 1,
  retries: 0,
  timeout: 240_000,
  launchTimeout: 120_000,
  actionTimeout: 45_000,
  assertionTimeout: 10_000,
  cleanupTimeout: 60_000,
  cache: 'off',
  trace: 'off',
} satisfies E2EConfig;
