extends SceneTree
## 사람과 좀비 그림을 구워요. 관절이 있는 몸을 8방향에서 찍어 크게 저장하고, finish.py가 도트로 줄여요.
##   godot --path . -s <이 파일의 전체 경로> -- 저장할폴더     (창이 잠깐 떠요)
const SS := 4                       # 몇 배로 크게 찍을지
const CELL := Vector2i(96, 88)      # finish.py와 body.gdshader도 같은 값을 써요
const UP := Vector3(0, 1, 0)

# 재질 번호: 0 겉옷, 1 살, 2 바지, 3 신발, 4 머리카락, 5 가방, 6 속옷(티셔츠), 7 나무, 8 쇠
const PLAYER := {"tint": {0: ["6e2623", 1], 1: ["c08d6c", 0], 2: ["343d4c", 1], 3: ["2a2420", 0], 4: ["1d1714", 0], 5: ["4c5236", 1], 6: ["77736a", 1], 7: ["7c5a38", 0], 8: ["4a4d52", 0]},
	"pack": true, "blood": Vector4(0, 0, 1, 0)}
const LOOKS := {
	"player": PLAYER,
	"player_light": PLAYER,
	"walker0": {"tint": {0: ["6a6c60", 1], 1: ["7f8a6c", 0], 2: ["3a3831", 1], 3: ["221f1c", 0], 4: ["24221b", 0], 6: ["6a6c60", 1]}, "zombie": true, "blood": Vector4(1.0, 1, 2, 0)},
	"walker1": {"tint": {0: ["46505c", 1], 1: ["8b8a74", 0], 2: ["4d4636", 1], 3: ["221f1c", 0], 4: ["4a3a28", 0], 6: ["46505c", 1]}, "zombie": true, "blood": Vector4(0.8, 1, 5, 0)},
	"walker2": {"tint": {0: ["47523f", 1], 1: ["8a8f76", 0], 2: ["2c3138", 1], 3: ["221f1c", 0], 4: ["3a3835", 0], 6: ["47523f", 1]}, "zombie": true, "blood": Vector4(1.1, 1, 9, 0)},
}
const ANIMS := {
	"player": {"idle": 4, "walk": 8, "run": 8, "swing": 6, "bidle": 4, "bwalk": 8, "brun": 8, "aim": 1, "lunge": 4, "air": 1, "climb": 4, "down": 1},
	"walker0": {"idle": 4, "shamble": 8, "reach": 8, "lunge": 6, "climb": 4, "down": 1},
}

var _prims: Array = []
var _f := Vector3.FORWARD


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var out: String = args[0]
	var only: String = args[1] if args.size() > 1 else ""
	var shader := Shader.new()
	shader.code = FileAccess.get_file_as_string(get_script().resource_path.get_base_dir() + "/body.gdshader")
	var view := SubViewport.new()
	view.transparent_bg = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	view.size = Vector2i(CELL.x * 8, CELL.y * 8) * SS
	root.add_child(view)
	var rects: Array[ColorRect] = []
	for d in 8:
		for i in 8:
			var r := ColorRect.new()
			r.size = CELL * SS
			r.position = Vector2(i * CELL.x, d * CELL.y) * SS
			r.material = ShaderMaterial.new()
			r.material.shader = shader
			view.add_child(r)
			rects.append(r)
	for who: String in LOOKS:
		if only != "" and only != who:
			continue
		var look: Dictionary = LOOKS[who].duplicate()
		look["pack"] = who == "player"
		var anims: Dictionary = ANIMS["player" if who.begins_with("player") else "walker0"]
		for anim: String in anims:
			var n: int = anims[anim]
			for d in 8:
				for i in 8:
					var r := rects[d * 8 + i]
					r.visible = i < n
					if i < n:
						_pose(look, anim, float(i) / n, d * PI / 4.0)
						_send(r.material, look)
			for k in 2:
				await process_frame
			await RenderingServer.frame_post_draw
			view.get_texture().get_image().save_png("%s/%s_%s_%d.png" % [out, who, anim, n])
		print(who)
	quit()


