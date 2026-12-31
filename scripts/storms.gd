class_name Storms
extends Node
## 계절의 재난. 여름에는 태풍이 지나가고 낮은 길부터 물에 잠겨요. 겨울에는 눈보라가 몰아치고 며칠 동안 눈이 쌓여 있어요.
## 언제 오는지는 날씨처럼 지도 씨앗과 날짜로 정해져요 (weather.gd의 flood_at, blizzard_at, drift_at). 저장할 것은 치운 문뿐이에요.
##   태풍    날아온 것에 다치고, 바리케이드가 헐거워지고, 간판이 떨어져 그 소리로 좀비가 몰려요. 전기가 이튿날까지 나가요
##   홍수    물이 깊으면 느리고, 젖고, 차가 서요. 배로 거리를 다닐 수 있어요. 물속에 누워 있는 놈이 있어요
##   눈보라  앞이 안 보이고 몸이 얼어요. 좀비는 눈에 묻혀 자요. 그친 뒤에는 문이 눈에 막히고, 발자국이 남아요
## 땅속에는 물도 추위도 안 들어와요. 지하철역이 제일 좋은 대피소예요.

const SPAN := 3                    # 물과 눈의 그림이 덮는 구역 수 (가로세로)
const STALL := 0.42                # 차가 서는 물 깊이 (0~1)
const TRAIL := 420                 # 눈에 남는 발자국 수

const CODE := "
shader_type canvas_item;
uniform sampler2D lows : filter_linear, repeat_disable;     // r = 땅의 높이, g = 하늘이 트였는지
uniform vec2 corner = vec2(0.0);                             // 그림의 왼쪽 위 칸이 놓인 자리
uniform float cells = 192.0;
uniform float flood = 0.0;
uniform float drift = 0.0;
uniform vec2 base = vec2(0.0);                               // 무늬가 땅에 붙어 있게
uniform float wind = 0.2;
varying vec2 at;
float hash(vec2 p) { p = fract(p * vec2(0.1031, 0.1030)); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.x); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}
void vertex() { at = VERTEX; }
void fragment() {
	vec2 d = at - corner;
	vec2 c = vec2(d.x / 32.0 + d.y / 16.0, d.y / 16.0 - d.x / 32.0) * 0.5;
	vec2 l = texture(lows, c / cells).rg;
	vec2 w = c + base;
	float open_air = smoothstep(0.45, 0.62, l.g);
	COLOR = vec4(0.0);
	if (flood > 0.001) {
		float depth = clamp((flood * 0.62 - l.r) / 0.42 + (noise(w * 2.3) - 0.5) * 0.05, 0.0, 1.0);
		float a = smoothstep(0.0, 0.05, depth) * mix(0.55, 0.95, smoothstep(0.0, 0.4, depth));
		vec3 mud = mix(vec3(0.43, 0.375, 0.27), vec3(0.285, 0.27, 0.205), smoothstep(0.05, 0.7, depth));
		vec2 q = vec2(w.x - w.y, w.x + w.y);                                         // 화면의 가로와 세로
		float r = noise(q * vec2(0.8, 1.6) + vec2(TIME * (0.2 + 0.5 * wind), -TIME * 0.28)) * 0.6 + noise(q * vec2(1.7, 3.3) + vec2(-TIME * 0.24, TIME * (0.2 + 0.4 * wind))) * 0.4;
		float sky = smoothstep(0.3, 0.75, noise(q * vec2(0.09, 0.2) + vec2(TIME * 0.02, r * 0.35)));
		mud = mix(mud, vec3(0.47, 0.525, 0.55), sky * 0.45 * smoothstep(0.03, 0.25, depth));  // 비친 하늘
		mud *= 1.0 - 0.2 * smoothstep(0.46, 0.24, r);
		mud += vec3(0.24, 0.27, 0.28) * smoothstep(0.6, 0.8, r) * (0.5 + 0.8 * sky) * smoothstep(0.03, 0.25, depth);
		float edge = smoothstep(0.0, 0.03, depth) * smoothstep(0.075, 0.03, depth);
		mud = mix(mud, vec3(0.66, 0.61, 0.50), edge * 0.6);                         // 물가의 거품과 검불
		float junk = step(0.965, noise(w * 3.7 + vec2(TIME * 0.05, 0.0))) * smoothstep(0.1, 0.3, depth);
		mud = mix(mud, vec3(0.25, 0.2, 0.12), junk * 0.7);
		COLOR = vec4(mud, a * open_air);
	} else if (drift > 0.001) {
		float n = noise(w * 0.33) * 0.6 + noise(w * 1.1 + 3.0) * 0.4;
		float a = smoothstep(n * 0.75, n * 0.75 + 0.28, drift * 1.15);
		float n2 = noise((w + vec2(0.35, 0.2)) * 0.33) * 0.6 + noise((w + vec2(0.35, 0.2)) * 1.1 + 3.0) * 0.4;
		float shade = clamp(0.5 + (n - n2) * 5.0, 0.0, 1.0);                         // 바람이 쌓은 결
		vec3 snow = mix(vec3(0.70, 0.76, 0.84), vec3(0.94, 0.955, 0.97), shade);
		snow += (hash(floor(w * 40.0)) - 0.5) * 0.035;
		COLOR = vec4(snow, a * 0.94 * open_air);
	}
}
"

