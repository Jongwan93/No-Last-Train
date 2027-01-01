extends SceneTree
## 가구, 탈것, 시설 그림을 구워요.  godot --path . -s <이 파일의 전체 경로> -- 저장할폴더 [furn | veh | site | trace | plant | town | street | ride | hand | home]
## 조각 하나 = [u0, v0, u1, v1, z0, z1, 색, 재질, 둥글기, 모양, 앞뒤로 좁아짐, 앞으로 밀림, 좌우로 좁아짐]
##   u = 벽을 따라 가로(0~1), v = 벽에서 방 안쪽으로(0~1), z = 높이(픽셀. 사람 키가 52쯤)
##   재질: 1 나무, 2 쇠, 3 천, 4 유리, 5 풀, 6 칠(게임에서 색을 곱해요), 7 빛, 8 그 밖, 9 천 (게임에서 색을 곱해요), 10 정해진 색의 칠, 11 얼룩무늬, 12 쌓은 돌, 13 지붕 기와, 14 바위
##   모양: 0 상자, 1 옆으로 누운 원통, 2 선 원통, 3 공, 4 앞뒤로 누운 원통, 5 고리, 6 아치로 뚫린 벽, 7 아치 테 (뚫린 폭의 절반, 둥글어지는 높이)
const SS := 4
const ZPX := 39.192                # 높이 한 칸이 화면에서 몇 픽셀인지
const W := 1
const M := 2
const C := 3
const G := 4
const L := 5
const P := 6
const X := 7
const O := 8
const K := 9

var _view: SubViewport
var _rects: Array[ColorRect] = []
var _shader := Shader.new()
var _out := ""
var _far := 6.0                    # 얼마나 먼 데서부터 살피는지 (큰 기계는 멀리서)
var _spin := false                 # 둥근 막대도 차와 함께 돌려요 (armor_parts.gd)
var _dirt := 0.35               # 얼룩진 정도 (새것 같은 가구는 낮게)
var _lay := 0                      # 1이면 가로세로를 바꿔 찍어요 (큰 기계)
var _art := 0                      # 차에 칠하는 무늬 (prop.gdshader의 art)
var _cover := false                # 정해진 색의 쇠에도 그려요
var _coach: Array = [0, 0, 0, 0, 0, 0, 0, 0]
var _door := {}                    # 문을 연 차에서 파낼 자리 (doors.gd)
var _harm := {}                    # 지금 굽는 차가 어떻게 부서졌는지 (prop.gdshader의 값들)
const HARM := {"crush": Vector4.ZERO, "crushb": Vector4.ZERO, "roll": Vector4.ZERO, "roofk": Vector2(9.0, 1.0), "burn": 0.0, "bare": 0.0}


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	_out = args[0]
	var part: String = args[1] if args.size() > 1 else ""
	_shader.code = FileAccess.get_file_as_string(get_script().resource_path.get_base_dir() + "/prop.gdshader")
	_view = SubViewport.new()
	_view.transparent_bg = true
	_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(_view)
	if part in ["", "furn"]:
		var all := _furniture()
		all.merge(load(get_script().resource_path.get_base_dir() + "/interior_props.gd").new().all())
		for id: String in all:
			if args.size() > 2 and not args[2].split(",").has(id):
				continue
			await _sheet("f_" + id, all[id], 4, Vector2i(88, 100), Vector2i(44, 76), 0)
	if part == "goods":
		# 같은 가구의 다른 모습들. goods.py가 own.png에 모아요
		_dirt = 0.1
		var base := _furniture()
		base.merge(load(get_script().resource_path.get_base_dir() + "/interior_props.gd").new().all())
		var made: Dictionary = load(get_script().resource_path.get_base_dir() + "/goods_props.gd").new().goods(base)
		for id: String in made:
			if args.size() <= 2 or args[2].split(",").has(id) or args[2].split(",").has(id.rsplit("_", true, 1)[0]):
				await _sheet("f_" + id, made[id], 4, Vector2i(88, 100), Vector2i(44, 76), 0)
		quit()
		return
	if part in ["", "site"]:
		var all := _sites()
		for id: String in all:
			if args.size() > 2 and not args[2].split(",").has(id):
				continue
			await _sheet("s_" + id, all[id], 1, Vector2i(88, 100), Vector2i(44, 76), 0)
	if part in ["", "trace"]:
		# 사람들이 남긴 것들. animals.py가 짐승 그림과 함께 모아요
		var made: Object = load(get_script().resource_path.get_base_dir() + "/trace_props.gd").new()
		var all: Dictionary = made.all()
		for id: String in all:
			if args.size() > 2 and not args[2].split(",").has(id):
				continue
			var size: Array = made.WIDE.get(id, [Vector2i(108, 120), Vector2i(54, 88)])
			await _sheet("j_" + id, all[id], 1, size[0], size[1], 0)
	if part == "plant" or part == "town":
		# 공장의 큰 기계들과 도시의 명물. 가로(0)와 세로(1) 두 쪽으로 구워요. plant.py와 town.py가 한 장에 모아요
		var made: Object = load(get_script().resource_path.get_base_dir() + "/%s_props.gd" % part).new()
		var sizes: Dictionary = load("res://scripts/plants.gd").SIZE if part == "plant" else load("res://scripts/themes.gd").SIZE
		var all: Dictionary = made.all()
		for id: String in all:
			if args.size() > 2 and not args[2].split(",").has(id):
				continue
			await _whole(id, all[id], sizes[id.get_slice("_", 0)], 2 if part == "plant" or id in load("res://scripts/themes.gd").TURN else 1)
		_far = 6.0
		_lay = 0
		if part == "town":
			quit()
			return
		var few: Dictionary = made.small()
		for id: String in few:
			if args.size() <= 2 or args[2].split(",").has(id):
				await _sheet("f_" + id, few[id], 4, Vector2i(88, 100), Vector2i(44, 76), 0)
	if part in ["venue", "air", "base", "harbor", "village", "train", "civic", "sight", "amenity", "mark", "lab"]:
		# 경기장과 볼링장의 큰 물건들은 ride.py가 움직이는 놀이기구와 한 장에, 공항은 air.py가 따로 한 장에 모아요
		var made: Object = load(get_script().resource_path.get_base_dir() + "/%s_props.gd" % part).new()
		var all: Dictionary = made.call(part)
		var town: Object = load("res://scripts/themes.gd")
		for id: String in all:
			if args.size() <= 2 or args[2].split(",").has(id):
				await _whole(id, all[id], town.SIZE[id], 2 if id in town.TURN else 1, made.WING.get(id, 0) if "WING" in made else 0)
		quit()
		return
	if part in ["hand", "home"]:
		# 손으로 지은 것들. own.py가 한 장에 모아요
		var made: Dictionary = load(get_script().resource_path.get_base_dir() + "/%s_props.gd" % part).new().call(part)
		_far = 9.0
		_spin = true                   # 둥근 막대도 함께 돌려요
		for id: String in made:
			if args.size() <= 2 or args[2].split(",").has(id):
				var parts: Array = made[id][0].map(func(q: Array) -> Array:
					var e := q.duplicate()
					if e[0] is Vector3:
						e[0] -= Vector3(0.5, 0.5, 0)
						e[1] -= Vector3(0.5, 0.5, 0)
						return e
					for k in 4:
						e[k] -= 0.5
					return e)
				await _sheet(id, parts, made[id][1], made[id][2], made[id][3], 1, false)
		quit()
		return
	if part == "street":
		# 도시마다 다른 길거리. 한 칸짜리는 네 방향으로. street.py가 한 장에 모아요
		var made: Object = load(get_script().resource_path.get_base_dir() + "/street_props.gd").new()
		var town: Object = load("res://scripts/themes.gd")
		for kind: Array in [["lamp", made.lamps()], ["sig", made.signals()], ["st", made.things()]]:
			for id: String in kind[1]:
				if args.size() > 2 and not args[2].split(",").has(kind[0]) and not args[2].split(",").has(id):
					continue
				var size: Array = made.frame(kind[0], id)
				_far = 12.0
				# 정말로 돌려서 찍어요: 0 = 차도가 -x쪽, 1 = -y쪽, 2 = +x쪽, 3 = +y쪽
				var parts: Array = kind[1][id].map(func(q: Array) -> Array:
					var e := q.duplicate()
					for k in 4:
						e[k] -= 0.5
					return e)
				await _sheet("s_%s_%s" % [kind[0], id], parts, 4, size[0], size[1], 1)
		var all: Dictionary = made.wide()
		for id: String in all:
			if args.size() <= 2 or args[2].split(",").has(id):
				await _whole(id, all[id], town.SIZE[id], 2)
		quit()
		return
	if part == "ride":
		# 움직이는 놀이기구의 층과 조각들. ride.py가 한 장에 모아요
		var made: Object = load(get_script().resource_path.get_base_dir() + "/ride_parts.gd").new()
		var sizes: Dictionary = load("res://scripts/themes.gd").SIZE
		var all: Dictionary = made.whole()
		for id: String in all:
			if args.size() <= 2 or args[2].split(",").has(id.get_slice("_", 0)):
				await _whole("R" + id, all[id][1], sizes[all[id][0]], 1)
		_far = 6.0
		var few: Dictionary = made.bits()
		for id: String in few:
			if args.size() <= 2 or args[2].split(",").has(id.rstrip("0123456789")):
				await _sheet("m_R" + id, few[id][3], few[id][0], few[id][1], few[id][2], 1, false)
		quit()
		return
	if part in ["", "veh"]:
		var one: String = args[2] if args.size() > 2 else ""      # 하나만 구울 때 그 이름
		var others := _others()
		for id: String in others:
			if one == "" or one == id:
				var big := id != "boat"
				await _sheet("v_" + id, others[id], 16 if big else 32, Vector2i(200, 176) if big else Vector2i(120, 100), Vector2i(100, 116) if big else Vector2i(60, 64), 1)
		var all: Dictionary = load(get_script().resource_path.get_base_dir() + "/vehicles.gd").new().all()
		for id: String in all:
			if one != "" and not one.split(",").has(id):
				continue
			# 어느 쪽을 봐도 들어가는 칸의 크기. 그림자는 오른쪽 위로 져요
			var v: Dictionary = all[id]
			if v.has("wreck"):
				continue
			var r := Vector2(v["l"], v["w"]).length() * 0.5 * 45.2548
			var shade: float = v["h"] if v["shadow"] else 0.0
			var foot := Vector2i(ceili(r) + 6, ceili(r * 0.5 + maxf(v["h"], shade * 0.6)) + 8)
			var cell := Vector2i(ceili((r * 2.0 + 12.0 + shade * 0.8) / 20.0) * 20, ceili((foot.y + r * 0.5 + 8.0) / 20.0) * 20)
			await _sheet("v_" + id, v["parts"], 32, cell, foot, 1, v["shadow"])
	if part == "armor":
		# 차에 덧댄 철판과 쇠창살. 차는 투명하게 세워 두고 덧댄 것만 찍어요 (armor_parts.gd)
		var all: Dictionary = load(get_script().resource_path.get_base_dir() + "/armor_parts.gd").new().armor()
		_spin = true
		for id: String in all:
			if args.size() > 2 and not args[2].split(",").has(id.get_slice("_", 0)) and not args[2].split(",").has(id):
				continue
			var v: Dictionary = all[id]
			var r := Vector2(v["l"], v["w"]).length() * 0.5 * 45.2548
			var foot := Vector2i(ceili(r) + 6, ceili(r * 0.5 + v["h"]) + 8)
			await _sheet("v_arm_" + id, v["parts"], 32, Vector2i(ceili((r * 2.0 + 12.0) / 20.0) * 20, ceili((foot.y + r * 0.5 + 8.0) / 20.0) * 20), foot, 1, false)
		_spin = false
	if part == "door":
		# 차 문: 돌아가는 문짝과, 문이 열렸을 때 보이는 속과, 앉은 사람 위에 덮는 문 둘레 (doors.gd)
		var made: Object = load(get_script().resource_path.get_base_dir() + "/doors.gd").new()
		var pick: PackedStringArray = args[2].split(",", false) if args.size() > 2 else PackedStringArray()
		var only := args[3] if args.size() > 3 else ""      # leaf, in, jamb 가운데 하나만 다시 구울 때
		var leaves: Dictionary = made.leaves() if only in ["", "leaf"] else {}
		for id: String in leaves:
			if pick.is_empty() or pick.has(id.get_slice("_", 0)):
				await _sheet("v_door_" + id, leaves[id], 64, Vector2i(100, 120), Vector2i(50, 84), 1, false)
		var holes: Dictionary = made.holes(_others())
		for id: String in holes:
			if not pick.is_empty() and not pick.has(id.get_slice("_", 0)):
				continue
			var v: Dictionary = holes[id]
			var r := Vector2(v["l"], v["w"]).length() * 0.5 * 45.2548
			var foot := Vector2i(ceili(r) + 6, ceili(r * 0.5 + v["h"]) + 8)
			var cell := Vector2i(ceili((r * 2.0 + 12.0) / 20.0) * 20, ceili((foot.y + r * 0.5 + 8.0) / 20.0) * 20)
			_door = v["cave"]
			for k in 2:
				if not only in ["", ["in", "jamb"][k]]:
					continue
				_door["carve"] = k + 1
				await _sheet(["v_in_", "v_jamb_"][k] + id, v["parts"], v["n"], cell, foot, 1, false)
			_door = {}
	if part == "paint":
		# 차에 칠하는 무늬. 칠한 쇠에만 그려요 (armor_parts.gd의 PATTERNS)
		var made: Object = load(get_script().resource_path.get_base_dir() + "/armor_parts.gd").new()
		var all: Dictionary = made.coaches()
		for id: String in all:
			if args.size() > 2 and args[2] != "" and not args[2].split(",").has(id):
				continue
			var v: Dictionary = all[id]["car"]
			_coach = all[id]["dims"]
			var r := Vector2(v["l"], v["w"]).length() * 0.5 * 45.2548
			var foot := Vector2i(ceili(r) + 6, ceili(r * 0.5 + v["h"]) + 8)
			_cover = all[id]["all"]
			for k in made.PATTERNS.size() - (0 if _cover else 1):
				_art = k + 1
				await _sheet("v_arm_%s_%s" % [id, made.PATTERNS[k]], v["parts"], 32, Vector2i(ceili((r * 2.0 + 12.0) / 20.0) * 20, ceili((foot.y + r * 0.5 + 8.0) / 20.0) * 20), foot, 1, false)
		_art = 0
	if part == "wreck":
		# 부서진 차들. 열여섯 방향이면 충분해요. animals.py가 둘째 장에 모아요
		var all: Dictionary = load(get_script().resource_path.get_base_dir() + "/vehicles.gd").new().wrecks()
		for id: String in all:
			if args.size() > 2 and not args[2].split(",").has(id):
				continue
			var v: Dictionary = all[id]
			var r := Vector2(v["l"], v["w"]).length() * 0.5 * 45.2548
			var foot := Vector2i(ceili(r) + 8, ceili(r * 0.5 + v["h"]) + 10)
			_harm = v["harm"]
			await _sheet("w_" + id, v["parts"], 16, Vector2i(ceili((r * 2.0 + 16.0 + v["h"] * 0.8) / 20.0) * 20, ceili((foot.y + r * 0.5 + 10.0) / 20.0) * 20), foot, 1, true)
			_harm = {}
	quit()


