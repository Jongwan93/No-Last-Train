class_name Interiors
extends RefCounted
## 업종마다 다른 건물 안: 방을 나누는 모양(PLANS), 방의 바닥과 벽과 조명(LOOKS), 가구를 줄 세우는 법(FIT).
## 새 업종을 꾸미려면 PLANS에 한 줄, 방마다 ROOM_LOOK과 FIT에 한 줄씩 더하면 돼요.
## 벽 그림은 tools/art/interiors.py, 가구 그림은 tools/art/interior_props.gd에 있어요.

## 평면. shape:
##   "spine"  계단과 승강기가 있는 복도에서 통로가 뻗고, 통로 양옆에 방이 늘어서요 (노래방, 학원, 병원)
##   "open"   넓은 홀 하나에, 끝 쪽만 주방이나 창고 (피씨방, 식당, 마트). core = 홀 앞에 공용 복도를 둬요 (상가의 위층)
## hall = 홀이나 통로에 놓을 것, rooms = 나머지 방들, bw·bd = 방 하나의 알맞은 폭과 깊이
const PLANS := {
	"karaoke": [{"shape": "spine", "bw": 4, "bd": 3, "hall": "karalobby", "rooms": ["booth", "booth", "party", "booth"]}],
	"hostess": [{"shape": "spine", "bw": 5, "bd": 4, "hall": "viplobby", "rooms": ["viproom"]}],
	"pcbang": [{"shape": "open", "hall": "pcroom", "rooms": ["storage", "bath"]}],
	"bar": [{"shape": "open", "hall": "pubroom", "rooms": ["cookroom", "bath"]}],
	"convenience": [{"shape": "open", "hall": "convroom", "rooms": ["storage"]}],
	"bookstore": [{"shape": "open", "hall": "bookhall", "rooms": ["storage"]}],
	"cafe": [{"shape": "open", "hall": "cafehall", "rooms": ["cookroom", "bath"]}],
	"laundromat": [{"shape": "open", "hall": "washhall", "rooms": ["storage"]}],
	"barber": [{"shape": "open", "hall": "barberhall", "rooms": ["storage", "bath"]}],
	"drugstore": [{"shape": "open", "hall": "drughall", "rooms": ["storage"]}],
	"herbshop": [{"shape": "open", "hall": "herbhall", "rooms": ["storage"]}],
	"restaurant": [{"shape": "open", "hall": "eatroom", "rooms": ["cookroom", "bath"]}],
	"chinese": [{"shape": "open", "hall": "chinaroom", "rooms": ["cookroom", "bath"]}],
	"bbq": [{"shape": "open", "hall": "grillroom", "rooms": ["cookroom", "bath"]}],
	"grocer": [{"shape": "open", "hall": "market", "rooms": ["storage"]}],
	"shop": [{"shape": "open", "hall": "shop", "rooms": ["storage"]}, {"shape": "open", "hall": "fashion", "rooms": ["storage"]}],
	"academy": [{"shape": "spine", "bw": 6, "bd": 6, "hall": "waitlobby", "rooms": ["classroom", "classroom", "staffroom"]}],
	"school": [{"shape": "spine", "bw": 7, "bd": 6, "hall": "schoolhall", "rooms": ["classroom", "classroom", "staffroom", "classroom", "infirmary", "bath"]}],
	"mall": [{"shape": "spine", "bw": 6, "bd": 6, "hall": "malllobby", "rooms": ["convroom", "cafehall", "fashion", "pharmacy", "eatroom", "bookhall"]}],
	"clinic": [{"shape": "spine", "bw": 5, "bd": 4, "hall": "waiting", "rooms": ["clinic", "pharmacy", "clinic", "staffroom"]}],
	"department": [{"shape": "open", "hall": "deptfirst", "rooms": ["storage", "bath"]}, {"shape": "open", "hall": "fashion", "rooms": ["storage", "bath"]},
		{"shape": "open", "hall": "bagroom", "rooms": ["storage", "bath"]}, {"shape": "open", "hall": "foodcourt", "rooms": ["cookroom", "bath"]}],
	"hotel": [{"shape": "open", "hall": "hotellobby", "rooms": ["staffroom", "cookroom"]}],
	"castle": [{"shape": "open", "hall": "castlehall", "rooms": ["relics"]}],
	"motel": [{"shape": "open", "hall": "motellobby", "rooms": ["staffroom", "storage"]}],
	"hospital": [{"shape": "spine", "bw": 6, "bd": 5, "hall": "waiting", "rooms": ["clinic", "pharmacy", "scanroom", "clinic", "ward", "bath"]},
		{"shape": "spine", "bw": 6, "bd": 6, "hall": "nurse", "rooms": ["ward", "ward", "surgery", "ward", "clinic", "bath"]}],
	# 대학병원 (places.gd의 univ_a ~ univ_d). 층마다 하는 일이 달라요
	"unimain": [{"shape": "spine", "bw": 7, "bd": 6, "hall": "waiting", "rooms": ["clinic", "pharmacy", "clinic", "cafehall", "clinic", "convroom", "scanroom", "clinic", "bath"]},
		{"shape": "spine", "bw": 7, "bd": 6, "hall": "nurse", "rooms": ["clinic", "scanroom", "clinic", "surgery", "staffroom", "clinic", "bath"]},
		{"shape": "spine", "bw": 7, "bd": 6, "hall": "nurse", "rooms": ["surgery", "icu", "surgery", "staffroom", "icu", "surgery", "bath"]},
		{"shape": "spine", "bw": 7, "bd": 6, "hall": "nurse", "rooms": ["ward", "ward", "clinic", "ward", "staffroom", "ward", "bath"]}],
	"uniward": [{"shape": "spine", "bw": 7, "bd": 6, "hall": "waiting", "rooms": ["clinic", "ward", "convroom", "ward", "staffroom", "clinic", "bath"]},
		{"shape": "spine", "bw": 7, "bd": 6, "hall": "nurse", "rooms": ["ward", "ward", "ward", "clinic", "ward", "staffroom", "bath"]}],
	"unicancer": [{"shape": "spine", "bw": 7, "bd": 6, "hall": "waiting", "rooms": ["scanroom", "clinic", "pharmacy", "clinic", "scanroom", "bath"]},
		{"shape": "spine", "bw": 7, "bd": 6, "hall": "nurse", "rooms": ["infusion", "clinic", "infusion", "scanroom", "ward", "staffroom", "bath"]}],
	"unier": [{"shape": "spine", "bw": 8, "bd": 7, "hall": "waiting", "rooms": ["erbay", "erbay", "surgery", "scanroom", "erbay", "pharmacy", "staffroom"]},
		{"shape": "spine", "bw": 7, "bd": 6, "hall": "nurse", "rooms": ["surgery", "icu", "staffroom", "surgery", "icu", "bath"]}],
	"unibirth": [{"shape": "spine", "bw": 7, "bd": 6, "hall": "waiting", "rooms": ["clinic", "pharmacy", "clinic", "scanroom", "convroom", "clinic", "bath"]},
		{"shape": "spine", "bw": 7, "bd": 6, "hall": "nurse", "rooms": ["delivery", "delivery", "staffroom", "delivery", "surgery", "ward", "bath"]},
		{"shape": "spine", "bw": 9, "bd": 10, "hall": "nurse", "rooms": ["nicu", "nicu", "nursery", "nicu", "familyroom", "nicu", "nicu", "nursery"]},
		{"shape": "spine", "bw": 9, "bd": 10, "hall": "nurse", "rooms": ["nursery", "nicu", "nursery", "nursery", "infirmary", "nursery", "nicu", "nursery"]},
		{"shape": "spine", "bw": 7, "bd": 6, "hall": "nurse", "rooms": ["familyroom", "ward", "familyroom", "staffroom", "familyroom", "ward", "bath"]}],
	"passage": [{"shape": "bare", "hall": "waiting", "rooms": []}],
	"office": [{"shape": "spine", "bw": 7, "bd": 5, "hall": "officelobby", "rooms": ["cubiclehall", "meeting", "cubiclehall", "staffroom", "bath"]},
		{"shape": "open", "core": true, "hall": "cubiclehall", "rooms": ["meeting", "bath"]}],
	"cellblock": [{"shape": "cells", "hall": "guardroom", "rooms": []}],
	"prisonhall": [{"shape": "spine", "bw": 4, "bd": 4, "hall": "policelobby", "rooms": ["armsroom", "cubiclehall", "infirmary", "staffroom"]}],
	"prisonmess": [{"shape": "open", "hall": "messhall", "rooms": ["cookroom", "storage"]}],
	"armyhq": [{"shape": "spine", "bw": 7, "bd": 6, "hall": "officelobby", "rooms": ["cubiclehall", "meeting", "armsroom", "cubiclehall", "staffroom", "bath"]}],
	"armyhall": [{"shape": "open", "hall": "policelobby", "rooms": ["armsroom", "bath"]}],
	"messhall": [{"shape": "open", "hall": "messhall", "rooms": ["cookroom", "storage"]}],
	"armypx": [{"shape": "open", "hall": "market", "rooms": ["storage", "bath"]}],
	"police": [{"shape": "spine", "bw": 6, "bd": 5, "hall": "policelobby", "rooms": ["cubiclehall", "armsroom", "cells", "cubiclehall", "armsroom"]}],
}

