"""지하 연구소의 벽 네 가지 (한 칸 32 x 높이 72, lab.gd). sight.py가 civil.png에 모아요.
혼자 돌리면 한눈에 보는 그림을 만들어요: python labs.py 저장할파일.png"""
import sys

import numpy as np

from facades import Face, plain, text
from interiors import H, W
from metro import grime
from sewers import disc, drips, pipe


def panel(f, col, seam, y0=6, y1=62):
    """이음새가 보이는 매끈한 판"""
    f.rect(0, 0, W, H, col); plain(f, 0.03)
    for x in (0, 16):
        f.rect(x, y0, x + 0.6, y1, seam); f.shade(x + 0.6, y0, x + 1.2, y1, 1.12)
    f.rect(0, 33, W, 33.6, seam); f.shade(0, 33.6, W, 34.2, 1.12)


def strip(f, y, col, glow):
    """벽을 따라 켜진 빛줄"""
    f.shade(0, y - 5, W, y + 7, 1.12); f.rect(0, y - 1, W, y + 2.6, "2a3238"); f.rect(0, y, W, y + 1.7, col); f.rect(0, y + 0.4, W, y + 1.1, glow)


def screen(f, x0, y0, x1, y1, col, r):
    f.rect(x0 - 1, y0 - 1, x1 + 1, y1 + 1, "20262c"); f.rect(x0, y0, x1, y1, "0c181e")
    for i in range(int((y1 - y0) / 2.4)):
        f.rect(x0 + 1, y0 + 1 + i * 2.4, x0 + 2 + r.random() * (x1 - x0 - 3), y0 + 2 + i * 2.4, col)


def white(f, v):
    """하얀 실험실: 유리창 너머의 어두운 방, 화면, 배전판"""
    r = np.random.default_rng(v + 3)
    panel(f, "dfe6ea", "a9b6be"); strip(f, 9, "8fd8f0", "f0fdff"); f.rect(0, 63, W, H, "5d7480"); f.shade(0, 63, W, 64, 1.3)
    if v == 1:
        f.rect(3, 19, 29, 49, "8b9aa4"); f.rect(4.4, 20.4, 27.6, 47.6, "1c3440"); f.shade(4.4, 20.4, 27.6, 30, 1.35)
        f.poly([(8, 47), (18, 20.4), (22, 20.4), (12, 47)], "9ad0e0", 60); f.rect(9, 38, 13, 47.6, "3f7a78"); f.rect(19, 34, 23, 47.6, "3f7a78"); disc(f, 21, 38, 1.4, "b8f0d0")
    elif v == 2:
        screen(f, 6, 20, 26, 33, "5fe0b0", r); f.rect(8, 40, 24, 56, "b9c4ca"); f.shade(8, 55, 24, 56, 0.6)
        for i, c in enumerate(("e8483a", "f0b830", "4ac878")):
            disc(f, 12 + i * 4, 44, 1.2, c)
    elif v == 3:
        f.rect(5, 38, 27, 52, "f0f4f4"); f.shade(5, 51.2, 27, 52, 0.6); f.poly([(11, 41), (16, 50), (6, 50)], "e0a820"); text(f, 21, 45.5, "B3", 7, "2a3238")
    grime(f, 0.08, r)


def army(f, v):
    """군인들의 콘크리트: 국방색 띠와 위험 줄무늬, 굵은 전선관"""
    r = np.random.default_rng(v + 13)
    f.rect(0, 0, W, H, "8f9684"); f.speckle(0.08, 1.1); plain(f, 0.06); f.shade(0, 0, 0.6, H, 0.65)
    f.rect(0, 40, W, H, "5c6a4c"); f.rect(0, 39, W, 40.4, "e0b028")
    for q in ((4, 12), (28, 12), (4, 34), (28, 34)):
        disc(f, q[0], q[1], 0.9, "5a5f54")
    pipe(f, 4, 4, "4a5048", (10,)); pipe(f, 9, 2.4, "b8442e", (22,))
    if v == 1:
        f.rect(6, 45, 26, 61, "20221e")
        for i in range(5):
            f.poly([(6 + i * 5, 61), (9 + i * 5, 61), (13 + i * 5 if i < 4 else 26, 45), (10 + i * 5 if i < 4 else 26, 45)], "e0b028")
        f.rect(8, 49, 24, 57, "20221e"); text(f, 16, 53, "STOP", 5.2, "f0e8d0")
    elif v == 2:
        text(f, 16, 26, "B9", 13, "e8e6d8"); f.shade(0, 52, W, 52.6, 0.7)
    elif v == 3:
        f.rect(8, 18, 24, 36, "6a7060"); f.shade(8, 18, 24, 19, 1.35)
        for i in range(5):
            f.rect(10, 20.5 + i * 3, 22, 21.8 + i * 3, "2a2d28")
    drips(f, r, "4a4f42", 4, 0.3); grime(f, 0.26, r)


