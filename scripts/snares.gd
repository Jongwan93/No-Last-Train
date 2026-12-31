class_name Snares
extends RefCounted
## 땅에 설치하는 것: 함정(깡통 줄, 철조망 줄, 대못 구덩이)과 길을 막는 것(모래주머니, 말뚝 방책, 콘크리트 방벽, 쇠 고슴도치, 전기 철조망).
## 짓기 창(B)의 "함정"과 "터렛과 방책" 쪽에서 골라요. wall이 있는 것은 바리케이드 칸(B)이 되어 걸어서는 못 지나가고, 남은 힘은 world.barricade_hp에 있어요.
## world.snares: 칸 → {"k": 갈래, "hp": 남은 힘 (구덩이는 더 빠질 수 있는 수), "rot": 줄이 걸친 쪽}. 저장은 carpentry.gd가 벽과 같이 해요.
## 사람도, 약탈자도, 짐승도, 차도 걸려요. 제가 친 줄에 제가 걸리기도 해요

const KINDS := {"cans": {"name": "깡통 줄", "hp": 14.0}, "wire": {"name": "철조망 줄", "hp": 90.0}, "pit": {"name": "대못 구덩이", "hp": 4.0},
	"sand": {"name": "모래주머니", "hp": 340.0, "wall": true, "art": "h_sand"}, "stakes": {"name": "말뚝 방책", "hp": 190.0, "wall": true, "art": "h_stakes"}, "slab": {"name": "콘크리트 방벽", "hp": 1200.0, "wall": true, "art": "h_slab"},
	"hedge": {"name": "쇠 고슴도치", "hp": 600.0, "art": "h_hedge"}, "volt": {"name": "전기 철조망", "hp": 170.0, "art": "h_volt"}}
const ALL: Array[Dictionary] = [
	{"id": "s:cans", "name": "깡통 줄", "cost": {"wire": 1, "scrap": 1}, "zone": false, "desc": "무엇이든 걸리면 요란하게 울린다. 자다가도 깬다"},
	{"id": "s:wire", "name": "철조망 줄", "cost": {"barbwire": 2, "plank": 1}, "zone": false, "desc": "걸린 놈은 찢기고 굼떠진다. 자꾸 걸리면 끊어진다"},
	{"id": "s:pit", "name": "대못 구덩이", "cost": {"spike": 4, "plank": 1}, "zone": false, "desc": "맨땅을 삽으로 파고 대못 박은 널을 깐다. 넷이 빠지면 메워진다"},
	{"id": "s:sand", "name": "모래주머니", "cost": {"sand": 5, "rope": 1}, "zone": false, "cat": "guard", "desc": "허리까지 쌓아 길을 막는다. 그 너머로 쏠 수 있다"},
	{"id": "s:stakes", "name": "말뚝 방책", "cost": {"log": 2, "rope": 1, "spike": 2}, "zone": false, "cat": "guard", "desc": "두드리는 놈이 제 몸을 찌른다"},
	{"id": "s:slab", "name": "콘크리트 방벽", "cost": {"mortar": 4, "rebar": 2}, "zone": false, "cat": "guard", "desc": "차도 떼도 막는다. 밤새 두드려도 버틴다"},
	{"id": "s:hedge", "name": "쇠 고슴도치", "cost": {"steel": 2, "weldrod": 2}, "zone": false, "cat": "guard", "desc": "쇠막대 셋을 엇갈려 붙인다. 차는 못 지나가고 사람은 비집고 지나간다"},
	{"id": "s:volt", "name": "전기 철조망", "cost": {"wire": 4, "part": 2, "plank": 1}, "zone": false, "cat": "guard", "desc": "전기가 들어오면 닿는 놈을 태우고 굳힌다. 나도 닿으면 안 된다"},
]
const SECS := {"cans": 5.0, "wire": 8.0, "pit": 18.0, "sand": 12.0, "stakes": 11.0, "slab": 20.0, "hedge": 12.0, "volt": 10.0}
const BACK := {"cans": {"wire": 1}, "wire": {"barbwire": 1}, "pit": {"spike": 2}, "sand": {"sand": 4}, "stakes": {"log": 1, "spike": 1}, "slab": {"rebar": 1}, "hedge": {"steel": 1}, "volt": {"wire": 2, "part": 1}}      # 걷으면 돌려받는 것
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
	if KINDS[kind].has("art"):
		if Sentry._roofed(w, at):
			return "지붕이 없는 바깥에 놓아야 한다"
		if kind == "hedge" and not Bench.has_tool(p, "welder"):
			return "용접기가 있어야 한다"
		for group: String in ["zombies", "raiders", "residents", "animals"]:
			for n: Node2D in p.get_tree().get_nodes_in_group(group):
				if w.cell_of(n.position) == at:
					return "비켜서야 놓을 수 있다"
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
		put(w, at, kind, 0 if p.facing.y != 0 else 1, p.perk_f("barricade_hp", 1.0))
		w.make_noise(p.position, 160.0 if kind == "pit" else 80.0)
		p.gain_tree_xp("engineer", 6.0), {"pit": "write", "slab": "hammer", "stakes": "hammer", "hedge": "crackle", "sand": "land"}.get(kind, "squeak"))


