class_name Figure
extends RefCounted
## 창에 나오는 큰 그림: 몸 상태 창의 모형, 소지품 창의 사람과 옷, 칸에 들어가는 물건.
## 그림 한 장(assets/art/figure.png)과 자리표(figure.json)는 tools/art의 bake_figure.gd, bake_items.gd, figure.py로 만들어요.
## 그림이 없으면 네모로 대신 그려요.

const TALL := 960.0               # 큰 그림의 높이 (픽셀)
const METER := 500.0              # 큰 그림에서 1미터
const MID := Vector2(250, 945)    # 큰 그림에서 두 발 사이의 바닥
## 부위의 가운데 [옆으로, 높이, 반 너비, 기울기] (미터). 붕대와 피가 여기에 나와요. 마주 보고 서 있어서 왼쪽 몸이 화면 오른쪽이에요
const SPOT := {"head": [0.0, 1.722, 0.080, 0.0], "neck": [0.0, 1.525, 0.062, 0.0], "chest": [0.0, 1.27, 0.166, 0.0], "belly": [0.0, 1.07, 0.146, 0.0],
	"arm": [0.226, 1.265, 0.054, -0.2], "hand": [0.318, 0.862, 0.036, -0.2], "thigh": [0.103, 0.70, 0.074, 0.0], "shin": [0.11, 0.33, 0.055, 0.0], "foot": [0.126, 0.055, 0.048, 0.0]}
## 근접 무기의 진짜 길이 (미터)와, 자루의 어디쯤을 쥐는지
const LENGTH := {"knife": [0.34, 0.15], "club": [0.82, 0.13], "pipe": [0.8, 0.13], "crowbar": [0.7, 0.13], "hatchet": [0.48, 0.14], "nailbat": [0.82, 0.13], "spear": [1.5, 0.45], "maul": [0.88, 0.13], "scrapblade": [0.78, 0.13],
	"bat": [0.84, 0.12], "metalbat": [0.84, 0.12], "hammer": [0.42, 0.16], "machete": [0.62, 0.13], "shovel": [1.12, 0.4], "axe": [0.92, 0.3], "pickaxe": [0.9, 0.3], "sledge": [0.92, 0.3],
	"woodspear": [1.5, 0.45], "forkspear": [1.56, 0.45], "machetespear": [1.66, 0.45], "glassspear": [1.54, 0.45],
	"katana": [1.04, 0.15], "longsword": [1.06, 0.15], "greatblade": [1.04, 0.15], "tomahawk": [0.46, 0.14], "fireaxe": [0.94, 0.3]}
const FACE_HID: Array[String] = ["helmet", "potlid"]      # 머리카락까지 덮는 것
const SEALS: Array[String] = ["sealsuit", "sealarmy"]    # 온몸을 덮어서 다른 옷이 안 보여요

static var tex: Texture2D
static var at := {}
static var _tried := false
static var _gray := {}               # 색을 뺀 그림들 (물들인 옷과 머리)


static func ready() -> bool:
	if not _tried:
		_tried = true
		if ResourceLoader.exists("res://assets/art/figure.png") and FileAccess.file_exists("res://assets/art/figure.json"):
			tex = load("res://assets/art/figure.png")
			at = JSON.parse_string(FileAccess.get_file_as_string("res://assets/art/figure.json"))
	return tex != null


static func _piece(ci: CanvasItem, e: Array, foot: Vector2, k: float, col := Color.WHITE) -> void:
	ci.draw_texture_rect_region(tex, Rect2(foot + (Vector2(e[4], e[5]) - MID) * k, Vector2(e[2], e[3]) * k), Rect2(e[0], e[1], e[2], e[3]), col)


## 부위의 가운데와 반 너비, 기울기: [자리, 반 너비, 각도]
static func spot(part: String, foot: Vector2, k: float) -> Array:
	var s: Array = SPOT[part.trim_prefix("l_").trim_prefix("r_")]
	var side := -1.0 if part.begins_with("r_") else 1.0
	return [foot + Vector2(s[0] * side, -s[1]) * METER * k, s[2] * METER * k, s[3] * side]


