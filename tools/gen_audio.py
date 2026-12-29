"""Procedural sound design for «КВАРТИРА 404».  No samples, only numpy synthesis.

Run:  python tools/gen_audio.py
"""
from __future__ import annotations

import wave
from pathlib import Path

import numpy as np

SR = 44100
OUT = Path(__file__).resolve().parent.parent / "assets" / "audio"
OUT.mkdir(parents=True, exist_ok=True)
RNG = np.random.default_rng(404)


# ------------------------------------------------------------------ primitives
def secs(t: float) -> int:
    return int(t * SR)


def tt(dur: float) -> np.ndarray:
    return np.arange(secs(dur)) / SR


def fft_filter(x: np.ndarray, low: float | None = None, high: float | None = None, order: int = 4) -> np.ndarray:
    n = len(x)
    spec = np.fft.rfft(x)
    f = np.fft.rfftfreq(n, 1.0 / SR)
    resp = np.ones_like(f)
    if low is not None:
        resp *= 1.0 / np.sqrt(1.0 + (low / np.maximum(f, 1e-6)) ** (2 * order))
    if high is not None:
        resp *= 1.0 / np.sqrt(1.0 + (f / high) ** (2 * order))
    return np.fft.irfft(spec * resp, n)


def wrap_add(buf: np.ndarray, x: np.ndarray, start: int, gain: float = 1.0) -> None:
    n = len(buf)
    idx = (np.arange(len(x)) + start) % n
    np.add.at(buf, idx, x * gain)


def norm(x: np.ndarray, peak: float = 0.85) -> np.ndarray:
    mx = np.max(np.abs(x))
    return x * (peak / mx) if mx > 1e-9 else x


