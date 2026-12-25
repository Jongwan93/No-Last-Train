"""산과 들의 바위를 그려요. animals.py가 부릅니다. 혼자 돌리면 미리 보기 한 장을 저장해요: python rocks.py <그림 파일>
아무렇게나 깎인 면들로 둘러싸인 덩어리를 광선으로 따라가며 그려요. 빛의 방향과 보는 각도는 prop.gdshader와 같아요.
rock/0~5 = 한 칸 바위, crag/0~3 = 네 칸짜리 큰 바위, 뒤에 s가 붙으면 그림자, w가 붙으면 쌓인 눈. 게임의 1픽셀 = 그림의 2픽셀"""
import sys
import numpy as np
from PIL import Image
from scipy import ndimage as nd

R, SS, UNIT = 2, 2, 45.2548
Q = 0.70710678


def turn(x, y, z):      # 화면 기준 → 칸 기준 (마지막이 높이)
    return np.stack([(x + z) * Q, (z - x) * Q, y], -1).astype(np.float32)


def unit(v):
    return v / np.maximum(np.linalg.norm(v, axis=-1, keepdims=True), 1e-6)


RD = turn(*np.float32([0, -0.5, -0.8660254]))
L = unit(turn(*np.float32([-0.62, 0.85, 0.5])))
_grid = np.random.default_rng(5).random((32, 32, 32)).astype(np.float32)


def noise(p):
    i = np.floor(p)
    f = p - i
    c = np.moveaxis(i + f * f * (3 - 2 * f), -1, 0)
    return nd.map_coordinates(_grid, c, order=1, mode="grid-wrap")


class Rock:
    def __init__(self, seed, lumps):
        """lumps: [가운데 x, y, 반 너비 x, y, 높이] 여러 개"""
        rng = np.random.default_rng(seed)
        self.off, self.lumps = rng.random(3).astype(np.float32) * 20, []
        for cx, cy, hx, hy, hz in lumps:
            size = np.float32([hx, hy, hz])
            a = np.arange(8) / 8 * 2 * np.pi + rng.uniform(-0.3, 0.3, 8) + rng.random() * 6
            side = np.stack([np.cos(a), np.sin(a), rng.uniform(-0.05, 0.6, 8)], -1)
            b = np.arange(5) / 5 * 2 * np.pi + rng.random() * 6
            top = np.stack([np.cos(b) * 0.65, np.sin(b) * 0.65, rng.uniform(0.6, 1.3, 5)], -1)
            cap = np.float32([[rng.normal(0, 0.22), rng.normal(0, 0.22), 1]])
            n = unit(np.concatenate([side, top, cap])).astype(np.float32)
            far = np.linalg.norm(n * size, axis=-1) * np.concatenate([rng.uniform(0.74, 1.0, 8), rng.uniform(0.7, 0.95, 5), rng.uniform(0.78, 0.95, 1)])
            self.lumps.append((np.float32([cx, cy, 0]), n, far.astype(np.float32)))

    def d(self, p, fine=True):
        out = np.full(p.shape[:-1], 1e3, np.float32)
        for at, n, far in self.lumps:
            k = (p - at) @ n.T - far
            m = k.max(-1)
            # 모서리는 비바람에 살짝 닳아 있어요
            out = np.minimum(out, m + 0.022 * np.log(np.exp((k - m[..., None]) / 0.022).sum(-1)))
        q = p + self.off
        out = out + (noise(q * 2.6) - 0.5) * 0.11
        if fine:
            out = out + (noise(q * 8.0) - 0.5) * 0.034 + (noise(q * 21.0) - 0.5) * 0.012
            layer = noise(q * np.float32([1.3, 1.3, 6.5]))      # 옆으로 난 금
            out = out + 0.02 * np.exp(-((layer - 0.5) / 0.035) ** 2)
        return out


