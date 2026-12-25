"""배경음악 굽기: 악보(이 파일)를 진짜 악기 소리로 연주해 assets/sound에 score_*.ogg로 넣어요.
    pip install soundfile
    python tools/sound/music.py [만들 폴더] [악기 폴더]
악기 소리는 VSCO 2 Community Edition (Versilian Studios, CC0 1.0). 저장소에 넣지 않고 쓸 것만 내려받아요.
쫓길 때의 두 곡(a, b)은 길이가 같은 세 겹이에요: _1 주제(피아노와 긴 현), _2 달리는 현, _3 북과 금관.
낮의 피아노는 a의 주제를, 밤의 음악은 b의 주제를 느리게 쳐요. 그래서 쫓길 때 들어 본 선율이 거세져요."""
import os, sys, tempfile, urllib.parse, urllib.request, zlib
from concurrent.futures import ThreadPoolExecutor
from multiprocessing import Pool
import numpy as np
from scipy.ndimage import map_coordinates
from scipy.signal import butter, sosfilt, sosfiltfilt

SR = 44100
FROM = "https://raw.githubusercontent.com/sgossner/VSCO-2-CE/440300901dfe9275fd84e0b7763af1f8443ae62e/"
NOTE = {n: i for i, n in enumerate("C C# D D# E F F# G G# A A# B".split())}
def midi(name): return NOTE[name[:-1]] + 12 * (int(name[-1]) + 1)

# 이름: (파일, 음, 겹소리 번호, 옥타브 바로잡기). 이 악기집의 현과 금관은 이름이 실제보다 한 옥타브 낮아요
CELLO, VIOLA, VIOLIN = "C1 E1 G1 B1 D2 F2 A2 C3 E3 G3 B3 D4 F4", "C2 E2 G2 B2 D3 F3 A3 C4 E4 G4 B4", "G2 B2 D3 F#3 A3 C4 E4 G4 B4"
INST = {
    "piano_soft": ("Keys/Upright Nr1/UR1_%s_pp_RR%s.wav", "C2 G2 C3 G3 C4 G4 C5 G5 C6 G6", "1", 0),
    "piano": ("Keys/Upright Nr1/UR1_%s_mf_RR%s.wav", "C2 G2 C3 G3 C4 G4 C5 G5 C6 G6", "12", 0),
    "piano_loud": ("Keys/Upright Nr1/UR1_%s_f_RR%s.wav", "C1 C2 G2 C3 G3 C4 G4 C5 G5 C6 G6", "12", 0),
    "cello": ("Strings/Cello Section/susvib/susvib_%s_v1_%s.wav", CELLO, "1", 12), "cello_loud": ("Strings/Cello Section/susvib/susvib_%s_v3_%s.wav", CELLO, "1", 12),
    "cello_short": ("Strings/Cello Section/spic/spic_%s_v2_RR%s.wav", CELLO, "12", 12),
    "viola": ("Strings/Viola Section/susvib/ViolaEns_susvib_%s_v1_%s.wav", VIOLA, "1", 12), "viola_short": ("Strings/Viola Section/spic/Violas_spic_%s_v2_rr%s.wav", VIOLA, "12", 12),
    "violin": ("Strings/Violin Section/susVib/VlnEns_susVib_%s_v%s.wav", VIOLIN, "1", 12), "violin_loud": ("Strings/Violin Section/susVib/VlnEns_susVib_%s_v%s.wav", VIOLIN, "2", 12),
    "violin_short": ("Strings/Violin Section/Spic/VlnEns_Spic_%s_v2_rr%s.wav", VIOLIN, "12", 12), "violin_trem": ("Strings/Violin Section/Trem/VlnEns_Trem_%s_v%s.wav", "G2 B2 D3 A3 C4 E4 G4 B4", "1", 12),
    "bass": ("Strings/Solo Contrabass/SusVib/BKCtbss_SusVib_%s_v1_rr%s.wav", "F#0 G0 A#0 C1 D1 E1 F#1 G#1 A1 C#2 E2", "1", 12), "bass_short": ("Strings/Solo Contrabass/Spic/BKCtbss_Spic_%s_v3_rr%s.wav", "E0 F#0 G0 A#0 C1 D1 E1", "12", 12),
    "horn": ("Brass/F Horn/sus/MOHorn_sus_%s_v3_%s.wav", "C1 D#1 G1 A#1 D2 F2 A2 C3", "1", 12), "trombone": ("Brass/Tenor Trombone/sus/tenortbn_sus_%s_v3_%s.wav", "D#1 F1 A#1 D2 F2 C3 D#3 F3", "1", 12),
    "timpani": ("Percussion/Timpani/Timpani%s_Hit_v4_rr%s_Sum.wav", "2 3 4 5", "12", 0)}
