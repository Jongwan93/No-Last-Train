"""길가의 나무를 그려요: 갈라진 가지, 잎 수천 장, 잎끼리 드리우는 그늘. 있던 자리(atlas.png의 tree, fall과 town.png의 야자수, 벚나무)에 그대로 넣어요.
  python tools/art/flora.py assets/art            (그림만 보려면 뒤에 저장할 png 이름)"""
import json, os, sys
from multiprocessing import Pool
import numpy as np
from PIL import Image, ImageDraw
Image.MAX_IMAGE_PIXELS = None
Q = 4                                            # 크게 그려서 줄여요
SUN = np.array((-0.58, 0.72, 0.38)) / np.linalg.norm((-0.58, 0.72, 0.38))      # x 오른쪽, y 위, z 보는 사람 쪽


class Plot:
    """점을 화면에 놓아요. 30도로 내려다보는 그림이라 앞뒤가 아래위로 조금 움직여요"""
    def __init__(self, w, h, ax, ay):
        self.w, self.h, self.ax, self.ay = w, h, ax, ay
        self.im = Image.new("RGBA", (w * Q, h * Q), (0, 0, 0, 0))
        self.d = ImageDraw.Draw(self.im)

    def at(self, p):
        p = np.asarray(p, float)
        return np.stack([(self.ax + p[..., 0]) * Q, (self.ay - p[..., 1] * 0.92 + p[..., 2] * 0.5) * Q], -1)

    def done(self):
        a = np.asarray(self.im).astype(np.float32).reshape(self.h, Q, self.w, Q, 4)
        al = a[..., 3:].mean((1, 3))
        c = (a[..., :3] * a[..., 3:]).sum((1, 3)) / np.maximum(a[..., 3:].sum((1, 3)), 1e-3)
        k = np.dstack([np.clip(c, 0, 255), al]).astype(np.uint8)
        k[k[..., 3] == 0] = 0
        return k


def limb(pl, a, b, wa, wb, bark, r):
    """나무껍질: 왼쪽은 볕, 오른쪽은 그늘, 세로로 갈라진 결"""
    p, q = pl.at(a), pl.at(b)
    d = q - p
    l = max(np.hypot(*d), 1e-3)
    n = np.array((-d[1], d[0])) / l
    if n[0] > 0:
        n = -n
    for s in np.linspace(-1, 1, max(3, int((wa + wb) * Q / 1.6))):
        tone = (0.50 + 0.62 * max(0.0, s * 0.9 + 0.25)) * (0.72 + 0.5 * r.random())
        o0, o1 = n * s * wa * Q * 0.5, n * s * wb * Q * 0.5
        pl.d.line((*(p + o0), *(q + o1)), fill=tuple(int(min(255, c * tone)) for c in bark) + (255,), width=max(1, round((wa + wb) * Q / 2 / max(3, (wa + wb) * Q / 1.6) * 1.7)))


def shade(pos, size, r, thick):
    """볕 쪽에 잎이 많이 겹칠수록 어두워요"""
    u = np.cross(SUN, (0, 1, 0)); u /= np.linalg.norm(u); v = np.cross(SUN, u)
    grid = np.floor(np.stack([pos @ u, pos @ v], -1) / (size * 2.2)).astype(int)
    grid -= grid.min(0)
    key = grid[:, 0] * (grid[:, 1].max() + 1) + grid[:, 1]
    order = np.lexsort((-(pos @ SUN), key))
    rank = np.zeros(len(pos))
    k = key[order]
    start = np.r_[0, np.nonzero(np.diff(k))[0] + 1]
    rank[order] = np.arange(len(k)) - np.repeat(start, np.diff(np.r_[start, len(k)]))
    return np.exp(-rank * thick)


