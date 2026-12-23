class_name Art
extends RefCounted
## 도트 그림 한 장(assets/art/atlas.png)과 그 안의 자리표(atlas.json).
## 그림은 tools/art의 도구로 만들어요. 그림이 없거나 on이 false면 iso_view.gd가 예전처럼 도형으로 그려요.

static var on := true                 # F6으로 새 그림과 예전 그림을 바꿔 봐요
static var tex: Texture2D
static var _at := {}                  # 이름 → [무늬 자리(0~1), 무늬 크기(0~1), 크기(픽셀), 기준점(픽셀)]
static var _tried := false
static var px := Vector2.ONE          # 픽셀 하나가 무늬 좌표로 얼마인지


static func ready() -> bool:
	if not _tried:
		_tried = true
		if ResourceLoader.exists("res://assets/art/atlas.png") and FileAccess.file_exists("res://assets/art/atlas.json"):
			tex = load("res://assets/art/atlas.png")
			px = Vector2.ONE / tex.get_size()
			var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/art/atlas.json"))
			for id: String in d:
				var e: Array = d[id]
				_at[id] = [Vector2(e[0], e[1]) * px, Vector2(e[2], e[3]) * px, Vector2(e[2], e[3]), Vector2(e[4], e[5])]
	return on and tex != null


static func has(id: String) -> bool:
	return _at.has(id)


static func at(id: String) -> Array:
	return _at[id]


## 건물 종류마다 벽과 지붕, 바닥의 재질
const WALLS := {
	"house": "siding", "lodge": "siding", "beachshop": "siding", "kiosk": "siding",
	"warehouse": "metal", "garage": "metal", "hangar": "metal", "depot": "metal", "factory": "brick", "gym": "metal",
	"bar": "brick", "karaoke": "brick", "bbq": "brick", "chinese": "brick", "firehouse": "brick", "grocer": "brick", "pcbang": "brick",
}
const WOOD_FLOORS: Array[String] = ["house", "lodge", "school", "gym", "museum", "bar", "bbq", "chinese", "beachshop"]


static func wall_of(type: String) -> String:
	return WALLS.get(type, "plaster")


## 사람의 자세 → 그림 이름과 몇 번째 장. 없는 자세면 서 있는 모습
## who = 누구, t = 동작이 얼마나 지났는지 (0~1. 때리기처럼 한 번 하고 끝나는 동작)
static func frame(who: String, look: Vector2, ph: float, moving: bool, fast: bool, pose: String, t: float, time: float) -> Array:
	var d := posmod(roundi(look.angle() / (PI / 4.0)), 8)
	var anim := pose
	var i := 0
	match pose:
		"swing", "lunge":
			i = clampi(int(t * (6 if who != "player" or pose == "swing" else 4)), 0, 5 if who != "player" or pose == "swing" else 3)
		"climb":
			i = int(time * 9.0) % 4
		"shamble", "reach":
			if moving:
				i = int(fposmod(ph, TAU) / TAU * 8.0) % 8
			else:
				anim = "idle"
				i = int(time * 1.7) % 4
		"bat", "":
			var held := "b" if pose == "bat" else ""
			if moving:
				anim = held + ("run" if fast else "walk")
				i = int(fposmod(ph, TAU) / TAU * 8.0) % 8
			else:
				anim = held + "idle"
				i = int(time * 1.7) % 4
	var id := "%s/%s/%d/%d" % [who, anim, d, i]
	return _at.get(id, _at["%s/idle/%d/0" % [who, d]])
