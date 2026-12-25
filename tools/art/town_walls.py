"""도시마다 다른 바깥벽 (themes.gd의 WALLS). 그리는 법은 facades.py와 같고, town.py가 town.png에 모아요.
하얀 바탕으로 그린 것(TINTED)은 게임에서 집집마다 다른 색을 곱해요.
crown_<이름>: 지붕 앞에 세우는 장식 벽 (두 칸 폭), screen_<번호>_<a 아래 | b 위>: 번화가의 큰 화면 (세 칸 x 두 층)"""
import numpy as np
from PIL import Image, ImageDraw, ImageFont
from facades import (FONT, GH, Q, UH, W, Face, awning, concrete, glassblue, ground_line, lobby, neon, noise, plain, rgb, slats, storefront, text)

TINTED = ["victorian", "creole", "gable", "resort", "western", "clapboard"]


# ------------------------------------------------------------ 유리 탑의 도시
def curtain(f, g, st):
    """하늘빛이 그대로 비치는 통유리. 층 사이 띠도 유리예요"""
    f.glass(0, 0, W, f.h, st if st != 5 else 0, "5b8ea8", f.seed, 1.15)
    f.rect(0, f.h - 5, W, f.h, "8fb4c4", 0.75); f.shade(0, f.h - 5, W, f.h, 1.1, 0.88)
    for x in np.arange(0, W, 8):                               # 세로로 선 얇은 유리 날개
        f.rect(x, 0, x + 0.45, f.h, "eef6fa"); f.shade(x + 0.45, 0, x + 1.7, f.h, 0.72, 1.0, False)
    if g:
        lobby(f, st, "dfe7ea", "6d99ac")


def bronze(f, g, st):
    """검은 유리와 금빛 세로줄"""
    f.glass(0, 0, W, f.h, st if st != 5 else 0, "32302c", f.seed, 0.5)
    f.rect(0, f.h - 8, W, f.h, "1e1c1a"); f.shade(0, f.h - 8, W, f.h - 7.4, 2.2)
    for x in np.arange(0, W, 5.333):
        f.rect(x, 0, x + 1.2, f.h, "8d6b3c"); f.rect(x, 0, x + 0.4, f.h, "d9b070"); f.shade(x + 1.2, 0, x + 2.2, f.h, 0.55, 1.0, False)
    if g:
        lobby(f, st, "a07c48", "3a3630")


def diagrid(f, g, st):
    """마름모 뼈대가 밖으로 드러난 탑"""
    f.glass(0, 0, W, f.h, st if st != 5 else 0, "3d5f78", f.seed, 0.9)
    f.rect(0, f.h - 1.2, W, f.h, "9fb0b8")
    for a, b in (((0, f.h), (W, 0)), ((0, 0), (W, f.h))):
        for d, col in ((2.1, "6f7f88"), (1.6, "eef2f3")):
            f.poly([(a[0], a[1] - d), (a[0], a[1] + d), (b[0], b[1] + d), (b[0], b[1] - d)], col)
    if g:
        f.shade(0, 0, W, f.h, 0.86)
        f.rect(0, f.h - 4, W, f.h, "50565a")


def garden(f, g, st):
    """층마다 나무가 넘치는 하얀 테라스"""
    concrete(f, "f0f0ec", (), ())
    f.window(0, 6, W, 40, st, "4a4f52", 0.7, (0.25, 0.5, 0.75), (), "46616a", 0.7)
    f.shade(0, 6, W, 13, 0.42, 1.0)                            # 위 테라스의 그늘
    f.rect(0, 40, W, f.h, "f4f4f0"); f.shade(0, 47, W, 48, 0.75); f.shade(0, 40, W, 40.8, 0.8)
    r = np.random.default_rng(f.seed + 5)
    for i in range(46):
        x, y = r.random() * W, 38 + r.random() ** 1.6 * 13
        s = 1.2 + r.random() * 2.1
        c = rgb(["4f7a3a", "6b9a48", "3d6632", "86ad58"][i % 4]) * (0.8 + 0.3 * r.random())
        f.poly([(x + np.cos(a) * s, y + np.sin(a) * s * 0.8) for a in np.arange(0, 6.28, 0.9)], "%02x%02x%02x" % tuple(int(min(255, v)) for v in c))
    if g:
        lobby(f, st, "f0f0ec", "46616a")


def brownstone(f, g, st):
    """갈색 돌집: 돌림띠를 두른 긴 창"""
    concrete(f, "7a4c3a", (), (0,) if g else ())
    for y in np.arange(0, f.h, 9):
        f.shade(0, y, W, y + 0.3, 0.8)
    for x in (4.5, 18.5):
        y0, y1 = (14, 50) if g else (9, 44)
        f.rect(x - 1.2, y0 - 3.4, x + 10.2, y0, "93604a"); f.shade(x - 1.2, y0 - 0.8, x + 10.2, y0, 0.6)
        f.window(x, y0, x + 9, y1, st, "231a16", 0.7, (), (0.5,), "35424a", 0.55, "93604a")
    f.rect(0, f.h - 2.2, W, f.h - 0.6, "93604a"); f.shade(0, f.h - 1.0, W, f.h - 0.6, 0.6)
    if g:
        f.rect(0, 60, W, 72, "65402f"); ground_line(f)
        for x in np.arange(1, W, 2.4):                         # 지하로 내려가는 쇠 난간
            f.rect(x, 56, x + 0.5, 70, "17191b")
        f.rect(0, 56, W, 56.8, "17191b")


# ------------------------------------------------------------ 차이나타운
def tiles(f, y0, y1, col, lip="e8b840"):
    for x in np.arange(0, W, 3.2):
        f.rect(x, y0, x + 3.2, y1, col); f.shade(x, y0, x + 1.6, y1, 0.6, 1.25, False); f.shade(x + 1.6, y0, x + 3.2, y1, 1.25, 0.6, False)
    f.rect(0, y1, W, y1 + 1, lip); f.shade(0, y1 + 1, W, y1 + 5, 0.45, 1.0)


def lantern(f, x, y, k=1.0):
    neon(f, x - 2 * k, y, x + 2 * k, y + 5 * k, "ff4a2a", 1.4)
    f.poly([(x + np.cos(a) * 2.6 * k, y + 2.6 * k + np.sin(a) * 2.7 * k) for a in np.arange(0, 6.28, 0.4)], "e2321c")
    for d in (-1.1, 0.5):
        f.shade(x + d * k, y + 0.5, x + (d + 0.35) * k, y + 5 * k, 0.72)
    f.rect(x - 1.4 * k, y - 0.7, x + 1.4 * k, y, "f0c450"); f.rect(x - 1.4 * k, y + 5.2 * k, x + 1.4 * k, y + 5.9 * k, "f0c450")
    f.rect(x - 0.2, y + 5.9 * k, x + 0.2, y + 9 * k, "f0c450")


