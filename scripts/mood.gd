class_name Mood
extends CanvasLayer
## 화면 분위기: 색과 대비를 다듬고, 가장자리를 살짝 어둡게 하고, 안개를 얹어요.
## 게임 화면 위, HUD 아래에 깔려요. 수치를 바꾸려면 아래 셰이더의 기본값을 고치면 돼요.

const CODE := "
shader_type canvas_item;
uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform vec2 origin = vec2(0.0);      // 화면 왼쪽 위가 가리키는 월드 위치 (안개가 땅에 붙어 있게)
uniform vec2 span = vec2(1280.0, 720.0);
uniform float fog = 0.0;
uniform float dark = 0.0;
uniform float bright = 1.30;          // 한낮을 얼마나 환하게 할지
uniform float fade = 0.08;            // 색을 얼마나 뺄지
uniform float vignette = 0.29;
uniform float grain = 0.024;
uniform float ash = 0.0;               // 불탄 마을의 매캐한 공기와 날리는 재
uniform float lids = 0.0;             // 눈꺼풀이 감긴 정도 (1이면 감음)
uniform float rain = 0.0;             // 비나 눈이 내리는 정도
uniform float snow = 0.0;             // 1이면 비 대신 눈
uniform float slant = 0.1;            // 바람에 비스듬한 정도
uniform vec2 room_at = vec2(0.0);     // 내가 들어가 있는 건물의 뒤쪽 모서리 (화면 왼쪽 위에서 잰 자리)
uniform vec2 room = vec2(0.0);        // 그 건물의 칸 수. 0이면 밖이에요
uniform vec2 tile = vec2(64.0, 32.0);
uniform float gold = 0.0;             // 아침저녁의 금빛
uniform float sunny = 0.0;            // 해가 비치는 정도 (구름 그늘이 흘러가요)
uniform float mist = 0.0;             // 땅에 깔린 옅은 안개. 등불 가까이에서는 빛을 머금어요
float hash(vec2 p) { p = fract(p * vec2(0.1031, 0.1030)); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.x); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}
// 이 자리가 내가 들어가 있는 건물 안인지 (안에는 비가 안 내려요)
float inside(vec2 p) {
	p = (p - room_at) / tile;
	vec2 c = vec2(p.y + p.x, p.y - p.x);
	vec2 e = min(c, room - c);
	return smoothstep(-0.2, 0.2, min(e.x, e.y));
}
float streaks(vec2 p, float wide, float tall, float speed, float seed) {
	p.x += p.y * slant;
	float col = floor(p.x / wide);
	float r = hash(vec2(col, seed));
	float y = p.y / tall - TIME * speed * (0.85 + 0.3 * r) + r * 19.0;
	float drop = hash(vec2(col + seed * 7.0, mod(floor(y), 211.0)));
	float f = fract(y);
	float x = abs(fract(p.x / wide) - 0.2 - 0.6 * drop) * wide;
	return step(1.0 - rain * 0.62, drop) * smoothstep(1.0, 0.3, x) * smoothstep(0.35, 0.75, f) * smoothstep(1.0, 0.95, f);
}
float flakes(vec2 p, float cell, float speed, float seed) {
	p.y -= TIME * speed;
	p.x += sin(TIME * 0.6 + seed + p.y / 160.0) * 14.0 + TIME * slant * 90.0;
	vec2 i = floor(p / cell);
	float r = hash(mod(i, 397.0) + seed);
	vec2 at = vec2(0.25) + 0.5 * vec2(hash(mod(i, 397.0) + seed + 3.7), r);
	return step(1.0 - rain * 0.8, r) * smoothstep(1.0, 0.35, length((fract(p / cell) - at) * cell) / (cell * 0.07));
}
// 화면을 줄여 둔 그림에서 번진 색을 가져와요. 네 군데를 섞어서 네모난 자국을 없애요
vec3 soft(vec2 uv, float l, vec2 px) {
	vec2 d = px * exp2(l) * 0.5;
	return (textureLod(screen, uv + d, l).rgb + textureLod(screen, uv - d, l).rgb
		+ textureLod(screen, uv + vec2(d.x, -d.y), l).rgb + textureLod(screen, uv + vec2(-d.x, d.y), l).rgb) * 0.25;
}
void fragment() {
	vec3 c = textureLod(screen, SCREEN_UV, 0.0).rgb;
	vec3 near = soft(SCREEN_UV, 1.0, SCREEN_PIXEL_SIZE);
	vec3 b3 = soft(SCREEN_UV, 3.0, SCREEN_PIXEL_SIZE);
	vec3 b4 = soft(SCREEN_UV, 4.0, SCREEN_PIXEL_SIZE);
	vec3 b5 = soft(SCREEN_UV, 5.0, SCREEN_PIXEL_SIZE);
	vec3 b6 = soft(SCREEN_UV, 6.0, SCREEN_PIXEL_SIZE);
	c += (c - near) * 0.42;                                       // 가장자리를 또렷하게
	c += (c - mix(b3, b4, 0.5)) * 0.20 * smoothstep(0.02, 0.2, dot(c, vec3(0.333)));      // 질감의 굴곡이 도드라지게 (넓은 대비)
	// 빛이 공기에 번져요. 낮에는 아주 밝은 것만, 밤에는 등불마다 넓게
	vec3 day_glow = max(near - 0.82, 0.0) * 0.2 + max(b3 - 0.72, 0.0) * 0.4 + max(b4 - 0.62, 0.0) * 0.45 + max(b6 - 0.45, 0.0) * 0.3;
	vec3 night_glow = b3 * smoothstep(0.10, 0.55, max(b3.r, b3.g)) * 0.16 + b4 * smoothstep(0.08, 0.5, max(b4.r, b4.g)) * 0.16
		+ b5 * smoothstep(0.06, 0.4, max(b5.r, b5.g)) * 0.17 + b6 * smoothstep(0.05, 0.4, max(b6.r, b6.g)) * 0.15;
	c = max(c, 0.0) + mix(day_glow, night_glow, dark);
	vec2 here = UV * span;
	float open_sky = room.x > 0.0 ? 1.0 - inside(here) : 1.0;
	if (sunny > 0.02) {
		vec2 w = (origin + here) * vec2(1.0, 2.0);
		float n = noise(w / 980.0 + vec2(TIME * 0.018, TIME * 0.006)) * 0.62 + noise(w / 410.0 + vec2(TIME * 0.026, 0.0)) * 0.38;
		c *= 1.0 - 0.24 * sunny * open_sky * smoothstep(0.5, 0.72, n);
	}
	if (mist > 0.01) {
		vec2 w = (origin + here) * vec2(1.0, 2.0);
		float n = noise(w / 330.0 + vec2(TIME * 0.045, TIME * 0.01)) * 0.6 + noise(w / 120.0 - vec2(TIME * 0.03, 0.0)) * 0.4;
		float a = mist * open_sky * smoothstep(0.32, 0.85, n) * mix(0.55, 1.0, smoothstep(0.1, 0.5, length(UV - 0.5)));
		vec3 air = mix(mix(vec3(0.72, 0.75, 0.78), vec3(0.98, 0.86, 0.70), gold), vec3(0.075, 0.095, 0.15), dark) + (b5 * 0.7 + b6 * 0.8) * dark;
		c = mix(c, air, a);
	}
	c = 1.0 - pow(1.0 - min(c, 1.0), vec3(mix(bright, 1.0, dark)));   // 밝은 곳은 덜, 어두운 곳은 더 밝혀요
	float g = dot(c, vec3(0.299, 0.587, 0.114));
	c = mix(c, vec3(g), fade - 0.1 * (1.0 - dark));
	float day = 1.0 - dark;
	// 낮: 그늘은 청록, 볕은 먼지 낀 누런빛. 밤: 어둠은 차갑고 불빛만 따뜻해요
	c *= mix(mix(vec3(0.82, 0.99, 1.07), vec3(1.0), dark), vec3(1.07, 1.02, 0.90), smoothstep(0.06, 0.58, g));
	c *= mix(vec3(1.0), vec3(1.15, 0.98, 0.80), gold * day * smoothstep(0.05, 0.45, g));
	if (day > 0.02) {
		// 멀리(화면 위쪽)일수록 햇빛 머금은 먼지가 끼어요
		float air_k = open_sky * day * (0.35 + 0.65 * max(sunny, gold));
		vec3 dusty = mix(vec3(0.70, 0.66, 0.54), vec3(0.95, 0.62, 0.33), gold);
		float far_k = pow(1.0 - UV.y, 1.6);
		c = mix(c, dusty, air_k * far_k * (0.13 + 0.15 * gold));
		// 비껴 드는 햇살 줄기: 왼쪽 위에서 오른쪽 아래로
		vec2 w = (origin + here);
		float beam = noise(vec2((w.x - w.y * 0.9) / 210.0, TIME * 0.02)) * 0.6 + noise(vec2((w.x - w.y * 0.9) / 74.0, 9.0 + TIME * 0.03)) * 0.4;
		beam = smoothstep(0.50, 0.86, beam) * (1.0 - 0.75 * UV.y) * (1.0 - 0.45 * UV.x);
		c += mix(vec3(0.95, 0.84, 0.58), vec3(1.0, 0.62, 0.28), gold) * beam * air_k * (0.055 + 0.16 * gold);
		// 볕 속에 떠다니는 먼지
		vec2 q = w + vec2(TIME * 9.0, sin(TIME * 0.3) * 8.0 - TIME * 3.0); vec2 at = floor(q / 58.0); float r = hash(mod(at, 397.0));
		vec2 spot = (fract(q / 58.0) - vec2(0.2 + 0.6 * fract(r * 13.0), 0.2 + 0.6 * fract(r * 29.0))) * 58.0;
		c += vec3(1.0, 0.88, 0.62) * step(0.62, r) * smoothstep(1.3, 0.2, length(spot)) * (0.5 + 0.5 * sin(TIME * (0.6 + r) + r * 40.0)) * air_k * 0.30;
	}
	c += vec3(0.34, 0.16, 0.04) * gold * day * open_sky * 0.42 * pow(1.0 - UV.x, 2.0) * (1.0 - 0.5 * UV.y);       // 낮은 해가 왼쪽에서 비껴 들어요
	// 필름의 눌린 대비: 어두운 데는 가라앉고, 밝은 데는 하얗게 타지 않아요
	c = max(c, 0.0);
	c = mix(c, c * c * (3.0 - 2.0 * min(c, 1.0)), 0.34);
	c = mix(c, 1.0 - exp(-1.9 * c), smoothstep(0.55, 1.15, max(c.r, max(c.g, c.b))));
	c += vec3(0.008, 0.013, 0.014) * day;                      // 가장 어두운 데도 먹먹하게
	c *= mix(vec3(1.0), mix(vec3(0.80, 0.97, 1.07), vec3(1.05, 1.0, 0.92), smoothstep(0.12, 0.5, g)), dark);
	if (fog > 0.01) {
		vec2 w = (origin + UV * span) * vec2(1.0, 2.0);
		float n = noise(w / 420.0 + vec2(TIME * 0.035, 0.0)) * 0.6 + noise(w / 150.0 - vec2(TIME * 0.05, TIME * 0.02)) * 0.4;
		float away = smoothstep(0.08, 0.62, length((UV - 0.5) * vec2(1.0, 0.75)));   // 내 주변은 덜 가려요
		float a = clamp(fog * (0.25 + 0.75 * n) * mix(0.35, 1.15, away), 0.0, 0.92);
		c = mix(c, mix(vec3(0.60, 0.62, 0.61), vec3(0.07, 0.09, 0.12), dark), a);
	}
	if (rain > 0.01) {
		vec2 p = UV * span;
		float wet = room.x > 0.0 ? 1.0 - max(inside(p), inside(p + vec2(0.0, 44.0))) : 1.0;
		vec2 w = origin + p;
		float lum = dot(c, vec3(0.333));
		if (snow > 0.5) {
			float s = flakes(w, 46.0, 70.0, 1.0) + flakes(w, 30.0, 48.0, 5.0) * 0.8 + flakes(w, 21.0, 34.0, 9.0) * 0.6;
			c = mix(c, vec3(0.95, 0.97, 1.0), clamp(s, 0.0, 1.0) * wet * (0.18 + 0.72 * smoothstep(0.02, 0.4, lum)));
		} else {
			float s = streaks(w, 9.0, 150.0, 6.4, 1.0) + streaks(w, 6.0, 105.0, 6.0, 5.0) * 0.7 + streaks(w, 4.0, 74.0, 5.4, 9.0) * 0.45;
			c += vec3(0.78, 0.86, 1.0) * s * wet * (0.035 + 0.24 * smoothstep(0.0, 0.5, lum));
		}
		c = mix(c, mix(vec3(0.52, 0.56, 0.6), vec3(0.05, 0.07, 0.1), dark), rain * 0.2 * wet);   // 멀리가 뿌예져요
	}
	if (ash > 0.01) {
		vec2 p = UV * span;
		vec2 w = (origin + p) * vec2(1.0, 2.0);
		float open_air = room.x > 0.0 ? 1.0 - 0.8 * inside(p) : 1.0;
		float n = noise(w / 520.0 + vec2(TIME * 0.05, 0.0)) * 0.6 + noise(w / 170.0 + vec2(TIME * 0.09, TIME * 0.02)) * 0.4;
		float g2 = dot(c, vec3(0.299, 0.587, 0.114));
		c = mix(c, vec3(g2) * vec3(1.08, 0.97, 0.86), 0.42 * ash);
		c = mix(c, mix(vec3(0.47, 0.40, 0.34), vec3(0.10, 0.07, 0.055), dark), ash * open_air * (0.1 + 0.34 * n * n + 0.2 * smoothstep(0.25, 0.7, length(UV - 0.5))));
		vec2 q = origin + p; q.x -= TIME * 34.0;
		float s = 0.0;
		for (int i = 0; i < 3; i++) {
			float cell = 34.0 + 19.0 * float(i); vec2 k = q; k.y -= TIME * (16.0 + 9.0 * float(i)); k.x += sin(TIME * 0.7 + float(i) * 2.0 + k.y / 90.0) * 16.0;
			vec2 at = floor(k / cell); float r = hash(mod(at, 397.0) + float(i) * 7.0);
			s += step(0.72, r) * smoothstep(1.0, 0.4, length((fract(k / cell) - vec2(0.3 + 0.4 * fract(r * 9.0), 0.3 + 0.4 * fract(r * 17.0))) * cell) / (1.0 + 0.9 * fract(r * 31.0)));
		}
		c = mix(c, mix(vec3(0.68, 0.66, 0.63), vec3(0.24, 0.22, 0.21), dark), clamp(s, 0.0, 1.0) * 0.75 * ash * open_air);
	}
	float v = length((UV - 0.5) * vec2(1.15, 1.0));
	c *= 1.0 - vignette * smoothstep(0.28, 0.85, v);
	c += (hash(FRAGCOORD.xy + fract(TIME) * 911.0) - 0.5) * grain;
	if (lids > 0.001) {
		// 위아래에서 내려와 덮이고, 감은 뒤에도 빛이 아주 조금 비쳐요.
		vec2 e = (UV - 0.5) * 2.0;
		float gap = (1.0 - lids) * 1.5 * (1.0 - 0.35 * e.x * e.x);
		c *= mix(1.0, 0.035, smoothstep(gap - 0.25 * lids, gap + 0.12, abs(e.y) + 0.02) );
		c = mix(c, vec3(dot(c, vec3(0.333))) * vec3(0.8, 0.85, 1.0), lids * 0.6);
	}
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


## 하늘의 빛: 해의 자리, 구름 그늘, 땅에 깔린 안개
func sky(sun: Sunshine, world: WorldMap, _torch: PointLight2D) -> void:
	var out := not world.deep and not world.aboard
	_mat.set_shader_parameter("gold", sun.gold() if out else 0.0)
	_mat.set_shader_parameter("sunny", sun.force)
	var dawn := 1.0 - smoothstep(0.02, 0.16, sun.turn())
	_mat.set_shader_parameter("mist", (maxf(0.34 * dawn, 0.36 * world.darkness) + 0.12 * world.rain) if out else 0.14 * world.darkness)


## 불탄 마을의 공기 (0 ~ 1)
func smother(k: float) -> void:
	_mat.set_shader_parameter("ash", k)


## 눈꺼풀 (0 = 뜸, 1 = 감음)
func eyes(shut: float) -> void:
	_mat.set_shader_parameter("lids", shut)


## 비와 눈. room = 내가 들어가 있는 건물의 자리 (밖이면 빈 네모)
func fall(cam: Camera2D, world: WorldMap, room: Rect2i) -> void:
	_mat.set_shader_parameter("rain", world.rain)
	_mat.set_shader_parameter("snow", 1.0 if world.snowing() else 0.0)
	_mat.set_shader_parameter("slant", 0.04 + 0.3 * world.wind)
	_mat.set_shader_parameter("room", Vector2(room.size))
	var at := cam.get_screen_center_position() - get_viewport().get_visible_rect().size / cam.zoom * 0.5
	_mat.set_shader_parameter("room_at", world.iso(Vector2(room.position) * WorldMap.TILE) - at)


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