## 아래 몇 층만 가게인지. 그 위는 사무실이나 살림집이에요 (Buildings.TYPES의 upper)
const SHOP_FLOORS := {"laundromat": 1, "barber": 1, "drugstore": 1, "herbshop": 1, "shop": 1, "convenience": 1, "grocer": 1, "restaurant": 2, "chinese": 2, "bbq": 2, "bar": 2, "pcbang": 2, "cafe": 3, "hotel": 1, "motel": 1}

## 승강기가 있는 건물 → 몇 층부터
const LIFTS := {"unimain": 2, "uniward": 2, "unicancer": 2, "unier": 2, "unibirth": 2, "mall": 2, "department": 2, "hospital": 2, "hotel": 3, "motel": 4, "office": 4, "academy": 5, "apt_cement": 5, "apt_korea": 5, "karaoke": 5, "pcbang": 5}
## 비상 전기가 있어서 늘 움직이는 곳. 나머지는 셋에 하나가 멈춰 있어요
const LIFT_SURE: Array[String] = ["mall", "department", "hospital", "hotel", "unimain", "uniward", "unicancer", "unier", "unibirth"]

## 방의 생김새. floor = 바닥 무늬, tint = 바닥색, wall = 벽 그림, paint = 벽의 색, cap = 벽 윗면의 색
## trim = 낮은 벽 위에 두른 빛줄, glow = 바닥에 번지는 조명 색들, party = 조명이 돌아다녀요
const LOOKS := {
	"karaoke": {"floor": "floor_neon", "tint": "ffffff", "wall": "karaoke", "paint": "3a2a78", "cap": "17102e", "trim": "ff3ac0", "glow": ["ff2ab8", "2ac8ff", "ffd02a", "8a4aff", "4aff8a"], "party": true},
	"karahall": {"floor": "floor_gloss", "tint": "5a4a86", "wall": "karaoke", "paint": "2c2058", "cap": "17102e", "trim": "2ad0ff", "glow": ["8a3aff", "2ac8ff"]},
	"vip": {"floor": "floor_pattern", "tint": "8a2f4a", "wall": "vip", "paint": "4a1a3c", "cap": "1c0a16", "trim": "d2a545", "glow": ["ff4ab0", "ffb04a"]},
	"pc": {"floor": "floor_carpet", "tint": "3c4452", "wall": "pcroom", "paint": "2a2f38", "cap": "121418", "trim": "22b8ff", "glow": ["1f9aff", "7a3aff"]},
	"pub": {"floor": "floor_wood", "tint": "7a5438", "wall": "pub", "paint": "5a3a26", "cap": "20140c", "glow": ["ffa63a"]},
	"cafe": {"floor": "floor_wood", "tint": "d8b088", "wall": "cafe", "paint": "b8866a", "cap": "4a3526", "glow": ["ffc880"]},
	"wash": {"floor": "floor_checker", "tint": "a4ccd8", "wall": "bath", "paint": "d4e6ea", "cap": "4a7a8a", "glow": ["c8f0ff"]},
	"barber": {"floor": "floor_checker", "tint": "d8c8b8", "wall": "shop", "paint": "e8dcc8", "cap": "7a2f2a", "trim": "c83a30", "glow": ["ffe0b0"]},
	"drug": {"floor": "floor_vinyl", "tint": "e0ece8", "wall": "hosp", "paint": "eef6f2", "cap": "1f8a4c", "trim": "5ad08a", "glow": ["d8ffe8"]},
	"herb": {"floor": "floor_wood", "tint": "a87a50", "wall": "book", "paint": "8a6240", "cap": "33210f", "glow": ["ffc070"]},
	"conv": {"floor": "floor_marble", "tint": "f4f6f6", "wall": "conv", "paint": "eef0ef", "cap": "7a3fb0"},
	"market": {"floor": "floor_tile", "tint": "e2e6d6", "wall": "conv", "paint": "e6ecdc", "cap": "2f6e42"},
	"book": {"floor": "floor_wood", "tint": "b88a5c", "wall": "book", "paint": "7a5636", "cap": "33261a", "glow": ["ffd8a0"]},
	"eat": {"floor": "floor_small", "tint": "e8d0a8", "wall": "eat", "paint": "e4cfa4", "cap": "5a3c24"},
	"grill": {"floor": "floor_small", "tint": "8a7c6e", "wall": "grill", "paint": "6a4c38", "cap": "2a1c14", "glow": ["ff7a2a"]},
	"china": {"floor": "floor_checker", "tint": "c86a54", "wall": "china", "paint": "a02a20", "cap": "4a120e", "trim": "e0b04a", "glow": ["ff5a2a"]},
	"class": {"floor": "floor_wood", "tint": "d8bc90", "wall": "classroom", "paint": "d8dcc0", "cap": "6a6450"},
	"hosp": {"floor": "floor_vinyl", "tint": "cfe4e0", "wall": "hosp", "paint": "e4f0ee", "cap": "6a9a98"},
	"baby": {"floor": "floor_vinyl", "tint": "f0dcd0", "wall": "hosp", "paint": "f6e6d6", "cap": "c89a8a", "glow": ["ffe0b8"]},
	"dept": {"floor": "floor_marble", "tint": "f0e4d0", "wall": "dept", "paint": "eee6d6", "cap": "8a7450", "trim": "e8c884"},
	"hotel": {"floor": "floor_pattern", "tint": "a8443c", "wall": "hotel", "paint": "c8b48e", "cap": "4a2e1e", "glow": ["ffc070"]},
	"hotellobby": {"floor": "floor_marble", "tint": "e8d8b8", "wall": "lobby", "paint": "d8cdb8", "cap": "6a5438", "trim": "d2a545", "glow": ["ffd090"]},
	"motel": {"floor": "floor_pattern", "tint": "7a4a7c", "wall": "motel", "paint": "8a6a94", "cap": "33223a", "trim": "ff7ac0", "glow": ["ff6ab8"]},
	"lobby": {"floor": "floor_marble", "tint": "dcd8d0", "wall": "lobby", "paint": "d6cfc2", "cap": "55504a"},
	"office": {"floor": "floor_carpet", "tint": "9aa4ae", "wall": "office", "paint": "d2d6d8", "cap": "5a6268"},
	"bath": {"floor": "floor_small", "tint": "b8d4dc", "wall": "bath", "paint": "c0dae0", "cap": "4a7080"},
	"kitchen": {"floor": "floor_small", "tint": "d0d4d0", "wall": "kitchen", "paint": "e2e6e2", "cap": "6a7274"},
	"store": {"floor": "floor_bare", "tint": "a8a69e", "wall": "store", "paint": "a6a69e", "cap": "4a4a46"},
	# 공장: 칠한 콘크리트 바닥, 티 없는 청정실, 노란 불만 켜는 방
	"works": {"floor": "floor_bare", "tint": "8f9a94", "wall": "store", "paint": "b4bab4", "cap": "4a5450", "trim": "d8a02a"},
	"heat": {"floor": "floor_bare", "tint": "7a6e66", "wall": "store", "paint": "8a7e74", "cap": "3a302a", "trim": "d8682a", "glow": ["ff7a2a"]},
	"clean": {"floor": "floor_vinyl", "tint": "e2ecee", "wall": "", "paint": "eef4f5", "cap": "8fa4ac", "trim": "4aa8e0"},
	"yellow": {"floor": "floor_vinyl", "tint": "f0dc9a", "wall": "", "paint": "f2e2a8", "cap": "a8925a", "trim": "f0c040", "glow": ["ffd040"]},
	"royal": {"floor": "floor_marble", "tint": "efe4cc", "wall": "hotel", "paint": "e8dcc4", "cap": "6a5438", "trim": "d2a545", "glow": ["ffd890"]},
	"royalbed": {"floor": "floor_pattern", "tint": "4a6a94", "wall": "hotel", "paint": "dfd4bc", "cap": "6a5438", "trim": "d2a545", "glow": ["ffc880"]},
	"casino": {"floor": "floor_pattern", "tint": "9a2438", "wall": "lobby", "paint": "6a1e30", "cap": "2a0a12", "trim": "f0c040", "glow": ["ffd040", "ff3a6a", "3ac8ff"], "party": true},
	"jail": {"floor": "floor_bare", "tint": "9a9f98", "wall": "store", "paint": "98a096", "cap": "3c4440"},
	"trailer": {"floor": "floor_wood", "tint": "b08e66", "wall": "", "paint": "c6cab0", "cap": "474c34", "glow": ["ffd8a0"]},
	# 살림집. 벽 그림이 따로 없으면 민벽에 색만 입혀요
	"sleep": {"floor": "floor_carpet", "tint": "b9a68e", "wall": "", "paint": "d9d2c4", "cap": "6e6254"},
	"bowl": {"floor": "floor_neon", "tint": "5a4a86", "wall": "lobby", "paint": "3a3a6a", "cap": "1c1c34", "trim": "f0a040", "glow": ["ffb060", "8a7aff"]},
	"shack": {"floor": "floor_wood", "tint": "655240", "wall": "", "paint": "7d6d55", "cap": "332a20"},      # 허름한 집 (lab.gd)
	"den": {"floor": "floor_wood", "tint": "b98f62", "wall": "", "paint": "e2d9c6", "cap": "6e5a46"},
	"homekit": {"floor": "floor_tile", "tint": "d9d2c2", "wall": "", "paint": "e6e2d2", "cap": "6e6a5c"},
	"shop": {"floor": "floor_tile", "tint": "e4dccc", "wall": "shop", "paint": "ece6da", "cap": "5a564e"},
}

