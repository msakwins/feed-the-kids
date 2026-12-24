// Makes every sound of the game, and its music, from scratch: assets/sounds/*.wav
//   node tools/make_sounds.mjs
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const RATE = 32000;
const OUT = path.join(path.dirname(fileURLToPath(import.meta.url)), '..', 'assets', 'sounds');
const TAU = Math.PI * 2;

let seed = 7;
const rand = () => ((seed = (seed * 1103515245 + 12345) % 2147483648) / 2147483648);
const between = (a, b) => a + rand() * (b - a);
const empty = (seconds) => new Float32Array(Math.round(seconds * RATE));

// --- Building blocks ---

/** Adds `make(t)` for `length` seconds from `at`. `wrap`: what goes past the end comes back at the start. */
function add(out, at, length, make, wrap = false) {
  const from = Math.round(at * RATE);
  const n = Math.round(length * RATE);
  for (let i = 0; i < n; i++) {
    const j = from + i;
    if (j < out.length) out[j] += make(i / RATE);
    else if (wrap) out[j % out.length] += make(i / RATE);
  }
}

/** A second-order filter: 'low', 'high' or 'band'. */
function filter(input, kind, hz, q = 0.7) {
  const w = (TAU * hz) / RATE;
  const alpha = Math.sin(w) / (2 * q);
  const cos = Math.cos(w);
  const b = { low: [(1 - cos) / 2, 1 - cos, (1 - cos) / 2], high: [(1 + cos) / 2, -(1 + cos), (1 + cos) / 2], band: [alpha, 0, -alpha] }[kind];
  const a0 = 1 + alpha;
  const out = new Float32Array(input.length);
  let x1 = 0, x2 = 0, y1 = 0, y2 = 0;
  for (let i = 0; i < input.length; i++) {
    const x = input[i];
    const y = (b[0] * x + b[1] * x1 + b[2] * x2 + 2 * cos * y1 - (1 - alpha) * y2) / a0;
    x2 = x1; x1 = x; y2 = y1; y1 = y;
    out[i] = y;
  }
  return out;
}

const noise = (seconds) => empty(seconds).map(() => rand() * 2 - 1);
const mix = (out, other, gain = 1, at = 0) => {
  const from = Math.round(at * RATE);
  for (let i = 0; i < other.length && from + i < out.length; i++) out[from + i] += other[i] * gain;
  return out;
};
const shaped = (input, envelope) => input.map((x, i) => x * envelope(i / RATE));
const decay = (seconds, attack = 0.002) => (t) => Math.min(1, t / attack) * Math.exp(-t / seconds);

/** A tone that slides from one pitch to another. */
function slide(out, at, length, from, to, gain, fall = length / 4) {
  let phase = 0;
  add(out, at, length, (t) => {
    phase += (TAU * (from + (to - from) * Math.min(1, t / length))) / RATE;
    return Math.sin(phase) * gain * Math.min(1, t / 0.003) * Math.exp(-t / fall);
  });
}

/** Something struck: a few partials that die one after the other. */
function ring(out, at, partials, gain = 1) {
  for (const [hz, level, fall] of partials) {
    add(out, at, fall * 5, (t) => Math.sin(TAU * hz * t) * level * gain * Math.min(1, t / 0.001) * Math.exp(-t / fall));
  }
}

const thud = (out, at, hz, gain, fall = 0.05) => slide(out, at, fall * 5, hz * 1.7, hz, gain, fall);
const puff = (out, at, seconds, kind, hz, q, gain, fall, attack = 0.004) =>
  mix(out, shaped(filter(noise(seconds), kind, hz, q), decay(fall, attack)), gain, at);

/** Makes the end run into the start. */
function loop(seconds, make) {
  const fade = 0.4;
  const long = make(seconds + fade);
  const out = empty(seconds);
  const n = Math.round(fade * RATE);
  for (let i = 0; i < out.length; i++) {
    const share = Math.min(1, i / n);
    out[i] = long[i] * Math.sqrt(share) + (i < n ? long[out.length + i] * Math.sqrt(1 - share) : 0);
  }
  return out;
}

