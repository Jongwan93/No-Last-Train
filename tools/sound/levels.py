"""소리마다 귀에 들리는 크기를 재서 assets/sound/levels.json에 적어요. 게임은 이 값으로 모든 소리를 loud.gd에 정한 크기에 맞춰 틀어요.
  godot --headless --path . -s res://tools/sound/dump.gd -- <폴더>
  python tools/sound/levels.py <폴더> assets/sound [표]          (표를 붙이면 잰 값을 보여 줘요)
소리를 새로 굽거나 더했으면 다시 돌려요. 크기 = 사람 귀의 민감한 정도(ITU-R BS.1770의 K 곡선)로 거른 뒤, 가장 큰 0.2초의 세기 (dB)."""
import glob, json, os, re, sys
import numpy as np
from scipy.signal import lfilter


def shelf(r):
    """높은 소리를 조금 더 크게 듣는 정도"""
    f, g, q = 1681.97, 3.99984, 0.707175
    k = np.tan(np.pi * f / r); vh = 10 ** (g / 20); vb = vh ** 0.49967
    a0 = 1 + k / q + k * k
    return [(vh + vb * k / q + k * k) / a0, 2 * (k * k - vh) / a0, (vh - vb * k / q + k * k) / a0], [1, 2 * (k * k - 1) / a0, (1 - k / q + k * k) / a0]


def low(r):
    """아주 낮은 소리는 잘 안 들려요"""
    k = np.tan(np.pi * 38.1355 / r); q = 0.500327; a0 = 1 + k / q + k * k
    return [1, -2, 1], [1, 2 * (k * k - 1) / a0, (1 - k / q + k * k) / a0]


def loud(x, r):
    x = x if x.ndim > 1 else x[:, None]
    for b, a in (shelf(r), low(r)):
        x = lfilter(b, a, x, axis=0)
    n = int(r * 0.2)
    e = np.concatenate([np.zeros((n, x.shape[1])), x, np.zeros((n, x.shape[1]))])
    c = np.cumsum((e ** 2).sum(axis=1) / x.shape[1])
    return float(10 * np.log10(np.max(c[n:] - c[:-n]) / n + 1e-9))


if __name__ == "__main__":
    import soundfile as sf
    made, out = sys.argv[1:3]
    book = {}
    for p in sorted(glob.glob(made + "/*.wav")) + sorted(glob.glob(out + "/*.ogg")):
        x, r = sf.read(p)
        book[os.path.basename(p)[:-4]] = round(loud(x, r), 1)
    json.dump(book, open(out + "/levels.json", "w"), separators=(",", ":"))
    print(len(book), "소리")
    if len(sys.argv) > 3:
        kinds = {}
        for k, v in book.items():
            kinds.setdefault(re.sub(r"_\d+$", "", k), []).append(v)
        for k, v in sorted(kinds.items(), key=lambda a: -max(a[1])):
            print("%-14s" % k, *v)
