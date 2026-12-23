"""구운 그림을 도트로 줄이는 함수들. finish.py가 여러 개를 한꺼번에 돌리려고 따로 두었어요."""
import glob, os, pickle, sys
from multiprocessing import Pool
import numpy as np
from PIL import Image
from scipy import ndimage as nd
from scipy.cluster.vq import kmeans2, vq

SS, CW, CH, FX, FY = 4, 96, 112, 48, 90
rng = np.random.default_rng(7)


# ------------------------------------------------------------ 구운 그림 줄이기
def load(path):
    """그림의 투명도에는 재질 번호가 들어 있어요: (번호 + 1) / 16"""
    a = np.asarray(Image.open(path).convert("RGBA"))
    return a[..., :3].astype(np.float32), np.round(a[..., 3] / 255 * 16).astype(np.int8) - 1


def shrink(rgb, mat, need=0.5):
    """4x4 픽셀을 하나로. 가장 넓은 재질의 색만 섞어서 재질끼리 번지지 않게 해요."""
    h, w = mat.shape[0] // SS, mat.shape[1] // SS
    m = mat.reshape(h, SS, w, SS).transpose(0, 2, 1, 3).reshape(h, w, -1)
    c = rgb.reshape(h, SS, w, SS, 3).transpose(0, 2, 1, 3, 4).reshape(h, w, SS * SS, 3)
    best, most, out = np.full((h, w), -1, np.int8), np.zeros((h, w)), np.zeros((h, w, 3), np.float32)
    for k in np.unique(mat):
        if k < 0:
            continue
        on = m == k
        n = on.sum(-1)
        # 무기처럼 가는 것은 조금 더 잘 남게 하고, 바닥 그림자는 맨 나중이에요
        score = n * (1.35 if k in (7, 8) else (0.3 if k == 14 else 1.0))
        win = score > most
        best[win], most[win] = k, score[win]
        out[win] = ((c * on[..., None]).sum(2) / np.maximum(n, 1)[..., None])[win]
    best[(m >= 0).mean(-1) <= need] = -1
    return out, best


def crisp(rgb, solid, edge):
    """살짝 또렷하게 하고, 가장자리 픽셀을 어둡게 해서 땅과 구분되게 해요"""
    f = solid.astype(np.float32)
    blur = nd.gaussian_filter(rgb * f[..., None], (0.9, 0.9, 0)) / np.maximum(nd.gaussian_filter(f, 0.9), 1e-3)[..., None]
    rgb = np.clip(rgb + (rgb - blur) * 0.55, 0, 255)
    inner = nd.binary_erosion(solid, np.array([[0, 1, 0], [1, 1, 1], [0, 1, 0]]))
    rgb[solid & ~inner] *= edge
    return rgb


def palette(pix, n):
    if len(pix) < n * 4:
        return pix.astype(np.float64)
    return kmeans2(pix[rng.choice(len(pix), min(12000, len(pix)), False)].astype(np.float64), n, iter=14, seed=3, minit="++")[0]


def cut(rgb, on, pal, foot):
    ys, xs = np.nonzero(on)
    y0, y1, x0, x1 = ys.min(), ys.max() + 1, xs.min(), xs.max() + 1
    im = np.zeros((y1 - y0, x1 - x0, 4), np.uint8)
    m = on[y0:y1, x0:x1]
    im[m, :3] = np.clip(pal[vq(rgb[y0:y1, x0:x1][m].astype(np.float64), pal)[0]], 0, 255)
    im[m, 3] = 255
    return im, foot[0] - x0, foot[1] - y0


# ------------------------------------------------------------ 사람: 재질마다 따로 오려서 게임에서 옷 색을 곱해요
# 이름: "@누구/동작/방향/장/재질". 0 겉옷, 1 살, 2 바지, 3 신발, 4 머리, 5 가방, 9 제 색 그대로(무기, 피), 10 모자
GAIN = {0: 1.28, 1: 1.2, 2: 1.28, 3: 1.4, 4: 1.45, 5: 1.3, 10: 1.25}


