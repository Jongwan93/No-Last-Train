shader_type canvas_item;
render_mode unshaded, blend_disabled;
// 창에 나오는 큰 사람 그림. 해부학 비율의 몸을 거리 함수로 조각하고, 옷을 한 벌씩 따로 구워요 (bake_figure.gd).
// 좌표: x = 화면 오른쪽, y = 위, z = 보는 사람 쪽. 단위는 미터이고 키는 1.78이에요.
uniform int layer = 0;          // 무엇을 구울지. 0 맨몸, 1 모형, 2 모형의 부위 번호, 10부터 옷 (bake_figure.gd의 LAYERS)
uniform bool alone = false;     // 옷만 따로 (칸에 넣을 그림)
uniform bool lady = false;      // 여자의 몸과 얼굴. 뼈대는 같고, 게임에서 조금 작게 그려요 (figure.gd)
uniform bool sheen = false;     // 머리카락의 윤기만. 게임에서 머리색 위에 덧그려요
uniform float yaw = 0.0;        // 옷만 구울 때 돌려 보는 각도
uniform float pitch = 0.0;
uniform vec2 cell = vec2(1.0, 1.92);   // 담는 넓이 (미터)
uniform vec2 mid = vec2(0.0, 0.93);    // 그 가운데
// 무기를 쥔 자세 (poses.gd가 계산해서 넣어요). 팔은 뼈마다 똑바로 선 몸의 자리로 되돌려서 재요
uniform bool posed = false;
uniform bool near_only = false;             // 무기보다 앞에 오는 손과 팔만
uniform vec4 bone[18];                  // 왼팔의 위팔, 아래팔, 손, 그다음 오른팔. 뼈마다 세 줄 (오른팔은 좌우를 뒤집은 다음에 곱해요)
uniform vec4 fist_l;                    // 쥔 것의 반지름, 검지를 폈는지, 손을 폈는지
uniform vec4 fist_r;
uniform vec3 twist;                     // 발, 가슴, 머리가 돌아간 각도
uniform vec4 stance;                    // 골반이 옆으로 빠진 만큼, 윗몸 기울기, 발 벌림, 앞뒤로 벌림
uniform vec4 stance2;                   // 앞무릎 굽힘, 고개 기울임, 숙임
uniform vec4 plane;                     // 무기가 놓인 면: 법선과 거리

float hash(vec3 p) { p = fract(p * 0.3183099 + 0.1); p *= 17.0; return fract(p.x * p.y * p.z * (p.x + p.y + p.z)); }
float noise(vec3 x) {
	vec3 i = floor(x); vec3 f = fract(x); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1,0,0)), f.x), mix(hash(i + vec3(0,1,0)), hash(i + vec3(1,1,0)), f.x), f.y),
		mix(mix(hash(i + vec3(0,0,1)), hash(i + vec3(1,0,1)), f.x), mix(hash(i + vec3(0,1,1)), hash(i + vec3(1,1,1)), f.x), f.y), f.z);
}
float smin(float a, float b, float k) { float h = max(k - abs(a - b), 0.0) / k; return min(a, b) - h * h * k * 0.25; }
float smax(float a, float b, float k) { return -smin(-a, -b, k); }
float ell(vec3 p, vec3 r) { float a = length(p / r); float b = length(p / (r * r)); return a * (a - 1.0) / max(b, 0.0001); }
float cone(vec3 p, vec3 a, vec3 b, float r1, float r2) {
	vec3 ba = b - a; float h = clamp(dot(p - a, ba) / dot(ba, ba), 0.0, 1.0);
	return length(p - a - ba * h) - mix(r1, r2, h);
}
float rbox(vec3 p, vec3 h, float r) { vec3 d = abs(p) - h + r; return length(max(d, 0.0)) + min(max(d.x, max(d.y, d.z)), 0.0) - r; }
vec2 rot(vec2 v, float a) { float s = sin(a); float c = cos(a); return vec2(c * v.x - s * v.y, s * v.x + c * v.y); }
vec3 mirror(vec3 p) { p.x = abs(p.x); return p; }
// 여자의 몸매: 허리는 들어가고 골반은 조금 넓어요. 옷도 같이 따라가요
vec3 shape(vec3 p) {
	if (layer == 1 || layer == 2) return p;                      // 모형은 그대로
	float big = mix(1.0, lady ? 0.905 : 0.945, smoothstep(1.500, 1.590, p.y)); p = vec3(0.0, 1.545, -0.012) + (p - vec3(0.0, 1.545, -0.012)) * big;      // 머리는 조금 크게
	if (!lady) return p;
	float x = abs(p.x); p.x += sign(p.x) * 0.0170 * smoothstep(0.05, 0.15, x) * smoothstep(1.14, 1.36, p.y) * (1.0 - smoothstep(1.46, 1.54, p.y));      // 좁은 어깨
	x = abs(p.x); float only = smoothstep(0.0, 0.10, x) * (1.0 - smoothstep(0.165, 0.205, x)); float a = (p.y - 1.135) * 10.5; float b = (p.y - 0.915) * 12.0;
	p.x += sign(p.x) * only * (0.0190 * exp(-a * a) - 0.0070 * exp(-b * b)); return p;
}

// ---------------------------------------------------------------- 몸

const vec3 SHOULDER = vec3(0.186, 1.418, -0.012);
const vec3 ELBOW = vec3(0.250, 1.140, -0.018);
const vec3 WRIST = vec3(0.304, 0.905, 0.030);
const vec3 HIP = vec3(0.086, 0.940, 0.0);
const vec3 KNEE = vec3(0.103, 0.505, 0.012);
const vec3 ANKLE = vec3(0.118, 0.088, -0.022);

float palm(vec3 p, float fat) {
	// 손목에서 손끝 쪽이 아래(-y), 손등이 바깥(+x)이에요
	vec3 q = p - WRIST; q.xy = rot(q.xy, -0.17); q.yz = rot(q.yz, 0.10); q.xz = rot(q.xz, 0.55);
	float d = ell(q - vec3(0.0, -0.045, 0.0), vec3(0.021, 0.052, 0.040) + fat);
	d = smin(d, cone(q, vec3(0.0, 0.01, 0.0), vec3(0.0, -0.05, 0.0), 0.025 + fat, 0.024 + fat), 0.02);
	for (int i = 0; i < 4; i++) {
		float f = float(i); float z = 0.028 - f * 0.0185; float len = i == 1 ? 1.08 : (i == 3 ? 0.78 : 1.0);
		vec3 a = vec3(0.004, -0.083 + 0.004 * abs(f - 1.0), z); vec3 b = a + vec3(-0.007, -0.040 * len, z * 0.10); vec3 c = b + vec3(-0.019, -0.026 * len, 0.0); vec3 e = c + vec3(-0.017, -0.014 * len, 0.0);
		float g = cone(q, a, b, 0.0098 + fat, 0.0088 + fat); g = smin(g, cone(q, b, c, 0.0088 + fat, 0.0080 + fat), 0.004); g = smin(g, cone(q, c, e, 0.0080 + fat, 0.0070 + fat), 0.004);
		d = smin(d, g, 0.008);
	}
	vec3 t0 = vec3(-0.008, -0.022, 0.030); vec3 t1 = vec3(-0.016, -0.060, 0.050); vec3 t2 = vec3(-0.022, -0.092, 0.052);
	float th = smin(cone(q, t0, t1, 0.0155 + fat, 0.0115 + fat), cone(q, t1, t2, 0.0112 + fat, 0.0088 + fat), 0.006);
	return smin(d, th, 0.016);
}
float hand(vec3 p, float fat) { return posed ? 1000.0 : palm(p, fat); }      // 자세를 잡은 손은 one이 따로 그려요
float arm(vec3 p) {
	float d = cone(p, SHOULDER, ELBOW, 0.047, lady ? 0.0315 : 0.035);
	d = smin(d, ell(p - vec3(0.198, 1.395, -0.008), vec3(0.050, 0.085, 0.054)), 0.035);         // 어깨 세모근
	d = smin(d, ell((p - vec3(0.216, 1.275, 0.014)), vec3(0.039, 0.082, 0.040)), 0.03);         // 위팔 두갈래근
	d = smin(d, ell((p - vec3(0.232, 1.275, -0.030)), vec3(0.038, 0.095, 0.036)), 0.03);
	float f = cone(p, ELBOW, WRIST, lady ? 0.0315 : 0.035, 0.0235);
	vec3 q = p - vec3(0.268, 1.078, -0.002); q.xy = rot(q.xy, -0.23);
	f = smin(f, ell(q, lady ? vec3(0.0290, 0.090, 0.0290) : vec3(0.0375, 0.092, 0.0350)), 0.035);
	return smin(d, f, lady ? 0.006 : 0.018);
}
float torso(vec3 p) {
	float d = ell(p - vec3(0.0, 1.275, -0.008), vec3(0.150, 0.185, 0.108));
	d = smin(d, ell(p - vec3(0.0, 1.405, -0.022), vec3(0.150, 0.075, 0.072)), 0.06);
	d = smin(d, ell(p - vec3(0.0, 1.090, 0.000), vec3(0.128, 0.165, 0.090)), 0.05);
	d = smin(d, ell(p - vec3(0.0, 0.950, -0.006), vec3(0.158, 0.105, 0.100)), 0.07);
	d = smin(d, cone(p, vec3(0.118, 1.345, -0.035), vec3(0.096, 1.150, -0.030), 0.052, 0.040), 0.05);   // 등 옆
	if (lady) { d = smin(d, ell(p - vec3(0.064, 1.296, 0.052), vec3(0.060, 0.058, 0.044)), 0.050); d = smin(d, cone(p, vec3(0.012, 1.445, 0.036), vec3(0.150, 1.458, -0.006), 0.0095, 0.0105), 0.020); return smin(d, cone(p, vec3(0.018, 1.540, -0.038), vec3(0.150, 1.446, -0.030), 0.020, 0.026), 0.05); }
	vec3 q = p - vec3(0.076, 1.336, 0.050); q.xy = rot(q.xy, 0.16);
	d = smin(d, rbox(q, vec3(0.074, 0.052, 0.030), 0.029), 0.055);                                             // 가슴근육
	for (int i = 0; i < 3; i++) d = smin(d, ell(p - vec3(0.030, 1.195 - 0.058 * float(i), 0.074 - 0.004 * float(i)), vec3(0.034, 0.033, 0.019)), 0.026);
	d = smin(d, ell(p - vec3(0.108, 1.055, 0.015), vec3(0.036, 0.085, 0.062)), 0.03);                   // 옆구리
	d = smin(d, cone(p, vec3(0.012, 1.445, 0.040), vec3(0.150, 1.462, -0.004), 0.0105, 0.0120), 0.020);   // 빗장뼈
	d = smin(d, cone(p, vec3(0.020, 1.545, -0.040), vec3(0.158, 1.448, -0.030), 0.030, 0.028), 0.05);     // 승모근
	d = smax(d, -ell(p - vec3(0.0, 1.052, 0.099), vec3(0.006, 0.010, 0.012)), 0.008);
	return d;
}
float neck(vec3 p) {
	float f = lady ? 1.0 : 0.0;
	float d = cone(p, vec3(0.0, 1.450, -0.028), vec3(0.0, 1.610, -0.012), mix(0.055, 0.047, f), mix(0.0495, 0.0415, f));
	d = smin(d, cone(p, vec3(mix(0.050, 0.042, f), 1.590, -0.014), vec3(0.014, 1.455, mix(0.032, 0.022, f)), mix(0.011, 0.0065, f), 0.008), 0.024);
	return lady ? d : smin(d, ell(p - vec3(0.0, 1.527, 0.033), vec3(0.009, 0.014, 0.009)), 0.018);
}
const vec3 EYE = vec3(0.0326, 1.6685, 0.0650);
// 눈꺼풀이 벌어진 틈. 0보다 작으면 눈동자가 보여요. 위는 둥글게, 아래는 완만하게
float gap(vec3 e) {
	float y = e.y - 0.075 * e.x; float up = (lady ? 0.0106 : 0.0085) - (lady ? 31.0 : 25.0) * e.x * e.x; float low = -0.0068 + 14.0 * e.x * e.x;
	return max(y - up, low - y);
}
float head(vec3 p, bool plain) {
	p.x = sqrt(p.x * p.x + 0.0000016); float f = lady && !plain ? 1.0 : 0.0;      // 얼굴 한가운데에 금이 보이지 않게
	float d = ell(p - vec3(0.0, 1.697, -0.012), vec3(0.0735, 0.088, 0.095));
	d = smin(d, ell(p - vec3(0.0, mix(1.638, 1.642, f), 0.021), vec3(mix(0.0555, 0.0520, f), mix(0.083, 0.078, f), 0.067)), 0.040);
	d = smin(d, cone(p, vec3(mix(0.0450, 0.0400, f), mix(1.613, 1.624, f), 0.002), vec3(mix(0.0135, 0.0080, f), mix(1.5640, 1.5690, f), 0.060), mix(0.0135, 0.0115, f), mix(0.0130, 0.0110, f)), mix(0.026, 0.034, f));     // 턱선
	d = smin(d, ell(p - vec3(0.0, mix(1.5635, 1.5690, f), mix(0.0670, 0.0640, f)), vec3(mix(0.0175, 0.0120, f), 0.0125, 0.0165)), 0.020);
	d = smin(d, ell(p - vec3(0.0445, 1.6480, 0.0485), vec3(0.0180, 0.0140, 0.0205)), 0.032);                    // 광대
	d = smin(d, ell(p - vec3(0.0350, mix(1.6120, 1.6160, f), 0.0430), vec3(0.0190, 0.0270, 0.0240)), 0.030);     // 볼살
	if (plain) {
		d = smin(d, cone(p, vec3(0.0, 1.668, 0.082), vec3(0.0, 1.638, 0.098), 0.008, 0.011), 0.020);
		d = smax(d, -ell(p - vec3(0.034, 1.668, 0.110), vec3(0.027, 0.016, 0.026)), 0.030);
	} else {
		if (!lady) d = smin(d, cone(p, vec3(0.012, 1.6900, 0.0770), vec3(0.049, 1.6915, 0.0570), 0.0072, 0.0068), 0.016);     // 눈썹뼈
		d = smax(d, -ell(p - vec3(0.0330, 1.6695, 0.1000), vec3(0.0245, 0.0165, 0.0205)), 0.016);
		d = smin(d, cone(p, vec3(0.0, 1.6790, 0.0780), vec3(0.0, mix(1.6405, 1.6425, f), mix(0.1015, 0.0985, f)), mix(0.0052, 0.0042, f), mix(0.0066, 0.0054, f)), 0.011);        // 코
		d = smin(d, ell(p - vec3(mix(0.0078, 0.0064, f), mix(1.6365, 1.6390, f), 0.0895), vec3(mix(0.0060, 0.0048, f), 0.0052, 0.0080)), 0.008);
		d = smax(d, -ell(p - vec3(0.0050, mix(1.6305, 1.6335, f), 0.0970), vec3(0.0026, 0.0019, 0.0046)), 0.003);
		vec3 e = p - EYE; vec3 r = vec3(0.0190, 0.0166, 0.0158);
		d = min(d, ell(e, r - 0.0014));                                                                          // 눈알
		d = smin(d, smax(ell(e, r + vec3(0.0010, 0.0008, 0.0006)), -gap(e), 0.0012), 0.005);                    // 눈꺼풀
		d = smin(d, ell(p - vec3(0.0, 1.6080, 0.0770), vec3(0.0250, 0.0140, 0.0122)), 0.020);
		d = smin(d, ell(p - vec3(0.0052, mix(1.6050, 1.6060, f), 0.0895), vec3(mix(0.0135, 0.0125, f), mix(0.0040, 0.0044, f), 0.0056)), 0.005);                // 입술
		d = smin(d, ell(p - vec3(0.0, mix(1.5958, 1.5965, f), 0.0885), vec3(mix(0.0160, 0.0145, f), mix(0.0050, 0.0060, f), 0.0066)), 0.006);
		d = smax(d, -ell(p - vec3(0.0, 1.6006 + 8.5 * p.x * p.x, 0.0962), vec3(0.0195, 0.0008, 0.0056)), 0.0025);
	}
	vec3 q = p - vec3(0.0745, 1.6570, -0.014); q.xy = rot(q.xy, 0.10); q.xz = rot(q.xz, -0.38);
	float ear = ell(q, vec3(0.0085, 0.0285, 0.0175)); ear = smax(ear, -ell(q - vec3(0.008, 0.002, 0.004), vec3(0.0065, 0.0175, 0.0095)), 0.006);
	return smin(d, ear, 0.008);
}
float leg(vec3 p) {
	float d = cone(p, HIP, KNEE, 0.086, 0.050);
	d = smin(d, ell(p - vec3(0.118, 0.745, 0.012), vec3(0.058, 0.175, 0.072)), 0.04);
	d = smin(d, ell(p - vec3(0.062, 0.810, 0.000), vec3(0.052, 0.105, 0.070)), 0.04);
	d = smin(d, ell(p - vec3(0.076, 0.572, 0.030), vec3(0.030, 0.058, 0.034)), 0.025);
	d = smin(d, ell(p - vec3(0.132, 0.592, 0.028), vec3(0.028, 0.062, 0.034)), 0.025);
	d = smin(d, ell(p - vec3(0.104, 0.500, 0.050), vec3(0.025, 0.030, 0.018)), 0.016);                         // 무릎뼈
	d = smin(d, ell(p - vec3(0.105, 0.445, 0.044), vec3(0.016, 0.022, 0.016)), 0.018);
	float s = cone(p, KNEE, ANKLE, 0.046, 0.0315);
	s = smin(s, ell(p - vec3(0.128, 0.352, -0.026), vec3(0.036, 0.108, 0.046)), 0.03);
	s = smin(s, ell(p - vec3(0.090, 0.340, -0.024), vec3(0.036, 0.100, 0.046)), 0.03);
	s = smin(s, ell(p - vec3(0.144, 0.086, -0.026), vec3(0.012, 0.016, 0.014)), 0.014);
	s = smin(s, ell(p - vec3(0.092, 0.096, -0.020), vec3(0.012, 0.016, 0.014)), 0.014);
	return smin(d, s, 0.03);
}
float foot(vec3 p) {
	vec3 q = p - vec3(0.118, 0.0, -0.030); q.xz = rot(q.xz, 0.20);
	float d = cone(q, vec3(0.0, 0.085, 0.005), vec3(0.004, 0.034, 0.120), 0.034, 0.024);
	d = smin(d, ell(q - vec3(0.0, 0.030, -0.018), vec3(0.030, 0.032, 0.040)), 0.03);
	d = smin(d, ell(q - vec3(0.004, 0.022, 0.120), vec3(0.044, 0.021, 0.046)), 0.03);
	for (int i = 0; i < 5; i++) {
		float f = float(i); float x = -0.028 + f * 0.0165 + (i == 0 ? -0.003 : 0.0); float r = i == 0 ? 0.0135 : 0.0094 - f * 0.0006;
		d = smin(d, cone(q, vec3(x * 0.9, 0.018, 0.140), vec3(x, 0.012, 0.176 - f * 0.0085), r, r), 0.007);
	}
	return smax(d, -q.y, 0.004);
}
float nude(vec3 p, bool plain) {
	p = mirror(p);
	float d = 1e3;
	if (p.y > 1.38) d = min(d, head(p, plain));
	d = smin(d, neck(p), 0.018);
	float t = torso(p);
	if (p.y < 1.15) {
		float l = leg(p); t = smin(t, l, 0.035);
		if (p.y < 0.30) t = smin(t, foot(p), 0.022);
		t = smin(t, ell(p - vec3(0.0, 0.880, 0.020), vec3(0.050, 0.050, 0.050)), 0.05);
	}
	d = smin(d, t, 0.03);
	float a = arm(p);
	d = smin(d, a, mix(0.004, 0.028, smoothstep(1.16, 1.34, p.y)));
	if (p.y < 1.05) d = smin(d, hand(p, 0.0), 0.014);
	return d;
}

// ---------------------------------------------------------------- 부위 (body.gd의 PARTS)

// 0 머리 1 목 2 가슴 3 배 4 팔 5 손 6 허벅지 7 정강이 8 발. 오른쪽 화면은 +16. cut = 가장 가까운 경계까지의 거리
int part_of(vec3 w, out float cut) {
	vec3 p = mirror(w); int side = w.x > 0.0 ? 16 : 0;
	float ha = p.y - (1.603 - 0.55 * p.z); float ne = p.y - (1.480 + 0.10 * p.x + 0.2 * max(p.z, -0.02));
	float ar = (p.x - (p.y > 1.31 ? 0.150 + 0.06 * (p.y - 1.31) : 0.150 + 0.26 * (1.31 - p.y))) * 0.97;
	if (ar > 0.0 && p.y < 1.55) {
		float wr = p.y - 0.898 - 0.25 * (p.x - 0.304);
		cut = p.y > 1.25 ? min(ar, abs(wr)) : abs(wr); return (wr > 0.0 ? 4 : 5) + side;
	}
	if (ha > 0.0) { cut = ha; return 0; }
	if (ne > 0.0 && p.x < 0.12) { cut = min(-ha, ne); return 1; }
	float be = p.y - (1.158 + 0.10 * p.x); float th = p.y - (0.832 + 0.68 * p.x);
	if (be > 0.0) { cut = min(-ne, be); if (p.y > 1.25) cut = min(cut, -ar); return 2; }
	if (th > 0.0) { cut = min(-be, th * 0.83); return 3; }
	float kn = p.y - 0.478; float an = p.y - 0.098 - 0.15 * p.z;
	if (kn > 0.0) { cut = min(-th * 0.83, kn); return 6 + side; }
	if (an > 0.0) { cut = min(-kn, an); return 7 + side; }
	cut = -an; return 8 + side;
}
// ---------------------------------------------------------------- 옷

float crease(vec3 p, vec3 k) {      // 옷 주름: 휘어진 골
	vec3 w = p * k; w += 1.6 * vec3(noise(p * 9.0), noise(p * 9.0 + 7.0), noise(p * 9.0 + 13.0));
	return abs(noise(w) - 0.5) * 2.0 - 0.4;
}
// 천이 당기고 처지며 생기는 길쭉한 주름: 날 선 마루와 완만한 골. k = 결의 방향으로 늘인 크기
float fold(vec3 p, vec3 k) {
	vec3 w = p * k; w += 0.55 * vec3(noise(p * 6.0), noise(p * 6.0 + 7.0), noise(p * 6.0 + 13.0));
	float a = 1.0 - abs(noise(w) * 2.0 - 1.0); float b = 1.0 - abs(noise(w * 1.9 + 5.0) * 2.0 - 1.0); return a * a * 0.72 + b * b * 0.28 - 0.42;
}
// 몸통: 겨드랑이에서 배로 비스듬히 당기고, 아랫단에서는 세로로 처져요
float drape(vec3 w, float hem) {
	vec3 p = mirror(w); vec3 q = p; q.xy = rot(q.xy, -0.75);
	float pull = exp(-dot((p.xy - vec2(0.145, 1.255)) * vec2(8.0, 7.0), (p.xy - vec2(0.145, 1.255)) * vec2(8.0, 7.0)));
	float sag = smoothstep(1.16, hem + 0.02, p.y); vec3 s = w; s.xy = rot(s.xy, w.x * 1.3);
	return 0.72 * pull * fold(q + step(0.0, w.x) * 3.0, vec3(5.0, 30.0, 9.0)) + 0.85 * sag * fold(s, vec3(21.0, 4.5, 14.0)) + 0.35 * (1.0 - pull) * (1.0 - sag) * fold(w, vec3(9.0, 11.0, 9.0));
}
// 소매: 팔꿈치 안쪽에 몰리는 가로 주름과, 소매를 따라 비틀리는 긴 주름
float bunch(vec3 w) {
	vec3 p = mirror(w); float e = (p.y - 1.135) * 11.0; float at = exp(-e * e); float t = atan(p.z + 0.012, p.x - 0.262);
	float ring = fold(vec3(t * 0.10 + step(0.0, w.x), p.y + 0.022 * sin(t * 2.0 + 1.0), 0.0), vec3(8.0, 36.0, 1.0)); float low = smoothstep(1.02, 0.94, p.y);
	return ring * (0.30 + 1.05 * at + 0.70 * low) + 0.40 * fold(vec3(t * 0.16 + p.y * 0.55, p.y * 0.5, step(0.0, w.x)), vec3(16.0, 7.0, 3.0));
}
float fuzz(vec3 p) { p.xy = rot(p.xy, 0.6); p.yz = rot(p.yz, 0.7); return noise(p * 82.0) * 0.55 + noise(p.zxy * 141.0 + 3.0) * 0.45; }
float tube(vec3 p, float y0, float y1, vec2 r0, vec2 r1) {      // 아래 y0에서 위 y1까지 납작한 통
	float h = clamp((p.y - y0) / (y1 - y0), 0.0, 1.0); vec2 r = mix(r0, r1, h);
	return (length(p.xz / r) - 1.0) * min(r.x, r.y) * 0.85;
}
float trunk(vec3 p, float g, float hem, vec2 low) {             // 몸통을 감싸는 옷. 가슴에서 옷단까지 곧게 떨어져요
	float d = torso(p) - g;
	d = smin(d, smax(tube(p, hem, 1.34, low, vec2(0.162, 0.114) + g), p.y - 1.37, 0.05), 0.07);
	d = smax(d, hem - p.y, 0.010);
	return d;
}
float sleeve(vec3 p, float a, float b, float c, float end) {    // end = 이 높이에서 끝나요
	float d = cone(p, SHOULDER + vec3(0.004, 0.0, 0.0), ELBOW, 0.050 + a, 0.040 + b);
	d = smin(d, arm(p) - min(a, 0.012), 0.012);
	d = smin(d, cone(p, ELBOW, WRIST, 0.040 + b, 0.027 + c), 0.02);
	return smax(d, end - p.y + 0.22 * (p.x - 0.25), 0.006);
}
float collar(vec3 p, float d, vec3 r) { return smax(d, -ell(p - vec3(0.0, 1.520, 0.022), r), 0.007); }
float pant(vec3 p, float a, float b, float c, float end) {
	float d = cone(p, HIP + vec3(0.0, 0.0, -0.004), KNEE, 0.090 + a, 0.056 + b);
	d = smin(d, ell(p - vec3(0.116, 0.760, 0.008), vec3(0.060, 0.170, 0.076) + a), 0.05);
	d = smin(d, cone(p, KNEE, ANKLE, 0.056 + b, 0.040 + c), 0.03);
	d = smin(d, torso(p) - 0.010 - a * 0.5, 0.05); d = smin(d, leg(p) - 0.0065, 0.012); d = smin(d, ell(p - vec3(0.0, 0.880, 0.020), vec3(0.058, 0.058, 0.060)), 0.05);
	d = smax(d, p.y - 0.995, 0.006);
	return smax(d, end - p.y, 0.006);
}
vec3 shoe(vec3 p) { vec3 q = p - vec3(0.118, 0.0, -0.030); q.xz = rot(q.xz, 0.20); return q; }
float upper(vec3 q, float g) {
	float d = ell(q - vec3(0.002, 0.044, 0.115), vec3(0.043, 0.031, 0.074) + g);
	d = smin(d, ell(q - vec3(0.0, 0.056, -0.012), vec3(0.037, 0.056, 0.050) + g), 0.04);
	d = smin(d, cone(q, vec3(0.0, 0.110, 0.012), vec3(0.002, 0.052, 0.100), 0.036 + g, 0.030 + g), 0.03);
	return smax(d, 0.012 - q.y, 0.004);
}
float sole(vec3 q, float w, float tall) {
	float x = q.x - 0.002 * step(0.05, q.z); float z = q.z - 0.055;
	float half_w = mix(0.036, 0.047, smoothstep(-0.06, 0.05, z)) + w;
	vec2 e = vec2(abs(x) - half_w + 0.035, abs(z) - 0.140 - w + 0.035);
	float o = length(max(e, 0.0)) + min(max(e.x, e.y), 0.0) - 0.035;
	return smax(o, abs(q.y - tall) - tall, 0.004);
}
float strap_x(float y) { return 0.088 + 0.030 * smoothstep(1.46, 1.28, y) + 0.075 * smoothstep(1.27, 1.09, y); }
float skull(vec3 p, float g) { return ell(p - vec3(0.0, 1.700, -0.012), vec3(0.077, 0.090, 0.098) + g); }

