// What cooks do in the kitchen: node tools/make_kitchen.mjs
// oven_door, bin, serve, splash (food in the pot), drop, plaster, land, squish_1..3 (steps in water).
// One family: short, round, a little cartoon. Steps and landings are made from the footsteps of the game.
import fs from 'node:fs';
import { R, TAU, E, rnd, rng, noise, bq, env, mix, reseed } from './sound_kit.mjs';

const LOUD = -32; // dB. The game plays effects 10 dB lower
const PEAK = -13;

const file = (name) => new URL(`../assets/sounds/${name}.wav`, import.meta.url);

/** How loud the loudest 50 ms are, without the lows that small speakers do not play. */
function loudness(x) {
  const y = bq(bq(x, 'high', 300), 'high', 300), wide = Math.round(0.05 * R);
  let sum = 0, most = 0;
  y.forEach((v, i) => { sum += v * v - (i >= wide ? y[i - wide] ** 2 : 0); most = Math.max(most, sum / wide); });
  return 10 * Math.log10(most + 1e-12);
}

function save(name, sound, louder = 0) {
  const x = bq(bq(sound, 'high', 60), 'low', 8000);
  const end = Math.round(0.03 * R);
  for (let i = 0; i < end; i++) x[x.length - 1 - i] *= i / end;
  const most = x.reduce((m, v) => Math.max(m, Math.abs(v)), 0);
  const gain = Math.min(10 ** ((LOUD + louder - loudness(x)) / 20), 10 ** (PEAK / 20) / most);
  const d = Buffer.alloc(44 + x.length * 2);
  d.write('RIFF', 0); d.writeUInt32LE(36 + x.length * 2, 4); d.write('WAVEfmt ', 8);
  d.writeUInt32LE(16, 16); d.writeUInt16LE(1, 20); d.writeUInt16LE(1, 22);
  d.writeUInt32LE(R, 24); d.writeUInt32LE(R * 2, 28); d.writeUInt16LE(2, 32); d.writeUInt16LE(16, 34);
  d.write('data', 36); d.writeUInt32LE(x.length * 2, 40);
  x.forEach((v, i) => d.writeInt16LE(Math.round(v * gain * 32767), 44 + i * 2));
  fs.writeFileSync(file(name), d);
}

/** A sound of the game, played `speed` times as fast: lower when slower. */
function played(name, speed) {
  const d = fs.readFileSync(file(name)), rate = d.readUInt32LE(24), count = (d.length - 44) >> 1;
  const at = (i) => (i < count ? d.readInt16LE(44 + i * 2) / 32768 : 0);
  return E(count / rate / speed).map((_, i) => {
    const p = i * speed * rate / R, j = Math.floor(p);
    return at(j) * (1 - p + j) + at(j + 1) * (p - j);
  });
}

/** Adds a part, as loud as `gain` at its loudest. */
function add(out, part, gain, at = 0.003) {
  mix(out, part, gain / part.reduce((m, v) => Math.max(m, Math.abs(v)), 1e-9), at);
}

/** Something soft that touches: no note, dull above `hz`. */
const touch = (hz, fades, rise = 0.004) => env(bq(bq(noise(fades * 9), 'low', hz), 'low', hz), (t) => Math.min(1, t / rise) * Math.exp(-t / fades));

/** Something hard that is hit: its notes [times the lowest, how strong, how long]. */
function ring(hz, fades, notes) {
  const out = E(fades * 7);
  for (const [times, strong, long] of notes)
    for (let i = 0; i < out.length; i++) out[i] += strong * Math.sin(TAU * hz * times * i / R) * Math.min(1, i / R / 0.003) * Math.exp(-i / R / fades / long);
  return out;
}

/** A round "plop": a note that goes from `from` to `to`. */
function plop(from, to, slides, fades) {
  const out = E(fades * 7);
  let turn = 0;
  for (let i = 0; i < out.length; i++) {
    const t = i / R, u = Math.min(1, t / slides);
    turn += TAU * from * (to / from) ** (u * u * (3 - 2 * u)) / R;
    out[i] = (Math.sin(turn) + 0.25 * Math.sin(2 * turn)) * Math.min(1, t / 0.006) * Math.exp(-t / fades);
  }
  return out;
}

/** Water or sauce thrown aside: bright at first, then duller and thinner. */
function thrown(seconds, from, to, sticky = 0) {
  const x = noise(seconds);
  let low = 0, band = 0, lump = 1, lumpTo = 1;
  for (let i = 0; i < x.length; i++) {
    const u = i / x.length, k = 2 * Math.sin(Math.PI * from * (to / from) ** (u ** 0.6) / R);
    if (i % 900 === 0) lumpTo = 1 - sticky * rnd();
    lump += (lumpTo - lump) * 0.005;
    low += k * band;
    band += k * (x[i] - low - band * 0.9);
    x[i] = (band + 0.5 * low) * lump * Math.min(1, i / R / 0.008) * (1 - u) ** 2;
  }
  return x;
}

const STEEL = [[1, 1, 1], [1.48, 0.7, 0.8], [2.13, 0.5, 0.6], [3.2, 0.25, 0.35]];
const CHINA = [[1, 1, 1], [1.6, 0.4, 0.7], [2.5, 0.15, 0.4]];

function sound(name, seed, seconds, parts, louder) {
  reseed(seed);
  const out = E(seconds);
  parts(out);
  save(name, out, louder);
}

sound('oven_door', 11, 0.5, (o) => { add(o, touch(700, 0.02), 0.8); add(o, ring(196, 0.07, STEEL), 1); });
sound('bin', 12, 0.45, (o) => { add(o, touch(600, 0.03, 0.008), 1); add(o, thrown(0.2, 2200, 900, 0.8), 0.35, 0.015); });
sound('serve', 13, 0.35, (o) => { add(o, plop(420, 260, 0.05, 0.022), 1); add(o, thrown(0.12, 1500, 700), 0.45); add(o, ring(880, 0.035, CHINA), 0.2, 0.02); });
sound('splash', 14, 0.65, (o) => { add(o, thrown(0.45, 2400, 600), 0.8); add(o, plop(210, 380, 0.13, 0.05), 1, 0.035); });
sound('drop', 15, 0.5, (o) => { add(o, touch(350, 0.028), 1); add(o, thrown(0.34, 900, 300, 0.7), 0.9, 0.012); });
sound('plaster', 16, 0.6, (o) => { add(o, touch(1000, 0.014), 0.7); add(o, ring(523, 0.07, [[1, 1, 1], [2, 0.12, 0.5]]), 0.45, 0.1); add(o, ring(659, 0.09, [[1, 1, 1], [2, 0.12, 0.5]]), 0.5, 0.2); });
sound('land', 17, 0.4, (o) => { add(o, played('step_1', 0.72), 1); add(o, played('step_3', 0.8), 0.6, 0.022); add(o, touch(260, 0.03, 0.002), 0.5); }, 2);
[[2, 0.94], [3, 1], [4, 0.9]].forEach(([step, speed], i) => sound(`squish_${i + 1}`, 18 + i, 0.45, (o) => {
  add(o, played(`step_${step}`, speed), 1);
  add(o, thrown(0.26, 1700, 600, 0.4), 0.5, 0.02);
  add(o, plop(rng(330, 400), rng(560, 660), 0.05, 0.016), 0.18, 0.13);
}, -4));
