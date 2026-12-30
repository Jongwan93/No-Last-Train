class_name Villages
extends RefCounted
## 작은 마을 서른 곳. 마을마다 벽과 지붕의 색, 길거리, 밭, 가게, 한복판의 상징물이 저마다 달라요.
## 성격(how)은 themes.gd의 것을 빌리고, 여기 적은 것으로 덮어써요. 상징물의 그림은 tools/art/village_props.gd
##   wall = 건물 갈래 → 바깥벽, tint = 칠하는 벽의 색, top = 뾰족지붕의 색, look = streets.gd의 LOOK에 덮을 것
##   shops = 가게 거리의 건물, lawn = 풀밭에 하나둘 놓는 것, crop = 집 사이 밭에 줄지어 심은 것, tree = 가로수, line = 처음 들어설 때의 한 줄
##   heart = 한복판 구역의 배치 (places.gd의 LAYOUTS와 같은 문법에 pond, rows, ring이 더 있어요)
##     ["rows", 이름, x, y, 폭, 깊이, 줄 사이], ["ring", 이름, 가운데 x, y, 반지름, 몇 개]

const LIST := {
	"킹스포드": {"how": "clap", "wall": {"shop": ["brownstone"], "home": ["brownstone"], "flat": ["brownstone"]}, "top": ["4a4e55", "3e4248"], "line": "무너진 성채가 마을을 내려다본다",
		"look": {"walk": "walk_jazz", "wt": "dcdcd8", "road": "road_jazz", "rt": "d8d8d4", "curb": "8a8880", "verge": false, "lamp": "canal", "light": "ffd090", "things": ["ironplanter", "bench", "horsepost", "bollards"], "roof": [["roof", "555a60"], ["roof", "6c6a66"]]},
		"shops": ["bar", "bar", "house", "house", "shop", "bookstore", "restaurant", "grocer"], "lawn": ["founder", "stoneblocks"], "crop": "",
		"heart": [["ground", 5, 5, 56, 56, ","], ["ground", 26, 5, 6, 30, "."], ["ground", 22, 34, 20, 18, "."], ["m", "oldkeep", 24, 14, 0], ["b", 7, 8, 14, 12, "bar", 2], ["b", 7, 28, 13, 12, "house", 2], ["b", 44, 8, 13, 12, "bookstore", 2], ["b", 45, 28, 12, 13, "shop", 2], ["m", "stoneblocks", 37, 12, 0], ["m", "stoneblocks", 38, 24, 0], ["m", "founder", 32, 42, 0], ["trees", 6, 46, 52, 14, 0.06]]},
	"로즈힐": {"how": "clap", "wall": {"shop": ["victorian"], "home": ["victorian", "clapboard"], "flat": ["victorian"]}, "tint": ["f0b8c4", "f4d8dc", "e89aa8", "f4ece4"], "top": ["8c4a58", "a85c68"], "line": "시든 장미 냄새가 바람에 실려 온다",
		"look": {"wt": "f8dcdc", "rt": "ece0e0", "curb": "e8d0d0", "lamp": "magic", "light": "ffd8e0", "up": 138, "things": ["flowerbox", "birdbath", "flowerbox", "bench", "tulips"], "roof": [["roof", "c87a88"], ["roof", "e8d4d0"]]},
		"shops": ["cafe", "cafe", "house", "house", "house", "shop", "restaurant", "grocer"], "lawn": ["rosebed", "gazebo"], "crop": "rosebed",
		"heart": [["ground", 5, 5, 56, 56, ","], ["ground", 30, 5, 5, 56, "."], ["ground", 5, 30, 56, 5, "."], ["m", "rosedome", 26, 26, 0], ["rows", "rosebed", 9, 9, 18, 16, 3], ["rows", "rosebed", 38, 9, 18, 16, 3], ["rows", "rosebed", 9, 38, 18, 9, 3], ["b", 8, 49, 16, 10, "cafe", 2], ["b", 40, 40, 16, 13, "house", 2]]},
	"윈터셋": {"how": "farm", "wall": {"shop": ["clapboard"], "home": ["clapboard"], "flat": ["clapboard"]}, "tint": ["f4f2ec", "a84838", "f0ece0"], "top": ["4a4a4e", "5a3a34"], "line": "붉은 지붕 다리가 마른 개울 위에 놓여 있다",
		"look": {"road": "road_farm", "lamp": "clap", "curb": "b0a890", "things": ["picket", "haybale", "ruralbox", "bench"], "roof": [["roof", "a04a3c"], ["roof", "d8d4c8"]]},
		"shops": ["house", "house", "house", "grocer", "garage", "cafe", "shop"], "lawn": ["hayround", "wagon"], "crop": "cornrow",
		"heart": [["ground", 5, 5, 56, 56, ","], ["ground", 26, 5, 8, 56, ":"], ["ground", 5, 30, 19, 4, "."], ["ground", 37, 30, 24, 4, "."], ["m", "coverbridge", 21, 27, 0], ["b", 8, 9, 15, 13, "house", 2], ["b", 39, 9, 17, 13, "grocer", 1], ["rows", "cornrow", 8, 40, 14, 18, 2], ["m", "hayround", 40, 40, 0], ["m", "hayround", 45, 43, 0], ["m", "hayround", 51, 39, 0], ["m", "wagon", 44, 50, 0], ["trees", 38, 48, 22, 12, 0.05]]},
	"오크헤이븐": {"how": "log", "wall": {"shop": ["timber"], "home": ["log", "timber"], "flat": ["log"]}, "top": ["4c5a34", "5c6a3e"], "line": "천 년 묵은 참나무가 지붕들 위로 솟아 있다",
		"look": {"walk": "walk_garden", "wt": "d8dcc8", "road": "road_farm", "curb": "7a7450", "lamp": "spa", "things": ["mossball", "bench", "trunkflowers", "hedge"], "roof": [["grass", "c8d4a8"], ["grass", "d8dcb8"]]},
		"shops": ["house", "house", "cafe", "bookstore", "shop", "grocer"], "lawn": ["logpile", "beehives"], "crop": "",
		"heart": [["ground", 5, 5, 56, 56, ","], ["trees", 5, 5, 56, 56, 0.09], ["ground", 24, 24, 18, 18, ","], ["ground", 31, 5, 3, 20, "."], ["ground", 42, 32, 19, 3, "."], ["m", "greatoak", 24, 24, 0], ["ring", "beehives", 33, 33, 13, 5], ["b", 8, 8, 13, 12, "cafe", 1], ["b", 45, 9, 12, 12, "house", 2], ["b", 9, 44, 13, 12, "house", 2]]},
	"블랙우드": {"how": "log", "wall": {"shop": ["log"], "home": ["log"], "flat": ["log"]}, "top": ["2c2c30", "34302c"], "line": "베다 만 통나무 냄새가 난다",
		"look": {"walk": "walk_western", "wt": "a8a098", "rt": "b0a89c", "curb": "4a3c2c", "lamp": "rust", "light": "ffa860", "things": ["woodpile", "barrels", "woodpile", "scrap"], "roof": [["roof", "3c3a3a"], ["roof", "4c4238"]]},
		"shops": ["bar", "garage", "garage", "house", "house", "warehouse", "grocer"], "lawn": ["logpile", "logpile"], "crop": "",
		"heart": [["ground", 5, 5, 56, 56, "."], ["m", "sawmill", 21, 10, 0], ["rows", "logpile", 8, 8, 13, 20, 4], ["rows", "logpile", 40, 8, 18, 12, 4], ["b", 8, 38, 16, 13, "warehouse", 1], ["b", 42, 28, 15, 13, "garage", 1], ["b", 42, 47, 15, 11, "bar", 1], ["v", "truck", 30, 30, 0.0, 0.5], ["v", "pickup", 34, 42, 1.0, 0.6], ["v", "truck", 28, 54, 0.0, 0.7]]},
	"페어뷰": {"how": "clap", "wall": {"shop": [""], "home": ["clapboard"], "flat": ["clapboard"]}, "tint": ["c8dcc0", "e4ecd8", "a8c4a0"], "top": ["3f6a4a", "4c7a58"], "line": "나무 전망대 꼭대기에 깃발이 아직 펄럭인다",
		"look": {"walk": "walk_garden", "wt": "f0f0e4", "curb": "d0d4c0", "lamp": "garden", "things": ["viewer", "bench", "picket", "bikerack"], "roof": [["roof", "7a9a7c"], ["roof", "c8d0b8"]]},
		"shops": ["drugstore", "cafe", "motel", "motel", "house", "house", "shop", "restaurant"], "lawn": ["parasol", "sunflowers"], "crop": "sunflowers",
		"heart": [["ground", 5, 5, 56, 56, ","], ["ground", 30, 5, 5, 26, "."], ["ground", 24, 24, 17, 17, "."], ["m", "lookout", 28, 26, 0], ["rows", "sunflowers", 8, 40, 48, 18, 3], ["b", 8, 8, 16, 13, "motel", 2], ["b", 42, 8, 14, 13, "cafe", 1], ["v", "camper", 12, 28, 0.0, 0.3], ["v", "suv", 50, 28, 0.0, 0.3]]},
	"실버레이크": {"how": "alpine", "wall": {"shop": ["timber", "loft"], "home": ["timber"], "flat": ["timber"]}, "top": ["5a6a78", "6a7884"], "line": "멈춘 은광의 도르래가 삐걱거린다",
		"look": {"walk": "walk_glass", "wt": "d4dce0", "road": "road_spa", "rt": "dce4ea", "curb": "98a4ac", "lamp": "glass", "light": "e0ecff", "up": 130, "things": ["barrels", "bollard", "bench", "viewer"], "hang": [], "roof": [["roof", "8494a0"], ["roof", "a8b4bc"]]},
		"shops": ["bar", "bar", "house", "house", "shop", "motel", "warehouse"], "lawn": ["stoneblocks", "wagon"], "crop": "",
		"heart": [["ground", 5, 5, 56, 56, "."], ["ground", 5, 40, 32, 21, ","], ["pond", 8, 43, 26, 16], ["m", "silverlode", 23, 12, 0], ["m", "wagon", 38, 20, 0], ["m", "wagon", 42, 22, 0], ["m", "stoneblocks", 40, 12, 0], ["b", 8, 8, 14, 13, "warehouse", 1], ["b", 45, 28, 13, 13, "bar", 2], ["b", 44, 46, 14, 12, "house", 2], ["trees", 5, 40, 32, 4, 0.1]]},
	"이스트포트": {"how": "harbor", "wall": {"shop": ["clapboard", "victorian"], "home": ["clapboard"], "flat": ["clapboard"]}, "tint": ["d8e4ec", "8ab0c8", "f4f4f0", "5a84a4"], "top": ["2f4a60", "3c5a70"], "tree": "", "line": "뭍 한가운데에 돛배 한 척이 서 있다",
		"look": {"ave": "", "walk": "walk_western", "wt": "d8e0e4", "curb": "9ab0bc", "lamp": "harbor", "things": ["crabpots", "lifering", "bollard", "crabpots"], "hang": [], "big": [], "roof": [["roof", "5a7c94"], ["roof", "d0dce0"]]},
		"shops": ["barber", "restaurant", "restaurant", "shop", "house", "house", "bar", "garage"], "lawn": ["slipboat", "potstack", "netheap"], "crop": "netrack",
		"heart": [["ground", 5, 5, 56, 56, ","], ["ground", 24, 5, 18, 56, "."], ["m", "beachedship", 27, 19, 0], ["m", "slipboat", 46, 28, 0], ["m", "slipboat", 53, 30, 0], ["rows", "netrack", 8, 26, 13, 12, 4], ["m", "netheap", 9, 40, 0], ["m", "potstack", 14, 41, 0], ["m", "buoys", 9, 44, 0], ["b", 8, 8, 13, 13, "restaurant", 2], ["b", 45, 8, 13, 13, "shop", 2], ["b", 8, 48, 13, 11, "house", 1], ["b", 45, 48, 13, 11, "garage", 1]]},
	"그린밸리": {"how": "garden", "wall": {"shop": ["garden", "clapboard"], "home": ["clapboard"], "flat": ["garden"]}, "tint": ["dce8c8", "b8cc98", "f0f0e0"], "top": ["5a7a3c", "6c8a48"], "tree": "", "line": "유리 온실을 뚫고 풀이 자라 있다",
		"look": {"ave": "", "walk": "walk_garden", "wt": "e4f0d8", "rt": "e0e8d8", "curb": "b8c8a0", "lamp": "garden", "things": ["hedge", "planter", "mossball", "hedge"], "hang": [], "roof": [["grass", "d8e8c0"], ["grass", "c0d8a4"]]},
		"shops": ["grocer", "grocer", "house", "house", "cafe", "shop"], "lawn": ["beehives", "pumpkins"], "crop": "vines",
		"heart": [["ground", 5, 5, 56, 56, ","], ["ground", 5, 26, 56, 4, "."], ["m", "glasshouse", 8, 10, 0], ["m", "glasshouse", 26, 10, 0], ["m", "glasshouse", 44, 10, 0], ["m", "glasshouse", 8, 34, 0], ["m", "glasshouse", 26, 34, 0], ["b", 45, 34, 13, 13, "grocer", 1], ["rows", "vines", 8, 47, 32, 12, 3], ["m", "beehives", 46, 52, 0], ["m", "beehives", 51, 54, 0]]},
	"하이랜드": {"how": "clap", "wall": {"shop": ["brownstone", "loft"], "home": ["brownstone"], "flat": ["brownstone"]}, "top": ["6a7a44", "7c8450"], "line": "언덕 위에 선돌이 둥글게 서 있다",
		"look": {"walk": "walk_farm", "wt": "c8ccc4", "road": "road_alpine", "rt": "d0d4cc", "curb": "7c8078", "verge": true, "lamp": "western", "things": ["stonelantern", "bench", "trough"], "roof": [["grass", "b8c498"], ["roof", "6c6c68"]]},
		"shops": ["bar", "house", "house", "house", "grocer", "shop"], "lawn": ["menhir", "trilith"], "crop": "",
		"heart": [["ground", 5, 5, 56, 56, ","], ["ground", 31, 5, 3, 24, "."], ["ring", "trilith", 33, 33, 11, 7], ["ring", "menhir", 33, 33, 17, 11], ["m", "stoneblocks", 32, 32, 0], ["b", 7, 7, 13, 11, "house", 1], ["b", 47, 7, 12, 11, "bar", 1], ["b", 7, 49, 12, 11, "house", 1]]},
	"선셋베이": {"how": "diner", "wall": {"shop": ["resort"], "home": ["clapboard", "resort"], "flat": ["resort"]}, "tint": ["f8b888", "f4d888", "f89a88", "88d0c4"], "top": ["b0955c", "c8a868"], "tree": "palm", "line": "아무도 없는 해변 술집에 전구가 줄지어 걸려 있다",
		"look": {"wt": "fce8d0", "curb": "f0dcc0", "lamp": "harbor", "light": "ffd0a0", "things": ["flamingo", "lifering", "flamingo", "popcorn"], "roof": [["roof", "f0c4a0"], ["roof", "a8d8cc"]]},
		"shops": ["laundromat", "motel", "motel", "bar", "bar", "restaurant", "cafe", "shop", "house"], "lawn": ["parasol", "bigsurf"], "crop": "",
		"heart": [["ground", 5, 5, 56, 56, "."], ["pond", 7, 37, 52, 22], ["m", "tikibar", 27, 18, 0], ["m", "bigsurf", 24, 30, 0], ["m", "bigsurf", 39, 30, 0], ["rows", "parasol", 8, 34, 14, 2, 3], ["rows", "parasol", 44, 34, 14, 2, 3], ["ring", "palm", 32, 23, 9, 9], ["b", 8, 8, 14, 13, "motel", 2], ["b", 44, 8, 14, 13, "motel", 2], ["v", "sports", 26, 10, 0.0, 0.3], ["v", "camper", 38, 10, 0.0, 0.3]]},
	"체스터필드": {"how": "campus", "wall": {"shop": ["loft"], "home": ["brownstone", ""], "flat": ["loft"]}, "top": ["7c3c30", "6a342c"], "line": "시계탑의 바늘이 세 시에 멈춰 있다",
		"look": {"ave": "", "walk": "walk_canal", "wt": "e8d0c4", "road": "road_canal", "rt": "ecdcd4", "curb": "a89084", "lamp": "jazz", "light": "ffd8a0", "things": ["clock", "bookbox", "bench", "mailbox"], "roof": [["roof", "8a4c3e"], ["roof", "9c948c"]]},
		"shops": ["barber", "shop", "shop", "bookstore", "cafe", "office", "house", "grocer", "restaurant"], "lawn": ["founder"], "crop": "",
		"heart": [["ground", 5, 5, 56, 56, "."], ["m", "brickclock", 28, 26, 0], ["ground", 23, 38, 20, 12, ","], ["trees", 23, 38, 20, 12, 0.08], ["b", 7, 7, 15, 13, "office", 3], ["b", 24, 7, 16, 13, "bookstore", 2], ["b", 43, 7, 15, 13, "shop", 2], ["b", 7, 25, 13, 14, "cafe", 2], ["b", 45, 25, 13, 14, "restaurant", 2], ["b", 7, 44, 13, 14, "shop", 2], ["b", 45, 44, 13, 14, "grocer", 2], ["m", "founder", 32, 43, 0]]},
	"버치우드": {"how": "alpine", "wall": {"shop": ["log", "timber"], "home": ["log"], "flat": ["log"]}, "top": ["3a2a20", "2f2a28"], "line": "겹겹이 지붕을 얹은 나무 교회가 서 있다",
		"look": {"walk": "walk_western", "wt": "ece8e0", "road": "road_western", "rt": "ece8e0", "curb": "6a5a48", "lamp": "log", "things": ["trunkflowers", "stonelantern", "woodpile"], "mid": ["trunkflowers", "k"], "hang": [], "roof": [["walk_western", "b8a894"], ["roof", "54443a"]]},
		"shops": ["house", "house", "house", "cafe", "shop", "motel"], "lawn": ["logpile", "menhir"], "crop": "",
		"heart": [["ground", 5, 5, 56, 56, ","], ["trees", 5, 5, 56, 56, 0.07], ["ground", 27, 14, 14, 34, ","], ["ground", 31, 37, 5, 24, "."], ["m", "stavechurch", 27, 21, 0], ["rows", "tomb", 10, 26, 13, 20, 4], ["b", 8, 8, 13, 12, "house", 2], ["b", 46, 8, 12, 12, "house", 2], ["b", 45, 45, 13, 12, "cafe", 1], ["m", "logpile", 46, 26, 0], ["m", "logpile", 52, 26, 0]]},
	"마운트홀리": {"how": "clap", "wall": {"shop": ["clapboard"], "home": ["clapboard"], "flat": ["clapboard"]}, "tint": ["f8f6f0", "f0eee8", "e8e8ea"], "top": ["4a5058", "565c66"], "line": "하얀 첨탑이 어디서나 보인다",
		"look": {"walk": "walk_magic", "wt": "f4f0ec", "curb": "e8e4dc", "lamp": "campus", "things": ["bench", "flowerbox", "notice", "birdbath"], "roof": [["roof", "dcdcdc"], ["roof", "7c848c"]]},
		"shops": ["house", "house", "house", "bookstore", "cafe", "grocer"], "lawn": ["tomb", "gazebo"], "crop": "",
		"heart": [["ground", 5, 5, 56, 56, ","], ["ground", 30, 36, 6, 25, "."], ["m", "whitechurch", 27, 18, 0], ["fence", 7, 24, 18, 26, [[24, 36], [24, 37], [24, 38]]], ["rows", "tomb", 9, 27, 13, 21, 4], ["trees", 42, 30, 18, 14, 0.12], ["b", 8, 8, 14, 12, "house", 2], ["b", 44, 8, 14, 12, "house", 2], ["b", 44, 46, 14, 12, "bookstore", 1], ["v", "van", 40, 44, 1.57, 0.3]]},
	"리버사이드": {"how": "canal", "wall": {"shop": ["timber", "gable"], "home": ["gable"], "flat": ["gable"]}, "tint": ["e8dcc0", "c8b088", "d8c8a4"], "top": ["7a4a38", "8a5a44"], "tree": "", "line": "물레방아가 천천히 돌다 멈춘다",
		"look": {"ave": "", "walk": "walk_farm", "wt": "ece4d4", "rt": "dcd4c8", "curb": "988c78", "lamp": "farm", "things": ["bollards", "flowerbox", "kegs", "bench"], "bikes": false, "roof": [["roof", "9a6048"], ["walk_campus", "d8c4ac"]]},
		"shops": ["restaurant", "cafe", "house", "house", "house", "shop", "grocer"], "lawn": ["wagon", "hayround"], "crop": "lavender",
		"heart": [["ground", 5, 5, 56, 56, ","], ["water"], ["ground", 5, 35, 56, 4, "."], ["m", "watermill", 18, 21, 0], ["over", "bunting", 24, 36, 0, 1, 3], ["b", 6, 8, 14, 13, "restaurant", 2], ["b", 46, 8, 12, 13, "house", 2], ["b", 46, 44, 12, 13, "house", 3], ["rows", "lavender", 8, 42, 24, 16, 2]]},
	"코퍼힐": {"how": "rust", "wall": {"shop": ["loft"], "home": ["", "brownstone"], "flat": ["loft"]}, "tint": ["b06a48", "c88a60"], "top": ["4f8a78", "5a9482"], "line": "푸르게 녹슨 구리 지붕들이 늘어서 있다",
		"look": {"ave": "", "walk": "walk_rust", "wt": "ecd0bc", "road": "road_rust", "rt": "ecd4c4", "curb": "9a6a4c", "lamp": "rust", "things": ["barrels", "scrap", "dumpster"], "hang": [], "big": [], "roof": [["roof", "5c9484"], ["roof", "a8684a"]]},
		"shops": ["laundromat", "garage", "garage", "bar", "bar", "warehouse", "house", "house", "shop"], "lawn": ["container", "stoneblocks"], "crop": "",
		"heart": [["ground", 5, 5, 56, 56, "."], ["m", "smelter", 24, 18, 0], ["rows", "container", 8, 26, 14, 10, 3], ["b", 8, 8, 15, 13, "warehouse", 2], ["b", 42, 8, 16, 13, "garage", 1], ["b", 44, 28, 14, 13, "bar", 2], ["b", 8, 44, 16, 14, "warehouse", 1], ["m", "bigtank", 44, 48, 0], ["m", "silo", 52, 48, 0], ["v", "dump", 30, 38, 0.0, 0.6], ["v", "truck", 32, 50, 0.0, 0.6]]},
	"화이트록": {"how": "clap", "wall": {"shop": ["victorian"], "home": ["clapboard"], "flat": ["victorian"]}, "tint": ["fcfcf8", "f8f8f4", "f4f6f8"], "top": ["2f6aa8", "3f7ab4"], "line": "새하얀 집들 위로 파란 돔이 빛난다",
		"look": {"walk": "walk_harbor", "wt": "fcfcfc", "rt": "f4f4f4", "curb": "f0f0ec", "lamp": "alpine", "things": ["flowerbox", "planter", "bench"], "verge": false, "roof": [["roof", "f4f4f0"], ["roof", "5a8ec0"]]},
		"shops": ["drugstore", "restaurant", "cafe", "cafe", "motel", "house", "house", "shop"], "lawn": ["parasol", "stoneblocks"], "crop": "vines",
		"heart": [["ground", 5, 5, 56, 56, "."], ["m", "whitedome", 25, 18, 0], ["ground", 24, 40, 18, 18, ","], ["m", "fountain", 30, 45, 0], ["rows", "terrace", 44, 26, 13, 12, 4], ["b", 8, 8, 15, 13, "cafe", 1], ["b", 42, 8, 16, 13, "restaurant", 2], ["b", 8, 26, 13, 12, "house", 2], ["b", 8, 44, 13, 13, "house", 1], ["b", 45, 44, 13, 13, "motel", 2]]},
	"플레전트": {"how": "clap", "wall": {"shop": ["", "clapboard"], "home": ["clapboard"], "flat": ["clapboard"]}, "tint": ["f8e8a0", "a8d8e8", "f8c8c8", "c0e4b8"], "top": ["7a5a48", "5c6470"], "line": "웃는 얼굴의 급수탑이 마을을 내려다본다",
		"look": {"wt": "fcf8e8", "curb": "f0e8c8", "lamp": "diner", "things": ["picket", "lemonade", "mailbox", "flamingo", "picket"], "roof": [["roof", "e8d060"], ["roof", "d8d4cc"]]},
		"shops": ["drugstore", "house", "house", "house", "grocer", "cafe", "shop", "convenience"], "lawn": ["parasol", "sunflowers"], "crop": "",
		"heart": [["ground", 5, 5, 56, 56, ","], ["ground", 5, 31, 56, 4, "."], ["m", "smiletower", 28, 23, 0], ["fence", 7, 7, 20, 20, [[16, 26], [17, 26]]], ["b", 10, 9, 13, 12, "house", 2], ["fence", 39, 7, 20, 20, [[48, 26], [49, 26]]], ["b", 42, 9, 13, 12, "house", 2], ["fence", 7, 38, 20, 21, [[16, 38], [17, 38]]], ["b", 10, 44, 13, 12, "house", 2], ["fence", 39, 38, 20, 21, [[48, 38], [49, 38]]], ["b", 42, 44, 13, 12, "house", 2], ["m", "gazebo", 30, 42, 0], ["v", "suv", 24, 33, 0.0, 0.2]]},
	"메도우브룩": {"how": "farm", "wall": {"shop": ["clapboard"], "home": ["clapboard"], "flat": ["clapboard"]}, "tint": ["f4f0e4", "dce4f0", "b8ccdc"], "top": ["2f5fa8", "44689c"], "line": "집채만 한 우유병이 길가에 서 있다",
		"look": {"walk": "walk_clap", "wt": "f0f4f0", "road": "road_farm", "lamp": "clap", "things": ["milkcans", "trough", "milkcans", "ruralbox"], "roof": [["roof", "6a8cb8"], ["roof", "ece8dc"]]},
		"shops": ["grocer", "grocer", "cafe", "house", "house", "garage"], "lawn": ["cowstatue", "hayround"], "crop": "",
		"heart": [["ground", 5, 5, 56, 56, ","], ["ground", 29, 5, 6, 56, "."], ["m", "milkbottle", 28, 26, 0], ["fence", 7, 28, 18, 30, [[24, 40], [24, 41]]], ["m", "cowstatue", 9, 32, 0], ["m", "cowstatue", 16, 37, 0], ["m", "cowstatue", 10, 46, 0], ["m", "hayround", 19, 50, 0], ["m", "hayround", 14, 53, 0], ["b", 8, 8, 16, 14, "warehouse", 1], ["b", 41, 8, 16, 13, "grocer", 1], ["b", 42, 28, 15, 12, "cafe", 1], ["rows", "hayround", 41, 46, 16, 11, 4]]},
	"이글네스트": {"how": "western", "wall": {"shop": ["western", "log"], "home": ["log"], "flat": ["western"]}, "tint": ["7a5a40", "8c6a4c"], "top": ["5a3a2c", "4c342a"], "line": "바위 위의 독수리가 날개를 펴고 있다",
		"look": {"ave": "", "walk": "walk_alpine", "wt": "d8c8b8", "rt": "dcc8b4", "lamp": "log", "things": ["wanted", "kegs", "trunkflowers", "viewer"], "roof": [["roof", "7c5a44"], ["roof", "9a7a5c"]]},
		"shops": ["motel", "motel", "bar", "shop", "garage", "house"], "lawn": ["menhir", "totem"], "crop": "",
		"heart": [["ground", 5, 5, 56, 56, ","], ["ground", 22, 22, 22, 20, "."], ["ground", 31, 5, 4, 18, "."], ["m", "eagle", 26, 24, 0], ["ring", "totem", 33, 30, 9, 8], ["trees", 6, 44, 54, 16, 0.12], ["b", 8, 8, 15, 12, "motel", 2], ["b", 42, 8, 16, 12, "shop", 2], ["b", 46, 26, 12, 12, "bar", 1], ["b", 7, 26, 12, 12, "house", 1], ["v", "motorcycle", 26, 38, 0.0, 0.2], ["v", "motorcycle", 28, 38, 0.0, 0.4], ["v", "motorcycle", 30, 38, 0.0, 0.2]]},
	"시더폴스": {"how": "log", "wall": {"shop": ["clapboard"], "home": ["log", "clapboard"], "flat": ["log"]}, "tint": ["a83c30", "8c3428", "c85a44"], "top": ["2f5a3a", "3a6644"], "line": "도끼를 멘 거인 나무꾼이 웃고 있다",
		"look": {"walk": "walk_western", "wt": "ecd8c8", "lamp": "western", "things": ["woodpile", "barrels", "bench", "signpost"], "roof": [["roof", "4a6c50"], ["roof", "98483a"]]},
		"shops": ["bar", "restaurant", "restaurant", "house", "house", "garage", "shop"], "lawn": ["logpile", "totem"], "crop": "",
		"heart": [["ground", 5, 5, 56, 56, ","], ["water"], ["ground", 22, 5, 22, 26, "."], ["m", "lumberjack", 29, 18, 0], ["m", "logpile", 24, 27, 0], ["m", "logpile", 38, 27, 0], ["m", "logpile", 24, 12, 0], ["m", "logpile", 38, 12, 0], ["ground", 30, 31, 4, 30, "."], ["trees", 6, 38, 23, 5, 0.12], ["trees", 36, 38, 24, 5, 0.12], ["trees", 21, 44, 8, 16, 0.18], ["trees", 36, 44, 9, 16, 0.18], ["b", 7, 8, 13, 13, "restaurant", 1], ["b", 46, 8, 12, 13, "house", 2], ["b", 7, 45, 13, 12, "house", 1], ["b", 46, 45, 12, 12, "bar", 1]]},
	"윌로우크릭": {"how": "western", "wall": {"shop": ["western"], "home": ["western"], "flat": ["western"]}, "tint": ["d8b888", "c89868", "e0c8a0"], "top": ["7a5438", "8a6444"], "line": "낡은 증기 기관차가 선로 위에 멈춰 있다",
		"look": {"ave": "", "things": ["hitch", "kegs", "trough", "bench"], "lamp": "western", "wt": "f4e4cc", "rt": "f4e0c4", "roof": [["walk_western", "e4ccac"], ["roof", "b48c60"]]},
		"shops": ["barber", "bar", "bar", "shop", "motel", "grocer", "house"], "lawn": ["wagon", "windpump"], "crop": "",
		"heart": [["ground", 5, 5, 56, 56, "."], ["m", "steamtrain", 26, 29, 0], ["rows", "boxcar", 6, 31, 19, 2, 3], ["m", "waterstop", 46, 24, 0], ["m", "watertower", 48, 40, 0], ["b", 22, 12, 22, 12, "terminal", 1], ["b", 7, 10, 12, 12, "bar", 2], ["b", 47, 8, 12, 12, "motel", 2], ["b", 8, 42, 14, 12, "shop", 2], ["b", 26, 42, 14, 12, "grocer", 1], ["m", "wagon", 44, 54, 0]]},
	"호손": {"how": "campus", "wall": {"shop": ["gothic"], "home": ["victorian"], "flat": ["gothic"]}, "tint": ["6a6470", "8a7c88", "5c6068", "786a64"], "top": ["2c2a34", "343038"], "tree": "", "line": "지붕 없는 예배당에 안개가 고여 있다",
		"look": {"ave": "", "walk": "walk_jazz", "wt": "b8b8c0", "road": "road_jazz", "rt": "c0c0c8", "curb": "6c6c74", "lamp": "jazz", "light": "d8c0ff", "things": ["ironplanter", "stonelantern", "ironplanter"], "roof": [["roof", "3c3a44"], ["roof", "54525c"]]},
		"shops": ["bookstore", "bookstore", "house", "house", "house", "bar", "shop"], "lawn": ["tomb", "tomb"], "crop": "",
		"heart": [["ground", 5, 5, 56, 56, ","], ["ground", 31, 32, 4, 29, "."], ["m", "chapelruin", 26, 17, 0], ["rows", "tomb", 8, 22, 17, 36, 4], ["rows", "tomb", 41, 22, 17, 20, 4], ["trees", 6, 6, 54, 12, 0.06], ["b", 42, 46, 16, 13, "house", 3], ["fence", 6, 20, 54, 24, [[31, 43], [32, 43], [33, 43], [34, 43]]]]},
	"라임스톤": {"how": "rust", "wall": {"shop": ["brownstone"], "home": ["brownstone", ""], "flat": ["brownstone"]}, "tint": ["d8d0bc", "c8bea8"], "top": ["b0a48c", "9c927c"], "line": "돌가루가 지붕마다 하얗게 쌓여 있다",
		"look": {"ave": "", "walk": "walk_spa", "wt": "f4ecdc", "road": "road_farm", "rt": "f4f0e4", "curb": "d0c8b0", "lamp": "farm", "things": ["bollards", "scrap", "tires"], "hang": [], "big": [], "roof": [["roof", "d4cab4"], ["roof", "b8ae98"]]},
		"shops": ["garage", "warehouse", "warehouse", "house", "house", "bar", "grocer"], "lawn": ["stoneblocks", "stoneblocks"], "crop": "",
		"heart": [["ground", 5, 5, 56, 56, "."], ["m", "limekiln", 24, 10, 0], ["rows", "stoneblocks", 8, 26, 18, 18, 5], ["rows", "stoneblocks", 40, 26, 18, 12, 5], ["b", 8, 8, 14, 13, "warehouse", 1], ["b", 43, 8, 15, 13, "garage", 1], ["b", 42, 44, 16, 14, "warehouse", 1], ["b", 8, 48, 14, 11, "house", 1], ["v", "dump", 32, 26, 0.0, 0.6], ["v", "dump", 34, 40, 0.8, 0.6]]},
	"베이커스필": {"how": "farm", "wall": {"shop": ["timber", "clapboard"], "home": ["timber"], "flat": ["timber"]}, "tint": ["f0d8a8", "e8c488"], "top": ["b87838", "a86a34"], "line": "풍차 날개 끝에 찢어진 천이 매달려 있다",
		"look": {"walk": "walk_canal", "wt": "f4e0bc", "road": "road_farm", "rt": "f4e4c8", "curb": "c0a070", "lamp": "canal", "things": ["flowerbox", "kegs", "bench", "standee"], "big": [["terrace", 1]], "roof": [["roof", "c88c50"], ["roof", "e8d4a8"]]},
		"shops": ["cafe", "cafe", "cafe", "restaurant", "grocer", "house", "house"], "lawn": ["hayround", "wagon"], "crop": "cornrow",
		"heart": [["ground", 5, 5, 56, 56, ","], ["ground", 5, 28, 56, 4, "."], ["m", "flourmill", 25, 11, 0], ["m", "bigloaf", 26, 34, 0], ["rows", "cornrow", 40, 36, 18, 22, 2], ["b", 8, 9, 15, 13, "cafe", 2], ["b", 42, 9, 15, 13, "restaurant", 2], ["b", 8, 38, 15, 13, "grocer", 1], ["m", "hayround", 28, 48, 0], ["m", "hayround", 33, 50, 0], ["m", "wagon", 28, 54, 0]]},
	"스프링데일": {"how": "spa", "wall": {"shop": ["creole"], "home": ["creole", "clapboard"], "flat": ["creole"]}, "tint": ["cce4dc", "e8ece0", "a8ccc0"], "top": ["5a9486", "6aa090"], "tree": "cherry", "line": "둥근 회랑 안에서 물소리가 난다",
		"look": {"ave": "", "walk": "walk_hanok", "wt": "e4f0ec", "road": "road_spa", "rt": "e8f0ec", "curb": "a8b8b0", "lamp": "campus", "light": "e8fff4", "up": 130, "things": ["footbath", "bench", "planter"], "hang": [], "roof": [["roof", "7ab0a0"], ["roof", "e4e8e0"]]},
		"shops": ["herbshop", "motel", "motel", "motel", "cafe", "restaurant", "house"], "lawn": ["spring", "gazebo"], "crop": "",
		"heart": [["ground", 5, 5, 56, 56, ","], ["ground", 22, 22, 22, 22, "."], ["ground", 31, 5, 4, 18, "."], ["m", "springhouse", 27, 27, 0], ["m", "spring", 10, 30, 0], ["m", "spring", 14, 38, 0], ["m", "spring", 50, 32, 0], ["trees", 6, 46, 54, 14, 0.08], ["b", 8, 8, 16, 13, "motel", 2], ["b", 42, 8, 16, 13, "motel", 3]]},
	"노스필드": {"how": "farm", "wall": {"shop": [""], "home": ["clapboard"], "flat": ["clapboard"]}, "tint": ["dcdcd8", "a8b0b4", "c4ccd0"], "top": ["68707a", "7a828c"], "line": "바람개비 발전기가 소리 없이 서 있다",
		"look": {"walk": "walk_glass", "wt": "e8e8e4", "road": "", "rt": "dce0e4", "curb": "b0b4b4", "ave": "", "lamp": "garden", "light": "f0f8ff", "things": ["solartree", "ruralbox", "evcharger"], "big": [], "roof": [["roof", "98a4ac"], ["roof", "c8d0d4"]]},
		"shops": ["garage", "garage", "office", "house", "house", "convenience"], "lawn": ["turbine", "hayround"], "crop": "lavender",
		"heart": [["ground", 5, 5, 56, 56, ","], ["ground", 5, 30, 56, 4, "."], ["m", "turbine", 14, 20, 0], ["m", "turbine", 32, 16, 0], ["m", "turbine", 50, 20, 0], ["m", "turbine", 22, 44, 0], ["m", "turbine", 42, 46, 0], ["rows", "lavender", 8, 7, 18, 9, 2], ["rows", "lavender", 40, 7, 18, 9, 2], ["rows", "lavender", 8, 50, 46, 9, 2], ["b", 46, 36, 12, 9, "office", 1]]},
	"애플턴": {"how": "farm", "wall": {"shop": ["clapboard"], "home": ["clapboard", "log"], "flat": ["clapboard"]}, "tint": ["d85a48", "f4e4c8", "a8c480"], "top": ["7a2c28", "4c6a34"], "line": "집채만 한 사과가 썩지도 않고 놓여 있다",
		"look": {"wt": "f0e0c8", "lamp": "farm", "things": ["barrels", "lemonade", "ruralbox", "picket"], "roof": [["roof", "b8483c"], ["roof", "8aa460"]]},
		"shops": ["grocer", "grocer", "cafe", "bar", "house", "house"], "lawn": ["applecrates", "wagon"], "crop": "appletree",
		"heart": [["ground", 5, 5, 56, 56, ","], ["ground", 30, 5, 5, 26, "."], ["m", "bigapple", 27, 24, 0], ["rows", "appletree", 8, 24, 18, 34, 4], ["rows", "appletree", 40, 24, 18, 34, 4], ["m", "applecrates", 28, 38, 0], ["m", "applecrates", 34, 40, 0], ["m", "applecrates", 29, 46, 0], ["m", "wagon", 34, 48, 0], ["b", 8, 8, 15, 12, "grocer", 1], ["b", 42, 8, 15, 12, "house", 2]]},
	"크레스트뷰": {"how": "clap", "wall": {"shop": ["", "loft"], "home": ["brownstone", "clapboard"], "flat": [""]}, "tint": ["d0d8e4", "a0acc0", "e4e4e8"], "top": ["3a4660", "465470"], "line": "천문대의 지붕이 열린 채 하늘을 보고 있다",
		"look": {"walk": "walk_alpine", "wt": "dce0ec", "rt": "ccd0dc", "curb": "a0a8b8", "verge": false, "lamp": "hanok", "light": "c8d8ff", "things": ["viewer", "notice", "bench", "bluephone"], "roof": [["roof", "56648a"], ["roof", "b8c0cc"]]},
		"shops": ["cafe", "bookstore", "academy", "house", "house", "motel", "shop"], "lawn": ["menhir", "uplink"], "crop": "",
		"heart": [["ground", 5, 5, 56, 56, ","], ["ground", 31, 37, 5, 24, "."], ["ground", 25, 24, 17, 17, "."], ["m", "observatory", 26, 23, 0], ["m", "uplink", 12, 30, 0], ["m", "uplink", 48, 30, 0], ["trees", 6, 42, 24, 18, 0.12], ["trees", 38, 42, 22, 18, 0.12], ["b", 8, 8, 15, 13, "academy", 2], ["b", 42, 8, 16, 13, "house", 2]]},
	"서머셋": {"how": "clap", "wall": {"shop": ["creole", "gable"], "home": ["creole"], "flat": ["creole"]}, "tint": ["e8c890", "d8a870", "f0dcb4"], "top": ["a8583c", "b86848"], "line": "줄에 묶인 열기구가 포도밭 위에 떠 있다",
		"look": {"walk": "walk_campus", "wt": "f4dcc0", "road": "road_western", "rt": "f0dcc0", "curb": "c8a880", "verge": false, "lamp": "alpine", "light": "ffd890", "things": ["kegs", "flowerbox", "bench", "kegs"], "big": [["terrace", 1]], "roof": [["roof", "bc7450"], ["walk_campus", "e4c4a4"]]},
		"shops": ["restaurant", "restaurant", "bar", "cafe", "motel", "house", "house"], "lawn": ["winebarrels", "winebarrels"], "crop": "vines",
		"heart": [["ground", 5, 5, 56, 56, ","], ["ground", 29, 5, 6, 56, "."], ["ground", 24, 22, 17, 15, "."], ["m", "airballoon", 27, 23, 0], ["rows", "vines", 8, 26, 14, 32, 3], ["rows", "vines", 43, 26, 14, 18, 3], ["m", "winebarrels", 24, 40, 0], ["m", "winebarrels", 37, 40, 0], ["b", 8, 8, 16, 13, "restaurant", 2], ["b", 42, 8, 15, 13, "bar", 2], ["b", 43, 47, 14, 12, "house", 2]]},
}


