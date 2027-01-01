"""지하 연구소의 소리(strain.gd, proto.gd). 연장통은 bake.py의 것을 써요.
    python tools/sound/lab.py [만들 폴더]
이름마다 몇 개씩 있는지는 sounds_lab.json에 따로 적어서, bake.py를 다시 돌려도 안 지워져요."""
import json, os, sys, zlib
from multiprocessing import Pool
import numpy as np
from bake import R, TAU, T, band, burst, ends, env, growl, noise, norm, peak, put, room, squash, thud, voice, drift


def screech(g, i):         # 우는 놈: 숨을 들이켜고, 귀청이 떨어지게
    hz = (520, 610)[i]
    a = voice(g, 0.35, [(0, hz * 0.5), (1, hz * 0.8)], ["x", "i"], [(0, 0), (0.8, 0.4), (1, 0.1)], 1.2, 0.8, 1.0, 0.2, 0, 1.6)
    b = voice(g, 1.7, [(0, hz), (0.08, hz * 2.0), (0.6, hz * 1.85), (1, hz * 1.1)], ["a", "e", "i", "a"], [(0, 0.3), (0.06, 1), (0.75, 0.9), (1, 0)], 1.32, 0.95, 0.3, 0.7, 0.1, 6, 0.05, 6500)
    c = voice(g, 1.7, [(0, hz * 0.51), (0.1, hz * 1.03), (1, hz * 0.55)], ["a", "a"], [(0, 0.2), (0.1, 1), (1, 0)], 0.95, 1, 0.3, 0.8, 0.2, 5, 0, 4000)
    return room(np.concatenate([a, b + 0.45 * c]), g, 1.6, 0.5, 200, 5200)

def spit(g, i):            # 목을 끌어모았다가 뱉어요
    x = np.zeros(int(0.8 * R))
    put(x, voice(g, 0.32, [(0, 70), (1, 118)], ["u", "x"], [(0, 0.2), (0.8, 1), (1, 0)], 0.85, 1, 0.5, 0.9, 1.0, 3), 0, 0.7)
    put(x, burst(g, 0.18, 500, 3200, 6), 0.33, 1.0); put(x, thud(g, 0.14, 190, 80), 0.33, 0.6)
    return x

def sizzle(g, i):          # 바닥이 녹는 소리
    n = int(1.4 * R); x = band(noise(g, n), 2200, 9000) * (0.4 + 0.6 * np.clip(drift(g, n, 30), 0, 1)) * env(n, (0, 0.3), (0.08, 1), (0.5, 0.55), (1, 0))
    for _ in range(26): put(x, burst(g, 0.02, 700, 4000, 7), g.uniform(0, 1.2), g.uniform(0.2, 0.7))
    return x

def pounce(g, i):          # 짐승처럼 크르릉대며 뛰어요
    hz = g.uniform(70, 86)
    a = growl(g, 0.85, [(0, hz), (0.25, hz * 1.24), (1, hz * 0.9)], ["x", "a", "a", "m"], [(0, 0.35), (0.2, 1), (0.6, 0.75), (1, 0)], 0.76, ((0, 32), (1, 20)), 0.8, 0.5, 0.4, 5.5, 3000)
    return room(a, g, 0.5, 0.2)

def zap(g, i):             # 방전 소총
    n = int(0.55 * R); t = np.arange(n) / R; x = np.zeros(n)
    f = 92 + 30 * drift(g, n, 60); saw = np.sign(np.sin(TAU * np.cumsum(f) / R)) * 0.6
    x += band(saw * (0.5 + 0.5 * np.abs(drift(g, n, 90))) + noise(g, n) * 0.7, 300, 8500) * np.exp(-t * 7)
    for _ in range(14): put(x, burst(g, 0.012, 1800, 9000, 5), abs(g.normal(0, 0.12)), g.uniform(0.4, 1))
    put(x, thud(g, 0.2, 140, 45), 0, 0.8)
    return room(x, g, 0.6, 0.2)

def coil(g, i):            # 코일 저격포: 우웅 차올랐다가 공기가 찢어져요
    n = int(1.6 * R); x = np.zeros(n); m = int(0.22 * R)
    f = np.linspace(180, 1500, m) ** 1.0; put(x, np.sin(TAU * np.cumsum(f) / R) * np.linspace(0, 1, m) ** 2, 0, 0.35)
    put(x, burst(g, 0.05, 600, 11000, 3), 0.22, 1.6); put(x, thud(g, 0.7, 120, 26, 3), 0.22, 1.6); put(x, burst(g, 0.9, 90, 1400, 4), 0.23, 0.9)
    return room(squash(x, 1.8), g, 1.8, 0.45, 60, 5000)

def frost(g, i):           # 냉각 분사기
    n = int(0.42 * R); x = band(noise(g, n), 1400, 10000) * env(n, (0, 0), (0.06, 1), (0.6, 0.8), (1, 0)) + 0.3 * band(noise(g, n), 200, 700) * env(n, (0, 0), (0.1, 1), (1, 0))
    return x

def needle(g, i):          # 신경침: 압축 공기가 짧게
    x = np.zeros(int(0.3 * R)); put(x, burst(g, 0.05, 900, 7000, 5), 0, 0.8); put(x, thud(g, 0.05, 420, 180), 0, 0.5); put(x, peak(burst(g, 0.12, 1500, 6000, 6), 3100, 300) * 2, 0.02, 0.5); return x

def seeker(g, i):          # 추적 소총: 낮게 끊어지는 소리와 전자음 한 톨
    x = np.zeros(int(0.35 * R)); put(x, burst(g, 0.09, 260, 4200, 6), 0, 1.0); put(x, thud(g, 0.11, 170, 70), 0, 0.9)
    m = int(0.05 * R); put(x, np.sin(TAU * (1900 + 300 * i) * np.arange(m) / R) * np.hanning(m), 0.05, 0.18); return x


ONE = {"screech": (screech, 2, 0.95), "spit": (spit, 2, 0.6), "sizzle": (sizzle, 2, 0.4), "pounce": (pounce, 2, 0.8), "zap": (zap, 3, 0.8), "coil": (coil, 1, 0.98),
       "frost": (frost, 3, 0.45), "needle": (needle, 2, 0.45), "seeker": (seeker, 2, 0.6)}


def make(job):
    import soundfile as sf
    out, name, i = job; g = np.random.default_rng(zlib.crc32(("%s/%d" % (name, i)).encode())); f, _, top = ONE[name]
    x = ends(f(g, i)); x = norm(x - np.mean(x), top).astype(np.float32); file = "%s_%d" % (name, i)
    with sf.SoundFile(os.path.join(out, file + ".ogg"), "w", R, 1, format="OGG", subtype="VORBIS") as f:
        for a in range(0, len(x), 4096): f.write(x[a:a + 4096])
    return file, len(x) / R


if __name__ == "__main__":
    out = sys.argv[1] if len(sys.argv) > 1 else os.path.join(os.path.dirname(__file__), "../../assets/sound")
    with Pool(6) as p:
        for file, d in p.imap_unordered(make, [(out, n, i) for n in ONE for i in range(ONE[n][1])]): print("%-12s %4.1fs" % (file, d))
    json.dump({"one": {n: ONE[n][1] for n in ONE}}, open(os.path.join(out, "sounds_lab.json"), "w"), indent=1)