// ---------------------------------------------------------------- 머리카락 (80부터). 휘어진 리본 같은 가닥을 머리통 위로 빗어 내려요
// dir = 머릿결이 흐르는 쪽, t = 뿌리 0에서 끝 1, u = 가닥의 옆으로 어디쯤
struct Mane { float d; vec3 dir; float t; float seed; float u; };
const vec3 POLL = vec3(0.0, 1.700, -0.012);
bool hairy() { return layer >= 80 && layer < 100; }

// 머리통 위의 한 점. az = 0이 이마, 90이 화면 오른쪽 귀, el = 90이 정수리
vec3 on(float az, float el, float off) {
	az = radians(az); el = radians(el); return POLL + vec3(sin(az) * cos(el), sin(el), cos(az) * cos(el)) * (vec3(0.0765, 0.0905, 0.0975) + off * vec3(0.72, 1.30, 1.0));
}
void tress(vec3 p, vec3 a, vec3 b, vec3 c, float r0, float r1, float seed, inout Mane m) {
	b += vec3(0.0006, 0.0004, 0.0005); vec3 o = (a + 2.0 * b + c) * 0.25; float far = length(p - o) - max(length(a - o), max(length(c - o), length(b - o))) - r0; if (far * 0.62 > m.d + 0.004) return;
	vec3 e = b - a; vec3 f = a - 2.0 * b + c; vec3 g = e * 2.0; vec3 h = a - p; float kk = 1.0 / dot(f, f); float kx = kk * dot(e, f); float ky = kk * (2.0 * dot(e, e) + dot(h, f)) / 3.0; float kz = kk * dot(h, e);
	float P = ky - kx * kx; float q = kx * (2.0 * kx * kx - 3.0 * ky) + kz; float D = q * q + 4.0 * P * P * P; float t;
	if (D >= 0.0) { D = sqrt(D); vec2 x = (vec2(D, -D) - q) * 0.5; vec2 y = sign(x) * pow(abs(x), vec2(1.0 / 3.0)); t = clamp(y.x + y.y - kx, 0.0, 1.0); }
	else {
		float z = sqrt(-P); float v = acos(clamp(q / (P * z * 2.0), -1.0, 1.0)) / 3.0; float M = cos(v); float n = sin(v) * 1.7320508; vec2 s = clamp(vec2(M + M, -n - M) * z - kx, 0.0, 1.0);
		vec3 i = h + (g + f * s.x) * s.x; vec3 j = h + (g + f * s.y) * s.y; t = dot(i, i) < dot(j, j) ? s.x : s.y;
	}
	vec3 at = a + (g + f * t) * t; vec3 T = normalize(g + 2.0 * f * t); vec3 N = at - vec3(0.0, min(at.y, 1.690), -0.012); N = normalize(N - T * dot(N, T)); vec3 B = cross(T, N);
	vec3 v = p - at; float r = mix(r0, r1, smoothstep(0.50, 1.0, t)) * (0.60 + 0.40 * smoothstep(0.0, 0.22, t)); float u = dot(v, B); float d = length(vec3(u, dot(v, N) * 1.75, dot(v, T))) - r;
	d += r * 0.20 * (noise(vec3(u / r * 2.6 + seed * 17.0, t * 1.3, seed * 7.0)) - 0.5) + r * 0.07 * (noise(vec3(u / r * 8.0 + seed * 31.0, t * 2.0, seed * 3.0)) - 0.5); d *= d > 0.0 ? 0.62 : 0.80;
	if (d < m.d) { m.dir = T; m.t = t; m.seed = seed; m.u = u / r; }
	m.d = smin(m.d, d, 0.0026);
}
// 머리통을 따라 빗은 가닥: (방향, 높이, 뜬 정도)에서 (방향, 높이, 뜬 정도)로. lift = 가운데가 부푼 정도
void comb(vec3 p, vec3 a, vec3 c, float lift, float r0, float r1, float seed, inout Mane m) {
	vec3 A = on(a.x, a.y, a.z + 0.005 * smoothstep(55.0, 88.0, a.y)); vec3 C = on(c.x, c.y, c.z); lift -= 0.15 * max(length(A - C) - 0.085, 0.0);      // 많이 도는 가닥은 네모나게 부풀지 않게
	vec3 M = on((a.x + c.x) * 0.5, (a.y + c.y) * 0.5, (a.z + c.z) * 0.5 + lift); tress(p, A, 2.0 * M - 0.5 * (A + C), C, r0, r1, seed, m);
}
void base(float d, vec3 dir, float u, inout Mane m) { if (d < m.d) { m.dir = dir; m.t = 0.15; m.seed = 0.37; m.u = u; } m.d = smin(m.d, d, 0.004); }
float rnd(float i, float k) { return hash(vec3(i * 1.37, k * 2.11, 4.7)); }
// 밑머리: 이마의 머리선은 둥글고 귀는 드러나요. hi = 머리선을 올리는 정도, low = 목덜미
float cap(vec3 p, float off, float hi, float low) {
	float d = skull(p, off); d = smax(d, -ell(p - vec3(0.0, 1.640, 0.105), vec3(0.0740, 0.0840 + hi + 0.0025 * noise(vec3(p.x * 200.0, 3.0, 1.0)), 0.084)), 0.003);
	d = smax(d, low - p.y + 0.30 * min(p.z + 0.03, 0.0) + 1.50 * max(p.z - 0.004, 0.0), 0.006); return smax(d, -ell(p - vec3(0.086, 1.655, 0.000), vec3(0.018, 0.033, 0.021)), 0.004);
}
// 귀 뒤와 목덜미로 내려오는 천 같은 속머리. 그 위에 가닥을 얹어요
float veil(vec3 p, float low, float flare, float curl, float front) {
	float fall = clamp((1.690 - p.y) / 0.25, 0.0, 1.0); vec2 r = vec2(0.087 + flare * fall, 0.096) - curl * vec2(0.016, 0.014) * smoothstep(low + 0.050, low, p.y);
	float d = (length(vec2(p.x / r.x, (p.z + 0.020 + 0.030 * fall) / r.y)) - 1.0) * 0.088; d = smax(d, max(low + 0.016 * noise(vec3(p.x * 130.0, 1.0, p.z * 90.0)) - p.y, p.y - 1.725), 0.008); return smax(d, p.z - front + 0.35 * max(1.690 - p.y, 0.0), 0.008);
}
// 뒤로 넘긴 머리의 뿌리를 둥근 이마 선에서 잘라요
void brow(vec3 p, float hi, inout Mane m) { m.d = smax(m.d, -ell(p - vec3(0.0, 1.640, 0.108), vec3(0.0735, 0.0850 + hi + 0.0030 * noise(vec3(p.x * 240.0, 3.0, 1.0)), 0.092)), 0.006); }
Mane mane(vec3 w) {
	Mane m; m.d = 1000.0; m.dir = vec3(0.0, -1.0, 0.0); m.t = 0.0; m.seed = 0.0; m.u = 0.0;
	bool long_ = layer >= 90 && layer != 93 && layer != 94; float bottom = long_ ? 1.27 : (layer == 93 ? 1.44 : (layer >= 86 && layer < 90 ? 1.48 : 1.56));
	if (w.y < bottom - 0.02 || w.y > 1.92) { m.d = 0.12; if (w.y < bottom) m.d = max(0.018, bottom - w.y); else m.d = max(0.03, w.y - 1.89); return m; }
	float reach = length(vec3(w.x, max(w.y - 1.70, 0.0) + min(w.y - bottom, 0.0), w.z)) - 0.215; if (reach > 0.02) { m.d = reach; return m; }
	vec3 p = mirror(w); vec3 down = normalize(cross(cross(w - POLL, vec3(0.0, 1.0, 0.001)), w - POLL) * -1.0); float ring = atan(w.x, w.z + 0.012) * 14.0; vec3 back = normalize(vec3(w.x * 0.2, 0.25, -1.0));

	if (layer == 80) {                                                   // 바짝 민 머리
		base(cap(p, 0.0030, 0.010, 1.630), down, ring, m); m.d -= 0.0012 * noise(w * 900.0);
	} else if (layer == 81) {                                            // 앞머리를 짧게 내린 머리
		base(cap(p, 0.0070, 0.012, 1.632), down, ring, m);
		for (int i = 0; i < 30; i++) {
			float f = float(i) / 29.0; float j = rnd(float(i), 1.0); float az = mix(-165.0, 165.0, f); float front = smoothstep(75.0, 50.0, abs(az));
			comb(w, vec3(az * 0.6 + 16.0, 78.0, 0.007), vec3(az - 8.0 * front + 8.0 * (j - 0.5), mix(14.0, 7.0, front) + 9.0 * j, mix(0.007, 0.011, front) + 0.003 * j), 0.006, 0.0140, 0.0054, j, m);
		}
		for (int i = 0; i < 17; i++) { float f = float(i) / 16.0; float j = rnd(float(i), 2.0); float az = mix(-105.0, 105.0, f); comb(w, vec3(az * 0.4 + 20.0, 83.0, 0.011), vec3(az - 10.0 * j, 19.0 + 17.0 * j, 0.016 + 0.004 * j), 0.007, 0.0135, 0.0026, j, m); }
	} else if (layer == 82) {                                            // 쉼표 머리: 한쪽 가르마에서 이마로 흘러내려 끝이 말려요
		base(cap(p, 0.0065, 0.016, 1.632), down, ring, m);
		for (int i = 0; i < 9; i++) {                                    // 이마를 비껴 내려오는 앞머리
			float f = float(i) / 8.0; float j = rnd(float(i), 3.0); vec3 a = on(-26.0 - 4.0 * f, mix(31.0, 62.0, f), 0.007); vec3 b = on(mix(-6.0, 26.0, f), mix(46.0, 52.0, f), 0.030); vec3 c = on(mix(24.0, 66.0, f) + 4.0 * j, mix(5.0, -2.0, f) + 3.0 * j, 0.018);
			tress(w, a, b, c, 0.0150, 0.0085, j, m); vec3 dir = normalize(c - b); tress(w, c - dir * 0.006, c + dir * 0.016, on(mix(15.0, 56.0, f) + 5.0 * j, mix(-11.0, -15.0, f) + 4.0 * j, 0.011), 0.0100, 0.0010, j, m);
		}
		for (int i = 0; i < 9; i++) { float f = float(i) / 8.0; float j = rnd(float(i), 33.0); comb(w, vec3(-30.0, mix(62.0, 86.0, f), 0.009), vec3(mix(74.0, 150.0, f), 2.0 + 9.0 * j, 0.010), 0.011, 0.0145, 0.0034, j, m); }
		for (int i = 0; i < 12; i++) { float f = float(i) / 11.0; float j = rnd(float(i), 4.0); comb(w, vec3(-31.0, mix(33.0, 86.0, f), 0.006), vec3(mix(-58.0, -172.0, f), 5.0 + 9.0 * j, 0.007), 0.008, 0.0135, 0.0030, j, m); }
	} else if (layer == 83) {                                            // 앞머리를 세워 뒤로 넘긴 머리
		base(cap(p, 0.0055, 0.020, 1.632), back, w.x * 190.0, m);
		for (int i = 0; i < 17; i++) {                                   // 이마에서 솟았다가 옆뒤로 넘어가요
			float f = float(i) / 16.0; float j = rnd(float(i), 6.0); float az = mix(-54.0, 50.0, f); float mid_ = 1.0 - pow(abs(f * 2.0 - 1.0), 2.0);
			vec3 a = on(az, 15.0 - 0.0058 * az * az, 0.002); vec3 b = on(az * 1.05 - 8.0, 42.0 + 8.0 * j, 0.036 + 0.022 * mid_ + 0.012 * (j - 0.5)); vec3 c = on(az * 1.25 + 34.0, 66.0 - 12.0 * (1.0 - mid_) + 8.0 * j, 0.016 + 0.005 * j); tress(w, a, b, c, 0.0145, 0.0040, j, m);
		}
		brow(p, 0.020, m);
		for (int i = 0; i < 11; i++) { float f = float(i) / 10.0; float j = rnd(float(i), 7.0); float x = mix(-0.052, 0.052, f); tress(w, vec3(x * 0.8, 1.803 - 7.0 * x * x, 0.000), vec3(x * 1.05, 1.805 - 9.0 * x * x, -0.070), vec3(x * 1.1, 1.735, -0.116), 0.0140, 0.0040, j, m); }
		for (int i = 0; i < 12; i++) { float s = i < 6 ? -1.0 : 1.0; float f = float(i < 6 ? i : i - 6) / 5.0; float j = rnd(float(i), 8.0); comb(w, vec3(s * (62.0 - 8.0 * f), mix(-8.0, 30.0, f), 0.002), vec3(s * 136.0, mix(-6.0, 40.0, f), 0.003), 0.003, 0.0100, 0.0030, j, m); }
	} else if (layer == 84) {                                            // 가운데 가르마
		base(cap(p, 0.0080, 0.032, 1.618), down, ring, m);
		for (int i = 0; i < 22; i++) {
			float s = i < 11 ? -1.0 : 1.0; float f = float(i < 11 ? i : i - 11) / 10.0; float j = rnd(float(i), 9.0);
			vec3 a = vec3(s * 2.0 - 3.0, mix(37.0, 88.0, f), 0.008); vec3 c = vec3(s * mix(53.0, 168.0, pow(f, 0.85)), -3.0 + 7.0 * j, 0.017); comb(w, a, c, 0.014 - 0.007 * f, 0.0140, 0.0070, j, m);
			if (i % 11 < 7) comb(w, c - vec3(s * 3.0, -7.0, 0.002), vec3(c.x + s * (5.0 + 6.0 * j), c.y - 19.0 - 4.0 * j, 0.024), -0.004, 0.0085, 0.0012, j, m);
		}
	} else if (layer == 85) {                                            // 곱슬머리
		// 뽀글뽀글한 결: 머리통을 덮은 작은 소용돌이들
		vec3 n = normalize(w - POLL); vec3 g = w * 41.0; vec3 i0 = floor(g); float near1 = 9.0; float near2 = 9.0; vec3 core = w; float id = 0.0;
		for (int i = 0; i < 27; i++) { vec3 o = i0 + vec3(float(i % 3), float(i / 3 % 3), float(i / 9)) - 1.0; vec3 c = o + 0.5 + 0.44 * (vec3(hash(o), hash(o + 7.3), hash(o + 3.1)) * 2.0 - 1.0); float e = length(g - c); if (e < near1) { near2 = near1; near1 = e; core = c / 41.0; id = hash(o + 1.7); } else near2 = min(near2, e); }
		vec3 q = w - core; vec3 x = normalize(cross(n, vec3(0.3, 1.0, 0.2))); vec3 y = cross(n, x); vec2 k = vec2(dot(q, x), dot(q, y)); float R = length(k); float turn = atan(k.y, k.x) * (id > 0.5 ? 1.0 : -1.0); float coil = sin(turn + R * 480.0 + id * 6.0);
		float shell = skull(p, 0.0170); shell = smax(shell, -ell(p - vec3(0.0, 1.640, 0.108), vec3(0.0740, 0.092 + 0.010 * (0.9 - near1), 0.084)), 0.008); shell = smax(shell, 1.655 - p.y + 0.30 * min(p.z + 0.03, 0.0) + 1.50 * max(p.z - 0.004, 0.0), 0.010); shell = smax(shell, -ell(p - vec3(0.090, 1.655, 0.000), vec3(0.022, 0.034, 0.022)), 0.005);
		shell -= 0.0165 * sqrt(max(0.0, 1.0 - near1 * near1 * 1.25)) - 0.0016 * coil * smoothstep(0.0, 0.3, near1); base(shell * 0.72, normalize(x * -sin(turn) + y * cos(turn)), coil * 0.35 + id * 9.0, m); m.t = 0.25 + 0.5 * smoothstep(0.0, 0.5, near2 - near1); m.seed = id;
	} else if (layer == 86) {                                            // 층을 낸 울프컷
		base(cap(p, 0.0100, 0.004, 1.600), down, ring, m); base(veil(p, 1.545, 0.000, 1.0, 0.000), vec3(0.0, -1.0, 0.0), ring, m);
		for (int i = 0; i < 20; i++) {
			float s = i < 10 ? -1.0 : 1.0; float f = float(i < 10 ? i : i - 10) / 9.0; float j = rnd(float(i), 11.0); float az = mix(62.0, 178.0, f);
			vec3 a = on(s * az, 34.0, 0.006); vec3 c = vec3(s * sin(radians(az)) * (0.096 + 0.012 * j), mix(1.598, 1.512, smoothstep(0.0, 0.6, f)) + 0.014 * j, cos(radians(az)) * 0.098 - 0.022); tress(w, a, on(s * az, -14.0, 0.026), c, 0.0140, 0.0018, j, m);
			tress(w, c + vec3(-s * 0.006, 0.030, 0.0), c + vec3(-s * 0.004, 0.006, 0.0), c + vec3(s * (0.014 + 0.008 * j), -0.012, 0.004), 0.0070, 0.0010, j + 0.2, m);
		}
		for (int i = 0; i < 30; i++) { float f = float(i) / 29.0; float j = rnd(float(i), 12.0); float az = mix(-168.0, 168.0, f); float front = smoothstep(70.0, 45.0, abs(az)); comb(w, vec3(az * 0.7 + 12.0, 81.0, 0.010), vec3(az + 9.0 * (j - 0.5), mix(-4.0, 2.0, front) + 10.0 * j, 0.014 + 0.005 * j), 0.009, 0.0145, 0.0046, j, m); }
		for (int i = 0; i < 12; i++) { float f = float(i) / 11.0; float j = rnd(float(i), 13.0); float az = mix(-120.0, 120.0, f); comb(w, vec3(az * 0.4, 86.0, 0.016), vec3(az + 12.0 * (j - 0.5), 22.0 + 14.0 * j, 0.026), 0.008, 0.0125, 0.0015, j, m); }
	} else if (layer == 87 || layer == 88 || layer == 89) {              // 단발 셋: 옆 가르마, 앞머리, 물결
		bool wave = layer == 89; float low = wave ? 1.512 : (layer == 88 ? 1.565 : 1.552); vec3 v = w; if (wave) { float ramp = smoothstep(1.700, 1.640, w.y); float a = atan(w.x, w.z + 0.02); v.xz += ramp * 0.0062 * vec2(sin(w.y * 118.0 + a * 4.0), cos(w.y * 118.0 + a * 4.0)); }
		vec3 k = mirror(v); base(cap(p, 0.0105, layer == 88 ? 0.0 : 0.034, 1.600), down, ring, m); base(veil(k, low + 0.010, wave ? 0.016 : 0.010, wave ? 0.3 : 1.0, 0.030), vec3(0.0, -1.0, 0.0), ring, m);
		for (int i = 0; i < 26; i++) {
			float s = i < 13 ? -1.0 : 1.0; float f = float(i < 13 ? i : i - 13) / 12.0; float j = rnd(float(i), 14.0); float az = mix(56.0, 179.0, f); float sn = sin(radians(az)); float cs = cos(radians(az)); float tuck = wave ? 0.0 : 0.012;
			vec3 a = on(s * az, 36.0, 0.008); vec3 c = vec3(s * sn * (0.092 - tuck + (wave ? 0.014 + 0.010 * j : 0.004 * j)), low + 0.010 * j + (f < 0.3 ? -0.010 : 0.0), cs * 0.094 - 0.020 - 0.008 * f + (f < 0.1 ? -tuck : 0.0)); vec3 b = vec3(s * sn * (0.106 + 0.010 * sn), 1.650, cs * 0.108 - 0.016);
			tress(v, a, b, c, 0.0150, wave ? 0.0060 : 0.0085, j, m);
		}
		float part_ = layer == 88 ? 0.0 : -24.0;
		for (int i = 0; i < 24; i++) {
			float s = i < 12 ? -1.0 : 1.0; float f = float(i < 12 ? i : i - 12) / 11.0; float j = rnd(float(i), 15.0); float from = layer == 88 ? 0.0 : (s < 0.0 ? 0.30 : 0.0);
			comb(w, vec3(part_ + s * 2.0, mix(layer == 88 ? 66.0 : 38.0, 88.0, f), 0.010), vec3(s * mix(layer == 88 ? 50.0 : 58.0, 170.0, f), -14.0 + 10.0 * j, 0.016), 0.014, 0.0150, 0.0036, j, m);
		}
		if (layer == 88) for (int i = 0; i < 14; i++) { float f = float(i) / 13.0; float j = rnd(float(i), 16.0); float az = mix(-50.0, 50.0, f); comb(w, vec3(az * 0.55, 74.0, 0.012), vec3(az, 0.5 + 2.5 * j - 0.0010 * az * az, 0.0125), 0.012, 0.0125, 0.0060, j, m); }
		else for (int i = 0; i < 7; i++) { float f = float(i) / 6.0; float j = rnd(float(i), 17.0); float s = i < 2 ? -1.0 : 1.0; vec3 a = on(s * 57.0, 8.0 + 4.0 * f, 0.020); tress(v, a, a + vec3(s * 0.014, -0.040, 0.004), vec3(s * (0.080 + 0.006 * j), low + 0.022 + 0.02 * f, 0.040 - 0.018 * f), 0.0115, 0.0016, j, m); }
	} else if (layer == 90 || layer == 91 || layer == 92) {              // 긴 머리 셋: 생머리, 물결, 반묶음
		bool wave = layer == 91; float low = wave ? 1.350 : (layer == 92 ? 1.385 : 1.335); vec3 v = w; if (layer != 90) { float ramp = smoothstep(1.680, 1.560, w.y) * (wave ? 1.0 : 0.40); float a = atan(w.x, w.z + 0.02); v.xz += ramp * vec2(0.0105, 0.0080) * vec2(sin(w.y * 78.0 + a * 2.5), cos(w.y * 78.0 + a * 2.5)); }
		vec3 k = mirror(v); base(cap(p, layer == 92 ? 0.0070 : 0.0100, layer == 92 ? 0.010 : 0.034, 1.600), layer == 92 ? back : down, ring, m); base(veil(k, low + 0.040, 0.012, 0.0, 0.016), vec3(0.0, -1.0, 0.0), ring, m);
		for (int i = 0; i < 28; i++) {
			float s = i < 14 ? -1.0 : 1.0; float f = float(i < 14 ? i : i - 14) / 13.0; float j = rnd(float(i), 18.0); float az = mix(60.0, 179.0, f); float sn = sin(radians(az)); float cs = cos(radians(az)); float front = smoothstep(0.34, 0.22, f);
			vec3 a = on(s * az, 24.0, 0.008); vec3 b = mix(vec3(s * sn * 0.118, 1.560, cs * 0.112 - 0.024), vec3(s * (0.112 - 0.05 * f), 1.545, 0.040), front); vec3 c = mix(vec3(s * sn * (0.120 + 0.014 * j), low + 0.02 * j, cs * 0.085 - 0.070), vec3(s * (0.058 + 0.19 * f + 0.008 * j), low + 0.045 * j, 0.114 - 0.05 * f), front);
			tress(v, a, b, c, 0.0155, 0.0030, j, m);
		}
		for (int i = 0; i < 18; i++) { float s = i < 9 ? -1.0 : 1.0; float f = float(i < 9 ? i : i - 9) / 8.0; float j = rnd(float(i), 34.0); float g = rnd(float(i), 35.0); tress(v, on(s * (62.0 + 26.0 * f), 6.0, 0.012), vec3(s * (0.098 + 0.012 * f), 1.540, 0.050 - 0.020 * f + 0.008 * g), vec3(s * (0.056 + 0.052 * f + 0.008 * g), low - 0.020 + 0.085 * j, 0.117 - 0.030 * f + 0.004 * g), 0.0135, 0.0010, j, m); }
		if (layer == 92) {
			for (int i = 0; i < 20; i++) { float f = float(i) / 19.0; float j = rnd(float(i), 19.0); float az = mix(-78.0, 78.0, f); tress(w, on(az, 14.5 - 0.0046 * az * az, 0.002), on(az * 0.95, 62.0 - 0.0036 * az * az, 0.034), vec3(0.020 * sin(radians(az)), 1.772, -0.100), 0.0130, 0.0060, j, m); }
			brow(p, 0.019, m);
			for (int i = 0; i < 6; i++) { float s = i < 3 ? -1.0 : 1.0; float j = rnd(float(i), 20.0); float f = float(i % 3) / 2.0; vec3 a = on(s * (40.0 + 10.0 * f), 38.0 - 8.0 * f, 0.010); tress(v, a, on(s * (62.0 + 6.0 * f), 8.0, 0.026), vec3(s * (0.072 + 0.008 * f), 1.580 + 0.03 * j, 0.050 - 0.010 * f), 0.0078, 0.0010, j, m); }
		} else {
			float part_ = wave ? 20.0 : -4.0;
			for (int i = 0; i < 26; i++) {
				float s = i < 13 ? -1.0 : 1.0; float f = float(i < 13 ? i : i - 13) / 12.0; float j = rnd(float(i), 21.0);
				comb(w, vec3(part_ + s * 2.0, mix(38.0, 88.0, f), 0.009), vec3(s * mix(60.0, 172.0, f), -16.0 + 10.0 * j, 0.016), 0.014, 0.0145, 0.0036, j, m);
			}
			for (int i = 0; i < 6; i++) { float s = i < 3 ? -1.0 : 1.0; float f = float(i % 3) / 2.0; float j = rnd(float(i), 22.0); vec3 a = on(s * 56.0, 10.0 + 5.0 * f, 0.020); tress(v, a, vec3(s * 0.108, 1.600, 0.052 - 0.01 * f), vec3(s * (0.080 + 0.012 * f), 1.470 - 0.05 * j, 0.082 - 0.01 * f), 0.0125, 0.0015, j, m); }
		}
	} else if (layer == 93 || layer == 94) {                             // 높이 묶은 머리, 틀어 올린 머리
		bool bun = layer == 94; vec3 knot = bun ? vec3(0.0, 1.790, -0.040) : vec3(0.006, 1.780, -0.098);
		base(cap(p, 0.0068, 0.012, 1.622), normalize(knot - w), ring, m);
		for (int i = 0; i < 19; i++) { float f = float(i) / 18.0; float j = rnd(float(i), 23.0); float az = mix(-74.0, 74.0, f); tress(w, on(az, 14.5 - 0.0050 * az * az, 0.0015), on(az * 0.95, 62.0 - 0.0034 * az * az, 0.030), knot + vec3(0.016 * sin(radians(az)), -0.004, 0.0), 0.0130, 0.0070, j, m); }
		brow(p, 0.019, m);
		for (int i = 0; i < 16; i++) { float s = i < 8 ? -1.0 : 1.0; float f = float(i < 8 ? i : i - 8) / 7.0; float j = rnd(float(i), 36.0); float az = s * mix(84.0, 176.0, f); tress(w, on(az, mix(-4.0, -30.0, min(1.0, f * 2.0)), 0.005), on(az * 1.02, 22.0, 0.018), knot, 0.0130, 0.0070, j, m); }
		if (bun) {
			vec3 o = vec3(0.0, 1.812, -0.036); base(length((w - o) * vec3(0.84, 1.02, 0.88)) - 0.0300, normalize(vec3(-w.z + o.z, 0.5, w.x)), ring, m);
			for (int i = 0; i < 12; i++) { float j = rnd(float(i), 24.0); float a = float(i) * 0.95; float h = mix(-0.018, 0.018, float(i) / 11.0); float R = sqrt(max(0.00125 - 1.4 * h * h, 0.0001)) - 0.0030; vec3 A = o + vec3(cos(a) * R, h, sin(a) * R); vec3 C = o + vec3(cos(a + 1.9) * R, h + 0.012, sin(a + 1.9) * R); vec3 M = o + vec3(cos(a + 0.95), 0.0, sin(a + 0.95)) * (R + 0.004) + vec3(0.0, h + 0.008, 0.0); tress(w, A, 2.0 * M - 0.5 * (A + C), C, 0.0135, 0.0060, j, m); }
		} else {
			for (int i = 0; i < 11; i++) { float j = rnd(float(i), 25.0); float a = float(i) * 2.4; vec3 o = vec3(cos(a), 0.4 * sin(a), sin(a)) * 0.0150 * sqrt(float(i) / 10.0); tress(w, knot + o * 0.5, vec3(0.092, 1.868, -0.150) + o * 1.6, vec3(0.124 + 0.026 * (j - 0.5), 1.490 + 0.08 * j, -0.070) + o * 1.7, 0.0170, 0.0030, j, m); }
			tress(w, knot, vec3(0.090, 1.862, -0.150), vec3(0.122, 1.520, -0.072), 0.0270, 0.0100, 0.45, m);
			base(length(w - knot - vec3(0.008, 0.010, -0.006)) - 0.0200, vec3(0.0, 1.0, 0.0), ring, m);
		}
		for (int i = 0; i < 6; i++) { float s = i < 3 ? -1.0 : 1.0; float f = float(i % 3) / 2.0; float j = rnd(float(i), 26.0); tress(w, on(s * (30.0 + 22.0 * f), 42.0 - 14.0 * f, 0.008), on(s * (56.0 + 8.0 * f), 14.0, 0.026), vec3(s * (0.074 + 0.006 * f), 1.600 + 0.04 * j, 0.052 - 0.014 * f), 0.0068, 0.0009, j, m); }
	} else if (layer == 95) {                                            // 한쪽으로 땋아 내린 머리
		base(cap(p, 0.0090, 0.034, 1.600), down, ring, m); vec3 nape = vec3(0.064, 1.585, -0.045);
		for (int i = 0; i < 24; i++) { float s = i < 12 ? -1.0 : 1.0; float f = float(i < 12 ? i : i - 12) / 11.0; float j = rnd(float(i), 27.0); comb(w, vec3(-18.0 + s * 2.0, mix(38.0, 88.0, f), 0.009), vec3(s * mix(62.0, 160.0, f), mix(-4.0, -14.0, f) + 4.0 * j, 0.014), 0.014, 0.0145, 0.0085, j, m); }
		for (int i = 0; i < 9; i++) { float f = float(i) / 8.0; float j = rnd(float(i), 28.0); vec3 a = on(mix(74.0, 285.0, f), -4.0, 0.009); tress(w, a, mix(a, nape, 0.5) + vec3(0.016 * (1.0 - f), -0.012, -0.030 * f), nape + vec3(0.010, 0.004, 0.010), 0.0130, 0.0090, j, m); }
		vec3 A = vec3(0.078, 1.600, -0.020); vec3 B = vec3(0.128, 1.490, 0.060); vec3 C = vec3(0.084, 1.325, 0.122);
		for (int i = 0; i < 13; i++) {
			float t = float(i) / 13.0; float s = i % 2 == 0 ? 1.0 : -1.0; vec3 o = mix(mix(A, B, t), mix(B, C, t), t); vec3 T = normalize(mix(B - A, C - B, t)); vec3 X = normalize(cross(T, vec3(0.25, 0.1, 1.0))); vec3 Z = cross(X, T); float k = 1.0 - 0.30 * t;
			tress(w, o + X * s * 0.0120 * k - T * 0.016, o + X * s * 0.0215 * k + T * 0.004 - Z * 0.012, o - X * s * 0.0060 * k + T * 0.023, 0.0165 * k, 0.0105 * k, rnd(float(i), 29.0), m);
		}
		for (int i = 0; i < 5; i++) { float j = rnd(float(i), 30.0); float a = float(i) * 1.26; vec3 o = vec3(cos(a), 0.0, sin(a)) * 0.006; tress(w, C + o + vec3(0.0, 0.006, 0.0), C + o * 2.2 + vec3(0.0, -0.020, 0.0), C + o * 1.4 + vec3(0.0, -0.050 - 0.01 * j, 0.0), 0.0070, 0.0010, j, m); }
		for (int i = 0; i < 4; i++) { float s = i < 2 ? -1.0 : 1.0; float f = float(i % 2); float j = rnd(float(i), 31.0); tress(w, on(s * (46.0 + 8.0 * f), 24.0, 0.018), on(s * 66.0, 0.0, 0.026), vec3(s * 0.074, 1.585 + 0.02 * j, 0.046), 0.0080, 0.0010, j, m); }
	}
	return m;
}

