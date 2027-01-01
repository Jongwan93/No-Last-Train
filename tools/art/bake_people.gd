extends SceneTree
## 사람과 좀비 그림을 구워요. 관절이 있는 몸을 8방향에서 찍어 크게 저장하고, finish.py가 도트로 줄여요.
##   godot --path . -s <이 파일의 전체 경로> -- 저장할폴더     (창이 잠깐 떠요)
const SS := 4                       # 몇 배로 크게 찍을지
const CELL := Vector2i(96, 112)      # finish.py와 body.gdshader도 같은 값을 써요
const UP := Vector3(0, 1, 0)

# 재질 번호: 0 겉옷, 1 살, 2 바지, 3 신발, 4 머리카락, 5 가방, 6 검은 총몸, 7 나무, 8 쇠, 9 국방색(좀비는 피), 10 모자
# 0~5와 10은 무채색으로 구워서 게임에서 옷 색을 곱해요. 6~9는 제 색 그대로예요.
const TINT := {0: ["b8b8b8", 1], 1: ["c4c4c4", 0], 2: ["b8b8b8", 1], 3: ["a8a8a8", 0], 4: ["a8a8a8", 0], 5: ["b4b4b4", 1], 6: ["34373c", 0], 7: ["7c5a38", 0], 8: ["73777b", 0], 9: ["5c6344", 0], 10: ["bcbcbc", 0]}
const HUMAN := {"idle": 4, "walk": 12, "run": 12, "bidle": 4, "bwalk": 12, "brun": 12, "swing": 6, "gidle": 4, "gwalk": 12, "grun": 12,
	"aim": 1, "aiml": 1, "lunge": 4, "air": 1, "climb": 4, "sit": 1, "down": 1,
	"trip": 8, "knock": 8, "rise": 8, "riseb": 8, "ride": 4, "scoot": 4, "cyca": 4, "cycb": 4, "cycc": 4, "cycd": 4, "horse": 4,
	"legs0": 8, "legs1": 8, "legs2": 8, "legs3": 8, "legst": 6, "yield": 1, "kneel": 10, "rummage": 6}
## legs = 겨눈 채 걷는 다리: 앞, 오른쪽 앞, 오른쪽, 오른쪽 뒤. 나머지 넷은 이것을 거꾸로 돌려요. 다리만 쓰고 윗몸은 겨눈 그림을 얹어요
## 두 바퀴에 앉은 자세: 32방향이라, 네 장이 8방향 사이를 4로 나눈 방향이에요. 자리는 vehicles.gd의 두 바퀴와 맞춰요 (미터)
## seat = 엉덩이 [앞뒤, 높이], hands = [앞뒤, 좌우, 높이], feet = [앞뒤, 좌우, 높이], lean = 숙임
const RIDES := {
	"ride": {"seat": [-0.28, 0.93], "hands": [0.36, 0.33, 1.1], "feet": [-0.1, 0.2, 0.3], "lean": 0.42},
	"scoot": {"seat": [-0.36, 0.92], "hands": [0.29, 0.29, 1.06], "feet": [0.12, 0.13, 0.38], "lean": 0.12},
	"cyc": {"seat": [-0.17, 1.04], "hands": [0.36, 0.23, 1.05], "feet": [0.0, 0.1, 0.3], "lean": 0.62},
	"horse": {"seat": [-0.06, 1.58], "hands": [0.3, 0.09, 1.72], "feet": [0.12, 0.3, 0.82], "lean": 0.12},
}
## 자주 보는 좀비들은 떠밀려 나자빠지고 도로 일어나는 모습이 있어요 (8방향만)
const ROUSED := {"idle": 4, "shamble": 8, "reach": 8, "lunge": 6, "down": 1, "knock": 6, "riseb": 6}
const ZOMBIE := {"idle": 4, "shamble": 8, "reach": 8, "lunge": 6, "down": 1}
const FALLEN := {"down": 1, "back": 1, "curl": 1, "slump": 1}
## 넘어지고 일어나는 동작의 열쇠 자세들. 사이는 부드럽게 이어요
## [때(0~1), 온몸이 기운 각도(앞이 +), 숙임, 엉덩이 높이, 왼팔 앞뒤, 벌어짐, 팔꿈치, 오른팔 셋, 왼발 앞뒤, 높이, 발끝, 오른발 셋, 고개]
const TUMBLE := {
	# 발이 걸려서 앞으로 엎어져요
	"trip": [[0.0, 0.1, 0.3, -0.06, 0.6, 0.3, 0.9, -0.4, 0.3, 0.9, 0.3, 0.0, 0.0, -0.4, 0.22, -0.9, 0.1],
		[0.35, 0.6, 0.35, -0.08, 1.7, 0.35, 0.5, 1.3, 0.4, 0.6, 0.1, 0.02, -0.3, -0.4, 0.3, -1.1, -0.2],
		[0.65, 1.2, 0.15, -0.03, 2.2, 0.3, 0.5, 2.0, 0.35, 0.6, 0.0, 0.0, -0.6, -0.16, 0.2, -1.0, -0.4],
		[1.0, 1.5, 0.0, 0.0, 2.3, 0.45, 0.9, 1.9, 0.6, 1.3, 0.0, 0.0, -0.9, -0.06, 0.1, -0.9, -0.1]],
	# 떠밀려서 뒤로 나자빠져요
	"knock": [[0.0, -0.15, -0.1, -0.03, 0.9, 0.5, 0.5, 0.8, 0.5, 0.6, 0.2, 0.05, 0.2, -0.1, 0.0, 0.0, 0.3],
		[0.35, -0.65, 0.25, -0.12, 1.5, 0.6, 0.4, 1.3, 0.7, 0.4, 0.42, 0.25, 0.6, 0.15, 0.1, 0.3, 0.5],
		[0.65, -1.25, 0.25, -0.06, 1.8, 0.9, 0.4, 1.0, 0.9, 0.5, 0.42, 0.4, 0.5, 0.26, 0.22, 0.4, 0.4],
		[1.0, -1.5, 0.0, 0.0, 0.7, 1.0, 0.4, 0.5, 1.15, 0.35, 0.2, 0.16, 0.0, -0.04, 0.0, 0.0, 0.2]],
	# 엎드렸다가 손을 짚고, 무릎을 세우고, 일어나요
	"rise": [[0.0, 1.5, 0.0, 0.0, 2.3, 0.45, 0.9, 1.9, 0.6, 1.3, 0.0, 0.0, -0.9, -0.06, 0.1, -0.9, -0.1],
		[0.2, 1.3, 0.0, 0.0, 1.4, 0.35, 0.5, 1.4, 0.35, 0.5, 0.0, 0.0, -1.1, 0.0, 0.02, -1.1, -0.2],
		[0.38, 0.0, 1.2, -0.43, 1.25, 0.12, 0.1, 1.25, 0.12, 0.1, -0.42, 0.03, -1.1, -0.36, 0.03, -1.1, -0.2],
		[0.62, 0.0, 0.8, -0.42, 0.9, 0.15, 0.6, 0.8, 0.2, 0.2, 0.24, 0.0, 0.0, -0.38, 0.03, -1.0, 0.1],
		[0.82, 0.0, 0.45, -0.2, 0.4, 0.2, 0.6, 0.3, 0.2, 0.4, 0.16, 0.0, 0.0, -0.2, 0.0, -0.4, 0.1],
		[1.0, 0.0, 0.1, -0.02, 0.05, 0.16, 0.25, 0.05, 0.16, 0.25, 0.06, 0.0, 0.0, -0.06, 0.0, 0.0, 0.0]],
	# 누웠다가 앉고, 한 손을 짚고 일어나요
	"riseb": [[0.0, -1.5, 0.0, 0.0, 0.7, 1.0, 0.4, 0.5, 1.15, 0.35, 0.2, 0.16, 0.0, -0.04, 0.0, 0.0, 0.2],
		[0.18, -1.2, 0.4, -0.05, 0.3, 0.7, 0.6, 0.4, 0.7, 0.7, 0.3, 0.2, 0.0, 0.1, 0.05, 0.0, 0.5],
		[0.36, 0.0, -0.15, -0.78, -0.3, 0.4, 0.1, -0.35, 0.4, 0.1, 0.6, 0.0, 0.4, 0.45, 0.0, 0.3, 0.3],
		[0.6, 0.0, 0.7, -0.5, 0.8, 0.25, 0.5, 0.2, 0.4, 0.2, 0.26, 0.0, 0.0, -0.02, 0.0, 0.0, 0.1],
		[0.82, 0.0, 0.45, -0.2, 0.4, 0.2, 0.6, 0.3, 0.2, 0.4, 0.14, 0.0, 0.0, -0.1, 0.0, -0.1, 0.1],
		[1.0, 0.0, 0.1, -0.02, 0.05, 0.16, 0.25, 0.05, 0.16, 0.25, 0.06, 0.0, 0.0, -0.06, 0.0, 0.0, 0.0]],
}
const CHILD := {"idle": 4, "walk": 12, "run": 12, "sit": 1}
## 머리 모양은 다리만 굽는 동작이 필요 없어요
const MOP := {"idle": 4, "walk": 12, "run": 12, "bidle": 4, "bwalk": 12, "brun": 12, "swing": 6, "gidle": 4, "gwalk": 12, "grun": 12,
	"aim": 1, "aiml": 1, "lunge": 4, "air": 1, "climb": 4, "sit": 1, "down": 1, "yield": 1, "kneel": 10, "rummage": 6,
	"trip": 8, "knock": 8, "rise": 8, "riseb": 8, "ride": 4, "scoot": 4, "cyca": 4, "cycb": 4, "cycc": 4, "cycd": 4, "horse": 4}
