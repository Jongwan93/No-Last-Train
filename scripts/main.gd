extends Node2D
## 게임 시작점. 월드, 플레이어, 카메라, HUD를 코드로 만들어 붙여요.

var world: WorldMap
var player: Player
var hud: Hud
var view: IsoView
var cam: Camera2D
var zombies: Node
var cycle: DayCycle
var night_tint: CanvasModulate
var lamp: PointLight2D
var torch: PointLight2D           # 손전등과 전조등
var glare: Glare                   # 총구의 불빛, 등불의 빛무리, 빛줄기
var mood: Mood
var weather: Weather              # 비, 눈, 천둥번개
var sleep: Sleep                  # 잠자기
var ambience: Ambience            # 배경 소리
var score: Score                  # 배경음악
var trader: Trader                # 시작 지점에서 가장 가까운 거점의 상인
var traders := {}                 # 상인이 있는 칸 → Trader
var _cull := 0.0

const PLACE_NAMES: Array[String] = ["광장 조합", "외곽 공방", "강변 마을", "북쪽 초소"]
const PLACE_BIAS: Array[Dictionary] = [
	{"food": 1.5, "bandage": 1.4},     # 먹을 것과 약이 모자란 곳
	{"scrap": 1.3, "part": 1.25},      # 쇠붙이를 다루는 곳
	{"plank": 1.6, "food": 1.2},
	{"bandage": 1.5, "part": 1.2},
]
var trade_open := false
var skills_open := false
var craft_open := false            # 만들기 창 (craft_panel.gd)
var loot_open := false             # 둘레 뒤지기 창 (loot_panel.gd)
var craft_here := false            # 작업대에서 연 것이면, 작업대를 떠날 때 닫혀요
var gear_tab := 0                 # 장비 쪽에서 보고 있는 갈래 (Trader.TABS)
var gear_page := false             # 상인 창에서 장비 쪽을 보고 있는지
var base: BaseSim
var shop: ShopSim
var bounty: Bounty
var pause: PauseMenu
var goals: Goals
var lift: Lift                    # 승강기
var room_lamps: Array[PointLight2D] = []   # 노래방이나 술집처럼 조명이 있는 방의 빛
var street_lamps: Array[PointLight2D] = []
var underground: Underground
var rig: Rig
var home_lamps: Array[PointLight2D] = []   # 내 거점의 등불 (가까운 시설 몇 개만)
var _ash := 0.0                    # 둘레의 매캐한 공기 (서서히 바뀌어요)
var fire_lamp: PointLight2D       # 야영지 모닥불 빛
var customers: Node
var shop_open := false
var bed_open := false
var diff_open := false
var _was_safe := false
var _since_save := 999.0
var sfx: Sfx
var _shake := 0.0
var _last_money := 0
var residents: Node
var raiders: Node
var wildlife: Wildlife            # 짐승들
var locks: Locks                  # 잠긴 문과 차, 경보기
var upkeep: Upkeep                 # 낡음과 손보기, 주민이 짓는 설계도
var moat: Moat                     # 해자와 도개교, 차고 셔터
var watch: Nightwatch             # 투광등과 마당등, 경보 종
var sentry: Sentry               # 저절로 쏘는 총 (sentry.gd)
var doors: Doors                  # 빗장과 철문, 저절로 열리는 문
var lock_panel: LockPanel
var salon: Salon
var events: WorldEvents           # 헬기, 보급품, 떠도는 무리
var radio: Radio
var corpses: Corpses
var infants: Infants
var prison: Prison
var funfair: Funfair
var midway: Midway
var crafts: Crafts                 # 작은 마을마다 하나씩 있는 일 (crafts.gd)
var deeds: Deeds                   # 주유소와 폐차장 같은 시설에서 하는 일 (deeds.gd)
var laps: Laps                     # 경주장 한 바퀴의 기록 (laps.gd)
var zoo: Zoo
var music: Music
var garage: Garage
var company: Company
var forts: Forts                  # 사람이 사는 요새들
var story: Story                  # 한 가족의 쪽지와 숨은 산장
var trail: Trail                  # 지하 연구소로 이어지는 단서들
var experts: Experts              # 쉘터에 데려오는 전문가들
var refuge: Refuge                # 달아난 연구원들의 집
var crossing: Crossing            # 동쪽 끝의 다리와 치유약, 결말
var signals: Signals              # 멀리서 보이는 연기와 불빛
var visits: Visits                # 은신처로 찾아오는 사람
var storms: Storms                # 태풍, 홍수, 눈보라
var strain: Strain
var bonds: Bonds                  # 거점 사람들끼리의 관계
var choices: Choices              # 어려운 선택
var people: People                # 떠도는 사람, 갇힌 사람, 소굴
var fire: Fire
var home: Homestead               # 물, 요리, 보관함
var lures: Lures                  # 던져서 소리로 꾀어내는 것들
var ask: Ask = null               # 옆에 있는 것에 할 일을 고르는 창 (ask.gd)
var woods: Woods
var boarding: Boarding            # 차 문을 열고 타고 내리는 몸짓
var ranch: Ranch                  # 내가 기르는 짐승들
var pet_of: Animal = null         # 돌보기 창을 띄운 짐승
var _raid_time := 0.0              # 오늘 약탈단이 올 수도 있는 시각 (그날 아침부터의 초)
var _raid_checked := false
var _raid_luck := 1.0               # 오늘 약탈단이 올 운. 아침에 정해요

const ZOOM := 1.05                # 평소에 보이는 크기이자 가장 먼 크기 (숫자를 키우면 더 가까이 보여요)
const ZOOM_IN := 2.3              # 휠로 가장 가까이 당겼을 때
const ZOOM_STEP := 1.14           # 휠 한 칸에 몇 배씩 당기는지
var near := ZOOM                  # 휠로 맞춰 둔 크기. 화면은 여기까지 부드럽게 따라가요
var _nearing: Tween = null
var bag_open := false
var body_open := false
var build_open := false
var note_open := false

const RAID_MIN_WEALTH := 80        # 거점 재산이 이보다 적으면 약탈단이 안 와요
var _want_save := false           # 저장 예약 (동작이 끝나면 저장해요)
var _save_note := ""

var vehicles: Node                # 탈것들 (지금 올라와 있는 구역의 것만)
var _veh_used := {}               # 플레이어가 타거나 손댄 적 있는 탈것의 번호 (원래 자리에 다시 생기지 않게)
var _made := 0
var _veh_records := {}            # 탄 적 있는 탈것 중 먼 곳에 세워 둔 것들. 번호 → 상태
var books_open := false
var admin: Admin                   # 관리자 모드 (F4)
var trunk_open := false
var trunk_taking := false          # 짐칸 창에서 꺼내는 중인지 (아니면 싣는 중)
var trunk_page := 0
var trunk_of: Object = null        # 짐칸을 열어 둔 탈것
var _ztick := 0.0
var _zactive := {}                # 좀비를 풀어 둔 구역들
var _nests := {}                  # 구역 → 처음부터 거기 있던 좀비 중 남은 것들 [x, y, 종류]
var page := ""                    # 읽고 있는 쪽지나 벽보
var page_at := Vector2.ZERO
var _zpop := {}                   # 구역 → [남은 좀비 수, 그걸 센 날] (멀어져서 거둔 구역)

var test_map := false             # 자동 시험에서만 true로 둬요
var maps: Maps                    # 주운 지도들 (maps.gd)
var skip_intro := false           # 자동 시험에서 직업 고르기를 건너뛰어요
var map_seed := 0                 # 0이 아니면 이 씨앗의 지도로 시작해요 (같은 숫자 = 같은 지도)