// ---------------------------------------------------------------- 직업의 옷 (100부터). 겉옷 100~119, 바지 130~137, 신발 145~146, 모자 150~158
// 겉옷: 100 경찰 101 경비원 102 방화복 103 군복 104 의사 가운 105 수술복 106 체크 남방과 연장 띠 107 안전 조끼 108 정비복 109 전기 작업복 110 조리복 111 멜빵 작업복
//       112 택배 유니폼 113 운동복 114 체조복 115 후드티 116 검은 후드티 117 조끼 정장 118 사냥 조끼 119 교복
bool top_() { return layer >= 100 && layer < 120; }
bool bare_arm() { return layer == 114; }
bool short_arm() { return layer == 105 || layer == 112; }
bool tucked() { return layer == 100 || layer == 101 || layer == 111; }
float top_g() { return layer == 102 ? 0.030 : (layer == 103 || layer == 109 ? 0.020 : (layer == 104 ? 0.021 : (layer == 115 || layer == 116 ? 0.025 : (layer == 119 ? 0.019 : (layer == 114 ? 0.0085 : 0.014))))); }
float top_hem() { return layer == 102 ? 0.790 : (layer == 103 ? 0.835 : (layer == 104 ? 0.560 : (layer == 105 ? 0.865 : (layer == 110 ? 0.850 : (layer == 119 ? 0.840 : (tucked() ? 0.962 : (layer == 108 ? 0.950 : (layer == 117 || layer == 114 ? 0.935 : (layer == 109 ? 0.875 : 0.895))))))))); }
vec2 top_low() { return layer == 102 ? vec2(0.205, 0.146) : (layer == 104 ? vec2(0.196, 0.140) : (layer == 103 || layer == 109 || layer == 119 ? vec2(0.180, 0.122) : (tucked() ? vec2(0.162, 0.116) : (layer == 114 ? vec2(0.160, 0.110) : vec2(0.174, 0.119))))); }
float box2(vec2 p, vec2 h, float r) { vec2 e = abs(p) - h + r; return length(max(e, 0.0)) + min(max(e.x, e.y), 0.0) - r; }
float bodice(vec3 p, float more) { return trunk(p, top_g() + more, top_hem(), top_low() + more); }
// 소매 없는 겉조끼. vee = 목이 파인 깊이
float gilet(vec3 p, float more, float hem, float vee) {
	float d = trunk(p, top_g() + more, hem, top_low() + more);
	d = smax(d, -cone(p, vec3(0.246, 1.42, 0.0), vec3(0.238, 1.245, 0.0), 0.088, 0.066), 0.008);
	d = smax(d, -ell(p - vec3(0.0, 1.520, 0.010), vec3(0.082, 0.078, 0.120)), 0.006);
	if (p.z > 0.0) d = max(d, -(max(p.x - 0.62 * (p.y - vee), vee - p.y)) * 0.8);
	return d;
}
bool vested() { return layer == 107 || layer == 117 || layer == 118 || layer == 112; }
float over_vest(vec3 p) { return layer == 117 ? gilet(p, 0.006, 0.915 + 0.10 * max(p.x - 0.0, 0.0), 1.235) : (layer == 112 ? gilet(p, 0.008, 0.900, 1.330) : gilet(p, 0.010, 0.885, 1.300)); }
// 깃: 0 없음, 1 셔츠 깃, 2 선 깃, 3 접힌 옷깃(가운, 교복), 4 모자(후드)
int neck_kind() { return layer == 105 || layer == 107 || layer == 114 ? 0 : (layer == 104 || layer == 119 ? 3 : (layer == 115 || layer == 116 ? 4 : (layer == 102 || layer == 103 || layer == 110 || layer == 113 || layer == 109 ? 2 : 1))); }
bool tied() { return layer == 100 || layer == 101 || layer == 104 || layer == 117 || layer == 119; }
bool lapel() { return neck_kind() == 3; }
float vee_x(float y) { return lapel() ? 0.34 * max(y - (layer == 104 ? 1.175 : 1.165), 0.0) : 0.0; }      // 벌어진 앞섶의 반 너비
float leaf(vec3 p) { return max(max(p.y - 1.512 + 0.10 * p.x, 1.432 + 0.90 * max(0.046 - p.x, 0.0) + 0.75 * max(p.x - 0.046, 0.0) - p.y), max(0.005 - p.x, p.x - 0.084)); }
bool belted() { return layer == 100 || layer == 101 || layer == 106 || layer == 109; }
float belt_d(vec3 p, float more) { return trunk(p, 0.020 + more, 0.930, vec2(0.170, 0.124) + more); }
// 허리띠에 단 것들: 권총집과 무전기, 연장 주머니. w.x가 -인 쪽이 오른손 쪽
float gear_d(vec3 w, out int what) {
	float d = 1e3; what = 0; vec3 p = mirror(w);
	if (layer == 100 || layer == 101) {
		vec3 q = w - vec3(-0.186, 0.915, 0.020); q.xy = rot(q.xy, 0.06); float h = layer == 100 ? rbox(q, vec3(0.020, 0.070, 0.036), 0.014) : rbox(q - vec3(0.0, 0.028, 0.0), vec3(0.018, 0.042, 0.030), 0.010);
		if (h < d) { d = h; what = 1; }
		if (layer == 100) { float g = rbox(q - vec3(0.002, 0.078, -0.012), vec3(0.011, 0.030, 0.015), 0.008); if (g < d) { d = g; what = 2; } }
		vec3 r = w - vec3(0.172, 0.985, 0.060); r.xz = rot(r.xz, 0.9); float a = rbox(r, vec3(0.026, 0.048, 0.015), 0.006); a = min(a, cone(r, vec3(0.014, 0.04, 0.0), vec3(0.014, 0.100, 0.0), 0.005, 0.004)); if (a < d) { d = a; what = 2; }
		vec3 k = w - vec3(0.096, 0.968, 0.128); k.xz = rot(k.xz, 0.45); float b = rbox(k, vec3(0.022, 0.030, 0.012), 0.006); if (b < d) { d = b; what = 1; }
		k = w - vec3(-0.100, 0.968, 0.126); k.xz = rot(k.xz, -0.45); b = rbox(k, vec3(0.022, 0.026, 0.012), 0.006); if (b < d) { d = b; what = 1; }
	} else if (layer == 106 || layer == 109) {
		for (int i = 0; i < 2; i++) { float s = i == 0 ? 1.0 : -1.0; vec3 q = w - vec3(0.136 * s, 0.898, 0.098); q.xz = rot(q.xz, 0.72 * s); float b = rbox(q, vec3(0.050, 0.064, 0.022), 0.014); b = min(b, rbox(q - vec3(0.0, -0.022, 0.022), vec3(0.036, 0.036, 0.014), 0.010)); if (b < d) { d = b; what = 1; } }
		float h = cone(w, vec3(-0.176, 0.985, 0.060), vec3(-0.188, 0.800, 0.066), 0.0085, 0.0100); if (h < d) { d = h; what = 3; }
		vec3 m = w - vec3(-0.176, 1.000, 0.062); h = rbox(m, vec3(0.013, 0.013, 0.046), 0.005); if (h < d) { d = h; what = 2; }
		for (int i = 0; i < 2; i++) { h = cone(w, vec3(0.120 + 0.030 * float(i), 1.000, 0.116 - 0.020 * float(i)), vec3(0.120 + 0.030 * float(i), 0.930, 0.112 - 0.020 * float(i)), 0.0075, 0.0065); if (h < d) { d = h; what = i == 0 ? 4 : 5; } }
	}
	return d;
}
float apron(vec3 p) { float s = trunk(p, top_g() + 0.008, 0.500, vec2(0.196, 0.136)); return smax(s, max(max(p.y - 1.010, 0.520 - p.y), -0.030 - p.z), 0.004); }
float bib(vec3 p) {
	float s = bodice(p, 0.006); float front = max(max(p.x - 0.102 - 0.20 * max(1.16 - p.y, 0.0), p.y - 1.310), -p.z); float strap = max(abs(p.x - 0.088 - 0.10 * max(p.y - 1.30, 0.0)) - 0.0165, 1.28 - p.y); float waist = p.y - 1.030;
	return smax(s, min(min(front, strap), waist), 0.003);
}
float scope_d(vec3 w) {      // 청진기
	vec3 p = mirror(w); float s = bodice(p, 0.010); float line = abs(length(vec2(p.x, max(1.400 - p.y, 0.0) * 0.0)) - 0.070 + 0.10 * max(1.44 - p.y, 0.0) * 0.3); float d = length(vec2(s, line)) - 0.0048;
	d = max(d, max(1.235 + (w.x > 0.0 ? 0.0 : 0.045) - p.y, p.y - 1.500)); vec3 e = w - vec3(0.062, 1.222, 0.0); return min(d, smax(length(e.xy) - 0.0175, abs(s) - 0.0065, 0.003));
}
float top_d(vec3 w, vec3 p) {
	if (p.y < 0.45 || p.y > 1.78) return 0.12;
	float g = top_g(); float hem = top_hem(); float d = bodice(p, 0.0);
	if (!bare_arm()) d = smin(d, sleeve(p, g, g * 0.85, layer == 102 ? 0.020 : (layer == 104 || layer == 119 ? 0.013 : 0.0105), short_arm() ? 1.215 : 0.918), 0.030);
	else { d = smax(d, -cone(p, vec3(0.232, 1.44, 0.0), vec3(0.222, 1.270, 0.0), 0.072, 0.048), 0.006); }
	d = collar(p, d, layer == 114 ? vec3(0.090, 0.095, 0.120) : (neck_kind() == 1 ? vec3(0.063, 0.058, 0.084) : (neck_kind() == 4 ? vec3(0.066, 0.052, 0.088) : vec3(0.074, 0.070, 0.105))));
	if (layer == 105 && p.z > 0.0) d = smax(d, -(max(p.x - 0.55 * (p.y - 1.345), 1.345 - p.y)) * 0.85, 0.004);      // 브이넥
	float amp = layer == 102 || layer == 104 ? 0.0085 : (layer == 114 ? 0.0022 : (layer == 119 || layer == 110 ? 0.0045 : 0.0068));
	if (posed) { bool arm_ = p.x > 0.156 + 0.26 * max(1.31 - p.y, 0.0); d -= amp * (arm_ ? (short_arm() ? 0.6 * fold(w, vec3(12.0, 20.0, 12.0)) : bunch(w)) : drape(w, max(hem, 0.86))); }
	else d -= 0.0038 * crease(w, vec3(9.0, 14.0, 9.0));
	float s = bodice(p, 0.0); float front = smoothstep(0.0, 0.05, p.z); int nk = neck_kind();
	if (lapel()) {
		float v = p.x - vee_x(p.y); if (p.z > 0.0 && p.y > 1.165) d = max(d, -v);
		if (p.z > 0.0 && p.y > 1.10) { d = min(d, smax(abs(trunk(p, 0.0075, 1.0, vec2(0.162, 0.110))) - 0.004, p.x - 0.11, 0.003)); d = max(d, -ell(p - vec3(0.0, 1.520, 0.022), vec3(0.062, 0.058, 0.088))); }      // 속의 셔츠
		float lap = max(max(-v, v - 0.046 + 0.16 * abs(p.y - 1.375)), max(1.172 - p.y, p.y - 1.486)); lap = max(lap, -(max(abs(p.y - 1.408 + 0.5 * v) - 0.004, 0.020 - v))); if (p.z > 0.0) d = min(d, smax(abs(s - 0.0065) - 0.0036, lap, 0.002));
		if (layer == 104) d += 0.0028 * front * smoothstep(0.004, 0.0005, abs(w.x - 0.006)) * step(p.y, 1.17); else d += 0.0026 * front * smoothstep(0.004, 0.0005, abs(w.x - 0.004)) * step(p.y, 1.17);
		if (p.z > 0.0) { float u = max(p.x - 0.5 * max(0.905 - p.y, 0.0) + 0.5, 0.0); d = layer == 119 ? max(d, -(max(p.x - 0.45 * max(0.885 - p.y, 0.0), p.y - 0.885)) * 0.8) : max(d, -(max(p.x - 0.10 * max(0.86 - p.y, 0.0), p.y - 0.86)) * 0.8); }
		float c = abs(cone(p, vec3(0.0, 1.430, -0.026), vec3(0.0, 1.600, -0.020), 0.094, 0.074)) - 0.0045; c = smax(c, max(1.440 - p.y, p.y - 1.512 + 0.60 * max(p.z, 0.0)), 0.004); if (p.z > 0.0) c = smax(c, 0.040 - p.x, 0.004); d = smin(d, c, 0.006);
	} else if (nk == 1 || nk == 2) {
		float tall = nk == 1 ? 1.522 : (layer == 102 ? 1.560 : (layer == 110 ? 1.520 : 1.530)); float c = abs(cone(p, vec3(0.0, 1.430, -0.024), vec3(0.0, 1.600, -0.018), nk == 1 ? 0.080 : (layer == 102 ? 0.104 : 0.092), nk == 1 ? 0.064 : 0.076)) - (layer == 102 ? 0.0070 : 0.0038);
		c = smax(c, max(1.440 - p.y, p.y - tall + 0.35 * max(p.z, 0.0)), 0.003); if (p.z > 0.0 && nk == 1) c = smax(c, 0.016 + 0.30 * max(p.y - 1.465, 0.0) - p.x, 0.003); if (p.z > 0.0 && !tied() && nk == 2) c = smax(c, 0.006 + 0.45 * max(p.y - 1.460, 0.0) - p.x, 0.003); d = smin(d, c, 0.006);
		if (p.z > 0.0 && nk == 1) d = min(d, smax(abs(s - 0.0070) - 0.0034, leaf(p), 0.002));
	} else if (nk == 4) {
		vec3 h = p - vec3(0.0, 1.487, -0.018); h.yz = rot(h.yz, -0.20); float ring = length(vec2(length(h.xz / vec2(1.0, 1.02)) - 0.083, h.y)) - 0.0250; d = smin(d, ring, 0.010);
		d = smin(d, ell(p - vec3(0.0, 1.420, -0.145), vec3(0.096, 0.098, 0.046)), 0.030);
	}
	if (tied()) {                                                            // 넥타이
		float wide = mix(0.0135, 0.0300, smoothstep(1.46, 1.06, p.y)); float low = layer == 104 || layer == 119 || layer == 117 ? 1.10 : 1.035; float t = max(abs(w.x) - wide, max(p.y - 1.462, low + 0.7 * abs(w.x) - p.y)); float under = lapel() ? trunk(p, 0.0075, 1.0, vec2(0.162, 0.110)) : s;
		if (p.z > 0.0) { d = min(d, smax(abs(under - 0.0060) - 0.0042, t, 0.003)); d = min(d, smax(under - 0.0135, max(abs(p.y - 1.470) - 0.0150, abs(w.x) - 0.0165 - 0.20 * (p.y - 1.470)), 0.004)); }
	}
	if (layer == 100 || layer == 101 || layer == 103 || layer == 108 || layer == 106 || layer == 118) {      // 가슴 주머니와 덮개
		vec2 q = p.xy - vec2(0.078, 1.285); if (layer == 103) q = rot(q, 0.20); float f = p.z > 0.0 ? 0.0 : 1.0;
		d = min(d, smax(s - 0.0035, box2(q, vec2(0.036, 0.042), 0.006) + f, 0.002)); d = min(d, smax(s - 0.0070, box2(q - vec2(0.0, 0.034), vec2(0.038, 0.0135), 0.004) + f, 0.002));
	}
	if (layer == 100 || layer == 101) {                                      // 견장과 배지
		d = min(d, smax(abs(d - 0.0030) - 0.0032, max(max(abs(p.z + 0.004) - 0.0205, 0.100 - p.x), max(p.x - 0.192, 1.40 - p.y)), 0.002));
		vec2 b = w.xy - vec2(0.078, 1.352); float star = layer == 100 ? length(b) - 0.0190 - 0.0035 * cos(atan(b.x, b.y) * 6.0) : max(abs(b.x) - 0.0165 + 0.35 * max(-b.y, 0.0), abs(b.y) - 0.0205); if (p.z > 0.0) d = min(d, smax(s - 0.0085, star, 0.003));
	}
	if (layer == 102) {
		for (int i = 0; i < 4; i++) if (p.z > 0.0) d = min(d, smax(s - 0.0105, box2(w.xy - vec2(0.006, 1.390 - 0.140 * float(i)), vec2(0.0300, 0.0085), 0.004), 0.002));
		d = min(d, smax(s - 0.0120, box2(p.xy - vec2(0.108, 0.885), vec2(0.052, 0.058), 0.010) + (p.z > 0.0 ? 0.0 : 1.0), 0.005));
	}
	if (layer == 103 || layer == 109) d = min(d, smax(s - 0.0080, box2(p.xy - vec2(0.100, 0.960), vec2(0.046, 0.050), 0.008) + (p.z > 0.0 ? 0.0 : 1.0), 0.004));
	if (layer == 104) d = min(d, smax(s - 0.0055, box2(p.xy - vec2(0.116, 0.890), vec2(0.050, 0.062), 0.010) + (p.z > 0.0 ? 0.0 : 1.0), 0.003));
	if (layer == 104) { d = min(d, smax(s - 0.0045, box2(w.xy - vec2(0.098, 1.270), vec2(0.036, 0.042), 0.006) + (p.z > 0.0 ? 0.0 : 1.0), 0.002)); d = min(d, scope_d(w)); for (int i = 0; i < 2; i++) d = min(d, smax(s - 0.0100, box2(w.xy - vec2(0.088 + 0.016 * float(i), 1.305), vec2(0.0035, 0.024), 0.003) + (p.z > 0.0 ? 0.0 : 1.0), 0.002)); }
	if (layer == 105) { d = min(d, smax(s - 0.0035, box2(w.xy - vec2(0.078, 1.265), vec2(0.036, 0.042), 0.006) + (p.z > 0.0 ? 0.0 : 1.0), 0.002)); d = min(d, smax(s - 0.0035, box2(p.xy - vec2(0.100, 0.945), vec2(0.046, 0.050), 0.006) + (p.z > 0.0 ? 0.0 : 1.0), 0.002)); }
	if (layer == 110) {
		for (int i = 0; i < 5; i++) if (p.z > 0.0) d = min(d, smax(s - 0.0075, length(vec2(abs(w.x) - 0.052 - 0.012 * smoothstep(1.15, 1.40, p.y), p.y - 1.400 + 0.085 * float(i))) - 0.0085, 0.003));
		d = min(d, apron(p)); vec3 n = w - vec3(0.0, 1.492, 0.004); n.yz = rot(n.yz, 0.24); d = min(d, length(vec2(length(n.xz * vec2(1.0, 0.94)) - 0.076, n.y * 0.9)) - 0.0150); d = min(d, smax(abs(s - 0.008) - 0.006, max(p.x - 0.006 - 0.28 * (1.475 - p.y), 1.395 - p.y + 0.0), 0.004) + (p.z > 0.0 && p.y < 1.48 ? 0.0 : 1.0));
	}
	if (layer == 111) { d = min(d, bib(p)); d = min(d, smax(s - 0.0115, box2(w.xy - vec2(0.0, 1.190), vec2(0.056, 0.046), 0.008) + (p.z > 0.0 ? 0.0 : 1.0), 0.002)); if (p.z > 0.0) d = min(d, smax(s - 0.0135, length(p.xy - vec2(0.088, 1.290)) - 0.0115, 0.003)); }
	if (layer == 115 || layer == 116) {
		float k = max(box2(p.xy - vec2(0.0, 1.000), vec2(0.118, 0.066), 0.010), p.x - 0.118 + 0.85 * max(p.y - 1.000, 0.0)); d = min(d, smax(s - 0.0070, k + (p.z > 0.0 ? 0.0 : 1.0), 0.004)); if (p.z > 0.0) d = min(d, smax(length(vec2(s - 0.004, p.x - 0.026 - 0.02 * (1.44 - p.y))) - 0.0036, max(1.315 - 0.02 * sign(w.x) - p.y, p.y - 1.445), 0.002));
	}
	if (vested()) {
		float v = over_vest(p); d = min(d, v);
		if (layer == 118) { for (int i = 0; i < 4; i++) d = min(d, smax(over_vest(p) - 0.0085, max(abs(p.x - 0.052 - 0.021 * float(i)) - 0.0085, abs(p.y - 1.250) - 0.030) + (p.z > 0.0 ? 0.0 : 1.0), 0.004)); d = min(d, smax(over_vest(p) - 0.0100, box2(p.xy - vec2(0.100, 1.020), vec2(0.050, 0.060), 0.010) + (p.z > 0.0 ? 0.0 : 1.0), 0.004)); }
	}
	if (belted()) { int k; d = min(d, smax(belt_d(p, 0.0), abs(p.y - 0.980) - (layer == 106 ? 0.018 : 0.0215), 0.003)); if (p.z > 0.0) d = min(d, smax(belt_d(p, 0.005), box2(w.xy - vec2(0.0, 0.980), vec2(0.026, 0.0200), 0.004), 0.002)); d = min(d, gear_d(w, k)); }
	return d;
}
// 바지: 130 제복 131 방화복 132 군복 133 수술복 134 정장 135 정비복 136 체크 조리복 137 운동복
float leg_d(vec3 w, vec3 p) {
	if (p.y > 1.12) return 0.10;
	float d = layer == 131 ? pant(p, 0.020, 0.027, 0.032, 0.050) : (layer == 132 ? pant(p, 0.012, 0.020, 0.014, 0.060) : (layer == 133 || layer == 136 ? pant(p, 0.012, 0.018, 0.024, 0.055) : (layer == 135 ? pant(p, 0.011, 0.018, 0.022, 0.055) : (layer == 137 ? pant(p, 0.006, 0.010, 0.008, 0.075) : pant(p, 0.006, 0.013, 0.018, 0.050)))));
	float knee = exp(-pow((p.y - 0.49) * 9.0, 2.0)); float cuff = smoothstep(0.26, 0.08, p.y); bool neat = layer == 130 || layer == 134;
	if (posed) { vec3 k = p; k.y += 0.55 * sqrt((p.x - 0.098) * (p.x - 0.098) + 0.0012) + 0.10 * (noise(w * 9.0) - 0.5); float s = step(0.0, w.x) * 3.0; vec3 g = p; g.xy = rot(g.xy, 0.62); float thigh = smoothstep(0.98, 0.86, p.y) * smoothstep(0.58, 0.74, p.y);
		d -= (neat ? 0.0032 : 0.0060) * (0.62 * thigh * fold(g + s, vec3(7.0, 30.0, 9.0)) + knee * fold(k + s, vec3(9.0, 32.0, 9.0)) + 1.1 * cuff * fold(k + s, vec3(8.0, 38.0, 8.0))); }
	else d -= 0.0045 * crease(w, vec3(10.0, 20.0, 10.0)) * (0.30 + 0.8 * knee + 1.1 * cuff);
	if (neat) d -= 0.0035 * smoothstep(0.006, 0.0, abs(p.x - 0.100 - 0.030 * smoothstep(0.9, 0.1, p.y) * 0.6)) * smoothstep(0.0, 0.03, p.z) * smoothstep(0.90, 0.80, p.y);      // 앞주름
	if (layer == 131 || layer == 132 || layer == 135) { vec3 q = p - vec3(layer == 131 ? 0.190 : 0.178, 0.655, 0.012); q.xy = rot(q.xy, -0.06); d = min(d, rbox(q, vec3(0.024, 0.078, 0.060), 0.010)); d = min(d, rbox(q - vec3(0.004, 0.060, 0.0), vec3(0.025, 0.022, 0.064), 0.006)); }
	if (layer == 131) d = min(d, smax(d - 0.006, max(abs(p.y - 0.490) - 0.075, 0.02 - p.z), 0.006));
	if (layer == 131 && p.y > 0.95) d = min(d, smax(torso(p) - 0.030, abs(p.y - 0.985) - 0.024, 0.005));
	return min(d, smax(torso(p) - 0.0165, abs(p.y - 0.975) - 0.020, 0.004));
}
// 신발: 145 검은 단화 146 고무장화
float foot_d(vec3 w, vec3 p) {
	if (p.y > 0.55) return 0.15;
	vec3 q = shoe(p); float d;
	if (layer == 145) { d = min(smax(foot(p) - 0.003, p.y - 0.080, 0.003), upper(q, 0.0055)); d = smin(d, ell(q - vec3(0.002, 0.034, 0.150), vec3(0.036, 0.024, 0.056)), 0.02); d = min(d, sole(q, 0.0035, 0.0095)); d = min(d, smax(sole(q, 0.0000, 0.0150), q.z - 0.000, 0.003));
		for (int i = 0; i < 3; i++) d = min(d, cone(vec3(abs(q.x), q.yz), vec3(0.0, 0.108 - 0.0125 * float(i), 0.066 + 0.0150 * float(i)), vec3(0.016, 0.104 - 0.0125 * float(i), 0.061 + 0.0150 * float(i)), 0.0026, 0.0024)); return d; }
	d = min(foot(p) - 0.004, upper(q, 0.012)); d = smin(d, smax(cone(p, vec3(0.108, 0.42, -0.014), ANKLE, 0.082, 0.058), p.y - 0.375, 0.004), 0.025); d = smin(d, ell(q - vec3(0.002, 0.046, 0.130), vec3(0.052, 0.042, 0.064)), 0.014); d = smax(d, 0.012 - q.y, 0.004);
	d -= 0.0026 * crease(w, vec3(9.0, 26.0, 9.0)) * smoothstep(0.07, 0.14, p.y); d = min(d, sole(q, 0.010, 0.0175)); return min(d, smax(cone(p, vec3(0.108, 0.42, -0.014), ANKLE, 0.0865, 0.062), abs(p.y - 0.362) - 0.0125, 0.003));
}
// 모자: 150 경찰 정모 151 경비 근무모 152 소방 헬멧 153 전투모 154 조리모 155 밀짚모자 156 택배 모자 157 비니 158 사냥 모자
float cap_d(vec3 w, vec3 p) {
	if (p.y < 1.50) return 0.12;
	float d;
	if (layer == 150) {
		d = smax(ell(p - vec3(0.0, 1.715, -0.010), vec3(0.0960, 0.200, 0.1170)), max(1.694 - p.y, p.y - 1.752), 0.005);      // 띠
		vec3 c = p - vec3(0.0, 1.776, -0.004); c.yz = rot(c.yz, -0.14); d = smin(d, smax(ell(c, vec3(0.125, 0.042, 0.143)), -0.030 - c.y, 0.006), 0.012); d = min(d, length(vec2(ell(c, vec3(0.125, 0.042, 0.143)), c.y + 0.002)) - 0.0030);
		vec3 v = p - vec3(0.0, 1.703 - 1.7 * p.x * p.x, 0.092); v.yz = rot(v.yz, 0.42); d = min(d, smax((length(v.xz / vec2(0.080, 0.062)) - 1.0) * 0.06, max(abs(v.y) - 0.0030, -0.010 - v.z), 0.002));
		d = min(d, smax(ell(p - vec3(0.0, 1.715, -0.010), vec3(0.0985, 0.200, 0.1200)), max(abs(p.y - 1.708) - 0.0050, -p.z), 0.002)); vec2 b = w.xy - vec2(0.0, 1.772); if (p.z > 0.0) d = min(d, smax(ell(p - vec3(0.0, 1.765, 0.0), vec3(0.115, 0.075, 0.147)), length(b) - 0.0195 - 0.003 * cos(atan(b.x, b.y) * 6.0), 0.003));
		return d;
	}
	if (layer == 152) {
		d = smax(ell(p - vec3(0.0, 1.722, -0.008), vec3(0.108, 0.108, 0.130)), 1.708 - p.y, 0.005); vec3 q = p - vec3(0.0, 1.708 - 0.9 * p.x * p.x - 0.10 * max(-p.z - 0.06, 0.0), -0.018); d = smin(d, smax((length(q.xz / vec2(0.136, p.z > 0.0 ? 0.166 : 0.190)) - 1.0) * 0.13, abs(q.y) - 0.0050, 0.003), 0.010);
		d = smin(d, smax(ell(p - vec3(0.0, 1.724, -0.008), vec3(0.112, 0.118, 0.136)), max(p.x - 0.0070, 1.73 - p.y), 0.004), 0.006); for (int i = 0; i < 1; i++) d = smin(d, smax(ell(p - vec3(0.0, 1.724, -0.008), vec3(0.1115, 0.1120, 0.134)), max(abs(p.x - 0.052) - 0.0045, 1.73 - p.y), 0.004), 0.004);
		vec3 s = w - vec3(0.0, 1.772, 0.128); s.yz = rot(s.yz, -0.28); d = min(d, rbox(s, vec3(0.032, 0.038, 0.0055), 0.005)); d = min(d, cone(p, vec3(0.084, 1.698, 0.004), vec3(0.038, 1.562, 0.046), 0.0042, 0.0042)); return min(d, cone(p, vec3(0.038, 1.562, 0.046), vec3(0.0, 1.548, 0.062), 0.0042, 0.0042));
	}
	if (layer == 154) {
		d = smax(ell(p - vec3(0.0, 1.720, -0.010), vec3(0.0950, 0.260, 0.1170)), max(1.694 - p.y, p.y - 1.764), 0.004); float a = atan(p.x, p.z + 0.01); vec3 c = p - vec3(0.0, 1.812, -0.014); float puff_ = ell(c, vec3(0.124, 0.066, 0.132)); puff_ += 0.0045 * sin(a * 22.0) * smoothstep(0.045, -0.040, c.y); return smin(d, puff_ - 0.003 * noise(w * 24.0), 0.012);
	}
	if (layer == 155) {
		d = smax(ell(p - vec3(0.0, 1.716, -0.008), vec3(0.103, 0.112, 0.126)), 1.706 - p.y, 0.006); d = smax(d, p.y - 1.808, 0.020); float a = atan(w.x, w.z); vec3 q = p - vec3(0.0, 1.708 - 1.15 * p.x * p.x + 0.55 * p.z * p.z + 0.004 * sin(a * 5.0 + 1.0), -0.008); d = smin(d, smax(length(q.xz / vec2(1.0, 1.06)) - 0.198, abs(q.y) - 0.0048, 0.003), 0.010);
		d = min(d, smax(ell(p - vec3(0.0, 1.716, -0.008), vec3(0.1055, 0.1145, 0.1285)), abs(p.y - 1.727) - 0.0120, 0.002)); return d + 0.0014 * sin(length(q.xz) * 620.0) * step(0.105, length(q.xz)) + 0.0010 * sin(p.y * 620.0) * step(length(q.xz), 0.105);
	}
	if (layer == 157) {
		d = ell(p - vec3(0.0, 1.716, -0.012), vec3(0.0950, 0.1020, 0.1160)); float edge = 1.690 - 0.030 * smoothstep(0.04, -0.06, p.z); d = smax(d, edge - p.y, 0.005); d = smin(d, smax(ell(p - vec3(0.0, 1.716, -0.012), vec3(0.1005, 0.1080, 0.1215)), max(edge - p.y, p.y - edge - 0.036), 0.007), 0.004); return d - 0.0014 * sin(atan(p.x, p.z) * 76.0);
	}
	// 챙 달린 모자들
	bool flat_ = layer == 153; d = ell(p - vec3(0.0, 1.716, -0.012), vec3(0.0935, flat_ ? 0.150 : 0.0960, 0.1150)); d = smax(d, 1.697 - 0.020 * smoothstep(0.0, -0.08, p.z) - p.y, 0.005); if (flat_) d = smax(d, p.y - 1.792 + 0.10 * p.z, 0.008);
	vec3 v = p - vec3(0.0, 1.705 - 1.9 * p.x * p.x, 0.098); v.yz = rot(v.yz, flat_ ? 0.16 : 0.12); float brim = smax((length(v.xz / vec2(0.074, flat_ ? 0.068 : 0.088)) - 1.0) * 0.07, max(abs(v.y) - 0.0036, -0.020 - v.z), 0.002); d = smin(d, brim, 0.005);
	if (!flat_) d = min(d, ell(p - vec3(0.0, 1.812, -0.012), vec3(0.0085, 0.0055, 0.0085)));
	if (layer == 151 || layer == 156) { vec2 b = w.xy - vec2(0.0, 1.752); float r = layer == 151 ? max(abs(b.x) - 0.0200 + 0.30 * max(-b.y, 0.0), abs(b.y) - 0.0205) : box2(b, vec2(0.030, 0.017), 0.005); if (p.z > 0.0) d = min(d, smax(ell(p - vec3(0.0, 1.716, -0.012), vec3(0.0970, 0.0995, 0.1185)), r, 0.003)); }
	return d;
}