## 얼마나 낡았는지 (prop.gdshader의 old). 방 안의 것은 덜 낡고, 비바람을 맞은 것은 더 낡아요
const SEAMED: Array[String] = ["car", "compact", "sports", "suv", "taxi", "police", "pickup"]
func _age(id: String) -> float:
	if id.begins_with("f_"):
		return 0.46
	if id.begins_with("v_door_"):
		return 0.45
	return 0.62 if id.begins_with("v_") else 0.78


## 한 물건을 n방향으로 찍어서 가로 8칸짜리 한 장으로 저장해요. way = 1이면 탈것 (앞 = +x)
const TOILET := [[0.29, 0.0, 0.71, 0.18, 12, 27, "c6cac6", O, 0.04], [0.27, 0.0, 0.73, 0.2, 26, 29, "d0d3ce", O, 0.03], [0.33, 0.18, 0.67, 0.62, 5, 13, "c4c8c4", O, 0.05, 3], [0.38, 0.2, 0.62, 0.5, 0, 9, "b9bdb9", O, 0.05], [0.32, 0.18, 0.68, 0.64, 11.5, 14, "d2d5d0", O, 0.03, 2]]


## 화장실 칸막이. 바닥에서 띄운 판, 문설주, 머리 위의 가로대. shut = 문을 닫은 칸
func _stall(shut: bool) -> Array:
	const PANEL := "6f8f98"
	const ALU := "a8aeb0"
	var out: Array = []
	for u: float in [0.0, 0.965]:
		out += [[u, 0.0, u + 0.035, 0.94, 7, 50, PANEL, O, 0.005], [u, 0.88, u + 0.035, 0.94, 0, 7, ALU, M, 0.005], [u, 0.03, u + 0.035, 0.09, 0, 7, ALU, M, 0.005]]
	out += [[0.0, 0.9, 0.17, 0.94, 7, 50, PANEL, O, 0.005], [0.83, 0.9, 1.0, 0.94, 7, 50, PANEL, O, 0.005], [0.0, 0.89, 1.0, 0.95, 50, 53, ALU, M, 0.005]]
	if shut:
		out += [[0.17, 0.905, 0.83, 0.935, 8, 48, "7d9da6", O, 0.005], [0.22, 0.935, 0.28, 0.96, 27, 31, ALU, M, 0.005], [0.235, 0.955, 0.265, 0.965, 28, 30, "b8362c", O, 0.002]]
	else:
		out += [[0.17, 0.28, 0.2, 0.9, 8, 48, "7d9da6", O, 0.005], [0.2, 0.34, 0.225, 0.4, 27, 31, ALU, M, 0.005]]
	return out


func _sheet(id: String, parts: Array, n: int, cell: Vector2i, foot: Vector2i, way: int, shadow := true) -> void:
	# 한 줄(8방향)씩 찍어서 이어 붙여요. 큰 차를 한꺼번에 찍으면 그래픽 카드가 힘들어해요
	var cols := mini(n, 8)
	var rows := ceili(n / 8.0)
	_view.size = Vector2i(cell.x * cols, cell.y) * SS
	while _rects.size() < 8:
		var r := ColorRect.new()
		r.material = ShaderMaterial.new()
		r.material.shader = _shader
		_view.add_child(r)
		_rects.append(r)
	var sheet := Image.create_empty(cell.x * cols * SS, cell.y * rows * SS, false, Image.FORMAT_RGBA8)
	for row in rows:
		for k in 8:
			var r := _rects[k]
			var i := row * 8 + k
			r.visible = i < n
			if i >= n:
				continue
			r.size = cell * SS
			r.position = Vector2(k * cell.x, 0) * SS
			_send(r.material, parts, i, n, way)
			var veh := (id.begins_with("v_") or id.begins_with("w_")) and not _spin
			r.material.set_shader_parameter("yaw", TAU * i / n)
			r.material.set_shader_parameter("old", _age(id))
			r.material.set_shader_parameter("seam", 1.0 if SEAMED.has(id.trim_prefix("v_in_").trim_prefix("v_jamb_").trim_prefix("v_").get_slice("_", 0)) else 0.0)
			r.material.set_shader_parameter("art", _art)
			r.material.set_shader_parameter("cover", 1 if _cover else 0)
			r.material.set_shader_parameter("coach", Vector4(_coach[0], _coach[1], _coach[2], _coach[3]))
			r.material.set_shader_parameter("coach2", Vector4(_coach[4], _coach[5], _coach[6], _coach[7]))
			for key: String in HARM:
				r.material.set_shader_parameter(key, _harm.get(key, HARM[key]))
			r.material.set_shader_parameter("carve", 0)
			for key: String in _door:
				r.material.set_shader_parameter(key, _door[key])
			for pair: Array in [["cell", Vector2(cell)], ["foot", Vector2(foot)], ["dirt", (0.1 if _harm.is_empty() else 0.75) if veh else _dirt], ["glossy", (1.0 if _harm.is_empty() else 0.35) if veh else 0.0],
					["far", _far], ["reach", 0.45 if id.begins_with("f_") else (0.9 if id.begins_with("s_") or id.begins_with("j_") else (3.2 if shadow else 0.0))]]:
				r.material.set_shader_parameter(pair[0], pair[1])
		for k in 2:
			await process_frame
		await RenderingServer.frame_post_draw
		var shot := _view.get_texture().get_image()
		shot.convert(Image.FORMAT_RGBA8)
		sheet.blit_rect(shot, Rect2i(Vector2i.ZERO, shot.get_size()), Vector2i(0, row * cell.y * SS))
	sheet.save_png("%s/%s-%d-%d-%d-%d-%d.png" % [_out, id, n, cell.x, cell.y, foot.x, foot.y])


## 큰 기계나 명물 하나를 제 크기(칸, 칸, 높이)에 맞는 그림으로. lays = 가로만(1) 또는 세로까지(2)
func _whole(id: String, made: Array, s: Array, lays: int, wing := 0) -> void:
	var shift := Vector2(0.5 - s[0] * 0.5, 0.5 - s[1] * 0.5)
	var parts: Array = made.map(func(q: Array) -> Array:
		var e := q.duplicate()
		if e[0] is Vector3:
			e[0] += Vector3(shift.x, shift.y, 0)
			e[1] += Vector3(shift.x, shift.y, 0)
			return e
		e[0] += shift.x
		e[2] += shift.x
		e[1] += shift.y
		e[3] += shift.y
		return e)
	var side: float = (s[0] + s[1]) * 16.0 + 14.0 + wing
	var foot := Vector2i(ceili(side), ceili(s[2] + (s[0] + s[1]) * 8.0) + 8)
	var cell := Vector2i(foot.x * 2 + 8, foot.y + ceili((s[0] + s[1]) * 8.0) + 10)
	_far = 6.0 + s[2] / 60.0 + (s[0] + s[1]) * 0.7
	for k in lays:
		_lay = k
		await _big("m_%s_%d" % [id, k], parts, cell, foot)
	_lay = 0


