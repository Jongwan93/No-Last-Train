shader_type canvas_item;
render_mode unshaded, blend_disabled;
// 가구, 탈것, 시설 하나를 둥근 상자와 원통의 모임으로 그려요. bake_props.gd가 조각을 넣어 줘요.
// 좌표: x, y = 지도 칸 (가운데가 0), z = 높이. 단위는 한 칸.
uniform int count = 0;
uniform vec4 c0[72];     // xyz = 가운데, w = 도는 각도
uniform vec4 c1[72];     // xyz = 반 크기, w = 모서리 둥글기
uniform vec4 c2[72];     // x = 모양 (0 상자, 1 옆으로 누운 원통, 2 선 원통, 3 공, 4 앞뒤 원통, 5 고리), y = 재질, z = 위로 갈수록 좁아짐, w = 좌우로 좁아짐
uniform vec4 c3[72];     // rgb = 색, a = 앞으로 밀림
uniform vec2 cell = vec2(80.0, 96.0);
uniform vec2 foot = vec2(40.0, 72.0);
uniform float dirt = 1.0;
uniform float glossy = 0.0;  // 탈것이 하늘을 얼마나 비추는지
uniform float reach = 2.5;   // 그림자가 얼마나 멀리 지는지 (칸)

float hash(vec3 p) { p = fract(p * 0.3183099 + 0.1); p *= 17.0; return fract(p.x * p.y * p.z * (p.x + p.y + p.z)); }
float noise(vec3 x) {
	vec3 i = floor(x); vec3 f = fract(x); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1,0,0)), f.x), mix(hash(i + vec3(0,1,0)), hash(i + vec3(1,1,0)), f.x), f.y),
		mix(mix(hash(i + vec3(0,0,1)), hash(i + vec3(1,0,1)), f.x), mix(hash(i + vec3(0,1,1)), hash(i + vec3(1,1,1)), f.x), f.y), f.z);
}
vec3 into(vec3 p, int i) {
	vec3 q = p - c0[i].xyz; float a = c0[i].w; float s = sin(a); float c = cos(a);
	return vec3(c * q.x + s * q.y, -s * q.x + c * q.y, q.z);
}
float one(vec3 p, int i) {
	vec3 q = into(p, i); vec3 h = c1[i].xyz; float r = c1[i].w; int k = int(c2[i].x);
	float up = clamp((q.z + h.z) / max(2.0 * h.z, 0.001), 0.0, 1.0);
	if (k == 5) return length(vec2(length(q.xz) - h.x + h.y, q.y)) - h.y;      // 바퀴 테두리
	if (k == 4) q.z -= c3[i].a * q.x / (2.0 * h.x); else q.x -= c3[i].a * up;   // 앞뒤 원통은 앞이 들려요
	// 기울거나 좁아진 면은 거리가 부풀려져서, 그만큼 조심히 다가가요
	float lean = (abs(c3[i].a) + c2[i].z * h.x + c2[i].w * h.y) / max(2.0 * h.z, 0.001);
	float safe = lean > 0.0 ? 0.92 / sqrt(1.0 + lean * lean) : 1.0;
	h.xy *= 1.0 - c2[i].zw * up;
	if (k == 0) { vec3 d = abs(q) - h + r; return (length(max(d, 0.0)) + min(max(d.x, max(d.y, d.z)), 0.0) - r) * safe; }
	if (k == 3) { float k0 = length(q / h); float k1 = length(q / (h * h)); return k0 * (k0 - 1.0) / max(k1, 0.001); }
	vec2 e = k == 1 ? vec2(length(q.xz) - h.x, abs(q.y) - h.y) : (k == 2 ? vec2(length(q.xy) - h.x, abs(q.z) - h.z) : vec2(length(q.yz) - h.y, abs(q.x) - h.x));
	e += r; return min(max(e.x, e.y), 0.0) + length(max(e, 0.0)) - r;
}
float map(vec3 p, out int who) {
	float d = 1e3; who = 0;
	for (int i = 0; i < count; i++) { float x = one(p, i); if (x < d) { d = x; who = i; } }
	return d;
}
float mapd(vec3 p) { int w; return map(p, w); }

const float R2 = 0.70710678;
vec3 turn(vec3 v) { return vec3((v.x + v.z) * R2, (v.z - v.x) * R2, v.y); }      // 화면 기준 → 칸 기준

