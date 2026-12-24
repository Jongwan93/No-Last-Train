extends SceneTree
## 사람과 좀비 그림을 구워요. 관절이 있는 몸을 8방향에서 찍어 크게 저장하고, finish.py가 도트로 줄여요.
##   godot --path . -s <이 파일의 전체 경로> -- 저장할폴더     (창이 잠깐 떠요)
const SS := 4                       # 몇 배로 크게 찍을지
const CELL := Vector2i(96, 112)      # finish.py와 body.gdshader도 같은 값을 써요
const UP := Vector3(0, 1, 0)

# 재질 번호: 0 겉옷, 1 살, 2 바지, 3 신발, 4 머리카락, 5 가방, 6 검은 총몸, 7 나무, 8 쇠, 9 국방색(좀비는 피), 10 모자
# 0~5와 10은 무채색으로 구워서 게임에서 옷 색을 곱해요. 6~9는 제 색 그대로예요.
const TINT := {0: ["b8b8b8", 1], 1: ["c4c4c4", 0], 2: ["b8b8b8", 1], 3: ["a8a8a8", 0], 4: ["a8a8a8", 0], 5: ["b4b4b4", 1], 6: ["34373c", 0], 7: ["7c5a38", 0], 8: ["73777b", 0], 9: ["5c6344", 0], 10: ["bcbcbc", 0]}
const HUMAN := {"idle": 4, "walk": 8, "run": 8, "bidle": 4, "bwalk": 8, "brun": 8, "swing": 6, "gidle": 4, "gwalk": 8, "grun": 8,
	"aim": 1, "aiml": 1, "lunge": 4, "air": 1, "climb": 4, "sit": 1, "down": 1,
	"ride": 4, "scoot": 4, "cyca": 4, "cycb": 4, "cycc": 4, "cycd": 4, "horse": 4}