static func id_of(name: String) -> String:
	return "heart_%d" % LIST.keys().find(name)


static func town_of(id: String) -> Dictionary:
	return LIST.values()[int(id.trim_prefix("heart_"))]


## 마을마다 한복판 구역 하나를 골라요. 다른 것들을 다 정한 뒤라, 이미 자리를 잡은 곳은 피해요 (themes.gd의 scatter)
static func scatter(plan: Region) -> void:
	for t: Dictionary in plan.towns:
		if not LIST.has(t["name"]):
			continue
		var best := Vector2i(-1, -1)
		var least := INF
		var mid := Vector2i(t["x"], t["y"])
		var r := int(t["r"]) + 1
		for y in range(-r, r + 1):
			for x in range(-r, r + 1):
				var k := mid + Vector2i(x, y)
				if not plan.has(k) or not plan.kind_at(k) in [Region.COM, Region.RES] or plan.town_at(k) != t or plan.places.has(k) or plan.sites.has(k) or plan.stops.has(k) or plan.shafts.has(k) or plan.burrows.has(k) or plan.venues.has(k) or plan.ports.has(k) or plan.is_wet(k) or plan.ash_at(k) > 0 or k == plan.start_key:
					continue
				var far := Vector2(x, y).length()
				if far < least:
					least = far
					best = k
		if best.x >= 0:
			plan.places[best] = id_of(t["name"])