const HAND := {"bidle": 4, "bwalk": 12, "brun": 12}
const LONG := {"gidle": 4, "gwalk": 12, "grun": 12, "aiml": 1, "trip": 8, "knock": 8, "rise": 8, "riseb": 8}
## 구울 것. only = 이 재질들만 남기는 덧그림 (무기, 모자)
const LOOKS := {
	# 산 사람들 (folk.py가 atlas.png의 밑에 모아요). 몸은 민머리로 굽고, 머리 모양은 따로 구워 겹쳐요 (h_로 시작하는 것들)
	"human": {"anims": HUMAN},
	"woman": {"anims": HUMAN, "woman": true},
	"humanp": {"anims": HUMAN, "pack": true, "only": true},
	# 아이들. 머리가 크고 팔다리가 짧아요
	"kid": {"anims": CHILD, "mop": "crop", "bulk": 0.76, "head": 1.14, "legs": 0.84, "arms": 0.92, "thin": 0.92, "neck": 0.7},
	"kidl": {"anims": CHILD, "mop": "pony", "woman": true, "bulk": 0.71, "head": 1.16, "legs": 0.82, "arms": 0.9, "thin": 0.9, "neck": 0.7},
	# 좀비. 몸의 생김새: legs/arms = 길이, neck, head = 크기, wide = 어깨너비, fat = 배, thick = 다리 굵기, big = 오른팔 굵기,
	# claw = 손톱 길이, gape = 벌어진 턱, noarm = 왼팔이 없음, bare = 윗도리가 없음, half = 허리 아래가 없음, hump = 등의 혹
	# gore = [벌어진 입, 드러난 갈비뼈, 눈(0 허연 눈, 1 눈이 없음, 2 불그스름한 눈), 불에 탄 정도]
	"zombie": {"anims": ROUSED, "zombie": true, "thin": 0.86, "gape": 0.8, "head": 1.06, "arms": 1.08, "claw": 0.05, "torn": 0.5, "blood": Vector4(1.1, 1, 2, 0), "gore": Vector4(0.8, 0, 0, 0)},
	"zombie2": {"anims": ROUSED, "zombie": true, "thin": 0.8, "long": true, "gape": 0.9, "head": 1.05, "arms": 1.06, "neck": 1.25, "claw": 0.06, "torn": 0.55, "blood": Vector4(1.0, 1, 6, 0), "gore": Vector4(0.9, 0, 0, 0)},
	"zfat": {"anims": ROUSED, "zombie": true, "thin": 1.28, "fat": 1.0, "thick": 1.4, "wide": 1.12, "gape": 0.6, "head": 1.04, "torn": 0.4, "stoop": -0.12, "blood": Vector4(1.0, 1, 16, 0), "gore": Vector4(0.7, 0, 0, 0)},
	"ztall": {"anims": ROUSED, "zombie": true, "thin": 0.72, "legs": 1.3, "arms": 1.52, "neck": 1.9, "head": 1.0, "gape": 1.3, "claw": 0.1, "torn": 0.75, "stoop": 0.12, "blood": Vector4(1.0, 1, 21, 0), "gore": Vector4(1.2, 0.6, 0, 0)},
	"zarm": {"anims": ROUSED, "zombie": true, "thin": 0.84, "noarm": true, "gape": 1.0, "head": 1.05, "arms": 1.1, "claw": 0.06, "torn": 0.6, "blood": Vector4(1.35, 1, 27, 0), "gore": Vector4(1.0, 1.0, 0, 0)},
	"zburn": {"anims": ROUSED, "zombie": true, "thin": 0.78, "bald": true, "gape": 1.1, "head": 1.0, "claw": 0.07, "torn": 0.9, "arms": 1.05, "stoop": 0.06, "blood": Vector4(0.6, 1, 33, 0), "gore": Vector4(1.0, 0.7, 2, 1.0)},
	"zsold": {"anims": ROUSED, "zombie": true, "thin": 0.95, "helmet": true, "vest": true, "gape": 0.8, "claw": 0.04, "torn": 0.3, "blood": Vector4(1.0, 1, 38, 0), "gore": Vector4(0.9, 0, 0, 0)},
	"zhalf": {"anims": ZOMBIE, "zombie": true, "thin": 0.84, "half": true, "gape": 1.0, "head": 1.08, "arms": 1.12, "claw": 0.07, "torn": 0.7, "long": true, "blood": Vector4(1.4, 1, 43, 0), "gore": Vector4(1.0, 0, 0, 0)},
	"zblind": {"anims": ZOMBIE, "zombie": true, "thin": 0.7, "bald": true, "gape": 2.0, "neck": 1.9, "head": 1.02, "arms": 1.22, "claw": 0.12, "torn": 0.95, "legs": 1.04, "stoop": 0.16, "blood": Vector4(1.0, 1, 48, 0), "gore": Vector4(2.0, 0.9, 1, 0)},
	"crawler": {"anims": ZOMBIE, "zombie": true, "thin": 0.7, "hunch": 0.5, "gape": 1.0, "arms": 1.42, "legs": 0.94, "neck": 1.3, "claw": 0.15, "torn": 0.85, "bald": true, "blood": Vector4(0.9, 1, 9, 0), "gore": Vector4(1.1, 0.4, 2, 0)},
	"brute": {"anims": ZOMBIE, "zombie": true, "cell": Vector2i(136, 152), "foot": Vector2(68, 122), "thin": 1.36, "fat": 0.45, "thick": 1.45, "wide": 1.42, "big": 1.75, "arms": 1.18, "head": 0.86, "neck": 0.8, "gape": 1.0, "claw": 0.05, "torn": 0.6, "stoop": 0.12, "bulk": 1.36,
		"blood": Vector4(1.1, 1, 12, 0), "gore": Vector4(1.0, 0, 0, 0)},
	"zhulk": {"anims": ZOMBIE, "zombie": true, "cell": Vector2i(192, 208), "foot": Vector2(96, 164), "thin": 1.6, "thick": 1.75, "wide": 1.75, "big": 2.1, "arms": 1.34, "legs": 0.94, "head": 0.74, "neck": 0.55, "gape": 1.2, "claw": 0.015, "hump": 1.0, "bare": true, "bald": true, "stoop": 0.24, "bulk": 1.9,
		"blood": Vector4(1.1, 1, 55, 0), "gore": Vector4(1.2, 0, 2, 0)},
	# 지하 연구소의 놈들 (strain.gd). coat = 무릎까지 오는 가운이나 환자복 (엉덩이에서 무릎까지의 몫), hood = 머리를 덮는 두건과 앞유리, sac = 부푼 목,
	# plates = 어깨와 가슴의 철판과 얼굴 가리개, spine = 등뼈에서 돋은 가시, tubes = 등에 꽂힌 관. strain.py가 짐승 그림 장의 밑에 덧붙여요
	"zdoc": {"anims": ZOMBIE, "zombie": true, "thin": 0.86, "coat": 0.92, "gape": 0.8, "head": 1.06, "arms": 1.06, "claw": 0.05, "torn": 0.25, "blood": Vector4(1.15, 1, 81, 0), "gore": Vector4(0.8, 0, 0, 0)},
	"zhaz": {"anims": ZOMBIE, "zombie": true, "thin": 1.12, "thick": 1.18, "wide": 1.08, "hood": true, "pack": true, "sleeved": true, "head": 1.06, "arms": 1.02, "claw": 0.0, "gape": 0.5, "torn": 0.0, "blood": Vector4(0.9, 1, 84, 0), "gore": Vector4(0.4, 0, 0, 0)},
	"zspit": {"anims": ZOMBIE, "zombie": true, "thin": 0.94, "fat": 0.55, "sac": 1.0, "bald": true, "gape": 2.2, "neck": 1.7, "head": 1.02, "arms": 1.0, "claw": 0.05, "torn": 0.7, "stoop": 0.1, "blood": Vector4(1.0, 1, 88, 0), "gore": Vector4(1.8, 0, 2, 0)},
	"zscream": {"anims": ZOMBIE, "zombie": true, "thin": 0.68, "coat": 0.75, "long": true, "gape": 3.2, "neck": 2.4, "head": 1.0, "legs": 1.14, "arms": 1.3, "claw": 0.08, "torn": 0.4, "stoop": -0.04, "blood": Vector4(0.9, 1, 91, 0), "gore": Vector4(2.4, 0, 1, 0)},
	"zhunt": {"anims": ZOMBIE, "zombie": true, "thin": 0.92, "hunch": 0.62, "wide": 1.18, "big": 1.25, "gape": 1.8, "arms": 1.72, "legs": 1.0, "neck": 1.5, "head": 0.94, "claw": 0.24, "spine": true, "bare": true, "bald": true, "torn": 0.8, "blood": Vector4(1.1, 1, 94, 0), "gore": Vector4(1.6, 0, 2, 0)},
	"zheavy": {"anims": ZOMBIE, "zombie": true, "thin": 1.18, "thick": 1.3, "wide": 1.3, "helmet": true, "vest": true, "plates": true, "sleeved": true, "gape": 0.4, "claw": 0.0, "torn": 0.0, "bulk": 1.08, "blood": Vector4(0.9, 1, 97, 0), "gore": Vector4(0.5, 0, 2, 0)},
	"zpat": {"anims": ZOMBIE, "zombie": true, "thin": 0.76, "coat": 0.8, "bald": true, "gape": 1.0, "neck": 1.3, "head": 1.08, "arms": 1.1, "claw": 0.06, "torn": 0.35, "blood": Vector4(1.3, 1, 101, 0), "gore": Vector4(1.0, 0.75, 0, 0)},
	"zsubj": {"anims": ZOMBIE, "zombie": true, "cell": Vector2i(208, 224), "foot": Vector2(104, 178), "thin": 1.5, "thick": 1.7, "wide": 1.85, "big": 2.6, "arms": 1.46, "legs": 0.98, "head": 0.66, "neck": 0.5, "gape": 2.0, "claw": 0.09, "hump": 1.0, "tubes": true, "spine": true, "bare": true, "bald": true, "stoop": 0.3, "bulk": 2.05,
		"blood": Vector4(0.9, 1, 105, 0), "gore": Vector4(1.8, 0.8, 2, 0)},
	# 물려서 변한 아이. 살이 뜯기거나 피투성이로 그리지 않아요
	"zkid": {"anims": ZOMBIE, "zombie": true, "bulk": 0.76, "head": 1.14, "legs": 0.84, "arms": 0.92, "thin": 0.86, "neck": 0.7, "gape": 0.35, "torn": 0.2, "gore": Vector4(0.02, 0, 0, 0)},
	"zkidl": {"anims": ZOMBIE, "zombie": true, "bulk": 0.71, "head": 1.16, "legs": 0.82, "arms": 0.9, "thin": 0.84, "neck": 0.7, "long": true, "gape": 0.35, "torn": 0.2, "gore": Vector4(0.02, 0, 0, 0)},
	# 포대기에 싼 아기를 아직도 안고 다니는 엄마 (cradle)와, 포대기에 싸인 갓난아이
	"zmom": {"anims": ZOMBIE, "zombie": true, "thin": 0.84, "long": true, "gape": 0.5, "head": 1.05, "arms": 1.0, "torn": 0.3, "cradle": true, "gore": Vector4(0.02, 0, 0, 0)},
	"infant": {"anims": {"cry": 4, "hush": 1}, "zombie": true, "infant": true, "bulk": 0.5, "head": 1.0, "gape": 0.4, "gore": Vector4(0.02, 0, 0, 0)},
	# 돌아가신 분들. 엎드림, 바로 누움, 모로 웅크림, 벽에 기대앉음
	"victim": {"anims": FALLEN, "zombie": true, "thin": 1.0, "gape": 0.35, "torn": 0.3, "blood": Vector4(1.3, 1, 61, 0), "gore": Vector4(0.45, 0.8, 0, 0)},
	"victim2": {"anims": FALLEN, "zombie": true, "thin": 0.9, "long": true, "gape": 0.35, "torn": 0.3, "blood": Vector4(1.4, 1, 67, 0), "gore": Vector4(0.45, 0.0, 0, 0)},
	"vsold": {"anims": FALLEN, "zombie": true, "helmet": true, "vest": true, "gape": 0.3, "torn": 0.15, "blood": Vector4(1.1, 1, 71, 0), "gore": Vector4(0.4, 0.0, 0, 0)},
	"vburn": {"anims": FALLEN, "zombie": true, "thin": 0.82, "bald": true, "gape": 0.9, "torn": 0.9, "blood": Vector4(0.6, 1, 33, 0), "gore": Vector4(0.9, 0.7, 0, 1.0)},
	"hathelm": {"anims": MOP, "hat": "helm", "only": true},
	"hatwide": {"anims": MOP, "hat": "wide", "only": true},
	"hatknit": {"anims": MOP, "hat": "knit", "only": true},
	"hatpeak": {"anims": MOP, "hat": "peak", "only": true},
	"hattall": {"anims": MOP, "hat": "tall", "only": true},
	"hat": {"anims": HUMAN, "hat": true, "only": true},
	"h_crop": {"anims": MOP, "mop": "crop", "only": true}, "h_quiff": {"anims": MOP, "mop": "quiff", "only": true}, "h_curl": {"anims": MOP, "mop": "curl", "only": true},
	"h_shag": {"anims": MOP, "mop": "shag", "only": true}, "h_bob": {"anims": MOP, "mop": "bob", "woman": true, "only": true}, "h_pony": {"anims": MOP, "mop": "pony", "woman": true, "only": true},
	"h_long": {"anims": MOP, "mop": "long", "woman": true, "only": true},
	# 나중에 더한 머리 모양들은 mane.py가 turns.png의 밑에 모아요
	"h_buzz": {"anims": MOP, "mop": "buzz", "only": true}, "h_comma": {"anims": MOP, "mop": "comma", "only": true}, "h_part": {"anims": MOP, "mop": "part", "only": true},
	"h_bang": {"anims": MOP, "mop": "bang", "woman": true, "only": true}, "h_perm": {"anims": MOP, "mop": "perm", "woman": true, "only": true}, "h_wave": {"anims": MOP, "mop": "wave", "woman": true, "only": true},
	"h_half": {"anims": MOP, "mop": "half", "woman": true, "only": true}, "h_bun": {"anims": MOP, "mop": "bun", "woman": true, "only": true}, "h_braid": {"anims": MOP, "mop": "braid", "woman": true, "only": true},
	 "beardl": {"anims": MOP, "beard": true, "only": true},
	"w_club": {"anims": {"bidle": 4, "bwalk": 12, "brun": 12, "swing": 6, "trip": 8, "knock": 8, "rise": 8, "riseb": 8}, "weapon": "club", "only": true},
	"w_pipe": {"anims": {"bidle": 4, "bwalk": 12, "brun": 12, "swing": 6, "trip": 8, "knock": 8, "rise": 8, "riseb": 8}, "weapon": "pipe", "only": true},
	"w_hatchet": {"anims": {"bidle": 4, "bwalk": 12, "brun": 12, "swing": 6, "trip": 8, "knock": 8, "rise": 8, "riseb": 8}, "weapon": "hatchet", "only": true},
	"w_knife": {"anims": {"bidle": 4, "bwalk": 12, "brun": 12, "swing": 6, "trip": 8, "knock": 8, "rise": 8, "riseb": 8}, "weapon": "knife", "only": true},
	"w_pistol": {"anims": {"bidle": 4, "bwalk": 12, "brun": 12, "aim": 1, "trip": 8, "knock": 8, "rise": 8, "riseb": 8}, "weapon": "pistol", "only": true},
	"w_shotgun": {"anims": LONG, "weapon": "shotgun", "only": true},
	"w_rifle": {"anims": LONG, "weapon": "rifle", "only": true},
	"w_smg": {"anims": LONG, "weapon": "smg", "only": true}, "w_ar": {"anims": LONG, "weapon": "ar", "only": true},
	"w_ak": {"anims": LONG, "weapon": "ak", "only": true}, "w_pump": {"anims": LONG, "weapon": "pump", "only": true},
	"w_mg": {"anims": LONG, "weapon": "mg", "only": true}, "w_sniper": {"anims": LONG, "weapon": "sniper", "only": true},
	"w_rpg": {"anims": LONG, "weapon": "rpg", "only": true}, "w_tube": {"anims": LONG, "weapon": "tube", "only": true},
	"w_gl": {"anims": LONG, "weapon": "gl", "only": true},
}
## 더 나중에 더한 근접 무기들 (armed.py가 armed.png에 모아요). 한 토막 = [시작: 손잡이에서 앞으로, 날 쪽으로, 굵기, 끝의 셋, 재질] (미터)
const MELEE := {
	"bat": [[-0.12, 0, 0.028, -0.1, 0, 0.028, 7], [-0.1, 0, 0.017, 0.24, 0, 0.02, 7], [0.24, 0, 0.02, 0.44, 0, 0.034, 7], [0.44, 0, 0.034, 0.68, 0, 0.037, 7]],
	"metalbat": [[-0.12, 0, 0.027, -0.1, 0, 0.027, 6], [-0.1, 0, 0.018, 0.16, 0, 0.02, 6], [0.16, 0, 0.02, 0.42, 0, 0.034, 8], [0.42, 0, 0.034, 0.68, 0, 0.036, 8]],
	"axe": [[-0.16, 0, 0.019, 0.66, 0, 0.019, 7], [0.6, -0.07, 0.024, 0.6, 0.06, 0.03, 8], [0.6, 0.06, 0.03, 0.66, 0.16, 0.018, 8], [0.6, 0.06, 0.03, 0.54, 0.16, 0.018, 8], [0.66, 0.165, 0.014, 0.54, 0.165, 0.014, 8]],
	"pickaxe": [[-0.16, 0, 0.019, 0.64, 0, 0.021, 7], [0.63, 0, 0.032, 0.61, 0.16, 0.022, 8], [0.61, 0.16, 0.022, 0.53, 0.31, 0.007, 8], [0.63, 0, 0.032, 0.61, -0.16, 0.022, 8], [0.61, -0.16, 0.022, 0.55, -0.28, 0.012, 8]],
	"sledge": [[-0.16, 0, 0.02, 0.64, 0, 0.02, 7], [0.61, -0.1, 0.052, 0.61, 0.1, 0.052, 8]],
	"shovel": [[-0.2, -0.05, 0.016, -0.2, 0.05, 0.016, 7], [-0.2, 0, 0.018, 0.5, 0, 0.018, 7], [0.48, 0, 0.02, 0.6, 0, 0.022, 8], [0.6, -0.055, 0.022, 0.76, -0.045, 0.02, 8], [0.6, 0.055, 0.022, 0.76, 0.045, 0.02, 8], [0.6, 0, 0.026, 0.82, 0, 0.012, 8]],
	"hammer": [[-0.08, 0, 0.018, 0.26, 0, 0.016, 7], [0.25, -0.03, 0.02, 0.25, 0.075, 0.028, 8], [0.25, -0.03, 0.02, 0.22, -0.1, 0.009, 8]],
	"machete": [[-0.06, 0, 0.022, 0.08, 0, 0.02, 6], [0.09, 0.0, 0.02, 0.34, 0.012, 0.028, 8], [0.34, 0.012, 0.028, 0.5, 0.02, 0.03, 8], [0.5, 0.02, 0.03, 0.58, -0.012, 0.01, 8]],
	"katana": [[-0.2, 0, 0.016, 0.06, 0, 0.016, 6], [0.07, -0.032, 0.013, 0.07, 0.032, 0.013, 7], [0.09, 0, 0.015, 0.45, 0.012, 0.015, 8], [0.45, 0.012, 0.015, 0.72, -0.012, 0.013, 8], [0.72, -0.012, 0.013, 0.82, -0.034, 0.004, 8]],
	"longsword": [[-0.21, 0, 0.026, -0.2, 0, 0.026, 8], [-0.19, 0, 0.017, 0.05, 0, 0.017, 7], [0.07, -0.12, 0.014, 0.07, 0.12, 0.014, 8], [0.08, 0, 0.026, 0.62, 0, 0.022, 8], [0.62, 0, 0.022, 0.84, 0, 0.005, 8]],
	"greatblade": [[-0.22, 0, 0.02, 0.05, 0, 0.02, 9], [0.07, -0.06, 0.022, 0.07, 0.08, 0.022, 7], [0.1, -0.015, 0.032, 0.66, -0.015, 0.032, 8], [0.1, 0.04, 0.03, 0.62, 0.045, 0.034, 8], [0.62, 0.045, 0.034, 0.8, -0.03, 0.008, 8], [0.66, -0.015, 0.03, 0.8, -0.03, 0.01, 8]],
	"tomahawk": [[-0.1, 0, 0.019, 0.34, 0, 0.016, 6], [0.32, 0.0, 0.026, 0.33, 0.06, 0.028, 6], [0.38, 0.115, 0.012, 0.27, 0.105, 0.012, 8], [0.33, 0.06, 0.028, 0.33, 0.1, 0.03, 8], [0.32, 0, 0.022, 0.33, -0.1, 0.006, 8]],
	"crowbar": [[-0.12, 0, 0.018, 0.5, 0, 0.018, 6], [0.5, 0, 0.018, 0.57, 0.05, 0.018, 6], [0.57, 0.05, 0.018, 0.52, 0.12, 0.013, 6]],
}
## 창: 자루 + 끝에 묶은 것
const SPEARS := {
	"spearw": [[0.62, 0, 0.018, 0.86, 0, 0.004, 7]],
	"spearknife": [[0.62, 0, 0.02, 0.7, 0, 0.02, 6], [0.7, 0, 0.02, 0.92, 0, 0.006, 8]],
	"spearfork": [[0.62, 0, 0.018, 0.74, 0, 0.012, 8], [0.74, -0.045, 0.011, 0.74, 0.045, 0.011, 8], [0.74, -0.045, 0.01, 0.92, -0.045, 0.006, 8], [0.74, 0, 0.01, 0.92, 0, 0.006, 8], [0.74, 0.045, 0.01, 0.92, 0.045, 0.006, 8]],
	"spearmachete": [[0.58, 0, 0.022, 0.68, 0, 0.022, 6], [0.68, 0.0, 0.022, 0.88, 0.014, 0.03, 8], [0.88, 0.014, 0.03, 0.98, 0.018, 0.028, 8], [0.98, 0.018, 0.028, 1.04, -0.01, 0.008, 8]],
	"spearglass": [[0.6, 0, 0.022, 0.7, 0, 0.024, 9], [0.7, 0.0, 0.026, 0.88, 0.01, 0.005, 9], [0.7, 0.02, 0.018, 0.8, 0.04, 0.005, 9]],
}
## 무기 위에 덧붙인 것이 놓이는 데: 손잡이에서 [처음, 끝, 자루 굵기]
const WRAPS := {"long": [0.34, 0.64, 0.036], "neck": [0.32, 0.5, 0.022], "short": [0.12, 0.27, 0.021]}
const ADDS := {"long": ["nail", "wire", "chain", "saw", "teeth"], "neck": ["nail", "wire", "chain", "teeth"], "short": ["nail", "wire", "teeth"]}

## 경찰 방패를 앞에 들었을 때(aim) 오른손에 드는 것들. 한 손 무기만이에요 (이름 뒤에 _up)
const ONE_HAND: Array[String] = ["knife", "club", "pipe", "hatchet", "bat", "metalbat", "hammer", "machete", "crowbar", "tomahawk"]

## 활과 석궁
const BOWS: Array[String] = ["bow", "cbow", "xbow"]


## 무기마다의 그림과, 못과 철조망처럼 그 위에 겹쳐 그리는 그림 ("w_nail_long")
static func _held_looks() -> Dictionary:
	var out := {}
	var anims := {"bidle": 4, "bwalk": 12, "brun": 12, "swing": 6, "trip": 8, "knock": 8, "rise": 8, "riseb": 8}
	for id: String in MELEE:
		out["w_" + id] = {"anims": anims, "weapon": id, "only": true}
	for id: String in ONE_HAND:
		out["w_%s_up" % id] = {"anims": {"aim": 1}, "weapon": id, "only": true}
	out["w_riot"] = {"anims": anims.merged({"aim": 1, "lunge": 4}), "weapon": "riot", "only": true}
	for id: String in SPEARS:
		out["w_" + id] = {"anims": anims.merged({"lunge": 4}), "weapon": id, "only": true}
	for id: String in BOWS:
		out["w_" + id] = {"anims": LONG, "weapon": id, "only": true}
	for where: String in ADDS:
		for add: String in ADDS[where]:
			out["w_%s_%s" % [add, where]] = {"anims": anims, "weapon": add + ":" + where, "only": true}
			out["w_%s_%s_up" % [add, where]] = {"anims": {"aim": 1}, "weapon": add + ":" + where, "only": true}
	return out


