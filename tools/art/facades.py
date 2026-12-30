"""건물 바깥벽 그림. 한 칸(가로 32) x 한 층(땅 층 72, 위층 54)짜리 조각을 재질마다 그려요.
단위는 게임의 픽셀이고, Q배로 크게 그린 뒤 R배로 줄여요. 벽은 반듯한 네모로 저장하고 게임이 기울여서 입혀요.
이름: fac_<모양>_<g 땅 층 | u 위층>_<창문 상태>   상태: 0 1 2 어두운 유리(블라인드, 커튼), 3 불빛, 4 깨짐, 5 판자"""
from multiprocessing import Pool

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont
from scipy import ndimage as nd

Q, R = 8, 2
W, GH, UH = 32, 72, 54
FONT = "C:/Windows/Fonts/malgunbd.ttf"


def noise(h, w, cell, seed):
    r = np.random.default_rng(seed)
    g = r.random((max(1, round(h / cell)), max(1, round(w / cell))))
    gh, gw = g.shape
    y, x = np.arange(h) * gh / h, np.arange(w) * gw / w
    yi, xi = y.astype(int), x.astype(int)
    fy, fx = (y - yi)[:, None], (x - xi)[None]
    fy, fx = fy * fy * (3 - 2 * fy), fx * fx * (3 - 2 * fx)
    a, b = g[yi][:, xi], g[yi][:, (xi + 1) % gw]
    c, d = g[(yi + 1) % gh][:, xi], g[(yi + 1) % gh][:, (xi + 1) % gw]
    return (a * (1 - fx) + b * fx) * (1 - fy) + (c * (1 - fx) + d * fx) * fy


def rgb(s):
    return np.array([int(s[i:i + 2], 16) for i in (0, 2, 4)], np.float32)