## 방 종류 → 생김새
const ROOM_LOOK := {
	"shack": "shack", "trailerroom": "trailer", "trailerbath": "bath", "bowlhall": "bowl", "pinroom": "store",
	"thronehall": "royal", "castlehall": "royal", "banquet": "royal", "relics": "royal", "royalroom": "royalbed", "casinohall": "casino", "booth": "karaoke", "party": "karaoke", "karalobby": "karahall", "viproom": "vip", "viplobby": "vip", "pcroom": "pc", "pubroom": "pub", "cafehall": "cafe",
	"washhall": "wash", "barberhall": "barber", "drughall": "drug", "herbhall": "herb", "convroom": "conv", "market": "market", "bookhall": "book", "eatroom": "eat", "foodcourt": "eat", "grillroom": "grill", "chinaroom": "china", "classroom": "class", "schoolhall": "class", "waitlobby": "class",
	"waiting": "hosp", "nurse": "hosp", "ward": "hosp", "clinic": "hosp", "pharmacy": "hosp", "scanroom": "hosp", "surgery": "hosp", "infirmary": "hosp", "icu": "hosp", "erbay": "hosp", "infusion": "hosp",
	"nicu": "baby", "nursery": "baby", "familyroom": "baby", "delivery": "baby",
	"deptfirst": "dept", "bagroom": "dept", "fashion": "shop", "shop": "shop", "gallery": "dept", "hotellobby": "hotellobby", "motellobby": "motel",
	"hotelroom": "hotel", "hotellounge": "hotel", "motelroom": "motel", "motellounge": "motel", "suitebath": "bath", "bath": "bath", "cookroom": "kitchen",
	"bedroom": "sleep", "kidroom": "sleep", "dressing": "sleep", "living": "den", "studio": "den", "oneroom": "den", "dining": "den", "kitchen": "homekit", "laundry": "bath", "restroom": "bath",
	"guardroom": "jail", "cellhall": "jail", "cell": "jail", "cellfar": "jail", "messhall": "jail",
	"storage": "store", "armsroom": "store", "cells": "store", "malllobby": "lobby", "officelobby": "lobby", "policelobby": "lobby",
	"linehall": "works", "linehalf": "works", "rawstore": "store", "goodstore": "store", "boilerroom": "heat", "subfab": "works", "cleanhall": "clean", "yellowbay": "yellow", "gownroom": "clean",
	"ctrlroom": "office", "bigcontrol": "office", "lockerroom": "bath", "eathall": "eat", "worklobby": "lobby",
	"cubiclehall": "office", "meeting": "office", "staffroom": "office", "office": "office",
}
## 건물 종류 → 복도와 문간의 생김새 (없으면 예전처럼 건물 색으로)
const BASE_LOOK := {
	"laundromat": "wash", "barber": "barber", "drugstore": "drug", "herbshop": "herb", "karaoke": "karahall", "hostess": "vip", "pcbang": "pc", "bar": "pub", "cafe": "cafe", "convenience": "conv", "grocer": "market", "bookstore": "book", "restaurant": "eat",
	"bbq": "grill", "chinese": "china", "academy": "class", "school": "class", "hospital": "hosp", "unimain": "hosp", "uniward": "hosp", "unicancer": "hosp", "unier": "hosp", "unibirth": "baby", "passage": "hosp", "mall": "lobby", "department": "dept", "hotel": "hotel", "motel": "motel", "castle": "royal",
	"office": "office", "police": "lobby", "prisonhall": "lobby", "cellblock": "jail", "prisonmess": "jail", "armyhq": "office", "carrier": "store", "armyhall": "lobby", "messhall": "jail", "armypx": "market", "prisonwork": "store", "shop": "shop", "warehouse": "store", "depot": "store", "factory": "works", "ramenworks": "works", "drinkworks": "works", "canworks": "works", "carworks": "works", "clothworks": "works", "woodworks": "works", "tvworks": "works", "steelworks": "heat", "pillworks": "clean", "partworks": "works", "chipworks": "clean", "powerhall": "works", "chipoffice": "lobby", "refinery": "lobby", "garage": "store", "museum": "dept", "terminal": "lobby",
}