var main: Node
var world: WorldMap
var player: Player
var cycle: DayCycle
var view: IsoView
var auto := true
var dug := {}                      # 눈을 치운 문 → 치운 때
var prints: Array = []             # [자리, 방향, 큰지]
var _images := {}                  # 구역 → 높이 그림 (64 x 64)
var _made := Vector2i(-9999, -9999)
var _missing := false
var _sheet: Sheet
var _tex: ImageTexture
var _tick := 0.0
var _hit := 20.0
var _bang := 30.0
var _nail := 40.0
var _last := {}                    # 누구 → 마지막 발자국 자리
var _said := {}


## 땅과 사람 사이에 깔리는 큰 네모 한 장
class Sheet extends Node2D:
	var box := Rect2()

	func _draw() -> void:
		draw_rect(box, Color.WHITE)


func _ready() -> void:
	_sheet = Sheet.new()
	_sheet.show_behind_parent = true
	var m := ShaderMaterial.new()
	m.shader = Shader.new()
	m.shader.code = CODE
	_sheet.material = m
	_sheet.visible = false
	view.add_child(_sheet)
	world.sector_loaded.connect(func(_key: Vector2i) -> void: _missing = true)


# ---------------------------------------------------------------- 그림

func _process(delta: float) -> void:
	_lay_sheet()
	_tick -= delta
	if _tick > 0.0:
		return
	var dt := 0.25 - _tick
	_tick = 0.25
	if world.test_map:
		return
	_footprints()
	if world.away:
		return
	if world.gale > 0.35 and not player.dead:
		_blow(dt)
	if world.flood > 0.05:
		_soak(dt)
	if world.flood > 0.3 or world.blizzard > 0.5:
		_lie_low()
	elif world.flood < 0.15 and world.drift < 0.3:
		_come_up()
	if world.drift <= 0.02 and not dug.is_empty():
		dug.clear()


func _lay_sheet() -> void:
	var on := (world.flood > 0.02 or world.drift > 0.02) and not world.away and world.floors.now == 0
	_sheet.visible = on
	if not on:
		if world.drift <= 0.02:
			prints.clear()
		return
	var mid := world.sector_key(world.cell_of(view.world.from_iso(view._view.get_center() + Vector2(view._ox, view._oy))))
	if mid != _made or _missing:
		_compose(mid)
	if _sheet.get_index() != view.get_child_count() - 1:
		view.move_child(_sheet, -1)
	_sheet.box = view._view.grow(60.0)
	_sheet.queue_redraw()
	var m: ShaderMaterial = _sheet.material
	var from := (_made - Vector2i.ONE * (SPAN / 2)) * Region.S
	m.set_shader_parameter("corner", view._iso_t(from.x, from.y))
	m.set_shader_parameter("base", Vector2(posmod(from.x, 4096), posmod(from.y, 4096)))
	m.set_shader_parameter("cells", float(SPAN * Region.S))
	m.set_shader_parameter("flood", world.flood)
	m.set_shader_parameter("drift", world.drift)
	m.set_shader_parameter("wind", world.wind)


