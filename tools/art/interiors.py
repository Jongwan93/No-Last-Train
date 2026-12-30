"""방 안쪽 벽 그림. 한 칸(가로 32) x 벽 높이(72)짜리를 방 종류마다 네 장씩 그려요 (0, 1 = 바탕, 2, 3 = 꾸민 것).
이름: in_<모양>_<번호>. 엘리베이터 문은 lift_<shut|open>. 도구는 facades.py의 것을 같이 써요."""
import pickle, sys
from multiprocessing import Pool

import numpy as np

from facades import Face, neon, noise, plain, rgb, slats, text

W, H = 32, 72


def base(f, col, skirt=None, k=0.04):
    """칠한 벽: 천장 밑이 조금 어둡고, 아래에 굽도리"""
    f.rect(0, 0, W, H, col); plain(f, k)
    f.shade(0, 0, W, 10, 0.82, 1.0)
    if skirt:
        f.rect(0, 67, W, H, skirt); f.shade(0, 66.5, W, 67, 0.6); f.shade(0, 67, W, 67.6, 1.25)


def tiles(f, x0, y0, x1, y1, col, step=4.0, joint=0.8, vary=0.05):
    f.rect(x0, y0, x1, y1, col)
    r = np.random.default_rng(f.seed * 5 + 1)
    for y in np.arange(y0, y1, step):
        for x in np.arange(x0, x1, step):
            f.shade(x, y, min(x + step, x1), min(y + step, y1), 1 + (r.random() - 0.5) * 2 * vary)
    for y in np.arange(y0, y1, step):
        f.shade(x0, y, x1, y + 0.3, joint)
    for x in np.arange(x0, x1, step):
        f.shade(x, y0, x + 0.3, y1, joint)


def poster(f, x, y, w, h, back, ink, s="", size=5):
    f.shade(x + 0.5, y + 0.5, x + w + 0.7, y + h + 0.7, 0.7)
    f.rect(x, y, x + w, y + h, back)
    if s:
        text(f, x + w / 2, y + h / 2, s, size, ink)
    else:
        f.rect(x + 1, y + 1, x + w - 1, y + h * 0.55, ink)
        for k in range(3):
            f.rect(x + 1.2, y + h * 0.65 + k * 1.4, x + w - 1.5 - k, y + h * 0.65 + k * 1.4 + 0.5, ink, 0.6)


def lamp(f, x, y, col="ffd9a0", r=9):
    """벽등과 둘레에 번진 빛"""
    yy, xx = np.mgrid[0:f.a.shape[0], 0:f.a.shape[1]] / 8.0
    g = np.exp(-(((xx - x) / r) ** 2 + ((yy - y) / (r * 1.3)) ** 2))[..., None]
    f.a[..., :3] = np.clip(f.a[..., :3] * (1 + g * 0.55) + rgb(col) * g * 0.22, 0, 255)
    f.rect(x - 1.2, y - 2.4, x + 1.2, y + 2.4, rgb(col) * 0.4 + 150); f.rect(x - 0.4, y + 2.4, x + 0.4, y + 4, "6a5a3a")


def karaoke(f, v):
    """노래방: 남보라 벽에 네온 줄과 별, 음표"""
    f.rect(0, 0, W, H, "1c1440"); f.shade(0, 0, W, H, 1.5, 0.7); f.speckle(0.1, 0.5)
    r = np.random.default_rng(v + 3)
    for _ in range(16):
        x, y = r.random() * 31, r.random() * 50 + 5
        f.rect(x, y, x + 0.5, y + 0.5, "e8e0ff")
    neon(f, 0, 6, W, 6.9, "ff3ac0", 2.6); neon(f, 0, 62, W, 62.9, "2ad0ff", 2.6)
    if v == 1:
        for i, col in enumerate(("ff3ac0", "ffd02a", "2ad0ff", "7aff5a", "b45aff")):
            h = (14, 24, 32, 20, 28)[i]
            neon(f, 3 + i * 5.6, 56 - h, 5.6 + i * 5.6, 56, col, 1.6)
    elif v == 2:
        text(f, 16, 32, "★", 24, "ffd02a"); text(f, 16, 32, "★", 15, "fff6c8")
    elif v == 3:
        text(f, 15, 33, "♪", 30, "ff6ad8"); text(f, 25, 20, "♬", 12, "6ae8ff")


