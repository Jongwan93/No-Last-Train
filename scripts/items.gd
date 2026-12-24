class_name Items
extends RefCounted
## 자잘한 물건들의 표. 음식, 약, 연장처럼 "몇 개" 가지고 다니는 것은 모두 여기에 있어요.
## 판자, 고철처럼 예전부터 있던 것과 무기, 옷은 player.gd와 gear.gd에 따로 있고, 나머지는 player.stuff에 담겨요.
##   group = 소지품 창의 묶음 (bag_panel.gd의 GROUPS), use = 쓰기 단추의 글 (없으면 재료),
##   price = 거점에서 파는 값 (없으면 안 팔아요), rep = 그 값에 필요한 평판

const LIST := {
	# 약
	"disinfect": {"name": "소독약", "weight": 0.2, "color": "b8d4c8", "group": "t", "use": "소독", "price": 18, "rep": 0, "note": "더러워진 상처를 씻어요. 곪기 전에 쓰는 게 좋아요"},
	"antibiotic": {"name": "항생제", "weight": 0.05, "color": "e8c860", "group": "t", "use": "먹기", "price": 55, "rep": 15, "note": "곪은 상처를 가라앉혀요. 하루의 4분의 1쯤 들어요"},
	"painkiller": {"name": "진통제", "weight": 0.05, "color": "d86a5a", "group": "t", "use": "먹기", "price": 14, "rep": 0, "note": "한동안 아픈 줄 모르고 움직여요"},
	"booster": {"name": "면역제", "weight": 0.05, "color": "7ab0d8", "group": "t", "use": "먹기", "price": 90, "rep": 25, "note": "몸이 병과 싸우는 힘을 북돋워요"},
	"shield": {"name": "예방약", "weight": 0.05, "color": "9a86c8", "group": "t", "use": "먹기", "price": 120, "rep": 35, "note": "물리기 전에 먹어 두면 옮을 위험이 크게 줄어요. 반나절쯤 들어요"},
	"cure": {"name": "시제품 치료제", "weight": 0.1, "color": "f0f0ff", "group": "t", "use": "맞기", "note": "임상 시험 딱지가 붙은 주사기. 정말 듣는지는 아무도 몰라요"},
	"thermometer": {"name": "체온계", "weight": 0.05, "color": "e0e4e8", "group": "t", "use": "재기", "price": 12, "rep": 0, "note": "열이 있는지 재요"},
	"saw": {"name": "뼈톱", "weight": 0.6, "color": "a8b0b8", "group": "o", "price": 40, "rep": 10, "note": "병원에서 쓰던 톱. 이걸 쓸 일이 없기를"},
	"pick": {"name": "철사 따개", "weight": 0.02, "color": "aab4bc", "group": "o", "price": 9, "rep": 0, "note": "자물쇠를 조용히 열 때 써요. 서툴면 부러져요"},
	"hook": {"name": "갈고리 의수", "weight": 0.7, "color": "9098a0", "group": "o", "use": "달기", "note": "잃은 손 자리에 묶어요. 두 손으로 드는 무기를 다시 받칠 수 있어요"},
	"peg": {"name": "나무 의족", "weight": 1.0, "color": "a07848", "group": "o", "use": "달기", "note": "잃은 발 자리에 묶어요. 절뚝거리지만 뛸 수는 있어요"},
}

## 뒤지는 곳마다 더 나오는 것들: [물건, 나올 비율, 가장 많이 몇 개]. far = 멀고 위험한 곳에서만 나오는 것들
const LOOT := {
	"medicine": [["disinfect", 0.32, 2], ["painkiller", 0.32, 2], ["antibiotic", 0.12, 1], ["booster", 0.07, 1], ["shield", 0.05, 1], ["thermometer", 0.08, 1], ["saw", 0.03, 1]],
	"kitchen": [["painkiller", 0.03, 1]],
	"desk": [["painkiller", 0.05, 1], ["pick", 0.05, 2]],
	"parts": [["pick", 0.12, 3], ["w:crowbar", 0.09, 1]],
	"planks": [["w:crowbar", 0.05, 1]],
	"fire": [["w:crowbar", 0.15, 1]],
	"guns": [["pick", 0.08, 3]],
	"clothes": [],
	"locker": [["disinfect", 0.06, 1], ["painkiller", 0.06, 1]],
	"goods": [["disinfect", 0.05, 1], ["painkiller", 0.06, 1]],
	"arms": [["booster", 0.05, 1], ["shield", 0.05, 1], ["antibiotic", 0.05, 1]],
}
const LOOT_FAR := {
	"medicine": [["cure", 0.02, 1], ["antibiotic", 0.08, 1], ["booster", 0.05, 1]],
	"arms": [["cure", 0.012, 1]],
}


## 가구나 상자를 뒤졌을 때 여기 있는 것들을 더해요.
## rng는 읽기만 해요: 난수를 더 뽑으면 그 뒤에 놓이는 가구가 달라져서 옛 저장과 안 맞아요.
static func add_loot(items: Dictionary, rng: RandomNumberGenerator, kind: String, far: float) -> Dictionary:
	if not LOOT.has(kind):
		return items
	var own := RandomNumberGenerator.new()
	own.seed = hash([rng.state, kind, "items"])
	_put(items, own, LOOT[kind])
	if far > 0.45:
		_put(items, own, LOOT_FAR.get(kind, []))
	return items


static func _put(items: Dictionary, own: RandomNumberGenerator, table: Array) -> void:
	for e: Array in table:
		if own.randf() < e[1]:
			items[e[0]] = 1 if Gear.is_single(e[0]) else items.get(e[0], 0) + own.randi_range(1, e[2])


const SHELF_MORE := {"w:crowbar": [60, 5]}   # 표 밖의 것 중 같이 파는 것: [값, 평판]


## 거점에서 그날 파는 것들 (아침마다 달라요)
static func shelf(seed_of: int, count: int) -> Array:
	var pick := RandomNumberGenerator.new()
	pick.seed = seed_of
	var ids: Array = LIST.keys().filter(func(id: String) -> bool: return LIST[id].has("price")) + SHELF_MORE.keys()
	var out: Array = []
	while out.size() < count and not ids.is_empty():
		var id: String = ids.pop_at(pick.randi_range(0, ids.size() - 1))
		var cost: Array = SHELF_MORE[id] if SHELF_MORE.has(id) else [LIST[id]["price"], LIST[id].get("rep", 0)]
		out.append({"item": id, "count": 1, "price": cost[0], "rep": cost[1]})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["price"] < b["price"])
	return out


## 소지품 창의 쓰기 단추. 보여 줄 말을 돌려줘요
static func use(p: Player, id: String) -> String:
	if p.stuff.get(id, 0) <= 0:
		return "%s 없어요" % ko(LIST[id]["name"], "이가")
	return p.vit.use(id)


## 낱말 뒤에 받침에 맞는 토씨를 붙여요: ko("붕대", "을를") → "붕대를". pair는 [받침 있을 때][없을 때] 두 글자
static func ko(word: String, pair: String) -> String:
	var c := word.unicode_at(word.length() - 1) - 0xAC00
	var closed := c >= 0 and c < 11172 and c % 28 != 0
	return word + pair[0 if closed else 1]
