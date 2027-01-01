extends RefCounted
## 소지품 창의 큰 사람이 무기를 쥐고 서는 자세들. bake_figure.gd가 굽고, 자리들은 figure.gd가 읽는 poses.json으로 나가요.
## 좌표는 figure.gdshader와 같아요: x = 화면 오른쪽(그 사람의 왼쪽), y = 위, z = 보는 사람 쪽, 미터.
## 손마다: at = 쥔 것의 가운데, axis = 엄지 쪽 (쥔 막대를 따라), way = 손가락이 뻗는 쪽, r = 쥔 것의 반지름, point = 검지를 방아쇠울에 폈는지, pole = 팔꿈치가 가는 쪽
## turn = 발, 가슴, 머리가 돌아간 각도 (+는 화면 왼쪽을 봐요), stance = 골반, 기울기, 발 벌림, 앞뒤 벌림, stance2 = 앞무릎, 고개, 숙임

const SHOULDER := Vector3(0.186, 1.418, -0.012)
const ELBOW := Vector3(0.250, 1.140, -0.018)
const WRIST := Vector3(0.304, 0.905, 0.030)

## 총을 화면에 눕힌 각도 a(도)로 들어요. at = 오른손이 쥔 자리, far = 왼손까지의 거리
static func gun(a: float, at: Vector3, far: float, low := 0.045) -> Dictionary:
	var g := Vector3(cos(deg_to_rad(a)), sin(deg_to_rad(a)), 0.0)
	var up := Vector3(-g.y, g.x, 0.0)
	return {"angle": a, "plane": [Vector3(0, 0, 1), at],
		"r": {"at": at, "axis": up + g * 0.25, "way": g * 0.80 + Vector3(0, 0, 0.50), "r": 0.017, "point": true, "pole": Vector3(-0.80, -0.60, -0.45)},
		"l": {"at": at + g * far + up * low, "axis": g + Vector3(0, 0, 0.12), "way": Vector3(-0.45, -0.45, 0.75), "r": 0.024, "pole": Vector3(0.85, -0.5, -0.35)}}