## 둘레 구역들의 높이를 한 장으로 붙여요. 처음 보는 구역은 한 번에 하나씩만 만들어요
func _compose(mid: Vector2i) -> void:
	var all := Image.create(SPAN * Region.S, SPAN * Region.S, false, Image.FORMAT_RG8)
	_missing = false
	var made := 0
	var order: Array[Vector2i] = []
	for y in SPAN:
		for x in SPAN:
			order.append(Vector2i(x, y))
	order.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return (a * 2 - Vector2i.ONE * (SPAN - 1)).length_squared() < (b * 2 - Vector2i.ONE * (SPAN - 1)).length_squared())
	for at in order:
		var key := mid + at - Vector2i.ONE * (SPAN / 2)
		if not _images.has(key):
			if not world.is_loaded(key):
				continue                       # 올라오면 다시 불러요 (sector_loaded)
			if made >= 1:
				_missing = true
				continue
			_images[key] = _survey(key)
			made += 1
		all.blit_rect(_images[key], Rect2i(0, 0, Region.S, Region.S), at * Region.S)
	_made = mid
	if _tex == null:
		_tex = ImageTexture.create_from_image(all)
	else:
		_tex.update(all)
	(_sheet.material as ShaderMaterial).set_shader_parameter("lows", _tex)
	for key: Vector2i in _images.keys():
		if maxi(absi(key.x - mid.x), absi(key.y - mid.y)) > SPAN:
			_images.erase(key)


func _survey(key: Vector2i) -> Image:
	var data := PackedByteArray()
	data.resize(Region.S * Region.S * 2)
	var i := 0
	for y in Region.S:
		for x in Region.S:
			var c := key * Region.S + Vector2i(x, y)
			data[i] = int(clampf(world.rise_at(c), 0.0, 1.0) * 255.0)
			data[i + 1] = 0 if world.roof_of(c) > 0 else 255
			i += 2
	return Image.create_from_data(Region.S, Region.S, false, Image.FORMAT_RG8, data)


## 물에 잠긴 만큼 내려앉히고 물 밑은 잘라내요. from = 방금 그린 그림이 시작한 자리 (iso_view.gd)
func wade(v: IsoView, node: Node2D, from: int) -> void:
	if world.flood < 0.05 and (world.slabs.is_empty() or not Moat.wet(world, world.cell_of(node.position))) or node.get("lift") != null and float(node.lift) > 0.2 or int(node.get("level") if node.get("level") != null else 0) > 0:
		return
	var depth := world.depth_at(node.position)
	if depth < 0.06 or v._m.cols.size() <= from:
		return
	if node is Zombie and node.dozing:
		return
	var at := v._iso(node.position)
	var foam := Color(0.86, 0.9, 0.88, 0.3)
	if node is Vehicle:
		if node.alt > 0.0 or node.kind == "boat":
			return
		var st: Dictionary = node.stats()
		var c := node.position / WorldMap.TILE
		var f: Vector2 = node.heading * (float(st["len"]) * 0.5 + 0.04)
		var r := Vector2(-node.heading.y, node.heading.x) * (float(st["wide"]) * 0.5 + 0.04)
		var pts: Array[Vector2] = []
		for q: Vector2 in [c - f - r, c + f - r, c + f + r, c - f + r]:
			pts.append(v._iso_t(q.x, q.y))
		var low := 0
		for k in 4:
			if pts[k].y > pts[low].y:
				low = k
		v._m.shift(from, Vector2(0, depth * 21.0))
		# 화면에 가까운 두 옆면이 물과 만나는 선
		for k: int in [1, 3]:
			var end := pts[(low + k) % 4]
			var out := (end - pts[low]).orthogonal().normalized()
			if out.dot(at - pts[low]) > 0.0:
				out = -out
			v._m.cut(from, pts[low], out)
		if node.speed == 0.0:
			return
		for k: int in [1, 3]:
			v._m.line(pts[low] + Vector2(0, 1), pts[(low + k) % 4] + Vector2(0, 1), foam, 1.6)
		return
	if node is Animal and (node.dead() or node.kind in ["duck", "goose"]):
		return
	var k := 1.0
	if node is Animal:
		k = clampf(float(node.info()["body"]) / 13.0, 0.35, 2.2)
	v._m.shift(from, Vector2(0, depth * 36.0 * minf(k, 1.3)))
	v._m.cut(from, at + Vector2(0, 2), Vector2.DOWN)
	# 몸 둘레의 물결. 걸으면 크게 퍼져요
	var going: bool = node.get("moving") == true
	for i in 2:
		var t := fposmod(v._time * (1.1 if going else 0.45) + i * 0.5 + node.position.x * 0.01, 1.0)
		var hoop := v._ellipse(at + Vector2(0, 1), (9.0 + 13.0 * t) * k, (3.6 + 5.6 * t) * k)
		for j in hoop.size():
			if hoop[j].y > at.y - 1.0 or t > 0.4:
				v._m.line(hoop[j], hoop[(j + 1) % hoop.size()], Color(foam, foam.a * (1.0 - t)), 1.2)


