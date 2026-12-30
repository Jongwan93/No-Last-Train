extends "vehicles.gd"
## 차에 덧댄 것들: 쇠범퍼, 대못, 쐐기, 철판, 쇠창살, 바퀴 덮개, 지붕 짐대 (scripts/plating.gd).
## 차를 투명하게(재질 번호 + GHOST) 세워 두고 그 위에 덧댄 것만 찍어서, 게임에서는 차 그림 위에 그대로 겹쳐요. armed.py가 한 장에 모아요.
##   godot --path . -s res://tools/art/bake_props.gd -- <폴더> armor [차,차]

const GHOST := 32
const STEEL := "7d8388"
const OLD := "8a5b42"
const DULL := "5c6468"
const BLACK := "34383c"
const SHINE := "a4abb0"
const PIECES: Array[String] = ["bumper", "spikes", "plow", "sheets", "spikesheets", "bars", "slits", "guards", "blades", "rack"]
## 두 바퀴에 다는 것. 앉은 사람을 투명하게 세워 두고도 한 번 더 구워요 (이름 끝에 _on): 탄 채로는 사람 위에 겹쳐요
const BIKES: Array[String] = ["bikeshield", "bikespikes", "leggings", "saddlebag"]

## 차마다의 치수(미터). front = [앞 끝, 폭의 반, 아래, 위], side = [[뒤, 앞, 폭의 반, 아래, 위]…], glass = 옆 창 [뒤, 앞, 아래쪽 폭의 반, 위쪽 폭의 반, 아래, 위],
## shield = 앞 유리 [아래쪽 x, 위쪽 x, 폭의 반, 아래, 위], back = 뒤 유리, wheels = [자리들, 폭의 반, 반지름], roof = [뒤, 앞, 폭의 반, 높이]
const BODIES := {
	"ambulance": {"front": [2.9, 1.0, 0.3, 1.15], "side": [[-2.9, 0.95, 1.1, 0.55, 1.5], [1.2, 2.72, 1.02, 0.5, 1.22]], "glass": [[1.95, 2.7, 1.03, 0.99, 1.28, 1.88], [-0.22, 0.67, 1.11, 1.11, 1.62, 2.22]],
		"shield": [2.95, 2.88, 0.9, 1.26, 1.92], "wheels": [[1.85, -1.75], 1.02, 0.37], "roof": [-2.5, 0.6, 0.85, 2.68]},
	"camper": {"front": [2.95, 1.0, 0.3, 1.12], "side": [[-2.9, 1.1, 1.13, 0.6, 1.45], [1.35, 2.75, 1.02, 0.5, 1.2]], "glass": [[2.0, 2.74, 1.03, 0.99, 1.25, 1.84], [-2.32, -1.28, 1.13, 1.13, 1.57, 2.23], [-0.02, 0.82, 1.13, 1.13, 1.57, 2.23]],
		"shield": [3.0, 2.93, 0.9, 1.24, 1.86], "wheels": [[1.9, -1.8], 1.06, 0.37], "roof": [-0.6, 1.0, 0.85, 2.78]},
	"truck": {"front": [3.25, 1.1, 0.35, 1.35], "side": [[-3.2, 1.25, 1.21, 0.98, 1.9], [1.65, 3.05, 1.12, 0.6, 1.45]], "glass": [[2.3, 3.05, 1.13, 1.08, 1.5, 2.28]],
		"shield": [3.3, 3.22, 1.0, 1.5, 2.32], "wheels": [[2.35, -2.05], 1.13, 0.45], "roof": [-3.0, 1.0, 0.95, 3.18]},
	"dump": {"front": [3.5, 1.18, 0.4, 1.5], "side": [[-3.4, 1.4, 1.31, 1.15, 2.0], [1.8, 3.3, 1.2, 0.7, 1.6]], "glass": [[2.55, 3.3, 1.21, 1.15, 1.65, 2.48]],
		"shield": [3.55, 3.47, 1.08, 1.64, 2.5], "wheels": [[2.55, -1.15, -2.3], 1.21, 0.52]},
	"firetruck": {"front": [3.85, 1.2, 0.35, 1.42], "side": [[-3.7, 1.4, 1.22, 0.9, 1.75], [1.8, 3.65, 1.22, 0.6, 1.52]], "glass": [[2.9, 3.65, 1.23, 1.17, 1.58, 2.42]],
		"shield": [3.9, 3.82, 1.1, 1.58, 2.44], "wheels": [[2.6, -2.1], 1.21, 0.52]},
	"bus": {"front": [4.5, 1.2, 0.3, 1.08], "side": [[-4.4, 4.35, 1.235, 0.32, 1.36]], "glass": [[-4.2, 4.25, 1.24, 1.22, 1.4, 2.44]],
		"shield": [4.55, 4.53, 1.08, 1.14, 2.5], "wheels": [[2.55, -2.35], 1.23, 0.48], "roof": [2.4, 4.1, 0.85, 2.87]},
	"jeep": {"front": [2.32, 1.02, 0.42, 1.16], "side": [[-2.2, 2.1, 1.06, 0.5, 1.16]], "glass": [[-1.17, -0.38, 1.01, 0.96, 1.3, 1.7], [-0.27, 0.52, 1.01, 0.96, 1.3, 1.7]],
		"shield": [0.93, 0.78, 0.86, 1.27, 1.74], "wheels": [[1.5, -1.5], 1.08, 0.46], "roof": [-1.05, 0.45, 0.8, 1.86]},
	"armytruck": {"front": [3.4, 1.18, 0.45, 1.5], "side": [[-3.35, 1.25, 1.21, 1.05, 1.85], [1.65, 3.2, 1.2, 0.75, 1.6]], "glass": [[2.45, 3.2, 1.21, 1.15, 1.65, 2.38]],
		"shield": [3.45, 3.37, 1.08, 1.64, 2.4], "wheels": [[2.4, -1.25, -2.45], 1.21, 0.54], "roof": [1.7, 3.1, 0.9, 2.58]},
	"hauler": {"front": [4.76, 1.32, 0.5, 1.6], "side": [[-0.9, 1.0, 1.37, 0.6, 1.5], [1.95, 4.4, 1.4, 1.0, 1.95]], "glass": [[3.68, 4.45, 1.41, 1.34, 2.05, 2.92], [1.28, 1.97, 1.37, 1.36, 1.95, 2.53]],
		"shield": [4.7, 4.62, 1.26, 2.05, 2.95], "wheels": [[3.35, -1.35, -2.65, -3.95], 1.41, 0.64]},
}
const CARS := {
	"car": SEDAN, "suv": SUV,
	"compact": {"l": 3.7, "w": 1.68, "h": 1.53, "belt": 0.97, "hood": 0.97, "gc": 0.2, "r": 0.31, "xf": 1.2, "xr": -1.2, "cab": [-1.76, 1.22], "roof": [-1.5, 0.4], "side": 0.16},
	"sports": {"l": 4.5, "w": 1.96, "h": 1.2, "belt": 0.8, "hood": 0.72, "gc": 0.13, "r": 0.35, "xf": 1.32, "xr": -1.3, "cab": [-2.0, 1.1], "roof": [-0.7, -0.05], "side": 0.3},
	"racer": {"l": 5.0, "w": 2.02, "h": 1.3, "belt": 0.86, "hood": 0.8, "gc": 0.08, "r": 0.37, "xf": 1.45, "xr": -1.42, "cab": [-2.0, 1.2], "roof": [-0.95, 0.12], "side": 0.24},
	"pickup": {"l": 5.4, "w": 1.98, "h": 1.86, "belt": 1.18, "hood": 1.16, "gc": 0.34, "r": 0.42, "xf": 1.72, "xr": -1.62, "cab": [-0.85, 1.42], "roof": [-0.68, 0.62], "side": 0.17},
	"van": {"l": 5.15, "w": 1.98, "h": 1.99, "belt": 1.14, "hood": 1.12, "gc": 0.22, "r": 0.35, "xf": 1.62, "xr": -1.55, "cab": [-2.5, 2.1], "roof": [-2.42, 1.2], "side": 0.1},
}
const NO_RACK := ["dump", "firetruck", "hauler", "sports", "racer"]


