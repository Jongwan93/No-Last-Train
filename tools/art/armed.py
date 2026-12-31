"""새 근접 무기와 거기 덧붙인 것(못, 철조망, 사슬…), 차에 덧댄 철판과 쇠창살을 한 장(assets/art/armed.png)에 모아요.
  godot --path . -s res://tools/art/bake_people.gd -- <폴더>/whole melee
  godot --path . -s res://tools/art/bake_people.gd -- <폴더>/half melee bidle,bwalk,brun,gidle,gwalk,grun,aiml,swing,lunge,trip,knock,rise,riseb half
  godot --path . -s res://tools/art/bake_props.gd -- <폴더2> armor
  python tools/art/armed.py <폴더> <폴더2> assets/art      (<폴더2>에 예전 armed.png와 armed.json이 있으면 차에 덧댄 것은 거기서 옮겨 담아요)
armed.json: "@whole"과 "@half" = 누구 -> 동작 -> [방향 * 장수 + 장] -> [재질, 일곱 숫자]들 (turns.json과 같아요).
나머지는 이름 -> 일곱 숫자. 게임에서는 무늬 자리의 x에 26을 더해서 구분해요 (iso_view.gd의 BOTH 셰이더)"""
import glob, json, os, sys
from multiprocessing import Pool
import numpy as np
from PIL import Image
from shrink import person, prop


def folk(a):
    return a[0], person(a[1], a[2])


if __name__ == "__main__":
    hand, cars, out = sys.argv[1:4]
    Image.MAX_IMAGE_PIXELS = None
    things = {}      # 이름이나 (whole/half, 누구, 동작, 방향, 장, 재질) -> 조각
    with Pool(8) as pool:
        jobs = [(k, f"{hand}/{k}", w) for k in ("whole", "half") for w in sorted({os.path.basename(p).split("-")[0] for p in glob.glob(f"{hand}/{k}/*.png")})]
        for k, got in pool.imap_unordered(folk, jobs, 1):
            for key, one in got.items():
                who, anim, d, i, m = key[1:].split("/")
                things[k, who, anim, int(d), int(i), int(m)] = one
        if os.path.exists(cars + "/armed.json"):
            was, book = np.asarray(Image.open(cars + "/armed.png").convert("RGBA")), json.load(open(cars + "/armed.json"))
            for k, v in book.items():
                if k[0] != "@":
                    x, y, w, h = v[:4]
                    things[k,] = (was[y:y + h, x:x + w].copy(), v[4], v[5], v[6])
        for got in pool.imap_unordered(prop, sorted(glob.glob(cars + "/v_arm_*.png")), 1):
            things.update({(k,): v for k, v in got.items()})
    WIDE, GAP, UNIT = 8192, 3, 2
    top = np.zeros(WIDE // UNIT, np.int64)
    spots, same = {}, {}
    for name in sorted(things, key=lambda k: (-things[k][0].shape[0], -things[k][0].shape[1], str(k))):
        im = things[name][0]
        key = (im.shape, im.tobytes())
        if key not in same:
            h, w = (-(-(n + GAP * 2) // UNIT) for n in im.shape[:2])
            high = np.lib.stride_tricks.sliding_window_view(top, w).max(axis=1)
            x = int(high.argmin())
            same[key] = (x * UNIT + GAP, int(high[x]) * UNIT + GAP)
            top[x:x + w] = high[x] + h
        spots[name] = same[key]
    sheet = np.zeros((-(-int(top.max()) * UNIT // 64) * 64, WIDE, 4), np.uint8)
    assert sheet.shape[0] <= 16384, "그림이 너무 커요: %d" % sheet.shape[0]
    count = {}
    for n in things:
        if len(n) > 1:
            count[n[:3]] = max(count.get(n[:3], 0), n[4] + 1)
    book = {"@whole": {}, "@half": {}}
    for (k, who, anim), n in count.items():
        book["@" + k].setdefault(who, {})[anim] = [[] for _ in range(8 * n)]
    for name, (px, py) in spots.items():
        im, ax, ay, r = things[name]
        h, w = im.shape[:2]
        sheet[py:py + h, px:px + w] = im
        seven = [px, py, w, h, round(float(ax), 2), round(float(ay), 2), r]
        if len(name) == 1:
            book[name[0]] = seven
        else:
            k, who, anim, d, i, m = name
            book["@" + k][who][anim][d * count[k, who, anim] + i].append([m] + seven)
    Image.fromarray(sheet).save(out + "/armed.png", compress_level=6)
    json.dump(book, open(out + "/armed.json", "w"), separators=(",", ":"))
    print(len(things), "조각", len(same), "가지", sheet.shape[1], sheet.shape[0], round(os.path.getsize(out + "/armed.png") / 1e6, 1), "MB")
