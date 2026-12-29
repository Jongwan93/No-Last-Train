extends "amenity_props.gd"
## 도시마다 하나씩 있는 커다란 랜드마크 (icons.gd). sight.py가 mark.png에 모아요. 화면에는 +u 끝과 +v 쪽 옆면이 보여요
const SNOWY := "eef1f0"
const REDDY := "c23a2c"


func mark() -> Dictionary:
	return {"mkneedle": needle(), "mkmill": moved(great_mill(), 2.0), "mkfurnace": furnace(), "mkwheel": wheel(), "mkdome": stargazer(), "mklight": beacon(), "mklyre": lyre(),
		"mkshell": scallop(), "mkboot": big_boot(), "mkswan": swan(), "mkwater": water_wheel(), "mksilos": silos(), "mkpools": terraces(), "mkbell": love_bell(), "mkdish": dish(), "mkjump": ski_jump(), "mkcool": cooling(false), "mkcoolb": cooling(true), "mkstair": spiral()}


## v 쪽으로 옮긴 것
func moved(row: Array, dv: float) -> Array:
	return row.map(func(q: Array) -> Array:
		var e := q.duplicate()
		if e[0] is Vector3:
			e[0] += Vector3(0, dv, 0)
			e[1] += Vector3(0, dv, 0)
		else:
			e[1] += dv
			e[3] += dv
		return e)


## 재질을 고를 수 있는 둥근 막대
func pole(p: Vector3, q: Vector3, r0: float, r1: float, col: String, mat := M) -> Array:
	return [p, q, r0, r1, col, mat, 0.0]


## (u, v)를 가운데로 둥글게 늘어선 자리
func around(c: Vector2, r: float, i: int, n: int, z: float, turn := 0.0) -> Vector3:
	var a := TAU * i / n + turn
	return Vector3(c.x + cos(a) * r, c.y + sin(a) * r, z)


# ---------------------------------------------------------------- 그레이하버: 하늘바늘 (16×16)

## 휘어 오르는 여섯 다리가 전망대를 받치고 그 위로 첨탑이 솟아요
func needle() -> Array:
	var c := Vector2(8, 8)
	var row: Array = [cz(8, 8, 7.9, 0, 12, "b8bdbf", ST), cz(8, 8, 7.4, 12, 22, "d6dadb", ST), cz(8, 8, 3.6, 22, 120, "54707e", G), cz(8, 8, 3.9, 116, 130, SNOWY, O), trunk(1.9, 1.15, 120, 1400, 8, 8, "dfe4e6", O)]
	var out := func(z: float) -> float: return 1.55 + 5.5 * pow(maxf(0.0, 1.0 - z / 1300.0), 2.3)
	var steps: Array[float] = [18.0, 90.0, 190.0, 320.0, 480.0, 680.0, 920.0, 1310.0]
	for i in 6:
		for j in 7:
			var t := lerpf(0.62, 0.3, j / 7.0)
			row.append(pole(around(c, out.call(steps[j]), i, 6, steps[j], 0.26), around(c, out.call(steps[j + 1]), i, 6, steps[j + 1], 0.26), t, lerpf(0.62, 0.3, (j + 1) / 7.0), SNOWY, O))
	for z: float in [190.0, 320.0, 480.0, 680.0, 920.0, 1120.0]:      # 다리를 묶는 고리와 그 안의 유리 바닥
		var r: float = out.call(z)
		row += [cz(8, 8, r + 0.12, z - 7, z + 5, "c4cbce", O), cz(8, 8, r * 0.8, z + 5, z + 34, "4a7486", G), cz(8, 8, r * 0.86, z + 34, z + 40, "e8ecec", O)]
	for i in 12:                                  # 가운데 기둥을 타는 승강기의 불빛
		row.append(b(9.0 - i * 0.03, 9.0 - i * 0.03, 9.75 - i * 0.045, 9.75 - i * 0.045, 200 + i * 92, 214 + i * 92, "ffe2a0", X))
	# 접시 같은 전망대 두 층
	for i in 7:
		var k := i / 6.0
		row.append(cz(8, 8, 1.9 + 4.7 * pow(k, 0.7), 1270 + i * 12, 1284 + i * 12, Color("aab4b8").lerp(Color(SNOWY), k).to_html(false), O))
	row += [cz(8, 8, 6.95, 1352, 1366, SNOWY, O), cz(8, 8, 6.5, 1366, 1412, "3f6c80", G), cz(8, 8, 6.42, 1372, 1378, "ffdf9a", X), cz(8, 8, 7.05, 1412, 1424, SNOWY, O), cz(8, 8, 6.98, 1406, 1411, "58c8f0", X)]
	for i in 24:
		var p := around(c, 6.52, i, 24, 0)
		row.append(cz(p.x, p.y, 0.07, 1366, 1412, "dfe6e8"))
	row += rail(8, 8, 6.8, 1426, 26, "c8d0d3")
	row += [cz(8, 8, 4.6, 1424, 1462, "47788c", G), cz(8, 8, 4.9, 1460, 1470, SNOWY, O), cz(8, 8, 3.2, 1470, 1500, "4a7486", G), cz(8, 8, 3.5, 1498, 1506, SNOWY, O), spike(8, 8, 3.1, 1506, 1600, "c4cbce", M, 0.72), trunk(0.8, 0.34, 1580, 1760, 8, 8, SNOWY, O)]
	for i in 4:
		row.append(cz(8, 8, 0.86 - i * 0.12, 1600 + i * 40, 1606 + i * 40, REDDY if i % 2 else "aab4b8"))
	return row + [cz(8, 8, 0.13, 1750, 1900, "dfe4e6"), cz(8, 8, 0.17, 1800, 1830, REDDY), cz(8, 8, 0.17, 1860, 1890, REDDY), ball(8, 8, 0.26, 1896, 1916, "ff4a3a", X)]


# ---------------------------------------------------------------- 밀브룩: 큰바람 풍차 (16×14)

func great_mill() -> Array:
	var c := Vector2(8, 6)
	var brick := "9a5038"
	var row: Array = [cz(8, 6, 5.9, 0, 16, STONE2, ST), trunk(5.5, 3.9, 14, 400, 8, 6, brick, O), cz(8, 6, 5.36, 60, 66, "c8b48c", O), cz(8, 6, 4.98, 150, 156, "c8b48c", O), trunk(3.75, 2.7, 398, 720, 8, 6, "e9e2cf", O)]
	# 둘레를 도는 난간 마루와 받침
	row += [cz(8, 6, 6.6, 262, 274, "5a4632", W)] + rail(8, 6, 6.45, 288, 26, "e9e2cf") + [cz(8, 6, 6.5, 298, 302, "e9e2cf", W)]
	for i in 14:
		row.append(pole(around(c, 4.7, i, 14, 196, 0.1), around(c, 6.4, i, 14, 264, 0.1), 0.13, 0.13, "5a4632", W))
	for e: Array in [[90.0, 5.2, 0.62], [200.0, 4.72, 0.5], [330.0, 4.2, 0.5], [450.0, 3.58, 0.44], [560.0, 3.22, 0.4], [650.0, 2.92, 0.36]]:
		for a: float in [0.12, 0.8, 1.46]:
			row += [_plate(8, 6, a, e[1] + 0.02, 0.1, e[2] * 0.6 + 0.12, e[0] - 5, e[0] + e[2] * 74 + 5, "f2ead8", O), _plate(8, 6, a, e[1] + 0.07, 0.1, e[2] * 0.6, e[0], e[0] + e[2] * 74, "ffdc92" if int(e[0]) % 3 == 0 else "2c3a42", X if int(e[0]) % 3 == 0 else G)]
	for j in 5:                                   # 흰 몸통의 널
		row.append(cz(8, 6, lerpf(3.72, 2.84, j / 5.0) + 0.04, 440 + j * 54, 443 + j * 54, "b9b09a", O))
	row += [b(7.1, 11.0, 8.9, 11.75, 14, 112, "f2ead8", O), b(7.3, 11.7, 8.7, 11.85, 14, 102, "2f6a4c", W), b(6.9, 10.9, 9.1, 12.2, 110, 120, "5a4632", W)]
	# 돌아가는 머리
	row += [cz(8, 6, 3.0, 716, 730, "3a3028", W), [5.2, 3.0, 10.8, 9.2, 728, 850, "4a4038", RF, 0.0, 0, 0.0, 0.0, 0.86], b(5.3, 3.1, 10.7, 9.05, 726, 742, "6a4c34", W), cv(8, 9.0, 11.6, 778, 0.55, "3a3230", M), cv(8, 11.5, 12.1, 778, 0.9, "c8a04a", M), b(7.2, 9.0, 8.8, 9.12, 752, 800, "2f6a4c", W)]
	# 날개 넷
	var hub := Vector2(8, 778)
	for i in 4:
		var d := Vector2.from_angle(TAU * i / 4.0 + 0.42)
		var side := Vector2(-d.y, d.x)
		var on := func(r: float, s: float, v := 11.85) -> Vector3: return Vector3(hub.x + d.x * r + side.x * s, v, hub.y + (d.y * r + side.y * s) * Z)
		row += [pole(on.call(0.4, 0.0), on.call(10.6, 0.0), 0.26, 0.14, "4a3626", W), pole(on.call(2.2, 1.9), on.call(10.5, 1.55), 0.08, 0.07, "6a4c34", W), pole(on.call(2.2, 0.95), on.call(10.5, 0.8), 0.06, 0.05, "6a4c34", W)]
		for j in 12:
			row.append(pole(on.call(2.2 + j * 0.755, -0.25), on.call(2.2 + j * 0.755, 1.9 - j * 0.03), 0.07, 0.06, "6a4c34", W))
		if i != 2:                                # 날개 하나는 천이 다 뜯겨 나갔어요
			for j in 9:
				row.append(pole(on.call(3.6 if j % 4 == 1 and i == 1 else 2.3, 0.18 + j * 0.2, 11.78), on.call(10.3 if j < 6 or i == 0 else 7.2, 0.17 + j * 0.165, 11.78), 0.115, 0.1, "efe4c8" if j % 3 else "d8caa8", C))
	return row


