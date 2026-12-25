shader_type canvas_item;
render_mode unshaded, blend_disabled;
// 소지품 칸에 들어가는 물건 하나. 상자, 원통, 공, 막대를 모아 그려요. bake_items.gd가 조각을 넣어 줘요.
// 좌표: x = 오른쪽, y = 위, z = 보는 사람 쪽. 그림 한 칸이 -1에서 1까지예요.
uniform int count = 0;
uniform vec4 pa[48];      // xyz = 가운데(막대는 시작점), w = 모양 (0 상자, 1 선 원통, 2 누운 원통, 3 앞을 보는 원통, 4 공, 5 막대, 6 고리)
uniform vec4 pb[48];      // xyz = 반 크기(막대는 끝점), w = 둥글기(막대는 시작 굵기, 고리는 굵기)
uniform vec4 pc[48];      // rgb = 색, w = 재질 (0 그냥, 1 나무, 2 쇠, 3 반들거림, 4 천, 5 살점, 6 고무, 7 빛)
uniform vec4 pd[48];      // x = 화면 안에서 도는 각도, y = 막대의 끝 굵기
uniform vec3 turn = vec3(-0.5, 0.35, 0.0);    // 옆으로, 위에서, 화면 안에서 도는 각도
uniform float size = 1.0;

float hash(vec3 p) { p = fract(p * 0.3183099 + 0.1); p *= 17.0; return fract(p.x * p.y * p.z * (p.x + p.y + p.z)); }
float noise(vec3 x) {
	vec3 i = floor(x); vec3 f = fract(x); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1,0,0)), f.x), mix(hash(i + vec3(0,1,0)), hash(i + vec3(1,1,0)), f.x), f.y),
		mix(mix(hash(i + vec3(0,0,1)), hash(i + vec3(1,0,1)), f.x), mix(hash(i + vec3(0,1,1)), hash(i + vec3(1,1,1)), f.x), f.y), f.z);
}
vec2 rot(vec2 v, float a) { float s = sin(a); float c = cos(a); return vec2(c * v.x - s * v.y, s * v.x + c * v.y); }
vec3 into(vec3 p, int i) { vec3 q = p - pa[i].xyz; q.xy = rot(q.xy, -pd[i].x); return q; }
float one(vec3 p, int i) {
	int k = int(pa[i].w); vec3 h = pb[i].xyz; float r = pb[i].w;
	if (k == 5) { vec3 ba = h - pa[i].xyz; float t = clamp(dot(p - pa[i].xyz, ba) / dot(ba, ba), 0.0, 1.0); return length(p - pa[i].xyz - ba * t) - mix(r, pd[i].y, t); }
	vec3 q = into(p, i);
	if (k == 0) { vec3 d = abs(q) - h + r; return length(max(d, 0.0)) + min(max(d.x, max(d.y, d.z)), 0.0) - r; }
	if (k == 4) { float a = length(q / h); float b = length(q / (h * h)); return a * (a - 1.0) / max(b, 0.0001); }
	if (k == 6) return length(vec2((length(q.xy / h.xy) - 1.0) * min(h.x, h.y), q.z)) - r;
	vec2 e = k == 1 ? vec2(length(q.xz) - h.x, abs(q.y) - h.y) : (k == 2 ? vec2(length(q.yz) - h.x, abs(q.x) - h.y) : vec2(length(q.xy) - h.x, abs(q.z) - h.y));
	e += r; return min(max(e.x, e.y), 0.0) + length(max(e, 0.0)) - r;
}
float map(vec3 p, out int who) { float d = 1e3; who = 0; for (int i = 0; i < count; i++) { float x = one(p, i); if (x < d) { d = x; who = i; } } return d; }
float mapd(vec3 p) { int w; return map(p, w); }
vec3 spin(vec3 v) { v.xy = rot(v.xy, -turn.z); v.yz = rot(v.yz, -turn.y); v.xz = rot(v.xz, turn.x); return v; }

