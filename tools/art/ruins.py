"""불탄 마을의 것들을 그려요: 타고 남은 벽, 굴뚝, 무너진 지붕, 잿더미, 갈라지고 꺼진 길, 벽의 그을음. animals.py가 부릅니다.
혼자 돌리면 미리 보기 한 장을 저장해요: python ruins.py <그림 파일>
상자, 공, 원통을 모아 놓고 광선으로 따라가며 그려요 (rocks.py와 같은 빛, 같은 각도).
이름은 scripts/traces.gd의 THINGS와 ashes.gd에서 써요. 여러 칸짜리는 맨 앞 칸(오른쪽 아래)의 한가운데가 기준점이에요."""
import sys
import numpy as np
from PIL import Image
from scipy import ndimage as nd
from rocks import RD, L, R, SS, UNIT, noise, turn, unit

CHAR, BRICK, PLASTER, RUST, ASH, WHITE, TILE, ROAD = range(8)


def spin(yaw=0.0, pitch=0.0, roll=0.0):
    c, s = np.cos(yaw), np.sin(yaw)
    a = np.float32([[c, -s, 0], [s, c, 0], [0, 0, 1]])
    c, s = np.cos(pitch), np.sin(pitch)
    b = np.float32([[c, 0, s], [0, 1, 0], [-s, 0, c]])
    c, s = np.cos(roll), np.sin(roll)
    return a @ b @ np.float32([[1, 0, 0], [0, c, -s], [0, s, c]])


class Pile:
    """조각 모음. jag = 윗변이 들쭉날쭉하게 끊긴 높이 (없으면 멀쩡해요)"""
    def __init__(self, seed):
        self.rng, self.all = np.random.default_rng(seed), []
        self.off = self.rng.random(3).astype(np.float32) * 20

    def add(self, kind, at, half, mat, turn=None, r=0.01, jag=None, rough=0.012):
        self.all.append((kind, np.float32(at), np.float32(half), mat, spin() if turn is None else turn, r, jag, rough, len(self.all) * 1.7))
        return self

    def box(self, at, half, mat, turn=None, **k):
        return self.add("box", at, half, mat, turn, **k)

    def d(self, p, who=False):
        best, idx = np.full(p.shape[:-1], 1e3, np.float32), np.zeros(p.shape[:-1], np.int32)
        wob = noise(p * 9.0 + self.off) - 0.5
        for i, (kind, at, half, mat, m, r, jag, rough, seed) in enumerate(self.all):
            q = (p - at) @ m
            if kind == "box":
                e = np.abs(q) - half + r
                d = np.linalg.norm(np.maximum(e, 0), axis=-1) + np.minimum(e.max(-1), 0) - r
            elif kind == "ball":
                k0 = np.linalg.norm(q / half, axis=-1)
                k1 = np.linalg.norm(q / (half * half), axis=-1)
                d = k0 * (k0 - 1) / np.maximum(k1, 1e-3)
            else:      # 선 원통
                e = np.stack([np.linalg.norm(q[..., :2], axis=-1) - half[0], np.abs(q[..., 2]) - half[2]], -1)
                d = np.minimum(e.max(-1), 0) + np.linalg.norm(np.maximum(e, 0), axis=-1)
            if jag is not None:
                h, amp, step = jag
                u = (p[..., 0] + p[..., 1]) * step + seed + self.off[0]
                o = np.zeros_like(u)
                top = h + amp * (2 * noise(np.stack([u, o + 0.5, o + 0.5], -1)) - 1) + amp * 0.35 * (2 * noise(np.stack([u * 3.7, o + 4.5, o], -1)) - 1)
                d = np.maximum(d, (p[..., 2] - top) * 0.42)
            d = d + wob * rough * 2
            near = d < best
            best = np.where(near, d, best)
            idx = np.where(near, i, idx)
        return (best, idx) if who else best