## 긴 총의 생김새. 한 토막 = [시작 앞뒤, 위아래, 굵기, 끝 앞뒤, 위아래, 굵기, 재질] (손잡이가 0, 미터)
const GUNS := {
	"smg": [[-0.26, -0.01, 0.016, -0.05, 0.0, 0.018, 6], [-0.27, -0.07, 0.02, -0.26, 0.02, 0.02, 6], [-0.05, 0.01, 0.033, 0.27, 0.01, 0.031, 6],
		[0.27, 0.01, 0.017, 0.37, 0.01, 0.015, 8], [0.1, -0.03, 0.022, 0.13, -0.2, 0.02, 6]],
	"ar": [[-0.29, -0.03, 0.036, -0.1, 0.0, 0.024, 6], [-0.08, 0.01, 0.035, 0.16, 0.01, 0.035, 6], [0.16, 0.01, 0.033, 0.42, 0.01, 0.029, 6],
		[0.42, 0.012, 0.015, 0.68, 0.012, 0.015, 8], [0.07, -0.03, 0.026, 0.12, -0.19, 0.024, 6], [0.0, 0.06, 0.015, 0.3, 0.055, 0.013, 8]],
	"ak": [[-0.29, -0.045, 0.036, -0.08, -0.005, 0.027, 7], [-0.08, 0.01, 0.034, 0.16, 0.01, 0.034, 8], [0.16, 0.005, 0.031, 0.37, 0.01, 0.028, 7],
		[0.37, 0.015, 0.015, 0.66, 0.015, 0.015, 8], [0.09, -0.03, 0.026, 0.14, -0.12, 0.027, 6], [0.14, -0.12, 0.027, 0.21, -0.2, 0.023, 6]],
	"pump": [[-0.29, -0.04, 0.038, -0.06, 0.0, 0.027, 6], [-0.08, 0.01, 0.033, 0.16, 0.01, 0.031, 8], [0.14, 0.02, 0.021, 0.66, 0.02, 0.021, 8],
		[0.14, -0.02, 0.017, 0.5, -0.02, 0.017, 8], [0.24, -0.02, 0.033, 0.4, -0.02, 0.033, 6]],
	"mg": [[-0.31, -0.03, 0.047, -0.1, 0.0, 0.03, 6], [-0.1, 0.01, 0.046, 0.22, 0.01, 0.043, 8], [0.22, 0.01, 0.035, 0.44, 0.01, 0.031, 6],
		[0.44, 0.015, 0.02, 0.82, 0.015, 0.018, 8], [0.04, -0.07, 0.06, 0.12, -0.14, 0.06, 9], [0.62, 0.0, 0.013, 0.66, -0.24, 0.011, 8], [0.0, 0.08, 0.016, 0.16, 0.08, 0.016, 8]],
	"sniper": [[-0.33, -0.035, 0.044, -0.06, -0.01, 0.031, 9], [-0.08, 0.005, 0.035, 0.36, 0.0, 0.031, 9], [0.1, 0.02, 0.019, 0.92, 0.02, 0.016, 8],
		[0.92, 0.02, 0.025, 0.99, 0.02, 0.025, 8], [-0.03, 0.088, 0.027, 0.24, 0.088, 0.031, 6], [0.06, -0.03, 0.024, 0.09, -0.1, 0.022, 6]],
	"rpg": [[-0.46, 0.06, 0.066, -0.36, 0.06, 0.04, 8], [-0.36, 0.06, 0.038, 0.36, 0.06, 0.038, 8], [-0.12, 0.06, 0.047, 0.16, 0.06, 0.047, 7],
		[0.36, 0.06, 0.036, 0.47, 0.06, 0.078, 9], [0.47, 0.06, 0.078, 0.7, 0.06, 0.018, 9], [0.0, 0.02, 0.02, -0.02, -0.07, 0.018, 7]],
	"tube": [[-0.5, 0.07, 0.066, 0.58, 0.07, 0.066, 9], [0.56, 0.07, 0.075, 0.61, 0.07, 0.075, 6], [-0.52, 0.07, 0.075, -0.48, 0.07, 0.075, 6],
		[0.0, 0.0, 0.02, 0.0, -0.08, 0.018, 6], [0.3, 0.0, 0.02, 0.3, -0.06, 0.018, 6], [0.02, 0.15, 0.021, 0.18, 0.15, 0.021, 6]],
	"gl": [[-0.29, -0.045, 0.042, -0.06, 0.0, 0.029, 7], [-0.06, 0.01, 0.035, 0.06, 0.01, 0.04, 8], [0.06, 0.015, 0.047, 0.43, 0.015, 0.045, 8], [0.1, -0.03, 0.035, 0.28, -0.03, 0.03, 7]],
}

var _prims: Array = []
var _f := Vector3.FORWARD
var _chest := Vector3.ZERO          # 가슴의 자리와 방향 (드러난 갈비뼈와 턱 아래로 흐른 피)
var _chest_up := Vector3.UP
var _chest_front := Vector3.FORWARD


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var out: String = args[0]
	var only: Array = Array(args[1].split(",", false)) if args.size() > 1 else []       # 이 사람들만
	var some: Array = Array(args[2].split(",", false)) if args.size() > 2 else []       # 이 동작들만
	var half := PI / 8.0 if args.size() > 3 and args[3] == "half" else 0.0      # 8방향의 사이 방향만 구워요 (turns.py)
	var looks: Dictionary = LOOKS.merged(_held_looks())
	var shader := Shader.new()
	shader.code = FileAccess.get_file_as_string(get_script().resource_path.get_base_dir() + "/body.gdshader")
	var view := SubViewport.new()
	view.transparent_bg = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	view.size = Vector2i(CELL.x * 12, CELL.y * 8) * SS
	root.add_child(view)
	var rects: Array[ColorRect] = []
	for d in 8:
		for i in 12:
			var r := ColorRect.new()
			r.size = CELL * SS
			r.position = Vector2(i * CELL.x, d * CELL.y) * SS
			r.material = ShaderMaterial.new()
			r.material.shader = shader
			view.add_child(r)
			rects.append(r)
	for who: String in looks:
		if not only.is_empty() and not only.has(who) and not (only.has("melee") and _held_looks().has(who)):
			continue
		var look: Dictionary = looks[who]
		var anims: Dictionary = look["anims"]
		var cell: Vector2i = look.get("cell", CELL)
		var foot: Vector2 = look.get("foot", Vector2(48, 90))
		var row := 8 if look.get("zombie", false) else 12
		view.size = Vector2i(cell.x * row, cell.y * 8) * SS
		for j in rects.size():
			rects[j].size = cell * SS
			rects[j].position = Vector2(j % 12 * cell.x, j / 12 * cell.y) * SS
			rects[j].material.set_shader_parameter("cell", Vector2(cell))
			rects[j].material.set_shader_parameter("foot", foot)
		for anim: String in anims:
			if not some.is_empty() and not some.has(anim) or anim.begins_with("legs") and not who in ["human", "woman"]:
				continue
			var n: int = anims[anim]
			var fine: float = PI / 16.0 if RIDES.has(anim.trim_suffix(anim.right(1))) or RIDES.has(anim) else 0.0
			for d in 8:
				for i in 12:
					var r := rects[d * 12 + i]
					r.visible = i < n
					if i < n:
						_pose(look, anim, float(i) / n, d * PI / 4.0 + i * fine + half)
						_send(r.material, look)
			for k in 2:
				await process_frame
			await RenderingServer.frame_post_draw
			# 좀비는 칸 크기와 발 자리를 이름에 적어요 (animals.py가 둘째 장에 모아요)
			view.get_texture().get_image().save_png("%s/%s-%s-%d.png" % [out, who, anim, n] if not look.get("zombie", false) and not look.has("apart") else
				"%s/%s-%s-8-%d-%d-%d-%d-%d-z.png" % [out, who, anim, n, cell.x, cell.y, foot.x, foot.y])
		print(who)
	quit()


func _send(mat: ShaderMaterial, look: Dictionary) -> void:
	var a: Array[Vector4] = []
	var b: Array[Vector4] = []
	var m: Array[Vector4] = []
	var s: Array[Vector4] = []
	for p: Array in _prims:
		a.append(Vector4(p[0].x, p[0].y, p[0].z, p[1]))
		b.append(Vector4(p[2].x, p[2].y, p[2].z, p[3]))
		m.append(Vector4(p[4], p[5], p[6], p[7]))
		s.append(Vector4(p[8].x, p[8].y, p[8].z, 0))
	assert(a.size() <= 96)
	var t: Array[Vector4] = []
	for i in 12:
		var e: Array = TINT.get(i, ["808080", 0])
		var c := Color(String(e[0]))
		t.append(Vector4(c.r, c.g, c.b, e[1]))
	for pair: Array in [["fine", 0.0 if look.get("zombie", false) else (0.5 if look.get("only", false) else (2.0 if look.get("woman", false) else 1.0))], ["count", a.size()], ["pa", a], ["pb", b], ["pm", m], ["ps", s], ["tint", t], ["blood", look.get("blood", Vector4.ZERO)], ["bulk", look.get("bulk", 1.0)],
			["gore", look.get("gore", Vector4.ZERO)], ["torn", look.get("torn", 0.0)], ["head_k", _skull(look)], ["jaw", float(look.get("gape", 0.0)) * 0.034],
			["chest", _chest], ["chest_up", _chest_up], ["chest_front", _chest_front]]:
		mat.set_shader_parameter(pair[0], pair[1])


## 뼈대 하나. mat = 재질, k = 같은 재질끼리 섞이는 정도, tag = 무늬 구분, squash = 앞뒤 납작함(0이면 안 함)
func _bone(a: Vector3, ra: float, b: Vector3, rb: float, mat: int, k := 0.03, tag := 0.0, squash := 0.0, front := Vector3.ZERO) -> void:
	_prims.append([a, ra, b, rb, mat, k, tag, squash, _f if front == Vector3.ZERO else front])


## 활은 왼손에 세워 들고, 겨눌 때는 시위를 오른손까지 당겨요. 석궁은 활이 옆으로 누워 있어요
func _bow(id: String, drawn: bool, at: Vector3, dir: Vector3) -> void:
	var up := (UP - dir * UP.dot(dir)).normalized()
	var over := dir.cross(up)
	if id == "xbow":
		_bone(at - dir * 0.28 - up * 0.045, 0.038, at - dir * 0.02, 0.028, 7, 0.01)
		_bone(at - dir * 0.02, 0.028, at + dir * 0.46, 0.024, 6, 0.01)
		_bone(at + dir * 0.02 + up * 0.055, 0.017, at + dir * 0.18 + up * 0.055, 0.019, 6, 0.004)
		_bone(at + dir * 0.44, 0.032, at + dir * 0.5, 0.026, 8, 0.004)
		for k: float in [-1.0, 1.0]:
			var tip := at + dir * 0.3 + over * k * 0.31
			_bone(at + dir * 0.45, 0.024, at + dir * 0.42 + over * k * 0.17, 0.018, 8, 0.01)
			_bone(at + dir * 0.42 + over * k * 0.17, 0.018, tip, 0.013, 8, 0.01)
			_bone(tip, 0.008, at + dir * 0.1 + up * 0.02, 0.008, 9, 0.002)
		_bone(at + dir * 0.1 + up * 0.03, 0.011, at + dir * 0.5 + up * 0.03, 0.009, 7, 0.002)
		return
	var hand := at + dir * 0.32
	if id == "cbow":
		_compound(drawn, at, hand, dir, up, over)
		return
	var tall := 0.62
	var back := 0.27 if drawn else 0.15
	_bone(hand - up * 0.1, 0.022, hand + up * 0.1, 0.022, 7, 0.01)
	for k: float in [-1.0, 1.0]:
		var mid := hand + up * k * tall * 0.55 + dir * 0.03
		var tip := hand + up * k * tall * (0.94 if drawn else 1.0) - dir * back
		_bone(hand + up * k * 0.08, 0.021, mid, 0.019, 7, 0.01)
		_bone(mid, 0.019, tip, 0.012, 7, 0.01)
		_bone(tip, 0.008, at if drawn else hand - dir * back, 0.008, 8, 0.002)
	if drawn:
		_bone(at, 0.01, hand + dir * 0.12, 0.009, 7, 0.002)
		_bone(hand + dir * 0.12, 0.014, hand + dir * 0.17, 0.004, 8, 0.002)


## 컴파운드 활: 앞으로 불룩한 쇠 몸통, 짧고 가파른 날개, 양 끝의 큰 바퀴, 엇갈린 줄, 조준기와 앞으로 뻗은 균형추
func _compound(drawn: bool, at: Vector3, hand: Vector3, dir: Vector3, up: Vector3, over: Vector3) -> void:
	_bone(hand - up * 0.055, 0.023, hand + up * 0.055, 0.023, 7, 0.004)
	var ends: Array[Vector3] = []
	for k: float in [-1.0, 1.0]:
		var bend := hand + up * k * 0.13 + dir * 0.055
		var pocket := hand + up * k * 0.25 + dir * 0.05
		var tip := hand + up * k * (0.385 if drawn else 0.41) - dir * (0.17 if drawn else 0.11)
		_bone(hand + up * k * 0.05, 0.02, bend, 0.022, 8, 0.012)
		_bone(bend, 0.022, pocket, 0.024, 8, 0.012)
		_bone(pocket, 0.019, tip, 0.014, 6, 0.004)
		_bone(tip - up * 0.02, 0.033, tip + up * 0.02, 0.033, 6, 0.004, 0.0, 0.45, over)      # 납작한 바퀴와 굴대
		_bone(tip - over * 0.022, 0.013, tip + over * 0.022, 0.013, 8, 0.002)
		ends.append(tip)
		_bone(tip - dir * 0.03, 0.007, at if drawn else hand - dir * 0.14, 0.007, 9, 0.002)
	_bone(ends[0] + dir * 0.03, 0.006, ends[1] - dir * 0.0, 0.006, 8, 0.002)
	_bone(hand + up * 0.12 + dir * 0.06, 0.01, hand + up * 0.13 + dir * 0.1 + over * 0.04, 0.016, 6, 0.002)
	_bone(hand - up * 0.08 + dir * 0.05, 0.012, hand - up * 0.08 + dir * 0.26, 0.016, 6, 0.002)
	if drawn:
		_bone(at, 0.01, hand + dir * 0.12, 0.009, 7, 0.002)
		_bone(hand + dir * 0.12, 0.014, hand + dir * 0.17, 0.004, 8, 0.002)


## 두 마디 다리: 엉덩이에서 발목까지, 무릎이 앞으로 굽어요.
func _knee(hip: Vector3, foot: Vector3, l1: float, l2: float, fwd: Vector3) -> Vector3:
	var v := foot - hip
	var d := clampf(v.length(), 0.05, l1 + l2 - 0.001)
	var dir := v.normalized()
	var x := (l1 * l1 - l2 * l2 + d * d) / (2.0 * d)
	var h := sqrt(maxf(0.0, l1 * l1 - x * x))
	return hip + dir * x + (fwd - dir * fwd.dot(dir)).normalized() * h


## 발이 땅을 떠나 다시 딛기까지의 열쇠 자세: [때, 앞뒤, 높이, 발끝 들림]. 처음과 끝은 디딘 발의 끝과 처음이에요
const WALK_SWING := [[0.0, -0.42, 0.1, -0.75], [0.22, -0.33, 0.185, -0.85], [0.5, 0.02, 0.13, -0.3], [0.78, 0.36, 0.085, 0.2], [1.0, 0.38, 0.0, 0.32]]
const RUN_SWING := [[0.0, -0.43, 0.13, -0.95], [0.16, -0.52, 0.34, -1.45], [0.38, -0.33, 0.43, -1.45], [0.6, 0.05, 0.31, -0.7], [0.82, 0.33, 0.12, 0.0], [1.0, 0.29, 0.0, 0.1]]


## 열쇠 자세들 사이를 매끈하게 이어요
func _between(keys: Array, k: float) -> Array:
	var j := 1
	while j < keys.size() - 1 and keys[j][0] < k:
		j += 1
	var a: Array = keys[j - 1]
	var b: Array = keys[j]
	var before: Array = keys[maxi(0, j - 2)]
	var after: Array = keys[mini(keys.size() - 1, j + 1)]
	var span: float = b[0] - a[0]
	var out: Array = []
	for c in range(1, a.size()):
		out.append(cubic_interpolate_in_time(a[c], b[c], before[c], after[c], k - a[0], span, before[0] - a[0], after[0] - a[0]))
	return out


