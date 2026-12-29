"""하수도의 벽 여섯 가지 (한 칸 32 x 높이 72, sewer.gd). sight.py가 civil.png에 모아요.
혼자 돌리면 한눈에 보는 그림을 만들어요: python sewers.py 저장할파일.png"""
import sys

import numpy as np

from facades import Face, plain, text
from interiors import H, W, tiles
from metro import grime


def disc(f, x, y, r, col, a=255):
    f.poly([(x + np.cos(t) * r, y + np.sin(t) * r) for t in np.arange(0, 6.28, 0.3)], col, a) if a != 255 else f.poly([(x + np.cos(t) * r, y + np.sin(t) * r) for t in np.arange(0, 6.28, 0.3)], col)


def drips(f, r, col, n, a=0.3):
    for _ in range(n):
        x, y = r.random() * 29, 4 + r.random() * 30
        f.rect(x, y, x + 0.6 + r.random() * 1.8, y + 14 + r.random() * 28, col, a * (0.5 + r.random() * 0.5))


def pipe(f, y, w, col, joints=(6, 22)):
    f.shade(0, y + w, W, y + w * 1.7, 0.55)
    f.rect(0, y, W, y + w, col); f.shade(0, y, W, y + w * 0.25, 1.15); f.shade(0, y + w * 0.25, W, y + w * 0.45, 1.4); f.shade(0, y + w * 0.7, W, y + w, 0.6)
    for x in joints:
        f.rect(x, y - 0.8, x + 2.2, y + w + 0.8, col); f.shade(x, y - 0.8, x + 2.2, y + w * 0.4, 1.25); f.shade(x, y + w * 0.7, x + 2.2, y + w + 0.8, 0.55); f.shade(x + 2.2, y, x + 2.9, y + w, 0.7)


def brick(f, v):
    """백 년 넘은 붉은 벽돌과 돌 띠, 벽돌 아치"""
    r = np.random.default_rng(v + 3)
    f.bricks("7c4a38", joint="4a342c", vary=0.2); plain(f, 0.06)
    f.rect(0, 13, W, 17, "8d8272"); f.shade(0, 13, W, 13.6, 1.3); f.shade(0, 16.4, W, 18, 0.55)
    if v == 1:                                  # 벽 속의 작은 아치 물구멍
        arch = [(8, 60), (8, 44)] + [(16 - np.cos(t) * 8, 44 - np.sin(t) * 8) for t in np.arange(0, 3.15, 0.2)] + [(24, 60)]
        f.poly([(x + (x - 16) * 0.2, y + (-1.6 if y < 45 else 0)) for x, y in arch], "9a5c46"); f.poly(arch, "120d0b")
        f.rect(12, 56, 20, 72, "46503a", 0.8); f.shade(12, 56, 13, 72, 1.4)
    elif v == 2:
        f.rect(9, 26, 23, 36, "c9bfa6"); f.shade(9, 35.2, 23, 36, 0.6); text(f, 16, 31, "1887", 6.5, "3a2a20")
    elif v == 3:
        pipe(f, 30, 7, "3f4244")
    drips(f, r, "3e4a30", 4, 0.4); f.rect(0, 64, W, H, "3c4630", 0.45); grime(f, 0.4, r)


def rust(f, v):
    """공장의 폐수로: 녹이 흘러내린 콘크리트와 굵은 강관"""
    r = np.random.default_rng(v + 13)
    f.rect(0, 0, W, H, "7a6f62"); f.speckle(0.1, 1.2); plain(f, 0.08); f.shade(0, 0, 0.7, H, 0.6)
    pipe(f, 9, 8, "7a4628"); pipe(f, 22, 5, "5c6064", (12, 28))
    if v == 1:                                  # 벌건 물이 쏟아지는 구멍
        disc(f, 16, 44, 7.6, "5a4a3c"); disc(f, 16, 44, 6.0, "17110d"); f.rect(12.4, 45, 19.6, 72, "b05a1e", 0.85); f.shade(13, 45, 14.4, 72, 1.35); f.shade(17.8, 45, 19.6, 72, 0.75)
    elif v == 2:
        f.poly([(16, 34), (24, 49), (8, 49)], "d8b02c"); f.poly([(16, 36.6), (22, 48), (10, 48)], "1c1a18"); f.poly([(16, 38.4), (20.4, 47), (11.6, 47)], "d8b02c"); f.rect(15.3, 41, 16.7, 44.6, "1c1a18"); f.rect(15.3, 45.4, 16.7, 46.6, "1c1a18")
    elif v == 3:
        f.rect(8, 34, 24, 58, "5e6a62"); f.shade(8, 34, 24, 35, 1.4); disc(f, 13, 41, 3, "e8e4d8"); disc(f, 20, 41, 2.2, "a83a2a"); f.rect(10, 48, 22, 55, "46504a")
    drips(f, r, "b0581e", 7, 0.55); f.rect(0, 62, W, H, "8a4a20", 0.4); grime(f, 0.34, r)


