class_name Jobs
extends RefCounted
## 직업 목록. 새 게임을 시작할 때(그리고 주민 없이 죽어서 새 생존자가 올 때) 하나를 골라요.
## past = 새로 시작할 때 도입 글에 나오는 한 줄.
## wear = 입고 있는 옷 (gear.gd의 ARMORS),
## traits = 갖고 시작하는 특성 (traits.gd), items = 들고 시작하는 물건, money = 시작 돈.
## 직업을 고치거나 늘리려면 이 표만 바꾸면 돼요.

const LIST: Array[Dictionary] = [
	{"id": "none", "name": "무직", "desc": "특별한 재주는 없지만 모아둔 돈이 조금 있다.",
		"past": "그날도 구인 광고를 보고 있었다.",
		"wear": ["jeans", "sneakers", "hoodie"],
		"traits": ["sharp_eye"], "items": {}, "money": 60},
	{"id": "firefighter", "name": "소방관", "desc": "불 속을 드나들던 몸. 튼튼하고 잘 올라간다.",
		"past": "마지막 출동에서 혼자 돌아왔다.",
		"wear": ["firepants", "fireboots", "firecoat", "firehelmet"],
		"traits": ["sturdy", "strong_arms"], "items": {"w:hatchet": 1}},
	{"id": "police", "name": "경찰", "desc": "총을 다뤄 본 사람. 처음부터 권총이 있다.",
		"past": "무전은 사흘 전부터 잡음뿐이다.",
		"wear": ["slacks", "dressshoes", "policeshirt", "policecap"],
		"traits": ["marksman", "quick_reload"], "items": {"w:pistol": 1, "ammo:9mm": 24}},
	{"id": "soldier", "name": "군인", "desc": "단련된 몸과 근접전 훈련.",
		"past": "부대로 돌아가라던 명령은 끝내 다시 오지 않았다.",
		"wear": ["camopants", "armyboots", "fatigues", "fieldcap"],
		"traits": ["brawler", "endurance"], "items": {"a:vest": 1}},
	{"id": "doctor", "name": "의사", "desc": "상처를 제대로 치료한다.",
		"past": "병원은 첫 주에 무너졌다. 가운은 아직 벗지 못했다.",
		"wear": ["dresspants", "dressshoes", "labcoat"],
		"traits": ["first_aid", "sharp_eye"], "items": {"bandage": 4}},
	{"id": "nurse", "name": "간호사", "desc": "쉴 곳만 있으면 금방 회복하고, 오래 버틴다.",
		"past": "마지막 근무표에 남은 이름은 하나뿐이었다.",
		"wear": ["scrubpants", "sneakers", "scrubs"],
		"traits": ["fast_healer", "endurance"], "items": {"bandage": 3}},
	{"id": "carpenter", "name": "목수", "desc": "나무로 뭐든 튼튼하고 조용하게 짓는다.",
		"past": "창문마다 댄 널빤지는 전부 내 솜씨다.",
		"wear": ["cargo", "workboots", "flannel"],
		"traits": ["woodwork", "quiet_hands"], "items": {"plank": 12}},
	{"id": "builder", "name": "건설 노동자", "desc": "연장을 아껴 쓰고 무거운 걸 잘 든다.",
		"past": "짓다 만 건물에서 안전모만 쓰고 내려왔다.",
		"wear": ["cargo", "workboots", "safetyvest", "hardhat"],
		"traits": ["tool_care", "porter"], "items": {"w:pipe": 1}},
	{"id": "mechanic", "name": "정비공", "desc": "고철에서 쓸 만한 부품을 잘 골라낸다.",
		"past": "고쳐 주기로 한 차의 주인은 아무도 찾으러 오지 않았다.",
		"wear": ["overallpants", "workboots", "overalls"],
		"traits": ["scrap_eye", "machinist"], "items": {"part": 4}},
	{"id": "electrician", "name": "전기 기사", "desc": "발전기를 조용하게 손보고 전기를 멀리까지 끌어 쓴다.",
		"past": "전기가 나간 날, 고칠 수 없다는 걸 누구보다 먼저 알았다.",
		"wear": ["cargo", "workboots", "linejacket", "hardhat"],
		"traits": ["quiet_engine", "wiring"], "items": {"part": 3}},
	{"id": "chef", "name": "요리사", "desc": "같은 재료로 더 든든하게 먹는다. 칼도 잘 쓴다.",
		"past": "가게 냉장고가 멈춘 날 마지막 장사를 했다.",
		"wear": ["chefpants", "dressshoes", "chefcoat", "toque"],
		"traits": ["good_cook", "knife_hand"], "items": {"w:knife": 1, "food": 4}},
	{"id": "farmer", "name": "농부", "desc": "텃밭에서 더 많이 거두고, 일을 오래 한다.",
		"past": "거두지 못한 밭을 두고 내려왔다.",
		"wear": ["jeans", "rubberboots", "bibs", "strawhat"],
		"traits": ["green_thumb", "endurance"], "items": {"food": 3, "plank": 3}},
	{"id": "courier", "name": "택배 기사", "desc": "무거운 짐을 지고 오래 달린다.",
		"past": "전하지 못한 상자가 아직 현관에 쌓여 있다.",
		"wear": ["cargo", "sneakers", "courier", "couriercap"],
		"traits": ["big_pack", "long_runner"], "items": {}},
	{"id": "athlete", "name": "육상 선수", "desc": "빠르고 지구력이 좋다.",
		"past": "결승선이 없는 달리기는 처음이다.",
		"wear": ["trackpants", "sneakers", "tracktop"],
		"traits": ["fast_feet", "endurance"], "items": {}},
	{"id": "gymnast", "name": "체조 선수", "desc": "울타리도 옥상도 겁나지 않는다.",
		"past": "체육관 문은 안에서 잠겼다. 나는 창문으로 나왔다.",
		"wear": ["trackpants", "sneakers", "leotard"],
		"traits": ["limber", "strong_arms"], "items": {}, "fr_level": 2},
	{"id": "burglar", "name": "빈집털이", "desc": "빠르고 조용하게 뒤진다.",
		"past": "이제는 어느 집이나 빈집이다.",
		"wear": ["jeans", "sneakers", "darkhood", "beanie"],
		"traits": ["quick_hands", "soft_step"], "items": {}},
	{"id": "merchant", "name": "장사꾼", "desc": "흥정을 잘하고 손님을 잘 모은다.",
		"past": "가게 문을 닫은 날, 돈은 종이가 됐다.",
		"wear": ["dresspants", "dressshoes", "waistcoat"],
		"traits": ["haggler", "friendly"], "items": {}, "money": 120},
	{"id": "hunter", "name": "사냥꾼", "desc": "산탄총과 덫을 다룬다.",
		"past": "산에서 내려와 보니 마을이 조용했다.",
		"wear": ["cargo", "workboots", "huntvest", "huntcap"],
		"traits": ["marksman", "trapper"], "items": {"w:shotgun": 1, "ammo:shell": 8, "trap": 2}},
	{"id": "guard", "name": "경비원", "desc": "사람을 밀어내는 데 익숙하고 몸이 단단하다.",
		"past": "지키던 건물에는 이제 지킬 것이 없다.",
		"wear": ["slacks", "dressshoes", "guardshirt", "guardcap"],
		"traits": ["bouncer", "sturdy"], "items": {"w:club": 1, "battery": 2}},
	{"id": "student", "name": "학생", "desc": "뭐든 빨리 배우고 발이 가볍다.",
		"past": "휴교는 이틀이면 끝난다고 했다.",
		"wear": ["dresspants", "sneakers", "blazer"],
		"traits": ["quick_learner", "soft_step"], "items": {}},
]


static func find(id: String) -> Dictionary:
	for j in LIST:
		if j["id"] == id:
			return j
	return LIST[0]


static func random_id() -> String:
	return LIST[randi() % LIST.size()]["id"]


## 그 직업이 들고 시작하는 것을 한 줄로
static func items_text(j: Dictionary) -> String:
	var parts: Array[String] = []
	for item: String in j["items"]:
		var n: int = j["items"][item]
		parts.append(Gear.label(item) if n == 1 else "%s %d" % [Gear.label(item), n])
	if j.has("money"):
		parts.append("돈 %d원" % j["money"])
	return "없음" if parts.is_empty() else ", ".join(parts)