## 큰 기계 하나. 가로로 긴 띠로 나눠 찍어요 (한 번에 찍으면 그래픽 카드가 멈출 수 있어요)
func _big(id: String, parts: Array, cell: Vector2i, foot: Vector2i) -> void:
	const BAND := 40
	_view.size = Vector2i(cell.x, BAND) * SS
	for r in _rects:
		r.visible = false
	var r := ColorRect.new()
	r.material = ShaderMaterial.new()
	r.material.shader = _shader
	r.size = cell * SS
	_view.add_child(r)
	_send(r.material, parts, 0, 1, 0)
	r.material.set_shader_parameter("old", _age(id))
	for key: String in HARM:
		r.material.set_shader_parameter(key, HARM[key])
	for pair: Array in [["cell", Vector2(cell)], ["foot", Vector2(foot)], ["dirt", 0.35], ["glossy", 0.0], ["far", _far], ["reach", 0.9]]:
		r.material.set_shader_parameter(pair[0], pair[1])
	var sheet := Image.create_empty(cell.x * SS, cell.y * SS, false, Image.FORMAT_RGBA8)
	for y in range(0, cell.y, BAND):
		r.position = Vector2(0, -y * SS)
		for k in 2:
			await process_frame
		await RenderingServer.frame_post_draw
		var shot := _view.get_texture().get_image()
		shot.convert(Image.FORMAT_RGBA8)
		sheet.blit_rect(shot, Rect2i(Vector2i.ZERO, shot.get_size()), Vector2i(0, y * SS))
	r.queue_free()
	sheet.save_png("%s/%s-%d-%d-%d-%d-%d.png" % [_out, id, 1, cell.x, cell.y, foot.x, foot.y])


func _send(mat: ShaderMaterial, parts: Array, i: int, n: int, way: int) -> void:
	var a: Array[Vector4] = []
	var b: Array[Vector4] = []
	var c: Array[Vector4] = []
	var d: Array[Vector4] = []
	# 가구의 rot: 0 = 벽이 북쪽, 1 = 동쪽, 2 = 남쪽, 3 = 서쪽
	var turn: float = TAU * i / n if way == 1 else [0.0, PI * 0.5, 0.0, 0.0][i]
	for p: Array in parts:
		if p[0] is Vector3:                # 둥근 막대 [한끝, 다른 끝, 굵기, 굵기, 색, 재질, 녹아 붙는 정도]
			for e: Array in [[p[0], p[2], a], [p[1], p[3], b]]:
				var at := Vector2(e[0].x - 0.5, e[0].y - 0.5)
				if _lay == 1:
					at = Vector2(at.y, at.x)
				if _spin:
					at = Vector2(e[0].x, e[0].y).rotated(turn)
				e[2].append(Vector4(at.x, at.y, e[0].z / ZPX, e[1]))
			var tone := Color(String(p[4]))
			c.append(Vector4(8.0 + p[6] * 0.5, p[5], 0.0, 0.0))
			d.append(Vector4(tone.r, tone.g, tone.b, 0.0))
			continue
		var mid := Vector2((p[0] + p[2]) * 0.5 - (0.0 if way else 0.5), (p[1] + p[3]) * 0.5 - (0.0 if way else 0.5))
		var half := Vector2(absf(p[2] - p[0]) * 0.5, absf(p[3] - p[1]) * 0.5)
		var ang := 0.0
		if way == 1:
			mid = mid.rotated(turn)
			ang = turn + (p[13] if p.size() > 13 else 0.0)
		else:
			match 3 if _lay == 1 else i:
				1: mid = Vector2(-mid.y, mid.x); ang = PI * 0.5
				2: mid = Vector2(mid.x, -mid.y); ang = PI
				3: mid = Vector2(mid.y, mid.x); ang = PI * 0.5
			if p.size() > 13:
				ang += p[13] * (-1.0 if _lay == 1 else 1.0)
		var z0: float = p[4] / ZPX
		var z1: float = p[5] / ZPX
		var kind: float = p[9] if p.size() > 9 else 0
		var round_k: float = p[8] if p.size() > 8 else 0.012
		var h := Vector3(half.x, half.y, (z1 - z0) * 0.5)
		var col := Color(String(p[6]))
		a.append(Vector4(mid.x, mid.y, (z0 + z1) * 0.5, ang))
		b.append(Vector4(h.x, h.y, h.z, minf(round_k, minf(h.x, minf(h.y, h.z)) * 0.98)))
		var thin: float = p[10] if p.size() > 10 else 0.0
		c.append(Vector4(kind, p[7], thin, p[12] if p.size() > 12 else thin))
		d.append(Vector4(col.r, col.g, col.b, p[11] if p.size() > 11 else 0.0))
	assert(a.size() <= 480, "조각이 너무 많아요")
	mat.set_shader_parameter("count", a.size())
	mat.set_shader_parameter("c0", a)
	mat.set_shader_parameter("c1", b)
	mat.set_shader_parameter("c2", c)
	mat.set_shader_parameter("c3", d)


# ---------------------------------------------------------------- 가구

## 가로로 늘어선 작은 물건들 (책, 통조림)
func _row(u0: float, u1: float, v0: float, v1: float, z: float, tall: float, n: int, cols: Array, mat: int, salt: int, kind := 0) -> Array:
	var r := RandomNumberGenerator.new()
	r.seed = salt * 977 + 5
	var out: Array = []
	var step := (u1 - u0) / n
	for i in n:
		if r.randf() < 0.24:
			continue
		var t := tall * r.randf_range(0.72, 1.0)
		out.append([u0 + step * i + 0.004, v0, u0 + step * (i + 0.92), v1 - r.randf() * 0.04, z, z + t, cols[r.randi() % cols.size()], mat, 0.01, kind])
	return out


func _legs(u0: float, v0: float, u1: float, v1: float, z: float, col: String, w := 0.05) -> Array:
	return [[u0, v0, u0 + w, v0 + w, 0, z, col, W], [u1 - w, v0, u1, v0 + w, 0, z, col, W], [u0, v1 - w, u0 + w, v1, 0, z, col, W], [u1 - w, v1 - w, u1, v1, 0, z, col, W]]


