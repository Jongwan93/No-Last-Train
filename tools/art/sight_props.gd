extends "civic_props.gd"
## 역마다 다른 시계탑과 광장의 물건들 (clocks.gd). sight.py가 sight.png에 모아요. 화면에는 +u 끝과 +v 쪽 옆면이 보여요
const CREAMY := "f4efdf"
const GLOW := "fff4d2"


# ---------------------------------------------------------------- 도우미

## 가운데 (c, c)에서 반폭 h인 네모 덩이
func sq(c: float, h: float, z0: float, z1: float, col: String, mat := ST, soft := 0.02) -> Array:
	return b(c - h, c - h, c + h, c + h, z0, z1, col, mat, soft)


## 보이는 두 면에 똑같이: f(앞면이면 0, 옆면이면 1)에 넣을 상자. a0, a1 = 가운데에서 잰 가로, out0, out1 = 가운데에서 벽 쪽으로
func two(c: float, a0: float, a1: float, out0: float, out1: float, z0: float, z1: float, col: String, mat := O) -> Array:
	return [b(c + a0, c + out0, c + a1, c + out1, z0, z1, col, mat), b(c + out0, c - a1, c + out1, c - a0, z0, z1, col, mat)]


## 보이는 두 면에 납작한 원판
func discs(c: float, a: float, out0: float, out1: float, z: float, r: float, col: String, mat := O) -> Array:
	return [cv(c + a, c + out0, c + out1, z, r, col, mat), cu(c + out0, c + out1, c - a, z, r, col, mat)]


## 두 면의 시계. out = 벽면까지, r = 반지름, at = [시, 분]. 눈금은 numerals 색
func dial(c: float, out: float, z: float, r: float, at: Vector2, rim := GOLD, face := GLOW, mark := "2a2622", hands := "1c1a18", ticks := 12, lit := X) -> Array:
	var row := discs(c, 0.0, out - 0.1, out + 0.16, z, r * 1.14, rim, M) + discs(c, 0.0, out, out + 0.2, z, r, face, lit)
	for i in ticks:
		var a := TAU * i / ticks
		var big := i % 3 == 0
		var r0 := r * (0.72 if big else 0.8)
		var p := Vector2(sin(a), cos(a))
		var w := r * (0.045 if big else 0.026)
		row += [rod(Vector3(c + p.x * r0, c + out + 0.2, z + p.y * r0 * Z), Vector3(c + p.x * r * 0.92, c + out + 0.2, z + p.y * r * 0.92 * Z), w, w, 0.0, mark),
			rod(Vector3(c + out + 0.2, c - p.x * r0, z + p.y * r0 * Z), Vector3(c + out + 0.2, c - p.x * r * 0.92, z + p.y * r * 0.92 * Z), w, w, 0.0, mark)]
	for h: Array in [[TAU * (at.x + at.y / 60.0) / 12.0, 0.5, 0.06], [TAU * at.y / 60.0, 0.78, 0.038]]:
		var p := Vector2(sin(h[0]), cos(h[0])) * r * float(h[1])
		row += [rod(Vector3(c - p.x * 0.16, c + out + 0.25, z - p.y * 0.16 * Z), Vector3(c + p.x, c + out + 0.25, z + p.y * Z), r * h[2], r * h[2] * 0.5, 0.0, hands),
			rod(Vector3(c + out + 0.25, c + p.x * 0.16, z - p.y * 0.16 * Z), Vector3(c + out + 0.25, c - p.x, z + p.y * Z), r * h[2], r * h[2] * 0.5, 0.0, hands)]
	return row + discs(c, 0.0, out, out + 0.3, z, r * 0.09, hands, M)


## 두 면의 위가 둥근 창 (a = 가운데에서 옆으로)
func lancet(c: float, a: float, out: float, half: float, z0: float, z1: float, frame: String, glass := "26343c", mat := G) -> Array:
	var top := z1 - half * Z
	return two(c, a - half - 0.12, a + half + 0.12, out - 0.05, out + 0.06, z0 - 4, top, frame) + discs(c, a, out - 0.05, out + 0.06, top, half + 0.12, frame) + two(c, a - half, a + half, out, out + 0.09, z0, top, glass, mat) + discs(c, a, out, out + 0.09, top, half, glass, mat)


## 네 귀퉁이에 같은 것을 (화면에서 안 보이는 뒤쪽 귀퉁이까지)
func corners(c: float, h: float, one: Callable) -> Array:
	var row: Array = []
	for e: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		row += one.call(c + e.x * h, c + e.y * h)
	return row


## 네 귀가 들린 기와지붕: 기와골이 도드라지고 용마루와 귀마루가 굵어요. w, d = 처마의 반폭
func tiled(u: float, v: float, w: float, d: float, z: float, tall: float, top := 0.32, col := "454c54", lip := "2f7f6c") -> Array:
	var row: Array = [b(u - w * 0.94, v - d * 0.94, u + w * 0.94, v + d * 0.94, z - 7, z + 1, lip, O), [u - w, v - d, u + w, v + d, z, z + tall * 0.4, col, RF, 0.0, 0, 0.36, 0.0, 0.36], [u - w * 0.66, v - d * 0.66, u + w * 0.66, v + d * 0.66, z + tall * 0.36, z + tall, col, RF, 0.0, 0, 1.0 - top, 0.0, 0.96]]
	var ridge := Color(col).lightened(0.22).to_html(false)
	for e: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		var tip := Vector3(u + e.x * w * 1.05, v + e.y * d * 1.05, z + 16)
		var knee := Vector3(u + e.x * w * 0.66, v + e.y * d * 0.66, z + tall * 0.4)
		var bend := Vector3(u + e.x * w * 0.92, v + e.y * d * 0.92, z + tall * 0.09 + 3)
		row += [rod(tip, bend, 0.09, 0.12, 0.0, ridge), rod(bend, knee, 0.12, 0.12, 0.0, ridge), ball(tip.x, tip.y, 0.14, z + 12, z + 24, ridge)]
		if top < 0.75:
			row.append(rod(knee, Vector3(u + e.x * w * 0.66 * top, v, z + tall), 0.12, 0.12, 0.0, ridge))
	if top >= 0.75:                      # 위층을 받치는 아래 지붕
		return row
	row += [rod(Vector3(u - w * 0.7 * top, v, z + tall + 3), Vector3(u + w * 0.7 * top, v, z + tall + 3), 0.16, 0.16, 0.0, ridge)]
	for s: float in [-1.0, 1.0]:
		row.append(ball(u + s * w * 0.72 * top, v, 0.24, z + tall - 2, z + tall + 24, ridge))
	return row


# ---------------------------------------------------------------- 도시의 시계탑 (12×12)

## 그레이하버: 큰 항구 도시의 돌탑. 구리 돔 위에 금빛 돛배
func tower_grey() -> Array:
	var s := "d6ccb4"
	var hi := "ece4d0"
	var row: Array = [sq(6, 5.9, 0, 10, STONE2), sq(6, 5.3, 10, 22, STONE), sq(6, 4.6, 22, 196, s), sq(6, 4.85, 188, 204, hi, O), sq(6, 3.7, 200, 740, s), sq(6, 4.1, 204, 226, hi, O), sq(6, 4.0, 728, 744, hi, O), sq(6, 4.3, 742, 752, hi, O)]
	row += corners(6, 3.45, func(u: float, v: float) -> Array: return [b(u - 0.5, v - 0.5, u + 0.5, v + 0.5, 204, 736, Color(s).lightened(0.1).to_html(false), ST)])
	row += lancet(6, 0.0, 4.6, 1.35, 22, 158, hi, "2a3a34", M)
	for a: float in [-2.6, 2.6]:
		row += two(6, a - 0.34, a + 0.34, 4.6, 5.0, 22, 176, hi, ST) + two(6, a - 0.5, a + 0.5, 4.55, 5.1, 170, 180, hi)
	for a: float in [-1.55, 0.0, 1.55]:
		row += lancet(6, a, 3.7, 0.42, 250, 690, hi, "2c3c44")
	for z: float in [360, 470, 580]:
		row += two(6, -2.9, 2.9, 3.7, 3.82, z, z + 9, hi)
	row += [sq(6, 4.0, 750, 946, s), sq(6, 4.35, 938, 950, hi, O), sq(6, 4.6, 948, 958, hi, O)] + dial(6, 4.0, 844, 2.05, Vector2(9, 41), "b08a3c", GLOW, "3a3026")
	row += corners(6, 4.05, func(u: float, v: float) -> Array: return [b(u - 0.42, v - 0.42, u + 0.42, v + 0.42, 956, 1000, hi, ST), spike(u, v, 0.36, 1000, 1050, "6f9a86", M), ball(u, v, 0.14, 1044, 1058, GOLD)])
	row += [cz(6, 6, 2.3, 956, 1090, "3a4440", O), cz(6, 6, 3.3, 956, 968, hi, O), cz(6, 6, 3.35, 1078, 1094, hi, O)] + columns(6, 6, 2.95, 14, 966, 1080, hi, 0.24)
	row += [ball(6, 6, 3.05, 984, 1204, "6f9a86"), cz(6, 6, 0.95, 1186, 1240, hi, O), ball(6, 6, 1.0, 1218, 1262, "6f9a86"), cz(6, 6, 0.08, 1250, 1330, GOLD)]
	for i in 12:                         # 돔의 골
		var a := TAU * i / 12.0
		for j in 4:
			var q := [j * 0.36, (j + 1) * 0.36]
			row.append(rod(Vector3(6 + cos(a) * cos(q[0]) * 3.06, 6 + sin(a) * cos(q[0]) * 3.06, 1094 + sin(q[0]) * 111), Vector3(6 + cos(a) * cos(q[1]) * 3.06, 6 + sin(a) * cos(q[1]) * 3.06, 1094 + sin(q[1]) * 111), 0.07, 0.07, 0.0, "8fb6a2"))
	return row + [rod(Vector3(5.2, 6.8, 1300), Vector3(6.8, 5.2, 1300), 0.14, 0.1, 0.0, GOLD), rod(Vector3(5.0, 7.0, 1306), Vector3(5.3, 6.7, 1300), 0.06, 0.1, 0.0, GOLD), [5.45, 5.98, 6.75, 6.02, 1306, 1346, GOLD, M, 0.0, 0, 0.8, -0.3, 0.0, -PI / 4]]


## 애쉬포드: 동화 같은 붉은 벽돌 탑. 가파른 박공 넷과 아주 높은 뾰족지붕
func tower_ash() -> Array:
	var brick := "9c4636"
	var band := "e2d2ac"
	var slate := "46506a"
	var row: Array = [sq(6, 5.6, 0, 14, STONE2), sq(6, 4.7, 14, 60, STONE), sq(6, 4.2, 56, 700, brick)]
	for z: float in [60, 210, 330, 450, 570, 688]:
		row.append(sq(6, 4.32, z, z + 10, band, O))
	row += corners(6, 4.1, func(u: float, v: float) -> Array: return [b(u - 0.85, v - 0.85, u + 0.85, v + 0.85, 14, 260, brick), hip(u - 0.95, v - 0.95, u + 0.95, v + 0.95, 256, 306, band, O, 0.5), b(u - 0.55, v - 0.55, u + 0.55, v + 0.55, 280, 560, brick), hip(u - 0.62, v - 0.62, u + 0.62, v + 0.62, 556, 604, band, O, 0.6)])
	row += lancet(6, 0.0, 4.2, 1.2, 18, 190, band, "3a2a20", W)
	for z: float in [232, 352, 472, 592]:
		for a: float in [-1.5, 1.5] if z < 500 else [-1.9, -0.65, 0.65, 1.9]:
			row += lancet(6, a, 4.2, 0.46, z, z + 82, band)
	row += [sq(6, 4.5, 698, 712, band, O), sq(6, 4.1, 710, 910, brick)]
	# 시계마다 얹은 박공
	row += [roof(2.2, 9.7, 9.8, 10.4, 900, 1060, band, 0, O, 0.98), roof(2.5, 5.0, 9.5, 10.5, 900, 1046, slate, 0, RF, 0.98), roof(9.7, 2.2, 10.4, 9.8, 900, 1060, band, 1, O, 0.98), roof(5.0, 2.5, 10.5, 9.5, 900, 1046, slate, 1, RF, 0.98)]
	row += dial(6, 4.15, 822, 2.5, Vector2(12, 0), GOLD, "2b4a86", "f0d890", "f6e6b0", 12, O) + discs(6, 0.0, 4.35, 4.6, 962, 0.7, "e2b84a", M)
	row += corners(6, 4.15, func(u: float, v: float) -> Array: return [cz(u, v, 0.95, 660, 940, brick, ST), cz(u, v, 1.06, 930, 944, band, O), spike(u, v, 1.12, 942, 1130, slate, RF, 0.97), ball(u, v, 0.16, 1122, 1142, GOLD), trunk(0.3, 0.95, 610, 662, u, v, band, O)])
	row += [hip(2.4, 2.4, 9.6, 9.6, 908, 1400, slate, RF, 0.985)]
	for e: Array in [[1090, 2.35, 1.0], [1200, 1.55, 0.7]]:      # 뾰족지붕의 다락 창
		row += two(6, -0.45 * e[2], 0.45 * e[2], e[1] - 1.0, e[1] + 0.15, e[0], e[0] + 40 * e[2], band) + two(6, -0.24 * e[2], 0.24 * e[2], e[1], e[1] + 0.2, e[0] + 5, e[0] + 34 * e[2], "ffd98a", X)
		row += [roof(6 - 0.62 * e[2], 6, 6 + 0.62 * e[2], 6 + e[1] + 0.3, e[0] + 38 * e[2], e[0] + 90 * e[2], slate, 0, RF, 0.98), roof(6, 6 - 0.62 * e[2], 6 + e[1] + 0.3, 6 + 0.62 * e[2], e[0] + 38 * e[2], e[0] + 90 * e[2], slate, 1, RF, 0.98)]
	return row + [ball(6, 6, 0.26, 1388, 1416, GOLD), cz(6, 6, 0.06, 1400, 1470, GOLD), ball(6, 6, 0.13, 1440, 1452, GOLD), rod(Vector3(5.6, 6.4, 1462), Vector3(6.4, 5.6, 1462), 0.05, 0.05, 0.0, GOLD)]


## 밀브룩: 운하 도시의 벽돌탑. 하얀 팔각 등롱이 층층이 좁아지고 양파 지붕을 얹었어요
func tower_mill() -> Array:
	var brick := "a85a3e"
	var white := "f0ece0"
	var lead := "5c6e74"
	var row: Array = [sq(6, 5.4, 0, 16, STONE2), sq(6, 4.0, 16, 640, brick)]
	for i in 16:                         # 벽돌 사이의 흰 돌띠와 귀퉁이 돌
		var z := 40.0 + i * 37.0
		row.append(sq(6, 4.03, z, z + 7, white, O))
	row += corners(6, 3.75, func(u: float, v: float) -> Array: return [b(u - 0.36, v - 0.36, u + 0.36, v + 0.36, 16, 636, white, ST)])
	row += lancet(6, 0.0, 4.0, 1.1, 18, 150, white, "2f5a4a", W)
	for z: float in [190, 300, 410]:
		for a: float in [-1.4, 1.4]:
			row += lancet(6, a, 4.0, 0.55, z, z + 78, white)
			for s: float in [-0.9, 0.9]:      # 붉고 흰 덧문
				row += two(6, a + s - 0.24, a + s + 0.24, 4.0, 4.12, z, z + 58, "c23a30", W)
	row += [sq(6, 4.5, 632, 646, white, O), sq(6, 4.75, 644, 654, white, O)] + dial(6, 4.05, 560, 2.0, Vector2(3, 24), GOLD, "26352f", "f0d070", "f0d070", 12, O)
	for i in 13:                         # 난간
		row += two(6, -4.55 + i * 0.75, -4.4 + i * 0.75, 4.55, 4.68, 654, 682, white)
	row += two(6, -4.7, 4.7, 4.52, 4.72, 680, 686, white)
	# 팔각 등롱 두 층: 종이 들여다보여요
	for e: Array in [[2.9, 654.0, 800.0], [2.0, 890.0, 990.0]]:
		row += [cz(6, 6, e[0] * 0.5, e[1], e[2], "2c2622", O), cz(6, 6, e[0] + 0.1, e[1], e[1] + 22, white, O), cz(6, 6, e[0] + 0.15, e[2] - 22, e[2], white, O), cz(6, 6, e[0] + 0.45, e[2] - 4, e[2] + 6, white, O)] + columns(6, 6, e[0] - 0.12, 8, e[1] + 10, e[2] - 10, white, 0.26)
		for i in 5:
			var a := -0.5 + i * 0.64
			row.append(cz(6 + cos(a) * e[0] * 0.72, 6 + sin(a) * e[0] * 0.72, 0.26, e[2] - 62 - (i % 2) * 18, e[2] - 30, "b88a3a", M, 0.45))
	row += [ball(6, 6, 3.1, 772, 910, lead), cz(6, 6, 2.2, 880, 894, white, O), ball(6, 6, 2.25, 974, 1084, lead), spike(6, 6, 1.25, 1064, 1150, lead, M, 0.9), ball(6, 6, 0.34, 1140, 1168, GOLD), cz(6, 6, 0.06, 1160, 1230, GOLD)]
	return row + [rod(Vector3(5.3, 6.7, 1212), Vector3(6.5, 5.5, 1212), 0.05, 0.05, 0.0, GOLD), [5.7, 5.97, 6.5, 6.03, 1216, 1246, GOLD, M, 0.0, 0, 0.6, 0.3, 0.0, -PI / 4]]