def crown(pl, pos, r, size, dark, mid, light, dry, thick=0.34, slim=0.5):
    """잎을 뒤에서부터 한 장씩"""
    lit = shade(pos, size, r, thick)
    low, high = pos[:, 1].min(), pos[:, 1].max()
    sky = 0.35 + 0.65 * (pos[:, 1] - low) / max(high - low, 1)
    for i in np.argsort(pos[:, 2] * 0.87 + pos[:, 1] * 0.5):
        face = r.normal(size=3); face /= np.linalg.norm(face); face[1] = abs(face[1])
        k = lit[i] * (0.35 + 0.75 * max(0.0, face @ SUN)) + 0.13 * sky[i] + r.normal(0, 0.035)
        c = np.array(dark) * (1 - min(k * 2, 1)) + np.array(mid) * min(k * 2, 1) if k < 0.5 else np.array(mid) * (1 - min((k - 0.5) * 2, 1)) + np.array(light) * min((k - 0.5) * 2, 1)
        if r.random() < dry:
            c = c * np.array((1.22, 0.92, 0.55))
        if k < 0.25:
            c = c * np.array((0.86, 0.96, 1.08))            # 속그늘은 푸르스름하게
        a = r.random() * np.pi
        l = size * (0.75 + 0.6 * r.random()) * Q
        o = pl.at(pos[i])
        e = np.array((np.cos(a), np.sin(a) * 0.75)) * l
        n = np.array((-np.sin(a), np.cos(a) * 0.75)) * l * slim * (0.5 + 0.5 * abs(face[2]))
        pl.d.polygon([tuple(o - e), tuple(o + n), tuple(o + e), tuple(o - n)], fill=tuple(int(np.clip(v, 0, 255)) for v in c) + (255,))


def tree(w, h, ax, ay, seed, tall, wide, pal, dry=0.1, leaves=7600, bark=(118, 98, 78), size=1.15):
    r = np.random.default_rng(seed)
    pl = Plot(w, h, ax, ay)
    tips, wood = [], []

    mid = np.array((0.0, tall * 0.66, 0.0))
    room = np.array((wide * 0.5, tall * 0.30, wide * 0.42))

    def hold(p):                                         # 우거진 자리를 벗어나지 않게
        k = np.linalg.norm((p - mid) / room)
        return mid + (p - mid) / k if k > 1 and p[1] > tall * 0.3 else p
    lean = r.normal(0, 0.04)
    fork = np.array((lean * tall, tall * 0.36, 0.0))
    wood.append((np.zeros(3), fork, 7.0, 4.8))
    n = 9
    for i in range(n):                                   # 굵은 가지가 둘레로 고루 퍼져요
        a = i * 2.399 + r.normal(0, 0.25)
        up = 0.25 + 1.05 * (i / (n - 1)) ** 0.8 + r.normal(0, 0.08)
        way = np.array((np.cos(a) * np.cos(up), np.sin(up), np.sin(a) * np.cos(up)))
        from_ = fork + np.array((0, tall * 0.13 * i / n, 0))
        p = from_; t = 3.6
        for s in range(3):
            q = hold(p + (way + r.normal(size=3) * 0.16) * tall * (0.19 - 0.03 * s))
            wood.append((p, q, t, t * 0.66)); t *= 0.66
            for _ in range(2):
                e = hold(q + r.normal(size=3) * np.array((0.13, 0.08, 0.13)) * tall)
                wood.append((q, e, t * 0.7, 0.9)); tips.append(e)
            tips.append(q); p = q
    tips = np.array(tips)
    for a, b, ta, tb in wood:
        if ta > 0.8:
            limb(pl, a, b, ta, tb, bark, r)
    lumps = tips[r.integers(len(tips), size=leaves)]
    off = r.normal(size=(leaves, 3)); off /= np.linalg.norm(off, axis=1, keepdims=True)
    pos = lumps + off * (r.random((leaves, 1)) ** 0.5) * np.array((8.4, 5.6, 8.0)) * tall / 80
    pos = pos[pos[:, 1] > tall * 0.30]
    crown(pl, pos, r, size, *pal, dry)
    # 밑동에서 가지가 살짝 비치게: 잎 앞으로 나온 가지 몇 개
    return pl.done()


