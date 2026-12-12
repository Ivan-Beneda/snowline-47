import { deflateSync, crc32 } from 'node:zlib';
import { width, height } from './ink.mjs';

// Both faces use one palette. This keeps the cap, scarf and coat perfectly
// stable on a dialogue change. The outer stroke is the same plum ink on all
// edges, so reserve 18 alpha levels for antialiasing that stroke.
export function encodePair(pixels) {
  const tones = palette(pixels, 238);
  return pixels.map((p) => png(p, tones));
}

// First split the most variable RGB axis, then refine the centroids together.
// Downweight broad flats slightly to keep the fine brass highlights distinct.
function colorKey(a, i) {
  return ((a[i] >> 2) << 12) + ((a[i + 1] >> 2) << 6) + (a[i + 2] >> 2);
}
function palette(images, count) {
  const hist = new Map();
  for (const a of images)
    for (let i = 0; i < a.length; i += 4) {
      if (a[i + 3] < 246) continue;
      const key = colorKey(a, i);
      let sample = hist.get(key);
      if (!sample) {
        sample = [0, 0, 0, 0, key];
        hist.set(key, sample);
      }
      for (let j = 0; j < 3; j++) sample[j] += a[i + j];
      sample[3]++;
    }
  const points = Array.from(hist.values());
  for (const e of points) {
    for (let j = 0; j < 3; j++) e[j] /= e[3];
    e[3] = Math.sqrt(e[3]) * Math.cbrt(e[3]);
  }
  function group(set) {
    const sum = [0, 0, 0],
      sq = [0, 0, 0];
    let total = 0;
    for (const a of set) {
      const n = a[3];
      total += n;
      for (let j = 0; j < 3; j++) {
        sum[j] += n * a[j];
        sq[j] += n * a[j] * a[j];
      }
    }
    const mean = sum.map((v) => v / total);
    const score = sq.map((v, j) => (v - sum[j] * mean[j]) * [1, 1.3, 0.77][j]);
    const variance = Math.max(...score);
    return { mean, axis: score.indexOf(variance), variance, set };
  }
  const clusters = [group(points)];
  while (clusters.length < count) {
    clusters.sort((a, b) => a.variance - b.variance);
    const { set, axis, mean } = clusters.pop();
    const cut = mean[axis];
    const p = [],
      q = [];
    for (const c of set) (c[axis] < cut ? p : q).push(c);
    clusters.push(group(p), group(q));
  }
  const table = new Uint8Array(1 << 18);
  for (let pass = 0; pass < 4; pass++) {
    const next = clusters.map(() => []);
    for (const p of points) {
      let best = Infinity,
        index = 0;
      for (let i = 0; i < count; i++) {
        const c = clusters[i].mean;
        const r = c[0] - p[0],
          g = c[1] - p[1],
          b = c[2] - p[2];
        const d = r * r + 1.3 * g * g + 0.77 * b * b;
        if (d < best) {
          best = d;
          index = i;
        }
      }
      table[p[4]] = index;
      next[index].push(p);
    }
    for (let i = 0; i < count; i++) if (next[i].length) clusters[i] = group(next[i]);
  }
  return { colors: clusters.map((c) => c.mean.map(Math.round)), table };
}
function word(n) {
  const b = Buffer.alloc(4);
  b.writeUInt32BE(n);
  return b;
}
function chunk(t, d) {
  const payload = Buffer.concat([Buffer.from(t), d]);
  return Buffer.concat([word(d.length), payload, word(crc32(payload))]);
}
function png(a, group) {
  const { colors, table } = group;
  const rows = Buffer.alloc((width + 1) * height);
  const levels = 256 - colors.length;
  for (let y = 0; y < height; y++)
    for (let x = 0; x < width; x++) {
      const i = (y * width + x) * 4;
      rows[y * (width + 1) + x + 1] =
        a[i + 3] < 246 ? Math.round((a[i + 3] * (levels - 1)) / 245) : levels + table[colorKey(a, i)];
    }
  const dark = Array.from({ length: levels }, () => [40, 29, 53]);
  const alpha = Buffer.from(dark.map((_, i) => Math.round((i * 245) / (levels - 1))));
  return Buffer.concat([
    Buffer.from([137, 80, 78, 71, 13, 10, 26, 10]),
    chunk('IHDR', Buffer.concat([word(width), word(height), Buffer.from([8, 3, 0, 0, 0])])),
    chunk('sRGB', Buffer.from([0])),
    chunk('PLTE', Buffer.from(dark.concat(colors).flat())),
    chunk('tRNS', alpha),
    chunk('IDAT', deflateSync(rows, { level: 9 })),
    chunk('IEND', Buffer.alloc(0)),
  ]);
}
