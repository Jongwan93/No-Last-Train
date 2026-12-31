class_name Bounty
extends Node
## 용병 의뢰. 생존자 거점마다 하루에 하나씩 나오고, 한 번에 하나만 맡을 수 있어요.
##   clear  어떤 곳에 가서 좀비를 정해진 수만큼 쓰러뜨리기 (덫이나 차로 잡아도 쳐줘요)
##   camp   약탈자들이 머무는 야영지를 찾아가 모두 쓰러뜨리기
##   fetch  어떤 건물을 뒤져서 부탁받은 물건을 찾아 오기
## 끝내면 맡긴 상인에게 돌아가서 보상을 받아요. 기한을 넘기면 그 거점의 평판이 떨어져요.

signal notice(text: String)

const DAYS := 3                   # 기한 (받은 날부터)
const NEAR := 3                   # 거점에서 이만큼(구역 수) 떨어진 곳부터
const FAR := 14                   # 이만큼까지
const FAIL_REP := 6.0
const FIND_CHANCE := 0.3          # 뒤질 때마다 물건이 나올 확률
const FIND_SURE := 6              # 이만큼 뒤지면 반드시 나와요
const CAMP_SEEN := 1300.0         # 야영지에 이만큼 가까워지면 약탈자들이 나타나요
const FETCH_PLACES := ["school", "police", "fire", "museum", "chinatown", "koreatown", "airport", "factory", "logistics", "port", "military", "hospital", "department", "hotel"]
const THINGS: Array[String] = ["약 상자", "무전기 부품", "가족사진", "정수 필터", "지도 묶음", "씨앗 봉투", "공구 가방"]
const ARROWS := "→↘↓↙←↖↑↗"

var world: WorldMap
var player: Player
var cycle: DayCycle
var finished := 0                 # 지금까지 끝낸 의뢰 수
var offers := {}                  # 상인 칸 → 오늘 나온 의뢰
var active := {}                  # 맡은 의뢰 (없으면 빈 Dictionary)

