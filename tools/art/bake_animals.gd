extends SceneTree
## 짐승과 새를 구워요. 사람과 같은 셰이더(body.gdshader)로 둥근 뼈대의 모임을 여러 방향에서 찍고, animals.py가 줄여서 모아요.
##   godot --path . -s <이 파일의 전체 경로> -- 저장할폴더 [누구,...] [동작,...]     (창이 잠깐 떠요)
const SS := 4
const UP := Vector3(0, 1, 0)

# 재질: 0 털(게임에서 색을 곱해요), 1 둘째 색 털(배, 갈기, 얼룩), 2 발굽과 코, 3 뿔과 부리, 4 살갗, 5 눈, 6 볏, 7 안장
const TINT := {0: ["c0c0c0", 0], 1: ["c0c0c0", 0], 2: ["2e2823", 0], 3: ["cbb68c", 0], 4: ["c98f86", 0], 5: ["0a0908", 0], 6: ["b3261f", 0], 7: ["5a3a24", 0]}

## 네발짐승. 길이는 모두 미터예요.
## high = 다리 이음매의 높이, long = 앞뒤 다리 사이의 반, chest / belly / rump = 몸통 굵기, thin = 몸통의 좌우 납작함
## neck = [길이, 세운 각도, 뿌리 굵기, 끝 굵기], head = [길이, 뒤통수 굵기, 주둥이 굵기], leg = [허벅지, 무릎, 발목 굵기], ear = [길이, 벌어짐, 굵기]
## tail = [길이, 처진 각도(0 = 뒤로, 1.5 = 아래로), 뿌리 굵기, 끝 굵기], cell = 한 장의 크기, foot = 발이 놓일 자리
const BEASTS := {
	"horse": {"dirs": 16, "cell": Vector2i(152, 136), "foot": Vector2(76, 100), "anims": {"idle": 4, "walk": 8, "run": 8, "eat": 2, "down": 1},
		"high": 1.16, "long": 0.54, "chest": 0.255, "belly": 0.255, "rump": 0.27, "thin": 0.84, "neck": [0.6, 0.92, 0.195, 0.125], "head": [0.44, 0.118, 0.074], "leg_mat": 1,
		"leg": [0.13, 0.062, 0.04], "ear": [0.11, 0.05, 0.028], "tail": [0.62, 1.3, 0.04, 0.075], "tail_mat": 1, "mane": true, "stride": 0.42},
	"saddle": {"like": "horse", "only": 7},
	"cow": {"cell": Vector2i(152, 124), "foot": Vector2(76, 88), "anims": {"idle": 4, "walk": 8, "run": 8, "eat": 2, "lie": 1, "down": 1},
		"high": 0.92, "long": 0.6, "chest": 0.31, "belly": 0.335, "rump": 0.29, "thin": 0.86, "neck": [0.36, 0.42, 0.2, 0.15], "head": [0.36, 0.135, 0.092],
		"leg": [0.13, 0.068, 0.05], "ear": [0.16, 0.95, 0.035], "tail": [0.66, 1.5, 0.025, 0.035], "horn": true, "udder": true, "patchy": 0.52, "stride": 0.32},
	"calf": {"like": "cow", "scale": 0.58, "horn": false, "udder": false, "cell": Vector2i(96, 80), "foot": Vector2(48, 56), "anims": {"idle": 4, "walk": 8, "run": 4, "eat": 2, "lie": 1, "down": 1}},
	"pig": {"cell": Vector2i(96, 76), "foot": Vector2(48, 52), "anims": {"idle": 4, "walk": 8, "run": 4, "eat": 2, "lie": 1, "down": 1},
		"high": 0.4, "long": 0.34, "chest": 0.215, "belly": 0.235, "rump": 0.225, "thin": 0.92, "neck": [0.13, 0.12, 0.19, 0.16], "head": [0.26, 0.145, 0.062],
		"leg": [0.095, 0.055, 0.045], "ear": [0.13, 0.5, 0.045], "tail": [0.12, 0.2, 0.018, 0.014], "snout": true, "stride": 0.16},
	"sheep": {"cell": Vector2i(96, 84), "foot": Vector2(48, 58), "anims": {"idle": 4, "walk": 8, "run": 4, "eat": 2, "lie": 1, "down": 1},
		"high": 0.5, "long": 0.3, "chest": 0.235, "belly": 0.255, "rump": 0.24, "thin": 0.95, "neck": [0.24, 0.75, 0.15, 0.1], "head": [0.22, 0.082, 0.052], "head_mat": 1, "leg_mat": 1,
		"leg": [0.08, 0.034, 0.03], "ear": [0.12, 1.0, 0.026], "tail": [0.13, 1.35, 0.05, 0.04], "wool": true, "stride": 0.18},
	"deer": {"cell": Vector2i(116, 116), "foot": Vector2(58, 82), "anims": {"idle": 4, "walk": 8, "run": 8, "eat": 2, "down": 1},
		"high": 0.8, "long": 0.37, "chest": 0.165, "belly": 0.155, "rump": 0.165, "thin": 0.8, "neck": [0.42, 1.0, 0.1, 0.066], "head": [0.25, 0.07, 0.038],
		"leg": [0.085, 0.036, 0.024], "ear": [0.15, 0.75, 0.032], "tail": [0.13, 1.0, 0.035, 0.022], "tail_mat": 1, "pale": true, "antler": true, "stride": 0.34},
	"doe": {"like": "deer", "antler": false, "cell": Vector2i(116, 100), "foot": Vector2(58, 68)},
	"boar": {"cell": Vector2i(108, 84), "foot": Vector2(54, 58), "anims": {"idle": 4, "walk": 8, "run": 8, "eat": 2, "down": 1},
		"high": 0.45, "long": 0.35, "chest": 0.245, "belly": 0.22, "rump": 0.185, "thin": 0.8, "neck": [0.16, 0.05, 0.21, 0.17], "head": [0.36, 0.15, 0.05],
		"leg": [0.085, 0.045, 0.034], "ear": [0.12, 0.35, 0.04], "tail": [0.2, 1.3, 0.016, 0.022], "snout": true, "tusk": true, "crest": true, "stride": 0.2},
	"dog": {"cell": Vector2i(84, 72), "foot": Vector2(42, 50), "anims": {"idle": 4, "walk": 8, "run": 8, "eat": 2, "bite": 4, "sit": 1, "lie": 1, "down": 1},
		"high": 0.43, "long": 0.245, "chest": 0.125, "belly": 0.098, "rump": 0.108, "thin": 0.85, "neck": [0.19, 0.85, 0.088, 0.072], "head": [0.21, 0.082, 0.036],
		"leg": [0.066, 0.032, 0.027], "ear": [0.1, 0.3, 0.034], "tail": [0.24, -0.5, 0.034, 0.024], "pale": true, "stride": 0.2, "paw": true},
	# 동물원에서 나온 것들. stripe = [무늬 종류, 촘촘함, 굵기, 재질] (body.gdshader)
	"tiger": {"cell": Vector2i(148, 112), "foot": Vector2(74, 74), "anims": {"idle": 2, "walk": 8, "stalk": 6, "run": 6, "eat": 1, "bite": 4, "sit": 1, "lie": 1, "down": 1},
		"high": 0.64, "long": 0.47, "chest": 0.205, "belly": 0.185, "rump": 0.19, "thin": 0.82, "neck": [0.2, 0.55, 0.16, 0.135], "head": [0.17, 0.158, 0.09],
		"leg": [0.115, 0.064, 0.056], "ear": [0.085, 0.62, 0.055], "tail": [0.78, 0.55, 0.036, 0.032], "pale": true, "stride": 0.3, "paw": true, "slack": 1.05, "stripe": [1, 7.0, 0.3, 2]},
	"lioness": {"like": "tiger", "anims": {"idle": 2, "walk": 8, "run": 6, "bite": 4, "sit": 1, "lie": 1, "down": 1}, "stripe": [0, 0, 0, 0], "tuft": true},
	"lion": {"like": "tiger", "anims": {"idle": 2, "walk": 8, "run": 6, "bite": 4, "sit": 1, "lie": 1, "down": 1}, "stripe": [0, 0, 0, 0], "tuft": true, "pale": false, "ruff": true, "chest": 0.22},
	"bear": {"cell": Vector2i(148, 116), "foot": Vector2(74, 78), "anims": {"idle": 2, "walk": 8, "run": 6, "eat": 1, "sit": 1, "down": 1},
		"high": 0.68, "long": 0.42, "chest": 0.29, "belly": 0.31, "rump": 0.3, "thin": 0.88, "neck": [0.2, 0.3, 0.23, 0.18], "head": [0.23, 0.165, 0.075], "muzzle": true,
		"leg": [0.145, 0.1, 0.088], "ear": [0.06, 0.7, 0.055], "tail": [0.08, 0.6, 0.05, 0.04], "stride": 0.28, "paw": true, "slack": 1.03},
	"zebra": {"like": "horse", "dirs": 8, "scale": 0.86, "anims": {"idle": 2, "walk": 8, "run": 6, "eat": 1, "down": 1}, "leg_mat": 0, "ear": [0.15, 0.3, 0.036], "stripe": [1, 8.5, 0.46, 2], "cell": Vector2i(136, 124), "foot": Vector2(68, 90)},
	"giraffe": {"cell": Vector2i(196, 236), "foot": Vector2(98, 184), "anims": {"idle": 2, "walk": 6, "run": 4, "down": 1},
		"high": 1.78, "long": 0.5, "chest": 0.35, "belly": 0.31, "rump": 0.28, "thin": 0.8, "neck": [1.7, 1.12, 0.21, 0.115], "head": [0.44, 0.13, 0.07], "leg_mat": 1,
		"leg": [0.15, 0.075, 0.052], "ear": [0.17, 1.1, 0.036], "tail": [0.8, 1.35, 0.03, 0.02], "tuft": true, "knob": true, "stride": 0.5, "slack": 1.015, "stripe": [2, 4.6, 0.13, 1]},
	"elephant": {"cell": Vector2i(248, 212), "foot": Vector2(124, 148), "anims": {"idle": 2, "walk": 6, "run": 4, "bite": 2, "down": 1},
		"high": 1.62, "long": 0.68, "chest": 0.62, "belly": 0.7, "rump": 0.6, "thin": 0.84, "neck": [0.32, 0.4, 0.46, 0.4], "head": [0.3, 0.4, 0.24],
		"leg": [0.3, 0.215, 0.19], "ear": [0.02, 0.4, 0.02], "tail": [0.8, 1.4, 0.05, 0.03], "trunk": true, "stride": 0.42, "paw": true, "slack": 1.012},
	"cat": {"cell": Vector2i(56, 48), "foot": Vector2(28, 34), "anims": {"idle": 4, "walk": 8, "run": 8, "sit": 1, "down": 1},
		"high": 0.235, "long": 0.155, "chest": 0.075, "belly": 0.072, "rump": 0.075, "thin": 0.88, "neck": [0.08, 0.7, 0.056, 0.05], "head": [0.075, 0.066, 0.04],
		"leg": [0.04, 0.024, 0.021], "ear": [0.065, 0.3, 0.024], "tail": [0.32, -0.35, 0.022, 0.018], "pale": true, "patchy": 0.6, "stride": 0.12, "paw": true},
	"rat": {"cell": Vector2i(40, 32), "foot": Vector2(20, 22), "anims": {"idle": 1, "run": 4, "down": 1},
		"high": 0.062, "long": 0.075, "chest": 0.046, "belly": 0.054, "rump": 0.056, "thin": 0.95, "neck": [0.03, 0.1, 0.045, 0.04], "head": [0.085, 0.043, 0.016],
		"leg": [0.022, 0.014, 0.012], "ear": [0.03, 0.4, 0.02], "tail": [0.24, 0.1, 0.012, 0.007], "tail_mat": 4, "stride": 0.05, "paw": true},
}
## 새. body = [앞뒤 반 길이, 굵기], high = 몸 가운데의 높이, neck = [길이, 굵기], head = 머리 굵기, beak = 부리 길이, wing = 펼친 날개 한쪽의 길이, tail = 꼬리 길이
const BIRDS := {
	"chicken": {"cell": Vector2i(56, 56), "foot": Vector2(28, 38), "anims": {"idle": 2, "walk": 4, "eat": 2, "lie": 1, "fly": 2, "down": 1},
		"body": [0.09, 0.115], "high": 0.25, "neck": [0.17, 0.056], "head": 0.052, "beak": 0.05, "wing": 0.24, "tail": 0.13, "tail_up": 1.0, "comb": true, "step": 0.09},
	"chick": {"like": "chicken", "scale": 0.48, "comb": false, "neck": [0.09, 0.07], "head": 0.075, "tail": 0.04, "cell": Vector2i(32, 32), "foot": Vector2(16, 21)},
	"pigeon": {"cell": Vector2i(56, 56), "foot": Vector2(28, 36), "anims": {"idle": 2, "walk": 4, "eat": 2, "fly": 4, "down": 1},
		"body": [0.08, 0.075], "high": 0.15, "neck": [0.1, 0.045], "head": 0.041, "beak": 0.036, "wing": 0.33, "tail": 0.15, "tail_up": -0.1, "step": 0.05, "collar": true},
	"crow": {"cell": Vector2i(68, 64), "foot": Vector2(34, 42), "anims": {"idle": 2, "walk": 4, "eat": 2, "fly": 4, "down": 1},
		"body": [0.105, 0.085], "high": 0.18, "neck": [0.11, 0.052], "head": 0.052, "beak": 0.085, "wing": 0.45, "tail": 0.2, "tail_up": -0.15, "step": 0.07, "dark": true},
}

