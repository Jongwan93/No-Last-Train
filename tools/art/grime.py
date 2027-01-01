"""무너진 도시의 때: 벽에 흘러내린 물때와 벗겨진 칠, 금, 그을음, 이끼 / 길바닥의 갈라진 금, 웅덩이, 기름, 쓰레기, 낙엽.
plant.png의 맨 밑에 덧붙여요 (다시 돌리면 그 자리만 새로 만들어요). 게임에서는 scripts/grime.gd가 벽과 길에 얹어요.
  python tools/art/grime.py assets/art            (그림만 보려면 뒤에 저장할 png 이름)"""
import json, os, sys
import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage as nd


def fbm(h, w, cell, r, sx=1.0, sy=1.0, n=4):
    """0~1 잡음. sx, sy가 크면 그쪽으로 늘어져요"""
    out = np.zeros((h, w), np.float32); k = 0
    for i in range(n):
        c = max(cell / 2 ** i, 1.0)
        g = r.random((int(h / (c * sy)) + 4, int(w / (c * sx)) + 4)).astype(np.float32)
        out += nd.zoom(g, (h / (g.shape[0] - 3), w / (g.shape[1] - 3)), order=1)[:h, :w] / 2 ** i; k += 1 / 2 ** i
    out = out / k
    lo, hi = np.percentile(out, (1, 99))
    return np.clip((out - lo) / max(hi - lo, 1e-3), 0, 1)


def rgba(col, a):
    col = np.broadcast_to(np.asarray(col, np.float32), (*a.shape, 3))
    im = np.dstack([np.clip(col, 0, 255), np.clip(a, 0, 1) * 255]).astype(np.uint8)
    im[im[..., 3] == 0] = 0
    return im


def ramp(h, w):
    y, x = np.mgrid[0:h, 0:w].astype(np.float32)
    return y / h, x / w


def inset(h, w, k=0.10):
    y, x = np.mgrid[0:h, 0:w]
    e = np.minimum(np.minimum(x / w, 1 - x / w), np.minimum(y / h, 1 - y / h))
    return (1 - np.clip(e / k, 0, 1)) * 1.4


def rim(u, k=0.16):
    """양옆 끝은 옅어져서 옆 칸과 이음매가 안 보여요"""
    return np.clip(np.minimum(u, 1 - u) / k, 0, 1)


def leak(i):
    """지붕과 창턱에서 흘러내린 시커먼 물때"""
    r = np.random.default_rng(10 + i); h, w = 144, 64
    v, u = ramp(h, w)
    col = fbm(4, w, 7, r, n=3)[1]; long = 0.25 + 0.75 * fbm(4, w, 9, r, n=3)[2]
    run = np.clip((col - 0.42) * 2.6, 0, 1)[None] * np.clip((long[None] - v) * 3.2, 0, 1)
    a = (run * (0.55 + 0.45 * fbm(h, w, 10, r, 0.5, 3)) + 0.5 * np.clip(1 - v * 9, 0, 1) * fbm(h, w, 8, r)) * rim(u) * 0.78
    tone = np.array((34, 31, 24)) + np.array((34, 24, 8)) * fbm(h, w, 20, r)[..., None] * (1 if i % 2 else 0.3)
    return rgba(tone, a)


def rustrun(i):
    """못과 쇠붙이에서 번진 녹물"""
    r = np.random.default_rng(30 + i); h, w = 96, 64
    v, u = ramp(h, w); a = np.zeros((h, w), np.float32)
    for _ in range(3):
        c, wd, l = 0.2 + 0.6 * r.random(), 0.02 + 0.05 * r.random(), 0.35 + 0.6 * r.random()
        wob = c + 0.015 * np.sin(v * 9 + r.random() * 6)
        a = np.maximum(a, np.exp(-((u - wob) / (wd * (0.6 + 0.8 * v))) ** 2) * np.clip((l - v) * 2.5, 0, 1))
    return rgba((112, 58, 24), a * (0.5 + 0.5 * fbm(h, w, 7, r)) * 0.8)


