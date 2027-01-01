"""새 재질로 다시 구운 물건을 모든 장(assets/art/*.png)의 제자리에 갈아 끼워요. 자리와 이름은 그대로라서 게임 코드는 안 바뀌어요.
  godot --path . -s res://tools/art/bake_props.gd -- <폴더> <부분>      모양이 그대로인 물건을 굽고 (부분마다 폴더를 따로 써도 돼요)
  python tools/art/regrit.py assets/art <폴더> [폴더 ...]               이름이 같은 그림을 찾아 바꿔요
몇 번을 돌려도 결과가 같아요. 장에 없는 이름은 건너뛰고 알려 줘요."""
import glob, json, os, sys
from multiprocessing import Pool
from multiprocessing.pool import ThreadPool
import numpy as np
from PIL import Image
import shrink
Image.MAX_IMAGE_PIXELS = None


def spots(out):
    """이름 -> (장, [x, y, w, h, ax, ay, 배율])"""
    book = {}
    for f in sorted(glob.glob(out + "/*.json")):
        page = os.path.basename(f)[:-5]
        if not os.path.exists(f"{out}/{page}.png"):
            continue
        d = json.load(open(f, encoding="utf8"))
        for part in (d, d.get("@", {})) if isinstance(d, dict) else ():
            for k, v in part.items():
                if isinstance(v, list) and len(v) == 7 and not isinstance(v[0], (list, dict)):
                    book.setdefault(k, []).append((page, v))
    return book


def one(job):
    path, want = job                       # want = {이름: [(장, 자리)]}
    name, n, cw, ch, fx, fy = os.path.basename(path)[:-4].split("-")
    name = next(iter(want)).split("/")[0]
    n, cw, ch, fx, fy = int(n), int(cw), int(ch), int(fx), int(fy)
    rgb, mat = shrink.load(path)
    out = []
    for r in sorted({s[1][6] for v in want.values() for s in v}):
        kinds = {"": 0, "p": 6, "g": 7}
        flat = np.where((mat >= 0) & (mat != 6) & (mat != 14), 0, mat)
        if any(k.endswith("g") and k[:-1] in want for k in want):
            pass                           # 빛 조각은 본체 위에 한 번 더 얹는 것이라 본체에도 남아요
        lay = shrink.layers(rgb, flat, [0, 6], r)
        shrink.polish(lay, 1.0 if name.startswith(("v_in_", "v_jamb_")) else 0.84)
        done = shrink.stacked(lay)
        glow = shrink.layers(rgb, mat, [7], r)
        W, H = round(cw * r), round(ch * r)
        for i in range(n):
            for end, k in kinds.items():
                got = glow.get(7) if k == 7 else done.get(k)
                for page, (x, y, w, h, ax, ay, q) in want.get(f"{name}/{i}{end}", []):
                    if q != r:
                        continue
                    piece = np.zeros((h, w, 4), np.uint8)
                    if got is not None:
                        col, a = got
                        if k == 6:
                            col = np.repeat(col.mean(-1, keepdims=True), 3, 2)
                        x0, y0 = round(fx * r - ax), round(fy * r - ay)
                        cx, cy = i % 8 * W, i // 8 * H
                        xa, ya = max(x0, 0), max(y0, 0)
                        xb, yb = min(x0 + w, W), min(y0 + h, H)
                        c = np.clip(col[cy + ya:cy + yb, cx + xa:cx + xb] * 1.06, 0, 255)
                        al = np.round(a[cy + ya:cy + yb, cx + xa:cx + xb] * 255)
                        piece[ya - y0:yb - y0, xa - x0:xb - x0] = np.dstack([c, al]).astype(np.uint8)
                    out.append((f"{name}/{i}{end}", page, x, y, piece))
    return out


if __name__ == "__main__":
    out, raws = sys.argv[1], sys.argv[2:]
    book = spots(out)
    by, jobs, lost = {}, [], []
    for name in book:
        by.setdefault(name.split("/")[0], []).append(name)
    for path in sorted(p for r in raws for p in glob.glob(r + "/*.png")):
        name = os.path.basename(path).split("-")[0]
        if name.startswith("m_R") and name not in by:        # 놀이기구 조각은 장에 적힌 이름이 조금 달라요 (ride.py)
            name = name[2:] if name[2:] in by else name[2:].removesuffix("_0")
        want = {k: book[k] for k in by.get(name, []) if not k.endswith("s")}
        if want:
            jobs.append((path, want))
        else:
            lost.append(name)
    jobs.sort(key=lambda j: -os.path.getsize(j[0]))
    pages = sorted({p for _, want in jobs for v in want.values() for p, _ in v})
    count = kept = 0
    with ThreadPool(6) as hands, Pool(4, maxtasksperchild=8) as pool:
        # 큰 장을 읽고 쓰는 동안 다른 일을 같이 해요
        sheets = dict(zip(pages, hands.map(lambda p: np.array(Image.open(f"{out}/{p}.png").convert("RGBA")), pages)))
        for got in pool.imap_unordered(one, jobs, 1):
            for name, page, x, y, piece in got:
                was = sheets[page][y:y + piece.shape[0], x:x + piece.shape[1]]
                # 이음매 때문에 일부러 비워 둔 곳은 비운 채로 두고, 자리가 어긋난 그림은 안 바꿔요
                a = np.minimum(piece[..., 3], np.where(was[..., 3] > 0, 255, 0))
                hit = (a > 0).sum() / max((was[..., 3] > 0).sum(), 1)
                if hit < 0.25 and name[-1] != "g":
                    kept += 1
                    continue
                piece[..., 3] = a
                piece[a == 0] = 0
                was[:] = piece
                count += 1

        def save(page):
            Image.fromarray(sheets[page]).save(f"{out}/{page}.png.tmp", "PNG", compress_level=2)
            os.replace(f"{out}/{page}.png.tmp", f"{out}/{page}.png")
        hands.map(save, pages)
    print(count, "장을 바꿈,", kept, "장은 자리가 달라 그대로,", sorted(sheets), "| 장에 없는 이름:", len(lost), lost[:40])