def vip(f, v):
    """단란주점: 자줏빛 누빔 벽과 금테, 은은한 조명"""
    f.rect(0, 0, W, H, "3a1230")
    yy, xx = np.mgrid[0:H * 8, 0:W * 8] / 8.0
    q = np.minimum(np.abs(((xx + yy) % 8) - 4), np.abs(((xx - yy) % 8) - 4)) / 4
    f.a[..., :3] *= (1.35 - 0.8 * q)[..., None]
    f.rect(0, 52, W, H, "14080f"); f.rect(0, 51, W, 52.2, "d2a545"); f.rect(0, 69, W, 70, "d2a545")
    neon(f, 0, 3, W, 3.8, "c03aff", 3.2)
    if v == 2:
        f.rect(6, 14, 26, 42, "d2a545"); f.rect(7.2, 15.2, 24.8, 40.8, "2a3a48"); f.shade(7.2, 15.2, 24.8, 40.8, 1.7, 0.8)
    elif v == 3:
        lamp(f, 16, 26, "ff9ad0", 11)


def pcroom(f, v):
    """피씨방: 검은 벽에 색 조명 띠, 게임 포스터"""
    f.rect(0, 0, W, H, "1b1e24"); plain(f, 0.05)
    for x in (0, 16):
        f.shade(x, 0, x + 0.4, H, 0.5)
    neon(f, 0, 8, W, 8.8, "22b8ff", 2.6); neon(f, 0, 60, W, 60.7, "a03aff", 2.6)
    if v == 1:
        for k in range(3):
            f.poly([(4 + k * 8, 50), (10 + k * 8, 20), (13 + k * 8, 20), (7 + k * 8, 50)], ["22b8ff", "5a6aff", "a03aff"][k], 150)
    elif v == 2:
        poster(f, 5, 17, 22, 32, "0c1a2c", "ffffff")
        f.rect(6, 18, 26, 36, "c2401f"); f.poly([(8, 36), (14, 21), (18, 29), (21, 24), (25, 36)], "ffb02e"); text(f, 16, 41.5, "BATTLE", 5, "ffffff")
    elif v == 3:
        text(f, 16, 26, "PC", 14, "22e0ff"); text(f, 16, 40, "ZONE", 9, "c06aff")


def conv(f, v):
    """편의점: 하얀 벽, 색 띠, 행사 안내"""
    base(f, "f2f4f3", "c9cfd0", 0.02)
    for y, col in ((8, "7a3fb0"), (10.6, "f08a24"), (13.2, "1f9a5a")):
        f.rect(0, y, W, y + 2.2, col)
    if v == 2:
        poster(f, 5, 21, 10, 15, "ffdc3a", "d8261c", "1+1", 6); poster(f, 18, 21, 10, 15, "e23a2c", "ffffff", "2+1", 6)
    elif v == 3:
        poster(f, 5, 22, 22, 14, "2f6fb8", "ffffff", "도시락", 7)


def book(f, v):
    """서점: 벽을 다 덮은 책장"""
    f.rect(0, 0, W, H, "5a3d26"); f.speckle(0.12, 0.4)
    r = np.random.default_rng(v * 7 + 2)
    for row in range(5):
        y1 = 15 + row * 12.6
        f.rect(1.2, y1 - 10.6, 30.8, y1, "2a1c12")
        x = 1.6
        while x < 29.6:
            w, h = 0.9 + r.random() * 1.3, 6 + r.random() * 3.6
            col = ["8a3a2e", "2f5570", "b88f3a", "4a6844", "d8cdb4", "5a3a55", "394048", "b5653a"][r.integers(8)]
            f.rect(x, y1 - h, x + w, y1, col); f.shade(x, y1 - h, x + 0.25, y1, 0.6); f.rect(x + 0.3, y1 - h * 0.75, x + w - 0.1, y1 - h * 0.68, "e8dcb8", 0.5)
            x += w
        f.rect(0, y1, W, y1 + 1.4, "7a5636"); f.shade(0, y1 + 1.4, W, y1 + 3, 0.55, 1.0)