## 아이언턴: 리벳을 박은 쇠기둥 넷 사이로 톱니바퀴가 그대로 드러난 탑
func tower_iron() -> Array:
	var iron := "6e4a38"
	var dark := "3e3230"
	var row: Array = [sq(6, 5.8, 0, 20, "7a6a5c"), sq(6, 5.2, 20, 74, "8a5a44"), sq(6, 5.35, 70, 80, dark, M)]
	row += lancet(6, 0.0, 5.2, 0.9, 20, 68, "c8a070", "2a2420", M)
	for e: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:      # 안으로 기운 다리
		row.append(rod(Vector3(6 + e.x * 4.7, 6 + e.y * 4.7, 80), Vector3(6 + e.x * 3.1, 6 + e.y * 3.1, 760), 0.4, 0.32, 0.0, iron))
	var half := func(z: float) -> float: return lerpf(4.7, 3.1, (z - 80.0) / 680.0)
	for i in 6:                          # 가로대와 엇갈린 쇠막대
		var z := 80.0 + i * 113.0
		var h: float = half.call(z)
		var h2: float = half.call(z + 113.0)
		for s: float in [-1.0, 1.0] if i < 6 else []:
			row += [rod(Vector3(6 + s * h, 6 + h, z), Vector3(6 - s * h2, 6 + h2, z + 113), 0.13, 0.13, 0.0, iron), rod(Vector3(6 + h, 6 + s * h, z), Vector3(6 + h2, 6 - s * h2, z + 113), 0.13, 0.13, 0.0, iron)]
		row += [b(6 - h2, 6 + h2 - 0.2, 6 + h2, 6 + h2 + 0.2, z + 104, z + 120, dark), b(6 + h2 - 0.2, 6 - h2, 6 + h2 + 0.2, 6 + h2, z + 104, z + 120, dark), b(6 - h2, 6 - h2 - 0.15, 6 + h2, 6 - h2 + 0.15, z + 106, z + 118, dark), b(6 - h2 - 0.15, 6 - h2, 6 - h2 + 0.15, 6 + h2, z + 106, z + 118, dark)]
	# 가운데의 굴대와 톱니바퀴들
	row += [cz(6, 6, 0.55, 80, 760, "8e979c"), cz(6, 6, 1.6, 80, 170, "7a5a44"), cz(6, 6, 1.7, 120, 128, "c8963a"), ball(6, 6, 1.6, 140, 200, "7a5a44")]
	for e: Array in [[4.9, 7.6, 300.0, 1.9, "b8843a", 14], [7.5, 7.9, 392.0, 1.35, "8e979c", 11], [5.4, 7.7, 480.0, 1.5, "a86a34", 12], [7.1, 7.6, 580.0, 1.2, "b8843a", 10]]:
		row += [cv(e[0], e[1] - 0.16, e[1] + 0.16, e[2], e[3], e[4]), cv(e[0], e[1] - 0.2, e[1] + 0.2, e[2], e[3] * 0.72, dark), cv(e[0], e[1] - 0.24, e[1] + 0.24, e[2], e[3] * 0.24, e[4])]
		for i in e[5]:
			var a: float = TAU * i / e[5]
			row.append(rod(Vector3(e[0] + cos(a) * e[3] * (0.2 if i % 3 == 0 else 0.92), e[1] + (0.2 if i % 3 == 0 else 0.0), e[2] + sin(a) * e[3] * (0.2 if i % 3 == 0 else 0.92) * Z), Vector3(e[0] + cos(a) * e[3] * 1.12, e[1], e[2] + sin(a) * e[3] * 1.12 * Z), 0.12, 0.12, 0.0, e[4]))
	for e: Array in [[7.8, 5.0, 340.0, 1.8, "a86a34"], [7.6, 7.0, 470.0, 1.3, "b8843a"], [7.4, 4.8, 570.0, 1.2, "8e979c"]]:
		row += [cu(e[0] - 0.16, e[0] + 0.16, e[1], e[2], e[3], e[4]), cu(e[0] - 0.2, e[0] + 0.2, e[1], e[2], e[3] * 0.7, dark), cu(e[0] - 0.24, e[0] + 0.24, e[1], e[2], e[3] * 0.24, e[4])]
		for i in 10:
			var a: float = TAU * i / 10.0
			row.append(rod(Vector3(e[0], e[1] + cos(a) * e[3] * 0.9, e[2] + sin(a) * e[3] * 0.9 * Z), Vector3(e[0], e[1] + cos(a) * e[3] * 1.12, e[2] + sin(a) * e[3] * 1.12 * Z), 0.12, 0.12, 0.0, e[4]))
	# 시계실: 판을 덧대고 리벳을 박은 쇠 상자
	row += [sq(6, 4.3, 752, 768, dark, M), sq(6, 3.8, 766, 986, "8a4a30", M), sq(6, 4.1, 980, 996, dark, M)] + corners(6, 3.7, func(u: float, v: float) -> Array: return [b(u - 0.32, v - 0.32, u + 0.32, v + 0.32, 766, 984, dark)])
	for i in 9:
		row += two(6, -3.3 + i * 0.8, -3.16 + i * 0.8, 3.8, 3.9, 772, 778, "c8a070", M) + two(6, -3.3 + i * 0.8, -3.16 + i * 0.8, 3.8, 3.9, 970, 976, "c8a070", M)
	row += dial(6, 3.85, 874, 2.6, Vector2(6, 52), dark, "f2d8a0", "3a2418", "7a1a12")
	row += [hip(2.1, 2.1, 9.9, 9.9, 994, 1070, "4f8a78", M, 0.7), sq(6, 1.3, 1040, 1130, dark, M, 0.02), cz(6, 6, 0.75, 1060, 1112, "c8963a", M, 0.4), hip(4.2, 4.2, 7.8, 7.8, 1128, 1190, "4f8a78", M, 0.9), cz(6, 6, 0.07, 1180, 1270, "8e979c"), ball(6, 6, 0.16, 1262, 1276, "e83a2a", X)]
	return row + [cz(2.9, 3.2, 0.5, 990, 1150, dark), cz(2.9, 3.2, 0.62, 1138, 1152, iron), rod(Vector3(9.8, 9.0, 90), Vector3(8.9, 9.1, 420), 0.16, 0.16, 0.0, "4f8a78")]


## 파인릿지: 통나무로 짠 커다란 뻐꾸기 시계. 풀이 자라는 지붕과 솔방울 추
func tower_pine() -> Array:
	var log_ := "8a5e38"
	var dark := "5a3c26"
	var row: Array = [[0.6, 0.6, 11.4, 11.4, 0, 26, "7c8068", BD, 0.3, 0], sq(6, 4.6, 20, 120, "8c8a78"), sq(6, 4.75, 114, 124, dark, W)]
	row += two(6, -1.0, 1.0, 4.6, 4.75, 24, 100, dark, W) + two(6, -0.78, 0.78, 4.7, 4.85, 24, 92, "b0804a", W)
	for i in 22:                         # 가로로 쌓은 통나무
		var z := 130.0 + i * 24.0
		row += [cu(2.0, 10.0, 9.2, z, 0.34, log_ if i % 2 else "966a42", W), cv(9.2, 2.0, 10.0, z + 12.0, 0.34, "966a42" if i % 2 else log_, W)]
	row += [b(2.8, 2.8, 9.2, 9.2, 118, 660, dark, W)]
	for z: float in [200, 330]:
		row += two(6, -1.0, 1.0, 3.4, 3.62, z, z + 74, "e4d4ac", W) + two(6, -0.82, 0.82, 3.5, 3.68, z + 6, z + 68, "ffd98a", X) + two(6, -0.06, 0.06, 3.5, 3.74, z + 4, z + 70, "e4d4ac", W) + two(6, -1.3, 1.3, 3.5, 4.1, z - 16, z - 2, dark, W)
		for i in 6:
			row += two(6, -1.2 + i * 0.42, -0.9 + i * 0.42, 3.75, 4.05, z - 3, z + 9 + i % 3 * 3, ["d8485a", "f0c848", "e8e4d8"][i % 3], L)
	# 뻐꾸기집: 앞으로 튀어나온 큰 박공지붕
	row += [sq(6, 4.7, 640, 656, dark, W), sq(6, 4.35, 654, 880, "a8763f", W)] + corners(6, 4.3, func(u: float, v: float) -> Array: return [b(u - 0.3, v - 0.3, u + 0.3, v + 0.3, 654, 884, dark, W)])
	row += [roof(-0.2, 1.0, 12.2, 11.2, 860, 1110, "6f8f42", 0, L, 0.97), roof(0.2, 1.4, 11.8, 11.1, 846, 1094, dark, 0, W, 0.97), roof(1.0, 10.2, 11.0, 11.4, 868, 1078, "b8864c", 0, W, 0.97)]
	for s: float in [-1.0, 1.0]:         # 박공 끝의 엇갈린 나무 (사슴뿔처럼)
		row += [rod(Vector3(6 - s * 0.7, 11.75, 1070), Vector3(6 + s * 1.7, 11.75, 1166), 0.17, 0.1, 0.0, dark), rod(Vector3(6 + s * 1.1, 11.75, 1142), Vector3(6 + s * 1.0, 11.75, 1182), 0.1, 0.06, 0.0, dark), rod(Vector3(6 + s * 6.0, 11.6, 868), Vector3(6, 11.6, 1106), 0.2, 0.2, 0.0, "c89a5c")]
	row += [b(4.9, 11.4, 7.1, 11.7, 936, 1012, dark, W), b(5.15, 11.5, 6.85, 11.78, 942, 1004, "2a1c12", O), rod(Vector3(6, 11.5, 966), Vector3(6, 12.0, 972), 0.34, 0.26, 0.1, "4a86b4"), ball(6, 11.95, 0.24, 976, 996, "4a86b4"), spike(6, 11.98, 0.1, 984, 990, "f0b040", M, 0.5)]
	row += dial(6, 4.35, 766, 2.35, Vector2(4, 8), "6f8f42", "f0e0b8", "4a2e1a", "4a2e1a", 12, W)
	for i in 14:                         # 시계를 두른 솔가지
		var a := TAU * i / 14.0
		row += [ball(6 + cos(a) * 2.75, 10.5, 0.42, 766 + sin(a) * 2.75 * Z - 15, 766 + sin(a) * 2.75 * Z + 17, "3f6a34" if i % 2 else "557f3e", L), ball(10.5, 6 + cos(a) * 2.75, 0.42, 766 + sin(a) * 2.75 * Z - 15, 766 + sin(a) * 2.75 * Z + 17, "3f6a34" if i % 2 else "557f3e", L)]
	for e: Array in [[4.7, 520.0], [7.2, 440.0]]:      # 쇠사슬에 매달린 솔방울 추
		row += [cz(e[0], 10.7, 0.05, e[1] + 70, 650, "8e979c"), ball(e[0], 10.7, 0.46, e[1], e[1] + 80, "6a4426", RF), cz(10.7, e[0], 0.05, e[1] + 120, 650, "8e979c"), ball(10.7, e[0], 0.46, e[1] + 50, e[1] + 130, "6a4426", RF)]
	for i in 12:                         # 돌벽을 타고 오른 이끼와 담쟁이
		row.append(ball(9.6 - (i * 5 % 12) * 0.25, 10.5, 0.55, 20 + i * 8, 56 + i * 9, "4f7436", L))
	return row


## 레드필드: 밤새 번쩍이던 도시의 검은 탑. 금띠와 네온, 부챗살처럼 펼친 꼭대기
func tower_red() -> Array:
	var black := "22202a"
	var gold := "d8a840"
	var row: Array = [sq(6, 5.8, 0, 12, "3a3640", O), sq(6, 5.2, 12, 150, black, O), sq(6, 5.35, 144, 154, gold, M), sq(6, 4.4, 150, 430, black, O), sq(6, 4.52, 424, 434, gold, M), sq(6, 3.8, 430, 720, black, O), sq(6, 3.95, 712, 724, gold, M)]
	row += two(6, -1.6, 1.6, 5.2, 5.3, 12, 116, gold, M) + two(6, -1.4, 1.4, 5.25, 5.36, 12, 106, "ff5a7a", X) + two(6, -0.06, 0.06, 5.3, 5.42, 12, 108, black)
	for i in 5:                          # 치솟는 금줄과 네온관
		var a := -3.2 + i * 1.6
		row += two(6, a - 0.13, a + 0.13, 4.4, 4.62, 154, 424, gold, M) + two(6, a - 0.12 + 0.0, a + 0.12, 3.8, 4.0, 434, 712, gold, M)
	for i in 4:
		var a := -2.4 + i * 1.6
		row += two(6, a - 0.09, a + 0.09, 4.4, 4.56, 176, 404, "ff3a78" if i % 2 else "3ad8f0", X) + two(6, a - 0.5, a + 0.5, 3.8, 3.86, 460, 690, "4a3a5e", G)
	for i in 5:
		row += two(6, -3.3, 3.3, 3.8, 3.98, 470 + i * 50, 474 + i * 50, "ffc850", X)
	# 시계: 전구를 두른 둥근 판이 탑보다 커요
	row += [cv(6, 5.0, 10.2, 830, 3.5, black, O), cu(5.0, 10.2, 6, 830, 3.5, black, O), sq(6, 3.4, 720, 940, black, O)]
	row += discs(6, 0.0, 4.1, 4.3, 830, 3.5, gold, M) + discs(6, 0.0, 4.2, 4.4, 830, 3.2, "7a1430", O)
	row += dial(6, 4.3, 830, 2.4, Vector2(11, 57), "ff4a86", "1a1626", "ffd866", "fff0b0", 12, O)
	for i in 22:
		var p := Vector2.from_angle(TAU * i / 22.0) * 2.96
		row += [ball(6 + p.x, 10.45, 0.15, 824 + p.y * Z, 836 + p.y * Z, "fff0b8" if i % 2 else "ffb040", X), ball(10.45, 6 + p.x, 0.15, 824 + p.y * Z, 836 + p.y * Z, "fff0b8" if i % 2 else "ffb040", X)]
	row += [sq(6, 3.0, 936, 1010, black, O), sq(6, 3.15, 1004, 1014, gold, M), sq(6, 2.2, 1010, 1070, black, O), sq(6, 2.35, 1064, 1074, gold, M)]
	for i in 9:                          # 햇살처럼 펼쳐진 금빛 부채
		var a := PI * (i + 0.5) / 9.0
		var long := 3.5 if i % 2 == 0 else 2.7
		row += [rod(Vector3(6 + cos(a) * 0.5, 6 - cos(a) * 0.5, 1072 + sin(a) * 16), Vector3(6 + cos(a) * long * 0.8, 6 - cos(a) * long * 0.8, 1072 + sin(a) * long * 48), 0.17, 0.08, 0.0, gold), ball(6 + cos(a) * long * 0.8, 6 - cos(a) * long * 0.8, 0.17, 1066 + sin(a) * long * 48, 1080 + sin(a) * long * 48, "ff5a7a" if i % 2 else "fff0b8", X)]
	return row + [ball(6, 6, 0.95, 1050, 1112, "ff4a6a", X), cz(6, 6, 0.09, 1100, 1340, gold), ball(6, 6, 0.2, 1330, 1346, "ff3a3a", X)]


## 노스게이트: 성문 같은 돌 축대 위의 이층 누각. 처마마다 등이 걸리고 가운데에 큰 종
func tower_north() -> Array:
	var wood := "9a3428"
	var row: Array = [sq(6, 5.95, 0, 8, STONE2), [0.3, 0.3, 11.7, 11.7, 6, 250, "aaa595", ST, 0.02, 0, 0.12, 0.0, 0.12], sq(6, 5.25, 246, 256, STONE, ST)]
	row += lancet(6, 0.0, 5.55, 1.5, 10, 156, "8c877b", "241c18", O)
	for i in 8:                          # 여장
		row += two(6, -5.1 + i * 1.32, -4.2 + i * 1.32, 4.85, 5.2, 254, 288, "aaa595", ST)
	var tier := func(h: float, z0: float, z1: float) -> void:
		for i in 4:
			for j in 4:
				if i in [0, 3] or j in [0, 3]:
					row.append(cz(6 - h + h * 2.0 * i / 3.0, 6 - h + h * 2.0 * j / 3.0, 0.24, z0, z1, wood, W))
		row.append_array([b(6 - h - 0.1, 6 + h - 0.1, 6 + h + 0.1, 6 + h + 0.12, z1 - 30, z1 - 14, "2f7f6c", O), b(6 + h - 0.1, 6 - h - 0.1, 6 + h + 0.12, 6 + h + 0.1, z1 - 30, z1 - 14, "2f7f6c", O)])
		for i in 9:                      # 단청 무늬의 공포
			var a := -h + h * 2.0 * i / 8.0
			row.append_array([b(6 + a - 0.24, 6 + h - 0.1, 6 + a + 0.24, 6 + h + 0.4, z1 - 14, z1 + 2, ["d8a83c", "3a6a9a", "c04a34"][i % 3], O), b(6 + h - 0.1, 6 + a - 0.24, 6 + h + 0.4, 6 + a + 0.24, z1 - 14, z1 + 2, ["d8a83c", "3a6a9a", "c04a34"][i % 3], O)])
	# 아래층: 트인 다락에 종
	tier.call(3.9, 254.0, 420.0)
	row += [cz(6, 6, 1.7, 290, 380, "5a6a54"), ball(6, 6, 1.7, 350, 410, "5a6a54"), cz(6, 6, 1.82, 288, 300, "7a8a64")]
	for i in 7:
		row += two(6, -3.8 + i * 1.22, -3.66 + i * 1.22, 4.0, 4.12, 254, 292, wood, W)
	row += two(6, -4.0, 4.0, 3.98, 4.14, 288, 296, wood, W) + tiled(6, 6, 5.75, 5.75, 424, 120, 0.8)
	# 위층: 살창 가운데의 시계
	row += [b(3.1, 3.1, 8.9, 8.9, 500, 708, "ece2ca", O)]
	tier.call(2.95, 500.0, 712.0)
	for i in 13:
		row += two(6, -2.7 + i * 0.45, -2.64 + i * 0.45, 2.92, 3.0, 516, 660, wood, W)
	row += dial(6, 3.02, 584, 1.55, Vector2(1, 33), wood, "f6ecd0", "8e2a20", "2a1c18", 12, X) + tiled(6, 6, 4.8, 4.8, 716, 180, 0.34)
	for h: Array in [[5.5, 430.0], [4.55, 722.0]]:      # 추녀 끝마다 등과 풍경
		for e: Vector2 in [Vector2(-1, 1), Vector2(1, 1), Vector2(1, -1)]:
			row += [cz(6 + e.x * h[0], 6 + e.y * h[0], 0.03, h[1] - 44, h[1], INK), ball(6 + e.x * h[0], 6 + e.y * h[0], 0.4, h[1] - 80, h[1] - 42, "ff6a3a", X), cz(6 + e.x * h[0], 6 + e.y * h[0], 0.18, h[1] - 84, h[1] - 77, GOLD)]
	return row


## 스톤크릭: 어깨가 둥근 분홍빛 화강암 탑. 초록 구리 관을 쓰고, 발치에서 네 거인이 둥근 등을 들고 있어요
func tower_stone() -> Array:
	var s := "cdb296"
	var pale := "e4d2b6"
	var cop := "6f9a86"
	var row: Array = [sq(6, 5.8, 0, 14, STONE2), [1.0, 1.0, 11.0, 11.0, 12, 180, s, ST, 0.5, 0], [1.9, 1.9, 10.1, 10.1, 160, 780, s, ST, 0.8, 0]]
	for i in 5:                          # 끝없이 올라가는 세로줄
		var a := -2.6 + i * 1.3
		row += two(6, a - 0.22, a + 0.22, 4.0, 4.3, 176, 700 + (40 if i == 2 else (20 if i in [1, 3] else 0)), pale, ST)
	for i in 4:
		row += two(6, -2.2 + i * 1.3, -1.7 + i * 1.3, 4.05, 4.14, 220, 660, "2f3c40", G)
	row += lancet(6, 0.0, 5.0, 1.5, 14, 160, pale, "4a3a2a", M)
	for e: Array in [[-3.1, 9.95], [3.1, 9.95]]:      # 등을 든 거인
		for k in 2:
			var p := Vector2(6 + e[0], 11.2) if k == 0 else Vector2(11.2, 6 + e[0])
			row += [b(p.x - 0.75, p.y - 0.75, p.x + 0.75, p.y + 0.6, 12, 60, pale, ST, 0.04), rod(Vector3(p.x, p.y, 62), Vector3(p.x, p.y, 122), 0.6, 0.5, 0.2, s), rod(Vector3(p.x - 0.36, p.y, 124), Vector3(p.x + 0.36, p.y, 124), 0.3, 0.3, 0.2, s), ball(p.x, p.y, 0.32, 132, 162, s), ball(p.x + (0.0 if k == 0 else 0.35), p.y + (0.35 if k == 0 else 0.0), 0.52, 88, 130, "ffe2a0", X)]
	row += [[2.3, 2.3, 9.7, 9.7, 770, 960, s, ST, 0.7, 0], sq(6, 4.25, 766, 780, pale, O)]
	row += dial(6, 3.75, 862, 2.45, Vector2(10, 10), cop, "f2e6c6", "4a6a5a", "2f4a3e")
	for i in 7:                          # 시계 위로 퍼지는 햇살
		var a := PI * (i + 1) / 8.0
		row += [rod(Vector3(6 + cos(a) * 2.9, 9.75, 862 + sin(a) * 2.9 * Z), Vector3(6 + cos(a) * 3.5, 9.75, 862 + sin(a) * 3.5 * Z), 0.12, 0.12, 0.0, GOLD), rod(Vector3(9.75, 6 + cos(a) * 2.9, 862 + sin(a) * 2.9 * Z), Vector3(9.75, 6 + cos(a) * 3.5, 862 + sin(a) * 3.5 * Z), 0.12, 0.12, 0.0, GOLD)]
	# 구리 관: 층마다 둥글게 물러나요
	for e: Array in [[3.3, 950, 1010], [2.6, 1000, 1070], [1.8, 1060, 1130]]:
		row += [[6 - e[0], 6 - e[0], 6 + e[0], 6 + e[0], e[1], e[2], cop, M, 0.6, 0], sq(6, e[0] + 0.12, e[1] + 6, e[1] + 14, "8fb6a2", M, 0.5)]
		for i in 6:
			var a: float = -e[0] + 0.5 + (e[0] * 2.0 - 1.0) * i / 5.0
			row += two(6, a - 0.08, a + 0.08, e[0], e[0] + 0.16, e[1] + 14, e[2] - 16, "8fb6a2", M)
	return row + [ball(6, 6, 1.35, 1096, 1190, cop), ball(6, 6, 0.42, 1184, 1216, "ffe2a0", X), cz(6, 6, 0.06, 1210, 1280, GOLD)]


