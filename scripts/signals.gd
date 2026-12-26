class_name Signals
extends CanvasLayer
## 멀리서 보이고 들리는 것. 화면 끝에, 그것이 있는 쪽으로 떠요:
##   낮에는 요새와 소굴과 야영지의 연기, 무너진 곳의 검은 연기. 밤에는 불빛. 가끔 먼 총소리
## 안개와 비에 가리고, 높은 데 올라가면 더 멀리까지 보여요. 어디라고 글로 알려 주지는 않아요.

const FROM := 1250.0              # 이보다 가까우면 직접 보여요
const REACH := 12500.0            # 이보다 멀면 안 보여요
const HIGH := 1.7                 # 옥상에서는 이만큼 더 멀리
const MOST := 5
const SHOTS := [55.0, 170.0]      # 먼 총소리 사이 (초)

var main: Node
var world: WorldMap
var player: Player
var forts: Forts
var people: People
var seen: Array = []              # 지금 보이는 것 {"at", "kind", "k"(짙기), "id"}
var _fade := {}                   # id → 지금 짙기
var _tick := 0.0
var _next := 70.0
var _paper: Control
var _puff: Texture2D


func _ready() -> void:
	layer = 1
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	g.colors = PackedColorArray([Color(1, 1, 1, 0.8), Color(1, 1, 1, 0.36), Color(1, 1, 1, 0)])
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	t.width = 64
	t.height = 64
	_puff = t
	_paper = Control.new()
	_paper.set_anchors_preset(Control.PRESET_FULL_RECT)
	_paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_paper.draw.connect(_paint)
	add_child(_paper)


## 멀리서 티가 나는 곳들: [자리, 종류, 세기]
func sources() -> Array:
	var out := []
	if world.plan == null or not Era.traced():
		return out
	var here := world.sector_key(world.cell_of(player.position))
	for key: Vector2i in world.plan.sites:
		if key.y < 0 or Traces._cheb(key, here) > 7:
			continue
		var id: String = world.plan.sites[key]
		if id.begins_with("fort_"):
			var f := forts.of(key)
			if forts.alive(key):
				out.append([forts.gate_at(key), "smoke", 0.55 + 0.15 * int(f["size"])])
				if id != "fort_faith" and f["power"] > 15.0:     # 기도원은 밤에 불을 안 켜요
					out.append([forts.gate_at(key), "glow", 0.6 + 0.13 * int(f["size"])])
			elif main.cycle.day - int(f["fallen"]) <= 1:
				out.append([forts.gate_at(key), "black", 1.0])
		elif id == "lair":
			if int(people.of(key)["cleared"]) == 0:
				var at := world.center_of(Traces.lair_plan(world.plan, key)["mid"])
				out.append([at, "dirty", 0.6])
				out.append([at, "glow", 0.75])
		elif id == "haven":
			out.append([world.center_of(Traces.haven_plan(key)["door"]), "smoke", 0.4])
	if main.midway.powered():                   # 불을 켠 놀이동산은 도시 어디서나 보여요
		out.append([main.midway.beacon(), "glow", 1.0])
	for a: Dictionary in world.plan.ashes:      # 아직도 타는 마을
		if Era.id != "later" and Traces._cheb(Vector2i(a["x"], a["y"]), here) <= 11:
			var at := world.center_of(Vector2i(a["x"], a["y"]) * 64 + Vector2i(32, 32))
			out.append([at, "black", 0.8])
			out.append([at, "glow", 1.0])
	for e: Dictionary in main.events.live:
		if e["step"] >= 2 and e["kind"] == "crash":
			out.append([WorldEvents.spot(e), "black", 0.9])
		elif e["step"] >= 2 and e["kind"] == "camp":
			out.append([WorldEvents.spot(e), "smoke", 0.45])
			out.append([WorldEvents.spot(e), "glow", 0.5])
	return out


## 지금 이 자리에서 얼마나 또렷한지 (0이면 안 보임)
func clear_at(at: Vector2, kind: String) -> float:
	var d := at.distance_to(player.position)
	var reach := REACH * (HIGH if player.level > 1 else 1.0)
	if d < FROM or d > reach:
		return 0.0
	var k := 1.0 - (d - FROM) / (reach - FROM)
	var dark := world.darkness
	k *= dark if kind == "glow" else 1.0 - dark
	return k * (1.0 - 0.85 * world.fog) * (1.0 - 0.6 * world.rain)