def fade(x: np.ndarray, fi: float = 0.005, fo: float = 0.01) -> np.ndarray:
    n = len(x)
    a, b = min(secs(fi), n // 2), min(secs(fo), n // 2)
    y = x.copy()
    if a > 0:
        y[:a] *= np.linspace(0, 1, a)
    if b > 0:
        y[-b:] *= np.linspace(1, 0, b)
    return y


def env_exp(dur: float, decay: float, attack: float = 0.002) -> np.ndarray:
    t = tt(dur)
    a = np.clip(t / max(attack, 1e-5), 0, 1)
    return a * np.exp(-t / decay)


def noise(n: int, rng: np.random.Generator = RNG) -> np.ndarray:
    return rng.standard_normal(n)


def sine_sweep(dur: float, f0: float, f1: float, exp: bool = True) -> np.ndarray:
    t = tt(dur)
    u = np.linspace(0, 1, len(t))
    if exp:
        f = f0 * (f1 / f0) ** u
        phase = 2 * np.pi * f0 * dur * ((f1 / f0) ** u - 1) / np.log(f1 / f0)
    else:
        phase = 2 * np.pi * (f0 * t + 0.5 * (f1 - f0) * t * t / dur)
    return np.sin(phase)


def circular_noise(n: int, rng: np.random.Generator = RNG) -> np.ndarray:
    return rng.standard_normal(n)


def write_wav(name: str, data: np.ndarray, peak: float | None = 0.85, stereo: bool = False) -> None:
    x = np.asarray(data, dtype=np.float64)
    if peak is not None:
        x = norm(x, peak)
    x = np.clip(x, -1.0, 1.0)
    pcm = (x * 32767.0).astype("<i2")
    if stereo and pcm.ndim == 1:
        pcm = np.stack([pcm, pcm], axis=1)
    channels = 2 if pcm.ndim == 2 else 1
    with wave.open(str(OUT / name), "wb") as w:
        w.setnchannels(channels)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(pcm.tobytes())
    print(f"  {name:28s} {len(pcm) / SR:5.2f}s {'st' if channels == 2 else 'mo'}")


# ------------------------------------------------------------------ ambience loops
def gen_amb_rain():
    dur = 24.0
    n = secs(dur)
    rng = np.random.default_rng(1001)
    chans = []
    for ch in range(2):
        base = fft_filter(circular_noise(n, rng), 700, 6500, 2)
        base2 = fft_filter(circular_noise(n, rng), 250, 1800, 2)
        t = np.arange(n) / SR
        mod = 0.72 + 0.14 * np.sin(2 * np.pi * (3 / dur) * t + ch) + 0.09 * np.sin(2 * np.pi * (17 / dur) * t + 1.3 * ch)
        rumble = fft_filter(circular_noise(n, rng), 35, 160, 2) * 0.7
        x = base * 0.55 + base2 * 0.35 * (0.7 + 0.3 * np.sin(2 * np.pi * (5 / dur) * t + 0.5 * ch)) + rumble
        x *= mod
        chans.append(x)
    x = np.stack(chans, axis=1)
    x = norm(x, 0.62)
    # circular droplets & gutter plips
    for _ in range(90):
        f = rng.uniform(900, 2400)
        d = rng.uniform(0.015, 0.05)
        t = tt(d)
        drop = np.sin(2 * np.pi * (f + 600 * np.exp(-t / 0.01)) * t) * np.exp(-t / (d * 0.30))
        wrap_add(x[:, 0], drop, int(rng.integers(0, n)), rng.uniform(0.02, 0.10))
        wrap_add(x[:, 1], drop, int(rng.integers(0, n)), rng.uniform(0.02, 0.10))
    # distant window taps
    for k in range(7):
        st = int(rng.uniform(0.5, dur - 1.0) * SR)
        for j in range(int(rng.integers(2, 5))):
            t = tt(0.12)
            tap = fft_filter(noise(len(t), rng), 180, 700, 2) * np.exp(-t / 0.022)
            pos = st + int(j * rng.uniform(0.10, 0.18) * SR)
            wrap_add(x[:, 0], tap, pos, 0.16)
            wrap_add(x[:, 1], tap, pos, 0.12)
    write_wav("amb_rain_loop.wav", x, 0.62, stereo=True)


def gen_amb_drone():
    dur = 24.0
    n = secs(dur)
    t = np.arange(n) / SR

    def lf(f):
        return round(f * dur) / dur

    L = np.zeros(n)
    R = np.zeros(n)
    # low beating cluster
    for f, a, pan in [(38.0, 0.60, 0.0), (40.0, 0.42, -0.4), (57.0, 0.22, 0.5), (76.2, 0.10, -0.2), (114.0, 0.05, 0.6)]:
        fr = lf(f)
        L += a * np.sin(2 * np.pi * fr * t)
        R += a * np.sin(2 * np.pi * fr * t + 0.15 * pan)
        if pan != 0:
            L += a * 0.35 * np.sin(2 * np.pi * lf(fr + 0.13) * t)
            R += a * 0.35 * np.sin(2 * np.pi * lf(fr - 0.11) * t + 1.0)
    # uneasy high partials, slowly breathing
    for f, a, rate, ph in [(622.0, 0.021, 2, 0.0), (659.3, 0.017, 3, 1.1), (932.0, 0.011, 5, 2.2), (1244.5, 0.006, 3, 0.4)]:
        fr = lf(f)
        am = 0.5 + 0.5 * np.sin(2 * np.pi * (rate / dur) * t + ph)
        L += a * am * np.sin(2 * np.pi * fr * t)
        R += a * (1 - am * 0.6) * np.sin(2 * np.pi * lf(fr + 0.2) * t + 0.7)
    # breathing band noise
    bn = fft_filter(circular_noise(n), 250, 900, 2)
    bmod = 0.22 + 0.18 * np.sin(2 * np.pi * (3 / dur) * t) + 0.08 * np.sin(2 * np.pi * (11 / dur) * t + 0.3)
    L += bn * bmod
    R += np.roll(bn, 1300) * bmod * 0.9
    x = np.stack([L, R], axis=1)
    write_wav("amb_drone_loop.wav", x, 0.5, stereo=True)


def gen_hum(name, dur, base, gain_harm, fan_level, buzz_level, peak=0.5):
    n = secs(dur)
    t = np.arange(n) / SR
    rng = np.random.default_rng(hash(name) & 0xFFFFFFFF)

    def lf(f):
        return round(f * dur) / dur

    L = np.zeros(n)
    R = np.zeros(n)
    for h, a in gain_harm:
        f = lf(base * h)
        L += a * np.sin(2 * np.pi * f * t + 0.2 * h)
        R += a * np.sin(2 * np.pi * f * t + 0.25 * h + 0.8)
    fanL = fft_filter(circular_noise(n, rng), 120, 1600, 2)
    fanR = fft_filter(circular_noise(n, rng), 120, 1600, 2)
    L += fan_level * fanL * (0.85 + 0.15 * np.sin(2 * np.pi * lf(0.4) * t))
    R += fan_level * fanR * (0.85 + 0.15 * np.sin(2 * np.pi * lf(0.45) * t + 1.0))
    if buzz_level > 0:
        buzz = np.sign(np.sin(2 * np.pi * lf(base * 2) * t)) * 0.15
        buzz = fft_filter(buzz, 300, 3200, 2)
        L += buzz_level * buzz
        R += buzz_level * buzz * 0.9
    write_wav(name, np.stack([L, R], axis=1), peak, stereo=True)


def gen_tv_static():
    dur = 8.0
    n = secs(dur)
    t = np.arange(n) / SR
    rng = np.random.default_rng(2020)
    L = fft_filter(circular_noise(n, rng), 500, 8500, 2)
    R = fft_filter(circular_noise(n, rng), 500, 8500, 2)
    mid = fft_filter(circular_noise(n, rng), 200, 3000, 2)
    L = L * 0.7 + mid * 0.3
    R = R * 0.7 + np.roll(mid, 37) * 0.3
    # 60Hz frame buzz + crackle
    buzz = np.sign(np.sin(2 * np.pi * round(59.94 * dur) / dur * t)) * 0.08
    L += buzz
    R += buzz
    # vertical hold pops
    for _ in range(18):
        st = int(rng.integers(0, n))
        d = int(rng.uniform(0.01, 0.05) * SR)
        pop = rng.standard_normal(d) * np.exp(-np.arange(d) / (d / 4)) * rng.uniform(0.2, 0.55)
        wrap_add(L, pop, st, 1.0)
        wrap_add(R, pop, st + 11, 0.9)
    mod = 0.9 + 0.1 * np.sin(2 * np.pi * (3 / dur) * t)
    write_wav("tv_static_loop.wav", np.stack([L * mod, R * mod], axis=1), 0.62, stereo=True)


def gen_phone_ring():
    dur = 4.0
    n = secs(dur)
    x = np.zeros(n)
    for start, length in [(0.05, 0.38), (0.52, 0.42), (2.05, 0.38), (2.52, 0.42)]:
        t = tt(length)
        env = np.clip(t / 0.01, 0, 1) * np.clip((length - t) / 0.02, 0, 1)
        bell = np.sin(2 * np.pi * 440 * t) * (0.5 + 0.5 * np.sign(np.sin(2 * np.pi * 22 * t))) + 0.8 * np.sin(2 * np.pi * 480 * t) * (0.5 + 0.5 * np.sign(np.sin(2 * np.pi * 26 * t + 0.4)))
        bell += 0.3 * np.sin(2 * np.pi * 1320 * t) + 0.2 * np.sin(2 * np.pi * 1680 * t)
        bell = bell * env
        st = secs(start)
        x[st:st + len(bell)] += bell
    # tiny room echo
    y = x.copy()
    y[secs(0.13):] += x[:-secs(0.13)] * 0.28
    y[secs(0.27):] += x[:-secs(0.27)] * 0.15
    write_wav("phone_ring_loop.wav", y, 0.62)


def gen_heartbeat():
    dur = 2.0
    n = secs(dur)
    x = np.zeros(n)
    for st in (0.0, 1.0):
        for off, amp, f in [(0.0, 1.0, 58), (0.25, 0.62, 48)]:
            t = tt(0.32)
            th = np.sin(2 * np.pi * (f + 30 * np.exp(-t / 0.02)) * t) * np.exp(-t / 0.065) * 1.0
            th += 0.25 * fft_filter(noise(len(t)), 30, 160, 2) * np.exp(-t / 0.04)
            pos = int((st + off) * SR)
            x[pos:pos + len(th)] += th * amp
    write_wav("heartbeat_loop.wav", x, 0.85)


def gen_chase_music():
    dur = 16.0
    n = secs(dur)
    t = np.arange(n) / SR
    rng = np.random.default_rng(3030)

    def lf(f):
        return round(f * dur) / dur

    L = np.zeros(n)
    R = np.zeros(n)
    for f, a, pan in [(36.7, 0.55, 0.0), (55.0, 0.35, -0.5), (73.4, 0.22, 0.5)]:
        fr = lf(f)
        L += a * (0.75 + 0.25 * np.sin(2 * np.pi * (16 / dur) * t)) * np.sin(2 * np.pi * fr * t)
        R += a * (0.75 + 0.25 * np.sin(2 * np.pi * (16 / dur) * t + 0.6)) * np.sin(2 * np.pi * fr * t)
    # pulsing sub throb (8th notes at 120 bpm = 32 pulses)
    pulse = np.zeros(n)
    for i in range(32):
        st = int(i * 0.5 * SR)
        d = 0.34
        tp = tt(d)
        p = np.sin(2 * np.pi * (70 * np.exp(-tp / 0.12) + 38) * tp) * np.exp(-tp / 0.11)
        p += 0.35 * fft_filter(noise(len(tp), rng), 40, 220, 2) * np.exp(-tp / 0.025)
        pulse[st:st + len(p)] += p * (1.0 if i % 4 == 0 else (0.62 if i % 2 == 0 else 0.42))
    L += pulse * 0.75
    R += pulse * 0.68
    # dissonant cluster swells
    for f0, f1, cycles, amp in [(466.0, 494.0, 1, 0.12), (880.0, 932.0, 2, 0.055), (1108.0, 1174.0, 3, 0.04)]:
        fr0, fr1 = lf(f0), lf(f1)
        sw = np.clip(np.sin(2 * np.pi * (cycles / dur) * t - 1.2), 0, 1) ** 2
        L += amp * sw * np.sin(2 * np.pi * fr0 * t)
        R += amp * sw * np.sin(2 * np.pi * fr1 * t + 0.4)
    # metallic hits every 4s
    for sec_i in range(4):
        st = sec_i * 4 * SR
        t_hit = tt(1.4)
        hit = (np.sin(2 * np.pi * 196 * t_hit) + 0.6 * np.sin(2 * np.pi * 277 * t_hit) + 0.4 * np.sin(2 * np.pi * 1740 * t_hit)) * np.exp(-t_hit / 0.28)
        hit += 0.5 * fft_filter(noise(len(t_hit), rng), 800, 5000, 2) * np.exp(-t_hit / 0.10)
        wrap_add(L, hit, st, 0.35)
        wrap_add(R, hit, st + 90, 0.32)
    # fast ticking 16ths (ghost whisper rhythm)
    for i in range(16 * 8):
        st = int(i * 0.125 * SR)
        d = secs(0.03)
        tick = fft_filter(noise(d, rng), 2500, 7000, 2) * np.exp(-np.arange(d) / (d / 5))
        wrap_add(R, tick, st, 0.10)
        wrap_add(L, tick, st + 5, 0.06)
    x = np.stack([L, R], axis=1)
    write_wav("chase_music_loop.wav", x, 0.72, stereo=True)


def gen_whisper_loop():
    dur = 7.0
    n = secs(dur)
    rng = np.random.default_rng(4040)
    t = np.arange(n) / SR
    L = np.zeros(n)
    R = np.zeros(n)
    for i in range(6):
        f = [round(1100 * dur) / dur, round(1450 * dur) / dur, round(1820 * dur) / dur, round(2300 * dur) / dur][i % 4]
        # syllables via nested envelope
        env = (np.sin(2 * np.pi * (3 * (i + 1) / dur) * t + i) * 0.5 + 0.5) ** 3
        car = np.sin(2 * np.pi * f * t) * 0.4 + fft_filter(circular_noise(n, rng), f * 0.6, f * 1.6, 3) * 0.5
        pan = 0.5 + 0.5 * np.sin(2 * np.pi * (2 / dur) * t + i * 1.7)
        L += car * env * (1 - pan) * 0.45
        R += car * env * pan * 0.45
    write_wav("mirror_whisper_loop.wav", np.stack([L, R], axis=1), 0.5, stereo=True)


# ------------------------------------------------------------------ one shots
def gen_footsteps():
    rng = np.random.default_rng(5050)
    for i in range(5):
        d = 0.22
        t = tt(d)
        thud = np.sin(2 * np.pi * (rng.uniform(72, 105) * t - 30 * t * t)) * np.exp(-t / rng.uniform(0.025, 0.045))
        scuff = fft_filter(noise(len(t), rng), 350, 1600, 2) * np.exp(-t / rng.uniform(0.015, 0.03))
        click = fft_filter(noise(len(t), rng), 1800, 5000, 2) * np.exp(-t / 0.006) * 0.18
        x = fade(thud * 0.8 + scuff * rng.uniform(0.18, 0.32) + click, 0.002, 0.03)
        write_wav(f"step_wood_{i + 1}.wav", x, 0.5)
    for i in range(3):
        d = 0.2
        t = tt(d)
        thud = np.sin(2 * np.pi * (rng.uniform(95, 135) * t - 40 * t * t)) * np.exp(-t / 0.02)
        slap = fft_filter(noise(len(t), rng), 1200, 5500, 2) * np.exp(-t / rng.uniform(0.008, 0.014))
        x = fade(thud * 0.45 + slap * 0.5, 0.001, 0.03)
        write_wav(f"step_tile_{i + 1}.wav", x, 0.42)


def gen_door_sounds():
    rng = np.random.default_rng(6060)
    # creak
    dur = 1.7
    t = tt(dur)
    base = 520 + 280 * np.sin(2 * np.pi * 0.55 * t) + 80 * np.sin(2 * np.pi * 3.1 * t)
    jitter = fft_filter(noise(len(t), rng), 1, 25, 2)
    phase = np.cumsum(2 * np.pi * (base + jitter * 220) / SR)
    env = np.clip(np.sin(np.pi * t / dur), 0, 1) ** 0.6 * (0.7 + 0.3 * np.sin(2 * np.pi * 9 * t) ** 2)
    creak = (np.sin(phase) * 0.45 + 0.3 * np.sin(2 * phase + 0.4) + 0.18 * np.sin(3 * phase) + 0.12 * fft_filter(noise(len(t), rng), 1000, 3200, 2)) * env
    write_wav("door_creak.wav", fade(creak, 0.02, 0.08), 0.5)
    # heavy close + latch
    dur = 1.0
    x = np.zeros(secs(dur))
    for st, amp in [(0.0, 0.9), (0.09, 0.65), (0.21, 0.35)]:
        t = tt(0.5)
        th = np.sin(2 * np.pi * (62 * t + 25 * np.exp(-t / 0.02) * 0.02)) * np.exp(-t / 0.11) + 0.6 * fft_filter(noise(len(t), rng), 80, 700, 2) * np.exp(-t / 0.045)
        pos = secs(st)
        x[pos:pos + len(th)] += th * amp
    # latch click
    for st, f, a in [(0.42, 1800, 0.35), (0.48, 1200, 0.25), (0.55, 2400, 0.2)]:
        t = tt(0.04)
        c = np.sin(2 * np.pi * f * t) * np.exp(-t / 0.007) + 0.4 * noise(len(t), rng) * np.exp(-t / 0.004)
        pos = secs(st)
        x[pos:pos + len(c)] += c * a
    write_wav("door_close.wav", fade(x, 0.002, 0.05), 0.8)
    # chain rattle
    dur = 1.0
    x = np.zeros(secs(dur))
    for _ in range(24):
        st = rng.uniform(0.0, 0.75)
        f = rng.uniform(1500, 5200)
        t = tt(rng.uniform(0.03, 0.12))
        ping = np.sin(2 * np.pi * f * t + 3 * np.sin(2 * np.pi * f * 0.7 * t)) * np.exp(-t / rng.uniform(0.008, 0.03))
        pos = secs(st)
        x[pos:pos + len(ping)] += ping * rng.uniform(0.2, 1.0)
    write_wav("chain_rattle.wav", fade(x, 0.002, 0.08), 0.55)
    # three knocks
    dur = 1.8
    x = np.zeros(secs(dur))
    for st in (0.05, 0.39, 0.76):
        t = tt(0.45)
        k = np.sin(2 * np.pi * (84 * t + 20 * t * t)) * np.exp(-t / 0.07) + 0.7 * fft_filter(noise(len(t), rng), 90, 650, 2) * np.exp(-t / 0.028)
        k += 0.25 * np.sin(2 * np.pi * 240 * t) * np.exp(-t / 0.03)
        pos = secs(st)
        x[pos:pos + len(k)] += k
    # room echo
    y = x.copy()
    for d, g in [(0.31, 0.35), (0.62, 0.16), (0.93, 0.08)]:
        y[secs(d):] += x[:-secs(d)] * g
    write_wav("knock_3.wav", fade(y, 0.003, 0.1), 0.85)
    # lock click
    t = tt(0.3)
    x = np.zeros(len(t))
    for st, f, d, a in [(0.02, 950, 0.03, 0.6), (0.11, 1700, 0.02, 0.8), (0.17, 600, 0.05, 0.4)]:
        pos = secs(st)
        seg_t = tt(0.12)
        seg = (np.sin(2 * np.pi * f * seg_t) + 0.5 * noise(len(seg_t), rng)) * np.exp(-seg_t / d)
        x[pos:pos + len(seg)] += seg * a
    write_wav("lock_click.wav", fade(x, 0.001, 0.03), 0.6)


def gen_beeps_and_dings():
    # SMS double beep
    dur = 0.55
    x = np.zeros(secs(dur))
    for st, f, ln in [(0.02, 1046, 0.12), (0.18, 1318, 0.16), (0.36, 1568, 0.10)]:
        t = tt(ln)
        b = (np.sin(2 * np.pi * f * t) + 0.25 * np.sin(2 * np.pi * 2 * f * t)) * np.clip(t / 0.005, 0, 1) * np.clip((ln - t) / 0.02, 0, 1)
        pos = secs(st)
        x[pos:pos + len(b)] += b * 0.8
    write_wav("sms_beep.wav", x, 0.42)
    # microwave ding
    dur = 1.3
    t = tt(dur)
    x = (np.sin(2 * np.pi * 1568 * t) + 0.45 * np.sin(2 * np.pi * 2093 * t) + 0.25 * np.sin(2 * np.pi * 3136 * t) + 0.4 * np.sin(2 * np.pi * 784 * t)) * np.exp(-t / 0.42)
    x *= np.clip(t / 0.002, 0, 1)
    write_wav("microwave_ding.wav", fade(x, 0.001, 0.1), 0.55)
    # TV on / off
    dur = 0.7
    t = tt(dur)
    on = np.zeros(len(t))
    on += np.sin(2 * np.pi * (90 * t + 20 * np.exp(-t / 0.03))) * np.exp(-t / 0.18) * 0.8
    on += np.sin(2 * np.pi * (9000 * np.exp(-t / 0.08) + 200) * t / 6) * np.exp(-t / 0.25) * 0.15
    on += fft_filter(noise(len(t), np.random.default_rng(1)), 700, 7000, 2) * np.clip(t / 0.12, 0, 1) * 0.25
    write_wav("tv_on.wav", fade(on, 0.001, 0.08), 0.7)
    dur = 0.5
    t = tt(dur)
    off = sine_sweep(dur, 1800, 120, True) * np.exp(-t / 0.2) * 0.5 + np.sin(2 * np.pi * 55 * t) * np.exp(-t / 0.08) * 0.8
    write_wav("tv_off.wav", fade(off, 0.001, 0.08), 0.6)
    # cabinet creak short
    t = tt(0.6)
    base = 340 + 140 * np.sin(np.pi * t / 0.6)
    ph = np.cumsum(2 * np.pi * base / SR)
    c = (np.sin(ph) * 0.5 + 0.2 * np.sin(2.01 * ph)) * np.clip(np.sin(np.pi * t / 0.6), 0, 1) ** 0.7
    c += fft_filter(noise(len(t), RNG), 600, 2200, 2) * np.sin(np.pi * t / 0.6) * 0.14
    write_wav("cabinet_open.wav", fade(c, 0.01, 0.08), 0.35)
    # pills rattle
    dur = 0.9
    x = np.zeros(secs(dur))
    rng = np.random.default_rng(7070)
    for _ in range(46):
        st = rng.uniform(0.0, 0.78)
        f = rng.uniform(1800, 4800)
        t = tt(0.025)
        p = np.sin(2 * np.pi * f * t) * np.exp(-t / 0.004) + 0.5 * noise(len(t), rng) * np.exp(-t / 0.003)
        pos = secs(st)
        x[pos:pos + len(p)] += p * rng.uniform(0.15, 0.8)
    write_wav("pills_rattle.wav", fade(x, 0.002, 0.05), 0.55)
    # phone answer static burst
    dur = 0.8
    t = tt(dur)
    x = fft_filter(noise(len(t), np.random.default_rng(88)), 600, 5000, 2) * (0.5 + 0.5 * np.sin(2 * np.pi * 4 * t)) * 0.5
    x *= np.clip(t / 0.01, 0, 1) * np.exp(-t / 0.35)
    pos = secs(0.01)
    x[pos:pos + 800] += np.sin(2 * np.pi * 800 * tt(800 / SR)) * 0.7
    write_wav("phone_answer.wav", fade(x, 0.001, 0.08), 0.45)


def gen_scares():
    rng = np.random.default_rng(8080)
    # mirror crack
    dur = 1.6
    t = tt(dur)
    x = np.sin(2 * np.pi * (75 * t - 20 * t * t)) * np.exp(-t / 0.12) * 0.8
    # glass crack transient
    cr = noise(len(t), rng) * np.exp(-t / 0.025) * 0.9
    cr = fft_filter(cr, 1500, 9000, 2)
    x += cr
    for _ in range(28):
        st = rng.uniform(0.02, 0.55)
        f = rng.uniform(2200, 8000)
        d = rng.uniform(0.08, 0.4)
        tg = tt(d)
        ping = (np.sin(2 * np.pi * f * tg) + 0.5 * np.sin(2 * np.pi * f * 1.47 * tg)) * np.exp(-tg / (d * 0.3))
        pos = secs(st)
        x[pos:pos + len(ping)] += ping * rng.uniform(0.12, 0.35)
    write_wav("mirror_crack.wav", fade(x, 0.001, 0.1), 0.8)
    # light burst
    dur = 0.6
    t = tt(dur)
    x = np.sin(2 * np.pi * 130 * t) * np.exp(-t / 0.02) * 0.9 + fft_filter(noise(len(t), rng), 800, 6000, 2) * np.exp(-t / 0.06) * 0.9
    x += np.sign(np.sin(2 * np.pi * 100 * t)) * np.exp(-t / 0.1) * 0.15
    write_wav("light_burst.wav", fade(x, 0.0005, 0.05), 0.8)
    # whispers / breaths
    def breath(name, dur, lo, hi, seed, peak=0.4, formant=0.0):
        r = np.random.default_rng(seed)
        t = tt(dur)
        n = fft_filter(noise(len(t), r), lo, hi, 2)
        env = np.clip(t / 0.18, 0, 1) * np.clip((dur - t) / 0.4, 0, 1) * (0.75 + 0.25 * np.sin(2 * np.pi * 3.2 * t + 0.3))
        y = n * env
        if formant > 0:
            y *= 0.55 + 0.45 * np.sin(2 * np.pi * formant * t + 0.5 * np.sin(2 * np.pi * 1.3 * t)) ** 2
        write_wav(name, fade(y, 0.02, 0.08), peak)
    breath("whisper_1.wav", 2.0, 700, 3400, 71, 0.32, formant=4.2)
    breath("ghost_breath.wav", 1.6, 250, 1800, 72, 0.38, formant=2.0)
    # jump scare stinger
    dur = 2.6
    t = tt(dur)
    x = np.zeros(len(t))
    boom = np.sin(2 * np.pi * (58 * t - 12 * t * t)) * np.exp(-t / 0.5) * 1.2
    x += boom
    # screaming cluster with downward glide + vibrato
    glide = 1.0 + 0.35 * np.exp(-t / 0.5)
    for f0, amp, detune in [(740, 0.4, 1.0), (784, 0.35, 1.006), (1046, 0.28, 0.994), (1245, 0.22, 1.01), (1760, 0.15, 0.99)]:
        ph = np.cumsum(2 * np.pi * f0 * glide * detune * (1 + 0.012 * np.sin(2 * np.pi * 11 * t)) / SR)
        saw = 2 * ((ph / (2 * np.pi)) % 1.0) - 1
        x += amp * saw * np.exp(-t / 0.85) * np.clip(t / 0.01, 0, 1)
    scream_noise = fft_filter(noise(len(t), rng), 900, 5000, 2) * np.exp(-t / 0.22) * np.clip(t / 0.015, 0, 1) * 0.7
    x += scream_noise
    # metallic scrape
    ph = np.cumsum(2 * np.pi * (2800 / (1 + t * 3.0)) / SR)
    x += np.sin(ph) * np.exp(-t / 0.2) * 0.2
    x = np.tanh(x * 1.2)
    write_wav("jumpscare.wav", fade(x, 0.002, 0.25), 0.95)
    # low sting
    dur = 2.8
    t = tt(dur)
    sw = (t / dur) ** 2.2
    x = np.sin(2 * np.pi * (42 * t)) * sw * 0.9 + np.sin(2 * np.pi * 63 * t + 0.5) * sw * 0.4
    x += fft_filter(noise(len(t), rng), 200, 2500, 2) * sw * 0.35
    hit = t > dur - 0.7
    ht = t[hit] - (dur - 0.7)
    x[hit] += np.sin(2 * np.pi * 49 * ht) * np.exp(-ht / 0.2) * 1.2
    x[hit] += fft_filter(noise(len(t), rng), 80, 1200, 2)[hit] * np.exp(-ht / 0.08) * 0.8
    write_wav("sting_low.wav", fade(x, 0.02, 0.15), 0.85)
    # ghost lunge rushing noise
    dur = 0.8
    t = tt(dur)
    up = fft_filter(noise(len(t), rng), 300, 6000, 2) * (t / dur) ** 3
    write_wav("whoosh.wav", fade(up, 0.01, 0.03), 0.7)


def gen_ui_and_misc():
    # UI hover / select
    t = tt(0.06)
    hover = (np.sin(2 * np.pi * 1320 * t) + 0.3 * noise(len(t), RNG)) * np.exp(-t / 0.012)
    write_wav("ui_hover.wav", fade(hover, 0.001, 0.01), 0.22)
    dur = 0.25
    t = tt(dur)
    sel = np.sin(2 * np.pi * 620 * t) * np.exp(-t / 0.035) + 0.5 * np.sin(2 * np.pi * 930 * t) * np.exp(-t / 0.025)
    sel += fft_filter(noise(len(t), RNG), 1500, 5000, 2) * np.exp(-t / 0.006) * 0.4
    write_wav("ui_select.wav", fade(sel, 0.001, 0.04), 0.4)
    # eating cutlery / ceramic
    dur = 3.2
    x = np.zeros(secs(dur))
    rng = np.random.default_rng(9090)
    for st, f, a in [(0.10, 2600, 0.4), (0.32, 3100, 0.3), (0.55, 2300, 0.35), (1.20, 2900, 0.3), (1.45, 3400, 0.25), (2.10, 2500, 0.35), (2.35, 2100, 0.25)]:
        t = tt(0.35)
        clink = (np.sin(2 * np.pi * f * t) + 0.5 * np.sin(2 * np.pi * f * 1.52 * t) + 0.3 * np.sin(2 * np.pi * f * 2.31 * t)) * np.exp(-t / 0.07)
        pos = secs(st)
        x[pos:pos + len(clink)] += clink * a
    for _ in range(7):
        st = rng.uniform(0.4, 2.9)
        t = tt(0.18)
        chew = fft_filter(noise(len(t), rng), 250, 1500, 2) * np.sin(np.pi * t / 0.18) ** 2
        pos = secs(st)
        x[pos:pos + len(chew)] += chew * 0.25
    write_wav("eat.wav", fade(x, 0.005, 0.1), 0.45)
    # tape stop/glitch
    dur = 1.1
    t = tt(dur)
    ph = 2 * np.pi * (240 * t + 0.5 * (-230) * t * t / dur)
    gl = np.sign(np.sin(ph)) * np.exp(-t / 0.45) * 0.35
    gl += fft_filter(noise(len(t), rng), 700, 5000, 2) * np.exp(-t / 0.08) * 0.5
    gl = np.tanh(gl * 2) * 0.6
    write_wav("tape_stop.wav", fade(gl, 0.002, 0.1), 0.5)
    # clock tick loop (4 s, tick-tock)
    dur = 4.0
    x = np.zeros(secs(dur))
    for i in range(4):
        f = 2300 if i % 2 == 0 else 1800
        t = tt(0.03)
        tick = (np.sin(2 * np.pi * f * t) + 0.6 * noise(len(t), RNG) * np.exp(-t / 0.0015)) * np.exp(-t / 0.006)
        x[secs(i):secs(i) + len(tick)] += tick * 0.6
    write_wav("clock_tick_loop.wav", fade(x, 0.001, 0.01), 0.25)


def main():
    print("generating audio ->", OUT)
    gen_amb_rain()
    gen_amb_drone()
    gen_hum("hum_bathroom_loop.wav", 8.0, 50.0, [(1, 0.22), (2, 0.12), (3, 0.08), (4, 0.04), (7, 0.02)], 0.05, 0.35, 0.45)
    gen_hum("fridge_hum_loop.wav", 6.0, 60.0, [(1, 0.36), (2, 0.20), (3, 0.07)], 0.035, 0.0, 0.4)
    gen_hum("microwave_hum_loop.wav", 5.0, 50.0, [(1, 0.16), (2, 0.22), (4, 0.08), (6, 0.04)], 0.22, 0.18, 0.45)
    gen_tv_static()
    gen_phone_ring()
    gen_heartbeat()
    gen_chase_music()
    gen_whisper_loop()
    gen_footsteps()
    gen_door_sounds()
    gen_beeps_and_dings()
    gen_scares()
    gen_ui_and_misc()
    print("done:", len(list(OUT.glob('*.wav'))), "wav files")


if __name__ == "__main__":
    main()