## 메이플턴: 대학 도시의 노란 벽돌 종탑. 바람이 드나드는 아치 셋과 붉은 기와, 담쟁이
func tower_maple() -> Array:
	var brick := "c8a462"
	var white := "f2ead6"
	var row: Array = [sq(6, 5.2, 0, 12, STONE2), sq(6, 4.5, 12, 110, STONE), sq(6, 4.65, 104, 116, white, O), sq(6, 3.7, 112, 800, brick)]
	row += corners(6, 3.45, func(u: float, v: float) -> Array: return [b(u - 0.55, v - 0.55, u + 0.55, v + 0.55, 112, 800, "d4b274", ST)])
	row += lancet(6, 0.0, 4.5, 1.0, 14, 100, white, "5a2a22", W)
	for i in 5:
		row += lancet(6, 0.0, 3.7, 0.34, 160 + i * 84, 214 + i * 84, white)
	for a: float in [-1.7, 1.7]:         # 길게 파인 벽
		row += two(6, a - 0.36, a + 0.36, 3.7, 3.76, 150, 560, "b08c4e", ST)
	for i in 9:                          # 처마 밑의 작은 아치들
		row += discs(6, -3.0 + i * 0.75, 3.7, 3.86, 588, 0.3, white)
	row += two(6, -3.4, 3.4, 3.7, 3.9, 592, 604, white) + dial(6, 3.75, 700, 2.1, Vector2(8, 28), white, "faf6e8", "2c3a5a", "2c3a5a")
	row += [sq(6, 4.3, 796, 808, white, O), sq(6, 4.6, 806, 816, white, O)]
	# 아치 셋이 뚫린 종루
	row += [sq(6, 2.2, 814, 960, "2e2620", O), sq(6, 3.9, 814, 838, brick), sq(6, 3.95, 944, 976, brick)] + corners(6, 3.5, func(u: float, v: float) -> Array: return [b(u - 0.42, v - 0.42, u + 0.42, v + 0.42, 814, 960, brick, ST)])
	for a: float in [-2.3, 0.0, 2.3]:
		row += [[6 + a - 1.15, 9.25, 6 + a + 1.15, 9.7, 836, 950, white, ST, 0.0, 6, 0.86, 0.0, 66 / Z], [9.475 - 1.15, 6 + a - 0.225, 9.475 + 1.15, 6 + a + 0.225, 836, 950, white, ST, 0.0, 6, 0.86, 0.0, 66 / Z, PI * 0.5]]
		row += [cz(6 + a * 0.9, 8.7, 0.5, 866, 906, "b88a3a", M, 0.4), cz(8.7, 6 + a * 0.9, 0.5, 866, 906, "b88a3a", M, 0.4)]
	row += [sq(6, 4.4, 972, 984, white, O), sq(6, 4.7, 982, 992, white, O), hip(1.4, 1.4, 10.6, 10.6, 990, 1240, "a8482e", RF, 0.98), ball(6, 6, 0.24, 1230, 1254, GOLD), cz(6, 6, 0.06, 1240, 1310, GOLD)]
	for i in 7:                          # 꼭대기의 단풍잎
		var a := PI * i / 6.0 + (0.0 if i % 2 else 0.0)
		row.append(rod(Vector3(6, 6, 1306), Vector3(6 + cos(a) * 0.62 * (1.0 if i % 2 == 0 else 0.7), 6 - cos(a) * 0.62 * (1.0 if i % 2 == 0 else 0.7), 1306 + sin(a) * 44 * (1.0 if i % 2 == 0 else 0.7)), 0.14, 0.04, 0.05, "d8582a"))
	for i in 34:                         # 붉게 물든 담쟁이
		var h := float(i * 37 % 100) / 100.0
		var u := 9.6 - float(i * 53 % 100) / 100.0 * (3.6 - h * 2.6)
		row.append(ball(u, 9.75, 0.46, 100 + h * 420, 136 + h * 420, ["b8482a", "d0782e", "9a3a26", "7a8a3a"][i % 4], L))
	return row


## 포그헤이븐: 안개 속에서도 보이게 등대를 닮은 하얀 탑. 놋쇠 테를 두른 시계와 뱃사람의 물건들
func tower_fog() -> Array:
	var white := "eef0ec"
	var blue := "2f5a78"
	var brass := "c89a4a"
	var row: Array = [[0.3, 0.3, 11.7, 11.7, 0, 30, "8a8c88", BD, 0.3, 0], cz(6, 6, 5.2, 24, 44, "b8bab4", ST), trunk(4.4, 2.75, 40, 760, 6, 6, white, O)]
	for e: Array in [[150.0, 250.0], [390.0, 480.0], [600.0, 680.0]]:      # 파란 띠
		var r0 := lerpf(4.4, 2.75, (e[0] - 40.0) / 720.0) + 0.05
		var r1 := lerpf(4.4, 2.75, (e[1] - 40.0) / 720.0) + 0.05
		row.append(trunk(r0, r1, e[0], e[1], 6, 6, blue, O))
	for i in 5:                          # 배의 둥근 창
		var z := 200.0 + i * 118.0
		var r := lerpf(4.4, 2.75, (z - 40.0) / 720.0)
		for a: float in [0.1 + (i % 2) * 0.55, 1.0 + (i % 2) * 0.45]:
			row += [_plate(6, 6, a, r - 0.05, 0.12, 0.5, z - 0.5 * Z, z + 0.5 * Z, brass, M, 4), _plate(6, 6, a, r, 0.12, 0.38, z - 0.38 * Z, z + 0.38 * Z, "ffe4a8" if i % 2 else "34505e", X if i % 2 else G, 4)]
	row += [b(4.9, 9.4, 7.1, 10.7, 40, 128, white, O, 0.05), b(5.2, 10.6, 6.8, 10.8, 42, 116, blue, W), roof(4.6, 9.4, 7.4, 11.0, 126, 164, blue, 0, M)]
	# 시계를 두른 네모난 몸통
	row += [cz(6, 6, 3.7, 748, 764, brass), [2.7, 2.7, 9.3, 9.3, 760, 960, white, O, 0.5, 0], sq(6, 3.42, 760, 772, blue, O, 0.4), sq(6, 3.42, 946, 960, blue, O, 0.4)] + dial(6, 3.35, 858, 2.2, Vector2(5, 19), brass, "f6f2e2", "1f3a52", "b8322a")
	for i in 8:                          # 시계 테의 나사
		var p := Vector2.from_angle(TAU * i / 8.0 + 0.39) * 2.38
		row += [ball(6 + p.x, 9.52, 0.12, 853 + p.y * Z, 863 + p.y * Z, "7a5a2a"), ball(9.52, 6 + p.x, 0.12, 853 + p.y * Z, 863 + p.y * Z, "7a5a2a")]
	# 등실
	row += [cz(6, 6, 4.4, 958, 970, blue, O)] + rail(6, 6, 4.3, 984, 26, white)
	row += [cz(6, 6, 4.34, 994, 999, white, O)]
	row += [cz(6, 6, 2.2, 968, 1000, white, O), cz(6, 6, 2.05, 1000, 1110, "a8ccd4", G), cz(6, 6, 1.0, 1010, 1100, "fff2b8", X), cz(6, 6, 2.5, 1106, 1118, blue, O), ball(6, 6, 2.35, 1070, 1170, blue), cz(6, 6, 0.4, 1160, 1190, brass), ball(6, 6, 0.36, 1184, 1210, brass), cz(6, 6, 0.06, 1200, 1290, white)]
	for i in 10:
		var p := Vector2(6, 6) + Vector2.from_angle(TAU * i / 10.0) * 2.1
		row.append(cz(p.x, p.y, 0.07, 1000, 1110, blue))
	# 발치: 닻과 밧줄, 부표
	row += [rod(Vector3(9.4, 10.4, 34), Vector3(9.4, 10.0, 130), 0.16, 0.14, 0.0, "3a4246"), rod(Vector3(8.4, 10.5, 58), Vector3(9.4, 10.6, 32), 0.1, 0.18, 0.1, "3a4246"), rod(Vector3(10.4, 10.5, 58), Vector3(9.4, 10.6, 32), 0.1, 0.18, 0.1, "3a4246"), rod(Vector3(8.8, 10.05, 112), Vector3(10.0, 10.05, 112), 0.1, 0.1, 0.0, "3a4246"),
		cz(10.5, 4.0, 0.7, 28, 64, "c8322a", M, 0.3), cz(10.5, 4.0, 0.5, 60, 76, white, O), cz(2.6, 10.4, 0.62, 28, 38, "c8a870", C), cz(2.6, 10.4, 0.5, 38, 46, "b89860", C)]
	return row


# ---------------------------------------------------------------- 마을 역의 작은 시계탑 (5×5)

func halt_towers() -> Dictionary:
	var out := {}
	var c := 2.5
	# 0 널빤지 탑: 종이 든 지붕창과 닭 풍향계
	var row: Array = [sq(c, 2.3, 0, 12, STONE2), sq(c, 1.7, 12, 250, "e8ece6", O)]
	for i in 17:
		row += two(c, -1.7, 1.7, 1.7, 1.73, 26 + i * 13, 27.4 + i * 13, "b8c0bc")
	row += corners(c, 1.62, func(u: float, v: float) -> Array: return [b(u - 0.17, v - 0.17, u + 0.17, v + 0.17, 12, 252, "5a84a4", W)]) + two(c, -0.5, 0.5, 1.7, 1.82, 12, 78, "5a84a4", W) + two(c, -0.34, 0.34, 1.7, 1.8, 104, 142, "2a3a44", G)
	row += dial(c, 1.72, 202, 0.95, Vector2(7, 5), "5a84a4") + [sq(c, 2.0, 250, 260, "f6f6f0", W), hip(0.3, 0.3, 4.7, 4.7, 258, 306, "4a5a6a", RF, 0.55), sq(c, 0.95, 290, 350, "e8ece6", W)] + lancet(c, 0.0, 0.95, 0.45, 298, 342, "f6f6f0", "2a2622", O) + [cz(c, c, 0.3, 306, 330, "b88a3a", M, 0.4), hip(1.2, 1.2, 3.8, 3.8, 348, 410, "4a5a6a", RF, 0.96), cz(c, c, 0.035, 400, 450, INK), rod(Vector3(2.0, 3.0, 436), Vector3(3.0, 2.0, 436), 0.04, 0.04, 0.0, INK), ball(2.7, 2.3, 0.2, 438, 456, INK)]
	out["ht0"] = row
	# 1 거친 돌로 쌓은 망루
	row = [[0.1, 0.1, 4.9, 4.9, 0, 40, "8c877b", BD, 0.2, 0], [0.5, 0.5, 4.5, 4.5, 10, 300, "a39e92", ST, 0.06, 0, 0.12, 0.0, 0.12], sq(c, 1.95, 296, 312, STONE2, ST)]
	for i in 5:
		row += two(c, -1.95 + i * 0.86, -1.5 + i * 0.86, 1.62, 1.95, 310, 338, "a39e92", ST)
	row += [b(0.6, 0.6, 1.1, 1.1, 310, 338, "a39e92", ST), sq(c, 0.8, 300, 360, "8c877b", ST), spike(c, c, 1.2, 358, 440, "4c5a34", L, 0.96)] + lancet(c, 0.0, 1.93, 0.55, 10, 84, STONE2, "3a2a1c", W) + two(c, -0.12, 0.12, 1.84, 1.92, 120, 160, "1c1a18") + dial(c, 1.78, 238, 1.02, Vector2(4, 44), "5a564c", "e4dcc4", "3a3428", "3a3428", 12, ST)
	for i in 14:
		row.append(ball(0.9 + (i * 7 % 10) * 0.2, 4.4, 0.34, 6 + i * 9, 34 + i * 10, "4c6a34", L))
	out["ht1"] = row
	# 2 통나무 탑
	row = [[0.2, 0.2, 4.8, 4.8, 0, 26, "7c7868", BD, 0.2, 0], sq(c, 1.6, 20, 236, "5a3c26", W)]
	for i in 13:
		row += [cu(0.5, 4.5, 4.1, 30 + i * 17.0, 0.23, "8a5e38" if i % 2 else "9a6c44", W), cv(4.1, 0.5, 4.5, 38 + i * 17.0, 0.23, "9a6c44" if i % 2 else "8a5e38", W)]
	row += two(c, -0.55, 0.55, 1.6, 1.92, 22, 88, "3e2a1a", W) + two(c, -1.15, 1.15, 1.6, 1.88, 150, 236, "c89a5c", W) + dial(c, 1.9, 193, 0.96, Vector2(2, 50), "5a3c26", "f0e2be", "4a2e1a", "4a2e1a")
	row += [roof(-0.1, 0.0, 5.1, 4.65, 240, 370, "3f5a3a", 0, RF, 0.97), roof(0.3, 4.2, 4.7, 4.84, 240, 350, "9a6c44", 0, W, 0.97), b(2.1, 4.8, 2.9, 5.0, 262, 296, "2a1c12", O), rod(Vector3(2.0, 5.0, 330), Vector3(3.1, 5.0, 404), 0.09, 0.06, 0.0, "c89a5c"), rod(Vector3(3.0, 5.0, 330), Vector3(1.9, 5.0, 404), 0.09, 0.06, 0.0, "c89a5c")]
	out["ht2"] = row
	# 3 붉은 헛간 탑과 곡식 창고의 지붕
	row = [sq(c, 2.2, 0, 14, STONE2), sq(c, 1.8, 14, 230, "a03a2c", W)]
	for i in 7:
		row += two(c, -1.72 + i * 0.55, -1.68 + i * 0.55, 1.8, 1.83, 14, 230, "7a2a20")
	row += two(c, -0.8, 0.8, 1.8, 1.88, 14, 92, "f0ece0", W) + two(c, -0.7, 0.7, 1.84, 1.92, 18, 86, "a03a2c", W) + [rod(Vector3(1.8, 4.42, 18), Vector3(3.2, 4.42, 86), 0.06, 0.06, 0.0, "f0ece0"), rod(Vector3(3.2, 4.42, 18), Vector3(1.8, 4.42, 86), 0.06, 0.06, 0.0, "f0ece0"), rod(Vector3(4.42, 1.8, 18), Vector3(4.42, 3.2, 86), 0.06, 0.06, 0.0, "f0ece0"), rod(Vector3(4.42, 3.2, 18), Vector3(4.42, 1.8, 86), 0.06, 0.06, 0.0, "f0ece0")]
	row += dial(c, 1.84, 168, 1.05, Vector2(6, 15), "f0ece0") + [roof(0.4, 0.4, 4.6, 4.6, 228, 290, "8a9094", 0, M, 0.42), roof(1.3, 0.4, 3.7, 4.6, 286, 330, "8a9094", 0, M, 0.96), cz(c, c, 0.5, 318, 350, "f0ece0", W), spike(c, c, 0.62, 348, 386, "8a9094", M), cz(c, c, 0.03, 380, 430, INK), rod(Vector3(2.0, 3.0, 412), Vector3(3.0, 2.0, 412), 0.04, 0.04, 0.0, INK), rod(Vector3(2.2, 2.8, 420), Vector3(2.8, 2.2, 420), 0.13, 0.13, 0.0, INK)]
	out["ht3"] = row
	# 4 나무 다리 위의 물탱크 시계
	row = mast(c, c, 1.6, 0, 200, 50, "7a5636")
	for s: float in [-1.0, 1.0]:
		row += [rod(Vector3(c - s * 1.6, 4.1, 10), Vector3(c + s * 1.6, 4.1, 190), 0.08, 0.08, 0.0, "7a5636"), rod(Vector3(4.1, c - s * 1.6, 10), Vector3(4.1, c + s * 1.6, 190), 0.08, 0.08, 0.0, "7a5636")]
	row += [cz(c, c, 2.35, 196, 206, "5a4028", W), cz(c, c, 1.95, 204, 330, "9a6a42", W), cz(c, c, 2.0, 220, 226, "4a4440"), cz(c, c, 2.0, 308, 314, "4a4440"), spike(c, c, 2.35, 328, 400, "7a6a5a", M), ball(c, c, 0.14, 394, 408, INK)] + dial(c, 1.95, 267, 0.95, Vector2(12, 0), "3a2a1c", "f0e2be", "4a2e1a")
	row += [rod(Vector3(3.6, 4.0, 200), Vector3(4.2, 4.6, 90), 0.12, 0.1, 0.0, "4a4440"), b(0.6, 0.6, 4.4, 4.4, 0, 8, "7a6248", W), cz(c, c, 0.22, 8, 200, "4a4440")]
	out["ht4"] = row
	# 5 돌 받침 위의 작은 누각
	row = [[0.1, 0.1, 4.9, 4.9, 0, 110, "aaa595", ST, 0.02, 0, 0.12, 0.0, 0.12], sq(c, 2.25, 106, 114, STONE, ST)] + lancet(c, 0.0, 2.24, 0.55, 6, 70, "8c877b", "241c18", O)
	for i in 3:
		for j in 3:
			if i != 1 or j != 1:
				row.append(cz(1.0 + i * 1.5, 1.0 + j * 1.5, 0.15, 112, 250, "8e3a2a", W))
	row += [sq(c, 1.35, 136, 250, "ece2ca", O)] + two(c, -1.6, 1.6, 1.5, 1.66, 232, 246, "2f7f6c") + dial(c, 1.4, 186, 0.92, Vector2(9, 9), "8e3a2a", "f6ecd0", "8e2a20") + tiled(c, c, 2.75, 2.75, 252, 130, 0.36)
	for e: Vector2 in [Vector2(-1, 1), Vector2(1, 1), Vector2(1, -1)]:
		row += [cz(c + e.x * 2.5, c + e.y * 2.5, 0.025, 232, 256, INK), ball(c + e.x * 2.5, c + e.y * 2.5, 0.23, 208, 234, "ff7a3a", X)]
	out["ht5"] = row
	# 6 바닷가의 줄무늬 등대
	row = [[0.1, 0.1, 4.9, 4.9, 0, 20, "8a8c88", BD, 0.2, 0], trunk(1.9, 1.35, 16, 210, c, c, "f0ece2", O)]
	for z: float in [60.0, 140.0]:
		row.append(trunk(lerpf(1.9, 1.35, (z - 16) / 194.0) + 0.03, lerpf(1.9, 1.35, (z + 24) / 194.0) + 0.03, z, z + 40, c, c, "c8402e", O))
	row += [[0.95, 0.95, 4.05, 4.05, 208, 300, "f0ece2", O, 0.2, 0], sq(c, 1.7, 298, 306, "c8402e", O)] + dial(c, 1.58, 254, 0.88, Vector2(3, 55), "2f5a78") + rail(c, c, 1.75, 318, 14, "f0ece2") + [cz(c, c, 0.9, 304, 350, "a8ccd4", G), cz(c, c, 0.45, 308, 346, "fff2b8", X), cz(c, c, 1.1, 348, 354, "c8402e", O), ball(c, c, 1.0, 332, 376, "c8402e"), cz(c, c, 0.04, 370, 410, INK), b(2.0, 4.1, 3.0, 4.5, 18, 72, "2f5a78", W)]
	out["ht6"] = row
	# 7 구리 관과 톱니가 드러난 탑
	row = [sq(c, 2.3, 0, 26, "8a5a44"), sq(c, 1.6, 26, 280, "a0522e", M)] + corners(c, 1.6, func(u: float, v: float) -> Array: return [b(u - 0.16, v - 0.16, u + 0.16, v + 0.16, 26, 290, "3e3230")])
	for z: float in [90, 160, 276]:
		row.append(sq(c, 1.72, z, z + 8, "3e3230", M))
	for i in 6:
		row += two(c, -1.4 + i * 0.52, -1.3 + i * 0.52, 1.6, 1.66, 40, 46, "d8b080", M) + two(c, -1.4 + i * 0.52, -1.3 + i * 0.52, 1.6, 1.66, 78, 84, "d8b080", M)
	row += [cv(1.8, 4.05, 4.25, 125, 0.62, "b8843a"), cv(1.8, 4.1, 4.3, 125, 0.4, "3e3230"), cv(3.0, 4.05, 4.22, 122, 0.45, "8e979c"), cu(4.05, 4.25, 2.0, 125, 0.6, "b8843a"), cu(4.1, 4.3, 2.0, 125, 0.4, "3e3230")] + dial(c, 1.66, 220, 0.98, Vector2(10, 30), "c89a4a", "f0dcae", "3a2418", "7a1a12")
	row += [hip(0.6, 0.6, 4.4, 4.4, 284, 350, "4f8a78", M, 0.8), cz(1.0, 1.3, 0.28, 280, 400, "3e3230"), cz(1.0, 1.3, 0.36, 394, 402, "a0522e"), rod(Vector3(4.4, 3.8, 10), Vector3(4.4, 3.8, 250), 0.13, 0.13, 0.0, "4f8a78"), rod(Vector3(4.4, 3.8, 250), Vector3(3.9, 3.6, 262), 0.13, 0.13, 0.0, "4f8a78"), ball(c, c, 0.2, 340, 360, "e8b040")]
	out["ht7"] = row
	# 8 벽돌과 흰 돌띠, 계단 박공
	row = [sq(c, 2.2, 0, 14, STONE2), sq(c, 1.75, 14, 270, BRICK)]
	for i in 5:
		row.append(sq(c, 1.78, 40 + i * 54, 46 + i * 54, "ece0c4", O))
	row += lancet(c, 0.0, 1.75, 0.5, 16, 88, "ece0c4", "2f4a3a", W) + lancet(c, 0.0, 1.75, 0.3, 112, 156, "ece0c4") + dial(c, 1.76, 220, 0.96, Vector2(1, 12), "ece0c4") + [roof(0.9, 0.9, 4.1, 4.1, 266, 372, "7c3c30", 1, RF, 0.96)]
	for i in 5:
		row.append(b(3.9, 0.7 + i * 0.36, 4.3, 4.3 - i * 0.36, 266 + i * 24, 292 + i * 24, "a85c48", WALLS))
	row += [b(3.86, 2.1, 4.34, 2.9, 384, 392, "ece0c4", O), cz(4.1, c, 0.03, 390, 430, GOLD), ball(4.1, c, 0.12, 424, 436, GOLD)]
	out["ht8"] = row
	# 9 덩굴장미가 오른 정원의 쇠 시계탑
	row = [cz(c, c, 2.4, 0, 14, STONE, ST), cz(c, c, 2.1, 12, 18, BARK_, BD)]
	for e: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		row.append(rod(Vector3(c + e.x * 1.5, c + e.y * 1.5, 14), Vector3(c + e.x * 0.85, c + e.y * 0.85, 220), 0.1, 0.09, 0.0, "3a5a48"))
	for i in 5:
		var h := lerpf(1.5, 0.85, i / 5.0)
		row += [b(c - h, c + h - 0.05, c + h, c + h + 0.05, 34 + i * 40, 39 + i * 40, "3a5a48"), b(c + h - 0.05, c - h, c + h + 0.05, c + h, 34 + i * 40, 39 + i * 40, "3a5a48")]
	row += [sq(c, 1.15, 216, 302, "3a5a48", M, 0.1), sq(c, 1.3, 300, 308, "e0b8c0", O)] + dial(c, 1.16, 258, 0.92, Vector2(4, 0), "e0b8c0") + [ball(c, c, 1.25, 270, 350, "3a5a48"), spike(c, c, 0.4, 340, 390, "3a5a48", M), ball(c, c, 0.14, 382, 396, GOLD)]
	for i in 40:
		var h := float(i * 37 % 100) / 100.0
		var r := lerpf(1.7, 0.95, h) + 0.1
		var a := -0.35 + float(i * 61 % 100) / 100.0 * 2.3
		row.append(ball(c + cos(a) * r, c + sin(a) * r, 0.3 if i % 3 else 0.17, 16 + h * 186, (40 if i % 3 else 30) + h * 186, ["d8506a", "4a7a38", "5c8a44"][i % 3], L))
	out["ht9"] = row
	return out