static func all() -> Dictionary:
	var out := {}
	var base := {"turn": [0.10, 0.0, 0.0], "stance": [0.012, 0.0, 0.045, 0.05], "stance2": [0.02, 0.0, 0.0]}
	out["rifle"] = gun(-36.0, Vector3(-0.125, 1.085, 0.205), 0.29).merged({"turn": [-0.16, -0.12, -0.05], "stance": [-0.010, 0.012, 0.055, 0.075], "stance2": [0.035, 0.03, 0.03]})
	out["short"] = gun(-38.0, Vector3(-0.095, 1.075, 0.205), 0.19, 0.035).merged({"turn": [-0.16, -0.10, -0.04], "stance": [-0.010, 0.010, 0.050, 0.070], "stance2": [0.035, 0.03, 0.03]})
	out["long"] = gun(-63.0, Vector3(-0.150, 1.170, 0.232), 0.27).merged({"turn": [0.12, 0.08, 0.02], "stance": [0.014, -0.006, 0.055, 0.060], "stance2": [0.02, -0.02, 0.0]})
	var fore: Dictionary = out["long"]["l"]                  # 앞 팔뚝이 배에 파묻히지 않게 팔꿈치를 앞으로 내요
	fore["way"] = Vector3(-0.75, -0.40, 0.42)
	fore["pole"] = Vector3(0.90, -0.35, 0.25)
	out["pistol"] = gun(-38.0, Vector3(-0.025, 1.075, 0.290), 0.0, 0.0).merged({"turn": [-0.12, -0.06, -0.02], "stance": [0.0, 0.0, 0.055, 0.060], "stance2": [0.03, 0.02, 0.03]})
	var p: Dictionary = out["pistol"]
	p["l"] = {"at": p["r"]["at"] + Vector3(0.010, -0.012, -0.010), "axis": p["r"]["axis"], "way": Vector3(0.45, -0.25, 0.80), "r": 0.026, "pole": Vector3(0.75, -0.75, -0.3)}
	# 활은 보는 사람의 오른쪽 앞을 겨눠요. 그래서 활이 놓인 면이 비스듬해요
	var g := Vector3(0.62, -0.20, 0.76).normalized()
	var u := Vector3(0.16, 0.98, 0.0); u = (u - g * u.dot(g)).normalized()
	var n := g.cross(u); n = n if n.z > 0.0 else -n
	var bow := Vector3(0.215, 1.150, 0.300)
	out["bow"] = {"limb": u, "shot": g, "plane": [n, bow], "turn": [-0.20, -0.42, -0.30], "stance": [-0.008, 0.0, 0.055, 0.090], "stance2": [0.02, 0.02, 0.0],
		"l": {"at": bow, "axis": u, "way": g + Vector3(0.05, 0, 0), "r": 0.017, "pole": Vector3(0.75, -0.65, -0.3)},
		"r": {"at": bow - g * 0.165, "axis": u, "way": g + Vector3(0.45, 0, -0.1), "r": 0.010, "pole": Vector3(-0.9, -0.35, -0.35)}}
	# 두 손으로 쥐는 칼: 오른쪽 어깨 앞에 세워요. 도끼와 창: 몸 앞에 비스듬히
	var d := Vector3(-0.40, 0.916, 0.0).normalized()
	var s := Vector3(-0.120, 1.130, 0.250)
	out["sword"] = base.merged({"along": d, "plane": [Vector3(0, 0, 1), s], "turn": [-0.18, -0.10, -0.04], "stance": [-0.012, 0.012, 0.055, 0.080],
		"r": {"at": s, "axis": d, "way": Vector3(0.70, 0.15, 0.65), "r": 0.016, "pole": Vector3(-0.85, -0.6, -0.2)},
		"l": {"at": s - d * 0.105, "axis": d, "way": Vector3(-0.75, 0.0, 0.62), "r": 0.016, "pole": Vector3(0.85, -0.6, -0.2)}}, true)
	d = Vector3(-0.36, 0.933, 0.0).normalized()
	s = Vector3(-0.135, 1.175, 0.225)
	out["pole"] = base.merged({"along": d, "plane": [Vector3(0, 0, 1), s], "turn": [0.14, 0.08, 0.02], "stance": [0.016, -0.008, 0.050, 0.055],
		"r": {"at": s, "axis": d, "way": Vector3(0.80, 0.25, 0.45), "r": 0.017, "pole": Vector3(-0.9, -0.55, -0.2)},
		"l": {"at": s - d * 0.27, "axis": d, "way": Vector3(-0.80, -0.05, 0.55), "r": 0.017, "pole": Vector3(0.9, -0.35, -0.3)}}, true)
	# 한 손씩 따로 드는 자세. 몸은 같고, 화면 왼쪽 반과 오른쪽 반을 골라 붙여요
	var one := {"turn": [-0.10, -0.03, -0.02], "stance": [0.014, -0.006, 0.050, 0.060], "stance2": [0.025, 0.015, 0.0]}
	var up := Vector3(-0.42, 0.907, 0.0).normalized()
	var down := Vector3(-0.10, -0.995, 0.0).normalized()
	# 팔꿈치를 옆구리에 붙이고 아래팔은 비스듬히 앞으로. 쥔 것의 끝이 앞으로 조금 나와서 엄지와 검지의 고리가 보여요
	var blade := {"at": Vector3(-0.255, 1.030, 0.215), "along": up, "axis": up + Vector3(0, 0, 0.50), "way": Vector3(0.62, -0.30, 0.72), "r": 0.016, "pole": Vector3(-0.55, -0.55, -0.75)}
	var piece := {"at": Vector3(-0.305, 0.860, 0.110), "along": down, "axis": Vector3(-down.y, down.x, 0.0), "way": down + Vector3(0, 0, 0.12), "r": 0.016, "point": true, "pole": Vector3(-0.7, -0.2, -0.7)}
	var free := {"at": Vector3(-0.262, 0.840, 0.085), "axis": Vector3(0.62, 0.0, 0.78), "way": Vector3(0.05, -1.0, 0.16), "r": 0.0, "loose": 0.85, "pole": Vector3(-0.6, 0.0, -0.8)}
	var guard := {"at": Vector3(-0.225, 1.120, 0.250), "axis": Vector3(0.10, 1.0, 0.0), "way": Vector3(0.65, 0.1, 0.72), "r": 0.016, "pole": Vector3(-0.15, -1.0, -0.4)}
	for e: Array in [["one_a", blade, free], ["one_b", piece, blade], ["one_c", free, piece], ["one_d", blade, guard]]:
		out[e[0]] = one.merged({"r": e[1], "l": _other(e[2]), "plane": [Vector3(0, 0, 1), Vector3(0, 0, 0.1)], "plane2": [e[1]["at"].z, e[2]["at"].z]})
	return out