float wear(vec3 w) {
	if (hairy()) return mane(w).d;
	vec3 p = mirror(w); float d = 1e3;
	if (layer >= 100) return top_() ? top_d(w, p) : (layer < 140 ? leg_d(w, p) : (layer < 150 ? foot_d(w, p) : cap_d(w, p)));
	if (layer == 19 || layer == 73) {                                    // 밀폐 방호복 (지하 연구소): 발끝에서 머리까지 한 벌. 73은 군용
		bool army = layer == 73; float g = army ? 0.024 : 0.030;
		d = pant(p, g * 0.9, 0.024, 0.024, 0.115);
		d = smin(d, trunk(p, g, 0.900, army ? vec2(0.178, 0.126) : vec2(0.190, 0.136)), 0.030);
		d = smin(d, sleeve(p, g, g * 0.9, 0.022, 0.915), 0.03);
		d -= posed ? 0.0095 * (p.x > 0.156 + 0.26 * max(1.31 - p.y, 0.0) && p.y > 0.8 && p.y < 1.45 ? bunch(w) : (p.y > 0.98 ? drape(w, 0.95) : fold(w, vec3(11.0, 17.0, 11.0)))) : 0.0062 * crease(w, vec3(7.0, 13.0, 7.0));
		vec3 q = shoe(p);
		if (p.y < 0.40) { float b = smin(foot(p) - 0.010, upper(q, 0.012), 0.01); b = smin(b, smax(cone(p, vec3(0.110, 0.34, -0.020), ANKLE, 0.080, 0.060), p.y - 0.250, 0.008), 0.02); d = min(d, min(b, sole(q, 0.012, 0.018))); }
		if (p.y < 1.05) d = min(d, hand(p, 0.0055)); d = min(d, smax(cone(p, ELBOW, WRIST, 0.056, 0.048), abs(p.y - 0.945) - 0.018, 0.006));                     // 손목의 조임쇠
		float hood = ell(p - vec3(0.0, 1.672, 0.000), vec3(0.112, 0.140, 0.128)); hood = smin(hood, cone(p, vec3(0.0, 1.45, -0.02), vec3(0.0, 1.60, -0.005), 0.122, 0.100), 0.05);
		float vis = rbox(p - vec3(0.0, 1.672, 0.085), vec3(0.078, army ? 0.034 : 0.060, 0.044), 0.026); d = smin(d, hood, 0.02); d = smin(d, vis, 0.004);
		d = min(d, cone(p, vec3(0.036, 1.575, 0.098), vec3(0.046, 1.566, 0.138), 0.022, 0.026));                                                                  // 거르개
		d = min(d, smax(tube(p, 0.955, 1.02, vec2(0.196, 0.142), vec2(0.196, 0.142)), abs(p.y - 0.985) - 0.018, 0.004));
		d = min(d, rbox(p - vec3(0.0, 1.235, -0.170), vec3(0.090, 0.160, 0.052), 0.040));
		if (army) {
			d = min(d, smax(torso(p) - 0.050, max(abs(p.y - 1.262) - 0.115, p.x - 0.128), 0.012));
			d = min(d, smax(ell(p - vec3(0.206, 1.405, -0.004), vec3(0.082, 0.090, 0.084)), 1.345 - p.y, 0.012));
			d = min(d, smax(ell(p - vec3(0.104, 0.500, 0.034), vec3(0.070, 0.082, 0.066)), 0.01 - p.z, 0.010));
		}
		return d;
	}
	if (layer < 20) {
		if (p.y < 0.55 || p.y > 1.75) return 0.12;
		if (layer == 10) {                                               // 셔츠
			d = trunk(p, 0.011, 0.905, vec2(0.170, 0.112));
			d = smin(d, sleeve(p, 0.011, 0.012, 0.012, 1.235), 0.030);
			d = collar(p, d, vec3(0.078, 0.066, 0.092));
			if (posed) d -= p.x > 0.17 && p.y > 1.2 ? 0.0050 * fold(w, vec3(12.0, 20.0, 12.0)) : 0.0082 * drape(w, 0.905);
			else d -= 0.0045 * crease(w, vec3(9.0, 13.0, 9.0)) * (0.5 + smoothstep(1.25, 0.95, p.y));
			d = min(d, smax(abs(ell(p - vec3(0.0, 1.520, 0.022), vec3(0.079, 0.067, 0.093))) - 0.0045, abs(trunk(p, 0.012, 0.905, vec2(0.170, 0.112))) - 0.006, 0.003));
		} else if (layer == 11 || layer == 12 || layer == 13 || layer == 18) {            // 가죽 재킷, 비옷, 양털 외투
			float g = layer == 11 ? 0.019 : (layer == 12 ? 0.022 : 0.028); float hem = layer == 11 ? 0.905 : (layer == 12 ? 0.690 : 0.850);
			d = trunk(p, g, hem, layer == 12 ? vec2(0.222, 0.142) : (layer == 11 ? vec2(0.172, 0.118) : vec2(0.190, 0.132)));
			d = smin(d, sleeve(p, g, g * 0.8, layer == 12 ? 0.019 : 0.012, 0.915), 0.03);
			d = collar(p, d, vec3(0.074, 0.074, 0.120));
			float elbow = exp(-pow((p.y - 1.14) * 12.0, 2.0)) * smoothstep(0.17, 0.2, p.x);
			if (posed) {
				float limb = smoothstep(-0.004, 0.012, p.x - (0.156 + 0.26 * max(1.31 - p.y, 0.0))); float amp = layer == 12 ? 0.0100 : (layer == 11 ? 0.0082 : 0.0045);
				d -= amp * (limb > 0.5 ? 1.05 * bunch(w) : drape(w, hem));
			} else d -= (layer == 13 || layer == 18 ? 0.003 : 0.0050) * crease(w, vec3(8.0, 15.0, 8.0)) * (0.55 + 0.8 * elbow);
			if (layer == 13) d -= 0.0050 * (fuzz(w) - 0.4);
			if (layer == 18) d -= 0.0090 * (fuzz(w * vec3(1.0, 0.45, 1.0)) - 0.4);      // 결이 아래로 누운 털
			// 앞섶과 깃
			float front = smoothstep(0.0, 0.05, p.z);
			d += 0.0030 * front * smoothstep(0.004, 0.0005, abs(w.x - 0.004)) * step(p.y, 1.47);
			if (layer == 12) { vec3 c = p - vec3(0.0, 1.475, -0.055); d = smin(d, ell(c, vec3(0.128, 0.060, 0.075)), 0.02); d = collar(p, d, vec3(0.074, 0.080, 0.110)); }
			else {
				float tall = layer == 11 ? 1.522 : 1.535; float c = abs(cone(p, vec3(0.0, 1.430, -0.026), vec3(0.0, 1.600, -0.020), layer == 11 ? 0.098 : 0.102, layer == 11 ? 0.076 : 0.080)) - (layer == 11 ? 0.0042 : 0.0085);
				c = smax(c, max(1.440 - p.y, p.y - tall + 0.35 * max(p.z, 0.0)), 0.004); if (p.z > 0.0) c = smax(c, 0.010 + 0.55 * max(p.y - 1.455, 0.0) - p.x, 0.004); d = smin(d, c, 0.008);
			}
			if (layer == 11) { d = smin(d, smax(trunk(p, 0.023, 0.905, vec2(0.170, 0.116)), p.y - 0.955, 0.004), 0.004); d = min(d, smax(sleeve(p, 0.02, 0.017, 0.0145, 0.915), p.y - 0.945, 0.004)); }
		} else if (layer == 14) {                                         // 방검복
			d = smax(torso(p) - 0.024, 0.985 - p.y, 0.012); d = smin(d, smax(tube(p, 0.985, 1.34, vec2(0.150, 0.112), vec2(0.170, 0.130)), max(p.y - 1.36, 0.985 - p.y), 0.012), 0.03);
			d = smax(d, -cone(p, vec3(0.232, 1.40, 0.0), vec3(0.220, 1.250, 0.0), 0.086, 0.062), 0.010); d = collar(p, d, vec3(0.084, 0.100, 0.140));
			d = min(d, smax(d - 0.008, rbox(p - vec3(0.0, 1.165, 0.12), vec3(0.128, 0.072, 0.08), 0.02), 0.005));
			for (int i = 0; i < 2; i++) d = min(d, smax(d - 0.014, rbox(p - vec3(0.034 + 0.062 * float(i), 1.065, 0.12), vec3(0.026, 0.036, 0.08), 0.006), 0.005));
		} else if (layer == 15) {                                         // 진압 방호복
			float s = smin(trunk(p, 0.014, 0.915, vec2(0.170, 0.116)), sleeve(p, 0.013, 0.013, 0.010, 0.915), 0.025); s = collar(p, s, vec3(0.074, 0.072, 0.110));
			d = s - (posed ? 0.0055 * (p.x > 0.19 ? bunch(w) : drape(w, 0.915)) : 0.003 * crease(w, vec3(9.0, 15.0, 9.0)));
			float c = torso(p) - 0.032; float h = smax(c, max(1.215 - p.y - 0.10 * p.x, p.x - 0.148), 0.012); h = collar(p, h, vec3(0.088, 0.090, 0.160));
			for (int i = 0; i < 3; i++) h = min(h, smax(tube(p, 0.95, 1.30, vec2(0.184, 0.142), vec2(0.182, 0.146)), max(abs(p.y - 1.172 + 0.066 * float(i)) - 0.029, p.x - 0.128), 0.010));
			h = min(h, smax(ell(p - vec3(0.206, 1.405, -0.004), vec3(0.074, 0.084, 0.078)), 1.345 - p.y, 0.012));
			h = min(h, smax(ell(p - vec3(0.230, 1.300, 0.0), vec3(0.068, 0.090, 0.070)), abs(p.y - 1.285) - 0.045, 0.010));
			h = min(h, smax(cone(p, ELBOW + vec3(0.003, 0.0, 0.006), WRIST, 0.066, 0.050), max(p.y - 1.125, 0.950 - p.y), 0.012));
			d = min(d, h);
		} else if (layer == 16) {                                         // 타이어 갑옷
			d = smax(tube(p, 0.95, 1.40, vec2(0.172, 0.130), vec2(0.182, 0.138)), max(p.y - 1.375, 0.950 - p.y), 0.012);
			d += 0.010 * smoothstep(0.012, 0.0, abs(fract((p.y - 0.95) / 0.085) - 0.5) * 0.085 * 0.0 + abs(mod(p.y - 0.95, 0.085) - 0.0425 + 0.0425 * 0.0) * 0.0 + min(mod(p.y - 0.95, 0.085), 0.085 - mod(p.y - 0.95, 0.085)));
			d = smax(d, -cone(p, vec3(0.250, 1.42, 0.0), vec3(0.250, 1.28, 0.0), 0.082, 0.060), 0.012);
			float s = smax(torso(p) - 0.028, max(abs(p.x - 0.092) - 0.026, 1.33 - p.y), 0.008); d = min(d, s);
			for (int i = 0; i < 3; i++) d = min(d, smax(cone(p, SHOULDER + vec3(0.010, 0.0, 0.0), ELBOW, 0.074 - 0.005 * float(i), 0.052), abs(p.y - 1.395 + 0.062 * float(i) + 0.35 * (p.x - 0.21)) - 0.026, 0.010));
			float tread = step(0.42, fract(atan(p.x, p.z) * 9.0 + step(0.5, fract((p.y - 0.95) / 0.0425)) * 0.5)); d -= 0.0030 * tread;
		} else if (layer == 17) {                                         // 표지판 흉갑
			d = smax(tube(p, 0.98, 1.40, vec2(0.168, 0.134), vec2(0.176, 0.140)), max(abs(p.y - 1.200) - 0.170, p.x - 0.152), 0.008);
			d = smax(d, -p.z + 0.02, 0.004); d = smax(d, -ell(p - vec3(0.0, 1.420, 0.12), vec3(0.075, 0.075, 0.16)), 0.006);
			d += 0.0030 * crease(w, vec3(4.0, 4.0, 4.0));
			float s = smax(abs(torso(p) - 0.022) - 0.005, max(abs(p.x - 0.100) - 0.017, 1.33 - p.y), 0.004);
			s = min(s, smax(abs(torso(p) - 0.020) - 0.004, max(abs(p.y - 1.10) - 0.014, 0.13 - p.x), 0.004)); d = min(d, s);
		}
		return d;
	}
	if (layer < 25) {                                                    // 바지
		if (p.y > 1.12) return 0.10;
		if (layer == 20) d = pant(p, 0.004, 0.010, 0.017, 0.060); else if (layer == 21) d = pant(p, 0.011, 0.018, 0.022, 0.060); else d = pant(p, 0.001, 0.003, 0.009, 0.070);
		float knee = exp(-pow((p.y - 0.49) * 9.0, 2.0)); float cuff = smoothstep(0.26, 0.08, p.y); float groin = exp(-pow((p.y - 0.84) * 9.0, 2.0)) * smoothstep(0.15, 0.03, p.x);
		if (posed) {                                                       // 샅에서 뻗는 주름, 무릎 뒤로 몰리는 주름, 신발에 쌓이는 단
			vec3 g = p; g.xy = rot(g.xy, 0.62); float thigh = smoothstep(0.98, 0.86, p.y) * smoothstep(0.58, 0.74, p.y);
			vec3 k = p; k.y += 0.55 * sqrt((p.x - 0.098) * (p.x - 0.098) + 0.0012) + 0.10 * (noise(w * 9.0) - 0.5); float s = step(0.0, w.x) * 3.0;
			d -= (layer == 22 ? 0.0040 : 0.0062) * (0.62 * thigh * fold(g + s, vec3(7.0, 34.0, 9.0)) + 1.0 * knee * fold(k + s, vec3(9.0, 34.0, 9.0)) + 1.15 * cuff * fold(k + s, vec3(8.0, 42.0, 8.0)) + 0.28 * fold(w, vec3(13.0, 5.0, 13.0)));
		} else d -= 0.0062 * crease(w, vec3(10.0, 20.0, 10.0)) * (0.30 + 0.8 * knee + 1.1 * cuff + 0.7 * groin);
		d += 0.0035 * groin * sin((p.y - 0.55 * p.x) * 130.0);
		if (layer == 21) {
			vec3 q = p - vec3(0.176, 0.655, 0.012); q.xy = rot(q.xy, -0.06); d = min(d, rbox(q, vec3(0.026, 0.080, 0.062), 0.010)); d = min(d, rbox(q - vec3(0.004, 0.062, 0.0), vec3(0.027, 0.024, 0.066), 0.006));
		}
		if (layer == 22) d -= 0.0016 * noise(w * 60.0);
		return min(d, smax(torso(p) - 0.0165, abs(p.y - 0.975) - 0.020, 0.004));
	}
	if (layer < 30) {                                                    // 신발
		if (p.y > 0.55) return 0.15;
		vec3 q = shoe(p);
		if (layer == 28) {                                                // 가죽신: 발목을 접어 끈으로 묶어요
			d = min(foot(p) - 0.003, upper(q, 0.008)); d = smin(d, smax(cone(p, vec3(0.110, 0.36, -0.020), ANKLE, 0.074, 0.056), p.y - 0.165, 0.006), 0.02);
			d = min(d, smax(cone(p, vec3(0.110, 0.36, -0.020), ANKLE, 0.082, 0.064), abs(p.y - 0.142) - 0.022, 0.006)); d = smax(d, 0.006 - q.y, 0.004);
			d -= 0.0026 * crease(w, vec3(14.0, 22.0, 14.0)); d += 0.0024 * smoothstep(0.004, 0.0008, abs(length((q.xz - vec2(0.0, 0.085)) / vec2(0.034, 0.058)) - 1.0) * 0.034) * step(0.045, q.y);
			return d;
		}
		if (layer == 25) {
			d = min(smax(foot(p) - 0.003, p.y - 0.085, 0.003), upper(q, 0.007)); d = min(d, sole(q, 0.004, 0.0145));
			d = min(d, smax(upper(q, 0.0105), max(abs(q.x) - 0.021, 0.055 - q.z), 0.003));
			for (int i = 0; i < 4; i++) d = min(d, cone(vec3(abs(q.x), q.yz), vec3(0.0, 0.112 - 0.0125 * float(i), 0.064 + 0.0155 * float(i)), vec3(0.021, 0.106 - 0.0125 * float(i), 0.058 + 0.0155 * float(i)), 0.0034, 0.0030));
		} else {
			float top = layer == 26 ? 0.205 : 0.315; float g = layer == 26 ? 0.012 : 0.009;
			d = min(foot(p) - 0.003, upper(q, g)); d = smin(d, smax(cone(p, vec3(0.110, 0.36, -0.020), ANKLE, layer == 26 ? 0.074 : 0.071, 0.052), p.y - top, 0.008), 0.02);
			if (layer == 26) d = smin(d, ell(q - vec3(0.002, 0.050, 0.130), vec3(0.054, 0.046, 0.064)), 0.012);
			d = smax(d, 0.012 - q.y, 0.004); d -= 0.0022 * crease(w, vec3(12.0, 30.0, 12.0));
			d = min(d, sole(q, 0.009, 0.0185)); d = min(d, smax(d - 0.004, abs(p.y - top + 0.010) - 0.010, 0.003));
			float n = layer == 26 ? 5.0 : 9.0;
			for (float i = 0.0; i < n; i += 1.0) {
				float y = 0.105 + 0.0215 * i; float z = 0.075 - 0.030 * smoothstep(0.10, 0.16, y); vec3 a = vec3(0.0, y, z);
				float body = layer == 26 ? 0.0 : 0.0; vec3 s = vec3(abs(q.x), q.y, q.z);
				d = min(d, smax(cone(vec3(s.x, s.y, 0.0), vec3(0.0, y, 0.0), vec3(0.020, y + 0.008 * (mod(i, 2.0) - 0.5), 0.0), 0.0030, 0.0030), max(d - 0.0045, -q.z), 0.002));
			}
		}
		return d;
	}
	if (layer < 35) {                                                    // 정강이
		if (p.y > 0.75) return 0.12;
		float s = cone(p, vec3(0.104, 0.50, 0.012), vec3(0.116, 0.10, -0.018), 0.082, 0.060);
		if (layer == 30) {
			d = smax(s, max(abs(p.y - 0.300) - 0.150, 0.012 - p.z), 0.012); d = min(d, smax(s - 0.006, max(abs(p.y - 0.300) - 0.125, abs(p.x - 0.110) - 0.014), 0.008));
			d = min(d, smax(s + 0.006, min(abs(p.y - 0.225), abs(p.y - 0.385)) - 0.011, 0.003));
		} else {
			d = smax(s, max(abs(p.y - 0.290) - 0.165, 0.006 - p.z), 0.006); d = min(d, smax(ell(p - vec3(0.103, 0.500, 0.030), vec3(0.070, 0.062, 0.076)), -p.z, 0.006));
			for (int i = 0; i < 2; i++) d = min(d, smax(s - 0.005, max(abs(p.y - 0.18 - 0.20 * float(i)) - 0.011, 0.006 - p.z), 0.003));
			d = min(d, smax(s + 0.008, min(abs(p.y - 0.225), abs(p.y - 0.345)) - 0.010, 0.003));
		}
		return d;
	}
	if (layer < 40) {                                                    // 장갑과 시계
		if (p.y > 1.2 || p.y < 0.6) return 0.12;
		if (layer == 37) {
			if (w.x < 0.0) return 0.1 + abs(w.x);
			vec3 dir = normalize(WRIST - ELBOW); vec3 c = WRIST - dir * 0.022; float along = dot(p - c, dir);
			float s = cone(p, ELBOW, WRIST, 0.041, 0.0285); d = smax(s, abs(along) - 0.0095, 0.002);
			vec3 q = p - c - vec3(0.006, 0.0, 0.0275); q.xz = rot(q.xz, 0.25); d = min(d, smax(length(q.xy) - 0.0185, abs(q.z) - 0.0055, 0.002)); return min(d, smax(abs(length(q.xy) - 0.0175) - 0.0022, abs(q.z) - 0.0075, 0.0015));
		}
		d = hand(p, 0.0035); float c = smax(cone(p, ELBOW, WRIST, 0.046, 0.033), p.y - 0.965, 0.005); d = smin(d, smax(c, 0.895 - p.y, 0.004), 0.010);
		if (layer == 35) { d -= 0.0014 * crease(w, vec3(30.0)); d = min(d, smax(c - 0.003, abs(p.y - 0.934 - 0.2 * (p.x - 0.30)) - 0.006, 0.002)); }
		else d -= 0.0022 * step(0.5, fract((p.y + p.x * 0.35 + 0.004 * noise(w * 30.0)) * 42.0));
		return d;
	}
	if (layer < 45) {                                                    // 어깨
		if (p.y < 1.0 || p.y > 1.7) return 0.12;
		vec3 q = p - vec3(0.196, 1.412, -0.004); q.xy = rot(q.xy, 0.42);
		if (layer == 40) {
			d = smax(ell(q, vec3(0.080, 0.078, 0.086)), -0.012 - q.y, 0.012); d = min(d, smax(ell(q - vec3(0.018, -0.040, 0.0), vec3(0.064, 0.072, 0.074)), abs(q.y + 0.052) - 0.030, 0.010));
			d = min(d, smax(abs(torso(p) - 0.024) - 0.004, max(abs(p.y - 1.345 - 0.30 * p.x) - 0.013, -p.z), 0.003));
		} else {
			for (int i = 0; i < 3; i++) { float f = float(i); vec3 s = q - vec3(0.010 * f, -0.034 * f, 0.0); d = min(d, smax(abs(ell(s, vec3(0.094 - 0.008 * f, 0.086, 0.096 - 0.006 * f))) - 0.003, max(-0.014 - s.y, -0.075 - s.x), 0.003)); }
			vec3 s = p - vec3(0.118, 1.500, 0.0); s.xy = rot(s.xy, 0.25); d = min(d, rbox(s, vec3(0.0045, 0.040, 0.075), 0.004));
			d = min(d, smax(abs(torso(p) - 0.024) - 0.004, max(abs(p.y - 1.330 - 0.36 * p.x) - 0.013, -p.z), 0.003));
		}
		return d;
	}
	if (layer < 50) {                                                    // 목
		if (p.y < 1.05 || p.y > 1.75) return 0.12;
		if (layer == 45) {
			for (int i = 0; i < 2; i++) { vec3 q = w - vec3(0.0, 1.488 + 0.036 * float(i), 0.006 - 0.004 * float(i)); q.yz = rot(q.yz, 0.22 - 0.30 * float(i)); q.xy = rot(q.xy, 0.10 - 0.20 * float(i)); float t = length(q.xz * vec2(1.0, 0.92)) - 0.076 + 0.010 * float(i); d = smin(d, length(vec2(t, q.y * 0.86)) - 0.0265, 0.006); }
			vec3 a = w - vec3(0.040, 0.0, 0.0); float tail = cone(vec3(a.x * 0.55, a.y, a.z), vec3(0.0, 1.470, 0.082), vec3(0.010, 1.235, 0.134), 0.017, 0.019); tail = smax(tail, 1.232 - w.y, 0.004); d = smin(d, tail, 0.010);
			d -= 0.0040 * crease(w, vec3(10.0, 34.0, 10.0)) + 0.0010 * sin(w.y * 900.0 + w.x * 300.0);
		} else {
			d = cone(p, vec3(0.0, 1.455, -0.022), vec3(0.0, 1.565, -0.008), 0.074, 0.066); d = smin(d, smax(torso(p) - 0.018, length(p.xz) - 0.128 + 0.25 * max(p.z, 0.0) * 0.0, 0.006), 0.02); d = smax(d, p.y - 1.560 + 0.25 * p.z, 0.005); d = smax(d, 1.372 - p.y, 0.005);
			vec2 g = vec2(atan(w.x, w.z + 0.02) * 13.0, w.y * 120.0); g.x += step(0.5, fract(g.y * 0.5)) * 0.5; d -= 0.0022 * smoothstep(0.18, 0.02, abs(length(fract(g) - 0.5) - 0.30));
		}
		return d;
	}
	if (layer < 55) {                                                    // 머리에 쓰는 것
		if (p.y < 1.40) return 0.12;
		if (layer == 50) {
			d = ell(p - vec3(0.0, 1.688, -0.004), vec3(0.116, 0.128, 0.138)); d = smin(d, ell(p - vec3(0.0, 1.610, 0.048), vec3(0.088, 0.062, 0.096)), 0.05); d = smax(d, 1.556 - p.y, 0.012);
			float v = max(abs(p.y - 1.676 + 0.25 * max(p.x - 0.05, 0.0)) - 0.037, max(p.x - 0.100, -p.z)); d += 0.005 * smoothstep(0.004, -0.004, v); d = min(d, smax(d - 0.004, abs(v) - 0.0035, 0.002));
			for (int i = 0; i < 3; i++) d += 0.004 * smoothstep(0.004, 0.001, max(abs(p.y - 1.592 + 0.011 * float(i)) - 0.002, p.x - 0.026)) * step(0.0, p.z);
		} else if (layer == 51) {
			d = smax(ell(p - vec3(0.0, 1.722, -0.008), vec3(0.100, 0.094, 0.122)), 1.720 - p.y, 0.006); vec3 q = p - vec3(0.0, 1.718 - 0.9 * p.x * p.x, 0.012); q.yz = rot(q.yz, 0.10);
			d = min(d, smax((length(q.xz / vec2(0.114, 0.152)) - 1.0) * 0.11, abs(q.y) - 0.0042, 0.003)); d = smin(d, smax(ell(p - vec3(0.0, 1.724, -0.008), vec3(0.103, 0.101, 0.126)), max(abs(abs(p.x) - 0.022) - 0.007, 1.735 - p.y), 0.005), 0.005);
			d = min(d, cone(p, vec3(0.080, 1.700, 0.004), vec3(0.036, 1.562, 0.046), 0.0035, 0.0035)); d = min(d, cone(p, vec3(0.036, 1.562, 0.046), vec3(0.0, 1.548, 0.062), 0.0035, 0.0035));
		} else if (layer == 54) {                                         // 귀를 덮는 털모자
			d = ell(p - vec3(0.0, 1.722, -0.010), vec3(0.104, 0.104, 0.126)); d = smax(d, 1.690 - p.y, 0.008);
			float r = ell(p - vec3(0.0, 1.708, -0.006), vec3(0.118, 0.050, 0.140)); r = smax(r, 1.682 - p.y - 0.10 * max(-p.z, 0.0), 0.012); r = smin(r, smax(ell(p - vec3(0.0, 1.735, 0.092), vec3(0.082, 0.044, 0.046)), 1.700 - p.y, 0.008), 0.014);
			r = smin(r, ell(p - vec3(0.092, 1.632, -0.012), vec3(0.022, 0.070, 0.044)), 0.018); r = smin(r, smax(ell(p - vec3(0.0, 1.650, -0.086), vec3(0.086, 0.062, 0.036)), -0.02 - p.z * -1.0 - 0.02, 0.01), 0.012);
			d -= 0.0014 * crease(w, vec3(14.0)); d = min(d, r - 0.0100 * (fuzz(w * 0.9) - 0.4));
		} else if (layer == 52) {
			d = ell(p - vec3(0.0, 1.712, -0.010), vec3(0.106, 0.102, 0.130)); float edge = 1.700 - 0.045 * smoothstep(0.055, -0.02, p.z); d = smin(d, ell(p - vec3(0.0, edge + 0.004, -0.004), vec3(0.112, 0.016, 0.137)), 0.016); d = smax(d, edge - p.y, 0.004); d -= 0.0015 * crease(w, vec3(18.0));
			d = min(d, smax(ell(p - vec3(0.0, 1.712, -0.010), vec3(0.1085, 0.1045, 0.1325)), abs(p.y - 1.728) - 0.0085, 0.002));
			d = min(d, cone(p, vec3(0.082, 1.690, 0.010), vec3(0.040, 1.566, 0.048), 0.0050, 0.0045)); d = min(d, ell(p - vec3(0.0, 1.560, 0.074), vec3(0.030, 0.012, 0.014))); d = min(d, cone(p, vec3(0.040, 1.566, 0.048), vec3(0.020, 1.560, 0.074), 0.0042, 0.0042));
		} else {
			d = smax(ell(p - vec3(0.0, 1.665, 0.010), vec3(0.106, 0.150, 0.140)), max(1.548 - p.y, -0.030 - p.z), 0.008); d = smin(d, smax(ell(p - vec3(0.0, 1.720, -0.010), vec3(0.092, 0.092, 0.112)), 1.70 - p.y, 0.005), 0.008);
			d = min(d, rbox(p - vec3(0.0, 1.672, 0.142), vec3(0.058, 0.034, 0.014), 0.006)); d = max(d, -rbox(p - vec3(0.0, 1.672, 0.160), vec3(0.047, 0.023, 0.012), 0.003)); d = min(d, ell(p - vec3(0.107, 1.700, 0.0), vec3(0.012, 0.018, 0.018))); d += 0.0012 * crease(w, vec3(7.0));
		}
		return d;
	}
	if (layer < 60) {                                                    // 얼굴에 쓰는 것
		if (p.y < 1.40) return 0.12;
		if (layer == 55) {
			vec2 q = p.xy - vec2(0.0335, 1.6665); vec2 e = abs(q) - vec2(0.0225, 0.0165) + 0.010; float r = length(max(e, 0.0)) + min(max(e.x, e.y), 0.0) - 0.010; float z = p.z - 0.1010 + 4.0 * p.x * p.x;
			d = smax(abs(r) - 0.0020, abs(z) - 0.0024, 0.001); d = min(d, cone(p, vec3(0.0, 1.672, 0.1035), vec3(0.0115, 1.671, 0.1005), 0.0018, 0.0018)); return min(d, cone(p, vec3(0.056, 1.672, 0.088), vec3(0.0815, 1.668, -0.005), 0.0021, 0.0021));
		} else if (layer == 56) {
			float f = smax(ell(p - vec3(0.0, 1.670, 0.030), vec3(0.080, 0.110, 0.092)), max(abs(p.y - 1.672 + 0.012 * smoothstep(0.02, 0.0, p.x) * -1.0) - 0.0285, 0.020 - p.z), 0.008); d = f; float v = max(abs(p.y - 1.673) - 0.0195, p.x - 0.060); d += 0.004 * smoothstep(0.002, -0.002, v);
			return min(d, smax(skull(p, 0.012), abs(p.y - 1.680) - 0.0125, 0.003));
		} else if (layer == 57) {
			d = ell(p - vec3(0.0, 1.606, 0.064), vec3(0.050, 0.046, 0.060)); d = smin(d, cone(p, vec3(0.0, 1.652, 0.094), vec3(0.0, 1.615, 0.116), 0.017, 0.016), 0.026); d -= 0.0012 * smoothstep(0.25, 0.0, abs(fract(p.y * 70.0) - 0.5));
			float s = min(abs((p.y - 1.622) * 0.632 - (p.x - 0.040) * 0.775), abs((p.y - 1.592) * 0.885 - (p.x - 0.040) * 0.466)) - 0.0024;      // 귀에 거는 끈
			return min(d, smax(abs(head(p, false) - 0.0025) - 0.0022, max(s, max(0.036 - p.x, -0.004 - p.z)), 0.001));
		}
		d = ell(p - vec3(0.0, 1.645, 0.018), vec3(0.079, 0.098, 0.096)); d = smin(d, ell(p - vec3(0.0, 1.592, 0.072), vec3(0.040, 0.036, 0.046)), 0.03); d = smax(d, p.y - 1.728, 0.008); d = smax(d, -0.004 - p.z, 0.006);
		vec3 q = p - vec3(0.0345, 1.671, 0.100); q.xz = rot(q.xz, 0.30); d = smin(d, smax(length(q.xy) - 0.0290, abs(q.z) - 0.0120, 0.004), 0.004); d = max(d, -smax(length(q.xy) - 0.0220, abs(q.z - 0.012) - 0.0060, 0.001));
		vec3 f = p - vec3(0.052, 1.578, 0.094); f.xz = rot(f.xz, 0.65); d = min(d, smax(length(f.xy) - 0.0300, abs(f.z) - 0.0190, 0.004)); d = min(d, smax(length(f.xy) - 0.0325, abs(f.z - 0.010) - 0.0035, 0.002)); d = min(d, smax(length(p.xy - vec2(0.0, 1.590)) - 0.0170, abs(p.z - 0.118) - 0.0100, 0.003));
		return min(d, smax(skull(p, 0.011), min(abs(p.y - 1.695), abs(p.y - 1.640)) - 0.0070, 0.003));
	}
	if (layer == 63 || layer == 64) {                                    // 수염: 짧은 것, 가슴까지 내려온 것
		if (p.y < 1.36 || p.y > 1.72) return 0.12;
		float edge = 1.632 + 0.62 * max(p.x - 0.030, 0.0) + 0.5 * max(p.x - 0.058, 0.0);                       // 볼의 수염이 난 금
		d = nude(p, false) - 0.0085 * smoothstep(edge + 0.004, edge - 0.018, p.y) - 0.0005;
		d = smax(d, p.y - edge, 0.004); d = smax(d, 1.558 - p.y + 0.30 * max(0.070 - p.z, 0.0) + 0.012 * noise(vec3(w.x * 90.0, 1.0, 3.0)), 0.010); d = max(d, 0.006 - p.z);
		if (layer == 64) d = smin(d, smax(cone(vec3(p.x * 0.62, p.y, p.z), vec3(0.0, 1.580, 0.066), vec3(0.0, 1.452, 0.118), 0.034, 0.010), p.y - 1.590, 0.008), 0.016);
		d = smax(d, -ell(p - vec3(0.0, 1.5995, 0.100), vec3(0.0225, 0.0062, 0.030)), 0.003);                    // 입은 비워 둬요
		d -= 0.0040 * (noise(vec3(w.x * 210.0, w.y * 34.0, w.z * 60.0)) - 0.5);
		return d;
	}
	// 가방: 65~67 등 뒤의 짐, 68~70 앞으로 온 멜빵
	if (layer < 68 || layer == 71) {
		vec3 q = p; q.z = -p.z;
		if (layer == 71) {                                               // 가죽을 꿰매 만든 배낭과 말아 올린 덮개
			d = rbox(q - vec3(0.0, 1.215, 0.190), vec3(0.158, 0.205, 0.078), 0.070); d = smin(d, ell(q - vec3(0.0, 1.090, 0.200), vec3(0.150, 0.110, 0.096)), 0.03); d -= 0.0046 * crease(w, vec3(7.0, 9.0, 7.0));
			vec3 f = q - vec3(0.0, 1.370, 0.205); d = min(d, smax(rbox(f, vec3(0.162, 0.090, 0.082), 0.055), -0.075 - f.y + 0.9 * f.x * f.x, 0.008) - 0.0022 * crease(w, vec3(9.0)));
			d = min(d, smax(length((q - vec3(0.0, 1.462, 0.190)).yz) - 0.036, abs(q.x) - 0.172, 0.018));
			for (int i = 0; i < 2; i++) d = min(d, smax(d - 0.0050, max(abs(q.x - 0.070) - 0.0105, max(0.02 - q.z, 1.180 - q.y)), 0.002));
			d = min(d, cone(q, vec3(0.070, 1.225, 0.284), vec3(0.070, 1.205, 0.288), 0.013, 0.013));
		} else if (layer == 65) {
			d = rbox(q - vec3(0.0, 1.225, 0.185), vec3(0.150, 0.205, 0.070), 0.055); d = min(d, rbox(q - vec3(0.0, 1.135, 0.262), vec3(0.118, 0.090, 0.026), 0.022)); d -= 0.0020 * crease(w, vec3(9.0));
			d += 0.0022 * smoothstep(0.004, 0.001, abs(q.y - 1.335 + 1.6 * q.x * q.x)); d += 0.0022 * smoothstep(0.004, 0.001, abs(q.y - 1.200)) * step(0.262, q.z);
			d = min(d, length(vec2(length(vec2(q.x, q.y - 1.440)) - 0.026, q.z - 0.150)) - 0.0065);
		} else {
			bool army = layer == 67; vec3 h = army ? vec3(0.180, 0.255, 0.095) : vec3(0.150, 0.265, 0.090);
			d = rbox(q - vec3(0.0, 1.265, 0.200), h, 0.060); d = smin(d, rbox(q - vec3(0.0, 1.545 - (army ? 0.020 : 0.0), 0.195), vec3(h.x - 0.006, 0.050, 0.098), 0.040), 0.012);
			d = min(d, rbox(q - vec3(0.0, 1.160, 0.305), vec3(0.112, 0.105, 0.036), 0.026)); d = min(d, rbox(q - vec3(0.0, 1.250, 0.318), vec3(0.116, 0.022, 0.030), 0.010));
			d = min(d, rbox(q - vec3(h.x + 0.022, 1.150, 0.195), vec3(0.036, army ? 0.110 : 0.085, 0.060), 0.026)); d -= 0.0028 * crease(w, vec3(9.0));
			for (int i = 0; i < 2; i++) d = min(d, smax(d - 0.0040, max(abs(q.x - 0.075) - 0.0105, 0.02 - q.z), 0.002));
			if (army) d = min(d, rbox(q - vec3(0.0, 1.420, 0.302), vec3(0.092, 0.045, 0.026), 0.018));
			else { vec3 r = q - vec3(0.0, 0.952, 0.225); float c = smax(length(r.yz) - 0.066, abs(r.x) - 0.205, 0.016); c += 0.004 * smoothstep(0.004, 0.0, abs(fract(length(r.yz) * 62.0) - 0.5) * 0.016) * step(0.200, abs(r.x)); d = min(d, c); d = min(d, smax(length(r.yz) - 0.070, abs(abs(r.x) - 0.110) - 0.010, 0.003)); }
		}
		return d;
	}
	if (p.y < 0.95 || p.y > 1.7) return 0.12;
	float wide = layer == 68 ? 0.0195 : 0.0255; float s = torso(p) - 0.0335; float side = abs(p.x - strap_x(p.y)) - wide;
	d = smax(abs(s) - 0.0060, max(side, 1.090 - p.y), 0.005); d = smax(d, -p.z - 0.07, 0.005);
	d = min(d, smax(abs(s) - 0.0085, max(side + 0.005, abs(p.y - 1.225) - 0.012), 0.003));
	if (layer > 68) { d = min(d, smax(abs(s) - 0.0045, max(abs(p.y - 1.330) - 0.0090, p.x - 0.12), 0.003)); d = min(d, smax(abs(s) - 0.0100, max(abs(p.y - 1.330) - 0.0140, p.x - 0.020), 0.003)); d = min(d, smax(abs(torso(p) - 0.030) - 0.006, max(abs(p.y - 1.020) - 0.016, -0.06 - p.z), 0.004)); }
	return d;
}

