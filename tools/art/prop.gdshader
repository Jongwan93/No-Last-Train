shader_type canvas_item;
render_mode unshaded, blend_disabled;
// 가구, 탈것, 시설 하나를 둥근 상자와 원통의 모임으로 그려요. bake_props.gd가 조각을 넣어 줘요.
// 좌표: x, y = 지도 칸 (가운데가 0), z = 높이. 단위는 한 칸.
uniform int count = 0;
uniform vec4 c0[480];     // xyz = 가운데, w = 도는 각도
uniform vec4 c1[480];     // xyz = 반 크기, w = 모서리 둥글기
uniform vec4 c2[480];     // x = 모양 (0 상자, 1 옆으로 누운 원통, 2 선 원통, 3 공, 4 앞뒤 원통, 5 고리, 6 아치로 뚫린 벽, 7 아치 테), y = 재질, z = 위로 갈수록 좁아짐, w = 좌우로 좁아짐
uniform vec4 c3[480];     // rgb = 색, a = 앞으로 밀림
uniform vec2 cell = vec2(80.0, 96.0);
uniform vec2 foot = vec2(40.0, 72.0);
uniform float far = 6.0;     // 얼마나 먼 데서부터 살피는지 (큰 기계)
uniform float dirt = 1.0;
uniform float glossy = 0.0;  // 탈것이 하늘을 얼마나 비추는지
// 부서진 탈것: 앞뒤가 찌그러지고, 지붕이 내려앉고, 뒤집히고, 타요
uniform float yaw = 0.0;               // 차가 향한 쪽
uniform vec4 crush = vec4(0.0);        // 앞: x = 어디부터, y = 왼쪽이 눌린 배수, z = 오른쪽, w = 솟은 높이 (배수가 0이면 멀쩡해요)
uniform vec4 crushb = vec4(0.0);       // 뒤
uniform vec4 roll = vec4(0.0);         // x = 옆으로 구른 각도, y = 들린 높이, z = 앞뒤 기울기, w = 우그러진 정도
uniform vec2 roofk = vec2(9.0, 1.0);   // 이 높이부터 위가 이만큼 눌려요
uniform float burn = 0.0;
uniform float bare = 0.0;              // 유리가 다 깨졌어요
uniform int art = 0;                   // 칠한 자리에 그릴 무늬: 1 줄, 2 불길, 3 상어, 4 얼룩, 5 들꽃, 6 통째로 (armor_parts.gd의 PATTERNS)
uniform int cover = 0;                 // 1이면 정해진 색의 쇠와 얼룩무늬에도 그려요
uniform vec4 coach = vec4(0.0);        // 앞 끝, 폭의 반, 옆 아래, 옆 위 (미터)
uniform vec4 coach2 = vec4(0.0);       // 앞면 아래, 앞면 위, 앞바퀴의 앞쪽 끝, 눈 자리
// 문이 열린 차 (doors.gd): 문 자리를 정말로 파내요. 1 = 파낸 속과 좌석만, 2 = 문 둘레의 차체만 (앉은 사람 위에 덮어요)
uniform int carve = 0;
uniform vec4 cave = vec4(0.0);         // 파낸 상자의 가운데 (차 기준, 칸), w = 문이 달린 쪽 (-1 왼쪽, 1 오른쪽)
uniform vec4 cavh = vec4(0.0);         // 반 크기, w = 차 폭의 반
uniform vec4 cavx = vec4(0.0);         // 창문의 앞 선 (아래, 위), 뒤 선 (아래, 위)
uniform vec2 cavz = vec2(0.0);         // 창문의 아래와 위 높이
uniform float old = 0.75;     // 낡은 정도: 벗겨진 모서리, 흘러내린 때, 먼지, 흙탕 (0이면 새것)
uniform float seam = 0.0;     // 1이면 승용차: 문짝과 덮개의 이음선, 손잡이를 그려요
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
// 잎 뭉치: 가장 가까운 잎까지의 거리(0~1쯤)와 그 잎의 번호
float leaves(vec3 p, out float id) {
	vec3 w = p * vec3(15.0, 15.0, 18.0); vec3 base = floor(w); float best = 9.0; id = 0.0;
	for (int x = -1; x <= 1; x++) for (int y = -1; y <= 1; y++) for (int z = -1; z <= 1; z++) {
		vec3 c = base + vec3(float(x), float(y), float(z)); vec3 o = vec3(hash(c), hash(c + 7.1), hash(c + 13.7));
		vec3 d = w - c - o; float a = o.x * 6.28; d.xy = vec2(cos(a) * d.x + sin(a) * d.y, -sin(a) * d.x + cos(a) * d.y) * vec2(0.7, 1.35);
		float l = dot(d, d); if (l < best) { best = l; id = floor(hash(c + 3.3) * 97.0); }
	}
	return sqrt(best);
}
float one(vec3 p, int i) {
	if (int(c2[i].x) == 8) {      // 두 끝의 굵기가 다른 둥근 막대: c0 = 한끝과 굵기, c1 = 다른 끝과 굵기
		vec3 a = c0[i].xyz; vec3 b = c1[i].xyz - a; float t = clamp(dot(p - a, b) / dot(b, b), 0.0, 1.0);
		return length(p - a - b * t) - mix(c0[i].w, c1[i].w, t);
	}
	vec3 q = into(p, i); vec3 h = c1[i].xyz; float r = c1[i].w; int k = int(c2[i].x);
	float up = clamp((q.z + h.z) / max(2.0 * h.z, 0.001), 0.0, 1.0);
	if (k == 5) return length(vec2(length(q.xz) - h.x + h.y, q.y)) - h.y;      // 바퀴 테두리
	if (k == 9) {      // 위로 갈수록 옆으로 기우는 판 (문짝의 창문): w = 기운 거리
		q.x -= c3[i].a * up; q.y -= c2[i].w * up; h.x *= 1.0 - c2[i].z * up;
		vec3 d = abs(q) - h + r; float tilt = (abs(c3[i].a) + c2[i].z * h.x + abs(c2[i].w)) / max(2.0 * h.z, 0.001);
		return (length(max(d, 0.0)) + min(max(d.x, max(d.y, d.z)), 0.0) - r) * 0.92 / sqrt(1.0 + tilt * tilt);
	}
	if (k >= 6) {
		// z = 뚫린 폭의 절반, w = 둥글어지기 시작하는 높이 (바닥에서)
		float z = q.z + h.z - c2[i].w; float hole = z > 0.0 ? length(vec2(q.x, z)) - c2[i].z : abs(q.x) - c2[i].z;
		vec3 d = abs(q) - h; float box = length(max(d, 0.0)) + min(max(d.x, max(d.y, d.z)), 0.0);
		return k == 6 ? max(box, -hole) : max(box, abs(hole - 0.17) - 0.17);
	}
	if (k == 4) q.z -= c3[i].a * q.x / (2.0 * h.x); else q.x -= c3[i].a * up;   // 앞뒤 원통은 앞이 들려요
	// 기울거나 좁아진 면은 거리가 부풀려져서, 그만큼 조심히 다가가요
	float lean = (abs(c3[i].a) + c2[i].z * h.x + c2[i].w * h.y) / max(2.0 * h.z, 0.001);
	float safe = lean > 0.0 ? 0.92 / sqrt(1.0 + lean * lean) : 1.0;
	h.xy *= 1.0 - c2[i].zw * up;
	if (k == 0) { vec3 d = abs(q) - h + r; return (length(max(d, 0.0)) + min(max(d.x, max(d.y, d.z)), 0.0) - r) * safe; }
	if (k == 3) {
		float k0 = length(q / h); float k1 = length(q / (h * h)); float d = k0 * (k0 - 1.0) / max(k1, 0.001);
		if (c2[i].y == 5.0 && d < 0.14) { float id; float s = min(h.x, min(h.y, h.z)); d = (d + min(0.16, s * 0.9) * smoothstep(0.08, 0.75, leaves(p, id))) * 0.55; }
		return d;
	}
	vec2 e = k == 1 ? vec2(length(q.xz) - h.x, abs(q.y) - h.y) : (k == 2 ? vec2(length(q.xy) - h.x, abs(q.z) - h.z) : vec2(length(q.yz) - h.y, abs(q.x) - h.x));
	e += r; return (min(max(e.x, e.y), 0.0) + length(max(e, 0.0)) - r) * (k == 2 ? safe : 1.0);
}
// 비치는 둘레: 위는 하늘, 지평선은 뿌연 볕, 그 아래는 건물 그림자와 땅
vec3 world_in(vec3 r) {
	float a = atan(r.y, r.x) * 2.6; float roof = 0.10 + 0.20 * hash(vec3(floor(a * 1.7), 2.0, 5.0)) + 0.12 * hash(vec3(floor(a * 4.3), 7.0, 1.0));
	vec3 sky = mix(vec3(1.05, 0.93, 0.74), vec3(0.42, 0.52, 0.64), smoothstep(0.05, 0.7, r.z));
	sky *= 0.82 + 0.36 * noise(r * 3.4 + 2.0);
	return mix(mix(vec3(0.10, 0.095, 0.09), vec3(0.17, 0.16, 0.15), noise(r * 9.0)), sky, smoothstep(roof - 0.015, roof + 0.015, r.z));
}
bool bent() { return crush.y > 0.0 || crushb.y > 0.0 || roll.x != 0.0 || roll.w > 0.0 || roofk.y > 1.0; }
vec3 bend(vec3 p) {
	if (!bent() && roll.y == 0.0 && roll.z == 0.0) return p;
	float s = sin(yaw); float c = cos(yaw);
	vec3 q = vec3(c * p.x + s * p.y, -s * p.x + c * p.y, p.z - roll.y);
	float a = sin(roll.x); float b = cos(roll.x); q.yz = vec2(b * q.y + a * q.z, -a * q.y + b * q.z);
	q.z -= roll.z * q.x;
	if (roll.w > 0.0) q += (vec3(noise(q * 4.5 + 3.0), noise(q * 4.5 + 17.0), noise(q * 4.5 + 31.0)) - 0.5) * roll.w;
	if (roofk.y > 1.0 && q.z > roofk.x) q.z = roofk.x + (q.z - roofk.x) * roofk.y * (1.0 + 0.5 * q.y);
	float wrink = noise(vec3(q.x * 9.0, q.y * 5.0, q.z * 7.0) + 5.0) - 0.5;
	if (crush.y > 0.0 && q.x > crush.x) {
		float e = q.x - crush.x; float k = mix(crush.y, crush.z, smoothstep(-0.55, 0.55, q.y));
		q.z -= crush.w * smoothstep(0.0, 0.5, e) * smoothstep(0.15, 0.45, q.z) * (k - 1.0); q.x = crush.x + e * k + wrink * 0.22 * min(e * 5.0, 1.0); q.y += wrink * 0.12;
	}
	if (crushb.y > 0.0 && q.x < -crushb.x) {
		float e = -q.x - crushb.x; float k = mix(crushb.y, crushb.z, smoothstep(-0.55, 0.55, q.y));
		q.z -= crushb.w * smoothstep(0.0, 0.5, e) * smoothstep(0.15, 0.45, q.z) * (k - 1.0); q.x = -crushb.x - e * k + wrink * 0.22 * min(e * 5.0, 1.0); q.y += wrink * 0.12;
	}
	return vec3(c * q.x - s * q.y, s * q.x + c * q.y, q.z);
}
vec3 own_side(vec3 p) { float s = sin(yaw); float c = cos(yaw); return vec3(c * p.x + s * p.y, -s * p.x + c * p.y, p.z); }
// 파낸 자리까지의 거리 (안쪽이 -)
float hollow(vec3 p) {
	vec3 q = own_side(p); vec3 d = abs(q - cave.xyz) - cavh.xyz;
	float box = length(max(d, 0.0)) + min(max(d.x, max(d.y, d.z)), 0.0);
	float up = clamp((q.z - cavz.x) / max(cavz.y - cavz.x, 0.01), 0.0, 1.0);
	return max(box, max(q.x - mix(cavx.x, cavx.y, up), mix(cavx.z, cavx.w, up) - q.x) * 0.7);
}
float mapc(vec3 p, out int who, bool cut) {
	float d = 1e3; who = 0;
	p = bend(p);
	float seat = 1e3; int on = 0;
	for (int i = 0; i < count; i++) {
		if (c2[i].y > 63.5) {      // 좌석과 운전대
			if (cut) { float x = one(p, i); if (x < seat) { seat = x; on = i; } }
			continue;
		}
		float x = one(p, i); float k = fract(c2[i].x) * 2.0;      // 모양 번호의 소수점 아래 = 앞의 조각들에 녹아 붙는 정도
		float h = k > 0.01 ? max(k - abs(d - x), 0.0) / k : 0.0;
		if (x < d) { d = x; who = i; }
		d -= h * h * k * 0.25;
	}
	if (cut) { d = max(d, -hollow(p)); if (seat < d) { d = seat; who = on; } }
	return bent() ? d * 0.5 : d;
}
float map(vec3 p, out int who) { return mapc(p, who, carve == 1); }
float mapd(vec3 p) { int w; return map(p, w); }