def palm(w, h, ax, ay, seed):
    r = np.random.default_rng(seed)
    pl = Plot(w, h, ax, ay)
    top = np.array((3.5, 108.0 * 1.0, 0.0))
    bend = lambda t: np.array((top[0] * t * t, top[1] * t, 0.0))
    n = 54
    for i in range(n):                                   # 마디진 줄기
        a, b = bend(i / n), bend((i + 1) / n)
        t = 6.4 - 2.6 * min(1, i / 20) + (1.2 if i > n - 7 else 0)
        limb(pl, a, b, t * (1.0 + 0.10 * (i % 2)), t * 0.96, (128, 110, 88) if i % 2 else (96, 82, 66), r)
    jobs = []
    for i in range(23):
        a = i * 2.399 + r.normal(0, 0.1)
        old = i >= 17                                    # 아래에는 말라 죽은 잎이 늘어져요
        rise = -0.95 - 0.3 * r.random() if old else 0.95 - 1.25 * (i / 17) + r.normal(0, 0.08)
        jobs.append((a, rise, old, 25 + 7 * r.random() if not old else 17 + 5 * r.random()))
    for a, rise, old, long in sorted(jobs, key=lambda j: (not j[2], np.sin(j[0]))):
        out = np.array((np.cos(a), 0, np.sin(a)))
        steps = 30
        spine = [top + np.array((0, 1.5, 0))]
        ang = rise
        for s in range(steps):
            spine.append(spine[-1] + (out * np.cos(ang) + np.array((0, 1, 0)) * np.sin(ang)) * long / steps * 1.25)
            ang -= (0.030 if old else 0.062) * (0.6 + 1.1 * s / steps)
            ang = max(ang, -1.45)
        side = np.cross(out, (0, 1, 0))
        for s in range(3, steps):
            p = spine[s]
            way = spine[s + 1] - p; way /= np.linalg.norm(way)
            l = 9.5 * np.sin(np.pi * min(1.0, 0.16 + 0.84 * s / steps)) ** 0.7 * (0.85 + 0.3 * r.random())
            for k in (-1, 1):
                d = side * k * 0.85 + way * 0.55 + np.array((0, -0.50 - 0.35 * r.random(), 0))
                d /= np.linalg.norm(d)
                e = p + d * l
                face = np.cross(d, way); face /= max(np.linalg.norm(face), 1e-3)
                lit = abs(face @ SUN) * (1.0 if spine[s][1] > top[1] - 9 else 0.62) * (0.75 + 0.4 * r.random())
                c = np.array((58, 42, 26)) * (1 - lit) + np.array((176, 138, 84)) * lit if old else np.array((22, 36, 18)) * (1 - lit) + np.array((150, 168, 74)) * lit
                if not old and s > steps * 0.8:
                    c = c * np.array((1.25, 1.02, 0.7))
                p0, p1 = pl.at(p), pl.at(e)
                m = (p0 + p1) / 2 + np.array((0, -0.5 * Q * 0.5))
                wd = 0.62 * Q
                nn = p1 - p0; nn = np.array((-nn[1], nn[0])) / max(np.hypot(*nn), 1e-3) * wd
                pl.d.polygon([tuple(p0), tuple(m + nn), tuple(p1), tuple(m - nn)], fill=tuple(int(np.clip(v, 0, 255)) for v in c) + (255,))
        pts = [tuple(pl.at(p)) for p in spine]
        pl.d.line(pts, fill=(112, 88, 54, 255) if old else (132, 138, 74, 255), width=3)
    return pl.done()