struct Skin { vec3 col; float spec; float gloss; };
float band(float x, float w) { return smoothstep(w, w * 0.45, abs(x)); }
float weave(vec3 p, float k) { return 0.93 + 0.14 * noise(vec3(p.x * k, p.y * k * 0.35, p.z * k)); }
float dash(float x, float k) { return smoothstep(0.30, 0.42, abs(fract(x * k) - 0.5)); }

// 직업 옷의 색과 무늬
vec3 camo(vec3 w) { float a = noise(w * 19.0); float b = noise(w * 23.0 + 21.0); float c = noise(w * 34.0 + 47.0); vec3 k = vec3(0.395, 0.405, 0.275); if (b > 0.56) k = vec3(0.235, 0.275, 0.165); if (a > 0.60) k = vec3(0.300, 0.230, 0.145); if (c > 0.69) k = vec3(0.110, 0.120, 0.085); return k; }
vec3 plaid(vec3 w, vec3 base, vec3 a, vec3 b, float k) { float x = atan(w.x, w.z + 0.25) * 0.42; if (abs(w.x) > 0.19) x = w.z + w.x * 0.6; float u = fract(x * k); float v = fract(w.y * k); float s = step(u, 0.42) * 0.5 + step(v, 0.42) * 0.5; vec3 c = mix(base, a, s); float line = max(band(u - 0.70, 0.045), band(v - 0.70, 0.045)); return mix(c, b, 0.75 * line); }
vec3 silver(vec3 w) { return vec3(0.84, 0.86, 0.86) * (0.90 + 0.16 * step(0.5, fract((w.x + w.y) * 190.0)) ); }
void stitch(inout vec3 c, float d, float along) { c = mix(c, c * 1.55 + 0.03, band(d, 0.0012) * dash(along, 170.0)); }
Skin dress(vec3 w, vec3 p, bool front, float grime) {
	Skin s; s.spec = 0.05; s.gloss = 14.0; float s0 = bodice(p, 0.0); bool arm_ = p.x > 0.156 + 0.26 * max(1.31 - p.y, 0.0) && p.y > 0.86 && p.y < 1.47; float dirt = 0.90 + 0.14 * grime; float cloth = weave(w, 420.0); float placket = front ? 1.0 : 0.0;
	if (top_()) {
		vec3 main_ = vec3(0.6); vec3 trim = vec3(0.6);
		if (layer == 100) { main_ = vec3(0.120, 0.150, 0.235); trim = vec3(0.085, 0.105, 0.170); }
		else if (layer == 101) { main_ = vec3(0.700, 0.775, 0.865); trim = vec3(0.115, 0.145, 0.225); }
		else if (layer == 102) { main_ = vec3(0.560, 0.445, 0.270); trim = vec3(0.130, 0.125, 0.120); s.spec = 0.08; }
		else if (layer == 103) main_ = trim = camo(w);
		else if (layer == 104) { main_ = vec3(0.920, 0.925, 0.930); trim = main_; }
		else if (layer == 105) { main_ = vec3(0.285, 0.600, 0.580); trim = main_ * 0.82; }
		else if (layer == 106) main_ = trim = plaid(w, vec3(0.600, 0.150, 0.125), vec3(0.205, 0.085, 0.085), vec3(0.840, 0.760, 0.600), 15.0);
		else if (layer == 107) main_ = trim = vec3(0.355, 0.370, 0.395);
		else if (layer == 108) { main_ = vec3(0.165, 0.225, 0.340); trim = main_ * 0.72; }
		else if (layer == 109) { main_ = vec3(0.330, 0.355, 0.385); trim = vec3(0.830, 0.395, 0.090); }
		else if (layer == 110) { main_ = vec3(0.930, 0.930, 0.920); trim = main_; }
		else if (layer == 111) main_ = trim = plaid(w, vec3(0.820, 0.770, 0.640), vec3(0.560, 0.500, 0.360), vec3(0.300, 0.400, 0.300), 17.0);
		else if (layer == 112) { main_ = vec3(0.215, 0.235, 0.270); trim = vec3(0.900, 0.480, 0.100); }
		else if (layer == 113) { main_ = vec3(0.120, 0.250, 0.560); trim = vec3(0.930, 0.930, 0.930); s.spec = 0.16; s.gloss = 22.0; }
		else if (layer == 114) { main_ = vec3(0.600, 0.095, 0.140); trim = vec3(0.930, 0.920, 0.900); s.spec = 0.22; s.gloss = 20.0; }
		else if (layer == 115) { main_ = vec3(0.470, 0.490, 0.500); trim = main_ * 0.84; }
		else if (layer == 116) { main_ = vec3(0.095, 0.098, 0.110); trim = main_ * 0.80; }
		else if (layer == 117) { main_ = vec3(0.900, 0.890, 0.855); trim = main_; }
		else if (layer == 118) main_ = trim = mix(camo(w), vec3(0.350, 0.290, 0.170), 0.45);
		else { main_ = vec3(0.105, 0.130, 0.215); trim = main_; }
		vec3 c = main_; vec2 pocket = p.xy - vec2(0.078, 1.285); if (layer == 103) pocket = rot(pocket, 0.20); float pk = box2(pocket, vec2(0.036, 0.042), 0.006); float flap = box2(pocket - vec2(0.0, 0.034), vec2(0.038, 0.0135), 0.004);
		if (arm_) { float cuff = p.y - 0.952; if (!short_arm() && !bare_arm()) c *= 1.0 - 0.40 * band(cuff, 0.0024); if (short_arm() && p.y < 1.238) c *= 0.86; }
		if (neck_kind() == 1 && p.y > 1.40 && front && abs(s0 - 0.0070) < 0.0060 && leaf(p) < 0.0022) { c = main_ * 1.08; c *= 1.0 - 0.35 * band(leaf(p) + 0.004, 0.0014); }
		if (placket > 0.0 && (layer == 100 || layer == 101 || layer == 103 || layer == 106 || layer == 111 || layer == 117 || layer == 118 || layer == 109)) {
			c *= 1.0 - 0.30 * band(abs(w.x) - 0.0150, 0.0016) * step(p.y, 1.46); for (int i = 0; i < 6; i++) if (length(vec2(w.x, p.y - 1.430 + 0.085 * float(i))) < 0.0062) { c = layer == 101 || layer == 117 ? vec3(0.90) : main_ * 0.45 + 0.08; s.spec = 0.4; } }
		if (front && (layer == 100 || layer == 101 || layer == 103 || layer == 106 || layer == 108 || layer == 118)) { if (flap < 0.0) c = layer == 101 ? trim : main_ * 0.90; c *= 1.0 - 0.38 * max(band(flap, 0.0018), band(pk, 0.0018)); if (length(pocket - vec2(0.0, 0.028)) < 0.0048) { c = layer == 101 ? vec3(0.75) : vec3(0.60, 0.52, 0.34); s.spec = 0.6; } }
		if (layer == 100 || layer == 101) {
			if (p.y > 1.40 && abs(p.z + 0.004) < 0.0210 && p.x > 0.100 && p.x < 0.194 && s0 > -0.02) { c = trim; if (p.x > 0.150 && p.x < 0.178 && fract(p.x * 105.0) < 0.42) { c = vec3(0.86, 0.72, 0.34); s.spec = 0.5; } if (length(vec2(p.x - 0.112, p.z + 0.004)) < 0.0055) { c = vec3(0.85, 0.74, 0.40); s.spec = 0.8; } }
			vec2 b = w.xy - vec2(0.078, 1.352); float badge = layer == 100 ? length(b) - 0.0200 - 0.0035 * cos(atan(b.x, b.y) * 6.0) : max(abs(b.x) - 0.0170 + 0.35 * max(-b.y, 0.0), abs(b.y) - 0.0210);
			if (front && badge < 0.0005) { c = layer == 100 ? vec3(0.90, 0.70, 0.28) : vec3(0.80, 0.82, 0.86); s.spec = 1.1; s.gloss = 34.0; float ring = abs(length(b) - 0.0105); c *= mix(0.45, 1.0, smoothstep(0.0006, 0.0018, ring)); if (length(b) < 0.0070) c = layer == 100 ? vec3(0.16, 0.24, 0.44) : vec3(0.14, 0.20, 0.36); }
			if (front && abs(w.x + 0.078) < 0.030 && abs(p.y - 1.343) < 0.0072) { c = layer == 100 ? vec3(0.86, 0.70, 0.32) : vec3(0.10, 0.12, 0.17); s.spec = 0.5; if (fract(w.x * 170.0) > 0.45 && abs(p.y - 1.343) < 0.0032 && abs(w.x + 0.078) < 0.024) c = layer == 100 ? vec3(0.12) : vec3(0.9); }
			vec2 t = vec2(p.z + 0.006, p.y - 1.335); if (arm_ && p.x > 0.20) { float sh = max(abs(t.x) - 0.027 + 0.30 * max(-t.y, 0.0), abs(t.y) - 0.032); if (sh < 0.0) { c = layer == 100 ? vec3(0.85, 0.68, 0.28) : vec3(0.12, 0.16, 0.27); if (sh < -0.0035) c = layer == 100 ? vec3(0.10, 0.14, 0.26) : vec3(0.74, 0.77, 0.82); if (length(t) < 0.011) c = layer == 100 ? vec3(0.88, 0.72, 0.34) : vec3(0.60, 0.16, 0.14); } }
		}
		if (layer == 102) {
			float y = p.y; bool band_ = abs(y - 0.845) < 0.030 || abs(y - 1.205) < 0.030 && !arm_ || arm_ && (abs(y - 1.255) < 0.026 || abs(y - 1.005) < 0.026); float m = arm_ ? min(abs(y - 1.255), abs(y - 1.005)) : min(abs(y - 0.845), abs(y - 1.205));
			if (band_) { c = vec3(0.800, 0.870, 0.170); if (m < 0.0125) { c = silver(w); s.spec = 0.7; s.gloss = 20.0; } }
			if (p.y > 1.470 || arm_ && p.y < 0.955) c = trim; c *= 1.0 - 0.45 * band(w.x - 0.034, 0.0022) * placket * step(p.y, 1.46); for (int i = 0; i < 4; i++) if (front && box2(w.xy - vec2(0.006, 1.390 - 0.140 * float(i)), vec2(0.0305, 0.0090), 0.004) < 0.0 && !band_) { c = vec3(0.66, 0.68, 0.70); s.spec = 0.9; }
			if (front && abs(box2(p.xy - vec2(0.108, 0.885), vec2(0.052, 0.058), 0.010)) < 0.0016) c *= 0.55;
		}
		if (layer == 103) { c *= 1.0 - 0.4 * band(w.x - 0.022, 0.0020) * placket; if (front && abs(p.y - 1.346) < 0.0085 && abs(p.x - 0.078) < 0.036) { c = vec3(0.185, 0.200, 0.130); if (abs(p.y - 1.346) < 0.0034 && fract(w.x * 150.0) > 0.42 && abs(p.x - 0.078) < 0.028) c = vec3(0.09, 0.09, 0.07); } float lp = box2(p.xy - vec2(0.100, 0.960), vec2(0.046, 0.050), 0.008); if (front) c *= 1.0 - 0.4 * band(lp, 0.0018);
			if (arm_ && w.x > 0.0 && p.x > 0.2 && abs(p.y - 1.330) < 0.020 && abs(p.z + 0.004) < 0.026) c = vec3(0.17, 0.19, 0.12) + 0.14 * step(abs(p.y - 1.330), 0.006); }
		if (lapel()) {
			float v = p.x - vee_x(p.y); if (front && v < 0.0015 && p.y > 1.165 && !arm_) { c = layer == 104 ? vec3(0.560, 0.700, 0.850) : vec3(0.930, 0.930, 0.920); c *= 1.0 - 0.3 * band(abs(w.x) - 0.014, 0.0014); } else if (front && abs(s0 - 0.0065) < 0.0052 && v < 0.050 && p.y > 1.17) c = main_ * (layer == 104 ? 0.985 : 1.12);
			if (front && p.y < 1.17) { c *= 1.0 - 0.35 * band(w.x - 0.006, 0.0020); for (int i = 0; i < 3; i++) if (length(vec2(w.x + 0.010, p.y - 1.135 + 0.110 * float(i))) < 0.0082) { c = layer == 104 ? vec3(0.78) : vec3(0.84, 0.68, 0.30); s.spec = 0.7; } }
			if (layer == 104 && front) { c *= 1.0 - 0.28 * max(band(box2(p.xy - vec2(0.116, 0.890), vec2(0.050, 0.062), 0.010), 0.0016), band(box2(w.xy - vec2(0.098, 1.270), vec2(0.036, 0.042), 0.006), 0.0016)); for (int i = 0; i < 2; i++) if (box2(w.xy - vec2(0.088 + 0.016 * float(i), 1.308), vec2(0.0045, 0.024), 0.003) < 0.0 && s0 > 0.005) c = i == 0 ? vec3(0.12, 0.20, 0.52) : vec3(0.60, 0.12, 0.12);
				if (abs(w.x + 0.098) < 0.027 && abs(p.y - 1.270) < 0.0165) { c = vec3(0.90, 0.92, 0.94); if (p.y > 1.277) c = vec3(0.16, 0.44, 0.62); if (abs(p.y - 1.266) < 0.0022 && abs(w.x + 0.098) < 0.018) c = vec3(0.25); } }
			if (layer == 119 && front && !arm_ && v > 0.05) { vec2 b = w.xy - vec2(0.108, 1.235); float sh = max(abs(b.x) - 0.0180 + 0.35 * max(-b.y, 0.0), abs(b.y) - 0.0210); if (sh < 0.0) { c = vec3(0.86, 0.70, 0.32); if (sh < -0.0026) c = mix(vec3(0.55, 0.10, 0.13), vec3(0.92), step(0.0, b.x * b.y)); } }
			if (layer == 104 && scope_d(w) < 0.0015) { bool disc = length(w.xy - vec2(0.062, 1.222)) < 0.019; c = disc ? vec3(0.78, 0.80, 0.82) : vec3(0.10, 0.11, 0.13); s.spec = disc ? 1.0 : 0.4; }
		}
		if (tied() && front) {
			float wide = mix(0.0135, 0.0300, smoothstep(1.46, 1.06, p.y)); float low = lapel() || layer == 117 ? 1.10 : 1.035; bool on_ = abs(w.x) < wide + 0.0012 && p.y < 1.462 && p.y > low + 0.7 * abs(w.x) || abs(p.y - 1.470) < 0.0155 && abs(w.x) < 0.0178; bool seen = !vested() || over_vest(p) > 0.0015;
			if (on_ && seen) { c = layer == 119 ? mix(vec3(0.58, 0.10, 0.13), vec3(0.88, 0.74, 0.36), step(0.74, fract((w.y + w.x * 0.8) * 34.0))) : (layer == 104 ? mix(vec3(0.16, 0.20, 0.34), vec3(0.42, 0.50, 0.70), step(0.80, fract((w.y + w.x) * 60.0))) : (layer == 117 ? vec3(0.45, 0.12, 0.13) : vec3(0.055, 0.060, 0.075))); s.spec = 0.16; if ((layer == 100 || layer == 101) && abs(p.y - 1.225) < 0.0042) { c = vec3(0.84, 0.72, 0.40); s.spec = 1.0; } c *= 1.0 - 0.35 * band(p.y - 1.452, 0.0024); }
		}
		if (layer == 105) { if (front) { float v = max(p.x - 0.55 * (p.y - 1.345), 1.345 - p.y); if (abs(v) < 0.012 && p.y > 1.32) c = trim; c *= 1.0 - 0.30 * max(band(box2(w.xy - vec2(0.078, 1.265), vec2(0.036, 0.042), 0.006), 0.0016), band(box2(p.xy - vec2(0.100, 0.945), vec2(0.046, 0.050), 0.006), 0.0016)); if (abs(w.x - 0.080) < 0.021 && abs(p.y - 1.262) < 0.013) { c = vec3(0.92); if (p.y > 1.266) c = vec3(0.78, 0.22, 0.24); } } if (arm_ && p.y < 1.240) c = trim; }
		if (layer == 108) { float z = abs(w.x); if (front && z < 0.0045) { c = mix(vec3(0.70), vec3(0.25), step(0.5, fract(p.y * 190.0))); s.spec = 0.7; } if (front && abs(w.x + 0.078) < 0.030 && abs(p.y - 1.350) < 0.0110) { c = vec3(0.90, 0.88, 0.82); if (abs(p.y - 1.350) < 0.0035 && fract(w.x * 120.0) > 0.45 && abs(w.x + 0.078) < 0.022) c = vec3(0.60, 0.10, 0.10); } c = mix(c, vec3(0.060, 0.055, 0.050), 0.60 * smoothstep(0.58, 0.72, noise(w * 9.0 + 5.0) * 0.6 + noise(w * 27.0) * 0.4)); }
		if (layer == 109) { if (p.y > 1.365 + 0.10 * p.x) c = trim; if (arm_ && p.y > 1.295) c = trim; if (abs(p.y - 1.215) < 0.0165 && !arm_ || arm_ && abs(p.y - 1.215) < 0.0165) { c = silver(w); s.spec = 0.6; } c *= 1.0 - 0.45 * band(w.x, 0.0026) * placket; if (front && box2(w.xy - vec2(0.080, 1.300), vec2(0.022, 0.026), 0.003) < 0.0) { c = vec3(0.92, 0.80, 0.16); vec2 b = w.xy - vec2(0.080, 1.300); if (abs(b.x - 0.25 * b.y * sign(b.y) * 0.0 - 0.006 * step(0.0, b.y) + 0.006 * step(b.y, 0.0) + 0.3 * b.y) < 0.0045 && abs(b.y) < 0.019) c = vec3(0.10); } }
		if (layer == 110) {
			if (front) { c *= 1.0 - 0.28 * band(w.x - 0.072, 0.0018) * step(p.y, 1.44); for (int i = 0; i < 5; i++) if (length(vec2(abs(w.x) - 0.052 - 0.012 * smoothstep(1.15, 1.40, p.y), p.y - 1.400 + 0.085 * float(i))) < 0.0095 && p.y > 1.01) { c = vec3(0.10); s.spec = 0.4; } }
			if (apron(p) < 0.0016) { c = vec3(0.165, 0.175, 0.200); if (p.y > 0.985) c *= 0.75; float a = box2(p.xy - vec2(0.0, 0.860), vec2(0.082, 0.060), 0.008); c *= 1.0 - 0.4 * band(a, 0.0018); c = mix(c, vec3(0.42, 0.30, 0.20), 0.14 * smoothstep(0.62, 0.74, noise(w * 12.0))); }
			vec3 n = w - vec3(0.0, 1.492, 0.004); n.yz = rot(n.yz, 0.24); if (length(vec2(length(n.xz * vec2(1.0, 0.94)) - 0.076, n.y * 0.9)) < 0.0165 || front && p.x < 0.007 + 0.28 * (1.475 - p.y) && p.y > 1.393 && p.y < 1.478) c = vec3(0.700, 0.150, 0.130);
		}
		if (layer == 111 && bib(p) < 0.0016) { float fade = noise(w * 6.0); c = mix(vec3(0.215, 0.300, 0.460), vec3(0.330, 0.430, 0.590), smoothstep(0.35, 0.75, fade)) * weave(w, 700.0); float bp = box2(w.xy - vec2(0.0, 1.190), vec2(0.056, 0.046), 0.008); if (front) { c *= 1.0 - 0.35 * band(bp, 0.0018); c = mix(c, vec3(0.78, 0.58, 0.30), 0.8 * band(bp + 0.005, 0.0013) * dash(w.x + w.y, 170.0)); c = mix(c, vec3(0.78, 0.58, 0.30), 0.7 * band(p.y - 1.300, 0.0013) * dash(w.x, 170.0) * step(p.x, 0.10)); } if (front && length(p.xy - vec2(0.088, 1.290)) < 0.0120) { c = vec3(0.80, 0.62, 0.30); s.spec = 1.0; } }
		if (layer == 113) { if (arm_ && abs(abs(p.z + 0.004) - 0.011) < 0.0055 && p.x > 0.20) c = trim; if (p.y > 1.370 - 0.35 * p.x && !arm_) c = mix(c, trim, step(0.0, 1.384 - 0.35 * p.x - p.y)); if (front && abs(w.x) < 0.0042) { c = mix(vec3(0.85), vec3(0.35), step(0.5, fract(p.y * 190.0))); s.spec = 0.7; } if (p.y < 0.918) c *= 0.7; if (front && length(w.xy - vec2(0.084, 1.318)) < 0.0145) c = trim; }
		if (layer == 114) { float v = p.y - 1.235 - 0.85 * abs(p.x); if (abs(v) < 0.022) c = trim; if (abs(v - 0.036) < 0.005) { c = vec3(0.86, 0.70, 0.30); s.spec = 0.5; } if (p.x > 0.118 && p.y < 1.25) c = vec3(0.120, 0.130, 0.240); }
		if (layer == 115 || layer == 116) { float k = max(box2(p.xy - vec2(0.0, 1.000), vec2(0.118, 0.066), 0.010), p.x - 0.118 + 0.85 * max(p.y - 1.000, 0.0)); if (front) { c *= 1.0 - 0.40 * band(k, 0.0020); if (abs(p.x - 0.026 - 0.02 * (1.44 - p.y)) < 0.0042 && p.y > 1.295 && p.y < 1.447) c = layer == 115 ? vec3(0.88) : vec3(0.30); } if (p.y < 0.930 || arm_ && p.y < 0.955) c = trim * (0.88 + 0.2 * step(0.5, fract((w.x + w.z) * 110.0))); c *= 0.94 + 0.12 * fuzz(w); }
		if (vested() && over_vest(p) < 0.0016) {
			float hem = layer == 117 ? 0.915 : 0.90;
			if (layer == 107) { c = vec3(0.960, 0.430, 0.060); float m = min(abs(p.y - 1.040), min(abs(p.y - 1.160), p.y > 1.16 ? abs(p.x - 0.104) : 1.0)); if (m < 0.0235) c = vec3(0.860, 0.930, 0.150); if (m < 0.0150) { c = silver(w); s.spec = 0.8; s.gloss = 18.0; } }
			else if (layer == 117) { c = vec3(0.330, 0.245, 0.175) * (0.90 + 0.20 * step(0.5, fract(w.x * 55.0))); if (front) { for (int i = 0; i < 4; i++) if (length(vec2(w.x - 0.006, p.y - 1.215 + 0.075 * float(i))) < 0.0080) { c = vec3(0.14, 0.10, 0.08); s.spec = 0.5; } c *= 1.0 - 0.45 * band(abs(p.y - 1.085 - 0.10 * p.x) , 0.0035) * step(0.055, p.x) * step(p.x, 0.118); if (w.x > 0.0 && abs(p.y - 1.085 + 0.030 * sin(clamp((w.x - 0.008) / 0.075, 0.0, 1.0) * 3.1416)) < 0.0030 && w.x < 0.084) { c = vec3(0.90, 0.74, 0.32); s.spec = 1.0; } } }
			else if (layer == 118) { c = vec3(0.930, 0.350, 0.055); if (front) { for (int i = 0; i < 4; i++) if (abs(p.x - 0.052 - 0.021 * float(i)) < 0.0090 && abs(p.y - 1.250) < 0.032) { c = p.y < 1.236 ? vec3(0.82, 0.66, 0.30) : vec3(0.62, 0.10, 0.09); s.spec = 0.4; } c *= 1.0 - 0.4 * band(box2(p.xy - vec2(0.100, 1.020), vec2(0.050, 0.060), 0.010), 0.0018); } }
			else { c = main_ * 1.05; if (p.y > 1.335 - 0.25 * p.x) c = trim; else if (p.y > 1.325 - 0.25 * p.x) c = vec3(0.92); if (front && box2(w.xy - vec2(0.080, 1.240), vec2(0.026, 0.021), 0.004) < 0.0) { c = vec3(0.86, 0.70, 0.46); if (abs(w.x - 0.080) < 0.0035 || abs(p.y - 1.250) < 0.0022) c = vec3(0.50, 0.34, 0.18); } }
			if (front && layer != 117) { c *= 1.0 - 0.5 * band(w.x, 0.0026); } c *= 1.0 - 0.3 * band(p.y - hem - 0.008, 0.0016);
		}
		if (layer == 112 && over_vest(p) > 0.0016 && (p.y > 1.45 || arm_ && p.y < 1.240)) c = trim;
		if (belted()) {
			int k = 0; float gd = gear_d(w, k); float bd = belt_d(p, 0.0);
			if (bd < 0.0062 && abs(p.y - 0.980) < 0.0225 && bd > -0.006 && p.x < 0.20) { c = layer == 106 || layer == 109 ? vec3(0.420, 0.270, 0.150) : vec3(0.065, 0.066, 0.072); s.spec = 0.35; c *= 1.0 - 0.4 * band(abs(p.y - 0.980) - 0.0155, 0.0016); if (front && box2(w.xy - vec2(0.0, 0.980), vec2(0.0265, 0.0205), 0.004) < 0.001) { c = layer == 100 ? vec3(0.88, 0.70, 0.32) : vec3(0.74, 0.75, 0.77); s.spec = 1.1; if (box2(w.xy - vec2(0.0, 0.980), vec2(0.0185, 0.0125), 0.003) < 0.0 && layer != 100) { c *= 0.35; } } }
			if (gd < 0.0018) { bool tool = layer == 106 || layer == 109; c = k == 1 ? (tool ? vec3(0.450, 0.290, 0.160) * (0.8 + 0.4 * grime) : vec3(0.075, 0.076, 0.082)) : (k == 2 ? vec3(0.16, 0.165, 0.175) : (k == 3 ? vec3(0.62, 0.42, 0.22) : (k == 4 ? vec3(0.80, 0.18, 0.12) : vec3(0.92, 0.72, 0.14)))); s.spec = k == 2 ? 0.7 : 0.30; }
		}
		s.col = c * cloth * dirt;
	} else if (layer < 140) {
		vec3 c = layer == 130 ? vec3(0.090, 0.102, 0.142) : (layer == 131 ? vec3(0.560, 0.445, 0.270) : (layer == 132 ? camo(w) : (layer == 133 ? vec3(0.275, 0.585, 0.565) : (layer == 134 ? vec3(0.305, 0.315, 0.335) : (layer == 135 ? vec3(0.165, 0.225, 0.340) : (layer == 136 ? vec3(0.90) : vec3(0.105, 0.130, 0.220)))))));
		if (layer == 136) { float a = atan(p.z, p.x - 0.105) * 0.062; c = mix(vec3(0.90, 0.90, 0.88), vec3(0.20, 0.21, 0.24), 0.5 * step(0.5, fract(a * 62.0)) + 0.5 * step(0.5, fract(p.y * 62.0))); }
		if (layer == 131) { if (abs(p.y - 0.235) < 0.032) { c = vec3(0.800, 0.870, 0.170); if (abs(p.y - 0.235) < 0.013) { c = silver(w); s.spec = 0.7; } } if (abs(p.y - 0.490) < 0.076 && p.z > 0.03) c = vec3(0.13, 0.125, 0.12); }
		if (layer == 137 && p.x > 0.125 && abs(abs(p.z) - 0.010) < 0.0055) c = vec3(0.92);
		if (layer == 135) c = mix(c, vec3(0.060, 0.055, 0.050), 0.65 * smoothstep(0.56, 0.70, noise(w * 8.0 + 3.0) * 0.6 + noise(w * 25.0) * 0.4));
		if (layer == 130 && p.x > 0.14 && abs(p.z - 0.004) < 0.0048) c = vec3(0.045, 0.050, 0.070);
		float pocket = length(vec2(p.x - 0.158, p.y - 0.972)) - 0.066; if (front && layer != 131 && layer != 133 && layer != 137) c *= 1.0 - 0.40 * band(pocket, 0.0020) * step(p.y, 0.955); if (front && layer != 133 && layer != 137) c *= 1.0 - 0.45 * band(w.x, 0.0020) * step(0.80, p.y); c *= 1.0 - 0.40 * band(p.y - 0.956, 0.0022);
		if (layer == 133 || layer == 137) { if (front && abs(p.x - 0.012 - 0.10 * (0.955 - p.y)) < 0.0034 && p.y > 0.865) c = vec3(0.88); }
		s.col = c * cloth * dirt; s.col = mix(s.col, s.col * vec3(0.78, 0.70, 0.60), 0.4 * smoothstep(0.30, 0.05, p.y) * grime);
	} else if (layer < 150) {
		vec3 q = shoe(p); if (layer == 145) { s.col = vec3(0.058, 0.056, 0.060); s.spec = 0.95; s.gloss = 34.0; if (q.y < 0.019) { s.col = vec3(0.035); s.spec = 0.2; } if (abs(length((q.xz - vec2(0.002, 0.095)) / vec2(0.036, 0.040)) - 1.0) * 0.036 < 0.0012 && q.y > 0.05) s.col *= 0.3; }
		else { vec3 rim_ = layer == 147 ? vec3(0.86, 0.72, 0.14) : vec3(0.46, 0.36, 0.20); s.col = (layer == 147 ? vec3(0.075, 0.075, 0.080) : vec3(0.165, 0.265, 0.190)) * (0.86 + 0.24 * grime); s.spec = 0.60; s.gloss = 26.0; if (q.y < 0.036) { s.col = rim_; s.spec = 0.1; } if (abs(p.y - 0.362) < 0.0135) s.col = rim_; s.col = mix(s.col, vec3(0.36, 0.28, 0.19), 0.6 * smoothstep(0.14, 0.02, p.y) * grime); }
	} else {
		if (layer == 150) { s.col = vec3(0.085, 0.105, 0.170) * cloth; if (p.y < 1.752 && p.z < 0.118) s.col *= 0.72; if (p.z > 0.06 && p.y < 1.703) { s.col = vec3(0.035); s.spec = 1.1; s.gloss = 40.0; } if (abs(p.y - 1.708) < 0.0058 && p.z > 0.0 && p.z < 0.125) { s.col = vec3(0.88, 0.70, 0.30); s.spec = 1.0; } vec2 b = w.xy - vec2(0.0, 1.772); if (p.z > 0.05 && length(b) < 0.0240 && p.y > 1.750) { s.col = vec3(0.90, 0.72, 0.30); s.spec = 1.1; if (length(b) < 0.0085) s.col = vec3(0.20, 0.30, 0.52); } }
		else if (layer == 152) { s.col = vec3(0.720, 0.115, 0.080) * (0.90 + 0.14 * grime); s.spec = 0.8; s.gloss = 40.0; vec3 q = w - vec3(0.0, 1.772, 0.128); q.yz = rot(q.yz, -0.28); if (rbox(q, vec3(0.032, 0.038, 0.0055), 0.005) < 0.0015) { s.col = vec3(0.90, 0.72, 0.26); if (abs(q.x) < 0.020 && abs(q.y) < 0.024) s.col = vec3(0.12); if (max(abs(q.x) - 0.0055, abs(q.y) - 0.017) < 0.0 || max(abs(q.y) - 0.0055, abs(q.x) - 0.014) < 0.0) s.col = vec3(0.92, 0.90, 0.85); } if (p.y < 1.690) { s.col = vec3(0.10); s.spec = 0.1; } }
		else if (layer == 154) { s.col = vec3(0.940, 0.940, 0.935); if (abs(p.y - 1.766) < 0.0030) s.col *= 0.80; }
		else if (layer == 155) { vec2 h = vec2(atan(w.x, w.z), length(w.xz + vec2(0.0, 0.008))); s.col = vec3(0.820, 0.660, 0.370) * (0.78 + 0.26 * step(0.5, fract(h.x * 30.0 + step(0.5, fract(h.y * 130.0)) * 0.5)) + 0.16 * noise(w * 60.0)); if (abs(p.y - 1.727) < 0.0135 && h.y < 0.132) s.col = vec3(0.34, 0.15, 0.10); }
		else if (layer == 157) s.col = vec3(0.110, 0.112, 0.125) * (0.70 + 0.5 * smoothstep(-0.4, 0.6, sin(atan(p.x, p.z) * 76.0))) * (0.9 + 0.2 * fuzz(w));
		else if (layer == 153) { s.col = camo(w) * cloth; if (p.z > 0.06 && length(w.xy - vec2(0.0, 1.757)) < 0.0125) s.col = vec3(0.13, 0.14, 0.10); s.col *= 1.0 - 0.35 * band(p.y - 1.727, 0.0018); }
		else {
			vec3 base_ = layer == 151 ? vec3(0.100, 0.125, 0.200) : (layer == 156 ? vec3(0.215, 0.235, 0.270) : vec3(0.930, 0.350, 0.055)); s.col = base_ * cloth; if (p.z > 0.115 && p.y < 1.712 && layer != 158) s.col = layer == 156 ? vec3(0.890, 0.470, 0.095) : base_ * 0.8; s.col *= 1.0 - 0.30 * band(p.x, 0.0016) * step(1.712, p.y); s.col *= 1.0 - 0.25 * band(p.x - 0.060 * sqrt(max(1.0 - pow((p.y - 1.716) / 0.1, 2.0), 0.0)), 0.0014) * step(1.712, p.y); vec2 b = w.xy - vec2(0.0, 1.752);
			if (p.z > 0.05 && layer == 151) { float sh = max(abs(b.x) - 0.0205 + 0.30 * max(-b.y, 0.0), abs(b.y) - 0.0210); if (sh < 0.0006) { s.col = vec3(0.80, 0.82, 0.86); s.spec = 0.9; if (sh < -0.0035) s.col = vec3(0.14, 0.20, 0.36); if (length(b) < 0.0080) s.col = vec3(0.84, 0.72, 0.38); } }
			if (p.z > 0.05 && layer == 156 && box2(b, vec2(0.031, 0.018), 0.005) < 0.0006) { s.col = vec3(0.94); if (abs(b.y) < 0.0085 && abs(b.x) < 0.011) s.col = vec3(0.66, 0.46, 0.25); if (abs(b.x) < 0.0020 && abs(b.y) < 0.0085) s.col = vec3(0.35, 0.22, 0.12); }
		}
		s.col *= dirt;
	}
	return s;
}