## 가구 놓는 차례. 자리가 없거나 문을 막으면 알아서 건너뛰어요.
##   ["line", 벽 "N"|"W"|"S"|"E", [가구...], 몇 개까지 (0 = 끝까지)]   벽을 따라 이어 놓기
##   ["mid", 벽, 가구]                       벽 한가운데 하나
##   ["door", 가구, 몇 개]                   문 가까이 (계산대)
##   ["center", 가구]                        방 한가운데 하나
##   ["grid", [가구...], 가로 칸, 세로 칸, 벽에서 띄울 칸, 방향]   바둑판으로
##   ["pairs", 가구]                         등을 맞댄 두 줄씩, 사이에 통로 (피씨방, 사무실)
##   ["set", 왼쪽, 가운데, 오른쪽, 가로 칸, 세로 칸]   탁자를 사이에 두고 마주 보는 자리 (로비, 카페)
##   ["rows", [가구...], 줄 사이]            길게 이은 줄, 사이에 통로 (마트 진열대)
const FIT := {
	"booth": [["mid", "N", "singscreen"], ["line", "W", ["neonsofa"], 0], ["center", "songtable"], ["line", "S", ["neonsofa"], 0]],
	"party": [["mid", "N", "singscreen"], ["line", "W", ["neonsofa"], 0], ["line", "S", ["neonsofa"], 0], ["grid", ["songtable"], 2, 2, 1, 0]],
	"karalobby": [["door", "snackbar", 2], ["line", "W", ["drinkmachine", "neonsofa", "neonsofa"], 3], ["mid", "E", "plant"]],
	"viproom": [["mid", "N", "singscreen"], ["line", "W", ["vipsofa"], 0], ["line", "S", ["vipsofa"], 0], ["mid", "E", "bar"], ["grid", ["viptable"], 2, 2, 1, 0]],
	"viplobby": [["door", "reception", 2], ["line", "W", ["plant", "vipsofa", "vipsofa", "bar"], 4], ["set", "vipsofa", "viptable", "vipsofa", 5, 3]],
	"pcroom": [["door", "snackbar", 3], ["line", "N", ["drinkmachine", "cooler", "opencase"], 3], ["pairs", "gamepc"], ["line", "S", ["gamepc"], 0], ["line", "W", ["gamepc"], 0]],
	"pubroom": [["line", "N", ["bar"], 5], ["line", "W", ["beerbar"], 4], ["door", "register", 1], ["grid", ["dinetable"], 2, 2, 2, 0], ["line", "S", ["vipsofa", "plant"], 4]],
	"washhall": [["line", "N", ["washer", "washer", "washer", "dryer"], 0], ["line", "W", ["dryer", "dryer", "washer"], 6], ["grid", ["foldtable"], 3, 3, 2, 0], ["line", "S", ["bench", "drinkmachine", "bench"], 5], ["mid", "E", "sink"]],
	"barberhall": [["door", "register", 1], ["line", "N", ["barberchair"], 0], ["line", "W", ["barberchair", "sink", "barberchair"], 5], ["line", "S", ["loungesofa", "magazines", "loungesofa"], 5], ["mid", "E", "plant"]],
	"drughall": [["door", "register", 1], ["line", "N", ["drugshelf", "drugshelf", "drugdesk", "drugshelf"], 0], ["line", "W", ["drugshelf", "firstaid", "drugshelf"], 6], ["rows", ["gondola"], 3], ["line", "S", ["bench", "plant", "bench"], 4], ["mid", "E", "cooler"]],
	"herbhall": [["door", "register", 1], ["line", "N", ["herbwall"], 0], ["line", "W", ["herbwall", "herbwall", "herbtable"], 6], ["grid", ["herbtable"], 3, 3, 2, 0], ["line", "S", ["bench", "plant"], 3]],
	"cafehall": [["line", "N", ["coffeebar", "coffeebar", "opencase", "register"], 4], ["line", "W", ["loungesofa", "plant"], 5], ["grid", ["cafetable"], 2, 2, 2, 0], ["mid", "S", "bookshelf"], ["mid", "E", "plant"]],
	"convroom": [["door", "register", 2], ["line", "N", ["opencase"], 0], ["line", "W", ["cooler", "cooler", "cooler", "drinkmachine"], 5], ["rows", ["gondola"], 2], ["line", "S", ["icebox", "magazines", "icebox"], 3], ["mid", "E", "coffeebar"]],
	"market": [["door", "register", 2], ["line", "N", ["opencase"], 0], ["line", "W", ["cooler", "icebox"], 6], ["rows", ["gondola"], 2], ["line", "E", ["crates", "shelf"], 4]],
	"shop": [["door", "register", 1], ["line", "N", ["shelf"], 0], ["line", "W", ["shelf", "shelf", "cooler"], 6], ["rows", ["gondola"], 3], ["mid", "E", "plant"]],
	"bookhall": [["door", "register", 1], ["line", "N", ["bookshelf"], 0], ["line", "W", ["bookshelf"], 0], ["rows", ["bookisland", "bookisland", "bookshelf"], 2], ["line", "S", ["magazines", "bench"], 5]],
	"eatroom": [["door", "register", 1], ["line", "N", ["cooler", "drinkmachine", "plant"], 3], ["grid", ["dinetable"], 2, 2, 1, 0]],
	"foodcourt": [["line", "N", ["snackbar", "coffeebar", "register", "opencase", "cookline", "register"], 0], ["grid", ["dinetable"], 2, 2, 2, 0], ["line", "W", ["plant", "drinkmachine", "bench"], 6]],
	"chinaroom": [["door", "register", 1], ["line", "N", ["plant", "bar", "cooler"], 3], ["grid", ["roundtable"], 2, 2, 1, 0]],
	"grillroom": [["door", "register", 1], ["line", "N", ["cooler", "drinkmachine"], 2], ["grid", ["bbqtable"], 2, 2, 1, 0]],
	"storage": [["line", "N", ["rack"], 0], ["line", "W", ["rack", "crates"], 5], ["rows", ["rack", "crates"], 3], ["line", "S", ["crates"], 2]],
	"cookroom": [["line", "N", ["cookline"], 3], ["line", "W", ["fridge", "cookline", "sink", "counter"], 0], ["line", "E", ["counter", "fridge"], 3], ["center", "counter"]],
	"classroom": [["mid", "N", "blackboard"], ["grid", ["schooldesk"], 1, 2, 0, 0, 3], ["line", "W", ["lectern"], 1], ["line", "S", ["locker", "bookshelf"], 3]],
	"schoolhall": [["line", "W", ["locker"], 6], ["line", "E", ["locker", "locker", "bench"], 6], ["mid", "S", "drinkmachine"]],
	"waitlobby": [["door", "reception", 2], ["line", "W", ["loungesofa", "bookshelf", "drinkmachine", "plant"], 5]],
	"waiting": [["door", "reception", 2], ["line", "W", ["drinkmachine", "plant"], 2], ["grid", ["bench"], 1, 2, 1, 0]],
	"nurse": [["line", "W", ["reception", "reception", "medcart", "cabinet"], 4], ["mid", "S", "plant"], ["line", "E", ["bench"], 2]],
	"ward": [["line", "N", ["curtainbed", "medcart"], 0], ["line", "S", ["curtainbed", "medcart"], 0], ["mid", "W", "tv"], ["mid", "E", "sink"], ["pairs", "curtainbed"]],
	"clinic": [["line", "N", ["desk", "firstaid", "cabinet"], 3], ["line", "W", ["curtainbed", "medcart"], 2], ["mid", "S", "bench"], ["mid", "E", "sink"], ["grid", ["medbed", "medcart"], 3, 3, 3, 0]],
	"scanroom": [["mid", "N", "scanner"], ["line", "W", ["cabinet", "desk"], 2], ["mid", "E", "medcart"], ["line", "S", ["bench", "plant"], 3], ["center", "medbed"]],
	"surgery": [["center", "medbed"], ["line", "N", ["firstaid", "medcart", "sink", "firstaid"], 4], ["line", "W", ["medcart", "scanner"], 2], ["mid", "S", "cabinet"]],
	"icu": [["line", "N", ["medbed", "medcart"], 0], ["line", "S", ["medbed", "medcart"], 0], ["mid", "W", "cabinet"], ["mid", "E", "sink"], ["center", "cubicle"]],
	"erbay": [["line", "N", ["curtainbed", "medcart", "curtainbed"], 0], ["line", "S", ["curtainbed", "curtainbed", "medcart"], 0], ["mid", "W", "firstaid"], ["pairs", "medbed"]],
	"infusion": [["line", "N", ["loungesofa", "medcart"], 0], ["line", "S", ["loungesofa", "medcart"], 0], ["mid", "W", "tv"], ["mid", "E", "sink"], ["grid", ["loungesofa"], 2, 2, 2, 0]],
	"delivery": [["center", "medbed"], ["line", "N", ["medcart", "crib", "firstaid"], 3], ["mid", "W", "sink"], ["mid", "S", "loungesofa"]],
	"nicu": [["line", "N", ["incubator"], 0], ["line", "S", ["incubator"], 0], ["mid", "W", "cabinet"], ["mid", "E", "medcart"], ["grid", ["incubator", "incubator", "medcart"], 2, 2, 2, 0]],
	"nursery": [["grid", ["crib"], 1, 2, 1, 0], ["line", "W", ["sink", "cabinet"], 2], ["mid", "E", "loungesofa"]],
	"familyroom": [["line", "N", ["curtainbed", "crib", "loungesofa"], 0], ["line", "S", ["curtainbed", "crib", "medcart"], 0], ["mid", "W", "tv"], ["mid", "E", "sink"]],
	"guardroom": [["mid", "S", "cellpanel"], ["line", "W", ["locker", "desk", "gunrack"], 3], ["mid", "E", "bench"], ["mid", "E", "cabinet"]],
	"cellhall": [],
	"cell": [["line", "N", ["bunk", "sink", "toilet"], 0]],
	"cellfar": [["line", "S", ["bunk", "sink", "toilet"], 0]],
	"messhall": [["door", "drinkmachine", 1], ["line", "W", ["bench"], 0], ["rows", ["dinetable"], 2]],
	"living": [["mid", "N", "tv"], ["mid", "S", "sofa"], ["center", "table"], ["mid", "W", "bookshelf"], ["mid", "E", "sofa"]],
	"kitchen": [["line", "N", ["fridge", "stove", "counter", "counter"], 4], ["center", "dinetable"], ["mid", "W", "counter"]],
	"bedroom": [["mid", "N", "bed"], ["line", "W", ["wardrobe", "bookshelf"], 2], ["mid", "E", "desk"], ["mid", "S", "wardrobe"]],
	"bath": [["line", "N", ["bathtub", "toilet", "sink"], 3]],
	"restroom": [["loo"]],
	"dining": [["center", "dinetable"], ["mid", "N", "bookshelf"], ["mid", "W", "plant"], ["mid", "E", "bookshelf"]],
	"laundry": [["line", "N", ["washer", "dryer"], 2], ["mid", "W", "rack"], ["mid", "S", "foldtable"]],
	"dressing": [["line", "N", ["wardrobe", "clothesrack"], 0], ["line", "W", ["clothesrack", "wardrobe"], 2]],
	"kidroom": [["mid", "N", "bed"], ["line", "W", ["schooldesk", "bookshelf"], 2], ["mid", "E", "wardrobe"], ["mid", "S", "shelf"]],
	"studio": [["line", "N", ["fridge", "stove", "counter"], 3], ["mid", "S", "sofa"], ["mid", "W", "tv"], ["center", "dinetable"], ["mid", "E", "bookshelf"]],
	"oneroom": [["mid", "N", "bed"], ["line", "W", ["fridge", "stove"], 2], ["center", "table"], ["mid", "E", "wardrobe"], ["mid", "S", "tv"]],
	"office": [["mid", "N", "desk"], ["line", "W", ["bookshelf", "cabinet", "desk"], 3], ["mid", "E", "cabinet"], ["mid", "S", "plant"]],
	"infirmary": [["line", "N", ["curtainbed"], 3], ["line", "W", ["firstaid", "desk"], 2], ["mid", "E", "sink"]],
	"pharmacy": [["door", "register", 1], ["line", "N", ["firstaid"], 0], ["line", "W", ["firstaid", "cooler"], 4], ["rows", ["gondola"], 3], ["mid", "S", "bench"]],
	"fashion": [["door", "register", 1], ["line", "N", ["clothesrack", "clothesrack", "mannequin"], 0], ["line", "W", ["fitting", "fitting", "bagshelf", "clothesrack"], 6], ["grid", ["clothesrack", "mannequin", "clothesrack"], 2, 2, 2, 0], ["mid", "S", "plant"]],
	"deptfirst": [["line", "N", ["bagshelf"], 0], ["line", "W", ["bagshelf", "bagshelf", "plant"], 0], ["grid", ["cosmetics", "cosmetics", "display"], 2, 3, 2, 0], ["line", "S", ["mannequin", "plant"], 6], ["door", "reception", 1]],
	"bagroom": [["door", "register", 1], ["line", "N", ["bagshelf", "bagshelf", "mannequin"], 0], ["line", "W", ["bagshelf", "loungesofa"], 0], ["grid", ["display", "mannequin", "display", "bagshelf", "display"], 3, 2, 2, 0]],
	"hotellobby": [["door", "luggage", 1], ["line", "N", ["reception", "reception", "reception", "plant"], 4], ["line", "W", ["plant", "bench"], 4], ["set", "loungesofa", "cafetable", "loungesofa", 5, 3], ["line", "S", ["plant", "bookshelf"], 3]],
	"motellobby": [["door", "reception", 2], ["line", "W", ["drinkmachine", "vipsofa", "vipsofa", "plant"], 4], ["mid", "E", "icebox"], ["set", "vipsofa", "cafetable", "vipsofa", 5, 4]],
	"thronehall": [], "bowlhall": [],
	"lockerroom": [["line", "N", ["locker"], 0], ["line", "W", ["locker", "bench"], 5], ["rows", ["bench"], 3]],
	"pinroom": [["line", "N", ["rack", "crates", "rack", "locker"], 3]],
	"castlehall": [["line", "N", ["armor", "plant"], 6], ["line", "S", ["armor", "bench"], 6]],
	"banquet": [["line", "N", ["bar", "bar", "cabinet"], 4], ["rows", ["dinetable"], 3], ["line", "W", ["armor", "plant"], 4], ["mid", "E", "coffeebar"]],
	"relics": [["line", "N", ["display"], 0], ["line", "W", ["armor", "display"], 6], ["grid", ["display", "armor"], 3, 3, 2, 0], ["line", "S", ["bench", "plant"], 4]],
	"royalroom": [["mid", "N", "hotelbed"], ["line", "W", ["wardrobe", "wardrobe", "armor"], 3], ["center", "cafetable"], ["mid", "E", "desk"], ["line", "S", ["loungesofa", "bookshelf", "plant"], 3]],
	"hotelroom": [["mid", "N", "hotelbed"], ["mid", "W", "wardrobe"], ["mid", "S", "tv"], ["mid", "E", "plant"]],
	"hotellounge": [["mid", "N", "tv"], ["line", "W", ["loungesofa", "loungesofa"], 2], ["center", "cafetable"], ["line", "S", ["desk", "fridge", "plant"], 3], ["mid", "E", "luggage"]],
	"motelroom": [["mid", "N", "hotelbed"], ["mid", "W", "wardrobe"], ["mid", "S", "tv"]],
	"motellounge": [["line", "N", ["gamepc", "gamepc"], 2], ["line", "W", ["vipsofa", "fridge"], 2], ["center", "songtable"], ["mid", "S", "tv"]],
	"suitebath": [["mid", "N", "bathtub"], ["line", "W", ["toilet", "sink"], 2], ["line", "S", ["toilet", "sink"], 2]],
	"malllobby": [["line", "W", ["plant", "bench", "drinkmachine"], 4], ["line", "E", ["bench", "plant"], 3]],
	"officelobby": [["door", "reception", 2], ["line", "W", ["loungesofa", "plant", "drinkmachine"], 4], ["mid", "E", "plant"]],
	"policelobby": [["door", "reception", 2], ["line", "W", ["bench", "bench", "cabinet"], 3]],
	"cubiclehall": [["line", "N", ["cabinet", "cabinet", "plant", "bookshelf"], 0], ["pairs", "cubicle"], ["line", "W", ["drinkmachine", "plant", "cabinet"], 3], ["line", "S", ["cubicle"], 0]],
	"meeting": [["mid", "N", "tv"], ["rows", ["table"], 3], ["mid", "W", "bookshelf"], ["mid", "E", "plant"]],
	"staffroom": [["line", "N", ["cubicle"], 0], ["line", "W", ["cabinet", "locker"], 3], ["mid", "S", "loungesofa"], ["mid", "E", "drinkmachine"]],
}