func _process(delta: float) -> void:
	_tick -= delta
	if _tick <= 0.0:
		_tick = 1.5
		look()
	var alive := {}
	for s: Dictionary in seen:
		alive[s["id"]] = true
		_fade[s["id"]] = move_toward(_fade.get(s["id"], 0.0), s["k"], delta * 0.25)
	for id: String in _fade.keys():
		if not alive.has(id):
			_fade.erase(id)
	_paper.visible = not seen.is_empty()
	if _paper.visible:
		_paper.queue_redraw()
	_next -= delta
	if _next <= 0.0:
		_next = randf_range(SHOTS[0], SHOTS[1]) * (0.7 if world.darkness > 0.5 else 1.0)
		if not player.asleep and not player.dead:
			far_shots()


func look() -> void:
	seen.clear()
	if player.dead or player.asleep or player.away or (player.level == 0 and world.is_indoor(world.cell_of(player.position))) or world.floors.now > 0:
		return
	for s: Array in sources():
		var k: float = s[2] * clear_at(s[0], s[1])
		if k > 0.04:
			seen.append({"at": s[0], "kind": s[1], "k": k, "id": "%s%d,%d" % [s[1], int(s[0].x), int(s[0].y)]})
	seen.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["k"] > b["k"])
	seen = seen.slice(0, MOST)


## 먼 곳의 총소리. 요새나 소굴 가운데 하나에서 나요
func far_shots() -> bool:
	var list := sources().filter(func(s: Array) -> bool: return s[1] in ["smoke", "dirty"] and s[0].distance_to(player.position) > FROM)
	if list.is_empty():
		return false
	var at: Vector2 = list[randi() % list.size()][0]
	var db := -13.0 - 15.0 * clampf(at.distance_to(player.position) / 22000.0, 0.0, 1.0) - (6.0 if player.sheltered() else 0.0)
	var t := 0.0
	for i in 1 + randi() % 5:
		get_tree().create_timer(t).timeout.connect(func() -> void: Sfx.play_toward("gunshot", at, db, randf_range(0.6, 0.72)))
		t += [0.18, 0.4, 0.9, 2.2][randi() % 4]
	return true


## 화면에서 그쪽 끝의 자리
func edge(at: Vector2, size: Vector2) -> Vector2:
	var v := at - player.position
	var dir := Vector2(v.x - v.y, (v.x + v.y) * 0.5).normalized()
	var half := size * 0.5 - Vector2(26, 10)
	var k := minf(half.x / maxf(0.001, absf(dir.x)), half.y / maxf(0.001, absf(dir.y)))
	return size * 0.5 + dir * k


func _paint() -> void:
	var size := _paper.size
	var now := Time.get_ticks_msec() / 1000.0
	for s: Dictionary in seen:
		var k: float = _fade.get(s["id"], 0.0)
		if k <= 0.01:
			continue
		var at := edge(s["at"], size)
		var salt := float(absi(String(s["id"]).hash()) % 100)
		if s["kind"] == "glow":
			var r := 150.0 + 90.0 * k
			var a := k * (0.42 + 0.05 * sin(now * 5.0 + salt) + 0.03 * sin(now * 13.0 + salt))
			_paper.draw_texture_rect(_puff, Rect2(at - Vector2(r, r * 0.6), Vector2(r * 2.0, r * 1.2)), false, Color(1.0, 0.55, 0.22, a))
			continue
		# 밑은 가늘고 위로 갈수록 퍼지며 바람에 눕는 연기 기둥
		at.y = maxf(at.y, 250.0)
		var lean := 110.0 if at.x < size.x * 0.5 else -110.0     # 뿌리는 화면 끝에, 위쪽은 안으로 누워요
		var col: Color = {"black": Color(0.09, 0.08, 0.08), "dirty": Color(0.36, 0.32, 0.27)}.get(s["kind"], Color(0.82, 0.82, 0.8))
		var thick := 1.5 if s["kind"] == "black" else 1.0
		for i in 22:
			var u := fposmod(i / 22.0 + now * 0.035 + salt * 0.01, 1.0)
			var r := (13.0 + 48.0 * u) * thick * (0.75 + 0.5 * k)
			var p := at + Vector2(sin(u * 5.0 + salt + now * 0.25) * 12.0 * u + lean * u * u, -240.0 * u)
			col.a = minf(1.0, (0.25 + k) * 0.8 * thick) * smoothstep(0.0, 0.1, u) * (1.0 - u)
			_paper.draw_texture_rect(_puff, Rect2(p - Vector2(r, r), Vector2(r, r) * 2.0), false, col)
