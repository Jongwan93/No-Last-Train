shader_type canvas_item;
render_mode unshaded, blend_disabled;
// 사람 한 명을 둥근 뼈대(라운드 콘)들의 모임으로 그려요. bake_people.gd가 관절 위치를 넣어 줘요.
// 좌표: x = 화면 오른쪽, y = 위, z = 카메라 쪽. 단위는 미터.
uniform int count = 0;
uniform vec4 pa[52];      // xyz = 시작점, w = 반지름
uniform vec4 pb[52];      // xyz = 끝점, w = 반지름
uniform vec4 pm[52];      // x = 재질 번호, y = 섞임, z = 무늬 번호(좌우 구분), w = 납작함
uniform vec4 ps[52];      // xyz = 앞쪽 방향
uniform vec4 tint[12];    // 재질 색
uniform float bulk = 1.0;            // 덩치의 크기
uniform vec4 blood = vec4(0.0);     // x = 피 묻은 정도, y = 해진 정도, z = 씨앗
uniform float ppm = 35.0;           // 1미터가 몇 픽셀인지 (최종 그림 기준)
uniform vec2 cell = vec2(96.0, 112.0);
uniform vec2 foot = vec2(48.0, 90.0);
uniform vec4 patchy = vec4(0.0);    // 짐승의 얼룩: x = 얼룩이 시작되는 정도(0이면 없음), yz = 몸이 향한 쪽, w = 씨앗
uniform vec4 stripe = vec4(0.0);    // 짐승의 줄무늬: x = 1 줄무늬(호랑이, 얼룩말), 2 그물무늬(기린), y = 촘촘함, z = 굵기, w = 무늬의 재질
uniform vec4 gore = vec4(0.0);       // 벌어진 입, 드러난 갈비뼈, 눈 (0 허연 눈, 1 없음, 2 붉은 눈), 불에 탄 정도
uniform float torn = 0.0;           // 옷이 찢어진 정도
uniform float head_k = 1.0;         // 머리의 크기
uniform float jaw = 0.0;            // 턱이 내려온 길이 (미터)
uniform vec3 chest = vec3(0.0, -50.0, 0.0);
uniform vec3 chest_up = vec3(0.0, 1.0, 0.0);
uniform vec3 chest_front = vec3(0.0, 0.0, 1.0);
uniform float dust = 0.35;          // 흙먼지가 묻는 높이 (미터)

float hash(vec3 p) { p = fract(p * 0.3183099 + 0.1); p *= 17.0; return fract(p.x * p.y * p.z * (p.x + p.y + p.z)); }
float noise(vec3 x) {
	vec3 i = floor(x); vec3 f = fract(x); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1,0,0)), f.x), mix(hash(i + vec3(0,1,0)), hash(i + vec3(1,1,0)), f.x), f.y),
		mix(mix(hash(i + vec3(0,0,1)), hash(i + vec3(1,0,1)), f.x), mix(hash(i + vec3(0,1,1)), hash(i + vec3(1,1,1)), f.x), f.y), f.z);
}
float cone(vec3 p, vec3 a, vec3 b, float r1, float r2) {
	vec3 ba = b - a; float l2 = max(dot(ba, ba), 1e-6); float rr = r1 - r2; float a2 = l2 - rr * rr; float il2 = 1.0 / l2;
	vec3 q = p - a; float y = dot(q, ba); float z = y - l2;
	vec3 xx = q * l2 - ba * y; float x2 = dot(xx, xx); float y2 = y * y * l2; float z2 = z * z * l2;
	float k = sign(rr) * rr * rr * x2;
	if (sign(z) * a2 * z2 > k) return sqrt(x2 + z2) * il2 - r2;
	if (sign(y) * a2 * y2 < k) return sqrt(x2 + y2) * il2 - r1;
	return (sqrt(x2 * a2 * il2) + y * rr) * il2 - r1;
}
float smin(float a, float b, float k) { float h = max(k - abs(a - b), 0.0) / k; return min(a, b) - h * h * k * 0.25; }

