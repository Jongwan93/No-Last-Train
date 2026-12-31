extends "armor_parts.gd"
## 차 문. 어느 차에 어떤 문이 어디 달렸는지는 scripts/boarding.gd의 DOORS에 있어요 (미터, 앞 = +x, 오른쪽 = +y).
##   godot --path . -s res://tools/art/bake_props.gd -- <폴더> door [차,차]
##   python tools/art/doors.py <폴더> assets/art          (own.png의 아래에 이어 붙여요. own.py를 다시 돌리면 이것도 다시)
## v_door_<문짝>_<l|r>/0~63 = 경첩을 기준으로 돌린 문짝, v_in_<차>_<문>/n = 문 안쪽, v_jamb_<차>_<문>/n = 문 둘레

const IN := 64                     # 문을 열어야 보이는 것의 재질 번호에 더해요
const TRIM := "2b2d31"
const SEAT := "4a4641"

## 문짝의 높이 [아래, 창문 아래, 위, 창문이 안으로 기운 정도]. 승용차들은 아래에서 차의 치수로 세요. 창문 아래 = 위면 창이 없어요
const TALL := {
	"ambulance_f": [0.86, 1.28, 1.92, 0.04], "camper_f": [0.86, 1.25, 1.86, 0.04], "camper_h": [0.76, 2.34, 2.34, 0.0],
	"truck_f": [0.95, 1.5, 2.3, 0.05], "dump_f": [1.08, 1.65, 2.5, 0.06], "firetruck_f": [1.08, 1.58, 2.42, 0.06], "firetruck_r": [1.08, 1.58, 2.42, 0.06],
	"bus_f": [0.42, 0.8, 2.42, 0.02], "jeep_f": [0.6, 1.26, 1.72, 0.08], "jeep_r": [0.6, 1.26, 1.72, 0.08], "armytruck_f": [1.12, 1.65, 2.4, 0.06],
	"hauler_f": [1.35, 2.05, 2.94, 0.07], "hauler_r": [1.2, 1.95, 2.55, 0.01], "railbus_f": [1.02, 1.95, 2.9, 0.0],
	"helicopter_f": [0.33, 0.62, 0.98, 0.04], "plane_f": [0.36, 0.7, 0.93, 0.02],
}
const PLAIN := ["firetruck_r"]      # 창이 있던 자리가 아니라서 창 없는 문


func _doors() -> Dictionary:
	return load("res://scripts/boarding.gd").DOORS


## 그 차의 그 문의 [아래, 창 아래, 위, 기움, 창의 앞 선 (아래, 위), 뒤 선 (아래, 위)]
func _tall(kind: String, leaf: String) -> Array:
	var id := "car" if kind in ["taxi", "police"] else kind
	if not CARS.has(id):
		return TALL[leaf] + [99.0, 99.0, -99.0, -99.0]
	var o: Dictionary = CARS[id]
	var cab: Array = o["cab"]
	var roof: Array = o["roof"]
	var gw: float = o["w"] * 0.5 - 0.07
	return [o.get("gc", 0.2) + 0.1, o["belt"], o["h"] - 0.11, gw * o["side"], cab[1] - 0.1, roof[1] - 0.04, cab[0] + 0.12, roof[0] + 0.06]


## 돌아가는 문짝들. 경첩이 원점이고 뒤로(-x) 뻗어 있어요. 바깥쪽 = s의 쪽
func leaves() -> Dictionary:
	var out := {}
	var all := _doors()
	for kind: String in all:
		for d: Array in all[kind]["doors"]:
			var leaf: String = d[5]
			if leaf == "" or out.has(leaf + "_l"):
				continue
			for s: float in [-1.0, 1.0]:
				_new()
				if leaf == "hatch":
					# 위로 젖혀 세운 둥근 뚜껑
					_b(-0.06, 0.0, -0.36, 0.36, 0.0, 0.72, "3c412c", F, 0.02, 4)
					_b(-0.1, -0.05, -0.27, 0.27, 0.09, 0.63, "24261e", O, 0.02, 4)
				else:
					_leaf(leaf, s, d[3], d[2], _tall(kind, leaf))
				out[leaf + ("_l" if s < 0.0 else "_r")] = _out
	return out


func _y(s: float, x0: float, x1: float, a: float, b: float, z0: float, z1: float, col: String, mat: int, r := 0.015, shape := 0) -> void:
	_b(x0, x1, minf(a * s, b * s), maxf(a * s, b * s), z0, z1, col, mat, r, shape)


