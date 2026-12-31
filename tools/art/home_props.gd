extends "hand_props.gd"
## 집에 두고 쓰는 장치들 (fixture.gd). homes.py가 own.png에 모아요. 한 칸 = u, v 0~1. 화면에는 +u 끝과 +v 쪽 옆면이 보여요
const TILE1 := "a4614c"
const TILE2 := "8d5040"
const MUD := "8a6a4e"


## 이름 → [조각들, 방향 수, 칸 크기, 발 자리]
func home() -> Dictionary:
	var one := func(parts: Array) -> Array: return [parts, 1, Vector2i(100, 130), Vector2i(50, 98)]
	return {
		"h_stove": one.call(make_stove()), "h_barrel": one.call(make_barrel()), "h_chest": one.call(make_chest()), "h_fridge": one.call(make_fridge()), "h_bank": one.call(make_bank()),
		"h_phono": one.call(make_phono()), "h_rack": one.call(make_rack()), "h_trough": one.call(make_trough()),
		"h_moat": one.call(make_moat(false)), "h_bridge": one.call(make_moat(true)),
		"h_hatch": one.call(make_hatch(false)), "h_hatchgrass": one.call(make_hatch(true)), "h_rungs": one.call(make_rungs()),
		"h_well": [make_well(), 1, Vector2i(140, 170), Vector2i(70, 125)], "h_tank": [make_tank(), 1, Vector2i(130, 230), Vector2i(65, 190)], "h_hearth": [make_hearth(), 4, Vector2i(120, 160), Vector2i(60, 120)], "h_chimney": [make_chimney(), 1, Vector2i(80, 110), Vector2i(40, 85)],
		"h_flood": [make_flood(), 4, Vector2i(100, 130), Vector2i(50, 98)], "h_yardlamp": one.call(make_yardlamp()), "h_bell0": one.call(make_bell(0.0)), "h_bell1": one.call(make_bell(1.0)), "h_bell2": one.call(make_bell(-1.0)),
		"h_fishseat": [make_fishseat(), 4, Vector2i(150, 130), Vector2i(75, 98)], "h_creel": one.call(make_creel()), "h_lamp": one.call(make_lamp()), "h_candles": one.call(make_candles()),
		"h_kiln0": [make_kiln(false), 1, Vector2i(100, 130), Vector2i(50, 98)],
		"h_kiln1": [make_kiln(true), 1, Vector2i(100, 130), Vector2i(50, 98)],
	}


## 짓기 창에 보일 해자와 도개교
func make_moat(bridge: bool) -> Array:
	var out: Array = [b(0.0, 0.0, 1.0, 0.2, 0, 14, "6d8238", C, 0.02), b(0.0, 0.8, 1.0, 1.0, 0, 14, "6d8238", C, 0.02), b(0.0, 0.0, 1.0, 0.21, 0, 10, MUD, C, 0.02), b(0.0, 0.79, 1.0, 1.0, 0, 10, MUD, C, 0.02), b(0.0, 0.18, 1.0, 0.82, 0, 6, "2f6474", G)]
	if bridge:
		for i in 7:
			out.append(b(0.26, 0.12 + i * 0.11, 0.74, 0.215 + i * 0.11, 14, 16.4, PINE if i % 2 == 0 else PINE2, W, 0.01))
		out += [b(0.2, 0.04, 0.27, 0.11, 14, 54, PINE3, W, 0.01), b(0.73, 0.04, 0.8, 0.11, 14, 54, PINE3, W, 0.01), b(0.17, 0.03, 0.83, 0.12, 52, 56, PINE2, W, 0.01), stick(Vector3(0.24, 0.08, 52), Vector3(0.28, 0.85, 16), 0.012, 0.012, "c2a673"), stick(Vector3(0.76, 0.08, 52), Vector3(0.72, 0.85, 16), 0.012, 0.012, "c2a673")]
	return out


