"""평평하게 그린 그림들을 낡게 해요: 바깥벽, 울타리, 문, 지붕, 길바닥, 마루. 그리고 사람과 짐승은 옷과 살의 결이 또렷해지게 해요.
  python tools/art/weather.py assets/art
한 번 낡은 그림은 weathered.json에 적어 두고 다시 안 건드려요. 새로 더한 그림만 낡게 하니까, 그림을 더한 뒤에 몇 번이고 돌려도 돼요."""
import json, os, re, sys, zlib
from multiprocessing import Pool
import numpy as np
from PIL import Image
from scipy import ndimage as nd
Image.MAX_IMAGE_PIXELS = None
T = 128


def blur(r, n, s, t=None):
    """이어 붙여도 끊기지 않는 잡음 (0~1로 고르게 펴요)"""
    k = nd.gaussian_filter(r.random((n, n)).astype(np.float32), (s, t or s), mode="wrap")
    lo, hi = np.percentile(k[::4, ::4], (1, 99))
    return np.clip((k - lo) / (hi - lo), 0, 1)


def lines(r, n, count, length, width=0.7, fork=0.02):
    im = np.zeros((n, n), np.float32)
    for _ in range(count):
        p, a = r.random(2) * n, r.random() * 6.283
        for _ in range(int(length * (0.5 + r.random()))):
            a += r.normal(0, 0.20); p = p + (np.cos(a), np.sin(a)); im[int(p[1]) % n, int(p[0]) % n] = 1
            if r.random() < fork:
                a += r.choice([-1, 1]) * 0.9
    return np.clip(nd.gaussian_filter(im, width, mode="wrap") * 2.3 * width / 0.7, 0, 1)


def over(c, col, a):
    return c * (1 - a[..., None]) + np.array(col, np.float32) * a[..., None]


def laid(im, job):
    """마름모로 눕힌 땅 무늬. 펼친 자리에서 때를 만든 다음 같은 식으로 눕혀서 이음매가 안 보여요"""
    h, w = im.shape[:2]; n = w // 128 * T; s = 2
    py, px = np.mgrid[0:h * s, 0:w * s].astype(np.float32)
    sx, sy = (px + 0.5) / s - w / 2, (py + 0.5) / s
    tx, ty = ((sx / 64 + sy / 32) / 2 * T).astype(int) % n, ((sy / 32 - sx / 64) / 2 * T).astype(int) % n
    mul, add, cover = job(n)                             # 곱할 밝기, 덮을 색, 덮는 정도
    lay = lambda m: m[ty, tx].reshape(h, s, w, s, -1).mean((1, 3))
    a = lay(cover)
    return im[..., :3] * lay(mul) * (1 - a) + lay(add * cover[..., None] if cover.ndim == 2 else add * cover)


