// Read tracks through the browser's parser, the same route as a video player.
import assert from 'node:assert/strict';
import { readFile } from 'node:fs/promises';
import { join } from 'node:path';
import test from 'node:test';
import { chromium } from 'playwright';

test('Red Switch captions line up with the nine cuts in both languages', async (t) => {
  const edge = await chromium.launch({channel: process.env.CHANNEL || 'msedge'});
  t.after(() => edge.close());
  const page = await edge.newPage();
  const tracks = await Promise.all(['sk', 'en'].map((lang) =>
    readFile(new URL('../docs/switch.' + lang + '.vtt', import.meta.url), 'utf8')
  ));
  const parsed = await page.evaluate(async (data) => {
    const player = document.createElement('video');
    document.body.appendChild(player);
    return Promise.all(data.map((body) => new Promise((resolve, reject) => {
      const row = document.createElement('track');
      row.kind = 'captions';
      row.onload = () => resolve(Array.from(row.track.cues, (cue) =>
        [Math.round(cue.startTime * 30), Math.round(cue.endTime * 30), cue.text]
      ));
      row.onerror = () => reject(new Error('Cannot open track'));
      row.src = URL.createObjectURL(new Blob([body], {type:'text/vtt'}));
      player.appendChild(row);
      row.track.mode = 'hidden';
    })));
  }, tracks);
  for (const track of parsed) {
    const cuts = [0,90,178,247,353,453,522,617,705,900];
    assert.equal(track.length, cuts.length - 1);
    track.forEach(([start, end, line], i) => {
      assert.equal(cuts[i], start);
      assert.equal(cuts[i+1], end);
      assert.ok(line.length > 10 && !line.includes('\uFFFD'));
    });
  }
  const folder = process.env.SNOWLINE_MEDIA;
  if (!folder) return;
  for (const [prefix, w, h, seconds] of [['',1600,900,30], ['-loop',1024,576,7.5]]) {
    const bytes = await readFile(join(folder, 'snowline-switch' + prefix + '.mp4'));
    assert.equal(bytes.subarray(0,bytes.indexOf('mdat')).includes('mp4a'), false);
    const dimensions = await page.evaluate(async (raw) => {
      const video = document.createElement('video');
      video.muted = true;
      video.src = 'data:video/mp4;base64,' + raw;
      await new Promise((resolve, reject) => {
        video.onerror = () => reject(new Error('Failed to decode'));
        video.onloadedmetadata = () => { video.currentTime = video.duration - .37; };
        video.onseeked = resolve;
      });
      return [video.videoWidth, video.videoHeight, video.duration];
    }, bytes.toString('base64'));
    assert.deepEqual(dimensions.slice(0,2), [w,h]);
    assert.ok(Math.abs(dimensions[2] - seconds) < .02);
  }
});
