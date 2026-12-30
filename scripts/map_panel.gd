class_name MapPanel
extends UiWindow
## 전체 지도 (M). 게임 화면과 같은 방향으로 45도 돌려서 보여 줘요. 끌어서 옮기고 휠로 확대해요.
## 먼저 온 땅의 굵은 그림(구역 하나가 한 점)을 깔고, 아는 도시는 길과 건물 터까지 자세히 그린 그림을 얹어요.

const ZOOM := Vector2(1.9, 34.0)    # 구역 하나가 몇 픽셀인지
const FINE := 12                    # 자세한 그림에서 구역 하나의 점 수
const BLANK := Color("23252a")      # 모르는 땅
const URBAN: Array[Color] = [Color.BLACK, Color("a39c8a"), Color("b9ab8c"), Color("d2c7ae"), Color("8d8378"), Color("d9b44a"), Color("a39c8a")]
## 큰 장소: [이름, 색]. 이름이 비면 places.gd의 이름
const MARKS := {
	"hospital": Color("e06a62"), "univ_a": Color("e06a62"), "police": Color("5d86d8"), "fire": Color("e2703a"), "school": Color("e8c25a"), "sc_elem": Color("e8c25a"), "sc_mid": Color("e8c25a"), "sc_high": Color("e8c25a"),
	"museum": Color("b59ad6"), "department": Color("d98ab8"), "hotel": Color("9fb7c9"), "airport": Color("6fd0f0"), "port": Color("4a78e0"),
	"beach": Color("f0a04a"), "military": Color("d8523f"), "prison": Color("c9b27a"), "ml_hall": Color("e88ab0"), "uc_yard": Color("c89a6a"), "cs_shell": Color("d8a83a"), "am_gas": Color("f0d24a"), "am_junk": Color("a8876a"), "am_hall": Color("f0e0b0"), "am_court": Color("c8b890"), "am_bank": Color("7ac08a"), "am_carpark": Color("8fa0b8"), "am_tv": Color("d87ab0"), "am_care": Color("b8d8c8"), "am_aqua": Color("4ab0e0"), "am_mini": Color("a8e070"), "am_cinema": Color("e0586a"), "am_books": Color("c8a070"), "am_playpark": Color("f0b040"), "am_swim": Color("5ad0e8"), "fa_church": Color("e8dcb0"), "hq_cop": Color("5d86d8"), "hq_fire": Color("e2703a"), "funfair": Color("e88ad0"), "zoo": Color("8ec46a"),
	"stad_a": Color("7fd0a8"), "factory": Color("b8aca0"), "refi_a": Color("f0b04a"), "refi_g": Color("f0b04a"), "chip_a": Color("6ab0f0"), "steel_a": Color("e08a5a"), "auto_a": Color("b8c4cc"), "power_a": Color("f0e07a"), "logistics": Color("b8aca0"), "chinatown": Color("e05a4a"), "koreatown": Color("e8885a"),
	"land_e": Color("ff7ac8"), "casinos": Color("ffd24a"), "mirror": Color("9ad8f0"), "lighthouse": Color("f0f0e8"), "redbridge_a": Color("e8583a"), "jazzsquare": Color("d8a63a"), "college": Color("c87a5a"), "fortress": Color("8a9aa8"),
	"mills": Color("d8b88a"), "mine": Color("a86a4a"), "skygarden": Color("7ad08a"), "sheriffs": Color("c89a5a"), "springs": Color("6ac8c8"), "alpsquare": Color("a8c0d8"), "ranch": Color("a8c86a"), "roadside": Color("f0a0c0"), "hanokyard": Color("8a9aa8"),
	"souvenirs": Color("e88ad0"), "strip": Color("ffb84a"), "frenchrow": Color("c89ae0"), "uniquarter": Color("d0a07a"), "hanokrow": Color("8a9aa8"), "flowercanal": Color("6ab0d8"), "fleamarket": Color("b8907a"), "greenrow": Color("8ad09a"),
	"ball_0": Color("6ad07a"), "minor_0": Color("8ad09a"), "hoop_0": Color("f0904a"), "kick_0": Color("f2f2ea"), "rink_0": Color("8ad4f0"), "race_0": Color("ff7a5a"), "alley": Color("b090e8"),
	"nightlife": Color("d070d8"), "park": Color("7fb860"), "lodge": Color("b98a5a"),
}