func _leaf(leaf: String, s: float, long: float, hinge: float, t: Array) -> void:
	var sill: float = t[0]
	var belt: float = t[1]
	var top: float = t[2]
	if leaf in PLAIN:
		belt = top
	_y(s, -long + 0.01, -0.01, -0.08, 0.0, sill, belt, "c6c6c6", P, 0.025)
	_y(s, -long + 0.09, -0.09, -0.105, -0.07, sill + 0.08, belt - 0.03, TRIM, O, 0.02)
	_y(s, -long + 0.09, -long + 0.27, -0.01, 0.025, minf(belt, sill + 0.95) - 0.17, minf(belt, sill + 0.95) - 0.12, "25272a", M, 0.01)
	_y(s, -long * 0.72, -long * 0.25, -0.16, -0.09, lerpf(sill, minf(belt, sill + 0.9), 0.62), lerpf(sill, minf(belt, sill + 0.9), 0.62) + 0.07, "3a3c40", O, 0.02)
	if leaf.begins_with("police"):
		_y(s, -long + 0.02, -0.02, -0.02, 0.012, 0.6, 0.74, "2450b8", F, 0.004)
	elif leaf.begins_with("taxi"):
		for i in 3:
			_y(s, -long + 0.1 + i * 0.36, minf(-0.02, -long + 0.28 + i * 0.36), -0.02, 0.012, 0.66, 0.76, "17191c", O, 0.004)
	if belt >= top - 0.05:
		return
	# 창틀과 유리: 위로 갈수록 앞뒤가 좁아지고 안으로 기울어요
	var glass := leaf == "bus_f"
	for lay: Array in [[0.0, 0.05, "c6c6c6" if not glass else "2b2e31", P if not glass else O], [0.075, 0.062, GLASS, G]]:
		var b0: float = maxf(-long + 0.01, t[6] - hinge) + lay[0]
		var b1: float = minf(-0.01, t[4] - hinge) - lay[0]
		var u0: float = maxf(-long + 0.01, t[7] - hinge) + lay[0]
		var u1: float = minf(-0.01, t[5] - hinge) - lay[0]
		u1 = maxf(u1, u0 + 0.05)
		var y: float = -0.05 * s
		_b(b0, b1, y - lay[1] * 0.5, y + lay[1] * 0.5, belt - 0.03 + lay[0], top - lay[0] * 0.8, lay[2], lay[3], 0.012, 9, 1.0 - (u1 - u0) / (b1 - b0), (u0 + u1 - b0 - b1) * 0.5, -s * t[3] * _k)


## 문이 열린 차들: 조각과 파낼 자리
func holes(others: Dictionary) -> Dictionary:
	var cars := all()
	var out := {}
	var table := _doors()
	for kind: String in table:
		var one: Dictionary = table[kind]
		for d: Array in one["doors"]:
			if d[4] in ["hatch", "climb"]:
				continue
			var far: bool = others.has(kind)
			var car: Dictionary = {"parts": others[kind], "l": 3.8, "w": 1.6, "h": 40.0} if far else cars[kind]
			var t := _tall(kind, d[5])
			var s: float = d[1]
			var half: float = one["half"] if d.size() < 7 else d[6]
			var x1: float = d[2] - 0.02
			var x0: float = d[2] - d[3] + 0.02
			var y0 := half * 0.68
			var mid := (x0 + x1) * 0.5
			_new()
			_cabin_in(kind, d, t, half)
			var parts: Array = car["parts"] + _out
			var z0: float = t[0]
			var z1: float = t[2]
			out[kind + "_" + d[0]] = {"parts": parts, "l": car["l"], "w": car["w"], "h": car["h"], "n": 16 if far else 32, "cave": {
				"cave": Vector4(mid * _k, s * (half + 0.03 - y0) * 0.5 * _k, (z0 + z1) * 0.5 * _z / 39.192, s),
				"cavh": Vector4((x1 - x0) * 0.5 * _k, (half + 0.03 + y0) * 0.5 * _k, (z1 - z0) * 0.5 * _z / 39.192, half * _k),
				"cavx": Vector4(t[4], t[5], t[6], t[7]) * _k, "cavz": Vector2(t[1], t[2]) * _z / 39.192}}
	return out


## 문 안쪽의 좌석과 운전대
func _cabin_in(kind: String, d: Array, t: Array, half: float) -> void:
	var from := _out.size()
	var z: float = t[0]
	var front: float = d[2]
	var back: float = d[2] - d[3]
	if kind in ["bus", "railbus"] or d[0] == "h":
		# 발판과 손잡이 기둥
		_w(back + 0.05, front - 0.05, half * 0.62, z, z + 0.22, "3b3e42", O, 0.01)
		_b(back + 0.08, back + 0.13, d[1] * half * 0.5 - 0.025, d[1] * half * 0.5 + 0.025, z, t[2], "d8b23a", M, 0.01, 2)
	else:
		var h := minf(0.36, (t[1] - z) * 0.55)
		var tall := minf(t[1] + (t[2] - t[1]) * 0.55, z + 1.0)
		var x: float = back + d[3] * 0.42
		for s: float in [-1.0, 1.0]:
			_b(x - 0.27, x + 0.27, s * half * 0.5 - half * 0.27, s * half * 0.5 + half * 0.27, z, z + h, SEAT, C, 0.05)
			_b(x - 0.36, x - 0.2, s * half * 0.5 - half * 0.26, s * half * 0.5 + half * 0.26, z + h * 0.6, tall, SEAT, C, 0.05, 0, 0.0, -0.08)
		if d[0].begins_with("f"):
			_w(front - 0.14, front + 0.1, half * 0.66, z + (t[1] - z) * 0.55, t[1] - 0.02, "202226", O, 0.05)
			_b(front - 0.26, front - 0.22, -half * 0.5 - 0.18, -half * 0.5 + 0.18, t[1] - 0.2, t[1] + 0.14, "17181a", O, 0.01, 4)
	for i in range(from, _out.size()):
		_out[i][7] += IN