// 가장 가까운 거리. who = 가장 가까운 뼈대, mat = 재질
float map(vec3 p, out int who, out int mat) {
	float d[12];
	for (int i = 0; i < 12; i++) d[i] = 1e3;
	float near = 1e3; who = 0;
	int own[12];
	float od[12];
	for (int i = 0; i < 12; i++) { own[i] = 0; od[i] = 1e3; }
	for (int i = 0; i < count; i++) {
		int m = int(pm[i].x);
		float flat_k = pm[i].w;
		vec3 q = p; vec3 a = pa[i].xyz; vec3 b = pb[i].xyz;
		float di;
		if (flat_k > 0.0) {
			// 앞뒤로 납작하게 (몸통과 가방)
			vec3 f = ps[i].xyz; vec3 mid = (a + b) * 0.5;
			float along = dot(q - mid, f);
			q += f * along * (1.0 / flat_k - 1.0);
			di = cone(q, a, b, pa[i].w, pb[i].w) * mix(flat_k, 1.0, 0.35);
		} else di = cone(q, a, b, pa[i].w, pb[i].w);
		if (di < od[m]) { od[m] = di; own[m] = i; }
		d[m] = smin(d[m], di, max(pm[i].y, 0.001));
	}
	mat = 0;
	for (int m = 0; m < 12; m++) if (d[m] < near) { near = d[m]; mat = m; who = own[m]; }
	return near;
}
float mapd(vec3 p) { int a; int b; return map(p, a, b); }

vec3 local(vec3 p, int i) {
	vec3 a = pa[i].xyz; vec3 d = pb[i].xyz - a; float l = length(d); d /= max(l, 1e-4);
	vec3 f = normalize(ps[i].xyz - d * dot(ps[i].xyz, d) + vec3(1e-5)); vec3 s = cross(d, f);
	vec3 q = p - a; return vec3(dot(q, s), dot(q, d), dot(q, f));
}