func _furniture() -> Dictionary:
	var books := ["7a2f2b", "2f4a63", "8a6f35", "3c5240", "57434f", "8b8474", "3b3633"]
	var cans := ["8f3f36", "b08a3e", "3f6a86", "5a7a4c", "a8a294", "7a5a3a"]
	var f := {
		"bed": [[0.06, 0.0, 0.94, 0.07, 0, 26, "5c4129", W, 0.03], [0.06, 0.06, 0.94, 0.97, 2, 10, "54402b", W], [0.08, 0.07, 0.92, 0.95, 9, 16, "b9b1a0", C, 0.06],
			[0.2, 0.1, 0.8, 0.31, 14, 21, "cfc8b8", C, 0.09], [0.06, 0.38, 0.94, 0.97, 9, 18, "47597a", C, 0.07], [0.07, 0.36, 0.93, 0.46, 15, 20, "8d97a6", C, 0.05]] + _legs(0.07, 0.06, 0.93, 0.96, 4, "3d2d1e", 0.07),
		"wardrobe": [[0.08, 0.0, 0.92, 0.44, 2, 52, "664629", W], [0.05, 0.0, 0.95, 0.47, 51, 55, "543820", W], [0.11, 0.42, 0.485, 0.46, 6, 48, "735130", W], [0.515, 0.42, 0.89, 0.46, 6, 48, "6d4c2d", W],
			[0.45, 0.46, 0.47, 0.485, 25, 31, "a08a55", M], [0.53, 0.46, 0.55, 0.485, 25, 31, "a08a55", M], [0.08, 0.02, 0.92, 0.43, 0, 3, "33241a", W]],
		"fridge": [[0.18, 0.0, 0.82, 0.48, 2, 50, "b9bdb8", M, 0.05], [0.19, 0.47, 0.81, 0.52, 4, 30, "c4c8c2", M, 0.03], [0.19, 0.47, 0.81, 0.52, 32, 49, "c4c8c2", M, 0.03],
			[0.74, 0.52, 0.77, 0.55, 14, 28, "5a5f62", M], [0.74, 0.52, 0.77, 0.55, 34, 43, "5a5f62", M], [0.3, 0.515, 0.4, 0.53, 38, 43, "b0593f", O], [0.45, 0.515, 0.53, 0.53, 36, 40, "c9b04f", O]],
		"counter": [[0.03, 0.0, 0.97, 0.48, 0, 21, "6f5233", W], [0.0, 0.0, 1.0, 0.54, 21, 24, "a39b8a", O, 0.02], [0.06, 0.47, 0.48, 0.5, 3, 19, "7d5d3a", W], [0.52, 0.47, 0.94, 0.5, 3, 19, "785936", W],
			[0.4, 0.5, 0.43, 0.52, 12, 16, "b0a27a", M], [0.57, 0.5, 0.6, 0.52, 12, 16, "b0a27a", M], [0.12, 0.12, 0.3, 0.3, 24, 29, "8a9294", M, 0.02, 2], [0.62, 0.1, 0.7, 0.18, 24, 35, "4d6a4c", G, 0.02, 2], [0.78, 0.18, 0.9, 0.36, 24, 27, "7a5a38", W]],
		"stove": [[0.12, 0.0, 0.88, 0.48, 0, 22, "8e9290", M, 0.03], [0.13, 0.02, 0.87, 0.47, 22, 23.5, "24262a", M], [0.12, 0.0, 0.88, 0.06, 23, 34, "7b807f", M], [0.2, 0.47, 0.8, 0.5, 4, 14, "16181b", G],
			[0.22, 0.49, 0.78, 0.52, 16, 17.5, "b5b8b3", M], [0.18, 0.1, 0.42, 0.34, 23, 25, "3a3c40", M, 0.01, 2], [0.56, 0.12, 0.82, 0.38, 24, 33, "6d6a63", M, 0.03, 2], [0.62, 0.36, 0.67, 0.52, 30, 32, "2b2b2b", M]],
		"table": [[0.08, 0.14, 0.92, 0.88, 17, 20, "7d5c37", W, 0.02], [0.36, 0.36, 0.6, 0.6, 20, 21.5, "bdb7a6", O, 0.02, 2], [0.66, 0.3, 0.75, 0.39, 20, 32, "3f5a44", G, 0.02, 2], [0.24, 0.62, 0.42, 0.74, 20, 20.8, "a89f87", O]] + _legs(0.12, 0.18, 0.88, 0.84, 17, "4b3621", 0.07),
		"sofa": [[0.04, 0.0, 0.96, 0.2, 4, 29, "4d5f4c", C, 0.08], [0.05, 0.1, 0.95, 0.72, 3, 12, "46573f", C, 0.05], [0.18, 0.2, 0.5, 0.72, 11, 17, "5a6e55", C, 0.07], [0.5, 0.2, 0.82, 0.72, 11, 17, "586b53", C, 0.07],
			[0.04, 0.08, 0.18, 0.73, 4, 21, "4a5b47", C, 0.06], [0.82, 0.08, 0.96, 0.73, 4, 21, "4a5b47", C, 0.06], [0.22, 0.2, 0.42, 0.33, 15, 27, "8a5a3f", C, 0.08]],
		"tv": [[0.12, 0.04, 0.88, 0.42, 3, 15, "54391f", W], [0.16, 0.4, 0.48, 0.44, 5, 13, "644627", W], [0.52, 0.4, 0.84, 0.44, 5, 13, "644627", W], [0.4, 0.16, 0.6, 0.28, 15, 18, "1c1e21", M],
			[0.14, 0.17, 0.86, 0.23, 18, 43, "15171a", M, 0.02], [0.17, 0.225, 0.83, 0.24, 20.5, 41, "26333d", G]] + _legs(0.13, 0.05, 0.87, 0.41, 4, "3a2817"),
		"bookshelf": [[0.05, 0.0, 0.95, 0.05, 0, 54, "4b3520", W], [0.03, 0.0, 0.09, 0.34, 0, 55, "5d4228", W], [0.91, 0.0, 0.97, 0.34, 0, 55, "5d4228", W], [0.03, 0.0, 0.97, 0.35, 53, 56, "664a2d", W],
			[0.05, 0.0, 0.95, 0.33, 0, 4, "5d4228", W], [0.05, 0.0, 0.95, 0.33, 17, 19.5, "5d4228", W], [0.05, 0.0, 0.95, 0.33, 34, 36.5, "5d4228", W]]
			+ _row(0.1, 0.9, 0.06, 0.29, 4, 12, 12, books, O, 1) + _row(0.1, 0.9, 0.06, 0.29, 19.5, 13, 12, books, O, 2) + _row(0.1, 0.9, 0.06, 0.29, 36.5, 14, 12, books, O, 3),
		"desk": [[0.03, 0.03, 0.97, 0.63, 18, 21, "7f6040", W, 0.015], [0.62, 0.06, 0.94, 0.6, 2, 18, "6b4f33", W], [0.65, 0.59, 0.91, 0.62, 3.5, 9.5, "775a3b", W], [0.65, 0.59, 0.91, 0.62, 11, 17, "775a3b", W], [0.05, 0.06, 0.12, 0.6, 0, 18, "6b4f33", W],
			[0.42, 0.14, 0.56, 0.24, 21, 24, "24262a", M], [0.27, 0.15, 0.71, 0.2, 23, 40, "1a1c20", M, 0.02], [0.3, 0.195, 0.68, 0.21, 25.5, 38, "34505e", G], [0.32, 0.36, 0.64, 0.48, 21, 22.5, "3b3d42", M], [0.76, 0.2, 0.92, 0.42, 21, 22.5, "b7b09c", O], [0.1, 0.18, 0.17, 0.25, 21, 26, "8f4a3a", O, 0.01, 2]],
		"toilet": TOILET,
		# 세면대: 받침 기둥, 그릇, 수도꼭지, 낮은 등판, 비누통. 거울은 없어요 (앞벽에 걸면 뒷면이 모니터처럼 보였어요)
		"sink": [[0.38, 0.02, 0.62, 0.24, 0, 3, "c4c8c4", O, 0.04], [0.41, 0.03, 0.59, 0.21, 2, 15, "c4c8c4", O, 0.05], [0.3, 0.0, 0.7, 0.3, 13, 18, "c4c8c4", O, 0.05], [0.2, 0.0, 0.8, 0.45, 17, 23, "d4d8d4", O, 0.08], [0.28, 0.13, 0.72, 0.39, 22, 23.6, "88918f", O, 0.05], [0.2, 0.0, 0.8, 0.05, 22, 26, "d4d8d4", O, 0.02],
			[0.47, 0.05, 0.53, 0.09, 23, 30, "c4cacc", M, 0.01], [0.475, 0.06, 0.525, 0.22, 28, 30, "c4cacc", M, 0.01], [0.68, 0.06, 0.76, 0.14, 23, 28, "7fb0a4", O, 0.02]],
		# 화장실 한 칸: 양쪽 칸막이와 반쯤 열린 문, 안에 변기. 나란히 놓으면 이어져요
		"stall": _stall(false) + TOILET,
		"stallb": _stall(true) + TOILET,
		"shelf": [[0.04, 0.04, 0.96, 0.1, 0, 44, "666c6c", M], [0.04, 0.04, 0.96, 0.5, 0, 4, "7a807e", M], [0.04, 0.04, 0.96, 0.48, 17, 19, "7a807e", M], [0.04, 0.04, 0.96, 0.44, 32, 34, "7a807e", M], [0.03, 0.04, 0.07, 0.5, 0, 45, "585e5e", M], [0.93, 0.04, 0.97, 0.5, 0, 45, "585e5e", M]]
			+ _row(0.09, 0.91, 0.14, 0.46, 4, 11, 9, cans, O, 4) + _row(0.09, 0.91, 0.14, 0.42, 19, 10, 10, cans, O, 5) + _row(0.09, 0.91, 0.14, 0.4, 34, 9, 9, cans, O, 6),
		"register": [[0.02, 0.08, 0.98, 0.54, 0, 21, "5f4629", W], [0.0, 0.05, 1.0, 0.6, 21, 24, "93805f", W, 0.015], [0.06, 0.53, 0.48, 0.56, 3, 19, "6a4f2f", W], [0.52, 0.53, 0.94, 0.56, 3, 19, "6a4f2f", W], [0.34, 0.16, 0.68, 0.46, 24, 32, "2d3034", M, 0.03, 0, 0.12], [0.38, 0.16, 0.64, 0.22, 31, 40, "33373b", M], [0.4, 0.215, 0.62, 0.23, 33, 38.5, "5a7a58", G], [0.08, 0.2, 0.2, 0.4, 24, 31, "9a5a3a", O]],
		"rack": [[0.05, 0.05, 0.1, 0.1, 0, 48, "5d6362", M], [0.9, 0.05, 0.95, 0.1, 0, 48, "5d6362", M], [0.05, 0.45, 0.1, 0.5, 0, 48, "5d6362", M], [0.9, 0.45, 0.95, 0.5, 0, 48, "5d6362", M], [0.05, 0.05, 0.95, 0.5, 4, 6, "767c7a", M], [0.05, 0.05, 0.95, 0.5, 23, 25, "767c7a", M], [0.05, 0.05, 0.95, 0.5, 44, 46, "767c7a", M],
			[0.14, 0.1, 0.44, 0.44, 6, 18, "8d6f48", O], [0.52, 0.1, 0.72, 0.42, 6, 14, "4d5a63", M], [0.76, 0.14, 0.88, 0.34, 6, 17, "7a3f34", M, 0.02, 2], [0.16, 0.12, 0.38, 0.4, 25, 34, "5b5f58", M], [0.48, 0.1, 0.84, 0.44, 25, 38, "967650", O], [0.2, 0.12, 0.5, 0.4, 46, 54, "8a6c46", O]],
		"crates": [[0.06, 0.06, 0.56, 0.56, 0, 20, "7c5f3b", W], [0.04, 0.545, 0.58, 0.58, 1, 5, "8e6d45", W], [0.04, 0.545, 0.58, 0.58, 15, 19, "8e6d45", W], [0.46, 0.44, 0.92, 0.9, 0, 16, "72563a", W], [0.44, 0.885, 0.94, 0.915, 1, 4.5, "84663f", W], [0.44, 0.885, 0.94, 0.915, 11.5, 15, "84663f", W], [0.905, 0.42, 0.935, 0.92, 11.5, 15, "84663f", W], [0.13, 0.12, 0.5, 0.48, 20, 35, "866741", W, 0.01], [0.62, 0.12, 0.9, 0.36, 0, 11, "8f7550", O]],
		"cabinet": [[0.18, 0.0, 0.82, 0.42, 0, 42, "6d7472", M, 0.02], [0.21, 0.41, 0.79, 0.45, 2, 14, "7b8280", M], [0.21, 0.41, 0.79, 0.45, 15.5, 27.5, "7b8280", M], [0.21, 0.41, 0.79, 0.48, 29, 41, "7b8280", M], [0.43, 0.45, 0.57, 0.47, 9, 11, "a9aca6", M], [0.43, 0.45, 0.57, 0.47, 22, 24, "a9aca6", M], [0.43, 0.48, 0.57, 0.5, 35.5, 37.5, "a9aca6", M], [0.26, 0.08, 0.6, 0.32, 42, 46, "a39a82", O]],
		"locker": [[0.08, 0.04, 0.92, 0.44, 0, 48, "4c5c66", M, 0.015]],
		"gunrack": [[0.06, 0.02, 0.94, 0.3, 0, 40, "3a2c20", W], [0.08, 0.28, 0.92, 0.4, 0, 6, "46362a", W], [0.08, 0.28, 0.92, 0.36, 24, 27, "46362a", W], [0.04, 0.0, 0.96, 0.42, 39, 42, "4d3b2c", W]],
		"armyrack": [[0.05, 0.04, 0.95, 0.42, 0, 5, "4a5038", M], [0.05, 0.04, 0.95, 0.42, 18, 20, "4a5038", M], [0.05, 0.04, 0.95, 0.42, 36, 38, "4a5038", M], [0.04, 0.03, 0.08, 0.43, 0, 39, "3c4230", M], [0.92, 0.03, 0.96, 0.43, 0, 39, "3c4230", M], [0.12, 0.08, 0.48, 0.38, 5, 15, "535a3c", M, 0.02], [0.54, 0.08, 0.88, 0.38, 5, 13, "4a5135", M, 0.02], [0.12, 0.1, 0.4, 0.36, 20, 31, "5d6444", W], [0.5, 0.1, 0.86, 0.38, 20, 29, "535a3c", M, 0.02], [0.3, 0.1, 0.7, 0.36, 38, 46, "5a6142", W]],
		"firerack": [[0.06, 0.03, 0.94, 0.12, 0, 42, "7a2f28", M], [0.06, 0.03, 0.94, 0.42, 0, 4, "6a2a24", M], [0.06, 0.03, 0.94, 0.4, 38, 41, "6a2a24", M], [0.12, 0.12, 0.42, 0.26, 10, 34, "a5813a", C, 0.06], [0.56, 0.12, 0.86, 0.26, 10, 34, "9d7a36", C, 0.06], [0.14, 0.16, 0.38, 0.4, 4, 11, "2a2a2c", O, 0.05], [0.6, 0.16, 0.76, 0.32, 4, 20, "a23228", M, 0.04, 2]],
		"toolbench": [[0.04, 0.05, 0.96, 0.52, 16, 19, "6b4e30", W], [0.08, 0.04, 0.92, 0.08, 19, 40, "5a432b", W], [0.08, 0.1, 0.92, 0.46, 5, 7, "594028", W], [0.14, 0.14, 0.4, 0.4, 19, 25, "8a3a30", M, 0.02], [0.6, 0.16, 0.74, 0.36, 19, 28, "53595b", M], [0.18, 0.08, 0.2, 0.1, 24, 36, "8d9291", M], [0.3, 0.08, 0.34, 0.1, 26, 37, "7a5636", W], [0.29, 0.08, 0.38, 0.105, 34, 38, "8d9291", M], [0.5, 0.08, 0.53, 0.1, 24, 37, "8d9291", M], [0.66, 0.08, 0.82, 0.1, 28, 36, "8a8f8e", M, 0.02, 4], [0.4, 0.12, 0.62, 0.4, 7, 14, "4d5a63", M]] + _legs(0.06, 0.07, 0.94, 0.5, 16, "4c371f", 0.08),
		"machine": [[0.05, 0.05, 0.95, 0.78, 0, 20, "4a5a55", M, 0.03], [0.12, 0.1, 0.54, 0.62, 20, 38, "586a64", M, 0.03], [0.16, 0.615, 0.5, 0.64, 24, 34, "1d2426", G], [0.62, 0.24, 0.84, 0.46, 20, 30, "8f7a34", M, 0.02, 2], [0.66, 0.28, 0.8, 0.42, 30, 34, "3a3f40", M, 0.02, 2], [0.58, 0.56, 0.9, 0.72, 20, 24, "33393a", M, 0.02, 0, 0.2], [0.62, 0.6, 0.67, 0.65, 24, 26, "a5382c", O], [0.72, 0.6, 0.77, 0.65, 24, 26, "4d8a4a", O], [0.2, 0.2, 0.3, 0.3, 38, 48, "6b6f6e", M, 0.02, 2]],
		"pallet": [[0.04, 0.05, 0.96, 0.13, 3, 5, "80633e", W], [0.04, 0.25, 0.96, 0.33, 3, 5, "7a5e3b", W], [0.04, 0.45, 0.96, 0.53, 3, 5, "80633e", W], [0.04, 0.65, 0.96, 0.73, 3, 5, "775b39", W], [0.04, 0.84, 0.96, 0.92, 3, 5, "80633e", W], [0.05, 0.05, 0.15, 0.92, 0, 3, "5f482c", W], [0.85, 0.05, 0.95, 0.92, 0, 3, "5f482c", W],
			[0.1, 0.1, 0.5, 0.46, 5, 21, "93764f", O, 0.015], [0.52, 0.1, 0.9, 0.46, 5, 24, "8b6f4a", O, 0.015], [0.1, 0.5, 0.5, 0.86, 5, 18, "9a7c54", O, 0.015], [0.53, 0.5, 0.88, 0.84, 5, 20, "8d714b", O, 0.015], [0.22, 0.2, 0.62, 0.56, 22, 35, "94774f", O, 0.015], [0.27, 0.095, 0.32, 0.87, 5, 21.5, "b3a27c", O]],
		"pc": [[0.06, 0.05, 0.94, 0.5, 15, 18, "33363c", W, 0.015], [0.06, 0.05, 0.11, 0.48, 0, 15, "26282d", W], [0.89, 0.05, 0.94, 0.48, 0, 15, "26282d", W], [0.44, 0.12, 0.56, 0.22, 18, 21, "1a1c1f", M], [0.24, 0.13, 0.76, 0.18, 20, 38, "16181b", M, 0.02], [0.27, 0.175, 0.73, 0.19, 22.5, 36, "2f5262", G], [0.3, 0.32, 0.62, 0.43, 18, 19.5, "202226", M], [0.8, 0.12, 0.9, 0.42, 0, 13, "1d1f23", M], [0.32, 0.62, 0.68, 0.94, 9, 13, "3a2a2c", C, 0.05], [0.33, 0.88, 0.67, 0.96, 13, 30, "40292c", C, 0.05], [0.47, 0.75, 0.53, 0.81, 0, 9, "2a2c30", M, 0.01, 2], [0.34, 0.75, 0.66, 0.8, 0, 2.5, "2a2c30", M], [0.47, 0.62, 0.53, 0.94, 0, 2.5, "2a2c30", M]],
		"karaoke": [[0.12, 0.05, 0.88, 0.38, 0, 20, "2a2430", M, 0.02], [0.1, 0.1, 0.9, 0.17, 20, 42, "17151b", M, 0.02], [0.14, 0.165, 0.86, 0.18, 22.5, 39.5, "5c3a62", G], [0.16, 0.37, 0.4, 0.4, 3, 17, "18161c", C], [0.6, 0.37, 0.84, 0.4, 3, 17, "18161c", C], [0.46, 0.37, 0.54, 0.39, 8, 13, "9a3f7a", X], [0.2, 0.44, 0.24, 0.48, 0, 27, "55585a", M, 0.01, 2], [0.18, 0.42, 0.26, 0.5, 27, 32, "2a2a2c", M, 0.03, 3]],
		"bar": [[0.05, 0.02, 0.95, 0.08, 0, 48, "3d271b", W], [0.03, 0.0, 0.08, 0.38, 0, 49, "4a3022", W], [0.92, 0.0, 0.97, 0.38, 0, 49, "4a3022", W], [0.05, 0.02, 0.95, 0.38, 0, 14, "452d20", W], [0.05, 0.02, 0.95, 0.34, 29, 31, "4a3022", W], [0.03, 0.0, 0.97, 0.39, 47, 50, "52362a", W]]
			+ _row(0.1, 0.9, 0.16, 0.28, 14, 12, 9, ["3f6a48", "7d4f28", "6b2e2c", "54676e", "8a7a48"], G, 11, 2) + _row(0.1, 0.9, 0.14, 0.26, 31, 13, 9, ["3f6a48", "7d4f28", "6b2e2c", "54676e", "8a7a48"], G, 12, 2),
		"display": [[0.12, 0.1, 0.88, 0.72, 0, 15, "4f4130", W, 0.02], [0.1, 0.08, 0.9, 0.74, 14, 17, "63523c", W], [0.4, 0.32, 0.6, 0.5, 17, 25, "a5864a", M, 0.03, 2], [0.36, 0.28, 0.64, 0.54, 17, 19, "3b3029", C], [0.42, 0.34, 0.58, 0.48, 24, 32, "a5864a", M, 0.03, 3], [0.14, 0.12, 0.17, 0.15, 17, 33, "5a6468", M], [0.83, 0.12, 0.86, 0.15, 17, 33, "5a6468", M], [0.14, 0.67, 0.17, 0.7, 17, 33, "5a6468", M], [0.83, 0.67, 0.86, 0.7, 17, 33, "5a6468", M], [0.12, 0.1, 0.88, 0.72, 33, 34.5, "7c979c", G]],
		"schooldesk": [[0.18, 0.1, 0.82, 0.46, 15, 17.5, "8d6b42", W, 0.015], [0.22, 0.14, 0.25, 0.17, 0, 15, "565b5e", M], [0.75, 0.14, 0.78, 0.17, 0, 15, "565b5e", M], [0.22, 0.4, 0.25, 0.43, 0, 15, "565b5e", M], [0.75, 0.4, 0.78, 0.43, 0, 15, "565b5e", M], [0.24, 0.16, 0.76, 0.42, 10, 11.5, "6a6f70", M], [0.36, 0.18, 0.54, 0.32, 17.5, 19, "a89f87", O],
			[0.32, 0.6, 0.68, 0.88, 9, 11, "7c5c39", W, 0.02], [0.33, 0.86, 0.67, 0.89, 17, 25, "7c5c39", W], [0.33, 0.61, 0.36, 0.64, 0, 9, "565b5e", M], [0.64, 0.61, 0.67, 0.64, 0, 9, "565b5e", M], [0.33, 0.86, 0.36, 0.89, 0, 19, "565b5e", M], [0.64, 0.86, 0.67, 0.89, 0, 19, "565b5e", M]],
		"blackboard": [[0.02, 0.01, 0.98, 0.06, 14, 44, "5f452b", W], [0.05, 0.055, 0.95, 0.08, 17, 41, "2c4538", O], [0.03, 0.06, 0.97, 0.14, 13, 15, "6b4e31", W], [0.2, 0.078, 0.44, 0.085, 33, 34, "9fb0a4", O], [0.2, 0.078, 0.36, 0.085, 29, 30, "8fa094", O], [0.6, 0.078, 0.74, 0.085, 24, 34, "4a6355", O], [0.4, 0.08, 0.5, 0.12, 15, 17, "8a7a5a", C]],
		"grill": [[0.1, 0.14, 0.9, 0.84, 15, 18, "5f452c", W, 0.02], [0.42, 0.4, 0.58, 0.58, 0, 15, "3a3c3e", M, 0.02, 2], [0.32, 0.3, 0.68, 0.68, 17.5, 20, "26282a", M, 0.02, 2], [0.36, 0.34, 0.64, 0.64, 20, 20.8, "55504a", M, 0.01, 2], [0.14, 0.2, 0.27, 0.33, 18, 21, "b0ab9c", O, 0.02, 2], [0.72, 0.62, 0.85, 0.75, 18, 21, "b0ab9c", O, 0.02, 2], [0.74, 0.24, 0.81, 0.31, 18, 29, "466a4c", G, 0.02, 2]],
		"bench": [[0.05, 0.14, 0.95, 0.22, 10, 12, "71553a", W], [0.05, 0.25, 0.95, 0.33, 10, 12, "765a3d", W], [0.05, 0.36, 0.95, 0.44, 10, 12, "71553a", W], [0.05, 0.08, 0.95, 0.12, 15, 20, "765a3d", W], [0.05, 0.06, 0.95, 0.1, 22, 27, "71553a", W], [0.12, 0.06, 0.17, 0.44, 0, 10, "3e4346", M], [0.83, 0.06, 0.88, 0.44, 0, 10, "3e4346", M], [0.12, 0.06, 0.17, 0.1, 0, 27, "3e4346", M], [0.83, 0.06, 0.88, 0.1, 0, 27, "3e4346", M]],
		"firstaid": [[0.13, 0.02, 0.87, 0.34, 0, 40, "bcbfb8", M, 0.03], [0.16, 0.33, 0.49, 0.36, 3, 37, "c7cac2", M], [0.51, 0.33, 0.84, 0.36, 3, 37, "c7cac2", M], [0.44, 0.36, 0.56, 0.375, 15, 31, "9a2f28", O], [0.34, 0.36, 0.66, 0.375, 20, 26, "9a2f28", O]],
		# 병원
		"medbed": [[0.1, 0.02, 0.9, 0.06, 6, 30, "aeb6b8", M, 0.03], [0.1, 0.94, 0.9, 0.98, 6, 24, "aeb6b8", M, 0.03], [0.1, 0.05, 0.9, 0.95, 11, 14, "8b9496", M], [0.12, 0.06, 0.88, 0.94, 14, 19, "dfe5e6", C, 0.05],
			[0.24, 0.09, 0.76, 0.28, 18, 24, "f2f4f2", C, 0.08], [0.11, 0.42, 0.89, 0.94, 15, 21, "7fb0b8", C, 0.06], [0.11, 0.39, 0.89, 0.46, 18, 22, "e6eceb", C, 0.04], [0.07, 0.3, 0.1, 0.62, 18, 27, "c5cccd", M, 0.02], [0.9, 0.3, 0.93, 0.62, 18, 27, "c5cccd", M, 0.02]] + _legs(0.12, 0.05, 0.88, 0.95, 11, "7d8688"),
		"medcart": [[0.2, 0.08, 0.8, 0.5, 4, 24, "d3dadb", M, 0.03], [0.23, 0.49, 0.77, 0.53, 6, 13, "3f8fa8", M, 0.02], [0.23, 0.49, 0.77, 0.53, 14.5, 22, "3f8fa8", M, 0.02], [0.18, 0.06, 0.82, 0.53, 24, 26, "b7c0c2", M],
			[0.26, 0.12, 0.54, 0.18, 28, 43, "23282c", M, 0.02], [0.29, 0.175, 0.51, 0.19, 30, 41, "2f8a5a", G], [0.38, 0.12, 0.42, 0.18, 26, 29, "23282c", M], [0.62, 0.24, 0.7, 0.32, 26, 32, "e4e6e2", O, 0.01, 2], [0.36, 0.32, 0.5, 0.44, 26, 28.5, "b03028", O],
			[0.87, 0.16, 0.89, 0.18, 0, 56, "a9b0b2", M], [0.82, 0.16, 0.94, 0.18, 55, 56.5, "a9b0b2", M], [0.82, 0.13, 0.9, 0.2, 43, 54, "cfe2e4", G, 0.03]],
		# 접수대: 병원, 호텔, 모텔
		"reception": [[0.0, 0.3, 1.0, 0.52, 0, 27, "7a5a3c", W, 0.01], [0.0, 0.26, 1.0, 0.58, 27, 30, "d8d4ca", O, 0.02], [0.03, 0.515, 0.97, 0.53, 5, 22, "a88458", W], [0.0, 0.52, 1.0, 0.54, 1, 3, "c9a45a", M],
			[0.0, 0.05, 1.0, 0.3, 17, 19.5, "93765a", W], [0.2, 0.18, 0.5, 0.22, 21, 34, "1a1c20", M, 0.02], [0.23, 0.17, 0.47, 0.185, 22.5, 32, "3b5a6a", G], [0.68, 0.36, 0.76, 0.44, 30, 33, "d2a84a", M, 0.03, 3], [0.82, 0.34, 0.92, 0.48, 30, 31, "ece8de", O]],
		# 옷 가게와 백화점
		"clothesrack": [[0.08, 0.26, 0.11, 0.3, 0, 44, "3a3d40", M], [0.89, 0.26, 0.92, 0.3, 0, 44, "3a3d40", M], [0.06, 0.12, 0.13, 0.46, 0, 2, "3a3d40", M], [0.87, 0.12, 0.94, 0.46, 0, 2, "3a3d40", M], [0.06, 0.26, 0.94, 0.3, 43, 45, "8a8f92", M]]
			+ _row(0.13, 0.87, 0.12, 0.46, 13, 28, 13, ["26303c", "a83a3a", "d8d2c4", "3f6a5a", "c08a3a", "6a4a6a", "8a9aa8"], C, 21),
		"mannequin": [[0.32, 0.14, 0.68, 0.5, 0, 2, "2b2d30", M, 0.02, 2], [0.42, 0.26, 0.49, 0.38, 2, 24, "2c3a52", C, 0.04], [0.51, 0.26, 0.58, 0.38, 2, 24, "2c3a52", C, 0.04], [0.37, 0.23, 0.63, 0.41, 22, 42, "b8452f", C, 0.07],
			[0.3, 0.26, 0.37, 0.38, 22, 41, "b8452f", C, 0.05], [0.63, 0.26, 0.7, 0.38, 22, 41, "b8452f", C, 0.05], [0.47, 0.29, 0.53, 0.35, 41, 45, "e6ddd0", O, 0.02, 2], [0.43, 0.25, 0.57, 0.39, 44, 54, "e6ddd0", O, 0.03, 3]],
		# 카페와 편의점
		"coffeebar": [[0.0, 0.04, 1.0, 0.5, 0, 22, "c3a27c", W, 0.01], [0.0, 0.02, 1.0, 0.55, 22, 25, "3a3633", O, 0.02], [0.02, 0.5, 0.98, 0.52, 3, 20, "a88660", W], [0.08, 0.1, 0.48, 0.4, 25, 39, "b9bfc1", M, 0.03], [0.1, 0.395, 0.46, 0.42, 33, 37, "2b2d30", M],
			[0.16, 0.38, 0.22, 0.46, 30, 32, "2b2d30", M], [0.32, 0.38, 0.38, 0.46, 30, 32, "2b2d30", M], [0.12, 0.14, 0.44, 0.34, 39, 42, "f0ece2", O, 0.02], [0.58, 0.1, 0.94, 0.42, 25, 37, "8fb0b4", G, 0.02], [0.62, 0.2, 0.7, 0.32, 37, 40, "d8a45a", O, 0.02], [0.76, 0.16, 0.86, 0.3, 37, 41, "7a4a2c", O, 0.03]],
		"cooler": [[0.08, 0.0, 0.92, 0.46, 0, 54, "d9dddd", M, 0.02], [0.12, 0.44, 0.88, 0.475, 5, 46, "39505a", G], [0.08, 0.44, 0.92, 0.48, 47, 53, "2f6fb8", O], [0.485, 0.45, 0.515, 0.485, 5, 46, "c4c9ca", M], [0.08, 0.44, 0.92, 0.48, 1, 4.5, "8e9698", M]]
			+ _row(0.14, 0.86, 0.44, 0.53, 6, 9, 11, ["c2362c", "2f8a4a", "e0a83a", "3a78b8", "e8e4da"], O, 31) + _row(0.14, 0.86, 0.44, 0.53, 20, 9, 11, ["c2362c", "2f8a4a", "e0a83a", "3a78b8", "e8e4da"], O, 32) + _row(0.14, 0.86, 0.44, 0.53, 34, 9, 11, ["c2362c", "2f8a4a", "e0a83a", "3a78b8", "e8e4da"], O, 33),
		# 호텔과 모텔의 큰 침대
		"hotelbed": [[0.0, 0.0, 1.0, 0.07, 0, 38, "5a3a2a", C, 0.04], [0.03, 0.06, 0.97, 0.98, 2, 9, "4a3224", W], [0.03, 0.06, 0.97, 0.97, 9, 18, "f0ede6", C, 0.06], [0.08, 0.09, 0.47, 0.28, 17, 25, "ffffff", C, 0.08], [0.53, 0.09, 0.92, 0.28, 17, 25, "ffffff", C, 0.08],
			[0.02, 0.36, 0.98, 0.98, 10, 20, "eae5da", C, 0.06], [0.015, 0.66, 0.985, 0.86, 11, 21.5, "8a2f3a", C, 0.04]],
	}
	for i in 3:
		var u := 0.1 + i * 0.27
		f["locker"].append([u, 0.43, u + 0.25, 0.46, 2, 46, "566873" if i != 1 else "52636d", M])
		f["locker"].append([u + 0.19, 0.455, u + 0.215, 0.475, 22, 27, "9a9f9c", M])
		for k in 3:
			f["locker"].append([u + 0.05, 0.455, u + 0.18, 0.465, 37 + k * 2.4, 38 + k * 2.4, "2b353b", M])
	for i in 5:
		var u := 0.14 + i * 0.165
		f["gunrack"].append([u, 0.3, u + 0.05, 0.36, 6, 18, "5b3d26", W, 0.02])
		f["gunrack"].append([u + 0.012, 0.31, u + 0.038, 0.34, 16, 37, "26282b", M])
	return f