## 두 바퀴에 앉은 자세: 32방향이라, 네 장이 8방향 사이를 4로 나눈 방향이에요. 자리는 vehicles.gd의 두 바퀴와 맞춰요 (미터)
## seat = 엉덩이 [앞뒤, 높이], hands = [앞뒤, 좌우, 높이], feet = [앞뒤, 좌우, 높이], lean = 숙임
const RIDES := {
	"ride": {"seat": [-0.28, 0.93], "hands": [0.36, 0.33, 1.1], "feet": [-0.1, 0.2, 0.3], "lean": 0.42},
	"scoot": {"seat": [-0.36, 0.92], "hands": [0.29, 0.29, 1.06], "feet": [0.12, 0.13, 0.38], "lean": 0.12},
	"cyc": {"seat": [-0.17, 1.04], "hands": [0.36, 0.23, 1.05], "feet": [0.0, 0.1, 0.3], "lean": 0.62},
	"horse": {"seat": [-0.06, 1.58], "hands": [0.3, 0.09, 1.72], "feet": [0.12, 0.3, 0.82], "lean": 0.12},
}
const ZOMBIE := {"idle": 4, "shamble": 8, "reach": 8, "lunge": 6, "climb": 4, "down": 1}
const HAND := {"bidle": 4, "bwalk": 8, "brun": 8}
const LONG := {"gidle": 4, "gwalk": 8, "grun": 8, "aiml": 1}
## 구울 것. only = 이 재질들만 남기는 덧그림 (무기, 모자)
const LOOKS := {
	"human": {"anims": HUMAN},
	"humanp": {"anims": HUMAN, "pack": true},
	"zombie": {"anims": ZOMBIE, "zombie": true, "blood": Vector4(1.0, 1, 2, 0)},
	"zombie2": {"anims": ZOMBIE, "zombie": true, "long": true, "blood": Vector4(0.9, 1, 6, 0)},
	"crawler": {"anims": ZOMBIE, "zombie": true, "thin": 0.8, "hunch": 0.38, "blood": Vector4(0.8, 1, 9, 0)},
	"brute": {"anims": ZOMBIE, "zombie": true, "thin": 1.42, "bulk": 1.32, "blood": Vector4(1.1, 1, 12, 0)},
	"hat": {"anims": HUMAN, "hat": true, "only": true},
	"w_club": {"anims": {"bidle": 4, "bwalk": 8, "brun": 8, "swing": 6}, "weapon": "club", "only": true},
	"w_pipe": {"anims": {"bidle": 4, "bwalk": 8, "brun": 8, "swing": 6}, "weapon": "pipe", "only": true},
	"w_hatchet": {"anims": {"bidle": 4, "bwalk": 8, "brun": 8, "swing": 6}, "weapon": "hatchet", "only": true},
	"w_knife": {"anims": {"bidle": 4, "bwalk": 8, "brun": 8, "swing": 6}, "weapon": "knife", "only": true},
	"w_pistol": {"anims": {"bidle": 4, "bwalk": 8, "brun": 8, "aim": 1}, "weapon": "pistol", "only": true},
	"w_shotgun": {"anims": LONG, "weapon": "shotgun", "only": true},
	"w_rifle": {"anims": LONG, "weapon": "rifle", "only": true},
	"w_smg": {"anims": LONG, "weapon": "smg", "only": true}, "w_ar": {"anims": LONG, "weapon": "ar", "only": true},
	"w_ak": {"anims": LONG, "weapon": "ak", "only": true}, "w_pump": {"anims": LONG, "weapon": "pump", "only": true},
	"w_mg": {"anims": LONG, "weapon": "mg", "only": true}, "w_sniper": {"anims": LONG, "weapon": "sniper", "only": true},
	"w_rpg": {"anims": LONG, "weapon": "rpg", "only": true}, "w_tube": {"anims": LONG, "weapon": "tube", "only": true},
	"w_gl": {"anims": LONG, "weapon": "gl", "only": true},
}
## 긴 총의 생김새. 한 토막 = [시작 앞뒤, 위아래, 굵기, 끝 앞뒤, 위아래, 굵기, 재질] (손잡이가 0, 미터)
const GUNS := {
	"smg": [[-0.26, -0.01, 0.016, -0.05, 0.0, 0.018, 6], [-0.27, -0.07, 0.02, -0.26, 0.02, 0.02, 6], [-0.05, 0.01, 0.033, 0.27, 0.01, 0.031, 6],
		[0.27, 0.01, 0.017, 0.37, 0.01, 0.015, 8], [0.1, -0.03, 0.022, 0.13, -0.2, 0.02, 6]],
	"ar": [[-0.29, -0.03, 0.036, -0.1, 0.0, 0.024, 6], [-0.08, 0.01, 0.035, 0.16, 0.01, 0.035, 6], [0.16, 0.01, 0.033, 0.42, 0.01, 0.029, 6],
		[0.42, 0.012, 0.015, 0.68, 0.012, 0.015, 8], [0.07, -0.03, 0.026, 0.12, -0.19, 0.024, 6], [0.0, 0.06, 0.015, 0.3, 0.055, 0.013, 8]],
	"ak": [[-0.29, -0.045, 0.036, -0.08, -0.005, 0.027, 7], [-0.08, 0.01, 0.034, 0.16, 0.01, 0.034, 8], [0.16, 0.005, 0.031, 0.37, 0.01, 0.028, 7],
		[0.37, 0.015, 0.015, 0.66, 0.015, 0.015, 8], [0.09, -0.03, 0.026, 0.14, -0.12, 0.027, 6], [0.14, -0.12, 0.027, 0.21, -0.2, 0.023, 6]],
	"pump": [[-0.29, -0.04, 0.038, -0.06, 0.0, 0.027, 6], [-0.08, 0.01, 0.033, 0.16, 0.01, 0.031, 8], [0.14, 0.02, 0.021, 0.66, 0.02, 0.021, 8],
		[0.14, -0.02, 0.017, 0.5, -0.02, 0.017, 8], [0.24, -0.02, 0.033, 0.4, -0.02, 0.033, 6]],
	"mg": [[-0.31, -0.03, 0.047, -0.1, 0.0, 0.03, 6], [-0.1, 0.01, 0.046, 0.22, 0.01, 0.043, 8], [0.22, 0.01, 0.035, 0.44, 0.01, 0.031, 6],
		[0.44, 0.015, 0.02, 0.82, 0.015, 0.018, 8], [0.04, -0.07, 0.06, 0.12, -0.14, 0.06, 9], [0.62, 0.0, 0.013, 0.66, -0.24, 0.011, 8], [0.0, 0.08, 0.016, 0.16, 0.08, 0.016, 8]],
	"sniper": [[-0.33, -0.035, 0.044, -0.06, -0.01, 0.031, 9], [-0.08, 0.005, 0.035, 0.36, 0.0, 0.031, 9], [0.1, 0.02, 0.019, 0.92, 0.02, 0.016, 8],
		[0.92, 0.02, 0.025, 0.99, 0.02, 0.025, 8], [-0.03, 0.088, 0.027, 0.24, 0.088, 0.031, 6], [0.06, -0.03, 0.024, 0.09, -0.1, 0.022, 6]],
	"rpg": [[-0.46, 0.06, 0.066, -0.36, 0.06, 0.04, 8], [-0.36, 0.06, 0.038, 0.36, 0.06, 0.038, 8], [-0.12, 0.06, 0.047, 0.16, 0.06, 0.047, 7],
		[0.36, 0.06, 0.036, 0.47, 0.06, 0.078, 9], [0.47, 0.06, 0.078, 0.7, 0.06, 0.018, 9], [0.0, 0.02, 0.02, -0.02, -0.07, 0.018, 7]],
	"tube": [[-0.5, 0.07, 0.066, 0.58, 0.07, 0.066, 9], [0.56, 0.07, 0.075, 0.61, 0.07, 0.075, 6], [-0.52, 0.07, 0.075, -0.48, 0.07, 0.075, 6],
		[0.0, 0.0, 0.02, 0.0, -0.08, 0.018, 6], [0.3, 0.0, 0.02, 0.3, -0.06, 0.018, 6], [0.02, 0.15, 0.021, 0.18, 0.15, 0.021, 6]],
	"gl": [[-0.29, -0.045, 0.042, -0.06, 0.0, 0.029, 7], [-0.06, 0.01, 0.035, 0.06, 0.01, 0.04, 8], [0.06, 0.015, 0.047, 0.43, 0.015, 0.045, 8], [0.1, -0.03, 0.035, 0.28, -0.03, 0.03, 7]],
}

