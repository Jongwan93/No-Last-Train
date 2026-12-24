class_name Sounds
extends RefCounted
## 생존에 얽힌 소리들. sfx.gd의 파형 만드는 함수를 빌려 써요.


static func build(s: Sfx) -> void:
	# 기침: 짧게 두 번
	var one := s._mix(s._noise(0.12, 2.2, 0.35), s._tone(0.1, 190.0, 130.0, 2.0, 0.3), 0.7)
	s.add("cough", s._stream(s._join(one, one), 0.5))
	# 잠긴 문과 자물쇠
	var clack := s._mix(s._tone(0.05, 420.0, 300.0, 3.0, 0.2), s._noise(0.04, 3.0, 0.7), 0.8)
	s.add("rattle", s._stream(s._join(s._join(clack, clack), clack), 0.35))
	s.add("tick", s._stream(s._noise(0.018, 3.0, 0.9), 0.25))
	s.add("snap", s._stream(s._mix(s._noise(0.05, 4.0, 0.95), s._tone(0.05, 1500.0, 700.0, 3.0), 0.5), 0.4))
	s.add("pry", s._stream(s._tone(0.34, 170.0, 260.0, 0.8, 0.25, 1), 0.28))
	s.add("wire", s._stream(s._noise(0.07, 2.0, 0.95), 0.2))
	s.add("glass", s._stream(s._mix(s._noise(0.4, 2.6, 0.95), s._tone(0.3, 3100.0, 2300.0, 2.5, 0.3), 0.5), 0.55))
	s.add("siren", s._stream(s._join(s._tone(0.28, 960.0, 960.0, 0.15, 0.0, 1), s._tone(0.28, 720.0, 720.0, 0.15, 0.0, 1)), 0.4))