## 모형의 한 부위를 그 색으로
static func doll(ci: CanvasItem, part: String, foot: Vector2, k: float, col: Color) -> void:
	if ready():
		_piece(ci, at["doll"][part], foot, k, col)
		return
	var s := spot(part, foot, k)
	ci.draw_rect(Rect2(s[0] - Vector2(s[1], s[1]), Vector2(s[1], s[1]) * 2.0), col)


## 모형의 이 자리가 어느 부위인지
static func part_at(p: Vector2, foot: Vector2, k: float) -> String:
	if not ready():
		for part: String in Body.PARTS:
			var s := spot(part, foot, k)
			if Rect2(s[0] - Vector2(s[1], s[1]), Vector2(s[1], s[1]) * 2.0).has_point(p):
				return part
		return ""
	var c := Vector2i((((p - foot) / k + MID) / 10.0).floor())
	if c.y < 0 or c.y >= at["map"].size() or c.x < 0 or c.x >= at["map"][0].length() or at["map"][c.y][c.x] == ".":
		return ""
	return at["keys"][at["map"][c.y].unicode_at(c.x) - 97]


## 물건 그림의 이름. 책은 모두 같은 그림이고, 테이프를 감거나 날을 세운 무기는 본래 그림을 써요
static func _name(item: String) -> String:
	if item.begins_with("w:"):
		return item.trim_suffix("+grip").trim_suffix("+edge")
	return "book" if item.begins_with("book:") else item


static func has(item: String) -> bool:
	return ready() and at["icons"].has(_name(item))


## 물건을 r 안에 꼭 맞게. seen = 보이는 곳 (굴리다가 반만 걸친 것). 총은 arsenal.gd가 그려요
static func icon(ci: CanvasItem, item: String, r: Rect2, mods := {}, seen := Rect2(), dye := Color(0, 0, 0, 0)) -> void:
	if item.begins_with("w:") and Arsenal.GUNS.has(item.substr(2)):
		Arsenal.draw(ci, item.substr(2), r, mods)
	elif has(item):
		var e: Array = at["icons"][_name(item)]
		var size := Vector2(e[2], e[3])
		size *= minf(r.size.x / size.x, r.size.y / size.y)
		var to := Rect2(r.get_center() - size * 0.5, size)
		var part := to.intersection(seen) if seen.has_area() else to
		if part.has_area():
			var k := float(e[2]) / size.x
			var from := (part.position - to.position) * k
			if dye.a > 0.0:
				ci.draw_texture_rect_region(_plain("i:" + _name(item), e), part, Rect2(from, part.size * k), dye)
			else:
				ci.draw_texture_rect_region(tex, part, Rect2(Vector2(e[0], e[1]) + from, part.size * k))
	else:
		ci.draw_circle(r.get_center(), minf(r.size.x, r.size.y) * 0.3, Color("8a7a5a"))