def cafe(f, v):
    """카페: 노출 벽돌과 검은 칠판 차림표, 선반의 화분"""
    f.bricks("b87a5c", y1=H, joint="d8c8b4", vary=0.16); plain(f, 0.05); f.shade(0, 0, W, 10, 0.75, 1.0)
    slats(f, 0, 50, W, H, "8a6240", 4); f.rect(0, 49, W, 50.4, "5a3e28")
    if v == 2:
        f.rect(3, 13, 29, 42, "5a3e28"); f.rect(4.2, 14.2, 27.8, 40.8, "23282a")
        text(f, 16, 19, "MENU", 5.5, "f4ead2")
        for k in range(4):
            f.rect(7, 25 + k * 3.8, 18 - k % 2 * 2, 25.7 + k * 3.8, "d8d0bc"); f.rect(22, 25 + k * 3.8, 25.5, 25.7 + k * 3.8, "e8b45a")
    elif v == 3:
        for y in (22, 38):
            f.rect(3, y, 29, y + 1.3, "5a3e28"); f.shade(3, y + 1.3, 29, y + 4, 0.65, 1.0)
        for x, y in ((8, 22), (22, 38)):
            f.rect(x - 2, y - 3, x + 2, y, "d8d2c4")
            for k in range(7):
                f.poly([(x, y - 3), (x - 5 + k * 1.6, y - 9 - (k % 3)), (x - 3.6 + k * 1.6, y - 7)], ["4f7a3a", "6a9a4a"][k % 2])
        f.rect(18, 17, 21, 22, "c8925a"); f.rect(23, 16, 26, 22, "e6e0d2"); f.rect(6, 33, 9, 38, "8a4a34")


def strip(f, x, s):
    """세로로 붙인 차림표 한 장 (영어판은 english.py가 바꿔요)"""
    text(f, x, 20, s[0], 5, "2a1c14"); text(f, x, 27, s[1], 5, "2a1c14")


def eat(f, v):
    """밥집: 크림색 벽, 나무 띠, 손글씨 차림표"""
    base(f, "ecdcb8", "8a5a34"); slats(f, 0, 48, W, 67, "a8764a", 3.2); f.rect(0, 47, W, 48.4, "6e4628")
    if v == 2:
        for k, s in enumerate(("김밥", "국밥", "라면", "돈까스"[:2])):
            x = 2.4 + k * 7.1
            f.rect(x, 12, x + 5.8, 40, "f8f2e0"); f.rect(x, 12, x + 5.8, 14, "c2392a")
            strip(f, x + 2.9, s); f.rect(x + 1, 34, x + 4.8, 35, "c2392a")
    elif v == 3:
        poster(f, 6, 14, 20, 26, "c8371f", "ffe9c0"); f.poly([(16 + np.cos(a) * 7, 24 + np.sin(a) * 5) for a in np.arange(0, 6.3, 0.4)], "f4ead2"); f.poly([(16 + np.cos(a) * 5.4, 24 + np.sin(a) * 3.6) for a in np.arange(0, 6.3, 0.4)], "c8642a")