void fragment() {
	vec2 px = (UV * cell - foot) / 45.2548;
	vec3 rd = turn(vec3(0.0, -0.5, -0.8660254));
	vec3 ro = turn(vec3(px.x, 0.0, 0.0) - vec3(0.0, 0.8660254, -0.5) * px.y) - rd * 6.0;
	vec3 L = normalize(turn(vec3(-0.62, 0.85, 0.5)));
	float t = 0.0; bool hit = false; int who = 0;
	for (int i = 0; i < 110; i++) {
		float d = map(ro + rd * t, who);
		if (d < 0.001) { hit = true; break; }
		t += d * 0.9; if (t > 12.0) break;
	}
	float ground = -ro.z / rd.z;
	if (!hit && reach <= 0.0) { COLOR = vec4(0.0); }
	else if (!hit || (t > ground && reach > 0.0)) {
		// 바닥에 진 그림자
		vec3 g = ro + rd * ground; float s = 0.02; float m = 1.0;
		for (int i = 0; i < 26; i++) { float h = mapd(g + L * s); m = min(m, 7.0 * h / s); s += clamp(h, 0.02, 0.15); if (h < 0.001 || s > reach) break; }
		float near = clamp(mapd(g) * 9.0, 0.0, 1.0);
		float dark = 1.0 - min(clamp(m, 0.0, 1.0), near);
		COLOR = dark > 0.3 ? vec4(vec3(dark), 15.0 / 16.0) : vec4(0.0);
	} else {
		vec3 p = ro + rd * t; vec3 q = into(p, who); int m = int(c2[who].y);
		bool coat = m == 6 || m == 9;      // 게임에서 색을 곱하는 곳 (6 칠한 쇠, 9 천)
		if (m == 9) m = 3;
		vec2 e = vec2(0.003, -0.003);
		vec3 n = normalize(e.xyy * mapd(p + e.xyy) + e.yyx * mapd(p + e.yyx) + e.yxy * mapd(p + e.yxy) + e.xxx * mapd(p + e.xxx));
		vec3 col = c3[who].rgb; float sd = float(who) * 3.7; float shine = 0.0;
		vec3 h = c1[who].xyz;
		if (m == 1) {
			// 나무: 긴 쪽을 따라 결이 나요
			vec3 k = h.x >= h.y && h.x >= h.z ? vec3(3.0, 34.0, 34.0) : (h.y >= h.z ? vec3(34.0, 3.0, 34.0) : vec3(34.0, 34.0, 3.0));
			col *= 0.72 + 0.56 * noise(q * k + sd); col *= 0.85 + 0.3 * noise(q * 6.0 + sd);
		} else if (m == 11) {
			// 얼룩무늬
			float k = noise(q * 2.6 + 3.0) * 0.75 + noise(q * 7.0) * 0.25; float j = noise(q * 2.9 + 21.0) * 0.75 + noise(q * 8.0 + 5.0) * 0.25;
			col = k > 0.56 ? vec3(0.26, 0.21, 0.15) : (j > 0.57 ? vec3(0.13, 0.15, 0.11) : col);
			col *= 0.93 + 0.14 * noise(q * 9.0 + sd); shine = 0.1;
		} else if (m == 2 || m == 6 || m == 10) {
			// 칠한 쇠: 긁히고 녹슨 자국
			col *= 1.0 + 0.24 * (1.0 - 0.8 * glossy) * (noise(q * 9.0 + sd) - 0.5); shine = 0.5 + 0.4 * glossy;
			float rust = smoothstep(0.66, 0.78, noise(q * 11.0 + sd) * 0.6 + noise(q * 31.0) * 0.4 + 0.12 * smoothstep(0.1, 0.0, p.z)) * dirt;
			if (rust > 0.55) { col = vec3(0.30, 0.17, 0.10) * (0.7 + 0.6 * noise(q * 40.0)); m = 2; shine = 0.0; }
		} else if (m == 3) {
			vec3 w = q * 22.0 + sd; float a = noise(w); n = normalize(n - 0.35 * vec3(noise(w + vec3(0.2,0,0)) - a, noise(w + vec3(0,0.2,0)) - a, noise(w + vec3(0,0,0.2)) - a) / 0.2);
			col *= 0.8 + 0.4 * noise(q * 7.0 + sd);
		} else if (m == 4) {
			shine = 1.2; col *= 0.8 + 0.5 * smoothstep(-0.2, 0.3, q.z + q.x * 0.6 + 0.12 * noise(q * 8.0));
		} else if (m == 5) { col *= 0.55 + 0.9 * noise(q * 30.0 + sd); }
		else col *= 0.9 + 0.2 * noise(q * 14.0 + sd);
		if (glossy > 0.0 && m == 10) col *= 0.86;
		if (m != 7) col *= mix(1.0, 0.62 + 0.56 * noise(p * 5.0 + 9.0), 0.55 * dirt);
		float sh = 1.0; float st = 0.02;
		for (int i = 0; i < 24; i++) { float d = mapd(p + n * 0.006 + L * st); sh = min(sh, 10.0 * d / st); st += clamp(d, 0.012, 0.1); if (d < 0.0008 || st > 1.6) break; }
		sh = clamp(sh, 0.0, 1.0);
		float ao = 0.0; float sc = 1.0;
		for (int i = 1; i < 5; i++) { float d = 0.02 + 0.035 * float(i); vec3 g = p + n * d; ao += (d - min(mapd(g), g.z + 0.02)) * sc; sc *= 0.7; }
		ao = clamp(1.0 - 2.4 * ao, 0.22, 1.0);
		vec3 lit = vec3(1.18, 1.12, 1.0) * max(dot(n, L), 0.0) * sh + vec3(0.38, 0.41, 0.47) * ao * (0.7 + 0.3 * n.z);
		float spec = pow(max(dot(n, normalize(L - rd)), 0.0), 40.0) * shine * sh;
		col = m == 7 ? col : col * lit + spec * 0.45;
		if (glossy > 0.0 && (m == 4 || m == 6 || m == 10)) {
			// 매끈한 차체와 유리에 비친 하늘
			vec3 r = reflect(rd, n); float sky = smoothstep(0.05, 0.9, r.z); float rim = pow(1.0 - max(dot(n, -rd), 0.0), 3.0);
			col += glossy * ((m == 4 ? 0.26 : 0.09) * sky + 0.2 * rim) * vec3(0.82, 0.92, 1.0) * (0.35 + 0.65 * ao);
		}
		COLOR = vec4(clamp(col, 0.0, 1.0), float((coat && m != 2 ? 6 : 1) + 1) / 16.0);
	}
}
