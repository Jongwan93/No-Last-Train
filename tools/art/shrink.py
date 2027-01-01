"""크게 구운 그림을 게임 크기로 부드럽게 줄이는 함수들. finish.py가 여러 개를 한꺼번에 돌리려고 따로 두었어요.
게임의 1픽셀을 그림의 R픽셀로 저장해서, 큰 화면에서도 또렷해요."""
import glob, inspect, os, pickle, re, sys
from multiprocessing import Pool
import numpy as np
from PIL import Image
from scipy import ndimage as nd

SS, CW, CH, FX, FY = 4, 96, 112, 48, 90
R = 1.5


def load(path):
    """그림의 투명도에는 재질 번호가 들어 있어요: (번호 + 1) / 16"""
    a = np.asarray(Image.open(path).convert("RGBA"))
    return a[..., :3].astype(np.float32), np.round(a[..., 3] / 255 * 16).astype(np.int8) - 1


def small(a, w, h):
    return np.asarray(Image.fromarray(a.astype(np.float32), "F").resize((w, h), Image.BOX))


def layers(rgb, mat, order, r):
    """재질마다 (색, 덮은 넓이 0~1)로 줄여요. 재질끼리 색이 번지지 않아요."""
    w, h = round(mat.shape[1] / SS * r), round(mat.shape[0] / SS * r)
    out = {}
    for k in order:
        on = (mat == k).astype(np.float32)
        if not on.any():
            continue
        cov = small(on, w, h)
        col = np.dstack([small(rgb[..., c] * on, w, h) for c in range(3)]) / np.maximum(cov, 1e-4)[..., None]
        out[k] = [col, cov]
    return out


def polish(lay, edge):
    """살짝 또렷하게 하고, 바깥 테두리만 아주 조금 어둡게 해서 땅과 구분되게 해요"""
    if not lay:
        return
    full = np.clip(sum(c for _, c in lay.values()), 0, 1)
    rgb = sum(col * c[..., None] for col, c in lay.values()) / np.maximum(full, 1e-4)[..., None]
    f = np.maximum(nd.gaussian_filter(full, 1.1), 1e-3)[..., None]
    soft = nd.gaussian_filter(rgb * full[..., None], (1.1, 1.1, 0)) / f
    inner = np.clip(nd.uniform_filter(nd.minimum_filter(full, 3), 3), 0, 1)
    k = edge + (1 - edge) * inner
    for v in lay.values():
        v[0] = np.clip((v[0] + (rgb - soft) * 0.45) * k[..., None], 0, 255)


def stacked(lay):
    """차례로 덧그렸을 때 이음매가 비치지 않게 하는 투명도: 덮은 넓이 / (1 - 나중에 그릴 것들의 넓이)"""
    later, out = 0.0, {}
    for k in reversed(list(lay)):
        col, cov = lay[k]
        out[k] = (col, np.clip(cov / np.maximum(1 - later, 1e-3), 0, 1))
        later = later + cov
    return out


def cut(rgb, a, foot, r):
    a8 = np.round(a * 255).astype(np.uint8)
    ys, xs = np.nonzero(a8 > 5)
    if len(ys) == 0:
        return None
    y0, y1, x0, x1 = ys.min(), ys.max() + 1, xs.min(), xs.max() + 1
    im = np.dstack([np.clip(rgb[y0:y1, x0:x1], 0, 255).astype(np.uint8), a8[y0:y1, x0:x1]])
    im[im[..., 3] == 0] = 0      # 안 보이는 점의 색은 버려요 (파일이 작아져요. 가장자리는 게임이 불러올 때 채워요)
    return im, foot[0] * r - x0, foot[1] * r - y0, r


# ------------------------------------------------------------ 사람: 재질마다 따로 오려서 게임에서 옷 색을 곱해요
# 이름: "@누구/동작/방향/장/재질". 0 겉옷, 1 살, 2 바지, 3 신발, 4 머리, 5 가방, 9 제 색 그대로(무기, 피), 10 모자
GAIN = {0: 1.34, 1: 1.24, 2: 1.34, 3: 1.4, 4: 1.45, 5: 1.35, 9: 1.2, 10: 1.3}


def person(raw, who, r=R):
    out = {}
    name = "pack" if who == "humanp" else who
    cw, ch = round(CW * r), round(CH * r)
    for path in sorted(glob.glob(f"{raw}/{who}-*.png")):
        _, anim, n = os.path.basename(path)[:-4].split("-")
        n = int(n)
        rgb, mat = load(path)
        mat = np.where(np.isin(mat, (6, 7, 8, 10) if who == "w_riot" else (6, 7, 8)), 9, mat)
        # 무기, 모자, 가방은 그것만 덧그려요
        keep = [9] if who.startswith("w_") else ([10] if who.startswith("hat") else ([5] if who == "humanp" else ([4] if who.startswith("h_") or who == "beardl" else sorted(GAIN))))
        lay = layers(rgb, mat, keep, r)
        polish(lay, 0.8)
        for k, (col, a) in stacked(lay).items():
            if anim.startswith("legs") and k not in (2, 3):
                continue      # 겨눈 채 걷는 다리는 바지와 신발만 써요
            col = col * GAIN[k]
            for d in range(8):
                for i in range(n):
                    box = np.s_[d * ch:(d + 1) * ch, i * cw:(i + 1) * cw]
                    one = cut(col[box], a[box], (FX, FY), r)
                    if one:
                        out[f"@{name}/{anim}/{d}/{i}/{k}"] = one
    return out