var _prims: Array = []
var _f := Vector3.FORWARD


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var out: String = args[0]
	var only: Array = Array(args[1].split(",")) if args.size() > 1 else []       # 이 사람들만
	var some: Array = Array(args[2].split(",")) if args.size() > 2 else []       # 이 동작들만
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
		if not only.is_empty() and not only.has(who):
			continue
		var look: Dictionary = LOOKS[who]
		var anims: Dictionary = look["anims"]
		for anim: String in anims:
			if not some.is_empty() and not some.has(anim):
				continue
			var n: int = anims[anim]
			var fine: float = PI / 16.0 if RIDES.has(anim.trim_suffix(anim.right(1))) or RIDES.has(anim) else 0.0
			for d in 8:
				for i in 8:
					var r := rects[d * 8 + i]
					r.visible = i < n
					if i < n:
						_pose(look, anim, float(i) / n, d * PI / 4.0 + i * fine)
						_send(r.material, look)
			for k in 2:
				await process_frame
			await RenderingServer.frame_post_draw
			view.get_texture().get_image().save_png("%s/%s-%s-%d.png" % [out, who, anim, n])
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
	assert(a.size() <= 52)
	var t: Array[Vector4] = []
	for i in 12:
		var e: Array = TINT.get(i, ["808080", 0])
		var c := Color(String(e[0]))
		t.append(Vector4(c.r, c.g, c.b, e[1]))
	for pair: Array in [["count", a.size()], ["pa", a], ["pb", b], ["pm", m], ["ps", s], ["tint", t], ["blood", look.get("blood", Vector4.ZERO)], ["bulk", look.get("bulk", 1.0)]]:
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
	var long := anim.begins_with("g") or anim == "aiml"
	var kind := anim.substr(1) if anim in ["bidle", "bwalk", "brun", "gidle", "gwalk", "grun"] else anim
	var ph := t * TAU
	var ride: Dictionary = RIDES.get("cyc" if kind.begins_with("cyc") else kind, {})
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
		"aiml":
			fl = [0.17, 0.0, 0.0]; fr = [-0.15, 0.0, 0.0]; lean = 0.12; twist = -0.45; bob = -0.04
		"sit":
			fl = [0.24, 0.12, 0.0]; fr = [0.2, 0.12, 0.0]; lean = 0.3; bob = -0.3
			al = [1.05, 0.1, 0.25]; ar = [1.05, 0.1, 0.25]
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
	lean += look.get("hunch", 0.0)
	if not ride.is_empty():
		lean = ride["lean"]
		bob = ride["seat"][1] - 0.9
		var foot: Array = ride["feet"]
		spread = foot[1] - 0.015
		fl = [foot[0] + lean * 0.05, foot[2] - 0.085, 0.0]
		fr = fl.duplicate()
		if kind.begins_with("cyc"):
			# 페달: 반대쪽 발이 반 바퀴 뒤에 와요
			var turn := "abcd".find(kind.right(1)) * PI * 0.5
			for k in 2:
				var leg: Array = [fl, fr][k]
				leg[0] += cos(turn + k * PI) * 0.16
				leg[1] += -sin(turn + k * PI) * 0.16
				leg[2] = 0.12
		# 탈것이 가리는 곳: 바퀴, 엔진, 안장
		var side_way := Vector3(-f.z, 0, f.x)
		var body: Array = [[-0.7, 0.31, 0.29, -0.7, 0.31, 0.29], [0.72, 0.31, 0.29, 0.72, 0.31, 0.29], [-0.12, 0.48, 0.2, 0.2, 0.52, 0.2], [0.1, 0.84, 0.12, 0.32, 0.84, 0.12]]
		var flat_by := 0.35
		if kind == "scoot":
			body = [[-0.55, 0.52, 0.17, -0.3, 0.52, 0.17], [0.37, 0.4, 0.09, 0.37, 0.85, 0.09]]
			flat_by = 0.9
		elif kind.begins_with("cyc"):
			body = [[-0.52, 0.34, 0.32, -0.52, 0.34, 0.32], [0.52, 0.34, 0.32, 0.52, 0.34, 0.32]]
			flat_by = 0.08
		elif kind == "horse":
			# 말의 몸통, 목, 머리 (bake_animals.gd의 말과 맞춰요)
			body = [[-0.5, 1.2, 0.26, 0.5, 1.22, 0.25], [0.6, 1.34, 0.15, 0.98, 1.8, 0.09], [0.98, 1.84, 0.09, 1.28, 1.6, 0.06]]
			flat_by = 0.82
		for one: Array in body:
			_bone(f * one[0] + UP * one[1], one[2], f * (one[3] + 0.002) + UP * one[4], one[5], 11, 0.001, 0.0, flat_by, side_way)
	if bat and kind in ["idle", "walk"]:
		ar = [ar[0] * 0.4 + 0.15, 0.2, 0.55]

	var hip_h := 0.9 + bob
	var pel := UP * hip_h + f * (lean * -0.08)
	if kind == "climb": pel += f * -0.06
	if not ride.is_empty(): pel = UP * hip_h + f * float(ride["seat"][0])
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
	var thin: float = look.get("thin", 0.93 if zombie else 1.0)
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
		_bone(neck + fc * 0.05 - ut * 0.02, 0.052, neck + fc * 0.085 - ut * 0.075, 0.03, 1, 0.02)
	else:
		_bone(neck + fc * 0.06 - ut * 0.035, 0.05, neck + fc * 0.09 - ut * 0.09, 0.03, 1, 0.02)

	# 머리
	var hc := neck + hd * 0.185 + f * 0.012
	var hf := (f - hd * f.dot(hd)).normalized()
	_bone(hc - hd * 0.05 + hf * 0.018, 0.066, hc + hd * 0.035, 0.086, 1, 0.03, 9.0, 0.0, hf)
	_bone(hc + hd * 0.052 - hf * 0.022, 0.092, hc + hd * 0.045 - hf * 0.03, 0.09, 4, 0.03, 0.0)
	_bone(hc - hd * 0.02 - hf * 0.05, 0.072, hc + hd * 0.05 - hf * 0.04, 0.086, 4, 0.03, 0.0)
	if look.get("long", false):
		# 긴 머리
		_bone(hc - hf * 0.055, 0.08, hc - hd * 0.2 - hf * 0.07, 0.062, 4, 0.05, 0.0)
	if look.get("hat", false):
		_bone(hc + hd * 0.058 - hf * 0.018 - s * 0.012, 0.121, hc + hd * 0.058 - hf * 0.018 + s * 0.012, 0.121, 10, 0.02)
		_bone(hc + hd * 0.045 + hf * 0.09 - s * 0.05, 0.022, hc + hd * 0.045 + hf * 0.09 + s * 0.05, 0.022, 10, 0.05)
	if not zombie:
		_bone(hc + hd * 0.105 + hf * 0.045 - s * 0.03, 0.035, hc + hd * 0.1 + hf * 0.05 + s * 0.035, 0.03, 4, 0.04, 0.0)

	# 두 손으로 드는 총: 총의 자리를 먼저 정하고 손을 거기에 맞춰요
	var gun_at := Vector3.ZERO
	var gun_dir := Vector3.ZERO
	if long:
		if kind == "aiml":
			gun_at = pel + ut * (sh_y - 0.02) + s * 0.1 + f * 0.2
			gun_dir = f
		else:
			gun_at = pel + ut * 0.2 + s * 0.13 + f * 0.14
			gun_dir = (f * 0.55 - s * 0.62 - UP * 0.42).normalized() if kind != "run" else (f * 0.35 - s * 0.6 + UP * 0.55).normalized()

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
		if long:
			wr = gun_at + gun_dir * (0.3 if side < 0.0 else -0.02) - UP * 0.02
			el = _knee(sh, wr, 0.28, 0.26, (-UP + s * side * 0.7).normalized())
			d2 = (wr - el).normalized()
			wr -= d2 * 0.04
		if not ride.is_empty():
			var bar: Array = ride["hands"]
			wr = f * float(bar[0]) + s * side * float(bar[1]) + UP * float(bar[2])
			el = _knee(sh, wr, 0.28, 0.26, (-UP * 0.8 + s * side * 0.8).normalized())
			d2 = (wr - el).normalized()
			wr -= d2 * 0.05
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

	var weapon: String = look.get("weapon", "")
	if weapon != "" and not long:
		var out := (fc * 0.8 + ut * 0.55 + st * 0.18).normalized()
		if kind == "swing":
			out = (grip_dir + fc * 0.35).normalized()
		elif kind == "run":
			out = (fc * 0.7 + ut * 0.9).normalized()
		elif kind == "aim":
			out = fc
		match weapon:
			"club":
				_bone(grip - out * 0.1, 0.019, grip + out * 0.3, 0.024, 7, 0.01)
				_bone(grip + out * 0.3, 0.024, grip + out * 0.62, 0.038, 7, 0.02)
			"pipe":
				_bone(grip - out * 0.12, 0.02, grip + out * 0.62, 0.02, 8, 0.01)
				_bone(grip + out * 0.58, 0.03, grip + out * 0.66, 0.03, 8, 0.01)
			"hatchet":
				var blade := (fc - out * fc.dot(out) - ut * 0.4).normalized()
				_bone(grip - out * 0.08, 0.02, grip + out * 0.36, 0.02, 7, 0.01)
				_bone(grip + out * 0.32 - blade * 0.03, 0.028, grip + out * 0.33 + blade * 0.1, 0.045, 8, 0.01)
			"knife":
				_bone(grip - out * 0.03, 0.02, grip + out * 0.05, 0.02, 7, 0.01)
				_bone(grip + out * 0.07, 0.023, grip + out * 0.25, 0.01, 8, 0.01)
			"pistol":
				var aim_dir := fc if kind == "aim" else (fc * 0.8 - ut * 0.7).normalized()
				_bone(grip + ut * 0.035, 0.022, grip + aim_dir * 0.19 + ut * 0.035, 0.019, 8, 0.01)
	if weapon != "" and long and GUNS.has(weapon):
		var gu := (UP - gun_dir * UP.dot(gun_dir)).normalized()
		for g: Array in GUNS[weapon]:
			_bone(gun_at + gun_dir * float(g[0]) + gu * float(g[1]), g[2], gun_at + gun_dir * float(g[3]) + gu * float(g[4]), g[5], g[6], 0.01)
	elif weapon != "" and long:
		var wood := weapon == "rifle"
		_bone(gun_at + gun_dir * 0.12, 0.024, gun_at + gun_dir * (0.72 if wood else 0.6), 0.016 if wood else 0.022, 8, 0.01)
		_bone(gun_at - gun_dir * 0.26 - UP * 0.035, 0.04, gun_at + gun_dir * 0.1, 0.028, 7, 0.01)
		_bone(gun_at + gun_dir * 0.18 - UP * 0.015, 0.028, gun_at + gun_dir * 0.38 - UP * 0.012, 0.026, 7, 0.01)
		if wood:
			_bone(gun_at + gun_dir * 0.03 + UP * 0.05, 0.018, gun_at + gun_dir * 0.2 + UP * 0.05, 0.018, 8, 0.01)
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