def grill(f, v):
    """고깃집: 그을린 나무와 은빛 연통, 고기 부위 그림"""
    slats(f, 0, 0, W, H, "6a4a34", 4); plain(f, 0.08); f.rect(0, 40, W, 41.4, "3a2618"); f.shade(0, 0, W, 14, 0.6, 1.0)
    tiles(f, 0, 41.4, W, 68, "8a8278", 6.4); f.rect(0, 68, W, H, "2e2620")
    if v == 1:
        f.rect(12, 0, 19, 40, "a8adb0"); f.shade(12, 0, 15.5, 40, 0.65, 1.25, False); f.shade(15.5, 0, 19, 40, 1.25, 0.6, False)
    elif v == 2:
        poster(f, 4, 12, 24, 22, "f0e2c4", "8a2a1c")
        f.rect(5, 13, 27, 33, "f0e2c4"); f.poly([(8, 25), (10, 18), (20, 17), (25, 20), (24, 26), (12, 27)], "a83a2a"); f.shade(13, 17, 13.5, 27, 0.6); f.shade(18, 17, 18.5, 27, 0.6); text(f, 16, 30, "한우", 4.4, "4a1c10")
    elif v == 3:
        lamp(f, 16, 22, "ffb060", 10)


def china(f, v):
    """중국집: 붉은 벽에 금빛 격자와 복 글자"""
    base(f, "a8231c", "4a1410", 0.06)
    f.rect(0, 44, W, 45, "e0b04a"); f.rect(0, 45, W, 67, "7a1812")
    for x in np.arange(2, 32, 7.5):
        f.rect(x, 48, x + 5.6, 64, "e0b04a"); f.rect(x + 0.7, 48.7, x + 4.9, 63.3, "8f1e16"); f.rect(x + 2.5, 48.7, x + 3.1, 63.3, "e0b04a"); f.rect(x + 0.7, 55.6, x + 4.9, 56.3, "e0b04a")
    f.rect(0, 5, W, 6.4, "e0b04a")
    if v == 2:
        f.poly([(16, 10), (30, 25), (16, 40), (2, 25)], "e0b04a"); f.poly([(16, 12), (28, 25), (16, 38), (4, 25)], "c82a1e"); text(f, 16, 24.5, "福", 14, "ffd86a")
    elif v == 3:
        for x in (9, 23):
            lamp(f, x, 20, "ff5a30", 7); f.poly([(x + np.cos(a) * 4.6, 20 + np.sin(a) * 5.4) for a in np.arange(0, 6.3, 0.4)], "e0341e"); f.rect(x - 2, 14, x + 2, 15.4, "e0b04a"); f.rect(x - 2, 24.6, x + 2, 26, "e0b04a"); f.rect(x - 0.3, 26, x + 0.3, 33, "e0b04a")


def pub(f, v):
    """술집: 짙은 나무 벽, 맥주 네온, 액자"""
    slats(f, 0, 0, W, H, "4a2e1e", 5.3); plain(f, 0.08); f.rect(0, 46, W, 47.6, "7a5030"); f.shade(0, 0, W, 16, 0.6, 1.0)
    if v == 1:
        for i, x in enumerate(np.arange(2, 32, 6)):
            y = 8 + (i % 2) * 1.4
            f.rect(x + 0.4, 4, x + 0.6, y, "1a100a"); lamp(f, x + 0.5, y + 1.5, "ffb84a", 4)
    elif v == 2:
        for q in ((9, 16, 9.9, 36), (19, 16, 19.9, 36), (9, 35, 19.9, 36), (19.9, 20, 24, 20.9), (23.2, 20, 24.1, 30), (19.9, 29.2, 24, 30.1)):
            neon(f, *q, "ffb02e", 1.4)
        neon(f, 8, 13, 21, 15.4, "fff0c8", 1.4); text(f, 14.6, 26, "BEER", 3.6, "ffd27a")
    elif v == 3:
        for x, y, w, h, c in ((4, 12, 10, 13, "8a3a2a"), (17, 10, 11, 9, "3a5a6a"), (18, 23, 9, 12, "6a6a3a")):
            f.rect(x, y, x + w, y + h, "1e120a"); f.rect(x + 1, y + 1, x + w - 1, y + h - 1, c); f.shade(x + 1, y + 1, x + w - 1, y + h - 1, 1.4, 0.7)