## 승용차 모양의 치수를 위의 표와 같은 꼴로
static func _of_car(o: Dictionary) -> Dictionary:
	var hl: float = o["l"] * 0.5
	var hw: float = o["w"] * 0.5
	var gc: float = o.get("gc", 0.2)
	var gw := hw - 0.07
	var h: float = o["h"]
	var cab: Array = o["cab"]
	var roof: Array = o["roof"]
	var top: float = gw * (1.0 - o["side"])
	return {"front": [hl, hw - 0.06, gc + 0.06, o["hood"] - 0.06], "side": [[-hl + 0.3, hl - 0.35, hw, gc + 0.05, o["belt"] - 0.02]], "glass": [[cab[0], cab[1], gw, top, o["belt"], h - 0.04, roof[0], roof[1]]],
		"shield": [cab[1], roof[1], gw * 0.93, o["belt"], h - 0.04, top], "back": [cab[0], roof[0], gw * 0.93, o["belt"], h - 0.04, top],
		"wheels": [[o["xf"], o["xr"]], hw, o["r"]], "roof": [roof[0] + 0.05, roof[1] - 0.05, top - 0.02, h + 0.02]}


func armor() -> Dictionary:
	var cars := all()
	var out := {}
	for id: String in CARS.keys() + BODIES.keys():
		var b: Dictionary = _of_car(CARS[id]) if CARS.has(id) else BODIES[id]
		var car: Dictionary = cars[id]
		var ghost: Array = car["parts"].map(func(p: Array) -> Array:
			var q := p.duplicate()
			q[7] += GHOST
			return q)
		for piece: String in PIECES:
			if piece == "rack" and (id in NO_RACK or not b.has("roof")):
				continue
			_new()
			call("_put_" + piece, b)
			out[id + "_" + piece] = {"parts": ghost + _out, "l": car["l"] + 1.3 * _k, "w": car["w"] + 0.7 * _k, "h": car["h"] + (0.7 * _z if piece == "rack" else 0.0)}
	for id: String in ["motorcycle", "scooter"]:
		var bike: Dictionary = cars[id]
		for piece: String in BIKES:
			for rider: bool in [false, true]:
				_new(0.7734, 30.31)
				if rider:
					_sitter(id)
				var ghost: Array = (bike["parts"] + _out).map(_clear)
				_out = []
				call("_put_" + piece, -0.1 if id == "scooter" else 0.0)
				out["%s_%s%s" % [id, piece, "_on" if rider else ""]] = {"parts": ghost + _out, "l": bike["l"] + 1.0 * _k, "w": bike["w"] + 0.7 * _k, "h": 1.95 * _z}
	_new()
	_roofring()
	out["roofring"] = {"parts": _out, "l": 1.4 * _k, "w": 1.4 * _k, "h": 0.5 * _z}
	_new()
	_roofgun()
	out["roofgun"] = {"parts": _out, "l": 3.4 * _k, "w": 1.4 * _k, "h": 1.2 * _z}
	return out