## 같은 방을 다르게 꾸미는 법. FIT에 적힌 것까지 셈해서 하나를 골라요
const FIT_MORE := {
	"living": [
		[["mid", "W", "tv"], ["mid", "E", "sofa"], ["center", "table"], ["mid", "N", "bookshelf"], ["mid", "S", "loungesofa"]],
		[["mid", "S", "tv"], ["line", "N", ["sofa", "sofa", "plant"], 3], ["center", "table"], ["mid", "W", "bookshelf"], ["mid", "E", "plant"]]],
	"kitchen": [
		[["line", "W", ["fridge", "counter", "stove", "counter"], 4], ["center", "dinetable"], ["mid", "S", "bookshelf"]],
		[["line", "E", ["counter", "stove", "counter"], 3], ["mid", "N", "fridge"], ["center", "dinetable"], ["mid", "S", "counter"]]],
	"bedroom": [
		[["mid", "W", "bed"], ["line", "N", ["wardrobe", "bookshelf"], 2], ["mid", "S", "desk"]],
		[["mid", "N", "hotelbed"], ["line", "E", ["wardrobe", "wardrobe"], 2], ["mid", "S", "tv"], ["mid", "W", "desk"]],
		[["mid", "E", "bed"], ["line", "S", ["desk", "bookshelf"], 2], ["mid", "W", "wardrobe"], ["mid", "N", "plant"]]],
	"dining": [[["center", "roundtable"], ["line", "W", ["bookshelf", "counter"], 2], ["mid", "S", "plant"]]],
	"laundry": [[["line", "W", ["washer", "dryer", "rack"], 3]]],
	"kidroom": [[["mid", "W", "bunk"], ["line", "N", ["bookshelf", "schooldesk"], 2], ["mid", "E", "wardrobe"]]],
	"bath": [[["line", "W", ["bathtub", "toilet", "sink"], 3]], [["mid", "S", "bathtub"], ["mid", "N", "toilet"], ["mid", "E", "sink"]]],
	"studio": [[["line", "W", ["fridge", "stove", "counter"], 3], ["center", "table"], ["mid", "E", "tv"], ["mid", "S", "sofa"], ["mid", "N", "bookshelf"]]],
	"eatroom": [[["door", "register", 1], ["line", "W", ["vipsofa"], 0], ["grid", ["dinetable", "dinetable", "plant"], 3, 2, 1, 0], ["line", "S", ["cooler", "drinkmachine"], 2]],
		[["door", "register", 1], ["rows", ["dinetable"], 2], ["line", "E", ["plant", "bookshelf"], 3]]],
	"grillroom": [[["door", "register", 1], ["grid", ["bbqtable"], 3, 2, 1, 0], ["line", "W", ["cooler", "bench", "bench"], 5]],
		[["door", "register", 1], ["rows", ["bbqtable"], 3], ["line", "N", ["plant", "cooler", "drinkmachine"], 4]]],
	"chinaroom": [[["door", "register", 1], ["center", "roundtable"], ["line", "N", ["vipsofa", "bar"], 4], ["line", "S", ["dinetable"], 0]]],
	"viproom": [[["mid", "W", "singscreen"], ["line", "N", ["vipsofa"], 0], ["line", "E", ["vipsofa"], 0], ["center", "viptable"], ["mid", "S", "plant"]],
		[["mid", "E", "singscreen"], ["line", "S", ["vipsofa"], 0], ["grid", ["viptable", "loungesofa"], 2, 2, 1, 0], ["mid", "N", "bar"]]],
	"booth": [[["mid", "E", "singscreen"], ["line", "N", ["neonsofa"], 0], ["center", "songtable"], ["mid", "W", "plant"]],
		[["mid", "W", "singscreen"], ["line", "E", ["neonsofa"], 0], ["line", "S", ["neonsofa"], 0], ["center", "songtable"]]],
	"ward": [[["line", "W", ["curtainbed", "medcart"], 0], ["line", "E", ["curtainbed", "medcart"], 0], ["mid", "N", "tv"], ["mid", "S", "sink"]],
		[["line", "N", ["curtainbed", "medcart", "curtainbed"], 0], ["mid", "S", "loungesofa"], ["mid", "W", "sink"], ["mid", "E", "tv"]]],
	"clinic": [[["line", "W", ["desk", "firstaid"], 2], ["line", "N", ["curtainbed", "medcart"], 2], ["mid", "E", "bench"], ["mid", "S", "cabinet"]],
		[["mid", "N", "desk"], ["mid", "E", "medbed"], ["line", "S", ["firstaid", "sink", "bench"], 3], ["mid", "W", "bookshelf"]]],
	"pubroom": [[["line", "W", ["bar"], 5], ["line", "N", ["beerbar"], 4], ["door", "register", 1], ["line", "S", ["vipsofa"], 0], ["grid", ["dinetable", "roundtable"], 3, 2, 2, 0]]],
	"meeting": [[["mid", "W", "tv"], ["center", "dinetable"], ["line", "E", ["loungesofa"], 2], ["mid", "N", "plant"], ["mid", "S", "bookshelf"]]],
	"staffroom": [[["line", "W", ["cubicle"], 0], ["mid", "N", "locker"], ["center", "table"], ["mid", "E", "loungesofa"]]],
	"storage": [[["line", "N", ["rack", "rack", "crates"], 0], ["line", "E", ["crates"], 4], ["grid", ["pallet"], 2, 2, 2, 0]],
		[["line", "W", ["rack"], 0], ["line", "E", ["rack"], 0], ["line", "N", ["crates", "crates", "cabinet"], 4], ["center", "pallet"]],
		[["line", "N", ["crates", "pallet"], 0], ["line", "S", ["rack", "crates"], 5], ["mid", "W", "toolbench"], ["grid", ["crates", "pallet"], 3, 3, 2, 0]]],
	"market": [[["door", "register", 2], ["line", "W", ["opencase"], 0], ["line", "N", ["shelf", "cooler", "shelf"], 0], ["rows", ["gondola"], 3], ["line", "S", ["icebox", "crates"], 4]]],
	"shop": [[["door", "register", 1], ["line", "W", ["shelf"], 0], ["line", "N", ["cooler", "shelf", "display"], 6], ["grid", ["display", "gondola"], 2, 2, 2, 0], ["mid", "S", "bench"]],
		[["door", "register", 1], ["line", "N", ["shelf", "shelf", "bookshelf"], 0], ["line", "E", ["shelf"], 0], ["rows", ["gondola", "bookisland"], 3], ["line", "W", ["plant", "cabinet"], 2]]],
	"convroom": [[["door", "register", 2], ["line", "W", ["opencase"], 0], ["line", "N", ["cooler"], 0], ["rows", ["gondola"], 2], ["line", "E", ["coffeebar", "icebox", "magazines"], 3]]],
	"cafehall": [[["line", "W", ["coffeebar", "opencase", "register"], 4], ["line", "N", ["bookshelf", "loungesofa", "plant"], 0], ["grid", ["cafetable"], 3, 2, 2, 0], ["line", "S", ["loungesofa", "plant"], 4]]],
	"cubiclehall": [[["line", "N", ["desk"], 0], ["line", "W", ["cabinet", "bookshelf"], 4], ["pairs", "cubicle"], ["mid", "S", "plant"]]],
	"classroom": [[["mid", "W", "blackboard"], ["line", "N", ["lectern"], 1], ["grid", ["schooldesk"], 2, 2, 2, 3, 1], ["line", "E", ["locker"], 4]]],
}