# ---------------------------------------------------------------- 아이언턴: 멈춘 용광로 1호 (26×14)

func furnace() -> Array:
	var rust := "8a4a2e"
	var dark := "4c3a32"
	var pale := "a8907c"
	var row: Array = [b(0.2, 0.2, 25.8, 13.8, 0, 12, "6e6a62", ST, 0.04)]
	# 굴뚝
	row += [trunk(1.35, 0.9, 10, 1060, 2.4, 2.6, "9a6a54", O), cz(2.4, 2.6, 1.05, 1040, 1066, dark)]
	for i in 3:
		row.append(cz(2.4, 2.6, 1.02 + i * 0.03, 960 - i * 100, 1000 - i * 100, "e6e0d4", O))
	# 둥근 머리의 열풍로 셋
	for i in 3:
		var u := 4.4 + i * 4.5
		var tall := 560.0 - i * 16.0
		row += [cz(u, 8.2, 2.0, 10, tall, [rust, pale, "7a4632"][i], M), ball(u, 8.2, 2.0, tall - 78, tall + 78, [rust, pale, "7a4632"][i], M), cz(u, 8.2, 0.5, tall + 60, tall + 110, dark)]
		for j in 6:
			row.append(cz(u, 8.2, 2.05, 60 + j * 88, 66 + j * 88, dark))
		row += rail(u, 8.2, 2.3, tall - 60, 12, "c8a03a") + [b(u - 0.3, 10.1, u + 0.3, 10.4, 12, tall - 70, "5a4a40"), cv(u, 10.0, 10.5, 110, 0.55, dark)]
	row += [cu(3.4, 17.0, 11.4, 148, 0.75, "7a5444"), cu(3.4, 17.0, 11.6, 60, 0.42, "a08a6a")]
	for i in 4:
		row.append(b(3.6 + i * 4.2, 11.1, 3.9 + i * 4.2, 11.7, 10, 126, dark))
	# 용광로의 몸통: 배가 부르고 위로 갈수록 좁아요
	var f := Vector2(20.0, 7.0)
	row += [cz(f.x, f.y, 3.9, 10, 96, "5a4c44"), cz(f.x, f.y, 3.4, 96, 150, rust), trunk(3.9, 2.35, 150, 560, f.x, f.y, "7c4630", M), cz(f.x, f.y, 2.5, 552, 580, dark), trunk(2.4, 1.6, 578, 680, f.x, f.y, pale, M), cz(f.x, f.y, 1.8, 676, 700, dark)]
	for i in 7:
		row.append(cz(f.x, f.y, lerpf(3.95, 2.45, i / 7.0), 176 + i * 54, 182 + i * 54, "55382c"))
	row += [cv(f.x, 10.6, 11.0, 74, 0.95, "2a201c"), cv(f.x, 10.9, 11.05, 74, 0.6, "ff7a2a", X), b(f.x - 0.75, 11.0, f.x + 0.75, 13.6, 14, 30, "3a2c26", ST, 0.03), b(f.x - 0.4, 11.0, f.x + 0.4, 13.4, 30, 32, "ff7a2a", X)]
	# 둘레의 쇠틀과 발판
	for z: float in [230.0, 380.0, 530.0, 690.0]:
		row += [b(15.9, 11.0, 24.1, 11.4, z, z + 8, "6a5a4e"), b(23.7, 2.9, 24.1, 11.4, z, z + 8, "6a5a4e"), b(15.9, 10.9, 24.2, 12.0, z - 4, z, "8a7a68"), b(23.9, 2.9, 24.8, 12.0, z - 4, z, "8a7a68"), b(15.9, 11.95, 24.8, 12.0, z + 14, z + 17, "c8a03a"), b(24.75, 2.9, 24.8, 12.0, z + 14, z + 17, "c8a03a")]
	for p: Vector2 in [Vector2(16.1, 11.2), Vector2(23.9, 11.2), Vector2(23.9, 3.1)]:
		row.append(b(p.x - 0.24, p.y - 0.24, p.x + 0.24, p.y + 0.24, 10, 800, "5e4c40"))
	for i in 4:
		var z := 10.0 + i * 170.0
		row += [pole(Vector3(16.1, 11.2, z), Vector3(23.9, 11.2, z + 170), 0.11, 0.11, "5e4c40"), pole(Vector3(23.9, 11.2, z), Vector3(23.9, 3.1, z + 170), 0.11, 0.11, "5e4c40")]
	# 꼭대기에서 갈라져 내려오는 굵은 가스관
	row += [pole(Vector3(19.0, 7, 690), Vector3(17.6, 6, 860), 0.55, 0.55, pale), pole(Vector3(21.0, 7, 690), Vector3(22.2, 8, 860), 0.55, 0.55, pale), pole(Vector3(17.6, 6, 860), Vector3(20.0, 7, 960), 0.55, 0.55, pale), pole(Vector3(22.2, 8, 860), Vector3(20.0, 7, 960), 0.55, 0.55, pale), pole(Vector3(20.0, 7, 960), Vector3(14.6, 4.2, 700), 0.62, 0.62, "94765e"),
		cz(14.6, 4.2, 1.5, 300, 640, "94765e"), spike(14.6, 4.2, 1.5, 640, 730, "94765e", M, 0.6), trunk(0.5, 1.5, 190, 300, 14.6, 4.2, "7a5444", M), cz(20.0, 7.0, 0.4, 950, 1010, dark), ball(20, 7, 0.3, 1006, 1024, "ff4a3a", X)]
	for p: Vector2 in [Vector2(13.4, 3.0), Vector2(15.8, 5.4), Vector2(13.4, 5.4)]:
		row.append(b(p.x - 0.12, p.y - 0.12, p.x + 0.12, p.y + 0.12, 10, 310, dark))
	# 광석을 실어 올리던 비탈다리
	for v: float in [12.4, 13.4]:
		row += [pole(Vector3(9.0, v, 16), Vector3(20.6, v - 3.6, 770), 0.17, 0.17, "6e4a38"), pole(Vector3(9.0, v, 62), Vector3(20.6, v - 3.6, 816), 0.1, 0.1, "6e4a38")]
	for i in 15:
		var t := (i + 0.5) / 15.0
		var p := Vector3(9.0, 12.4, 16).lerp(Vector3(20.6, 8.8, 770), t)
		row += [pole(p, p + Vector3(0, 1, 0), 0.09, 0.09, "6e4a38"), pole(p + Vector3(0, 1, 0), p + Vector3(0.38, 0.9, 70), 0.07, 0.07, "6e4a38")]
	var car := Vector3(9.0, 12.4, 16).lerp(Vector3(20.6, 8.8, 770), 0.62)
	return row + [b(car.x - 0.7, car.y + 0.05, car.x + 0.7, car.y + 0.95, car.z + 6, car.z + 60, "c8a03a"), b(18.6, 7.6, 21.6, 10.4, 770, 850, "7a5c48", M, 0.03), [18.3, 7.3, 21.9, 10.7, 850, 884, dark, M, 0.0, 0, 0.0, 0.0, 0.9]]


