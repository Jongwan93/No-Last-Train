extends SceneTree
## 몸 상태 창의 모형과 소지품 창의 큰 사람, 옷 그림을 구워요. figure.py가 줄여서 한 장에 모아요.
##   godot --path . -s <이 파일의 전체 경로> -- 저장할폴더 [이름,이름]     (창이 잠깐 떠요)
const PX := 500.0                  # 1미터가 몇 픽셀인지 (다 구운 그림 기준)
const SS := 3
const CELL := Vector2(1.0, 1.92)     # figure.gdshader, figure.py와 같아요
## 이름은 gear.gd의 옷 이름과 같아요. _가 붙은 가방은 앞으로 온 멜빵이에요
const LAYERS := {"nude": 0, "doll": 1, "parts": 2, "shirt": 10,
	"jacket": 11, "raincoat": 12, "fleece": 13, "vest": 14, "riot": 15, "tirevest": 16, "platevest": 17, "furcoat": 18, "sealsuit": 19, "sealarmy": 73,
	"jeans": 20, "cargo": 21, "leatherpants": 22, "sneakers": 25, "workboots": 26, "armyboots": 27, "moccasins": 28, "shinguard": 30, "ironshin": 31,
	"gloves": 35, "tapeglove": 36, "watch": 37, "pads": 40, "ironpads": 41, "scarf": 45, "chainneck": 46,
	"helmet": 50, "hardhat": 51, "armyhelmet": 52, "potlid": 53, "furhat": 54, "glasses": 55, "goggles": 56, "dustmask": 57, "gasmask": 58, "hair": 60, "hair2": 61, "hair3": 62, "beard": 63, "beard2": 64,
	"schoolbag": 65, "hikebag": 66, "armybag": 67, "schoolbag_": 68, "hikebag_": 69, "armybag_": 70, "hidebag": 71, "hidebag_": 72}

## 칸에 넣을 그림은 옷만 따로, 잘 보이는 쪽으로 돌려서 구워요. [옆, 위]
const TURN := {"sealsuit": [0.4, 0.05], "sealarmy": [0.4, 0.05], "sneakers": [0.75, 0.35], "workboots": [0.7, 0.2], "armyboots": [0.7, 0.15], "moccasins": [0.75, 0.35], "furhat": [0.5, 0.08], "hidebag": [2.65, 0.15], "helmet": [0.5, 0.12], "hardhat": [0.5, 0.15], "armyhelmet": [0.5, 0.1], "potlid": [0.45, 0.05],
	"glasses": [0.35, 0.1], "goggles": [0.35, 0.1], "dustmask": [0.4, 0.1], "gasmask": [0.35, 0.05], "scarf": [0.2, 0.1], "chainneck": [0.2, 0.15], "schoolbag": [2.65, 0.15], "hikebag": [2.65, 0.15], "armybag": [2.65, 0.15]}


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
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
	view.add_child(r)
	var jobs: Array = []                    # [파일 이름, 무엇, 따로 구울 때의 각도 [옆, 위]]
	for id: String in LAYERS:
		jobs.append([id, LAYERS[id], []])
		if LAYERS[id] > 10 and (LAYERS[id] < 68 or id in ["hidebag", "sealarmy"]) and not (LAYERS[id] >= 60 and LAYERS[id] < 65):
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