## 차례대로 놓고도 휑한 방을 채울 것들: [벽에 붙일 것들, 가운데에 둘 것들]
const FILL := {
	"living": [["plant", "bookshelf", "loungesofa"], ["loungesofa"]], "kitchen": [["counter", "plant", "counter"], []], "bedroom": [["bookshelf", "plant", "wardrobe", "desk"], []], "kidroom": [["shelf", "bookshelf", "plant"], ["table"]],
	"dining": [["plant", "bookshelf"], []], "den": [["bookshelf", "plant"], []], "dressing": [["wardrobe", "clothesrack"], []], "laundry": [["rack", "crates"], []],
	"office": [["cabinet", "bookshelf", "plant", "desk", "drinkmachine"], ["desk", "table"]], "meeting": [["cabinet", "plant", "bookshelf"], []], "staffroom": [["locker", "cabinet", "plant"], ["table"]], "cubiclehall": [["cabinet", "plant", "drinkmachine"], ["cubicle"]],
	"eatroom": [["dinetable", "plant", "bench"], ["dinetable"]], "chinaroom": [["dinetable", "plant"], ["roundtable"]], "grillroom": [["bbqtable", "plant"], ["bbqtable"]], "cafehall": [["cafetable", "plant", "loungesofa"], ["cafetable"]], "pubroom": [["vipsofa", "plant"], ["dinetable"]], "messhall": [["bench", "cabinet"], ["dinetable"]],
	"shop": [["shelf", "crates", "cooler"], ["display", "gondola"]], "fashion": [["clothesrack", "mannequin", "bagshelf"], ["clothesrack", "mannequin", "display"]], "market": [["shelf", "crates", "icebox"], ["pallet"]], "convroom": [["shelf", "crates", "cooler"], ["gondola"]], "bookhall": [["bookshelf", "bench"], ["bookisland"]],
	"storage": [["crates", "rack", "pallet"], ["pallet", "crates"]], "workshop": [["toolbench", "rack", "crates"], ["pallet"]], "cookroom": [["counter", "rack", "fridge"], []], "relics": [["display", "armor"], ["display"]], "hotelroom": [["desk", "plant", "loungesofa"], []], "motelroom": [["desk", "loungesofa", "plant"], []],
	"classroom": [["bookshelf", "locker"], []], "waiting": [["bench", "plant"], []], "clinic": [["cabinet", "bookshelf", "plant"], []], "armsroom": [["locker", "crates"], ["crates"]], "lockerroom": [["locker"], []], "goodstore": [["crates", "pallet"], ["pallet"]], "rawstore": [["crates", "rack"], ["pallet"]],
}

const ROT := {"N": 0, "E": 1, "S": 2, "W": 3}
const NEAR: Array[Vector2i] = [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]


# ---------------------------------------------------------------- 평면

## 건물 b의 k층을 나누는 법. 따로 정하지 않은 건물이면 빈 사전
static func plan_of(b: Dictionary, k: int) -> Dictionary:
	var type: String = b["type"]
	if type == "mall" and k > 0:
		var p: Dictionary = PLANS[Buildings.tenant(b, k)][0].duplicate()
		p["core"] = true
		return p
	if not PLANS.has(type) or k >= int(SHOP_FLOORS.get(type, 99)):
		return {}
	var all: Array = PLANS[type]
	if type == "hotel" and b.get("th", "") == "neon":
		return {"shape": "open", "hall": "casinohall", "rooms": ["staffroom", "cookroom"]}
	if type == "shop":
		return all[Region._hash(int(b["x"]), int(b["y"])) / 3 % 2]
	if type == "department":
		return all[0] if k == 0 else (all[3] if k == int(b["roof"]) - 1 and k > 1 else all[1 + k % 2])
	return all[mini(k, all.size() - 1)]


## 긴 쪽이 세로인 건물은 복도가 서쪽 벽을 따라 나요.
static func turned(size: Vector2i) -> bool:
	return size.y > size.x


## room 안을 plan대로 나눠요. out에 [네모, 방 종류]를 담고, 문 자리는 gaps에 적어요. 너무 좁아서 못 나누면 false
static func split(w: Sector, rng: RandomNumberGenerator, room: Rect2i, plan: Dictionary, k: int, out: Array[Array], gaps: Dictionary) -> bool:
	var turn := turned(room.size)
	var long := room.size.y if turn else room.size.x
	var deep := room.size.x if turn else room.size.y
	if plan["shape"] == "bare":
		out.append([room, "corridor"])
		return true
	if plan["shape"] == "cells":
		_cells(w, room, out, gaps)
		return true
	if plan["shape"] == "spine" and long >= 9 and deep >= 7:
		_spine(w, rng, room, turn, long, deep, plan, k, out, gaps)
		return true
	if long < 5 or deep < 4:
		return false
	_open(w, rng, room, turn, long, deep, plan, out, gaps)
	return true


static func _at(room: Rect2i, turn: bool, u: int, v: int) -> Vector2i:
	return room.position + (Vector2i(v, u) if turn else Vector2i(u, v))


static func _rect(room: Rect2i, turn: bool, u: int, v: int, du: int, dv: int) -> Rect2i:
	return Rect2i(_at(room, turn, u, v), Vector2i(dv, du) if turn else Vector2i(du, dv))


## 벽 한 칸을 문으로 바꿔요. free면 문짝 없이 트인 문간이에요.
static func _door(w: Sector, rng: RandomNumberGenerator, c: Vector2i, gaps: Dictionary, free := false) -> void:
	w.set_tile(c, "f" if free else ("d" if rng.randf() < 0.55 else "o"))
	gaps[c] = true


static func _open(w: Sector, rng: RandomNumberGenerator, room: Rect2i, turn: bool, long: int, deep: int, plan: Dictionary, out: Array[Array], gaps: Dictionary) -> void:
	var v0 := 0
	if plan.get("core", false) and deep >= 8:
		# 승강기와 계단이 있는 공용 복도에서 가게 문으로 들어가요.
		v0 = 3
		for u in long:
			w.set_tile(_at(room, turn, u, 2), "w")
		out.append([_rect(room, turn, 0, 0, long, 2), "corridor"])
		_door(w, rng, _at(room, turn, mini(5, long / 2), 2), gaps, true)
		if long >= 14:
			_door(w, rng, _at(room, turn, mini(6, long / 2 + 1), 2), gaps, true)
	var back := 0
	var rooms: Array = plan["rooms"]
	if long >= 8 and (deep - v0) >= 4:
		back = clampi(long / 4, 2, 5)
		var u := long - back - 1
		for v in range(v0, deep):
			w.set_tile(_at(room, turn, u, v), "w")
		var parts := mini(rooms.size(), 2 if deep - v0 >= 8 else 1)
		var from := v0
		for i in parts:
			# 뒤쪽 첫 방이 더 넓어요.
			var to := deep if i == parts - 1 else v0 + int((deep - v0) * 0.62)
			if i < parts - 1:
				for q in back:
					w.set_tile(_at(room, turn, u + 1 + q, to), "w")
			_door(w, rng, _at(room, turn, u, from + (to - from) / 2), gaps)
			out.append([_rect(room, turn, u + 1, from, back, to - from), rooms[i]])
			from = to + 1
		back += 1
	out.push_front([_rect(room, turn, 0, v0, long - back, deep - v0), plan["hall"]])


