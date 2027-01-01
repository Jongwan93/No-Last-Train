"""소리 굽기: 좀비 목소리, 때리고 부서지는 소리, 배경 소리를 코드로 만들어 assets/sound에 ogg로 넣어요. 배경음악은 music.py가 따로 구워요.
    pip install soundfile
    python tools/sound/bake.py [만들 폴더] [이름 앞글자 ...]      (이름을 주면 그것만 다시)
이름 끝의 번호(_0, _1 ...)는 같은 소리의 다른 버전이에요. sounds.json에 몇 개씩 있는지 적어요."""
import json, os, re, sys, zlib
from multiprocessing import Pool
import numpy as np
from scipy.signal import butter, lfilter, sosfilt, fftconvolve

R = 24000        # 효과음
M = 32000        # 음악 (두 귀)
TAU = 2 * np.pi


# ---------------------------------------------------------------- 연장통

def T(d, r=R): return np.arange(int(d * r)) / r
def noise(g, n): return g.uniform(-1, 1, n)
def fit(x, n): return np.pad(x, (0, max(0, n - len(x))))[:n]

def band(x, lo, hi, r=R, order=2):
    hi = min(hi, r * 0.49)
    if lo <= 0: s = butter(order, hi, "low", fs=r, output="sos")
    elif hi >= r * 0.48: s = butter(order, lo, "high", fs=r, output="sos")
    else: s = butter(order, [lo, hi], "band", fs=r, output="sos")
    return sosfilt(s, x, axis=0)

def peak(x, f, bw, r=R):
    """울림통 하나 (세기는 한가운데서 1)"""
    p = np.exp(-np.pi * bw / r); w = TAU * f / r
    return lfilter([(1 - p * p) * 0.5, 0, -(1 - p * p) * 0.5], [1, -2 * p * np.cos(w), p * p], x)

def drift(g, n, hz, r=R):
    """천천히 헤매는 값 (-1 ~ 1쯤)"""
    k = max(4, int(n / r * hz) + 4)
    return np.interp(np.linspace(0, k - 1, n), np.arange(k), g.normal(0, 0.5, k))

