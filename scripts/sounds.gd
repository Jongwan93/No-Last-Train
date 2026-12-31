class_name Sounds
extends RefCounted
## 생존에 얽힌 소리들. sfx.gd의 파형 만드는 함수를 빌려 써요.


static func build(s: Sfx) -> void:
	# 잠긴 문과 자물쇠
	var clack := s._mix(s._tone(0.05, 420.0, 300.0, 3.0, 0.2), s._noise(0.04, 3.0, 0.7), 0.8)
	s.add("rattle", s._stream(s._join(s._join(clack, clack), clack), 0.35))
	s.add("toll", s._stream(s._mix(s._mix(s._tone(1.5, 392.0, 390.0, 2.2), s._tone(1.5, 940.0, 936.0, 3.2), 0.4), s._mix(s._tone(1.5, 196.0, 195.0, 1.6), s._tone(0.4, 1560.0, 1550.0, 6.0), 0.3), 0.45), 0.5))
	s.add("tick", s._stream(s._noise(0.018, 3.0, 0.9), 0.25))
	s.add("drip", s._stream(s._join(s._tone(0.02, 1500.0, 900.0, 3.0), s._tone(0.07, 820.0, 1500.0, 3.4)), 0.24))
	s.add("snap", s._stream(s._mix(s._noise(0.05, 4.0, 0.95), s._tone(0.05, 1500.0, 700.0, 3.0), 0.5), 0.4))
	s.add("pry", s._stream(s._tone(0.34, 170.0, 260.0, 0.8, 0.25, 1), 0.28))
	s.add("wire", s._stream(s._noise(0.07, 2.0, 0.95), 0.2))
	s.add("rustle", s._stream(s._join(s._join(s._noise(0.12, 1.4, 0.7), s._noise(0.07, 1.0, 0.1)), s._noise(0.16, 1.8, 0.55)), 0.2))      # 잎과 흙을 헤치는 소리
	# 활시위, 꽂히는 화살, 깡통 줄
	s.add("bow", s._stream(s._join(s._mix(s._tone(0.13, 210.0, 118.0, 2.6, 0.1), s._noise(0.05, 3.0, 0.4), 0.4), s._noise(0.14, 1.6, 0.16)), 0.5))
	s.add("xbow", s._stream(s._join(s._mix(s._tone(0.09, 150.0, 74.0, 2.6, 0.2), s._noise(0.05, 3.5, 0.75), 0.7), s._noise(0.1, 2.0, 0.2)), 0.6))
	s.add("nock", s._stream(s._join(s._noise(0.05, 2.0, 0.12), s._mix(s._tone(0.03, 620.0, 480.0, 3.0), s._noise(0.02, 4.0, 0.6), 0.6)), 0.18))
	s.add("thud", s._stream(s._mix(s._tone(0.07, 190.0, 90.0, 3.0, 0.2), s._noise(0.05, 3.5, 0.5), 0.7), 0.45))
	var cans := PackedFloat32Array()
	for hz: float in [1180.0, 860.0, 1420.0, 980.0, 1250.0, 790.0]:
		cans = s._join(cans, s._mix(s._mix(s._tone(0.075, hz, hz * 0.97, 2.4), s._tone(0.075, hz * 1.73, hz * 1.7, 3.0), 0.6), s._noise(0.05, 4.0, 0.8), 0.35))
	s.add("cans", s._stream(cans, 0.5))
	# 먹고 마시고 요리하기
	var gulp := s._tone(0.09, 210.0, 330.0, 1.4)
	s.add("gulp", s._stream(s._join(s._join(gulp, s._noise(0.06, 2.0, 0.05)), gulp), 0.4))
	var bite := s._noise(0.07, 2.4, 0.5)
	s.add("chew", s._stream(s._join(s._join(bite, s._noise(0.08, 1.0, 0.02)), bite), 0.3))
	s.add("sizzle", s._stream(s._noise(0.9, 0.5, 0.95), 0.12))
	s.add("whistle", s._stream(s._mix(s._tone(0.55, 2850.0, 2900.0, 0.8), s._tone(0.55, 2935.0, 2990.0, 0.8), 0.5), 0.3))      # 안전 요원의 호루라기: 가까운 두 음이 떨려요
	s.add("crackle", s._stream(s._join(s._noise(0.05, 4.0, 0.8), s._join(s._noise(0.09, 1.0, 0.03), s._noise(0.05, 4.0, 0.9))), 0.4))
	s.add("splash", s._stream(s._mix(s._noise(0.4, 1.8, 0.4), s._tone(0.2, 420.0, 180.0, 2.0), 0.3), 0.35))
	# 불과 소화기
	s.add("whoosh", s._stream(s._mix(s._noise(0.7, 1.5, 0.2), s._tone(0.4, 130.0, 60.0, 1.5, 0.5), 0.6), 0.9))
	s.add("spray", s._stream(s._noise(0.8, 0.6, 0.9), 0.3))
	# 재난 문자와 정전
	var beep := s._join(s._mix(s._tone(0.16, 853.0, 853.0, 0.05), s._tone(0.16, 960.0, 960.0, 0.05), 0.5), s._noise(0.05, 0.0, 1.0))
	s.add("notice", s._stream(s._join(s._join(beep, beep), s._join(beep, beep)), 0.3))
	s.add("blackout", s._stream(s._join(s._tone(0.5, 118.0, 118.0, 0.1), s._tone(0.9, 118.0, 24.0, 0.8)), 0.4))
	# 악기와 글씨
	var strum := PackedFloat32Array()
	for hz: float in [165.0, 247.0, 330.0, 415.0, 494.0, 330.0]:
		strum = s._join(strum, s._mix(s._tone(0.17, hz, hz, 1.2), s._tone(0.17, hz * 2.0, hz * 2.0, 2.2), 0.4))
	s.add("strum", s._stream(strum, 0.4))
	var reed := PackedFloat32Array()
	for hz: float in [523.0, 587.0, 659.0, 523.0]:
		reed = s._join(reed, s._mix(s._tone(0.25, hz, hz * 1.005, 0.2, 0.03), s._tone(0.25, hz * 1.5, hz * 1.5, 0.2), 0.4))
	s.add("harmonica", s._stream(reed, 0.26))
	s.add("write", s._stream(s._join(s._noise(0.12, 0.8, 0.8), s._join(s._noise(0.06, 1.0, 0.02), s._noise(0.16, 0.8, 0.7))), 0.12))
	# 라디오와 하늘
	s.add("static", s._stream(s._noise(0.7, 0.4, 0.8), 0.22))
	var thump := s._mix(s._tone(0.1, 88.0, 46.0, 1.6, 0.25), s._noise(0.1, 1.6, 0.22), 1.2)
	var gap := PackedFloat32Array()
	gap.resize(int(0.012 * Sfx.RATE))
	var rotor := s._join(thump, gap)
	s.add("rotor", s._stream(s._join(s._join(rotor, rotor), s._join(rotor, rotor)), 0.8))
	s.add("drone", s._stream(s._mix(s._tone(1.0, 118.0, 116.0, 0.06, 0.12, 1), s._tone(1.0, 123.0, 121.0, 0.06, 0.05, 1), 0.8), 0.4))
	# 꾀어내는 소리
	var trill := s._tone(0.045, 2300.0, 2250.0, 0.6)
	var ring := trill
	for i in 8:
		ring = s._join(ring, trill if i % 2 == 0 else s._tone(0.045, 1900.0, 1880.0, 0.6))
	s.add("ring", s._stream(ring, 0.34))
	s.add("crack", s._stream(s._mix(s._noise(0.07, 3.5, 0.95), s._tone(0.05, 300.0, 90.0, 3.0), 0.6), 0.6))
	s.add("clang", s._stream(s._join(s._tone(0.12, 640.0, 610.0, 2.2, 0.25), s._tone(0.16, 480.0, 470.0, 2.0, 0.3)), 0.4))
	s.add("airhorn", s._stream(s._mix(s._tone(0.7, 440.0, 436.0, 0.15, 0.04, 1), s._tone(0.7, 554.0, 550.0, 0.15, 0.04, 1), 0.8), 0.6))
	s.add("horn", s._stream(s._mix(s._tone(0.4, 392.0, 392.0, 0.12, 0.02, 1), s._tone(0.4, 494.0, 494.0, 0.12, 0.02, 1), 0.8), 0.5))
	s.add("siren", s._stream(s._join(s._tone(0.28, 960.0, 960.0, 0.15, 0.0, 1), s._tone(0.28, 720.0, 720.0, 0.15, 0.0, 1)), 0.4))
