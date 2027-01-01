class_name Buildings
extends RefCounted
## 건물 안을 만드는 곳: 벽, 바닥, 방, 문, 가구.
## 건물 종류(TYPES)마다 방 구성이 다르고, 방 종류(ROOMS)마다 놓이는 가구가 달라요.
## 가구(FURNITURE)는 종류마다 뒤졌을 때 나오는 물건이 달라요.
## 새 장소를 넣으려면 TYPES에 한 줄, 필요하면 ROOMS와 FURNITURE에 몇 줄을 더하면 돼요.

## loot = 뒤졌을 때 나오는 물건 종류 (빈 문자열이면 뒤질 수 없는 장식)
const FURNITURE := {
	"bed": {"name": "침대", "loot": ""},
	"wardrobe": {"name": "옷장", "loot": "clothes"},
	"fridge": {"name": "냉장고", "loot": "food"},
	"counter": {"name": "찬장", "loot": "kitchen"},
	"stove": {"name": "가스레인지", "loot": ""},
	"table": {"name": "식탁", "loot": ""},
	"sofa": {"name": "소파", "loot": ""},
	"tv": {"name": "텔레비전", "loot": ""},
	"bookshelf": {"name": "책장", "loot": "books"},
	"desk": {"name": "책상", "loot": "desk"},
	"toilet": {"name": "변기", "loot": ""},
	"stall": {"name": "화장실 칸", "loot": ""},
	"sink": {"name": "세면대", "loot": "medicine"},
	"shelf": {"name": "진열대", "loot": "goods"},
	"register": {"name": "계산대", "loot": "cash"},
	"rack": {"name": "창고 선반", "loot": "parts"},
	"crates": {"name": "상자 더미", "loot": "planks"},
	"cabinet": {"name": "서류함", "loot": "desk"},
	"locker": {"name": "사물함", "loot": "locker"},
	"bunk": {"name": "이층 침대", "loot": ""},             # 그림은 iso_view.gd의 FURN_ART
	"cellpanel": {"name": "철창 조작반", "loot": ""},
	"gunrack": {"name": "총기함", "loot": "guns"},
	"armyrack": {"name": "무기고 선반", "loot": "arms"},
	"firerack": {"name": "소방 장비대", "loot": "fire"},
	"toolbench": {"name": "공구대", "loot": "tools"},
	"machine": {"name": "기계", "loot": "parts"},
	"pinwall": {"name": "볼링핀", "loot": ""}, "ballreturn": {"name": "공 나오는 기계", "loot": ""}, "bowlseat": {"name": "볼링장 의자", "loot": "seat"}, "ballrack": {"name": "볼링공 선반", "loot": ""}, "shoerack": {"name": "볼링화 선반", "loot": "clothes"},      # venue.gd의 볼링장
	"slot": {"name": "슬롯머신", "loot": "cash"}, "roulette": {"name": "룰렛판", "loot": "cash"},      # themes.gd의 casino
	"deckjet": {"name": "함재기", "loot": ""}, "decktug": {"name": "갑판 끌차", "loot": "tools"}, "airboxes": {"name": "군수 상자", "loot": "cargo"}, "shellrack": {"name": "포탄 받침대", "loot": "guns"},      # harbor.gd의 항공모함
	"throne": {"name": "옥좌", "loot": ""}, "armor": {"name": "갑옷 장식", "loot": ""}, "pillar": {"name": "돌기둥", "loot": ""},      # themes.gd의 castle
	"pallet": {"name": "화물 더미", "loot": "cargo"},
	"pc": {"name": "컴퓨터 자리", "loot": "seat"},
	"karaoke": {"name": "노래방 기계", "loot": ""},
	"bar": {"name": "술 진열장", "loot": "drinks"},
	"display": {"name": "전시장", "loot": "museum"},
	"schooldesk": {"name": "책걸상", "loot": "seat"},
	"blackboard": {"name": "칠판", "loot": ""},
	"grill": {"name": "불판 식탁", "loot": "kitchen"},
	"bench": {"name": "긴 의자", "loot": ""},
	"firstaid": {"name": "약장", "loot": "firstaid"},
	"medbed": {"name": "병원 침대", "loot": ""},
	"medcart": {"name": "의료 수레", "loot": "medicine"},
	"reception": {"name": "접수대", "loot": "desk"},
	"clothesrack": {"name": "옷걸이", "loot": "clothes"},
	"mannequin": {"name": "마네킹", "loot": ""},
	"coffeebar": {"name": "커피 바", "loot": "kitchen"},
	"cooler": {"name": "음료 냉장고", "loot": "food"},
	"hotelbed": {"name": "큰 침대", "loot": ""},
	# 업종마다 다른 가구 (그림은 tools/art/interior_props.gd)
	"gamepc": {"name": "게임 컴퓨터 자리", "loot": "seat"},
	"snackbar": {"name": "매점 카운터", "loot": "snack"},
	"singscreen": {"name": "노래방 화면", "loot": ""},
	"neonsofa": {"name": "노래방 소파", "loot": ""},
	"vipsofa": {"name": "가죽 소파", "loot": ""},
	"songtable": {"name": "노래방 탁자", "loot": "seat"},
	"viptable": {"name": "술상", "loot": "drinks"},
	"dinetable": {"name": "식당 식탁", "loot": ""},
	"bbqtable": {"name": "불판 식탁", "loot": "kitchen"},
	"roundtable": {"name": "둥근 식탁", "loot": ""},
	"cafetable": {"name": "카페 탁자", "loot": ""},
	"beerbar": {"name": "맥주 바", "loot": "drinks"},
	"cubicle": {"name": "칸막이 책상", "loot": "desk"},
	"lectern": {"name": "교탁", "loot": "desk"},
	"plant": {"name": "화분", "loot": ""},
	"curtainbed": {"name": "병실 침대", "loot": ""},
	"incubator": {"name": "인큐베이터", "loot": ""},
	"crib": {"name": "아기 침대", "loot": ""},
	"scanner": {"name": "검사 기계", "loot": ""},
	"gondola": {"name": "상품 진열대", "loot": "goods"},
	"opencase": {"name": "냉장 진열장", "loot": "snack"},
	"icebox": {"name": "아이스크림 냉동고", "loot": "snack"},
	"magazines": {"name": "잡지꽂이", "loot": "books"},
	"bookisland": {"name": "책 매대", "loot": "books"},
	"cosmetics": {"name": "화장품 매대", "loot": ""},
	"bagshelf": {"name": "가방 진열장", "loot": "clothes"},
	"fitting": {"name": "탈의실", "loot": ""},
	"bathtub": {"name": "욕조", "loot": ""},
	"drinkmachine": {"name": "음료 자판기", "loot": "snack"},
	"luggage": {"name": "여행 가방 수레", "loot": "clothes"},
	"washer": {"name": "세탁기", "loot": ""},
	"dryer": {"name": "건조기", "loot": "clothes"},
	"foldtable": {"name": "빨래 개는 탁자", "loot": "clothes"},
	"barberchair": {"name": "이발 의자와 거울", "loot": ""},
	"drugshelf": {"name": "약 진열장", "loot": "medicine"},
	"drugdesk": {"name": "조제대", "loot": "medicine"},
	"herbwall": {"name": "약재장", "loot": "herbs"},
	"herbtable": {"name": "약탕기와 작두", "loot": ""},
	"loungesofa": {"name": "안락의자", "loot": ""},
	# 공장 (plants.gd). 큰 기계는 앞 모퉁이 칸에 있고 나머지 칸은 mpart
	"mpart": {"name": "기계", "loot": ""},
	"conv": {"name": "멈춘 컨베이어", "loot": ""},
	"conv_box": {"name": "컨베이어 위의 상자", "loot": "goods"},
	"conv_can": {"name": "컨베이어 위의 깡통", "loot": "food"},
	"conv_bottle": {"name": "컨베이어 위의 음료수", "loot": ""},
	"conv_noodle": {"name": "컨베이어 위의 라면", "loot": "food"},
	"conv_part": {"name": "컨베이어 위의 부품", "loot": "parts"},
	"conv_tv": {"name": "컨베이어 위의 텔레비전", "loot": ""},
	"conv_cloth": {"name": "컨베이어 위의 옷", "loot": "clothes"},
	"conv_plank": {"name": "컨베이어 위의 판자", "loot": "planks"},
	"conv_steel": {"name": "식다 만 쇳덩이", "loot": ""},
	"conv_pill": {"name": "컨베이어 위의 약", "loot": "medicine"},
	"press": {"name": "프레스", "loot": "parts"},
	"robot": {"name": "로봇 팔", "loot": "parts"},
	"cnc": {"name": "가공 기계", "loot": "parts"},
	"vat": {"name": "저장 탱크", "loot": ""},
	"vatb": {"name": "혼합 탱크", "loot": ""},
	"oven": {"name": "큰 화덕", "loot": ""},
	"crucible": {"name": "용광로", "loot": ""},
	"filler": {"name": "채우는 기계", "loot": ""},
	"packer": {"name": "포장 기계", "loot": "goods"},
	"sewing": {"name": "재봉틀", "loot": "clothes"},
	"loom": {"name": "방직기", "loot": ""},
	"saw": {"name": "톱 기계", "loot": "tools"},
	"lumber": {"name": "목재 더미", "loot": "planks"},
	"boiler": {"name": "보일러", "loot": ""},
	"rackhigh": {"name": "높은 선반", "loot": "cargo"},
	"forklift": {"name": "지게차", "loot": "parts"},
	"carbody": {"name": "만들다 만 차", "loot": ""},
	"carbodyr": {"name": "만들다 만 차", "loot": ""},
	"etch": {"name": "식각 장비", "loot": ""},
	"litho": {"name": "노광 장비", "loot": ""},
	"stocker": {"name": "웨이퍼 보관대", "loot": ""},
	"genset": {"name": "발전기", "loot": "parts"},
	"genny": {"name": "휴대용 발전기", "loot": ""},
	"ctrl": {"name": "제어반", "loot": ""},
	"drums": {"name": "드럼통", "loot": "parts"},
	"coil": {"name": "철판 두루마리", "loot": ""},
	"sacks": {"name": "포대 더미", "loot": ""},
	"gowns": {"name": "방진복 걸이", "loot": ""},
	"cookline": {"name": "조리대", "loot": "kitchen"},
}