## 투명하게: 뒤의 것을 가리기만 해요
func _clear(p: Array) -> Array:
	var q := p.duplicate()
	q[5 if p[0] is Vector3 else 7] += GHOST
	return q


## 게임에서 지붕 기관총을 얹을 자리: 차 → [앞뒤(칸), 높이(픽셀)] (plating.gd의 MOUNT)
func mounts() -> Dictionary:
	var out := {}
	for id: String in CARS.keys() + BODIES.keys():
		var b: Dictionary = _of_car(CARS[id]) if CARS.has(id) else BODIES[id]
		if b.has("roof") and not id in NO_RACK:
			out[id] = [snappedf((b["roof"][0] + b["roof"][1]) * 0.5 * 0.64, 0.01), snappedf(b["roof"][3] * 26.0, 0.1)]
	return out


## 둥근 막대. 두 끝을 미터로
func _rod(a: Vector3, b: Vector3, r0: float, r1: float, col: String, mat := M) -> void:
	_out.append([Vector3(a.x * _k, a.y * _k, a.z * _z), Vector3(b.x * _k, b.y * _k, b.z * _z), r0 * _k, r1 * _k, col, mat, 0.0])


func _rods(a: Vector3, b: Vector3, r0: float, r1: float, col: String) -> void:
	_rod(a, b, r0, r1, col)
	_rod(Vector3(a.x, -a.y, a.z), Vector3(b.x, -b.y, b.z), r0, r1, col)


# ---------------------------------------------------------------- 앞

func _put_bumper(b: Dictionary) -> void:
	var f: Array = b["front"]
	var x: float = f[0]
	var hw: float = f[1]
	var lo: float = f[2]
	var hi: float = f[3]
	for z: float in [lo + 0.06, lerpf(lo, hi, 0.55)]:
		_w(x + 0.1, x + 0.24, hw + 0.06, z, z + 0.14, STEEL if z < lo + 0.1 else SHINE, M, 0.03, 1)
	_rod(Vector3(x + 0.15, -hw * 0.62, hi + 0.12), Vector3(x + 0.15, hw * 0.62, hi + 0.12), 0.05, 0.05, SHINE)
	_rods(Vector3(x + 0.15, hw * 0.62, hi + 0.12), Vector3(x + 0.17, hw + 0.02, lerpf(lo, hi, 0.55) + 0.06), 0.05, 0.05, SHINE)
	for y: float in [0.0, hw * 0.36, hw * 0.7]:
		_rods(Vector3(x + 0.17, y, lo), Vector3(x + 0.15, y, hi + 0.1), 0.045, 0.045, STEEL)
	_two(x - 0.25, x + 0.15, hw * 0.55, hw * 0.55 + 0.09, lo + 0.05, lo + 0.17, BLACK, M, 0.01)
	# 가운데에 덧댄 두꺼운 철판과 볼트
	_w(x + 0.06, x + 0.12, hw * 0.98, lo, lerpf(lo, hi, 0.5), OLD, M, 0.01)
	_two(x + 0.1, x + 0.2, hw * 0.86, hw * 0.94, lo + 0.2, lo + 0.28, SHINE, M, 0.02)


