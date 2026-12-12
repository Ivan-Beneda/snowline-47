import { test, before, after } from 'node:test';
import assert from 'node:assert/strict';
import { chromium } from 'playwright';
import fs from 'node:fs/promises';
import { join } from 'node:path';

let browser, server, origin;
const screenshots = process.env.QA_SHOTS;
const faults = [];
before(async () => {
  if (process.env.QA_BASE) origin = new URL(process.env.QA_BASE);
  else {
    const { listen } = await import('../server.mjs');
    server = await listen(0);
    origin = new URL('http://127.0.0.1:' + server.address().port + '/');
  }
  if (screenshots) await fs.mkdir(screenshots, { recursive: true });
  browser = await chromium.launch({
    channel: process.env.CHANNEL || 'msedge',
    headless: true,
    args: ['--disable-background-timer-throttling', '--autoplay-policy=no-user-gesture-required'],
  });
});
after(async () => {
  await browser?.close();
  server?.close();
  assert.deepEqual(faults, []);
});

async function player(width = 1130, height = 681, touch = false) {
  const page = await browser.newPage({
    viewport: { width, height },
    deviceScaleFactor: touch ? 2 : 1,
    hasTouch: touch,
  });
  page.setDefaultTimeout(28000);
  page.on('pageerror', (e) => faults.push(e.message.slice(0, 200)));
  page.on('console', (m) => {
    if (/SCRIPT ERROR|^ERROR:|RuntimeError|Uncaught/.test(m.text()))
      faults.push(m.text().slice(0, 200));
  });
  const canvas = page.locator('#canvas');
  const screen = (value, timeout = 24000) =>
    page.locator('body[data-screen="' + value + '"]').waitFor({ timeout });
  const flag = (name, value) => page.locator('body[data-' + name + '="' + value + '"]').waitFor();
  const key = (name) => page.keyboard.press(name);
  const act = async (id, next) => {
    await page.locator('#actions [data-action="' + id + '"]').click();
    if (next) await screen(next);
  };
  const visible = (id) => page.locator('#' + id).isVisible();
  const shot = async (name) => {
    if (!screenshots) return;
    await page.waitForTimeout(330);
    await page.screenshot({ path: join(screenshots, name + '.png'), timeout: 85000 });
  };
  const fit = async () => {
    const result = await canvas.evaluate((c) => [
      c.width,
      c.height,
      innerWidth,
      innerHeight,
      document.documentElement.scrollWidth,
      document.documentElement.scrollHeight,
    ]);
    assert.deepEqual(result, [result[2], result[3], result[2], result[3], result[2], result[3]]);
  };
  const ready = async () => {
    await page.locator('body[data-ready]').waitFor({ timeout: 140000 });
    assert.equal(await page.locator('body').getAttribute('data-ready'), 'true', faults.join(', '));
    await screen('title');
    await fit();
  };
  const url = (lang) => {
    const location = new URL(origin);
    location.searchParams.set('lang', lang);
    return location.href;
  };
  const start = async (lang = 'sk') => {
    await page.goto(url(lang), { waitUntil: 'domcontentloaded', timeout: 85000 });
    await ready();
    await flag('lang', lang);
  };
  return { page, canvas, start, ready, fit, shot, screen, flag, key, act, visible, url };
}

