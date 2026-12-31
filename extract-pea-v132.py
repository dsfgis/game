"""Recover one fifth-rank pea report from the supplied mono gameplay clip.

Run with a Python that has NumPy and the original 30383bfc... MP4 as argument.
FFmpeg is the same local binary used for the other Studio sound banks.
"""
from pathlib import Path
import argparse
import hashlib
import subprocess
import wave

import numpy as np


ROOT = Path(__file__).resolve().parent
FF = ROOT / ".v76-tools/node_modules/@ffmpeg-installer/win32-x64/ffmpeg.exe"
SOURCE_HASH = "1c11d6f6077367d6822b4eda1095e1bb830d872f34defdf3d04dad264316d1a2"
RATE = 48000
OUT = 44100
# The source repeats one identical waveform. At 48 kHz each 32 ms tick
# occupies exactly 1536 samples. The first three columns provide pre-roll.
ZERO = round(4.784 * RATE)
TICK = 1536
TRAIN = [0, 1, 2, 3, 5, 6, 8, 9, 10, 11, 12, 14, 15, 16, 18, 19, 20, 22]
ISOLATED = [26, 39, 52]  # 5.616, 6.032 and 6.448 s


def pcm(args, rate, raw=None):
    output = subprocess.check_output(
        [str(FF), "-v", "error", *args, "-vn", "-ac", "1",
         "-af", f"aresample={rate},asetpts=N/SR/TB", "-f", "f32le", "-"],
        input=raw, creationflags=getattr(subprocess, "CREATE_NO_WINDOW", 0))
    return np.frombuffer(output, "<f4").astype(float)


def separate(recording, ticks):
    # Fit a common one-shot to all launches. Each row is a slice of the
    # recording, each column one possible age of a shot overlapping it.
    grid = np.arange(min(ticks), max(ticks) + 10)
    window = ZERO + (grid[0] - 3) * TICK
    blocks = recording[window:window + len(grid) * TICK].reshape(-1, TICK)
    design = np.isin(grid[:, None] - np.arange(10), ticks).astype(float)
    weights = np.where(grid >= ISOLATED[0], 1.5, 1.)
    wt = design.T * weights
    return np.linalg.solve(wt @ design + .082 * np.eye(10), wt @ blocks).ravel()


def clean(full, early, late):
    # Keep transients shared by the dense and sparse parts of the clip.
    # Attenuate the announcer, impact bubbles and the low entrance rumble.
    n = 1152
    win = np.sqrt(np.hanning(n))
    sources = [np.pad(item, n) for item in (full, early, late)]
    output = np.zeros_like(sources[0])
    hz = np.fft.rfftfreq(n, 1 / RATE)
    low_cut = 1 / np.sqrt(1 + (77 / (hz + .001)) ** 6)

    def smooth(v):
        return np.convolve(v, np.array([1, 3, 4, 3, 1]) / 12, mode="same")

    for i in range(0, len(output) - n, n // 8):
        a, b, c = [np.fft.rfft(track[i:i+n] * win) for track in sources]
        shared = smooth((b * c.conj()).real)
        power = smooth((abs(b) ** 2 + abs(c) ** 2) * .5)
        coherence = shared / (power + 1e-10)
        mask = .14 + .86 * np.clip((coherence + .12) / .93, 0, 1) ** .57
        output[i:i+n] += np.fft.irfft(mask * low_cut * a) * win / 4
    return output[n:-n]


def shot(recording):
    full = separate(recording, TRAIN + ISOLATED)
    isolated = clean(full, separate(recording, TRAIN), separate(recording, ISOLATED))
    # Keep the breath before the attack. Taper the tail under the next shot.
    start = 3 * TICK - round(.010 * RATE)
    s = isolated[start:start + round(.160 * RATE)].copy()
    t = np.arange(len(s)) / RATE
    for ramp in (t / .006, (.160 - t) / .089):
        s *= np.sin(np.clip(ramp, 0, 1) * np.pi / 2) ** 2
    s = pcm(["-f", "f32le", "-ac", "1", "-ar", str(RATE), "-i", "pipe:0"],
            OUT, s.astype("<f4").tobytes())
    s[0] = s[-1] = 0
    s *= .060 / np.sqrt(np.mean(s ** 2))
    assert len(s) == 7056 and np.max(np.abs(s)) < .32
    return s


def save(target, s):
    assert np.max(np.abs(s)) < .95
    with wave.open(str(target), "wb") as handle:
        handle.setparams((1, 2, OUT, 0, "NONE", "not compressed"))
        handle.writeframes(np.rint(s * 32767).astype("<i2").tobytes())
    print(target.name, "ms", round(len(s) * 1000 / OUT),
          "peak", round(float(np.max(np.abs(s))), 4),
          "rms", round(float(np.sqrt(np.mean(s ** 2))), 4))


def preview(s):
    # Match Combat.peaBurst / Combat.peaSquad and CourtAudio's short-gap gain.
    timeline = [(0.12, 1.), (.92, 1.)]
    timeline += [(1.72 + i * 8 / 60, .76 * (.89 if i else 1.)) for i in range(5)]
    timeline += [(2.88 + i * .1 + (.1 if i >= 4 else 0.), .52 if i < 4 else .68)
                 for i in range(8)]
    timeline.append((3.93, 1.18))
    out = np.zeros(round(4.4 * OUT))
    for time, level in timeline:
        i = round(time * OUT)
        out[i:i+len(s)] += level * s
    return out


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("recording", type=Path)
    args = parser.parse_args()
    if hashlib.sha256(args.recording.read_bytes()).hexdigest() != SOURCE_HASH:
        parser.error("The onset times are specific to the supplied 7.31 s clip")
    take = shot(pcm(["-i", str(args.recording)], RATE))
    bank = ROOT / "Audio-V132"
    bank.mkdir(exist_ok=True)
    save(bank / "peaFive.wav", take)
    save(ROOT / "V132-PeaShot.wav", preview(take))
