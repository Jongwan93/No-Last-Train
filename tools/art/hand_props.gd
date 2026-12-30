extends "sight_props.gd"
## 손으로 지은 것들 (carpentry.gd): 계단, 망루. own.py가 own.png에 모아요. 한 칸 = u, v 0~1, 네 방향으로 구워요
const PINE := "b98f5e"
const PINE2 := "a57c4c"
const PINE3 := "8c6840"
const NAIL := "5a5e64"


## 이름 → [조각들, 방향 수, 칸 크기, 발 자리]
func hand() -> Dictionary:
	return {
		"o_stair": [steps_up(), 4, Vector2i(100, 150), Vector2i(50, 118)],
		"o_tower0": [lookout(false), 1, Vector2i(110, 210), Vector2i(55, 168)],       # 사다리가 남쪽
		"o_tower1": [lookout(true), 1, Vector2i(110, 210), Vector2i(55, 168)],        # 사다리가 동쪽
		"o_towerrail0": [handrails([1, 3], 1), 1, Vector2i(110, 210), Vector2i(55, 168)],
		"o_towerrail1": [handrails([1, 3], 3), 1, Vector2i(110, 210), Vector2i(55, 168)],
		# 함정 (snares.gd). 0 = 동서로 걸친 줄, 3이나 1 = 남북
		"o_wire": [wire_line(), 4, Vector2i(100, 80), Vector2i(50, 54)],
		"o_cans": [can_line(), 4, Vector2i(100, 80), Vector2i(50, 54)],
		"o_pit": [pit(false), 1, Vector2i(100, 80), Vector2i(50, 50)],
		"o_pitfull": [pit(true), 1, Vector2i(100, 80), Vector2i(50, 50)],
	}


## 널빤지로 짠 가파른 계단. 0 = 북쪽으로 올라가요 (v가 작은 쪽이 높아요)
func steps_up() -> Array:
	var out: Array = []
	var n := 7
	for i in n:
		var v := 0.94 - i * 0.13
		var z := (i + 1) * 72.0 / n
		out.append(b(0.12, v - 0.15, 0.88, v, z - 4.0, z, PINE if i % 2 else PINE2, W, 0.01))
		out.append(b(0.16, v - 0.145, 0.84, v - 0.125, z - 10.0, z - 3.0, PINE3, W))
	for u: float in [0.1, 0.9]:                  # 옆판과 난간
		out.append(rod(Vector3(u, 0.98, 2), Vector3(u, 0.04, 70), 0.035, 0.035, 0.0, PINE3))
		out.append(rod(Vector3(u, 0.98, 6), Vector3(u, 0.04, 74), 0.035, 0.035, 0.0, PINE3))
	for u: float in [0.12, 0.88]:
		out.append(b(u - 0.04, 0.03, u + 0.04, 0.11, 0, 72, PINE2, W, 0.01))
	return out


## 망루의 다리와 발판. 사다리는 남쪽(+v)이나 동쪽(+u)에 걸려 있어요
func lookout(east: bool) -> Array:
	var out: Array = []
	for u: float in [0.08, 0.92]:
		for v: float in [0.08, 0.92]:
			out.append(rod(Vector3(u, v, 0), Vector3(0.5 + (u - 0.5) * 0.92, 0.5 + (v - 0.5) * 0.92, 70), 0.05, 0.045, 0.0, PINE3))
			out.append(b(u - 0.09, v - 0.09, u + 0.09, v + 0.09, 0, 4, "8f8b80", ST, 0.03))
	for v: float in [0.09, 0.91]:                # 엇갈린 버팀목
		out += [rod(Vector3(0.09, v, 10), Vector3(0.91, v, 58), 0.025, 0.025, 0.0, PINE2), rod(Vector3(0.91, v, 10), Vector3(0.09, v, 58), 0.025, 0.025, 0.0, PINE2)]
	for u: float in [0.09, 0.91]:
		out += [rod(Vector3(u, 0.09, 10), Vector3(u, 0.91, 58), 0.025, 0.025, 0.0, PINE2), rod(Vector3(u, 0.91, 10), Vector3(u, 0.09, 58), 0.025, 0.025, 0.0, PINE2)]
	for i in 6:                                  # 발판의 널
		out.append(b(0.0, i / 6.0 + 0.008, 1.0, (i + 1) / 6.0 - 0.008, 68, 72, [PINE, PINE2, "c39a68"][i % 3], W, 0.005))
	out += [b(0.0, 0.0, 1.0, 0.05, 62, 68, PINE3, W), b(0.0, 0.95, 1.0, 1.0, 62, 68, PINE3, W)]
	for k: float in [0.34, 0.66]:                # 사다리
		out.append(rod(Vector3(1.1, k, 0), Vector3(1.0, k, 84), 0.025, 0.025, 0.0, PINE) if east else rod(Vector3(k, 1.1, 0), Vector3(k, 1.0, 84), 0.025, 0.025, 0.0, PINE))
	for i in 8:
		var at := 1.085 - i * 0.0115
		out.append(b(at, 0.33, at + 0.04, 0.67, 6 + i * 9.0, 9 + i * 9.0, PINE2, W) if east else b(0.33, at, 0.67, at + 0.04, 6 + i * 9.0, 9 + i * 9.0, PINE2, W))
	out += handrails([0, 2], -1)
	return out