# ---------------------------------------------------------------- 레드필드: 하늘 동전 대관람차 (38×8)

func wheel() -> Array:
	var c := Vector2(19, 4)
	var z := 800.0
	var r := 16.6
	var row: Array = [b(4.0, 0.3, 34.0, 7.7, 0, 20, "2c2834", ST, 0.05), b(4.4, 7.66, 33.6, 7.74, 6, 11, "ff4aa0", X), b(33.96, 0.7, 34.04, 7.3, 6, 11, "ff4aa0", X), b(13.0, 1.4, 25.0, 6.6, 20, 58, "3a3444", O, 0.03), b(13.2, 6.58, 24.8, 6.64, 46, 52, "4ad8f0", X)]
	for v: float in [0.9, 7.1]:                   # 다리
		for s: float in [-1.0, 1.0]:
			row += [pole(Vector3(c.x + s * 10.5, v, 18), Vector3(c.x + s * 0.7, v, z), 0.52, 0.36, "e6e2ee", O), pole(Vector3(c.x + s * 7.4, v, 226), Vector3(c.x - s * 0.1, v, 226), 0.2, 0.2, "c8c2d4", O)]
			if v > 4.0:
				row.append(pole(Vector3(c.x + s * 10.35, v + 0.5, 30), Vector3(c.x + s * 0.8, v + 0.36, z - 20), 0.1, 0.1, "ff5ab0", X))
	row += [cv(c.x, 0.5, 7.7, z, 1.15, "d8b04a"), cv(c.x, 7.6, 7.95, z, 1.7, "3a3444", O), cv(c.x, 7.9, 8.0, z, 1.35, "ffd24a", X)]
	for v: float in [2.0, 6.0]:                   # 두 겹의 테
		row += [ring(c.x, v, z, r, 0.17, "e6e2ee", O), ring(c.x, v, z, r * 0.88, 0.1, "c8c2d4", O)]
	row += [ring(c.x, 6.24, z, r - 0.1, 0.09, "ff4aa0", X), ring(c.x, 6.2, z, r * 0.88, 0.09, "4ad8f0", X), ring(c.x, 6.2, z, r * 0.55, 0.08, "ffd24a", X)]
	var cols: Array[String] = ["e8386a", "f0b030", "38b0d8", "8a4ad0", "4ac88a", "f07030"]
	for i in 24:
		var d := Vector2.from_angle(TAU * i / 24.0 + 0.06)
		for v: float in [2.0, 6.0]:
			row.append(pole(Vector3(c.x + d.x * 1.2, v + (0.9 if v < 4.0 else -0.4), z + d.y * 1.2 * Z), Vector3(c.x + d.x * r, v, z + d.y * r * Z), 0.075, 0.075, "d8d2e4", O))
		row.append(pole(Vector3(c.x + d.x * r, 1.9, z + d.y * r * Z), Vector3(c.x + d.x * r, 6.1, z + d.y * r * Z), 0.16, 0.16, "e6e2ee", O))
		row.append(ball(c.x + d.x * r * 0.72, 6.2, 0.2, z + d.y * r * 0.72 * Z - 8, z + d.y * r * 0.72 * Z + 8, ["ffe08a", "ff8ad0", "8ae8ff"][i % 3], X))
		var at := Vector2(c.x + d.x * r, z + d.y * r * Z - 48)      # 칸은 늘 똑바로 매달려요
		row += [cz(at.x, 4.0, 1.22, at.y - 42, at.y - 14, cols[i % 6], O), cz(at.x, 4.0, 1.08, at.y - 14, at.y + 14, "ffe8b0" if i % 5 else "26303a", X if i % 5 else G), ball(at.x, 4.0, 1.24, at.y - 14, at.y + 40, cols[i % 6], O), cz(at.x, 4.0, 1.27, at.y + 10, at.y + 15, SNOWY, O)]
	return row


# ---------------------------------------------------------------- 메이플턴: 별지기 천문대의 돔 (22×22)

func stargazer() -> Array:
	var c := Vector2(11, 11)
	var stone := "d8cdb4"
	var row: Array = [cz(11, 11, 10.8, 0, 14, STONE2, ST), cz(11, 11, 10.3, 14, 26, STONE, ST), cz(11, 11, 9.1, 26, 236, stone, ST), cz(11, 11, 9.9, 226, 246, "efe6d0", O), cz(11, 11, 9.3, 246, 268, "efe6d0", O), cz(11, 11, 9.5, 26, 40, "b8ab8e", ST)] + columns(11, 11, 9.5, 26, 26, 228, "f2ead6", 0.34)
	for i in 13:                                  # 기둥 사이의 창
		var a := TAU * (i * 2.0 + 0.5) / 26.0 + 0.2
		row += [_plate(11, 11, a, 9.08, 0.1, 0.55, 70, 186, "2c4048", G), _plate(11, 11, a, 9.1, 0.12, 0.62, 186, 194, "efe6d0", O)]
	# 돔: 살이 촘촘한 은빛 지붕에 세로로 열린 틈
	row += [cz(11, 11, 9.15, 266, 292, "8a9498"), ball(11, 11, 9.1, 292 - 9.1 * Z, 292 + 9.1 * Z, "c8d2d6", M)]
	for i in 16:
		var a := TAU * i / 16.0 + 0.1
		for j in 6:
			var q0 := j * 0.24
			var q1 := (j + 1) * 0.24
			row.append(pole(Vector3(11 + cos(a) * cos(q0) * 9.17, 11 + sin(a) * cos(q0) * 9.17, 292 + sin(q0) * 9.17 * Z), Vector3(11 + cos(a) * cos(q1) * 9.17, 11 + sin(a) * cos(q1) * 9.17, 292 + sin(q1) * 9.17 * Z), 0.09, 0.09, "9aa6ac"))
	var w := 1.22
	var dir := Vector2.from_angle(w)
	var cross := Vector2(-dir.y, dir.x)
	for s: float in [-1.0, 1.0]:                  # 틈의 양쪽 문틀
		for j in 7:
			var q0 := 0.12 + j * 0.2
			var q1 := 0.12 + (j + 1) * 0.2
			var a0 := dir * cos(q0) * 9.2 + cross * s * 1.75
			var a1 := dir * cos(q1) * 9.2 + cross * s * 1.75
			row.append(pole(Vector3(11 + a0.x, 11 + a0.y, 292 + sin(q0) * 9.2 * Z), Vector3(11 + a1.x, 11 + a1.y, 292 + sin(q1) * 9.2 * Z), 0.26, 0.26, "eef2f2", O))
	for j in 30:                                  # 틈 안의 어둠
		var q := 0.14 + j * 0.046
		var p := dir * cos(q) * 9.02
		row.append(pole(Vector3(11 + p.x - cross.x * 1.6, 11 + p.y - cross.y * 1.6, 292 + sin(q) * 9.02 * Z), Vector3(11 + p.x + cross.x * 1.6, 11 + p.y + cross.y * 1.6, 292 + sin(q) * 9.02 * Z), 0.3, 0.3, "171b22", O))
	# 틈으로 내민 큰 망원경
	var from := Vector3(11 + dir.x * 5.0, 11 + dir.y * 5.0, 292 + 5.0 * Z)
	var to := Vector3(11 + dir.x * 9.6, 11 + dir.y * 9.6, 292 + 12.4 * Z)
	row += [pole(from, to, 1.05, 1.2, "e8e2d0", O), pole(from.lerp(to, 0.94), from.lerp(to, 1.02), 1.36, 1.36, "c89a3a"), pole(from.lerp(to, 1.0), from.lerp(to, 1.045), 1.05, 1.05, "28485e", G), pole(from.lerp(to, 0.62), from.lerp(to, 0.66), 1.26, 1.26, "c89a3a"), pole(from + Vector3(0.9, -0.9, 60), to + Vector3(0.9, -0.9, 10), 0.24, 0.24, "3a3f44")]
	# 들어가는 문
	return row + [b(9.0, 19.4, 13.0, 21.6, 14, 150, "efe6d0", ST, 0.03), [8.7, 19.2, 13.3, 21.9, 150, 206, "8a4632", RF, 0.0, 0, 0.0, 0.0, 1.0], b(10.1, 21.55, 11.9, 21.7, 16, 118, "4a3020", W), cv(11, 21.6, 21.72, 166, 0.42, "ffe6a0", X), cz(11, 11, 0.12, 640, 740, "c89a3a"), ball(11, 11, 0.34, 734, 760, "e8c050")]