const float R2 = 0.70710678;
vec3 turn(vec3 v) { return vec3((v.x + v.z) * R2, (v.z - v.x) * R2, v.y); }      // 화면 기준 → 칸 기준

// 무늬를 그릴 수 있는 조각. 어두운 테두리와 받침은 빼요
bool canvas(int i) {
	float m = c2[i].y;
	return m == 6.0 || (cover == 1 && (m == 10.0 || m == 11.0) && dot(c3[i].rgb, vec3(0.34)) > 0.17);
}

float saw(float x) { return abs(fract(x) - 0.5) * 2.0; }

// 차에 칠한 무늬. w = 0이면 안 칠한 자리. p = 차 기준 미터 (x 앞, y 옆, z 높이), n = 겉면의 방향
vec4 painted(vec3 p, vec3 n) {
	bool side = abs(n.y) > 0.55; bool top = n.z > 0.5; bool front = n.x > 0.55;
	float tall = coach.w - coach.z; float v = (p.z - coach.z) / tall; float s = coach.x - p.x;
	if (art == 1) {
		float y = abs(p.y);
		if (!side && y > 0.1 && y < 0.36) return vec4(0.93, 0.92, 0.88, 1.0);
		if (side && (abs(v - 0.66) < 0.07 || abs(v - 0.5) < 0.025)) return vec4(0.93, 0.92, 0.88, 1.0);
	} else if (art == 2) {
		// 앞에서 뒤로 날리는 불길. 뒤로 갈수록 가늘어지고 위로 휘어요
		float w = side ? p.z / 0.3 : p.y / 0.36 + 0.5; float len = side ? 2.3 : 1.25; if (abs(p.y) > coach.y + 0.04 || (front && s > 0.6)) return vec4(0.0); if (front) s = 0.0;
		if (!side && !top && !front) return vec4(0.0);
		w -= side ? 0.55 * s / len : 0.0; w += 0.16 * sin(s * 3.1);
		float id = floor(w); float far_k = 0.6 + 0.4 * hash(vec3(id, 3.0, side ? 1.0 : 5.0));
		float edge = len * (0.22 + (far_k - 0.22) * pow(1.0 - abs(fract(w) - 0.5) * 2.0, 0.8));
		float k = s / edge; if (k > 1.0) return vec4(0.0);
		return vec4(k > 0.86 ? vec3(0.62, 0.08, 0.05) : mix(vec3(0.98, 0.83, 0.25), vec3(0.86, 0.22, 0.07), smoothstep(0.1, 0.85, k)), 1.0);
	} else if (art == 3) {
		// 상어 입과 눈
		float low = coach2.x; float up = coach2.y; float h = (up - low) * 0.5; float m = low + (up - low) * 0.42;
		vec2 eye = vec2(p.x - coach2.w, p.z - (coach.w - tall * 0.27));
		if (side) {
			float r = length(eye * vec2(0.8, 1.15));
			if (r < 0.05) return vec4(0.05, 0.05, 0.06, 1.0); if (r < 0.12) return vec4(0.95, 0.94, 0.9, 1.0); if (r < 0.15) return vec4(0.08, 0.08, 0.09, 1.0);
		}
		if ((!side && !front) || s > 2.6 || (front && s > 0.6)) return vec4(0.0);
		float x = side ? coach.x - p.x : 0.0; float reachb = coach.x - coach2.z + 0.75; float t = x / reachb;
		float half_h = h * 0.5 * (side ? sqrt(max(1.0 - t, 0.0)) : 1.0); float mid = m + 0.16 * t * t;
		float d = (p.z - mid) / max(half_h, 0.01); if (t > 1.0 || abs(d) > 1.0) return vec4(0.0);
		float along = side ? p.x : p.y; float tooth = saw(along / 0.17); float edge = 1.0 - abs(d);
		if (edge < 0.1) return vec4(0.08, 0.07, 0.08, 1.0);
		return vec4(edge < 0.1 + 0.62 * (d > 0.0 ? tooth : 1.0 - tooth) ? vec3(0.95, 0.94, 0.9) : vec3(0.55, 0.08, 0.07), 1.0);
	} else if (art == 4) {
		vec3 q = p * vec3(0.95, 1.2, 1.5) + 7.0; float a = noise(q * 1.5) * 0.75 + noise(q * 4.0) * 0.25; float b = noise(q * 1.6 + 19.0) * 0.75 + noise(q * 4.4 + 5.0) * 0.25;
		return vec4(b > 0.6 ? vec3(0.12, 0.13, 0.11) : (a > 0.56 ? vec3(0.3, 0.23, 0.15) : (a < 0.4 ? vec3(0.52, 0.49, 0.34) : vec3(0.28, 0.32, 0.2))), 1.0);
	} else if (art == 5) {
		// 손으로 그린 들꽃
		vec2 g = (side ? p.xz : (front || n.x < -0.55 ? p.yz : p.xy)) / 0.52 + (side ? 0.0 : 11.0); vec2 c = floor(g); vec3 k = vec3(c, side ? sign(n.y) : 3.0);
		vec2 f = fract(g) - 0.5 - (vec2(hash(k + 1.3), hash(k + 7.7)) - 0.5) * 0.42; float big = 0.2 + 0.09 * hash(k + 4.1); float r = length(f);
		if (hash(k + 2.9) < 0.22) return vec4(0.0);
		if (r < big * 0.32) return vec4(0.94, 0.72, 0.16, 1.0);
		float petal = big * (0.72 + 0.28 * cos(atan(f.y, f.x) * 6.0 + hash(k) * 6.0)); float t = hash(k + 5.5);
		if (r < petal) return vec4(t < 0.4 ? vec3(0.96, 0.95, 0.92) : (t < 0.7 ? vec3(0.93, 0.55, 0.66) : vec3(0.55, 0.68, 0.9)), 1.0);
	} else if (art == 6) return vec4(0.82, 0.82, 0.82, 1.0);
	return vec4(0.0);
}

