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