## 지금 차림 그대로의 사람. foot = 두 발 사이의 바닥
static func person(ci: CanvasItem, p: Player, foot: Vector2, k: float) -> void:
	if not ready():
		for part: String in Body.PARTS:
			doll(ci, part, foot, k, Color("8a7a6a"))
		return
	var on := p.worn
	var all: Dictionary = at["layers"]
	var put := func(id: String) -> void:
		if not all.has(id):
			return
		var own := id.trim_suffix("_")
		var dye := Tailor.tint(p, own) if p.cloth.has(own) else Color(0, 0, 0, 0)
		if dye.a > 0.0:
			_dyed(ci, id, all[id], foot, k, dye)
		else:
			_piece(ci, all[id], foot, k)
		if p.cloth.has(id):
			_mends(ci, p, id, foot, k)
	if on.get("body", "") in SEALS:
		put.call(on.get("back", ""))
		_held(ci, p, p.equipped, false, foot, k)
		_held(ci, p, p.off_hand, true, foot, k)
		put.call("nude")
		put.call(on["body"])
		if on.has("back"):
			put.call(on["back"] + "_")
		return
	put.call(on.get("back", ""))                 # 등에 멘 가방은 몸 뒤에
	_held(ci, p, p.equipped, false, foot, k)     # 손에 쥔 것은 손가락 뒤에
	_held(ci, p, p.off_hand, true, foot, k)
	put.call("nude")
	if not on.get("head", "") in FACE_HID:
		var mop := Tailor.hair_step(p)
		var chin := Tailor.beard_step(p)
		var tone := Tailor.hair_color(p)
		if mop > 0:
			var cut: String = ["", "hair", "hair2", "hair3"][mop]
			_dyed(ci, cut, all.get(cut, all["hair"]), foot, k, tone)
		if chin > 0 and all.has("beard"):
			_dyed(ci, "beard2" if chin == 3 else "beard", all["beard2" if chin == 3 else "beard"], foot, k, Color(tone, 0.4 if chin == 1 else 1.0))
	var shoes: String = on.get("feet", "")
	if shoes == "sneakers":                      # 운동화는 바짓단 아래, 장화는 바지 위
		put.call(shoes)
	put.call(on.get("legs", ""))
	if shoes != "sneakers":
		put.call(shoes)
	put.call(on.get("shin", ""))
	put.call("shirt")
	put.call(on.get("body", ""))
	if on.has("back"):
		put.call(on["back"] + "_")               # 앞으로 온 멜빵
	for slot: String in ["neck", "shoulder", "hands", "wrist", "eyes", "mask", "head"]:
		put.call(on.get(slot, ""))
	if p.off_hand == Shield.ID and has("w:" + Shield.ID):      # 방패는 왼손 앞에 세워 들어요
		var tall := 0.98 * METER * k
		icon(ci, "w:" + Shield.ID, Rect2(foot + Vector2(0.27, -1.32) * METER * k - Vector2(tall * 0.3, 0.0), Vector2(tall * 0.6, tall)))


## 색을 뺀 그림. 여기에 물감 색을 곱해요
static func _plain(key: String, e: Array) -> Texture2D:
	if not _gray.has(key):
		var sheet := tex.get_image()
		if sheet.is_compressed():
			sheet.decompress()
		var im := sheet.get_region(Rect2i(e[0], e[1], e[2], e[3]))
		im.convert(Image.FORMAT_RGBA8)
		var sum := 0.0
		var n := 0
		for y in range(0, im.get_height(), 4):
			for x in range(0, im.get_width(), 4):
				var c := im.get_pixel(x, y)
				if c.a > 0.9:
					sum += c.get_luminance()
					n += 1
		im.adjust_bcs(clampf(0.62 / maxf(0.05, sum / maxi(1, n)), 0.6, 5.0), 1.0, 0.0)
		im.generate_mipmaps()
		_gray[key] = ImageTexture.create_from_image(im)
	return _gray[key]


static func _dyed(ci: CanvasItem, id: String, e: Array, foot: Vector2, k: float, col: Color) -> void:
	ci.draw_texture_rect(_plain(id, e), Rect2(foot + (Vector2(e[4], e[5]) - MID) * k, Vector2(e[2], e[3]) * k), false, col)