def chinashop(f, st, wall):
    """차이나타운의 1층: 붉은 기둥 사이의 가게와 물건을 쌓은 좌판"""
    f.rect(0, 0, W, 24, wall); f.rect(0, 22.6, W, 24, "e8b840"); f.shade(0, 23.6, W, 24, 0.6)
    f.glass(0, 24, W, 68, 0 if st in (1, 2) else st, "4a3426", f.seed + 9, 0.3)
    r = np.random.default_rng(f.seed + 21)
    if st != 5:
        dim = 1.0 if st == 3 else 0.55
        for row in (40, 50):
            for x in np.arange(4.4, 28, 2.6):
                f.rect(x, row - 3 - r.random() * 4, x + 2, row, rgb(["c8322a", "e0a838", "3f8a5a", "e8e0d0"][r.integers(4)]) * dim)
            f.rect(3, row, 29, row + 0.8, "5a3a20")
        f.rect(3.4, 58, 28.6, 68, "8a5a34")                    # 좌판에 담긴 과일과 채소
        for i in range(34):
            x, y = 4.4 + r.random() * 23, 56 + r.random() * 4
            f.poly([(x + np.cos(a) * 1.2, y + np.sin(a) * 1.1) for a in np.arange(0, 6.28, 0.9)], ["e07a28", "c8342a", "7aa83a", "e8c848"][int(x // 6.2) % 4])
        f.shade(3.4, 61, 28.6, 62, 0.7)
    f.shade(0, 24, W, 28, 0.45, 1.0)
    f.rect(0, 68, W, 72, "77706a"); ground_line(f)
    for x in (0, 29):
        f.rect(x, 24, x + 3, 69, "a81e16"); f.shade(x, 24, x + 1.5, 69, 0.7, 1.35, False); f.shade(x + 1.5, 24, x + 3, 69, 1.35, 0.7, False)
    if st == 5:
        slats(f, 3, 24, 29, 68, "7a2a20", 1.9)


def chinared(f, g, st):
    """붉은 기둥과 초록 난간의 발코니"""
    f.rect(0, 0, W, f.h, "c8b088"); plain(f, 0.06)
    if g:
        chinashop(f, st, "2f6a50")
        return
    tiles(f, 0, 5.5, "2b7355")
    f.glass(4, 10, 28, 46, st, "4e3626", f.seed + 3, 0.3)
    f.shade(4, 10, 28, 20, 0.5, 1.0)
    if st != 5:
        f.frame(4, 10, 28, 46, "8a1d16", 0.9, (0.25, 0.5, 0.75), (0.28,))
    for x in (0, 29.4):
        f.rect(x, 6, x + 2.6, f.h, "b8241a"); f.shade(x, 6, x + 1.3, f.h, 0.7, 1.35, False); f.shade(x + 1.3, 6, x + 2.6, f.h, 1.35, 0.7, False)
    f.rect(0, 35, W, 36.4, "2f7a5a"); f.rect(0, 47.5, W, 50, "2f7a5a"); f.shade(0, 49.4, W, 50, 0.6); f.shade(0, 50, W, 54, 0.55, 1.0)
    for x in np.arange(1, W, 5.0):                             # 네모난 무늬의 난간
        f.rect(x, 36, x + 0.6, 48, "2f7a5a"); f.rect(x, 39, x + 3.4, 39.6, "e8b840"); f.rect(x + 2.8, 39, x + 3.4, 45, "e8b840"); f.rect(x + 1.4, 44.4, x + 3.4, 45, "e8b840")
    if f.seed % 2 == 0:
        lantern(f, 16, 14)
    else:
        for i in range(12):                                    # 난간에 내놓은 화분
            x = 5 + i * 1.9
            f.poly([(x + np.cos(a) * 1.7, 34 + np.sin(a) * 1.8) for a in np.arange(0, 6.28, 0.9)], ["4c7a3a", "6a9a48", "d8543f"][i % 3])


def chinagold(f, g, st):
    """노란 벽과 둥근 달창"""
    f.rect(0, 0, W, f.h, "d9a441"); plain(f, 0.07)
    if g:
        chinashop(f, st, "a81e16")
        return
    tiles(f, 0, 5.5, "9c2a1e")
    if f.seed % 2:
        ring = [(16 + np.cos(a) * 12.4, 28 + np.sin(a) * 14.6) for a in np.arange(0, 6.28, 0.15)]
        f.poly(ring, "8a1d16")
        f.glass(7, 16, 25, 40, st, "4e3626", f.seed, 0.35)
        hole = Image.new("L", (W * Q, f.h * Q), 0)
        ImageDraw.Draw(hole).ellipse([5.4 * Q, 15.2 * Q, 26.6 * Q, 40.8 * Q], fill=255)
        m = np.asarray(hole, np.float32)[..., None] / 255
        warm = {3: "ffcf8a", 4: "0b0d10", 5: "8a6a44"}.get(st, "453a34")
        f.a[..., :3] = f.a[..., :3] * (1 - m) + rgb(warm) * m
        for d in (-6, 0, 6):
            f.rect(16 + d - 0.4, 16 + abs(d) * 0.35, 16 + d + 0.4, 40 - abs(d) * 0.35, "c88f2c"); f.rect(6 + abs(d) * 0.3, 28 + d - 0.4, 26 - abs(d) * 0.3, 28 + d + 0.4, "c88f2c")
    else:
        f.window(5, 12, 27, 43, st, "8a1d16", 0.9, (0.33, 0.66), (0.33, 0.66), "4e3626", 0.35, "a81e16", "a81e16")
    f.rect(0, 48, W, 50, "a81e16"); f.shade(0, 49.4, W, 50, 0.6)
    for x in np.arange(0, W, 4):
        f.rect(x + 0.6, 50.4, x + 2.8, 52.6, "2b7355")


def chinabrick(f, g, st):
    """오래된 벽돌 상가: 비상계단에 빨래가 널리고 세로 현수막이 걸렸어요"""
    f.bricks("a4604a", joint="b3aca0"); plain(f, 0.06)
    if g:
        chinashop(f, st, "1f5a48" if f.seed % 2 else "8a1d16")
        return
    for x in (3.5, 18.5):
        f.window(x, 9, x + 10, 40, st, "e9e2d2", 0.7, (), (0.5,), "38474c", 0.5, "d9cbaa", "d9cbaa")
    f.rect(0, 49, W, 51, "3f8a68"); f.shade(0, 50.4, W, 51, 0.6)
    if f.seed % 2:
        f.rect(13.7, 5, 18.3, 48, "c8281c"); f.shade(13.7, 5, 14.2, 48, 0.7)
        for i, c in enumerate("福壽喜財"):
            text(f, 16, 11 + i * 10, c, 4.4, "ffe08a")


# ------------------------------------------------------------ 바닷가 언덕의 도시
def victorian(f, g, st):
    """파스텔 목조 집: 튀어나온 창과 흰 장식"""
    f.rect(0, 0, W, f.h, "f4f4f2")
    for y in np.arange(0, f.h, 2.4):
        f.shade(0, y, W, y + 0.4, 0.82)
    plain(f, 0.03)
    trim = "ffffff"
    if g and f.seed % 2 == 0:                                  # 계단과 현관
        f.rect(6, 14, 26, 60, trim); f.rect(8, 17, 24, 60, "c9c4ba"); f.rect(10, 24, 22, 60, "7a4a34")
        f.glass(12, 27, 20, 42, st, "4a5a60", f.seed, 0.4); f.shade(8, 17, 24, 22, 0.5, 1.0)
        for i in range(4):
            f.rect(7 - i, 60 + i * 3, 25 + i, 63 + i * 3, [214 - i * 14] * 3); f.shade(7 - i, 60 + i * 3, 25 + i, 60.6 + i * 3, 1.15)
        ground_line(f)
        return
    y0, y1 = (18, 52) if g else (9, 43)
    f.shade(1.5, y0 - 5, 3.5, y1 + 6, 0.7, 1.0, False)
    f.rect(3, y0 - 5, 29, y1 + 6, "fafaf8"); f.shade(3, y0 - 5, 8.4, y1 + 6, 0.8, 0.9, False); f.shade(23.6, y0 - 5, 29, y1 + 6, 0.76, 0.66, False); f.shade(29, y0 - 5, 31, y1 + 6, 0.66, 1.0, False)
    for x0, x1 in ((4, 7.8), (10, 22), (24.2, 28)):
        f.window(x0, y0, x1, y1, st, trim, 0.7, (), (0.5,), "4a606a", 0.65)
    f.rect(2.4, y0 - 6.4, 29.6, y0 - 4, trim); f.shade(2.4, y0 - 4.5, 29.6, y0 - 4, 0.7)
    f.rect(2.4, y1 + 2, 29.6, y1 + 3.4, trim); f.shade(2.4, y1 + 3, 29.6, y1 + 3.4, 0.7)
    for x in np.arange(4, 28, 3):
        f.rect(x, y1 + 4.2, x + 1.8, y1 + 5.4, "d8d4ca")
    if g:
        f.rect(0, 62, W, 72, "b8b2a6"); ground_line(f)
    else:
        f.rect(0, f.h - 1.4, W, f.h, trim); f.shade(0, f.h - 0.4, W, f.h, 0.7)


def clapboard(f, g, st):
    """바닷가 가게: 하얀 널판과 줄무늬 차양"""
    f.rect(0, 0, W, f.h, "f6f6f4")
    for x in np.arange(0, W, 2.7):
        f.shade(x, 0, x + 0.4, f.h, 0.82)
    plain(f, 0.04)
    if g:
        f.rect(0, 0, W, 20, "f6f6f4"); f.rect(0, 19, W, 20.5, "ffffff")
        f.glass(3, 28, 29, 60, 0 if st in (1, 2) else st, "4a6670", f.seed + 4, 0.55); f.frame(3, 28, 29, 60, "ffffff", 1.0, (0.5,), (0.3,))
        awning(f, 20.5, 30, "f8f8f6", "8fb4bc")
        f.rect(0, 62, W, 72, "a89a86"); ground_line(f)
    else:
        f.window(8, 10, 24, 41, st, "ffffff", 1.0, (0.5,), (0.5,), "4a6670", 0.6, "ffffff", "ffffff")
        f.rect(4.2, 9, 7, 42, "c8d4d6"); f.rect(25, 9, 27.8, 42, "c8d4d6")
        for y in np.arange(10, 41, 1.6):
            f.shade(4.2, y, 7, y + 0.5, 0.75); f.shade(25, y, 27.8, y + 0.5, 0.75)


# ------------------------------------------------------------ 재즈의 도시
def creole(f, g, st):
    """쇠를 꼬아 만든 발코니와 높은 덧문"""
    f.rect(0, 0, W, f.h, "f0ece4"); plain(f, 0.09)
    f.speckle(0.1, 5, 7)
    iron = "1d2a26"
    shut = ["2f5a4a", "3a5a78"][f.seed % 2]
    y0, y1 = (17, 66) if g else (6, 48)
    f.window(9.5, y0, 22.5, y1, st, "f4f0e6", 0.8, (0.5,), (0.3, 0.65), "3c484c", 0.5)
    for x in (4.6, 22.9):
        f.rect(x, y0, x + 4.6, y1, shut)
        for y in np.arange(y0 + 1, y1 - 1, 1.5):
            f.shade(x + 0.6, y, x + 4, y + 0.5, 0.62)
    if g:
        f.rect(0, 0, W, 3, "5a4a3a"); f.shade(0, 3, W, 14, 0.42, 1.0)      # 위 발코니의 그늘
        f.rect(0, 66, W, 72, "9a8f80"); ground_line(f)
        f.rect(1, 0, 2.3, 72, iron)
        return
    f.shade(0, 0, W, 8, 0.6, 1.0)
    for x in (1, W - 0.6):
        f.rect(x, 0, x + 1.0, f.h, iron)
    f.rect(0, 33, W, 34.2, iron); f.rect(0, 49.6, W, 52.4, iron); f.shade(0, 52.4, W, 54, 0.5)
    im = Image.new("L", (W * Q, f.h * Q), 0)
    d = ImageDraw.Draw(im)
    for i in range(4):                                         # 소용돌이 무늬 난간
        x = i * 8
        d.rectangle([x * Q, 34 * Q, (x + 0.5) * Q, 50 * Q], fill=255)
        for cx, cy in ((x + 2.6, 38), (x + 5.8, 45.6), (x + 5.8, 38), (x + 2.6, 45.6)):
            d.ellipse([(cx - 1.7) * Q, (cy - 2.6) * Q, (cx + 1.7) * Q, (cy + 2.6) * Q], outline=255, width=int(0.55 * Q))
        d.ellipse([(x + 3.4) * Q, 41 * Q, (x + 5) * Q, 42.6 * Q], fill=255)
        d.polygon([((x + 1) * Q, 0), ((x + 7) * Q, 0), ((x + 4) * Q, 3.4 * Q)], outline=255)
    m = np.asarray(im, np.float32)[..., None] / 255
    f.a[..., :3] = f.a[..., :3] * (1 - m) + rgb(iron) * m
    if f.seed % 2 == 0:                                        # 늘어진 고사리 화분
        for i in range(16):
            a = i * 0.4
            f.poly([(16, 9), (16 + np.cos(a) * 5, 11 + abs(np.sin(a)) * 6), (16 + np.cos(a) * 4, 12 + abs(np.sin(a)) * 6)], ["4c7a3a", "6a9a48"][i % 2])


# ------------------------------------------------------------ 대학 도시
def gothic(f, g, st):
    """담쟁이가 덮은 돌 건물: 뾰족한 창"""
    concrete(f, "b7ab93", (), ())
    r = np.random.default_rng(f.seed)
    for j, y in enumerate(np.arange(0, f.h, 4.5)):
        f.shade(0, y, W, y + 0.3, 0.78)
        for x in np.arange((j % 2) * 4, W, 8):
            f.shade(x, y, x + 0.3, y + 4.5, 0.8); f.shade(x, y, x + 8, y + 4.5, 0.92 + 0.14 * r.random())
    f.rect(0, 0, 3.6, f.h, "cabfa8"); f.shade(3.6, 0, 5.2, f.h, 0.62, 1.0, False)
    y0, y1 = (20, 58) if g else (13, 45)
    for x in (7.5, 19):
        f.poly([(x - 1.2, y1 + 1), (x - 1.2, y0), (x + 4.75, y0 - 9.6), (x + 10.7, y0), (x + 10.7, y1 + 1)], "d6ccb6")
        f.glass(x, y0, x + 9.5, y1, st, "3c4650", f.seed + int(x), 0.45)
        f.poly([(x, y0 + 0.4), (x + 4.75, y0 - 7.6), (x + 9.5, y0 + 0.4)], {3: "ffd08a", 5: "8a6a44"}.get(st, "2c343c"))
        if st != 5:
            f.rect(x + 4.4, y0 - 7, x + 5.1, y1, "6a6252")
            for y in np.arange(y0 + 4, y1, 6):
                f.rect(x, y, x + 9.5, y + 0.4, "6a6252")
    if g:
        f.rect(0, 62, W, 72, "8f8570"); f.shade(0, 62, W, 62.6, 1.3); ground_line(f)
    n = noise(f.h * Q, W * Q, 9 * Q, f.seed + 50) + 0.35 * noise(f.h * Q, W * Q, 1.2 * Q, f.seed + 51)
    ivy = np.clip((n - (0.92 if f.seed % 2 else 1.0)) * 14, 0, 1)[..., None]
    leaf = rgb("4f6a34")[None, None] * (0.55 + 0.9 * noise(f.h * Q, W * Q, 0.9 * Q, f.seed + 52))[..., None]
    f.a[..., :3] = f.a[..., :3] * (1 - ivy) + leaf * ivy


def palace(f, g, st):
    """놀이동산의 성: 상아빛 다듬은 돌벽. 한 칸은 길고 둥근 창, 다음 칸은 버팀 기둥 (var로 갈려요)"""
    odd = f.seed % 2 == 0
    concrete(f, "d0c3a8", (), ())
    r = np.random.default_rng(f.seed)
    for j, y in enumerate(np.arange(0, f.h, 6)):
        for x in np.arange((j % 2) * 5.33 - 5.33, W, 10.67):
            f.shade(x, y, x + 10.67, y + 6, 0.88 + 0.2 * r.random()); f.shade(x, y, x + 0.5, y + 6, 0.74)
        f.shade(0, y, W, y + 0.5, 0.72)
    if odd:                                                    # 버팀 기둥
        f.shade(24, 0, 28, f.h, 0.6, 1.0, False)
        f.rect(9, 0, 24, f.h, "e0d4bb")
        for j, y in enumerate(np.arange(0, f.h, 6)):
            f.shade(9, y, 24, y + 6, 0.92 + 0.13 * r.random()); f.shade(9, y, 24, y + 0.5, 0.76); f.shade(9 + (5 if j % 2 else 10), y, 9.5 + (5 if j % 2 else 10), y + 6, 0.78)
        f.shade(9, 0, 9.8, f.h, 1.14); f.shade(23, 0, 24, f.h, 0.8)
    else:
        y0, y1 = (26, 62) if g else (16, 46)
        cx, half = 16, 9
        def bow(grow, col, low):
            f.poly([(cx - half - grow, low), (cx - half - grow, y0)] + [(cx - np.cos(a) * (half + grow), y0 - np.sin(a) * (half + grow)) for a in np.linspace(0, np.pi, 28)] + [(cx + half + grow, y0), (cx + half + grow, low)], col)
        bow(3.2, "8d816b", y1 + 1.8); bow(2.6, "efe6d2", y1 + 1.2)
        bow(0, {3: "ffd08a", 5: "8a6a44"}.get(st, "22354e"), y1)
        f.glass(cx - half, y0, cx + half, y1, st, "2c4766", f.seed, 0.6)
        if st != 5:
            f.rect(cx - 0.6, y0 - half, cx + 0.6, y1, "e8deca")
            for y in np.arange(y0, y1 - 2, 10):
                f.rect(cx - half, y, cx + half, y + 0.8, "e8deca")
        f.rect(cx - half - 3.6, y1 + 1.2, cx + half + 3.6, y1 + 3.6, "efe6d2"); f.shade(cx - half - 3.6, y1 + 3.6, cx + half + 3.6, y1 + 5.6, 0.62)
    if g:
        f.rect(0, 65, W, 72, "a5987e"); f.shade(0, 65, W, 65.7, 1.25); ground_line(f)
        f.rect(0, 0, W, 2.6, "efe6d2"); f.rect(0, 2.6, W, 3.8, "c89a3c"); f.shade(0, 3.8, W, 7, 0.6, 1.0)
    plain(f, 0.04)


# ------------------------------------------------------------ 옛 성곽 도시
def hanok(f, g, st):
    """흰 회벽과 나무 기둥, 한지를 바른 창살문"""
    f.rect(0, 0, W, f.h, "ece4d2"); plain(f, 0.05)
    wood = "5c3c26"
    top, low = (12, 56) if g else (6, 45)
    f.rect(0, 0, W, 4, wood); f.shade(0, 4, W, 13, 0.42, 1.0); f.rect(0, top - 2.6, W, top, wood); f.rect(0, low, W, low + 3, wood)
    f.glass(4, top, 28, low, st, "cdbf9f", f.seed, 0.1)
    if st in (0, 1, 2):
        f.rect(4, top, 28, low, "d8ccae"); f.shade(4, top, 28, top + 8, 0.7, 1.0); f.speckle(0.04, 3, 4)
    elif st == 3:
        f.rect(4, top, 28, low, "ffdc9c"); f.shade(4, top, 28, low, 1.0, 0.8)
    if st != 5:
        f.frame(4, top, 28, low, wood, 1.1, (0.25, 0.5, 0.75), ())
        for x in np.arange(6, 28, 2):
            f.rect(x, top, x + 0.4, low, "7a5438")
        for y in (top + 5, top + 8, (top + low) / 2 - 1.6, (top + low) / 2 + 1.6, low - 8, low - 5):
            f.rect(4, y, 28, y + 0.45, "7a5438")
    for x in (0, 29):
        f.rect(x, 0, x + 3, f.h, wood); f.shade(x, 0, x + 1.5, f.h, 0.75, 1.3, False); f.shade(x + 1.5, 0, x + 3, f.h, 1.3, 0.75, False)
    if g:
        f.rect(0, 59, W, 64, "6f4a30"); f.shade(0, 59, W, 59.7, 1.5)       # 툇마루
        f.rect(0, 64, W, 72, "8d8a82"); f.shade(0, 64, W, 67, 0.5, 0.9)
        for x in (9, 21):
            f.shade(x, 64, x + 0.5, 72, 0.7)
        ground_line(f)


# ------------------------------------------------------------ 운하의 도시
def gable(f, g, st):
    """좁고 높은 벽돌집: 흰 틀의 큰 창"""
    f.bricks("f2eae4", bw=3.6, bh=1.3, joint="d8d2ca", vary=0.12); plain(f, 0.05)
    y0, y1 = (20, 58) if g else (8, 44)
    if g and f.seed % 2 == 0:
        f.rect(8, 14, 24, 68, "ffffff"); f.rect(10, 22, 22, 68, "2c4a3c"); f.glass(10, 15, 22, 21, st, "4a5a60", 3, 0.4)
        for y in (26, 46):
            f.shade(12, y, 20, y + 0.6, 0.6); f.shade(12, y + 16, 20, y + 16.6, 1.6)
        f.rect(20, 45, 21, 47, "e0b850")
    else:
        for x in (3.4, 17.4):
            f.window(x, y0, x + 11.2, y1, st, "ffffff", 1.0, (0.5,), (0.33, 0.66), "4a5e68", 0.65, "f6f4ee", "f6f4ee")
    if g:
        f.rect(0, 66, W, 72, "8b8478"); ground_line(f)
    elif f.seed % 2 == 0:                                      # 창틀의 꽃 상자
        r = np.random.default_rng(f.seed)
        for x in (3.4, 17.4):
            f.rect(x - 0.6, 44, x + 11.8, 47.4, "5a4232")
            for i in range(22):
                a, b = x + r.random() * 11, 41.6 + r.random() * 4
                f.poly([(a - 0.9, b), (a, b - 1), (a + 0.9, b), (a, b + 1)], ["d8443c", "4f7a3a", "f0a0b0", "5f8f44"][i % 4])


# ------------------------------------------------------------ 놀이공원의 도시, 카지노의 도시
def resort(f, g, st):
    """파스텔 회벽의 휴양 호텔: 아치 발코니"""
    f.rect(0, 0, W, f.h, "f8f4ee"); plain(f, 0.04)
    if g:
        f.rect(0, 0, W, 10, "ffffff"); f.shade(0, 9.4, W, 10, 0.6)
        f.shade(4, 18, 28, 66, 0.42)
        f.glass(6, 30, 26, 66, 0 if st in (1, 2) else st, "4a6670", f.seed, 0.4); f.frame(6, 30, 26, 66, "ffffff", 0.9, (0.5,), ())
        f.poly([(4, 30)] + [(16 + np.cos(a) * 12, 30 - np.sin(a) * 12) for a in np.arange(3.14, -0.01, -0.2)] + [(28, 30), (28, 10), (4, 10)], "f8f4ee")
        f.rect(0, 10, 4, 68, "ffffff"); f.rect(28, 10, W, 68, "ffffff"); f.shade(4, 24, 5.4, 66, 0.6, 1.0, False)
        f.rect(0, 67, W, 72, "c8b89c"); ground_line(f)
        return
    f.window(4.5, 9, 27.5, 47, st, "ffffff", 0.9, (0.5,), (), "3f6a78", 0.7)
    f.shade(4.5, 9, 27.5, 17, 0.55, 1.0)
    f.rect(2.5, 33, 29.5, 34.6, "ffffff"); f.rect(2.5, 48, 29.5, 51, "ffffff"); f.shade(2.5, 50.3, 29.5, 51, 0.65); f.shade(2.5, 51, 29.5, 54, 0.7, 1.0)
    for x in np.arange(3, 29, 2.2):
        f.rect(x, 34.6, x + 0.9, 48, "ffffff"); f.shade(x + 0.6, 34.6, x + 0.9, 48, 0.7)


def casino(f, g, st):
    """금빛 유리와 줄지어 박힌 전구"""
    f.glass(0, 0, W, f.h, st if st != 5 else 0, "7a5a24", f.seed, 0.75)
    f.rect(0, f.h - 9, W, f.h, "5e1420"); f.rect(0, f.h - 9, W, f.h - 8, "f0c860"); f.rect(0, f.h - 1, W, f.h, "f0c860")
    for x in np.arange(2, W, 4):
        neon(f, x - 0.5, f.h - 5.4, x + 0.5, f.h - 4.4, "ffe08a", 1.0)
    f.rect(0, 0, 3.4, f.h, "e0b458"); f.shade(0, 0, 1.7, f.h, 0.7, 1.3, False); f.shade(1.7, 0, 3.4, f.h, 1.3, 0.7, False)
    if g:
        f.glass(3.4, 10, W, 63, 0 if st in (1, 2) else st, "4a2a20", f.seed + 3, 0.35)
        f.rect(3.4, 0, W, 10, "5e1420"); f.rect(3.4, 9, W, 10, "f0c860")
        for x in np.arange(5.5, W, 3):
            neon(f, x - 0.5, 4.4, x + 0.5, 5.4, "ff8ac0" if int(x) % 2 else "ffe08a", 1.0)
        f.rect(17, 10, 18, 63, "e0b458")
        f.rect(0, 63, W, 72, "2a1c20"); ground_line(f)


# ------------------------------------------------------------ 녹슨 공업 도시, 산골, 서부, 숲속 마을
def loft(f, g, st):
    """오래된 공장을 고친 벽돌 건물: 잘게 나뉜 커다란 쇠창"""
    f.bricks("7c4434", joint="8a7a6e", vary=0.28); plain(f, 0.1); f.speckle(0.16, 8, 6)
    y0, y1 = (14, 60) if g else (7, 46)
    f.window(3.5, y0, 28.5, y1, st, "2e3a38", 0.7, (0.2, 0.4, 0.6, 0.8), (0.2, 0.4, 0.6, 0.8), "4a5a58", 0.5, "a8937c", "a8937c")
    if st in (0, 1) and f.seed % 2:                            # 깨지고 판자로 갈아 끼운 칸
        k = (y1 - y0) / 5
        f.rect(8.5, y0 + k, 13.5, y0 + 2 * k, "8a7250"); f.rect(18.5, y0 + 3 * k, 23.5, y0 + 4 * k, "0d1012")
    f.shade(5, y1 + 2, 9, f.h, 0.75, 1.0)                      # 창틀 아래로 흐른 녹물
    if g:
        f.rect(0, 64, W, 72, "6d655c"); ground_line(f)


def timber(f, g, st):
    """하얀 벽에 어두운 나무 뼈대가 드러난 산골 집"""
    f.rect(0, 0, W, f.h, "efe6d2"); plain(f, 0.06)
    wood = "4e3324"
    if g:
        f.rect(0, 58, W, 72, "93897a"); plain(f, 0.02); ground_line(f)
    low = 58 if g else f.h
    for x in (0, 29):
        f.rect(x, 0, x + 3, low, wood)
    for y in (0, low - 3):
        f.rect(0, y, W, y + 3, wood)
    if f.seed % 2:
        for a, b in (((3, low - 3), (15, 3)), ((29, low - 3), (17, 3))):
            f.poly([(a[0] - 1.4, a[1]), (a[0] + 1.4, a[1]), (b[0] + 1.4, b[1]), (b[0] - 1.4, b[1])], wood)
        f.rect(14.6, 3, 17.4, low - 3, wood); f.rect(3, low * 0.5, 29, low * 0.5 + 2.6, wood)
    else:
        y0 = 18 if g else 11
        f.window(8, y0, 24, y0 + 25, st, "f4ecd8", 0.9, (0.5,), (0.33, 0.66), "4a5a5e", 0.55)
        f.rect(4, y0, 7.4, y0 + 25, "3f6a4a"); f.rect(24.6, y0, 28, y0 + 25, "3f6a4a")
        r = np.random.default_rng(f.seed)
        f.rect(7, y0 + 25, 25, y0 + 28, "5a3a26")
        for i in range(34):
            a, b = 7 + r.random() * 18, y0 + 22.6 + r.random() * 4
            f.poly([(a - 1, b), (a, b - 1.1), (a + 1, b), (a, b + 1.1)], ["d8342c", "4f7a3a", "e85a4a", "5f8f44"][i % 4])


def western(f, g, st):
    """널판을 세로로 이은 서부 거리의 가게"""
    f.rect(0, 0, W, f.h, "d8c4a8")
    r = np.random.default_rng(f.seed)
    for x in np.arange(0, W, 3.2):
        f.shade(x, 0, x + 3.2, f.h, 0.86 + 0.26 * r.random()); f.shade(x, 0, x + 0.4, f.h, 0.5)
    plain(f, 0.12)
    if g:
        f.rect(0, 14, W, 17, "6a4a30"); f.shade(0, 17, W, 30, 0.38, 1.0)   # 길가로 뻗은 지붕의 그늘
        f.window(5, 28, 27, 56, st, "5a3c26", 1.1, (0.5,), (0.5,), "4a4a40", 0.4)
        f.rect(1, 17, 3.2, 66, "7a583a"); f.shade(2.4, 17, 3.2, 66, 0.6)
        f.rect(0, 64, W, 72, "8a6a48"); f.shade(0, 64, W, 64.7, 1.4); ground_line(f)
    else:
        f.window(9, 13, 23, 40, st, "5a3c26", 1.1, (0.5,), (0.5,), "4a4a40", 0.45, "8a6a48", "8a6a48")


def log(f, g, st):
    """통나무집"""
    f.rect(0, 0, W, f.h, "8a5f3a")
    for i, y in enumerate(np.arange(0, f.h, 6)):
        f.shade(0, y, W, y + 3, 0.62, 1.22); f.shade(0, y + 3, W, y + 5.3, 1.22, 0.8); f.rect(0, y + 5.3, W, y + 6, "c0ab86"); f.shade(0, y + 5.3, W, y + 6, 0.7)
    plain(f, 0.12)
    if f.seed % 2:
        y0 = 20 if g else 12
        f.window(8, y0, 24, y0 + 26, st, "5a3820", 1.3, (0.5,), (0.5,), "3f4e52", 0.5, "6a4428", "6a4428")
    if g:
        f.rect(0, 66, W, 72, "7d776c"); ground_line(f)


STYLES = {"curtain": curtain, "bronze": bronze, "diagrid": diagrid, "garden": garden, "brownstone": brownstone, "chinared": chinared, "chinagold": chinagold, "chinabrick": chinabrick,
          "victorian": victorian, "clapboard": clapboard, "creole": creole, "gothic": gothic, "palace": palace, "hanok": hanok, "gable": gable, "resort": resort, "casino": casino, "loft": loft, "timber": timber, "western": western, "log": log}


def one_style(name):
    out = {}
    for row, h in (("g", GH), ("u", UH)):
        for st in range(6):
            for var in range(2):
                f = Face(W, h, seed=st * 2 + var + 1)
                STYLES[name](f, row == "g", st)
                out[f"fac_{name}_{row}_{st}_{var}"] = f.out()
    return out


# ------------------------------------------------------------ 지붕 앞에 세우는 장식 벽 (두 칸 폭 64)
def crowns():
    out = {}
    def shape(h, pts, col, lines=()):
        f = Face(64, h, clear=True)
        f.poly(pts, col)
        f.speckle(0.08, 0.6)
        return f
    # 계단처럼 올라가는 운하 집의 박공
    f = shape(40, [(0, 40), (0, 26), (8, 26), (8, 18), (17, 18), (17, 9), (25, 9), (25, 2), (39, 2), (39, 9), (47, 9), (47, 18), (56, 18), (56, 26), (64, 26), (64, 40)], "efe6df")
    for x0, x1, y in ((0, 8, 26), (8, 17, 18), (17, 25, 9), (25, 39, 2), (39, 47, 9), (47, 56, 18), (56, 64, 26)):
        f.rect(x0, y, x1, y + 2, "ffffff"); f.shade(x0, y + 1.5, x1, y + 2, 0.6)
    f.poly([(27, 32), (27, 20), (32, 15), (37, 20), (37, 32)], "ffffff"); f.poly([(28.4, 31), (28.4, 20.6), (32, 17), (35.6, 20.6), (35.6, 31)], "27333a")
    out["crown_gable"] = f.out()
    # 뾰족한 빅토리아풍 박공
    f = shape(36, [(2, 36), (2, 30), (32, 3), (62, 30), (62, 36)], "f4f4f2")
    for y in np.arange(4, 36, 2.4):
        w = max(0, (y - 3) / 27 * 30)
        f.shade(max(2, 32 - w), y, min(62, 32 + w), y + 0.4, 0.82)
    for a, b in (((2, 30), (32, 3)), ((62, 30), (32, 3))):
        f.poly([(a[0], a[1] + 3.4), (a[0], a[1] - 0.6), (b[0], b[1] - 2.4), (b[0], b[1] + 3)], "ffffff")
    f.poly([(26, 30), (26, 20), (32, 14), (38, 20), (38, 30)], "ffffff"); f.poly([(27.6, 29), (27.6, 20.6), (32, 16.4), (36.4, 20.6), (36.4, 29)], "3a4c56")
    f.rect(0, 33, 64, 36, "ffffff"); f.shade(0, 35, 64, 36, 0.7)
    out["crown_victorian"] = f.out()
    # 서부 거리의 가짜 앞벽
    f = shape(30, [(1, 30), (1, 12), (12, 12), (12, 4), (52, 4), (52, 12), (63, 12), (63, 30)], "d8c4a8")
    for x in np.arange(0, 64, 3.2):
        f.shade(x, 0, x + 0.4, 30, 0.55)
    f.rect(1, 12, 12, 14, "6a4a30"); f.rect(52, 12, 63, 14, "6a4a30"); f.rect(11, 3, 53, 5.6, "6a4a30")
    out["crown_western"] = f.out()
    # 성벽 같은 돌림
    f = Face(64, 13, clear=True)
    f.rect(0, 6, 64, 13, "c4b9a2"); f.shade(0, 12, 64, 13, 0.6)
    for x in np.arange(0, 64, 10.667):
        f.rect(x + 1.6, 0, x + 8, 6.4, "c4b9a2"); f.rect(x + 1.2, 0, x + 8.4, 1.2, "ddd3bf")
    f.speckle(0.1, 0.6)
    out["crown_gothic"] = f.out()
    # 성의 총안
    f = Face(64, 26, clear=True)
    f.rect(0, 11, 64, 26, "d2c5aa"); f.rect(0, 21, 64, 22.6, "c89a3c"); f.shade(0, 22.6, 64, 26, 0.62)
    for x in np.arange(0, 64, 16):
        f.rect(x + 2.5, 0, x + 12.5, 11.4, "dccfb6"); f.rect(x + 2, 0, x + 13, 2.2, "f4ecda"); f.shade(x + 2, 2, x + 13, 2.6, 0.7)
    f.speckle(0.08, 0.6)
    out["crown_palace"] = f.out()
    # 금빛 부챗살
    f = Face(64, 34, clear=True)
    f.poly([(0, 34), (0, 20), (12, 20), (18, 6), (32, 1), (46, 6), (52, 20), (64, 20), (64, 34)], "5e1420")
    for a in np.linspace(0.25, 2.9, 9):
        f.poly([(32 - 1, 33), (32 + np.cos(a) * 27, 33 - np.sin(a) * 27), (32 + 1, 33)], "e8b84c")
    for x in np.arange(2, 64, 4):
        neon(f, x - 0.6, 30, x + 0.6, 31.2, "ffe08a", 0.6)
    a = f.a[..., 3].copy()
    out["crown_casino"] = f.out()
    return out


# ------------------------------------------------------------ 번화가의 큰 화면
def screens():
    ads = [("새벽 콜라", "차갑게, 단숨에", "c4161c", "7a0a10", "ffffff"), ("LUNA", "가을 향수", "e8b8c8", "8a4a78", "ffffff"), ("뮤지컬 붉은 달", "전석 매진", "1a1030", "a8203a", "ffd86a"), ("NOVA 9", "손안의 우주", "0a1a3a", "2f7ad8", "ffffff"),
           ("한입버거", "지금 바로 아래층", "f0a81e", "c8421a", "ffffff"), ("SKY TOUR", "헬기로 보는 야경", "123a5a", "3ab0c8", "ffffff"), ("RUNFAST", "멈추지 마라", "f2f2ee", "a8b0b4", "16181a"), ("별밤쇼", "매일 밤 열한 시", "2a1248", "d8489a", "ffe08a")]
    out = {}
    for i, (name, line, a, b, ink) in enumerate(ads):
        w, h = 96 * Q, 104 * Q
        y, x = np.mgrid[0:h, 0:w].astype(np.float32)
        t = np.clip((x / w * 0.5 + y / h * 0.7), 0, 1)[..., None]
        im = rgb(a) * (1 - t) + rgb(b) * t
        r = np.random.default_rng(i + 3)
        for k in range(5):                                     # 큼직한 빛의 동그라미
            cx, cy, s = r.random() * w, r.random() * h * 0.7, (0.1 + 0.22 * r.random()) * w
            d = np.hypot(x - cx, y - cy)
            im += (np.clip(1 - d / s, 0, 1) ** 0.6 * 46 * (1 if k % 2 else -0.6))[..., None]
        p = Image.fromarray(np.clip(im, 0, 255).astype(np.uint8))
        d = ImageDraw.Draw(p)
        if i == 0:
            d.rounded_rectangle([w * 0.36, h * 0.1, w * 0.64, h * 0.56], 60, fill="#e8242a", outline="#ffffff", width=12)
            d.rectangle([w * 0.36, h * 0.26, w * 0.64, h * 0.4], fill="#ffffff")
        elif i == 4:
            d.pieslice([w * 0.26, h * 0.08, w * 0.74, h * 0.5], 180, 360, fill="#c8803a")
            for k, c in enumerate(("6aa83a", "7a3a1e", "e8b83a", "d8342a")):
                d.rounded_rectangle([w * 0.24, h * (0.295 + k * 0.05), w * 0.76, h * (0.345 + k * 0.05)], 20, fill="#" + c)
            d.rounded_rectangle([w * 0.27, h * 0.5, w * 0.73, h * 0.58], 40, fill="#c8803a")
            for k in range(9):
                d.ellipse([w * (0.33 + k * 0.042), h * (0.16 + 0.03 * (k % 3)), w * (0.345 + k * 0.042), h * (0.17 + 0.03 * (k % 3))], fill="#f4e0b0")
        elif i == 2:                                           # 붉은 달 앞에서 춤추는 두 사람
            d.ellipse([w * 0.27, h * 0.06, w * 0.73, h * 0.5], fill="#e0402a")
            for cx, k in ((0.42, 1), (0.58, -1)):
                d.ellipse([w * (cx - 0.03), h * 0.2, w * (cx + 0.03), h * 0.255], fill="#120a14")
                d.polygon([(w * (cx - 0.035), h * 0.26), (w * (cx + 0.035), h * 0.26), (w * (cx + 0.02), h * 0.37), (w * (cx - 0.1 * k + 0.05), h * 0.58), (w * (cx - 0.1 * k - 0.07), h * 0.58), (w * (cx - 0.02), h * 0.37)], fill="#120a14")
                d.line([(w * cx, h * 0.28), (w * (cx - 0.12 * k), h * 0.17)], fill="#120a14", width=16)
                d.line([(w * cx, h * 0.29), (w * (cx + 0.1 * k), h * 0.32)], fill="#120a14", width=16)
        elif i in (1, 7):                                      # 얼굴
            cx = w * 0.5
            d.ellipse([cx - w * 0.17, h * 0.07, cx + w * 0.17, h * 0.47], fill="#2a1a24")
            d.ellipse([cx - w * 0.115, h * 0.13, cx + w * 0.115, h * 0.45], fill="#e8c0a4")
            d.polygon([(cx - w * 0.28, h * 0.62), (cx - w * 0.09, h * 0.42), (cx + w * 0.09, h * 0.42), (cx + w * 0.28, h * 0.62)], fill="#2a1a24")
            d.ellipse([cx - w * 0.035, h * 0.36, cx + w * 0.035, h * 0.39], fill="#b8203a")
            for s in (-1, 1):
                d.ellipse([cx + s * w * 0.055 - w * 0.02, h * 0.26, cx + s * w * 0.055 + w * 0.02, h * 0.285], fill="#1a1418")
        elif i == 3:
            d.rounded_rectangle([w * 0.37, h * 0.06, w * 0.63, h * 0.58], 70, fill="#0c0e12", outline="#c8d4dc", width=10)
            d.ellipse([w * 0.42, h * 0.16, w * 0.58, h * 0.34], fill="#4ac8ff")
        elif i == 5:
            for k in range(14):
                hh = (0.12 + 0.3 * r.random()) * h
                d.rectangle([w * k / 14, h * 0.6 - hh, w * (k + 0.8) / 14, h * 0.6], fill="#0a2236")
                for m in range(8):
                    d.rectangle([w * (k + 0.2) / 14, h * 0.6 - hh + m * 40 + 14, w * (k + 0.55) / 14, h * 0.6 - hh + m * 40 + 28], fill="#ffd88a") if m * 40 + 40 < hh else None
        else:
            d.polygon([(w * 0.16, h * 0.44), (w * 0.5, h * 0.2), (w * 0.66, h * 0.22), (w * 0.86, h * 0.44), (w * 0.84, h * 0.52), (w * 0.16, h * 0.52)], fill="#16181a")
            d.polygon([(w * 0.3, h * 0.42), (w * 0.62, h * 0.27), (w * 0.4, h * 0.45)], fill="#e8421a")
        for s, yy, size in ((name, 0.73, 17), (line, 0.9, 8)):
            fnt = ImageFont.truetype(FONT, size * Q)
            while d.textlength(s, font=fnt) > w * 0.92:
                size -= 1; fnt = ImageFont.truetype(FONT, size * Q)
            d.text((w / 2, h * yy), s, font=fnt, fill="#" + ink, anchor="mm")
        f = Face(96, 104)
        f.a[..., :3] = np.asarray(p, np.float32)
        for yy in np.arange(0, 104, 1.0):                      # 화면의 가는 줄
            f.shade(0, yy, 96, yy + 0.4, 0.86)
        for box in ((0, 0, 96, 1.4), (0, 102.6, 96, 104), (0, 0, 1.4, 104), (94.6, 0, 96, 104)):
            f.rect(*box, "17191c")
        im = f.out()
        out[f"screen_{i}_b"], out[f"screen_{i}_a"] = im[:50 * 2], im[50 * 2:]
    return out


if __name__ == "__main__":
    import sys
    from multiprocessing import Pool
    names = sys.argv[2].split(",") if len(sys.argv) > 2 else list(STYLES)
    with Pool(6) as pool:
        all_ = {k: v for part in pool.map(one_style, names) for k, v in part.items()}
    rows = []
    for name in names:
        cols = [np.concatenate([all_[f"fac_{name}_u_{s}_{x % 2}"][..., :3] for s in ((0, 3, 1) if x % 2 else (2, 0, 3))] + [all_[f"fac_{name}_g_{(0, 3, 0, 5)[x]}_{x % 2}"][..., :3]]) for x in range(4)]
        rows.append(np.pad(np.concatenate(cols, 1), ((6, 6), (6, 6), (0, 0))))
    lines = [np.concatenate(rows[i:i + 7], 1) for i in range(0, len(rows), 7)]
    wide = max(l.shape[1] for l in lines)
    Image.fromarray(np.concatenate([np.pad(l, ((0, 0), (0, wide - l.shape[1]), (0, 0))) for l in lines])).save(sys.argv[1])
    ex = list(crowns().items()) + [(k, np.concatenate([v, screens_[k[:-1] + "a"]])) for screens_ in [screens()] for k, v in screens_.items() if k.endswith("b")]
    sheet = Image.new("RGB", (1700, 460), (90, 110, 130)); x = y = 0
    for k, v in ex:
        im = Image.fromarray(v)
        if x + im.width > 1700: x, y = 0, y + 220
        sheet.paste(im, (x, y), im); x += im.width + 8
    sheet.save(sys.argv[1].replace(".png", "_extra.png"))
