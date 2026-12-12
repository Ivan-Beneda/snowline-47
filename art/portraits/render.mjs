import { createCanvas, loadImage, studio, finish, width, height } from './ink.mjs';
import { encodePair } from './indexed.mjs';
import { mkdir, readFile, writeFile } from 'node:fs/promises';
import { join, resolve } from 'node:path';
import assert from 'node:assert/strict';

const cast = { ela: 271, milan: 983, nora: 463, jaro: 724 };
const [mode = '--check', ...args] = process.argv.slice(2);
assert.ok(
  ['--proof', '--check', '--export'].includes(mode),
  'Choose --proof DIRECTORY, --check or --export'
);
if (mode === '--proof') assert.ok(args.length, 'Specify a proof directory');
const out =
  mode === '--proof' ? resolve(args.shift()) : resolve(import.meta.dirname, '../../Game/portraits');
const names = args.length ? args : Object.keys(cast);
assert.ok(names.every((n) => Object.hasOwn(cast, n)));
if (mode !== '--check') await mkdir(out, { recursive: true });

async function emit(name, bytes) {
  const filename = join(out, name + '.png');
  let old;
  try {
    old = await readFile(filename);
  } catch (e) {
    if (e.code !== 'ENOENT') throw e;
  }
  if (mode === '--check') assert.ok(old?.equals(bytes), name + ' differs from the drawing');
  else if (!old?.equals(bytes)) await writeFile(filename, bytes);
  assert.ok((await readFile(filename)).equals(bytes), name + ' failed verification');
  return bytes.length;
}
function inspect(c) {
  const a = c.getContext('2d').getImageData(0, 0, width, height).data;
  let left = width,
    right = 0,
    top = height,
    bottom = 0,
    pixels = 0,
    foot = 0;
  for (let y = 0; y < height; y++)
    for (let x = 0; x < width; x++) {
      if (a[(y * width + x) * 4 + 3] < 8) continue;
      pixels++;
      if (y === height - 1) foot++;
      left = Math.min(left, x);
      right = Math.max(right, x);
      top = Math.min(top, y);
      bottom = Math.max(bottom, y);
    }
  return { left, right: width - 1 - right, top, bottom, pixels, foot };
}
const sheet = createCanvas(224 * names.length, 488);
const s = sheet.getContext('2d');
s.imageSmoothingEnabled = true;
s.imageSmoothingQuality = 'high';
for (const [i, name] of names.entries()) {
  const { draw } = await import('./' + name + '.mjs');
  const pair = [];
  for (const happy of [false, true]) {
    const raw = createCanvas(width * 3, height * 3);
    const g = raw.getContext('2d');
    g.scale(3, 3);
    draw(studio(g), happy);
    const image = finish(raw, cast[name]);
    pair.push(image.getContext('2d').getImageData(0, 0, width, height).data);
  }
  const bytes = encodePair(pair);
  for (const [j, buffer] of bytes.entries()) {
    const happy = j === 1;
    const id = name + (happy ? '_happy' : '');
    const decoded = await loadImage(buffer);
    assert.deepEqual([decoded.width, decoded.height], [width, height]);
    const image = createCanvas(width, height);
    image.getContext('2d').drawImage(decoded, 0, 0);
    const m = inspect(image);
    if (mode !== '--proof') {
      assert.ok(
        m.top >= 7 && m.top < 62 && m.left >= 5 && m.right >= 5,
        id + ' needs a clearer silhouette'
      );
      assert.ok(
        m.bottom === height - 1 && m.foot >= 265 && m.pixels > 102000,
        id + ' must extend through the baseline'
      );
    }
    const size = await emit(id, buffer);
    assert.ok(size < 160000, 'Check texture density');
    console.log(id, size + ' bytes', JSON.stringify(m));
    const x = i * 224,
      y = happy ? 244 : 0;
    const bg = s.createLinearGradient(x, y, x + 224, y + 244);
    bg.addColorStop(0, happy ? '#ffde9e' : '#26243f');
    bg.addColorStop(1, happy ? '#b97f58' : '#4c6780');
    s.fillStyle = bg;
    s.fillRect(x, y, 224, 244);
    s.drawImage(image, x + 12, y + 25, 200, 219);
  }
  const [closed, open] = pair;
  let changes = 0,
    edgeChanges = 0;
  for (let i = 0; i < closed.length; i += 4) {
    if (Math.abs(closed[i] - open[i]) > 19) changes++;
    if (Math.abs(closed[i + 3] - open[i + 3]) > 10) {
      // Only Milan's moustache tips lift beyond the facial outline.
      const x = (i / 4) % width,
        y = Math.floor(i / (4 * width));
      assert.ok(
        name === 'milan' && x > 140 && x < 440 && y >= 225 && y < 335,
        'Unexpected silhouette shift'
      );
      edgeChanges++;
    }
  }
  if (mode !== '--proof') {
    assert.ok(changes > 1800, name + ' needs more expressive change');
    assert.ok(edgeChanges < 1500, name + ' changed silhouette across expressions');
  }
  console.log(name, changes, 'expression pixels', edgeChanges, 'silhouette pixels');
}
if (mode === '--proof') await emit('sheet', sheet.toBuffer('image/png'));
