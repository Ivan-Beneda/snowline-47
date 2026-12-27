import test from 'node:test';
import assert from 'node:assert/strict';
import { readFile } from 'node:fs/promises';
import { chromium } from 'playwright';
import { listen } from '../server.mjs';

// Each stage boots the real release from the same origin. On normal
// shutdown, Godot flushes the asynchronous filesystem before the next page.
// A Playwright storageState() without indexedDB contains the mirror only.
test('Snowline 47 · three tickets, reloads, missing IDB, quota and a damaged slot',
  {timeout: 820000}, async t => {
    const server = await listen(0);
    t.after(() => server.close());
    const base = 'http://127.0.0.1:' + server.address().port + '/';
    const browser = await chromium.launch({
      channel: process.env.CHANNEL || 'msedge',
      headless: true,
      args: ['--enable-unsafe-swiftshader']
    });
    t.after(() => browser.close());
    const viewport = {width: 520, height: 390};
    const context = await browser.newContext({viewport});
    const loader = await readFile(new URL('../dist/www/player.js',import.meta.url), 'utf8');
    assert.equal(loader.split('args: [],').length, 2);
    const errors = [];
    async function run(ctx, stage, restriction = '') {
      const page = await ctx.newPage();
      await page.route(base+'player.js', route => route.fulfill({
        contentType: 'text/javascript',
        body: loader.replace('args: [],', "args:['--audio-driver','Dummy','--','--verify-storage','"+stage+"'],")
      }));
      if (restriction) await page.addInitScript(reason => {
        for (const method of reason === 'blocked' ? ['getItem', 'setItem'] : ['setItem']) {
          const original = Storage.prototype[method];
          Storage.prototype[method] = function (key, ...args) {
            if (String(key).startsWith('user://snowline47-verify')) {
              window.refused = (window.refused || 0) + 1;
              throw new DOMException('Test storage restriction',
                reason === 'quota' ? 'QuotaExceededError' : 'SecurityError');
            }
            return original.call(this, key, ...args);
          };
        }
      }, restriction);
      page.on('console', message => {
        if (message.type() === 'error' || /SCRIPT ERROR|^ERROR:/i.test(message.text()))
          errors.push(message.text());
      });
      page.on('pageerror', error => errors.push(error.message));
      page.on('requestfailed', request => errors.push(request.url()));
      const wait = text => page.waitForEvent('console', {
        predicate: message => message.text().includes(text), timeout: 125000
      });
      const [report, exit] = await Promise.all([
        wait('SNOWLINE storage '), wait('Game closed ('), page.goto(base+'?lang=en')
      ]);
      assert(report.text().includes('storage '+stage+' true'), report.text());
      assert(exit.text().includes('Game closed (0)'), exit.text());
      assert.deepEqual(errors, []);
      if (restriction) assert(await page.evaluate(() => window.refused > 0), restriction);
      await page.close();
    }

    await run(context, 'seed');
    const mirror = await context.storageState();
    const rows = mirror.origins[0].localStorage.filter(r => r.name.startsWith('user://snowline47-verify'));
    assert.equal(rows.length, 3);
    for (const {value} of rows) assert.equal(JSON.parse(value).revision, 1);
    const offline = await browser.newContext({viewport, storageState: mirror});
    await run(offline, 'read');
    await offline.close();
    await run(context, 'read');
    // Simulate older mirror contents after a refused write. Even a usable
    // old mirror must not override a newer, invalidated record on disk.
    await run(context, 'damage', 'quota');
    assert.deepEqual((await context.storageState()).origins[0].localStorage, mirror.origins[0].localStorage);
    await run(context, 'fallback');
    await context.close();

    const limited = await browser.newContext({viewport});
    for (const stage of ['seed', 'read', 'damage', 'fallback']) {
      await run(limited, stage, 'blocked');
    }
    await limited.close();
  });