const BARK_ := "4a3a28"


# ---------------------------------------------------------------- 광장의 한가운데

## 물 위의 연잎과 연꽃
func lilies(u0: float, v0: float, u1: float, v1: float, z: float, n: int, salt: int) -> Array:
	var row: Array = []
	for i in n:
		var u := lerpf(u0 + 0.4, u1 - 0.4, fposmod(i * 0.7549 + salt * 0.31, 1.0))
		var v := lerpf(v0 + 0.4, v1 - 0.4, fposmod(i * 0.5698 + salt * 0.17, 1.0))
		var r := 0.3 + 0.16 * fposmod(i * 0.77, 1.0)
		row.append(cz(u, v, r, z - 1, z + 1.6 + i % 3, ["4f8a4a", "5f9a52", "3f7a48"][i % 3], O))
		if i % 3 == 0:
			for j in 6:
				var a := TAU * j / 6.0
				row.append(rod(Vector3(u, v, z + 5), Vector3(u + cos(a) * 0.24, v + sin(a) * 0.24, z + 15), 0.09, 0.03, 0.0, "f4a8c0" if i % 2 else "fbe4ec"))
			row.append(ball(u, v, 0.1, z + 6, z + 13, "f0c848"))
	return row


func plaza_things() -> Dictionary:
	var out := {}
	# 큰 돌분수 (14×14): 세 단의 물, 물을 뿜는 해마, 꼭대기의 닻을 든 사람
	var row: Array = [cz(7, 7, 6.9, 0, 8, STONE2, ST), cz(7, 7, 6.4, 8, 30, "cfc6b2", ST), cz(7, 7, 6.0, 26, 31.5, "4a8aa4", G), cz(7, 7, 6.55, 27, 30, "e4dcc8", O), cz(7, 7, 6.05, 24, 31, "4a8aa4", G), cz(7, 7, 1.5, 20, 80, "cfc6b2", ST), trunk(1.2, 3.2, 70, 100, 7, 7, "d8d0bc", O), cz(7, 7, 3.2, 98, 104, "e4dcc8", O), cz(7, 7, 2.95, 100, 105.5, "5a9ab4", G), cz(7, 7, 0.8, 100, 156, "cfc6b2", ST), trunk(0.6, 1.8, 146, 166, 7, 7, "d8d0bc", O), cz(7, 7, 1.62, 164, 168, "5a9ab4", G), cz(7, 7, 0.55, 164, 196, "cfc6b2", ST)]
	row += [rod(Vector3(7, 7, 196), Vector3(7, 7, 236), 0.34, 0.3, 0.1, "6f9a86"), ball(7, 7, 0.24, 238, 260, "6f9a86"), rod(Vector3(7, 7, 232), Vector3(7.6, 6.4, 262), 0.13, 0.09, 0.05, "6f9a86"), rod(Vector3(7.6, 6.4, 210), Vector3(7.6, 6.4, 300), 0.06, 0.06, 0.0, GOLD)]
	for i in 8:
		var a := TAU * i / 8.0 + 0.2
		var d := Vector2.from_angle(a)
		row += [rod(Vector3(7 + d.x * 4.6, 7 + d.y * 4.6, 30), Vector3(7 + d.x * 4.3, 7 + d.y * 4.3, 62), 0.34, 0.2, 0.1, "6f9a86"), rod(Vector3(7 + d.x * 4.3, 7 + d.y * 4.3, 62), Vector3(7 + d.x * 4.8, 7 + d.y * 4.8, 66), 0.2, 0.12, 0.1, "6f9a86")]
		for j in 5:                      # 포물선을 그리는 물줄기
			var t0 := j / 5.0
			var t1 := (j + 1) / 5.0
			row.append(rod(Vector3(7 + d.x * lerpf(2.9, 4.6, t0), 7 + d.y * lerpf(2.9, 4.6, t0), 104 + sin(t0 * PI) * 10 - t0 * t0 * 72), Vector3(7 + d.x * lerpf(2.9, 4.6, t1), 7 + d.y * lerpf(2.9, 4.6, t1), 104 + sin(t1 * PI) * 10 - t1 * t1 * 72), 0.06, 0.08, 0.0, "d8ecf2"))
	for i in 10:
		var d := Vector2.from_angle(TAU * i / 10.0)
		row.append(rod(Vector3(7 + d.x * 1.6, 7 + d.y * 1.6, 166), Vector3(7 + d.x * 2.3, 7 + d.y * 2.3, 106), 0.05, 0.07, 0.0, "d8ecf2"))
	out["pzgrand"] = row
	# 무쇠 분수 (10×10): 장미 넝쿨 난간
	row = [cz(5, 5, 4.9, 0, 10, "a86a58", ST), cz(5, 5, 4.4, 10, 28, "cfc0a4", ST), cz(5, 5, 4.05, 22, 29.5, "4a86a0", G), cz(5, 5, 0.9, 20, 60, "2c4a40"), trunk(0.5, 2.5, 60, 88, 5, 5, "2c4a40", M), cz(5, 5, 2.35, 86, 90, "5a9ab4", G), cz(5, 5, 0.35, 86, 150, "2c4a40"), trunk(0.3, 1.5, 140, 158, 5, 5, "2c4a40", M), cz(5, 5, 1.35, 156, 160, "5a9ab4", G), cz(5, 5, 0.2, 156, 196, "2c4a40"), ball(5, 5, 0.42, 184, 216, GOLD)]
	for i in 16:
		var d := Vector2.from_angle(TAU * i / 16.0)
		row += [rod(Vector3(5 + d.x * 2.45, 5 + d.y * 2.45, 86), Vector3(5 + d.x * 2.8, 5 + d.y * 2.8, 30), 0.045, 0.06, 0.0, "d8ecf2"), ball(5 + d.x * 4.65, 5 + d.y * 4.65, 0.36, 8, 34, "3f6a38", L), ball(5 + d.x * 4.7, 5 + d.y * 4.7, 0.2, 24, 40, ["d8506a", "f0d0d8", "c83a52"][i % 3], L)]
	out["pziron"] = row
	# 긴 물길 (16×5): 낮은 돌테와 나란한 물줄기, 가운데의 돌다리
	row = [b(0, 0, 16, 5, 0, 12, "cfc6b2", ST, 0.04), b(0.45, 0.45, 15.55, 4.55, 8, 13.4, "3f7f98", G), b(6.9, -0.05, 9.1, 5.05, 10, 26, "a85a3e", ST, 0.04), b(6.8, -0.05, 7.05, 5.05, 24, 48, "f0ece0", ST, 0.03), b(8.95, -0.05, 9.2, 5.05, 24, 48, "f0ece0", ST, 0.03)]
	for i in 10:
		var u := 0.95 + i * 0.62 if i < 9 else 6.4
		for x: float in [u, 16.0 - u]:
			row += [rod(Vector3(x, 1.2, 12), Vector3(x, 2.0, 44), 0.05, 0.05, 0.0, "e4f4f8"), rod(Vector3(x, 2.0, 44), Vector3(x, 3.0, 44), 0.05, 0.05, 0.0, "e4f4f8"), rod(Vector3(x, 3.0, 44), Vector3(x, 3.8, 12), 0.05, 0.07, 0.0, "e4f4f8")]
	out["pzpool"] = row
	# 쓰러질 듯 맞물린 커다란 톱니바퀴 (8×6)
	row = [b(0, 0, 8, 6, 0, 22, "7a6a5c", ST, 0.03), b(0.4, 0.4, 7.6, 5.6, 20, 28, "3e3230", M)]
	for e: Array in [[2.9, 3.2, 132.0, 2.55, "a0522e", 16], [5.9, 3.5, 96.0, 1.75, "c8963a", 12]]:
		row += [cv(e[0], e[1] - 0.4, e[1] + 0.4, e[2], e[3], e[4]), cv(e[0], e[1] - 0.45, e[1] + 0.45, e[2], e[3] * 0.76, "2e2826"), cv(e[0], e[1] - 0.5, e[1] + 0.5, e[2], e[3] * 0.26, e[4])]
		for i in e[5]:
			var a: float = TAU * i / e[5]
			row.append(rod(Vector3(e[0] + cos(a) * e[3] * 0.94, e[1], e[2] + sin(a) * e[3] * 0.94 * Z), Vector3(e[0] + cos(a) * e[3] * 1.12, e[1], e[2] + sin(a) * e[3] * 1.12 * Z), 0.32, 0.24, 0.0, e[4]))
		for i in 6:
			var a := TAU * i / 6.0
			row.append(rod(Vector3(e[0], e[1] + 0.4, e[2]), Vector3(e[0] + cos(a) * e[3] * 0.86, e[1] + 0.4, e[2] + sin(a) * e[3] * 0.86 * Z), 0.16, 0.16, 0.0, e[4]))
	out["pzgear"] = row
	# 바위와 폭포 (10×8)
	row = [cz(5, 4.6, 0.1, 0, 2, STONE)]
	row += crag(4.4, 3.0, 2.8, 0, 150, 0.55, "7f8272", 3) + crag(7.2, 3.0, 1.9, 0, 96, 0.5, "8a8c7a", 5, 5) + crag(2.0, 4.4, 1.5, 0, 58, 0.5, "76796a", 8, 5) + [[2.4, 4.9, 8.4, 7.9, 0, 10, "8c877b", BD, 0.5, 0], [2.8, 5.2, 8.0, 7.6, 6, 11.5, "4a8a98", G, 0.5, 0], b(3.6, 4.6, 6.6, 5.5, 30, 62, "76796a", BD, 0.3), b(4.0, 4.9, 6.2, 6.2, 4, 36, "7f8272", BD, 0.3)]
	for i in 7:
		var u := 4.15 + i * 0.32
		row += [rod(Vector3(u, 4.45, 96 - i % 3 * 5), Vector3(u, 5.35, 62), 0.13, 0.11, 0.0, "e4f2f6"), rod(Vector3(u, 5.35, 62), Vector3(u, 5.6, 36), 0.12, 0.12, 0.0, "cfe6ee"), rod(Vector3(u, 6.05, 36), Vector3(u, 6.4, 9), 0.13, 0.16, 0.0, "e4f2f6"), rod(Vector3(u, 5.5, 36.5), Vector3(u, 6.1, 36.5), 0.12, 0.12, 0.0, "cfe6ee")]
	row += tree(2.4, 1.6, 40, 1.5, 180, "3f6438") + tree(8.2, 1.5, 30, 1.3, 150, "4a6e3c")
	for i in 12:
		row.append(ball(1.0 + (i * 7 % 12) * 0.72, 6.6 + (i % 3) * 0.4 if i % 4 else 4.6, 0.4, 0, 26 + i % 4 * 6, "557f3e" if i % 2 else "6c8f48", L))
	out["pzrock"] = row
	# 네온 고리 분수 (12×12)
	row = [cz(6, 6, 5.9, 0, 12, "22202a", O), cz(6, 6, 5.92, 9, 13, GOLD), cz(6, 6, 5.3, 10, 14, "2a1a4a", G), cz(6, 6, 0.6, 12, 40, "22202a", O)]
	for e: Array in [[4.7, 16.0, "ff3a78", 28], [3.3, 16.0, "3ad8f0", 22], [1.9, 16.0, "ffc850", 14]]:
		for i in e[3]:
			var a: float = TAU * i / e[3]
			var a2: float = TAU * (i + 1) / e[3]
			row.append(rod(Vector3(6 + cos(a) * e[0], 6 + sin(a) * e[0], e[1]), Vector3(6 + cos(a2) * e[0], 6 + sin(a2) * e[0], e[1]), 0.09, 0.09, 0.0, e[2], ))
	row = row.map(func(e: Array) -> Array:
		if e[0] is Vector3:
			e[5] = X
		return e)
	for i in 18:
		var a := TAU * i / 18.0
		row.append(rod(Vector3(6 + cos(a) * 4.0, 6 + sin(a) * 4.0, 14), Vector3(6 + cos(a) * 3.7, 6 + sin(a) * 3.7, 74 + (i % 2) * 26), 0.07, 0.04, 0.0, "e8f4fa"))
	for i in 7:
		var a := TAU * i / 7.0
		row.append(rod(Vector3(6 + cos(a) * 0.4, 6 + sin(a) * 0.4, 30), Vector3(6 + cos(a) * 0.7, 6 + sin(a) * 0.7, 168), 0.1, 0.05, 0.0, "f0f8fc"))
	out["pzneon"] = row
	# 층층의 돌 위에 얹은 청동 지구의 (10×10)
	row = [cz(5, 5, 4.9, 0, 8, "b8a488", ST), cz(5, 5, 4.2, 8, 18, "cdb296", ST), cz(5, 5, 3.5, 18, 28, "d8c2a4", ST), cz(5, 5, 1.2, 28, 60, "cdb296", ST), ball(5, 5, 2.4, 60, 248, "3f6a60")]
	for i in 7:
		var a := TAU * i / 14.0
		for j in 12:
			var q0 := TAU * j / 12.0
			var q1 := TAU * (j + 1) / 12.0
			row.append(rod(Vector3(5 + cos(a) * cos(q0) * 2.44, 5 + sin(a) * cos(q0) * 2.44, 154 + sin(q0) * 95), Vector3(5 + cos(a) * cos(q1) * 2.44, 5 + sin(a) * cos(q1) * 2.44, 154 + sin(q1) * 95), 0.04, 0.04, 0.0, "8fb6a2"))
	for i in 13:                         # 바다 위의 뭍
		var a := float(i * 47 % 100) / 100.0 * 2.6 - 0.5
		var q := float(i * 29 % 100) / 100.0 * 1.8 - 0.8
		row.append(ball(5 + cos(a) * cos(q) * 2.2, 5 + sin(a) * cos(q) * 2.2, 0.62, 154 + sin(q) * 88 - 22, 154 + sin(q) * 88 + 24, "b88a44"))
	for i in 24:
		var a := TAU * i / 24.0
		row.append(rod(Vector3(5 + cos(a) * 2.95, 5 + sin(a) * 2.95, 154 + cos(a - PI * 0.25) * 36), Vector3(5 + cos(a + TAU / 24.0) * 2.95, 5 + sin(a + TAU / 24.0) * 2.95, 154 + cos(a + TAU / 24.0 - PI * 0.25) * 36), 0.13, 0.13, 0.0, GOLD))
	out["pzorb"] = row
	# 배의 돛대와 활짝 편 돛 셋 (10×8)
	row = [[0.6, 2.6, 9.4, 5.4, 0, 16, "c89a6a", W, 0.4, 0], [0.9, 2.9, 9.1, 5.1, 14, 19, "a87a4a", W, 0.4, 0]]
	for i in 3:
		var u := 1.9 + i * 3.1
		var tall: float = [190.0, 236.0, 170.0][i]
		row += [rod(Vector3(u, 4, 16), Vector3(u, 4, tall), 0.13, 0.07, 0.0, "e8e0d0"), ball(u, 4, 0.14, tall - 2, tall + 8, GOLD), rod(Vector3(u, 3.4, 34), Vector3(u, 6.4, 34), 0.07, 0.07, 0.0, "a87a4a")]
		for j in 14:                     # 돛: 위로 갈수록 좁아지고 가운데가 부풀어요
			var t := j / 14.0
			var bulge := sin(t * PI * 0.9 + 0.2) * 0.5
			row.append([u + bulge - 0.05, 4.05, u + bulge + 0.06, 4.05 + 2.5 * (1.0 - t) + 0.1, 38 + t * (tall - 50), 38 + (t + 0.078) * (tall - 50), "2f5a78" if j in [3, 4] else "faf8f0", C, 0.0, 0])
	for i in 8:
		row.append(b(1.2 + i * 1.0, 3.0, 1.9 + i * 1.0, 3.5, 19, 21, "8a5e38", W))
	row += [cz(8.9, 6.6, 0.6, 0, 10, "c8a870", C), cz(8.9, 6.6, 0.46, 10, 18, "b89860", C), cz(0.9, 6.6, 0.55, 0, 34, "c8322a", M, 0.3), cz(0.9, 6.6, 0.4, 30, 44, "f0ece0", O)]
	out["pzsail"] = row
	# 연꽃이 뜬 돌 연못과 돌다리 (12×8)
	row = [[0.1, 0.1, 11.9, 7.9, 0, 13, "9a968a", BD, 0.9, 0], [0.8, 0.8, 11.2, 7.2, 8, 14.5, "2f6a70", G, 0.8, 0]]
	row += lilies(0.9, 0.9, 11.1, 7.1, 14.5, 34, 5)
	for i in 9:                          # 무지개 모양의 돌다리
		var t0 := i / 9.0
		var z := sin((t0 + 0.055) * PI) * 34.0
		row += [b(4.7, t0 * 8.0, 7.3, t0 * 8.0 + 0.92, 4 + z, 16 + z, "b8b3a5", ST, 0.02), b(4.7, t0 * 8.0, 4.95, t0 * 8.0 + 0.92, 16 + z, 32 + z, "a6a192", ST, 0.02), b(7.05, t0 * 8.0, 7.3, t0 * 8.0 + 0.92, 16 + z, 32 + z, "a6a192", ST, 0.02)]
	row += [cu(4.7, 7.3, 4, 4, 0.9, "1c2c2c", O)] + tree(10.6, 1.2, 10, 1.1, 130, "3f6438")
	out["pzlotus"] = row
	# 꽃밭 (5×3): 낮은 돌테 안에 빽빽한 꽃. 색이 셋
	for n in 3:
		row = [b(0, 0, 5, 3, 0, 11, "cfc6b2", ST, 0.06), b(0.25, 0.25, 4.75, 2.75, 9, 14, "3a2c1e", BD)]
		for i in 66:
			var u := 0.45 + (i % 11) * 0.41 + (i / 11 % 2) * 0.16
			var v := 0.45 + (i / 11) * 0.42
			var edge := i / 11 in [0, 5] or i % 11 in [0, 10]
			row.append(ball(u, v, 0.27, 10, (22 if edge else 27) + (i * 5 % 4), ("4f7a38" if edge else [["e84a5a", "f6c0c8", "fff0f0"], ["f0b830", "f07a2a", "f8e070"], ["8a6ad0", "f0f0f8", "5a8ad8"]][n][(i / 11 + i % 11) % 3]), L))
		out["pzbed%d" % n] = row
	# 광장의 등 (2×2): 둥근 등 다섯
	row = [cz(1, 1, 0.8, 0, 8, STONE, ST), cz(1, 1, 0.42, 8, 26, "2c3a36"), cz(1, 1, 0.13, 24, 176, "2c3a36"), cz(1, 1, 0.24, 92, 100, GOLD), ball(1, 1, 0.34, 172, 200, GLOW, X), spike(1, 1, 0.16, 198, 212, "2c3a36", M)]
	for e: Vector2 in [Vector2(0.72, 0), Vector2(-0.72, 0), Vector2(0, 0.72), Vector2(0, -0.72)]:
		row += [rod(Vector3(1, 1, 142), Vector3(1 + e.x, 1 + e.y, 132), 0.05, 0.05, 0.0, "2c3a36"), rod(Vector3(1 + e.x, 1 + e.y, 132), Vector3(1 + e.x, 1 + e.y, 146), 0.05, 0.05, 0.0, "2c3a36"), ball(1 + e.x, 1 + e.y, 0.27, 144, 166, GLOW, X)]
	out["pzlamp"] = row
	# 등받이 없는 긴 돌의자 (6×1)
	row = [b(0, 0.12, 6, 0.9, 16, 22, "a87a4a", W, 0.04)]
	for u: float in [0.4, 2.8, 5.2]:
		row.append(b(u, 0.2, u + 0.4, 0.82, 0, 16, "cfc6b2", ST, 0.03))
	for i in 5:
		row.append(b(0, 0.25 + i * 0.13, 6, 0.265 + i * 0.13, 21.5, 22.4, "6a4a2c", O))
	out["pzbench"] = row
	return out


