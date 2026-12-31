extends SceneTree
## 기술 창과 머리 위 글에 쓰는 아이콘 굽기 → assets/art/skills.png, skills.json
## 그림은 game-icons.net의 아이콘이에요 (CC BY 3.0. 만든 사람들은 tools/licenses.gd에 적어요).
##   curl -L https://registry.npmjs.org/@iconify-json/game-icons/-/game-icons-1.2.4.tgz | tar -xz -C <폴더>
##   godot --headless --path . -s tools/art/skill_icons.gd -- <폴더>/package/icons.json
##   godot --headless --path . --import
## 작게 줄여 그리므로 skills.png.import의 mipmaps/generate는 true로 둬요.

const CELL := 112                 # 한 칸
const PAD := 8                    # 줄였을 때 옆 그림이 번지지 않게 두는 틈
const COLS := 12

## 이름 → 원래 아이콘. 기술은 기술 id, 갈래는 tree_, 길은 path_, 탈것은 v_, 특성은 t_
const ICONS := {
	"tree_freerun": "run", "tree_might": "strong", "tree_gun": "pistol-gun", "tree_stealth": "hood", "tree_engineer": "auto-repair", "tree_trade": "cash", "tree_life": "camp-cooking-pot", "tree_medic": "caduceus", "tree_mind": "brain",
	"tree_blade": "machete", "tree_spear": "stone-spear", "tree_blunt": "wood-club", "tree_axe": "wood-axe",
	"quick_vault": "jump-across", "climber": "stairs", "roll": "acrobatic", "pipe": "pipes", "long_jump": "rope-bridge", "zipline": "ropeway",
	"path_freerun0": "sprint", "swift": "running-shoe", "deep_breath": "lungs", "unstoppable": "running-ninja",
	"path_freerun1": "cat", "cat_land": "falling", "high_pipe": "biceps", "rigger": "rope-coil",
	"tough": "abdominal-armor", "stout_legs": "leg", "bare_fist": "punch", "sure_feet": "kneeling", "steady_aim": "human-target",
	"path_might0": "muscle-up", "thick_skin": "heart-shield", "iron_body": "body-height", "last_stand": "enrage",
	"path_gun0": "winchester-rifle", "snap_shot": "reload-gun-barrel", "hard_hit": "heavy-bullets", "cold_hand": "headshot",
	"strong_back": "backpack", "path_might1": "push", "push_off": "shield-bash", "iron_arm": "biceps", "ram": "charging-bull",
	"fast_mag": "machine-gun-magazine", "ammo_eye": "ammo-box", "steady_wrist": "fist", "walk_shot": "walk",
	"path_gun1": "crosshair", "far_eye": "binoculars", "punch_through": "supersonic-bullet", "first_round": "arrow-scope",
	"clean_cut": "quick-slash", "light_wrist": "sword-spin", "tendon": "bleeding-wound", "hush_blade": "speaker-off", "whetting": "stone-wheel", "fine_carving": "meat-cleaver", "quick_draw": "running-ninja",
	"cut_storm": "spinning-blades", "blood_scent": "blood", "blade_dance": "dervish-swords", "thousand_cuts": "atomic-slashes",
	"path_blade0": "gladius", "path_blade1": "two-handed-sword", "gap_cut": "sword-brandish", "deflect": "shield-reflect", "riposte": "riposte", "iron_curtain": "bordered-shield",
	"deep_cut": "sword-wound", "cut_in_two": "serrated-slash", "turn_aside": "sword-clash", "one_stroke": "thunder-blade",
	"shield_slam": "shield-impact", "steady_wall": "guards", "shield_charge": "charging-bull", "payback": "shield-opposition",
	"hurl": "magic-axe", "true_flight": "arrow-scope", "snatch_up": "return-arrow", "through_axe": "battered-axe",
	"throat_cut": "dripping-knife", "stalk": "cat", "one_breath": "mute", "one_point": "heart-stake",
	"long_thrust": "spear-feather", "firm_stance": "pikeman", "oiled_shaft": "wood-stick", "measure": "path-distance", "pin_foot": "nailed-foot", "light_thrust": "thrown-spear", "boar_spear": "boar",
	"path_spear0": "pierced-body", "skewer": "spear-hook", "deep_flesh": "pierced-heart", "lunge": "sprint", "run_through": "barbed-spear",
	"path_spear1": "closed-doors", "brace": "foot-plaster", "tip_push": "push", "doorman": "doorway", "spear_wall": "spears",
	"full_weight": "weight-crush", "firm_grip": "hand-grip", "ring_head": "knocked-out-stars", "tough_haft": "baseball-bat", "knee_break": "knee-cap", "dent": "armor-downgrade", "smith_hand": "anvil-impact",
	"path_blunt0": "broken-bone", "bone_break": "crossed-bones", "home_run": "cricket-bat", "crown": "skull-crack", "wrecker": "broken-wall",
	"path_blunt1": "bowling-strike", "wide_swing": "spinning-sword", "domino": "domino-tiles", "earthshake": "quake-stomp", "berserk": "shouting",
	"split_blow": "axe-swing", "lumber_arm": "logging", "shoulder_log": "log", "spare_edge": "sharp-axe", "door_axe": "fire-axe", "read_grain": "wood-pile", "topple_chop": "fall-down",
	"path_axe0": "hatchet", "path_axe1": "battle-axe", "coup": "battle-axe", "first_chop": "axe-in-log", "returning": "crossed-axes", "headsman": "guillotine",
	"timber": "tree-branch", "log_master": "planks", "ox_back": "bull", "forest_lord": "pine-tree",
	"thrifty": "meal", "dry_throat": "water-bottle",
	"stanch": "bleeding-wound", "saver": "medicines", "dosage": "pill", "mend": "sticking-plaster",
	"path_medic0": "healing", "steady_knife": "scalpel", "life_hand": "heart-beats",
	"path_medic1": "stiletto", "vital_spot": "anatomy", "nerve_cut": "brain-stem", "quiet_end": "dead-head", "herb_poison": "poison-bottle", "numbing": "snake-bite", "heart_stop": "broken-heart",
	"immune": "antibody", "herbal": "herbs-bundle", "last_cure": "health-increase",
	"quick_study": "light-bulb", "map_sense": "treasure-map", "fast_reader": "open-book", "book_sense": "book-pile", "memory": "bookmark",
	"path_mind0": "graduate-cap", "digest": "enlightenment", "side_look": "archive-research", "epiphany": "smart",
	"path_mind1": "compass", "neighbor": "path-distance", "far_sight": "spyglass", "head_atlas": "world",
	"soft_feet": "barefoot", "soft_hands": "hand", "shadow": "shadow-follower", "backstab": "backstab", "night_eyes": "night-vision",
	"path_stealth0": "domino-mask", "fade": "invisible", "feather": "feather", "nimble": "lock-picking",
	"path_stealth1": "cloak-dagger", "far_throw": "throwing-ball", "choke": "mute", "night_lord": "owl",
	"solid_wall": "brick-wall", "trap_maker": "wolf-trap", "fast_line": "gears", "railcar": "mine-wagon", "muffler": "speaker-off", "recycler": "recycle",
	"path_engineer0": "defensive-wall", "fast_build": "hammer-nails", "double_wall": "stone-wall", "endless_trap": "box-trap",
	"path_engineer1": "factory", "long_wire": "plug", "night_shift": "factory-arm", "car_doctor": "mechanic-garage",
	"bargain": "scales", "regulars": "thumb-up", "display": "shopping-cart", "word_of_mouth": "megaphone", "strongbox": "strongbox",
	"path_trade0": "shaking-hands", "smooth_talk": "conversation", "top_pay": "receive-money", "broker": "trade",
	"path_trade1": "shop", "big_spender": "shopping-bag", "famous": "public-speaker", "old_shop": "locked-chest",
	"warm_meal": "hot-meal", "clean_dress": "bandage-roll", "soil": "sprout", "carver": "meat-cleaver", "forager": "mushrooms",
	"path_life0": "house", "big_harvest": "wheat", "feast": "noodles", "home_rest": "bed",
	"path_life1": "campfire", "field_medic": "first-aid-kit", "tracker": "deer-head", "hale": "heart-plus",
	"v_drive": "city-car", "v_bike": "full-motorcycle-helmet", "v_sail": "sailboat", "v_heli": "helicopter", "v_plane": "commercial-airplane",
	"t_sturdy": "muscle-up", "t_strong_arms": "weight-lifting-up", "t_marksman": "target-shot", "t_quick_reload": "reload-gun-barrel", "t_brawler": "high-punch",
	"t_knife_hand": "plain-dagger", "t_endurance": "heart-shield", "t_first_aid": "medical-pack", "t_fast_healer": "heart-plus", "t_woodwork": "wood-beam",
	"t_quiet_hands": "hand", "t_tool_care": "toolbox", "t_porter": "backpack", "t_big_pack": "backpack", "t_scrap_eye": "cog", "t_machinist": "factory-arm",
	"t_quiet_engine": "speaker-off", "t_wiring": "plug", "t_good_cook": "hot-meal", "t_green_thumb": "plant-seed", "t_long_runner": "run", "t_fast_feet": "sprint",
	"t_quick_hands": "stopwatch", "t_sharp_eye": "dead-eye", "t_soft_step": "footsteps", "t_haggler": "scales", "t_friendly": "thumb-up", "t_trapper": "wolf-trap",
	"t_bouncer": "shield", "t_quick_learner": "brain", "t_hardened": "fist", "t_numb": "checked-shield", "t_lungs": "lungs", "t_scavenger": "basket",
	"t_scarred": "scar-wound", "t_iron_belly": "stomach", "t_musician": "guitar", "t_drinker": "beer-bottle", "t_downcast": "despair", "t_jumpy": "terror",
	"t_limber": "body-balance",
	"lock": "padlock", "done": "check-mark",
}