def classroom(f, v):
    """교실과 학원: 위는 크림색, 아래는 연두, 시간표와 게시판"""
    base(f, "efe8d4", "7a6a4e"); f.rect(0, 42, W, 67, "a8c49a"); f.speckle(0.02, 1); f.rect(0, 41, W, 42.4, "8a744e")
    if v == 2:
        f.rect(3, 11, 29, 36, "a8804c"); f.rect(4.2, 12.2, 27.8, 34.8, "2f6a4a")
        for k, (x, y, c) in enumerate(((6, 14, "f4e8a0"), (14, 15, "f4b8b8"), (21, 14, "b8d8f4"), (7, 24, "ffffff"), (15, 25, "f8d8a0"), (21, 24, "d8f0c0"))):
            f.rect(x, y, x + 5.4, y + 7.4, c); f.rect(x + 0.8, y + 2, x + 4.4, y + 2.6, "6a6a6a"); f.rect(x + 0.8, y + 4, x + 3.6, y + 4.6, "6a6a6a")
    elif v == 3:
        poster(f, 6, 13, 20, 13, "ffffff", "2a5a9a", "합격", 8); f.poly([(16 + np.cos(a) * 4.4, 33 + np.sin(a) * 4.4) for a in np.arange(0, 6.3, 0.3)], "ffffff"); f.rect(15.8, 30, 16.2, 33, "202020"); f.rect(16, 32.8, 18.4, 33.2, "202020")


def hosp(f, v):
    """병원: 하얀 벽, 민트색 아래벽과 손잡이, 안내판"""
    base(f, "f4f7f6", "8fb4b2", 0.015); f.rect(0, 46, W, 67, "bfe0da"); f.rect(0, 44, W, 47, "e4c9a0"); f.shade(0, 46.4, W, 48.4, 0.7, 1.0)
    if v == 2:
        f.rect(4, 13, 28, 22, "2f8fb0"); text(f, 16, 17.3, "진료실", 6, "ffffff"); f.rect(11, 27, 21, 37, "ffffff"); f.shade(11, 36.5, 21, 37, 0.7); f.rect(14.8, 28.5, 17.2, 35.5, "d8302a"); f.rect(12.5, 30.8, 19.5, 33.2, "d8302a")
    elif v == 3:
        f.rect(6, 14, 26, 38, "f8f8f4"); f.rect(6, 14, 26, 18, "3fa38c")
        for k in range(5):
            f.rect(8, 20.5 + k * 3.3, 23 - k % 3 * 2, 21.3 + k * 3.3, "7a8a88")


def dept(f, v):
    """백화점: 대리석과 빛나는 진열 벽"""
    f.rect(0, 0, W, H, "e8e2d6"); n = noise(H * 8, W * 8, 60, f.seed + 9)
    f.a[..., :3] -= (np.exp(-((n - 0.5) / 0.018) ** 2) * 26)[..., None]
    f.shade(0, 0, 0.5, H, 0.75); f.rect(0, 5, W, 6.4, "fff2cc"); f.shade(0, 6.4, W, 14, 1.14, 1.0); f.rect(0, 68, W, H, "8a7a62")
    if v == 2:
        f.rect(4, 14, 28, 60, "c9a96a"); f.rect(5, 15, 27, 59, "fbf4e2")
        for y in (30, 45):
            f.rect(5, y, 27, y + 0.8, "c9a96a")
        for x, y, c in ((7, 30, "8a2f3a"), (14, 30, "2a2c30"), (20, 30, "b88a5a"), (8, 45, "2f4a6a"), (18, 45, "d8c8a8"), (7, 59, "6a4a34"), (17, 59, "a83a4a")):
            f.rect(x, y - 6, x + 5, y, c); f.rect(x + 1.2, y - 8, x + 3.8, y - 7.4, c); f.rect(x + 1.2, y - 8, x + 1.7, y - 6, c); f.rect(x + 3.3, y - 8, x + 3.8, y - 6, c)
    elif v == 3:
        f.rect(6, 12, 26, 46, "2a2624"); f.rect(7, 13, 25, 45, "d8a89a"); f.poly([(12, 45), (13, 32), (19, 32), (21, 45)], "3a2a34"); f.poly([(16 + np.cos(a) * 3.2, 27 + np.sin(a) * 4) for a in np.arange(0, 6.3, 0.4)], "f0d8c4"); text(f, 16, 17, "SALE", 5, "ffffff")