def draw(rock, wide, tall, base):
    """→ [바위, 그림자, 눈] (그림, 기준점 x, 기준점 y, 배율)"""
    k = R * SS
    y, x = np.mgrid[0:tall * k, 0:wide * k].astype(np.float32)
    x, y = ((x + 0.5) / k - wide / 2) / UNIT, ((y + 0.5) / k - base) / UNIT
    o = np.zeros_like(x)
    ro = turn(x, -0.8660254 * y, 0.5 * y) - RD * 5
    ground = -ro[..., 2] / RD[2]
    t, live = np.full(x.shape, 2.0, np.float32), np.ones(x.shape, bool)
    for _ in range(90):
        d = rock.d(ro[live] + RD * t[live][:, None])
        t[live] += np.maximum(d, 0.0008) * 0.75
        on = live.copy()
        on[live] = (d > 0.0012) & (t[live] < ground[live] + 0.02)
        live = on
        if not live.any():
            break
    p = ro + RD * t[..., None]
    # 풀이 밑동을 들쭉날쭉 가려요
    hem = 0.015 + 0.085 * noise(np.stack([x * 34, y * 5, o], -1)) * noise(np.stack([x * 5 + 9, y * 3, o], -1)) * 1.6
    hit = (t < ground) & (p[..., 2] > hem)
    P = p[hit]
    e = 0.004
    n = unit(np.stack([rock.d(P + np.float32(v) * e) - rock.d(P - np.float32(v) * e) for v in np.eye(3)], -1))
    q = P + rock.off
    big, mid, dot = noise(q * 2.1 + 7), noise(q * 7.0 + 3), noise(q * 38.0)
    col = np.float32([0.47, 0.45, 0.42]) * (1 - big[:, None]) + np.float32([0.37, 0.355, 0.34]) * big[:, None]
    col = col * (0.72 + 0.3 * mid + 0.26 * dot)[:, None]
    rust = np.clip((noise(q * np.float32([4, 4, 1.6]) + 11) - 0.62) * 4, 0, 1) * 0.35      # 빗물이 흘러내린 누런 자국
    col = col * (1 - rust[:, None]) + np.float32([0.36, 0.28, 0.2]) * rust[:, None]
    lichen = np.clip((noise(q * 9.0 + 23) * 0.7 + noise(q * 25.0) * 0.3 - 0.66) * 12, 0, 1) * 0.5
    col = col * (1 - lichen[:, None]) + np.float32([0.56, 0.57, 0.47]) * lichen[:, None]
    # 이끼는 위를 보는 우묵한 데와 그늘진 밑동에
    moss = np.clip((n[:, 2] - 0.45) * 1.5 + (noise(q * 4.2 + 31) - 0.62) * 5 + (dot - 0.5), 0, 1) * 0.72
    moss = np.maximum(moss, np.clip(1 - P[:, 2] / 0.16, 0, 1) * (0.35 + 0.5 * mid))
    green = np.float32([0.21, 0.235, 0.11]) * (0.65 + 0.75 * dot[:, None])
    col = col * (1 - moss[:, None]) + green * moss[:, None]

    sun, st = np.ones(len(P), np.float32), np.full(len(P), 0.03, np.float32)
    for _ in range(22):
        d = rock.d(P + n * 0.01 + L * st[:, None], False)
        sun = np.minimum(sun, np.clip(9 * d / st + 0.15, 0, 1))
        st += np.clip(d, 0.02, 0.12)
    ao = np.ones(len(P), np.float32)
    for s in (0.04, 0.09, 0.17):
        g = P + n * s
        ao -= np.clip(s - np.minimum(rock.d(g), g[:, 2] + 0.02), 0, None) * 1.9
    ao = np.clip(ao, 0.25, 1)
    lit = np.float32([1.18, 1.12, 1.0]) * (np.clip(n @ L, 0, None) * sun)[:, None] + np.float32([0.38, 0.41, 0.47]) * (ao * (0.7 + 0.3 * n[:, 2]))[:, None]

    def small(a, f):
        h, w = a.shape[0] // f, a.shape[1] // f
        return a[:h * f, :w * f].reshape(h, f, w, f, -1).mean((1, 3))

    def piece(rgb, a, f, r):
        cov = small(a[..., None], f)
        c = small(rgb * a[..., None], f) / np.maximum(cov, 1e-4)
        im = np.dstack([np.clip(c * 255, 0, 255), cov * 255]).round().astype(np.uint8)
        im[im[..., 3] < 6] = 0
        ys, xs = np.nonzero(im[..., 3])
        y0, y1, x0, x1 = ys.min(), ys.max() + 1, xs.min(), xs.max() + 1
        return im[y0:y1, x0:x1], wide / 2 * r - x0, base * r - y0, r

    whole = np.zeros((*x.shape, 3), np.float32)
    whole[hit] = np.clip(col * lit * 1.1, 0, 1)
    snow, cover = np.zeros_like(whole), np.zeros(x.shape, np.float32)
    cover[hit] = np.clip((n[:, 2] - 0.5 + (mid - 0.5) * 0.5) * 6, 0, 1)
    snow[hit] = np.clip(np.float32([0.88, 0.92, 0.98]) * (0.62 + 0.4 * np.clip(n @ L, 0, 1) * sun)[:, None], 0, 1)
    # 바닥에 진 그림자
    f = k
    G = (ro + RD * ground[..., None])[::f, ::f]
    m, st = np.ones(G.shape[:2], np.float32), np.full(G.shape[:2], 0.02, np.float32)
    for _ in range(34):
        d = rock.d(G + L * st[..., None], False)
        m = np.minimum(m, np.clip(7 * d / st, 0, 1))
        st += np.clip(d, 0.03, 0.15)
    m = np.minimum(m, np.clip(rock.d(G, False) * 7, 0, 1))
    dark = nd.gaussian_filter(1 - m, 1.3) * 0.46
    return [piece(whole, hit.astype(np.float32), SS, R), piece(np.zeros((*dark.shape, 3), np.float32), dark, 1, 1), piece(snow, cover, SS, R)]


