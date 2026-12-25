// Glasses, tools and the freezer: node tools/make_clean.mjs
// assets/sounds/glass.wav, tool.wav, freezer.wav. Only soft tones that die: any noise in them is heard as a crackle.
import fs from 'node:fs';
import { R, TAU, E, rnd, rng, bq, mix, reseed } from './sound_kit.mjs';

const GLASS = [[1, 1, 1], [2.32, 0.22, 0.5]]; // notes: [times the lowest, how strong, how long]
const IRON = [[1, 1, 1], [1.51, 0.6, 0.8], [2.2, 0.35, 0.55], [3.1, 0.12, 0.4]];

const loudest = (x) => x.reduce((m, v) => Math.max(m, Math.abs(v)), 1e-9);
const add = (out, part, gain) => mix(out, part, gain / loudest(part), 0.003);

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