## 바닥에 단 뚜껑. green = 풀로 덮어 숨긴 것
func make_hatch(green: bool) -> Array:
	var out: Array = [b(0.08, 0.08, 0.92, 0.92, 0, 1.6, PINE3 if not green else "4c5a2c", W if not green else C, 0.02)]
	for i in 5:
		out.append(b(0.13 + i * 0.15, 0.13, 0.265 + i * 0.15, 0.87, 1.6, 3.4, (PINE if i % 2 == 0 else PINE2) if not green else ("56682f" if i % 2 == 0 else "4c5c2a"), W, 0.01))
	if not green:
		out += [b(0.13, 0.24, 0.87, 0.31, 3.4, 4.2, "4a4f52", M), b(0.13, 0.69, 0.87, 0.76, 3.4, 4.2, "4a4f52", M), stick(Vector3(0.44, 0.52, 3.6), Vector3(0.44, 0.52, 6.4), 0.014, 0.014, "8a9094", M), stick(Vector3(0.56, 0.52, 3.6), Vector3(0.56, 0.52, 6.4), 0.014, 0.014, "8a9094", M), stick(Vector3(0.44, 0.52, 6.4), Vector3(0.56, 0.52, 6.4), 0.014, 0.014, "8a9094", M)]
	else:
		for i in 46:
			var u := 0.08 + 0.84 * fmod(i * 0.618, 1.0)
			var v := 0.08 + 0.84 * fmod(i * 0.381 + 0.13 * (i % 5), 1.0)
			out.append(stick(Vector3(u, v, 2.0), Vector3(u + 0.05 * sin(i * 2.1), v + 0.05 * cos(i * 1.7), 7.0 + 5.0 * fmod(i * 0.27, 1.0)), 0.016, 0.003, ["6d8238", "5c7030", "7f9444"][i % 3], C))
	return out


## 지하실에서 올라가는 사다리
func make_rungs() -> Array:
	var out: Array = [stick(Vector3(0.3, 0.3, 0), Vector3(0.3, 0.16, 76), 0.035, 0.035, PINE2), stick(Vector3(0.7, 0.3, 0), Vector3(0.7, 0.16, 76), 0.035, 0.035, PINE2)]
	for i in 8:
		var k := (i + 0.6) / 8.2
		out.append(stick(Vector3(0.28, 0.3 - 0.14 * k, 76 * k), Vector3(0.72, 0.3 - 0.14 * k, 76 * k), 0.026, 0.026, PINE))
	return out


## 벽돌로 두른 우물: 지붕과 도르래, 두레박
func make_well() -> Array:
	var out: Array = [cz(0.5, 0.5, 0.42, 0, 15, "8d5a48", C), cz(0.5, 0.5, 0.44, 14.6, 17.4, "a99f90", C), cz(0.5, 0.5, 0.33, 16.6, 17.7, "0c1a20", G)]
	for z: float in [4.6, 9.6]:
		out.append(cz(0.5, 0.5, 0.424, z, z + 0.7, "c9bba8", C))
	for i in 9:
		var a := PI * 2.0 * i / 9.0
		out.append(b(0.5 + cos(a) * 0.4 - 0.03, 0.5 + sin(a) * 0.4 - 0.03, 0.5 + cos(a) * 0.4 + 0.03, 0.5 + sin(a) * 0.4 + 0.03, 0.5, 14, "9c6652", C, 0.02))
	out += [b(0.06, 0.46, 0.13, 0.54, 15, 58, PINE2, W, 0.01), b(0.87, 0.46, 0.94, 0.54, 15, 58, PINE2, W, 0.01), stick(Vector3(0.08, 0.5, 42), Vector3(0.96, 0.5, 42), 0.035, 0.035, PINE3), stick(Vector3(0.36, 0.5, 42), Vector3(0.64, 0.5, 42), 0.058, 0.058, "c2a673"),
		stick(Vector3(0.96, 0.5, 42), Vector3(0.96, 0.5, 34), 0.016, 0.016, "55595c", M), stick(Vector3(0.96, 0.5, 34), Vector3(1.02, 0.5, 34), 0.016, 0.016, "55595c", M), stick(Vector3(0.5, 0.5, 42), Vector3(0.5, 0.5, 30), 0.012, 0.012, "c2a673"), cz(0.5, 0.5, 0.085, 21, 30, "8a6238", W), cz(0.5, 0.5, 0.09, 23, 24, "55595c", M), cz(0.5, 0.5, 0.09, 27.5, 28.5, "55595c", M)]
	for i in 5:                                # 널 지붕: 가운데가 높고 양옆으로 내려와요
		var k := i / 5.0
		for s: float in [-1.0, 1.0]:
			var v0 := 0.5 + s * k * 0.42
			var v1 := 0.5 + s * (k + 0.24) * 0.42
			out.append(b(-0.02, minf(v0, v1), 1.02, maxf(v0, v1), 63.0 - k * 17.0, 65.4 - k * 17.0, "7a4a34" if i % 2 == 0 else "6c4030", W, 0.01))
	return out