static func put(w: WorldMap, at: Vector2i, kind: String, rot: int, k := 1.0) -> void:
	if wall(kind):
		if not w.place_barricade(at):
			return
		w.barricade_hp[at] = KINDS[kind]["hp"] * k
	w.snares[at] = {"k": kind, "hp": KINDS[kind]["hp"], "rot": rot}
	w.touch(at)


## 길을 아주 막는 것인지
static func wall(kind: String) -> bool:
	return KINDS.get(kind, {}).has("wall")


## 이 칸의 바리케이드가 멀쩡할 때의 힘
static func full(w: WorldMap, at: Vector2i) -> float:
	var s: Dictionary = w.snares.get(at, {})
	return KINDS[s["k"]]["hp"] if not s.is_empty() and wall(s["k"]) else WorldMap.BARRICADE_HP


## 지금 전기가 흐르는 줄인지
static func live(w: WorldMap, at: Vector2i) -> bool:
	return w.snares.get(at, {}).get("k", "") == "volt" and w.power_at(at)


## 남은 힘의 비율
static func left(w: WorldMap, at: Vector2i) -> float:
	var s: Dictionary = w.snares[at]
	return clampf((w.barricade_hp.get(at, 0.0) if wall(s["k"]) else float(s["hp"])) / KINDS[s["k"]]["hp"], 0.0, 1.0)


## 상한 것을 손봐요. 메워진 구덩이는 도로 파내요
static func _mend(p: Player, at: Vector2i, kind: String) -> void:
	var s: Dictionary = p.world.snares[at]
	var cost: Dictionary = {"cans": {}, "wire": {"barbwire": 1}, "pit": {"spike": 1}, "sand": {"sand": 2}, "stakes": {"plank": 1}, "slab": {"mortar": 1}, "hedge": {"scrap": 2}, "volt": {"wire": 1}}[kind]
	if left(p.world, at) >= 1.0:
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
				if wall(kind):
					p.world.barricade_hp[at] = KINDS[kind]["hp"] * p.perk_f("barricade_hp", 1.0)
				p.world.touch(at)
				p.message.emit("구덩이를 비웠다" if kind == "pit" else ("다시 단단해졌다" if wall(kind) or kind == "hedge" else "다시 팽팽하게 맸다")), "write" if kind == "pit" else "squeak")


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
		var good: bool = left(p.world, at) > 0.3 if KINDS[s["k"]].has("art") else s["hp"] > 0.0
		drop(p.world, at)
		if good:
			for item: String in BACK[s["k"]]:
				p.add_item(item, BACK[s["k"]][item])
		p.message.emit("%s 걷었다" % Items.ko(KINDS[s["k"]]["name"], "을를") if s["k"] != "pit" else "구덩이를 메웠다"), "squeak")
	return true


static func drop(w: WorldMap, at: Vector2i) -> void:
	w.snares.erase(at)
	if w.tile_at(at) == "B":
		w.remove_barricade(at)
	w.touch(at)


# ---------------------------------------------------------------- 걸리기

## 이 자리에서 걸음이 얼마나 느려지는지
static func drag(w: WorldMap, pos: Vector2) -> float:
	match w.snares.get(w.cell_of(pos), {}).get("k", ""):
		"wire": return 0.35
		"pit": return 0.6
		"hedge": return 0.65
		"volt": return 0.5
	return 1.0


## 좀비가 막아선 것을 두드린 다음: 말뚝에는 제가 찔려요
static func struck(w: WorldMap, z: Zombie, at: Vector2i) -> void:
	if w.snares.get(at, {}).get("k", "") == "stakes":
		Sfx.play("hit", z.position, -5.0)
		z.hurt(13.0, w.center_of(at), false)