func _put_spikes(b: Dictionary) -> void:
	var f: Array = b["front"]
	_put_bumper(b)
	var n := 5
	for row in 2:
		var z := lerpf(f[2] + 0.13, lerpf(f[2], f[3], 0.55) + 0.07, row)
		for i in n:
			var y: float = lerpf(-f[1] * 0.95, f[1] * 0.95, (i + 0.5 * row) / (n - 0.5))
			_rod(Vector3(f[0] + 0.2, y, z), Vector3(f[0] + 0.58, y * 1.04, z + 0.03), 0.042, 0.008, SHINE)


## 가운데가 뾰족하게 나온 쐐기: 좀비를 양옆으로 밀어내요
func _put_plow(b: Dictionary) -> void:
	var f: Array = b["front"]
	var x: float = f[0]
	var hw: float = f[1] + 0.16
	var lo := 0.1
	var hi: float = minf(f[3] + 0.06, 1.3)
	var tip := x + 0.78
	var back := x + 0.12
	var long := Vector2(tip - back, hw).length()
	var ang := atan2(hw, tip - back)
	for s: float in [-1.0, 1.0]:
		var add := func(at: float, wide: float, out: float, z0: float, z1: float, thick: float, col: String, mat: int) -> void:
			# at = 뾰족한 끝에서 얼마나 떨어진 자리인지, out = 바깥으로 나온 정도
			var dir := Vector2(back - tip, s * hw).normalized()
			var n := Vector2(-dir.y, dir.x) * -s
			var mid := Vector2(tip, 0.0) + dir * at + n * out
			_out.append([(mid.x - wide * 0.5) * _k, (mid.y - thick * 0.5) * _k, (mid.x + wide * 0.5) * _k, (mid.y + thick * 0.5) * _k, z0 * _z, z1 * _z, col, mat, 0.01 * _k, 0, 0.0, 0.0, 0.0, -ang * s])
		add.call(long * 0.5, long + 0.04, 0.0, lo, hi, 0.06, STEEL, M)
		add.call(long * 0.5, long, 0.05, lo - 0.02, lo + 0.13, 0.08, BLACK, M)
		add.call(long * 0.5, long, 0.05, hi - 0.1, hi + 0.02, 0.08, BLACK, M)
		add.call(long * 0.74, long * 0.4, 0.05, lerpf(lo, hi, 0.3), lerpf(lo, hi, 0.82), 0.03, OLD if s > 0.0 else "c9a227", F if s < 0.0 else M)
		add.call(long * 0.3, long * 0.3, 0.05, lerpf(lo, hi, 0.24), lerpf(lo, hi, 0.7), 0.03, DULL, M)
		for k: float in [0.12, 0.5, 0.9]:
			add.call(long * k, 0.05, 0.09, hi - 0.07, hi - 0.01, 0.05, SHINE, M)
			add.call(long * k, 0.05, 0.09, lo + 0.03, lo + 0.09, 0.05, SHINE, M)
		_rod(Vector3(x - 0.2, s * hw * 0.55, lerpf(lo, hi, 0.5)), Vector3(x + 0.38, s * hw * 0.6, lerpf(lo, hi, 0.5)), 0.05, 0.05, BLACK)
	_rod(Vector3(tip + 0.02, 0, lo - 0.02), Vector3(tip - 0.02, 0, hi + 0.12), 0.055, 0.05, SHINE)


# ---------------------------------------------------------------- 옆

## 바퀴 자리를 비우고 조각조각 덧댄 철판. 저마다 다른 데서 떼어 온 것이라 색이 달라요
func _put_sheets(b: Dictionary) -> void:
	var w: Array = b["wheels"]
	var salt := 0
	for s: Array in b["side"]:
		var cuts: Array = [s[0]]
		for x: float in w[0]:
			if s[3] < w[2] * 2.0 and x > s[0] and x < s[1]:
				cuts.append_array([x - w[2] - 0.1, x + w[2] + 0.1])
		cuts.append(s[1])
		cuts.sort()
		for i in range(0, cuts.size() - 1, 2):
			var from: float = cuts[i]
			var to: float = cuts[i + 1]
			var n := maxi(1, roundi((to - from) / 0.95))
			for k in n:
				var a := lerpf(from, to, float(k) / n) - 0.03
				var e := lerpf(from, to, float(k + 1) / n) + 0.03
				var up := 0.05 * (salt % 3)
				var col: String = [STEEL, OLD, DULL, "6a7466", STEEL, "7f6f5c"][salt % 6]
				_two(a, e, s[2] + 0.01 + 0.012 * (salt % 2), s[2] + 0.055 + 0.012 * (salt % 2), s[3] + up * 0.5, s[4] - 0.08 + up, col, M, 0.01)
				if (e - a) > 0.35:
					for q: float in [0.08, e - a - 0.12]:
						for z: float in [s[3] + 0.12, s[4] - 0.16]:
							_two(a + q, a + q + 0.05, s[2] + 0.05, s[2] + 0.09, z, z + 0.05, SHINE, M, 0.01)
				salt += 1
		# 바퀴 위로는 좁은 띠 하나로 이어요
		if s[3] < w[2] * 2.0:
			_two(s[0], s[1], s[2] + 0.02, s[2] + 0.075, s[4] - 0.13, s[4] - 0.03, BLACK, M, 0.01)