def red(f, v):
    """격리 구역: 때 묻은 상아색 타일과 붉은 띠, 손톱자국"""
    r = np.random.default_rng(v + 23)
    panel(f, "cfc4b4", "9a8c7c"); strip(f, 9, "ff7a5a", "ffe8d8"); f.rect(0, 40, W, 50, "b03a2c"); f.shade(0, 49, W, 50, 0.7); f.rect(0, 63, W, H, "6a4438")
    if v == 1:
        disc(f, 16, 27, 6.4, "b03a2c"); disc(f, 16, 27, 5.0, "cfc4b4")
        for a in (1.57, 3.66, 5.76):
            disc(f, 16 + np.cos(a) * 3.4, 27 - np.sin(a) * 3.4, 3.0, "b03a2c"); disc(f, 16 + np.cos(a) * 4.0, 27 - np.sin(a) * 4.0, 2.1, "cfc4b4")
        disc(f, 16, 27, 1.0, "b03a2c")
    elif v == 2:
        for i in range(4):
            f.poly([(7 + i * 4, 20), (8.2 + i * 4, 20), (10.4 + i * 4, 37), (9.6 + i * 4, 37)], "5a2a20")
        for i in range(3):
            f.rect(9 + i * 5, 36, 10 + i * 5, 44 + r.random() * 16, "6a1c14", 0.8)
    elif v == 3:
        f.rect(6, 17, 26, 37, "7a6a5c"); f.rect(7.4, 18.4, 24.6, 35.6, "20262a"); f.shade(7.4, 18.4, 24.6, 24, 1.5)
        for x in range(9, 24, 3):
            f.rect(x, 18.4, x + 0.8, 35.6, "8a8f92")
    drips(f, r, "7a3a2a", 4, 0.4); grime(f, 0.24, r)


def dark(f, v):
    """서버실: 검푸른 흡음판과 깜박이는 등"""
    r = np.random.default_rng(v + 33)
    panel(f, "46536a", "2a3446"); strip(f, 9, "4a8af0", "d8ecff"); f.rect(0, 63, W, H, "1e2634")
    for y in range(17, 60, 4):
        f.shade(1, y, 31, y + 1.2, 0.72)
    if v == 1:
        f.rect(4, 16, 28, 58, "181e2a")
        for y in range(18, 56, 4):
            f.rect(5, y, 27, y + 3, "2c3648")
            for x in range(7, 26, 3):
                if r.random() < 0.6:
                    f.rect(x, y + 1, x + 1.2, y + 2, ["5affb0", "5ac8ff", "ffb050"][int(r.random() * 3)])
    elif v == 2:
        screen(f, 5, 18, 27, 36, "5ac8ff", r)
    elif v == 3:
        for x, c in ((8, "3a6ad0"), (12, "e0a030"), (16, "c8483a"), (20, "3a9a6a")):
            f.rect(x, 14, x + 2.2, 63, c); f.shade(x, 14, x + 0.7, 63, 1.35); f.shade(x + 1.6, 14, x + 2.2, 63, 0.6)
    grime(f, 0.1, r)


def green(f, v):
    """배양실: 옅은 풀빛 판, 배양액이 흐르는 유리관, 벽을 타고 자란 것"""
    r = np.random.default_rng(v + 43)
    panel(f, "c9dacc", "93ab9a"); strip(f, 9, "7af0a0", "f0fff0"); f.rect(0, 63, W, H, "4c6656")
    if v in (1, 3):
        for x, k in ((7, 0.5), (15, 0.75), (23, 0.35)):
            f.rect(x - 0.6, 18, x + 5.6, 58, "6a7c74"); f.rect(x, 19, x + 5, 57, "20382e"); f.rect(x, 57 - 38 * k, x + 5, 57, "4ad880"); f.shade(x, 19, x + 1.2, 57, 1.5)
            for i in range(4):
                disc(f, x + 1.5 + r.random() * 2.4, 56 - r.random() * 34 * k, 0.6, "d8ffe0")
    elif v == 2:
        for _ in range(26):
            x, y = r.random() * 30, 72 - r.random() ** 1.6 * 46
            disc(f, x, y, 1.2 + r.random() * 2.4, ["5a3a44", "7a4a52", "8a5a4e"][int(r.random() * 3)]); disc(f, x - 0.4, y - 0.5, 0.6, "c08a86")
    grime(f, 0.14, r)


STYLES = {"labwhite": white, "labarmy": army, "labred": red, "labdark": dark, "labgreen": green}


def all_of():
    out = {}
    for name, how in STYLES.items():
        for v in range(4):
            f = Face(W, H, seed=v + 1)
            how(f, v)
            out[f"in_{name}_{v}"] = (f.out(), 0, 0, 2)
    return out


if __name__ == "__main__":
    from PIL import Image
    made = all_of()
    row = [np.concatenate([made[f"in_{n}_{v}"][0][..., :3] for v in (0, 1, 0, 2, 0, 3)], 1) for n in STYLES]
    im = Image.fromarray(np.concatenate([np.concatenate(row[:3], 1), np.concatenate(row[3:] + [row[0]], 1)], 0).astype(np.uint8))
    im.resize((im.width * 2, im.height * 2)).save(sys.argv[1])