function save(name, samples, peak = 0.6) {
  let top = 0;
  for (const x of samples) top = Math.max(top, Math.abs(x));
  const data = Buffer.alloc(44 + samples.length * 2);
  data.write('RIFF', 0); data.writeUInt32LE(36 + samples.length * 2, 4); data.write('WAVEfmt ', 8);
  data.writeUInt32LE(16, 16); data.writeUInt16LE(1, 20); data.writeUInt16LE(1, 22);
  data.writeUInt32LE(RATE, 24); data.writeUInt32LE(RATE * 2, 28); data.writeUInt16LE(2, 32); data.writeUInt16LE(16, 34);
  data.write('data', 36); data.writeUInt32LE(samples.length * 2, 40);
  samples.forEach((x, i) => data.writeInt16LE(Math.round((x / top) * peak * 32767), 44 + i * 2));
  fs.writeFileSync(path.join(OUT, name + '.wav'), data);
}

const sound = (name, seconds, make, peak) => {
  const out = empty(seconds);
  make(out);
  const n = Math.min(out.length, 0.02 * RATE); // never ends on a click
  for (let i = 0; i < n; i++) out[out.length - 1 - i] *= i / n;
  save(name, out, peak);
};

// --- Machines at work (they loop) ---

function crackle(out, perSecond, low, high, gain) {
  const seconds = out.length / RATE;
  for (let i = 0; i < perSecond * seconds; i++) {
    puff(out, between(0, seconds - 0.03), 0.02, 'band', between(low, high), 2.5, gain * between(0.2, 1), between(0.0015, 0.005), 0.0004);
  }
  return out;
}

function bubbles(out, perSecond, low, high, gain) {
  const seconds = out.length / RATE;
  for (let i = 0; i < perSecond * seconds; i++) {
    const hz = between(low, high);
    slide(out, between(0, seconds - 0.1), between(0.035, 0.09), hz, hz * between(1.3, 1.9), gain * between(0.25, 1), 0.022);
  }
  return out;
}

save('sizzle', loop(3, (s) => {
  const out = shaped(filter(filter(noise(s), 'high', 2600), 'low', 8500), (t) => 0.3 + 0.07 * Math.sin(t * 5.1) + 0.05 * Math.sin(t * 13.7));
  return crackle(out, 45, 1800, 6500, 1.6);
}), 0.5);
save('fry', loop(3, (s) => {
  const out = shaped(filter(filter(noise(s), 'high', 1100), 'low', 5200), (t) => 0.3 + 0.06 * Math.sin(t * 7.3));
  crackle(out, 70, 1200, 4200, 1.1);
  return bubbles(out, 40, 350, 900, 0.16);
}), 0.5);
save('boil', loop(3, (s) => bubbles(filter(noise(s), 'low', 420).map((x) => x * 0.35), 34, 190, 620, 0.5)), 0.5);
save('wash', loop(4, (s) => {
  const swish = shaped(filter(noise(s), 'band', 750, 0.6), (t) => 0.55 + 0.45 * Math.sin(TAU * 0.75 * t));
  const drops = shaped(filter(noise(s), 'high', 2500), (t) => 0.06 + 0.05 * Math.sin(TAU * 0.75 * t + 2));
  add(swish, 0, s, (t) => 0.05 * Math.sin(TAU * 88 * t) + 0.025 * Math.sin(TAU * 176 * t));
  return bubbles(mix(swish, drops), 9, 260, 520, 0.16);
}), 0.45);
save('oven', loop(3, (s) => {
  const out = filter(noise(s), 'low', 210).map((x) => x * 1.2);
  add(out, 0, s, (t) => 0.12 * Math.sin(TAU * 110 * t) + 0.04 * Math.sin(TAU * 220 * t));
  return out;
}), 0.35);
save('peel', loop(2.4, (s) => {
  const out = shaped(filter(noise(s), 'band', 1300, 0.8), (t) => 0.4 + 0.3 * Math.abs(Math.sin(TAU * 4.1 * t)));
  add(out, 0, s, (t) => 0.07 * Math.sin(TAU * 105 * t) + 0.03 * Math.sin(TAU * 210 * t));
  for (let t = 0.05; t < s - 0.1; t += between(0.07, 0.16)) thud(out, t, between(130, 240), between(0.12, 0.35), 0.022);
  return out;
}), 0.45);

