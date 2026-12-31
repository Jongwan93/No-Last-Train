extends "res://tests/base.gd"
## 사람의 생김새와 움직임에 관한 시험
## 그 사람을 그리고 무게를 실은 다음의 발에서 머리까지: [머리가 앞으로 쏠린 만큼, 키]
func stand_up(m, n: Node2D) -> Array:
	var v: IsoView = m.view; var mesh := IsoView.Mesh2.new(); var foot := v._iso(n.position); mesh.pts = PackedVector2Array([foot, foot + Vector2(0, -50)]); Gait.weigh(v, n, mesh, 0)
	return [mesh.pts[1].x - foot.x, foot.y - mesh.pts[1].y, mesh.pts[0].distance_to(foot)]
## 내딛으면 앞으로 쏠리고, 멈추면 뒤로 버티고, 맞거나 쏘거나 뛰어내리면 몸이 흔들려요
func weigh(m) -> void:
	var o := yard(m, 14, 9); var p = m.player; var v = m.view; m.set_process(false); v.set_process(false); p.set_process(false); m.zombies.process_mode = Node.PROCESS_MODE_DISABLED; p.position = m.world.center_of(o + Vector2i(4, 4)); p.look = Vector2(1, 0); p.set_meta("yaw", 0.0)
	stand_up(m, p); await process_frame; var way := Vector2(1, -1).normalized() * 3.0; var most := 0.0; var end := 0.0; var foot := 0.0
	for i in 60: p.position += way; var a := stand_up(m, p); most = maxf(most, a[0]); end = a[0]; foot = maxf(foot, a[2]); await process_frame
	ok(most > 1.0 and end < most * 0.6, "leans into the first steps: %.2f, then %.2f" % [most, end]); ok(foot < 0.01, "on planted feet"); var back := 0.0
	for i in 10: back = minf(back, stand_up(m, p)[0]); await process_frame
	ok(back < -1.0, "and rocks back when stopping: %.2f" % back); for i in 90: stand_up(m, p); await process_frame
	var tall := []; for i in 50: v._time = i * 0.1; tall.append(stand_up(m, p)[1]); await process_frame
	ok(tall.max() - tall.min() > 0.3 and tall.max() - tall.min() < 2.0, "breathes: %.2f" % (tall.max() - tall.min())); var calm: float = stand_up(m, p)[0]
	p.hurt_flash = 0.2; ok(stand_up(m, p)[0] < calm - 2.0, "flinches when hit"); p.hurt_flash = 0.0; await process_frame
	v.tracer(p.position, p.position + Vector2(100, -100), 0.0); ok(v.kick_of(p) > 0.9 and stand_up(m, p)[0] < calm - 1.0, "a gun shoves the shoulder"); v._time += 1.0; ok(v.kick_of(p) == 0.0, "and it passes")
	p.lift = 0.6; stand_up(m, p); await process_frame; p.lift = 0.0; ok(stand_up(m, p)[1] < 47.0, "knees give on landing: %.1f" % stand_up(m, p)[1]); for i in 60: stand_up(m, p); await process_frame
	ok(stand_up(m, p)[1] > 49.0, "and straighten"); p.sprinting = true; m.world.rain = 0.0; v._bits.clear()
	for i in 40: p.position += way * (-1.0 if i > 20 else 1.0); p.anim_phase += 0.3; stand_up(m, p); await process_frame
	ok(v._bits.size() >= 6, "dust under running feet: %d" % v._bits.size()); p.sprinting = false
	var z = m.make_zombie_at(p.position + Vector2(100, 0)); z.set_process(false); z.runs = false; var sway := []
	for i in 40: z.position += way * 0.4; z.anim_phase += 0.3; sway.append(stand_up(m, z)[0]); await process_frame
	ok(sway.max() - sway.min() > 2.0, "the dead lurch: %.1f" % (sway.max() - sway.min()))
