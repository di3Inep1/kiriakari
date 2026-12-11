// Deterministic PCM source for the scene-specific score and railway sounds.
const fs = require('node:fs');
const path = require('node:path');

const rate = 22050;
const tau = Math.PI * 2;
const output = path.resolve(__dirname, '../content');
const hz = midi => 440 * 2 ** ((midi - 69) / 12);
const requestedClips = new Set(process.argv.slice(2));

function save(name, samples) {
  if (requestedClips.size && !requestedClips.has(name)) return;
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
  samples.forEach((sample, index) => {
    const limited = Math.max(-1, Math.min(1, sample));
    wav.writeInt16LE(Math.round(limited * 32767), 44 + index * 2);
  });
  fs.writeFileSync(path.join(output, name + '.wav'), wav);
}

function keys(samples, midi, time, gain, wrap = false) {
  const start = Math.round(time * rate);
  const frequency = hz(midi);
  for (let index = 0; index < rate * 4; index++) {
    const offset = start + index;
    if (offset >= samples.length && !wrap) break;
    const t = index / rate;
    const phase = tau * frequency * t;
    const attack = Math.min(1, t / .028);
    const release = Math.min(1, (4 - t) / .18);
    const fundamental = Math.sin(phase) * Math.exp(-t * 1.7);
    const overtones = .13 * Math.sin(phase * 2.005) * Math.exp(-t * 4.3)
      + .025 * Math.sin(phase * 3.013) * Math.exp(-t * 12);
    samples[offset % samples.length] += (fundamental + overtones) * attack * release * gain;
  }
}

const classroom = new Float32Array(32 * rate);
const phrases = [
  [0, 53, 60, 64, 67], [4, 50, 57, 60, 65], [8, 46, 53, 57, 60], [12, 48, 55, 60, 64],
  [16, 53, 60, 64, 67], [20, 50, 57, 60, 65], [24, 46, 53, 57, 62], [28, 48, 55, 62, 64],
];
for (const [at, bass, lower, middle, upper] of phrases) {
  keys(classroom, bass, at, .079, true);
  keys(classroom, lower, at + .62, .048, true);
  keys(classroom, middle, at + 1.18, .047, true);
  keys(classroom, upper, at + 2.36, .056, true);
}
save('score-classroom', classroom);

const departure = new Float32Array(Math.round(4.4 * rate));
keys(departure, 53, 0, .081);
keys(departure, 60, .18, .06);
keys(departure, 64, .53, .055);
keys(departure, 69, 1.12, .06);
keys(departure, 67, 1.86, .04);
for (let i = 0; i < departure.length; i++) {
  departure[i] *= Math.min(1, (departure.length - i - 1) / (.55 * rate));
}
save('score-departure', departure);

// Render the carriage as filtered vibration with quiet pairs of rail joints.
// Warm up the filter using the same sixteen seconds of noise for a clean loop.
const train = new Float32Array(16 * rate);
let wheel = 0;
let chassis = 0;
for (let pass = 0; pass < 2; pass++) {
  let seed = 0x4a2c1811;
  for (let i = 0; i < train.length; i++) {
    seed = (Math.imul(seed, 1664525) + 1013904223) >>> 0;
    const noise = seed / 0x80000000 - 1;
    wheel += (noise - wheel) * .055;
    chassis += (wheel - chassis) * .018;
    const t = i / rate;
    const interval = t % .8;
    const knock = interval * Math.exp(-interval * 38) * 75
      + (interval > .12 ? .45 * (interval - .12) * Math.exp(-(interval - .12) * 45) * 90 : 0);
    const movement = .8 + .2 * Math.sin(tau * t / 8);
    train[i] = .16 * chassis * movement + .022 * wheel
      + Math.sin(tau * 86 * t) * .014 * knock;
  }
}
save('train-carriage', train);

const tunnel = new Float32Array(Math.round(1.55 * rate));
for (let i = 0; i < tunnel.length; i++) {
  const t = i / rate;
  const envelope = Math.min(1, t / .18) * Math.exp(-t * 2.6)
    * Math.min(1, (tunnel.length - i - 1) / (.12 * rate));
  tunnel[i] = (1.5 * train[i] + Math.sin(tau * (66 * t - 2.0 * t * t)) * .07) * envelope;
}
save('train-tunnel', tunnel);