def graffiti(f, v):
    """빗물 터널: 매끈한 콘크리트에 겹겹이 뿌린 그림"""
    r = np.random.default_rng(v + 23)
    f.rect(0, 0, W, H, "8e8a82"); f.speckle(0.06, 1.0); plain(f, 0.05); f.shade(0, 0, 0.6, H, 0.7); f.shade(0, 24, W, 24.5, 0.75)
    cols = ["e8407a", "2fb8c8", "f0b830", "7a4ad0", "58b84a", "f4f0e8"]
    for i in range(3 if v else 0):               # 번진 색 구름
        x, y = r.random() * 30, 34 + r.random() * 24
        for k in range(5):
            disc(f, x + r.random() * 9 - 4, y + r.random() * 8 - 4, 3 + r.random() * 4, cols[(v * 2 + i) % 6], 90)
    if v == 0:
        f.shade(0, 49, W, 49.5, 0.8); f.rect(0, 58, W, 58.6, "5a564e", 0.5)
    elif v == 1:                                # 왕관을 쓴 해골
        disc(f, 16, 46, 8, "1a1a1e"); disc(f, 16, 46, 7, "f4f0e8"); f.rect(12, 50, 20, 57, "f4f0e8"); disc(f, 13, 46, 2.1, "1a1a1e"); disc(f, 19, 46, 2.1, "1a1a1e")
        f.poly([(8, 39), (8, 31), (12, 35), (16, 29), (20, 35), (24, 31), (24, 39)], "f0b830")
        for x in (14, 16, 18):
            f.rect(x - 0.3, 52, x + 0.3, 57, "1a1a1e")
    elif v == 2:
        text(f, 16, 46, "777", 13, "1a1a1e"); text(f, 15.4, 45.2, "777", 13, "e8407a")
    else:                                       # 화살표와 하트
        f.poly([(5, 50), (18, 50), (18, 45), (28, 53), (18, 61), (18, 56), (5, 56)], cols[4]); disc(f, 10, 38, 3.4, cols[0]); disc(f, 15, 38, 3.4, cols[0]); f.poly([(6.8, 39.4), (18.2, 39.4), (12.5, 46)], cols[0])
    for _ in range(4 if v else 0):
        x = r.random() * 30; f.rect(x, 50, x + 0.5, 56 + r.random() * 10, cols[int(r.random() * 6)], 0.8)
    drips(f, r, "5a564e", 3, 0.3); grime(f, 0.26, r)


def stone(f, v):
    """돌을 쌓은 지하 수로: 큰 석회암과 흰 소금꽃"""
    r = np.random.default_rng(v + 43)
    f.rect(0, 0, W, H, "4e4a3e")
    y, row = 0.0, 0
    while y < H:
        h = [9, 12, 10, 8, 11, 12, 10][row % 7]
        x = -float((row * 7 + v * 3) % 11)
        while x < W:
            w = 9 + r.random() * 7
            k = 0.86 + r.random() * 0.26
            col = "%02x%02x%02x" % tuple(int(c * k) for c in (150, 140, 114))
            f.rect(x + 0.4, y + 0.4, x + w, y + h, col); f.shade(x + 0.4, y + 0.4, x + w, y + 1.3, 1.18); f.shade(x + 0.4, y + h - 1.2, x + w, y + h, 0.72)
            x += w + 0.4
        y += h + 0.4; row += 1
    f.speckle(0.08, 1.0); plain(f, 0.05)
    if v == 1:                                  # 촛대
        f.rect(15, 36, 17, 46, "2c2a28"); f.rect(12, 44, 20, 45.6, "2c2a28"); f.rect(14.4, 30, 17.6, 37, "e8dcc0"); f.shade(9, 14, 23, 31, 0.6)
    elif v == 2:                                # 막아 놓은 아치 문
        arch = [(6, 72), (6, 38)] + [(16 - np.cos(t) * 10, 38 - np.sin(t) * 10) for t in np.arange(0, 3.15, 0.2)] + [(26, 72)]
        f.poly(arch, "3a2a1c")
        for x in (9, 13, 17, 21):
            f.rect(x, 32, x + 3.4, 72, "5e4228"); f.shade(x, 32, x + 0.6, 72, 0.6)
        f.rect(7, 42, 25, 44, "2a2826"); f.rect(7, 60, 25, 62, "2a2826")
    drips(f, r, "d8d4c4", 4, 0.3); f.rect(0, 63, W, H, "39443a", 0.4); grime(f, 0.32, r)