func _ready() -> void:
	RenderingServer.set_default_clear_color(Color("17181b"))

	Difficulty.load_settings()
	# 새로 시작하기로 했을 때만 저장된 이야기를 지워요.
	var newcomer: Dictionary = StartScreen.next
	StartScreen.next = {}
	Era.id = String(newcomer.get("era", "now"))
	Era.today = 1
	if not newcomer.is_empty():
		SaveGame.delete()
	if not test_map and not skip_intro:
		Lang.use(Lang.home() if Difficulty.lang == "" else Difficulty.lang)
		get_window().title = Lang.t(StartScreen.NAME)
	if not test_map and not skip_intro and not Difficulty.fullscreen:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_MAXIMIZED)      # 화면을 꽉 채워서 시작해요
	add_to_group("fx_shake")
	sfx = Sfx.new()
	add_child(sfx)
	world = WorldMap.new()
	world.test_map = test_map
	world.seed = map_seed
	world.start_town = String(newcomer.get("town", ""))
	add_child(world)
	if not test_map:
		world.zombie_target = Difficulty.zombie_count

	player = Player.new()
	player.world = world
	player.position = world.center_of(world.start_cell)
	player.char_name = world.random_name()
	Tailor.fresh_face(player)
	add_child(player)

	vehicles = Node.new()
	add_child(vehicles)
	world.sector_loaded.connect(_spawn_vehicles)
	world.sector_unloaded.connect(_unload_vehicles)
	for key: Vector2i in world.loaded_keys():
		_spawn_vehicles(key)

	zombies = Node.new()
	add_child(zombies)
	if test_map:
		_spawn_zombies()
	else:
		_stream_zombies()

	cycle = DayCycle.new()
	cycle.world = world
	add_child(cycle)
	cycle.night_started.connect(_on_night)
	cycle.day_started.connect(_on_day)
	cycle.raid_wave.connect(func(count: int) -> void:
		if not sleep.passes_by():
			_spawn_raid(count, "또 신음 소리가 가까워진다"))
	weather = Weather.new()
	weather.world = world
	add_child(weather)
	sleep = Sleep.new()
	sleep.main = self
	sleep.world = world
	sleep.player = player
	sleep.cycle = cycle
	add_child(sleep)
	ambience = Ambience.new()
	ambience.world = world
	ambience.player = player
	ambience.sfx = sfx
	add_child(ambience)
	sfx.walled = _walled
	score = Score.new()
	score.main = self
	score.world = world
	score.player = player
	add_child(score)
	base = BaseSim.new()
	base.world = world
	base.player = player
	base.cycle = cycle
	add_child(base)
	customers = Node.new()
	add_child(customers)
	residents = Node.new()
	add_child(residents)
	raiders = Node.new()
	add_child(raiders)
	_plan_raiders()
	cycle.day_started.connect(func(_d: int) -> void: _plan_raiders())
	world.residents_changed.connect(_sync_residents)
	shop = ShopSim.new()
	shop.world = world
	shop.player = player
	shop.cycle = cycle
	shop.customers = customers
	add_child(shop)
	base.shop = shop
	bounty = Bounty.new()
	bounty.world = world
	bounty.player = player
	bounty.cycle = cycle
	bounty.raiders = raiders
	add_child(bounty)
	goals = Goals.new()
	goals.world = world
	goals.player = player
	goals.cycle = cycle
	goals.bounty = bounty
	add_child(goals)
	cycle.day_started.connect(func(_d: int) -> void:
		bounty.on_new_day(traders)
		shop.arms = maxf(0.0, shop.arms - ShopSim.ARMS_FADE))
	base.settled.connect(func(text: String) -> void: hud.show_message(text, 7.0))
	setup_traders()
	world.sector_loaded.connect(func(_key: Vector2i) -> void:
		for c: Vector2i in world.trader_cells:
			_ensure_trader(c))
	cycle.day_started.connect(func(_d: int) -> void:
		for t: Trader in traders.values():
			t.on_new_day())
	_setup_night_look()

	view = IsoView.new()
	view.world = world
	view.player = player
	view.zombies = zombies
	view.customers = customers
	view.residents = residents
	view.raiders = raiders
	view.vehicles = vehicles
	locks = Locks.new()
	locks.main = self
	locks.world = world
	locks.player = player
	locks.on = not skip_intro and not test_map
	add_child(locks)
	player.locks = locks
	upkeep = Upkeep.new()
	upkeep.world = world
	upkeep.player = player
	add_child(upkeep)
	moat = Moat.new()
	moat.world = world
	moat.player = player
	add_child(moat)
	watch = Nightwatch.new()
	watch.world = world
	watch.player = player
	watch.add_to_group("nightwatch")
	add_child(watch)
	doors = Doors.new()
	doors.world = world
	doors.player = player
	add_child(doors)
	sentry = Sentry.new()
	sentry.main = self
	sentry.world = world
	sentry.player = player
	sentry.add_to_group("sentry")
	add_child(sentry)
	world.sentry_down.connect(func(c: Vector2i) -> void:
		if world.center_of(c).distance_to(player.position) < 1200.0:
			hud.show_message("앞마당 터렛이 쓰러졌다!", 2.5)
			shake(3.0))
	home = Homestead.new()
	home.main = self
	home.world = world
	home.player = player
	add_child(home)
	player.home = home
	underground = Underground.new()
	underground.main = self
	underground.world = world
	underground.player = player
	add_child(underground)
	player.underground = underground
	rig = Rig.new()
	rig.main = self
	rig.world = world
	rig.player = player
	add_child(rig)
	player.rig = rig
	view.rig = rig
	lures = Lures.new()
	lures.world = world
	lures.player = player
	add_child(lures)
	player.lures = lures
	view.under.append(lures)
	var axes := Hurl.new()
	axes.world = world
	axes.player = player
	add_child(axes)
	player.axes = axes
	view.under.append(axes)
	music = Music.new()
	music.main = self
	music.world = world
	music.player = player
	add_child(music)
	player.music = music
	garage = Garage.new()
	garage.main = self
	garage.world = world
	garage.player = player
	add_child(garage)
	company = Company.new()
	company.main = self
	company.world = world
	company.player = player
	add_child(company)
	player.company = company
	cycle.day_started.connect(company.on_day)
	bonds = Bonds.new()
	bonds.main = self
	bonds.world = world
	bonds.player = player
	bonds.cycle = cycle
	bonds.auto = not skip_intro and not test_map
	upkeep.bonds = bonds
	add_child(bonds)
	cycle.day_started.connect(bonds.on_day)
	forts = Forts.new()
	forts.main = self
	forts.world = world
	forts.player = player
	forts.cycle = cycle
	forts.auto = not skip_intro and not test_map
	add_child(forts)
	player.forts = forts
	cycle.day_started.connect(forts.on_day)
	people = People.new()
	people.main = self
	people.world = world
	people.player = player
	people.cycle = cycle
	people.forts = forts
	people.auto = forts.auto
	add_child(people)
	cycle.day_started.connect(people.on_day)
	choices = Choices.new()
	choices.main = self
	choices.world = world
	choices.player = player
	choices.cycle = cycle
	choices.forts = forts
	choices.people = people
	choices.auto = forts.auto
	add_child(choices)
	cycle.day_started.connect(choices.on_day)
	cycle.night_started.connect(choices.on_night)
	visits = Visits.new()
	visits.main = self
	visits.world = world
	visits.player = player
	visits.cycle = cycle
	visits.forts = forts
	visits.people = people
	add_child(visits)
	cycle.day_started.connect(visits.on_day)
	story = Story.new()
	story.main = self
	story.world = world
	story.player = player
	add_child(story)
	trail = Trail.new()
	trail.main = self
	trail.world = world
	trail.player = player
	add_child(trail)
	refuge = Refuge.new()
	refuge.main = self
	refuge.world = world
	refuge.player = player
	add_child(refuge)
	view.under.append(refuge)
	experts = Experts.new()
	experts.main = self
	experts.world = world
	experts.player = player
	add_child(experts)
	cycle.day_started.connect(experts.on_day)
	cycle.night_started.connect(experts.on_night)
	crossing = Crossing.new()
	crossing.main = self
	crossing.world = world
	crossing.player = player
	add_child(crossing)
	view.under.append(crossing)
	view.over.append(crossing)
	cycle.mains_out.connect(_on_mains_out)
	corpses = Corpses.new()
	corpses.main = self
	corpses.world = world
	corpses.player = player
	add_child(corpses)
	player.corpses = corpses
	infants = Infants.new()
	infants.main = self
	infants.world = world
	infants.player = player
	add_child(infants)
	prison = Prison.new()
	prison.main = self
	prison.world = world
	prison.player = player
	add_child(prison)
	cycle.night_started.connect(prison.on_night)
	funfair = Funfair.new()
	funfair.main = self
	funfair.world = world
	funfair.player = player
	add_child(funfair)
	view.funfair = funfair
	ambience.funfair = funfair
	midway = Midway.new()
	midway.main = self
	midway.world = world
	midway.player = player
	midway.view = view
	add_child(midway)
	view.midway = midway
	view.under.append(midway)
	view.over.append(midway)
	ambience.midway = midway
	crafts = Crafts.new()
	crafts.main = self
	crafts.world = world
	crafts.player = player
	add_child(crafts)
	view.over.append(crafts)
	deeds = Deeds.new()
	deeds.main = self
	deeds.world = world
	deeds.player = player
	add_child(deeds)
	laps = Laps.new()
	laps.main = self
	laps.world = world
	laps.player = player
	add_child(laps)
	zoo = Zoo.new()
	zoo.main = self
	zoo.world = world
	zoo.player = player
	add_child(zoo)
	view.zoo = zoo
	storms = Storms.new()
	storms.main = self
	storms.world = world
	storms.player = player
	storms.cycle = cycle
	storms.view = view
	storms.auto = not skip_intro and not test_map
	add_child(storms)
	view.storms = storms
	player.storms = storms
	view.under.append(infants)
	view.infants = infants
	ambience.corpses = corpses
	view.bodies = corpses
	strain = Strain.new()
	strain.world = world
	strain.player = player
	add_child(strain)
	view.under.append(strain)
	view.over.append(strain)
	fire = Fire.new()
	fire.main = self
	fire.world = world
	fire.player = player
	add_child(fire)
	player.fire = fire
	view.under.append(fire)
	view.over.append(fire)
	events = WorldEvents.new()
	events.main = self
	events.world = world
	events.player = player
	events.cycle = cycle
	events.auto = not skip_intro and not test_map
	add_child(events)
	cycle.day_started.connect(events.on_day)
	view.under.append(events)
	view.over.append(events)
	radio = Radio.new()
	radio.main = self
	radio.world = world
	radio.player = player
	radio.events = events
	add_child(radio)
	var eaves := Eaves.new()
	eaves.main = self
	eaves.world = world
	eaves.player = player
	eaves.radio = radio
	radio.eaves = eaves
	add_child(eaves)
	events.radio = radio
	player.radio = radio
	wildlife = Wildlife.new()
	wildlife.world = world
	wildlife.player = player
	wildlife.view = view
	wildlife.sfx = sfx
	wildlife.auto = not skip_intro
	add_child(wildlife)
	view.animals = wildlife
	woods = Woods.new()
	woods.world = world
	woods.player = player
	add_child(woods)
	boarding = Boarding.new()
	boarding.world = world
	boarding.player = player
	add_child(boarding)
	player.boarding = boarding
	view.boarding = boarding
	ranch = Ranch.new()
	ranch.main = self
	ranch.world = world
	ranch.player = player
	ranch.cycle = cycle
	ranch.wildlife = wildlife
	add_child(ranch)
	ranch.notice.connect(func(text: String) -> void: hud.show_message(text, 5.0))
	add_child(view)
	glare = Glare.new()
	glare.world = world
	add_child(glare)

	cam = Camera2D.new()
	cam.zoom = Vector2.ONE * ZOOM
	cam.position_smoothing_enabled = true
	cam.position_smoothing_speed = 8.0
	# 카메라가 지도 밖을 너무 많이 비추지 않게 막아요.
	cam.limit_left = int(-world.height * WorldMap.ISO_W * 0.5) - 80
	cam.limit_right = int((world.width - world.low) * WorldMap.ISO_W * 0.5) + 80
	cam.limit_top = int(world.low * WorldMap.ISO_H * 0.5) - int(WorldMap.height_of(12)) - 80
	cam.limit_bottom = int((world.width + world.height) * WorldMap.ISO_H * 0.5) + 80
	add_child(cam)
	_follow()
	cam.reset_smoothing()

	mood = Mood.new()
	add_child(mood)
	signals = Signals.new()
	signals.main = self
	signals.world = world
	signals.player = player
	signals.forts = forts
	signals.people = people
	add_child(signals)
	hud = Hud.new()
	hud.layer = 2
	add_child(hud)
	hud.setup_minimap(world)
	hud.underground = underground
	maps = Maps.new()
	maps.main = self
	maps.world = world
	maps.player = player
	add_child(maps)
	maps.begin()
	player.maps = maps
	hud.setup_map(maps, world, player)
	hud.setup(player, cycle)
	admin = Admin.new()
	admin.main = self
	admin.world = world
	admin.player = player
	add_child(admin)
	hud.admin.admin = admin
	hud.admin.closed.connect(func() -> void: hud.admin.visible = false)
	lift = Lift.new()
	lift.world = world
	lift.player = player
	lift.view = view
	hud.add_child(lift)
	lock_panel = LockPanel.new()
	lock_panel.locks = locks
	lock_panel.player = player
	hud.add_child(lock_panel)
	salon = Salon.new()
	salon.player = player
	hud.add_child(salon)
	hud.bag.closed.connect(func() -> void: bag_open = false)
	hud.skills.closed.connect(func() -> void: skills_open = false)
	hud.shelter.experts = experts
	hud.craft.closed.connect(func() -> void: craft_open = false)
	hud.loot.closed.connect(func() -> void: loot_open = false)
	hud.build.closed.connect(func() -> void: build_open = false)
	hud.body.closed.connect(func() -> void: body_open = false)
	hud.page.closed.connect(func() -> void:
		if pause.is_open:
			pause.close()
		close_text())
	hud.page.key_clicked.connect(_on_window_key)
	pause = PauseMenu.new()
	pause.main = self
	pause.hud = hud
	add_child(pause)
	player.message.connect(hud.show_message)
	player.felt.connect(hud.thought.say)
	player.died.connect(_on_player_died)
	player.floor_changed.connect(_on_floor_changed)
	shop.notice.connect(func(text: String) -> void: hud.show_message(text, 3.0))
	goals.notice.connect(func() -> void: Sfx.play("ui"))
	bounty.notice.connect(func(text: String) -> void:
		hud.show_message(text, 5.0)
		Sfx.play("levelup"))

	# 저장 파일이 있으면 그 동네를, 없으면 새 동네를 뒤에 깔고 첫 화면을 띄워요.
	var loaded := SaveGame.exists() and SaveGame.read(self)
	if not newcomer.is_empty():
		maps.open_all = bool(newcomer.get("maps", false))
		_begin_story(newcomer)
	elif not test_map and not skip_intro:
		var start := StartScreen.new()
		start.saved = loaded
		start.broken = SaveGame.exists() and not loaded
		_show_start(start)
	_since_save = 0.0
	_follow()
	cam.reset_smoothing()
	_sync_residents()
	forts.settle()
	for key: Vector2i in world.loaded_keys():
		people.arrive(key)
		story.arrive(key)
		trail.arrive(key)
		refuge.arrive(key)
		experts.arrive(key)
	world.zone_formed.connect(func() -> void: hud.show_message("들어올 데를 다 막았다. 문이 버티는 동안은 숨을 돌릴 수 있다", 2.5))
	world.fence_broken.connect(func(c: Vector2i) -> void:
		hud.show_message("덩치가 울타리를 부쉈다!", 2.0)
		Sfx.play("break", world.center_of(c))
		shake(4.0))
	world.wall_broken.connect(func(e: Vector3i) -> void:
		Sfx.play("break", Carpentry.middle(e))
		get_tree().call_group("fx_view", "burst", Carpentry.middle(e), 0.4, Carpentry.dust, 16)
		shake(4.0))
	world.rattled.connect(func(c: Vector2i) -> void:
		var far := world.center_of(c).distance_to(player.position)
		if far < Snares.HEARD and not player.dead and not player.away:
			var said := "%s에서 깡통이 울린다!" % ("바로 앞" if far < 150.0 else Snares.toward(player.position, world.center_of(c)))
			if player.asleep:
				sleep.wake(said)
			else:
				hud.show_message(said, 2.5))
	world.roof_fell.connect(func(cells: Array) -> void:
		Sfx.play("break", world.center_of(cells[0]), 3.0, 0.8)
		shake(7.0)
		player.roof_down(cells))
	world.car_broken.connect(func(c: Vector2i) -> void:
		hud.show_message("길을 막아 둔 차가 망가졌다!", 2.5)
		Sfx.play("break", world.center_of(c))
		shake(4.0))
	world.barricade_broken.connect(func(c: Vector2i) -> void:
		Sfx.play("break", world.center_of(c))
		shake(4.0))
	shop.notice.connect(func(text: String) -> void:
		if text.contains("사 갔다"):
			Sfx.play("bell"))
	_last_money = player.money
	world.barricade_broken.connect(func(_c: Vector2i) -> void: hud.show_message("바리케이드가 부서졌다!", 2.0))