static func _other(h: Dictionary) -> Dictionary:
	var o := h.duplicate()
	for k in o:
		if o[k] is Vector3:
			o[k].x = -o[k].x
	return o


## 셰이더와 같은 셈: 똑바로 선 몸의 자리가 자세를 잡으면 어디로 가는지
static func body(c: Vector3, p: Dictionary) -> Vector3:
	var st: Array = p["stance"]
	var s2: Array = p["stance2"]
	var t := clampf((0.90 - c.y) / 0.82, 0.0, 1.0)
	t = t * t * (3.0 - 2.0 * t)
	var side := smoothstep(-0.03, 0.03, c.x) * 2.0 - 1.0
	c.z += s2[0] * exp(-pow((c.y - 0.50) * 4.2, 2.0)) * (0.5 + 0.5 * side)
	c.x += side * st[2] * t
	c.z += side * st[3] * t
	var a: float = lerpf(lerpf(p["turn"][0], p["turn"][1], smoothstep(0.72, 1.14, c.y)), p["turn"][2], smoothstep(1.47, 1.60, c.y))
	var v := Vector2(c.x, c.z).rotated(-a)
	var up := c.y - 0.95
	return Vector3(v.x + st[0] * exp(-up * up * 5.0) + st[1] * maxf(up, 0.0) + s2[1] * maxf(c.y - 1.5, 0.0), c.y, v.y + s2[2] * maxf(up, 0.0))


static func _frame(along: Vector3, side: Vector3) -> Basis:
	var y := along.normalized()
	var x := (side - y * side.dot(y)).normalized()
	return Basis(x, y, x.cross(y))


## 한 팔: [위팔, 아래팔, 손]의 (세상 → 똑바로 선 몸) 변환. 오른팔은 좌우를 뒤집어서 왼팔처럼 풀어요
static func arm(p: Dictionary, left: bool) -> Array:
	var h: Dictionary = p["l" if left else "r"]
	var flip := func(v: Vector3) -> Vector3: return v if left else Vector3(-v.x, v.y, v.z)
	var s: Vector3 = flip.call(body(SHOULDER if left else Vector3(-SHOULDER.x, SHOULDER.y, SHOULDER.z), p))
	var z: Vector3 = flip.call(h["axis"]).normalized()
	var way: Vector3 = flip.call(h["way"])
	var y := -(way - z * way.dot(z)).normalized()
	var x := y.cross(z)
	var r: float = h["r"]
	var wrist: Vector3 = flip.call(h["at"]) + x * (0.016 + r) + y * 0.084
	var a := SHOULDER.distance_to(ELBOW)
	var b := ELBOW.distance_to(WRIST)
	var to := wrist - s
	var far := to.length()
	if far > (a + b) * 0.995:
		print("  팔이 모자라요: %.3f / %.3f" % [far, a + b])
		far = (a + b) * 0.995
		wrist = s + to.normalized() * far
	var dir := to.normalized()
	var k := (a * a - b * b + far * far) / (2.0 * far)
	var pole: Vector3 = flip.call(h["pole"])
	pole = (pole - dir * pole.dot(dir)).normalized()
	var e := s + dir * k + pole * sqrt(maxf(0.0, a * a - k * k))
	# 팔꿈치가 굽는 축을 맞춰요
	var hinge := (e - s).cross(wrist - e)
	hinge = hinge.normalized() if hinge.length() > 0.0005 else Vector3(-1, 0, 0)
	var u0 := ELBOW - SHOULDER
	var f0 := WRIST - ELBOW
	var up := Transform3D(_frame(u0, Vector3(-1, 0, 0)), SHOULDER) * Transform3D(_frame(e - s, hinge), s).affine_inverse()
	var fore := Transform3D(_frame(f0, Vector3(-1, 0, 0)), ELBOW) * Transform3D(_frame(wrist - e, hinge), e).affine_inverse()
	var hand := Transform3D(Basis.IDENTITY, WRIST) * Transform3D(Basis(x, y, z), wrist).affine_inverse()
	var bend := rad_to_deg((wrist - e).angle_to(-y))
	print("  %s 팔꿈치 %s 손목 꺾임 %d" % ["왼" if left else "오른", flip.call(e).snapped(Vector3.ONE * 0.01), bend])
	return [up, fore, hand]


