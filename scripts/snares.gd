class_name Snares
extends RefCounted
## 땅에 설치하는 함정: 깡통 줄, 철조망 줄, 대못 구덩이. 짓기 창(B)의 "함정" 쪽에서 골라요.
## world.snares: 칸 → {"k": 갈래, "hp": 남은 힘 (구덩이는 더 빠질 수 있는 수), "rot": 줄이 걸친 쪽}. 저장은 carpentry.gd가 벽과 같이 해요.
## 사람도, 약탈자도, 짐승도, 차도 걸려요. 제가 친 줄에 제가 걸리기도 해요

const KINDS := {"cans": {"name": "깡통 줄", "hp": 14.0}, "wire": {"name": "철조망 줄", "hp": 90.0}, "pit": {"name": "대못 구덩이", "hp": 4.0}}
const ALL: Array[Dictionary] = [
	{"id": "s:cans", "name": "깡통 줄", "cost": {"wire": 1, "scrap": 1}, "zone": false, "desc": "무엇이든 걸리면 요란하게 울린다. 자다가도 깬다"},
	{"id": "s:wire", "name": "철조망 줄", "cost": {"barbwire": 2, "plank": 1}, "zone": false, "desc": "걸린 놈은 찢기고 굼떠진다. 자꾸 걸리면 끊어진다"},
	{"id": "s:pit", "name": "대못 구덩이", "cost": {"spike": 4, "plank": 1}, "zone": false, "desc": "맨땅을 삽으로 파고 대못 박은 널을 깐다. 넷이 빠지면 메워진다"},
]
const SECS := {"cans": 5.0, "wire": 8.0, "pit": 18.0}
const BACK := {"cans": {"wire": 1}, "wire": {"barbwire": 1}, "pit": {"spike": 2}}      # 걷으면 돌려받는 것
const HOLE := 17.0                # 구덩이의 반지름 (픽셀)
const HEARD := 1500.0             # 깡통 소리가 나한테 들리는 거리
const NONE := Vector2i(-1, -1)


# ---------------------------------------------------------------- 놓고 걷기

static func why_not(p: Player, kind: String) -> String:
	var w := p.world
	var here := w.cell_of(p.position)
	var at := here + p.facing
	if p.level > 0 or w.floors.now > 0 or here.y < 0 or not w.inside(at) or w.is_settlement(at):
		return "여기에는 설치할 수 없다"
	if w.barred(here, p.facing):
		return "벽 너머에는 설치할 수 없다"
	if w.snares.has(at) or w.traps.has(at):
		return "이미 함정이 있다"
	if not w.is_open(at) and w.tile_at(at) != "f" or w.things_on(at) or w.parked.has(at) or w.facilities.has(at) or w.deck_at(at) > 0 or w.depth_at(w.center_of(at)) > 0.1:
		return "여기에는 설치할 수 없다"
	if kind == "pit":
		if not ",:".contains(w.tile_at(at)) or w.slabs.has(at):
			return "풀밭이나 흙바닥이어야 팔 수 있다"
		if not p.weapons.has("shovel"):
			return "삽이 있어야 한다"
	return ""


static func build(p: Player, item: Dictionary) -> void:
	var kind := String(item["id"]).trim_prefix("s:")
	var w := p.world
	if p.busy_hands():
		return
	var at := w.cell_of(p.position) + p.facing
	if w.snares.get(at, {}).get("k", "") == kind and not w.barred(w.cell_of(p.position), p.facing):
		_mend(p, at, kind)
		return
	var why := why_not(p, kind)
	if why == "" and not Masonry.can(p, item["cost"]):
		why = "재료가 모자란다 (%s 필요)" % p.cost_text(item["cost"])
	if why != "":
		p.message.emit(why)
		return
	p.begin_chore(SECS[kind] * p.perk_f("build_time", 1.0), func() -> void:
		if why_not(p, kind) != "" or w.cell_of(p.position) + p.facing != at or not Masonry.can(p, item["cost"]):
			p.message.emit("자리에서 벗어났다")
			return
		Masonry.pay(p, item["cost"])
		put(w, at, kind, 0 if p.facing.y != 0 else 1)
		w.make_noise(p.position, 160.0 if kind == "pit" else 80.0)
		p.gain_tree_xp("engineer", 6.0), "write" if kind == "pit" else "squeak")


static func put(w: WorldMap, at: Vector2i, kind: String, rot: int) -> void:
	w.snares[at] = {"k": kind, "hp": KINDS[kind]["hp"], "rot": rot}
	w.touch(at)


