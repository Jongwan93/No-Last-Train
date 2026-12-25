class_name Calls
extends RefCounted
## 짐승들의 울음과 기척을 파형으로 만들어요. 오래 걸려서 다른 스레드에서 돌아요 (wildlife.gd).

const RATE := 22050


static func bake(out: Dictionary) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 5252
	out["flap"] = _pack(_flap(r), 0.6)
	out["caw"] = _pack(_join(_voice(r, 0.26, [520.0, 610.0, 430.0], 0.55, 0.0), _gap(0.12), _voice(r, 0.3, [500.0, 590.0, 400.0], 0.6, 0.0)), 0.3)
	out["coo"] = _pack(_voice(r, 0.6, [340.0, 420.0, 330.0], 0.04, 14.0), 0.12)
	out["meow"] = _pack(_voice(r, 0.5, [520.0, 780.0, 560.0], 0.12, 4.0), 0.28)
	out["hiss"] = _pack(_breath(r, 0.45, 0.85), 0.35)
	out["squeak"] = _pack(_join(_voice(r, 0.07, [2600.0, 3300.0, 2500.0], 0.1, 0.0), _gap(0.05), _voice(r, 0.08, [2500.0, 3100.0, 2300.0], 0.1, 0.0)), 0.16)
	out["clatter"] = _pack(_clatter(r), 0.6)
	out["growl"] = _pack(_voice(r, 0.95, [78.0, 92.0, 70.0], 0.75, 27.0), 0.55)
	out["bark"] = _pack(_join(_voice(r, 0.13, [330.0, 420.0, 210.0], 0.6, 0.0), _gap(0.14), _voice(r, 0.15, [350.0, 430.0, 200.0], 0.6, 0.0)), 0.6)
	out["yelp"] = _pack(_join(_voice(r, 0.16, [900.0, 1250.0, 620.0], 0.2, 0.0), _gap(0.07), _voice(r, 0.2, [800.0, 1050.0, 520.0], 0.2, 0.0)), 0.35)
	out["bite"] = _pack(_join(_voice(r, 0.12, [210.0, 260.0, 120.0], 0.8, 40.0), _breath(r, 0.06, 0.5)), 0.6)
	out["snort"] = _pack(_join(_breath(r, 0.22, 0.3), _gap(0.05), _voice(r, 0.28, [95.0, 120.0, 80.0], 0.8, 33.0)), 0.6)
	out["squeal"] = _pack(_voice(r, 0.55, [950.0, 1350.0, 800.0], 0.45, 22.0), 0.32)
	out["scream"] = _pack(_join(_voice(r, 0.6, [430.0, 620.0, 380.0], 0.65, 9.0), _gap(0.35), _voice(r, 0.7, [440.0, 650.0, 350.0], 0.7, 9.0)), 0.5)
	# 동물원에서 나온 것들
	out["lion"] = _pack(_join(_voice(r, 1.5, [74.0, 128.0, 62.0], 0.82, 19.0), _gap(0.25), _join(_voice(r, 0.8, [82.0, 116.0, 60.0], 0.85, 20.0), _gap(0.3), _voice(r, 0.6, [78.0, 104.0, 58.0], 0.85, 20.0))), 0.75)
	out["trumpet"] = _pack(_join(_voice(r, 0.95, [360.0, 720.0, 520.0], 0.7, 26.0), _breath(r, 0.2, 0.3)), 0.5)
	# 기르는 짐승들
	out["cluck"] = _pack(_join(_voice(r, 0.09, [620.0, 760.0, 540.0], 0.3, 0.0), _gap(0.13), _join(_voice(r, 0.08, [600.0, 720.0, 520.0], 0.3, 0.0), _gap(0.1), _voice(r, 0.2, [640.0, 980.0, 620.0], 0.35, 0.0))), 0.2)
	out["rooster"] = _pack(_join(_join(_voice(r, 0.17, [600.0, 760.0, 700.0], 0.4, 0.0), _gap(0.05), _voice(r, 0.2, [720.0, 900.0, 820.0], 0.4, 0.0)), _gap(0.04), _voice(r, 0.95, [850.0, 1120.0, 560.0], 0.42, 7.0)), 0.42)
	out["chirp"] = _pack(_join(_voice(r, 0.06, [3200.0, 3900.0, 2900.0], 0.02, 0.0), _gap(0.11), _voice(r, 0.06, [3300.0, 4000.0, 3000.0], 0.02, 0.0)), 0.1)
	out["moo"] = _pack(_voice(r, 1.5, [118.0, 176.0, 128.0], 0.42, 5.0), 0.55)
	out["oink"] = _pack(_join(_voice(r, 0.17, [165.0, 235.0, 150.0], 0.8, 31.0), _gap(0.11), _voice(r, 0.22, [170.0, 250.0, 140.0], 0.8, 34.0)), 0.42)
	out["baa"] = _pack(_voice(r, 0.85, [330.0, 385.0, 310.0], 0.35, 11.0), 0.34)
	out["neigh"] = _pack(_join(_voice(r, 1.15, [760.0, 1050.0, 420.0], 0.4, 10.5), _breath(r, 0.3, 0.3)), 0.4)
	out["whine"] = _pack(_join(_voice(r, 0.32, [720.0, 1050.0, 800.0], 0.05, 6.0), _gap(0.12), _voice(r, 0.42, [760.0, 1100.0, 640.0], 0.05, 6.0)), 0.16)
	out["hoof"] = _pack(_hooves(r), 0.5)
	out["wade"] = _pack(_splash(r), 0.5)