## 방 종류 → 그 방에 놓는 가구 (앞에서부터 차례로, 자리가 되는 만큼)
## 가게와 병원처럼 줄 맞춰 꾸미는 방은 interiors.gd의 FIT에 있어요
const ROOMS := {
	"living": ["sofa", "tv", "bookshelf", "table", "sofa"],
	"kitchen": ["fridge", "stove", "counter", "table", "counter"],
	"oneroom": ["bed", "fridge", "stove", "table", "wardrobe", "sofa", "tv"],
	"studio": ["fridge", "sofa", "stove", "table", "tv", "counter", "bookshelf"],
	"bedroom": ["bed", "wardrobe", "desk", "bookshelf"],
	"bath": ["toilet", "sink"],
	"office": ["desk", "cabinet", "desk", "bookshelf", "desk", "cabinet"],
	"cells": ["bed", "toilet", "bed"],
	"armsroom": ["gunrack", "locker", "gunrack", "locker"],
	"armydepot": ["armyrack", "armyrack", "crates", "locker", "armyrack"],
	"dorm": ["bed", "locker", "bed", "locker", "bed", "locker"],
	"fireroom": ["firerack", "locker", "firerack", "toolbench"],
	"gymhall": ["bench", "locker", "bench", "crates", "bench"],
	"gallery": ["display", "display", "display", "bench"],
	"workshop": ["toolbench", "rack", "toolbench", "machine", "rack"],
	"assembly": ["machine", "machine", "toolbench", "machine", "pallet"],
	"loading": ["pallet", "pallet", "rack", "pallet"],
	"lounge": ["bench", "bench", "register", "shelf", "bench", "tv"],
	"hangarhall": ["toolbench", "rack", "pallet", "toolbench"],
}

## 넓은 방의 가운데에 한 칸씩 띄워 줄 맞춰 놓는 가구
const ISLANDS := {
	"gallery": "display", "loading": "pallet", "assembly": "machine", "armydepot": "crates", "lounge": "bench",
}

## 사람이 살던 건물. 시작할 때 이런 집에서 눈을 떠요
const HOMES: Array[String] = ["house", "apt_brick", "apt_cement", "apt_korea"]

