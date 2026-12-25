// Putting something down: assets/sounds/put.wav, node tools/make_hands.mjs
// One small, round, low touch each: nothing around it.
import fs from 'node:fs';
import { bq } from './sound_kit.mjs';
const R = 48000, TAU = 2 * Math.PI;
const OUT = new URL('../assets/sounds/', import.meta.url);

/** One round touch. lasts: seconds it takes to fade; top: how much of its upper notes, for small speakers. */
function touch(seconds, at, hz, lasts, top) {
  return Float32Array.from({ length: Math.round(seconds * R) }, (_, i) => {
    const t = i / R - at, w = TAU * hz * t;
    if (t < 0) return 0;
    return Math.min(1, t / 0.004) * (Math.sin(w) * Math.exp(-t / lasts)
      + top * Math.sin(2.02 * w) * Math.exp(-t / lasts * 1.8)
      + top * 0.4 * Math.sin(3.05 * w) * Math.exp(-t / lasts * 3));
  });
}

/** `peak`: how high it goes, in decibels. The game plays effects 10 dB lower. */
function save(name, raw, peak) {
  const x = bq(bq(raw, 'low', 5200), 'high', 75);
  const end = Math.round(0.03 * R);
  for (let i = 0; i < end; i++) x[x.length - 1 - i] *= i / end;
  const gain = 10 ** (peak / 20) / x.reduce((m, v) => Math.max(m, Math.abs(v)), 0);
  const d = Buffer.alloc(44 + x.length * 2);
  d.write('RIFF', 0); d.writeUInt32LE(36 + x.length * 2, 4); d.write('WAVEfmt ', 8);
  d.writeUInt32LE(16, 16); d.writeUInt16LE(1, 20); d.writeUInt16LE(1, 22);
  d.writeUInt32LE(R, 24); d.writeUInt32LE(R * 2, 28); d.writeUInt16LE(2, 32); d.writeUInt16LE(16, 34);
  d.write('data', 36); d.writeUInt32LE(x.length * 2, 40);
  x.forEach((v, i) => d.writeInt16LE(Math.round(v * gain * 32767), 44 + i * 2));
  fs.writeFileSync(new URL(name + '.wav', OUT), d);
}

save('put', touch(0.12, 0.003, 270, 0.012, 0.25), -21);