func _put_spikesheets(b: Dictionary) -> void:
	_put_sheets(b)
	var w: Array = b["wheels"]
	for s: Array in b["side"]:
		var n := maxi(3, roundi((s[1] - s[0]) / 0.34))
		for i in n:
			var x := lerpf(s[0] + 0.12, s[1] - 0.12, float(i) / (n - 1))
			for row in 2:
				var z := lerpf(s[3], s[4], 0.8 - 0.42 * row)
				var by_wheel: bool = w[0].any(func(q: float) -> bool: return absf(q - x) < w[2] + 0.1) and z < w[2] * 2.0 + 0.12
				if (i + row) % 2 == 0 or by_wheel:
					continue
				_rods(Vector3(x, s[2] + 0.05, z), Vector3(x + 0.03, s[2] + 0.33, z + 0.03), 0.036, 0.007, SHINE)


# ---------------------------------------------------------------- 창

func _put_bars(b: Dictionary) -> void:
	for g: Array in b["glass"]:
		var t0: float = g[6] if g.size() > 6 else g[0]
		var t1: float = g[7] if g.size() > 7 else g[1]
		var n := maxi(3, roundi((g[1] - g[0]) / 0.21))
		for i in n + 1:
			var k := float(i) / n
			_rods(Vector3(lerpf(g[0], g[1], k), g[2] + 0.045, g[4]), Vector3(lerpf(t0, t1, k), g[3] + 0.045, g[5]), 0.024, 0.024, BLACK)
		for z: float in [0.04, 0.5, 0.96]:
			_rods(Vector3(lerpf(g[0], t0, z), lerpf(g[2], g[3], z) + 0.055, lerpf(g[4], g[5], z)), Vector3(lerpf(g[1], t1, z), lerpf(g[2], g[3], z) + 0.055, lerpf(g[4], g[5], z)), 0.03, 0.03, DULL)
	for name: String in ["shield", "back"]:
		if not b.has(name):
			continue
		var g: Array = b[name]
		var way := 1.0 if name == "shield" else -1.0
		var top: float = g[5] if g.size() > 5 else g[2]
		for i in 8:
			var y := lerpf(-1.0, 1.0, i / 7.0)
			_rod(Vector3(g[0] + way * 0.05, y * g[2], g[3] + 0.02), Vector3(g[1] + way * 0.05, y * top, g[4] + 0.02), 0.024, 0.024, BLACK)
		for z: float in [0.03, 0.5, 0.97]:
			var x := lerpf(g[0], g[1], z) + way * 0.06
			var y := lerpf(g[2], top, z)
			_rod(Vector3(x, -y, lerpf(g[3], g[4], z) + 0.03), Vector3(x, y, lerpf(g[3], g[4], z) + 0.03), 0.03, 0.03, DULL)


## 좁은 틈만 남기고 창을 덮은 철판
func _put_slits(b: Dictionary) -> void:
	for band: Array in [[0.0, 0.5, STEEL], [0.68, 1.0, DULL]]:
		for g: Array in b["glass"]:
			var z0 := lerpf(g[4] - 0.03, g[5], band[0])
			var z1 := lerpf(g[4], g[5] + 0.02, band[1])
			var t0: float = g[6] if g.size() > 6 else g[0]
			var t1: float = g[7] if g.size() > 7 else g[1]
			var x0 := lerpf(g[0], t0, band[0])
			var x1 := lerpf(g[1], t1, band[0])
			var u0 := lerpf(g[0], t0, band[1])
			var u1 := lerpf(g[1], t1, band[1])
			var y0 := lerpf(g[2], g[3], band[0]) + 0.05
			var y1 := lerpf(g[2], g[3], band[1]) + 0.05
			if b.has("back"):
				# 승용차: 둘레를 통째로 감싼 띠
				_w(x0 - 0.06, x1 + 0.06, y0, z0, z1, band[2], M, 0.01, 0, 1.0 - (u1 - u0 + 0.12) / (x1 - x0 + 0.12), (u0 + u1 - x0 - x1) * 0.5, 1.0 - y1 / y0)
			else:
				_two(x0 - 0.04, x1 + 0.04, y0 - 0.06, y0, z0, z1, band[2], M, 0.01)
			var n := maxi(2, roundi((u1 - u0) / 0.6))
			for i in n + 1:
				var x := lerpf(u0 + 0.05, u1 - 0.05, float(i) / n)
				_two(x - 0.025, x + 0.025, y1 - 0.02, y1 + 0.03, z1 - 0.11, z1 - 0.05, SHINE, M, 0.01)
		if not b.has("back"):
			var g: Array = b["shield"]
			_w(g[0] - 0.02, g[0] + 0.05, g[2] + 0.06, lerpf(g[3] - 0.03, g[4], band[0]), lerpf(g[3], g[4] + 0.02, band[1]), band[2], M, 0.01)


