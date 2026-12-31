class_name Arsenal
extends RefCounted
## 총과 부착물의 표. 총을 더하려면 GUNS에 한 줄만 넣으면 돼요 (gear.gd의 WEAPONS에 저절로 합쳐져요).

## 총의 갈래마다 같은 것들
##   hands 드는 손, held 손에 든 그림(tools/art/bake_people.gd), noise 소리가 퍼지는 거리, pierce 꿰뚫는 수, sway 움직이며 쏠 때 퍼지는 배율,
##   sound, pitch, db 소리, price 값(피해가 클수록 더 비싸요), rep 상인이 내놓는 평판
const KINDS := {
	"pistol": {"label": "권총", "hands": 1, "held": "pistol", "noise": 520.0, "pierce": 1, "sway": 1.25, "sound": "gunshot", "pitch": 1.0, "db": 0.0, "price": 240, "rep": 25},
	"revolver": {"label": "리볼버", "hands": 1, "held": "pistol", "noise": 600.0, "pierce": 1, "sway": 1.25, "sound": "gunshot", "pitch": 0.85, "db": 0.0, "price": 230, "rep": 25},
	"smg": {"label": "기관단총", "hands": 2, "held": "smg", "noise": 560.0, "pierce": 1, "sway": 1.3, "sound": "gunshot", "pitch": 1.15, "db": -2.0, "price": 430, "rep": 45},
	"ar": {"label": "돌격소총", "hands": 2, "held": "ar", "noise": 780.0, "pierce": 1, "sway": 1.45, "sound": "rifle", "pitch": 1.2, "db": -2.0, "price": 620, "rep": 60},
	"br": {"label": "전투소총", "hands": 2, "held": "ar", "noise": 860.0, "pierce": 2, "sway": 1.6, "sound": "rifle", "pitch": 0.95, "db": -1.0, "price": 680, "rep": 65},
	"semi": {"label": "반자동소총", "hands": 2, "held": "rifle", "noise": 840.0, "pierce": 2, "sway": 1.6, "sound": "rifle", "pitch": 0.95, "db": 0.0, "price": 470, "rep": 45},
	"bolt": {"label": "볼트액션 소총", "hands": 2, "held": "rifle", "noise": 840.0, "pierce": 2, "sway": 1.8, "sound": "rifle", "pitch": 0.9, "db": 0.0, "price": 440, "rep": 40},
	"shotgun": {"label": "산탄총", "hands": 2, "held": "pump", "noise": 720.0, "pierce": 1, "sway": 1.2, "sound": "shotgun", "pitch": 1.0, "db": 0.0, "price": 400, "rep": 45},
	"mg": {"label": "기관총", "hands": 2, "held": "mg", "noise": 900.0, "pierce": 2, "sway": 2.1, "sound": "rifle", "pitch": 1.0, "db": -1.0, "price": 1100, "rep": 80},
	"sniper": {"label": "저격총", "hands": 2, "held": "sniper", "noise": 960.0, "pierce": 3, "sway": 2.6, "sound": "rifle", "pitch": 0.72, "db": 2.0, "price": 900, "rep": 75},
	"bow": {"label": "활", "hands": 2, "held": "bow", "noise": 70.0, "pierce": 1, "sway": 1.5, "sound": "bow", "pitch": 1.0, "db": -4.0, "price": 150, "rep": 5},
	"crossbow": {"label": "석궁", "hands": 2, "held": "xbow", "noise": 110.0, "pierce": 2, "sway": 1.4, "sound": "xbow", "pitch": 1.0, "db": -3.0, "price": 260, "rep": 20},
	"launcher": {"label": "발사기", "hands": 2, "held": "tube", "noise": 700.0, "pierce": 1, "sway": 1.4, "sound": "launch", "pitch": 1.0, "db": 0.0, "price": 1500, "rep": 90},
	# 지하 연구소의 시제품 (proto.gd). 다른 데서는 안 나오고, 상인도 안 팔고, 부착물도 안 맞아요
	"lab": {"label": "시제품", "hands": 2, "held": "ar", "noise": 420.0, "pierce": 1, "sway": 1.3, "sound": "zap", "pitch": 1.0, "db": 0.0, "price": 2600, "rep": 95},
}