## 산 사람의 걸음: 뒤꿈치부터 딛고, 발바닥으로 구르고, 발끝으로 밀어요. [앞뒤, 높이, 발끝 들림]
## 디딘 발은 뒤로 고르게 밀려나요. 0.8미터를 한 바퀴의 0.42 동안 딛어서 한 바퀴에 1.9미터를 가요 (gait.gd의 WALK)
func _stride(p: float) -> Array:
	p = fposmod(p, 1.0)
	if p < 0.42:
		var up := smoothstep(0.24, 0.42, p)
		return [lerpf(0.38, -0.42, p / 0.42), up * 0.1, 0.32 * (1.0 - smoothstep(0.0, 0.09, p)) - 0.75 * up]
	return _between(WALK_SWING, (p - 0.42) / 0.58)


## 달음박질: 짧게 딛고 길게 떠요. 뒤로 찬 발은 엉덩이 가까이 접혔다가 무릎부터 앞으로 나와요
## 0.72미터를 한 바퀴의 0.24 동안 딛어서 한 바퀴에 3.0미터를 가요 (gait.gd의 RUN)
func _sprint(p: float) -> Array:
	p = fposmod(p, 1.0)
	if p < 0.24:
		var up := smoothstep(0.1, 0.24, p)
		return [lerpf(0.29, -0.43, p / 0.24), up * 0.13, 0.1 * (1.0 - smoothstep(0.0, 0.07, p)) - 0.95 * up]
	return _between(RUN_SWING, (p - 0.24) / 0.76)


## 걸을 때 발의 자리: [앞뒤, 높이, 발끝 들림]
func _step(p: float, reach: float, lift: float) -> Array:
	p = fposmod(p, 1.0)
	if p < 0.55:
		return [lerpf(reach, -reach, p / 0.55), 0.0, 0.0]
	var k := (p - 0.55) / 0.45
	return [lerpf(-reach, reach, smoothstep(0.0, 1.0, k)), sin(k * PI) * lift, -0.5 * (1.0 - k) + 0.35 * k]


## 저들의 걸음. 디딘 발은 뒤로 고르게 밀려나서, 몸이 나아간 만큼만 가면 땅에서 미끄러지지 않아요.
## far = 한 바퀴에 나아가는 길이 (미터, gait.gd의 DEAD와 같아야 해요), on = 디디고 있는 몫, drag = 끌리는 정도 (0 = 들어 옮겨요)
func _limp(p: float, far: float, on: float, lift: float, drag := 0.0) -> Array:
	p = fposmod(p, 1.0)
	var front := far * on * 0.46
	var back := front - far * on
	if p < on:
		var up := smoothstep(on * 0.66, on, p)
		return [lerpf(front, back, p / on), up * 0.07 * (1.0 - drag), 0.2 * (1.0 - smoothstep(0.0, 0.1, p)) * (1.0 - drag) - 0.5 * up]
	var k := (p - on) / (1.0 - on)
	return [lerpf(back, front, k * k * (3.0 - 2.0 * k)), lerpf(0.07 * (1.0 - drag), 0.0, k) + sin(pow(k, 0.8) * PI) * lift, lerpf(-0.5 - 0.35 * drag, 0.2 - 0.3 * drag, smoothstep(0.15, 0.9, k))]


var _hip := Vector3.ZERO
var _up := Vector3.UP
var _fore := Vector3.ZERO
var _hunch := 0.0


## 몸의 비율: 키가 머리 다섯 개 반쯤 되게 머리를 키우고, 어깨와 팔은 가늘게 (몸집이 큰 괴물은 제 비율이 따로 있어요)
const HEAD := 1.34


func _skull(look: Dictionary) -> float:
	return look.get("head", 1.0) * (1.0 if look.has("cell") else HEAD)