## 건물 종류. rooms = 방을 나눈 순서대로 붙는 방 종류. roof/wall/floor = 색
## floors = 몇 층짜리로 지을지 [최소, 최대] (없으면 1층), upper = 2층부터의 방 (없으면 rooms), pitched = 뾰족지붕 (옥상이 없어요)
## plan "flats" = 복도 하나에 집들이 늘어선 아파트, "hall" = 땅 층은 보통 건물이고 위층만 복도에 방이 늘어서요 (호텔, 모텔)
## 손님을 맞는 업종은 rooms보다 interiors.gd의 PLANS가 먼저예요. rooms는 너무 좁아서 그렇게 못 나눌 때 써요
## suite = 복도 건물의 방 종류 [아주 작은 방, 좁은 방, 넓은 방], most = 도심에서도 이보다 높게는 안 지어요, skin = 바깥벽 무늬
const TYPES := {
	"house": {"name": "주택", "bath": true, "rooms": ["living", "kitchen", "bedroom", "bedroom", "bedroom"], "upper": ["bedroom", "bedroom", "bedroom", "office"],
		"floors": [1, 2], "pitched": true, "skin": "siding",
		"roof": Color("8f6f5a"), "wall": Color("c9b8a0"), "floor": Color("8a6f52")},
	"shop": {"name": "가게", "rooms": ["shop", "fashion", "storage", "office"], "upper": ["office", "storage", "oneroom"], "floors": [1, 3], "skin": "shopfront",
		"roof": Color("5f7f8f"), "wall": Color("b9c2c8"), "floor": Color("9a9a92")},
	"office": {"name": "사무실", "bath": true, "rooms": ["office", "office", "storage", "office"], "floors": [3, 5], "skin": "glass",
		"roof": Color("7d848f"), "wall": Color("aab0b8"), "floor": Color("70757e")},
	"warehouse": {"name": "창고", "most": 2, "rooms": ["storage", "storage", "office"],
		"roof": Color("6f7a6a"), "wall": Color("9aa392"), "floor": Color("6a6a64")},
	# 여기부터는 places.gd의 장소들과 상가에 섞이는 가게. sign = 간판을 달아요. split = 방을 덜 나눠요 (클수록 넓은 방)
	"garage": {"name": "정비소", "sign": true, "most": 1, "split": 2, "rooms": ["workshop", "office"],
		"roof": Color("6b6f78"), "wall": Color("b08a4a"), "floor": Color("5c5c5a")},
	"pcbang": {"name": "피씨방", "sign": true, "most": 7, "split": 2, "rooms": ["pcroom", "storage"], "upper": ["office", "storage"], "floors": [1, 3],
		"roof": Color("3f4a66"), "wall": Color("5d6f9a"), "floor": Color("3c3f4a")},
	"karaoke": {"name": "노래방", "sign": true, "most": 7, "rooms": ["booth", "booth", "party", "karalobby"], "floors": [1, 3],
		"roof": Color("5a3f66"), "wall": Color("8a5f9a"), "floor": Color("4a3a4f")},
	"bar": {"name": "술집", "sign": true, "most": 4, "split": 1, "rooms": ["pubroom", "cookroom", "storage"], "upper": ["pubroom", "storage"], "floors": [1, 2],
		"roof": Color("5a4038"), "wall": Color("7a5244"), "floor": Color("5a4334")},
	"hostess": {"name": "단란주점", "sign": true, "most": 4, "rooms": ["viplobby", "viproom", "viproom", "viproom", "storage"], "upper": ["viproom", "viproom", "viproom", "staffroom"], "floors": [1, 3],
		"roof": Color("3a2838"), "wall": Color("4a3450"), "floor": Color("4a2f3c")},
	"convenience": {"name": "편의점", "sign": true, "most": 2, "split": 2, "rooms": ["convroom", "storage"], "upper": ["storage", "oneroom"], "floors": [1, 1],
		"roof": Color("8a9094"), "wall": Color("e4e8ea"), "floor": Color("b4b8b8")},
	"bookstore": {"name": "서점", "sign": true, "most": 4, "split": 2, "rooms": ["bookhall", "storage"], "upper": ["bookhall", "cafehall"], "floors": [1, 3],
		"roof": Color("3f5a4c"), "wall": Color("c4bca8"), "floor": Color("8a6a48")},
	"cafe": {"name": "카페", "sign": true, "most": 4, "split": 2, "rooms": ["cafehall", "storage"], "upper": ["cafehall"], "floors": [1, 3],
		"roof": Color("8a7a68"), "wall": Color("ddd6c8"), "floor": Color("9a7650")},
	"laundromat": {"name": "세탁소", "sign": true, "most": 3, "split": 2, "rooms": ["washhall", "storage"], "upper": ["storage", "oneroom"], "floors": [1, 2],
		"roof": Color("6a8a94"), "wall": Color("dfe8ea"), "floor": Color("b8c8cc")},
	"barber": {"name": "이발소", "sign": true, "most": 3, "split": 2, "rooms": ["barberhall", "storage"], "upper": ["storage", "oneroom"], "floors": [1, 2],
		"roof": Color("7a4a42"), "wall": Color("e0d4c0"), "floor": Color("c8c0b0")},
	"drugstore": {"name": "약국", "sign": true, "most": 3, "split": 2, "rooms": ["drughall", "storage"], "upper": ["clinic", "oneroom"], "floors": [1, 2],
		"roof": Color("7a8f86"), "wall": Color("e8efec"), "floor": Color("ccd6d2")},
	"herbshop": {"name": "한약방", "sign": true, "most": 2, "split": 2, "rooms": ["herbhall", "storage"], "upper": ["storage", "oneroom"], "floors": [1, 2],
		"roof": Color("4a4a48"), "wall": Color("d8c8a8"), "floor": Color("8a6440")},
	"restaurant": {"name": "음식점", "sign": true, "most": 4, "split": 2, "rooms": ["eatroom", "cookroom"], "upper": ["eatroom", "oneroom"], "floors": [1, 3],
		"roof": Color("8a6a4a"), "wall": Color("c9b08a"), "floor": Color("8a6a50")},
	"academy": {"name": "학원", "sign": true, "most": 7, "split": 1, "rooms": ["waitlobby", "classroom", "staffroom", "classroom"], "upper": ["classroom", "classroom", "staffroom", "classroom"], "floors": [3, 5],
		"roof": Color("8a7a5a"), "wall": Color("c4a48a"), "floor": Color("a09078")},
	# 층마다 다른 가게가 든 상가. 땅 층은 rooms, 위층은 TENANTS에서 골라요
	"mall": {"name": "상가", "sign": true, "most": 10, "bath": true, "rooms": ["convroom", "cafehall", "eatroom", "fashion", "pharmacy", "storage"], "floors": [3, 6],
		"roof": Color("7a7e80"), "wall": Color("b4b6b4"), "floor": Color("9c9c96")},
	"department": {"name": "백화점", "sign": true, "most": 9, "split": 1, "bath": true, "rooms": ["fashion", "gallery", "market", "cafehall", "fashion"], "upper": ["fashion", "fashion", "eatroom", "gallery", "storage"], "floors": [6, 9],
		"roof": Color("a09a8c"), "wall": Color("d8d2c4"), "floor": Color("c4bca8")},
	"motel": {"name": "모텔", "sign": true, "most": 7, "plan": "hall", "suite": ["suitebath", "motelroom", "motellounge"], "rooms": ["motellobby", "staffroom", "storage"], "upper": ["motellounge", "motelroom"], "bath": true, "floors": [3, 6],
		"roof": Color("5a4a62"), "wall": Color("6a5a78"), "floor": Color("7a4a4a")},
	"hotel": {"name": "호텔", "sign": true, "most": 24, "plan": "hall", "suite": ["suitebath", "hotelroom", "hotellounge"], "split": 1, "rooms": ["hotellobby", "eatroom", "cafehall", "staffroom"], "upper": ["hotellounge", "hotelroom"], "bath": true, "floors": [8, 16],
		"roof": Color("8a7a62"), "wall": Color("cfc2a8"), "floor": Color("8a3f3a")},
	"hospital": {"name": "병원", "sign": true, "most": 12, "bath": true, "rooms": ["waiting", "pharmacy", "clinic", "ward", "clinic", "staffroom"], "upper": ["ward", "clinic"], "floors": [6, 9],
		"roof": Color("8fa0a8"), "wall": Color("e2e8ea"), "floor": Color("b8c8c8")},
	# 대학병원: 다섯 채가 유리 통로로 이어져요
	"unimain": {"name": "대학병원 본관", "sign": true, "most": 12, "bath": true, "rooms": ["waiting", "pharmacy", "clinic", "clinic", "staffroom"], "upper": ["ward", "clinic"], "floors": [12, 12],
		"roof": Color("8fa0a8"), "wall": Color("e2e8ea"), "floor": Color("b8c8c8")},
	"uniward": {"name": "대학병원 입원동", "sign": true, "most": 11, "bath": true, "rooms": ["waiting", "ward", "clinic"], "upper": ["ward", "clinic"], "floors": [11, 11],
		"roof": Color("94a4aa"), "wall": Color("dfe6e8"), "floor": Color("b8c8c8")},
	"unicancer": {"name": "암센터", "sign": true, "most": 9, "bath": true, "rooms": ["waiting", "scanroom", "clinic"], "upper": ["infusion", "clinic"], "floors": [9, 9],
		"roof": Color("7d929c"), "wall": Color("cfdde2"), "floor": Color("b8c8c8")},
	"unier": {"name": "응급의료센터", "sign": true, "most": 4, "bath": true, "rooms": ["waiting", "erbay", "surgery"], "upper": ["surgery", "icu"], "floors": [4, 4],
		"roof": Color("a08a86"), "wall": Color("ece4e2"), "floor": Color("b8c8c8")},
	"unibirth": {"name": "여성·신생아센터", "sign": true, "most": 8, "bath": true, "rooms": ["waiting", "clinic", "pharmacy"], "upper": ["nursery", "familyroom"], "floors": [8, 8],
		"roof": Color("b09a92"), "wall": Color("f0e6de"), "floor": Color("b8c8c8")},
	"trailer": {"name": "트레일러 안", "low": true, "rooms": ["living"], "floors": [1, 1],
		"roof": Color("5d6441"), "wall": Color("c9ccb4"), "floor": Color("8a7050")},      # rig.gd
	"passage": {"name": "연결 통로", "low": true, "rooms": ["waiting"],
		"roof": Color("9fb0b6"), "wall": Color("c8d6da"), "floor": Color("b8c8c8")},
	"chinese": {"name": "중국집", "sign": true, "most": 5, "split": 2, "rooms": ["chinaroom", "cookroom"], "upper": ["chinaroom", "oneroom"], "floors": [1, 3],
		"roof": Color("8a2f2a"), "wall": Color("c9a24a"), "floor": Color("7a4a3a")},
	"bbq": {"name": "고깃집", "sign": true, "most": 5, "split": 2, "rooms": ["grillroom", "cookroom"], "upper": ["grillroom", "oneroom"], "floors": [1, 3],
		"roof": Color("5f4436"), "wall": Color("b57a4a"), "floor": Color("6a5444")},
	"grocer": {"name": "식료품점", "sign": true, "most": 3, "split": 1, "rooms": ["market", "storage"], "upper": ["storage", "oneroom"], "floors": [1, 2],
		"roof": Color("4f7a55"), "wall": Color("a9b89a"), "floor": Color("8f8f84")},
	"kiosk": {"name": "매점", "sign": true, "split": 2, "rooms": ["market", "storage"],
		"roof": Color("7a8f5a"), "wall": Color("c2c2a0"), "floor": Color("8f8f84")},
	"beachshop": {"name": "해변 가게", "sign": true, "split": 2, "rooms": ["market", "eatroom"],
		"roof": Color("4a8a94"), "wall": Color("e0d4b0"), "floor": Color("a8956c")},
	"hovel": {"name": "낡은 집", "rooms": ["living", "kitchen", "bedroom"], "floors": [1, 1], "low": true, "pitched": true, "skin": "siding",
		"roof": Color("4e4438"), "wall": Color("7d7464"), "floor": Color("6a5644")},
	"lodge": {"name": "산장", "sign": true, "split": 1, "rooms": ["living", "kitchen", "bedroom", "workshop"], "upper": ["bedroom", "bedroom"], "floors": [2, 2], "pitched": true, "skin": "siding",
		"roof": Color("5a4030"), "wall": Color("8a6a48"), "floor": Color("6f5238")},
	"police": {"name": "경찰서", "sign": true, "bath": true, "rooms": ["office", "armsroom", "cells", "office", "armsroom"], "upper": ["office", "office", "dorm"], "floors": [2, 3],
		"roof": Color("3a4f78"), "wall": Color("aab4c4"), "floor": Color("6a707c")},
	"firehouse": {"name": "소방서", "sign": true, "split": 1, "rooms": ["fireroom", "dorm", "infirmary"], "upper": ["dorm", "office"], "floors": [2, 2],
		"roof": Color("8f3a30"), "wall": Color("c4a89a"), "floor": Color("6e6a66")},
	"castle": {"name": "꿈나라 성", "most": 5, "rooms": ["thronehall", "castlehall", "banquet", "relics"], "upper": ["royalroom", "bookhall"], "floors": [5, 5],
		"roof": Color("a49c8c"), "wall": Color("d8cbb2"), "floor": Color("c8bca4")},
	"carrier": {"name": "항공모함", "most": 3, "rooms": ["hangarhall", "armsroom", "storage"], "upper": ["dorm", "office"], "floors": [3, 3],
		"roof": Color("6e7478"), "wall": Color("7d8890"), "floor": Color("767c80")},
	"museum": {"name": "박물관", "sign": true, "split": 1, "rooms": ["gallery", "gallery", "office", "gallery"], "floors": [2, 2],
		"roof": Color("8a8064"), "wall": Color("d4c9a8"), "floor": Color("8c7a62")},
	"school": {"name": "학교", "sign": true, "bath": true, "rooms": ["classroom", "classroom", "classroom", "infirmary", "office", "classroom"], "floors": [3, 3],
		"roof": Color("8f7a5a"), "wall": Color("d0b890"), "floor": Color("9a8260")},
	"gym": {"name": "체육관", "sign": true, "split": 3, "rooms": ["gymhall"],
		"roof": Color("5a7a8a"), "wall": Color("b0b8b8"), "floor": Color("a8804c")},
	"bowling": {"name": "볼링장", "sign": true, "rooms": ["bowlhall"], "floors": [1, 1],
		"roof": Color("4a5460"), "wall": Color("c4b8c8"), "floor": Color("6a5a78")},
	"clubhouse": {"name": "선수 회관", "sign": true, "split": 1, "bath": true, "rooms": ["lockerroom", "infirmary", "lockerroom", "office"], "floors": [1, 2],
		"roof": Color("5a6a74"), "wall": Color("c8c0b0"), "floor": Color("8f9692")},
	"teamstore": {"name": "구단 상점", "sign": true, "split": 1, "rooms": ["fashion", "storage"], "floors": [1, 1],
		"roof": Color("5a5f68"), "wall": Color("c4b49a"), "floor": Color("a8a49a")},
	"railhouse": {"name": "역사", "sign": true, "split": 1, "rooms": ["lounge", "office", "storage"], "upper": ["bedroom", "office"], "floors": [1, 2], "pitched": true,
		"roof": Color("6a5a50"), "wall": Color("c4b08a"), "floor": Color("8f7a5e")},
	"terminal": {"name": "공항 터미널", "sign": true, "split": 1, "rooms": ["lounge", "foodcourt", "office", "lounge"],
		"roof": Color("8a949c"), "wall": Color("c4ccd0"), "floor": Color("8a8e90")},
	"hangar": {"name": "격납고", "sign": true, "split": 3, "rooms": ["hangarhall"],
		"roof": Color("6a7278"), "wall": Color("949ca0"), "floor": Color("66686a")},
	"tower": {"name": "관제탑", "sign": true, "split": 3, "rooms": ["office"],
		"roof": Color("7a8490"), "wall": Color("b8c0c4"), "floor": Color("70757e")},
	"factory": {"name": "공장", "sign": true, "split": 1, "rooms": ["assembly", "assembly", "loading", "office"],
		"roof": Color("6a5a50"), "wall": Color("8f8278"), "floor": Color("5e5c58")},
	# 공장들 (plants.gd)
	"ramenworks": {"name": "라면 공장", "sign": true, "most": 1, "split": 1, "rooms": ["storage", "office"], "floors": [1, 1],
		"roof": Color("b8a48a"), "wall": Color("d8c8a8"), "floor": Color("8a8a82")},
	"drinkworks": {"name": "음료 공장", "sign": true, "most": 1, "split": 1, "rooms": ["storage", "office"], "floors": [1, 1],
		"roof": Color("5f8aa0"), "wall": Color("c8d8de"), "floor": Color("8f9896")},
	"canworks": {"name": "통조림 공장", "sign": true, "most": 1, "split": 1, "rooms": ["storage", "office"], "floors": [1, 1],
		"roof": Color("4f6a80"), "wall": Color("b4c0c4"), "floor": Color("7f8482")},
	"carworks": {"name": "자동차 공장", "sign": true, "most": 1, "split": 1, "rooms": ["storage", "office"], "floors": [1, 1],
		"roof": Color("5a6068"), "wall": Color("c2c6c8"), "floor": Color("6e7274")},
	"clothworks": {"name": "옷 공장", "sign": true, "most": 1, "split": 1, "rooms": ["storage", "office"], "floors": [1, 1],
		"roof": Color("8a6a72"), "wall": Color("d2c0b8"), "floor": Color("9a948a")},
	"woodworks": {"name": "가구 공장", "sign": true, "most": 1, "split": 1, "rooms": ["storage", "office"], "floors": [1, 1],
		"roof": Color("6f5a44"), "wall": Color("b89a74"), "floor": Color("86796a")},
	"tvworks": {"name": "전자 공장", "sign": true, "most": 1, "split": 1, "rooms": ["storage", "office"], "floors": [1, 1],
		"roof": Color("6a7a88"), "wall": Color("d0d8dc"), "floor": Color("9aa0a2")},
	"steelworks": {"name": "제철소", "sign": true, "most": 1, "split": 1, "rooms": ["storage", "office"], "floors": [1, 1],
		"roof": Color("4a4442"), "wall": Color("8a7a70"), "floor": Color("55524e")},
	"pillworks": {"name": "제약 공장", "sign": true, "most": 1, "split": 1, "rooms": ["storage", "office"], "floors": [1, 1],
		"roof": Color("8aa09a"), "wall": Color("e4ecea"), "floor": Color("b8c4c2")},
	"partworks": {"name": "기계 부품 공장", "sign": true, "most": 1, "split": 1, "rooms": ["storage", "office"], "floors": [1, 1],
		"roof": Color("5f6a70"), "wall": Color("a8b0b2"), "floor": Color("72767a")},
	"chipworks": {"name": "반도체 공장", "sign": true, "most": 1, "split": 1, "rooms": ["storage", "office"], "floors": [2, 2],
		"roof": Color("9aa8b4"), "wall": Color("e6ecf0"), "floor": Color("c4cccf")},
	"powerhall": {"name": "발전소", "sign": true, "most": 1, "split": 1, "rooms": ["storage", "office"], "floors": [1, 1],
		"roof": Color("6a6660"), "wall": Color("b4b0a4"), "floor": Color("6e6e6a")},
	"chipoffice": {"name": "반도체 연구동", "sign": true, "most": 6, "bath": true, "rooms": ["office", "office", "storage", "office"], "floors": [5, 5],
		"roof": Color("8a98a4"), "wall": Color("d8e0e6"), "floor": Color("8a9098")},
	"refinery": {"name": "정유소 관리동", "sign": true, "most": 4, "bath": true, "rooms": ["office", "office", "storage", "office"], "floors": [3, 3],
		"roof": Color("7a7a74"), "wall": Color("d0ccc0"), "floor": Color("86888a")},
	"depot": {"name": "물류창고", "sign": true, "split": 2, "rooms": ["loading", "loading"],
		"roof": Color("4f6a80"), "wall": Color("9aa8b0"), "floor": Color("66686a")},
	"barracks": {"name": "막사", "sign": true, "split": 1, "rooms": ["dorm", "dorm", "infirmary", "dorm"],
		"roof": Color("4f5a3c"), "wall": Color("7a8262"), "floor": Color("62604e")},
	# 초대형 군부대 (garrison.gd)
	"armyhq": {"name": "사령부", "most": 5, "bath": true, "rooms": ["office", "armsroom", "office", "storage"], "floors": [3, 4],
		"roof": Color("5a604e"), "wall": Color("b4b09a"), "floor": Color("76746a")},
	"armyhall": {"name": "위병소", "low": true, "rooms": ["office", "armsroom"],
		"roof": Color("4f5a3c"), "wall": Color("8a8e74"), "floor": Color("6a685c")},
	"messhall": {"name": "취사장", "low": true, "rooms": ["messhall", "cookroom"],
		"roof": Color("5a6248"), "wall": Color("a8a68e"), "floor": Color("7a786c")},
	"armypx": {"name": "군 매점", "low": true, "rooms": ["storage"],
		"roof": Color("55604a"), "wall": Color("b0ae98"), "floor": Color("7c7a70")},
	"armory": {"name": "무기고", "sign": true, "split": 1, "rooms": ["armydepot", "armydepot", "office"],
		"roof": Color("40482f"), "wall": Color("6a7050"), "floor": Color("54534a")},
	# 교도소 (prison.gd). 수용동은 2층짜리 복도 양옆에 감방이 늘어서요
	"cellblock": {"name": "수용동", "sign": true, "rooms": ["storage"], "floors": [2, 2],
		"roof": Color("666a68"), "wall": Color("a5a79e"), "floor": Color("70716c")},
	"prisonhall": {"name": "교도소 본관", "sign": true, "split": 1, "rooms": ["office", "armsroom", "infirmary", "staffroom"], "floors": [2, 2],
		"roof": Color("5c6266"), "wall": Color("b4b6ae"), "floor": Color("7c7a72")},
	"prisonmess": {"name": "교도소 식당", "low": true, "rooms": ["messhall", "cookroom"],
		"roof": Color("666a68"), "wall": Color("a5a79e"), "floor": Color("70716c")},
	"prisonwork": {"name": "교도소 작업장", "low": true, "split": 1, "rooms": ["workshop", "storage", "workshop"],
		"roof": Color("5a5f5e"), "wall": Color("979a92"), "floor": Color("66665f")},
	# 아파트: 벽돌로 쌓은 낮은 것, 시멘트로 지은 것, 단지에 늘어선 높은 것
	"apt_brick": {"name": "벽돌 아파트", "plan": "flats", "bath": true, "rooms": ["studio", "bedroom", "oneroom", "bedroom"], "floors": [4, 6], "skin": "brick",
		"roof": Color("5a4a44"), "wall": Color("9a5140"), "floor": Color("8a6f52")},
	"apt_cement": {"name": "시멘트 아파트", "plan": "flats", "bath": true, "rooms": ["studio", "bedroom", "oneroom", "bedroom"], "floors": [5, 9], "skin": "cement",
		"roof": Color("6d7072"), "wall": Color("a3a49e"), "floor": Color("8f8468")},
	"apt_korea": {"name": "아파트", "sign": true, "plan": "flats", "bath": true, "rooms": ["studio", "bedroom", "oneroom", "bedroom"], "floors": [9, 12], "skin": "danji",
		"roof": Color("6f7f78"), "wall": Color("d8d2c0"), "floor": Color("a08458")},
}

