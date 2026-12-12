// Renders every sign of signvoice/assets/signs/sign_demos.json with a VRM
// character into PNG frames, using the installed Chrome in headless mode.
// No npm packages: a small static server (node:http) and the Chrome DevTools
// protocol over Node's built-in WebSocket.
//
//   node tools/avatar/fetch-vendor.mjs            (once: three.js, three-vrm)
//   node tools/avatar/render.mjs <model.vrm> [out-dir] [--angles N] [--signs a,b]
//   py -3 tools/avatar/pack.py [out-dir]          (frames -> app assets)
//
// The server only serves this folder, the sign recordings and the one
// model file given on the command line.

import { spawn } from 'node:child_process';
import { mkdirSync, readFileSync, writeFileSync, mkdtempSync, rmSync } from 'node:fs';
import { createServer } from 'node:http';
import { tmpdir } from 'node:os';
import { dirname, extname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

const here = dirname(fileURLToPath(import.meta.url));
const root = resolve(here, '../..');
const args = process.argv.slice(2);
const option = (name) => {
  const i = args.indexOf(name);
  if (i < 0) return undefined;
  const value = args[i + 1];
  args.splice(i, 2);
  return value;
};
/** Views round the signer, evenly spaced; view 0 is the front. */
const ANGLES = Number(option('--angles') ?? 12);
const only = option('--signs')?.split(',');
/** Also report how far the resting elbow and wrist move between frames. */
const probe = args.includes('--probe');
if (probe) args.splice(args.indexOf('--probe'), 1);
const model = args[0];
const outDir = resolve(args[1] ?? join(here, 'out'));
const chrome = process.env.CHROME ?? 'C:/Program Files/Google/Chrome/Application/chrome.exe';
if (!model) {
  console.error('usage: node tools/avatar/render.mjs <model.vrm> [out-dir]');
  process.exit(2);
}

/** The front view is turned a little, which shows the hands better. */
const FRONT_YAW = -0.22;
const yawOf = (k) => FRONT_YAW + (2 * Math.PI * k) / ANGLES;
/** Slight smile (VRM "happy" expression weight). */
const SMILE = 0.12;

const types = { '.html': 'text/html', '.js': 'text/javascript', '.json': 'application/json' };
const server = createServer((req, res) => {
  const path = decodeURIComponent(new URL(req.url, 'http://x').pathname);
  let file;
  if (path === '/model.vrm') file = resolve(model);
  else if (path === '/demos.json') file = join(root, 'signvoice/assets/signs/sign_demos.json');
  else file = join(here, path);
  if (!file.startsWith(here) && file !== resolve(model) && !file.endsWith('sign_demos.json')) {
    res.writeHead(403).end();
    return;
  }
  try {
    const body = readFileSync(file);
    res.writeHead(200, { 'content-type': types[extname(file)] ?? 'application/octet-stream' });
    res.end(body);
  } catch {
    res.writeHead(404).end();
  }
});
await new Promise((ok) => server.listen(0, '127.0.0.1', ok));
const port = server.address().port;

const profile = mkdtempSync(join(tmpdir(), 'signvoice-avatar-'));
const browser = spawn(chrome, [
  '--headless=new',
  '--remote-debugging-port=0',
  `--user-data-dir=${profile}`,
  '--no-first-run',
  '--enable-webgl',
  '--ignore-gpu-blocklist',
  'about:blank',
], { stdio: ['ignore', 'ignore', 'pipe'] });

const wsUrl = await new Promise((ok, fail) => {
  let log = '';
  browser.stderr.on('data', (d) => {
    log += d;
    const m = /DevTools listening on (ws:\/\/\S+)/.exec(log);
    if (m) ok(m[1]);
  });
  browser.on('exit', () => fail(new Error(`Chrome exited:\n${log}`)));
});

const debugPort = new URL(wsUrl).port;
const targets = await (await fetch(`http://127.0.0.1:${debugPort}/json/list`)).json();
const page = targets.find((t) => t.type === 'page');
const ws = new WebSocket(page.webSocketDebuggerUrl);
await new Promise((ok) => ws.addEventListener('open', ok, { once: true }));

let nextId = 1;
const pending = new Map();
ws.addEventListener('message', (event) => {
  const msg = JSON.parse(event.data);
  if (msg.id && pending.has(msg.id)) {
    pending.get(msg.id)(msg);
    pending.delete(msg.id);
  }
});
function send(method, params = {}) {
  const id = nextId++;
  ws.send(JSON.stringify({ id, method, params }));
  return new Promise((ok) => pending.set(id, ok));
}
async function evaluate(expression) {
  const msg = await send('Runtime.evaluate', {
    expression,
    awaitPromise: true,
    returnByValue: true,
  });
  const result = msg.result;
  if (result?.exceptionDetails) {
    throw new Error(JSON.stringify(result.exceptionDetails, null, 1));
  }
  return result?.result?.value;
}

try {
  await send('Runtime.enable');
  await send('Page.enable');
  await send('Page.navigate', { url: `http://127.0.0.1:${port}/render.html` });
  // Wait for the module script to define setup().
  for (let i = 0; i < 100 && (await evaluate('typeof window.setup')) !== 'function'; i++) {
    await new Promise((r) => setTimeout(r, 100));
  }
  const info = await evaluate(`window.setup({ smile: ${SMILE} })`);
  console.log('model loaded;', info.signs.length, 'signs at', info.fps, 'fps');
  for (const sign of info.signs.filter((s) => !only || only.includes(s))) {
    rmSync(join(outDir, sign), { recursive: true, force: true });
    for (let k = 0; k < ANGLES; k++) {
      const count = await evaluate(
        `window.startSign(${JSON.stringify(sign)}, { yaw: ${yawOf(k)} })`,
      );
      const dir = join(outDir, sign, `a${String(k).padStart(2, '0')}`);
      mkdirSync(dir, { recursive: true });
      let last = null;
      let jump = 0;
      const signing = [];
      for (let i = 0; i < count; i++) {
        const url = await evaluate(`window.renderFrame(${i})`);
        const png = Buffer.from(url.slice(url.indexOf(',') + 1), 'base64');
        writeFileSync(join(dir, `${String(i).padStart(3, '0')}.png`), png);
        if (probe) {
          const now = await evaluate('window.restArmOnScreen()');
          if (last) {
            for (const name of Object.keys(now)) {
              const d = Math.hypot(now[name][0] - last[name][0], now[name][1] - last[name][1]);
              jump = Math.max(jump, d);
            }
          }
          last = now;
          signing.push(await evaluate("window.restArmOnScreen(['rightLowerArm', 'rightHand'])"));
        }
      }
      // Signing arm: biggest change of step between frames (a jerk spikes),
      // counted round the loop too, since the clip plays over and over:
      // the step from the last frame into the first must fit in.
      let accel = 0;
      let seam = 0;
      const n = signing.length;
      for (let i = 0; i < n; i++) {
        const [a, b, c] = [signing[i], signing[(i + 1) % n], signing[(i + 2) % n]];
        for (const name of Object.keys(a)) {
          const d = Math.hypot(c[name][0] - 2 * b[name][0] + a[name][0], c[name][1] - 2 * b[name][1] + a[name][1]);
          accel = Math.max(accel, d);
          if (i >= n - 2) seam = Math.max(seam, d);
        }
      }
      const extra = probe
        ? `, resting arm moves at most ${jump.toFixed(2)} px a frame,` +
          ` signing arm changes speed by at most ${accel.toFixed(1)} px a frame` +
          ` (${seam.toFixed(1)} across the loop)`
        : '';
      console.log(sign, 'view', k, count, `frames${extra}`);
    }
  }
} finally {
  ws.close();
  const exited = new Promise((ok) => browser.once('exit', ok));
  browser.kill();
  server.close();
  await exited;
  // Chrome can hold its profile for a moment after exiting.
  try {
    rmSync(profile, { recursive: true, force: true, maxRetries: 10, retryDelay: 200 });
  } catch {
    console.warn(`Could not remove ${profile}; delete it by hand.`);
  }
}