func _pose(look: Dictionary, anim: String, t: float, ang: float) -> void:
	_prims = []
	var zombie: bool = look.get("zombie", false)
	var f := Vector3(cos(ang), 0, sin(ang))      # 바라보는 방향 (z = 카메라 쪽)
	var s := Vector3(-f.z, 0, f.x)               # 몸의 오른쪽 … 화면에서 시계 방향
	_f = f
	var bat := anim.begins_with("b") or anim == "swing"
	var long := anim.begins_with("g") or anim == "aiml"
	var kind := anim.substr(1) if anim in ["bidle", "bwalk", "brun", "gidle", "gwalk", "grun"] else anim
	var ph := t * TAU
	if look.get("infant", false):
		_infant(f, s, ph, kind == "hush")
		return
	var ride: Dictionary = RIDES.get("cyc" if kind.begins_with("cyc") else kind, {})
	var lean := 0.05
	var bob := 0.0
	var twist := 0.0
	var fl := [0.05, 0.0, 0.0]
	var fr := [-0.05, 0.0, 0.0]
	var spread := 0.095
	var go := 0.0                                # 가는 쪽이 바라보는 쪽에서 오른쪽으로 돌아간 각도
	# 팔: [앞뒤 각도, 벌어짐, 팔꿈치]
	var al := [0.05, 0.16, 0.25]
	var ar := [0.05, 0.16, 0.25]
	var head := Vector3(0, 0, 0)                 # 앞, 옆 기울기
	var fine := not zombie                       # 산 사람: 새 몸과 새 걸음
	var bow := 0.0                               # 등이 굽은 정도
	var sway := 0.0                              # 디딘 발 쪽으로 골반이 실리는 정도
	if kind == "legst":
		# 무릎을 들었다가 내리밟는 다리. 윗몸은 서 있는 그림을 얹어요
		var i := roundi(t * 6.0)
		fl = [-0.05, 0.0, 0.0]
		fr = [[0.1, 0.2, -0.3], [0.24, 0.42, 0.1], [0.3, 0.46, 0.25], [0.33, 0.14, 0.1], [0.33, 0.0, 0.0], [0.2, 0.05, 0.0]][i]
		spread = 0.1; lean = 0.08; twist = 0.25; bob = -0.06
	elif kind.begins_with("legs"):
		go = int(kind.right(1)) * PI * 0.25
		# 옆으로는 발이 엇갈리지 않게 보폭을 줄이고 다리를 벌려요
		var far := Vector2(cos(go) * 0.38, sin(go) * 0.2).length()
		fl = _step(t, far, 0.1); fr = _step(t + 0.5, far, 0.1)
		fl[2] *= cos(go); fr[2] *= cos(go)
		go = atan2(sin(go) * 0.2, cos(go) * 0.38)
		spread = 0.105 + 0.03 * absf(sin(go))
		lean = 0.08; twist = 0.25; bob = -0.06 - 0.02 * cos(ph * 2.0)      # iso_view.gd의 _person_art가 윗몸을 여기에 맞춰요
		ar = [1.42, -0.22, 0.1]; al = [1.35, -0.45, 0.35]
	match kind:
		"idle":
			bob = -0.012 - 0.008 * sin(ph)
			al[1] += 0.02 * sin(ph)
			if fine:
				# 한 다리에 몸을 싣고 편하게 서요
				bob = -0.006 - 0.004 * sin(ph); lean = 0.015; twist = 0.08; sway = 0.55
				fl = [0.075, 0.0, 0.0]; fr = [-0.035, 0.0, 0.0]; spread = 0.088
				al = [0.09, 0.15 + 0.012 * sin(ph), 0.26]; ar = [-0.03, 0.13 + 0.012 * sin(ph), 0.2]
		"walk":
			fl = _step(t, 0.27, 0.09); fr = _step(t + 0.5, 0.27, 0.09)
			lean = 0.1; bob = -0.035 + 0.02 * cos(ph * 2.0); twist = 0.14 * cos(ph)
			al = [-0.45 * cos(ph), 0.14, 0.35]; ar = [0.45 * cos(ph), 0.14, 0.35]
			if fine:
				fl = _stride(t); fr = _stride(t + 0.5); spread = 0.072; sway = sin(ph)
				lean = 0.05; bob = -0.046 - 0.036 * cos(ph * 2.0 + 0.2); twist = 0.16 * cos(ph)
				al = [0.02 - 0.36 * cos(ph - 0.15), 0.13, 0.3 + 0.22 * maxf(0.0, -cos(ph - 0.4))]; ar = [0.02 + 0.36 * cos(ph - 0.15), 0.13, 0.3 + 0.22 * maxf(0.0, cos(ph - 0.4))]
				head = Vector3(0.03, 0.0, 0)
		"run":
			fl = _step(t, 0.42, 0.26); fr = _step(t + 0.5, 0.42, 0.26)
			lean = 0.3; bob = -0.07 + 0.035 * cos(ph * 2.0); twist = 0.25 * cos(ph)
			al = [-0.85 * cos(ph), 0.16, 1.35]; ar = [0.85 * cos(ph), 0.16, 1.35]
			if fine:
				fl = _sprint(t); fr = _sprint(t + 0.5); spread = 0.066; sway = 0.5 * sin(ph)
				# 디딜 때 몸이 내려앉고, 두 발이 다 뜬 동안 솟아요. 팔은 팔꿈치를 접은 채 앞으로는 짧게, 뒤로는 길게 쳐요
				lean = 0.26; bow = 0.2; bob = -0.036 - 0.024 * cos(ph * 2.0 - 1.7); twist = 0.26 * cos(ph - 0.2)
				al = [-0.02 - 0.58 * cos(ph - 0.25), 0.16, 1.42 - 0.1 * cos(ph - 0.25), 0.42]; ar = [-0.02 + 0.58 * cos(ph - 0.25), 0.16, 1.42 + 0.1 * cos(ph - 0.25), 0.42]
				head = Vector3(0.22, 0.0, 0)
		"swing":
			# 어깨 뒤로 젖혔다가 앞으로 내려쳐요
			var k := smoothstep(0.0, 0.55, t)
			fl = [0.22, 0.0, 0.0]; fr = [-0.2, 0.0, 0.0]
			lean = lerpf(-0.06, 0.32, k); twist = lerpf(-0.6, 0.65, k); bob = -0.05
			ar = [lerpf(2.7, 0.75, k), 0.3, lerpf(1.1, 0.15, k)]; al = [lerpf(1.9, 0.6, k), -0.1, lerpf(1.2, 0.6, k)]
		"aim":
			fl = [0.16, 0.0, 0.0]; fr = [-0.14, 0.0, 0.0]; lean = 0.08; twist = 0.25; bob = -0.03
			ar = [1.42, -0.22, 0.1]; al = [1.35, -0.45, 0.35]
		"aiml":
			fl = [0.17, 0.0, 0.0]; fr = [-0.15, 0.0, 0.0]; lean = 0.12; twist = -0.45; bob = -0.04
		"sit":
			fl = [0.24, 0.12, 0.0]; fr = [0.2, 0.12, 0.0]; lean = 0.3; bob = -0.3
			al = [1.05, 0.1, 0.25]; ar = [1.05, 0.1, 0.25]
		"kneel":
			# 한쪽 무릎을 꿇고 앉아서 두 손으로 뒤져요. 앞의 세 장은 앉는 동안이고, 나머지 일곱 장이 되풀이돼요
			var i := roundi(t * 10.0)
			var k := smoothstep(0.0, 1.0, minf(1.0, (i + 1) / 4.0))
			var w := (i - 3) / 7.0 * TAU if i >= 3 else 0.0
			fl = [lerpf(0.1, 0.27, k), 0.0, 0.0]; fr = [lerpf(-0.06, -0.36, k), lerpf(0.0, 0.03, k), lerpf(0.0, -1.05, k)]
			lean = lerpf(0.12, 0.98, k) + 0.03 * sin(w); bob = lerpf(-0.02, -0.43, k); spread = lerpf(0.09, 0.105, k); twist = 0.16 * sin(w) * k
			al = [lerpf(0.2, 1.3, k) + 0.16 * sin(w), 0.02, lerpf(0.3, 0.32, k) + 0.2 * cos(w)]
			ar = [lerpf(0.2, 1.22, k) + 0.2 * sin(w + 2.4), 0.02, lerpf(0.3, 0.36, k) + 0.26 * cos(w + 2.4)]
			head = Vector3(lerpf(0.1, 0.34, k), 0.06 * sin(w), 0)
		"rummage":
			# 서서 서랍과 선반을 뒤져요
			fl = [0.09, 0.0, 0.0]; fr = [-0.07, 0.0, 0.0]; spread = 0.1; sway = 0.3 * sin(ph)
			lean = 0.3 + 0.03 * sin(ph); bob = -0.035; twist = 0.14 * sin(ph)
			al = [0.85 + 0.2 * sin(ph), 0.02, 0.62 - 0.3 * sin(ph)]; ar = [0.8 - 0.22 * sin(ph + 0.5), 0.02, 0.66 + 0.3 * sin(ph + 0.5)]
			head = Vector3(0.3, 0.05 * sin(ph), 0)
		"yield":
			fl = [-0.38, 0.03, -1.1]; fr = [-0.4, 0.03, -1.1]; lean = 0.03; bob = -0.4; spread = 0.12
			al = [2.75, 0.34, 0.75]; ar = [2.7, 0.36, 0.8]; head = Vector3(0.22, 0.05, 0)
		"air":
			fl = [0.3, 0.38, 0.2]; fr = [-0.3, 0.22, -0.5]; lean = 0.3; bob = 0.0
			al = [1.5, 0.35, 0.3]; ar = [1.1, 0.4, 0.4]
		"climb":
			fl = [0.16, 0.12 + 0.14 * sin(ph), 0.3]; fr = [0.16, 0.12 - 0.14 * sin(ph), 0.3]; lean = 0.05
			al = [2.7 + 0.25 * sin(ph), 0.12, 0.2]; ar = [2.7 - 0.25 * sin(ph), 0.12, 0.2]
		"lunge":
			var k := sin(minf(t * 1.3, 1.0) * PI)
			fl = [0.2 + 0.1 * k, 0.0, 0.0]; fr = [-0.24, 0.0, -0.2]; lean = 0.3 + 0.28 * k; bob = -0.07; bow = 0.3
			al = [1.35 + 0.3 * k, 0.16, 0.5 - 0.4 * k]; ar = [1.55 + 0.2 * k, 0.12, 0.6 - 0.5 * k]; head = Vector3(-0.1, 0.1, 0)
		"shamble":
			# 한쪽 다리를 끌어요
			fl = _limp(t, 0.89, 0.62, 0.05); fr = _limp(t + 0.56, 0.89, 0.5, 0.015, 1.0)
			lean = 0.24 + 0.04 * sin(ph); bow = 0.45; bob = -0.06 + 0.025 * cos(ph); twist = 0.1 + 0.16 * cos(ph); sway = sin(ph)
			al = [0.3 - 0.18 * cos(ph), 0.1, 0.2 + 0.08 * sin(ph)]; ar = [0.24 + 0.2 * cos(ph), 0.08, 0.14 - 0.08 * sin(ph)]; head = Vector3(0.45, 0.14 + 0.1 * sin(ph), 0)
		"reach":
			# 성큼성큼 덮쳐 와요. 두 발이 다 뜨는 때가 잠깐 있어요
			fl = _limp(t, 1.9, 0.46, 0.16); fr = _limp(t + 0.52, 1.9, 0.4, 0.09, 0.3)
			lean = 0.4 + 0.05 * sin(ph); bow = 0.3; bob = -0.1 - 0.035 * cos(ph * 2.0 - 1.4); twist = 0.22 * cos(ph)
			al = [0.88 + 0.2 * sin(ph), 0.1, 0.5]; ar = [0.5 - 0.26 * sin(ph), 0.12, 0.62]; head = Vector3(0.05, 0.16, 0)
	var fell := 0.0
	if TUMBLE.has(kind):
		var keys: Array = TUMBLE[kind]
		var u := t * (1.2 if zombie else 8.0 / 7.0)      # 마지막 장이 마지막 자세예요
		var j := 1
		while j < keys.size() - 1 and keys[j][0] < u:
			j += 1
		var w := smoothstep(0.0, 1.0, inverse_lerp(keys[j - 1][0], keys[j][0], u))
		var q: Array = []
		for c in 17:
			q.append(lerpf(keys[j - 1][c], keys[j][c], w))
		fell = q[1]; lean = q[2]; bob = q[3]
		al = [q[4], q[5], q[6]]; ar = [q[7], q[8], q[9]]; fl = [q[10], q[11], q[12]]; fr = [q[13], q[14], q[15]]
		head = Vector3(q[16], 0, 0)
	match kind if FALLEN.has(kind) else "":
		"back":
			lean = 0.0; al = [0.5, 1.1, 0.3]; ar = [2.4, 0.7, 0.5]; fl = [0.22, 0.2, 0.0]; fr = [-0.08, 0.0, 0.0]; twist = 0.2; head = Vector3(0.0, 0.5, 0)
		"curl":
			lean = 0.5; bob = -0.12; al = [0.9, 0.1, 1.5]; ar = [0.7, 0.1, 1.7]; fl = [0.38, 0.42, 0.0]; fr = [0.26, 0.34, 0.0]; head = Vector3(0.7, 0.0, 0)
		"slump":
			lean = -0.2; bob = -0.79; al = [0.35, 0.3, 0.25]; ar = [0.2, 0.42, 0.5]; fl = [0.76, 0.0, 0.5]; fr = [0.68, 0.03, 0.4]; spread = 0.13; head = Vector3(1.1, 0.35, 0)
	if zombie and kind == "idle":
		lean = 0.17 + 0.03 * sin(ph); bow = 0.45; twist = 0.14 + 0.06 * sin(ph); sway = sin(ph); bob = -0.035
		fl = [0.1, 0.0, 0.0]; fr = [-0.09, 0.0, 0.0]; spread = 0.1
		al = [0.26 + 0.05 * sin(ph), 0.1, 0.16]; ar = [0.18 + 0.06 * sin(ph + 0.7), 0.08, 0.1]; head = Vector3(0.5 + 0.12 * cos(ph), 0.2 * sin(ph + 0.5), 0)
	lean += look.get("hunch", 0.0) + look.get("stoop", 0.0)
	var legs: float = look.get("legs", 1.0)
	var reach: float = look.get("arms", 1.0)
	var thick: float = look.get("thick", 1.0)
	var wide: float = look.get("wide", 1.0)
	var skull: float = _skull(look)
	var claw: float = look.get("claw", 0.0)
	var half: bool = look.get("half", false)
	var bare_top: int = 1 if look.get("bare", false) else 0
	if thick > 1.0: spread *= 1.0 + (thick - 1.0) * 0.8
	if zombie and not FALLEN.has(kind):
		# 고개가 한쪽으로 꺾여 있어요
		head.y += 0.16
	if half:
		# 두 팔로 번갈아 바닥을 짚어 몸을 끌어요
		lean = 1.28 + 0.05 * sin(ph); bob = -0.76; twist = 0.22 * cos(ph); head = Vector3(-0.1, 0.15 * sin(ph), 0)
		al = [2.55 + 0.45 * cos(ph), 0.3, 0.25 + 0.3 * sin(ph)]; ar = [2.55 - 0.45 * cos(ph), 0.3, 0.25 - 0.3 * sin(ph)]
		if kind == "lunge":
			var k := sin(minf(t * 1.3, 1.0) * PI)
			lean = 1.1 - 0.25 * k; al = [2.0 + 0.5 * k, 0.15, 0.3]; ar = [2.2 + 0.5 * k, 0.2, 0.4 - 0.4 * k]
		elif kind == "idle":
			lean = 1.42; al = [2.6, 0.5, 0.5]; ar = [2.2, 0.6, 0.9]; twist = 0.1; head = Vector3(0.0, 0.3 + 0.05 * sin(ph), 0)
	if look.get("cradle", false) and kind != "down":
		# 무슨 일이 있어도 두 팔은 안은 채예요
		al = [0.62 + 0.04 * sin(ph), -0.3, 1.25]; ar = [0.5 + 0.04 * sin(ph), -0.3, 1.45]; lean = minf(lean, 0.3); head = Vector3(0.3, -0.1, 0)
	if not ride.is_empty():
		lean = ride["lean"]
		bob = ride["seat"][1] - 0.9
		var foot: Array = ride["feet"]
		spread = foot[1] - 0.015
		fl = [foot[0] + lean * 0.05, foot[2] - 0.085, 0.0]
		fr = fl.duplicate()
		if kind.begins_with("cyc"):
			# 페달: 반대쪽 발이 반 바퀴 뒤에 와요
			var turn := "abcd".find(kind.right(1)) * PI * 0.5
			for k in 2:
				var leg: Array = [fl, fr][k]
				leg[0] += cos(turn + k * PI) * 0.16
				leg[1] += -sin(turn + k * PI) * 0.16
				leg[2] = 0.12
		# 탈것이 가리는 곳: 바퀴, 엔진, 안장
		var side_way := Vector3(-f.z, 0, f.x)
		var body: Array = [[-0.7, 0.31, 0.29, -0.7, 0.31, 0.29], [0.72, 0.31, 0.29, 0.72, 0.31, 0.29], [-0.12, 0.48, 0.2, 0.2, 0.52, 0.2], [0.1, 0.84, 0.12, 0.32, 0.84, 0.12]]
		var flat_by := 0.35
		if kind == "scoot":
			body = [[-0.55, 0.52, 0.17, -0.3, 0.52, 0.17], [0.37, 0.4, 0.09, 0.37, 0.85, 0.09]]
			flat_by = 0.9
		elif kind.begins_with("cyc"):
			body = [[-0.52, 0.34, 0.32, -0.52, 0.34, 0.32], [0.52, 0.34, 0.32, 0.52, 0.34, 0.32]]
			flat_by = 0.08
		elif kind == "horse":
			# 말의 몸통, 목, 머리 (bake_animals.gd의 말과 맞춰요)
			body = [[-0.5, 1.2, 0.26, 0.5, 1.22, 0.25], [0.6, 1.34, 0.15, 0.98, 1.8, 0.09], [0.98, 1.84, 0.09, 1.28, 1.6, 0.06]]
			flat_by = 0.82
		for one: Array in body:
			_bone(f * one[0] + UP * one[1], one[2], f * (one[3] + 0.002) + UP * one[4], one[5], 11, 0.001, 0.0, flat_by, side_way)
	if bat and kind in ["idle", "walk"]:
		ar = [ar[0] * 0.4 + 0.15, 0.2, 0.55]

	var hip_h := (0.918 if fine and ride.is_empty() else 0.9) * legs + bob
	var pel := UP * hip_h + f * (lean * -0.08) - s * sway * 0.02
	if kind == "climb": pel += f * -0.06
	if not ride.is_empty(): pel = UP * hip_h + f * float(ride["seat"][0])
	var ut := (UP * cos(lean) + f * sin(lean)).normalized()
	var ft := (f * cos(lean) - UP * sin(lean)).normalized()
	var st := (s * cos(twist) + ft * sin(twist)).normalized()
	var fc := (ft * cos(twist) - s * sin(twist)).normalized()    # 가슴이 향한 쪽
	var sh_y := 0.5
	_hip = pel; _up = ut; _fore = ft; _hunch = bow

	# 다리
	var side := -1.0
	var knees: Array[Vector3] = []
	for leg: Array in [fl, fr] if not half else []:
		var hip := pel + s * side * spread
		var ankle: Vector3 = (f * cos(go) + s * sin(go)) * leg[0] - f * lean * 0.05 + s * side * (spread + 0.015) + UP * (0.085 + leg[1])
		if legs != 1.0: ankle += f * leg[0] * (legs - 1.0)
		var knee := _knee(hip, ankle, 0.42 * legs, 0.42 * legs, f + s * side * 0.12)
		var bare: bool = zombie and side > 0.0 and not look.get("sleeved", false)
		knees.append(hip)
		knees.append(knee)
		var tk := thick * (0.86 if zombie and thick <= 1.0 else 1.0)
		if fine:
			_leg(look, f, hip, knee, ankle, leg[2], side)
			side = 1.0
			continue
		_bone(hip, 0.088 * tk, knee, 0.064 * tk, 2, 0.05, side + 2.0)
		if bare:
			# 찢어진 바지 아래 드러난 정강이
			_bone(knee, 0.064 * tk, knee.lerp(ankle, 0.35), 0.062 * tk, 2, 0.03, 4.0)
			_bone(knee.lerp(ankle, 0.3), 0.044 * thick, ankle, 0.033 * thick, 1, 0.02, 5.0)
		else:
			_bone(knee, 0.063 * tk, ankle + UP * 0.02, 0.056 * tk, 2, 0.04, side + 5.0)
		var toe := (f * cos(leg[2]) + UP * sin(leg[2])).normalized()
		_bone(ankle + UP * 0.03, 0.05, ankle - UP * 0.03, 0.052, 3, 0.03)
		_bone(ankle - UP * 0.038 - toe * 0.03, 0.045, ankle - UP * 0.042 + toe * 0.13, 0.038, 3, 0.04)
		side = 1.0
	if half:
		# 끊긴 허리에서 쏟아진 것들
		_bone(pel - st * 0.07, 0.085, pel + st * 0.07, 0.085, 9, 0.05, 20.0)
		var drag := 0.03 * sin(ph)
		_bone(pel - f * 0.05 + UP * -0.05, 0.05, pel - f * 0.2 + s * (0.05 + drag) - UP * 0.09, 0.036, 9, 0.04, 20.0)
		_bone(pel - f * 0.2 + s * (0.05 + drag) - UP * 0.09, 0.034, pel - f * 0.4 - s * (0.03 + drag) - UP * 0.1, 0.024, 9, 0.03, 20.0)
		_bone(pel - f * 0.06 - s * 0.06 - UP * 0.07, 0.036, pel - f * 0.3 - s * 0.13 - UP * 0.1, 0.022, 9, 0.03, 20.0)
		_bone(pel, 0.022, pel - ut * 0.13, 0.017, 8, 0.01, 22.0)      # 등뼈
	elif fine:
		var hips := 1.06 if look.get("woman", false) else 1.0
		_bone(pel - s * 0.056 * hips, 0.093 * hips, pel + s * 0.056 * hips, 0.093 * hips, 2, 0.05, 32.0)
	else:
		_bone(pel - s * 0.06 * wide, 0.105 * lerpf(1.0, thick, 0.6), pel + s * 0.06 * wide, 0.105 * lerpf(1.0, thick, 0.6), 2, 0.06, 0.0)

	# 몸통
	var thin: float = look.get("thin", 0.93 if zombie else 1.0)
	_chest = _spine(0.3)
	_chest_up = ut
	_chest_front = fc
	var waist := lerpf(1.0, wide, 0.4)
	if fine:
		_torso(look, pel, ut, st, fc, sh_y)
	else: _bone(_spine(0.09) - s * 0.075 * waist, 0.108 * thin, _spine(0.09) + s * 0.075 * waist, 0.108 * thin, bare_top, 0.09, 1.0, 0.9)
	if not fine: _bone(_spine(0.24) - st * 0.07 * waist, 0.112 * thin, _spine(0.24) + st * 0.07 * waist, 0.112 * thin, bare_top, 0.09, 1.0, 0.9, fc)
	if not fine: _bone(_spine(0.38) - st * 0.09 * wide, 0.122 * thin, _spine(0.38) + st * 0.09 * wide, 0.122 * thin, bare_top, 0.09, 1.0, 0.88, fc)
	var trap := 0.062 * (1.0 if thin < 1.2 else thin * 1.05)
	if not fine: _bone(_spine(sh_y - 0.015) - st * 0.15 * wide, trap, _spine(sh_y - 0.015) + st * 0.15 * wide, trap, bare_top, 0.07, 1.0)
	var fat: float = look.get("fat", 0.0)
	if fat > 0.0:
		# 부푼 배. 옷이 다 못 덮어서 아랫배가 나와요
		_bone(_spine(0.21) + fc * 0.09 * fat - st * 0.05, 0.12 + 0.07 * fat, _spine(0.21) + fc * 0.09 * fat + st * 0.05, 0.12 + 0.07 * fat, 0, 0.1, 1.0)
		_bone(_spine(0.1) + fc * 0.135 * fat - st * 0.05, 0.06 + 0.075 * fat, _spine(0.1) + fc * 0.135 * fat + st * 0.05, 0.06 + 0.075 * fat, 1, 0.05, 8.0)
	var coat: float = look.get("coat", 0.0)
	if coat > 0.0:
		# 다리를 따라 벌어지는 옷자락
		for k in 2:
			var low := knees[k * 2].lerp(knees[k * 2 + 1], coat)
			_bone(knees[k * 2] + UP * 0.06, 0.112 * lerpf(thin, 1.0, 0.5), low, 0.098, 0, 0.08, 1.0)
		_bone(knees[0].lerp(knees[1], coat * 0.8), 0.085, knees[2].lerp(knees[3], coat * 0.8), 0.085, 0, 0.09, 1.0)
	if look.get("spine", false):
		for k in 6:
			var root_at := _spine((0.1 + 0.085 * k)) - fc * (0.1 * thin + (0.1 if look.get("hump", 0.0) > 0.0 else 0.0))
			_bone(root_at, 0.03, root_at - fc * (0.11 + 0.03 * sin(k * 1.3)) + ut * 0.05, 0.005, 8, 0.004, 22.0)
	if look.get("tubes", false):
		for k: Array in [[-0.16, 0.45, -0.24, 0.34], [0.0, 0.5, 0.26, 0.42], [0.14, 0.3, 0.3, 0.12]]:
			var a := _spine(float(k[1])) - fc * 0.24 + st * float(k[0])
			var b := _spine((float(k[1]) + 0.12)) - fc * 0.3 + st * lerpf(k[0], k[2], 0.5)
			var c := _spine(float(k[3])) + fc * 0.02 + st * float(k[2])
			_bone(a, 0.03, b, 0.024, 6, 0.01)
			_bone(b, 0.024, c, 0.024, 6, 0.01)
			_bone(a, 0.042, a - fc * 0.02, 0.042, 8, 0.004)
		_bone(_spine(0.52) - st * 0.09, 0.1, _spine(0.52) + st * 0.09, 0.1, 8, 0.02)
	if look.get("hump", 0.0) > 0.0:
		_bone(_spine(0.44) - fc * 0.09 - st * 0.1, 0.17, _spine(0.4) - fc * 0.1 + st * 0.14, 0.2, 1, 0.12, 1.0)
		for k: Array in [[0.5, -0.24, -0.06, 0.055], [0.34, -0.27, 0.12, 0.07], [0.58, -0.12, 0.22, 0.06], [0.2, -0.2, -0.1, 0.045], [0.5, 0.05, 0.3, 0.05]]:
			_bone(_spine(k[0]) + fc * k[1] + st * k[2], k[3], _spine((k[0] + 0.02)) + fc * k[1] + st * k[2], k[3], 1, 0.05, 21.0)
	if look.get("vest", false):
		_bone(_spine(0.2) - st * 0.07, 0.132, _spine(0.2) + st * 0.07, 0.132, 9, 0.08, 23.0, 0.95, fc)
		_bone(_spine(0.38) - st * 0.08, 0.14, _spine(0.38) + st * 0.08, 0.14, 9, 0.08, 23.0, 0.92, fc)
		for k: float in [-0.08, 0.0, 0.08]:
			_bone(_spine(0.16) + fc * 0.135 + st * k, 0.036, _spine(0.22) + fc * 0.135 + st * k, 0.036, 9, 0.01, 23.0)
	var neck := _spine(sh_y + 0.03)
	var hd := (ut + UP * 0.8 + f * head.x + s * head.y).normalized()
	if half: hd = (ut * 0.75 + UP * 0.8 + s * head.y).normalized()
	var nl := (float(look.get("neck", 1.0)) - 1.0) * 0.1
	if fine:
		var slim := 0.04 if look.get("woman", false) else 0.05
		_bone(neck - ut * 0.02, slim * 1.12, neck + hd * (0.1 + nl), slim, 1, 0.03, 41.0)
	else: _bone(neck, 0.052 if thin < 1.2 else 0.075, neck + hd * (0.09 + nl), 0.047 if thin < 1.2 else 0.065, 1, 0.02)
	if zombie:
		_bone(neck + fc * 0.06 - ut * 0.035, 0.05, neck + fc * 0.09 - ut * 0.09, 0.03, 1, 0.02)

	# 머리
	var hc := neck + hd * (0.1 + 0.085 * skull + nl) + f * 0.012
	var hf := (f - hd * f.dot(hd)).normalized()
	var jaw: float = float(look.get("gape", 0.0)) * 0.034
	if zombie and not half:
		# 고개를 꺾은 채 앞으로 내밀어요
		hc += f * 0.035
	if fine:
		_head(look, hc, hd, hf, s, skull)
	else: _bone(hc - hd * (0.05 * skull + jaw) + hf * (0.018 + jaw * 0.35), (0.066 - jaw * 0.3) * skull, hc + hd * 0.035 * skull, 0.086 * skull, 1, 0.03, 9.0, 0.0, hf)
	if fine:
		pass
	elif not look.get("bald", false):
		_bone(hc + hd * 0.052 * skull - hf * 0.022, 0.092 * skull, hc + hd * 0.045 * skull - hf * 0.03, 0.09 * skull, 4, 0.03, 0.0)
		_bone(hc - hd * 0.02 - hf * 0.05, 0.072 * skull, hc + hd * 0.05 * skull - hf * 0.04, 0.086 * skull, 4, 0.03, 0.0)
	else:
		_bone(hc + hd * 0.05 * skull - hf * 0.03, 0.088 * skull, hc + hd * 0.04 * skull - hf * 0.035, 0.088 * skull, 1, 0.03, 10.0)
	var worn := _prims.size()
	if look.get("hood", false):
		_bone(hc - hd * 0.05, 0.115 * skull, hc + hd * 0.05, 0.118 * skull, 0, 0.05, 2.0)
		_bone(hc - hd * 0.12, 0.1, neck - ut * 0.03, 0.12, 0, 0.06, 2.0)
		_bone(hc + hf * 0.062 - s * 0.036 + hd * 0.01, 0.066, hc + hf * 0.062 + s * 0.036 + hd * 0.01, 0.066, 6, 0.008)
		_bone(hc + hf * 0.115 - hd * 0.075, 0.026, hc + hf * 0.15 - hd * 0.085, 0.03, 8, 0.004)
	_grow(worn, hc, skull / 1.05)
	if look.get("sac", 0.0) > 0.0:
		_bone(neck + fc * 0.1 + hd * 0.03 - st * 0.08, 0.115, neck + fc * 0.105 + hd * 0.03 + st * 0.085, 0.128, 1, 0.05, 21.0)
		_bone(neck + fc * 0.16 - ut * 0.06, 0.1, neck + fc * 0.15 - ut * 0.07 + st * 0.03, 0.095, 1, 0.05, 21.0)
		_bone(hc - hd * 0.06 + hf * 0.03 - s * 0.055, 0.05, hc - hd * 0.06 + hf * 0.03 + s * 0.055, 0.052, 1, 0.04, 21.0)
	if look.get("plates", false):
		for k: float in [-1.0, 1.0]:
			_bone(_spine(0.49) + st * k * 0.2 * wide, 0.112, _spine(0.42) + st * k * 0.26 * wide, 0.096, 10, 0.02)
		_bone(_spine(0.36) + fc * 0.115 - st * 0.09, 0.075, _spine(0.36) + fc * 0.115 + st * 0.09, 0.075, 10, 0.03)
		_bone(hc + hf * 0.055 - hd * 0.05 - s * 0.03, 0.062, hc + hf * 0.055 - hd * 0.05 + s * 0.03, 0.062, 10, 0.02)
		_bone(hc + hf * 0.098 + hd * 0.03 - s * 0.045, 0.02, hc + hf * 0.098 + hd * 0.03 + s * 0.045, 0.02, 6, 0.004)
	worn = _prims.size()
	if look.get("helmet", false):
		_bone(hc + hd * 0.062 - hf * 0.012 - s * 0.006, 0.106, hc + hd * 0.062 - hf * 0.012 + s * 0.006, 0.106, 10, 0.02)
		_bone(hc + hd * 0.03 - hf * 0.03 - s * 0.03, 0.092, hc + hd * 0.03 - hf * 0.03 + s * 0.03, 0.092, 10, 0.03)
	if look.get("long", false):
		# 긴 머리
		_bone(hc - hf * 0.055, 0.08, hc - hd * 0.2 - hf * 0.07, 0.062, 4, 0.05, 0.0)
	if look.get("beard", false):
		_bone(hc - hd * 0.07 + hf * 0.05 - s * 0.03, 0.036, hc - hd * 0.07 + hf * 0.05 + s * 0.03, 0.036, 4, 0.03, 0.0)
		_bone(hc - hd * 0.09 + hf * 0.065, 0.034, hc - hd * 0.16 + hf * 0.07, 0.016, 4, 0.03, 0.0)
	_grow(worn, hc, skull / (1.0 if zombie else 1.07))
	if look.get("hat", false) is String:
		_hat(look["hat"], hc, hd, hf, s, skull / 1.07)
	elif look.get("hat", false):
		worn = _prims.size()
		_bone(hc + hd * 0.062 - hf * 0.012 - s * 0.01, 0.104, hc + hd * 0.062 - hf * 0.012 + s * 0.01, 0.104, 10, 0.02, 43.0)
		_bone(hc + hd * 0.052 + hf * 0.1 - s * 0.045, 0.016, hc + hd * 0.052 + hf * 0.1 + s * 0.045, 0.016, 10, 0.05, 43.0)
		_bone(hc + hd * 0.046 + hf * 0.13 - s * 0.03, 0.012, hc + hd * 0.046 + hf * 0.13 + s * 0.03, 0.012, 10, 0.05, 43.0)
		_grow(worn, hc, skull / 1.07)

	# 두 손으로 드는 총: 총의 자리를 먼저 정하고 손을 거기에 맞춰요
	var gun_at := Vector3.ZERO
	var gun_dir := Vector3.ZERO
	if long:
		if kind == "aiml":
			gun_at = _spine(sh_y - 0.02) + s * 0.1 + f * 0.2
			gun_dir = f
		else:
			gun_at = _spine(0.2) + s * 0.13 + f * 0.14
			gun_dir = (f * 0.55 - s * 0.62 - UP * 0.42).normalized() if kind != "run" else (f * 0.35 - s * 0.6 + UP * 0.55).normalized()

	# 팔
	side = -1.0
	var grip := Vector3.ZERO
	var grip_dir := Vector3.ZERO
	var fore: Array[Vector3] = []             # 왼 팔꿈치와 손목 (방패를 차는 데)
	for arm: Array in [al, ar]:
		var sh := _spine((sh_y - (0.042 if fine else 0.03))) + st * side * (0.185 * wide if not fine else (0.134 if look.get("woman", false) else 0.148))
		var ak := thin * (float(look.get("big", 1.0)) if side > 0.0 else lerpf(1.0, float(look.get("big", 1.0)), 0.25))
		var gone: bool = look.get("noarm", false) and side < 0.0
		var a1: float = arm[0]
		var a2: float = arm[0] + arm[2]
		var d1: Vector3 = (-ut * cos(a1) + fc * sin(a1) + st * side * arm[1]).normalized()
		var d2: Vector3 = (-ut * cos(a2) + fc * sin(a2) + st * side * (arm[1] * 0.3 - (arm[3] if arm.size() > 3 else 0.0))).normalized()
		var el := sh + d1 * 0.28 * reach
		var wr := el + d2 * 0.235 * reach
		if (zombie or kind == "kneel" or TUMBLE.has(kind) and fell == 0.0) and not kind in ["down", "back", "curl"]:
			# 손이 땅을 뚫지 않게
			wr.y = maxf(wr.y, 0.1 if not half else 0.05)
			el.y = maxf(el.y, 0.07)
			d2 = (wr - el).normalized()
		if gone:
			# 어깨 아래에서 뜯겨 나간 팔
			var stub := sh + d1 * 0.13
			_bone(sh, 0.062 * thin, sh + d1 * 0.09, 0.056 * thin, 0, 0.04, 10.0)
			_bone(sh + d1 * 0.08, 0.05, stub, 0.036, 9, 0.02, 20.0)
			_bone(stub, 0.016, stub + d1 * 0.06, 0.012, 8, 0.01, 22.0)
			side = 1.0
			continue
		if long:
			wr = gun_at + gun_dir * (0.3 if side < 0.0 else -0.02) - UP * 0.02
			el = _knee(sh, wr, 0.28, 0.26, (-UP + s * side * 0.7).normalized())
			d2 = (wr - el).normalized()
			wr -= d2 * 0.04
		if not ride.is_empty():
			var bar: Array = ride["hands"]
			wr = f * float(bar[0]) + s * side * float(bar[1]) + UP * float(bar[2])
			el = _knee(sh, wr, 0.28, 0.26, (-UP * 0.8 + s * side * 0.8).normalized())
			d2 = (wr - el).normalized()
			wr -= d2 * 0.05
		if fine:
			_arm(look, sh, el, wr, d2, f, s * side)
			if side < 0.0:
				fore = [el, wr]
			grip = wr + d2 * 0.06
			grip_dir = d2
			side = 1.0
			continue
		_bone(sh, 0.062 * ak, el, 0.05 * ak, bare_top, 0.04, side + 11.0)
		if zombie and (side < 0.0 and not look.get("sleeved", false) or bare_top == 1):
			_bone(el, 0.05 * ak, el + d2 * 0.05, 0.05 * ak, bare_top, 0.03, 12.0)
			_bone(el, 0.038 * maxf(ak, 0.9), wr, 0.03 * maxf(ak, 0.9), 1, 0.02, 13.0)
		else:
			_bone(el, 0.05 * ak, wr, 0.042 * ak, 0, 0.03, side + 14.0)
		var fist := maxf(1.0, lerpf(1.0, ak, 0.7))
		_bone(wr + d2 * 0.03, 0.036 * fist, wr + d2 * 0.085 * fist, 0.029 * fist, 1 if not look.get("sleeved", false) else 3, 0.02, 7.0)
		if claw > 0.0:
			# 벌린 손가락과 길게 자란 손톱
			var palm := wr + d2 * 0.085 * fist
			var over := st * side
			for k: float in [-1.0, 0.0, 1.0]:
				var tip := (d2 + over * k * 0.55 - UP * 0.25).normalized()
				_bone(palm + over * k * 0.018 * fist, 0.013 * fist, palm + over * k * 0.018 * fist + tip * (0.03 + claw) * fist, 0.006 * fist, 1, 0.005, 7.0)
		if side < 0.0:
			fore = [el, wr]
		grip = wr + d2 * 0.06
		grip_dir = d2
		side = 1.0

	if look.get("cradle", false) and kind != "down":
		var lap := _spine(0.3) + fc * 0.21
		_bone(lap + st * 0.13 - UP * 0.02, 0.075, lap - st * 0.08 + UP * 0.02, 0.09, 5, 0.06, 1.0)
		_bone(lap - st * 0.15 + UP * 0.05, 0.062, lap - st * 0.16 + UP * 0.055, 0.062, 1, 0.02, 8.0)

	var weapon: String = look.get("weapon", "")
	if weapon != "" and not long:
		var out := (fc * 0.8 + ut * 0.55 + st * 0.18).normalized()
		if kind == "swing":
			out = (grip_dir + fc * 0.35).normalized()
		elif kind == "run":
			out = (fc * 0.7 + ut * 0.9).normalized()
		elif kind == "aim" and weapon != "pistol":
			out = (ut * 0.85 + fc * 0.5 + st * 0.15).normalized()      # 방패 옆으로 치켜든 무기
		elif kind == "aim" or kind == "lunge":
			out = fc
		var edge := (fc - out * fc.dot(out) - ut * 0.4).normalized()
		edge = (edge - out * edge.dot(out)).normalized()
		if MELEE.has(weapon) or SPEARS.has(weapon):
			if SPEARS.has(weapon):
				if kind == "lunge":
					grip -= out * 0.14          # 자루를 조금 앞쪽에서 잡고 내질러요
				_bone(grip - out * 0.42, 0.016, grip + out * 0.66, 0.016, 7, 0.005)
				for k in 3:                   # 묶은 자리
					_bone(grip + out * (0.6 + 0.025 * k) - edge * 0.006, 0.02, grip + out * (0.605 + 0.025 * k) + edge * 0.006, 0.02, 9 if weapon != "spearw" else 7, 0.002)
			for g: Array in MELEE.get(weapon, SPEARS.get(weapon, [])):
				_bone(grip + out * float(g[0]) + edge * float(g[1]), g[2], grip + out * float(g[3]) + edge * float(g[4]), g[5], g[6], 0.006)
		elif ":" in weapon:
			_wrap(weapon.get_slice(":", 0), WRAPS[weapon.get_slice(":", 1)], grip, out, edge)
		match weapon:
			"riot":
				_riot(fore, kind, fc, st, ut)
			"club":
				_bone(grip - out * 0.1, 0.019, grip + out * 0.3, 0.024, 7, 0.01)
				_bone(grip + out * 0.3, 0.024, grip + out * 0.62, 0.038, 7, 0.02)
			"pipe":
				_bone(grip - out * 0.12, 0.02, grip + out * 0.62, 0.02, 8, 0.01)
				_bone(grip + out * 0.58, 0.03, grip + out * 0.66, 0.03, 8, 0.01)
			"hatchet":
				var blade := (fc - out * fc.dot(out) - ut * 0.4).normalized()
				_bone(grip - out * 0.08, 0.02, grip + out * 0.36, 0.02, 7, 0.01)
				_bone(grip + out * 0.32 - blade * 0.03, 0.028, grip + out * 0.33 + blade * 0.1, 0.045, 8, 0.01)
			"knife":
				_bone(grip - out * 0.03, 0.02, grip + out * 0.05, 0.02, 7, 0.01)
				_bone(grip + out * 0.07, 0.023, grip + out * 0.25, 0.01, 8, 0.01)
			"pistol":
				var aim_dir := fc if kind == "aim" else (fc * 0.8 - ut * 0.7).normalized()
				_bone(grip + ut * 0.035, 0.022, grip + aim_dir * 0.19 + ut * 0.035, 0.019, 8, 0.01)
	if weapon != "" and TUMBLE.has(kind):
		gun_at = grip
		gun_dir = (fc * 0.75 + st * 0.55 - ut * 0.2).normalized()
	if weapon != "" and (long or TUMBLE.has(kind)) and GUNS.has(weapon):
		var gu := (UP - gun_dir * UP.dot(gun_dir)).normalized()
		for g: Array in GUNS[weapon]:
			_bone(gun_at + gun_dir * float(g[0]) + gu * float(g[1]), g[2], gun_at + gun_dir * float(g[3]) + gu * float(g[4]), g[5], g[6], 0.01)
	elif weapon in BOWS:
		_bow(weapon, kind == "aiml", gun_at, gun_dir)
	elif weapon in ["rifle", "shotgun"]:
		var wood := weapon == "rifle"
		_bone(gun_at + gun_dir * 0.12, 0.024, gun_at + gun_dir * (0.72 if wood else 0.6), 0.016 if wood else 0.022, 8, 0.01)
		_bone(gun_at - gun_dir * 0.26 - UP * 0.035, 0.04, gun_at + gun_dir * 0.1, 0.028, 7, 0.01)
		_bone(gun_at + gun_dir * 0.18 - UP * 0.015, 0.028, gun_at + gun_dir * 0.38 - UP * 0.012, 0.026, 7, 0.01)
		if wood:
			_bone(gun_at + gun_dir * 0.03 + UP * 0.05, 0.018, gun_at + gun_dir * 0.2 + UP * 0.05, 0.018, 8, 0.01)
	if look.get("pack", false):
		var c := _spine(0.3) - fc * 0.185
		_bone(c - ut * 0.13 - st * 0.07, 0.1, c - ut * 0.13 + st * 0.07, 0.1, 5, 0.09, 1.0, 0.8, fc)
		_bone(c + ut * 0.1 - st * 0.06, 0.095, c + ut * 0.1 + st * 0.06, 0.095, 5, 0.09, 1.0, 0.8, fc)
		_bone(c - ut * 0.1 - fc * 0.08 - st * 0.045, 0.045, c - ut * 0.1 - fc * 0.08 + st * 0.045, 0.045, 5, 0.03, 2.0)
		for k: float in [-1.0, 1.0]:
			_bone(_spine(0.5) + st * k * 0.105 + fc * 0.03, 0.028, _spine(0.3) + st * k * 0.12 + fc * 0.095, 0.02, 5, 0.01, 3.0)

	if fell != 0.0:
		_tip(f, fell)
	if TUMBLE.has(kind) or kind == "kneel":
		for one: Array in _prims:      # 바닥을 뚫지 않게
			one[0].y = maxf(one[0].y, one[1] * 0.8)
			one[2].y = maxf(one[2].y, one[3] * 0.8)
	if kind == "down" and half:
		return
	if kind == "back" or kind == "curl":
		_drop(f, s, kind == "back")
	if kind == "down":
		_chest_front = Vector3.ZERO      # 엎드려 있어서 가슴이 안 보여요
		_lay(f, s)