var raiders: Node                 # 약탈자 노드들이 들어가는 곳 (main.gd가 정해요)
var _camp: Array = []             # 지금 나와 있는 야영지 약탈자들
var _tick := 0.0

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
			elif world.plan.density_at(key) >= 0.6 and world.plan.ash_at(key) == 0 and not world.plan.is_wet(key) and not world.plan.kind_at(key) in [Region.SETTLE, Region.START] \
					and (not Era.traced() or Traces._apart(world.plan.sites, key, 1)):      # 요새나 소굴 옆은 말고
				spots.append(key)
	var kind: String = ["clear", "camp", "fetch"][_rng.randi_range(0, 2)]
	if kind == "fetch" and special.is_empty():
		kind = "clear"
	var from_list := special if kind == "fetch" else spots + special
	if from_list.is_empty():
		return {}
	var key: Vector2i = from_list[_rng.randi_range(0, from_list.size() - 1)]
	var tier := world.tier_of(key * Region.S + Vector2i(32, 32))
	var way := Vector2(key - from).length()
	var need := 1
	var reward := 50.0 + way * 6.0 + tier * 90.0
	if kind == "clear":
		need = _rng.randi_range(5, 8) + roundi(tier * 6.0)
		reward = need * (8.0 + tier * 10.0) + way * 4.0
	elif kind == "camp":
		need = _rng.randi_range(3, 4) + roundi(tier * 3.0)
		reward = need * (25.0 + tier * 25.0) + way * 4.0
	return {"kind": kind, "cx": -1, "cy": -1, "x": key.x, "y": key.y, "place": world.plan.place_name(key),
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
			return "이미 맡은 의뢰가 있다 (%s)" % active["from"]
		if not done():
			return "아직 못 끝냈다. 포기하려면 Shift+J"
		var pay := roundi(active["reward"] * player.perk_f("bounty", 1.0))
		player.money += pay
		t.reputation = minf(100.0, t.reputation + 12.0)
		player.gain_tree_xp("trade", 20.0)
		player.gain_tree_xp("might", 10.0)
		player.gain_tree_xp("gun", 10.0)
		active = {}
		finished += 1
		return "의뢰 완료! %d원을 받았다 (평판 +12)" % pay
	var o := offer_of(t)
	if o.is_empty() or o.get("taken", false):
		return "오늘은 더 맡길 일이 없다고 한다. 내일 아침에 다시 물어보자"
	active = o.duplicate()
	active["due"] = cycle.day + DAYS
	o["taken"] = true
	return "의뢰를 맡았다. 어디인지는 오른쪽 위와 전체 지도(N)에 나온다"


func give_up(t: Trader) -> String:
	if not _is_from(t):
		return ""
	active = {}
	t.reputation = maxf(0.0, t.reputation - FAIL_REP * 0.5)
	return "의뢰를 포기했다 (평판 -%d)" % int(FAIL_REP * 0.5)


## 좀비가 쓰러질 때마다 불려요 (zombie.gd). 부탁받은 구역과 바로 옆 구역까지 쳐줘요.
func on_kill(pos: Vector2) -> void:
	if active.is_empty() or active["kind"] != "clear" or done():
		return
	var d := world.sector_key(world.cell_of(pos)) - target()
	if maxi(absi(d.x), absi(d.y)) > 1:
		return
	active["have"] += 1
	if done():
		notice.emit("부탁받은 만큼 정리했다. %s에 돌아가서 보고하자" % active["from"])


## 야영지 약탈자가 쓰러질 때마다 불려요 (raider.gd).
func on_camp_kill() -> void:
	if active.is_empty() or active["kind"] != "camp" or done():
		return
	active["have"] += 1
	if done():
		notice.emit("야영지를 소탕했다. %s에 돌아가서 보고하자" % active["from"])


func _process(delta: float) -> void:
	_tick -= delta
	if _tick > 0.0:
		return
	_tick = 0.5
	_camp = _camp.filter(func(r: Variant) -> bool: return is_instance_valid(r) and not r.is_queued_for_deletion())
	if active.is_empty() or active["kind"] != "camp":
		# 의뢰를 포기했거나 기한이 지났으면 멀리 있을 때 떠나요.
		for r: Raider in _camp:
			if r.position.distance_to(player.position) > 900.0:
				r.queue_free()
		return
	if done() or not _camp.is_empty() or player.dead or not world.is_loaded(target()):
		return
	if not _pick_camp() or player.position.distance_to(world.center_of(camp_cell())) > CAMP_SEEN:
		return
	# 멀어졌다 돌아오거나 이어서 시작하면, 남은 수만큼만 다시 나타나요.
	var tier := world.tier_of(camp_cell())
	for i in active["need"] - active["have"]:
		var r := Raider.new()
		r.world = world
		r.player = player
		r.camp = world.center_of(camp_cell())
		r.position = r.camp
		for t in 30:
			var at := r.camp + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(50.0, 120.0)
			if world.can_stand(at, Raider.RADIUS, 0) and world.reach_clear(r.camp, at):
				r.position = at
				break
		var roll := _rng.randf()
		r.weapon = "gun" if roll < 0.15 + tier * 0.35 else ("blade" if roll < 0.6 else "")
		raiders.add_child(r)
		_camp.append(r)


## 야영지를 차릴 빈터를 골라요 (구역이 올라와야 알 수 있어서, 처음 가까이 갔을 때). 없으면 false
func _pick_camp() -> bool:
	if active["cx"] >= 0:
		return true
	for i in 60:
		var c := world.random_open_in(target(), _rng, false)
		if c.x < 0 or world.zone_of(c) >= 0:
			continue
		var clear := true
		for dy in range(-1, 2):
			for dx in range(-1, 2):
				if not world.is_open(c + Vector2i(dx, dy)):
					clear = false
		if clear or i > 40:
			active["cx"] = c.x
			active["cy"] = c.y
			return true
	return false


func camp_cell() -> Vector2i:
	return Vector2i(active["cx"], active["cy"])


## 화면에 모닥불을 그릴 자리. 야영지 의뢰 중이 아니면 INF
func fire_at() -> Vector2:
	if active.is_empty() or active["kind"] != "camp" or active["cx"] < 0:
		return Vector2.INF
	return world.center_of(camp_cell())


## 상자나 가구를 뒤질 때마다 불려요 (player.gd).
func on_search(pos: Vector2) -> void:
	if active.is_empty() or active["kind"] != "fetch" or done() or world.sector_key(world.cell_of(pos)) != target():
		return
	active["tries"] += 1
	if _rng.randf() < FIND_CHANCE or active["tries"] >= FIND_SURE:
		active["have"] = 1
		notice.emit("%s을(를) 찾았다! %s에 가져다주자" % [active["thing"], active["from"]])


## 아침마다: 새 의뢰가 나오고, 기한이 지난 의뢰는 실패해요.
func on_new_day(traders: Dictionary) -> void:
	offers.clear()
	if active.is_empty() or cycle.day <= active["due"]:
		return
	var cell := Vector2i(active["tx"], active["ty"])
	if traders.has(cell):
		traders[cell].reputation = maxf(0.0, traders[cell].reputation - FAIL_REP)
	notice.emit("의뢰 기한이 지났다. %s의 평판이 떨어졌다" % active["from"])
	active = {}


## 의뢰 장소가 있는 구역
func target() -> Vector2i:
	return Vector2i(active["x"], active["y"])


## 지금 가야 할 칸: 일할 곳, 끝냈으면 맡긴 상인
func goal_cell() -> Vector2i:
	if not done() and active["kind"] == "camp" and active["cx"] >= 0:
		return camp_cell()
	return Vector2i(active["tx"], active["ty"]) if done() else target() * Region.S + Vector2i(32, 32)


func _what(b: Dictionary) -> String:
	if b["kind"] == "camp":
		return "%s의 약탈자 %d명 소탕" % [b["place"], b["need"]]
	return "%s에서 %s 찾아 오기" % [b["place"], b["thing"]] if b["kind"] == "fetch" else "%s의 좀비 %d마리 정리" % [b["place"], b["need"]]


## 화면 오른쪽 위에 보이는 한 줄
func note() -> String:
	if active.is_empty():
		return ""
	var to := Vector2(goal_cell() - world.cell_of(player.position))
	var way := ""
	if not done() and active["kind"] != "camp" and world.sector_key(world.cell_of(player.position)) == target():
		way = "여기다"
	else:
		# 화면은 45도 돌아가 있어서, 화면에서 보이는 방향으로 바꿔서 알려줘요.
		var turn := posmod(roundi(Vector2(to.x - to.y, (to.x + to.y) * 0.5).angle() / (PI / 4.0)), 8)
		way = "%s %dm" % [ARROWS[turn], int(to.length())]
	if done():
		return "의뢰: %s에 보고하기   %s" % [active["from"], way]
	var count := "" if active["kind"] == "fetch" else "  %d / %d" % [active["have"], active["need"]]
	return "의뢰: %s%s   %s   (%s까지)" % [_what(active), count, way, DayCycle.short_date(active["due"])]


## 상인 창에 덧붙는 글
func menu_lines(t: Trader) -> String:
	if world.plan == null:
		return ""
	if not active.is_empty():
		if not _is_from(t):
			return "[ 용병 의뢰 ]  %s에서 맡은 일을 하는 중이다" % active["from"]
		return "[ 용병 의뢰 ]  %s\n  J   %s" % [_what(active), "보고하고 %d원 받기" % active["reward"] if done() else "아직 하는 중 (Shift+J: 포기)"]
	var o := offer_of(t)
	if o.is_empty() or o.get("taken", false):
		return "[ 용병 의뢰 ]  오늘은 맡길 일이 없다"
	return "[ 용병 의뢰 ]  %s\n  J   맡기 → 보상 %d원   (%d일 안에)" % [_what(o), o["reward"], DAYS]


func to_save() -> Dictionary:
	return {"finished": finished, "active": active, "offers": offers.keys().map(func(c: Vector2i) -> Array: return [c.x, c.y, offers[c]])}


func from_save(d: Dictionary) -> void:
	active = _fix(d.get("active", {}))
	if not active.is_empty() and not active.has("cx"):
		active["cx"] = -1   # 야영지가 생기기 전의 저장
		active["cy"] = -1
	for r: Variant in _camp:
		if is_instance_valid(r):
			r.queue_free()
	_camp.clear()
	finished = int(d.get("finished", 0))
	offers.clear()
	for o: Array in d.get("offers", []):
		offers[Vector2i(int(o[0]), int(o[1]))] = _fix(o[2])


## JSON을 거치면 수가 전부 소수가 되어서 도로 정수로 바꿔요.
func _fix(d: Dictionary) -> Dictionary:
	var out := {}
	for k: String in d:
		out[k] = int(d[k]) if d[k] is float else d[k]
	return out