DRUM = {
    "big": ["VSCO 1 Percussion/drums/bass/bdrum_%s.wav" % s for s in ("ff_1", "fff_1", "fff_2")], "low": ["VSCO 1 Percussion/drums/bass/bdrum_%s.wav" % s for s in ("mp_1", "mp_2", "f_1", "f_2")],
    "tom": ["VSCO 1 Percussion/drums/tenor/tenor_lower/tenor_%s.wav" % s for s in ("ff_1", "ff_2", "ff_3", "fff_1", "fff_3")], "tap": ["VSCO 1 Percussion/drums/tenor/tenor_lower/tenor_%s.wav" % s for s in ("mf_1", "mf_3", "mf_4", "f_2")],
    "slam": ["VSCO 1 Percussion/drums/other/ethnic/giant/mallet/EthnicLargeMallet_hit_%s.wav" % s for s in ("ff_1", "ff_2", "f_1")],
    "cymbal": ["VSCO 1 Percussion/varMetal/Cymbals/susp/susp_hit_softmall_ff.wav"], "rise": ["VSCO 1 Percussion/varMetal/Cymbals/susp/susp_hit_softmall_roll2_cresc.wav"]}
SHORT = {"cello_short", "viola_short", "violin_short", "bass_short", "timpani"}
BOX = ""         # 악기 폴더

def files():
    out = [f % (n, r) for f, notes, rr, _ in INST.values() for n in notes.split() for r in rr]
    return out + [f for fs in DRUM.values() for f in fs]

def fetch(path):
    to = os.path.join(BOX, path)
    if os.path.exists(to): return
    os.makedirs(os.path.dirname(to), exist_ok=True)
    with urllib.request.urlopen(FROM + urllib.parse.quote(path), timeout=60) as r: data = r.read()
    with open(to + ".part", "wb") as f: f.write(data)
    os.replace(to + ".part", to)


# ---------------------------------------------------------------- 연주자

_raw = {}
def raw(path, near):
    """파일 하나: 앞의 빈 곳을 자르고 크기를 고르게 해요 (near초 동안의 가장 센 크기 기준)"""
    if path not in _raw:
        import soundfile as sf
        x, r = sf.read(os.path.join(BOX, path)); assert r == SR and x.ndim == 2, path
        x = sosfilt(butter(2, 28, "high", fs=SR, output="sos"), x, axis=0); a = np.abs(x).max(axis=1)
        x = x[max(0, int(np.argmax(a > 0.04 * a.max())) - 60):]; n = int(near * SR); e = np.cumsum(np.concatenate([[0], np.mean(x ** 2, axis=1)]))
        _raw[path] = x * (0.1 / np.sqrt(np.max(e[n:] - e[:-n]) / n))
    return _raw[path]

_tuned = {}
def tuned(inst, note, turn):
    """가장 가까운 음을 당기거나 늦춰서 맞춰요"""
    f, notes, rr, up = INST[inst]; r = rr[turn % len(rr)]
    if inst == "timpani": z, off = min(((k, note - m) for k, m in (("2", 46.6), ("3", 49.5), ("4", 52.5), ("5", 54.6))), key=lambda q: abs(q[1]))      # 재 본 음높이
    else: z = min(notes.split(), key=lambda n: abs(midi(n) + up - note)); off = note - midi(z) - up
    key = (inst, z, off, r)
    if key not in _tuned:
        x = raw(f % (z, r), 0.1 if inst in SHORT else 0.4)
        if off:
            at = np.arange(0, len(x) - 2, 2 ** (off / 12)); x = np.stack([map_coordinates(x[:, c], [at], order=3) for c in (0, 1)], 1)
        _tuned[key] = x
    return _tuned[key]

