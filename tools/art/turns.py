"""돌아설 때 부드럽게 보이도록, 8방향의 사이 방향 그림을 한 장(assets/art/turns.png)에 모아요.
  godot --path . -s res://tools/art/bake_people.gd -- <폴더> "" "" half
  godot --path . -s res://tools/art/bake_animals.gd -- <폴더> "" "" half
  godot --path . -s res://tools/art/bake_people.gd -- <폴더>/whole <사람과 무기> trip,knock,rise,riseb
  godot --path . -s res://tools/art/bake_people.gd -- <폴더>/whole human legs0,legs1,legs2,legs3
  godot --path . -s res://tools/art/bake_people.gd -- <폴더> zdoc,zhaz,zspit,zscream,zhunt,zheavy,zpat,zsubj "" half   (지하 연구소의 놈들만 더할 때)
  python turns.py <폴더> <assets/art 폴더>          (끝에 add를 붙이면 있던 turns.png의 아래에 이어 붙여요. 새 동작을 더할 때)
whole에 든 것은 atlas.png에 없는 동작의 온전한 8방향이에요. 동작 이름 뒤에 +를 붙여 적어요.
turns.json: 누구 -> 동작 -> [방향 * 장수 + 장] -> people.json과 같은 [재질, 일곱 숫자]들. 게임은 두 그림을 번갈아 써서 16방향이 돼요 (art.gd).
앉기, 눕기, 쓰러지기, 매달리기, 시신, 작은 새와 쥐까지 모두 여기에 있어야 해요. 8방향만 있는 그림을 남기지 않아요 (tests/base.gd의 round)"""
import glob, json, os, sys
from multiprocessing import Pool
import numpy as np
from PIL import Image
from shrink import person
from animals import beast, ghoul


def folk(a):
    raw, who = a
    return person(raw, who)


if __name__ == "__main__":
    raw, out = sys.argv[1:3]
    names = [os.path.basename(p) for p in sorted(glob.glob(raw + "/*.png"))]
    pieces = []
    with Pool(8) as pool:
        for who, anim, _, n, f in pool.map(beast, [f"{raw}/{p}" for p in names if p.count("-") == 7], 1) + pool.map(ghoul, [f"{raw}/{p}" for p in names if p.endswith("-z.png")], 1):
            pieces += [(who, anim, d, i, k, n, one) for (d, i, k), one in f.items()]
        for got in pool.map(folk, [(raw, w) for w in sorted({p.split("-")[0] for p in names if p.count("-") == 2})], 1):
            for key, one in got.items():
                who, anim, d, i, k = key[1:].split("/")
                pieces.append((who, anim, int(d), int(i), int(k), 0, one))
        for got in pool.map(folk, [(raw + "/whole", w) for w in sorted({os.path.basename(p).split("-")[0] for p in glob.glob(raw + "/whole/*.png")})], 1):
            for key, one in got.items():
                who, anim, d, i, k = key[1:].split("/")
                pieces.append((who, anim + "+", int(d), int(i), int(k), 0, one))
    pieces.sort(key=lambda p: -p[6][0].shape[0])
    WIDE, GAP = 8192, 3
    add = len(sys.argv) > 3 and sys.argv[3] == "add"
    Image.MAX_IMAGE_PIXELS = None
    was = np.array(Image.open(out + "/turns.png").convert("RGBA")) if add else None
    x = tall = 0
    y = was.shape[0] if add else 0
    spots, same = [], {}
    for p in pieces:
        im = p[6][0]
        h, w = im.shape[:2]
        key = (h, w, im.tobytes())
        if key not in same:
            if x + w + GAP * 2 > WIDE:
                x, y, tall = 0, y + tall, 0
            same[key] = (x + GAP, y + GAP, im)
            x, tall = x + w + GAP * 2, max(tall, h + GAP * 2)
        spots.append(same[key])
    sheet = np.zeros((-(-(y + tall) // 64) * 64, WIDE, 4), np.uint8)
    if add:
        sheet[:was.shape[0]] = was
    count, book = {}, {}
    for who, anim, d, i, *_ in pieces:
        count[who, anim] = max(count.get((who, anim), 0), i + 1)
    for (who, anim), n in count.items():
        book.setdefault(who, {})[anim] = [[] for _ in range(8 * n)]
    for (who, anim, d, i, k, _, one), (px, py, im) in zip(pieces, spots):
        h, w = im.shape[:2]
        sheet[py:py + h, px:px + w] = im
        book[who][anim][d * count[who, anim] + i].append([k, px, py, w, h, round(float(one[1]), 2), round(float(one[2]), 2), one[3]])
    for anims in book.values():
        for f in anims.values():
            for one in f:
                one.sort()
    if add:
        old = json.load(open(out + "/turns.json"))
        for who, anims in book.items():
            old.setdefault(who, {}).update(anims)
        book = old
    Image.fromarray(sheet).save(out + "/turns.png", compress_level=6)
    json.dump(book, open(out + "/turns.json", "w"), separators=(",", ":"))
    print(len(pieces), "조각", sheet.shape[1], sheet.shape[0], round(os.path.getsize(out + "/turns.png") / 1e6, 1), "MB")