var _prims: Array = []
var _f := Vector3.FORWARD
var _s := Vector3.RIGHT


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var out: String = args[0]
	var only: Array = Array(args[1].split(",")) if args.size() > 1 else []
	var some: Array = Array(args[2].split(",")) if args.size() > 2 else []
	var shader := Shader.new()
	shader.code = FileAccess.get_file_as_string(get_script().resource_path.get_base_dir() + "/body.gdshader")
	var view := SubViewport.new()
	view.transparent_bg = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var rects: Array[ColorRect] = []
	for i in 128:
		var r := ColorRect.new()
		r.material = ShaderMaterial.new()
		r.material.shader = shader
		view.add_child(r)
		rects.append(r)
	for who: String in BEASTS.keys() + BIRDS.keys():
		if not only.is_empty() and not only.has(who):
			continue
		var bird := BIRDS.has(who)
		var k: Dictionary = (BIRDS if bird else BEASTS)[who]
		if k.has("like"):
			var base: Dictionary = (BIRDS if bird else BEASTS)[k["like"]].duplicate()
			base.merge(k, true)
			k = base
		var dirs: int = k.get("dirs", 8)
		var cell: Vector2i = k["cell"]
		for anim: String in k["anims"]:
			if not some.is_empty() and not some.has(anim):
				continue
			var n: int = k["anims"][anim]
			view.size = Vector2i(cell.x * n, cell.y * dirs) * SS
			for i in 128:
				var d := i / 8
				var j := i % 8
				var r := rects[i]
				r.visible = d < dirs and j < n
				if not r.visible:
					continue
				r.size = cell * SS
				r.position = Vector2(j * cell.x, d * cell.y) * SS
				var ang := (d + (0.5 if args.size() > 3 and args[3] == "half" else 0.0)) * TAU / dirs
				_f = Vector3(cos(ang), 0, sin(ang))
				_s = Vector3(-_f.z, 0, _f.x)
				_prims = []
				if bird:
					_bird(k, anim, float(j) / n)
				else:
					_beast(k, anim, float(j) / n)
				if anim == "down":
					_tip_over()
				_send(r.material, k, cell)
			for wait in 2:
				await process_frame
			await RenderingServer.frame_post_draw
			var img := view.get_texture().get_image()
			img.save_png("%s/%s-%s-%d-%d-%d-%d-%d-%d.png" % [out, who, anim, dirs, n, cell.x, cell.y, int(k["foot"].x), int(k["foot"].y)])
		print(who)
	quit()