## 말발굽: 짧게 이어지는 둔한 울림
static func _hooves(r: RandomNumberGenerator) -> PackedFloat32Array:
	var n := int(0.32 * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	for at: float in [0.0, 0.085, 0.17]:
		var from := int(at * RATE)
		var hz := r.randf_range(150.0, 210.0)
		var y := 0.0
		for i in int(0.09 * RATE):
			if from + i >= n:
				break
			var t := float(i) / RATE
			y += (r.randf_range(-1.0, 1.0) - y) * 0.3
			out[from + i] += (sin(TAU * hz * t) * exp(-t * 46.0) + y * exp(-t * 130.0) * 1.3) * 0.7
	return out


## 물을 헤치는 발: 둔하게 가르는 소리와 뒤에 남는 방울
static func _splash(r: RandomNumberGenerator) -> PackedFloat32Array:
	var n := int(0.42 * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var y := 0.0
	var z := 0.0
	for i in n:
		var t := float(i) / RATE
		y += (r.randf_range(-1.0, 1.0) - y) * lerpf(0.34, 0.1, minf(1.0, t / 0.3))
		z += (y - z) * 0.04
		out[i] = (y - z) * minf(1.0, t / 0.03) * exp(-t * 9.0) * 1.6
	for k in 7:
		var from := int(r.randf_range(0.08, 0.34) * RATE)
		var hz := r.randf_range(520.0, 1300.0)
		for i in int(0.05 * RATE):
			if from + i >= n:
				break
			var t := float(i) / RATE
			out[from + i] += sin(TAU * hz * (1.0 + 5.0 * t) * t) * exp(-t * 70.0) * r.randf_range(0.10, 0.13)
	return out


static func _pack(a: PackedFloat32Array, volume: float) -> AudioStreamWAV:
	return Sfx.pack(a, volume, RATE, false)


static func _gap(dur: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(int(dur * RATE))
	return out


static func _join(a: PackedFloat32Array, b: PackedFloat32Array, c := PackedFloat32Array()) -> PackedFloat32Array:
	var out := a.duplicate()
	out.append_array(b)
	out.append_array(c)
	return out


## 목소리: 높이가 세 점(처음, 가운데, 끝)을 지나가요. rough = 거친 정도, shake = 떨림의 빠르기(Hz)
static func _voice(r: RandomNumberGenerator, dur: float, f: Array, rough: float, shake: float) -> PackedFloat32Array:
	var n := int(dur * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var ph := 0.0
	var y := 0.0
	var low := 0.0
	for i in n:
		var t := float(i) / n
		var hz: float = lerpf(f[0], f[1], smoothstep(0.0, 0.4, t)) if t < 0.4 else lerpf(f[1], f[2], smoothstep(0.4, 1.0, t))
		if shake > 0.0:
			hz *= 1.0 + 0.05 * sin(TAU * shake * t * dur)
		ph += hz / RATE
		var saw := fmod(ph, 1.0) * 2.0 - 1.0
		var s := lerpf(sin(TAU * ph) + 0.4 * sin(TAU * ph * 2.0) + 0.2 * sin(TAU * ph * 3.0), saw * 1.2 + r.randf_range(-0.8, 0.8), rough)
		# 목과 입에서 울리는 만큼 깎아요
		y += (s - y) * clampf(hz * 7.0 / RATE, 0.1, 0.8)
		low += (y - low) * 0.012
		var env := minf(1.0, t * dur / 0.012) * pow(1.0 - t, 0.6)
		if shake > 12.0:
			env *= 0.6 + 0.4 * sin(TAU * shake * t * dur)
		out[i] = clampf((y - low) * env, -1.0, 1.0)
	return out


static func _breath(r: RandomNumberGenerator, dur: float, sharp: float) -> PackedFloat32Array:
	var n := int(dur * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var y := 0.0
	var low := 0.0
	for i in n:
		var t := float(i) / n
		y += (r.randf_range(-1.0, 1.0) - y) * sharp
		low += (y - low) * 0.1
		out[i] = (y - low) * minf(1.0, t * 12.0) * pow(1.0 - t, 1.3) * 1.3
	return out


## 여러 마리가 한꺼번에 푸드덕거려요
static func _flap(r: RandomNumberGenerator) -> PackedFloat32Array:
	var n := int(1.5 * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	for b in 9:
		var at := r.randf() * 0.35
		var gap := r.randf_range(0.062, 0.085)
		var loud := r.randf_range(0.25, 0.6)
		while at < 1.35:
			var from := int(at * RATE)
			var y := 0.0
			for i in int(0.045 * RATE):
				if from + i >= n:
					break
				var t := i / (0.045 * RATE)
				y += (r.randf_range(-1.0, 1.0) - y) * 0.22
				out[from + i] += y * sin(PI * t) * loud * (1.0 - at / 1.5)
			at += gap * r.randf_range(0.9, 1.1)
	return out


## 깡통과 병이 굴러떨어져요
static func _clatter(r: RandomNumberGenerator) -> PackedFloat32Array:
	var n := int(0.9 * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var at := 0.0
	while at < 0.7:
		var hz := r.randf_range(700.0, 2300.0)
		var loud := r.randf_range(0.3, 0.7) * (1.0 - at)
		var from := int(at * RATE)
		for i in int(0.14 * RATE):
			if from + i >= n:
				break
			var t := float(i) / RATE
			out[from + i] += (sin(TAU * hz * t) * 0.6 + sin(TAU * hz * 2.76 * t) * 0.4) * exp(-t * 34.0) * loud
		at += r.randf_range(0.04, 0.16)
	return out
