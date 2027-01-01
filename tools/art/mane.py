"""나중에 더한 머리 모양들과 모자들, 모두의 뒤지는 자세(kneel, rummage)를 assets/art/turns.png의 맨 밑에 덧붙여요 (atlas.png는 세로 한도에 거의 찼어요).
  godot --path . -s res://tools/art/bake_people.gd -- <폴더>/whole h_buzz,h_comma,h_part,h_bang,h_perm,h_wave,h_half,h_bun,h_braid
  godot --path . -s res://tools/art/bake_people.gd -- <폴더>/half  (위와 같이) <탈것 자세를 뺀 동작들> half
  (모자는 hathelm,hatwide,hatknit,hatpeak,hattall의 모든 동작. 뒤지는 자세는 <몸, 가방, 모자, 수염, 머리 모양 전부> kneel,rummage)
  python tools/art/mane.py <폴더> assets/art
mane.json은 folk.json과 같은 꼴이에요. "@foot" = 덧붙이기 전의 높이. 다시 돌리면 그 자리부터 새로 채워요. turns.py로 turns.png를 새로 만들었으면 mane.json을 지우고 다시 돌려요."""
import glob, json, os, sys
from multiprocessing import Pool
import numpy as np
from PIL import Image
from folk import BRIEF, FINE, GAP, UNIT, WIDE, folk, thin

if __name__ == "__main__":
    raw, out = sys.argv[1:3]
    Image.MAX_IMAGE_PIXELS = None
    things = {}
    with Pool(int(os.environ.get("JOBS", 8))) as pool:
        jobs = [(k, f"{raw}/{k}", w) for k in ("whole", "half") for w in sorted({os.path.basename(p).split("-")[0] for p in glob.glob(f"{raw}/{k}/*.png")})]
        for k, got in pool.imap_unordered(folk, jobs, 1):
            for key, one in got.items():
                who, anim, d, i, m = key[1:].split("/")
                things[k, who, anim, int(d), int(i), int(m)] = thin(one, 0.79) if anim in BRIEF and one[3] == FINE else one
    old = np.asarray(Image.open(out + "/turns.png").convert("RGBA"))
    foot = json.load(open(out + "/mane.json"))["@foot"] if os.path.exists(out + "/mane.json") else old.shape[0]
    top, spots, same = np.zeros(WIDE // UNIT, np.int64), {}, {}
    for name in sorted(things, key=lambda k: (-things[k][0].shape[0], -things[k][0].shape[1], str(k))):
        im = things[name][0]
        key = (im.shape, im.tobytes())
        if key not in same:
            h, w = (-(-(n + GAP * 2) // UNIT) for n in im.shape[:2])
            high = np.lib.stride_tricks.sliding_window_view(top, w).max(axis=1)
            x = int(high.argmin())
            same[key] = (x * UNIT + GAP, int(high[x]) * UNIT + GAP + foot)
            top[x:x + w] = high[x] + h
        spots[name] = same[key]
    more = -(-int(top.max()) * UNIT // 64) * 64
    assert foot + more <= 16384, "그림이 너무 커요: %d" % (foot + more)
    sheet = np.zeros((foot + more, WIDE, 4), np.uint8)
    sheet[:foot] = old[:foot]
    count = {}
    for n in things:
        count[n[:3]] = max(count.get(n[:3], 0), n[4] + 1)
    book = {"@foot": foot, "@whole": {}, "@half": {}}
    for (k, who, anim), n in count.items():
        book["@" + k].setdefault(who, {})[anim] = [[] for _ in range(8 * n)]
    for name in sorted(spots):
        (px, py), (im, ax, ay, r) = spots[name], things[name]
        h, w = im.shape[:2]
        sheet[py:py + h, px:px + w] = im
        k, who, anim, d, i, m = name
        book["@" + k][who][anim][d * count[k, who, anim] + i].append([m, px, py, w, h, round(float(ax), 2), round(float(ay), 2), r])
    Image.fromarray(sheet).save(out + "/turns.png", compress_level=6)
    json.dump(book, open(out + "/mane.json", "w"), separators=(",", ":"))
    print(len(things), "조각", len(same), "가지", foot, "->", foot + more)