GREEN = [((17, 23, 13), (70, 82, 38), (170, 170, 88)), ((16, 22, 14), (62, 78, 40), (152, 158, 86)), ((21, 24, 13), (82, 86, 38), (186, 174, 90)), ((16, 23, 16), (58, 74, 42), (142, 152, 90))]
AUTUMN = [((48, 20, 8), (150, 74, 24), (232, 158, 62)), ((52, 32, 10), (160, 108, 32), (238, 196, 88)), ((40, 14, 10), (132, 46, 28), (214, 104, 58)), ((38, 32, 14), (118, 98, 40), (204, 182, 88))]
PINK = ((70, 42, 50), (196, 138, 152), (250, 218, 222))


def made(job):
    name, v = job
    x, y, w, h, ax, ay, q = v
    k = q / 2                                            # 모두 2배로 저장된 자리예요
    if name.startswith(("tree", "fall")):
        i = int(name[4:])
        pal = (GREEN if name[0] == "t" else AUTUMN)[i]
        return name, tree(w, h, ax, ay, 300 + i, 168 * k, 148 * k, pal, 0.10 if name[0] == "t" else 0.2, 19000, size=1.55)
    if "cherry" in name:
        return name, tree(w, h, ax, ay, 77, min(ay * 1.02, 190), w * 0.82, PINK, 0.0, 17000, (88, 64, 56), 1.5)
    # 야자수는 본디 한 배로 그린 셈이라 두 배로 키워요
    return name, big_palm(w, h, ax, ay)


def big_palm(w, h, ax, ay):
    global Q
    Q = 8
    r = palm_raw(w // 2, h // 2, ax / 2, ay / 2, 5)
    Q = 4
    return r


def palm_raw(w, h, ax, ay, seed):
    """palm()과 같지만 절반만 줄여서 두 배 크기로 돌려줘요"""
    keep = Plot.done
    Plot.done = lambda self: np.asarray(self.im)
    try:
        a = palm(w, h, ax, ay, seed).astype(np.float32)
    finally:
        Plot.done = keep
    k = Q // 2
    a = a.reshape(a.shape[0] // k, k, a.shape[1] // k, k, 4)
    al = a[..., 3:].mean((1, 3))
    c = (a[..., :3] * a[..., 3:]).sum((1, 3)) / np.maximum(a[..., 3:].sum((1, 3)), 1e-3)
    out = np.dstack([np.clip(c, 0, 255), al]).astype(np.uint8)
    out[out[..., 3] == 0] = 0
    return out


if __name__ == "__main__":
    out = sys.argv[1]
    jobs, pages = [], {}
    for page, want in (("atlas", ["%s%d" % (k, i) for k in ("tree", "fall") for i in range(4)]), ("town", ["m_palm_0/0", "m_cherry_0/0"])):
        book = json.load(open(f"{out}/{page}.json", encoding="utf8"))
        for n in want:
            if n in book:
                jobs.append((n, book[n])); pages[n] = (page, book[n])
    with Pool(8) as pool:
        got = dict(pool.map(made, jobs, 1))
    if len(sys.argv) > 2:
        W = sum(a.shape[1] + 8 for a in got.values())
        im = Image.new("RGB", (W, 300), (104, 100, 92)); x = 0
        for a in got.values():
            k = Image.fromarray(a); im.paste(k, (x, 296 - a.shape[0]), k); x += a.shape[1] + 8
        im.resize((im.width * 1, im.height * 1)).save(sys.argv[2]); sys.exit()
    for page in ("atlas", "town"):
        sheet = np.asarray(Image.open(f"{out}/{page}.png").convert("RGBA")).copy()
        for n, a in got.items():
            if pages[n][0] == page:
                x, y, w, h = pages[n][1][:4]
                sheet[y:y + h, x:x + w] = a
        Image.fromarray(sheet).save(f"{out}/{page}.png.tmp", "PNG", compress_level=3)
        os.replace(f"{out}/{page}.png.tmp", f"{out}/{page}.png")
    print(len(got), "그루")
