class_name Glare
extends Node2D
## 빛이 눈에 보이는 것들: 총구와 폭발이 둘레를 순간 비추는 빛, 등불 둘레의 빛무리, 손전등과 전조등이 공기에 그리는 빛줄기.
## 게임 화면 위에 더하기로 얹어요. 화면 전체로 번지는 빛은 mood.gd가 맡아요.

const POOL := 6                   # 한꺼번에 비출 수 있는 순간 빛

const HALO := "shader_type canvas_item;
render_mode unshaded, blend_add;
void fragment() {
	float d = length(UV - 0.5) * 2.0;
	float a = pow(max(0.0, 1.0 - d), 2.6) * 0.75 + pow(max(0.0, 1.0 - d * 3.4), 2.0) * 0.6;
	COLOR = vec4(COLOR.rgb * a * COLOR.a, 1.0);
}"

const BEAM := "shader_type canvas_item;
render_mode unshaded, blend_add;
uniform float haze = 0.0;            // 안개와 비가 짙을수록 빛줄기가 또렷해요
uniform vec2 at = vec2(0.0);
float hash(vec2 p) { p = fract(p * vec2(0.1031, 0.1030)); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.x); }
float noise(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y); }
void fragment() {
	vec2 p = UV - 0.5; float far = length(p) * 2.0; float side = abs(atan(p.y, p.x));
	float a = (1.0 - smoothstep(0.06, 0.46, side)) * pow(max(0.0, 1.0 - far), 1.5) * smoothstep(0.0, 0.05, far);
	float n = noise(UV * 26.0 + at - vec2(TIME * 0.35, TIME * 0.1)) * 0.6 + noise(UV * 61.0 + at * 2.0 + vec2(TIME * 0.2, -TIME * 0.3)) * 0.4;
	COLOR = vec4(COLOR.rgb * a * mix(0.75, 0.35 + 1.1 * n, 0.75) * (0.055 + 0.26 * haze) * COLOR.a, 1.0);
}"

var world: WorldMap
var _flash: Array[Dictionary] = []
var _pool: Array[PointLight2D] = []
var _halo: Node2D
var _beam: Node2D
var _white: ImageTexture
var _spots: Array[Array] = []     # 이번 프레임의 빛무리: [화면 좌표, 반지름, 색]


## 가운데가 밝고, 실제 등불처럼 처음에 빨리 어두워졌다가 멀리까지 길게 남는 빛
static func pool_texture() -> GradientTexture2D:
	var grad := Gradient.new()
	var at := PackedFloat32Array()
	var col := PackedColorArray()
	for i in 9:
		var t := i / 8.0
		var a := pow(1.0 - t * t, 2.0) / (1.0 + 3.2 * t * t)
		at.append(t)
		col.append(Color(1, 1, 1, a))
	grad.offsets = at
	grad.colors = col
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.width = 256
	tex.height = 256
	return tex


func _ready() -> void:
	z_index = 5
	add_to_group("fx_view")
	var img := Image.create(4, 4, false, Image.FORMAT_RGBA8)
	img.fill(Color.WHITE)
	_white = ImageTexture.create_from_image(img)
	_halo = _layer(HALO)
	_beam = _layer(BEAM)
	_halo.draw.connect(func() -> void:
		for s in _spots:
			_halo.draw_texture_rect(_white, Rect2(s[0] - Vector2(s[1], s[1]), Vector2(s[1], s[1]) * 2.0), false, s[2]))
	_beam.draw.connect(func() -> void: _beam.draw_texture_rect(_white, Rect2(-96, -96, 192, 192), false))
	for i in POOL:
		var l := PointLight2D.new()
		l.texture = pool_texture()
		l.enabled = false
		_pool.append(l)
		add_child(l)


func _layer(code: String) -> Node2D:
	var n := Node2D.new()
	var sh := Shader.new()
	sh.code = code                     # 글을 먼저 넣어야 해요. 빈 셰이더로 붙이면 나중에 넣은 글이 안 먹어요
	var mat := ShaderMaterial.new()
	mat.shader = sh
	n.material = mat
	add_child(n)
	return n


## 순간 번쩍이는 빛. at = 화면 좌표(world.iso), r = 닿는 거리(픽셀)
func flash(at: Vector2, col: Color, r: float, power: float, secs: float, core := 0.0) -> void:
	_flash.append({"at": at, "col": col, "r": r, "power": power, "secs": secs, "t": 0.0, "core": core})
	if _flash.size() > POOL * 2:
		_flash.pop_front()


## 총알이 나갈 때: 총구에서 번쩍 (fx_view 무리로 불려요)
func tracer(from: Vector2, to: Vector2, lift: float) -> void:
	var a := world.iso(from) - Vector2(0, lift * WorldMap.LOW_H + 30.0)
	var way := (world.iso(to) - Vector2(0, 26.0) - a).normalized()
	flash(a + way * 25.0, Color(1.0, 0.78, 0.45), 190.0, 1.25, 0.07, 17.0)


func explode(at: Vector2, r: float) -> void:
	flash(world.iso(at) - Vector2(0, 20), Color(1.0, 0.72, 0.38), r * 6.0, 1.7, 0.7, r * 2.2)
	flash(world.iso(at) - Vector2(0, 20), Color(1.0, 0.42, 0.16), r * 4.0, 1.0, 1.5)


## 매 프레임. lamps = 켜진 등불 [화면 좌표, 닿는 거리, 세기, 색, 등이 달린 자리], torch = 손전등
func update(delta: float, lamps: Array[Array], torch: PointLight2D, haze: float) -> void:
	_spots.clear()
	for f in _flash:
		f["t"] += delta
	_flash = _flash.filter(func(f: Dictionary) -> bool: return f["t"] < f["secs"])
	for i in POOL:
		var l := _pool[i]
		l.enabled = i < _flash.size()
		if not l.enabled:
			continue
		var f := _flash[_flash.size() - 1 - i]
		var k: float = 1.0 - f["t"] / f["secs"]
		l.position = f["at"]
		l.color = f["col"]
		l.energy = f["power"] * k * k * lerpf(0.4, 1.0, world.darkness)
		l.texture_scale = f["r"] / 128.0
		if f["core"] > 0.0:
			_spots.append([f["at"], f["core"] * (1.6 - 0.6 * k), Color(f["col"], minf(1.0, k * 1.3))])
	for e in lamps:
		if e.size() > 4 and e[4] != Vector2.INF:
			_spots.append([e[4], 46.0 + 26.0 * haze, Color(e[3], clampf(e[2] * (0.34 + 0.4 * haze), 0.0, 0.9))])
	_halo.queue_redraw()
	_beam.visible = torch.energy > 0.05 and torch.enabled
	if _beam.visible:
		_beam.position = torch.position
		_beam.rotation = torch.rotation
		_beam.scale = Vector2.ONE * torch.texture_scale
		_beam.modulate = Color(torch.color, clampf(torch.energy, 0.0, 1.5))
		_beam.material.set_shader_parameter("haze", haze)
		_beam.material.set_shader_parameter("at", (torch.position * 0.01).posmod(97.0))
