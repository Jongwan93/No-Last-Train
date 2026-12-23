class_name Bounty
extends Node
## 용병 의뢰. 생존자 거점마다 하루에 하나씩 나오고, 한 번에 하나만 맡을 수 있어요.
##   clear  어떤 곳에 가서 좀비를 정해진 수만큼 쓰러뜨리기 (덫이나 차로 잡아도 쳐줘요)
##   fetch  어떤 건물을 뒤져서 부탁받은 물건을 찾아 오기
## 끝내면 맡긴 상인에게 돌아가서 보상을 받아요. 기한을 넘기면 그 거점의 평판이 떨어져요.

signal notice(text: String)

const DAYS := 3                   # 기한 (받은 날부터)
const NEAR := 3                   # 거점에서 이만큼(구역 수) 떨어진 곳부터
const FAR := 14                   # 이만큼까지
const FAIL_REP := 6.0
const FIND_CHANCE := 0.3          # 뒤질 때마다 물건이 나올 확률
const FIND_SURE := 6              # 이만큼 뒤지면 반드시 나와요
const FETCH_PLACES := ["school", "police", "fire", "museum", "chinatown", "koreatown", "airport", "factory", "logistics", "port", "military"]
const THINGS: Array[String] = ["약 상자", "무전기 부품", "가족사진", "정수 필터", "지도 묶음", "씨앗 봉투", "공구 가방"]
const ARROWS := "→↘↓↙←↖↑↗"

var world: WorldMap
var player: Player
var cycle: DayCycle
var offers := {}                  # 상인 칸 → 오늘 나온 의뢰
var active := {}                  # 맡은 의뢰 (없으면 빈 Dictionary)

var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	add_to_group("bounty")
	_rng.randomize()


## 이 상인이 오늘 내놓은 의뢰. 처음 물어볼 때 만들어요. 줄 일이 없으면 빈 Dictionary
func offer_of(t: Trader) -> Dictionary:
	if world.plan == null:
		return {}
	if not offers.has(t.cell):
		offers[t.cell] = _make(t)
	return offers[t.cell]


func _make(t: Trader) -> Dictionary:
	var from := world.sector_key(t.cell)
	var spots: Array[Vector2i] = []
	var special: Array[Vector2i] = []
	for y in range(from.y - FAR, from.y + FAR + 1):
		for x in range(from.x - FAR, from.x + FAR + 1):
			var key := Vector2i(x, y)
			if not world.plan.has(key) or Vector2(key - from).length() < NEAR or Vector2(key - from).length() > FAR:
				continue
			if world.plan.places.get(key, "") in FETCH_PLACES:
				special.append(key)
			elif world.plan.density_at(key) >= 0.6 and not world.plan.is_wet(key) and not world.plan.kind_at(key) in [Region.SETTLE, Region.START]:
				spots.append(key)
	var fetch := not special.is_empty() and (_rng.randf() < 0.5 or spots.is_empty())
	var from_list := special if fetch else spots + special
	if from_list.is_empty():
		return {}
	var key: Vector2i = from_list[_rng.randi_range(0, from_list.size() - 1)]
	var tier := world.tier_of(key * Region.S + Vector2i(32, 32))
	var way := Vector2(key - from).length()
	var need := 1 if fetch else _rng.randi_range(5, 8) + roundi(tier * 6.0)
	var reward := 50.0 + way * 6.0 + tier * 90.0 if fetch else need * (8.0 + tier * 10.0) + way * 4.0
	return {"kind": "fetch" if fetch else "clear", "x": key.x, "y": key.y, "place": world.plan.place_name(key),
		"thing": THINGS[_rng.randi_range(0, THINGS.size() - 1)], "need": need, "have": 0, "tries": 0,
		"reward": roundi(reward / 5.0) * 5, "tx": t.cell.x, "ty": t.cell.y, "from": t.place_name, "due": 0}


func done() -> bool:
	return not active.is_empty() and active["have"] >= active["need"]


func _is_from(t: Trader) -> bool:
	return not active.is_empty() and Vector2i(active["tx"], active["ty"]) == t.cell


## 상인 창에서 J를 눌렀을 때: 맡거나, 보고하거나
func talk(t: Trader) -> String:
	if not active.is_empty():
		if not _is_from(t):
			return "이미 맡은 의뢰가 있어요 (%s)" % active["from"]
		if not done():
			return "아직 못 끝냈어요. 포기하려면 Shift+J"
		var pay: int = active["reward"]
		player.money += pay
		t.reputation = minf(100.0, t.reputation + 12.0)
		player.gain_tree_xp("trade", 20.0)
		player.gain_tree_xp("combat", 20.0)
		active = {}
		return "의뢰 완료! %d원을 받았어요 (평판 +12)" % pay
	var o := offer_of(t)
	if o.is_empty() or o.get("taken", false):
		return "오늘은 더 맡길 일이 없대요. 내일 아침에 다시 물어보세요"
	active = o.duplicate()
	active["due"] = cycle.day + DAYS
	o["taken"] = true
	return "의뢰를 맡았어요. 어디인지는 오른쪽 위와 전체 지도(N)에 나와요"