# ---------------------------------------------------------------- 거점 시설과 물건

func _sites() -> Dictionary:
	var s := {
		"W": [[0.06, 0.12, 0.94, 0.86, 16, 19.5, "75552f", W, 0.015], [0.14, 0.2, 0.86, 0.78, 5, 7, "5f452b", W], [0.16, 0.22, 0.4, 0.42, 19.5, 26, "7d342b", M, 0.02], [0.62, 0.56, 0.84, 0.76, 19.5, 24, "52585a", M], [0.68, 0.6, 0.78, 0.72, 24, 30, "5e6466", M], [0.3, 0.6, 0.56, 0.64, 19.5, 21, "8d9291", M], [0.26, 0.58, 0.33, 0.66, 19.5, 22, "5b3d26", W], [0.48, 0.24, 0.7, 0.4, 19.5, 20.5, "a89f87", O], [0.3, 0.3, 0.6, 0.6, 7, 14, "6d5638", O]] + _legs(0.1, 0.16, 0.9, 0.82, 16, "533b20", 0.09),
		"G": [[0.16, 0.2, 0.84, 0.8, 3, 24, "4f5557", M, 0.04], [0.12, 0.16, 0.16, 0.84, 0, 28, "2f3335", M], [0.84, 0.16, 0.88, 0.84, 0, 28, "2f3335", M], [0.12, 0.16, 0.88, 0.2, 26, 28, "2f3335", M], [0.12, 0.8, 0.88, 0.84, 26, 28, "2f3335", M], [0.24, 0.26, 0.76, 0.74, 24, 29, "8a6f2c", M, 0.04], [0.46, 0.46, 0.54, 0.54, 29, 31, "26282a", M, 0.01, 2], [0.24, 0.79, 0.5, 0.82, 8, 19, "24272a", M], [0.56, 0.79, 0.64, 0.82, 13, 18, "a5813a", O], [0.68, 0.79, 0.76, 0.82, 13, 18, "7b2f28", O], [0.82, 0.3, 0.92, 0.4, 12, 32, "5b4a3e", M, 0.02, 2]],
		"P": [[0.05, 0.05, 0.95, 0.12, 0, 8, "5f4529", W], [0.05, 0.88, 0.95, 0.95, 0, 8, "5f4529", W], [0.05, 0.05, 0.12, 0.95, 0, 8, "5f4529", W], [0.88, 0.05, 0.95, 0.95, 0, 8, "5f4529", W], [0.1, 0.1, 0.9, 0.9, 0, 5.5, "3a2a1c", L, 0.03]],
		"S": [[0.05, 0.3, 0.95, 0.92, 0, 19, "6b4d2d", W], [0.02, 0.26, 0.98, 0.96, 19, 22, "80603a", W, 0.015], [0.07, 0.91, 0.93, 0.94, 3, 16, "7a5a36", W], [0.05, 0.3, 0.09, 0.34, 0, 50, "4b3620", W], [0.91, 0.3, 0.95, 0.34, 0, 50, "4b3620", W], [0.05, 0.88, 0.09, 0.92, 0, 44, "4b3620", W], [0.91, 0.88, 0.95, 0.92, 0, 44, "4b3620", W]],
		"D": [[0.12, 0.08, 0.88, 0.94, 2, 7, "564029", W], [0.1, 0.06, 0.9, 0.96, 6, 12, "7d7565", C, 0.06], [0.24, 0.1, 0.76, 0.3, 11, 17, "b5ad9c", C, 0.08], [0.09, 0.36, 0.91, 0.96, 6, 14, "b4b4b4", K, 0.06]],
		"A": [[0.2, 0.44, 0.8, 0.56, 0, 5, "3f4447", M], [0.44, 0.2, 0.56, 0.8, 0, 5, "3f4447", M], [0.36, 0.36, 0.64, 0.64, 3, 14, "4d5356", M, 0.03, 2], [0.4, 0.4, 0.6, 0.6, 13, 17, "33373a", M, 0.02, 2]],
		"L": [[0.46, 0.46, 0.54, 0.54, 0, 20, "565c5e", M, 0.01, 2], [0.3, 0.44, 0.7, 0.56, 0, 3, "44494b", M]],
		"T": [[0.2, 0.2, 0.95, 0.95, 0, 17, "5f4327", W], [0.16, 0.16, 0.98, 0.98, 17, 20, "75562f", W, 0.015], [0.28, 0.3, 0.48, 0.5, 20, 28, "8d6f48", O], [0.6, 0.3, 0.8, 0.46, 20, 25, "5b7a4c", O], [0.34, 0.66, 0.44, 0.76, 20, 29, "8f3f36", O, 0.01, 2], [0.5, 0.68, 0.6, 0.78, 20, 27, "a8a294", M, 0.01, 2], [0.7, 0.62, 0.88, 0.84, 20, 23, "3b5470", C, 0.04]],
		"crate": [[0.26, 0.26, 0.74, 0.74, 0, 16, "a8a8a8", P], [0.24, 0.72, 0.76, 0.76, 0, 4, "c0c0c0", P], [0.24, 0.72, 0.76, 0.76, 12, 16, "c0c0c0", P], [0.72, 0.24, 0.76, 0.76, 0, 4, "c0c0c0", P], [0.72, 0.24, 0.76, 0.76, 12, 16, "c0c0c0", P], [0.24, 0.24, 0.76, 0.76, 15.5, 18, "b4b4b4", P]],
		"crate_open": [[0.26, 0.26, 0.74, 0.3, 0, 13, "a8a8a8", P], [0.26, 0.7, 0.74, 0.74, 0, 13, "a8a8a8", P], [0.26, 0.26, 0.3, 0.74, 0, 13, "a8a8a8", P], [0.7, 0.26, 0.74, 0.74, 0, 13, "a8a8a8", P], [0.28, 0.28, 0.72, 0.72, 0, 3, "4a4a4a", P], [0.66, 0.1, 1.0, 0.5, 0, 2.5, "b0b0b0", P]],
		"drop": [[0.3, 0.34, 0.62, 0.64, 0, 13, "6b5a3e", C, 0.12, 3], [0.52, 0.44, 0.76, 0.68, 0, 9, "4f5a48", C, 0.1, 3], [0.38, 0.42, 0.54, 0.56, 11, 15, "5a4a32", C, 0.05]],
		"vent": [[0.3, 0.3, 0.7, 0.7, 0, 10, "6a6e6e", M, 0.02], [0.27, 0.27, 0.73, 0.73, 9, 12, "7a7e7d", M, 0.02], [0.36, 0.695, 0.64, 0.71, 3, 4.5, "2f3436", M], [0.36, 0.695, 0.64, 0.71, 6, 7.5, "2f3436", M]],
		"rock": [[0.08, 0.14, 0.86, 0.84, -8, 26, "6a675e", O, 0.1, 3], [0.4, 0.3, 0.98, 0.94, -6, 17, "615e56", O, 0.1, 3], [0.02, 0.5, 0.5, 0.98, -5, 12, "6e6b62", O, 0.1, 3]],
	}
	# 길가와 옥상에 놓인 것들. 끝의 0 = 차도가 남북으로, 1 = 동서로 난 길
	var street := {
		"lamp": [[0.4, 0.4, 0.6, 0.6, 0, 4, "4d5358", M, 0.02, 2], [0.47, 0.47, 0.53, 0.53, 0, 68, "7b848b", M, 0.01, 2], [0.02, 0.475, 0.98, 0.525, 66, 68, "7b848b", M, 0.01], [-0.02, 0.44, 0.24, 0.56, 64.5, 67, "e9eef0", X, 0.01], [0.76, 0.44, 1.02, 0.56, 64.5, 67, "e9eef0", X, 0.01], [-0.03, 0.43, 0.25, 0.57, 66.6, 69, "5f686e", M, 0.02], [0.75, 0.43, 1.03, 0.57, 66.6, 69, "5f686e", M, 0.02]],
		"bench": [[0.36, 0.08, 0.44, 0.92, 9, 11, "a9825a", W], [0.47, 0.08, 0.55, 0.92, 9, 11, "b08a60", W], [0.58, 0.08, 0.66, 0.92, 9, 11, "a9825a", W], [0.68, 0.08, 0.72, 0.92, 13, 17, "b08a60", W], [0.7, 0.08, 0.74, 0.92, 18.5, 23, "a9825a", W], [0.36, 0.14, 0.74, 0.19, 0, 9, "3b4146", M], [0.36, 0.81, 0.74, 0.86, 0, 9, "3b4146", M], [0.69, 0.14, 0.73, 0.19, 9, 22, "3b4146", M], [0.69, 0.81, 0.73, 0.86, 9, 22, "3b4146", M]],
		"bin": [[0.34, 0.34, 0.66, 0.66, 0, 21, "59636a", M, 0.03, 2], [0.32, 0.32, 0.68, 0.68, 20, 23.5, "2f363b", M, 0.02, 2], [0.42, 0.42, 0.58, 0.58, 23.4, 24, "121517", O, 0.01, 2], [0.36, 0.33, 0.64, 0.36, 7, 14, "e4e8e8", O]],
		"hydrant": [[0.4, 0.4, 0.6, 0.6, 0, 14, "d23a2a", M, 0.03, 2], [0.38, 0.38, 0.62, 0.62, 12, 15, "d9402f", M, 0.02, 2], [0.42, 0.42, 0.58, 0.58, 14, 19, "d23a2a", M, 0.06, 3], [0.3, 0.45, 0.7, 0.55, 7, 11, "d9d4c4", M, 0.02, 4], [0.36, 0.36, 0.64, 0.64, 0, 2, "9c2b20", M, 0.02, 2]],
		"vending": [[0.24, 0.1, 0.76, 0.9, 0, 44, "2d6fc0", M, 0.03], [0.21, 0.15, 0.26, 0.68, 14, 41, "dff1f7", X, 0.01], [0.215, 0.72, 0.26, 0.85, 20, 32, "1b2024", M], [0.2, 0.2, 0.26, 0.64, 4, 10, "15181b", O], [0.74, 0.12, 0.78, 0.88, 4, 41, "2a65ae", M, 0.02]] + _row(0.195, 0.215, 0.2, 0.66, 18, 5, 1, ["e2483a"], O, 3),
		"mailbox": [[0.32, 0.3, 0.68, 0.7, 6, 25, "d8372b", M, 0.05], [0.32, 0.3, 0.68, 0.7, 22, 31, "d8372b", M, 0.14, 1], [0.36, 0.36, 0.42, 0.42, 0, 7, "8c2219", M], [0.58, 0.58, 0.64, 0.64, 0, 7, "8c2219", M], [0.36, 0.58, 0.42, 0.64, 0, 7, "8c2219", M], [0.58, 0.36, 0.64, 0.42, 0, 7, "8c2219", M], [0.305, 0.38, 0.33, 0.62, 21, 23, "1e1a18", O], [0.3, 0.42, 0.33, 0.58, 13, 17, "f0ede4", O]],
		"planter": [[0.2, 0.08, 0.8, 0.92, 0, 13, "c4c3bd", O, 0.03], [0.25, 0.13, 0.75, 0.87, 12, 14, "54452f", L], [0.22, 0.1, 0.78, 0.45, 11, 28, "5f8a42", L, 0.15, 3], [0.24, 0.38, 0.76, 0.7, 11, 26, "6c9a4a", L, 0.13, 3], [0.22, 0.6, 0.78, 0.92, 11, 28, "588040", L, 0.13, 3], [0.36, 0.2, 0.46, 0.3, 24, 29, "e8789a", L, 0.03, 3], [0.5, 0.5, 0.6, 0.6, 23, 28, "f2d35a", L, 0.03, 3], [0.38, 0.74, 0.48, 0.84, 24, 29, "f4f0ea", L, 0.03, 3]],
		"meter": [[0.47, 0.47, 0.53, 0.53, 0, 26, "8a9298", M, 0.01, 2], [0.4, 0.43, 0.6, 0.57, 25, 37, "3c4a55", M, 0.04], [0.385, 0.455, 0.41, 0.545, 30, 35, "a8e0c8", X], [0.42, 0.42, 0.58, 0.58, 0, 2, "5d666c", M, 0.01, 2]],
		"busstop": [[0.7, 0.02, 0.74, 0.98, 6, 48, "9fc0cc", G], [0.12, 0.0, 0.8, 1.0, 49, 52, "3a4248", M, 0.02], [0.7, 0.0, 0.76, 0.05, 0, 50, "5b656c", M], [0.7, 0.95, 0.76, 1.0, 0, 50, "5b656c", M], [0.44, 0.12, 0.66, 0.6, 9, 11.5, "b08a60", W], [0.52, 0.16, 0.56, 0.2, 0, 9, "3b4146", M], [0.52, 0.52, 0.56, 0.56, 0, 9, "3b4146", M], [0.3, 0.93, 0.72, 0.97, 10, 44, "f2f4f4", X, 0.01], [0.33, 0.965, 0.69, 0.98, 13, 41, "3f7fd0", X, 0.01], [0.1, 0.1, 0.13, 0.5, 46, 53, "2f6fd0", X, 0.01]],
	}
	for id: String in street:
		s[id + "0"] = street[id]
		var turned: Array = []
		for one: Array in street[id]:
			var q := one.duplicate()
			q[0] = one[1]; q[1] = one[0]; q[2] = one[3]; q[3] = one[2]
			if q.size() > 9 and q[9] in [1, 4]:
				q[9] = 5 - q[9]
			turned.append(q)
		s[id + "1"] = turned
	s["vent"] = [[0.3, 0.3, 0.7, 0.7, 0, 9, "c3c8ca", M, 0.02], [0.27, 0.27, 0.73, 0.73, 8, 11, "d6dadb", M, 0.02], [0.36, 0.695, 0.64, 0.71, 3, 4.2, "4a5156", M], [0.36, 0.695, 0.64, 0.71, 5.6, 6.8, "4a5156", M]]
	s["hvac"] = [[0.06, 0.12, 0.94, 0.88, 2, 23, "cfd4d5", M, 0.02], [0.05, 0.1, 0.95, 0.9, 0, 3, "6d767b", M], [0.12, 0.26, 0.48, 0.62, 23, 25, "3f474c", M, 0.01, 2], [0.54, 0.26, 0.9, 0.62, 23, 25, "3f474c", M, 0.01, 2], [0.26, 0.4, 0.34, 0.48, 25, 26, "aab1b4", M, 0.01, 2], [0.68, 0.4, 0.76, 0.48, 25, 26, "aab1b4", M, 0.01, 2]]
	for i in 7:
		s["hvac"].append([0.12 + i * 0.055, 0.875, 0.15 + i * 0.055, 0.89, 6, 20, "7f888d", M])
	s["duct"] = [[0.34, 0.0, 0.62, 1.0, 5, 15, "bcc3c6", M, 0.02], [0.32, 0.2, 0.64, 0.24, 4, 16, "a2aaae", M], [0.32, 0.7, 0.64, 0.74, 4, 16, "a2aaae", M], [0.4, 0.1, 0.56, 0.16, 0, 6, "6d767b", M], [0.4, 0.82, 0.56, 0.88, 0, 6, "6d767b", M]]
	s["tank"] = [[0.12, 0.12, 0.88, 0.88, 13, 42, "8a5f3d", W, 0.02, 2], [0.1, 0.1, 0.9, 0.9, 41, 55, "6d5a4a", M, 0.01, 2, 0.96], [0.11, 0.11, 0.89, 0.89, 18, 19, "4a4f53", M, 0.01, 2], [0.11, 0.11, 0.89, 0.89, 27, 28, "4a4f53", M, 0.01, 2], [0.11, 0.11, 0.89, 0.89, 36, 37, "4a4f53", M, 0.01, 2], [0.1, 0.1, 0.9, 0.9, 11, 13, "54452f", W, 0.01]]
	for c: Vector2 in [Vector2(0.2, 0.2), Vector2(0.8, 0.2), Vector2(0.2, 0.8), Vector2(0.8, 0.8)]:
		s["tank"].append([c.x - 0.035, c.y - 0.035, c.x + 0.035, c.y + 0.035, 0, 12, "4a5156", M])
	# 침낭 (놓인 방향 둘), 모닥불의 돌과 장작, 덫
	s["bag0"] = [[0.0, 0.3, 0.78, 0.7, 0, 7, "b4b4b4", K, 0.09], [0.72, 0.32, 1.02, 0.68, 0, 9, "a8a090", C, 0.1], [0.1, 0.48, 0.7, 0.52, 6.5, 7.6, "8a8a8a", K, 0.01]]
	s["bag1"] = [[0.3, 0.0, 0.7, 0.78, 0, 7, "b4b4b4", K, 0.09], [0.32, 0.72, 0.68, 1.02, 0, 9, "a8a090", C, 0.1], [0.48, 0.1, 0.52, 0.7, 6.5, 7.6, "8a8a8a", K, 0.01]]
	s["fire"] = [[0.22, 0.46, 0.78, 0.55, 1, 7, "3a2a1c", W, 0.04, 4], [0.45, 0.22, 0.54, 0.78, 2, 8, "33251a", W, 0.04, 1], [0.3, 0.3, 0.7, 0.7, 0, 2, "191715", L, 0.02, 2]]
	for i in 9:
		var at := Vector2.from_angle(TAU * i / 9.0) * 0.33 + Vector2(0.5, 0.5)
		s["fire"].append([at.x - 0.075, at.y - 0.065, at.x + 0.075, at.y + 0.065, -1, 5.5, ["6a675e", "5a5750", "74716a"][i % 3], O, 0.05, 3])
	s["trap"] = [[0.24, 0.24, 0.76, 0.76, 0, 1.2, "4a4238", M, 0.01, 2], [0.42, 0.42, 0.58, 0.58, 0.5, 2.5, "6a6258", M, 0.01, 2]]
	for i in 12:
		var at := Vector2.from_angle(TAU * i / 12.0) * 0.27 + Vector2(0.5, 0.5)
		s["trap"].append([at.x - 0.022, at.y - 0.022, at.x + 0.022, at.y + 0.022, 0, 8, "8d9291", M, 0.005, 0, 0.9])
	# 먹이통: 비었을 때와 찼을 때. 이 둘은 animals.py가 짐승 그림과 함께 모아요
	var trough: Array = [[0.06, 0.26, 0.94, 0.32, 5, 17, "8a6238", W], [0.06, 0.68, 0.94, 0.74, 5, 17, "94693c", W], [0.06, 0.26, 0.12, 0.74, 5, 18, "7d5832", W], [0.88, 0.26, 0.94, 0.74, 5, 18, "7d5832", W],
		[0.08, 0.28, 0.92, 0.72, 4, 7, "4b3620", W], [0.14, 0.24, 0.2, 0.3, 0, 19, "5f4529", W], [0.8, 0.24, 0.86, 0.3, 0, 19, "5f4529", W], [0.14, 0.7, 0.2, 0.76, 0, 19, "5f4529", W], [0.8, 0.7, 0.86, 0.76, 0, 19, "5f4529", W]]
	s["K"] = trough
	s["Kf"] = trough + [[0.12, 0.32, 0.88, 0.68, 6, 15, "c2a04e", L, 0.05], [0.18, 0.36, 0.46, 0.64, 10, 20, "cfae5c", L, 0.12, 3], [0.4, 0.34, 0.7, 0.62, 10, 19, "b8954a", L, 0.12, 3], [0.6, 0.38, 0.84, 0.66, 10, 19, "d6b868", L, 0.1, 3]]
	# 가판대의 줄무늬 천막
	for i in 6:
		s["S"].append([0.0 + i / 6.0, 0.26, (i + 1) / 6.0, 0.98, 44, 48, "8f3a32" if i % 2 == 0 else "b8b09c", C, 0.03])
	return s