func _send(mat: ShaderMaterial, look: Dictionary) -> void:
	var a: Array[Vector4] = []
	var b: Array[Vector4] = []
	var m: Array[Vector4] = []
	var s: Array[Vector4] = []
	for p: Array in _prims:
		a.append(Vector4(p[0].x, p[0].y, p[0].z, p[1]))
		b.append(Vector4(p[2].x, p[2].y, p[2].z, p[3]))
		m.append(Vector4(p[4], p[5], p[6], p[7]))
		s.append(Vector4(p[8].x, p[8].y, p[8].z, 0))
	assert(a.size() <= 44)
	var t: Array[Vector4] = []
	for i in 12:
		var e: Array = look["tint"].get(i, ["808080", 0])
		var c := Color(String(e[0]))
		t.append(Vector4(c.r, c.g, c.b, e[1]))
	for pair: Array in [["count", a.size()], ["pa", a], ["pb", b], ["pm", m], ["ps", s], ["tint", t], ["blood", look["blood"]]]:
		mat.set_shader_parameter(pair[0], pair[1])


## 뼈대 하나. mat = 재질, k = 같은 재질끼리 섞이는 정도, tag = 무늬 구분, squash = 앞뒤 납작함(0이면 안 함)
func _bone(a: Vector3, ra: float, b: Vector3, rb: float, mat: int, k := 0.03, tag := 0.0, squash := 0.0, front := Vector3.ZERO) -> void:
	_prims.append([a, ra, b, rb, mat, k, tag, squash, _f if front == Vector3.ZERO else front])


## 두 마디 다리: 엉덩이에서 발목까지, 무릎이 앞으로 굽어요.
func _knee(hip: Vector3, foot: Vector3, l1: float, l2: float, fwd: Vector3) -> Vector3:
	var v := foot - hip
	var d := clampf(v.length(), 0.05, l1 + l2 - 0.001)
	var dir := v.normalized()
	var x := (l1 * l1 - l2 * l2 + d * d) / (2.0 * d)
	var h := sqrt(maxf(0.0, l1 * l1 - x * x))
	return hip + dir * x + (fwd - dir * fwd.dot(dir)).normalized() * h


## 걸을 때 발의 자리: [앞뒤, 높이, 발끝 들림]
func _step(p: float, reach: float, lift: float) -> Array:
	p = fposmod(p, 1.0)
	if p < 0.55:
		return [lerpf(reach, -reach, p / 0.55), 0.0, 0.0]
	var k := (p - 0.55) / 0.45
	return [lerpf(-reach, reach, smoothstep(0.0, 1.0, k)), sin(k * PI) * lift, -0.5 * (1.0 - k) + 0.35 * k]


