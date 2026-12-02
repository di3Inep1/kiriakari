// Render the existing ambient melody and cues as offline PCM audio for Godot.
const fs = require('node:fs');
const path = require('node:path');

const rate = 22050;
const notes = [0, 7, 10, 14, 19, 14, 10, 7, 3, 10, 14, 19, 22, 19, 14, 7];
const output = path.resolve(__dirname, '../content');
const pitch = (root, note) => root * 2 ** (note / 12);

function tone(samples, frequency, duration, gain, delay = 0, loop = false) {
  const attack = Math.round(.04 * rate);
  const length = Math.round(duration * rate);
  const start = Math.round(delay * rate);
  const phaseStep = frequency * Math.PI * 2 / rate;
  for (let index = 0; index < length; index++) {
    const position = loop ? (start + index) % samples.length : start + index;
    if (position >= samples.length) break;
    const envelope = index < attack ? index / attack : Math.exp(-8 * (index - attack) / (length - attack));
    samples[position] += Math.sin(index * phaseStep) * gain * envelope * .21;
  }
}

function save(name, samples) {
  const wav = Buffer.alloc(44 + samples.length * 2);
  wav.write('RIFF', 0);
  wav.writeUInt32LE(wav.length - 8, 4);
  wav.write('WAVEfmt ', 8);
  wav.writeUInt32LE(16, 16);
  wav.writeUInt16LE(1, 20);
  wav.writeUInt16LE(1, 22);
  wav.writeUInt32LE(rate, 24);
  wav.writeUInt32LE(rate * 2, 28);
  wav.writeUInt16LE(2, 32);
  wav.writeUInt16LE(16, 34);
  wav.write('data', 36);
  wav.writeUInt32LE(samples.length * 2, 40);
  samples.forEach((sample, index) => wav.writeInt16LE(Math.round(sample * 32767), 44 + index * 2));
  fs.writeFileSync(path.join(output, name + '.wav'), wav);
}

const ambience = new Float32Array(Math.round(notes.length * 1.7 * rate));
const harmonics = new Float32Array(ambience.length);
notes.forEach((note, index) => {
  const at = index * 1.7, fundamental = pitch(220, note);
  tone(ambience, fundamental, 3.6, .12, at, true);
  tone(ambience, fundamental * .5, 4.8, .11, at + .25, true);
  if (index % 4 === 3) tone(ambience, 110, 6, .12, at, true);
  tone(harmonics, fundamental * 2, 2.8, .14, at + .5, true);
});
save('score', ambience);
save('score-echo', harmonics);
const chime = new Float32Array(Math.round(3.4 * rate));
[0, 4, 7, 12].forEach((note, index) => tone(chime, pitch(440, note), 2.8, .22, index * .16));
save('chime', chime);
const bell = new Float32Array(Math.round(4.0 * rate));
tone(bell, 146.83, 3.8, .58);
tone(bell, 311, 2.9, .23);
tone(bell, 466, 1.7, .15);
save('bell', bell);

// Eerie micro-horror whisper: cold wind swell + faint dissonant minor-second harmonics.
const whisper = new Float32Array(Math.round(2.6 * rate));
let noiseState = 0x13579bdf;
let lp1 = 0, lp2 = 0, lp3 = 0;
for (let i = 0; i < whisper.length; i++) {
  noiseState = (Math.imul(noiseState, 1664525) + 1013904223) >>> 0;
  const white = (noiseState / 0xFFFFFFFF) * 2 - 1;
  // Soft bandpass wind texture
  lp1 += 0.065 * (white - lp1);
  lp2 += 0.028 * (lp1 - lp2);
  lp3 += 0.008 * (white - lp3);
  const breath = lp1 - lp2 * 0.72 + lp3 * 0.35;
  const t = i / rate;
  const env = Math.sin(Math.min(1, t / 2.6) * Math.PI) ** 1.65;
  const tremor = 0.78 + 0.22 * Math.sin(t * 9.4 + Math.sin(t * 2.3) * 1.4);
  whisper[i] = breath * env * tremor * 0.34;
}
tone(whisper, 220.0, 2.3, .085, .14);
tone(whisper, 233.08, 2.1, .072, .22);
tone(whisper, 659.25, 1.6, .048, .36);
tone(whisper, 622.25, 1.4, .042, .48);
for (let i = 0; i < whisper.length; i++) whisper[i] = Math.max(-0.92, Math.min(0.92, whisper[i]));
save('whisper', whisper);

// Hollow clock-escapement / wooden creak tick for sitting, dials, and 23:59 beats.
const tick = new Float32Array(Math.round(0.95 * rate));
for (let i = 0; i < tick.length; i++) {
  const t = i / rate;
  const clickEnv = Math.exp(-t * 95);
  const bodyEnv = Math.exp(-t * 14);
  const echoT = Math.max(0, t - 0.14);
  const echoEnv = t >= 0.14 ? Math.exp(-echoT * 18) * 0.28 : 0;
  const click = (Math.sin(t * 1320 * Math.PI * 2) * 0.55 + Math.sin(t * 810 * Math.PI * 2) * 0.45) * clickEnv * 0.32;
  const body = Math.sin(t * 293.66 * Math.PI * 2) * bodyEnv * 0.11;
  const echo = Math.sin(echoT * 587.33 * Math.PI * 2) * echoEnv * 0.08;
  tick[i] = Math.max(-0.92, Math.min(0.92, click + body + echo));
}
save('tick', tick);

// Ethereal lantern era-tuning harmonic shimmer.
const era = new Float32Array(Math.round(1.9 * rate));
[0, 5, 7, 12, 17].forEach((note, index) => {
  tone(era, pitch(392, note), 1.45, .145 - index * .014, index * .085);
});
tone(era, 196.0, 1.7, .12, .02);
for (let i = 0; i < era.length; i++) era[i] = Math.max(-0.92, Math.min(0.92, era[i]));
save('era', era);