func sight() -> Dictionary:
	var out := {"clk0": tower_grey(), "clk1": tower_ash(), "clk2": tower_mill(), "clk3": tower_iron(), "clk4": tower_pine(), "clk5": tower_red(), "clk6": tower_north(), "clk7": tower_stone(), "clk8": tower_maple(), "clk9": tower_fog()}
	return out.merged(halt_towers()).merged(plaza_things()).merged(temple_things()).merged(guard_things()).merged(school_things()).merged(campus_things()).merged(shell_things())


# ---------------------------------------------------------------- 절

const GRAN := "b9b4a6"                 # 화강암
const GRAN2 := "a39e90"
const LAMPS := ["f05a7a", "f0b030", "5ab05a", "4a8ad0", "f07a30", "b060c0", "f8f0e0"]


## 돌탑의 지붕돌: 밑면은 층층이 들여 깎고, 네 귀가 살짝 들려요
func slabroof(c: float, h: float, z: float, tall: float, steps := 4, col := GRAN) -> Array:
	var row: Array = []
	for i in steps:
		row.append(sq(c, h * (0.62 + 0.34 * i / steps), z - (steps - i) * 5.0, z - (steps - i - 1) * 5.0 + 0.5, GRAN2, ST))
	row += [sq(c, h, z, z + 8, col, ST), [c - h, c - h, c + h, c + h, z + 7, z + tall, col, ST, 0.0, 0, 0.52, 0.0, 0.52]]
	for e: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		row += [rod(Vector3(c + e.x * h * 1.02, c + e.y * h * 1.02, z + 11), Vector3(c + e.x * h * 0.78, c + e.y * h * 0.78, z + tall * 0.4), 0.09, 0.07, 0.0, col)]
	return row


## 꼭대기 장식: 이슬받이, 엎은 그릇, 바퀴들, 구슬
func finial(c: float, z: float, r: float, col := GRAN2) -> Array:
	var row: Array = [sq(c, r * 1.1, z, z + r * 20, col, ST), ball(c, c, r, z + r * 14, z + r * 56, col, ST), cz(c, c, r * 0.16, z + r * 40, z + r * 190, "5a5a54")]
	for i in 4:
		row.append(cz(c, c, r * (0.86 - i * 0.12), z + r * (64 + i * 22), z + r * (72 + i * 22), col, ST))
	return row + [ball(c, c, r * 0.4, z + r * 158, z + r * 190, GOLD)]


## 돌짐승: 앉아서 고개를 든 해태. 보는 쪽은 화면의 앞(+u +v)
func haetae() -> Array:
	var s := "b4b0a4"
	var hi := "cac5b7"
	var row: Array = [sq(2, 1.95, 0, 14, GRAN2), sq(2, 1.75, 14, 58, GRAN), sq(2, 1.9, 54, 66, "c8c3b4", ST)]
	for a: float in [-1.0, 0.0, 1.0]:
		row += two(2, a - 0.38, a + 0.38, 1.75, 1.8, 22, 48, GRAN2, ST)
	var f := Vector2(0.7071, 0.7071)      # 앞
	var g := Vector2(0.7071, -0.7071)     # 옆
	var at := func(fwd: float, side: float, z: float) -> Vector3: return Vector3(2 + f.x * fwd + g.x * side, 2 + f.y * fwd + g.y * side, z)
	row += [rod(at.call(-0.7, 0, 92), at.call(0.5, 0, 136), 0.74, 0.66, 0.3, s), rod(at.call(0.5, 0, 136), at.call(0.85, 0, 166), 0.62, 0.56, 0.3, s)]
	for e: float in [-1.0, 1.0]:
		row += [rod(at.call(-0.6, e * 0.62, 90), at.call(0.05, e * 0.86, 78), 0.44, 0.36, 0.3, s), rod(at.call(0.05, e * 0.86, 76), at.call(0.55, e * 0.86, 72), 0.24, 0.26, 0.2, s),      # 접은 뒷다리
			rod(at.call(0.72, e * 0.46, 132), at.call(1.02, e * 0.5, 74), 0.26, 0.22, 0.2, s), rod(at.call(1.0, e * 0.5, 73), at.call(1.3, e * 0.52, 72), 0.24, 0.24, 0.1, hi)]
	# 머리: 넓적한 코, 부리부리한 눈, 뿔 하나, 곱슬곱슬한 갈기
	row += [ball(at.call(1.0, 0, 0).x, at.call(1.0, 0, 0).y, 0.76, 150, 206, hi), rod(at.call(1.4, -0.26, 172), at.call(1.4, 0.26, 172), 0.36, 0.36, 0.2, hi), rod(at.call(1.62, -0.12, 184), at.call(1.62, 0.12, 184), 0.17, 0.17, 0.1, hi), rod(at.call(1.5, -0.42, 163), at.call(1.5, 0.42, 163), 0.08, 0.08, 0.0, "4a453c"), rod(at.call(1.28, -0.3, 156), at.call(1.28, 0.3, 156), 0.24, 0.24, 0.1, s)]
	for e: float in [-1.0, 1.0]:
		var p: Vector3 = at.call(1.5, e * 0.34, 190)
		row += [ball(p.x, p.y, 0.19, 182, 198, "f0ece0"), ball(at.call(1.62, e * 0.36, 0).x, at.call(1.62, e * 0.36, 0).y, 0.1, 186, 194, "2a2620"), rod(at.call(1.34, e * 0.14, 201), at.call(1.3, e * 0.6, 206), 0.13, 0.1, 0.1, s), rod(at.call(0.7, e * 0.68, 192), at.call(0.5, e * 0.92, 212), 0.17, 0.08, 0.1, s), spike(at.call(1.5, e * 0.2, 0).x, at.call(1.5, e * 0.2, 0).y, 0.07, 152, 166, "f0ece0", ST)]
	row += [rod(at.call(1.0, 0, 204), at.call(0.62, 0, 236), 0.17, 0.07, 0.1, hi)]
	for i in 26:                         # 갈기의 소용돌이
		var a := TAU * (i % 9) / 9.0
		var ring_ := i / 9
		var c: Vector3 = at.call(0.42 - ring_ * 0.26 + cos(a) * 0.12, sin(a) * (0.74 + ring_ * 0.04), 172 + cos(a) * 26 - ring_ * 20)
		row.append(ball(c.x, c.y, 0.24, c.z - 9, c.z + 9, s if i % 2 else hi))
	for i in 24:                         # 등의 비늘
		var c: Vector3 = at.call(-0.95 + (i / 6) * 0.36, -0.55 + (i % 6) * 0.22 + (i / 6 % 2) * 0.11, 118 + (i / 6) * 13 - absf(i % 6 - 2.5) * 5)
		row.append(ball(c.x, c.y, 0.17, c.z - 7, c.z + 7, hi if i % 2 else s))
	for i in 5:                          # 말린 꼬리
		var c: Vector3 = at.call(-1.2 - sin(i * 0.8) * 0.18, (i - 2) * 0.24, 104 + sin(i * 0.9) * 26)
		row.append(ball(c.x, c.y, 0.27, c.z - 12, c.z + 14, hi))
	var bell: Vector3 = at.call(1.34, 0, 132)
	return row + [rod(at.call(0.9, -0.62, 146), at.call(1.3, 0, 138), 0.07, 0.07, 0.0, "a8402c"), rod(at.call(0.9, 0.62, 146), at.call(1.3, 0, 138), 0.07, 0.07, 0.0, "a8402c"), ball(bell.x, bell.y, 0.21, 122, 140, GOLD)]


func temple_things() -> Dictionary:
	var out := {"haetae": haetae()}
	# 큰 돌탑 (10×10): 나무집을 돌로 옮긴 듯 여러 조각으로 짠 넓은 탑. 네 면에 문, 처마가 얇고 길어요
	var row: Array = [sq(5, 4.95, 0, 14, GRAN2), sq(5, 4.4, 12, 40, GRAN), sq(5, 4.6, 36, 46, "c8c3b4", ST)] + two(5, -0.9, 0.9, 4.4, 4.95, 14, 26, GRAN2, ST) + two(5, -0.9, 0.9, 4.4, 4.68, 24, 38, GRAN2, ST)
	var z := 46.0
	for i in 6:
		var h := 3.35 - i * 0.36
		var tall := 96.0 if i == 0 else 40.0 - i * 2.0
		row += [sq(5, h - 0.14, z, z + tall, "aaa597", ST)]
		for j in 4:                      # 층마다 네 기둥과 그 위의 가로돌
			row += two(5, -h + j * (h * 2.0 - 0.36) / 3.0, -h + 0.36 + j * (h * 2.0 - 0.36) / 3.0, h - 0.2, h + 0.02, z, z + tall, "c4bfb0", ST)
		row += two(5, -h, h, h - 0.2, h + 0.06, z + tall - 9, z + tall, "c4bfb0", ST)
		if i == 0:
			row += two(5, -0.62, 0.62, h - 0.1, h + 0.05, z, z + 74, "1e1c18", O) + two(5, -0.85, -0.62, h - 0.1, h + 0.1, z, z + 78, "c8c3b4", ST) + two(5, 0.62, 0.85, h - 0.1, h + 0.1, z, z + 78, "c8c3b4", ST)
		z += tall + 15.0
		row += slabroof(5, h + 1.05, z, 30.0, 3, "c0bbac")
		z += 27.0
	out["pgmir"] = row + finial(5, z, 0.62)
	# 삼층석탑 (6×6): 두 겹 받침, 날씬한 몸돌 셋, 밑면이 다섯 층인 지붕돌
	row = [sq(3, 2.95, 0, 12, GRAN2), sq(3, 2.45, 12, 46, GRAN), sq(3, 2.65, 44, 53, "c8c3b4", ST), sq(3, 1.95, 53, 104, GRAN), sq(3, 2.15, 102, 112, "c8c3b4", ST)]
	for e: Array in [[2.45, 12.0, 44.0], [1.95, 53.0, 102.0]]:
		for a: float in [-1.0, -0.34, 0.34, 1.0]:
			row += two(3, a * (e[0] - 0.17) - 0.15, a * (e[0] - 0.17) + 0.15, e[0] - 0.05, e[0] + 0.05, e[1], e[2], "c8c3b4", ST)
	z = 112.0
	for i in 3:
		var h := 1.45 - i * 0.2
		var tall: float = [76.0, 30.0, 26.0][i]
		row += [sq(3, h, z, z + tall, "bdb8a9", ST)]
		for a: float in [-1.0, 1.0]:
			row += two(3, a * (h - 0.14) - 0.14, a * (h - 0.14) + 0.14, h - 0.05, h + 0.05, z, z + tall, "cbc6b8", ST)
		z += tall + 25.0
		row += slabroof(3, 2.2 - i * 0.27, z, 32.0, 5, "c4bfb0")
		z += 27.0
	out["pgsk"] = row + finial(3, z, 0.5)
	# 층계 넷을 두른 화려한 돌탑 (7×7): 네모난 받침에 층계 넷, 기둥으로 띄운 네모 지붕, 팔각 난간, 꽃잎
	row = [sq(3.5, 2.6, 0, 50, GRAN), sq(3.5, 2.8, 46, 56, "c8c3b4", ST)] + two(3.5, -0.8, 0.8, 2.6, 3.45, 0, 14, GRAN2, ST) + two(3.5, -0.8, 0.8, 2.6, 3.15, 12, 30, GRAN2, ST) + two(3.5, -0.8, 0.8, 2.6, 2.9, 28, 46, GRAN2, ST) + two(3.5, -1.0, -0.8, 2.6, 3.5, 0, 34, "c8c3b4", ST) + two(3.5, 0.8, 1.0, 2.6, 3.5, 0, 34, "c8c3b4", ST)
	row += corners(3.5, 1.7, func(u: float, v: float) -> Array: return [b(u - 0.28, v - 0.28, u + 0.28, v + 0.28, 56, 128, GRAN, ST), b(u - 0.5, v - 0.5, u + 0.5, v + 0.5, 116, 128, GRAN2, ST)])
	row += [cz(3.5, 3.5, 0.6, 56, 128, GRAN2, ST), sq(3.5, 2.6, 128, 142, "c8c3b4", ST)] + rail(3.5, 3.5, 1.9, 160, 16, "c4bfb0")
	for i in 8:
		var d := Vector2.from_angle(TAU * i / 8.0 + 0.39)
		row += [cz(3.5 + d.x * 1.9, 3.5 + d.y * 1.9, 0.12, 142, 172, "c8c3b4", ST), cz(3.5 + d.x * 1.0, 3.5 + d.y * 1.0, 0.14, 142, 198, GRAN, ST), rod(Vector3(3.5 + d.x * 0.6, 3.5 + d.y * 0.6, 236), Vector3(3.5 + d.x * 1.35, 3.5 + d.y * 1.35, 252), 0.2, 0.26, 0.1, "c8c3b4")]
	row += [cz(3.5, 3.5, 1.75, 196, 206, "c8c3b4", ST), cz(3.5, 3.5, 0.75, 204, 236, GRAN, ST), cz(3.5, 3.5, 1.3, 250, 260, "c8c3b4", ST), cz(3.5, 3.5, 0.55, 258, 292, GRAN, ST), trunk(2.0, 0.9, 292, 322, 3.5, 3.5, "c4bfb0", ST)]
	out["pgda"] = row + finial(3.5, 318, 0.55)
	# 오층석탑 (5×5): 좁고 낮은 받침 위로 늘씬하게
	row = [sq(2.5, 2.45, 0, 10, GRAN2), sq(2.5, 1.75, 10, 40, GRAN), sq(2.5, 1.95, 38, 48, "c8c3b4", ST)]
	z = 48.0
	for i in 5:
		var h := 1.25 - i * 0.13
		var tall := 84.0 if i == 0 else 26.0
		row += [sq(2.5, h, z, z + tall, "b5b0a1", ST)]
		for a: float in [-1.0, 1.0]:
			row += two(2.5, a * (h - 0.13) - 0.13, a * (h - 0.13) + 0.13, h - 0.05, h + 0.05, z, z + tall, "c8c3b4", ST)
		z += tall + 12.0
		row += slabroof(2.5, 2.0 - i * 0.2, z, 22.0, 2, "c4bfb0")
		z += 19.0
	out["pgjn"] = row + finial(2.5, z, 0.42)
	# 누군가 하나씩 얹은 돌무더기
	row = []
	for i in 13:
		var a := i * 2.4
		var r := 0.74 * (1.0 - i / 14.0)
		row.append([1 - r + cos(a) * 0.1, 1 - r * 0.8 + sin(a) * 0.1, 1 + r + cos(a) * 0.1, 1 + r * 0.8 + sin(a) * 0.1, i * 8.0 - 3, i * 8.0 + 8.5, ["a39e90", "8f8a7c", "b9b4a6"][i % 3], RK, 0.2, 3])
	out["cairn"] = row
	# 거북이 등에 선 비석 (4×4)
	row = [sq(2, 1.95, 0, 10, GRAN2), [0.35, 0.5, 3.4, 3.5, 6, 66, "a8a394", ST, 0.0, 3], cz(2, 2, 1.5, 10, 24, "b9b4a6", ST), rod(Vector3(3.0, 2.6, 34), Vector3(3.6, 3.3, 62), 0.36, 0.34, 0.2, "b4b0a4"), ball(3.7, 3.4, 0.42, 50, 80, "c4bfb0"), ball(3.95, 3.35, 0.09, 66, 74, "2a2620"), ball(3.6, 3.75, 0.09, 66, 74, "2a2620"), b(1.0, 1.7, 2.9, 2.2, 56, 190, "8d897d", ST, 0.02)]
	for i in 18:
		row.append(b(1.25 + (i % 3) * 0.55, 2.2, 1.5 + (i % 3) * 0.55, 2.23, 78 + (i / 3) * 17, 88 + (i / 3) * 17, "55524a", O))
	for e: Vector2 in [Vector2(0.7, 3.4), Vector2(3.4, 0.8), Vector2(2.6, 3.6)]:
		row.append(ball(e.x, e.y, 0.36, 6, 24, "b4b0a4"))
	for i in 7:                          # 비석 머리의 용
		row.append(ball(1.0 + i * 0.32, 1.95, 0.34, 184 + sin(i * 1.1) * 8, 214 + sin(i * 1.1) * 8, "b9b4a6" if i % 2 else "a39e90"))
	out["turtlestele"] = row
	# 기와를 얹은 흙담 (8×1)
	row = [b(0, 0.18, 8, 0.82, 0, 18, GRAN2, BD, 0.02), b(0, 0.24, 8, 0.76, 16, 58, "d8bc94", BD), b(0, 0.22, 8, 0.78, 30, 33, "8f8a7c", ST), b(0, 0.22, 8, 0.78, 44, 47, "8f8a7c", ST), roof(0, -0.05, 8, 1.05, 57, 78, "4a5159", 1, RF, 0.7), cu(0, 8, 0.5, 76, 0.13, "5f666e")]
	for i in 32:                         # 수키와의 골과 막새
		var u := 0.125 + i * 0.25
		row += [rod(Vector3(u, 0.5, 76), Vector3(u, 1.06, 60), 0.055, 0.06, 0.0, "5a6169"), rod(Vector3(u, 0.5, 76), Vector3(u, -0.06, 60), 0.055, 0.06, 0.0, "5a6169"), ball(u, 1.07, 0.07, 57, 63, "8a9098")]
	out["giwawall"] = row
	# 무지개다리의 옆면과 난간 (16×2): 물가에 세워요
	for n in 2:                          # 0 앞쪽(아치가 보여요), 1 뒤쪽(난간만)
		row = []
		var arc := func(t: float) -> float: return sin(PI * t) * 46.0
		for i in 32:
			var t := (i + 0.5) / 32.0
			var u := i * 0.5
			var under: float = maxf(0.0, 1.0 - pow((t - 0.5) / 0.2, 2.0))
			var low := sqrt(under) * 40.0 if under > 0.0 else 0.0
			var side := maxf(0.0, 1.0 - pow((absf(t - 0.5) - 0.32) / 0.07, 2.0))
			low = maxf(low, sqrt(side) * 16.0)
			if n == 0:
				row += [b(u, 0.5, u + 0.5, 1.3, low, arc.call(t) + 6, "a9a496" if i % 2 else "b4afa1", ST)]
				if low > 0.0:
					row.append(b(u, 0.5, u + 0.5, 0.56, -2, low, "1a2426", O))
			row += [b(u, 0.7, u + 0.5, 1.5, arc.call(t) + 2, arc.call(t) + 9, "c8c3b4", ST), b(u, 0.9, u + 0.5, 1.2, arc.call(t) + 28, arc.call(t) + 35, "c8c3b4", ST, 0.02)]
			if i % 4 == 0 or i == 31:
				row += [b(u, 0.8, u + 0.36, 1.3, arc.call(t) + 6, arc.call(t) + 42, "bdb8a9", ST, 0.02), ball(u + 0.18, 1.05, 0.22, arc.call(t) + 40, arc.call(t) + 56, "d0cbbd")]
		if n == 0:
			row += [ball(8.0, 1.5, 0.34, 28, 48, "c8c3b4"), ball(8.0, 1.75, 0.2, 26, 38, "b4afa1")]      # 아치 꼭대기의 용머리
		out["bridgeside%d" % n] = row
	# 낮은 돌난간 (4×1)
	row = [b(0, 0.3, 4, 0.7, 0, 7, "b4afa1", ST), b(0, 0.38, 4, 0.62, 20, 27, "c8c3b4", ST, 0.03)]
	for i in 5:
		row += [b(minf(i * 1.0, 3.7), 0.32, minf(i * 1.0, 3.7) + 0.3, 0.68, 4, 34, "bdb8a9", ST, 0.02), ball(minf(i * 1.0, 3.7) + 0.15, 0.5, 0.17, 32, 43, "d0cbbd")]
	out["stonerail"] = row
	# 연꽃밭 셋 (6×5): 물 위에 떠요
	for n in 2:
		row = lilies(0.2, 0.2, 5.8, 4.8, 3.0, 30, 11 + n * 7)
		for i in 7:                      # 물 위로 솟은 잎과 봉오리
			var u := 0.8 + fposmod(i * 0.7549 + n * 0.4, 1.0) * 4.4
			var v := 0.7 + fposmod(i * 0.5698 + n * 0.3, 1.0) * 3.6
			row += [cz(u, v, 0.04, 0, 24 + i * 3 % 9, "5a8a4a"), trunk(0.12, 0.52, 22 + i * 3 % 9, 29 + i * 3 % 9, u, v, "5f9a52", O)]
			if i % 2:
				row += [cz(u + 0.4, v + 0.2, 0.03, 0, 36, "5a8a4a")]
				for j in 7:
					var a := TAU * j / 7.0
					row.append(rod(Vector3(u + 0.4, v + 0.2, 36), Vector3(u + 0.4 + cos(a) * 0.26, v + 0.2 + sin(a) * 0.26, 49), 0.12, 0.03, 0.0, "f08ab0" if (i + n) % 3 else "fff4f6"))
		out["lotusbed%d" % n] = row
	# 물에 띄운 연꽃 등 (2×2)
	row = [cz(1, 1, 0.75, 0, 3, "4f8a4a", O), cz(1, 1, 0.16, 6, 22, "ffe6a0", X)]
	for k in 2:
		for j in 9:
			var a := TAU * j / 9.0 + k * 0.35
			row.append(rod(Vector3(1 + cos(a) * 0.2, 1 + sin(a) * 0.2, 4), Vector3(1 + cos(a) * (0.72 - k * 0.24), 1 + sin(a) * (0.72 - k * 0.24), 17 + k * 8), 0.17, 0.05, 0.05, "f27aa6" if k == 0 else "ffc0d4"))
	row = row.map(func(e: Array) -> Array:
		if e[0] is Vector3:
			e[5] = X
		return e)
	out["lotusglow"] = row
	# 줄에 매단 연등 (12×1)
	row = [cz(0.2, 0.5, 0.09, 0, 132, "7a3a2a", W), cz(11.8, 0.5, 0.09, 0, 132, "7a3a2a", W), cz(0.2, 0.5, 0.24, 0, 8, GRAN, ST), cz(11.8, 0.5, 0.24, 0, 8, GRAN, ST), ball(0.2, 0.5, 0.15, 130, 142, GOLD), ball(11.8, 0.5, 0.15, 130, 142, GOLD)]
	for k in 2:
		var hang := func(t: float) -> float: return 130.0 - k * 34.0 - sin(PI * t) * 12.0
		for i in 12:
			var t := i / 12.0
			row.append(rod(Vector3(0.2 + t * 11.6, 0.5, hang.call(t)), Vector3(0.2 + (t + 1 / 12.0) * 11.6, 0.5, hang.call(t + 1 / 12.0)), 0.025, 0.025, 0.0, INK))
			if i < 12 - k:
				var u := 0.2 + (t + (0.5 + k * 0.5) / 12.0) * 11.6
				var zz: float = hang.call(t + 0.5 / 12.0)
				var col: String = LAMPS[(i * 3 + k * 2) % 7]
				row += [ball(u, 0.5, 0.36, zz - 26, zz - 3, col, X), cz(u, 0.5, 0.17, zz - 5, zz - 1, "3a2a20", W), cz(u, 0.5, 0.15, zz - 28, zz - 25, GOLD), cz(u, 0.5, 0.04, zz - 38, zz - 27, "d83a3a", C)]
	out["lampline"] = row
	# 연등으로 쌓은 탑 (4×4)
	row = [cz(2, 2, 1.8, 0, 12, GRAN, ST), cz(2, 2, 0.14, 10, 250, "7a3a2a", W)]
	for i in 7:
		var r := 1.7 - i * 0.22
		var zz := 34.0 + i * 31.0
		row.append(cz(2, 2, r, zz + 21, zz + 23, "7a3a2a", W))
		var many := maxi(4, 14 - i * 2)
		for j in many:
			var a := TAU * j / many + i * 0.3
			row.append(ball(2 + cos(a) * r, 2 + sin(a) * r, 0.36 - i * 0.015, zz - 3, zz + 20, LAMPS[(j + i * 2) % 7], X))
	for j in 9:
		var a := TAU * j / 9.0
		row.append(rod(Vector3(2, 2, 246), Vector3(2 + cos(a) * 0.62, 2 + sin(a) * 0.62, 276), 0.24, 0.06, 0.05, "f27aa6"))
	row = row.map(func(e: Array) -> Array:
		if e[0] is Vector3:
			e[5] = X
		return e)
	out["lamptower"] = row + [ball(2, 2, 0.24, 256, 280, "ffe6a0", X)]
	# 육각 비단등을 매단 등대 (2×2)
	row = [cz(1, 1, 0.6, 0, 12, GRAN, ST), cz(1, 1, 0.11, 10, 168, "8e3a2a", W), hip(0.2, 0.2, 1.8, 1.8, 164, 186, "454c54", RF), ball(1, 1, 0.14, 182, 196, GOLD)]
	for e: Vector2 in [Vector2(0.72, 0), Vector2(-0.72, 0), Vector2(0, 0.72), Vector2(0, -0.72)]:
		row += [rod(Vector3(1, 1, 152), Vector3(1 + e.x, 1 + e.y, 156), 0.05, 0.05, 0.0, "8e3a2a"), cz(1 + e.x, 1 + e.y, 0.32, 104, 140, "ff9a4a", X), cz(1 + e.x, 1 + e.y, 0.38, 138, 146, "8e3a2a", W, 0.3), cz(1 + e.x, 1 + e.y, 0.36, 99, 105, "8e3a2a", W), cz(1 + e.x, 1 + e.y, 0.06, 80, 100, "d83a3a", C), cz(1 + e.x, 1 + e.y, 0.34, 119, 124, "d83a3a", O)]
	out["silklamp"] = row
	return out