# ---------------------------------------------------------------- 바퀴와 지붕

func _put_guards(b: Dictionary) -> void:
	var w: Array = b["wheels"]
	var r: float = w[2]
	for x: float in w[0]:
		_two(x - r - 0.06, x + r + 0.06, w[1] + 0.04, w[1] + 0.09, r * 0.62, r * 2.0 + 0.08, DULL if x > 0.0 else OLD, M, 0.02)
		_two(x - r - 0.06, x + r + 0.06, w[1] + 0.03, w[1] + 0.11, r * 2.0 + 0.02, r * 2.0 + 0.1, BLACK, M, 0.02)
		for k: float in [-0.75, 0.0, 0.75]:
			_two(x + r * k - 0.03, x + r * k + 0.03, w[1] + 0.08, w[1] + 0.12, r * 1.6, r * 1.6 + 0.06, SHINE, M, 0.01)
		for k in 6:           # 아래로 늘어뜨린 사슬
			var u := x + r * lerpf(-0.95, 0.95, k / 5.0)
			_rods(Vector3(u, w[1] + 0.07, r * 0.64), Vector3(u, w[1] + 0.07, 0.07), 0.018, 0.018, SHINE)


func _put_blades(b: Dictionary) -> void:
	var w: Array = b["wheels"]
	var r: float = w[2]
	for x: float in w[0]:
		_two(x - r * 0.52, x + r * 0.52, w[1] + 0.03, w[1] + 0.1, r * 0.48, r * 1.52, DULL, M, 0.01, 1)
		_rods(Vector3(x, w[1] + 0.06, r), Vector3(x, w[1] + 0.5, r), 0.065, 0.01, SHINE)
		for k in 5:
			var a := TAU * k / 5.0
			var at := Vector3(x + cos(a) * r * 0.38, w[1] + 0.08, r + sin(a) * r * 0.38)
			_rods(at, at + Vector3(cos(a) * 0.05, 0.27, sin(a) * 0.05), 0.034, 0.007, SHINE)


func _put_rack(b: Dictionary) -> void:
	var r: Array = b["roof"]
	var long: float = r[1] - r[0]
	var x0: float = r[0] - minf(0.35, maxf(0.0, 1.5 - long) * 0.5)
	var x1: float = r[1] + minf(0.35, maxf(0.0, 1.5 - long) * 0.5)
	var hw: float = r[2] + 0.02
	var z: float = r[3] + 0.09
	for y: float in [hw, hw * 0.4]:
		_rods(Vector3(x0, y, z), Vector3(x1, y, z), 0.03, 0.03, BLACK)
	_rods(Vector3(x0, hw, z + 0.2), Vector3(x1, hw, z + 0.2), 0.03, 0.03, BLACK)
	for x: float in [x0, (x0 + x1) * 0.5, x1]:
		_rod(Vector3(x, -hw, z), Vector3(x, hw, z), 0.03, 0.03, BLACK)
		_rods(Vector3(x, hw, z - 0.1), Vector3(x, hw, z + 0.2), 0.026, 0.026, BLACK)
	for x: float in [x0, x1]:
		_rod(Vector3(x, -hw, z + 0.2), Vector3(x, hw, z + 0.2), 0.03, 0.03, BLACK)
	# 예비 바퀴, 기름통 둘, 묶어 둔 상자와 방수포
	var c := x0 + 0.42
	_b(c - 0.32, c + 0.32, -hw * 0.45 - 0.32, -hw * 0.45 + 0.32, z + 0.02, z + 0.24, TIRE, O, 0.06, 2)
	_b(c - 0.17, c + 0.17, -hw * 0.45 - 0.17, -hw * 0.45 + 0.17, z + 0.1, z + 0.255, "8b9094", M, 0.03, 2)
	for i in 2:
		_b(c - 0.3 + i * 0.3, c - 0.06 + i * 0.3, hw * 0.35, hw * 0.35 + 0.36, z + 0.02, z + 0.42, ["7a2a20", "4d5a38"][i], F, 0.04)
		_rod(Vector3(c - 0.18 + i * 0.3, hw * 0.35 + 0.08, z + 0.46), Vector3(c - 0.18 + i * 0.3, hw * 0.35 + 0.28, z + 0.46), 0.02, 0.02, BLACK)
	if x1 - c > 0.75:
		_b(c + 0.42, x1 - 0.1, -hw * 0.82, hw * 0.75, z + 0.02, z + 0.3, "5c6b52", C, 0.1)
		for k: float in [0.3, 0.7]:
			var x := lerpf(c + 0.42, x1 - 0.1, k)
			_rod(Vector3(x, -hw * 0.84, z + 0.18), Vector3(x, hw * 0.77, z + 0.31), 0.016, 0.016, "b89a5a", C)
	# 앞을 비추는 작은 등
	for y: float in [hw * 0.75, hw * 0.28]:
		_two(x1 + 0.0, x1 + 0.08, y - 0.08, y + 0.08, z + 0.2, z + 0.36, "e6ddb8", F, 0.03)