## 야구모자 말고 다른 모자들. helm 안전모와 철모, wide 밀짚모자, knit 비니와 털모자, peak 정모, tall 조리모
func _hat(shape: String, hc: Vector3, hd: Vector3, hf: Vector3, s: Vector3, size: float) -> void:
	var from := _prims.size()
	match shape:
		"helm":
			_bone(hc + hd * 0.058 - hf * 0.012 - s * 0.012, 0.113, hc + hd * 0.058 - hf * 0.012 + s * 0.012, 0.113, 10, 0.02, 43.0)
			_bone(hc + hd * 0.02 - hf * 0.05 - s * 0.05, 0.07, hc + hd * 0.02 - hf * 0.05 + s * 0.05, 0.07, 10, 0.03, 43.0)
			_bone(hc + hd * 0.045 + hf * 0.1 - s * 0.05, 0.014, hc + hd * 0.045 + hf * 0.1 + s * 0.05, 0.014, 10, 0.03, 43.0)
		"wide":
			_bone(hc + hd * 0.066 - hf * 0.01 - s * 0.006, 0.1, hc + hd * 0.1 - hf * 0.01 + s * 0.006, 0.086, 10, 0.02)
			for ring: Array in [[0.122, 12, 0.034, 0.056], [0.158, 16, 0.026, 0.049]]:      # 챙
				for i: int in ring[1]:
					var a: float = i * TAU / ring[1]
					var b: float = (i + 1) * TAU / ring[1]
					_bone(hc + hd * ring[3] + (hf * cos(a) + s * sin(a)) * ring[0], ring[2], hc + hd * ring[3] + (hf * cos(b) + s * sin(b)) * ring[0], ring[2], 10, 0.008)
		"knit":
			_bone(hc + hd * 0.056 - hf * 0.014 - s * 0.006, 0.105, hc + hd * 0.072 - hf * 0.018 + s * 0.006, 0.101, 10, 0.03)
			_bone(hc + hd * 0.02 - hf * 0.045 - s * 0.045, 0.068, hc + hd * 0.02 - hf * 0.045 + s * 0.045, 0.068, 10, 0.03)
		"peak":
			_bone(hc + hd * 0.05 - hf * 0.012 - s * 0.008, 0.101, hc + hd * 0.05 - hf * 0.012 + s * 0.008, 0.101, 10, 0.02, 43.0)
			_bone(hc + hd * 0.118 - hf * 0.03 - s * 0.05, 0.062, hc + hd * 0.126 + hf * 0.03 + s * 0.05, 0.062, 10, 0.04, 43.0)
			_bone(hc + hd * 0.118 - hf * 0.03 + s * 0.05, 0.062, hc + hd * 0.126 + hf * 0.03 - s * 0.05, 0.062, 10, 0.04, 43.0)
			_bone(hc + hd * 0.04 + hf * 0.098 - s * 0.042, 0.013, hc + hd * 0.04 + hf * 0.098 + s * 0.042, 0.013, 10, 0.03, 43.0)
			_bone(hc + hd * 0.03 + hf * 0.12 - s * 0.022, 0.01, hc + hd * 0.03 + hf * 0.12 + s * 0.022, 0.01, 10, 0.03, 43.0)
		"tall":
			_bone(hc + hd * 0.055 - hf * 0.012, 0.1, hc + hd * 0.13 - hf * 0.014, 0.088, 10, 0.02)
			_bone(hc + hd * 0.17 - hf * 0.02 - s * 0.03, 0.085, hc + hd * 0.17 - hf * 0.02 + s * 0.03, 0.085, 10, 0.05)
	_grow(from, hc, size)


