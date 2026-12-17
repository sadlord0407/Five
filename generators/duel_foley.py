"""Render original combat foley. Run with Python 3, NumPy and SciPy.

The score is built around D and A. The sword, buckler and sundial share
those resonances, with shorter inharmonic modes for their different metals.
All filtering, modal synthesis and room reflections happen offline.
"""
from pathlib import Path
import wave

import numpy as np
from scipy.signal import butter, fftconvolve, sosfilt

OUT = Path(__file__).resolve().parents[1] / 'sound'
SR = 32000
TAU = 2 * np.pi


def clock(length):
    return np.arange(round(length * SR)) / SR


def band(x, low, high):
    sos = butter(3, [low, high], btype='bandpass', fs=SR, output='sos')
    return sosfilt(sos, x, axis=0)


def rise(x):
    return 0.5 - 0.5 * np.cos(np.pi * np.clip(x, 0, 1))


def hz(note):
    return 440 * 2 ** ((note - 69) / 12)


class Cue:
    def __init__(self, length, seed, stereo=False):
        self.rng = np.random.default_rng(seed)
        self.x = np.zeros((round(length * SR), 2 if stereo else 1))

    def add(self, start, sample, volume, pan=0):
        frame = round(start * SR)
        n = min(len(sample), len(self.x) - frame)
        if n > 0:
            gains = np.sqrt([1 - pan, 1 + pan]) if self.x.shape[1] == 2 else 1
            self.x[frame:frame+n] += sample[:n, None] * volume * gains

    def noise(self, t, low, high):
        x = band(self.rng.standard_normal(len(t)), low, high)
        return x / max(np.std(x), 1e-6)

    def brush(self, start, gain, low, high, attack, decay, pan=0):
        t = clock(attack + 7 * decay)
        x = self.noise(t, low, high) * rise(t / attack)
        self.add(start, x * np.exp(-np.maximum(0, t-attack) / decay), gain, pan)

    def metal(self, start, gain, modes, pan=0, attack=0.0006):
        # Tiny frequency splits approximate the two axes of a vibrating plate.
        t = clock(min(len(self.x) / SR, 6 * max(d for _, _, d in modes)))
        tone = t * 0
        for freq, weight, decay in modes:
            if freq > 13700:
                continue
            angle = TAU * freq * t + self.rng.uniform(0, TAU)
            beating = angle + TAU * self.rng.uniform(1.9, 6.1) * t
            tone += weight * (np.sin(angle) + 0.32 * np.sin(beating)) * np.exp(-t / decay)
        self.add(start, tone * rise(t / attack), gain, pan)

    def body(self, start, base, gain, sustain):
        # A pitched transient settles into the resonance of the struck surface.
        # The upper partials carry its weight through small phone speakers.
        t = clock(sustain * 6)
        angle = TAU * base * (t + 0.013 * (1 - np.exp(-t / 0.012)))
        tone = np.sin(angle) + 0.44 * np.sin(1.998 * angle) + 0.26 * np.sin(3.07 * angle)
        tone += 0.35 * self.noise(t, 95, 780) * np.exp(-t / 0.036)
        self.add(start, np.tanh(tone) * rise(t / 0.002) * np.exp(-t / sustain), gain)

    def chips(self, start, count, span, gain, pitch, life):
        # A scatter of little impacts, sharply biased towards the first crack.
        r = self.rng
        for _ in range(count):
            u = r.random() ** 1.8
            f = r.uniform(*pitch)
            decay = life * r.uniform(0.38, 1.42)
            modes = [(f, 1, decay), (f*1.596, 0.58, decay*0.54), (f*2.726, 0.4, decay*0.39)]
            self.metal(start + span*u, gain*r.uniform(0.26, 1)*(1 - 0.6*u),
                       modes, r.uniform(-0.91, 0.91), 0.0003)

    def render(self, name, level, room, wet):
        # Short reflections off stone followed by darker, diffuse echoes.
        t = clock(room)
        for channel, signal in enumerate(self.x.T):
            ir = self.noise(t, 205, 5200) * rise(t / 0.046) * np.exp(-6.4*t / room)
            ir /= np.linalg.norm(ir)
            for delay, gain in [(0.012, 0.48), (0.029, -0.35), (0.046, 0.26), (0.069, 0.22)]:
                ir[round((delay + self.rng.uniform(-0.003, 0.003)) * SR)] += gain
            self.x[:, channel] += wet * fftconvolve(signal, ir)[:len(signal)]
        x = band(self.x, 32, 13800)
        x *= rise(clock(len(x) / SR)[::-1] / min(0.09, room * 0.13))[:, None]
        x *= 10 ** (level / 20) / np.sqrt(np.mean(x*x))
        x = 0.72 * np.tanh(x / 0.72)
        pcm = np.rint(x * 32767).astype('<i2')
        with wave.open(str(OUT / (name + '.wav')), 'wb') as fp:
            fp.setparams((x.shape[1], 2, SR, 0, 'NONE', 'not compressed'))
            fp.writeframes(pcm.tobytes())
        print(f'{name:12} {len(x)/SR:5.2f} s  {20*np.log10(np.sqrt(np.mean(x*x))):5.1f} dB RMS')