## 한복판 구역을 지어요
static func lay(s: Sector, rng: RandomNumberGenerator, id: String) -> void:
	var o := Vector2i(s.ox, s.oy)
	var ops: Array = town_of(id)["heart"]
	for op: Array in ops:
		if op[0] in ["ground", "water"]:
			Places._do(s, rng, op)
		elif op[0] == "pond":
			_pond(s, o + Vector2i(op[1], op[2]), Vector2(op[3], op[4]))
	for op: Array in ops:
		if op[0] == "b":
			s.fill_rect(Rect2i(s.ox + op[1], s.oy + op[2], op[3], op[4]).grow(1), ".")
	for op: Array in ops:
		match op[0]:
			"ground", "water", "pond": pass
			"m": _set_one(s, op[1], o + Vector2i(op[2], op[3]), op[4])
			"over": Themes.over(s, o + Vector2i(op[2], op[3]), op[1], op[4], op[5], op[6])
			"rows":
				var size := Plants.span(op[1], 0)
				var y: int = op[3]
				while y + size.y <= op[3] + op[5]:
					var x: int = op[2]
					while x + size.x <= op[2] + op[4]:
						if rng.randf() < 0.93:
							_set_one(s, op[1], o + Vector2i(x, y), 0)
						x += size.x + (0 if size.y == 1 and size.x > 1 else (4 if size.x == 1 else 1))
					y += int(op[6])
			"ring":
				var size := Plants.span(op[1], 0)
				for i in int(op[5]):
					var d := Vector2.from_angle(TAU * i / int(op[5]) + 0.25) * float(op[4])
					_set_one(s, op[1], o + Vector2i(int(op[2] + d.x - size.x * 0.5), int(op[3] + d.y - size.y * 0.5)), 0)
			_: Places._do(s, rng, op)
	for y in range(5, 61):                     # 걸어 다니는 바닥은 마을의 인도와 같은 무늬예요
		for x in range(5, 61):
			var c := o + Vector2i(x, y)
			if s.tile_at(c) == "." and s.roof_of(c) == 0:
				s._paint.append([Rect2i(c, Vector2i.ONE), Sector.WALK])