## 총마다: [이름, 갈래, 탄약, 피해, 다음 발까지(초), 탄창, 퍼짐(라디안), 반동(한 발에 들리는 각도), 사거리, 재장전(초), 무게(kg), 더 적을 것]
## 더 적을 것: auto 누르고 있으면 이어서 나감, pellets 한 번에 나가는 탄 수, blast 터지는 크기, fly 날아가는 빠르기, quiet 소음기가 달려 나옴,
##   lead 조준할 때 앞을 더 멀리 보여 주는 정도(달려 나온 조준경), held와 pierce와 hands는 갈래의 값 대신 쓸 것
## 생김새(그림): look = [전체 길이(cm), 총열 길이, 개머리판, 탄창, 몸 색, 손잡이 색, 덧붙임]
const GUNS := {
	# 활과 석궁. string = 시위로 쏴요: 조용하고, 쏜 화살을 도로 주울 수 있어요. pull = 당기는 데 드는 힘
	"bowself": ["깎아 만든 활", "bow", "arrow", 82.0, 0.35, 1, 0.05, 0.012, 400.0, 1.25, 0.7, {"string": true, "pull": 4.0}, [124, 0, "bow", "", "w", "b"]],
	"bowrecurve": ["리커브 활", "bow", "arrow", 112.0, 0.35, 1, 0.028, 0.012, 500.0, 1.05, 1.1, {"string": true, "pull": 5.0, "pitch": 0.92}, [130, 0, "bow", "", "b", "t"]],
	"bowcompound": ["컴파운드 활", "bow", "arrow", 158.0, 0.35, 1, 0.016, 0.012, 620.0, 1.1, 1.9, {"string": true, "pull": 4.0, "pierce": 2, "held": "cbow", "pitch": 1.2}, [98, 0, "bow", "cam", "k", "k"]],
	"xbowscrap": ["판스프링 석궁", "crossbow", "bolt", 168.0, 0.4, 1, 0.026, 0.03, 480.0, 3.4, 3.8, {"string": true, "pull": 6.0, "pitch": 0.85}, [86, 0, "xbow", "", "g", "w"]],
	"xbowhunt": ["사냥용 석궁", "crossbow", "bolt", 205.0, 0.4, 1, 0.011, 0.024, 680.0, 2.7, 3.1, {"string": true, "pull": 5.0, "lead": 0.25}, [88, 0, "xbow", "scope", "k", "k"]],
	"xbowrepeat": ["연발 석궁", "crossbow", "bolt", 92.0, 0.55, 6, 0.034, 0.03, 430.0, 5.2, 4.2, {"string": true, "pull": 2.0, "pierce": 1, "pitch": 1.2}, [80, 0, "xbow", "box", "w", "b"]],
	# 권총
	"pistol": ["K5", "pistol", "9mm", 70.0, 0.28, 12, 0.03, 0.05, 430.0, 1.4, 1.0, {}, [19, 0, "", "", "k", "k"]],
	"g17": ["G17", "pistol", "9mm", 66.0, 0.24, 17, 0.032, 0.046, 430.0, 1.3, 0.9, {}, [20, 0, "", "", "k", "k"]],
	"m9": ["M9", "pistol", "9mm", 69.0, 0.27, 15, 0.03, 0.05, 440.0, 1.4, 1.1, {}, [22, 0, "", "", "g", "k"]],
	"cz75": ["CZ 75", "pistol", "9mm", 70.0, 0.27, 16, 0.026, 0.046, 440.0, 1.4, 1.1, {}, [21, 0, "", "", "g", "w"]],
	"p226": ["P226", "pistol", "9mm", 71.0, 0.28, 15, 0.024, 0.048, 450.0, 1.4, 1.0, {}, [20, 0, "", "", "k", "k"]],
	"makarov": ["마카로프 PM", "pistol", "9mm", 58.0, 0.25, 8, 0.04, 0.056, 370.0, 1.2, 0.7, {}, [16, 0, "", "", "g", "b"]],
	"g18": ["G18 기관권총", "pistol", "9mm", 60.0, 0.055, 17, 0.05, 0.05, 380.0, 1.3, 0.9, {"auto": true}, [20, 0, "", "x", "k", "k"]],
	"m1911": ["M1911", "pistol", "45", 94.0, 0.32, 7, 0.03, 0.078, 420.0, 1.4, 1.1, {}, [22, 0, "", "", "s", "w"]],
	"usp45": ["USP45", "pistol", "45", 90.0, 0.3, 12, 0.028, 0.07, 430.0, 1.4, 1.0, {}, [20, 0, "", "", "k", "k"]],
	"fiveseven": ["파이브세븐", "pistol", "57", 60.0, 0.2, 20, 0.022, 0.03, 520.0, 1.4, 0.8, {"pierce": 2}, [21, 0, "", "", "k", "k"]],
	"deagle": ["데저트 이글", "pistol", "magnum", 170.0, 0.42, 7, 0.034, 0.17, 480.0, 1.6, 2.0, {"pierce": 2}, [27, 0, "", "", "s", "k"]],
	# 리볼버
	"m10": ["M10 리볼버", "revolver", "38", 72.0, 0.4, 6, 0.032, 0.06, 400.0, 2.4, 1.0, {}, [24, 10, "", "", "g", "w"]],
	"m36": ["M36 소형 리볼버", "revolver", "38", 66.0, 0.36, 5, 0.05, 0.075, 320.0, 2.1, 0.6, {}, [17, 5, "", "", "g", "w"]],
	"python": ["파이슨 .357", "revolver", "magnum", 145.0, 0.45, 6, 0.024, 0.135, 500.0, 2.6, 1.2, {"pierce": 2}, [29, 15, "", "", "s", "w"]],
	"m29": ["M29 .44 매그넘", "revolver", "magnum", 175.0, 0.52, 6, 0.028, 0.18, 500.0, 2.6, 1.4, {"pierce": 2}, [31, 17, "", "", "g", "w"]],
	# 기관단총
	"mp5": ["MP5", "smg", "9mm", 62.0, 0.075, 30, 0.028, 0.019, 490.0, 1.8, 2.9, {"auto": true}, [68, 14, "poly", "curve", "k", "k"]],
	"k7": ["K7 소음기관단총", "smg", "9mm", 62.0, 0.07, 30, 0.034, 0.02, 430.0, 1.9, 3.4, {"auto": true, "quiet": true}, [79, 26, "wire", "straight", "k", "k"]],
	"uzi": ["우지", "smg", "9mm", 60.0, 0.1, 32, 0.045, 0.026, 420.0, 1.7, 3.5, {"auto": true}, [60, 12, "wire", "grip", "g", "k"]],
	"mp40": ["MP40", "smg", "9mm", 62.0, 0.12, 32, 0.036, 0.021, 440.0, 1.9, 4.0, {"auto": true}, [83, 22, "wire", "straight", "g", "b"]],
	"ump45": ["UMP45", "smg", "45", 86.0, 0.1, 25, 0.032, 0.034, 480.0, 1.8, 2.5, {"auto": true}, [69, 14, "poly", "straight", "k", "k"]],
	"vector": ["벡터 .45", "smg", "45", 80.0, 0.052, 25, 0.034, 0.018, 450.0, 1.7, 2.7, {"auto": true}, [62, 12, "poly", "straight", "k", "k"]],
	"mac10": ["MAC-10", "smg", "45", 78.0, 0.055, 30, 0.075, 0.042, 350.0, 1.6, 2.8, {"auto": true}, [54, 8, "wire", "grip", "g", "g"]],
	"p90": ["P90", "smg", "57", 58.0, 0.067, 50, 0.028, 0.015, 530.0, 2.4, 3.0, {"auto": true, "pierce": 2}, [50, 8, "bull", "top", "k", "k"]],
	# 돌격소총
	"k2": ["K2", "ar", "556", 96.0, 0.08, 30, 0.014, 0.035, 700.0, 2.0, 3.3, {"auto": true}, [98, 34, "poly", "curve", "k", "k"]],
	"k1": ["K1A 기관단총", "ar", "556", 88.0, 0.068, 30, 0.022, 0.045, 560.0, 1.9, 2.9, {"auto": true}, [84, 22, "wire", "curve", "k", "k"]],
	"m4": ["M4A1", "ar", "556", 94.0, 0.072, 30, 0.015, 0.032, 660.0, 1.9, 3.0, {"auto": true}, [84, 24, "poly", "curve", "k", "k"]],
	"m16": ["M16A2", "ar", "556", 99.0, 0.078, 30, 0.011, 0.034, 740.0, 2.0, 3.4, {"auto": true}, [101, 34, "poly", "curve", "k", "k"]],
	"hk416": ["HK416", "ar", "556", 96.0, 0.071, 30, 0.012, 0.03, 670.0, 1.9, 3.5, {"auto": true}, [88, 24, "poly", "curve", "t", "t"]],
	"g36": ["G36", "ar", "556", 96.0, 0.08, 30, 0.012, 0.03, 700.0, 2.0, 3.6, {"auto": true, "lead": 0.12}, [100, 30, "skel", "curve", "k", "k", "carry"]],
	"scarl": ["SCAR-L", "ar", "556", 98.0, 0.098, 30, 0.012, 0.028, 690.0, 2.0, 3.5, {"auto": true}, [89, 22, "poly", "curve", "t", "t"]],
	"galil": ["갈릴 ARM", "ar", "556", 98.0, 0.09, 35, 0.016, 0.036, 690.0, 2.2, 4.0, {"auto": true, "held": "ak"}, [98, 32, "wire", "curve", "k", "w"]],
	"famas": ["파마스 F1", "ar", "556", 95.0, 0.062, 25, 0.017, 0.038, 660.0, 2.3, 3.6, {"auto": true}, [76, 16, "bull", "straight", "k", "k", "carry"]],
	"aug": ["AUG A1", "ar", "556", 97.0, 0.085, 30, 0.011, 0.031, 720.0, 2.3, 3.6, {"auto": true, "lead": 0.12}, [79, 26, "bull", "curve", "o", "o", "carry"]],
	"l85": ["L85A2", "ar", "556", 97.0, 0.09, 30, 0.01, 0.029, 730.0, 2.4, 4.2, {"auto": true, "lead": 0.15}, [78, 22, "bull", "curve", "k", "o"]],
	"tar21": ["타보르 TAR-21", "ar", "556", 94.0, 0.072, 30, 0.015, 0.032, 650.0, 2.1, 3.3, {"auto": true}, [72, 14, "bull", "curve", "k", "k"]],
	"ak47": ["AK-47", "ar", "762", 120.0, 0.1, 30, 0.022, 0.056, 630.0, 2.1, 4.0, {"auto": true, "held": "ak", "pierce": 2}, [88, 30, "wood", "curve", "g", "w"]],
	"akm": ["AKM", "ar", "762", 118.0, 0.1, 30, 0.021, 0.051, 630.0, 2.1, 3.3, {"auto": true, "held": "ak", "pierce": 2}, [88, 28, "wood", "curve", "k", "w"]],
	# 전투소총
	"fal": ["FAL", "br", "rifle", 148.0, 0.16, 20, 0.011, 0.085, 830.0, 2.3, 4.3, {}, [109, 38, "wood", "straight", "g", "w"]],
	"g3": ["G3A3", "br", "rifle", 146.0, 0.11, 20, 0.014, 0.08, 820.0, 2.4, 4.4, {"auto": true}, [102, 34, "poly", "straight", "k", "o"]],
	"m14": ["M14", "br", "rifle", 147.0, 0.085, 20, 0.013, 0.095, 850.0, 2.3, 4.5, {"auto": true, "held": "rifle"}, [112, 42, "wood", "straight", "g", "w"]],
	"scarh": ["SCAR-H", "br", "rifle", 146.0, 0.1, 20, 0.012, 0.066, 800.0, 2.1, 3.8, {"auto": true}, [96, 26, "poly", "straight", "t", "t"]],
	# 반자동, 볼트액션
	"garand": ["M1 개런드", "semi", "rifle", 152.0, 0.3, 8, 0.011, 0.09, 870.0, 1.9, 4.3, {}, [110, 34, "wood", "", "g", "w"]],
	"sks": ["SKS", "semi", "762", 121.0, 0.22, 10, 0.016, 0.06, 700.0, 2.2, 3.9, {}, [102, 30, "wood", "box", "g", "w"]],
	"rifle": ["R700 사냥총", "bolt", "rifle", 150.0, 1.1, 5, 0.01, 0.11, 900.0, 2.4, 3.8, {}, [108, 46, "wood", "", "g", "w"]],
	"kar98": ["Kar98k", "bolt", "rifle", 162.0, 1.15, 5, 0.009, 0.12, 980.0, 2.6, 3.9, {}, [111, 30, "wood", "", "g", "w"]],
	"mosin": ["모신나강", "bolt", "rifle", 166.0, 1.25, 5, 0.01, 0.13, 980.0, 2.8, 4.0, {}, [123, 30, "wood", "box", "g", "w"]],
	"leeenfield": ["리엔필드 No.4", "bolt", "rifle", 156.0, 0.85, 10, 0.011, 0.11, 930.0, 3.0, 4.1, {}, [113, 24, "wood", "box", "g", "w"]],
	# 산탄총
	"shotgun": ["더블배럴 산탄총", "shotgun", "shell", 42.0, 0.45, 2, 0.2, 0.2, 260.0, 2.2, 3.2, {"pellets": 7, "held": "shotgun"}, [112, 66, "wood", "", "g", "w", "double"]],
	"sawedoff": ["총신 자른 산탄총", "shotgun", "shell", 40.0, 0.4, 2, 0.36, 0.3, 170.0, 2.0, 1.9, {"pellets": 8, "hands": 1, "held": "pistol"}, [48, 26, "", "", "g", "w", "double"]],
	"m870": ["M870 펌프액션", "shotgun", "shell", 40.0, 0.85, 7, 0.19, 0.17, 280.0, 3.6, 3.4, {"pellets": 7}, [100, 46, "poly", "tube", "k", "k"]],
	"m1014": ["M1014", "shotgun", "shell", 40.0, 0.28, 7, 0.2, 0.14, 280.0, 3.6, 3.8, {"pellets": 7}, [101, 46, "poly", "tube", "k", "k"]],
	"spas12": ["SPAS-12", "shotgun", "shell", 41.0, 0.34, 8, 0.19, 0.16, 285.0, 4.0, 4.4, {"pellets": 7}, [104, 46, "wire", "tube", "k", "k"]],
	"saiga12": ["사이가-12", "shotgun", "shell", 38.0, 0.24, 8, 0.21, 0.13, 260.0, 2.4, 3.6, {"pellets": 7, "held": "ak"}, [114, 42, "poly", "box", "k", "k"]],
	"aa12": ["AA-12", "shotgun", "shell", 36.0, 0.2, 20, 0.24, 0.08, 250.0, 2.9, 5.2, {"pellets": 7, "auto": true}, [97, 30, "poly", "drum", "k", "k"]],
	# 기관총
	"k3": ["K3", "mg", "556", 96.0, 0.075, 100, 0.028, 0.025, 770.0, 4.2, 6.9, {"auto": true}, [103, 34, "poly", "belt", "k", "k", "bipod"]],
	"m249": ["M249", "mg", "556", 97.0, 0.07, 200, 0.03, 0.026, 780.0, 5.5, 7.5, {"auto": true}, [104, 34, "poly", "belt", "k", "k", "bipod"]],
	"rpk": ["RPK", "mg", "762", 119.0, 0.1, 75, 0.024, 0.038, 760.0, 3.0, 4.8, {"auto": true, "held": "ak"}, [104, 42, "wood", "drum", "g", "w", "bipod"]],
	"m60": ["M60", "mg", "rifle", 146.0, 0.11, 100, 0.028, 0.045, 850.0, 5.0, 10.5, {"auto": true}, [110, 38, "poly", "belt", "k", "k", "bipod"]],
	"pkm": ["PKM", "mg", "rifle", 147.0, 0.09, 100, 0.028, 0.045, 850.0, 4.8, 7.5, {"auto": true}, [119, 46, "wood", "belt", "g", "w", "bipod"]],
	"mg3": ["MG3", "mg", "rifle", 143.0, 0.05, 120, 0.036, 0.04, 860.0, 5.2, 10.5, {"auto": true}, [122, 40, "poly", "belt", "k", "b", "bipod"]],
	# 저격총
	"m24": ["M24", "sniper", "rifle", 215.0, 1.5, 5, 0.003, 0.12, 1250.0, 2.9, 5.4, {"lead": 0.5}, [109, 46, "poly", "", "o", "o", "scope"]],
	"k14": ["K14", "sniper", "rifle", 220.0, 1.4, 10, 0.0028, 0.12, 1280.0, 2.7, 5.5, {"lead": 0.5}, [115, 46, "skel", "box", "k", "t", "scope"]],
	"svd": ["드라구노프 SVD", "sniper", "rifle", 190.0, 0.4, 10, 0.006, 0.1, 1150.0, 2.4, 4.3, {"lead": 0.45, "sway": 2.2}, [122, 48, "skel", "box", "g", "w", "scope"]],
	"l96": ["L96A1", "sniper", "rifle", 222.0, 1.4, 10, 0.0025, 0.115, 1320.0, 2.8, 6.2, {"lead": 0.55}, [116, 48, "skel", "box", "g", "o", "scope"]],
	"awm": ["AWM", "sniper", "338", 310.0, 1.6, 5, 0.002, 0.16, 1450.0, 3.0, 6.9, {"lead": 0.65, "pierce": 4}, [123, 50, "skel", "box", "g", "o", "scope"]],
	"m82": ["M82A1 대물저격총", "sniper", "50", 560.0, 0.8, 10, 0.004, 0.34, 1500.0, 3.6, 13.5, {"lead": 0.65, "pierce": 7, "sound": "cannon", "pitch": 1.5, "noise": 1400.0}, [145, 60, "poly", "box", "k", "k", "scope"]],
	# 발사기: 피해는 터진 한가운데의 세기예요
	"rpg7": ["RPG-7", "launcher", "rocket", 700.0, 1.0, 1, 0.022, 0.3, 1000.0, 3.6, 7.9, {"blast": 150.0, "fly": 1100.0, "held": "rpg"}, [95, 0, "rpg", "", "g", "w"]],
	"bazooka": ["M20 바주카포", "launcher", "rocket", 600.0, 1.0, 1, 0.026, 0.28, 800.0, 4.0, 6.5, {"blast": 135.0, "fly": 900.0}, [152, 0, "tube", "", "o", "k"]],
	"carlgustaf": ["칼 구스타프 M3", "launcher", "rocket", 760.0, 1.0, 1, 0.014, 0.34, 1150.0, 3.9, 8.5, {"blast": 155.0, "fly": 1300.0, "lead": 0.3}, [107, 0, "tube", "", "o", "k", "scope"]],
	"pzf3": ["판처파우스트 3", "launcher", "rocket", 840.0, 1.0, 1, 0.018, 0.3, 900.0, 4.6, 12.9, {"blast": 170.0, "fly": 1000.0, "held": "rpg"}, [120, 0, "rpg", "", "o", "k"]],
	"m72": ["M72 LAW", "launcher", "rocket", 480.0, 0.8, 1, 0.028, 0.24, 700.0, 3.0, 2.5, {"blast": 115.0, "fly": 950.0}, [88, 0, "tube", "", "o", "k"]],
	"m79": ["M79 유탄발사기", "launcher", "40mm", 330.0, 0.5, 1, 0.024, 0.2, 780.0, 1.8, 2.7, {"blast": 90.0, "fly": 620.0, "held": "gl", "pitch": 1.4}, [73, 30, "wood", "", "g", "w", "fat"]],
	"m32": ["M32 연발 유탄발사기", "launcher", "40mm", 320.0, 0.45, 6, 0.03, 0.18, 760.0, 6.0, 5.3, {"blast": 88.0, "fly": 620.0, "held": "gl", "pitch": 1.4}, [78, 26, "poly", "wheel", "k", "k", "fat"]],
	# 지하 연구소의 시제품. proto = 나가는 모양 (proto.gd)
	"arcrifle": ["VK-7 방전 소총", "lab", "cell", 105.0, 0.36, 24, 0.012, 0.022, 540.0, 2.3, 5.2, {"auto": true, "proto": "arc", "held": "mg"}, [92, 34, "poly", "box", "v", "k", "arc"]],
	"needler": ["N-2 신경침 사출기", "lab", "dart", 36.0, 0.34, 12, 0.007, 0.012, 640.0, 1.9, 2.6, {"proto": "needle", "held": "rifle", "noise": 55.0, "sound": "needle", "lead": 0.3}, [84, 30, "skel", "straight", "v", "g", "needle"]],
	"cryogun": ["C-9 냉각 분사기", "lab", "cryo", 13.0, 0.09, 80, 0.03, 0.004, 235.0, 2.8, 7.4, {"auto": true, "proto": "frost", "held": "gl", "noise": 240.0, "sound": "frost", "db": -4.0}, [80, 26, "poly", "drum", "v", "k", "frost"]],
	"coilgun": ["KR-1 코일 저격포", "lab", "cell", 1400.0, 1.9, 4, 0.001, 0.28, 1700.0, 3.4, 13.8, {"proto": "coil", "held": "sniper", "noise": 1250.0, "sound": "coil", "db": 2.0, "lead": 0.7, "pierce": 30}, [150, 74, "skel", "box", "g", "k", "coil"]],
	"seekrifle": ["S-4 추적 소총", "lab", "caseless", 82.0, 0.15, 40, 0.02, 0.013, 720.0, 2.1, 3.7, {"auto": true, "proto": "seek", "noise": 150.0, "sound": "seeker"}, [74, 18, "bull", "straight", "v", "k", "seek"]],
	"dawnrifle": ["여명 소총", "lab", "caseless", 128.0, 0.075, 50, 0.013, 0.014, 840.0, 2.0, 3.9, {"auto": true, "pierce": 3, "noise": 700.0, "sound": "rifle", "pitch": 1.35, "db": -2.0}, [86, 26, "poly", "top", "v", "k", "dawn"]],
}