func _process(delta: float) -> void:
	# 플레이어 주변의 지도를 준비하고, 가까운 구역에 좀비를 풀어요.
	world.focus(player.position)
	if player.vehicle != null:
		_veh_used[player.vehicle.id] = true
	# 탈것을 타면 카메라가 바짝 따라가요.
	cam.position_smoothing_speed = 8.0 if player.vehicle == null else 22.0
	_ztick -= delta
	if _ztick <= 0.0:
		_ztick = 0.5
		_alerts()
		_stream_zombies()
		# 지도에서 치워진 먼 곳에 남은 손님과 약탈자는 사라져요.
		for group: Node in [customers, raiders]:
			for n: Node2D in group.get_children():
				if world.tile_at(world.cell_of(n.position)) == " ":
					n.queue_free()
	world.floors.tick(delta, player)
	_follow()
	_update_fx(delta)
	# 안전 구역에 들어설 때마다 자동 저장해요 (1분에 한 번까지).
	_since_save += delta
	# 내 거점이나 생존자 거점에 들어설 때만 자동 저장해요 (문만 닫힌 빈집은 아니에요).
	if player.in_safe_zone and not _was_safe and _since_save > 60.0 and not player.dead \
			and world.is_base(world.cell_of(player.position)):
		_want_save = true
		_save_note = "안전 구역에 들어와서 자동 저장했다"
	_was_safe = player.in_safe_zone
	view.fire_at = bounty.fire_at()
	fire_lamp.enabled = view.fire_at.is_finite() and world.darkness > 0.05
	if fire_lamp.enabled:
		fire_lamp.position = world.iso(view.fire_at) - Vector2(0, 12)
		fire_lamp.energy = world.darkness * (1.1 + 0.12 * sin(Time.get_ticks_msec() / 90.0))
	hud.job_at = Vector2(bounty.goal_cell()) if not bounty.active.is_empty() else Vector2(-1, -1)
	hud.signs = events.marks() + forts.marks() + people.marks() + story.marks() + trail.marks() + experts.marks() + crossing.marks() + radio.eaves.marks()
	player.talk_hint = prison.hint() if prison.near != "" else funfair.hint() if funfair.near else midway.hint() if midway.near != "" else forts.hint() if forts.hint() != "" else ("E: 말 걸기" if company.near != null or bonds.near != null else (choices.hint() if infants.near == "" else infants.hint()))
	if player.talk_hint == "":
		player.talk_hint = crafts.hint() if crafts.near != "" else deeds.hint()
	hud.refresh(player)
	_update_settlements(delta)
	_greet_town()
	if not _raid_checked and not cycle.is_night and cycle.clock >= _raid_time:
		_raid_checked = true
		_maybe_raiders()
	# 상인 옆을 벗어나거나 죽으면 거래 창이 닫혀요.
	if trade_open and (not player.near_trader or player.dead):
		trade_open = false
	if craft_open and (craft_here and player.near_kind != "W" or player.dead):
		craft_open = false
	if shop_open and (player.near_kind != "S" or player.dead):
		shop_open = false
	if bed_open and (player.near_kind != "D" or player.dead):
		bed_open = false
	if page != "" and (player.dead or player.position.distance_to(page_at) > 70.0):
		page = ""
	if pet_of != null and (player.near_pet != pet_of or player.dead or not is_instance_valid(pet_of)):
		pet_of = null
	if ask != null and (player.dead or ask.done or not ask.alive()):
		ask = null
	if player.dead:
		books_open = false
		skills_open = false
		hud.admin.visible = false
		bag_open = false
		body_open = false
		build_open = false
		note_open = false
	if build_open and player.vehicle != null:
		build_open = false
	hud.bag.visible = bag_open
	hud.craft.visible = craft_open
	if player.peeked:
		player.peeked = false
		loot_open = not loot_open
		if loot_open:
			hud.loot.open()
	if loot_open and (player.dead or player.vehicle != null or hud.loot.spots.is_empty() and hud.loot.visible):
		loot_open = false
	hud.loot.visible = loot_open
	hud.build.visible = build_open
	hud.skills.visible = skills_open
	hud.body.visible = body_open
	# 탈것에서 멀어지거나 차가 움직이면 짐칸 창이 닫혀요.
	if trunk_open and player.trunk_vehicle() != trunk_of:
		_close_trunk()
	# 창이 떠 있어도 게임은 그대로예요. 창에서 쓰는 글쇠와 창 위에 있는 마우스만 플레이어가 안 받아요.
	player.taken.assign([KEY_Q, KEY_C, KEY_V] if trade_open or trunk_open or diff_open or ask != null else [])
	admin.paging = build_open or ask != null or trunk_open or skills_open or (trade_open and gear_page) or hud.admin.typing()
	player.arrows_taken = admin.paging or (admin.on and player.vehicle == null)     # 관리자 모드에서는 화살표가 admin.gd 거예요
	player.mouse_busy = get_viewport().gui_get_hovered_control() != null
	if not trade_open:
		gear_page = false
	if diff_open:
		hud.set_trade(Difficulty.menu_text())
	elif trade_open and gear_page:
		hud.set_trade(near_trader().gear_menu_text(player, gear_tab))
	elif trade_open:
		hud.set_trade(near_trader().menu_text(player, bounty.menu_lines(near_trader())))
	elif trunk_open:
		hud.set_trade(player.trunk_menu_text(trunk_of, trunk_taking, trunk_page))
	elif bed_open:
		hud.set_trade(_bed_menu_text(player.near_cell))
	elif page != "":
		hud.set_trade(page)
	elif pet_of != null:
		hud.set_trade(ranch.menu_text(pet_of))
	elif shop_open:
		hud.set_trade(shop.menu_text(player.near_cell))
	elif books_open:
		hud.set_trade(player.book_menu_text())
	elif note_open:
		hud.set_trade(_notebook_text())
	elif ask != null:
		hud.set_trade(ask.text())
	else:
		hud.set_trade("")

	if _want_save and admin.used:
		_want_save = false             # 관리자 모드로 놀던 판은 적지 않아요
	if _want_save and not player.dead and not player.is_busy():
		_want_save = false
		_since_save = 0.0
		if SaveGame.write(self):
			hud.show_message(_save_note, 3.0)
		else:
			hud.show_message("저장에 실패했다", 3.0)
	# 밤이 깊을수록 화면이 푸르게 어두워지고, 캐릭터 주변만 손전등처럼 밝아요.
	# 계절마다 낮의 빛깔이 조금 달라요.
	var day_light: Color = [Color(1.0, 1.0, 1.0), Color(1.04, 1.01, 0.96), Color(1.04, 0.99, 0.93), Color(0.96, 0.99, 1.05)][cycle.season()]
	# 비나 눈이 오는 날은 하늘이 흐려서 어둑하고, 번개가 치면 온 동네가 잠깐 환해져요.
	day_light *= Color.WHITE.lerp(Color(0.86, 0.9, 0.96) if world.snowing() else Color(0.68, 0.74, 0.82), world.rain)
	night_tint.color = day_light.lerp(Color(0.085, 0.09, 0.115) if world.deep else Color(0.145, 0.19, 0.265), world.darkness).lerp(Color(1.05, 1.12, 1.25), weather.flash * weather.flash * 0.85)
	var shine := 1.0 - 0.7 * midway.glare      # 둘레가 환하면 내 불빛은 묻혀요
	lamp.energy = world.darkness * 0.36 * shine
	lamp.texture_scale = 2.6 * player.perk_f("lamp", 1.0)
	lamp.position = world.iso(player.position) - Vector2(0, player.lift * WorldMap.LOW_H + 20)
	# 손전등은 바라보는 쪽을 비춰요. 탈것의 전조등은 더 멀리 가요.
	var beam := Vector2(player.look.x, player.look.y * 0.5)
	var driving := player.vehicle != null and not player.vehicle.kind in ["bicycle", "horse", "handcar"]
	torch.energy = world.darkness * (0.95 if driving else 0.58 if world.deep else 0.64) * shine if player.has_light() else 0.0
	torch.texture_scale = (7.0 if driving else 5.0) * player.perk_f("lamp", 1.0) * (1.3 if player.lamp_on_gun() else 1.0)
	torch.position = lamp.position
	if beam != Vector2.ZERO:
		torch.rotation = lerp_angle(torch.rotation, beam.angle(), minf(1.0, delta * 14.0))
	mood.refresh(cam, world.fog, world.darkness * (1.0 - 0.7 * midway.glare))
	mood.fall(cam, world, _roof_over_me())
	mood.sky(view.sun, world, torch)
	_ash = move_toward(_ash, world.ash_near(world.cell_of(player.position)), delta * 0.25)
	mood.smother(_ash)
	mood.eyes(sleep.lids)
	_update_home_lamps()
	_update_street_lamps()
	_update_room_lamps()
	view.sun.lamps.clear()
	for all: Array[PointLight2D] in [street_lamps, home_lamps, room_lamps, [fire_lamp] as Array[PointLight2D], fire.lamps if fire != null else [] as Array[PointLight2D]]:
		for l in all:
			if l.enabled and l.energy > 0.05:
				view.sun.lamps.append([l.position, 128.0 * l.texture_scale, l.energy, l.color, l.get_meta("head", Vector2.INF)])
	view.sun.update(cycle.clock)
	glare.update(delta, view.sun.lamps, torch, clampf(world.fog + world.rain * 0.6, 0.0, 1.0))


## 내가 들어가 있는 건물의 자리. 밖이나 옥상이면 빈 네모
func _roof_over_me() -> Rect2i:
	var cell := world.cell_of(player.position)
	if player.level > 0 or not world.is_indoor(cell):
		return Rect2i()
	if world.floors.now > 0:
		return world.floors.rect
	var id := world.building_at(cell)
	if id < 0 or not world.buildings.has(id):
		return Rect2i(cell, Vector2i.ONE)
	var b: Dictionary = world.buildings[id]
	return Rect2i(b["x"], b["y"], b["w"], b["h"])


const HOME_LAMPS := 5
const STREET_LAMPS := 8           # 도시의 전기가 살아 있을 때 켜지는 가까운 가로등
const ROOM_LAMPS := 6

## 들어가 있는 층에서 조명이 있는 방들은 밤에도 제 빛깔로 밝아요. 노래방은 색이 계속 바뀌어요.
func _update_room_lamps() -> void:
	var near: Array[Array] = []
	if world.darkness > 0.05:
		for e: Array in view.glow_rooms():
			var r: Rect2i = e[0]
			# 넓은 홀에는 등을 두 개 달아요.
			var long := maxi(r.size.x, r.size.y)
			for i in 2 if long >= 9 else 1:
				var at := Vector2(r.position) + Vector2(r.size) * 0.5
				if long >= 9:
					at += (Vector2.RIGHT if r.size.x >= r.size.y else Vector2.DOWN) * long * (0.25 if i == 1 else -0.25)
				near.append([(at * WorldMap.TILE).distance_squared_to(player.position), at, mini(r.size.x, r.size.y), e[1], i])
		near.append_array(_lit_rooms())
		near.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for i in ROOM_LAMPS:
		var l := room_lamps[i]
		l.enabled = i < near.size()
		if not l.enabled:
			continue
		var cols: Array = near[i][3]["glow"]
		var t: float = Time.get_ticks_msec() / 1000.0 * 0.8 + near[i][1].x
		var col := Color(String(cols[int(near[i][4]) % cols.size()]))
		if near[i][3].has("party"):
			col = Color(String(cols[int(t) % cols.size()])).lerp(Color(String(cols[(int(t) + 1) % cols.size()])), smoothstep(0.6, 1.0, fposmod(t, 1.0)))
		l.color = col.lightened(0.25)
		l.position = world.iso(near[i][1] * WorldMap.TILE) - Vector2(0, 14)
		l.texture_scale = clampf(float(near[i][2]) * 0.42, 1.0, 2.6)
		l.energy = world.darkness * (0.5 if near[i][3] == BULB else 0.95)

const BULB := {"glow": ["e0a860"]}

## 전기가 들어오는 건물 안에서는 보통 방에도 천장의 등이 켜져요
func _lit_rooms() -> Array[Array]:
	var out: Array[Array] = []
	var cell := world.cell_of(player.position)
	var id := world.building_at(cell)
	if world.away or not world.buildings.has(id) or world.floors.now == 0 and (player.level > 0 or not world.is_indoor(cell)) or not world.power_at(cell):
		return out
	for q: Array in world.buildings[id].get("rooms", {}).get(str(world.floors.now), []):
		if Interiors.LOOKS.get(Interiors.ROOM_LOOK.get(q[4], ""), {}).has("glow"):
			continue
		var at := Vector2(q[0] + q[2] * 0.5, q[1] + q[3] * 0.5)
		out.append([(at * WorldMap.TILE).distance_squared_to(player.position), at, clampi(mini(q[2], q[3]), 4, 6), BULB, 0])
	return out


## 도시의 전기가 끊기기 전에는 밤에 가로등이 켜져요
func _update_street_lamps() -> void:
	var on := view.street_lamps()
	var flood := forts.floodlights() if forts != null and world.darkness > 0.05 else ([] as Array[Vector2i])
	on = flood + on
	var below := underground.lamps()
	var fairs := crossing.lights() + midway.lights() + funfair.lights() + Lanterns.lights(world, player.position) + Fixture.lights(world, player) if world.darkness > 0.05 and world.floors.now == 0 else ([] as Array[Array])
	for i in STREET_LAMPS:
		var l := street_lamps[i]
		l.set_meta("head", Vector2.INF)
		if world.deep:
			l.enabled = i < below.size() and below[i][0].distance_squared_to(player.position) < 1500.0 * 1500.0
			if l.enabled:
				l.position = world.iso(below[i][0]) - Vector2(0, 30)
				l.color = below[i][1]
				l.energy = below[i][2] * 0.68
				l.texture_scale = below[i][3]
			continue
		if i < fairs.size():
			l.enabled = true
			l.position = world.iso(fairs[i][0]) - Vector2(0, fairs[i][1])
			l.color = fairs[i][2]
			l.energy = fairs[i][3]
			l.texture_scale = fairs[i][4]
			continue
		if i == STREET_LAMPS - 1 and player.dots > 0 and world.darkness > 0.05 and world.floors.now == 0:
			# 군부대 탑의 탐조등이 나를 쫓아와요
			var to := world.iso(player.position) - Vector2(0, 14)
			l.position = l.position.lerp(to, 0.07) if l.enabled and l.position.distance_to(to) < 900.0 else to + Vector2(420, -160)
			l.enabled = true
			l.color = Color(0.95, 0.98, 1.0)
			l.energy = world.darkness * 1.9
			l.texture_scale = 1.35
			continue
		l.enabled = i < on.size()
		if l.enabled:
			var look := {} if i < flood.size() else view.street_look(on[i])
			l.position = world.iso(world.center_of(on[i])) - Vector2(0, minf(34.0, look.get("up", 34) * 0.4))
			var bulb := Streets.head(world, on[i], look)
			l.set_meta("head", bulb if view.clear_at(on[i], bulb) else Vector2.INF)
			l.energy = world.darkness * (1.15 if i < flood.size() else 0.95)
			l.texture_scale = 3.2 if i < flood.size() else float(look.get("wide", 2.3))
			l.color = Color(0.86, 0.94, 1.0) if i < flood.size() else Color(String(look.get("light", "ffd68f")))


