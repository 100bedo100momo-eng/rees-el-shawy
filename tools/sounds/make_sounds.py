#!/usr/bin/env python3
"""بيولّد أصوات التنبيه المخصصة (WAV أحادي 22.05kHz) بدون أي مكتبات خارجية.

  flip_sizzle.wav : تشششش (ضوضاء مفلترة + طرقعات صغيرة)
  move_knock.wav  : نقرتين خشب + تشش قصيرة
  ready_bell.wav  : جرس نحاس (توافقيات غير متناسقة بتخمد)
  coal_low.wav    : نغمتين هابطتين مستعجلتين (الفحم قرب يخلص)

شغّله من جذر المشروع:  python3 tools/sounds/make_sounds.py
"""
import math, random, struct, wave, os

SR = 22050
rnd = random.Random(11)
OUT = os.path.join(os.path.dirname(__file__), "..", "..", "assets", "sounds")


def write(name, samples):
    peak = max(1e-9, max(abs(s) for s in samples))
    data = b"".join(struct.pack("<h", int(max(-1, min(1, s / peak * 0.92)) * 32767)) for s in samples)
    with wave.open(os.path.join(OUT, name), "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes(data)


def env_ad(n, a, d_pow=2.0):
    na = max(1, int(n * a))
    return [i / na if i < na else (1 - (i - na) / max(1, n - na)) ** d_pow for i in range(n)]


def sizzle(dur, level=1.0, seed=0):
    r = random.Random(seed)
    n = int(SR * dur)
    e = env_ad(n, 0.06, 1.6)
    out, prev, lp = [], 0.0, 0.0
    for i in range(n):
        w = r.uniform(-1, 1)
        hp = w - prev * 0.85          # مرشّح بسيط للترددات العالية (تششش)
        prev = w
        lp += (hp - lp) * 0.55
        crackle = 0.0
        if r.random() < 0.012:
            crackle = r.uniform(-1, 1) * 2.2
        out.append((lp * 0.9 + crackle) * e[i] * level)
    return out


def tone(freq, dur, harm=((1, 1.0),), decay=6.0, attack=0.003):
    n = int(SR * dur)
    out = []
    for i in range(n):
        t = i / SR
        a = min(1.0, t / attack)
        v = sum(amp * math.sin(2 * math.pi * freq * h * t) for h, amp in harm)
        out.append(v * a * math.exp(-decay * t))
    return out


def mix(*parts):
    n = max(len(p[1]) + int(p[0] * SR) for p in parts)
    out = [0.0] * n
    for off, s in parts:
        o = int(off * SR)
        for i, v in enumerate(s):
            out[o + i] += v
    return out


# 1) تشششش: ٠.٩ ثانية
write("flip_sizzle.wav", sizzle(0.9, 1.0, 3))

# 2) نقرتين خشب + تشش قصيرة
knock = lambda f: tone(f, 0.12, ((1, 1.0), (2.4, 0.5), (4.1, 0.25)), decay=38, attack=0.001)
write("move_knock.wav", mix((0.0, knock(420)), (0.16, knock(520)), (0.34, sizzle(0.35, 0.55, 5))))

# 3) جرس نحاس: ضربتين
bell_h = ((1, 1.0), (2.0, 0.55), (2.76, 0.6), (4.07, 0.35), (5.4, 0.25), (8.93, 0.12))
bell = lambda f, d: tone(f, d, bell_h, decay=3.2, attack=0.002)
write("ready_bell.wav", mix((0.0, bell(880, 1.4)), (0.55, bell(1174, 1.6))))

# 4) الفحم ناقص: نغمتين هابطتين × ٢
buzz = lambda f: tone(f, 0.18, ((1, 1.0), (3, 0.33), (5, 0.2)), decay=9, attack=0.004)
write("coal_low.wav", mix((0.0, buzz(660)), (0.22, buzz(440)), (0.55, buzz(660)), (0.77, buzz(440))))
print("sounds ok")