const AMMO := {
	"9mm": {"name": "9mm 탄", "weight": 0.02, "lot": 6, "price": 36}, "38": {"name": ".38구경 탄", "weight": 0.02, "lot": 6, "price": 30},
	"45": {"name": ".45구경 탄", "weight": 0.02, "lot": 6, "price": 42}, "magnum": {"name": "매그넘 탄", "weight": 0.02, "lot": 6, "price": 56},
	"57": {"name": "5.7mm 탄", "weight": 0.01, "lot": 10, "price": 60}, "shell": {"name": "산탄", "weight": 0.02, "lot": 4, "price": 34},
	"556": {"name": "5.56mm 탄", "weight": 0.012, "lot": 15, "price": 80}, "762": {"name": "7.62×39mm 탄", "weight": 0.017, "lot": 12, "price": 76},
	"rifle": {"name": "7.62×51mm 탄", "weight": 0.02, "lot": 5, "price": 45}, "338": {"name": ".338구경 탄", "weight": 0.045, "lot": 5, "price": 95},
	"50": {"name": "12.7mm 탄", "weight": 0.12, "lot": 5, "price": 140}, "40mm": {"name": "40mm 유탄", "weight": 0.23, "lot": 2, "price": 130},
	"arrow": {"name": "화살", "weight": 0.05, "lot": 6, "price": 28}, "bolt": {"name": "석궁 화살", "weight": 0.05, "lot": 6, "price": 34},
	# 독을 묻힌 화살. of = 원래의 화살. 주워 다시 써도 독이 남아요 (venom.gd). 상인은 안 팔아요
	"arrow_v": {"name": "독화살", "weight": 0.05, "of": "arrow"}, "bolt_v": {"name": "석궁 독화살", "weight": 0.05, "of": "bolt"},
	"rocket": {"name": "로켓탄", "weight": 2.2, "lot": 1, "price": 160},
	# 시제품 총의 탄 (상인은 안 팔아요)
	"cell": {"name": "축전지", "weight": 0.06, "lot": 6, "price": 90, "lab": true}, "dart": {"name": "신경침", "weight": 0.02, "lot": 6, "price": 80, "lab": true},
	"cryo": {"name": "냉각제", "weight": 0.015, "lot": 20, "price": 60, "lab": true}, "caseless": {"name": "무탄피 탄", "weight": 0.008, "lot": 20, "price": 90, "lab": true},
}