def hotel(f, v):
    """호텔: 무늬 벽지와 짙은 나무 아래벽, 금빛 벽등"""
    f.rect(0, 0, W, H, "c8b48e")
    for y in np.arange(4, 44, 8):
        for i, x in enumerate(np.arange(0, 33, 8)):
            c = (x + (y / 8 % 2 >= 1) * 4, y + 3)
            f.poly([(c[0], c[1] - 3.4), (c[0] + 2.1, c[1]), (c[0], c[1] + 3.4), (c[0] - 2.1, c[1])], "b39a6c"); f.poly([(c[0], c[1] - 1.6), (c[0] + 0.9, c[1]), (c[0], c[1] + 1.6), (c[0] - 0.9, c[1])], "d8c6a0")
    f.shade(0, 0, W, 10, 0.8, 1.0); f.rect(0, 45, W, H, "5a3622"); f.speckle(0.05, 0.5); f.rect(0, 44, W, 45.6, "8a5a38")
    for x in (2, 17.5):
        f.shade(x, 49, x + 12.5, 49.6, 0.55); f.shade(x, 49, x + 0.6, 65, 0.6); f.shade(x, 64.6, x + 12.5, 65.2, 1.5); f.shade(x + 12, 49, x + 12.6, 65, 1.4)
    if v == 2:
        lamp(f, 16, 24, "ffcf8a", 12)
    elif v == 3:
        f.rect(6, 12, 26, 34, "a87c38"); f.rect(7.6, 13.6, 24.4, 32.4, "7a9aa8"); f.poly([(7.6, 32.4), (13, 22), (17, 27), (20, 23), (24.4, 32.4)], "4a6a4a"); f.shade(7.6, 13.6, 24.4, 32.4, 1.2, 0.85)


def motel(f, v):
    """모텔: 보랏빛 벽지와 간접 조명"""
    base(f, "8a6a94", "3a2a40"); 
    for x in np.arange(0, 32, 4):
        f.shade(x, 0, x + 2, 67, 0.9)
    neon(f, 0, 4, W, 4.8, "ff7ac0", 3.4)
    if v == 2:
        poster(f, 7, 14, 18, 24, "2a1a30", "ff9ac8"); text(f, 16, 21, "♥", 10, "ffd0e4")
    elif v == 3:
        lamp(f, 16, 26, "ffb0d8", 11)


def lobby(f, v):
    """로비: 밝은 돌판과 나무 살, 금빛 테두리"""
    f.rect(0, 0, W, H, "d6cebe"); plain(f, 0.05); f.shade(0, 0, 0.5, H, 0.7); f.shade(0, 24, W, 24.5, 0.75); f.shade(0, 48, W, 48.5, 0.75); f.rect(0, 67, W, H, "4a4238"); f.shade(0, 0, W, 8, 0.85, 1.0)
    if v in (1, 2):
        slats(f, 4, 6, 28, 67, "8a5f3c", 2.4); f.rect(3.2, 6, 4, 67, "c9a45a"); f.rect(28, 6, 28.8, 67, "c9a45a")
    if v == 2:
        lamp(f, 16, 26, "ffdca0", 11)
    elif v == 3:
        f.poly([(16 + np.cos(a) * 8, 26 + np.sin(a) * 8) for a in np.arange(0, 6.3, 0.25)], "c9a45a"); f.poly([(16 + np.cos(a) * 6.8, 26 + np.sin(a) * 6.8) for a in np.arange(0, 6.3, 0.25)], "f8f4ea"); f.rect(15.7, 20.6, 16.3, 26, "2a2a2a"); f.rect(16, 25.7, 20, 26.3, "2a2a2a")