def ground(name):
    seed = zlib.crc32(name.encode()) % 9999
    def job(n):
        r = np.random.default_rng(seed)
        big, mid, small = blur(r, n, 70), blur(r, n, 20), blur(r, n, 5)
        grit = r.random((n, n)).astype(np.float32); grit = nd.gaussian_filter(grit, 0.7, mode="wrap"); grit = (grit - grit.mean()) / grit.std()
        one = np.ones((n, n, 3), np.float32); add = np.zeros_like(one); cover = np.zeros((n, n), np.float32)
        if name == "asphalt" or name.startswith("road"):
            k = (0.78 + 0.26 * big + 0.16 * (mid - 0.5)) * (1 + 0.10 * grit)
            k *= 1 - 0.62 * lines(r, n, 9, 520, 0.75, 0.03) ; k *= 1 - 0.34 * lines(r, n, 5, 420, 2.4, 0.01)      # 금과 메운 자국
            k *= 1 - 0.24 * np.clip(mid * 3.4 - 2.3, 0, 1)                                                       # 기름때
            stones = np.clip(grit - 2.1, 0, 1); add += np.array((168, 162, 150)); cover = np.maximum(cover, stones * 0.5)
            silt = np.clip(blur(r, n, 34) * 2.6 - 1.55, 0, 1) * (0.4 + 0.6 * small); add = add * (1 - silt[..., None]) + np.array((112, 100, 80)) * silt[..., None]; cover = np.maximum(cover, silt * 0.40)
            one = one * k[..., None] * np.array((1.02, 1.0, 0.975))
        elif name.startswith("walk") or name in ("floor_tile", "roof", "floor_bare", "floor_small", "floor_checker", "floor_vinyl", "floor_marble"):
            soft = 1.0 if name.startswith("walk") or name == "floor_bare" else 0.55
            k = 1 - soft * (0.24 - 0.24 * big) - soft * 0.20 * np.clip(mid * 2.6 - 1.4, 0, 1) + 0.055 * grit * soft
            if name != "roof":                           # 지붕은 넓게 이어져서 금이 있으면 같은 무늬가 줄지어 보여요
                k *= 1 - soft * 0.60 * lines(r, n, 7, 300, 0.7, 0.035)
            k *= 1 - soft * 0.26 * np.clip(blur(r, n, 5) * 5 - 4.1, 0, 1)                                         # 까만 얼룩 (껌, 기름)
            one = one * k[..., None] * (1 - soft * (1 - np.array((1.0, 0.98, 0.94))))
            if name.startswith("walk"):
                moss = np.clip(blur(r, n, 26) * 3 - 2.05, 0, 1) * small; add += np.array((74, 82, 42)); cover = moss * 0.45
        elif name == "grass":
            tuft = blur(r, n, 2.2, 0.9) * 0.5 + blur(r, n, 0.9, 2.2) * 0.5
            k = (0.40 + 0.62 * tuft + 0.34 * (mid - 0.5)) * (0.84 + 0.34 * big)
            one = one * k[..., None] * 1.22 * np.array((1.02, 0.92, 0.84))
            dry = np.clip(blur(r, n, 44) * 2.8 - 1.35, 0, 1) * (0.35 + 0.65 * tuft); add += np.array((146, 128, 74)) * (0.6 + 0.6 * tuft)[..., None]; cover = dry * 0.55
        elif name == "sand":
            one = one * (0.80 + 0.22 * big + 0.09 * grit + 0.12 * (small - 0.5))[..., None] * np.array((1.0, 0.96, 0.88))
        else:                                            # 마루와 융단: 긁히고 밟힌 자국, 먼지
            k = 0.80 + 0.22 * big - 0.22 * np.clip(mid * 2.6 - 1.5, 0, 1) + 0.03 * grit
            k *= 1 - 0.32 * lines(r, n, 16, 70, 0.6, 0.0)
            one = one * k[..., None] * np.array((1.0, 0.965, 0.90))
        return one, add, cover[..., None]
    return job


def noise2(r, h, w, cy, cx):
    g = r.random((int(h / cy) + 4, int(w / cx) + 4)).astype(np.float32)
    k = nd.zoom(g, (h / (g.shape[0] - 3), w / (g.shape[1] - 3)), order=1)[:h, :w]
    return np.clip((k - k.min()) / max(float(np.ptp(k)), 1e-3), 0, 1)


def wall(im, name, hard=1.0):
    """벽 한 칸. 옆 칸과 이어지게 양끝은 덜 건드리고, 유리는 먼지만"""
    h, w = im.shape[:2]; r = np.random.default_rng(zlib.crc32(name.encode()) % 99991); c = im[..., :3].astype(np.float32)
    v, u = np.mgrid[0:h, 0:w].astype(np.float32); v /= h; u /= w; edge = np.clip(np.minimum(u, 1 - u) * 7, 0, 1)
    g = c.mean(-1); glass = ((c[..., 2] - c[..., 0]) > 8) & (g < 125)
    run = np.clip(noise2(r, h, w, 40, 2.6) * 1.9 - 0.95, 0, 1) * edge * hard
    spot = noise2(r, h, w, 9, 9); fine = r.normal(0, 1, (h, w))
    # 창턱과 튀어나온 데(위가 밝고 아래가 어두운 자리) 밑으로 물때가 흘러요
    lip = np.clip(nd.gaussian_filter(g, (1, 2)) - np.roll(nd.gaussian_filter(g, (1, 2)), -3, 0), 0, 60) / 60; lip[-4:] = 0
    drip = np.zeros_like(g); hold = np.zeros(w, np.float32)
    for y in range(h):
        hold = np.maximum(hold * 0.955, lip[y] * 0.9); drip[y] = hold
    drip *= 0.35 + 0.65 * noise2(r, h, w, 60, 2.0)
    k = (1 - 0.30 * hard * run) * (1 - 0.42 * hard * drip) * (1 - 0.13 * hard * spot * edge) * (1 + 0.035 * fine)
    low = re.search(r"_g_", name) is not None
    if low:                                              # 땅 층은 밑이 흙탕으로 더러워요
        mud = np.clip((v - 0.80) * 4.2, 0, 1) * (0.55 + 0.45 * np.where(edge < 1, 0.5, spot)) * hard
        c = over(c, (74, 63, 48), np.where(glass, 0.3, 0.62) * mud)
    solid = ~glass
    warm = np.array((0.985, 0.965, 0.925))
    c = np.where(solid[..., None], c * k[..., None] * (1 - hard * (1 - warm)), over(c, (118, 110, 94), (0.10 + 0.22 * spot) * hard))
    soft = nd.gaussian_filter(c, (1.2, 1.2, 0)); c = c + (c - soft) * 0.35
    return c