void fragment() {
	vec2 px = (UV * cell - foot) / bulk;
	float ce = 0.8660254; float se = 0.5;
	vec3 up = vec3(0.0, ce, -se); vec3 rd = vec3(0.0, -se, -ce);
	vec3 ro = vec3(px.x / ppm, 0.0, 0.0) - up * (px.y / ppm) - rd * 4.0;
	float t = 0.0; bool hit = false; int who; int mat;
	for (int i = 0; i < 90; i++) {
		float d = map(ro + rd * t, who, mat);
		if (d < 0.0015) { hit = true; break; }
		t += d * 0.8; if (t > 8.0) break;
	}
	if (!hit || mat == 11) { COLOR = vec4(0.0); }      // 11 = 타고 있는 것에 가려진 곳
	else {
		vec3 p = ro + rd * t; vec3 q = local(p, who); float seed = pm[who].z * 7.3 + blood.z;
		vec2 e = vec2(0.004, -0.004);
		vec3 n = normalize(e.xyy * mapd(p + e.xyy) + e.yyx * mapd(p + e.yyx) + e.yxy * mapd(p + e.yxy) + e.xxx * mapd(p + e.xxx));
		if (patchy.x > 0.0 && mat == 0) {
			vec3 o = vec3(dot(p.xz, patchy.yz), p.y, dot(p.xz, vec2(-patchy.z, patchy.y)));
			if (noise(o * 3.4 + patchy.w) > patchy.x) mat = 1;
		}
		if (stripe.x == 1.0 && mat < 2) {
			// 뼈대를 가로지르는 줄: 몸통에서는 세로로, 다리와 꼬리에서는 고리로 보여요
			float w = q.y * stripe.y + 1.7 * noise(p * 5.0 + 3.0) + 0.5 * noise(p * 14.0);
			float s1 = abs(fract(w) - 0.5) * 2.0;
			if (s1 < stripe.z * (0.55 + 0.9 * noise(p * 7.0 + 11.0)) * (mat == 1 ? 0.6 : 1.0)) mat = int(stripe.w);
		} else if (stripe.x == 2.0 && mat == 0) {
			vec3 o = vec3(dot(p.xz, patchy.yz), p.y, dot(p.xz, vec2(-patchy.z, patchy.y))) * stripe.y;
			o += 0.35 * vec3(noise(o * 1.7), noise(o * 1.7 + 5.0), noise(o * 1.7 + 9.0));
			float d1 = 9.0; float d2 = 9.0; vec3 c0 = floor(o);
			for (int x = -1; x <= 1; x++) for (int y = -1; y <= 1; y++) for (int z = -1; z <= 1; z++) {
				vec3 c = c0 + vec3(float(x), float(y), float(z));
				float d = length(o - c - vec3(hash(c), hash(c + 7.1), hash(c + 13.7)));
				if (d < d1) { d2 = d1; d1 = d; } else if (d < d2) d2 = d;
			}
			if (d2 - d1 < stripe.z) mat = int(stripe.w);
		}
		int kind = int(pm[who].z);
		vec3 qn = q + seed;
		bool dead = gore.x > 0.0;
		vec3 cp = p - chest; float cx = dot(cp, cross(chest_up, chest_front)); float cy = dot(cp, chest_up); float cz = dot(cp, chest_front);
		if (dead && torn > 0.0 && (mat == 0 || mat == 2)) {
			// 찢어진 옷 사이로 살이 보여요
			float hole = noise(qn * vec3(11.0, 7.0, 11.0) + 9.0) * 0.7 + noise(qn * 26.0) * 0.3;
			if (hole > 0.86 - torn * (mat == 0 ? 0.3 : 0.18)) mat = 1;
		}
		if (dead && mat == 4 && noise(qn * 17.0 + 4.0) > 0.72) mat = 1;      // 뭉텅뭉텅 빠진 머리카락
		vec3 col = tint[mat].rgb; float rough = tint[mat].a;
		// 옷 주름: 재질이 천이면 면을 울퉁불퉁하게
		if (rough > 0.5) {
			vec3 w = qn * vec3(9.0, 17.0, 9.0); float h0 = noise(w); float g = 0.05;
			vec3 gr = vec3(noise(w + vec3(g,0,0)) - h0, noise(w + vec3(0,g,0)) - h0, noise(w + vec3(0,0,g)) - h0) / g;
			n = normalize(n - gr * 0.42);
			col *= 0.82 + 0.36 * noise(qn * 13.0);
			col *= 0.9 + 0.2 * noise(qn * 45.0);
		} else col *= 0.93 + 0.14 * noise(qn * 30.0);
		bool wet = false;
		if (dead && mat == 1 && kind != 9) {
			// 비치는 핏줄과 멍
			float vein = abs(noise(qn * 15.0) - 0.5);
			col *= mix(0.74, 1.0, smoothstep(0.0, 0.09, vein));
			col = mix(col, col * vec3(0.62, 0.5, 0.62), smoothstep(0.55, 0.75, noise(qn * 7.0 + 5.0)));
			if (kind == 21) col = mix(col, vec3(0.5, 0.2, 0.16), 0.6);      // 곪은 혹
			if (kind == 8) col = mix(col, vec3(0.42, 0.44, 0.33), 0.35);
		}
		if (mat == 9 && kind == 20) { col = vec3(0.2, 0.035, 0.03) * (0.7 + 0.7 * noise(p * 40.0)); wet = true; }
		if (mat == 8 && kind == 22) col = vec3(0.66, 0.6, 0.47);
		if (dead && mat == 1 && kind == 9) {
			// 좀비의 얼굴: 움푹 꺼진 눈, 뜯긴 뺨, 크게 벌어진 입과 이빨
			vec3 f = q / head_k; f.y -= jaw / head_k; float front = smoothstep(0.0, 0.035, f.z);
			col *= 0.8;
			col *= 1.0 - 0.45 * front * smoothstep(0.03, 0.05, abs(f.x)) * smoothstep(0.03, 0.0, abs(f.y + 0.0));   // 꺼진 볼
			vec2 ep = vec2(abs(f.x) - 0.034, (f.y - 0.05) * 1.05);
			if (gore.z != 1.0) {
				float socket = smoothstep(0.034, 0.02, length(ep)) * front;
				col = mix(col, vec3(0.045, 0.02, 0.022), 0.95 * socket);
				if (length(ep) < 0.0135 && front > 0.5) { col = gore.z == 2.0 ? vec3(1.0, 0.42, 0.2) : vec3(1.0, 0.98, 0.8); wet = true; }
			} else col = mix(col, col * 0.55, smoothstep(0.03, 0.01, length(ep)) * front * 0.8);
			float drop = jaw / head_k;
			vec2 mp = vec2(f.x / (0.031 + 0.007 * gore.x), (f.y + 0.018 + drop * 0.55) / (0.02 + drop * 0.62));
			float ml = length(mp);
			float blot = smoothstep(1.9, 1.0, ml) * front * step(0.35, noise(qn * 34.0) + 0.25 * (1.9 - ml));
			col = mix(col, vec3(0.24, 0.03, 0.025), 0.9 * blot);
			if (ml < 1.0 && front > 0.4) {
				col = vec3(0.05, 0.008, 0.01);
				if (abs(mp.y) > 0.56 && fract(f.x * 78.0) > 0.28) col = vec3(0.72, 0.66, 0.48);
				wet = true;
			}
		} else if (mat == 1 && kind == 9) {
			// 얼굴: 눈가의 그늘, 코, 입
			vec3 f = q; float front = smoothstep(0.02, 0.06, f.z);
			float eye = smoothstep(0.026, 0.012, length(vec2(abs(f.x) - 0.033, (f.y - 0.052) * 1.3)));
			col *= 1.0 - 0.72 * eye * front;
			float mouth = smoothstep(0.034, 0.018, length(vec2(f.x, (f.y + 0.018) * 2.2)));
			col = mix(col, col * (blood.x > 0.0 ? 0.3 : 0.72), mouth * front * (blood.x > 0.0 ? 1.0 : 0.6));
		}
		if (blood.x > 0.0) {
			// 핏자국과 때
			float s1 = noise(qn * 8.0 + 3.1) * 0.65 + noise(qn * 21.0) * 0.35;
			float chest_b = (mat == 0 && kind == 1) ? 0.13 * smoothstep(-0.02, 0.06, n.z * 0.5 + 0.2) : 0.0;
			float hands = (kind == 7) ? 0.24 : 0.0;
			float b = smoothstep(0.70, 0.76, s1 + chest_b * blood.x + hands);
			if (dead && (mat == 0 || mat == 9 || mat == 1) && cz > 0.0 && kind != 9 && kind != 7) {
				// 입에서 가슴으로 흘러내린 피
				float bib = smoothstep(0.13, 0.03, abs(cx + 0.02 * sin(cy * 40.0))) * smoothstep(-0.2, 0.12, cy);
				b = max(b, step(0.62, bib * 0.75 + noise(vec3(cx * 40.0, cy * 9.0, seed)) * 0.45));
			}
			if (!wet) col *= 0.72 + 0.45 * noise(qn * 6.0);
			if (b > 0.5 && !wet) { col = vec3(0.17, 0.026, 0.022) * (0.7 + 0.6 * noise(qn * 30.0)); mat = 9; }
			if (gore.y > 0.0 && cz > 0.02 && kind != 7 && kind != 9 && (mat == 0 || mat == 1 || mat == 9)) {
				// 뜯겨 나간 살 사이로 드러난 갈비뼈
				float hole = length(vec2((cx - 0.045) / 0.095, (cy - 0.02) / 0.15)) + 0.5 * noise(vec3(cx, cy, seed) * 24.0) - 0.25;
				if (hole < gore.y) {
					float rib = smoothstep(0.25, 0.5, abs(fract((cy + cx * 0.5) * 21.0) - 0.5) * 2.0);
					col = mix(vec3(0.13, 0.015, 0.018), vec3(0.7, 0.62, 0.46), rib * smoothstep(gore.y, gore.y - 0.25, hole)); mat = 9; wet = true;
				}
			}
			if (gore.w > 0.0 && !wet) {
				// 불에 탄 몸: 새까맣게 그을리고, 갈라진 틈이 붉어요
				float crack = smoothstep(0.045, 0.0, abs(noise(qn * 12.0 + 2.0) - 0.5));
				col = mix(vec3(0.075, 0.066, 0.062) * (0.6 + 0.9 * noise(qn * 22.0)), vec3(0.5, 0.12, 0.07), crack * 0.85);
				col = mix(col, vec3(0.3, 0.12, 0.09), smoothstep(0.7, 0.8, noise(p * 13.0 + 8.0)) * 0.7);
				mat = 9;
			}
			if (wet && mat != 9) mat = 9;
		}
		// 바짓단과 신발의 흙먼지
		col = mix(col, col * vec3(0.66, 0.58, 0.48), 0.8 * smoothstep(dust, 0.0, p.y) * noise(p * 14.0 + 3.0));
		vec3 L = normalize(vec3(-0.62, 0.85, 0.5));
		float dif = max(dot(n, L), 0.0);
		// 자기 그림자
		float sh = 1.0; float st = 0.03;
		for (int i = 0; i < 18; i++) { float h = mapd(p + n * 0.01 + L * st); sh = min(sh, 9.0 * h / st); st += clamp(h, 0.015, 0.09); if (h < 0.001 || st > 0.9) break; }
		sh = clamp(sh, 0.0, 1.0);
		float ao = 0.0; float sc = 1.0;
		for (int i = 1; i < 5; i++) { float h = 0.02 + 0.03 * float(i); ao += (h - mapd(p + n * h)) * sc; sc *= 0.75; }
		ao = clamp(1.0 - 2.6 * ao, 0.25, 1.0);
		vec3 lit = vec3(1.18, 1.12, 1.0) * dif * sh + vec3(0.36, 0.4, 0.47) * ao * (0.65 + 0.35 * n.y) + vec3(0.12, 0.11, 0.1) * max(n.z, 0.0) * ao;
		COLOR = vec4(clamp(col * lit, 0.0, 1.0), float(mat + 1) / 16.0);     // 투명도 자리에 재질 번호를 적어요
	}
}