Skin paint(vec3 w, vec3 n) {
	w = shape(w); vec3 p = mirror(w); Skin s; s.spec = 0.06; s.gloss = 12.0; s.col = vec3(0.6); float grime = noise(w * 7.0 + 3.0) * 0.6 + noise(w * 23.0) * 0.4;
	bool front = n.z > -0.2;
	if (layer >= 100) return dress(w, p, front && p.z > 0.0, grime);
	if (layer == 19 || layer == 73) {
		bool army = layer == 73; s.col = (army ? vec3(0.262, 0.290, 0.205) : vec3(0.900, 0.905, 0.880)) * weave(w, 160.0) * (0.86 + 0.20 * grime); s.spec = army ? 0.12 : 0.30; s.gloss = 24.0;
		float e = rbox(p - vec3(0.0, 1.672, 0.095), vec3(0.070, army ? 0.026 : 0.052, 0.050), 0.022);
		if (p.z > 0.06 && e < 0.004) { s.col = army ? vec3(0.42, 0.20, 0.06) : vec3(0.075, 0.130, 0.160); s.col *= 0.7 + 0.9 * smoothstep(1.62, 1.72, p.y + 0.3 * w.x); s.spec = 1.0; s.gloss = 70.0; }
		else if (p.z > 0.06 && e < 0.012 && p.y > 1.56) { s.col = vec3(0.12); s.spec = 0.4; }
		if (p.y < 1.60 && p.y > 1.54 && p.z > 0.105) { s.col = vec3(0.16, 0.17, 0.18); s.spec = 0.4; if (length(p.xy - vec2(0.046, 1.566)) < 0.017) s.col *= 0.5 + step(0.5, fract(p.y * 260.0)); }
		if (p.x > 0.20 && p.y < 0.93 && hand(p, 0.0) < 0.012) { s.col = army ? vec3(0.09, 0.095, 0.09) : vec3(0.20, 0.36, 0.50); s.spec = 0.35; }
		if (p.x > 0.20 && abs(p.y - 0.945) < 0.020) { s.col = vec3(0.30, 0.32, 0.34); s.spec = 0.7; }
		if (p.y < 0.255) { s.col = army ? vec3(0.085, 0.085, 0.08) : vec3(0.90, 0.66, 0.16) * (0.8 + 0.3 * grime); s.spec = 0.35; if (p.y < 0.030) s.col *= 0.4; }
		if (abs(p.y - 0.985) < 0.019 && torso(p) > 0.030 && p.x < 0.2) { s.col = vec3(0.14, 0.14, 0.15); s.spec = 0.3; if (front && p.x < 0.026) { s.col = vec3(0.62); s.spec = 0.9; } }
		if (front && p.y > 1.02 && p.y < 1.46 && !army) { if (abs(w.x - 0.030 - 0.10 * (1.46 - p.y)) < 0.0045) { s.col = vec3(0.30); s.spec = 0.6; } if (abs(p.y - 1.335) < 0.013 && w.x < -0.050 && w.x > -0.118) s.col = vec3(0.80, 0.42, 0.10); }
		if (!army && (abs(p.y - 0.62) < 0.012 && p.x < 0.22 || p.x > 0.17 && abs(p.y - 1.215) < 0.012)) s.col = vec3(0.86, 0.50, 0.12);
		if (army && p.z > 0.0 && p.y < 1.385 && p.y > 1.14 && p.x < 0.13) { s.col = vec3(0.215, 0.235, 0.180) * (0.8 + 0.4 * grime); s.spec = 0.22; s.col *= 1.0 - 0.4 * band(fract(p.y * 22.0) - 0.5, 0.10); if (front && abs(p.y - 1.345) < 0.012 && p.x < 0.05) s.col = vec3(0.62, 0.60, 0.46); }
		if (army && (p.y > 1.345 && p.x > 0.15 || p.z > 0.045 && abs(p.y - 0.5) < 0.085)) { s.col = vec3(0.150, 0.160, 0.130) * (0.8 + 0.4 * grime); s.spec = 0.35; }
		if (p.z < -0.125 && p.y > 1.05 && p.y < 1.42 && p.x < 0.1) { s.col = army ? vec3(0.16, 0.17, 0.14) : vec3(0.86, 0.50, 0.12); s.spec = 0.3; }
	} else if (layer == 10) {
		s.col = vec3(0.70, 0.235, 0.185) * weave(w, 420.0) * (0.86 + 0.24 * grime); float c = ell(p - vec3(0.0, 1.520, 0.022), vec3(0.086, 0.074, 0.100)); s.col *= mix(0.72, 1.0, smoothstep(0.0, 0.0022, abs(c - 0.002)));
		s.col *= 1.0 - 0.35 * band(p.y - 0.922, 0.0022); s.col *= 1.0 - 0.30 * band(p.x - 0.150 - 2.2 * pow(p.y - 1.360, 2.0), 0.0020) * step(1.28, p.y);
	} else if (layer == 11) {
		s.col = vec3(0.30, 0.200, 0.135) * (0.70 + 0.62 * grime); s.col = mix(s.col, vec3(0.44, 0.32, 0.23), 0.35 * smoothstep(0.60, 0.75, noise(w * 40.0) * 0.5 + grime * 0.5)); s.spec = 0.34; s.gloss = 22.0;
		float z = abs(w.x - 0.004); if (front && z < 0.0055 && p.y < 1.462) { s.col = mix(vec3(0.62, 0.58, 0.48), vec3(0.25), step(0.5, fract(p.y * 190.0))); s.spec = 0.8; }
		s.col *= 1.0 - 0.45 * band(p.x - 0.150 - 2.2 * pow(p.y - 1.350, 2.0), 0.0025) * step(1.27, p.y); s.col *= 1.0 - 0.5 * band(p.y - 0.957, 0.0022);
		float pk = abs(p.y - 1.055 - 0.85 * (p.x - 0.09)); if (front && p.x > 0.062 && p.x < 0.122) { s.col = mix(s.col, vec3(0.55, 0.52, 0.44), band(pk, 0.0035)); s.col *= 1.0 - 0.5 * band(pk - 0.0060, 0.0025); }
	} else if (layer == 12) {
		s.col = vec3(0.86, 0.66, 0.17) * (0.90 + 0.16 * grime); s.spec = 0.42; s.gloss = 30.0; s.col *= 1.0 - 0.35 * band(w.x - 0.032, 0.0022) * step(p.y, 1.46) * float(front);
		for (int i = 0; i < 6; i++) if (front && length(vec2(w.x - 0.012, p.y - 1.40 + 0.115 * float(i))) < 0.0085) { s.col = vec3(0.92, 0.90, 0.82); s.spec = 0.8; }
		s.col *= 1.0 - 0.4 * band(p.x - 0.152 - 2.2 * pow(p.y - 1.350, 2.0), 0.0022) * step(1.27, p.y); if (front && p.x > 0.070 && p.x < 0.160) { s.col *= 1.0 - 0.45 * band(p.y - 0.930, 0.0025); s.col *= 1.0 - 0.3 * band(p.y - 0.905, 0.0018); }
	} else if (layer == 18) {
		float tone = noise(w * vec3(9.0, 5.0, 9.0)); s.col = mix(vec3(0.33, 0.225, 0.145), vec3(0.52, 0.385, 0.255), smoothstep(0.35, 0.68, tone)) * (0.55 + 0.72 * fuzz(w * vec3(1.0, 0.45, 1.0))) * (0.88 + 0.2 * grime); s.spec = 0.03;
		if (front && p.x < 0.022 && p.y < 1.462) s.col = vec3(0.40, 0.265, 0.155) * (0.8 + 0.4 * grime); for (int i = 0; i < 4; i++) if (front && length(vec2(w.x - 0.012, p.y - 1.36 + 0.125 * float(i))) < 0.0105) { s.col = vec3(0.80, 0.72, 0.56); s.spec = 0.4; }
		if ((p.y > 1.462 && p.x < 0.108) || p.y < 0.880 || (p.x > 0.24 && p.y < 0.955)) s.col = vec3(0.78, 0.70, 0.57) * (0.62 + 0.55 * fuzz(w));
	} else if (layer == 13) {
		s.col = vec3(0.86, 0.80, 0.68) * (0.80 + 0.32 * fuzz(w)) * (0.88 + 0.2 * grime); s.spec = 0.0; if (front && abs(w.x - 0.004) < 0.0050 && p.y < 1.462) s.col = mix(vec3(0.42, 0.33, 0.24), vec3(0.24, 0.18, 0.13), step(0.5, fract(p.y * 150.0)));
		if (p.y < 0.872) s.col *= vec3(0.60, 0.50, 0.40); if (p.x > 0.24 && p.y < 0.945) s.col *= vec3(0.60, 0.50, 0.40);
	} else if (layer == 14) {
		s.col = vec3(0.185, 0.212, 0.262) * weave(w, 300.0) * (0.85 + 0.3 * grime); s.spec = 0.10; if (front && abs(p.y - 1.262) < 0.0145 && p.x < 0.070) { s.col = vec3(0.80, 0.82, 0.80); }
		if (front && p.y < 1.235 && p.y > 1.10) s.col *= 1.0 - 0.35 * band(fract(p.y * 36.0) - 0.5, 0.10) * step(p.x, 0.125); s.col *= 1.0 - 0.4 * band(p.y - 1.082, 0.0022);
		if (p.x > 0.070 && p.x < 0.118 && p.y > 1.375) s.col *= 0.72 + 0.4 * step(0.5, fract(p.y * 70.0));
	} else if (layer == 15) {
		s.col = vec3(0.135, 0.147, 0.172) * (0.85 + 0.3 * grime); s.spec = 0.45; s.gloss = 26.0; float cloth = smin(trunk(p, 0.0205, 0.915, vec2(0.176, 0.122)), sleeve(p, 0.019, 0.019, 0.016, 0.9), 0.025); if (cloth < 0.0) { s.col = vec3(0.115, 0.125, 0.150) * weave(w, 300.0); s.spec = 0.04; }
		else { s.col *= mix(1.0, 1.7, smoothstep(0.62, 0.72, noise(w * vec3(60.0, 12.0, 60.0)))); if (front && abs(p.y - 1.348) < 0.0165 && p.x < 0.072) s.col = vec3(0.82, 0.83, 0.80); }
	} else if (layer == 16) {
		s.col = vec3(0.128, 0.128, 0.133) * (0.75 + 0.5 * grime); s.spec = 0.20; s.gloss = 14.0; s.col = mix(s.col, vec3(0.30, 0.27, 0.23), 0.45 * smoothstep(0.55, 0.75, grime));
	} else if (layer == 17) {
		s.col = vec3(0.110, 0.400, 0.255); s.spec = 0.40; s.gloss = 34.0; bool plate = p.z > 0.02 && torso(p) > 0.0290 && p.y > 1.026;
		if (plate) {
			vec2 q = vec2(w.x, p.y - 1.195); vec2 e = abs(q) - vec2(0.138, 0.158) + 0.02; float o = length(max(e, 0.0)) + min(max(e.x, e.y), 0.0) - 0.02; float ink = band(o, 0.0045);
			vec2 a = q - vec2(-0.045, -0.02); float shaft = max(abs(a.x) - 0.0105, max(a.y - 0.055, -0.085 - a.y)); float tip = max(abs(a.x) + (a.y - 0.092) * 0.85, 0.052 - a.y); ink = max(ink, step(min(shaft, tip), 0.0));
			for (int i = 0; i < 3; i++) { vec2 b = q - vec2(0.058, 0.040 - 0.045 * float(i)); ink = max(ink, step(max(abs(b.x) - 0.052 + 0.012 * float(i), abs(b.y) - 0.0085 + 0.0025 * float(i)), 0.0) * step(0.18, fract(b.x * 58.0))); }
			s.col = mix(s.col, vec3(0.88, 0.89, 0.85), ink); float worn = smoothstep(0.60, 0.68, noise(w * 13.0) * 0.6 + noise(w * 47.0) * 0.4); s.col = mix(s.col, vec3(0.40, 0.25, 0.16), worn * 0.85); s.spec *= 1.0 - worn;
			for (int i = 0; i < 2; i++) if (length(vec2(p.x - 0.122, p.y - 1.055 - 0.285 * float(i))) < 0.0075) { s.col = vec3(0.62, 0.63, 0.62); s.spec = 0.9; }
		} else { s.col = vec3(0.42, 0.33, 0.22) * (0.6 + 0.6 * step(0.5, fract((p.y + p.z) * 80.0))); s.spec = 0.03; }
	} else if (layer < 25) {
		float seam = band(p.x - 0.128 - 0.10 * (0.93 - p.y) * 0.0 - 0.012 * smoothstep(0.9, 0.5, p.y), 0.0020);
		float pocket = length(vec2(p.x - 0.158, p.y - 0.972)) - 0.066;
		if (layer == 20) {
			s.col = vec3(0.225, 0.300, 0.440) * weave(w, 700.0); float fade = smoothstep(0.55, 0.95, noise(w * 5.0) * 0.4 + 0.75 * exp(-pow((p.x - 0.100) * 17.0, 2.0)) * smoothstep(0.35, 0.65, p.y) * smoothstep(0.95, 0.75, p.y)); s.col = mix(s.col, vec3(0.44, 0.53, 0.66) * weave(w, 700.0), 0.75 * fade);
			s.col *= 0.82 + 0.30 * smoothstep(-0.2, 0.4, crease(w, vec3(10.0, 20.0, 10.0))); vec3 thread = vec3(0.74, 0.54, 0.28);
			if (front) {
				s.col = mix(s.col, thread, 0.8 * band(pocket - 0.004, 0.0013) * dash(p.y + p.x, 190.0) * step(p.y, 0.955)); s.col *= 1.0 - 0.45 * band(pocket, 0.0020) * step(p.y, 0.955);
				float fly = abs(w.x - 0.026 + 6.0 * pow(max(0.895 - p.y, 0.0), 1.5)); s.col = mix(s.col, thread, 0.8 * band(fly, 0.0013) * dash(p.y, 190.0) * step(0.868, p.y) * step(p.y, 0.955) * step(0.0, w.x)); s.col *= 1.0 - 0.5 * band(w.x, 0.0020) * step(0.80, p.y);
				if (length(vec2(w.x, p.y - 0.975)) < 0.0085) { s.col = vec3(0.70, 0.52, 0.30); s.spec = 0.9; }
			}
			s.col *= 1.0 - 0.45 * band(p.y - 0.956, 0.0022); s.col = mix(s.col, thread, 0.7 * band(p.y - 0.082, 0.0013) * dash(p.x, 190.0)); s.col *= 1.0 - 0.30 * band(p.y - 0.077, 0.0020);
			for (int i = 0; i < 2; i++) if (abs(p.x - 0.045 - 0.075 * float(i)) < 0.0055 && p.y > 0.952) s.col *= 0.80;
		} else if (layer == 21) {
			s.col = vec3(0.385, 0.365, 0.275) * weave(w, 420.0) * (0.86 + 0.26 * grime); if (front) { s.col *= 1.0 - 0.45 * band(pocket, 0.0024) * step(p.y, 0.955); s.col *= 1.0 - 0.5 * band(w.x, 0.0020) * step(0.80, p.y); }
			s.col *= 1.0 - 0.45 * band(p.y - 0.956, 0.0022); s.col *= 1.0 - 0.35 * max(band(p.y - 0.560, 0.0020), band(p.y - 0.430, 0.0020)); if (length(vec2(w.x, p.y - 0.975)) < 0.0080) s.col = vec3(0.16, 0.15, 0.12); s.col = mix(s.col, vec3(0.25, 0.20, 0.14), 0.45 * smoothstep(0.45, 0.10, p.y) * grime);
		} else {
			s.col = vec3(0.155, 0.130, 0.120) * (0.72 + 0.6 * grime); s.spec = 0.42; s.gloss = 20.0; s.col *= 1.0 - 0.4 * band(p.y - 0.956, 0.0022); if (front) { s.col *= 1.0 - 0.5 * band(pocket, 0.0022) * step(p.y, 0.955); s.col *= 1.0 - 0.5 * band(w.x, 0.0020) * step(0.80, p.y); }
			s.col *= 1.0 - 0.45 * max(band(p.y - 0.575, 0.0022), band(p.y - 0.430, 0.0022)); if (length(vec2(w.x, p.y - 0.975)) < 0.0085) { s.col = vec3(0.60, 0.60, 0.58); s.spec = 0.9; }
		}
		s.col *= 1.0 - 0.22 * seam * float(layer != 20); s.col = mix(s.col, s.col * vec3(0.74, 0.66, 0.56), 0.5 * smoothstep(0.35, 0.05, p.y) * grime * 1.6);
	} else if (layer < 30) {
		vec3 q = shoe(p);
		if (layer == 28) {
			s.col = vec3(0.560, 0.390, 0.225) * (0.72 + 0.50 * grime); s.spec = 0.08; float e = abs(length((q.xz - vec2(0.0, 0.085)) / vec2(0.034, 0.058)) - 1.0) * 0.034; if (q.y > 0.045 && p.y < 0.115) s.col *= mix(0.45, 1.0, smoothstep(0.001, 0.0035, e));
			if (e > 0.003 && e < 0.0075 && q.y > 0.045 && p.y < 0.115 && fract(atan(q.x, q.z - 0.085) * 6.0) < 0.3) s.col = vec3(0.86, 0.78, 0.60);
			if (p.y > 0.118) s.col = vec3(0.70, 0.60, 0.46) * (0.7 + 0.45 * fuzz(w)); if (abs(p.y - 0.121) < 0.0042) s.col = vec3(0.24, 0.16, 0.10); if (q.y < 0.016) s.col *= 0.62;
		} else if (layer == 25) {
			s.col = vec3(0.80, 0.81, 0.83) * (0.86 + 0.2 * grime); if (q.y < 0.0292) { s.col = vec3(0.88, 0.87, 0.83) * (0.85 + 0.2 * grime); if (abs(q.y - 0.019) < 0.0025) s.col = vec3(0.72, 0.22, 0.18); }
			else { if (abs(q.x) > 0.022 && q.z < 0.10 && q.z > 0.0 && abs(fract((q.z + q.y * 0.8) * 28.0) - 0.5) < 0.17) s.col = vec3(0.24, 0.28, 0.36); if (q.z > 0.128) s.col *= 0.84; s.col *= 1.0 - 0.4 * band(q.z - 0.128, 0.0025); if (abs(q.x) < 0.0165 && q.y > 0.060) s.col *= 0.80; }
		} else {
			s.col = (layer == 26 ? vec3(0.520, 0.350, 0.205) : vec3(0.120, 0.118, 0.125)) * (0.72 + 0.55 * grime); s.spec = layer == 26 ? 0.10 : 0.40; s.gloss = 20.0; if (layer == 26 && q.z > 0.112 && q.y > 0.030) { s.col *= 0.72; s.spec = 0.25; }
			if (q.y < 0.0372) { s.col = vec3(0.145, 0.135, 0.125) * (0.8 + 0.3 * grime); if (fract(atan(q.x, q.z - 0.055) * 9.0) > 0.62 && q.y < 0.020) s.col *= 0.45; } else if (q.y > 0.095 && abs(q.x) < 0.0235 && q.z > 0.0) { s.col *= 0.80; float r = abs(fract((q.y - 0.105) / 0.0215 + 0.5) - 0.5); if (r < 0.20) s.col = layer == 26 ? vec3(0.80, 0.70, 0.46) : vec3(0.060); if (r < 0.16 && abs(abs(q.x) - 0.0205) < 0.0030) { s.col = vec3(0.70, 0.62, 0.42); s.spec = 0.9; } }
		}
		s.col = mix(s.col, vec3(0.36, 0.30, 0.23), 0.45 * smoothstep(0.075, 0.0, p.y) * grime);
	} else if (layer < 35) {
		s.col = layer == 30 ? vec3(0.215, 0.255, 0.300) * (0.85 + 0.3 * grime) : vec3(0.52, 0.54, 0.56) * (0.62 + 0.6 * grime); s.spec = layer == 30 ? 0.32 : 0.65; s.gloss = 24.0; if (p.z < 0.012) { s.col = vec3(0.110, 0.110, 0.115); s.spec = 0.05; }
		if (layer == 31) { float r = smoothstep(0.56, 0.68, noise(w * 15.0) * 0.6 + noise(w * 50.0) * 0.4); s.col = mix(s.col, vec3(0.42, 0.25, 0.15), 0.8 * r); s.spec *= 1.0 - r; for (int i = 0; i < 2; i++) if (min(length(vec2(p.x - 0.070, p.y - 0.18 - 0.20 * float(i))), length(vec2(p.x - 0.152, p.y - 0.18 - 0.20 * float(i)))) < 0.0060) { s.col = vec3(0.74); s.spec = 1.0; } }
	} else if (layer < 40) {
		if (layer == 35) { s.col = vec3(0.330, 0.250, 0.165) * (0.75 + 0.5 * grime); s.spec = 0.22; s.gloss = 18.0; if (abs(p.y - 0.934 - 0.2 * (p.x - 0.30)) < 0.006) s.col *= 0.55; }
		else if (layer == 36) { s.col = vec3(0.62, 0.61, 0.58) * (0.78 + 0.36 * grime); float k = fract((p.y + p.x * 0.35 + 0.004 * noise(w * 30.0)) * 42.0); s.col *= mix(0.62, 1.0, smoothstep(0.0, 0.12, min(k, 1.0 - k))); s.spec = 0.32; s.gloss = 24.0; }
		else { vec3 dir = normalize(WRIST - ELBOW); vec3 q = p - WRIST + dir * 0.022 - vec3(0.006, 0.0, 0.0275); q.xz = rot(q.xz, 0.25); s.col = vec3(0.115, 0.115, 0.125); s.spec = 0.15; float r = length(q.xy); if (q.z > 0.0035) { s.spec = 0.9; s.gloss = 40.0; if (r > 0.0150) s.col = vec3(0.68, 0.69, 0.70); else { s.col = vec3(0.90, 0.90, 0.86); if (max(abs(q.x) - 0.0010, abs(q.y - 0.005) - 0.006) < 0.0 || max(abs(q.y) - 0.0010, abs(q.x - 0.004) - 0.005) < 0.0) s.col = vec3(0.08); } } }
	} else if (layer < 45) {
		s.col = layer == 40 ? vec3(0.178, 0.190, 0.205) * (0.85 + 0.3 * grime) : vec3(0.52, 0.54, 0.56) * (0.62 + 0.6 * grime); s.spec = layer == 40 ? 0.36 : 0.65; s.gloss = 24.0;
		if (torso(p) < 0.030 && p.x < 0.145) { s.col = vec3(0.24, 0.20, 0.15); s.spec = 0.05; } else if (layer == 41) { float r = smoothstep(0.56, 0.68, noise(w * 15.0) * 0.6 + noise(w * 50.0) * 0.4); s.col = mix(s.col, vec3(0.42, 0.25, 0.15), 0.8 * r); s.spec *= 1.0 - r; }
	} else if (layer < 50) {
		if (layer == 45) { s.col = vec3(0.66, 0.225, 0.215) * (0.80 + 0.32 * step(0.45, fract((w.y + 0.35 * abs(fract(w.x * 60.0) - 0.5) * 0.03) * 145.0))) * (0.86 + 0.22 * grime); s.spec = 0.0; if (w.y < 1.262 && w.x > 0.0) s.col = mix(s.col, vec3(0.86, 0.80, 0.68), step(0.5, fract(w.y * 62.0))); }
		else { vec2 g = vec2(atan(w.x, w.z + 0.02) * 13.0, w.y * 120.0); g.x += step(0.5, fract(g.y * 0.5)) * 0.5; float r = smoothstep(0.17, 0.05, abs(length(fract(g) - 0.5) - 0.30)); s.col = mix(vec3(0.13, 0.13, 0.14), vec3(0.68, 0.70, 0.72), r) * (0.75 + 0.4 * grime); s.spec = 0.7 * r; s.gloss = 24.0; }
	} else if (layer < 55) {
		if (layer == 50) {
			s.col = vec3(0.68, 0.205, 0.165) * (0.92 + 0.12 * grime); s.spec = 0.85; s.gloss = 60.0; float v = max(abs(p.y - 1.676 + 0.25 * max(p.x - 0.05, 0.0)) - 0.037, max(p.x - 0.100, -p.z)); if (v < -0.001) { s.col = mix(vec3(0.045, 0.055, 0.070), vec3(0.30, 0.38, 0.46), smoothstep(1.66, 1.715, p.y + 0.12 * w.x)); s.spec = 1.4; } else if (v < 0.0045) { s.col = vec3(0.075); s.spec = 0.2; }
			else if (abs(p.x - 0.030) < 0.0085 && p.y > 1.71) s.col = vec3(0.88, 0.87, 0.84); if (p.y < 1.570) s.col = vec3(0.08); if (max(abs(p.y - 1.581) - 0.016, p.x - 0.029) < 0.0 && p.z > 0.0) s.col = vec3(0.10);
		} else if (layer == 51) { s.col = vec3(0.90, 0.72, 0.22) * (0.88 + 0.18 * grime); s.spec = 0.50; s.gloss = 34.0; if (p.y < 1.700) { s.col = vec3(0.14); s.spec = 0.05; } if (length(vec2(w.x, p.y - 1.752)) < 0.014 && p.z > 0.0) { s.col = vec3(0.20, 0.42, 0.30); } }
		else if (layer == 54) {
			s.col = vec3(0.44, 0.30, 0.18) * (0.75 + 0.45 * grime); s.spec = 0.06; float r = min(ell(p - vec3(0.0, 1.708, -0.006), vec3(0.118, 0.050, 0.140)), min(ell(p - vec3(0.092, 1.632, -0.012), vec3(0.022, 0.070, 0.044)), min(ell(p - vec3(0.0, 1.735, 0.092), vec3(0.082, 0.044, 0.046)), ell(p - vec3(0.0, 1.650, -0.086), vec3(0.086, 0.062, 0.036)))));
			if (r < 0.010) { s.col = mix(vec3(0.42, 0.30, 0.20), vec3(0.66, 0.52, 0.37), noise(w * 26.0)) * (0.55 + 0.72 * fuzz(w * 0.9)); s.spec = 0.0; } else s.col *= 1.0 - 0.4 * band(p.x, 0.0024);
		}
		else if (layer == 52) { s.col = vec3(0.315, 0.345, 0.235); float k = noise(w * 21.0); float j = noise(w * 24.0 + 21.0); s.col = k > 0.60 ? vec3(0.215, 0.185, 0.125) : (j > 0.60 ? vec3(0.150, 0.175, 0.120) : s.col); s.col *= weave(w, 300.0) * (0.9 + 0.2 * grime); s.spec = 0.03; if (abs(p.y - 1.728) < 0.0085) s.col = vec3(0.165, 0.170, 0.115); if (p.y < 1.655) s.col = vec3(0.205, 0.205, 0.140); }
		else { s.col = vec3(0.44, 0.46, 0.48) * (0.60 + 0.65 * grime); s.spec = 0.45; s.gloss = 22.0; if (max(p.x - 0.0475, abs(p.y - 1.672) - 0.0235) < 0.0 && p.z > 0.12) { s.col = vec3(0.035, 0.085, 0.060) + 0.10 * smoothstep(1.665, 1.69, p.y + 0.3 * w.x); s.spec = 1.4; s.gloss = 50.0; } s.col = mix(s.col, vec3(0.36, 0.22, 0.14), 0.7 * smoothstep(0.60, 0.70, noise(w * 18.0) * 0.6 + noise(w * 60.0) * 0.4)); }
	} else if (layer < 60) {
		if (layer == 55) { s.col = vec3(0.27, 0.27, 0.30); s.spec = 0.8; s.gloss = 30.0; }
		else if (layer == 56) { s.col = vec3(0.135, 0.140, 0.150); s.spec = 0.15; if (max(abs(p.y - 1.673) - 0.0200, p.x - 0.0605) < 0.0 && p.z > 0.02) { s.col = mix(vec3(0.14, 0.33, 0.52), vec3(0.62, 0.82, 0.95), smoothstep(1.660, 1.690, p.y + 0.18 * w.x)); s.spec = 1.4; s.gloss = 60.0; } }
		else if (layer == 57) { s.col = vec3(0.90, 0.91, 0.91) * (0.90 + 0.12 * grime); if (abs(p.y - 1.640) < 0.0030 && p.x < 0.022 && p.z > 0.08) { s.col = vec3(0.60); s.spec = 0.8; } }
		else { s.col = vec3(0.150, 0.162, 0.150) * (0.85 + 0.3 * grime); s.spec = 0.26; s.gloss = 18.0; vec3 q = p - vec3(0.0345, 1.671, 0.100); q.xz = rot(q.xz, 0.30); if (length(q.xy) < 0.0218 && q.z > 0.0) { s.col = mix(vec3(0.09, 0.12, 0.12), vec3(0.50, 0.60, 0.60), smoothstep(1.665, 1.69, p.y + 0.3 * w.x)); s.spec = 1.4; s.gloss = 60.0; } vec3 f = p - vec3(0.052, 1.578, 0.094); f.xz = rot(f.xz, 0.65); if (length(f.xy) < 0.0328 && abs(f.z) < 0.024 && f.z > -0.016) { s.col = vec3(0.34, 0.37, 0.30); if (f.z > 0.015 && fract(length(f.xy) * 130.0) > 0.6) s.col *= 0.45; } }
	} else if (hairy()) {
		Mane m = mane(w); float fine = 0.55 * noise(vec3(m.u * 4.5 + m.seed * 31.0, m.t * 2.5, m.seed * 9.0)) + 0.45 * noise(vec3(m.u * 11.0 + m.seed * 57.0, m.t * 3.0, m.seed * 5.0));
		s.col = vec3(0.34) * (0.52 + 0.90 * fine) * mix(0.84, 1.14, hash(vec3(m.seed * 91.0, 2.0, 5.0))) * mix(0.66, 1.0, smoothstep(0.0, 0.30, m.t)) * (1.0 + 0.16 * smoothstep(0.6, 1.0, m.t)); s.spec = 0.0;
		if (layer == 80) s.col = vec3(0.30) * (0.70 + 0.60 * noise(w * 1100.0));
	} else if (layer >= 60 && layer < 65) {
		vec3 g = w; g.x += 0.25 * (w.z - 0.02); float st = noise(vec3(g.x * 230.0, w.y * 14.0, w.z * 40.0)); s.col = vec3(0.185, 0.130, 0.092) * (0.55 + 0.95 * st); s.spec = 0.20 * st + 0.05; s.gloss = 16.0;
	} else {
		int kind = (layer - 65) % 3; s.col = (kind == 0 ? vec3(0.225, 0.345, 0.530) : (kind == 1 ? vec3(0.355, 0.420, 0.225) : vec3(0.290, 0.320, 0.215))) * weave(w, 260.0) * (0.84 + 0.3 * grime); s.spec = 0.06;
		if (layer > 70) {
			s.col = vec3(0.47, 0.315, 0.185) * (0.68 + 0.62 * grime); s.spec = 0.18; s.gloss = 18.0;
			if (layer == 71 && p.z < -0.02) { if (abs(p.x - 0.070) < 0.0110) s.col = vec3(0.27, 0.17, 0.10); if (length(vec2(p.x - 0.070, p.y - 1.212)) < 0.012) { s.col = vec3(0.82, 0.74, 0.58); s.spec = 0.4; } s.col = mix(s.col, vec3(0.85, 0.77, 0.60), 0.8 * band(abs(p.x - 0.128), 0.0020) * dash(p.y, 70.0) * step(p.y, 1.29)); }
		} else if (layer < 68) {
			if (kind == 1 && p.y < 1.022) { s.col = vec3(0.62, 0.36, 0.20) * (0.85 + 0.3 * grime); if (abs(p.x - 0.110) < 0.0110) s.col = vec3(0.13); } else if (kind > 0 && abs(p.x - 0.075) < 0.0110 && p.z < -0.02) s.col = kind == 1 ? vec3(0.155, 0.150, 0.130) : vec3(0.180, 0.185, 0.125);
			if (kind == 0) { if (abs(p.y - 1.335 + 1.6 * p.x * p.x) < 0.0034 || (abs(p.y - 1.200) < 0.0034 && p.z < -0.262)) { s.col = vec3(0.82, 0.68, 0.32); s.spec = 0.6; } if (p.y < 1.062) s.col *= vec3(0.62, 0.56, 0.55); }
			if (kind == 2) { float k = noise(w * 14.0); float j = noise(w * 15.0 + 21.0); if (abs(p.x - 0.075) > 0.011) s.col = (k > 0.61 ? vec3(0.225, 0.190, 0.130) : (j > 0.61 ? vec3(0.150, 0.180, 0.120) : s.col)) * weave(w, 260.0); }
		} else {
			float e = abs(abs(p.x - strap_x(p.y)) - 0.016); if (p.y > 1.10) s.col *= 0.82; s.col = mix(s.col, s.col * 1.45, band(e, 0.0016) * dash(p.y, 150.0)); if (abs(p.y - 1.225) < 0.012 && torso(p) > 0.040) { s.col = vec3(0.12); s.spec = 0.5; } if (kind > 0 && abs(p.y - 1.330) < 0.0145 && p.x < 0.021) { s.col = vec3(0.12); s.spec = 0.5; }
		}
	}
	return s;
}

