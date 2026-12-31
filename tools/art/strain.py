"""지하 연구소의 좀비 그림(bake_people.gd의 zdoc, zhaz …)만 assets/art/animals.png의 맨 밑에 덧붙여요. 짐승까지 다시 굽지 않아도 돼요.
  godot --path . -s res://tools/art/bake_people.gd -- <폴더> zdoc,zhaz,zspit,zscream,zhunt,zheavy,zpat,zsubj
  python tools/art/strain.py <폴더> assets/art
전에 덧붙인 것이 있으면 그 자리부터 다시 채워요 (animals.json의 "@strain" = 처음 덧붙이기 전의 높이)."""
import glob, json, sys
from multiprocessing import Pool
import numpy as np
from PIL import Image
from animals import ghoul

WIDE, GAP, UNIT = 8192, 3, 2

if __name__ == "__main__":
    raw, out = sys.argv[1:3]
    Image.MAX_IMAGE_PIXELS = None
    with Pool(6) as pool:
        got = pool.map(ghoul, sorted(glob.glob(raw + "/*-z.png")), 1)
    book = json.load(open(out + "/animals.json"))
    old = np.asarray(Image.open(out + "/animals.png").convert("RGBA"))
    foot = book["@"].get("@strain", [0, old.shape[0]])[1]
    old = old[:foot]
    pieces = [(who, anim, d, i, k, one) for who, anim, _, _, f in got for (d, i, k), one in f.items()]
    pieces.sort(key=lambda p: (-p[5][0].shape[0], -p[5][0].shape[1]))
    top = np.zeros(WIDE // UNIT, np.int64)
    same, spots = {}, []
    for p in pieces:
        im = p[5][0]
        key = (im.shape, im.tobytes())
        if key not in same:
            h, w = (-(-(n + GAP * 2) // UNIT) for n in im.shape[:2])
            high = np.lib.stride_tricks.sliding_window_view(top, w).max(axis=1)
            x = int(high.argmin())
            same[key] = (x * UNIT + GAP, int(high[x]) * UNIT + GAP + foot)
            top[x:x + w] = high[x] + h
        spots.append(same[key])
    more = -(-int(top.max()) * UNIT // 64) * 64
    assert foot + more <= 16384, "그림이 너무 커요: %d" % (foot + more)
    sheet = np.zeros((foot + more, WIDE, 4), np.uint8)
    sheet[:foot] = old
    count = {(who, anim): n for who, anim, _, n, _ in got}
    for who, anim, dirs, n, _ in got:
        book.setdefault(who, {})[anim] = [[] for _ in range(dirs * n)]
    for (who, anim, d, i, k, one), (px, py) in zip(pieces, spots):
        h, w = one[0].shape[:2]
        sheet[py:py + h, px:px + w] = one[0]
        book[who][anim][d * count[who, anim] + i].append([int(k), px, py, w, h, round(float(one[1]), 2), round(float(one[2]), 2), one[3]])
    for who in {g[0] for g in got}:
        for f in book[who].values():
            for one in f:
                one.sort()
    book["@"]["@strain"] = [0, foot, 0, 0, 0, 0, 1]
    Image.fromarray(sheet).save(out + "/animals.png", compress_level=6)
    json.dump(book, open(out + "/animals.json", "w"), separators=(",", ":"))
    print(len(pieces), "조각", foot, "->", foot + more)