void fragment() {
	vec2 px = (UV * cell - foot) / 45.2548;
	vec3 rd = turn(vec3(0.0, -0.5, -0.8660254));
	vec3 ro = turn(vec3(px.x, 0.0, 0.0) - vec3(0.0, 0.8660254, -0.5) * px.y) - rd * far;
	vec3 L = normalize(turn(vec3(-0.62, 0.85, 0.5)));
	float t = 0.0; bool hit = false; int who = 0;
	for (int i = 0; i < (bent() || far > 6.5 ? 260 : 110); i++) {
		float d = mapc(ro + rd * t, who, false);
		if (d < 0.001) { hit = true; break; }
		t += d * 0.9; if (t > far * 2.0) break;
	}
	if (carve > 0 && hit) {
		vec3 a = own_side(ro + rd * t); bool in_door = hollow(ro + rd * t) < 0.012 && a.y * cave.w > cavh.w * 0.3;
		if (carve == 1) {
			hit = in_door;
			if (hit) for (int i = 0; i < 120; i++) { float d = map(ro + rd * t, who); if (d < 0.001) break; t += d * 0.8; }
		} else hit = !in_door && abs(a.x - cave.x) < cavh.x + 0.85;      // 앉은 사람을 앞뒤로 가릴 만큼
	}
	float ground = -ro.z / rd.z;
	if (!hit && reach <= 0.0) { COLOR = vec4(0.0); }
	else if (!hit || (t > ground && reach > 0.0)) {
		// 바닥에 진 그림자
		vec3 g = ro + rd * ground; float s = 0.02; float m = 1.0;
		for (int i = 0; i < 26; i++) { float h = mapd(g + L * s) * (bent() ? 2.0 : 1.0); m = min(m, 7.0 * h / s); s += clamp(h, 0.02, 0.15); if (h < 0.001 || s > reach) break; }
		float near = clamp(mapd(g) * (bent() ? 18.0 : 9.0), 0.0, 1.0);
		float dark = 1.0 - min(clamp(m, 0.0, 1.0), near);
		COLOR = dark > 0.3 ? vec4(vec3(dark), 15.0 / 16.0) : vec4(0.0);
	} else if ((c2[who].y > 31.5 && c2[who].y < 63.5) || (art > 0 && !canvas(who))) {
		COLOR = vec4(0.0);      // 투명하게 세워 둔 차 (armor_parts.gd): 가리기만 하고 안 찍혀요
	} else {
		vec3 p = ro + rd * t; vec3 q = into(bend(p), who); int m = int(c2[who].y); bool cabin = m > 63; if (cabin) m -= 64;
		bool trim = carve == 1 && !cabin && abs(hollow(p)) < 0.012 && abs(own_side(p).y) < cavh.w - 0.07;      // 파낸 속의 바닥과 벽
		if (trim) m = 8;
		bool coat = m == 6 || m == 9;      // 게임에서 색을 곱하는 곳 (6 칠한 쇠, 9 천)
		if (m == 9) m = 3;
		vec2 e = vec2(0.003, -0.003);
		vec3 n = normalize(e.xyy * mapd(p + e.xyy) + e.yyx * mapd(p + e.yyx) + e.yxy * mapd(p + e.yxy) + e.xxx * mapd(p + e.xxx));
		vec3 col = trim ? vec3(0.13, 0.13, 0.14) : c3[who].rgb; float sd = float(who) * 3.7; float shine = 0.0;
		vec3 h = c1[who].xyz; vec3 nq = into(n + c0[who].xyz, who);      // 조각을 따라 돈 겉면의 방향
		if (m == 1) {
			// 나무: 긴 쪽을 따라 결이 나요
			vec3 k = h.x >= h.y && h.x >= h.z ? vec3(3.0, 34.0, 34.0) : (h.y >= h.z ? vec3(34.0, 3.0, 34.0) : vec3(34.0, 34.0, 3.0));
			float grain = noise(q * k + sd) * 0.6 + noise(q * k * 2.3 + sd) * 0.4;
			col *= 0.52 + 0.88 * grain; col *= 0.78 + 0.4 * noise(q * 5.0 + sd);
			col *= 1.0 - 0.55 * smoothstep(0.045, 0.0, abs(noise(q * k * 0.45 + sd + 9.0) - 0.5)) * step(0.45, noise(q * 3.0 + sd));      // 마른 나무의 갈라진 금
			n = normalize(n + 0.3 * (grain - 0.5) * vec3(0.6, 0.5, 0.4));
			col = mix(col, vec3(dot(col, vec3(0.34))) * vec3(1.02, 1.0, 0.95), 0.25 * old);      // 볕과 비에 바랜 잿빛
		} else if (m == 11) {
			// 얼룩무늬
			float k = noise(q * 2.6 + 3.0) * 0.75 + noise(q * 7.0) * 0.25; float j = noise(q * 2.9 + 21.0) * 0.75 + noise(q * 8.0 + 5.0) * 0.25;
			col = k > 0.56 ? vec3(0.26, 0.21, 0.15) : (j > 0.57 ? vec3(0.13, 0.15, 0.11) : col);
			col *= 0.93 + 0.14 * noise(q * 9.0 + sd); shine = 0.1;
		} else if (m == 2 || m == 6 || m == 10) {
			// 칠한 쇠: 긁히고 녹슨 자국
			col *= 1.0 + 0.34 * (1.0 - 0.6 * glossy) * (noise(q * 9.0 + sd) - 0.5) + 0.16 * (noise(q * 37.0 + sd) - 0.5); shine = 0.5 + 0.4 * glossy;
			if (glossy < 0.5) n = normalize(n + 0.16 * (vec3(noise(p * 24.0), noise(p * 24.0 + 9.0), noise(p * 24.0 + 17.0)) - 0.5));
			float rust = smoothstep(0.66, 0.78, noise(q * 11.0 + sd) * 0.6 + noise(q * 31.0) * 0.4 + 0.12 * smoothstep(0.1, 0.0, p.z)) * dirt;
			if (rust > 0.55) { col = vec3(0.30, 0.17, 0.10) * (0.7 + 0.6 * noise(q * 40.0)); m = 2; shine = 0.0; }
		} else if (m == 3) {
			vec3 w = q * 22.0 + sd; float a = noise(w); n = normalize(n - 0.35 * vec3(noise(w + vec3(0.2,0,0)) - a, noise(w + vec3(0,0.2,0)) - a, noise(w + vec3(0,0,0.2)) - a) / 0.2);
			col *= 0.68 + 0.5 * noise(q * 7.0 + sd) + 0.16 * noise(q * 46.0 + sd);
			float fold = noise(q * vec3(5.0, 5.0, 9.0) + sd + 3.0); n = normalize(n - 0.5 * vec3(noise(q * vec3(5.0, 5.0, 9.0) + sd + vec3(3.2, 3.0, 3.0)) - fold, noise(q * vec3(5.0, 5.0, 9.0) + sd + vec3(3.0, 3.2, 3.0)) - fold, 0.0) / 0.2);
			col *= mix(vec3(0.74, 0.68, 0.58), vec3(1.0), smoothstep(0.28, 0.5, noise(q * 3.6 + sd + 31.0)));      // 밴 얼룩
		} else if (m == 4) {
			shine = 1.2; col *= 0.42 + 0.3 * smoothstep(-0.2, 0.3, q.z + q.x * 0.6 + 0.12 * noise(q * 8.0));
		} else if (m == 12) {
			// 다듬은 돌을 쌓은 벽: 줄눈이 어긋나게 물려요
			float along = c2[who].x == 2.0 ? atan(q.y, q.x) * h.x : (abs(nq.x) > abs(nq.y) ? q.y : q.x);
			float row = floor(p.z / 0.17); float w = along / 0.36 + mod(row, 2.0) * 0.5;
			vec2 f = vec2(fract(w), fract(p.z / 0.17)); float gap = min(min(f.x, 1.0 - f.x) * 0.36, min(f.y, 1.0 - f.y) * 0.17);
			col *= 0.9 + 0.16 * hash(vec3(floor(w), row, sd)); col *= 0.93 + 0.14 * noise(p * 7.0 + sd);
			if (abs(n.z) < 0.7) col *= mix(0.74, 1.0, smoothstep(0.004, 0.02, gap));
			col *= mix(vec3(0.86, 0.85, 0.82), vec3(1.0), smoothstep(0.25, 0.6, noise(vec3(along * 2.2, p.z * 0.5, sd))));      // 빗물이 흐른 자국
		} else if (m == 13) {
			// 비늘처럼 겹친 지붕 기와
			float turnk = c2[who].x == 2.0 ? atan(q.y, q.x) * max(floor(h.x * 26.0), 8.0) / 6.2831853 : (abs(nq.x) > abs(nq.y) ? q.y : q.x) / 0.24;
			float row = floor(q.z / 0.15); float w = turnk + mod(row, 2.0) * 0.5; vec2 f = vec2(fract(w) - 0.5, fract(q.z / 0.15));
			float lip = f.y - 1.4 * f.x * f.x;
			col *= 0.84 + 0.32 * hash(vec3(floor(w), row, 3.0)); col *= mix(0.6, 1.08, smoothstep(-0.12, 0.3, lip)); shine = 0.25;
		} else if (m == 14) {
			// 바위: 가로로 쌓인 층과 갈라진 금, 거친 겉면
			float a = noise(p * 3.1); vec3 w = p * 5.0; float k = noise(w);
			n = normalize(n - 0.5 * vec3(noise(w + vec3(0.12,0,0)) - k, noise(w + vec3(0,0.12,0)) - k, noise(w + vec3(0,0,0.12)) - k) / 0.12);
			col *= 0.72 + 0.34 * noise(vec3(p.xy * 0.8, p.z * 4.5)) + 0.22 * a; col *= mix(0.62, 1.0, smoothstep(0.0, 0.09, abs(noise(p * 1.7 + 4.0) - 0.5)));
		} else if (m == 5) {
			// 잎: 한 장 한 장 빛깔이 다르고, 사이가 깊고, 볕이 살짝 비쳐요
			if (c2[who].x == 3.0) {
				float id; float deep = leaves(p, id); col = mix(col, vec3(dot(col, vec3(0.33))) * vec3(1.02, 1.0, 0.72), 0.3);
				col *= (0.58 + 0.72 * hash(vec3(id, 1.0, 2.0))) * mix(vec3(1.0), vec3(1.16, 1.02, 0.66), step(0.72, hash(vec3(id, 5.0, 2.0)))); col *= mix(1.15, 0.24, smoothstep(0.15, 0.78, deep));
				n = normalize(n + 0.9 * (vec3(hash(vec3(id, 3.0, 9.0)), hash(vec3(id, 4.0, 9.0)), hash(vec3(id, 6.0, 9.0))) - 0.5));
			} else col *= 0.45 + 1.0 * noise(q * 30.0 + sd);
		} else {
			// 콘크리트, 플라스틱, 돌: 얼룩, 패인 자국, 거친 결
			col *= 0.80 + 0.26 * noise(q * 14.0 + sd) + 0.16 * noise(q * 41.0 + sd);
			col *= 1.0 - 0.34 * old * smoothstep(0.58, 0.8, noise(p * 3.1 + sd + 5.0));
			col *= 1.0 - 0.4 * old * smoothstep(0.70, 0.78, noise(p * 26.0 + 3.0));
			n = normalize(n + 0.22 * old * (vec3(noise(p * 21.0), noise(p * 21.0 + 9.0), noise(p * 21.0 + 17.0)) - 0.5));
		}
		if (glossy > 0.0 && m == 10) col *= 0.86;
		// 낡음: 모서리는 닳아 벗겨지고, 벽에는 때가 흘러내리고, 위에는 먼지가 앉고, 아래에는 흙이 튀어요
		float bend_r = 0.016; float ridge = (mapd(p + vec3(bend_r, 0, 0)) + mapd(p - vec3(bend_r, 0, 0)) + mapd(p + vec3(0, bend_r, 0)) + mapd(p - vec3(0, bend_r, 0)) + mapd(p + vec3(0, 0, bend_r)) + mapd(p - vec3(0, 0, bend_r))) / bend_r;
		if (seam > 0.5 && (m == 6 || m == 10) && !cabin) {
			vec3 b = own_side(p); vec3 bn = own_side(n); float gap = 1.0;
			if (abs(bn.y) > 0.6) {
				for (int k = 0; k < 3; k++) { float x = 0.46 - 0.58 * float(k); gap = min(gap, smoothstep(0.004, 0.013, abs(b.x - x + 0.10 * (b.z - 0.4)))); }
				if (b.z < 0.2) gap = 1.0;
				for (int k = 0; k < 2; k++) { vec2 g = vec2(b.x + 0.03 + 0.58 * float(k), b.z - 0.47); if (abs(g.x) < 0.045 && abs(g.y) < 0.012) { col *= 0.35; } else if (abs(g.x) < 0.05 && abs(g.y - 0.016) < 0.005) col *= 1.25; }
				col *= 1.0 - 0.22 * smoothstep(0.012, 0.004, abs(b.z - 0.34));      // 옆구리의 꺾인 선
			}
			col *= mix(0.32, 1.0, gap);
		}
		float edge = smoothstep(0.35, 1.1, ridge); float nook = smoothstep(-0.2, -1.1, ridge);
		if (old > 0.0 && m != 4 && m != 7 && m != 5 && burn == 0.0) {
			float worn = edge * smoothstep(0.38, 0.62, noise(p * 13.0 + sd) * 0.6 + noise(p * 33.0) * 0.4);
			if (m == 2 || m == 6 || m == 10) {
				if (worn * old > 0.30) { bool raw = noise(p * 8.0 + 3.0) > 0.52; col = raw ? vec3(0.42, 0.41, 0.39) : vec3(0.30, 0.165, 0.095) * (0.7 + 0.6 * noise(p * 40.0)); shine = raw ? 0.7 : 0.0; m = 2; }
			} else col *= 1.0 + 0.5 * worn * old;
			float side_on = 1.0 - smoothstep(0.35, 0.75, abs(n.z)); float along = abs(n.x) > abs(n.y) ? p.y : p.x;
			float run = noise(vec3(along * 17.0, p.z * 1.1, sd)) * 0.65 + noise(vec3(along * 43.0, p.z * 2.3, sd + 4.0)) * 0.35;
			col *= 1.0 - 0.50 * old * side_on * smoothstep(0.52, 0.74, run);
			float dust = smoothstep(0.55, 0.95, n.z) * (0.35 + 0.65 * noise(p * 4.0 + 11.0)) * (glossy > 0.5 ? 0.30 : 0.42) * old;
			vec3 silt = coat && m == 6 ? vec3(0.60) : vec3(0.47, 0.42, 0.34); col = mix(col, silt, dust); shine *= 1.0 - 1.4 * dust;
			float mud = old * smoothstep(0.34, 0.02, p.z + 0.16 * (noise(p * 7.0) - 0.5)) * (0.35 + 0.65 * noise(p * vec3(11.0, 11.0, 5.0) + 2.0));
			col = mix(col, coat && m == 6 ? vec3(0.34) : vec3(0.25, 0.205, 0.155), (glossy > 0.5 ? 0.85 : 0.45) * mud); shine *= 1.0 - mud;
			col *= 1.0 - 0.55 * nook;
		}
		if (bare > 0.0 && m == 4) {
			// 깨진 창: 안이 시커멓고, 가장자리에만 조각이 남았어요
			float shard = step(0.8, noise(q * 15.0 + sd));
			if (bare < 0.8) {
				// 거미줄처럼 금 간 유리
				float web = smoothstep(0.05, 0.0, abs(noise(q * 11.0 + sd) - 0.5)) + smoothstep(0.04, 0.0, abs(noise(q * 23.0 + sd) - 0.5)) * 0.6;
				col = mix(vec3(0.1, 0.13, 0.15), vec3(0.62, 0.68, 0.7), clamp(web, 0.0, 1.0)); shine = 0.4; m = 8;
				if (noise(q * 5.0 + sd) > 0.6) { col = vec3(0.03); shine = 0.0; }
			} else { col = mix(vec3(0.028, 0.026, 0.026), vec3(0.42, 0.5, 0.52), shard * (1.0 - burn)); shine = shard * (1.0 - burn); m = 8; }
		}
		if (bent() && burn == 0.0 && (m == 6 || m == 10)) {
			// 우그러진 데는 칠이 벗겨져서 맨 쇠와 녹이 보여요
			vec3 b = bend(p); float along = dot(b.xy, vec2(cos(yaw), sin(yaw)));
			float near_hit = max(crush.y > 0.0 ? smoothstep(crush.x - 0.1, crush.x + 0.5, along) : 0.0, crushb.y > 0.0 ? smoothstep(crushb.x - 0.1, crushb.x + 0.5, -along) : 0.0);
			float hurt = noise(p * 9.0 + 2.0) * 0.5 + noise(p * 27.0) * 0.5;
			if (hurt > 0.73 - 0.17 * near_hit) { col = mix(vec3(0.33, 0.31, 0.29), vec3(0.32, 0.17, 0.09), noise(p * 11.0)); m = 2; shine = 0.1; }
		}
		if (burn > 0.0) {
			// 다 탄 차: 그을음과 녹, 위쪽엔 허연 재
			float a = noise(p * 3.2 + 1.0) * 0.45 + noise(p * 9.0) * 0.3 + noise(p * 31.0) * 0.25;
			vec3 soot = vec3(0.085, 0.078, 0.074) * (0.7 + 0.6 * noise(p * 20.0));
			vec3 rust = mix(vec3(0.235, 0.125, 0.075), vec3(0.34, 0.225, 0.155), noise(p * 14.0 + 7.0));
			bool void_in = c2[who].y == 4.0;
			vec3 done = mix(soot, rust, smoothstep(0.42, 0.66, a));
			done = mix(done, vec3(0.33, 0.31, 0.29), 0.6 * smoothstep(0.5, 0.9, n.z) * smoothstep(0.52, 0.7, noise(p * 5.5 + 13.0)));
			col = void_in ? vec3(0.02) : mix(col, done, burn); shine = 0.0; m = 2;
		}
		if (art > 0) {
			mat2 back = mat2(vec2(cos(yaw), -sin(yaw)), vec2(sin(yaw), cos(yaw)));
			vec4 mark = m == 6 || (cover == 1 && (m == 10 || m == 11)) ? painted(vec3(back * p.xy / 0.64, p.z * 39.192 / 26.0), vec3(back * n.xy, n.z)) : vec4(0.0);
			col = mark.rgb * (0.94 + 0.12 * noise(q * 13.0)); coat = false; m = mark.w > 0.5 ? 6 : -1;
		}
		if (m != 7) col *= mix(1.0, 0.5 + 0.72 * noise(p * 5.0 + 9.0), 0.6 * dirt);
		float sh = 1.0; float st = 0.02;
		for (int i = 0; i < 24; i++) { float d = mapd(p + n * 0.006 + L * st) * (bent() ? 1.8 : 1.0); sh = min(sh, 10.0 * d / st); st += clamp(d, 0.012, 0.1); if (d < 0.0008 || st > 1.6) break; }
		sh = clamp(sh, 0.0, 1.0);
		float ao = 0.0; float sc = 1.0;
		for (int i = 1; i < 5; i++) { float d = 0.02 + 0.035 * float(i); vec3 g = p + n * d; ao += (d - min(mapd(g) * (bent() ? 1.9 : 1.0), g.z + 0.02)) * sc; sc *= 0.7; }
		ao = clamp(1.0 - 2.4 * ao, 0.10, 1.0);
		float wide = 0.0; for (int i = 1; i < 4; i++) { float d = 0.11 * float(i); wide += max(d - min(mapd(p + n * d), p.z + n.z * d + 0.02), 0.0); }
		ao *= clamp(1.0 - 0.85 * wide, 0.35, 1.0);
		// 볕은 세고 누렇게, 그늘은 깊고 푸르게, 땅에서 되비친 빛은 흙빛으로
		vec3 lit = vec3(1.36, 1.22, 1.00) * max(dot(n, L), 0.0) * sh + vec3(0.27, 0.33, 0.42) * ao * (0.62 + 0.38 * n.z) + vec3(0.13, 0.10, 0.07) * ao * (0.5 - 0.5 * n.z);
		if (m == 5) lit += vec3(0.20, 0.22, 0.05) * max(dot(-n, L), 0.0) * ao;
		float spec = pow(max(dot(n, normalize(L - rd)), 0.0), 40.0) * shine * sh;
		col = m == 7 ? col : col * lit + spec * 0.45;
		if (m == 4 || (glossy > 0.0 && (m == 6 || m == 10)) || (m == 2 && shine > 0.2)) {
			// 유리와 차체, 맨 쇠에 비친 하늘과 건물
			vec3 r = reflect(rd, n); float rim = pow(1.0 - max(dot(n, -rd), 0.0), 4.0);
			vec3 seen = world_in(r) * (0.3 + 0.7 * ao);
			float k = m == 4 ? 0.30 + 0.6 * rim : (m == 2 ? 0.16 * shine : glossy * (0.20 + 0.55 * rim) * clamp(shine * 1.3, 0.0, 1.0));
			float film = m == 4 ? old * (0.16 + 0.34 * smoothstep(0.35, 0.75, noise(p * 5.0 + 3.0))) : 0.0;      // 유리에 앉은 먼지
			col = mix(mix(col, seen, k), vec3(0.50, 0.46, 0.39) * (0.35 + 0.75 * max(dot(n, L), 0.0) * sh), film);
		}
		if (m != 7) { col = max(col, 0.0); col = mix(col, 1.0 - exp(-1.35 * col), smoothstep(0.55, 1.1, max(col.r, max(col.g, col.b)))); }      // 밝은 데가 하얗게 뭉개지지 않게
		if (m < 0) COLOR = vec4(0.0);
		else COLOR = vec4(clamp(col, 0.0, 1.0), float((m == 7 ? 7 : (coat && m != 2 ? 6 : 1)) + 1) / 16.0);     // 7 = 스스로 빛나는 것
	}
}