// 맨살과 얼굴, 그리고 늘 입고 있는 속바지
Skin flesh(vec3 w, vec3 n) {
	w = shape(w); vec3 p = mirror(w); Skin s; s.spec = 0.14; s.gloss = 16.0; float g = noise(w * 9.0) * 0.6 + noise(w * 38.0) * 0.4; float f = lady ? 1.0 : 0.0;
	s.col = mix(vec3(0.985, 0.735, 0.580), vec3(1.030, 0.800, 0.670), f) * (0.95 + 0.08 * g);
	if (p.y > 1.50) {
		s.col = mix(s.col, vec3(0.93, 0.50, 0.42), mix(0.26, 0.38, f) * exp(-pow(length((p - vec3(0.044, 1.640, 0.070)) * vec3(1.0, 1.15, 0.6)) * 44.0, 2.0)));                     // 볼
		s.col = mix(s.col, vec3(0.90, 0.52, 0.43), 0.30 * exp(-pow(length(p - vec3(0.0, 1.640, 0.102)) * 70.0, 2.0)));
		if (!lady) s.col *= mix(vec3(0.915, 0.915, 0.925), vec3(1.0), smoothstep(0.0, 0.020, length((p - vec3(0.0, 1.590, 0.078)) * vec3(0.62, 0.74, 0.55)) - 0.026));      // 옅은 수염 자국
		// 입술: 윗입술 가운데가 살짝 파인 활 모양
		float in_ = 1.6006 + 8.5 * p.x * p.x; float wide = mix(0.0215, 0.0200, f); float t = clamp(p.x / wide, 0.0, 1.0);
		float top = in_ + (mix(0.0062, 0.0076, f) - 0.0016 * exp(-pow(p.x * 300.0, 2.0))) * (1.0 - t * t); float low = in_ - mix(0.0086, 0.0108, f) * sqrt(max(1.0 - t * t, 0.0));
		float lip = smoothstep(0.0009, -0.0009, max(p.y - top, low - p.y)) * step(p.x, wide);
		if (p.z > 0.068) { s.col = mix(s.col, mix(vec3(0.770, 0.440, 0.385), vec3(0.830, 0.360, 0.355), f), mix(0.62, 0.86, f) * lip); s.spec += 0.22 * lip * f; s.col *= 1.0 - 0.62 * band(p.y - in_, 0.0013) * smoothstep(wide + 0.0015, wide - 0.004, p.x); }
		vec3 e = p - EYE; float open_ = gap(e);
		if (p.z > 0.05 && abs(e.x) < 0.0198 && open_ < 0.0004 && ell(e, vec3(0.0190, 0.0166, 0.0158)) < 0.0004) {
			vec2 c = vec2(e.x, e.y - 0.0008); float r = length(c); float iris = lady ? 0.0087 : 0.0079;
			s.col = vec3(0.93, 0.915, 0.90) * (1.0 - 0.42 * smoothstep(0.0020, 0.0095, e.y)) * (1.0 - 0.22 * smoothstep(0.008, 0.016, abs(e.x))); s.spec = 0.35; s.gloss = 80.0;
			vec3 brown = mix(vec3(0.46, 0.285, 0.150), vec3(0.20, 0.110, 0.058), smoothstep(0.35, 1.0, r / iris)) * (0.75 + 0.6 * smoothstep(0.004, -0.006, c.y));
			s.col = mix(s.col, mix(brown, vec3(0.055, 0.035, 0.028), smoothstep(0.80, 0.98, r / iris)), smoothstep(iris + 0.0004, iris - 0.0004, r)); s.col = mix(s.col, vec3(0.015), smoothstep(0.0039, 0.0032, r));
			s.col = mix(s.col, vec3(1.6), smoothstep(0.0021, 0.0014, length(vec2(w.x, w.y) - vec2(sign(w.x) * EYE.x - 0.0026, EYE.y + 0.0040))));      // 눈에 비친 빛
		}
		if (p.z > 0.040) {
			float y = e.y - 0.075 * e.x; float up = (lady ? 0.0106 : 0.0085) - (lady ? 31.0 : 25.0) * e.x * e.x; float side = smoothstep(0.0212, 0.0172, abs(e.x));
			float wing = lady ? smoothstep(-0.004, 0.014, e.x) : 0.0; float lash = smoothstep(-0.0004, 0.0004, y - up) * smoothstep(0.0021 + 0.0015 * wing, 0.0009 + 0.0010 * wing, y - up);
			s.col *= 1.0 - mix(0.72, 0.90, f) * lash * side; s.col *= 1.0 - 0.26 * band(y - up - 0.0052, 0.0011) * side;                                        // 속눈썹과 쌍꺼풀
			s.col *= 1.0 - 0.26 * band(y + 0.0070 - 14.0 * e.x * e.x, 0.0010) * side;
			vec2 b = vec2(p.x - 0.0335, p.y - (lady ? 1.6955 : 1.6925)); b.y -= mix(0.11, 0.17, f) * b.x - mix(5.5, 9.5, f) * b.x * b.x; float thick = mix(0.0040, 0.0026, f) * (1.0 - 0.62 * smoothstep(-0.006, 0.021, b.x));
			float brow = smoothstep(thick + 0.0010, thick - 0.0012, abs(b.y)) * smoothstep(0.0215, 0.0185, abs(b.x)); s.col = mix(s.col, vec3(0.150, 0.098, 0.066), brow * mix(0.86, 0.74, f) * (0.66 + 0.34 * noise(vec3(p.x * 900.0 - p.y * 700.0, p.y * 200.0, 1.0))));
		}
		s.col = mix(s.col, vec3(0.45, 0.34, 0.27), 0.55 * smoothstep(0.012, 0.0, skull(p, 0.004)) * smoothstep(1.700, 1.745, p.y + 0.35 * max(-p.z, 0.0)));                       // 머리카락이 난 두피
	}
	bool off = p.x > 0.205 && p.y < 0.93;
	if (p.y < 1.000 && p.y > 0.700 && p.x < 0.24 && !off) { s.col = vec3(0.215, 0.225, 0.245) * weave(w, 420.0); s.spec = 0.02; if (p.y > 0.972) s.col *= 1.35; }
	else if (lady && p.y > 0.99 && p.y < 1.480 && p.x < 0.150 + 0.19 * max(1.31 - p.y, 0.0)) {                   // 민소매 속옷
		float neckline = 1.375 + 2.2 * max(p.x - 0.050, 0.0) + (p.z < 0.0 ? 0.030 : 0.0); float arm_hole = 0.128 + 2.4 * pow(max(1.44 - p.y, 0.0), 2.0);
		if ((p.y < neckline || p.x > 0.070) && p.x < arm_hole) { s.col = vec3(0.235, 0.245, 0.265) * weave(w, 420.0); s.spec = 0.02; }
	}
	return s;
}

