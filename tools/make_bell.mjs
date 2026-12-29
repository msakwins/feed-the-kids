// The day starts: four notes of a small bell that go up, "à table !". assets/sounds/day_start.wav.
//   node tools/make_bell.mjs
import fs from 'fs';
import { R, TAU, E, N, bq, mix, norm, fade } from './sound_kit.mjs';

// Its partials: [times the note, how loud, seconds to fall]. Two that beat slowly make it alive.
const PARTIALS = [[1, 1, 0.9], [2.0, 0.3, 0.5], [2.99, 0.12, 0.25], [4.1, 0.05, 0.1]];
const NOTES = [[0, 'G4', 0.85], [0.2, 'C5', 0.9], [0.4, 'E5', 0.95], [0.6, 'G5', 1]]; // when, which, how loud

const bell = (hz, len) => E(len).map((_, i) => {
  const t = i / R;
  let sum = 0;
  for (const [times, loud, falls] of PARTIALS) {
    sum += loud * (Math.sin(TAU * hz * times * t) + 0.6 * Math.sin(TAU * hz * times * 1.0016 * t)) * Math.exp(-t / falls);
  }
  return Math.min(1, t / 0.003) * sum;
});

const all = E(2.6);
for (const [at, note, loud] of NOTES) mix(all, bell(N(note), 1.6), loud, at);
const sound = norm(fade(bq(bq(all, 'low', 4200), 'high', 220), 0.25), 0.4);

const file = Buffer.alloc(44 + sound.length * 2);
file.write('RIFF', 0);
file.writeUInt32LE(36 + sound.length * 2, 4);
file.write('WAVEfmt ', 8);
file.writeUInt32LE(16, 16);
file.writeUInt16LE(1, 20);
file.writeUInt16LE(1, 22);
file.writeUInt32LE(R, 24);
file.writeUInt32LE(R * 2, 28);
file.writeUInt16LE(2, 32);
file.writeUInt16LE(16, 34);
file.write('data', 36);
file.writeUInt32LE(sound.length * 2, 40);
sound.forEach((v, i) => file.writeInt16LE(Math.round(Math.max(-1, Math.min(1, v)) * 32767), 44 + i * 2));
fs.writeFileSync(new URL('../assets/sounds/day_start.wav', import.meta.url), file);
