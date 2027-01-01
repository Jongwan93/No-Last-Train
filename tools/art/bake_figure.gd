extends SceneTree
## 몸 상태 창의 모형과 소지품 창의 큰 사람, 옷 그림을 구워요. figure.py가 줄여서 한 장에 모아요.
##   godot --path . -s <이 파일의 전체 경로> -- 저장할폴더 [이름,이름]     (창이 잠깐 떠요)
##   godot --path . -s <이 파일의 전체 경로> -- 저장할폴더 [이름,이름 또는 all] 자세,자세 [lady]   (또는 all. 무기를 쥔 자세를 구워요. 그다음 python tools/art/pose_pack.py)
const PX := 500.0                  # 1미터가 몇 픽셀인지 (다 구운 그림 기준)
const SS := 3
const CELL := Vector2(1.0, 1.92)     # figure.gdshader, figure.py와 같아요
## 이름은 gear.gd의 옷 이름과 같아요. _가 붙은 가방은 앞으로 온 멜빵이에요
const LAYERS := {"nude": 0, "doll": 1, "parts": 2, "shirt": 10,
	"jacket": 11, "raincoat": 12, "fleece": 13, "vest": 14, "riot": 15, "tirevest": 16, "platevest": 17, "furcoat": 18, "sealsuit": 19, "sealarmy": 73,
	"jeans": 20, "cargo": 21, "leatherpants": 22, "sneakers": 25, "workboots": 26, "armyboots": 27, "moccasins": 28, "shinguard": 30, "ironshin": 31,
	"gloves": 35, "tapeglove": 36, "watch": 37, "pads": 40, "ironpads": 41, "scarf": 45, "chainneck": 46,
	"helmet": 50, "hardhat": 51, "armyhelmet": 52, "potlid": 53, "furhat": 54, "glasses": 55, "goggles": 56, "dustmask": 57, "gasmask": 58, "beard": 63, "beard2": 64,
	"schoolbag": 65, "hikebag": 66, "armybag": 67, "schoolbag_": 68, "hikebag_": 69, "armybag_": 70, "hidebag": 71, "hidebag_": 72,
	"h_buzz": 80, "h_crop": 81, "h_comma": 82, "h_quiff": 83, "h_part": 84, "h_curl": 85, "h_shag": 86, "h_bob": 87, "h_bang": 88, "h_perm": 89, "h_long": 90, "h_wave": 91, "h_half": 92, "h_pony": 93, "h_bun": 94, "h_braid": 95,
	"policeshirt": 100, "guardshirt": 101, "firecoat": 102, "fatigues": 103, "labcoat": 104, "scrubs": 105, "flannel": 106, "safetyvest": 107, "overalls": 108, "linejacket": 109, "chefcoat": 110, "bibs": 111, "courier": 112, "tracktop": 113, "leotard": 114, "hoodie": 115, "darkhood": 116, "waistcoat": 117, "huntvest": 118, "blazer": 119,
	"slacks": 130, "firepants": 131, "camopants": 132, "scrubpants": 133, "dresspants": 134, "overallpants": 135, "chefpants": 136, "trackpants": 137, "dressshoes": 145, "rubberboots": 146, "fireboots": 147,
	"policecap": 150, "guardcap": 151, "firehelmet": 152, "fieldcap": 153, "toque": 154, "strawhat": 155, "couriercap": 156, "beanie": 157, "huntcap": 158}
const FALLS := ["h_long", "h_wave", "h_half", "h_pony", "h_braid", "h_perm"]      # 옷 위로 넘어오는 머리

## 칸에 넣을 그림은 옷만 따로, 잘 보이는 쪽으로 돌려서 구워요. [옆, 위]
const TURN := {"policecap": [0.5, 0.12], "guardcap": [0.5, 0.12], "firehelmet": [0.5, 0.12], "fieldcap": [0.5, 0.12], "toque": [0.5, 0.08], "strawhat": [0.5, 0.2], "couriercap": [0.5, 0.12], "beanie": [0.5, 0.08], "huntcap": [0.5, 0.12], "dressshoes": [0.75, 0.35], "rubberboots": [0.7, 0.15], "fireboots": [0.7, 0.15],
	"sealsuit": [0.4, 0.05], "sealarmy": [0.4, 0.05], "sneakers": [0.75, 0.35], "workboots": [0.7, 0.2], "armyboots": [0.7, 0.15], "moccasins": [0.75, 0.35], "furhat": [0.5, 0.08], "hidebag": [2.65, 0.15], "helmet": [0.5, 0.12], "hardhat": [0.5, 0.15], "armyhelmet": [0.5, 0.1], "potlid": [0.45, 0.05],
	"glasses": [0.35, 0.1], "goggles": [0.35, 0.1], "dustmask": [0.4, 0.1], "gasmask": [0.35, 0.05], "scarf": [0.2, 0.1], "chainneck": [0.2, 0.15], "schoolbag": [2.65, 0.15], "hikebag": [2.65, 0.15], "armybag": [2.65, 0.15]}