## 상가의 위층에 들어오는 가게들. 간판과 안이 서로 맞아요
const TENANTS := {
	"karaoke": ["booth", "booth", "party"], "pcbang": ["pcroom", "storage"], "academy": ["classroom", "classroom", "staffroom"], "bar": ["pubroom", "storage"],
	"restaurant": ["eatroom", "cookroom"], "clinic": ["waiting", "clinic", "clinic"], "cafe": ["cafehall"], "bookstore": ["bookhall", "storage"], "bbq": ["grillroom", "cookroom"], "hostess": ["viproom", "viproom", "viplobby"],
}


## 상가 b의 k층(1층부터)에 든 가게
static func tenant(b: Dictionary, k: int) -> String:
	return TENANTS.keys()[(Region._hash(int(b["x"]), int(b["y"])) / 7 + k * 3) % TENANTS.size()]


## 이 층이 복도 하나에 방이 늘어선 모양인지
static func _has_hall(b: Dictionary, k: int) -> bool:
	var plan: String = TYPES[b["type"]].get("plan", "")
	return (plan == "flats" or (plan == "hall" and k > 0)) and mini(b["w"], b["h"]) >= 9


## r 자리에 건물 한 채를 지어요. floors = 층수 (0이면 건물 종류에 맞게 골라요)
## 2층부터는 여기서 만들지 않아요. 누가 계단을 올라갈 때 plan_floor로 그때 만들어요 (floors.gd).
static func build(w: Sector, rng: RandomNumberGenerator, r: Rect2i, type: String, floors: int) -> void:
	if w.ash > 0 and not w.whole and Ashes.build(w, rng, r, type, floors):
		return                       # 불탄 마을 (ashes.gd)
	if floors <= 0:
		floors = roll_floors(rng, type)
	var climbs: bool = stairs_of(r, type).size() == 2 and not TYPES[type].get("low", false)
	if not climbs:
		floors = 1   # 계단 놓을 자리가 없을 만큼 좁아요
	w.add_building(r, type, floors, climbs and (floors > 1 or not TYPES[type].get("pitched", false)))
	Themes.mark(w, w.buildings[-1])
	plan_floor(w, rng, w.buildings[w.buildings.size() - 1], 0)
	Power.leave(w, rng, r, type)