def person(raw, who):
    frames, pix = [], {}
    for path in sorted(glob.glob(f"{raw}/{who}-*.png")):
        _, anim, n = os.path.basename(path)[:-4].split("-")
        over = who.startswith("w_")
        rgb, mat = shrink(*load(path), 0.3 if over else 0.5)
        rgb = crisp(rgb, np.isin(mat, (7, 8)) if over else mat >= 0, 0.8 if over else 0.6)
        lay = np.where(np.isin(mat, (7, 8)), 9, mat)
        if over or who == "hat":
            lay = np.where(lay == (9 if over else 10), lay, -1)      # 무기와 모자는 그것만 덧그려요
        for k, g in GAIN.items():
            rgb[lay == k] = np.clip(rgb[lay == k] * g, 0, 255)
        own = lay == 9
        rgb[own] = np.clip(rgb[own] * 1.2 + 4, 0, 255)
        frames.append((anim, int(n), rgb, lay))
        for k in np.unique(lay):
            if k >= 0:
                pix.setdefault(int(k), []).append(rgb[lay == k])
    if who == "humanp":
        pix = {5: pix[5]}          # 가방만 덧그려요. 몸은 human과 같아요
    out = {}
    pals = {k: palette(np.concatenate(v), 14 if k == 9 else 9) for k, v in pix.items()}
    name = "pack" if who == "humanp" else who
    for anim, n, rgb, lay in frames:
        for d in range(8):
            for i in range(n):
                box = np.s_[d * CH:(d + 1) * CH, i * CW:(i + 1) * CW]
                for k, pal in pals.items():
                    on = lay[box] == k
                    if on.any():
                        out[f"@{name}/{anim}/{d}/{i}/{k}"] = cut(rgb[box], on, pal, (FX, FY))
    return out


# ------------------------------------------------------------ 가구, 시설, 탈것: "이름/방향", 칠은 "이름/방향p", 그림자는 "이름/방향s"
def prop(path):
    name, n, cw, ch, fx, fy = os.path.basename(path)[:-4].split("-")
    n, cw, ch, foot = int(n), int(cw), int(ch), (int(fx), int(fy))
    rgb, mat = shrink(*load(path))
    solid = (mat >= 0) & (mat != 14)
    rgb = np.clip(crisp(rgb, solid, 0.66), 0, 255)
    grey = rgb.mean(-1, keepdims=True)
    own, coat, dark = solid & (mat != 6), mat == 6, mat == 14
    # 바랜 색으로, 조금 더 어둡게: 막 산 가구처럼 보이지 않게 해요
    rgb = np.where(own[..., None], np.clip((grey + (rgb - grey) * 0.8) * 0.94, 0, 255), np.clip(grey * 0.96, 0, 255))
    out = {}
    pal = palette(rgb[own], 26) if own.any() else None
    pal2 = palette(rgb[coat], 10) if coat.any() else None
    for i in range(n):
        box = np.s_[i // 8 * ch:(i // 8 + 1) * ch, i % 8 * cw:(i % 8 + 1) * cw]
        if own[box].any():
            out[f"{name}/{i}"] = cut(rgb[box], own[box], pal, foot)
        if coat[box].any():
            out[f"{name}/{i}p"] = cut(rgb[box], coat[box], pal2, foot)
        if dark[box].any() and name not in ("v_helicopter", "v_plane"):
            # 그림자는 물건 밑까지 채워요
            im, ax, ay = cut(rgb[box] * 0, dark[box], np.zeros((1, 3)), foot)
            im[..., 3] = (im[..., 3] > 0) * 88
            out[f"{name}/{i}s"] = (im, ax, ay)
    return out


def kept(cache, sources, make, *args):
    """구운 그림도 이 파일도 그대로면 지난번 결과를 써요"""
    if os.path.exists(cache) and os.path.getmtime(cache) > max(map(os.path.getmtime, [*sources, __file__])):
        return pickle.load(open(cache, "rb"))
    out = make(*args)
    pickle.dump(out, open(cache, "wb"))
    return out


if __name__ == "__main__":
    raw, props, to = sys.argv[1:4]
    who = sorted({os.path.basename(p).split("-")[0] for p in glob.glob(raw + "/*.png")})
    done = {}
    with Pool(4) as pool:
        jobs = [pool.apply_async(kept, (f"{raw}/{w}.pickle", glob.glob(f"{raw}/{w}-*.png"), person, raw, w)) for w in who]
        jobs += [pool.apply_async(kept, (p[:-3] + "pickle", [p], prop, p)) for p in sorted(glob.glob(props + "/*.png"))]
        for j in jobs:
            done.update(j.get())
    pickle.dump(done, open(to, "wb"))