def parry():
    c = Cue(1.08, 9071, stereo=True)
    c.body(0.001, 110, 0.84, 0.077)
    c.brush(0, 0.59, 820, 11400, 0.0007, 0.013)
    c.brush(0.008, 0.19, 1950, 7800, 0.014, 0.032, 0.23)
    # Opposing blades touch, skid apart, then sing a sustained D/A fifth.
    c.metal(0.001, 0.66, [(388, 0.49, 0.064), (881, 0.56, 0.258), (2136, 0.6, 0.083),
                            (3360, 0.37, 0.073), (5065, 0.52, 0.052), (7920, 0.36, 0.028)], -0.24)
    c.metal(0.008, 0.57, [(586, 0.5, 0.109), (1174, 0.74, 0.23), (2347, 0.44, 0.191),
                            (4021, 0.41, 0.072), (6340, 0.24, 0.037)], 0.25)
    c.chips(0.014, 9, 0.086, 0.14, (2400, 6900), 0.026)
    c.metal(0.038, 0.26, [(1761, 0.51, 0.225), (2349, 0.31, 0.164)], 0.05, 0.038)
    c.render('parry', -18.8, 0.92, 0.235)


def block():
    c = Cue(0.61, 9072)
    c.body(0, 99, 1.24, 0.086)
    c.brush(0.001, 0.5, 330, 2940, 0.001, 0.019)
    c.brush(0.006, 0.26, 2850, 9000, 0.0008, 0.012)
    # Muted bronze shell, then a secondary rattle of the fasteners.
    c.metal(0.002, 0.91, [(217, 0.68, 0.101), (371, 0.5, 0.087), (593, 0.55, 0.075),
                            (985, 0.29, 0.058), (1593, 0.52, 0.067), (2642, 0.22, 0.045),
                            (4101, 0.17, 0.028)])
    c.body(0.027, 137, 0.51, 0.045)
    c.chips(0.026, 13, 0.08, 0.18, (1170, 3990), 0.025)
    c.brush(0.036, 0.12, 240, 1800, 0.017, 0.034)
    c.render('block', -18.7, 0.51, 0.15)


def step(index, base, toe_delay):
    c = Cue(0.27, 9100 + index)
    # The heel strikes first. A second pressure pulse and grit on stone
    # follow the roll of the foot, with slightly different timing each time.
    c.body(0.002, base, 0.72, 0.032)
    c.brush(0.001, 0.47, 180, 1070, 0.0014, 0.016)
    c.brush(0.004, 0.25, 1100, 5500, 0.0011, 0.009)
    c.metal(0.004, 0.36, [(base*3.1, 1, 0.024), (741, 0.44, 0.013), (2117, 0.46, 0.01)])
    c.body(toe_delay, base*1.31, 0.47, 0.022)
    c.brush(toe_delay, 0.23, 352, 2280, 0.003, 0.016)
    c.brush(0.013, 0.087, 1900, 7400, toe_delay, 0.022)
    c.chips(0.014, 22, 0.091, 0.117, (1440, 6900), 0.0033)
    c.render(['foot', 'foot_b', 'foot_c'][index], -22, 0.26, 0.135)


def shatter():
    c = Cue(1.66, 9074, stereo=True)
    c.body(0, hz(38), 1.41, 0.199)
    c.body(0.026, hz(26), 0.94, 0.234)
    c.brush(0.001, 0.68, 320, 11800, 0.001, 0.022)
    c.brush(0.002, 0.43, 64, 650, 0.029, 0.119)
    c.metal(0.007, 0.74, [(148, 0.68, 0.168), (287, 0.54, 0.138), (485, 0.34, 0.106),
                            (1142, 0.49, 0.094), (2359, 0.24, 0.123), (3586, 0.3, 0.077)])
    c.chips(0.013, 49, 0.31, 0.27, (900, 7310), 0.043)
    for pan in [-0.63, 0.63]:
        c.brush(0.074, 0.094, 1100, 6900, 0.127, 0.141, pan)
    c.chips(0.205, 58, 0.86, 0.107, (2090, 9070), 0.063)
    # Nine clock hands break loose. The last open fifth leads to the D
    # at the head of the existing victory music.
    for i, (start, note) in enumerate([(0.119, 62), (0.181, 69), (0.238, 74),
                                       (0.273, 79), (0.322, 81), (0.397, 86),
                                       (0.514, 81), (0.666, 86), (0.854, 93)]):
        f = hz(note)
        gain = 0.43 * 0.87**i
        modes = [(f, 1, 0.26), (f*2.012, 0.33, 0.15), (f*2.727, 0.19, 0.106),
                 (f*4.057, 0.13, 0.099), (f*5.617, 0.12, 0.067)]
        c.metal(start, gain, modes, 0.65*np.sin(i*2.19), 0.003)
    c.render('shatter', -18.2, 1.27, 0.3)


if __name__ == '__main__':
    OUT.mkdir(exist_ok=True)
    parry()
    block()
    step(0, 113, 0.032)
    step(1, 131, 0.041)
    step(2, 123, 0.049)
    shatter()
