"""Mixes music (Suno stems or a whole track) into the game's Ogg files: loops, or a
one-shot stretch ("cut").

Usage (from this folder):
    python make_loop.py five_note.json         render every output of five_note.json
    python make_loop.py five_note.json --find  suggest loop points (see "search")

A definition file:
{
  "brief": "What the music is for",            # not rendered
  "stems": "main",                             # folder of the source WAVs, next to this file
  "loop": [71.25, 138.65],                     # optional: the stretch that loops (seconds);
                                               # without it the whole track loops
  "crossfade": 2.0,                            # with "loop": seconds of the music just before
                                               # the loop's start fade in under its end, so
                                               # the seam is the song itself
  "cut": [179.06, 201.5],                      # instead of "loop": a stretch played once
  "fade_in": 0.05, "fade_out": 2.0,            # with "cut": seconds its ends fade
  "search": [70, 95, 40, 80],                  # for --find: earliest and latest start, and
                                               # shortest and longest loop (seconds)
  "outputs": {                                 # path in the Godot project: the stems mixed
    "shared/audio/music/main_bed_1.ogg": {"synth": 0},             # into it, each at a
    "shared/audio/music/main_bed_2.ogg": {"synth": 0, "bass": -1}  # level in dB
  }
}

Every output of one file shares one gain: the loudest peaks at -1 dBFS, like every
sound, so an output with more stems only adds layers, and outputs cut from the same
stems stay in time and in level with each other (the game crossfades between them at
the same point in the song). Without "loop", both ends get a short fade so the seam
never clicks. Loudness in the game is set on the sound board (docs/AUDIO.md). Set
each looping .ogg's import Loop on in Godot (a "cut" plays once: leave it off). The source WAVs stay here, out of git (they are
large); the .ogg files are what the game uses.

Needs: pip install numpy soundfile
"""

import json
import sys
from pathlib import Path

import numpy as np
import soundfile

HERE = Path(__file__).resolve().parent
GODOT_PROJECT = HERE.parents[2] / "game"
PEAK_DBFS = -1.0
EDGE_FADE_SECONDS = 0.02
QUALITY = 0.5  # Vorbis quality, 0-1 (0.5 is about 160 kb/s for stereo)
# libsndfile's Vorbis encoder overflows the stack on one big write (Windows):
# write in blocks.
BLOCK = 8192


def load_stems(definition):
    """Every stem any output uses: name -> (samples, rate)."""
    folder = HERE / definition.get("stems", ".")
    names = {name for mix in definition["outputs"].values() for name in mix}
    stems = {}
    for name in sorted(names):
        path = folder / name if name.endswith(".wav") else folder / f"{name}.wav"
        stems[name] = soundfile.read(path, always_2d=True)
    rates = {rate for _, rate in stems.values()}
    if len(rates) != 1:
        raise ValueError(f"stems have different sample rates: {rates}")
    return stems, rates.pop()


def mix(stems, levels):
    length = max(len(stems[name][0]) for name in levels)
    out = None
    for name, db in levels.items():
        samples = stems[name][0]
        part = np.zeros((length, samples.shape[1]))
        part[:len(samples)] = samples * 10 ** (db / 20)
        out = part if out is None else out + part
    return out


def cut_loop(samples, rate, definition):
    if "cut" in definition:
        start, end = (int(t * rate) for t in definition["cut"])
        out = samples[start:end].copy()
        for seconds, ends in ((definition.get("fade_in", EDGE_FADE_SECONDS), "in"),
                              (definition.get("fade_out", EDGE_FADE_SECONDS), "out")):
            fade = max(1, int(seconds * rate))
            ramp = np.linspace(0.0, 1.0, fade)[:, None]
            if ends == "in":
                out[:fade] *= ramp
            else:
                out[-fade:] *= ramp[::-1]
        return out
    if "loop" not in definition:
        fade = int(EDGE_FADE_SECONDS * rate)
        ramp = np.linspace(0.0, 1.0, fade)[:, None]
        samples = samples.copy()
        samples[:fade] *= ramp
        samples[-fade:] *= ramp[::-1]
        return samples
    start, end = (int(t * rate) for t in definition["loop"])
    fade = int(definition.get("crossfade", 2.0) * rate)
    if fade > start:
        raise ValueError("the crossfade is longer than the music before the loop's start")
    out = samples[start:end].copy()
    # Equal power, so the seam keeps its level.
    t = np.linspace(0.0, np.pi / 2, fade)[:, None]
    out[-fade:] = out[-fade:] * np.cos(t) + samples[start - fade:start] * np.sin(t)
    return out


def write_ogg(path, samples, rate):
    path.parent.mkdir(parents=True, exist_ok=True)
    with soundfile.SoundFile(path, "w", rate, samples.shape[1], format="OGG",
                             subtype="VORBIS", compression_level=1.0 - QUALITY) as ogg:
        for start in range(0, len(samples), BLOCK):
            ogg.write(samples[start:start + BLOCK])


def render(definition):
    stems, rate = load_stems(definition)
    loops = {out: cut_loop(mix(stems, levels), rate, definition)
             for out, levels in definition["outputs"].items()}
    gain = 10 ** (PEAK_DBFS / 20) / max(np.abs(samples).max() for samples in loops.values())
    for out, samples in loops.items():
        samples = samples * gain
        path = GODOT_PROJECT / out
        write_ogg(path, samples, rate)
        rms = 20 * np.log10(np.sqrt(np.mean(samples ** 2)))
        print(f"{out}: {len(samples) / rate:.2f} s, {rms:.1f} dB rms, "
              f"{path.stat().st_size / 1e6:.1f} MB")


def find_loops(definition, count=8):
    """Starts and lengths where the music sounds most alike (its spectrum over 4 s)."""
    stems, rate = load_stems(definition)
    fullest = max(definition["outputs"].values(), key=len)
    mono = mix(stems, fullest).mean(axis=1)
    hop, size = rate // 40, 4096
    frames = np.lib.stride_tricks.sliding_window_view(mono, size)[::hop] * np.hanning(size)
    spectrum = np.abs(np.fft.rfft(frames))
    hz = np.fft.rfftfreq(size, 1 / rate)
    edges = np.geomspace(40, 8000, 49)
    bands = np.stack([spectrum[:, (hz >= lo) & (hz < hi)].sum(axis=1)
                      for lo, hi in zip(edges[:-1], edges[1:])], axis=1)
    features = np.log(bands + 1e-6)
    features -= features.mean(axis=1, keepdims=True)
    fps = rate / hop
    window = int(4 * fps)
    first, last, shortest, longest = definition["search"]
    found = []
    for length in np.arange(shortest, longest + 0.001, 0.025):
        for start in np.arange(first, last + 0.001, 0.25):
            a = int(start * fps)
            b = a + int(round(length * fps))
            if b + window >= len(features):
                continue
            found.append((np.mean((features[a:a + window] - features[b:b + window]) ** 2),
                          start, length))
    found.sort()
    for distance, start, length in found[:count]:
        print(f"loop [{start:.2f}, {start + length:.2f}]  ({length:.2f} s, "
              f"difference {distance:.4f})")


if __name__ == "__main__":
    definition = json.loads((HERE / sys.argv[1]).read_text(encoding="utf-8"))
    if "--find" in sys.argv:
        find_loops(definition)
    else:
        render(definition)