## from부터의 뼈들을 한 점을 둘레로 키워요
func _grow(from: int, at: Vector3, size: float) -> void:
	for p: Array in _prims.slice(from):
		p[0] = at + (p[0] - at) * size
		p[1] *= size
		p[2] = at + (p[2] - at) * size
		p[3] *= size
		p[5] *= size


## 산 사람의 몸. 무늬 번호 30 윗옷의 몸통, 31 소매, 32 허벅지, 33 정강이, 35 신발, 36 밑창, 40 얼굴, 41 목과 귀, 42 손, 43 모자, 44 머리카락
## 겹쳐 그릴 것(only)을 구울 때는 제 색(9)인 밑창이 남지 않게 신발 재질로 바꿔요
func _leg(look: Dictionary, f: Vector3, hip: Vector3, knee: Vector3, ankle: Vector3, pitch: float, side: float) -> void:
	var w: bool = look.get("woman", false)
	var k: float = look.get("thin", 1.0)
	_bone(hip, 0.083 * k, knee, (0.048 if w else 0.053) * k, 2, 0.03, 32.0, 0.0, f)
	_bone(knee, (0.048 if w else 0.053) * k, ankle + UP * 0.015, (0.038 if w else 0.044) * k, 2, 0.025, 33.0, 0.0, f)
	var calf := knee.lerp(ankle, 0.3) - f * 0.012
	_bone(calf, 0.043 * k, knee.lerp(ankle, 0.6) - f * 0.004, 0.036 * k, 2, 0.04, 33.0, 0.0, f)
	var toe := (f * cos(pitch) + UP * sin(pitch)).normalized()
	var up := (UP - toe * UP.dot(toe)).normalized()
	var heel := ankle - up * 0.028 - toe * 0.035
	_bone(ankle + up * 0.012, 0.043, ankle - up * 0.028, 0.043, 3, 0.03, 35.0, 0.0, f)
	_bone(heel, 0.037, ankle - up * 0.038 + toe * 0.115, 0.03, 3, 0.04, 35.0, 0.0, f)
	var own := 3 if look.get("only", false) else 9
	_bone(heel - up * 0.02 - toe * 0.004, 0.0375, ankle - up * 0.056 + toe * 0.124, 0.031, own, 0.02, 36.0)


func _torso(look: Dictionary, pel: Vector3, ut: Vector3, st: Vector3, fc: Vector3, sh_y: float) -> void:
	var w: bool = look.get("woman", false)
	var k: float = look.get("thin", 1.0)
	# [높이, 옆, 굵기, 납작함, 앞으로]
	var rows: Array = [[0.035, 0.064, 0.097, 0.92, 0.0], [0.13, 0.042, 0.094, 0.9, 0.004], [0.26, 0.058, 0.099, 0.86, 0.006], [0.375, 0.074, 0.101, 0.84, 0.008]]
	if w:
		rows = [[0.03, 0.07, 0.096, 0.94, 0.0], [0.135, 0.032, 0.08, 0.92, 0.004], [0.26, 0.04, 0.088, 0.9, 0.006], [0.37, 0.054, 0.09, 0.88, 0.012]]
	for r: Array in rows:
		var c := _spine(float(r[0])) + fc * float(r[4])
		_bone(c - st * float(r[1]), float(r[2]) * k, c + st * float(r[1]), float(r[2]) * k, 0, 0.09, 30.0, r[3], fc)
	if w:
		_bone(_spine(0.345) + fc * 0.045 - st * 0.042, 0.066, _spine(0.345) + fc * 0.045 + st * 0.042, 0.066, 0, 0.08, 30.0)
	# 목에서 어깨 끝으로 비스듬히 내려오는 어깨선
	var out := 0.11 if w else 0.126
	for side: float in [-1.0, 1.0]:
		_bone(_spine(sh_y + 0.012) + st * side * 0.035, 0.05 * k, _spine(sh_y - 0.034) + st * side * out, 0.046 * k, 0, 0.06, 30.0, 0.0, fc)
	# 세운 깃
	var neck := _spine(sh_y + 0.03)
	_bone(neck - fc * 0.05 - st * 0.035, 0.023, neck - fc * 0.05 + st * 0.035, 0.023, 0, 0.03, 34.0)
	for side: float in [-1.0, 1.0]:
		_bone(neck - fc * 0.045 + st * side * 0.04, 0.022, neck + fc * 0.03 + st * side * 0.057 - ut * 0.012, 0.015, 0, 0.03, 34.0)
		_bone(neck + fc * 0.03 + st * side * 0.057 - ut * 0.012, 0.015, neck + fc * 0.085 + st * side * 0.05 - ut * 0.075, 0.009, 0, 0.03, 34.0)


## 등뼈의 한 점: 엉덩이에서 h만큼 위. 굽은 등(_hunch)은 위로 갈수록 앞으로 나와요
func _spine(h: float) -> Vector3:
	return _hip + _up * (h - _hunch * h * h * 0.35) + _fore * (_hunch * h * h)


func d1_up(sh: Vector3, el: Vector3) -> Vector3:
	return (sh - el).normalized() * 0.4 + UP * 0.6


func _arm(look: Dictionary, sh: Vector3, el: Vector3, wr: Vector3, d2: Vector3, f: Vector3, out: Vector3) -> void:
	var k: float = look.get("thin", 1.0) * (0.8 if look.get("woman", false) else 0.88)
	_bone(sh - d1_up(sh, el) * 0.002, 0.047 * k, sh.lerp(el, 0.35), 0.046 * k, 0, 0.05, 31.0, 0.0, f)
	_bone(sh.lerp(el, 0.35), 0.046 * k, el, 0.039 * k, 0, 0.03, 31.0, 0.0, f)
	_bone(el, 0.0395 * k, wr, 0.034 * k, 0, 0.02, 31.5, 0.0, f)
	# 손: 손바닥, 살짝 굽은 손가락, 엄지
	var in_way := (f * 0.6 - out).normalized()
	_bone(wr + d2 * 0.012, 0.024, wr + d2 * 0.055, 0.027, 1, 0.02, 42.0)
	_bone(wr + d2 * 0.06, 0.024, wr + d2 * 0.1 + in_way * 0.016, 0.015, 1, 0.02, 42.0)
	_bone(wr + d2 * 0.03 + f * 0.018, 0.013, wr + d2 * 0.07 + f * 0.034 + in_way * 0.01, 0.0095, 1, 0.008, 42.0)


## 머리: 턱이 갸름하고, 코와 귀가 있어요. 눈썹, 눈, 입은 body.gdshader가 그려요
func _head(look: Dictionary, hc: Vector3, hd: Vector3, hf: Vector3, s: Vector3, k: float) -> void:
	var w: bool = look.get("woman", false)
	var side := hd.cross(hf).normalized()
	_bone(hc - hd * 0.048 * k + hf * 0.02 * k, (0.049 if w else 0.055) * k, hc + hd * 0.036 * k, 0.079 * k, 1, 0.03, 40.0, 0.0, hf)
	_bone(hc + hd * 0.045 * k - hf * 0.026 * k, 0.078 * k, hc + hd * 0.03 * k - hf * 0.03 * k, 0.076 * k, 1, 0.04, 41.0)
	_bone(hc + hd * 0.012 * k + hf * 0.076 * k, 0.007 * k, hc - hd * 0.004 * k + hf * 0.086 * k, 0.0095 * k, 1, 0.026, 41.0)
	if not w:
		for x: float in [-1.0, 1.0]:
			_bone(hc + hd * 0.022 * k + side * x * 0.079 * k - hf * 0.008, 0.013 * k, hc - hd * 0.012 * k + side * x * 0.074 * k - hf * 0.004, 0.01 * k, 1, 0.008, 41.0)
	if look.has("mop"):
		_mop(look["mop"], hc, hd, hf, side, k)


## 머리 모양들
func _mop(id: String, hc: Vector3, hd: Vector3, hf: Vector3, x: Vector3, k: float) -> void:
	var at := func(side: float, up: float, front: float) -> Vector3: return hc + (x * side + hd * up + hf * front) * k
	var lock := func(a: Vector3, ra: float, b: Vector3, rb: float, mix := 0.03) -> void: _bone(a, ra * k, b, rb * k, 4, mix, 44.0, 0.0, hf)
	if id == "buzz":                # 바짝 민 머리는 얇은 밑머리뿐이에요
		lock.call(at.call(0.0, 0.056, -0.014), 0.0825, at.call(0.0, 0.046, -0.032), 0.082, 0.03)
		lock.call(at.call(0.0, 0.0, -0.05), 0.06, at.call(0.0, 0.045, -0.042), 0.075, 0.03)
		return
	# 머리통을 덮는 밑머리: 이마는 드러나요
	lock.call(at.call(0.0, 0.058, -0.022), 0.085, at.call(0.0, 0.05, -0.034), 0.085, 0.03)
	lock.call(at.call(0.0, 0.0, -0.05), 0.066, at.call(0.0, 0.045, -0.042), 0.08, 0.03)
	match id:
		"crop":
			# 옆은 짧고 위는 앞으로 살짝 세운 머리
			for i in 5:
				var u := (i - 2) * 0.026
				lock.call(at.call(u, 0.112, -0.03), 0.03, at.call(u * 1.15 + 0.006, 0.118 - absf(u) * 0.3, 0.052), 0.019, 0.02)
		"comma":
			# 쉼표 머리: 한쪽 가르마에서 이마를 비껴 흘러내려 끝이 안으로 말려요
			for i in 6:
				var u := i / 5.0
				var tip: Vector3 = at.call(0.03 + u * 0.052, 0.062 - u * 0.012, 0.082 - u * 0.034)
				lock.call(at.call(-0.04, 0.122 + u * 0.008, 0.045 - u * 0.07), 0.027, at.call(0.0 + u * 0.045, 0.13 - u * 0.02, 0.06 - u * 0.06), 0.026, 0.018)
				lock.call(at.call(0.0 + u * 0.045, 0.13 - u * 0.02, 0.06 - u * 0.06), 0.026, tip, 0.018, 0.018)
				lock.call(tip, 0.017, at.call(0.012 + u * 0.05, 0.046 - u * 0.012, 0.084 - u * 0.03), 0.006, 0.01)
			for i in 4:
				lock.call(at.call(-0.045, 0.12, 0.04 - i * 0.035), 0.026, at.call(-0.085, 0.055, 0.03 - i * 0.03), 0.014, 0.02)
		"part":
			# 가운데에서 갈라 양옆으로 넘긴 머리
			for u: float in [-1.0, 1.0]:
				for i in 5:
					var v := i / 4.0
					var bend: Vector3 = at.call(u * 0.059, 0.112 - v * 0.01, 0.058 - v * 0.075)
					lock.call(at.call(u * 0.008, 0.128, 0.05 - v * 0.08), 0.024, bend, 0.026, 0.016)
					lock.call(bend, 0.026, at.call(u * 0.093, 0.038 - 0.01 * (i % 2), 0.045 - v * 0.07), 0.012, 0.016)
		"quiff":
			# 옆 가르마를 타서 앞머리를 부풀려 넘긴 머리
			for i in 6:
				var u := -0.055 + i * 0.022
				var high := 0.118 + 0.022 * sin((i + 0.6) / 6.0 * PI)
				lock.call(at.call(u * 0.6 - 0.01, high - 0.01, -0.045), 0.034, at.call(u + 0.012, high, 0.045), 0.026, 0.018)
				lock.call(at.call(u + 0.012, high, 0.045), 0.026, at.call(u + 0.03, high - 0.018, 0.074), 0.012, 0.015)
			for u: float in [-0.076, 0.076]:
				lock.call(at.call(u, 0.05, 0.0), 0.021, at.call(u, 0.01, 0.012), 0.012, 0.02)
		"curl":
			# 곱슬머리
			for i in 22:
				var a := i * 2.4
				var h := 1.0 - (i + 0.5) / 22.0 * 1.15
				var r := sqrt(maxf(0.0, 1.0 - h * h))
				var p := Vector3(cos(a) * r, h, sin(a) * r)
				if p.z > 0.45 and p.y < 0.55:
					continue
				lock.call(at.call(p.x * 0.083, 0.052 + p.y * 0.08, -0.022 + p.z * 0.085), 0.03, at.call(p.x * 0.092 + 0.004, 0.056 + p.y * 0.086, -0.022 + p.z * 0.094), 0.025, 0.008)
		"shag":
			# 귀를 덮는 자란 머리. 앞머리가 이마로 흘러내려요
			for i in 6:
				var u := -0.062 + i * 0.025
				lock.call(at.call(u * 0.7, 0.11, -0.02), 0.034, at.call(u, 0.096, 0.055), 0.023, 0.02)
				lock.call(at.call(u, 0.096, 0.055), 0.021, at.call(u * 1.12 + 0.01, 0.062 - 0.008 * (i % 2), 0.078), 0.008, 0.012)
			for u: float in [-1.0, 1.0]:
				lock.call(at.call(u * 0.074, 0.07, -0.005), 0.033, at.call(u * 0.084, -0.022, 0.004), 0.017, 0.03)
				lock.call(at.call(u * 0.06, 0.03, -0.06), 0.045, at.call(u * 0.056, -0.075, -0.062), 0.02, 0.03)
			lock.call(at.call(0.0, 0.0, -0.075), 0.055, at.call(0.0, -0.09, -0.07), 0.026, 0.03)
		"bob":
			# 턱까지 오는 단발. 옆으로 넘긴 앞머리
			for i in 6:
				var u := -0.06 + i * 0.024
				lock.call(at.call(-0.035, 0.13, -0.005), 0.026, at.call(u * 1.05 + 0.012, 0.106 - maxf(0.0, u + 0.03) * 0.42, 0.06), 0.015, 0.018)
			for u: float in [-1.0, 1.0]:
				lock.call(at.call(u * 0.07, 0.08, 0.012), 0.036, at.call(u * 0.092, -0.035, 0.022), 0.03, 0.03)
				lock.call(at.call(u * 0.092, -0.035, 0.022), 0.03, at.call(u * 0.07, -0.082, 0.032), 0.014, 0.02)
				lock.call(at.call(u * 0.06, 0.04, -0.055), 0.054, at.call(u * 0.058, -0.075, -0.045), 0.032, 0.04)
			lock.call(at.call(0.0, 0.02, -0.07), 0.062, at.call(0.0, -0.08, -0.06), 0.034, 0.04)
		"bang":
			# 눈썹까지 내려온 앞머리와 턱까지 오는 단발
			for i in 7:
				var u := -0.066 + i * 0.022
				lock.call(at.call(u * 0.5, 0.128, 0.0), 0.028, at.call(u * 1.05, 0.1 - absf(u) * 0.2, 0.066 - absf(u) * 0.25), 0.02, 0.018)
				lock.call(at.call(u * 1.05, 0.1 - absf(u) * 0.2, 0.066 - absf(u) * 0.25), 0.02, at.call(u * 1.12, 0.056, 0.086 - absf(u) * 0.4), 0.013, 0.014)
			for u: float in [-1.0, 1.0]:
				lock.call(at.call(u * 0.07, 0.085, 0.0), 0.04, at.call(u * 0.096, -0.02, 0.016), 0.033, 0.03)
				lock.call(at.call(u * 0.096, -0.02, 0.016), 0.033, at.call(u * 0.076, -0.088, 0.024), 0.019, 0.02)
				lock.call(at.call(u * 0.06, 0.04, -0.055), 0.056, at.call(u * 0.06, -0.08, -0.045), 0.034, 0.04)
			lock.call(at.call(0.0, 0.02, -0.07), 0.064, at.call(0.0, -0.085, -0.06), 0.036, 0.04)
		"perm", "wave":
			# 물결치며 내려오는 머리. perm은 어깨까지, wave는 가슴까지
			for i in 6:
				var u := -0.062 + i * 0.025
				lock.call(at.call(0.028, 0.13, -0.008), 0.027, at.call(u * 1.15 - 0.012, 0.106 - absf(u - 0.02) * 0.5, 0.06), 0.016, 0.018)
			var falls := 4 if id == "perm" else 6
			for u: float in [-1.0, 1.0]:
				for row in 3:
					var z: float = [0.03, -0.02, -0.07][row]
					var was: Vector3 = at.call(u * [0.074, 0.082, 0.05][row], 0.07, z)
					for i in falls:
						var out := (0.022 if i % 2 == 0 else -0.004) + i * 0.002
						var to: Vector3 = at.call(u * ([0.082, 0.088, 0.05][row] + out), 0.07 - (i + 1) * 0.05, z + (0.012 if (i + row) % 2 == 0 else -0.008) + (i * 0.006 if row == 0 else 0.0))
						var last := i == falls - 1
						lock.call(was, 0.033, to, 0.012 if last else 0.03, 0.012)
						was = to
			lock.call(at.call(0.0, 0.0, -0.08), 0.062, at.call(0.0, -0.1 if id == "perm" else -0.2, -0.085), 0.046, 0.04)
		"half":
			# 앞머리는 뒤로 넘겨 묶고 뒷머리는 늘어뜨려요
			for i in 7:
				var u := -0.06 + i * 0.02
				lock.call(at.call(u * 1.1, 0.1 - absf(u) * 0.4, 0.056), 0.017, at.call(u * 0.5, 0.128, -0.02), 0.028, 0.02)
				lock.call(at.call(u * 0.5, 0.128, -0.02), 0.028, at.call(0.0, 0.08, -0.108), 0.022, 0.02)
			lock.call(at.call(-0.02, 0.085, -0.115), 0.024, at.call(0.02, 0.085, -0.115), 0.024, 0.01)
			for u: float in [-1.0, 1.0]:
				lock.call(at.call(u * 0.07, 0.07, 0.03), 0.014, at.call(u * 0.084, -0.05, 0.046), 0.006, 0.012)
				lock.call(at.call(u * 0.07, 0.05, -0.01), 0.034, at.call(u * 0.09, -0.08, -0.004), 0.03, 0.03)
				lock.call(at.call(u * 0.09, -0.08, -0.004), 0.03, at.call(u * 0.084, -0.23, 0.02), 0.01, 0.02)
				lock.call(at.call(u * 0.05, 0.03, -0.06), 0.055, at.call(u * 0.06, -0.18, -0.08), 0.042, 0.04)
			lock.call(at.call(0.0, 0.0, -0.085), 0.058, at.call(0.0, -0.27, -0.09), 0.022, 0.04)
		"bun":
			# 정수리에 틀어 올린 머리
			for i in 7:
				var u := -0.06 + i * 0.02
				lock.call(at.call(u * 1.15, 0.096 - absf(u) * 0.45, 0.056), 0.016, at.call(u * 0.3, 0.136, -0.02), 0.022, 0.02)
			for u: float in [-1.0, 1.0]:
				lock.call(at.call(u * 0.076, 0.07, 0.014), 0.018, at.call(u * 0.08, -0.03, 0.034), 0.006, 0.012)
				lock.call(at.call(u * 0.07, 0.01, -0.03), 0.03, at.call(u * 0.03, 0.12, -0.05), 0.03, 0.03)
			for i in 7:
				var a := i * TAU / 7.0
				var b := a + 1.5
				lock.call(at.call(cos(a) * 0.027, 0.163 + 0.004 * (i % 3), -0.03 + sin(a) * 0.027), 0.021, at.call(cos(b) * 0.024, 0.172 + 0.004 * (i % 2), -0.03 + sin(b) * 0.024), 0.018, 0.008)
		"braid":
			# 한쪽 어깨 앞으로 땋아 내린 머리
			for i in 6:
				var u := -0.062 + i * 0.025
				lock.call(at.call(-0.026, 0.13, -0.006), 0.026, at.call(u * 1.15 + 0.014, 0.104 - absf(u + 0.02) * 0.5, 0.06), 0.015, 0.018)
			for u: float in [-1.0, 1.0]:
				lock.call(at.call(u * 0.072, 0.075, 0.008), 0.034, at.call(u * 0.084, -0.03, 0.006), 0.022, 0.03)
				lock.call(at.call(u * 0.06, 0.02, -0.06), 0.05, at.call(0.03 + u * 0.02, -0.085, -0.05), 0.026, 0.03)
			var was: Vector3 = at.call(0.07, -0.07, -0.02)
			for i in 7:
				var v := (i + 1) / 7.0
				var to: Vector3 = at.call(0.07 + 0.045 * sin(v * PI * 0.8), -0.07 - v * 0.27, -0.02 + v * 0.13)
				var odd := 1.0 if i % 2 == 0 else -1.0
				lock.call(was + x * 0.011 * odd * k, 0.027 - v * 0.007, to - x * 0.006 * odd * k, 0.017 - v * 0.005, 0.004)
				was = to
			lock.call(was, 0.014, was - hd * 0.05 * k, 0.005, 0.006)
		"pony":
			# 뒤로 높이 묶은 머리
			for i in 5:
				var u := -0.05 + i * 0.025
				lock.call(at.call(u * 0.5, 0.125, -0.03), 0.03, at.call(u * 1.2, 0.1 - absf(u) * 0.35, 0.058), 0.015, 0.02)
			for u: float in [-1.0, 1.0]:
				lock.call(at.call(u * 0.07, 0.07, 0.02), 0.02, at.call(u * 0.078, -0.02, 0.036), 0.007, 0.012)
			lock.call(at.call(0.0, 0.09, -0.1), 0.028, at.call(0.0, 0.1, -0.13), 0.024, 0.01)
			lock.call(at.call(0.0, 0.1, -0.13), 0.03, at.call(0.006, 0.02, -0.165), 0.037, 0.02)
			lock.call(at.call(0.006, 0.02, -0.165), 0.037, at.call(0.012, -0.12, -0.15), 0.014, 0.02)
		"long":
			# 어깨를 넘는 긴 머리. 가운데에서 살짝 비킨 가르마
			for i in 6:
				var u := -0.062 + i * 0.025
				lock.call(at.call(-0.015, 0.13, -0.01), 0.026, at.call(u * 1.2 + signf(u + 0.015) * 0.014, 0.1 - absf(u) * 0.55, 0.058), 0.014, 0.018)
			for u: float in [-1.0, 1.0]:
				lock.call(at.call(u * 0.07, 0.08, 0.01), 0.036, at.call(u * 0.094, -0.05, 0.018), 0.03, 0.03)
				lock.call(at.call(u * 0.094, -0.05, 0.018), 0.031, at.call(u * 0.088, -0.17, 0.034), 0.024, 0.025)
				lock.call(at.call(u * 0.088, -0.17, 0.034), 0.024, at.call(u * 0.078, -0.245, 0.052), 0.008, 0.02)
				lock.call(at.call(u * 0.056, 0.03, -0.06), 0.058, at.call(u * 0.062, -0.2, -0.078), 0.042, 0.04)
			lock.call(at.call(0.0, 0.0, -0.08), 0.062, at.call(0.0, -0.23, -0.092), 0.04, 0.04)
			lock.call(at.call(0.0, -0.22, -0.092), 0.04, at.call(0.0, -0.3, -0.082), 0.014, 0.03)