def paint(pile, P, n, idx):
    """맞은 자리의 색"""
    q = P + pile.off
    mats = np.array([a[3] for a in pile.all])[idx]
    big, mid, dot = noise(q * 2.3), noise(q * 8.0 + 3), noise(q * 34.0)
    col = np.zeros_like(P)
    c = mats == CHAR
    if c.any():
        # 숯: 악어 등처럼 갈라지고, 위쪽엔 허연 재가 앉았어요
        scale = np.abs(noise(q[c] * np.float32([15, 15, 9])) - 0.5) * 2
        base = np.float32([0.115, 0.105, 0.1]) * (0.55 + 0.9 * dot[c] + 0.45 * scale)[:, None]
        gray = np.clip((mid[c] - 0.52) * 3.4, 0, 1) * 0.5 + np.clip(n[c][:, 2] - 0.4, 0, 1) * 0.55
        brown = np.clip((big[c] - 0.6) * 5, 0, 1) * 0.35
        base = base * (1 - brown[:, None]) + np.float32([0.25, 0.165, 0.11]) * brown[:, None]
        col[c] = base * (1 - gray[:, None] * 0.7) + np.float32([0.47, 0.45, 0.43]) * gray[:, None] * 0.7
    c = mats == BRICK
    if c.any():
        u, z = (P[c][:, 0] + P[c][:, 1]) * 5.2, P[c][:, 2] * 12.0
        row = np.floor(z)
        u = u + (row % 2) * 0.5
        line = np.minimum(np.minimum(u % 1, 1 - u % 1) * 2.0, np.minimum(z % 1, 1 - z % 1))
        tone = np.modf(np.abs(np.sin(np.floor(u) * 12.9 + row * 78.2)) * 43.7)[0]
        b = np.float32([0.45, 0.235, 0.175]) * (0.72 + 0.5 * tone)[:, None]
        b = np.where((line < 0.09)[:, None], np.float32([0.36, 0.33, 0.3]), b)
        soot = np.clip(0.38 + (big[c] - 0.42) * 2.4 + (P[c][:, 2] - 0.5) * 0.25, 0.12, 0.93)
        col[c] = (b * (0.75 + 0.45 * dot[c])[:, None]) * (1 - soot[:, None]) + np.float32([0.075, 0.07, 0.068]) * soot[:, None]
    c = mats == PLASTER
    if c.any():
        b = np.float32([0.6, 0.57, 0.52]) * (0.8 + 0.3 * dot[c])[:, None]
        soot = np.clip(0.45 + (big[c] - 0.45) * 2.8 + (mid[c] - 0.5) * 0.8, 0.1, 0.95)
        col[c] = b * (1 - soot[:, None]) + np.float32([0.08, 0.075, 0.072]) * soot[:, None]
    c = mats == RUST
    if c.any():
        b = np.float32([0.33, 0.175, 0.1]) * (0.55 + 0.9 * mid[c])[:, None]
        k = np.clip((big[c] - 0.42) * 4, 0, 1)[:, None] * 0.7
        col[c] = b * (1 - k) + np.float32([0.15, 0.14, 0.135]) * k + (dot[c] - 0.5)[:, None] * 0.08
    c = mats == ASH
    if c.any():
        b = np.float32([0.34, 0.325, 0.31]) * (0.5 + 0.95 * mid[c] * 0.7 + 0.35 * dot[c])[:, None]
        k = np.clip((noise(q[c] * 27) - 0.6) * 5, 0, 1)[:, None] * 0.55      # 섞인 숯 부스러기
        col[c] = b * (1 - k) + np.float32([0.09, 0.083, 0.08]) * k
    c = mats == WHITE
    if c.any():
        soot = np.clip((big[c] - 0.35) * 2.2 + (mid[c] - 0.5) * 0.9, 0.08, 0.9)[:, None]
        col[c] = np.float32([0.74, 0.73, 0.7]) * (1 - soot) + np.float32([0.13, 0.11, 0.1]) * soot
    c = mats == ROAD
    if c.any():
        b = np.float32([0.27, 0.27, 0.275]) * (0.62 + 0.75 * dot[c])[:, None]
        side = np.clip(1 - n[c][:, 2] * 1.6, 0, 1)[:, None] * 0.6      # 부러진 옆면은 흙빛
        col[c] = b * (1 - side) + np.float32([0.3, 0.25, 0.2]) * side
    c = mats == TILE
    if c.any():
        b = np.float32([0.3, 0.22, 0.19]) * (0.6 + 0.8 * dot[c])[:, None]
        col[c] = b * (0.6 + 0.6 * mid[c])[:, None]
    return np.clip(col, 0.02, 1)


def piece(rgb, a, f, r, foot):
    def small(v):
        h, w = v.shape[0] // f, v.shape[1] // f
        return v[:h * f, :w * f].reshape(h, f, w, f, -1).mean((1, 3))
    cov = small(a[..., None])
    c = small(rgb * a[..., None]) / np.maximum(cov, 1e-4)
    im = np.dstack([np.clip(c * 255, 0, 255), np.clip(cov, 0, 1) * 255]).round().astype(np.uint8)
    im[im[..., 3] < 6] = 0
    ys, xs = np.nonzero(im[..., 3])
    y0, y1, x0, x1 = ys.min(), ys.max() + 1, xs.min(), xs.max() + 1
    return im[y0:y1, x0:x1], foot[0] * r - x0, foot[1] * r - y0, r