## 눈에 남은 발자국. 바람이 메우기 전까지는 누가 어디로 갔는지 보여요
func draw_prints(v: IsoView) -> void:
	if prints.is_empty() or world.drift < 0.2:
		return
	for p: Array in prints:
		var at := v._iso(p[0])
		if not v._view.has_point(at):
			continue
		var side: Vector2 = Vector2(-p[1].y, p[1].x) * 5.0
		var q := v._iso(p[0] + side)
		v._m.poly(v._ellipse(q, 3.6 * p[2], 2.0 * p[2]), Color(0.42, 0.48, 0.58, 0.55 * minf(1.0, world.drift * 1.4)))


func _footprints() -> void:
	if world.drift < 0.2 or world.away or world.floors.now != 0:
		return
	if world.blizzard > 0.3 and not prints.is_empty():
		prints.pop_front()                 # 눈보라가 금방 메워요
	var all: Array = [player] if player.level == 0 and player.vehicle == null else []
	all.append_array(main.zombies.get_children())
	all.append_array(main.residents.get_children())
	for n: Node2D in all:
		if n.position.distance_squared_to(player.position) > 1000000.0 or float(n.get("lift") if n.get("lift") != null else 0.0) > 0.0:
			continue
		var id := n.get_instance_id()
		var was: Vector2 = _last.get(id, n.position)
		var gone := n.position - was
		if not _last.has(id):
			_last[id] = n.position
		elif gone.length() > 17.0:
			_last[id] = n.position
			if world.roof_of(world.cell_of(n.position)) > 0 or gone.length() > 90.0:
				continue
			for k in mini(3, int(gone.length() / 17.0)):
				_print(was + gone * float(k + 1) / float(maxi(1, int(gone.length() / 17.0))), gone.normalized(), 1.0)
	if _last.size() > 400:
		_last.clear()


var _foot := 1.0

func _print(at: Vector2, way: Vector2, size: float) -> void:
	_foot = -_foot
	prints.append([at, way * _foot, size])
	if prints.size() > TRAIL:
		prints.pop_front()


# ---------------------------------------------------------------- 태풍

func _blow(dt: float) -> void:
	var out := not player.sheltered() and player.level == 0 and not player.away
	_hit -= dt * world.gale
	if _hit <= 0.0:
		_hit = randf_range(35.0, 110.0)
		if out and auto and world.gale > 0.55:
			Sfx.play("hit", player.position, -2.0)
			player.message.emit(["뭔가가 날아와서 부딪쳤다. 뜯긴 양철이다", "나뭇가지가 어깨를 후려쳤다", "간판 조각이 바람을 타고 스쳤다"][randi() % 3])
			player.hurt(randf_range(4.0, 9.0), "", randf() < 0.4)
	_bang -= dt * world.gale
	if _bang > 0.0:
		return
	_bang = randf_range(30.0, 80.0)
	# 어딘가에서 간판이 떨어져요. 좀비가 그쪽으로 가요
	var at := player.position + Vector2.from_angle(randf() * TAU) * randf_range(380.0, 900.0)
	Sfx.play_toward("glass" if randf() < 0.5 else "clatter", at, -8.0, randf_range(0.6, 0.85))
	world.make_noise(at, 520.0)
	if not auto:
		return
	# 바람을 맞는 바리케이드가 하나씩 헐거워져요
	var walls: Array = world.barricade_hp.keys()
	if not walls.is_empty():
		var c: Vector2i = walls[randi() % walls.size()]
		if world.center_of(c).distance_to(player.position) < 1400.0:
			world.damage_barrier(c, randf_range(20.0, 45.0))
			Sfx.play_toward("creak", world.center_of(c), -6.0, 0.7)


# ---------------------------------------------------------------- 홍수

func _soak(dt: float) -> void:
	var depth := world.depth_at(player.position) if player.level == 0 and player.vehicle == null else 0.0
	if depth > 0.1:
		player.wet = maxf(player.wet, minf(100.0, 30.0 + depth * 120.0))
		if player.moving:
			_nail -= dt * depth
			if _nail <= 0.0 and auto:
				_nail = randf_range(25.0, 80.0)
				player.message.emit("물속에서 날카로운 것을 밟았다")
				player.hurt(randf_range(3.0, 7.0), "l_foot" if randf() < 0.5 else "r_foot")
			for id: String in player.wounds:
				if id in Body.LEGS and not player.wounds[id].has("germ") and randf() < dt / 25.0:
					player.wounds[id]["germ"] = 1.0       # 더러운 물이 상처에 들어가요
	# 물에 잠긴 시설
	for c: Vector2i in world.facilities:
		var f: Dictionary = world.facilities[c]
		if not f["type"] in ["G", "P"]:
			continue
		var d := world.depth_at(world.center_of(c), true)
		if f["type"] == "G" and f["on"] and d > 0.22:
			f["on"] = false
			world.touch(c)
			player.message.emit("발전기가 물을 먹고 꺼졌다")
		elif f["type"] == "P" and d > 0.3 and Farm.drown(f):
			world.touch(c)