## 덧댄 조각과 찢어진 자리
static func _mends(ci: CanvasItem, p: Player, id: String, foot: Vector2, k: float) -> void:
	var c := Tailor.code(p, id)
	var groups: Array = Gear.ARMORS[id]["covers"]
	var holes := 0 if not Tailor.SOFT.has(id) else (3 if Tailor.hp(c) <= 20 else (2 if Tailor.hp(c) <= 55 else (1 if Tailor.hp(c) <= 85 else 0)))
	for part: String in Body.PARTS:
		var i := groups.find(Body.PARTS[part]["group"])
		if i < 0 or i > 1 or not groups[i] in ["torso", "arms", "thighs", "shins"] or part == "chest":
			continue
		var s := spot(part, foot, k)
		var u: float = METER * k * 0.01                    # 1센티미터
		var turn := Transform2D(float(s[2]) * 0.6 + (0.12 if part.begins_with("l_") else -0.09), s[0] - Vector2(0, 5.5 * u if groups[i] == "shins" else 0.0))
		var kind := Tailor.patch(c, i)
		if kind > 0:
			var half := Vector2(4.2, 4.8) * u
			var col: Color = [Color.WHITE, Color("b9ae98"), Color("41587e"), Color("70482c")][kind]
			var box := PackedVector2Array([turn * -half, turn * Vector2(half.x, -half.y * 0.92), turn * half, turn * Vector2(-half.x * 0.94, half.y)])
			ci.draw_colored_polygon(box, col)
			ci.draw_polyline(PackedVector2Array([box[0], box[1], box[2], box[3], box[0]]), col.darkened(0.4), maxf(1.0, 0.4 * u), true)
			for e in 4:                                     # 바늘땀
				for j in 5:
					var at := box[e].lerp(box[(e + 1) % 4], (j + 0.5) / 5.0)
					var way := (turn.origin - at).normalized() * 0.8 * u
					ci.draw_line(at - way * 0.8, at + way * 0.7, Color("c4b894"), maxf(0.8, 0.22 * u), true)
		if holes >= (1 if part in ["l_arm", "r_thigh"] else (2 if part in ["r_shin", "belly"] else 3)):
			var at := turn * (Vector2(1.6, -9.0) * u)
			var d := turn.basis_xform(Vector2(3.2, 1.4) * u)
			var n := d.orthogonal() * 0.34
			ci.draw_colored_polygon(PackedVector2Array([at - d, at - d * 0.2 + n, at + d, at + d * 0.1 - n * 0.8]), Color(0.08, 0.06, 0.05, 0.85))
			ci.draw_line(at - d, at - d * 0.2 + n, Color(1, 1, 1, 0.28), maxf(1.0, 0.25 * u), true)


static func _held(ci: CanvasItem, p: Player, id: String, left: bool, foot: Vector2, k: float) -> void:
	if id == "" or id == "fists":
		return
	var side := 1.0 if left else -1.0
	var hand := foot + Vector2(0.313 * side, -0.845) * METER * k
	if Arsenal.GUNS.has(id):
		# 총구를 아래로
		var long: float = Arsenal.GUNS[id][12][0]
		var u := METER * k / 100.0
		ci.draw_set_transform(hand, PI * 0.5 - 0.1 * side, Vector2(1.0, 1.0))
		Arsenal.draw(ci, id, Rect2(Vector2(-(4.0 if long < 40.0 else minf(30.0, long * 0.36)) - 3.0, -13.0) * u, Vector2(long + 6.0, 30.0) * u), p.gun_mods.get(id, {}))
	elif LENGTH.has(Gear.base_of(id)):
		# 칸의 그림은 자루가 왼쪽 아래, 끝이 오른쪽 위예요. 그대로 돌려서 아래로 늘어뜨려요
		var e: Array = at["icons"][_name("w:" + id)]
		var size := Vector2(e[2], e[3])
		var z: float = LENGTH[Gear.base_of(id)][0] * METER * k / size.length()
		var grip := Vector2(0, size.y).lerp(Vector2(size.x, 0), LENGTH[Gear.base_of(id)][1])
		ci.draw_set_transform(hand, PI * 0.5 - 0.14 * side - Vector2(size.x, -size.y).angle(), Vector2(z, z))
		ci.draw_texture_rect_region(tex, Rect2(-grip, size), Rect2(e[0], e[1], e[2], e[3]))
	ci.draw_set_transform(Vector2.ZERO)
