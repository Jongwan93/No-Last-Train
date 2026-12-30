"""켜질 때 나오는 로고: 회사 로고(assets/art/studio.png)와 Godot 로고(assets/art/godot.png)
쓰는 법: python tools/art/logo.py [key|train|peach|heron]
회사 이름은 Spare Key Games예요. 나머지는 그때 같이 그린 후보예요. 글꼴(OFL)과 Godot 로고(CC BY 4.0)는 내려받아요."""
import os, subprocess, sys, tempfile, urllib.request
from pathlib import Path
from PIL import Image

OUT = Path(__file__).resolve().parents[2] / "assets" / "art"
EDGE = os.environ.get("BROWSER_EXE", r"C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe")
FONTS = {"Jost": "jost/Jost%5Bwght%5D.ttf", "Fraunces": "fraunces/Fraunces%5BSOFT%2CWONK%2Copsz%2Cwght%5D.ttf",
         "Bagel": "bagelfatone/BagelFatOne-Regular.ttf", "Cormorant": "cormorantgaramond/CormorantGaramond%5Bwght%5D.ttf"}
GODOT = "https://godotengine.org/assets/press/logo_large_color_dark.svg"

TRAIN = '''<g>
<mask id="m"><rect x="-300" y="-300" width="600" height="300" fill="#fff"/><path d="M-74 2V-112Q-74 -156 -30 -156H30Q74 -156 74 -112V2Z" fill="#000"/></mask>
<circle r="206" cy="0" fill="#F0A94E" mask="url(#m)"/>
<path d="M-50 -66V-104Q-50 -130 -24 -130H24Q50 -130 50 -104V-66Z" fill="#F6E7C8"/>
<circle cx="-36" cy="-32" r="12" fill="#F6E7C8"/><circle cx="36" cy="-32" r="12" fill="#F6E7C8"/>
<rect x="-262" y="0" width="524" height="9" rx="4.5" fill="#F6E7C8"/>
<g stroke="#F6E7C8" stroke-linecap="round" fill="none"><path d="M-40 30L-92 118M40 30L92 118" stroke-width="10"/>
<path d="M-34 46H34" stroke-width="6"/><path d="M-46 72H46" stroke-width="8"/><path d="M-64 104H64" stroke-width="10"/></g></g>'''
PEACH = '''<g transform="translate(0,18)">
<g transform="rotate(-16 -120 -96)"><ellipse cx="0" cy="-152" rx="124" ry="30" fill="#C9CFD2"/><ellipse cx="0" cy="-154" rx="102" ry="21" fill="#E9EDEE"/><ellipse cx="0" cy="-154" rx="30" ry="9" fill="none" stroke="#9AA3A8" stroke-width="6"/></g>
<ellipse cx="0" cy="-62" rx="124" ry="32" fill="#8E979C"/><ellipse cx="0" cy="-58" rx="108" ry="24" fill="#5B2F22"/>
<clipPath id="p"><path d="M-300 -300H300V-58H108A108 24 0 0 1 -108 -58H-300Z"/></clipPath>
<g clip-path="url(#p)"><circle cx="12" cy="-68" r="78" fill="#FF9A6B"/><path d="M12 -146C-30 -130 -34 -70 -8 -20" stroke="#E8703F" stroke-width="7" fill="none" stroke-linecap="round"/><ellipse cx="50" cy="-102" rx="13" ry="20" transform="rotate(-30 50 -102)" fill="#FFC3A1"/></g>
<path d="M14 -144C20 -184 62 -196 92 -186C84 -158 50 -140 14 -144Z" fill="#6FAE6A"/>
<path d="M-124 -62A124 32 0 0 0 124 -62V96A124 32 0 0 1 -124 96Z" fill="#D5DADC"/>
<path d="M-124 -34A124 32 0 0 0 124 -34V72A124 32 0 0 1 -124 72Z" fill="#E4573D"/>
<path d="M-124 -14A124 32 0 0 0 124 -14V-4A124 32 0 0 1 -124 -4Z" fill="#FFE9CF"/><path d="M-124 48A124 32 0 0 0 124 48V58A124 32 0 0 1 -124 58Z" fill="#FFE9CF"/>
<path d="M0 78C-34 62 -34 34 -14 32C-4 31 0 40 0 40C0 40 4 31 14 32C34 34 34 62 0 78Z" fill="#FFE9CF"/></g>'''
KEY = '''<g transform="translate(7,6)">
<path fill-rule="evenodd" fill="#E9C46A" d="M-216 -14L-122 -106Q-112 -116 -102 -106L-8 -14Q0 -6 -10 -6H-24V26H190Q206 26 206 42V96Q206 104 198 104H176Q168 104 168 96V60H140V82Q140 90 132 90H112Q104 90 104 82V60H-24V84Q-24 98 -38 98H-186Q-200 98 -200 84V-6H-214Q-224 -6 -216 -14ZM-146 -6V48H-78V-6Z"/>
<rect x="-146" y="-6" width="68" height="54" fill="#FFF3CF"/><path d="M-112 -6V48M-146 21H-78" stroke="#E9C46A" stroke-width="7"/></g>'''
HERON = '''<g>
<circle cx="0" cy="-20" r="186" fill="#E8E4D4"/>
<path fill="#1F2A3A" d="M-150 -76L-66 -98C-54 -126 -14 -134 8 -112C26 -94 40 -84 58 -62C88 -26 104 18 122 66C98 60 84 58 70 58C46 74 14 76 -10 60C-38 42 -48 10 -42 -22C-40 -38 -44 -50 -58 -66C-62 -71 -66 -75 -70 -78Z"/>
<path d="M-8 -118C30 -130 66 -118 96 -92" stroke="#1F2A3A" stroke-width="5" fill="none" stroke-linecap="round"/>
<circle cx="-38" cy="-98" r="9" fill="#D8503F"/>
<path fill="#8FA0AE" d="M10 -34C44 -22 78 14 96 52C62 50 26 34 8 8C-2 -8 -2 -28 10 -34Z"/>
<path d="M22 66L18 166M18 166L-14 172M18 166L40 172" stroke="#1F2A3A" stroke-width="9" stroke-linecap="round" fill="none"/>
<path d="M44 62L60 96L30 112" stroke="#1F2A3A" stroke-width="8" stroke-linecap="round" stroke-linejoin="round" fill="none"/>
<g stroke="#7FA3B5" stroke-width="7" stroke-linecap="round"><path d="M-170 178H170"/><path d="M-110 200H-20M20 200H130"/><path d="M-40 222H60"/></g></g>'''