var maps: Maps
var world: WorldMap
var underground: Underground
var signs: Array = []               # [칸, 글]
var job_at := Vector2(-1, -1)
var mid := Vector2.ZERO             # 창 가운데에 오는 구역 (소수)
var zoom := 16.0
var _view: Control
var _far: ImageTexture              # 굵은 그림
var _full: Image                    # 온 땅을 다 그린 것 (한 번만 만들어요)
var _rails: Array[PackedVector2Array] = []      # 지상 철길 (railway.gd의 sketch)
var _near := {}                     # 도시 번호 → ImageTexture (만드는 중이면 null)
var _jobs := {}                     # 도시 번호 → 일꾼 번호
var _drag := false
var _stale := true
var _first := true
var _was_all := false


func _ready() -> void:
	id = "map"
	title = "지도"
	home = Vector2(INF, INF)
	size = Vector2(1180, 760)
	visible = false
	_view = Control.new()
	_view.position = Vector2(6, BAR + 4)
	_view.size = size - Vector2(12, BAR + 10)
	_view.clip_contents = true
	_view.mouse_filter = Control.MOUSE_FILTER_STOP
	_view.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_view.gui_input.connect(_on_view)
	_view.draw.connect(_paint)
	add_child(_view)
	maps.changed.connect(func() -> void: _stale = true)


func toggle() -> void:
	visible = not visible
	if not visible:
		return
	_stale = true
	if _first:
		_first = false
		if maps.all():
			mid = Vector2(Region.SW, Region.SH) * 0.5
			zoom = ZOOM.x
		else:
			mid = _here()
	elif not maps.all():
		mid = _here()


func _exit_tree() -> void:
	for t: int in _jobs:
		WorkerThreadPool.wait_for_task_completion(_jobs[t])


func _here() -> Vector2:
	var p := world.on_map(player.position) / WorldMap.TILE
	if p.y < 0.0:
		p.y += Subway.DEEP * 64
	return p / Region.S


# ---------------------------------------------------------------- 그림 만들기

func _process(delta: float) -> void:
	super(delta)
	if not visible:
		return
	if _full == null:
		_full = world.plan.map_image()
		_full.convert(Image.FORMAT_RGBA8)
	if maps.all() != _was_all:      # 관리자 모드를 켜고 끌 때
		_was_all = maps.all()
		_stale = true
	if _stale:
		_stale = false
		_far = ImageTexture.create_from_image(_full if maps.all() else _masked())
	for t: int in _jobs.keys():
		if WorkerThreadPool.is_task_completed(_jobs[t]):
			WorkerThreadPool.wait_for_task_completion(_jobs[t])
			_jobs.erase(t)
			_near[t] = ImageTexture.create_from_image(_near[t])
	_view.queue_redraw()


## 아는 데만 남긴 굵은 그림
func _masked() -> Image:
	var out := Image.create(Region.SW, Region.SH, false, Image.FORMAT_RGBA8)
	for key: Vector2i in maps.walked:
		out.set_pixelv(key, _full.get_pixelv(key))
	for i: int in maps.known:
		var t: Dictionary = world.plan.towns[i]
		var r := maps.reach(t, Maps.ROADS)
		for y in range(maxi(0, int(t["y"]) - r), mini(Region.SH, int(t["y"]) + r + 1)):
			for x in range(maxi(0, int(t["x"]) - r), mini(Region.SW, int(t["x"]) + r + 1)):
				if maps._covers(t, Vector2i(x, y)):
					out.set_pixel(x, y, _full.get_pixel(x, y))
	return out


