"""제각각인 상가 간판, 벽보와 전단, 번화가의 광고 화면을 그려서 own.png의 아래에 이어 붙여요. 다시 돌리면 전에 붙인 것을 떼고 새로 붙여요.
  python tools/art/shops.py assets/art            (보기만 하려면 끝에 그림 파일 이름을, 다시 구운 세면대와 화장실 칸도 넣으려면 그 폴더를 붙여요)
간판 이름: shop_<업종>_<모양>_<번호>. 모양은 flat 네모난 판, chan 글자만 붙인 것, win 창문에 붙인 글자(한 칸에 한 자), blade 튀어나온 세로 간판, ban 현수막 (signage.gd가 골라 달아요)
벽보: miss_<나이대>_<번호> 사람을 찾는 벽보, fly_<번호> 그 밖의 전단 (traces.gd). 광고 화면: screen_<번호>_a/b (town.png에 있던 얼굴 둘을 새로 그리고, 여덟 가지를 더했어요)"""
import json, os, sys, zlib
from multiprocessing import Pool
import numpy as np
from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont
from scipy import ndimage as nd

S, R = 8, 2                # 그릴 때의 배율과 저장하는 배율
BOLD, THIN, ROUND, SERIF = "C:/Windows/Fonts/malgunbd.ttf", "C:/Windows/Fonts/malgun.ttf", "C:/Windows/Fonts/gulim.ttc", "C:/Windows/Fonts/batang.ttc"
LATIN = False              # 영어판을 그리는 중 (english.py)
MINE = ("shop_", "miss_", "fly_", "screen_")

# 업종: [(큰 글, 작은 글, 그림)]
SHOPS = {
    "convenience": [("24시 편의점", "담배", ""), ("별빛편의점", "택배", ""), ("골목슈퍼", "", ""), ("초록24", "", "")],
    "cafe": [("카페 온도", "커피", "cup"), ("모닝커피", "", "cup"), ("다방", "2층", "cup"), ("로스팅룸", "", "cup")],
    "restaurant": [("원조 국밥", "24시", "bowl"), ("김밥세상", "포장", ""), ("치킨대장", "배달", "hen"), ("엄마손 분식", "떡볶이", ""), ("왕돈까스", "", "fork"), ("해물칼국수", "", "bowl"), ("족발 보쌈", "배달", ""), ("횟집", "활어", "fish")],
    "shop": [("안경나라", "", "glasses"), ("휴대폰 성지", "", "phone"), ("옷수선", "", ""), ("꽃집", "", "flower"), ("떡집", "주문", ""), ("철물점", "열쇠", "key"), ("신발창고", "", ""), ("금은방", "시계", "")],
    "clinic": [("튼튼치과", "3층", "tooth"), ("밝은의원", "내과", "cross"), ("온누리약국", "", "cross"), ("으뜸정형외과", "", "cross"), ("새봄한의원", "", ""), ("맑은안과", "4층", "")],
    "karaoke": [("코인노래방", "", "note"), ("별 노래연습장", "지하", "note"), ("노래방", "", "note")],
    "pcbang": [("레전드 PC", "", ""), ("PC방", "24시", ""), ("게임랜드", "", "")],
    "academy": [("으뜸수학학원", "초중고", ""), ("영재영어학원", "", ""), ("피아노", "", "note"), ("태권도", "", ""), ("큰길입시학원", "", ""), ("미술학원", "", ""), ("컴퓨터학원", "", "")],
    "bar": [("맥주창고", "", "beer"), ("호프", "2층", "beer"), ("소주한잔", "", ""), ("막걸리집", "", "")],
    "bookstore": [("만화카페", "", "book"), ("푸른문고", "", "book"), ("헌책방", "", "book")],
    "bbq": [("숯불갈비", "", "fire"), ("고기굽는집", "", "fire"), ("곱창", "", "fire")],
    "hostess": [("칠공팔공 라이브", "", "note"), ("당구장", "3층", "ball"), ("탁구장", "", "ball")],
    "misc": [("부동산", "임대", ""), ("미용실", "", "scissors"), ("네일", "", ""), ("헬스장", "", ""), ("요가", "", ""), ("세무사", "", ""), ("법무사", "", ""), ("스터디카페", "24시", "book"), ("사진관", "", "camera"), ("세탁소", "", ""), ("전당포", "", ""), ("여행사", "", "plane"),
             ("직업소개소", "", ""), ("고시원", "빈방", ""), ("흥신소", "", ""), ("복사집", "", ""), ("점집", "", ""), ("발마사지", "", "")],
}
BANNERS = [("임대 문의", "d8261c", "ffffff"), ("점포 정리", "f7d21a", "c81e14"), ("신장개업", "1f5fae", "ffe14d"), ("수강생 모집", "ffffff", "1a4f9a"), ("전 품목 반값", "e8401c", "fff04a"), ("원장 직강", "1f8a4c", "ffffff"), ("권리금 없음", "ffffff", "d01a1a"), ("24시간 영업", "2a1a4a", "7af0ff"), ("재개발 반대", "b01818", "ffffff"), ("주차장 완비", "f2f2ec", "16324a")]
LOUD = [("e23b2e", "ffffff"), ("1f4fa0", "ffe14d"), ("f7d633", "1c1c1c"), ("ffffff", "c2261c"), ("1f8a3f", "ffffff"), ("14171a", "f7d14a"), ("ffffff", "174a8c"), ("f07c1e", "ffffff"), ("6a3b8a", "ffffff"), ("12323a", "8af0d8"),
        ("f4efe2", "3a2c20"), ("2a1c14", "ffc94a"), ("e8588a", "ffffff"), ("0b1220", "38e0ff"), ("c8e04a", "1a3a1c"), ("ffffff", "1f9a55"), ("7a1f1a", "f4e4b8"), ("3ba9c8", "ffffff"), ("f2c8d4", "8a1f4a"), ("d8d8d0", "22262a")]


def rgb(c):
    return tuple(int(c[i:i + 2], 16) for i in (0, 2, 4))


def dice(*k):
    return np.random.default_rng(zlib.crc32(repr(k).encode()))


