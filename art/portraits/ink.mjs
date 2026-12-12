import { createRequire } from 'node:module';

export const { createCanvas, Path2D, loadImage } = createRequire(import.meta.url)('@napi-rs/canvas');
export const width = 512,
  height = 560;
export const ink = '#281d36',
  cold = '#353454',
  lamp = '#ffe3a1';
const tau = Math.PI * 2;
export function seed(v) {
  return (a = 0, b = 1) => {
    v ^= v << 13;
    v ^= v >>> 17;
    v ^= v << 5;
    return a + (b - a) * ((v >>> 0) / 4294967296);
  };
}

// A shared scale, brush weight and angle of light hold the cast together.
export function studio(g) {
  g.lineJoin = 'round';
  g.lineCap = 'round';
  function fill(color, d, edge, weight = 4) {
    const p = new Path2D(d);
    if (color) {
      g.fillStyle = color;
      g.fill(p);
    }
    if (edge) {
      g.strokeStyle = edge;
      g.lineWidth = weight;
      g.stroke(p);
    }
  }
  function line(color, weight, d) {
    fill(null, d, color, weight);
  }
  function oval(color, x, y, rx, ry = rx, a = 0, edge, weight = 3) {
    g.beginPath();
    g.ellipse(x, y, rx, ry, a, 0, tau);
    if (color) {
      g.fillStyle = color;
      g.fill();
    }
    if (edge) {
      g.lineWidth = weight;
      g.strokeStyle = edge;
      g.stroke();
    }
  }
  function shade(x, y, u, v, ...colors) {
    const q = g.createLinearGradient(x, y, u, v);
    colors.forEach((c, i) => q.addColorStop(i / (colors.length - 1), c));
    return q;
  }
  function halo(color, x, y, rx, ry = rx) {
    g.save();
    g.translate(x, y);
    g.scale(rx, ry);
    const q = g.createRadialGradient(0, 0, 0, 0, 0, 1);
    q.addColorStop(0, color);
    q.addColorStop(1, color.slice(0, 7) + '00');
    g.fillStyle = q;
    g.fillRect(-1, -1, 2, 2);
    g.restore();
  }
  function group(x, y, sx, sy, rotation, fn) {
    g.save();
    g.translate(x, y);
    if (rotation) g.rotate(rotation);
    g.scale(sx, sy);
    fn();
    g.restore();
  }
  function inside(d, fn) {
    g.save();
    g.clip(new Path2D(d));
    fn();
    g.restore();
  }
  function stitch(color, weight, d, dash = [3, 7]) {
    g.save();
    g.setLineDash(dash);
    line(color, weight, d);
    g.restore();
  }
  function star(x, y, r, fillColor = lamp) {
    group(x, y, r, r, 0, () => {
      fill(fillColor, 'M0 -1Q.1 -.13 .82 0Q.1 .12 0 1Q-.1 .12 -.82 0Q-.1 -.12 0 -1Z');
    });
  }
  function brass(x, y, r, shadow = ink) {
    group(x, y, r / 16, r / 16, 0, () => {
      oval(shadow, -1, 2, 18);
      oval(shade(-9, -12, 7, 14, '#dc8046', '#ffdb83', '#a4422e'), 0, 0, 15);
      oval('#7b3836', 0, 1, 11);
      oval(shade(-7, 1, 7, -4, '#a74f31', '#ef9745', '#ffc977'), 0, 0, 9.5);
      line('#fff0a7', 3, 'M-7 -12Q4 -19 13 -7');
      oval('#fff1ac', 4, -4, 3);
      line('#d98843', 2, 'M-8 12Q0 16 7 11');
    });
  }
  function ear(x, y, s, skin, shadow) {
    group(x, y, s, s, -0.18, () => {
      fill(skin, 'M15 -22C-9 -52 -37 -34 -31 -7C-26 24 -7 33 12 27L23 10Z', ink, 4.4);
      fill(shadow, 'M2 -17Q-24 -44 -25 -13C-23 11 -10 15 -7 12Q-21 -10 -6 -11Z');
      line('#873f46', 3.3, 'M-23 -19Q-20 -30 -9 -24Q3 -18 -4 -6Q-8 0 3 6');
      line('#ffcd8b', 3.6, 'M-26 -21Q-24 -33 -14 -31');
      oval('#ffb473', -1, 18, 4, 2);
    });
  }
  function eye(x, y, sx, sy, angle, iris, happy, lash = false) {
    group(x, y, sx, sy, angle, () => {
      const opening = happy
        ? 'M-28 1Q-6 -23 20 -10Q27 -6 28 -1Q7 7 -8 6L-28 3Z'
        : 'M-28 1C-18 -14 -7 -19 10 -16Q24 -14 28 -2C19 13 0 15 -18 9Z';
      fill('#fff2d6', opening);
      inside(opening, () => {
        const u = 7,
          v = happy ? -3 : -2;
        oval(ink, u, v, 14.6, 17);
        oval(iris, u + 1, v + 2, 12.6, 13.7);
        oval(ink, u, v - 2, 9.6, 11.3);
        fill('#30243d66', 'M-30 -22H34V-7Q8 -12 -30 3Z');
        oval('#fffae5', u + 5, v - 5, 4.1);
        oval('#f3b35f', u - 4, v + 9, 1.8);
      });
      fill(
        ink,
        happy
          ? 'M-35 -6Q-29 -2 -22 -8C-5 -23 22 -21 29 -1Q6 -21 -24 3L-29 5Z'
          : 'M-34 -8Q-28 -1 -21 -10C-3 -28 24 -21 30 -1C14 -21 -12 -16 -28 4Z'
      );
      if (lash)
        fill(ink, 'M-22 -8Q-33 -6 -38 -14Q-35 0 -24 1ZM-21 -6Q-27 -12 -26 -18Q-22 -11 -14 -11Z');
      line('#7d3944', 1.8, happy ? 'M-26 5Q-11 0 0 4' : 'M2 12Q16 12 24 6');
    });
  }
  function flecks(x, y, w, h, n, v, c) {
    const r = seed(v);
    for (let i = 0; i < n; i++) oval(c, r(x, x + w), r(y, y + h), r(0.7, 1.8), r(0.65, 1.5));
  }
  function frost(x, y, s = 1) {
    group(x, y, s, s, 0, () => {
      fill('#e5edf5', 'M-11 3L-5 -3L1 -2L5 -6L11 -2L14 0L6 3L-3 2Z');
      line('#fff8d8', 1.8, 'M-4 -1L1 0L5 -4L10 -2');
      oval('#d3dee6', -13, 1, 1.7);
      oval('#e4f6ff', 7, 5, 1.3);
    });
  }
  return {
    g,
    fill,
    oval,
    line,
    shade,
    halo,
    group,
    inside,
    stitch,
    star,
    brass,
    ear,
    eye,
    flecks,
    frost,
  };
}