ROCKS = [
    [(0, 0, 0.52, 0.47, 0.6), (0.36, 0.26, 0.16, 0.15, 0.17)],
    [(-0.03, 0, 0.44, 0.54, 0.84)],
    [(0, -0.05, 0.56, 0.46, 0.42), (-0.22, 0.34, 0.2, 0.15, 0.2)],
    [(-0.14, -0.1, 0.42, 0.44, 0.72), (0.26, 0.18, 0.31, 0.33, 0.4)],
    [(0.1, -0.12, 0.38, 0.38, 0.54), (-0.26, 0.14, 0.3, 0.34, 0.36), (0.24, 0.32, 0.15, 0.13, 0.14)],
    [(0, 0, 0.55, 0.52, 0.7)],
]
CRAGS = [
    [(-0.2, -0.25, 0.75, 0.66, 1.25), (0.45, 0.4, 0.5, 0.5, 0.62), (-0.55, 0.62, 0.3, 0.28, 0.35)],
    [(0.1, -0.1, 0.62, 0.85, 1.0), (-0.52, 0.3, 0.44, 0.52, 0.66), (0.6, 0.65, 0.28, 0.24, 0.27)],
    [(-0.35, -0.2, 0.55, 0.7, 1.5), (0.35, -0.1, 0.5, 0.65, 0.95), (0.15, 0.6, 0.5, 0.34, 0.44)],
    [(0, 0, 0.95, 0.8, 0.72), (0.2, -0.35, 0.55, 0.45, 1.05), (-0.62, 0.66, 0.24, 0.24, 0.24)],
]


def job(a):
    name, seed, lumps, *box = a
    return {name + end: one for end, one in zip(("", "s", "w"), draw(Rock(seed, lumps), *box))}


def jobs():
    return [(f"rock/{i}", 40 + i, r, 96, 88, 56) for i, r in enumerate(ROCKS)] + [(f"crag/{i}", 70 + i, r, 176, 168, 112) for i, r in enumerate(CRAGS)]


if __name__ == "__main__":
    from multiprocessing import Pool
    with Pool(6) as pool:
        got = pool.map(job, jobs())
    sheet = Image.new("RGBA", (1900, 1000), (72, 80, 42, 255))
    for i, d in enumerate(got):
        name = list(d)[0]
        at = (170 + i * 290, 170) if i < 6 else (240 + (i - 6) * 450, 640)
        for end in ("s", ""):
            im, fx, fy, r = d[name + end]
            im = Image.fromarray(im)
            if r == 1:
                im = im.resize((im.width * 2, im.height * 2)); fx *= 2; fy *= 2
            sheet.alpha_composite(im, (int(at[0] - fx), int(at[1] - fy)))
    sheet.convert("RGB").save(sys.argv[1])
