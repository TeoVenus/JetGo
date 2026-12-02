// Renders every sound definition in sfx/*.json to a 16-bit mono WAV inside the Godot
// project, then prints measurements (length, peak, loudness, leading silence).
//
// Usage (from this folder):   npm run render            all sounds
//                             npm run render -- hop     only sfx/hop.json
//
// A definition file:
// {
//   "brief": "What it should sound like", // the sound designer's brief; not rendered
//   "output": "player/sounds/hop.wav",        // path inside the Godot project
//   "gain_db": -2,                     // optional: after normalizing, e.g. to level variants
//   "loop_seconds": 0.5,               // optional: a seamless loop of exactly this length;
//                                      // sound past the end wraps onto the start. Set the
//                                      // .wav's import Loop Mode to Forward in Godot.
//   "layers": [                        // mixed together; one layer is enough
//     { "sfxr": { ...jsfxr params... } },                      // a single sfxr sound
//     { "delay": 0.05, "sfxr": { ... } },                      // starts 50 ms later
//     { "gain_db": -6, "swoosh": { ... } },                    // any layer: mix level
//     { "instrument": { ...jsfxr params... },                  // a melody: one sfxr
//       "notes": [["C5", 0.08], ["E5", 0.08], ["G5", 0.25]] }, // note per entry
//     { "swoosh": { "seconds": 0.12, "swell": 0.4,              // smooth air: filtered
//       "from_hz": 1900, "to_hz": 1200, "q": 0.9 } }           // white noise, see below
//   ]
// }
// A note is [name, seconds until the next note starts, optional seconds it sounds,
// optional param overrides]. Each note's sustain is set from how long it sounds (default:
// until the next note). sfxr params are the same 0..1 slider values as on sfxr.me, so any
// "sfxr" block can be pasted there to audition and tweak by ear.

import { createRequire } from "node:module";
import { readFileSync, readdirSync, writeFileSync, mkdirSync } from "node:fs";
import { dirname, join, basename } from "node:path";
import { fileURLToPath } from "node:url";

const require = createRequire(import.meta.url);
const { Params, SoundEffect } = require("jsfxr");

const HERE = dirname(fileURLToPath(import.meta.url));
const SFX_DIR = join(HERE, "sfx");
// The Godot project folder (the one with project.godot), relative to the repo root.
const GODOT_PROJECT_FOLDER = "game";
const PROJECT_DIR = join(HERE, "..", "..", GODOT_PROJECT_FOLDER);
const SAMPLE_RATE = 44100;
const PEAK_DBFS = -1.0;
const FADE_OUT_SECONDS = 0.005;
const SILENCE = 1e-4;

// Slider value conversions, measured against jsfxr's output:
// pitch Hz = 3528 * (v^2 + 0.001), envelope stage seconds = v^2 * 100000 / 44100.
function sliderForHz(hz) {
  return Math.sqrt(hz / ((8 * SAMPLE_RATE) / 100) - 0.001);
}

function sliderForSeconds(seconds) {
  return Math.min(1, Math.sqrt((seconds * SAMPLE_RATE) / 100000));
}

// An envelope stage of exactly 0 makes jsfxr divide 0 by 0; the shortest real stage
// sounds the same.
const MIN_ENVELOPE = 0.01;

const NOTE_INDEX = { C: 0, D: 2, E: 4, F: 5, G: 7, A: 9, B: 11 };