// Sparse broken fibres follow the cutout. Leave every transparent pixel clear.
export function finish(source, v) {
  const out = createCanvas(width, height);
  const g = out.getContext('2d');
  g.imageSmoothingEnabled = true;
  g.imageSmoothingQuality = 'high';
  g.drawImage(source, 0, 0, width, height);
  const r = seed(v);
  g.globalCompositeOperation = 'source-atop';
  for (let i = 0; i < 5700; i++) {
    const x = r(0, width),
      y = r(0, height);
    g.fillStyle = i % 2 ? '#ffebc814' : '#1c173717';
    g.beginPath();
    g.ellipse(x, y, r(0.3, 1.55), r(0.16, 0.76), -0.7 + r(-0.48, 0.5), 0, tau);
    g.fill();
  }
  g.globalCompositeOperation = 'source-over';
  const img = g.getImageData(0, 0, width, height);
  const a = img.data;
  for (let j = 0; j < a.length; j += 4) {
    const noise = r(-1, 1);
    if (a[j + 3] === 0 || Math.abs(noise) < 0.73) continue;
    const d = Math.round((noise - Math.sign(noise) * 0.73) * 29);
    for (let k = 0; k < 3; k++) a[j + k] += d;
  }
  g.putImageData(img, 0, 0);
  return out;
}