## 모래가 두른 호수
static func _pond(s: Sector, from: Vector2i, size: Vector2) -> void:
	for y in int(size.y):
		for x in int(size.x):
			var d := (Vector2(x + 0.5, y + 0.5) / size - Vector2(0.5, 0.5)) * 2.0
			var far := d.length() * (1.0 + 0.06 * sin(d.angle() * 3.0 + from.x) + 0.05 * sin(d.angle() * 5.0))
			if far < 1.0:
				s.set_tile(from + Vector2i(x, y), "~" if far < 0.82 else ":")


static func _set_one(s: Sector, id: String, c: Vector2i, turn: int) -> bool:
	Themes._clear(s, id, c, turn)
	var size := Plants.span(id, turn)
	for y in size.y:
		for x in size.x:
			var at := c + Vector2i(x, y)
			if not ".,:".contains(s.tile_at(at)) or s.tile_at(at) == "" or s.things.has(at):
				return false
	return Plants.put(s, c, id, turn)


## 집들 사이의 빈 풀밭: 마을마다 심은 것이 줄지어 있고, 저마다의 물건이 하나둘 놓여 있어요 (themes.gd의 lawn)
static func fields(s: Sector, rng: RandomNumberGenerator, name: String) -> void:
	var t: Dictionary = LIST[name]
	var id: String = t["crop"]
	if id != "":
		var size := Plants.span(id, 0)
		var gap := size.y + (1 if size.y == 1 else 2)
		var left := 3
		for tries in 60:
			if left == 0:
				break
			var wide := size.x * rng.randi_range(1, 2)
			var r := Rect2i(s.ox + rng.randi_range(6, 56 - wide), s.oy + rng.randi_range(6, 50), wide, gap * rng.randi_range(2, 4))
			var ok := true
			for y in range(-1, r.size.y + 1):
				for x in range(-1, r.size.x + 1):
					ok = ok and s.tile_at(r.position + Vector2i(x, y)) == ","
			if not ok:
				continue
			left -= 1
			for y in range(0, r.size.y - size.y + 1, gap):
				for x in range(0, wide, size.x):
					Plants.put(s, r.position + Vector2i(x, y), id, 0)
	Themes._fill(s, rng, t["lawn"], 3)