static func roll_floors(rng: RandomNumberGenerator, type: String) -> int:
	var span: Array = TYPES[type].get("floors", [1, 1])
	return rng.randi_range(span[0], span[1])


## 벽을 얇게 세우는 건물인지. 감방은 두꺼운 콘크리트 그대로예요
static func thin(type: String) -> bool:
	return type != "cellblock"


## 계단 두 칸의 자리. 층마다 번갈아 써요: 0층에서 첫째 칸으로 올라가면 1층의 그 칸이 내려가는 계단이고, 둘째 칸이 올라가는 계단이에요.
static func stairs_of(r: Rect2i, type: String, slim := true) -> Array[Vector2i]:
	var room := r.grow(-1)
	if room.size.x < 3 or room.size.y < 3:
		return []
	if slim and thin(type):
		room.position = r.position           # 얇은 벽에 바로 붙어요
	if (TYPES[type].has("plan") or Interiors.PLANS.has(type)) and Interiors.turned(room.size):
		return [room.position, room.position + Vector2i(0, 2)]   # 복도가 서쪽 벽을 따라 나요
	return [room.position, room.position + Vector2i(2, 0)]


## 이 건물 k층에서 올라가는 계단 칸. 없으면 (-1, -1). k = 0이 땅 층이에요. 맨 위층의 계단은 옥상으로 나가요.
static func stair_up(b: Dictionary, k: int) -> Vector2i:
	if not b.get("st", false) or k >= int(b["roof"]) or (k == int(b["roof"]) - 1 and (TYPES[b["type"]].get("pitched", false) or b.get("pit", false))):
		return Vector2i(-1, -1)
	return stairs_of(rect_of(b), b["type"], b.get("thin", false))[k % 2]


static func stair_down(b: Dictionary, k: int) -> Vector2i:
	if not b.get("st", false) or k <= 0:
		return Vector2i(-1, -1)
	return stairs_of(rect_of(b), b["type"], b.get("thin", false))[(k + 1) % 2]


static func rect_of(b: Dictionary) -> Rect2i:
	return Rect2i(b["x"], b["y"], b["w"], b["h"])


## 건물 b의 k층을 w에 그려 넣어요: 벽, 바닥, 방, 문, 계단, 가구
static func plan_floor(w: Sector, rng: RandomNumberGenerator, b: Dictionary, k: int) -> void:
	var r := rect_of(b)
	var type: String = b["type"]
	if k == 0 and thin(type):
		b["thin"] = true
	# 바깥벽과 바닥
	for y in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			w.edge[(y - w.oy) * Sector.S + x - w.ox] = 0
			var edge := x == r.position.x or y == r.position.y or x == r.end.x - 1 or y == r.end.y - 1
			w.set_tile(Vector2i(x, y), "w" if edge else "f")

	# 안쪽을 방으로 나눠요. 계단 앞은 늘 비워 둬요.
	var rooms: Array[Rect2i] = []
	var named: Array[Array] = []   # 방 종류까지 정해진 것들: [네모, 방 종류]
	var gaps := {}   # 방과 방 사이의 문 자리
	if b["st"]:
		for c in stairs_of(r, type, b.get("thin", false)):
			gaps[c] = true
		for c in stairs_of(r, type, false):
			gaps[c] = true               # 계단에서 내려서는 자리에는 벽을 안 세워요
	var lift := Interiors.lift_of(b)
	if lift.x >= 0:
		gaps[Interiors.lift_front(b)] = true
	var flats := _has_hall(b, k)
	var plan := {} if flats else Interiors.plan_of(b, k)
	var public: Array[Rect2i] = []
	if type == "bowling":
		Venue.rooms(w, rng, r.grow(-1), named, gaps, public)
	elif type == "carrier":
		Harbor.rooms(w, rng, r.grow(-1), k, named, gaps, public)
	elif Layouts.plan(w, rng, b, k, plan, named, gaps, public):
		pass
	elif flats:
		_split_flats(w, rng, r.grow(-1), rooms, gaps)
	elif plan.is_empty() or not Interiors.split(w, rng, r.grow(-1), plan, k, named, gaps):
		_split_rooms(w, rng, r.grow(-1), rooms, gaps, TYPES[type].get("split", 0))
	if k == 0:
		if public.is_empty():
			for e in named:
				if e[1] == "corridor" or e[1] == plan["hall"]:
					public.append(e[0])
		if type == "castle":
			Themes.doors(w, r, gaps)
		elif type == "carrier":
			Harbor.doors(w, r, gaps)
		else:
			_front_doors(w, rng, r, gaps, public, lift, Vector2i(-1, -1) if b.get("thin", false) else stair_up(b, k))

	if named.is_empty():
		_name_rooms(rng, b, k, flats, rooms, named)
	if b.get("thin", false):
		w.thin_walls(r)
		for e in named:
			e[0] = _widen(e[0], r)
	if stair_up(b, k).x >= 0:
		w.set_tile(stair_up(b, k), "^")
	if stair_down(b, k).x >= 0:
		w.set_tile(stair_down(b, k), "v")
	var notes: Array = []
	for e in named:
		if e[1] == "bath" and not Layouts.lives(b, k):
			e[1] = "restroom"                # 가게와 사무실의 화장실에는 욕조가 없어요
		if e[1] == "casinohall":
			Themes.casino(w, rng, r, e[0], gaps)
		elif type == "carrier" and k == 0 and e[1] == "hangarhall":
			Harbor.hangar(w, rng, r, e[0], gaps)
		elif e[1] == "bowlhall":
			Venue.hall(w, rng, r, e[0], gaps)
		elif e[1] == "thronehall":
			Themes.throne(w, rng, r, e[0], gaps)
		elif not Plants.fill(w, rng, b, e[0], e[1], gaps):
			_furnish(w, rng, r, e[0], e[1], gaps)
		notes.append([e[0].position.x, e[0].position.y, e[0].size.x, e[0].size.y, e[1]])
	# 어느 방이 무엇인지 적어 둬요. 바닥과 벽과 조명을 방마다 다르게 그려요 (iso_view.gd).
	if not b.has("rooms"):
		b["rooms"] = {}
	b["rooms"][str(k)] = notes


