"""Turns a music track (a Suno download) into the game's looping Ogg file.

Usage (from this folder):  python make_loop.py title_theme.wav ui/title/sounds/title_theme.ogg

The whole track is the loop: its last moment runs straight into its first, so
both ends get a short fade (no click at the seam). It is normalized to the
same peak as every sound (-1 dBFS); loudness in the game is set on the sound
board (docs/AUDIO.md). The output path is inside the Godot project. Set the
.ogg's import Loop on in Godot. The source .wav files stay here, out of git
(they are large); the .ogg is what the game uses.

Needs: pip install numpy soundfile
"""

import sys
from pathlib import Path

import numpy as np
import soundfile

GODOT_PROJECT = Path(__file__).resolve().parents[3] / "game"
PEAK_DBFS = -1.0
EDGE_FADE_SECONDS = 0.02
QUALITY = 0.5  # Vorbis quality, 0-1 (0.5 is about 160 kb/s for stereo)
# libsndfile's Vorbis encoder overflows the stack on one big write (Windows):
# write in blocks.
BLOCK = 8192


def main(source: str, output: str) -> None:
    samples, rate = soundfile.read(Path(__file__).parent / source, always_2d=True)
    fade = int(EDGE_FADE_SECONDS * rate)
    ramp = np.linspace(0.0, 1.0, fade)[:, None]
    samples[:fade] *= ramp
    samples[-fade:] *= ramp[::-1]
    samples *= 10 ** (PEAK_DBFS / 20) / np.abs(samples).max()
    out = GODOT_PROJECT / output
    out.parent.mkdir(parents=True, exist_ok=True)
    with soundfile.SoundFile(out, "w", rate, samples.shape[1], format="OGG",
                             subtype="VORBIS", compression_level=1.0 - QUALITY) as ogg:
        for start in range(0, len(samples), BLOCK):
            ogg.write(samples[start:start + BLOCK])
    print(f"{out.relative_to(GODOT_PROJECT)}: {len(samples) / rate:.1f} s, "
          f"{samples.shape[1]} ch, {rate} Hz, {out.stat().st_size / 1e6:.1f} MB")


if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2])