## 수용동: 서쪽 끝에 교도관실, 가운데 복도, 양옆에 감방. 감방 자리는 prison.gd의 cells_of와 같아야 해요
static func _cells(w: Sector, room: Rect2i, out: Array[Array], gaps: Dictionary) -> void:
	var o := room.position
	for v in room.size.y:
		w.set_tile(o + Vector2i(5, v), "w")
	for v: int in [5, 6]:
		w.set_tile(o + Vector2i(5, v), "f")
		gaps[o + Vector2i(5, v)] = true
	for u in range(6, room.size.x):
		w.set_tile(o + Vector2i(u, 4), "w")
		w.set_tile(o + Vector2i(u, 7), "w")
	out.append([Rect2i(o, Vector2i(5, room.size.y)), "guardroom"])
	out.append([Rect2i(o + Vector2i(6, 5), Vector2i(room.size.x - 6, 2)), "cellhall"])
	for i in (room.size.x - 5) / 4:
		var u := 6 + i * 4
		for v: int in [0, 1, 2, 3, 8, 9, 10, 11]:
			if u + 3 < room.size.x:
				w.set_tile(o + Vector2i(u + 3, v), "w")
		for v: int in [4, 7]:
			w.set_tile(o + Vector2i(u + 1, v), "d")
			gaps[o + Vector2i(u + 1, v)] = true
		out.append([Rect2i(o + Vector2i(u, 0), Vector2i(3, 4)), "cell"])
		out.append([Rect2i(o + Vector2i(u, 8), Vector2i(3, 4)), "cellfar"])


static func _spine(w: Sector, rng: RandomNumberGenerator, room: Rect2i, turn: bool, long: int, deep: int, plan: Dictionary, k: int, out: Array[Array], gaps: Dictionary) -> void:
	out.append([_rect(room, turn, 0, 0, long, 2), "corridor"])
	for u in long:
		w.set_tile(_at(room, turn, u, 2), "w")
	var bw: int = plan["bw"]
	var bd: int = plan["bd"]
	var kinds: Array = plan["rooms"]
	var n := 0          # 지금까지 만든 방 수
	var units := maxi(1, roundi(float(long + 1) / (bw * 2 + 5)))
	var u0 := 0
	for i in units:
		var u1 := (long + 1) * (i + 1) / units - 1      # 이 묶음이 끝나는 줄 (옆 묶음과의 벽)
		if i < units - 1:
			for v in range(3, deep):
				w.set_tile(_at(room, turn, u1, v), "w")
		var span := u1 - u0
		# 가운데 통로. 땅 층의 첫 통로는 손님을 맞는 곳이라 넓어요.
		var aisle := clampi(span - 2 - 2 * maxi(3, mini(bw, (span - 4) / 2)), 1, 4 if k == 0 and i == units / 2 else 2)
		var both := span >= 9
		var left := (span - 2 - aisle) / 2 if both else span - 1 - mini(2, span / 4)
		if not both:
			aisle = span - left - 1
		var a0 := u0 + left + 1
		for q in aisle:
			w.set_tile(_at(room, turn, a0 + q, 2), "f")
			gaps[_at(room, turn, a0 + q, 2)] = true
		for v in range(3, deep):
			w.set_tile(_at(room, turn, a0 - 1, v), "w")
			if both:
				w.set_tile(_at(room, turn, a0 + aisle, v), "w")
		out.append([_rect(room, turn, a0, 3, aisle, deep - 3), plan["hall"]])
		for side in 2 if both else 1:
			var from_u := u0 if side == 0 else a0 + aisle + 1
			var width := left if side == 0 else u1 - from_u
			if width < 2:
				continue
			var count := maxi(1, roundi(float(deep - 2) / (bd + 1) - 0.15))
			var v0 := 3
			for j in count:
				var v1 := 3 + (deep - 2) * (j + 1) / count - 1
				if j < count - 1:
					for q in width:
						w.set_tile(_at(room, turn, from_u + q, v1), "w")
				var door := _at(room, turn, a0 - 1 if side == 0 else a0 + aisle, clampi(v1 - 1, v0, deep - 1))
				_door(w, rng, door, gaps)
				var kind: String = kinds[n % kinds.size()]
				if kind == "bath" and width * (v1 - v0) > 12:
					kind = kinds[0]          # 화장실이 운동장만 하면 이상해요
				out.append([_rect(room, turn, from_u, v0, width, v1 - v0), kind])
				n += 1
				v0 = v1 + 1
		u0 = u1 + 1


# ---------------------------------------------------------------- 승강기

## 승강기 문이 달린 벽 칸. 없으면 (-1, -1)
static func lift_of(b: Dictionary) -> Vector2i:
	if not b.get("st", false) or int(b["roof"]) < int(LIFTS.get(b["type"], 999)):
		return Vector2i(-1, -1)
	var turn := turned(Vector2i(b["w"], b["h"]))
	if maxi(b["w"], b["h"]) < 9:
		return Vector2i(-1, -1)
	return Vector2i(b["x"], int(b["y"]) + 5) if turn else Vector2i(int(b["x"]) + 5, b["y"])


## 승강기 앞에 서는 칸
static func lift_front(b: Dictionary) -> Vector2i:
	var c := lift_of(b)
	return c if c.x < 0 or b.get("thin", false) else c + lift_way(b)


## 승강기 문에서 나오는 쪽
static func lift_way(b: Dictionary) -> Vector2i:
	return Vector2i.RIGHT if turned(Vector2i(b["w"], b["h"])) else Vector2i.DOWN


static func lift_works(b: Dictionary) -> bool:
	return b["type"] in LIFT_SURE or Region._hash(int(b["x"]) + 3, int(b["y"]) * 5) % 3 != 0


# ---------------------------------------------------------------- 가구

## 방 하나를 꾸며요. 놓는 법이 없는 방이면 false
static func fit(w: Sector, rng: RandomNumberGenerator, building: Rect2i, room: Rect2i, kind: String, gaps: Dictionary) -> bool:
	if kind == "corridor":
		var along := _side(w, room, "S" if room.size.x > room.size.y else "E")
		for i in range(1, along.size(), 6):
			_try(w, rng, building, gaps, along[i], "plant" if i % 12 == 1 else "bench", 2 if room.size.x > room.size.y else 1)
		return true
	if not FIT.has(kind):
		return false
	var ops: Array = FIT[kind]
	if FIT_MORE.has(kind):
		var pick := rng.randi_range(0, FIT_MORE[kind].size())
		if pick > 0:
			ops = FIT_MORE[kind][pick - 1]
	for op: Array in ops:
		match op[0]:
			"line": _line(w, rng, building, room, gaps, op[1], op[2], op[3])
			"mid": _mid(w, rng, building, room, gaps, op[1], op[2])
			"door": _by_door(w, rng, building, room, gaps, op[1], op[2])
			"center":
				if mini(room.size.x, room.size.y) >= 3:
					_try(w, rng, building, gaps, room.position + room.size / 2, op[1], 0)
			"grid": _grid(w, rng, building, room, gaps, op[1], op[2], op[3], op[4], op[5], op[6] if op.size() > 6 else op[4])
			"set": _sets(w, rng, building, room, gaps, op[1], op[2], op[3], op[4], op[5])
			"pairs": _pairs(w, rng, building, room, gaps, op[1])
			"loo": _loo(w, rng, building, room, gaps)
			"rows": _rows(w, rng, building, room, gaps, op[1], op[2])
	if FILL.has(kind):
		_fill(w, rng, building, room, gaps, FILL[kind][0], FILL[kind][1])
	# 물건 넣는 가구가 많아져도 나오는 물건은 그만큼 늘지 않게, 나머지는 벌써 누가 털어 갔어요.
	var full: Array[Vector2i] = []
	for y in range(room.position.y, room.end.y):
		for x in range(room.position.x, room.end.x):
			var f: Dictionary = w.furniture.get(Vector2i(x, y), {})
			if not f.is_empty() and not f["items"].is_empty():
				full.append(Vector2i(x, y))
	var keep := 6 + room.get_area() / 7
	while full.size() > keep:
		var i := rng.randi_range(0, full.size() - 1)
		w.furniture[full[i]]["items"] = {}
		full.remove_at(i)
	return true


## 휑한 방을 마저 채워요. 벽은 셋에 하나 넘게, 가운데는 사방이 빈 자리에만
static func _fill(w: Sector, rng: RandomNumberGenerator, building: Rect2i, room: Rect2i, gaps: Dictionary, edge: Array, middle: Array) -> void:
	var spots: Array = []
	var used := 0
	for wall: String in ROT:
		for c in _side(w, room, wall):
			if w.tile_at(c) == "u":
				used += 1
			else:
				spots.append([c, ROT[wall]])
	var n := rng.randi_range(0, 3)
	var want := int((spots.size() + used) * rng.randf_range(0.36, 0.55))
	while used < want and not spots.is_empty():
		var i := rng.randi_range(0, spots.size() - 1)
		if _try(w, rng, building, gaps, spots[i][0], edge[n % edge.size()], spots[i][1]):
			used += 1
			n += 1
		spots.remove_at(i)
	if middle.is_empty():
		return
	for y in range(room.position.y + 1, room.end.y - 1):
		for x in range(room.position.x + 1, room.end.x - 1):
			var free := rng.randf() < 0.75
			for k in 9:
				free = free and w.tile_at(Vector2i(x + k % 3 - 1, y + k / 3 - 1)) == "f"
			if free and _try(w, rng, building, gaps, Vector2i(x, y), middle[n % middle.size()], rng.randi_range(0, 3)):
				n += 1


static func _try(w: Sector, rng: RandomNumberGenerator, building: Rect2i, gaps: Dictionary, c: Vector2i, id: String, rot: int) -> bool:
	if w.tile_at(c) != "f" or gaps.has(c):
		return false
	for d in NEAR:
		if gaps.has(c + d):
			return false
	return Buildings._place(w, rng, building, c, id, rot)