# ---------------------------------------------------------------- 경찰과 소방 본부 앞 (civic.gd)

func guard_things() -> Dictionary:
	var out := {}
	const RED := "cc2a1e"
	const RED2 := "a31f16"
	const BLUE := "24508e"
	# 돌받침 위의 큰 별 문장 (4×3)
	var row: Array = [b(0.1, 0.4, 3.9, 2.6, 0, 12, "a8a59c", ST), b(0.4, 0.7, 3.6, 2.3, 12, 46, BLUE, ST), b(0.3, 0.6, 3.7, 2.4, 44, 52, "e8ecf0", ST), cv(2, 1.25, 1.75, 104, 1.38, GOLD, M), cv(2, 1.2, 1.85, 104, 1.2, BLUE, O)]
	for i in 5:
		var a := TAU * i / 5.0 + PI * 0.5
		for k in 7:                      # 별의 다섯 팔: 끝으로 갈수록 가늘게
			var t := k / 7.0
			row.append(rod(Vector3(2 + cos(a) * t * 1.12, 1.88, 104 + sin(a) * t * 1.12 * Z), Vector3(2 + cos(a) * (t + 0.14) * 1.12, 1.88, 104 + sin(a) * (t + 0.14) * 1.12 * Z), 0.34 * (1.0 - t), 0.34 * (0.86 - t) + 0.02, 0.0, GOLD))
	row += [cv(2, 1.9, 2.24, 104, 0.32, "f4e2a0", M), rod(Vector3(0.7, 1.9, 56), Vector3(3.3, 1.9, 56), 0.16, 0.16, 0.0, "e8ecf0")]
	for i in 6:
		row.append(b(0.8 + i * 0.42, 2.3, 1.08 + i * 0.42, 2.34, 22, 36, "e8ecf0", O))
	out["copstar"] = row
	# 파란 등: 경찰서 문 앞에 켜는 옛 등
	row = [cz(1, 1, 0.5, 0, 10, "3a4048"), cz(1, 1, 0.28, 10, 30, "2c3138"), cz(1, 1, 0.12, 28, 104, "2c3138"), cz(1, 1, 0.34, 102, 110, "2c3138"), ball(1, 1, 0.5, 108, 147, "3a78f0", X), cz(1, 1, 0.24, 144, 150, "2c3138")]
	out["coplamp"] = row
	# 무전 안테나 탑 (4×4)
	row = [b(0.2, 0.2, 3.8, 3.8, 0, 8, "a8a59c", ST)]
	for i in 12:
		var z0 := 8.0 + i * 46.0
		var h0 := 1.5 - i * 0.115
		var h1 := h0 - 0.115
		var col := RED if i % 2 else "eef0f0"
		var pts := [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]
		for j in 4:
			var p: Vector2 = pts[j]
			var q: Vector2 = pts[(j + 1) % 4]
			row += [rod(Vector3(2 + p.x * h0, 2 + p.y * h0, z0), Vector3(2 + p.x * h1, 2 + p.y * h1, z0 + 46), 0.075, 0.075, 0.0, col), rod(Vector3(2 + p.x * h0, 2 + p.y * h0, z0), Vector3(2 + q.x * h1, 2 + q.y * h1, z0 + 46), 0.045, 0.045, 0.0, col), rod(Vector3(2 + p.x * h1, 2 + p.y * h1, z0 + 46), Vector3(2 + q.x * h1, 2 + q.y * h1, z0 + 46), 0.045, 0.045, 0.0, col)]
	for e: Array in [[1.0, 0.0, 380.0], [0.0, 1.0, 330.0], [0.7, 0.7, 440.0]]:
		row += [rod(Vector3(2, 2, e[2]), Vector3(2 + e[0] * 1.0, 2 + e[1] * 1.0, e[2]), 0.06, 0.06, 0.0, "8b9094"), ball(2 + e[0] * 1.1, 2 + e[1] * 1.1, 0.52, e[2] - 20, e[2] + 20, "eef0f0")]
	row += [cz(2, 2, 0.05, 560, 612, "8b9094"), ball(2, 2, 0.16, 606, 620, "ff4a3a", X)]
	out["radiomast"] = row
	# 사다리를 뽑아 올린 사다리차 (11×4). 앞은 -u, 사다리는 뒤에서 앞 위로
	row = [b(0.3, 0.75, 10.7, 3.25, 20, 34, "2a2c30"), b(0.25, 0.6, 3.0, 3.4, 26, 98, RED, C, 0.1), b(0.2, 0.75, 0.32, 3.25, 60, 92, "22303a", G), b(0.7, 3.38, 1.5, 3.44, 58, 90, "22303a", G), b(1.8, 3.38, 2.7, 3.44, 58, 90, "22303a", G), b(0.22, 0.6, 3.02, 3.42, 44, 50, "f4f0e6"), b(0.6, 1.0, 1.4, 3.0, 98, 108, "3a78f0", X), b(0.1, 0.5, 0.4, 3.5, 22, 36, "d8dcde"),
		b(3.2, 0.6, 10.6, 3.4, 32, 70, RED, C, 0.04), b(3.2, 0.6, 10.64, 3.44, 46, 51, "f4f0e6"), b(3.2, 0.7, 10.6, 3.3, 70, 75, "c4cacd")]
	for i in 6:
		row += [b(3.4 + i * 1.2, 3.4, 4.4 + i * 1.2, 3.45, 35, 45, "c4cacd"), b(3.4 + i * 1.2, 3.4, 4.4 + i * 1.2, 3.45, 53, 68, RED2)]
	for u: float in [1.6, 7.0, 8.7]:
		for v: float in [0.62, 3.1]:
			row += [cv(u, v, v + 0.32, 19, 0.5, "1a1b1d", C), cv(u, v + 0.05, v + 0.36, 19, 0.24, "c4cacd")]
	for u: float in [4.2, 10.0]:           # 땅을 짚은 버팀다리
		row += [b(u - 0.1, 0.05, u + 0.1, 3.95, 24, 30, "d8a02a"), cz(u, 3.8, 0.12, 0, 28, "c4cacd"), cz(u, 3.8, 0.28, 0, 4, "2a2c30"), cz(u, 0.2, 0.12, 0, 28, "c4cacd"), cz(u, 0.2, 0.28, 0, 4, "2a2c30")]
	row += [cz(8.4, 2, 0.95, 74, 92, "3a3f44"), b(7.8, 1.3, 9.0, 2.7, 90, 112, RED2)]
	var foot := Vector3(8.7, 2, 112)
	var tip := Vector3(1.6, 2, 300)
	for k in 3:                          # 세 마디: 위로 갈수록 좁아요
		var p := foot.lerp(tip, k * 0.31)
		var q := foot.lerp(tip, 0.38 + k * 0.31)
		var w := 0.62 - k * 0.13
		for e: float in [-1.0, 1.0]:
			row += [rod(p + Vector3(0, e * w, k * 6), q + Vector3(0, e * w, k * 6), 0.075, 0.075, 0.0, "e8ecee"), rod(p + Vector3(0, e * w, 20 + k * 6), q + Vector3(0, e * w, 20 + k * 6), 0.05, 0.05, 0.0, "e8ecee")]
			for j in 7:
				row.append(rod(p.lerp(q, j / 7.0) + Vector3(0, e * w, k * 6), p.lerp(q, (j + 0.5) / 7.0) + Vector3(0, e * w, 20 + k * 6), 0.03, 0.03, 0.0, "c4cacd"))
		for j in 12:
			var m := p.lerp(q, (j + 0.5) / 12.0) + Vector3(0, 0, k * 6)
			row.append(rod(m + Vector3(0, -w, 0), m + Vector3(0, w, 0), 0.035, 0.035, 0.0, "c4cacd"))
	row += [b(0.7, 1.2, 1.8, 2.8, 300, 306, "3a3f44"), b(0.7, 1.2, 0.78, 2.8, 304, 328, RED), b(0.7, 2.72, 1.8, 2.8, 304, 328, RED), b(0.7, 1.2, 1.8, 1.28, 304, 328, RED), rod(Vector3(8.4, 3.0, 84), Vector3(9.8, 3.0, 84), 0.14, 0.14, 0.0, "f0e2b0")]
	out["laddertruck"] = row
	# 받침 위의 커다란 빨간 소방모 (4×4)
	row = [sq(2, 1.9, 0, 12, "a8a59c"), sq(2, 1.6, 12, 54, "6e2a22"), sq(2, 1.75, 52, 62, "e8dcc4"), [0.2, 0.55, 3.6, 3.45, 66, 78, RED2, C, 0.0, 3], ball(1.95, 2, 1.3, 40, 142, RED, C)]
	for i in 8:                          # 모자의 골
		var a := TAU * i / 8.0
		for k in 5:
			var t0 := k / 5.0 * PI * 0.5
			var t1 := (k + 1) / 5.0 * PI * 0.5
			row.append(rod(Vector3(1.95 + cos(a) * cos(t0) * 1.3, 2 + sin(a) * cos(t0) * 1.3, 91 + sin(t0) * 51), Vector3(1.95 + cos(a) * cos(t1) * 1.3, 2 + sin(a) * cos(t1) * 1.3, 91 + sin(t1) * 51), 0.09, 0.09, 0.0, RED2))
	row += two(2, -0.42, 0.42, 1.2, 1.36, 84, 122, GOLD, M) + two(2, -0.3, 0.3, 1.3, 1.42, 90, 116, RED2, M) + two(2, -0.7, 0.7, 1.6, 1.64, 22, 44, GOLD, M)
	out["firehelmet"] = row
	# 사이렌 나팔을 단 기둥 (2×2)
	row = [cz(1, 1, 0.5, 0, 10, "a8a59c", ST), cz(1, 1, 0.13, 8, 300, "c4cacd"), cz(1, 1, 0.3, 252, 260, "3a3f44"), ball(1, 1, 0.24, 298, 324, "ff4a3a", X)]
	for e: Vector2 in [Vector2(1, 0), Vector2(0, 1), Vector2(-1, 0), Vector2(0, -1)]:
		for z: float in [266.0, 288.0]:
			row += [rod(Vector3(1 + e.x * 0.1, 1 + e.y * 0.1, z), Vector3(1 + e.x * 0.75, 1 + e.y * 0.75, z), 0.08, 0.27, 0.0, "e8b428"), rod(Vector3(1 + e.x * 0.76, 1 + e.y * 0.76, z), Vector3(1 + e.x * 0.8, 1 + e.y * 0.8, z), 0.2, 0.2, 0.0, "3a2a10")]
	out["sirenpole"] = row
	# 사람 키보다 큰 소화전 조형물 (3×3)
	row = [cz(1.5, 1.5, 1.4, 0, 8, "a8a59c", ST), cz(1.5, 1.5, 0.95, 8, 20, RED2), cz(1.5, 1.5, 0.72, 18, 104, RED), cz(1.5, 1.5, 0.9, 98, 108, RED2), ball(1.5, 1.5, 0.76, 82, 136, RED), cz(1.5, 1.5, 0.2, 130, 146, GOLD), cv(1.5, 2.0, 2.62, 72, 0.4, RED2), cv(1.5, 2.6, 2.74, 72, 0.32, GOLD), cu(2.0, 2.5, 1.5, 78, 0.3, RED2), cu(2.48, 2.6, 1.5, 78, 0.24, GOLD), cu(0.5, 1.0, 1.5, 78, 0.3, RED2), cz(1.5, 1.5, 0.75, 40, 46, "f4f0e6")]
	out["bighydrant"] = row
	return out


