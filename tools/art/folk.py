"""산 사람들(남자, 여자, 아이, 머리 모양, 모자, 가방)과 처음부터 있던 무기를 assets/art/atlas.png의 맨 밑에 덧붙여요. 건물과 가구까지 다시 굽지 않아도 돼요.
  godot --path . -s res://tools/art/bake_people.gd -- <폴더>/whole human,woman,humanp,hat,beardl,h_crop,h_quiff,h_curl,h_shag,h_bob,h_pony,h_long,kid,kidl,w_club,...
  godot --path . -s res://tools/art/bake_people.gd -- <폴더>/half  (위와 같이) <탈것 자세를 뺀 동작들> half
  python tools/art/folk.py <폴더> assets/art
folk.json: "@whole"과 "@half" = 누구 -> 동작 -> [방향 * 장수 + 장] -> [재질, 일곱 숫자]들 (turns.json과 같아요). "@foot" = 덧붙이기 전의 높이.
다시 돌리면 그 자리부터 새로 채워요. finish.py로 atlas.png를 새로 만들었으면 folk.json을 지우고 이것도 다시 돌려요.
사람은 다른 그림보다 촘촘하게(FINE) 저장해서, 화면을 당겨도 얼굴이 또렷해요."""
import glob, json, os, pickle, sys
from multiprocessing import Pool
import numpy as np
from PIL import Image
from shrink import R, person

WIDE, GAP, UNIT, FINE = 8192, 3, 2, 1.75
BRIEF = {"ride", "scoot", "cyca", "cycb", "cycc", "cycd", "horse", "climb", "trip", "knock", "rise", "riseb", "legst"}      # 잠깐 보이거나 탈것에 가려지는 자세는 조금 성기게


def thin(one, k):
    im, ax, ay, r = one
    a = im.astype(np.float32) / 255
    a[..., :3] *= a[..., 3:]
    w, h = max(1, round(im.shape[1] * k)), max(1, round(im.shape[0] * k))
    a = np.dstack([np.asarray(Image.fromarray(a[..., c]).resize((w, h), Image.BOX)) for c in range(4)])
    a[..., :3] /= np.maximum(a[..., 3:], 1e-4)
    a[a[..., 3] <= 0] = 0
    return np.round(np.clip(a, 0, 1) * 255).astype(np.uint8), ax * w / im.shape[1], ay * h / im.shape[0], r * k


def folk(a):
    r = R if a[2].startswith("w_") else FINE
    note = f"{a[1]}/{a[2]}@{r}.pickle"      # 구운 그림이 그대로면 지난번에 줄인 것을 써요
    if os.path.exists(note) and os.path.getmtime(note) > max(map(os.path.getmtime, glob.glob(f"{a[1]}/{a[2]}-*.png"))):
        return a[0], pickle.load(open(note, "rb"))
    got = person(a[1], a[2], r)
    pickle.dump(got, open(note, "wb"))
    return a[0], got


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
    old = np.asarray(Image.open(out + "/atlas.png").convert("RGBA"))
    foot = json.load(open(out + "/folk.json"))["@foot"] if os.path.exists(out + "/folk.json") else old.shape[0]
    top = np.zeros(WIDE // UNIT, np.int64)
    spots, same = {}, {}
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
    Image.fromarray(sheet).save(out + "/atlas.png", compress_level=6)
    json.dump(book, open(out + "/folk.json", "w"), separators=(",", ":"))
    print(len(things), "조각", len(same), "가지", foot, "->", foot + more, round(os.path.getsize(out + "/atlas.png") / 1e6, 1), "MB")