void fragment() {
	vec2 at = (UV - 0.5) * vec2(2.0, -2.0) * size;
	vec3 rd = spin(vec3(0.0, 0.0, -1.0)); vec3 ro = spin(vec3(at, 4.0)); vec3 key = normalize(spin(vec3(-0.5, 0.68, 0.56))); vec3 cold = normalize(spin(vec3(0.85, 0.2, -0.3)));
	float t = 0.0; bool hit = false; int who = 0;
	for (int i = 0; i < 200; i++) { float d = map(ro + rd * t, who); if (d < 0.0008) { hit = true; break; } t += d * 0.85; if (t > 8.0) break; }
	COLOR = vec4(0.0);
	if (hit) {
		vec3 p = ro + rd * t; vec2 e = vec2(0.003, -0.003);
		vec3 n = normalize(e.xyy * mapd(p + e.xyy) + e.yyx * mapd(p + e.yyx) + e.yxy * mapd(p + e.yxy) + e.xxx * mapd(p + e.xxx));
		int m = int(pc[who].w); vec3 c = pc[who].rgb; vec3 q = into(p, who) + float(who) * 1.7; float shine = 0.10; float gloss = 14.0; vec3 h = abs(pb[who].xyz);
		if (int(pa[who].w) == 5) {      // 막대는 제 길이를 따라 결이 나요
			vec3 d = normalize(pb[who].xyz - pa[who].xyz); vec3 s = normalize(cross(d, vec3(0.31, 0.2, 0.93))); vec3 o = p - pa[who].xyz; q = vec3(dot(o, s), dot(o, d), dot(o, cross(d, s))) + float(who) * 1.7; h = vec3(0.1, 1.0, 0.1);
		}
		float grime = noise(p * 3.1 + 4.0) * 0.6 + noise(p * 9.0) * 0.4;
		if (m == 1) { vec3 k = h.x > h.y && h.x > h.z ? vec3(1.5, 13.0, 13.0) : (h.y > h.z ? vec3(13.0, 1.5, 13.0) : vec3(13.0, 13.0, 1.5)); c *= 0.68 + 0.5 * noise(q * k) + 0.18 * noise(q * k * 2.7); }
		else if (m == 2) { shine = 0.75; gloss = 26.0; c *= 0.78 + 0.4 * grime; }
		else if (m == 3) { shine = 0.85; gloss = 46.0; c *= 0.92 + 0.14 * grime; }
		else if (m == 4) { c *= 0.82 + 0.3 * noise(p * vec3(21.0, 21.0, 21.0)) + 0.1 * grime; shine = 0.02; }
		else if (m == 5) { c *= 0.66 + 0.62 * noise(p * 5.5 + 2.0); shine = 0.40; gloss = 20.0; }
		else if (m == 6) { c *= 0.8 + 0.35 * grime; shine = 0.22; gloss = 10.0; }
		else c *= 0.88 + 0.22 * grime;
		float sh = 1.0; float s = 0.03; for (int i = 0; i < 28; i++) { float d = mapd(p + n * 0.01 + key * s); sh = min(sh, 8.0 * d / s); s += clamp(d, 0.02, 0.15); if (d < 0.001 || s > 2.5) break; }
		float ao = 0.0; float k = 1.0; for (int i = 1; i < 5; i++) { float d = 0.045 * float(i); ao += max(d - mapd(p + n * d), 0.0) * k; k *= 0.75; }
		ao = clamp(1.0 - 1.7 * ao, 0.15, 1.0); float dif = max(dot(n, key), 0.0) * clamp(sh, 0.0, 1.0); float rim = pow(1.0 - max(dot(n, -rd), 0.0), 3.0);
		vec3 lit = vec3(1.06, 1.0, 0.9) * dif + vec3(0.36, 0.39, 0.45) * (0.5 + 0.5 * dot(n, normalize(spin(vec3(0.6, 0.3, 0.7))))) * ao + 0.12 * ao;
		c = m == 7 ? c : c * lit + shine * (0.6 * pow(max(dot(n, normalize(key - rd)), 0.0), gloss) * (0.3 + 0.7 * dif) + 0.25 * rim * ao) + vec3(0.2, 0.25, 0.32) * pow(max(dot(n, cold), 0.0), 2.0) * rim * ao * 1.6;
		if (m != 7) { c = 1.0 - exp(-1.22 * c); c = mix(vec3(dot(c, vec3(0.3, 0.6, 0.1))), c, 0.86); }
		COLOR = vec4(clamp(c, 0.0, 1.0), 1.0);
	}
}