def view(wide, tall, foot, k):
    y, x = np.mgrid[0:tall * k, 0:wide * k].astype(np.float32)
    x, y = ((x + 0.5) / k - foot[0]) / UNIT, ((y + 0.5) / k - foot[1]) / UNIT
    ro = turn(x, -0.8660254 * y, 0.5 * y) - RD * 6
    return ro, -ro[..., 2] / RD[2]


def draw(pile, wide, tall, foot):
    k = R * SS
    ro, ground = view(wide, tall, foot, k)
    t, live = np.full(ro.shape[:2], 1.5, np.float32), np.ones(ro.shape[:2], bool)
    for _ in range(110):
        d = pile.d(ro[live] + RD * t[live][:, None])
        t[live] += np.maximum(d, 0.0008) * 0.85
        on = live.copy()
        on[live] = (d > 0.0015) & (t[live] < ground[live] + 0.02)
        live = on
        if not live.any():
            break
    hit = t < ground
    P = ro[hit] + RD * t[hit][:, None]
    e = 0.004
    n = unit(np.stack([pile.d(P + np.float32(v) * e) - pile.d(P - np.float32(v) * e) for v in np.eye(3)], -1))
    idx = pile.d(P, True)[1]
    col = paint(pile, P, n, idx)
    sun, st = np.ones(len(P), np.float32), np.full(len(P), 0.03, np.float32)
    for _ in range(22):
        d = pile.d(P + n * 0.01 + L * st[:, None])
        sun = np.minimum(sun, np.clip(10 * d / st + 0.1, 0, 1))
        st += np.clip(d, 0.02, 0.12)
    ao = np.ones(len(P), np.float32)
    for s in (0.04, 0.09, 0.17):
        g = P + n * s
        ao -= np.clip(s - np.minimum(pile.d(g), g[:, 2] + 0.02), 0, None) * 1.9
    ao = np.clip(ao, 0.25, 1)
    lit = np.float32([1.18, 1.12, 1.0]) * (np.clip(n @ L, 0, None) * sun)[:, None] + np.float32([0.38, 0.41, 0.47]) * (ao * (0.7 + 0.3 * n[:, 2]))[:, None]
    whole = np.zeros((*hit.shape, 3), np.float32)
    whole[hit] = np.clip(col * lit * 1.18, 0, 1)
    G = (ro + RD * ground[..., None])[::k, ::k]
    m, st = np.ones(G.shape[:2], np.float32), np.full(G.shape[:2], 0.02, np.float32)
    for _ in range(34):
        d = pile.d(G + L * st[..., None])
        m = np.minimum(m, np.clip(8 * d / st, 0, 1))
        st += np.clip(d, 0.03, 0.15)
    m = np.minimum(m, np.clip(pile.d(G) * 7, 0, 1))
    dark = nd.gaussian_filter(1 - m, 1.2) * 0.46
    return piece(whole, hit.astype(np.float32), SS, R, foot), piece(np.zeros((*dark.shape, 3), np.float32), dark, 1, 1, foot)


# ------------------------------------------------------------ 서 있는 것들. 벽은 한 칸 폭이고 rot 0은 동서, 1은 남북으로 뻗어요

def stud(rot, i):
    """나무로 지은 집의 타고 남은 뼈대"""
    p, tall = Pile(100 + i), [1.5, 1.15, 0.85, 0.6, 1.35][i]
    a = spin(np.pi / 2 * rot)
    at = lambda x, y, z: a @ np.float32([x, y, z])
    p.box(at(0, 0, 0.05), (0.5, 0.075, 0.05), CHAR, a)
    for k, x in enumerate((-0.42, -0.14, 0.14, 0.42)):
        h = tall * p.rng.uniform(0.55, 1.12) if k != i % 4 else tall * 1.1
        lean = a @ spin(0, p.rng.normal(0, 0.045), p.rng.normal(0, 0.05))
        p.box(at(x, 0, h / 2), (0.036, 0.055, h / 2), CHAR, lean, jag=(h * 0.96, 0.09, 7.0), rough=0.02)
    low = tall * [0.5, 0.62, 0.3, 0.7, 0.25][i]
    p.box(at(0, 0.055, low / 2 + 0.1), (0.5, 0.022, low / 2 + 0.1), CHAR, a, jag=(low, low * 0.45, 2.6), rough=0.016)
    if i in (0, 4):
        p.box(at(-0.1, 0, tall * 0.9), (0.4, 0.05, 0.035), CHAR, a @ spin(0, 0.09), rough=0.02)
    if i in (1, 4):
        p.box(at(0.05, 0, tall * 0.5), (0.47, 0.03, 0.03), CHAR, a @ spin(0, -0.6), rough=0.02)
    p.add("ball", at(0.12, 0.12, 0), (0.36, 0.2, 0.1), ASH, a, rough=0.03)
    return p


