"""불 켜진 창문의 자리를 찾아 assets/art/lit.json에 적어요.
같은 벽의 불 꺼진 그림(0)과 켜진 그림(3)을 견줘 달라진 곳이 창문이에요. 아틀라스를 새로 만들면 다시 돌려요.
값: 벽 이름 -> [[왼쪽, 위, 오른쪽, 아래], ...] (칸 그림에 대한 비율)
"""
import json
import pathlib

import numpy as np
from PIL import Image

ART = pathlib.Path(__file__).resolve().parents[2] / "assets" / "art"
atlas = json.loads((ART / "atlas.json").read_text(encoding="utf-8"))
sheet = np.asarray(Image.open(ART / "atlas.png").convert("RGB")).astype(int)
civil = {k: v for k, v in json.loads((ART / "civil.json").read_text(encoding="utf-8")).items() if k.startswith("fac_")}
more = np.asarray(Image.open(ART / "civil.png").convert("RGB")).astype(int) if civil else None      # 세탁소와 이발소


def crop(key):
    x, y, w, h = (int(v) for v in (civil[key] if key in civil else atlas[key])[:4])
    return (more if key in civil else sheet)[y:y + h, x:x + w]


def runs(line):
    """참이 이어진 구간들"""
    out, start = [], None
    for i, on in enumerate(list(line) + [False]):
        if on and start is None:
            start = i
        elif not on and start is not None:
            out.append((start, i))
            start = None
    return out


out = {}
for key in sorted({**atlas, **civil}):
    if not (key.startswith("fac_") and key.endswith("_3_0")):
        continue
    dark = key[:-len("3_0")] + "0_0"
    if dark not in atlas and dark not in civil:
        continue
    a, b = crop(key), crop(dark)
    if a.shape != b.shape:
        continue
    diff = np.abs(a - b).sum(axis=2) > 40
    h, w = diff.shape
    rects = []
    for y0, y1 in runs(diff.mean(axis=1) > 0.1):
        if y1 - y0 < 5:
            continue
        for x0, x1 in runs(diff[y0:y1].mean(axis=0) > 0.25):
            if x1 - x0 >= 5 and (y1 - y0) / h >= 0.09 and (x1 - x0) * (y1 - y0) >= 0.02 * w * h:      # 벽돌 무늬 조각은 빼요
                rects.append([round(x0 / w, 3), round(y0 / h, 3), round(x1 / w, 3), round(y1 / h, 3)])
    if rects:
        out[key[4:-4]] = rects
(ART / "lit.json").write_text(json.dumps(out, separators=(",", ":")) + "\n", encoding="utf-8")
print(len(out), "벽,", sum(map(len, out.values())), "창")