const SLOTS := {"sight": "조준경", "muzzle": "총구", "grip": "손잡이", "mag": "탄창", "light": "옆면", "stock": "개머리판"}

## 부착물. slot = 다는 자리, kinds = 달 수 있는 총의 갈래, mul = 곱하는 값, 나머지는 총에 그대로 더하는 것
##   aimed 조준했을 때 퍼짐, hip 조준 안 했을 때 퍼짐, still 멈춰서 조준할 때의 반동
const MODS := {
	"reddot": {"name": "도트사이트", "slot": "sight", "kinds": ["pistol", "smg", "ar", "br", "semi", "shotgun", "mg", "crossbow"], "weight": 0.2, "price": 120, "mul": {"aimed": 0.7, "aim_t": 0.6}, "note": "빨리, 정확하게 겨눈다"},
	"scope4": {"name": "4배율 조준경", "slot": "sight", "kinds": ["ar", "br", "semi", "bolt", "mg", "sniper", "crossbow"], "weight": 0.5, "price": 240, "mul": {"aimed": 0.5, "range": 1.15, "aim_t": 1.3}, "lead": 0.4, "note": "멀리 내다보고 겨눈다"},
	"scope8": {"name": "8배율 조준경", "slot": "sight", "kinds": ["br", "semi", "bolt", "sniper"], "weight": 0.7, "price": 380, "mul": {"aimed": 0.35, "range": 1.3, "aim_t": 1.8}, "lead": 0.75, "note": "아주 멀리 보인다. 겨누는 데 오래 걸린다"},
	"suppressor": {"name": "소음기", "slot": "muzzle", "kinds": ["pistol", "smg", "ar", "br", "bolt", "sniper"], "weight": 0.5, "price": 320, "mul": {"noise": 0.35, "damage": 0.95, "recoil": 0.92}, "quiet": true, "note": "총소리가 훨씬 작아진다"},
	"compensator": {"name": "보정기", "slot": "muzzle", "kinds": ["pistol", "revolver", "smg", "ar", "br", "semi", "bolt", "mg", "sniper"], "weight": 0.2, "price": 140, "mul": {"recoil": 0.7, "noise": 1.08}, "note": "반동이 줄어든다"},
	"choke": {"name": "초크", "slot": "muzzle", "kinds": ["shotgun"], "weight": 0.1, "price": 90, "mul": {"spread": 0.6, "range": 1.2}, "note": "산탄이 덜 퍼진다"},
	"vgrip": {"name": "수직 손잡이", "slot": "grip", "kinds": ["smg", "ar", "br", "shotgun"], "weight": 0.2, "price": 100, "mul": {"recoil": 0.78, "hip": 0.85}, "note": "반동을 잡기 쉽다"},
	"bipod": {"name": "양각대", "slot": "grip", "kinds": ["ar", "br", "semi", "bolt", "mg", "sniper"], "weight": 0.6, "price": 130, "mul": {"still": 0.35}, "note": "멈춰서 겨누면 거의 안 흔들린다"},
	"extmag": {"name": "대용량 탄창", "slot": "mag", "kinds": ["pistol", "smg", "ar", "br"], "weight": 0.3, "price": 130, "mul": {"mag": 1.5, "reload": 1.1}, "note": "탄이 더 들어간다"},
	"drum": {"name": "드럼 탄창", "slot": "mag", "kinds": ["smg", "ar"], "weight": 1.1, "price": 260, "mul": {"mag": 2.5, "reload": 1.6, "recoil": 0.94}, "note": "탄이 아주 많이 들어가지만 무겁다"},
	"fastmag": {"name": "탄창 손잡이", "slot": "mag", "kinds": ["pistol", "smg", "ar", "br", "sniper"], "weight": 0.1, "price": 80, "mul": {"reload": 0.72}, "note": "탄창을 빨리 갈아 끼운다"},
	"laser": {"name": "레이저 조준기", "slot": "light", "kinds": ["pistol", "revolver", "smg", "ar", "br", "shotgun", "mg"], "weight": 0.15, "price": 150, "mul": {"hip": 0.5}, "laser": true, "note": "조준하지 않고 쏴도 덜 빗나간다"},
	"gunlight": {"name": "총기 조명", "slot": "light", "kinds": ["pistol", "smg", "ar", "br", "shotgun", "mg"], "weight": 0.15, "price": 90, "mul": {"aim_t": 0.9}, "lamp": true, "note": "겨누는 곳이 더 멀리까지 밝다"},
	"tacstock": {"name": "전술 개머리판", "slot": "stock", "kinds": ["smg", "ar", "br", "shotgun", "semi", "bolt", "sniper"], "weight": 0.5, "price": 160, "mul": {"recoil": 0.84, "sway": 0.85}, "note": "어깨에 단단히 붙는다"},
}