// --- Things that are moved ---

function door(out, at, hz, gain) {
  thud(out, at, hz, gain, 0.055);
  puff(out, at, 0.12, 'low', 900, 0.7, gain * 0.5, 0.02);
}
sound('chop', 0.3, (o) => { thud(o, 0.005, 150, 0.8, 0.04); puff(o, 0, 0.06, 'band', 2600, 1.2, 1.2, 0.008, 0.0006); }, 0.55);
sound('fridge', 0.9, (o) => { // the seal lets go, bottles in the door
  puff(o, 0, 0.18, 'band', 520, 0.9, 1.1, 0.035, 0.012);
  thud(o, 0.02, 85, 0.7, 0.06);
  [0.16, 0.23, 0.33].forEach((t, i) => ring(o, t, [[2350 + i * 260, 0.07, 0.07], [3900 + i * 310, 0.04, 0.04]]));
}, 0.5);
sound('freezer', 0.8, (o) => { puff(o, 0, 0.3, 'high', 1900, 0.7, 0.3, 0.09, 0.05); door(o, 0.01, 75, 0.6); puff(o, 0.2, 0.3, 'band', 3400, 1, 0.35, 0.05, 0.02); }, 0.5);
sound('close', 0.35, (o) => door(o, 0.004, 78, 1), 0.5);
sound('oven_door', 0.7, (o) => { ring(o, 0.01, [[310, 0.3, 0.09], [742, 0.2, 0.06], [1290, 0.1, 0.05]]); door(o, 0, 95, 0.7); puff(o, 0.1, 0.4, 'band', 900, 1.5, 0.25, 0.09, 0.08); }, 0.5);
sound('bin', 0.8, (o) => {
  ring(o, 0.0, [[420, 0.25, 0.09], [1130, 0.16, 0.07], [1870, 0.08, 0.05]]);
  puff(o, 0.08, 0.25, 'band', 1900, 0.8, 0.7, 0.05, 0.02);
  thud(o, 0.2, 90, 0.8, 0.05);
  ring(o, 0.46, [[400, 0.3, 0.1], [1090, 0.2, 0.07]]);
}, 0.5);
const CHINA = [[2140, 0.5, 0.09], [3480, 0.35, 0.07], [5230, 0.2, 0.045], [7600, 0.1, 0.03]];
sound('plate', 0.6, (o) => { ring(o, 0.002, CHINA); thud(o, 0, 260, 0.35, 0.02); ring(o, 0.075, CHINA.map(([h, g, d]) => [h * 1.04, g, d]), 0.4); }, 0.45);
sound('plates', 0.9, (o) => { [0, 0.09, 0.16, 0.27].forEach((t, i) => ring(o, t, CHINA.map(([h, g, d]) => [h * (0.92 + 0.05 * i), g, d]), 1 - i * 0.18)); thud(o, 0, 170, 0.5, 0.03); }, 0.45);
sound('glass', 0.8, (o) => ring(o, 0.002, [[2790, 0.5, 0.2], [4310, 0.22, 0.13], [6890, 0.16, 0.08]]), 0.35);
sound('tray', 0.35, (o) => { thud(o, 0.002, 230, 0.7, 0.03); puff(o, 0, 0.08, 'band', 1500, 1, 0.9, 0.012, 0.0008); ring(o, 0.05, CHINA, 0.12); }, 0.45);
sound('serve', 0.4, (o) => { puff(o, 0, 0.2, 'band', 2900, 1.4, 0.5, 0.05, 0.03); ring(o, 0.1, CHINA, 0.3); thud(o, 0.12, 200, 0.5, 0.025); }, 0.45);
sound('take', 0.24, (o) => { puff(o, 0, 0.16, 'band', 1900, 0.6, 0.7, 0.03, 0.02); puff(o, 0.05, 0.06, 'low', 700, 0.8, 0.8, 0.01, 0.002); }, 0.34);
sound('put', 0.28, (o) => { thud(o, 0.002, 175, 0.55, 0.022); puff(o, 0, 0.06, 'band', 850, 0.9, 1, 0.009, 0.001); puff(o, 0.05, 0.14, 'band', 1800, 0.6, 0.18, 0.03, 0.012); }, 0.42);
sound('rustle', 0.55, (o) => { for (let i = 0; i < 9; i++) puff(o, i * 0.048, 0.08, 'band', between(1800, 4200), 0.9, between(0.3, 1), 0.02, 0.006); }, 0.35);
sound('pat', 0.45, (o) => { thud(o, 0.003, 120, 0.9, 0.04); puff(o, 0, 0.1, 'low', 1300, 0.7, 0.7, 0.02); thud(o, 0.19, 135, 0.6, 0.035); puff(o, 0.19, 0.1, 'low', 1500, 0.7, 0.45, 0.018); }, 0.45);
sound('wheels', 0.6, (o) => { ring(o, 0.01, [[1650, 0.12, 0.07], [2480, 0.08, 0.05]]); puff(o, 0, 0.5, 'low', 480, 0.8, 1.3, 0.16, 0.06); [0.09, 0.2, 0.3].forEach((t) => thud(o, t, 150, 0.3, 0.02)); }, 0.42);
sound('sizzle_in', 1.3, (o) => { mix(o, shaped(filter(filter(noise(1.3), 'high', 2100), 'low', 8500), decay(0.33, 0.03)), 1); }, 0.5);
sound('splash', 0.8, (o) => {
  puff(o, 0, 0.4, 'band', 1100, 0.7, 0.9, 0.08, 0.008);
  for (let i = 0; i < 9; i++) { const hz = between(300, 800); slide(o, 0.04 + i * 0.05 + between(0, 0.03), 0.07, hz, hz * 1.7, between(0.2, 0.5), 0.022); }
}, 0.5);
sound('water', 1.5, (o) => { // a big bottle that glugs
  mix(o, shaped(filter(noise(1.5), 'band', 1500, 0.6), (t) => 0.25 * Math.min(1, t / 0.1) * Math.max(0, 1 - t / 1.5)));
  for (let i = 0; i < 8; i++) slide(o, 0.08 + i * 0.155, 0.13, between(170, 210), between(330, 430), 0.7 - i * 0.05, 0.05);
}, 0.45);
sound('mop', 0.7, (o) => [0, 0.28].forEach((t) => puff(o, t, 0.3, 'band', 1700, 1.1, 0.8, 0.07, 0.07)), 0.35);