## 밤이면 내 거점의 작업대, 침대, 가판대 옆에 따뜻한 불이 켜져요. 전기가 없으면 촛불이라 작고 흔들려요.
func _update_home_lamps() -> void:
	var near: Array[Array] = []
	if world.darkness > 0.05 and world.floors.now == 0:
		for cell: Vector2i in world.facilities:
			var kind: String = world.facilities[cell]["type"]
			var fire: bool = kind == "C" and (int(world.facilities[cell].get("heat", 0)) > 0 or not bonds.seats.is_empty())
			if kind == "Q":
				if int(world.facilities[cell].get("heat", 0)) <= 0:
					continue
				fire = true
			elif not fire and not kind in ["W", "D", "S"] or not world.by_zone(cell):
				continue
			# 지붕에 덮여 안 보이는 방의 불빛은 새어 나오지 않아요.
			if world.is_indoor(cell) and world.building_at(cell) != world.building_at(world.cell_of(player.position)):
				continue
			near.append([world.center_of(cell).distance_squared_to(player.position) * (0.0 if fire else 1.0), cell])
		near.sort()
	for i in HOME_LAMPS:
		var l := home_lamps[i]
		l.enabled = i < near.size() and near[i][0] < 1400.0 * 1400.0
		if not l.enabled:
			continue
		var cell: Vector2i = near[i][1]
		var power := world.power_at(cell)
		l.position = world.iso(world.center_of(cell)) - Vector2(0, 18)
		var pit: bool = world.facilities[cell]["type"] == "Q"
		l.texture_scale = 3.4 if pit else (2.4 if power else 1.5)
		var t := Time.get_ticks_msec() / 1000.0 + i * 7.0
		l.energy = world.darkness * (1.15 + 0.07 * sin(t * 7.0) + 0.05 * sin(t * 17.0) if pit else 0.55 if power else 0.62 + 0.04 * sin(t * 7.0) + 0.03 * sin(t * 17.0))


func _unhandled_input(event: InputEvent) -> void:
	if player.asleep and event is InputEventMouseButton and event.pressed:
		sleep.wake("")
		return
	if event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		# 휠은 창이 받고도 여기까지 내려와요. 창이나 주변 지도 위에서 돌린 것은 그쪽 거예요.
		if get_viewport().gui_get_hovered_control() == null:
			var turn: float = event.factor if event.factor > 0.0 else 1.0
			_zoom_to(near * pow(ZOOM_STEP, turn if event.button_index == MOUSE_BUTTON_WHEEL_UP else -turn))
		return
	var key := Keys.hit(event)       # 방금 누른 글쇠나 단추가 맡은 일
	if key == 0:
		return
	if player.asleep:
		sleep.wake("")
		return
	if key == KEY_ESCAPE:
		# 열린 창이 있으면 그것부터 닫고, 없으면 멈춰요.
		if not close_menus():
			pause.open()
		return
	if key in [KEY_I, KEY_H, KEY_O] and not player.dead:
		Sfx.play("ui")
		if key == KEY_O:
			craft_open = not craft_open
			craft_here = false
		elif key == KEY_I:
			bag_open = not bag_open
		else:
			body_open = not body_open
		return
	if key in [KEY_B, KEY_J] and not player.dead and not trade_open:
		if key == KEY_B and player.vehicle != null:
			return
		var was := build_open if key == KEY_B else note_open
		close_text()
		Sfx.play("ui")
		if key == KEY_B:
			build_open = not was
		else:
			note_open = not was
		return
	if key == KEY_P and not player.dead:
		if admin.used:
			hud.show_message("관리자 모드를 켠 판은 저장하지 않는다")
		elif player.in_safe_zone:
			_want_save = true
			_save_note = "저장했다"
		else:
			hud.show_message("막힌 곳 안에서 숨을 돌려야 저장할 수 있다")
		return
	if key == KEY_L and not player.dead:
		if trunk_open:
			_close_trunk()
		elif player.vehicle == null and player.near_vehicle != null and locks.car_locked(player.near_vehicle):
			open_ask(locks.car_ask(player.near_vehicle))
		elif player.trunk_vehicle() != null:
			close_text()
			trunk_open = true
			trunk_taking = false
			trunk_page = 0
			trunk_of = player.trunk_vehicle()
		elif player.vehicle != null:
			hud.show_message("멈춰 서야 짐칸을 열 수 있다")
		return
	if key == KEY_E and trunk_open:
		_close_trunk()
		return
	if key == KEY_Q and trunk_open:
		trunk_taking = not trunk_taking
		Sfx.play("ui")
		return
	if key == KEY_E:
		if trade_open or shop_open or bed_open or pet_of != null or ask != null:
			pet_of = null
			ask = null
			trade_open = false
			shop_open = false
			bed_open = false
		elif not player.dead:
			# 옆에 있는 것에 따라 E가 하는 일이 달라요. 지을 자리를 보는 중이면 그 자리에 지어요.
			if not player.hauling.is_empty():
				player.unload_arms()
				return
			if player.vehicle == null and (player.building or player.facing_barricade()):
				player.try_build()
				return
			if not corpses.dragging.is_empty():
				corpses.touch()
				return
			match player.near_kind if player.vehicle == null else "":
				"":
					if player.near_pet != null:
						_touch_pet()
					elif player.near_lift:
						lift.press()
					elif player.vehicle == null and (rig.touch() or infants.touch() or prison.touch() or funfair.touch() or midway.touch() or forts.touch() or experts.touch() or story.touch() or refuge.touch() or people.touch() or choices.touch() or bonds.touch() or crafts.touch() or deeds.touch()):
						pass
					elif player.near_note.x >= 0:
						read_note()
					elif player.near_stray != null and player.near_door.x < 0:
						hud.show_message(ranch.feed(player.near_stray), 2.5)
					elif player.use_vehicle():
						pass
					elif player.bed_first():
						_lie_down(player.near_bed)
					elif player.near_door.x < 0 and Lumber.use(player):
						pass
					elif player.near_door.x < 0 and Masonry.use(player):
						pass
					elif player.near_door.x < 0 and Panes.use(player):
						pass
					elif player.level == 1 and Loft.use(self, player):
						pass
					elif Moat.use(player):
						pass
					elif player.near_door.x < 0 and (Blueprint.use(player) or Upkeep.use(player)):
						pass
					elif player.near_door.x < 0 and Cellar.dig(player):
						pass
					elif player.near_door.x < 0 and Woods.pick(player):
						pass
					elif player.near_door.x < 0 and player.vehicle == null and company.touch():
						pass
					elif player.near_door.x < 0 and player.level == 0 and home.water_near() != "":
						open_ask(home.water_ask())
					elif (player.near_door.x < 0 or world.broken_doors.has(player.near_door)) and player.vehicle == null and corpses.touch():
						pass
					else:
						player.use_door()
				"T":
					close_text()
					trade_open = true
				"W":
					close_text()
					craft_here = true
					craft_open = not craft_open
				"S":
					close_text()
					shop_open = true
				"D":
					close_text()
					bed_open = true
				"G":
					open_ask(Power.GenAsk.new(player.near_cell))
				"P":
					open_ask(Farm.ask(home, player.near_cell))
				"A":
					hud.show_message(player.load_turret(), 2.5)
				"K":
					hud.show_message(player.fill_trough(), 2.5)
				"M":
					player.try_action()
				"I":
					_lie_down(player.near_cell)
				"U":
					Fixture.use(self, player)
				"C", "Q":
					open_ask(home.cook_ask(player.near_cell))
				"V":
					open_ask(home.water_ask())
				"O":
					open_ask(Music.RecordAsk.new(music, player.near_cell))
				"Y":
					open_ask(Homestead.DryAsk.new(home, player.near_cell))
				"N", "E":
					close_text()
					player.chest = Homestead.Chest.new(home, player.near_cell)
					trunk_of = player.chest
					trunk_open = true
					trunk_taking = false
					trunk_page = 0
		return
	if key == KEY_Q and trade_open:
		gear_page = not gear_page
		Sfx.play("ui")
		return
	if key == KEY_C and diff_open:
		Sfx.play("ui")
		Difficulty.next_infect()
		return
	if key == KEY_C and trade_open and not gear_page:
		Sfx.play("ui")
		hud.show_message(near_trader().buy(player, "fuel"))
		return
	if key == KEY_V and trade_open and not gear_page:
		Sfx.play("ui")
		hud.show_message(near_trader().sell(player, "wool"))
		return
	if key == KEY_X and player.near_pet != null and player.near_kind == "" and player.vehicle == null and not player.building and not player.dead:
		close_text()
		pet_of = player.near_pet
		Sfx.play("ui")
		return
	if key == KEY_X and not player.dead and not player.building and player.throwing == "" and not player.can_tear() and (player.vehicle != null or player.near_vehicle != null and player.near_kind == ""):
		var was := ask is Garage.HoodAsk or ask is Garage.CabinAsk
		close_text()
		if was:
			return
		if player.vehicle != null:
			garage.cabin(player.vehicle)
		elif locks.car_locked(player.near_vehicle):
			open_ask(locks.car_ask(player.near_vehicle))
		else:
			garage.ask(player.near_vehicle)
		return
	if key == KEY_J and trade_open and not gear_page:
		Sfx.play("ui")
		hud.show_message(bounty.give_up(near_trader()) if event.shift_pressed else bounty.talk(near_trader()), 3.5)
		return
	if key == KEY_Y and trade_open:
		hud.show_message(near_trader().hire(player, world), 3.0)
		return
	if key == KEY_Y and not player.dead and player.vehicle == null and not player.asleep and not player.away:
		lures.yell()
		return
	if key == KEY_U and not player.dead:
		player.light_on = not player.light_on
		Sfx.play("ui")
		hud.show_message("손전등 켬" if player.light_on else "손전등 끔")
		return
	if key == KEY_F3:
		Sfx.muted = not Sfx.muted
		hud.show_message("소리 끔" if Sfx.muted else "소리 켬")
		return
	if key == KEY_F2:
		var was := diff_open
		close_text()
		diff_open = not was
		return
	if key == KEY_K and not player.dead:
		var was := books_open
		close_text()
		books_open = not was
		return
	if key == KEY_F4:
		_toggle_admin()
		return
	if admin.on and key in [KEY_PAGEUP, KEY_PAGEDOWN]:
		var where := admin.step(1 if key == KEY_PAGEUP else -1)
		if where != "":
			hud.show_message(where, 1.5)
		return
	if key == KEY_F6:
		view.swap_art()
		return
	if key == KEY_M:
		hud.toggle_world_map()
		return
	if key == KEY_N and not event.ctrl_pressed:
		hud.toggle_minimap()
		return
	if key == KEY_F1:
		hud.toggle_help()
		return
	if key == KEY_TAB:
		var was := skills_open
		close_text()
		skills_open = not was
		return
	if trunk_open and (key == KEY_LEFT or key == KEY_RIGHT):
		trunk_page = posmod(trunk_page + (-1 if key == KEY_LEFT else 1), player.trunk_pages(trunk_of).size())
		Sfx.play("ui")
		return
	if trade_open and gear_page and (key == KEY_LEFT or key == KEY_RIGHT):
		gear_tab = posmod(gear_tab + (-1 if key == KEY_LEFT else 1), Trader.TABS.size())
		Sfx.play("ui")
		return
	if skills_open and (key == KEY_LEFT or key == KEY_RIGHT):
		hud.skills.turn(-1 if key == KEY_LEFT else 1)
		Sfx.play("ui")
		return
	var n := key - KEY_0
	if ask != null:
		if key == KEY_LEFT or key == KEY_RIGHT:
			ask.turned(-1 if key == KEY_LEFT else 1)
			Sfx.play("ui")
		elif n >= 0 and n <= 9:
			Sfx.play("ui")
			var said: String = ask.pressed(n, event.shift_pressed)
			if said != "":
				hud.show_message(said, 3.0)
		return
	if build_open:
		if key == KEY_LEFT or key == KEY_RIGHT:
			hud.build.turn(-1 if key == KEY_LEFT else 1)
			Sfx.play("ui")
			return
		if n >= 0 and n <= 9:
			Sfx.play("ui")
			hud.build.pick((n + 9) % 10)
			return
	if n >= 0 and n <= 9 and (diff_open or bed_open or shop_open or trade_open or books_open or trunk_open):
		Sfx.play("ui")
	if diff_open:
		if Difficulty.handle_key(n):
			_apply_difficulty()
		return
	if books_open:
		var ids := player.manual_ids()
		if n >= 1 and n <= ids.size():
			var note := player.start_reading(ids[n - 1])
			hud.show_message(note, 3.5)
			if player.reading == ids[n - 1]:
				books_open = false
		return
	if trunk_open:
		if n >= 0 and n <= 9 and trunk_of == player.trunk_vehicle():
			hud.show_message(player.trunk_key(trunk_of, n, trunk_taking, event.shift_pressed, trunk_page), 2.5)
			trunk_page = mini(trunk_page, player.trunk_pages(trunk_of).size() - 1)
		return
	if bed_open:
		hud.show_message(_bed_key(n, player.near_cell), 2.5)
		return
	if pet_of != null:
		if n >= 1 and n <= 9:
			Sfx.play("ui")
			var pet := pet_of
			if n != 2:
				pet_of = null
			hud.show_message(ranch.menu_key(n, pet), 2.5)
		return
	if shop_open:
		if n >= 0 and n <= 9:
			hud.show_message(shop.handle_key(n, player.near_cell), 2.5)
		return
	if not trade_open:
		return
	# 거래 창이 열려 있을 때의 숫자 키
	if gear_page:
		if n >= 0 and n <= 9:
			hud.show_message(near_trader().buy_gear(player, (n + 9) % 10, gear_tab), 2.5)
		return
	if n == 0:
		hud.show_message(near_trader().sell(player, "part"))
	if n >= 1 and n <= 4:
		hud.show_message(near_trader().sell(player, Trader.SELL_ORDER[n - 1]))
	elif n >= 5 and n <= 7:
		hud.show_message(near_trader().buy(player, Trader.BUY_ORDER[n - 5]))
	elif n == 8:
		hud.show_message(near_trader().deliver(player))
	elif n == 9:
		hud.show_message(near_trader().buy_bag(player))


