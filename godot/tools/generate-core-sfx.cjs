// Rebuild the core sound effects from oscillators, filters and seeded noise.
// Pass an output directory to compare a fresh render with the shipped WAVs.
const fs = require('node:fs');
const path = require('node:path');

const output = path.resolve(process.argv[2] ?? path.join(__dirname, '../content'));
const rate = 22050;
const tau = 2 * Math.PI;
fs.mkdirSync(output, {recursive: true});

function noiseGenerator(seed) {
  let state = seed >>> 0;
  return () => {
    state = (Math.imul(state, 1664525) + 1013904223) >>> 0;
    return state / 0x80000000 - 1;
  };
}

function smoothRise(progress) {
  const bounded = Math.max(0, Math.min(1, progress));
  return bounded * bounded * (3 - 2 * bounded);
}

function edgeEnvelope(time, duration, attack, release) {
  return smoothRise(time / attack) * smoothRise((duration - time) / release);
}

function save(name, samples, sampleRate, targetRmsDb, maximumPeakDb) {
  const mean = samples.reduce((sum, sample) => sum + sample, 0) / samples.length;
  const periodic = name === 'rain';
  // Weight DC correction by the signal magnitude, preserving silent intervals.
  const correctionWeight = periodic ? samples.length
    : samples.reduce((sum, sample) => sum + Math.abs(sample), 0);
  for (let i = 0; i < samples.length; i++) {
    const weight = periodic ? 1 : Math.abs(samples[i]);
    samples[i] -= mean * samples.length * weight / correctionWeight;
  }
  const rms = Math.sqrt(samples.reduce((sum, sample) => sum + sample * sample, 0) / samples.length);
  const peak = samples.reduce((maximum, sample) => Math.max(maximum, Math.abs(sample)), 0);
  const gain = Math.min(10 ** (targetRmsDb / 20) / rms, 10 ** (maximumPeakDb / 20) / peak);
  const wav = Buffer.alloc(44 + samples.length * 2);
  wav.write('RIFF', 0);
  wav.writeUInt32LE(wav.length - 8, 4);
  wav.write('WAVEfmt ', 8);
  wav.writeUInt32LE(16, 16);
  wav.writeUInt16LE(1, 20);
  wav.writeUInt16LE(1, 22);
  wav.writeUInt32LE(sampleRate, 24);
  wav.writeUInt32LE(sampleRate * 2, 28);
  wav.writeUInt16LE(2, 32);
  wav.writeUInt16LE(16, 34);
  wav.write('data', 36);
  wav.writeUInt32LE(samples.length * 2, 40);
  for (let i = 0; i < samples.length; i++) {
    wav.writeInt16LE(Math.round(samples[i] * gain * 32767), 44 + i * 2);
  }
  fs.writeFileSync(path.join(output, name + '.wav'), wav);
}

// Continuous rain combines fine surface spray and slower filtered wash.
// Repeating the same noise period warms the filters into a periodic state.
const rain = new Float64Array(176400);
let spray = 0;
let wash = 0;
for (let pass = 0; pass < 3; pass++) {
  const noise = noiseGenerator(0x59a8b31d);
  for (let i = 0; i < rain.length; i++) {
    const white = noise();
    spray += .16 * (white - spray);
    wash += .026 * (spray - wash);
    const time = i / rate;
    const movement = .91 + .055 * Math.sin(tau * time / 8) + .035 * Math.sin(tau * time / 4);
    rain[i] = (.82 * spray - .32 * wash + .018 * white) * movement;
  }
}
save('rain', rain, rate, -29.25877, -16.9);

// Two soft low-frequency pulses followed by the existing quiet interval.
const heartbeat = new Float64Array(36382);
for (const [onset, strength, frequency, decay, attack] of [[.025, 1, 52, 11, .075], [.305, .67, 45, 14, .025]]) {
  for (let i = 0; i < heartbeat.length; i++) {
    const age = i / rate - onset;
    if (age < 0 || age > .46) continue;
    const envelope = smoothRise(age / attack) * Math.exp(-age * decay) * smoothRise((.46 - age) / .04);
    heartbeat[i] += strength * envelope * (Math.sin(tau * frequency * age) + .10 * Math.sin(tau * 2 * frequency * age));
  }
}
save('heartbeat', heartbeat, rate, -22.74824, -5.3);

// Short wooden latch movement, with a damped panel resonance and a soft latch click.
const door = new Float64Array(5512);
const latchNoise = noiseGenerator(0x34bd8137);
let latchBody = 0;
for (let i = 0; i < door.length; i++) {
  const time = i / rate;
  const white = latchNoise();
  latchBody += .12 * (white - latchBody);
  const panel = (.25 * Math.sin(tau * 180 * time) + .45 * Math.sin(tau * 320 * time)
    + .12 * Math.sin(tau * 660 * time)) * Math.exp(-time * 18);
  const latch = 1.3 * latchBody * Math.exp(-time * 23) + .06 * white * Math.exp(-time * 70);
  const contact = Math.tanh(3 * (panel + latch)) / 3;
  door[i] = edgeEnvelope(time, (door.length - 1) / rate, .003, .016) * contact;
}
save('door', door, rate, -25.76976, -12.2);

