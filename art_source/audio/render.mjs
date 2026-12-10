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
//       "from_hz": 1900, "to_hz": 1200, "q": 0.9 } },          // white noise, see below
//     { "crackle": { "seconds": 0.5, "rate": [[0, 200], [0.5, 20]], // random clicks of
//       "click_ms": 2, "from_hz": 1500, "to_hz": 5000 } },     // noise, see below
//     { "zaps": { "seconds": 0.8, "rate": [[0, 20]],          // random bursts of
//       "length_ms": [20, 90], "hold_hz": [400, 4000] } },     // crunchy noise, see below
//     { "voice": { "pitch": [[0, 220], [0.5, 260]],             // a voice, see below
//       "vowels": [[0, "ng"], [0.5, "a"]], "amp": [[0, 0], [0.05, 1], [0.5, 0]] } },
//     { "tremolo": { "hz": 16, "depth": 0.6, "until": 0.8 }, "sfxr": { ... } } // any layer:
//   ]                                  // pulses its level (a shaking, stuttering sound)
// }
// Time curves such as [[0, 200], [0.5, 20]] are [seconds, value] points with straight
// lines between them, holding the end values outside them.
// A note is [name, seconds until the next note starts, optional seconds it sounds,
// optional param overrides]. Each note's sustain is set from how long it sounds (default:
// until the next note); a step of 0 starts the next note with it (a chord), and the name
// "rest" is a silence. A note sounds at most about 2.3 s (sfxr's longest sustain), so hold
// long chords by playing them again. sfxr params are the same 0..1 slider values as on
// sfxr.me, so any "sfxr" block can be pasted there to audition and tweak by ear.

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

// The value of a time curve ([[seconds, value], ...]) at `seconds`.
function curveAt(points, seconds) {
  if (seconds <= points[0][0]) return points[0][1];
  for (let i = 1; i < points.length; i++) {
    const [t1, v1] = points[i];
    if (seconds <= t1) {
      const [t0, v0] = points[i - 1];
      return t1 === t0 ? v1 : v0 + ((v1 - v0) * (seconds - t0)) / (t1 - t0);
    }
  }
  return points[points.length - 1][1];
}

function curveEnd(points) {
  return points[points.length - 1][0];
}

// A band-pass biquad (constant 0 dB peak) whose center and width can change every
// sample. process(x, hz, q) returns the filtered sample.
function bandPass() {
  let x1 = 0, x2 = 0, y1 = 0, y2 = 0;
  return (x, hz, q) => {
    const w0 = (2 * Math.PI * Math.min(hz, SAMPLE_RATE * 0.45)) / SAMPLE_RATE;
    const alpha = Math.sin(w0) / (2 * q);
    const y = (alpha * x - alpha * x2 + 2 * Math.cos(w0) * y1 - (1 - alpha) * y2) / (1 + alpha);
    x2 = x1; x1 = x; y2 = y1; y1 = y;
    return y;
  };
}

// Crackle: sparks or a fire. Short clicks of noise at random times, `rate` (a time
// curve) clicks a second, each decaying over click_ms, of random strength, band-passed
// between from_hz and to_hz. Denser and shorter clicks sound electric, sparse and softer
// ones like burning.
function renderCrackle({ seconds, rate, click_ms = 2, from_hz = 600, to_hz = 4000 }) {
  const n = Math.round(seconds * SAMPLE_RATE);
  const out = new Float32Array(n);
  const decay = Math.exp(-1 / ((click_ms / 1000) * SAMPLE_RATE));
  const high = 1 - Math.exp((-2 * Math.PI * from_hz) / SAMPLE_RATE);
  const low = 1 - Math.exp((-2 * Math.PI * to_hz) / SAMPLE_RATE);
  let level = 0, strength = 0, hp = 0, lp1 = 0, lp2 = 0;
  for (let i = 0; i < n; i++) {
    if (Math.random() < curveAt(rate, i / SAMPLE_RATE) / SAMPLE_RATE) {
      level = 1;
      strength = 0.25 + 0.75 * Math.random() ** 2;
    }
    const x = (Math.random() * 2 - 1) * level * strength;
    level *= decay;
    hp += high * (x - hp);
    lp1 += low * (x - hp - lp1);
    lp2 += low * (lp1 - lp2);
    out[i] = lp2;
  }
  return out;
}

