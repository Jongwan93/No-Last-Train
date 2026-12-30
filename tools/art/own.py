"""손으로 지은 집의 벽과 바닥 무늬(여기서 그려요)와, 구운 계단과 망루(hand_props.gd)를 한 장(assets/art/own.png)에 모아요.
  godot --path . -s res://tools/art/bake_props.gd -- <폴더> hand
  python tools/art/own.py <폴더> assets/art
own.json: 이름 -> atlas.json과 같은 일곱 숫자. 게임에서는 무늬 자리의 x에 28을 더해서 구분해요 (iso_view.gd의 BOTH 셰이더)"""
import glob, json, sys
import numpy as np
from PIL import Image
from scipy import ndimage as nd
from shrink import prop

R = 3             # 게임의 1픽셀을 몇 점으로 저장하는지
Q = 3             # 그보다 몇 배 크게 그려서 줄이는지
N = R * Q
rng = np.random.default_rng(150)
PINE = [(190, 150, 102), (176, 136, 90), (201, 163, 114), (164, 126, 84), (184, 146, 104)]


def noise(h, w, sy, sx):
    a = nd.gaussian_filter(rng.random((h, w)), (sy, sx), mode="wrap")
    return (a - a.min()) / (a.max() - a.min() + 1e-9)


class Sheet:
    """가로 w, 세로 h (게임 픽셀)의 그림판. 위가 0이에요"""
    def __init__(self, w, h):
        self.w, self.h = w, h
        self.c = np.zeros((h * N, w * N, 3), np.float32)
        self.a = np.zeros((h * N, w * N), np.float32)

    def box(self, x0, y0, x1, y1):
        return np.s_[max(0, round(y0 * N)):round(y1 * N), max(0, round(x0 * N)):round(x1 * N)]

    def board(self, x0, y0, x1, y1, col=None, flat=True, nails=True, worn=0.5):
        """널 한 장. flat이면 가로로 누운 결"""
        s = self.box(x0, y0, x1, y1)
        h, w = self.a[s].shape
        if h < 2 or w < 2:
            return
        col = np.array(col if col is not None else PINE[rng.integers(len(PINE))], np.float32)
        grain = noise(h, w, 1.4, 60) if flat else noise(h, w, 60, 1.4)
        wide = noise(h, w, 9, 90) if flat else noise(h, w, 90, 9)
        v = 0.8 + grain * 0.24 + (wide - 0.5) * 0.2
        t = np.linspace(0, 1, h)[:, None] if flat else np.linspace(0, 1, w)[None, :]
        v = v * (1.0 + 0.1 * (1 - t * 6).clip(0, 1) - 0.34 * ((t - 0.88) / 0.12).clip(0, 1))      # 윗모서리는 밝고 아래는 그늘
        k = rng.integers(0, 3)
        yy, xx = np.mgrid[0:h, 0:w]
        for _ in range(k):                    # 옹이
            cy, cx = rng.uniform(0.25, 0.75) * h, rng.uniform(0.1, 0.9) * w
            d = np.hypot((yy - cy) * (1.0 if flat else 0.5), (xx - cx) * (0.5 if flat else 1.0)) / N
            v *= 1 - 0.38 * np.exp(-(d / 0.8) ** 2) - 0.1 * np.exp(-((d - 1.5) / 0.4) ** 2)
        grey = np.array((150, 142, 130), np.float32)
        base = col + (grey - col) * (wide[..., None] * worn)
        self.c[s] = base * v[..., None]
        self.a[s] = 1
        if nails:
            for nx, ny in ([(x0 + 1.6, (y0 + y1) / 2), (x1 - 1.6, (y0 + y1) / 2)] if flat else [((x0 + x1) / 2, y0 + 2.2), ((x0 + x1) / 2, y1 - 2.2)]):
                self.dot(nx, ny, 0.55, (72, 70, 70))
                self.dot(nx - 0.12, ny - 0.15, 0.2, (190, 190, 190))

    def dot(self, x, y, r, col, k=1.0):
        yy, xx = np.mgrid[0:self.h * N, 0:self.w * N]
        m = np.clip((r - np.hypot(xx / N - x, yy / N - y)) * N + 0.5, 0, 1)[..., None] * k
        self.c = self.c * (1 - m) + np.array(col, np.float32) * m
        self.a = np.maximum(self.a, m[..., 0])

    def line(self, x0, y0, x1, y1, r, col, shade=True):
        """비스듬한 널 한 장"""
        yy, xx = np.mgrid[0:self.h * N, 0:self.w * N].astype(np.float32) / N
        d = np.array((x1 - x0, y1 - y0), np.float32)
        t = np.clip(((xx - x0) * d[0] + (yy - y0) * d[1]) / (d @ d), 0, 1)
        off = ((xx - x0) * d[1] - (yy - y0) * d[0]) / np.hypot(*d)
        m = np.clip((r - np.hypot(xx - x0 - t * d[0], yy - y0 - t * d[1])) * N + 0.5, 0, 1)[..., None]
        v = (0.92 + 0.16 * noise(*xx.shape, 2, 8) + off / r * (0.12 if shade else 0))[..., None]
        self.c = self.c * (1 - m) + np.array(col, np.float32) * v * m
        self.a = np.maximum(self.a, m[..., 0])

    def hole(self, x0, y0, x1, y1):
        self.a[self.box(x0, y0, x1, y1)] = 0

    def dim(self, x0, y0, x1, y1, k):
        self.c[self.box(x0, y0, x1, y1)] *= k

    def done(self):
        h, w = self.h * R, self.w * R
        a = self.a.reshape(h, Q, w, Q).mean((1, 3))
        c = (self.c * self.a[..., None]).reshape(h, Q, w, Q, 3).sum((1, 3)) / np.maximum(self.a.reshape(h, Q, w, Q).sum((1, 3)), 1e-3)[..., None]
        return np.dstack([np.clip(c, 0, 255), a * 255]).astype(np.uint8), 0, 0, R


