import { spawn } from 'node:child_process';
import { mkdir, mkdtemp, readFile, readdir, writeFile } from 'node:fs/promises';
import { createWriteStream } from 'node:fs';
import { isAbsolute, join, resolve, sep } from 'node:path';
import { randomUUID } from 'node:crypto';

const preview = process.argv[2] === '--preview';
const args = process.argv.slice(preview ? 3 : 2);
const outputIndex = args.indexOf('--output');
const inlineOutput = args.find(arg => arg.startsWith('--output='));
await mkdir('.e2e-runs', { recursive: true });
const output = outputIndex >= 0 ? resolve(args[outputIndex + 1]) : inlineOutput
  ? resolve(inlineOutput.slice('--output='.length))
  : await mkdtemp(resolve('.e2e-runs', `${new Date().toISOString().replaceAll(':', '-')}-`));
await mkdir(output, { recursive: true });
if ((await readdir(output)).length) throw new Error(`Use an empty evidence directory: ${output}`);
const runArgs = args.filter((arg, index) =>
  (outputIndex < 0 || (index !== outputIndex && index !== outputIndex + 1)) && !arg.startsWith('--output='));
const env = {
  ...process.env,
  PIPCOUNT_JOURNEY_MANIFEST: join(output, 'manifest.jsonl'),
};
await writeFile(env.PIPCOUNT_JOURNEY_MANIFEST, '', { flag: 'wx' });
if (preview) {
  env.PIPCOUNT_PREVIEW_EVIDENCE = output;
  env.PIPCOUNT_COLLECTION_QA = '1';
  env.PIPCOUNT_COLLECTION_EVIDENCE = output;
  env.PIPCOUNT_JEV_ACCOUNT = `pipcount-offline-${randomUUID()}`;
}
const command = ['--no-install', 'e2e', 'run', ...runArgs, '--output', output,
  ...(!args.includes('--reporter') ? ['--reporter', 'list,markdown'] : []),
  ...(!args.includes('--trace') ? ['--trace', 'retain-on-failure'] : [])];
await writeFile(join(output, 'invocation.json'), JSON.stringify({
  cwd: process.cwd(), command: ['npx', ...command], node: process.version,
  platform: process.platform, device: env.PIPCOUNT_DEVICE, app: env.PIPCOUNT_APP,
  preview, collectionQA: preview, foldDisabled: env.PIPCOUNT_NO_FOLD === '1',
}, null, 2));
console.log(`E2E evidence: ${output}`);
const log = createWriteStream(join(output, 'runner.log'), { flags: 'wx' });
const child = spawn('npx', command, { env, stdio: ['inherit', 'pipe', 'pipe'] });
child.stdout.on('data', data => { process.stdout.write(data); log.write(data); });
child.stderr.on('data', data => { process.stderr.write(data); log.write(data); });
for (const signal of ['SIGINT', 'SIGTERM']) process.on(signal, () => child.kill(signal));
const outcome = await new Promise((accept, reject) => {
  child.on('error', reject);
  child.on('close', (code, signal) => accept({ code, signal }));
});
await new Promise((accept, reject) => { log.on('error', reject); log.end(accept); });
await writeFile(join(output, 'exit.json'), JSON.stringify(outcome, null, 2));
const report = JSON.parse(await readFile(join(output, 'report.json'), 'utf8')).run;
const files = [];
async function collect(directory) {
  for (const entry of await readdir(directory, { withFileTypes: true })) {
    const file = join(directory, entry.name);
    if (entry.isDirectory()) await collect(file);
    else files.push(file);
  }
}
await collect(output);
const manifest = (await readFile(env.PIPCOUNT_JOURNEY_MANIFEST, 'utf8')).trim();
for (const line of manifest ? manifest.split('\n') : []) {
  const { artifact } = JSON.parse(line);
  if (typeof artifact !== 'string' || artifact.split(/[\\/]/).includes('..')) {
    throw new Error('Capture manifest has an invalid screenshot path');
  }
  const suffix = sep + artifact.split(/[\\/]/).join(sep);
  const matches = files.filter(file => isAbsolute(artifact) ? file === artifact : file.endsWith(suffix));
  if (!matches.length) throw new Error(`Capture screenshot is missing: ${artifact}`);
}
const pngs = files.filter(file => file.endsWith('.png'));
if (!pngs.length) throw new Error(`No screenshots saved: ${output}`);
for (const file of pngs) {
  const png = await readFile(file);
  if (!png.subarray(0, 8).equals(Buffer.from('89504e470d0a1a0a', 'hex'))) {
    throw new Error(`Invalid screenshot: ${file}`);
  }
}
if (outcome.code !== 0 && report.results?.length && !files.some(file => file.endsWith('trace.md'))) {
  throw new Error(`No failure trace saved: ${output}`);
}
process.exitCode = outcome.code ?? 1;
