"""bake_animals.gd가 구운 짐승을 줄여서 한 장(assets/art/animals.png)에 모아요. 말을 탄 사람(bake_people.gd의 horse 동작)도 여기에 넣어요.
  python animals.py <구운 그림 폴더> <assets/art 폴더>
animals.json: 누구 -> 동작 -> [방향 * 장수 + 장] -> [재질, x, y, 너비, 높이, 기준점 x, 기준점 y, 배율]들
"@"에는 사람들이 남긴 것들이 있어요 (bake_props.gd의 trace와 writing.py)과 바위(rocks.py), 불탄 마을의 것들(ruins.py): 이름 -> atlas.json과 같은 일곱 숫자.
재질은 0 털, 1 둘째 색 털, 9 제 색 그대로예요. 사람은 people.json과 같아요."""
import glob, hashlib, json, os, pickle, sys
from multiprocessing import Pool
import numpy as np
from PIL import Image
from shrink import CH, CW, FX, FY, GAIN, R, cut, layers, load, polish, prop, stacked


def frames(path, dirs, n, cw, ch, foot, own, R=R):
    """그림 하나를 방향과 장마다, 재질마다 오려요"""
    rgb, mat = load(path)
    mat = np.where(np.isin(mat, own), 9, mat)
    mat = np.where(mat == 11, -1, mat)
    lay = layers(rgb, mat, sorted(GAIN), R)
    polish(lay, 0.8)
    big = os.path.basename(path).split("-")[0] in ("tiger", "lion", "lioness", "bear", "zebra", "giraffe", "elephant")
    fine = 5 if len(own) == 3 or big else 1      # 좀비는 장수가 많아서 색을 조금 거칠게 해요 (파일이 훨씬 작아져요)
    out, w, h = {}, round(cw * R), round(ch * R)
    for k, (col, a) in stacked(lay).items():
        for d in range(dirs):
            for i in range(n):
                box = np.s_[d * h:(d + 1) * h, i * w:(i + 1) * w]
                one = cut(np.round(col[box] * GAIN[k] / fine) * fine, a[box], foot, R)
                if one:
                    out[d, i, k] = one
    return out


def beast(path):
    who, anim, dirs, n, cw, ch, fx, fy = os.path.basename(path)[:-4].split("-")
    return who, anim, int(dirs), int(n), frames(path, int(dirs), int(n), int(cw), int(ch), (int(fx), int(fy)), range(2, 9), 1.25 if int(cw) > 190 else R)


def ghoul(path):
    """좀비 (bake_people.gd). 옷과 살은 게임에서 색을 곱하니까 재질마다 따로 둬요"""
    who, anim, dirs, n, cw, ch, fx, fy, _ = os.path.basename(path)[:-4].split("-")
    return who, anim, 8, int(n), frames(path, 8, int(n), int(cw), int(ch), (int(fx), int(fy)), (6, 7, 8), 1.2 if int(cw) > 150 else R)


def trough(path):
    """먹이통 (bake_props.gd의 site K,Kf). 그림자는 게임에서 따로 그려요"""
    name, _, cw, ch, fx, fy = os.path.basename(path)[:-4].split("-")
    return "trough", "full" if name == "s_Kf" else "empty", 1, 1, frames(path, 1, 1, int(cw), int(ch), (int(fx), int(fy)), range(0, 11))


def rider(path):
    who, anim, n = os.path.basename(path)[:-4].split("-")
    f = frames(path, 8, int(n), CW, CH, (FX, FY), (6, 7, 8))
    keep = {"humanp": [5], "hat": [10]}.get(who)
    return ("pack" if who == "humanp" else who), anim, 8, int(n), {k: v for k, v in f.items() if keep is None or k[2] in keep}