# ---------------------------------------------------------------- 학교 (schools.gd)

func school_things() -> Dictionary:
	var out := {}
	const TOP := "d8b078"
	const BLUE := "3a80c8"
	const REDD := "d8483a"
	const YELL := "f0b830"
	const GREEN := "4aa060"
	# 책상 여섯과 걸상 (4×3). 하나는 넘어져 있어요
	var row: Array = []
	for i in 3:
		for j in 2:
			var u := 0.15 + i * 1.3
			var v := 0.15 + j * 1.45
			row += [b(u, v, u + 0.95, v + 0.62, 33, 37, TOP, W, 0.02), b(u + 0.06, v + 0.05, u + 0.89, v + 0.57, 26, 32, "8a9298")]
			for e: Vector2 in [Vector2(0.06, 0.06), Vector2(0.86, 0.06), Vector2(0.06, 0.54), Vector2(0.86, 0.54)]:
				row.append(cz(u + e.x + 0.02, v + e.y, 0.035, 0, 33, "6a7278"))
			if i == 2 and j == 1:
				row += [b(u + 0.1, v + 0.8, u + 0.7, v + 1.24, 2, 6, TOP, W), b(u + 0.7, v + 0.8, u + 0.76, v + 1.24, 2, 22, TOP, W)]
			else:
				row += [b(u + 0.16, v + 0.72, u + 0.78, v + 1.18, 18, 21, TOP, W), b(u + 0.16, v + 1.14, u + 0.78, v + 1.2, 28, 42, TOP, W)]
				for e: float in [0.2, 0.74]:
					row += [cz(u + e, v + 0.76, 0.03, 0, 18, "6a7278"), cz(u + e, v + 1.17, 0.03, 0, 40, "6a7278")]
	row += [b(0.4, 0.3, 0.75, 0.55, 37, 40, BLUE, C), b(1.8, 1.8, 2.1, 2.0, 37, 39, "f0ece0", C)]
	out["classdesks"] = row
	# 칠판 (5×1)
	row = [b(0.1, 0.3, 4.9, 0.55, 34, 100, "a87a4a", W), b(0.22, 0.5, 4.78, 0.6, 39, 95, "2c5a44", O), b(0.3, 0.55, 4.7, 0.78, 33, 37, "a87a4a", W)]
	for i in 9:
		row.append(b(0.5 + (i % 3) * 0.5, 0.6, 0.86 + (i * 7 % 4) * 0.12 + (i % 3) * 0.5, 0.61, 80 - (i / 3) * 12, 82.5 - (i / 3) * 12, "e8f0ea", O))
	row += [cv(3.9, 0.6, 0.62, 72, 0.32, "e8f0ea", O), cv(3.9, 0.61, 0.63, 72, 0.27, "2c5a44", O)]
	for u: float in [0.4, 4.6]:
		row.append(b(u - 0.06, 0.3, u + 0.06, 0.5, 0, 36, "8a6238", W))
	out["chalkboard"] = row
	# 신발장 (4×1)
	row = [b(0.05, 0.15, 3.95, 0.8, 0, 58, "c89a62", W)]
	for i in 8:
		for j in 3:
			row.append(b(0.13 + i * 0.48, 0.8, 0.53 + i * 0.48, 0.82, 5 + j * 17.5, 19 + j * 17.5, "4a3828", O))
			if (i * 5 + j * 3) % 4:
				row.append(b(0.18 + i * 0.48, 0.6, 0.46 + i * 0.48, 0.9, 5 + j * 17.5, 11 + j * 17.5, [REDD, "f0ece0", BLUE, "3a3a40", YELL][(i + j * 2) % 5], C, 0.03))
	out["shoeshelf"] = row
	# 트로피 진열장 (5×1)
	row = [b(0.05, 0.12, 4.95, 0.85, 0, 24, "6a4a30", W), b(0.05, 0.12, 4.95, 0.2, 24, 88, "5a3e28", W), b(0.05, 0.12, 4.95, 0.85, 86, 91, "6a4a30", W), b(0.1, 0.2, 4.9, 0.78, 55, 57, "c8dce4", G)]
	for i in 9:
		var u := 0.4 + i * 0.52
		var z := 24.0 if i % 2 else 57.0
		row += [cz(u, 0.5, 0.12, z, z + 4, "3a2a20", W), cz(u, 0.5, 0.04, z + 4, z + 12, GOLD), ball(u, 0.5, 0.13, z + 10, z + 22, GOLD if i % 3 else STEEL)]
	out["trophycase"] = row
	# 그랜드피아노 (4×3)
	row = [[0.3, 0.7, 3.4, 2.7, 24, 40, "1c1a1c", C, 0.02, 0], b(0.3, 2.3, 3.4, 2.85, 24, 32, "1c1a1c", C), b(0.42, 2.45, 3.28, 2.82, 32, 34, "f4f0e6"), rod(Vector3(3.2, 0.9, 42), Vector3(3.2, 0.9, 60), 0.03, 0.03, 0.0, INK)]
	for i in 16:
		if not i % 7 in [2, 6]:
			row.append(b(0.56 + i * 0.17, 2.45, 0.64 + i * 0.17, 2.66, 34, 36, INK))
	for e: Vector2 in [Vector2(0.6, 1.0), Vector2(3.1, 1.0), Vector2(0.6, 2.5), Vector2(3.1, 2.5)]:
		row.append(cz(e.x, e.y, 0.09, 0, 26, "1c1a1c", C))
	out["piano"] = row
	# 급식실의 긴 식탁 (6×2)
	row = [b(0.1, 0.62, 5.9, 1.38, 32, 36, "dfe6e8", C), b(0.1, 0.1, 5.9, 0.42, 17, 20, BLUE, C), b(0.1, 1.58, 5.9, 1.9, 17, 20, BLUE, C)]
	for u: float in [0.8, 3.0, 5.2]:
		row += [b(u - 0.06, 0.2, u + 0.06, 1.8, 8, 12, "8a9298"), cz(u, 1.0, 0.08, 0, 32, "8a9298"), cz(u, 0.26, 0.05, 0, 17, "8a9298"), cz(u, 1.74, 0.05, 0, 17, "8a9298")]
	for i in 4:
		row.append(b(0.5 + i * 1.4, 0.7 + (i % 2) * 0.25, 1.05 + i * 1.4, 1.05 + (i % 2) * 0.25, 36, 38, "b4bcc0"))
	out["lunchtable"] = row
	# 미끄럼틀 놀이 탑 (10×6)
	row = []
	for t: Array in [[3.0, 1.6, 84.0, REDD], [6.4, 1.6, 104.0, BLUE]]:
		for e: Vector2 in [Vector2(-0.95, -0.95), Vector2(0.95, -0.95), Vector2(-0.95, 0.95), Vector2(0.95, 0.95)]:
			row.append(cz(t[0] + e.x, t[1] + e.y, 0.1, 0, t[2] + 66, YELL))
		row += [b(t[0] - 1.0, t[1] - 1.0, t[0] + 1.0, t[1] + 1.0, t[2], t[2] + 6, GREEN, C), hip(t[0] - 1.25, t[1] - 1.25, t[0] + 1.25, t[1] + 1.25, t[2] + 62, t[2] + 106, t[3], C)]
		for i in 5:
			row.append(cz(t[0] - 0.8 + i * 0.4, t[1] - 0.95, 0.04, t[2] + 6, t[2] + 34, t[3]))
		row.append(b(t[0] - 1.0, t[1] - 1.0, t[0] + 1.0, t[1] - 0.9, t[2] + 32, t[2] + 38, t[3], C))
	row += [b(3.9, 1.1, 5.5, 2.1, 86, 92, GREEN, C), rod(Vector3(3.9, 2.15, 118), Vector3(5.5, 2.15, 126), 0.05, 0.05, 0.0, YELL)]
	for s: Array in [[3.0, 84.0, YELL, 4.9], [6.4, 104.0, "f07a30", 5.6]]:      # 앞으로 뻗은 미끄럼틀
		for i in 12:
			var t0 := i / 12.0
			var t1 := (i + 1) / 12.0
			var y0: float = 2.5 + t0 * (float(s[3]) - 2.5)
			var y1: float = 2.5 + t1 * (float(s[3]) - 2.5)
			var z0: float = lerpf(s[1], 8.0, smoothstep(0.0, 1.0, t0 * 0.92 + 0.04))
			var z1: float = lerpf(s[1], 8.0, smoothstep(0.0, 1.0, t1 * 0.92 + 0.04))
			row.append(b(s[0] - 0.42, y0, s[0] + 0.42, y1 + 0.04, minf(z0, z1) - 3, maxf(z0, z1), s[2], C))
			for e: float in [-0.46, 0.46]:
				row.append(rod(Vector3(s[0] + e, y0, z0 + 11), Vector3(s[0] + e, y1, z1 + 11), 0.075, 0.075, 0.0, s[2]))
	for i in 6:                          # 사다리와 그물
		row.append(rod(Vector3(1.5, 1.2, 8 + i * 13), Vector3(1.5, 2.1, 8 + i * 13), 0.05, 0.05, 0.0, "e8ecee"))
	row += [rod(Vector3(1.4, 1.15, 0), Vector3(2.0, 1.15, 90), 0.06, 0.06, 0.0, YELL), rod(Vector3(1.4, 2.15, 0), Vector3(2.0, 2.15, 90), 0.06, 0.06, 0.0, YELL), cz(8.7, 1.6, 0.09, 0, 150, YELL), rod(Vector3(7.3, 1.6, 150), Vector3(8.7, 1.6, 150), 0.07, 0.07, 0.0, YELL)]
	for i in 7:
		row.append(ball(8.7 + cos(i * 1.1) * 0.0, 1.6, 0.14, 14 + i * 18, 24 + i * 18, [REDD, BLUE, GREEN][i % 3]))
	out["playtower"] = row
	# 둥근 정글짐 (6×6)
	row = []
	for i in 10:
		var a := TAU * i / 10.0
		for k in 4:
			var t0 := k / 4.0 * PI * 0.5
			var t1 := (k + 1) / 4.0 * PI * 0.5
			var p := Vector3(3 + cos(a) * cos(t0) * 2.7, 3 + sin(a) * cos(t0) * 2.7, sin(t0) * 122)
			row.append(rod(p, Vector3(3 + cos(a) * cos(t1) * 2.7, 3 + sin(a) * cos(t1) * 2.7, sin(t1) * 122), 0.055, 0.055, 0.0, [REDD, YELL, BLUE, GREEN, "f07a30"][i % 5]))
			var a2 := TAU * (i + 1) / 10.0
			if k > 0:
				row.append(rod(p, Vector3(3 + cos(a2) * cos(t0) * 2.7, 3 + sin(a2) * cos(t0) * 2.7, sin(t0) * 122), 0.05, 0.05, 0.0, "e8ecee"))
	out["junglegym"] = row
	# 그네 셋 (6×3). 하나는 줄이 끊어졌어요
	row = [rod(Vector3(0.6, 1.5, 114), Vector3(5.4, 1.5, 114), 0.09, 0.09, 0.0, REDD)]
	for u: float in [0.6, 5.4]:
		row += [rod(Vector3(u, 0.3, 0), Vector3(u, 1.5, 114), 0.08, 0.08, 0.0, BLUE), rod(Vector3(u, 2.7, 0), Vector3(u, 1.5, 114), 0.08, 0.08, 0.0, BLUE)]
	for i in 3:
		var u := 1.5 + i * 1.5
		var out_ := [0.0, 0.35, 0.0][i] as float
		row += [rod(Vector3(u - 0.3, 1.5, 112), Vector3(u - 0.3, 1.5 + out_, 24), 0.025, 0.025, 0.0, "5a6268")]
		if i != 2:
			row += [rod(Vector3(u + 0.3, 1.5, 112), Vector3(u + 0.3, 1.5 + out_, 24), 0.025, 0.025, 0.0, "5a6268"), b(u - 0.36, 1.36 + out_, u + 0.36, 1.64 + out_, 20, 24, YELL, C)]
		else:
			row += [rod(Vector3(u - 0.3, 1.5, 24), Vector3(u + 0.2, 1.7, 3), 0.12, 0.12, 0.0, YELL)]
	out["swings"] = row
	# 시소 (5×2)
	row = [b(2.2, 0.6, 2.8, 1.4, 0, 22, BLUE, C, 0.04), rod(Vector3(0.2, 1, 8), Vector3(4.8, 1, 38), 0.14, 0.14, 0.0, REDD)]
	for e: Array in [[0.9, 14.0], [4.1, 34.0]]:
		row += [rod(Vector3(e[0], 0.7, e[1] + 12), Vector3(e[0], 1.3, e[1] + 12), 0.04, 0.04, 0.0, YELL), cz(e[0], 1.0, 0.04, e[1], e[1] + 12, YELL)]
	out["seesaw"] = row
	# 구름사다리 (6×2)
	row = [rod(Vector3(0.6, 0.4, 104), Vector3(5.4, 0.4, 104), 0.06, 0.06, 0.0, GREEN), rod(Vector3(0.6, 1.6, 104), Vector3(5.4, 1.6, 104), 0.06, 0.06, 0.0, GREEN)]
	for i in 11:
		row.append(rod(Vector3(0.6 + i * 0.48, 0.4, 104), Vector3(0.6 + i * 0.48, 1.6, 104), 0.04, 0.04, 0.0, YELL))
	for u: float in [0.6, 5.4]:
		for v: float in [0.4, 1.6]:
			row.append(cz(u, v, 0.07, 0, 106, GREEN))
		for i in 4:
			row.append(rod(Vector3(u, 0.4, 20 + i * 20), Vector3(u, 1.6, 20 + i * 20), 0.04, 0.04, 0.0, YELL))
	out["monkeybars"] = row
	# 반쯤 묻은 색색의 타이어 (5×1)
	row = []
	for i in 5:
		row += [cu(0.3 + i * 0.95, 0.62 + i * 0.95, 0.5, 0, 0.46, [REDD, YELL, GREEN, BLUE, "f07a30"][i], C)]
	out["tirerow"] = row
	# 축구 골대 (6×2)
	row = [rod(Vector3(0.2, 1.7, 84), Vector3(5.8, 1.7, 84), 0.07, 0.07, 0.0, "f4f4f0")]
	for u: float in [0.2, 5.8]:
		row += [cz(u, 1.7, 0.07, 0, 86, "f4f4f0"), rod(Vector3(u, 1.7, 84), Vector3(u, 0.9, 80), 0.05, 0.05, 0.0, "f4f4f0"), rod(Vector3(u, 0.9, 80), Vector3(u, 0.2, 2), 0.05, 0.05, 0.0, "f4f4f0")]
	for i in 15:
		row.append(rod(Vector3(0.2 + i * 0.4, 0.9, 80), Vector3(0.2 + i * 0.4, 0.2, 2), 0.014, 0.014, 0.0, "d8dcdc"))
	for i in 7:
		row.append(rod(Vector3(0.2, 0.9 - i * 0.1, 80 - i * 12), Vector3(5.8, 0.9 - i * 0.1, 80 - i * 12), 0.014, 0.014, 0.0, "d8dcdc"))
	out["goalpost"] = row
	# 책 읽는 아이의 동상 (3×3)
	row = [sq(1.5, 1.4, 0, 10, "a8a59c"), sq(1.5, 1.0, 10, 52, "c4bfb2"), sq(1.5, 1.1, 50, 56, "d8d4c8")]
	row += [ball(1.4, 1.4, 0.62, 56, 84, BRONZE), rod(Vector3(1.4, 1.4, 70), Vector3(1.45, 1.45, 98), 0.36, 0.3, 0.2, BRONZE), ball(1.5, 1.5, 0.27, 100, 124, BRONZE), ball(1.42, 1.42, 0.3, 106, 128, BRONZE2), rod(Vector3(1.75, 1.15, 94), Vector3(1.95, 1.7, 84), 0.12, 0.1, 0.1, BRONZE), rod(Vector3(1.15, 1.75, 94), Vector3(1.7, 1.95, 84), 0.12, 0.1, 0.1, BRONZE), [1.6, 1.6, 2.15, 2.15, 80, 85, "d8c890", M], rod(Vector3(1.4, 1.5, 62), Vector3(2.1, 1.9, 62), 0.2, 0.14, 0.1, BRONZE), rod(Vector3(1.5, 1.4, 62), Vector3(1.9, 2.1, 60), 0.2, 0.14, 0.1, BRONZE)]
	out["readstatue"] = row
	# 칼을 짚은 옛 장수의 동상 (4×4)
	row = [sq(2, 1.9, 0, 14, "a8a59c"), sq(2, 1.4, 14, 100, "b8b4a8"), sq(2, 1.5, 96, 106, "d0ccc0")] + two(2, -0.8, 0.8, 1.4, 1.44, 44, 78, "4a4e50", M)
	row += [rod(Vector3(1.72, 2.08, 108), Vector3(1.76, 2.04, 152), 0.24, 0.26, 0.1, BRONZE), rod(Vector3(2.28, 1.72, 108), Vector3(2.24, 1.76, 152), 0.24, 0.26, 0.1, BRONZE), trunk(0.78, 0.5, 134, 166, 2.0, 2.0, BRONZE, M), rod(Vector3(2, 2, 160), Vector3(2, 2, 200), 0.5, 0.52, 0.2, BRONZE), ball(1.5, 2.5, 0.27, 188, 208, BRONZE2), ball(2.5, 1.5, 0.27, 188, 208, BRONZE2), rod(Vector3(1.48, 2.5, 196), Vector3(2.4, 2.5, 160), 0.15, 0.13, 0.1, BRONZE), rod(Vector3(2.5, 1.48, 196), Vector3(2.5, 2.4, 160), 0.15, 0.13, 0.1, BRONZE), ball(2.05, 2.05, 0.28, 208, 232, BRONZE), trunk(0.42, 0.16, 222, 244, 2.02, 2.02, BRONZE2, M), cz(2.02, 2.02, 0.05, 242, 258, BRONZE2), rod(Vector3(2.55, 2.55, 106), Vector3(2.5, 2.5, 166), 0.05, 0.07, 0.0, STEEL), rod(Vector3(2.35, 2.65, 158), Vector3(2.65, 2.35, 158), 0.06, 0.06, 0.0, GOLD), rod(Vector3(1.4, 1.4, 196), Vector3(1.1, 1.1, 120), 0.46, 0.6, 0.2, BRONZE2)]
	out["generalstatue"] = row
	# 지붕을 씌운 자전거 보관대 (6×2)
	row = [[0.0, 0.0, 6.0, 1.8, 78, 82, "a8c8d4", G, 0.0]]
	for u: float in [0.3, 3.0, 5.7]:
		row += [cz(u, 0.3, 0.06, 0, 80, "8a9298"), rod(Vector3(u, 0.3, 70), Vector3(u, 1.6, 79), 0.045, 0.045, 0.0, "8a9298")]
	for i in 6:
		var u := 0.6 + i * 0.92
		var col: String = [REDD, BLUE, "e8ecee", GREEN, YELL, "3a3a40"][i]
		row += [rod(Vector3(u, 0.45, 0), Vector3(u, 0.45, 26), 0.03, 0.03, 0.0, "8a9298")]
		if i != 3:
			for v: float in [0.7, 1.5]:
				for j in 8:
					var a := TAU * j / 8.0
					row.append(rod(Vector3(u, v + cos(a) * 0.3, 12 + sin(a) * 11.5), Vector3(u, v + cos(a + TAU / 8) * 0.3, 12 + sin(a + TAU / 8) * 11.5), 0.035, 0.035, 0.0, "2a2c30"))
			row += [rod(Vector3(u, 0.7, 12), Vector3(u, 1.0, 32), 0.03, 0.03, 0.0, col), rod(Vector3(u, 1.0, 14), Vector3(u, 1.4, 34), 0.03, 0.03, 0.0, col), rod(Vector3(u, 0.92, 32), Vector3(u, 1.42, 34), 0.03, 0.03, 0.0, col), rod(Vector3(u, 1.5, 12), Vector3(u, 1.4, 38), 0.03, 0.03, 0.0, col), rod(Vector3(u - 0.2, 1.4, 38), Vector3(u + 0.2, 1.4, 38), 0.03, 0.03, 0.0, "2a2c30"), b(u - 0.07, 0.86, u + 0.07, 1.08, 35, 38, "2a2c30")]
	out["bikerack"] = row
	# 돌 스탠드 (12×3)
	row = []
	for i in 3:
		row += [b(0, 2.0 - i, 12, 3.0 - i, 0, 20 + i * 20, "b8b4a8", ST), b(0, 2.0 - i, 12, 2.96 - i, 20 + i * 20, 24 + i * 20, [BLUE, "e8e4da", GREEN][i], C)]
	out["bleacher"] = row
	return out