// A strike on the matchbox followed by a brief filtered ignition flare.
const match = new Float64Array(9702);
const matchNoise = noiseGenerator(0xa48c5971);
let flame = 0;
let friction = 0;
for (let i = 0; i < match.length; i++) {
  const time = i / rate;
  const white = matchNoise();
  friction += .62 * (white - friction);
  flame += .055 * (white - flame);
  const scrape = (friction - flame) * Math.exp(-time * 55);
  const ignite = Math.exp(-(((time - .125) / .070) ** 2)) * (1.1 * flame + .075 * white);
  match[i] = edgeEnvelope(time, (match.length - 1) / rate, .008, .025) * Math.tanh(2 * (scrape + ignite)) / 2;
}
save('match', match, rate, -26.29025, -9.6);

// A single dry paper flick, with quiet ends to avoid a truncated waveform.
const page = new Float64Array(1653);
const pageNoise = noiseGenerator(0x814a03b9);
let paperBody = 0;
let paperLow = 0;
for (let i = 0; i < page.length; i++) {
  const time = i / rate;
  const white = pageNoise();
  paperBody += .43 * (white - paperBody);
  paperLow += .045 * (paperBody - paperLow);
  page[i] = (paperBody - paperLow) * Math.exp(-time * 48)
    * edgeEnvelope(time, (page.length - 1) / rate, .005, .009);
}
save('page', page, rate, -33.3228, -19.8);

// Two soft rising tones identify acquiring an object without a sharp terminal edge.
const pickup = new Float64Array(7497);
for (const [onset, frequency, strength] of [[0, 659.25, .82], [.08, 987.77, 1]]) {
  for (let i = 0; i < pickup.length; i++) {
    const time = i / rate;
    const age = time - onset;
    if (age < 0) continue;
    const envelope = smoothRise(age / .005) * Math.exp(-age * 13)
      * smoothRise(((pickup.length - 1) / rate - time) / .022);
    pickup[i] += strength * envelope * (Math.sin(tau * frequency * age)
      + .025 * Math.sin(tau * 2 * frequency * age));
  }
}
save('pickup', pickup, rate, -19.61653, -7.3);

// A colored interference burst for DV and phone playback, with a gradual tail.
const interference = new Float64Array(12127);
const interferenceNoise = noiseGenerator(0xf81d2307);
let interferenceLow = 0;
let interferenceBass = 0;
for (let i = 0; i < interference.length; i++) {
  const time = i / rate;
  const white = interferenceNoise();
  interferenceLow += .11 * (white - interferenceLow);
  interferenceBass += .035 * (interferenceLow - interferenceBass);
  const grain = 1.1 * (interferenceLow - interferenceBass) + .018 * white;
  const flutter = .79 + .14 * Math.sin(tau * 19 * time) + .07 * Math.sin(tau * 43 * time);
  const envelope = smoothRise(time / .06) * Math.exp(-time * 4.8)
    * smoothRise(((interference.length - 1) / rate - time) / .045);
  interference[i] = Math.tanh(5 * grain) / 5 * flutter * envelope;
}
save('static', interference, rate, -20.69236, -7.6);

// The stone step has a short grit transient around a restrained heel impact.
const stone = new Float64Array(2094);
const stoneNoise = noiseGenerator(0x4073f0b1);
let stoneGrit = 0;
for (let i = 0; i < stone.length; i++) {
  const time = i / rate;
  const white = stoneNoise();
  stoneGrit += .32 * (white - stoneGrit);
  const grit = (.75 * stoneGrit + .075 * white) * Math.exp(-time * 80);
  const heel = .15 * Math.sin(tau * 190 * time) * Math.exp(-time * 120);
  stone[i] = (grit + heel) * edgeEnvelope(time, (stone.length - 1) / rate, .0015, .010);
}
save('step_stone', stone, rate, -28.27095, -10.5);

// The wooden step adds a lower panel resonance under the sole contact.
const wood = new Float64Array(2094);
const woodNoise = noiseGenerator(0x731ab24f);
let woodContact = 0;
for (let i = 0; i < wood.length; i++) {
  const time = i / rate;
  woodContact += .16 * (woodNoise() - woodContact);
  const panel = .32 * Math.sin(tau * 112 * time) * Math.exp(-time * 72)
    + .18 * Math.sin(tau * 283 * time) * Math.exp(-time * 80);
  wood[i] = (panel + 1.4 * woodContact * Math.exp(-time * 52))
    * edgeEnvelope(time, (wood.length - 1) / rate, .0015, .010);
}
save('step_wood', wood, rate, -25.10115, -9.0);

// A distant two-pipe train horn with a quiet air layer and receding tail.
const hornRate = 32000;
const horn = new Float64Array(96000);
const hornNoise = noiseGenerator(0x934cf1e7);
let hornAir = 0;
let lowerPhase = 0;
let upperPhase = 0;
for (let i = 0; i < horn.length; i++) {
  const time = i / hornRate;
  const drift = 1 + .0018 * Math.sin(tau * 4.1 * time);
  lowerPhase += tau * 220 * drift / hornRate;
  upperPhase += tau * 293.66 * drift / hornRate;
  hornAir += .06 * (hornNoise() - hornAir);
  const lowerPipe = Math.sin(lowerPhase) + .24 * Math.sin(2 * lowerPhase) + .42 * Math.sin(3 * lowerPhase);
  const upperPipe = .72 * Math.sin(upperPhase) + .6 * Math.sin(2 * upperPhase);
  const retreat = Math.exp(-Math.max(0, time - 1.1) * 3.6);
  const envelope = smoothRise(time / .13) * retreat
    * smoothRise(((horn.length - 1) / hornRate - time) / .18);
  horn[i] = (lowerPipe + upperPipe + .13 * hornAir) * envelope;
}
save('train-horn', horn, hornRate, -18.96236, -7.6);