def drawn(a):
    """rocks.py와 ruins.py의 그림 하나. 그 파일도 무엇을 그릴지도 그대로면 지난번 것을 써요 (굽는 데 오래 걸려요)"""
    mod, one, folder = a
    code = open(os.path.join(os.path.dirname(os.path.abspath(__file__)), mod + ".py"), encoding="utf8").read()
    spot = f"{folder}/{mod}_{hashlib.md5((code.split('def jobs')[0] + repr([getattr(v, '__name__', v) for v in one])).encode()).hexdigest()}.pickle"
    if os.path.exists(spot):
        return pickle.load(open(spot, "rb"))
    done = __import__(mod).job(one)
    pickle.dump(done, open(spot, "wb"))
    return done


if __name__ == "__main__":
    raw, out = sys.argv[1:3]
    all_of = glob.glob(raw + "/*.png")
    with Pool(6) as pool:
        got = pool.map(beast, sorted(p for p in all_of if os.path.basename(p).count("-") == 7)) + \
            pool.map(ghoul, sorted(p for p in all_of if p.endswith("-z.png"))) + \
            pool.map(rider, sorted(p for p in all_of if p.endswith("-horse-4.png"))) + \
            pool.map(trough, sorted(p for p in all_of if os.path.basename(p).startswith("s_K")))
        things = {}
        for one in pool.map(prop, sorted(p for p in all_of if os.path.basename(p)[:2] in ("j_", "w_", "f_"))):
            things.update(one)
    import facades, metro, rocks, ruins, writing
    things.update({k: (im, 0, 0, 2) for k, im in facades.signs(facades.MORE_SIGNS).items()})
    things.update(writing.all_of())
    things.update(metro.all_of())
    with Pool(8) as pool:
        for one in pool.map(drawn, [("rocks", j, raw) for j in rocks.jobs()] + [("ruins", j, raw) for j in ruins.jobs()], 1):
            things.update(one)
    pieces = [(who, anim, d, i, k, one) for who, anim, _, _, f in got for (d, i, k), one in f.items()]
    pieces += [("@", name, 0, 0, 0, one) for name, one in things.items()]
    pieces.sort(key=lambda p: -p[5][0].shape[0])
    WIDE, GAP = 8192, 3
    x = y = tall = 0
    spots, same = [], {}
    for p in pieces:
        im = p[5][0]
        h, w = im.shape[:2]
        key = (h, w, im.tobytes())
        if key not in same:
            if x + w + GAP * 2 > WIDE:
                x, y, tall = 0, y + tall, 0
            same[key] = (x + GAP, y + GAP, im)
            x, tall = x + w + GAP * 2, max(tall, h + GAP * 2)
        spots.append(same[key])
    sheet = np.zeros((-(-(y + tall) // 64) * 64, WIDE, 4), np.uint8)
    book = {"@": {}}
    for who, anim, dirs, n, _ in got:
        book.setdefault(who, {})[anim] = [[] for _ in range(dirs * n)]
    count = {(who, anim): n for who, anim, _, n, _ in got}
    for (who, anim, d, i, k, one), (px, py, im) in zip(pieces, spots):
        h, w = im.shape[:2]
        sheet[py:py + h, px:px + w] = im
        if who == "@":
            book["@"][anim] = [px, py, w, h, round(float(one[1]), 2), round(float(one[2]), 2), one[3]]
            continue
        book[who][anim][d * count[who, anim] + i].append([int(k), px, py, w, h, round(float(one[1]), 2), round(float(one[2]), 2), one[3]])
    for who, anims in book.items():
        for f in anims.values() if who != "@" else []:
            for one in f:
                one.sort()
    Image.fromarray(sheet).save(out + "/animals.png", optimize="--small" in sys.argv, compress_level=9 if "--small" in sys.argv else 6)
    json.dump(book, open(out + "/animals.json", "w"), separators=(",", ":"))
    print(len(pieces), "조각", sheet.shape[1], sheet.shape[0], round(os.path.getsize(out + "/animals.png") / 1e6, 1), "MB")