# ---------------------------------------------------------------- 탈것

## 글로 된 창의 줄을 눌렀을 때: 그 글쇠를 누른 것과 똑같이 해요
func _on_window_key(key: int, shift: bool) -> void:
	if pause.is_open:
		pause.press(key)
		return
	_unhandled_input(Keys.press(key, shift))


func _lie_down(bed: Vector2i) -> void:
	var why := forts.no_bed(bed)
	if why == "":
		why = story.no_bed(bed)
	if why == "":
		why = refuge.no_bed(bed)
	if why == "":
		why = sleep.lie_down(bed)
	if why != "":
		hud.show_message(why, 2.5)


## 내 짐승 곁에서 E: 거둘 것이 있으면 거두고, 말이면 올라타고, 아니면 돌보기 창을 띄워요
func _touch_pet() -> void:
	var note := ranch.touch(player.near_pet)
	if note != "menu":
		hud.show_message(note, 2.5)
		return
	close_text()
	pet_of = player.near_pet
	Sfx.play("ui")


## 고르는 창을 띄워요
func open_ask(a: Ask) -> void:
	close_text()
	a.main = self
	a.player = player
	a.world = world
	ask = a
	Sfx.play("ui")


## 자물쇠 따는 창을 띄워요. 문이면 cell, 차면 car
func open_lock(cell: Vector2i, car: Vehicle) -> void:
	close_text()
	lock_panel.begin(cell, car)


## 머리 손질 창을 띄워요. shop = 이발 의자에 앉았는지
func open_salon(shop: bool) -> void:
	close_text()
	salon.begin(shop)


## 앞에 있는 쪽지나 벽보를 읽어요.
func read_note() -> void:
	var t := world.thing_at(player.near_note) if player.level == 0 else world.top_at(player.near_note)
	close_text()
	page = String(t.get("text", ""))
	if t["id"] == "mmap" and not underground.known:
		underground.known = true
		hud.show_message("노선도를 외워 두었다. 전체 지도에 지하철이 그려졌다", 4.0)
	if page == Railcar.DRAWING and not Railcar.can_make(player):
		if player.level_of("engineer") >= 1:
			Railcar.teach(player)
			hud.show_message("한참 들여다보니 어떻게 맞물리는지 알겠다. 궤도차를 만들 수 있다", 4.5)
			Sfx.play("levelup")
		else:
			hud.show_message("그림은 알겠는데 손이 못 따라갈 것 같다. 뭐라도 좀 더 만들어 보고 다시 보자", 4.5)
	people.read(page)
	story.note(t)
	trail.note(t)
	page_at = player.position
	Sfx.play("page")


## 글로 된 창(거래, 기술, 수첩 등)을 닫아요. 이 창들은 한 번에 하나만 떠요. 닫은 게 있으면 true
func close_text() -> bool:
	var any := build_open or note_open or trade_open or shop_open or bed_open or skills_open or books_open or diff_open or trunk_open or pet_of != null or ask != null or page != ""
	pet_of = null
	ask = null
	page = ""
	build_open = false
	note_open = false
	trade_open = false
	shop_open = false
	bed_open = false
	skills_open = false
	books_open = false
	diff_open = false
	_close_trunk()
	return any


## 열린 창을 모두 닫아요. 닫은 게 있으면 true
## 만들기 창을 이 갈래로 열어요 (garage.gd)
func open_craft(cat: String) -> void:
	craft_open = true
	craft_here = false
	hud.craft.show_cat(cat)
	hud.craft.refresh()


func close_menus() -> bool:
	var any := close_text()
	any = hud.shelter.visible or any
	hud.shelter.visible = false
	any = hud.close_help() or bag_open or craft_open or loot_open or body_open or hud.admin.visible or any
	hud.admin.visible = false
	bag_open = false
	craft_open = false
	loot_open = false
	body_open = false
	any = lift.step_out() or lock_panel.open or salon.open or any
	lock_panel.shut()
	salon.shut()
	return hud.close_world_map() or any


## 관리자 창을 여닫아요. 처음 열면 관리자 모드도 켜져요. 끄는 건 창 안의 단추예요
func _toggle_admin() -> void:
	Sfx.play("ui")
	hud.admin.visible = not hud.admin.visible
	if hud.admin.visible:
		if not admin.used:
			admin.switch(true)
		hud.admin.show_tab(hud.admin.tab)


func can_save() -> bool:
	return player.in_safe_zone and not player.dead and not player.is_busy() and not admin.used


func _close_trunk() -> void:
	trunk_open = false
	trunk_of = null
	player.chest = null


## 새로 올라온 구역의 탈것을 세워요: 원래 거기 있던 것(아직 안 탄 것)과, 내가 타다가 거기 세워 둔 것.
func _spawn_vehicles(key: Vector2i) -> void:
	for rec: Dictionary in world.sector_vehicles(key):
		if not _veh_used.has(rec["id"]):
			_make_vehicle(rec)
	for id: String in _veh_records.keys():
		var rec: Dictionary = _veh_records[id]
		if world.sector_key(world.cell_of(Vector2(rec["x"], rec["y"]))) == key:
			_make_vehicle(rec).used = true
			_veh_records.erase(id)


func _make_vehicle(rec: Dictionary) -> Vehicle:
	var v := Vehicle.new()
	v.world = world
	v.from_record(rec)
	vehicles.add_child(v)
	return v


## 새로 만든 궤도차를 선로에 올려요. on = Railcar.site()가 찾은 자리
func place_handcar(on: Dictionary) -> Vehicle:
	_made += 1
	var v := _make_vehicle({"id": "made,%d,%d" % [Time.get_ticks_msec(), _made], "kind": "handcar", "x": on["at"].x, "y": on["at"].y,
		"dir": on["way"].angle(), "fuel": 0.0, "hp": Vehicle.KINDS["handcar"]["hp"], "keyed": true})
	v.used = true
	_veh_used[v.id] = true
	v.update_parking()
	return v


## 구역이 치워질 때: 거기 있는 탈것을 거두고, 탄 적 있는 것은 상태를 적어 둬요.
func _unload_vehicles(key: Vector2i) -> void:
	for v: Vehicle in vehicles.get_children():
		if v.rider != null or v.towed_by != null and v.towed_by.rider != null or world.sector_key(world.cell_of(v.position)) != key:
			continue
		if v.used:
			_veh_used[v.id] = true
			_veh_records[v.id] = v.to_record()
		vehicles.remove_child(v)
		v.queue_free()


## 다 뜯어낸 차를 치워요. 짐칸에 남은 것은 바닥에 떨어져요
func scrap_vehicle(v: Vehicle) -> void:
	if not v.cargo.is_empty():
		var pile := v.cargo.duplicate()
		for k: String in v.wear:
			pile[k if k.begins_with("born:") else "wear:" + k.trim_prefix("w:")] = v.wear[k]
		world.drop_loot(world.cell_of(player.position), 0, pile)
	_veh_used[v.id] = true
	_veh_records.erase(v.id)
	player.near_vehicle = null
	vehicles.remove_child(v)
	v.queue_free()


func vehicles_to_save() -> Dictionary:
	var recs: Array = _veh_records.values()
	for v: Vehicle in vehicles.get_children():
		if v.used:
			_veh_used[v.id] = true   # 타지 않고 고치거나 연료만 넣은 것도 두 대로 생기지 않게
			recs.append(v.to_record())
	return {"used": _veh_used.keys(), "records": recs}


## 저장한 탈것 상태를 되살려요. 지도를 되살리기 전에 불러야 해요 (구역이 올라올 때 탈것이 세워지니까).
func vehicles_from_save(d: Dictionary) -> void:
	for v: Node in vehicles.get_children():
		vehicles.remove_child(v)
		v.queue_free()
	_veh_used.clear()
	_veh_records.clear()
	for id: String in d.get("used", []):
		_veh_used[id] = true
	for rec: Dictionary in d.get("records", []):
		_veh_records[String(rec["id"])] = rec


## 저장할 때 타고 있던 탈것에 다시 태워요.
func mount_saved(id: String) -> void:
	if id == "":
		return
	for v: Vehicle in vehicles.get_children():
		if v.id == id:
			v.rider = player
			v.used = true
			v.update_parking()
			player.vehicle = v
			player.position = v.position
			return


func _show_start(screen: StartScreen) -> void:
	if _nearing != null:
		_nearing.kill()
	near = ZOOM
	var layer := CanvasLayer.new()
	layer.layer = 5
	screen.main = self
	add_child(layer)
	layer.add_child(screen)


## 죽은 뒤 새 생존자를 골라요. 고르면 그 직업의 능력과 시작 물건을 받아요.
func pick_heir(heir: String) -> void:
	var screen := StartScreen.new()
	screen.mode = "new"
	screen.heir = true
	screen.who = heir
	screen.chosen.connect(_become_someone)
	_show_start(screen)


func _become_someone(job: String, who: String) -> void:
	player.char_name = who
	player.apply_job(job, true)
	shop.reputation = minf(100.0, shop.reputation + player.perk_f("rep_add", 0.0))


## 새 이야기: 시작 마을의 어느 집에서 눈을 떠요.
## 첫날부터 시작했으면 며칠 동안 재난 문자가 와요
var _alerted := -1.0

func _alerts() -> void:
	if Era.id != "first" or player.dead:
		return
	var from := _alerted if _alerted >= 0.0 else world.now - 1.0
	_alerted = world.now
	for a: Array in Era.ALERTS:
		var at: float = (int(a[0]) - 1) * 7200.0 + float(a[1])
		if at > from and at <= world.now:
			Sfx.play("notice")
			hud.show_message(a[2], 7.0)
			world.make_noise(player.position, 130.0)
			return


func _on_mains_out() -> void:
	Sfx.play("blackout")
	if Era.mains(cycle.day, cycle.clock):
		hud.show_message("바람 소리 사이로 뭔가 끊어지는 소리가 나고, 동네의 불이 한꺼번에 나갔다", 6.0)
		return
	hud.show_message("웅 하던 소리가 멎고, 도시의 불이 한꺼번에 꺼졌다", 6.0)
	player.vit.cheer(-10.0)


func _begin_story(newcomer: Dictionary) -> void:
	StartScreen.face(player, newcomer)
	_become_someone(newcomer["job"], newcomer["name"])
	_wake_at_home()
	var town: Dictionary = world.plan.town_at(world.sector_key(world.start_cell))
	var screen := StartScreen.new()
	screen.mode = "story"
	var where: String = "%s의" % town["name"] if not town.is_empty() else "마을의"
	match Era.id:
		"first":
			screen.lines = [
				"어젯밤, 막차가 역에 들어오지 않았다.",
				String(Jobs.find(newcomer["job"])["past"]),
				"%s 이 집까지 걸어서 왔다. 밤새 사이렌이 울렸고, 지금은 뚝 그쳤다." % where,
				"휴대전화가 울린다.",
			]
		"later":
			screen.lines = [
				"막차가 끊긴 지 10년이 지났다.",
				String(Jobs.find(newcomer["job"])["past"]) + " 이제는 아무도 묻지 않는 이야기다.",
				"떠돌다가 %s 이 집에서 겨울을 났다. 길이었던 곳에 나무가 자란다." % where,
				"문밖에서 새가 운다.",
			]
		_:
			screen.lines = [
				"방송이 끊긴 지 열하루가 지났다.",
				String(Jobs.find(newcomer["job"])["past"]),
				"%s 이 집에 숨어 지냈지만, 언제까지 이러고 있을 수는 없다." % where,
				"문밖은 아직 조용하다.",
			]
	events.on_day(1)
	_show_start(screen)
	_want_save = true        # 첫 화면이 걷히면 바로 한 번 저장해요
	_save_note = ""