def env(n, *pts):
    """(때 0~1, 크기) 점들을 이은 모양"""
    x, y = zip(*pts)
    e = np.interp(np.linspace(0, 1, n), x, y)
    k = max(1, min(n // 8, 96)); return np.convolve(np.pad(e, (k // 2, k - 1 - k // 2), mode="edge"), np.ones(k) / k, "valid")[:n]

def put(out, x, at, gain=1.0, r=R):
    a = int(at * r)
    if a >= len(out): return
    x = x[:len(out) - a]; out[a:a + len(x)] += x * gain

def room(x, g, secs, wet, lo=120, hi=5000, r=R, pre=0.012):
    """울림. 뒤로 갈수록 높은 소리가 먼저 죽어요"""
    n = int(secs * r); t = np.arange(n) / r
    ir = band(noise(g, n), lo, hi, r) * np.exp(-6.0 * t / secs) + 1.2 * band(noise(g, n), lo, hi * 0.35, r) * np.exp(-4.0 * t / secs)
    ir /= np.sqrt(np.sum(ir ** 2)) + 1e-9
    y = np.concatenate([x, np.zeros(n)])
    return y + wet * np.concatenate([np.zeros(int(pre * r)), fftconvolve(x, ir)])[:len(y)]

def squash(x, k): return np.tanh(x * k) / np.tanh(k)
def norm(x, top=0.89): return x * (top / (np.max(np.abs(x)) + 1e-9))
def ends(x, a=0.003, b=0.03, r=R):
    x = x.copy(); i, j = int(a * r), int(b * r)
    x[:i] *= np.linspace(0, 1, i); x[-j:] *= np.linspace(1, 0, j) ** 1.5; return x


# ---------------------------------------------------------------- 목소리: 성대가 떨고(원천), 목과 입이 울려요(거르개)

VOWEL = {"a": (730, 1150, 2500, 3400), "o": (480, 850, 2400, 3200), "u": (320, 720, 2250, 3100), "e": (560, 1750, 2500, 3500), "i": (320, 2150, 2900, 3600), "x": (610, 1330, 2300, 3300), "m": (240, 900, 2100, 3000)}

def mouth(x, v, size):
    f = VOWEL[v]; out = 0
    for i, (hz, bw, k) in enumerate(zip(f, (95, 130, 210, 320), (1.0, 0.75, 0.42, 0.26))): out = out + peak(x, hz * size, bw * 1.25, R) * k
    return out

def voice(g, dur, pitch, vowels, loud, size=1.0, rough=0.5, breath=0.3, fry=0.4, wet=0.3, drive=2.5, shake=0.0, bright=2300):
    """pitch, loud = env 점들, vowels = 차례로 지나가는 입 모양. rough = 갈라짐, fry = 목 긁는 소리, wet = 가래, bright = 이보다 높은 소리는 점점 죽어요"""
    n = int(dur * R); t = np.arange(n) / R
    f = env(n, *pitch) * (1 + 0.035 * drift(g, n, 7) + 0.02 * rough * drift(g, n, 34) + shake * np.sin(TAU * (5.2 + drift(g, n, 2)) * t))
    ph = np.cumsum(f) / R; u = ph % 1.0
    jump = g.normal(0, 1, int(ph[-1]) + 3)                    # 떨릴 때마다 세기가 달라요
    k = ph.astype(int); hard = np.clip(1 + 0.26 * rough * jump[k], 0.2, 2)
    odd = 1 - fry * (k % 2) * np.clip(0.6 + drift(g, n, 5), 0, 1)     # 한 번 걸러 약하게: 한 옥타브 아래의 으르렁
    src = np.where(u < 0.62, np.where(u < 0.46, np.sin(np.pi * u / 0.92), np.cos(np.pi * (u - 0.46) / 0.32)) ** 2, 0) * hard * odd      # 천천히 열리고 탁 닫혀요
    src = np.diff(src, prepend=src[0]) * R / 1100 + 0.35 * (src - np.mean(src))
    false = 1 - 0.5 * rough * np.clip(np.sin(TAU * np.cumsum(38 + 14 * drift(g, n, 6)) / R) + 0.3, 0, 1)      # 목젖이 떨려요
    hiss = band(noise(g, n), 350, 5000) * (0.55 + 0.45 * np.where(u < 0.55, 1, 0.25))
    x = src * false * (1 - 0.5 * breath) + hiss * breath * 0.55
    pos = np.linspace(0, len(vowels) - 1, n) if len(vowels) > 1 else np.zeros(n)
    pos = np.clip(pos + 0.25 * drift(g, n, 4), 0, len(vowels) - 1); y = np.zeros(n)
    for i, v in enumerate(vowels): y += mouth(x, v, size) * np.clip(1 - np.abs(pos - i), 0, 1)
    if wet > 0:                                                # 가래와 피거품
        b = np.zeros(n)
        for _ in range(int(dur * 26 * wet)):
            m = int(R * g.uniform(0.006, 0.022)); s = np.arange(m) / R; h = g.uniform(260, 900)
            put(b, np.sin(TAU * (h * s + h * 14 * s * s)) * np.sin(np.pi * np.arange(m) / m) ** 2, g.uniform(0, dur), g.uniform(0.1, 0.5))
        y = y / (np.std(y) + 1e-9) * 0.2 * (1 - 0.35 * wet * np.clip(drift(g, n, 22), 0, 1)) + b * 0.32 * wet
    y = y / (np.std(y) + 1e-9) * 0.24
    return ends(band(squash(y * env(n, *loud), drive), 0, bright, order=1) * 0.75 + 0.25 * band(squash(y * env(n, *loud), drive), 0, bright * 2.2, order=2), 0.012, 0.06)

SWELL = [(0, 0), (0.18, 0.7), (0.45, 1), (0.75, 0.6), (1, 0)]

def growl(g, dur, pitch, vowels, loud, size=0.9, trill=((0, 27), (1, 19)), deep=0.85, breath=0.45, wet=0.35, drive=3.0, bright=2600):
    """그르르릉: 목구멍이 떨릴 때마다 닫혔다 열려요. 엔진처럼 들리지 않게 세 가지를 지켜요.
    하나, 떨림의 간격과 세기가 저마다 달라요 (고르면 모터가 돼요). 둘, 음높이는 거의 그대로예요 (크게 솟았다 내려오면 오토바이가 돼요).
    셋, 목젖이 1초에 스무 번 남짓 막았다 터뜨려서 '르르르'가 들려요. trill = 그 빠르기, deep = 막히는 깊이"""
    n = int(dur * R); f = env(n, *pitch) * (1 + 0.07 * drift(g, n, 6)); tr = env(n, *trill)
    src = np.zeros(n); at = 0.0
    while at < n - 1:                                          # 성대: 들쭉날쭉한 떨림 하나하나
        hz = f[int(at)]; m = int(R * g.uniform(0.35, 0.6) / hz); s = np.arange(m) / m
        one = np.sin(np.pi * s ** 0.7) ** 2 * (1 + 0.22 * noise(g, m) * s); k = np.exp(g.normal(0, 0.34)) * (0.35 if g.random() < 0.1 else 1)
        a = int(at); src[a:a + m] += (np.diff(one, prepend=0) * R / 1100 * k)[:n - a]
        at += R / hz * max(0.6, 1 + g.normal(0, 0.04))
    flap = np.zeros(n); at = 0.0
    while at < n - 1:                                          # 목젖: 탁 열리고 스르르 닫혀요
        m = int(R / tr[int(at)] * max(0.5, 1 + g.normal(0, 0.2))); s = np.arange(m) / m; k = np.exp(g.normal(0, 0.3)); a = int(at)
        flap[a:a + m] = (np.minimum(1, s / 0.12) * np.exp(-2.6 * np.maximum(0, s - 0.12)) * k)[:n - a]; at += m
    flap = band(flap, 0, 180, order=1); gate = 1 - 0.8 * deep + 0.8 * deep * flap
    hiss = band(noise(g, n), 220, 2600) * (0.25 + 0.75 * np.clip(flap, 0, 1.4))
    x = src / (np.std(src) + 1e-9) * (1 - 0.55 * breath) + hiss / (np.std(hiss) + 1e-9) * breath * 0.34
    pos = np.clip((np.linspace(0, len(vowels) - 1, n) if len(vowels) > 1 else np.zeros(n)) + 0.22 * drift(g, n, 3), 0, len(vowels) - 1); y = np.zeros(n)
    for i, v in enumerate(vowels): y += mouth(x, v, size) * np.clip(1 - np.abs(pos - i), 0, 1)
    shut = mouth(x, "m", size * 0.8); o = np.clip(flap, 0, 1)                 # 막힌 동안에는 코로만 새요
    y = band((y * o + 0.6 * shut * (1 - o)) * gate, 0, 2100, order=1)
    y = y / (np.std(y) + 1e-9) * 0.22; b = np.zeros(n)
    for _ in range(int(dur * 34 * wet)):                       # 가래
        m = int(R * g.uniform(0.005, 0.02)); s = np.arange(m) / R; h = g.uniform(240, 1000)
        put(b, np.sin(TAU * (h * s + h * 14 * s * s)) * np.sin(np.pi * np.arange(m) / m) ** 2, g.uniform(0, dur), g.uniform(0.1, 0.5))
    y = squash((band(y, 150, R) + b * 0.3 * wet) * env(n, *loud), drive)
    return ends(band(y, 0, bright, order=1) * 0.75 + 0.25 * band(y, 0, bright * 2, order=2), 0.01, 0.06)

def after(g, *parts):      # 숨을 고르며 이어지는 으르렁: (소리, 앞의 것과 사이 시간, 크기)
    out = np.zeros(int(R * sum(len(x) / R + max(0, gap) for x, gap, _ in parts)) + 1); at = 0.0
    for x, gap, k in parts: at += gap; put(out, x, at, k); at += len(x) / R
    return out

SWELL = [(0, 0), (0.18, 0.7), (0.45, 1), (0.75, 0.6), (1, 0)]

def groan(g, i):           # 그르르… 그르르릉. 사람의 목에서 나오는 것이라 끝은 콧소리로 닫혀요
    she = i % 3 == 2; hz = g.uniform(112, 138) if she else g.uniform(64, 90); size = 1.1 if she else g.uniform(0.84, 0.97)
    v = [["x", "a", "m"], ["u", "x", "m"], ["x", "o", "m"], ["o", "x", "u"]][g.integers(4)]; fast = g.uniform(23, 30)
    def one(d, k, loud): return growl(g, d, [(0, hz * k), (0.35, hz * k * g.uniform(1.03, 1.14)), (1, hz * k * 0.84)], v, loud, size, ((0, fast), (1, fast * g.uniform(0.6, 0.78))), g.uniform(0.78, 0.92), g.uniform(0.35, 0.6), g.uniform(0.15, 0.5), g.uniform(2.4, 3.4))
    last = one(g.uniform(1.0, 1.6), 0.96, [(0, 0), (0.1, 0.8), (0.35, 1), (0.75, 0.55), (1, 0)])
    if i % 3 == 1: return room(last, g, 0.45, 0.15)            # 한 번에 길게
    return room(after(g, (one(g.uniform(0.35, 0.6), 1.05, [(0, 0), (0.2, 1), (0.7, 0.7), (1, 0)]), 0, 0.75), (last, g.uniform(0.05, 0.16), 1.0)), g, 0.45, 0.15)

def wheeze(g, i):          # 숨만 남은 목소리
    a = voice(g, 0.9, [(0, 96), (1, 60)], ["u", "x"], [(0, 0), (0.4, 1), (1, 0)], 0.9, 1, 1.0, 0.9, 0.5, 1.6)
    b = voice(g, 0.7, [(0, 70), (1, 128)], ["x", "i"], [(0, 0), (0.7, 0.8), (1, 0)], 0.95, 1, 1.0, 0.6, 0.2, 1.6)
    return np.concatenate([a, np.zeros(int(0.12 * R)), b])

def gurgle(g, i):          # 목에 물이 찬 뚱뚱한 놈: 꾸르륵, 그르르
    d = g.uniform(1.3, 1.8)
    x = growl(g, d, [(0, 66), (0.4, 72), (1, 58)], ["o", "x", "u"], SWELL, 0.78, ((0, 17), (0.5, 21), (1, 12)), 0.95, 0.4, 1.0, 2.8, 2200); b = np.zeros(len(x))
    for _ in range(int(d * 16)):                               # 끓어오르는 물거품: 위로 휘는 음
        m = int(R * g.uniform(0.025, 0.07)); s = np.arange(m) / R; h = g.uniform(190, 480)
        put(b, np.sin(TAU * (h * s + h * 5 * s * s)) * np.sin(np.pi * np.arange(m) / m) ** 1.5, g.uniform(0, d * 0.9), g.uniform(0.2, 1))
    return room(x + 0.28 * b * env(len(b), *SWELL), g, 0.4, 0.15)

def cry(g, i):             # 갓난아이: 숨이 넘어가게 세 번. 목이 쉬어서 한 옥타브 아래가 섞여요
    out = np.zeros(int(3.3 * R)); at = 0.05; hz = [430, 470, 395][i]
    for k in range(3):
        d = g.uniform(0.62, 0.95); top = hz * g.uniform(1.0, 1.12)
        put(out, voice(g, d, [(0, top * 0.82), (0.18, top * 1.12), (0.6, top), (1, top * 0.72)], ["x", "a", "a", "x"], [(0, 0), (0.1, 1), (0.75, 0.85), (1, 0)], 1.32, 0.55, 0.25, 0.45, 0.25, 2.2, 0.03, 3600), at, 1 - 0.12 * k)
        at += d + 0.06; m = int(0.2 * R)
        put(out, band(noise(g, m), 900, 4200) * np.hanning(m), at, 0.16); at += g.uniform(0.2, 0.32)
    return room(out, g, 0.7, 0.22)

def snarl(g, i):           # 나를 봤을 때: 숨을 들이켜고 크르르르악. 음이 솟지 않고 입이 벌어지면서 커져요
    she = i == 2; hz = g.uniform(128, 150) if she else g.uniform(82, 108); d = g.uniform(1.0, 1.35); size = 1.16 if she else 0.95; fast = g.uniform(27, 33)
    m = int(0.2 * R); a = mouth(band(noise(g, m), 500, 5000), "x", 1.05) * env(m, (0, 0), (0.75, 1), (1, 0.1)); a = a / (np.std(a) + 1e-9) * 0.06
    b = growl(g, d, [(0, hz * 0.95), (0.25, hz * 1.22), (0.6, hz * 1.14), (1, hz * 0.85)], ["x", "a", "a", "x", "m"], [(0, 0.35), (0.16, 1), (0.55, 0.9), (1, 0)], size, ((0, fast), (0.5, fast * 0.86), (1, fast * 0.6)), 0.8, 0.6, 0.3, 5, 3800)
    low = growl(g, d, [(0, hz * 0.62), (1, hz * 0.55)], ["o", "x", "m"], [(0, 0.5), (0.2, 1), (1, 0)], 0.8, ((0, fast * 0.7), (1, fast * 0.45)), 0.9, 0.35, 0.3, 4)
    return room(after(g, (a, 0, 1), (b + 0.5 * low, 0.0, 1)), g, 0.8, 0.26)

def lunge(g, i):           # 덮칠 때의 짧은 크릉
    hz = g.uniform(84, 118); fast = g.uniform(29, 36)
    return growl(g, g.uniform(0.45, 0.62), [(0, hz), (0.35, hz * 1.2), (1, hz * 0.86)], ["x", "a", "m"], [(0, 0.3), (0.2, 1), (0.65, 0.75), (1, 0)], g.uniform(0.86, 1.02), ((0, fast), (1, fast * 0.7)), 0.75, 0.55, 0.45, 4.5, 3400)

def zdie(g, i):            # 쓰러질 때: 컥 막히고, 떨림이 점점 벌어지다 멎어요
    hz = g.uniform(92, 122)
    a = growl(g, 0.4, [(0, hz * 1.25), (1, hz * 0.95)], ["a", "x"], [(0, 1), (0.5, 0.8), (1, 0.1)], 0.94, ((0, 34), (1, 24)), 0.7, 0.6, 0.6, 4, 3200)
    b = growl(g, g.uniform(1.0, 1.4), [(0, hz * 0.8), (1, hz * 0.6)], ["x", "u", "m"], [(0, 0.6), (0.4, 0.5), (1, 0)], 0.88, ((0, 21), (0.5, 12), (1, 6)), 0.97, 0.7, 1.0, 2.5)
    return room(after(g, (a, 0, 1), (b, 0.06, 1)), g, 0.5, 0.15)

def clicker(g, i):         # 눈먼 놈: 목구멍 깊은 데서 딱, 딱딱딱
    n = int(1.25 * R); out = np.zeros(n); at = 0.02; gap = g.uniform(0.10, 0.14)
    while at < 1.05:
        m = int(0.05 * R); c = np.zeros(m); c[:28] = noise(g, 28) * np.hanning(28)
        put(out, peak(c, g.uniform(900, 1150), 160) * 6 + peak(c, 2350, 260) * 3.4 + peak(c, 430, 120) * 4, at, g.uniform(0.6, 1)); at += gap; gap = max(0.028, gap * g.uniform(0.72, 0.95))
    rasp = voice(g, 1.25, [(0, 88), (1, 60)], ["x", "u"], [(0, 0.1), (0.5, 0.5), (1, 0)], 0.9, 1, 0.9, 1, 0.2, 2)
    return room(norm(out) + 0.3 * rasp, g, 0.8, 0.35)

def roar(g, i):            # 거인의 고함: 큰 가슴 셋이 저마다 그르렁대요
    n = int(2.7 * R); out = np.zeros(n)
    for hz, size, k, fast in ((52, 0.56, 1.0, 13), (71, 0.66, 0.85, 19), (104, 0.82, 0.55, 26)):
        put(out, growl(g, 2.55, [(0, hz * 0.95), (0.2, hz * 1.18), (0.6, hz * 1.1), (1, hz * 0.8)], ["x", "a", "a", "o"], [(0, 0.15), (0.15, 1), (0.6, 0.9), (1, 0)], size, ((0, fast * 1.15), (1, fast * 0.6)), 0.82, 0.5, 0.35, 5.5), 0.0, k)
    put(out, band(noise(g, n), 30, 150) * (0.4 + 0.6 * np.clip(drift(g, n, 24) + 0.5, 0, 1)) * env(n, (0, 0), (0.2, 1), (0.7, 0.7), (1, 0)), 0, 1.0)
    return room(squash(out, 1.6), g, 2.0, 0.42, 60, 2600)

def far(g, i):             # 멀리서 바람에 실려 오는 신음
    x = groan(g, i) if i < 3 else snarl(g, i)
    return room(band(x, 90, 900, order=2), g, 2.8, 2.2, 90, 1200)[: int(4.4 * R)]

def far_scream(g, i):      # 멀리서 사람이 지르는 비명
    hz = (430, 300)[i]
    x = voice(g, 1.5, [(0, hz), (0.12, hz * 2.1), (0.7, hz * 1.8), (1, hz * 1.0)], ["a", "e", "a"], [(0, 0.2), (0.1, 1), (0.75, 0.8), (1, 0)], 1.15 if i == 0 else 0.98, 0.45, 0.25, 0.1, 0, 3, 0.03, 4500)
    return room(band(x, 250, 2100), g, 3.2, 2.6, 200, 1700)[: int(4.6 * R)]

def person(g, i):          # 내가 다칠 때
    hz = g.uniform(128, 160)
    return voice(g, g.uniform(0.3, 0.42), [(0, hz * 1.1), (0.2, hz * 1.55), (1, hz * 0.85)], [["a", "x"], ["x", "o"], ["e", "x"]][i], [(0, 0.6), (0.12, 1), (0.5, 0.5), (1, 0)], 1.0, 0.35, 0.4, 0.15, 0, 2.2)

def shout(g, i):           # 낯선 사람의 고함
    hz = (165, 140)[i]
    return room(voice(g, 0.8, [(0, hz), (0.2, hz * 1.9), (0.7, hz * 1.7), (1, hz)], ["x", "a", "o"], [(0, 0.3), (0.15, 1), (0.7, 0.8), (1, 0)], 0.98, 0.5, 0.3, 0.2, 0, 3.5, 0, 3800), g, 1.4, 0.5)

def cough(g, i):
    out = np.zeros(int(1.0 * R))
    for at, k in ((0, 1), (0.34, 0.8)) if i == 0 else ((0, 0.8), (0.24, 1), (0.52, 0.6)):
        put(out, voice(g, 0.24, [(0, 210), (0.3, 150), (1, 105)], ["x", "a"], [(0, 1), (0.25, 0.8), (1, 0)], 1.0, 0.8, 0.85, 0.3, 0.3, 3), at, k)
    return out

def sneeze(g, i):          # 숨을 들이켰다가 터뜨려요
    out = np.zeros(int(1.1 * R)); at = (0.36, 0.3)[i]
    put(out, band(noise(g, int(at * R)), 900, 3800) * env(int(at * R), (0, 0), (0.8, 1), (1, 0.2)), 0, 0.22)
    put(out, voice(g, 0.3, [(0, (250, 215)[i]), (0.25, 190), (1, 110)], ["x", "u"], [(0, 1), (0.2, 0.9), (1, 0)], 1.0, 0.8, 0.8, 0.3, 0.3, 3), at + 0.02, 1.0)
    put(out, burst(g, 0.26, 1800, 8000, 5), at + 0.03, 0.75)
    return out

def chatter(g, i):         # 무전기 너머로 웅얼거리는 말소리. 알아들을 수는 없어요
    she = i % 2; hz = g.uniform(175, 205) if she else g.uniform(98, 128); x = np.zeros(int(2.4 * R)); at = 0.12
    while at < 1.9:
        d = g.uniform(0.09, 0.2); v = list(g.choice(["a", "o", "u", "e", "i", "x"], 2)); a = hz * g.uniform(0.9, 1.25)
        put(x, voice(g, d, [(0, a), (0.4, a * g.uniform(1.0, 1.15)), (1, a * 0.88)], v, [(0, 0), (0.25, 1), (0.75, 0.8), (1, 0)], 1.14 if she else 0.96, 0.2, 0.2, 0.1, 0, 1.8, 0, 4500), at, g.uniform(0.5, 1))
        if g.random() < 0.5: put(x, burst(g, 0.04, 2200, 6000, 3), at + d, 0.35)
        at += d + (g.uniform(0.18, 0.4) if g.random() < 0.18 else g.uniform(0.0, 0.05))
    x = squash(band(x, 420, 2700, order=3) * 2.5, 3) + 0.07 * band(noise(g, len(x)), 500, 3500); return x * env(len(x), (0, 1), (0.9, 1), (0.93, 0.2), (1, 0)) + fit(squelch(g, i), len(x)) * 0.5
def squelch(g, i):
    return np.concatenate([burst(g, 0.035, 700, 5000, 2), np.zeros(int(0.02 * R)), 0.6 * burst(g, 0.16, 900, 4500, 2.5)])

def pant(g, i):            # 숨찬 숨소리: 들숨, 날숨
    out = np.zeros(int(1.05 * R))
    for at, d, v, k in ((0, 0.42, "e", 0.7), (0.5, 0.5, "x", 1.0)):
        n = int(d * R); put(out, mouth(band(noise(g, n), 300, 7000), v, 1.0) * env(n, (0, 0), (0.35, 1), (1, 0)), at, k)
    return out


# ---------------------------------------------------------------- 발소리, 부딪히는 소리

def thud(g, d, f0, f1, k=4.0):
    t = T(d); return np.sin(TAU * np.cumsum(f1 + (f0 - f1) * np.exp(-t * 26)) / R) * np.exp(-t * k / d)

def burst(g, d, lo, hi, k=5.0): t = T(d); return band(noise(g, len(t)), lo, hi) * np.exp(-t * k / d)

def step_road(g, i):
    x = np.zeros(int(0.22 * R)); put(x, thud(g, 0.09, 150, 82), 0, 0.5); put(x, burst(g, 0.05, 900, 4200), 0, 0.5); put(x, burst(g, 0.09, 1500, 6000, 4), 0.045 + 0.01 * i, 0.26)
    for _ in range(5): put(x, burst(g, 0.012, 2500, 8000), g.uniform(0.01, 0.13), g.uniform(0.05, 0.22))
    return x
def step_grass(g, i):
    n = int(0.26 * R); x = band(noise(g, n), 1100, 6500) * env(n, (0, 0), (0.12, 0.9), (0.4, 0.3), (0.55, 0.5), (1, 0)) * (0.6 + 0.4 * np.clip(drift(g, n, 90), 0, 2)); put(x, thud(g, 0.1, 95, 60), 0, 0.35); return x
def step_wood(g, i):
    x = np.zeros(int(0.3 * R)); c = burst(g, 0.02, 200, 5000)
    for hz, k in ((118, 1.0), (236, 0.6), (415, 0.35), (690, 0.18)): put(x, peak(fit(c, int(0.25 * R)), hz * (1 + 0.06 * i), 26, R) * 14, 0, k)
    put(x, burst(g, 0.03, 700, 3000), 0, 0.25)
    if i == 2: put(x, creak(g, 9)[: int(0.2 * R)], 0.06, 0.18)
    return x
def step_snow(g, i):
    n = int(0.3 * R); return band(noise(g, n), 500, 3200) * env(n, (0, 0), (0.15, 1), (0.5, 0.7), (1, 0)) * np.clip(0.2 + drift(g, n, 170), 0, 2)

def drag(g, i):            # 발을 끌며 걷는 소리
    n = int(g.uniform(0.55, 0.8) * R); x = band(noise(g, n), 350, 3000) * env(n, (0, 0), (0.25, 0.7), (0.7, 1), (0.86, 0.3), (1, 0)) * np.clip(0.55 + 0.5 * drift(g, n, 55), 0, 2)
    put(x, thud(g, 0.12, 105, 58), n / R - 0.13, 0.9); return x

def wet(g, d, k):          # 살과 피
    x = np.zeros(int(d * R))
    for _ in range(int(k)):
        put(x, burst(g, g.uniform(0.008, 0.03), g.uniform(300, 900), g.uniform(1800, 5200)), abs(g.normal(0, d * 0.35)), g.uniform(0.15, 0.7))
    return x
def hit(g, i):
    x = np.zeros(int(0.36 * R)); put(x, thud(g, 0.2, 190, 52), 0, 1.0); put(x, burst(g, 0.05, 300, 2600), 0, 0.9); put(x, wet(g, 0.22, 16), 0.012, 0.75)
    if i % 2: put(x, crack(g), 0.004, 0.5)          # 뼈
    return squash(x, 2.2)
def crack(g):
    x = np.zeros(int(0.12 * R))
    for _ in range(4): put(x, peak(fit(burst(g, 0.004, 800, 9000), int(0.06 * R)), g.uniform(700, 2300), 180) * 7, g.uniform(0, 0.045), g.uniform(0.4, 1))
    return x
def gore(g, i):            # 터지고 뭉개지는 소리
    x = np.zeros(int(0.75 * R)); put(x, thud(g, 0.24, 130, 40), 0, 0.9); put(x, crack(g), 0, 0.8); put(x, crack(g), 0.05, 0.6); put(x, wet(g, 0.6, 60), 0.02, 0.85); return squash(x, 2)
def bite(g, i):
    x = np.zeros(int(0.6 * R)); put(x, wet(g, 0.4, 34), 0.02, 0.8); put(x, crack(g), 0.05, 0.4); put(x, thud(g, 0.12, 160, 70), 0, 0.6); return x
def swing(g, i):
    n = int(0.24 * R); t = np.linspace(0, 1, n); x = noise(g, n); y = np.zeros(n)
    for hz in (500, 900, 1500, 2400): y += peak(x, hz * (0.85 + 0.12 * i), hz * 0.35) * np.exp(-((t - 0.45 - 0.06 * (hz / 2400)) / 0.17) ** 2) * (900 / hz) ** 0.4
    return y
def shove(g, i): x = np.zeros(int(0.25 * R)); put(x, thud(g, 0.17, 120, 62), 0, 1); put(x, burst(g, 0.12, 250, 1500), 0, 0.7); return x

def wood(g, d, base, k=1.0):
    x = np.zeros(int(d * R)); c = fit(burst(g, 0.012, 120, 4000), len(x))
    for j, hz in enumerate((1, 1.58, 2.24, 2.92, 4.1, 5.3)): x += peak(c, base * hz * g.uniform(0.97, 1.03), 14 + 12 * j) * 16 / (1 + 0.7 * j)
    return x * k
def bash(g, i):            # 주먹으로 문을: 쿵, 문틀이 덜컥
    x = np.zeros(int(0.8 * R)); put(x, thud(g, 0.3, 120, 44), 0, 1.0); put(x, wood(g, 0.45, g.uniform(78, 96)), 0, 0.8)
    for _ in range(4): put(x, wood(g, 0.1, g.uniform(420, 700)), g.uniform(0.03, 0.16), 0.14)
    return room(squash(x, 2.2), g, 0.7, 0.35, 60, 2400)
def splinter(g, i):        # 나무가 쪼개져 무너짐
    x = np.zeros(int(1.3 * R)); put(x, thud(g, 0.35, 110, 36), 0, 1)
    for _ in range(46): at = abs(g.normal(0, 0.28)); put(x, wood(g, 0.12, g.uniform(240, 1400)), at, g.uniform(0.1, 0.6) * np.exp(-at * 2)); put(x, burst(g, 0.02, 900, 8000), at, g.uniform(0.05, 0.4))
    return room(squash(x, 1.8), g, 0.8, 0.25)
def glass(g, i):
    x = np.zeros(int(1.5 * R)); put(x, burst(g, 0.05, 2000, 11000), 0, 1)
    for _ in range(70):
        at = g.exponential(0.22); hz = g.uniform(2200, 9000); d = g.uniform(0.03, 0.22); t = T(d)
        put(x, np.sin(TAU * hz * t) * np.exp(-t * 7 / d) + 0.5 * np.sin(TAU * hz * 1.51 * t) * np.exp(-t * 9 / d), at, g.uniform(0.05, 0.35) * np.exp(-at * 1.2))
    return room(x, g, 0.6, 0.2, 800, 9000)
def door(g, i):
    x = np.zeros(int(0.9 * R)); put(x, creak(g, i)[: int(0.5 * R)], 0, 0.55); put(x, wood(g, 0.3, 130), 0.5, 0.7); put(x, burst(g, 0.02, 1200, 6000), 0.5, 0.5); put(x, burst(g, 0.015, 1500, 7000), 0.55, 0.3); return room(x, g, 0.5, 0.2)
def carlatch(g, i):        # 차 문 손잡이: 딸깍, 고무가 떨어지는 소리
    x = np.zeros(int(0.42 * R)); put(x, burst(g, 0.006, 1800, 9000), 0, 0.7); put(x, peak(fit(burst(g, 0.003, 900, 5000), int(0.09 * R)), g.uniform(1500, 2100), 220) * 6, 0.004, 0.5)
    put(x, burst(g, 0.009, 900, 5200), 0.055, 0.8); put(x, thud(g, 0.08, 210, 120), 0.055, 0.45); put(x, burst(g, 0.2, 260, 1500), 0.08, 0.16); return x
def cardoor(g, i):         # 차 문이 닫힘: 묵직한 텅, 걸쇠
    x = np.zeros(int(0.6 * R)); put(x, thud(g, 0.2, 150, 62), 0, 1.1); put(x, burst(g, 0.035, 160, 1900), 0, 0.8); put(x, burst(g, 0.007, 1400, 7000), 0.012, 0.45)
    for hz, k in ((168, 0.5), (310, 0.3), (545, 0.16)): put(x, peak(fit(burst(g, 0.006, 90, 2500), int(0.3 * R)), hz * g.uniform(0.94, 1.06), 34) * 9, 0.002, k)
    return room(squash(x, 1.6), g, 0.35, 0.12, 70, 2600)
def carslide(g, i):        # 레일을 타고 미끄러지는 문
    n = int(0.55 * R); x = band(noise(g, n), 220, 2300) * env(n, (0, 0), (0.12, 0.8), (0.7, 1), (1, 0.1)) * np.clip(0.55 + 0.6 * drift(g, n, 40), 0.1, 1.5) * 0.45
    y = np.zeros(int(0.7 * R)); put(y, burst(g, 0.008, 1200, 7000), 0, 0.7); put(y, x, 0.03, 1.0); put(y, thud(g, 0.1, 170, 85), 0.52, 0.5); return y
def creak(g, i):           # 삐걱: 달라붙었다 미끄러지는 떨림
    d = g.uniform(0.7, 1.3); n = int(d * R); f = np.clip(env(n, (0, 26), (0.3, 70), (0.6, 48), (1, 90)) * (1 + 0.5 * drift(g, n, 6)), 12, 160); ph = np.cumsum(f) / R
    tick = np.diff(np.floor(ph), prepend=0) * g.uniform(0.5, 1, n); y = np.zeros(n)
    for hz, bw, k in ((410, 40, 1), (870, 55, 0.8), (1480, 90, 0.5), (2350, 140, 0.3)): y += peak(tick, hz * (0.85 + 0.1 * (i % 4)), bw) * 20 * k
    return y * env(n, (0, 0), (0.15, 0.8), (0.7, 1), (1, 0))
def page(g, i):
    n = int(0.42 * R); return band(noise(g, n), 1200, 8000) * env(n, (0, 0), (0.2, 0.5), (0.45, 0.2), (0.62, 1), (0.75, 0.3), (1, 0)) * np.clip(0.4 + drift(g, n, 120), 0, 2)
def hammer(g, i):
    x = np.zeros(int(0.5 * R))
    for at in (0, 0.19): put(x, wood(g, 0.16, 260), at, 0.8); put(x, burst(g, 0.02, 1500, 9000), at, 0.6); put(x, peak(fit(burst(g, 0.003, 2000, 9000), int(0.15 * R)), 3150, 60) * 6, at, 0.22)
    return x
def stomp(g, i):
    x = np.zeros(int(1.1 * R)); put(x, thud(g, 0.8, 70, 26, 5), 0, 1.3); put(x, burst(g, 0.3, 40, 420), 0, 1.1)
    for _ in range(16): put(x, burst(g, 0.02, 600, 4500), g.uniform(0.05, 0.6), g.uniform(0.03, 0.2))
    return room(squash(x, 2.4), g, 1.0, 0.3, 40, 900)


# ---------------------------------------------------------------- 총과 폭발

def shot(g, body, snap, tail, low, d):
    n = int(d * R); x = np.zeros(n); t = T(d)
    put(x, burst(g, 0.012, 1200, 11500, 3), 0, snap * 1.5); put(x, burst(g, body, 180, 6500, 6), 0.0005, 1.3); put(x, thud(g, body * 2.0, low * 3.0, low, 5), 0, 1.2)
    y = squash(x, 5)
    e = band(noise(g, n), 90, 2600) * np.exp(-t * 5.2 / d) + 1.1 * band(noise(g, n), 60, 800) * np.exp(-t * 3.6 / d)      # 건물 사이로 굴러가는 메아리
    for at in (0.09, 0.17, 0.31): put(e, burst(g, 0.09, 150, 2200), at * (0.8 + 0.4 * d / 2), 0.9 * np.exp(-at * 3))
    e[: int(0.02 * R)] *= np.linspace(0, 1, int(0.02 * R)); return y + tail * e * 0.55
def gunshot(g, i): return shot(g, 0.10, 1.0, 0.55, 62, 1.5)
def rifle(g, i): return shot(g, 0.13, 1.4, 0.75, 55, 2.1)
def shotgun(g, i): return shot(g, 0.22, 0.8, 0.8, 42, 2.1)
def quiet(g, i): x = np.zeros(int(0.3 * R)); put(x, burst(g, 0.09, 300, 3000), 0, 0.8); put(x, thud(g, 0.07, 200, 90), 0, 0.6); put(x, burst(g, 0.012, 2500, 9000), 0.045, 0.4); return x
def cannon(g, i): return shot(g, 0.4, 0.8, 1.2, 28, 3.2)
def boom(g, i):
    x = shot(g, 0.6, 0.6, 1.3, 24, 3.4)
    for _ in range(40): put(x, burst(g, 0.03, 400, 5000), g.uniform(0.25, 1.9), g.uniform(0.02, 0.14))
    return x
def far_shots(g, i):
    x = np.zeros(int(3 * R)); at = 0.05
    for _ in range((2, 5, 1)[i]): put(x, shot(g, 0.12, 0.6, 0.8, 60, 0.9), at, g.uniform(0.7, 1)); at += g.uniform(0.13, 0.5)
    return room(band(x, 60, 620), g, 2.6, 1.6, 60, 700)[: int(5 * R)]


# ---------------------------------------------------------------- 텅 빈 도시의 소리

def far_dog(g, i):
    x = np.zeros(int(3.6 * R))
    if i == 0: put(x, voice(g, 3.0, [(0, 330), (0.2, 560), (0.7, 520), (1, 300)], ["u", "o", "u"], [(0, 0), (0.25, 1), (0.75, 0.8), (1, 0)], 1.25, 0.12, 0.1, 0, 0, 1.4, 0.01), 0)
    else:
        for at in (0, 0.32, 0.9, 1.25): put(x, voice(g, 0.17, [(0, 330), (0.3, 520), (1, 240)], ["x", "o"], [(0, 1), (0.4, 0.8), (1, 0)], 1.3, 0.8, 0.4, 0.3, 0, 4), at)
    return room(band(x, 200, 1500), g, 2.8, 1.8, 150, 1300)[: int(5.4 * R)]
def far_metal(g, i):       # 어디선가 철판이 우는 소리
    n = int(3.6 * R); f = env(n, (0, 60 + 14 * i), (0.4, 88), (0.7, 66), (1, 40)) * (1 + 0.06 * drift(g, n, 5)); u = (np.cumsum(f) / R) % 1; s = (u * 2 - 1) + 0.6 * noise(g, n); y = np.zeros(n)
    for hz, bw in ((147, 5), (221, 6), (367, 7), (508, 9), (743, 12), (1130, 20)): y += peak(s, hz * (1 + 0.09 * i), bw) * 3
    return room(y * env(n, (0, 0), (0.3, 1), (0.6, 0.6), (0.8, 0.8), (1, 0)), g, 3.0, 1.6, 90, 1500)
def far_door(g, i):
    x = np.zeros(int(1.0 * R)); put(x, bash(g, i), 0, 1); return room(band(x, 50, 700), g, 2.2, 1.6, 60, 800)
def far_siren(g, i):       # 꺼져 가는 경보
    n = int(7 * R); t = np.arange(n) / R; f = 520 + 170 * np.sin(TAU * t / 3.4 - 1.2); f *= env(n, (0, 1), (0.6, 0.97), (1, 0.55)); x = np.sin(TAU * np.cumsum(f) / R); x = squash(x + 0.3 * np.sin(2 * TAU * np.cumsum(f) / R), 2)
    return room(band(x, 300, 1200) * env(n, (0, 0), (0.15, 1), (0.6, 0.7), (1, 0)), g, 3.0, 1.6, 200, 1100)
def rumble(g, i):          # 천둥
    n = int(6 * R); t = np.arange(n) / R; x = band(noise(g, n), 28, 420) * np.exp(-t * 0.75) * np.clip(0.5 + drift(g, n, 5), 0.1, 2) + (0.5 if i == 0 else 0.15) * band(noise(g, n), 300, 5000) * np.exp(-t * 7); return squash(x * env(n, (0, 0.6), (0.04, 1), (1, 0)), 3)

def seam(x, over, r):      # 이어 붙여도 티가 안 나게
    o = int(over * r); k = np.linspace(0, 1, o); k = k[:, None] if x.ndim > 1 else k
    y = x[:-o].copy(); y[:o] = y[:o] * np.sqrt(k) + x[-o:] * np.sqrt(1 - k); return y

def loop_wind(g):
    n = int(26 * R); x = noise(g, n); a = np.clip(0.55 + 0.6 * drift(g, n, 0.35), 0.08, 2); y = band(x, 40, 420) * 1.6 * a
    for hz in (310, 470): y += peak(x, hz, 60) * 0.55 * a ** 2 * np.clip(0.4 + drift(g, n, 0.6), 0, 2)
    return seam(y, 4, R)
def loop_howl(g):          # 건물 틈으로 우는 바람
    n = int(30 * R); x = noise(g, n); y = np.zeros(n); k = 900
    for base in (330, 495, 742):
        f = base * (1 + 0.16 * drift(g, n, 0.5)); a = np.clip(drift(g, n, 0.45) + 0.35, 0, 2) ** 1.6
        ph = np.cumsum(f) / R; m = band(noise(g, n), 0, 16) ; q = band(noise(g, n), 0, 16); y += (m * np.sin(TAU * ph) + q * np.cos(TAU * ph)) * a * 9 * (330 / base) ** 0.6
    return seam(y + band(x, 60, 300) * 0.12, 4, R)
def loop_rain(g):
    n = int(16 * R); y = band(noise(g, n), 900, 9500) * 0.34 + band(noise(g, n), 200, 900) * 0.16
    for _ in range(1500): put(y, burst(g, g.uniform(0.003, 0.012), g.uniform(800, 2500), 9000), g.uniform(0, 15.9), g.uniform(0.05, 0.4))
    return seam(y, 2, R)
def loop_roof(g):
    n = int(16 * R); y = band(noise(g, n), 90, 800) * 0.32
    for _ in range(1100): put(y, thud(g, 0.05, g.uniform(180, 420), g.uniform(90, 160)), g.uniform(0, 15.9), g.uniform(0.04, 0.4)); 
    return seam(y, 2, R)
def loop_bugs(g):
    n = int(20 * R); t = np.arange(n) / R; y = np.zeros(n)
    for hz, r, per, k in ((4150, 27.5, 1.3, 0.5), (3620, 21, 2.1, 0.34), (4700, 33, 0.9, 0.2), (2950, 14, 3.3, 0.16)): y += np.sin(TAU * hz * t) * np.clip(np.sin(TAU * r * t), 0, 1) ** 2 * np.clip(np.sin(TAU * t / per + g.uniform(0, 6)) * 2, 0, 1) * k * (0.7 + 0.3 * drift(g, n, 1))
    return seam(y, 2, R)
def loop_crowd(g):         # 멀리 있는 무리: 진짜 신음 여럿이 뭉개진 것
    n = int(28 * R); y = np.zeros(n)
    for j in range(46): put(y, band(groan(g, j), 80, 1000), g.uniform(0, 25), g.uniform(0.25, 1))
    ir = 2.0; t = T(ir); w = fftconvolve(y, band(noise(g, len(t)), 90, 900) * np.exp(-3 * t))[:n]; return seam(norm(w) + 0.25 * norm(y), 3, R)
def loop_flies(g):
    n = int(14 * R); y = np.zeros(n)
    for _ in range(7):
        a = np.clip(drift(g, n, 1.6) + 0.1, 0, 2) ** 1.5; f = g.uniform(165, 235) * (1 + 0.09 * a + 0.05 * drift(g, n, 5)); u = (np.cumsum(f) / R) % 1
        y += band(np.where(u < 0.4, 1.0, -0.6) + 0.15 * noise(g, n), 250, 4200) * a
    return seam(y, 2, R)
def loop_room(g):          # 빈집: 낮은 울림과 가끔 삐걱
    n = int(34 * R); t = np.arange(n) / R; y = band(noise(g, n), 35, 170) * 0.5 * (0.7 + 0.3 * drift(g, n, 0.4)) + 0.05 * np.sin(TAU * 60 * t) + 0.02 * np.sin(TAU * 120.4 * t)
    for _ in range(5): put(y, room(creak(g, int(g.integers(9))), g, 1.2, 0.8, 100, 1800), g.uniform(1, 29), g.uniform(0.03, 0.08))
    return seam(y, 3, R)
def loop_heart(g):
    y = np.zeros(int(0.96 * R)); 
    for at, k in ((0.02, 1.0), (0.30, 0.7)): put(y, thud(g, 0.2, 78, 40, 4.5), at, k); put(y, burst(g, 0.05, 60, 260), at, 0.5 * k)
    return y

def loop_organ(g):         # 놀이공원의 낡은 오르간: 조율이 조금씩 틀어진 왈츠 서른두 마디
    beat = 0.37; n = int(96 * beat * R); y = np.zeros(n + 3 * R); name = {k: i for i, k in enumerate("C C# D D# E F F# G G# A A# B".split())}
    def f(s): return 440.0 * 2 ** ((name[s[:-1]] - 9) / 12 + int(s[-1]) - 4)
    a = "E5 1 G5 1 E5 1 C5 2 D5 1 E5 1 F5 1 E5 1 D5 3 F5 1 A5 1 F5 1 D5 2 E5 1 F5 1 E5 1 D5 1 G5 3"
    b = "E5 1 G5 1 E5 1 C6 2 B5 1 A5 1 G5 1 F5 1 A5 3 G5 1 F5 1 E5 1 D5 2 G5 1 C5 3 C5 2 - 1"
    c = "A5 1 B5 1 C6 1 B5 2 A5 1 E5 1 A5 1 G#5 1 A5 3 F5 1 G5 1 A5 1 G5 2 E5 1 D5 1 F5 1 E5 1 D5 3"
    tones = {"C": "C3 E4 G4", "G": "G2 D4 G4", "Dm": "D3 F4 A4", "F": "F2 F4 A4", "Am": "A2 E4 A4", "E": "E3 E4 G#4"}; bars = "C C C G Dm Dm G G C C F F C G C C Am Am E Am F C Dm G C C F F C G C C".split()
    off = {k: 2 ** (g.normal(0, 9) / 1200) for k in [n1 + str(o) for n1 in name for o in range(2, 8)]}      # 관마다 틀어진 정도
    def pipe(s, d, soft):
        m = int((d + 0.09) * R); t = np.arange(m) / R; h = f(s) * off[s]; ph = TAU * h * (t + 0.0011 * np.sin(TAU * 5.3 * t) / 5.3); v = sum(k * np.sin(i * ph) for i, k in ((1, 1.0), (2, 0.42), (3, 0.3), (4, 0.16), (6, 0.07)))
        v += 0.5 * band(noise(g, m), h * 0.9, min(h * 3, R * 0.45)) * np.exp(-t * 38) + 0.035 * band(noise(g, m), 900, 5200)
        return v * np.clip(t / 0.022, 0, 1) * np.clip((d + 0.09 - t) / 0.085, 0, 1) * soft
    at = 0.0
    for s, d in zip(*[iter((a + " " + b + " " + c + " " + b).split())] * 2):
        d = int(d)
        if s != "-":
            put(y, pipe(s, d * beat * 0.93, 0.5), at * beat, 1.0); t = np.arange(int(1.1 * R)) / R; k = f(s) * 2 * off[s]
            put(y, (np.sin(TAU * k * t) + 0.4 * np.sin(TAU * 2.76 * k * t) * np.exp(-t * 9)) * np.exp(-t * 4.6), at * beat, 0.16)
        at += d
    for i, ch in enumerate(bars):
        low, *up = tones[ch].split(); put(y, pipe(low, beat * 0.8, 0.5), i * 3 * beat, 1.0); put(y, thud(g, 0.16, 92, 58, 5), i * 3 * beat, 0.35)
        for k in (1, 2):
            for s in up: put(y, pipe(s, beat * 0.42, 0.17), (i * 3 + k) * beat, 1.0)
            put(y, burst(g, 0.05, 3000, 9000), (i * 3 + k) * beat, 0.05)
    y = room(y, g, 1.1, 0.35, 200, 4200)[:n + 3 * R]; out = y[:n].copy(); out[:len(y) - n] += y[n:]
    w = np.arange(n) / R; T0 = n / R; turn = w + 0.0016 * np.sin(TAU * round(0.55 * T0) / T0 * w) + 0.00035 * np.sin(TAU * round(4.1 * T0) / T0 * w)      # 회전이 고르지 않은 태엽
    return np.interp((turn * R) % n, np.arange(n), out)


# ---------------------------------------------------------------- 짧은 음악 (밤이 올 때, 죽었을 때). 배경음악은 music.py가 구워요

L = 64.0         # 초. 모든 겹이 같아요 (한 박 = 0.5초)
NOTE = {n: i for i, n in enumerate(("C", "C#", "D", "D#", "E", "F", "F#", "G", "G#", "A", "A#", "B"))}
def hz(name): return 440.0 * 2 ** ((NOTE[name[:-1]] - 9) / 12 + int(name[-1]) - 4)

class Tape:
    """끝이 처음으로 이어지는 두 귀 테이프"""
    def __init__(s, secs=L): s.n = int(secs * M); s.dry = np.zeros((s.n, 2)); s.send = np.zeros((s.n, 2))
    def add(s, x, at, pan=0.0, gain=1.0, send=0.3):
        i = (int(at * M) + np.arange(len(x))) % s.n
        for ch, k in ((0, np.cos((pan + 1) * np.pi / 4)), (1, np.sin((pan + 1) * np.pi / 4))):
            np.add.at(s.dry[:, ch], i, x * gain * k); np.add.at(s.send[:, ch], i, x * gain * k * send)
    def out(s, g, secs=4.5, lo=120, hi=3800):
        n = int(secs * M); t = np.arange(n) / M; y = s.dry.copy()
        for ch in (0, 1):
            ir = np.zeros(s.n); ir[: min(n, s.n)] = ((band(noise(g, n), lo, hi, M) + band(noise(g, n), lo, hi * 0.3, M)) * np.exp(-5.5 * t / secs) * np.clip(t / 0.03, 0, 1))[: s.n]
            ir /= np.sqrt(np.sum(ir ** 2)); y[:, ch] += np.fft.irfft(np.fft.rfft(s.send[:, ch]) * np.fft.rfft(ir), s.n) * 0.9
        return y

def bow(g, f, d, dark=1400, bite=0.0, trem=0.0, slide=0.0, voices=3):
    """활로 긋는 줄 여럿"""
    n = int(d * M); t = np.arange(n) / M; y = np.zeros(n)
    for _ in range(voices):
        v = f * 2 ** ((g.normal(0, 7) + 9 * drift(g, n, 3, M) * 0.5) / 1200 + slide * np.linspace(0, 1, n) / 12); u = (np.cumsum(v) / M + g.uniform()) % 1
        y += (u * 2 - 1) * (1 + 0.12 * drift(g, n, 14, M))
    y = y / voices + bite * 0.25 * band(noise(g, n), 1500, 6000, M)
    y = band(y, f * 0.7, dark, M); z = np.zeros(n)
    for h, bw in ((280, 90), (460, 110), (1150, 260), (2700, 600)): z += peak(y, h, bw, M)
    y = 0.6 * y + 0.7 * z
    if trem: y *= 0.45 + 0.55 * np.abs(np.sin(np.pi * trem * t + 0.4 * drift(g, n, 6, M)))
    return y

def swell(n, a=0.35, b=0.45): return env(n, (0, 0), (a, 1), (1 - b, 0.9), (1, 0))

def piano(g, f, d=5.0, soft=0.6, off=0.0):
    n = int(d * M); t = np.arange(n) / M; y = np.zeros(n); f = f * 2 ** (off / 1200)
    for k in range(1, 11):
        h = f * k * np.sqrt(1 + 0.0004 * k * k)
        if h > M * 0.45: break
        a = np.exp(-k * soft) * np.exp(-t * (0.55 + 0.33 * k) * (f / 260) ** 0.35)
        y += a * (np.sin(TAU * h * t) + 0.7 * np.sin(TAU * h * 1.0012 * t + k))
    y += 0.05 * band(noise(g, n), 200, 1800, M) * np.exp(-t * 60); return y * np.clip(t / 0.004, 0, 1)

def drum(g, f, d=0.9, hard=0.4):
    n = int(d * M); t = np.arange(n) / M; p = np.cumsum(f * (1 + 1.3 * np.exp(-t * 34))) / M
    return squash((np.sin(TAU * p) + 0.4 * np.sin(TAU * p * 1.59) * np.exp(-t * 12)) * np.exp(-t * 5.5 / d) + hard * band(noise(g, n), 150, 2600, M) * np.exp(-t * 46), 1.8)

def dusk(g, i):            # 밤이 몰려올 때: 낮은 나팔과 무리의 목소리
    s = Tape(11.0); n = int(7 * M)
    for f, p in ((hz("D2"), -0.4), (hz("D2") * 1.006, 0.4), (hz("G#2"), 0.0), (hz("D1"), 0)): s.add(bow(g, f, 7, 900, 0.3, 0, -1.2, 4) * swell(n, 0.25, 0.5), 0, p, 0.8, 0.5)
    for j in range(9): x = groan(g, j); s.add(np.interp(np.arange(int(len(x) * M / R)) * R / M, np.arange(len(x)), x), 0.8 + j * 0.45, g.uniform(-0.9, 0.9), 0.16, 1.2)
    for at in (0.0, 2.6): s.add(drum(g, 36, 2.2, 0.3), at, 0, 1.1, 0.5)
    return s.out(g, 3.5)

def death(g, i):
    s = Tape(12.0)
    for at, nm in ((0.2, "D4"), (1.6, "C#4"), (3.2, "A3"), (5.2, "D3")): s.add(piano(g, hz(nm), 6, 0.8, -15), at, 0, 0.5, 1.1)
    for f, p in ((hz("D2"), -0.4), (hz("A2") * 0.996, 0.4), (hz("D#3"), 0)): s.add(bow(g, f, 9, 700) * swell(int(9 * M), 0.3, 0.5), 0, p, 0.4, 0.8)
    s.add(drum(g, 34, 2.5, 0.2), 0, 0, 1.0, 0.5); return s.out(g, 4)


# ---------------------------------------------------------------- 무엇을 몇 개나. 크기는 제일 큰 값 기준

ONE = {  # 이름: (만드는 함수, 몇 가지, 크기)
    "groan": (groan, 9, 0.55), "wheeze": (wheeze, 2, 0.45), "gurgle": (gurgle, 3, 0.8), "alert": (snarl, 4, 0.8), "lunge": (lunge, 4, 0.8), "zdie": (zdie, 4, 0.65), "cry": (cry, 3, 0.7), "click": (clicker, 3, 0.6),
    "roar": (roar, 2, 0.95), "stomp": (stomp, 3, 0.95), "far": (far, 5, 0.6), "far_scream": (far_scream, 2, 0.55), "far_shots": (far_shots, 3, 0.6), "far_dog": (far_dog, 2, 0.5), "far_metal": (far_metal, 3, 0.5),
    "far_door": (far_door, 2, 0.6), "far_siren": (far_siren, 1, 0.45), "thunder": (rumble, 2, 0.95), "hurt": (person, 3, 0.6), "shout": (shout, 2, 0.6), "chatter": (chatter, 8, 0.45), "squelch": (squelch, 2, 0.4), "cough": (cough, 2, 0.5), "sneeze": (sneeze, 2, 0.55), "pant": (pant, 3, 0.4),
    "step": (step_road, 5, 0.4), "step_grass": (step_grass, 4, 0.32), "step_wood": (step_wood, 4, 0.42), "step_snow": (step_snow, 3, 0.36), "drag": (drag, 5, 0.42),
    "hit": (hit, 5, 0.8), "gore": (gore, 3, 0.8), "bite": (bite, 2, 0.65), "swing": (swing, 3, 0.32), "shove": (shove, 2, 0.6), "bash": (bash, 4, 0.85), "break": (splinter, 2, 0.85), "glass": (glass, 3, 0.6), "door": (door, 3, 0.45),
    "carlatch": (carlatch, 3, 0.4), "cardoor": (cardoor, 3, 0.6), "carslide": (carslide, 2, 0.4),
    "creak": (creak, 5, 0.35), "page": (page, 2, 0.25), "hammer": (hammer, 2, 0.5), "gunshot": (gunshot, 3, 0.9), "rifle": (rifle, 3, 0.95), "shotgun": (shotgun, 2, 0.97), "quiet": (quiet, 2, 0.4), "cannon": (cannon, 1, 0.98), "boom": (boom, 2, 0.98)}
LOOP = {"wind": (loop_wind, 0.7), "howl": (loop_howl, 0.6), "rain": (loop_rain, 0.6), "roof": (loop_roof, 0.6), "bugs": (loop_bugs, 0.5), "crowd": (loop_crowd, 0.7), "flies": (loop_flies, 0.5), "room": (loop_room, 0.5), "heart": (loop_heart, 0.9), "organ": (loop_organ, 0.7)}
CUE = {"night": (dusk, 1, 0.9), "death": (death, 1, 0.8)}

def make(job):
    import soundfile as sf
    out, name, i, kind = job; g = np.random.default_rng(zlib.crc32(("%s/%d" % (name, i)).encode())); r = R
    if kind == "one": f, _, top = ONE[name]; x = ends(f(g, i))
    elif kind == "loop": f, top = LOOP[name]; x = f(g)
    else: f, _, top = CUE[name]; x = f(g, i); k = np.clip((len(x) / M - np.arange(len(x)) / M) / 1.2, 0, 1); x = x * k[:, None]; r = M
    x = x - np.mean(x, axis=0)
    if kind in ("one", "cue"):         # 끝의 아주 작은 부분은 잘라요
        a = np.max(np.abs(x), axis=1) if x.ndim > 1 else np.abs(x); z = np.nonzero(a > 0.0025 * a.max())[0][-1] + 1; x = x[:z].copy(); m = min(len(x) // 4, int(0.03 * r)); w = np.linspace(1, 0, m); x[-m:] *= w[:, None] if x.ndim > 1 else w
    x = norm(x, top); file = name if kind == "loop" else "%s_%d" % (name, i)
    with sf.SoundFile(os.path.join(out, file + ".ogg"), "w", r, x.ndim, format="OGG", subtype="VORBIS") as f:
        for a in range(0, len(x), 4096): f.write(x[a:a + 4096].astype(np.float32))      # 한꺼번에 쓰면 긴 것에서 죽어요
    return file, len(x) / r, float(np.sqrt(np.mean(x ** 2)))

def main():
    out = sys.argv[1] if len(sys.argv) > 1 else os.path.join(os.path.dirname(__file__), "../../assets/sound"); only = sys.argv[2:]; os.makedirs(out, exist_ok=True)
    jobs = [(out, n, 0, "loop") for n in LOOP] + [(out, n, i, "cue") for n in CUE for i in range(CUE[n][1])] + [(out, n, i, "one") for n in ONE for i in range(ONE[n][1])]
    if only: jobs = [j for j in jobs if any(j[1].startswith(o) for o in only)]
    with Pool(max(2, (os.cpu_count() or 4) * 3 // 4)) as p:
        for file, d, rms in p.imap_unordered(make, jobs): print("%-14s %5.1fs  rms %.3f" % (file, d, rms))
    json.dump({"one": {n: ONE[n][1] for n in ONE} | {n: CUE[n][1] for n in CUE}, "loop": list(LOOP)}, open(os.path.join(out, "sounds.json"), "w"), indent=1)

if __name__ == "__main__": main()