# ---------------------------------------------------------------- 포그헤이븐: 안개 절벽 등대 (18×18)

func beacon() -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = 91
	var c := Vector2(9, 9)
	var row: Array = []
	for i in 34:                                  # 바위 언덕
		var a := rng.randf() * TAU
		var r := sqrt(rng.randf()) * 7.0
		var s := rng.randf_range(1.2, 2.1)
		var h := (1.0 - r / 8.6) * 150.0
		row.append([c.x + cos(a) * r - s, c.y + sin(a) * r - s, c.x + cos(a) * r + s, c.y + sin(a) * r + s, h - s * 34, h + s * 26, ["5f676a", "6e7678", "4f585c"][i % 3], BD, 0.4, 0, 0.0, 0.0, 0.0, rng.randf() * 1.5])
	row += [cz(9, 9, 6.0, 60, 170, "6a7274", BD), cz(9, 9, 5.4, 168, 186, "d8d8d0", ST)]
	var wide := func(z: float) -> float: return 2.6 + 1.9 * pow(1.0 - (z - 180.0) / 960.0, 1.7)
	for i in 10:                                  # 빨강과 하양의 띠, 허리가 살짝 휘었어요
		var z := 184.0 + i * 95.0
		row.append(trunk(wide.call(z), wide.call(z + 95.0), z, z + 96, 9, 9, REDDY if i % 2 else SNOWY, O))
	for i in 9:                                   # 몸통을 감고 오르는 창
		var z := 230.0 + i * 100.0
		var a := 0.2 + fposmod(i * 0.45, 1.3)
		var r: float = wide.call(z + 25.0)
		row += [_plate(9, 9, a, r - 0.03, 0.14, 0.5, z - 5, z + 50, "3a4448", O), _plate(9, 9, a, r + 0.03, 0.14, 0.36, z, z + 44, "ffe0a0", X)]
	row += [b(7.6, 12.6, 10.4, 14.4, 150, 272, SNOWY, O, 0.03), [7.3, 12.4, 10.7, 14.7, 272, 316, REDDY, RF, 0.0, 0, 0.0, 0.0, 1.0], b(8.3, 14.36, 9.7, 14.5, 156, 244, "2f4a5a", W)]
	# 두 층의 난간과 등실
	for i in 4:
		row.append(cz(9, 9, 2.7 + i * 0.42, 1112 + i * 9, 1122 + i * 9, "3a4448", O))
	row += [cz(9, 9, 4.3, 1146, 1158, SNOWY, O)] + rail(9, 9, 4.2, 1172, 24, SNOWY) + [cz(9, 9, 4.24, 1184, 1189, SNOWY, O), cz(9, 9, 2.6, 1158, 1214, REDDY, O), cz(9, 9, 3.3, 1212, 1222, "3a4448", O)] + rail(9, 9, 3.2, 1234, 18, SNOWY)
	row += [cz(9, 9, 2.3, 1222, 1360, "cfe4e6", G), cz(9, 9, 1.35, 1236, 1350, "fff0a8", X), cz(9, 9, 1.75, 1284, 1300, "fffbe0", X), cz(9, 9, 2.75, 1354, 1368, "3a4448", O)]
	for i in 12:
		var p := around(c, 2.34, i, 12, 0)
		row.append(cz(p.x, p.y, 0.08, 1222, 1356, "3a4448"))
	for i in 5:                                   # 비늘처럼 겹친 지붕
		row.append(spike(9, 9, 2.75 - i * 0.48, 1366 + i * 22, 1412 + i * 22, REDDY if i % 2 else "a83024", O, 0.62))
	row += [ball(9, 9, 0.5, 1470, 1508, "c89a4a"), cz(9, 9, 0.08, 1500, 1590, "3a4448"), pole(Vector3(8.0, 10.0, 1548), Vector3(10.0, 8.0, 1548), 0.08, 0.08, "c89a4a")]
	return row


# ---------------------------------------------------------------- 스톤크릭: 오페라 극장 앞의 황금 하프 (8×5)

func lyre() -> Array:
	var g := "e0b040"
	var row: Array = [b(0.4, 0.4, 7.6, 4.6, 0, 16, STONE2, ST, 0.06), b(1.0, 0.8, 7.0, 4.2, 16, 74, "8a3040", ST, 0.05), b(0.8, 0.6, 7.2, 4.4, 74, 86, "e6d8b4", ST, 0.05), b(1.6, 4.18, 6.4, 4.26, 34, 60, g, M), cz(4, 2.5, 1.2, 86, 104, g)]
	for s: float in [-1.0, 1.0]:                  # 두 팔이 벌어졌다 오므라들고 끝이 말려요
		var pts: Array[Vector2] = [Vector2(0.3, 104), Vector2(1.7, 140), Vector2(2.35, 205), Vector2(2.0, 280), Vector2(1.5, 340), Vector2(1.75, 398), Vector2(2.45, 414), Vector2(2.75, 384), Vector2(2.4, 366)]
		var last := pts[0]
		for i in 8:
			for j in range(1, 5):
				var p := pts[i].cubic_interpolate(pts[i + 1], pts[maxi(0, i - 1)], pts[mini(8, i + 2)], j / 4.0)
				var t := 0.36 - (i + j / 4.0) * 0.024
				row.append(pole(Vector3(4 + s * last.x, 2.5, last.y), Vector3(4 + s * p.x, 2.5, p.y), t + 0.006, t, g))
				last = p
	row.append(pole(Vector3(2.3, 2.5, 342), Vector3(5.7, 2.5, 342), 0.2, 0.2, "f0c860"))
	for i in 7:
		row.append(pole(Vector3(3.1 + i * 0.3, 2.5, 108), Vector3(2.95 + i * 0.35, 2.5, 342), 0.045, 0.045, "fff2c8"))
	return row + [ball(4, 2.5, 0.42, 342, 376, "f0c860")]


# ---------------------------------------------------------------- 샌디코브: 조가비 음악당 (22×14)