## 난간. side: 0 북, 1 남, 2 서, 3 동. gap = 사다리가 올라오는 쪽. 앞쪽 난간은 위에 선 사람보다 나중에 그려요
func handrails(sides: Array, gap: int) -> Array:
	var out: Array = []
	for s: int in sides:
		var at: float = [0.03, 0.97, 0.03, 0.97][s]
		for p: float in [0.03, 0.97]:
			out.append(b(p - 0.03, at - 0.03, p + 0.03, at + 0.03, 72, 100, PINE3, W, 0.01) if s < 2 else b(at - 0.03, p - 0.03, at + 0.03, p + 0.03, 72, 100, PINE3, W, 0.01))
		for z: float in [82.0, 95.0]:
			for span: Array in ([[0.03, 0.32], [0.68, 0.97]] if s == gap else [[0.03, 0.97]]):
				out.append(b(span[0], at - 0.02, span[1], at + 0.02, z, z + 5.0, PINE, W, 0.005) if s < 2 else b(at - 0.02, span[0], at + 0.02, span[1], z, z + 5.0, PINE, W, 0.005))
	return out


## 막대 하나. rod와 달리 재질을 골라요
func stick(p: Vector3, q: Vector3, r0: float, r1: float, col: String, mat := W) -> Array:
	return [p, q, r0, r1, col, mat, 0.0]


## 말뚝 셋에 감아 놓은 철조망
func wire_line() -> Array:
	var out: Array = []
	for u: float in [0.04, 0.5, 0.96]:
		out.append(stick(Vector3(u, 0.4, 0), Vector3(u + 0.03, 0.62, 25), 0.03, 0.024, PINE3))
		out.append(stick(Vector3(u, 0.62, 0), Vector3(u + 0.03, 0.4, 25), 0.03, 0.024, PINE2))
	var last := Vector3.ZERO
	for i in 41:                                 # 용수철처럼 말린 줄
		var a := i * TAU / 8.0
		var at := Vector3(i / 40.0, 0.51 + cos(a) * 0.17, 13.0 + sin(a) * 9.5)
		if i > 0:
			out.append(stick(last, at, 0.011, 0.011, "a9adb0" if i % 5 else "8a6a50", M))
		if i % 2:
			out.append(stick(at - Vector3(0.02, 0.012, 1.3), at + Vector3(0.02, 0.012, 1.3), 0.009, 0.004, "c6cacc", M))
		last = at
	return out


## 정강이 높이로 친 줄에 매단 깡통
func can_line() -> Array:
	var out: Array = []
	for u: float in [0.05, 0.95]:
		out.append(stick(Vector3(u, 0.5, 0), Vector3(u, 0.5, 21), 0.028, 0.024, PINE3))
	var last := Vector3(0.05, 0.5, 18)
	for i in range(1, 9):
		var k := i / 8.0
		var at := Vector3(0.05 + 0.9 * k, 0.5, 18.0 - sin(k * PI) * 4.0)
		out.append(stick(last, at, 0.009, 0.009, "d8d2c0", O))
		last = at
	var cans := ["b8433a", "c9ccce", "4f7d8f", "c99a3a", "b9bcbe"]
	for i in 5:
		var u := 0.17 + i * 0.165
		var lean := [0.02, -0.03, 0.03, -0.01, 0.02][i] as float
		out.append(stick(Vector3(u, 0.5, 15), Vector3(u, 0.5, 11), 0.006, 0.006, "d8d2c0", O))
		out.append(stick(Vector3(u, 0.5, 10.5), Vector3(u + lean, 0.5 + lean, 4.0), 0.044, 0.044, cans[i], M))
		out.append(stick(Vector3(u, 0.5, 10.9), Vector3(u, 0.5, 10.4), 0.047, 0.047, "d6d9da", M))
	return out


## 대못을 박은 널을 깔아 둔 구덩이. full = 몸으로 메워진 것
func pit(full: bool) -> Array:
	var out: Array = [b(0.08, 0.08, 0.92, 0.92, 0, 0.7, "17120d", ST, 0.12)]
	for i in 26:                                 # 파낸 흙이 둘레에 쌓였어요
		var a := i * TAU / 26.0
		var r := 0.47 + 0.035 * sin(i * 2.7)
		var at := Vector3(0.5 + cos(a) * r, 0.5 + sin(a) * r, 0.6)
		out.append(stick(at, at + Vector3(0.02 * sin(i * 1.3), 0.02 * cos(i * 1.9), 1.0), 0.075 + 0.02 * sin(i * 4.1), 0.05, ["4a3926", "3f3020", "544230"][i % 3], ST))
	if full:
		for i in 5:
			var u := 0.26 + i * 0.12
			out.append(stick(Vector3(u, 0.3 + 0.08 * (i % 2), 1), Vector3(u + 0.08, 0.68, 2), 0.075, 0.06, ["4c4a46", "5a2a24", "3f4a56", "5c5340", "4a2420"][i], O))
		return out
	for i in 4:
		for j in 4:
			var at := Vector3(0.24 + i * 0.17 + 0.03 * sin(j * 2.0 + i), 0.24 + j * 0.17 + 0.03 * cos(i * 3.0 + j), 0.6)
			out.append(stick(at, at + Vector3(0.02 * sin(i + j * 2.0), 0.02 * cos(i * 2.0 + j), 11.0), 0.02, 0.003, "b4b8ba" if (i + j) % 3 else "8f5a48", M))
	return out