def siding(s, y0=0, y1=72, x0=0, x1=32):
    """가로로 겹쳐 댄 널"""
    y = y0
    while y < y1 - 0.5:
        s.board(x0, y, x1, min(y + 9, y1))
        y += 9


def wall(kind):
    s = Sheet(32, 72)
    siding(s)
    if rng.random() < 0.6:                    # 길이가 모자라 이어 댄 자리
        i = int(rng.integers(1, 7))
        x = rng.uniform(9, 23)
        s.dim(x, i * 9, x + 0.5, i * 9 + 9, 0.4)
        for dx in (-1.2, 1.7):
            s.dot(x + dx, i * 9 + 4.5, 0.5, (72, 70, 70))
    if kind == "window":
        s.board(5, 13, 27, 16.5, (150, 112, 72)); s.board(4, 41, 28, 45, (150, 112, 72))
        s.board(5, 16, 8, 42, (158, 120, 78), False); s.board(24, 16, 27, 42, (158, 120, 78), False)
        s.dim(8, 16.5, 24, 18, 0.6)
        s.hole(8, 16.5, 24, 41)
    return s


def studs():
    """안쪽에서 본 벽: 널의 뒷면과 기둥, 가로대"""
    s = Sheet(32, 72)
    siding(s)
    s.c *= 0.74
    s.board(0, 0, 32, 5, (168, 128, 84)); s.board(0, 66, 32, 72, (150, 114, 76))
    for x in (0, 28):
        s.board(x, 4, x + 4, 67, (178, 138, 92), False)
    s.dim(4, 5, 5.2, 66, 0.72)
    s.line(5, 63, 27, 8, 1.7, (170, 130, 86))
    return s


def leaf():
    """문짝: 세로 널에 Z자 보강목"""
    s = Sheet(21, 62)
    for i in range(5):
        s.board(i * 4.2, 0, i * 4.2 + 4.2, 62, PINE[(i * 2 + 1) % 5], False, False)
    s.line(3, 50, 18, 13, 1.6, (150, 112, 72))
    s.board(0.6, 8, 20.4, 12.5, (156, 118, 76)); s.board(0.6, 48, 20.4, 52.5, (156, 118, 76))
    for y in (10.2, 50.2):                    # 경첩
        s.line(0.4, y, 6.5, y, 0.8, (58, 58, 62), False)
    s.dot(17.6, 33, 1.3, (44, 44, 48)); s.dot(17.3, 32.6, 0.45, (170, 170, 176))
    return s


def pickets(gate):
    w = 32 if not gate else 21
    s = Sheet(w, 32)
    for y in (9.5, 23.5):
        s.board(0, y, w, y + 3.4, (150, 114, 76), nails=False)
    if gate:
        s.line(2, 25, 19, 11, 1.2, (146, 110, 72))
    n = 4 if not gate else 3
    for i in range(n):
        x = (i + 0.5) * w / n - 2.5
        top = rng.uniform(1.2, 3.0)
        s.board(x, top + 2.5, x + 5, 32, None, False, False, 0.8)
        for j in range(round(2.5 * N)):       # 뾰족한 끝
            k = j / (2.5 * N)
            r = np.s_[round((top + k * 2.5) * N), round((x + 2.5 - 2.5 * k) * N):round((x + 2.5 + 2.5 * k) * N)]
            s.c[r] = np.array(PINE[i % 5]) * 0.98
            s.a[r] = 1
        for y in (11.2, 25.2):
            s.dot(x + 2.5, y, 0.5, (72, 70, 70))
    return s