func _send(mat: ShaderMaterial, k: Dictionary, cell: Vector2i) -> void:
	var a: Array[Vector4] = []
	var b: Array[Vector4] = []
	var m: Array[Vector4] = []
	var s: Array[Vector4] = []
	var sc: float = k.get("scale", 1.0)
	for p: Array in _prims:
		# 덧그림(안장)만 구울 때: 나머지는 가리기만 해요
		var mt: int = p[4] if not k.has("only") or p[4] == k["only"] else 11
		a.append(Vector4(p[0].x * sc, p[0].y * sc, p[0].z * sc, p[1] * sc))
		b.append(Vector4(p[2].x * sc, p[2].y * sc, p[2].z * sc, p[3] * sc))
		m.append(Vector4(mt, p[5] * sc, p[6], p[7]))
		s.append(Vector4(p[8].x, p[8].y, p[8].z, 0))
	assert(a.size() <= 52)
	var t: Array[Vector4] = []
	for i in 12:
		var e: Array = TINT.get(i, ["808080", 0])
		var c := Color(String(e[0]))
		if i == 3 and k.get("dark", false):
			c = Color("26262a")
		t.append(Vector4(c.r, c.g, c.b, 1.0 if i == 0 and k.get("wool", false) else e[1]))
	for pair: Array in [["count", a.size()], ["pa", a], ["pb", b], ["pm", m], ["ps", s], ["tint", t], ["cell", Vector2(cell)], ["foot", k["foot"]],
			["patchy", Vector4(k.get("patchy", 0.0), _f.x, _f.z, 5.3)], ["stripe", _four(k.get("stripe", [0, 0, 0, 0]))], ["dust", 0.02]]:
		mat.set_shader_parameter(pair[0], pair[1])