// Zaps: short bursts of crunchy noise at random times, `rate` (a time curve) bursts a
// second, none alike, so nothing repeats evenly and no pitch can form (an even buzz or
// pulse rings like a string). Each burst lasts a random time within length_ms, and is
// noise held for steps at a random rate within hold_hz (its grit: low is crunchy, high
// is fizzy) that sweeps up or down by up to an octave over the burst; it snaps in and
// dies away, at a random strength. All is band-passed between from_hz and to_hz.
function renderZaps({ seconds, rate, length_ms = [20, 90], hold_hz = [400, 4000],
  from_hz = 150, to_hz = 4500 }) {
  const n = Math.round(seconds * SAMPLE_RATE);
  const out = new Float32Array(n);
  const between = (low, high) => low + (high - low) * Math.random();
  for (let i = 0; i < n; i++) {
    if (Math.random() >= curveAt(rate, i / SAMPLE_RATE) / SAMPLE_RATE) continue;
    const length = Math.round((between(...length_ms) / 1000) * SAMPLE_RATE);
    const startHz = hold_hz[0] * Math.pow(hold_hz[1] / hold_hz[0], Math.random());
    const sweep = Math.pow(2, between(-1, 1));
    const strength = between(0.4, 1);
    let step = 0, value = 0;
    for (let j = 0; j < length && i + j < n; j++) {
      const t = j / length;
      step += (startHz * Math.pow(sweep, t)) / SAMPLE_RATE;
      if (step >= 1 || j === 0) {
        step %= 1;
        value = Math.random() * 2 - 1;
      }
      const envelope = Math.min(1, j / (0.002 * SAMPLE_RATE)) * (1 - t) ** 1.5;
      out[i + j] += value * envelope * strength;
    }
  }
  const high = 1 - Math.exp((-2 * Math.PI * from_hz) / SAMPLE_RATE);
  const low = 1 - Math.exp((-2 * Math.PI * to_hz) / SAMPLE_RATE);
  let hp = 0, lp1 = 0, lp2 = 0;
  for (let i = 0; i < n; i++) {
    hp += high * (out[i] - hp);
    lp1 += low * (out[i] - hp - lp1);
    lp2 += low * (lp1 - lp2);
    out[i] = lp2;
  }
  return out;
}

// Formants (Hz), their widths (Hz) and levels (dB) for each vowel a voice can glide
// between: an adult man's. "ng" is a strained hum through the nose, mouth shut.
const VOWELS = {
  ng: { hz: [260, 1000, 2400, 3300], width: [90, 160, 260, 320], db: [0, -24, -30, -38] },
  uh: { hz: [600, 1170, 2390, 3300], width: [90, 120, 180, 260], db: [0, -7, -18, -28] },
  a: { hz: [730, 1120, 2500, 3400], width: [100, 120, 180, 260], db: [0, -3, -15, -26] },
};