## 벽을 얇게 바꾸면 그 자리만큼 방이 넓어져요 (sector.gd의 thin_walls와 같은 셈)
static func _widen(room: Rect2i, r: Rect2i) -> Rect2i:
	var from := room.position - Vector2i.ONE
	var to := room.end
	if to.x == r.end.x - 1:
		to.x += 1
	if to.y == r.end.y - 1:
		to.y += 1
	return Rect2i(from, to - from)


## 나눈 방마다 방 종류를 정해요. 큰 방부터 차례로 붙고, 화장실은 방이 셋 이상일 때 가장 작은 방이에요.
static func _name_rooms(rng: RandomNumberGenerator, b: Dictionary, k: int, flats: bool, rooms: Array[Rect2i], named: Array[Array]) -> void:
	var type: String = b["type"]
	var kinds: Array = TYPES[type]["rooms"]
	if k > 0:
		kinds = TENANTS[tenant(b, k)] if type == "mall" else TYPES[type].get("upper", kinds)
	if flats:
		# 아파트는 집마다 거실, 침실, (넓으면) 화장실이 차례로 있어요. 호텔은 객실이 늘어서요.
		var suite: Array = TYPES[type].get("suite", ["bath", "bedroom", "studio"])
		for room in rooms:
			var small := mini(room.size.x, room.size.y) <= 2 and room.get_area() <= 6
			named.append([room, suite[0] if small else (suite[1] if mini(room.size.x, room.size.y) <= 3 else (suite[2] if suite[2] != "studio" or rng.randf() < 0.75 else "oneroom"))])
		return
	rooms.sort_custom(func(a: Rect2i, c: Rect2i) -> bool: return a.size.x * a.size.y > c.size.x * c.size.y)
	var bath: bool = TYPES[type].get("bath", false) and rooms.size() >= 3
	var plain := rooms.size() - (1 if bath else 0)   # 화장실을 뺀 방 수
	for i in rooms.size():
		var kind: String = kinds[i % kinds.size()]
		if bath and i == rooms.size() - 1:
			kind = "bath"
		elif type == "house" and plain == 1:
			kind = "storage"             # 한 칸짜리는 사람이 사는 집이 아니라 헛간이에요
		named.append([rooms[i], kind])


## 바깥문: 밖이 길이고 안이 바닥인 벽 칸 중에서 골라요. public = 손님이 들어올 만한 방들 (여기로 문이 나면 좋아요), lift = 승강기가 있는 벽, stair = 바로 앞에 문이 나면 안 되는 계단
static func _front_doors(w: Sector, rng: RandomNumberGenerator, r: Rect2i, gaps: Dictionary, public: Array[Rect2i], lift: Vector2i, stair := Vector2i(-1, -1)) -> void:
	var spots: Array[Vector2i] = []
	for y in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			var c := Vector2i(x, y)
			for dir: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
				if w.tile_at(c) == "w" and w.is_open(c + dir) and w.tile_at(c - dir) == "f" and c != lift and c - dir != stair and not gaps.has(c):
					spots.append(c)
	var good := spots.filter(func(c: Vector2i) -> bool:
		for room in public:
			if room.grow(1).has_point(c) and (c.x >= room.position.x and c.x < room.end.x or c.y >= room.position.y and c.y < room.end.y):
				return true
		return false)
	if not good.is_empty():
		spots.assign(good)
	if spots.is_empty():
		_back_door(w, rng, r, gaps, lift)
		return
	var doors: Array[Vector2i] = []
	var want := 2 if r.size.x + r.size.y >= 16 else 1
	for i in want:
		if spots.is_empty():
			break
		var c: Vector2i = spots[rng.randi_range(0, spots.size() - 1)]
		# 문 두 개가 붙어 있지 않게 해요.
		var close := false
		for d in doors:
			if (d - c).length() < 3.0:
				close = true
		if close:
			continue
		doors.append(c)
		w.set_tile(c, "d" if rng.randf() < 0.6 else "o")
		gaps[c] = true


## 사방이 다른 건물로 막힌 건물: 맞닿은 옆 건물과 뒷문으로 이어져요.
static func _back_door(w: Sector, rng: RandomNumberGenerator, r: Rect2i, gaps: Dictionary, lift: Vector2i) -> void:
	var shut := {lift: true}
	for b in w.buildings:
		shut[Interiors.lift_of(b)] = true
		for k in 2:
			shut[stair_up(b, k)] = true
	var spots: Array[Array] = []
	var tight: Array[Array] = []   # 옆 건물의 가구를 치워야 하는 자리
	for y in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			var c := Vector2i(x, y)
			for dir: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
				var on := c + dir
				if w.tile_at(c) != "w" or w.tile_at(c - dir) != "f" or r.has_point(on) or w.roof_of(on) == 0 or shut.has(c) or shut.has(on) or gaps.has(c):
					continue
				if "fu".contains(w.tile_at(on)):
					(spots if w.tile_at(on) == "f" else tight).append([c, on, dir])
	if spots.is_empty():
		spots = tight
	if spots.is_empty():
		return
	var pick: Array = spots[rng.randi_range(0, spots.size() - 1)]
	w.set_tile(pick[0], "o")
	w.set_tile(pick[1], "f")
	w.furniture.erase(pick[1])
	w.bar(pick[0], WorldMap.DIRS.find(pick[2]), false)
	gaps[pick[0]] = true


## 아파트 한 층: 긴 쪽을 따라 폭 2칸짜리 복도가 나고, 복도를 따라 집들이 늘어서요.
## (u, v)는 복도를 따라 잰 자리와 복도에서 멀어지는 쪽으로 잰 자리예요.
static func _split_flats(w: Sector, rng: RandomNumberGenerator, room: Rect2i, rooms: Array[Rect2i], gaps: Dictionary) -> void:
	var turn := room.size.y > room.size.x
	var long := room.size.y if turn else room.size.x
	var deep := room.size.x if turn else room.size.y
	var at := func(u: int, v: int) -> Vector2i: return room.position + (Vector2i(v, u) if turn else Vector2i(u, v))
	for u in long:
		w.set_tile(at.call(u, 2), "w")
	var homes := maxi(1, (long + 1) / 8)
	var u0 := 0
	for i in homes:
		var u1 := (long + 1) * (i + 1) / homes - 1   # 이 집이 끝나는 줄 (여기에 옆집과의 벽)
		if i < homes - 1:
			for v in range(3, deep):
				w.set_tile(at.call(u1, v), "w")
		# 현관문
		var door: Vector2i = at.call(u0 + rng.randi_range(1, 2), 2)
		w.set_tile(door, "d" if rng.randf() < 0.7 else "o")
		gaps[door] = true
		# 거실과 침실 사이의 벽
		var bed := 3 if u1 - u0 >= 8 else 2
		var part := u1 - bed - 1
		var hole := rng.randi_range(3, 4)
		for v in range(3, deep):
			w.set_tile(at.call(part, v), "w")
		Interiors._door(w, rng, at.call(part, hole), gaps)
		_flat_room(rooms, room, turn, u0, 3, part - u0, deep - 3)
		if deep >= 11:
			# 깊은 집은 침실 안쪽에 화장실이 있어요.
			var gap := rng.randi_range(part + 1, u1 - 1)
			for u in range(part + 1, u1):
				w.set_tile(at.call(u, deep - 3), "w")
			Interiors._door(w, rng, at.call(gap, deep - 3), gaps)
			_flat_room(rooms, room, turn, part + 1, 3, bed, deep - 6)
			_flat_room(rooms, room, turn, part + 1, deep - 2, bed, 2)
		else:
			_flat_room(rooms, room, turn, part + 1, 3, bed, deep - 3)
		u0 = u1 + 1


