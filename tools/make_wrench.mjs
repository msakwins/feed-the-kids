// The wrench on a broken machine: assets/sounds/wrench.wav, node tools/make_wrench.mjs
// Steel teeth passing one after the other, made low so that it is not sharp. Two turns of the screw.
import fs from 'node:fs';
import { R, TAU, E, rnd, rng, bq, reseed } from './sound_kit.mjs';

// how strong steel is, in decibels, at each height
const HZ = [90, 150, 250, 400, 630, 1000, 1600, 2500, 4000, 6300, 10000];
const STEEL = [-30, -26, -20, -14, -8, -3, 0, -2, -6, -12, -20];
const LOWER = 0.62, RINGS = 0.018 * 0.6;
const TEETH = 9, EACH = 0.036, SECOND = 0.5; // seconds between two teeth, and until the second turn

function strength(hz) {
  let i = 0;
  while (i < 9 && HZ[i + 1] < hz) i++;
  const u = Math.max(0, Math.min(1, Math.log(hz / HZ[i]) / Math.log(HZ[i + 1] / HZ[i])));
  return 10 ** ((STEEL[i] + (STEEL[i + 1] - STEEL[i]) * u) / 20);
}

/** One tooth: many small tones at once, as strong as steel gives them. */
function tooth(out, at, gain, tones = 46) {
  const start = Math.round(at * R);
  for (let k = 0; k < tones; k++) {
    const hz = 100 * 90 ** ((k + rnd()) / tones);
    const amp = gain * strength(hz / LOWER) * rng(0.5, 1.3) / Math.sqrt(tones) * 2.2;
    const fades = RINGS * rng(0.6, 1.4) * Math.min(1.5, (700 / hz) ** 0.35);
    const phase = rnd() * TAU, n = Math.min(out.length - start, Math.round(fades * 7 * R));
    for (let i = 0; i < n; i++)
      out[start + i] += amp * Math.sin(TAU * hz / R * i + phase) * Math.min(1, i / (0.0012 * R)) * Math.exp(-i / R / fades);
  }
}

reseed(185);
const one = E(0.55);
for (let i = 0; i < TEETH; i++) tooth(one, 0.004 + i * EACH, 0.5 + 0.05 * i);
const turn = bq(bq(one, 'low', 9000), 'high', 75);
const end = Math.round(0.03 * R);
for (let i = 0; i < end; i++) turn[turn.length - 1 - i] *= i / end;
const x = E(SECOND + 0.55);
turn.forEach((v, i) => { x[i] += v; x[i + Math.round(SECOND * R)] += v; });

const PEAK = -18; // dB. The game plays effects 10 dB lower
const gain = 10 ** (PEAK / 20) / x.reduce((m, v) => Math.max(m, Math.abs(v)), 0);
const d = Buffer.alloc(44 + x.length * 2);
d.write('RIFF', 0); d.writeUInt32LE(36 + x.length * 2, 4); d.write('WAVEfmt ', 8);
d.writeUInt32LE(16, 16); d.writeUInt16LE(1, 20); d.writeUInt16LE(1, 22);
d.writeUInt32LE(R, 24); d.writeUInt32LE(R * 2, 28); d.writeUInt16LE(2, 32); d.writeUInt16LE(16, 34);
d.write('data', 36); d.writeUInt32LE(x.length * 2, 40);
x.forEach((v, i) => d.writeInt16LE(Math.round(v * gain * 32767), 44 + i * 2));
fs.writeFileSync(new URL('../assets/sounds/wrench.wav', import.meta.url), d);
