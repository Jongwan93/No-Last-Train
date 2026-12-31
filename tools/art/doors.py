"""구운 차 문(doors.gd)을 own.png의 아래에 이어 붙여요. 다시 돌리면 전에 붙인 것을 떼고 새로 붙여요.
  godot --path . -s res://tools/art/bake_props.gd -- <폴더> door
  python tools/art/doors.py <폴더> assets/art"""
import glob, json, math, os, pickle, sys
from multiprocessing import Pool
import numpy as np
from PIL import Image
from shrink import prop

MINE = ("v_door_", "v_in_", "v_jamb_")


def seen(name, n):
    """문이 화면 앞쪽 옆구리에 있는 방향인지. 뒤쪽이면 차체가 다 가려서 문 둘레가 필요 없어요"""
    door, i = name.split("/")
    a = int(i.rstrip("p")) / n * math.tau
    return (math.cos(a) - math.sin(a)) * (-1 if door.endswith("l") else 1) > -0.15


def one(path):
    """줄인 그림. 원본이 그대로면 전에 줄여 둔 것을 써요"""
    keep = path[:-4] + ".pkl"
    if os.path.exists(keep) and os.path.getmtime(keep) > os.path.getmtime(path):
        return pickle.load(open(keep, "rb"))
    got = {k: v for k, v in prop(path).items() if not k.endswith("s")}
    name = os.path.basename(path)
    if name.startswith("v_jamb_"):
        got = {k: v for k, v in got.items() if seen(k, int(name.split("-")[1]))}
    pickle.dump(got, open(keep, "wb"))
    return got


if __name__ == "__main__":
    raw, out = sys.argv[1:3]
    Image.MAX_IMAGE_PIXELS = None
    things = {}
    with Pool(max(2, (os.cpu_count() or 4) * 3 // 4)) as pool:
        for got in pool.imap_unordered(one, [p for m in MINE for p in glob.glob(f"{raw}/{m}*.png")], 1):
            things.update(got)
    book = {k: v for k, v in json.load(open(out + "/own.json")).items() if not k.startswith(MINE)}
    old = np.array(Image.open(out + "/own.png").convert("RGBA"))
    y0 = max(v[1] + v[3] for v in book.values()) + 4
    y0 = -(-y0 // 4) * 4
    WIDE, GAP, UNIT = 4096, 3, 2
    top = np.zeros(WIDE // UNIT, np.int64)
    same = {}
    for name in sorted(things, key=lambda k: (-things[k][0].shape[0], -things[k][0].shape[1], k)):
        im, ax, ay, r = things[name]
        key = (im.shape, im.tobytes())
        if key not in same:
            h, w = (-(-(n + GAP * 2) // UNIT) for n in im.shape[:2])
            high = np.lib.stride_tricks.sliding_window_view(top, w).max(axis=1)
            x = int(high.argmin())
            same[key] = (x * UNIT + GAP, y0 + int(high[x]) * UNIT + GAP, im)
            top[x:x + w] = high[x] + h
        px, py, _ = same[key]
        book[name] = [px, py, im.shape[1], im.shape[0], round(float(ax), 2), round(float(ay), 2), r]
    sheet = np.zeros((-(-(y0 + int(top.max()) * UNIT) // 64) * 64, WIDE, 4), np.uint8)
    assert sheet.shape[0] <= 16384, "그림이 너무 커요: %d" % sheet.shape[0]
    sheet[:min(y0, old.shape[0]), :old.shape[1]] = old[:y0]
    for px, py, im in same.values():
        sheet[py:py + im.shape[0], px:px + im.shape[1]] = im
    # 새 파일로 바꿔 끼워요 (워크트리와 하드링크로 이어져 있어도 저쪽은 안 바뀌게)
    Image.fromarray(sheet).save(out + "/own.tmp.png", compress_level=6)
    with open(out + "/own.tmp.json", "w") as f:
        json.dump(book, f, separators=(",", ":"))
    for kind in ("png", "json"):
        os.replace(f"{out}/own.tmp.{kind}", f"{out}/own.{kind}")
    print(len(things), "조각", len(same), "가지", sheet.shape[1], sheet.shape[0], round(os.path.getsize(out + "/own.png") / 1e6, 1), "MB")