## 다리 위에 올린 물탱크
func make_tank() -> Array:
	var out: Array = []
	for u: float in [0.16, 0.84]:
		for v: float in [0.16, 0.84]:
			out.append(stick(Vector3(u, v, 0), Vector3(0.5 + (u - 0.5) * 0.86, 0.5 + (v - 0.5) * 0.86, 62), 0.05, 0.045, PINE3))
	for z: Array in [[4.0, 56.0], [56.0, 4.0]]:
		out += [stick(Vector3(0.16, 0.84, z[0]), Vector3(0.82, 0.82, z[1]), 0.022, 0.022, PINE2), stick(Vector3(0.84, 0.16, z[0]), Vector3(0.82, 0.82, z[1]), 0.022, 0.022, PINE2)]
	out += [b(0.08, 0.08, 0.92, 0.92, 60, 64, PINE, W, 0.015), cz(0.5, 0.5, 0.4, 64, 112, "7d8a90", M), cz(0.5, 0.5, 0.41, 111, 113, "5d686d", M)]
	for z: float in [68.0, 82.0, 96.0]:
		out.append(cz(0.5, 0.5, 0.41, z, z + 2.0, "5f6b70", M))
	for i in 5:                                # 고깔 뚜껑
		out.append(cz(0.5, 0.5, 0.42 - i * 0.085, 113 + i * 3.0, 116.2 + i * 3.0, "8d5a3c", M))
	out += [stick(Vector3(0.5, 0.72, 62), Vector3(0.5, 0.72, 1), 0.03, 0.03, "8f979b", M), cz(0.5, 0.72, 0.05, 30, 33, "c2a04e", M), b(0.44, 0.76, 0.56, 0.79, 31, 32.4, "b03a2c", M), b(0.88, 0.44, 0.9, 0.56, 72, 100, "cfe2ea", G)]
	return out


## 벽돌 벽난로. 등은 -v 쪽, 아궁이는 +v 쪽
func make_hearth() -> Array:
	var out: Array = [b(0.04, 0.1, 0.96, 0.92, 0, 4, "8b8378", C, 0.02), b(0.1, 0.12, 0.27, 0.72, 4, 38, "96584a", C, 0.02), b(0.73, 0.12, 0.9, 0.72, 4, 38, "96584a", C, 0.02), b(0.1, 0.12, 0.9, 0.3, 4, 38, "3a2824", C), b(0.1, 0.12, 0.9, 0.72, 30, 40, "9d5f50", C, 0.02), b(0.26, 0.3, 0.74, 0.7, 4, 5, "241c1a", O), b(0.04, 0.08, 0.96, 0.8, 40, 44, PINE3, W, 0.02), b(0.2, 0.12, 0.8, 0.5, 44, 72, "96584a", C, 0.03)]
	for z: float in [9.0, 15.0, 21.0, 27.0, 33.0]:
		for u: Array in [[0.095, 0.275], [0.725, 0.905]]:
			out.append(b(u[0], 0.3, u[1], 0.724, z, z + 0.8, "c9b5a2", C))
	for z: float in [50.0, 57.0, 64.0]:
		out.append(b(0.195, 0.2, 0.805, 0.504, z, z + 0.8, "c9b5a2", C))
	out += [stick(Vector3(0.32, 0.55, 7), Vector3(0.68, 0.5, 7), 0.045, 0.045, "4a3322"), stick(Vector3(0.36, 0.44, 7), Vector3(0.66, 0.6, 9), 0.04, 0.04, "5a4030"), cz(0.2, 0.62, 0.04, 44, 50, "e8dcc0", C), b(0.62, 0.55, 0.78, 0.6, 44, 53, "7a5a34", W, 0.01), cz(0.4, 0.62, 0.035, 44, 48, "5f7f6a", G)]
	return out


## 지붕 위로 나온 굴뚝
func make_chimney() -> Array:
	var out: Array = [b(0.32, 0.32, 0.68, 0.68, -2, 32, "96584a", C, 0.03), b(0.27, 0.27, 0.73, 0.73, 32, 36, "8b8378", C, 0.02), cz(0.5, 0.5, 0.11, 36, 42, "6a3e32", C), cz(0.5, 0.5, 0.08, 41.6, 42.4, "140f0e", O)]
	for z: float in [4.0, 10.0, 16.0, 22.0, 28.0]:
		out.append(b(0.315, 0.315, 0.685, 0.685, z, z + 0.8, "c9b5a2", C))
	return out