func _pose(look: Dictionary, anim: String, t: float, ang: float) -> void:
	_prims = []
	var zombie: bool = look.get("zombie", false)
	var f := Vector3(cos(ang), 0, sin(ang))      # 바라보는 방향 (z = 카메라 쪽)
	var s := Vector3(-f.z, 0, f.x)               # 몸의 오른쪽 … 화면에서 시계 방향
	_f = f
	var bat := anim.begins_with("b") or anim == "swing"
	var kind := anim.substr(1) if anim in ["bidle", "bwalk", "brun"] else anim
	var ph := t * TAU
	var lean := 0.05
	var bob := 0.0
	var twist := 0.0
	var fl := [0.05, 0.0, 0.0]
	var fr := [-0.05, 0.0, 0.0]
	var spread := 0.095
	# 팔: [앞뒤 각도, 벌어짐, 팔꿈치]
	var al := [0.05, 0.16, 0.25]
	var ar := [0.05, 0.16, 0.25]
	var head := Vector3(0, 0, 0)                 # 앞, 옆 기울기
	match kind:
		"idle":
			bob = -0.012 - 0.008 * sin(ph)
			al[1] += 0.02 * sin(ph)
		"walk":
			fl = _step(t, 0.27, 0.09); fr = _step(t + 0.5, 0.27, 0.09)
			lean = 0.1; bob = -0.035 + 0.02 * cos(ph * 2.0); twist = 0.14 * cos(ph)
			al = [-0.45 * cos(ph), 0.14, 0.35]; ar = [0.45 * cos(ph), 0.14, 0.35]
		"run":
			fl = _step(t, 0.42, 0.26); fr = _step(t + 0.5, 0.42, 0.26)
			lean = 0.3; bob = -0.07 + 0.035 * cos(ph * 2.0); twist = 0.25 * cos(ph)
			al = [-0.85 * cos(ph), 0.16, 1.35]; ar = [0.85 * cos(ph), 0.16, 1.35]
		"swing":
			# 어깨 뒤로 젖혔다가 앞으로 내려쳐요
			var k := smoothstep(0.0, 0.55, t)
			fl = [0.22, 0.0, 0.0]; fr = [-0.2, 0.0, 0.0]
			lean = lerpf(-0.06, 0.32, k); twist = lerpf(-0.6, 0.65, k); bob = -0.05
			ar = [lerpf(2.7, 0.75, k), 0.3, lerpf(1.1, 0.15, k)]; al = [lerpf(1.9, 0.6, k), -0.1, lerpf(1.2, 0.6, k)]
		"aim":
			fl = [0.16, 0.0, 0.0]; fr = [-0.14, 0.0, 0.0]; lean = 0.08; twist = 0.25; bob = -0.03
			ar = [1.42, -0.22, 0.1]; al = [1.35, -0.45, 0.35]
		"air":
			fl = [0.3, 0.38, 0.2]; fr = [-0.3, 0.22, -0.5]; lean = 0.3; bob = 0.0
			al = [1.5, 0.35, 0.3]; ar = [1.1, 0.4, 0.4]
		"climb":
			fl = [0.16, 0.12 + 0.14 * sin(ph), 0.3]; fr = [0.16, 0.12 - 0.14 * sin(ph), 0.3]; lean = 0.05
			al = [2.7 + 0.25 * sin(ph), 0.12, 0.2]; ar = [2.7 - 0.25 * sin(ph), 0.12, 0.2]
		"lunge":
			var k := sin(minf(t * 1.3, 1.0) * PI)
			fl = [0.2 + 0.1 * k, 0.0, 0.0]; fr = [-0.24, 0.0, -0.2]; lean = 0.3 + 0.28 * k; bob = -0.07
			al = [1.35 + 0.3 * k, 0.16, 0.5 - 0.4 * k]; ar = [1.55 + 0.2 * k, 0.12, 0.6 - 0.5 * k]; head = Vector3(-0.1, 0.1, 0)
		"shamble":
			# 한쪽 다리를 끌어요
			fl = _step(t, 0.19, 0.06); fr = _step(t + 0.5, 0.13, 0.015)
			lean = 0.24 + 0.04 * sin(ph); bob = -0.06 + 0.025 * cos(ph); twist = 0.2 + 0.12 * cos(ph)
			al = [0.5 + 0.15 * sin(ph), 0.16, 0.7]; ar = [-0.05 - 0.2 * cos(ph), 0.12, 0.12]; head = Vector3(0.14, 0.32, 0)
		"reach":
			fl = _step(t, 0.27, 0.1); fr = _step(t + 0.5, 0.2, 0.04)
			lean = 0.34 + 0.05 * sin(ph); bob = -0.07 + 0.03 * cos(ph * 2.0); twist = 0.16 * cos(ph)
			al = [1.4 + 0.14 * sin(ph), 0.12, 0.3]; ar = [1.2 - 0.16 * sin(ph), 0.18, 0.55]; head = Vector3(-0.15, 0.18, 0)
	if zombie and kind == "idle":
		lean = 0.22; twist = 0.18; al = [0.35, 0.14, 0.4]; ar = [0.05 + 0.03 * sin(ph), 0.1, 0.12]; head = Vector3(0.2, 0.34, 0); bob -= 0.03
	if bat and kind in ["idle", "walk"]:
		ar = [ar[0] * 0.4 + 0.15, 0.2, 0.55]

	var hip_h := 0.9 + bob
	var pel := UP * hip_h + f * (lean * -0.08)
	if kind == "climb": pel += f * -0.06
	var ut := (UP * cos(lean) + f * sin(lean)).normalized()
	var ft := (f * cos(lean) - UP * sin(lean)).normalized()
	var st := (s * cos(twist) + ft * sin(twist)).normalized()
	var fc := (ft * cos(twist) - s * sin(twist)).normalized()    # 가슴이 향한 쪽
	var sh_y := 0.5

	# 다리
	var side := -1.0
	for leg: Array in [fl, fr]:
		var hip := pel + s * side * spread
		var ankle: Vector3 = f * (leg[0] - lean * 0.05) + s * side * (spread + 0.015) + UP * (0.085 + leg[1])
		var knee := _knee(hip, ankle, 0.42, 0.42, f + s * side * 0.12)
		var bare := zombie and side > 0.0
		_bone(hip, 0.088, knee, 0.064, 2, 0.05, side + 2.0)
		if bare:
			# 찢어진 바지 아래 드러난 정강이
			_bone(knee, 0.064, knee.lerp(ankle, 0.35), 0.062, 2, 0.03, 4.0)
			_bone(knee.lerp(ankle, 0.3), 0.044, ankle, 0.033, 1, 0.02, 5.0)
		else:
			_bone(knee, 0.063, ankle + UP * 0.02, 0.056, 2, 0.04, side + 5.0)
		var toe := (f * cos(leg[2]) + UP * sin(leg[2])).normalized()
		_bone(ankle + UP * 0.03, 0.05, ankle - UP * 0.03, 0.052, 3, 0.03)
		_bone(ankle - UP * 0.038 - toe * 0.03, 0.045, ankle - UP * 0.042 + toe * 0.13, 0.038, 3, 0.04)
		side = 1.0
	_bone(pel - s * 0.06, 0.105, pel + s * 0.06, 0.105, 2, 0.06, 0.0)

	# 몸통
	var thin := 0.93 if zombie else 1.0
	_bone(pel + ut * 0.09 - s * 0.075, 0.108 * thin, pel + ut * 0.09 + s * 0.075, 0.108 * thin, 0, 0.09, 1.0, 0.9)
	_bone(pel + ut * 0.24 - st * 0.07, 0.112 * thin, pel + ut * 0.24 + st * 0.07, 0.112 * thin, 0, 0.09, 1.0, 0.9, fc)
	_bone(pel + ut * 0.38 - st * 0.09, 0.122 * thin, pel + ut * 0.38 + st * 0.09, 0.122 * thin, 0, 0.09, 1.0, 0.88, fc)
	_bone(pel + ut * (sh_y - 0.015) - st * 0.15, 0.062, pel + ut * (sh_y - 0.015) + st * 0.15, 0.062, 0, 0.07, 1.0)
	var neck := pel + ut * (sh_y + 0.03)
	var hd := (ut + UP * 0.8 + f * head.x + s * head.y).normalized()
	_bone(neck, 0.052, neck + hd * 0.09, 0.047, 1, 0.02)
	if not zombie:
		# 두건 달린 겉옷의 깃과 안에 입은 티셔츠
		_bone(neck - fc * 0.075 - st * 0.06 + ut * 0.02, 0.048, neck - fc * 0.075 + st * 0.06 + ut * 0.02, 0.048, 0, 0.05, 2.0)
		_bone(neck + fc * 0.05 - ut * 0.02, 0.052, neck + fc * 0.085 - ut * 0.075, 0.03, 6, 0.02)
	else:
		_bone(neck + fc * 0.06 - ut * 0.035, 0.05, neck + fc * 0.09 - ut * 0.09, 0.03, 1, 0.02)

	# 머리
	var hc := neck + hd * 0.185 + f * 0.012
	var hf := (f - hd * f.dot(hd)).normalized()
	_bone(hc - hd * 0.05 + hf * 0.018, 0.066, hc + hd * 0.035, 0.086, 1, 0.03, 9.0, 0.0, hf)
	_bone(hc + hd * 0.052 - hf * 0.022, 0.092, hc + hd * 0.045 - hf * 0.03, 0.09, 4, 0.03, 0.0)
	_bone(hc - hd * 0.02 - hf * 0.05, 0.072, hc + hd * 0.05 - hf * 0.04, 0.086, 4, 0.03, 0.0)
	if not zombie:
		_bone(hc + hd * 0.105 + hf * 0.045 - s * 0.03, 0.035, hc + hd * 0.1 + hf * 0.05 + s * 0.035, 0.03, 4, 0.04, 0.0)

	# 팔
	side = -1.0
	var grip := Vector3.ZERO
	var grip_dir := Vector3.ZERO
	for arm: Array in [al, ar]:
		var sh := pel + ut * (sh_y - 0.03) + st * side * 0.185
		var a1: float = arm[0]
		var a2: float = arm[0] + arm[2]
		var d1: Vector3 = (-ut * cos(a1) + fc * sin(a1) + st * side * arm[1]).normalized()
		var d2: Vector3 = (-ut * cos(a2) + fc * sin(a2) + st * side * (arm[1] * 0.3)).normalized()
		var el := sh + d1 * 0.28
		var wr := el + d2 * 0.235
		_bone(sh, 0.062 * thin, el, 0.05 * thin, 0, 0.04, side + 11.0)
		if zombie and side < 0.0:
			_bone(el, 0.05, el + d2 * 0.05, 0.05, 0, 0.03, 12.0)
			_bone(el, 0.038, wr, 0.03, 1, 0.02, 13.0)
		else:
			_bone(el, 0.05 * thin, wr, 0.042 * thin, 0, 0.03, side + 14.0)
		_bone(wr + d2 * 0.03, 0.036, wr + d2 * 0.085, 0.029, 1, 0.02, 7.0)
		grip = wr + d2 * 0.06
		grip_dir = d2
		side = 1.0

	if bat:
		var out := (fc * 0.8 + ut * 0.55 + st * 0.18).normalized()
		if kind == "swing":
			out = (grip_dir + fc * 0.35).normalized()
		elif kind == "run":
			out = (fc * 0.7 + ut * 0.9).normalized()
		_bone(grip - out * 0.1, 0.019, grip + out * 0.3, 0.024, 7, 0.01)
		_bone(grip + out * 0.3, 0.024, grip + out * 0.62, 0.038, 7, 0.02)
	if kind == "aim":
		_bone(grip - fc * 0.02 + ut * 0.03, 0.024, grip + fc * 0.2 + ut * 0.035, 0.018, 8, 0.01)
	if look.get("pack", false):
		var c := pel + ut * 0.3 - fc * 0.185
		_bone(c - ut * 0.13 - st * 0.07, 0.1, c - ut * 0.13 + st * 0.07, 0.1, 5, 0.09, 1.0, 0.8, fc)
		_bone(c + ut * 0.1 - st * 0.06, 0.095, c + ut * 0.1 + st * 0.06, 0.095, 5, 0.09, 1.0, 0.8, fc)
		_bone(c - ut * 0.1 - fc * 0.08 - st * 0.045, 0.045, c - ut * 0.1 - fc * 0.08 + st * 0.045, 0.045, 5, 0.03, 2.0)
		for k: float in [-1.0, 1.0]:
			_bone(pel + ut * 0.5 + st * k * 0.105 + fc * 0.03, 0.028, pel + ut * 0.3 + st * k * 0.12 + fc * 0.095, 0.02, 5, 0.01, 3.0)

	if kind == "down":
		_lay(f, s)


## 서 있는 몸을 바닥에 눕혀요 (앞으로 엎어진 모습).
func _lay(f: Vector3, s: Vector3) -> void:
	for p: Array in _prims:
		for i: int in [0, 2]:
			var v: Vector3 = p[i]
			var h := v.y - 0.9
			var fwd := v.dot(f)
			var sd := v.dot(s)
			# 팔다리를 조금씩 흩어 놓아요
			if h < -0.1: sd *= 1.0 + absf(h) * 1.1
			p[i] = f * h * 0.98 + s * sd + UP * (0.12 - fwd * 0.8)
		var q: Vector3 = p[8]
		p[8] = f * q.y + s * q.dot(s) - UP * q.dot(f)
