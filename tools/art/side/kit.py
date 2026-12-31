"""총을 옆에서 본 그림을 굽는 연장. 단위는 cm이고 총구가 오른쪽, 총열의 가운데가 y = 0, 아래가 +.
조각마다 윤곽과 재질을 적으면 가장자리를 둥글려 빛을 비추고, 위에 얹힌 조각의 그늘을 아래에 드리워요."""
import math
import numpy as np
from PIL import Image, ImageDraw, ImageFont
from scipy.ndimage import distance_transform_edt as edt, gaussian_filter as blur

SS = 3
# 재질: 색, 번들거림, 무늬(n 잔 얼룩, w 나뭇결, s 까슬한 수지, "" 없음)
MAT = {
    "poly": ("4a4e55", .16, "s"), "blk": ("3d4147", .2, "s"), "rub": ("2f3236", .06, "s"), "gun": ("5d656e", .55, "n"), "blue": ("4b545f", .7, "n"),
    "park": ("6d7371", .28, "n"), "sil": ("b3bac0", .85, "n"), "ste": ("8b939a", .7, "n"), "wood": ("8f5a31", .3, "w"), "dark": ("6a3f26", .32, "w"),
    "red": ("a5522c", .4, "w"), "pale": ("b98f5e", .2, "w"), "tan": ("a8936a", .14, "s"), "oli": ("6c7249", .14, "s"), "ofd": ("59623f", .2, "n"),
    "bak": ("8a4a2a", .35, "n"), "clr": ("7d8a86", .5, ""), "wht": ("c3cac8", .35, "n"), "bra": ("c39a48", .8, "n"), "cop": ("b8743a", .8, "n"),
    "lth": ("6f4a30", .15, "s"), "cord": ("d8d0ba", .1, ""), "gls": ("5f8fb4", 1.2, ""), "hot": ("e8503a", .4, ""), "arc": ("6fc3ff", .6, ""),
    "edg": ("d3d9dd", 1.0, "n"), "dir": ("8c9094", .3, "n"), "ltx": ("f2f0ea", .3, "s"), "pet": ("bcd6e2", 1.1, ""), "grn": ("3f8a5c", 1.2, ""), "ambr": ("8a5228", 1.2, ""), "yel": ("d9b23a", .45, "s"), "rdp": ("a83428", .5, "n"),
    "bl": ("3a78b4", .5, "s"), "pnk": ("e8a4b4", 1.1, ""), "cork": ("b08a5a", .1, "s"), "wal": ("6b3f24", .5, "w"), "ash": ("c79b62", .3, "w"), "bone": ("cdbf9f", .2, "s"), "hide": ("8a6444", .1, "s"), "raw": ("cf9c8c", .3, "s"),
    "vio": ("a98be8", .6, ""), "ice": ("a9dcea", .7, ""), "org": ("ff8a4a", .6, ""), "sun": ("ffd070", .6, ""), "rust": ("8a5a42", .15, "n"), "lead": ("d9dde0", .4, ""),
}
GLOW = {"arc", "vio", "ice", "org", "sun", "hot"}
LIGHT = np.array([-.34, -.72, .62]); LIGHT = LIGHT / np.linalg.norm(LIGHT)
HALF = LIGHT + np.array([0, 0, 1.0]); HALF = HALF / np.linalg.norm(HALF)


def rounded(pts):
    """(x, y) 또는 (x, y, 둥글림)의 모서리들을 매끈한 길로"""
    out, n = [], len(pts)
    for i, p in enumerate(pts):
        r = p[2] if len(p) > 2 else 0
        if r <= 0:
            out.append((p[0], p[1])); continue
        a, b, c = np.array(pts[i - 1][:2], float), np.array(p[:2], float), np.array(pts[(i + 1) % n][:2], float)
        u, v = a - b, c - b
        lu, lv = np.linalg.norm(u), np.linalg.norm(v)
        s, e = b + u / lu * min(r, lu * .5), b + v / lv * min(r, lv * .5)
        for k in range(9):
            t = k / 8
            out.append(tuple(s * (1 - t) ** 2 + 2 * b * t * (1 - t) + e * t * t))
    return out