## 시작 칸에서 가장 가까운, 문이 다 닫힌 집의 침대 옆으로 가요. 그 집에는 좀비가 없어요.
func _wake_at_home() -> void:
	var chosen := world.building_at(world.start_cell)      # 도시를 골랐으면 벌써 어느 집 안이에요 (world.gd의 _start_in)
	var best := world.start_cell if chosen >= 0 else Vector2i(-1, -1)
	var least := INF
	for id: int in world.buildings if chosen < 0 else {}:
		var b: Dictionary = world.buildings[id]
		var mid := Vector2i(b["x"] + b["w"] / 2, b["y"] + b["h"] / 2)
		if b["type"] != "house" or world.sector_key(mid) != world.sector_key(world.start_cell):
			continue
		var far := Vector2(mid - world.start_cell).length()
		for y in range(b["y"], b["y"] + b["h"]):
			for x in range(b["x"], b["x"] + b["w"]):
				var cell := Vector2i(x, y)
				if world.tile_at(cell) != "f" or not world.walkable(cell, 0) or world.building_at(cell) != id:
					continue
				var cost := far + (0.0 if world.zone_of(cell) >= 0 else 1000.0) + (0.0 if world.by_bed(cell) else (6.0 if world.by_bed(cell, true) else 24.0))
				if cost < least:
					least = cost
					best = cell
	if best.x < 0:
		return
	player.position = world.center_of(best)
	player.settle()
	var home := world.building_at(best)
	for z: Zombie in zombies.get_children():
		if world.building_at(world.cell_of(z.position)) == home:
			zombies.remove_child(z)
			z.queue_free()
	goals.done["zone"] = true        # 이미 문을 닫고 숨어 있었으니까요


## 언어를 바꿨을 때 (difficulty.gd의 next_lang 다음에 불러요)
func speak() -> void:
	get_window().title = Lang.t(StartScreen.NAME)
	view.reword()


## 첫 화면의 이어하기 옆에 적는 한 줄: 누가 어디에 있는지
func story_line() -> String:
	var town: Dictionary = world.plan.town_at(world.sector_key(world.cell_of(player.position))) if world.plan != null else {}
	return "%s, %s%s" % [player.char_name, player.job_name(), "" if town.is_empty() else " · " + String(town["name"])]


## 수첩 (J): 할 만한 일과 맡은 의뢰
func _notebook_text() -> String:
	var lines: Array[String] = ["수첩", ""]
	var todo := goals.note()
	if todo != "":
		lines.append_array(["[ 할 만한 일 ]", "  " + todo, ""])
	lines.append("[ 맡은 일 ]")
	lines.append("  " + (bounty.note().trim_prefix("의뢰: ") if bounty.note() != "" else "없다. 생존자 거점의 상인이 일거리를 준다"))
	if shop.has_shop():
		lines.append_array(["", "[ 내 가게 ]", "  평판 %d" % int(shop.reputation)])
	lines.append_array(["", "J: 덮기"])
	return "\n".join(lines)


## 화면 가운데에 알림을 띄워요. 주민, 약탈자처럼 HUD를 모르는 쪽에서 불러요.
func notify(text: String) -> void:
	hud.show_message(text, 3.5)


# ---------------------------------------------------------------- 생존자 거점들

## 지도에 있는 상인마다 Trader를 하나씩 만들어요. 지도를 불러온 뒤에도 다시 불러요.
func setup_traders() -> void:
	for t: Trader in traders.values():
		t.queue_free()
	traders.clear()
	var cells: Array = world.trader_cells.keys()
	cells.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		return Vector2(a - world.start_cell).length_squared() < Vector2(b - world.start_cell).length_squared())
	for c: Vector2i in cells:
		_ensure_trader(c)
	trader = traders[cells[0]] if not cells.is_empty() else Trader.new()


## 이 칸의 상인을 처음 봤으면 Trader를 만들어요. 지도가 넓어서, 가까이 간 거점부터 차례로 알게 돼요.
func _ensure_trader(cell: Vector2i) -> void:
	if traders.has(cell):
		return
	var i := traders.size()
	var t := Trader.new()
	t.cell = cell
	t.place_name = PLACE_NAMES[i % PLACE_NAMES.size()]
	if world.plan != null:
		var town: Dictionary = world.plan.town_at(world.sector_key(cell))
		if not town.is_empty():
			t.place_name = "%s %s" % [town["name"], ["조합", "공방", "나루", "초소"][i % 4]]
	t.bias = PLACE_BIAS[i % PLACE_BIAS.size()]
	add_child(t)
	traders[cell] = t


## 지금 옆에 있는 상인
func near_trader() -> Trader:
	return traders.get(player.near_cell, trader)


## 가 본 도시들. 처음 들어설 때 한 번만 도시 이름과 인상을 한 줄로 알려요 (themes.gd의 LINES)
var arrived := {}
var _last_key := Vector2i(-1, -1)
func _greet_town() -> void:
	var key := world.sector_key(world.cell_of(player.position))
	if key == _last_key or world.plan == null:
		return
	_last_key = key
	var how := Themes.at(world.plan, key)
	var name := "차이나타운" if how == "china" else Park.NAME if Park.inside(world.plan.places.get(key, "")) else ""
	if name == "":
		if world.plan.kind_at(key) == Region.WILD:
			return
		var town: Dictionary = world.plan.town_at(key)
		name = town.get("name", "")
		if name == "" or world.plan.towns.find(town) == world.plan.home_town():
			return
	if arrived.has(name):
		return
	arrived[name] = true
	if name == Park.NAME:
		notify(name + ". 멈춰 선 놀이기구들이 하늘을 가린다")
		return
	var line: String = Villages.LIST[name]["line"] if Villages.LIST.has(name) else Themes.LINES.get(how, "")
	notify(name + ("" if line == "" else ". " + line))


## 거점들이 주변에 미치는 영향: 방어가 높은 거점은 근처 좀비를 정리하고, 인구가 많으면 내 가게에 손님이 늘어요.
func _update_settlements(delta: float) -> void:
	var people := 0.0
	for t: Trader in traders.values():
		people += t.population
	for t: Trader in traders.values():
		t.population = minf(100.0, t.population + shop.healed * 0.5)
	shop.healed = 0
	shop.population_bonus = people / maxf(1.0, traders.size()) / 100.0
	_cull -= delta
	if _cull > 0.0:
		return
	_cull = 6.0
	for t: Trader in traders.values():
		if randf() * 100.0 >= t.defense:
			continue
		var reach := 180.0 + t.defense * 4.0
		var at := world.center_of(t.cell)
		for z: Zombie in zombies.get_children():
			if z.state != Zombie.State.CHASE and z.position.distance_to(at) < reach:
				zombies.remove_child(z)
				z.queue_free()
				break


# ---------------------------------------------------------------- 약탈단

## 가게 금고와 창고에 쌓인 재산을 돈으로 친 값. 많을수록 약탈단이 탐내요.
func base_wealth() -> int:
	var total := player.stash_scrap * 8 + player.stash_parts * 20
	for cell: Vector2i in world.facilities:
		var f: Dictionary = world.facilities[cell]
		if f["type"] == "S":
			total += f["till"]
	return total


## 하루에 한 번, 낮의 어느 시각에 약탈단이 올지 말지를 정해요.
func _plan_raiders() -> void:
	_raid_checked = false
	_raid_time = maxf(cycle.clock + 30.0, DayCycle.DAY_LEN * randf_range(0.2, 0.8))
	_raid_luck = randf()
	if _raid_time >= DayCycle.DAY_LEN - 60.0:
		_raid_checked = true


func _maybe_raiders() -> void:
	var count := raid_count()
	if count > 0:
		spawn_raiders(count)


## 오늘 올 약탈단의 머릿수 (0 = 안 와요). 재산이 많을수록, 가게가 원한을 살수록 올 확률이 높아요.
## 올지 말지는 아침에 정해져 있어서, 약탈자들의 무전을 엿들으면 미리 알 수 있어요
func raid_count() -> int:
	var wealth := base_wealth()
	if cycle.day <= choices.truce:
		return 0
	var luck := 0.0 if choices.wrath == cycle.day else _raid_luck
	if wealth < RAID_MIN_WEALTH or luck >= clampf(0.15 + wealth / 1000.0 + shop.grudge / 100.0, 0.0, 0.95):
		return 0
	return clampi(2 + wealth / 250 + int(shop.grudge / 40.0), 2, 6)


## 아직 안 온 오늘의 약탈: {"count", "at": 때, "key": 노리는 거점의 구역} 또는 빈 Dictionary (eaves.gd)
func raid_plan() -> Dictionary:
	if _raid_checked or cycle.is_night or raid_count() == 0:
		return {}
	for cell: Vector2i in world.facilities:
		if world.facilities[cell]["type"] in ["S", "W"]:
			return {"count": raid_count(), "at": (cycle.day - 1) * 7200.0 + _raid_time, "key": world.sector_key(cell)}
	return {}


func spawn_raiders(count: int) -> void:
	# 돈이 가장 많이 든 가판대를 노리고, 가게가 없으면 작업대(창고)를 노려요.
	var goal := Vector2i(-1, -1)
	var best := -1
	for cell: Vector2i in world.facilities:
		var f: Dictionary = world.facilities[cell]
		var value := -1
		if f["type"] == "S":
			value = 10 + f["till"]
		elif f["type"] == "W":
			value = 0
		if value > best:
			best = value
			goal = cell
	if goal.x < 0:
		return
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	# 거점에서 화면 밖만큼 떨어진 한 지점에 모여서 나타나요. 지도 밖이면 다른 방향을 골라요.
	var from := Vector2.ZERO
	var found := false
	for i in 40:
		from = world.center_of(goal) + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(560.0, 1300.0)
		var c := world.cell_of(from)
		if i < 30 and from.distance_to(player.position) < view_reach():
			continue
		if world.is_open(c) and world.zone_of(c) < 0 and world.passable_over(c):
			found = true
			break
	if not found:
		return
	var placed := 0
	var guns := 0
	for i in count * 30:
		if placed >= count:
			break
		var cell := world.cell_of(from + Vector2(rng.randf_range(-90.0, 90.0), rng.randf_range(-90.0, 90.0)))
		if not world.is_open(cell) or world.zone_of(cell) >= 0 or not world.passable_over(cell):
			continue
		var r := Raider.new()
		r.world = world
		r.player = player
		r.goal_cell = goal
		r.position = world.center_of(cell)
		if rng.randf() * 100.0 < shop.arms * 0.6:
			r.weapon = "gun"
			guns += 1
		elif rng.randf() * 100.0 < shop.arms:
			r.weapon = "blade"
		raiders.add_child(r)
		placed += 1
	if placed > 0:
		sleep.wake("")
		hud.show_message("거점 쪽에서 낯선 고함이 들린다!", 4.0)
		Sfx.play("shout")


## 화면 밖까지의 거리 (게임 좌표). 새로 나타나는 것은 이보다 멀리 두어서, 눈앞에서 튀어나오지 않게 해요.
func view_reach() -> float:
	return 1500.0      # 한 화면의 절반이 910쯤이에요


## 화면 흔들림. 맞거나 때리거나 뭔가 부서질 때 불러요.
func shake(amount: float) -> void:
	_shake = maxf(_shake, amount)


## 이 자리에서 난 소리가 벽에 막혀 먹먹하게 들리는지. 다른 층이거나, 사이에 벽이 있을 때
func _walled(pos: Vector2) -> bool:
	return player.position.distance_to(pos) > 60.0 and not world.sight_clear(player.position, pos)


func _update_fx(delta: float) -> void:
	sfx.listener = player.position
	for t: Trader in traders.values():
		t.haggle = player.perk_f("haggle", 0.0) - (0.1 if player.vit.dirt > 75.0 else 0.0)   # 냄새나는 손님은 바가지를 써요
	_shake = maxf(0.0, _shake - delta * 30.0)
	cam.offset = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * _shake
	# 돈이 들어오거나 나가면 동전 소리
	if player.money != _last_money:
		_last_money = player.money
		Sfx.play("coin")
	# 켜진 발전기가 가까이 있으면 웅웅 소리가 나요.
	var nearest := INF
	for cell: Vector2i in world.facilities:
		var f: Dictionary = world.facilities[cell]
		if f["type"] == "G" and f["on"]:
			nearest = minf(nearest, world.center_of(cell).distance_to(player.position))
	Sfx.hum(nearest)


