"""벽에 스프레이로 쓴 글씨, 화살표, 벽보, 창문을 막은 널빤지를 만들어요. animals.py가 부릅니다.
글씨는 흰색으로 만들고 색은 게임에서 곱해요. 게임의 1픽셀 = 그림의 2픽셀"""
import numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter
from scipy import ndimage as nd

FONT = "C:/Windows/Fonts/malgunbd.ttf"
R = 2
# scripts/traces.gd의 WORDS와 이름이 같아야 해요
WORDS = {"alive": "살아 있음", "inside": "안에 사람 있음", "nowater": "물 없음", "nofood": "먹을 것 없음", "dead": "안에 죽은 자들", "keepout": "들어오지 마",
         "sorry": "엄마 미안해", "gone": "우리는 떠난다", "dontopen": "열지 마", "sick": "감염자 있음", "over": "여긴 끝났다", "wait": "기다릴게", "look": "뒤를 봐",
         "help": "살려주세요", "sos": "SOS", "safe": "여기는 안전", "liars": "거짓말쟁이들", "count": "남은 사람 3", "home": "집에 가자", "check": "검문소", "shelter": "대피소", "shoot": "넘어오면 쏜다"}


def spray(mask, rng, size):
    """글자 모양을 스프레이로 뿌린 것처럼: 가장자리가 번지고, 군데군데 옅고, 흘러내려요"""
    h, w = mask.shape
    y, x = np.mgrid[0:h, 0:w].astype(np.float32)
    soft = lambda s, k: nd.zoom(rng.random((h // s + 3, w // s + 3)), s, order=1)[:h, :w] * k - k / 2
    m = nd.map_coordinates(mask, [y + soft(24, 7) + 2.2 * np.sin(x / 37.0 + rng.random() * 6), x + soft(20, 6)], order=1)
    thick = nd.gaussian_filter(m, size * 0.028)
    body = np.clip((thick - 0.3) * 3.4, 0, 1) * np.clip(0.72 + soft(14, 0.7), 0.3, 1)
    haze = nd.gaussian_filter(m, size * 0.11) * 0.55
    dots = (rng.random((h, w)) < haze * 0.32) * 0.75
    out = np.maximum(body, np.maximum(haze * 0.3, nd.gaussian_filter(dots, 0.5) * 1.3))
    for _ in range(max(2, w // 60)):      # 흘러내린 줄
        ys, xs = np.nonzero(body > 0.8)
        i = rng.integers(len(ys))
        long = int(rng.integers(size // 5, size))
        for k in range(long):
            yy = ys[i] + k
            if yy < h:
                out[yy, xs[i]:xs[i] + 2] = np.maximum(out[yy, xs[i]:xs[i] + 2], 0.8 * (1 - k / long))
    return np.clip(out, 0, 1)


def white(a):
    im = np.full((*a.shape, 4), 255, np.uint8)
    im[..., 3] = np.clip(a * 255, 0, 255)
    ys, xs = np.nonzero(im[..., 3] > 6)
    return im[ys.min():ys.max() + 1, xs.min():xs.max() + 1]


def word(text, size, rng):
    font = ImageFont.truetype(FONT, size)
    w = int(font.getlength(text)) + size
    im = Image.new("L", (w + size, size * 3))
    x = size // 2
    for ch in text:         # 한 글자씩 조금씩 삐뚤게
        one = Image.new("L", (size * 2, size * 2))
        ImageDraw.Draw(one).text((size // 3, size // 4), ch, font=font, fill=255)
        one = one.rotate(rng.normal(0, 4.5), Image.BICUBIC)
        im.paste(255, (x - size // 3, int(rng.normal(size * 0.5, size * 0.05))), one)
        x += int(font.getlength(ch) * rng.uniform(0.9, 1.0))
    return white(spray(np.asarray(im, np.float32) / 255, rng, size))


def shapes(rng):
    out = {}
    for name, lines in {"arrow": [((20, 70), (190, 64)), ((190, 64), (146, 28)), ((190, 64), (150, 106))], "cross": [((24, 22), (118, 116)), ((116, 20), (26, 118))],
                        "tally": [((20 + i * 15 + (i // 5) * 16, 24), (17 + i * 15 + (i // 5) * 16, 92)) for i in range(11) if i % 5 != 4] + [((12, 84), (80, 34)), ((100, 84), (168, 32))]}.items():
        im = Image.new("L", (230, 170))
        for a, b in lines:
            ImageDraw.Draw(im).line([a, b], fill=255, width=6 if name == "tally" else 13)
        out["t_" + name] = white(spray(np.asarray(im, np.float32) / 255, rng, 46))
    out["t_arrowback"] = out["t_arrow"][:, ::-1]
    return out


def paper(rng, kind):
    """벽보 한 장: 0~2 사람을 찾는 벽보, 3 손으로 쓴 종이, 4 대피 안내"""
    w, h = 44, 58
    tone = np.array([(236, 230, 214), (226, 222, 210), (240, 236, 222), (232, 224, 200), (222, 226, 226)][kind], np.float32)
    a = np.ones((h, w, 1), np.float32) * tone + rng.normal(0, 3, (h, w, 1))
    im = Image.fromarray(np.clip(a, 0, 255).astype(np.uint8))
    d = ImageDraw.Draw(im)
    small = ImageFont.truetype(FONT, 8)
    if kind < 3:
        d.text((3, 1), "찾습니다", font=small, fill=(170, 30, 26))
        d.rectangle((9, 13, 34, 38), fill=[(120, 130, 142), (150, 138, 122), (112, 126, 110)][kind])
        d.ellipse((16, 16, 27, 28), fill=(214, 174, 148))
        d.pieslice((15, 14, 28, 27), 180, 360, fill=[(38, 30, 26), (74, 52, 36), (24, 24, 26)][kind])
        d.pieslice((11, 27, 32, 48), 180, 360, fill=[(84, 98, 130), (150, 70, 66), (210, 204, 190)][kind])
        d.rectangle((9, 38, 34, 50), fill=tuple(int(v) for v in tone))
        rows = range(42, 55, 4)
    elif kind == 3:
        rows = range(8, 52, 5)
    else:
        d.rectangle((0, 0, w, 12), fill=(38, 74, 120))
        d.text((6, 1), "대피 안내", font=small, fill=(240, 240, 240))
        rows = range(18, 52, 5)
    for y in rows:
        d.line([(6, y), (int(rng.integers(26, 40)), y)], fill=(86, 82, 80), width=1)
    im = im.convert("RGBA").rotate(rng.normal(0, 2.5), Image.BICUBIC, expand=True)
    a = np.asarray(im).copy()
    a[-9:, -9:, 3] = np.where(np.add.outer(np.arange(9), np.arange(9)) > 9, 0, a[-9:, -9:, 3])      # 접힌 모서리
    return a


def boards(rng, n):
    """창문이나 문에 엇갈려 박은 널빤지"""
    w, h = 64, 76
    im = Image.new("RGBA", (w, h))
    for i in range(n):
        y = 6 + i * (h - 20) / max(1, n - 1)
        col = np.array((148, 112, 72)) * rng.uniform(0.72, 1.05)
        one = np.zeros((14, w - 2, 4), np.uint8)
        grain = nd.gaussian_filter(rng.random((14, w - 2)), (0.6, 7)) - 0.5
        one[..., :3] = np.clip(col * (1 + grain[..., None] * 1.6), 0, 255)
        one[..., 3] = 255
        one[-2:, :, :3] = one[-2:, :, :3] * 0.6
        one[0, :, :3] = np.clip(one[0, :, :3] * 1.25, 0, 255)
        for x in (4, w - 8):
            one[5:8, x:x + 2, :3] = 40
        p = Image.fromarray(one).rotate(rng.normal(0, 5), Image.BICUBIC, expand=True)
        im.alpha_composite(p, (max(0, (w - p.width) // 2), int(max(0, min(h - p.height, y - 3)))))
    return np.asarray(im)


def shells(rng):
    """땅에 흩어진 탄피"""
    im = np.zeros((44, 84, 4), np.uint8)
    d = Image.fromarray(im)
    g = ImageDraw.Draw(d)
    for _ in range(15):
        x, y, a = rng.normal(42, 16), rng.normal(22, 8), rng.random() * 6.28
        e = (x + np.cos(a) * 4.4, y + np.sin(a) * 2.4)
        g.line([(x, y + 1), (e[0], e[1] + 1)], fill=(20, 18, 14, 130), width=3)
        g.line([(x, y), e], fill=(206, 164, 74, 255), width=2)
    return np.asarray(d)


def drag(rng):
    """피 묻은 채 끌려간 자국 (오른쪽 아래로)"""
    h, w = 110, 220
    y, x = np.mgrid[0:h, 0:w].astype(np.float32)
    t = x / w
    mid = 8 + t * (h - 24) + 5 * np.sin(t * 7)
    streak = nd.gaussian_filter(rng.random((h, w)), (0.8, 9)) * 9 - 4.0
    a = np.clip(1 - np.abs(y - mid) / (7 + 4 * np.sin(t * 5 + 1)), 0, 1) * np.clip(streak, 0, 1) * np.clip(t * 6, 0, 1) * (1 - t) ** 0.6
    im = np.zeros((h, w, 4), np.uint8)
    im[..., :3] = (74, 14, 12)
    im[..., 3] = np.clip(nd.gaussian_filter(a, 0.8) * 230, 0, 255)
    return im


def field(rng, h, w, *sizes):
    """여러 크기의 얼룩을 섞은 0~1 무늬"""
    out = 0
    for i, s in enumerate(sizes):
        out = out + nd.zoom(rng.random((h // s + 3, w // s + 3)), s, order=1)[:h, :w] / 2 ** i
    return (out - out.min()) / (out.max() - out.min())


def pool(rng, w, dark=0.0):
    """고인 피. 가운데는 거의 검고 가장자리는 말라붙었어요. 바닥에 눕도록 위아래로 납작해요"""
    h = w // 2
    y, x = np.mgrid[0:h, 0:w].astype(np.float32)
    r = np.hypot((x - w / 2) / (w * 0.36), (y - h / 2) / (h * 0.36))
    edge = r + (field(rng, h, w, 34, 17, 9) - 0.5) * 0.95
    a = np.clip((1.0 - edge) * 9, 0, 1)
    for _ in range(int(rng.integers(9, 20))):       # 튄 방울
        t, far = rng.random() * 6.283, rng.uniform(1.0, 1.36)
        cx, cy, s = w / 2 + np.cos(t) * w * 0.36 * far, h / 2 + np.sin(t) * h * 0.36 * far, rng.uniform(1.5, 5.5)
        a = np.maximum(a, np.clip(1.6 - np.hypot(x - cx, (y - cy) * 2) / s, 0, 1))
    deep = np.clip((0.75 - edge) * 1.6, 0, 1)
    im = np.zeros((h, w, 4), np.float32)
    im[..., :3] = np.array((92, 15, 12)) * (1 - deep[..., None]) + np.array((44, 7, 8)) * deep[..., None]
    im[..., :3] += (field(rng, h, w, 7, 3)[..., None] - 0.5) * 18
    gloss = np.clip(field(rng, h, w, 22, 9) - 0.72, 0, 1) * 4 * deep      # 젖은 데가 번들거려요
    im[..., :3] += gloss[..., None] * np.array((92, 62, 60))
    im[..., 3] = nd.gaussian_filter(a, 0.7) * (222 - 60 * dark)
    return np.clip(im, 0, 255).astype(np.uint8)


def smear(rng):
    """피를 흘리며 기어간 길: 두 줄로 끌린 자국과 손자국"""
    h, w = 130, 260
    y, x = np.mgrid[0:h, 0:w].astype(np.float32)
    t = x / w
    mid = 14 + t * (h - 36) + 7 * np.sin(t * 6 + rng.random() * 6)
    a = np.zeros((h, w), np.float32)
    grit = field(rng, h, w, 13, 6, 3)
    for off, k in ((-5, 1.0), (4, 0.85)):
        a = np.maximum(a, np.clip(1.4 - np.abs(y - mid - off) / 3.6, 0, 1) * np.clip(grit * 2.6 - 0.75, 0, 1) * k * np.clip(1.25 - t, 0, 1))
    for i in range(5):                                # 바닥을 짚은 손
        cx = 24 + i * 46 + rng.normal(0, 4)
        cy = 14 + cx / w * (h - 36) + (13 if i % 2 else -11)
        a = np.maximum(a, np.clip(1.5 - np.hypot((x - cx) / 6.0, (y - cy) / 3.6), 0, 1) * np.clip(grit * 2, 0.2, 1))
        for f in range(4):
            a = np.maximum(a, np.clip(1.4 - np.hypot((x - cx - 8 - f % 2 * 2) / 4.4, (y - cy - (f - 1.5) * 2.7) / 1.0), 0, 1) * 0.9)
    im = np.zeros((h, w, 4), np.uint8)
    im[..., :3] = (78, 13, 11)
    im[..., 3] = np.clip(nd.gaussian_filter(a, 0.7) * 215, 0, 255)
    return im


def steps(rng):
    """피 묻은 신발 자국. 갈수록 옅어져요"""
    h, w = 120, 240
    y, x = np.mgrid[0:h, 0:w].astype(np.float32)
    a = np.zeros((h, w), np.float32)
    for i in range(8):
        cx, side = 16 + i * 29, (1 if i % 2 else -1)
        cy = 12 + cx / w * (h - 24) - side * 6
        u, v = (x - cx) + (y - cy), (y - cy) * 1.7 - (x - cx) * 0.85
        a = np.maximum(a, np.maximum(np.clip(1.5 - np.hypot(u / 7.0, v / 4.0), 0, 1), np.clip(1.5 - np.hypot((u + 13) / 3.6, v / 3.2), 0, 1)) * (1 - i / 9))
    a *= np.clip(field(rng, h, w, 5, 3) * 2.2 - 0.3, 0, 1)
    im = np.zeros((h, w, 4), np.uint8)
    im[..., :3] = (80, 14, 12)
    im[..., 3] = np.clip(nd.gaussian_filter(a, 0.6) * 225, 0, 255)
    return im


def scorch(rng):
    """차가 타고 난 자리: 새까만 땅과 재"""
    h, w = 170, 340
    y, x = np.mgrid[0:h, 0:w].astype(np.float32)
    r = np.hypot((x - w / 2) / (w * 0.4), (y - h / 2) / (h * 0.4)) + (field(rng, h, w, 40, 19, 8) - 0.5) * 0.85
    a = np.clip((1.06 - r) * 2.0, 0, 1)
    ash = np.clip(field(rng, h, w, 17, 7, 3) - 0.62, 0, 1) * 2.4
    im = np.zeros((h, w, 4), np.float32)
    im[..., :3] = np.array((19, 17, 16)) + ash[..., None] * np.array((74, 70, 66))
    im[..., 3] = a * 205
    return np.clip(im, 0, 255).astype(np.uint8)


def glass(rng):
    """흩어진 유리 조각과 플라스틱"""
    h, w = 110, 220
    im = Image.new("RGBA", (w, h))
    d = ImageDraw.Draw(im)
    for _ in range(210):
        t, far = rng.random() * 6.283, abs(rng.normal(0, 0.42))
        x, y, s = w / 2 + np.cos(t) * far * w * 0.46, h / 2 + np.sin(t) * far * h * 0.46, rng.uniform(1.0, 3.4)
        tone = [(196, 214, 218, 235), (150, 172, 180, 215), (228, 238, 240, 245), (38, 38, 40, 235), (150, 34, 28, 235)][int(rng.choice(5, p=[0.38, 0.27, 0.2, 0.11, 0.04]))]
        d.polygon([(x + rng.uniform(-s, s), y + rng.uniform(-s, s) * 0.6) for _ in range(3)], fill=tone)
    return np.asarray(im)


def oil(rng):
    """새어 나온 기름"""
    im = pool(rng, 200).astype(np.float32)
    v = field(rng, 100, 200, 14, 6)[..., None]
    im[..., :3] = np.array((22, 21, 24)) + np.clip(v - 0.6, 0, 1) * np.array((60, 72, 110))
    im[..., 3] *= 0.82
    return im.astype(np.uint8)


def skid(rng):
    """급하게 멈춘 바퀴 자국 (오른쪽 아래로)"""
    h, w = 170, 340
    y, x = np.mgrid[0:h, 0:w].astype(np.float32)
    t = x / w
    a = np.zeros((h, w), np.float32)
    tread = np.clip(field(rng, h, w, 9, 4, 2) * 1.8 - 0.2, 0, 1)
    for off in (-13, 13):
        mid = t * (h - 40) + 20 + off + 15 * np.sin(t * 2.6)
        a = np.maximum(a, np.clip(1.5 - np.abs(y - mid) / 4.4, 0, 1))
    im = np.zeros((h, w, 4), np.uint8)
    im[..., :3] = (20, 20, 21)
    im[..., 3] = np.clip(a * tread * np.sin(np.clip(t, 0, 1) * np.pi) ** 0.5 * 150, 0, 255)
    return im


def gore(rng):
    """벽에 남은 피: 튄 자국, 손으로 짚고 미끄러진 자국, 기대앉아 흘러내린 자국. 흰색으로 만들고 색은 게임에서 곱해요"""
    out = {}
    h, w = 150, 190
    y, x = np.mgrid[0:h, 0:w].astype(np.float32)
    a = np.clip(1.25 - np.hypot((x - 92) / 34, (y - 48) / 26) + (field(rng, h, w, 22, 11, 5) - 0.5) * 1.5, 0, 1)
    for _ in range(80):
        t, far = rng.random() * 6.283, rng.uniform(0.5, 1.9)
        cx, cy, s = 92 + np.cos(t) * 44 * far, 48 + np.sin(t) * 32 * far, rng.uniform(0.8, 4.2) / far ** 0.6
        a = np.maximum(a, np.clip(1.5 - np.hypot(x - cx, y - cy) / s, 0, 1))
    for _ in range(9):
        cx, top, long, s = rng.uniform(64, 120), rng.uniform(46, 66), rng.uniform(26, 84), rng.uniform(1.1, 2.4)
        a = np.maximum(a, np.clip(1.4 - np.abs(x - cx) / s, 0, 1) * (y > top) * np.clip((top + long - y) / 14, 0, 1))
    out["t_gush"] = white(nd.gaussian_filter(np.clip(a, 0, 1), 0.7) * 0.95)
    a = np.zeros((h, w), np.float32)
    grit = np.clip(field(rng, h, w, 9, 4) * 2.2 - 0.35, 0, 1)
    for cx, cy, long in ((52, 34, 62), (116, 22, 90)):
        a = np.maximum(a, np.clip(1.5 - np.hypot((x - cx) / 8.5, (y - cy) / 8.5), 0, 1))
        for f, (dx, up) in enumerate(((-9, 12), (-4, 18), (2, 19), (8, 15), (13, 3))):
            a = np.maximum(a, np.clip(1.5 - np.hypot((x - cx - dx) / 2.3, (y - cy + up) / 6.0), 0, 1))
            a = np.maximum(a, np.clip(1.3 - np.abs(x - cx - dx * 0.8 - (y - cy) * 0.06) / 2.6, 0, 1) * ((y > cy) & (y < cy + long)) * np.clip((cy + long - y) / long, 0, 1) * grit)
    out["t_hands"] = white(nd.gaussian_filter(np.clip(a, 0, 1), 0.7) * 0.92)
    a = np.clip(1.3 - np.abs(x - 90 - 8 * np.sin(y / 30)) / (13 + y * 0.09), 0, 1) * np.clip(field(rng, h, w, 12, 5) * 2.4 - 0.45, 0, 1) * np.clip(y / 18, 0, 1)
    out["t_slid"] = white(nd.gaussian_filter(np.clip(a, 0, 1), 0.8) * 0.9)
    return out


def all_of():
    rng = np.random.default_rng(54)
    out = {"t_" + k: word(v, 44 if k not in ("help", "sos") else 60, rng) for k, v in WORDS.items()}
    out.update(shapes(rng))
    for i in range(5):
        out[f"paper{i}"] = paper(rng, i)
    for i in range(3):
        out[f"nailed{i}"] = boards(rng, 3 + i % 2)
    out["shells"] = shells(rng)
    out["drag"] = drag(rng)
    rng = np.random.default_rng(74)      # 위의 것들이 그대로이게 따로 뽑아요
    for i, w in enumerate((130, 170, 210, 150)):
        out[f"pool{i}"] = pool(rng, w)
    for i in range(2):
        out[f"smear{i}"], out[f"scorch{i}"], out[f"glass{i}"] = smear(rng), scorch(rng), glass(rng)
    out["steps"], out["oil"], out["skid"] = steps(rng), oil(rng), skid(rng)
    out.update(gore(rng))
    return {k: (v, v.shape[1] / 2, v.shape[0] / 2, R) for k, v in out.items()}


if __name__ == "__main__":
    import sys
    got = all_of()
    sheet, x, y, tall = Image.new("RGB", (1300, 900), (142, 132, 120)), 6, 6, 0
    for k, (im, _, _, _) in got.items():
        if x + im.shape[1] > 1290:
            x, y, tall = 6, y + tall + 8, 0
        p = Image.fromarray(im)
        if k[:2] == "t_":
            p = Image.merge("RGBA", (*Image.new("RGB", p.size, (150, 30, 24)).split(), p.getchannel("A")))
        sheet.paste(p, (x, y), p)
        x, tall = x + im.shape[1] + 8, max(tall, im.shape[0])
    sheet.save(sys.argv[1])
