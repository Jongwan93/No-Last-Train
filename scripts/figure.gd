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
const SWORDS := ["katana", "longsword", "greatblade"]
const GRIP := {"axe": 0.62, "fireaxe": 0.62, "pickaxe": 0.62, "sledge": 0.62, "shovel": 0.58, "spear": 0.55, "woodspear": 0.55, "forkspear": 0.55, "machetespear": 0.55, "glassspear": 0.55, "katana": 0.20, "longsword": 0.17, "greatblade": 0.20}      # 두 손으로 들 때 윗손의 자리
const FACE_HID: Array[String] = ["helmet", "potlid"]      # 머리카락까지 덮는 것
const LOW: Array[String] = ["sneakers", "dressshoes"]      # 바짓단 아래에 신는 것. 장화는 바지 위
const TALL_BOOTS: Array[String] = ["rubberboots", "fireboots"]      # 바짓단이 안으로 들어가요
## 속에 받쳐 입은 것까지 그린 웃옷. 이걸 입으면 티셔츠를 따로 안 그려요
const WHOLE: Array[String] = ["policeshirt", "guardshirt", "firecoat", "fatigues", "labcoat", "scrubs", "flannel", "safetyvest", "overalls", "linejacket", "chefcoat", "bibs", "courier", "tracktop", "leotard", "hoodie", "darkhood", "waistcoat", "huntvest", "blazer"]
const SEALS: Array[String] = ["sealsuit", "sealarmy"]    # 온몸을 덮어서 다른 옷이 안 보여요

static var tex: Texture2D
static var at := {}
static var poses := {}              # 무기를 쥔 자세들 (tools/art/poses.gd, pose_pack.py)
static var _sheets := {}            # 자세마다 그림 한 장. 쓰는 것만 불러요
static var _tried := false
static var _gray := {}               # 색을 뺀 그림들 (물들인 옷과 머리)
static var _loose := []              # [그림, 압축을 푼 그림]


static func ready() -> bool:
	if not _tried:
		_tried = true
		if ResourceLoader.exists("res://assets/art/figure.png") and FileAccess.file_exists("res://assets/art/figure.json"):
			tex = load("res://assets/art/figure.png")
			at = JSON.parse_string(FileAccess.get_file_as_string("res://assets/art/figure.json"))
			poses = JSON.parse_string(FileAccess.get_file_as_string("res://assets/art/poses.json"))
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
		Arsenal.draw(ci, item.substr(2), r, mods, seen)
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
				ci.draw_texture_rect_region(_plain("i:" + _name(item), e, tex), part, Rect2(from, part.size * k), dye)
			else:
				ci.draw_texture_rect_region(tex, part, Rect2(Vector2(e[0], e[1]) + from, part.size * k))
	else:
		ci.draw_circle(r.get_center(), minf(r.size.x, r.size.y) * 0.3, Color("8a7a5a"))


## 무기를 쥔 자세: [화면 왼쪽 반(오른팔)의 자세, 오른쪽 반(왼팔)의 자세]. 두 손으로 쥐면 둘이 같아요
static func stance(right: String, left: String) -> Array:
	var gun := Arsenal.GUNS.has(right)
	var kind: String = Arsenal.GUNS[right][1] if gun else ""
	if right in Gear.TWO_HANDED:
		if kind == "bow":
			return ["bow", "bow"]
		if gun:
			var far := Arsenal.reach(right)                # 앞손까지, 총구까지
			var id := "long" if far.y > 78.0 or kind == "launcher" and far.y > 50.0 else ("short" if far.x < 24.0 else "rifle")
			return [id, id]
		return ["sword", "sword"] if Gear.base_of(right) in SWORDS else ["pole", "pole"]
	if gun and left == "":
		return ["pistol", "pistol"]
	return ["one_b" if gun else ("one_c" if right in ["", "fists"] else "one_a"),
		"one_a" if left == "" else ("one_d" if left == Shield.ID else ("one_c" if Arsenal.GUNS.has(left) else "one_b"))]


static func _sheet(pose: String) -> Texture2D:
	if not _sheets.has(pose):
		_sheets[pose] = load("res://assets/art/pose_%s.png" % pose)
	return _sheets[pose]