def brick(rot, i):
    """벽돌 벽. 2번에는 창문 구멍이 있어요"""
    p, tall = Pile(200 + i), [1.5, 1.05, 1.45, 0.6, 0.3][i]
    a = spin(np.pi / 2 * rot)
    at = lambda x, y, z: a @ np.float32([x, y, z])
    if i == 2:
        p.box(at(0, 0, 0.28), (0.5, 0.11, 0.28), BRICK, a)
        p.box(at(-0.4, 0, 0.72), (0.1, 0.11, 0.72), BRICK, a, jag=(1.4, 0.14, 3.0))
        p.box(at(0.4, 0, 0.72), (0.1, 0.11, 0.72), BRICK, a, jag=(1.3, 0.2, 3.0))
        p.box(at(0, 0, 1.2), (0.5, 0.11, 0.12), BRICK, a, jag=(1.28, 0.12, 3.0))
        p.box(at(0, 0, 0.575), (0.34, 0.14, 0.025), PLASTER, a)
        p.box(at(-0.27, 0, 0.83), (0.025, 0.04, 0.26), CHAR, a)
        p.box(at(0.03, 0, 0.78), (0.02, 0.035, 0.2), CHAR, a @ spin(0, 0.12))
    else:
        p.box(at(0, 0, tall * 0.6), (0.5, 0.11, tall * 0.6), BRICK, a, jag=(tall * 0.86, tall * 0.26, 2.4))
    for _ in range(5):
        p.box(at(p.rng.uniform(-0.45, 0.45), p.rng.uniform(0.14, 0.34), 0.03), (0.08, 0.04, 0.035), BRICK, spin(p.rng.uniform(0, 3), p.rng.uniform(-0.5, 0.5)))
    p.add("ball", at(-0.1, 0.12, 0), (0.42, 0.2, 0.09), ASH, a, rough=0.03)
    return p


def pier(kind, i):
    """벽이 꺾이는 모서리"""
    p, h = Pile(300 + kind * 10 + i), [1.55, 0.95][i]
    if kind == 0:
        p.box((0, 0, h / 2), (0.085, 0.085, h / 2), CHAR, spin(0.1, 0.03), jag=(h * 0.94, 0.12, 6.0), rough=0.022)
        for r in (0, 1):
            p.box((0.25 - 0.25 * r, 0.25 * r, 0.05), (0.25 if r == 0 else 0.07, 0.25 if r else 0.07, 0.05), CHAR)
    else:
        p.box((0, 0, h / 2), (0.17, 0.17, h / 2), BRICK, jag=(h * 0.92, 0.18, 3.0))
        for s in (-1, 1):
            p.box((0.3 * s, 0, h * 0.26), (0.2, 0.11, h * 0.26), BRICK, jag=(h * 0.42, 0.14, 3.0))
            p.box((0, 0.3 * s, h * 0.26), (0.11, 0.2, h * 0.26), BRICK, jag=(h * 0.42, 0.14, 3.0))
    return p


def chimney(rot):
    """집은 다 타고 굴뚝만 남았어요"""
    p, a = Pile(330 + rot), spin(np.pi / 2 * rot)
    at = lambda x, y, z: a @ np.float32([x, y, z])
    p.box(at(-0.3, 0, 0.36), (0.13, 0.27, 0.36), BRICK, a).box(at(0.3, 0, 0.36), (0.13, 0.27, 0.36), BRICK, a)
    p.box(at(0, -0.2, 0.36), (0.3, 0.07, 0.36), CHAR, a).box(at(0, 0, 0.8), (0.46, 0.3, 0.1), BRICK, a)
    p.box(at(0, 0.02, 0.92), (0.49, 0.34, 0.03), PLASTER, a)
    p.box(at(0, -0.02, 1.9), (0.21, 0.2, 1.0), BRICK, a, jag=(2.72, 0.12, 5.0)).box(at(0, 0, 1.0), (0.34, 0.25, 0.12), BRICK, a)
    p.add("ball", at(0, 0.16, 0), (0.45, 0.3, 0.09), ASH, a, rough=0.03)
    return p


