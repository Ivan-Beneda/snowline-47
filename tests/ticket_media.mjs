import test from 'node:test';
import assert from 'node:assert/strict';
import { mkdir, readFile } from 'node:fs/promises';
import { join } from 'node:path';
import { chromium } from 'playwright';
import { listen } from '../server.mjs';

const media = process.env.SNOWLINE_MEDIA;
const folder = process.env.QA_SHOTS;

async function session(t) {
  const edge = await chromium.launch({ channel: process.env.CHANNEL || 'msedge' });
  const server = await listen();
  t.after(() => edge.close());
  t.after(() => server.close());
  if (folder) await mkdir(folder, { recursive: true });
  const page = await edge.newPage({ viewport: { width: 1280, height: 720 } });
  page.setDefaultTimeout(75000);
  return { page, base: 'http://127.0.0.1:' + server.address().port + '/' };
}

async function shot(page, name) {
  if (folder) await page.screenshot({path:join(folder, name + '.png')});
}

test('Printed loading ticket, keyboard choices, settings and switch shortcut',
  {timeout: 260000}, async t => {
    const { page, base } = await session(t);
    const errors = [];
    page.on('pageerror', e => errors.push(e.message));
    page.on('console', m => {
      if (/SCRIPT ERROR|RuntimeError|^ERROR:/.test(m.text())) errors.push(m.text());
    });
    let open;
    const queue = new Promise(resolve => { open = resolve; });
    await page.route(base + 'snowline.js', async route => {
      await queue;
      await route.continue();
    });
    try {
      await page.goto(base+'?lang=en',{waitUntil:'domcontentloaded'});
      await page.locator('#board').waitFor();
      await page.evaluate(() => document.fonts.ready);
      for (const [width, height] of [[320,640],[750,350],[1280,720]]) {
        await page.setViewportSize({width,height});
        const rect = await page.locator('#board').boundingBox();
        assert(rect.y >= -.5 && rect.x >= -.5 && rect.y + rect.height <= height+.5);
        assert(rect.x + rect.width <= width+.5);
        assert.equal(await page.locator('#fare').textContent(), 'Travel ticket');
        assert.equal(await page.locator('progress').getAttribute('aria-labelledby'), 'status');
        assert.equal(await page.locator('.rail i').count(),5);
        await shot(page,'load-'+width);
      }
    } finally { open(); }
    const key = value => page.keyboard.press(value);
    const screen = name => page.locator('body[data-screen="'+name+'"]').waitFor();
    await page.locator('body[data-ready="true"]').waitFor({ timeout: 115000 });
    await screen('title');
    await key('ArrowDown');
    await key('ArrowRight');
    await key('ArrowRight');
    await key('ArrowRight');
    await key('Enter');
    await screen('settings');
    await key('F2');
    await page.locator('#textBox').waitFor();
    await page.locator('[data-action="calm"]').click();
    await page.locator('[data-action="calm"]').filter({hasText:/ON/}).waitFor();
    await shot(page,'reader-calm');
    await key('Escape');
    await key('Escape');
    await screen('title');
    await key('n');
    await screen('brief');
    await page.waitForTimeout(330);
    await shot(page,'offer');
    await key('Escape');
    await key('Enter');
    await screen('platform');
    await key('2');
    await screen('stamp');
    await page.waitForTimeout(330);
    await shot(page,'stamp');
    assert.deepEqual(errors,[]);
  }
);

test('Full game films play with Slovak and English descriptions at the chosen scenes',
  {timeout: 370000, skip: !media}, async t => {
    const { page, base } = await session(t);
    await page.route(base+'projection', route=>route.fulfill({
      contentType:'text/html',
      body:'<!doctype html><meta charset="utf-8"><style>body{margin:0}video{display:block;width:100vw;height:100vh}</style><video muted playsinline></video>'
    }));
    await page.goto(base+'projection');
    for (const [stem,source,duration,time] of [
      ['snowline-47','film',59,21.8], ['snowline-dawn','dawn',24,15.7], ['snowline-switch','switch',30,19.5]
    ]) {
      const file = join(media, stem+'.mp4');
      const movie = await readFile(file);
      const header = movie.subarray(0,movie.indexOf('mdat'));
      assert(header.includes('moov'));
      assert.equal(header.includes('mp4a'),stem!=='snowline-switch');
      for (const lang of ['sk','en']) {
        const body = await readFile(new URL('../docs/'+source+'.'+lang+'.vtt',import.meta.url));
        const cues = await page.evaluate(async ({movie,lang,text,time}) => {
          const el = document.querySelector('video');
          if (el.src) URL.revokeObjectURL(el.src);
          el.replaceChildren();
          const bytes = Uint8Array.fromBase64 ? Uint8Array.fromBase64(movie) : Uint8Array.from(atob(movie), c => c.charCodeAt(0));
          el.src = URL.createObjectURL(new Blob([bytes],{type:'video/mp4'}));
          const captions = document.createElement('track');
          captions.kind = 'captions';
          captions.srclang = lang;
          const ready = new Promise((ok,no) => {
            captions.onerror = () => no(new Error('Invalid captions'));
            captions.onload = () => ok();
          });
          captions.src = URL.createObjectURL(new Blob([text],{type:'text/vtt'}));
          el.append(captions);
          captions.track.mode='showing';
          await ready;
          await el.play();
          el.pause();
          const seek = new Promise(ok => el.onseeked = ok);
          el.currentTime=time;
          await seek;
          await new Promise(ok => requestAnimationFrame(() => requestAnimationFrame(ok)));
          const track = captions.track;
          const list = Array.from(track.cues);
          const active=track.activeCues[0];
          URL.revokeObjectURL(captions.src);
          return {
            seconds:el.duration, width:el.videoWidth, height:el.videoHeight,
            count:list.length, end:list.at(-1).endTime, text:active?.text, line:active?.line,
            valid:list.every((c,i) => c.startTime < c.endTime &&
              (i===0 || list[i-1].endTime<=c.startTime) && c.text.trim().length && !c.text.includes('\uFFFD'))
          };
        },{movie:movie.toString('base64'),lang,text:body.toString('utf8'),time});
        assert(Math.abs(cues.seconds-duration)<.06);
        assert(cues.end<=duration+.01 && cues.valid);
        assert(cues.text && cues.count>5);
        assert.equal(cues.width*9,cues.height*16);
        if (stem==='snowline-47') assert.equal(cues.line,9);
        await shot(page,stem+'-'+lang);
        console.log(stem,lang,cues.width,cues.height,cues.seconds,cues.count);
      }
    }
  }
);