## 자세 잡은 사람의 한 겹. 두 팔의 자세가 다르면 반씩 붙여요. key가 있으면 dye로 물들여요
static func _coat(ci: CanvasItem, how: Array, id: String, foot: Vector2, k: float, dye := Color(0, 0, 0, 0)) -> void:
	for half in (1 if how[0] == how[1] else 2):
		var all: Dictionary = poses[how[half]]["layers"]
		if not all.has(id):
			continue
		var e: Array = all[id]
		var from := 0.0
		var to: float = e[2]
		if how[0] != how[1]:
			from = 0.0 if half == 0 else clampf(MID.x - e[4], 0.0, to)
			to = clampf(MID.x - e[4], 0.0, to) if half == 0 else to
		if to <= from:
			continue
		var dst := Rect2(foot + (Vector2(e[4] + from, e[5]) - MID) * k, Vector2(to - from, e[3]) * k)
		if dye.a > 0.0:
			ci.draw_texture_rect_region(_plain(how[half] + "/" + id, e, _sheet(how[half])), dst, Rect2(from, 0, to - from, e[3]), dye)
		else:
			ci.draw_texture_rect_region(_sheet(how[half]), dst, Rect2(e[0] + from, e[1], to - from, e[3]))


## 머리카락: 밝기만 있는 그림에 머리색을 곱하고, 머릿결의 윤기를 얹어요. part "_f" = 옷 앞으로 넘어온 것
static func _mane(ci: CanvasItem, how: Array, id: String, part: String, foot: Vector2, k: float, tone: Color, seen := Rect2()) -> void:
	if id == "" or not poses[how[0]]["layers"].has(id + part):
		return
	if part != "":                               # 옷에 드리운 그늘
		_lay(ci, how, id + part, foot + Vector2(0.006, 0.010) * METER * k, k, Color(0, 0, 0, 0.30), seen)
	_lay(ci, how, id + part, foot, k, tone, seen)
	_lay(ci, how, id + (part + "s" if part != "" else "_s"), foot, k, tone.lerp(Color.WHITE, 0.42), seen)


## 그림 한 겹을 색을 곱해서. seen = 보이는 곳
static func _lay(ci: CanvasItem, how: Array, id: String, foot: Vector2, k: float, col: Color, seen := Rect2()) -> void:
	for half in (1 if how[0] == how[1] else 2):
		var all: Dictionary = poses[how[half]]["layers"]
		if not all.has(id):
			continue
		var e: Array = all[id]
		var mid := clampf(MID.x - e[4], 0.0, e[2])
		var from := mid if half == 1 else 0.0
		var to: float = mid if half == 0 and how[0] != how[1] else e[2]
		var dst := Rect2(foot + (Vector2(e[4] + from, e[5]) - MID) * k, Vector2(to - from, e[3]) * k)
		var part := dst.intersection(seen) if seen.has_area() else dst
		if part.has_area():
			ci.draw_texture_rect_region(_sheet(how[half]), part, Rect2(Vector2(e[0] + from, e[1]) + (part.position - dst.position) / k, part.size / k), col)


## 머리 모양을 고르는 칸의 얼굴. r 안에 어깨까지만 보여요. chin = 수염, near = 턱 쪽으로 얼마나 당겨 볼지
static func bust(ci: CanvasItem, r: Rect2, lady: bool, id: String, tone: Color, chin := 0, near := 1.0) -> void:
	if not ready():
		return
	var pose := "one_c_w" if lady else "one_c"
	var how := [pose, pose]
	var k := r.size.x / (0.40 * METER) * near
	var foot := Vector2(r.get_center().x, r.position.y + (1.900 - 0.21 * (near - 1.0)) * METER * k)
	_lay(ci, how, "nude", foot, k, Color.WHITE, r)
	_mane(ci, how, id, "", foot, k, tone, r)
	if chin > 0 and poses[pose]["layers"].has("beard"):
		var e: Array = poses[pose]["layers"]["beard2" if chin == 3 else "beard"]
		var dst := Rect2(foot + (Vector2(e[4], e[5]) - MID) * k, Vector2(e[2], e[3]) * k)
		var part := dst.intersection(r)
		if part.has_area():
			ci.draw_texture_rect_region(_plain(pose + "/" + ("beard2" if chin == 3 else "beard"), e, _sheet(pose)), part, Rect2((part.position - dst.position) / k, part.size / k), Color(tone, 0.4 if chin == 1 else 1.0))
	_lay(ci, how, "shirt", foot, k, Color(0.62, 0.66, 0.74), r)
	_mane(ci, how, id, "_f", foot, k, tone, r)