## 상한 것을 손봐요. 메워진 구덩이는 도로 파내요
static func _mend(p: Player, at: Vector2i, kind: String) -> void:
	var s: Dictionary = p.world.snares[at]
	var cost: Dictionary = {"cans": {}, "wire": {"barbwire": 1}, "pit": {"spike": 1}}[kind]
	if s["hp"] >= KINDS[kind]["hp"]:
		p.message.emit("아직 멀쩡하다")
	elif kind == "pit" and not p.weapons.has("shovel"):
		p.message.emit("삽이 있어야 한다")
	elif not Masonry.can(p, cost):
		p.message.emit("재료가 모자란다 (%s 필요)" % p.cost_text(cost))
	else:
		p.begin_chore(SECS[kind] * 0.6, func() -> void:
			if p.world.snares.has(at) and Masonry.can(p, cost):
				Masonry.pay(p, cost)
				p.world.snares[at]["hp"] = KINDS[kind]["hp"]
				p.world.touch(at)
				p.message.emit("구덩이를 비웠다" if kind == "pit" else "다시 팽팽하게 맸다"), "write" if kind == "pit" else "squeak")


## 앞 칸이나 발밑의 함정
static func near(p: Player) -> Vector2i:
	if p.world.snares.is_empty() or p.level > 0 or p.world.floors.now > 0:
		return NONE
	var here := p.world.cell_of(p.position)
	if p.world.snares.has(here + p.facing) and not p.world.barred(here, p.facing):
		return here + p.facing
	return here if p.world.snares.has(here) else NONE


static func take(p: Player) -> bool:
	var at := near(p)
	if at == NONE or p.busy_hands():
		return false
	p.begin_chore(4.0, func() -> void:
		if not p.world.snares.has(at):
			return
		var s: Dictionary = p.world.snares[at]
		drop(p.world, at)
		if s["hp"] > 0.0:
			for item: String in BACK[s["k"]]:
				p.add_item(item, BACK[s["k"]][item])
		p.message.emit("%s 걷었다" % Items.ko(KINDS[s["k"]]["name"], "을를") if s["k"] != "pit" else "구덩이를 메웠다"), "squeak")
	return true


static func drop(w: WorldMap, at: Vector2i) -> void:
	w.snares.erase(at)
	w.touch(at)


# ---------------------------------------------------------------- 걸리기

## 이 자리에서 걸음이 얼마나 느려지는지
static func drag(w: WorldMap, pos: Vector2) -> float:
	match w.snares.get(w.cell_of(pos), {}).get("k", ""):
		"wire": return 0.35
		"pit": return 0.6
	return 1.0


## 좀비, 약탈자, 짐승이 한 걸음 옮긴 뒤에 불러요. from = 옮기기 전의 자리
static func tread(w: WorldMap, who: Node2D, from: Vector2) -> void:
	var at := w.cell_of(who.position)
	var s: Dictionary = w.snares.get(at, {})
	if s.is_empty():
		if who.has_meta("pit"):
			who.remove_meta("pit")
		return
	var heavy: bool = who is Zombie and who.heavy()
	match String(s["k"]):
		"cans":
			if w.cell_of(from) != at:
				_ring(w, at, s, 5.0 if heavy else 1.0)
		"wire":
			if Time.get_ticks_msec() < int(who.get_meta("torn", 0)):
				return
			who.set_meta("torn", Time.get_ticks_msec() + int(700.0 / maxf(0.1, Engine.time_scale)))
			if who is Zombie:
				who.snag_t = maxf(who.snag_t, 0.9)
			Sfx.play("wire", who.position, -6.0)
			wear(w, at, 40.0 if heavy else 5.0)
			who.call("hurt", 7.0, who.position, false)
		"pit":
			if s["hp"] <= 0.0 or who.get_meta("pit", NONE) == at or who.position.distance_to(w.center_of(at)) > HOLE:
				return
			who.set_meta("pit", at)
			s["hp"] = maxf(0.0, s["hp"] - (4.0 if heavy else 1.0))
			w.touch(at)
			Sfx.play("trap", who.position)
			w.make_noise(who.position, 90.0)
			who.set("stun", 1.5 if heavy else 4.0)
			who.call("hurt", 95.0, who.position, false)