## 뒤쪽 한 점에서 부챗살로 펼쳐진 조개껍데기가 무대를 덮어요. 입은 +v 쪽
func scallop() -> Array:
	var row: Array = [cz(11, 7, 6.9, 0, 10, "d8c8a8", ST), b(1.0, 3.0, 21.0, 11.4, 0, 26, "e8dcc4", ST, 0.03), b(1.4, 3.2, 20.6, 11.0, 26, 32, "b98a5a", W), b(1.0, 11.36, 21.0, 11.46, 14, 19, "ffd9a0", X), b(7.0, 11.4, 15.0, 12.4, 0, 13, "e8dcc4", ST, 0.02), b(7.0, 12.4, 15.0, 13.4, 0, 6, "e8dcc4", ST, 0.02)]
	var back := Vector3(11, 1.6, 40)
	for i in 15:
		var a := PI * i / 14.0
		var pink := Color("f4a8a0").lerp(Color("fbeee0"), 0.0 if i % 2 else 0.85).to_html(false)
		var m := Vector3(11 + cos(a) * 6.6, 4.2, 40 + sin(a) * 7.6 * Z)
		var f := Vector3(11 + cos(a) * 9.4, 9.6, 40 + sin(a) * 11.6 * Z)
		row += [pole(back, m, 0.7, 1.0, pink, O), pole(m, f, 1.0, 1.25, pink, O), ball(f.x, f.y + 0.9, 0.2, f.z - 8, f.z + 8, "fff0c0", X)]
	row += [ball(11, 1.8, 1.9, 0, 120, "e89a90", O), cz(4.4, 9.0, 0.9, 32, 66, "2c2a30"), cz(17.6, 9.0, 0.9, 32, 66, "2c2a30"), ball(11, 8.6, 0.8, 32, 80, "fdf6ee", O)]
	return row


# ---------------------------------------------------------------- 웨스트엔드: 거대한 장화 (13×9)

## 앞코는 +u 쪽, 문은 뒷굽의 +v 쪽. 안에 여관이 있던 장화예요
func big_boot() -> Array:
	var hide := "8a4a26"
	var dark := "4a2616"
	var row: Array = [b(0.6, 1.4, 12.6, 7.6, 0, 6, "8c7a62", ST, 0.02), b(1.2, 2.2, 5.0, 6.8, 6, 58, dark, W, 0.06), b(4.6, 2.3, 12.0, 6.7, 6, 24, dark, W, 0.3)]
	row += [[Vector3(3.4, 4.5, 150), Vector3(3.2, 4.5, 440), 2.35, 2.75, hide, C, 0.7], cz(3.2, 4.5, 2.78, 430, 560, hide, C), [Vector3(3.6, 4.5, 120), Vector3(9.8, 4.5, 80), 2.25, 1.75, hide, C, 0.7], [Vector3(8.6, 4.5, 80), Vector3(10.6, 4.5, 70), 1.75, 1.35, "a05a30", C, 0.5]]
	row += [cz(3.2, 4.5, 2.95, 552, 574, "c8904a", C), cz(3.2, 4.5, 2.6, 574, 576, "1c1410", O), pole(Vector3(3.2, 7.3, 500), Vector3(3.2, 7.4, 640), 0.32, 0.32, "c8904a", C), pole(Vector3(3.2, 1.7, 500), Vector3(3.2, 1.6, 640), 0.32, 0.32, "c8904a", C)]
	for side: float in [1.0]:                     # 옆면의 누빈 무늬: 별과 물결
		for j in 3:
			var last := Vector3.ZERO
			for i in 9:
				var a := lerpf(0.15, 2.3, i / 8.0)
				var r := 2.62 + j * 0.1
				var p := Vector3(3.3 + cos(a) * r, 4.5 + sin(a) * r, 300 + j * 80 + (34.0 if i % 2 else 0.0))
				if i > 0:
					row.append(pole(last, p, 0.1, 0.1, "e8c078", C))
				last = p
	for e: Array in [[0.55, 210.0], [1.45, 210.0], [2.2, 250.0], [0.7, 480.0], [1.6, 480.0]]:      # 등불 켜진 창
		row += [_plate(3.35, 4.5, e[0], 2.42 if e[1] < 300.0 else 2.78, 0.16, 0.42, e[1], e[1] + 44, "ffd890", X), _plate(3.35, 4.5, e[0], 2.4 if e[1] < 300.0 else 2.76, 0.14, 0.54, e[1] - 6, e[1] + 50, "3a2214", W)]
	row += [b(2.2, 6.74, 3.8, 6.98, 6, 92, "3a2214", W), b(2.4, 6.92, 3.6, 7.04, 8, 84, "2f6a5a", W), b(1.8, 6.8, 4.2, 7.9, 96, 102, "c23a2c", W), b(1.9, 7.7, 2.0, 7.8, 6, 96, dark, W), b(4.0, 7.7, 4.1, 7.8, 6, 96, dark, W)]
	# 박차: 뒤꿈치의 별 바퀴
	row += [pole(Vector3(1.3, 4.5, 110), Vector3(0.6, 6.9, 100), 0.16, 0.16, "e0b040"), ring(1.0, 7.0, 100, 0.9, 0.12, "e0b040")]
	for i in 8:
		var d := Vector2.from_angle(TAU * i / 8.0)
		row.append(pole(Vector3(1.0, 7.0, 100), Vector3(1.0 + d.x * 1.3, 7.0, 100 + d.y * 1.3 * Z), 0.12, 0.05, "e0b040"))
	return row


# ---------------------------------------------------------------- 레이크뷰: 물에 뜬 큰 백조 (10×7)

func swan() -> Array:
	var w := "f6f7f4"
	var row: Array = [[1.6, 1.2, 8.2, 5.8, 4, 130, w, O, 0.0, 3.4], [0.4, 2.2, 3.4, 4.8, 60, 170, w, O, 0.0, 3.4]]
	for s: float in [-1.0, 1.0]:                  # 접은 날개
		for i in 5:
			row.append(pole(Vector3(6.6 - i * 0.2, 3.5 + s * 1.7, 110 + i * 6), Vector3(1.9 - i * 0.2, 3.5 + s * (1.9 - i * 0.16), 120 + i * 26), 0.62, 0.22, "ffffff" if i % 2 else "e6eae8", O))
	var pts := [Vector3(7.4, 3.5, 90), Vector3(8.6, 3.5, 150), Vector3(8.3, 3.5, 230), Vector3(7.5, 3.5, 300), Vector3(7.6, 3.5, 362), Vector3(8.4, 3.5, 380), Vector3(9.0, 3.5, 356)]
	for i in 6:
		row.append([pts[i], pts[i + 1], 0.78 - i * 0.06, 0.72 - i * 0.05, w, O, 0.4])
	row += [ball(8.9, 3.5, 0.62, 338, 388, w, O), pole(Vector3(9.3, 3.5, 356), Vector3(9.95, 3.5, 330), 0.26, 0.1, "f08a2a", O), ball(9.3, 3.5, 0.3, 356, 378, "1c1c1e", O), ball(9.0, 4.0, 0.12, 362, 372, "0e0e10", G)]
	row += [cz(5.6, 3.5, 1.5, 126, 150, "c23a4a", C), b(4.6, 2.6, 5.0, 4.4, 150, 186, "c23a4a", C, 0.05)]      # 등에 놓인 의자
	for i in 6:                                   # 목에 건 꼬마전구
		var a := TAU * i / 6.0
		row.append(ball(8.45 + cos(a) * 0.8, 3.5 + sin(a) * 0.8, 0.13, 200, 210, "ffe08a", X))
	return row


# ---------------------------------------------------------------- 올드밀: 큰 물레방아 (18×6)

