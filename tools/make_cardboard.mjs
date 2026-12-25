// Cardboard: node tools/make_cardboard.mjs
// assets/sounds/rustle.wav: a box leaves its shelf in the pantry, one short brush.
import fs from 'node:fs';
import { R, E, rnd, noise, bq, mix, reseed } from './sound_kit.mjs';

// how strong cardboard is, in decibels, at each height
const HZ = [90, 150, 250, 400, 630, 1000, 1600, 2500, 4000, 6300, 10000];
const CARDBOARD = [-7, -4, -1, 0, -2, -5, -8, -10, -13, -17, -23];
const ROUGH = 0.3;

const between = (a, b) => a + rnd() * (b - a);

/** How strong at this moment, along points [second, 0 to 1]. */
function along(points, t) {
  let i = 0;
  while (i < points.length - 2 && points[i + 1][0] < t) i++;
  const [a, x] = points[i], [b, y] = points[i + 1];
  return x + (y - x) * Math.max(0, Math.min(1, (t - a) / (b - a)));
}

/** Two rough sides that slide: the fibres catch many times a second, never as strong. */
function scrape(points) {
  const x = noise(points.at(-1)[0]);
  let fibre = 0, fibreTo = 0, hand = 0.7, handTo = 0.7;
  for (let i = 0; i < x.length; i++) {
    if (i % 130 === 0) fibreTo = 1 - ROUGH + ROUGH * 2.2 * rnd() ** 2.2;
    if (i % 1500 === 0) handTo = between(0.45, 1.15);
    fibre += (fibreTo - fibre) * 0.02;
    hand += (handTo - hand) * 0.0012;
    x[i] *= fibre * hand * along(points, i / R);
  }
  return x;
}

/** Weighs each height again until the sound is as strong as cardboard there. */
function asCardboard(x) {
  const bands = HZ.map((hz) => bq(bq(x, 'band', hz, 1.5), 'band', hz, 1.5));
  const gains = HZ.map(() => 1);
  let out;
  for (let k = 0; k < 12; k++) {
    out = E(x.length / R);
    bands.forEach((band, i) => mix(out, band, gains[i] * (i % 2 ? -1 : 1)));
    const energy = HZ.map((hz) => bq(out, 'band', hz, 2).reduce((sum, v) => sum + v * v, 0));
    const most = Math.max(...energy);
    CARDBOARD.forEach((wanted, i) => { gains[i] *= 10 ** ((wanted - 10 * Math.log10(energy[i] / most)) / 20 * 0.7); });
  }
  return out;
}

function save(name, sound, peak) {
  const x = bq(bq(sound, 'high', 70), 'low', 9000);
  const end = Math.round(0.03 * R);
  for (let i = 0; i < end; i++) x[x.length - 1 - i] *= i / end;
  const gain = 10 ** (peak / 20) / x.reduce((m, v) => Math.max(m, Math.abs(v)), 0);
  const d = Buffer.alloc(44 + x.length * 2);
  d.write('RIFF', 0); d.writeUInt32LE(36 + x.length * 2, 4); d.write('WAVEfmt ', 8);
  d.writeUInt32LE(16, 16); d.writeUInt16LE(1, 20); d.writeUInt16LE(1, 22);
  d.writeUInt32LE(R, 24); d.writeUInt32LE(R * 2, 28); d.writeUInt16LE(2, 32); d.writeUInt16LE(16, 34);
  d.write('data', 36); d.writeUInt32LE(x.length * 2, 40);
  x.forEach((v, i) => d.writeInt16LE(Math.round(v * gain * 32767), 44 + i * 2));
  fs.writeFileSync(new URL(`../assets/sounds/${name}.wav`, import.meta.url), d);
}

reseed(101);
const taken = E(0.21);
mix(taken, scrape([[0, 0], [0.02, 0.7], [0.05, 1], [0.09, 0]]), 1, 0.003);
save('rustle', asCardboard(taken), -22); // the game plays effects 10 dB lower