## 내가 걸었을 때
static func mine(p: Player, from: Vector2) -> void:
	var w := p.world
	var at := w.cell_of(p.position)
	var s: Dictionary = w.snares.get(at, {})
	if s.is_empty():
		if p.has_meta("pit"):
			p.remove_meta("pit")
		return
	match String(s["k"]):
		"cans":
			# 겨눈 채 살살 걸으면 넘어갈 수 있어요
			if w.cell_of(from) != at and not p.aiming:
				Sfx.play("cans", p.position, -4.0)
				w.make_noise(p.position, 200.0)
				p.message.emit("깡통 줄을 건드렸다")
		"wire":
			if Time.get_ticks_msec() >= int(p.get_meta("torn", 0)):
				p.set_meta("torn", Time.get_ticks_msec() + 1100)
				Sfx.play("wire", p.position, -4.0)
				p.hurt(4.0, ["l_shin", "r_shin"][randi() % 2], false, "wire")
		"pit":
			if s["hp"] > 0.0 and p.get_meta("pit", NONE) != at and p.position.distance_to(w.center_of(at)) < HOLE - 3.0:
				p.set_meta("pit", at)
				Sfx.play("trap", p.position)
				p.hurt(26.0, ["l_foot", "r_foot"][randi() % 2], false, "spike")
				p.message.emit("내가 판 구덩이에 빠졌다")


## 차가 깔고 지나갔을 때
static func crush(car: Vehicle) -> void:
	var w := car.world
	var at := w.cell_of(car.position)
	if not w.snares.has(at) or absf(car.speed) < 20.0:
		return
	var s: Dictionary = w.snares[at]
	match String(s["k"]):
		"cans":
			Sfx.play("cans", car.position)
			drop(w, at)
		"wire":
			Sfx.play("wire", car.position)
			if car.motor():
				car._wear("tires", 0.12 * Plating.tires(car))
			drop(w, at)
		"pit":
			if s["hp"] > 0.0:
				s["hp"] = 0.0
				w.touch(at)
				car.speed *= 0.3
				car.damage(24.0, "front")
				Sfx.play("bash", car.position)


static func wear(w: WorldMap, at: Vector2i, amount: float) -> void:
	var s: Dictionary = w.snares.get(at, {})
	if s.is_empty():
		return
	s["hp"] -= amount
	w.touch(at)
	if s["hp"] <= 0.0 and s["k"] != "pit":
		Sfx.play("snap", w.center_of(at))
		drop(w, at)


static func _ring(w: WorldMap, at: Vector2i, s: Dictionary, amount: float) -> void:
	if Time.get_ticks_msec() < int(s.get("rang", 0)):
		return
	s["rang"] = Time.get_ticks_msec() + 2500
	Sfx.play("cans", w.center_of(at), 4.0)
	w.make_noise(w.center_of(at), 170.0)
	w.rattled.emit(at)
	wear(w, at, amount)


## 폭발에 휩쓸렸을 때
static func blow(w: WorldMap, at: Vector2, r: float) -> void:
	for c: Vector2i in w.snares.keys():
		if w.center_of(c).distance_to(at) < r:
			if w.snares[c]["k"] == "pit":
				w.snares[c]["hp"] = 0.0
				w.touch(c)
			else:
				drop(w, c)


## 어느 쪽에서 났는지 (화면에서 보이는 방향)
static func toward(from: Vector2, to: Vector2) -> String:
	var d := to - from
	var on := Vector2(d.x - d.y, (d.x + d.y) * 0.5)
	return ["오른쪽", "오른쪽 아래", "아래쪽", "왼쪽 아래", "왼쪽", "왼쪽 위", "위쪽", "오른쪽 위"][posmod(roundi(on.angle() / (PI / 4.0)), 8)]


# ---------------------------------------------------------------- 저장과 그리기

static func write(w: WorldMap, s: Sector) -> Array:
	var out: Array = []
	for c: Vector2i in w.snares:
		if s.has(c):
			var one: Dictionary = w.snares[c]
			out.append([c.x, c.y, one["k"], one["hp"], one["rot"]])
	return out


static func read(a: Array) -> Dictionary:
	var out := {}
	for one: Array in a:
		if KINDS.has(one[2]):
			out[Vector2i(int(one[0]), int(one[1]))] = {"k": String(one[2]), "hp": float(one[3]), "rot": int(one[4])}
	return out


## 구덩이는 땅과 같이, 줄은 사람과 앞뒤를 맞춰서 그려요
static func draw(v: IsoView, cell: Vector2i, ground: bool) -> void:
	var s: Dictionary = v.world.snares[cell]
	if (s["k"] == "pit") != ground or not Art.ready():
		return
	var at := v._iso_t(cell.x + 0.5, cell.y + 0.5)
	if ground:
		v._prop_art("o_pit/0" if s["hp"] > 0.0 else "o_pitfull/0", at)
	else:
		v._prop_art("o_%s/%d" % [s["k"], s["rot"]], at, Color.WHITE if s["hp"] > KINDS[s["k"]]["hp"] * 0.35 else Color(0.8, 0.72, 0.66))