func water_wheel() -> Array:
	var oak := "6e4a2c"
	var c := Vector2(8, 3)
	var z := 330.0
	var r := 7.4
	var row: Array = [b(0.2, 0.1, 17.8, 5.9, 0, 8, "8c867a", ST, 0.02), b(1.0, 1.0, 15.4, 5.0, 8, 12, "4a8aa0", G)]
	for v: Array in [[0.1, 0.9], [5.1, 5.9]]:     # 굴대를 받치는 돌기둥
		for i in 5:
			row.append(b(6.2 + i * 0.16, v[0], 9.8 - i * 0.16, v[1], 8 + i * 58, 68 + i * 58, "a39e92", WALLS, 0.03))
		row.append(b(6.9, v[0], 9.1, v[1], 296, 366, "8c867a", ST, 0.05))
	row += [cv(c.x, 0.0, 6.0, z, 0.55, "3c4043"), cv(c.x, 1.1, 4.9, z, 1.1, oak, W), cv(c.x, 5.9, 6.0, z, 0.9, "c8a050")]
	for v: float in [1.35, 4.65]:
		row += [ring(c.x, v, z, r, 0.26, oak, W), ring(c.x, v, z, r * 0.86, 0.18, "5a3a22", W)]
		for i in 12:
			var d := Vector2.from_angle(TAU * i / 12.0)
			row.append(pole(Vector3(c.x + d.x, v, z + d.y * Z), Vector3(c.x + d.x * r, v, z + d.y * r * Z), 0.2, 0.17, "80583a", W))
	for i in 30:                                  # 물받이 판
		var d := Vector2.from_angle(TAU * i / 30.0)
		var e := Vector2.from_angle(TAU * i / 30.0 + 0.1)
		for k: float in [0.88, 0.95, 1.02]:
			row.append(pole(Vector3(c.x + e.x * r * k, 1.4, z + e.y * r * k * Z), Vector3(c.x + e.x * r * k, 4.6, z + e.y * r * k * Z), 0.2, 0.2, "8a6440" if i % 5 else "5a7a4a", W))
		if i % 2:
			row.append(ball(c.x + d.x * r * 1.02, 4.8, 0.14, z + d.y * r * 1.02 * Z - 5, z + d.y * r * 1.02 * Z + 5, "3a3e40"))
	# 물을 위로 나르던 홈통과 다리
	row += [b(8.6, 1.5, 17.9, 4.5, 640, 648, oak, W), b(8.6, 1.4, 17.9, 1.6, 640, 674, "80583a", W), b(8.6, 4.4, 17.9, 4.6, 640, 674, "80583a", W), b(8.8, 1.6, 17.8, 4.4, 648, 662, "5aa0b4", G)]
	for u: float in [12.4, 17.0]:
		if u > 16.0:
			row += [pole(Vector3(u, 1.7, 8), Vector3(u, 1.7, 640), 0.26, 0.22, oak, W), pole(Vector3(u, 4.3, 8), Vector3(u, 4.3, 640), 0.26, 0.22, oak, W), pole(Vector3(u, 1.7, 60), Vector3(u, 4.3, 330), 0.12, 0.12, oak, W), pole(Vector3(u, 4.3, 340), Vector3(u, 1.7, 610), 0.12, 0.12, oak, W)]
	for i in 7:                                   # 흘러내리는 물
		row.append(pole(Vector3(8.8, 1.8 + i * 0.4, 652), Vector3(14.9 - i * 0.05 - 6.0, 1.8 + i * 0.4, 610), 0.16, 0.12, "a8dce8", G))
	return row


# ---------------------------------------------------------------- 브라이어: 곡물 탑 (22×11)

func silos() -> Array:
	var row: Array = [b(0.2, 0.2, 21.8, 10.8, 0, 10, "9a958a", ST, 0.02)]
	for i in 4:                                   # 두 줄로 선 여덟 통
		for j in 2:
			var u := 2.6 + i * 3.9
			var v := 2.7 + j * 4.2
			var col: String = ["e6dcc6", "dccfb4"][(i + j) % 2]
			row += [cz(u, v, 2.02, 10, 640, col, O), cz(u, v, 2.08, 10, 40, "b8ae98", ST), spike(u, v, 2.05, 640, 690, "b8bfc2", M, 0.7)]
			for k in 5:
				row.append(cz(u, v, 2.04, 130 + k * 110, 134 + k * 110, "c4b898", O))
			if j == 1:                            # 통마다 그린 밀 이삭
				row.append(pole(Vector3(u, v + 2.0, 170), Vector3(u, v + 2.0, 460), 0.1, 0.1, "c88a1e", O))
				for k in 7:
					for s: float in [-1.0, 1.0]:
						row.append(pole(Vector3(u, v + 2.0, 330 + k * 26), Vector3(u + s * 0.55, v + 1.93, 356 + k * 26), 0.13, 0.2, "e8a828", O))
	# 끝의 승강 탑과 꼭대기를 잇는 통로
	row += [b(16.6, 1.4, 21.4, 9.0, 10, 880, "e6dcc6", O, 0.03), [16.3, 1.0, 21.7, 9.4, 880, 960, "a83a30", RF, 0.0, 0, 0.0, 0.0, 1.0], b(1.0, 3.6, 16.8, 6.4, 690, 760, "a83a30", M, 0.02), [0.8, 3.3, 16.8, 6.7, 760, 790, "8a9094", M, 0.0, 0, 0.0, 0.0, 1.0]]
	for i in 7:
		row.append(b(2.0 + i * 2.1, 6.38, 2.9 + i * 2.1, 6.46, 712, 738, "ffe2a0" if i % 3 else "2a3438", X if i % 3 else G))
	for k in 7:
		for u: float in [17.6, 19.8]:
			row.append(b(u, 8.98, u + 0.8, 9.06, 120 + k * 104, 168 + k * 104, "ffe2a0" if (k + int(u)) % 3 == 0 else "2f3c42", X if (k + int(u)) % 3 == 0 else G))
		row.append(b(21.38, 4.4, 21.46, 6.0, 120 + k * 104, 168 + k * 104, "2f3c42", G))
	row += [b(18.0, 8.96, 20.0, 9.1, 10, 96, "a83a30", W), b(16.4, 9.0, 21.6, 10.7, 100, 106, "8a9094"), pole(Vector3(19.0, 5.2, 950), Vector3(19.0, 5.2, 1040), 0.08, 0.05, "d0d4d6"), ball(19, 5.2, 0.2, 1036, 1052, "ff4a3a", X)]
	return row


# ---------------------------------------------------------------- 콜드워터: 하얀 돌의 층층 온천 (22×16)

func terraces() -> Array:
	var row: Array = []
	var r := RandomNumberGenerator.new()
	r.seed = 77
	for lv in 7:                                  # 뒤에서 앞으로 한 층씩 낮아져요
		var z := 360.0 - lv * 52.0
		var v := 3.0 + lv * 1.62
		var n := 3 + lv / 2 + (1 if lv > 3 else 0)
		for i in n:
			var u := lerpf(3.4 + maxf(0.0, 3.0 - lv), 18.6 - maxf(0.0, 3.0 - lv), i / float(n - 1)) + r.randf_range(-0.4, 0.4)
			var q := r.randf_range(2.0, 2.7) - absf(u - 11.0) * 0.03
			var vv := v + r.randf_range(-0.3, 0.3) - absf(u - 11.0) * 0.12
			vv = clampf(vv, q + 0.1, 15.9 - q)
			row += [[u - q, vv - q, u + q, vv + q, 0, z, ["f2efe6", "e8e2d2", "f6f3ec"][i % 3], O, 0.01, 2, -0.0], cz(u, vv, q - 0.24, z - 2, z + 2, ["74c8d0", "5ab8c8", "8ad4d4"][(i + lv) % 3], G), ]
			for k in 7:                           # 물이 넘치며 굳은 하얀 고드름
				var a := r.randf_range(-0.5, 2.1)
				var h := r.randf_range(16, 44)
				row.append(pole(Vector3(u + cos(a) * q, vv + sin(a) * q, z - 2), Vector3(u + cos(a) * (q + 0.1), vv + sin(a) * (q + 0.1), z - h), 0.24, 0.08, "ffffff", O))
	for i in 14:                                  # 물이 솟는 뒤쪽의 바위
		var u := r.randf_range(7.0, 15.0)
		var h := 400.0 + 60.0 * (1.0 - absf(u - 11.0) / 4.0) - r.randf() * 26.0
		var e := r.randf_range(0.7, 1.2)
		row.append(b(u - e, maxf(0.1, 1.5 - e), u + e, 1.7 + e * 0.8, 200, h, ["b8b0a0", "a8a090", "c4bcac"][i % 3], O, 0.35) + [0.0, 0.0, 0.0, r.randf_range(-0.12, 0.12)])
	return row + [pole(Vector3(11, 2.0, 446), Vector3(11, 3.2, 430), 0.5, 0.6, "a8e4ea", G), pole(Vector3(11, 3.2, 430), Vector3(11, 4.0, 364), 0.6, 0.8, "c4f0f4", G)]