# ---------------------------------------------------------------- 칠해서 그린 무늬 (paintwork.gd)

## prop.gdshader의 art 번호. 차의 칠한 자리에만 무늬를 그리고 나머지는 투명하게 찍어요
const PATTERNS: Array[String] = ["stripe", "flames", "shark", "camo", "daisy", "solid"]
## 정해진 색으로 구운 차. 칠 말고 색이 정해진 쇠와 얼룩무늬에도 그리고, 통째로 덮는 칠(solid)도 구워요 (paintwork.gd의 FIXED)
const FIXED: Array[String] = ["taxi", "police", "ambulance", "firetruck", "jeep", "armytruck", "hauler", "camper", "truck", "bus"]

## 차마다의 무늬 치수(미터): [앞 끝, 폭의 반, 옆 아래, 옆 위, 앞면 아래, 앞면 위, 앞바퀴의 앞쪽 끝, 상어 눈 자리]
func coaches() -> Dictionary:
	var out := {}
	var cars := all()
	for id: String in CARS.keys() + BODIES.keys() + ["taxi", "police"]:
		var shape := "car" if id in ["taxi", "police"] else id
		var b: Dictionary = _of_car(CARS[shape]) if CARS.has(shape) else BODIES[shape]
		var s: Array = b["side"][b["side"].size() - 1]
		out[id] = {"car": cars[id], "dims": [b["front"][0], s[2], s[3], s[4], b["front"][2], b["front"][3], b["wheels"][0][0] + b["wheels"][2], b["wheels"][0][0] - b["wheels"][2] - 0.24], "all": id in FIXED}
	return out


# ---------------------------------------------------------------- 두 바퀴. dx = 스쿠터는 조금 뒤로

## 앉은 사람 (bake_people.gd의 RIDES와 같은 자리)
func _sitter(id: String) -> void:
	var low := id == "scooter"
	var hip := Vector3(-0.36 if low else -0.28, 0.1, 0.92)
	var foot := Vector3(0.12, 0.13, 0.38) if low else Vector3(-0.1, 0.2, 0.3)
	var hand := Vector3(0.29, 0.29, 1.06) if low else Vector3(0.36, 0.33, 1.1)
	var top := Vector3(-0.3 if low else -0.07, 0.17, 1.42)
	var knee := Vector3(0.1, 0.22, 0.86)
	_rods(hip, knee, 0.085, 0.07, STEEL)
	_rods(knee, foot, 0.07, 0.055, STEEL)
	_rod(Vector3(hip.x, 0, hip.z), Vector3(top.x, 0, top.z - 0.05), 0.17, 0.19, STEEL)
	_rods(top, (top + hand) * 0.5 + Vector3(0, 0.06, -0.08), 0.06, 0.05, STEEL)
	_rods((top + hand) * 0.5 + Vector3(0, 0.06, -0.08), hand, 0.05, 0.045, STEEL)
	_rod(Vector3(top.x + 0.05, 0, 1.6), Vector3(top.x + 0.07, 0, 1.7), 0.11, 0.11, STEEL)


## 손잡이 앞에 세운 방패. 위쪽에 내다볼 틈이 있어요
func _put_bikeshield(dx: float) -> void:
	var x := 0.62 + dx
	_w(x, x + 0.045, 0.36, 0.72, 1.14, STEEL, M, 0.02, 0, 0.0, -0.05)
	_w(x - 0.05, x - 0.005, 0.33, 1.2, 1.42, DULL, M, 0.02, 0, 0.0, -0.05, 0.12)
	_two(x - 0.05, x + 0.01, 0.27, 0.35, 1.12, 1.24, BLACK, M, 0.01)
	_w(x + 0.03, x + 0.07, 0.38, 0.72, 0.8, OLD, M, 0.01)
	_two(x + 0.02, x + 0.065, 0.12, 0.33, 0.86, 1.06, "6a7466", M, 0.01)
	for z: float in [0.76, 1.1]:
		_two(x + 0.04, x + 0.085, 0.27, 0.32, z - 0.02, z + 0.03, SHINE, M, 0.01)
	_rods(Vector3(x + 0.02, 0.2, 0.8), Vector3(x - 0.2, 0.1, 0.72), 0.022, 0.022, BLACK)


