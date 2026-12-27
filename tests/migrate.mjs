import test from 'node:test';
import assert from 'node:assert/strict';
import { join } from 'node:path';
import { readdir } from 'node:fs/promises';
import { chromium } from 'playwright';
import { listen } from '../server.mjs';

const legacy = process.env.SNOWLINE_LEGACY;

// Use a separate localhost origin and disposable browser context. Poll only
// the synthetic climb from this test before closing the original build.
async function onDisk(page, stamps, decisions, minimum) {
  return page.waitForFunction(async ([target, count, revision]) => {
    if (!(await indexedDB.databases()).some(db => db.name === '/userfs')) return false;
    const db = await new Promise((ok, no) => {
      const request = indexedDB.open('/userfs');
      request.onsuccess = () => ok(request.result);
      request.onerror = () => no(request.error);
    });
    try {
      for (const store of db.objectStoreNames) {
        const record = await new Promise((ok, no) => {
          const cursor = db.transaction(store).objectStore(store).openCursor();
          cursor.onerror = () => no(cursor.error);
          cursor.onsuccess = () => {
            const row = cursor.result;
            if (!row) ok(null);
            else if (String(row.key).endsWith('/snowline47.json')) ok(row.value.contents);
            else row.continue();
          };
        });
        if (!record) continue;
        const data = JSON.parse(new TextDecoder().decode(record));
        if (data.journey?.stamps === target && data.journey.choices.length === count
          && (data.revision || 0) >= revision) return true;
      }
      return false;
    } finally { db.close(); }
  }, [stamps, decisions, minimum], {timeout: 95000, polling: 150});
}

test('Snowline 47 · legacy climb, replacement, immediate reload, stale mirror after quota',
  {timeout: 950000, skip: !legacy}, async t => {
    const server = await listen(0);
    t.after(() => server.close());
    const base = 'http://127.0.0.1:' + server.address().port + '/';
    const browser = await chromium.launch({
      channel: process.env.CHANNEL || 'msedge',
      headless: true
    });
    t.after(() => browser.close());
    const context = await browser.newContext({viewport: {width: 772, height: 510}});
    const source = new Set((await readdir(legacy, {withFileTypes: true}))
      .filter(f => f.isFile()).map(f => f.name));
    for (const name of ['index.html','player.js','snowline.js','journey.bin','engine.bin'])
      assert(source.has(name));
    const errors = [];
    async function open(mode) {
      const page = await context.newPage();
      page.setDefaultTimeout(75000);
      page.on('pageerror', e => errors.push(e.message));
      page.on('console', m => {
        if (/SCRIPT ERROR|RuntimeError|^ERROR:/.test(m.text())) errors.push(m.text());
      });
      if (mode === 'legacy') {
        // Serve the original HTML, WASM and game pack under the same test
        // origin. Do not copy, edit or request a public release.
        await page.route(base + '**', async route => {
          const name = new URL(route.request().url()).pathname.slice(1) || 'index.html';
          if (source.has(name)) await route.fulfill({path: join(legacy, name)});
          else await route.fulfill({status: 404, body: ''});
        });
      }
      if (mode === 'quota') await page.addInitScript(() => {
        const original = Storage.prototype.setItem;
        Storage.prototype.setItem = function (key, value) {
          if (key === 'user://snowline47.json') {
            window.refusals = (window.refusals || 0) + 1;
            throw new DOMException('Test quota', 'QuotaExceededError');
          }
          return original.call(this, key, value);
        };
      });
      const flag = (id, value) => page.locator('body[data-'+id+'="'+value+'"]').waitFor({timeout:145000});
      const act = async (id, next) => {
        await page.locator('#actions [data-action="'+id+'"]').click();
        await flag('screen', next);
      };
      const ready = async (saved, stamps) => {
        await flag('ready', true);
        await flag('screen', 'title');
        await flag('saved', saved);
        await flag('stamps', stamps);
        await page.keyboard.press('F2');
        await page.locator('#textBox').waitFor();
      };
      const record = () => page.evaluate(() => JSON.parse(localStorage.getItem('user://snowline47.json')));
      const pledge = async () => {
        await act('stamp', 'stamp');
        await flag('stamps', 1);
        await act('action', 'platform');
        await act('person', 'talk');
        await act('choice0', 'platform');
        await act('door', 'cab');
      };
      await page.goto(base+'?lang=sk', {waitUntil:'domcontentloaded'});
      return {page, flag, act, record, ready, pledge};
    }

    const old = await open('legacy');
    await old.ready(false, 0);
    await old.act('new', 'platform');
    await old.pledge();
    await onDisk(old.page, 1, 1, 0);
    assert.equal(await old.record(), null);
    await old.page.close();

    const update = await open('current');
    await update.ready(true, 1);
    await update.act('continue', 'platform');
    await update.act('door', 'cab');
    await update.act('back', 'platform');
    await update.act('pause', 'pause');
    await update.act('title', 'title');
    await update.act('replace', 'replace');
    await update.act('back', 'title');
    await update.flag('stamps', 1);
    await update.act('replace', 'replace');
    await update.act('confirm', 'platform');
    await update.page.reload({waitUntil:'domcontentloaded'});
    await update.ready(true, 0);
    const empty = await update.record();
    assert.equal(empty.journey.stamps, 0);
    assert(empty.revision > 0);
    await update.page.close();

    const full = await open('quota');
    await full.ready(true, 0);
    await full.act('continue', 'platform');
    await full.pledge();
    await onDisk(full.page, 1, 1, empty.revision+1);
    assert(await full.page.evaluate(() => window.refusals >= 2));
    assert.deepEqual(await full.record(), empty);
    await full.page.close();

    const recovered = await open('current');
    await recovered.ready(true, 1);
    await recovered.act('continue', 'platform');
    await recovered.act('door', 'cab');
    await recovered.act('back', 'platform');
    await recovered.act('pause', 'pause');
    await recovered.act('title', 'title');
    await recovered.act('replace', 'replace');
    await recovered.act('confirm', 'platform');
    const fresh = await recovered.record();
    assert(fresh.revision > empty.revision + 1);
    assert.equal(fresh.journey.stamps, 0);
    await recovered.page.close();
    assert.deepEqual(errors, []);
  });