class Face:
    """그림판 하나. 좌표는 왼쪽 위가 (0, 0)이고 아래로 갈수록 y가 커져요."""

    def __init__(s, w=W, h=UH, base=None, seed=1, clear=False):
        s.w, s.h, s.seed = w, h, seed
        s.a = np.zeros((h * Q, w * Q, 4), np.float32)
        if base is not None:
            s.a[..., :3] = rgb(base)
            s.a[..., 3] = 255
        elif not clear:
            s.a[..., 3] = 255

    def box(s, x0, y0, x1, y1):
        return (slice(max(0, round(y0 * Q)), max(0, round(y1 * Q))), slice(max(0, round(x0 * Q)), max(0, round(x1 * Q))))

    def rect(s, x0, y0, x1, y1, col, a=1.0):
        b = s.box(x0, y0, x1, y1)
        col = rgb(col) if isinstance(col, str) else np.asarray(col, np.float32)
        s.a[b][..., :3] = s.a[b][..., :3] * (1 - a) + col * a
        if a >= 1:
            s.a[b][..., 3] = 255

    def shade(s, x0, y0, x1, y1, k0, k1=None, down=True):
        """k0배에서 k1배로 어둡게 (아래로 또는 옆으로)"""
        b = s.box(x0, y0, x1, y1)
        h, w = s.a[b].shape[:2]
        if h == 0 or w == 0:
            return
        k1 = k0 if k1 is None else k1
        k = np.linspace(k0, k1, h)[:, None, None] if down else np.linspace(k0, k1, w)[None, :, None]
        s.a[b][..., :3] *= k

    def poly(s, pts, col, a=255):
        im = Image.new("L", (s.w * Q, s.h * Q), 0)
        ImageDraw.Draw(im).polygon([(x * Q, y * Q) for x, y in pts], fill=a)
        m = np.asarray(im, np.float32)[..., None] / 255
        s.a[..., :3] = s.a[..., :3] * (1 - m) + rgb(col) * m
        s.a[..., 3] = np.maximum(s.a[..., 3], m[..., 0] * 255)

    def speckle(s, k, cell=1.0, seed=0):
        h, w = s.a.shape[:2]
        n = noise(h, w, cell * Q, s.seed * 31 + seed) - 0.5
        s.a[..., :3] *= (1 + n * k)[..., None]

    def bricks(s, col, x0=0, y0=0, x1=W, y1=None, bw=4.0, bh=1.5, joint="b3aca0", vary=0.2):
        y1 = s.h if y1 is None else y1
        b = s.box(x0, y0, x1, y1)
        h, w = s.a[b].shape[:2]
        y, x = np.mgrid[0:h, 0:w] / Q
        row = (y // bh).astype(int)
        cx = ((x + (row % 2) * bw / 2) % W // bw).astype(int)
        r = np.random.default_rng(s.seed * 7 + 3).random(4096)
        k = 1 + (r[(row * 23 + cx * 7) % 4096] - 0.5) * 2 * vary
        c = rgb(col)[None, None] * k[..., None]
        c[..., 2] *= (1 + (r[(row * 11 + cx * 29 + 5) % 4096] - 0.5) * 0.12)
        fy, fx = y % bh, (x + (row % 2) * bw / 2) % bw
        gap = (fy < 0.22) | (fx < 0.22)
        c = np.where(gap[..., None], rgb(col) * 0.45 + rgb(joint) * 0.32, c)
        c *= np.where((fy > bh - 0.25) & ~gap, 0.86, 1.0)[..., None]
        s.a[b][..., :3] = c
        s.a[b][..., 3] = 255

    def glass(s, x0, y0, x1, y1, st, tone="33474f", seed=0, sky=0.55):
        """유리: 위쪽에 하늘이 비치고, 안에는 블라인드나 커튼, 불 켜진 방이 보여요"""
        b = s.box(x0, y0, x1, y1)
        h, w = s.a[b].shape[:2]
        if h == 0 or w == 0:
            return
        y, x = np.mgrid[0:h, 0:w]
        v, u = y / h, x / w
        t = rgb(tone)
        r = np.random.default_rng(seed * 13 + st + 1)
        c = t[None, None] * (0.62 + 0.25 * (1 - v))[..., None]
        if st == 1:                                    # 블라인드
            drop = 0.55 + 0.4 * r.random()
            slat = (y / Q % 1.3) / 1.3
            c = np.where((v < drop)[..., None], (rgb("9aa3a6") * 0.62)[None, None] * (0.72 + 0.4 * slat)[..., None], c)
        elif st == 2:                                  # 커튼
            fold = 0.8 + 0.2 * np.sin(x / Q * 4.2)
            side = (u < 0.3 + 0.05 * np.sin(v * 5)) | (u > 0.74 - 0.04 * np.sin(v * 4))
            c = np.where(side[..., None], (rgb("b5aa98") * 0.6)[None, None] * fold[..., None], c)
        elif st == 3:                                  # 불 켜진 방
            warm = rgb("ffd9a0")[None, None] * (0.98 - 0.45 * v)[..., None]
            lamp = np.exp(-(((u - 0.5) * 2.2) ** 2 + ((v - 0.05) * 5) ** 2))
            c = warm * 0.86 + 60 * lamp[..., None]
            c = np.where(((v > 0.68) & (u > 0.12 + 0.3 * r.random()) & (u < 0.62 + 0.3 * r.random()))[..., None], rgb("8a6a48")[None, None], c)
        if st != 3:
            hi = rgb("b9d2de")[None, None]
            k = np.clip(1.15 - v * 1.5, 0, 1) ** 1.5 * sky * 0.62
            diag = u * 0.55 + v
            streak = np.exp(-((diag - (0.45 + 0.35 * r.random())) / 0.09) ** 2) * 0.24 + np.exp(-((diag - 1.05) / 0.045) ** 2) * 0.14
            k = np.clip(k + streak * (sky + 0.3), 0, 0.85)
            c = c * (1 - k[..., None]) + hi * k[..., None]
        s.a[b][..., :3] = np.clip(c, 0, 255)
        s.a[b][..., 3] = 255
        # 창틀이 드리운 그늘
        s.shade(x0, y0, x1, min(y1, y0 + 1.3), 0.5, 1.0)
        s.shade(x0, y0, min(x1, x0 + 0.9), y1, 0.62, 1.0, False)
        if st == 4:                                    # 깨진 구멍
            mx, my = x0 + (x1 - x0) * (0.35 + 0.3 * r.random()), y0 + (y1 - y0) * (0.4 + 0.2 * r.random())
            pts = []
            for i in range(13):
                a = i / 13 * 6.283
                far = (0.22 if i % 2 else 0.44) * (0.7 + 0.6 * r.random())
                pts.append((float(np.clip(mx + np.cos(a) * far * (x1 - x0), x0, x1)), float(np.clip(my + np.sin(a) * far * (y1 - y0), y0, y1))))
            s.poly(pts, "0b0d10")
        if st == 5:                                    # 합판으로 막은 창
            s.rect(x0 - 0.5, y0 - 0.3, x1 + 0.5, y1 + 0.3, "a98a5e")
            b = s.box(x0 - 0.5, y0 - 0.3, x1 + 0.5, y1 + 0.3)
            hh, ww = s.a[b].shape[:2]
            s.a[b][..., :3] *= (0.86 + 0.24 * nd.zoom(np.random.default_rng(seed).random((max(2, hh // 5), 3)), (hh / max(2, hh // 5), ww / 3), order=1)[:hh, :ww])[..., None]
            s.rect(x0 - 0.5, (y0 + y1) / 2 - 0.15, x1 + 0.5, (y0 + y1) / 2 + 0.15, "6d5638")

    def frame(s, x0, y0, x1, y1, col, t=0.7, cols=(), rows=()):
        """창틀과 창살. cols, rows = 살이 지나는 자리 (0~1)"""
        for r in [(x0, y0, x1, y0 + t), (x0, y1 - t, x1, y1), (x0, y0, x0 + t, y1), (x1 - t, y0, x1, y1)]:
            s.rect(*r, col)
        for c in cols:
            x = x0 + (x1 - x0) * c
            s.rect(x - t / 2, y0, x + t / 2, y1, col)
        for c in rows:
            y = y0 + (y1 - y0) * c
            s.rect(x0, y - t / 2, x1, y + t / 2, col)
        s.shade(x0, y1 - t * 0.45, x1, y1, 0.72)

    def window(s, x0, y0, x1, y1, st, col="2b2f33", t=0.7, cols=(), rows=(), tone="33474f", sky=0.55, sill=None, lintel=None):
        s.shade(x0 - 0.6, y0 - 0.6, x1 + 0.6, y1 + 0.6, 0.8)
        s.glass(x0, y0, x1, y1, st, tone, s.seed + round(x0 * 3 + y0), sky)
        if st != 5:
            s.frame(x0, y0, x1, y1, col, t, cols, rows)
        if sill:
            s.rect(x0 - 1.0, y1, x1 + 1.0, y1 + 1.5, sill)
            s.shade(x0 - 1.0, y1 + 1.1, x1 + 1.0, y1 + 1.5, 0.7)
            s.shade(x0 - 1.0, y1 + 1.5, x1 + 1.0, y1 + 3.2, 0.78, 1.0)
        if lintel:
            s.rect(x0 - 1.0, y0 - 2.0, x1 + 1.0, y0, lintel)
            s.shade(x0 - 1.0, y0 - 0.4, x1 + 1.0, y0, 0.75)

    def out(s):
        k = Q // R
        h, w = s.h * R, s.w * R
        a = s.a.reshape(h, k, w, k, 4)
        al = a[..., 3:].mean((1, 3))
        c = (a[..., :3] * a[..., 3:]).sum((1, 3)) / np.maximum(a[..., 3:].sum((1, 3)), 1e-3)
        return np.dstack([np.clip(c, 0, 255), al]).astype(np.uint8)


# ------------------------------------------------------------ 벽 재질
def plain(f, k=0.05):
    f.speckle(k, 0.35, 1)
    f.speckle(k * 1.2, 9, 2)


def ground_line(f):
    """땅과 맞닿은 곳: 돌 띠와 옅은 그늘"""
    f.shade(0, f.h - 5, f.w, f.h, 1.0, 0.72)


def concrete(f, col, joint_x=(0,), joint_y=(0,)):
    f.rect(0, 0, W, f.h, col)
    plain(f)
    for x in joint_x:
        f.shade(x, 0, x + 0.3, f.h, 0.72)
        f.shade(x + 0.3, 0, x + 0.6, f.h, 1.08)
    for y in joint_y:
        f.shade(0, y, W, y + 0.35, 0.7)
        f.shade(0, y + 0.35, W, y + 0.7, 1.08)


# 모양마다 그리는 함수: (그림판, 땅 층인지, 창문 상태)
def glassblue(f, g, st, tone="3f6f8c", line="c3ccd1", sky=0.8):
    f.glass(0, 0, W, f.h, st if st != 5 else 0, tone, f.seed, sky)
    f.rect(0, f.h - 7, W, f.h - 0.9, [c * 0.62 for c in rgb(tone)])
    f.shade(0, f.h - 7, W, f.h - 0.9, 1.12, 0.92)
    f.rect(0, f.h - 0.9, W, f.h, line); f.rect(0, f.h - 7.5, W, f.h - 7, line)
    for x in (0, 16):
        f.rect(x, 0, x + 0.7, f.h, line)
        f.shade(x + 0.7, 0, x + 1.6, f.h, 0.7, 1.0, False)
    if g:
        lobby(f, st, line, tone)


def glassdark(f, g, st):
    glassblue(f, False, st, "2a333b", "4a5157", 0.42)
    for x in (0, 8, 16, 24):
        f.rect(x, 0, x + 1.1, f.h, "1f2428"); f.rect(x, 0, x + 0.35, f.h, "5d666c")
    if g:
        lobby(f, st, "2a2e32", "3b4a52")


def glassgreen(f, g, st):
    f.glass(0, 0, W, f.h, st, "3f655f", f.seed, 0.7)
    f.rect(0, f.h - 14, W, f.h, "dfe3e2"); plain(f, 0.03)
    f.shade(0, f.h - 1.2, W, f.h, 0.7); f.shade(0, f.h - 14, W, f.h - 13.4, 1.05)
    f.shade(0, 0, W, 2.5, 0.5, 1.0)
    for x in (0, 10.7, 21.3):
        f.rect(x, 0, x + 0.6, f.h - 14, "8d9896")
    if g:
        lobby(f, st, "dfe3e2", "46645f")


def lobby(f, st, line, tone):
    """유리 건물의 1층: 높은 로비 유리와 돌 받침"""
    f.glass(0, 6, W, f.h, 0 if st == 5 else st, tone, f.seed + 5, 0.4)
    f.rect(0, 0, W, 6, line); f.shade(0, 5, W, 6, 0.6); f.shade(0, 6, W, 10, 0.45, 1.0)
    for x in (0, 16):
        f.rect(x, 6, x + 1.0, f.h, "2c3034")
    f.rect(0, 40, W, 40.7, "2c3034")
    f.rect(0, f.h - 3.5, W, f.h, "5c6165"); f.shade(0, f.h - 3.5, W, f.h - 3, 1.2)
    if st == 5:
        f.glass(2, 12, 30, f.h - 4, 5)


def panel(f, g, st, col="cfd2d1", frame="363b40"):
    """밝은 금속판과 가로로 긴 창"""
    concrete(f, col, (0, 16), (0, 27) if not g else (0, 30))
    f.shade(0, f.h - 0.8, W, f.h, 0.8)
    if g:
        storefront(f, st, "33383d")
    else:
        f.window(0, 14, W, 38, st, frame, 0.8, (0.25, 0.5, 0.75), (), "3a4f5a", 0.6)


def concretewin(f, g, st):
    concrete(f, "b4b3ae", (0,), (0,))
    for y in (13.5, 27, 40.5):
        f.shade(0, y, W, y + 0.2, 0.86)
    if g:
        storefront(f, st, "2f3336")
    else:
        f.window(4, 10, 28, 42, st, "24282b", 0.8, (0.62,), (), "33464f", 0.55)


def brickface(col, stone, joint="b3aca0"):
    def draw(f, g, st):
        f.bricks(col, joint=joint)
        plain(f, 0.05)
        if g:
            f.rect(0, 0, W, 5, stone); f.shade(0, 4.2, W, 5, 0.65); f.shade(0, 5, W, 8, 0.6, 1.0)
            storefront(f, st, "1f2326", 8)
        else:
            f.window(6.5, 9, 25.5, 42, st, "1f2225", 0.8, (0.5,), (0.42,), "35474f", 0.6, stone, stone)
            f.shade(0, f.h - 0.6, W, f.h, 0.82)
    return draw


def limestone(f, g, st):
    concrete(f, "cdc2aa", (0,), (0, 13.5, 27, 40.5))
    f.rect(0, 0, 4.5, f.h, "d8ceb8"); f.shade(4.5, 0, 6, f.h, 0.68, 1.0, False); f.shade(0, 0, 0.5, f.h, 1.12)
    if g:
        f.rect(0, 0, W, 7, "d8ceb8"); f.shade(0, 6, W, 7, 0.6); f.shade(0, 7, W, 11, 0.55, 1.0)
        storefront(f, st, "3a3128", 10)
    else:
        for x in (8, 20.5):
            f.window(x, 10, x + 8.5, 43, st, "3b342b", 0.7, (), (0.5,), "38474c", 0.5, "ded5c0")
        f.rect(4.5, 48, W, 51, "c0b499"); f.shade(4.5, 50.4, W, 51, 0.7)


def whitemodern(f, g, st):
    concrete(f, "e6e6e2", (0,), (0,))
    if g:
        storefront(f, st, "2a2d30")
    else:
        x = 3 if f.seed % 2 else 13
        f.window(x, 7, x + 16, 46, st, "2b2f32", 0.7, (0.5,), (), "3a4c55", 0.6)
        f.rect(x + 16.5, 7, x + 18.2, 46, "b98a5a"); f.shade(x + 16.5, 7, x + 17, 46, 0.8)


def danji(f, g, st):
    """한국 아파트: 넓은 베란다 창과 하얀 벽"""
    concrete(f, "e9e6dd", (), (0,))
    f.shade(0, 0, W, 1.2, 0.78)
    y0 = 20 if g else 7
    f.window(1.5, y0, 30.5, y0 + 32, st, "e8eaea", 0.8, (0.25, 0.5, 0.75), (), "3d5560", 0.6)
    f.rect(1.5, y0 + 18, 30.5, y0 + 18.8, "cfd4d5")
    for x in np.arange(2.5, 30, 1.9):
        f.rect(x, y0 + 18.8, x + 0.35, y0 + 32, "dfe3e4", 0.75)
    f.rect(1, y0 + 32, 31, y0 + 34.5, "f1efe8"); f.shade(1, y0 + 34, 31, y0 + 34.5, 0.7); f.shade(0, y0 + 34.5, W, y0 + 37, 0.8, 1.0)
    if g:
        f.rect(0, 58, W, 72, "9b958a"); f.shade(0, 58, W, 58.6, 1.2); plain(f, 0.03); ground_line(f)


def officetel(f, g, st):
    concrete(f, "8f959a", (0, 21), (0,))
    if g:
        storefront(f, st, "24282b")
    else:
        f.window(2, 5, 19, 47, st, "1f2326", 0.7, (0.5,), (0.72,), "36505c", 0.65)
        f.rect(22.5, 5, 30.5, 47, "6f767b")
        for y in np.arange(6, 46, 1.5):
            f.shade(22.5, y, 30.5, y + 0.6, 0.72)


def metal(f, g, st):
    f.rect(0, 0, W, f.h, "b7bdc0")
    for x in np.arange(0, W, 2.0):
        f.shade(x, 0, x + 0.9, f.h, 0.86, 0.98, False); f.shade(x + 1.5, 0, x + 2.0, f.h, 1.08)
    plain(f, 0.05)
    if g:
        f.rect(0, 60, W, 72, "8f9396"); plain(f, 0.02); ground_line(f)
    if st in (3, 4) or f.seed % 3 == 0:
        f.window(4, 10, 28, 20, st, "e4e7e8", 0.7, (0.33, 0.66), (), "3d525c", 0.6)


def siding(f, g, st):
    f.rect(0, 0, W, f.h, "ffffff")
    for y in np.arange(0, f.h, 3.0):
        f.shade(0, y, W, y + 0.5, 0.7); f.shade(0, y + 0.5, W, y + 3.0, 1.0, 0.93)
    plain(f, 0.03)
    if g:
        f.rect(0, 66, W, 72, "8d8a84"); f.shade(0, 66, W, 66.5, 0.6); ground_line(f)
    if f.seed % 2:
        y0 = 18 if g else 10
        f.rect(6, y0 - 2, 26, y0 + 32, "fbfbf8")
        f.window(8, y0, 24, y0 + 29, st, "f4f4f0", 0.8, (0.5,), (0.5,), "3a4c55", 0.6)
        f.shade(6, y0 + 31, 26, y0 + 32, 0.75); f.shade(6, y0 + 32, 26, y0 + 34, 0.8, 1.0)


def villa(f, g, st):
    """한국 빌라: 밝은 벽돌과 난간 달린 발코니"""
    f.bricks("b98f73", bw=5.0, bh=1.7, vary=0.1); plain(f, 0.04)
    f.rect(0, 0, W, 2.5, "d9d4c8"); f.shade(0, 2.0, W, 2.5, 0.7)
    if g:
        f.rect(0, 50, W, 72, "a39d92"); plain(f, 0.02); ground_line(f)
        f.window(7, 18, 25, 42, st, "e6e8e8", 0.8, (0.5,), (), "394b54", 0.55, "d9d4c8")
    else:
        f.window(4, 9, 28, 44, st, "e6e8e8", 0.8, (0.5,), (), "394b54", 0.55)
        f.rect(3, 29, 29, 30, "3a3f43"); f.rect(3, 45, 29, 47, "d9d4c8")
        for x in np.arange(3.5, 29, 2.0):
            f.rect(x, 30, x + 0.45, 45, "3a3f43")


def hotel(f, g, st):
    concrete(f, "d9cdb6", (0,), (0,))
    if g:
        lobby(f, st, "8a6b45", "4a4a44")
        return
    f.rect(0, 0, 2, f.h, "8a6b45")
    f.window(7, 8, 27, 45, st, "4b3d2e", 0.8, (0.5,), (), "3a464b", 0.5)
    f.rect(6, 45, 28, 47, "efe6d2"); f.shade(6, 46.5, 28, 47, 0.7)


def motel(f, g, st):
    f.rect(0, 0, W, f.h, "4d4458"); plain(f, 0.05)
    f.shade(0, 0, W, 0.4, 0.7)
    if g:
        lobby(f, st, "c6527e", "463b52")
    else:
        f.window(9, 13, 23, 36, st, "b8a9c9", 0.7, (0.5,), (), "3b3348", 0.4)
    f.rect(0, f.h - 1.6, W, f.h - 0.6, "ff6fae"); f.rect(0, f.h - 1.25, W, f.h - 0.95, "ffe3f0")
    f.rect(0, 0, 0.9, f.h, "56c8e8"); f.rect(0.3, 0, 0.6, f.h, "e2fbff")


def hospital(f, g, st):
    concrete(f, "f0f2f2", (0, 16), (0,))
    if g:
        lobby(f, st, "2f7fa8", "456a7a")
        return
    f.window(0, 11, W, 36, st, "dfe6e8", 0.8, (0.25, 0.5, 0.75), (), "3d6478", 0.7)
    f.rect(0, 46, W, 49, "3f93bb"); f.shade(0, 48.6, W, 49, 0.7)


def school(f, g, st):
    f.bricks("cbb08a", bw=5, bh=1.7, vary=0.07, joint="ddd0b8"); plain(f, 0.03)
    y0 = 20 if g else 9
    f.window(1.5, y0, 30.5, y0 + 27, st, "eef0f0", 0.8, (0.25, 0.5, 0.75), (0.7,), "3c5560", 0.6, "ece6d8")
    f.rect(0, f.h - 8, W, f.h - 4, "5f9a78" if not g else "a89878"); f.shade(0, f.h - 4.5, W, f.h - 4, 0.75)
    if g:
        ground_line(f)


def department(f, g, st):
    """백화점: 창 없는 돌벽에 세로로 켜진 조명 줄"""
    if g:
        concrete(f, "e2ddd2", (0,), (0,))
        lobby(f, 3 if st == 3 else 1, "c9a56a", "5a5246")
        return
    concrete(f, "e2ddd2", (0, 16), (0, 27))
    for x in (6, 22):
        f.rect(x, 0, x + 3, f.h, "b9b2a4"); f.shade(x, 0, x + 0.5, f.h, 0.7)
        f.rect(x + 1.2, 0, x + 1.8, f.h, "ffe9b8" if st == 3 else "d8c79c")


def culture(f, g, st):
    """박물관, 관공서: 돌벽과 깊은 세로 창"""
    concrete(f, "d3cfc4", (0,), (0, 18, 36))
    y1 = f.h - (6 if g else 4)
    f.rect(11, 6, 21, y1, "5e5f5d"); f.shade(11, 6, 13, y1, 0.6, 1.0, False)
    f.window(13, 8, 20, y1 - 1, st, "33383b", 0.7, (), (0.33, 0.66), "3a4a50", 0.5)
    if g:
        ground_line(f)


def police(f, g, st):
    concrete(f, "e4e6e8", (0, 16), (0,))
    f.window(3, 18 if g else 10, 29, 44 if g else 36, st, "394049", 0.8, (0.33, 0.66), (), "3a5060", 0.6)
    f.rect(0, f.h - 9, W, f.h - 4, "2b4f8f"); f.rect(0, f.h - 9.6, W, f.h - 9, "e8c14a")
    if g:
        ground_line(f)


def fire(f, g, st):
    concrete(f, "dcd8d0", (0,), (0,))
    if g:
        f.rect(2, 12, 30, 72, "b8322a")
        for y in np.arange(12, 72, 7.5):
            f.shade(2, y, 30, y + 0.6, 0.6); f.shade(2, y + 0.6, 30, y + 1.2, 1.15)
        f.glass(5, 28, 27, 33, st, "33444c", 2)
        f.rect(2, 10.5, 30, 12, "f2f0ea")
    else:
        f.window(3, 10, 29, 38, st, "b8322a", 0.9, (0.5,), (), "3a4c55", 0.6)


def plant(f, g, st):
    """공장: 콘크리트 아래, 골판 위, 높은 띠창"""
    metal(f, False, 0)
    f.rect(0, 0, W, f.h, "a9afb2", 0.35)
    f.window(1, 6, 31, 24, st, "50575b", 0.7, (0.2, 0.4, 0.6, 0.8), (0.5,), "4b626b", 0.6)
    if g:
        f.rect(0, 44, W, 72, "9c9a94"); plain(f, 0.03); f.shade(0, 44, W, 44.6, 1.2); ground_line(f)


def military(f, g, st):
    concrete(f, "8b9076", (0, 16), (0, 27))
    f.window(6, 20 if g else 12, 26, 36 if g else 30, st, "4b4f3d", 0.9, (0.5,), (), "36413f", 0.4)
    if g:
        ground_line(f)


def mixed(f, g, st):
    """상가 건물: 위층 창 아래에 가게마다 간판이 붙을 띠가 있어요"""
    concrete(f, "bfc0bd", (0,), (0,))
    if g:
        storefront(f, st, "24282b")
    else:
        f.window(1, 5, 31, 30, st, "3a3f43", 0.8, (0.33, 0.66), (), "3a4d57", 0.6)
        f.rect(0, 33, W, 50, "8d9193"); f.shade(0, 33, W, 34, 0.75); f.shade(0, 49.3, W, 50, 0.7)


def storefront(f, st, frame, top=0):
    """가게 앞: 간판 자리, 통유리, 안쪽에 비친 진열대"""
    f.rect(0, top, W, 24, frame); f.shade(0, 23, W, 24, 0.55)
    f.glass(0, 24, W, f.h - 4, 0 if st in (1, 2) else st, "31424a", f.seed + 9, 0.42)
    if st in (0, 1, 2, 3):
        r = np.random.default_rng(f.seed + 40)
        dim = 1.0 if st == 3 else 0.42
        for row in (44, 54):
            f.rect(3, row, 29, row + 0.7, [90 * dim] * 3)
            for x in np.arange(3.6, 28, 2.4):
                c = r.random(3) * 120 + 70
                f.rect(x, row - 2 - r.random() * 4, x + 1.7, row, c * dim, 0.85)
    f.shade(0, 24, W, 28, 0.45, 1.0)
    f.rect(0, 24, 0.9, f.h - 4, "1d2124"); f.rect(16, 24, 16.6, f.h - 4, "1d2124")
    f.rect(0, f.h - 4, W, f.h, "4e5357"); f.shade(0, f.h - 4, W, f.h - 3.5, 1.25)
    if st == 5:
        f.rect(1, 24, 31, f.h - 3, "9aa0a3")            # 내려진 셔터
        for y in np.arange(24, f.h - 3, 1.6):
            f.shade(1, y, 31, y + 0.6, 0.72)
        f.speckle(0.1, 5, 3)


# ------------------------------------------------------------ 업종마다 다른 가게 건물
def text(f, x, y, s, size, col, a=1.0):
    """벽이나 유리에 붙인 글자. (x, y) = 글자의 한가운데"""
    im = Image.new("L", (f.w * Q, f.h * Q), 0)
    ImageDraw.Draw(im).text((x * Q, y * Q), s, font=ImageFont.truetype(FONT, round(size * Q)), fill=255, anchor="mm")
    m = np.asarray(im, np.float32)[..., None] / 255 * a
    f.a[..., :3] = f.a[..., :3] * (1 - m) + rgb(col) * m


def neon(f, x0, y0, x1, y1, col, wide=2.2):
    """빛나는 관 하나와 둘레에 번진 빛"""
    m = np.zeros(f.a.shape[:2], np.float32)
    m[f.box(x0, y0, x1, y1)] = 1
    g = np.clip(nd.gaussian_filter(m, wide * Q) * 2.2, 0, 0.75)[..., None]
    f.a[..., :3] = f.a[..., :3] * (1 - g * 0.7) + rgb(col) * g * 0.8
    f.rect(x0, y0, x1, y1, rgb(col) * 0.45 + 140)


def slats(f, x0, y0, x1, y1, col, step=1.6):
    """세로 나무살"""
    f.rect(x0, y0, x1, y1, col)
    r = np.random.default_rng(f.seed + 77)
    for x in np.arange(x0, x1, step):
        f.shade(x, y0, x + step, y1, 0.9 + 0.2 * r.random()); f.shade(x, y0, x + 0.35, y1, 0.55)


def awning(f, y0, y1, a, b, step=4.0):
    """줄무늬 차양과 그 아래 그늘"""
    for i, x in enumerate(np.arange(0, W, step)):
        f.rect(x, y0, x + step, y1, a if i % 2 == 0 else b)
        f.poly([(x, y1), (x + step, y1), (x + step / 2, y1 + 1.8)], a if i % 2 == 0 else b)
    f.shade(0, y0, W, y1, 1.08, 0.82)
    f.shade(0, y1 + 1.8, W, y1 + 7, 0.55, 1.0)


def conv(f, g, st):
    """편의점: 하얀 판과 색 띠, 환한 통유리"""
    concrete(f, "f3f4f4", (0, 16), (0,))
    for y, col in ((2, "7a3fb0"), (5, "f08a24"), (8, "1f9a5a")):
        f.rect(0, y, W, y + 2.4, col)
    if g:
        f.rect(0, 11, W, 24, "f7f8f8")
        lit = 3 if st in (0, 1, 2, 3) else st
        f.glass(0.8, 24, 31.2, 68, 0 if lit == 3 else lit, "6f8a90", f.seed + 9, 0.3)
        if lit == 3:
            f.rect(0.8, 24, 31.2, 68, "eef4ee", 0.62)
            r = np.random.default_rng(f.seed + 3)
            for row in (37, 46, 55, 64):
                f.rect(2, row, 30, row + 0.8, "c9d0d2")
                for x in np.arange(2.4, 29, 1.9):
                    f.rect(x, row - 2.5 - r.random() * 4, x + 1.4, row, r.random(3) * 170 + 60)
            f.shade(0.8, 24, 31.2, 68, 1.08, 0.78)
        f.rect(0, 24, 0.9, 68, "d5dadb"); f.rect(15.7, 24, 16.4, 68, "d5dadb")
        f.rect(0, 68, W, 72, "7a3fb0"); f.shade(0, 68, W, 72, 1.0, 0.75)
    else:
        f.window(4, 16, 28, 42, st, "cfd5d8", 0.8, (0.5,), (), "3d5560", 0.6)


def cafe(f, g, st):
    """카페: 하얀 회벽, 나무살, 검은 틀의 큰 창"""
    f.rect(0, 0, W, f.h, "ece6da"); plain(f, 0.06)
    if g:
        slats(f, 0, 0, W, 24, "a87848")
        f.shade(0, 23, W, 24, 0.5)
        f.glass(1, 25, 31, 60, 3 if st == 3 else (0 if st in (1, 2) else st), "4a4a40", f.seed + 2, 0.4)
        if st != 5:
            f.frame(1, 25, 31, 60, "1d1f20", 0.9, (0.33, 0.66), (0.3,))
            for x in (8, 23):                                 # 매달린 전구
                f.rect(x - 0.1, 25, x + 0.1, 31, "1d1f20"); neon(f, x - 0.9, 31, x + 0.9, 32.8, "ffc46a", 1.6)
        f.rect(0, 60, W, 72, "ece6da"); ground_line(f)
        slats(f, 3, 62, 29, 69, "7a5230", 2.2)                # 화분 상자
        r = np.random.default_rng(f.seed)
        for x in np.arange(3, 28.5, 0.9):
            h = 3 + r.random() * 4
            f.poly([(x, 62), (x + 1.8, 62), (x + 0.9 + r.random() - 0.5, 62 - h)], ["4f7a3a", "6a9a4a", "3d6330"][r.integers(3)])
    else:
        f.window(5, 8, 27, 44, st, "1d1f20", 0.9, (0.5,), (0.33, 0.66), "3f4a46", 0.55)
        slats(f, 0, 48, W, 52, "a87848")


def bookshop(f, g, st):
    """서점: 짙은 초록 나무 틀과 책이 꽂힌 진열창"""
    f.bricks("d8cfc0", joint="efe9dc", vary=0.08); plain(f, 0.04)
    if g:
        f.rect(0, 0, W, 72, "1f4236"); plain(f, 0.05)
        f.rect(0, 0, W, 1.6, "e0c58a"); f.rect(0, 23, W, 24, "e0c58a"); f.shade(0, 24, W, 27, 0.6, 1.0)
        f.glass(3, 26, 29, 56, 3 if st == 3 else (0 if st in (1, 2) else st), "4a4434", f.seed + 4, 0.35)
        if st not in (4, 5):
            r = np.random.default_rng(f.seed + 8)
            for row in (35, 45, 55):
                x = 3.8
                while x < 27.5:
                    w, h = 0.8 + r.random() * 0.9, 5 + r.random() * 2.6
                    col = ["a33a2c", "2f5a7a", "d2a53c", "4a6a42", "e6dcc4", "6a3f58"][r.integers(6)]
                    f.rect(x, row - h, x + w, row, rgb(col) * (1.0 if st == 3 else 0.72)); f.shade(x, row - h, x + 0.25, row, 0.6)
                    x += w
                f.rect(3, row, 29, row + 0.9, "8a6238")
        f.frame(3, 26, 29, 56.5, "2b5a49", 0.9, (0.5,))
        for x in (4, 17):
            f.rect(x, 59.5, x + 11, 68, "2b5a49"); f.shade(x, 59.5, x + 11, 60, 0.6); f.shade(x, 67.5, x + 11, 68, 1.4)
        ground_line(f)
    else:
        f.window(6.5, 9, 25.5, 42, st, "1f4236", 1.0, (0.5,), (0.42,), "35474f", 0.6, "efe9dc", "efe9dc")


def eatery(f, g, st):
    """밥집: 주황 차양, 나무 격자창, 벽에 붙은 차림표"""
    concrete(f, "d9c3a0", (0,), (0, 27)) if not g else f.rect(0, 0, W, 72, "8a5a34")
    if g:
        slats(f, 0, 0, W, 72, "8a5a34", 4)
        f.rect(0, 8, W, 24, "3a2418")
        f.window(2, 32, 30, 56, st, "4a2f1c", 0.9, (0.25, 0.5, 0.75), (0.5,), "5a4a34", 0.35)
        awning(f, 24, 30, "e8702a", "f6ead2")
        r = np.random.default_rng(f.seed)
        for i, x in enumerate((3, 9.5, 16, 22.5)):
            f.rect(x, 58, x + 5.5, 67, "f4ecd8"); f.rect(x + 0.6, 58.6, x + 4.9, 63, ["c2452a", "d98a2a", "7a4a2a", "b33a3a"][(i + f.seed) % 4])
            for y in (64, 65.4):
                f.rect(x + 0.8, y, x + 2.5 + r.random() * 2, y + 0.5, "6a5a4a")
        ground_line(f)
    else:
        f.window(4, 10, 28, 38, st, "4a2f1c", 0.8, (0.5,), (), "3a4a50", 0.5)
        f.rect(0, 44, W, 48, "8a5a34"); f.shade(0, 47.4, W, 48, 0.6)


def chinahouse(f, g, st):
    """중국집: 붉은 기둥, 금빛 격자창, 초록 기와 띠"""
    f.rect(0, 0, W, f.h, "b0231c"); plain(f, 0.07)
    for x in np.arange(0, W, 3.2):                            # 기와 처마
        f.rect(x, 0, x + 3.2, 5, "2f6a50"); f.shade(x, 0, x + 1.6, 5, 0.65, 1.2, False); f.shade(x + 1.6, 0, x + 3.2, 5, 1.2, 0.65, False)
    f.rect(0, 5, W, 6, "e8b840"); f.shade(0, 6, W, 9, 0.5, 1.0)
    y0, y1 = (26, 60) if g else (11, 42)
    f.glass(5, y0, 27, y1, st, "5a3a24", f.seed + 3, 0.3)
    if st != 5:
        f.frame(5, y0, 27, y1, "e0a838", 0.8, (0.5,), ())
        for x in (8.5, 12, 20, 23.5):
            f.rect(x - 0.25, y0, x + 0.25, y1, "c88f2c")
        for y in np.arange(y0 + 4, y1 - 2, 5.5):
            f.rect(5, y, 27, y + 0.5, "c88f2c")
    for x in (0, 29):
        f.rect(x, 6, x + 3, f.h, "8a1510"); f.shade(x, 6, x + 1.5, f.h, 0.7, 1.35, False); f.shade(x + 1.5, 6, x + 3, f.h, 1.35, 0.7, False)
    if g:
        f.rect(0, 62, W, 72, "8d8478"); f.shade(0, 62, W, 62.6, 1.3); ground_line(f)
    if f.seed % 2 and st != 5:                                # 홍등
        y = y0 + 2
        neon(f, 14, y, 18, y + 5.5, "ff4a2a", 1.6); f.rect(14, y, 18, y + 5.5, "e0301c"); f.rect(14.4, y - 0.7, 17.6, y, "e8b840"); f.rect(14.4, y + 5.5, 17.6, y + 6.2, "e8b840")
        for x in (15.2, 16.6):
            f.shade(x, y, x + 0.3, y + 5.5, 0.72)


def grillhouse(f, g, st):
    """고깃집: 검게 그을린 나무와 은빛 연통"""
    slats(f, 0, 0, W, f.h, "4a3a30", 3.2); plain(f, 0.08)
    if g:
        f.rect(0, 8, W, 24, "241a14"); f.shade(0, 23, W, 25, 0.5)
        f.window(1.5, 27, 30.5, 62, st, "17110d", 1.0, (0.25, 0.5, 0.75), (), "6a4a2c", 0.3)
        if st in (0, 1, 2, 3):
            for x in (9, 23):                                 # 불판 위 연통과 불빛
                f.rect(x - 0.7, 28, x + 0.7, 44, "a8adb0"); f.rect(x - 2.4, 44, x + 2.4, 46, "a8adb0"); neon(f, x - 2.2, 52, x + 2.2, 52.8, "ff7a2a", 1.8)
        f.rect(0, 64, W, 72, "3a3532"); ground_line(f)
    else:
        f.window(5, 12, 21, 38, st, "17110d", 0.9, (0.5,), (), "3a4246", 0.45)
        if f.seed % 2:
            f.rect(24, 0, 29, f.h, "a9aeb1"); f.shade(24, 0, 26.5, f.h, 0.65, 1.2, False); f.shade(26.5, 0, 29, f.h, 1.2, 0.6, False)
            for y in (9, 36):
                f.shade(24, y, 29, y + 0.8, 0.6)


def pub(f, g, st):
    """술집: 어두운 벽돌, 노란 전구 줄, 맥주잔 네온"""
    f.bricks("5a3a30", joint="8a7a6c", vary=0.22); plain(f, 0.07)
    if g:
        f.rect(0, 7, W, 24, "1a1512"); f.shade(0, 23, W, 24, 0.5)
        f.window(2, 27, 30, 58, 3 if st in (0, 3) else st, "2a1c12", 1.1, (0.5,), (0.35,), "7a5226", 0.3)
        slats(f, 0, 60, W, 72, "3a2416", 2.6); f.rect(0, 60, W, 61, "6a4426"); ground_line(f)
        for i, x in enumerate(np.arange(2, 32, 5.6)):
            neon(f, x, 25 + (i % 2) * 0.8, x + 1.2, 26.2 + (i % 2) * 0.8, "ffb84a", 1.0)
    else:
        f.window(8, 10, 24, 40, st, "1a1512", 0.9, (0.5,), (0.5,), "3a4246", 0.45, "8a7a6c")
        if f.seed % 2:
            for r in ((11, 17, 11.6, 31), (18.4, 17, 19, 31), (11, 30.4, 19, 31), (19, 20, 21.4, 20.6), (21, 20, 21.6, 27), (19, 26.6, 21.6, 27.2)):
                neon(f, *r, "ffb02e", 0.9)
            neon(f, 11, 15.6, 19, 17, "fff2d0", 0.9)


def hostclub(f, g, st):
    """단란주점: 창 없는 검은 대리석에 자주색과 금색 빛"""
    concrete(f, "1b161f", (0, 16), (0, f.h / 2))
    n = noise(f.h * Q, W * Q, 5 * Q, f.seed + 60)
    f.a[..., :3] += (np.exp(-((n - 0.5) / 0.02) ** 2) * 42)[..., None]
    if g:
        f.rect(0, 24, 1.2, 72, "c9a24a"); f.rect(0, 66, W, 67, "c9a24a")
        f.rect(8, 30, 24, 64, "120d16"); neon(f, 8, 30, 8.7, 64, "d03aff", 2.0); neon(f, 23.3, 30, 24, 64, "d03aff", 2.0); neon(f, 8, 30, 24, 30.7, "d03aff", 2.0)
        if f.seed % 2:
            text(f, 16, 42, "VIP", 6.4, "f0cf7a"); text(f, 16, 51, "ROOM", 4.6, "f0cf7a")
        else:
            f.poly([(16, 38), (20.5, 47), (16, 56), (11.5, 47)], "c9a24a"); f.poly([(16, 41), (19, 47), (16, 53), (13, 47)], "5a2f6a")
        ground_line(f)
    else:
        neon(f, 0, 48.5, W, 49.3, "ff4aa8", 2.4)
        for x in (5, 25.6):
            f.rect(x, 0, x + 1.4, f.h, "c9a24a"); f.shade(x, 0, x + 0.5, f.h, 1.3)
        if st in (3, 4):
            f.window(10, 14, 22, 36, st, "c9a24a", 0.8, (), (), "4a2f5a", 0.3)


def singroom(f, g, st):
    """노래방: 남색 금속판에 비스듬한 네온"""
    concrete(f, "2a2650", (0, 16), (0,))
    for i, col in enumerate(("ff4ac8", "38d8ff", "ffd84a")):
        x = 2 + i * 9 + (f.seed % 2) * 2
        m = Image.new("L", (W * Q, f.h * Q), 0)
        ImageDraw.Draw(m).line([(x * Q, (f.h - 3) * Q), ((x + 9) * Q, (26 if g else 3) * Q)], fill=255, width=round(0.9 * Q))
        m = np.asarray(m, np.float32) / 255
        a = np.clip(nd.gaussian_filter(m, 1.8 * Q) * 2.2, 0, 0.7)[..., None]
        f.a[..., :3] = f.a[..., :3] * (1 - a * 0.6) + rgb(col) * a * 0.75
        f.a[..., :3] = f.a[..., :3] * (1 - m[..., None]) + (rgb(col) * 0.5 + 120) * m[..., None]
    if g:
        f.rect(0, 7, W, 24, "14122a"); f.shade(0, 23, W, 24, 0.5)
        f.window(9, 34, 23, 62, st, "c9ccd8", 0.8, (), (), "4a3a6a", 0.4)
        ground_line(f)
    elif st != 0:
        f.window(9, 14, 23, 36, st, "c9ccd8", 0.8, (0.5,), (), "3a3560", 0.4)


def pczone(f, g, st):
    """피씨방: 검은 판에 푸른 빛줄, 필름을 붙인 창"""
    concrete(f, "20252c", (0, 16), (0, 27))
    y0, y1 = (28, 64) if g else (9, 42)
    f.window(2, y0, 30, y1, st, "0d1013", 0.9, (0.5,), (), "1f3a4a", 0.4)
    if st in (0, 1, 2, 3):
        f.rect(2.9, y0 + 9, 29.1, y1 - 9, "0f2a3a", 0.85)
        text(f, 16, (y0 + y1) / 2 - 1.5, ["24H", "PC", "GAME"][(f.seed + st) % 3], 8, "4ae0ff" if f.seed % 2 else "9dff5a")
        f.rect(6, (y0 + y1) / 2 + 4.5, 26, (y0 + y1) / 2 + 5.2, "4ae0ff" if f.seed % 2 else "9dff5a", 0.8)
    neon(f, 0, f.h - 4.4, W, f.h - 3.7, "2ac8ff", 2.0)
    if g:
        f.rect(0, 7, W, 24, "0d1013"); neon(f, 0, 25, W, 25.6, "9dff5a", 1.4)


def pair(f, word):
    """창에 크게 붙인 두 글자 (영어판은 english.py가 바꿔요)"""
    text(f, 8.6, 30.2, word[0], 10, "ffffff"); text(f, 23.4, 30.2, word[1], 10, "ffffff")


def tutor(f, g, st):
    """학원: 층마다 넓은 창에 과목 이름을 크게 붙였어요"""
    f.bricks("c9a184", bw=5, bh=1.7, vary=0.1, joint="ddd0c0"); plain(f, 0.04)
    if g:
        storefront(f, st, "f0c62a"); f.rect(0, 0, W, 5, "2a4a8a")
        return
    f.window(1, 7, 31, 38, st, "e6e8ea", 0.8, (0.5,), (), "3a4f5a", 0.6)
    if st in (0, 1, 2, 3):
        words = ["수학", "영어", "국어", "과학", "논술", "입시"]
        k = (f.seed * 2 + st) % 6
        f.rect(1.8, 24, 30.2, 37, ["1f5fae", "c2321f", "1f8a4a"][k % 3], 0.88)
        pair(f, words[k])
    f.rect(0, 43, W, 50, "f0c62a"); f.shade(0, 49.2, W, 50, 0.65)


def greengrocer(f, g, st):
    """식료품점: 초록 차양 아래 과일 상자"""
    concrete(f, "dfe3d2", (0,), (0,))
    if not g:
        f.window(4, 10, 28, 38, st, "f0f2ea", 0.8, (0.5,), (), "3d5560", 0.6); f.rect(0, 45, W, 49, "2f8a48"); f.shade(0, 48.4, W, 49, 0.65)
        return
    storefront(f, st, "f0f2ea")
    awning(f, 24, 31, "2f8a48", "f4f4ea")
    r = np.random.default_rng(f.seed + 5)
    for i, x in enumerate((1, 11.5, 22)):
        f.rect(x, 58, x + 9.5, 70, "a87c46"); f.shade(x, 63, x + 9.5, 63.6, 0.6); f.shade(x, 69, x + 9.5, 70, 0.7)
        col = ["d8362a", "f0902a", "6aa83a", "e8cf3a", "8a3f7a"][(i + f.seed * 2) % 5]
        for k in range(16):
            cx, cy = x + 1 + r.random() * 7.6, 55 + k / 16 * 3.4
            f.poly([(cx + np.cos(a) * 1.15, cy + np.sin(a) * 1.15) for a in np.arange(0, 6.2, 0.6)], col)
            f.rect(cx - 0.5, cy - 0.7, cx, cy - 0.3, "ffffff", 0.45)


def dim(col, k):
    """밝기를 곱한 색 (글자로)"""
    return "".join("%02x" % min(255, int(int(col[i:i + 2], 16) * k)) for i in (0, 2, 4))


def washfront(f, g, st):
    """세탁소: 하늘색 타일, 큰 창 너머로 둥근 세탁기들이 두 줄"""
    f.rect(0, 0, W, f.h, "dfeaec"); plain(f, 0.04)
    if g:
        for y in np.arange(24, 72, 4.0):
            f.shade(0, y, W, y + 0.3, 0.86)
        for x in np.arange(0, W, 4.0):
            f.shade(x, 24, x + 0.3, 72, 0.88)
        f.rect(0, 0, W, 24, "2f7f9a"); f.shade(0, 23, W, 24, 0.55); f.rect(0, 0, W, 1.4, "bfe6f0")
        lit = st == 3
        f.glass(1.5, 26, 30.5, 63, 3 if lit else (0 if st in (1, 2) else st), "4a6a74", f.seed + 3, 0.35)
        if st not in (4, 5):
            k = 1.0 if lit else 0.62
            for row, y in enumerate((36.5, 53.5)):
                f.rect(2.4, y - 8, 29.6, y + 7.6, dim("eef2f2", k)); f.shade(2.4, y + 7, 29.6, y + 7.6, 0.7)
                for i, x in enumerate((7.0, 16.0, 25.0)):
                    f.shade(x - 4.5, y - 8, x - 4.2, y + 7.6, 0.72)
                    ring = [(x + np.cos(a) * 3.5, y + 0.8 + np.sin(a) * 3.5) for a in np.arange(0, 6.28, 0.25)]
                    f.poly(ring, dim("9aa6aa", k))
                    f.poly([(x + (px - x) * 0.76, y + 0.8 + (py - y - 0.8) * 0.76) for px, py in ring], dim("22343c", (1.4 if lit else 1.0)))
                    wash = ["c8584a", "e8d8a8", "4a7ab0", "7a9a6a", "d8a0b0"][(i + row * 2 + f.seed) % 5]
                    f.poly([(x - 2.3, y + 1.6), (x - 0.6, y + 0.4), (x + 1.0, y + 1.8), (x + 2.3, y + 1.2), (x + 1.4, y + 3.0), (x - 1.4, y + 3.0)], dim(wash, k))
                    f.rect(x - 3.4, y - 6.8, x + 1.0, y - 4.6, dim("3a5a68", k)); f.rect(x + 2.0, y - 6.5, x + 3.2, y - 5.0, dim("e87a3a", k))
        f.frame(1.5, 26, 30.5, 63, "f4f8f8", 1.0, (0.5,))
        for i, x in enumerate((6, 11, 24)):                  # 거품
            f.poly([(x + np.cos(a) * (1.5 - i * 0.3), 30 + i * 2 + np.sin(a) * (1.5 - i * 0.3)) for a in np.arange(0, 6.28, 0.4)], "ffffff", 120)
        ground_line(f)
    else:
        f.window(7, 9, 25, 41, st, "f4f8f8", 0.9, (0.5,), (0.5,), "3f565e", 0.5, "8ab4c0")


def barberfront(f, g, st):
    """이발소: 자주색 나무 틀, 세로로 도는 삼색 기둥, 거울과 의자"""
    f.bricks("cdbfa8", joint="e4dccb", vary=0.08); plain(f, 0.04)
    if g:
        f.rect(0, 0, W, 72, "6a231f"); plain(f, 0.05)
        f.rect(0, 0, W, 1.6, "e0c58a"); f.rect(0, 23, W, 24.2, "e0c58a"); f.shade(0, 24.2, W, 27, 0.6, 1.0)
        lit = st == 3
        f.glass(9.5, 27, 30, 58, 3 if lit else (0 if st in (1, 2) else st), "4a4034", f.seed + 6, 0.35)
        if st not in (4, 5):
            k = 1.0 if lit else 0.66
            f.rect(12, 31, 28, 44, dim("d8c8a8", k)); f.rect(13, 32, 27, 43, dim("a8c4cc", k))
            f.poly([(14, 43), (20, 32), (22.5, 32), (16.5, 43)], dim("dfeef2", k))
            f.rect(16.5, 42, 24.5, 51, dim("8a2a24", k)); f.rect(15.4, 49.5, 25.6, 52.4, dim("a83a30", k)); f.rect(19.8, 52.4, 21.2, 57.5, dim("c8ccd0", k))
            f.rect(17.6, 39.4, 23.4, 42.4, dim("8a2a24", k))
        f.frame(9.5, 27, 30, 58, "e0c58a", 0.8)
        f.rect(2.2, 29, 7.2, 60, "c8ccd0"); f.rect(2.8, 33, 6.6, 56, "f8f8f4")
        for i in range(8):                                   # 삼색 줄
            y = 30.5 + i * 3.4
            f.poly([(2.8, max(33, y + 2.6)), (6.6, max(33, y)), (6.6, min(56, max(33, y + 1.5))), (2.8, min(56, max(33, y + 4.1)))], ["c8281e", "2a5aa8"][i % 2])
        f.shade(2.8, 33, 3.6, 56, 0.72); f.shade(5.8, 33, 6.6, 56, 0.8); f.shade(4.0, 33, 4.6, 56, 1.12)
        f.rect(1.8, 28, 7.6, 30.4, "8b9094"); f.rect(1.8, 58, 7.6, 60.4, "8b9094")
        slats(f, 9.5, 60, 30, 69, "5a1c18", 3.4); ground_line(f)
    else:
        f.window(8, 9, 24, 41, st, "6a231f", 1.0, (0.5,), (0.5,), "4a4640", 0.45, "e4dccb")


def drugfront(f, g, st):
    """약국: 흰 타일에 초록 띠, 튀어나온 초록 십자, 약상자가 쌓인 진열창"""
    f.rect(0, 0, W, f.h, "eef2f0"); plain(f, 0.04)
    if g:
        f.rect(0, 0, W, 24, "1f8a4c"); f.rect(0, 0, W, 1.4, "a8e0bc"); f.shade(0, 23, W, 24.2, 0.55)
        lit = st == 3
        f.glass(1.5, 27, 30.5, 63, 3 if lit else (0 if st in (1, 2) else st), "46625a", f.seed + 4, 0.35)
        if st not in (4, 5):
            k = 1.0 if lit else 0.64
            cols = ["f8f8f4", "4a90c8", "e87a5a", "8ac0a0", "f0d060", "d86a8a"]
            for row, y in enumerate((40.0, 50.5, 61.0)):
                f.rect(2.4, y, 29.6, y + 1.0, dim("c8d8d2", k))
                for i in range(9):
                    n = (i * 5 + row * 3 + f.seed) % 7
                    if n == 6:
                        continue
                    x = 3.0 + i * 2.95
                    h = 5.0 + n % 3 * 1.4
                    f.rect(x, y - h, x + 2.4, y, dim(cols[n % 6], k)); f.rect(x + 0.4, y - h * 0.62, x + 2.0, y - h * 0.4, dim(cols[(n + 2) % 6], k))
        f.frame(1.5, 27, 30.5, 63, "f8fbf9", 1.0, (0.5,))
        f.rect(12.6, 27.6, 19.4, 36.4, "ffffff"); f.rect(14.9, 28.6, 17.1, 35.4, "1f9a4c"); f.rect(13.4, 30.9, 18.6, 33.1, "1f9a4c")
        f.rect(0, 64.5, W, 67, "1f8a4c"); ground_line(f)
    else:
        f.window(7, 9, 25, 41, st, "f8fbf9", 0.9, (0.5,), (0.5,), "3f5650", 0.5, "a8d0b8")


def herbfront(f, g, st):
    """한약방: 옻칠한 나무 살문, 회벽, 처마 밑에 매단 약봉지와 마른 풀"""
    f.rect(0, 0, W, f.h, "e4d8bc"); plain(f, 0.05)
    f.rect(0, 0, 1.8, f.h, "5a3822"); f.rect(30.2, 0, W, f.h, "5a3822")
    if g:
        f.rect(0, 0, W, 24, "3a2618"); f.rect(0, 0, W, 1.4, "7a5434"); f.shade(0, 23, W, 25.5, 0.5, 1.0)
        lit = st == 3
        f.rect(1.8, 33, 30.2, 63, "f0dca8" if lit else ("d8ccb0" if st in (0, 3) else "b8ac94"))
        for x in np.arange(1.8, 30.4, 2.84):                  # 창호지 문의 살
            f.rect(x - 0.28, 33, x + 0.28, 63, "4a2e1a")
        for y in (36.5, 47.0, 48.6, 50.2, 59.5):
            f.rect(1.8, y, 30.2, y + 0.6, "4a2e1a")
        f.rect(15.4, 33, 16.6, 63, "3a2212"); f.rect(1.8, 32, 30.2, 33.2, "3a2212")
        if st in (4, 5):
            f.poly([(6, 38), (11, 37), (12, 45), (7, 47)], "17120c"); f.poly([(20, 51), (26, 50), (25, 58), (21, 58)], "17120c")
        for i, x in enumerate((4.5, 9.0, 13.5, 18.5, 23.0, 27.5)):      # 매단 약봉지와 풀 묶음
            f.rect(x - 0.15, 24.5, x + 0.15, 27, "8a2a20")
            if i % 2:
                f.poly([(x - 1.7, 33.5), (x - 0.4, 27), (x + 0.4, 27), (x + 1.7, 33.5), (x, 35)], "7a7a3c"); f.rect(x - 0.6, 28, x + 0.6, 28.7, "c8a860")
            else:
                f.rect(x - 1.7, 27, x + 1.7, 31.2, "f0e4c4"); f.rect(x - 0.25, 27, x + 0.25, 31.2, "b8382a"); f.rect(x - 1.7, 28.9, x + 1.7, 29.4, "b8382a")
        slats(f, 1.8, 63, 30.2, 71, "5a3822", 3.2); ground_line(f)
    else:
        f.window(7, 12, 25, 40, st, "4a2e1a", 1.0, (0.25, 0.5, 0.75), (0.3, 0.6), "5a4a34", 0.4, "e8dcb8")


STYLES = {
    "drugfront": drugfront, "herbfront": herbfront,
    "washfront": washfront, "barberfront": barberfront,
    "conv": conv, "cafe": cafe, "bookshop": bookshop, "eatery": eatery, "chinahouse": chinahouse, "grillhouse": grillhouse,
    "pub": pub, "hostclub": hostclub, "singroom": singroom, "pczone": pczone, "tutor": tutor, "greengrocer": greengrocer,
    "glassblue": glassblue, "glassdark": glassdark, "glassgreen": glassgreen, "panel": panel, "concrete": concretewin,
    "brickred": brickface("9c4f3c", "cfc6b4"), "bricktan": brickface("bf9a72", "e0d7c4"), "brickdark": brickface("5e4238", "9a8f82", "8a8078"),
    "brickwhite": brickface("d9d5cb", "f0ede4", "c0bbb0"),
    "limestone": limestone, "whitemodern": whitemodern, "danji": danji, "officetel": officetel, "metal": metal, "siding": siding,
    "villa": villa, "hotel": hotel, "motel": motel, "hospital": hospital, "school": school, "department": department,
    "culture": culture, "police": police, "fire": fire, "plant": plant, "military": military, "mixed": mixed,
}


def doors():
    """문들. 이름 -> 그림"""
    out = {}
    for name in ["glass", "home", "steel"]:
        for shut in (True, False):
            f = Face(20, 44, clear=True)
            f.rect(0, 0, 20, 44, {"glass": "2a2e31", "home": "efece4", "steel": "4d5459"}[name])
            if not shut:
                f.rect(1.6, 1.8, 18.4, 44, "0c0e10")
                f.poly([(1.6, 1.8), (5.2, 4.0), (5.2, 44), (1.6, 44)], {"glass": "5a727c", "home": "7a5236", "steel": "7a8388"}[name])
            elif name == "glass":
                f.glass(1.6, 1.8, 18.4, 43, 0, "3a525c", 3, 0.6)
                f.rect(9.6, 1.8, 10.4, 43, "2a2e31")
                f.rect(8.2, 20, 8.9, 30, "c9ced0"); f.rect(11.1, 20, 11.8, 30, "c9ced0")
                f.rect(1.6, 40, 18.4, 43, "6e7579")
            elif name == "home":
                f.rect(1.8, 2, 18.2, 44, "6f4a32")
                for x in (3.5, 10.8):
                    for y0, y1 in ((5, 17), (20, 40)):
                        f.rect(x, y0, x + 5.6, y1, "5e3d28"); f.shade(x, y0, x + 5.6, y0 + 0.7, 0.6); f.shade(x, y1 - 0.5, x + 5.6, y1, 1.4)
                f.rect(15.6, 23, 17, 24.6, "d9c27a")
            else:
                f.rect(1.8, 2, 18.2, 44, "78838a"); f.shade(9.9, 2, 10.2, 44, 0.5)
                f.rect(12, 22, 13, 26, "c9ced0"); f.glass(4, 8, 8, 16, 0, "33444c", 1)
            f.speckle(0.05, 0.5)
            out[f"door_{name}{'' if shut else '_open'}"] = f.out()
    return out


# ------------------------------------------------------------ 간판: 건물 종류마다 가게 이름 몇 개. 세 칸(96) x 15
SIGNS = {
    "shop": [("뭐든마트", "e23b2e", "ffffff"), ("하루종일", "1f2326", "f7d14a"), ("플라워샵", "f3f1ea", "4b7a52"), ("안경나라", "174a8c", "ffffff"), ("모던의류", "14171a", "ffffff"), ("행복약국", "ffffff", "1f9a55")],
    "convenience": [("24시 편의점", "6b2fa0", "ffffff"), ("초록24", "1aa3c9", "ffffff"), ("별빛편의점", "0f7a4a", "ffffff"), ("달빛24", "f2b91f", "2a2320")],
    "bookstore": [("한빛서점", "f4efe2", "3a2c20"), ("BOOKS 책마루", "1f3a34", "f0e6cf"), ("푸른문고", "23507a", "ffffff")],
    "academy": [("으뜸수학학원", "ffffff", "c2261c"), ("영재영어학원", "1f4fa0", "ffe14d"), ("큰길입시학원", "f7d633", "1c1c1c"), ("예음음악학원", "6a3b8a", "ffffff")],
    "restaurant": [("김밥세상", "f07c1e", "ffffff"), ("엄마손 분식", "d92f2f", "fff2b0"), ("원조 국밥", "2a1c14", "ffc94a"), ("파스타공방", "efe8da", "8a3a2a"), ("초밥하나", "14181c", "ffffff"), ("치킨대장", "c4161c", "ffd84d")],
    "cafe": [("COFFEE LAB", "20302b", "f2ead8"), ("카페 온도", "efe9df", "4a3426"), ("모닝커피", "3a2a22", "f6d9a8")],
    "bbq": [("고기굽는집", "2b1512", "ff9a3c"), ("숯불갈비", "8c1d14", "fff0c0")],
    "chinese": [("만리장성", "a81616", "ffd34d"), ("용궁반점", "c21f1f", "ffffff")],
    "bar": [("호프&치킨", "1c1a24", "ffb13c"), ("맥주창고", "2a2016", "f7c44a"), ("PUB 1997", "12161c", "56d0ff")],
    "hostess": [("황제 단란주점", "2a0f2c", "ff6fb5"), ("로얄 룸", "1a1030", "ffcf6a")],
    "karaoke": [("코인노래방", "1b1236", "ff5ad0"), ("별 노래연습장", "10204a", "ffe04d")],
    "pcbang": [("ZONE PC방", "0b1220", "38e0ff"), ("레전드 PC", "160d24", "9dff5a")],
    "grocer": [("싱싱마트", "1f8a3f", "ffffff"), ("우리식자재", "f2f2ec", "1f7a38")],
    "kiosk": [("매점", "2f6fb0", "ffffff")], "beachshop": [("해변슈퍼", "2ba3bf", "ffffff"), ("파도식당", "ffffff", "1d6f94")],
    "garage": [("스피드 카센터", "f2c21a", "1c1c1c"), ("타이어마당", "1c1c1c", "ffd21f")], "lodge": [("산장", "4a3322", "f0dcb0")],
    "motel": [("MOTEL 별", "3a1040", "ff7fd0"), ("모텔 파라다이스", "101a40", "6fe0ff")],
    "hotel": [("GRAND HOTEL", "1c1a17", "e8c98a"), ("호텔 센트럴", "2b2118", "f3dcae")],
    "hospital": [("중앙종합병원", "ffffff", "1b6fa8"), ("한빛병원", "ffffff", "1f8f6a")],
    "department": [("LUXE 백화점", "17181a", "e9cf95"), ("한성백화점", "f5f1e8", "7a1f2a")],
    "clinic": [("밝은의원", "ffffff", "1f7ab8"), ("튼튼치과", "e8f6f4", "1a8a7a"), ("으뜸정형외과", "1f5fae", "ffffff"), ("온누리약국", "ffffff", "1f9a4a")],
    "mall": [("프라자빌딩", "2c3338", "ffffff"), ("타운스퀘어", "e9ecec", "20507a")],
    "school": [("푸른고등학교", "f4f1e6", "2f5f4a"), ("한빛중학교", "f4f1e6", "2a4a7a")], "gym": [("체육관", "e9ecec", "2a4a7a")],
    "police": [("경찰서", "1f3f80", "ffffff")], "firehouse": [("119 소방서", "c0281e", "ffffff")], "museum": [("시립박물관", "3a352c", "e8dcc0")],
    "terminal": [("국제공항", "1f4f80", "ffffff")], "hangar": [("격납고", "4a5258", "ffffff")], "tower": [("관제탑", "3a4a58", "ffffff")],
    "factory": [("한성정밀", "2f5a7a", "ffffff"), ("새벽산업", "e9ecec", "2a3a4a")], "depot": [("스피드물류", "f07c1e", "ffffff"), ("번개물류센터", "1f5fae", "ffffff")],
    "barracks": [("막사", "3f4a30", "e6e2c8")], "armory": [("무기고", "3a4030", "f0c24a")],
}


# 나중에 더한 간판. 첫 그림을 다시 굽지 않게 animals.py가 둘째 그림에 모아요
# 세탁소와 이발소: sight.py가 civil.png에 모아요
CIVIL_SIGNS = {
    "laundromat": [("24시 빨래방", "1f7f9e", "ffffff"), ("거품 세탁소", "f4fafa", "1f7f9e"), ("뽀송 코인세탁", "f7d24a", "1f4a5a"), ("하얀 세탁소", "2a4a7a", "ffffff")],
    "barber": [("삼거리 이발소", "f4efe2", "8a1f1a"), ("가위손 미용실", "2a1a2c", "ff9ac8"), ("신사 이발관", "1f2a3a", "e8cf95"), ("머리하는 집", "e8586a", "ffffff")],
    "drugstore": [("새봄약국", "1f8a4c", "ffffff"), ("삼거리약국", "ffffff", "1a7a42"), ("큰사랑약국", "f4f8f4", "c8342a"), ("밤샘약국", "16324a", "9af0b8")],
    "herbshop": [("백년 한약방", "2c1c12", "e8cf95"), ("약초마을", "e8dcbc", "4a2e1a"), ("감초당", "7a1f18", "f4e4b8"), ("다린 약 달인 약", "3a4a2c", "f0e4c0")],
}
CIVIL_STYLES = ["washfront", "barberfront", "drugfront", "herbfront"]


MORE_SIGNS = {
    "unimain": [("새벽대학교병원", "ffffff", "14508c")], "uniward": [("새벽대학교병원 입원동", "ffffff", "14508c")], "unicancer": [("암센터", "14508c", "ffffff")],
    "cellblock": [("수용동", "e8e6da", "4a504c")], "prisonhall": [("새벽교도소", "f2efe2", "2f3f52")],
    "unier": [("응급의료센터", "c4261e", "ffffff")], "unibirth": [("여성·신생아센터", "fff4ea", "b8485e")],
}


def blade(text, back, ink):
    """세로로 다는 돌출 간판"""
    n = [c for c in text if c != " "][:6]
    v = Image.new("RGB", (13 * Q, (len(n) * 10 + 4) * Q), "#" + back)
    dv = ImageDraw.Draw(v)
    fv = ImageFont.truetype(FONT, 8 * Q)
    for k, ch in enumerate(n):
        b2 = dv.textbbox((0, 0), ch, font=fv)
        dv.text(((13 * Q - b2[2] - b2[0]) / 2, (k * 10 + 7) * Q - (b2[3] + b2[1]) / 2), ch, font=fv, fill="#" + ink)
    f = Face(13, len(n) * 10 + 4, clear=True)
    f.a[..., :3] = np.asarray(v, np.float32); f.a[..., 3] = 255
    f.rect(0, 0, 13, 0.6, "1a1c1e"); f.rect(0, f.h - 0.6, 13, f.h, "1a1c1e"); f.rect(0, 0, 0.5, f.h, "1a1c1e"); f.rect(12.5, 0, 13, f.h, "1a1c1e")
    return f.out()


def signs(table=SIGNS):
    out = {}
    for kind, rows in table.items():
        for i, (text, back, ink) in enumerate(rows):
            w, h = 96, 15
            im = Image.new("RGB", (w * Q, h * Q), "#" + back)
            d = ImageDraw.Draw(im)
            size = 11 * Q
            while True:
                fnt = ImageFont.truetype(FONT, size)
                box = d.textbbox((0, 0), text, font=fnt)
                if box[2] - box[0] < (w - 10) * Q:
                    break
                size -= 4
            at = ((w * Q - box[2] - box[0]) / 2, (h * Q - box[3] - box[1]) / 2)
            glow = Image.new("L", im.size, 0)
            ImageDraw.Draw(glow).text(at, text, font=fnt, fill=255)
            dark = sum(int(back[k:k + 2], 16) for k in (0, 2, 4)) < 300
            if dark:                                # 어두운 간판의 글자는 네온처럼 번져요
                g = np.asarray(glow.filter(ImageFilter.GaussianBlur(1.6 * Q)), np.float32)[..., None] / 255
                a = np.asarray(im, np.float32)
                im = Image.fromarray(np.clip(a + rgb(ink) * g * 0.6, 0, 255).astype(np.uint8))
                d = ImageDraw.Draw(im)
            d.text(at, text, font=fnt, fill="#" + ink)
            f = Face(w, h, clear=True)
            f.a[..., :3] = np.asarray(im, np.float32)
            f.a[..., 3] = 255
            f.shade(0, 0, w, 0.6, 1.25); f.shade(0, h - 0.9, w, h, 0.6)
            f.rect(0, 0, 0.5, h, "1a1c1e"); f.rect(w - 0.5, 0, w, h, "1a1c1e")
            out[f"sign_{kind}_{i}"] = f.out()
            out[f"blade_{kind}_{i}"] = blade(text, back, ink)
    return out


def one_style(name):
    """모양 하나의 그림 스물네 장. 창문 상태마다 무늬 씨앗을 달리해요"""
    out = {}
    for row, h in (("g", GH), ("u", UH)):
        for st in range(6):
            for var in range(2):
                f = Face(W, h, seed=st * 2 + var + 1)
                STYLES[name](f, row == "g", st)
                out[f"fac_{name}_{row}_{st}_{var}"] = f.out()
    return out


def make():
    """이름 -> 그림(R배). 모양마다 따로 그릴 수 있어서 넷씩 한꺼번에 그려요"""
    out = {}
    with Pool(4) as pool:
        for part in pool.imap(one_style, STYLES):
            out.update(part)
    for st in range(6):
        f = Face(18, 30, base="f1f0ec", seed=st + 1)
        f.window(1, 1, 17, 28, st, "e9ebeb", 0.8, (0.5,), (), "5d7f90", 0.7)
        out[f"inwin_{st}"] = f.out()
    out.update(doors())
    out.update(signs())
    return out


if __name__ == "__main__":
    import pickle, sys, time
    if sys.argv[1] == "--pack":          # finish.py가 쓸 그림 묶음을 저장해요
        pickle.dump(make(), open(sys.argv[2], "wb"))
        sys.exit()
    t = time.time()
    names = sys.argv[2].split(",") if len(sys.argv) > 2 else list(STYLES)      # 고른 모양만 볼 수도 있어요
    all_ = {**signs(), **{k: v for n in names for k, v in one_style(n).items()}}
    print(len(all_), "장", round(time.time() - t, 1), "초")
    # 한눈에 보기: 모양마다 3칸 x 4층
    rows = []
    for name in names:
        r = np.random.default_rng(len(name))
        cols = []
        for x in range(4):
            col = [all_[f"fac_{name}_u_{r.choice([0, 0, 1, 2, 3, 0])}_{x % 2}"][..., :3] for _ in range(3)] + [all_[f"fac_{name}_g_{r.choice([0, 0, 3])}_{x % 2}"][..., :3]]
            cols.append(np.concatenate(col))
        rows.append(np.pad(np.concatenate(cols, 1), ((6, 6), (6, 6), (0, 0))))
    n = 9
    lines = [np.concatenate(rows[i:i + n], 1) for i in range(0, len(rows), n)]
    wide = max(l.shape[1] for l in lines)
    Image.fromarray(np.concatenate([np.pad(l, ((0, 0), (0, wide - l.shape[1]), (0, 0))) for l in lines])).save(sys.argv[1])
    sg = [v[..., :3] for k, v in all_.items() if k.startswith("sign_")]
    sg = [np.concatenate(sg[i:i + 6], 1) for i in range(0, len(sg) // 6 * 6, 6)]
    Image.fromarray(np.concatenate(sg)).save(sys.argv[1].replace(".png", "_signs.png"))