LOGOS = {
    "train": (TRAIN, '<text y="222" class="t" style="font:600 74px Jost;letter-spacing:13px" fill="#F6E7C8" dx="6">FIRST TRAIN</text><text y="276" class="t" style="font:500 27px Jost;letter-spacing:22px" fill="#F0A94E" dx="11">GAMES</text>'),
    "peach": (PEACH, '<text y="236" class="t" style="font:400 84px Bagel" fill="#FFB48C">canned peach</text><text y="284" class="t" style="font:500 26px Jost;letter-spacing:16px" fill="#FFE9CF" dx="8">GAMES</text>'),
    "key": (KEY, '<text y="194" class="t" style="font:600 92px Fraunces" fill="#F3E6C4">Spare Key</text><text y="248" class="t" style="font:500 26px Jost;letter-spacing:16px" fill="#E9C46A" dx="8">GAMES</text>'),
    "heron": (HERON, '<text y="306" class="t" style="font:600 80px Cormorant;letter-spacing:12px" fill="#E8E4D4" dx="6">NIGHT HERON</text><text y="352" class="t" style="font:500 24px Jost;letter-spacing:16px" fill="#7FA3B5" dx="8">GAMES</text>'),
}


def fetch(url, to):
    ask = urllib.request.Request(url, headers={"User-Agent": "Mozilla/5.0"})
    to.write_bytes(urllib.request.urlopen(ask, timeout=60).read())


def shoot(tmp, name, body, w, h):
    """svg를 두 배 크기의 투명한 그림으로 찍고, 빈 가장자리를 잘라요"""
    page, png = tmp / (name + ".html"), tmp / (name + ".png")
    page.write_text("<meta charset=utf8><style>*{margin:0}body{overflow:hidden}.t{text-anchor:middle}</style>" + body, encoding="utf8")
    subprocess.run([EDGE, "--headless", "--disable-gpu", f"--user-data-dir={tmp / 'edge'}", "--allow-file-access-from-files",
                    "--hide-scrollbars", "--default-background-color=00000000", "--force-device-scale-factor=2",
                    "--virtual-time-budget=4000", f"--window-size={w},{h}", f"--screenshot={png}", page.as_uri()],
                   check=True, timeout=100, stderr=subprocess.DEVNULL)
    im = Image.open(png).convert("RGBA")
    im.crop(im.getchannel("A").getbbox()).save(OUT / (name + ".png"))
    print(name, Image.open(OUT / (name + ".png")).size)


def main():
    mark, words = LOGOS[sys.argv[1] if len(sys.argv) > 1 else "key"]
    with tempfile.TemporaryDirectory(ignore_cleanup_errors=True) as d:
        tmp = Path(d)
        css = ""
        for n, path in FONTS.items():
            if n in words:
                fetch("https://raw.githubusercontent.com/google/fonts/main/ofl/" + path, tmp / (n + ".ttf"))
                css += f"@font-face{{font-family:{n};src:url({n}.ttf);font-weight:100 900}}"
        shoot(tmp, "studio", f'<style>{css}</style><svg width="960" height="760"><g transform="translate(480,340)">'
              f'<g transform="translate(0,-50)">{mark}</g>{words}</g></svg>', 960, 760)
        fetch(GODOT, tmp / "godot.svg")
        shoot(tmp, "godot", '<img src="godot.svg" width="1024">', 1024, 500)


main()