## 게임이 쓸 자리들 (미터, 화면처럼 y는 아래로): 무기를 얹는 자리와 두 축, 부위마다 [자리, 기울기]
const SPOTS := {"head": [0.0, 1.722], "neck": [0.0, 1.525], "chest": [0.0, 1.27], "belly": [0.0, 1.07], "arm": [0.226, 1.265], "hand": [0.318, 0.862], "thigh": [0.103, 0.70], "shin": [0.11, 0.33], "foot": [0.126, 0.055]}
static func places() -> Dictionary:
	var out := {}
	var poses := all()
	var flat := func(v: Vector3) -> Array: return [snappedf(v.x, 0.0001), snappedf(-v.y, 0.0001)]
	for id: String in poses:
		var p: Dictionary = poses[id]
		var e := {"spots": {}}
		for left in [false, true]:
			var h: Dictionary = p["l" if left else "r"]
			var one := {"at": flat.call(h["at"])}
			if p.has("limb"):                    # 활: 가로가 활대, 세로가 시위 쪽
				one["x"] = flat.call(p["limb"])
				one["y"] = flat.call(-p["shot"])
			else:
				var d: Vector3 = p["along"] if p.has("along") else (h["along"] if h.has("along") else (Vector3(cos(deg_to_rad(p["angle"])), sin(deg_to_rad(p["angle"])), 0.0) if p.has("angle") else Vector3.UP))
				var turn := -1.0 if left and not p.has("along") and not p.has("angle") else 1.0
				one["x"] = flat.call(d)
				one["y"] = flat.call(Vector3(d.y, -d.x, 0.0) * turn)
			e["l" if left else "r"] = one
			var limbs := arm(p, left)
			for part: String in SPOTS:
				var side := part in ["arm", "hand", "thigh", "shin", "foot"]
				if not side and left:
					continue
				var c := Vector3(SPOTS[part][0] * (1.0 if left else -1.0), SPOTS[part][1], 0.03)
				var to := func(v: Vector3) -> Vector3:
					if not part in ["arm", "hand"]:
						return body(v, p)
					var w: Vector3 = (limbs[0 if part == "arm" else 2] as Transform3D).affine_inverse() * (v if left else Vector3(-v.x, v.y, v.z))
					return w if left else Vector3(-w.x, w.y, w.z)
				var a: Vector3 = to.call(c)
				var b: Vector3 = to.call(c + Vector3(0, -0.05, 0))
				e["spots"][(("l_" if left else "r_") if side else "") + part] = [snappedf(a.x, 0.001), snappedf(a.y, 0.001), snappedf(Vector2(a.x - b.x, a.y - b.y).angle_to(Vector2(0, 1)), 0.01)]
		out[id] = e
	return out


## 셰이더에 넣을 값들
static func feed(mat: ShaderMaterial, p: Dictionary) -> void:
	var rows := []
	for left in [true, false]:
		for t: Transform3D in arm(p, left):
			for i in 3:
				rows.append(Vector4(t.basis.x[i], t.basis.y[i], t.basis.z[i], t.origin[i]))
	mat.set_shader_parameter("bone", rows)
	for left in [true, false]:
		var h: Dictionary = p["l" if left else "r"]
		mat.set_shader_parameter("fist_l" if left else "fist_r", Vector4(h["r"], 1.0 if h.get("point", false) else 0.0, h.get("loose", 0.0), 0.0))
	mat.set_shader_parameter("twist", Vector3(p["turn"][0], p["turn"][1], p["turn"][2]))
	mat.set_shader_parameter("stance", Vector4(p["stance"][0], p["stance"][1], p["stance"][2], p["stance"][3]))
	mat.set_shader_parameter("stance2", Vector4(p["stance2"][0], p["stance2"][1], p["stance2"][2], 0.0))
	var n: Vector3 = p["plane"][0]
	mat.set_shader_parameter("plane", Vector4(n.x, n.y, n.z, n.dot(p["plane"][1])))