# ---------------------------------------------------------------- 탈것 (앞 = +x, 옆 = y, 단위는 칸)

## 물과 하늘의 탈것. 땅 위의 것은 vehicles.gd에 있어요
func _others() -> Dictionary:
	var tire := "17181a"
	var glass := "1d2a33"
	var boat: Array = [[-0.9, -0.36, 0.62, 0.36, 0, 11, "a39c8c", W, 0.06, 0, -0.12], [0.5, -0.31, 0.78, 0.31, 0.5, 11, "a39c8c", W, 0.05, 0, -0.14], [0.66, -0.24, 0.93, 0.24, 1.5, 11.6, "a39c8c", W, 0.06, 0, -0.18], [0.82, -0.15, 1.06, 0.15, 3, 12.4, "a39c8c", W, 0.07, 0, -0.2], [-0.8, -0.29, 0.6, 0.29, 9, 11.5, "4d3a27", W, 0.02], [-0.92, -0.38, 0.66, -0.33, 10, 13, "b0b0b0", P, 0.01], [-0.92, 0.33, 0.66, 0.38, 10, 13, "b0b0b0", P, 0.01], [-0.46, -0.31, -0.28, 0.31, 11, 15, "6e5233", W], [0.16, -0.31, 0.34, 0.31, 11, 15, "6e5233", W], [-1.02, -0.08, -0.88, 0.08, 4, 20, "2f3335", M, 0.04]]
	var heli: Array = [[-0.62, -0.38, 0.62, 0.38, 5, 28, "b4b4b4", P, 0.2], [0.3, -0.33, 0.98, 0.33, 6, 25, glass, G, 0.2], [-1.75, -0.07, -0.5, 0.07, 16, 23, "acacac", P, 0.05], [-1.86, -0.03, -1.62, 0.03, 16, 38, "b4b4b4", P, 0.02], [-1.8, -0.22, -1.66, 0.22, 20, 22, "a4a4a4", P, 0.01], [-0.4, -0.2, 0.2, 0.2, 27, 32, "9c9c9c", P, 0.08], [-0.13, -0.05, -0.03, 0.05, 31, 38, "2a2c2e", M, 0.02, 2],
		[-0.6, -0.48, 0.7, -0.43, 0, 2.5, "2a2c2e", M, 0.02], [-0.6, 0.43, 0.7, 0.48, 0, 2.5, "2a2c2e", M, 0.02], [-0.32, -0.46, -0.27, 0.46, 2, 7, "2a2c2e", M], [0.32, -0.46, 0.37, 0.46, 2, 7, "2a2c2e", M], [-0.3, 0.375, 0.16, 0.395, 9, 25, "a0a0a0", P], [-0.24, 0.385, 0.08, 0.405, 17, 24, glass, G], [-0.24, -0.405, 0.08, -0.385, 17, 24, glass, G]]
	var plane: Array = [[-0.6, -0.18, 0.9, 0.18, 7, 21, "a9a598", M, 0.05], [-1.05, -0.14, -0.5, 0.14, 9, 20.5, "a9a598", M, 0.05], [-1.38, -0.09, -0.95, 0.09, 11.5, 19.5, "a9a598", M, 0.04], [0.8, -0.15, 1.02, 0.15, 7, 19, "b0b0b0", P, 0.08], [0.0, -0.17, 0.52, 0.17, 19, 28, glass, G, 0.08, 0, 0.3], [-0.12, -1.62, 0.4, 1.62, 25, 27.5, "b4b4b4", P, 0.03], [0.06, -0.8, 0.12, -0.16, 12, 14, "6b7072", M], [0.06, 0.16, 0.12, 0.8, 12, 14, "6b7072", M], [0.04, -0.82, 0.1, -0.78, 12, 26, "6b7072", M], [0.04, 0.78, 0.1, 0.82, 12, 26, "6b7072", M],
		[-1.38, -0.56, -1.06, 0.56, 14, 16, "b4b4b4", P, 0.02], [-1.4, -0.03, -1.08, 0.03, 15, 36, "b4b4b4", P, 0.02, 0, 0.25], [1.0, -0.05, 1.1, 0.05, 11, 15, "3a3d3f", M, 0.04]]
	for w: Array in [[0.12, -0.42], [0.12, 0.42], [0.78, 0.0]]:
		plane.append([w[0] - 0.08, w[1] - 0.035, w[0] + 0.08, w[1] + 0.035, 0, 6.3, tire, O, 0.02, 1])
	return {"boat": boat, "helicopter": heli, "plane": plane}
