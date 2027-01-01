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
## 옆모습은 tools/art/side에 총마다 따로 그려요 (bake_guns.py)
const GUNS := {
	# 활과 석궁. string = 시위로 쏴요: 조용하고, 쏜 화살을 도로 주울 수 있어요. pull = 당기는 데 드는 힘
	"bowself": ["깎아 만든 활", "bow", "arrow", 82.0, 0.35, 1, 0.05, 0.012, 400.0, 1.25, 0.7, {"string": true, "pull": 4.0}],
	"bowrecurve": ["리커브 활", "bow", "arrow", 112.0, 0.35, 1, 0.028, 0.012, 500.0, 1.05, 1.1, {"string": true, "pull": 5.0, "pitch": 0.92}],
	"bowcompound": ["컴파운드 활", "bow", "arrow", 158.0, 0.35, 1, 0.016, 0.012, 620.0, 1.1, 1.9, {"string": true, "pull": 4.0, "pierce": 2, "held": "cbow", "pitch": 1.2}],
	"xbowscrap": ["판스프링 석궁", "crossbow", "bolt", 168.0, 0.4, 1, 0.026, 0.03, 480.0, 3.4, 3.8, {"string": true, "pull": 6.0, "pitch": 0.85}],
	"xbowhunt": ["사냥용 석궁", "crossbow", "bolt", 205.0, 0.4, 1, 0.011, 0.024, 680.0, 2.7, 3.1, {"string": true, "pull": 5.0, "lead": 0.25}],
	"xbowrepeat": ["연발 석궁", "crossbow", "bolt", 92.0, 0.55, 6, 0.034, 0.03, 430.0, 5.2, 4.2, {"string": true, "pull": 2.0, "pierce": 1, "pitch": 1.2}],
	# 권총
	"pistol": ["K5", "pistol", "9mm", 70.0, 0.28, 12, 0.03, 0.05, 430.0, 1.4, 1.0, {}],
	"g17": ["G17", "pistol", "9mm", 66.0, 0.24, 17, 0.032, 0.046, 430.0, 1.3, 0.9, {}],
	"m9": ["M9", "pistol", "9mm", 69.0, 0.27, 15, 0.03, 0.05, 440.0, 1.4, 1.1, {}],
	"cz75": ["CZ 75", "pistol", "9mm", 70.0, 0.27, 16, 0.026, 0.046, 440.0, 1.4, 1.1, {}],
	"p226": ["P226", "pistol", "9mm", 71.0, 0.28, 15, 0.024, 0.048, 450.0, 1.4, 1.0, {}],
	"makarov": ["마카로프 PM", "pistol", "9mm", 58.0, 0.25, 8, 0.04, 0.056, 370.0, 1.2, 0.7, {}],
	"g18": ["G18 기관권총", "pistol", "9mm", 60.0, 0.055, 17, 0.05, 0.05, 380.0, 1.3, 0.9, {"auto": true}],
	"m1911": ["M1911", "pistol", "45", 94.0, 0.32, 7, 0.03, 0.078, 420.0, 1.4, 1.1, {}],
	"usp45": ["USP45", "pistol", "45", 90.0, 0.3, 12, 0.028, 0.07, 430.0, 1.4, 1.0, {}],
	"fiveseven": ["파이브세븐", "pistol", "57", 60.0, 0.2, 20, 0.022, 0.03, 520.0, 1.4, 0.8, {"pierce": 2}],
	"deagle": ["데저트 이글", "pistol", "magnum", 170.0, 0.42, 7, 0.034, 0.17, 480.0, 1.6, 2.0, {"pierce": 2}],
	# 리볼버
	"m10": ["M10 리볼버", "revolver", "38", 72.0, 0.4, 6, 0.032, 0.06, 400.0, 2.4, 1.0, {}],
	"m36": ["M36 소형 리볼버", "revolver", "38", 66.0, 0.36, 5, 0.05, 0.075, 320.0, 2.1, 0.6, {}],
	"python": ["파이슨 .357", "revolver", "magnum", 145.0, 0.45, 6, 0.024, 0.135, 500.0, 2.6, 1.2, {"pierce": 2}],
	"m29": ["M29 .44 매그넘", "revolver", "magnum", 175.0, 0.52, 6, 0.028, 0.18, 500.0, 2.6, 1.4, {"pierce": 2}],
	# 기관단총
	"mp5": ["MP5", "smg", "9mm", 62.0, 0.075, 30, 0.028, 0.019, 490.0, 1.8, 2.9, {"auto": true}],
	"k7": ["K7 소음기관단총", "smg", "9mm", 62.0, 0.07, 30, 0.034, 0.02, 430.0, 1.9, 3.4, {"auto": true, "quiet": true}],
	"uzi": ["우지", "smg", "9mm", 60.0, 0.1, 32, 0.045, 0.026, 420.0, 1.7, 3.5, {"auto": true}],
	"mp40": ["MP40", "smg", "9mm", 62.0, 0.12, 32, 0.036, 0.021, 440.0, 1.9, 4.0, {"auto": true}],
	"ump45": ["UMP45", "smg", "45", 86.0, 0.1, 25, 0.032, 0.034, 480.0, 1.8, 2.5, {"auto": true}],
	"vector": ["벡터 .45", "smg", "45", 80.0, 0.052, 25, 0.034, 0.018, 450.0, 1.7, 2.7, {"auto": true}],
	"mac10": ["MAC-10", "smg", "45", 78.0, 0.055, 30, 0.075, 0.042, 350.0, 1.6, 2.8, {"auto": true}],
	"p90": ["P90", "smg", "57", 58.0, 0.067, 50, 0.028, 0.015, 530.0, 2.4, 3.0, {"auto": true, "pierce": 2}],
	# 돌격소총
	"k2": ["K2", "ar", "556", 96.0, 0.08, 30, 0.014, 0.035, 700.0, 2.0, 3.3, {"auto": true}],
	"k1": ["K1A 기관단총", "ar", "556", 88.0, 0.068, 30, 0.022, 0.045, 560.0, 1.9, 2.9, {"auto": true}],
	"m4": ["M4A1", "ar", "556", 94.0, 0.072, 30, 0.015, 0.032, 660.0, 1.9, 3.0, {"auto": true}],
	"m16": ["M16A2", "ar", "556", 99.0, 0.078, 30, 0.011, 0.034, 740.0, 2.0, 3.4, {"auto": true}],
	"hk416": ["HK416", "ar", "556", 96.0, 0.071, 30, 0.012, 0.03, 670.0, 1.9, 3.5, {"auto": true}],
	"g36": ["G36", "ar", "556", 96.0, 0.08, 30, 0.012, 0.03, 700.0, 2.0, 3.6, {"auto": true, "lead": 0.12}],
	"scarl": ["SCAR-L", "ar", "556", 98.0, 0.098, 30, 0.012, 0.028, 690.0, 2.0, 3.5, {"auto": true}],
	"galil": ["갈릴 ARM", "ar", "556", 98.0, 0.09, 35, 0.016, 0.036, 690.0, 2.2, 4.0, {"auto": true, "held": "ak"}],
	"famas": ["파마스 F1", "ar", "556", 95.0, 0.062, 25, 0.017, 0.038, 660.0, 2.3, 3.6, {"auto": true}],
	"aug": ["AUG A1", "ar", "556", 97.0, 0.085, 30, 0.011, 0.031, 720.0, 2.3, 3.6, {"auto": true, "lead": 0.12}],
	"l85": ["L85A2", "ar", "556", 97.0, 0.09, 30, 0.01, 0.029, 730.0, 2.4, 4.2, {"auto": true, "lead": 0.15}],
	"tar21": ["타보르 TAR-21", "ar", "556", 94.0, 0.072, 30, 0.015, 0.032, 650.0, 2.1, 3.3, {"auto": true}],
	"ak47": ["AK-47", "ar", "762", 120.0, 0.1, 30, 0.022, 0.056, 630.0, 2.1, 4.0, {"auto": true, "held": "ak", "pierce": 2}],
	"akm": ["AKM", "ar", "762", 118.0, 0.1, 30, 0.021, 0.051, 630.0, 2.1, 3.3, {"auto": true, "held": "ak", "pierce": 2}],
	# 전투소총
	"fal": ["FAL", "br", "rifle", 148.0, 0.16, 20, 0.011, 0.085, 830.0, 2.3, 4.3, {}],
	"g3": ["G3A3", "br", "rifle", 146.0, 0.11, 20, 0.014, 0.08, 820.0, 2.4, 4.4, {"auto": true}],
	"m14": ["M14", "br", "rifle", 147.0, 0.085, 20, 0.013, 0.095, 850.0, 2.3, 4.5, {"auto": true, "held": "rifle"}],
	"scarh": ["SCAR-H", "br", "rifle", 146.0, 0.1, 20, 0.012, 0.066, 800.0, 2.1, 3.8, {"auto": true}],
	# 반자동, 볼트액션
	"garand": ["M1 개런드", "semi", "rifle", 152.0, 0.3, 8, 0.011, 0.09, 870.0, 1.9, 4.3, {}],
	"sks": ["SKS", "semi", "762", 121.0, 0.22, 10, 0.016, 0.06, 700.0, 2.2, 3.9, {}],
	"rifle": ["R700 사냥총", "bolt", "rifle", 150.0, 1.1, 5, 0.01, 0.11, 900.0, 2.4, 3.8, {}],
	"kar98": ["Kar98k", "bolt", "rifle", 162.0, 1.15, 5, 0.009, 0.12, 980.0, 2.6, 3.9, {}],
	"mosin": ["모신나강", "bolt", "rifle", 166.0, 1.25, 5, 0.01, 0.13, 980.0, 2.8, 4.0, {}],
	"leeenfield": ["리엔필드 No.4", "bolt", "rifle", 156.0, 0.85, 10, 0.011, 0.11, 930.0, 3.0, 4.1, {}],
	# 산탄총
	"shotgun": ["더블배럴 산탄총", "shotgun", "shell", 42.0, 0.45, 2, 0.2, 0.2, 260.0, 2.2, 3.2, {"pellets": 7, "held": "shotgun"}],
	"sawedoff": ["총신 자른 산탄총", "shotgun", "shell", 40.0, 0.4, 2, 0.36, 0.3, 170.0, 2.0, 1.9, {"pellets": 8, "hands": 1, "held": "pistol"}],
	"m870": ["M870 펌프액션", "shotgun", "shell", 40.0, 0.85, 7, 0.19, 0.17, 280.0, 3.6, 3.4, {"pellets": 7}],
	"m1014": ["M1014", "shotgun", "shell", 40.0, 0.28, 7, 0.2, 0.14, 280.0, 3.6, 3.8, {"pellets": 7}],
	"spas12": ["SPAS-12", "shotgun", "shell", 41.0, 0.34, 8, 0.19, 0.16, 285.0, 4.0, 4.4, {"pellets": 7}],
	"saiga12": ["사이가-12", "shotgun", "shell", 38.0, 0.24, 8, 0.21, 0.13, 260.0, 2.4, 3.6, {"pellets": 7, "held": "ak"}],
	"aa12": ["AA-12", "shotgun", "shell", 36.0, 0.2, 20, 0.24, 0.08, 250.0, 2.9, 5.2, {"pellets": 7, "auto": true}],
	# 기관총
	"k3": ["K3", "mg", "556", 96.0, 0.075, 100, 0.028, 0.025, 770.0, 4.2, 6.9, {"auto": true}],
	"m249": ["M249", "mg", "556", 97.0, 0.07, 200, 0.03, 0.026, 780.0, 5.5, 7.5, {"auto": true}],
	"rpk": ["RPK", "mg", "762", 119.0, 0.1, 75, 0.024, 0.038, 760.0, 3.0, 4.8, {"auto": true, "held": "ak"}],
	"m60": ["M60", "mg", "rifle", 146.0, 0.11, 100, 0.028, 0.045, 850.0, 5.0, 10.5, {"auto": true}],
	"pkm": ["PKM", "mg", "rifle", 147.0, 0.09, 100, 0.028, 0.045, 850.0, 4.8, 7.5, {"auto": true}],
	"mg3": ["MG3", "mg", "rifle", 143.0, 0.05, 120, 0.036, 0.04, 860.0, 5.2, 10.5, {"auto": true}],
	# 저격총
	"m24": ["M24", "sniper", "rifle", 215.0, 1.5, 5, 0.003, 0.12, 1250.0, 2.9, 5.4, {"lead": 0.5}],
	"k14": ["K14", "sniper", "rifle", 220.0, 1.4, 10, 0.0028, 0.12, 1280.0, 2.7, 5.5, {"lead": 0.5}],
	"svd": ["드라구노프 SVD", "sniper", "rifle", 190.0, 0.4, 10, 0.006, 0.1, 1150.0, 2.4, 4.3, {"lead": 0.45, "sway": 2.2}],
	"l96": ["L96A1", "sniper", "rifle", 222.0, 1.4, 10, 0.0025, 0.115, 1320.0, 2.8, 6.2, {"lead": 0.55}],
	"awm": ["AWM", "sniper", "338", 310.0, 1.6, 5, 0.002, 0.16, 1450.0, 3.0, 6.9, {"lead": 0.65, "pierce": 4}],
	"m82": ["M82A1 대물저격총", "sniper", "50", 560.0, 0.8, 10, 0.004, 0.34, 1500.0, 3.6, 13.5, {"lead": 0.65, "pierce": 7, "sound": "cannon", "pitch": 1.5, "noise": 1400.0}],
	# 발사기: 피해는 터진 한가운데의 세기예요
	"rpg7": ["RPG-7", "launcher", "rocket", 700.0, 1.0, 1, 0.022, 0.3, 1000.0, 3.6, 7.9, {"blast": 150.0, "fly": 1100.0, "held": "rpg"}],
	"bazooka": ["M20 바주카포", "launcher", "rocket", 600.0, 1.0, 1, 0.026, 0.28, 800.0, 4.0, 6.5, {"blast": 135.0, "fly": 900.0}],
	"carlgustaf": ["칼 구스타프 M3", "launcher", "rocket", 760.0, 1.0, 1, 0.014, 0.34, 1150.0, 3.9, 8.5, {"blast": 155.0, "fly": 1300.0, "lead": 0.3}],
	"pzf3": ["판처파우스트 3", "launcher", "rocket", 840.0, 1.0, 1, 0.018, 0.3, 900.0, 4.6, 12.9, {"blast": 170.0, "fly": 1000.0, "held": "rpg"}],
	"m72": ["M72 LAW", "launcher", "rocket", 480.0, 0.8, 1, 0.028, 0.24, 700.0, 3.0, 2.5, {"blast": 115.0, "fly": 950.0}],
	"m79": ["M79 유탄발사기", "launcher", "40mm", 330.0, 0.5, 1, 0.024, 0.2, 780.0, 1.8, 2.7, {"blast": 90.0, "fly": 620.0, "held": "gl", "pitch": 1.4}],
	"m32": ["M32 연발 유탄발사기", "launcher", "40mm", 320.0, 0.45, 6, 0.03, 0.18, 760.0, 6.0, 5.3, {"blast": 88.0, "fly": 620.0, "held": "gl", "pitch": 1.4}],
	# 지하 연구소의 시제품. proto = 나가는 모양 (proto.gd)
	"arcrifle": ["VK-7 방전 소총", "lab", "cell", 105.0, 0.36, 24, 0.012, 0.022, 540.0, 2.3, 5.2, {"auto": true, "proto": "arc", "held": "mg"}],
	"needler": ["N-2 신경침 사출기", "lab", "dart", 36.0, 0.34, 12, 0.007, 0.012, 640.0, 1.9, 2.6, {"proto": "needle", "held": "rifle", "noise": 55.0, "sound": "needle", "lead": 0.3}],
	"cryogun": ["C-9 냉각 분사기", "lab", "cryo", 13.0, 0.09, 80, 0.03, 0.004, 235.0, 2.8, 7.4, {"auto": true, "proto": "frost", "held": "gl", "noise": 240.0, "sound": "frost", "db": -4.0}],
	"coilgun": ["KR-1 코일 저격포", "lab", "cell", 1400.0, 1.9, 4, 0.001, 0.28, 1700.0, 3.4, 13.8, {"proto": "coil", "held": "sniper", "noise": 1250.0, "sound": "coil", "db": 2.0, "lead": 0.7, "pierce": 30}],
	"seekrifle": ["S-4 추적 소총", "lab", "caseless", 82.0, 0.15, 40, 0.02, 0.013, 720.0, 2.1, 3.7, {"auto": true, "proto": "seek", "noise": 150.0, "sound": "seeker"}],
	"dawnrifle": ["여명 소총", "lab", "caseless", 128.0, 0.075, 50, 0.013, 0.014, 840.0, 2.0, 3.9, {"auto": true, "pierce": 3, "noise": 700.0, "sound": "rifle", "pitch": 1.35, "db": -2.0}],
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


# ---------------------------------------------------------------- 옆에서 본 그림 (소지품 창, 제작 창, 큰 사람의 손)
# 총마다 하나씩 그린 그림이에요. guns.png와 자리표 guns.json은 tools/art/bake_guns.py로 구워요. 단위는 cm, 총구가 오른쪽이에요.

static var _sheet: Texture2D
static var _book := {}
static var _tried := false


static func drawn() -> bool:
	if not _tried:
		_tried = true
		if ResourceLoader.exists("res://assets/art/guns.png") and FileAccess.file_exists("res://assets/art/guns.json"):
			_sheet = load("res://assets/art/guns.png")
			_book = JSON.parse_string(FileAccess.get_file_as_string("res://assets/art/guns.json"))
	return _sheet != null


## 그릴 조각들: [시트의 자리, 총 위의 자리 (cm), 옮기고 돌리고 늘이는 것]. 몸통, 탄창, 단 것 차례예요
static func _layers(gun: String, mods: Dictionary) -> Array:
	var out := []
	var g: Dictionary = _book[gun]
	var a: Dictionary = g["a"]
	var px: float = g["px"]
	var add := func(e: Dictionary, k: float, to := Transform2D.IDENTITY, from := -INF) -> void:
		var src := Rect2(e["r"][0], e["r"][1], e["r"][2], e["r"][3])
		var dst := Rect2(Vector2(e["o"][0], e["o"][1]), src.size / k)
		if from > dst.position.x:
			var cut := from - dst.position.x
			src = src.grow_side(SIDE_LEFT, -cut * k)
			dst = dst.grow_side(SIDE_LEFT, -cut)
		out.append([src, dst, to])
	var stick := func(mod: String, at: Array, size := Vector2.ONE, turn := 0.0) -> void:
		add.call(_book[mod], _book[mod]["px"], Transform2D(turn, size, 0.0, Vector2(at[0], at[1])))
	var hand: bool = GUNS[gun][1] in ["pistol", "revolver"]
	var small := Vector2.ONE * (0.72 if hand else 1.0)
	var stock: float = a["stock"] if mods.has("stock") else 0.0
	add.call(g, px, Transform2D.IDENTITY, stock if stock > 0.0 else -INF)
	if stock > 0.0:
		var k := clampf(stock / 26.0, 0.72, 1.12)
		stick.call("tacstock", [stock - 26.0 * k + 0.6, 0.0], Vector2(k, 1.0))
	var mag: Array = a["mag"]
	var held: String = mods.get("mag", "")
	if g.has("mag") and held != "drum":
		add.call(g["mag"], px)
	if g.has("scope") and not mods.has("sight"):
		add.call(g["scope"], px)
	if mag.size() >= 6:                                    # 끼우고 빼는 탄창이 있는 총
		match held:
			"drum": stick.call("drum", [mag[3], mag[4]])
			"extmag", "fastmag": stick.call(held, [mag[0], mag[1]], Vector2(mag[2] / 4.0, 0.7 if hand else 1.0), mag[5])
	if mods.has("sight"):
		stick.call(mods["sight"], a["top"], small)
	elif str(a.get("own", "")) == "scope":
		stick.call("scope4", a["top"])
	if mods.has("muzzle"):
		stick.call(mods["muzzle"], a["tip"], small)
	if mods.has("grip") and not (mods["grip"] == "bipod" and a.has("legs")):
		stick.call(mods["grip"], a["under"])
	if mods.has("light"):
		stick.call(mods["light"], [float(a["under"][0]) + (0.0 if hand or not mods.has("grip") else 7.0), a["under"][1]], small)
	return out


## r 안에 꼭 맞게. mods = 단 것들, seen = 보이는 곳 (굴리다가 반만 걸친 것)
static func draw(ci: CanvasItem, gun: String, r: Rect2, mods: Dictionary = {}, seen := Rect2()) -> void:
	if not drawn():
		ci.draw_rect(Rect2(r.position.x, r.get_center().y - r.size.y * 0.06, r.size.x, r.size.y * 0.12), Color("565b64"))
		return
	var all := Rect2()
	for l: Array in _layers(gun, mods):
		var b: Rect2 = l[2] * (l[1] as Rect2)
		all = all.merge(b) if all.has_area() else b
	var k := minf(r.size.x / all.size.x, r.size.y / all.size.y)
	var lit := 1.0 if GUNS[gun][1] == "lab" else (1.5 if r.size.y < 50.0 else 1.25)      # 작은 칸에서는 검은 총이 묻히지 않게 밝혀요
	lay(ci, gun, Transform2D(0.0, Vector2(k, k), 0.0, r.get_center() - all.get_center() * k), mods, seen, lit)


## 총열의 뒤끝이 to의 가운데에 오게, 1cm를 to의 1만큼으로
static func lay(ci: CanvasItem, gun: String, to: Transform2D, mods: Dictionary = {}, seen := Rect2(), lit := 1.0, alpha := 1.0) -> void:
	for l: Array in _layers(gun, mods):
		var m: Transform2D = to * (l[2] as Transform2D)
		var src: Rect2 = l[0]
		var dst: Rect2 = l[1]
		if seen.has_area():
			var part := dst.intersection(m.affine_inverse() * seen)
			if not part.has_area():
				continue
			var k := src.size / dst.size
			src = Rect2(src.position + (part.position - dst.position) * k, part.size * k)
			dst = part
		ci.draw_set_transform_matrix(m)
		ci.draw_texture_rect_region(_sheet, dst, src, Color(lit, lit, lit, alpha))
	ci.draw_set_transform_matrix(Transform2D.IDENTITY)


## 쥐는 자리 (cm)
static func hold(gun: String) -> Vector2:
	if not drawn():
		return Vector2.ZERO
	var a: Dictionary = _book[gun]["a"]
	if not a.has("hand") and a.has("pull"):                # 권총 손잡이가 없는 총은 방아쇠 뒤 개머리판의 목을 쥐어요
		return Vector2(a["pull"][0] - 5.6, a["pull"][1] - 0.2)
	var p: Array = a.get("hand", [_book[gun]["long"] * 0.3, 4.0])
	return Vector2(p[0], p[1])


## 쥐는 자리에서 [앞손까지, 총구까지] (cm)
static func reach(gun: String) -> Vector2:
	if not drawn():
		return Vector2(30, 60)
	return Vector2(_book[gun]["a"]["under"][0], _book[gun]["a"]["tip"][0]) - Vector2.ONE * hold(gun).x