class Hall:
    """한 겹의 녹음. ring이면 끝이 처음으로 이어져요"""
    def __init__(s, name, secs, ring=True):
        s.g = np.random.default_rng(zlib.crc32(name.encode())); s.n = int(round(secs * SR)); s.ring = ring; s.arc = lambda at: 1.0; s.dry = np.zeros((s.n, 2)); s.send = np.zeros((s.n, 2)); s.turn = {}
    def lay(s, x, at, gain, pan, send):
        x = x * gain * np.array([np.cos((pan + 1) * np.pi / 4), np.sin((pan + 1) * np.pi / 4)]) * np.sqrt(2); i = int(round(at * SR))
        if s.ring: i %= s.n
        elif i < 0: x = x[-i:]; i = 0
        while len(x) and i < s.n:
            k = min(len(x), s.n - i); s.dry[i:i + k] += x[:k]; s.send[i:i + k] += x[:k] * send; x = x[k:]; i = 0
            if not s.ring: break
    def play(s, inst, note, at, dur, vel=1.0, pan=0.0, send=0.3):
        """음 하나. 긴 음이 녹음보다 길면 활을 바꿔 이어 가요"""
        note = midi(note) if isinstance(note, str) else note; k = s.turn[inst] = s.turn.get(inst, 0) + 1; x = tuned(inst, note, k); vel *= s.arc(at) * (1 + s.g.normal(0, 0.05)); at += s.g.normal(0, 0.006)
        if inst in SHORT: s.lay(x, at, vel, pan, send); return
        keys = inst.startswith("piano"); rel = 0.35 if keys else 0.4; a = 0.002 if keys else 0.07; most = len(x) / SR - 1.2
        if not keys: at -= 0.05                      # 활은 조금 먼저 움직여야 박에 맞아요
        while dur > 0:
            d = min(dur, most) if keys or dur > most else dur
            if not keys and dur > most: d = min(most, dur - 1.5)
            n = min(len(x), int((d + rel) * SR)); t = np.arange(n) / SR; e = np.clip(t / a, 0, 1) * np.clip((d + rel - t) / rel, 0, 1) ** (2 if keys else 1)
            s.lay(x[:n] * e[:, None], at, vel, pan, send)
            if keys: break
            at += d; dur -= d; a = rel
    def hit(s, kind, at, vel=1.0, pan=0.0, send=0.25, cut=0.0):
        fs = DRUM[kind]; k = s.turn[kind] = s.turn.get(kind, int(s.g.integers(9))) + 1; x = raw(fs[k % len(fs)], 0.1)
        if cut: x = x[:int(cut * SR)] * np.linspace(1, 0, min(len(x), int(cut * SR)))[:, None] ** 0.5
        s.lay(x, at + s.g.normal(0, 0.004), vel * s.arc(at) * (1 + s.g.normal(0, 0.06)), pan, send)
    def out(s, secs, wet=1.0, dark=5200):
        """홀의 울림을 더해요"""
        n = int(secs * SR); t = np.arange(n) / SR; m = s.n if s.ring else s.n + n; y = np.zeros((m, 2)); y[:s.n] = s.dry; g = np.random.default_rng(7)
        for c in (0, 1):
            h = g.normal(0, 1, n); lo = sosfilt(butter(1, 900, "low", fs=SR, output="sos"), h); mid = sosfilt(butter(1, [250, dark], "band", fs=SR, output="sos"), h)
            ir = np.zeros(m); ir[:n] = (lo * np.exp(-6.9 * t / secs) + mid * np.exp(-6.9 * t / (secs * 0.6))) * np.clip(t / 0.02, 0, 1); ir = np.roll(ir, int(0.022 * SR)); ir /= np.sqrt(np.sum(ir ** 2))
            x = np.zeros(m); x[:s.n] = s.send[:, c]; y[:, c] += wet * np.fft.irfft(np.fft.rfft(x) * np.fft.rfft(ir), m)
        return y