def plate(w, h, rows):
    """덧댄 철판: 두 장을 겹쳐 리벳으로 박았어요. 가장자리로 나무가 조금 보여요"""
    s = Sheet(w, h)
    for y0, y1, tone in rows:
        b = s.box(1.2, y0, w - 1.2, y1)
        hh, ww = s.a[b].shape
        v = 0.86 + 0.16 * noise(hh, ww, 26, 26) + 0.1 * noise(hh, ww, 1, 30)
        rust = np.clip(noise(hh, ww, 16, 7) * 1.7 - 0.95, 0, 1)[..., None] * 0.8
        s.c[b] = np.array(tone, np.float32) * v[..., None] * (1 - rust) + np.array((128, 78, 48), np.float32) * v[..., None] * rust
        s.a[b] = 1
        s.dim(1.2, y0, w - 1.2, y0 + 0.5, 1.28); s.dim(1.2, y1 - 0.7, w - 1.2, y1, 0.55); s.dim(w - 1.7, y0, w - 1.2, y1, 0.7)
        for x in np.linspace(3.2, w - 3.2, 5 if w > 24 else 3):
            for y in (y0 + 2.2, y1 - 2.4):
                s.dot(x + 0.15, y + 0.2, 0.95, (54, 56, 60)); s.dot(x, y, 0.75, (176, 180, 186))
    return s


def top(kind):
    """위에서 본 한 칸(48 x 48): 마룻널, 지붕널"""
    s = Sheet(48, 48)
    n = 6 if kind == "floor" else 4
    for i in range(n):
        y, d = i * 48 / n, 48 / n
        cut = rng.uniform(10, 38)
        for x0, x1 in ((0, cut), (cut, 48)):
            col = PINE[rng.integers(5)] if kind == "floor" else [(116, 98, 80), (104, 88, 72), (126, 108, 88)][rng.integers(3)]
            s.board(x0, y, x1, y + d, col, worn=0.35 if kind == "floor" else 0.9)
        s.dim(cut, y, cut + 0.5, y + d, 0.45)
    if kind == "roof":                        # 역청을 바른 이음매
        for i in range(1, n):
            s.line(0, i * 12, 48, i * 12, 0.9, (46, 44, 44), False)
    return s


def flats():
    out = {}
    for i in range(4):
        out[f"own_wall_{i}"] = wall("wall")
    for i in range(2):
        out[f"own_window_{i}"], out[f"own_studs_{i}"], out[f"own_rail_{i}"] = wall("window"), studs(), pickets(False)
        out[f"own_plate_{i}"] = plate(32, 72, [(5, 37, (138, 144, 150)), (34, 68, (124, 130, 138))])
    out["own_leaf"], out["own_gate"], out["own_leafplate"] = leaf(), pickets(True), plate(21, 62, [(4, 32, (138, 144, 150)), (30, 58, (126, 132, 140))])
    for i in range(3):
        out[f"own_floor_{i}"], out[f"own_roof_{i}"] = top("floor"), top("roof")
    return {k: v.done() for k, v in out.items()}


if __name__ == "__main__":
    shots, out = sys.argv[1:3]
    things = flats()
    for path in sorted(glob.glob(shots + "/o_*.png")):
        things.update(prop(path))
    WIDE, GAP = 2048, 4
    spots, x, y, tall = {}, GAP, GAP, 0
    for name in sorted(things, key=lambda k: (-things[k][0].shape[0], k)):
        h, w = things[name][0].shape[:2]
        if x + w + GAP > WIDE:
            x, y, tall = GAP, y + tall + GAP, 0
        spots[name] = (x, y)
        x, tall = x + w + GAP, max(tall, h)
    sheet = np.zeros((-(-(y + tall + GAP) // 64) * 64, WIDE, 4), np.uint8)
    book = {}
    for name, (px, py) in spots.items():
        im, ax, ay, r = things[name]
        h, w = im.shape[:2]
        sheet[py:py + h, px:px + w] = im
        book[name] = [px, py, w, h, round(float(ax), 2), round(float(ay), 2), r]
    Image.fromarray(sheet).save(out + "/own.png")
    json.dump(book, open(out + "/own.json", "w"), separators=(",", ":"))
    print(sheet.shape, len(book))