def office(f, v):
    """사무실: 회색 벽, 하얀 칠판과 일정표"""
    base(f, "d4d8da", "7a8288", 0.02); f.shade(0, 0, 0.4, 67, 0.85)
    if v == 2:
        f.rect(2.5, 12, 29.5, 38, "9aa2a6"); f.rect(3.5, 13, 28.5, 37, "fafbfb")
        for k, c in enumerate(("2a5aa8", "c2392a", "2a2a2a")):
            f.rect(6, 17 + k * 5, 18 + k * 3 % 7, 17.7 + k * 5, c)
        f.poly([(20, 33), (22, 26), (24, 29), (26.5, 22), (26.5, 33)], "7ab0d8")
    elif v == 3:
        f.rect(8, 13, 24, 34, "ffffff"); f.rect(8, 13, 24, 17, "3a6a9a")
        for y in range(4):
            for x in range(5):
                f.rect(9.4 + x * 2.8, 19.4 + y * 3.4, 11 + x * 2.8, 21.2 + y * 3.4, "c2392a" if x == 0 else "8a9298", 0.7)


def kitchen(f, v):
    """주방과 화장실: 하얀 타일"""
    base(f, "eef0ec", "8a8f8c", 0.02); tiles(f, 0, 14, W, 67, "e4eae8", 5.3); f.rect(0, 13, W, 14.2, "7a98a8")
    if v == 2:
        f.rect(2, 22, 30, 23.2, "a8aeb0"); f.shade(2, 23.2, 30, 26, 0.7, 1.0)
        for x, h, c in ((5, 9, "8a9094"), (11, 6, "6a7074"), (17, 11, "9aa0a4"), (23, 7, "4a4e52")):
            f.rect(x, 23, x + 0.6, 23 + h * 0.5, c); f.poly([(x + 0.3 + np.cos(a) * 2, 23 + h * 0.5 + 2 + np.sin(a) * 2.2) for a in np.arange(0, 6.3, 0.4)], c)


def bath(f, v):
    base(f, "e4ecee", "5a7a8a", 0.02); tiles(f, 0, 8, W, 67, "b4d2da", 5.3); f.rect(0, 40, W, 42.6, "4a8aa0")
    if v == 2:
        f.rect(8, 14, 24, 36, "9aa8ae"); f.rect(9, 15, 23, 35, "c8dce2"); f.poly([(9, 35), (17, 15), (21, 15), (13, 35)], "e8f4f8")


def store(f, v):
    """창고: 시멘트 벽돌"""
    f.bricks("a8a8a2", y1=H, bw=10.6, bh=5.1, joint="8a8a86", vary=0.07); plain(f, 0.08); f.shade(0, 0, W, 12, 0.7, 1.0)
    if v == 2:
        f.rect(20, 0, 22, H, "8a4a34"); f.shade(20, 0, 22, H, 1.3, 0.7, False)
    elif v == 3:
        f.rect(8, 22, 22, 38, "6a7478"); f.shade(8, 22, 22, 22.6, 1.4); f.rect(9.4, 24, 20.6, 36.6, "59636a"); f.rect(11, 26, 13, 28, "c2392a")