def heap(i):
    """잿더미와 타다 만 들보"""
    p = Pile(350 + i)
    p.add("ball", (0, 0, 0), (0.47, 0.44, [0.24, 0.32, 0.18, 0.28][i]), ASH, rough=0.05)
    for _ in range(7):
        long = p.rng.uniform(0.3, 0.52)
        p.box((*p.rng.uniform(-0.16, 0.16, 2), p.rng.uniform(0.12, 0.34)), (long, 0.038, 0.045), CHAR, spin(p.rng.uniform(0, 6), p.rng.normal(0, 0.4)), rough=0.02)
    for _ in range(9):
        a, r = p.rng.uniform(0, 6.3), p.rng.uniform(0.2, 0.42)
        p.box((np.cos(a) * r, np.sin(a) * r, 0.1), (0.075, 0.055, 0.014), [TILE, BRICK][i % 2], spin(p.rng.uniform(0, 6), p.rng.normal(0, 0.5), p.rng.normal(0, 0.4)))
    return p


def rafters(rot):
    """내려앉은 지붕 (세 칸 x 두 칸): 한쪽은 땅에, 한쪽은 벽에 걸쳤어요"""
    p, a = Pile(370 + rot), spin(np.pi / 2 * rot)
    mid = np.float32([-1, -0.5, 0]) if rot == 0 else np.float32([-0.5, -1, 0])
    at = lambda x, y, z: a @ np.float32([x, y, z]) + mid
    tilt = 0.5
    face = a @ spin(0, 0, tilt)
    lift = lambda x, v, up=0.0: at(x, v * np.cos(tilt) * 0.95 - 0.02, 0.5 + v * np.sin(tilt) + up)
    for x in np.linspace(-1.35, 1.35, 9):
        long = 0.88 * p.rng.uniform(0.6, 1.04)
        p.box(lift(x, p.rng.uniform(-0.12, 0.1)), (0.035, long, 0.05), CHAR, a @ spin(0, 0, tilt + p.rng.normal(0, 0.06)), rough=0.02)
    for v in (-0.75, -0.25, 0.3, 0.72):
        p.box(lift(p.rng.uniform(-0.2, 0.2), v, 0.05), (1.25, 0.035, 0.02), CHAR, a @ spin(p.rng.normal(0, 0.03), 0, tilt), rough=0.016)
    for _ in range(4):
        p.box(lift(p.rng.uniform(-0.95, 0.95), p.rng.uniform(-0.5, 0.45), 0.085), (0.3, 0.2, 0.014), TILE, a @ spin(p.rng.normal(0, 0.1), 0, tilt), rough=0.02)
    p.add("ball", at(0, -0.5, 0), (1.3, 0.5, 0.16), ASH, a, rough=0.05).add("ball", at(0.3, 0.35, 0), (1.0, 0.5, 0.12), ASH, a, rough=0.05)
    return p


def left(name, rot):
    """쇠와 사기로 된 살림은 안 타고 남았어요"""
    p, a = Pile(390 + rot + len(name) * 7), spin(np.pi / 2 * rot)
    at = lambda x, y, z: a @ np.float32([x, y, z])
    if name == "bath":
        for y in (-0.22, 0.22):
            p.box(at(0, y, 0.2), (0.42, 0.035, 0.17), WHITE, a, r=0.03)
        for x in (-0.4, 0.4):
            p.box(at(x, 0, 0.2), (0.035, 0.23, 0.17), WHITE, a, r=0.03)
        p.box(at(0, 0, 0.07), (0.4, 0.22, 0.05), WHITE, a).add("ball", at(0.05, 0, 0.1), (0.33, 0.17, 0.09), ASH, a, rough=0.03)
    elif name == "stove":
        p.box(at(0, 0, 0.33), (0.3, 0.27, 0.33), RUST, a, r=0.02).box(at(0, 0.28, 0.27), (0.23, 0.015, 0.17), CHAR, a)
        p.box(at(0, -0.24, 0.74), (0.3, 0.03, 0.1), RUST, a)
        for x in (-0.14, 0.14):
            for y in (-0.1, 0.12):
                p.add("rod", at(x, y, 0.67), (0.075, 0, 0.015), CHAR)
    elif name == "fridge":
        lean = a @ spin(0, 0.12, 0.05)
        p.box(at(0, 0, 0.62), (0.28, 0.27, 0.62), RUST, lean, r=0.03).box(at(0.42, 0.3, 0.58), (0.03, 0.27, 0.55), RUST, a @ spin(-0.5, 0.1), r=0.015)
        p.box(at(0, 0.24, 0.62), (0.22, 0.05, 0.54), CHAR, lean)
    elif name == "bedframe":
        for x in (-0.45, 0.45):
            for y in (-0.28, 0.28):
                p.box(at(x, y, 0.26 if x < 0 else 0.17), (0.02, 0.02, 0.26 if x < 0 else 0.17), RUST, a)
            p.box(at(x, 0, 0.48 if x < 0 else 0.3), (0.018, 0.29, 0.018), RUST, a)
        for y in np.linspace(-0.27, 0.27, 6):
            p.box(at(0, y, 0.2 + p.rng.normal(0, 0.02)), (0.44, 0.012, 0.012), RUST, a)
        for x in np.linspace(-0.4, 0.4, 7):
            p.box(at(x, 0, 0.2 + p.rng.normal(0, 0.025)), (0.012, 0.28, 0.012), RUST, a)
    elif name == "boiler":
        p.add("rod", at(0, 0, 0.6), (0.19, 0, 0.52), RUST, spin(0, 0.06)).box(at(0.05, 0, 1.25), (0.025, 0.025, 0.2), RUST, spin(0, 0.3))
        for x in (-0.12, 0.12):
            p.box(at(x, 0, 0.05), (0.02, 0.14, 0.06), RUST, a)
    return p