## 투광등: 삼각 다리 위에 네모난 등 둘, 밑에 움직임을 보는 눈. 앞은 -v 쪽
func make_flood() -> Array:
	var out: Array = [cz(0.5, 0.5, 0.032, 4, 62, "6b6f72", M), cz(0.5, 0.5, 0.05, 20, 24, "3a3d40", M)]
	for i in 3:
		var a := PI * 2.0 * i / 3.0 + 0.5
		out.append(stick(Vector3(0.5 + cos(a) * 0.3, 0.5 + sin(a) * 0.3, 0), Vector3(0.5, 0.5, 22), 0.024, 0.022, "5c6063", M))
	out.append(b(0.18, 0.475, 0.82, 0.525, 58, 60.5, "55595c", M))
	for u: float in [0.18, 0.54]:
		out += [b(u, 0.4, u + 0.28, 0.52, 56, 68, "d8a52c", M, 0.02), b(u + 0.03, 0.375, u + 0.25, 0.405, 57.5, 66.5, "eef4f8", G), b(u - 0.01, 0.52, u + 0.29, 0.56, 58, 66, "2c2f32", M)]
	out += [b(0.45, 0.42, 0.55, 0.5, 46, 51, "e6e6e2", C, 0.02), ball(0.5, 0.42, 0.035, 46.6, 50.0, "2a2d33", G), stick(Vector3(0.53, 0.5, 52), Vector3(0.6, 0.62, 0.5), 0.01, 0.01, "1f1f21")]
	return out


## 마당에 세우는 등
func make_yardlamp() -> Array:
	return [cz(0.5, 0.5, 0.12, 0, 3, "3a3f42", M), cz(0.5, 0.5, 0.07, 3, 8, "454b4e", M), cz(0.5, 0.5, 0.035, 8, 54, "3f4548", M), cz(0.5, 0.5, 0.055, 30, 32, "2f3437", M), cz(0.5, 0.5, 0.11, 53, 55, "2f3437", M), cz(0.5, 0.5, 0.095, 55, 66, "f6ead0", G),
		stick(Vector3(0.4, 0.5, 55), Vector3(0.4, 0.5, 66), 0.01, 0.01, "2f3437", M), stick(Vector3(0.6, 0.5, 55), Vector3(0.6, 0.5, 66), 0.01, 0.01, "2f3437", M), stick(Vector3(0.5, 0.6, 55), Vector3(0.5, 0.6, 66), 0.01, 0.01, "2f3437", M), cz(0.5, 0.5, 0.16, 66, 68, "2f3437", M), cz(0.5, 0.5, 0.08, 68, 71, "2f3437", M), ball(0.5, 0.5, 0.03, 71, 74, "2f3437", M)]


## 두 기둥에 매단 종. lean = 흔들려 기운 쪽
func make_bell(lean: float) -> Array:
	var out: Array = [b(0.14, 0.45, 0.22, 0.55, 0, 58, PINE2, W, 0.01), b(0.78, 0.45, 0.86, 0.55, 0, 58, PINE2, W, 0.01), b(0.06, 0.44, 0.94, 0.56, 57, 62, PINE3, W, 0.01), b(0.08, 0.36, 0.28, 0.64, 0, 3, PINE3, W), b(0.72, 0.36, 0.92, 0.64, 0, 3, PINE3, W),
		stick(Vector3(0.22, 0.5, 44), Vector3(0.36, 0.5, 57), 0.022, 0.022, PINE3), stick(Vector3(0.78, 0.5, 44), Vector3(0.64, 0.5, 57), 0.022, 0.022, PINE3)]
	var ring: Array = [[57.0, 0.03], [54.5, 0.07], [52.5, 0.1], [48.5, 0.118], [43.5, 0.138], [39.5, 0.168], [36.5, 0.215]]
	for i in ring.size() - 1:
		var hi: float = ring[i][0]
		var lo: float = ring[i + 1][0]
		out.append(stick(Vector3(0.5, 0.5 + lean * (57.0 - hi) * 0.008, hi), Vector3(0.5, 0.5 + lean * (57.0 - lo) * 0.008, lo), ring[i][1], ring[i + 1][1], "b8872e" if i != 3 else "a87824", M))
	out.append(cz(0.5, 0.5 + lean * 0.164, 0.222, 35.6, 37.2, "d6a748", M))
	out.append(ball(0.5, 0.5 + lean * 0.12, 0.045, 32, 37, "4a3a20", M))
	out.append(stick(Vector3(0.5, 0.5 + lean * 0.12, 33), Vector3(0.52, 0.5 + lean * 0.2, 16), 0.012, 0.012, "b89a68"))
	return out