func _four(a: Array) -> Vector4:
	return Vector4(a[0], a[1], a[2], a[3])


func _bone(a: Vector3, ra: float, b: Vector3, rb: float, mat: int, k := 0.03, squash := 0.0, front := Vector3.ZERO) -> void:
	_prims.append([a, ra, b + Vector3(0.0005, 0, 0), rb, mat, k, float(_prims.size() % 5), squash, _s if front == Vector3.ZERO else front])


func _knee(hip: Vector3, foot: Vector3, l1: float, l2: float, fwd: Vector3) -> Vector3:
	var v := foot - hip
	var d := clampf(v.length(), 0.01, l1 + l2 - 0.0005)
	var dir := v.normalized()
	var x := (l1 * l1 - l2 * l2 + d * d) / (2.0 * d)
	var h := sqrt(maxf(0.0, l1 * l1 - x * x))
	return hip + dir * x + (fwd - dir * fwd.dot(dir)).normalized() * h


## 발의 자리: [앞뒤, 높이]. on = 땅에 닿아 있는 동안의 비율
func _step(p: float, reach: float, up: float, on: float) -> Array:
	p = fposmod(p, 1.0)
	if p < on:
		return [lerpf(reach, -reach, p / on), 0.0]
	var k := (p - on) / (1.0 - on)
	return [lerpf(-reach, reach, smoothstep(0.0, 1.0, k)), sin(k * PI) * up]