## 지금 차림 그대로의 사람. foot = 두 발 사이의 바닥
static func person(ci: CanvasItem, p: Player, foot: Vector2, k: float) -> void:
	if not ready():
		for part: String in Body.PARTS:
			doll(ci, part, foot, k, Color("8a7a6a"))
		return
	var on := p.worn
	var how := stance(p.equipped, p.off_hand)
	if p.lady and poses.has(how[0] + "_w"):
		how = [how[0] + "_w", how[1] + "_w"]
		k *= Folk.SMALL
	var put := func(id: String, near := false) -> void:
		if id == "":
			return
		var own := id.trim_suffix("_")
		_coat(ci, how, id + ("_f" if near else ""), foot, k, Tailor.tint(p, own) if p.cloth.has(own) else Color(0, 0, 0, 0))
		if p.cloth.has(id) and not near:
			_mends(ci, p, id, how, foot, k)
	var sealed: bool = on.get("body", "") in SEALS
	var mop := "" if sealed or on.get("head", "") in FACE_HID else Tailor.mop(p)
	var below := Rect2()                         # 모자 위로는 머리카락이 안 솟아요
	if on.has("head"):
		mop = Mane.under(mop)
		below = Rect2(foot - Vector2(METER, 1.79 * METER) * k, Vector2(METER * 2.0, METER * 2.0) * k)
	put.call(on.get("back", ""))                 # 등에 멘 가방은 몸 뒤에
	put.call("nude")
	if sealed:
		put.call(on["body"])
	else:
		if not on.get("head", "") in FACE_HID:
			var chin := Tailor.beard_step(p)
			var tone := Tailor.hair_color(p)
			_mane(ci, how, mop, "", foot, k, tone, below)
			if chin > 0:
				_coat(ci, how, "beard2" if chin == 3 else "beard", foot, k, Color(tone, 0.4 if chin == 1 else 1.0))
		var shoes: String = on.get("feet", "")
		if shoes in LOW:
			put.call(shoes)
		if shoes in TALL_BOOTS and on.has("legs") and not p.cloth.has(on["legs"]):
			_lay(ci, how, on["legs"], foot, k, Color.WHITE, Rect2(foot - Vector2(METER, METER * 2.0) * k, Vector2(METER * 2.0, METER * 1.65) * k))
		else:
			put.call(on.get("legs", ""))
		if not shoes in LOW:
			put.call(shoes)
		put.call(on.get("shin", ""))
		if not on.get("body", "") in WHOLE:
			put.call("shirt")
		put.call(on.get("body", ""))
	if on.has("back"):
		put.call(on["back"] + "_")               # 앞으로 온 멜빵
	_mane(ci, how, mop, "_f", foot, k, Tailor.hair_color(p))      # 옷 위로 넘어온 머리
	if not sealed:
		for slot: String in ["neck", "shoulder", "hands", "wrist", "eyes", "mask", "head"]:
			put.call(on.get(slot, ""))
	_wield(ci, p, p.equipped, false, how, foot, k)
	_wield(ci, p, p.off_hand, true, how, foot, k)
	put.call("nude", true)                       # 무기를 감싸 쥔 손가락과 소매
	for id: String in [on["body"]] if sealed else ["" if on.get("body", "") in WHOLE else "shirt", on.get("body", ""), on.get("hands", ""), on.get("wrist", "")]:
		put.call(id, true)
	if p.off_hand == Shield.ID:                  # 방패는 왼손 앞에 세워 들어요
		var tall := 0.94 * METER * k
		var at: Array = poses[how[1]]["l"]["at"]
		var e: Array = poses["held"]["icons"]["w:" + Shield.ID]
		ci.draw_texture_rect_region(_sheet("held"), Rect2(foot + (Vector2(at[0], at[1]) + Vector2(0.02, -0.42)) * METER * k - Vector2(tall * 0.27, 0.0), Vector2(tall * 0.54, tall)), Rect2(e[0], e[1], e[2], e[3]))


## 색을 뺀 그림. 여기에 물감 색을 곱해요
static func _plain(key: String, e: Array, from: Texture2D) -> Texture2D:
	if not _gray.has(key):
		if _loose.is_empty() or _loose[0] != from:      # 한 장을 푸는 데 오래 걸려서 마지막으로 푼 것은 들고 있어요
			var sheet := from.get_image()
			sheet.clear_mipmaps()
			if sheet.is_compressed():
				sheet.decompress()
			_loose = [from, sheet]
		var im: Image = _loose[1].get_region(Rect2i(e[0], e[1], e[2], e[3]))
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


## 덧댄 조각과 찢어진 자리
static func _mends(ci: CanvasItem, p: Player, id: String, how: Array, foot: Vector2, k: float) -> void:
	var c := Tailor.code(p, id)
	var groups: Array = Gear.ARMORS[id]["covers"]
	var holes := 0 if not Tailor.SOFT.has(id) else (3 if Tailor.hp(c) <= 20 else (2 if Tailor.hp(c) <= 55 else (1 if Tailor.hp(c) <= 85 else 0)))
	for part: String in Body.PARTS:
		var i := groups.find(Body.PARTS[part]["group"])
		if i < 0 or i > 1 or not groups[i] in ["torso", "arms", "thighs", "shins"] or part == "chest":
			continue
		var u: float = METER * k * 0.01                    # 1센티미터
		var s: Array = poses[how[1 if part.begins_with("l_") else 0]]["spots"][part]
		var turn := Transform2D(-float(s[2]) + (0.12 if part.begins_with("l_") else -0.09), foot + Vector2(s[0], -s[1]) * METER * k - Vector2(0, 5.5 * u if groups[i] == "shins" else 0.0))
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