## 걸상, 낚싯대 받침, 물통. 물은 -v 쪽
func make_fishseat() -> Array:
	var out: Array = [b(0.3, 0.52, 0.7, 0.86, 11, 13.5, PINE, W, 0.02)]
	for u: float in [0.34, 0.66]:
		for v: float in [0.57, 0.81]:
			out.append(stick(Vector3(u, v, 0), Vector3(0.5 + (u - 0.5) * 0.8, 0.69 + (v - 0.69) * 0.8, 11.5), 0.03, 0.026, PINE3))
	out += [stick(Vector3(0.74, 0.3, 0), Vector3(0.74, 0.3, 17), 0.025, 0.02, PINE3), stick(Vector3(0.74, 0.3, 16.5), Vector3(0.7, 0.26, 20), 0.016, 0.014, PINE3), stick(Vector3(0.74, 0.3, 16.5), Vector3(0.78, 0.34, 20), 0.016, 0.014, PINE3)]
	out += [stick(Vector3(0.74, 0.62, 9), Vector3(0.74, 0.3, 18.6), 0.022, 0.018, "6d4a2c"), stick(Vector3(0.74, 0.3, 18.6), Vector3(0.74, -0.45, 40), 0.016, 0.006, "c8a868"), cz(0.71, 0.52, 0.035, 9, 13, "4a4f56", M)]
	out += [cz(0.2, 0.68, 0.12, 0, 11, "5f7f94", M), cz(0.2, 0.68, 0.13, 10, 11.4, "8a9aa4", M), cz(0.2, 0.68, 0.1, 10.6, 11.6, "1f3a48", G), stick(Vector3(0.09, 0.68, 11), Vector3(0.2, 0.68, 18), 0.008, 0.008, "9aa4aa", M), stick(Vector3(0.31, 0.68, 11), Vector3(0.2, 0.68, 18), 0.008, 0.008, "9aa4aa", M)]
	return out


## 물에 잠긴 통발: 물 위로 나온 윗부분과 부표
func make_creel() -> Array:
	var out: Array = []
	for i in 9:
		var a := PI * 2.0 * i / 9.0
		out.append(stick(Vector3(0.5 + cos(a) * 0.27, 0.5 + sin(a) * 0.27, 0), Vector3(0.5 + cos(a) * 0.13, 0.5 + sin(a) * 0.13, 12), 0.014, 0.012, PINE3))
	for j: Array in [[0.27, 1.0], [0.215, 5.0], [0.16, 9.0]]:
		for i in 12:
			var a := PI * 2.0 * i / 12.0
			var c := PI * 2.0 * (i + 1) / 12.0
			out.append(stick(Vector3(0.5 + cos(a) * j[0], 0.5 + sin(a) * j[0], j[1]), Vector3(0.5 + cos(c) * j[0], 0.5 + sin(c) * j[0], j[1]), 0.012, 0.012, "9aa0a2", M))
	out += [cz(0.5, 0.5, 0.13, 11.4, 12.6, PINE2, W), stick(Vector3(0.62, 0.5, 11), Vector3(0.86, 0.72, 2), 0.01, 0.01, "b89a68"), ball(0.88, 0.74, 0.08, 0, 7, "c8402e", G), cz(0.88, 0.74, 0.082, 3, 4.2, "efe8da", O)]
	return out


## 갓을 씌운 스탠드
func make_lamp() -> Array:
	return [cz(0.5, 0.5, 0.17, 0, 2.2, "3a3632", M), cz(0.5, 0.5, 0.13, 2.0, 3.4, "4a453f", M), cz(0.5, 0.5, 0.025, 3, 40, "8a7248", M), cz(0.5, 0.5, 0.21, 36, 41, "e8d2a4", C), cz(0.5, 0.5, 0.185, 40.5, 45.5, "ecd9b0", C), cz(0.5, 0.5, 0.16, 45, 50, "f0dfba", C), cz(0.5, 0.5, 0.215, 35.4, 36.6, "a8824a", C), cz(0.5, 0.5, 0.165, 49.6, 50.6, "a8824a", C)]