const ARMS := ["nude", "shirt", "jacket", "raincoat", "fleece", "riot", "furcoat", "sealsuit", "sealarmy", "gloves", "tapeglove", "watch",
	"policeshirt", "guardshirt", "firecoat", "fatigues", "labcoat", "scrubs", "flannel", "safetyvest", "overalls", "linejacket", "chefcoat", "bibs", "courier", "tracktop", "hoodie", "darkhood", "waistcoat", "huntvest", "blazer"]      # 무기 앞으로 나오는 손과 소매
const STRIPS := 6                  # 한 장을 나눠 구워서 그래픽 카드가 오래 멈추지 않게


## 여자의 몸은 이름 끝에 _w가 붙어요
## 자세마다 모든 옷을. 뒤에 _f가 붙은 것은 무기보다 앞에 오는 손과 팔이에요
func _poses(args: PackedStringArray, view: SubViewport, mat: ShaderMaterial, r: ColorRect) -> void:
	var book = load(get_script().resource_path.get_base_dir() + "/poses.gd")
	var all: Dictionary = book.all()
	view.size = Vector2i(roundi(CELL.x * PX * SS), roundi(CELL.y * PX * SS) / STRIPS)
	r.size = view.size
	mat.set_shader_parameter("posed", true)
	mat.set_shader_parameter("alone", false)
	mat.set_shader_parameter("yaw", 0.0)
	mat.set_shader_parameter("pitch", 0.0)
	mat.set_shader_parameter("cell", Vector2(CELL.x, CELL.y / STRIPS))
	var tail := "_w" if mat.get_shader_parameter("lady") else ""
	for one: String in (all.keys() if args[2] == "all" else Array(args[2].split(","))):
		book.feed(mat, all[one])
		var id := one + tail
		DirAccess.make_dir_recursive_absolute(args[0] + "/" + id)
		for name: String in LAYERS:
			if name in ["doll", "parts"] or not (args[1] == "all" or name in args[1].split(",") or args[1] == "hair" and name.begins_with("h_")):
				continue
			var ways: Array = ["", "_f"] if name in ARMS else [""]
			if name.begins_with("h_"):                   # _s = 윤기
				ways = ["", "_s", "_f", "_fs"] if name in FALLS else ["", "_s"]
			for way: String in ways:
				mat.set_shader_parameter("layer", LAYERS[name])
				mat.set_shader_parameter("near_only", way.begins_with("_f"))
				mat.set_shader_parameter("sheen", way.ends_with("s"))
				var out: Image
				for i in STRIPS:
					mat.set_shader_parameter("mid", Vector2(0.0, 0.93 + CELL.y * 0.5 - (i + 0.5) * CELL.y / STRIPS))
					await process_frame
					await RenderingServer.frame_post_draw
					var im := view.get_texture().get_image()
					if out == null:
						out = Image.create(im.get_width(), im.get_height() * STRIPS, false, im.get_format())
					out.blit_rect(im, Rect2i(Vector2i.ZERO, im.get_size()), Vector2i(0, i * im.get_height()))
				out.save_png("%s/%s/%s%s.png" % [args[0], id, name, way])
		print(id)
	var f := FileAccess.open(args[0] + "/poses.json", FileAccess.WRITE)
	var at := {}
	for one: String in book.places():
		at[one + tail] = book.places()[one]
	f.store_string(JSON.stringify(at))


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var lady := args.size() > 0 and args[-1] == "lady"      # 끝에 lady를 붙이면 여자의 몸
	if lady:
		args.remove_at(args.size() - 1)
	var only: Array = Array(args[1].split(",", false)) if args.size() > 1 else []
	var shader := Shader.new()
	shader.code = FileAccess.get_file_as_string(get_script().resource_path.get_base_dir() + "/figure.gdshader")
	var view := SubViewport.new()
	view.transparent_bg = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var r := ColorRect.new()
	r.material = ShaderMaterial.new()
	r.material.shader = shader
	r.material.set_shader_parameter("lady", lady)
	view.add_child(r)
	if args.size() > 2:
		await _poses(args, view, r.material, r)
		quit()
		return
	var jobs: Array = []                    # [파일 이름, 무엇, 따로 구울 때의 각도 [옆, 위]]
	for id: String in LAYERS:
		if id.begins_with("h_"):             # 머리 모양은 자세마다만 구워요
			continue
		jobs.append([id, LAYERS[id], []])
		if LAYERS[id] > 10 and (LAYERS[id] < 68 or LAYERS[id] >= 100 or id in ["hidebag", "sealarmy"]) and not (LAYERS[id] >= 60 and LAYERS[id] < 65):
			jobs.append(["i_" + id, LAYERS[id], TURN.get(id, [0.0, 0.0])])
	view.size = Vector2i(CELL * PX * SS)
	r.size = view.size
	for job: Array in jobs:
		if not only.is_empty() and not only.has(job[0]):
			continue
		var mat: ShaderMaterial = r.material
		mat.set_shader_parameter("layer", job[1])
		mat.set_shader_parameter("alone", not job[2].is_empty())
		mat.set_shader_parameter("yaw", 0.0 if job[2].is_empty() else job[2][0])
		mat.set_shader_parameter("pitch", 0.0 if job[2].is_empty() else job[2][1])
		await process_frame
		await RenderingServer.frame_post_draw
		view.get_texture().get_image().save_png("%s/%s.png" % [args[0], job[0]])
	print("done")
	quit()