def thick(pts, w0, w1=None):
    """길을 따라가는 띠의 윤곽. w0 → w1로 가늘어져요"""
    w1 = w0 if w1 is None else w1
    P = np.array(pts, float); d = np.gradient(P, axis=0); d /= np.linalg.norm(d, axis=1)[:, None] + 1e-9
    w = np.linspace(w0, w1, len(P))[:, None] * .5; nrm = np.stack([-d[:, 1], d[:, 0]], 1)
    return [tuple(q) for q in np.vstack([P + nrm * w, (P - nrm * w)[::-1]])]


def curve(pts, n=24):
    """점들을 부드럽게 잇는 길"""
    P = [np.array(p[:2], float) for p in pts]; P = [2 * P[0] - P[1]] + P + [2 * P[-1] - P[-2]]; out = []
    for i in range(1, len(P) - 2):
        a, b, c, d = P[i - 1:i + 3]
        for k in range(n):
            t = k / n; out.append(tuple(.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3)))
    return out + [tuple(P[-2])]


def round_(m, k):
    """줄마다 둥근 기둥으로 본 높이 (세운 병과 관의 명암)"""
    on = m.any(1); lo = np.argmax(m, 1); hi = m.shape[1] - np.argmax(m[:, ::-1], 1); half = np.maximum(hi - lo, 1) * .5; u = (np.arange(m.shape[1])[None] + .5 - (lo + half)[:, None]) / half[:, None]
    return np.where(m & on[:, None], np.sqrt(np.clip(1 - u * u, 0, 1)) * half[:, None] / k, 0)