// --- Cooks ---

// Soft soles on tiles: the heel, then the sole that rolls down. Only low, blurred noise:
// a sharp start clicks, and a high end hisses.
for (let i = 1; i <= 8; i++) {
  sound('step_' + i, 0.26, (o) => {
    puff(o, 0, 0.16, 'low', between(260, 340), 0.5, 1, 0.026, 0.01);
    puff(o, between(0.055, 0.075), 0.15, 'low', between(480, 700), 0.5, between(0.28, 0.4), 0.03, 0.018);
  }, 0.3);
}
for (let i = 1; i <= 3; i++) sound('squish_' + i, 0.3, (o) => {
  puff(o, 0, 0.12, 'low', 380, 0.7, 1, 0.024, 0.004);
  puff(o, 0.01, 0.2, 'band', between(1100, 1600), 0.9, 0.5, 0.035, 0.012);
  slide(o, between(0.07, 0.1), 0.09, between(260, 340), between(520, 680), 0.22, 0.025);
}, 0.4);
save('roll', loop(3, (s) => { // rubber wheels: an even, low rumble
  const out = filter(filter(noise(s), 'low', 190), 'low', 320);
  mix(out, filter(noise(s), 'band', 520, 0.5), 0.07);
  for (let t = 0.2; t < s - 0.2; t += between(0.35, 0.8)) puff(out, t, 0.09, 'low', between(260, 420), 0.6, between(0.12, 0.25), 0.02, 0.008);
  return out;
}), 0.32);
sound('jump', 0.2, (o) => { slide(o, 0.002, 0.16, 230, 470, 0.6, 0.06); puff(o, 0, 0.12, 'band', 1300, 0.8, 0.2, 0.03, 0.01); }, 0.3);
sound('land', 0.3, (o) => { [0, 0.028].forEach((t, i) => { puff(o, t, 0.16, 'low', 210 + i * 40, 0.7, 1.4 - i * 0.4, 0.034, 0.003); puff(o, t, 0.05, 'band', 1000 + i * 250, 0.7, 0.4, 0.008, 0.0015); }); puff(o, 0.05, 0.16, 'band', 2400, 0.5, 0.08, 0.035, 0.015); }, 0.45);

