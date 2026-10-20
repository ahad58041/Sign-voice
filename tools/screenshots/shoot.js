// Serves a Flutter web build and captures phone-sized screenshots.
// Usage: node shoot.js <buildDir> <outPrefix> [shots]
// shots: comma list of "name:height:scroll" e.g. "top:915:0,mid:915:700,full:2600:0"
const http = require('http');
const fs = require('fs');
const path = require('path');
const puppeteer = require('puppeteer-core');

const [buildDir, outPrefix, shotsArg = 'top:915:0'] = process.argv.slice(2);
const types = {
  '.html': 'text/html', '.js': 'text/javascript', '.mjs': 'text/javascript',
  '.json': 'application/json', '.wasm': 'application/wasm', '.png': 'image/png',
  '.jpg': 'image/jpeg', '.ttf': 'font/ttf', '.otf': 'font/otf', '.css': 'text/css',
  '.symbols': 'text/plain', '.bin': 'application/octet-stream',
};

const server = http.createServer((req, res) => {
  let p = decodeURIComponent(req.url.split('?')[0]);
  if (p === '/') p = '/index.html';
  const file = path.join(buildDir, p);
  fs.readFile(file, (err, data) => {
    if (err) { res.writeHead(404); res.end(); return; }
    res.writeHead(200, { 'Content-Type': types[path.extname(file)] || 'application/octet-stream' });
    res.end(data);
  });
});

const sleep = (ms) => new Promise((r) => setTimeout(r, ms));

server.listen(0, async () => {
  const port = server.address().port;
  const browser = await puppeteer.launch({
    executablePath: 'C:/Program Files/Google/Chrome/Application/chrome.exe',
    headless: true,
    args: ['--no-sandbox', '--force-color-profile=srgb'],
  });
  try {
    for (const spec of shotsArg.split(',')) {
      const [name, height, scroll, clickX, clickY] = spec.split(':');
      const page = await browser.newPage();
      page.on('console', (m) => { if (m.type() === 'error') console.log('console:', m.text()); });
      await page.setViewport({ width: 412, height: Number(height), deviceScaleFactor: 2.625, isMobile: true, hasTouch: false });
      await page.goto(`http://localhost:${port}/`, { waitUntil: 'networkidle0', timeout: 60000 });
      await page.waitForSelector('flutter-view', { timeout: 60000 });
      await sleep(2500);
      if (Number(scroll) > 0) {
        await page.mouse.move(206, Number(height) / 2);
        for (let left = Number(scroll); left > 0; left -= 50) {
          await page.mouse.wheel({ deltaY: Math.min(50, left) });
          await sleep(30);
        }
        await sleep(1200);
      }
      if (clickX) {
        await page.mouse.click(Number(clickX), Number(clickY));
        await sleep(900);
      }
      const out = `${outPrefix}-${name}.png`;
      await page.screenshot({ path: out });
      console.log('saved', out);
      await page.close();
    }
  } finally {
    await browser.close();
    server.close();
  }
});