# ---------------------------------------------------------------- 대학 (campus.gd)

func campus_things() -> Dictionary:
	var out := {}
	# 실험대 (5×3): 검은 상판, 개수대, 시약 선반, 비커와 현미경
	var row: Array = [b(0.1, 0.5, 4.9, 2.5, 0, 34, "e4e8ea", C, 0.02), b(0.0, 0.4, 5.0, 2.6, 34, 38, "26282c", ST), b(0.3, 1.36, 4.7, 1.64, 58, 60, "c8dce4", G)]
	for u: float in [0.35, 2.5, 4.65]:
		row.append(cz(u, 1.5, 0.05, 38, 60, STEEL))
	for i in 9:
		row.append(cz(0.65 + i * 0.47, 1.5, 0.09, 60, 66, ["d8483a", "4a90c8", "8ab04a", "f0c040"][i % 4], G))
	for i in 5:
		row.append(cz(0.5 + i * 0.4, 0.9 + (i % 2) * 0.2, 0.11, 38, 46 + (i % 3) * 3, ["bfe0ea", "8ad0a0", "e8b0c0"][i % 3], G))
	row += [b(3.3, 0.7, 4.3, 1.15, 38, 39, "9aa2a8"), cz(3.8, 1.22, 0.04, 38, 54, STEEL), rod(Vector3(3.8, 1.22, 54), Vector3(3.8, 0.95, 52), 0.035, 0.035, 0.0, STEEL)]
	row += [b(2.55, 0.75, 2.95, 1.1, 38, 41, INK), rod(Vector3(2.75, 1.05, 41), Vector3(2.75, 0.98, 58), 0.05, 0.05, 0.0, "e8ecee"), rod(Vector3(2.75, 0.8, 60), Vector3(2.75, 1.0, 48), 0.06, 0.05, 0.0, INK)]
	for i in 3:
		row += [cz(0.9 + i * 1.6, 2.82, 0.16, 20, 23, INK), cz(0.9 + i * 1.6, 2.82, 0.04, 0, 20, STEEL)]
	out["labbench"] = row
	# 초록 갓등이 놓인 긴 열람 책상 (6×3)
	row = [b(0.1, 0.85, 5.9, 2.15, 32, 36, "7a4a2c", W), b(0.3, 1.45, 5.7, 1.55, 36, 44, "6a3e24", W)]
	for u: float in [0.4, 5.6]:
		row.append(b(u - 0.12, 1.0, u + 0.12, 2.0, 0, 32, "6a3e24", W))
	for i in 3:
		var u := 1.0 + i * 2.0
		row += [cz(u, 1.5, 0.05, 44, 54, GOLD), rod(Vector3(u - 0.34, 1.5, 55), Vector3(u + 0.34, 1.5, 55), 0.17, 0.17, 0.0, "2f8a5a")]
		for v: float in [0.25, 2.35]:
			row += [b(u - 0.32, v, u + 0.32, v + 0.45, 18, 21, "8a5a34", W), b(u - 0.32, v if v < 1 else v + 0.39, u + 0.32, v + 0.06 if v < 1 else v + 0.45, 21, 46, "8a5a34", W), b(u - 0.28, v + 0.08, u - 0.2, v + 0.4, 0, 18, "8a5a34", W), b(u + 0.2, v + 0.08, u + 0.28, v + 0.4, 0, 18, "8a5a34", W)]
	row += [b(1.4, 0.95, 1.85, 1.3, 36, 38, "f0ece0", C), b(3.4, 1.7, 3.8, 2.05, 36, 41, "a83a3a", C), b(3.42, 1.72, 3.8, 2.03, 41, 45, "3a5a8a", C)]
	out["readtable"] = row
	# 도서관의 높은 책장 (6×1)
	row = [b(0.05, 0.42, 5.95, 0.5, 0, 108, "5a3a24", W), b(0.05, 0.12, 5.95, 0.88, 0, 6, "6a4428", W), b(0.0, 0.08, 6.0, 0.92, 106, 111, "6a4428", W)]
	for u: float in [0.05, 1.98, 3.94, 5.85]:
		row.append(b(u, 0.12, u + 0.1, 0.88, 6, 106, "6a4428", W))
	for k in 5:
		var z := 6.0 + k * 20.0
		if k > 0:
			row.append(b(0.1, 0.14, 5.9, 0.86, z - 2, z, "6a4428", W))
		for i in 30:
			if posmod(i * 7 + k * 11, 13) == 0:
				continue
			var u := 0.17 + i * 0.19
			row.append(b(u, 0.52, u + 0.16, 0.8, z, z + 11 + posmod(i * 5 + k * 3, 6), ["8a3030", "2f4a7a", "3a6a4a", "c8a860", "5a3a5a", "d8ccb0", "7a5a34"][posmod(i * 3 + k * 5, 7)], C))
	out["bookstack"] = row
	# 이름을 새긴 큰 바위 (7×3)
	row = [b(0.2, 0.4, 6.8, 2.6, 0, 8, "8a877e", ST, 0.06)]
	row += [[0.7, 0.8, 6.2, 2.2, 8, 64, "a8a59a", ST, 0.35, 0], [1.4, 0.95, 5.2, 2.1, 50, 90, "b4b0a4", ST, 0.4, 0], [4.4, 0.9, 6.4, 2.1, 8, 50, "9a978c", ST, 0.35, 0]]
	for i in 5:
		row.append(b(1.7 + i * 0.72, 2.12, 2.2 + i * 0.72, 2.24, 34, 56, "2a3a34", O))
	for i in 6:
		row.append(ball(0.5 + i * 1.2, 2.5, 0.3, 4, 20, ["c85a7a", "4a8a4a", "e0b04a"][i % 3], C))
	out["namestone"] = row
	# 책을 무릎에 편 어머니상 (5×5)
	row = [sq(2.5, 2.4, 0, 10, "b0aca0"), sq(2.5, 2.0, 10, 20, "bcb8ac"), sq(2.5, 1.5, 20, 72, "c8c4b8"), sq(2.5, 1.62, 68, 76, "dcd8cc")]
	row += [b(1.6, 1.6, 3.2, 3.2, 76, 104, BRONZE, M, 0.05), b(1.5, 1.5, 1.8, 3.3, 76, 146, BRONZE2, M, 0.05), b(1.5, 1.5, 3.3, 1.8, 76, 146, BRONZE2, M, 0.05)]
	row += [rod(Vector3(2.35, 2.35, 100), Vector3(2.4, 2.4, 140), 0.46, 0.36, 0.2, BRONZE), rod(Vector3(2.5, 2.3, 108), Vector3(3.3, 2.7, 102), 0.3, 0.26, 0.1, BRONZE), rod(Vector3(2.3, 2.5, 108), Vector3(2.7, 3.3, 102), 0.3, 0.26, 0.1, BRONZE), rod(Vector3(3.3, 2.7, 104), Vector3(3.4, 2.8, 78), 0.28, 0.36, 0.1, BRONZE), rod(Vector3(2.7, 3.3, 104), Vector3(2.8, 3.4, 78), 0.28, 0.36, 0.1, BRONZE), ball(2.45, 2.45, 0.29, 142, 168, BRONZE), ball(2.36, 2.36, 0.33, 148, 172, BRONZE2)]
	row += [rod(Vector3(2.75, 2.1, 134), Vector3(3.3, 1.7, 152), 0.13, 0.11, 0.1, BRONZE), rod(Vector3(3.3, 1.7, 148), Vector3(3.3, 1.7, 172), 0.07, 0.11, 0.0, BRONZE2), ball(3.3, 1.7, 0.17, 172, 188, GOLD), rod(Vector3(2.1, 2.75, 134), Vector3(2.6, 3.0, 114), 0.13, 0.11, 0.1, BRONZE), b(2.6, 2.6, 3.3, 3.3, 113, 117, "e0d4a8", M)]
	out["almamater"] = row
	# 포스터가 겹겹이 붙은 게시판 (5×1)
	row = [b(0.15, 0.4, 4.85, 0.6, 30, 88, "8a6a48", W), hip(0.0, 0.1, 5.0, 0.95, 88, 98, "4a5a54", C)]
	for u: float in [0.3, 4.7]:
		row.append(b(u - 0.08, 0.4, u + 0.08, 0.6, 0, 88, "5a4430", W))
	for i in 11:
		var u := 0.35 + (i % 6) * 0.72
		var z := 34.0 + (i / 6) * 26.0 + (i % 3) * 2
		row.append(b(u, 0.6, u + 0.56, 0.62 + i * 0.004, z, z + 21, ["f4f0e4", "e8b84a", "d86a5a", "8ac0d8", "f4f0e4", "a8d08a", "e0a8c8"][i % 7], O))
		row.append(b(u + 0.08, 0.64, u + 0.48, 0.665, z + 13, z + 17, "3a3a40", O))
	out["campusboard"] = row
	# 축제 때 세운 천막 (5×4)
	row = [hip(0.1, 0.1, 4.9, 3.9, 74, 108, "f0ece4", C), b(0.1, 0.1, 4.9, 3.9, 66, 74, "3a7ac0", C), b(0.5, 2.7, 4.5, 3.5, 30, 33, "e8e4d8", C), b(0.55, 3.42, 4.45, 3.5, 8, 31, "e85a4a", C)]
	for e: Vector2 in [Vector2(0.2, 0.2), Vector2(4.8, 0.2), Vector2(0.2, 3.8), Vector2(4.8, 3.8)]:
		row.append(cz(e.x, e.y, 0.05, 0, 70, "d8dcde"))
	for i in 6:
		row.append(cz(0.9 + i * 0.6, 3.0 + (i % 2) * 0.2, 0.09, 33, 40, ["f0c040", "4aa060", "f4f0e4"][i % 3], C))
	row += [b(1.0, 0.9, 1.9, 1.7, 0, 20, "c8a070", W), b(3.0, 0.8, 3.8, 1.5, 0, 16, "4a8ac0", C)]
	out["festtent"] = row
	return out


# ---------------------------------------------------------------- 공사판 (shells.gd)

func shell_things() -> Dictionary:
	var out := {}
	const RUST := "8a4c2e"
	# 가림막 (6×1): 골판과 받침대
	var row: Array = [b(0, 0.3, 6, 0.42, 4, 88, "e8ece8", C)]
	for i in 12:
		row.append(b(i * 0.5 + 0.04, 0.42, i * 0.5 + 0.26, 0.5, 4, 88, "2f7a58" if i / 3 % 2 else "e8ece8", C))
	row += [b(0, 0.28, 6, 0.54, 84, 90, "c8ccc8"), b(0, 0.28, 6, 0.54, 2, 8, "8a8e8c")]
	for u: float in [0.3, 3.0, 5.7]:
		row += [cz(u, 0.2, 0.05, 0, 88, "9aa09c"), rod(Vector3(u, 0.2, 60), Vector3(u, 0.02, 2), 0.04, 0.04, 0.0, "9aa09c")]
	out["hoarding"] = row
	# 이동식 화장실 (2×2)
	row = [b(0.15, 0.15, 1.85, 1.85, 0, 6, "4a4e50"), b(0.2, 0.2, 1.8, 1.8, 6, 98, "2f7ab0", C, 0.04), hip(0.12, 0.12, 1.88, 1.88, 98, 110, "e8ecec", C), b(0.4, 1.8, 1.6, 1.85, 12, 90, "4a94c8", C), b(1.35, 1.85, 1.48, 1.9, 46, 54, INK)]
	for i in 4:
		row.append(b(0.6, 1.85, 1.4, 1.87, 74 + i * 4, 76 + i * 4, "1f5a88", O))
	out["toiletbox"] = row
	# 굴착기 (7×4)
	row = []
	for v: float in [0.35, 2.85]:
		row += [b(0.5, v, 4.3, v + 0.8, 4, 24, "2c2c2e", C, 0.12), b(0.8, v - 0.03, 4.0, v + 0.83, 9, 18, "4a4a4c")]
		for i in 9:
			row.append(b(0.55 + i * 0.42, v - 0.02, 0.72 + i * 0.42, v + 0.82, 23, 26, "3a3a3c"))
	row += [b(1.2, 1.1, 3.6, 2.9, 14, 30, "3a3a3c"), b(0.5, 0.6, 4.1, 3.4, 30, 58, "e8a820", C, 0.08), b(0.45, 0.8, 1.2, 3.2, 34, 70, "d89818", C, 0.1), b(2.5, 2.1, 4.1, 3.35, 58, 108, "e8a820", C, 0.05), b(2.66, 3.34, 3.95, 3.38, 64, 100, "2f4450", O), b(4.08, 2.24, 4.13, 3.22, 58, 100, "2f4450", O), b(2.4, 2.0, 4.2, 3.45, 106, 112, "3a3a3c")]
	row += [rod(Vector3(3.7, 1.4, 52), Vector3(5.0, 1.4, 150), 0.24, 0.2, 0.0, "e8a820"), rod(Vector3(5.0, 1.4, 150), Vector3(6.3, 1.4, 66), 0.2, 0.15, 0.0, "e8a820"), rod(Vector3(3.9, 1.4, 60), Vector3(4.6, 1.4, 118), 0.09, 0.09, 0.0, STEEL), rod(Vector3(4.7, 1.4, 146), Vector3(5.7, 1.4, 116), 0.09, 0.09, 0.0, STEEL)]
	row += [b(5.7, 0.9, 6.7, 1.9, 22, 50, "4a4c4e", C, 0.12), rod(Vector3(6.3, 1.4, 68), Vector3(6.2, 1.4, 48), 0.16, 0.2, 0.0, "4a4c4e")]
	for i in 4:
		row.append(b(5.75, 0.95 + i * 0.25, 5.9, 1.07 + i * 0.25, 12, 24, "8a8c8e"))
	out["excavator"] = row
	# 콘크리트 비비는 통 (3×2)
	row = [rod(Vector3(0.5, 1, 30), Vector3(1.4, 1, 44), 0.34, 0.62, 0.0, "e07a28"), rod(Vector3(1.4, 1, 44), Vector3(2.2, 1, 58), 0.62, 0.3, 0.0, "e07a28"), rod(Vector3(2.18, 1, 57.5), Vector3(2.26, 1, 59), 0.26, 0.26, 0.0, "3a3a38")]
	for v: float in [0.35, 1.65]:
		row += [rod(Vector3(1.3, v, 40), Vector3(0.5, v, 2), 0.05, 0.05, 0.0, "3a3a3c"), rod(Vector3(1.3, v, 40), Vector3(2.1, v, 2), 0.05, 0.05, 0.0, "3a3a3c")]
		row.append(cv(0.5, v - 0.06, v + 0.06, 10, 0.3, "2a2a2c"))
	row += [b(0.2, 0.7, 0.7, 1.3, 16, 34, "b83a28", C), b(2.2, 0.5, 2.8, 1.5, 0, 9, "a5a196", ST)]
	out["cementmixer"] = row
	# 모래 더미와 꽂힌 삽 (7×6)
	row = [trunk(3.2, 1.6, 0, 24, 3.5, 3.0, "c8a874", ST), trunk(2.0, 0.4, 20, 58, 3.4, 2.9, "d0b280", ST), trunk(1.6, 0.3, 0, 26, 5.2, 4.3, "c4a470", ST), rod(Vector3(4.6, 3.4, 22), Vector3(5.1, 3.7, 64), 0.05, 0.05, 0.0, "a87a48")]
	out["sandmound"] = row
	# 철근 다발 (8×2)
	row = []
	for u: float in [1.0, 4.0, 7.0]:
		row.append(b(u - 0.12, 0.1, u + 0.12, 1.9, 0, 6, "a88458", W))
	for i in 15:
		var v := 0.3 + (i % 8) * 0.19
		row.append(rod(Vector3(0.1 + (i * 7 % 5) * 0.08, v, 8 + (i / 8) * 5), Vector3(7.5 + (i * 3 % 5) * 0.1, v + (i % 3) * 0.03, 8 + (i / 8) * 5), 0.055, 0.055, 0.0, RUST if i % 3 else "6e3a24"))
	for u: float in [2.2, 5.6]:
		row.append(b(u, 0.2, u + 0.1, 1.8, 6, 17, "3a3a3c"))
	out["rebarpile"] = row
	# 벽돌 깔판 (3×2)
	row = [b(0.1, 0.1, 2.9, 1.9, 2, 7, "b08c5a", W), b(0.1, 0.1, 2.9, 0.4, 0, 3, "a07c4c", W), b(0.1, 1.6, 2.9, 1.9, 0, 3, "a07c4c", W)]
	for k in 4:
		for i in 5:
			for j in 3:
				if k == 3 and (i > 2 or j == 2 and i == 2):
					continue
				row.append(b(0.22 + i * 0.52, 0.2 + j * 0.54, 0.7 + i * 0.52, 0.7 + j * 0.54, 7 + k * 11, 17 + k * 11, ["a8553c", "9a4a34", "b4614a"][(i + j * 2 + k) % 3], C))
	out["brickpallet"] = row
	# 큰 콘크리트 관 (8×4)
	row = []
	for e: Array in [[0.75, 0.0], [2.05, 0.0], [3.3, 0.0], [1.4, 27.0], [2.7, 27.0]]:
		var z: float = 15.0 + e[1]
		row += [rod(Vector3(0.3, e[0], z), Vector3(7.6, e[0], z), 0.6, 0.6, 0.0, "b4b0a4"), rod(Vector3(7.58, e[0], z), Vector3(7.7, e[0], z), 0.46, 0.46, 0.0, "2c2a26")]
	row += [b(1.6, 0.0, 1.9, 0.3, 0, 12, "a88458", W), b(5.6, 0.0, 5.9, 0.3, 0, 12, "a88458", W)]
	out["pipestack"] = row
	# 바퀴 달린 비계 (5×3)
	row = []
	for u: float in [0.2, 2.5, 4.8]:
		for v: float in [0.3, 2.7]:
			row.append(cz(u, v, 0.06, 0, 226, "c8ccca"))
	for k in 4:
		var z := 20.0 + k * 60.0
		for v: float in [0.3, 2.7]:
			row.append(rod(Vector3(0.2, v, z), Vector3(4.8, v, z), 0.045, 0.045, 0.0, "c8ccca"))
			if k < 3:
				row += [rod(Vector3(0.2, v, z), Vector3(2.5, v, z + 60), 0.035, 0.035, 0.0, "a8aeac"), rod(Vector3(4.8, v, z), Vector3(2.5, v, z + 60), 0.035, 0.035, 0.0, "a8aeac")]
		for u: float in [0.2, 2.5, 4.8]:
			row.append(rod(Vector3(u, 0.3, z), Vector3(u, 2.7, z), 0.045, 0.045, 0.0, "c8ccca"))
		if k > 0:
			for j in 4:
				if k != 2 or j != 2:
					row.append(b(0.1, 0.4 + j * 0.58, 4.9, 0.9 + j * 0.58, z + 1, z + 4, "c8a468", W))
	out["scafftower"] = row
	# 각목과 널빤지 더미 (6×2)
	row = [b(1.0, 0.1, 1.2, 1.9, 0, 5, "8a6a44", W), b(4.8, 0.1, 5.0, 1.9, 0, 5, "8a6a44", W)]
	for k in 4:
		for j in 6:
			if k == 3 and j > 3:
				continue
			row.append(b(0.1 + (j * 5 + k * 3) % 4 * 0.07, 0.15 + j * 0.29, 5.6 + (j * 3 + k) % 4 * 0.1, 0.41 + j * 0.29, 5 + k * 8, 12 + k * 8, ["d8b078", "c89c62", "e0bc84"][(j + k) % 3], W))
	out["timberpile"] = row
	return out