func _put_bikespikes(dx: float) -> void:
	_put_bikeshield(dx)
	for y: float in [-0.27, -0.09, 0.09, 0.27]:
		_rod(Vector3(0.67 + dx, y, 0.82), Vector3(1.12 + dx, y * 1.25, 0.86), 0.034, 0.006, SHINE)
	for y: float in [-0.18, 0.18]:
		_rod(Vector3(0.66 + dx, y, 1.02), Vector3(1.0 + dx, y * 1.25, 1.07), 0.03, 0.006, SHINE)


## 다리를 가리는 옆 철판
func _put_leggings(dx: float) -> void:
	_two(-0.12 + dx, 0.42 + dx, 0.34, 0.375, 0.34, 0.9, STEEL, M, 0.02)
	_two(-0.46 + dx, -0.1 + dx, 0.33, 0.36, 0.36, 0.72, OLD, M, 0.02)
	_two(-0.14 + dx, 0.44 + dx, 0.355, 0.395, 0.82, 0.9, BLACK, M, 0.01)
	for x: float in [-0.06, 0.34]:
		for z: float in [0.42, 0.76]:
			_two(x + dx, x + 0.045 + dx, 0.36, 0.41, z, z + 0.05, SHINE, M, 0.01)
	_rods(Vector3(0.2 + dx, 0.12, 0.5), Vector3(0.2 + dx, 0.35, 0.55), 0.022, 0.022, BLACK)
	_rods(Vector3(-0.3 + dx, 0.12, 0.5), Vector3(-0.3 + dx, 0.34, 0.52), 0.022, 0.022, BLACK)


## 뒷바퀴 양옆에 거는 가죽 짐가방
func _put_saddlebag(dx: float) -> void:
	_two(-1.0 - dx, -0.52 - dx, 0.14, 0.33, 0.42, 0.8, "7a4f2c", C, 0.06)
	_two(-1.02 - dx, -0.5 - dx, 0.13, 0.35, 0.66, 0.83, "8c5d36", C, 0.05)
	for x: float in [-0.9, -0.62]:
		_two(x - dx, x + 0.045 - dx, 0.3, 0.362, 0.5, 0.82, "4a2f1a", C, 0.01)
		_two(x - 0.008 - dx, x + 0.053 - dx, 0.345, 0.37, 0.58, 0.63, SHINE, M, 0.005)
	_w(-0.84 - dx, -0.68 - dx, 0.2, 0.86, 0.9, "4a2f1a", C, 0.01)
	_w(-1.02 - dx, -0.6 - dx, 0.17, 0.9, 1.12, "5c6b52", C, 0.09)


# ---------------------------------------------------------------- 지붕 기관총 (바닥 0 = 지붕. 앞 = 총구)

func _roofring() -> void:
	_w(-0.42, 0.42, 0.42, 0.0, 0.07, BLACK, M, 0.02, 2)
	_w(-0.33, 0.33, 0.33, 0.03, 0.085, "15171a", O, 0.01, 2)
	_rod(Vector3(0.34, 0, 0.05), Vector3(0.3, 0, 0.42), 0.05, 0.04, DULL)


func _roofgun() -> void:
	_roofring()
	_rods(Vector3(0.36, 0.16, 0.05), Vector3(0.3, 0.02, 0.36), 0.026, 0.026, DULL)
	_w(0.12, 0.5, 0.055, 0.42, 0.56, "2b2e31", M, 0.02)
	_w(-0.22, 0.14, 0.045, 0.41, 0.53, "23262a", M, 0.02)
	_rod(Vector3(0.5, 0, 0.5), Vector3(1.3, 0, 0.5), 0.028, 0.022, "2b2e31")
	_rod(Vector3(0.52, 0, 0.5), Vector3(0.95, 0, 0.5), 0.042, 0.042, "35393d")
	_rod(Vector3(1.26, 0, 0.5), Vector3(1.36, 0, 0.5), 0.034, 0.034, "1a1c1e")
	_rods(Vector3(-0.22, 0.02, 0.47), Vector3(-0.3, 0.12, 0.5), 0.02, 0.02, "1a1c1e")
	_b(0.14, 0.42, 0.07, 0.24, 0.34, 0.56, "4d5a38", F, 0.02)
	_b(0.2, 0.36, 0.02, 0.1, 0.52, 0.58, "c79a3c", M, 0.01)
	# 양옆으로 벌어진 방패
	_two(0.46, 0.5, 0.08, 0.42, 0.26, 0.82, STEEL, M, 0.015)
	_two(0.45, 0.51, 0.36, 0.43, 0.28, 0.8, OLD, M, 0.01)
	_w(0.46, 0.5, 0.1, 0.62, 0.82, DULL, M, 0.01)