## 왼팔에 찬 경찰 방패: 검은 테두리에 들여다보이는 위쪽 창. 들면 앞을, 내리면 왼쪽 옆을 가려요. 재질 10 = 투명한 판
func _riot(fore: Array[Vector3], kind: String, fc: Vector3, st: Vector3, ut: Vector3) -> void:
	var face := -st * 0.9 + fc * 0.35
	var mid := fore[0].lerp(fore[1], 0.75)
	if kind in ["aim", "swing", "lunge"]:
		face = fc * 0.95 - st * 0.12
		if kind == "aim":
			mid += ut * -0.1
	face = face.normalized()
	var up := (ut - face * ut.dot(face)).normalized()
	var wide := up.cross(face).normalized()
	mid += face * 0.07
	for k in 5:
		var x := (k - 2) * 0.098
		var back := face * -0.028 * (k - 2) * (k - 2) * 0.5      # 살짝 둥글게 휘었어요
		var c := mid + wide * x + back
		_bone(c - up * 0.4, 0.05, c - up * 0.06, 0.05, 6, 0.01, 0.0, 0.35, face)
		_bone(c - up * 0.02, 0.05, c + up * 0.4, 0.05, 10, 0.01, 0.0, 0.35, face)
	for y: float in [-0.44, 0.44]:
		for k in 4:
			var a := (k - 2) * 0.098
			var b := (k - 1) * 0.098
			_bone(mid + wide * a - face * 0.014 * (k - 2) * (k - 2) + up * y, 0.02, mid + wide * b - face * 0.014 * (k - 1) * (k - 1) + up * y, 0.02, 6, 0.004)
	for x: float in [-1.0, 1.0]:
		var c := mid + wide * x * 0.235 - face * 0.056
		_bone(c - up * 0.44, 0.02, c + up * 0.44, 0.02, 6, 0.004)
	_bone(mid - wide * 0.13 - up * 0.17 + face * 0.028, 0.017, mid + wide * 0.13 - up * 0.17 + face * 0.028, 0.017, 10, 0.002)      # 흰 글씨 자리


## 자루에 덧붙인 것. 자루는 찍히지 않는 재질(0)로 세워 두어서, 뒤쪽은 가려져요
func _wrap(add: String, at: Array, grip: Vector3, out: Vector3, edge: Vector3) -> void:
	var from: float = at[0]
	var to: float = at[1]
	var r: float = at[2]
	var wide := out.cross(edge).normalized()
	_bone(grip - out * 0.1, 0.017, grip + out * from, r * 0.85, 0, 0.004)
	_bone(grip + out * from, r * 0.85, grip + out * to, r, 0, 0.004)
	match add:
		"nail":
			for i in 11:
				var a := i * 2.4
				var way := edge * cos(a) + wide * sin(a)
				var p := grip + out * lerpf(from + 0.02, to - 0.01, i / 10.0)
				_bone(p + way * r * 0.7, 0.0085, p + way * (r + 0.062) + out * 0.008, 0.005, 8, 0.001)
		"wire", "chain":
			var n := 5 if add == "wire" else 4
			var thick := 0.0065 if add == "wire" else 0.0155
			for i in n:
				for k in 5:
					var a := TAU * (k + 0.0) / 5.0
					var b := TAU * (k + 1.0) / 5.0
					var z := lerpf(from, to, (i + k / 5.0) / n)
					var z2 := lerpf(from, to, (i + (k + 1.0) / 5.0) / n)
					var ra := r + (0.012 if add == "wire" else 0.013)
					if add == "chain" and k % 2 == 1:
						continue
					_bone(grip + out * z + (edge * cos(a) + wide * sin(a)) * ra, thick, grip + out * z2 + (edge * cos(b) + wide * sin(b)) * ra, thick, 8, 0.001)
				if add == "wire":
					for k in 2:              # 가시
						var a := i * 1.9 + k * PI
						var way := edge * cos(a) + wide * sin(a)
						var p := grip + out * lerpf(from, to, (i + 0.4 * k) / n)
						_bone(p + way * r, 0.007, p + way * (r + 0.05), 0.004, 8, 0.001)
		"saw":
			# 끝에 박아 넣은 둥근 톱날
			var c := grip + out * (to - 0.05)
			for k in 9:
				var a := TAU * k / 9.0
				var way := out * cos(a) + edge * sin(a)
				var next := out * cos(a + 0.7) + edge * sin(a + 0.7)
				_bone(c, 0.012, c + way * 0.105, 0.011, 8, 0.002)
				_bone(c + way * 0.1, 0.012, c + next * 0.1, 0.012, 8, 0.002)
				_bone(c + way * 0.105, 0.011, c + way * 0.14 + next * 0.02, 0.003, 8, 0.001)
		"teeth":
			# 용접해 붙인 톱니와 두꺼운 쇠띠
			for i in 4:
				var z := lerpf(from + 0.02, to - 0.02, i / 3.0)
				_bone(grip + out * z + edge * r * 0.6, 0.022, grip + out * (z + 0.012) + edge * (r + 0.065), 0.005, 8, 0.002)
			for z: float in [from, to]:
				_bone(grip + out * z - edge * 0.006, r + 0.008, grip + out * (z + 0.022) - edge * 0.006, r + 0.008, 8, 0.002)


## 바닥에 놓인 포대기. 우는 동안에는 작은 두 팔을 허우적거려요. hush = 담요로 덮은 모습
func _infant(f: Vector3, s: Vector3, ph: float, hush: bool) -> void:
	_chest = UP * 0.1
	_chest_up = -f
	_chest_front = Vector3.ZERO
	_bone(f * 0.16 + UP * 0.06, 0.06, -f * 0.04 + UP * 0.085, 0.09, 5, 0.06, 1.0)
	_bone(f * 0.02 - s * 0.05 + UP * 0.05, 0.05, f * 0.02 + s * 0.05 + UP * 0.05, 0.05, 5, 0.05, 1.0)
	if hush:
		_bone(-f * 0.04 + UP * 0.085, 0.09, -f * 0.17 + UP * 0.08, 0.085, 5, 0.07, 1.0)
		return
	var shake := 0.02 * sin(ph)
	var hc := -f * 0.18 + UP * 0.1 + s * shake
	var hf := (UP + f * 0.35).normalized()
	_bone(hc + f * 0.02, 0.066, hc - f * 0.02, 0.078, 1, 0.03, 9.0, 0.0, hf)
	_bone(hc - f * 0.05 - UP * 0.02, 0.066, hc - f * 0.055 - UP * 0.02, 0.066, 4, 0.05)
	for side: float in [-1.0, 1.0]:
		var sh := -f * 0.07 + s * side * 0.075 + UP * 0.12
		var hand := sh + UP * (0.1 + 0.03 * sin(ph + side)) + s * side * (0.03 + 0.03 * cos(ph + side * 2.0)) - f * 0.03 * sin(ph * 2.0 + side)
		_bone(sh, 0.03, hand, 0.02, 1, 0.02, 7.0)


## 온몸을 발끝을 축으로 기울여요 (앞이 +). 다 누우면 몸의 가운데가 제자리에 와요
func _tip(f: Vector3, by: float) -> void:
	var turn := func(v: Vector3, at: bool) -> Vector3:
		var fwd := v.dot(f)
		var out := v - f * fwd - UP * v.y + f * (fwd * cos(by) + v.y * sin(by)) + UP * (v.y * cos(by) - fwd * sin(by))
		return out + (UP * 0.13 * absf(sin(by)) - f * 0.9 * sin(by) * absf(sin(by))) if at else out
	for p: Array in _prims:
		p[0] = turn.call(p[0], true)
		p[2] = turn.call(p[2], true)
		p[8] = turn.call(p[8], false).normalized()
	_chest = turn.call(_chest, true)
	_chest_up = turn.call(_chest_up, false).normalized()
	_chest_front = turn.call(_chest_front, false).normalized()


## 서 있는 몸을 바로 눕히거나 (back) 모로 눕혀요
func _drop(f: Vector3, s: Vector3, back: bool) -> void:
	var lay := func(v: Vector3, at: bool) -> Vector3:
		var h := v.y - (0.9 if at else 0.0)
		var up := v.dot(f) if back else v.dot(s)
		var sd := v.dot(s) if back else v.dot(f)
		if back and at and h < -0.1: sd *= 1.0 + absf(h) * 0.9
		return f * h * 0.98 + s * sd * (1.0 if back else -1.0) + UP * ((0.13 if back else 0.2) * float(at) + up * 0.8)
	for p: Array in _prims:
		p[0] = lay.call(p[0], true)
		p[2] = lay.call(p[2], true)
		p[8] = lay.call(p[8], false).normalized()
	_chest = lay.call(_chest, true)
	_chest_up = lay.call(_chest_up, false).normalized()
	_chest_front = lay.call(_chest_front, false).normalized()


## 서 있는 몸을 바닥에 눕혀요 (앞으로 엎어진 모습).
func _lay(f: Vector3, s: Vector3) -> void:
	for p: Array in _prims:
		for i: int in [0, 2]:
			var v: Vector3 = p[i]
			var h := v.y - 0.9
			var fwd := v.dot(f)
			var sd := v.dot(s)
			# 팔다리를 조금씩 흩어 놓아요
			if h < -0.1: sd *= 1.0 + absf(h) * 1.1
			p[i] = f * h * 0.98 + s * sd + UP * (0.12 - fwd * 0.8)
		var q: Vector3 = p[8]
		p[8] = f * q.y + s * q.dot(s) - UP * q.dot(f)
