// Renders every sign of signvoice/assets/signs/sign_demos.json with a VRM
// character into PNG frames, using the installed Chrome in headless mode.
// No npm packages: a small static server (node:http) and the Chrome DevTools
// protocol over Node's built-in WebSocket.
//
//   node tools/avatar/fetch-vendor.mjs            (once: three.js, three-vrm)
//   node tools/avatar/render.mjs <model.vrm> [out-dir]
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
const model = process.argv[2];
const outDir = resolve(process.argv[3] ?? join(here, 'out'));
const chrome = process.env.CHROME ?? 'C:/Program Files/Google/Chrome/Application/chrome.exe';
if (!model) {
  console.error('usage: node tools/avatar/render.mjs <model.vrm> [out-dir]');
  process.exit(2);
}

/** Front view turned a little, like the old drawings (radians). */
const YAW = -0.22;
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
  for (const sign of info.signs) {
    const count = await evaluate(`window.startSign(${JSON.stringify(sign)}, { yaw: ${YAW} })`);
    const dir = join(outDir, sign);
    rmSync(dir, { recursive: true, force: true });
    mkdirSync(dir, { recursive: true });
    for (let i = 0; i < count; i++) {
      const url = await evaluate(`window.renderFrame(${i})`);
      const png = Buffer.from(url.slice(url.indexOf(',') + 1), 'base64');
      writeFileSync(join(dir, `${String(i).padStart(3, '0')}.png`), png);
    }
    console.log(sign, count, 'frames');
  }
} finally {
  ws.close();
  browser.kill();
  server.close();
  setTimeout(() => rmSync(profile, { recursive: true, force: true }), 500);
}