## 작은 탁자 위의 촛대
func make_candles() -> Array:
	var out: Array = [cz(0.5, 0.5, 0.26, 15, 17, PINE2, W), cz(0.5, 0.5, 0.05, 2, 15, PINE3, W), cz(0.5, 0.5, 0.17, 0, 2.2, PINE3, W), cz(0.5, 0.5, 0.09, 17, 18, "8a7a50", M), cz(0.5, 0.5, 0.02, 18, 23, "a08c58", M),
		b(0.36, 0.485, 0.64, 0.515, 21.6, 22.8, "a08c58", M)]
	for j: Array in [[0.37, 28.0], [0.5, 31.0], [0.63, 27.0]]:
		out += [cz(j[0], 0.5, 0.05, 22.4, 23.6, "a08c58", M), cz(j[0], 0.5, 0.032, 23.4, j[1], "f2e8cf", O), cz(j[0], 0.5, 0.006, j[1], j[1] + 1.4, "2a221c", O)]
	return out


## 진흙과 벽돌로 쌓은 가마. 아궁이는 앞쪽(+v)
func make_kiln(hot: bool) -> Array:
	var out: Array = [cz(0.5, 0.5, 0.47, 0, 4, "6d5a48", ST)]
	var r := [0.43, 0.425, 0.41, 0.385, 0.35, 0.305, 0.25, 0.19]
	for i in 8:                                      # 층층이 쌓은 벽돌
		out.append(cz(0.5, 0.5, r[i], 3 + i * 5.2, 8.6 + i * 5.2, [TILE1, TILE2, "9b5b47"][i % 3], ST))
		out.append(cz(0.5, 0.5, r[i] - 0.008, 8.0 + i * 5.2, 8.8 + i * 5.2, "b9a48c", ST))
	out += [cz(0.5, 0.5, 0.12, 40, 57, TILE2, ST), cz(0.5, 0.5, 0.145, 54, 58, TILE1, ST), cz(0.5, 0.5, 0.085, 57, 58.6, "1a1512", O)]
	# 아궁이
	for i in 7:
		var a := PI * i / 6.0
		out.append(b(0.5 - cos(a) * 0.17 - 0.045, 0.86, 0.5 - cos(a) * 0.17 + 0.045, 0.98, 5 + sin(a) * 14.0, 12 + sin(a) * 14.0, "c07a60" if i % 2 else TILE1, ST, 0.01))
	out += [b(0.355, 0.88, 0.645, 0.955, 3, 17, "ff7a24" if hot else "17120f", X if hot else O, 0.02), b(0.3, 0.86, 0.7, 1.04, 0, 3.5, "7a6a5a", ST, 0.02)]
	if hot:
		for i in 5:
			out.append(ball(0.4 + i * 0.05, 0.97, 0.03, 3, 7, "ffb347" if i % 2 else "e8541c", X))
	for i in 4:                                      # 곁에 쌓아 둔 벽돌
		out.append(b(0.86, 0.72 + (i % 2) * 0.1, 0.99, 0.8 + (i % 2) * 0.1, i / 2 * 4.0, i / 2 * 4.0 + 3.6, [TILE1, "b26e58"][i % 2], ST, 0.005))
	out.append(stick(Vector3(0.1, 0.92, 2), Vector3(0.34, 1.0, 2), 0.035, 0.03, PINE3))
	out.append(stick(Vector3(0.08, 0.99, 2), Vector3(0.3, 1.06, 2.5), 0.03, 0.03, PINE2))
	return out


# ---------------------------------------------------------------- 거점 시설 (전에는 네모로만 그렸어요)