## 도시 하나를 자세히. 다른 일꾼이 그려요 (plan은 읽기만 해요)
func _detail(town: int) -> void:
	var t: Dictionary = world.plan.towns[town]
	var r := maps.reach(t, Maps.AROUND)
	var o := Vector2i(int(t["x"]) - r, int(t["y"]) - r)
	var n := r * 2 + 1
	var img := Image.create(n * FINE, n * FINE, true, Image.FORMAT_RGBA8)
	for y in n:
		for x in n:
			var key := o + Vector2i(x, y)
			if world.plan.has(key) and maps._covers(t, key):
				paint_sector(world.plan, img, Vector2i(x, y) * FINE, key)
	img.generate_mipmaps()
	_near[town] = img


static func paint_sector(plan: Region, img: Image, at: Vector2i, key: Vector2i) -> void:
	var step := Region.S / float(FINE)
	var k := plan.kind_at(key)
	var spot: String = plan.places.get(key, "")
	var roads := plan.roads_at(key)
	var rim := [roads_of(plan, key, 1), roads_of(plan, key, 2)]
	var land := Color("5f7a4a")
	if k != Region.WILD:
		land = URBAN[k]
		if Era.traced() and plan.ash_at(key) > 0:
			land = Color("4a443f")
	if spot in ["park", "zoo"]:
		land = Color("7fa05e")
	elif spot == "beach":
		land = Color("d8c79a")
	elif spot in ["airport", "port", "military", "prison"]:
		land = Color("8f8d86")
	elif Park.inside(spot):
		land = Park.tint(plan, key)
	elif spot == "funfair":
		land = Color("c0a89c")
	var damp := plan.is_wet(key)
	var segs := plan.segments_near(Rect2(key * Region.S, Vector2(Region.S, Region.S))) if damp else PackedInt32Array()
	var canal := Canals.mask(plan, key)
	var salt := absi(hash(key))
	for j in FINE:
		for i in FINE:
			var x := key.x * Region.S + int((i + 0.5) * step)
			var y := key.y * Region.S + int((j + 0.5) * step)
			var col := land
			if plan.ports.has(key):
				img.set_pixel(at.x + i, at.y + j, Airport.tint(plan.ports[key], Vector2i(x, y)))
				continue
			var water := plan.water_at(x, y, segs) if damp else 0
			if not canal.is_empty():
				for e: Vector2i in [Vector2i.ZERO, Vector2i(2, 0), Vector2i(0, 2), Vector2i(-2, 0), Vector2i(0, -2)]:
					if canal[clampi((y & 63) + e.y, 0, 63) * 64 + clampi((x & 63) + e.x, 0, 63)] == 2:
						water = 2
			if water == 2:
				img.set_pixel(at.x + i, at.y + j, Color("3a6f86"))
				continue
			if water == 1:
				col = Color("cdbf94")
			elif k == Region.WILD:
				col = Color("8a9a64").lerp(Color("4a663f"), plan.tree_density(x, y) / 36.0)
				var rock := plan.rockiness(x, y)
				if rock > 0:
					col = col.lerp(Color("928b80"), minf(1.0, rock / 30.0))
			elif not spot in ["park", "zoo", "beach", "airport", "port", "military", "prison"]:
				# 건물 터: 안쪽 골목이 밝은 줄로 보여요
				if i == FINE / 2 or j == FINE / 2:
					col = land.lightened(0.22)
				elif (salt >> ((i / 3 + j / 3 * 4) % 24)) & 1:
					col = land.darkened(0.13)
				else:
					col = land.darkened(0.04)
			var main_road: bool = i == 0 and rim[0] or j == 0 and rim[1]
			if main_road:
				col = Color("f2ead2") if k != Region.WILD else Color("e6dcbc")
			img.set_pixel(at.x + i, at.y + j, col)


## 구역의 서쪽(1)이나 북쪽(2) 변에 길이 났는지
static func roads_of(plan: Region, key: Vector2i, side: int) -> bool:
	return plan.roads_at(key) & side != 0


# ---------------------------------------------------------------- 보여 주기