func _beast(k: Dictionary, anim: String, t: float) -> void:
	var ph := t * TAU
	var h: float = k["high"]
	var l: float = k["long"]
	var st: float = k["stride"]
	var neck: Array = k["neck"]
	var head: Array = k["head"]
	var leg: Array = k["leg"]
	var coat := 0
	var bob := 0.0
	var pitch := 0.0                       # + = 앞이 들림
	var up: float = neck[1]                 # 목을 세운 각도
	var nod := -0.62 if up > 0.3 else -0.35 # 머리가 향한 각도 (0 = 앞, - = 아래)
	var reach := 0.0
	var wag := 0.0
	var tail_at: float = k["tail"][1]
	# 다리마다 [앞뒤, 높이]. 왼앞, 오른앞, 왼뒤, 오른뒤
	var feet := [[0.02 * h, 0.0], [-0.03 * h, 0.0], [0.03 * h, 0.0], [-0.04 * h, 0.0]]
	match anim:
		"idle":
			up += 0.03 * sin(ph)
			nod += 0.05 * sin(ph + 1.0)
			wag = 0.35 * sin(ph)
		"walk":
			for i in 4:
				feet[i] = _step(t + [0.75, 0.25, 0.0, 0.5][i], st * 0.72, h * 0.13, 0.62)
			bob = 0.012 * h * cos(ph * 2.0)
			up += 0.05 * cos(ph * 2.0)
			wag = 0.15 * sin(ph)
		"stalk":
			# 배를 낮추고 소리 없이 다가가요
			for i in 4:
				feet[i] = _step(t + [0.75, 0.25, 0.0, 0.5][i], st * 0.6, h * 0.08, 0.7)
			bob = -0.24 * h
			up = 0.02
			nod = -0.12
			tail_at = 0.75
			wag = 0.1 * sin(ph)
		"run":
			for i in 4:
				feet[i] = _step(t + [0.42, 0.52, 0.0, 0.1][i], st * 1.25, h * 0.3, 0.4)
			bob = 0.05 * h * sin(ph) - 0.02 * h
			pitch = 0.1 * cos(ph + 0.4)
			up = lerpf(up, 0.45, 0.45) + 0.08 * cos(ph)
			nod = lerpf(nod, -0.25, 0.6)
			tail_at = lerpf(tail_at, 0.25, 0.75)
		"eat":
			# 고개를 숙여서 땅에 있는 것을 먹어요
			var low := asin(clampf((h * 0.9 - head[0] * 0.55) / (neck[0] + 0.02), 0.0, 0.98))
			up = -low + 0.03 * sin(ph)
			nod = -1.05 + 0.1 * sin(ph)
			if float(neck[0]) < h * 0.72:
				pitch = -0.16
			feet[0][0] += 0.08 * h
			feet[1][0] -= 0.05 * h
		"bite":
			var j := sin(t * PI)
			feet = [[0.1 * h + 0.12 * j, 0.1 * j], [0.02 * h + 0.12 * j, 0.06 * j], [-0.1, 0.0], [-0.16, 0.0]]
			up = 0.4
			nod = 0.15 - 0.4 * j
			reach = 0.1 * j
			pitch = 0.12 * j
			tail_at = -0.2
		"sit":
			pitch = 0.62
			bob = -h * 0.3
			up -= 0.1
			nod = -0.75
			tail_at = 1.1
		"lie":
			bob = -(h - k["belly"] * 0.82)
	var lie := anim == "lie"
	var sit := anim == "sit"
	var ax := (_f * cos(pitch) + UP * sin(pitch)).normalized()      # 등뼈가 향한 쪽
	var nrm := (UP * cos(pitch) - _f * sin(pitch)).normalized()
	var mid := UP * (h + bob) + _f * reach
	if sit:
		mid += _f * -0.02
	var sho := mid + ax * l
	var hip := mid - ax * l
	var thin: float = k["thin"]
	var chest: float = k["chest"]
	var belly: float = k["belly"]
	var rump: float = k["rump"]
	var wool: bool = k.get("wool", false)
	# 몸통
	var blend := chest * 0.6
	_bone(sho + nrm * chest * 0.12, chest, mid - nrm * belly * 0.02, belly, coat, blend, thin)
	_bone(mid - nrm * belly * 0.02, belly, hip + nrm * rump * 0.12, rump, coat, blend, thin)
	if k.get("pale", false):
		# 배와 가슴은 색이 옅어요
		_bone(sho - nrm * chest * 0.36 + ax * chest * 0.12, chest * 0.7, hip - nrm * rump * 0.18, rump * 0.72, 1, blend, thin * 0.94)
	if wool:
		for i in 9:
			var a := i * 2.4
			var c := mid + ax * lerpf(-l, l, fposmod(i * 0.382, 1.0)) + nrm * (0.09 + 0.05 * sin(a)) + _s * sin(a) * 0.1
			_bone(c, 0.165, c + ax * 0.03, 0.16, coat, 0.03)
	if k.get("crest", false):
		_bone(sho + nrm * chest * 1.02, 0.045, mid + nrm * belly * 0.86, 0.03, 1, 0.03, 0.4)
	if k.get("udder", false):
		_bone(hip + ax * 0.18 - nrm * belly * 0.86, 0.1, hip + ax * 0.08 - nrm * belly * 0.84, 0.09, 4, 0.04)
	# 목과 머리
	var root := sho + ax * chest * 0.42 + nrm * chest * (0.35 if up > 0.2 else 0.1)
	var nd := (_f * cos(up) + UP * sin(up)).normalized()
	var top: Vector3 = root + nd * float(neck[0])
	_bone(root, neck[2], top, neck[3], coat, blend * 0.7, 0.86)
	var hd := (_f * cos(nod) + UP * sin(nod)).normalized()
	var hu := (UP * cos(nod) - _f * sin(nod)).normalized()
	var hm: int = k.get("head_mat", 0)
	var back: Vector3 = top + hd * float(head[1]) * 0.35 + hu * float(head[1]) * 0.15
	var nose: Vector3 = back + hd * float(head[0])
	_bone(back, head[1], back.lerp(nose, 0.45), lerpf(head[1], head[2], 0.55), hm, 0.03, 0.88)
	_bone(back.lerp(nose, 0.45), lerpf(head[1], head[2], 0.6), nose, head[2], hm if not (k.get("pale", false) or k.get("muzzle", false)) else 1, 0.03, 0.9)
	if k.get("ruff", false):
		# 사자의 갈기: 얼굴을 두르고 가슴까지 내려와요
		for i in 8:
			var a := TAU * i / 8.0
			var c: Vector3 = back - hd * 0.09 + hu * cos(a) * 0.13 + _s * sin(a) * 0.14
			_bone(c, 0.088, c - hd * 0.1 + hu * cos(a) * 0.03 - UP * 0.02, 0.07, 1, 0.05)
		_bone(root + nd * 0.05, 0.215, root - nrm * 0.12, 0.17, 1, 0.08, 0.9)
		_bone(top, 0.19, root, 0.2, 1, 0.08, 0.9)
	if k.get("trunk", false):
		# 코끼리: 늘어뜨린 코, 부채 같은 귀, 상아
		var sway := sin(ph) * (0.1 if anim != "down" else 0.0)
		var lift := 1.0 if anim == "bite" else 0.0
		var p0: Vector3 = nose - hd * 0.05
		var p1: Vector3 = p0 + _f * (0.2 + 0.2 * lift) - UP * (0.38 - 0.25 * lift)
		var p2: Vector3 = p1 + _f * (0.02 + 0.3 * lift + sway * 0.5) - UP * (0.5 - 0.6 * lift) + _s * sway * 0.6
		var p3: Vector3 = p2 + _f * (0.16 + sway * 0.5) - UP * (0.3 - 0.7 * lift) + _s * sway
		_bone(p0, 0.2, p1, 0.15, 0, 0.06)
		_bone(p1, 0.15, p2, 0.105, 0, 0.05)
		_bone(p2, 0.105, p3, 0.075, 0, 0.05)
		for e: float in [-1.0, 1.0]:
			var e0: Vector3 = back - hd * 0.12 + hu * 0.12 + _s * e * 0.34
			var flap := 0.25 + 0.2 * sin(ph + 0.5)
			var way := (_s * e * (0.55 + flap) - _f * 0.55).normalized()
			_bone(e0 + UP * 0.05, 0.26, e0 + way * 0.34 - UP * 0.2, 0.36, 1, 0.05, 0.34, (way.cross(UP)).normalized())
			_bone(e0 + way * 0.3 - UP * 0.2, 0.3, e0 + way * 0.24 - UP * 0.52, 0.14, 1, 0.05, 0.34, (way.cross(UP)).normalized())
			var u0: Vector3 = nose + _s * e * 0.17 - hu * 0.06
			_bone(u0, 0.055, u0 + _f * 0.24 - UP * 0.16, 0.047, 3, 0.02)
			_bone(u0 + _f * 0.24 - UP * 0.16, 0.047, u0 + _f * 0.5 - UP * 0.1, 0.02, 3, 0.02)
	if wool:
		_bone(back + hu * 0.05 - hd * 0.03, 0.08, back + hu * 0.055 + hd * 0.01, 0.07, coat, 0.03)
	var nm := 4 if k.get("snout", false) else 2
	_bone(nose + hd * head[2] * 0.55 - _s * head[2] * 0.25, head[2] * 0.62, nose + hd * head[2] * 0.55 + _s * head[2] * 0.25, head[2] * 0.62, nm, 0.01, 0.5, hd)
	for e: float in [-1.0, 1.0]:
		var eye: Vector3 = back.lerp(nose, 0.3) + _s * e * float(head[1]) * 0.74 + hu * float(head[1]) * 0.28
		_bone(eye, maxf(0.012, head[1] * 0.17), eye + hd * 0.004, maxf(0.012, head[1] * 0.17), 5, 0.001)
		var er: Array = k["ear"]
		var at: Vector3 = back - hd * float(head[1]) * 0.35 + hu * float(head[1]) * 0.62 + _s * e * float(head[1]) * 0.55
		var out_way := (hu * cos(er[1]) + _s * e * sin(er[1]) - hd * 0.25).normalized()
		_bone(at, er[2], at + out_way * float(er[0]), float(er[2]) * 0.4, hm, 0.012, 0.45, hd)
		if k.get("horn", false):
			var b0 := back + hu * 0.1 + _s * e * 0.08
			_bone(b0, 0.026, b0 + _s * e * 0.12 + hu * 0.03, 0.022, 3, 0.02)
			_bone(b0 + _s * e * 0.12 + hu * 0.03, 0.022, b0 + _s * e * 0.15 + hu * 0.14, 0.009, 3, 0.02)
		if k.get("knob", false):
			var b5 := back + hu * 0.1 + _s * e * 0.055 - hd * 0.03
			_bone(b5, 0.03, b5 + hu * 0.13 - hd * 0.03, 0.026, 0, 0.02)
			_bone(b5 + hu * 0.13 - hd * 0.03, 0.036, b5 + hu * 0.15 - hd * 0.03, 0.034, 2, 0.01)
		if k.get("tusk", false):
			var b1: Vector3 = nose - hd * 0.05 + _s * e * 0.055
			_bone(b1, 0.017, b1 + hu * 0.08 + _s * e * 0.025, 0.008, 3, 0.01)
		if k.get("antler", false):
			var b2 := back + hu * 0.05 + _s * e * 0.035 - hd * 0.02
			var b3 := b2 + (hu * 0.8 - hd * 0.45 + _s * e * 0.5).normalized() * 0.2
			var b4 := b3 + (hu * 0.95 + hd * 0.2 + _s * e * 0.25).normalized() * 0.24
			_bone(b2, 0.02, b3, 0.017, 3, 0.02)
			_bone(b3, 0.017, b4, 0.009, 3, 0.02)
			_bone(b2.lerp(b3, 0.35), 0.014, b2.lerp(b3, 0.35) + (hu + hd * 0.7).normalized() * 0.13, 0.007, 3, 0.015)
			_bone(b3, 0.015, b3 + (hu * 0.7 - hd * 0.7 + _s * e * 0.1).normalized() * 0.15, 0.007, 3, 0.015)
	if k.get("mane", false):
		var bk := (nd.cross(_s)).normalized()
		if bk.dot(UP) < 0.0:
			bk = -bk
		_bone(root + bk * 0.13, 0.05, top + bk * 0.09, 0.045, 1, 0.03, 0.55)
		_bone(top + bk * 0.09, 0.045, back + hu * 0.1 + hd * 0.08, 0.028, 1, 0.03, 0.6)
	# 꼬리
	var tl: Array = k["tail"]
	var tm: int = k.get("tail_mat", 0)
	var t0 := hip - ax * rump * 0.86 + nrm * rump * 0.5
	var td := (-_f * cos(tail_at) - UP * sin(tail_at) + _s * wag * 0.6).normalized()
	var t1 := t0 + (td - _f * 0.35).normalized() * float(tl[0]) * 0.4
	var t2 := t1 + (td - UP * 0.15 * signf(tail_at)).normalized() * float(tl[0]) * 0.6
	_bone(t0, tl[2], t1, lerpf(tl[2], tl[3], 0.5), tm, 0.03)
	_bone(t1, lerpf(tl[2], tl[3], 0.5), t2, tl[3], tm, 0.03)
	if k.get("tuft", false):
		_bone(t2, 0.045, t2 + (t2 - t1).normalized() * 0.07, 0.03, 1 if k.get("ruff", false) else 2, 0.02)
	if anim != "sit" and k.get("udder", false):
		_bone(t2, 0.045, t2 - UP * 0.08, 0.02, 1, 0.02)
	# 안장
	if k.get("mane", false) and (k.has("only") or false):
		_bone(mid + nrm * 0.085 - ax * 0.2, belly, mid + nrm * 0.085 + ax * 0.15, belly, 7, 0.02, thin * 1.04)
		_bone(mid + nrm * (belly + 0.09) - ax * 0.24 - _s * 0.07, 0.05, mid + nrm * (belly + 0.09) - ax * 0.24 + _s * 0.07, 0.05, 7, 0.05)
		_bone(mid + nrm * (belly + 0.08) + ax * 0.2, 0.05, mid + nrm * (belly + 0.15) + ax * 0.23, 0.03, 7, 0.05)
		for e: float in [-1.0, 1.0]:
			_bone(mid + _s * e * 0.24 + nrm * 0.04 - ax * 0.02, 0.15, mid + _s * e * 0.25 - nrm * 0.14 + ax * 0.02, 0.11, 7, 0.03, 0.35)
			_bone(mid + _s * e * 0.29 - nrm * 0.12, 0.014, mid + _s * e * 0.29 - nrm * 0.42, 0.024, 7, 0.01)
	# 다리
	var lm: int = k.get("leg_mat", 0)
	for i in 4:
		var front := i < 2
		var side := -1.0 if i % 2 == 0 else 1.0
		var wide: float = (chest if front else rump) * thin * 0.56
		var j0 := (sho if front else hip) + _s * side * wide - nrm * (chest if front else rump) * 0.22
		if front:
			j0 += ax * chest * 0.1
		var foot: Vector3 = _f * ((sho if front else hip).dot(_f) + (chest * 0.1 if front else -rump * 0.12) + feet[i][0]) + _s * side * wide * 0.92 + UP * (feet[i][1] + float(leg[2]) * 1.2)
		var bend := _f if front else -_f
		var fold := feet[i][1] as float
		if lie:
			foot = j0 + _f * (0.24 if front else 0.34) * h + _s * side * wide * 0.35
			foot.y = float(leg[2])
			j0.y = maxf(j0.y, float(leg[0]) * 0.9)
			bend = (_f if front else _f * 0.2 + UP * 0.8).normalized()
		elif sit and not front:
			foot = _f * (hip.dot(_f) + 0.24 * h) + _s * side * wide * 1.25 + UP * float(leg[2])
			bend = (UP + _f * 0.3).normalized()
		var full := (h - (chest if front else rump) * 0.22) * 1.04
		if k.has("slack"):
			full = (h - (chest if front else rump) * 0.22 - float(leg[2]) * 1.2) * float(k["slack"])      # 무거운 짐승은 다리를 곧게 펴요
		var knee := _knee(j0, foot, full * 0.5, full * 0.5, bend)
		_bone(j0, leg[0] * (1.0 if front else 1.18), knee, leg[1], lm if lm == 0 else 0, 0.04)
		_bone(knee, leg[1], foot, leg[2], lm, 0.02)
		if k.get("paw", false):
			_bone(foot - UP * leg[2] * 0.3, leg[2] * 1.05, foot - UP * leg[2] * 0.35 + _f * leg[2] * 1.1, leg[2] * 0.9, 1 if k.get("pale", false) else lm, 0.01)
		else:
			var toe := (_f * cos(fold * 3.0) - UP * sin(fold * 3.0)).normalized()
			_bone(foot, leg[2] * 1.05, foot - UP * leg[2] * 0.75 + toe * leg[2] * 0.6, leg[2] * 1.2, 2, 0.008)