// ---------------------------------------------------------------- 그리기. who: 0 몸과 옷, 1 몸만, 2 옷만

float stand0(vec3 p, int who) {
	if (layer <= 2) return nude(p, layer > 0);
	if (who == 2) return wear(p);
	if (who == 1) return nude(p, false);
	if (alone) {
		float d = wear(p);
		if (layer == 51 || layer == 52) d = max(d, 1.683 - p.y);      // 모자는 턱끈을 빼고
		return layer == 37 || layer >= 60 ? d : smax(d, -(nude(p, false) - 0.001), 0.001);
	}
	return min(nude(p, false), wear(p));
}
float stand(vec3 p, int who) {
	if (!lady) return stand0(shape(p), who);
	float x = abs(p.x); float arm_ = smoothstep(0.150, 0.190, x - 0.10 * max(1.36 - p.y, 0.0)) * smoothstep(0.86, 0.95, p.y) * (1.0 - smoothstep(1.50, 1.56, p.y)); float shin = 1.0 - smoothstep(0.40, 0.62, p.y);
	return stand0(shape(p), who) + ((layer >= 60 && layer < 73 || hairy()) && who == 2 ? 0.0 : 0.0100 * arm_ + 0.0035 * shin * smoothstep(0.03, 0.12, p.y));
}

// ---------------------------------------------------------------- 자세

// 서 있는 자리에서 똑바로 선 몸의 자리로. 가슴은 통째로 돌고 허리와 다리는 부드럽게 비틀려요
vec3 unbend(vec3 p) {
	float up = p.y - 0.95;
	p.x -= stance.x * exp(-up * up * 5.0) + stance.y * max(up, 0.0) + stance2.y * max(p.y - 1.50, 0.0);
	p.z -= stance2.z * max(up, 0.0);
	float a = mix(twist.x, twist.y, smoothstep(0.72, 1.14, p.y)); a = mix(a, twist.z, smoothstep(1.47, 1.60, p.y));
	p.xz = rot(p.xz, a);
	float t = clamp((0.90 - p.y) / 0.82, 0.0, 1.0); t = t * t * (3.0 - 2.0 * t); float side = smoothstep(-0.03, 0.03, p.x) * 2.0 - 1.0;
	p.x -= side * stance.z * t; p.z -= side * stance.w * t;
	float k = (p.y - 0.50) * 4.2; p.z -= stance2.x * exp(-k * k) * (0.5 + 0.5 * side);
	return p;
}
// 손목이 0이고 손가락 쪽이 아래(-y), 손등이 +x, 엄지 쪽이 +z인 주먹. grip.x = 쥔 것의 반지름
float fist(vec3 q, vec4 grip, float fat) {
	float r = grip.x; vec2 c = vec2(-0.016 - r, -0.084); float R = r + 0.0100;
	float d = rbox(q - vec3(-0.0030, -0.046, -0.0005), vec3(0.0135, 0.044, 0.0365 - 0.10 * max(q.y + 0.046, 0.0)) + fat, 0.0130);      // 손등은 납작해요
	d = smin(d, cone(q, vec3(0.0, 0.012, 0.0), vec3(0.0, -0.022, 0.0), 0.0235 + fat, 0.0200 + fat), 0.022);
	d = smin(d, ell(q - vec3(-0.014, -0.036, 0.023), vec3(0.0165, 0.031, 0.0175) + fat), 0.012);
	for (int i = 0; i < 4; i++) {
		float f = float(i); float z = 0.0290 - f * 0.0194; float len = i == 1 ? 1.06 : (i == 3 ? 0.84 : 1.0); float w = i == 3 ? 0.0092 : 0.0106;
		vec3 a = vec3(0.0030 - 0.0020 * abs(f - 1.2), -0.079 + 0.0030 * abs(f - 1.0), z);        // 주먹의 등마디
		d = smin(d, length(q - a - vec3(0.0016, 0.0, 0.0)) - 0.0112 - fat, 0.010); d = smin(d, cone(q, vec3(0.0085, -0.022, z * 0.55), a + vec3(0.0050, 0.0, 0.0), 0.0030 + fat, 0.0062 + fat), 0.008); float g;      // 등마디와 거기서 뻗는 힘줄
		if (i == 0 && grip.y > 0.5) {
			vec3 b = vec3(-0.005, -0.117, z + 0.002); vec3 e = vec3(-0.023, -0.140, z + 0.002);
			g = min(cone(q, a, b, 0.0104 + fat, 0.0094 + fat), cone(q, b, e, 0.0094 + fat, 0.0076 + fat));
		} else {
			// 첫마디는 곧게 앞으로, 가운뎃마디는 쥔 것 앞을 가로지르고, 끝마디는 손바닥 쪽으로 파고들어요
			float t1 = 0.95 + 0.30 * clamp((0.030 - r) * 50.0, 0.0, 1.0); float t2 = t1 + 0.0300 * len / R; float t3 = t2 + 0.0210 * len / R;
			vec3 p1 = vec3(c + R * 1.08 * vec2(cos(t1), -sin(t1)), z); vec3 p2 = vec3(c + R * 1.06 * vec2(cos(t2), -sin(t2)), z * 0.98); vec3 p3 = vec3(c + R * 0.98 * vec2(cos(t3), -sin(t3)), z * 0.95);
			g = min(cone(q, a, p1, w + fat, w * 0.97 + fat), min(cone(q, p1, p2, w * 0.97 + fat, w * 0.90 + fat), cone(q, p2, p3, w * 0.90 + fat, w * 0.80 + fat)));
		}
		d = smin(d, g, 0.0026);
	}
	// 엄지는 반대로 감아서 검지와 중지의 끝을 눌러요
	vec3 t0 = vec3(-0.010, -0.018, 0.026); vec3 t1 = vec3(c + (R + 0.004) * vec2(cos(-1.10), -sin(-1.10)), 0.0400); vec3 t2 = vec3(c + (R + 0.0075) * vec2(cos(-2.20), -sin(-2.20)), 0.0340); vec3 t3 = vec3(c + (R + 0.0100) * vec2(cos(-3.10), -sin(-3.10)), 0.0225);
	float th = smin(cone(q, t0, t1, 0.0155 + fat, 0.0124 + fat), min(cone(q, t1, t2, 0.0122 + fat, 0.0108 + fat), cone(q, t2, t3, 0.0108 + fat, 0.0086 + fat)), 0.003);
	return smin(d, th, 0.0050);
}
// 힘을 뺀 빈손: 새끼손가락으로 갈수록 더 말리고, 엄지는 검지 옆에 붙어요. curl = 말린 정도
float rest(vec3 q, float curl, float fat) {
	float d = ell(q - vec3(-0.001, -0.046, 0.000), vec3(0.0160, 0.052, 0.0400) + fat);
	d = smin(d, cone(q, vec3(0.0, 0.012, 0.0), vec3(0.0, -0.030, 0.0), 0.0240 + fat, 0.0225 + fat), 0.020);
	d = smin(d, ell(q - vec3(-0.011, -0.038, 0.021), vec3(0.0155, 0.032, 0.0175) + fat), 0.014);
	for (int i = 0; i < 4; i++) {
		float f = float(i); float z = 0.0285 - f * 0.0187; float len = i == 1 ? 1.08 : (i == 3 ? 0.80 : (i == 2 ? 1.02 : 1.0));
		vec3 a = vec3(0.0020 - 0.002 * abs(f - 1.2), -0.081 + 0.0040 * abs(f - 1.0), z);
		float t = curl * (0.34 + 0.13 * f); vec3 b = a + 0.0430 * len * vec3(-sin(t), -cos(t), -0.05 * (z / 0.028));
		t += curl * (0.62 + 0.10 * f); vec3 c = b + 0.0270 * len * vec3(-sin(t), -cos(t), -0.06 * (z / 0.028));
		t += curl * (0.36 + 0.05 * f); vec3 e = c + 0.0185 * len * vec3(-sin(t), -cos(t), -0.05 * (z / 0.028));
		d = smin(d, length(q - a) - 0.0106 - fat, 0.012);
		float g = cone(q, a, b, 0.0100 + fat, 0.0088 + fat); g = smin(g, cone(q, b, c, 0.0088 + fat, 0.0080 + fat), 0.0008); g = smin(g, cone(q, c, e, 0.0080 + fat, 0.0068 + fat), 0.0008);
		d = smin(d, g, 0.0042);
	}
	vec3 t0 = vec3(-0.009, -0.018, 0.026); vec3 t1 = vec3(-0.018, -0.054, 0.0395); vec3 t2 = vec3(-0.025 - 0.006 * curl, -0.078, 0.0400); vec3 t3 = vec3(-0.030 - 0.012 * curl, -0.099, 0.0355);
	float th = smin(cone(q, t0, t1, 0.0150 + fat, 0.0112 + fat), smin(cone(q, t1, t2, 0.0110 + fat, 0.0100 + fat), cone(q, t2, t3, 0.0100 + fat, 0.0076 + fat), 0.0010), 0.0015);
	return smin(d, th, 0.010);
}
float glove_fat() { return layer == 19 || layer == 73 ? 0.0055 : (layer == 35 || layer == 36 ? 0.0035 : -1.0); }
float puff() {                    // 소매가 팔보다 얼마나 부푼지
	return layer < 10 ? 0.0 : (layer == 10 ? 0.006 : (layer == 11 ? 0.016 : (layer == 12 ? 0.018 : (layer == 15 ? 0.032 : (layer >= 100 ? top_g() * 0.85 + 0.002 : 0.030)))));
}
vec3 to_bone(vec3 p, int i) {
	if (i > 2) p.x = -p.x;
	vec4 w = vec4(p, 1.0); return vec3(dot(bone[i * 3], w), dot(bone[i * 3 + 1], w), dot(bone[i * 3 + 2], w));
}
// 팔이 몸에서 갈라지는 자리 (0보다 크면 팔)
float armpit(vec3 p) { return p.x - (p.y > 1.31 ? 0.150 + 0.06 * (p.y - 1.31) : 0.150 + 0.19 * (1.31 - p.y)); }
bool sleeved() { return layer == 11 || layer == 12 || layer == 13 || layer == 15 || layer == 18 || layer == 19 || layer == 73 || top_() && !short_arm() && !bare_arm(); }
float one(vec3 p, int i, int who, float now, out vec3 q) {
	q = to_bone(p, i); int b = i % 3; float g;
	if (b == 2) {
		if (length(q - WRIST - vec3(0.0, -0.06, 0.0)) - 0.14 > now) return 1000.0;
		vec3 h = q - WRIST; vec4 grip = i > 2 ? fist_r : fist_l; float f = glove_fat(); float d = 1000.0; bool loose = grip.z > 0.05;
		float slim = lady ? -0.0016 : 0.0; if (who != 2) d = loose ? rest(h, grip.z, slim) : fist(h, grip, slim);
		if (who != 1 && f > 0.0) d = min(d, (loose ? rest(h, grip.z, f) : fist(h, grip, f)) - (layer == 36 ? 0.0018 * step(0.5, fract((h.y + h.x * 0.3) * 42.0)) : 0.0));
		return d;
	}
	// 소매만 남기고 몸통은 버려요. 관절 너머로는 둥글게 줄어들어서 이음매가 안 보여요
	g = who == 1 ? 0.0 : puff(); vec3 a0 = b == 0 ? SHOULDER : ELBOW; vec3 a1 = b == 0 ? ELBOW : WRIST; vec3 way = normalize(a1 - a0);
	float bend = length(q - ELBOW) - (who == 1 || !sleeved() ? (sleeved() ? 0.022 : (lady ? 0.0190 : 0.0290)) : 0.0365 + g * 0.95);
	float side = b == 0 ? cone(q, SHOULDER, ELBOW, 0.071 + g, 0.057 + g) : cone(q, ELBOW, WRIST, 0.062 + g, 0.044 + g);
	if (b == 0 && who != 1) side = max(side, min(1.29 - q.y, 0.150 + 0.27 * (1.31 - q.y) + 0.010 - q.x));      // 옆구리의 천은 몸통에 남겨요
	if (b == 1 && !sleeved()) side = max(side, 0.197 - q.x);      // 팔뚝에도 셔츠 자락이 딸려 오지 않게
	if (side > now + 0.03) return 1000.0;
	float over = (sleeved() ? 0.034 : (lady ? 0.014 : 0.024)) + 0.7 * g; float ends = max(dot(q - a1, way) - (b == 0 ? over : 0.006), b == 0 ? -1.0 : dot(a0 - q, way) - over);
	vec3 w = vec3(i > 2 ? -q.x : q.x, q.y, q.z);
	float d = who == 0 && sleeved() ? min(stand(w, 2), stand(w, 1) + 0.014) : (who == 1 && sleeved() ? stand(w, 1) + 0.014 : stand(w, who));      // 긴소매 속의 팔은 비치지 않게 조금 가늘게
	return smin(smax(smax(d, side, 0.004), ends, 0.030), who == 2 && !sleeved() ? 1000.0 : bend, sleeved() ? 0.012 : 0.003);      // 팔꿈치가 많이 굽어도 비지 않게
}
bool armless() { return (layer >= 20 && layer < 35) || layer == 14 || layer == 17 || layer == 40 || layer == 41 || layer >= 45 && layer < 73 || hairy() || layer == 114 || layer >= 120; }
float map(vec3 p, int who) {
	if (!posed) return stand(p, who);
	vec3 c = unbend(p); vec3 q; float d;
	if (who == 0 && armless()) d = min(smax(stand(c, 1), armpit(mirror(c)), 0.010), stand(c, 2));      // 가방과 어깨 보호대는 팔을 따라가지 않아요
	else if (who == 2 && armless()) return stand(c, 2);
	else d = smax(stand(c, who), armpit(mirror(c)), 0.010);
	int w = who == 0 && armless() ? 1 : who;
	for (int s = 0; s < 2; s++) {
		float u = one(p, s * 3, w, d, q); float f = one(p, s * 3 + 1, w, d, q); float h = one(p, s * 3 + 2, w, d, q);
		f = smin(f, h, 0.014); d = smin(d, u, 0.024); d = min(d, smin(f, u, sleeved() ? 0.026 : 0.006));
	}
	return d;
}
// 맞은 자리가 어느 뼈인지. 칠은 똑바로 선 몸의 자리로 해요
int bone_at(vec3 p, out vec3 w) {
	w = unbend(p); vec3 c = w; vec3 q; int best = -1; float d = armless() ? min(smax(stand(c, 1), armpit(mirror(c)), 0.010), stand(c, 2)) : smax(stand(c, 0), armpit(mirror(c)), 0.010);
	for (int i = 0; i < 6; i++) { float e = one(p, i, armless() ? 1 : 0, 0.02, q); if (e < d) { d = e; best = i; w = vec3(i > 2 ? -q.x : q.x, q.y, q.z); } }
	return best;
}
vec3 turn_back(vec3 n, vec3 p, int b) {          // 법선도 같이 되돌려요
	if (b < 0) return normalize(unbend(p + n * 0.01) - unbend(p));
	vec3 m = to_bone(p + n * 0.01, b) - to_bone(p, b); if (b > 2) m.x = -m.x; return normalize(m);
}

vec3 normal(vec3 p, float e, int who) {
	vec2 k = vec2(e, -e);
	return normalize(k.xyy * map(p + k.xyy, who) + k.yyx * map(p + k.yyx, who) + k.yxy * map(p + k.yxy, who) + k.xxx * map(p + k.xxx, who));
}
float shade(vec3 p, vec3 n, vec3 l, int who) {
	float m = 1.0; float s = 0.010;
	for (int i = 0; i < 34; i++) { float h = map(p + n * 0.004 + l * s, who); m = min(m, 9.0 * h / s); s += clamp(h * 0.7, 0.004, 0.05); if (h < 0.0004 || s > (who == 2 ? 0.10 : 0.8)) break; }
	return clamp(m, 0.0, 1.0);
}
float hollow(vec3 p, vec3 n, int who) {
	float o = 0.0; float k = 1.0;
	for (int i = 1; i < 6; i++) { float h = 0.011 * float(i); o += max(h - map(p + n * h, who), 0.0) * k; k *= 0.78; }
	return clamp(1.0 - 5.0 * o, 0.0, 1.0);
}
vec3 spin(vec3 v) { v.yz = rot(v.yz, -pitch); v.xz = rot(v.xz, yaw); return v; }

void fragment() {
	vec2 at = (UV - 0.5) * cell * vec2(1.0, -1.0);
	vec3 o = vec3(0.0, mid.y, 0.0);
	vec3 rd = spin(vec3(0.0, 0.0, -1.0)); vec3 ro = o + spin(vec3(at.x + mid.x, at.y, 1.2));
	vec3 key = normalize(spin(vec3(-0.50, 0.66, 0.56))); vec3 eye = -rd;
	vec3 cold = normalize(spin(vec3(0.85, 0.25, -0.35)));
	float t = 0.0; bool hit = false;
	for (int i = 0; i < 260; i++) { float d = map(ro + rd * t, 0); if (d < 0.00025) { hit = true; break; } t += d * 0.6; if (t > 2.4) break; }
	COLOR = vec4(0.0);
	vec3 w = ro + rd * t; int limb = -1; if (hit && posed) limb = bone_at(ro + rd * t, w);
	bool elbow = posed && sleeved() && limb >= 0 && limb % 3 < 2 && length(mirror(w) - ELBOW) < 0.085;      // 많이 굽은 팔꿈치도 소매 속이에요
	bool lock_ = hairy() && near_only; if (lock_ && hit && (w.y > 1.560 || w.z < -0.010)) hit = false;      // 옷 위로 넘어온 머리카락만
	if (hit && !(near_only && !lock_ && (limb < 0 || limb % 3 == 0 && !elbow || dot(ro + rd * t, plane.xyz) < plane.w))) {
		vec3 p = ro + rd * t;
		if (posed ? layer > 2 && !elbow && map(p, 1) < map(p, 2) : layer > 2 && !alone && nude(p, false) < wear(p)) {
			// 옷이 몸에 드리운 그늘
			vec3 n = normal(p, 0.0012, 1); float dark = 1.0 - shade(p, n, key, 2) * 0.6 - 0.4; dark = max(dark, 1.0 - hollow(p, n, 2));
			COLOR = vec4(0.03, 0.02, 0.03, lock_ || sheen ? 0.0 : clamp(dark, 0.0, 1.0) * 0.62);
		} else {
			vec3 n = normal(p, layer <= 2 ? 0.0012 : 0.0009, 0); float cut; int part = part_of(w, cut);
			float face = max(dot(n, eye), 0.0); float rim = pow(1.0 - face, 3.0);
			float dif = max(dot(n, key), 0.0) * shade(p, n, key, 0); float ao = hollow(p, n, 0);
			float fill = 0.5 + 0.5 * dot(n, normalize(spin(vec3(0.6, 0.2, 0.7)))); vec3 halfway = normalize(key + eye);
			if (sheen) {                                                 // 머릿결을 따라 생기는 빛의 띠. 결마다 조금씩 어긋나요
				Mane h = mane(shape(w)); float j = noise(vec3(h.u * 5.0 + h.seed * 31.0, h.t * 2.0, h.seed * 9.0)) - 0.5; vec3 T1 = normalize(h.dir + n * (0.06 + 0.22 * j)); vec3 T2 = normalize(h.dir + n * (-0.14 + 0.34 * j));
				float a = dot(T1, halfway); float b = dot(T2, halfway); float up = smoothstep(-0.25, 0.45, dot(n, key)); float shine = 0.62 * pow(max(1.0 - a * a, 0.0), 42.0) + 0.30 * pow(max(1.0 - b * b, 0.0), 9.0);
				shine *= smoothstep(0.02, 0.28, h.t) * mix(0.30, 1.0, smoothstep(1.500, 1.650, shape(w).y));
				float fade = lock_ ? smoothstep(1.560, 1.545, w.y) : 1.0; if (layer == 80) shine = 0.18 * pow(max(dot(n, halfway), 0.0), 8.0);
				COLOR = vec4(1.0, 1.0, 1.0, clamp(shine * up * (0.35 + 0.65 * dif) * ao * (0.60 + 0.9 * (j + 0.5)) + 0.16 * rim * ao * max(dot(n, cold) + 0.4, 0.0), 0.0, 1.0) * fade);
			} else if (layer == 2) COLOR = vec4(vec3(float(part) / 32.0), 1.0);
			else if (layer == 1) {
				float l = 0.50 * dif + 0.32 * fill * ao + 0.16 * ao + 0.10 * rim * ao + 0.10 * pow(max(dot(n, halfway), 0.0), 24.0);
				vec3 q = mirror(p); int kind = part % 16;
				l *= mix(0.32, 1.0, smoothstep(0.0010, 0.0026, abs(cut)));      // 부위의 경계와, 모형에 그어 둔 옅은 선
				float thin = abs(q.x) + (q.y > 1.56 || q.y < 0.83 ? 1.0 : 0.0);
				if (kind == 4) thin = min(thin, min(abs(q.y - 1.135), abs(q.y - 1.30 - 0.12 * q.x)));
				if (kind == 6) thin = min(thin, abs(q.y - 0.70)); if (kind == 7) thin = min(thin, abs(q.y - 0.29));
				l *= mix(0.78, 1.0, smoothstep(0.0006, 0.0018, thin));
				COLOR = vec4(vec3(clamp(l, 0.0, 1.0)), 1.0);
			} else {
				vec3 m = posed ? turn_back(n, p, limb) : n; Skin s = layer == 0 ? flesh(w, m) : paint(w, m);
				if (layer == 0) { dif = mix(dif, smoothstep(-0.35, 1.0, dot(n, key)), 0.42); ao = mix(ao, 1.0, 0.45); }
				vec3 lit = vec3(1.06, 1.00, 0.90) * dif + vec3(0.30, 0.33, 0.39) * fill * ao + vec3(0.10, 0.11, 0.13) * ao;
				if (layer == 0) lit += vec3(0.10, 0.035, 0.02) * smoothstep(-0.25, 0.35, dot(n, key)) * (1.0 - dif);      // 살을 뚫고 번지는 빛
				vec3 c = s.col * lit + s.spec * (0.55 * pow(max(dot(n, halfway), 0.0), s.gloss) * (0.25 + 0.75 * dif) + 0.30 * rim * ao * vec3(0.8, 0.9, 1.0));
				c += vec3(0.16, 0.20, 0.26) * pow(max(dot(n, cold), 0.0), 2.0) * rim * ao * 2.0;
				if (hairy()) c = s.col * (vec3(1.02) * mix(dif, smoothstep(-0.4, 1.0, dot(n, key)) * ao, 0.45) + vec3(0.34, 0.35, 0.38) * fill * ao + vec3(0.12) * ao) * 1.25;
				c = 1.0 - exp((layer == 0 ? -1.50 : -1.28) * c); c = mix(vec3(dot(c, vec3(0.3, 0.6, 0.1))), c, layer == 0 ? 1.34 : 0.98);
				COLOR = vec4(clamp(c, 0.0, 1.0), lock_ ? smoothstep(1.560, 1.545, w.y) : 1.0);
			}
		}
	}
}