# ---------------------------------------------------------------- 하츠빌: 사랑의 종탑 (9×9)

func love_bell() -> Array:
	var w := "f6efe2"
	var red := "d83a4a"
	var row: Array = [cz(4.5, 4.5, 4.4, 0, 10, "d8cdb8", ST), cz(4.5, 4.5, 3.8, 10, 20, "e8dcc8", ST), cz(4.5, 4.5, 3.2, 20, 30, "f0e6d4", ST), b(2.5, 2.5, 6.5, 6.5, 30, 560, w, O, 0.05), b(2.3, 2.3, 6.7, 6.7, 30, 70, "d8c8ac", ST, 0.03)]
	for k in 5:
		row.append(b(2.35, 2.35, 6.65, 6.65, 156 + k * 98, 166 + k * 98, "e0b8a0", O, 0.03))
		for side in 2:                            # 하트 모양 창
			for s: float in [-0.2, 0.2]:
				row.append(cv(4.5 + s, 6.4, 6.58, 122 + k * 98, 0.27, "ffb0a0", X) if side == 0 else cu(6.4, 6.58, 4.5 + s, 122 + k * 98, 0.27, "ffb0a0", X))
			row.append(pole(Vector3(4.5, 6.5, 118 + k * 98), Vector3(4.5, 6.5, 104 + k * 98), 0.3, 0.05, "ffb0a0", X) if side == 0 else pole(Vector3(6.5, 4.5, 118 + k * 98), Vector3(6.5, 4.5, 104 + k * 98), 0.3, 0.05, "ffb0a0", X))
	row += [b(2.0, 2.0, 7.0, 7.0, 560, 578, "efe0c4", O, 0.04), b(2.0, 2.0, 7.0, 7.0, 752, 772, "efe0c4", O, 0.04)]
	for u: float in [2.5, 6.5]:
		for v: float in [2.5, 6.5]:
			row += [cz(u, v, 0.36, 578, 752, w, O), ball(u, v, 0.34, 772, 806, red, O)]
	# 황금 종
	row += [cz(4.5, 4.5, 1.7, 596, 606, "d8a030"), trunk(1.6, 0.95, 606, 690, 4.5, 4.5, "f0c040", M), ball(4.5, 4.5, 0.98, 660, 722, "f0c040"), cz(4.5, 4.5, 0.16, 716, 756, "6a4a2a"), ball(4.5, 4.5, 0.4, 582, 604, "8a5a20")]
	# 꼭대기의 커다란 하트
	row += [spike(4.5, 4.5, 2.6, 772, 850, red, RF, 0.7)]
	for s: float in [-1.0, 1.0]:
		row.append(cv(4.5 + s * 1.06, 3.9, 5.1, 1000, 1.4, "e8304a", O))
	for i in 20:                                  # 아래로 갈수록 좁아지는 하트의 배
		var t := i / 19.0
		var half := 2.44 * pow(1.0 - t, 0.72) * (1.0 if t > 0.12 else 0.985) + 0.05
		row.append(b(4.5 - half, 3.9, 4.5 + half, 5.1, 988 - t * 118 - 8, 990 - t * 118, "e8304a", O, 0.03))
	row.append(cz(4.5, 4.5, 0.3, 836, 874, "f0c040"))
	return row + [b(3.7, 6.46, 5.3, 6.7, 30, 116, "e8dcc8", ST), b(3.9, 6.64, 5.1, 6.76, 30, 104, "8a2a34", W)]


# ---------------------------------------------------------------- 폭스런: 하늘을 듣는 큰 접시 (22×22)

func dish() -> Array:
	var white := "eef0ee"
	var row: Array = [cz(11, 11, 9.4, 0, 10, "a8a49a", ST), cz(11, 11, 8.4, 10, 16, "6a6e70"), cz(11, 11, 4.0, 16, 150, "dcd8cc", O), cz(11, 11, 4.3, 142, 156, "b0503a", O), b(9.9, 14.6, 12.1, 15.4, 16, 100, "c8c2b4", ST), b(10.2, 15.3, 11.8, 15.46, 16, 90, "3a5a6a", W)]
	for i in 9:
		row.append(_plate(11, 11, 0.12 + i * 0.36 - 0.6, 3.98, 0.08, 0.42, 66, 112, "ffe2a0" if i % 3 else "2c3a42", X if i % 3 else G))
	var dir := Vector3(0.5, 0.42, 0.0)
	dir.z = sqrt(1.0 - dir.length_squared())
	var side := Vector3(-dir.y, dir.x, 0).normalized()
	var up := dir.cross(side).normalized()
	var at := Vector3(11, 11, 12.6)               # 접시의 밑바닥 (칸으로 잰 높이)
	var real := func(p: Vector3) -> Vector3: return Vector3(p.x, p.y, p.z * Z)
	for s: float in [-1.0, 1.0]:                  # 접시를 든 팔
		var hip: Vector3 = Vector3(11, 11, 11.6) + side * s * 3.4
		for t: float in [-1.0, 1.0]:
			row.append(pole(real.call(Vector3(11, 11, 3.8) + side * s * 3.2 + Vector3(-side.y, side.x, 0) * t * 2.6), real.call(hip), 0.42, 0.34, "c8ccca", O))
		row += [pole(real.call(hip - side * s * 0.8), real.call(hip + side * s * 0.7), 1.1, 1.1, "8a9296"), pole(real.call(hip), real.call(at - dir * 0.6), 0.5, 0.5, "a8aeb0")]
	row += [pole(real.call(at - dir * 4.6), real.call(at), 1.5, 2.2, "b8bec0", O), pole(real.call(at - dir * 5.6), real.call(at - dir * 4.2), 1.9, 1.9, "b0503a", O)]
	var n := 40
	for i in n:                                   # 살을 겹쳐 만든 오목한 접시
		var a := TAU * i / n
		var out := side * cos(a) + up * sin(a)
		var p1 := at + out * 4.6 + dir * 0.75
		var p2 := at + out * 9.0 + dir * 2.9
		var tone := white if i % 5 else "d4d8d6"
		row += [pole(real.call(at), real.call(p1), 0.5, 0.5, tone, O), pole(real.call(p1), real.call(p2), 0.5, 0.78, tone, O)]
		var b1 := TAU * (i + 1) / n
		var q2 := at + (side * cos(b1) + up * sin(b1)) * 9.2 + dir * 3.1
		row.append(pole(real.call(at + out * 9.2 + dir * 3.1), real.call(q2), 0.34, 0.34, "b0503a", O))
	var focus := at + dir * 8.4
	for i in 4:
		var a := TAU * (i + 0.5) / 4.0
		row.append(pole(real.call(at + (side * cos(a) + up * sin(a)) * 7.0 + dir * 1.9), real.call(focus), 0.14, 0.12, "c8ccca"))
	return row + [pole(real.call(focus - dir * 0.7), real.call(focus + dir * 0.7), 0.7, 0.5, "e8e4d8", O), pole(real.call(focus - dir * 0.8), real.call(focus - dir * 0.66), 0.76, 0.76, "2a3438", G)]


# ---------------------------------------------------------------- 글렌데일: 스키 점프대 (34×9)

