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