function noteHz(name) {
  const match = /^([A-G])(#|b)?(-?\d)$/.exec(name);
  if (!match) throw new Error(`Bad note name "${name}"`);
  const semitone = NOTE_INDEX[match[1]] + (match[2] === "#" ? 1 : match[2] === "b" ? -1 : 0);
  const midi = (Number(match[3]) + 1) * 12 + semitone;
  return 440 * Math.pow(2, (midi - 69) / 12);
}

// Deterministic noise, so re-rendering an unchanged definition gives an identical file.
function seededRandom(seed) {
  let state = seed >>> 0;
  return () => {
    state = (state + 0x6d2b79f5) >>> 0;
    let t = state;
    t = Math.imul(t ^ (t >>> 15), t | 1);
    t ^= t + Math.imul(t ^ (t >>> 7), t | 61);
    return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
  };
}

function hashString(text) {
  let hash = 2166136261;
  for (const char of text) hash = Math.imul(hash ^ char.charCodeAt(0), 16777619);
  return hash >>> 0;
}

function renderSfxr(params) {
  const p = new Params();
  p.fromJSON({ sound_vol: 0.5, ...params, sample_rate: SAMPLE_RATE, sample_size: 16 });
  for (const stage of ["p_env_attack", "p_env_sustain", "p_env_decay"]) {
    p[stage] = Math.max(p[stage], MIN_ENVELOPE);
  }
  return Float32Array.from(new SoundEffect(p).getRawBuffer().normalized);
}

// A breath of air: white noise through a band-pass filter whose center glides from
// from_hz to to_hz (moving air drops slightly in pitch), shaped by a smooth swell with no
// attack transient. swell is the fraction of the length spent rising; q is how narrow
// (tonal) the band is, lower is airier. A gentle two-pole low-pass at lowpass_hz takes the
// hiss off the top. sfxr's own noise is too steppy and gritty for this.
function renderSwoosh({ seconds, swell = 0.4, from_hz, to_hz, q = 0.9, lowpass_hz = 3500 }) {
  const n = Math.round(seconds * SAMPLE_RATE);
  const out = new Float32Array(n);
  const smoothing = 1 - Math.exp((-2 * Math.PI * lowpass_hz) / SAMPLE_RATE);
  let x1 = 0, x2 = 0, y1 = 0, y2 = 0, low1 = 0, low2 = 0;
  for (let i = 0; i < n; i++) {
    const t = i / n;
    const hz = from_hz * Math.pow(to_hz / from_hz, t);
    const w0 = (2 * Math.PI * hz) / SAMPLE_RATE;
    const alpha = Math.sin(w0) / (2 * q);
    const a0 = 1 + alpha;
    const x = Math.random() * 2 - 1;
    const y = (alpha * x - alpha * x2 + 2 * Math.cos(w0) * y1 - (1 - alpha) * y2) / a0;
    x2 = x1; x1 = x; y2 = y1; y1 = y;
    low1 += smoothing * (y - low1);
    low2 += smoothing * (low1 - low2);
    const envelope = t < swell
      ? Math.sin((Math.PI / 2) * (t / swell)) ** 2
      : Math.cos((Math.PI / 2) * ((t - swell) / (1 - swell))) ** 2;
    out[i] = low2 * envelope;
  }
  return out;
}

function renderNotes(instrument, notes) {
  const parts = [];
  let start = 0;
  for (const [name, step, soundsFor, overrides] of notes) {
    if (name !== "rest") {
      const params = {
        ...instrument,
        p_base_freq: sliderForHz(noteHz(name)),
        p_env_sustain: sliderForSeconds(soundsFor ?? step),
        ...overrides,
      };
      parts.push({ start, samples: renderSfxr(params) });
    }
    start += step;
  }
  return mix(parts);
}

function mix(parts) {
  const length = Math.max(...parts.map((part) =>
    Math.round(part.start * SAMPLE_RATE) + part.samples.length));
  const out = new Float32Array(length);
  for (const part of parts) {
    const offset = Math.round(part.start * SAMPLE_RATE);
    part.samples.forEach((value, i) => { out[offset + i] += value; });
  }
  return out;
}

// Folds the samples into exactly `seconds`: everything past the end is added back onto
// the start, so a sound that rings over the loop point continues seamlessly.
function wrapLoop(samples, seconds) {
  const out = new Float32Array(Math.round(seconds * SAMPLE_RATE));
  samples.forEach((value, i) => { out[i % out.length] += value; });
  return out;
}

function finish(samples, gainDb = 0, loopSeconds = 0) {
  let out;
  if (loopSeconds) {
    out = wrapLoop(samples, loopSeconds);
  } else {
    let end = samples.length;
    while (end > 0 && Math.abs(samples[end - 1]) < SILENCE) end--;
    out = samples.slice(0, end);
  }
  const peak = out.reduce((max, value) => Math.max(max, Math.abs(value)), 0);
  const gain = (peak > 0 ? Math.pow(10, PEAK_DBFS / 20) / peak : 1) * Math.pow(10, gainDb / 20);
  // A loop has no end to fade: its last sample runs on into its first.
  const fade = loopSeconds ? 0 : Math.min(out.length, Math.round(FADE_OUT_SECONDS * SAMPLE_RATE));
  for (let i = 0; i < out.length; i++) {
    const fadeGain = i >= out.length - fade ? (out.length - i) / fade : 1;
    out[i] *= gain * fadeGain;
  }
  return out;
}

function wavBytes(samples) {
  const data = Buffer.alloc(samples.length * 2);
  samples.forEach((value, i) => {
    data.writeInt16LE(Math.max(-32768, Math.min(32767, Math.round(value * 32767))), i * 2);
  });
  const header = Buffer.alloc(44);
  header.write("RIFF", 0);
  header.writeUInt32LE(36 + data.length, 4);
  header.write("WAVEfmt ", 8);
  header.writeUInt32LE(16, 16);
  header.writeUInt16LE(1, 20); // PCM
  header.writeUInt16LE(1, 22); // mono
  header.writeUInt32LE(SAMPLE_RATE, 24);
  header.writeUInt32LE(SAMPLE_RATE * 2, 28);
  header.writeUInt16LE(2, 32);
  header.writeUInt16LE(16, 34);
  header.write("data", 36);
  header.writeUInt32LE(data.length, 40);
  return Buffer.concat([header, data]);
}

// In-place radix-2 FFT; re and im have a power-of-two length.
function fft(re, im) {
  const n = re.length;
  for (let i = 1, j = 0; i < n; i++) {
    let bit = n >> 1;
    for (; j & bit; bit >>= 1) j ^= bit;
    j ^= bit;
    if (i < j) {
      [re[i], re[j]] = [re[j], re[i]];
      [im[i], im[j]] = [im[j], im[i]];
    }
  }
  for (let size = 2; size <= n; size <<= 1) {
    const angle = (-2 * Math.PI) / size;
    for (let start = 0; start < n; start += size) {
      for (let k = 0; k < size / 2; k++) {
        const wr = Math.cos(angle * k), wi = Math.sin(angle * k);
        const a = start + k, b = a + size / 2;
        const tr = re[b] * wr - im[b] * wi, ti = re[b] * wi + im[b] * wr;
        re[b] = re[a] - tr; im[b] = im[a] - ti;
        re[a] += tr; im[a] += ti;
      }
    }
  }
}

// Brightness: the spectral centroid (where the energy sits, in Hz) and the share of
// energy above 6 kHz, the band that makes a sound harsh or hissy.
function spectrum(samples) {
  let n = 1;
  while (n < samples.length) n <<= 1;
  const re = new Float64Array(n), im = new Float64Array(n);
  re.set(samples);
  fft(re, im);
  let total = 0, weighted = 0, high = 0;
  for (let k = 1; k < n / 2; k++) {
    const power = re[k] * re[k] + im[k] * im[k];
    const hz = (k * SAMPLE_RATE) / n;
    total += power;
    weighted += power * hz;
    if (hz > 6000) high += power;
  }
  return { centroidHz: Math.round(weighted / total), highPct: Math.round((100 * high) / total) };
}

function measure(samples) {
  const rms = Math.sqrt(samples.reduce((sum, v) => sum + v * v, 0) / samples.length);
  let lead = 0;
  while (lead < samples.length && Math.abs(samples[lead]) < 0.01) lead++;
  let peakAt = 0;
  samples.forEach((v, i) => { if (Math.abs(v) > Math.abs(samples[peakAt])) peakAt = i; });
  return {
    ms: Math.round((samples.length / SAMPLE_RATE) * 1000),
    rmsDb: (20 * Math.log10(rms)).toFixed(1),
    leadMs: ((lead / SAMPLE_RATE) * 1000).toFixed(1),
    peakMs: ((peakAt / SAMPLE_RATE) * 1000).toFixed(0),
    ...spectrum(samples),
  };
}

const only = process.argv[2];
const files = readdirSync(SFX_DIR).filter((f) => f.endsWith(".json")).sort()
  .filter((f) => !only || basename(f, ".json") === only);
if (files.length === 0) throw new Error(`No definitions found${only ? ` for "${only}"` : ""}`);

console.log("sound".padEnd(16), "output".padEnd(32), "ms".padStart(5), "rms dB".padStart(7),
  "lead ms".padStart(8), "peak at".padStart(8), "centroid".padStart(9), ">6kHz".padStart(6));
for (const file of files) {
  const definition = JSON.parse(readFileSync(join(SFX_DIR, file), "utf8"));
  Math.random = seededRandom(hashString(file));
  const parts = definition.layers.map((layer) => {
    const samples = layer.notes ? renderNotes(layer.instrument, layer.notes)
      : layer.swoosh ? renderSwoosh(layer.swoosh) : renderSfxr(layer.sfxr);
    const gain = Math.pow(10, (layer.gain_db ?? 0) / 20);
    return { start: layer.delay ?? 0, samples: samples.map((value) => value * gain) };
  });
  const samples = finish(mix(parts), definition.gain_db, definition.loop_seconds);
  const outPath = join(PROJECT_DIR, definition.output);
  mkdirSync(dirname(outPath), { recursive: true });
  writeFileSync(outPath, wavBytes(samples));
  const m = measure(samples);
  console.log(basename(file, ".json").padEnd(16), definition.output.padEnd(32),
    String(m.ms).padStart(5), m.rmsDb.padStart(7), m.leadMs.padStart(8),
    `${m.peakMs} ms`.padStart(8), `${m.centroidHz} Hz`.padStart(9), `${m.highPct}%`.padStart(6));
}