## 어디서 어떤 총이 나오는지 (숫자가 클수록 자주)
const WHERE := {
	"home": {"bowrecurve": 2, "bowcompound": 1, "xbowhunt": 1, "m10": 4, "m36": 4, "m1911": 3, "g17": 4, "python": 1, "makarov": 1, "rifle": 4, "shotgun": 5, "m870": 3, "sawedoff": 1, "garand": 1, "kar98": 1, "mosin": 1, "leeenfield": 1, "sks": 1},
	"police": {"pistol": 5, "g17": 4, "m9": 3, "p226": 3, "usp45": 2, "cz75": 1, "fiveseven": 1, "m10": 5, "m870": 5, "m1014": 2, "spas12": 1, "mp5": 4, "ump45": 2, "p90": 1, "m4": 2, "hk416": 1, "k14": 1, "m24": 1, "aug": 1},
	"army": {"pistol": 2, "m9": 2, "k2": 7, "k1": 4, "m16": 4, "m4": 4, "ak47": 2, "akm": 2, "g36": 2, "famas": 1, "aug": 1, "l85": 1, "tar21": 1, "galil": 1, "scarl": 1, "hk416": 1, "fal": 1, "g3": 1,
		"m14": 2, "scarh": 1, "k7": 2, "vector": 1, "k3": 3, "m249": 2, "m60": 2, "pkm": 1, "rpk": 1, "mg3": 1, "m24": 2, "k14": 2, "svd": 1, "l96": 1, "awm": 1, "m82": 1,
		"rpg7": 1, "bazooka": 1, "carlgustaf": 1, "pzf3": 2, "m72": 2, "m79": 2, "m32": 1, "aa12": 1},
	"crate": {"bowrecurve": 2, "bowcompound": 2, "xbowhunt": 2, "xbowrepeat": 1, "mac10": 3, "uzi": 3, "mp40": 1, "makarov": 3, "cz75": 2, "deagle": 2, "g18": 1, "m29": 2, "python": 2, "ak47": 3, "sks": 2, "sawedoff": 3, "shotgun": 2, "m870": 2, "saiga12": 1, "rifle": 2, "pistol": 3, "m1911": 2,
		"rpg7": 1, "m79": 1},
}


## 표의 한 줄 한 줄을 gear.gd의 무기와 같은 모양으로 바꿔요
static func build() -> Dictionary:
	var out := {}
	for id: String in GUNS:
		var g: Array = GUNS[id]
		var k: Dictionary = KINDS[g[1]]
		var w := {
			"name": g[0], "kind": g[1], "gun": true, "durability": 0, "ammo": g[2], "damage": g[3], "cooldown": g[4], "mag": g[5], "spread": g[6],
			"recoil": g[7], "range": g[8], "reload": g[9], "weight": g[10], "pellets": 1, "auto": false, "blast": 0.0, "fly": 0.0, "quiet": false, "lead": 0.0,
			"string": false, "pull": 0.0, "proto": "", "aimed": 1.0, "hip": 1.0, "still": 1.0, "aim_t": 1.0, "laser": false, "lamp": false,
		}
		for key: String in ["hands", "held", "noise", "pierce", "sway", "sound", "pitch", "db"]:
			w[key] = k[key]
		w.merge(g[11], true)
		if w["quiet"]:
			w["noise"] *= 0.35
		out[id] = w
	return out