func _initialize() -> void:
	var from: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(OS.get_cmdline_user_args()[0]))["icons"]
	var slots := {}                # 원래 아이콘 → 몇째 칸 (같은 그림은 한 번만 구워요)
	var at := {}
	for id: String in ICONS:
		if not from.has(ICONS[id]):
			push_error("없는 아이콘: " + ICONS[id])
			quit(1)
			return
		if not slots.has(ICONS[id]):
			slots[ICONS[id]] = slots.size()
		at[id] = slots[ICONS[id]]
	var sheet := Image.create(COLS * CELL, ceili(slots.size() / float(COLS)) * CELL, false, Image.FORMAT_RGBA8)
	sheet.fill(Color(1, 1, 1, 0))
	var side := CELL - PAD * 2
	for name: String in slots:
		var one := Image.new()
		one.load_svg_from_string('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 512 512" width="512" height="512">%s</svg>' % String(from[name]["body"]).replace("currentColor", "#ffffff"), side / 512.0)
		one.convert(Image.FORMAT_RGBA8)
		var i: int = slots[name]
		sheet.blit_rect(one, Rect2i(0, 0, side, side), Vector2i(i % COLS * CELL + PAD, i / COLS * CELL + PAD))
	sheet.save_png("res://assets/art/skills.png")
	var out := FileAccess.open("res://assets/art/skills.json", FileAccess.WRITE)
	out.store_string(JSON.stringify({"cell": CELL, "pad": PAD, "cols": COLS, "at": at}))
	out.close()
	print("아이콘 %d개, 이름 %d개" % [slots.size(), at.size()])
	quit()