func ski_jump() -> Array:
	var row: Array = [b(0.4, 1.0, 7.0, 8.0, 0, 14, "a8a49a", ST, 0.02), b(1.6, 2.4, 5.0, 6.6, 14, 1000, "c8c4b8", ST, 0.04), b(5.0, 3.4, 5.5, 5.6, 14, 1000, "3f6070", G)]
	for k in 9:
		row.append(b(1.55, 2.35, 5.05, 6.65, 104 + k * 104, 108 + k * 104, "a8a498", ST, 0.04))
	# 꼭대기의 유리 방과 뾰족 지붕
	row += [b(0.4, 1.0, 6.4, 8.0, 1000, 1014, "6a4630", W, 0.02), b(0.7, 1.3, 6.1, 7.7, 1014, 1076, "4a7486", G), b(0.66, 7.68, 6.1, 7.74, 1040, 1046, "ffe2a0", X), b(6.08, 1.3, 6.14, 7.7, 1040, 1046, "ffe2a0", X), [0.0, 0.6, 6.8, 8.4, 1076, 1200, "a02a24", RF, 0.0, 0, 0.0, 0.0, 1.0], pole(Vector3(3.4, 4.5, 1180), Vector3(3.4, 4.5, 1290), 0.1, 0.06, "d8dcde"), b(3.4, 4.46, 4.7, 4.54, 1240, 1280, "a02a24", C)]
	var high := func(u: float) -> float:
		var t := clampf((u - 5.0) / 19.0, 0.0, 1.0)
		return lerpf(990.0, 250.0, 1.0 - pow(1.0 - t, 1.55))
	var last: float = 5.0
	for i in 38:                                  # 눈 덮인 미끄럼길
		var u := 5.0 + i * 0.5
		var z: float = high.call(u + 0.25)
		row.append(b(u, 3.0, u + 0.52, 6.0, z - 26, z, "f2f7f9", O, 0.01))
	for i in 13:
		var u0 := 5.0 + i * 19.0 / 13.0
		var u1 := 5.0 + (i + 1) * 19.0 / 13.0
		for v: float in [2.9, 6.1]:
			row += [pole(Vector3(u0, v, high.call(u0) + 16), Vector3(u1, v, high.call(u1) + 16), 0.13, 0.13, "a02a24"), pole(Vector3(u0, v, high.call(u0) - 24), Vector3(u1, v, high.call(u1) - 24), 0.2, 0.2, "8a9296")]
		row.append(ball(u0, 6.15, 0.13, float(high.call(u0)) + 22, float(high.call(u0)) + 32, "fff0c0", X))
	for u: float in [9.0, 13.0, 17.0, 21.0, 24.0]:      # 받치는 쇠다리
		var z: float = float(high.call(u)) - 26
		for v: float in [2.7, 6.3]:
			row.append(pole(Vector3(u, v + (0.9 if v > 4.0 else -0.9) * z / 700.0, 0), Vector3(u, v, z), 0.26, 0.2, "8a9296"))
		var n := int(z / 170.0) + 1
		for j in n:
			var z0 := z * j / n
			var z1 := z * (j + 1) / n
			var e0 := 6.3 + 0.9 * z / 700.0 * (1.0 - z0 / z)
			row += [pole(Vector3(u, 2.7, z0), Vector3(u, e0, z1), 0.09, 0.09, "8a9296"), pole(Vector3(u, 6.3, z0), Vector3(u, 2.7, z1), 0.09, 0.09, "8a9296")]
	# 내려앉는 눈 언덕
	for i in 18:
		var z := 150.0 * pow(1.0 - i / 18.0, 1.4) + 4.0
		row.append(b(25.0 + i * 0.5, 1.4 - i * 0.04, 25.52 + i * 0.5, 7.6 + i * 0.04, 0, z, "f2f7f9", O, 0.02))
	for i in 5:
		row += [pole(Vector3(7.6 + i * 1.3, 8.3, 0), Vector3(7.6 + i * 1.3, 8.3, 170), 0.06, 0.05, "d8dcde"), b(7.64 + i * 1.3, 8.27, 8.5 + i * 1.3, 8.33, 128, 166, ["a02a24", "f4f4f0", "2f5a8a", "e0b040", "3a6a3c"][i], C)]
	return row


# ---------------------------------------------------------------- 헤이즐턴: 식어 버린 냉각탑 (18×18). torn = 위쪽이 무너진 것

func cooling(torn: bool) -> Array:
	var grey := "b8b4a8"
	var out := func(z: float) -> float: return 5.3 + 3.0 * pow(absf(z - 660.0) / 600.0, 1.7) * (1.0 if z < 660.0 else 0.75)
	var row: Array = [cz(9, 9, 8.9, 0, 10, "8a867c", ST), cz(9, 9, 7.4, 10, 14, "3a4a4c", G)]
	for i in 22:                                  # 밑을 받치는 엇갈린 다리
		row += [pole(around(Vector2(9, 9), 8.5, i, 22, 8), around(Vector2(9, 9), 8.0, i, 22, 92, 0.14), 0.24, 0.24, "a8a498", ST), pole(around(Vector2(9, 9), 8.5, i, 22, 8), around(Vector2(9, 9), 8.0, i, 22, 92, -0.14), 0.24, 0.24, "a8a498", ST)]
	var top := 560.0 if torn else 900.0
	var steps := 14 if torn else 22
	for i in steps:
		var z0 := 86.0 + (top - 86.0) * i / steps
		var z1 := 86.0 + (top - 86.0) * (i + 1) / steps
		var r0: float = out.call(z0)
		var r1: float = out.call(z1)
		var col := grey if (i / 2) % 2 or z1 < 700.0 else REDDY
		if r1 <= r0:
			row.append(trunk(r0, r1, z0, z1 + 1, 9, 9, col, O))
		else:
			row.append(cz(9, 9, (r0 + r1) * 0.5, z0, z1 + 1, col, O))
	if not torn:
		var r: float = out.call(900.0)
		return row + [cz(9, 9, r + 0.12, 888, 902, "a8a498", ST), cz(9, 9, r - 0.35, 902, 903, "1c1d1e", O), pole(Vector3(9 + r, 9, 900), Vector3(9 + r, 9, 940), 0.06, 0.06, "d0d4d6"), ball(9 + r, 9, 0.2, 936, 950, "ff4a3a", X)]
	var q := RandomNumberGenerator.new()
	q.seed = 41
	var rim: float = out.call(560.0)
	row.append(cz(9, 9, rim - 0.4, 560, 563, "1c1d1e", O))
	for i in 26:                                  # 들쭉날쭉 부서진 벽
		var a := TAU * i / 26.0
		var h := 40.0 + 170.0 * maxf(0.0, cos(a - 3.9)) + q.randf() * 60.0
		row.append(_plate(9, 9, a, rim - 0.22, 0.22, 0.74, 540, 560 + h, grey if i % 3 else "a29e92", O))
		if i % 2:
			var p := around(Vector2(9, 9), rim - 0.2, i, 26, 556 + h)
			row.append(pole(p, p + Vector3(q.randf_range(-0.4, 0.4), q.randf_range(-0.4, 0.4), 40), 0.05, 0.03, "7a4a30"))
	for i in 26:                                  # 쏟아진 조각들
		var a := q.randf_range(-0.6, 2.2)
		var d := q.randf_range(7.4, 8.4)
		var e := q.randf_range(0.3, 0.8)
		var u := clampf(9 + cos(a) * d, e, 18 - e)
		var v := clampf(9 + sin(a) * d, e, 18 - e)
		var bit := b(u - e, v - e * 0.6, u + e, v + e * 0.6, 8, q.randf_range(24, 70), ["b8b4a8", "98948a", "a8a498"][i % 3], ST, 0.05)
		row.append(bit + [0.0, 0.0, 0.0, q.randf() * 3.0])
	return row


# ---------------------------------------------------------------- 문루와 목탑, 둥근 도서관 안의 돌아 오르는 계단 (4×4)

func spiral() -> Array:
	var row: Array = [cz(2, 2, 1.9, 0, 4, "8a6a48", W), cz(2, 2, 0.2, 4, 150, "6a4a30", W)]
	for i in 16:
		var a := TAU * i / 18.0 + 0.5
		row.append(_plate(2, 2, a, 1.0, 0.85, 0.3, i * 9.0, 8 + i * 9.0, "a87a4c", W))
		var p := around(Vector2(2, 2), 1.75, i, 18, 6 + i * 9.0, 0.5)
		row.append(pole(p, p + Vector3(0, 0, 32), 0.05, 0.05, "5a3a24", W))
		var q := around(Vector2(2, 2), 1.75, i + 1, 18, 15 + i * 9.0, 0.5)
		row.append(pole(p + Vector3(0, 0, 32), q + Vector3(0, 0, 32), 0.08, 0.08, "6a4a30", W))
	return row