# ------------------------------------------------------------ 가구, 시설, 탈것: "이름/방향", 칠은 "이름/방향p", 그림자는 "이름/방향s"
# 놀이동산의 아주 큰 놀이기구들 (park_props.gd). 한 장에 다 들어가게 사람과 같은 촘촘함으로 저장해요
VILLAGE = "oldkeep rosedome coverbridge greatoak sawmill lookout silverlode beachedship trilith menhir tikibar brickclock stavechurch whitechurch watermill smelter whitedome smiletower milkbottle cowstatue eagle lumberjack steamtrain waterstop chapelruin limekiln flourmill bigloaf springhouse bigapple observatory airballoon glasshouse turbine".split()
GIANT = {"parkgate", "megacoaster", "gianteye", "volcano", "flume", "goldhill", "geodome", "mansion", "Rgianteye_a", "Rgianteye_b", "Rgianteye_r", "Rmegacoaster_a", "Rmegacoaster_b", "Rflume_a"}


def prop(path):
    name, n, cw, ch, fx, fy = os.path.basename(path)[:-4].split("-")
    n, cw, ch, foot = int(n), int(cw), int(ch), (int(fx), int(fy))
    r = 2 if name[0] not in "vw" else (1.5 if cw <= 140 else (1.25 if cw <= 240 else 1))      # 큰 차는 조금 작게
    if name in ("v_hauler", "v_bigtrailer"):
        r = 1.25
    if name[0] == "m" and max(cw, ch) >= 800 and name[2:].rsplit("_", 1)[0] in GIANT:
        r = 1.5
    if re.match("m_(%s)_" % "|".join(VILLAGE), name) and max(cw, ch) >= 500:
        r = 1.5
    if re.match("m_(mk|clk|coach|express|loco|freightbox|tankcar|hopper|truss|bigboard|signalbox|railtank|bigbuddha|organ|watchpost|pylonsign|escalator|bellhouse|goldtriad)", name):
        r = 1.5       # 기차
    if re.match(r"m_(liner|cargojet|jetwreck|lifter|ct[hc]\d_)", name):
        r = 1.25      # 여객기와 도시마다의 열차는 종류와 방향이 많아서 조금 작게
    if re.match("m_(boxs|boxb|cruise|carferry|destroyer|mercyship|subm|carrier|stscrane|rtg|portalcrane)", name):
        r = 1.5 if "stack" in name else 1.0      # 큰 배와 크레인
    rgb, mat = load(path)
    dark = small((mat == 14).astype(np.float32), round(mat.shape[1] / SS), round(mat.shape[0] / SS))
    mat = np.where((mat >= 0) & (mat != 6) & (mat != 14), 0, mat)
    lay = layers(rgb, mat, [0, 6], r)
    polish(lay, 1.0 if name.startswith(("v_in_", "v_jamb_")) else 0.82)      # 차체 위에 덮는 조각은 테두리가 보이면 안 돼요
    out, W, H = {}, round(cw * r), round(ch * r)
    done = stacked(lay)
    for i in range(n):
        for k, (col, a) in done.items():
            if k == 6:
                col = np.repeat(col.mean(-1, keepdims=True), 3, 2)
            box = np.s_[i // 8 * H:(i // 8 + 1) * H, i % 8 * W:(i % 8 + 1) * W]
            one = cut(np.round(col[box] * 1.06 / 5) * 5 if name[0] == "w" else col[box] * 1.06, a[box], foot, r)
            if one:
                out[f"{name}/{i}" + ("p" if k == 6 else "")] = one
        if name not in ("v_helicopter", "v_plane"):
            # 그림자는 부드럽게 번지고, 작게 저장해요
            box = np.s_[i // 8 * ch:(i // 8 + 1) * ch, i % 8 * cw:(i % 8 + 1) * cw]
            soft = nd.gaussian_filter(dark[box], 1.3) * 0.42
            q = 0.5 if cw > 140 else 1
            if q < 1:
                soft = small(soft, cw // 2, ch // 2)
            one = cut(np.zeros((*soft.shape, 3)), soft, foot, q)
            if one:
                out[f"{name}/{i}s"] = one
    return out


def kept(cache, sources, make, *args):
    """구운 그림도, 줄이는 방법도 그대로면 지난번 결과를 써요"""
    how = "".join(inspect.getsource(f) for f in (load, small, layers, polish, stacked, cut, make)) + str((SS, R, GAIN))
    if os.path.exists(cache) and os.path.getmtime(cache) > max(map(os.path.getmtime, sources)):
        old = pickle.load(open(cache, "rb"))
        if type(old) is tuple and old[0] == how:
            return old[1]
    out = make(*args)
    pickle.dump((how, out), open(cache, "wb"))
    return out


if __name__ == "__main__":
    raw, props, to = sys.argv[1:4]
    who = sorted({os.path.basename(p).split("-")[0] for p in glob.glob(raw + "/*.png")})
    done = {}
    with Pool(6) as pool:
        jobs = [pool.apply_async(kept, (f"{raw}/{w}.pickle", glob.glob(f"{raw}/{w}-*.png"), person, raw, w)) for w in who]
        jobs += [pool.apply_async(kept, (p[:-3] + "pickle", [p], prop, p)) for p in sorted(glob.glob(props + "/*.png"))]
        for j in jobs:
            done.update(j.get())
    pickle.dump(done, open(to, "wb"))