class Gun:
    def __init__(s, long, px=None):
        s.long, s.l, s.tag, s.px = long, [], {}, px or min(15.0, max(5.2, 560 / long))
        s.a = {"tip": [long, 0], "top": [long * .4, -2.6], "under": [long * .62, 2.4], "mag": [long * .5, 12, 4], "stock": 0}

    # ---------------------------------------------------------------- 조각
    def p(s, pts, mat, b=.4, holes=(), sh=1.0, flat=0):
        s.l.append(("p", rounded(pts), mat, b, [rounded(h) for h in holes], sh, flat)); return s

    def path(s, pts, w, mat, w1=None, b=None, sm=True, sh=1.0):
        return s.p(thick(curve(pts) if sm and len(pts) > 2 else pts, w, w1), mat, b or w * .5, sh=sh)

    def box(s, x0, y0, x1, y1, mat, r=.25, b=.35, **k):
        return s.p([(x0, y0, r), (x1, y0, r), (x1, y1, r), (x0, y1, r)], mat, b, **k)

    def tube(s, x0, x1, y, r, mat, r1=None, sh=1.0):
        r1 = r if r1 is None else r1
        return s.p([(x0, y - r), (x1, y - r1), (x1, y + r1), (x0, y + r)], mat, max(r, r1), sh=sh, flat=2)

    def disc(s, x, y, r, mat, b=.3, hole=0):
        c = lambda q: [(x + math.cos(i * math.tau / 40) * q, y + math.sin(i * math.tau / 40) * q) for i in range(40)]
        return s.p(c(r), mat, b, [c(hole)] if hole else ())

    def cut(s, x0, y0, x1, y1, r=.3):
        s.l.append(("cut", rounded([(x0, y0, r), (x1, y0, r), (x1, y1, r), (x0, y1, r)]))); return s

    def cutp(s, pts):
        s.l.append(("cut", rounded(pts))); return s

    def line(s, x0, y0, x1, y1, w=.16, k=.5):
        s.l.append(("line", [(x0, y0), (x1, y1)], w, k)); return s

    def lines(s, pts, w=.16, k=.5):
        s.l.append(("line", pts, w, k)); return s

    def ser(s, x0, x1, y0, y1, n, lean=0.0, w=.16):
        for i in range(n):
            x = x0 + (x1 - x0) * i / max(1, n - 1); s.line(x + lean, y0, x, y1, w)
        return s

    def ribs(s, x0, x1, y0, y1, n, w=.18):
        for i in range(n):
            y = y0 + (y1 - y0) * i / max(1, n - 1); s.line(x0, y, x1, y, w)
        return s

    def word(s, x, y, text, size, col="ffffff"):
        """글씨. (x, y) = 가운데, size = 높이 (cm)"""
        w = size * .4 * len(text); s.l.append(("word", [(x - w, y - size * .7), (x + w, y + size * .7)], text, size, col, (x, y))); return s

    def wash(s, pts, col, k=.8):
        """칠. 밑의 명암은 그대로 두고 색만 입혀요"""
        s.l.append(("wash", rounded(pts), col, k)); return s

    def glint(s, pts, w=.5, k=.7):
        """반들거리는 줄"""
        return s.lines(pts, w, -k)

    def check(s, pts, step=.55):
        """미끄럼 막는 격자무늬"""
        s.l.append(("check", rounded(pts), step)); return s

    def pin(s, x, y, r=.28, mat="ste"):
        return s.disc(x, y, r, mat, r * .7)

    def screw(s, x, y, r=.4):
        s.disc(x, y, r, "ste", r * .4); return s.line(x - r * .6, y + r * .3, x + r * .6, y - r * .3, r * .35, .7)

    def holes(s, x0, x1, y, r, n):
        for i in range(n):
            x = x0 + (x1 - x0) * i / max(1, n - 1); s.cut(x - r, y - r, x + r, y + r, r)
        return s

    def slots(s, x0, x1, y, w, h, n):
        for i in range(n):
            x = x0 + (x1 - x0) * i / max(1, n - 1); s.cut(x - w / 2, y - h / 2, x + w / 2, y + h / 2, min(w, h) / 2)
        return s

    # ---------------------------------------------------------------- 부품
    def rail(s, x0, x1, y, mat="blk", up=True, h=.75):
        """이빨 난 받침대"""
        k = -1 if up else 1; pts, x = [(x0, y)], x0
        while x < x1 - .5:
            pts += [(x + .1, y + k * h), (x + .72, y + k * h), (x + .82, y + k * h * .45), (x + 1.2, y + k * h * .45)]; x += 1.3
        return s.p(pts + [(x1, y + k * h * .45), (x1, y)], mat, .2)

    def trig(s, x, y, w, h, mat="blk", t=.55, r=1.6, blade=True, tm="ste"):
        """방아쇠울과 방아쇠. x = 뒤쪽 끝, y = 울의 위"""
        s.p([(x, y - .3), (x + w, y - .3), (x + w, y + h, r), (x, y + h, r)], mat, .25, [[(x + t, y - .4), (x + w - t, y - .4), (x + w - t, y + h - t, r * .8), (x + t, y + h - t, r * .8)]])
        s.a.setdefault("pull", [x - 1.5, y + 1.5])
        if blade:
            m = x + w * .45; s.path([(m + .1, y - .2), (m + .45, y + h * .28), (m - .05, y + h * .68)], .55, tm, .4)
        return s

    def grip(s, x, y, w, h, lean, mat, flare=.4, style="", r=.8):
        """권총 손잡이. x = 위쪽 뒤, lean = 아래로 갈수록 뒤로 밀리는 만큼"""
        s.a.setdefault("hand", [x + w / 2 - lean * .4, y + h * .45])
        q = [(x, y), (x + w, y), (x + w - lean * .55 + .1, y + h * .5, 1), (x + w - lean + flare * .5, y + h, r), (x - lean - flare, y + h, r), (x - lean * .4 - .1, y + h * .42, 1.2)]
        s.p(q, mat, .7)
        if style == "rib":
            for i in range(5):
                t = .3 + i * .13; s.line(x - lean * t + .5, y + h * t, x + w - lean * t - .5, y + h * t, .2, .4)
        elif style == "check":
            s.check([(x - lean * .25 + .5, y + h * .24), (x + w - lean * .25 - .5, y + h * .24), (x + w - lean * .85 - .4, y + h * .86), (x - lean * .85 + .4, y + h * .86)])
        elif style == "finger":
            for t in (.42, .62, .8): s.line(x + w - lean * t - 1.0, y + h * t, x + w - lean * t + .4, y + h * t - .15, .22, .45)
        return s

    def mag(s, x, y, w, h, bend=0.0, lean=0.0, mat="gun", ribs=2, foot=True):
        """탄창. bend = 앞으로 휘는 정도, lean = 비스듬히 선 정도"""
        n0 = len(s.l); n = 14; mid = [(x + w / 2 + lean * t + bend * t * t, y + h * t) for t in [i / (n - 1) for i in range(n)]]
        s.p(thick(mid, w), mat, .55)
        for r in range(ribs):
            off = w * (.5 - (r + 1) / (ribs + 1)); s.lines([(q[0] + off, q[1]) for q in mid[1:-2]], .2, .38)
        if foot:
            a, b = np.array(mid[-2]), np.array(mid[-1]); d = (b - a) / np.linalg.norm(b - a); e = np.array([d[1], -d[0]])
            s.p([tuple(b + e * (w / 2 + .3) - d * .2), tuple(b - e * (w / 2 + .3) - d * .2), tuple(b - e * (w / 2 + .25) + d * .7), tuple(b + e * (w / 2 + .25) + d * .7)], mat, .3)
        d = np.array(mid[-1]) - np.array(mid[-2]); s.a["mag"] = [mid[-1][0], mid[-1][1], w, x + w / 2, y, math.atan2(d[1], d[0]) - math.pi / 2]
        s.tag["mag"] = (n0, len(s.l)); return s

    def scope(s, x0, x1, y, r=1.35, bell=2.1, rings=(.32, .68), mat="blk", foot=-2.6):
        L = x1 - x0; n0 = len(s.l)
        for k in rings:
            s.box(x0 + L * k - .7, y + r * .5, x0 + L * k + .7, foot + .3, "gun", .1, .2)
        s.tube(x0 + L * .1, x1 - L * .1, y, r, mat)
        s.p([(x0, y - bell * .88, .3), (x0 + L * .15, y - bell * .88, .3), (x0 + L * .24, y - r), (x0 + L * .24, y + r), (x0 + L * .15, y + bell * .88, .3), (x0, y + bell * .88, .3)], mat, bell * .85, flat=2)
        s.p([(x1, y - bell, .3), (x1 - L * .16, y - bell, .3), (x1 - L * .3, y - r), (x1 - L * .3, y + r), (x1 - L * .16, y + bell, .3), (x1, y + bell, .3)], mat, bell * .95, flat=2)
        s.box(x0 + L * .44, y - r - 1.3, x0 + L * .54, y - r + .3, mat, .2, .3).disc(x0 + L * .49, y, r * .8, mat, .3).line(x0 + L * .13, y - bell * .8, x0 + L * .13, y + bell * .8, .18)
        for k in rings:
            s.box(x0 + L * k - .7, y - r - .25, x0 + L * k + .7, y + r + .25, "gun", .2, .4)
        s.p([(x1 - .35, y - bell * .85), (x1 + .15, y - bell * .75), (x1 + .15, y + bell * .75), (x1 - .35, y + bell * .85)], "gls", .2)
        s.tag["scope"] = (n0, len(s.l)); return s

    def bipod(s, x, y, h=17, spread=5.0, mat="gun", back=True):
        for k, w in ((-1, .8), (1, .8)):
            s.path([(x, y), (x + k * spread, y + h)], w, mat, .7, sm=False); s.box(x + k * spread - 1.1, y + h - .5, x + k * spread + 1.1, y + h + .4, "rub", .3, .3)
        return s.box(x - 1.2, y - 1, x + 1.2, y + 1.2, mat, .3)

    def bolt(s, x, y, dx=1.0, dy=3.0, mat="ste", ball=.75):
        s.path([(x, y), (x + dx * .4, y + dy * .55), (x + dx, y + dy)], .75, mat); return s.disc(x + dx, y + dy, ball, mat, ball)

    # ---------------------------------------------------------------- 굽기
    def bake(s, seed=1, skip="", turn=0):
        """skip = 빼고 구울 조각의 꼬리표 (mag, scope). 자리와 얼룩은 그대로예요
        turn = 구운 다음 왼쪽으로 돌릴 각도 (빛과 그늘이 돌린 뒤에 맞게 와요)"""
        c, z = math.cos(math.radians(turn)), math.sin(math.radians(turn)); back = lambda v: np.array([v[0] * c - v[1] * z, v[0] * z + v[1] * c, *v[2:]])
        LIT, HLF = back(LIGHT), back(HALF); fall = back(np.array([.1, .22]))
        off = range(*s.tag[skip]) if skip else ()
        rng = np.random.default_rng(seed); every = []
        for l in s.l: every += l[1]
        P = np.array([q[:2] for q in every], float); x0, y0 = P.min(0) - .9; x1, y1 = P.max(0) + .9
        k = s.px * SS; W, H = [int(math.ceil((b - a) * s.px)) * SS for a, b in ((x0, x1), (y0, y1))]
        to = lambda pts: [((x - x0) * k, (y - y0) * k) for x, y in [q[:2] for q in pts]]
        rgb, alpha = np.zeros((H, W, 3), np.float32), np.zeros((H, W), np.float32)
        grain = blur(rng.standard_normal((H, W)), (k * .1, k * 1.6)); grain /= grain.std(); fine = blur(rng.standard_normal((H, W)), k * .05); fine /= fine.std()
        spot = blur(rng.standard_normal((H, W)), k * .7); spot /= spot.std(); wave = np.sin((np.arange(H)[:, None] / k * 7.0) + spot * 1.1 + grain * .5)

        def mask(pts, holes=()):
            im = Image.new("L", (W, H)); d = ImageDraw.Draw(im); d.polygon(to2(pts), fill=255)
            for h in holes: d.polygon(to2(h), fill=0)
            return np.asarray(im) > 127
        full, FW, FH = (rgb, alpha, grain, fine, spot, wave), W, H
        for i, l in enumerate(s.l):
            if i in off: continue
            q = np.array(to(l[1])); m0 = k * 1.4 + (l[2] * k if l[0] == "line" else 0)      # 조각 둘레만 잘라서 빨리 칠해요
            X0, Y0 = [int(max(0, v)) for v in q.min(0) - m0]; X1, Y1 = int(min(FW, q[:, 0].max() + m0)), int(min(FH, q[:, 1].max() + m0)); W, H = X1 - X0, Y1 - Y0
            if W < 2 or H < 2: continue
            rgb, alpha, grain, fine, spot, wave = [v[Y0:Y1, X0:X1] for v in full]; to2 = lambda pts: [(x - X0, y - Y0) for x, y in to(pts)]
            if l[0] == "p":
                _, pts, mat, b, holes, sh, flat = l; col, gloss, tex = MAT[mat]; m = mask(pts, holes)
                if not m.any(): continue
                d = edt(np.pad(m, 1))[1:-1, 1:-1] / k; t = np.clip(d / b, 0, 1); h = blur(round_(m if flat == 1 else m.T, k) if flat == 1 else round_(m.T, k).T if flat else b * np.sqrt(1 - (1 - t) ** 2), .03 * k)
                gy, gx = np.gradient(h * k); n = np.stack([-gx, -gy, np.ones_like(gx)], -1); n /= np.linalg.norm(n, axis=-1, keepdims=True)
                dif = np.clip(n @ LIT, 0, 1); spc = np.clip(n @ HLF, 0, 1) ** 26
                c = np.array([int(col[i:i + 2], 16) / 255 for i in (0, 2, 4)]); v = .42 + .94 * dif
                if tex == "w": v = v * (1 + .1 * wave + .05 * grain)
                elif tex == "s": v = v * (1 + .035 * fine + .02 * spot)
                elif tex == "n": v = v * (1 + .035 * spot + .015 * grain)
                if mat in GLOW: v = .8 + .35 * dif
                lit = c[None, None] * v[..., None] + (gloss * .5 * spc)[..., None] * np.array([1, .98, .94])
                lit = lit * np.where(d < .09, .5, 1.0)[..., None]
                if sh > 0 and alpha.any():
                    f = blur(m.astype(np.float32), k * .28); f = np.roll(f, (int(round(k * fall[1])), int(round(k * fall[0]))), (0, 1)); rgb *= (1 - .55 * sh * f * (alpha > 0) * ~m)[..., None]
                rgb[m] = lit[m]; alpha[m] = 1
            elif l[0] == "cut":
                m = mask(l[1]) & (alpha > 0)
                if not m.any(): continue
                d = edt(np.pad(m, 1))[1:-1, 1:-1] / k; up = np.roll(m, int(k * .22), 0); rgb[m] = rgb[m] * .3; rgb[m & ~up] *= .55
                low = np.roll(m, int(k * .12) + 1, 0) & ~m & (alpha > 0); rgb[low] = np.minimum(1, rgb[low] * 1.28 + .03)
            elif l[0] == "line":
                im = Image.new("L", (W, H)); dr = ImageDraw.Draw(im); w = max(1, int(round(max(l[2], .5 / s.px) * k))); dr.line(to2(l[1]), fill=255, width=w, joint="curve"); m = (np.asarray(im) > 127) & (alpha > 0)
                rgb[m] *= 1 - l[3]; low = np.roll(m, w, 0) & ~m & (alpha > 0); rgb[low] = np.minimum(1, rgb[low] * 1.16 + .015)
            elif l[0] == "word":
                _, _, word, size, col, at = l; im = Image.new("L", (W, H)); font = ImageFont.truetype("arialbd.ttf", max(4, int(size * k)))
                ImageDraw.Draw(im).text(((at[0] - x0) * k - X0, (at[1] - y0) * k - Y0), word, fill=255, font=font, anchor="mm"); m = (np.asarray(im).astype(np.float32) / 255 * (alpha > 0))[..., None]
                rgb[...] = rgb * (1 - m) + np.array([int(col[i:i + 2], 16) / 255 for i in (0, 2, 4)]) * m
            elif l[0] == "wash":
                m = mask(l[1]) & (alpha > 0); c = np.array([int(l[2][i:i + 2], 16) / 255 for i in (0, 2, 4)]); rgb[m] = rgb[m] * (1 - l[3]) + rgb[m].mean(1, keepdims=True) * 1.7 * c * l[3]
            elif l[0] == "check":
                m = mask(l[1]) & (alpha > 0); yy, xx = np.mgrid[Y0:Y1, X0:X1] / k; q = l[2]
                rgb[m] *= (.74 + .3 * (np.abs(((xx + yy) / q) % 1 - .5) + np.abs(((xx - yy) / q) % 1 - .5)))[m][:, None]
        rgb, alpha, W, H = full[0], full[1], FW, FH
        a = np.dstack([np.clip(rgb, 0, 1) * alpha[..., None], alpha]).reshape(H // SS, SS, W // SS, SS, 4).mean((1, 3)); a[..., :3] /= np.maximum(a[..., 3:], 1e-4)
        return Image.fromarray((np.clip(a, 0, 1) * 255 + .5).astype(np.uint8)), (float(x0), float(y0))