def steam(f, v):
    """대학 밑의 배관 통로: 옅은 초록 칠과 은박을 감은 증기관"""
    r = np.random.default_rng(v + 53)
    f.rect(0, 0, W, 40, "c4ccbc"); f.rect(0, 40, W, H, "6f8a72"); f.rect(0, 39, W, 41, "3a4a3e"); plain(f, 0.06)
    pipe(f, 5, 9, "c4c8c8", (4, 20)); pipe(f, 18, 5, "b8442e", (10, 26)); pipe(f, 27, 4, "3a6a9a", (2, 18))
    if v == 1:
        disc(f, 16, 22, 5.4, "2a2c2e"); disc(f, 16, 22, 4.4, "f0ece0"); f.rect(15.7, 18.6, 16.3, 22, "c8281e")
    elif v == 2:
        f.rect(7, 45, 25, 55, "f0ece0"); f.shade(7, 54.2, 25, 55, 0.6); text(f, 16, 50, "뜨거움", 5, "b8281e")
    elif v == 3:                                # 졸업한 해를 적은 낙서
        for i, w in enumerate(("98", "03", "11", "19")):
            text(f, 8 + (i % 2) * 15, 48 + (i // 2) * 11, w, 6.5, ["f4f0e0", "f0c848", "e8a0b0", "f4f0e0"][i])
    grime(f, 0.22, r)


def sea(f, v):
    """바닷물이 드나드는 수로: 미끈한 검푸른 돌, 물때 선과 따개비"""
    r = np.random.default_rng(v + 63)
    tiles(f, 0, 0, W, H, "6a7874", 8.0, 0.7, 0.16); plain(f, 0.08)
    f.rect(0, 40, W, H, "33463e", 0.62); f.rect(0, 38.6, W, 40.6, "a8b0a0", 0.5); f.rect(0, 52, W, H, "24382e", 0.4)
    for _ in range(16):                         # 따개비
        x, y = r.random() * W, 44 + r.random() * 24
        disc(f, x, y, 0.8 + r.random() * 0.9, "c8c8b4"); disc(f, x, y, 0.4, "2a2e2a")
    if v == 1:                                  # 배를 묶는 쇠고리
        disc(f, 16, 32, 5.4, "3a302a"); disc(f, 16, 32, 3.7, "55635f"); f.rect(14, 24.6, 18, 28.4, "4a3c32")
    elif v == 2:
        for i, w in enumerate(("3", "2", "1")):
            f.rect(20, 24 + i * 13, 25, 25 + i * 13, "f0ece0"); text(f, 14, 25 + i * 13, w, 6.5, "f0ece0")
    elif v == 3:                                # 늘어진 해초
        for i in range(7):
            x = 3 + i * 4 + r.random() * 2; f.rect(x, 40, x + 1.6, 52 + r.random() * 14, "2f5a34"); f.shade(x, 40, x + 0.5, 64, 1.3)
    drips(f, r, "2a4038", 4, 0.4); grime(f, 0.3, r)


STYLES = {"sewbrick": brick, "sewrust": rust, "sewgraf": graffiti, "sewstone": stone, "sewsteam": steam, "sewsea": sea}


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
    im = Image.fromarray(np.concatenate([np.concatenate(row[:3], 1), np.concatenate(row[3:], 1)], 0).astype(np.uint8))
    im.resize((im.width * 2, im.height * 2)).save(sys.argv[1])