test(
  'text controls, language, ticket, on-foot choices and reload from the last station',
  { timeout: 410000 },
  async (t) => {
    const { page, canvas, start, ready, shot, screen, key, flag, act, visible } = await player();
    t.after(() => page.close());
    await start();
    await shot('title');
    await flag('saved', false);
    assert(await canvas.evaluate((c) => c === document.activeElement));
    await key('Tab');
    assert.equal(await page.evaluate(() => document.activeElement.id), 'readButton');
    await key('Enter');
    await page.waitForSelector('#textBox');
    await act('settings', 'settings');
    await act('language');
    await flag('lang', 'en');
    assert.equal(await page.locator('html').getAttribute('lang'), 'en');
    await act('assist');
    await flag('assisted', false);
    await act('assist');
    await flag('assisted', true);
    await act('mute');
    await flag('muted', true);
    await act('mute');
    await flag('muted', false);
    await act('credits', 'credits');
    assert.match(await page.locator('#summary').innerText(), /AI assistance/);
    await act('back', 'settings');
    await act('back', 'title');
    await act('help', 'help');
    await act('next');
    await page.locator('#current').filter({ hasText: '2 / 4' }).waitFor();
    await act('back', 'title');
    await act('new', 'platform');
    await act('stamp', 'stamp');
    await flag('stamps', 1);
    await act('action', 'platform');
    await act('person', 'talk');
    assert.match(await page.locator('#summary').innerText(), /observatory/);
    await shot('dialogue-text');
    await act('choice0', 'platform');
    await act('door', 'cab');
    await act('action', 'moving');
    await act('drive');
    await flag('power', true);
    await act('brake');
    await flag('power', false);
    await act('drive');
    await flag('power', true);
    await key('Escape');
    assert.equal(await visible('textBox'), false);
    await screen('moving');
    await key('c');
    await flag('view', 1);
    await key('h');
    await screen('panorama');
    await key('h');
    await screen('moving');
    await key('p');
    await screen('pause');
    await shot('pause');
    await page.waitForTimeout(1600);
    await page.reload({ waitUntil: 'domcontentloaded', timeout: 85000 });
    await ready();
    await flag('saved', true);
    await flag('lang', 'sk');
    await flag('stamps', 1);
    await key('Enter');
    await screen('platform');
    await key('3');
    await screen('cab');
    await shot('saved-cab');
    await key('Enter');
    await screen('moving');
    await key('t');
    await flag('power', true);
    await key('F2');
    await page.waitForSelector('#textBox');
    await screen('moving');
    await flag('power', true);
    await act('pause', 'pause');
    await act('restart', 'restart');
    await act('confirm', 'cab');
    await act('back', 'platform');
    await act('pause', 'pause');
    await act('title', 'title');
    await act('replace', 'replace');
    await act('back', 'title');
    await flag('stamps', 1);
    await act('replace', 'replace');
    await act('confirm', 'platform');
    await flag('stamps', 0);
  }
);

test(
  'keyboard drive, bell cues, automatic stop and station report',
  { timeout: 330000 },
  async (t) => {
    const { page, start, shot, screen, key, flag } = await player(983, 620);
    t.after(() => page.close());
    await start('en');
    await key('Enter');
    await screen('platform');
    await key('1');
    await screen('talk');
    await key('2');
    await screen('platform');
    await key('3');
    await screen('cab');
    await key('Enter');
    await screen('moving');
    await key('t');
    await flag('power', true);
    for (const n of [1, 2]) {
      await page.waitForFunction(
        () => document.querySelector('#cue').textContent === 'Ring now.',
        null,
        { timeout: 85000 }
      );
      await key('Space');
      await flag('mail', n);
      if (n === 1) await shot('mail');
    }
    await screen('arrival', 90000);
    await flag('leg', 1);
    assert.match(await page.locator('#current').textContent(), /Brezové/);
    assert.match(await page.locator('#summary').textContent(), /Promise kept/);
    await shot('arrival');
    await key('Enter');
    await screen('platform');
    await key('1');
    await screen('talk');
    assert.match(await page.locator('#current').textContent(), /Ela/);
    await shot('ela');
  }
);

test(
  '320 px portrait, high-density touch, rotation and compact landscape',
  { timeout: 260000 },
  async (t) => {
    const { page, start, shot, screen, fit, flag } = await player(320, 640, true);
    t.after(() => page.close());
    await start('sk');
    const tap = async (x, y, next) => {
      await page.touchscreen.tap(x, y);
      if (next) await screen(next);
    };
    await shot('phone');
    await tap(160, 497, 'platform');
    await tap(266, 605, 'talk');
    await shot('talk-sk');
    await tap(160, 582, 'platform');
    await tap(160, 605, 'cab');
    await shot('cab-sk');
    await tap(221, 526, 'moving');
    await tap(266, 601);
    await flag('power', true);
    await page.setViewportSize({ width: 750, height: 350 });
    await page.waitForFunction(() => document.querySelector('canvas').width === 750);
    await fit();
    await shot('landscape');
    await tap(716, 30, 'pause');
    await page.setViewportSize({ width: 292, height: 500 });
    await page.waitForFunction(() => document.querySelector('canvas').width === 292);
    await fit();
    await shot('narrow-pause');
  }
);

test(
  'visible recovery after a failed engine script, retry launches the real game',
  { timeout: 220000 },
  async (t) => {
    const { page, url, shot, visible, ready } = await player(360, 626);
    t.after(() => page.close());
    await page.route('**/snowline.js', (route) => route.abort(), { times: 1 });
    await page.goto(url('en'), { waitUntil: 'domcontentloaded' });
    await page.locator('body[data-ready=error]').waitFor();
    assert.ok(await visible('retry'));
    assert.ok(await visible('windows'));
    assert.equal(await page.locator('#retry').textContent(), 'Try again');
    assert.equal(
      await page.locator('#windows').getAttribute('href'),
      'https://github.com/Ivan-Beneda/snowline-47/releases/latest'
    );
    await shot('retry');
    await Promise.all([page.waitForEvent('domcontentloaded'), page.locator('#retry').click()]);
    await ready();
  }
);