func _on_screen() -> Transform2D:
	var a := zoom * 0.70711
	return Transform2D(Vector2(a, a * 0.5), Vector2(-a, a * 0.5), Vector2.ZERO).translated(_view.size * 0.5) * Transform2D(0.0, -mid)


func _on_view(e: InputEvent) -> void:
	_view.accept_event()
	if e is InputEventMouseMotion and _drag:
		mid -= _on_screen().affine_inverse().basis_xform(e.relative)
		mid = mid.clamp(Vector2.ZERO, Vector2(Region.SW, Region.SH))
	elif e is InputEventMouseButton:
		if e.button_index == MOUSE_BUTTON_LEFT:
			_drag = e.pressed
			if e.pressed:
				move_to_front()
				if e.double_click:
					mid = _here()
		elif e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			var was: Vector2 = _on_screen().affine_inverse() * e.position
			zoom = clampf(zoom * (1.18 if e.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0 / 1.18), ZOOM.x, ZOOM.y)
			mid = (mid + was - _on_screen().affine_inverse() * e.position).clamp(Vector2.ZERO, Vector2(Region.SW, Region.SH))


func _paint() -> void:
	var v := _view
	v.draw_rect(Rect2(Vector2.ZERO, v.size), BLANK)
	if _far == null:
		return
	var plan := world.plan
	var to := _on_screen()
	var room := Rect2(Vector2.ZERO, v.size)
	v.draw_set_transform_matrix(to)
	v.draw_texture_rect(_far, Rect2(0, 0, Region.SW, Region.SH), false)
	for i in plan.towns.size():
		var t: Dictionary = plan.towns[i]
		if not maps.knows(i) or zoom < 3.2:
			continue
		var r := float(maps.reach(t, Maps.AROUND))
		var at := to * Vector2(t["x"], t["y"])
		if not room.grow(r * zoom).has_point(at):
			continue
		if not _near.has(i):
			if _jobs.size() < 2:
				_near[i] = null
				_jobs[i] = WorkerThreadPool.add_task(_detail.bind(i))
			continue
		if not _jobs.has(i) and _near[i] is ImageTexture:
			v.draw_texture_rect(_near[i], Rect2(float(t["x"]) - r, float(t["y"]) - r, r * 2.0 + 1.0, r * 2.0 + 1.0), false)
	_paint_ways(plan)
	_paint_rails(plan)
	if underground != null and not underground.pipes.is_empty():
		_paint_pipes(plan)
	if underground != null and underground.known:
		_paint_metro(plan)
	v.draw_set_transform_matrix(Transform2D.IDENTITY)
	_paint_marks(plan, to, room)
	if job_at.x >= 0.0:
		_tag(to * (job_at / Region.S), "의뢰", Color("ffd36e"))
	for s: Array in signs:
		_tag(to * (Vector2(s[0]) / Region.S), String(s[1]), Color("9fd6ff"))
	# 나: 바라보는 쪽을 가리키는 세모
	var me := to * _here()
	v.draw_set_transform(me, player.look.angle())
	v.draw_colored_polygon(PackedVector2Array([Vector2(13, 0), Vector2(-9, 9), Vector2(-4, 0), Vector2(-9, -9)]), Color(0, 0, 0, 0.75))
	v.draw_colored_polygon(PackedVector2Array([Vector2(10, 0), Vector2(-7, 6.5), Vector2(-3, 0), Vector2(-7, -6.5)]), Color("ff4d3d"))
	v.draw_set_transform_matrix(Transform2D.IDENTITY)
	_say(Vector2(14, v.size.y - 14), "끌어서 옮긴다.  휠로 확대한다.  두 번 누르면 내 자리로 온다.", 14, Color(1, 1, 1, 0.62))


## 고속도로: 짙은 테를 두른 굵은 노란 줄
var _ways: Array[PackedVector2Array] = []

