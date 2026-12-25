// Clean, soft sounds: node tools/make_clean.mjs (after make_kitchen.mjs and make_cardboard.mjs)
// assets/sounds/: glass, tool, freezer, plate, take, splash (food in the pot), bag_away. Only soft tones that die: any noise in them is heard as a crackle.
import fs from 'node:fs';
import { R, TAU, E, rnd, rng, bq, mix, reseed } from './sound_kit.mjs';

const GLASS = [[1, 1, 1], [2.32, 0.22, 0.5]]; // notes: [times the lowest, how strong, how long]
const IRON = [[1, 1, 1], [1.51, 0.6, 0.8], [2.2, 0.35, 0.55], [3.1, 0.12, 0.4]];

const loudest = (x) => x.reduce((m, v) => Math.max(m, Math.abs(v)), 1e-9);
const add = (out, part, gain, at = 0.003) => mix(out, part, gain / loudest(part), at);
const duller = (x, hz) => bq(bq(x, 'low', hz), 'low', hz);

/** A sound of the game, played `speed` times as fast: lower when slower. */
function played(name, speed) {
  const d = fs.readFileSync(new URL(`../assets/sounds/${name}.wav`, import.meta.url));
  const rate = d.readUInt32LE(24), count = (d.length - 44) >> 1;
  const at = (i) => (i < count ? d.readInt16LE(44 + i * 2) / 32768 : 0);
  return E(count / rate / speed).map((_, i) => {
    const p = i * speed * rate / R, j = Math.floor(p);
    return at(j) * (1 - p + j) + at(j + 1) * (p - j);
  });
}

function ring(hz, fades, notes) {
  const out = E(fades * 8);
  for (const [times, strong, long] of notes)
    for (let i = 0; i < out.length; i++) {
      const t = i / R;
      out[i] += strong * Math.sin(TAU * hz * times * t) * Math.min(1, t / 0.002) * Math.exp(-t / fades / long);
    }
  return out;
}

/** Something soft and heavy: many tones that die together, the high ones first. */
function body(low, high, fades, tones = 26) {
  const out = E(fades * 8);
  for (let k = 0; k < tones; k++) {
    const hz = low * (high / low) ** ((k + rnd()) / tones), fade = fades * (low / hz) ** 0.45 * rng(0.8, 1.2);
    const phase = rnd() * TAU, strong = low / hz * rng(0.6, 1.1);
    for (let i = 0; i < out.length; i++) {
      const t = i / R;
      out[i] += strong * Math.sin(TAU * hz * t + phase) * Math.min(1, t / 0.004) * Math.exp(-t / fade);
    }
  }
  return out;
}

/** A round pop, from one note to another. */
function pop(from, to, slides, fades) {
  const out = E(fades * 8);
  let turn = 0;
  for (let i = 0; i < out.length; i++) {
    const t = i / R, u = Math.min(1, t / slides);
    turn += TAU * from * (to / from) ** (u * u * (3 - 2 * u)) / R;
    out[i] = (Math.sin(turn) + 0.4 * Math.sin(2 * turn)) * Math.min(1, t / 0.004) * Math.exp(-t / fades);
  }
  return out;
}

function save(name, seconds, peak, parts) {
  const out = E(seconds);
  parts(out);
  const x = bq(out, 'high', 55), end = Math.round(0.03 * R);
  for (let i = 0; i < end; i++) x[x.length - 1 - i] *= i / end;
  const gain = 10 ** (peak / 20) / loudest(x);
  const d = Buffer.alloc(44 + x.length * 2);
  d.write('RIFF', 0); d.writeUInt32LE(36 + x.length * 2, 4); d.write('WAVEfmt ', 8);
  d.writeUInt32LE(16, 16); d.writeUInt16LE(1, 20); d.writeUInt16LE(1, 22);
  d.writeUInt32LE(R, 24); d.writeUInt32LE(R * 2, 28); d.writeUInt16LE(2, 32); d.writeUInt16LE(16, 34);
  d.write('data', 36); d.writeUInt32LE(x.length * 2, 40);
  x.forEach((v, i) => d.writeInt16LE(Math.round(v * gain * 32767), 44 + i * 2));
  fs.writeFileSync(new URL(`../assets/sounds/${name}.wav`, import.meta.url), d);
}

save('glass', 0.5, -26.3, (o) => add(o, ring(930, 0.06, GLASS), 1));
save('tool', 0.4, -22.3, (o) => add(o, ring(610, 0.045, IRON), 1));
reseed(689);
save('freezer', 0.4, -12.0, (o) => { add(o, pop(170, 290, 0.04, 0.03), 1); add(o, body(120, 600, 0.03), 0.5); });
save('plate', 0.5, -25.9, (o) => { add(o, played('glass', 0.68), 1); add(o, played('put', 1), 0.5); });
save('take', 0.25, -16.3, (o) => add(o, played('freezer', 1.6), 1));
save('splash', 0.7, -19.5, (o) => {
  const poured = Math.round(0.45 * R);
  add(o, played('land', 0.95), 0.7);
  add(o, duller(played('water', 0.8), 1800).slice(0, poured).map((v, i) => v * (1 - i / poured)), 1, 0.03);
});
save('bag_away', 0.7, -12.0, (o) => { add(o, played('land', 0.85), 1); add(o, duller(played('oven_door', 1.1), 900), 1, 0.02); });
