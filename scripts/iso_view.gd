class_name IsoView
extends Node2D
## 화면 그리기 담당. 지도와 플레이어를 아이소메트릭 시점으로 그려요.
## 뒤에 있는 것부터 앞에 있는 것 순서로 그려서 건물이 사람을 가리게 해요.
## 지금은 전부 코드로 그린 도형이고, 나중에 그림 에셋으로 바꿀 자리예요.

const PACK := Color("5b6b3a")

var world: WorldMap
var player: Player
var zombies: Node
var customers: Node
var residents: Node
var raiders: Node
var animals: Node
var vehicles: Node

var _bits: Array[Dictionary] = []    # 튀는 피와 파편
var _stains: Array[Dictionary] = []  # 싸움이 남긴 핏자국 (오래된 것부터 지워져요)
var fire_at := Vector2.INF           # 약탈자 야영지의 모닥불 (main.gd가 정해요)
const STAINS_MAX := 160
const BED_TOP := 0.22                  # 침대 위에 누웠을 때의 높이 (1층 높이를 1로 쳐서)
const GROUND_WET := ".,:~"            # 빗방울이 튀는 칸
var bodies: Corpses               # 쓰러져 있는 것들 (corpses.gd)
var infants: Infants
var funfair: Funfair
var midway: Midway = null          # 꿈나라 랜드의 전기 (midway.gd)
var zoo: Zoo
var storms: Storms
var under: Array = []                # 바닥에 놓인 것을 그리는 것들 (draw_on을 가진 노드. main.gd가 넣어요)
var over: Array[Node] = []            # draw_over(self)를 가진 것들. 건물보다 나중에 그려요 (하늘에 뜬 것, 연기)
var _booms: Array[Dictionary] = []   # 터지는 중인 것들
var _scorch: Array[Array] = []       # 그을린 자리 [어디, 반지름]
var _timbers: Array[Dictionary] = []  # 넘어가는 나무 (lumber.gd)
var _shafts: Array[Dictionary] = []  # 날아가는 화살
var _rockets: Array[Dictionary] = [] # 날아가는 로켓과 유탄
var _tracers: Array[Dictionary] = [] # 총알이 지나간 자국

var sight := Sight.new()             # 지금 보이는 곳 (벽 너머와 등 뒤는 안 보여요)
var _sight_floor := 0                # 시야를 마지막으로 잰 층
var _murk := 0.0                    # 안 보이는 곳을 어둡게 하는 정도 (켜고 끌 때 서서히)

var _time := 0.0
var _ox := 0.0     # 그리기 기준점 (화면 좌표)
var _oy := 0.0
var venue_mode := {}              # 경기장의 왼쪽 위 구역 → 지금 보여 주는 모습 (venue.gd)
var venue_mesh := {}              # 여덟 칸 묶음마다 만들어 둔 관중석과 지붕
var air_rows := {}                # 대각선 → 거기서 그릴 비행기와 탑승교의 띠들 (airport.gd)
var air_shown: Array = []         # 지금 보이는 비행기들
var venue_boards := {}            # 대각선 → 거기에 큰 간판이 선 경기장들
var rig: Rig = null
var boarding: Boarding            # 타고 내리는 몸짓
var _open := -1   # 지금 플레이어가 들어가 있는 건물 번호 (지붕을 걷어내고 안을 보여줘요)

var lift_open := Vector2i(-1, -1)  # 문이 열려 있는 승강기 (lift.gd가 정해요)
var rooms: Rooms                  # 들어가 있는 건물의 방과 얇은 벽
var tremor: Tremor                 # 맞은 것들의 흔들림과 문이 여닫히는 움직임
var built: Carpentry.Look           # 내가 지은 벽과 지붕을 그려요 (carpentry.gd)
var _looks := {}                   # 들어가 있는 층의 칸 → 생김새 (Interiors.LOOKS의 이름)
var _looks_of := Vector2i(-1, -1)  # 그것이 어느 건물의 몇 층인지
var _soft: GradientTexture2D       # 불과 연기를 그리는 부드러운 동그라미
var _glows: Array[Array] = []      # 그 층에서 조명이 있는 방들
const WALL_STUB := 16.0   # 안을 들여다볼 때 남기는 벽 높이

## 가구 그림. 조각 하나 = [u0, v0, u1, v1, z0, z1, 색]
## u = 벽을 따라 가로(0~1), v = 벽에서 방 안쪽으로(0~1), z = 높이(픽셀)
const FURN_ART := {
	"medbed": [[0.1, 0.02, 0.9, 0.06, 4, 28, "aeb6b8"], [0.1, 0.06, 0.9, 0.95, 8, 17, "dfe5e6"], [0.11, 0.4, 0.89, 0.94, 17, 19, "7fb0b8"]],
	"medcart": [[0.2, 0.08, 0.8, 0.5, 2, 25, "d3dadb"], [0.26, 0.12, 0.54, 0.18, 27, 42, "23282c"]],
	"reception": [[0.0, 0.3, 1.0, 0.54, 0, 27, "7a5a3c"], [0.0, 0.26, 1.0, 0.58, 27, 30, "d8d4ca"]],
	"clothesrack": [[0.1, 0.14, 0.4, 0.42, 14, 42, "a83a3a"], [0.42, 0.14, 0.66, 0.42, 14, 42, "26303c"], [0.68, 0.14, 0.9, 0.42, 14, 42, "c08a3a"]],
	"mannequin": [[0.4, 0.26, 0.6, 0.38, 0, 24, "2c3a52"], [0.36, 0.23, 0.64, 0.41, 24, 42, "b8452f"], [0.44, 0.26, 0.56, 0.38, 42, 54, "e6ddd0"]],
	"coffeebar": [[0.0, 0.04, 1.0, 0.52, 0, 24, "c3a27c"], [0.08, 0.1, 0.48, 0.4, 24, 38, "b9bfc1"]],
	"cooler": [[0.08, 0.0, 0.92, 0.46, 0, 54, "d9dddd"], [0.12, 0.46, 0.88, 0.48, 5, 46, "39505a"]],
	"hotelbed": [[0.0, 0.0, 1.0, 0.07, 0, 36, "5a3a2a"], [0.03, 0.07, 0.97, 0.98, 0, 18, "f0ede6"], [0.03, 0.66, 0.97, 0.86, 18, 20, "8a2f3a"]],
	"locker": [[0.1, 0.05, 0.48, 0.45, 0, 38, "5f7482"], [0.52, 0.05, 0.9, 0.45, 0, 38, "566a78"]],
	"gunrack": [[0.08, 0.04, 0.92, 0.38, 0, 36, "3a3f4a"], [0.16, 0.38, 0.24, 0.42, 6, 30, "1c1d20"], [0.46, 0.38, 0.54, 0.42, 6, 30, "1c1d20"], [0.76, 0.38, 0.84, 0.42, 6, 30, "1c1d20"]],
	"armyrack": [[0.05, 0.04, 0.95, 0.42, 0, 34, "4a5236"], [0.12, 0.42, 0.88, 0.48, 8, 14, "2b2f22"], [0.12, 0.42, 0.88, 0.48, 20, 26, "2b2f22"]],
	"firerack": [[0.08, 0.05, 0.92, 0.35, 0, 30, "9a3a30"], [0.2, 0.35, 0.4, 0.5, 14, 24, "d9b44a"], [0.6, 0.35, 0.8, 0.5, 14, 24, "d9b44a"]],
	"toolbench": [[0.05, 0.05, 0.95, 0.5, 0, 17, "7a5a3a"], [0.1, 0.05, 0.9, 0.12, 17, 32, "5a5f66"], [0.2, 0.2, 0.45, 0.4, 17, 23, "b0413a"]],
	"machine": [[0.05, 0.05, 0.95, 0.75, 0, 22, "5a6a66"], [0.15, 0.1, 0.5, 0.6, 22, 36, "6f827c"], [0.65, 0.3, 0.8, 0.45, 22, 28, "d9a441"]],
	"pallet": [[0.05, 0.05, 0.95, 0.9, 0, 4, "8a6a42"], [0.1, 0.1, 0.52, 0.85, 4, 22, "b08a58"], [0.55, 0.1, 0.9, 0.85, 4, 28, "a57f50"]],
	"pc": [[0.1, 0.05, 0.9, 0.45, 0, 15, "2f3340"], [0.3, 0.12, 0.7, 0.2, 15, 30, "3f8fb0"], [0.32, 0.6, 0.68, 0.92, 0, 12, "7a2f35"]],
	"karaoke": [[0.15, 0.05, 0.85, 0.35, 0, 20, "2a2433"], [0.12, 0.08, 0.88, 0.16, 20, 38, "b05fb8"], [0.2, 0.35, 0.35, 0.45, 0, 24, "1c1d20"]],
	"bar": [[0.05, 0.04, 0.95, 0.35, 0, 34, "4f3022"], [0.12, 0.35, 0.3, 0.4, 14, 24, "4f8a5a"], [0.4, 0.35, 0.58, 0.4, 14, 26, "b5793a"], [0.68, 0.35, 0.86, 0.4, 14, 22, "8a3a3a"]],
	"display": [[0.12, 0.1, 0.88, 0.7, 0, 14, "6a5a44"], [0.16, 0.14, 0.84, 0.66, 14, 28, "9ab8bc"], [0.4, 0.3, 0.6, 0.5, 28, 30, "d9b44a"]],
	"schooldesk": [[0.2, 0.12, 0.8, 0.45, 10, 14, "b58a54"], [0.25, 0.16, 0.32, 0.4, 0, 10, "5a5f66"], [0.68, 0.16, 0.75, 0.4, 0, 10, "5a5f66"], [0.32, 0.6, 0.68, 0.88, 0, 9, "8a6238"]],
	"blackboard": [[0.03, 0.02, 0.97, 0.1, 12, 40, "2f5040"], [0.03, 0.1, 0.97, 0.16, 11, 14, "8a6a42"]],
	"grill": [[0.12, 0.15, 0.88, 0.8, 0, 14, "7a5a3a"], [0.36, 0.34, 0.64, 0.62, 14, 17, "2a2a2c"]],
	"bench": [[0.05, 0.15, 0.95, 0.5, 5, 10, "8a6a42"], [0.1, 0.2, 0.18, 0.45, 0, 5, "4a4f55"], [0.82, 0.2, 0.9, 0.45, 0, 5, "4a4f55"]],
	"firstaid": [[0.15, 0.04, 0.85, 0.32, 0, 34, "e4e4de"], [0.44, 0.32, 0.56, 0.35, 12, 28, "c0392b"], [0.34, 0.32, 0.66, 0.35, 17, 23, "c0392b"]],
	"bunk": [[0.06, 0.02, 0.12, 0.08, 0, 46, "5a6266"], [0.88, 0.02, 0.94, 0.08, 0, 46, "5a6266"], [0.06, 0.92, 0.12, 0.98, 0, 46, "5a6266"], [0.88, 0.92, 0.94, 0.98, 0, 46, "5a6266"],
		[0.08, 0.04, 0.92, 0.96, 9, 14, "8f948c"], [0.14, 0.08, 0.86, 0.26, 14, 17, "c9c8bc"], [0.08, 0.04, 0.92, 0.96, 32, 37, "8a7f6c"], [0.14, 0.08, 0.86, 0.26, 37, 40, "c9c8bc"]],
	"cellpanel": [[0.04, 0.0, 0.96, 0.4, 0, 26, "5c6660"], [0.04, 0.0, 0.96, 0.16, 26, 48, "4b5550"], [0.12, 0.2, 0.2, 0.32, 26, 33, "a33a2c"], [0.28, 0.2, 0.36, 0.32, 26, 33, "a33a2c"], [0.44, 0.2, 0.52, 0.32, 26, 33, "a33a2c"], [0.6, 0.2, 0.68, 0.32, 26, 33, "a33a2c"], [0.76, 0.2, 0.84, 0.32, 26, 33, "c9b04a"],
		[0.14, 0.16, 0.5, 0.18, 32, 44, "d8d4c2"], [0.6, 0.16, 0.86, 0.18, 34, 42, "2a2f2c"]],
	"bed": [[0.06, 0.0, 0.94, 0.08, 0, 24, "6b4a2e"], [0.06, 0.08, 0.94, 0.96, 0, 9, "6b4a2e"],
		[0.1, 0.08, 0.9, 0.93, 9, 14, "e8e4da"], [0.25, 0.1, 0.75, 0.3, 14, 18, "ffffff"], [0.1, 0.42, 0.9, 0.93, 14, 16, "4a6fa5"]],
	"wardrobe": [[0.08, 0.0, 0.92, 0.45, 0, 50, "7a5230"], [0.06, 0.0, 0.94, 0.47, 50, 53, "5e3d22"],
		[0.47, 0.45, 0.53, 0.47, 6, 46, "3d2816"]],
	"fridge": [[0.2, 0.0, 0.8, 0.5, 0, 46, "dfe5ea"], [0.2, 0.5, 0.8, 0.52, 28, 30, "8d979f"], [0.68, 0.5, 0.72, 0.53, 32, 42, "59636b"],
		[0.68, 0.5, 0.72, 0.53, 10, 24, "59636b"]],
	"counter": [[0.03, 0.0, 0.97, 0.5, 0, 21, "8a6a45"], [0.0, 0.0, 1.0, 0.54, 21, 24, "d9d2c4"],
		[0.3, 0.5, 0.36, 0.52, 9, 13, "4a3824"], [0.64, 0.5, 0.7, 0.52, 9, 13, "4a3824"]],
	"stove": [[0.12, 0.0, 0.88, 0.5, 0, 21, "9aa0a6"], [0.12, 0.0, 0.88, 0.5, 21, 23, "2b2d30"], [0.12, 0.0, 0.88, 0.07, 23, 32, "7d848a"],
		[0.2, 0.5, 0.8, 0.52, 5, 15, "2b2d30"]],
	"table": [[0.14, 0.2, 0.2, 0.26, 0, 17, "5e4426"], [0.8, 0.2, 0.86, 0.26, 0, 17, "5e4426"], [0.14, 0.76, 0.2, 0.82, 0, 17, "5e4426"],
		[0.8, 0.76, 0.86, 0.82, 0, 17, "5e4426"], [0.1, 0.16, 0.9, 0.86, 17, 20, "9a7446"], [0.4, 0.4, 0.6, 0.6, 20, 22, "e6e0d0"]],
	"sofa": [[0.05, 0.0, 0.95, 0.2, 0, 26, "5b7a5e"], [0.05, 0.2, 0.95, 0.7, 0, 11, "6f946f"], [0.05, 0.2, 0.18, 0.7, 11, 18, "5b7a5e"],
		[0.82, 0.2, 0.95, 0.7, 11, 18, "5b7a5e"]],
	"tv": [[0.15, 0.04, 0.85, 0.4, 0, 14, "6b4a2e"], [0.42, 0.16, 0.58, 0.24, 14, 17, "25272a"], [0.18, 0.18, 0.82, 0.22, 17, 40, "17181a"],
		[0.21, 0.22, 0.79, 0.23, 19, 38, "3d5a80"]],
	"bookshelf": [[0.05, 0.0, 0.95, 0.34, 0, 52, "6b4a2e"], [0.1, 0.34, 0.9, 0.36, 5, 15, "a23b3b"], [0.1, 0.34, 0.9, 0.36, 21, 31, "3b6ea2"],
		[0.1, 0.34, 0.9, 0.36, 37, 47, "c9a23b"]],
	"desk": [[0.05, 0.05, 0.14, 0.6, 0, 18, "7a5a36"], [0.86, 0.05, 0.95, 0.6, 0, 18, "7a5a36"], [0.03, 0.03, 0.97, 0.63, 18, 21, "a07c4c"],
		[0.44, 0.14, 0.56, 0.2, 21, 24, "25272a"], [0.3, 0.14, 0.7, 0.18, 24, 38, "1c1d20"], [0.33, 0.18, 0.67, 0.19, 26, 36, "6fa3c9"]],
	"toilet": [[0.3, 0.0, 0.7, 0.2, 0, 24, "f1f3f4"], [0.32, 0.2, 0.68, 0.6, 0, 11, "f1f3f4"], [0.36, 0.24, 0.64, 0.56, 11, 12, "c5ccd1"]],
	"sink": [[0.3, 0.0, 0.7, 0.3, 0, 16, "c5ccd1"], [0.2, 0.0, 0.8, 0.42, 16, 21, "f1f3f4"], [0.3, 0.08, 0.7, 0.34, 21, 22, "9fb8c9"],
		[0.47, 0.06, 0.53, 0.2, 22, 28, "8f9698"]],
	"stall": [[0.3, 0.0, 0.7, 0.2, 0, 24, "f1f3f4"], [0.32, 0.2, 0.68, 0.6, 0, 11, "f1f3f4"], [0.0, 0.0, 0.05, 0.94, 7, 50, "6f8f98"], [0.95, 0.0, 1.0, 0.94, 7, 50, "6f8f98"], [0.0, 0.89, 1.0, 0.95, 50, 53, "a8aeb0"]],
	"shelf": [[0.05, 0.05, 0.95, 0.5, 0, 4, "8d979f"], [0.05, 0.05, 0.95, 0.5, 18, 20, "8d979f"], [0.05, 0.05, 0.95, 0.5, 36, 38, "8d979f"],
		[0.05, 0.05, 0.1, 0.5, 4, 36, "6c757c"], [0.9, 0.05, 0.95, 0.5, 4, 36, "6c757c"],
		[0.14, 0.12, 0.42, 0.44, 4, 13, "c94f4f"], [0.5, 0.12, 0.86, 0.44, 4, 11, "e0b84c"],
		[0.14, 0.12, 0.6, 0.44, 20, 29, "4f8fc9"], [0.66, 0.12, 0.86, 0.44, 20, 31, "6fbf73"]],
	"register": [[0.02, 0.08, 0.98, 0.56, 0, 21, "7a5a36"], [0.0, 0.06, 1.0, 0.6, 21, 24, "c9b28a"], [0.36, 0.18, 0.66, 0.44, 24, 32, "33363a"],
		[0.4, 0.18, 0.62, 0.24, 32, 38, "4b5056"]],
	"rack": [[0.05, 0.05, 0.11, 0.5, 0, 46, "6c757c"], [0.89, 0.05, 0.95, 0.5, 0, 46, "6c757c"], [0.05, 0.05, 0.95, 0.5, 5, 7, "8d979f"],
		[0.05, 0.05, 0.95, 0.5, 24, 26, "8d979f"], [0.05, 0.05, 0.95, 0.5, 44, 46, "8d979f"],
		[0.16, 0.1, 0.46, 0.45, 7, 19, "b08a56"], [0.54, 0.1, 0.84, 0.45, 26, 37, "b08a56"], [0.2, 0.12, 0.4, 0.42, 26, 33, "59636b"]],
	"crates": [[0.08, 0.08, 0.58, 0.58, 0, 20, "b08a56"], [0.46, 0.44, 0.92, 0.9, 0, 16, "a07c4c"], [0.14, 0.14, 0.5, 0.5, 20, 35, "c29a62"]],
	"cabinet": [[0.2, 0.0, 0.8, 0.42, 0, 40, "8d979f"], [0.24, 0.42, 0.76, 0.44, 4, 14, "6c757c"], [0.24, 0.42, 0.76, 0.44, 16, 26, "6c757c"],
		[0.24, 0.42, 0.76, 0.44, 28, 38, "6c757c"]],
}


func _ready() -> void:
	rooms = Rooms.new(self, world)
	built = Carpentry.Look.new(self)
	tremor = Tremor.new(self)
	add_to_group("fx_view")
	if Art.ready() and Art.beasts != null:
		# 짐승 그림은 다른 장에 있어요. 무늬 자리의 x가 2부터면 그쪽에서 가져와요 (한 번에 다 그릴 수 있게)
		var both := ShaderMaterial.new()
		both.shader = Shader.new()
		both.shader.code = BOTH
		both.set_shader_parameter("beasts", Art.beasts)
		both.set_shader_parameter("turns", Art.turns)
		both.set_shader_parameter("plant", Art.plant)
		both.set_shader_parameter("town", Art.town)
		both.set_shader_parameter("ride", Art.ride)
		both.set_shader_parameter("air", Art.air)
		both.set_shader_parameter("base", Art.base)
		both.set_shader_parameter("street", Art.street)
		both.set_shader_parameter("harbor", Art.harbor)
		both.set_shader_parameter("sight", Art.sight)
		both.set_shader_parameter("civil", Art.civil)
		both.set_shader_parameter("mark", Art.mark)
		both.set_shader_parameter("armed", Art.armed)
		both.set_shader_parameter("hand", Art.own)
		both.set_shader_parameter("words", Art.words)
		material = both
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	sun = Sunshine.new()
	sun.view = self
	sun.world = world
	add_child(sun)
	world.changed.connect(_forget)
	world.sector_loaded.connect(_forget_near)
	world.changed.connect(sight.forget)
	world.sector_loaded.connect(func(_key: Vector2i) -> void: sight.forget())
	world.sector_loaded.connect(func(_k: Vector2i) -> void: _tall_list.clear())
	world.sector_unloaded.connect(func(_k: Vector2i) -> void: _tall_list.clear())


const BOTH := """shader_type canvas_item;
uniform sampler2D beasts : filter_linear_mipmap;
uniform sampler2D turns : filter_linear_mipmap;
uniform sampler2D plant : filter_linear_mipmap;
uniform sampler2D town : filter_linear_mipmap;
uniform sampler2D ride : filter_linear_mipmap;
uniform sampler2D air : filter_linear_mipmap;
uniform sampler2D base : filter_linear_mipmap;
uniform sampler2D street : filter_linear_mipmap;
uniform sampler2D harbor : filter_linear_mipmap;
uniform sampler2D sight : filter_linear_mipmap;
uniform sampler2D civil : filter_linear_mipmap;
uniform sampler2D mark : filter_linear_mipmap;
uniform sampler2D armed : filter_linear_mipmap;
uniform sampler2D hand : filter_linear_mipmap;
uniform sampler2D words : filter_linear_mipmap;
uniform vec2 hole_at = vec2(0.0);
uniform vec2 hole_r = vec2(90.0, 250.0);
varying vec4 own;
varying vec2 spot;
void vertex() { own = COLOR; spot = VERTEX; }
void fragment() {
	// 무늬 자리의 y에 2씩 더해 둔 것은 나를 가리는 건물이에요. 내 둘레만 동그랗게 비쳐요
	float veil = floor(UV.y * 0.5 + 0.0001);
	if (veil > 0.5) {
		vec2 at = UV - vec2(0.0, veil * 2.0);
		vec4 mine = own;
		mine.a *= 1.0 - min(veil / 16.0, 1.0) * 0.9 * (1.0 - smoothstep(hole_r.x, hole_r.y, length((spot - hole_at) * vec2(0.9, 1.1))));
		vec2 dx = dFdx(at); vec2 dy = dFdy(at);
		if (at.x > 29.5) COLOR = mine * textureGrad(words, at - vec2(30.0, 0.0), dx, dy);
		else if (at.x > 27.5) COLOR = mine * textureGrad(hand, at - vec2(28.0, 0.0), dx, dy);
		else if (at.x > 15.5 && at.x < 17.5) COLOR = mine * textureGrad(street, at - vec2(16.0, 0.0), dx, dy);
		else if (at.x > 7.5 && at.x < 9.5) COLOR = mine * textureGrad(town, at - vec2(8.0, 0.0), dx, dy);
		else if (at.x > 5.5 && at.x < 7.5) COLOR = mine * textureGrad(plant, at - vec2(6.0, 0.0), dx, dy);
		else if (at.x > 17.5 && at.x < 19.5) COLOR = mine * textureGrad(harbor, at - vec2(18.0, 0.0), dx, dy);
		else if (at.x > 19.5 && at.x < 21.5) COLOR = mine * textureGrad(sight, at - vec2(20.0, 0.0), dx, dy);
		else if (at.x > 21.5 && at.x < 23.5) COLOR = mine * textureGrad(civil, at - vec2(22.0, 0.0), dx, dy);
		else if (at.x > 23.5 && at.x < 25.5) COLOR = mine * textureGrad(mark, at - vec2(24.0, 0.0), dx, dy);
		else if (at.x > 11.5 && at.x < 13.5) COLOR = mine * textureGrad(air, at - vec2(12.0, 0.0), dx, dy);
		else if (at.x > 13.5 && at.x < 15.5) COLOR = mine * textureGrad(base, at - vec2(14.0, 0.0), dx, dy);
		else COLOR = mine * textureGrad(TEXTURE, at, dx, dy);
	}
	else if (UV.x > 29.5) COLOR = own * texture(words, UV - vec2(30.0, 0.0)); else if (UV.x > 27.5) COLOR = own * texture(hand, UV - vec2(28.0, 0.0)); else if (UV.x > 25.5) COLOR = own * texture(armed, UV - vec2(26.0, 0.0)); else if (UV.x > 23.5) COLOR = own * texture(mark, UV - vec2(24.0, 0.0)); else if (UV.x > 21.5) COLOR = own * texture(civil, UV - vec2(22.0, 0.0)); else if (UV.x > 19.5) COLOR = own * texture(sight, UV - vec2(20.0, 0.0)); else if (UV.x > 17.5) COLOR = own * texture(harbor, UV - vec2(18.0, 0.0)); else if (UV.x > 15.5) COLOR = own * texture(street, UV - vec2(16.0, 0.0)); else if (UV.x > 13.5) COLOR = own * texture(base, UV - vec2(14.0, 0.0)); else if (UV.x > 11.5) COLOR = own * texture(air, UV - vec2(12.0, 0.0)); else if (UV.x > 9.5) COLOR = own * texture(ride, UV - vec2(10.0, 0.0)); else if (UV.x > 7.5) COLOR = own * texture(town, UV - vec2(8.0, 0.0)); else if (UV.x > 5.5) COLOR = own * texture(plant, UV - vec2(6.0, 0.0)); else if (UV.x > 3.5) COLOR = own * texture(turns, UV - vec2(4.0, 0.0)); else if (UV.x > 1.5) COLOR = own * texture(beasts, UV - vec2(2.0, 0.0));
}"""


var sun: Sunshine                 # 해와 그림자


## 쓰러져 있는 것들의 자리 (까마귀가 모여요)
func fallen() -> Array:
	return bodies.list.map(func(c: Dictionary) -> Vector2: return c["pos"]) if bodies != null else []


## 핏자국을 남겨요
func stain(pos: Vector2, size: float) -> void:
	_stain(pos, size)


## 피나 파편이 튀어요. pos = 게임 좌표, lift = 높이
func burst(pos: Vector2, lift: float, color: Color, count: int) -> void:
	if color.r > color.g * 1.8 and color.r > color.b * 1.8 and lift < 0.3:
		_stain(pos + Vector2(randf_range(-16.0, 16.0), randf_range(-16.0, 16.0)), randf_range(3.0, 7.0))
	var at := _iso(pos) - Vector2(0, lift * WorldMap.LOW_H + 26.0)
	for i in count:
		_bits.append({
			"pos": at, "vel": Vector2(randf_range(-70.0, 70.0), randf_range(-150.0, -40.0)),
			"age": 0.0, "color": color, "floor": at.y + 26.0,
		})


## 높은 데서 부스러기가 떨어져요. up = 떨어지기 시작하는 높이(픽셀)
func dust(pos: Vector2, up: float, color: Color, count: int, wide := 13.0) -> void:
	var at := _iso(pos)
	for i in count:
		_bits.append({"pos": at + Vector2(randf_range(-wide, wide), -up + randf_range(-3.0, 3.0)), "vel": Vector2(randf_range(-16.0, 16.0), randf_range(-12.0, 40.0)),
			"age": 0.0, "color": color.darkened(randf() * 0.2), "r": randf_range(0.8, 1.6), "floor": at.y + randf_range(0.0, 9.0)})


## 총알이 지나간 길을 잠깐 번쩍이는 선으로 보여줘요.
func tracer(from: Vector2, to: Vector2, lift: float) -> void:
	for group: Node in [player, raiders, residents]:          # 쏜 사람의 어깨가 밀려요 (gait.gd)
		for n: Node in ([group] if group == player else (group.get_children() if group != null else [])):
			if n is Node2D and n.position.distance_squared_to(from) < 4.0:
				n.set_meta("kick", _time)
	var up := Vector2(0, lift * WorldMap.LOW_H + 30.0)
	_tracers.append({"a": _iso(from) - up, "b": _iso(to) - Vector2(0, 26.0), "age": 0.0})


## 날아가는 화살. 땅이나 몸에 꽂힐 때까지 잠깐 보여요
func shaft(from: Vector2, to: Vector2, lift: float, kind: String) -> void:
	var a := _iso(from) - Vector2(0, lift * WorldMap.LOW_H + 34.0)
	var b := _iso(to) - Vector2(0, 18.0)
	_shafts.append({"a": a, "b": b, "age": 0.0, "secs": clampf(a.distance_to(b) / 1900.0, 0.05, 0.4), "kind": kind})


## 나무 한 그루가 넘어가요. way = 넘어가는 쪽 (칸), spot = 토막이 쌓이는 칸
func timber(cell: Vector2i, way: Vector2i, spot: Vector2i) -> void:
	_timbers.append({"cell": cell, "way": way, "spot": spot, "look": _tree_look(cell), "age": 0.0})


func _draw_timbers() -> void:
	for t in _timbers:
		var look: Array = t["look"]
		if look.is_empty():
			continue
		var e: Array = look[0]
		var k: float = look[2]
		var foot := _iso_t(t["cell"].x + 0.5, t["cell"].y + 0.5)
		var way := _iso_t(t["way"].x, t["way"].y) - _iso_t(0, 0)
		var part := clampf(t["age"] / Lumber.LAND, 0.0, 1.0)
		var turn := wrapf(way.angle() + PI * 0.5, -PI, PI) * (part * part * part * 0.8 + part * 0.2)
		var col: Color = look[1]
		col.a = 1.0 - clampf((t["age"] - Lumber.LAND) / 0.6, 0.0, 1.0)
		var a: Vector2 = -e[3] * k
		var b: Vector2 = a + e[2] * k
		var u: Vector2 = e[0]
		var v: Vector2 = u + e[1]
		draw_set_transform(foot, turn, Vector2.ONE)
		draw_polygon(PackedVector2Array([a, Vector2(b.x, a.y), b, Vector2(a.x, b.y)]), PackedColorArray([col, col, col, col]), PackedVector2Array([u, Vector2(v.x, u.y), v, Vector2(u.x, v.y)]), Art.tex)
		draw_set_transform(Vector2.ZERO)


const QUILL := [26.0, 18.0]          # 화살과 석궁 화살의 길이 (픽셀)

## 화살 하나의 조각들 [윤곽, 색]. tip = 촉끝, way = 날아가는 방향 (비스듬히 보이면 1보다 짧아요)
## stuck = 몸에 박혀서 촉은 안 보이고 tip이 살갗이에요. 독화살은 깃이 풀빛이고 촉에 독이 묻어 있어요
static func quill(tip: Vector2, way: Vector2, kind: String, stuck := false) -> Array:
	var bolt := kind.begins_with("bolt")
	var dark := kind.ends_with("_v")
	var long: float = QUILL[int(bolt)] * (0.72 if stuck else 1.0)
	var n := way.orthogonal().normalized()
	var tail := tip - way * long
	var neck := tip if stuck else tip - way * 5.0
	var out := []
	var bar := func(a: Vector2, b: Vector2, w: float, c: Color) -> void:
		out.append([PackedVector2Array([a + n * w, b + n * w, b - n * w, a - n * w]), c])
	bar.call(neck, tail, 1.05, Color("2a1c10"))
	if not stuck:
		out.append([PackedVector2Array([tip + way * 1.0, neck - way * 0.9 + n * 2.5, neck - way * 0.9 - n * 2.5]), Color("1d2226")])
	bar.call(neck, tail, 0.55, Color("5a6068") if bolt else Color("c79d62"))
	if not stuck:                                       # 날 선 촉: 볕 드는 쪽과 그늘진 쪽
		out.append([PackedVector2Array([tip, neck - way * 0.4 + n * 1.8, neck + way * 0.9]), Color("a8d070") if dark else Color("dfe5e8")])
		out.append([PackedVector2Array([tip, neck + way * 0.9, neck - way * 0.4 - n * 1.8]), Color("6c9a3c") if dark else Color("8d979e")])
	var vane := 5.0 if bolt else 7.0
	for s: float in [1.0, -1.0]:                        # 깃 두 장
		var c := (Color("7fb045") if s > 0.0 else Color("55802c")) if dark else (Color("b8452f") if s > 0.0 else Color("cfc8b4"))
		out.append([PackedVector2Array([tail + way * (vane + 1.4), tail + way * (vane - 2.0) + n * s * 2.2, tail - way * 0.2 + n * s * 2.2, tail + way * 0.8]), Color(0.1, 0.08, 0.06, 0.7)])
		out.append([PackedVector2Array([tail + way * (vane + 0.6), tail + way * (vane - 2.2) + n * s * 1.7, tail + way * 0.3 + n * s * 1.7, tail + way * 1.2]), c])
	return out


## 몸에 박힌 화살들. 쏜 사람 쪽으로 꼬리가 나와요. front = 보는 쪽으로 나온 것만, 아니면 몸 뒤로 가려지는 것만
func _stuck(z: Node2D, face: float, front: bool) -> void:
	var all: Array = z.get_meta("quills")
	for i in mini(5, all.size()):
		var way := Vector2.from_angle(all[i][1] + face) * Vector2(1.0, 0.55)
		if (way.y <= 0.12) != front:
			continue
		var at: Vector2 = _iso(z.position) - Vector2(sin(i * 2.4) * 2.6, z.lift * WorldMap.LOW_H + (33.0 + (i * 7) % 11) * z.size()) - way * 3.4 * z.size()
		if front:
			_m.circle(at, 1.7, Color(0.32, 0.03, 0.03, 0.85))
		for p: Array in quill(at, way, all[i][0], true):
			_m.poly(p[0], p[1])


## 날아가는 로켓이나 유탄. arc = 높이 솟았다 떨어지는지
func rocket(from: Vector2, to: Vector2, secs: float, lift: float, arc: bool) -> void:
	_rockets.append({"a": from, "b": to, "age": 0.0, "secs": maxf(0.05, secs), "up": lift * WorldMap.LOW_H + 34.0, "arc": arc})
	muzzle(from + (to - from).normalized() * 40.0, lift * WorldMap.LOW_H + 34.0)


## 포구의 불꽃. high = 땅에서의 높이(픽셀)
func muzzle(at: Vector2, high: float) -> void:
	_booms.append({"pos": at, "r": 34.0, "age": 0.55, "high": high})


## 포탄이 터진 자리: 번쩍임, 불덩이, 연기, 그을린 땅
func explode(at: Vector2, r: float) -> void:
	_booms.append({"pos": at, "r": r, "age": 0.0, "high": 0.0})
	_scorch.append([at, r])
	if _scorch.size() > 40:
		_scorch.pop_front()


## 쓰러진 좀비를 그 자리에 남겨요.
func corpse(pos: Vector2, look: Vector2, kind: String, salt := -1, flat := false) -> void:
	if kind != "kid":
		_stain(pos, randf_range(13.0, 19.0) * (2.0 if kind in ["giant", "subject"] else 1.0))
	if bodies != null:
		bodies.add(pos, look, kind, _floor_of(pos), salt)
		if flat:
			bodies.list.back()["flat"] = true      # 나자빠진 채로 끝났으면 그 모습 그대로 누워 있어요


## 소화기의 흰 가루
func puff(pos: Vector2, way: Vector2) -> void:
	for i in 26:
		var to := _iso(pos + way.rotated(randf_range(-0.6, 0.6)) * randf_range(40.0, 180.0)) - Vector2(0, 14)
		_bits.append({"pos": to, "vel": Vector2(randf_range(-20, 20), randf_range(-40, -10)), "age": 0.0, "color": Color("eef0f2"), "floor": to.y + 14.0})


func _stain(pos: Vector2, size: float) -> void:
	_stains.append({"pos": pos, "size": size, "seed": randi() & 1023, "floor": _floor_of(pos)})
	if _stains.size() > STAINS_MAX:
		_stains.pop_front()


## 이 자리가 지금 몇 층인지 (플레이어가 올라가 있는 건물 안이면 그 층, 나머지는 0)
func _floor_of(pos: Vector2) -> int:
	return world.floors.now if world.floors.has(world.cell_of(pos)) else 0


func _draw_stains() -> void:
	_m = _batch
	for s in _stains:
		if s["floor"] != _floor_of(s["pos"]) or (s["floor"] > 0) != _within:
			continue
		var at := _iso(s["pos"])
		if _view.has_point(at) and not _hidden(s["pos"], 0.0) and world.depth_at(s["pos"]) < 0.12 and world.drift < 0.5:
			_blood(at, s["size"], s["seed"], 0.6)
	# 바닥에 구르는 탄피
	for b: Array in player.brass:
		if (b[1] > 0) != _within or b[1] != _floor_of(b[0]) or b[2] != player.level and b[2] > 0:
			continue
		var at := _iso(b[0]) - Vector2(0, world.lift_of(b[2]) * WorldMap.LOW_H)
		if _view.has_point(at) and not _hidden(b[0], 0.0) and world.drift < 0.5:
			var way := Vector2.from_angle(b[0].x * 1.7 + b[0].y) * Vector2(3.0, 1.6)
			_m.line(at - way, at + way, Color("7a5a1c"), 2.6)
			_m.line(at - way - Vector2(0, 0.6), at + way - Vector2(0, 0.6), Color("d9b04a"), 1.3)
	for q: Array in player.quills:             # 빗나가서 땅에 떨어진 화살
		if (q[1] > 0) != _within or q[1] != _floor_of(q[0]) or q[2] != player.level and q[2] > 0:
			continue
		var at := _iso(q[0]) - Vector2(0, world.lift_of(q[2]) * WorldMap.LOW_H)
		if _view.has_point(at) and not _hidden(q[0], 0.0):
			var way := (Vector2.from_angle(q[4]) * Vector2(1.0, 0.6)).normalized()      # 땅에 누워서 촉부터 깃까지 다 보여요
			var half: float = QUILL[int(q[3].begins_with("bolt"))] * 0.5
			_m.line(at + way * half + Vector2(0.6, 1.8), at - way * half + Vector2(0.6, 1.8), Color(0, 0, 0, 0.3), 2.6)
			for p: Array in quill(at + way * half, way, q[3]):
				_m.poly(p[0], p[1])
	_flush()


## 비가 오면 땅에 빗방울이 튀어요. 자리와 때를 숫자로 정해서 따로 기억하지 않아요.
func _draw_drops() -> void:
	if world.rain < 0.04 or world.snowing():
		return
	_m = _batch
	var n := int(260.0 * world.rain)
	var bright := lerpf(0.75, 0.4, world.darkness)
	for i in n:
		var beat := _time * 2.6 + i * 0.37
		var k := fposmod(beat, 1.0)
		var h := Region._hash(i * 7 + 3, int(beat))
		var at := _view.position + Vector2(float(h % 1021) / 1021.0, float((h >> 10) % 1013) / 1013.0) * _view.size
		var cell := world.cell_of(world.from_iso(at + Vector2(_ox, _oy)))
		if not GROUND_WET.contains(world.tile_at(cell)) or world.roof_of(cell) > 0:
			continue
		var r := 1.5 + 5.5 * k
		var col := Color(0.8, 0.87, 0.95, bright * (1.0 - k))
		var ring := _ellipse(at, r, r * 0.5)
		ring.append(ring[0])
		draw_polyline(ring, col, 1.0)
		if k < 0.4:
			_m.rect(Rect2(at.x - 0.6, at.y - 5.0 * (0.4 - k) * 2.5 - 2.0, 1.2, 3.0), col)
	_flush()


## 핏자국 하나: 큰 웅덩이와 주변에 튄 방울
func _blood(at: Vector2, size: float, salt: int, alpha: float) -> void:
	if Art.ready():
		_m.sprite(Art.at("blood%d" % (salt & 3)), at.round(), Color(1, 1, 1, alpha * 1.4), maxf(0.4, size / 13.0))
		return
	var col := Color(0.24, 0.03, 0.03, alpha)
	_m.poly(_ellipse(at, size, size * 0.45), col)
	for i in 4:
		var a := float((salt * (i + 3) * 37) % 628) / 100.0
		var far := size * (0.9 + float((salt >> i) % 5) * 0.18)
		_m.poly(_ellipse(at + Vector2(cos(a), sin(a) * 0.5) * far, size * 0.24, size * 0.12), col)


func _process(delta: float) -> void:
	_time += delta
	for b in _bits:
		b["age"] += delta
		b["vel"] += Vector2(0, 520.0) * delta
		b["pos"] += b["vel"] * delta
		# 바닥에 닿으면 멈춰요.
		if b["pos"].y > b["floor"]:
			b["pos"].y = b["floor"]
			b["vel"] = Vector2.ZERO
	_bits = _bits.filter(func(b: Dictionary) -> bool: return b["age"] < 1.2)
	for r in _rockets:
		r["age"] += delta
	for s in _shafts:
		s["age"] += delta
	for t in _timbers:
		t["age"] += delta
	_timbers = _timbers.filter(func(t: Dictionary) -> bool: return t["age"] < Lumber.LAND + 0.6)
	_shafts = _shafts.filter(func(s: Dictionary) -> bool: return s["age"] < s["secs"])
	_rockets = _rockets.filter(func(r: Dictionary) -> bool: return r["age"] < r["secs"] + 0.7)
	for t in _tracers:
		t["age"] += delta
	_tracers = _tracers.filter(func(t: Dictionary) -> bool: return t["age"] < 0.09)
	for b in _booms:
		b["age"] += delta
	_booms = _booms.filter(func(b: Dictionary) -> bool: return b["age"] < BOOM_TIME)
	_update_view_range()
	_update_ground()
	_turn_all(delta)
	_update_sight(delta)
	queue_redraw()


# ---------------------------------------------------------------- 시야

const DARK_FAR := Vector2(0.26, 0.68)    # 벽 너머의 땅을 어둡게 하는 정도 (낮, 밤)
const DARK_BACK := Vector2(0.09, 0.45)   # 등 뒤의 땅
const RINGS := 5
static var _shade_order := PackedInt32Array()


## 몸을 돌리는 빠르기: [남은 각도에 곱하는 수, 적어도 이만큼(라디안/초)]
const TURN_ME := [15.0, 4.5]
const TURN_FAST := [28.0, 9.0]           # 겨누거나 휘두를 때
const TURN_FOLK := [12.0, 4.2]           # 걸음이 꺾이는 빠르기와 비슷해야 옆으로 미끄러지지 않아요 (world.gd의 steer)
const TURN_DEAD := [8.5, 2.7]            # 좀비는 굼뜨게 돌아요


## 규칙에서 바라보는 쪽(look)은 바로 바뀌지만, 보이는 몸은 그쪽으로 부드럽게 돌아가요
func _turn_all(delta: float) -> void:
	_turn(player, TURN_FAST if player.aiming or player.swing_t > 0.0 else TURN_ME, delta)
	for group: Node in [zombies, raiders, customers, residents, animals]:
		if group == null:
			continue
		for n: Node2D in group.get_children():
			if n.visible:
				_turn(n, TURN_DEAD if n is Zombie and n.attack_t < 0.0 else TURN_FOLK, delta)


func _turn(n: Node2D, how: Array, delta: float) -> void:
	var want: float = n.look.angle()
	var now: float = n.get_meta("yaw", want)
	var off := angle_difference(now, want)
	n.set_meta("yaw", now + signf(off) * minf(absf(off), maxf(absf(off) * how[0], how[1]) * delta))


## 발이 실제로 어디로 가는지: 몸이 보는 쪽에서 몇 번째 방향인지("go", 오른쪽으로 45도씩)와 걸음의 진행도("stride")
func _tread(n: Node2D) -> void:
	var frame := Engine.get_process_frames()
	var fresh: bool = frame - int(n.get_meta("trod_at", -9)) > 2      # 막 겨누기 시작했으면 지난 자리는 옛것이에요
	var step: Vector2 = Vector2.ZERO if fresh else n.position - n.get_meta("trod", n.position)
	n.set_meta("trod", n.position)
	n.set_meta("trod_at", frame)
	var far := step.length()
	if far < 0.05 or far > 60.0:
		return
	var off := angle_difference(yaw(n).angle(), Vector2(step.x - step.y, step.x + step.y).angle()) / (PI / 4.0)
	var go: int = n.get_meta("go", 0)
	if absf(fposmod(off - go + 4.0, 8.0) - 4.0) > 0.62:      # 두 방향의 경계에서 깜빡이지 않게 조금 버텨요
		go = posmod(roundi(off), 8)
		n.set_meta("go", go)
	n.set_meta("stride", fposmod(n.get_meta("stride", 0.0) + Gait.turn(far, Gait.LEGS[go % 4], maxf(get_process_delta_time(), 0.008)), TAU))


## 방금 총을 쏴서 어깨가 밀린 정도 (0 ~ 1)
func kick_of(n: Node2D) -> float:
	var k := clampf(1.0 - (_time - float(n.get_meta("kick", -9.0))) / 0.17, 0.0, 1.0)
	return k * k


## 지금 보이는 몸의 방향 (화면 기준)
func yaw(n: Node2D) -> Vector2:
	return Vector2.from_angle(n.get_meta("yaw")) if n.has_meta("yaw") else n.look


func _update_sight(delta: float) -> void:
	sight.on = not player.dead and not player.flying
	_murk = move_toward(_murk, 1.0 if sight.on and not (world.relief is LabRelief and world.relief.open(world.cell_of(player.position))) else 0.0, delta * 3.0)
	# 탈것 안에서는 거울이 있으니까 뒤도 보여요. look은 화면 기준이라 게임 좌표로 바꿔요.
	var l := yaw(player)
	var facing := Vector2(l.x + l.y, l.y - l.x) if player.vehicle == null else Vector2.ZERO
	if world.floors.now != _sight_floor:
		_sight_floor = world.floors.now
		sight.forget()
	sight.update(world, player.position, facing, player.level)
	rooms.update(delta)
	for group: Node in [zombies, raiders, customers, residents, animals]:
		for n: Node2D in group.get_children():
			var lift: float = n.get("lift") if "lift" in n else 0.0
			# 지붕 위로 올라온 놈은 하늘을 등지고 있어서 잘 보여요.
			var out_there: bool = world.floors.now > 0 and not world.floors.has(world.cell_of(n.position))
			var ours: bool = group == residents or (n is Animal and not n.rec.is_empty())
			var seen: bool = lift > 0.3 or out_there or (n is Survivor and n.perch > 0.0) or sight.sees(n.position, ours)
			var was: float = n.get_meta("seen", 1.0 if seen else 0.0)
			n.set_meta("seen", move_toward(was, 1.0 if seen else 0.0, delta * (7.0 if seen else 4.0)))


## 안 보이는 땅을 어둡게 덮어요. 나를 중심으로 방향마다 [가까이, 등 뒤, 벽 앞, 벽 너머, 화면 끝]을 이은 부채꼴이에요.
func _draw_shade() -> void:
	if _murk <= 0.0:
		return
	var n := Sight.RAYS
	if _shade_order.is_empty():
		for i in n:
			for k in RINGS - 1:
				var a := i * RINGS + k
				var b := ((i + 1) % n) * RINGS + k
				_shade_order.append_array([a, b, b + 1, a, b + 1, a + 1])
	var murk := _murk * (1.0 - 0.78 * maxf(midway.glare, Lanterns.glare) * world.darkness) if midway != null else _murk      # 불이 환한 놀이동산과 등을 건 절에서는 그늘이 옅어요
	var far := lerpf(DARK_FAR.x, DARK_FAR.y, world.darkness) * murk
	var rear := lerpf(DARK_BACK.x, DARK_BACK.y, world.darkness) * murk
	var pts := PackedVector2Array()
	var cols := PackedColorArray()
	pts.resize(n * RINGS)
	cols.resize(n * RINGS)
	var c := _iso_t(sight.eye.x, sight.eye.y)
	var ax := Vector2(WorldMap.ISO_W, WorldMap.ISO_H) * 0.5
	for i in n:
		var d := Sight._dirs[i]
		var step := Vector2((d.x - d.y) * ax.x, (d.x + d.y) * ax.y)
		var h := sight.reach[i]
		var open := h >= Sight.RANGE
		var b := sight.back[i] * rear
		var r1 := minf(h, 1.6)
		var r2 := minf(h, 4.2)
		var j := i * RINGS
		pts[j] = c + step * r1
		pts[j + 1] = c + step * r2
		pts[j + 2] = c + step * h
		pts[j + 3] = c + step * (h + 0.22)
		pts[j + 4] = c + step * 60.0
		var e := b if open else far
		cols[j] = Color(0.01, 0.015, 0.03, 0.0)
		cols[j + 1] = Color(0.01, 0.015, 0.03, b * (r2 - r1) / 2.6)
		cols[j + 2] = Color(0.01, 0.015, 0.03, b if h > 4.2 else b * (r2 - r1) / 2.6)
		cols[j + 3] = Color(0.01, 0.015, 0.03, e)
		cols[j + 4] = Color(0.01, 0.015, 0.03, e)
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), _shade_order, pts, cols)


# 화면에 보이는 범위 (대각선 번호와 좌우 번호). 큰 지도에서 보이는 칸만 그리려고 매 프레임 계산해요.
var _d0 := 0
var _d1 := 0
var _e0 := 0
var _e1 := 0
var _view := Rect2()
var _sunk := 0.0                  # 위층에 있을 때 바깥 땅이 아래로 내려가 보이는 만큼 (픽셀)
var _within := false              # 지금 위층의 안쪽을 그리는 중인지
var _cut := {}                    # 나를 가려서 낮게 잘라 그리는 높은 건물들 → 이번 프레임에 벌써 그렸는지
var _ghosts := {}                 # 그렇게 잘라 그린 모양 (한 번 만들어 두고 써요)
var _mach_list: Array[Array] = [] # 바깥의 아주 높은 기계들: [자리, 화면에서 왼쪽, 오른쪽, 뒤, 앞, 높이]
var _tall_list: Array[Array] = [] # 두 층 이상인 건물들: [번호, 자리, 층수, 화면에서 왼쪽, 오른쪽, 뒤, 앞]
const CUT_SIDE := 330.0           # 나를 중심으로 이만큼의 가로 폭과
const CUT_DOWN := 210.0           # 아래쪽 이만큼까지를 가리는 앞 건물은 낮게 잘라 보여요 (빽빽한 도심에서 길이 보이게)
const NEAR_FLOORS := 2            # 이 층수까지는 보통 방법으로 그려요


## 화면 좌표를 그리기 기준점에서 잰 값으로 돌려줘요.
## 지도가 아주 넓어서 좌표가 수십만까지 커지는데, 그대로 그리면 숫자가 뭉개져서 도형이 깨져요.
## 그래서 플레이어 근처를 기준점(_origin)으로 잡고, 거기서부터의 거리로 그려요.
var _alp: Relief = null            # 가까이에 산이 있을 때만 (relief.gd)

func _iso_t(tx: float, ty: float) -> Vector2:
	if _alp != null:
		return Vector2((tx - ty) * WorldMap.ISO_W * 0.5 - _ox, (tx + ty) * WorldMap.ISO_H * 0.5 - _oy - _alp.at(tx, ty))
	return Vector2((tx - ty) * WorldMap.ISO_W * 0.5 - _ox, (tx + ty) * WorldMap.ISO_H * 0.5 - _oy)


func _iso(pos: Vector2) -> Vector2:
	return _iso_t(pos.x / WorldMap.TILE, pos.y / WorldMap.TILE)


func _update_view_range() -> void:
	var half := Vector2(640, 360)
	_alp = world.relief if world.relief != null and world.relief.rect.grow(Relief.FAR).has_point(Vector2i(player.position / WorldMap.TILE)) else null
	var peak := 0.0
	if _alp != null:
		_alp.grid()
		peak = _alp.top                  # 산은 화면 아래의 땅에서도 솟아 보여요
	var center := world.iso(player.position)
	# 기준점에서 너무 멀어지면 기준점을 옮겨요.
	if absf(center.x - _ox) > 4000.0 or absf(center.y - _oy) > 4000.0:
		_ox = roundf(center.x / 64.0) * 64.0
		_oy = roundf(center.y / 64.0) * 64.0
		position = Vector2(_ox, _oy)
		for key: Vector2i in _chunks:
			_chunks[key].position = _chunks[key].base - position + Vector2(0, _sunk)
	var cam := get_viewport().get_camera_2d()
	if cam != null:
		center = cam.get_screen_center_position()
		half = get_viewport_rect().size / cam.zoom * 0.5
	_view = Rect2(center - half, half * 2.0).grow(80.0)
	var hw := WorldMap.ISO_W * 0.5
	var hh := WorldMap.ISO_H * 0.5
	# 위층에 있으면 바깥 땅은 그만큼 아래로 내려가 보여요.
	var sunk := world.floors.height()
	if sunk != _sunk:
		_sunk = sunk
		for key: Vector2i in _chunks:
			_chunks[key].position = _chunks[key].base - position + Vector2(0, _sunk)
	# 건물은 화면 아래쪽 칸에서도 위로 솟아 보이니까 아래로 더 넉넉히 잡아요. 더 높은 건물은 _find_talls가 따로 챙겨요.
	_d0 = floori((_view.position.y - _sunk) / hh) - 1
	if player.position.y >= 0.0:
		_d0 = maxi(0, _d0)
	_d1 = mini(world.width + world.height - 2, ceili((_view.end.y - _sunk + peak + WorldMap.height_of(NEAR_FLOORS)) / hh) + 1)
	_e0 = floori(_view.position.x / hw) - 1
	_e1 = ceili(_view.end.x / hw) + 1
	_view.position -= Vector2(_ox, _oy)   # 이 뒤로는 기준점에서 잰 값으로 써요


## 대각선 d에서 화면에 보이는 x 범위 (처음, 끝)
func _x_range(d: int) -> Vector2i:
	var xa := maxi(maxi(0, d - (world.height - 1)), ceili((d + _e0) / 2.0))
	var xb := mini(mini(world.width - 1, d if player.position.y >= 0.0 else d - world.low), floori((d + _e1) / 2.0))
	return Vector2i(xa, xb)


## 지붕에 가려서 안 보이는 곳에 있는지 (내가 들어가 있지 않은 건물 안)
func _hidden(pos: Vector2, lift: float) -> bool:
	var cell := world.cell_of(pos)
	return lift < 0.3 and world.roof_of(cell) > 0 and world.walkable(cell, 0) and world.building_at(cell) != _open


func _draw() -> void:
	_update_view_range()
	_find_cutaway()
	rooms.check()
	built.update()
	tremor.tick()
	_redo = BLOCK_BUDGET
	_fresh = 0
	if world.floors.now == 0:
		_draw_layer()
		return
	# 위층: 바깥을 그만큼 아래로 내려서 먼저 그리고, 그 위에 지금 층을 그려요.
	_oy -= _sunk
	_draw_layer()
	_oy += _sunk
	draw_rect(_view, Color(0.03, 0.04, 0.07, 0.42))
	_within = true
	_open = world.floors.bid
	_draw_storey()
	_open = -1
	_within = false


## 지금 층의 바닥과, 그 위의 벽과 가구와 사람들
var _storey: Mesh2 = null          # 지금 층의 바닥. 바뀔 때만 다시 만들어요
var _storey_of := []
var _tucked := {}                  # 다리 밑에 있어서 먼저 그린 배들 (boating.gd)
func _draw_storey() -> void:
	var r := world.floors.rect
	var now := [world.floors.bid, world.floors.now, _rev, world._zone_rev, world.things_rev]
	if _storey == null or now != _storey_of:
		_storey_of = now
		_storey = Mesh2.new()
		_storey.base = Vector2(_ox, _oy)
		_m = _storey
		for y in range(r.position.y, r.end.y):
			for x in range(r.position.x, r.end.x):
				_ground_cell(x, y)
	else:
		_storey.rebase(Vector2(_ox, _oy))
	_m = _batch
	_join(_storey)
	_batch.cols.append_array(_storey.cols)
	_draw_glow()
	_draw_traps()
	_flush()
	_draw_stains()
	_draw_corpses()
	for u: Node in under:
		u.draw_on(self)
	sun.beams(self, r, world.floors.bid)
	_flush()
	_draw_shade()
	rooms.draw_fog()
	_flush()
	_draw_build_cursor()
	var actors := _line_up()
	var next := 0
	for d in range(r.position.x + r.position.y, r.end.x + r.end.y):
		while next < actors.size() and actors[next]["depth"] <= d + 0.5:
			_draw_actor(actors[next]["node"], actors[next])
			next += 1
		rooms.draw_row(d)
		while next < actors.size() and actors[next]["depth"] <= d + 1:
			_draw_actor(actors[next]["node"], actors[next])
			next += 1
		for x in range(maxi(r.position.x, d - r.end.y + 1), mini(r.end.x - 1, d - r.position.y) + 1):
			var cell := Vector2i(x, d - x)
			if rooms.on and rooms.light(cell) < 0.06:
				continue
			var t := world.tile_at(cell)
			if PROPS.contains(t):
				_put_prop(cell, t, 1.0)
			elif world.loot.has(Vector3i(x, cell.y, 0)):
				var from := _m.cols.size()
				_draw_crate(cell, 0, 1.0)
				if not sight.cell_seen(cell):
					_dim_from(from, 0.5 - 0.3 * _dusk())
	while next < actors.size():
		_draw_actor(actors[next]["node"], actors[next])
		next += 1
	_flush()
	_draw_bits()


## 사람과 좀비를 깊이(뒤 → 앞) 순서로 줄 세워요. 화면 밖이나 다른 층에 있는 이는 건너뛰어요.
func _line_up() -> Array[Dictionary]:
	var up := world.floors.now > 0
	var near_own := not built.rows.is_empty() and not up
	var actors: Array[Dictionary] = []
	if (not up or _within) and not (player.asleep and player.vehicle != null) and not boarding.busy(player):
		actors.append({"depth": _depth(player.lying, world.lift_of(player.level)) + 0.6 if player.asleep else _depth(player.position, player.lift) + rooms.nudge(player.position) + (Carpentry.nudge(world, player.position) if near_own else 0.0), "node": player})
	for group: Node in [zombies, residents, raiders, customers, animals]:
		for n: Node2D in group.get_children():
			if not n.visible or n.get_meta("seen", 1.0) <= 0.02 or boarding.busy(n):
				continue
			var high: float = n.lift if (n is Zombie or n is Raider or n is Animal) else 0.0
			if _view.has_point(_iso(n.position) - Vector2(0, high * WorldMap.LOW_H)) and not _hidden(n.position, high) \
					and (not up or world.floors.has(world.cell_of(n.position)) == _within):
				actors.append({"depth": 1e12 if n is Animal and high > 1.0 else _depth(n.position, high) - (0.4 if n is Animal and n.dead() else 0.0) + rooms.nudge(n.position) + (Carpentry.nudge(world, n.position) if near_own and high <= 0.3 else 0.0), "node": n})
	if funfair != null and not up:
		funfair.line_up(self, actors)
		zoo.line_up(self, actors)
	if vehicles != null and not _within:
		boarding.line_up(self, actors, _deep)
		var around := _view.grow(220.0)
		for car: Vehicle in vehicles.get_children():
			if _tucked.has(car):
				continue                   # 다리 밑의 배는 벌써 그렸어요
			if around.has_point(_iso(car.position) if car.alt <= 0.0 and car.level == 0 and car.ramp == 0.0 else _iso(car.position) - Vector2(0, car.height() * WorldMap.LOW_H)):
				var strips := _strips(car)
				var skin := _strip_skin(car) if not strips.is_empty() else []
				for i in strips.size():
					actors.append({"depth": strips[i][2], "node": car, "skin": skin, "strip": strips[i], "first": i == 0, "last": i == strips.size() - 1})
				if strips.is_empty():
					# 떠 있는 것은 건물에 가려지지 않게 맨 나중에 그려요.
					actors.append({"depth": 1e12 if car.alt > 0.3 else _depth(car.position, 0.0) + (2.5 if car.level > 0 else 0.01), "node": car})
	actors.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["depth"] < b["depth"])
	return actors


## 그 차 조각들의 가장 먼 깊이와 가장 가까운 깊이 (boarding.gd)
func _deep(car: Vehicle) -> Array:
	var all := _strips(car).map(func(e: Array) -> float: return e[2])
	if all.is_empty():
		all = [_depth(car.position, 0.0) + (2.5 if car.level > 0 else 0.01)]
	return [all.min(), all.max()]


## 긴 차는 세로로 잘라서 조각마다 깊이를 따로 재요. 그래야 차 옆이나 뒤에 선 사람이 바르게 가려져요.
## 조각: [화면에서 왼쪽 끝, 오른쪽 끝 (차 가운데가 0), 깊이]. 짧거나 떠 있는 것은 자르지 않아요 (빈 목록). 뒤 → 앞 순서예요
func _strips(car: Vehicle) -> Array:
	var long: float = car.stats()["len"]
	if long < 2.2 or car.kind in ["trailer", "handcar"] or car.alt > 0.0 or car.level > 0 and world.deck_at(world.cell_of(car.position)) == 0 or not Art.ready() or car.stats()["medium"] != "ground":
		return []
	var across := car.heading.x - car.heading.y      # 앞으로 한 칸 갈 때 화면에서 옆으로 가는 정도
	var down := car.heading.x + car.heading.y
	var wide: float = (absf(across) * long + absf(down) * float(car.stats()["wide"])) * 32.0 * 0.5
	var n := clampi(roundi(wide * 2.0 / 34.0), 1, 9 if long < 8.0 else 16)
	var out := []
	for i in n:
		var a := lerpf(-wide, wide, float(i) / n)
		var b := lerpf(-wide, wide, float(i + 1) / n)
		var t := clampf((a + b) * 0.5 / 32.0 * across / (across * across + 0.12), -long * 0.5, long * 0.5)
		out.append([a if i > 0 else -999.0, b if i < n - 1 else 999.0, _depth(car.position, 0.0) + down * t + 0.01 + (1.5 if car.level > 0 or car.ramp > 0.3 else 0.0)])
	if out[0][2] > out[-1][2]:
		out.reverse()
	return out


## 지도 전체를 뒤에서 앞으로 그려요.
func _draw_layer() -> void:
	_m = _batch
	if _alp is LabRelief:
		(_alp as LabRelief).show(self)
	if world.floors.now == 0:
		_draw_glow()
	_draw_traps()
	_flush()
	_draw_scorch()
	if world.floors.now == 0:
		_draw_aftermath()
	Stadium.draw_lines(self)
	_draw_stains()
	_m = _batch
	Woods.draw_tracks(self)
	_flush()
	if storms != null and world.floors.now == 0:
		_m = _batch
		storms.draw_prints(self)
		_flush()
	_draw_corpses()
	for u: Node in under:
		u.draw_on(self)
	Lanterns.glow(self)
	Plumbing.draw_pipes(self)
	Blueprint.draw(self)
	Upkeep.draw(self)
	Nightwatch.glow(self)
	_flush()
	sun.draw(self)
	if _open >= 0 and world.floors.now == 0:
		_m = _batch
		sun.beams(self, Buildings.rect_of(world.buildings[_open]), _open)
		_flush()
	_draw_drops()
	if world.floors.now == 0:
		_draw_shade()
		rooms.draw_fog()
		_flush()
	Boating.draw(self)
	if rig != null:
		rig.draw(self)
	_draw_camp()
	_draw_build_cursor()
	_flush()
	var actors := _line_up()
	var elevated := player.lift > 0.3 or world.floors.now > 0
	var body := _iso(player.position) - Vector2(0, 22)
	Venue.looks(self)
	Airport.looks(self)
	Airport.shade(self)
	var talls := _find_talls(body, elevated)
	_refresh_neighbors()
	var last := _d1
	for t: Rect2i in talls:
		last = maxi(last, t.end.x + t.end.y - 2)
	var player_drawn := false
	var inside := rooms.on and world.floors.now == 0
	var own := not built.rows.is_empty()
	var next := 0
	_gather_marks()
	_gather_strewn()
	decks.clear()
	if world.plan != null and world.floors.now == 0 and not world.plan.ways.is_empty():
		for sec: Sector in world._sectors.values():
			if not sec.span.is_empty():
				decks.append(sec)
		if not decks.is_empty():
			last = maxi(last, _d1 + 7)      # 발치는 화면 아래여도 고가의 위는 보여요
	for d in range(_d0, last + 1):
		if venue_boards.has(d - 1):
			for one: Dictionary in venue_boards[d - 1]:
				Venue.board(self, one)
		if air_rows.has(d - 1):
			Airport.draw_row(self, d - 1)
		if _marks.has(d):
			_draw_marks(d)
		if inside or own and built.rows.has(d):
			while next < actors.size() and actors[next]["depth"] <= d + 0.5:
				player_drawn = player_drawn or actors[next]["node"] == player
				_draw_actor(actors[next]["node"], actors[next])
				next += 1
			rooms.draw_row(d)
			built.draw_row(d)
		while next < actors.size() and actors[next]["depth"] <= d + 1:
			var node: Node2D = actors[next]["node"]
			_draw_actor(node, actors[next])
			if node == player:
				player_drawn = true
				Carpentry.draw_rail(self)
			next += 1
		var xr := _x_range(d)
		if d > _d1:
			# 화면 아래에 서 있지만 위로 솟아서 보이는 높은 건물들만
			for t: Rect2i in talls:
				_draw_row(d, maxi(xr.x, maxi(t.position.x, d - t.end.y + 1)), mini(xr.y, mini(t.end.x - 1, d - t.position.y)), body, player_drawn and not elevated)
			if not decks.is_empty():
				Highway.draw_row(self, d)
			continue
		_draw_row(d, xr.x, xr.y, body, player_drawn and not elevated)
		if not decks.is_empty():
			Highway.draw_row(self, d)
	while next < actors.size():
		_draw_actor(actors[next]["node"], actors[next])
		next += 1
	_m = _batch
	Plumbing.draw_over(self)
	_flush()
	_draw_ziplines()
	_draw_signs()
	_m = _batch
	for u: Node in over:
		u.draw_over(self)
	_flush()
	if world.floors.now == 0:
		_draw_bits()


## 높은 건물 가운데, 화면 아래로 벗어났지만 꼭대기가 보이는 것들의 자리. 나를 가리는 건물은 _cut에 적어 둬요.
func _find_talls(body: Vector2, elevated: bool) -> Array[Rect2i]:
	var out: Array[Rect2i] = []
	_cut.clear()
	_fade.clear()
	var home := Rect2i()               # 들어가 있는 집. 그 앞을 가리는 이웃집도 비쳐요
	var wide := 0.0
	if _open >= 0:
		home = Buildings.rect_of(world.buildings[_open])
		wide = clampf((home.size.x + home.size.y) * 13.0, 0.0, 330.0)
	_hole = lerpf(_hole, wide, 1.0 - exp(-8.0 * get_process_delta_time()))
	if material != null:
		material.set_shader_parameter("hole_at", body)
		material.set_shader_parameter("hole_r", Vector2(85.0 + _hole * 0.8, 250.0 + _hole))
	var here := world.cell_of(player.position)
	if _tall_list.is_empty():
		_ghosts.clear()
		_mach_list.clear()
		for key: Vector2i in world._sectors:
			var sec: Sector = world._sectors[key]
			if not sec.gauged:
				# 큰 기계와 명물은 못 부수니까 구역마다 한 번만 찾아요
				sec.gauged = true
				var things := sec.things
				sec.high.append_array(Venue.talls(world, sec))
				sec.high.append_array(Airport.talls(world, sec))
				if not street_look(key * 64).is_empty():
					# 높은 가로등과 신호등도 발이 화면 아래에 있을 때부터 보여요
					var up: float = street_look(key * 64)["up"] + 40.0
					for i in sec.tiles.size():
						if sec.tiles[i] == "l":
							var c := key * 64 + Vector2i(i & 63, i >> 6)
							var o := world.iso_t(c.x, c.y)
							sec.high.append([Rect2i(c, Vector2i.ONE), o.x - 140.0, o.x + 140.0, o.y, maxf(up, 190.0 if Streets.corner(c, true) >= 0 else 0.0)])
				for c: Vector2i in things:
					if things[c].has("m") and int(Plants.box(things[c]["m"])[2]) > 100:
						var size := Plants.span(things[c]["m"], int(things[c]["rot"]))
						var from := c - size + Vector2i.ONE
						sec.high.append([Rect2i(from, size), world.iso_t(from.x, c.y + 1).x, world.iso_t(c.x + 1, from.y).x, world.iso_t(from.x, from.y).y, float(Plants.box(things[c]["m"])[2])])
			_mach_list.append_array(sec.high)
		for id: int in world.buildings:
			var b: Dictionary = world.buildings[id]
			if b["roof"] >= (1 if Art.ready() else 2):
				var at := Buildings.rect_of(b)
				_tall_list.append([id, at, b["roof"], world.iso_t(at.position.x, at.end.y).x, world.iso_t(at.end.x, at.position.y).x,
					world.iso_t(at.position.x, at.position.y).y, world.iso_t(at.end.x, at.end.y).y, float(b.get("cap", 0))])
	var see := Rect2(_view.position + Vector2(_ox, _oy), _view.size)
	for e in _mach_list:
		if e[2] > see.position.x and e[1] < see.end.x and e[3] - e[4] < see.end.y and e[0].end.x + e[0].end.y - 2 > _d1:
			out.append(e[0])
	for t in _tall_list:
		if t[4] < see.position.x or t[3] > see.end.x or t[6] < see.position.y:
			continue
		var n: int = t[2]
		var high := WorldMap.height_of(n)
		var id: int = t[0]
		if t[5] - high - t[7] > see.end.y or id == _open or id == world.floors.bid:
			continue
		var r: Rect2i = t[1]
		var left: float = t[3] - _ox
		var right: float = t[4] - _ox
		if Art.ready():
			var near := 0.0
			if home.size.x > 0 and Rect2i(home.position, home.size + Vector2i(6, 6)).intersects(r) and (r.position.x >= home.end.x or r.position.y >= home.end.y):
				near = 1.0
			elif not elevated and (r.end.x > here.x and r.end.y > here.y) and not r.has_point(here):
				# 내 몸을 가리면 비치고, 가리기 직전부터 서서히 옅어져요
				var top := _roofline(r, clampf(body.x, left, right)) - high - (44.0 if world.buildings[id]["type"] in PITCHED else 4.0)
				near = clampf((body.y + 95.0 - top) / 70.0, 0.0, 1.0) * clampf((95.0 - maxf(left - body.x, body.x - right)) / 70.0, 0.0, 1.0)
			if near > 0.03:
				_cut[id] = false
				_fade[id] = ceili(near * 16.0)
			if (n > NEAR_FLOORS or t[7] > 0.0) and r.end.x + r.end.y - 2 > _d1:
				out.append(r)
			continue
		if not elevated and (r.end.x > here.x and r.end.y > here.y) and not r.has_point(here) \
				and body.x > left - CUT_SIDE and body.x < right + CUT_SIDE and _roofline(r, clampf(body.x, left, right)) - high < body.y + CUT_DOWN:
			_cut[id] = false
		elif (n > NEAR_FLOORS or t[7] > 0.0) and r.end.x + r.end.y - 2 > _d1:
			out.append(r)
	return out


var _fade := {}                   # 나를 가리는 건물 → 얼마나 비치게 할지 (1 ~ 16)
var _hole := 0.0


## from부터 그린 것도 그 건물과 같이 비치게 해요
func _veil_from(from: int, id: int) -> void:
	var much: int = _fade.get(id, 0)
	if much == 0 or from >= _m.pts.size():
		return
	_m.pad()
	for i in range(from, _m.uvs.size()):
		_m.uvs[i] += Vector2(0, 2.0 * much)


const PITCHED: Array[String] = ["house", "lodge", "hovel"]
var _was_cut := {}                # 지난번에 잘라 그린 건물들
var _was_open := [-1, -1]


## 잘리거나 열린 건물이 바뀌었으면, 그 건물에 붙은 이웃 벽을 다시 만들어요 (가려져서 안 그린 층이 드러나니까).
func _refresh_neighbors() -> void:
	var changed: Array[int] = []
	for id: int in _cut:
		if not _was_cut.has(id):
			changed.append(id)
	for id: int in _was_cut:
		if not _cut.has(id):
			changed.append(id)
	var now := [_open, world.floors.bid]
	if now != _was_open:
		for id: int in now + _was_open:
			changed.append(id)
		_was_open = now
	if changed.is_empty():
		return
	_was_cut = _cut.duplicate()
	for id in changed:
		if not world.buildings.has(id):
			continue
		var r := Buildings.rect_of(world.buildings[id])
		for x in range(r.position.x, r.end.x):
			_stale(Vector2i(x, r.position.y - 1))
		for y in range(r.position.y, r.end.y):
			_stale(Vector2i(r.position.x - 1, y))


## 이 건물의 뒤쪽 지붕선이 화면의 가로 자리 sx에서 땅으로 치면 어느 높이인지
func _roofline(r: Rect2i, sx: float) -> float:
	var back := _iso_t(r.position.x, r.position.y)
	return back.y + absf(sx - back.x) * WorldMap.ISO_H / WorldMap.ISO_W


## 대각선 한 줄. 구역마다 그릴 것이 있는 칸만 차례로 그려요 (sector.gd의 busy).
## 건물은 칸마다 따로 그리지 않고, 그 줄에 걸친 만큼을 한 번에 그려요 (도심에서 훨씬 빨라요).
func _draw_row(d: int, x0: int, x1: int, body: Vector2, veil: bool) -> void:
	var from := x0
	var deep := d * WorldMap.ISO_H * 0.5 - _oy - _view.end.y      # 이 줄의 땅이 화면 아래로 내려간 만큼
	var plain := deep
	var next := x0                  # 여기까지는 벌써 그렸어요
	var group := -1                 # 경기장의 여덟 칸 묶음 가운데 마지막으로 그린 것
	while from <= x1:
		var ky := (d - from) >> 6
		var to := mini(x1, mini(from | 63, d - ky * 64))      # 한 구역 안에 있는 만큼
		var sec := world._sector_at(Vector2i(from, d - from))
		if sec == null:
			from = to + 1
			continue
		if not sec.rails_known:
			Boating.rail_map(world, sec)
		if not sec.busy_known:
			sec.find_busy()
		var left := from & ~63
		var masked := not sec.venue.is_empty()
		for u in sec.busy[(from & 63) + ((d - from) & 63)]:
			var x := left + u
			if x > to:
				break
			if x < next or x < from:
				continue
			var i := ((d - x) & 63) * 64 + u
			if _alp != null:
				deep = plain - _alp.at(x, d - x)
				if deep > WorldMap.height_of(40) and not masked:
					continue
			if masked and sec.venue_mask[i] > 0:
				if x >> 3 != group:
					group = x >> 3
					Venue.put(self, sec.venue, x, d)
				if Venue.shuts(self, sec.venue, sec.venue_mask[i]):
					continue
			if sec.roof[i] > 0 and sec.bid[i] > 0:
				var id := sec.bid_base + sec.bid[i] - 1
				var b: Dictionary = world.buildings[id]
				var last := mini(int(b["x"]) + int(b["w"]) - 1, d - int(b["y"]))
				if _cut.has(id) and not (world.floors.now > 0 and id == world.floors.bid):
					if not _cut[id]:
						_cut[id] = true
						_put_ghost(id)
					if not _fade.has(id):
						next = last + 1
						continue
				if deep > WorldMap.height_of(b["roof"]) + OVERTOP and not b.has("cap"):
					next = last + 1         # 지붕 끝까지 화면 아래에 있어요
					continue
				var first := maxi(int(b["x"]), d - int(b["y"]) - int(b["h"]) + 1)
				# 옆으로 떨어져서 나를 가릴 수 없는 줄은 비쳐 보이게 할 칸이 없어요 (_covers와 같은 폭)
				var aside := body.x < (first * 2 - d) * 32.0 - _ox - 46.0 or body.x > (last * 2 - d) * 32.0 - _ox + 46.0
				if _fresh > FRESH and not _slices.has(Vector2i(id, d)):
					# 아직 화면 밖의 여백에 있는 줄은 바쁘면 다음 프레임에 만들어요 (_view는 화면보다 80픽셀 넓어요)
					var foot := d * 16.0 - _oy + 32.0
					if foot < _view.position.y + 70.0 or (deep > WorldMap.height_of(b["roof"]) + 110.0 and not b.has("cap")) \
							or (last * 2 - d + 1) * 32.0 - _ox < _view.position.x + 50.0 or (first * 2 - d - 1) * 32.0 - _ox > _view.end.x - 50.0:
						next = last + 1
						continue
				if _whole(id, b, d, body, veil and not aside):
					_put_slice(id, b, d, first, last)
					next = last + 1
					continue
			if deep > OVERTOP and "tkRFBwdo".contains(sec.tiles[i]) and sec.roof[i] == 0:
				continue
			_draw_cell(Vector2i(x, d - x), body, veil)
		from = to + 1
	if _strewn.has(d):
		for x: int in _strewn[d]:
			if x >= x0 and x <= x1:
				_draw_cell(Vector2i(x, d - x), body, veil)


const FRESH := 1200               # 한 프레임에 화면 밖의 건물 모양을 미리 만드는 데 쓰는 시간 (마이크로초)
var _fresh := 0                   # 이번 프레임에 건물 모양을 새로 만드느라 쓴 시간
const OVERTOP := 220.0             # 지붕 위의 물탱크나 나무가 제 높이보다 더 솟는 만큼
var decks: Array[Sector] = []      # 고가가 지나는 구역들 (highway.gd)
var deck_rows := {}                # 고가의 줄마다 만들어 둔 모양
var _strewn := {}                 # 대각선 → 빈 땅에 놓인 상자와 구름다리가 지나는 칸의 x
var _strewn_of := Vector2i(-1, -1)

## 빈 땅에 놓인 것들을 대각선마다 모아요. 개수가 달라졌을 때와, 가끔 한 번씩 다시 모아요
func _gather_strewn() -> void:
	var now := Vector2i(world.loot.size() + (int(_time) / 2) * 100000, world.bridges.size() + world.snares.size() * 1000)
	if now == _strewn_of:
		return
	_strewn_of = now
	_strewn.clear()
	var cells := {}
	for k: Vector3i in world.bridges:
		cells[Vector2i(k.x, k.y)] = true
	for c: Vector2i in world.snares:
		cells[c] = true
	var fresh := false                 # 새 구역의 풀은 한 번에 한 구역씩만 셈해요
	for s: Sector in world._sectors.values():
		if s.wild_of != world.season:
			if fresh:
				_strewn_of = Vector2i(-1, -1)
				continue
			fresh = true
		for c: Vector2i in Woods.grown(world, s):
			cells[c] = true
	for k: Vector3i in world.loot:
		if k.z == 0:
			cells[Vector2i(k.x, k.y)] = true
	for c: Vector2i in cells:
		var sec := world._sector_at(c)
		if sec == null:
			continue
		var i := (c.y & 63) * 64 + (c.x & 63)
		if sec.roof[i] > 0 or Sector.tall(sec.tiles[i]) or sec.paving[i] == Sector.PIER or sec.rails.has(c) or (sec.things.has(c) and not SCENES.has(sec.things[c]["id"])) or (not sec.venue.is_empty() and sec.venue_mask[i] > 0):
			continue                # 그런 칸은 _draw_row가 벌써 그려요
		var d := c.x + c.y
		if not _strewn.has(d):
			_strewn[d] = []
		_strewn[d].append(c.x)


## 이 건물의 이 줄을 한 번에 그려도 되는지 (안을 보여 주거나 비쳐 보이게 하는 중이면 칸마다 그려요)
func _whole(id: int, b: Dictionary, d: int, body: Vector2, veil: bool) -> bool:
	if id == _open or (world.floors.now > 0 and id == world.floors.bid):
		return false
	if Art.ready():
		return true
	if veil:
		var y := (d + 1) * WorldMap.ISO_H * 0.5 - _oy
		if body.y > y - WorldMap.height_of(b["roof"]) - 24.0 and body.y < y + 24.0:
			return false
	if _open >= 0:
		var ob: Dictionary = world.buildings[_open]
		if Rect2i(ob["x"], ob["y"], int(ob["w"]) + 5, int(ob["h"]) + 5).intersects(Buildings.rect_of(b)):
			return false
	return true


## 건물 한 채에서 대각선 d에 걸친 칸들 (x0 ~ x1)의 모양을 한 덩어리로 만들어 두고 써요.
func _put_slice(id: int, b: Dictionary, d: int, x0: int, x1: int) -> void:
	var key := Vector2i(id, d)
	var made: Mesh2 = _slices.get(key)
	if made == null or (made.rev != _rev and _redo > 0):
		var since := Time.get_ticks_usec()
		if made == null:
			_drop_oldest(_slices, 2500)
		else:
			_redo -= x1 - x0 + 3
		made = Mesh2.new()
		made.rev = _rev
		made.base = Vector2(_ox, _oy)
		var h := WorldMap.height_of(b["roof"])
		var right := Mesh2.new()
		var roof := Mesh2.new()
		var one := Mesh2.new()
		for x in range(x0, x1 + 1):
			one.clear()
			_m = one
			_draw_block(Vector2i(x, d - x), b["roof"], h, 1.0)
			one.pad()
			made.take(one, 0, one.right_from)
			right.take(one, one.right_from, one.roof_from)
			roof.take(one, one.roof_from, one.pts.size())
		made.right_from = made.pts.size()
		made.take(right, 0, right.pts.size())
		made.roof_from = made.pts.size()
		made.take(roof, 0, roof.pts.size())
		_bathe(made, 0, Vector2i(x0, d - x0))
		_m = _batch
		_slices[key] = made
		_fresh += Time.get_ticks_usec() - since
	else:
		made.rebase(Vector2(_ox, _oy))
	_join(made, _fade.get(id, 0))
	var k := 1.0 - 0.7 * _dusk()
	var bright := k >= 1.0 or _see_all() or _floodlit(Vector2i(x0, d - x0))
	if bright:
		_batch.cols.append_array(made.cols)
	else:
		# 벽면마다 그 앞의 땅이 보이면 빛이 닿는 거예요. 벽은 줄의 양 끝 칸에만 있어요.
		var dark := made.dimmed(k)
		_batch.cols.append_array((made.cols if sight.cell_seen(Vector2i(x0, d - x0 + 1)) else dark).slice(0, made.right_from))
		_batch.cols.append_array((made.cols if sight.cell_seen(Vector2i(x1 + 1, d - x1)) else dark).slice(made.right_from, made.roof_from))
		_batch.cols.append_array(dark.slice(made.roof_from))
	if not tremor.marks.is_empty():
		for x in range(x0, x1 + 1):
			if tremor.marks.has(Vector2i(x, d - x)):
				tremor.over(Vector2i(x, d - x), b, 1.0 if bright else k)
	# 옥상에 놓인 상자
	if made.crates_of != world.loot.size() or made.crates_rev != _rev:
		made.crates_of = world.loot.size()
		made.crates_rev = _rev
		made.crates.clear()
		for x in range(x0, x1 + 1):
			if world.loot.has(Vector3i(x, d - x, b["roof"])):
				made.crates.append(Vector2i(x, d - x))
	if made.tops_rev != world.things_rev:
		made.tops_rev = world.things_rev
		made.tops.clear()
		for x in range(x0, x1 + 1):
			if _tops.has(Vector2i(x, d - x)):
				made.tops.append(Vector2i(x, d - x))
	for cell in made.tops:
		var from := _m.cols.size()
		_draw_top(cell, b["roof"], 1.0)
		_veil_from(from, id)
		if not bright:
			_dim_from(from, k)
	for cell in made.crates:
		if world.loot.has(Vector3i(cell.x, cell.y, b["roof"])):
			var from := _m.cols.size()
			_draw_crate(cell, b["roof"], 1.0)
			_veil_from(from, id)
			if not bright:
				_dim_from(from, k)


var _bare := Vector2i(-99999, -99999)      # 지붕 밑을 그리는 중인 칸

func _draw_cell(cell: Vector2i, body: Vector2, veil: bool) -> void:
	# 한 프레임에 천 번 넘게 불리니까 구역에서 바로 읽어요.
	var sec := world._sector_at(cell)
	if sec == null:
		return
	var x := cell.x
	var i := (cell.y & 63) * 64 + (x & 63)
	var t: String = sec.tiles[i]
	var top := sec.roof[i]
	if top > 0:
		var id := sec.bid_base + sec.bid[i] - 1 if sec.bid[i] > 0 else -1
		if world.floors.now > 0 and id == world.floors.bid:
			# 내가 있는 층 아래만. 안쪽 칸은 지금 층의 바닥에 다 가려지니까 벽이 있는 가장자리만 그려요
			var r := world.floors.rect
			if x == r.end.x - 1 or cell.y == r.end.y - 1:
				_draw_block(cell, world.floors.now, _sunk, 0.999)
			return
		if id < 0 and (world.slabs.has(cell) or t == "M"):
			if _bare != cell:
				# 지붕을 걷었거나 비쳐 보이는 칸은 안에 놓은 것부터 그리고, 그 위에 지붕과 계단
				if t != "M" and t != "^" and (built.under.has(cell) or built.faint.has(cell)):
					_bare = cell
					_draw_cell(cell, body, veil)
					_bare = Vector2i(-99999, -99999)
				Carpentry.draw_cell(self, built, cell)
				return
		elif _open < 0 or id != _open:
			var h := WorldMap.height_of(top)
			# 사람을 가리는 건물은 반투명하게 해서 안 보이는 일이 없게 해요.
			var alpha := 1.0
			if _cut.has(id):
				if not _cut[id]:
					_cut[id] = true
					_put_ghost(id)
				if not _fade.has(id):
					return
			if veil and not Art.ready() and _covers(cell, h, body):
				alpha = 0.3
			# 들어가 있는 건물의 앞쪽을 가리는 이웃 건물도 비쳐 보이게 해요.
			if _open >= 0 and not Art.ready():
				var ob: Dictionary = world.buildings[_open]
				if x >= ob["x"] and cell.y >= ob["y"] and x < ob["x"] + ob["w"] + 5 and cell.y < ob["y"] + ob["h"] + 5:
					alpha = 0.25
			_put_block(cell, top, h, alpha)
			if _tops.has(cell):
				var at := _m.cols.size()
				_draw_top(cell, top, alpha)
				if not _see_all() and not _floodlit(cell):
					_dim_from(at, 1.0 - 0.7 * _dusk())
			if world.loot.has(Vector3i(x, cell.y, top)):
				var from := _m.cols.size()
				_draw_crate(cell, top, alpha)
				if not _see_all():
					_dim_from(from, 1.0 - 0.7 * _dusk())
			return
		if id >= 0 and rooms.on and rooms.light(cell) < 0.06:
			return                         # 안 보이는 방
	if not world.bridges.is_empty():
		_draw_bridge(cell)
	if not world.snares.is_empty() and world.snares.has(cell):
		Snares.draw(self, cell, false)
	if not sec.wild.is_empty() and sec.wild.has(cell) and world.floors.now == 0 and Woods.at(world, cell) != "":
		Woods.draw_wild(self, cell, sec.wild[cell])
	if t == ".":
		if sec.paving[i] == Sector.PIER:
			Boating.posts(self, cell)
		elif not sec.rails_known or not sec.rails.is_empty():
			var ways: int = Boating.rail_map(world, sec).get(cell, 0)
			if ways > 0:
				Canals.rails(self, cell, ways)
	if PROPS.contains(t):
		if not tremor.live.is_empty():
			var key: Variant = tremor.key_of(cell)
			if tremor.live.has(key):
				var first := _m.pts.size()
				_draw_prop(cell, t, sec, body, veil)
				var root: Vector2i = key if key is Vector2i else cell
				tremor.sway(_m, first, _iso_t(root.x + 0.5, root.y + 0.5).y, tremor.at(key))
				return
		_draw_prop(cell, t, sec, body, veil)
		return
	if t == "T":
		_draw_trader(cell)
	elif t == "W" or t == "G" or t == "P" or t == "S" or t == "D" or t == "A" or t == "L" or t == "K" or Homestead.BLANK.has(t):
		_draw_facility(cell, t)
	elif world.loot.has(Vector3i(x, cell.y, 0)):
		var from := _m.cols.size()
		_draw_crate(cell, 0, 1.0)
		if not _see_all() and not sight.cell_seen(cell):
			_dim_from(from, 0.5 - 0.3 * _dusk())
	elif not sec.things.is_empty() and sec.things.has(cell) and (world.floors.now == 0 or sec.things[cell]["id"] == "machover") and not SCENES.has(sec.things[cell]["id"]):
		var from := _m.cols.size()
		if sec.things[cell]["id"] == "machover":
			# 머리 위의 것 (패루, 성문, 등): 나를 가리면 비쳐 보이고, 밝기는 통째로 같아요
			var main := world.thing_root(cell)
			var one := world.thing_at(main)
			var id: String = one.get("m", "")
			if id != "":
				var tall := float(Plants.box(id)[2])
				_draw_thing(cell, one, 0.0, 0.4 if tall > 120.0 and _behind(main) and Plants.hides(self, main, id, int(one["rot"]), body) else 1.0)
				_dim_from(from, _mach_light(main, Plants.span(id, int(one["rot"])), id))
				_bathe(_m, from, cell)
			return
		_draw_thing(cell, sec.things[cell], 0.0, 1.0)
		_bathe(_m, from, cell)
		if not _see_all() and not _floodlit(cell) and not sight.cell_seen(cell):
			_dim_from(from, 0.5 - 0.3 * _dusk())


## 물건 한 칸: 나무, 울타리, 가구, 문 …
func _draw_prop(cell: Vector2i, t: String, sec: Sector, body: Vector2, veil: bool) -> void:
	var up := 0.0
	if veil and t == "t":
		up = 60.0
	if t == "J" or t == "u":
		_draw_mach(cell, t, sec, body, veil)
		return
	_put_prop(cell, t, (0.75 if player.working() and cell == player.notch[0] else 0.35) if up > 0.0 and _covers(cell, up, body) else 1.0)
	if (t == "l" or t == "x") and not street_look(cell).is_empty() and (_see_all() or sight.cell_seen(cell)):
		Streets.live(self, cell, t, street_look(cell))


# ---------------------------------------------------------------- 사람들이 남긴 것 (traces.gd)

var _marks := {}                  # 대각선 → 벽에 붙은 것의 조각들 [앞 칸, 면, 그림, 왼쪽 끝에서의 거리, 바닥에서의 높이, 배율, 그림의 가로 일부, 색]
var _tops := {}                   # 옥상의 칸 → 거기 놓인 것. 크게 쓴 글씨는 걸친 칸마다 조각으로 나눠요
var _marks_rev := -1
var _parts := {}                  # 구역 → 거기서 모은 것 (_gather_part)
const SCENES := {"dead": true, "smear": true, "scorch": true, "glass": true, "steps": true, "oil": true, "skid": true, "crack": true, "crater": true, "fissure": true}
const SMALL := {"arrow": 0.62, "arrowback": 0.62, "cross": 0.72, "help": 0.95}


## 올라와 있는 구역들에서 벽과 옥상에 있는 것을 모아 둬요. 바뀐 구역만 다시 살펴봐요.
func _gather_marks() -> void:
	if _marks_rev == world.things_rev:
		return
	_marks_rev = world.things_rev
	_marks.clear()
	_tops.clear()
	if not Art.ready():
		_parts.clear()
		return
	for key: Vector2i in _parts.keys():
		if not world.is_loaded(key):
			_parts.erase(key)
	for key: Vector2i in world.loaded_keys():
		var rev: int = world.things_at.get(key, 0)
		if not _parts.has(key) or _parts[key]["rev"] != rev:
			_parts[key] = _gather_part(world._sector_at(key * 64), rev)
		var part: Dictionary = _parts[key]
		_tops.merge(part["tops"])
		for d: int in part["marks"]:
			if _marks.has(d):
				_marks[d].append_array(part["marks"][d])
			else:
				_marks[d] = part["marks"][d].duplicate()


## 구역 하나에 남은 것들. 글씨는 칸마다 잘라서, 그 앞에 선 사람이 바르게 가리게 해요.
## spots = 16×16칸 → {"flat", "dead"}: 밖에 있는 사고와 죽음의 자리, inside = 집 안에 있는 것 [칸, 자국인지 시신인지, 내용]
func _gather_part(s: Sector, rev: int) -> Dictionary:
	var marks := {}
	var tops := {}
	var spots := {}
	var inside := []
	for cell: Vector2i in s.tops:
		var t: Dictionary = s.tops[cell]
		if t["id"] != "paint":
			tops[cell] = t
			continue
		for y in int(t["h"]):
			for x in int(t["w"]):
				tops[cell + Vector2i(x, y)] = {"id": "paint", "word": t["word"], "x": x, "y": y, "w": t["w"], "h": t["h"]}
	for cell: Vector2i in s.things:
		var t: Dictionary = s.things[cell]
		var fallen := Aftermath.dead_in(t)
		if not fallen.is_empty() or SCENES.has(t["id"]):
			var one := [cell, not fallen.is_empty(), t if fallen.is_empty() else fallen]
			if s.roof_of(cell) > 0:
				inside.append(one)
			else:
				spots.get_or_add(Vector2i(cell.x >> 4, cell.y >> 4), []).append(one)
		if not Traces.THINGS[t["id"]].has("wall"):
			continue
		var name := "t_" + String(t["word"]) if t["id"] == "word" else (String(t["art"]) if t.has("art") else "%s%d" % [t["id"], int(t.get("n", 0))])
		var k: float = SMALL.get(t.get("word", ""), 1.0) * float(t.get("k", 1.0))
		var size: Vector2 = Art.at(name)[2] * k
		var wide := int(t["wide"])
		var side := int(t["side"])
		var start := (wide * 32.0 - size.x) * 0.5
		if k < 1.0 and t["id"] == "plate":
			start = 0.0 if String(t["art"]).begins_with("platesub") else wide * 32.0 - size.x      # 두 판이 맞닿게
		var col: Color = Color(Aftermath.BLOOD, 0.93) if Aftermath.GORE.has(t.get("word", "")) else Color(Traces.SPRAY[int(t["tint"])], 0.88) if t["id"] == "word" else Color(0.86, 0.85, 0.82)
		for i in wide:
			var lo := maxf(start, i * 32.0)
			var hi := minf(start + size.x, (i + 1) * 32.0)
			if hi - lo < 0.5:
				continue
			# 남쪽 벽은 x가 커지는 쪽이, 동쪽 벽은 y가 작아지는 쪽이 오른쪽이에요.
			var c := cell + (Vector2i(i - wide / 2, 0) if side == 0 else Vector2i(0, wide - 1 - i - wide / 2))
			marks.get_or_add(c.x + c.y, []).append([c, side, name, lo - i * 32.0, float(t.get("z", 32)) - size.y * 0.5, k, (lo - start) / size.x, (hi - start) / size.x, col])
	return {"rev": rev, "marks": marks, "tops": tops, "spots": spots, "inside": inside, "made": {}}


func _draw_marks(d: int) -> void:
	var xr := _x_range(d)
	for e: Array in _marks[d]:
		var c: Vector2i = e[0]
		if c.x < xr.x or c.x > xr.y:
			continue
		var id := world.building_at(c - (Vector2i(0, 1) if e[1] == 0 else Vector2i(1, 0)))
		if id >= 0 and (id == _open or _cut.has(id) and not _fade.has(id) or (world.floors.now > 0 and id == world.floors.bid)):
			continue
		var from := _m.cols.size()
		var art: Array = Art.at(e[2])
		var slope := 0.5 if e[1] == 0 else -0.5
		var a := (_iso_t(c.x, c.y) if e[1] == 0 else _iso_t(c.x, c.y + 1)) + Vector2(e[3], float(e[3]) * slope - float(e[4]))
		var wide: float = art[2].x * float(e[5]) * (float(e[7]) - float(e[6]))
		var up := Vector2(0, art[2].y * float(e[5]))
		var b := a + Vector2(wide, wide * slope)
		_m.quad(art, PackedVector2Array([a - up, b - up, b, a]), PackedVector2Array([Vector2(art[2].x * e[6], 0), Vector2(art[2].x * e[7], 0), Vector2(art[2].x * e[7], art[2].y), Vector2(art[2].x * e[6], art[2].y)]), e[8])
		if not _see_all() and not sight.cell_seen(c):
			_dim_from(from, 1.0 - 0.7 * _dusk())
		if _fade.has(id):
			_veil_from(from, id)


## 땅바닥에 붙은 것들: 탄피, 핏자국, 끌린 자국, 쪽지. 땅 덩어리를 만들 때 같이 그려 둬요.
func _draw_flat(key: Vector2i) -> void:
	var o := key * CHUNK
	var sec := world._sector_at(o)
	if sec == null or sec.things.is_empty() or not Art.ready():
		return
	for y in range(o.y, o.y + CHUNK):
		for x in range(o.x, o.x + CHUNK):
			var cell := Vector2i(x, y)
			var t: Dictionary = sec.things.get(cell, {})
			if t.is_empty() or not Traces.THINGS[t["id"]].has("flat"):
				continue
			if sec.roof_of(cell) > 0 and (_open < 0 or world.building_at(cell) != _open):
				continue
			var at := _iso_t(x + 0.5, y + 0.5).round()
			match String(t["id"]):
				"mstep": _metro_step(cell, int(t.get("rot", 0)) == 1)
				"manhole": Sewer.lid(self, cell)
				"labtrap": Lab.lid(self, cell)
				"note": _draw_note(cell, Vector2.ZERO, 1.0)
				"hopscotch": _draw_hopscotch(cell, int(t.get("rot", 0)) == 1)
				"dead", "smear", "scorch", "glass", "steps", "oil", "skid", "crack", "crater", "fissure", "blaze": pass      # _draw_aftermath
				"blood": _m.sprite(Art.at("blood%d" % (int(t.get("n", 0)) % 4)), at, Color(1, 1, 1, 0.8))
				_:
					var e := Art.at(t["id"])
					var a: Vector2 = at - e[3]
					var b: Vector2 = a + e[2]
					var flip := int(t.get("rot", 0)) == 1
					var l: float = e[2].x if flip else 0.0
					var r: float = 0.0 if flip else e[2].x
					_m.quad(e, PackedVector2Array([a, Vector2(b.x, a.y), b, Vector2(a.x, b.y)]), PackedVector2Array([Vector2(l, 0), Vector2(r, 0), Vector2(r, e[2].y), Vector2(l, e[2].y)]), Color(1, 1, 1, 0.92))


## 길바닥에 분필로 그린 사방치기. 네 칸 길이예요
func _draw_hopscotch(cell: Vector2i, west: bool) -> void:
	var col := Color(0.93, 0.9, 0.82, 0.62)
	var spot := func(u: float, v: float) -> Vector2: return _iso_t(cell.x + (u if west else v), cell.y + (v if west else u))
	for k in 7:
		var row: Array = [[0.25, 0.75], [0.0, 0.5], [0.5, 1.0]][[0, 1, 0, 1, 0, 1, 0][k]] as Array
		var pair := k % 2 == 1
		for side in 2 if pair else 1:
			var a := (row[0] as float) + 0.5 * side
			var b := (row[1] as float) + 0.5 * side
			var u := k * 0.52
			var tone: Color = [Color("e8a0a0"), Color("a8c8e0"), Color("e8d890")][k % 3]
			var box := [spot.call(u, a), spot.call(u, b), spot.call(u + 0.52, b), spot.call(u + 0.52, a)]
			for i in 4:
				_m.line(box[i], box[(i + 1) % 4], Color(col, col.a * (0.7 + 0.3 * float((i + k) % 2))).lerp(tone, 0.35), 1.6)


## 사고와 죽음의 자리: 그을음, 유리 조각, 핏자국, 시신. 커서 땅 덩어리 사이에 걸치니까 땅 위에 따로 그려요.
## 움직이지 않는 것들이라 16×16칸씩 모양을 만들어 두고 옮겨 붙이기만 해요
func _draw_aftermath() -> void:
	_gather_marks()
	_m = _batch
	var o := Vector2(_ox, _oy)
	var around := _view.grow(90.0)
	var bodies: Array[Mesh2] = []
	for key: Vector2i in _parts:
		var part: Dictionary = _parts[key]
		for spot: Vector2i in part["spots"]:
			var mid := _iso_t(spot.x * 16 + 8, spot.y * 16 + 8)
			if not around.intersects(Rect2(mid - Vector2(512, 256), Vector2(1024, 512))):
				continue
			if not part["made"].has(spot):
				part["made"][spot] = _make_spot(part["spots"][spot], o)
			for i in 2:
				var made: Mesh2 = part["made"][spot][i]
				if made.pts.is_empty():
					continue
				made.rebase(o)
				if i == 1:
					bodies.append(made)
				else:
					_join(made)
					_batch.cols.append_array(made.cols)
	for made in bodies:
		_join(made)
		_batch.cols.append_array(made.cols)
	if _open >= 0:
		for dead: bool in [false, true]:
			for key: Vector2i in _parts:
				for one: Array in _parts[key]["inside"]:
					if one[1] == dead and world.building_at(one[0]) == _open:
						_draw_scene(one)
	_flush()


func _make_spot(all: Array, o: Vector2) -> Array:
	var out := [Mesh2.new(), Mesh2.new()]
	for one: Array in all:
		_m = out[int(one[1])]
		_draw_scene(one)
	for made: Mesh2 in out:
		made.pad()
		made.base = o
	_m = _batch
	return out


## 자국이나 시신 하나. one = [칸, 시신인지, 내용]
func _draw_scene(one: Array) -> void:
	var at := _iso(world.center_of(one[0]))
	var t: Dictionary = one[2]
	if one[1]:
		_draw_fallen(t, at, 1.0, 0.25)
		return
	var kinds: int = Traces.THINGS[t["id"]].get("of", 0)
	var art := Art.at(t["id"] if kinds == 0 else "%s%d" % [t["id"], int(t.get("n", 0)) % kinds])
	var a: Vector2 = at - art[3]
	var b: Vector2 = a + art[2]
	var flip := int(t.get("rot", 0)) == 1
	var l: float = art[2].x if flip else 0.0
	var r: float = 0.0 if flip else art[2].x
	_m.quad(art, PackedVector2Array([a, Vector2(b.x, a.y), b, Vector2(a.x, b.y)]), PackedVector2Array([Vector2(l, 0), Vector2(r, 0), Vector2(r, art[2].y), Vector2(l, art[2].y)]), Color(1, 1, 1, 0.92))


## 시신 하나. rot = 흙빛으로 변한 정도
func _draw_fallen(d: Dictionary, at: Vector2, alpha: float, rot: float) -> void:
	if int(d.get("n", -1)) >= 0 and world.depth_at(world.from_iso(at + Vector2(_ox, _oy))) < 0.12:
		_m.sprite(Art.at("pool%d" % (int(d["n"]) % 4)), at, Color(1, 1, 1, 0.9 * alpha))
	var own: Array = Aftermath.look_of(d["who"], int(d["salt"]), HAIR) if Aftermath.PEOPLE.has(d["who"]) else _zombie_tint(d["who"], int(d["salt"]))
	for lay: Array in Art.layers(own[0], d["pose"], Art.turned(own[0], d["pose"], Vector2.from_angle(float(d["look"])))):
		var c: Color = own[1][lay[0]].lerp(Color("3d3a2c"), rot)
		c.a = alpha
		_m.sprite(lay[1], at, c)


func _draw_note(cell: Vector2i, up: Vector2, alpha: float) -> void:
	var e := Art.at("paper3")
	_m.quad(e, PackedVector2Array([_iso_t(cell.x + 0.36, cell.y + 0.28) + up, _iso_t(cell.x + 0.64, cell.y + 0.34) + up, _iso_t(cell.x + 0.58, cell.y + 0.72) + up, _iso_t(cell.x + 0.3, cell.y + 0.66) + up]),
		PackedVector2Array([Vector2.ZERO, Vector2(e[2].x, 0), e[2], Vector2(0, e[2].y)]), Color(0.95, 0.94, 0.9, alpha))


## 옥상에 놓인 것
func _draw_top(cell: Vector2i, roof: int, alpha: float) -> void:
	var t: Dictionary = _tops[cell]
	var h := WorldMap.height_of(roof)
	var main := Vector2i(int(t["of"][0]), int(t["of"][1])) if t.has("of") else cell
	var whole: Dictionary = _tops.get(main, {})
	if whole.has("m"):
		# 옥상에 얹은 첨탑과 큰 지붕: 내가 그 뒤에 있으면 비쳐 보여요
		var here := world.cell_of(player.position)
		if here.x <= main.x and here.y <= main.y and Plants.hides(self, main, whole["m"], 0, _iso(player.position) - Vector2(0, 22 + player.lift), h):
			alpha *= 0.35
		Plants.draw(self, cell, main, whole["m"], 0, Color(1, 1, 1, alpha) * (midway.flood(cell) if midway != null else Color.WHITE), {}, h)
	elif t["id"] == "note":
		_draw_note(cell, Vector2(0, -h), alpha)
	elif t["id"] == "paint":
		var e := Art.at("t_" + String(t["word"]))
		var step := Vector2(e[2].x / float(t["w"]), e[2].y / float(t["h"]))
		var from := Vector2(step.x * int(t["x"]), step.y * int(t["y"]))
		var up := Vector2(0, -h)
		_m.quad(e, PackedVector2Array([_iso_t(cell.x, cell.y) + up, _iso_t(cell.x + 1, cell.y) + up, _iso_t(cell.x + 1, cell.y + 1) + up, _iso_t(cell.x, cell.y + 1) + up]),
			PackedVector2Array([from, from + Vector2(step.x, 0), from + step, from + Vector2(0, step.y)]), Color(0.93, 0.92, 0.88, alpha))
	else:
		_draw_thing(cell, t, h, alpha)


## 서 있는 것 하나. h = 놓인 바닥의 높이 (픽셀)
func _draw_thing(cell: Vector2i, t: Dictionary, h: float, alpha: float) -> void:
	if t.is_empty():
		return
	if t["id"] == "part" or t.has("m") or t["id"] == "machover":
		var r := world.thing_root(cell)
		var main := world.thing_at(r)
		if main.has("m"):
			Plants.draw(self, cell, r, main["m"], int(main["rot"]), Color(1, 1, 1, alpha), main)
		return
	var info: Dictionary = Traces.THINGS[t["id"]]
	if info.has("flat") or info.has("wall"):
		return
	if t["id"] == "stand":
		Stadium.draw_stand(self, cell, t, alpha)
		return
	if t["id"] == "swall":
		Stadium.draw_wall(self, cell, t, alpha)
		return
	match t["id"]:
		"zbar": Zoo.draw_bar(self, cell, t, alpha); return
		"labgate", "labgateopen": Lab.draw_gate(self, cell, t, alpha); return
		"spangate", "spangateopen": Lab.draw_gate(self, cell, t, alpha); return
		"spanrail": Crossing.draw_rail(self, cell, t, alpha); return
		"spanphone": Crossing.draw_phone(self, cell, alpha); return
		"dawncase": Crossing.draw_case(self, cell, alpha); return
		"hive": Refuge.draw_hive(self, cell, t, alpha); return
		"labrail": LabRelief.draw_rail(self, cell, alpha); return
		"bowl", "cliff", "airwall", "airjet", "gatepost", "hull": return                  # 관중석은 여덟 칸씩 묶어서 그려요 (venue.gd)
		"zgate": Zoo.draw_leaf(self, cell, t, alpha); return
		"ride": return                  # 놀이기구는 통째로 줄 세워서 그려요 (funfair.gd의 line_up)
		"fairbox": Funfair.draw_panel(self, cell, alpha); return
		"parkbox": Midway.draw_panel(self, cell, alpha); return
		"fairlamp": Funfair.draw_lamp(self, cell, alpha); return
		"stall": Funfair.draw_stall(self, cell, alpha); return
	var at := _iso_t(cell.x + 0.5, cell.y + 0.5) - Vector2(0, h)
	if not Art.ready():
		if info.get("solid", false):
			_draw_box(cell.x + 0.5, cell.y + 0.5, 0.42, 24.0, Color("7a6448"))
		return
	var rot := int(t.get("rot", 0))
	if t["id"] == "wire":
		_draw_wire(cell, rot, false)
	_prop_art(Traces.art_of(t), at, Color(1, 1, 1, alpha))
	if t["id"] == "patch":
		for i in 4:
			_m.sprite(Art.at("weed%d" % ((i + cell.x) % 3)), (_iso_t(cell.x + 0.3 + 0.4 * (i % 2), cell.y + 0.3 + 0.4 * (i / 2)) - Vector2(0, h + 5)).round(), Color(0.85, 1.0, 0.7, alpha), 0.9)
	if t["id"] == "msign":
		_metro_sign(cell, h, alpha)
	if t["id"] == "wire":
		_draw_wire(cell, rot, true)
	elif t["id"] == "board" and t.has("word"):
		var e := Art.at("t_" + String(t["word"]))
		var a := _iso_t(cell.x + 0.1, cell.y + 0.55) if rot == 0 else _iso_t(cell.x + 0.55, cell.y + 0.9)
		var b := _iso_t(cell.x + 0.9, cell.y + 0.55) if rot == 0 else _iso_t(cell.x + 0.55, cell.y + 0.1)
		var tall := minf(24.0, e[2].y * (b.x - a.x) / e[2].x)
		var mid := Vector2(0, -h - 31.0)
		var half := Vector2(0, tall * 0.5)
		_m.quad(e, PackedVector2Array([a + mid - half, b + mid - half, b + mid + half, a + mid + half]), PackedVector2Array([Vector2.ZERO, Vector2(e[2].x, 0), e[2], Vector2(0, e[2].y)]), Color(0.94, 0.9, 0.82, 0.92))


## 두 기둥 사이에 감긴 철조망. front = 앞쪽 절반
func _draw_wire(cell: Vector2i, rot: int, front: bool) -> void:
	var a := _iso_t(cell.x, cell.y + 0.5) if rot == 0 else _iso_t(cell.x + 0.5, cell.y)
	var b := _iso_t(cell.x + 1, cell.y + 0.5) if rot == 0 else _iso_t(cell.x + 0.5, cell.y + 1)
	var side := Vector2(-8, 4) if rot == 0 else Vector2(8, 4)       # 감긴 고리가 벌어지는 쪽
	var col := Color("7e858a") if front else Color("565c61")
	for i in 5:
		var c := a.lerp(b, (i + 0.5) / 5.0) - Vector2(0, 12)
		var was := Vector2.INF
		for k in 8:
			var ang := (PI * k / 7.0 - PI * 0.5) + (0.0 if front else PI)
			var p := c + side * cos(ang) + Vector2((b.x - a.x) * 0.1 * sin(ang), 11.0 * sin(ang))
			if was.is_finite():
				_m.line(was, p, col, 1.1)
			if k % 3 == 1:
				_m.line(p - Vector2(1.6, 1.2), p + Vector2(1.6, 1.2), col.lightened(0.25), 1.0)
			was = p


## 비스듬히 뻗은 벽은 시선이 듬성듬성 닿아서, 바로 앞의 바닥이 보이면 벽도 보이는 거예요.
func _wall_seen(cell: Vector2i) -> bool:
	for dir: Vector2i in [Vector2i.DOWN, Vector2i.RIGHT, Vector2i.UP, Vector2i.LEFT, Vector2i(1, 1), Vector2i(-1, -1), Vector2i(1, -1), Vector2i(-1, 1)]:
		if sight.cell_seen(cell + dir) and not (Sight.WALLS + "J").contains(world.tile_at(cell + dir)):
			return true
	return false


## 높은 곳에서 내려다보는 중이라 시야에 가려지는 것이 없는지
func _see_all() -> bool:
	return player.level > 0 or player.flying or (world.floors.now > 0 and not _within) or _murk <= 0.0 and _alp is LabRelief


## 나를 가리는 높은 건물은 아래층만 낮게, 비쳐 보이게 남겨요.
func _put_ghost(id: int) -> void:
	var made: Mesh2 = _ghosts.get(id)
	if made == null or made.rev != world.season:
		made = Mesh2.new()
		made.rev = world.season
		made.base = Vector2(_ox, _oy)
		_m = made
		if Art.ready():
			_draw_stump(world.buildings[id])
		else:
			_draw_plinth(Buildings.rect_of(world.buildings[id]))
		_m = _batch
		_ghosts[id] = made
	else:
		made.rebase(Vector2(_ox, _oy))
	_join(made)
	_batch.cols.append_array(made.cols)


## 나를 가려서 무릎 높이로 잘라 그린 건물: 바깥벽 밑동과 어둑한 바닥이 보여요. 문 자리는 문턱이 밝아요.
func _draw_stump(b: Dictionary) -> void:
	const TALL := 20.0
	var r := Buildings.rect_of(b)
	var mat: String = b.get("face", Art.facade(b["type"], Region._hash(r.position.x, r.position.y)))
	var look: Dictionary = Buildings.TYPES[b["type"]]
	var paint := _faded(look["wall"], 0.1, 1.08) if mat == "siding" else (Color(b["paint"]) if b.has("paint") else _tint_of(mat, Region._hash(r.position.x, r.position.y)) if Themes.TINTS.has(mat) else Color.WHITE)
	var ground := Color(look["floor"]).lerp(Color("d8d4cc"), 0.45).darkened(0.52)
	var tex := Art.at(Art.FLOORS.get(b["type"], "floor_tile"))
	var up := Vector2(0, -TALL)
	for y in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			_m.tiled(tex, PackedVector2Array([_iso_t(x, y), _iso_t(x + 1, y), _iso_t(x + 1, y + 1), _iso_t(x, y + 1)]), Vector2(128 + ((x & 3) - (y & 3)) * 32, ((x & 3) + (y & 3)) * 16), ground)
	# 안에서 보이는 뒤쪽 벽
	var a := Rect2(r).grow(-0.22)
	var out: Array[Vector2] = [_iso_t(r.position.x, r.position.y), _iso_t(r.end.x, r.position.y), _iso_t(r.end.x, r.end.y), _iso_t(r.position.x, r.end.y)]
	var inn: Array[Vector2] = [_iso_t(a.position.x, a.position.y), _iso_t(a.end.x, a.position.y), _iso_t(a.end.x, a.end.y), _iso_t(a.position.x, a.end.y)]
	var side := Color(look["wall"]).lerp(Color("b8b4aa"), 0.5).darkened(0.35)
	_m.poly(PackedVector2Array([inn[0] + up, inn[1] + up, inn[1], inn[0]]), side)
	_m.poly(PackedVector2Array([inn[3] + up, inn[0] + up, inn[0], inn[3]]), side.darkened(0.2))
	# 바깥벽 밑동
	for x in range(r.position.x, r.end.x):
		_m.face(Art.at("fac_%s_g_0_%d" % [mat, x & 1]), _iso_t(x, r.end.y), 0.5, 0.0, 0.0, paint.darkened(0.12), 0.0, 1.0, TALL)
	for y in range(r.position.y, r.end.y):
		_m.face(Art.at("fac_%s_g_0_%d" % [mat, y & 1]), _iso_t(r.end.x, y + 1), -0.5, 0.0, 0.0, paint.darkened(0.38), 0.0, 1.0, TALL)
	# 잘린 벽의 윗면
	var rim := Color(look["wall"]).lerp(Color("b8b4aa"), 0.6).darkened(0.12)
	for i in 4:
		var j := (i + 1) % 4
		_m.poly(PackedVector2Array([out[i] + up, out[j] + up, inn[j] + up, inn[i] + up]), rim)
	for y in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			if not world.tile_at(Vector2i(x, y)) in ["d", "o"]:
				continue
			var gap := Rect2(x + 0.1, y, 0.8, 0.22)
			if y == r.end.y - 1:
				gap.position.y = y + 0.78
			elif x == r.position.x or x == r.end.x - 1:
				gap = Rect2(x if x == r.position.x else x + 0.78, y + 0.1, 0.22, 0.8)
			elif y != r.position.y:
				continue        # 안쪽 문은 보이지 않아요
			_m.poly(PackedVector2Array([_iso_t(gap.position.x, gap.position.y) + up, _iso_t(gap.end.x, gap.position.y) + up, _iso_t(gap.end.x, gap.end.y) + up, _iso_t(gap.position.x, gap.end.y) + up]), Color("c9a052"))


## 잘라 낸 건물의 단면: 낮은 덩어리에 밝은 테두리를 두르고, 문 자리는 노랗게 알려 줘요.
func _draw_plinth(r: Rect2i) -> void:
	var up := Vector2(0, -10.0)
	var n := _iso_t(r.position.x, r.position.y)
	var e := _iso_t(r.end.x, r.position.y)
	var s := _iso_t(r.end.x, r.end.y)
	var w := _iso_t(r.position.x, r.end.y)
	_m.poly(PackedVector2Array([w + up, s + up, s, w]), Color("7d8388"))
	_m.poly(PackedVector2Array([s + up, e + up, e, s]), Color("5b6167"))
	_m.poly(PackedVector2Array([n + up, e + up, s + up, w + up]), Color("c3c7c9"))
	var a := Rect2(r).grow(-0.22)
	_m.poly(PackedVector2Array([_iso_t(a.position.x, a.position.y) + up, _iso_t(a.end.x, a.position.y) + up, _iso_t(a.end.x, a.end.y) + up, _iso_t(a.position.x, a.end.y) + up]), Color("3a3f45"))
	for y in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			if world.tile_at(Vector2i(x, y)) in ["d", "o"]:
				_m.poly(PackedVector2Array([_iso_t(x + 0.1, y + 0.1) + up, _iso_t(x + 0.9, y + 0.1) + up, _iso_t(x + 0.9, y + 0.9) + up, _iso_t(x + 0.1, y + 0.9) + up]), Color("d9a441"))


## 옥상 사이에 걸친 널빤지
func _draw_bridge(cell: Vector2i) -> void:
	var floors_up := 0
	for n in range(1, 16):
		if world.bridges.has(Vector3i(cell.x, cell.y, n)):
			floors_up = n
			break
	if floors_up == 0:
		return
	var way: Vector2i = world.bridges[Vector3i(cell.x, cell.y, floors_up)]
	var h := WorldMap.height_of(floors_up)
	var x := float(cell.x)
	var y := float(cell.y)
	for i in 3:
		var a := 0.12 + i * 0.27
		var col := Color("a07a4a").darkened(0.08 * ((i + cell.x + cell.y) % 3))
		if way.x != 0:
			_slab(x - 0.12, y + a, x + 1.12, y + a + 0.23, h - 4.0, h, col)
		else:
			_slab(x + a, y - 0.12, x + a + 0.23, y + 1.12, h - 4.0, h, col)


## 약탈자 야영지: 모닥불과 둘레의 침낭
func _draw_camp() -> void:
	if not fire_at.is_finite() or not _view.has_point(_iso(fire_at)):
		return
	var c := _iso(fire_at)
	if Art.ready():
		_m = _batch
		for i in 3:
			_prop_art("s_bag%d/0" % (i & 1), c + [Vector2(-66, 2), Vector2(58, 14), Vector2(6, -46)][i], Color.WHITE, [Color("6b5a44"), Color("4f5c48"), Color("66484a")][i])
		_prop_art("s_fire/0", c)
		_flush()
	for i in 3 if not Art.ready() else 0:
		# 침낭
		var way := Vector2.from_angle(i * 2.1 + 0.6)
		var at := c + Vector2(way.x * 62.0, way.y * 31.0)
		draw_line(at, at + Vector2(way.x * 24.0, way.y * 12.0), Color([Color("5a4a34"), Color("3f4d3a"), Color("55383a")][i]), 11.0)
		draw_circle(at + Vector2(way.x * 28.0, way.y * 14.0), 5.0, Color("8a8676"))
	draw_colored_polygon(_ellipse(c, 60.0, 30.0), Color(1.0, 0.55, 0.2, 0.10 + 0.02 * sin(_time * 9.0)))
	if not Art.ready():
		draw_colored_polygon(_ellipse(c, 15.0, 7.5), Color("1c1a18"))
		draw_line(c + Vector2(-10, 3), c + Vector2(9, -4), Color("4a3724"), 5.0)
		draw_line(c + Vector2(-9, -4), c + Vector2(10, 3), Color("5a4630"), 5.0)
	for i in 3:
		var tall := (20.0 - i * 5.0) * (0.85 + 0.15 * sin(_time * (11.0 + i * 3.0) + i))
		var wide := 8.0 - i * 2.2
		var lean := sin(_time * 7.0 + i) * 2.0
		draw_colored_polygon(PackedVector2Array([c + Vector2(-wide, 0), c + Vector2(lean, -tall), c + Vector2(wide, 0), c + Vector2(0, 4)]), [Color("e0642a"), Color("f2a03c"), Color("ffe08a")][i])


var _roof_marks: Array[PackedVector2Array] = []   # 널빤지를 놓을 자리 표시 (건물보다 나중에 그려요)


## 지붕 사이에 걸린 짚라인. 양 끝의 기둥과 살짝 처진 줄
func _draw_ziplines() -> void:
	for pts in _roof_marks:
		draw_polyline(pts, Color(1, 1, 1, 0.4), 2.0)
	_roof_marks.clear()
	for z in world.ziplines:
		var a := _iso(world.center_of(z["a"])) - Vector2(0, world.lift_of(z["la"]) * WorldMap.LOW_H)
		var b := _iso(world.center_of(z["b"])) - Vector2(0, world.lift_of(z["lb"]) * WorldMap.LOW_H)
		if not _view.grow(80.0).intersects(Rect2(a, Vector2.ZERO).expand(b)):
			continue
		var top := Vector2(0, -52)
		for foot: Vector2 in [a, b]:
			draw_line(foot, foot + top, Color("4a4038"), 4.0)
			draw_circle(foot + top, 3.0, Color("9aa0a6"))
		var pts := PackedVector2Array()
		for i in 13:
			var k := i / 12.0
			pts.append((a + top).lerp(b + top, k) + Vector2(0, 7.0 * sin(PI * k)))
		draw_polyline(pts, Color(0, 0, 0, 0.35), 3.5)
		draw_polyline(pts, Color("b9b4a6"), 1.6)


## 경찰서, 노래방 같은 건물의 간판. 건물 앞쪽 모서리 지붕에 걸려 있어요.
func _draw_signs() -> void:
	var font := ThemeDB.fallback_font
	for id: int in world.buildings:
		var b: Dictionary = world.buildings[id]
		var look: Dictionary = Buildings.TYPES[b["type"]]
		if (b["type"] != "apt_korea" if Art.ready() else not look.has("sign")) or id == _open or _cut.has(id) and not _fade.has(id) or id == world.floors.bid:
			continue
		var h := WorldMap.height_of(b["roof"])
		var at := _iso_t(b["x"] + b["w"], b["y"] + b["h"]) - Vector2(0, h + 6.0)
		if not _view.has_point(at) or _fade.has(id) and at.distance_to(_iso(player.position)) < 240.0:
			continue
		var text: String = look["name"]
		if b["type"] == "apt_korea":
			text = "%d동" % (101 + (int(b["y"]) & 63) / 18)
		text = Lang.t(text)
		var size := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 13)
		draw_rect(Rect2(at - Vector2(size.x * 0.5 + 6.0, 17.0), Vector2(size.x + 12.0, 20.0)), Color(0.07, 0.08, 0.1, 0.85))
		draw_rect(Rect2(at - Vector2(size.x * 0.5 + 6.0, 17.0), Vector2(size.x + 12.0, 20.0)), Color(look["wall"], 0.9), false, 1.5)
		draw_string(font, at - Vector2(size.x * 0.5, 2.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("f0e6d0"))


const BOOM_TIME := 1.7

func _draw_booms() -> void:
	for b in _booms:
		var at := _iso(b["pos"]) - Vector2(0, b["high"])
		var r: float = b["r"]
		var k: float = b["age"] / BOOM_TIME
		if k < 0.12:
			# 번쩍임: 가장자리로 갈수록 옅어져요
			_puff(at, r * 2.4 * (1.0 - k * 3.0), Color(1.0, 0.93, 0.72, 0.9))
		# 저마다 다른 쪽으로 부푸는 덩어리들: 불에서 연기로 식어요
		for i in 14:
			var h := Region._hash(i * 7 + int(b["pos"].x), i * 13) % 1000 / 1000.0
			var way := Vector2.from_angle(i * 2.4 + h) * r * (0.25 + 0.6 * h) * (0.35 + 0.65 * sqrt(minf(1.0, k * 2.5)))
			var puff := at + Vector2(way.x, way.y * 0.55 - r * (0.15 + h * 0.5) * k * 2.2)
			var size := r * (0.2 + 0.2 * h) * (0.6 + k)
			var hot := clampf(1.0 - k * (2.4 + h), 0.0, 1.0)
			var col := Color(0.2, 0.19, 0.18).lerp(Color(1.0, 0.55 + 0.3 * hot, 0.15), hot)
			col.a = clampf(1.0 - k, 0.0, 1.0) * (0.55 + 0.35 * hot)
			_puff(puff, size * 1.5, col)


## 가장자리가 부드럽게 사라지는 둥근 덩어리 (불, 연기, 번쩍임)
func _puff(at: Vector2, r: float, col: Color) -> void:
	if _soft == null:
		var fade := Gradient.new()
		fade.offsets = PackedFloat32Array([0.0, 0.45, 0.75, 1.0])
		fade.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.8), Color(1, 1, 1, 0.3), Color(1, 1, 1, 0)])
		_soft = GradientTexture2D.new()
		_soft.gradient = fade
		_soft.fill = GradientTexture2D.FILL_RADIAL
		_soft.fill_from = Vector2(0.5, 0.5)
		_soft.fill_to = Vector2(1.0, 0.5)
		_soft.width = 128
		_soft.height = 128
	draw_texture_rect(_soft, Rect2(at - Vector2(r, r), Vector2(r, r) * 2.0), false, col)


func _draw_scorch() -> void:
	for s in _scorch:
		if _view.grow(200.0).has_point(_iso(s[0])):
			for i in 4:
				_m.poly(_ellipse(_iso(s[0]), s[1] * (1.0 - i * 0.2), s[1] * (0.5 - i * 0.1)), Color(0.05, 0.045, 0.04, 0.2))


## 지붕 기관총을 잡고 있을 때: 총구가 향한 줄
func _draw_sweep(car: Vehicle) -> void:
	var up := Vector2(0, car.height() * WorldMap.LOW_H + Roofgun.MOUNT[car.kind][1] + 12.0)
	var from := Roofgun.spot(car)
	var busy := car.mg_load > 0.0
	for side: float in [-0.035, 0.035]:
		var d := Vector2.from_angle(car.aim + side)
		draw_line(_iso(from + d * 90.0) - up, _iso(from + d * 520.0) - Vector2(0, 26.0), Color(1, 1, 1, 0.07 if busy else 0.18), 1.6, true)


## 포가 달린 차를 몰 때: 포탄이 떨어질 자리
func _draw_reticle() -> void:
	var car := player.vehicle
	if car != null and player.manning and not player.dead:
		_draw_sweep(car)
	if car == null or not car.stats().has("gun") or player.dead:
		return
	var gun: Dictionary = Vehicle.GUNS[car.stats()["gun"]]
	var to := world.from_iso(get_global_mouse_position())
	var far := to.distance_to(car.position)
	var at := _iso(car.position + (to - car.position).limit_length(gun["reach"]))
	var ok: bool = car.reload <= 0.0 and car.shells > 0 and far >= gun["near"] and absf(angle_difference(car.aim, (to - car.position).angle())) < 0.12
	var col := Color(0.95, 0.95, 0.9, 0.75) if ok else Color(0.9, 0.45, 0.35, 0.6)
	var r: float = maxf(18.0, gun["blast"] * 0.9)
	var ring := _ellipse(at, r, r * 0.5)
	ring.append(ring[0])
	draw_polyline(ring, col, 1.6, true)
	draw_circle(at, 2.5, col)


## 로켓의 머리와 뒤로 남는 연기
func _draw_rockets() -> void:
	for r in _rockets:
		var flown: float = r["secs"]
		var spot := func(age: float) -> Vector2:
			var k := clampf(age / flown, 0.0, 1.0)
			var hop: float = sin(k * PI) * 60.0 if r["arc"] else 0.0
			return _iso((r["a"] as Vector2).lerp(r["b"], k)) - Vector2(0, lerpf(r["up"], 14.0, k) + hop)
		for i in 14:
			var ago := i * 0.04
			var at: float = r["age"] - ago
			if at < 0.0 or at > flown or (r["arc"] and i % 2 == 1):
				continue
			draw_circle(spot.call(at), 3.0 + ago * 16.0, Color(0.8, 0.79, 0.76, 0.42 * (1.0 - ago / 0.56)))
		if r["age"] < flown:
			var head: Vector2 = spot.call(r["age"])
			var tail: Vector2 = spot.call(maxf(0.0, r["age"] - 0.02))
			draw_line(tail, head, Color("2f3326"), 5.0)
			if not r["arc"]:
				draw_circle(tail, 5.0, Color(1.0, 0.75, 0.3, 0.9))


func _draw_bits() -> void:
	_draw_booms()
	_draw_reticle()
	_draw_rockets()
	_draw_timbers()
	for s in _shafts:
		var way: Vector2 = (s["b"] - s["a"]).normalized()
		var at: Vector2 = s["a"].lerp(s["b"], s["age"] / s["secs"])
		var tail: Vector2 = at - way * QUILL[int(s["kind"].begins_with("bolt"))]
		draw_line(tail, tail - way * 16.0, Color(1, 1, 1, 0.16), 1.4)
		for p: Array in quill(at, way, s["kind"]):
			draw_colored_polygon(p[0], p[1])
	for t in _tracers:
		var k: float = 1.0 - t["age"] / 0.09
		draw_line(t["a"], t["b"], Color(1.0, 0.92, 0.6, 0.8 * k), 2.0)
		draw_circle(t["a"], 7.0 * k, Color(1.0, 0.85, 0.4, 0.9 * k))
	for b in _bits:
		var c: Color = b["color"]
		c.a = clampf(1.0 - b["age"] / 1.2, 0.0, 1.0)
		draw_circle(b["pos"], b.get("r", 2.2), c)


func _draw_corpses() -> void:
	if bodies == null:
		return
	for c: Dictionary in bodies.list:
		if not _view.has_point(_iso(c["pos"])) or c["floor"] != _floor_of(c["pos"]) or (c["floor"] > 0) != _within:
			continue
		var pal: Dictionary = ZOMBIE_LOOK
		if c["kind"] == "person":
			pal = TRADER_LOOK
		elif c["kind"] == "raider":
			pal = RAIDER_DOWN
		elif c["kind"] == "climber":
			pal = CLIMBER_LOOK
		elif c["kind"] == "brute":
			pal = BRUTE_LOOK
		# 오래되면 흙빛이 되고, 마지막에는 서서히 사라져요.
		var old: float = world.now - c["at"]
		var fade := clampf((Corpses.GONE - old) / 6000.0, 0.0, 1.0)
		var rot := clampf((old - 3000.0) / 26000.0, 0.0, 0.62)
		modulate_corpse = fade
		if Art.ready():
			if c.has("pose"):
				_draw_fallen({"who": c["kind"], "salt": c["salt"], "pose": c["pose"], "look": c["look"].angle(), "n": c.get("n", -1)}, _iso(c["pos"]), fade, maxf(0.25, rot))
				continue
			var salt: int = c["salt"]
			var own := _zombie_tint(c["kind"], salt)
			if c["kind"] == "person":
				own = ["", Art.tints(Color("5f7f9f"), Folk.skin(salt), Color("5a5248"), Color("2b2a2a"), Folk.hair(salt))]
			elif c["kind"] == "raider":
				own = ["", _raider_tint(salt)]
			var skin: PackedColorArray = own[1].duplicate()
			for i in skin.size() if rot > 0.0 else 0:
				skin[i] = skin[i].lerp(Color("3d3a2c"), rot)
			_person_art([own[0]] if own[0] != "" else Folk.who(salt), skin, c["pos"], 0.0, c["look"], 0.0, false, false, "knock" if c.get("flat", false) and Art.can(own[0], "knock") else "down", 0.99, 0.0, fade)
			modulate_corpse = 1.0
			continue
		_m.poly(_ellipse(_iso(c["pos"]), 17.0, 8.0), Color(0.35, 0.05, 0.05, 0.45 * fade))
		_draw_person(c["pos"], 0.0, c["look"], 0.0, false, false, "down", pal, 0.0, 1.35 if c["kind"] == "brute" else 1.0)
		modulate_corpse = 1.0


var modulate_corpse := 1.0


func _depth(pos: Vector2, lift: float) -> float:
	var u := pos / WorldMap.TILE
	# 지붕 위에 있을 때는 밟고 있는 건물보다 나중에 그려야 해요.
	return u.x + u.y + (1.5 if lift > 0.3 else 0.0)


# ---------------------------------------------------------------- 모아 그리기
# 도형을 하나씩 그리면 아주 느려요 (한 화면에 3천 개쯤). 그래서 땅은 16×16칸 덩어리로 한 번만 만들어 두고,
# 건물은 칸마다 만든 모양을 기억해 뒀다가 이어 붙여서 한꺼번에 그려요.
# 땅이나 건물의 모습이 바뀌면 world.changed를 알려야 화면에 나타나요.

## 세모를 모으는 곳
class Mesh2:
	var pts := PackedVector2Array()
	var cols := PackedColorArray()
	var uvs := PackedVector2Array()   # 무늬 자리. 짧으면 나머지는 (0, 0) = 무늬 없는 흰 점
	var marks: Array[Vector3i] = []   # 땅을 다 깐 다음에 때를 얹을 길 칸 (Grime.spread)
	var right_from := 0          # 여기부터는 오른쪽 벽면, roof_from부터는 지붕 (건물 칸에서만 써요)
	var roof_from := 0
	var dim_k := -1.0            # dim을 만든 밝기
	var dim := PackedColorArray() # 안 보일 때 쓰는 어두운 색 (건물과 물건 칸에서만 써요)
	var rev := 0                  # 어느 때의 모습인지 (건물과 물건 칸에서만 써요)
	var base := Vector2.ZERO      # 만들 때의 기준점 (건물과 물건 칸에서만 써요)
	var crates: Array[Vector2i] = [] # 옥상 상자가 있는 칸들 (건물 줄에서만 써요)
	var crates_of := -1
	var crates_rev := -1
	var tops: Array[Vector2i] = []    # 옥상에 남긴 것이 있는 칸들
	var tops_rev := -1

	## 다른 모양의 일부를 뒤에 붙여요.
	func take(m: Mesh2, from: int, to: int) -> void:
		if to > from:
			pts.append_array(m.pts.slice(from, to))
			cols.append_array(m.cols.slice(from, to))
			uvs.append_array(m.uvs.slice(from, to))

	func poly(p: PackedVector2Array, col: Color) -> void:
		if p.size() == 4:
			pts.append_array([p[0], p[1], p[2], p[0], p[2], p[3]])
			cols.append_array([col, col, col, col, col, col])
			return
		for i in range(2, p.size()):
			pts.append(p[0])
			pts.append(p[i - 1])
			pts.append(p[i])
			cols.append(col)
			cols.append(col)
			cols.append(col)

	func poly_c(p: PackedVector2Array, c: PackedColorArray) -> void:
		for i in range(2, p.size()):
			pts.append_array([p[0], p[i - 1], p[i]])
			cols.append_array([c[0], c[i - 1], c[i]])

	func line(a: Vector2, b: Vector2, col: Color, width: float) -> void:
		var side := (b - a).orthogonal().normalized() * width * 0.5
		var c := b - side
		pts.append_array([a + side, b + side, c, a + side, c, a - side])
		cols.append_array([col, col, col, col, col, col])

	## 동그라미. 미리 만들어 둔 모양을 옮기고 늘이기만 해서 빨라요.
	func circle(at: Vector2, r: float, col: Color) -> void:
		if _round.is_empty():
			for i in range(2, 14):
				_round.append_array([Vector2.RIGHT, Vector2.from_angle(TAU * (i - 1) / 14.0), Vector2.from_angle(TAU * i / 14.0)])
		pts.append_array(Transform2D(Vector2(r, 0), Vector2(0, r), at) * _round)
		var c := PackedColorArray()
		c.resize(_round.size())
		c.fill(col)
		cols.append_array(c)

	## from부터 그린 것을 옮겨요
	func shift(from: int, by: Vector2) -> void:
		for i in range(from, pts.size()):
			pts[i] += by

	## from부터 그린 것에서 선(at을 지나고 out과 직각) 바깥쪽을 잘라내요 (물에 잠긴 아랫도리)
	func cut(from: int, at: Vector2, out: Vector2) -> void:
		pad()
		var far := false
		for i in range(from, pts.size()):
			if (pts[i] - at).dot(out) > 0.0:
				far = true
				break
		if not far:
			return
		var p := pts.slice(from)
		var c := cols.slice(from)
		var u := uvs.slice(from)
		pts.resize(from)
		cols.resize(from)
		uvs.resize(from)
		for i in range(0, p.size() - 2, 3):
			var q := PackedVector2Array()
			var e := PackedColorArray()
			var w := PackedVector2Array()
			for j in 3:
				var a := i + j
				var b := i + (j + 1) % 3
				var da := (p[a] - at).dot(out)
				var db := (p[b] - at).dot(out)
				if da <= 0.0:
					q.append(p[a])
					e.append(c[a])
					w.append(u[a])
				if (da < 0.0 and db > 0.0) or (da > 0.0 and db < 0.0):
					var t := da / (da - db)
					q.append(p[a].lerp(p[b], t))
					e.append(c[a].lerp(c[b], t))
					w.append(u[a].lerp(u[b], t))
			for j in range(2, q.size()):
				pts.append_array([q[0], q[j - 1], q[j]])
				cols.append_array([e[0], e[j - 1], e[j]])
				uvs.append_array([w[0], w[j - 1], w[j]])

	## 무늬가 없는 도형을 그린 만큼 무늬 자리를 채워요.
	func pad() -> void:
		var gap := pts.size() - uvs.size()
		if gap <= 0:
			return
		if _zeros.size() < gap:
			_zeros.resize(gap * 2)
			_zeros.fill(Vector2.ZERO)
		uvs.append_array(_zeros.slice(0, gap))

	## 그림 한 장. e = Art.at(...), at = 기준점이 놓일 자리
	func sprite(e: Array, at: Vector2, col: Color, k := 1.0) -> void:
		pad()
		var a: Vector2 = at - e[3] * k
		var b: Vector2 = a + e[2] * k
		var u: Vector2 = e[0]
		var v: Vector2 = u + e[1]
		pts.append_array([a, Vector2(b.x, a.y), b, a, b, Vector2(a.x, b.y)])
		uvs.append_array([u, Vector2(v.x, u.y), v, u, v, Vector2(u.x, v.y)])
		cols.append_array([col, col, col, col, col, col])

	## 그림의 가로 일부만 (울타리 반 칸처럼). k0~k1 = 0~1
	func strip(e: Array, at: Vector2, col: Color, k0: float, k1: float) -> void:
		sprite([e[0] + Vector2(e[1].x * k0, 0), Vector2(e[1].x * (k1 - k0), e[1].y), Vector2(e[2].x * (k1 - k0), e[2].y), Vector2(0, e[3].y)], at + Vector2(e[2].x * k0, 0), col)

	## 벽면에 반듯한 그림을 기울여서 붙여요. foot = 벽면의 왼쪽 아래, slope = 오른쪽으로 갈 때 내려가는 기울기(왼쪽 면 0.5, 오른쪽 면 -0.5)
	## x = 왼쪽 끝에서의 거리, z = 바닥에서의 높이, u0~u1 = 그림의 가로 일부, tall = 아래쪽에서 이만큼만 (0 = 전부)
	func face(e: Array, foot: Vector2, slope: float, x: float, z: float, col: Color, u0 := 0.0, u1 := 1.0, tall := 0.0) -> void:
		pad()
		var wide: float = e[2].x * (u1 - u0)
		var high: float = tall if tall > 0.0 else e[2].y
		var a := foot + Vector2(x, x * slope - z)
		var b := a + Vector2(wide, wide * slope)
		var up := Vector2(0, high)
		pts.append_array([a - up, b - up, b, a - up, b, a])
		var lo: Vector2 = e[0] + Vector2(e[1].x * u0, e[1].y * (1.0 - high / e[2].y))
		var hi: Vector2 = e[0] + Vector2(e[1].x * u1, e[1].y)
		uvs.append_array([lo, Vector2(hi.x, lo.y), hi, lo, hi, Vector2(lo.x, hi.y)])
		cols.append_array([col, col, col, col, col, col])

	## 네모 하나에 무늬를 입혀요. from = p[0]이 놓일 그림 속 자리
	func tiled(e: Array, p: PackedVector2Array, from: Vector2, col: Color) -> void:
		pad()
		var o: Vector2 = e[0] + from * e[4]
		var q := PackedVector2Array()
		for v in p:
			q.append(o + (v - p[0]) * e[4])
		pts.append_array([p[0], p[1], p[2], p[0], p[2], p[3]])
		uvs.append_array([q[0], q[1], q[2], q[0], q[2], q[3]])
		cols.append_array([col, col, col, col, col, col])

	## 기울어진 네모에 무늬의 한 부분을 펴서 입혀요. q = 점마다 그림 속 자리(픽셀)
	func quad(e: Array, p: PackedVector2Array, q: PackedVector2Array, col: Color) -> void:
		pad()
		pts.append_array([p[0], p[1], p[2], p[0], p[2], p[3]])
		for i: int in [0, 1, 2, 0, 2, 3]:
			uvs.append(e[0] + q[i] * e[4])
		cols.append_array([col, col, col, col, col, col])

	## 비스듬한 면에 결을 입혀요. a-b가 가로, a-d가 세로. salt = 같은 무늬가 되풀이되지 않게
	func grain(e: Array, a: Vector2, b: Vector2, c: Vector2, d: Vector2, col: Color, salt: int) -> void:
		pad()
		var size: Vector2 = e[2]
		var w := minf(a.distance_to(b), size.x)
		var h := minf(a.distance_to(d), size.y)
		var o: Vector2 = e[0] + Vector2(floorf((size.x - w) * float(salt & 15) / 16.0), floorf((size.y - h) * float((salt >> 4) & 15) / 16.0)) * e[4]
		var x := Vector2(w * e[4].x, 0)
		var y := Vector2(0, h * e[4].y)
		pts.append_array([a, b, c, a, c, d])
		uvs.append_array([o, o + x, o + x + y, o, o + x + y, o + y])
		cols.append_array([col, col, col, col, col, col])

	func rect(r: Rect2, col: Color) -> void:
		var a := r.position
		var b := r.end
		poly(PackedVector2Array([a, Vector2(b.x, a.y), b, Vector2(a.x, b.y)]), col)

	## from번째 점부터 at을 중심으로 k배로 늘여요.
	func grow(from: int, at: Vector2, k: float) -> void:
		var tail := Transform2D(Vector2(k, 0), Vector2(0, k), at * (1.0 - k)) * pts.slice(from)
		pts.resize(from)
		pts.append_array(tail)

	func clear() -> void:
		pts.clear()
		cols.clear()
		uvs.clear()

	## 기준점이 옮겨졌으면 모양은 그대로 두고 자리만 옮겨요.
	func rebase(to: Vector2) -> void:
		if base != to:
			pts = Transform2D(0.0, base - to) * pts
			base = to

	## k배로 어둡게 한 색. 한 번 만들면 기억해 둬요.
	func dimmed(k: float) -> PackedColorArray:
		if dim_k != k or dim.size() != cols.size():
			dim_k = k
			dim = cols.duplicate()
			for i in dim.size():
				var c := dim[i]
				dim[i] = Color(c.r * k, c.g * k, c.b * k, c.a)
		return dim

	func draw_on(item: RID) -> void:
		if pts.is_empty():
			return
		var n := pts.size()
		while _order.size() < n:
			_order.append(_order.size())
		if Art.ready():
			pad()
			RenderingServer.canvas_item_add_triangle_array(item, _order.slice(0, n), pts, cols, uvs, PackedInt32Array(), PackedFloat32Array(), Art.tex.get_rid())
		else:
			RenderingServer.canvas_item_add_triangle_array(item, _order.slice(0, n), pts, cols)

	static var _order := PackedInt32Array()
	static var _zeros := PackedVector2Array()
	static var _round := PackedVector2Array()


## 땅 한 덩어리. 한 번 그려 두면 다시 만들 때까지 그대로 있어요.
class Chunk extends Node2D:
	var mesh := Mesh2.new()
	var base := Vector2.ZERO      # 기준점 (화면 좌표)
	var dirty := true
	var water := false            # 물결 때문에 가끔 다시 그려요
	var born := 0.0               # 마지막으로 만든 시각
	var next: Mesh2 = null        # 나눠서 만드는 중인 새 모양. 다 되면 mesh와 바꿔요
	var row := 0                  # 몇째 줄까지 만들었는지
	var wet := false
	var done := false             # 한 번이라도 다 만들었는지

	func _draw() -> void:
		mesh.draw_on(get_canvas_item())


const CHUNK := 16
const CHUNK_BUDGET := 2000        # 한 프레임에 땅을 다시 만드는 데 쓰는 시간 (마이크로초)
const WATER_EVERY := 0.25
var _m: Mesh2                     # 지금 그려 넣는 곳
var _batch := Mesh2.new()         # 이번 프레임에 모으는 중인 도형
var _chunks := {}                 # 덩어리 좌표 → Chunk
var _blocks := {}                 # 건물 칸 → 만들어 둔 모양 (속이 찬 건물과, 비쳐 보이는 건물)
var _slices := {}                 # (건물 번호, 대각선) → 그 줄의 모양
var _seen_season := -1
const BLOCK_BUDGET := 80          # 한 프레임에 다시 만드는 옛 건물 칸 수
var _rev := 0                     # 지도의 모습이 바뀔 때마다 올라가요
const PROPS := "tRwdouFB^vklxJ"       # 한 번 만들어 두고 쓰는 것들: 나무, 바위, 잘린 벽, 문, 가구, 울타리, 바리케이드, 계단
var _props := {}                  # 칸 → 만들어 둔 모양
var _redo := 0                    # 이번 프레임에 더 다시 만들 수 있는 칸 수


## 모아 둔 도형을 지금까지의 그림 위에 그려요. 다른 것을 그리기 전에 불러야 앞뒤가 맞아요.
func _flush() -> void:
	if _batch.pts.is_empty():
		return
	_batch.draw_on(get_canvas_item())
	_batch.clear()


## 새 그림과 예전 그림을 바꿔요 (비교해 보는 용도. F6)
func swap_art() -> void:
	Art.on = not Art.on
	_blocks.clear()
	_slices.clear()
	_props.clear()
	_parts.clear()
	_marks_rev = -1
	for key: Vector2i in _chunks:
		_chunks[key].queue_free()
	_chunks.clear()


## 지도가 바뀌었으니 만들어 둔 모양을 다시 만들어요.
## 한꺼번에 다시 만들면 화면이 끊기니까, 옛 모양을 보여 주면서 몇 프레임에 나눠서 갈아 끼워요.
func _forget() -> void:
	_rev += 1
	for key: Vector2i in _chunks:
		_chunks[key].dirty = true


## 간판 그림이 바뀌었어요 (main.gd의 speak)
func reword() -> void:
	_forget()


## 새 구역이 올라왔을 때: 그 구역과 맞닿은 곳만 다시 만들어요.
func _forget_near(key: Vector2i) -> void:
	var area := Rect2i(key * 64, Vector2i(64, 64)).grow(1)
	for y in range(area.position.y >> 4, ((area.end.y - 1) >> 4) + 1):
		for x in range(area.position.x >> 4, ((area.end.x - 1) >> 4) + 1):
			var ch: Chunk = _chunks.get(Vector2i(x, y))
			if ch != null:
				ch.dirty = true
	# 건물 칸의 벽은 옆 칸이 무엇인지에 따라 달라져요.
	for i in range(-1, 65):
		for c: Vector2i in [Vector2i(i, -1), Vector2i(i, 64), Vector2i(-1, i), Vector2i(64, i)]:
			_stale(key * 64 + c)


## 이 구역에 놀이동산의 조명이 켜지거나 꺼졌을 때: 건물만 조금씩 다시 만들어요 (땅은 색만 곱하고, 서 있는 것은 저절로 바뀌어요)
func relight(key: Vector2i) -> void:
	for c: Vector2i in _blocks:
		if c.x >> 6 == key.x and c.y >> 6 == key.y:
			_blocks[c].rev = -1
	for k: Vector2i in _slices:
		var b: Dictionary = world.buildings.get(k.x, {})
		if not b.is_empty() and int(b["x"]) >> 6 == key.x and int(b["y"]) >> 6 == key.y:
			_slices[k].rev = -1


## 놀이동산의 조명을 받는 칸인지
func _floodlit(cell: Vector2i) -> bool:
	return midway != null and midway.level(cell) > 0


## from부터 그린 것에 그 자리의 조명을 입혀요
func _bathe(made: Mesh2, from: int, cell: Vector2i) -> void:
	if not _floodlit(cell):
		return
	var k := midway.tone(cell)
	for i in range(from, made.cols.size()):
		made.cols[i] *= k


## 돌고 있는 놀이기구는 만들어 두지 않고 그때그때 그려요. 그렸으면 true
func _running(cell: Vector2i, lit: float) -> bool:
	if midway == null or midway.spin(cell) <= 0.0:
		return false
	var root := world.thing_root(cell)
	var one := world.thing_at(root)
	var id: String = one.get("m", "")
	if not Rides.moves(id) and (cell != root or Rides.strings(id).is_empty()):
		return false
	var k := lit if lit >= 0.0 else 1.0
	Plants.draw(self, cell, root, id, int(one["rot"]), Color(k, k, k) * midway.tone(cell), one)
	return true


## 이 칸이 든 건물 모양을 다시 만들게 해요 (그때까지는 옛 모양을 보여 줘요).
func _stale(cell: Vector2i) -> void:
	var made: Mesh2 = _blocks.get(cell)
	if made != null:
		made.rev = -1
	made = _slices.get(Vector2i(world.building_at(cell), cell.x + cell.y))
	if made != null:
		made.rev = -1


func _put_block(cell: Vector2i, roof: int, h: float, alpha: float) -> void:
	var much: int = _fade.get(world.building_at(cell), 0) if not _fade.is_empty() else 0
	if alpha < 1.0:
		_draw_block(cell, roof, h, alpha)
		return
	var made: Mesh2 = _blocks.get(cell)
	if made == null or (made.rev != _rev and _redo > 0):
		if made == null:
			_drop_oldest(_blocks, 6000)
		if made != null:
			_redo -= 1
		made = Mesh2.new()
		made.rev = _rev
		made.base = Vector2(_ox, _oy)
		_m = made
		_draw_block(cell, roof, h, 1.0)
		_bathe(made, 0, cell)
		_m = _batch
		_blocks[cell] = made
	else:
		made.rebase(Vector2(_ox, _oy))
	_join(made, much)
	# 밤에는 지붕과, 내 쪽을 향하지 않은 벽에 손전등 빛이 안 닿아요.
	var k := 1.0 - 0.7 * _dusk()
	if k >= 1.0 or _see_all() or _floodlit(cell):
		_batch.cols.append_array(made.cols)
	else:
		# 벽면마다 그 앞의 땅이 보이면 빛이 닿는 거예요.
		var dark := made.dimmed(k)
		_batch.cols.append_array((made.cols if sight.cell_seen(cell + Vector2i.DOWN) else dark).slice(0, made.right_from))
		_batch.cols.append_array((made.cols if sight.cell_seen(cell + Vector2i.RIGHT) else dark).slice(made.right_from, made.roof_from))
		_batch.cols.append_array(dark.slice(made.roof_from))
	if tremor.marks.has(cell) and world.building_at(cell) >= 0:
		tremor.over(cell, world.buildings[world.building_at(cell)], 1.0 if k >= 1.0 or _see_all() or _floodlit(cell) else k)


## 만들어 둔 모양의 점과 무늬 자리를 이어 붙여요 (색은 부르는 쪽에서).
func _join(made: Mesh2, much := 0) -> void:
	if not made.uvs.is_empty() or much > 0:
		_batch.pad()
		made.pad()
		_batch.uvs.append_array(made.uvs if much == 0 else Transform2D(0.0, Vector2(0, 2.0 * much)) * made.uvs)
	_batch.pts.append_array(made.pts)


## 너무 많이 쌓였으면 가장 오래된 것 하나를 버려요 (한꺼번에 비우면 보이는 것까지 다시 만드느라 끊겨요).
func _drop_oldest(made: Dictionary, limit: int) -> void:
	if made.size() < limit:
		return
	for cell: Variant in made:
		made.erase(cell)
		return


## 나무, 문, 가구 같은 것 하나를 그려요. 모습을 바꾸는 값들을 숫자 하나로 모아 두고, 그게 달라졌을 때만 다시 만들어요.
## lit = 밝기를 밖에서 정해 줄 때 (큰 기계는 통째로 같은 밝기예요)
func _put_prop(cell: Vector2i, t: String, alpha: float, lit := -1.0) -> void:
	if alpha < 1.0:
		if t == "J":
			var from := _m.cols.size()
			_draw_thing(cell, world.thing_at(cell), 0.0, alpha)
			_bathe(_m, from, cell)
			return
		if t == "u":
			_draw_furniture(cell, alpha)
			return
		_draw_tree(cell, alpha)
		return
	if (t == "d" or t == "o") and world.edge_of(cell) > 15:
		return                             # 얇은 벽의 문은 벽과 같이 그려요 (rooms.gd)
	var look := 0
	var flood := midway.level(cell) if midway != null else 0
	match t:
		"t", "R", "k":
			look = world.season
		"l", "x":
			look = world.season + (int(world.mains) + 2 * roundi(_seen_night * 4.0)) * 4
		"w":
			look = (_open * 64 + world.floors.now) * 2 + int(cell == lift_open)
			if cell.y < 0:
				look = int(_cutaway == Vector2i(cell.x >> 6, cell.y >> 6))
		"^", "v":
			look = 1 if world.thing_at(cell).is_empty() else 2 + int(_plated(cell))
		"u":
			var f: Dictionary = world.furniture.get(cell, {})
			if f.is_empty():
				return
			var root := Plants.root(cell, f)
			var main: Dictionary = world.furniture.get(root, {}) if root != cell else f
			look = (String(main.get("type", "")).hash() * 8 + int(main.get("rot", 0)) * 2 + int(main.get("searched", true))) * 256 + (int(f["rot"]) if root != cell else 0)
		"B":
			look = _rev * 4096 + int(world.barricade_hp.get(cell, WorldMap.BARRICADE_HP))
		"J":
			if _running(cell, lit):
				return
			look = (int(world.things_at.get(Vector2i(cell.x >> 6, cell.y >> 6), 0)) * 64 + (midway.halts & 63 if midway != null else 0)) * 16 + int(world.mains) + 2 * roundi(_seen_night * 4.0)
		"d", "o" when cell.y < 0 and Subway.train_row(world.plan, cell) >= 0:
			look = 2 + int(_cutaway == Vector2i(cell.x >> 6, cell.y >> 6))
		"d", "o":
			look = (_rev * 2 + int(world.broken_doors.has(cell))) * 64 + world.floors.now
		_:
			look = _rev
	look = (look * 128 + t.unicode_at(0)) * 8 + flood
	var made: Mesh2 = _props.get(cell)
	if made == null or made.rev != look:
		if made == null:
			_drop_oldest(_props, 4000)
		made = Mesh2.new()
		made.rev = look
		made.base = Vector2(_ox, _oy)
		_m = made
		match t:
			"t", "k": _draw_tree(cell, 1.0)
			"l", "x": _draw_street_thing(cell, t)
			"R": _draw_rock(cell)
			"w": _draw_wall_stub(cell)
			"d", "o": _draw_door(cell, t == "d")
			"u": _draw_furniture(cell)
			"^", "v": _draw_stairs(cell, t == "^")
			"J": _draw_thing(cell, world.thing_at(cell), 0.0, 1.0)
			_: _draw_fence(cell, t)
		_bathe(made, 0, cell)
		_m = _batch
		_props[cell] = made
	else:
		made.rebase(Vector2(_ox, _oy))
	_join(made)
	if lit >= 0.0:
		_batch.cols.append_array(made.cols if lit >= 1.0 else made.dimmed(lit))
		return
	if rooms.has(cell):
		lit = rooms.light(cell)
		_batch.cols.append_array(made.cols if lit >= 1.0 else made.dimmed(lit))
		return
	_batch.cols.append_array(made.cols if flood > 0 or _see_all() or sight.cell_seen(cell) or (t in "wdo" and _wall_seen(cell)) or (t == "J" and _high_of(world.thing_at(cell)) > 0.0 and _wall_seen(cell)) else made.dimmed(0.5 - 0.3 * _dusk()))


## 어두운 정도를 네 단계로 나눠요 (조금 어두워질 때마다 색을 다시 만들지 않게).
func _dusk() -> float:
	return roundf(world.darkness * 4.0) / 4.0


## 창문 불빛의 세기. 도시의 전기도 내 거점도 없으면 켜질 창문이 없어요
func _night() -> float:
	return _dusk() if world.mains or not world.facilities.is_empty() else 0.0


## 화면에 보이는 땅 덩어리를 준비해요. 처음 보이는 것은 바로, 바뀐 것과 화면 밖의 것은 조금씩 만들어요.
var _seen_growth := 0.0
var _seen_mains := false
var _seen_grid := 0              # 켜지거나 꺼진 발전기 (world.grid_rev)
var _snowed := 0.0               # 지붕에 쌓인 눈 (눈보라가 지나간 뒤)
var _seen_night := 0.0           # 창문 불빛의 세기. 어두울수록 도드라져요

func _update_ground() -> void:
	var grown := snappedf(world.growth, 0.03)
	var snowed := snappedf(world.drift, 0.25)
	if snowed != _snowed or world.season != _seen_season or grown != _seen_growth or world.mains != _seen_mains or world.grid_rev != _seen_grid or _night() != _seen_night:
		_seen_season = world.season
		_seen_growth = grown
		_snowed = snowed
		_seen_mains = world.mains
		_seen_grid = world.grid_rev
		_seen_night = _night()
		_forget()
	var was := _open
	_open = -1
	var pcell := world.cell_of(player.position)
	if player.level == 0 and not player.flying and world.floors.now == 0 and world.is_indoor(pcell):
		_open = world.building_at(pcell)
	var hurry := {}
	if was != _open:
		# 드나든 건물의 바닥은 바로 바꿔요.
		for id: int in [was, _open]:
			if world.buildings.has(id):
				var ob: Dictionary = world.buildings[id]
				for cy in range(ob["y"] >> 4, ((ob["y"] + ob["h"]) >> 4) + 1):
					for cx in range(ob["x"] >> 4, ((ob["x"] + ob["w"]) >> 4) + 1):
						hurry[Vector2i(cx, cy)] = true
	var see := Rect2(_view.position + Vector2(_ox, _oy - _sunk), _view.size)
	var near := see.grow(320.0)
	if _alp != null:
		near.size.y += _alp.top
	var lo := Vector2(INF, INF)
	var hi := -lo
	for corner: Vector2 in [near.position, near.end, Vector2(near.position.x, near.end.y), Vector2(near.end.x, near.position.y)]:
		var c := world.flat_from_iso(corner) / WorldMap.TILE
		lo = lo.min(c)
		hi = hi.max(c)
	var until := Time.get_ticks_usec() + CHUNK_BUDGET
	var later: Array[Vector2i] = []
	var keep := {}
	for cy in range(maxi(world.low / CHUNK if player.position.y < 0.0 else 0, floori(lo.y / CHUNK)), mini((world.height - 1) / CHUNK, floori(hi.y / CHUNK)) + 1):
		for cx in range(maxi(0, floori(lo.x / CHUNK)), mini((world.width - 1) / CHUNK, floori(hi.x / CHUNK)) + 1):
			var key := Vector2i(cx, cy)
			var box := Rect2((cx - cy - 1) * CHUNK * WorldMap.ISO_W * 0.5, (cx + cy) * CHUNK * WorldMap.ISO_H * 0.5, CHUNK * WorldMap.ISO_W, CHUNK * WorldMap.ISO_H)
			if _alp != null and _alp.rect.intersects(Rect2i(key * CHUNK, Vector2i(CHUNK, CHUNK))):
				var up := 0.0              # 산이 들어 올린 만큼 위로 늘려요
				for i in 9:
					up = maxf(up, _alp.at((key.x + (i % 3) * 0.5) * CHUNK, (key.y + (i / 3) * 0.5) * CHUNK))
				box = box.grow_side(SIDE_TOP, up + 160.0)
			elif _alp != null and not see.grow(320.0).intersects(box):
				continue
			if not near.intersects(box):
				continue
			keep[key] = true
			var ch: Chunk = _chunks.get(key)
			var seen := see.intersects(box)
			if hurry.has(key):
				if ch != null:
					ch.next = null      # 드나들기 전의 바닥으로 만들던 것은 버려요
				_build_chunk(key)
			elif seen and (ch == null or not ch.done):
				_build_chunk(key)
			elif ch == null or ch.dirty or ch.next != null or (seen and ch.water and _time - ch.born > WATER_EVERY):
				if seen:
					later.push_front(key)
				else:
					later.append(key)
	for key in later:
		if Time.get_ticks_usec() > until:
			break
		_build_chunk(key, until)
	for key: Vector2i in _chunks.keys():
		if not keep.has(key):
			_chunks[key].queue_free()
			_chunks.erase(key)
		elif midway != null:
			_chunks[key].self_modulate = midway.ground(key * CHUNK)


## until = 이 시각이 지나면 멈췄다가 다음 프레임에 이어서 만들어요. 0이면 끝까지
func _build_chunk(key: Vector2i, until := 0) -> void:
	var ch: Chunk = _chunks.get(key)
	if ch == null:
		ch = Chunk.new()
		ch.use_parent_material = true      # 도시마다 다른 길바닥은 street.png에 있어요
		ch.show_behind_parent = true
		ch.base = Vector2((key.x - key.y) * CHUNK * WorldMap.ISO_W * 0.5, (key.x + key.y) * CHUNK * WorldMap.ISO_H * 0.5)
		ch.position = ch.base - Vector2(_ox, _oy - _sunk)
		_chunks[key] = ch
		add_child(ch)
		if _alp != null:                   # 산에서는 앞의 땅이 뒤의 땅을 덮으니 뒤에서부터 늘어놓아요
			var at := 0
			for k: Vector2i in _chunks:
				if k != key and k.x + k.y < key.x + key.y:
					at = maxi(at, _chunks[k].get_index() + 1)
			move_child(ch, at)
	# 만드는 동안만 기준점을 이 덩어리의 모서리로 옮겨요.
	var ox := _ox
	var oy := _oy
	_ox = ch.base.x
	_oy = ch.base.y
	if ch.next == null:
		ch.next = Mesh2.new()
		ch.row = 0
		ch.wet = false
		ch.dirty = false               # 만드는 사이에 또 바뀌면 다 만든 뒤에 한 번 더 만들어요
	_m = ch.next
	while ch.row < CHUNK:
		var y := key.y * CHUNK + ch.row
		ch.row += 1
		if y >= world.height:
			break
		for x in range(key.x * CHUNK, mini(world.width, (key.x + 1) * CHUNK)):
			if _ground_cell(x, y) and _alp != null:
				_alp.paint(self, x, y)
			if not ch.wet and world.tile_at(Vector2i(x, y)) == "~":
				ch.wet = true
		if until > 0 and Time.get_ticks_usec() > until:
			_ox = ox
			_oy = oy
			return
	Grime.spread(self, _m)
	if key.y < 0:
		_draw_rails(key)
	Venue.paint(self, key)
	Airport.paint(self, key)
	Railway.paint(self, key)
	Highway.paint(self, key)
	_draw_flat(key)
	_ox = ox
	_oy = oy
	ch.mesh = ch.next
	ch.next = null
	ch.water = ch.wet
	ch.done = true
	ch.born = _time
	ch.queue_redraw()


# ---------------------------------------------------------------- 지도

## 땅 한 칸을 _m에 그려 넣어요. 아직 지도가 안 만들어진 칸이면 false
func _ground_cell(x: int, y: int) -> bool:
	var a := Color("4a4b4d")          # 차도
	var b := a
	var walk_a := Color("626260")     # 건물 옆 인도
	var walk_b := walk_a
	var crack := Color(0, 0, 0, 0.22)
	var tile := world.tile_at(Vector2i(x, y))
	if tile == "J":
		tile = world.thing_at(Vector2i(x, y)).get("under", ".")
	elif Homestead.BLANK.has(tile) or "BGAWL".contains(tile):              # 시설과 바리케이드 밑의 땅은 그대로예요
		tile = world._under.get(Vector2i(x, y), tile)
	if tile == " ":
		return false   # 아직 안 만들어진 먼 구역
	if y < 0:
		_deep_ground(x, y, tile)
		return true
	var arena: Dictionary = world.plan.venues.get(Vector2i(x >> 6, y >> 6), {}) if world.plan != null and not world.test_map else {}
	if not arena.is_empty() and Venue.ground(self, x, y, tile, arena):
		return true
	if arena.is_empty() and world.plan != null and not world.test_map and world.plan.ports.has(Vector2i(x >> 6, y >> 6)) and Airport.ground(self, x, y, tile, world.plan.ports[Vector2i(x >> 6, y >> 6)]):
		return true
	if not world.slabs.is_empty() and world.slabs.get(Vector2i(x, y), {}).has("floor"):
		Carpentry.draw_floor(self, x, y, PackedVector2Array([_iso_t(x, y), _iso_t(x + 1, y), _iso_t(x + 1, y + 1), _iso_t(x, y + 1)]))
		return true
	if not world.built.is_empty():
		tile = Carpentry.ground_of(world, Vector2i(x, y), tile)
	var paved := world.is_sidewalk(x, y)
	var pts := PackedVector2Array([
		_iso_t(x, y), _iso_t(x + 1, y),
		_iso_t(x + 1, y + 1), _iso_t(x, y + 1),
	])
	var col := a if (x + y) % 2 == 0 else b
	if paved:
		col = walk_a if (x + y) % 2 == 0 else walk_b
	var inside := _open >= 0 and world.building_at(Vector2i(x, y)) == _open
	var natural := true
	if tile == "," or tile == "t" or tile == "R":
		col = Color("3d4529")
		if tile == "R":
			col = col.lerp(Color("5a5750"), 0.5)
	elif tile == ":":
		col = Color("8f835f")
	elif tile == "~":
		col = Color("1d3b47").lerp(Color("24485a"), 0.5 + 0.5 * sin(_time * 0.8 + x * 0.7 + y * 0.45))
	else:
		natural = false
	if inside:
		# 들어가 있는 건물의 바닥
		col = Buildings.TYPES[world.buildings[_open]["type"]]["floor"]
		if (x + y) % 2 == 0:
			col = col.lightened(0.06)
	elif world.season == 3:
		col = col.lerp(Color("e8eef5"), 0.45)   # 겨울에는 눈이 쌓여요
	if world.is_settlement(Vector2i(x, y)):
		col = col.lerp(Color("4a7fb5"), 0.14)   # 생존자 거점은 살짝 파란빛
	elif world.is_my_zone(Vector2i(x, y)):
		col = col.lerp(Color("4fae6a"), 0.06 if inside else 0.12)   # 내 안전 구역은 살짝 초록빛
	var h := Region._hash(x, y)
	if tile != "~" and not inside:
		# 칸마다 조금씩 다른 얼룩덜룩함. 옆 칸과 부드럽게 이어지게 넓은 무늬도 섞어요.
		col = col.darkened(float(h & 15) * 0.005 + (sin(x * 0.7 + y * 0.31) + sin(y * 0.53 - x * 0.23)) * 0.03 + 0.06)
	if Art.ready():
		if not world.slabs.is_empty() and world.slabs.get(Vector2i(x, y), {}).has("moat"):
			_ground_art(x, y, pts, "~", false, false, h)
			Moat.draw(self, x, y)
			return true
		_ground_art(x, y, pts, tile, paved, inside, h)
		return true
	_m.poly(pts, col)
	# 군데군데 갈라진 틈과 얼룩 (칸 좌표로 정해져서 늘 같은 자리에 있어요)
	if not natural and not inside and tile == ".":
		_draw_street(x, y, pts, paved, h)
	if tile == "~":
		# 잔물결
		if h % 5 == 0:
			var c := _iso_t(x + 0.5, y + 0.5) + Vector2(sin(_time * 0.6 + x) * 4.0, 0)
			_m.line(c + Vector2(-9, 0), c + Vector2(9, 0), Color(1, 1, 1, 0.07), 1.5)
	elif natural:
		# 풀포기와 조약돌
		if h % 7 == 0 and tile != ":":
			var c := _iso_t(x + 0.3 + float(h % 5) * 0.1, y + 0.5)
			_m.line(c, c + Vector2(-2, -6), Color("56683a"), 1.5)
			_m.line(c, c + Vector2(3, -5), Color("4d5e34"), 1.5)
		elif h % 11 == 0:
			_m.poly(_ellipse(_iso_t(x + 0.5, y + 0.6), 5.0, 2.5), Color(0, 0, 0, 0.14))
	elif inside:
		# 바닥 널 이음매
		_m.line(pts[0], pts[1], Color(0, 0, 0, 0.12), 1.0)
		_m.line(pts[0], pts[3], Color(0, 0, 0, 0.12), 1.0)
	elif h % 17 == 0:
		var c := _iso_t(x + 0.5, y + 0.5)
		var k := float(h % 5) - 2.0
		_m.line(c + Vector2(-12, k), c + Vector2(-2, k + 3.0), crack, 1.5)
		_m.line(c + Vector2(-2, k + 3.0), c + Vector2(9, k - 1.0), crack, 1.5)
	elif h % 23 == 0:
		_m.poly(_ellipse(_iso_t(x + 0.5, y + 0.5), 9.0, 4.0), Color(0, 0, 0, 0.12))
	return true


## 들어가 있는 건물에서 이 칸의 생김새 (방마다 바닥과 벽이 달라요). 따로 없으면 빈 사전
func _look_at(cell: Vector2i) -> Dictionary:
	var at := Vector2i(_open, world.floors.now)
	if _looks_of != at:
		_looks_of = at
		_looks = Interiors.looks(world.buildings[_open], at.y)
		_glows = Interiors.glowing(world.buildings[_open], at.y)
	return Wares.look(_looks.get(cell, ""))


## 지금 들어가 있는 층에서 조명이 있는 방들
func glow_rooms() -> Array[Array]:
	return _glows if _looks_of.x >= 0 and _looks_of == Vector2i(maxi(_open, world.floors.bid), world.floors.now) else ([] as Array[Array])


## 방 조명이 바닥에 번진 빛. 노래방에서는 색색의 빛이 돌아다녀요.
func _draw_glow() -> void:
	if _open < 0:
		return
	_look_at(Vector2i.ZERO)
	var strong := 0.2 + 0.2 * world.darkness
	for e in _glows:
		var r: Rect2i = e[0]
		var cols: Array = e[1]["glow"]
		var mid := Vector2(r.position) + Vector2(r.size) * 0.5
		if e[1].has("party"):
			for i in cols.size():
				var a := _time * (0.7 + 0.13 * i) + i * 2.4 + r.position.x
				var at := mid + Vector2(sin(a) * (r.size.x * 0.5 - 0.4), cos(a * 1.31 + i) * (r.size.y * 0.5 - 0.4))
				_pool(at, 0.95, Color(Color(String(cols[(i + int(_time * 0.8)) % cols.size()])), strong + 0.28))
			_pool(mid, minf(r.size.x, r.size.y) * 0.75, Color(Color(String(cols[int(_time * 0.8) % cols.size()])), strong * 0.8))
			continue
		var nx := maxi(1, roundi(r.size.x / 4.0))
		var ny := maxi(1, roundi(r.size.y / 4.0))
		for i in nx * ny:
			var at := Vector2(r.position) + Vector2((i % nx + 0.5) * r.size.x / nx, (i / nx + 0.5) * r.size.y / ny)
			_pool(at, 1.9, Color(Color(String(cols[(i % nx + i / nx) % cols.size()])), strong))


## 가운데가 밝고 가장자리로 사라지는 동그란 빛. at = 칸 좌표, r = 칸 수
func _pool(at: Vector2, r: float, col: Color) -> void:
	var c := _iso_t(at.x, at.y)
	var p := PackedVector2Array([c])
	var q := PackedColorArray([col])
	for i in 19:
		p.append(c + Vector2.from_angle(TAU * i / 18.0) * Vector2(r * 45.0, r * 22.5))
		q.append(Color(col, 0.0))
	_m.poly_c(p, q)


## 놀이동산의 길과 풀밭 색 (park.gd). 마지막으로 본 구역 것만 들고 있어요
var _dye := []
var _dye_at := Vector2i(-1, -1)
var _street_looks := {}                   # 구역 → 그 도시의 길거리 (streets.gd)

func street_look(cell: Vector2i) -> Dictionary:
	var key := Vector2i(cell.x >> 6, cell.y >> 6)
	if not _street_looks.has(key):
		_street_looks[key] = Streets.at(world.plan, key) if Art.ready() and Art.street != null else {}
	return _street_looks[key]


## 새 그림으로 땅 한 칸
func _ground_art(x: int, y: int, pts: PackedVector2Array, tile: String, paved: bool, inside: bool, h: int) -> void:
	var tint := Color.WHITE
	var kind := "asphalt"
	var look := {} if inside else street_look(Vector2i(x, y))
	var code := world.paving_at(x, y)
	if tile == "~" or code == Sector.WATER and not inside:
		_m.poly(pts, Color("16303b").lerp(Color("1d3d4b"), 0.5 + 0.5 * sin(_time * 0.8 + x * 0.7 + y * 0.45)))
		if h % 5 == 0:
			var c := _iso_t(x + 0.5, y + 0.5) + Vector2(sin(_time * 0.6 + x) * 4.0, 0)
			_m.line(c + Vector2(-9, 0), c + Vector2(9, 0), Color(1, 1, 1, 0.07), 1.0)
		var flow := world.canal_at(Vector2i(x >> 6, y >> 6))
		var dug := not flow.is_empty() and flow[(y & 63) * 64 + (x & 63)] == 2
		if dug or world.tile_at(Vector2i(x, y - 1)) == "." or world.tile_at(Vector2i(x - 1, y)) == ".":
			Canals.shade(self, x, y, not dug or world.plan.kind_at(Vector2i(x >> 6, y >> 6)) == Region.WILD)
		if not world.slabs.is_empty():
			Carpentry.pier_side(self, x, y)
		return
	if inside:
		var type: String = world.buildings[_open]["type"]
		look = _look_at(Vector2i(x, y))
		if look.is_empty():
			kind = Art.FLOORS.get(type, "floor_tile")
			tint = Color(Buildings.TYPES[type]["floor"]).lerp(Color("d8d4cc"), 0.45)
		else:
			kind = look["floor"]
			tint = Color(String(look["tint"]))
		var redo: Dictionary = Decor.FLOORS.get(Decor.of(world, Vector2i(x, y)).get("floor", ""), {}) if not world.decor.is_empty() else {}
		if not redo.is_empty():
			kind = redo["art"]
			tint = Color(String(redo["tint"]))
	elif tile == "," or tile == "t" or tile == "R":
		kind = "grass"
		if world.season == 2:
			tint = Color(1.0, 0.86, 0.68)
	elif tile == ":":
		kind = "sand"
	elif paved or tile in ["k", "l", "x"]:
		kind = "walk"
		paved = true
	if not inside and kind != "asphalt" and kind != "sand":
		var key := Vector2i(x >> 6, y >> 6)
		if key != _dye_at:
			_dye_at = key
			_dye = Park.dye(world.plan, key)
		if not _dye.is_empty():
			tint *= _dye[int(kind == "grass")]
			if kind == "walk" and ((x + y) % 6 == 0 or (x - y) % 6 == 0):
				tint = tint.darkened(0.13)          # 마름모로 깐 줄무늬
	if not look.is_empty() and not inside and (kind == "asphalt" or kind == "walk"):
		var road := kind == "asphalt"
		tint *= Color(String(look.get("rt" if road else "wt", "ffffff")))
		kind = look.get("road" if road else "walk", kind)
	if code == Sector.PIER and tile == "." and not inside:
		Boating.planks(self, x, y, pts)
		_draw_shadow(x, y, pts)
		return
	var span := not inside and tile == "." and Canals.is_deck(self, Vector2i(x, y))
	if span:                           # 물길 위의 다리: 들판은 널, 도시는 돌
		var wild: bool = world.plan.kind_at(Vector2i(x >> 6, y >> 6)) == Region.WILD
		kind = "walk_western" if wild else "road_spa"
		tint = Color("c8a888") if wild else Color("f4e8d0")
	if not inside:
		# 넓은 얼룩. 옆 칸과 부드럽게 이어져요.
		tint = tint.darkened(0.03 + (sin(x * 0.7 + y * 0.31) + sin(y * 0.53 - x * 0.23)) * 0.015)
	var ash := 0.0 if inside else world.ash_near(Vector2i(x, y))
	var cold := code == Sector.ASH and not inside       # 다 탄 집의 바닥
	if ash > 0.0:
		tint = tint.lerp((Color(0.4, 0.33, 0.32) if world.ash_near(Vector2i(x, y)) > 0.9 else Color(0.44, 0.38, 0.33)) if kind == "grass" else Color(0.7, 0.67, 0.64), ash)
	if cold:
		kind = "floor_bare"
		tint = Color(0.4, 0.37, 0.35)
	if inside and world.buildings[_open].has("ash"):
		tint = tint.darkened(0.82 * Ashes.burn(world.buildings[_open], x, y))
	if world.is_settlement(Vector2i(x, y)):
		tint = tint.lerp(Color("9fc4e8"), 0.25)
	elif world.is_my_zone(Vector2i(x, y)):
		tint = tint.lerp(Color("ffdca8") if inside else Color("b8e0b0"), 0.2)
	if inside and world.buildings[_open]["type"] == "bowling":
		_m.tiled(Art.at(kind), pts, Vector2(128 + ((x & 3) - (y & 3)) * 32, ((x & 3) + (y & 3)) * 16), tint)
		Venue.lane(self, x, y, world.buildings[_open], pts)
		return
	if inside:
		_m.tiled(Art.at(kind), pts, Vector2(128 + ((x & 3) - (y & 3)) * 32, ((x & 3) + (y & 3)) * 16), tint)
		if world.decor.has(Vector2i(x, y)):
			Decor.draw_rug(self, Vector2i(x, y))
		elif h % 29 == 0:
			_m.sprite(Art.at("blood%d" % (h % 4)), _iso_t(x + 0.5, y + 0.5).round(), Color(1, 1, 1, 0.55))
		return
	var from := Vector2(256 + ((x & 7) - (y & 7)) * 32, ((x & 7) + (y & 7)) * 16)
	_m.tiled(Art.at(kind), pts, from, tint)
	if world.season == 3:
		_m.tiled(Art.at("snow" if tile in [",", "t", "R", ":"] else "slush"), pts, from, Color.WHITE)
	if code >= Sector.BUS and code < Sector.WATER:
		Streets.paint(self, x, y, pts, code, look)
	if tile == "." and not cold:
		_draw_street(x, y, pts, paved, h)
	if ash > 0.05 and world.season != 3:
		# 내려앉은 재. 넓은 무늬로 얼룩덜룩하게
		var thick := 0.42 + 0.26 * sin(x * 0.41 + y * 0.23 + 0.7) + 0.2 * sin(y * 0.57 - x * 0.19) + 0.1 * sin(x * 1.3 + y * 0.9) + (0.2 if cold else 0.0)
		thick = clampf(thick, 0.0, 0.85) * ash
		if thick > 0.04:
			_m.tiled(Art.at("snow"), pts, from, Color(0.42, 0.4, 0.385, thick))
	if paved:
		_draw_curb(x, y, pts)
	if _seen_growth > 0.02 and tile in [".", "k", "l", "x"]:
		_overgrow(x, y, pts, from, h, tile)
	if tile == "k":
		# 가로수가 심긴 네모난 흙
		_m.poly(PackedVector2Array([_iso_t(x + 0.18, y + 0.18), _iso_t(x + 0.82, y + 0.18), _iso_t(x + 0.82, y + 0.82), _iso_t(x + 0.18, y + 0.82)]), Color("8c8c88"))
		_m.poly(PackedVector2Array([_iso_t(x + 0.23, y + 0.23), _iso_t(x + 0.77, y + 0.23), _iso_t(x + 0.77, y + 0.77), _iso_t(x + 0.23, y + 0.77)]), Color("5d4b39"))
	elif tile == "," and h % 3 == 0 and world.season != 3 and ash < 0.4:
		_m.sprite(Art.at("weed%d" % (h % 5 % 3)), _iso_t(x + 0.2 + float(h % 7) * 0.1, y + 0.3 + float(h % 11) * 0.05).round(), Color.WHITE)
	_draw_shadow(x, y, pts)


## 이 자리에 풀이 얼마나 잘 자라는지 0 ~ 1. 옆 칸과 부드럽게 이어지고, 길 가장자리와 벽 밑에서 먼저 자라요
func _fertile(x: int, y: int) -> float:
	var n := 0.5 + 0.2 * sin(x * 0.37 + y * 0.21 + 1.3) + 0.18 * sin(y * 0.43 - x * 0.17) + 0.12 * sin(x * 0.9 + y * 1.1)
	for d: Vector2i in WorldMap.DIRS:
		var t := world.tile_at(Vector2i(x, y) + d)
		if t in [",", "t", "k"] or world.roof_of(Vector2i(x, y) + d) > 0:
			n += 0.12
	return clampf(n, 0.0, 1.0)


## 갈라진 길 위로 올라온 풀. 해가 갈수록 넓어지고, 나중에는 덤불과 어린나무까지 자라요
func _overgrow(x: int, y: int, pts: PackedVector2Array, from: Vector2, h: int, tile: String) -> void:
	var wild := _seen_growth
	var thick := clampf((_fertile(x, y) + wild * 1.05 - 1.0) * 2.4, 0.0, 0.92)
	var dry: Color = [Color(0.95, 1.0, 0.85), Color.WHITE, Color(1.0, 0.84, 0.6), Color(0.86, 0.8, 0.7)][world.season]
	if world.is_my_zone(Vector2i(x, y)) or world.is_settlement(Vector2i(x, y)):
		thick *= 0.25                 # 사람이 사는 곳은 뽑으며 살아요
	if thick > 0.04:
		_m.tiled(Art.at("grass"), pts, from, Color(dry, thick))
	if world.season == 3 and wild < 0.6:
		return
	var many := int(thick * 3.6) + int(h % 100 < wild * 60.0)
	for i in many:
		var g := Region._hash(x * 7 + i, y * 13 - i)
		_m.sprite(Art.at("weed%d" % (g % 3)), _iso_t(x + 0.1 + float(g % 9) * 0.1, y + 0.1 + float(g / 9 % 9) * 0.1).round(), Color(dry.darkened(0.1 * float(g % 3)), 1.0), 1.0 + wild * 0.5)
	if tile == "." and thick > 0.5 and h % 23 == 0 and world.season != 3:
		_m.sprite(Art.at(("fall%d" if world.season == 2 else "tree%d") % (h & 3)), _iso_t(x + 0.5, y + 0.5), Color(0.8, 0.86, 0.76), 0.26 + 0.2 * wild + float(h % 5) * 0.03)


## 벽을 타고 오르는 덩굴. 건물마다, 칸마다 높이가 달라요
func _ivy(cell: Vector2i, right: bool, foot: Vector2, slope: float, h: float, mix: int, alpha: float) -> void:
	var wild := _seen_growth
	if wild < 0.22 or mix % 7 == 0:
		return
	var along := -cell.y if right else cell.x
	var dry: Color = [Color(0.62, 0.8, 0.5), Color(0.5, 0.68, 0.42), Color(0.86, 0.56, 0.36), Color(0.5, 0.42, 0.34)][world.season]
	dry = Color(dry.darkened(0.25 if right else 0.02), alpha * (0.93 if world.season != 3 else 0.6))
	var art: Array = Art.at("grass")
	var last := -1.0
	for i in 9:
		var u := along + i * 0.125
		var n := 0.5 + 0.3 * sin(u * 0.33 + mix) + 0.17 * sin(u * 0.83 + mix * 0.3) + 0.03 * sin(u * 3.7) + 0.02 * sin(u * 9.0 + mix)
		var tall := clampf((n + wild - 0.98) * 1.25, 0.0, 1.0) * minf(h, 50.0 + 230.0 * wild)
		tall = minf(tall + (4.0 + 9.0 * wild if n > 0.36 else 0.0), h - 2.0)
		if i > 0 and maxf(tall, last) > 4.0:
			var a := foot + Vector2((i - 1) * 4.0, (i - 1) * 4.0 * slope)
			var b := foot + Vector2(i * 4.0, i * 4.0 * slope)
			var o := Vector2(200 + (i - 1) * 4 + (along & 3) * 32, 118)
			var leaf := dry.darkened(0.07 * float(Region._hash(along * 9 + i, mix) & 1))
			var soft := minf(22.0, minf(tall, last))      # 끝은 성기게 흐려져요
			var z := 0.0
			var top := maxf(0.0, minf(tall, last) - soft)
			while z < top:
				var up := minf(top, z + 56.0)
				_ivy_bit(art, a, b, z, up, up, o, leaf, 1.0)
				z = up
			_ivy_bit(art, a, b, top, maxf(last, top), maxf(tall, top), o, leaf, 0.0)
		last = tall


## 덩굴 한 조각. fade = 위쪽 끝의 진하기 (0이면 사라지듯 흐려져요)
func _ivy_bit(art: Array, a: Vector2, b: Vector2, z: float, la: float, lb: float, o: Vector2, col: Color, fade: float) -> void:
	if maxf(la, lb) - z < 0.5:
		return
	var ha := minf(la - z, 100.0)
	var hb := minf(lb - z, 100.0)
	_m.quad(art, PackedVector2Array([a - Vector2(0, la), b - Vector2(0, lb), b - Vector2(0, z), a - Vector2(0, z)]),
		PackedVector2Array([o - Vector2(0, ha), o + Vector2(4, -hb), o + Vector2(4, 0), o]), col)
	if fade < 1.0:
		var n := _m.cols.size()
		for k: int in [6, 5, 3]:
			_m.cols[n - k] = Color(col, col.a * fade)


## 땅의 칸 cell 위로 솟은 자리 at(화면 좌표)이 앞의 건물에 안 가려져 있는지
func clear_at(cell: Vector2i, at: Vector2) -> bool:
	for i in range(1, 14):
		var c := cell + Vector2i(i, i)
		var n := world.roof_of(c)
		if n > 0 and n < 200 and world.iso_t(c.x + 0.5, c.y + 0.5).y - WorldMap.height_of(n) < at.y:
			return false
	return true


## 도시의 전기가 살아 있을 때 켜지는 가로등들. 가까운 것부터 (빛은 main.gd가 비춰요)
var _lamps: Array[Vector2i] = []
var _lamps_t := 0.0

func street_lamps() -> Array[Vector2i]:
	if not world.mains or world.darkness < 0.05 or world.floors.now != 0:
		return []
	_lamps_t -= get_process_delta_time()
	if _lamps_t <= 0.0:
		_lamps_t = 0.6
		_lamps.clear()
		var c := world.cell_of(player.position)
		for dy in range(-22, 23):
			for dx in range(-22, 23):
				var at := c + Vector2i(dx, dy)
				if world.tile_at(at) == "l" and (world.plan == null or Streets.corner(at, world.plan.dense_at(world.sector_key(at)) > 0) < 0):
					_lamps.append(c + Vector2i(dx, dy))
		_lamps.sort_custom(func(p: Vector2i, q: Vector2i) -> bool: return (p - c).length_squared() < (q - c).length_squared())
	return _lamps


## 인도의 턱: 차도와 맞닿은 쪽에 밝은 경계석을 놓아요.
func _draw_curb(x: int, y: int, pts: PackedVector2Array) -> void:
	for i in 4:
		var dir: Vector2i = [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)][i]
		if world.is_sidewalk(x + dir.x, y + dir.y) or world.tile_at(Vector2i(x, y) + dir) != "." or world.roof_of(Vector2i(x, y) + dir) > 0:
			continue
		var p := pts[i]
		var q := pts[(i + 1) % 4]
		var into := (pts[(i + 3) % 4] - p) * 0.09
		_m.poly(PackedVector2Array([p, q, q + into, p + into]), Color(String(street_look(Vector2i(x, y)).get("curb", "d3d2cc"))) * Color(0.76, 0.73, 0.66))
		if i == 1 or i == 2:
			_m.line(p, q, Color(0, 0, 0, 0.38), 2.0)      # 턱의 그늘


## 벽 밑의 어스름: 건물과 맞닿은 땅은 하늘이 덜 보여서 조금 어두워요. 해가 만드는 그림자는 sunshine.gd가 따로 얹어요
func _draw_shadow(x: int, y: int, pts: PackedVector2Array) -> void:
	for i in 4:
		var dir: Vector2i = [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)][i]
		var tall := world.roof_of(Vector2i(x, y) + dir)
		if tall <= 0 or tall >= 200:
			continue
		var a := pts[i]
		var b := pts[(i + 1) % 4]
		var into := (pts[(i + 3) % 4] - a) * 0.8
		var dark := Color(0.02, 0.025, 0.05, 0.4)
		var none := Color(dark, 0.0)
		_m.poly_c(PackedVector2Array([a, b, b + into, a + into]), PackedColorArray([dark, dark, none, none]))


## 길바닥의 무늬: 인도 이음매, 중앙선, 횡단보도, 쓰레기, 오래된 핏자국 (칸 좌표로 정해져서 늘 같은 자리예요)
func _draw_street(x: int, y: int, pts: PackedVector2Array, paved: bool, h: int) -> void:
	if paved and Art.ready():
		if h % 41 == 0:
			_m.sprite(Art.at("weed%d" % (h % 3)), pts[0].lerp(pts[1], 0.4).round(), Color(0.9, 0.9, 0.9))
	elif paved:
		_m.line(pts[0], pts[1], Color(0, 0, 0, 0.2), 1.0)
		_m.line(pts[0], pts[3], Color(0, 0, 0, 0.2), 1.0)
		if h % 6 == 0:
			# 틈으로 올라온 잡초
			var c := pts[0].lerp(pts[1], 0.4)
			_m.line(c, c + Vector2(-3, -6), Color("4d5a33"), 1.5)
			_m.line(c, c + Vector2(2, -7), Color("44522d"), 1.5)
	else:
		var worn := 1.0 - 0.85 * _seen_growth          # 해가 갈수록 칠이 벗겨져요
		var white := Color(0.95, 0.95, 0.93, (0.74 + float(h & 7) * 0.02) * worn)
		var amber := Color(0.95, 0.74, 0.22, (0.76 + float(h & 7) * 0.02) * worn)
		match world.paving_at(x, y):
			Sector.YELLOW_Y, Sector.YELLOW_Y0:
				var u := x + (0.5 if world.paving_at(x, y) == Sector.YELLOW_Y else 0.0)
				for k: float in [-0.06, 0.06]:
					_m.line(_iso_t(u + k, y), _iso_t(u + k, y + 1), amber, 1.6)
			Sector.YELLOW_X, Sector.YELLOW_X0:
				var v := y + (0.5 if world.paving_at(x, y) == Sector.YELLOW_X else 0.0)
				for k: float in [-0.06, 0.06]:
					_m.line(_iso_t(x, v + k), _iso_t(x + 1, v + k), amber, 1.6)
			Sector.DASH_Y:
				if y % 3 != 0:
					_m.line(_iso_t(x + 0.5, y), _iso_t(x + 0.5, y + 1), white, 1.7)
			Sector.DASH_X:
				if x % 3 != 0:
					_m.line(_iso_t(x, y + 0.5), _iso_t(x + 1, y + 0.5), white, 1.7)
			Sector.ZEBRA_Y:
				for k: float in [0.06, 0.56]:
					_m.poly(PackedVector2Array([_iso_t(x + k, y + 0.06), _iso_t(x + k + 0.26, y + 0.06), _iso_t(x + k + 0.26, y + 0.94), _iso_t(x + k, y + 0.94)]), white)
			Sector.ZEBRA_X:
				for k: float in [0.06, 0.56]:
					_m.poly(PackedVector2Array([_iso_t(x + 0.06, y + k), _iso_t(x + 0.94, y + k), _iso_t(x + 0.94, y + k + 0.26), _iso_t(x + 0.06, y + k + 0.26)]), white)
			Sector.STALL:
				if x & 1 == 0:
					_m.line(_iso_t(x, y), _iso_t(x, y + 1), white, 1.5)
				if world.paving_at(x + 1, y) != Sector.STALL:
					_m.line(_iso_t(x + 1, y), _iso_t(x + 1, y + 1), white, 1.5)
		if y & 63 == 50 and (x & 63) > 4 and (x & 63) < 61 and x % 6 < 3 and world.plan != null and world.plan.places.get(Vector2i(x >> 6, y >> 6), "") == "airport":
			_m.line(_iso_t(x, y + 0.5), _iso_t(x + 1, y + 0.5), white, 6.0)   # 활주로
	if _alp == null:
		_m.marks.append(Vector3i(x, y, int(paved) + (2 if world.is_settlement(Vector2i(x, y)) or world.is_my_zone(Vector2i(x, y)) else 0)))
	if h % 131 == 0:
		_blood(_iso_t(x + 0.5, y + 0.5), 8.0 + float(h % 9), h & 1023, 0.4)
	elif h % 37 == 0:
		# 바람에 날려 온 종이와 낙엽
		var c := _iso_t(x + 0.35 + float(h % 4) * 0.1, y + 0.5)
		var tilt := Vector2(5, 2) if h & 64 else Vector2(5, -2)
		_m.poly(PackedVector2Array([c, c + tilt, c + tilt + Vector2(-3, 3), c + Vector2(-3, 3)]), Color("8a8676") if h & 32 else Color("6a5232"))


## 내가 앞 모퉁이가 main인 큰 것의 뒤에 있는지. 여러 칸짜리도 통째로 비치게, 칸이 아니라 모퉁이로 셈해요
func _behind(main: Vector2i) -> bool:
	if player.lift > 0.3 or world.floors.now > 0:
		return false
	var here := world.cell_of(player.position)
	return here.x <= main.x and here.y <= main.y


## 큰 기계의 밝기. 앞쪽 칸이 하나라도 보이면 통째로 보여요. 한 화면에 한 번만 셈해요
var _mach_lit := {}                # 앞 모퉁이 칸 → [몇 번째 화면인지, 밝기]
func _mach_light(main: Vector2i, size: Vector2i, id := "") -> float:
	var frame := Engine.get_process_frames()
	var was: Array = _mach_lit.get(main, [])
	if not was.is_empty() and was[0] == frame:
		return was[1]
	if _mach_lit.size() > 600:
		_mach_lit.clear()
	var lit := midway.spin(main) if midway != null else 0.0
	var inside := rooms.has(main)
	for i in size.x + size.y:
		var south := i < size.x
		var c := main - (Vector2i(i, 0) if south else Vector2i(0, i - size.x))
		if inside:
			lit = maxf(lit, rooms.light(c))
		elif _see_all() or sight.cell_seen(c) or sight.cell_seen(c + (Vector2i.DOWN if south else Vector2i.RIGHT)):
			lit = 1.0
			break
	if not inside and lit < 1.0:
		lit = maxf(lit, (0.88 if id.begins_with("mk") else 0.5) - 0.3 * _dusk())      # 랜드마크는 집들 너머로도 우뚝 보여요
	_mach_lit[main] = [frame, lit]
	return lit


## 가구와 남긴 것 한 칸. 큰 기계가 나를 가리면 통째로 비쳐 보여요 (plants.gd)
func _draw_mach(cell: Vector2i, t: String, sec: Sector, body: Vector2, veil: bool) -> void:
	var one: Dictionary = (sec.things if t == "J" else world.furniture).get(cell, {})
	var main := cell
	var id := ""
	if t == "J":
		main = world.thing_root(cell)
		var whole := world.thing_at(main) if main != cell else one
		id = whole.get("m", "")
		if id != "":
			one = whole
	elif not one.is_empty():
		main = Plants.root(cell, one)
		one = world.furniture.get(main, {})
		id = one.get("type", "") if Plants.is_machine(one.get("type", "")) else ""
	if id != "" and Plants.has(id):
		var seen := 0.4 if int(Plants.box(id)[2]) > 50 and _behind(main) and Plants.hides(self, main, id, int(one["rot"]), body) else 1.0
		_put_prop(cell, t, seen, _mach_light(main, Plants.span(id, int(one["rot"])), id))
		if id == "flare" and cell == main:
			Plants.draw_flame(self, main, _time)
		elif cell == main and Lanterns.KINDS.has(id):
			Lanterns.shine(self, main, id, int(one["rot"]))
		return
	var up := _high_of(one) if t == "J" and veil and absf(_iso_t(cell.x + 0.5, cell.y + 0.5).x - body.x) < 50.0 else 0.0
	_put_prop(cell, t, (0.75 if player.working() and cell == player.notch[0] else 0.35) if up > 0.0 and _covers(cell, up, body) else 1.0)


## 남긴 것이 뒤에 선 사람을 가릴 만큼 높으면 그 높이
static func _high_of(t: Dictionary) -> float:
	if t.is_empty() or t["id"] == "part":
		return 0.0
	return float(t.get("up", Traces.THINGS[t["id"]].get("up", 0.0)))


func _covers(cell: Vector2i, h: float, point: Vector2) -> bool:
	var c := _iso_t(cell.x + 0.5, cell.y + 0.5)
	if absf(point.x - c.x) > WorldMap.ISO_W * 0.5 + 12.0:
		return false
	return point.y > c.y - h - 24.0 and point.y < c.y + 24.0


## 새 그림으로 건물 한 칸. 벽 무늬는 층마다 한 장이고 무채색이라 건물 색을 곱해요.
func _block_art(cell: Vector2i, b: Dictionary, floors: int, h: float, alpha: float, wall: Color, top: Color, skin: String, t: String, pitched: bool) -> void:
	var x := cell.x
	var y := cell.y
	var key := world.block_key(cell)
	var type: String = b.get("type", "")
	if type == "carrier":
		Harbor.block(self, cell, h, alpha, t)
		return
	var mix := Region._hash(int(b.get("x", x >> 2)), int(b.get("y", y >> 2)))
	var mat: String = b.get("face", Art.facade(type, mix)) if type != "" else "plant"
	if b.is_empty():
		wall = Color("8a919c")
		top = Color("6d747f")
	# 벽 그림에 이미 색이 있어서, 비늘판과 철판만 건물 색을 곱하고 나머지는 밝기만 조금 달리해요.
	if mat == "siding":
		wall = _faded(wall, 0.1, 1.08)
	elif Themes.TINTS.has(mat):
		wall = Color(b["paint"]) if b.has("paint") else _tint_of(mat, mix)
	elif mat == "metal":
		wall = Color.WHITE.lerp(wall, 0.45)
	else:
		wall = Color(1.0, 0.99 - float(mix >> 3 & 3) * 0.01, 0.98 - float(mix >> 5 & 3) * 0.015).darkened(float(mix >> 7 & 3) * 0.03)
	if b.has("ash"):
		top = top.lerp(Color("14110f"), 0.94 * Ashes.burn(b, x, y))
	if not pitched and not b.has("ash"):
		top = _faded(top, 0.4, 1.0).lerp(Color("a9acae"), 0.55)
	var is_door := t == "d" or t == "o"
	var west := _iso_t(x, y + 1)
	var south := _iso_t(x + 1, y + 1)
	for right: bool in [false, true]:
		if right:
			_m.right_from = _m.cols.size()
		var beside := cell + (Vector2i(1, 0) if right else Vector2i(0, 1))
		if world.block_key(beside) == key:
			continue
		# 맞붙은 이웃 건물에 가려진 층은 그리지 않아요. 이웃이 낮게 잘려 있으면 다 그려요.
		var near := world.building_at(beside)
		var hidden := 0
		if near >= 0 and near != _open and near != world.floors.bid and not _cut.has(near) and not world.buildings[near]["type"] in PITCHED and not world.buildings[near].get("pit", false):
			hidden = world.roof_of(beside)
		var slope := -0.5 if right else 0.5
		var foot := south if right else west       # 이 면의 왼쪽 끝
		var hash_c := Region._hash(y, x) if right else Region._hash(x, y)
		var tint := Color(wall.darkened(0.32) if right else wall.darkened(0.03), alpha)
		var span: int = b.get("h" if right else "w", 9)
		var at: int = (int(b.get("y", 0)) + span - 1 - y) if right else (x - int(b.get("x", 0)))     # 면의 왼쪽 끝에서 몇 번째 칸인지
		for k in floors:
			if k < hidden:
				continue
			var z := WorldMap.height_of(k)
			if z + 30.0 > h:
				break
			var hue := tint
			var st := _glass(cell, x + (3 if right else 0) + k * 7, y + k * 5, k)
			if k == 0 and not world.panes.is_empty():
				st = [st, 4, 4, 5][Panes.state(world, Vector3i(x, y, 3 if right else 1))]
			var bare := k == 0 and not world.panes.is_empty() and Panes.state(world, Vector3i(x, y, 3 if right else 1)) == Panes.CLEAR
			if b.has("ash"):
				st = 4 if hash_c % 5 else 5        # 유리는 다 터졌어요
			elif type == "hovel" and st < 4:
				st = 4 + hash_c % 2               # 깨졌거나 널빤지로 막았거나 (lab.gd)
			var e := Art.at("fac_%s_%s_%d_%d" % [mat, "g" if k == 0 else "u", st, (at + k if mat == "siding" else (at if mat == "palace" else hash_c + k)) & 1])
			var tall := minf(WorldMap.height_of(k + 1), h) - z
			_m.face(e, foot, slope, 0.0, z, hue, 0.0, 1.0, minf(tall, e[2].y))
			var park := midway.level(cell) if midway != null else 0
			if st == 3 and (_seen_night > 0.0 or park > 0) and not (mat == "palace" and at & 1) and (park > 0 or k == 0 and _my_wall(cell) or world.power_at(cell)):
				_glare = park / 4.0
				_shine(e, "%s_%s" % [mat, "g" if k == 0 else "u"], foot, slope, z, tall, alpha, hash_c + k)
			if bare:
				_gape("%s_g" % mat, e[2], foot, slope, tall, tint)
			if b.has("ash"):
				var soot := Art.at("soot%d" % ((hash_c + k) % 3))
				var burnt := Ashes.burn(b, x, y)
				_m.face(soot, foot, slope, 0.0, z, Color(1, 1, 1, alpha * clampf(burnt * 1.15, 0.0, 1.0)), 0.0, 1.0, minf(tall, soot[2].y))
				if burnt > 0.55:
					_m.face(soot, foot, slope, 0.0, z, Color(1, 1, 1, alpha * (burnt - 0.4)), 0.0, 1.0, minf(tall, soot[2].y))
			if tall >= e[2].y - 1.0:
				_storey_art(b, type, mat, right, foot, slope, z, k, at, span, mix, is_door, t == "d", floors, hue)
		if not b.is_empty() and not b.has("ash") and (Signage.crowded(type) or Signage.shared(b, floors)) and Signage.ready():
			Signage.draw(self, b, right, foot, slope, at, span, floors, WorldMap.height_of(hidden) if hidden > 0 else 0.0, h, tint)
		if b.has("face") and not b.has("ash"):
			_dress_wall(b, mat, right, foot, slope, h, at, span, mix, floors, tint, pitched, world.roof_of(beside))
		if not b.is_empty():
			_ivy(cell, right, foot, slope, h, mix, alpha)
		# 처마 밑의 옅은 그늘
		if h > 50.0:
			var rise := Vector2(32, 32.0 * slope)
			var eave := foot - Vector2(0, h)
			_m.poly_c(PackedVector2Array([eave, eave + rise, eave + rise + Vector2(0, 7), eave + Vector2(0, 7)]),
				PackedColorArray([Color(0, 0, 0, 0.26 * alpha), Color(0, 0, 0, 0.26 * alpha), Color(0, 0, 0, 0), Color(0, 0, 0, 0)]))
	_m.roof_from = _m.cols.size()
	var mix_c := Region._hash(x * 7, y * 11)
	var up := Vector2(0, -h)
	var pts := PackedVector2Array([_iso_t(x, y) + up, _iso_t(x + 1, y) + up, south + up, west + up])
	if pitched:
		_pitch_art(cell, b, h, top, wall)
		return
	# 도시마다 지붕의 무늬와 색도 달라요 (streets.gd)
	var cover := Streets.roof(street_look(cell), Region._hash(int(b.get("x", x >> 3)), int(b.get("y", y >> 3))) >> 2)
	if not cover.is_empty():
		top = Color(String(cover[1])) if world.season != 3 else Color(String(cover[1])).lerp(Color("eef3f8"), 0.55 + 0.4 * _snowed)
	if not cover.is_empty() and cover[0] != "roof" and world.season != 3:
		_m.tiled(Art.at(cover[0]), pts, Vector2(256 + ((x & 7) - (y & 7)) * 32, ((x & 7) + (y & 7)) * 16), Color(top, alpha))
		top = top.darkened(0.42)
	else:
		_m.tiled(Art.at("roof"), pts, Vector2(128 + ((x & 3) - (y & 3)) * 32, ((x & 3) + (y & 3)) * 16), Color(top, alpha))
	var moss := clampf((_fertile(x, y) + _seen_growth - 1.15) * 1.6, 0.0, 0.8)
	if moss > 0.04:
		_m.tiled(Art.at("grass"), pts, Vector2(256 + ((x & 7) - (y & 7)) * 32, ((x & 7) + (y & 7)) * 16), Color(0.85, 0.88, 0.7, moss * alpha))
	# 지붕을 두른 낮은 담: 뒤쪽은 안쪽 면이 보이고, 앞쪽은 바깥 면과 밝은 윗면이 보여요.
	var rim := 6.0 if h > 50.0 else 2.0
	var cap := top.lightened(0.3)
	for i: int in [0, 3, 1, 2]:
		var dir: Vector2i = [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)][i]
		if world.block_key(cell + dir) == key:
			continue
		var p := pts[i]
		var q := pts[(i + 1) % 4]
		var lift := Vector2(0, -rim)
		var shade: float = [0.12, 0.36, 0.08, 0.34][i]
		_m.poly(PackedVector2Array([p + lift, q + lift, q, p]), Color(cap.darkened(shade), alpha))
		_m.line(p + lift, q + lift, Color(cap, alpha), 2.0)
		if i == 0 or i == 3:
			if is_door and floors == 1:
				# 뒤쪽 벽의 문은 안 보이니까 지붕 끝에 작은 차양으로 알려 줘요.
				_m.line(p.lerp(q, 0.25) + lift, p.lerp(q, 0.75) + lift, Color(Color("e0a63a"), alpha), 3.0)
	if not b.is_empty() and floors == int(b["roof"]) and Buildings.stair_up(b, floors - 1) == cell:
		_draw_hatch(cell, h, wall, alpha)
		if floors >= 6 and mat != "danji" and mix % 3 != 0:
			_prop_art("s_tank/0", _iso_t(x + 0.5, y + 0.5) + up - Vector2(0, 34), Color(1, 1, 1, alpha), Color.WHITE, 1.0, false)
	elif h > 50.0 and mix_c % 19 == 0 and type != "castle" and not world.loot.has(Vector3i(x, y, floors)):
		_prop_art("s_%s/0" % ["vent", "hvac", "vent", "duct"][mix_c / 19 % 4], _iso_t(x + 0.5, y + 0.5) + up, Color(1, 1, 1, alpha))


## 벽의 생김새에 어울리는 문
static func door_art(mat: String) -> String:
	if mat in ["siding", "victorian", "clapboard", "creole", "hanok", "gable", "western", "timber", "log", "brownstone"]:
		return "home"
	return "steel" if mat in ["metal", "plant", "military"] else "glass"


## 바깥벽 한 층에 붙는 것: 문, 간판, 차양, 비상계단, 실외기
func _storey_art(b: Dictionary, type: String, mat: String, right: bool, foot: Vector2, slope: float, z: float, k: int,
		at: int, span: int, mix: int, is_door: bool, closed: bool, floors: int, tint: Color) -> void:
	if b.is_empty():
		return
	var lit := Color(1, 1, 1, tint.a).darkened(0.22 if right else 0.0)
	if k > 0:
		if (mat.begins_with("brick") or mat == "brownstone" or mat == "loft") and type.begins_with("apt") and at % 5 == 2:
			_m.face(Art.at("escape"), foot, slope, 0.0, z, lit)
		elif (mat == "villa" or mat == "concrete" or mat == "mixed") and (at * 3 + k * 5 + mix) % 7 == 0:
			_m.face(Art.at("aircon"), foot, slope, 18.0, z + 1.0, lit)
	elif is_door:
		if not closed and door_art(mat) == "steel":
			Tremor.part(_m, foot, slope, 6.0, 0.0, 1.0, lit)
		else:
			_m.face(Art.at("door_" + door_art(mat) + ("" if closed else "_open")), foot, slope, 6.0, 0.0, lit)
	if Signage.crowded(type) and Signage.ready():
		return                                # 상가의 간판은 저마다 아무 데나 달려요 (signage.gd)
	# 간판: 세 칸짜리라서 칸마다 3분의 1씩 그려요.
	var many_shops := type == "mall"        # 가게가 여럿인 건물은 네 칸마다 하나씩 달아요
	var kind := _sign_kind(b, mix, at / 4, k)
	if b.has("th") and Themes.SIGN.has(b["th"]) and Themes.GROUP.get(type, "") == "shop" and not type in ["laundromat", "barber", "drugstore", "herbshop"] and (mix / 3 + at / 4 * 5 + k * 7) % 10 < 7 and Art.signs(Themes.SIGN[b["th"]]) > 0:
		kind = Themes.SIGN[b["th"]]
	var many := Art.signs(kind)
	if many == 0:
		return
	var glow := Color(1, 1, 1, tint.a).darkened(0.12 if right else 0.0)
	var hot := Streets.neon(self, String(b.get("th", "")), mix + at / 4 * 3 + k * 5, world.power_at(Vector2i(int(b["x"]) + int(b["w"]) / 2, int(b["y"]) + int(b["h"]) / 2)))
	glow = Color(glow.r * hot, glow.g * hot, glow.b * hot, tint.a)
	var which := mix % many
	var part := -1
	if many_shops and at / 4 * 4 + 3 <= span:
		part = at % 4
		which = (mix + at / 4 + k + (1 if right else 0)) % many
	elif not many_shops:
		part = at - (span - 3) / 2
	if span >= 3 and part >= 0 and part < 3:
		if k == 0:
			_m.face(Art.at("sign_%s_%d" % [kind, which]), foot, slope, 0.0, 49.0 if Art.BANDED.has(mat) else 53.0, glow, part / 3.0, (part + 1) / 3.0)
		elif many_shops and k < mini(floors, 6):
			# 상가는 위층 가게들도 창 아래에 간판을 달아요.
			_m.face(Art.at("sign_%s_%d" % [kind, which]), foot, slope, 0.0, z + 5.0, glow, part / 3.0, (part + 1) / 3.0)
		elif k == floors - 1 and floors >= 3 and type in CROWNED:
			_m.face(Art.at("sign_%s_%d" % [kind, which]), foot, slope, 0.0, z + 38.0, glow, part / 3.0, (part + 1) / 3.0)
	if k >= 1 and not right and at == 0 and floors >= 2 and not type.begins_with("apt") and (k == 1 or (many_shops and k < mini(floors, 5))):
		# 벽에서 튀어나온 세로 간판
		_m.face(Art.at("blade_%s_%d" % [kind, which]), foot + Vector2(-11, 7.5), -0.5, 0.0, z + (0.0 if many_shops else 8.0), Color(hot, hot, hot, tint.a))


static func _tint_of(mat: String, mix: int) -> Color:
	var all: Array = Themes.TINTS[mat]
	return Color(all[(mix >> 6) % all.size()])


## 벽 밖으로 나온 것들: 층마다의 기와 처마, 지붕 위로 솟은 앞면, 벽을 덮은 큰 화면
func _dress_wall(b: Dictionary, mat: String, right: bool, foot: Vector2, slope: float, h: float, at: int, span: int, mix: int, floors: int, tint: Color, pitched: bool, next_door := 0) -> void:
	var rise := Vector2(32, 32.0 * slope)
	if not b.is_empty():
		var mid := Vector2i(int(b["x"]) + int(b["w"]) / 2, int(b["y"]) + int(b["h"]) / 2)
		Grime.wall(_m, mat, right, foot, slope, h, at, span, mix, tint, world.is_settlement(mid) or world.is_my_zone(mid))
	if Themes.EAVES.has(mat) and not pitched:
		var col := Color(Color(Themes.EAVES[mat]).darkened(0.24 if right else 0.0), tint.a)
		var out := Vector2(13, 6.5) if right else Vector2(-13, 6.5)
		var tex := Art.at("tiles" if Art.has("tiles") else "shingle")
		for k in range(1, floors + 1):
			if k < floors and k > 1 and mat == "hanok" or k <= next_door:
				continue              # 옆집이 맞붙은 층에는 처마가 나올 자리가 없어요
			var z := h if k == floors else WorldMap.height_of(k)
			var a := foot - Vector2(0, z + (5.0 if k == floors else 1.0))
			var low := out + Vector2(0, 9)
			var u := Vector2((at & 1) * 32, 0)
			_m.quad(tex, PackedVector2Array([a, a + rise, a + rise + low, a + low]), PackedVector2Array([u, u + Vector2(32, 0), u + Vector2(32, 20), u + Vector2(0, 20)]), col)
			_m.line(a + low, a + rise + low, col.lightened(0.3) if mat != "chinared" else Color(Color("e0b040").darkened(0.2 if right else 0.0), tint.a), 2.0)
	if Themes.CROWN.has(mat) and not pitched and span >= 3 and Art.has("crown_" + String(Themes.CROWN[mat])):
		var i := at - (span & 1)
		if i >= 0:
			_m.face(Art.at("crown_" + String(Themes.CROWN[mat])), foot, slope, 0.0, h, tint, (i & 1) * 0.5, (i & 1) * 0.5 + 0.5)
	if b.has("scr") and floors >= 6 and span >= 7:
		var i := at - (span - 3) / 2
		var id := Signage.screen(b, right)
		if i >= 0 and i < 3 and Art.has("screen_%d_a" % id):
			# 도시에 전기가 있으면 밤에도 환해요
			var on := 1.0 + 3.6 * _seen_night if world.mains else 0.62
			var glow := Color(on, on, on, tint.a)
			for part in 2:
				var k := 2 + part
				_m.face(Art.at("screen_%d_%s" % [id, "ab"[part]]), foot, slope, 0.0, WorldMap.height_of(k), glow, i / 3.0, (i + 1) / 3.0, WorldMap.height_of(k + 1) - WorldMap.height_of(k))


## 도시 어귀의 큰 간판에 도시 이름을 얹어요 (plants.gd의 draw)
func welcome(cell: Vector2i, town: int, col: Color) -> void:
	if Art.has("welcome_%d" % town):
		_m.face(Art.at("welcome_%d" % town), _iso_t(cell.x, cell.y + 0.62), 0.5, 0.0, 24.0, col)


## 꼭대기 층에도 큰 간판을 다는 건물
const CROWNED: Array[String] = ["hotel", "motel", "hospital", "department", "unimain", "uniward", "unicancer", "unier", "unibirth"]
const STREET_SHOPS: Array[String] = ["convenience", "cafe", "restaurant", "shop", "clinic"]


## 이 자리에 다는 간판의 종류. 상가는 땅 층에 작은 가게들이 늘어서고, 위층은 층마다 가게가 하나예요.
func _sign_kind(b: Dictionary, mix: int, slot: int, k: int) -> String:
	var type: String = b["type"]
	if type == "terminal" and not world.plan.places.get(Vector2i(int(b["x"]) >> 6, int(b["y"]) >> 6), "").begins_with("air"):
		return ""                                     # 기차역과 여객선 터미널에는 공항 간판을 안 달아요
	if type != "mall":
		return type
	return STREET_SHOPS[(mix / 7 + slot * 3) % STREET_SHOPS.size()] if k == 0 else Buildings.tenant(b, k)


## 기와를 얹은 뾰족지붕과 그 옆의 세모난 벽
func _pitch_art(cell: Vector2i, b: Dictionary, h: float, top: Color, wall: Color) -> void:
	var x := cell.x
	var y := cell.y
	var across_y: bool = b["w"] >= b["h"]
	var pts := PackedVector2Array()
	for c: Vector2i in [Vector2i(x, y), Vector2i(x + 1, y), Vector2i(x + 1, y + 1), Vector2i(x, y + 1)]:
		pts.append(_iso_t(c.x, c.y) - Vector2(0, h + _pitch_at(b, c.x, c.y)))
	var south: bool = y == b["y"] + b["h"] - 1
	var east: bool = x == b["x"] + b["w"] - 1
	var foot := Vector2(0, -h)
	var e := Art.at("boards")
	if Themes.GABLE.has(b.get("face", "")):
		wall = Color(Themes.GABLE[b["face"]])
	if across_y and east:
		var lo := [_iso_t(x + 1, y + 1) + foot, _iso_t(x + 1, y) + foot]
		_m.quad(e, PackedVector2Array([pts[2], pts[1], lo[1], lo[0]]), PackedVector2Array([Vector2(0, 0), Vector2(32, 0), Vector2(32, minf(64, _pitch_at(b, x + 1, y))), Vector2(0, minf(64, _pitch_at(b, x + 1, y + 1)))]), wall.darkened(0.3))
	elif not across_y and south:
		var lo := [_iso_t(x, y + 1) + foot, _iso_t(x + 1, y + 1) + foot]
		_m.quad(e, PackedVector2Array([pts[3], pts[2], lo[1], lo[0]]), PackedVector2Array([Vector2(0, 0), Vector2(32, 0), Vector2(32, minf(64, _pitch_at(b, x + 1, y + 1))), Vector2(0, minf(64, _pitch_at(b, x, y + 1)))]), wall.darkened(0.06))
	var far: float = _pitch_at(b, x, y + 1) - _pitch_at(b, x, y) if across_y else _pitch_at(b, x + 1, y) - _pitch_at(b, x, y)
	# 해는 왼쪽 뒤에서 비쳐요: 그쪽으로 기운 면이 밝아요.
	var col := top.darkened(0.22) if far < 0.0 else top.lightened(0.1)
	var o := Vector2((x & 1) * 32, (y & 1) * 32)
	var u := PackedVector2Array([o, o + Vector2(32, 0), o + Vector2(32, 32), o + Vector2(0, 32)])
	if not across_y:
		o = Vector2(o.y, o.x)
		u = PackedVector2Array([o, o + Vector2(0, 32), o + Vector2(32, 32), o + Vector2(32, 0)])
	_m.quad(Art.at("tiles" if b.get("face", "") in ["hanok", "chinabrick"] and Art.has("tiles") else "shingle"), pts, u, col)
	var moss := clampf((_fertile(x, y) + _seen_growth - 1.1) * 1.4, 0.0, 0.75)
	if moss > 0.04:
		_m.tiled(Art.at("grass"), pts, Vector2(256 + ((x & 7) - (y & 7)) * 32, ((x & 7) + (y & 7)) * 16), Color(0.7, 0.8, 0.55, moss))
	if b.has("ash") and Ashes.burn(b, x, y) > 0.78:
		# 지붕이 타서 뚫린 데: 시커먼 구멍 위로 숯이 된 서까래만
		_m.poly(pts, Color("0b0908"))
		for i in 3:
			var u0 := (i + 0.5) / 3.0
			_m.line(pts[0].lerp(pts[1], u0) if across_y else pts[0].lerp(pts[3], u0), pts[3].lerp(pts[2], u0) if across_y else pts[1].lerp(pts[2], u0), Color("2c2623"), 3.0)
	if south:
		_m.line(pts[3], pts[2], top.darkened(0.55), 3.0)
	if east:
		_m.line(pts[2], pts[1], top.darkened(0.55), 3.0)
	var ridge: float = maxf(_pitch_at(b, x, y), _pitch_at(b, x + 1, y + 1))
	if ridge >= (b["h"] if across_y else b["w"]) * 5.5 - 0.1:
		var hi := pts[0] if _pitch_at(b, x, y) >= ridge else pts[2]
		var other := (pts[1] if across_y else pts[3]) if hi == pts[0] else (pts[3] if across_y else pts[1])
		_m.line(hi, other, top.lightened(0.18), 2.0)


static func _faded(c: Color, k: float, bright: float) -> Color:
	var g := c.get_luminance()
	return Color(lerpf(c.r, g, k) * bright, lerpf(c.g, g, k) * bright, lerpf(c.b, g, k) * bright)


## 가구나 시설 그림 하나 (그림자, 제 색, 칠한 곳 순서). at = 칸의 한가운데
func _prop_art(id: String, at: Vector2, col := Color.WHITE, coat := Color.WHITE, k := 1.0, shadow := true) -> void:
	if shadow and Art.has(id + "s"):
		_m.sprite(Art.at(id + "s"), at, Color(0, 0, 0, col.a), k)
	if Art.has(id):
		_m.sprite(Art.at(id), at, col, k)
	if Art.has(id + "p"):
		_m.sprite(Art.at(id + "p"), at, Color(coat, col.a), k)


func _my_wall(cell: Vector2i) -> bool:
	return world.is_my_zone(cell) or world.is_my_zone(cell + Vector2i.LEFT) or world.is_my_zone(cell + Vector2i.UP)


## 창문의 모습: 0 어두움, 1 블라인드, 2 커튼, 3 불빛, 4 깨짐, 5 판자로 막음
func _glass(cell: Vector2i, x: int, y: int, row: int) -> int:
	var h := Region._hash(x * 3 + row, y * 5 - row) % 100
	if row == 0 and h > 3 and _my_wall(cell):
		return 3      # 내 집 창문에는 불이 켜져 있어요
	if h < 34 and h % 3 != 0 and (_floodlit(cell) or world.power_at(cell)):
		return 3      # 아직 사람이 있거나, 켜 둔 채 떠난 집
	if h < 3:
		return 5
	if h < 5:
		return 4
	if h < 7:
		return 3
	return 1 if h < 26 else (2 if h < 42 else 0)


## 불 켜진 창문의 유리만 다시 밝게. 밤에는 화면 전체에 어두운 색이 곱해져서, 그만큼 1보다 큰 색으로 그려요.
var _glare := 0.0                 # 놀이동산의 조명을 받는 벽이면 그 세기. 벽 전체에 곱해질 만큼 창문에서는 미리 나눠 둬요

func _shine(e: Array, wall: String, foot: Vector2, slope: float, z: float, tall: float, alpha: float, salt: int) -> void:
	var warm: Color = [Color(4.0, 2.45, 0.95), Color(3.6, 2.3, 1.0), Color(3.3, 2.6, 1.9), Color(2.6, 1.65, 0.65)][salt & 3]
	var col := Color.WHITE.lerp(warm * (0.6 if wall.ends_with("_g") else 1.0), maxf(_seen_night, _glare))      # 1층은 가로등 빛도 받아요
	if _glare > 0.0:
		col = Color(col.r / (1.0 + 2.0 * _glare), col.g / (1.0 + 1.5 * _glare), col.b / (1.0 + 0.9 * _glare))
	col.a = alpha
	var size: Vector2 = e[2]
	for r: Array in Art.panes(wall):
		var low: float = size.y * (1.0 - float(r[3]))
		var high: float = minf(size.y * (1.0 - float(r[1])), tall)
		if high - low < 2.0:
			continue
		var a := foot + Vector2(size.x * float(r[0]), size.x * float(r[0]) * slope - z)
		var b := foot + Vector2(size.x * float(r[2]), size.x * float(r[2]) * slope - z)
		var u0: float = float(r[0]) * size.x
		var u1: float = float(r[2]) * size.x
		_m.quad(e, PackedVector2Array([a - Vector2(0, high), b - Vector2(0, high), b - Vector2(0, low), a - Vector2(0, low)]),
			PackedVector2Array([Vector2(u0, size.y - high), Vector2(u1, size.y - high), Vector2(u1, size.y - low), Vector2(u0, size.y - low)]), col)


## 유리를 다 걷어 낸 창: 창살까지 없는 뚫린 구멍. 안쪽 아래로 방바닥이 희미하게 보여요
func _gape(wall: String, size: Vector2, foot: Vector2, slope: float, tall: float, hue: Color) -> void:
	var l := 1.0
	var r := 0.0
	var high := 0.0
	var low := size.y
	for one: Array in Art.panes(wall):
		l = minf(l, one[0])
		r = maxf(r, one[2])
		low = minf(low, size.y * (1.0 - float(one[3])))
		high = maxf(high, minf(size.y * (1.0 - float(one[1])), tall))
	if r - l < 0.1 or high - low < 4.0:
		return
	var a := foot + Vector2(size.x * l, size.x * l * slope)
	var b := foot + Vector2(size.x * r, size.x * r * slope)
	var mid := lerpf(low, high, 0.42)
	var dark := Color(0.035, 0.04, 0.045, hue.a)
	var deep := Color(0.13, 0.11, 0.085, hue.a)
	_m.poly(PackedVector2Array([a - Vector2(0, high), b - Vector2(0, high), b - Vector2(0, mid), a - Vector2(0, mid)]), dark)
	_m.poly_c(PackedVector2Array([a - Vector2(0, mid), b - Vector2(0, mid), b - Vector2(0, low), a - Vector2(0, low)]), PackedColorArray([dark, dark, deep, deep]))
	_m.line(a - Vector2(0, low), b - Vector2(0, low), Color(hue.lightened(0.15), hue.a), 1.6)      # 창턱


## 건물 한 칸. floors = 그릴 층수, h = 그 높이. 뾰족지붕이면 그 위에 지붕이 얹혀요.
func _draw_block(cell: Vector2i, floors: int, h: float, alpha: float) -> void:
	var x := cell.x
	var y := cell.y
	var n := _iso_t(x, y)
	var e := _iso_t(x + 1, y)
	var s := _iso_t(x + 1, y + 1)
	var w := _iso_t(x, y + 1)
	var up := Vector2(0, -h)
	var key := world.block_key(cell)

	var top := Color("8a919c")
	var wall := top
	var skin := ""
	var bid := world.building_at(cell)
	var b: Dictionary = {}
	var pitched := false
	if bid >= 0:
		# 들어갈 수 있는 건물은 종류마다 색이 달라요.
		b = world.buildings[bid]
		var look: Dictionary = Buildings.TYPES[b["type"]]
		top = look["roof"]
		wall = look["wall"]
		skin = look.get("skin", "")
		pitched = (look.get("pitched", false) or b.get("pit", false)) and alpha > 0.99 and floors == int(b["roof"])
		# 같은 종류라도 집집마다 색이 조금씩 달라요.
		var mix := Region._hash(b["x"], b["y"])
		if skin == "siding":
			wall = SIDING[mix % SIDING.size()]
			top = ROOFING[(mix >> 4) % ROOFING.size()]
		if b.has("top") and (skin == "siding" or b.get("pit", false)):
			top = Color(b["top"]).darkened(0.05 * (mix % 3))
			if b.has("paint"):
				wall = Color(b["paint"])
		elif (skin == "siding" or b.get("pit", false)) and Themes.ROOF.has(b.get("face", "")):
			top = Color(Themes.ROOF[b["face"]])
		elif skin == "siding":
			pass
		elif skin != "danji":
			wall = wall.lightened(0.08 * float(mix % 3)) if mix & 8 else wall.darkened(0.06 * float(mix % 3))
	elif floors > 1:
		wall = Color("8a5f50")   # 굴뚝과 탱크
	if world.season == 3:
		top = top.lerp(Color("eef3f8"), 0.55 + 0.4 * _snowed)   # 겨울 지붕의 눈
	var edge := Color(top.darkened(0.65), alpha)
	var t := world.tile_at(cell) if world.floors.now == 0 or bid != world.floors.bid else "w"
	var is_door := t == "d" or t == "o"
	var south := world.block_key(cell + Vector2i(0, 1)) != key
	var east := world.block_key(cell + Vector2i(1, 0)) != key

	if Art.ready():
		_block_art(cell, b, floors, h, alpha, wall, top, skin, t, pitched)
		return
	# 왼쪽 아래를 향한 벽과 오른쪽 아래를 향한 벽
	for side in 2:
		if side == 1:
			_m.right_from = _m.cols.size()
		if not (south if side == 0 else east):
			continue
		var p0 := w if side == 0 else s
		var p1 := s if side == 0 else e
		var tone := wall.darkened(0.28 if side == 0 else 0.45)
		_draw_wall(p0, p1, h, tone, alpha, Region._hash(x, y) if side == 0 else Region._hash(y, x))
		var along := x if side == 0 else y
		if bid < 0:
			if side == 0 and floors == 1 and (x * 5 + y * 3) % 6 == 0:
				# 속이 찬 건물은 몇 칸에 하나씩 문 그림만 있어요.
				var d0 := w.lerp(s, 0.36)
				var d1 := w.lerp(s, 0.64)
				_m.poly(PackedVector2Array([d0 - Vector2(0, 30), d1 - Vector2(0, 30), d1, d0]), Color(Color("3a2c20"), alpha))
		else:
			for k in floors:
				_draw_storey_face(p0, p1, k, h, skin, tone, alpha, along - int(b["x"] if side == 0 else b["y"]), int(b["w"] if side == 0 else b["h"]), _lit(x + side * 3 + k * 7, y + k * 5, k), is_door, floors, b)
			if is_door:
				_draw_face_door(p0, p1, t == "d", alpha)
		_m.line(p0, p1, Color(0, 0, 0, 0.35 * alpha), 3.0)
	_m.roof_from = _m.cols.size()
	if pitched:
		_draw_pitch(cell, b, h, top, wall, south, east)
		return
	# 지붕
	top = top.darkened(0.1 + float(Region._hash(x, y) & 15) * 0.006)
	_m.poly(PackedVector2Array([n + up, e + up, s + up, w + up]), Color(top, alpha))
	if world.block_key(cell + Vector2i(0, -1)) != key:
		_m.line(n + up, e + up, edge, 2.0)
	if east:
		_m.line(e + up, s + up, edge, 2.0)
	if south:
		_m.line(s + up, w + up, edge, 2.0)
	if world.block_key(cell + Vector2i(-1, 0)) != key:
		_m.line(w + up, n + up, edge, 2.0)
	# 뒤쪽 벽에 난 문은 안 보이니까, 1층짜리는 지붕 가장자리에 차양을 달아 표시해요.
	if is_door and floors == 1:
		for dir: Vector2i in [Vector2i(0, -1), Vector2i(-1, 0)]:
			if world.block_key(cell + dir) != key:
				var p0 := n + up
				var p1 := (e if dir.y < 0 else w) + up
				_m.line(p0.lerp(p1, 0.2), p0.lerp(p1, 0.8), Color(Color("d9a441"), alpha), 4.0)
	if bid >= 0 and floors == int(b["roof"]) and Buildings.stair_up(b, floors - 1) == cell:
		_draw_hatch(cell, h, wall, alpha)
	# 지붕 위 환풍기 (상자가 없는 칸에 가끔)
	elif (x * 7 + y * 11) % 13 == 0 and not world.loot.has(Vector3i(x, y, floors)):
		var c := _iso_t(x + 0.5, y + 0.5) + up
		var vent := Color(top.darkened(0.3), alpha)
		_m.poly(PackedVector2Array([c + Vector2(-9, -6), c + Vector2(0, -10), c + Vector2(9, -6), c + Vector2(0, -2)]), Color(top.lightened(0.12), alpha))
		_m.poly(PackedVector2Array([c + Vector2(-9, -6), c + Vector2(0, -2), c + Vector2(0, 5), c + Vector2(-9, 1)]), vent)
		_m.poly(PackedVector2Array([c + Vector2(0, -2), c + Vector2(9, -6), c + Vector2(9, 1), c + Vector2(0, 5)]), Color(top.darkened(0.45), alpha))


## 집 바깥벽과 지붕의 색
const SIDING: Array[Color] = [Color("d6cdb8"), Color("b9c4c6"), Color("a9b59a"), Color("cbb58f"), Color("a7b3c4"), Color("c9a48c"), Color("dcdad2")]
const ROOFING: Array[Color] = [Color("5a4a42"), Color("4a4f57"), Color("6e4438"), Color("4f5a4a"), Color("3f3d40")]


## 바깥벽의 한 층: 창문과 벽 무늬. k = 0이 땅 층, at = 벽의 왼쪽 끝에서 몇 번째 칸인지, span = 벽의 길이
func _draw_storey_face(p0: Vector2, p1: Vector2, k: int, h: float, skin: String, tone: Color, alpha: float,
		at: int, span: int, lit: int, is_door: bool, floors: int, b: Dictionary) -> void:
	var z0 := WorldMap.height_of(k)
	var z1 := minf(WorldMap.height_of(k + 1), h)
	var tall := z1 - z0
	if tall < 30.0:
		return
	var glass := Color(Color("a88a4a") if lit == 1 else (Color("0d0e11") if lit == 3 else Color("262c33")), alpha)
	var frame := Color(tone.lightened(0.25), alpha)
	var corner := at == 0 or at == span - 1
	match skin:
		"brick":
			# 벽돌 줄눈과 흰 창대
			for i in 3:
				_pane(p0, p1, 0.0, 1.0, z0 + tall * (0.2 + 0.3 * i), z0 + tall * (0.2 + 0.3 * i) + 1.2, Color(tone.darkened(0.22), alpha))
			if k > 0:
				_pane(p0, p1, 0.0, 1.0, z0 - 1.5, z0 + 2.0, Color(tone.lightened(0.18), alpha))
			if corner or (k == 0 and is_door):
				return
			if at % 4 == 2 and k > 0:
				# 바깥 비상계단
				_pane(p0, p1, 0.05, 0.95, z0 + 2.0, z0 + 5.0, Color(Color("1f2226"), alpha))
				_pane(p0, p1, 0.05, 0.95, z0 + 17.0, z0 + 18.5, Color(Color("1f2226"), alpha))
				_pane(p0, p1, 0.1, 0.16, z0 + 2.0, z0 + 18.0, Color(Color("1f2226"), alpha))
				_pane(p0, p1, 0.84, 0.9, z0 + 2.0, z0 + 18.0, Color(Color("1f2226"), alpha))
			_pane(p0, p1, 0.24, 0.76, z0 + tall * 0.3, z0 + tall * 0.36, Color(Color("cfc6b4").darkened(0.25), alpha))
			_pane(p0, p1, 0.28, 0.72, z0 + tall * 0.36, z0 + tall * 0.8, glass)
			_pane(p0, p1, 0.28, 0.72, z0 + tall * 0.57, z0 + tall * 0.6, frame)
		"cement", "danji":
			var danji := skin == "danji"
			if k > 0 or danji:
				_pane(p0, p1, 0.0, 1.0, z0 - 1.0, z0 + (5.0 if danji else 3.0), Color(tone.lightened(0.14), alpha))   # 층마다 바닥 띠
			if not danji and (at * 5 + k * 3 + int(b["x"])) % 7 == 0:
				_pane(p0, p1, 0.3, 0.36, z0, z1, Color(tone.darkened(0.25), alpha))   # 빗물 자국
			if corner and danji:
				# 옆면의 색 띠
				_pane(p0, p1, 0.0, 1.0, z0, z1, Color(DANJI[(int(b["x"]) >> 6) % DANJI.size()].darkened(0.3 if p1.y > p0.y else 0.45), alpha))
				return
			if corner or (k == 0 and is_door):
				return
			if danji:
				# 베란다: 넓은 유리와 아래쪽 난간
				_pane(p0, p1, 0.04, 0.96, z0 + 8.0, z0 + tall * 0.86, glass)
				_pane(p0, p1, 0.04, 0.96, z0 + 8.0, z0 + tall * 0.34, Color(tone.lightened(0.3), alpha))
				_pane(p0, p1, 0.48, 0.52, z0 + tall * 0.34, z0 + tall * 0.86, frame)
			else:
				_pane(p0, p1, 0.2, 0.8, z0 + tall * 0.32, z0 + tall * 0.78, glass)
				_pane(p0, p1, 0.48, 0.52, z0 + tall * 0.32, z0 + tall * 0.78, frame)
				if (at * 3 + k * 5 + int(b["y"])) % 5 == 0:
					_pane(p0, p1, 0.56, 0.86, z0 + tall * 0.12, z0 + tall * 0.3, Color(Color("8f9496").darkened(0.2), alpha))   # 에어컨 실외기
		"glass":
			if is_door and k == 0:
				return
			_pane(p0, p1, 0.0, 1.0, z0 + tall * 0.24, z0 + tall * 0.84, glass if lit == 1 or lit == 3 else Color(Color("33475a").lerp(tone, 0.2), alpha))
			_pane(p0, p1, 0.0, 0.05, z0, z1, frame)
			_pane(p0, p1, 0.5, 0.53, z0 + tall * 0.24, z0 + tall * 0.84, frame)
		"siding":
			for i in 5:
				_pane(p0, p1, 0.0, 1.0, z0 + tall * 0.18 * (i + 1), z0 + tall * 0.18 * (i + 1) + 1.0, Color(tone.darkened(0.14), alpha))
			if corner or (k == 0 and is_door) or (at + k) % 2 == 0:
				return
			_pane(p0, p1, 0.2, 0.8, z0 + tall * 0.34, z0 + tall * 0.76, Color(Color("e6e2d6").darkened(0.25), alpha))
			_pane(p0, p1, 0.27, 0.73, z0 + tall * 0.38, z0 + tall * 0.72, glass)
			_pane(p0, p1, 0.48, 0.52, z0 + tall * 0.38, z0 + tall * 0.72, Color(Color("e6e2d6").darkened(0.25), alpha))
		"shopfront":
			if is_door and k == 0:
				return
			if k == 0:
				# 가게 앞: 큰 유리창과 줄무늬 차양
				_pane(p0, p1, 0.06, 0.94, 10.0, 44.0, glass)
				_pane(p0, p1, 0.0, 0.5, 48.0, 56.0, Color(AWNING[(int(b["x"]) + int(b["y"])) % AWNING.size()].darkened(0.25), alpha))
				_pane(p0, p1, 0.5, 1.0, 48.0, 56.0, Color(Color("d9d4c6").darkened(0.3), alpha))
			else:
				_pane(p0, p1, 0.2, 0.8, z0 + tall * 0.3, z0 + tall * 0.76, glass)
				_pane(p0, p1, 0.48, 0.52, z0 + tall * 0.3, z0 + tall * 0.76, frame)
		_:
			if is_door and k == 0:
				return
			_draw_window(p0 - Vector2(0, z0), p1 - Vector2(0, z0), tall, 0.3, 0.7, lit, alpha)
			return
	if lit == 2 and skin != "glass":
		# 널빤지로 막은 창
		var wood := Color(Color("6b5238"), alpha)
		_pane(p0, p1, 0.14, 0.86, z0 + tall * 0.42, z0 + tall * 0.5, wood)
		_pane(p0, p1, 0.16, 0.84, z0 + tall * 0.62, z0 + tall * 0.7, wood)


## 벽(p0~p1)에 붙은 네모. u = 벽을 따라 0~1, a~c = 땅에서의 높이 (픽셀)
func _pane(p0: Vector2, p1: Vector2, u0: float, u1: float, a: float, c: float, col: Color) -> void:
	var l := p0.lerp(p1, u0)
	var r := p0.lerp(p1, u1)
	var lo := Vector2(0, a)
	var hi := Vector2(0, c)
	_m.pts.append_array([l - hi, r - hi, r - lo, l - hi, r - lo, l - lo])
	_m.cols.append_array([col, col, col, col, col, col])


const DANJI: Array[Color] = [Color("4f7f9a"), Color("a8653f"), Color("5a8a5f"), Color("8a6a9a")]
const AWNING: Array[Color] = [Color("a23b3b"), Color("3b6a8a"), Color("4f7a4a"), Color("b07a2a")]


## 뾰족지붕의 높이: 긴 쪽을 따라 용마루가 지나가요. (px, py)는 칸 모서리
func _pitch_at(b: Dictionary, px: int, py: int) -> float:
	var across_y: bool = b["w"] >= b["h"]
	var wide: float = b["h"] if across_y else b["w"]
	var from: float = py - b["y"] if across_y else px - b["x"]
	return (wide * 0.5 - absf(from - wide * 0.5)) * 11.0


func _draw_pitch(cell: Vector2i, b: Dictionary, h: float, top: Color, wall: Color, south: bool, east: bool) -> void:
	var x := cell.x
	var y := cell.y
	var across_y: bool = b["w"] >= b["h"]
	var pts := PackedVector2Array()
	for c: Vector2i in [Vector2i(x, y), Vector2i(x + 1, y), Vector2i(x + 1, y + 1), Vector2i(x, y + 1)]:
		pts.append(_iso_t(c.x, c.y) - Vector2(0, h + _pitch_at(b, c.x, c.y)))
	# 박공벽 (지붕 옆의 세모난 벽)
	var foot := Vector2(0, -h)
	if across_y and east:
		_m.poly(PackedVector2Array([pts[1], pts[2], _iso_t(x + 1, y + 1) + foot, _iso_t(x + 1, y) + foot]), wall.darkened(0.45))
	elif not across_y and south:
		_m.poly(PackedVector2Array([pts[3], pts[2], _iso_t(x + 1, y + 1) + foot, _iso_t(x, y + 1) + foot]), wall.darkened(0.28))
	var mid: float = (_pitch_at(b, x, y) + _pitch_at(b, x + 1, y + 1)) * 0.5
	var far: float = _pitch_at(b, x, y + 1) - _pitch_at(b, x, y) if across_y else _pitch_at(b, x + 1, y) - _pitch_at(b, x, y)
	# 앞으로 기운 면은 어둡게, 뒤로 기운 면은 밝게
	var col := top.darkened(0.2) if far < 0.0 else top.lightened(0.06)
	col = col.darkened(float(Region._hash(x, y) & 7) * 0.008 + mid * 0.0008)
	_m.poly(pts, col)
	# 기와 줄
	var line := Color(0, 0, 0, 0.16)
	if across_y:
		_m.line(pts[0].lerp(pts[3], 0.5), pts[1].lerp(pts[2], 0.5), line, 1.5)
		_m.line(pts[3], pts[2], line, 1.5)
	else:
		_m.line(pts[0].lerp(pts[1], 0.5), pts[3].lerp(pts[2], 0.5), line, 1.5)
		_m.line(pts[1], pts[2], line, 1.5)
	if south:
		_m.line(pts[3], pts[2], top.darkened(0.55), 2.5)
	if east:
		_m.line(pts[2], pts[1], top.darkened(0.55), 2.5)


## 옥상으로 나오는 계단실: 작은 상자와 문
func _draw_hatch(cell: Vector2i, h: float, wall: Color, alpha: float) -> void:
	if alpha < 0.99:
		return
	var x := float(cell.x)
	var y := float(cell.y)
	_slab(x + 0.06, y + 0.06, x + 0.94, y + 0.94, h, h + 36.0, wall.darkened(0.12))
	var a := _iso_t(x + 0.06, y + 0.94) - Vector2(0, h)
	var b := _iso_t(x + 0.94, y + 0.94) - Vector2(0, h)
	_m.poly(PackedVector2Array([a.lerp(b, 0.25) - Vector2(0, 28), a.lerp(b, 0.75) - Vector2(0, 28), a.lerp(b, 0.75), a.lerp(b, 0.25)]), Color("3a4048"))


## 건물 안의 계단. 올라가는 계단은 점점 높아지고, 내려가는 계단은 어두운 구멍이에요.
func _draw_stairs(cell: Vector2i, up: bool) -> void:
	var x := float(cell.x)
	var y := float(cell.y)
	var way: Dictionary = world.thing_at(cell)
	if not way.is_empty():
		_metro_stairs(cell, up, int(way.get("rot", 0)) == 1)
		return
	var open := world.floors.front(cell, 0)
	if open == Vector2i.ZERO:
		open = Vector2i.DOWN
	# 앞에서 s만큼 들어간 데부터 e까지, 옆으로 a에서 b까지의 네모 (칸 안의 0~1)
	var part := func(s: float, e: float, a: float, b: float) -> Rect2:
		match open:
			Vector2i.DOWN: return Rect2(x + a, y + 1.0 - e, b - a, e - s)
			Vector2i.UP: return Rect2(x + a, y + s, b - a, e - s)
			Vector2i.RIGHT: return Rect2(x + 1.0 - e, y + a, e - s, b - a)
		return Rect2(x + s, y + a, e - s, b - a)
	var block := func(r: Rect2, z0: float, z1: float, col: Color) -> void: _slab(r.position.x, r.position.y, r.end.x, r.end.y, z0, z1, col)
	var near := open == Vector2i.DOWN or open == Vector2i.RIGHT      # 앞이 화면 쪽인지
	var stone := Color("a39f95")
	var iron := Color("4c5259")
	if up:
		# 여덟 단을 오르면 꺾이는 참이에요. 거기서 돌아서 위층의 계단 앞으로 나와요
		var steps: Array = range(8)
		if near:
			steps.reverse()
		_rail(part, open, 0, 7.0, 46.0, iron)
		for i: int in steps:
			block.call(part.call(0.02 + i * 0.1, 0.12 + i * 0.1 if i < 7 else 1.0, 0.07, 0.93), 0.0, (i + 1) * 5.2, stone.lightened(0.025 * i))
			var lip: Rect2 = part.call(0.02 + i * 0.1, 0.045 + i * 0.1, 0.07, 0.93)
			_m.poly(PackedVector2Array([_iso_t(lip.position.x, lip.position.y) - Vector2(0, (i + 1) * 5.2), _iso_t(lip.end.x, lip.position.y) - Vector2(0, (i + 1) * 5.2), _iso_t(lip.end.x, lip.end.y) - Vector2(0, (i + 1) * 5.2), _iso_t(lip.position.x, lip.end.y) - Vector2(0, (i + 1) * 5.2)]), Color("5c5a55"))
		_rail(part, open, 1, 7.0, 46.0, iron)
		return
	_m.poly(PackedVector2Array([_iso_t(x, y), _iso_t(x + 1, y), _iso_t(x + 1, y + 1), _iso_t(x, y + 1)]), Color("0d0e10"))
	for i in 7:
		var r: Rect2 = part.call(i * 0.14, i * 0.14 + 0.125, 0.06, 0.94)
		_m.poly(PackedVector2Array([_iso_t(r.position.x, r.position.y), _iso_t(r.end.x, r.position.y), _iso_t(r.end.x, r.end.y), _iso_t(r.position.x, r.end.y)]), stone.darkened(0.08 + i * 0.135))
	# 난간: 뒤와 양옆. 앞으로만 드나들어요
	_rail(part, open, 2, 0.0, 0.0, iron)
	_rail(part, open, 0, 0.0, 0.0, iron)
	_rail(part, open, 1, 0.0, 0.0, iron)


## 계단 난간 한쪽. side 0 = 화면에서 먼 옆, 1 = 가까운 옆, 2 = 뒤. low에서 high로 올라가요
func _rail(part: Callable, open: Vector2i, side: int, low: float, high: float, iron: Color) -> void:
	for i in 4:
		var s := 0.06 + i * 0.29
		var r: Rect2 = part.call(s, s + 0.03, 0.03, 0.06) if side == 0 else (part.call(s, s + 0.03, 0.94, 0.97) if side == 1 else part.call(0.94, 0.97, s, s + 0.03))
		var z := lerpf(low, high, i / 3.0) * 0.9
		_slab(r.position.x, r.position.y, r.end.x, r.end.y, z, z + 21.0, iron)
	var a: Rect2 = part.call(0.06, 0.06, 0.045, 0.045) if side == 0 else (part.call(0.06, 0.06, 0.955, 0.955) if side == 1 else part.call(0.955, 0.955, 0.06, 0.06))
	var b: Rect2 = part.call(0.96, 0.96, 0.045, 0.045) if side == 0 else (part.call(0.96, 0.96, 0.955, 0.955) if side == 1 else part.call(0.955, 0.955, 0.96, 0.96))
	for z: float in [11.0, 21.0]:
		_m.line(_iso_t(a.position.x, a.position.y) - Vector2(0, low * 0.9 + z), _iso_t(b.position.x, b.position.y) - Vector2(0, high * 0.9 + z), iron.lightened(0.18 if z > 20.0 else 0.0), 2.6 if z > 20.0 else 1.6)


## 길가에 놓인 것: 가로등, 벤치, 소화전, 쓰레기통, 자판기... 무엇인지는 칸 좌표로 정해져요.
const STREET_THINGS: Array[String] = ["bench", "bin", "hydrant", "bin", "bench", "vending", "mailbox", "planter", "meter", "planter", "busstop"]
func _draw_street_thing(cell: Vector2i, t: String) -> void:
	var look := street_look(cell)
	if not look.is_empty():
		Streets.draw_thing(self, cell, t, look)
		if t == "l" and _floodlit(cell) and Art.has("bulb"):
			midway.lamp_head(self, _iso_t(cell.x + 0.5, cell.y + 0.5), 0, cell)
		return
	# 차도가 동서로 나 있으면 1, 남북이면 0
	var turn := 0
	for d in [Vector2i.UP, Vector2i.DOWN]:
		if world.tile_at(cell + d) == "." and not world.is_sidewalk(cell.x, cell.y + d.y):
			turn = 1
	var id := "lamp"
	if t == "x":
		id = STREET_THINGS[Region._hash(cell.x * 5 + 1, cell.y * 3) % STREET_THINGS.size()]
	_prop_art("s_%s%d/0" % [id, turn], _iso_t(cell.x + 0.5, cell.y + 0.5))
	if t == "l" and _floodlit(cell) and Art.has("bulb"):
		midway.lamp_head(self, _iso_t(cell.x + 0.5, cell.y + 0.5), turn, cell)


## 도시의 성격에 따라 다른 나무 (themes.gd). 심은 나무만 바뀌고 들의 나무는 그대로예요
var _tree_kinds := {}
func _tree_kind(cell: Vector2i) -> String:
	var key := world.sector_key(cell)
	if not _tree_kinds.has(key):
		var id := Themes.tree(world.plan, key)
		_tree_kinds[key] = id if Art.ready() and Art.has("m_%s_0/0" % id) else ""
	return _tree_kinds[key]


## 그 칸의 나무 그림: [그림, 색, 크기, 잎이 없는지]. 그림이 없으면 빈 줄
func _tree_look(cell: Vector2i) -> Array:
	if not Art.ready():
		return []
	var h := Region._hash(cell.x, cell.y)
	if world.ash_near(cell) > 0.3 + float(h >> 7 & 31) * 0.014:
		var soot := 0.2 + float(h >> 3 & 7) * 0.015       # 숯이 된 나무
		return [Art.at("bare%d" % (h & 3)), Color(soot, soot * 0.93, soot * 0.88), 1.0 if h % 3 else 1.25, true]
	var kind := _tree_kind(cell)
	if world.season == 3 and kind != "palm":
		return [Art.at("bare%d" % (h & 3)), Color.WHITE, 1.0 if h % 3 else 1.25, true]
	if kind != "" and not (kind == "cherry" and world.season == 2):
		var shade := 0.92 + float((h >> 6) % 10) * 0.012
		return [Art.at("m_%s_0/0" % kind), Color(shade, shade, shade), (1.0 if kind == "palm" else 1.05) + float((h >> 4) % 5) * 0.06, false]
	var tone := 0.86 + float((h >> 6) % 10) * 0.016
	return [Art.at(("fall%d" if world.season == 2 else "tree%d") % (h & 3)), Color(tone, tone, tone), 1.05 + float((h >> 4) % 5) * 0.08, false]


## 나무: 칸 좌표에 따라 크기와 색이 조금씩 달라요. 겨울에는 잎이 지고 눈이 얹혀요.
func _draw_tree(cell: Vector2i, alpha: float) -> void:
	var h := Region._hash(cell.x, cell.y)
	var k := 0.85 + float(h % 40) / 100.0
	var foot := _iso_t(cell.x + 0.5, cell.y + 0.5)
	_m.poly(_ellipse(foot + Vector2(2, 1), 13.0 * k, 6.0 * k), Color(0, 0, 0, 0.26 * alpha))
	var look := _tree_look(cell)
	if not look.is_empty():
		_m.sprite(look[0], foot.round() if look[3] else foot, Color(look[1], alpha), look[2])
		return
	var trunk := Color(Color("4a3724"), alpha)
	_m.line(foot, foot + Vector2(0, -34.0 * k), trunk, 5.0)
	var leaf := Color("2f4a2a").lerp(Color("3d5a2f"), float((h >> 6) % 10) / 10.0)
	if world.season == 2:
		leaf = leaf.lerp(Color("8a5a2a"), 0.55)   # 가을 단풍
	if world.season == 3:
		# 겨울: 앙상한 가지
		_m.line(foot + Vector2(0, -26.0 * k), foot + Vector2(-13, -46) * k, trunk, 2.5)
		_m.line(foot + Vector2(0, -30.0 * k), foot + Vector2(12, -50) * k, trunk, 2.5)
		_m.line(foot + Vector2(0, -34.0 * k), foot + Vector2(-2, -58) * k, trunk, 2.5)
		_m.poly(_ellipse(foot + Vector2(0, -52) * k, 12.0 * k, 4.0 * k), Color(0.92, 0.95, 0.98, 0.8 * alpha))
		return
	_m.poly(_ellipse(foot + Vector2(-7, -36) * k, 15.0 * k, 12.0 * k), Color(leaf.darkened(0.25), alpha))
	_m.poly(_ellipse(foot + Vector2(8, -40) * k, 15.0 * k, 13.0 * k), Color(leaf.darkened(0.12), alpha))
	_m.poly(_ellipse(foot + Vector2(0, -52) * k, 16.0 * k, 14.0 * k), Color(leaf, alpha))
	_m.poly(_ellipse(foot + Vector2(-4, -57) * k, 8.0 * k, 6.0 * k), Color(leaf.lightened(0.12), alpha))


func _draw_rock(cell: Vector2i) -> void:
	var h := Region._hash(cell.x, cell.y)
	var k := 0.8 + float(h % 50) / 100.0
	var c := _iso_t(cell.x + 0.5, cell.y + 0.5)
	if Art.ready():
		# 네 칸이 모두 바위면 큰 바위 하나예요. 맨 앞 칸에서 그려요
		var id := "rock/%d" % ((h >> 9) % 6)
		k = 0.88 + float(h % 50) / 170.0
		var corner := Vector2i(cell.x & ~1, cell.y & ~1)
		if world.tile_at(corner) == "R" and world.tile_at(corner + Vector2i.RIGHT) == "R" and world.tile_at(corner + Vector2i.DOWN) == "R" and world.tile_at(corner + Vector2i.ONE) == "R":
			if cell != corner + Vector2i.ONE:
				return
			id = "crag/%d" % ((h >> 9) % 4)
			c = _iso_t(cell.x, cell.y)
			k = 0.9 + float(h % 50) / 200.0
		var dim := 1.0 - float((h >> 5) % 10) * 0.018
		_prop_art(id, c, Color(dim, dim * 0.99, dim * 0.97), Color.WHITE, k)
		if world.season == 3:
			_m.sprite(Art.at(id + "w"), c, Color.WHITE, k)
		return
	var base := Color("6d6a62").lerp(Color("57554f"), float((h >> 5) % 10) / 10.0)
	if world.season == 3:
		base = base.lerp(Color("e8eef5"), 0.35)
	_m.poly(_ellipse(c + Vector2(3, 3), 22.0 * k, 9.0 * k), Color(0, 0, 0, 0.25))
	var top := PackedVector2Array([c + Vector2(-20, -4) * k, c + Vector2(-10, -24) * k, c + Vector2(6, -30) * k, c + Vector2(20, -12) * k, c + Vector2(22, 2) * k, c + Vector2(0, 10) * k])
	_m.poly(top, base)
	_m.poly(PackedVector2Array([c + Vector2(-20, -4) * k, c + Vector2(-10, -24) * k, c + Vector2(-2, -6) * k, c + Vector2(0, 10) * k]), base.darkened(0.25))
	_m.poly(PackedVector2Array([c + Vector2(-10, -24) * k, c + Vector2(6, -30) * k, c + Vector2(4, -12) * k, c + Vector2(-2, -6) * k]), base.lightened(0.1))


## 건물 바깥벽에 보이는 문. 닫힌 문은 나무색, 열린 문은 어두운 구멍이에요.
func _draw_face_door(a: Vector2, b: Vector2, closed: bool, alpha: float) -> void:
	var d0 := a.lerp(b, 0.22)
	var d1 := a.lerp(b, 0.78)
	var up := Vector2(0, -40)
	_m.poly(PackedVector2Array([d0 + up, d1 + up, d1, d0]), Color(Color("3a2c20"), alpha))
	var i0 := a.lerp(b, 0.27)
	var i1 := a.lerp(b, 0.73)
	var col := Color("9a6a3a") if closed else Color("0e0f12")
	_m.poly(PackedVector2Array([i0 + Vector2(0, -36), i1 + Vector2(0, -36), i1, i0]), Color(col, alpha))
	if closed:
		_m.circle(a.lerp(b, 0.66) + Vector2(0, -17), 2.0, Color(Color("e8d08a"), alpha))
	# 문 위의 노란 차양: 멀리서도 문이 어디인지 알 수 있어요.
	_m.line(d0 + up, d1 + up, Color(Color("d9a441"), alpha), 4.0)


## 칸 안의 상자 모양 하나. (x0, y0)~(x1, y1)은 지도 칸 단위, z0~z1은 높이(픽셀)
func _slab(x0: float, y0: float, x1: float, y1: float, z0: float, z1: float, base: Color) -> void:
	var n := _iso_t(x0, y0)
	var e := _iso_t(x1, y0)
	var s := _iso_t(x1, y1)
	var w := _iso_t(x0, y1)
	var lo := Vector2(0, -z0)
	var up := Vector2(0, -z1)
	if Art.ready():
		_box_art([n, e, s, w], lo, up, base, int(x0 * 37.0) + int(y0 * 91.0) + int(z0))
		return
	_m.poly(PackedVector2Array([w + up, s + up, s + lo, w + lo]), base.darkened(0.22))
	_m.poly(PackedVector2Array([s + up, e + up, e + lo, s + lo]), base.darkened(0.4))
	_m.poly(PackedVector2Array([n + up, e + up, s + up, w + up]), base)


## 상자 모양에 나뭇결이나 녹슨 쇠 무늬를 입혀요. q = 바닥 네 모서리 [북, 동, 남, 서]
func _box_art(q: Array[Vector2], lo: Vector2, up: Vector2, base: Color, salt: int) -> void:
	var g := Art.at("grain" if base.r > base.b * 1.2 and base.r < 0.86 else "rust")
	var c := _faded(base, 0.3, 0.92)
	if lo.y - up.y > 1.0:
		_m.grain(g, q[3] + up, q[2] + up, q[2] + lo, q[3] + lo, c.darkened(0.26), salt)
		_m.grain(g, q[2] + up, q[1] + up, q[1] + lo, q[2] + lo, c.darkened(0.5), salt * 3)
	_m.grain(g, q[0] + up, q[1] + up, q[2] + up, q[3] + up, c, salt * 7)
	if q[2].x - q[3].x > 7.0:
		# 앞 모서리에 닳은 빛
		_m.line(q[3] + up, q[2] + up, Color(c.lightened(0.22), 0.8), 1.0)
		_m.line(q[2] + up, q[1] + up, Color(c.lightened(0.1), 0.7), 1.0)


## 들어가 있는 건물의 벽: 안이 보이게 낮게 잘라서 그려요.
func _draw_wall_stub(cell: Vector2i) -> void:
	if world.grilles.has(cell):
		_draw_bars(cell, false, true)
		return
	if cell.y < 0:
		_deep_wall(cell)
		return
	var col: Color = Buildings.TYPES[world.buildings[_open]["type"]]["wall"]
	if Art.ready():
		_wall_art(cell, col)
		return
	_slab(cell.x, cell.y, cell.x + 1.0, cell.y + 1.0, 0.0, WALL_STUB, col)
	var c := _iso_t(cell.x + 0.5, cell.y + 0.5) - Vector2(0, WALL_STUB)
	_m.poly(PackedVector2Array([c + Vector2(-20, 0), c + Vector2(0, -10), c + Vector2(20, 0), c + Vector2(0, 10)]), col.darkened(0.55))


## 새 그림으로 안쪽 벽. 방 뒤쪽(북쪽과 서쪽 끝)의 벽은 높이 그대로 두고, 앞을 가리는 벽은 낮게 잘라요.
func _wall_art(cell: Vector2i, col: Color) -> void:
	var b: Dictionary = world.buildings[_open]
	var paper := _faded(col, 0.3, 1.0).lerp(Color("ece8e0"), 0.6)
	# 방마다 벽이 달라요. 보이는 면은 남쪽과 동쪽 방의 것이에요.
	var faces: Array[Dictionary] = [_look_at(cell + Vector2i.DOWN), _look_at(cell + Vector2i.RIGHT)]
	var own := faces[0] if not faces[0].is_empty() else (faces[1] if not faces[1].is_empty() else _look_at(cell))
	var cap := paper.darkened(0.5) if own.is_empty() else Color(String(own["cap"]))
	var lift := Interiors.lift_of(b)
	var north: bool = cell.y == b["y"] and cell.x > b["x"]
	var west: bool = cell.x == b["x"] and cell.y > b["y"]
	var tall: bool = north or west or (cell.x == b["x"] and cell.y == b["y"])
	# 앞을 가리는 남쪽과 동쪽 끝의 모서리 칸은 낮게
	if cell.x == b["x"] + b["w"] - 1 and cell.y > b["y"] or cell.y == b["y"] + b["h"] - 1 and cell.x > b["x"]:
		tall = false
	var h := WorldMap.LOW_H if tall else WALL_STUB
	var up := Vector2(0, -h)
	var q: Array[Vector2] = [_iso_t(cell.x, cell.y), _iso_t(cell.x + 1, cell.y), _iso_t(cell.x + 1, cell.y + 1), _iso_t(cell.x, cell.y + 1)]
	for right: bool in [false, true]:
		var beside := cell + (Vector2i(1, 0) if right else Vector2i(0, 1))
		var other := world.tile_at(beside)
		if beside.x >= int(b["x"]) + int(b["w"]) or beside.y >= int(b["y"]) + int(b["h"]):
			other = "."   # 맞붙은 옆 건물의 벽은 이 건물의 벽을 가리지 않아요
		var same_tall: bool = tall and other == "w" and (north and right or west and not right)
		if same_tall or (other == "w" and not tall):
			continue
		var e := Art.at("inner_%d" % (Region._hash(cell.x, cell.y) & 3))
		var slope := -0.5 if right else 0.5
		var foot := q[2] if right else q[3]
		var look := faces[int(right)]
		var salt := Region._hash(cell.x * 3 + 1, cell.y * 5 + 2)
		var tint := (paper if look.is_empty() else Color.WHITE).darkened(0.24 if right else 0.0)
		if not look.is_empty():
			var made := Wares.wall(look, salt)
			e = made[0]
			tint = made[1].darkened(0.24 if right else 0.0)
		if tall and cell == lift:
			_m.face(Art.at("lift_open" if cell == lift_open else "lift_shut"), foot, slope, 0.0, 0.0, tint if Interiors.lift_works(b) else tint.darkened(0.35))
		elif tall:
			_m.face(e, foot, slope, 0.0, 0.0, tint)
			# 바깥에서 막힌 창문이 가끔 있어요.
			if look.is_empty() and other == "f" and Region._hash(cell.x + 5, cell.y) % 3 == 0:
				_m.face(Art.at("inwin_%d" % [0, 1, 2, 5][Region._hash(cell.x, cell.y + 9) & 3]), foot, slope, 7.0, 24.0, Color.WHITE.darkened(0.2 if right else 0.0))
		else:
			var a := q[2] if right else q[3]
			var c := q[1] if right else q[2]
			if not look.is_empty():
				tint = Color(String(look["paint"])).darkened(0.22 if right else 0.0)
			_m.grain(Art.at("rust"), a + up, c + up, c, a, tint.darkened(0.12), cell.x * 5 + cell.y)
	_m.poly(PackedVector2Array([q[0] + up, q[1] + up, q[2] + up, q[3] + up]), cap)
	for i in 4:
		var dir: Vector2i = [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)][i]
		if world.tile_at(cell + dir) != "w":
			var near := _look_at(cell + dir)
			if near.has("trim"):
				# 벽 위에 두른 빛줄
				_m.line(q[i] + up, q[(i + 1) % 4] + up, Color(Color(String(near["trim"])), 0.3), 5.0)
				_m.line(q[i] + up, q[(i + 1) % 4] + up, Color(String(near["trim"])).lightened(0.25), 1.8)
			else:
				_m.line(q[i] + up, q[(i + 1) % 4] + up, paper.darkened(0.15) if own.is_empty() else cap.lightened(0.25), 2.0)


# ---------------------------------------------------------------- 땅속 (subway.gd)

## 땅속 바닥 한 칸. 승강장의 끝은 선로보다 높아 보이게 그 앞면을 그려요
func _deep_ground(x: int, y: int, tile: String) -> void:
	var code := world.paving_at(x, y)
	if tile == "w":
		if code != Subway.TRAIN:
			return
		code = Subway.BED if (y & 63) in [28, 31, 32, 35] and not (x & 63) in [Subway.TRAIN_X] else code      # 전동차 옆벽 밑은 선로 바닥이에요
	var look := Subway.look(code)
	var pts := PackedVector2Array([_iso_t(x, y), _iso_t(x + 1, y), _iso_t(x + 1, y + 1), _iso_t(x, y + 1)])
	if look.is_empty() or not Art.ready():
		_m.poly(pts, Color("4a4a4c") if (x + y) % 2 == 0 else Color("464648"))
		return
	if Sewer.is_water(code):
		Sewer.water(self, x, y, pts, code)
		return
	if code == Lab.STAIRS:
		return                       # 계단통은 통째로 (lab_relief.gd의 show)
	var tint := Color(String(look["tint"]))
	tint = tint.darkened(0.04 + (sin(x * 0.7 + y * 0.31) + sin(y * 0.53 - x * 0.23)) * 0.03)
	var mine := world.is_my_zone(Vector2i(x, y))
	if mine:
		tint = tint.lerp(Color("ffdca8"), 0.2)
	_m.tiled(Art.at(look["floor"]), pts, Vector2(128 + ((x & 3) - (y & 3)) * 32, ((x & 3) + (y & 3)) * 16), tint)
	var h := Region._hash(x, y)
	if code == Subway.EDGE_N or code == Subway.EDGE_S:
		# 노란 점자 띠와 하얀 끝선
		var a := 0.42 if code == Subway.EDGE_N else 0.3
		_m.poly(PackedVector2Array([_iso_t(x, y + a), _iso_t(x + 1, y + a), _iso_t(x + 1, y + a + 0.28), _iso_t(x, y + a + 0.28)]), Color("c9a02c"))
		for i in 4:
			for k in 2:
				_m.poly(_ellipse(_iso_t(x + 0.125 + i * 0.25, y + a + 0.08 + k * 0.12), 1.7, 0.85), Color("8f7120"))
		var rim := 0.94 if code == Subway.EDGE_N else 0.0
		_m.poly(PackedVector2Array([_iso_t(x, y + rim), _iso_t(x + 1, y + rim), _iso_t(x + 1, y + rim + 0.06), _iso_t(x, y + rim + 0.06)]), Color("d8d8d0"))
	elif code == Subway.BED:
		if world.paving_at(x, y - 1) == Subway.EDGE_N:
			# 승강장의 앞면과 그 밑의 그늘
			var down := Vector2(0, 11)
			_m.poly(PackedVector2Array([pts[0], pts[1], pts[1] + down, pts[0] + down]), Color("4b4a47"))
			_m.line(pts[0] + Vector2(0, 1), pts[1] + Vector2(0, 1), Color("77756f"), 2.0)
			_m.poly_c(PackedVector2Array([pts[0] + down, pts[1] + down, pts[1] + down * 2.2, pts[0] + down * 2.2]), PackedColorArray([Color(0, 0, 0, 0.5), Color(0, 0, 0, 0.5), Color(0, 0, 0, 0), Color(0, 0, 0, 0)]))
		if h % 13 == 0:
			_m.poly(_ellipse(_iso_t(x + 0.5, y + 0.5), 10.0 + h % 9, 4.0 + h % 4), Color(0.03, 0.03, 0.035, 0.28))
	elif code == Subway.RUBBLE:
		for i in 3:
			var c := _iso_t(x + 0.2 + float((h >> i * 3) % 7) * 0.1, y + 0.2 + float((h >> i * 2) % 7) * 0.1)
			_m.poly(_ellipse(c, 3.0 + i, 1.8 + i * 0.5), Color("7b766d").darkened(0.12 * i))
	# 벽 밑의 그늘
	for i in 2:
		var side: Vector2i = [Vector2i.UP, Vector2i.LEFT][i]
		if world.tile_at(Vector2i(x, y) + side) == "w" and (code == Subway.TRAIN) == (world.paving_at(x + side.x, y + side.y) == Subway.TRAIN):
			var q := [[pts[0], pts[1], pts[1].lerp(pts[2], 0.42), pts[0].lerp(pts[3], 0.42)], [pts[0], pts[3], pts[3].lerp(pts[2], 0.42), pts[0].lerp(pts[1], 0.42)]][i] as Array
			_m.poly_c(PackedVector2Array(q), PackedColorArray([Color(0, 0, 0, 0.34), Color(0, 0, 0, 0.34), Color(0, 0, 0, 0), Color(0, 0, 0, 0)]))
	if h % 61 == 0:
		_m.sprite(Art.at("blood%d" % (h % 4)), _iso_t(x + 0.5, y + 0.5).round(), Color(1, 1, 1, 0.5))


## 이 덩어리를 지나는 선로: 침목과 두 줄의 레일
func _draw_rails(key: Vector2i) -> void:
	var sector := Vector2i((key.x * CHUNK) >> 6, (key.y * CHUNK) >> 6)
	if world.plan == null or not world.is_loaded(sector):
		return
	var o := Vector2(sector * 64)
	var box := Rect2(Vector2(key * CHUNK) - o, Vector2(CHUNK, CHUNK))
	for line in Subway.tracks(int(world.plan.rails.get(Subway.up(sector), 0))):
		# 침목은 일정한 간격으로
		var walked := 0.0
		for i in line.size() - 1:
			var a := line[i]
			var b := line[i + 1]
			var long := a.distance_to(b)
			var dir := (b - a) / maxf(long, 0.001)
			var side := Vector2(-dir.y, dir.x)
			var at := fposmod(-walked, 0.75)
			while at < long:
				var c := a + dir * at
				var tint := Color("57504a") if int(at * 4.0 + c.x) % 3 else Color("4d4742")
				# 옆 덩어리의 바닥이 덮지 않게, 토막마다 제 덩어리에서 그려요
				for k in 4:
					var from := -1.18 + 0.59 * k
					var bit := c + side * (from + 0.295)
					if not box.has_point(bit) or world.paving_at(int(o.x + bit.x), int(floorf(o.y + bit.y))) == Subway.TRAIN:
						continue
					var p := o + c
					var q := PackedVector2Array()
					for e: Vector2 in [side * from - dir * 0.15, side * (from + 0.59) - dir * 0.15, side * (from + 0.59) + dir * 0.15, side * from + dir * 0.15]:
						q.append(_iso_t(p.x + e.x, p.y + e.y))
					_m.poly(q, tint)
				at += 0.75
			walked += long
	for line in Subway.tracks(int(world.plan.rails.get(Subway.up(sector), 0))):
		for i in line.size() - 1:
			# 덩어리의 경계에서 잘라요.
			var n := maxi(1, ceili(line[i].distance_to(line[i + 1])))
			for k in n:
				var a := line[i].lerp(line[i + 1], float(k) / n)
				var b := line[i].lerp(line[i + 1], float(k + 1) / n)
				var side := (b - a).normalized().orthogonal() * 0.72
				for s: float in [-1.0, 1.0]:
					var bit := (a + b) * 0.5 + side * s
					if not box.has_point(bit) or world.paving_at(int(o.x + bit.x), int(floorf(o.y + bit.y))) == Subway.TRAIN:
						continue
					var p := _iso_t(o.x + a.x + side.x * s, o.y + a.y + side.y * s)
					var q := _iso_t(o.x + b.x + side.x * s, o.y + b.y + side.y * s)
					_m.line(p + Vector2(0, 2), q + Vector2(0, 2), Color(0, 0, 0, 0.45), 3.0)
					_m.line(p, q, Color("6b5345"), 3.0)
					_m.line(p - Vector2(0, 1), q - Vector2(0, 1), Color("a9abac"), 1.2)


## 땅속의 벽을 높이 그릴지: 뒤쪽(북쪽과 서쪽)에 방이 없는 벽만. 앞을 가리는 벽은 낮게 잘라요
func _deep_tall(cell: Vector2i) -> bool:
	for d: Vector2i in [Vector2i.UP, Vector2i.LEFT, Vector2i(-1, -1)]:
		if not _rock(cell + d):
			return false
	for d: Vector2i in [Vector2i.DOWN, Vector2i.RIGHT, Vector2i(1, 1)]:
		if not _rock(cell + d):
			return true
	return false


## 바위나 역의 벽인지 (전동차의 벽은 아니에요)
func _rock(cell: Vector2i) -> bool:
	var t := world.tile_at(cell)
	return t == " " or t == "w" and world.paving_at(cell.x, cell.y) != Subway.TRAIN


# ---------------------------------------------------------------- 멈춰 선 전동차

const TRAIN_H := 68.0
const TRAIN_CUT := 13.0           # 안을 들여다볼 때 남기는 앞벽
var _cutaway := Vector2i(-9999, -9999)     # 지붕을 걷고 안을 보여 줄 전동차의 구역

## 전동차 안이나 바로 뒤에 있으면 지붕을 걷어요
func _find_cutaway() -> void:
	_cutaway = Vector2i(-9999, -9999)
	if player.position.y >= 0.0 or world.plan == null:
		return
	var c := world.cell_of(player.position)
	var key := Vector2i(c.x >> 6, c.y >> 6)
	var row: int = world.plan.trains.get(Subway.up(key), -1)
	var y := c.y & 63
	if row >= 0 and y >= row - 4 and y < row + 4:
		_cutaway = key


## 전동차의 한 칸. t = "w" 벽, "d" 닫힌 문, "o" 열린 문
func _train(cell: Vector2i, t: String) -> void:
	var row := Subway.train_row(world.plan, cell)
	var b := (cell.y & 63) - row                   # 0 = 북쪽 벽, 3 = 남쪽 벽
	var i := (cell.x & 63) - Subway.TRAIN_X
	var at := i % (Subway.CAR + 1)                 # 그 칸에서 몇 번째인지. CAR이면 칸 사이의 주름막
	var car := i / (Subway.CAR + 1)
	var x := float(cell.x)
	var y := float(cell.y)
	var joint := at == Subway.CAR
	var last := cell.x & 63 == Subway.TRAIN_END
	var side := "o_" if t == "o" else "_"
	if _cutaway != Vector2i(cell.x >> 6, cell.y >> 6):
		# 지붕이 덮인 모습: 앞면과 지붕은 남쪽 벽 칸이 그려요
		if last:
			_m.face(Art.at("trfront_%d" % (3 - b)), _iso_t(x + 0.96, y + 1.0), -0.5, 0.0, 0.0, Color.WHITE.darkened(0.16))
		elif at == Subway.CAR - 1:
			_m.poly(PackedVector2Array([_iso_t(x + 1, y + 1) - Vector2(0, TRAIN_H), _iso_t(x + 1, y) - Vector2(0, TRAIN_H), _iso_t(x + 1, y), _iso_t(x + 1, y + 1)]), Color("3b4043"))
		if b < 3:
			return
		var lid := Vector2(0, TRAIN_H - (6.0 if joint else 0.0))
		var y0 := y - 3.0 + (0.3 if joint else 0.06)
		var y1 := y + (0.66 if joint else 0.94)
		if joint:
			_m.poly(PackedVector2Array([_iso_t(x, y1) - lid, _iso_t(x + 1, y1) - lid, _iso_t(x + 1, y1), _iso_t(x, y1)]), Color("24272a"))
			for k in 5:
				var p := _iso_t(x + 0.1 + k * 0.2, y1)
				_m.line(p, p - lid, Color("3a3f43"), 1.6)
		else:
			if t == "o":
				_m.poly(PackedVector2Array([_iso_t(x, y + 0.5) - lid * 0.9, _iso_t(x + 1, y + 0.5) - lid * 0.9, _iso_t(x + 1, y + 0.9), _iso_t(x, y + 0.9)]), Color("0a0b0d"))
			_m.face(Art.at("trout%s%d" % [side, at]), _iso_t(x, y1), 0.5, 0.0, 0.0, Color.WHITE)
		# 지붕: 가운데가 높고 양옆이 둥글게 처져요
		var tint := Color("2b2e31") if joint else Color("7f8689")
		var bands := [[0.0, 0.1, -4.0, 0.0, -0.3], [0.1, 0.3, 0.0, 4.0, -0.06], [0.3, 0.7, 4.0, 4.0, 0.06], [0.7, 0.9, 4.0, 0.0, -0.02], [0.9, 1.0, 0.0, -4.0, -0.16]]
		for one: Array in bands:
			var v0 := lerpf(y0, y1, one[0])
			var v1 := lerpf(y0, y1, one[1])
			var h0 := lid + Vector2(0, one[2])
			var h1 := lid + Vector2(0, one[3])
			var col := tint.lightened(one[4]) if one[4] > 0.0 else tint.darkened(-one[4])
			_m.poly(PackedVector2Array([_iso_t(x, v0) - h0, _iso_t(x + 1, v0) - h0, _iso_t(x + 1, v1) - h1, _iso_t(x, v1) - h1]), col)
		if not joint and at % 3 == 0:
			_m.line(_iso_t(x, lerpf(y0, y1, 0.1)) - lid, _iso_t(x, lerpf(y0, y1, 0.9)) - lid, Color(0, 0, 0, 0.22), 1.4)
		if at in [4, 5, 6, 7, 11, 12, 13, 14]:
			_slab(x, y - 2.0, x + 1.0, y - 0.05, TRAIN_H + 4.0, TRAIN_H + 12.0, Color("9aa0a2"))
			if at in [5, 12]:
				_m.poly(_ellipse(_iso_t(x + 1.0, y - 1.0) - Vector2(0, TRAIN_H + 12.5), 17.0, 8.5), Color("4d5356"))
				_m.poly(_ellipse(_iso_t(x + 1.0, y - 1.0) - Vector2(0, TRAIN_H + 12.5), 13.0, 6.5), Color("2f3437"))
		return
	# 안을 보여 주는 모습
	if joint:
		if b == 0:
			_slab(x, y + 0.3, x + 1.0, y + 0.55, 0.0, TRAIN_H - 8.0, Color("33383b"))
		elif b == 3:
			_slab(x, y + 0.45, x + 1.0, y + 0.7, 0.0, TRAIN_CUT, Color("33383b"))
		return
	var ends := at == 0 or at == Subway.CAR - 1 or at == 15 and car == Subway.CARS - 1
	if ends and b in [1, 2]:
		if t == "w" and i == 0:
			# 맨 뒤 벽은 뒤쪽이라 높이 그대로 둬요
			_m.poly(PackedVector2Array([_iso_t(x + 0.3, y + 1) - Vector2(0, TRAIN_H), _iso_t(x + 0.3, y) - Vector2(0, TRAIN_H), _iso_t(x + 0.3, y), _iso_t(x + 0.3, y + 1)]), Color("9da3a0"))
			_m.poly(PackedVector2Array([_iso_t(x + 0.3, y + 0.8) - Vector2(0, 52), _iso_t(x + 0.3, y + 0.2) - Vector2(0, 52), _iso_t(x + 0.3, y + 0.2) - Vector2(0, 32), _iso_t(x + 0.3, y + 0.8) - Vector2(0, 32)]), Color("22292d"))
			_m.poly(PackedVector2Array([_iso_t(x + 0.12, y) - Vector2(0, TRAIN_H), _iso_t(x + 0.3, y) - Vector2(0, TRAIN_H), _iso_t(x + 0.3, y + 1) - Vector2(0, TRAIN_H), _iso_t(x + 0.12, y + 1) - Vector2(0, TRAIN_H)]), Color("6d7376"))
		elif t == "w":
			_slab(x + 0.4, y, x + 0.6, y + 1.0, 0.0, TRAIN_CUT, Color("8d9391"))
		elif t == "d":
			_slab(x + 0.44, y + 0.06, x + 0.56, y + 0.94, 0.0, 38.0, Color("a4abac"))
		else:
			_slab(x + 0.44, y + 0.84, x + 0.56, y + 1.0, 0.0, 38.0, Color("a4abac"))
		return
	var bench: bool = t == "w" and not ends and not at in [3, 4, 8, 9, 13, 14] and not (car == Subway.CARS - 1 and at > 14)
	if b == 0:
		_m.face(Art.at("trin%s%d" % [side, at]), _iso_t(x, y + 0.3), 0.5, 0.0, 0.0, Color.WHITE, 0.0, 1.0, TRAIN_H)
		_m.poly(PackedVector2Array([_iso_t(x, y + 0.08) - Vector2(0, TRAIN_H), _iso_t(x + 1, y + 0.08) - Vector2(0, TRAIN_H), _iso_t(x + 1, y + 0.3) - Vector2(0, TRAIN_H), _iso_t(x, y + 0.3) - Vector2(0, TRAIN_H)]), Color("6d7376"))
		if bench:
			_slab(x, y + 0.34, x + 1.0, y + 0.96, 4.0, 15.0, Color("3f6f8a"))
			_m.line(_iso_t(x, y + 0.36) - Vector2(0, 30), _iso_t(x + 1, y + 0.36) - Vector2(0, 30), Color("4f86a4"), 7.0)
			_m.line(_iso_t(x, y + 0.6) - Vector2(0, 15), _iso_t(x, y + 0.96) - Vector2(0, 15), Color(0, 0, 0, 0.25), 1.0)
		return
	if bench:
		_slab(x, y + 0.04, x + 1.0, y + 0.66, 4.0, 15.0, Color("3f6f8a"))
		_m.line(_iso_t(x, y + 0.06) - Vector2(0, 15), _iso_t(x, y + 0.6) - Vector2(0, 15), Color(0, 0, 0, 0.25), 1.0)
	if t == "o":
		return
	_slab(x, y + 0.7, x + 1.0, y + 0.92, 0.0, TRAIN_CUT if t == "w" else TRAIN_CUT + 7.0, Color("aab1b3"))
	_m.line(_iso_t(x, y + 0.92) - Vector2(0, 8), _iso_t(x + 1, y + 0.92) - Vector2(0, 8), Color("e2762c"), 2.0)


func _deep_wall(cell: Vector2i) -> void:
	if Subway.train_row(world.plan, cell) >= 0:
		_train(cell, "w")
		return
	var looks: Array[Dictionary] = []
	for d: Vector2i in [Vector2i.DOWN, Vector2i.RIGHT, Vector2i.UP, Vector2i.LEFT, Vector2i(1, 1), Vector2i(-1, 1), Vector2i(1, -1), Vector2i(-1, -1)]:
		var code := world.paving_at(cell.x + d.x, cell.y + d.y)
		looks.append(Subway.look(Subway.BED if code == Subway.TRAIN else code) if not _rock(cell + d) else {})
	var own := {}
	for one in looks:
		if not one.is_empty():
			own = one
			break
	if own.is_empty():
		return
	var tall := _deep_tall(cell)
	var h := WorldMap.LOW_H if tall else WALL_STUB
	var up := Vector2(0, -h)
	var cap := Color(String(own["cap"]))
	var q: Array[Vector2] = [_iso_t(cell.x, cell.y), _iso_t(cell.x + 1, cell.y), _iso_t(cell.x + 1, cell.y + 1), _iso_t(cell.x, cell.y + 1)]
	for right: bool in [false, true]:
		var beside := cell + (Vector2i(1, 0) if right else Vector2i(0, 1))
		var other := world.tile_at(beside)
		if other == "w" and _rock(beside) and (not tall or _deep_tall(beside)):
			continue
		var look := looks[int(right)]
		var foot := q[2] if right else q[3]
		var c := q[1] if right else q[2]
		if tall and Art.ready() and not (look.is_empty() and other == " "):
			if look.is_empty():
				look = own
			var salt := Region._hash(cell.x * 3 + 1, cell.y * 5 + 2)
			_m.face(Art.at("in_%s_%d" % [look["wall"], [0, 1, 0, 2, 1, 3, 0, 2][salt & 7]]), foot, -0.5 if right else 0.5, 0.0, 0.0, Color.WHITE.darkened(0.24 if right else 0.0))
		else:
			var tint := Color("201f1e") if look.is_empty() else Color(String(look["paint"])).darkened(0.34 if right else 0.14)
			_m.poly(PackedVector2Array([foot + up, c + up, c, foot]), tint)
	_m.poly(PackedVector2Array([q[0] + up, q[1] + up, q[2] + up, q[3] + up]), cap)
	for i in 4:
		var dir: Vector2i = [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)][i]
		if not _rock(cell + dir):
			_m.line(q[i] + up, q[(i + 1) % 4] + up, cap.lightened(0.28), 2.0)


## 땅 위의 계단 입구에서 얕은 칸. south = 남쪽으로 내려가요
func _metro_step(cell: Vector2i, south: bool) -> void:
	if _plated(cell):
		_metro_plate(cell, false)
		return
	_metro_down(cell, south, 0)


## 밑에 사는 사람들이 철판으로 덮어 둔 입구인지 (underground.gd의 shut)
func _plated(cell: Vector2i) -> bool:
	return cell.y >= 0 and world.plan != null and player != null and player.underground != null and player.underground.shut(Subway.down(world.sector_key(cell)))


## 계단을 덮은 철판. deep = 안쪽 칸에는 가로막이 서 있어요
func _metro_plate(cell: Vector2i, deep: bool) -> void:
	var x := float(cell.x)
	var y := float(cell.y)
	_slab(x, y, x + 1.0, y + 1.0, 0.0, 2.5, Color("7c8286"))
	for i in 3:
		_m.line(_iso_t(x + 0.1, y + 0.2 + i * 0.3) - Vector2(0, 2.5), _iso_t(x + 0.9, y + 0.2 + i * 0.3) - Vector2(0, 2.5), Color("959b9f"), 1.4)
	for c: Vector2 in [Vector2(0.08, 0.08), Vector2(0.92, 0.08), Vector2(0.08, 0.92), Vector2(0.92, 0.92)]:
		_m.poly(_ellipse(_iso_t(x + c.x, y + c.y) - Vector2(0, 2.5), 2.0, 1.0), Color("4a4e52"))
	if not deep:
		return
	for u: float in [0.1, 0.84]:
		_slab(x + u, y + 0.4, x + u + 0.06, y + 0.5, 2.5, 30.0, Color("5a5f64"))
	for k in 2:
		_slab(x + 0.02, y + 0.5, x + 0.98, y + 0.55, 12.0 + k * 10.0, 19.0 + k * 10.0, Color("e0a42c"))
		for i in 5:
			var a := _iso_t(x + 0.04 + i * 0.2, y + 0.55) - Vector2(0, 12.0 + k * 10.0)
			_m.poly(PackedVector2Array([a, a + Vector2(5, 2.5), a + Vector2(8, -3.0), a + Vector2(3, -5.5)]), Color("2a2a2c"))


## 내려가는 계단의 두 칸 가운데 하나 (part 0 = 얕은 쪽, 1 = 깊은 쪽). 내려갈수록 어두워져요
func _metro_down(cell: Vector2i, south: bool, part: int) -> void:
	for i in 5:
		var k := part * 5 + i
		var v0 := (i * 0.2) if south else (0.8 - i * 0.2)
		var col := Color("a8a59c").darkened(minf(0.96, 0.08 + k * 0.105))
		_m.poly(PackedVector2Array([_iso_t(cell.x, cell.y + v0), _iso_t(cell.x + 1, cell.y + v0), _iso_t(cell.x + 1, cell.y + v0 + 0.2), _iso_t(cell.x, cell.y + v0 + 0.2)]), col)
		var rim := v0 if south else v0 + 0.2
		_m.line(_iso_t(cell.x, cell.y + rim), _iso_t(cell.x + 1, cell.y + rim), col.lightened(0.22) if k < 7 else col, 1.6)
		if k == 0:
			_m.line(_iso_t(cell.x, cell.y + rim), _iso_t(cell.x + 1, cell.y + rim), Color("c9a02c"), 2.4)


## 지하철의 계단. up = 땅속에서 올라가는 계단, south = 남쪽으로 오르거나 내려가요
func _metro_stairs(cell: Vector2i, up: bool, south: bool) -> void:
	if not up and _plated(cell):
		_metro_plate(cell, true)
		return
	if not up:
		_metro_down(cell, south, 1)
		return
	var x := float(cell.x)
	var y := float(cell.y)
	for i in 6:
		var v := i / 6.0
		var col := Color("9a978e").lightened(0.035 * i)
		if south:
			_slab(x, y + v, x + 1.0, y + v + 1.0 / 6.0, 0.0, (i + 1) * 6.0, col)
		else:
			_slab(x, y + 1.0 - v - 1.0 / 6.0, x + 1.0, y + 1.0 - v, 0.0, (i + 1) * 9.0, col)
	# 위에서 새어 드는 빛
	if not south:
		_m.poly_c(PackedVector2Array([_iso_t(x, y) - Vector2(0, 54), _iso_t(x + 1, y) - Vector2(0, 54), _iso_t(x + 1, y + 1), _iso_t(x, y + 1)]), PackedColorArray([Color(0.8, 0.9, 1.0, 0.3), Color(0.8, 0.9, 1.0, 0.3), Color(0.8, 0.9, 1.0, 0.0), Color(0.8, 0.9, 1.0, 0.0)]))


## 입구 팻말의 글씨
func _metro_sign(cell: Vector2i, h: float, alpha: float) -> void:
	var stop: bool = world.plan != null and world.plan.stops.has(world.sector_key(cell))
	var e := Art.at("metrologo" if stop else "exitsign")
	for right: bool in [false, true]:
		var a := _iso_t(cell.x + 0.12, cell.y + 0.88) if not right else _iso_t(cell.x + 0.88, cell.y + 0.88)
		var b := _iso_t(cell.x + 0.88, cell.y + 0.88) if not right else _iso_t(cell.x + 0.88, cell.y + 0.12)
		var top := Vector2(0, -h - 74.5)
		var foot := Vector2(0, -h - 56.0)
		_m.quad(e, PackedVector2Array([a + top, b + top, b + foot, a + foot]), PackedVector2Array([Vector2.ZERO, Vector2(e[2].x, 0), e[2], Vector2(0, e[2].y)]), Color(1, 1, 1, alpha).darkened(0.18 if right else 0.0))


## 들어가 있는 건물의 문. 닫힌 문은 문짝이 서 있고, 열린 문은 문틀만 있어요.
## 감방의 쇠창살. 문이면 칸 가운데의 문짝, 아니면 붙박이 (prison.gd)
func _draw_bars(cell: Vector2i, door: bool, closed: bool) -> void:
	var x := float(cell.x)
	var y := float(cell.y)
	var iron := Color("59615f")
	var rust := Color("6b5648")
	var gone := world.broken_doors.has(cell)
	_slab(x, y + 0.44, x + 1.0, y + 0.56, 0.0, 3.0, Color("73756e"))
	if door and not closed:
		var high := 0.0 if not gone else 3.0
		for i in 6:
			_slab(x + 0.06, y + 0.52 - 0.09 * i, x + 0.11, y + 0.56 - 0.09 * i, high, 46.0, rust if i % 3 == 1 else iron)
		_slab(x + 0.05, y, x + 0.12, y + 0.56, 43.0, 46.0, iron)
	else:
		for i in 7:
			_slab(x + 0.05 + 0.145 * i, y + 0.48, x + 0.09 + 0.145 * i, y + 0.52, 3.0, 48.0, rust if (i + cell.x) % 4 == 1 else iron)
		_slab(x, y + 0.46, x + 1.0, y + 0.54, 24.0, 27.0, iron.lightened(0.05))
		if door:
			_slab(x + 0.72, y + 0.42, x + 0.9, y + 0.6, 20.0, 31.0, Color("3c423f"))
	_slab(x, y + 0.45, x + 1.0, y + 0.55, 48.0, 52.0, iron.darkened(0.15))


func _draw_door(cell: Vector2i, closed: bool) -> void:
	if world.grilles.has(cell):
		_draw_bars(cell, true, closed)
		return
	if cell.y < 0 and Subway.train_row(world.plan, cell) >= 0:
		_train(cell, "d" if closed else "o")
		return
	var x := float(cell.x)
	var y := float(cell.y)
	# 양옆이 벽이면 문이 가로(x)로 놓인 거예요.
	var along_x := not world.walkable(cell + Vector2i.LEFT, 0) and not world.walkable(cell + Vector2i.RIGHT, 0)
	var frame := Color("4a3824")
	var leaf := Color("9a6a3a")
	if _open >= 0 and Art.ready():
		var look := _look_at(cell + (Vector2i.DOWN if along_x else Vector2i.RIGHT))
		if not look.is_empty():
			frame = Color(String(look["cap"]))
			leaf = Color(String(look.get("trim", look["paint"]))).lerp(Color("6a5a4a"), 0.45)
	if world.broken_doors.has(cell):
		leaf = leaf.lerp(Color("4a3a2a"), 0.6)
	if along_x:
		_slab(x, y + 0.3, x + 0.12, y + 0.7, 0.0, 40.0, frame)
		if closed:
			_slab(x + 0.12, y + 0.42, x + 0.88, y + 0.58, 0.0, 36.0, leaf)
		elif not world.broken_doors.has(cell):
			_slab(x + 0.12, y + 0.58, x + 0.24, y + 1.0, 0.0, 36.0, leaf)
		_slab(x + 0.88, y + 0.3, x + 1.0, y + 0.7, 0.0, 40.0, frame)
	else:
		_slab(x + 0.3, y, x + 0.7, y + 0.12, 0.0, 40.0, frame)
		if closed:
			_slab(x + 0.42, y + 0.12, x + 0.58, y + 0.88, 0.0, 36.0, leaf)
		elif not world.broken_doors.has(cell):
			_slab(x + 0.58, y + 0.12, x + 1.0, y + 0.24, 0.0, 36.0, leaf)
		_slab(x + 0.3, y + 0.88, x + 0.7, y + 1.0, 0.0, 40.0, frame)


func _draw_furniture(cell: Vector2i, alpha := 1.0) -> void:
	var f: Dictionary = world.furniture.get(cell, {})
	if f.is_empty():
		return
	var rot: int = f["rot"]
	var root := Plants.root(cell, f)
	var whole: Dictionary = world.furniture.get(root, {}) if root != cell else f
	if Plants.is_machine(whole.get("type", "")):
		var dull := 1.0 if not whole["searched"] or Buildings.FURNITURE[whole["type"]]["loot"] == "" else 0.88
		Plants.draw(self, cell, root, whole["type"], int(whole["rot"]), Color(dull, dull, dull, alpha))
		return
	var pic := Wares.art(world, cell, f, rot) if Art.ready() else ""
	if Art.ready() and Art.has(pic):
		# 다 뒤진 가구는 조금 어두워요.
		var tone := 1.0 if not f["searched"] or Buildings.FURNITURE[f["type"]]["loot"] == "" else 0.84
		if f["type"] == "stall" and Region._hash(cell.x * 3, cell.y * 7) % 3 == 0:
			pic = "f_stallb/%d" % rot               # 문이 닫힌 칸
		_prop_art(pic, _iso_t(cell.x + 0.5, cell.y + 0.5), Color(tone, tone, tone))
		if infants != null and Infants.BEDS.has(f["type"]):
			infants.draw_in(self, cell, f["type"])
		return
	if not FURN_ART.has(f["type"]):
		return
	# 조각마다 칸 안의 자리를 구한 다음, 뒤에 있는 것부터 그려요.
	var parts: Array[Array] = []
	for p: Array in FURN_ART[f["type"]]:
		var u0: float = p[0]
		var v0: float = p[1]
		var u1: float = p[2]
		var v1: float = p[3]
		var r: Array
		match rot:
			0: r = [u0, v0, u1, v1]
			2: r = [u0, 1.0 - v1, u1, 1.0 - v0]
			3: r = [v0, u0, v1, u1]
			_: r = [1.0 - v1, u0, 1.0 - v0, u1]
		parts.append([r[0], r[1], r[2], r[3], p[4], p[5], p[6]])
	parts.sort_custom(func(a: Array, b: Array) -> bool:
		var ka: float = a[0] + a[1] + a[2] + a[3] + float(a[4]) * 0.02
		var kb: float = b[0] + b[1] + b[2] + b[3] + float(b[4]) * 0.02
		return ka < kb)
	var shade := 1.0 if not f["searched"] or Buildings.FURNITURE[f["type"]]["loot"] == "" else 0.88
	for p in parts:
		var col := Color(String(p[6]))
		_slab(cell.x + p[0], cell.y + p[1], cell.x + p[2], cell.y + p[3], p[4], p[5], Color(col.r * shade, col.g * shade, col.b * shade))


## 창문 상태: 0 = 어두움, 1 = 희미한 불빛, 2 = 판자로 막음, 3 = 깨짐. 전기가 끊긴 도시라 불빛은 드물어요.
func _lit(x: int, y: int, row: int) -> int:
	var h := Region._hash(x * 3 + row, y * 5 - row) % 40
	if h == 0:
		return 1
	return 2 if h < 8 else (3 if h < 15 else 0)


func _draw_window(a: Vector2, b: Vector2, h: float, k0: float, k1: float, lit: int, alpha: float) -> void:
	var col := Color("a88a4a") if lit == 1 else (Color("0d0e11") if lit == 3 else Color("1e2126"))
	var p0 := a.lerp(b, 0.26)
	var p1 := a.lerp(b, 0.74)
	_m.poly(PackedVector2Array([
		p0 - Vector2(0, h * k1), p1 - Vector2(0, h * k1),
		p1 - Vector2(0, h * k0), p0 - Vector2(0, h * k0),
	]), Color(col, alpha))
	if lit == 2:
		var wood := Color(Color("6b5238"), alpha)
		for k: float in [0.2, 0.5, 0.8]:
			var up := Vector2(0, h * lerpf(k0, k1, k))
			_m.line(p0 - up - Vector2(0, 2), p1 - up + Vector2(0, 2), wood, 4.0)
	elif lit == 3:
		# 틀에 남은 유리 조각
		var glass := Color(0.55, 0.62, 0.66, 0.55 * alpha)
		var top := Vector2(0, h * k1)
		var low := Vector2(0, h * k0)
		_m.line(p0 - top, p0.lerp(p1, 0.35) - top.lerp(low, 0.4), glass, 1.5)
		_m.line(p1 - low, p0.lerp(p1, 0.6) - low.lerp(top, 0.35), glass, 1.5)


## 벽 한 면: 아래로 갈수록 때가 타고, 군데군데 빗물 자국과 담쟁이가 있어요.
func _draw_wall(p: Vector2, q: Vector2, h: float, col: Color, alpha: float, salt: int) -> void:
	var up := Vector2(0, h)
	var hi := Color(col, alpha)
	var lo := Color(col.darkened(0.42), alpha)
	_m.poly_c(PackedVector2Array([p - up, q - up, q, p]), PackedColorArray([hi, hi, lo, lo]))
	var h2 := Region._hash(salt, salt * 7 + 3)
	if h2 % 5 == 0:
		var at := p.lerp(q, 0.12) - up
		_m.line(at, at + Vector2(0, h * (0.35 + float(h2 % 7) * 0.08)), Color(0, 0, 0, 0.16 * alpha), 4.0)
	if h2 % 17 == 0 and world.season != 3:
		for i in 7:
			var k := float((h2 >> i) % 9) / 9.0
			_m.circle(p.lerp(q, 0.08 + k * 0.2) - Vector2(0, h * float(i) * 0.1), 5.0 - i * 0.35, Color(0.17, 0.22, 0.11, 0.85 * alpha))


## 울타리(F)와 바리케이드(B)를 그려요. 옆 칸의 벽 쪽으로 판자가 이어져요.
func _draw_fence(cell: Vector2i, t: String) -> void:
	var barricade := t == "B"
	if barricade and not world.snares.is_empty() and world.snares.has(cell):
		return                             # 모래주머니 같은 것은 snares.gd가 그려요
	var fh := 26.0 if barricade else 22.0
	var wood := Color("d8b47c") if barricade else Color("b5814a")
	var joins := "FBJ#H" if barricade else "FBJ"
	if barricade:
		# 부서질수록 어두워져요.
		var hp: float = minf(1.0, world.barricade_hp.get(cell, WorldMap.BARRICADE_HP) / WorldMap.BARRICADE_HP)
		wood = wood.darkened(0.45 * (1.0 - hp))
	var c := _iso_t(cell.x + 0.5, cell.y + 0.5)
	var any := false
	if not barricade and world.plan != null and world.plan.ports.has(Vector2i(cell.x >> 6, cell.y >> 6)):
		_chain_fence(cell, c)
		return
	if Art.ready() and not barricade:
		_fence_art(cell, c)
		return
	# 뒤쪽 조각부터 그려요.
	for dir: Vector2i in [Vector2i(0, -1), Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, 1)]:
		if not joins.contains(world.tile_at(cell + dir)):
			continue
		any = true
		var end := _iso_t(cell.x + 0.5 + dir.x * 0.5, cell.y + 0.5 + dir.y * 0.5)
		var shade := wood.darkened(0.25) if dir.x != 0 else wood
		_m.poly(PackedVector2Array([
			c - Vector2(0, fh), end - Vector2(0, fh), end, c,
		]), shade)
		_m.line(c - Vector2(0, fh), end - Vector2(0, fh), wood.lightened(0.25), 2.0)
		_m.line(c - Vector2(0, fh * 0.45), end - Vector2(0, fh * 0.45), wood.darkened(0.45), 1.5)
		if barricade:
			# 엇갈려 덧댄 판자
			_m.line(c - Vector2(0, fh * 0.9), end - Vector2(0, fh * 0.1), wood.darkened(0.5), 2.5)
	if barricade and not any:
		# 이어질 벽이 없으면 양쪽으로 짧게 세워요.
		for dir: Vector2 in [Vector2(-0.35, 0), Vector2(0.35, 0), Vector2(0, -0.35), Vector2(0, 0.35)]:
			var end := _iso_t(cell.x + 0.5 + dir.x, cell.y + 0.5 + dir.y)
			_m.poly(PackedVector2Array([
				c - Vector2(0, fh), end - Vector2(0, fh), end, c,
			]), wood.darkened(0.15))
	_m.line(c, c - Vector2(0, fh + 5), wood.darkened(0.5), 4.0)


## 공항과 군부대와 감옥과 본부의 울타리: 사람 키보다 조금 높은 쇠그물에 가시철사
func _chain_fence(cell: Vector2i, c: Vector2) -> void:
	const HIGH := 66.0
	var iron := Color("9aa3a6")
	for part: Array in [[Vector2i(0, -1), 0.0], [Vector2i(-1, 0), 0.5], [Vector2i(1, 0), 0.0], [Vector2i(0, 1), 0.5]]:
		if not "FBJ".contains(world.tile_at(cell + part[0])):
			continue
		var d: Vector2i = part[0]
		var e := _iso_t(cell.x + 0.5 + d.x * 0.5, cell.y + 0.5 + d.y * 0.5)
		var tone := iron if d.x != 0 else iron.darkened(0.18)
		_m.poly(PackedVector2Array([c - Vector2(0, HIGH), e - Vector2(0, HIGH), e, c]), Color(0.52, 0.57, 0.59, 0.2))
		for i in 7:                          # 엇갈린 그물눈
			var z := i * HIGH / 6.0
			var up := minf(HIGH, z + 17.0)
			var k := (up - z) / 17.0
			_m.line(c - Vector2(0, z), c.lerp(e, k) - Vector2(0, up), Color(tone, 0.55), 1.0)
			_m.line(e - Vector2(0, z), e.lerp(c, k) - Vector2(0, up), Color(tone, 0.55), 1.0)
		_m.line(c - Vector2(0, HIGH), e - Vector2(0, HIGH), tone.lightened(0.15), 2.4)
		_m.line(c - Vector2(0, 3), e - Vector2(0, 3), tone.darkened(0.2), 1.6)
		for i in 2:                          # 맨 위에 감아 둔 가시철사
			var q := c.lerp(e, i * 0.5 + 0.25) - Vector2(0, HIGH + 7.0)
			_m.line(q + Vector2(-5, 6), q + Vector2(-2, -6), tone.lightened(0.25), 1.2)
			_m.line(q + Vector2(-2, -6), q + Vector2(5, 5), tone.lightened(0.05), 1.2)
	if posmod(cell.x + cell.y, 3) == 0:
		_m.line(c, c - Vector2(0, HIGH + 13.0), iron.darkened(0.25), 3.6)
		_m.line(c + Vector2(-1, 0), c - Vector2(1, HIGH + 13.0), iron.lightened(0.2), 1.2)


func _fence_art(cell: Vector2i, c: Vector2) -> void:
	var var_id := Region._hash(cell.x >> 4, cell.y >> 4) % 3      # 한 집의 담은 같은 모양이에요
	# 그림은 한 칸 길이라서, 이어지는 쪽 절반씩만 그려요. [방향, 면, 그림의 앞쪽 절반인지]
	for part: Array in [[Vector2i(0, -1), "r", false], [Vector2i(-1, 0), "l", true], [Vector2i(1, 0), "l", false], [Vector2i(0, 1), "r", true]]:
		if not "FBJ".contains(world.tile_at(cell + part[0])):
			continue
		var slope := 0.5 if part[1] == "l" else -0.5
		var from := 0.0 if part[2] else 0.5
		_m.face(Art.at("fence%d" % var_id), c + Vector2(-16, -16.0 * slope), slope, from * 32.0, 0.0, Color.WHITE.darkened(0.25 if part[1] == "r" else 0.03), from, from + 0.5)
	_m.grain(Art.at("grain"), c + Vector2(-2, -31), c + Vector2(2, -31), c + Vector2(2, 0), c + Vector2(-2, 0), [Color("776650"), Color("bdb7a4"), Color("5a4c3c")][var_id], var_id)


## 칸 한가운데에 놓인 상자 모양 하나를 그려요. r = 반지름(칸 단위), h = 높이
func _draw_box(cx: float, cy: float, r: float, h: float, base: Color) -> void:
	var n := _iso_t(cx - r, cy - r)
	var e := _iso_t(cx + r, cy - r)
	var s := _iso_t(cx + r, cy + r)
	var w := _iso_t(cx - r, cy + r)
	var up := Vector2(0, -h)
	if Art.ready():
		_box_art([n, e, s, w], Vector2.ZERO, up, base, int(cx * 13.0 + cy * 29.0))
		return
	_m.poly(PackedVector2Array([w + up, s + up, s, w]), base.darkened(0.25))
	_m.poly(PackedVector2Array([s + up, e + up, e, s]), base.darkened(0.45))
	_m.poly(PackedVector2Array([n + up, e + up, s + up, w + up]), base)


## 거점 시설: 작업대, 발전기, 텃밭
func _draw_facility(cell: Vector2i, t: String) -> void:
	if t in ["Q", "I"]:
		Woods.draw_camp(self, cell, world.facilities.get(cell, {}))
		return
	if t == "U":
		if world.facilities.has(cell):
			Fixture.draw(self, cell, world.facilities[cell])
		return
	var cx := cell.x + 0.5
	var cy := cell.y + 0.5
	var f: Dictionary = world.facilities.get(cell, {})
	var top := _iso_t(cx, cy)
	var art := Art.ready()
	match t:
		"W":
			if art:
				_prop_art("s_W/0", top)
				if f.get("powered", false):
					_m.circle(top + Vector2(8, -27), 2.0, Color("8fd0ff"))
			else:
				_draw_box(cx, cy, 0.38, 18.0, Color("a57c4e"))
				# 작업대 위의 연장. 전기가 들어오면 파랗게 빛나요.
				var tool_col := Color("6fc3ff") if f.get("powered", false) else Color("c9ccd1")
				_m.line(top + Vector2(-8, -20), top + Vector2(6, -17), tool_col, 3.0)
				_m.circle(top + Vector2(8, -21), 3.0, tool_col)
			if f.get("powered", false):
				var at := top + Vector2(-16, -34)
				_m.rect(Rect2(at, Vector2(32, 5)), Color(0, 0, 0, 0.6))
				_m.rect(Rect2(at + Vector2(1, 1), Vector2(30.0 * f.get("progress", 0.0), 3)), Color("6fc3ff"))
		"G":
			if art:
				Power.draw(self, cell, f)
				return
			var on: bool = f.get("on", false)
			# 켜져 있으면 덜덜 떨려요.
			var shake := sin(_time * 40.0) * 0.012 if on else 0.0
			_draw_box(cx + shake, cy, 0.34, 24.0, Color("5a5f66"))
			_m.line(top + Vector2(-12, -14), top + Vector2(4, -6), Color("f2c94c"), 3.0)
			_m.circle(top + Vector2(0, -30), 4.0, Color("6fdc6f") if on else Color("70757c"))
			if on:
				# 연기
				for i in 3:
					var k := fmod(_time * 0.8 + i * 0.33, 1.0)
					_m.circle(top + Vector2(10 + sin(k * 6.0) * 3.0, -28 - k * 26.0), 3.0 + k * 3.0, Color(0.8, 0.8, 0.8, 0.35 * (1.0 - k)))
		"L":
			if art:
				_prop_art("s_L/0", top)
			else:
				_draw_box(cx, cy, 0.08, 16.0, Color("6c757c"))
			# 남쪽으로 기울어진 검푸른 판
			var a := _iso_t(cx - 0.45, cy - 0.35) - Vector2(0, 30)
			var b := _iso_t(cx + 0.45, cy - 0.35) - Vector2(0, 30)
			var c := _iso_t(cx + 0.45, cy + 0.35) - Vector2(0, 14)
			var d := _iso_t(cx - 0.45, cy + 0.35) - Vector2(0, 14)
			_m.poly(PackedVector2Array([a, b, c, d]), Color("24406b"))
			for k: float in [0.33, 0.66]:
				_m.line(a.lerp(b, k), d.lerp(c, k), Color("8fb0d8"), 1.0)
			_m.line(a.lerp(d, 0.5), b.lerp(c, 0.5), Color("8fb0d8"), 1.0)
			for side: Array in [[a, b], [b, c], [c, d], [d, a]]:
				_m.line(side[0], side[1], Color("c5ccd1"), 1.5)
		"A":
			if art:
				_prop_art("s_A/0", top)
			else:
				_draw_box(cx, cy, 0.3, 14.0, Color("5a5f66"))
			var on: bool = f.get("powered", false)
			var way := Vector2.from_angle(f.get("aim", 0.8))
			_obox(Vector2(cx, cy), way, -0.16, 0.16, -0.14, 0.14, 14.0, 27.0, Color("4a5236"))
			var muzzle := _iso_t(cx + way.x * 0.5, cy + way.y * 0.5) - Vector2(0, 21)
			_m.line(top - Vector2(0, 21) + (muzzle - top + Vector2(0, 21)) * 0.3, muzzle, Color("1c1d20"), 4.0)
			_m.circle(top - Vector2(0, 30), 2.5, Color("70757c") if not on else (Color("6fdc6f") if player.stash_ammo > 0 else Color("ff6b5e")))
		"S":
			if art:
				_prop_art("s_S/0", top)
			else:
				_draw_box(cx, cy, 0.46, 20.0, Color("b48a58"))
				# 줄무늬 천막
				for i in 4:
					var a := top + Vector2(-26 + i * 13, -44 + absf(i - 1.5) * 2.0)
					_m.poly(PackedVector2Array([a, a + Vector2(13, 0), a + Vector2(13, 9), a + Vector2(0, 9)]),
						Color("d9534f") if i % 2 == 0 else Color("f1ede4"))
				_m.line(top + Vector2(-26, -22), top + Vector2(-26, -42), Color("5a4630"), 2.0)
				_m.line(top + Vector2(26, -22), top + Vector2(26, -42), Color("5a4630"), 2.0)
			# 진열한 물건이 있으면 판 위에 작은 상자들이 보여요.
			var shown := 0
			for item: String in f.get("stock", {}):
				shown += f["stock"][item]
			for i in mini(shown, 4):
				if art:
					_m.rect(Rect2(top + Vector2(-15 + i * 8, -24 + i * 2), Vector2(6, 5)), [Color("8a6a42"), Color("6f4038"), Color("5a6a4c"), Color("93835c")][i])
					_m.rect(Rect2(top + Vector2(-15 + i * 8, -25 + i * 2), Vector2(6, 2)), [Color("a98556"), Color("8a5548"), Color("70825f"), Color("b0a077")][i])
					continue
				_m.rect(Rect2(top + Vector2(-16 + i * 9, -27), Vector2(6, 6)), Color("f2c94c"))
		"K":
			var left: float = f.get("feed", 0.0)
			if art and Art.beasts != null:
				_m.poly(_ellipse(top + Vector2(2, 2), 25.0, 11.0), Color(0, 0, 0, 0.3))
				for lay: Array in Art.layers("trough", "full" if left >= 0.5 else "empty", 0):
					_m.sprite(lay[1], top, Color.WHITE)
			else:
				_draw_box(cx, cy, 0.4, 12.0, Color("8a6238") if left < 0.5 else Color("c2a04e"))
		"C":
			if art and Art.has("h_stove/0"):
				_prop_art("h_stove/0", top)
			else:
				_draw_box(cx, cy, 0.36, 17.0, Color("7c706a"))
				_draw_box(cx, cy, 0.2, 21.0, Color("3a3634"))
			if int(f.get("heat", 0)) > 0:
				_m.circle(top + Vector2(0, -21), 9.0, Color(1.0, 0.45, 0.12, 0.35))
				for i in 9:
					var k := fmod(_time * 1.2 + i * 0.117, 1.0)
					_m.circle(top + Vector2(sin(i * 2.1 + _time * 5.0) * 5.0 * (1.0 - k), -21 - k * 25.0), 6.4 * (1.0 - k * 0.85), Color(1.0, 0.8 - 0.5 * k, 0.22, 0.8 * (1.0 - k)))
		"V":
			var full: float = float(f.get("water", 0.0)) / Homestead.BARREL
			if art and Art.has("h_barrel/0"):
				_prop_art("h_barrel/0", top)
				if full > 0.05:
					_m.poly(_ellipse(top - Vector2(0, 26), 11.0, 5.4), Color("7ab0cc"))
					_m.line(top + Vector2(-6, -27), top + Vector2(1, -28), Color(1, 1, 1, 0.5), 1.2)
			else:
				_m.poly(_ellipse(top + Vector2(0, 1), 17.0, 8.0), Color(0, 0, 0, 0.35))
				for i in 6:
					_m.poly(_ellipse(top - Vector2(0, i * 5.0), 14.0, 7.0), Color("3f6a8a").darkened(0.35 - i * 0.05))
				_m.poly(_ellipse(top - Vector2(0, 27), 14.0, 7.0), Color("2c4a62"))
				_m.poly(_ellipse(top - Vector2(0, 26), 11.5, 5.6), Color("7ab0cc") if full > 0.05 else Color("20303c"))
		"N" when art and Art.has("h_chest/0"):
			_prop_art("h_chest/0", top)
		"N":
			_draw_box(cx, cy, 0.4, 20.0, Color("8a6238"))
			_m.line(_iso_t(cx - 0.4, cy + 0.4) - Vector2(0, 14), _iso_t(cx + 0.4, cy + 0.4) - Vector2(0, 14), Color("4a3420"), 1.6)
			_m.rect(Rect2(_iso_t(cx, cy + 0.4) - Vector2(2, 16), Vector2(4, 5)), Color("c9b060"))
		"E":
			if art and Art.has("h_fridge/0"):
				_prop_art("h_fridge/0", top)
			else:
				_draw_box(cx, cy, 0.34, 46.0, Color("dfe3e4"))
				_m.line(_iso_t(cx - 0.34, cy + 0.34) - Vector2(0, 30), _iso_t(cx + 0.34, cy + 0.34) - Vector2(0, 30), Color("8a9094"), 1.4)
			_m.circle(_iso_t(cx + 0.2, cy + 0.34) - Vector2(0, 38), 1.5, Color("6fdc6f") if f.get("powered", false) else Color("5a3a36"))
		"Z":
			if art and Art.has("h_bank/0"):
				_prop_art("h_bank/0", top)
			else:
				_draw_box(cx, cy, 0.4, 20.0, Color("4a5560"))
			for k in 3:
				var at := _iso_t(cx - 0.22 + k * 0.22, cy + 0.4) - Vector2(0, 11)
				_m.line(at + Vector2(0, 5), at - Vector2(0, 5), Color("6fdc6f") if f.get("charge", 0.0) > BaseSim.BANK * (0.05 + k * 0.33) else Color("2a3036"), 2.6)
		"O" when art and Art.has("h_phono/0"):
			_prop_art("h_phono/0", top)
			if f.get("powered", false):
				_m.circle(top + Vector2(15, -17), 1.4, Color("ffd27a"))
		"O":
			_draw_box(cx, cy, 0.36, 24.0, Color("6a4430"))
			_m.poly(_ellipse(top - Vector2(0, 26), 13.0, 6.5), Color("16171a"))
			_m.poly(_ellipse(top - Vector2(0, 26), 4.0, 2.0), Color("c8a050") if f.get("powered", false) else Color("6a6458"))
			_m.line(top + Vector2(12, -30), top + Vector2(4, -27), Color("b8bcc0"), 1.6)
		"Y":
			var a := _iso_t(cx - 0.4, cy - 0.1)
			var b := _iso_t(cx + 0.4, cy - 0.1)
			var made := art and Art.has("h_rack/0")
			if made:
				_prop_art("h_rack/0", top)
			else:
				for q: Vector2 in [a, b]:
					_m.line(q, q - Vector2(0, 40), Color("7d5a3a"), 3.0)
				_m.line(a - Vector2(0, 39), b - Vector2(0, 39), Color("8a6a48"), 2.4)
			var hung: Array = f.get("jobs", [])
			for i in hung.size():
				var at := a.lerp(b, (i + 0.7) / (Homestead.STACK + 0.4)) - Vector2(0, 38)
				_m.line(at, at + Vector2(0, 13), Color("8a3a2a") if hung[i][0] in ["jerky", "driedfish"] else Color("c87a3a"), 4.0)
			if not made:
				var jar := _iso_t(cx, cy + 0.22)
				_m.poly(_ellipse(jar - Vector2(0, 7), 9.0, 9.0), Color("5a3226"))
				_m.poly(_ellipse(jar - Vector2(0, 14), 7.0, 3.4), Color("7a4a36"))
		"D":
			if art:
				_prop_art("s_D/0", top, Color.WHITE, Color("7f9a78") if f.get("resident", "") != "" else Color("85888c"))
			else:
				_draw_box(cx, cy, 0.4, 8.0, Color("7d5a3a"))
				# 이불과 베개. 주민이 살면 이불이 초록색이에요.
				var blanket := Color("5fae6a") if f.get("resident", "") != "" else Color("8a8f98")
				_m.poly(PackedVector2Array([
					_iso_t(cx - 0.3, cy - 0.1) - Vector2(0, 10), _iso_t(cx + 0.3, cy - 0.1) - Vector2(0, 10),
					_iso_t(cx + 0.3, cy + 0.32) - Vector2(0, 10), _iso_t(cx - 0.3, cy + 0.32) - Vector2(0, 10),
				]), blanket)
				_m.circle(_iso_t(cx, cy - 0.24) - Vector2(0, 11), 5.0, Color("f1ede4"))
		"P":
			if art:
				Farm.draw(self, f, cx, cy, top)
				return
			_draw_box(cx, cy, 0.42, 6.0, Color("6b4a2b"))
			var ready: int = f.get("ready", 0)
			# 새싹은 늘 있고, 수확할 게 있으면 붉은 열매가 달려요.
			for i in 4:
				var p := _iso_t(cx - 0.2 + 0.4 * (i % 2), cy - 0.2 + 0.4 * (i / 2)) - Vector2(0, 8)
				_m.line(p, p - Vector2(0, 7), Color("4fae4a"), 2.0)
				_m.circle(p - Vector2(0, 8), 2.5, Color("6fcf5a"))
				if i < ready * 2:
					_m.circle(p - Vector2(2, 5), 2.5, Color("e2513c"))


## 바닥에 깔린 덫
func _draw_traps() -> void:
	for cell: Vector2i in world.snares:
		if world.snares[cell]["k"] == "pit" and _view.has_point(_iso_t(cell.x + 0.5, cell.y + 0.5)):
			Snares.draw(self, cell, true)
	for cell: Vector2i in world.traps:
		var c := _iso_t(cell.x + 0.5, cell.y + 0.5)
		if not _view.has_point(c):
			continue
		if Art.ready():
			_prop_art("s_trap/0", c, Color.WHITE if world.traps[cell] > 1 else Color(0.7, 0.55, 0.5))
			continue
		draw_colored_polygon(_ellipse(c, 16.0, 8.0), Color(0.1, 0.1, 0.1, 0.55))
		var uses: int = world.traps[cell]
		for i in 6:
			var ang := TAU * i / 6.0
			var p := c + Vector2(cos(ang) * 10.0, sin(ang) * 5.0)
			var col := Color("c9ccd1") if i < uses * 2 else Color("5a5f66")
			draw_colored_polygon(PackedVector2Array([p + Vector2(-2, 0), p + Vector2(2, 0), p + Vector2(0, -8)]), col)


## 상인과 가판대
func _draw_trader(cell: Vector2i) -> void:
	var cx := cell.x + 0.5
	var cy := cell.y + 0.5
	# 상인이 가판대 뒤에 서 있어요.
	if Art.ready():
		var salt := Region._hash(cell.x, cell.y)
		_person_art(Folk.who(salt), Art.tints(_faded([Color("4f7396"), Color("7a5a48"), Color("5a6b4e")][salt % 3], 0.2, 1.0), Folk.skin(salt), Color("5a5046"), Color("2b2a2a"), Folk.hair(salt)),
			Vector2(cx - 0.3, cy - 0.3) * WorldMap.TILE, 0.0, Vector2(0, 1), 0.0, false, false, "", 0.0, 0.0)
	else:
		_draw_person(Vector2(cx - 0.18, cy - 0.18) * WorldMap.TILE, 0.0, Vector2(0, 1), 0.0, false, false,
			"", TRADER_LOOK, 0.0)
	if Art.ready():
		_prop_art("s_T/0", _iso_t(cx, cy))
		var glint := _iso_t(cx - 0.18, cy - 0.18) - Vector2(0, 62.0 + sin(_time * 3.0) * 2.0)
		_m.circle(glint, 3.0, Color("d9b14c"))
		return
	var r := 0.4
	var h := 17.0
	var base := Color("7a5636")
	var n := _iso_t(cx - r + 0.2, cy - r + 0.2)
	var e := _iso_t(cx + r, cy - r + 0.2)
	var s := _iso_t(cx + r, cy + r)
	var w := _iso_t(cx - r + 0.2, cy + r)
	var up := Vector2(0, -h)
	_m.poly(PackedVector2Array([w + up, s + up, s, w]), base.darkened(0.2))
	_m.poly(PackedVector2Array([s + up, e + up, e, s]), base.darkened(0.4))
	_m.poly(PackedVector2Array([n + up, e + up, s + up, w + up]), base.lightened(0.1))
	# 머리 위 노란 표시: 거래할 수 있는 사람
	var mark := _iso_t(cx - 0.18, cy - 0.18) - Vector2(0, 60.0 + sin(_time * 3.0) * 2.0)
	_m.circle(mark, 5.0, Color("f2c94c"))
	_m.circle(mark, 2.2, Color("8a6a1e"))


## 뒤질 수 있는 상자. 지상은 나무 상자, 지붕은 파란 보급 상자예요.
func _draw_crate(cell: Vector2i, level: int, alpha: float) -> void:
	var pile: Dictionary = world.loot[Vector3i(cell.x, cell.y, level)]
	var searched: bool = pile["searched"]
	if pile["items"].has("drop"):
		# 바닥에 내려놓은 짐
		if _timbers.any(func(t: Dictionary) -> bool: return t["spot"] == cell and t["age"] < Lumber.LAND):
			return                         # 아직 넘어가는 중이에요
		var c := _iso_t(cell.x + 0.5, cell.y + 0.5) - Vector2(0, world.lift_of(level) * WorldMap.LOW_H)
		if Art.ready() and int(pile["items"].get("log", 0)) > 0 and Art.has("o_logs4/0"):
			Lumber.draw_pile(self, c, cell, pile["items"], alpha)
			return
		if Art.ready():
			_prop_art("s_drop/0", c, Color(1, 1, 1, alpha))
			return
		_m.poly(_ellipse(c + Vector2(1, 2), 13.0, 6.0), Color(0, 0, 0, 0.3 * alpha))
		_m.poly(_ellipse(c + Vector2(-3, -4), 9.0, 6.5), Color(Color("6b5a3e"), alpha))
		_m.poly(_ellipse(c + Vector2(6, -2), 6.0, 4.5), Color(Color("4f5a48"), alpha))
		return
	var base: Color = [Color("9a7445"), Color("4d86a0"), Color("c9a227")][Sector.grade(level)]
	if Art.ready() and level == 0 and world.tile_at(cell) == "~":
		# 물에 떠 있는 짐: 아래쪽은 잠기고 물결에 흔들려요
		var float_at := _iso_t(cell.x + 0.5, cell.y + 0.5) + Vector2(sin(_time * 0.7 + cell.x) * 2.0, 5.0 + sin(_time * 1.3 + cell.y) * 1.6)
		_prop_art("s_crate/0", float_at, Color(1, 1, 1, alpha), _faded(base, 0.35, 0.95))
		_m.poly(_ellipse(float_at + Vector2(0, 5), 24.0, 9.0), Color(Color("1a3743"), 0.93 * alpha))
		_m.line(float_at + Vector2(-17, 0), float_at + Vector2(15, 1), Color(0.8, 0.9, 0.95, 0.3 * alpha), 1.4)
		return
	if Art.ready():
		var on := _iso_t(cell.x + 0.5, cell.y + 0.5) - Vector2(0, world.lift_of(level) * WorldMap.LOW_H)
		_prop_art("s_crate_open/0" if searched else "s_crate/0", on, Color(1, 1, 1, alpha), _faded(base, 0.35, 0.9 if searched else 1.05))
		if not searched:
			_m.circle(on - Vector2(0, 24), 1.8, Color(1.0, 0.95, 0.6, (0.45 + 0.4 * sin(_time * 4.0 + cell.x)) * alpha))
		return
	if searched:
		base = base.darkened(0.5)
	var lift := Vector2(0, -world.lift_of(level) * WorldMap.LOW_H)
	var h := 6.0 if searched else 15.0
	var r := 0.22
	var cx := cell.x + 0.5
	var cy := cell.y + 0.5
	var n := _iso_t(cx - r, cy - r) + lift
	var e := _iso_t(cx + r, cy - r) + lift
	var s := _iso_t(cx + r, cy + r) + lift
	var w := _iso_t(cx - r, cy + r) + lift
	var up := Vector2(0, -h)
	if Art.ready() and alpha >= 1.0:
		_box_art([n, e, s, w], Vector2.ZERO, up, base, cell.x * 3 + cell.y)
	else:
		_m.poly(PackedVector2Array([w + up, s + up, s, w]), Color(base.darkened(0.25), alpha))
		_m.poly(PackedVector2Array([s + up, e + up, e, s]), Color(base.darkened(0.45), alpha))
		_m.poly(PackedVector2Array([n + up, e + up, s + up, w + up]), Color(base, alpha))
	if not searched:
		_m.line(n.lerp(s, 0.5) + up + Vector2(-7, 0), n.lerp(s, 0.5) + up + Vector2(7, 0), Color(base.darkened(0.5), alpha), 1.5)
		# 안 뒤진 상자는 위에서 작은 빛이 깜빡여요.
		var glow := 0.55 + 0.45 * sin(_time * 4.0 + cell.x)
		_m.circle(n.lerp(s, 0.5) + up - Vector2(0, 12), 2.2, Color(1.0, 0.95, 0.6, glow * alpha))


## 지을 칸을 바닥에 표시해요.
func _draw_build_cursor() -> void:
	if not (player.building or not player.hauling.is_empty()) or player.dead or player.is_busy() or (world.floors.now > 0) != _within:
		return
	if player.level > 0:
		# 옥상: 널빤지가 놓일 칸들
		if player.roof_index == 0:
			var up := Vector2(0, -world.height_of(player.level))
			for c in world.bridge_spot(world.cell_of(player.position), player.facing, player.level, player.bridge_reach()):
				_roof_marks.append(PackedVector2Array([_iso_t(c.x, c.y) + up, _iso_t(c.x + 1, c.y) + up, _iso_t(c.x + 1, c.y + 1) + up, _iso_t(c.x, c.y + 1) + up, _iso_t(c.x, c.y) + up]))
		return
	if player.hauling.is_empty() and (Doors.draw_ghost(self, player.build_list()[player.build_index]) or Decor.draw_ghost(self, player.build_list()[player.build_index]) or Carpentry.draw_ghost(self, player.build_list()[player.build_index])):
		return
	var cell := player.build_cell()
	var t := world.tile_at(cell)
	if not world.is_open(cell) and t != "f" and t != "B":
		return
	var col := Color(1, 1, 1, 0.35)
	if t == "B":
		col = Color(1.0, 0.75, 0.3, 0.6)
	elif not player.hauling.is_empty():
		col = Color(1, 1, 1, 0.45) if Movers.can_put(player) else Color(1.0, 0.3, 0.3, 0.4)
	elif not Masonry.can(player, player.build_list()[player.build_index]["cost"]):
		col = Color(1.0, 0.3, 0.3, 0.4)
	var pts := PackedVector2Array([
		_iso_t(cell.x, cell.y), _iso_t(cell.x + 1, cell.y),
		_iso_t(cell.x + 1, cell.y + 1), _iso_t(cell.x, cell.y + 1),
		_iso_t(cell.x, cell.y),
	])
	draw_polyline(pts, col, 2.0)


# ---------------------------------------------------------------- 사람

func _ellipse(center: Vector2, rx: float, ry: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in 16:
		var ang := TAU * i / 16.0
		pts.append(center + Vector2(cos(ang) * rx, sin(ang) * ry))
	return pts


func _limb(a: Vector2, b: Vector2, col: Color, width: float) -> void:
	_m.line(a, b, col, width)
	_m.circle(a, width * 0.5, col)
	_m.circle(b, width * 0.5, col)


const PLAYER_LOOK := {
	"skin": Color("e8b896"), "shirt": Color("c94f3d"), "pants": Color("2f3b52"),
	"shoes": Color("1b1b1f"), "hair": Color("2a1d14"), "pack": true,
}
const TRADER_LOOK := {
	"skin": Color("d9a47c"), "shirt": Color("3f78b5"), "pants": Color("4a4036"),
	"shoes": Color("1b1b1f"), "hair": Color("6b6b6b"), "pack": false,
}
const RAIDER_DOWN := {
	"skin": Color("c99b78"), "shirt": Color("26262b"), "pants": Color("1c1c20"),
	"shoes": Color("0f0f12"), "hair": Color("a3261f"), "pack": false,
}
const CLIMBER_LOOK := {
	"skin": Color("9a86b8"), "shirt": Color("4b3f66"), "pants": Color("2c2838"),
	"shoes": Color("1e1b26"), "hair": Color("241d33"), "pack": false,
}
const BRUTE_LOOK := {
	"skin": Color("a08a72"), "shirt": Color("7a2f2a"), "pants": Color("3a2a26"),
	"shoes": Color("1f1715"), "hair": Color("2b1d18"), "pack": false,
}
const ZOMBIE_LOOK := {
	"skin": Color("8fa67a"), "shirt": Color("5c6156"), "pants": Color("3b3a33"),
	"shoes": Color("26251f"), "hair": Color("30301f"), "pack": false,
}


## from번째부터 지금까지 그린 것을 k배로 어둡게 해요.
func _dim_from(from: int, k: float) -> void:
	if k >= 1.0:
		return
	for i in range(from, _m.cols.size()):
		var c := _m.cols[i]
		_m.cols[i] = Color(c.r * k, c.g * k, c.b * k, c.a)


var _in_shade := 0.0                 # 지금 그리는 이가 건물 그늘에 든 정도

func _draw_actor(node: Node2D, how := {}) -> void:
	var from := _m.cols.size()
	var first := _m.pts.size()
	if how.has("bit"):
		how["bit"].call()
		return
	if how.has("strip"):
		_vehicle_strip(node, how["skin"], how["strip"], how["first"], how["last"])
		if storms != null:
			storms.wade(self, node, from)
		if how["skin"][2]:
			_dim_from(from, 0.5 - 0.3 * _dusk())
	else:
		_in_shade = lerpf(node.get_meta("shade", 0.0), sun.shade_at(node.position) if node.get("level") in [null, 0] else 0.0, 0.14)
		node.set_meta("shade", _in_shade)
		_draw_actor_full(node)
		if not node is Vehicle and not node is Animal:
			Gait.weigh(self, node, _m, first)
		_dim_from(from, 1.0 - 0.3 * _in_shade)          # 건물 그늘에 들어서면 몸도 어두워져요
		if storms != null:
			storms.wade(self, node, from)
		if node != player and node.get("level") in [null, 0]:
			_bathe(_m, from, world.cell_of(node.position))
	if not tremor.live.is_empty() and tremor.live.has(node):
		tremor.sway(_m, first, _iso(node.position).y + 10.0, tremor.at(node) * 0.7)
	if node is Vehicle and not how.has("strip") and node.rider == null and not sight.sees(node.position, true):
		_dim_from(from, 0.5 - 0.3 * _dusk())
	# 시야에서 벗어나는 중이면 서서히 사라져요.
	var k: float = node.get_meta("seen", 1.0)
	if k < 1.0:
		for i in range(from, _m.cols.size()):
			_m.cols[i].a *= k


func _draw_actor_full(node: Node2D) -> void:
	if node == player:
		var front := (player.facing.x + player.facing.y > 0) != (Lumber.hauled(player) > 0)      # 통나무는 등에, 가구는 품에
		if not player.hauling.is_empty() and not front:
			Movers.draw(self, player)
		_draw_player()
		if not player.hauling.is_empty() and front:
			Movers.draw(self, player)
	elif node is Vehicle:
		_draw_vehicle(node)
	elif node is Customer:
		_draw_customer(node)
	elif node is Resident:
		_draw_resident(node)
	elif node is Raider:
		_draw_raider(node)
	elif node is Animal:
		_draw_animal(node)
	else:
		_draw_zombie(node)


# ---------------------------------------------------------------- 탈것


## 탈것의 한 부분인 상자. c = 탈것 중심(칸 좌표), f = 향한 방향, f0~f1 = 앞뒤, s0~s1 = 좌우 (칸 단위), z0~z1 = 높이(픽셀)
func _obox(c: Vector2, f: Vector2, f0: float, f1: float, s0: float, s1: float, z0: float, z1: float, col: Color) -> void:
	var r := Vector2(-f.y, f.x)
	var p: Array[Vector2] = [c + f * f0 + r * s0, c + f * f1 + r * s0, c + f * f1 + r * s1, c + f * f0 + r * s1]
	var q: Array[Vector2] = []
	for t in p:
		q.append(_iso_t(t.x, t.y))
	# 옆면 네 개 중 화면 앞쪽을 향한 것만 그려요 (바깥 방향이 화면 아래쪽인 면).
	var mid := (q[0] + q[2]) * 0.5
	for i in 4:
		var a := q[i]
		var b := q[(i + 1) % 4]
		var out := (a + b) * 0.5 - mid
		if out.y <= 0.0:
			continue
		var shade := 0.22 if out.x < 0.0 else 0.4
		_quad(a - Vector2(0, z1), b - Vector2(0, z1), b - Vector2(0, z0), a - Vector2(0, z0), col.darkened(shade))
	var lift := Vector2(0, z1)
	_quad(q[0] - lift, q[1] - lift, q[2] - lift, q[3] - lift, col)


## 사각형 하나. 너무 가늘어서 면으로 못 그리는 것은 선으로 그려요.
func _quad(a: Vector2, b: Vector2, c: Vector2, d: Vector2, col: Color) -> void:
	var area := absf((c - a).cross(d - b)) * 0.5
	if area < 6.0:
		_m.line((a + d) * 0.5, (b + c) * 0.5, col, maxf(1.5, a.distance_to(d)))
	elif Art.ready():
		_m.grain(Art.at("rust"), a, b, c, d, _faded(col, 0.35, 0.9), int(area))
	else:
		_m.poly(PackedVector2Array([a, b, c, d]), col)


func _car_color(car: Vehicle) -> Color:
	var col := Paintwork.color(car)
	return col.lerp(Color("4a3a30"), 0.6 if car.fate == "" else 0.16) if car.broken() else col


## 말과 안장, 그 위에 앉은 나
func _draw_horse(car: Vehicle) -> void:
	var up := car.hop * WorldMap.LOW_H
	var at := _iso(car.position)
	var tint: Array = Animal.COATS["horse"][car.tint % Animal.COATS["horse"].size()]
	_m.poly(_ellipse(at, 19.0, 9.5), Color(0, 0, 0, 0.32))
	at -= Vector2(0, up)
	if not Art.ready() or Art.beasts == null:
		_m.poly(_ellipse(at - Vector2(0, 14), 19.0, 13.0), Color(String(tint[0])))
		if car.rider != null:
			_draw_person(car.position, car.hop + 0.3, player.look, 0.0, false, false, "", PLAYER_LOOK, player.hurt_flash / 0.3)
		return
	var way := Vector2(car.heading.x - car.heading.y, car.heading.x + car.heading.y)
	var fast := absf(car.speed)
	var anim := "idle" if fast < 15.0 else ("walk" if fast < 230.0 else "run")
	for who: String in ["horse", "saddle"]:
		var f := Art.beast(who, way, anim, player.anim_phase * (0.6 if anim == "run" else 1.0), 0.0, _time)
		for lay: Array in Art.layers(who, f[0], f[1]):
			_m.sprite(lay[1], at, Color(String(tint[lay[0]])) if lay[0] < 2 else Color.WHITE)
	if _seated(car):
		_player_art(car.position, car.hop, way, "horse", 0.0, false)


## 수동 궤도차: 판자 바닥, 가운데 받침대, 오르내리는 손잡이 대. 나는 뒤에, 일행은 앞에 서서 마주 저어요
func _draw_handcar(car: Vehicle) -> void:
	var c := car.position / WorldMap.TILE
	var f := car.heading
	var r := Vector2(-f.y, f.x)
	var steel := Color("7d848a") if not car.broken() else Color("6a5a4c")
	var wood := Color("9a7750") if not car.broken() else Color("6f5a44")
	var dark := Color("26282b")
	_m.poly(PackedVector2Array([_iso_t2(c - f * 1.05 - r * 0.7), _iso_t2(c + f * 1.05 - r * 0.7), _iso_t2(c + f * 1.05 + r * 0.7), _iso_t2(c - f * 1.05 + r * 0.7)]), Color(0, 0, 0, 0.36))
	var tilt := sin(car.spin) * 7.0 if not car.broken() else 9.0
	var parts: Array = []
	for k: float in [-0.62, 0.62]:
		for side: float in [-0.7, 0.7]:
			parts.append([-1.0, [k - 0.19, k + 0.19, side - 0.05, side + 0.05, 3.0, 12.0, dark]])
	parts.append([-0.9, [-1.0, 1.0, -0.62, -0.54, 8.0, 12.0, steel.darkened(0.2)]])
	parts.append([-0.9, [-1.0, 1.0, 0.54, 0.62, 8.0, 12.0, steel.darkened(0.2)]])
	for i in 7:
		var a := -1.02 + i * 0.292
		parts.append([-0.8, [a, a + 0.27, -0.66, 0.66, 12.0, 14.5, wood.darkened(0.05 * float((i * 5) % 4))]])
	# 받침대와 손잡이 대는 깊이 순서로
	parts.append([0.0, [-0.1, 0.1, -0.2, -0.13, 14.0, 42.0, steel]])
	parts.append([0.0, [-0.1, 0.1, 0.13, 0.2, 14.0, 42.0, steel]])
	var load := car.cargo_weight() / car.trunk_cap()
	if load > 0.02:
		parts.append([0.0, [-0.34, 0.34, 0.3, 0.6, 14.0, 22.0 + 10.0 * load, Color("5a6b4a")]])
	var acts: Array = []
	for p: Array in parts:
		var q: Array = p[1]
		var mid: Vector2 = f * (q[0] + q[1]) * 0.5 + r * (q[2] + q[3]) * 0.5
		acts.append([p[0] * 10.0 + (mid.x + mid.y if p[0] == 0.0 else (mid.x + mid.y) * 0.1), func() -> void: _obox(c, f, q[0], q[1], q[2], q[3], q[4], q[5], q[6])])
	for way: float in [-1.0, 1.0]:
		var tip := f * 0.56 * way
		acts.append([tip.x + tip.y, func() -> void:
			var up := Vector2(0, 42.0 + tilt * way)
			_m.line(_iso_t2(c) - Vector2(0, 42.0), _iso_t2(c + tip) - up, steel.darkened(0.1), 4.0)
			_m.line(_iso_t2(c + tip - r * 0.34) - up, _iso_t2(c + tip + r * 0.34) - up, wood.lightened(0.1), 4.4)])
	var look := Vector2(f.x - f.y, f.x + f.y)
	var push := 0.5 + 0.35 * sin(car.spin)
	if car.rider != null:
		var at := f * -0.86
		if _seated(car):
			acts.append([at.x + at.y, func() -> void: _player_art((c + at) * WorldMap.TILE, 14.5 / WorldMap.LOW_H, look, "lunge", push, false, true)])
		var n := 0
		for mate: Friend in player.company.mates() if player.company != null else []:
			if not mate.inside or n >= 2 or boarding.busy(mate):
				continue
			var spot: Vector2 = [f * 0.82, f * -0.4 - r * 0.45][n]
			var first := n == 0
			acts.append([spot.x + spot.y, func() -> void: _mate_art(mate, (c + spot) * WorldMap.TILE, 14.5 / WorldMap.LOW_H, -look if first else look, "lunge" if first else "", 1.0 - push)])
			n += 1
	acts.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	_aboard = true
	for one: Array in acts:
		one[1].call()
	_aboard = false


var _waist := 0.0                    # 지붕 구멍에 선 사람의 가려진 아랫몸 (픽셀)
var _aboard := false                 # 수레 위에 선 사람을 그리는 중 (땅에 그림자를 안 드리워요)

func _iso_t2(p: Vector2) -> Vector2:
	return _iso_t(p.x, p.y)


## 짐받이 하나에 바퀴 둘
func _draw_trailer(car: Vehicle) -> void:
	var c := car.position / WorldMap.TILE
	var f := car.heading
	var at := _iso(car.position)
	_m.poly(_ellipse(at + Vector2(2, 3), 44.0, 21.0), Color(0, 0, 0, 0.3))
	var steel := Color("6d747a")
	var wood := Color("8a6a48")
	var r := Vector2(-f.y, f.x)
	var parts: Array = [[-0.25, 0.25, -0.62, -0.5, 0.0, 12.0, Color("1c1d20")], [-0.25, 0.25, 0.5, 0.62, 0.0, 12.0, Color("1c1d20")], [1.0, 1.55, -0.05, 0.05, 7.0, 10.0, steel],
		[-1.0, 1.0, -0.5, 0.5, 8.0, 12.0, wood], [-1.0, 1.0, -0.5, -0.44, 12.0, 22.0, steel], [-1.0, 1.0, 0.44, 0.5, 12.0, 22.0, steel],
		[-1.0, -0.94, -0.44, 0.44, 12.0, 22.0, steel.darkened(0.1)], [0.94, 1.0, -0.44, 0.44, 12.0, 22.0, steel.darkened(0.1)]]
	var load := car.cargo_weight() / car.trunk_cap()
	if load > 0.02:
		parts.append([-0.85, -0.85 + 1.7 * clampf(load + 0.25, 0.3, 1.0), -0.38, 0.38, 12.0, 24.0 + 8.0 * load, Color("5a6b4a")])
	# 바닥부터, 그다음은 먼 쪽부터
	parts.sort_custom(func(a: Array, b: Array) -> bool:
		if (a[4] < 12.0) != (b[4] < 12.0):
			return a[4] < 12.0
		var ma: Vector2 = f * (a[0] + a[1]) + r * (a[2] + a[3])
		var mb: Vector2 = f * (b[0] + b[1]) + r * (b[2] + b[3])
		return ma.x + ma.y < mb.x + mb.y)
	for p: Array in parts:
		_obox(c, f, p[0], p[1], p[2], p[3], p[4], p[5], p[6])


func _draw_vehicle(car: Vehicle) -> void:
	if car.kind == "horse":
		_draw_horse(car)
		return
	if car.kind == "trailer":
		_draw_trailer(car)
		return
	if car.kind == "handcar":
		_draw_handcar(car)
		return
	if car.tow != null and is_instance_valid(car.tow) and car.tow.kind != "trailer":
		var back: Vector2 = car.position - car.heading * car.stats()["len"] * 0.5 * WorldMap.TILE
		_m.line(_iso(back) - Vector2(0, 8), _iso(car.tow.position + car.tow.heading * car.tow.stats()["len"] * 0.5 * WorldMap.TILE) - Vector2(0, 8), Color("8a7a50"), 2.4)
	var c := car.position / WorldMap.TILE
	var f := car.heading
	var up := car.height() * WorldMap.LOW_H
	var col := _car_color(car)
	var ground := _iso(car.position) - Vector2(0, 0.0 if car.air else (world.lift_of(car.level) + car.ramp) * WorldMap.LOW_H)
	var dark := Color("1c1d20")
	if Art.ready():
		_vehicle_art(car, ground, up, col)
		return
	# 그림자: 떠 있으면 작고 옅어져요.
	var sh := 1.0 - car.alt * 0.45
	var big := 1.0 if car.kind in ["car", "boat"] else (1.5 if car.kind in ["helicopter", "plane"] else 0.6)
	if car.kind != "boat":
		_m.poly(_ellipse(ground + Vector2(3, 3), 34.0 * big * sh, 15.0 * big * sh), Color(0, 0, 0, 0.3 * sh))
	match "car" if car.stats()["cover"] and car.stats()["medium"] == "ground" else car.kind:
		"car":
			for side: float in [-0.42, 0.34]:
				_obox(c, f, -0.62, -0.38, side, side + 0.08, 0.0, 8.0, dark)
				_obox(c, f, 0.38, 0.62, side, side + 0.08, 0.0, 8.0, dark)
			_obox(c, f, -0.88, 0.88, -0.4, 0.4, 5.0, 17.0, col)
			_obox(c, f, -0.55, 0.3, -0.35, 0.35, 17.0, 27.0, Color("2f3f4c") if not car.broken() else Color("24262a"))
			_obox(c, f, -0.5, 0.25, -0.35, 0.35, 27.0, 29.0, col.lightened(0.08))
			if not car.broken():
				_obox(c, f, 0.84, 0.89, -0.36, -0.2, 9.0, 13.0, Color("f2e6b0"))
				_obox(c, f, 0.84, 0.89, 0.2, 0.36, 9.0, 13.0, Color("f2e6b0"))
		"motorcycle", "bicycle", "scooter":
			var thin := 0.035 if car.kind == "bicycle" else 0.07
			var body_h := 12.0 if car.kind == "bicycle" else 15.0
			_obox(c, f, -0.48, -0.2, -thin, thin, 0.0, 11.0, dark)
			_obox(c, f, 0.2, 0.48, -thin, thin, 0.0, 11.0, dark)
			_obox(c, f, -0.3, 0.3, -thin, thin, 7.0, body_h, col if car.kind == "motorcycle" else Color("7d8a94"))
			_obox(c, f, 0.22, 0.3, -0.16, 0.16, body_h + 3.0, body_h + 5.0, dark)
			if car.rider != null:
				_draw_person(car.position, 0.2, player.look, 0.0, false, false, "", PLAYER_LOOK, player.hurt_flash / 0.3)
		"boat":
			_obox(c, f, -0.9, 0.75, -0.36, 0.36, 0.0, 8.0, Color("d8d4c8") if not car.broken() else Color("6a665e"))
			_obox(c, f, 0.75, 1.05, -0.2, 0.2, 0.0, 8.0, Color("d8d4c8") if not car.broken() else Color("6a665e"))
			_obox(c, f, -0.75, 0.7, -0.27, 0.27, 8.0, 9.0, col.darkened(0.2))
			_obox(c, f, -1.0, -0.88, -0.1, 0.1, 2.0, 15.0, dark)
			if car.rider != null:
				_draw_person(car.position, 0.12, player.look, 0.0, false, false, "", PLAYER_LOOK, player.hurt_flash / 0.3)
		"helicopter":
			_obox(c, f, -0.5, 0.6, -0.45, -0.38, up, up + 3.0, dark)
			_obox(c, f, -0.5, 0.6, 0.38, 0.45, up, up + 3.0, dark)
			_obox(c, f, -1.75, -0.55, -0.07, 0.07, up + 15.0, up + 21.0, col.darkened(0.1))
			_obox(c, f, -1.85, -1.65, -0.03, 0.03, up + 15.0, up + 36.0, col)
			_obox(c, f, -0.6, 0.65, -0.38, 0.38, up + 4.0, up + 27.0, col)
			_obox(c, f, 0.65, 0.95, -0.3, 0.3, up + 6.0, up + 21.0, Color("2f3f4c"))
			_obox(c, f, -0.1, 0.1, -0.1, 0.1, up + 27.0, up + 33.0, dark)
			var hub := _iso_t(c.x, c.y) - Vector2(0, up + 34.0)
			for k in 2:
				var blade := Vector2.from_angle(car.spin + k * PI * 0.5) * 1.7
				var a := _iso_t(c.x + blade.x, c.y + blade.y) - Vector2(0, up + 34.0)
				_m.line(hub * 2.0 - a, a, Color(0.1, 0.1, 0.12, 0.85 if car.rider == null else 0.5), 4.0)
		"plane":
			_obox(c, f, 0.1, 0.3, -0.5, -0.42, up, up + 7.0, dark)
			_obox(c, f, 0.1, 0.3, 0.42, 0.5, up, up + 7.0, dark)
			_obox(c, f, -1.35, -1.05, -0.55, 0.55, up + 13.0, up + 15.0, col.darkened(0.1))
			_obox(c, f, -1.35, -1.1, -0.03, 0.03, up + 15.0, up + 33.0, col)
			_obox(c, f, -1.3, 1.0, -0.2, 0.2, up + 6.0, up + 19.0, Color("d8d4c8"))
			_obox(c, f, -0.15, 0.4, -1.6, 1.6, up + 19.0, up + 21.0, col)
			_obox(c, f, 0.2, 0.6, -0.17, 0.17, up + 19.0, up + 24.0, Color("2f3f4c"))
			var nose := c + f * 1.05
			var tip := _iso_t(nose.x, nose.y) - Vector2(0, up + 12.0)
			var sweep := Vector2(cos(car.spin * 2.0) * 3.0, sin(car.spin * 2.0) * 13.0)
			_m.line(tip - sweep, tip + sweep, Color(0.1, 0.1, 0.12, 0.8), 3.0)


## 내가 다 올라앉았는지. 올라타는 동안은 boarding.gd가 따로 그려요
func _seated(car: Vehicle) -> bool:
	return car.rider != null and not boarding.busy(player)


const SEATS := {"motorcycle": "ride", "scooter": "scoot", "bicycle": "cycle"}

func _vehicle_id(car: Vehicle, angle: float, more := "") -> String:
	if car.fate != "" and car.broken() and more == "":
		var ruin := "w_%s_%s/%d" % [car.fate, car.kind, posmod(roundi(angle / TAU * 16.0), 16)]
		if Art.has(ruin):
			return ruin
	var n := 16 if car.kind in ["helicopter", "plane"] else 32
	return "v_%s%s/%d" % [car.kind, more, posmod(roundi(angle / TAU * n), 16 if car.kind == "railbus" else n)]      # 기동차는 앞뒤가 같아서 반 바퀴만 구워 뒀어요


## 조각으로 나눠 그릴 차의 [그림자, 겹쳐 그릴 [그림, 색]들, 안 보여서 어두운지]. 차마다 한 번만 찾아요
func _strip_skin(car: Vehicle) -> Array:
	var id := _vehicle_id(car, car.heading.angle())
	var lays := []
	if Art.has(id):
		lays.append([Art.at(id), Color(0.5, 0.45, 0.41) if car.broken() and car.fate == "" else Color.WHITE])
	if Art.has(id + "p"):
		lays.append([Art.at(id + "p"), _faded(_car_color(car), 0.06, 1.12)])
	for more: Array in _armor(car):
		lays.append([Art.at(more[0]), more[1] * lays[0][1]])
	for id2: String in boarding.holes(car):      # 열린 문 안쪽
		if Art.has(id2):
			lays.append([Art.at(id2), Color.WHITE])
		if Art.has(id2 + "p"):
			lays.append([Art.at(id2 + "p"), _faded(_car_color(car), 0.06, 1.12)])
	return [Art.at(id + "s") if Art.has(id + "s") else [], lays, car.rider == null and not sight.sees(car.position, true)]


## 차에 칠한 무늬와 덧댄 것들 [그림, 색] (paintwork.gd, plating.gd)
func _armor(car: Vehicle) -> Array:
	if car.armor.is_empty() and car.paint == "" and car.art == "":
		return []
	var way := posmod(roundi(car.heading.angle() / TAU * 32.0), 32)
	var out := Paintwork.looks(car, way).filter(func(e: Array) -> bool: return Art.has(e[0]))
	for e: Array in out:
		e[1] = _faded(e[1], 0.06, 1.05)
	for id: String in Plating.looks(car, way):
		if Art.has(id):
			out.append([id, Color.WHITE])
	return out


## 지붕 기관총과, 구멍으로 몸을 내민 사람 (roofgun.gd). 총이 화면 앞쪽을 향하면 사람을 먼저 그려요
func _roof_gun(car: Vehicle, own: Color) -> void:
	if Sentry.on(car):
		Sentry.draw_car(self, car, own)
		return
	if Plating.on(car, "roof") != "gunmount":
		return
	var at := Roofgun.spot(car)
	var up: float = car.height() + Roofgun.MOUNT[car.kind][1] / WorldMap.LOW_H
	var id := "v_arm_%s/%d" % ["roofring" if car.mg.is_empty() else "roofgun", posmod(roundi((car.heading.angle() if car.mg.is_empty() else car.aim) / TAU * 32.0), 32)]
	var gun := func() -> void: _prop_art(id, _iso(at) - Vector2(0, up * WorldMap.LOW_H), own)
	var who := car.gunner if is_instance_valid(car.gunner) and car.rider != null and not boarding.busy(car.gunner) else null
	if who == null:
		gun.call()
		return
	var d := Vector2.from_angle(car.aim)
	var look := Vector2(d.x - d.y, d.x + d.y)
	var near := look.y >= 0.0
	if not near:
		gun.call()
	_aboard = true
	_waist = Roofgun.WAIST
	var back := at - d * 0.16 * WorldMap.TILE
	if who == player:
		_player_art(back, up - Roofgun.WAIST / WorldMap.LOW_H, look, "aim", 0.0, false, true)
	else:
		_mate_art(who, back, up - Roofgun.WAIST / WorldMap.LOW_H, look, "aim", 0.0)
	_waist = 0.0
	_aboard = false
	if near:
		gun.call()


## 그림의 아래쪽을 잘라요. up = 발에서 이만큼 위부터만 보여요 (픽셀)
func _above(e: Array, up: float) -> Array:
	var tall: float = clampf(e[3].y - up, 0.0, e[2].y)
	return [e[0], Vector2(e[1].x, e[1].y * tall / e[2].y), Vector2(e[2].x, tall), e[3], e[4]]


## 긴 차의 한 조각. 가장 뒤 조각에서 그림자를, 마지막 조각에서 포탑을 그려요
func _vehicle_strip(car: Vehicle, skin: Array, strip: Array, first: bool, last: bool) -> void:
	var at := _iso(car.position) - Vector2(0, car.height() * WorldMap.LOW_H)
	if first and not skin[0].is_empty() and world.depth_at(car.position) < 0.2:
		_m.sprite(skin[0], at, Color.BLACK)
	for layer: Array in skin[1]:
		var e: Array = layer[0]
		var x0 := clampf((strip[0] + e[3].x) / e[2].x, 0.0, 1.0)
		var x1 := clampf((strip[1] + e[3].x) / e[2].x, 0.0, 1.0)
		if x1 > x0:
			_m.strip(e, at - Vector2(e[3].x, 0), layer[1], x0, x1)
	if last and car.stats().has("gun"):
		var mount := car.position + car.heading * float(car.stats()["mount"]) * WorldMap.TILE
		_prop_art(_vehicle_id(car, car.aim, "_gun"), _iso(mount) - Vector2(0, car.height() * WorldMap.LOW_H), skin[1][0][1])
	if last:
		_roof_gun(car, skin[1][0][1])


## 새 그림으로 탈것 하나. 구워 둔 여러 방향 가운데 가장 가까운 것을 써요.
func _vehicle_art(car: Vehicle, ground: Vector2, up: float, col: Color) -> void:
	var id := _vehicle_id(car, car.heading.angle())
	var own := Color.WHITE
	if car.broken() and car.fate == "":
		own = Color(0.5, 0.45, 0.41)
	elif not car.used and _seen_growth > 0.4:
		own = Color(0.74, 0.66, 0.58)
	if car.kind in ["helicopter", "plane"]:
		var sh := 1.0 - car.alt * 0.45
		_m.poly(_ellipse(ground + Vector2(4, 3), 50.0 * sh, 22.0 * sh), Color(0, 0, 0, 0.34 * sh))
	_prop_art(id, _iso(car.position) - Vector2(0, up), own, _faded(col, 0.06, 1.12), 1.0, car.kind != "boat" and world.depth_at(car.position) < 0.2)
	var worn := func() -> void:
		for more: Array in _armor(car):
			_prop_art(more[0], _iso(car.position) - Vector2(0, up), more[1] * own)
	var on := _seated(car)
	var astride: bool = on and SEATS.has(car.kind)      # 두 바퀴에 단 것은 앉은 사람 위에 겹쳐요
	if not astride:
		worn.call()
	for hole: String in boarding.holes(car):
		_prop_art(hole, _iso(car.position) - Vector2(0, up), own, _faded(col, 0.06, 1.12), 1.0, false)
	_roof_gun(car, own)
	var riding := Vector2(car.heading.x - car.heading.y, car.heading.x + car.heading.y)
	if on and SEATS.has(car.kind):
		_player_art(car.position, 0.0, riding, SEATS[car.kind], 0.0, false)
		worn.call()
	elif on and car.kind == "boat":
		_player_art(car.position, 0.12, riding, "sit", 0.0, false)
	elif car.kind == "helicopter":
		var c := car.position / WorldMap.TILE
		var hub := _iso_t(c.x, c.y) - Vector2(0, up + 38.0)
		for k in 2:
			var blade := Vector2.from_angle(car.spin + k * PI * 0.5) * 1.7
			var a := _iso_t(c.x + blade.x, c.y + blade.y) - Vector2(0, up + 38.0)
			_m.line(hub * 2.0 - a, a, Color(0.1, 0.1, 0.12, 0.85 if car.rider == null else 0.5), 4.0)
	elif car.kind == "plane":
		var nose := car.position / WorldMap.TILE + car.heading * 1.1
		var tip := _iso_t(nose.x, nose.y) - Vector2(0, up + 13.0)
		var sweep := Vector2(cos(car.spin * 2.0) * 3.0, sin(car.spin * 2.0) * 13.0)
		_m.line(tip - sweep, tip + sweep, Color(0.1, 0.1, 0.12, 0.8), 3.0)


## 조준선: 근접 무기는 닿는 거리까지. 총은 커서가 조준점으로 바뀌고(crosshair.gd), 여기서는 레이저만 그려요
func _draw_aim() -> void:
	var up := Vector2(0, player.lift * WorldMap.LOW_H + 26)
	var from := _iso(player.position) - up
	var dir := player._aim_dir()
	var id := player._attack_hand()
	if not Gear.WEAPONS[id]["gun"]:
		var to := _iso(player.position + dir * float(Gear.WEAPONS[id]["reach"])) - up
		_m.line(from.lerp(to, 0.25), to, Color(1, 1, 1, 0.22), 2.0)
		return
	var w := player.gun(id)
	if w["laser"]:
		var spot := player._bullet_end(dir.rotated(player.drift), w["range"])
		var hit := player._on_line(dir.rotated(player.drift), player.position.distance_to(spot))
		if not hit.is_empty():
			spot = hit[0].position
		var to := _iso(spot) - Vector2(0, 26)
		_m.line(from, to, Color(1.0, 0.15, 0.1, 0.4), 1.2)
		_m.poly(_ellipse(to, 3.0, 3.0), Color(1.0, 0.25, 0.2, 0.9))


func _draw_player() -> void:
	_marked = player.marked()
	if player.away or (player.vehicle != null and not player.dead) or player.dead and is_instance_valid(player.turned) and player.turned.floored <= RISE:
		return   # 타고 있을 때는 탈것과 함께 그려요
	var pose := player.pose
	if player.dead:
		pose = "down"
	elif pose == "" and player.swing_t > 0.0:
		pose = {"hit": "swing", "shoot": "aim", "stomp": ""}.get(player.swing_kind, "lunge")
	elif pose == "" and not player.held_by.is_empty() and not player.moving:
		pose = "lunge"                # 두 손으로 밀어내며 버텨요
	elif pose == "" and player.aiming and (player.gun_in_hand() != "" or Shield.has(player)):
		pose = "aim"
	elif pose == "" and player.stoop != "":
		pose = player.stoop
	if player.aiming and not player.dead:
		_draw_aim()
	if player.yelled > 0.0:            # 외침이 퍼져 나가요
		for i in 3:
			var k := 1.0 - player.yelled / 0.9 - i * 0.16
			if k > 0.0:
				var ring := _ellipse(_iso(player.position) - Vector2(0, player.lift * WorldMap.LOW_H), 24.0 + k * 130.0, 12.0 + k * 65.0)
				ring.append(ring[0])
				for j in ring.size() - 1:
					_m.line(ring[j], ring[j + 1], Color(1, 1, 1, 0.3 * (1.0 - k)), 1.6)
	if Woods.tented(player):
		return
	if player.asleep and Art.ready():
		_player_art(player.lying, BED_TOP + world.lift_of(player.level), Vector2(1, -0.5), "down", 1.0, false)
		return
	if Art.ready():
		_player_art(player.position, player.lift, yaw(player), pose, player.down_part() if player.down_t >= 0.0 and not player.dead else (player.stoop_part() if player.stoop != "" and pose == player.stoop else 1.0 - player.swing_t / player.swing_len), player.moving)
	else:
		_draw_person(player.position, player.lift, yaw(player), player.anim_phase,
			player.moving, player.sprinting, pose if player.down_t < 0.0 else "down", _player_look(), player.hurt_flash / 0.3)
	if not player.lit.is_empty():
		_glow(player.lit)
	# 탑에서 겨눈 붉은 조준점들이 몸 위를 느리게 떠돌아요
	for i in player.dots:
		var at := _iso(player.position) - Vector2(0, 30) + Vector2(sin(_time * (1.1 + i * 0.37) + i * 2.1) * 5.0, cos(_time * (0.9 + i * 0.29) + i * 4.0) * 11.0)
		_m.circle(at, 3.4, Color(1.0, 0.1, 0.05, 0.22))
		_m.circle(at, 1.3, Color(1.0, 0.25, 0.15, 0.95))
	# 바로 옆에 아직 안 뒤진 가구가 있으면 작은 빛으로만 알려 줘요.
	if player.near_furniture.x >= 0 and player.level == 0:
		var f: Dictionary = world.furniture.get(player.near_furniture, {})
		if not f.is_empty() and not f["searched"]:
			var c := player.near_furniture
			_m.circle(_iso_t(c.x + 0.5, c.y + 0.5) - Vector2(0, 46), 2.2, Color(1.0, 0.95, 0.6, 0.45 + 0.35 * sin(_time * 4.0)))
	# 상자를 뒤지는 동안 머리 위에 진행 막대가 차올라요.
	var work := maxf(maxf(player.search_progress, player.repair_progress), maxf(player.vit.cut_progress(), player.chore_progress()))
	if work > 0.0:
		var at := _iso(player.position) - Vector2(18, player.lift * WorldMap.LOW_H + 62)
		_m.rect(Rect2(at, Vector2(36, 6)), Color(0, 0, 0, 0.6))
		_m.rect(Rect2(at + Vector2(1, 1), Vector2(34 * work, 4)), Color("f2c94c"))


## 창에서 들여다보는 통이 주황빛으로 빛나요
func _glow(s: Dictionary) -> void:
	var c: Vector2i = s["cell"]
	var a := 0.34 + 0.12 * sin(_time * 4.0)
	var at := _iso_t(c.x + 0.5, c.y + 0.5) - Vector2(0, world.lift_of(player.level) * WorldMap.LOW_H)
	if s["kind"] == "furn" and Art.ready() and not Plants.is_machine(s["type"]) and world.furniture.has(c):
		var pic := Wares.art(world, c, world.furniture[c], int(world.furniture[c]["rot"]))
		if Art.has(pic):
			_prop_art(pic, at, Color(1.0, 0.58, 0.16, a))
			return
	if s["kind"] == "body":
		at = _iso(s["box"]["pos"]) - Vector2(0, world.lift_of(player.level) * WorldMap.LOW_H)
	_m.poly(_ellipse(at, 24.0 if s["kind"] == "body" else 19.0, 12.0 if s["kind"] == "body" else 9.5), Color(1.0, 0.58, 0.16, a))


## 플레이어의 겉모습: 입은 옷의 색이 보여요.
func _player_look() -> Dictionary:
	var pal := PLAYER_LOOK.duplicate()
	for pair: Array in [["body", "shirt"], ["legs", "pants"], ["feet", "shoes"], ["head", "hair"]]:
		if player.worn.has(pair[0]):
			pal[pair[1]] = Tailor.color(player, player.worn[pair[0]])
	pal["pack"] = player.worn.has("back")
	return pal


## 좀비가 되기 전에 입고 있던 옷들: [겉옷, 바지]. 때가 타고 바랬어요
const RAGS: Array[Array] = [
	[Color("6d7360"), Color("4a4a46")], [Color("6a5550"), Color("454a55")], [Color("56636e"), Color("4b463e")], [Color("7d7460"), Color("3f4238")],
	[Color("5a4f62"), Color("4d4a48")], [Color("8a8578"), Color("4a4f5c")], [Color("6b4038"), Color("3c3d42")], [Color("4b5a4c"), Color("5a5244")],
	[Color("8c8f8e"), Color("5b5e60")], [Color("7a6a48"), Color("40403c")]]
const HAIR: Array[Color] = [Color("2a221c"), Color("3d2f22"), Color("55452f"), Color("5e5c58"), Color("1d1b1b"), Color("4a3020")]


## 보통 좀비의 몸: 마른 몸, 머리 긴 몸, 길쭉한 몸, 팔이 뜯긴 몸, 불에 탄 몸
const BODIES := Zombie.BODIES


## 좀비의 [그림 이름, 재질 색들]. salt = 한 놈마다 다른 숫자
## 변한 아이. 살아 있을 때 입던 옷 그대로예요
static func dead_child(kid: int, coat: Color, pants: Color, salt: int) -> Array:
	return ["zkid" if kid == 1 else "zkidl", Art.tints(coat.lerp(Color("6a6258"), 0.35), Color("9a9d88"), pants.darkened(0.1), Color("35302a"), HAIR[salt % HAIR.size()])]


static func _zombie_tint(kind: String, salt: int) -> Array:
	var rag: Array = RAGS[salt % RAGS.size()]
	var skin := Color("8b967a").lerp(Color("a3958a"), float(salt / 7 % 5) * 0.2)
	match kind:
		"fat":
			return ["zfat", Art.tints(rag[0].lightened(0.06), skin.lerp(Color("8f9478"), 0.6), rag[1], Color("35302a"), HAIR[salt / 3 % HAIR.size()])]
		"half":
			return ["zhalf", Art.tints(rag[0], skin, rag[1], Color("35302a"), HAIR[salt / 3 % HAIR.size()])]
		"soldier":
			return ["zsold", Art.tints(Color("5f6349"), skin, Color("55583f"), Color("2f2a22"), HAIR[0], Color("555b3e"), Color("575d42"))]
		"kid":
			return dead_child(1 + salt % 2, Survivor.KID_COATS[salt / 2 % Survivor.KID_COATS.size()], rag[1], salt)
		"mother":
			return ["zmom", Art.tints(rag[0].lightened(0.12), skin, rag[1].lightened(0.1), Color("35302a"), HAIR[salt / 3 % HAIR.size()], Infants.WRAPS[salt % 4])]
		"giant":
			return ["zhulk", Art.tints(Color("5a5048"), Color("9a8a7c"), Color("3d3c40"), Color("2a2622"), HAIR[0])]
		"doctor":
			return ["zdoc", Art.tints(Color("d6dad6"), skin, Color("4a5058"), Color("3a3430"), HAIR[salt / 3 % HAIR.size()])]
		"suit":
			return ["zhaz", Art.tints(Color("d8b23a").darkened(0.08 * float(salt % 3)), skin, Color("d0aa38"), Color("33363a"), Color("d8b23a"), Color("c04a34"))]
		"spitter":
			return ["zspit", Art.tints(rag[0].lerp(Color("d6dad6"), 0.4), skin.lerp(Color("a6b45a"), 0.45), rag[1], Color("35302a"), HAIR[salt / 3 % HAIR.size()])]
		"screamer":
			return ["zscream", Art.tints(Color("b9c4bd"), Color("c4bcae"), Color("a9b4ae"), Color("a89a8c"), HAIR[salt / 3 % HAIR.size()])]
		"glass":
			return [["zblind", "ztall"][salt % 2], Art.tints(Color("8fb0b8"), Color("bcdce2"), Color("84a2aa"), Color("a8c8ce"), Color("cfe6ea"))]
		"patient":
			return ["zpat", Art.tints(Color("a9c6c0"), skin.lerp(Color("c8b8a8"), 0.4), Color("a2bdb8"), Color("b0a090"), HAIR[salt / 3 % HAIR.size()])]
		"hunter":
			return ["zhunt", Art.tints(Color("4a4440"), Color("a86a5c").lerp(Color("8c5a58"), float(salt % 4) * 0.25), Color("3c3a3c"), Color("2a2624"), Color("241e1c"))]
		"heavy":
			return ["zheavy", Art.tints(Color("4e5442"), skin, Color("474c3c"), Color("26241f"), HAIR[0], Color("6a7068"), Color("5c6256"))]
		"subject":
			return ["zsubj", Art.tints(Color("8a8f8c"), Color("a87e74"), Color("6e7472"), Color("2a2622"), HAIR[0], Color("8a9498"))]
		"listener":
			# 눈먼 놈: 핏기 없이 허옇고, 옷도 거의 삭았어요
			return ["zblind", Art.tints(Color("6b6660"), Color("e4ded6"), Color("4a4642"), Color("d8cfc6"), Color("cfc8bf"))]
		"climber":
			return ["crawler", Art.tints(rag[0].darkened(0.3), Color("93889c"), rag[1].darkened(0.25), Color("2a2622"), Color("1f1c1f"))]
		"brute":
			return ["brute", Art.tints(rag[0].lerp(Color("6e3a30"), 0.5), Color("a58c78"), rag[1], Color("2a2622"), HAIR[salt % HAIR.size()])]
	return [BODIES[salt % BODIES.size()], Art.tints(rag[0], skin, rag[1], Color("35302a"), HAIR[salt / 3 % HAIR.size()])]


const RISE := 0.9                # 나자빠진 놈이 몸을 일으키는 시간


func _draw_zombie(z: Zombie) -> void:
	if z == player.turned and z.floored > RISE:
		return                         # 아직은 쓰러진 내 모습으로 보여요
	var pose := "shamble"
	if z.attack_t >= 0.0 or z.bashing or z.roar_t >= 0.0 or z.grip_t >= 0.0:
		pose = "lunge"
	elif z.striding:
		pose = "reach"
	var pal: Dictionary = ZOMBIE_LOOK
	if z.kind == "climber":
		pal = CLIMBER_LOOK
	elif z.kind == "brute":
		pal = BRUTE_LOOK
	if z.dozing and z.under != "":
		storms.draw_under(self, z)
		return
	if Art.ready():
		var t := clampf(z.attack_t / Zombie.ATTACK_WINDUP, 0.0, 1.0) if z.attack_t >= 0.0 else fposmod(_time * 1.6, 1.0)
		if z.grip_t >= 0.0:
			t = 0.42 + 0.1 * sin(_time * 21.0 + z.salt)      # 붙들고 흔들어요
		if z.roar_t >= 0.0:
			t = 0.35 + 0.06 * sin(_time * 34.0)      # 두 팔을 벌리고 소리를 질러요
		if z.leap_t > 0.0:
			pose = "lunge"
			t = 0.55
		elif z.wind >= 0.0:
			pose = "lunge"
			t = 0.2 + 0.05 * sin(_time * 40.0)      # 몸을 움츠리고 떨어요
		if z.rise > 0.0 or z.floored > 0.0 or z.lurking() and z.state == Zombie.State.WANDER:
			pose = "down"
		var own: Array = z.get_meta("look", [])
		if own.is_empty():
			var burnt := z.kind == "walker" and world.ash_near(world.cell_of(z.position)) > 0.6      # 불탄 마을의 놈들은 다 까맣게 탔어요
			own = _zombie_tint(z.kind, z.salt - z.salt % BODIES.size() + BODIES.size() - 1 if burnt else z.salt)
			z.set_meta("look", own)
		if z.floored > 0.0 and Art.can(own[0], "knock"):
			# 뒤로 나자빠졌다가, 몸을 일으켜요
			var since := z.fell_all - z.floored
			pose = "riseb" if z.floored < RISE else "knock"
			t = 1.0 - z.floored / RISE if pose == "riseb" else minf(0.99, since / 0.5)
		var stuck: bool = z.has_meta("quills") and not pose in ["down", "knock", "riseb"]
		if stuck:
			_stuck(z, yaw(z).angle(), false)
		if z == _marked:
			_rim(own[0], z, pose, t)
		_person_art([own[0]], Strain.ice(z, own[1]), z.position, z.lift + Strain.hop(z), yaw(z), z.anim_phase, z.moving, true, pose, t, z.hurt_flash / 0.2, Strain.fade(z))
		if stuck:
			_stuck(z, yaw(z).angle(), true)
		if z.has_meta("mask") and pose != "down":
			Funfair.draw_mask(self, _iso(z.position) - Vector2(-yaw(z).x * 2.0 + yaw(z).y * 2.0, z.lift * WorldMap.LOW_H + 47.0), yaw(z), z.get_meta("mask"), 1.0)
		return
	_draw_person(z.position, z.lift, yaw(z), z.anim_phase, z.moving,
		z.state == Zombie.State.CHASE and (z.runs or z.kind != "walker"),
		pose, pal, z.hurt_flash / 0.2, z.size())


## 약탈자. 검은 옷에 붉은 두건을 했어요.
## 짐승 한 마리
func _draw_animal(a: Animal) -> void:
	var k := a.info()
	var ground := _iso(a.position)
	var high := a.lift * WorldMap.LOW_H
	var wide: float = float(k["body"]) * a.size()
	if not a.dead():
		var surface := world.lift_of(world.roof_of(world.cell_of(a.position))) * WorldMap.LOW_H if a.lift > 0.5 else 0.0
		var thin := clampf(1.0 - maxf(0.0, high - surface) / 400.0, 0.35, 1.0)
		_m.poly(_ellipse(ground - Vector2(0, surface), wide * thin, wide * 0.5 * thin), Color(0, 0, 0, 0.32 * thin))
	var at := ground - Vector2(0, high)
	if not Art.ready() or Art.beasts == null:
		_m.poly(_ellipse(at - Vector2(0, wide * 0.6), wide, wide * 0.7), a.tint[0])
		return
	var anim := a.anim
	if a.dead():
		anim = "down"
	elif a.state == Animal.State.FLY:
		anim = "fly"
	elif a.moving:
		anim = "stalk" if anim == "stalk" else "run" if a.fast else "walk"
	elif anim in ["", "stalk"]:
		anim = "idle"
	var f := Art.beast(a.art(), yaw(a), anim, a.anim_phase, a.anim_t, _time + float(a.get_instance_id() % 97))
	var hurt := clampf(a.hurt_flash / 0.2, 0.0, 1.0) * 0.6
	for lay: Array in Art.layers(a.art(), f[0], f[1]):
		var c := a.tint[lay[0]]
		if hurt > 0.0:
			c = c.lerp(Color(1.0, 0.3, 0.25), hurt)
		_m.sprite(lay[1], at, c, a.size())


func _draw_raider(r: Raider) -> void:
	var pal := {
		"skin": Color("c99b78"), "shirt": Color("26262b"), "pants": Color("1c1c20"),
		"shoes": Color("0f0f12"), "hair": Color("a3261f"), "pack": true,
	}
	var pose := "rummage" if r.state == Raider.State.LOOT and r.swing_t > 0.0 else ("aim" if r.weapon == "gun" else "swing") if r.swing_t > 0.0 else ("air" if r.lift > 0.2 else "")
	if Art.ready():
		var arm: String = {"gun": "w_pistol", "blade": "w_knife"}.get(r.weapon, "w_club")
		var salt := int(r.get_instance_id() / 64 % 9973)
		_person_art(Folk.who(salt, true, false, [arm]), _raider_tint(salt), r.position, r.lift, yaw(r), r.anim_phase, r.moving, r.running,
			pose if pose != "" else "one", fposmod(_time / 0.95, 1.0) if pose == "rummage" else 1.0 - r.swing_t / 0.25, r.hurt_flash / 0.2, 1.0, 1.0, r if pose == "aim" else null)
		return
	_draw_person(r.position, r.lift, yaw(r), r.anim_phase, r.moving, r.state == Raider.State.FLEE,
		pose, pal, r.hurt_flash / 0.2)


## 요새 사람과 떠도는 사람. 나를 겨누고 있으면 총을 들어 올려요
func _draw_survivor(s: Survivor) -> void:
	var salt := absi(s.who.hash())
	if s.inside:
		return
	if s.kid > 0:
		_person_art(["kid" if s.kid == 1 else "kidl"], Art.tints(s.coat, Color("dcb396").darkened(0.05 * (salt % 5)), s.pants, Color("3a3532"), HAIR[salt % HAIR.size()]),
			s.position, 0.0, yaw(s), s.anim_phase, s.moving, s.running, "sit" if s.sitting else "", 0.0, 0.0, 1.0, s.tall)
		return
	var who: Array = Folk.who(salt, s.bag, s.helmet)
	if s.hold != "":
		who.append(s.hold)
	var pose := "one" if s.hold != "" else ""
	if s.frisking() or s.nerve != null and s.nerve.rummaging():
		who.erase(s.hold)          # 총은 메고 두 손으로 뒤져요
		pose = "aim"
	elif s.hold == "w_pistol":
		pose = "aim" if s.aim or s.fire or s.stab_t > 0.0 else "one"
	elif s.hold in ["w_rifle", "w_shotgun", "w_ar", "w_mg", "w_sniper"]:
		pose = "aiml" if (s.aim or s.fire or s.stab_t > 0.0) and not s.errand.is_finite() else "long"
	elif s.stab_t > 0.0:
		pose = "swing"
	elif s.sitting:
		who = Folk.who(salt)
		pose = "yield"          # 무릎 꿇고 두 손을 들어요
	if s.duty == "expert":
		_expert_art(s, s.who)
		return
	var tint := Art.tints(s.coat.darkened(0.04 * (salt % 4)), Folk.skin(salt), s.pants, Color("33302e"), Folk.hair(salt), Color("5a5a4a"))
	if s.helmet:
		tint[10] = Color("4d573c")
	if s.perch > 0.0:
		# 감시탑 위에 선 사람. 앞쪽 난간이 다리를 가려요
		_prop_art("j_mtower/0", _iso(s.position), Color.WHITE)
		_person_art(who, tint, s.position, s.perch / WorldMap.LOW_H, yaw(s), 0.0, false, false, pose, 1.0 - s.stab_t / 0.25, 0.0)
		_prop_art("j_mtowerf/0", _iso(s.position), Color.WHITE)
		return
	_person_art(who, tint,
		s.position, 0.0, yaw(s), s.anim_phase, s.moving, s.running, pose, 1.0 - s.stab_t / 0.25, s.hurt_flash / 0.2, 1.0, 1.0, s if pose in ["aim", "aiml"] else null)


var _marked: Node2D = null        # 겨눈 놈 (player.gd의 marked)
const RIM := Color(6.0, 0.8, 0.4, 0.8)

## 겨눈 몸 둘레의 붉은 테두리
func _rim(who: String, z: Zombie, pose: String, t: float) -> void:
	var f := Art.frame(who, yaw(z), z.anim_phase, z.moving, true, pose, t, _time)
	var at := _iso(z.position) - Vector2(0, (z.lift + Strain.hop(z)) * WorldMap.LOW_H)
	for lay: Array in Art.layers(who, f[0], f[1]):
		for off: Vector2 in [Vector2(-1.1, 0), Vector2(1.1, 0), Vector2(0, -1.1), Vector2(0, 1.1)]:
			_m.sprite(lay[1], at + off, RIM)


## 거점 주민. 초록 옷을 입고, 경비는 창을 들어요.
## 같이 다니는 사람
## 궤도차에 함께 탄 일행
func _mate_art(f: Friend, pos: Vector2, lift: float, look: Vector2, pose: String, t: float, moving := false, ph := 0.0) -> void:
	if not Art.ready():
		return
	var salt := absi(f.who.hash())
	var coat: Color = [Color("7a5a8a"), Color("a8703a"), Color("4a7a8a"), Color("8a4a4a"), Color("5a6a4a")][salt % 5]
	_person_art(Folk.who(salt, true), Art.tints(coat, Folk.skin(salt), Color("4a4a56"), Color("33302e"), Folk.hair(salt), Color("5a5a4a")),
		pos, lift, look, ph, moving, false, pose, t, f.hurt_flash / 0.2)


## 쉘터의 전문가: 옷과 모자, 손에 든 것이 하는 일마다 달라요. 옷깃만 봐도 누군지 알아볼 수 있어요
func _expert_art(r: Resident, who: String, bag := false) -> void:
	var look := Bonds.looks(who)
	var skin: Color = look["skin"]
	if r.bonds != null:
		skin = skin.lerp(Color("c3c4b4"), 0.75 * r.bonds.spread(who))
	var body: Array = [look["body"]]
	if bag:
		body.append("pack")
	body.append(look["mop"])
	if look.has("hat"):
		body.append(look["brim"])
	var held := Experts.held(who)
	if r.sitting:
		held.clear()
	body.append_array(held)
	var pose := "sit" if r.sitting else "swing" if r.stab_t > 0.0 and not Experts.long(who) else ("one" if not held.is_empty() else "")
	if Experts.long(who) and not r.sitting:
		pose = "aiml" if r.stab_t > 0.0 or r.mark != null and is_instance_valid(r.mark) else "long"
	elif Experts.of(who) == "signal" and (r.stab_t > 0.0 or r.mark != null and is_instance_valid(r.mark)):
		pose = "aim"
	if r.sitting:
		var c := r.position / WorldMap.TILE - Vector2(yaw(r).x + yaw(r).y, yaw(r).y - yaw(r).x).normalized() * -0.09
		Funfair.box(self, c.x - 0.2, c.y - 0.2, c.x + 0.2, c.y + 0.2, 0.0, 14.0, Color("7d6243"))
	_person_art(body, Art.tints(look["coat"], skin, look["pants"], Color("33302e"), look["hair"], Color("5a5a4a"), look.get("hat", Color("6b6b66"))),
		r.position, 0.0, yaw(r), r.anim_phase, r.moving, r.running, pose, 1.0 - r.stab_t / 0.25, r.hurt_flash / 0.2)


func _draw_friend(f: Friend) -> void:
	if Experts.of(f.who) != "":
		_expert_art(f, f.who, true)
		return
	var salt := absi(f.who.hash())
	var who: Array = Folk.who(salt, true)
	var bare := who.size()
	if f.weapon != "" or not f.wild:
		who.append_array(Gear.held_art(f.weapon if f.weapon != "" else "pipe"))
	var coat: Color = [Color("7a5a8a"), Color("a8703a"), Color("4a7a8a"), Color("8a4a4a"), Color("5a6a4a")][salt % 5]
	_person_art(who, Art.tints(coat, Folk.skin(salt), Color("4a4a56"), Color("33302e"), Folk.hair(salt), Color("5a5a4a")),
		f.position, 0.0, yaw(f), f.anim_phase, f.moving, f.running, "swing" if f.stab_t > 0.0 else ("one" if who.size() > bare else ""), 1.0 - f.stab_t / 0.25, f.hurt_flash / 0.2)


func _draw_resident(r: Resident) -> void:
	if r is Survivor and Art.ready():
		_draw_survivor(r)
		return
	if r is Friend and Art.ready():
		_draw_friend(r)
		return
	var pal := {
		"skin": Color("dcaa84"), "shirt": Color("3f9a5a"), "pants": Color("3d4a3a"),
		"shoes": Color("1b1b1f"), "hair": Color("2e2218"), "pack": false,
	}
	var pose := "swing" if r.stab_t > 0.0 else ""
	if Art.ready() and Experts.of(r.resident_name()) != "":
		_expert_art(r, r.resident_name())
		return
	if Art.ready():
		# 옷과 머리가 사람마다 달라요. 창은 보초를 설 때만 들어요
		var look := Bonds.looks(r.resident_name())
		var skin: Color = look["skin"]
		if r.bonds != null:
			skin = skin.lerp(Color("c3c4b4"), 0.75 * r.bonds.spread(r.resident_name()))
		var armed := r.role() == 1 or r.stab_t > 0.0 or r._rally > 0.0
		if r.sitting:
			# 엎어 놓은 나무 상자에 걸터앉아요
			var c := r.position / WorldMap.TILE - Vector2(yaw(r).x + yaw(r).y, yaw(r).y - yaw(r).x).normalized() * -0.09
			Funfair.box(self, c.x - 0.2, c.y - 0.2, c.x + 0.2, c.y + 0.2, 0.0, 14.0, Color("7d6243"))
		_person_art([look["body"], look["mop"], "w_pipe"] if armed else [look["body"], look["mop"]], Art.tints(look["coat"], skin, look["pants"], Color("33302e"), look["hair"]),
			r.position, 0.0, yaw(r), r.anim_phase, r.moving, r.running, "sit" if r.sitting else (pose if pose != "" else ("one" if armed else "")), 1.0 - r.stab_t / 0.25, r.hurt_flash / 0.2)
		return
	_draw_person(r.position, 0.0, yaw(r), r.anim_phase, r.moving, false, pose, pal, r.hurt_flash / 0.2)


## 내 가게에 오는 손님. 옷 색이 저마다 달라요.
func _draw_customer(c: Customer) -> void:
	var pal := {
		"skin": Color("dcaa84"), "shirt": c.shirt, "pants": Color("3d3d45"),
		"shoes": Color("1b1b1f"), "hair": Color("3a2a1c"), "pack": true,
	}
	if Art.ready():
		var salt := int(c.get_instance_id() / 64 % 9973)
		_person_art(Folk.who(salt, true), Art.tints(_faded(c.shirt, 0.55, 0.92), Folk.skin(salt), RAGS[salt % RAGS.size()][1].lightened(0.1), Color("33302e"), Folk.hair(salt), Color("6a6450")),
			c.position, 0.0, yaw(c), c.anim_phase, c.moving, c.running, "", 0.0, c.hurt_flash / 0.2)
		return
	_draw_person(c.position, 0.0, yaw(c), c.anim_phase, c.moving, c.scared, "", pal, c.hurt_flash / 0.2)


static func _raider_tint(salt: int) -> PackedColorArray:
	return Art.tints([Color("3f3f45"), Color("4a3a36"), Color("3a4240")][salt % 3], Folk.skin(salt).darkened(0.06), Color("34343a"), Color("232225"), [Color("9a352c"), Color("2a2322"), Color("8a7a5a")][salt / 3 % 3], Color("4a4438"))


## 플레이어: 입은 옷의 색, 멘 가방, 쓴 모자, 손에 든 무기가 그대로 보여요.
func player_tint() -> PackedColorArray:
	var skin := Color("dcb094")
	var bald := Tailor.hair_step(player) == 0
	var tint := Art.tints(Color("8a6052"), skin, Color("4a5160"), Color("3a3634"), skin.darkened(0.22) if bald else Tailor.hair_color(player))
	for pair: Array in [["body", 0], ["legs", 2], ["feet", 3], ["back", 5], ["head", 10]]:
		if player.worn.has(pair[0]):
			# 어두운 옷도 주름이 보이게 조금 밝혀요.
			tint[pair[1]] = _faded(Tailor.color(player, player.worn[pair[0]]).lightened(0.12), 0.12, 1.0)
	var seal: bool = player.sealed()
	if seal:
		# 방호복: 머리끝부터 발끝까지 한 색이고, 얼굴 창만 어두워요
		var cloth := Color(String(Gear.ARMORS[player.worn["body"]]["color"]))
		var dark: bool = player.worn["body"] == "sealarmy"
		tint = Art.tints(cloth, cloth.darkened(0.12) if dark else Color("8fa6ac"), cloth.darkened(0.06), Color("33363a"), cloth, tint[5], cloth)
	if player.vit.guts > 5.0:
		# 몸에 바른 것이 옷에 말라붙어 있어요.
		for i in [0, 1, 2]:
			tint[i] = tint[i].lerp(Color("5a1e1a"), 0.62 * minf(1.0, player.vit.guts / 45.0))
	return tint


func _player_art(pos: Vector2, lift: float, look: Vector2, pose: String, t: float, moving: bool, bare := false, ph := INF) -> void:
	var bald := Tailor.hair_step(player) == 0
	var seal: bool = player.sealed()
	var tint := player_tint()
	var who: Array[String] = ["woman" if player.lady else "human"]
	if player.worn.has("back"):
		who.append("pack")
	if not bald and not seal:
		who.append(Mane.under(Tailor.mop(player)) if player.worn.has("head") else Tailor.mop(player))
	if Tailor.beard_step(player) >= 2 and not bald and not seal:
		who.append("beardl")
	if player.worn.has("head") and not (seal and player.worn["body"] == "sealsuit") or seal and player.worn["body"] == "sealarmy":
		who.append(Gear.brim(player.worn["body"] if seal else player.worn["head"]))
	var hand: String = player.equipped if not bare else "fists"
	var guard := not bare and Shield.has(player)
	if hand != "fists":
		who.append_array(Gear.held_art(hand, guard and pose == "aim"))
	if guard:
		who.append("w_riot")
	if hand in Gear.TWO_HANDED and Gear.WEAPONS[hand]["gun"]:
		pose = {"": "long", "aim": "aiml"}.get(pose, pose)
	elif pose == "" and (hand != "fists" or guard):
		pose = "one"
	_person_art(who, tint, pos, lift, look, player.anim_phase if ph == INF else ph, moving, player.sprinting, pose, t, player.hurt_flash / 0.3, 1.0, 1.0,
		player if (player.aiming or player.edging or player.swing_t > 0.0) and pose in ["", "one", "long", "aim", "aiml", "swing", "lunge"] else null)


## 새 그림으로 사람 하나. who = 겹쳐 그릴 그림들 (몸, 가방, 모자, 무기), tint = 재질마다 곱할 색,
## t = 한 번 하고 끝나는 동작이 지난 정도 (0~1)
func _person_art(who: Array, tint: PackedColorArray, pos: Vector2, lift: float, look: Vector2, ph: float, moving: bool, fast: bool,
		pose: String, t: float, flash: float, alpha := 1.0, big := 1.0, tread: Node2D = null) -> void:
	var ground := _iso(pos)
	var surface := world.lift_of(world.roof_of(world.cell_of(pos))) * WorldMap.LOW_H if lift > 0.5 else 0.0
	var height := lift * WorldMap.LOW_H
	if not pose in ["down", "sit", "ride", "scoot", "cycle", "horse"] and not _aboard:
		var shrink := clampf(1.0 - maxf(0.0, height - surface) / 160.0, 0.5, 1.0) * float({"brute": 1.45, "zfat": 1.2, "zhulk": 2.5, "zsubj": 2.5, "zheavy": 1.25, "kid": 0.74, "kidl": 0.7, "zkid": 0.74, "zkidl": 0.7}.get(who[0], 1.0))
		_m.poly(_ellipse(ground - Vector2(0, surface), 10.0 * shrink, 4.6 * shrink), Color(0, 0, 0, 0.3 * alpha))
	var at := ground - Vector2(0, height)
	var hurt := clampf(flash, 0.0, 1.0) * 0.6
	if who[0] == "woman":
		big *= Folk.SMALL
	# 겨눈 채 걸을 때: 윗몸은 겨눈 자세 그대로고, 다리는 실제로 가는 쪽으로 디뎌요 (뒷걸음, 옆걸음)
	if tread != null:
		_tread(tread)
	var legs: Array = Art.tread(look, tread.get_meta("go", 0), tread.get_meta("stride", 0.0), who[0]) if tread != null and moving else []
	var stamp: bool = tread == player and player.swing_t > 0.0 and player.swing_kind == "stomp"
	if stamp:
		legs = Art.stamp(look, t, who[0])
	var f := Art.frame(who[0], look, ph, moving and legs.is_empty(), fast, pose, t, _time)
	if not _aboard and _waist <= 0.0 and height - surface < 30.0 and not pose in ["ride", "scoot", "cycle", "horse"]:
		_cast_shadow(who, f, legs, pos, ground - Vector2(0, surface), alpha, big)
	for lay: Array in legs:
		var c := tint[lay[0]].lerp(Color(1.0, 0.3, 0.25), hurt)
		c.a = alpha
		_m.sprite(lay[1], at, c, big)
	if not legs.is_empty() and not stamp:
		at.y += (float({"aim": -0.03, "aiml": -0.04, "swing": -0.05, "lunge": -0.07}.get(pose, -0.015)) + 0.06 + 0.02 * cos(tread.get_meta("stride", 0.0) * 2.0)) * 30.3 * big      # 걸음에 맞춰 윗몸도 오르내려요
	for one: String in who:
		for lay: Array in Art.layers(one, f[0], f[1]):
			if not legs.is_empty() and one in Folk.BODIES and (lay[0] == 2 or lay[0] == 3):
				continue
			var c := tint[lay[0]]
			if hurt > 0.0:
				c = c.lerp(Color(1.0, 0.3, 0.25), hurt)
			c.a = alpha * (0.88 if one == "w_riot" else 1.0)      # 방패 너머가 비쳐요
			_m.sprite(lay[1] if _waist <= 0.0 else _above(lay[1], _waist), at, c, big)


## 몸 모양 그대로 땅에 눕는 그림자. 낮에는 해의 반대쪽으로, 밤에는 가까운 등불의 반대쪽으로 누워요
func _cast_shadow(who: Array, f: Array, legs: Array, pos: Vector2, foot: Vector2, alpha: float, big: float) -> void:
	for one: Array in sun.casts(pos, _in_shade):
		var col := Color(0.01, 0.015, 0.04, one[1] * alpha)
		for lay: Array in legs:
			Sunshine.lay(_m, lay[1], foot, one[0], col, big)
		for w: String in who:
			for lay: Array in Art.layers(w, f[0], f[1]):
				if not legs.is_empty() and w in Folk.BODIES and (lay[0] == 2 or lay[0] == 3):
					continue
				Sunshine.lay(_m, lay[1], foot, one[0], col, big)


## 사람 모양 하나를 그려요. 플레이어와 좀비, 손님이 같이 써요.
func _draw_person(pos: Vector2, lift: float, look: Vector2, ph: float, moving: bool, fast: bool,
		pose: String, pal: Dictionary, flash: float, scale_k: float = 1.0) -> void:
	var red := Color("ff3b30")
	var skin: Color = pal["skin"].lerp(red, flash * 0.7)
	var shirt: Color = pal["shirt"].lerp(red, flash * 0.7)
	var pants: Color = pal["pants"].lerp(red, flash * 0.5)
	var shoes: Color = pal["shoes"]
	var hair: Color = pal["hair"]
	var has_pack: bool = pal["pack"]
	var ground := _iso(pos)
	_draw_person_at(ground, pos, lift, look, ph, moving, fast, pose, skin, shirt, pants, shoes, hair, has_pack, scale_k)


func _draw_person_at(ground: Vector2, pos: Vector2, lift: float, look: Vector2, ph: float, moving: bool, fast: bool,
		pose: String, skin: Color, shirt: Color, pants: Color, shoes: Color, hair: Color, has_pack: bool, scale_k: float) -> void:
	# 그림자: 발밑 바닥(거리 또는 지붕)에 떨어져요.
	var surface := 0.0
	if lift > 0.3:
		var cell := world.cell_of(pos)
		surface = WorldMap.height_of(world.roof_of(cell))
		if surface > lift * WorldMap.LOW_H + 1.0:
			surface = 0.0
		if world.bridges.has(Vector3i(cell.x, cell.y, roundi((lift * WorldMap.LOW_H - WorldMap.LOW_H) / WorldMap.FLOOR_H) + 1)):
			surface = lift * WorldMap.LOW_H
	var height := lift * WorldMap.LOW_H
	var gap := maxf(0.0, height - surface)
	var shrink := clampf(1.0 - gap / 160.0, 0.5, 1.0)
	_m.poly(
		_ellipse(ground - Vector2(0, surface), 11.0 * shrink, 5.5 * shrink), Color(0, 0, 0, 0.35))

	var feet := ground - Vector2(0, height)
	# 덩치는 크게, 기는 놈은 작게: 발을 기준으로 전체를 늘이거나 줄여요.
	var from := _m.pts.size()
	_draw_body(feet, look, ph, moving, fast, pose, skin, shirt, pants, shoes, hair, has_pack)
	if scale_k != 1.0:
		_m.grow(from, feet, scale_k)


func _draw_body(feet: Vector2, look: Vector2, ph: float, moving: bool, fast: bool,
		pose: String, skin: Color, shirt: Color, pants: Color, shoes: Color, hair: Color, has_pack: bool) -> void:
	var l := look.normalized()
	var along := Vector2(l.x, l.y * 0.5)      # 바라보는 방향 (바닥에 눕힌 모양)
	var side := Vector2(-l.y, l.x * 0.5)      # 몸의 좌우 방향

	if pose == "down":
		# 쓰러진 모습
		pants.a = modulate_corpse
		shirt.a = modulate_corpse
		hair.a = modulate_corpse
		var a := feet - along * 12.0
		var b := feet + along * 10.0
		_limb(a, feet, pants, 6.0)
		_limb(feet - Vector2(0, 3), b - Vector2(0, 3), shirt, 10.0)
		_m.circle(b + along * 7.0 - Vector2(0, 4), 6.0, hair)
		return

	var swing := 0.0
	var step_up := 0.0
	var bob := sin(_time * 2.2) * 0.6
	var lean := Vector2.ZERO
	if moving and (pose == "" or pose == "shamble" or pose == "reach"):
		swing = 10.0 if fast else 6.5
		step_up = 6.0 if fast else 3.5
		bob = absf(sin(ph)) * (2.5 if fast else 1.5)
		lean = along * (5.0 if fast else 2.0)
	if pose == "shamble" or pose == "reach" or pose == "lunge":
		lean += along * 4.0               # 좀비는 늘 앞으로 구부정해요
		step_up *= 0.5

	var foot_l := feet + side * 3.0 + along * swing * sin(ph) - Vector2(0, maxf(0.0, cos(ph)) * step_up)
	var foot_r := feet - side * 3.0 - along * swing * sin(ph) - Vector2(0, maxf(0.0, -cos(ph)) * step_up)
	var hip := feet - Vector2(0, 17.0 + bob)
	var shoulder := hip - Vector2(0, 15.0) + lean
	var head := shoulder - Vector2(0, 8.0) + lean * 0.3
	var arm_drop := 8.0 if fast else 12.0
	var hand_l := shoulder + side * 6.0 + Vector2(0, arm_drop) - along * swing * 0.9 * sin(ph)
	var hand_r := shoulder - side * 6.0 + Vector2(0, arm_drop) + along * swing * 0.9 * sin(ph)

	if pose == "climb":
		# 벽에 매달려 팔을 위로 뻗고 다리를 번갈아 차요.
		var kick := sin(_time * 16.0) * 2.5
		foot_l = feet + side * 3.0 + Vector2(0, kick)
		foot_r = feet - side * 3.0 - Vector2(0, kick)
		hand_l = shoulder + side * 5.0 + along * 4.0 - Vector2(0, 13.0 + kick)
		hand_r = shoulder - side * 5.0 + along * 4.0 - Vector2(0, 13.0 - kick)
	elif pose == "air":
		# 공중에서는 무릎을 당기고 팔을 앞으로 뻗어요.
		foot_l = feet + side * 3.0 + along * 5.0 - Vector2(0, 8.0)
		foot_r = feet - side * 3.0 - along * 4.0 - Vector2(0, 5.0)
		hand_l = shoulder + side * 6.0 + along * 7.0 + Vector2(0, 1.0)
		hand_r = shoulder - side * 6.0 + along * 7.0 + Vector2(0, 3.0)
		shoulder += along * 3.0
		head += along * 3.0
	elif pose == "aim":
		# 총을 앞으로 겨눠요.
		hand_r = shoulder - side * 3.0 + along * 11.0 + Vector2(0, 3.0)
		hand_l = shoulder + side * 3.0 + along * 9.0 + Vector2(0, 4.0)
	elif pose == "swing":
		# 한 팔을 앞으로 뻗어 몽둥이를 휘둘러요.
		hand_r = shoulder - side * 4.0 + along * 13.0 + Vector2(0, 2.0)
		hand_l = shoulder + side * 6.0 + Vector2(0, 10.0)
		shoulder += along * 2.0
		head += along * 2.0
	elif pose == "reach" or pose == "lunge":
		# 두 팔을 앞으로 뻗어요. 공격할 때는 더 멀리 뻗어요.
		var reach := 16.0 if pose == "lunge" else 11.0
		var sway := sin(_time * 9.0) * 1.5
		hand_l = shoulder + side * 5.0 + along * reach + Vector2(0, 1.0 + sway)
		hand_r = shoulder - side * 5.0 + along * reach + Vector2(0, 1.0 - sway)

	var away := l.y < -0.1                    # 카메라를 등지고 있는지
	var l_is_back := side.y < 0.0             # 왼팔이 화면 뒤쪽인지
	var sl := shoulder + side * 5.0
	var sr := shoulder - side * 5.0

	# 뒤쪽 팔 → 다리 → (가방) → 몸통 → (가방) → 앞쪽 팔 → 머리
	if l_is_back:
		_limb(sl, hand_l, shirt.darkened(0.25), 4.0)
		_m.circle(hand_l, 2.2, skin.darkened(0.15))
	else:
		_limb(sr, hand_r, shirt.darkened(0.25), 4.0)
		_m.circle(hand_r, 2.2, skin.darkened(0.15))
	_limb(hip + side * 2.5, foot_l, pants, 5.0)
	_limb(hip - side * 2.5, foot_r, pants, 5.0)
	_m.circle(foot_l, 3.0, shoes)
	_m.circle(foot_r, 3.0, shoes)

	var pack_pos := hip.lerp(shoulder, 0.6) - along * 5.0
	if has_pack and not away:
		_m.circle(pack_pos, 6.0, PACK)
	_limb(hip, shoulder, shirt, 10.0)
	if has_pack and away:
		_m.circle(pack_pos, 6.5, PACK)
		_m.circle(pack_pos - Vector2(0, 1), 3.0, PACK.darkened(0.3))

	if l_is_back:
		_limb(sr, hand_r, shirt.lightened(0.05), 4.0)
		_m.circle(hand_r, 2.2, skin)
	else:
		_limb(sl, hand_l, shirt.lightened(0.05), 4.0)
		_m.circle(hand_l, 2.2, skin)

	if pose == "aim":
		_m.line(hand_r, hand_r + along * 13.0, Color("2b2b30"), 4.0)
	if pose == "swing":
		var tip := hand_r + along * 20.0 - Vector2(0, 4.0)
		_m.line(hand_r, tip, Color("6b4a2b"), 4.0)
		_m.circle(tip, 2.5, Color("8a6238"))

	_m.circle(head, 6.3, hair)
	if not away:
		_m.circle(head + along * 2.4 + Vector2(0, 1.6), 4.6, skin)