func give_up(t: Trader) -> String:
	if not _is_from(t):
		return ""
	active = {}
	t.reputation = maxf(0.0, t.reputation - FAIL_REP * 0.5)
	return "의뢰를 포기했어요 (평판 -%d)" % int(FAIL_REP * 0.5)


## 좀비가 쓰러질 때마다 불려요 (zombie.gd). 부탁받은 구역과 바로 옆 구역까지 쳐줘요.
func on_kill(pos: Vector2) -> void:
	if active.is_empty() or active["kind"] != "clear" or done():
		return
	var d := world.sector_key(world.cell_of(pos)) - target()
	if maxi(absi(d.x), absi(d.y)) > 1:
		return
	active["have"] += 1
	if done():
		notice.emit("부탁받은 만큼 정리했어요. %s에 돌아가서 보고하세요" % active["from"])


## 상자나 가구를 뒤질 때마다 불려요 (player.gd).
func on_search(pos: Vector2) -> void:
	if active.is_empty() or active["kind"] != "fetch" or done() or world.sector_key(world.cell_of(pos)) != target():
		return
	active["tries"] += 1
	if _rng.randf() < FIND_CHANCE or active["tries"] >= FIND_SURE:
		active["have"] = 1
		notice.emit("%s을(를) 찾았어요! %s에 가져다주세요" % [active["thing"], active["from"]])


## 아침마다: 새 의뢰가 나오고, 기한이 지난 의뢰는 실패해요.
func on_new_day(traders: Dictionary) -> void:
	offers.clear()
	if active.is_empty() or cycle.day <= active["due"]:
		return
	var cell := Vector2i(active["tx"], active["ty"])
	if traders.has(cell):
		traders[cell].reputation = maxf(0.0, traders[cell].reputation - FAIL_REP)
	notice.emit("의뢰 기한이 지났어요. %s의 평판이 떨어졌어요" % active["from"])
	active = {}


## 의뢰 장소가 있는 구역
func target() -> Vector2i:
	return Vector2i(active["x"], active["y"])


## 지금 가야 할 칸: 일할 곳, 끝냈으면 맡긴 상인
func goal_cell() -> Vector2i:
	return Vector2i(active["tx"], active["ty"]) if done() else target() * Region.S + Vector2i(32, 32)


func _what(b: Dictionary) -> String:
	return "%s에서 %s 찾아 오기" % [b["place"], b["thing"]] if b["kind"] == "fetch" else "%s의 좀비 %d마리 정리" % [b["place"], b["need"]]


## 화면 오른쪽 위에 보이는 한 줄
func note() -> String:
	if active.is_empty():
		return ""
	var to := Vector2(goal_cell() - world.cell_of(player.position))
	var way := ""
	if not done() and world.sector_key(world.cell_of(player.position)) == target():
		way = "여기예요"
	else:
		# 화면은 45도 돌아가 있어서, 화면에서 보이는 방향으로 바꿔서 알려줘요.
		var turn := posmod(roundi(Vector2(to.x - to.y, (to.x + to.y) * 0.5).angle() / (PI / 4.0)), 8)
		way = "%s %dm" % [ARROWS[turn], int(to.length())]
	if done():
		return "의뢰: %s에 보고하기   %s" % [active["from"], way]
	var count := "" if active["kind"] == "fetch" else "  %d / %d" % [active["have"], active["need"]]
	return "의뢰: %s%s   %s   (%d일차까지)" % [_what(active), count, way, active["due"]]


## 상인 창에 덧붙는 글
func menu_lines(t: Trader) -> String:
	if world.plan == null:
		return ""
	if not active.is_empty():
		if not _is_from(t):
			return "[ 용병 의뢰 ]  %s에서 맡은 일을 하는 중이에요" % active["from"]
		return "[ 용병 의뢰 ]  %s\n  J   %s" % [_what(active), "보고하고 %d원 받기" % active["reward"] if done() else "아직 하는 중 (Shift+J: 포기)"]
	var o := offer_of(t)
	if o.is_empty() or o.get("taken", false):
		return "[ 용병 의뢰 ]  오늘은 맡길 일이 없어요"
	return "[ 용병 의뢰 ]  %s\n  J   맡기 → 보상 %d원   (%d일 안에)" % [_what(o), o["reward"], DAYS]


func to_save() -> Dictionary:
	return {"active": active, "offers": offers.keys().map(func(c: Vector2i) -> Array: return [c.x, c.y, offers[c]])}


func from_save(d: Dictionary) -> void:
	active = _fix(d.get("active", {}))
	offers.clear()
	for o: Array in d.get("offers", []):
		offers[Vector2i(int(o[0]), int(o[1]))] = _fix(o[2])


## JSON을 거치면 수가 전부 소수가 되어서 도로 정수로 바꿔요.
func _fix(d: Dictionary) -> Dictionary:
	var out := {}
	for k: String in d:
		out[k] = int(d[k]) if d[k] is float else d[k]
	return out
