"""Print and engrave the Snowline 47 score. Python 3, NumPy, FFmpeg with libvorbis."""
from pathlib import Path
import argparse
import hashlib
import io
import subprocess
import wave
import numpy as np

OUT = Path(__file__).resolve().parents[2] / "Game" / "sound"
SR, RATE = 32000, .585
RNG = np.random.default_rng(7741)
PI2 = 2 * np.pi
parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument("--ffmpeg", default="ffmpeg")
args = parser.parse_args()
OUT.mkdir(parents=True, exist_ok=True)


def save(name, y, level=.74, ogg=False):
    """Keep transients. The mix reserves headroom for several concurrent voices."""
    y = np.asarray(y, dtype=np.float64)
    maximum = np.max(np.abs(y))
    assert np.isfinite(y).all() and maximum > 1e-6
    data = np.round(y / maximum * level * 32767).astype('<i2').tobytes()
    if ogg:
        data = subprocess.run([
            args.ffmpeg, "-loglevel", "error", "-f", "s16le", "-ar", str(SR),
            "-ac", "2", "-i", "-", "-bitexact", "-map_metadata", "-1",
            "-c:a", "libvorbis", "-q:a", "4", "-fflags", "+bitexact",
            "-flags:a", "+bitexact", "-f", "ogg", "-"
        ], input=data, capture_output=True, check=True).stdout
        assert data[:4] == b"OggS"
    else:
        stream = io.BytesIO()
        with wave.open(stream, "wb") as file:
            file.setparams((1, 2, SR, 0, 'NONE', 'uncompressed'))
            file.writeframes(data)
        data = stream.getvalue()
    path = OUT / (name + (".ogg" if ogg else ".wav"))
    before = path.read_bytes() if path.exists() else None
    if data != before:
        path.write_bytes(data)
    assert path.read_bytes() == data
    print(name, len(data), hashlib.sha256(data).hexdigest()[:10])


def time(length):
    return np.arange(round(length * SR)) / SR


def noise(t, hz):
    """A circular bed of filtered noise. No seam when the voice repeats."""
    n = len(t)
    band = np.fft.rfftfreq(n, 1 / SR)
    source = np.fft.rfft(RNG.standard_normal(n))
    return np.fft.irfft(source / (1 + (band / hz) ** 4), n)


def env(t, rise, decay):
    return (1 - np.exp(-t / rise)) * np.exp(-t / decay) * np.minimum(1, (t[-1] - t) * 64)


def note(midi):
    return 440 * 2 ** ((midi - 69) / 12)


def ring(t, f):
    p = PI2 * t * f
    return sum(a * np.sin(p * ratio) * env(t, .003, decay) for a, ratio, decay in (
        (1, 1, .41), (.6, 2.013, .265), (.38, 2.798, .251), (.26, 4.12, .17),
        (.35, .9981, .537), (.1, 5.79, .1)))


def effects():
    t = time(2)
    save("breeze", noise(t, 265) * (.8 + .17 * np.sin(PI2 * t)) + noise(t, 1380) * .064)
    save("wheels", noise(t, 203) * .26 + .05 * np.sin(PI2 * 91 * t)
         + .03 * np.sin(PI2 * 181 * t) + .014 * np.sin(PI2 * 360 * t)
         + .024 * np.sin(PI2 * 448 * t) + .03 * noise(t, 3600))
    t = time(1.71)
    save("bell", ring(t, 885) + .438 * ring(np.maximum(0, t - .132), 1170))
    t = time(.355)
    save("sign", (.7 * np.sin(t * PI2 * 730) + .34 * np.sin(t * PI2 * 1477)) * env(t, .012, .089))
    t = time(.275)
    save("wood", noise(t, 775) * env(t, .003, .064) + .24 * np.sin(PI2 * 131 * t) * env(t, .0011, .052))
    save("stamp", (noise(t, 3720) + np.sin(PI2 * 175 * t) * .68) * (
        env(t, .002, .023) + .57 * env(np.maximum(0, t - .112), .002, .032)))
    save("snow", noise(t, 2601) * env(t, .051, .098) + noise(t, 455) * env(t, .01, .103))
    save("tap", np.sin(PI2 * 523 * t) * env(t, .001, .037) + .315 * noise(t, 3002) * env(t, .001, .012))
    t = time(1.22)
    save("brake", noise(t, 3696) * env(t, .04, .42) + .091 * np.sin(PI2 * (574 * t - t * t * 31)) * env(t, .081, .4))
    t = time(1.82)
    save("stars", sum(ring(np.maximum(0, t - i * .112), note(n)) for i, n in enumerate((76, 83, 86, 88))))
    save("whistle", sum(ring(np.maximum(0, t - i * .241), note(n)) for i, n in enumerate((74, 81))))