// Tires and a low engine heard through Mio's closed upstairs window.
const car = new Float32Array(Math.round(2.45 * rate));
let noiseSeed = 314117;
let tread = 0;
let windowRumble = 0;
let enginePhase = 0;
for (let i = 0; i < car.length; i++) {
  const t = i / rate;
  const distance = (t - 0.95) / 0.42;
  const proximity = 1 / (1 + distance * distance);
  const edge = Math.min(1, t / 0.16, (car.length - 1 - i) / (0.38 * rate));
  noiseSeed = (Math.imul(noiseSeed, 1664525) + 1013904223) >>> 0;
  tread += (noiseSeed / 0x80000000 - 1 - tread) * (0.14 + 0.20 * proximity);
  windowRumble += (tread - windowRumble) * 0.05;
  enginePhase += tau * (82 - 12 * Math.tanh(distance)) / rate;
  const motor = Math.sin(enginePhase) + 0.35 * Math.sin(2 * enginePhase);
  car[i] = edge * proximity * (0.38 * tread + 0.43 * windowRumble + 0.075 * motor);
}
save('passing-car', car);

// Two knuckles on the same wooden window frame, the second tap slightly softer.
const windowKnocks = new Float32Array(Math.round(.58 * rate));
for (const [onset, strength] of [[.02, .85], [.25, .65]]) {
  for (let i = 0; i < .25 * rate; i++) {
    const t = i / rate;
    const attack = Math.min(1, t / .0015);
    const body = .55 * Math.sin(tau * 295 * t) * Math.exp(-t * 37);
    const click = .30 * Math.sin(tau * 1070 * t) * Math.exp(-t * 125);
    windowKnocks[Math.round(onset * rate) + i] += strength * attack * (body + click);
  }
}
save('window-knocks', windowKnocks);

// The PA test reel always reproduces the same two tones and tail of tape hiss.
const schoolDouble = new Float32Array(Math.round(1.38 * rate));
let hiss = 413;
for (let i = 0; i < schoolDouble.length; i++) {
  const t = i / rate;
  const age = t < .48 ? t - .06 : t - .48;
  if (age >= 0 && age < .29) {
    const frequency = t < .48 ? 584 : 438;
    schoolDouble[i] = .36 * Math.sin(tau * frequency * age)
      * Math.min(1, age / .014) * Math.min(1, (.29 - age) / .038) * Math.exp(-age * 3.8);
  }
  hiss = (Math.imul(hiss, 1664525) + 1013904223) >>> 0;
  if (t > .9 && t < 1.26) {
    schoolDouble[i] += (hiss / 0x80000000 - 1) * .054 * Math.sin(Math.PI * (t - .9) / .36);
  }
}
save('school-double', schoolDouble);

const schoolLong = new Float32Array(rate);
for (let i = 0; i < schoolLong.length; i++) {
  const t = i / rate;
  const envelope = Math.max(0, Math.min(1, t / .016, (.9 - t) / .08));
  schoolLong[i] = .26 * envelope * Math.sin(tau * 523.25 * t);
}
save('school-long', schoolLong);

// A soft heel on damp soil with a short scuff of grit at the toe.
const woodlandStep = new Float32Array(Math.round(.16 * rate));
let gritSeed = 307;
let grit = 0;
for (let i = 0; i < woodlandStep.length; i++) {
  const t = i / rate;
  gritSeed = (Math.imul(gritSeed, 1664525) + 1013904223) >>> 0;
  grit += .21 * ((gritSeed / 0x80000000 - 1) - grit);
  const heel = .34 * Math.sin(tau * (102 - 132 * t) * t) * Math.exp(-t * 41);
  const scuff = grit * (.19 * Math.exp(-t * 27) + .12 * Math.exp(-Math.abs(t - .073) * 58));
  woodlandStep[i] = Math.min(1, t / .009, (.16 - t) / .02) * (heel + scuff);
}
save('step-woodland', woodlandStep);

// A shallow current over gravel. Repeat the noise to warm the filters across the loop seam.
const current = new Float32Array(12 * rate);
let surface = 0;
let undertow = 0;
for (let pass = 0; pass < 2; pass++) {
  let seed = 0x2b6291;
  for (let i = 0; i < current.length; i++) {
    seed = (Math.imul(seed, 1664525) + 1013904223) >>> 0;
    const sample = seed / 0x80000000 - 1;
    surface += .35 * (sample - surface);
    undertow += .025 * (surface - undertow);
    const t = i / rate;
    const swell = .80 + .12 * Math.sin(tau * t / 6) + .08 * Math.sin(tau * t / 4);
    current[i] = ((surface - undertow) * .33 + undertow * 1.35) * swell;
  }
}
save('east-bank-current', current);