def bright(x, k, f=1800):
    """f보다 높은 소리를 k배로"""
    return x + (k - 1) * sosfiltfilt(butter(1, f, "high", fs=SR, output="sos"), x, axis=0)

# ---------------------------------------------------------------- 악보

CHORD = {"Dm": "D F A", "A#": "A# D F", "Gm": "G A# D", "A": "A C# E", "F": "F A C", "C": "C E G", "Em": "E G B", "G": "G B D", "D": "D F# A", "Am": "A C E", "B": "B D# F#"}
def near(name, low):
    """low보다 높은 첫 번째 그 음"""
    n = NOTE[name]; return low + (n - low) % 12
def tones(ch): root, _, bass = ch.partition("/"); return CHORD[root].split(), bass or CHORD[root].split()[0]
def tune(text):
    """'A4:2 D5:2 | ...' → (시작, 음, 길이)"""
    at = 0.0; out = []
    for w in text.replace("|", " ").split():
        n, d = w.split(":"); d = float(d)
        if n != "-": out.append((at, midi(n), d))
        at += d
    return out, at

# 막차: 라단조, 네 박
A_BEAT = 60 / 138
A_CHORDS = "Dm Dm A# A# Gm Gm A A  Dm Dm/C A# F/A Gm Gm/A# A A  F C/E Dm A# F C Gm A  Dm Dm/C A# F/A Gm A Dm A".split()
A_TUNE = """A4:2 D5:2 | F5:3 E5:1 | D5:3 C5:1 | A#4:2 D5:2 | G5:3 F5:1 | D5:2 A#4:2 | C#5:3 D5:1 | E5:4 |
            D5:2 F5:2 | A5:3 G5:1 | F5:3 D5:1 | C5:2 F5:2 | G5:3 A5:1 | A#5:2 G5:2 | A5:3 G5:1 | E5:4 |
            A5:3 G5:1 | G5:2 E5:2 | F5:3 E5:1 | D5:4 | A5:3 C6:1 | G5:2 C5:2 | A#5:3 A5:1 | A5:2 C#5:2 |
            D5:2 F5:2 | A5:3 F5:1 | D5:3 A#4:1 | C5:2 A4:2 | A#4:3 D5:1 | C#5:2 E5:2 | D5:4 | -:2 E5:2"""
# 빈 거리: 마단조, 셋씩 네 묶음
B_BEAT = 60 / 96 / 3
B_CHORDS = "Em C G D/F# Em C Am B  Em C G D/F# Em C Am B  C D Em G C Am B Em".split()
B_TUNE = """B4:6 E5:4 F#5:2 | G5:6 E5:6 | D5:6 B4:4 D5:2 | F#5:9 E5:3 | G5:6 F#5:4 E5:2 | E5:6 C5:6 | C5:6 B4:4 A4:2 | B4:6 D#5:6 |
            E5:6 G5:4 A5:2 | B5:6 G5:6 | G5:6 D5:4 G5:2 | F#5:6 A5:6 | B5:6 A5:4 G5:2 | E5:6 G5:6 | C6:6 B5:4 A5:2 | F#5:6 D#5:6 |
            G5:6 E5:4 G5:2 | A5:6 F#5:4 A5:2 | B5:12 | B5:6 D6:6 | C6:6 B5:4 G5:2 | A5:6 E5:6 | F#5:6 D#5:6 | E5:9 -:3"""