static func _flat_room(rooms: Array[Rect2i], room: Rect2i, turn: bool, u: int, v: int, du: int, dv: int) -> void:
	if turn:
		rooms.append(Rect2i(room.position + Vector2i(v, u), Vector2i(dv, du)))
	else:
		rooms.append(Rect2i(room.position + Vector2i(u, v), Vector2i(du, dv)))


static func _split_rooms(w: Sector, rng: RandomNumberGenerator, r: Rect2i, rooms: Array[Rect2i], gaps: Dictionary, depth: int) -> void:
	var along_x := r.size.x >= r.size.y
	var length := r.size.x if along_x else r.size.y
	if depth < 3 and length >= 5 and rng.randf() < 0.9:
		for attempt in 6:
			var p := rng.randi_range(2, length - 3)      # 벽이 설 줄
			var other := r.size.y if along_x else r.size.x
			var q := rng.randi_range(0, other - 1)        # 그 벽에서 문이 날 자리
			var line: Array[Vector2i] = []
			for k in other:
				line.append(Vector2i(r.position.x + p, r.position.y + k) if along_x else Vector2i(r.position.x + k, r.position.y + p))
			# 이 벽이 다른 문 자리를 막으면 안 돼요.
			var blocks := false
			for c in line:
				blocks = blocks or gaps.has(c)
				for dir: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
					if gaps.has(c + dir):
						blocks = true
			if blocks:
				continue
			for k in other:
				if k == q:
					Interiors._door(w, rng, line[k], gaps)
				else:
					w.set_tile(line[k], "w")
			if along_x:
				_split_rooms(w, rng, Rect2i(r.position.x, r.position.y, p, r.size.y), rooms, gaps, depth + 1)
				_split_rooms(w, rng, Rect2i(r.position.x + p + 1, r.position.y, r.size.x - p - 1, r.size.y), rooms, gaps, depth + 1)
			else:
				_split_rooms(w, rng, Rect2i(r.position.x, r.position.y, r.size.x, p), rooms, gaps, depth + 1)
				_split_rooms(w, rng, Rect2i(r.position.x, r.position.y + p + 1, r.size.x, r.size.y - p - 1), rooms, gaps, depth + 1)
			return
	rooms.append(r)


static func _furnish(w: Sector, rng: RandomNumberGenerator, building: Rect2i, room: Rect2i, kind: String, gaps: Dictionary) -> void:
	if room.size.x < 2 or room.size.y < 2:
		return   # 복도처럼 좁은 방은 비워 둬요
	if Interiors.fit(w, rng, building, room, kind, gaps):
		return
	var dirs: Array[Vector2i] = [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]
	# 벽에 붙어 있고, 문 앞이 아닌 바닥 칸
	var spots: Array[Vector2i] = []
	for y in range(room.position.y, room.end.y):
		for x in range(room.position.x, room.end.x):
			var c := Vector2i(x, y)
			if w.tile_at(c) != "f" or gaps.has(c):
				continue
			var by_wall := false
			var by_door := false
			for dir in dirs:
				if w.tile_at(c + dir) == "w" or w.walled(c, WorldMap.DIRS.find(dir)):
					by_wall = true
				if gaps.has(c + dir):
					by_door = true
			if by_wall and not by_door:
				spots.append(c)
	# 섞기
	for i in range(spots.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp := spots[i]
		spots[i] = spots[j]
		spots[j] = tmp
	var list: Array = ROOMS[kind]
	# 넓은 방은 목록을 되풀이해서 채워요 (교실의 책걸상, 물류창고의 화물).
	var area := room.size.x * room.size.y
	var limit := mini(maxi(list.size(), ceili(area * 0.2)), ceili(area * 0.4))
	var placed := 0
	for c in spots:
		if placed >= limit:
			break
		if _place(w, rng, building, c, list[placed % list.size()]):
			placed += 1
	if not ISLANDS.has(kind):
		return
	for y in range(room.position.y + 2, room.end.y - 2, 2):
		for x in range(room.position.x + 2, room.end.x - 2, 2):
			var c := Vector2i(x, y)
			if w.tile_at(c) == "f" and not gaps.has(c) and rng.randf() < 0.8:
				_place(w, rng, building, c, ISLANDS[kind])


## 이 칸에 가구를 놓아요. rot = 등을 댈 쪽 (-1이면 가까운 벽). 가구 때문에 못 가는 곳이 생기면 포기하고 false
static func _place(w: Sector, rng: RandomNumberGenerator, building: Rect2i, c: Vector2i, id: String, rot := -1) -> bool:
	w.set_tile(c, "u")
	if not _still_joined(w, c) and not _all_reachable(w, building):
		w.set_tile(c, "f")
		return false
	# 등을 댈 벽이 어느 쪽인지: 0 = 위(y-1), 1 = 오른쪽(x+1), 2 = 아래(y+1), 3 = 왼쪽(x-1)
	if rot < 0:
		rot = 0
		var sides: Array[Vector2i] = [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]
		for k in 4:
			if w.tile_at(c + sides[k]) == "w" or w.walled(c, WorldMap.DIRS.find(sides[k])):
				rot = k
				break
	var loot_kind: String = FURNITURE[id]["loot"]
	w.furniture[c] = {
		"type": id, "rot": rot,
		"items": roll(rng, loot_kind, w.tier) if rng.randf() < left_over(w.tier) else {},
		"searched": loot_kind == "",
	}
	return true


## 이 칸을 막아도 바로 둘레 여덟 칸만으로 길이 이어지는지. 이어지면 건물 전체를 훑어볼 필요가 없어요.
static func _still_joined(w: Sector, c: Vector2i) -> bool:
	const RING: Array[Vector2i] = [Vector2i(0, -1), Vector2i(1, -1), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1), Vector2i(-1, 1), Vector2i(-1, 0), Vector2i(-1, -1)]
	var free: Array[bool] = []
	for d in RING:
		free.append("fod".contains(w.tile_at(c + d)))
	# 둘레를 한 바퀴 돌면서 끊긴 토막을 세요. 이 칸에서 바로 갈 수 있던 칸이 든 토막이 하나면 돼요. 얇은 벽도 토막을 끊어요.
	var next: Array[bool] = []           # i번째에서 다음 칸으로 이어지는지
	for i in 8:
		var j := (i + 1) % 8
		next.append(free[i] and free[j] and not w.walled(c + RING[i], WorldMap.DIRS.find(RING[j] - RING[i])))
	var start := next.find(false)
	if start < 0:
		return true
	var parts := 0
	var used := false
	for i in range(1, 9):
		var k := (start + i) % 8
		if k % 2 == 0 and free[k] and not used and not w.walled(c, WorldMap.DIRS.find(RING[k])):
			used = true
			parts += 1
		if not next[k]:
			used = false
	return parts == 1


## 건물 안의 바닥과 문 칸이 전부 서로 이어져 있는지
static func _all_reachable(w: Sector, r: Rect2i) -> bool:
	var total := 0
	var start := Vector2i(-1, -1)
	for y in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			if "fod".contains(w.tile_at(Vector2i(x, y))):
				total += 1
				start = Vector2i(x, y)
	if total == 0:
		return true
	var seen := {start: true}
	var queue: Array[Vector2i] = [start]
	var head := 0
	while head < queue.size():
		var c := queue[head]
		head += 1
		for k in 4:
			var nb: Vector2i = c + WorldMap.DIRS[k]
			if not seen.has(nb) and r.has_point(nb) and "fod".contains(w.tile_at(nb)) and not w.walled(c, k):
				seen[nb] = true
				queue.append(nb)
	return queue.size() == total


## 무게(weights)에 따라 하나를 골라요.
static func _pick(rng: RandomNumberGenerator, ids: Array, weights: Array) -> String:
	var total := 0
	for n: int in weights:
		total += n
	var r := rng.randi_range(0, total - 1)
	for i in ids.size():
		r -= weights[i]
		if r < 0:
			return ids[i]
	return ids[0]