// --- News ---

const note = (name) => {
  const [, letter, sign, octave] = name.match(/([A-G])([#b]?)(\d)/);
  const step = { C: 0, D: 2, E: 4, F: 5, G: 7, A: 9, B: 11 }[letter] + { '#': 1, b: -1, '': 0 }[sign];
  return 440 * 2 ** ((step - 9 + (octave - 4) * 12) / 12);
};
const bell = (hz, fall = 0.45) => [[hz, 0.6, fall], [hz * 2.01, 0.22, fall * 0.6], [hz * 3.02, 0.12, fall * 0.35], [hz * 5.4, 0.05, fall * 0.15]];
const marimba = (hz) => [[hz, 0.8, 0.26], [hz * 3.93, 0.2, 0.06], [hz * 9.2, 0.05, 0.02]];

sound('ding', 1.6, (o) => { ring(o, 0, bell(note('E6'), 0.4)); ring(o, 0.13, bell(note('A6'), 0.42), 0.7); }, 0.4);
sound('burnt', 0.9, (o) => ['Eb4', 'C4', 'A3'].forEach((n, i) => ring(o, i * 0.16, marimba(note(n)), 1)), 0.5);
sound('coin', 1.0, (o) => ['C6', 'E6', 'G6'].forEach((n, i) => ring(o, i * 0.065, bell(note(n), 0.24), 0.7 + i * 0.15)), 0.4);
sound('small_coin', 0.6, (o) => ['G6', 'C7'].forEach((n, i) => ring(o, i * 0.06, bell(note(n), 0.14))), 0.25);
sound('sad', 1.0, (o) => ['G4', 'E4', 'Eb4'].forEach((n, i) => ring(o, i * 0.19, marimba(note(n)))), 0.45);
sound('order', 0.9, (o) => { puff(o, 0, 0.05, 'band', 2200, 1, 0.8, 0.01, 0.001); thud(o, 0.05, 140, 0.6, 0.025); ring(o, 0.12, bell(note('D7'), 0.22), 0.6); ring(o, 0.15, bell(note('A6'), 0.25), 0.5); }, 0.4);
sound('truck', 0.9, (o) => { // toot-toot
  const raw = empty(0.9);
  for (const [at, length] of [[0, 0.16], [0.24, 0.34]]) for (const n of ['F4', 'A4']) add(raw, at, length, (t) => {
    let x = 0;
    for (let h = 1; h < 9; h++) x += Math.sin(TAU * note(n) * h * t) / h;
    return x * 0.3 * Math.min(1, t / 0.015, (length - t) / 0.03);
  });
  mix(o, filter(raw, 'low', 1700));
}, 0.35);
sound('school_bell', 1.9, (o) => { for (let i = 0; i < 22; i++) ring(o, i * 0.058, [[1480, 0.3, 0.16], [2310, 0.22, 0.12], [3890, 0.12, 0.07]], i < 16 ? 1 : 1 - (i - 15) / 7); }, 0.3);
sound('end', 2.6, (o) => {
  ['F4', 'A4', 'C5', 'F5', 'A5'].forEach((n, i) => ring(o, i * 0.11, marimba(note(n)), 0.8));
  ['F4', 'C5', 'A5', 'F6'].forEach((n) => ring(o, 0.68, bell(note(n), 0.5), 0.5));
}, 0.45);
sound('click', 0.09, (o) => slide(o, 0.001, 0.08, 560, 760, 0.8, 0.02), 0.3);

// --- The music: a little waltz in F, 32 bars that loop ---

const BEAT = 60 / 128;
const CHORDS = `F F C7 C7 Gm C7 F F Bb Bb F D7 Gm C7 F C7
  Dm A7 Dm F7 Bb F G7 C7 Dm A7 Bb F Gm C7 F C7`.trim().split(/\s+/);
const SHAPES = { F: 'F2 C3 A3 C4 F4', C7: 'C3 G2 Bb3 C4 E4', Gm: 'G2 D3 Bb3 D4 G4', Bb: 'Bb2 F2 Bb3 D4 F4', D7: 'D3 A2 A3 C4 F#4', Dm: 'D3 A2 A3 D4 F4',
  A7: 'A2 E3 A3 C#4 G4', F7: 'F2 C3 A3 Eb4 F4', G7: 'G2 D3 B3 D4 F4' };
// note:beats, a bar between two |
const MELODY = `A4:1 C5:1 F5:1|E5:1.5 D5:.5 C5:1|Bb4:1 C5:1 E5:1|D5:1.5 C5:.5 Bb4:1|G4:1 Bb4:1 D5:1|C5:1.5 Bb4:.5 G4:1|A4:2 C5:1|F4:2 -:1|
D5:1 F5:1 Bb5:1|A5:1.5 G5:.5 F5:1|C5:1 F5:1 A5:1|F#5:2 A5:1|G5:1 F5:.5 D5:.5 Bb4:1|E5:1 D5:1 C5:1|F5:2 C5:1|E5:1 -:2|
D5:.5 E5:.5 F5:1 A5:1|G5:1 E5:1 C#5:1|D5:1.5 E5:.5 F5:1|Eb5:1 C5:1 A4:1|D5:1 Bb4:1 F5:1|C5:2 A4:1|B4:1 D5:1 G5:1|E5:2 -:1|
F5:.5 G5:.5 A5:1 D5:1|C#5:1 E5:1 A5:1|Bb5:1 A5:.5 G5:.5 F5:1|A5:1.5 F5:.5 C5:1|D5:1 G5:1 Bb5:1|A5:.5 G5:.5 E5:1 C5:1|F5:2 A5:1|F5:1 -:2`;

const music = empty(CHORDS.length * 3 * BEAT);
const wrapped = (at, samples, gain) => add(music, at, samples.length / RATE, (t) => samples[Math.round(t * RATE)] * gain, true);

/** A plucked string: noise that goes round and loses its edge. */
function pluck(hz, seconds, soft) {
  const n = Math.round(RATE / hz - 0.5); // smoothing it adds half a sample
  let string = filter(noise(n / RATE + 0.01), 'low', soft).slice(0, n);
  const out = empty(seconds);
  for (let i = 0; i < out.length; i++) {
    const a = string[i % n];
    out[i] = a * Math.min(1, (out.length - i) / 800);
    string[i % n] = (a + string[(i + 1) % n]) * 0.4985;
  }
  return out;
}

/** A soft accordion: two reeds a hair apart. */
function reed(hz, seconds) {
  const out = empty(seconds + 0.12);
  for (const detune of [0.9978, 1.0022]) for (let h = 1; h < 8; h++) add(out, 0, seconds + 0.12, (t) =>
    (Math.sin(TAU * hz * detune * h * t) * [0, 1, 0.45, 0.3, 0.14, 0.1, 0.05, 0.03][h]) * Math.min(1, t / 0.05, (seconds + 0.12 - t) / 0.12) * (0.9 + 0.1 * Math.sin(TAU * 5 * t)));
  return out;
}

CHORDS.forEach((name, bar) => {
  const at = bar * 3 * BEAT;
  const [root, fifth, ...top] = SHAPES[name].split(' ');
  wrapped(at, pluck(note(bar % 2 ? fifth : root), 1.1, 900), 1.5);
  for (const beat of [1, 2]) {
    top.forEach((n, i) => wrapped(at + beat * BEAT + i * 0.011, pluck(note(n), 0.5, 2600), beat === 1 ? 0.42 : 0.34));
    const brush = empty(0.12);
    puff(brush, 0, 0.11, 'high', 5000, 0.7, 1, 0.022, 0.006);
    wrapped(at + beat * BEAT, brush, 0.035);
  }
  if (bar >= 16) top.forEach((n) => wrapped(at, reed(note(n), 3 * BEAT - 0.08), 0.028));
});
MELODY.split('|').forEach((bar, b) => {
  let beat = b * 3;
  for (const part of bar.trim().split(/\s+/)) {
    const [name, beats] = part.split(':');
    if (name !== '-') {
      const hz = note(name);
      const strike = empty(1.3);
      ring(strike, 0, marimba(hz));
      wrapped(beat * BEAT + between(0, 0.008), strike, b < 16 ? 0.5 : 0.36);
      wrapped(beat * BEAT, reed(hz, beats * BEAT * 0.92), b < 16 ? 0.03 : 0.085);
    }
    beat += +beats;
  }
});
// A small room around it; two rounds, so that the end rings into the start.
const room = empty(music.length / RATE);
for (const [delay, back] of [[0.0297, 0.62], [0.0371, 0.6], [0.0411, 0.58], [0.0437, 0.56]]) {
  const n = Math.round(delay * RATE);
  const line = new Float32Array(n);
  let dull = 0;
  for (let i = 0; i < music.length * 2; i++) {
    const heard = line[i % n];
    dull = heard * 0.6 + dull * 0.4;
    line[i % n] = music[i % music.length] + dull * back;
    if (i >= music.length) room[i - music.length] += heard * 0.055;
  }
}
save('music', filter(filter(mix(music, room), 'low', 9000), 'high', 45), 0.7);

// --- Surprises ---

sound('power_off', 1.1, (o) => { door(o, 0, 110, 0.9); slide(o, 0.02, 1.0, 190, 42, 0.55, 0.32); slide(o, 0.02, 0.9, 380, 84, 0.16, 0.25); }, 0.55);
sound('power_on', 1.0, (o) => { door(o, 0, 120, 0.8); slide(o, 0.05, 0.7, 70, 210, 0.4, 0.4); slide(o, 0.05, 0.7, 140, 420, 0.14, 0.4); ring(o, 0.4, bell(784, 0.2), 0.35); }, 0.5);
sound('lever', 0.4, (o) => { thud(o, 0.002, 140, 0.8, 0.035); puff(o, 0, 0.06, 'band', 2400, 1.2, 1, 0.008, 0.0006); ring(o, 0.012, [[930, 0.25, 0.05], [1710, 0.12, 0.035]]); }, 0.55);
sound('open', 0.4, (o) => { [0, 0.08].forEach((t) => { ring(o, t, [[2600, 0.2, 0.025], [3900, 0.1, 0.02]]); thud(o, t, 260, 0.4, 0.018); }); }, 0.35);
sound('sweep', 0.9, (o) => [0, 0.3, 0.56].forEach((t) => puff(o, t, 0.3, 'band', 3100, 0.7, 0.9, 0.075, 0.07)), 0.35);
sound('drop', 0.7, (o) => { puff(o, 0, 0.15, 'low', 900, 0.8, 1, 0.03, 0.002); thud(o, 0.002, 130, 0.6, 0.03); [0.1, 0.17, 0.25].forEach((t, i) => slide(o, t, 0.07, 420 - i * 60, 620 - i * 60, 0.3, 0.02)); }, 0.42);
sound('ouch', 0.75, (o) => { slide(o, 0.005, 0.2, 520, 880, 0.55, 0.12); slide(o, 0.22, 0.5, 820, 390, 0.6, 0.17); }, 0.32);
sound('plaster', 0.5, (o) => { for (let i = 0; i < 6; i++) puff(o, i * 0.022, 0.05, 'band', 2200 + i * 260, 1, 0.6, 0.012, 0.003); slide(o, 0.22, 0.14, 520, 780, 0.5, 0.06); }, 0.36);
sound('slip', 0.75, (o) => { slide(o, 0.005, 0.3, 1250, 420, 0.4, 0.14); thud(o, 0.34, 120, 0.9, 0.05); puff(o, 0.34, 0.12, 'low', 800, 0.8, 0.7, 0.03, 0.002); }, 0.42);
sound('giggle', 0.8, (o) => [0, 0.13, 0.25, 0.37, 0.5].forEach((t, i) => slide(o, 0.005 + t, 0.1, 760 - i * 45, 1010 - i * 60, 0.5, 0.045)), 0.3);

// --- Fire. Last, so that the sounds above stay what they were: they share the same random numbers ---

save('fire', loop(3, (s) => {
  const out = shaped(filter(noise(s), 'low', 340), (t) => 0.8 + 0.3 * Math.sin(t * 4.2) + 0.2 * Math.sin(t * 10.5));
  return crackle(out, 26, 700, 3600, 1.5);
}), 0.5);
sound('catch_fire', 0.9, (o) => { puff(o, 0, 0.9, 'low', 620, 0.8, 1.2, 0.2, 0.09); puff(o, 0.02, 0.6, 'band', 1500, 0.7, 0.35, 0.12, 0.06); }, 0.55);
sound('spray', 0.75, (o) => { puff(o, 0, 0.75, 'high', 1500, 0.7, 0.7, 0.19, 0.02); puff(o, 0, 0.6, 'band', 800, 0.7, 0.5, 0.15, 0.03); }, 0.42);

// --- Breakdowns ---

sound('break', 0.9, (o) => { thud(o, 0.002, 95, 1, 0.07); puff(o, 0, 0.12, 'band', 1400, 0.8, 0.8, 0.02, 0.001); [0.12, 0.26, 0.37].forEach((t, i) => ring(o, t, [[1180 - i * 130, 0.22, 0.07], [2340 - i * 210, 0.1, 0.04]])); slide(o, 0.1, 0.5, 300, 520, 0.16, 0.12); puff(o, 0.25, 0.6, 'high', 1800, 0.7, 0.3, 0.16, 0.05); }, 0.5);
sound('wrench', 0.45, (o) => { for (let i = 0; i < 5; i++) { ring(o, i * 0.045, [[1900 + i * 70, 0.16, 0.018], [3300, 0.08, 0.012]]); thud(o, i * 0.045, 300, 0.25, 0.012); } ring(o, 0.24, [[880, 0.22, 0.05], [1760, 0.1, 0.035]]); }, 0.4);

sound('stamp', 0.4, (o) => { thud(o, 0.002, 88, 1, 0.05); puff(o, 0, 0.09, 'band', 1100, 0.8, 0.9, 0.012, 0.0008); puff(o, 0.05, 0.25, 'high', 2600, 0.7, 0.16, 0.06, 0.01); }, 0.5);

// --- Strike: a whistle, then clapping in rhythm; and a cheer when it ends ---

sound('strike', 2.4, (o) => {
  slide(o, 0.005, 0.22, 2300, 2650, 0.32, 0.12); slide(o, 0.28, 0.5, 2300, 2700, 0.34, 0.24);
  for (const t of [0.95, 1.2, 1.45, 1.58, 1.71, 1.95]) for (let i = 0; i < 5; i++) puff(o, t + between(0, 0.022), 0.05, 'band', 1300 + i * 330, 1.1, 0.5, 0.014, 0.001);
}, 0.4);
sound('cheer', 1.3, (o) => { for (let i = 0; i < 7; i++) slide(o, 0.01 + i * 0.03, 0.75, 430 + i * 62, 640 + i * 88, 0.16, 0.3); puff(o, 0, 1.1, 'band', 1500, 0.6, 0.35, 0.4, 0.09); }, 0.36);