## 드럼통을 잘라 만든 화덕
func make_stove() -> Array:
	var out: Array = [cz(0.5, 0.5, 0.33, 2, 18, "6e5a50", M), cz(0.5, 0.5, 0.345, 16.5, 19, "8a7264", M), cz(0.5, 0.5, 0.345, 8, 9.4, "57463e", M), cz(0.5, 0.5, 0.27, 18, 19.4, "1c1714", O)]
	for i in 3:                                      # 석쇠와 다리
		out.append(b(0.24, 0.34 + i * 0.15, 0.76, 0.36 + i * 0.15, 19.4, 20.4, "9a9fa3", M))
	for i in 3:
		var a := i * TAU / 3.0 + 0.5
		out.append(b(0.5 + cos(a) * 0.3 - 0.03, 0.5 + sin(a) * 0.3 - 0.03, 0.5 + cos(a) * 0.3 + 0.03, 0.5 + sin(a) * 0.3 + 0.03, 0, 4, "4a4340", M))
	out += [b(0.38, 0.8, 0.62, 0.85, 5, 13, "140f0d", O), b(0.36, 0.82, 0.64, 0.86, 13, 14.4, "8a7264", M), cz(0.62, 0.36, 0.13, 20, 26, "5f666b", M), cz(0.62, 0.36, 0.14, 25.6, 26.6, "7d858a", M), cz(0.62, 0.36, 0.11, 26.2, 26.9, "2c2f31", O)]
	out += [stick(Vector3(0.12, 0.9, 2), Vector3(0.4, 0.98, 2), 0.035, 0.035, PINE3), stick(Vector3(0.14, 0.98, 2), Vector3(0.42, 1.03, 2), 0.03, 0.03, PINE2)]
	return out


## 처마 밑의 빗물통
func make_barrel() -> Array:
	var out: Array = [cz(0.5, 0.5, 0.3, 0, 27, "3f6f8c", O)]
	for z: float in [1.0, 9.0, 17.0, 25.0]:
		out.append(cz(0.5, 0.5, 0.315, z, z + 1.8, "35607b", O))
	out += [cz(0.5, 0.5, 0.26, 26.4, 27.3, "16242c", O), b(0.62, 0.72, 0.68, 0.83, 5, 7.5, "c2a04e", M), b(0.63, 0.8, 0.67, 0.84, 3, 6, "a88a40", M)]
	return out


## 널로 짠 큰 상자
func make_chest() -> Array:
	var out: Array = []
	for i in 4:
		out.append(b(0.1, 0.16, 0.9, 0.84, i * 4.4, i * 4.4 + 4.1, [PINE2, PINE, "9a7346", PINE2][i], W, 0.01))
	for u: float in [0.1, 0.82]:
		out.append(b(u, 0.14, u + 0.08, 0.86, 0, 18, PINE3, W, 0.005))
	for i in 4:
		out.append(b(0.07, 0.13 + i * 0.185, 0.93, 0.305 + i * 0.185, 18, 21, [PINE, PINE2, PINE, "b28654"][i], W, 0.008))
	out += [b(0.2, 0.12, 0.26, 0.88, 20.6, 21.6, "4c5054", M), b(0.74, 0.12, 0.8, 0.88, 20.6, 21.6, "4c5054", M), b(0.45, 0.84, 0.55, 0.875, 12, 18.5, "b99a48", M), b(0.88, 0.4, 0.93, 0.6, 9, 11, "d8c79a", C)]
	return out


func make_fridge() -> Array:
	return [b(0.18, 0.18, 0.82, 0.78, 1, 48, "dfe3e2", O, 0.05), b(0.18, 0.76, 0.82, 0.83, 2, 30, "eef0ee", O, 0.03), b(0.18, 0.76, 0.82, 0.83, 31, 47.5, "eef0ee", O, 0.03),
		b(0.23, 0.83, 0.265, 0.865, 17, 28, "9aa1a5", M), b(0.23, 0.83, 0.265, 0.865, 33, 40, "9aa1a5", M), b(0.2, 0.2, 0.8, 0.8, 0, 2, "3a3d40", O), b(0.55, 0.83, 0.7, 0.835, 38, 43, "c94f43", O), b(0.6, 0.83, 0.74, 0.835, 20, 26, "e8d27a", O), b(0.3, 0.3, 0.62, 0.6, 48, 53, "9a7346", W, 0.01)]