## 손에 쥔 것을 자세가 정한 자리에. 몸에는 그늘을 드리워요
static func _wield(ci: CanvasItem, p: Player, id: String, left: bool, how: Array, foot: Vector2, k: float) -> void:
	if id in ["", "fists", Shield.ID]:
		return
	var spot_: Dictionary = poses[how[int(left)]]["l" if left else "r"]
	var m := METER * k
	var x := Vector2(spot_["x"][0], spot_["x"][1])
	var y := Vector2(spot_["y"][0], spot_["y"][1])
	var hand := foot + Vector2(spot_["at"][0], spot_["at"][1]) * m
	var gun := Arsenal.GUNS.has(id)
	if gun and Arsenal.GUNS[id][1] == "bow":               # 활은 왼손이 쥐어요
		spot_ = poses[how[0]]["l"]
		hand = foot + Vector2(spot_["at"][0], spot_["at"][1]) * m
	elif not gun and not LENGTH.has(Gear.base_of(id)):
		return
	for shade in [true, false]:
		var at := hand + (Vector2(0.018, 0.026) * m if shade else Vector2.ZERO)
		if gun:
			var hold := Arsenal.hold(id)
			var to := Transform2D(x * m * 0.01, y * m * 0.01, at) * Transform2D(0.0, -hold)
			Arsenal.lay(ci, id, to, p.gun_mods.get(id, {}), Rect2(), 0.0 if shade else 1.2, 0.34 if shade else 1.0)
		else:
			# 칸의 그림은 자루가 왼쪽 아래, 끝이 오른쪽 위, 날이 오른쪽 아래예요
			var e: Array = poses["held"]["icons"][_name("w:" + id)]
			var size := Vector2(e[2], e[3])
			var way := Vector2(size.x, -size.y)
			var z: float = LENGTH[Gear.base_of(id)][0] * m / way.length()
			var grip: float = GRIP.get(Gear.base_of(id), LENGTH[Gear.base_of(id)][1])
			var side := 1.0 if left else -1.0              # 날은 몸 바깥쪽으로
			var to := Transform2D(x * z, x.orthogonal() * -z * side, at) * Transform2D(-way.angle(), Vector2.ZERO)
			ci.draw_set_transform_matrix(to * Transform2D(0.0, -Vector2(0, size.y).lerp(Vector2(size.x, 0), grip)))
			ci.draw_texture_rect_region(_sheet("held"), Rect2(Vector2.ZERO, size), Rect2(e[0], e[1], e[2], e[3]), Color(0, 0, 0, 0.34) if shade else Color.WHITE)
			ci.draw_set_transform_matrix(Transform2D.IDENTITY)
	if how[0].begins_with("bow") and (p.mags.get(id, 0) > 0 or p.ammo.get("arrow", 0) > 0 or p.ammo.get("arrow_v", 0) > 0):
		_nock(ci, foot + Vector2(poses["bow"]["r"]["at"][0], poses["bow"]["r"]["at"][1]) * m, -y, m, p.loaded(id).ends_with("_v"))


## 시위에 메긴 화살. at = 시위, way = 겨누는 쪽 (1미터)
static func _nock(ci: CanvasItem, at: Vector2, way: Vector2, m: float, dark: bool) -> void:
	var n := way.orthogonal().normalized() * m
	var tip := at + way * 0.60 * m
	ci.draw_line(at, tip, Color("3a2a1a"), 0.0105 * m, true)
	ci.draw_line(at, tip, Color("c79d62"), 0.0065 * m, true)
	var red := Color("7fae3e") if dark else Color("c8432f")
	for s: float in [-1.0, 1.0]:
		ci.draw_colored_polygon(PackedVector2Array([at + way * 0.03 * m, at + way * 0.05 * m + n * 0.013 * s, at + way * 0.12 * m + n * 0.011 * s, at + way * 0.15 * m]), red if s > 0.0 else Color("e6dfd0"))
	ci.draw_colored_polygon(PackedVector2Array([tip + way * 0.055 * m, tip + n * 0.013, tip + way * 0.012 * m, tip - n * 0.013]), Color("a8d070") if dark else Color("ccd4d8"))
