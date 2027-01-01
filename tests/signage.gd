extends "res://tests/people.gd"
## 제각각인 간판과 벽보 (signage.gd, traces.gd, tools/art/shops.py)
func run() -> void:
	await process_frame
	call(OS.get_cmdline_user_args()[0])
## 상가 벽의 간판: 크기와 높이가 저마다 다르고, 볼 때마다 같은 자리에 있어요
func walls() -> void:
	ok(Signage.ready(), "the signs are there"); var same := 0; var all := {}; var long := 0; var n := 0
	for i in 40:
		var b := {"x": 100 + i * 31, "y": 77 + i * 17, "w": 12, "h": 9, "roof": 5, "type": "mall"}; var rows := {}; var sizes := {}; var high := {}
		for right in [false, true]:
			var span := 9 if right else 12; var cells: Array = Signage.wall(b, right, span, 5); ok(cells.size() == span, "a list for each cell") if i == 0 else null
			for c in cells: for e in c:
				if e[3] > 0.0: continue
				var size: Vector2 = Art.at(e[0])[2]; n += 1; all[e[0]] = true; rows[roundi(e[2])] = true; sizes[Vector2i(size)] = true; high[roundi(size.y)] = true
				if e[2] + size.y > WorldMap.height_of(5) + 1.0 and not e[6]: long += 1
		if rows.size() < 12 or sizes.size() < 12 or high.size() < 6: same += 1; print("too even ", i, " ", rows.size(), " ", sizes.size(), " ", high.size())
	ok(same == 0, "no two rows alike"); ok(n > 40 * 16, "%d signs on forty buildings" % n); ok(all.size() > 200, "%d different ones" % all.size()); ok(long == 0, "none above the roof")
	var one := {"x": 9, "y": 9, "w": 8, "h": 8, "roof": 4, "type": "mall"}; var was: Array = Signage.wall(one, false, 8, 4).duplicate(true); Signage._walls.clear(); ok(Signage.wall(one, false, 8, 4) == was, "the same signs every time")
	# 잘린 조각들을 이으면 빈틈없이 한 장이에요
	var sum := {}; for c in was: for e in c: if not e[6]: sum[e[0]] = sum.get(e[0], 0.0) + e[4] - e[3]
	ok(sum.values().all(func(v): return absf(v - 1.0) < 0.01), "cut and joined whole")
	var ads := {}; for x in 60: ads[Signage.screen({"x": x * 13, "y": x * 7}, x % 2 == 0)] = true
	ok(ads.size() >= 14 and ads.keys().all(func(i): return Art.has("screen_%d_a" % i) and Art.has("screen_%d_b" % i)), "%d pictures on the big screens" % ads.size())
	ok(Signage.screen(one, false) != Signage.screen(one, true), "two sides, two pictures"); print("DONE walls FAILS ", fails); quit(fails)
## 벽보: 나이에 맞는 사진, 한 벽에 같은 얼굴이 없고, 다른 전단도 있어요
func papers() -> void:
	Art.ready(); var rng := RandomNumberGenerator.new(); rng.seed = 5; var faces := {}; var bad := 0
	for i in 400:
		var t: Dictionary = Traces.missing(rng); faces[t["art"]] = true; var age := int(t["text"].split("\n")[2].split(", ")[1]); var group := int(t["art"].get_slice("_", 1))
		if not Art.has(t["art"]) or group != (0 if age < 13 else (1 if age < 36 else (2 if age < 58 else 3))) or t["text"].contains("교복") and (age < 13 or age > 18): bad += 1
	ok(faces.size() == 28 and bad == 0, "%d faces, each of the right age" % faces.size())
	var seen := {}; var six := {}; for i in 6: six[Traces.missing(rng, seen)["art"]] = true
	ok(six.size() == 6, "six on one wall, six faces"); var kinds := {}
	for i in 300: var t: Dictionary = Traces.flyer(rng); kinds[t["art"]] = true; bad += 0 if Art.has(t["art"]) and not t["text"].begins_with("찾습니다") else 1
	ok(kinds.size() == Traces.FLYERS.size() and bad == 0, "%d other handbills" % kinds.size()); print("DONE papers FAILS ", fails); quit(fails)
## 역의 화장실: 변기마다 칸막이가 있고, 세면대는 거울이 걸린 벽에 붙어 있어요
func stalls() -> void:
	Art.ready(); var p := Region.new(777); var n := 0; var bad := 0
	for st in p.stops.keys().slice(0, 6):
		var s := Sector.generate(p, Subway.down(st)); var row := []; var bare := 0
		for c in s.furniture:
			var f: Dictionary = s.furniture[c]
			if f["type"] == "stall": row.append(c); bad += int(f["rot"] != 0 or not s.is_open(c + Vector2i.DOWN))
			elif f["type"] == "toilet" and s.paving[(c.y - s.oy) * 64 + c.x - s.ox] == Subway.TOILET: bare += 1
			elif f["type"] == "sink" and s.paving[(c.y - s.oy) * 64 + c.x - s.ox] == Subway.TOILET: bad += int(f["rot"] != 3 or not s.is_open(c + Vector2i.RIGHT))
		n += int(row.size() == 6); bad += bare
	ok(n > 3 and bad == 0, "%d stations with six cubicles" % n)
	for id in ["stall", "stallb", "sink"]: for r in 4: ok(Art.has("f_%s/%d" % [id, r]), "%s %d" % [id, r]) if r == 0 or not Art.has("f_%s/%d" % [id, r]) else null
	# 가게와 사무실의 화장실: 칸막이와 세면대가 꼭 있고, 세면대는 낮게 그리는 앞쪽 벽에 걸리지 않아요
	var loos := 0; var none := 0; var low := 0; var shut := 0
	for i in 60:
		var s := Sector.new(Vector2i(40 + i, 40)); s.fill_rect(Rect2i(s.ox, s.oy, 64, 64), "."); s.stamp_solid(); var rng := RandomNumberGenerator.new(); rng.seed = i
		var r := Rect2i(s.ox + 8, s.oy + 8, 14 + i % 9, 12 + i % 5); Buildings.build(s, rng, r, ["office", "restaurant", "mall", "hospital"][i % 4], 2); shut += int(not Buildings._all_reachable(s, r))
		for q in s.buildings[0]["rooms"]["0"]:
			if q[4] != "restroom": continue
			var got := {"stall": 0, "sink": 0}; loos += 1
			for y in range(q[1], q[1] + q[3]): for x in range(q[0], q[0] + q[2]):
				var f: Dictionary = s.furniture.get(Vector2i(x, y), {})
				if got.has(f.get("type", "")): got[f["type"]] += 1; low += int(f["type"] == "sink" and x > q[0] and y > q[1])
			if got["stall"] == 0 or got["sink"] == 0: none += 1; print(q, got)
	print("loos %d, lacking %d, low %d, shut %d" % [loos, none, low, shut]); ok(loos > 20 and none == 0 and low == 0 and shut == 0, "restrooms have a cubicle and a basin")
	ok(Buildings.FURNITURE.has("stall"), "a cubicle is furniture"); print("DONE stalls FAILS ", fails); quit(fails)
