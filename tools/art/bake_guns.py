"""총과 활, 총에 다는 것을 옆에서 본 그림으로 구워서 assets/art/guns.png 한 장과 자리표 guns.json에 모아요.
  python tools/art/bake_guns.py assets/art              (전부, 1분쯤)
  python tools/art/bake_guns.py <보기.png> k2,m4        (골라서 큰 보기 한 장만)
그림은 tools/art/side 안의 파일에 총마다 하나씩 적혀 있어요. 단위는 cm예요."""
import importlib, json, os, sys
from concurrent.futures import ProcessPoolExecutor
import numpy as np
from PIL import Image
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "side"))
MODS = ["bows", "hand", "smg", "long"]
WIDE, GAP = 2048, 4


def one(job):
    """본체, 그리고 따로 떼었다 붙일 탄창과 조준경"""
    mod, name = job; g = importlib.import_module(mod).ALL[name](); im, o = g.bake(); full = np.asarray(im); out = []
    body = full
    for tag in g.tag:
        less = np.asarray(g.bake(skip=tag)[0]); m = np.abs(full.astype(int) - less).max(2) > 2
        body = np.where(m[..., None], less, body)
        ys, xs = np.nonzero(m); x0, y0, x1, y1 = xs.min(), ys.min(), xs.max() + 1, ys.max() + 1
        out.append((tag, np.where(m[..., None], full, 0)[y0:y1, x0:x1].astype(np.uint8), [o[0] + x0 / g.px, o[1] + y0 / g.px]))
    if mod == "hand" or name.startswith("bow"):      # 손으로 쥐는 자리와 탄창 바닥은 윤곽에서 재요
        solid = full[..., 3] > 127; at = lambda x, y: [o[0] + x / g.px, o[1] + y / g.px]
        if mod == "hand":
            low = np.nonzero(solid.any(1))[0].max(); xs = np.nonzero(solid[low - int(g.px * .7)])[0]; p, q = at(xs.min(), low), at(xs.max(), low)
            g.a["mag"] = [(p[0] + q[0]) / 2, p[1] - .2, (q[0] - p[0]) * .8, 0, 0, .16]; g.a["hand"] = [(p[0] + q[0]) / 2 + .8, p[1] - 6]
        else: g.a["hand"] = [g.long / 2, at(0, np.nonzero(solid[:, int((g.long / 2 - o[0]) * g.px)])[0].min())[1] + 2]
    a = {k: ([round(float(q), 3) for q in v] if isinstance(v, (list, tuple)) else v) for k, v in g.a.items()}
    return name, body.astype(np.uint8), list(o), g.px, a, out, g.long


def main():
    where = sys.argv[1]; only = sys.argv[2].split(",") if len(sys.argv) > 2 else None
    jobs = [(m, n) for m in MODS for n in importlib.import_module(m).ALL if not only or n in only]
    with ProcessPoolExecutor(6) as ex: res = list(ex.map(one, jobs))
    pics, book = [], {}
    for name, body, o, px, a, more, long in res:
        e = {"o": [round(q, 3) for q in o], "px": round(px, 4), "a": a, "long": long}; book[name] = e; pics.append((body, e, "r"))
        for tag, im, at in more: e[tag] = {"o": [round(float(q), 3) for q in at]}; pics.append((im, e[tag], "r"))
    pics.sort(key=lambda q: -q[0].shape[0]); x = y = GAP; row = 0; spots = []
    for im, e, k in pics:
        h, w = im.shape[:2]
        if x + w + GAP > WIDE: x, y, row = GAP, y + row + GAP, 0
        spots.append((im, x, y)); e[k] = [x, y, w, h]; x += w + GAP; row = max(row, h)
    high = (y + row + GAP + 3) // 4 * 4; sheet = Image.new("RGBA", (WIDE, high))
    for im, x, y in spots: sheet.paste(Image.fromarray(im), (x, y))
    if only: sheet.save(where); return
    sheet.save(where + "/guns.png", optimize=True); json.dump(book, open(where + "/guns.json", "w"), separators=(",", ":")); print(sheet.size, len(book))


if __name__ == "__main__": main()