func _bird(k: Dictionary, anim: String, t: float) -> void:
	var ph := t * TAU
	var body: Array = k["body"]
	var h: float = k["high"]
	var neck: Array = k["neck"]
	var r: float = body[1]
	var fly := anim == "fly"
	var tilt := 0.28 if not fly else 0.02       # 몸의 앞이 들린 정도
	var up := 1.15 if not fly else 0.12
	var push := 0.0
	var feet := [0.02, -0.02]
	match anim:
		"idle":
			up += 0.12 * sin(ph)
		"walk":
			feet = [cos(ph) * k["step"], -cos(ph) * k["step"]]
			push = 0.025 * sin(ph * 2.0)
		"eat":
			tilt = -0.3 - 0.12 * t
			up = -0.95 - 0.35 * t
		"lie":
			h = r * 0.92
			up = 0.9
	var ax := (_f * cos(tilt) + UP * sin(tilt)).normalized()
	var nrm := (UP * cos(tilt) - _f * sin(tilt)).normalized()
	var mid := UP * h
	if fly:
		mid += UP * 0.02 * cos(ph)
	_bone(mid + ax * float(body[0]) * 0.8, r * 0.92, mid - ax * float(body[0]), r * 0.72, 0, r * 0.5)
	_bone(mid - ax * float(body[0]), r * 0.7, mid - ax * float(body[0]) * 2.1, r * 0.34, 0, r * 0.4)
	# 꼬리깃
	var tu: float = k["tail_up"]
	var tw := (-ax * cos(tu) + nrm * sin(tu)).normalized()
	var tb := mid - ax * float(body[0]) * 1.7 + nrm * r * 0.2
	_bone(tb, r * 0.42, tb + tw * float(k["tail"]), r * (0.5 if fly else 0.36), 1, 0.01, 0.28, (tw.cross(_s)).normalized())
	# 목과 머리
	var nd := (_f * cos(up) + UP * sin(up)).normalized()
	var n0 := mid + ax * float(body[0]) * 0.95 + nrm * r * 0.3
	var n1: Vector3 = n0 + nd * float(neck[0]) + _f * push
	_bone(n0, neck[1] * 1.35, n1, neck[1], 1 if k.get("collar", false) else 0, 0.03)
	var hc := n1 + nd * float(k["head"]) * 0.4
	var hr: float = k["head"]
	_bone(hc, hr, hc + _f * 0.01, hr * 0.95, 0, 0.02)
	var look := (_f + UP * (0.0 if anim != "eat" else -1.3)).normalized()
	_bone(hc + look * hr * 0.7, hr * 0.42, hc + look * (hr * 0.8 + float(k["beak"])) - UP * 0.006, hr * 0.13, 3, 0.005)
	for e: float in [-1.0, 1.0]:
		var eye := hc + _s * e * hr * 0.8 + _f * hr * 0.35 + UP * hr * 0.25
		_bone(eye, 0.011, eye + _f * 0.002, 0.011, 5, 0.001)
	if k.get("comb", false):
		_bone(hc + UP * hr * 1.0 + _f * hr * 0.4, 0.02, hc + UP * hr * 1.05 - _f * hr * 0.6, 0.022, 6, 0.01, 0.5)
		_bone(hc + _f * hr * 0.75 - UP * hr * 0.7, 0.018, hc + _f * hr * 0.7 - UP * hr * 1.4, 0.015, 6, 0.01)
	# 날개
	var w: float = k["wing"]
	for e: float in [-1.0, 1.0]:
		var sh := mid + ax * float(body[0]) * 0.6 + nrm * r * 0.4 + _s * e * r * 0.6
		if fly:
			var a := 0.85 * cos(ph) + 0.15
			var o1 := (_s * e * cos(a) + UP * sin(a)).normalized()
			var a2 := a - 0.5 * sin(ph) - 0.2
			var o2 := (_s * e * cos(a2) + UP * sin(a2) - _f * 0.35).normalized()
			var el := sh + o1 * w * 0.42 + _f * 0.02
			var flat_n := (o1.cross(_f)).normalized()
			_bone(sh - _f * r * 0.3, r * 0.75, el - _f * r * 0.2, r * 0.72, 0, 0.02, 0.2, flat_n)
			_bone(el - _f * r * 0.2, r * 0.72, el + o2 * w * 0.58, r * 0.22, 1, 0.02, 0.2, (o2.cross(_f)).normalized())
		else:
			_bone(sh - nrm * r * 0.35 + _s * e * r * 0.2, r * 0.55, mid - ax * float(body[0]) * 1.5 + _s * e * r * 0.45 + nrm * r * 0.05, r * 0.26, 0 if not k.get("collar", false) else 0, 0.01, 0.5)
			_bone(mid - ax * float(body[0]) * 0.9 + _s * e * r * 0.62, r * 0.3, mid - ax * float(body[0]) * 2.0 + _s * e * r * 0.3, r * 0.16, 1, 0.01, 0.5)
	# 다리
	if anim == "lie":
		return
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		var j0 := mid - nrm * r * 0.6 + _s * side * r * 0.42
		if fly:
			_bone(j0, 0.012, j0 - ax * r * 1.1, 0.008, 3, 0.005)
			continue
		var ft: Vector3 = _s * side * r * 0.42 + _f * float(feet[i]) + UP * 0.012
		if anim == "walk" and sin(ph + PI * i) > 0.3:
			ft.y += 0.03
		_bone(j0, 0.016, ft, 0.011, 3, 0.005)
		_bone(ft - _f * 0.015, 0.01, ft + _f * 0.04, 0.009, 3, 0.005)


## 옆으로 쓰러진 모습: 앞뒤 축을 따라 굴려요
func _tip_over() -> void:
	var low := 0.0
	for p: Array in _prims:
		for i: int in [0, 2]:
			var v: Vector3 = p[i]
			var fw := v.dot(_f)
			var sd := v.dot(_s)
			p[i] = _f * fw + _s * v.y + UP * -sd
			low = minf(low, p[i].y - float(p[i + 1]) * 0.8)
		var q: Vector3 = p[8]
		p[8] = _f * q.dot(_f) + _s * q.y + UP * -q.dot(_s)
	var tall := 0.0
	for p: Array in _prims:
		tall = maxf(tall, maxf(p[0].dot(_s), p[2].dot(_s)))
	for p: Array in _prims:
		for i: int in [0, 2]:
			p[i] = p[i] - UP * low - _s * tall * 0.5
