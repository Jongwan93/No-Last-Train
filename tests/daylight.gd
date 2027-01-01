extends "res://tests/base.gd"
## 빛과 그림자에 관한 시험
## 해가 하늘을 돌아서 그림자의 길이와 쪽이 바뀌어요
func sun(m) -> void:
	var s: Sunshine = m.view.sun; var w = m.world; m.set_process(false); w.deep = false; w.darkness = 0.0; w.rain = 0.0; w.fog = 0.0
	s.update(10.0); var dawn := s.way; var gold := s.gold(); s.update(DayCycle.DAY_LEN * 0.5); var noon := s.way; ok(s.gold() < 0.01 and gold > 0.8, "golden only when low"); s.update(DayCycle.DAY_LEN - 10.0); var dusk := s.way
	ok(dawn.length() > noon.length() * 2.0 and dusk.length() > noon.length() * 2.0, "long, short, long: %.2f %.2f %.2f" % [dawn.length(), noon.length(), dusk.length()])
	ok(dawn.y > 0.0 and dusk.y < 0.0 and dawn.x > 0.0 and dusk.x > 0.0, "it swings round"); var clear := s.force; w.rain = 0.8; s.update(1800.0); ok(s.force < clear * 0.5, "faint in the rain"); w.rain = 0.0; w.deep = true; s.update(1800.0); ok(s.force == 0.0, "none below ground"); w.deep = false
	w.darkness = 1.0; s.update(1800.0); ok(s.force == 0.0, "none at night"); w.darkness = 0.0; s.update(200.0)
	# 큰 건물의 동쪽은 그늘이에요
	var hit := 0; var bare := 0
	for id in w.buildings:
		var r := Buildings.rect_of(w.buildings[id]); var at: Vector2 = (Vector2(r.end.x + 0.6, r.position.y + r.size.y * 0.6)) * WorldMap.TILE
		if w.roof_of(w.cell_of(at)) == 0 and w.roof_of(w.cell_of(at) - Vector2i(1, 0)) > 0: hit += int(s.shade_at(at) > 0.0); bare += 1
	ok(bare > 3 and hit == bare, "in the lee of every wall: %d of %d" % [hit, bare]); var o := yard(m, 9, 9); ok(s.casts(w.center_of(o + Vector2i(4, 4)), 0.0).size() == 1, "one shadow by day")
## 구역마다의 그림자 모양과, 내가 지은 집의 그림자
func casts(m) -> void:
	var s: Sunshine = m.view.sun; var w = m.world; m.set_process(false); s.update(300.0); var o := yard(m, 9, 9); var key: Vector2i = w.sector_key(o)
	var c := Sunshine.Cast.new(); s.add_child(c); s._make(m.view, key, c, 0); var n: int = c.mesh.pts.size(); ok(n > 20 and c.next == null, "%d points" % n)
	Carpentry.raise(w, o + Vector2i(3, 3), Vector2i.UP, "wall", "wood"); Carpentry.lay(w, o + Vector2i(3, 3), "roof"); s._make(m.view, key, c, 0); var more: int = c.mesh.pts.size(); ok(more > n, "my own wall and roof: %d" % more)
	Carpentry.raise(w, o + Vector2i(5, 3), Vector2i.UP, "mesh", "wood"); s._make(m.view, key, c, 0); ok(c.mesh.pts.size() == more, "none under a wire fence")
	s._make(m.view, key, c, 1); var rounds := 1
	while c.next != null and rounds < 5000: s._make(m.view, key, c, 1); rounds += 1
	ok(rounds > 1 and c.mesh.pts.size() == more, "the same in %d little bites" % rounds)
## 밤에는 가까운 등불 둘이 그림자를 드리워요
func lamps(m) -> void:
	var s: Sunshine = m.view.sun; var w = m.world; m.set_process(false); w.darkness = 1.0; s.update(5000.0); var at: Vector2 = w.center_of(yard(m, 5, 5)); var here: Vector2 = w.iso(at)
	s.lamps = []; ok(s.casts(at, 0.0).is_empty(), "none in the dark"); s.lamps = [[here + Vector2(-100, 0), 300.0, 1.0], [here + Vector2(0, -80), 300.0, 0.8], [here + Vector2(150, 40), 300.0, 0.4], [here + Vector2(900, 0), 300.0, 1.0]]
	var all := s.casts(at, 0.0); ok(all.size() == 2 and all[0][0].x > 0.0 and all[0][1] >= all[1][1], "the two strongest: %s" % [all])
	var g: Glare = m.glare; g.tracer(at, at + Vector2(200, 0), 0.0); g.explode(at, 60.0); g.update(0.016, s.lamps, m.torch, 0.0); ok(g._flash.size() >= 2 and g._pool.any(func(l: PointLight2D) -> bool: return l.enabled), "a flash of light")
	for i in 80: g.explode(at, 60.0)
	for i in 120: g.update(0.05, s.lamps, m.torch, 0.0)
	ok(g._flash.is_empty() and not g._pool.any(func(l: PointLight2D) -> bool: return l.enabled), "that dies away")
## 벽과 길의 때: 그림이 다 있고, 늘 같은 모습이고, 사람이 사는 곳은 덜 더럽고, 낡은 길은 막히지 않아요
func grime(m) -> void:
	var v: IsoView = m.view; m.set_process(false); var lack: Array = []
	for k: Array in [["leak", 6], ["rustrun", 3], ["peel", 5], ["crack", 5], ["soot", 2], ["moss", 4], ["rcrack", 7], ["hole", 3], ["puddle", 4], ["oil", 3], ["litter", 6], ["rubble", 4], ["leaves", 3]]:
		for i: int in k[1]:
			if not Art.has("g_%s%d" % [k[0], i]): lack.append("%s%d" % [k[0], i])
	ok(lack.is_empty(), "every picture is there %s" % [lack])
	var street := func(kept: int) -> PackedVector2Array:
		var g := IsoView.Mesh2.new()
		for x in range(0, 64): for y in range(0, 64): g.marks.append(Vector3i(x, y, kept))
		Grime.spread(v, g); ok(g.marks.is_empty() or kept > 9, "each cell once"); return g.pts
	var a: PackedVector2Array = street.call(0); ok(a.size() > 600 and a == street.call(0), "the same every time: %d points" % a.size()); ok(street.call(2).size() < a.size(), "tidier where people live")
	var side := func(kept: bool) -> Array:
		var g := IsoView.Mesh2.new()
		for i in 40: Grime.wall(g, "brick", false, Vector2(i * 32.0, i * 16.0), 0.5, 216.0, i, 40, 77, Color.WHITE, kept)
		var sum := 0.0
		for c in g.cols: sum += c.a
		return [g.pts.size(), sum, g.pts]
	var old: Array = side.call(false); var home: Array = side.call(true); ok(old[0] > 400 and home[1] < old[1] * 0.85, "walls: %d points, %.0f against %.0f" % [old[0], home[1], old[1]])
	var high := 0.0
	for p: Vector2 in old[2]: high = minf(high, p.y - p.x * 0.5)
	ok(high >= -217.0, "nothing hangs above the roof: %.0f" % high)