static func _shock(w: WorldMap, who: Node2D, at: Vector2i) -> void:
	Sfx.play("zap", w.center_of(at), -2.0, randf_range(0.9, 1.15))
	w.make_noise(w.center_of(at), 130.0)
	who.get_tree().call_group("fx_view", "burst", who.position, 0.35, Color("cfe6ff"), 7)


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
		"volt":
			if not live(w, at) or Time.get_ticks_msec() < int(who.get_meta("torn", 0)):
				return
			who.set_meta("torn", Time.get_ticks_msec() + int(1500.0 / maxf(0.1, Engine.time_scale)))
			_shock(w, who, at)
			wear(w, at, 9.0 if heavy else 3.0)
			who.set("stun", 0.7 if heavy else 2.0)
			who.call("hurt", 24.0, who.position, false)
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
		"volt":
			if live(w, at) and Time.get_ticks_msec() >= int(p.get_meta("torn", 0)):
				p.set_meta("torn", Time.get_ticks_msec() + 1500)
				_shock(w, p, at)
				p.hurt(17.0, ["l_shin", "r_shin", "l_hand", "r_hand"][randi() % 4], true, "volt")
				p.message.emit("온몸이 찌릿하다. 전기가 흐르는 줄이다")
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
		"volt", "hedge":
			Sfx.play("snap" if s["k"] == "volt" else "clang", car.position)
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
			if wall(w.snares[c]["k"]):
				continue                   # blast.gd가 바리케이드처럼 부숴요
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
	if KINDS[s["k"]].has("art"):
		_draw_block(v, cell, s, at)
	elif ground:
		v._prop_art("o_pit/0" if s["hp"] > 0.0 else "o_pitfull/0", at)
	else:
		v._prop_art("o_%s/%d" % [s["k"], s["rot"]], at, Color.WHITE if s["hp"] > KINDS[s["k"]]["hp"] * 0.35 else Color(0.8, 0.72, 0.66))


## 모래주머니와 방벽이 이어지는 쪽: [x로, y로]
static func _along(w: WorldMap, cell: Vector2i) -> Array:
	var along := [false, false]
	for d: Vector2i in WorldMap.DIRS:
		var next := cell + d
		if w.snares.get(next, {}).get("k", "") in ["sand", "slab"] or w.tile_at(next) in ["#", "H"]:
			along[0 if d.x != 0 else 1] = true
	return along


## 해가 땅에 눕히는 그림자. lean = 1픽셀 솟은 것이 가는 자리 (sunshine.gd)
static func cast(v: IsoView, m: IsoView.Mesh2, cell: Vector2i, lean: Vector2) -> void:
	var s: Dictionary = v.world.snares[cell]
	var at := v._iso_t(cell.x + 0.5, cell.y + 0.5)
	if s["k"] == "hedge" and Art.has("h_hedge/0"):
		Sunshine.lay(m, Art.at("h_hedge/0"), at, lean, Color.BLACK)
	if not s["k"] in ["sand", "slab"]:
		return                             # 말뚝과 철조망은 성겨서 그림자가 거의 없어요
	var up := lean * (22.0 if s["k"] == "sand" else 34.0)
	var along := _along(v.world, cell)
	if not along[0] and not along[1]:
		along[int(s["rot"]) % 2] = true
	for i in 2:
		if along[i]:
			var side := v._iso_t(cell.x + 1.0, cell.y + 0.5) - at if i == 0 else v._iso_t(cell.x + 0.5, cell.y + 1.0) - at
			m.poly(PackedVector2Array([at - side, at + side, at + side + up, at - side + up]), Color.BLACK)


## 길을 막는 것. 옆 칸에 막아선 것이 있으면 그쪽으로 이어 붙어요
static func _draw_block(v: IsoView, cell: Vector2i, s: Dictionary, at: Vector2) -> void:
	var w := v.world
	var id: String = KINDS[s["k"]]["art"]
	var k := left(w, cell)
	var tone := Color.WHITE.lerp(Color(0.66, 0.6, 0.56), clampf((0.75 - k) * 1.6, 0.0, 1.0))
	if s["k"] == "hedge":
		v._prop_art(id + "/0", at, tone)
		return
	var turn: int = s["rot"]
	if s["k"] in ["sand", "slab"]:
		var along := _along(w, cell)
		if along[0] and along[1]:
			v._prop_art(id + "x/0", at, tone)
			return
		if along[0] or along[1]:
			turn = 0 if along[0] else 1
	v._prop_art("%s/%d" % [id, turn], at, tone)
	if s["k"] == "volt" and live(w, cell):
		var tick := int(v._time * 11.0) + cell.x * 7 + cell.y * 13
		if Region._hash(tick, cell.x) % 9 == 0:            # 애자 사이로 튀는 불꽃
			var side := Vector2(16, 8) if turn == 0 else Vector2(16, -8)
			var q := at + side * (float(Region._hash(tick, 3) % 100) / 60.0 - 0.83) - Vector2(0, 10.0 + 11.0 * float(Region._hash(tick, 5) % 4))
			for i in 3:
				v._m.line(q, q + Vector2(float(Region._hash(tick, i) % 13) - 6.0, float(Region._hash(tick, i + 7) % 11) - 5.0), Color(0.82, 0.92, 1.0, 0.95), 1.4)
			v._m.circle(q, 6.0, Color(0.6, 0.8, 1.0, 0.22))