def slab(i):
    """들고 일어난 길바닥"""
    p = Pile(420 + i)
    for k in range(3 + i % 2):
        a = p.rng.uniform(0, 6.3)
        p.box((np.cos(a) * 0.2, np.sin(a) * 0.2, 0.09 + 0.03 * k), (p.rng.uniform(0.22, 0.36), p.rng.uniform(0.18, 0.3), 0.05), ROAD, spin(p.rng.uniform(0, 6), p.rng.choice([-1, 1]) * p.rng.uniform(0.25, 0.7)), rough=0.03)
    return p


# ------------------------------------------------------------ 길에 난 틈과 구덩이 (파인 깊이를 따라가며 그려요)

def web(p, off, size):
    """갈라진 아스팔트의 금까지 거리 (거북 등처럼 갈라져요)"""
    q = p / size + off[:2]
    base = np.floor(q)
    one, two = np.full(p.shape[:-1], 9.0, np.float32), np.full(p.shape[:-1], 9.0, np.float32)
    for dx in (-1, 0, 1):
        for dy in (-1, 0, 1):
            c = base + np.float32([dx, dy])
            h = np.sin(c[..., 0] * 127.1 + c[..., 1] * 311.7) * 43758.5
            g = np.sin(c[..., 0] * 269.5 + c[..., 1] * 183.3) * 43758.5
            d = np.linalg.norm(c + np.stack([h - np.floor(h), g - np.floor(g)], -1) - q, axis=-1)
            two = np.where(d < one, one, np.minimum(two, d))
            one = np.minimum(one, d)
    return (two - one) * size