static func fits(gun: String, mod: String) -> bool:
	return GUNS.has(gun) and GUNS[gun][1] in MODS[mod]["kinds"] and not (MODS[mod].has("quiet") and GUNS[gun][11].has("quiet"))


## 부착물을 단 총의 수치. mods = 자리 → 부착물
static func tuned(w: Dictionary, mods: Dictionary) -> Dictionary:
	if mods.is_empty():
		return w
	var out := w.duplicate()
	for slot: String in mods:
		var m: Dictionary = MODS[mods[slot]]
		for key: String in m["mul"]:
			out[key] = roundi(out[key] * m["mul"][key]) if key == "mag" else out[key] * m["mul"][key]
		out["weight"] += m["weight"]
		out["lead"] = maxf(out["lead"], m.get("lead", 0.0))
		for flag: String in ["quiet", "laser", "lamp"]:
			out[flag] = out[flag] or m.get(flag, false)
	return out


static func price(gun: String) -> int:
	var g: Array = GUNS[gun]
	return roundi((KINDS[g[1]]["price"] + clampf(g[3] * (3.0 if g[11].has("pellets") else 1.0) - 100.0, -40.0, 400.0)) / 10.0) * 10


## 이만한 총을 팔려면 상인이 나를 얼마나 믿어야 하는지
static func rep(gun: String) -> int:
	return KINDS[GUNS[gun][1]]["rep"]


## 무게에 따라 총 하나를 골라요
static func pick(rng: RandomNumberGenerator, where: String) -> String:
	var all: Dictionary = WHERE[where]
	var total := 0
	for id: String in all:
		total += all[id]
	var r := rng.randi_range(0, total - 1)
	for id: String in all:
		r -= all[id]
		if r < 0:
			return id
	return all.keys()[0]


## 물건 묶음에 총 하나와 그 총의 탄을 조금 넣어요. 가끔 맞는 부착물도 같이 있어요
static func put(items: Dictionary, rng: RandomNumberGenerator, where: String) -> void:
	var gun := pick(rng, where)
	var g: Array = GUNS[gun]
	items["w:" + gun] = 1
	var most: int = {"rocket": 2, "40mm": 4, "arrow": 10, "bolt": 10}.get(g[2], clampi(g[5], 5, 40))
	if rng.randf() < 0.8:
		var ammo: String = "ammo:" + g[2]
		items[ammo] = items.get(ammo, 0) + rng.randi_range(maxi(1, most / 3), most)
	if rng.randf() < 0.22:
		var able := MODS.keys().filter(func(m: String) -> bool: return fits(gun, m))
		if not able.is_empty():
			items["mod:" + able[rng.randi_range(0, able.size() - 1)]] = 1


## 가구나 상자를 뒤졌을 때 총과 부착물을 더해요. rng는 읽기만 해요: 난수를 더 뽑으면 그 뒤에 놓이는 가구가 달라져서 옛 저장과 안 맞아요.
static func add_loot(items: Dictionary, rng: RandomNumberGenerator, kind: String) -> Dictionary:
	var own := RandomNumberGenerator.new()
	own.seed = hash([rng.state, kind])
	var spot: Array = {
		# [장소, 총이 더 나올 비율, 부착물이 나올 비율, 여기서 나오는 탄약]
		"guns": ["police", 0.14, 0.2, ["38", "45", "556", "57"]], "arms": ["army", 0.22, 0.25, ["556", "556", "762", "338", "50", "40mm", "rocket"]],
		"crate0": ["crate", 0.0, 0.0, []], "crate1": ["crate", 0.015, 0.02, ["45", "magnum"]], "crate2": ["crate", 0.06, 0.1, ["762", "45", "magnum", "556"]],
		"clothes": ["home", 0.012, 0.0, ["38", "45"]], "desk": ["home", 0.012, 0.0, ["38", "45"]], "locker": ["home", 0.01, 0.0, ["38"]],
	}.get(kind, [])
	if spot.is_empty():
		return items
	# 예전부터 나오던 권총, 산탄총, 소총 자리에는 그곳에 어울리는 여러 총 가운데 하나가 나와요
	var had := false
	for old: String in ["w:pistol", "w:shotgun", "w:rifle"]:
		if items.has(old):
			items.erase(old)
			had = true
	if had or own.randf() < spot[1]:
		put(items, own, spot[0])
	if own.randf() < spot[2]:
		items["mod:" + MODS.keys()[own.randi_range(0, MODS.size() - 1)]] = 1
	if not spot[3].is_empty() and own.randf() < spot[1] * 2.0 + 0.02:
		var ammo: String = spot[3][own.randi_range(0, spot[3].size() - 1)]
		var lot: int = AMMO[ammo]["lot"]
		items["ammo:" + ammo] = items.get("ammo:" + ammo, 0) + own.randi_range(maxi(1, lot / 2), lot * 2)
	return items


# ---------------------------------------------------------------- 옆에서 본 그림 (소지품 창)

const PAINT := {"k": "565b64", "g": "747c85", "s": "b0b7bd", "w": "7c5538", "b": "5f4030", "o": "707650", "t": "9c8b6a", "v": "c3ccc9"}