# ---------------------------------------------------------------- 물과 눈 밑의 것들

## 안 보이는 데서 서성이던 놈들은 물속에 눕거나 눈에 묻혀요. 가까이 가면 일어나요 (Zombie.dozing)
func _lie_low() -> void:
	if not auto:
		return
	for z: Zombie in main.zombies.get_children():
		if z.dozing or z.state != Zombie.State.WANDER or z.kind != "walker" or z.lift > 0.0 or z.level > 0 or z.tied or z.position.distance_to(player.position) < 620.0:
			continue
		if randf() > 0.02 or world.roof_of(world.cell_of(z.position)) > 0:
			continue
		if world.flood > 0.3 and world.depth_at(z.position) > 0.35:
			z.dozing = true
			z.under = "water"
		elif world.blizzard > 0.5:
			z.dozing = true
			z.under = "snow"


## 물이 빠지고 눈이 녹으면 드러나요. 젖은 놈부터 하나씩 일어나요
func _come_up() -> void:
	for z: Zombie in main.zombies.get_children():
		if z.under != "" and randf() < 0.05:
			z.wake()


## 묻혀 있는 놈의 모습: 눈더미 하나와 손, 또는 물 위로 나온 등
func draw_under(v: IsoView, z: Zombie) -> void:
	var at := v._iso(z.position)
	if z.under == "water":
		v._m.poly(v._ellipse(at + Vector2(0, -6), 9.0, 4.0), Color("4a5346"))
		v._m.poly(v._ellipse(at + Vector2(-7, -5), 4.0, 2.6), Color("2f2a24"))
		var k := fposmod(v._time * 0.5 + z.salt * 0.1, 1.0)
		v._m.poly(v._ellipse(at + Vector2(0, -4), 12.0 + 9.0 * k, 5.0 + 4.0 * k), Color(0.7, 0.74, 0.7, 0.14 * (1.0 - k)))
		return
	v._m.poly(v._ellipse(at + Vector2(2, 1), 21.0, 9.5), Color(0.35, 0.42, 0.52, 0.45))
	for i in 5:
		v._m.poly(v._ellipse(at - Vector2(0, i * 2.0), 19.0 - i * 3.0, 8.5 - i * 1.4), Color("c3cedb").lerp(Color("f2f5f8"), i / 4.0))
	if z.salt % 3 != 0:
		var hand := at + Vector2(10.0 if z.salt % 2 == 0 else -11.0, -4.0)
		for i in 4:
			v._m.line(hand, hand + Vector2(-3.0 + i * 2.0, -7.0 + absf(i - 1.5)), Color("7f8a86"), 1.8)


# ---------------------------------------------------------------- 문 앞의 눈

## 눈에 막힌 문인지. 바깥으로 난 문만, 치우기 전까지
func snowed_in(cell: Vector2i) -> bool:
	if world.drift < 0.55 or world.away or dug.has(cell) or world.tile_at(cell) != "d":
		return false
	return WorldMap.DIRS.any(func(d: Vector2i) -> bool: return world.roof_of(cell + d) <= 0 and world.is_open(cell + d))


func dig(cell: Vector2i) -> void:
	var within := world.roof_of(world.cell_of(player.position)) > 0
	player.message.emit("문이 눈에 막혀서 안 열린다. 어깨로 민다" if within else "문 앞에 눈이 허리까지 쌓였다. 손으로 파낸다")
	player.begin_chore(6.0 if within else 9.0, func() -> void:
		dug[cell] = world.now
		player.chill = minf(100.0, player.chill + (0.0 if within else 8.0))
		world.make_noise(player.position, 170.0)
		if world.tile_at(cell) == "d":
			world.toggle_door(cell), "")


func to_save() -> Dictionary:
	return {"dug": dug.keys().map(func(c: Vector2i) -> Array: return [c.x, c.y])}


func from_save(d: Dictionary) -> void:
	dug.clear()
	prints.clear()
	for c: Array in d.get("dug", []):
		dug[Vector2i(int(c[0]), int(c[1]))] = 0.0