## 자동차 배터리를 나란히 이은 축전지
func make_bank() -> Array:
	var out: Array = [b(0.1, 0.2, 0.9, 0.82, 0, 4, PINE3, W, 0.01)]
	for i in 3:
		for k in 2:
			var u := 0.13 + i * 0.25
			var v := 0.23 + k * 0.29
			out += [b(u, v, u + 0.23, v + 0.26, 4, 16, ["3a4148", "2e4a66", "3a4148"][(i + k) % 3], O, 0.015), b(u, v, u + 0.23, v + 0.26, 15.6, 17, "23272b", O, 0.01), cz(u + 0.06, v + 0.13, 0.024, 17, 20, "b0413a", M), cz(u + 0.17, v + 0.13, 0.024, 17, 20, "7a8085", M)]
	for k in 2:
		out.append(stick(Vector3(0.3, 0.36 + k * 0.29, 20), Vector3(0.44, 0.36 + k * 0.29, 20), 0.014, 0.014, "b0413a", O))
		out.append(stick(Vector3(0.55, 0.36 + k * 0.29, 20), Vector3(0.69, 0.36 + k * 0.29, 20), 0.014, 0.014, "1c1d20", O))
	return out


## 나팔 달린 전축
func make_phono() -> Array:
	return [b(0.16, 0.18, 0.84, 0.82, 4, 24, "6a4430", W, 0.02), b(0.13, 0.15, 0.87, 0.85, 22.5, 25, "7d5238", W, 0.01), b(0.18, 0.2, 0.25, 0.27, 0, 5, "4a2e20", W), b(0.75, 0.73, 0.82, 0.8, 0, 5, "4a2e20", W), b(0.18, 0.73, 0.25, 0.8, 0, 5, "4a2e20", W),
		b(0.24, 0.82, 0.48, 0.835, 8, 20, "3a2a20", C), b(0.52, 0.82, 0.76, 0.835, 8, 20, "3a2a20", C), cz(0.5, 0.52, 0.28, 25, 26, "1a1b1e", O), cz(0.5, 0.52, 0.09, 26, 26.4, "c05a3a", O),
		stick(Vector3(0.78, 0.26, 25), Vector3(0.78, 0.26, 30), 0.025, 0.025, "b8bcc0", M), stick(Vector3(0.78, 0.26, 29.5), Vector3(0.58, 0.5, 27), 0.012, 0.012, "b8bcc0", M),
		stick(Vector3(0.24, 0.2, 25), Vector3(0.24, 0.2, 43), 0.025, 0.03, "a8843c", M)] + range(9).map(func(i: int) -> Array: return cv(0.24, 0.18 + i * 0.035, 0.22 + i * 0.035, 43, 0.035 + i * i * 0.0028, "c9a24a" if i % 8 else "e0bc62", M)) + [cv(0.24, 0.495, 0.502, 43, 0.17, "5a4218", O)]


## 말리는 틀과 장독
func make_rack() -> Array:
	var out: Array = []
	for u: float in [0.08, 0.92]:
		out += [stick(Vector3(u, 0.26, 0), Vector3(u, 0.36, 41), 0.03, 0.025, PINE3), stick(Vector3(u, 0.5, 0), Vector3(u, 0.36, 41), 0.03, 0.025, PINE2)]
	out += [stick(Vector3(0.03, 0.36, 40), Vector3(0.97, 0.36, 40), 0.025, 0.025, PINE), stick(Vector3(0.06, 0.42, 22), Vector3(0.94, 0.42, 22), 0.018, 0.018, PINE2)]
	for j: Array in [[0.34, 0.8, 0.17, 17.0], [0.68, 0.82, 0.13, 13.0]]:
		var z: float = j[3]
		out += [cz(j[0], j[1], j[2] * 0.72, 0, z * 0.3, "4e2c22", O), ball(j[0], j[1], j[2], 0, z, "5f382a", G), cz(j[0], j[1], j[2] * 0.62, z * 0.86, z + 1.0, "6d4334", O), cz(j[0], j[1], j[2] * 0.72, z + 0.6, z + 2.6, "7d5040", O), cz(j[0], j[1], j[2] * 0.2, z + 2.4, z + 4.2, "7d5040", O)]
	return out


func make_trough() -> Array:
	return [b(0.06, 0.24, 0.94, 0.3, 4, 13, PINE2, W, 0.01), b(0.06, 0.7, 0.94, 0.76, 4, 13, PINE, W, 0.01), b(0.06, 0.26, 0.12, 0.74, 4, 13, PINE2, W, 0.01), b(0.88, 0.26, 0.94, 0.74, 4, 13, PINE3, W, 0.01), b(0.1, 0.28, 0.9, 0.72, 4, 10, "c2a04e", C, 0.02),
		b(0.12, 0.22, 0.2, 0.78, 0, 5, PINE3, W), b(0.8, 0.22, 0.88, 0.78, 0, 5, PINE3, W)]