def board(im, name):
    """나무 담: 볕에 바래 잿빛이 된 널, 갈라진 결, 밑의 흙"""
    h, w = im.shape[:2]; r = np.random.default_rng(zlib.crc32(name.encode()) % 99991); c = im[..., :3].astype(np.float32)
    v = np.mgrid[0:h, 0:w][0] / h; g = c.mean(-1, keepdims=True); white = name == "fence1"
    grain = noise2(r, h, w, 24, 1.3); plank = r.random(w // 8 + 2)[np.arange(w) // 8][None]
    c = (c * 0.45 + g * 0.55 * np.array((1.02, 0.97, 0.88))) if not white else c * np.array((0.96, 0.93, 0.85))
    c = c * (0.62 + 0.42 * grain + 0.22 * (plank - 0.5))[..., None]
    if white:                                            # 칠이 일어나 나무가 드러나요
        c = np.where((noise2(r, h, w, 6, 2.2) > 0.72)[..., None], np.array((112, 98, 80)) * (0.7 + 0.5 * grain)[..., None], c)
    return over(c, (60, 52, 38), np.clip((v - 0.72) * 2.2, 0, 1) * (0.5 + 0.5 * grain) * 0.8)


def crisp(im, k=0.55, rough=5.0):
    """사람, 짐승, 오토바이: 옷 주름과 살결을 또렷하게, 겉에 거친 결을 살짝"""
    a = im[..., 3:].astype(np.float32) / 255; c = im[..., :3].astype(np.float32)
    f = np.maximum(nd.gaussian_filter(a, (1.5, 1.5, 0)), 1e-3); soft = nd.gaussian_filter(c * a, (1.5, 1.5, 0)) / f
    r = np.random.default_rng(im.shape[0] * 31 + im.shape[1]); n = nd.gaussian_filter(r.normal(0, 1, im.shape[:2]), 0.6) * 1.9
    d = np.clip(c - soft, -40, 26); g = c.mean(-1, keepdims=True)
    return (c + d * k) * (1 + n[..., None] * rough / 100 * np.clip(g / 60, 0, 1))


GROUND = re.compile(r"^(asphalt|walk|grass|sand|roof|floor_\w+|road_\w+|walk_\w+)$")
SKIP = re.compile(r"(neon|screen|sign|blade|shop_|miss_|fly_|lamp|glow)")


def change(name, im):
    """낡은 그림. 건드리지 않을 것이면 None"""
    if SKIP.search(name) and not name.startswith("walk_neon"):
        return None
    if GROUND.match(name):
        return laid(im, ground(name)) if im.shape[1] >= 512 else None
    if name.startswith("fac_"):
        glassy = "glass" in name or "whitemodern" in name or "pczone" in name
        return wall(im, name, 0.65 if glassy else 1.0)
    if re.match(r"(in|inner)_", name) and not name.startswith("in_earth"):
        return wall(im, name, 0.45)
    if re.match(r"fence\d$", name):
        return board(im, name)
    if re.match(r"(door_|awning|aircon|escape|tiles|crown_|lift_)", name):
        return wall(im, name, 0.8)
    if name in ("shingle", "boards", "grain", "rust"):
        r = np.random.default_rng(len(name)); h, w = im.shape[:2]; n = max(h, w)
        return im[..., :3] * (0.84 + 0.20 * blur(r, n, 14)[:h, :w] + 0.07 * (r.random((h, w)) - 0.5) * 2)[..., None] * np.array((1.0, 0.975, 0.93))
    if name.startswith("m_") and not name.endswith("s") and "cherry" not in name and "palm" not in name and min(im.shape[:2]) > 12:
        return faded(im, name)
    if re.match(r"v_(motorcycle|scooter|bicycle|tank|apc|spg)", name) and not name.endswith("s"):
        return crisp(im, 0.7, 7.0)
    return None


def faded(im, name):
    """거리의 명물: 샛노란 칠은 바래고, 빗물과 먼지로 얼룩져요"""
    h, w = im.shape[:2]; r = np.random.default_rng(zlib.crc32(name.encode()) % 99991); c = im[..., :3].astype(np.float32)
    g = c.mean(-1, keepdims=True); sat = (c.max(-1, keepdims=True) - c.min(-1, keepdims=True)) / np.maximum(c.max(-1, keepdims=True), 1)
    c = g + (c - g) * (1 - 0.34 * np.clip(sat * 2 - 0.5, 0, 1))
    k = 0.80 + 0.26 * noise2(r, h, w, 22, 11) - 0.20 * np.clip(noise2(r, h, w, 30, 2.4) * 2 - 1.05, 0, 1)
    rust = np.clip(noise2(r, h, w, 7, 7) * 4 - 2.95, 0, 1) * np.clip(sat[..., 0] * 3 - 0.9, 0, 1)
    return over(c * k[..., None], np.array((94, 58, 36)) * (g / 128 * 0.6 + 0.5), rust * 0.75)


def walk(d, trail=""):
    """장의 자리표를 끝까지 뒤져서 (이름, [x, y, w, h])를 모아요. 사람은 조각마다 [재질, x, y, w, h, ...]"""
    if isinstance(d, dict):
        for k, v in d.items():
            yield from walk(v, trail + "/" + k if trail else k)
    elif isinstance(d, list) and d and not isinstance(d[0], (list, dict, str)):
        if len(d) == 7:
            yield trail, d[:4], False
        elif len(d) == 8:
            yield trail, d[1:5], True
    elif isinstance(d, list):
        for v in d:
            yield from walk(v, trail)


def page(job):
    out, name, books, done = job
    sheet = np.array(Image.open(f"{out}/{name}.png").convert("RGBA")); seen = {}; n = 0
    for b in books:
        for k, (x, y, w, h), body in walk(json.load(open(f"{out}/{b}.json", encoding="utf8"))):
            x, y, w, h = int(x), int(y), int(w), int(h); key = f"{x},{y},{w},{h}"
            if key in seen or w < 2 or h < 2 or y + h > sheet.shape[0] or x + w > sheet.shape[1]:
                continue
            im = sheet[y:y + h, x:x + w]
            if done.get(key) == zlib.crc32(im.tobytes()):
                seen[key] = done[key]; continue
            if re.match(r"v_.*/\d+s$", k) and not k.startswith(("v_door", "v_in")):      # 그림자가 자리 끝에서 뚝 잘린 것은 옅어지며 끝나게
                u = np.arange(w); v = np.arange(h)[:, None]; m = im[..., 3].astype(np.float32); far = max(8, min(w, h) // 3)
                for hit, d in ((m[:, 0].max(), u), (m[:, -1].max(), w - 1 - u), (m[0].max(), v), (m[-1].max(), h - 1 - v)):
                    if hit > 30:
                        m = m * np.clip(d / far, 0, 1)
                im[..., 3] = m.astype(np.uint8); seen[key] = zlib.crc32(im.tobytes()); n += 1; continue
            new = crisp(im) if body else change(k.lstrip("/"), im)
            if new is None:
                continue
            full = im[..., 3].min() == 255
            fresh = np.dstack([np.clip(new, 0, 255).astype(np.uint8), im[..., 3]]); fresh[fresh[..., 3] == 0] = 0
            if full:                                     # 둘레를 늘여 둔 그림은 늘인 데까지 같이
                for g in range(1, 5):
                    if min(x, y) < g or y + h + g > sheet.shape[0] or x + w + g > sheet.shape[1] or sheet[y - g, x:x + w, 3].min() < 255 or sheet[y:y + h, x - g, 3].min() < 255:
                        g -= 1; break
                if g > 0:
                    sheet[y - g:y + h + g, x - g:x + w + g] = np.pad(fresh, ((g, g), (g, g), (0, 0)), "edge")
            sheet[y:y + h, x:x + w] = fresh; seen[key] = zlib.crc32(fresh.tobytes()); n += 1
    if n:
        Image.fromarray(sheet).save(f"{out}/{name}.png.tmp", "PNG", compress_level=2); os.replace(f"{out}/{name}.png.tmp", f"{out}/{name}.png")
    return name, n, seen


if __name__ == "__main__":
    out = sys.argv[1]; note = out + "/weathered.json"
    done = json.load(open(note)) if os.path.exists(note) else {}
    all_ = {"atlas": ["atlas", "people", "folk"], "animals": ["animals"], "turns": ["turns", "mane"], "armed": ["armed"], "town": ["town"], "civil": ["civil"], "street": ["street"], "own": ["own"], "ride": ["ride"]}
    want = sys.argv[2].split(",") if len(sys.argv) > 2 else list(all_)
    jobs = [(out, p, [b for b in all_[p] if os.path.exists(f"{out}/{b}.json")], done.get(p, {})) for p in want]
    with Pool(5) as pool:
        for p, n, seen in pool.imap_unordered(page, jobs, 1):
            done[p] = seen; print(p, n, "장을 낡게 함", flush=True)
    json.dump(done, open(note, "w"), separators=(",", ":"))