def shop(f, v):
    """옷 가게와 잡화점: 하얀 벽과 걸이 선반"""
    base(f, "eeeae2", "b0a898", 0.02)
    if v == 1:
        for y in np.arange(12, 62, 3.4):
            f.shade(0, y, W, y + 0.5, 0.82)
    if v in (2, 3):
        f.rect(2, 16, 30, 17, "4a4a4c")
        r = np.random.default_rng(v)
        for x in np.arange(3, 28, 3.2):
            c = ["2a3a4a", "a84a3a", "d8c8a8", "5a7a5a", "8a8a90", "c89a3a"][r.integers(6)]
            f.poly([(x, 20), (x + 1.4, 18), (x + 2.8, 20), (x + 3, 38 + r.random() * 5), (x - 0.2, 38 + r.random() * 5)], c); f.shade(x, 18, x + 0.6, 42, 0.75)


STYLES = {k: v for k, v in list(globals().items()) if callable(v) and k in (
    "karaoke vip pcroom conv book cafe eat grill china pub classroom hosp dept hotel motel lobby office kitchen bath store shop").split()}


def lift(open_):
    """엘리베이터: 은빛 문과 틀, 층 표시등, 부르는 단추"""
    f = Face(32, H, base="b8b4aa", seed=3); plain(f, 0.03)
    f.rect(2, 8, 30, H, "8a8f92"); f.shade(2, 8, 30, 9, 1.3); f.shade(2, 8, 2.6, H, 1.25)
    f.rect(9, 1.6, 23, 6.8, "121416"); text(f, 16, 4.1, "▲ 1" if not open_ else "1 ▼", 4.4, "ff9a2a")
    if open_:
        f.rect(4, 12, 28, H, "c8b48a"); f.shade(4, 12, 28, H, 1.25, 0.85); f.rect(6, 14, 26, 62, "e2d6ba"); f.rect(7, 40, 25, 41.2, "8a8f92"); f.rect(4, 64, 28, H, "5a5450")
        f.rect(4, 12, 6, H, "a8aeb1"); f.rect(26, 12, 28, H, "a8aeb1"); f.rect(4, 12, 28, 14, "fff6dc")
    else:
        f.rect(4, 12, 28, H, "b9bfc2")
        r = np.random.default_rng(5)
        for x in np.arange(4, 28, 0.4):
            f.shade(x, 12, x + 0.4, H, 0.94 + r.random() * 0.12)
        f.shade(4, 12, 28, 40, 1.12, 0.98); f.rect(15.7, 12, 16.3, H, "4a5054"); f.shade(4, 12, 28, 13.4, 0.6, 1.0)
    f.rect(28.6, 38, 31.2, 46, "d8d4ca"); f.poly([(29.9 + np.cos(a) * 0.8, 40.2 + np.sin(a) * 0.8) for a in np.arange(0, 6.3, 0.5)], "ff9a2a"); f.poly([(29.9 + np.cos(a) * 0.8, 43.6 + np.sin(a) * 0.8) for a in np.arange(0, 6.3, 0.5)], "8a8a84")
    return f.out()


def one(name):
    out = {}
    for v in range(4):
        f = Face(W, H, seed=v + 1)
        STYLES[name](f, v)
        out[f"in_{name}_{v}"] = f.out()
    return out


def make():
    out = {"lift_shut": lift(False), "lift_open": lift(True)}
    with Pool(4) as pool:
        for part in pool.imap(one, STYLES):
            out.update(part)
    return out


if __name__ == "__main__":
    all_ = make()
    if sys.argv[1] == "--pack":
        pickle.dump(all_, open(sys.argv[2], "wb"))
    else:                                   # 한눈에 보기
        from PIL import Image
        cells = [np.concatenate([all_[f"in_{n}_{v}"][..., :3] for v in range(4)], 1) for n in STYLES]
        cells.append(np.concatenate([all_[k][..., :3] for k in ("lift_shut", "lift_open", "lift_shut", "lift_open")], 1))
        while len(cells) % 6:
            cells.append(np.zeros_like(cells[0]))
        pad = [np.pad(c, ((4, 4), (4, 4), (0, 0))) for c in cells]
        Image.fromarray(np.concatenate([np.concatenate(pad[i:i + 6], 1) for i in range(0, len(pad), 6)])).save(sys.argv[1])
        print(len(STYLES), "모양")