def pads(s, chords, bar, vel, bass=True, high=True, send=0.5):
    """긴 현: 화음을 이어 받쳐요"""
    for i, ch in enumerate(chords):
        t, low = tones(ch); at = i * bar
        if i and chords[i - 1] == ch: continue
        d = bar * (2 if i + 1 < len(chords) and chords[i + 1] == ch else 1)
        if bass: s.play("bass", near(low, 28), at, d, 0.8 * vel, 0.3, send)
        s.play("cello", near(low, 40), at, d, 0.8 * vel, 0.35, send); s.play("cello", near(t[2], 48), at, d, 0.55 * vel, 0.3, send)
        s.play("viola", near(t[1], 53), at, d, 0.6 * vel, 0.1, send); s.play("viola", near(t[0], 57), at, d, 0.45 * vel, 0.0, send)
        if high: s.play("violin", near(t[2], 64), at, d, 0.4 * vel, -0.35, send)

def action(name, layer):
    a = name == "a"; beat, chords, text = (A_BEAT, A_CHORDS, A_TUNE) if a else (B_BEAT, B_CHORDS, B_TUNE); per = 4 if a else 12; bar = beat * per; notes, total = tune(text); assert total == per * len(chords), total
    s = Hall("score_%s_%d" % (name, layer), bar * len(chords)); step = beat / 2 if a else beat; cells = 8 if a else 12
    hard = lambda i: i >= (16 if a else 8)
    arc = (lambda i: (0.72, 0.9, 0.78, 1.12)[i // 8]) if a else (lambda i: (0.75, 0.95, 1.12)[i // 8])      # 여덟 마디씩 밀고 당겨요
    calm = lambda i: i < 8 or a and 16 <= i < 20                                                          # 북이 숨을 고르는 마디
    s.arc = lambda at: arc(int(max(0, at) / bar + 0.02) % len(chords))
    if layer == 1:         # 주제: 피아노가 부르고 현이 받쳐요
        pads(s, chords, bar, 0.46)
        for at, n, d in notes:
            s.play("piano", n, at * beat, d * beat * 1.15, 1.1, -0.1, 0.4); s.play("piano", n - 12, at * beat, d * beat * 1.1, 0.4, -0.15, 0.4)
            if at >= 8 * per: s.play("violin", n, at * beat, d * beat, 0.62, -0.4, 0.5)
        for i, ch in enumerate(chords):
            t, low = tones(ch); arp = [near(low, 40), near(t[2], 47), near(t[0], 52), near(t[1], 55)]
            for j in range(cells): s.play("piano_soft", arp[(0, 1, 2, 3, 2, 1, 2, 3)[j] if a else (0, 1, 2, 3, 2, 1)[j % 6]], i * bar + j * step, step * 2.2, 0.42 if j else 0.6, 0.15, 0.35)
    elif layer == 2:       # 달리는 현
        for i, ch in enumerate(chords):
            t, low = tones(ch); r, f3, f5 = near(low, 36), near(t[1], 48), near(t[2], 43); at = i * bar
            for j in range(cells):
                big = j in ((0, 3, 6) if a else (0, 3, 6, 9)); n = ((r, r, f5, r + 12, r, f5, f3, f5) if a else (r, f5, r + 12, r, f5, f3))[j % (8 if a else 6)]
                s.play("cello_short", n, at + j * step, 0, 0.8 if big else 0.42, 0.3, 0.16)
                if big: s.play("bass_short", near(low, 28), at + j * step, 0, 0.85, 0.25, 0.14)
                v = (near(t[0], 60), near(t[1], 60), near(t[2], 60)); s.play("viola_short", v[(0, 2, 1)[j % 3]], at + j * step, 0, 0.85 if big else 0.55, -0.05, 0.2)
                if hard(i) or big: s.play("violin_short", v[(1, 0, 2)[j % 3]] + 12, at + j * step, 0, 0.62 if big else 0.36, -0.45, 0.22)
            s.hit("low", at, 0.8, 0, 0.2)
            if i % 2: s.hit("low", at + step * (6 if a else 9), 0.5, 0, 0.2)
            for j in range(1, cells): s.hit("tap", at + j * step, 0.26 if j in ((3, 6) if a else (3, 6, 9)) else 0.10, 0.2, 0.2)
    else:                  # 절정: 북, 금관, 높은 현
        for at, n, d in notes:
            s.play("violin_loud", n, at * beat, d * beat, 1.1, -0.4, 0.45)
            if hard(int(at // per)): s.play("violin_loud", n + 12 if n < 79 else n, at * beat, d * beat, 0.6, -0.5, 0.5)
            s.play("horn" if n - 12 < 62 else "trombone", n - 12, at * beat, d * beat, 0.6, -0.2, 0.5); s.play("cello_loud", n - 12, at * beat, d * beat, 0.55, 0.3, 0.4)
        for i, ch in enumerate(chords):
            t, low = tones(ch); at = i * bar; s.play("trombone", near(low, 41), at, bar * 0.95, 0.42, 0.35, 0.4); s.play("horn", near(t[2], 48), at, bar * 0.95, 0.28, -0.3, 0.45); s.play("violin_trem", near(t[1], 69), at, bar, 0.22, -0.5, 0.4)
            for j, v in (((0, 1.0), (3, 0.7), (6, 0.85)) if a else ((0, 1.0), (6, 0.8), (9, 0.55))): s.hit("big", at + j * step, 1.0 * v, 0, 0.3, 1.4)
            for j, v in enumerate((0, 0.25, 0, 0.8, 0.25, 0.3, 0.9, 0.4) if a else (0, 0.2, 0.35, 0.75, 0.2, 0.35, 0.3, 0.2, 0.4, 0.85, 0.35, 0.5)):
                if v and (not calm(i) or v > 0.7): s.hit("tom", at + j * step, 0.62 * v, 0.25 - 0.06 * j, 0.25)
            if not calm(i): s.hit("slam", at + step * (4 if a else 6), 0.5, -0.15, 0.3)
            if i % 2 == 0: s.play("timpani", near(low, 45), at, 0, 0.6, 0.1, 0.35)
            if i % 4 == 3:     # 네 마디마다 몰아쳐요
                for j in range(8 if a else 6): s.hit("tom", at + bar - (8 if a else 6) * step / 2 + j * step / 2, 0.3 + 0.07 * j, -0.3 + 0.08 * j, 0.25)
            if i % 8 == 0: s.hit("cymbal", at, 0.42, 0.1, 0.4, 5.0)
            if i % 8 == 7: s.hit("rise", at + bar - 1.9, 0.2, 0.1, 0.4, 2.1)
    return bright(s.out(2.4, 0.75), (1.7, 2.0, 2.0)[layer - 1])

def day():                 # 아무도 없는 낮: 막차의 주제를 피아노 혼자 느리게
    beat = 60 / 63; bar = 4 * beat; notes, _ = tune(A_TUNE); s = Hall("day", 16 * bar + 3, False)
    for at, n, d in notes:
        if at < 64: s.play("piano_soft" if at < 32 else "piano", n, at * beat + s.g.normal(0.01, 0.015), d * beat * 1.3, 0.9 if at < 32 else 0.75, -0.1, 0.55)
    for i, ch in enumerate(A_CHORDS[:16]):
        t, low = tones(ch); arp = [near(low, 38), near(t[2], 45), near(t[0], 50), near(t[1], 53)]
        for j, k in enumerate((0, 1, 2, 3) if i % 2 == 0 else (0, 1, 3, 2)): s.play("piano_soft", arp[k], (i * 4 + j) * beat, beat * 2.5, 0.42 if j else 0.55, 0.12, 0.5)
    q = Hall("day2", 16 * bar + 3, False); pads(q, A_CHORDS[:16], bar, 0.34, False, False, 0.8)
    q.dry[:int(8 * bar * SR)] *= np.linspace(0, 1, int(8 * bar * SR))[:, None] ** 1.5; q.send[:int(8 * bar * SR)] *= np.linspace(0, 1, int(8 * bar * SR))[:, None] ** 1.5; s.dry += q.dry; s.send += q.send
    return bright(s.out(3.6, 0.9, 4200), 1.5)

def dread():               # 밤과 낯선 집: 낮은 현 위로 빈 거리의 주제가 드문드문
    s = Hall("dread", 64.0)
    for i, ch in enumerate("Em C Am B Em G Am B".split()):
        t, low = tones(ch); at = i * 8; s.play("bass", near(low, 28), at, 8, 0.9, 0.2, 0.5); s.play("cello", near(low, 40), at, 8, 0.6, 0.35, 0.6)
        s.play("cello", near(t[2], 47), at + 2, 6, 0.38, 0.2, 0.7); s.play("viola", near(t[1], 53), at + 4, 4, 0.32, -0.2, 0.8)
        if i % 4 == 3: s.play("violin_trem", near(t[1], 74), at + 1, 6.5, 0.12, -0.5, 1.0)
    for at, n, d, v in ((1, "B4", 2, 1), (3, "E5", 1.5, .8), (4.5, "F#5", .5, .6), (5, "G5", 3, .9), (17, "C5", 2, .9), (19, "B4", 1.5, .7), (20.5, "A4", 3, .7), (25, "D#5", 4, .7), (34, "B4", 2, .9), (36, "E5", 1.5, .8), (37.5, "G5", 3, 1), (42, "D5", 2, .8), (44, "B4", 3, .7), (50, "C5", 2, .8), (52, "A4", 3, .7), (58, "F#4", 4, .6)):
        s.play("piano_soft", n, at, d + 2.5, 0.85 * v, -0.15, 0.9)
    for at in (0, 32): s.hit("low", at, 0.35, 0, 0.6)
    return s.out(4.5, 0.95, 3200)


# ---------------------------------------------------------------- 굽기

JOBS = ["a1", "a2", "a3", "b1", "b2", "b3", "day", "dread"]
def make(job):
    global BOX
    name, BOX = job; return name, (day() if name == "day" else dread() if name == "dread" else action(name[0], int(name[1])))

def soft(x, top):
    """top을 넘는 짧은 봉우리만 눌러요"""
    a = np.abs(x).max(axis=1); k = 1201; want = np.minimum(1, top / (a + 1e-9)); w = -np.pad(-want, k // 2, mode="wrap")
    from scipy.ndimage import minimum_filter1d, uniform_filter1d
    return x * uniform_filter1d(minimum_filter1d(w, k), k)[k // 2: k // 2 + len(a)][:, None]

def save(path, x):
    import soundfile as sf
    with sf.SoundFile(path, "w", SR, 2, format="OGG", subtype="VORBIS") as f:
        for a in range(0, len(x), 4096): f.write(x[a:a + 4096].astype(np.float32))      # 한꺼번에 쓰면 긴 것에서 죽어요

def main():
    global BOX
    out = sys.argv[1] if len(sys.argv) > 1 else os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../assets/sound"); BOX = os.path.abspath(sys.argv[2] if len(sys.argv) > 2 else os.path.join(tempfile.gettempdir(), "vsco2ce"))
    os.makedirs(out, exist_ok=True)
    with ThreadPoolExecutor(12) as e: list(e.map(fetch, files()))
    with Pool(min(len(JOBS), max(2, (os.cpu_count() or 4) * 3 // 4))) as p: got = dict(p.imap_unordered(make, [(j, BOX) for j in JOBS]))
    for t in "ab":         # 세 겹은 함께 울려도 넘치지 않게 같은 크기로 줄여요. 겹 사이의 균형은 그대로
        k = 0.98 / np.quantile(np.abs(sum(got[t + n] for n in "123")).max(axis=1), 0.9995)
        for n in "123": got[t + n] = got[t + n] * k * {"1": 1.0, "2": 1.0, "3": 0.9}[n]
        over = soft(sum(got[t + n] for n in "123"), 0.93); full = sum(got[t + n] for n in "123"); g = np.abs(over).max(axis=1) / (np.abs(full).max(axis=1) + 1e-9)
        for n in "123": got[t + n] = got[t + n] * g[:, None]
    for n in ("day", "dread"): got[n] = got[n] * (0.7 / np.abs(got[n]).max())
    for n, x in got.items():
        save(os.path.join(out, "score_%s.ogg" % n), x); print("score_%-6s %5.1fs  peak %.2f  rms %.3f" % (n, len(x) / SR, np.abs(x).max(), np.sqrt(np.mean(x ** 2))))

if __name__ == "__main__": main()
