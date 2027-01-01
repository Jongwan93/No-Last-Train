"""도시마다 다른 길거리(street_props.gd)와 길바닥 무늬를 한 장(assets/art/street.png)에 모아요.
  godot --path . -s res://tools/art/bake_props.gd -- <폴더> street
  python tools/art/street.py <폴더> assets/art          (다시 구운 몇 가지만 갈아 끼우려면 끝에 patch)
street.json: 이름 -> town.json과 같은 일곱 숫자. 게임에서는 무늬 자리의 x에 16을 더해서 구분해요 (iso_view.gd의 BOTH 셰이더)
이름 끝의 g = 빛나는 곳만. 밤에 전기가 들어오면 그 위에 밝게 덧그려요"""
import glob, json, os, sys
from multiprocessing import Pool
import numpy as np
from PIL import Image
from scipy import ndimage as nd
from scipy.spatial import cKDTree
import shrink

T = 128                                  # 한 칸을 그리는 점의 수
N = T * 8                                # 무늬 하나는 8x8칸이에요
YY, XX = np.mgrid[0:N, 0:N]


def thing(path):
    out = shrink.prop(path)
    name, n, cw, ch, fx, fy = os.path.basename(path)[:-4].split("-")
    n, cw, ch = int(n), int(cw), int(ch)
    rgb, mat = shrink.load(path)
    r = out[f"{name}/0"][3]
    lay = shrink.layers(rgb, mat, [7], r)
    if 7 in lay:
        col, a = lay[7]
        W, H = round(cw * r), round(ch * r)
        for i in range(n):
            box = np.s_[i // 8 * H:(i // 8 + 1) * H, i % 8 * W:(i % 8 + 1) * W]
            one = shrink.cut(col[box] * 1.06, a[box], (int(fx), int(fy)), r)
            if one:
                out[f"{name}/{i}g"] = one
    return out


# ------------------------------------------------------------ 무늬 재료
class Mix:
    def __init__(self, seed):
        self.r = np.random.default_rng(seed)

    def blur(self, s, t=None):
        """이어 붙여도 끊기지 않는 잡음 (대략 -0.5~0.5)"""
        k = nd.gaussian_filter(self.r.random((N, N)).astype(np.float32), (s, t or s), mode="wrap")
        k -= k.mean()
        return k / (np.abs(k).max() + 1e-6) * 0.5

    def cells(self, n, even=0.5):
        """둥근 돌을 깐 자리: (돌의 번호, 가장자리에서 얼마나 먼지)"""
        g = np.stack(np.meshgrid(np.arange(n), np.arange(n)), -1).reshape(-1, 2).astype(float)
        g[:, 0] += (g[:, 1] % 2) * 0.5
        g += self.r.random(g.shape) * (1 - even) * 0.8
        g = g / n * N % N
        d, i = cKDTree(g, boxsize=N).query(np.stack([XX, YY], -1).reshape(-1, 2) + 0.0, k=2, workers=1)
        return i[:, 0].reshape(N, N), (d[:, 1] - d[:, 0]).reshape(N, N)

    def tone(self, ids, n=8192):
        return self.r.random(n).astype(np.float32)[ids % n]


def paint(v, dark, light):
    v = np.clip(v, 0, 1)[..., None]
    return np.array(dark, np.float32) * (1 - v) + np.array(light, np.float32) * v


def bricks(bw, bh, shift=0.5):
    """엇갈려 쌓은 벽돌: (번호, 이음매까지의 거리)"""
    row = YY // bh
    x = (XX + ((row % 2) * bw * shift).astype(int)) % N
    dx, dy = x % bw, YY % bh
    return row * 97 + x // bw * 5, np.minimum(np.minimum(dx, bw - 1 - dx), np.minimum(dy, bh - 1 - dy))


def herring(w):
    """물고기 뼈 모양으로 깐 벽돌 (길이는 폭의 두 배)"""
    gx, gy = XX // w, YY // w
    k = (gx - gy) % 4
    ax = np.where(k == 1, gx - 1, gx)
    ay = np.where(k == 3, gy - 1, gy)
    flat = k < 2
    x0, y0 = np.where(flat, ax, gx) * w, np.where(flat, gy, np.where(k == 2, gy, gy - 1)) * w
    ww, hh = np.where(flat, 2 * w, w), np.where(flat, w, 2 * w)
    dx, dy = XX - x0, YY - y0
    return (x0 // w % (N // w)) * 131 + (y0 // w % (N // w)) * 17, np.minimum(np.minimum(dx, ww - 1 - dx), np.minimum(dy, hh - 1 - dy))


def seam(col, d, wide=2.0, deep=0.62, tint=None):
    k = np.clip(d / wide, 0, 1)[..., None]
    low = col * deep if tint is None else np.array(tint, np.float32)
    return low * (1 - k) + col * k


def grounds():
    o = {}
    m = Mix(11)
    wide, mid, fine = m.blur(70), m.blur(16), m.blur(0.9)
    dirty = 1 - 0.13 * np.clip(m.blur(40) * 4, 0, 1)[..., None]

    # ---- 인도
    # 유리 도시: 두 칸에 하나씩 놓인 큰 화강암 판과 가는 줄눈, 껌 자국
    i, d = bricks(128, 64)
    c = paint(0.5 + (m.tone(i) - 0.5) * 0.35 + wide * 0.3 + fine * 0.9, (122, 126, 132), (172, 175, 179))
    c = np.where((m.tone(i + 7) > 0.9)[..., None], c * 0.86, c)
    spots = nd.gaussian_filter((m.r.random((N, N)) > 0.99985).astype(np.float32), 2.4, mode="wrap") * 30
    o["walk_glass"] = seam(c, d, 2.4, 0.6) * dirty * (1 - 0.3 * np.clip(spots, 0, 1))[..., None]
    # 안개 도시: 바닷바람에 바랜 널판
    row = YY // 32
    x = (XX + row * 211) % N
    grain = nd.gaussian_filter(m.r.random((N, N)), (0.7, 24), mode="wrap") * 1.0
    grain = (grain - grain.mean()) / grain.std() * 0.12
    board = np.minimum(np.minimum(YY % 32, 31 - YY % 32), np.minimum(x % 512, 511 - x % 512))
    k = m.tone(row * 31 + x // 512)
    planks = 0.5 + (k - 0.5) * 0.55 + grain + wide * 0.2
    nail = ((np.abs(x % 512 - 14) < 2.6) | (np.abs(x % 512 - 498) < 2.6)) & ((np.abs(YY % 32 - 9) < 2.6) | (np.abs(YY % 32 - 23) < 2.6))
    o["walk_harbor"] = np.where(nail[..., None], 74, seam(paint(planks, (118, 116, 110), (176, 172, 162)), board, 2.6, 0.42))
    # 서부: 흙 묻은 갈색 널판 길
    o["walk_western"] = np.where(nail[..., None], 48, seam(paint(planks + mid * 0.3, (104, 76, 50), (166, 128, 88)), board, 2.6, 0.4))
    # 꿈나라: 파스텔 네모와 별
    i = (XX // 128 + YY // 128) % 4
    d = np.minimum(np.minimum(XX % 128, 127 - XX % 128), np.minimum(YY % 128, 127 - YY % 128))
    base = np.array([(226, 200, 204), (202, 216, 222), (230, 220, 194), (208, 220, 202)], np.float32)[i]
    a, r = np.arctan2(YY % 128 - 63.5, XX % 128 - 63.5), np.hypot(YY % 128 - 63.5, XX % 128 - 63.5)
    star = r < 26 + 12 * np.cos(a * 5 + 1.57)
    base = np.where((star & ((XX // 128 * 3 + YY // 128) % 4 == 0))[..., None], np.array((255, 246, 214), np.float32), base)
    o["walk_magic"] = seam(base * (0.94 + wide * 0.12 + fine * 0.12)[..., None], d, 2.4, 0.84) * dirty
    # 카지노: 물결치는 검고 흰 돌 조각
    i, d = m.cells(110, 0.75)
    wave = np.sin((YY + 46 * np.sin(XX / N * 6.2832 * 4)) / N * 6.2832 * 6) > 0
    c = np.where(wave[..., None], paint(m.tone(i) + fine, (104, 88, 108), (132, 112, 134)), paint(m.tone(i) + fine, (182, 170, 158), (212, 202, 188)))
    o["walk_neon"] = seam(c, d, 1.8, 0.7) * dirty
    # 재즈: 크기가 제각각인 푸른 판석, 틈에 이끼
    i, d = m.cells(19, 0.35)
    c = paint(0.5 + (m.tone(i) - 0.5) * 0.7 + wide * 0.3 + mid * 0.4 + fine * 0.5, (96, 100, 108), (158, 154, 148))
    o["walk_jazz"] = seam(c, d, 4.5, 0.5, (74, 82, 58)) * dirty
    # 대학: 물고기 뼈로 깐 붉은 벽돌
    i, d = herring(32)
    c = paint(0.5 + (m.tone(i) - 0.5) * 0.8 + wide * 0.3 + fine * 0.7, (126, 62, 48), (180, 100, 76))
    o["walk_campus"] = seam(c, d, 2.2, 0.6, (112, 92, 80)) * dirty
    # 한옥: 마사토 위에 띄엄띄엄 놓은 넓적한 박석
    i, d = m.cells(15, 0.5)
    soil = paint(0.5 + wide * 0.5 + mid * 0.4 + fine * 1.2, (178, 156, 120), (212, 192, 154))
    stone = paint(0.55 + (m.tone(i) - 0.5) * 0.5 + mid * 0.5 + fine * 0.5, (142, 138, 130), (188, 184, 174))
    k = np.clip((d - 13) / 3, 0, 1)[..., None]
    o["walk_hanok"] = soil * (1 - k) * (1 - 0.28 * np.exp(-((d - 11) / 3.0) ** 2))[..., None] + stone * k
    # 운하: 작은 네모 회색 돌과 붉은 띠
    i, d = bricks(32, 32, 0.5)
    c = paint(0.5 + (m.tone(i) - 0.5) * 0.7 + wide * 0.3 + fine * 0.6, (124, 122, 118), (170, 166, 158))
    band = (YY % 512 < 64)
    c = np.where(band[..., None], paint(0.5 + (m.tone(i) - 0.5) * 0.7 + fine, (132, 70, 54), (172, 98, 76)), c)
    o["walk_canal"] = seam(c, d, 2.2, 0.62) * dirty
    # 쇠의 도시: 갈라진 시멘트 판, 녹물과 기름, 틈에 난 풀
    d = np.minimum(np.minimum(XX % 256, 255 - XX % 256), np.minimum(YY % 256, 255 - YY % 256))
    i = XX // 256 * 5 + YY // 256 * 9
    c = paint(0.5 + (m.tone(i) - 0.5) * 0.5 + wide * 0.6 + mid * 0.4 + fine, (112, 108, 100), (158, 152, 140))
    rusty = np.clip(m.blur(34) * 5 - 0.7, 0, 1)[..., None] * 0.55
    c = c * (1 - rusty) + np.array((126, 78, 48), np.float32) * rusty
    ci, cd = m.cells(7, 0.1)
    c = seam(c, cd, 3.0, 0.55)
    weed = np.clip(m.blur(12) * 5, 0, 1) * np.clip(1 - np.minimum(d, cd * 0.7) / 9, 0, 1)
    o["walk_rust"] = seam(c, d, 3.5, 0.5) * (1 - weed[..., None]) + np.array((86, 104, 54), np.float32) * weed[..., None]
    # 숲의 도시: 풀이 자라는 틈을 둔 흰 판
    i, d = bricks(512, 256)
    turf = paint(0.5 + mid * 0.8 + m.blur(1.6) * 1.2, (70, 100, 46), (122, 156, 78))
    slab = paint(0.6 + (m.tone(i) - 0.5) * 0.3 + wide * 0.2 + fine * 0.5, (196, 198, 190), (226, 226, 218))
    k = np.clip((d - 9 - m.blur(5) * 7) / 2.5, 0, 1)[..., None]
    o["walk_garden"] = turf * (1 - k) + slab * k
    # 산마을: 부채꼴로 간 작은 돌
    rr, cell = 128, 21
    best = np.full((N, N), 1e9)
    ids, dist = np.zeros((N, N), int), np.zeros((N, N))
    for j in range(-1, 2 * N // rr + 3):      # 아래쪽 부채가 위쪽 부채를 덮어요
        off = (j % 2) * rr
        cx = np.round((XX - off) / (2 * rr)) * 2 * rr + off
        cy = j * rr // 2 + rr // 2
        r = np.hypot(XX - cx, YY - cy)
        on = (r < rr) & (YY <= cy)
        ring = (r // cell).astype(int)
        n = np.maximum(4, (np.pi * (ring + 0.5)).astype(int))
        ang = np.arctan2(cy - YY, XX - cx) / np.pi * n
        dd = np.minimum(np.minimum(r % cell, cell - r % cell), np.minimum(ang % 1, 1 - ang % 1) * np.pi * r / n)
        pick = on & (best > 1e8)
        ids[pick] = (ring * 53 + np.floor(ang).astype(int) * 7 + (cx // rr).astype(int) % (N // rr) * 211 + j % (2 * N // rr) * 977)[pick]
        dist[pick] = dd[pick]
        best[pick] = 0
    c = paint(0.5 + (m.tone(np.abs(ids)) - 0.5) * 0.8 + wide * 0.2 + fine * 0.6, (108, 104, 98), (170, 162, 150))
    o["walk_alpine"] = seam(c, dist, 3.4, 0.45) * dirty
    # 온천: 검은 자갈밭에 놓은 디딤돌
    i, d = m.cells(96, 0.4)
    c = seam(paint(m.tone(i) * 0.9 + fine, (64, 64, 66), (120, 118, 114)), d, 2.2, 0.5)
    i, d = m.cells(9, 0.3)
    k = np.clip((d - 30) / 3, 0, 1)[..., None]
    o["walk_spa"] = c * (1 - k) * (1 - 0.35 * np.exp(-((d - 27) / 4.0) ** 2))[..., None] + paint(0.5 + (m.tone(i) - 0.5) * 0.5 + mid * 0.5 + fine, (140, 138, 132), (182, 178, 168)) * k
    # 길가 식당: 크림과 옥색 바둑무늬
    i = (XX // 128 + YY // 128) % 2
    d = np.minimum(np.minimum(XX % 128, 127 - XX % 128), np.minimum(YY % 128, 127 - YY % 128))
    c = np.where(i[..., None] == 0, np.array((206, 198, 182), np.float32), np.array((164, 186, 180), np.float32)) * (0.95 + wide * 0.2 + mid * 0.2 + fine * 0.3)[..., None]
    o["walk_diner"] = seam(c, d, 2.0, 0.72) * dirty
    # 차이나타운: 붉은 육각 타일
    i, d = m.cells(32, 1.0)
    c = paint(0.5 + (m.tone(i) - 0.5) * 0.6 + wide * 0.3 + fine * 0.6, (140, 60, 48), (182, 92, 70))
    c = np.where((m.tone(i + 3) > 0.88)[..., None], np.array((206, 170, 110), np.float32), c)
    o["walk_china"] = seam(c, d, 3.0, 0.55) * dirty
    # 나무 판자 집 동네: 잔디를 두른 밝은 시멘트 판
    i, d = bricks(256, 128, 0)
    c = paint(0.55 + (m.tone(i) - 0.5) * 0.3 + wide * 0.3 + fine * 0.8, (186, 182, 170), (218, 214, 202))
    k = np.clip((d - 4 - m.blur(7) * 9) / 2.5, 0, 1)[..., None]
    o["walk_clap"] = turf * (1 - k) + c * k
    # 목장과 숲 마을: 자갈길
    i, d = m.cells(120, 0.2)
    c = seam(paint(m.tone(i) * 0.8 + wide * 0.6 + 0.1, (132, 120, 100), (196, 184, 160)), d, 2.0, 0.66)
    k = np.clip(m.blur(26) * 6 - 0.9, 0, 1)[..., None] * 0.9
    o["walk_farm"] = c * (1 - k) + turf * k

    # ---- 차도
    # 돌을 깐 길: 재즈(네모 돌), 운하(붉은 벽돌), 산마을(둥근 돌), 온천
    i, d = bricks(64, 32)
    jit = m.blur(8) * 5
    o["road_jazz"] = seam(paint(0.5 + (m.tone(i) - 0.5) * 0.9 + wide * 0.4 + fine * 0.7, (84, 86, 94), (142, 138, 134)), d + jit, 4.2, 0.45) * dirty
    i, d = herring(32)
    o["road_canal"] = seam(paint(0.5 + (m.tone(i) - 0.5) * 0.9 + wide * 0.4 + fine * 0.7, (104, 58, 48), (152, 88, 70)), d, 2.4, 0.5) * dirty
    i, d = m.cells(44, 0.55)
    o["road_alpine"] = seam(paint(0.5 + (m.tone(i) - 0.5) * 0.9 + wide * 0.3 + fine * 0.6, (90, 88, 86), (150, 146, 138)), d, 6.0, 0.4) * dirty
    i, d = bricks(128, 64)
    o["road_spa"] = seam(paint(0.5 + (m.tone(i) - 0.5) * 0.7 + wide * 0.3 + mid * 0.3 + fine * 0.7, (84, 84, 86), (124, 122, 118)), d + jit, 3.6, 0.5) * dirty
    # 한옥: 넓은 화강암 판을 깐 길
    i, d = bricks(256, 128)
    o["road_hanok"] = seam(paint(0.5 + (m.tone(i) - 0.5) * 0.5 + wide * 0.3 + fine * 1.0, (142, 140, 132), (180, 176, 166)), d + jit * 0.6, 3.6, 0.6) * dirty
    # 흙길: 다져진 흙에 돌멩이와 바큇자국
    stones = np.clip(m.blur(2.2) * 6 - 1.7, 0, 1)[..., None]
    soil = paint(0.5 + wide * 0.7 + mid * 0.6 + fine * 0.9, (150, 112, 74), (194, 154, 108))
    o["road_western"] = soil * (1 - stones * 0.5) + np.array((212, 188, 152), np.float32) * stones * 0.5
    o["road_farm"] = paint(0.5 + wide * 0.6 + mid * 0.6 + m.blur(1.6) * 1.4, (128, 112, 88), (180, 164, 134))
    # 쇠의 도시: 여기저기 덧댄 낡은 아스팔트, 깨진 틈의 흙과 기름
    c = paint(0.5 + wide * 0.7 + mid * 0.4 + fine * 1.7, (76, 76, 76), (118, 114, 108))
    for x0, y0, w0, h0, k in [(60, 90, 300, 160, 0.76), (520, 380, 190, 330, 0.84), (300, 700, 360, 120, 0.7), (800, 80, 150, 220, 1.14), (740, 800, 220, 170, 0.8), (100, 480, 170, 150, 1.12)]:
        c[y0:y0 + h0, x0:x0 + w0] *= k
        c[y0:y0 + 4, x0:x0 + w0] *= 0.7
        c[y0:y0 + h0, x0:x0 + 4] *= 0.7
    ci, cd = m.cells(13, 0.1)
    near = np.clip(m.blur(50) * 6, 0, 1)
    c = c * (1 - 0.55 * near * np.clip(1 - cd / 4.5, 0, 1))[..., None]
    hole = np.clip(m.blur(18) * 9 - 3.1, 0, 1)[..., None]
    o["road_rust"] = c * (1 - hole) + paint(0.5 + mid + fine, (92, 76, 58), (128, 108, 84)) * hole
    # 꿈나라: 장밋빛 포장
    i, d = herring(64)
    o["road_magic"] = seam(paint(0.5 + (m.tone(i) - 0.5) * 0.5 + wide * 0.3 + fine * 0.7, (178, 122, 122), (212, 158, 152)), d, 2.4, 0.76) * dirty
    return o


def lay(tex):
    """무늬를 마름모로 눕혀요 (finish.py의 lay_ground와 같은 크기: 1024x512)"""
    w, h, s = 1024, 512, 2
    py, px = np.mgrid[0:h * s, 0:w * s].astype(np.float32)
    sx, sy = (px + 0.5) / s - w / 2, (py + 0.5) / s
    tx, ty = ((sx / 64 + sy / 32) / 2 * T).astype(int) % N, ((sy / 32 - sx / 64) / 2 * T).astype(int) % N
    im = np.full((h, w, 4), 255, np.uint8)
    im[..., :3] = np.clip(tex[ty, tx].reshape(h, s, w, s, 3).mean((1, 3)), 0, 255)
    return im, w // 2, 0, 2


def patch(raw, out):
    """다시 구운 것만 제자리에 갈아 끼워요. 예전 그림보다 크지 않아야 해요"""
    with Pool(6) as pool:
        things = {k: v for one in pool.map(thing, sorted(glob.glob(raw + "/*.png")), 1) for k, v in one.items()}
    book = json.load(open(out + "/street.json"))
    sheet = np.array(Image.open(out + "/street.png").convert("RGBA"))
    who = {k.rsplit("/", 1)[0] for k in things}
    for name in [k for k in book if k.rsplit("/", 1)[0] in who]:
        x, y, w, h = book[name][:4]
        sheet[y:y + h, x:x + w] = 0
        if name not in things:
            del book[name]
    for name, (im, ax, ay, k) in things.items():
        h, w = im.shape[:2]
        x, y, w0, h0 = book[name][:4]
        assert w <= w0 and h <= h0, (name, (w, h), (w0, h0))
        sheet[y:y + h, x:x + w] = im
        book[name] = [x, y, w, h, round(float(ax), 2), round(float(ay), 2), k]
    Image.fromarray(sheet).save(out + "/street.png", compress_level=6)
    json.dump(book, open(out + "/street.json", "w"), separators=(",", ":"))
    print("갈아 끼운 것", len(things))


if __name__ == "__main__":
    raw, out = sys.argv[1:3]
    if "patch" in sys.argv:
        patch(raw, out)
        sys.exit()
    things, solid = {}, set()
    with Pool(6) as pool:
        floor = pool.apply_async(grounds)
        for one in pool.map(thing, sorted(glob.glob(raw + "/*.png")), 2):
            things.update(one)
        for name, tex in floor.get().items():
            things[name] = lay(tex)
            solid.add(name)
    WIDE, GAP, UNIT = 4096, 4, 4
    top = np.zeros(WIDE // UNIT, np.int64)
    spots = {}
    for name in sorted(things, key=lambda k: (-things[k][0].shape[0], -things[k][0].shape[1], k)):
        h, w = (-(-(n + GAP * 2) // UNIT) for n in things[name][0].shape[:2])
        high = np.lib.stride_tricks.sliding_window_view(top, w).max(axis=1)
        x = int(high.argmin())
        spots[name] = (x * UNIT + GAP, int(high[x]) * UNIT + GAP)
        top[x:x + w] = high[x] + h
    sheet = np.zeros((-(-int(top.max()) * UNIT // 64) * 64, WIDE, 4), np.uint8)
    assert sheet.shape[0] <= 16384, "길거리 그림이 너무 커요"
    book = {}
    for name, (px, py) in spots.items():
        im, ax, ay, k = things[name]
        h, w = im.shape[:2]
        if name in solid:
            sheet[py - GAP:py + h + GAP, px - GAP:px + w + GAP] = np.pad(im, ((GAP, GAP), (GAP, GAP), (0, 0)), "edge")
        else:
            sheet[py:py + h, px:px + w] = im
        book[name] = [px, py, w, h, round(float(ax), 2), round(float(ay), 2), k]
    Image.fromarray(sheet).save(out + "/street.png", compress_level=6)
    json.dump(book, open(out + "/street.json", "w"), separators=(",", ":"))
    print(len(book), "조각", sheet.shape[1], sheet.shape[0], round(os.path.getsize(out + "/street.png") / 1e6, 1), "MB")