## 총을 옆에서 본 모습. 총구가 오른쪽이고 r 안에 꼭 맞게 그려요. mods = 단 것들
static func draw(ci: CanvasItem, gun: String, r: Rect2, mods: Dictionary = {}) -> void:
	var g: Array = GUNS[gun]
	var look: Array = g[12]
	var long: float = look[0]
	var kind: String = g[1]
	var small := kind in ["pistol", "revolver"] or gun == "sawedoff"
	var k := minf(r.size.x / (long + 6.0), r.size.y / (18.0 if small else 30.0))
	var o := Vector2(r.position.x + (r.size.x - long * k) * 0.5, r.position.y + r.size.y * (0.3 if small else 0.42))
	var body := Color(String(PAINT[look[4]]))
	var hand := Color(String(PAINT[look[5]]))
	var steel := Color("6d747b")
	var part := func(pts: Array, c: Color) -> void:
		var p := PackedVector2Array()
		for q: Array in pts:
			p.append(o + Vector2(q[0], q[1]) * k)
		ci.draw_colored_polygon(p, c)
		p.append(p[0])
		ci.draw_polyline(p, c.darkened(0.5), maxf(0.6, k * 0.35), true)
	var bar := func(x0: float, y0: float, x1: float, y1: float, c: Color) -> void:
		part.call([[x0, y0], [x1, y0], [x1, y1], [x0, y1]], c)
	if look[2] in ["bow", "xbow"]:
		_bow(ci, o, k, long, look, body, hand, mods)
		return
	var extra: String = look[6] if look.size() > 6 else ""
	var tip := long
	var top := -2.5
	var under := 2.0
	if gun == "sawedoff":
		part.call([[0, 6], [3, 8], [18, 2.4], [18, -2], [13, -2]], hand)
		bar.call(17, -2.6, 24, 2.6, steel)
		bar.call(24, -2.4, long, 1.6, body)
		ci.draw_line(o + Vector2(24, -0.4) * k, o + Vector2(long, -0.4) * k, body.darkened(0.5), 1.0)
	elif kind == "pistol":
		part.call([[1.5, 1], [7.5, 1], [6, 12.5], [0, 12.5]], hand)
		if look[3] == "x" or mods.get("mag", "") in ["extmag", "drum"]:
			bar.call(0.4, 12.5, 5.6, 18, steel)
		ci.draw_arc(o + Vector2(9.6, 2.2) * k, 2.6 * k, 0.0, PI, 8, body.darkened(0.2), maxf(0.8, k * 0.8), true)
		bar.call(1, -0.4, long - 1.5, 2, body.darkened(0.15))
		part.call([[0, -3.2], [long, -3.2], [long, 0], [1, 0]], body.lightened(0.08))
		bar.call(long * 0.45, -2.8, long * 0.62, -1.4, body.darkened(0.35))
		top = -3.2
	elif kind == "revolver":
		part.call([[1, 0], [6, 0], [5, 6], [3, 12], [-2, 11.5], [0, 5]], hand)
		ci.draw_arc(o + Vector2(8.6, 3) * k, 2.5 * k, 0.0, PI, 8, body, maxf(0.8, k * 0.8), true)
		part.call([[2, -3], [13, -3], [13, 3], [5, 3]], body)
		bar.call(6.5, -2.2, 12, 3.2, body.lightened(0.18))
		bar.call(13, -2.8, long, 0, body)
		bar.call(13, 0.2, long * 0.8, 1.4, body.darkened(0.2))
	elif look[2] in ["tube", "rpg"]:
		if look[2] == "tube":
			bar.call(0, -4.5, long, 3.5, body)
			bar.call(-1, -5.2, 3, 4.2, hand)
			bar.call(long - 3, -5.2, long, 4.2, hand)
		else:
			part.call([[0, -5], [8, -2.4], [8, 1.6], [0, 4]], body)
			bar.call(8, -2.4, long * 0.7, 1.6, body)
			bar.call(long * 0.28, -3.4, long * 0.55, 2.6, hand)
			part.call([[long * 0.7, -1.6], [long * 0.78, -5.4], [long * 0.86, -5.4], [long, -0.4], [long * 0.86, 4.6], [long * 0.78, 4.6], [long * 0.7, 0.8]], Color(String(PAINT["o"])))
		part.call([[long * 0.42, 2.5], [long * 0.47, 2.5], [long * 0.45, 12], [long * 0.41, 12]], hand)
		part.call([[long * 0.56, 2.5], [long * 0.6, 2.5], [long * 0.59, 9], [long * 0.55, 9]], hand)
		bar.call(long * 0.5, -8.5, long * 0.62, -5, steel)
		tip = long
	else:
		var bull: bool = look[2] == "bull"
		var barrel: float = look[1]
		var stock := 0.0 if bull else long * 0.27
		var box := (long - barrel - stock) * (1.0 if bull else 0.52)      # 노리쇠가 든 몸통
		var fore := long - barrel
		var fat := 3.0 if extra == "fat" else 1.3
		# 총열
		bar.call(fore - 1, -0.9 - fat * 0.5, long, -0.9 + fat * 0.6, steel if extra != "fat" else body.lightened(0.1))
		if extra == "double":
			bar.call(fore - 1, -2.6, long, 0.8, steel)
			ci.draw_line(o + Vector2(fore, -0.9) * k, o + Vector2(long, -0.9) * k, steel.darkened(0.5), 1.0)
		if look[3] == "tube":
			bar.call(fore - 1, 0.6, long - 6, 2.4, steel.darkened(0.15))
		# 총열 덮개와 몸통
		bar.call(stock + box - 0.5, -2.6, fore, 2.0, hand)
		part.call([[stock, -3], [stock + box, -3], [stock + box, 2.6], [stock, 2.6]], body)
		# 개머리판
		if mods.get("stock", "") != "" and not bull:
			part.call([[2, -2.4], [stock, -2], [stock, 1], [8, 2.6], [6, 8], [0, 8], [0, -2.4]], Color("4a4f58"))
		else:
			match look[2]:
				"wood": part.call([[0, 0], [stock * 0.7, -2], [stock, -2.4], [stock, 2.4], [stock * 0.75, 3], [0, 9]], hand)
				"poly": part.call([[0, -2.6], [stock, -2.4], [stock, 1.4], [6, 3], [4, 8], [0, 8]], hand)
				"skel":
					part.call([[0, -2.6], [stock, -2.4], [stock, 0], [4, 0], [4, 8], [0, 8]], hand)
					part.call([[4, 6], [stock, 1], [stock, 3], [4, 8]], hand)
				"wire":
					for line: Array in [[1, -2, stock, -1.6], [1, 6, stock, 1.4], [1, -2, 1, 6.6]]:
						ci.draw_line(o + Vector2(line[0], line[1]) * k, o + Vector2(line[2], line[3]) * k, steel, maxf(1.0, k * 1.3), true)
		if bull:
			part.call([[0, -3.4], [box * 0.5, -3.4], [box * 0.5, 4.5], [0, 7]], hand)
		# 권총 손잡이와 방아쇠울
		var gx := box * 0.55 if bull else stock + 2.0
		if look[2] != "wood" or look[3] in ["curve", "drum", "belt"]:
			part.call([[gx, 2.4], [gx + 5, 2.4], [gx + 3, 11], [gx - 1.6, 11]], hand)
		ci.draw_arc(o + Vector2(gx + 7.4, 2.8) * k, 2.4 * k, 0.0, PI, 8, body, maxf(0.8, k * 0.7), true)
		# 탄창
		var mx := box * 0.26 if bull else (gx if look[3] == "grip" else stock + box * 0.72)
		var shape: String = "drum" if mods.get("mag", "") == "drum" else look[3]
		var more := 5.0 if mods.get("mag", "") == "extmag" else 0.0
		match shape:
			"curve": part.call([[mx - 3, 2.4], [mx + 3, 2.4], [mx + 4.4, 8], [mx + 7.4 + more * 0.4, 14 + more], [mx + 1.8 + more * 0.4, 15.6 + more], [mx - 1.8, 9]], body.darkened(0.15))
			"straight", "grip": part.call([[mx - 2.4, 2.4], [mx + 2.6, 2.4], [mx + 3.4, 15 + more], [mx - 1.4, 15.4 + more]], body.darkened(0.15))
			"box": bar.call(mx - 4, 2.4, mx + 4, 8.6, body.darkened(0.15))
			"top": bar.call(box * 0.2, -5.4, box * 1.05, -3.2, Color("8a8f86"))
			"belt": bar.call(mx - 6, 2.4, mx + 7, 13, Color(String(PAINT["o"])))
			"drum", "wheel":
				ci.draw_circle(o + Vector2(mx, 8.4 if shape == "drum" else 0.0) * k, (7.0 if shape == "drum" else 5.6) * k, body.darkened(0.35))
				ci.draw_circle(o + Vector2(mx, 8.4 if shape == "drum" else 0.0) * k, (5.8 if shape == "drum" else 4.6) * k, body)
		if extra == "carry":
			part.call([[stock + 2, -3], [stock + 4, -6.4], [stock + box + 4, -6.4], [stock + box + 7, -3], [stock + box + 4, -3], [stock + box + 2, -5], [stock + 6, -5], [stock + 5, -3]], body)
			top = -6.4
		if extra == "bipod" or mods.get("grip", "") == "bipod":
			for s: float in [-5.0, 3.0]:
				ci.draw_line(o + Vector2(fore + 3, 0.6) * k, o + Vector2(fore + 3 + s, 14) * k, steel, maxf(1.0, k * 1.1), true)
		if mods.get("grip", "") == "vgrip":
			bar.call(fore - 8, 2, fore - 4.6, 9.4, Color("4a4f58"))
		if extra == "scope" and not mods.has("sight"):
			_scope(ci, o, k, stock + box * 0.5, top, 26.0)
		under = 2.0
		tip = long
	# 시제품: 코일, 냉각통, 발광 창
	if kind == "lab":
		var from := long - float(look[1])
		var glow := Color({"arc": "6fc3ff", "needle": "b48cff", "frost": "bff0ff", "coil": "6fc3ff", "seek": "ff8a4a", "dawn": "ffd070"}[extra])
		match extra:
			"arc", "coil":
				var n := 5 if extra == "arc" else 9
				for i in n:
					var x: float = lerpf(from + 1.0, long - 4.0, i / float(n - 1))
					bar.call(x - 1.1, -4.4, x + 1.1, 2.4, Color("b8743a"))
				if extra == "coil":
					bar.call(from - 2, 2.4, long - 2, 4.0, body.darkened(0.2))
					_scope(ci, o, k, long * 0.36, top, 28.0)
			"frost":
				bar.call(from - 1, -3.6, long, 1.8, body.darkened(0.1))
				bar.call(long - 3, -4.6, long, 2.8, Color("41464e"))
				bar.call(long * 0.3, -8.0, long * 0.62, -3.4, Color("8fb8c8"))
			"needle":
				_scope(ci, o, k, long * 0.4, top, 20.0)
			"seek", "dawn":
				bar.call(from - 6, -5.2, from + 4, -2.6, Color("41464e"))
		bar.call(long * 0.34, -1.2, long * 0.46, 0.8, glow)
		ci.draw_rect(Rect2(o + Vector2(long * 0.33, -2.0) * k, Vector2(long * 0.14, 3.6) * k), Color(glow, 0.3))
	# 달아 둔 것
	var sx := long * (0.42 if not small else 0.35)
	match mods.get("sight", ""):
		"reddot": bar.call(sx - 3, top - 4.6, sx + 3, top, Color("41464e"))
		"scope4": _scope(ci, o, k, sx, top, 20.0)
		"scope8": _scope(ci, o, k, sx, top, 30.0)
	match mods.get("muzzle", ""):
		"suppressor": bar.call(tip - 1, -3.4 if small else -2.8, tip + (9 if small else 14), 0.6 if small else 1.0, Color("41464e"))
		"compensator", "choke": bar.call(tip - 1, -3.2 if small else -2.2, tip + 4, 0.4, steel.darkened(0.3))
	if mods.has("light"):
		var lx := long * (0.72 if small else 0.6)
		bar.call(lx, under, lx + (5 if small else 8), under + 2.6, Color("41464e"))
		ci.draw_circle(o + Vector2(lx + (5 if small else 8), under + 1.3) * k, maxf(1.2, k), Color("ff4030") if mods["light"] == "laser" else Color("fff0b0"))
	if GUNS[gun][11].has("quiet"):
		bar.call(tip - look[1], -3.2, tip, 1.4, Color("41464e"))