## 휠로 가까이, 멀리. 평소보다 멀리는 못 봐요
func _zoom_to(to: float) -> void:
	to = clampf(to, ZOOM, ZOOM_IN)
	if is_equal_approx(to, near):
		return
	near = to
	if _nearing != null:
		_nearing.kill()
	_nearing = create_tween()
	_nearing.tween_property(cam, "zoom", Vector2.ONE * near, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func _follow() -> void:
	cam.position = world.iso(player.position) - Vector2(0, player.lift * WorldMap.LOW_H + 24)
	# 조준경으로 겨누면 화면이 마우스 쪽으로 옮겨 가서 더 멀리 보여요 (크기는 그대로)
	var ahead := player.look_ahead()
	if ahead > 0.0:
		var room := get_viewport_rect().size
		cam.position += (get_viewport().get_mouse_position() - room * 0.5).clamp(room * -0.5, room * 0.5) / cam.zoom.x * ahead


## 시작 지점에서 떨어진 거리 칸에 좀비를 흩어 놓아요. 멀수록 많아요.
func _spawn_zombies() -> void:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var placed := 0
	var tries := 0
	while placed < world.zombie_target and tries < 20000:
		tries += 1
		var cell := Vector2i(rng.randi_range(0, world.width - 1), rng.randi_range(0, world.height - 1))
		# 거리뿐 아니라 건물 안에도 숨어 있어요.
		if not world.walkable(cell, 0) or (world.zone_of(cell) >= 0 and not world.is_indoor(cell)):
			continue
		if world.is_settlement(cell) or (world.is_indoor(cell) and rng.randf() < 0.5):
			continue
		if Vector2(cell - world.start_cell).length() < 10.0:
			continue
		if not world.test_map and rng.randf() > 0.3 + 0.7 * world.tier_of(cell):
			continue
		_make_zombie(cell, _day_kind(rng, cell))
		placed += 1


## 플레이어 주변의 고리 모양 범위에서 빈 거리 칸을 하나 골라요. 못 찾으면 (-1, -1).
func _cell_around_player(rng: RandomNumberGenerator, near: float, far: float) -> Vector2i:
	for i in 60:
		var pos := player.position + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(near, far)
		var cell := world.cell_of(pos)
		if world.is_open(cell) and world.zone_of(cell) < 0:
			return cell
	return Vector2i(-1, -1)


## 땅속에서 보이는 데 너머의 선로나 승강장 한 칸
func _tunnel_cell(rng: RandomNumberGenerator) -> Vector2i:
	for i in 80:
		var cell := world.cell_of(player.position + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(view_reach(), view_reach() + 900.0))
		if world.tile_at(cell) == "f" and world.zone_of(cell) < 0:
			return cell
	return Vector2i(-1, -1)


func _setup_night_look() -> void:
	night_tint = CanvasModulate.new()
	add_child(night_tint)

	var tex := Glare.pool_texture()
	lamp = PointLight2D.new()
	lamp.texture = tex
	lamp.texture_scale = 2.6
	lamp.color = Color(1.0, 0.93, 0.78)
	lamp.energy = 0.0
	add_child(lamp)
	fire_lamp = PointLight2D.new()
	fire_lamp.texture = tex
	fire_lamp.texture_scale = 2.2
	fire_lamp.color = Color(1.0, 0.6, 0.3)
	fire_lamp.enabled = false
	add_child(fire_lamp)
	for i in ROOM_LAMPS:
		var l := PointLight2D.new()
		l.texture = tex
		l.enabled = false
		room_lamps.append(l)
		add_child(l)
	for i in STREET_LAMPS:
		var l := PointLight2D.new()
		l.texture = tex
		l.texture_scale = 2.3
		l.color = Color(1.0, 0.84, 0.56)
		l.enabled = false
		street_lamps.append(l)
		add_child(l)
	for i in HOME_LAMPS:
		var l := PointLight2D.new()
		l.texture = tex
		l.color = Color(1.0, 0.56, 0.24)
		l.enabled = false
		home_lamps.append(l)
		add_child(l)
	torch = PointLight2D.new()
	torch.texture = Mood.cone_texture()
	torch.color = Color(1.0, 0.9, 0.7)
	torch.energy = 0.0
	add_child(torch)


## 밤이 되면 화면 밖 멀리서 좀비가 나타나 플레이어가 있는 곳으로 몰려와요. 밤새 7분마다 또 와요.
func _on_night(_day: int, raid: int) -> void:
	if sleep.passes_by():
		return
	_spawn_raid(raid, "어둠 속에서 신음 소리가 다가온다")


func _spawn_raid(base_count: int, note: String) -> void:
	var count := base_count
	if not world.test_map:
		count = roundi(base_count * Difficulty.raid_pct / 100.0)
	if count <= 0:
		return
	if world.aboard:
		rig.besiege(count)
		return
	if world.deep:
		# 무리는 땅 위로 몰려가요. 계단을 찾아낸 몇 놈만 내려와요.
		count = ceili(count * 0.25)
		note = "머리 위에서 수많은 발소리가 지나간다"
	hud.show_message(note, 3.5)
	Sfx.play("night")
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	# 습격에는 난이도 설정의 세 배 비율로 특수 좀비가 섞여요. 덩치는 둘째 밤부터 와요.
	var special := 50.0 if world.test_map else minf(90.0, Difficulty.special_pct * 3.0)
	for i in count:
		var cell := _cell_around_player(rng, view_reach(), view_reach() + 260.0) if not world.deep else _tunnel_cell(rng)
		if cell.x < 0:
			continue
		var kind := "walker"
		if rng.randf() * 100.0 < special:
			kind = "brute" if cycle.day >= 2 and rng.randf() < 0.33 else "climber"
		_make_zombie(cell, kind).alert(player.position)
	# 열흘이 지나면 큰 무리에 거인이 섞여 오기도 해요
	if not world.test_map and not world.deep and count >= 8 and Era.late(cycle.day) >= 10 and rng.randf() < 0.22:
		var cell := _cell_around_player(rng, view_reach() + 120.0, view_reach() + 420.0)
		if cell.x >= 0:
			_make_zombie(cell, "giant").alert(player.position)


## 아침이 되면 멀리 있는 좀비부터 흩어져서 평소 수로 돌아가고, 먼 곳의 빈 상자 일부가 다시 채워져요.
func _on_day(_day: int) -> void:
	_want_save = true
	_save_note = "밤을 버텼다. 날이 밝는다 (자동 저장)"
	world.resupply(player.position)
	if not world.test_map:
		_rebalance(false)
		return
	var list := zombies.get_children()
	list.sort_custom(func(a: Node2D, b: Node2D) -> bool:
		return a.position.distance_squared_to(player.position) > b.position.distance_squared_to(player.position))
	var extra := list.size() - world.zombie_target
	for z: Zombie in list:
		if extra <= 0:
			break
		if z.state != Zombie.State.CHASE and z.position.distance_to(player.position) > 350.0:
			zombies.remove_child(z)
			z.queue_free()
			extra -= 1
	_refill_zombies()


## 쓰러뜨려서 줄어든 좀비는 아침에 멀리서 다시 채워져요.
func _refill_zombies() -> void:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var tries := 0
	while zombies.get_child_count() < world.zombie_target and tries < 300:
		tries += 1
		var cell := _cell_around_player(rng, view_reach(), 2600.0)
		if cell.x >= 0:
			_make_zombie(cell, _day_kind(rng, cell))


# ---------------------------------------------------------------- 넓은 지도의 좀비
# 지도 전체에 좀비를 깔아 둘 수는 없으니까, 플레이어 주변 구역에만 풀어 두고 멀어지면 거둬요.
# 거둘 때 몇 마리 남았는지 적어 두니까, 싹 정리한 동네는 돌아와도 한동안 조용해요 (하루에 30%씩 다시 늘어요).

## 이 구역에 평소 있는 좀비 수. 도심일수록, 시작 마을에서 멀수록 많아요.
func _sector_target(key: Vector2i) -> int:
	var kind: int = world.plan.kind_at(key)
	var n := Difficulty.zombie_count / 5.0 * world.plan.density_at(key)
	if kind == Region.WILD and not world.plan.places.has(key) and world.plan.roads_at(key) != 0:
		n *= 2.0
	n *= Era.crowd(cycle.day if cycle != null else 1)
	return roundi(n * lerpf(0.7, 1.5, world.tier_of(key * Region.S + Vector2i(32, 32))))


func _cheb(a: Vector2i, b: Vector2i) -> int:
	return maxi(absi(a.x - b.x), absi(a.y - b.y))


func _stream_zombies() -> void:
	if world.test_map:
		return
	var pk := world.sector_key(world.cell_of(player.position))
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			var key := pk + Vector2i(dx, dy)
			# 높이 떠서 지나가는 동안에는 아래 동네에 좀비를 풀지 않아요 (내려앉으면 그때 풀어요).
			if not _zactive.has(key) and world.is_loaded(key) and not (player.flying and player.vehicle != null and player.vehicle.speed > 400.0):
				_activate(key)
	var far := {}
	for key: Vector2i in _zactive:
		if _cheb(key, pk) >= 3:
			far[key] = 0
	if far.is_empty() and Engine.get_process_frames() % 8 != 0:
		return
	# 멀어진 구역의 좀비를 거두면서 수를 세요. 풀어 둔 구역 밖으로 흘러나간 놈도 치워요.
	for z: Zombie in zombies.get_children():
		var key := world.sector_key(world.cell_of(z.position))
		if not far.has(key) and (_zactive.has(key) or _cheb(key, pk) < 3):
			continue
		var home: Vector2i = z.get_meta("nest", Vector2i(-99, -99))
		if _nests.has(home) and _cheb(home, key) <= 1:
			_nests[home].append(_nest_note(z, home))      # 옆 동네로 조금 흘러나갔어도 제 마을로 돌아가요
		elif far.has(key) and not z.has_meta("cell"):
			far[key] += 1
		zombies.remove_child(z)
		z.queue_free()
	var day: int = cycle.day if cycle != null else 1
	for key: Vector2i in far:
		_zpop[key] = [far[key], day]
		_zactive.erase(key)


## 두고 떠난 마을 좀비 [x, y, 종류, 1]. 끝의 1은 벌써 한 번 풀렸던 놈이라는 표시예요
func _nest_note(z: Zombie, home: Vector2i) -> Array:
	var o := home * Region.S
	var c := world.cell_of(z.position).clamp(o, o + Vector2i(Region.S - 1, Region.S - 1))
	return [c.x, c.y, z.kind + ("^" if z.level == 1 else ("~" if z.dozing else "")), 1]


## at에서 가장 가까운, 이 구역 안의 설 수 있는 칸. 없으면 (-1, -1)
func _nest_spot(key: Vector2i, at: Vector2i, up: int) -> Vector2i:
	var box := Rect2i(key * Region.S, Vector2i(Region.S, Region.S))
	for r in 24:
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				var c := at + Vector2i(dx, dy)
				if maxi(absi(dx), absi(dy)) == r and box.has_point(c) and world.walkable(c, up):
					return c
	return Vector2i(-1, -1)


func _activate(key: Vector2i) -> void:
	_zactive[key] = true
	var target := _sector_target(key)
	var n := target
	if _zpop.has(key):
		var day: int = cycle.day if cycle != null else 1
		n = mini(target, int(_zpop[key][0]) + ceili(target * 0.3 * maxi(0, day - int(_zpop[key][1]))))
	_add_zombies(key, n)
	# 마을과 대피소, 막힌 집에는 처음부터 있던 놈들이 있어요. 남겨 두고 떠났으면 그 자리에 그대로 있어요.
	var nest: Array = _nests.get(key, world.foes_of(key))
	if not _nests.has(key) and _giant_in(key):
		var rng := RandomNumberGenerator.new()
		rng.randomize()
		var lair := world.random_open_in(key, rng, true)
		if lair.x >= 0 and world.center_of(lair).distance_to(player.position) > view_reach():
			_make_zombie(lair, "giant").set_meta("nest", key)
	_nests[key] = []
	for f: Array in nest:
		var at := Vector2i(int(f[0]), int(f[1]))
		var up := int(String(f[2]).ends_with("^"))      # 고가 위에 있는 놈 (highway.gd)
		if f.size() > 3:                               # 두고 떠났던 놈은 하나도 빠짐없이 돌아와요
			at = _nest_spot(key, at, up)
			if at.x < 0:
				continue
		elif randf() > 0.35 + Difficulty.zombie_count / 110.0 or not world.walkable(at, up):
			continue
		var z := _make_zombie(at, String(f[2]).trim_suffix("~").trim_suffix("^"))
		z.level = up
		z.lift = world.lift_of(up)
		z.set_meta("nest", key)
		z.dozing = String(f[2]).ends_with("~")      # 쓰러져 자는 놈 (stadium.gd)
		if z.dozing:
			z.look = Vector2.from_angle(randf() * TAU)


## 엿새가 지나면 가끔 거인이 사는 동네가 있어요. 쓰러뜨리면 다시 안 나와요
const GIANT_DAY := 6

func _giant_in(key: Vector2i) -> bool:
	if world.test_map or cycle == null or Era.late(cycle.day) < GIANT_DAY or Difficulty.special_pct <= 0:
		return false
	if world.plan.kind_at(key) == Region.WILD or world.wards.has(key) or world.tier_of(key * Region.S + Vector2i(32, 32)) < 0.3:
		return false
	return posmod(hash([world.seed, key.x, key.y, "giant"]), 9) == 0


## 이 구역에 처음부터 있던 좀비를 하나 더해요. 아직 안 풀어 둔 구역이면 풀 때 같이 나와요
func add_nest(key: Vector2i, cell: Vector2i, kind: String) -> void:
	if _zactive.has(key):
		_make_zombie(cell, kind).set_meta("nest", key)
		if not _nests.has(key):
			_nests[key] = []
		return
	if not _nests.has(key):
		_nests[key] = world.foes_of(key).duplicate()
	_nests[key].append([cell.x, cell.y, kind])


## 이 구역의 아무 곳에나 좀비 n마리를 놓아요. 플레이어 눈앞, 생존자 거점, 시작 광장은 피해요.
func _add_zombies(key: Vector2i, n: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var tries := 0
	while n > 0 and tries < 400:
		tries += 1
		var cell := world.random_open_in(key, rng, true)
		if cell.x < 0 or world.is_settlement(cell) or world.kept_out(cell) or world.pens.has(cell) or world.zone_of(cell) == WorldMap.HOME:
			continue
		if Vector2(cell - world.start_cell).length() < 10.0:
			continue
		if world.center_of(cell).distance_to(player.position) < view_reach():
			continue
		_make_zombie(cell, _day_kind(rng, cell))
		n -= 1


## 풀어 둔 구역마다 좀비 수를 평소 수에 맞춰요. full이 아니면 모자란 만큼의 30%까지만 채워요 (아침마다).
func _rebalance(full: bool) -> void:
	var here := {}
	for z: Zombie in zombies.get_children():
		var key := world.sector_key(world.cell_of(z.position))
		if not here.has(key):
			here[key] = []
		here[key].append(z)
	for key: Vector2i in _zactive:
		var target := _sector_target(key)
		var list: Array = here.get(key, [])
		if list.size() > target:
			var extra := list.size() - target
			for z: Zombie in list:
				if extra <= 0:
					break
				if z.state != Zombie.State.CHASE and not z.has_meta("nest") and z.position.distance_to(player.position) > 500.0:
					zombies.remove_child(z)
					z.queue_free()
					extra -= 1
		elif list.size() < target:
			var lack := target - list.size()
			_add_zombies(key, lack if full else mini(lack, ceili(target * 0.3)))


## 평소 돌아다니는 좀비의 종류. 시작 지점 근처에는 특수 좀비가 없고, 멀수록 난이도 설정의 비율에 가까워져요.
const LISTEN_DAY := 8

func _day_kind(rng: RandomNumberGenerator, cell: Vector2i) -> String:
	var kind := _late_kind(rng, _base_kind(rng, cell))
	if kind != "walker" or world.test_map:
		return kind
	# 보통 놈들 사이에도 몸이 부푼 놈, 허리 아래가 없는 놈, 군복을 입은 놈이 섞여 있어요
	var site: String = world.plan.sites.get(world.sector_key(cell), "")
	var spot: String = world.plan.places.get(world.sector_key(cell), "")
	if spot == "military" or spot.begins_with("mil_") or site in ["fort_post", "fort_army"]:
		return "soldier" if rng.randf() < 0.6 else kind
	var r := rng.randf()
	# 아기를 안은 채 변한 엄마. 도시를 며칠 돌아다녀도 한 번 볼까 말까예요
	if Difficulty.kids_turn and world.plan.kind_at(world.sector_key(cell)) in [Region.RES, Region.COM] and rng.randf() < 0.0007:
		return "mother"
	# 학교에는 그때 그 아이들이 남아 있어요
	if Difficulty.kids_turn and r > 1.0 - (0.22 if world.plan.places.get(world.sector_key(cell), "") in ["school", "sc_elem", "sc_mid"] else (0.025 if world.plan.kind_at(world.sector_key(cell)) == Region.RES else 0.0)):
		return "kid"
	return "fat" if r < 0.07 else ("half" if r < 0.13 else ("soldier" if r < 0.15 else kind))


func _base_kind(rng: RandomNumberGenerator, cell: Vector2i) -> String:
	if world.test_map:
		return "walker"
	var far := clampf((world.tier_of(cell) - 0.2) / 0.5, 0.0, 1.5)
	if rng.randf() * 100.0 >= Difficulty.special_pct * far:
		return "walker"
	return "climber" if rng.randf() < 0.67 else "brute"


## 눈먼 놈은 여드레째부터 나타나고, 날이 갈수록 늘어요
func _late_kind(rng: RandomNumberGenerator, kind: String) -> String:
	var day := Era.late(cycle.day) if cycle != null else 1
	if world.test_map or kind != "walker" or cycle == null or day < LISTEN_DAY:
		return kind
	return "listener" if rng.randf() * 100.0 < Difficulty.special_pct * clampf(0.16 + (day - LISTEN_DAY) * 0.012, 0.0, 0.6) else kind


## 난이도 설정을 지금 도시에 바로 반영해요: 좀비 수를 맞추고, 뛰는 놈의 비율을 다시 나눠요.
func _apply_difficulty() -> void:
	if world.test_map:
		world.zombie_target = Difficulty.zombie_count
		_refill_zombies()
	else:
		_rebalance(true)
	for z: Zombie in zombies.get_children():
		z.runs = randf() * 100.0 < Difficulty.runner_pct


## 처음 올라온 층에는 거기 있던 좀비들이 있어요. 계단 바로 옆은 비워 둬요.
func _on_floor_changed() -> void:
	_follow()
	cam.reset_smoothing()
	var fl := world.floors
	var id := Vector3i(fl.rect.position.x, fl.rect.position.y, fl.now)
	if fl.now == 0 or fl.fresh.has(id) or world.wards.values().any(func(r: Rect2i) -> bool: return r.encloses(fl.rect)):
		return
	fl.fresh[id] = true
	if world.buildings.get(fl.bid, {}).get("type", "") == "cellblock":
		return                          # 수용동 위층에는 갇힌 놈들뿐이에요 (prison.gd)
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var want := fl.rect.get_area() / 95.0 * world.plan.density_at(world.sector_key(fl.rect.position)) * Difficulty.zombie_count / 200.0 if world.plan != null else 0.0
	var n := floori(want) + (1 if rng.randf() < want - floorf(want) else 0)
	for i in 60:
		if n <= 0:
			break
		var c := fl.rect.position + Vector2i(rng.randi_range(1, fl.rect.size.x - 2), rng.randi_range(1, fl.rect.size.y - 2))
		if world.tile_at(c) != "f" or Vector2(c - world.cell_of(player.position)).length() < 4.0:
			continue
		var kind := _day_kind(rng, c)
		if Difficulty.kids_turn and rng.randf() < 0.1 and world.buildings.get(fl.bid, {}).get("type", "") == "unibirth":
			kind = "mother"                 # 여성·신생아센터의 엄마들
		var z := _make_zombie(c, kind)
		z.floor_at = fl.now
		n -= 1


func _make_zombie(cell: Vector2i, kind: String = "walker") -> Zombie:
	return make_zombie_at(world.center_of(cell), kind)


func make_zombie_at(pos: Vector2, kind: String = "walker") -> Zombie:
	var z := Zombie.new()
	z.kind = kind
	z.runs = world.test_map or randf() * 100.0 < Difficulty.runner_pct
	z.world = world
	z.player = player
	z.position = pos
	zombies.add_child(z)
	return z


# ---------------------------------------------------------------- 주민

const ROLE_NAMES: Array[String] = ["쉬기", "경비", "가게 보기", "집 손보기"]


## 주민이 사는 침상마다 화면에 걸어 다니는 주민이 하나씩 있게 맞춰요.
func _sync_residents() -> void:
	var have := {}
	for r: Resident in residents.get_children():
		if r is Friend or r is Survivor:
			continue
		have[r.bed] = true
	for bed in world.occupied_beds():
		if have.has(bed):
			continue
		var r := Resident.new()
		r.world = world
		r.bed = bed
		r.bonds = bonds
		r.upkeep = upkeep
		residents.add_child(r)


func _bed_menu_text(bed: Vector2i) -> String:
	var f: Dictionary = world.facilities.get(bed, {})
	if f.get("type", "") != "D":
		return ""
	var lines: Array[String] = ["침상", ""]
	if f["resident"] == "":
		lines.append("비어 있다.")
		lines.append("")
		lines.append("  1   누워서 자기")
		if player.stuff.get("journal", 0) > 0 or company.diary.get("by", "") == player.char_name:
			lines.append("  2   배운 것을 적어 두기")
		if company.can_read():
			lines.append("  3   %s의 일지 읽기" % company.diary["by"])
		lines.append("")
		lines.append("내 가게의 평판이 %d 이상이면, 물건을 사 간 손님이" % int(ShopSim.RECRUIT_REP))
		lines.append("가끔 거점에 눌러앉아 주민이 된다. (지금 평판 %d)" % int(shop.reputation))
	else:
		lines.append("%s의 자리      맡은 일: %s" % [f["resident"], ROLE_NAMES[f["role"]]])
		if f["hungry"]:
			lines.append("배고파서 오늘은 일을 안 한다. 텃밭이 주민 수만큼 필요하다")
		lines.append("")
		lines.append("  1   쉬기")
		lines.append("  2   경비: 거점 근처의 좀비를 울타리 너머로 창으로 찌른다")
		lines.append("  3   가게 보기: 창고의 부품을 진열대에 채운다")
		lines.append("  4   같이 나가자고 하기")
		lines.append("  5   말 걸기")
		lines.append("  6   침상 밑을 들여다보기")
		lines.append("  7   집 손보기: 상한 벽과 지붕을 고치고, 그려 둔 설계도대로 짓는다")
		lines.append("  9   내보내기")
		lines.append("")
		lines.append("주민은 아침마다 텃밭 열매를 하나씩 먹는다.")
		lines.append("내가 죽으면 주민 한 명이 뒤를 잇는다.")
	lines.append("")
	lines.append("E: 닫기")
	return "\n".join(lines)


func _bed_key(n: int, bed: Vector2i) -> String:
	var f: Dictionary = world.facilities.get(bed, {})
	if f.get("type", "") != "D":
		return ""
	if f["resident"] == "":
		if n == 1:
			bed_open = false
			return sleep.lie_down(bed)
		if n == 2:
			return company.write()
		if n == 3:
			return company.read()
		return ""
	if n >= 1 and n <= 3 or n == 7:
		f["role"] = 3 if n == 7 else n - 1
		return "%s에게 '%s'을(를) 맡겼다" % [f["resident"], ROLE_NAMES[f["role"]]]
	if n == 4:
		bed_open = false
		return company.take_out(bed)
	if n == 5:
		var r := bonds.body(f["resident"])
		if r == null or r.position.distance_to(player.position) > 140.0:
			return "자리에 없다"
		bonds.talk(r)
		return ""
	if n == 6:
		bed_open = false
		return bonds.look_under(bed)
	if n == 9:
		var who: String = f["resident"]
		bonds.sent(who)
		world.set_resident(bed, "")
		return "%s을(를) 내보냈다" % who
	return ""


## 죽으면 그 사람은 끝이에요. 지녔던 물건과 돈, 기술은 전부 사라져요.
## 주민이 있으면 그중 한 명이 침상 옆에서 뒤를 잇고, 없으면 새 생존자가 도시 한가운데 광장으로 들어와요.
## 어느 쪽이든 거점과 창고, 가게 금고, 지도는 그대로 남아요.
## 내 몸이 내 옷을 입은 채로 일어나요
func _rise_as_one() -> void:
	var z: Zombie = make_zombie_at(player.position, "walker")
	if z == null:
		return
	var tint := view.player_tint()
	tint[1] = Color("8f9a7c")
	z.set_meta("look", ["zombie2" if player.lady else "zombie", tint])
	z.fell_all = 99.0
	z.floored = 3.2
	z.target = z.position
	z._face(Vector2(player.look.x + player.look.y, player.look.y - player.look.x))
	player.turned = z


func _on_player_died() -> void:
	# 병에 걸린 채 죽으면 그 몸이 일어나요.
	var risen := player.level == 0 and player.vehicle == null and (player.vit.infected or player.bitten_down)
	if risen:
		_rise_as_one()
	# 같이 다니던 사람이 있으면 그 사람이 뒤를 이어요.
	var mates: Array = company.mates()
	var beds: Array = world.occupied_beds() if mates.is_empty() else []
	if beds.is_empty() and mates.is_empty():
		# 거점이 멀어서 지도에서 치워져 있어도, 거기 사는 주민이 뒤를 이어요.
		beds = world.remote_beds()
		if not beds.is_empty():
			world.focus(world.center_of(beds[0]))
	var heir := world.random_name()
	var spot := world.center_of(world.street_by_start())
	if not mates.is_empty():
		heir = mates[0].who
		spot = mates[0].position
		hud.show_message("%s 쓰러졌다. 곁에 있던 %s 뒤를 잇는다" % [Items.ko(player.char_name, "이가"), Items.ko(heir, "이가")], 3.5)
	elif beds.is_empty():
		hud.show_message("%s이(가) 쓰러졌다. 새 생존자 %s이(가) 도시에 들어온다" % [player.char_name, heir], 3.5)
	else:
		var bed: Vector2i = beds[0]
		heir = world.facilities[bed]["resident"]
		spot = world.center_of(bed)
		for dir: Vector2i in [Vector2i.DOWN, Vector2i.RIGHT, Vector2i.LEFT, Vector2i.UP]:
			if world.walkable(bed + dir, 0):
				spot = world.center_of(bed + dir)
				break
		hud.show_message("%s이(가) 쓰러졌다. 주민 %s이(가) 뒤를 잇는다" % [player.char_name, heir], 3.5)
	var carried := player.get_item("dawn") > 0 and not crossing.drop()
	await get_tree().create_timer(2.5 if not risen else 7.5).timeout
	if not beds.is_empty():
		world.set_resident(beds[0], "")
	player.become(heir, spot)
	if carried:
		player.add_item("dawn", 1)
	bonds.inherit(heir)
	if not mates.is_empty() and is_instance_valid(mates[0]):
		var f: Friend = mates[0]
		for item: String in f.cargo:
			player.add_item(item, f.cargo[item])
		f.give_back()
		company.gone(f)
		f.queue_free()
	world.focus(player.position)
	if beds.is_empty() and mates.is_empty() and not test_map and not skip_intro:
		# 새 생존자는 직업을 새로 골라요.
		pick_heir(heir)
	else:
		# 뒤를 이은 주민은 저마다 하던 일이 있어요. 물건은 없이 능력만 받아요.
		player.apply_job(Jobs.random_id(), false)
		var names: Array[String] = []
		for id: String in player.traits:
			names.append(Traits.LIST[id]["name"])
		hud.show_message("%s은(는) %s 출신이다 (%s)" % [heir, player.job_name(), ", ".join(names)], 5.0)
	_follow()
	cam.reset_smoothing()
	_want_save = true
	_save_note = "지녔던 것은 전부 사라졌지만 거점은 그대로 남았다"