## 아직 아무도 털지 않은 가구의 비율. 시작 마을 둘레는 벌써 많이 털렸고, 멀고 위험한 곳일수록 남아 있어요.
static func left_over(far: float) -> float:
	return clampf(lerpf(0.5, 0.75, far) * Difficulty.loot_pct / 100.0 * float(Era.info()["loot"]), 0.05, 0.98)


## 가구를 뒤졌을 때 나올 물건을 정해요. far = 시작 지점에서 먼 정도(0~1): 멀수록 조금 더 나와요.
static func roll(rng: RandomNumberGenerator, kind: String, far: float) -> Dictionary:
	var items := {}
	var bonus := 1 if far > 0.55 and rng.randf() < 0.5 else 0
	match kind:
		"food":
			if rng.randf() < 0.65:
				items["food"] = 1 + bonus
		"snack":
			# 전기가 나가서 상하지 않은 것만 조금 남았어요.
			if rng.randf() < 0.3:
				items["food"] = 1
		"kitchen":
			if rng.randf() < 0.45:
				items["food"] = 1
			if rng.randf() < 0.15:
				items["bandage"] = 1
			if rng.randf() < 0.1:
				items["w:knife"] = 1
		"clothes":
			if rng.randf() < 0.1:
				items["a:jacket"] = 1
			elif rng.randf() < 0.05:
				items["a:helmet"] = 1
			if rng.randf() < 0.3:
				items["bandage"] = 1
			if rng.randf() < 0.45:
				items["a:" + _pick(rng, ["scarf", "cargo", "gloves", "sneakers", "schoolbag", "glasses", "watch", "leatherpants", "hikebag", "jeans", "raincoat",
					"flannel", "hoodie", "darkhood", "beanie", "blazer", "waistcoat", "dresspants", "dressshoes", "tracktop", "trackpants", "strawhat", "bibs", "rubberboots"], [5, 4, 3, 3, 3, 3, 4, 1, 1, 2, 3, 2, 2, 1, 2, 1, 1, 2, 2, 1, 1, 1, 1, 1])] = 1
		"books":
			# 책장: 기술 경험치를 주는 책이나, 탈것 교본이 나와요.
			var r := rng.randf()
			if r < 0.33:
				items["book"] = 1
			elif r < 0.6:
				items["book:" + Books.roll(rng)] = 1
			elif r < 0.7:
				items["citymap"] = 1
		"desk":
			if rng.randf() < 0.05:
				items["citymap"] = 1
			if rng.randf() < 0.35:
				items["money"] = rng.randi_range(3, 15)
			if rng.randf() < 0.25:
				items["scrap"] = 1
			if rng.randf() < 0.04 + far * 0.05:
				items["ammo:9mm"] = rng.randi_range(2, 5)
			if rng.randf() < 0.05:
				items["book:" + Books.roll(rng)] = 1
			if rng.randf() < 0.14:
				items["a:" + _pick(rng, ["watch", "glasses"], [3, 2])] = 1
		"medicine":
			if rng.randf() < 0.7:
				items["bandage"] = rng.randi_range(1, 2)
		"herbs":                       # 서랍마다 난수를 뽑아야 옆 서랍과 달라져요
			if rng.randf() < 0.2:
				items["bandage"] = 1
		"goods":
			for i in rng.randi_range(1, 2) + bonus:
				var pick: String = ["food", "bandage", "plank", "scrap", "scrap"][rng.randi_range(0, 4)]
				items[pick] = items.get(pick, 0) + 1
		"cash":
			items["money"] = rng.randi_range(10, 45)
			if rng.randf() < 0.12:
				items["citymap"] = 1      # 계산대 옆에 꽂아 두고 팔던 지도
		"parts":
			if rng.randf() < 0.8:
				items["scrap"] = rng.randi_range(1, 3) + bonus
			if rng.randf() < 0.3:
				items["part"] = 1
			if rng.randf() < 0.3:
				items["plank"] = rng.randi_range(1, 2)
			if rng.randf() < 0.2:
				items["fuel"] = 1
		"planks":
			items["plank"] = rng.randi_range(1, 3)
			if rng.randf() < 0.4:
				items["scrap"] = 1
			if rng.randf() < 0.12:
				items["fuel"] = 1
		"locker":
			if rng.randf() < 0.3:
				items["bandage"] = 1
			if rng.randf() < 0.25:
				items["food"] = 1
			if rng.randf() < 0.12:
				items["a:jacket"] = 1
			if rng.randf() < 0.2:
				items["money"] = rng.randi_range(3, 20)
			if rng.randf() < 0.35:
				items["a:" + _pick(rng, ["pads", "shinguard", "gloves", "sneakers", "schoolbag", "watch", "guardshirt", "guardcap", "slacks", "scrubs", "scrubpants", "labcoat", "chefcoat", "chefpants", "toque", "courier", "couriercap", "leotard"], [6, 6, 4, 4, 4, 4, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1])] = 1
		"guns":
			# 경찰서 총기함: 탄약은 흔하고 총은 가끔
			if rng.randf() < 0.7:
				items["ammo:9mm"] = rng.randi_range(4, 10)
			if rng.randf() < 0.3:
				items["ammo:shell"] = rng.randi_range(2, 5)
			var r := rng.randf()
			if r < 0.2:
				items["w:pistol"] = 1
			elif r < 0.28:
				items["w:shotgun"] = 1
			elif r < 0.42:
				items["a:vest"] = 1
			if rng.randf() < 0.25:
				items["a:" + _pick(rng, ["pads", "shinguard", "gasmask", "policeshirt", "policecap", "huntvest", "huntcap"], [4, 4, 2, 2, 2, 1, 1])] = 1
		"arms":
			if rng.randf() < 0.6:
				items["ammo:rifle"] = rng.randi_range(4, 10)
			if rng.randf() < 0.4:
				items["ammo:9mm"] = rng.randi_range(6, 14)
			var r := rng.randf()
			if r < 0.15:
				items["w:rifle"] = 1
			elif r < 0.25:
				items["a:riot"] = 1
			elif r < 0.38:
				items["a:vest"] = 1
			if rng.randf() < 0.45:
				items["a:" + _pick(rng, ["armyhelmet", "armyboots", "armybag", "gasmask", "goggles", "fatigues", "camopants", "fieldcap"], [2, 4, 1, 2, 2, 2, 2, 2])] = 1
		"fire":
			if rng.randf() < 0.3:
				items["w:hatchet"] = 1
			if rng.randf() < 0.25:
				items["a:hardhat"] = 1
			if rng.randf() < 0.3:
				items["a:" + _pick(rng, ["gasmask", "workboots", "gloves", "firecoat", "firepants", "fireboots", "firehelmet"], [1, 2, 2, 2, 2, 2, 2])] = 1
			if rng.randf() < 0.5:
				items["bandage"] = rng.randi_range(1, 2)
		"tools":
			if rng.randf() < 0.6:
				items["part"] = rng.randi_range(1, 3)
			if rng.randf() < 0.5:
				items["scrap"] = rng.randi_range(1, 2) + bonus
			if rng.randf() < 0.35:
				items["fuel"] = 1
			if rng.randf() < 0.08:
				items["w:pipe"] = 1
			if rng.randf() < 0.3:
				items["a:" + _pick(rng, ["hardhat", "goggles", "dustmask", "gloves", "workboots", "cargo", "safetyvest", "overalls", "overallpants", "linejacket"], [2, 2, 3, 3, 2, 2, 1, 1, 1, 1])] = 1
		"cargo":
			var pick: String = ["food", "plank", "scrap", "bandage", "fuel"][rng.randi_range(0, 4)]
			items[pick] = 1 if pick == "fuel" else rng.randi_range(2, 4) + bonus
		"seat":
			if rng.randf() < 0.2:
				items["money"] = rng.randi_range(1, 8)
			if rng.randf() < 0.15:
				items["food"] = 1
			if rng.randf() < 0.06:
				items["book"] = 1
		"drinks":
			if rng.randf() < 0.6:
				items["food"] = 1
			if rng.randf() < 0.4:
				items["money"] = rng.randi_range(5, 25)
		"museum":
			if rng.randf() < 0.35:
				items["money"] = rng.randi_range(20, 60)
			if rng.randf() < 0.3:
				items["book:" + Books.roll(rng)] = 1
			if rng.randf() < 0.08:
				items["w:hatchet"] = 1
		"firstaid":
			items["bandage"] = rng.randi_range(2, 4)
	return Items.add_loot(Arsenal.add_loot(items, rng, kind), rng, kind, far)