# 32 bars, in three. The second verse answers the first a third higher.
HARMONY = [
    [38, 57, 62, 66], [33, 56, 61, 64], [35, 54, 59, 62], [31, 55, 59, 62],
    [40, 55, 59, 64], [33, 57, 61, 64], [38, 57, 62, 64], [30, 54, 57, 62],
    [31, 55, 59, 62], [38, 57, 62, 66], [40, 55, 59, 64], [35, 54, 59, 62],
    [31, 55, 59, 62], [33, 57, 59, 64], [38, 57, 62, 66], [33, 57, 61, 64],
]
SCORE = [
    [74, 0, 0, 73, 69, 0], [76, 0, 0, 0, 73, 69], [71, 0, 74, 0, 78, 0], [76, 0, 74, 0, 0, 0],
    [67, 0, 71, 0, 74, 76], [73, 0, 69, 0, 0, 0], [66, 0, 69, 0, 74, 0], [73, 0, 69, 0, 0, 0],
    [71, 0, 0, 69, 67, 0], [66, 0, 69, 0, 74, 0], [76, 0, 74, 76, 79, 0], [78, 0, 0, 0, 0, 0],
    [79, 0, 78, 76, 74, 0], [76, 0, 0, 73, 69, 0], [74, 0, 0, 0, 0, 0], [0, 0, 69, 0, 73, 0],
    [78, 0, 0, 76, 74, 0], [81, 0, 0, 0, 76, 73], [78, 0, 76, 0, 74, 0], [71, 0, 0, 0, 0, 0],
    [76, 0, 79, 0, 78, 0], [76, 0, 73, 0, 69, 0], [74, 0, 0, 0, 69, 0], [66, 0, 0, 0, 62, 0],
    [67, 0, 0, 66, 67, 0], [69, 0, 74, 0, 78, 0], [79, 0, 83, 0, 81, 79], [78, 0, 0, 0, 0, 0],
    [74, 0, 71, 0, 67, 0], [69, 0, 73, 0, 76, 0], [74, 0, 0, 0, 0, 0], [0, 0, 0, 0, 0, 69],
]


def score():
    length = round(3 * len(SCORE) * RATE * SR)
    music = np.zeros((length, 2))

    def add(beat, key, level, pan, kind):
        f = note(key)
        t = time({"bell": 2.08, "bow": 2.6, "felt": 2.2, "pizz": 1.5}[kind])
        p = PI2 * f * t
        if kind == "bow":
            p = p + .144 * np.sin(PI2 * 4.8 * t)
            y = (np.sin(p) + .33 * np.sin(p * 2) + .091 * np.sin(p * 4) + .31 * np.sin(p * 1.004)) * (
                np.sin(t * np.pi / t[-1]) ** 1.7)
        elif kind == "bell":
            y = ring(t, f)
        else:
            long = kind == "felt"
            y = (np.sin(p) + .32 * np.sin(p * 1.001)
                 + .22 * np.sin(2.003 * p) * np.exp(-t * 6)
                 + .087 * np.sin(3.008 * p) * np.exp(-t * 8)) * env(t, .011 if long else .003, .52 if long else .25)
        start = round(beat * RATE * SR)
        seq = (np.arange(len(t)) + start) % length
        music[seq] += y[:, None] * level * np.sqrt([1 - pan, 1 + pan])

    for i, bar in enumerate(SCORE):
        a, b, c, d = HARMONY[i % len(HARMONY)]
        j = i * 3
        add(j, a, .31, -.12, "pizz")
        for t, n in [(1.0, b), (1.025, c), (2, d), (2.018, b)]:
            add(j + t, n, .099 if t < 2 else .071, .44, "felt")
        if i >= 8:
            add(j - .156, c - 12, .073, -.51, "bow")
        for k, n in enumerate(bar):
            if n:
                add(j + k * .5 + RNG.random() * .009, n, .28 if k == 0 else .19, -.19, "felt")
                if i > 14 or k == 0:
                    add(j + k * .5, n + 12, .041, .33, "bell")
        if i in (0, 8, 16, 24):
            for k, n in enumerate((c, d, b + 12, c + 12)):
                add(j + 2.55 + k * .22, n + 12, .053, -.64 if k % 2 else .64, "bell")
    mix = music.copy()
    for seconds, gain in ((.049, .117), (.083, .092), (.14, .086), (.211, .071), (.373, .057), (.655, .041)):
        mix += np.roll(music[:, ::-1], round(SR * seconds), axis=0) * gain
    save("last_train", mix, .817, True)


if __name__ == "__main__":
    effects()
    score()