def torn(name, i):
    rng = np.random.default_rng(500 + i + len(name) * 31)
    wide, tall = {"crack": (230, 130), "crater": (240, 140), "fissure": (320, 180)}[name]
    foot = (wide / 2, tall / 2)
    ro, ground = view(wide, tall, foot, R * SS)
    off = rng.random(3).astype(np.float32) * 20
    way = [0.0, np.pi / 2, 0.3, 1.2][i % 4]
    ax, side = np.float32([np.cos(way), np.sin(way)]), np.float32([-np.sin(way), np.cos(way)])
    main = []
    if name == "fissure":
        # 번개처럼 꺾이며 벌어진 틈
        at = [-2.1, -1.5, -1.05, -0.5, 0.0, 0.55, 1.0, 1.55, 2.1]
        main = [ax * u + side * (k % 2 * 2 - 1) * rng.uniform(0.05, 0.24) for k, u in enumerate(at)]

    def flat(p):
        return np.concatenate([p, np.zeros(p.shape[:-1] + (1,), np.float32)], -1)

    def line(p):
        """큰 틈까지의 거리와, 거기서 틈이 얼마나 벌어졌는지"""
        best, wd = np.full(p.shape[:-1], 9.0, np.float32), np.zeros(p.shape[:-1], np.float32)
        for k in range(len(main) - 1):
            ab = main[k + 1] - main[k]
            h = np.clip(((p - main[k]) @ ab) / (ab @ ab), 0, 1)
            d = np.linalg.norm(p - main[k] - h[..., None] * ab, axis=-1)
            w = 0.36 * (1 - abs((k + h) / (len(main) - 1) * 2 - 1) ** 1.6)
            wd = np.where(d - w < best - wd, w, wd)
            best = np.where(wd == w, d, best)
        return best, wd

    def carve(p):
        """땅바닥보다 얼마나 낮은지"""
        q = flat(p)
        rag, big = noise(q * 6 + off) - 0.5, noise(q * 1.7 + off) - 0.5
        lace = web(p + (noise(q * 5 + off + 3)[..., None] - 0.5) * 0.12, off, 0.36 if name != "crack" else 0.42)
        if name == "crater":
            r = np.linalg.norm(p, axis=-1) + rag * 0.16 + big * 0.55
            hole = np.where(r < 1.0, 0.09 + 0.4 * np.clip(1 - (r / 1.0) ** 2, 0, 1), 0)
            thin = np.clip(1.75 - r, 0, 1) * 0.036
            return np.maximum(hole, np.clip((thin - lace) / 0.02, 0, 1) * 0.05)
        if name == "fissure":
            d, w = line(p)
            hole = np.clip((w - d - rag * 0.16) / 0.05, 0, 1) * 0.6
            thin = np.clip(1.0 - (d - w) / 0.75 + big, 0, 1) * 0.034 * (w > 0.02)
            return np.maximum(hole, np.clip((thin - lace) / 0.02, 0, 1) * 0.05)
        u, v = p @ ax, p @ side
        r = np.sqrt((u / 1.75) ** 2 + (v / 0.95) ** 2) + big * 1.0
        return np.clip((np.clip(1.05 - r, 0, 0.6) * 0.075 - lace) / 0.02, 0, 1) * 0.06

    # 높이판을 한 번만 만들어 두고 읽어요
    span, fine = 3.2, 0.008
    line_up = np.arange(-span, span, fine, dtype=np.float32)
    plate = carve(np.stack(np.meshgrid(line_up, line_up, indexing="ij"), -1)).astype(np.float32)

    def depth(p):
        return nd.map_coordinates(plate, [(p[..., 0] + span) / fine, (p[..., 1] + span) / fine], order=1, mode="nearest")

    t = ground.copy()
    for _ in range(44):
        p = ro + RD * t[..., None]
        gap = p[..., 2] + depth(p[..., :2])
        t += np.maximum(gap, 0) * 0.3
    p = ro + RD * t[..., None]
    e = 0.02
    hx = depth(p[..., :2] + np.float32([e, 0])) - depth(p[..., :2] - np.float32([e, 0]))
    hy = depth(p[..., :2] + np.float32([0, e])) - depth(p[..., :2] - np.float32([0, e]))
    n = unit(np.dstack([hx / (2 * e), hy / (2 * e), np.ones_like(hx)]))
    down = np.maximum(-p[..., 2], 0)
    q = p + off
    mid, dot = noise(q * 7), noise(q * 30)
    dirt = np.float32([0.2, 0.17, 0.145]) * (0.6 + 0.5 * mid + 0.4 * dot)[..., None]
    edge = np.float32([0.36, 0.35, 0.34]) * (0.75 + 0.5 * dot)[..., None]
    k = np.clip((down - 0.07) / 0.03, 0, 1)[..., None]
    lit = (np.clip(n @ L, 0, None) * 0.8 + 0.3) * np.clip(1.05 - down * 2.3, 0.1, 1)
    col = (edge * (1 - k) + dirt * k) * lit[..., None]
    pit = nd.map_coordinates(nd.maximum_filter(plate, 15), [(p[..., 0] + span) / fine, (p[..., 1] + span) / fine], order=0, mode="nearest")
    lane = pit < 0.07       # 가는 금은 속이 까매요
    col = np.where(lane[..., None], np.float32([0.05, 0.047, 0.045]), col)
    mask = np.clip(down / 0.012, 0, 1) * np.where(lane, 0.7, 1.0)
    whole = np.clip(down / 0.012, 0, 1) * ~lane
    if name == "fissure":
        # 틈 밑에서 아직 타고 있어요
        glow = np.clip((down - 0.1) / 0.3, 0, 1) * 0.82 * (0.15 + 0.8 * mid + 0.35 * noise(q * 2.3 + 7))
        hot = np.stack([np.clip(glow * 2.0, 0, 1), np.clip(glow * 1.2 - 0.25, 0, 1), np.clip(glow * 0.8 - 0.45, 0, 1)], -1)
        col = np.maximum(col * 0.4, hot * ~lane[..., None])
    # 가장자리의 그을음과 흙먼지
    near = nd.gaussian_filter((whole if name != "crack" else mask).astype(np.float32), 16 if name != "crack" else 9)
    halo = np.clip(near * 1.5, 0, 1) * {"crack": 0.22, "crater": 0.5, "fissure": 0.7}[name] * (0.55 + 0.6 * mid)
    a = np.maximum(mask, halo)
    dust = np.float32([0.05, 0.046, 0.043]) if name == "fissure" else np.float32([0.1, 0.09, 0.082])
    m = np.clip(mask, 0, 1)[..., None]
    col = col * m + dust * (1 - m)
    return piece(np.clip(col * 1.15, 0, 1), np.clip(a, 0, 1), SS, R, foot)


