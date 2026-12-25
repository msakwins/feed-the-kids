// Steps in water: node tools/make_water.mjs
// assets/sounds/squish_1..4: hundreds of tiny drops at once, then a few that fall back. The game plays them louder when the cook is faster.
import fs from 'node:fs';
import { R, TAU, E, rnd, rng, bq, mix, reseed, peak } from './sound_kit.mjs';

const EVERY = 0.64; // seconds between two steps while they are made
const LONG = 0.46;
const FEET = [1, 1.12, 0.93, 1.05]; // each step is a little higher or lower
const LOUDEST = -23.2; // dB, for the four together
// How strong each height is (dB): light, almost nothing low
const HEIGHTS = [90, 150, 250, 400, 630, 1000, 1600, 2500, 4000, 6300, 10000];
const WATER = [-34, -28, -20, -12, -6, -1, 0, -1, -6, -12, -20];

/** `n` tiny drops between `low` and `high`, more and more until `top` (0 to 1), then fewer. */
function drops(out, at, seconds, n, low, high, gain, top) {
  for (let k = 0; k < n; k++) {
    const u = rnd(), swell = u < top ? (u / top) ** 1.5 : ((1 - u) / (1 - top)) ** 1.8;
    const hz = low * (high / low) ** rnd(), fade = rng(0.002, 0.008) * (1500 / hz) ** 0.4;
    const start = ((at + u * seconds) * R) | 0, strong = gain * (1 - rnd()) ** -0.3 * 0.35 * swell;
    let turn = rnd() * 6;
    for (let i = 0; i < fade * R * 6 && start + i < out.length; i++) {
      turn += TAU * hz * (1 + i / R * 12) / R;
      out[start + i] += strong * Math.sin(turn) * Math.min(1, i / 40) * Math.exp(-i / R / fade);
    }
  }
}

const power = (x) => x.reduce((sum, v) => sum + v * v, 0);

/** Weighs each height again until it is as strong as `wanted`. */
function weighed(x, wanted) {
  const bands = HEIGHTS.map((hz) => bq(bq(x, 'band', hz, 1.5), 'band', hz, 1.5)), gains = HEIGHTS.map(() => 1);
  let out;
  for (let k = 0; k < 12; k++) {
    out = E(x.length / R);
    bands.forEach((band, i) => mix(out, band, gains[i] * (i % 2 ? -1 : 1)));
    const now = HEIGHTS.map((hz) => power(bq(out, 'band', hz, 2))), most = Math.max(...now);
    wanted.forEach((db, i) => {
      const step = 10 ** ((db - 10 * Math.log10(now[i] / most + 1e-12)) / 20 * 0.7);
      gains[i] = Math.max(0.01, Math.min(30, gains[i] * step));
    });
  }
  return out;
}

function save(name, x) {
  const d = Buffer.alloc(44 + x.length * 2);
  d.write('RIFF', 0); d.writeUInt32LE(36 + x.length * 2, 4); d.write('WAVEfmt ', 8);
  d.writeUInt32LE(16, 16); d.writeUInt16LE(1, 20); d.writeUInt16LE(1, 22);
  d.writeUInt32LE(R, 24); d.writeUInt32LE(R * 2, 28); d.writeUInt16LE(2, 32); d.writeUInt16LE(16, 34);
  d.write('data', 36); d.writeUInt32LE(x.length * 2, 40);
  x.forEach((v, i) => d.writeInt16LE(Math.round(v * 32767), 44 + i * 2));
  fs.writeFileSync(new URL(`../assets/sounds/${name}.wav`, import.meta.url), d);
}

reseed(8121);
const made = E(2.7);
FEET.forEach((foot, k) => {
  const at = 0.01 + k * EVERY;
  drops(made, at, 0.13 * foot, 420, 400, 5000, 1, 0.2);
  drops(made, at + 0.13, 0.2, 34, 900, 3200, 0.75, 0.3);
});
const water = bq(weighed(made, WATER), 'high', 55), gain = 10 ** (LOUDEST / 20) / peak(water);
FEET.forEach((_, k) => {
  const from = Math.round((0.005 + k * EVERY) * R), step = water.slice(from, from + Math.round(LONG * R)), end = Math.round(0.03 * R);
  for (let i = 0; i < end; i++) step[step.length - 1 - i] *= i / end;
  save(`squish_${k + 1}`, step.map((v) => v * gain));
});