func _paint_ways(plan: Region) -> void:
	if _ways.is_empty():
		_ways = Highway.sketch(plan)
	for line in _ways:
		_view.draw_polyline(line, Color("6a3a1c"), maxf(0.2, 5.0 / zoom))
	for line in _ways:
		_view.draw_polyline(line, Color("f0a83c"), maxf(0.12, 3.0 / zoom))


## 지상 철길: 짙은 줄에 흰 토막
func _paint_rails(plan: Region) -> void:
	if _rails.is_empty():
		_rails = Railway.sketch(plan)
	for line in _rails:
		_view.draw_polyline(line, Color("2c2a2a"), maxf(0.09, 3.0 / zoom))
	if zoom >= 2.6:
		for line in _rails:
			if line.size() < 3 or zoom >= 9.0:
				_view.draw_line(line[0], line[0].lerp(line[-1] if line.size() < 3 else line[1], 0.5), Color("f0ece0"), maxf(0.04, 1.3 / zoom))


## 도면을 읽은 하수도의 물길과 맨홀
func _paint_pipes(plan: Region) -> void:
	for key: Vector2i in plan.sewers:
		var one: Dictionary = plan.sewers[key]
		if not underground.pipes.has(one["city"]):
			continue
		for way: int in [Subway.E, Subway.SO]:
			if int(one["bits"]) & way:
				_view.draw_line(Vector2(key) + Vector2(0.5, 0.5), Vector2(key + Subway.STEP[way]) + Vector2(0.5, 0.5), Color("3f8f86"), maxf(0.13, 1.8 / zoom))
		if one["hole"]:
			_view.draw_circle(Vector2(key) + Vector2(0.5, 0.5), maxf(0.13, 2.2 / zoom), Color("1f4f4a"))


func _paint_metro(plan: Region) -> void:
	for key: Vector2i in plan.rails:
		for way: int in [Subway.E, Subway.SO]:
			if int(plan.rails[key]) & way:
				_view.draw_line(Vector2(key) + Vector2(0.5, 0.5), Vector2(key + Subway.STEP[way]) + Vector2(0.5, 0.5), Color("ff8a2a"), maxf(0.16, 2.2 / zoom))
	for key: Vector2i in plan.stops:
		_view.draw_circle(Vector2(key) + Vector2(0.5, 0.5), maxf(0.24, 3.4 / zoom), Color("2a2320"))
		_view.draw_circle(Vector2(key) + Vector2(0.5, 0.5), maxf(0.15, 2.2 / zoom), Color.WHITE)