## 벽을 따라 늘어선 칸들. 벽이 아니라 트인 곳이면 빼요.
static func _side(w: Sector, room: Rect2i, wall: String) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var dir: Vector2i = {"N": Vector2i.UP, "S": Vector2i.DOWN, "W": Vector2i.LEFT, "E": Vector2i.RIGHT}[wall]
	for i in room.size.x if dir.x == 0 else room.size.y:
		var c := Vector2i(room.position.x + i, room.position.y if wall == "N" else room.end.y - 1) if dir.x == 0 \
			else Vector2i(room.position.x if wall == "W" else room.end.x - 1, room.position.y + i)
		if w.tile_at(c + dir) == "w" or w.walled(c, WorldMap.DIRS.find(dir)):
			out.append(c)
	return out


static func _line(w: Sector, rng: RandomNumberGenerator, building: Rect2i, room: Rect2i, gaps: Dictionary, wall: String, ids: Array, most: int) -> void:
	var n := 0
	for c in _side(w, room, wall):
		if most > 0 and n >= most:
			return
		if _try(w, rng, building, gaps, c, ids[n % ids.size()], ROT[wall]):
			n += 1


## 여럿이 쓰는 화장실: 안쪽 벽(북쪽이나 서쪽)에 칸막이, 나머지 안쪽 벽에 세면대. 칸의 문 앞은 비워 둬요.
## 앞쪽 벽은 낮게 그려져서 거기 걸린 세면대는 바닥에 놓인 것처럼 보여요
static func _loo(w: Sector, rng: RandomNumberGenerator, building: Rect2i, room: Rect2i, gaps: Dictionary) -> void:
	const INTO := {"N": Vector2i.DOWN, "W": Vector2i.RIGHT, "E": Vector2i.LEFT, "S": Vector2i.UP}
	var walls: Array[String] = ["N", "W"]
	if _side(w, room, "W").size() > _side(w, room, "N").size() or rng.randf() < 0.3:
		walls.reverse()
	walls.append_array(["E", "S"])
	# 세면대 한 자리는 안쪽 벽의 끝에 먼저 잡아요. 칸막이가 벽을 다 차지하면 앞쪽 낮은 벽으로 밀려나요.
	var sinks := 0
	for wall: String in ["N", "W"]:
		var ends := _side(w, room, wall)
		ends.reverse()
		for c: Vector2i in ends:
			if sinks == 0 and ends.size() > 1 and _try(w, rng, building, gaps, c, "sink", ROT[wall]):
				sinks = 1
	var fronts := {}
	var n := 0
	for wall: String in walls:
		for c in _side(w, room, wall):
			if n < 4 and not fronts.has(c) and w.tile_at(c + INTO[wall]) == "f" and _try(w, rng, building, gaps, c, "stall", ROT[wall]):
				fronts[c + INTO[wall]] = true
				n += 1
		if n > 0:
			break
	for strict: bool in [true, false]:      # 자리가 없으면 칸의 문 앞을 한 군데 내줘요
		for wall: String in (["N", "W"] if sinks > 0 else walls):
			for c in _side(w, room, wall):
				if sinks < (2 if n > 2 else 1) and not (strict and fronts.has(c)) and _try(w, rng, building, gaps, c, "sink", ROT[wall]):
					sinks += 1


static func _mid(w: Sector, rng: RandomNumberGenerator, building: Rect2i, room: Rect2i, gaps: Dictionary, wall: String, id: String) -> void:
	var all := _side(w, room, wall)
	# 가운데에서 가까운 칸부터 놓아 봐요.
	for i in all.size():
		var j := all.size() / 2 + (i + 1) / 2 * (1 if i % 2 == 0 else -1)
		if j >= 0 and j < all.size() and _try(w, rng, building, gaps, all[j], id, ROT[wall]):
			return


static func _by_door(w: Sector, rng: RandomNumberGenerator, building: Rect2i, room: Rect2i, gaps: Dictionary, id: String, count: int) -> void:
	# 바깥문이 있으면 그 옆, 없으면 방문 옆
	var doors: Array[Vector2i] = []
	for c: Vector2i in gaps:
		var edge := c.x == building.position.x or c.y == building.position.y or c.x == building.end.x - 1 or c.y == building.end.y - 1
		if room.grow(1).has_point(c) and w.tile_at(c) in ["d", "o", "f"]:
			if edge:
				doors.push_front(c)
			else:
				doors.append(c)
	var best: Array[Array] = []
	for wall: String in ["W", "N", "E", "S"]:
		for c in _side(w, room, wall):
			var near := 99.0
			for i in doors.size():
				near = minf(near, absf(Vector2(c - doors[i]).length() - 2.6) + (0.0 if i == 0 else 3.0))
			best.append([near + (0.0 if wall in ["W", "N"] else 1.5), c, wall])
	best.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0] if a[0] != b[0] else a[1] < b[1])
	for e in best:
		if _try(w, rng, building, gaps, e[1], id, ROT[e[2]]):
			# 같은 벽을 따라 이어서 놓아요.
			var step := Vector2i.RIGHT if e[2] in ["N", "S"] else Vector2i.DOWN
			var n := 1
			for d: int in [1, -1, 2, -2]:
				if n < count and w.tile_at(e[1] + step * d) == "f" and _try(w, rng, building, gaps, e[1] + step * d, id, ROT[e[2]]):
					n += 1
			return


static func _grid(w: Sector, rng: RandomNumberGenerator, building: Rect2i, room: Rect2i, gaps: Dictionary, ids: Array, dx: int, dy: int, margin: int, rot: int, top: int) -> void:
	var n := 0
	# 좁은 방에서는 벽 쪽 여유를 줄여요.
	var mx := margin if room.size.x > margin * 2 + 1 else 0
	var my := top if room.size.y > top + 2 else mini(1, room.size.y - 1)
	for y in range(room.position.y + my, room.end.y - mini(margin, 1), dy):
		for x in range(room.position.x + mx, room.end.x - mini(margin, 1), dx):
			if dx == 1 and (x - room.position.x - mx) % 3 == 2:
				continue          # 붙은 자리 사이의 통로
			if _try(w, rng, building, gaps, Vector2i(x, y), ids[n % ids.size()], rot):
				n += 1


static func _sets(w: Sector, rng: RandomNumberGenerator, building: Rect2i, room: Rect2i, gaps: Dictionary, left: String, mid: String, right: String, dx: int, dy: int) -> void:
	for y in range(room.position.y + 2, room.end.y - 1, dy):
		for x in range(room.position.x + 2, room.end.x - 3, dx):
			_try(w, rng, building, gaps, Vector2i(x, y), left, 3)
			_try(w, rng, building, gaps, Vector2i(x + 1, y), mid, 0)
			_try(w, rng, building, gaps, Vector2i(x + 2, y), right, 1)


static func _pairs(w: Sector, rng: RandomNumberGenerator, building: Rect2i, room: Rect2i, gaps: Dictionary, id: String) -> void:
	for y in range(room.position.y + 2, room.end.y - 3, 4):
		for x in range(room.position.x + 2, room.end.x - 1):
			if (x - room.position.x) % 8 == 0:
				continue
			_try(w, rng, building, gaps, Vector2i(x, y), id, 2)
			_try(w, rng, building, gaps, Vector2i(x, y + 1), id, 0)


static func _rows(w: Sector, rng: RandomNumberGenerator, building: Rect2i, room: Rect2i, gaps: Dictionary, ids: Array, step: int) -> void:
	var line := 0
	for y in range(room.position.y + 2, room.end.y - 2, step):
		for x in range(room.position.x + 2, room.end.x - 2):
			if (x - room.position.x) % 7 == 0:
				continue
			_try(w, rng, building, gaps, Vector2i(x, y), ids[line % ids.size()], 0)
		line += 1


# ---------------------------------------------------------------- 그릴 때 쓰는 것

## 건물 b의 k층에서 조명이 있는 방들: [네모, 생김새]
static func glowing(b: Dictionary, k: int) -> Array[Array]:
	var out: Array[Array] = []
	for r: Array in b.get("rooms", {}).get(str(k), []):
		var look := Wares.look(Wares.coat(ROOM_LOOK.get(r[4], ""), b, r))
		if look.has("glow"):
			out.append([Rect2i(r[0], r[1], r[2], r[3]), look])
	return out


## 건물 b의 k층에서 칸 → 생김새 이름. 따로 꾸미지 않은 칸은 없어요
static func looks(b: Dictionary, k: int) -> Dictionary:
	var out := {}
	var plain: String = BASE_LOOK.get(b["type"], "")
	var hall := Wares.coat(plain, b, [])
	if plain != "":
		for y in range(b["y"], int(b["y"]) + int(b["h"])):
			for x in range(b["x"], int(b["x"]) + int(b["w"])):
				out[Vector2i(x, y)] = hall
	for r: Array in b.get("rooms", {}).get(str(k), []):
		var look: String = ROOM_LOOK.get(r[4], plain)
		if look == "":
			continue
		look = Wares.coat(look, b, r)
		for y in range(r[1], int(r[1]) + int(r[3])):
			for x in range(r[0], int(r[0]) + int(r[2])):
				out[Vector2i(x, y)] = look
	return out