def peel(i):
    """칠과 회벽이 떨어져 나가고 벽돌이 드러난 자리"""
    r = np.random.default_rng(50 + i); h, w = 46, 64; v, u = ramp(h, w)
    d = np.hypot((u - 0.5) / 0.44, (v - 0.5) / 0.42)
    n = fbm(h, w, 22, r)
    f = 1.05 - d + (n - 0.5) * 1.25 - inset(h, w, 0.08)
    a = np.clip(f * 9, 0, 1)
    y, x = np.mgrid[0:h, 0:w]; row = y // 7; bx = (x + (row % 2) * 8)
    tone = r.random(999)[(row * 17 + bx // 16 * 5) % 999]
    brick = np.array((128, 74, 54)) * (0.62 + 0.55 * tone)[..., None] * (0.8 + 0.35 * fbm(h, w, 5, r))[..., None]
    joint = (y % 7 < 1) | (bx % 16 < 1)
    c = np.where(joint[..., None], np.array((104, 96, 84)) * 0.8, brick)
    # 가장자리로 갈수록 떨어지다 만 회벽이 그늘을 드리워요
    c = c * (0.52 + 0.48 * np.clip(f * 3.2, 0, 1))[..., None]
    edge = np.clip(1 - np.abs(f) * 16, 0, 1)
    c = c * (1 - edge[..., None]) + np.array((208, 200, 184)) * edge[..., None]
    return rgba(c, a * 0.97)


def crack_lines(w, h, r, starts, length, flat=1.0, branch=0.05, width=1.0):
    q = 3; im = Image.new("L", (w * q, h * q), 0); d = ImageDraw.Draw(im)
    todo = [(p, a, length, width) for p, a in starts]
    while todo:
        (x, y), a, l, t = todo.pop()
        while l > 0:
            a += r.normal(0, 0.28); s = 2.5 + 3 * r.random()
            nx, ny = x + np.cos(a) * s, y + np.sin(a) * s * flat
            d.line((x * q, y * q, nx * q, ny * q), fill=255, width=max(1, int(t * q * (0.5 + 0.6 * r.random()))))
            x, y, l = nx, ny, l - s
            if r.random() < branch and t > 0.4:
                todo.append(((x, y), a + r.choice([-1, 1]) * (0.6 + 0.7 * r.random()), l * 0.6, t * 0.65))
    return np.asarray(im.resize((w, h), Image.LANCZOS)).astype(np.float32) / 255


def crack(i):
    r = np.random.default_rng(70 + i); w, h = 64, 128
    c = crack_lines(w, h, r, [((20 + 24 * r.random(), 2 if i % 2 else h - 2), 1.57 if i % 2 else -1.57)], 120, branch=0.10, width=1.1)
    lip = np.clip(nd.shift(c, (1, 1), order=1) - c, 0, 1)
    a = np.clip(c * 0.9 + lip * 0.35, 0, 1); col = np.where((lip > c)[..., None], np.array((214, 206, 190)), np.array((20, 18, 16)))
    return rgba(col, a * 0.85)


def soot(i):
    """불길이 창밖으로 핥고 올라간 자국"""
    r = np.random.default_rng(90 + i); h, w = 112, 64; v, u = ramp(h, w)
    wide = 0.20 + 0.24 * (1 - v)
    a = np.clip(1.15 - np.abs(u - 0.5 - 0.05 * np.sin(v * 5)) / wide, 0, 1) * np.clip(v * 2.2, 0, 1) * np.clip((1 - v) * 12, 0, 1)
    return rgba((14, 12, 11), a ** 1.2 * (0.55 + 0.5 * fbm(h, w, 14, r)) * 0.92)


def moss(i):
    """벽 밑의 흙탕과 이끼"""
    r = np.random.default_rng(110 + i); h, w = 56, 64; v, u = ramp(h, w)
    top = 0.25 + 0.55 * fbm(4, w, 16, r)[1]
    wrap = np.clip(np.minimum(u, 1 - u) * 5, 0, 1); top = 0.52 * (1 - wrap[0]) + top * wrap[0]
    a = np.clip((v - top[None]) * 2.4, 0, 1) * (0.45 + 0.55 * fbm(h, w, 6, r))
    k = np.clip(fbm(h, w, 12, r) * 3 - 1.2, 0, 1)[..., None]
    return rgba(np.array((58, 49, 36)) * (1 - k) + np.array((62, 74, 34)) * k, a * 0.86)


# ------------------------------------------------ 길바닥 (납작하게 눕힌 그림, 한 칸 = 128 x 64)
def road_crack(i):
    """거북 등처럼 갈라진 아스팔트"""
    r = np.random.default_rng(130 + i); w, h = 192, 96
    if i < 3:
        n = 46 + 14 * i; p = r.random((n, 2)) * (w, h * 2)
        y, x = np.mgrid[0:h, 0:w]; q = np.stack([x, y * 2], -1).astype(np.float32)
        d = np.sort(np.hypot(q[..., None, 0] - p[:, 0], q[..., None, 1] - p[:, 1]), -1)
        c = np.clip(1.15 - (d[..., 1] - d[..., 0]) * 0.72, 0, 1) * (0.35 + 0.65 * fbm(h, w, 14, r))
        m = np.clip(1.15 - np.hypot((x / w - 0.5) / 0.48, (y / h - 0.5) / 0.46) + (fbm(h, w, 30, r) - 0.5) * 1.1, 0, 1)
        sink = m * 0.16; a = np.clip(c * np.clip(m * 2.0, 0, 1) * 0.72 + sink, 0, 1)
        return rgba((17, 17, 18), a)
    c = crack_lines(w, h, r, [((6, h * (0.2 + 0.6 * r.random())), r.normal(0, 0.4)), ((w * 0.5, h * 0.5), r.random() * 6.28)], 210, 0.5, 0.06, 1.2)
    weeds = np.clip(nd.gaussian_filter(c, 1.4) * 2.2, 0, 1) * (fbm(h, w, 16, r) > 0.66)
    col = np.where((weeds > c * 0.7)[..., None], np.array((66, 78, 34)) * (0.6 + 0.8 * r.random((h, w)))[..., None], np.array((18, 18, 18)))
    return rgba(col, np.maximum(c * 0.88, weeds * 0.8))


def pothole(i):
    r = np.random.default_rng(150 + i); w, h = 112, 60; y, x = np.mgrid[0:h, 0:w]
    d = np.hypot((x / w - 0.5) / 0.5, (y / h - 0.5) / 0.5)
    f = 0.66 - d + (fbm(h, w, 18, r) - 0.5) * 0.62 - np.clip(d - 0.74, 0, 1) * 4
    a = np.clip(f * 7, 0, 1); wall = np.clip(nd.shift(f, (5, 2), order=1, cval=-1) * 4, 0, 1)
    gravel = nd.gaussian_filter(r.random((h, w)), 0.8); gravel = (gravel - gravel.min()) / np.ptp(gravel)
    c = (np.array((92, 80, 64)) * (0.45 + 0.85 * gravel)[..., None]) * (0.35 + 0.65 * wall)[..., None]
    lip = np.clip(1 - np.abs(f) * 14, 0, 1)[..., None]
    return rgba(c * (1 - lip) + np.array((132, 130, 124)) * lip * 0.9, a)


def puddle(i):
    """하늘이 비친 물웅덩이: 가장자리는 또렷하고, 둘레 땅은 젖어서 어두워요"""
    r = np.random.default_rng(170 + i); w, h = 176, 88; y, x = np.mgrid[0:h, 0:w]
    d = np.hypot((x / w - 0.5) / 0.5, (y / h - 0.5) / 0.5)
    f = 0.62 - d + (fbm(h, w, 40, r) - 0.5) * 0.85 - np.clip(d - 0.72, 0, 1) * 4     # 네모난 자리 끝에 닿기 전에 반드시 끝나요
    a = np.clip(f * 14, 0, 1); damp = np.clip((f + 0.16) * 5, 0, 1) * np.clip((1 - d) * 6, 0, 1) * 0.34
    sky = np.clip(1.15 - y / h * 1.5 + (fbm(h, w, 60, r, 1.6, 1.0) - 0.5) * 0.7, 0, 1)                          # 위쪽일수록 하늘이 밝게 비쳐요
    c = np.array((24, 30, 34)) * (1 - sky)[..., None] + np.array((126, 138, 142)) * sky[..., None]
    far = np.clip(1 - np.abs(f - 0.05) * 22, 0, 1)[..., None]                                                   # 먼 쪽 턱은 그늘, 가까운 쪽 물가는 반짝임
    up = (y < h * 0.5)[..., None]
    c = c * (1 - 0.65 * far * up) + np.array((18, 18, 18)) * 0.65 * far * up
    c = c * (1 - 0.5 * far * ~up) + np.array((176, 184, 182)) * 0.5 * far * ~up
    c = np.where((a > 0.5)[..., None], c, np.array((20, 19, 18)))
    return rgba(c, np.maximum(a * 0.88, damp))


def oil(i):
    r = np.random.default_rng(190 + i); w, h = 128, 64; y, x = np.mgrid[0:h, 0:w]
    f = 1 - np.hypot((x / w - 0.5) / 0.40, (y / h - 0.5) / 0.38) + (fbm(h, w, 26, r) - 0.5) * 1.1
    drops = np.zeros((h, w))
    for _ in range(16):
        cx, cy, s = r.normal(64, 32), r.normal(32, 15), 1 + 3 * r.random()
        drops = np.maximum(drops, np.clip(1.4 - np.hypot(x - cx, (y - cy) * 2) / s, 0, 1))
    return rgba((16, 15, 14), np.clip(np.clip(f * 2.4, 0, 1) * (0.5 + 0.4 * fbm(h, w, 12, r)) + drops * 0.5, 0, 0.82))


TRASH = [(186, 181, 168), (160, 153, 138), (196, 192, 182), (132, 114, 90), (128, 110, 84), (92, 98, 102), (118, 62, 50), (72, 86, 98), (150, 130, 84), (70, 72, 70), (52, 54, 52)]


def litter(i):
    """종이, 깡통, 비닐, 골판지, 깨진 벽돌"""
    r = np.random.default_rng(210 + i); q = 4; w, h = 128, 72
    im = Image.new("RGBA", (w * q, h * q), (0, 0, 0, 0)); d = ImageDraw.Draw(im); sh = Image.new("L", im.size, 0); e = ImageDraw.Draw(sh)
    for _ in range(9 + i % 3 * 7):
        x, y = np.clip(r.normal(64, 27), 10, 118), np.clip(r.normal(36, 14), 9, 62); a = r.random() * 6.28; c = np.array(TRASH[r.integers(len(TRASH))]) * (0.55 + 0.4 * r.random())
        kind = r.random(); s, t = (2.5 + 4.5 * r.random(), 1.8 + 3 * r.random()) if kind < 0.75 else (1.6 + r.random(), 0.9)
        pts = []
        for k in range(4 if kind < 0.5 else 7):
            b = a + k / (4 if kind < 0.5 else 7) * 6.283 + (0 if kind < 0.5 else r.normal(0, 0.25)); m = 1 if kind < 0.5 else 0.6 + 0.6 * r.random()
            pts.append((x + np.cos(b) * s * m, y + np.sin(b) * s * 0.55 * m))
        e.polygon([((px + 1.0) * q, (py + 1.1) * q) for px, py in pts], fill=150)
        d.polygon([(px * q, py * q) for px, py in pts], fill=tuple(int(v) for v in c) + (255,))
        d.line([(px * q, py * q) for px, py in pts[:3]], fill=tuple(int(min(255, v * 1.3)) for v in c) + (255,), width=2)
        if kind < 0.5 and s > 4:
            for k in range(3):
                f = 0.3 + 0.2 * k; d.line([((pts[0][0] * (1 - f) + pts[3][0] * f) * q, (pts[0][1] * (1 - f) + pts[3][1] * f) * q), ((pts[1][0] * (1 - f) + pts[2][0] * f) * q, (pts[1][1] * (1 - f) + pts[2][1] * f) * q)], fill=tuple(int(v * 0.6) for v in c) + (255,), width=2)
    a = np.asarray(im.resize((w, h), Image.LANCZOS)).astype(np.float32); s = np.asarray(sh.resize((w, h), Image.LANCZOS)).astype(np.float32) / 255 * 0.7
    al = a[..., 3] / 255; out = al + s * (1 - al)
    return rgba(a[..., :3] * (al / np.maximum(out, 1e-3))[..., None], out)


def rubble(i):
    """떨어져 나온 콘크리트와 벽돌 조각, 흙먼지"""
    r = np.random.default_rng(230 + i); q = 4; w, h = 160, 92
    im = Image.new("RGBA", (w * q, h * q), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
    yy, xx = np.mgrid[0:h, 0:w]; dust = np.clip(1 - np.hypot((xx / w - 0.5) / 0.48, (yy / h - 0.55) / 0.42) + (fbm(h, w, 24, r) - 0.5), 0, 1) * 0.6
    rocks = sorted([(np.clip(r.normal(80, 30), 14, 146), np.clip(r.normal(54, 13), 24, 82), 1.4 + 8 * r.random() ** 3.2) for _ in range(90)], key=lambda v: v[1])
    for x, y, s in rocks:
        base = np.array((126, 74, 54) if r.random() < 0.34 else (142, 138, 128)) * (0.7 + 0.4 * r.random())
        n = r.integers(5, 8); t = np.sort(r.random(n)) * 6.283; rr = s * (0.7 + 0.5 * r.random(n)); up = s * 0.75
        top = [((x + np.cos(k) * m) * q, (y - up + np.sin(k) * m * 0.55) * q) for k, m in zip(t, rr)]
        low = [(px, py + up * q) for px, py in top]
        d.polygon([(px + s * 0.5 * q, py + s * 0.25 * q) for px, py in low], fill=(12, 11, 10, 120))
        for k in range(n):
            a, b = top[k], top[(k + 1) % n]; lit = 0.34 + 0.34 * max(0.0, -(b[1] - a[1]) * 0 + (1 if (a[0] + b[0]) / 2 < x * q else 0))
            d.polygon([a, b, low[(k + 1) % n], low[k]], fill=tuple(int(v * lit) for v in base) + (255,))
        d.polygon(top, fill=tuple(int(min(255, v * 1.12)) for v in base) + (255,))
    a = np.asarray(im.resize((w, h), Image.LANCZOS)).astype(np.float32); al = a[..., 3] / 255; out = al + dust * (1 - al)
    c = (a[..., :3] * al[..., None] + np.array((112, 102, 86)) * (dust * (1 - al))[..., None]) / np.maximum(out, 1e-3)[..., None]
    return rgba(c, out)


def leaves(i):
    r = np.random.default_rng(250 + i); q = 4; w, h = 144, 80
    im = Image.new("RGBA", (w * q, h * q), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
    for _ in range(150):
        x, y = r.normal(72, 24) + r.normal(0, 9) * (i - 1), r.normal(40, 11); a = r.random() * 6.28; l = 1.0 + 1.5 * r.random(); c = np.array([(112, 82, 44), (92, 64, 34), (134, 104, 54), (84, 84, 42), (70, 48, 30)][r.integers(5)]) * (0.6 + 0.6 * r.random())
        dx, dy = np.cos(a) * l, np.sin(a) * l * 0.6; nx, ny = -np.sin(a) * l * 0.5, np.cos(a) * l * 0.3
        d.polygon([((x - dx + .5) * q, (y - dy + .6) * q), ((x + nx + .5) * q, (y + ny + .6) * q), ((x + dx + .5) * q, (y + dy + .6) * q), ((x - nx + .5) * q, (y - ny + .6) * q)], fill=(12, 10, 8, 110))
        d.polygon([((x - dx) * q, (y - dy) * q), ((x + nx) * q, (y + ny) * q), ((x + dx) * q, (y + dy) * q), ((x - nx) * q, (y - ny) * q)], fill=tuple(int(min(v, 255)) for v in c) + (255,))
    a = np.asarray(im.resize((w, h), Image.LANCZOS)).astype(np.float32)
    return rgba(a[..., :3], a[..., 3] / 255)


WALL = {"leak": (leak, 6), "rustrun": (rustrun, 3), "peel": (peel, 5), "crack": (crack, 5), "soot": (soot, 2), "moss": (moss, 4)}
ROAD = {"rcrack": (road_crack, 7), "hole": (pothole, 3), "puddle": (puddle, 4), "oil": (oil, 3), "litter": (litter, 6), "rubble": (rubble, 4), "leaves": (leaves, 3)}


def all_of():
    out = {}
    for d, flat in ((WALL, True), (ROAD, False)):
        for k, (f, n) in d.items():
            for i in range(n):
                im = f(i); h, w = im.shape[:2]
                out[f"g_{k}{i}"] = (im, 0 if flat else w / 2, 0 if flat else h / 2, 2)
    return out


if __name__ == "__main__":
    out = sys.argv[1]; things = all_of(); W = 4096; x = y = tall = 0; spots = {}
    for n, (im, *_) in sorted(things.items(), key=lambda t: -t[1][0].shape[0]):
        h, w = im.shape[:2]
        if x + w + 8 > W:
            x, y, tall = 0, y + tall, 0
        spots[n] = (x + 4, y + 4); x += w + 8; tall = max(tall, h + 8)
    strip = np.zeros((-(-(y + tall) // 64) * 64, W, 4), np.uint8)
    for n, (px, py) in spots.items():
        im = things[n][0]; strip[py:py + im.shape[0], px:px + im.shape[1]] = im
    if len(sys.argv) > 2:
        back = Image.new("RGB", (W, strip.shape[0]), (128, 126, 120)); k = Image.fromarray(strip); back.paste(k, (0, 0), k); back.crop((0, 0, W, strip.shape[0])).save(sys.argv[2]); sys.exit()
    book = json.load(open(out + "/plant.json", encoding="utf8")); sheet = np.asarray(Image.open(out + "/plant.png").convert("RGBA"))
    top = book.pop("g_top", sheet.shape[0]) if "g_top" in book else sheet.shape[0]
    mine = [v[1] for k, v in book.items() if k.startswith("g_")]
    if mine:
        top = min(mine) - 4                             # 전에 덧붙인 자리부터 다시
    book = {k: v for k, v in book.items() if not k.startswith("g_")}
    for n, (px, py) in spots.items():
        im, ax, ay, r = things[n]; book[n] = [px, py + top, im.shape[1], im.shape[0], ax, ay, r]
    Image.fromarray(np.concatenate([sheet[:top], strip])).save(out + "/plant.png.tmp", "PNG", compress_level=6); os.replace(out + "/plant.png.tmp", out + "/plant.png")
    json.dump(book, open(out + "/plant.json", "w"), separators=(",", ":")); print(len(things), "가지", top, strip.shape)