func _paint_marks(plan: Region, to: Transform2D, room: Rect2) -> void:
	var names: Array = []             # 도시 이름은 점에 안 가리게 맨 나중에
	var taken: Array[Rect2] = []      # 글씨끼리 겹치지 않게, 이미 쓴 자리
	var home := plan.home_town()
	for i in plan.towns.size():
		var t: Dictionary = plan.towns[i]
		var grade: int = t["rank"]
		if not maps.knows(i) or zoom < [4.5, 2.6, 0.0, 0.0][grade]:
			continue
		var at := to * Vector2(t["x"] + 0.5, t["y"] + 0.5)
		if room.grow(120.0).has_point(at):
			var px: int = [16, 18, 21, 26][grade]
			var wide := font().get_string_size(t["name"], HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
			at -= Vector2(wide * 0.5, 10.0 + minf(zoom, 16.0) * 0.6)
			taken.append(Rect2(at - Vector2(4, px), Vector2(wide + 8, px + 6)))
			names.append([at, t["name"], px, Color("ffd9a0") if i == home else Color("fffaf0")])
	if zoom >= 5.0 and not plan.park.is_empty() and maps.shows(plan.park["castle"]):
		var wide := font().get_string_size(Park.NAME, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x
		var at := to * (Vector2(plan.park["castle"]) + Vector2(0.5, 0.5)) - Vector2(wide * 0.5, 12.0)
		taken.append(Rect2(at - Vector2(4, 17), Vector2(wide + 8, 23)))
		_say(at, Park.NAME, 17, Color("ffd0ec"))
	for one: Dictionary in plan.airports + plan.bases + plan.harbors + plan.grands if zoom >= 4.5 else []:
		if one["kind"] in ["cop", "fire", "church", "elem", "mid", "high", "shell"] or one["kind"] != "icon" and Amenity.has(one["kind"]) and not Amenity.OUT.has(one["kind"]) and not Roadside.has(one["kind"]):
			continue                       # 시내의 본부는 점으로
		var spot := Vector2(one["at"]) + Vector2(one["size"]) * 0.5
		if maps.shows(Vector2i(spot)):
			var what := Airport.title(one)
			var wide := font().get_string_size(what, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x
			var at := to * spot - Vector2(wide * 0.5, 0.0)
			var ink := Color("ffe08a") if one["kind"] == "icon" else Color("bfe6ff") if one["kind"] in ["port", "quay", "rail"] else Color("ffc0a8")
			var spread := Rect2(at - Vector2(4, 17), Vector2(wide + 8, 23))
			if taken.any(func(o: Rect2) -> bool: return o.intersects(spread)):      # 글씨가 겹치면 점만. 더 확대하면 이름이 나와요
				_view.draw_circle(to * spot, 4.5, Color(0.08, 0.08, 0.09, 0.85))
				_view.draw_circle(to * spot, 3.0, ink)
				continue
			taken.append(spread)
			names.append([at, what, 17, ink])
	if zoom >= 5.0:
		for key: Vector2i in plan.places:
			var kind: String = plan.places[key]
			if not MARKS.has(kind) and not kind.begins_with("heart_"):
				continue
			var at := to * (Vector2(key) + (Vector2(Venue.span(plan.venues[key])) * 0.5 if plan.venues.has(key) else Vector2.ONE if kind in ["univ_a", "stad_a", "chip_a"] else (Vector2(1.5, 1.0) if kind == "refi_a" else (Vector2(1.0, 0.5) if kind in ["refi_g", "steel_a", "auto_a", "power_a"] else Vector2(0.5, 0.5)))))
			if not room.grow(20.0).has_point(at) or not maps.shows(key):
				continue
			_view.draw_circle(at, 5.5, Color(0.08, 0.08, 0.09, 0.85))
			_view.draw_circle(at, 4.0, MARKS.get(kind, Color("d8c890")))
			if zoom >= 11.0:
				var name_of := Venue.title(plan.venues[key]) if plan.venues.has(key) else Places.name_of(kind)
				var spot := Rect2(at + Vector2(7, -10), Vector2(font().get_string_size(name_of, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x + 6, 20))
				if not taken.any(func(o: Rect2) -> bool: return o.intersects(spot)):
					taken.append(spot)
					_say(at + Vector2(9, 5), name_of, 15, Color(1, 1, 1, 0.95))
	for e: Array in names:
		_say(e[0], e[1], e[2], e[3])


func _tag(at: Vector2, what: String, col: Color) -> void:
	var edge := Rect2(Vector2(14, 14), _view.size - Vector2(28, 28))
	if not edge.has_point(at):
		at = at.clamp(edge.position, edge.end)      # 화면 밖이면 가장자리에 방향만
		_view.draw_circle(at, 4.0, Color(col, 0.7))
		return
	for k: Array in [[8.0, Color(0, 0, 0, 0.8)], [5.5, col]]:
		var s: float = k[0]
		_view.draw_colored_polygon(PackedVector2Array([at + Vector2(0, -s), at + Vector2(s, 0), at + Vector2(0, s), at + Vector2(-s, 0)]), k[1])
	_say(at + Vector2(12, 6), what, 16, col)


## 어디 위에서도 읽히게 테두리를 두른 글씨
func _say(at: Vector2, what: String, px: int, col: Color) -> void:
	at = at.round()
	_view.draw_string_outline(font(), at, what, HORIZONTAL_ALIGNMENT_LEFT, -1, px, 5, Color(0.06, 0.06, 0.07, 0.88))
	_view.draw_string(font(), at, what, HORIZONTAL_ALIGNMENT_LEFT, -1, px, col)