def soot(i):
    """창문 위로 핥고 올라간 그을음. 벽 한 칸(32 x 56픽셀)에 겹쳐요"""
    rng = np.random.default_rng(700 + i)
    w, h = 32 * R, 56 * R
    y, x = np.mgrid[0:h, 0:w].astype(np.float32)
    u, v = x / w, y / h
    off = rng.random(3).astype(np.float32) * 20
    n = noise(np.dstack([u * 5, v * 3, np.zeros_like(u)]) + off) * 0.6 + noise(np.dstack([u * 14, v * 7, np.zeros_like(u)]) + off) * 0.4
    lick = np.clip(1 - np.abs(u - 0.5 - (n - 0.5) * 0.35) / (0.2 + 0.3 * (1 - v)), 0, 1) * np.clip((0.78 - v) * 2.2, 0, 1)
    veil = np.clip(0.75 - v * 0.55 + (n - 0.5) * 0.9, 0, 1) * 0.6
    a = np.clip(np.maximum(lick * 1.25, veil), 0, 0.93)
    im = np.dstack([np.full((h, w), 15.0), np.full((h, w), 13.0), np.full((h, w), 12.0), a * 255]).astype(np.uint8)
    return im, 0.0, float(h), R


def job(a):
    how, *arg = a
    if how == "stand":
        name, make, args, *box = arg
        whole, dark = draw(make(*args), *box)
        return {name: whole, name + "s": dark}
    if how == "torn":
        return {f"{arg[0]}{arg[1]}": torn(*arg)}
    return {f"soot{arg[0]}": soot(arg[0])}


def jobs():
    one = (112, 130, (56, 96))
    out = [("stand", f"j_stud{i}{r}/0", stud, (r, i), *one) for i in range(5) for r in (0, 1)]
    out += [("stand", f"j_{'brick' if i < 3 else 'bricklow'}{i % 3}{r}/0", brick, (r, i), *one) for i in range(5) for r in (0, 1)]
    out += [("stand", f"j_{('studpier', 'brickpier')[k]}{i}/0", pier, (k, i), *one) for k in (0, 1) for i in (0, 1)]
    out += [("stand", f"j_chimney{r}/0", chimney, (r,), 120, 176, (60, 140)) for r in (0, 1)]
    out += [("stand", f"j_cinder{i}/0", heap, (i,), 110, 90, (55, 58)) for i in range(4)]
    out += [("stand", f"j_rafters{r}/0", rafters, (r,), 240, 190, (120 + (16 if r == 0 else -16), 140)) for r in (0, 1)]
    out += [("stand", f"j_{n}{r}/0", left, (n, r), *one) for n in ("bath", "stove", "fridge", "bedframe", "boiler") for r in (0, 1)]
    out += [("stand", f"j_slab{i}/0", slab, (i,), 110, 90, (55, 58)) for i in range(3)]
    out += [("torn", "crack", i) for i in range(4)] + [("torn", "crater", i) for i in range(2)] + [("torn", "fissure", i) for i in range(2)]
    return out + [("soot", i) for i in range(3)]


if __name__ == "__main__":
    from multiprocessing import Pool
    with Pool(8) as pool:
        got = pool.map(job, jobs())
    sheet = Image.new("RGBA", (1900, 1500), (70, 66, 62, 255))
    x = y = 0
    for d in got:
        name = [k for k in d][0]
        im = d[name][0]
        big = im.shape[1] > 300 or "rafters" in name
        w, h = (480 if big else 190), 290 if not big else 380
        if x + w > 1900:
            x, y = 0, y + 270
        fx, fy = x + w / 2, y + 210
        for k in ([name + "s"] if name + "s" in d else []) + [name]:
            im, ax, ay, r = d[k]
            im = Image.fromarray(im)
            if r == 1:
                im = im.resize((im.width * 2, im.height * 2)); ax *= 2; ay *= 2
            try:
                sheet.alpha_composite(im, (max(0, int(fx - ax)), max(0, int(fy - ay))))
            except ValueError:
                pass
        x += w
    sheet.convert("RGB").save(sys.argv[1])