def mask(s, w, h, font=BOLD, fill=0.94, loose=1.5):
    """글을 w x h(게임 픽셀)에 꽉 차게 늘이거나 눌러요. loose = 가로세로 비율을 얼마나 바꿔도 되는지"""
    w, h = max(1, round(w * S)), max(1, round(h * S))
    f = ImageFont.truetype(font, 120)
    im = Image.new("L", (int(260 + 150 * len(s) * (1.6 if LATIN else 1)), 320))
    ImageDraw.Draw(im).text((60, 70), s, font=f, fill=255)
    im = im.crop(im.getbbox() or (0, 0, 8, 8))
    k = min(w * fill / im.width, h * 1.0 / im.height)
    nw, nh = min(w * fill, im.width * k * loose), min(h * 1.0, im.height * k * loose)
    im = im.resize((max(1, round(nw)), max(1, round(nh))), Image.LANCZOS)
    out = Image.new("L", (w, h))
    out.paste(im, ((w - im.width) // 2, (h - im.height) // 2))
    return out


def stacked(s, w, h, font=BOLD):
    """세로로 한 자씩 쌓아요. 영어는 눕혀요"""
    if LATIN:
        return mask(s, h, w, font, 0.94, 1.35).transpose(Image.ROTATE_270)
    n = [c for c in s if c != " "]
    out = Image.new("L", (round(w * S), round(h * S)))
    step = h / len(n)
    for i, c in enumerate(n):
        out.paste(mask(c, w, step * 0.92, font, 0.94, 1.25), (0, round((i * step + step * 0.04) * S)))
    return out


def pict(d, kind, x, y, s, ink, back):
    """작은 그림. (x, y) = 가운데, s = 반지름 (찍는 점)"""
    e = lambda a, b, c, dd, **k: d.ellipse([x + a * s, y + b * s, x + c * s, y + dd * s], **k)
    r = lambda a, b, c, dd, **k: d.rounded_rectangle([x + a * s, y + b * s, x + c * s, y + dd * s], s * 0.14, **k)
    p = lambda pts, c: d.polygon([(x + a * s, y + b * s) for a, b in pts], fill=c)
    l = lambda pts, c, w: d.line([(x + a * s, y + b * s) for a, b in pts], fill=c, width=max(1, round(w * s)))
    if kind == "cup":
        r(-0.6, -0.2, 0.4, 0.7, fill=ink); d.arc([x + 0.15 * s, y - 0.05 * s, x + 0.8 * s, y + 0.5 * s], -90, 90, fill=ink, width=max(1, round(s * 0.14)))
        l([(-0.3, -0.4), (-0.2, -0.65), (-0.35, -0.85)], ink, 0.1); l([(0.1, -0.4), (0.2, -0.65), (0.05, -0.85)], ink, 0.1)
    elif kind == "bowl":
        d.pieslice([x - 0.85 * s, y - 0.75 * s, x + 0.85 * s, y + 0.8 * s], 0, 180, fill=ink); l([(-0.2, -0.05), (0.5, -0.85)], ink, 0.1); l([(0.05, -0.05), (0.75, -0.75)], ink, 0.1)
    elif kind == "hen":
        e(-0.55, -0.3, 0.55, 0.65, fill=ink); e(0.1, -0.75, 0.62, -0.2, fill=ink); p([(0.6, -0.5), (0.95, -0.4), (0.6, -0.3)], ink); p([(-0.5, 0.1), (-0.95, -0.5), (-0.2, -0.2)], ink)
    elif kind == "fork":
        l([(-0.35, -0.8), (-0.35, 0.85)], ink, 0.16); l([(-0.6, -0.8), (-0.6, -0.2), (-0.1, -0.2), (-0.1, -0.8)], ink, 0.1); p([(0.25, -0.85), (0.6, -0.5), (0.55, 0.1), (0.25, 0.1)], ink); l([(0.35, 0), (0.35, 0.85)], ink, 0.16)
    elif kind == "fish":
        e(-0.8, -0.4, 0.45, 0.4, fill=ink); p([(0.3, 0), (0.9, -0.5), (0.9, 0.5)], ink); e(-0.6, -0.16, -0.44, 0.0, fill=back)
    elif kind == "glasses":
        for a in (-0.9, 0.1): e(a, -0.4, a + 0.8, 0.4, outline=ink, width=max(1, round(s * 0.15)))
        l([(-0.12, 0), (0.12, 0)], ink, 0.14)
    elif kind == "phone":
        r(-0.42, -0.85, 0.42, 0.85, fill=ink); r(-0.3, -0.65, 0.3, 0.5, fill=back)
    elif kind == "flower":
        for k in range(6):
            a = k * np.pi / 3; e(np.cos(a) * 0.45 - 0.3, np.sin(a) * 0.45 - 0.3, np.cos(a) * 0.45 + 0.3, np.sin(a) * 0.45 + 0.3, fill=ink)
        e(-0.24, -0.24, 0.24, 0.24, fill=back)
    elif kind == "key":
        e(-0.85, -0.38, -0.1, 0.38, outline=ink, width=max(1, round(s * 0.2))); l([(-0.1, 0), (0.85, 0), (0.85, 0.35)], ink, 0.18); l([(0.55, 0), (0.55, 0.3)], ink, 0.18)
    elif kind == "tooth":
        p([(-0.6, -0.5), (-0.3, -0.75), (0, -0.6), (0.3, -0.75), (0.6, -0.5), (0.5, 0.1), (0.35, 0.8), (0.12, 0.2), (-0.12, 0.2), (-0.35, 0.8), (-0.5, 0.1)], ink)
    elif kind == "cross":
        r(-0.26, -0.8, 0.26, 0.8, fill=ink); r(-0.8, -0.26, 0.8, 0.26, fill=ink)
    elif kind == "note":
        e(-0.65, 0.3, -0.1, 0.75, fill=ink); e(0.2, 0.1, 0.75, 0.55, fill=ink); l([(-0.16, 0.5), (-0.16, -0.65), (0.68, -0.85), (0.68, 0.3)], ink, 0.14)
    elif kind == "beer":
        r(-0.6, -0.35, 0.3, 0.8, fill=ink); d.arc([x + 0.05 * s, y - 0.1 * s, x + 0.8 * s, y + 0.55 * s], -90, 90, fill=ink, width=max(1, round(s * 0.16)))
        for a in (-0.65, -0.3, 0.02): e(a, -0.75, a + 0.45, -0.25, fill=ink)
    elif kind == "book":
        p([(0, -0.45), (0.85, -0.65), (0.85, 0.5), (0, 0.7)], ink); p([(0, -0.45), (-0.85, -0.65), (-0.85, 0.5), (0, 0.7)], ink); l([(0, -0.4), (0, 0.7)], back, 0.1)
    elif kind == "fire":
        p([(0, -0.95), (0.35, -0.35), (0.6, -0.5), (0.7, 0.25), (0.35, 0.8), (-0.35, 0.8), (-0.7, 0.25), (-0.45, -0.3), (-0.2, -0.15)], ink); e(-0.25, 0.15, 0.25, 0.75, fill=back)
    elif kind == "ball":
        e(-0.75, -0.75, 0.75, 0.75, fill=ink); e(-0.35, -0.5, 0.2, 0.05, fill=back)
    elif kind == "scissors":
        l([(-0.5, -0.8), (0.3, 0.4)], ink, 0.16); l([(0.5, -0.8), (-0.3, 0.4)], ink, 0.16)
        for a in (-0.7, 0.1): e(a, 0.25, a + 0.6, 0.85, outline=ink, width=max(1, round(s * 0.15)))
    elif kind == "camera":
        r(-0.85, -0.4, 0.85, 0.65, fill=ink); r(-0.3, -0.65, 0.3, -0.3, fill=ink); e(-0.36, -0.22, 0.36, 0.5, fill=back)
    elif kind == "plane":
        p([(-0.9, 0.1), (0.9, -0.6), (0.3, 0.7), (0.05, 0.2)], ink)


def done(im, lit=False, age=0.5, seed=0):
    """낡은 때와 빛바램을 입히고 게임 크기로 줄여요"""
    a = np.asarray(im.convert("RGBA"), np.float32).copy()
    h, w = a.shape[:2]
    r = np.random.default_rng(seed)
    drip = nd.gaussian_filter(r.random((h, w)), (h * 0.35 + 4, 3.0), mode="nearest"); drip = (drip - drip.min()) / (np.ptp(drip) + 1e-6)
    blot = nd.gaussian_filter(r.random((h, w)), 16, mode="nearest"); blot = (blot - blot.min()) / (np.ptp(blot) + 1e-6)
    grey = a[..., :3].mean(-1, keepdims=True)
    a[..., :3] = a[..., :3] * (1 - 0.16 * age) + grey * 0.16 * age
    a[..., :3] *= (1 - age * (0.3 * np.clip(drip - 0.5, 0, 1) * 2 + 0.2 * np.clip(blot - 0.55, 0, 1) * 2))[..., None]
    k = S // R
    h2, w2 = h // k, w // k
    a = a[:h2 * k, :w2 * k].reshape(h2, k, w2, k, 4)
    al = a[..., 3:].mean((1, 3))
    c = (a[..., :3] * a[..., 3:]).sum((1, 3)) / np.maximum(a[..., 3:].sum((1, 3)), 1e-3)
    out = np.dstack([np.clip(c, 0, 255), al]).astype(np.uint8)
    out[out[..., 3] == 0] = 0
    return out


def ink_on(im, m, col, at=(0, 0)):
    im.paste(Image.new("RGBA", m.size, col + (255,)), at, m)


def board(text, sub, kind, back, ink, w, h, seed, font=BOLD):
    """네모난 판 간판. 아랫단이나 옆단에 작은 글이 붙기도 해요"""
    r = np.random.default_rng(seed)
    W, H = w * S, h * S
    im = Image.new("RGBA", (W, (h + 1) * S))
    d = ImageDraw.Draw(im)
    d.rectangle([0, S, W, (h + 1) * S], fill=(12, 13, 15, 120))       # 벽에 지는 그늘
    b, i = rgb(back), rgb(ink)
    d.rectangle([0, 0, W - 1, H - 1], fill=b + (255,))
    how = r.integers(5)
    if how == 1:
        d.rectangle([0, H * 0.8, W, H], fill=i + (255,))
    elif how == 2:
        d.rectangle([0, 0, W, H * 0.13], fill=i + (255,)); d.rectangle([0, H * 0.87, W, H], fill=i + (255,))
    elif how == 3:
        for k in range(0, W, 8 * S):
            d.polygon([(k, H), (k + 4 * S, H), (k + 4 * S + H // 3, 0), (k + H // 3, 0)], fill=tuple(int(v * 0.93) for v in b) + (255,))
    x0, x1, y0, y1 = 2.5, w - 2.5, 1.6, h - 1.6
    if how == 1: y1 = h * 0.78
    if how == 2: y0, y1 = h * 0.17, h * 0.83
    if kind and h >= 11:
        s = (y1 - y0) * 0.47
        if r.random() < 0.5:
            d.ellipse([(x0) * S, (y0 + y1) / 2 * S - s * S * 1.0, (x0 + 2 * s) * S, (y0 + y1) / 2 * S + s * S], fill=i + (255,)); pict(d, kind, (x0 + s) * S, (y0 + y1) / 2 * S, s * 0.66 * S, b + (255,), i + (255,))
        else:
            pict(d, kind, (x0 + s) * S, (y0 + y1) / 2 * S, s * 0.95 * S, i + (255,), b + (255,))
        x0 += 2 * s + 1.5
    if sub and w >= 44:
        if r.random() < 0.55 and w >= 56:                              # 옆에 색을 바꾼 작은 단
            part = min(w * 0.26, 24)
            d.rectangle([(w - part) * S, 0, W, H], fill=i + (255,))
            ink_on(im, mask(sub, part - 3, h * 0.55, BOLD, 0.94, 1.2), b, (round((w - part + 1.5) * S), round(h * 0.22 * S)))
            x1 = w - part - 1.5
        elif h >= 15:
            ink_on(im, mask(sub, (x1 - x0), h * 0.26, BOLD, 0.94, 1.0), i, (round(x0 * S), round((y1 - h * 0.26) * S)))
            y1 -= h * 0.3
    m = mask(text, x1 - x0, y1 - y0, font, 0.97, 1.6)
    at = (round(x0 * S), round(y0 * S))
    dark = sum(b) < 260
    if dark:
        g = Image.new("L", im.size); g.paste(m, at); g = g.filter(ImageFilter.GaussianBlur(1.5 * S)).point(lambda v: int(v * 0.5)); ink_on(im, ImageChops.multiply(g, im.getchannel("A")), i)
    elif r.random() < 0.3:
        ink_on(im, m, tuple(int(v * 0.45) for v in b), (at[0] + S // 2, at[1] + S // 2))
    ink_on(im, m, i, at)
    d = ImageDraw.Draw(im)
    for x in range(round(r.uniform(28, 40)), w - 8, 34):               # 판의 이음매
        d.line([(x * S, 0), (x * S, H)], fill=tuple(int(v * 0.8) for v in b) + (255,), width=2)
    frame = (30, 32, 35, 255) if r.random() < 0.6 else (168, 172, 174, 255)
    d.rectangle([0, 0, W - 1, H - 1], outline=frame, width=5)
    d.line([(0, 2), (W, 2)], fill=tuple(min(255, int(v * 1.15 + 20)) for v in frame[:3]) + (255,), width=4)
    if r.random() < 0.07:                                              # 깨져서 속의 등이 보여요
        x, n = (0.05 if r.random() < 0.5 else 0.95) * W, 9
        pts = [(x + np.cos(a) * r.uniform(0.25, 0.6) * H, H * 0.5 + np.sin(a) * r.uniform(0.25, 0.55) * H) for a in np.linspace(0, 2 * np.pi, n, endpoint=False)]
        hole = Image.new("L", im.size); ImageDraw.Draw(hole).polygon(pts, fill=255)
        inner = Image.new("RGBA", im.size, (44, 45, 46, 255)); di = ImageDraw.Draw(inner)
        for yy in (0.3, 0.68): di.rectangle([0, H * yy, W, H * yy + S], fill=(196, 198, 192, 255))
        im.paste(inner, (0, 0), hole)
    return im


def channel(text, back, ink, w, h, seed, font=BOLD):
    """벽에 글자만 붙인 간판. 뒤로 두께와 그늘이 보여요"""
    col = rgb(ink if sum(rgb(back)) > 380 else back) if sum(rgb(ink)) > 700 else rgb(ink)
    im = Image.new("RGBA", ((w + 1) * S, (h + 1) * S))
    m = mask(text, w - 1, h - 1, font, 0.98, 1.3)
    ink_on(im, m.point(lambda v: int(v * 0.45)), (10, 11, 13), (round(1.1 * S), round(1.2 * S)))
    for k in range(5, 0, -1):
        ink_on(im, m, tuple(int(v * 0.45) for v in col), (k, k))
    ink_on(im, m, col)
    return im


def window(text, ink, seed):
    """창문마다 한 자씩 오려 붙인 글자. 한 칸(32)에 한 자, 영어는 이어서"""
    n = len([c for c in text if c != " "])
    w, h = n * 32, 17
    col = rgb(ink) if sum(rgb(ink)) < 700 else (226, 60, 46)
    im = Image.new("RGBA", (w * S, h * S))
    m = Image.new("L", im.size)
    if LATIN:
        m = mask(text, w, h - 2, BOLD, 0.9, 1.5); m = ImageChops.offset(m, 0, 0) if m.size == im.size else m.resize(im.size)
    else:
        for i, c in enumerate([c for c in text if c != " "]):
            m.paste(mask(c, 15, h - 3, BOLD, 1.0, 1.15), (round((i * 32 + 8.5) * S), round(1.5 * S)))
    ink_on(im, m.filter(ImageFilter.MaxFilter(9)), (246, 244, 236))
    ink_on(im, m, col)
    a = np.asarray(im).copy(); a[..., 3] = (a[..., 3] * 0.9).astype(np.uint8)
    return Image.fromarray(a)


def blade(text, sub, kind, back, ink, w, h, seed):
    """벽에서 튀어나온 세로 간판"""
    r = np.random.default_rng(seed)
    im = Image.new("RGBA", (w * S, h * S), rgb(back) + (255,))
    d = ImageDraw.Draw(im)
    b, i = rgb(back), rgb(ink)
    y0, y1 = 2.0, h - 2.0
    if kind:
        pict(d, kind, w / 2 * S, (w / 2 + 0.5) * S, w * 0.36 * S, i + (255,), b + (255,)); y0 = w + 1.0
    if sub and h > 52:
        d.rectangle([0, (h - 11) * S, w * S, h * S], fill=i + (255,)); ink_on(im, mask(sub, w - 2, 8, BOLD, 0.96, 1.2), b, (S, round((h - 9.5) * S))); y1 = h - 12.5
    m = stacked(text, w - 3, y1 - y0)
    if sum(b) < 260:
        g = Image.new("L", im.size); g.paste(m, (round(1.5 * S), round(y0 * S))); ink_on(im, g.filter(ImageFilter.GaussianBlur(1.3 * S)).point(lambda v: int(v * 0.5)), i)
    ink_on(im, m, i, (round(1.5 * S), round(y0 * S)))
    ImageDraw.Draw(im).rectangle([0, 0, w * S - 1, h * S - 1], outline=(30, 32, 35, 255) if r.random() < 0.6 else (180, 184, 184, 255), width=5)
    return im


def banner(text, back, ink, w, seed):
    """끈으로 묶은 현수막. 가운데가 처지고 구김이 있어요"""
    h = 15
    b = Image.new("RGBA", (w * S, h * S), rgb(back) + (255,))
    ink_on(b, mask(text, w - 8, h - 4, BOLD, 0.96, 1.5), rgb(ink), (4 * S, 2 * S))
    a = np.asarray(b, np.float32).copy()
    x = np.arange(w * S) / S
    a[..., :3] *= (1 + 0.07 * np.sin(x * 0.55 + seed % 7) + 0.05 * np.sin(x * 1.3))[None, :, None]
    out = np.zeros(((h + 5) * S, w * S, 4), np.float32)
    sag = 3.4 * (1 - ((x / w - 0.5) * 2) ** 2)
    for k in range(w * S):
        y = round(sag[k] * S); out[y:y + h * S, k] = a[:, k]
    out[:3 * S, :2] = (40, 40, 40, 255); out[:3 * S, -2:] = (40, 40, 40, 255)
    return Image.fromarray(np.clip(out, 0, 255).astype(np.uint8))


def signs():
    out = {}
    for kind, rows in SHOPS.items():
        for i, (text, sub, pic) in enumerate(rows):
            r = dice(kind, i)
            n = len(text.replace(" ", ""))
            pair = lambda: LOUD[r.integers(len(LOUD))]
            for j in range(2):                                         # 같은 가게도 크고 작은 판을 달아요
                w, h = int(np.clip(r.uniform(9, 17) * n, 30, 122)) if j == 0 else int(np.clip(r.uniform(6, 9) * n, 24, 64)), int(r.integers(13, 24)) if j == 0 else int(r.integers(9, 15))
                b, k = pair()
                out[f"shop_{kind}_flat_{i * 2 + j}"] = (board(text, sub, pic if j == 0 or r.random() < 0.3 else "", b, k, w, h, int(r.integers(1 << 30)), [BOLD, BOLD, SERIF, ROUND][r.integers(4)]), 0.7)
            b, k = pair()
            out[f"shop_{kind}_chan_{i}"] = (channel(text, b, k, int(np.clip(r.uniform(9, 14) * n, 28, 100)), int(r.integers(11, 18)), 0), 0.4)
            if 2 <= n <= 6:
                out[f"shop_{kind}_win_{i}"] = (window(text, pair()[1], 0), 0.3)
            b, k = pair()
            w = int(r.integers(13, 23)); step = r.uniform(0.9, 1.2) * w
            out[f"shop_{kind}_blade_{i}"] = (blade(text, sub, pic, b, k, w, int(np.clip(step * n + (w if pic else 0) + (11 if sub else 0) + 4, 26, 120)), int(r.integers(1 << 30))), 0.7)
    for i, (text, b, k) in enumerate(BANNERS):
        out[f"shop_ban_{i}"] = (banner(text, b, k, [84, 70, 96, 110][i % 4], i), 0.8)
    return {k: done(im, age=age, seed=zlib.crc32(k.encode())) for k, (im, age) in out.items()}


# ------------------------------------------------------------ 얼굴
SKINS = ["f0cdb0", "e6bd9c", "d9a985", "c9946e", "a8744e"]
HAIRS = ["1e1917", "2c211c", "4a3324", "6a4428", "8a8580", "c8c6c0"]


def person(d, x, y, s, r, sex, age, look=None):
    """증명사진 한 장만 한 사람. (x, y) = 얼굴 가운데, s = 얼굴 반높이. sex 0 남 1 여, age 0 아이 1 젊은이 2 중년 3 노인"""
    look = look or {}
    skin = rgb(look.get("skin", SKINS[r.integers(5)])); dim = tuple(int(v * 0.84) for v in skin); deep = tuple(int(v * 0.66) for v in skin)
    hair = rgb(look.get("hair", HAIRS[r.integers(4)] if age < 2 else (HAIRS[r.integers(1, 5)] if age == 2 else HAIRS[4 + r.integers(2)])))
    shade = tuple(int(v * 0.7) for v in hair)
    coat = rgb(look.get("coat", ["3a4a6a", "8a3a34", "e4e0d4", "4a5a3c", "22252a", "c89a3a", "6a5a7a", "5f8fa0", "d8788a"][r.integers(9)]))
    style = look.get("style", int(r.integers(6)))
    wide = {0: 0.86, 1: 0.74, 2: 0.79, 3: 0.76}[age] * (0.95 if sex else 1.03) * r.uniform(0.95, 1.06)
    E = lambda a, b, c, e, **k: d.ellipse([x + a * s, y + b * s, x + c * s, y + e * s], **k)
    P = lambda pts, c: d.polygon([(x + a * s, y + b * s) for a, b in pts], fill=c)
    L = lambda pts, c, w: d.line([(x + a * s, y + b * s) for a, b in pts], fill=c, width=max(1, round(w * s)), joint="curve")
    if sex and style in (0, 1, 2):                                     # 등 뒤로 내린 머리
        low = (1.9, 1.25, 1.55)[style]
        d.rounded_rectangle([x - (wide + 0.28) * s, y - 0.95 * s, x + (wide + 0.28) * s, y + low * s], 0.7 * s, fill=shade)
    wide_s = {0: 1.15, 1: 1.55, 2: 1.75, 3: 1.6}[age] * (0.9 if sex else 1.0)
    P([(-wide_s, 2.6), (-wide_s * 0.94, 1.7), (-0.45, 1.25), (0.45, 1.25), (wide_s * 0.94, 1.7), (wide_s, 2.6)], coat)
    P([(-0.36, 0.7), (0.36, 0.7), (0.4, 1.35), (0, 1.7), (-0.4, 1.35)], dim)
    if r.random() < 0.5:
        P([(-0.45, 1.22), (0, 1.75), (-0.5, 1.9)], tuple(min(255, int(v * 1.3 + 20)) for v in coat)); P([(0.45, 1.22), (0, 1.75), (0.5, 1.9)], tuple(min(255, int(v * 1.3 + 20)) for v in coat))
    for k in (-1, 1):
        E(k * wide - 0.13, -0.08, k * wide + 0.13, 0.32, fill=dim)
    E(-wide, -1.0, wide, 0.75, fill=skin)                              # 머리통과 턱
    P([(-wide * 0.97, 0.05), (-wide * 0.72, 0.72), (-0.26, 1.03), (0.26, 1.03), (wide * 0.72, 0.72), (wide * 0.97, 0.05)], skin)
    P([(wide * 0.45, -0.6), (wide * 0.97, 0.05), (wide * 0.72, 0.72), (0.26, 1.03), (wide * 0.62, 0.3)], tuple(int(v * 0.93) for v in skin))
    gap, eye = wide * 0.44, 0.13 if age else 0.17
    for k in (-1, 1):
        cx = k * gap
        if age == 3: L([(cx - 0.17, 0.2), (cx, 0.26), (cx + 0.17, 0.2)], deep, 0.04)
        E(cx - eye * 1.25, 0.0 - eye * 0.62, cx + eye * 1.25, eye * 0.72, fill=(246, 244, 240)); E(cx - eye * 0.6, -eye * 0.68, cx + eye * 0.6, eye * 0.66, fill=(44, 30, 24)); E(cx - eye * 0.1, -eye * 0.5, cx + eye * 0.3, -eye * 0.1, fill=(250, 250, 250))
        L([(cx - eye * 1.35, 0.01), (cx - eye * 0.6, -eye * 0.78), (cx + eye * 0.6, -eye * 0.78), (cx + eye * 1.35, 0.01)], (30, 22, 20), 0.065 if sex else 0.045)
        L([(cx - 0.2, -0.24 - 0.03 * k), (cx, -0.31), (cx + 0.2, -0.24 + 0.03 * k)], shade if age < 3 else hair, 0.055 if sex else 0.1)
    L([(0.03, -0.02), (0.09, 0.3), (-0.02, 0.35)], deep, 0.045)
    mouth = (176, 60, 62) if sex and age in (1, 2) else tuple(int(v * 0.72) for v in skin)
    smile = look.get("smile", r.random() < 0.55)
    if smile:
        d.chord([x - 0.26 * s, y + 0.38 * s, x + 0.26 * s, y + 0.74 * s], 8, 172, fill=mouth); d.chord([x - 0.2 * s, y + 0.44 * s, x + 0.2 * s, y + 0.64 * s], 8, 172, fill=(248, 246, 240))
    else:
        L([(-0.2, 0.6), (0, 0.57), (0.2, 0.6)], mouth, 0.085)
    if age >= 2:
        for k in (-1, 1): L([(k * 0.24, 0.36), (k * 0.36, 0.58)], dim if age == 2 else deep, 0.035)
    if age == 3: L([(-0.3, -0.55), (0, -0.52), (0.3, -0.55)], dim, 0.03)
    if not sex and age >= 2 and r.random() < 0.45 or look.get("beard"):
        d.chord([x - 0.42 * s, y + 0.3 * s, x + 0.42 * s, y + 1.08 * s], 10, 170, fill=hair); d.chord([x - 0.2 * s, y + 0.42 * s, x + 0.2 * s, y + 0.68 * s], 10, 170, fill=mouth); L([(-0.3, 0.46), (0, 0.4), (0.3, 0.46)], hair, 0.1)
    # 앞머리
    top = [x - (wide + 0.07) * s, y - 1.2 * s, x + (wide + 0.07) * s, y + 0.55 * s]
    if not sex:
        if age == 3 and style < 3 or style == 5 and age == 2:          # 벗어진 머리
            for k in (-1, 1): E(k * wide - 0.14, -0.55, k * wide + 0.14, 0.1, fill=hair)
        else:
            d.pieslice(top, 180, 360, fill=hair); bang = [[(-1, -0.3), (-0.6, -0.55), (0.3, -0.7), (1, -0.35)], [(-1, -0.3), (-0.8, -0.35), (0.8, -0.35), (1, -0.3)], [(-1, -0.25), (-0.2, -0.6), (0.3, -0.45), (1, -0.25)], [(-1, -0.3), (-0.5, -0.72), (0.5, -0.72), (1, -0.3)], [(-1, -0.25), (-0.5, -0.28), (-0.2, -0.5), (0.2, -0.28), (0.5, -0.5), (1, -0.25)], [(-1, -0.3), (0.5, -0.5), (0.7, -0.8), (1, -0.35)]][style]
            P([(-wide - 0.05, -0.34)] + [(a * wide, b) for a, b in bang] + [(wide + 0.05, -0.34), (wide * 0.8, -0.95), (-wide * 0.8, -0.95)], hair)
            for k in (-1, 1): P([(k * (wide + 0.05), -0.4), (k * (wide - 0.1), -0.4), (k * (wide - 0.02), 0.08), (k * (wide + 0.04), 0.08)], hair)
    else:
        d.pieslice(top, 180, 360, fill=hair)
        if style in (0, 3):
            P([(-wide - 0.06, -0.3), (-wide * 0.9, -0.95), (wide * 0.9, -0.95), (wide + 0.06, -0.3), (wide * 0.75, -0.28), (0.1, -0.78), (-wide * 0.75, -0.2)], hair)
        else:
            P([(-wide - 0.06, -0.25), (-wide * 0.9, -0.95), (wide * 0.9, -0.95), (wide + 0.06, -0.25), (wide * 0.7, -0.34), (-wide * 0.7, -0.34)], hair)
        if style < 3:
            for k in (-1, 1): P([(k * (wide + 0.24), -0.3), (k * (wide - 0.12), -0.45), (k * (wide + 0.0), 0.75), (k * (wide + 0.26), 1.1)], hair)
        if style == 3: E(-0.36, -1.62, 0.36, -0.98, fill=hair)
        if style == 4:
            for k in (-1, 1): E(k * (wide + 0.28) - 0.24, -0.05, k * (wide + 0.28) + 0.24, 1.0, fill=hair)
        if style == 5:
            for k in range(9):
                a = np.pi + k * np.pi / 8; E(np.cos(a) * (wide + 0.05) - 0.3, np.sin(a) * 1.0 - 0.3, np.cos(a) * (wide + 0.05) + 0.3, np.sin(a) * 1.0 + 0.3, fill=hair)
    for a in (-0.45, -0.15, 0.2, 0.5):
        if not (age == 3 and not sex): L([(a * wide, -1.05), (a * wide * 1.25, -0.72)], tuple(min(255, int(v * 1.25 + 14)) for v in hair), 0.04)
    if look.get("glasses", r.random() < (0.2, 0.25, 0.35, 0.55)[age]):
        c = (36, 34, 36) if r.random() < 0.7 else (150, 120, 60)
        for k in (-1, 1): d.rounded_rectangle([x + (k * gap - 0.27) * s, y - 0.2 * s, x + (k * gap + 0.27) * s, y + 0.24 * s], 0.13 * s, outline=c, width=max(1, round(0.06 * s)))
        L([(-gap + 0.27, 0), (gap - 0.27, 0)], c, 0.05)
    if look.get("cap", age < 3 and r.random() < 0.16):
        c = rgb(["c8402a", "1f3f80", "2a2c30", "4f6a3c"][r.integers(4)])
        d.pieslice([x - (wide + 0.1) * s, y - 1.3 * s, x + (wide + 0.1) * s, y + 0.3 * s], 180, 360, fill=c); P([(-wide - 0.05, -0.52), (wide + 0.35, -0.52), (wide + 0.3, -0.36), (-wide * 0.5, -0.38)], tuple(int(v * 0.75) for v in c))


def dog(d, x, y, s, r, cat=False):
    c = rgb(["c89a5a", "8a5a34", "e8e0d0", "3a3230"][r.integers(4)]); k2 = tuple(int(v * 0.75) for v in c)
    E = lambda a, b, cc, e, **k: d.ellipse([x + a * s, y + b * s, x + cc * s, y + e * s], **k)
    P = lambda pts, cc: d.polygon([(x + a * s, y + b * s) for a, b in pts], fill=cc)
    E(-1.0, 0.7, 1.0, 2.9, fill=c)
    for k in (-1, 1):
        P([(k * 0.35, -0.75), (k * 0.95, -1.25 if cat else -0.7), (k * (0.9 if cat else 1.2), -0.1 if cat else 0.5), (k * 0.7, 0.1)], k2)
    E(-0.85, -0.85, 0.85, 0.9, fill=c)
    if not cat: E(-0.45, 0.05, 0.45, 0.85, fill=(244, 236, 222))
    for k in (-1, 1): E(k * 0.38 - 0.14, -0.3, k * 0.38 + 0.14, 0.0, fill=(28, 22, 20)); E(k * 0.38 - 0.06, -0.25, k * 0.38 + 0.02, -0.16, fill=(250, 250, 250))
    E(-0.17, 0.1, 0.17, 0.34, fill=(28, 22, 20)); d.line([(x, y + 0.3 * s), (x, y + 0.5 * s)], fill=(28, 22, 20), width=max(1, round(0.07 * s)))
    d.arc([x - 0.3 * s, y + 0.3 * s, x, y + 0.62 * s], 20, 160, fill=(28, 22, 20), width=max(1, round(0.07 * s))); d.arc([x, y + 0.3 * s, x + 0.3 * s, y + 0.62 * s], 20, 160, fill=(28, 22, 20), width=max(1, round(0.07 * s)))


# ------------------------------------------------------------ 벽보와 전단 (한 장이 20 x 27쯤)
Z = 16                     # 벽보는 더 크게 그려서 줄여요. 게임의 1픽셀 = 저장하는 2점 = 그리는 16점


def sheet(r, w, h, tone):
    return Image.new("RGBA", (round(w * Z), round(h * Z)), tone + (255,))


def put(d, x, y, s, size, col, font=BOLD, anchor="mm", room=None):
    f = ImageFont.truetype(font, max(4, round(size * Z)))
    while room and d.textlength(s, font=f) > room * Z and size > 1:
        size *= 0.94; f = ImageFont.truetype(font, max(4, round(size * Z)))
    d.text((x * Z, y * Z), s, font=f, fill=col, anchor=anchor)


def scribble(d, r, x0, x1, y0, y1, step, col=(70, 68, 70), wide=0.35, hand=False):
    y = y0
    while y < y1:
        x = x0 + (r.uniform(0, 1) if hand else 0)
        end = x0 + (x1 - x0) * r.uniform(0.55, 1.0)
        while x < end:
            n = r.uniform(0.9, 2.6)
            d.line([(x * Z, y * Z), (min(end, x + n) * Z, (y + (r.uniform(-0.25, 0.25) if hand else 0)) * Z)], fill=col, width=round(wide * Z)); x += n + 0.6
        y += step


def photo(im, x, y, w, h, r, draw, back=None):
    p = Image.new("RGBA", (round(w * Z), round(h * Z)), (rgb(back or ["8fa0b0", "b4a890", "9ab09a", "c0b8c4", "7f8a94", "d4c8a8", "a8c0d0"][r.integers(7)])) + (255,))
    draw(ImageDraw.Draw(p), p.width, p.height)
    im.paste(p, (round(x * Z), round(y * Z)))


def paper_out(im, r, tilt=2.2, age=0.5):
    """가장자리가 접히고 찢기고 비에 얼룩져요"""
    w, h = im.size
    a = np.asarray(im, np.float32).copy()
    y, x = np.mgrid[0:h, 0:w].astype(np.float32)
    blot = nd.zoom(nd.gaussian_filter(r.random((h // 8 + 1, w // 8 + 1)), 5), 8, order=1)[:h, :w]; blot = (blot - blot.min()) / (np.ptp(blot) + 1e-6)
    a[..., :3] *= (1 - age * 0.3 * np.clip(blot - 0.45, 0, 1))[..., None]; a[..., 2] *= 1 - 0.1 * age
    for k in (r.uniform(0.3, 0.7),):
        a[round(h * k):round(h * k) + 3, :, :3] *= 0.86; a[:, round(w * k):round(w * k) + 3, :3] *= 0.9          # 접은 자국
    c = r.integers(4); n = r.uniform(0.1, 0.34) * w
    dx, dy = (x if c % 2 == 0 else w - x), (y if c < 2 else h - y)
    rag = nd.gaussian_filter1d(r.random(w + h), 9)[(x + y).astype(int).clip(0, w + h - 1)] * 90
    a[..., 3] = np.where(dx + dy < n + rag, 0, a[..., 3])
    im = Image.fromarray(np.clip(a, 0, 255).astype(np.uint8)).rotate(r.normal(0, tilt), Image.BICUBIC, expand=True)
    k = Z // R
    a = np.asarray(im, np.float32); h, w = a.shape[0] // k, a.shape[1] // k
    a = a[:h * k, :w * k].reshape(h, k, w, k, 4); al = a[..., 3:].mean((1, 3)); c = (a[..., :3] * a[..., 3:]).sum((1, 3)) / np.maximum(a[..., 3:].sum((1, 3)), 1e-3)
    out = np.dstack([np.clip(c, 0, 255), al]).astype(np.uint8); out[out[..., 3] == 0] = 0
    return out


def missing(age, i):
    r = dice("miss", age, i)
    tone = [(240, 235, 222), (246, 244, 236), (236, 228, 204), (228, 232, 234), (246, 232, 170), (238, 214, 210)][r.integers(6)]
    w, h = [(20, 27), (22, 28), (26, 19), (19, 25), (17, 23)][(i * 2 + age) % 5]
    im = sheet(r, w, h, tone); d = ImageDraw.Draw(im)
    sex = (i + age) % 2
    face = lambda dd, a, b: person(dd, a / 2, b * 0.46, min(a, b * 0.95) * r.uniform(0.27, 0.34), r, sex, age)
    head = ["찾습니다", "찾습니다", "사람을 찾습니다", "보신 분 연락 주세요", "집에 오지 않았어요"][i % 5]
    red = [(188, 26, 22), (20, 22, 26), (20, 40, 110)][r.integers(3)]
    how = (i + age * 2) % 5
    if w > h:                                                          # 눕힌 종이: 사진은 왼쪽
        photo(im, 1.5, 4.6, 10, 12.6, r, face); put(d, w / 2, 2.6, head, 3.2, red, room=w - 2); scribble(d, r, 13, w - 1.5, 6, 16.5, 1.7)
    elif how == 0:                                                     # 큰 붉은 머리띠
        d.rectangle([0, 0, w * Z, 5.6 * Z], fill=red); put(d, w / 2, 2.8, head, 3.9, (250, 248, 240), room=w - 2); photo(im, 3, 7, w - 6, h * 0.46, r, face); scribble(d, r, 3, w - 3, h * 0.77, h - 1.5, 1.7)
    elif how == 1:                                                     # 손으로 쓴 것
        put(d, w / 2, 3.2, head, 3.6, red, SERIF, room=w - 2); photo(im, 2, 6, w * 0.52, h * 0.4, r, face); scribble(d, r, w * 0.52 + 3, w - 1.5, 7, h * 0.44, 1.9, (36, 46, 110), 0.3, True); scribble(d, r, 2, w - 2, h * 0.57, h - 1.5, 2.1, (36, 46, 110), 0.34, True)
    elif how == 2:                                                     # 사진 두 장
        photo(im, 1.4, 2, w * 0.44, h * 0.42, r, face); photo(im, w * 0.52, 2, w * 0.43, h * 0.42, r, lambda dd, a, b: person(dd, a / 2, b * 0.36, a * 0.2, r, sex, age)); put(d, w / 2, h * 0.56, head, 3.5, red, room=w - 2); scribble(d, r, 2, w - 2, h * 0.67, h - 1.5, 1.7)
    elif how == 3:                                                     # 종이를 거의 채운 사진
        photo(im, 1.2, 1.2, w - 2.4, h * 0.66, r, face); put(d, w / 2, h * 0.78, head, 3.4, red, room=w - 2); scribble(d, r, 3, w - 3, h * 0.88, h - 1, 1.6)
    else:                                                              # 밑에 뜯어 가는 번호
        put(d, w / 2, 2.8, head, 3.4, red, room=w - 2); photo(im, w * 0.2, 5.4, w * 0.6, h * 0.42, r, face); scribble(d, r, 3, w - 3, h * 0.66, h * 0.78, 1.6)
        for k in range(1, 7): d.line([(w * k / 7 * Z, h * 0.82 * Z), (w * k / 7 * Z, h * Z)], fill=(120, 116, 108), width=4)
        for k in range(7):
            if r.random() < 0.45: d.rectangle([w * k / 7 * Z, h * 0.82 * Z, w * (k + 1) / 7 * Z, h * Z], fill=(0, 0, 0, 0))
    return paper_out(im, r)


def flyer(i):
    r = dice("fly", i)
    w, h = [(20, 27), (18, 25), (24, 18), (20, 26), (22, 30), (16, 22), (26, 20), (20, 28), (19, 25), (22, 28), (24, 17), (20, 27), (20, 26), (18, 24)][i]
    tone = [(246, 232, 120), (250, 248, 242), (140, 206, 226), (250, 246, 236), (24, 20, 44), (248, 244, 232), (246, 168, 64), (236, 236, 228), (186, 222, 150), (16, 16, 18), (250, 240, 170), (28, 70, 126), (250, 250, 246), (232, 120, 130)][i]
    im = sheet(r, w, h, tone); d = ImageDraw.Draw(im)
    R_ = lambda a, b, c, e, col: d.rectangle([a * Z, b * Z, c * Z, e * Z], fill=col)
    C = lambda a, b, s, col, **k: d.ellipse([(a - s) * Z, (b - s) * Z, (a + s) * Z, (b + s) * Z], fill=col, **k)
    if i == 0:                                                         # 강아지
        put(d, w / 2, 3, "강아지를 찾습니다", 3, (190, 30, 24), room=w - 2); photo(im, 3, 5.5, 14, 12, r, lambda dd, a, b: dog(dd, a / 2, b * 0.45, b * 0.3, r)); scribble(d, r, 3, w - 3, 19.5, h - 1, 1.8, hand=True)
    elif i == 1:                                                       # 고양이
        photo(im, 2, 2, 14, 12, r, lambda dd, a, b: dog(dd, a / 2, b * 0.48, b * 0.3, r, True)); put(d, w / 2, 16.5, "고양이를 찾습니다", 2.9, (30, 30, 36), room=w - 2); scribble(d, r, 2.5, w - 2.5, 19.5, h - 1, 1.7)
    elif i == 2:                                                       # 원룸
        put(d, w / 2, 4, "원룸", 6, (20, 40, 110), room=w - 2); put(d, w / 2, 10, "보증금 없음", 3.4, (200, 30, 24), room=w - 2); scribble(d, r, 3, w - 3, 13.4, h - 1, 1.8, (20, 40, 110))
    elif i == 3:                                                       # 과외
        R_(0, 0, w, 7, (34, 110, 70)); put(d, w / 2, 3.5, "수학 과외", 4, (255, 255, 255), room=w - 2); put(d, w / 2, 12, "√2 + π", 4.2, (34, 110, 70)); scribble(d, r, 3, w - 3, 16, h * 0.78, 1.7)
        for k in range(1, 7): d.line([(w * k / 7 * Z, h * 0.82 * Z), (w * k / 7 * Z, h * Z)], fill=(120, 116, 108), width=4)
        for k in (1, 2, 5): d.rectangle([w * k / 7 * Z, h * 0.82 * Z, w * (k + 1) / 7 * Z, h * Z], fill=(0, 0, 0, 0))
    elif i == 4:                                                       # 밤의 공연
        for k in range(26): C(r.uniform(0, w), r.uniform(0, 16), r.uniform(0.1, 0.28), (250, 240, 190))
        C(w * 0.5, 10, 6, (226, 70, 90)); person(d, w * 0.5 * Z, 10 * Z, 3.6 * Z, r, 1, 1, {"skin": "e6bd9c", "hair": "1e1917", "coat": "141018", "style": 0, "glasses": False, "cap": False}); put(d, w / 2, 21.5, "골목 음악회", 3.8, (250, 216, 110), room=w - 2); put(d, w / 2, 26, "토요일 저녁", 2.6, (230, 226, 240), room=w - 3)
    elif i == 5:                                                       # 헌혈
        d.polygon([(8 * Z, 2 * Z), (12.4 * Z, 9 * Z), (3.6 * Z, 9 * Z)], fill=(206, 30, 34)); C(8, 10, 4.5, (206, 30, 34)); put(d, w / 2, 17.6, "헌혈하세요", 3, (30, 30, 36), room=w - 2); scribble(d, r, 2, w - 2, 20, h - 0.6, 1.5)
    elif i == 6:                                                       # 중고차
        put(d, w / 2, 3.6, "차 삽니다", 4.6, (20, 20, 24), room=w - 2); R_(4, 10, 22, 14, (180, 30, 26)); d.polygon([(8 * Z, 10 * Z), (10.5 * Z, 6.9 * Z), (16.5 * Z, 6.9 * Z), (19 * Z, 10 * Z)], fill=(180, 30, 26)); C(8.5, 14, 1.8, (20, 20, 22)); C(17.5, 14, 1.8, (20, 20, 22)); put(d, w / 2, 17.8, "폐차도 됩니다", 2.5, (20, 20, 24), room=w - 2)
    elif i == 7:                                                       # 연극
        R_(0, 0, w, h, (132, 24, 30)); C(w / 2, 11, 7.4, (236, 206, 150)); person(d, w * 0.5 * Z, 11 * Z, 3.9 * Z, r, 0, 3, {"skin": "e6bd9c", "hair": "c8c6c0", "coat": "1c1c20", "beard": True, "glasses": False}); put(d, w / 2, 22, "마지막 등대지기", 3.3, (246, 232, 200), SERIF, room=w - 2); put(d, w / 2, 25.6, "소극장 봄", 2.2, (236, 206, 150), room=w - 3)
    elif i == 8:                                                       # 나눔 장터
        for k, c in enumerate([(220, 70, 50), (250, 250, 240), (60, 110, 190), (250, 210, 70)] * 2): d.polygon([(k * w / 8 * Z, 0), ((k + 1) * w / 8 * Z, 0), ((k + 0.5) * w / 8 * Z, 4 * Z)], fill=c)
        put(d, w / 2, 8, "나눔 장터", 4, (30, 70, 36), room=w - 2); C(w / 2, 14, 3.2, (214, 60, 46)); R_(w / 2 - 0.3, 9.8, w / 2 + 0.3, 11.5, (80, 50, 30)); scribble(d, r, 3, w - 3, 19, h - 1, 1.7, (30, 70, 36))
    elif i == 9:                                                       # 영화
        for k in range(12): d.line([(w / 2 * Z, 4 * Z), ((k * 2.6 - 4) * Z, h * Z)], fill=(40, 44, 54), width=18)
        R_(8, 8, 14, 20, (210, 220, 226)); d.polygon([(9.7 * Z, 20 * Z), (10.4 * Z, 12 * Z), (11.6 * Z, 12 * Z), (12.3 * Z, 20 * Z)], fill=(16, 16, 18)); C(11, 11.2, 0.9, (16, 16, 18)); put(d, w / 2, 23.4, "복도 끝", 4, (226, 226, 226), SERIF, room=w - 2); put(d, w / 2, 26.6, "불을 끄지 마라", 1.9, (196, 40, 36), room=w - 2)
    elif i == 10:                                                      # 이삿짐
        put(d, w / 2, 4, "포장이사", 5, (30, 80, 160), room=w - 2); R_(4, 8, 14, 13.4, (30, 80, 160)); R_(14, 9.6, 19, 13.4, (236, 120, 30)); C(7, 14, 1.3, (20, 20, 22)); C(16.4, 14, 1.3, (20, 20, 22)); scribble(d, r, 20.4, w - 0.6, 9, 14, 1.4)
    elif i == 11:                                                      # 선거
        photo(im, 1.4, 1.4, w - 2.8, 16, r, lambda dd, a, b: person(dd, a / 2, b * 0.44, b * 0.3, r, 1, 2, {"coat": "1f3f80", "smile": True, "cap": False}), "dfe8f0"); C(4.6, 20.6, 2.6, (250, 250, 250)); put(d, 4.6, 20.6, "2", 4, (28, 70, 126)); put(d, 13, 20.6, "한결같이", 3.1, (255, 255, 255), room=12); put(d, w / 2, 25, "구의원 후보", 2.1, (210, 226, 240), room=w - 3)
    elif i == 12:                                                      # 손 씻기 안내
        R_(0, 0, w, 5.4, (30, 130, 150)); put(d, w / 2, 2.7, "손 씻기", 3.6, (255, 255, 255), room=w - 2)
        for k in range(4):
            a, b = 5.5 + (k % 2) * 9, 9.4 + (k // 2) * 7.4; C(a, b, 2.9, (196, 228, 234)); d.rounded_rectangle([(a - 1.5) * Z, (b - 1.7) * Z, (a + 0.3) * Z, (b + 1.7) * Z], 0.8 * Z, fill=(232, 190, 160)); d.rounded_rectangle([(a - 0.2) * Z, (b - 1.5) * Z, (a + 1.6) * Z, (b + 1.8) * Z], 0.8 * Z, fill=(214, 168, 136))
        scribble(d, r, 3, w - 3, 22, h - 1, 1.6)
    else:                                                              # 미용실 개업
        person(d, w / 2 * Z, 8.6 * Z, 4.4 * Z, r, 1, 1, {"style": 5, "smile": True, "cap": False, "glasses": False, "coat": "fbf0e8"}); R_(0, 16.4, w, h, (250, 240, 236)); put(d, w / 2, 18.6, "파마 반값", 3.2, (200, 50, 80), room=w - 2); scribble(d, r, 3, w - 3, 21, h - 0.6, 1.5)
    return paper_out(im, r, 2.6)


# ------------------------------------------------------------ 번화가의 광고 화면 (96 x 104)
ADS = {
    1: ("LUNA", "가을 향수", "f0c8d2", "6a3a62", "ffffff"), 7: ("별밤쇼", "매일 밤 열한 시", "141034", "7a2a8a", "ffe08a"), 8: ("열불라면", "눈물 나게 맵다", "f4b21a", "c8281a", "ffffff"), 9: ("STRADA", "길이 먼저 안다", "c8ccd0", "3a4048", "ffffff"),
    10: ("CHRONO", "백 년을 센다", "12161c", "3a3428", "e8cf95"), 11: ("보리수맥주", "첫 모금", "f0c85a", "a86414", "ffffff"), 12: ("심해의 문", "10월 개봉", "04202e", "0a4a5a", "d8f4f0"), 13: ("ROUGE 7", "입술에 불을", "1a0a10", "a81434", "ffffff"),
    14: ("BEAT ONE", "귀 안의 공연장", "ffcf3a", "f08a1a", "1a1a1c"), 15: ("든든생명", "내일도 곁에", "d8ecf4", "5aa0c8", "12405a"),
}


def ad(i):
    name, line, a, b, ink = ADS[i]
    r = dice("ad", i)
    Q = 8
    w, h = 96 * Q, 104 * Q
    y, x = np.mgrid[0:h, 0:w].astype(np.float32)
    t = np.clip(x / w * 0.4 + y / h * 0.75, 0, 1)[..., None]
    im = np.array(rgb(a)) * (1 - t) + np.array(rgb(b)) * t
    p = Image.fromarray(np.clip(im, 0, 255).astype(np.uint8)).convert("RGBA"); d = ImageDraw.Draw(p)
    X = lambda v: v * w; Y = lambda v: v * h
    def glow(cx, cy, s, col, k=0.6):
        g = np.clip(1 - np.hypot(x - X(cx), y - Y(cy)) / X(s), 0, 1) ** 1.6 * k
        m = np.asarray(p, np.float32).copy(); m[..., :3] = m[..., :3] * (1 - g[..., None]) + np.array(rgb(col)) * g[..., None]; p.paste(Image.fromarray(m.astype(np.uint8)))
    if i == 1:                                                         # 옆으로 선 얼굴과 향수병
        glow(0.7, 0.3, 0.5, "fff4ea")
        prof = [(0.1, 0.62), (0.13, 0.46), (0.1, 0.3), (0.16, 0.14), (0.3, 0.08), (0.42, 0.13), (0.455, 0.22), (0.45, 0.27), (0.505, 0.345), (0.475, 0.365), (0.487, 0.39), (0.468, 0.405), (0.482, 0.425), (0.455, 0.45), (0.44, 0.485), (0.36, 0.5), (0.345, 0.56), (0.42, 0.62)]
        d.polygon([(X(u), Y(v)) for u, v in prof], fill=rgb("e9bfa2")); d.polygon([(X(0.345), Y(0.56)), (X(0.36), Y(0.5)), (X(0.3), Y(0.45)), (X(0.27), Y(0.62)), (X(0.42), Y(0.62))], fill=rgb("cf9f82"))
        d.polygon([(X(u), Y(v)) for u, v in [(0.02, 0.62), (0.03, 0.3), (0.1, 0.1), (0.28, 0.04), (0.43, 0.1), (0.456, 0.2), (0.36, 0.2), (0.31, 0.3), (0.29, 0.44), (0.24, 0.62)]], fill=rgb("3a1c22"))
        for k in range(7): d.line([(X(0.06 + k * 0.035), Y(0.6)), (X(0.09 + k * 0.04), Y(0.25)), (X(0.3 + k * 0.01), Y(0.07 + k * 0.012))], fill=rgb("5a2e34"), width=5, joint="curve")
        d.line([(X(0.395), Y(0.283)), (X(0.44), Y(0.29))], fill=rgb("2a1418"), width=10); d.line([(X(0.385), Y(0.25)), (X(0.44), Y(0.245))], fill=rgb("3a1c22"), width=8); d.polygon([(X(0.442), Y(0.397)), (X(0.49), Y(0.39)), (X(0.47), Y(0.406)), (X(0.484), Y(0.424)), (X(0.446), Y(0.42))], fill=rgb("b0243a"))
        d.rounded_rectangle([X(0.62), Y(0.3), X(0.86), Y(0.6)], 40, fill=rgb("f2d9e2"), outline=(255, 255, 255, 255), width=8); d.rectangle([X(0.645), Y(0.4), X(0.835), Y(0.58)], fill=rgb("d88aa8")); d.rectangle([X(0.7), Y(0.23), X(0.78), Y(0.3)], fill=rgb("c9a45a")); d.rectangle([X(0.64), Y(0.33), X(0.66), Y(0.57)], fill=(255, 255, 255, 255))
    elif i == 7:                                                       # 막 앞에서 마이크를 든 진행자
        for k in range(12): d.polygon([(X(k / 12), 0), (X((k + 1) / 12), 0), (X((k + 0.8) / 12), Y(0.64)), (X((k + 0.1) / 12), Y(0.64))], fill=rgb("8a1830") if k % 2 else rgb("5e0f22"))
        glow(0.5, 0.3, 0.5, "ffd8a0", 0.55); d = ImageDraw.Draw(p)
        person(d, X(0.5), Y(0.3), Y(0.145), r, 0, 2, {"skin": "e6bd9c", "hair": "2c211c", "coat": "1c2450", "style": 3, "smile": True, "glasses": True, "cap": False})
        d.polygon([(X(0.5), Y(0.52)), (X(0.44), Y(0.495)), (X(0.44), Y(0.55))], fill=rgb("d8203a")); d.polygon([(X(0.5), Y(0.52)), (X(0.56), Y(0.495)), (X(0.56), Y(0.55))], fill=rgb("d8203a"))
        d.line([(X(0.73), Y(0.64)), (X(0.67), Y(0.44))], fill=rgb("20222a"), width=30); d.ellipse([X(0.62), Y(0.36), X(0.71), Y(0.445)], fill=rgb("b8bcc4"))
        for k in range(18): cx, cy, s = r.random(), r.random() * 0.25, r.uniform(0.004, 0.012); d.ellipse([X(cx - s), Y(cy) - X(s), X(cx + s), Y(cy) + X(s)], fill=rgb("ffe9a8"))
    elif i == 8:                                                       # 라면 그릇
        glow(0.5, 0.35, 0.5, "fff0a0"); d.ellipse([X(0.14), Y(0.24), X(0.86), Y(0.44)], fill=rgb("1c1c20")); d.pieslice([X(0.14), Y(0.06), X(0.86), Y(0.66)], 0, 180, fill=rgb("1c1c20")); d.ellipse([X(0.19), Y(0.255), X(0.81), Y(0.425)], fill=rgb("c8381a"))
        for k in range(16): cx = r.uniform(0.26, 0.66); d.arc([X(cx), Y(0.27 + r.random() * 0.06), X(cx + 0.14), Y(0.37 + r.random() * 0.04)], r.integers(180), r.integers(190, 360), fill=rgb("f6d878"), width=11)
        d.ellipse([X(0.55), Y(0.285), X(0.72), Y(0.37)], fill=(252, 250, 240)); d.ellipse([X(0.6), Y(0.305), X(0.68), Y(0.35)], fill=rgb("f0a01a"))
        for k in (0.3, 0.37): d.line([(X(k), Y(0.33)), (X(k + 0.5), Y(0.03))], fill=rgb("8a5a30"), width=13)
        for k in (0.3, 0.5, 0.66): d.line([(X(k + 0.02 * np.sin(v)), Y(0.24 - v * 0.03)) for v in np.linspace(0, 6, 20)], fill=(255, 250, 230, 255), width=7)
    elif i == 9:                                                       # 자동차
        d.polygon([(0, Y(0.62)), (w, Y(0.62)), (X(0.62), Y(0.26)), (X(0.5), Y(0.26))], fill=rgb("4c525a")); [d.polygon([(X(0.48 - k * 0.01), Y(0.3 + k * 0.05)), (X(0.56 - k * 0.01), Y(0.3 + k * 0.05)), (X(0.55 - k * 0.012), Y(0.325 + k * 0.05)), (X(0.47 - k * 0.012), Y(0.325 + k * 0.05))], fill=(240, 240, 236)) for k in range(6)]
        d.ellipse([X(0.1), Y(0.5), X(0.92), Y(0.6)], fill=rgb("22262b")); d.polygon([(X(u), Y(v)) for u, v in [(0.1, 0.52), (0.11, 0.42), (0.28, 0.38), (0.4, 0.27), (0.66, 0.27), (0.78, 0.38), (0.9, 0.42), (0.92, 0.53)]], fill=rgb("b8181e")); d.polygon([(X(u), Y(v)) for u, v in [(0.34, 0.38), (0.42, 0.295), (0.52, 0.295), (0.52, 0.38)]], fill=rgb("22303a")); d.polygon([(X(u), Y(v)) for u, v in [(0.545, 0.38), (0.545, 0.295), (0.64, 0.295), (0.73, 0.38)]], fill=rgb("22303a"))
        d.line([(X(0.12), Y(0.44)), (X(0.9), Y(0.44))], fill=rgb("e8585a"), width=6)
        for k in (0.27, 0.76): d.ellipse([X(k - 0.085), Y(0.53) - X(0.085), X(k + 0.085), Y(0.53) + X(0.085)], fill=rgb("16181b")); d.ellipse([X(k - 0.05), Y(0.53) - X(0.05), X(k + 0.05), Y(0.53) + X(0.05)], fill=rgb("b8bec4"))
        d.rectangle([X(0.87), Y(0.43), X(0.915), Y(0.465)], fill=rgb("fff2c0"))
    elif i == 10:                                                      # 손목시계
        glow(0.5, 0.33, 0.45, "b89a5a", 0.4); d.rounded_rectangle([X(0.38), 0, X(0.62), Y(0.66)], 20, fill=rgb("4a2e1c")); c, s = (X(0.5), Y(0.33)), X(0.26)
        for k, col in ((1.0, "d8b66a"), (0.88, "f6f2e6")): d.ellipse([c[0] - s * k, c[1] - s * k, c[0] + s * k, c[1] + s * k], fill=rgb(col))
        for k in range(12): an = k * np.pi / 6; d.line([(c[0] + np.cos(an) * s * 0.7, c[1] + np.sin(an) * s * 0.7), (c[0] + np.cos(an) * s * 0.82, c[1] + np.sin(an) * s * 0.82)], fill=rgb("2a2620"), width=12 if k % 3 == 0 else 6)
        d.line([c, (c[0] - s * 0.35, c[1] - s * 0.3)], fill=rgb("2a2620"), width=16); d.line([c, (c[0] + s * 0.45, c[1] - s * 0.45)], fill=rgb("2a2620"), width=10); d.line([c, (c[0] + s * 0.1, c[1] + s * 0.68)], fill=rgb("b8242a"), width=5); d.rectangle([c[0] + s, c[1] - 24, c[0] + s * 1.12, c[1] + 24], fill=rgb("d8b66a"))
    elif i == 11:                                                      # 맞부딪는 맥주잔
        glow(0.5, 0.25, 0.5, "fff6d0")
        for k, x0 in ((-1, 0.17), (1, 0.53)):
            q = Image.new("RGBA", (round(X(0.36)), round(Y(0.46)))); e = ImageDraw.Draw(q); W2, H2 = q.size
            e.rounded_rectangle([W2 * 0.16, H2 * 0.12, W2 * 0.84, H2 * 0.96], 30, fill=rgb("f2a81e") + (255,)); [e.rounded_rectangle([W2 * (0.24 + m * 0.2), H2 * 0.34, W2 * (0.34 + m * 0.2), H2 * 0.86], 14, fill=rgb("ffcf5a") + (255,)) for m in range(3)]
            for m in range(6): e.ellipse([W2 * (0.06 + m * 0.13), H2 * 0.03, W2 * (0.3 + m * 0.13), H2 * 0.27], fill=(255, 252, 240, 255))
            q = q.rotate(-12 * k, Image.BICUBIC); p.paste(q, (round(X(x0 - 0.01)), round(Y(0.13))), q)
        d = ImageDraw.Draw(p)
        for k in range(12): an = r.uniform(3.5, 5.9); q = r.uniform(0.08, 0.24); cx, cy = 0.53 + np.cos(an) * q, 0.18 + np.sin(an) * q * 0.7; d.ellipse([X(cx - 0.012), Y(cy - 0.012), X(cx + 0.012), Y(cy + 0.012)], fill=(255, 250, 230))
    elif i == 12:                                                      # 바닷속의 문과 잠수부
        for k in range(6): d.polygon([(X(0.3 + k * 0.08), 0), (X(0.35 + k * 0.08), 0), (X(0.1 + k * 0.2), Y(0.64)), (X(-0.02 + k * 0.2), Y(0.64))], fill=rgb("0c3a4a"))
        glow(0.5, 0.45, 0.3, "c8fff0", 0.95); d = ImageDraw.Draw(p); d.rectangle([X(0.42), Y(0.3), X(0.58), Y(0.62)], fill=rgb("e8fff8")); d.rectangle([X(0.42), Y(0.3), X(0.47), Y(0.62)], fill=rgb("123a44")); d.rectangle([0, Y(0.61), w, Y(0.66)], fill=rgb("021218"))
        d.ellipse([X(0.49), Y(0.46), X(0.535), Y(0.5)], fill=rgb("04141c")); d.polygon([(X(0.485), Y(0.5)), (X(0.54), Y(0.5)), (X(0.55), Y(0.62)), (X(0.475), Y(0.62))], fill=rgb("04141c"))
        for k in range(20): cx, cy, s = r.uniform(0.1, 0.9), r.uniform(0.03, 0.5), r.uniform(0.004, 0.014); d.ellipse([X(cx - s), Y(cy) - X(s), X(cx + s), Y(cy) + X(s)], outline=rgb("9ae0e0"), width=4)
    elif i == 13:                                                      # 입술과 립스틱
        glow(0.36, 0.3, 0.5, "d83a50", 0.5); d = ImageDraw.Draw(p); d.polygon([(X(u), Y(v)) for u, v in [(0.06, 0.33), (0.2, 0.22), (0.31, 0.2), (0.37, 0.24), (0.43, 0.2), (0.54, 0.22), (0.68, 0.33), (0.54, 0.45), (0.37, 0.5), (0.2, 0.45)]], fill=rgb("d8142e")); d.polygon([(X(u), Y(v)) for u, v in [(0.1, 0.33), (0.25, 0.3), (0.37, 0.315), (0.49, 0.3), (0.64, 0.33), (0.49, 0.365), (0.37, 0.375), (0.25, 0.365)]], fill=rgb("2a040c")); d.line([(X(0.24), Y(0.43)), (X(0.37), Y(0.455)), (X(0.48), Y(0.43))], fill=rgb("ff8a98"), width=12)
        d.rectangle([X(0.77), Y(0.4), X(0.91), Y(0.62)], fill=rgb("1c1c20")); d.rectangle([X(0.785), Y(0.3), X(0.895), Y(0.4)], fill=rgb("d8b66a")); d.polygon([(X(0.8), Y(0.3)), (X(0.8), Y(0.15)), (X(0.88), Y(0.2)), (X(0.88), Y(0.3))], fill=rgb("e0182e"))
    elif i == 14:                                                      # 헤드폰을 쓴 사람
        for k in range(5): d.arc([X(0.5 - 0.2 - k * 0.09), Y(0.3) - X(0.2 + k * 0.09), X(0.5 + 0.2 + k * 0.09), Y(0.3) + X(0.2 + k * 0.09)], 0, 360, fill=rgb("ffe28a"), width=8)
        person(d, X(0.5), Y(0.32), Y(0.15), r, 1, 1, {"skin": "a8744e", "hair": "1e1917", "coat": "e8402a", "style": 5, "smile": True, "glasses": False, "cap": False})
        d.arc([X(0.33), Y(0.1), X(0.67), Y(0.5)], 180, 360, fill=rgb("16181c"), width=34); [d.rounded_rectangle([X(c - 0.045), Y(0.27), X(c + 0.045), Y(0.4)], 24, fill=rgb("16181c")) for c in (0.34, 0.66)]
    else:                                                              # 우산을 쓴 가족
        d.rectangle([0, Y(0.56), w, Y(0.64)], fill=rgb("8ac07a")); d.pieslice([X(0.16), Y(0.04), X(0.84), Y(0.5)], 180, 360, fill=rgb("e8582a")); [d.pieslice([X(0.16 + k * 0.17), Y(0.235), X(0.33 + k * 0.17), Y(0.3)], 180, 360, fill=rgb("5aa0c8") if False else rgb("c8431c")) for k in range(4)]; d.rectangle([X(0.495), Y(0.26), X(0.507), Y(0.5)], fill=rgb("4a3020"))
        person(d, X(0.37), Y(0.37), Y(0.055), r, 0, 1, {"coat": "2f5f8a", "smile": True, "cap": False}); person(d, X(0.63), Y(0.38), Y(0.053), r, 1, 1, {"coat": "f0d060", "smile": True, "cap": False}); person(d, X(0.5), Y(0.47), Y(0.045), r, 1, 0, {"coat": "e87a8a", "smile": True, "cap": False}); d.rectangle([0, Y(0.6), w, Y(0.64)], fill=rgb("6aa85a"))
    a_ = np.asarray(p, np.float32).copy()
    lo = np.clip((y / h - 0.6) / 0.06, 0, 1)[..., None]                # 글이 놓이는 아랫단
    flat = np.array(rgb(b)) * (1 - 0.25 * (y / h)[..., None])
    a_[..., :3] = a_[..., :3] * (1 - lo) + flat * lo
    p = Image.fromarray(np.clip(a_, 0, 255).astype(np.uint8)); d = ImageDraw.Draw(p)
    for s, yy, size in ((name, 0.765, 17), (line, 0.91, 8)):
        f = ImageFont.truetype(BOLD, size * Q)
        while d.textlength(s, font=f) > w * 0.9: size -= 0.5; f = ImageFont.truetype(BOLD, round(size * Q))
        d.text((w / 2, h * yy), s, font=f, fill=rgb(ink), anchor="mm")
    a_ = np.asarray(p, np.float32).copy(); a_[..., 3] = 255
    a_[np.arange(h) % Q < Q * 0.4] *= np.array([0.88, 0.88, 0.88, 1])
    e = round(1.4 * Q); edge = (23, 25, 28, 255)
    a_[:e] = edge; a_[-e:] = edge; a_[:, :e] = edge; a_[:, -e:] = edge
    k = Q // R
    im = a_.reshape(h // k, k, w // k, k, 4).mean((1, 3)).astype(np.uint8)
    return {f"screen_{i}_b": im[:100], f"screen_{i}_a": im[100:]}


AGES = 4; EACH = 7


def one(job):
    k, a, b = job
    if k == "signs": return signs()
    if k == "miss": return {f"miss_{a}_{b}": missing(a, b)}
    if k == "fly": return {f"fly_{a}": flyer(a)}
    return ad(a)


def jobs():
    return [("signs", 0, 0)] + [("ad", i, 0) for i in ADS] + [("miss", a, i) for a in range(AGES) for i in range(EACH)] + [("fly", i, 0) for i in range(14)]


def all_of(pool=None):
    out = {}
    for part in (pool.imap(one, jobs(), 1) if pool else map(one, jobs())):
        out.update(part)
    return {k: (v, 0, v.shape[0] / R if k.startswith(("miss_", "fly_")) else 0, R) for k, v in out.items()}


def peek(things, path):
    """한눈에 보기"""
    x = y = tall = 0
    sheet = Image.new("RGB", (2000, 6000), (126, 118, 108))
    for k in sorted(things, key=lambda k: (k.split("_")[0], k.split("_")[-2] if k.startswith("shop_") else "", -things[k][0].shape[0])):
        im = Image.fromarray(things[k][0])
        if x + im.width + 8 > 2000: x, y, tall = 0, y + tall + 8, 0
        sheet.paste(im, (x, y), im); x += im.width + 8; tall = max(tall, im.height)
    sheet.crop((0, 0, 2000, y + tall + 8)).save(path)


if __name__ == "__main__":
    with Pool(8) as pool:
        things = all_of(pool)
    if sys.argv[-1].endswith(".png"):
        peek(things, sys.argv[2]); print(len(things)); sys.exit()
    import homes, glob, shrink
    homes.MINE = MINE
    if len(sys.argv) > 2:                                              # 다시 구운 가구도 함께: bake_props.gd -- <폴더> furn sink,stall,stallb
        for path in glob.glob(sys.argv[2] + "/f_*.png"):
            things.update(shrink.prop(path))
        homes.MINE += tuple({k.split("/")[0] + "/" for k in things if k.startswith("f_")})
    homes.join(things, sys.argv[1])