## 눕혀 놓은 활, 위에서 비스듬히 본 석궁
static func _bow(ci: CanvasItem, o: Vector2, k: float, long: float, look: Array, body: Color, hand: Color, mods: Dictionary) -> void:
	var cord := Color("d8d2c0")
	var limb := PackedVector2Array()
	if look[2] == "bow":
		for i in 25:
			var t := i / 24.0 * 2.0 - 1.0
			limb.append(o + Vector2((t * 0.5 + 0.5) * long, -9.0 + 15.0 * pow(absf(t), 1.8) - (3.5 * pow(absf(t), 9.0) if look[4] == "b" else 0.0)) * k)
		ci.draw_line(limb[0], limb[24], cord, maxf(1.0, k * 0.5), true)
		ci.draw_polyline(limb, body.darkened(0.45), maxf(2.0, k * 3.4), true)
		ci.draw_polyline(limb, body.lightened(0.1), maxf(1.2, k * 2.2), true)
		ci.draw_line(limb[10], limb[14], hand.darkened(0.2), maxf(2.6, k * 4.4), true)
		if look[3] == "cam":
			for p: Vector2 in [limb[0], limb[24]]:
				ci.draw_circle(p, maxf(2.0, k * 3.6), Color("22252a"))
				ci.draw_circle(p, maxf(1.0, k * 1.6), Color("9aa2a8"))
		return
	var part := func(pts: Array, c: Color) -> void:
		var p := PackedVector2Array()
		for q: Array in pts:
			p.append(o + Vector2(q[0], q[1]) * k)
		ci.draw_colored_polygon(p, c)
		p.append(p[0])
		ci.draw_polyline(p, c.darkened(0.5), maxf(0.6, k * 0.35), true)
	for i in 13:
		var t := i / 6.0 - 1.0
		limb.append(o + Vector2(long * (0.94 - 0.24 * t * t), t * 15.0) * k)
	for p: Vector2 in [limb[0], limb[12]]:
		ci.draw_line(p, o + Vector2(long * 0.5, -1.0) * k, cord, maxf(1.0, k * 0.5), true)
	ci.draw_polyline(limb, Color("3c4248"), maxf(2.0, k * 3.6), true)
	ci.draw_polyline(limb, Color("8f979d"), maxf(1.2, k * 2.2), true)
	part.call([[0, -2], [long * 0.32, -3], [long * 0.32, 2.4], [6, 4], [4, 8], [0, 8]], hand)
	part.call([[long * 0.32, -3], [long * 0.96, -2.2], [long * 0.96, 1.6], [long * 0.32, 2.4]], body)
	part.call([[long * 0.34, 2.4], [long * 0.4, 2.4], [long * 0.38, 9.5], [long * 0.32, 9.5]], hand)
	ci.draw_line(o + Vector2(long * 0.5, -1.4) * k, o + Vector2(long + 2.0, -1.0) * k, Color("c9a066"), maxf(1.0, k * 0.9), true)
	if look[3] == "box":
		part.call([[long * 0.44, -10], [long * 0.72, -10], [long * 0.72, -3], [long * 0.44, -3]], hand.lightened(0.1))
	elif mods.get("sight", "") == "reddot":
		part.call([[long * 0.42, -7.4], [long * 0.5, -7.4], [long * 0.5, -3], [long * 0.42, -3]], Color("41464e"))
	elif look[3] == "scope" or mods.has("sight"):
		_scope(ci, o, k, long * 0.45, -3.0, 22.0)


static func _scope(ci: CanvasItem, o: Vector2, k: float, x: float, top: float, long: float) -> void:
	var dark := Color("41464e")
	for s: float in [-0.25, 0.25]:
		ci.draw_rect(Rect2(o + Vector2(x + s * long - 0.8, top - 2.0) * k, Vector2(1.6, 2.4) * k), dark)
	ci.draw_rect(Rect2(o + Vector2(x - long * 0.5, top - 4.4) * k, Vector2(long, 2.6) * k), dark)
	ci.draw_rect(Rect2(o + Vector2(x + long * 0.28, top - 5.2) * k, Vector2(long * 0.22, 4.2) * k), dark)
	ci.draw_rect(Rect2(o + Vector2(x - long * 0.5, top - 4.9) * k, Vector2(long * 0.16, 3.6) * k), dark)
