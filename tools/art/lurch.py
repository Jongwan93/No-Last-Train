"""좀비의 걸음(shamble, reach) 그림만 새로 구운 것으로 바꿔 끼워요. 짐승과 다른 좀비 그림은 다시 굽지 않고 그대로 옮겨요.
  godot --path . -s res://tools/art/bake_people.gd -- <폴더>/whole <좀비들> shamble,reach
  godot --path . -s res://tools/art/bake_people.gd -- <폴더>/half <좀비들> shamble,reach half
  python tools/art/lurch.py <폴더> assets/art
animals.png(온전한 방향)와 turns.png(사이 방향)를 빈틈없이 다시 모아요. 여러 번 돌려도 돼요.
turns.png에서는 folk.json이 대신하는 옛 사람 그림을 버리고, 밑에 붙은 머리 모양(mane.json)은 통째로 옮겨요."""
import glob, json, os, sys
from multiprocessing import Pool
import numpy as np
from PIL import Image
from animals import ghoul

WIDE, GAP, UNIT = 8192, 3, 2


def pack(things):
    """{이름: 그림} → ({이름: (x, y)}, 높이). 낮은 곳부터 채워요"""
    top, same, spots = np.zeros(WIDE // UNIT, np.int64), {}, {}
    for name in sorted(things, key=lambda k: (-things[k].shape[0], -things[k].shape[1], str(k))):
        im = things[name]
        key = (im.shape, im.tobytes())
        if key not in same:
            h, w = (-(-(n + GAP * 2) // UNIT) for n in im.shape[:2])
            high = np.lib.stride_tricks.sliding_window_view(top, w).max(axis=1)
            x = int(high.argmin())
            same[key] = (x * UNIT + GAP, int(high[x]) * UNIT + GAP)
            top[x:x + w] = high[x] + h
        spots[name] = same[key]
    return spots, -(-int(top.max()) * UNIT // 64) * 64


def swap(book, sheet, got):
    """새 걸음을 끼우고, 모두 오려서 다시 모아요. book의 자리도 고쳐요"""
    new = {}
    for who, anim, dirs, n, f in got:
        book[who][anim] = [[] for _ in range(dirs * n)]
        for (d, i, k), one in sorted(f.items()):
            h, w = one[0].shape[:2]
            spot = d * n + i
            new[who, anim, spot, len(book[who][anim][spot])] = one[0]
            book[who][anim][spot].append([int(k), 0, 0, w, h, round(float(one[1]), 2), round(float(one[2]), 2), one[3]])
    things, at = {}, {}
    for who, anims in book.items():
        for anim, v in anims.items():
            for name, e, o in [((who, anim), v, 0)] if who == "@" else [((who, anim, s, j), e, 1) for s, f in enumerate(v) for j, e in enumerate(f)]:
                x, y, w, h = e[o:o + 4]
                things[name] = new[name] if name in new else sheet[y:y + h, x:x + w]
                at[name] = (e, o)
    spots, tall = pack(things)
    out = np.zeros((tall, WIDE, 4), np.uint8)
    for name, (x, y) in spots.items():
        im = things[name]
        out[y:y + im.shape[0], x:x + im.shape[1]] = im
        e, o = at[name]
        e[o:o + 2] = [x, y]
    return out


if __name__ == "__main__":
    raw, to = sys.argv[1:3]
    Image.MAX_IMAGE_PIXELS = None
    read = lambda f: json.load(open(f"{to}/{f}.json", encoding="utf8"))
    look = lambda f: np.asarray(Image.open(f"{to}/{f}.png").convert("RGBA"))
    with Pool(8) as pool:
        whole, half = (pool.map(ghoul, sorted(glob.glob(f"{raw}/{k}/*-z.png")), 1) for k in ("whole", "half"))

    book, old = read("animals"), look("animals")
    book["@"].pop("@strain", None)
    sheet = swap(book, old, whole)
    assert sheet.shape[0] <= 16384, "그림이 너무 커요: %d" % sheet.shape[0]
    Image.fromarray(sheet).save(to + "/animals.png", compress_level=6)
    json.dump(book, open(to + "/animals.json", "w"), separators=(",", ":"))
    print("animals", old.shape[0], "->", sheet.shape[0])

    book, old, folk, mane = read("turns"), look("turns"), read("folk"), read("mane")
    for who in list(book):
        for anim in list(book[who]):
            if (anim[:-1] in folk["@whole"].get(who, {})) if anim.endswith("+") else who in folk["@half"]:
                del book[who][anim]
        if not book[who]:
            del book[who]
    sheet = swap(book, old, half)
    foot, was = sheet.shape[0], mane["@foot"]
    assert foot + old.shape[0] - was <= 16384, "그림이 너무 커요"
    for k in ("@whole", "@half"):
        for anims in mane[k].values():
            for f in anims.values():
                for one in f:
                    for e in one:
                        e[2] += foot - was
    mane["@foot"] = foot
    sheet = np.vstack([sheet, old[was:]])
    Image.fromarray(sheet).save(to + "/turns.png", compress_level=6)
    json.dump(book, open(to + "/turns.json", "w"), separators=(",", ":"))
    json.dump(mane, open(to + "/mane.json", "w"), separators=(",", ":"))
    print("turns", old.shape[0], "->", sheet.shape[0], "머리 모양", was, "->", foot)