// A voice: a glottal pulse train at the `pitch` curve (Hz) through four parallel
// formant filters gliding between the vowels at the `vowels` points ([seconds, name]),
// its level following the `amp` curve (0-1, its last point ends the sound).
// `breath` (0-1, or a curve) mixes in breathy air, `jitter` is a random pitch wobble
// (ratio) and `shake` (0-1, or a curve) at shake_hz is a convulsing stutter of level
// and pitch, as when shocked. Everything above 4 kHz is rolled off.
function renderVoice({ pitch, vowels, amp, breath = 0.05, jitter = 0.01, shake = 0,
  shake_hz = 16 }) {
  const n = Math.round(curveEnd(amp) * SAMPLE_RATE);
  const out = new Float32Array(n);
  const asCurve = (value) => (Array.isArray(value) ? value : [[0, value]]);
  const breathCurve = asCurve(breath), shakeCurve = asCurve(shake);
  const filters = [0, 1, 2, 3].map(() => bandPass());
  const smoothing = 1 - Math.exp((-2 * Math.PI * 4000) / SAMPLE_RATE);
  let phase = 0, wobble = 0, previous = 0, low1 = 0, low2 = 0;
  for (let i = 0; i < n; i++) {
    const t = i / SAMPLE_RATE;
    // Which two vowels the voice is between, and how far along.
    let from = vowels[0], to = vowels[0];
    for (const point of vowels) {
      if (point[0] <= t) from = point;
      if (point[0] >= t) { to = point; break; }
      to = point;
    }
    const mixTo = to[0] === from[0] ? 0 : (t - from[0]) / (to[0] - from[0]);
    const shock = curveAt(shakeCurve, t);
    // A rounded pulse, so the shaking never clicks.
    const pulse = 0.5 + 0.5 * Math.sin(2 * Math.PI * shake_hz * t);
    wobble += 0.002 * ((Math.random() * 2 - 1) - wobble);
    const hz = curveAt(pitch, t) * (1 + jitter * 40 * wobble) * (1 + 0.06 * shock * (pulse - 0.5));
    phase += hz / SAMPLE_RATE;
    if (phase >= 1) phase -= 1;
    // Rosenberg glottal pulse: opens over 40 % of the period, closes over 16 %.
    const glottis = phase < 0.4 ? 0.5 * (1 - Math.cos((Math.PI * phase) / 0.4))
      : phase < 0.56 ? Math.cos((Math.PI / 2) * ((phase - 0.4) / 0.16)) : 0;
    // The lips radiate the change in airflow.
    const voiced = (glottis - previous) * 20;
    previous = glottis;
    const air = (Math.random() * 2 - 1) * 0.6 * glottis + (Math.random() * 2 - 1) * 0.15;
    const breathy = curveAt(breathCurve, t);
    const source = voiced * (1 - breathy) + air * breathy;
    let y = 0;
    for (let f = 0; f < 4; f++) {
      const a = VOWELS[from[1]], b = VOWELS[to[1]];
      const fhz = a.hz[f] + (b.hz[f] - a.hz[f]) * mixTo;
      const width = a.width[f] + (b.width[f] - a.width[f]) * mixTo;
      const db = a.db[f] + (b.db[f] - a.db[f]) * mixTo;
      y += filters[f](source, fhz, fhz / width) * Math.pow(10, db / 20);
    }
    low1 += smoothing * (y - low1);
    low2 += smoothing * (low1 - low2);
    out[i] = low2 * curveAt(amp, t) * (1 - shock * 0.7 * (1 - pulse));
  }
  return out;
}

// Pulses a layer's level at hz, down by `depth` at the bottom of each pulse, until
// `until` seconds (then steady), like a current surging.
// The pulsing eases out over its last 0.1 s, so it never stops with a click.
function applyTremolo(samples, { hz, depth = 0.5, until = Infinity }) {
  return samples.map((value, i) => {
    const t = i / SAMPLE_RATE;
    const d = depth * Math.min(1, Math.max(0, (until - t) / 0.1));
    return value * (1 - d * (0.5 - 0.5 * Math.sin(2 * Math.PI * hz * t)));
  });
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
    let samples = layer.notes ? renderNotes(layer.instrument, layer.notes)
      : layer.swoosh ? renderSwoosh(layer.swoosh)
      : layer.crackle ? renderCrackle(layer.crackle)
      : layer.zaps ? renderZaps(layer.zaps)
      : layer.voice ? renderVoice(layer.voice) : renderSfxr(layer.sfxr);
    if (layer.tremolo) samples = applyTremolo(samples, layer.tremolo);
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
