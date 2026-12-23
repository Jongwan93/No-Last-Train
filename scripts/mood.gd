class_name Mood
extends CanvasLayer
## 화면 분위기: 색과 대비를 다듬고, 가장자리를 살짝 어둡게 하고, 안개를 얹어요.
## 게임 화면 위, HUD 아래에 깔려요. 수치를 바꾸려면 아래 셰이더의 기본값을 고치면 돼요.

const CODE := "
shader_type canvas_item;
uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear;
uniform vec2 origin = vec2(0.0);      // 화면 왼쪽 위가 가리키는 월드 위치 (안개가 땅에 붙어 있게)
uniform vec2 span = vec2(1280.0, 720.0);
uniform float fog = 0.0;
uniform float dark = 0.0;
uniform float bright = 1.3;           // 한낮을 얼마나 환하게 할지
uniform float fade = 0.06;            // 색을 얼마나 뺄지
uniform float vignette = 0.26;
uniform float grain = 0.01;
float hash(vec2 p) { p = fract(p * vec2(0.1031, 0.1030)); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.x); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}
void fragment() {
	vec3 c = texture(screen, SCREEN_UV).rgb;
	c = 1.0 - pow(1.0 - min(c, 1.0), vec3(mix(bright, 1.0, dark)));   // 밝은 곳은 덜, 어두운 곳은 더 밝혀요
	float g = dot(c, vec3(0.299, 0.587, 0.114));
	c = mix(c, vec3(g), fade);
	c = mix(c, c * c * (3.0 - 2.0 * c), 0.22);                 // 대비를 조금 올려요
	c *= mix(vec3(1.02, 1.01, 0.98), vec3(0.88, 0.96, 1.08), dark);
	if (fog > 0.01) {
		vec2 w = (origin + UV * span) * vec2(1.0, 2.0);
		float n = noise(w / 420.0 + vec2(TIME * 0.035, 0.0)) * 0.6 + noise(w / 150.0 - vec2(TIME * 0.05, TIME * 0.02)) * 0.4;
		float away = smoothstep(0.08, 0.62, length((UV - 0.5) * vec2(1.0, 0.75)));   // 내 주변은 덜 가려요
		float a = clamp(fog * (0.25 + 0.75 * n) * mix(0.35, 1.15, away), 0.0, 0.92);
		c = mix(c, mix(vec3(0.60, 0.62, 0.61), vec3(0.07, 0.09, 0.12), dark), a);
	}
	float v = length((UV - 0.5) * vec2(1.15, 1.0));
	c *= 1.0 - vignette * smoothstep(0.28, 0.85, v);
	c += (hash(FRAGCOORD.xy + fract(TIME) * 911.0) - 0.5) * grain;
	COLOR = vec4(c, 1.0);
}
"

var _mat: ShaderMaterial


func _ready() -> void:
	layer = 1
	var sh := Shader.new()
	sh.code = CODE
	_mat = ShaderMaterial.new()
	_mat.shader = sh
	var rect := ColorRect.new()
	rect.material = _mat
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(rect)


func refresh(cam: Camera2D, fog: float, dark: float) -> void:
	var span := get_viewport().get_visible_rect().size / cam.zoom
	var at := cam.get_screen_center_position() - span * 0.5
	# 좌표가 아주 커지면 무늬가 깨져서 적당히 접어요.
	_mat.set_shader_parameter("origin", Vector2(fposmod(at.x, 42000.0), fposmod(at.y, 42000.0)))
	_mat.set_shader_parameter("span", span)
	_mat.set_shader_parameter("fog", fog)
	_mat.set_shader_parameter("dark", dark)


## 손전등 불빛 모양: 오른쪽을 향한 부채꼴
static func cone_texture() -> ImageTexture:
	var n := 192
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	var mid := Vector2(n, n) * 0.5
	for y in n:
		for x in n:
			var d := Vector2(x + 0.5, y + 0.5) - mid
			var far := d.length() / (n * 0.5)
			var side := absf(d.angle())
			var a := (1.0 - smoothstep(0.28, 0.62, side)) * (1.0 - smoothstep(0.35, 1.0, far)) * smoothstep(0.0, 0.08, far)
			img.set_pixel(x, y, Color(1, 1, 1, a))
	return ImageTexture.create_from_image(img)
