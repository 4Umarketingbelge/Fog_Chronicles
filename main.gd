extends Node2D
# «Хроники Тумана» — JRPG в духе эпохи Game Boy Color, с современной отрисовкой.

const ArtScript = preload("res://art.gd")
const PaintedArt = preload("res://illustrations/painted_art.gd")
const SetAppearance = preload("res://illustrations/set_appearance.gd")
const Minimap = preload("res://illustrations/minimap.gd")
const MagicAnimation = preload("res://illustrations/magic_animation.gd")
const MusicScript = preload("res://music.gd")
const CineScript = preload("res://cine.gd")
const D = preload("res://data.gd")

const VW := 320
const VH := 180
const MW := 160
const MH := 56
const VEC := {"up": Vector2i(0, -1), "down": Vector2i(0, 1), "left": Vector2i(-1, 0), "right": Vector2i(1, 0)}
const OPP := {"up": "down", "down": "up", "left": "right", "right": "left"}
const DIRKEYS := {"up": [KEY_W, KEY_UP], "down": [KEY_S, KEY_DOWN], "left": [KEY_A, KEY_LEFT], "right": [KEY_D, KEY_RIGHT]}
const WALK := ".g,;=Bfckaqnvdu"
const INK := Color("#2a2438")
const PAPER := Color("#fbf6e9")
const SAVE_PATH := "user://save.json"
const HERO_COL := {"skin": Color("#f4c8a0"), "hair": Color("#4a3a8a"), "shirt": Color("#d84a3a"), "pants": Color("#3a3a58")}
const CRAFT_TAB := 7
const SETTINGS_TAB := 8
const SETTINGS_ROWS := 8
const SETTINGS_ROW_HEIGHT := 13
const TABS := ["Герой", "Сумки", "Магия", "Питомцы", "Журнал", "Бестиарий", "Награды", "Крафт", "Меню"]
const BMAIN := ["Атака", "Магия", "Вещи", "Защита", "Бежать", "Ярость"]
const ROOMS := [Rect2i(2, 42, 20, 12), Rect2i(24, 42, 20, 12), Rect2i(46, 42, 20, 12)]
const CAVE := Rect2i(66, 40, 30, 16)
const HOME := Rect2i(100, 42, 14, 9)
const HOME_BED := Vector2i(102, 44)
const HOME_DOOR := Vector2i(5, 6)
const HOME_UPS := {
	"bench": {"name": "Верстак", "price": 250, "desc": "Крафт дома: +15% к шансу успеха (вкладка «Крафт» или подойди к верстаку)."},
	"garden": {"name": "Грядка", "price": 200, "desc": "Каждые 4 победы вырастает урожай: травы, лепестки, грибы. Копится до 8."},
	"oven": {"name": "Печь", "price": 350, "desc": "Сытный ужин перед сном: +20% здоровья, пока длится бодрость."},
	"bigchest": {"name": "Большой сундук", "price": 400, "desc": "Хранилище дома: 24 → 60 ячеек."},
	"map": {"name": "Карта путника", "price": 300, "desc": "Из дома — к целительнице любой посещённой деревни за 15 монет."},
	"trophy": {"name": "Трофейная стена", "price": 600, "desc": "Трофеи побеждённых чудищ на стене. +25% к шансу найти вещь из сета."},
	"hive": {"name": "Улей", "price": 250, "desc": "На участке: каждый день 2 мёда и воск (копится до 6).", "master": true, "rank": 0},
	"coop": {"name": "Курятник", "price": 200, "desc": "На участке: каждый день 2 яйца (копится до 6).", "master": true, "rank": 1},
	"land1": {"name": "Прикупить землю", "price": 300, "desc": "Участок: +4 грядки (12).", "master": true, "rank": 1},
	"land2": {"name": "Ещё земли", "price": 600, "desc": "Участок: +3 грядки (15).", "master": true, "rank": 2},
}
const TRAVEL := {"brod": ["Вязынка", Vector2i(14, 13)], "kamenka": ["Гольшаны", Vector2i(70, 13)], "ugol": ["Лынтупы", Vector2i(120, 5)], "zastava": ["Дудутки", Vector2i(148, 5)]}
const START_RECIPES := ["branch+plume", "herb+herb", "gel+herb", "herb+rowan", "herb+mint", "potion+potion", "g:branch>crude_spear"]
const TOWER_DOOR := Vector2i(87, 13)
# двор мастера над домом в Вязынке: x1..10 y1..3 + полоса x8..10 y4..5 справа от дома, калитка к дороге
const PLOT := Rect2i(1, 1, 10, 5)
const Folklore = preload("res://folklore.gd")
const FOLKLORE_JOURNAL := "folklore_books"
const HOME_BENCH := Vector2i(112, 46)
const BRIDGE_LANTERN := Vector2i(22, 6)
const BRIDGE_LANTERN_ID := "bridge_lantern"
const BRIDGE_CANDLE_RECIPE := "resin+wax"
const BRIDGE_CANDLE_MATERIALS := {"resin": 1, "wax": 1}
const PLOT_GATE := Vector2i(9, 6)
const BOARDS := {"brod": Vector2i(18, 5), "kamenka": Vector2i(82, 6), "ugol": Vector2i(116, 5), "zastava": Vector2i(144, 6)}
const BEACON_POS := {"brod": Vector2i(20, 10), "kamenka": Vector2i(82, 10), "ugol": Vector2i(126, 5), "zastava": Vector2i(146, 10)}
const PLOT_NODES := [[Vector2i(1, 2), "berry"], [Vector2i(6, 2), "berry"], [Vector2i(8, 5), "stone"]]
enum {TITLE, WORLD, TRANS, BATTLE}

var art
var music
var font: SystemFont
var cache := {}
var panel: StyleBoxFlat
var chip: StyleBoxFlat
var state := TITLE
var t := 0.0
var map: Array = []
var keys: Array = []
var houses: Array = []
var npcs: Array = []
var particles: Array = []
var popups: Array = []

# игрок в мире
var ptile := Vector2i(5, 7)
var face := "down"
var moving := false
var jumping := false
var prog := 0.0
var target := Vector2i()
var walk_distance := 0.0
var walk_blend := 0.0
var preferred_direction := ""
var steps_since := 0
var cam := Vector2.ZERO
var zone := ""
var banner := ""
var banner_t := -10.0
var time_mode := 0
var toast := ""
var toast_t := -10.0
var toast_achievement := ""

# герой
var lvl := 1
var xp := 0
var statp := 0
var sp := 0
var st := {"str": 3, "agi": 3, "int": 3}
var hp := 0
var mp := 0
var gold := 20
var inv := {"potion": 3, "antidote": 1, "treat": 3}
var equip := {}
var gear: Array = []
var bags: Array = ["", "", "", ""]
var last_key := 0
var show_minimap := true
var mage_mode := false
var mage_adv := false
var ACH: Array = []
var ach := {}
var ach_queue: Array = []
# ---------- ролики ----------
var cine_lib
var cine := {}  # блокирующий ролик (окно в центре или весь экран)
var cine_s := {}  # маленький ролик в углу, игра идёт
var cine_q: Array = []
var cine_nodes := {}
var cine_ach := 0  # 0 все, 1 ключевые, 2 выкл
var cine_bat := 0  # 0 полные, 1 короткие, 2 выкл
var cine_force := false
var pre_enemy := {}
var b_out := ""
var last_craft := "potion"
var last_spell := "spark"
var last_kill := "slime"
var ach_idx := {}
var ach_t := 0.0
var rep := {}
var choice := {}
var shop_v := ""
var home_pt := HOME_BED
var click_path: Array = []
var click_talk := Vector2i(-9999, -9999)
var click_mark := Vector2i(-9999, -9999)
var click_mark_t := -10.0
var zone_spots := {}
var fxs: Array = []
var vfxs: Array = []
var VFX_META := {}
var vfx_tex := {}
var fxlight: Node2D
var post_mat: ShaderMaterial
var painted := PaintedArt.new()
var wardrobe := SetAppearance.new()
var magic_animation := MagicAnimation.new()
var title_font: SystemFont
var dissolver: Sprite2D
var dis_t := -10.0
var sw := {}
var ca_t := -10.0
var hitstop_end := 0
var bshake_t := -10.0
var bshake_amp := 0.0
var bspeed := 1
var took_dmg := false
var nodes := {}
var fog_cache := {}
var lunge_t := -10.0
var elunge_t := -10.0
var cast_t := -10.0
var minimap := Minimap.new()
var spells: Array = ["spark"]
var schools: Array = []
var stash := {}
var stash_gear: Array = []
var home_up := {}
var rested := 0
var fed := false
var crop := 0
var crop_wins := 0
var shop_kind := ""
var wb_book := false
var school_pick := ""
var craft_a := {}
var craft_b := {}
var bark := {}
var hst := {}
var flags := {}
var boss_defeated := false
var pets: Array = []
var pet_i := -1
var warps := {}
var chests := {}
var quests := {}
var kills := {}
var known := {}
var rage := 0.0
var last_act := ""
var fishing := {}
var fade_t := -10.0
var flash_t := -10.0
var craft_open := ""
var craft_sel := 0
var craft_qty := 1
var shop_mode := 0
var shop_items: Array = []

# диалоги и меню
var dlg_active := false
var dlg_pages: Array = []
var dlg_i := 0
var dlg_chars := 0.0
var dlg_done := Callable()
var menu_open := false
var menu_tab := 0
var menu_sel := 0
var shop_open := false
var shop_sel := 0
var title_sel := 0
var sys_confirm := -1
var res_i := 0
var scale_mode := 0
const RES_LIST := [Vector2i(0, 0), Vector2i(640, 360), Vector2i(960, 540), Vector2i(1280, 720), Vector2i(1600, 900), Vector2i(1920, 1080), Vector2i(2560, 1440), Vector2i(3840, 2160)]
const SCALE_NAMES := ["чёткие пиксели", "по размеру окна", "растянуть"]
static var pending_load := false
const SETTINGS_PATH := "user://settings.json"
var has_save := false

# бой
var enemy := {}
var bq: Array = []
var battle_over := false
var after_battle := Callable()
var bridge_lantern_battle := false
var folklore_books := {}
var bmenu := ""
var bsel := 0
var defending := false
var blink_t := -10.0
var shake_t := -10.0
var bolt_t := -10.0
var enemy_gone := false
var hp_shown := 0.0
var ehp_shown := 0.0
var hp_ghost := 0.0
var ehp_ghost := 0.0
var win_t := -10.0
var win_icons: Array = []
var dlg_names: Array = []
var dlg_heads: Array = []
var blip_n := 0
var menu_t := -10.0
var menu_was := false
var title_info := ""
var hero_name := "Ян"
var mode := "warrior"
var day := 1
var cxp := 0
var beds := {}
var hive_n := 0
var coop_n := 0
var orders := {}
var grow_t := 0.0
var naming := false
var name_buf := ""
var name_err_t := -10.0
var cur_ped: Dictionary = {}
var name_rx := RegEx.create_from_string("^[A-Za-zА-Яа-яЁёІіЎў' -]$")
var putnik_rx := RegEx.create_from_string("путник(?![а-яёА-ЯЁ])")
var geroy_rx := RegEx.create_from_string("Герой(?![а-яёА-ЯЁ])")
const NAME_IDEAS := ["Ян", "Алесь", "Янка", "Василь", "Стась", "Олеся", "Михась", "Зося", "Рыгор", "Ганна", "Тарас", "Купалинка"]
const PEDDLERS := {
	"peddler": {"route": [Vector2i(12, 11), Vector2i(68, 11)], "east": false,
		"col": {"hair": Color("#6a4a2a"), "shirt": Color("#b8783a"), "pants": Color("#4a3a2a"), "style": "cap", "cap": Color("#c83a3a")}},
	"caravan": {"route": [Vector2i(70, 9), Vector2i(117, 9), Vector2i(146, 9)], "east": true,
		"col": {"hair": Color("#2a1a2a"), "shirt": Color("#9a3a8a"), "pants": Color("#3a2a5a"), "style": "long"}},
}
const PED_POOL := ["megapotion", "hiether", "silkbag", "rscroll", "repairkit", "firearrow", "crystal", "goldfish", "core_stone", "core_fire", "core_water", "core_storm", "core_nature", "core_dark", "heart", "dawn", "homestone", "hipotion", "treat"]
const TAB_ICONS := ["helm", "satchel", "core", "treat", "rscroll", "feather", "starshard", "repairkit", "lantern"]
var intro_t := 0.0
var trans_t := 0.0
var round_n := 0
var battle_zone := "route"

# автотест
var auto := false
var auto_dir := ""
var auto_t := 0.0
var stats := {"battles": 0, "wins": 0, "deaths": 0, "spells": 0, "items": 0}


# =====================================================================
func _ready() -> void:
	font = SystemFont.new()
	font.font_names = PackedStringArray(["Segoe UI", "Arial"])
	font.font_weight = 600
	title_font = SystemFont.new()
	title_font.font_names = PackedStringArray(["Noto Serif", "Georgia", "DejaVu Serif"])
	title_font.font_weight = 700
	panel = StyleBoxFlat.new()
	panel.bg_color = Color("#f4e7ce")
	panel.border_color = Color("#473840")
	panel.set_border_width_all(1)
	panel.set_corner_radius_all(5)
	panel.shadow_color = Color(0, 0, 0, 0.3)
	panel.shadow_size = 2
	panel.shadow_offset = Vector2(1, 2)
	chip = StyleBoxFlat.new()
	chip.set_corner_radius_all(3)
	art = ArtScript.new()
	music = MusicScript.new()
	add_child(music)
	fit_window()
	fxlight = Node2D.new()
	var lm := CanvasItemMaterial.new()
	lm.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	fxlight.material = lm
	fxlight.draw.connect(func():
		draw_world_glow(fxlight)
		draw_vfx(fxlight, true)
		magic_animation.draw(fxlight, t, true))
	add_child(fxlight)
	dissolver = Sprite2D.new()
	dissolver.centered = false
	dissolver.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	dissolver.visible = false
	var dm := ShaderMaterial.new()
	dm.shader = load("res://fx/dissolve.gdshader")
	dm.set_shader_parameter("dissolve_texture", make_dissolve_noise())
	dissolver.material = dm
	add_child(dissolver)
	cine_lib = CineScript.new(self)
	for slot in ["big", "small"]:
		make_cine_slot(slot)
	var cl := CanvasLayer.new()
	cl.layer = 10
	add_child(cl)
	var post := ColorRect.new()
	post.size = Vector2(VW, VH)
	post.mouse_filter = Control.MOUSE_FILTER_IGNORE
	post_mat = ShaderMaterial.new()
	post_mat.shader = load("res://fx/post.gdshader")
	post.material = post_mat
	cl.add_child(post)
	build_ach()
	build_map()
	set_npcs()
	place_folklore_books()
	equip = empty_equip()
	equip["weapon"] = gear_from_id("stick")
	equip["chest"] = gear_from_id("jacket")
	hp = max_hp()
	mp = max_mp()
	cam = cam_target()
	has_save = FileAccess.file_exists(SAVE_PATH)
	read_title_info()
	music.play("town")
	load_settings()
	if pending_load:
		pending_load = false
		load_game()
		start_game(true)
	var args := OS.get_cmdline_user_args()
	if "--autotest" in args:
		start_autotest()
	elif "--shot" in args:
		shots()
	elif "--gallery" in args:
		gallery()
	elif "--vfxshot" in args:
		vfx_shots()
	elif "--juiceshot" in args:
		juice_shots()
	elif "--uishot" in args:
		ui_shots()
	elif "--dumpmap" in args:
		for y in 18:
			var row := ""
			for x in 30:
				row += map[y][x]
			print("%02d " % y + row)
		get_tree().quit()
	elif "--mastertest" in args:
		master_test()
	elif "--mastershot" in args:
		master_shots()
	elif "--cineshot" in args:
		cine_shots()
	elif "--cineflow" in args:
		cine_flow_test()
	elif "--portraits" in args:
		var out := Image.create(96 * 4, 96, false, Image.FORMAT_RGBA8)
		out.fill(Color("#5a6a8a"))
		var i := 0
		for ex in ["det", "joy", "shock", "tired"]:
			var im: Image = portrait_tex(ex).get_image()
			im.resize(96, 96, Image.INTERPOLATE_LANCZOS)
			out.blend_rect(im, Rect2i(0, 0, 96, 96), Vector2i(i * 96, 0))
			i += 1
		out.resize(96 * 4 * 3, 96 * 3, Image.INTERPOLATE_NEAREST)
		out.save_png(screenshot_path("portraits"))
		get_tree().quit()


func fit_window() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var scr := DisplayServer.screen_get_usable_rect()
	var s := clampi(int((scr.size.y - 80) / VH), 2, 8)
	var sz := Vector2i(VW * s, VH * s)
	if res_i > 0:
		sz = RES_LIST[res_i]
	if DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_size(sz)
	DisplayServer.window_set_position(scr.position + (scr.size - sz) / 2)


func tx(key: String) -> Texture2D:
	if not cache.has(key):
		cache[key] = art.tile(key)
	return cache[key]


# =====================================================================
# КАРТА
func rect(x0: int, y0: int, x1: int, y1: int, ch: String) -> void:
	for y in range(y0, y1 + 1):
		for x in range(x0, x1 + 1):
			map[y][x] = ch


func line_path(a: Vector2i, b: Vector2i, rnd: RandomNumberGenerator) -> void:
	var p := a
	while true:
		rnd.randf()
		map[p.y][p.x] = "g"
		if p == b:
			break
		p += Vector2i(signi(b.x - p.x), signi(b.y - p.y))


func add_house(x: int, y: int, roof: String, kind: String) -> void:
	rect(x, y, x + 4, y + 2, "h")
	houses.append({"x": x, "y": y, "w": 5, "h": 3, "kind": kind, "roof": Color(roof)})


const CAVE_MAP := [
	"wwwwwwwwwwwwwwwwwwwwwwwwwwwwww",
	"wcccccwwwwwcccccccwwwwwwccccXw",
	"wcyccccwwwcccyccccccwwwccccccw",
	"wcccccccccccwwwcccccccccccwccw",
	"wwwccwwwccccwXwccyccwwwccccccw",
	"wXcccwwccccccccccccwwwcccyccww",
	"wcccccccccyccwwwccccccccccccww",
	"wwcccwwwccccccwwwwcccwwwwccccw",
	"wcccccywccccccccccccccwcccccww",
	"wccccccwwwwccccyccccccwccccccw",
	"wcycccccccwccccccwwccccccyXccw",
	"wwccccccccccccccwwwcccccccccww",
	"wcccwwwccycccccccccccwwwcccccw",
	"wccccwccccccwwwcccccccccccyccw",
	"wcccccccccccccccccccwwccccccww",
	"wwwwwwwwwwwwOwwwwwwwwwwwwwwwww",
]
const TOWER_MAPS := [[
	"WWWWWWWWWWWWWWWWWWWW",
	"WkkkkkkkkkkkkkkkkkUW",
	"WkkIkkkkkkkkkkIkkkkW",
	"WkkkkkkkkkkkkkkkkkkW",
	"WkkkkkWWWWWWkkkkkkkW",
	"WXkkkkWkkkkWkkkkkkkW",
	"WkkkkkWkkXkWkkkkIkkW",
	"WkkkkkWkkkkWkkkkkkkW",
	"WkkIkkkkkkkkkkkkkkkW",
	"WkkkkkkkkkkkkkkkkkkW",
	"WkkkkkkkkkkkkkkkkkkW",
	"WWWWWWWWWEWWWWWWWWWW",
], [
	"WWWWWWWWWWWWWWWWWWWW",
	"WDkkkkkkWkkkkkkkkkUW",
	"WkkkkkkkWkkkkkkkkkkW",
	"WkkIkkkkWkkkIkkkkkkW",
	"WkkkkkkkWkkkkkkkkkkW",
	"WkkkkkkkkkkkkkWWWWWW",
	"WWWWWWkkkkkkkkWkkkkW",
	"WkkkkWkkkIkkkkWkkXkW",
	"WkXkkWkkkkkkkkkkkkkW",
	"WkkkkkkkkkkkkkkkkkkW",
	"WkkIkkkkkkkkIkkkkkkW",
	"WWWWWWWWWWWWWWWWWWWW",
], [
	"WWWWWWWWWWWWWWWWWWWW",
	"WDkkkkkkkkkkkkkkkkkW",
	"WkkkkkkkkkkkkkkkkkkW",
	"WkkIkkkkkkkkkkkkIkkW",
	"WkkkkkkkkkkkkkkkkkkW",
	"WkkkkkkkkkkkkkkkkkkW",
	"WkkIkkkkkkkkkkkkIkkW",
	"WkkkkkkkkkkkkkkkkkkW",
	"WkkkkkkkkkkkkkkkkkkW",
	"WkkIkkkkkkkkkkkkIkkW",
	"WkkkkkkkkkkkkkkkkkkW",
	"WWWWWWWWWWWWWWWWWWWW",
]]


func place_ascii(rows: Array, at: Vector2i, items: Array) -> void:
	var ci := 0
	for j in rows.size():
		var row: String = rows[j]
		for i in row.length():
			var ch := row[i]
			var p := at + Vector2i(i, j)
			if ch == "X":
				chests[p] = items[ci] if ci < items.size() else "potion"
				ci += 1
			map[p.y][p.x] = ch


func build_map() -> void:
	var rnd := RandomNumberGenerator.new()
	rnd.seed = 11
	map = []
	for y in MH:
		var row := []
		row.resize(MW)
		row.fill("." if y < 17 else (" " if y >= 40 else "P"))
		map.append(row)
	# Беловежская пуща
	for y in range(18, 40):
		for x in 56:
			var v := rnd.randf()
			map[y][x] = "P" if v < 0.34 else (";" if v < 0.78 else "g")
	# Поозерье
	for rr in [[27, 2, 36, 5], [27, 10, 36, 14], [40, 2, 52, 5], [38, 11, 44, 15]]:
		rect(rr[0], rr[1], rr[2], rr[3], ",")
	for i in 30:
		var x := rnd.randi_range(26, 54)
		var y := rnd.randi_range(1, 15)
		if map[y][x] == ".":
			map[y][x] = "T" if i % 6 != 0 else "o"
	rect(49, 10, 53, 14, "~")
	# высокая трава по всей тропе — безопасно только по дорожкам
	for y in range(1, 17):
		for x in range(25, 56):
			if map[y][x] == ".":
				map[y][x] = ","
	for x in range(46, 48):
		map[12][x] = "="
	for x in range(27, 37):
		map[9][x] = "L"
	for y in 40:
		map[y][24] = "~"
	for x in MW:
		map[17][x] = "T"
	# деревня
	rect(1, 1, 23, 16, ".")
	for i in 18:
		map[rnd.randi_range(1, 16)][rnd.randi_range(1, 22)] = "f"
	for x in range(1, 9):
		map[15][x] = "F"
	for x in range(16, 24):
		map[15][x] = "F"
	# Гольшаны
	for y in 17:
		map[y][56] = "T"
	rect(57, 1, 94, 15, ".")
	for i in 14:
		map[rnd.randi_range(1, 15)][rnd.randi_range(57, 94)] = "f"
	for x in range(57, 66):
		map[15][x] = "F"
	rect(84, 1, 92, 3, "r")
	map[3][88] = "C"
	for y in range(4, 7):
		map[y][88] = "="
	# восток: Нарочанский край, Лынтупы, Святая гора, Дудутки, Браславские гряды, Руины Крево
	for y in 40:
		for x in range(96, MW):
			map[y][x] = "P"
	for y in 17:
		map[y][95] = "T"
	for y in range(1, 17):
		for x in range(96, 108):
			map[y][x] = "o" if rnd.randf() < 0.06 else "q"
		for x in range(128, 136):
			map[y][x] = "P" if rnd.randf() < 0.12 else "v"
	rect(108, 1, 127, 15, "a")
	rect(136, 1, 158, 15, "n")
	for i in 10:
		map[rnd.randi_range(1, 15)][rnd.randi_range(108, 127)] = "f"
	for y in range(18, 39):
		for x in range(96, 128):
			var v2 := rnd.randf()
			map[y][x] = "o" if v2 < 0.1 else ("a" if v2 < 0.3 else "q")
		for x in range(128, 159):
			var v3 := rnd.randf()
			map[y][x] = "I" if v3 < 0.07 else ("W" if v3 < 0.12 else ("k" if v3 < 0.45 else "q"))
	rect(146, 33, 154, 38, "k")
	# дороги
	for x in range(1, MW - 1):
		map[7][x] = "="
	map[7][24] = "B"
	for y in range(7, 14):
		map[y][10] = "="
	for x in range(2, 21):
		map[13][x] = "="
	for y in [5, 6]:
		for x in [5, 14, 62, 70, 78]:
			map[y][x] = "="
	for y in range(7, 18):
		map[y][46] = "="
	for x in range(59, 81):
		map[13][x] = "="
	for y in range(8, 13):
		map[y][74] = "="
	for x in range(80, 88):
		map[14][x] = "="
	map[6][22] = "S"
	map[16][47] = "S"
	map[6][58] = "S"
	for y in range(8, 38):
		map[y][117] = "="
	for x in range(100, 126):
		map[28][x] = "="
	for y in range(8, 34):
		map[y][147] = "="
	for x in range(132, 157):
		map[25][x] = "="
	for x in range(108, 128):
		map[13][x] = "="
	for x in range(136, 159):
		map[13][x] = "="
	for y in [5, 6]:
		for x in [112, 120, 140, 148, 156]:
			map[y][x] = "="
	map[6][97] = "S"
	# лесная тропа и логово
	line_path(Vector2i(46, 18), Vector2i(46, 24), rnd)
	line_path(Vector2i(46, 24), Vector2i(30, 24), rnd)
	line_path(Vector2i(30, 24), Vector2i(30, 31), rnd)
	line_path(Vector2i(30, 31), Vector2i(48, 31), rnd)
	line_path(Vector2i(48, 31), Vector2i(48, 34), rnd)
	rect(46, 34, 54, 38, "g")
	rect(49, 33, 54, 33, "r")
	map[33][52] = "C"
	# подземелья
	chests = {}
	place_ascii(CAVE_MAP, CAVE.position, ["ring", "core_storm:2", "hipotion:2", "core_dark:2"])
	var loot := [["ether:2", "bomb:2"], ["amulet", "hipotion:2"], []]
	for i in 3:
		place_ascii(TOWER_MAPS[i], ROOMS[i].position, loot[i])
	build_home_room()
	build_nodes()
	place_special()
	# дома (после дорог — дороги на них не заходят)
	houses = []
	add_house(3, 4, "#d04a3a", "home")
	add_house(12, 2, "#3a6ad0", "elder")
	add_house(3, 10, "#3a9a5a", "shop")
	add_house(12, 10, "#8a4ab0", "healer")
	add_house(60, 2, "#5a6a9a", "mayor")
	add_house(68, 2, "#b0582c", "forge")
	add_house(76, 2, "#3a9a9a", "alchemy")
	add_house(60, 10, "#4a9a3a", "shop")
	add_house(68, 10, "#8a4ab0", "healer")
	rect(86, 12, 88, 13, "h")
	houses.append({"x": 86, "y": 12, "w": 3, "h": 2, "kind": "tower"})
	add_house(110, 2, "#7a5a8a", "shop")
	add_house(118, 2, "#8a4ab0", "healer")
	add_house(110, 9, "#6a4a3a", "elder")
	add_house(120, 9, "#9a6a4a", "home")
	add_house(138, 2, "#3a7a9a", "shop")
	add_house(146, 2, "#8a4ab0", "healer")
	add_house(154, 2, "#b0582c", "forge")
	add_house(140, 9, "#4a5a8a", "mayor")
	add_house(150, 9, "#5a7a9a", "home")
	for y in 40:
		map[y][0] = "T" if y < 17 else "P"
		map[y][MW - 1] = "T" if y < 17 else "P"
	for x in MW:
		map[0][x] = "T"
		map[39][x] = "P"
	# переходы
	warps = {}
	warps[Vector2i(88, 3)] = [CAVE.position + Vector2i(12, 14), "up"]
	warps[CAVE.position + Vector2i(12, 15)] = [Vector2i(88, 4), "down"]
	warps[HOME_DOOR] = [HOME.position + Vector2i(7, 7), "up"]
	warps[HOME.position + Vector2i(7, 8)] = [HOME_DOOR + Vector2i(0, 1), "down"]
	warps[TOWER_DOOR] = [ROOMS[0].position + Vector2i(9, 10), "up"]
	warps[ROOMS[0].position + Vector2i(9, 11)] = [TOWER_DOOR + Vector2i(0, 1), "down"]
	var ups := {}
	var downs := {}
	for i in 3:
		var rc: Rect2i = ROOMS[i]
		for y in range(rc.position.y, rc.end.y):
			for x in range(rc.position.x, rc.end.x):
				if map[y][x] == "U":
					ups[i] = Vector2i(x, y)
				elif map[y][x] == "D":
					downs[i] = Vector2i(x, y)
	for i in 2:
		warps[ups[i]] = [downs[i + 1] + Vector2i(0, 1), "down"]
		warps[downs[i + 1]] = [ups[i] + Vector2i(0, 1), "down"]
	compute_keys()


func tile_at(p: Vector2i) -> String:
	if p.x < 0 or p.y < 0 or p.x >= MW or p.y >= MH:
		return "T"
	return map[p.y][p.x]


func mask(x: int, y: int, same: String) -> int:
	var m := 0
	var dirs := [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]
	for i in 4:
		var ch := tile_at(Vector2i(x, y) + dirs[i])
		if not (ch in same) and ch != "h":
			m |= 1 << i
	return m


func compute_keys() -> void:
	minimap.texture = null
	keys = []
	for y in MH:
		var row := []
		for x in MW:
			var ch: String = map[y][x]
			var h := posmod(x * 7 + y * 13 + x * y, 4)
			var k := "grass:%d" % h
			match ch:
				"g":
					k = "fgrass:%d" % h
				",":
					k = "tall:#"
				";":
					k = "ftall:#"
				"a":
					k = "ash:%d" % h
				"q":
					k = "ashtall:#"
				"n":
					k = "snow:%d" % h
				"v":
					k = "snowtall:#"
				"=":
					k = "path:%d" % mask(x, y, "=B")
				"~":
					k = "water:%d:*" % mask(x, y, "~B")
				"T":
					k = "tree:%d" % (h % 2)
				"P":
					k = "pine:%d" % (h % 2)
				"B":
					k = "bridge"
				"L":
					k = "ledge"
				"r":
					k = "cliff:%d" % (h % 2)
				"C":
					k = "cave"
				"S":
					k = "sign"
				"o":
					k = "rock"
				"f":
					k = "flower:#:%d" % h
				"F":
					k = "fence"
				"c":
					k = "cfloor:%d" % h
				"w":
					k = "cwall:%d" % (1 if (x * 5 + y * 3) % 7 == 0 else 0)
				"y":
					k = "crystal:#"
				"O":
					k = "cexit"
				"k":
					k = "tfloor:%d" % (h % 3)
				"W":
					k = "twall"
				"I":
					k = "pillar"
				"U":
					k = "up"
				"D":
					k = "down"
				"E":
					k = "texit"
				"X":
					k = "chest:@:%d" % (0 if CAVE.has_point(Vector2i(x, y)) else 1)
				" ":
					k = "void"
				"d":
					k = "hfloor:%d" % (h % 3)
				"Y":
					k = "hwall:0"
				"N":
					k = "hwall:1"
				"M":
					k = "hwall:2"
				"Q":
					k = "hwall:3"
				"b":
					k = "bed:%d" % (1 if tile_at(Vector2i(x, y - 1)) == "b" else 0)
				"z":
					k = "hchest"
				"j":
					k = "ledger"
				"K":
					k = "oven"
				"V":
					k = "wbench"
				"G":
					k = "garden"
				"e":
					k = "hexit"
				"R":
					k = "soil"
				"J":
					k = "hive"
				"A":
					k = "coop"
				"H":
					k = "board"
				"l":
					k = "beacon:%d" % (1 if beacon_at_lit(Vector2i(x, y)) else 0)
				"m":
					k = "pgate"
				"u":
					k = "pgopen"
			row.append(k)
		keys.append(row)


func beacon_at_lit(p: Vector2i) -> bool:
	for v in BEACON_POS:
		if BEACON_POS[v] == p:
			return beacon_lit(v)
	return false


func region(p: Vector2i) -> Dictionary:
	if HOME.has_point(p):
		return {"name": "Родной дом", "music": "town", "enc": "", "bg": "route", "cam": HOME}
	if CAVE.has_point(p):
		return {"name": "Солигорские копи", "music": "dungeon", "enc": "cave", "bg": "cave", "cam": CAVE}
	for i in ROOMS.size():
		if ROOMS[i].has_point(p):
			return {"name": "Гольшанский замок · этаж %d" % (i + 1), "music": "dungeon", "enc": "tower", "bg": "tower", "cam": ROOMS[i]}
	var out := Rect2i(0, 0, MW, 40)
	if p.x >= 96:
		if p.y >= 17:
			if p.x >= 128:
				return {"name": "Руины Крево", "music": "dungeon", "enc": "ruins", "bg": "tower", "cam": out}
			return {"name": "Браславские гряды", "music": "forest", "enc": "ash2", "bg": "lair", "cam": out}
		if p.x >= 136:
			return {"name": "Дудутки", "music": "town2", "enc": "", "bg": "route", "cam": out}
		if p.x >= 128:
			return {"name": "Святая гора", "music": "route", "enc": "snow", "bg": "cave", "cam": out}
		if p.x >= 108:
			return {"name": "Лынтупы", "music": "town", "enc": "", "bg": "route", "cam": out}
		return {"name": "Нарочанский край", "music": "route", "enc": "ash1", "bg": "lair", "cam": out}
	if p.y >= 32 and p.x >= 44 and p.x < 56:
		return {"name": "Ольманские болота", "music": "forest", "enc": "forest", "bg": "lair", "cam": out}
	if p.y >= 17:
		return {"name": "Беловежская пуща", "music": "forest", "enc": "forest", "bg": "forest", "cam": out}
	if p.x >= 56:
		return {"name": "Гольшаны", "music": "town2", "enc": "", "bg": "route", "cam": out}
	if p.x >= 25:
		return {"name": "Поозерье", "music": "route", "enc": "route", "bg": "route", "cam": out}
	# камера может заглянуть на 2 ряда леса выше края — двор над домом не прячется под панелями
	return {"name": "Вязынка", "music": "town", "enc": "", "bg": "route", "cam": Rect2i(0, -2, MW, 42)}


func zone_of(p: Vector2i) -> String:
	return region(p)["name"]


func zone_music(_z: String) -> String:
	return region(ptile)["music"]


# =====================================================================
# NPC
func mk_npc(id: String, pos: Vector2i, col: Dictionary, talk: Callable, wander := false, dir := "down") -> Dictionary:
	if not (map[pos.y][pos.x] in WALK):
		map[pos.y][pos.x] = "g" if pos.y >= 17 and pos.y < 40 else "."
	return {"id": id, "pos": pos, "home": pos, "dir": dir, "moving": false, "prog": 0.0, "target": pos,
		"col": col, "talk": talk, "wander": wander, "timer": randf_range(1, 3)}


func set_npcs() -> void:
	npcs = [
		mk_npc("elder", Vector2i(16, 5), {"shirt": Color("#6a58b0"), "pants": Color("#4a3a70"), "style": "elder"}, talk_elder),
		mk_npc("healer", Vector2i(17, 12), {"hair": Color("#e8a040"), "shirt": Color("#f0f0f0"), "pants": Color("#d05878"), "style": "long"}, talk_healer),
		mk_npc("merchant", Vector2i(8, 12), {"hair": Color("#3a2a20"), "shirt": Color("#f0e6c8"), "pants": Color("#3868a8"), "style": "cap", "cap": Color("#3868a8")}, talk_merchant),
		mk_npc("kid", Vector2i(19, 9), {"hair": Color("#c05030"), "shirt": Color("#f0c040"), "pants": Color("#4a6ab0")}, talk_kid, true),
		mk_npc("woman", Vector2i(7, 8), {"hair": Color("#2a2030"), "shirt": Color("#4aa070"), "pants": Color("#6a4a3a"), "style": "long"}, talk_woman, true),
		mk_npc("traveler", Vector2i(30, 6), {"hair": Color("#5a4030"), "shirt": Color("#7a8a40"), "pants": Color("#5a4a30"), "style": "hood", "cap": Color("#6a7a38")}, talk_traveler, true),
		mk_npc("fisher", Vector2i(48, 12), {"hair": Color("#888888"), "shirt": Color("#3a7ab0"), "pants": Color("#4a4a4a"), "style": "cap", "cap": Color("#e0d040")}, talk_fisher, false, "right"),
		mk_npc("hermit", Vector2i(38, 23), {"shirt": Color("#5a4a30"), "pants": Color("#3a3020"), "style": "elder"}, talk_hermit),
		mk_npc("mayor", Vector2i(64, 6), {"hair": Color("#d0d0d0"), "shirt": Color("#3a4a8a"), "pants": Color("#2a2a40"), "style": "short"}, talk_mayor),
		mk_npc("smith", Vector2i(73, 5), {"hair": Color("#2a1a10"), "shirt": Color("#8a5a3a"), "pants": Color("#3a3030")}, talk_smith),
		mk_npc("alchemist", Vector2i(81, 6), {"shirt": Color("#3a9a8a"), "pants": Color("#2a4a4a"), "style": "hood", "cap": Color("#2a7a6a")}, talk_alchemist),
		mk_npc("merchant2", Vector2i(65, 12), {"hair": Color("#6a3a20"), "shirt": Color("#e0d0a0"), "pants": Color("#4a7a3a"), "style": "cap", "cap": Color("#4a7a3a")}, talk_merchant2),
		mk_npc("healer2", Vector2i(73, 12), {"hair": Color("#f0e0a0"), "shirt": Color("#f0f0f0"), "pants": Color("#8a58c0"), "style": "long"}, talk_healer),
		mk_npc("cook", Vector2i(84, 9), {"hair": Color("#3a2a20"), "shirt": Color("#f8f8f8"), "pants": Color("#5a5a6a"), "style": "cap", "cap": Color("#ffffff")}, talk_cook, true),
		mk_npc("mage", Vector2i(21, 11), {"shirt": Color("#5a3a9a"), "pants": Color("#3a2a6a"), "style": "hood", "cap": Color("#4a2a8a")}, talk_mage),
		mk_npc("mage2", Vector2i(92, 9), {"shirt": Color("#3a5a9a"), "pants": Color("#2a3a6a"), "style": "hood", "cap": Color("#2a4a8a")}, talk_mage),
		mk_npc("miner", Vector2i(90, 5), {"hair": Color("#4a3a2a"), "shirt": Color("#a07a3a"), "pants": Color("#4a4030"), "style": "cap", "cap": Color("#e0b030")}, talk_miner),
	]
	if not flags.has("cat_found"):
		npcs.append(mk_npc("cat", Vector2i(53, 3), {"mon": "fox", "art": "fox", "color": "#a8a0b0", "size": 18}, talk_cat, true))
	if not flags.has("cgolem"):
		npcs.append(mk_npc("cgolem", CAVE.position + Vector2i(26, 8), {"mon": "cgolem", "size": 32}, talk_cgolem))
	if not flags.has("sguard"):
		npcs.append(mk_npc("sguard", ROOMS[2].position + Vector2i(10, 3), {"mon": "sguard", "size": 32}, talk_sguard))
	if not boss_defeated:
		npcs.append(mk_npc("boss", Vector2i(52, 34), {"mon": "boss", "size": 32}, talk_boss))
	if not east_open():
		npcs.append(mk_npc("gate", Vector2i(95, 7), {"hair": Color("#3a3a3a"), "shirt": Color("#7a7a8a"), "pants": Color("#3a3a48"), "style": "helm", "cap": Color("#9a9aa8")}, talk_gate, false, "left"))
	npcs += [
		mk_npc("merchant3", Vector2i(114, 5), {"hair": Color("#5a3a20"), "shirt": Color("#c8b890"), "pants": Color("#6a4a7a"), "style": "long"}, talk_merchant3),
		mk_npc("healer3", Vector2i(122, 5), {"hair": Color("#d8c8a0"), "shirt": Color("#f0f0f0"), "pants": Color("#8a58c0"), "style": "long"}, talk_healer),
		mk_npc("mage3", Vector2i(125, 6), {"shirt": Color("#9a3a3a"), "pants": Color("#5a2a2a"), "style": "hood", "cap": Color("#8a2a2a")}, talk_mage),
		mk_npc("headman", Vector2i(114, 12), {"hair": Color("#b0b0b0"), "shirt": Color("#7a5a3a"), "pants": Color("#3a3028"), "style": "elder"}, talk_headman),
		mk_npc("hunter", Vector2i(124, 12), {"hair": Color("#a04a20"), "shirt": Color("#5a6a3a"), "pants": Color("#4a3a2a"), "style": "long"}, talk_hunter, true),
		mk_npc("merchant4", Vector2i(142, 5), {"hair": Color("#2a2a2a"), "shirt": Color("#e0e8f0"), "pants": Color("#3a5a8a"), "style": "cap", "cap": Color("#3a5a8a")}, talk_merchant4),
		mk_npc("healer4", Vector2i(150, 5), {"hair": Color("#f0f0f0"), "shirt": Color("#f0f0f0"), "pants": Color("#5a8ac0"), "style": "long"}, talk_healer),
		mk_npc("smith2", Vector2i(152, 6), {"hair": Color("#1a1a1a"), "shirt": Color("#6a4a3a"), "pants": Color("#2a2a2a")}, talk_smith2),
		mk_npc("commander", Vector2i(144, 12), {"hair": Color("#4a3a2a"), "shirt": Color("#8a8a9a"), "pants": Color("#3a3a48"), "style": "helm", "cap": Color("#b0b0c0")}, talk_commander),
		mk_npc("mage4", Vector2i(155, 12), {"shirt": Color("#3a8a9a"), "pants": Color("#2a4a5a"), "style": "hood", "cap": Color("#2a7a8a")}, talk_mage),
	]
	if not flags.has("ashlord"):
		npcs.append(mk_npc("ashlord", Vector2i(150, 35), {"mon": "ashlord", "size": 32}, talk_ashlord))
	for id in D.AMBIENT_NPCS:
		var resident: Array = D.AMBIENT_NPCS[id]
		npcs.append(mk_npc(id, resident[0], {}, func(): say("%s: %s" % [D.NPC_NAMES[id], resident[1]])))
	for pid in PEDDLERS:
		if PEDDLERS[pid]["east"] and not east_open():
			continue
		var pd: Dictionary = PEDDLERS[pid]
		var leg: int = randi() % (pd["route"] as Array).size()
		var st0 := snap_walk(pd["route"][leg])
		var nn := mk_npc(pid, st0, pd["col"], func(): talk_peddler(pid))
		nn["leg"] = leg
		nn["dirn"] = 1
		nn["path"] = []
		nn["wait"] = randf_range(10, 30)
		nn["stock"] = roll_stock()
		nn["route"] = true
		npcs.append(nn)
	compute_keys()


func npc_at(p: Vector2i) -> Variant:
	for n in npcs:
		if n["pos"] == p or (n["moving"] and n["target"] == p):
			return n
	return null


func passable(p: Vector2i) -> bool:
	return tile_at(p) in WALK and npc_at(p) == null


func npc_px(n: Dictionary) -> Vector2:
	var base := Vector2(n["pos"] * 16)
	if n["moving"]:
		base += Vector2(VEC[n["dir"]]) * n["prog"]
	return base


func update_npcs(delta: float) -> void:
	for n in npcs:
		if n["moving"]:
			n["prog"] += delta * 36.0
			if n["prog"] >= 16.0:
				n["moving"] = false
				n["prog"] = 0.0
				n["pos"] = n["target"]
			continue
		if n.has("route"):
			peddler_tick(n, delta)
			continue
		if not n["wander"] or dlg_active:
			continue
		n["timer"] -= delta
		if n["timer"] > 0:
			continue
		n["timer"] = randf_range(1.5, 4.0)
		var d: String = VEC.keys().pick_random()
		n["dir"] = d
		var nt: Vector2i = n["pos"] + VEC[d]
		if nt.distance_to(n["home"]) <= 3 and passable(nt) and nt != ptile and not (moving and nt == target):
			n["target"] = nt
			n["moving"] = true



func portrait_tex(expr: String) -> Texture2D:
	return painted.portrait(expr)

func stat(k: String) -> int:
	return int(st[k]) + gsum(k)


func max_hp() -> int:
	return int((20 + stat("str") * 4 + lvl * 5 + gsum("hp")) * (1.2 if fed and rested > 0 else 1.0))


func max_mp() -> int:
	return 4 + stat("int") * 3 + lvl + gsum("mp")


func pet() -> Dictionary:
	return pets[pet_i] if pet_i >= 0 and pet_i < pets.size() else {}


func pet_lv(p: Dictionary) -> int:
	return 1 + mini(4, int(p["xp"]) / 6)


func pet_bonus(k: String) -> float:
	var p := pet()
	if p.is_empty():
		return 0.0
	return D.PETS[p["sp"]].get(k, 0.0) * (1.0 + 0.15 * (pet_lv(p) - 1))


func resonance(el: String) -> float:
	var p := pet()
	return 1.25 if not p.is_empty() and el != "none" and p["el"] == el else 1.0


func atk() -> int:
	var base := stat("agi") if is_ranged() else stat("str")
	return int((base * 2 + gsum("atk")) * (1.0 + pet_bonus("atk")) * might_mult())


func is_ranged() -> bool:
	var w: Dictionary = equip.get("weapon", {})
	return not w.is_empty() and D.BASES.get(w.get("base", ""), {}).get("ranged", false)


func might_mult() -> float:
	return (1.0 + float(hst.get("mighta", 0)) / 100.0 if hst.has("might") else 1.0) * (1.1 if rested > 0 else 1.0)


func defense() -> int:
	return gsum("def") + int(lvl * 0.8) + stat("str") / 3 + int(pet_bonus("def"))


func matk() -> int:
	return int((stat("int") * 2 + lvl) * (1.0 + pet_bonus("mag")) * might_mult())


func speed() -> int:
	return stat("agi") - (3 if hst.has("slow") else 0)


func crit() -> float:
	return 0.04 + stat("agi") * 0.01 + pet_bonus("crit") + gsum("crit") / 100.0


func dodge() -> float:
	return 0.03 + stat("agi") * 0.01


func xp_next() -> int:
	return 8 + int(12 * pow(lvl, 1.55))


func add_item(id: String, n := 1) -> bool:
	if D.ITEMS[id].has("slot"):
		for i in n:
			gear.append(gear_from_id(id))
		return true
	inv[id] = inv.get(id, 0) + n
	return true


func remove_item(id: String) -> void:
	inv[id] = inv.get(id, 0) - 1
	if inv[id] <= 0:
		inv.erase(id)


func set_stat_point(k: String) -> void:
	if statp <= 0:
		return
	var oh := max_hp()
	var om := max_mp()
	st[k] += 1
	statp -= 1
	hp += max_hp() - oh
	mp += max_mp() - om
	music.play_sfx("select")


func equip_item(id: String) -> void:
	for i in gear.size():
		if gear[i].get("src", "") == id:
			equip_gear(i)
			return


func can_learn(id: String) -> bool:
	var s: Dictionary = D.SPELLS[id]
	return not (id in spells) and sp >= s["sp"] and stat("int") >= s["int"] and (not s.has("need") or s["need"] in spells) and (s.get("basic", false) or s.get("school", "") in schools)


func learn(id: String) -> void:
	if D.SPELLS[id].get("adv", false) and not mage_adv:
		show_toast("Этому учат только маги востока (Лынтупы, Дудутки)")
		return
	if can_learn(id):
		sp -= D.SPELLS[id]["sp"]
		spells.append(id)
		music.play_sfx("levelup")
		show_toast("Изучено: " + D.SPELLS[id]["name"])


# ---------- восток ----------


func key_dir(k: int) -> String:
	for d in DIRKEYS:
		if k in DIRKEYS[d]:
			return d
	return ""


func held_dir() -> String:
	if auto:
		return auto_dir
	var directions := ["up", "down", "left", "right"]
	if preferred_direction != "":
		directions.erase(preferred_direction)
		directions.push_front(preferred_direction)
	for d in directions:
		for k in DIRKEYS[d]:
			if Input.is_physical_key_pressed(k):
				click_path.clear()
				click_talk = NONE_T
				return d
	while not click_path.is_empty() and click_path[0] == ptile:
		click_path.pop_front()
	if click_path.is_empty():
		if click_talk != NONE_T:
			var dv := click_talk - ptile
			click_talk = NONE_T
			if absi(dv.x) + absi(dv.y) == 1:
				face = dir_of(dv)
				interact()
		return ""
	var nx: Vector2i = click_path[0]
	var d2 := dir_of(nx - ptile)
	if d2 == "" or not (passable(nx) or warps.has(nx)):
		click_path.clear()
		return ""
	return d2


func _unhandled_input(ev: InputEvent) -> void:
	if not cine.is_empty():
		var press: bool = (ev is InputEventKey and ev.pressed and not ev.echo) or (ev is InputEventMouseButton and ev.pressed)
		if press and t - float(cine["t0"]) > 0.3:
			end_cine("big")
		return
	if ev is InputEventMouseButton and ev.pressed:
		handle_mouse(ev)
		return
	if not (ev is InputEventKey and ev.pressed):
		return
	var k: int = ev.physical_keycode
	last_key = k
	var dir := key_dir(k)
	if not ev.echo and dir != "" and state == WORLD and not menu_open:
		preferred_direction = dir
	if state == TITLE and naming:
		name_key(ev, k)
		return
	if ev.echo and dir == "":
		return
	var ok := k in [KEY_Z, KEY_ENTER, KEY_SPACE, KEY_KP_ENTER]
	var back := k in [KEY_X, KEY_ESCAPE, KEY_BACKSPACE]
	if k == KEY_F11:
		var fs := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if fs else DisplayServer.WINDOW_MODE_FULLSCREEN)
		save_settings()
		return
	if k == KEY_M:
		music.toggle_music()
		show_toast("Музыка: " + ("выкл" if music.music_volume == 0.0 else "вкл"))
		save_settings()
		return
	match state:
		TITLE:
			var n := 2 if has_save else 1
			if dir == "up" or dir == "down":
				title_sel = (title_sel + 1) % n
				music.play_sfx("cursor")
			elif ok:
				music.play_sfx("select")
				if title_sel == 1:
					load_game()
					start_game(true)
				else:
					begin_naming()
		WORLD:
			if dlg_active:
				if ok or back:
					dlg_advance()
			elif not choice.is_empty():
				choice_input(dir, ok)
			elif not fishing.is_empty():
				if ok or back:
					fish_input()
			elif craft_open != "":
				craft_input(dir, ok, back)
			elif shop_open:
				shop_input(dir, ok, back)
			elif menu_open:
				menu_input(dir, ok, back)
			elif ok and not moving:
				interact()
			elif k in [KEY_ESCAPE, KEY_TAB, KEY_C, KEY_I, KEY_B]:
				menu_open = true
				menu_sel = 0
				if k == KEY_C:
					menu_tab = 0
				elif k == KEY_I or k == KEY_B:
					menu_tab = 1
			elif k == KEY_N:
				show_minimap = not show_minimap
				show_toast("Миникарта: " + ("вкл" if show_minimap else "выкл"))
				music.play_sfx("select")
				save_settings()
			elif k == KEY_P:
				time_mode = (time_mode + 1) % 5
				show_toast("Время: " + ["по часам", "утро", "день", "вечер", "ночь"][time_mode])
				save_settings()
		BATTLE:
			if dlg_active:
				if ok or back:
					dlg_advance()
			elif bmenu != "":
				battle_input(dir, ok, back)


func show_toast(s: String) -> void:
	toast = s
	toast_achievement = ""
	toast_t = t


# =====================================================================
# ДИАЛОГИ
func wrap_text(text: String, width: float, size: int) -> Array:
	var lines := []
	for para in text.split("\n"):
		var line := ""
		for w in para.split(" ", false):
			var cand := w if line == "" else line + " " + w
			if font.get_string_size(cand, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > width and line != "":
				lines.append(line)
				line = w
			else:
				line = cand
		lines.append(line)
	return lines


func say(pages, done := Callable()) -> void:
	if pages is String:
		pages = [pages]
	dlg_pages = []
	dlg_names = []
	dlg_heads = []
	var who := ""
	var head: Variant = null
	for pg0 in pages:
		var pg: String = personalize(String(pg0))
		var sp := speaker_of(pg)
		if sp != "":
			who = sp
			head = speaker_head(sp)
			pg = String(pg).substr(sp.length() + 2)
		var lines := wrap_text(pg, 292, 9)
		for i in range(0, lines.size(), 3):
			dlg_pages.append(lines.slice(i, i + 3))
			dlg_names.append(who)
			dlg_heads.append(head)
	dlg_i = 0
	dlg_chars = 0.0
	dlg_done = done
	dlg_active = true


func personalize(s2: String) -> String:
	s2 = s2.replace("{name}", hero_name)
	s2 = putnik_rx.sub(s2, hero_name, true)
	return geroy_rx.sub(s2, hero_name, true)


func speaker_of(pg: String) -> String:
	var k := pg.find(": ")
	if k < 2 or k > 24:
		return ""
	var nm := pg.substr(0, k)
	if nm in D.NPC_NAMES.values() or nm in ["Голос", "Мара", "Цмок", "Мама", "Сосед"]:
		return nm
	return ""


func speaker_head(nm: String) -> Variant:
	var best: Variant = null
	var bd := 1e9
	for n in npcs:
		if n["col"].has("mon") or D.NPC_NAMES.get(n["id"], "") != nm:
			continue
		var d := Vector2(n["pos"]).distance_squared_to(Vector2(ptile))
		if d < bd:
			bd = d
			best = n
	if best == null:
		return null
	return painted.npc(best["id"])


func name_plate(x: float, y: float, nm: String, head: Variant) -> void:
	var w := font.get_string_size(nm, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x + 12 + (15 if head != null else 0)
	var r := Rect2(x, y, w, 14)
	draw_rect(r.grow(1), INK)
	draw_rect(r, Color("#3a3050"))
	draw_rect(Rect2(x, y, w, 1), Color("#6a5a88"))
	var tx0 := x + 6
	if head != null:
		draw_rect(Rect2(x + 2, y + 1, 12, 12), Color("#e8dcc4"))
		draw_texture_rect_region(head, Rect2(x + 2, y + 1, 12, 12), Rect2(60, 5, 136, 136))
		tx0 += 14
	txt(Vector2(tx0, y + 10), nm, 8, Color("#ffe8a0"))


func page_len() -> int:
	var n := 0
	for l in dlg_pages[dlg_i]:
		n += l.length()
	return n


func dlg_full() -> bool:
	return dlg_chars >= page_len()


func dlg_advance() -> void:
	if not dlg_active:
		return
	if not dlg_full():
		dlg_chars = 99999.0
		return
	music.play_sfx("cursor")
	dlg_i += 1
	dlg_chars = 0.0
	if dlg_i >= dlg_pages.size():
		dlg_active = false
		var d := dlg_done
		dlg_done = Callable()
		if d.is_valid():
			d.call()


# =====================================================================
# МИР
func start_game(loaded: bool) -> void:
	state = WORLD
	zone = zone_of(ptile)
	cam = cam_target()
	music.play(zone_music(zone))
	if loaded:
		show_banner(zone)
	else:
		say(["В последнем письме Мила звала тебя в Вязынку. Она снимала комнату у старого моста и записывала сказки, которые рассказывали по вечерам.",
			"Вы собирались жить здесь вместе. Когда ты приехал, в комнате лежали её дорожная сумка и листы с записями. Кровать не тронута. Никто не видел Милу с той ночи, когда с юга поднялся туман.",
			"Старейшина ждёт тебя у площади.\nZ — говорить, Shift — бег, Esc — меню."])


func _process(delta: float) -> void:
	t += delta
	cine_tick()
	if not cine.is_empty():
		queue_redraw()
		return
	update_juice()
	if menu_open and not menu_was:
		menu_t = t
	menu_was = menu_open
	if dlg_active and not dlg_full():
		dlg_chars += delta * 55.0
		if not auto and int(dlg_chars / 3.0) != blip_n:
			blip_n = int(dlg_chars / 3.0)
			music.play_sfx("blip")
	if auto:
		auto_step(delta)
	update_particles(delta)
	match state:
		WORLD:
			if t > ach_t:
				ach_t = t + 0.5
				check_ach()
			if not ach_queue.is_empty() and t - toast_t > 2.1 and not menu_open and not shop_open and craft_open == "" and choice.is_empty() and not dlg_active and cine_s.is_empty():
				ach_announce(str(ach_queue.pop_front()))
			if not fishing.is_empty() and t > fishing["bite"] + 0.75 and not dlg_active:
				fishing = {}
				say("Сорвалась…")
			if t > grow_t:
				if grow_t > 0.0:
					grow_step(false)
				grow_t = t + 240.0
			if not dlg_active and choice.is_empty() and not menu_open and not shop_open and craft_open == "" and fishing.is_empty():
				update_walk(delta)
			walk_blend = move_toward(walk_blend, 1.0 if moving and not jumping else 0.0, delta * 11.0)
			update_npcs(delta)
			cam = cam.lerp(cam_target(), 1.0 - exp(-delta * 10.0))
		TRANS:
			trans_t += delta
		BATTLE:
			intro_t += delta
			hp_shown = move_toward(hp_shown, hp, delta * maxf(20.0, absf(hp - hp_shown) * 4.0))
			hp_ghost = hp_shown if hp_ghost < hp_shown else move_toward(hp_ghost, hp_shown, delta * maxf(4.0, (hp_ghost - hp_shown) * 1.2) * (0.0 if t - shake_t < 0.45 else 1.0))
			if not enemy.is_empty():
				ehp_shown = move_toward(ehp_shown, enemy["hp"], delta * maxf(20.0, absf(enemy["hp"] - ehp_shown) * 4.0))
				ehp_ghost = ehp_shown if ehp_ghost < ehp_shown else move_toward(ehp_ghost, ehp_shown, delta * maxf(4.0, (ehp_ghost - ehp_shown) * 1.2) * (0.0 if t - blink_t < 0.45 else 1.0))
				if enemy["shiny"] and not enemy_gone and randf() < delta * 6.0:
					spawn(Vector2(232 + randf_range(-26, 26), 70 + randf_range(-26, 26)), 1, Color("#fff6a0"), 10.0, 0.6, -10.0, 1.0, false)
	queue_redraw()
	magic_animation.update(t, state == BATTLE)
	vfxs = vfxs.filter(func(v): return t - float(v["t"]) < float(v["d"]))
	if state != BATTLE and not vfxs.is_empty():
		vfxs.clear()
	fxlight.queue_redraw()


func cam_target() -> Vector2:
	var tgt := player_px() + Vector2(8, 8) - Vector2(VW / 2.0, VH / 2.0)
	var rc: Rect2i = region(ptile)["cam"]
	var lo := Vector2(rc.position * 16)
	var hi := Vector2(rc.end * 16) - Vector2(VW, VH)
	var x := clampf(tgt.x, lo.x, hi.x) if hi.x >= lo.x else (lo.x + hi.x) / 2.0
	var y := clampf(tgt.y, lo.y, hi.y) if hi.y >= lo.y else (lo.y + hi.y) / 2.0
	return Vector2(x, y)


func player_px() -> Vector2:
	var base := Vector2(ptile * 16)
	if moving:
		base += Vector2(VEC[face]) * prog
	return base


func update_walk(delta: float) -> void:
	var running := Input.is_physical_key_pressed(KEY_SHIFT)
	var remaining := delta * (150.0 if auto else (108.0 if running else 68.0))
	while remaining > 0.0:
		if not moving and not begin_walk():
			return
		var distance := 32.0 if jumping else 16.0
		var travel := minf(remaining, distance - prog)
		prog += travel
		remaining -= travel
		if not jumping:
			walk_distance = fposmod(walk_distance + travel, 24.0)
		if prog < distance:
			return
		if jumping:
			spawn(Vector2(target * 16) + Vector2(8, 15), 6, Color(0.85, 0.8, 0.6, 0.8), 25.0, 0.35, 20.0)
		moving = false
		jumping = false
		prog = 0.0
		ptile = target
		on_step()
		if state != WORLD or dlg_active or not choice.is_empty():
			return


func begin_walk() -> bool:
	var d := held_dir()
	if d == "":
		return false
	face = d
	var next: Vector2i = ptile + VEC[d]
	if next == PLOT_GATE and tile_at(next) == "m":
		say("Калитка во двор над домом заперта. Двор с грядками дают мастерам — поговори со Старейшиной о пути мастера.")
		return false
	if warps.has(next):
		if next == TOWER_DOOR and not flags.has("mayor"):
			say("Ворота замка заперты. Ключ, говорят, хранится у старосты Гольшан.")
			return false
		do_warp(warps[next])
		return false
	if tile_at(next) == "L":
		if d != "down" or not passable(next + VEC["down"]):
			return false
		next += VEC["down"]
		jumping = true
		music.play_sfx("jump")
	elif not passable(next):
		return false
	target = next
	prog = 0.0
	moving = true
	return true


func on_step() -> void:
	collect_folklore_book(ptile)
	steps_since += 1
	stats["steps"] = stats.get("steps", 0) + 1
	var z := zone_of(ptile)
	known["zone:" + z.split(" ·")[0]] = true
	if z != zone:
		zone = z
		show_banner(z)
		music.play(zone_music(z))
	if nodes.has(ptile) and int(nodes[ptile]["cd"]) <= 0:
		gather(ptile)
	var ch := tile_at(ptile)
	if ch in [",", ";", "q", "v"]:
		spawn(Vector2(ptile * 16) + Vector2(8, 12), 4, {",": Color("#7ac85a"), ";": Color("#4a9a60"), "q": Color("#9a8878"), "v": Color("#f0f4ff")}[ch], 30.0, 0.45, 80.0)
		if steps_since > 3 and randf() < 0.1:
			encounter()
	elif (ch == "c" or ch == "k") and steps_since > 6 and randf() < 0.06:
		encounter()


func do_warp(w: Array) -> void:
	ptile = w[0]
	face = w[1]
	moving = false
	jumping = false
	prog = 0.0
	walk_blend = 0.0
	fade_t = t
	steps_since = 0
	cam = cam_target()
	zone = zone_of(ptile)
	show_banner(zone)
	music.play(zone_music(zone))
	music.play_sfx("jump")


func open_chest(p: Vector2i) -> void:
	var key := "chest_%d_%d" % [p.x, p.y]
	if flags.has(key):
		say("Сундук пуст.")
		return
	flags[key] = true
	stats["chests"] = stats.get("chests", 0) + 1
	var parts: PackedStringArray = String(chests[p]).split(":")
	var n := int(parts[1]) if parts.size() > 1 else 1
	add_item(parts[0], n)
	music.play_sfx("coin")
	say("В сундуке: %s%s!" % [D.ITEMS[parts[0]]["name"], (" ×%d" % n) if n > 1 else ""])


func start_fishing(p: Vector2i) -> void:
	fishing = {"pos": p, "bite": t + randf_range(1.5, 3.5), "start": t}
	music.play_sfx("select")


func fish_input() -> void:
	var dt: float = t - fishing["bite"]
	fishing = {}
	if dt < 0:
		say("Ты дёрнул слишком рано — рыба не клевала.")
	elif dt > 0.75:
		say("Сорвалась…")
	else:
		catch_fish()


func catch_fish() -> void:
	var r := randf()
	var id := "goldfish" if r < 0.06 else ("eel" if r < 0.2 else ("trout" if r < 0.5 else "carp"))
	add_item(id)
	stats["fish"] = stats.get("fish", 0) + 1
	if id == "goldfish":
		stats["goldfish"] = stats.get("goldfish", 0) + 1
	music.play_sfx("coin")
	say("Поймано: %s!" % D.ITEMS[id]["name"])


func show_banner(s: String) -> void:
	banner = s
	banner_t = t


func interact() -> void:
	var tt: Vector2i = ptile + VEC[face]
	if collect_folklore_book(tt):
		return
	if nodes.has(tt) and int(nodes[tt]["cd"]) <= 0 and npc_at(tt) == null:
		gather(tt)
		return
	var n: Variant = npc_at(tt)
	if n != null:
		if not n["col"].has("mon") and n["id"] != "fisher":
			n["dir"] = OPP[face]
		talk_npc(n)
		return
	match tile_at(tt):
		"X":
			open_chest(tt)
		"S":
			if tt.x == 97:
				say("← Гольшаны   ВОСТОК: Нарочанский край · Лынтупы · Святая гора · Дудутки
На юге — Браславские гряды и Руины Крево. Ур. 14–45!")
			elif tt.x == 58:
				say("← Поозерье    ГОЛЬШАНЫ\nКузница · Алхимик · Лавка · Гольшанский замок (на юго-востоке)")
			elif tt == BRIDGE_LANTERN:
				if q(BRIDGE_LANTERN_ID) > 0:
					check_bridge_lantern()
					return
				say("← Вязынка   Поозерье →\nЗа мостом — луга. Дальше на юг — Беловежская пуща.")
			else:
				say("ВНИМАНИЕ: Беловежская пуща. Монстры здесь куда опаснее!\nСовет: подбирай магию под стихию врага.")
		"h":
			var hs := house_at(tt)
			if hs.is_empty():
				return
			if tt == Vector2i(hs["x"] + 2, hs["y"] + 2):
				say({"home": "Твой дом.", "elder": "Дом старейшины. Он ждёт снаружи.",
					"shop": "Лавка закрыта — торговец стоит у входа.", "healer": "Дом целительницы. Она снаружи.",
					"mayor": "Дом старосты.", "town": "", "forge": "Кузница. Внутри жарко, кузнец стоит рядом.",
					"alchemy": "Лаборатория алхимика. Пахнет травами.", "tower": "Гольшанский замок."}.get(hs["kind"], ""))
		"b":
			sleep_home()
		"z":
			open_home_shop("stash")
		"j":
			open_home_shop("home")
		"M":
			open_home_shop("home")
			shop_mode = 1
		"V":
			if beacons_lit() == 4 and not flags.has("dawn"):
				ask("Все четыре огня горят. Создать на верстаке Сердце рассвета?", [["Создать Сердце рассвета", 0, func(): ask_project("dawn")], ["Просто покрафтить", 0, func(): open_bench()], ["Позже.", 0, Callable()]])
				return
			open_bench()
		"K":
			say("Печь натоплена, пахнет хлебом. Перед сном ждёт сытный ужин: +20% здоровья, пока длится бодрость.")
		"G":
			harvest()
		"R":
			bed_at(tt)
		"J":
			collect_hive()
		"A":
			collect_coop()
		"H":
			for v in BOARDS:
				if BOARDS[v] == tt:
					open_board(v)
		"l":
			for v in BEACON_POS:
				if BEACON_POS[v] == tt:
					if beacon_lit(v):
						say("%s горит ровно и тепло. Туман сюда не сунется." % D.BEACONS[v]["name"])
					else:
						ask_project("beacon", v)
		"Q":
			var nk := 0
			for k in kills:
				if String(k).begins_with("k_") and int(kills[k]) > 0:
					nk += 1
			say("Трофейная стена. Здесь висят трофеи %d видов чудищ из %d." % [nk, D.SPECIES.size()] + ("\nПобеждена Мара!" if boss_defeated else "") + ("\nПобеждён Цмок!" if flags.has("ashlord") else ""))
		"N":
			say("За окном — родная Вязынка. Тихо, пахнет яблоками.")
		"~":
			if inv.has("rod"):
				start_fishing(tt)
			else:
				say("Вода прозрачная и холодная. Тут бы порыбачить…")
		"C":
			say("Пещера пуста. Туман ушёл навсегда." if boss_defeated else "Из пещеры веет ледяным холодом…")


func open_bench() -> void:
	menu_open = true
	menu_tab = CRAFT_TAB
	menu_sel = 0
	wb_book = false
	show_toast("Верстак: +15% к шансу крафта")


func interact_label() -> String:
	var tt: Vector2i = ptile + VEC[face]
	if folklore_books.has(tt):
		return "Подобрать книгу"
	if nodes.has(tt) and int(nodes[tt]["cd"]) <= 0 and npc_at(tt) == null:
		return "Собрать"
	var n: Variant = npc_at(tt)
	if n != null:
		return "Сразиться" if n["col"].has("mon") else "Говорить"
	match tile_at(tt):
		"X":
			return "Открыть"
		"S":
			return "Осмотреть фонарь" if tt == BRIDGE_LANTERN and q(BRIDGE_LANTERN_ID) > 0 else "Читать"
		"b":
			return "Спать"
		"z":
			return "Сундук"
		"j":
			return "Хозяйство"
		"M":
			return "Улучшения"
		"V":
			return "Верстак"
		"K":
			return "Печь"
		"G":
			return "Огород"
		"R":
			var b: Dictionary = beds.get(tt, {})
			return "Посадить" if b.is_empty() else ("Собрать" if int(b["stage"]) >= 2 else "Грядка")
		"J":
			return "Улей"
		"A":
			return "Курятник"
		"H":
			return "Заказы"
		"l":
			return "Огонь"
		"Q":
			return "Трофеи"
		"N":
			return "Окно"
		"~":
			return "Рыбачить" if inv.has("rod") else "Осмотреть"
		"C":
			return "Осмотреть"
		"h":
			var hs := house_at(tt)
			if not hs.is_empty() and tt == Vector2i(hs["x"] + 2, hs["y"] + 2) and hs["kind"] != "town":
				return "Дверь"
	return ""


func banner_sub() -> Array:
	var rg: Dictionary = region(ptile)
	if rg["name"] != banner:
		return ["", INK]
	var e: String = rg["enc"]
	if e == "" or not D.ZONES.has(e):
		return ["~ безопасно ~", Color("#3a8a40")]
	var lv: Array = D.ZONES[e]["lv"]
	var col := Color("#6a6078")
	var tip := ""
	if int(lv[0]) > lvl + 2:
		col = Color("#c03030")
		tip = " · опасно!"
	elif int(lv[1]) < lvl - 3:
		col = Color("#3a8a40")
		tip = " · легко"
	return ["ур. %d–%d%s" % [int(lv[0]), int(lv[1]), tip], col]


func draw_prompt(c0: Vector2) -> void:
	if moving or dlg_active or not choice.is_empty() or menu_open or shop_open or craft_open != "" or not fishing.is_empty() or auto:
		return
	var lb := interact_label()
	if lb == "":
		return
	var w := font.get_string_size(lb, HORIZONTAL_ALIGNMENT_LEFT, -1, 7).x + 17
	var pp := player_px() - c0 + Vector2(VEC[face]) * 16.0 + Vector2(8, -14 + roundf(sin(t * 4.0)))
	var r := Rect2(roundf(clampf(pp.x - w / 2, 2, VW - w - 2)), roundf(pp.y - 10), w, 11)
	draw_rect(r.grow(1), INK)
	draw_rect(r, Color(1, 0.98, 0.92))
	draw_rect(Rect2(r.position + Vector2(1, 1), Vector2(9, 9)), Color("#3a3050"))
	txt(r.position + Vector2(1, 8), "Z", 7, Color("#ffe080"), HORIZONTAL_ALIGNMENT_CENTER, 9)
	txt(r.position + Vector2(13, 8), lb, 7, INK)


# ---------- бродячие торговцы ----------
func snap_walk(p: Vector2i) -> Vector2i:
	if tile_at(p) in WALK and not warps.has(p):
		return p
	for r in range(1, 6):
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				var q := p + Vector2i(dx, dy)
				if tile_at(q) in WALK and not warps.has(q):
					return q
	return p


func walk_path(from: Vector2i, to: Vector2i) -> Array:
	var prev := {from: from}
	var qq: Array = [from]
	var qi := 0
	while qi < qq.size():
		var p: Vector2i = qq[qi]
		qi += 1
		if p == to:
			var path := []
			while p != from:
				path.push_front(p)
				p = prev[p]
			return path
		for d in VEC.values():
			var nb: Vector2i = p + d
			if prev.has(nb) or warps.has(nb) or not (tile_at(nb) in WALK) or HOME.has_point(nb):
				continue
			prev[nb] = p
			qq.append(nb)
	return []


func peddler_tick(n: Dictionary, delta: float) -> void:
	if dlg_active or shop_open or not choice.is_empty() or auto:
		return
	if float(n["wait"]) > 0.0:
		n["wait"] = float(n["wait"]) - delta
		return
	var route: Array = PEDDLERS[n["id"]]["route"]
	if (n["path"] as Array).is_empty():
		var nx := int(n["leg"]) + int(n["dirn"])
		if nx < 0 or nx >= route.size():
			n["dirn"] = -int(n["dirn"])
			nx = int(n["leg"]) + int(n["dirn"])
		n["leg"] = nx
		var goal := snap_walk(route[nx])
		n["path"] = walk_path(n["pos"], goal)
		if (n["path"] as Array).is_empty():
			n["pos"] = goal
			n["wait"] = 20.0
			return
	n["timer"] = float(n["timer"]) - delta
	if float(n["timer"]) > 0.0:
		return
	var nt: Vector2i = n["path"][0]
	var blocked: bool = nt == ptile or (moving and nt == target) or npc_at(nt) != null
	if blocked:
		n["timer"] = 0.7
		n["stuck"] = int(n.get("stuck", 0)) + 1
		if int(n["stuck"]) > 12:
			n["path"] = []
			n["leg"] = int(n["leg"]) - int(n["dirn"])
			n["stuck"] = 0
			n["wait"] = 3.0
		return
	n["stuck"] = 0
	var dv: Vector2i = nt - Vector2i(n["pos"])
	for k in VEC:
		if VEC[k] == dv:
			n["dir"] = k
	n["target"] = nt
	n["moving"] = true
	n["timer"] = 0.0
	(n["path"] as Array).pop_front()
	if (n["path"] as Array).is_empty():
		n["wait"] = randf_range(40, 70)
		if randf() < 0.6:
			n["stock"] = roll_stock()
		var vn: String = D.VILLAGES[village_of(nt)]
		if Vector2(nt).distance_to(Vector2(ptile)) < 24 and state == WORLD:
			show_toast("%s пришёл в %s с товаром!" % [D.NPC_NAMES[n["id"]], vn] if n["id"] == "peddler" else "%s приехала в %s с товаром!" % [D.NPC_NAMES[n["id"]], vn])


func roll_stock() -> Array:
	var pool := PED_POOL.filter(func(id): return D.ITEMS.has(id))
	pool.shuffle()
	var out: Array = []
	for id in pool.slice(0, randi_range(4, 5)):
		out.append({"id": id, "p": int(int(D.ITEMS[id]["price"]) * 1.4)})
	var il := maxi(1, lvl + randi_range(0, 2))
	var g := make_gear(D.BASES.keys().pick_random(), il, 4 if randf() < 0.25 else 3)
	out.append({"g": g, "p": int(g["price"]) * 4})
	# часть комплекта — оооочень редко
	if randf() < 0.05:
		var sid: String = D.SETS.keys().pick_random()
		var base: String = D.SETS[sid]["pieces"].keys().pick_random()
		var sg := make_set_piece(sid, base, il)
		out.append({"g": sg, "p": int(sg["price"]) * 7, "set": true})
	return out


func ped_has_set(n: Dictionary) -> bool:
	return (n.get("stock", []) as Array).any(func(e): return e.has("set"))


func talk_peddler(pid: String) -> void:
	var n: Dictionary = {}
	for x in npcs:
		if x["id"] == pid:
			n = x
	if n.is_empty():
		return
	var nm: String = D.NPC_NAMES[pid]
	var line := "%s: Здравствуй, {name}! Хожу от деревни к деревне — такого товара в лавках не сыщешь." % nm if pid == "peddler" else "%s: Ай, {name}, золотце! С востока везу диковинки, гляди-выбирай." % nm
	if ped_has_set(n):
		line += " А ещё… есть у меня вещица из старинного комплекта. Редкость!"
	say(line, func(): open_peddler(n))


func open_peddler(n: Dictionary) -> void:
	cur_ped = n
	stats["peddler_met"] = stats.get("peddler_met", 0) + 1
	open_home_shop("peddler")


func peddler_selftest() -> void:
	var g0 := gold
	var ok_path := true
	for pid in PEDDLERS:
		var rt: Array = PEDDLERS[pid]["route"]
		for i in rt.size() - 1:
			ok_path = ok_path and not walk_path(snap_walk(rt[i]), snap_walk(rt[i + 1])).is_empty()
	var sets := 0
	for i in 400:
		sets += 1 if roll_stock().any(func(e): return e.has("set")) else 0
	var saved_inv := inv
	var saved_gear := gear
	var saved_peddler := cur_ped
	var saved_stats := stats
	inv = {}
	gear = []
	stats = {}
	gold = 100
	cur_ped = {"stock": [{"id": "potion", "p": 15}]}
	home_shop_pick({"pd": 0})
	var ok_buy: bool = cur_ped["stock"].is_empty() and inv.get("potion", 0) == 1 and gold == 85
	inv = saved_inv
	gear = saved_gear
	cur_ped = saved_peddler
	stats = saved_stats
	gold = g0
	print("PEDDLER selftest: маршруты=%s покупка=%s комплектов=%d/400" % [ok_path, ok_buy, sets])


# =====================================================================
# ПУТЬ МАСТЕРА
func is_master() -> bool:
	return mode == "master"


func is_master_peace() -> bool:
	return mode == "master" and not flags.has("sword")


func east_open() -> bool:
	return boss_defeated or flags.has("bridge")


func rank() -> int:
	var r := 0
	for i in D.RANK_XP.size():
		if cxp >= int(D.RANK_XP[i]):
			r = i
	return r


func rank_name() -> String:
	return D.RANKS[rank()]


func learn_rank_recipes() -> void:
	for k in D.GOODS_RCP:
		if int(D.GOODS_RCP[k]) <= rank():
			known["rcp:" + k] = true


func gain_cxp(n: int) -> void:
	var r0 := rank()
	cxp += n
	stats["cxp"] = cxp
	if rank() > r0:
		stats["rank"] = rank()
		learn_rank_recipes()
		music.play_sfx("levelup")
		show_toast("Новый ранг: %s! Открыты рецепты." % rank_name())


func become_master() -> void:
	mode = "master"
	flags["dagger"] = true
	quests["fires"] = 1
	inv["rod"] = 1
	home_up["bench"] = true
	add_item("herb", 3)
	add_item("berry", 3)
	add_item("flax", 3)
	add_item("branch", 4)
	gold += 60
	learn_rank_recipes()
	build_home_room()
	compute_keys()


func take_sword() -> void:
	flags["sword"] = true
	quests["main"] = 1
	add_item("dagger")
	music.play_sfx("coin")
	say(["Старейшина: Значит, решил взять меч… Добро.", "Из Беловежской пущи выползла Мара — дух тумана и мрака. Она засела у пещеры в дальнем углу пущи.",
		"Иди в Гольшаны к старосте: он знает легенды. Возьми кинжал и экипируй его (Esc → Вещи).", "Теперь чудища будут нападать. Мастерство и участок остаются с тобой!"])


func beacon_lit(v: String) -> bool:
	return flags.has("beacon_" + v)


func beacons_lit() -> int:
	return D.BEACONS.keys().filter(func(v): return beacon_lit(v)).size()


func project_missing(pr: Dictionary, v := "") -> Array:
	var miss: Array = []
	for k in pr["items"]:
		var have := int(inv.get(k, 0))
		if have < int(pr["items"][k]):
			miss.append("%s %d/%d" % [D.ITEMS[k]["name"], have, int(pr["items"][k])])
	if rank() < int(pr["rank"]):
		miss.append("ранг «%s»" % D.RANKS[int(pr["rank"])])
	if v != "" and rep_of(v) < int(pr.get("rep", 0)):
		miss.append("репутация %s %+d (нужно %+d)" % [D.VILLAGES[v], rep_of(v), int(pr["rep"])])
	return miss


func project_need_text(pr: Dictionary) -> String:
	var parts := []
	for k in pr["items"]:
		parts.append("%s %d/%d" % [D.ITEMS[k]["name"], int(inv.get(k, 0)), int(pr["items"][k])])
	return ", ".join(parts)


func pay_project(pr: Dictionary) -> void:
	for k in pr["items"]:
		for i in int(pr["items"][k]):
			remove_item(k)


func try_project(kind: String, v := "") -> bool:
	var pr: Dictionary = D.BRIDGE if kind == "bridge" else (D.DAWN if kind == "dawn" else D.BEACONS[v])
	if not project_missing(pr, v).is_empty():
		return false
	pay_project(pr)
	match kind:
		"bridge":
			flags["bridge"] = true
			npcs = npcs.filter(func(n): return n["id"] != "gate")
			gain_cxp(40)
			music.play_sfx("levelup")
			say(["Ты чинишь старый мост у восточных ворот: новые доски, кованые скобы, льняные канаты.",
				"Страж ворот: Ну и работа! Такой мост и телега выдержит. Путь на восток открыт, {name}.",
				"Скоро по нему поедет Купчиха с восточным товаром."])
			set_npcs()
		"beacon":
			flags["beacon_" + v] = true
			stats["beacons"] = beacons_lit()
			change_rep(v, 5)
			gain_cxp(60)
			compute_keys()
			flash_t = t
			music.play_sfx("levelup")
			say(["%s вспыхивает ровным золотым пламенем!" % D.BEACONS[v]["name"], "Туман у околицы %s отползает, будто обжёгся." % D.VILLAGES[v],
				"Горит огней: %d из 4.%s" % [beacons_lit(), "\nВсе огни зажжены! Осталось создать Сердце рассвета на верстаке дома." if beacons_lit() == 4 else ""]])
		"dawn":
			dawn_finale()
	return true


func ask_project(kind: String, v := "") -> void:
	var pr: Dictionary = D.BRIDGE if kind == "bridge" else (D.DAWN if kind == "dawn" else D.BEACONS[v])
	var miss := project_missing(pr, v)
	var head := "%s. Нужно: %s." % [pr["name"], project_need_text(pr)]
	if int(pr["rank"]) > 0:
		head += " Ранг: %s." % D.RANKS[int(pr["rank"])]
	if int(pr.get("rep", 0)) > 0:
		head += " Репутация: %+d." % int(pr["rep"])
	if miss.is_empty():
		ask(head, [["Сделать!", 0, func(): try_project(kind, v)], ["Позже.", 0, Callable()]], v if v != "" else village_of(ptile))
	else:
		say([head, "Не хватает: " + ", ".join(miss) + "."])


func dawn_finale() -> void:
	flags["dawn"] = true
	stats["dawn"] = 1
	if boss_defeated:
		stats["two_paths"] = 1
	fade_t = t
	music.play("victory")
	var sold := int(stats.get("goods_sold", 0))
	say(["Ты кладёшь Сердце рассвета на верстак. Оно тёплое, как летний полдень, и светится изнутри.",
		"Четыре Сторожевых огня отзываются ему — один за другим, от Вязынки до Дудуток.",
		"Туман отступает от Гольшан… от Лынтуп… от Святой горы. Над пущей впервые за много дней встаёт чистое солнце.",
		"Жители выходят на улицы. Звучат дудки, пахнет пирогами и мёдом — праздник на всю округу.",
		"Старейшина: {name}, ты спас нас без единого удара мечом. Руки мастера сильнее любого клинка."], func(): say([
		"— ОГНИ НАД ТУМАНОМ —\nКонец пути мастера.",
		"Дней прожито: %d · Ранг: %s\nУрожая собрано: %d · Товаров сделано: %d · Продано: %d\nЗаказов выполнено: %d" % [day, rank_name(), int(stats.get("harvested", 0)), int(stats.get("goods_made", 0)), sold, int(stats.get("orders_done", 0))],
		"Спасибо за игру! Можешь жить в деревне дальше — или взять меч и узнать, что скрывает пуща."]))


# ---------- участок ----------
func bed_spots() -> Array:
	var o: Array = []
	for x in range(1, 9):
		o.append(Vector2i(x, 1))
	if home_up.has("land1"):
		for q in [Vector2i(1, 3), Vector2i(2, 3), Vector2i(8, 3), Vector2i(10, 3)]:
			o.append(q)
	if home_up.has("land2"):
		for q in [Vector2i(8, 4), Vector2i(10, 4), Vector2i(10, 5)]:
			o.append(q)
	return o


func build_plot() -> void:
	# забор: справа столбец x11, слева от дома, снизу полосы; под крышей дома — тоже забор
	for y in range(1, 7):
		map[y][11] = "F"
	for x in [1, 2]:
		map[4][x] = "F"
	for x in [8, 10]:
		map[6][x] = "F"
	for y in range(1, 6):
		for x in range(1, 11):
			if y <= 3 or x >= 8:
				map[y][x] = "."
	for x in range(3, 8):
		map[3][x] = "F"
	var spots := bed_spots()
	for k in beds.keys():
		if not (k in spots):
			beds.erase(k)
	if not is_master():
		# пока не мастер — заросший пустырь за запертой калиткой
		for fp in [Vector2i(2, 2), Vector2i(6, 1), Vector2i(8, 3), Vector2i(10, 5), Vector2i(9, 1)]:
			map[fp.y][fp.x] = "f"
		map[PLOT_GATE.y][PLOT_GATE.x] = "m"
		add_plot_nodes()
		return
	map[PLOT_GATE.y][PLOT_GATE.x] = "u"
	for sp in spots:
		map[sp.y][sp.x] = "R"
	for pn in PLOT_NODES:
		var pp: Vector2i = pn[0]
		map[pp.y][pp.x] = "o" if pn[1] in ["stone", "ore", "crystal"] else "f"
	if home_up.has("hive"):
		map[1][9] = "J"
	if home_up.has("coop"):
		map[1][10] = "A"
	add_plot_nodes()


func add_plot_nodes() -> void:
	var keep := {}
	for pn in PLOT_NODES:
		keep[pn[0]] = true
	for k in nodes.keys():
		if nodes[k].get("plot", false) and (not keep.has(k) or not is_master()):
			nodes.erase(k)
	if not is_master():
		return
	for pn in PLOT_NODES:
		if not nodes.has(pn[0]):
			nodes[pn[0]] = {"id": pn[1], "cd": 0, "plot": true}


func place_special() -> void:
	for v in BOARDS:
		var bp: Vector2i = BOARDS[v]
		map[bp.y][bp.x] = "H"
	for v in BEACON_POS:
		var bp2: Vector2i = BEACON_POS[v]
		map[bp2.y][bp2.x] = "l"


func bed_at(p: Vector2i, page := 0) -> void:
	var b: Dictionary = beds.get(p, {})
	if b.is_empty():
		var seeds := D.SEEDS.filter(func(id): return inv.get(id, 0) > 0)
		var opts: Array = []
		if seeds.is_empty():
			say("Пустая грядка. Для посадки подойдут трава, брусника, лён, лепесток, гриб, мята или рябина.")
			return
		for sid in seeds.slice(page * 4, (page + 1) * 4):
			opts.append(["Посадить %s  ·  запас %d" % [D.ITEMS[sid]["name"], inv[sid]], 0, func(): plant(p, sid)])
		if seeds.size() > 4:
			opts.append(["Другие семена" if page == 0 else "Предыдущие семена", 0, func(): bed_at(p, 1 - page)])
		opts.append(["Ничего.", 0, Callable()])
		ask("Что посадить? Урожай созреет после двух ночей.", opts)
		return
	if int(b["stage"]) < 2:
		say("Растёт: %s. Ещё %d дн. до урожая." % [D.ITEMS[b["seed"]]["name"], 2 - int(b["stage"])])
		return
	var n := randi_range(2, 4) + (1 if rank() >= 2 else 0)
	if not craft_space({}, b["seed"], n):
		show_toast("Освободи место в сумках для урожая")
		return
	add_item(b["seed"], n)
	beds.erase(p)
	stats["harvested"] = stats.get("harvested", 0) + n
	gain_cxp(2)
	spawn(Vector2(p * 16) + Vector2(8, 8), 12, Color("#a0ff80"), 40.0, 0.5, 30.0, 1.0)
	music.play_sfx("coin")
	show_toast("Урожай: %s ×%d" % [D.ITEMS[b["seed"]]["name"], n])


func plant(p: Vector2i, sid: String) -> void:
	if tile_at(p) != "R" or beds.has(p) or sid not in D.SEEDS or inv.get(sid, 0) < 1:
		return
	remove_item(sid)
	beds[p] = {"seed": sid, "stage": 0}
	stats["planted"] = stats.get("planted", 0) + 1
	music.play_sfx("select")


func collect_hive() -> void:
	if hive_n <= 0:
		say("Пчёлы гудят. Мёд будет к утру.")
		return
	add_item("honey", hive_n)
	add_item("wax", maxi(1, hive_n / 2))
	show_toast("Мёд ×%d, воск ×%d" % [hive_n, maxi(1, hive_n / 2)])
	hive_n = 0
	gain_cxp(2)
	music.play_sfx("coin")


func collect_coop() -> void:
	if coop_n <= 0:
		say("Куры квохчут. Яйца будут к утру.")
		return
	add_item("egg", coop_n)
	show_toast("Яйца ×%d" % coop_n)
	coop_n = 0
	gain_cxp(1)
	music.play_sfx("coin")


func grow_step(advance_beds := true) -> void:
	if advance_beds:
		for p in beds:
			beds[p]["stage"] = mini(2, int(beds[p]["stage"]) + 1)
	for p in nodes:
		if nodes[p].get("plot", false):
			nodes[p]["cd"] = 0
		elif int(nodes[p]["cd"]) > 0:
			nodes[p]["cd"] = maxi(0, int(nodes[p]["cd"]) - 2)


func new_day() -> void:
	day += 1
	grow_step()
	if home_up.has("hive"):
		hive_n = mini(6, hive_n + 2)
	if home_up.has("coop"):
		coop_n = mini(6, coop_n + 2)
	orders = {}


# ---------- заказы ----------
func roll_orders(v: String) -> void:
	var pool := D.ORDER_ITEMS.filter(func(o): return int(o[1]) <= rank())
	var who := []
	for id in D.NPC_NAMES:
		if village_of(npc_home(id)) == v and not (id in ["peddler", "caravan"]):
			who.append(D.NPC_NAMES[id])
	if who.is_empty():
		who = ["Сосед"]
	var out := []
	for i in 3:
		var o: Array = pool.pick_random()
		var id: String = o[0]
		var raw: bool = D.ITEMS[id]["kind"] == "mat"
		var n := randi_range(3, 6) if raw else randi_range(1, 3)
		var price := int(D.ITEMS[id]["price"])
		out.append({"id": id, "n": n, "gold": int(price * n * 1.7) + 10, "cxp": 8 + price * n / 8, "who": who.pick_random()})
	orders[v] = out


func npc_home(id: String) -> Vector2i:
	for n in npcs:
		if n["id"] == id:
			return n["home"]
	return Vector2i(-99, -99)


func open_board(v: String) -> void:
	if not orders.has(v):
		roll_orders(v)
	var lst: Array = orders[v]
	if lst.is_empty():
		say("Доска заказов %s пуста. Новые заказы появятся завтра (поспи дома)." % D.VILLAGES[v])
		return
	var opts: Array = []
	for i in lst.size():
		var o: Dictionary = lst[i]
		var ii := i
		opts.append(["%s: %s ×%d — %d мон. (есть %d)" % [o["who"], D.ITEMS[o["id"]]["name"], o["n"], o["gold"], inv.get(o["id"], 0)], 0, func(): fulfill_order(v, ii)])
	opts.append(["Уйти.", 0, Callable()])
	ask("Доска заказов · %s · день %d · ранг: %s" % [D.VILLAGES[v], day, rank_name()], opts, v)


func fulfill_order(v: String, i: int) -> bool:
	var o: Dictionary = orders[v][i]
	if int(inv.get(o["id"], 0)) < int(o["n"]):
		show_toast("Не хватает: %s %d/%d" % [D.ITEMS[o["id"]]["name"], inv.get(o["id"], 0), o["n"]])
		music.play_sfx("miss")
		return false
	for k in int(o["n"]):
		remove_item(o["id"])
	gold += int(o["gold"])
	change_rep(v, 2)
	gain_cxp(int(o["cxp"]))
	stats["orders_done"] = stats.get("orders_done", 0) + 1
	(orders[v] as Array).remove_at(i)
	music.play_sfx("coin")
	show_toast("Заказ выполнен: +%d мон., +%d ремесла" % [o["gold"], o["cxp"]])
	return true


func price_mult(id: String) -> float:
	var m: float = float(D.GOODS_MULT.get(shop_v, {}).get(id, 1.0))
	if shop_kind == "peddler":
		m *= 1.3
	return m


func house_at(p: Vector2i) -> Dictionary:
	for h in houses:
		if p.x >= h["x"] and p.x < h["x"] + h["w"] and p.y >= h["y"] and p.y < h["y"] + h["h"]:
			return h
	return {}


# ---------- реплики ----------
func talk_elder() -> void:
	if q(BRIDGE_LANTERN_ID) == 1 and flags.has("bridge_lantern_clue"):
		finish_bridge_lantern()
	elif boss_defeated:
		say(["Старейшина: Туман ушёл! {name}, ты спас Вязынку!", "Песни о тебе будут петь у каждого костра.",
			"— КОНЕЦ —\nСпасибо за игру! Можешь гулять и качаться дальше."])
	elif is_master_peace():
		if not auto and q(BRIDGE_LANTERN_ID) == 0 and not flags.has("dawn"):
			offer_bridge_lantern(elder_master)
		else:
			elder_master()
	elif not flags.has("dagger") and auto:
		elder_warrior()
	elif not flags.has("dagger"):
		ask("Старейшина: А, вот и ты, {name}! С юга ползёт туман. Чем думаешь заняться?", [
			["Путь воина: возьму оружие и пойду на чудищ.", 0, elder_warrior],
			["Путь мастера: буду жить, растить и мастерить.", 0, elder_choose_master]])
	elif not auto and q(BRIDGE_LANTERN_ID) == 0:
		offer_bridge_lantern()
	else:
		say("Старейшина: С каждым уровнем распределяй очки в СИЛ, ЛОВ и ИНТ. Интеллект открывает новые заклинания!")


func elder_warrior() -> void:
	flags["dagger"] = true
	quests["main"] = 1
	add_item("dagger")
	music.play_sfx("coin")
	say(["Старейшина: Возьми кинжал и надень его из сумки. На востоке, в Гольшанах, староста знает предания о тумане.",
		"Милу в последний раз видели у переправы. В ту ночь туда побежала и Мурка. Осмотри фонарь у указателя на востоке деревни."],
		Callable() if auto else start_bridge_lantern)


func elder_choose_master() -> void:
	become_master()
	music.play_sfx("levelup")
	say(["Старейшина: Деревни берегли Сторожевые огни. Их забросили, а теперь с юга ползёт туман.",
		"Вот оберег-туманник. Чудища тебя не тронут. За домом твой участок, а внутри — верстак.",
		"Мила пошла к переправе, когда там погас фонарь. Ганна знает, чем заменить свечу. Может, при свете найдёшь её след.",
		"Потом зажги Сторожевые огни четырёх деревень и создай Сердце рассвета. Захочешь взять меч — приходи."],
		Callable() if auto else start_bridge_lantern)


func offer_bridge_lantern(other := Callable()) -> void:
	ask("Старейшина: На переправе этой ночью погас фонарь. Глянешь, что там стряслось?", [
		["Займусь фонарём.", 0, start_bridge_lantern],
		["Пока у меня другое дело.", 0, other]])


func start_bridge_lantern() -> void:
	if q(BRIDGE_LANTERN_ID) != 0:
		return
	quests[BRIDGE_LANTERN_ID] = 1
	show_toast("Новое задание: Фонарь у переправы")


func bridge_lantern_goal() -> Vector2i:
	if q(BRIDGE_LANTERN_ID) != 1:
		return Vector2i(-1, -1)
	if flags.has("bridge_lantern_clue"):
		return Vector2i(16, 5)
	if is_master_peace():
		if not flags.has("bridge_lantern_recipe") or (inv.get("resin_candle", 0) <= 0 and bridge_candle_missing()):
			return D.AMBIENT_NPCS["beekeeper"][0]
		if inv.get("resin_candle", 0) <= 0:
			return HOME_BENCH if HOME.has_point(ptile) else HOME_DOOR
	return BRIDGE_LANTERN


func bridge_candle_missing() -> bool:
	return BRIDGE_CANDLE_MATERIALS.keys().any(func(id): return inv.get(id, 0) < BRIDGE_CANDLE_MATERIALS[id])


func bridge_lantern_supplies() -> void:
	flags["bridge_lantern_recipe"] = true
	learn_recipe(BRIDGE_CANDLE_RECIPE)
	if not flags.has("bridge_lantern_supply") and inv.get("resin_candle", 0) <= 0:
		flags["bridge_lantern_supply"] = true
		for id in BRIDGE_CANDLE_MATERIALS:
			if inv.get(id, 0) < BRIDGE_CANDLE_MATERIALS[id]:
				add_item(id)
	elif inv.get("resin_candle", 0) <= 0 and bridge_candle_missing():
		say("Пасечница Ганна: Если потерял припасы, воск можно собрать с улья на участке, а смолу — у сосен в Беловежской пуще.")
		return
	say(["Пасечница Ганна: Фонарь отсырел. Смоляная свеча хорошо горит даже у воды.",
		"Смолу и воск для первой свечи я приготовила. Дома на верстаке найди «Смоляную свечу» в книге рецептов и нажми «Соединить»."],
		func(): show_toast("Рецепт открыт: Смоляная свеча"))


func check_bridge_lantern() -> void:
	if q(BRIDGE_LANTERN_ID) == 2:
		say("Фонарь у переправы горит ровно. Теперь дорогу домой видно с другого берега.")
		return
	if flags.has("bridge_lantern_clue"):
		say("На стекле остался знак из трёх волн. Расскажи о нём Старейшине.")
		return
	if is_master_peace():
		if not flags.has("bridge_lantern_recipe") or inv.get("resin_candle", 0) <= 0:
			say(quest_text(BRIDGE_LANTERN_ID))
			return
		remove_item("resin_candle")
		find_bridge_lantern_clue()
		return
	ask("У фонаря видны кошачьи следы. Старая верша под настилом двигается. Из неё выглядывает камышовый шмыг.", [
		["Отогнать шмыга.", 0, func(): start_battle("reedling", 1, false, true)],
		["Отойти и приготовиться.", 0, Callable()]])


func find_bridge_lantern_clue(tamed := false) -> void:
	flags["bridge_lantern_clue"] = true
	var line := "Смоляная свеча загорается. В её свете на стекле проступает знак из трёх волн." if is_master_peace() else "Шмыг бросает вершу и скрывается под настилом. В мокрой траве лежит стекло от фонаря со знаком из трёх волн."
	if tamed:
		line = "Шмыг берёт угощение и вытаскивает из верши стекло от фонаря. На стекле вырезаны три волны."
	say([line, "На крюке фонаря осталась красная нитка. Такой Мила перевязывала письма.",
		"На полях её записей были нарисованы те же три волны. Расскажи о находке Старейшине."])


func finish_bridge_lantern() -> void:
	quests[BRIDGE_LANTERN_ID] = 2
	gold += 25
	change_rep("brod", 2)
	if is_master_peace():
		gain_cxp(5)
	music.play_sfx("coin")
	say(["Старейшина: Три волны… Таким знаком в Гольшанах метили фонари, чтобы их свет пробивался через туман.",
		"Мила расспрашивала про этот знак. Староста в Гольшанах знает, откуда он взялся. Возьми нитку с собой. Иногда близкого человека легче найти по тому, что он оставил нам сам.",
		"Получено 25 монет. Репутация в Вязынке +2."])


func elder_master() -> void:
	var nxt := "Почини мост у восточных ворот (страж подскажет, что нужно)." if not east_open() else "Зажигай огни в деревнях."
	if not beacon_lit("brod"):
		nxt = "Начни с огня у нас, в Вязынке — основание у дороги, к югу от площади."
	if beacons_lit() == 4:
		nxt = "Все огни горят! Создай Сердце рассвета на верстаке дома (нужен ранг Великий мастер)."
	if flags.has("dawn"):
		nxt = "Туман ушёл. Живи и радуйся, мастер!"
	ask("Старейшина: Как дела, {name}? Ранг: %s (%d ремесла). Огней: %d/4. %s" % [rank_name(), cxp, beacons_lit(), nxt], [
		["Хорошо, работаю дальше.", 0, Callable()],
		["Хочу взять меч (путь воина).", 0, func(): take_sword()]])


func q(id: String) -> int:
	return quests.get(id, 0)


func take_items(need: Dictionary) -> bool:
	for k in need:
		if inv.get(k, 0) < need[k]:
			return false
	for k in need:
		for i in need[k]:
			remove_item(k)
	return true


func reward(id: String, items: Array, g: int, text: String) -> void:
	quests[id] = 2
	var v := village_of(ptile)
	var r0 := rep_of(v)
	var m := clampf(1.0 + r0 * 0.02, 0.7, 1.4)
	var base := int(g * m)
	say(text, func(): ask("Что ответишь? (%s: %s)" % [D.VILLAGES[v], rep_label(r0).to_lower()], [
		["Рад был помочь!", 3, func(): give_reward(items, base, "")],
		["Маловато будет. Накинь ещё.", -4, func(): give_reward(items, int(base * (1.5 if r0 >= 0 else 0.8)),
			"Ладно, держи сверху. Но больше так не торгуйся." if r0 >= 0 else "Нахал! Получишь меньше, чем договаривались.")],
		["Ничего не нужно, оставь себе.", 7, func(): give_reward(items, 0, "Спасибо тебе, добрая душа!")],
	], v))


func talk_mayor() -> void:
	if not flags.has("mayor"):
		flags["mayor"] = true
		say(["Староста: Ты из Вязынки? Значит, туман дошёл и до вас…",
			"Три волны — знак мастеров Лунного фонаря. Мила срисовала его у меня, прежде чем уйти к болотам. В свете этого фонаря можно увидеть Мару.",
			"Фонарь хранится на вершине Гольшанского замка, на юго-востоке деревни. Его стережёт Перунов страж.",
			"Вот ключ от замка. Будь осторожен: там водятся сильные монстры. Окрепни в Солигорских копях на севере."])
		music.play_sfx("coin")
	elif inv.has("lantern"):
		say("Староста: Лунный фонарь! Теперь ступай на Ольманские болота и покончи с Марой!")
	else:
		say("Староста: Башня — на юго-востоке. Пещера — за скалами на северо-востоке. У кузнеца можно выковать оружие стихий.")


func talk_smith() -> void:
	say("Кузнец: Неси материалы с монстров — выкую что угодно! Оружие стихий бьёт по слабостям врагов.", func(): open_craft("forge"))


func talk_alchemist() -> void:
	say("Алхимик: Травы, слизь, рыба… Из всего можно сварить что-нибудь полезное.", func(): open_craft("alchemy"))


func talk_merchant2() -> void:
	say("Торговец: Товары из столицы! Покупаю и материалы.", func(): open_shop(D.SHOP2))


func talk_cook() -> void:
	match q("soup"):
		0:
			quests["soup"] = 1
			say(["Повар: Эх, хотел сварить грибной суп, а грибов нет…", "Принеси мне 4 шляпки гриба — их роняют Ауки в Поозерье и в лесу."])
		1:
			if take_items({"cap": 4}):
				reward("soup", ["ether:3", "stew:2"], 40, "Повар: Ммм, какой аромат! Держи, заслужил.")
			else:
				say("Повар: Мне нужно 4 шляпки гриба. Сейчас у тебя: %d." % inv.get("cap", 0))
		_:
			say("Повар: Суп удался! Заходи ещё.")


func talk_miner() -> void:
	match q("golems"):
		0:
			quests["golems"] = 1
			kills["golem"] = 0
			say(["Шахтёр: Волаты совсем распоясались — шагу не ступить!", "Победи 4 волата в пуще или в копях, и я щедро заплачу."])
		1:
			if kills.get("golem", 0) >= 4:
				reward("golems", ["hipotion:2", "core_stone:2"], 150, "Шахтёр: Вот это сила! Теперь можно работать спокойно.")
			else:
				say("Шахтёр: Побеждено волатов: %d из 4." % kills.get("golem", 0))
		_:
			say("Шахтёр: В пещере полно кристаллов. Кузнец делает из них отличные латы.")


func talk_cat() -> void:
	if q("cat") == 1:
		flags["cat_found"] = true
		npcs = npcs.filter(func(n): return n["id"] != "cat")
		music.play_sfx("select")
		say("Мурка запрыгивает к тебе на руки. Пора вернуть её хозяйке!")
	else:
		say("Мяу? (Пушистая кошка с ошейником. Наверное, чья-то.)")


func talk_cgolem() -> void:
	say(["Кристальный волат охраняет копи. Его глаза вспыхивают холодным светом!"], func(): start_battle("cgolem", 11, false))


func talk_sguard() -> void:
	say(["Перунов страж: КТО ПОСМЕЛ ПОДНЯТЬСЯ НА ВЕРШИНУ?", "ФОНАРЬ НЕ ДОСТАНЕТСЯ НИКОМУ!"], func(): start_battle("sguard", 13, false))


func talk_healer() -> void:
	hp = max_hp()
	mp = max_mp()
	hst.clear()
	save_game()
	music.play_sfx("heal")
	say(["Целительница: Отдохни немного…", "Силы полностью восстановлены. Игра сохранена."])


func talk_merchant() -> void:
	say("Торговец: Заходи, смотри товар!", func(): open_shop())


func open_shop(lst := D.SHOP) -> void:
	shop_v = village_of(ptile)
	shop_items = lst
	if rep_of(shop_v) <= -5:
		shop_items = lst.filter(func(id): return int(D.ITEMS[id]["price"]) < 100)
		show_toast("Редкие товары тебе не продают — низкая репутация")
	elif rep_of(shop_v) >= 5:
		show_toast("Скидка для друзей: %d%%" % (15 if rep_of(shop_v) >= 10 else 7))
	shop_open = true
	shop_kind = ""
	shop_sel = 0
	shop_mode = 0


func open_craft(station: String) -> void:
	craft_open = station
	craft_sel = 0
	craft_qty = 1


func craft_list() -> Array:
	return D.RECIPES.filter(func(rc): return rc["st"] == craft_open)


func craft_resource_limit(rc: Dictionary) -> int:
	var limit := 99
	var price := int(rc["gold"])
	if price > 0:
		limit = mini(limit, gold / price)
	for k in rc["mats"]:
		limit = mini(limit, int(inv.get(k, 0)) / int(rc["mats"][k]))
	return limit


func craft_space(consumed: Dictionary, out: String, units: int, reused_gear := 0) -> bool:
	var before := used_slots()
	var after := before - reused_gear
	var affected := consumed.duplicate()
	if not D.ITEMS[out].has("slot") and not affected.has(out):
		affected[out] = 0
	for id in affected:
		if D.ITEMS[id].get("kind", "") == "key":
			continue
		var count := int(inv.get(id, 0))
		var left := count - int(affected[id]) + (units if id == out else 0)
		var stack := float(D.stack_limit(id))
		after += ceili(float(left) / stack) - ceili(float(count) / stack)
	if D.ITEMS[out].has("slot"):
		after += units
	return after <= maxi(before, capacity())


func craft_materials(rc: Dictionary, qty: int) -> Dictionary:
	var need := {}
	for id in rc["mats"]:
		need[id] = int(rc["mats"][id]) * qty
	return need


func can_craft(rc: Dictionary, qty := 1) -> bool:
	return qty > 0 and qty <= craft_resource_limit(rc) and craft_space(craft_materials(rc, qty), rc["out"], int(rc.get("n", 1)) * qty)


func craft(rc: Dictionary, qty := 1) -> bool:
	if not can_craft(rc, qty):
		return false
	var need := craft_materials(rc, qty)
	if not take_items(need):
		return false
	gold -= int(rc["gold"]) * qty
	var count: int = int(rc.get("n", 1)) * qty
	add_item(rc["out"], count)
	stats["crafted"] = stats.get("crafted", 0) + qty
	last_craft = rc["out"]
	music.play_sfx("levelup")
	show_toast("Создано: %s ×%d" % [D.ITEMS[rc["out"]]["name"], count])
	return true


func craft_input(dir: String, ok: bool, back: bool) -> void:
	var lst := craft_list()
	if back:
		craft_open = ""
		music.play_sfx("cursor")
	elif lst.is_empty():
		return
	elif dir == "up" or dir == "down":
		craft_sel = posmod(craft_sel + (1 if dir == "down" else -1), lst.size())
		craft_qty = 1
		music.play_sfx("cursor")
	elif dir == "left" or dir == "right":
		craft_qty = clampi(craft_qty + (1 if dir == "right" else -1), 1, maxi(1, craft_resource_limit(lst[craft_sel])))
		music.play_sfx("cursor")
	elif ok:
		var recipe: Dictionary = lst[craft_sel]
		if craft(recipe, craft_qty):
			craft_qty = mini(craft_qty, maxi(1, craft_resource_limit(recipe)))
		else:
			music.play_sfx("miss")
			show_toast("Не хватает материалов или монет" if craft_resource_limit(recipe) < craft_qty else "Освободи место в сумках")


func talk_kid() -> void:
	match q("shiny"):
		0:
			quests["shiny"] = 1
			say(["Мальчик: Говорят, в траве иногда встречаются СИЯЮЩИЕ монстры! Они сильнее, но за них дают втрое больше опыта!",
				"Победи хоть одного — а я отдам тебе свой счастливый талисман!"])
		1:
			if flags.has("shiny_won"):
				reward("shiny", ["charm"], 0, "Мальчик: Ты правда победил сияющего?! Вот, держи талисман, как обещал!")
			else:
				say("Мальчик: Ну что, видел сияющего монстра? Они искрятся!")
		_:
			say("Мальчик: Когда вырасту, тоже стану героем!")


func talk_woman() -> void:
	match q("cat"):
		0:
			quests["cat"] = 1
			say(["Жительница: Ох, беда! Моя кошка Мурка убежала за мост, в Поозерье…", "Найдёшь её? Я буду очень благодарна!"])
		1:
			if flags.has("cat_found"):
				reward("cat", ["hipotion:2"], 60, "Жительница: Мурка! Нашлась! Спасибо тебе огромное!")
			else:
				say("Жительница: Мурка любит гулять у северного края лугов…")
		_:
			say("Жительница: Огонь жжёт растения, вода тушит огонь, а молния бьёт по воде. Бей врагов по слабостям — так пробьёшь их защиту!")


func talk_traveler() -> void:
	say(["Путник: С уступов можно спрыгнуть вниз, а вот забраться обратно — нет.", "Обходи их по дороге."])


func talk_fisher() -> void:
	if not flags.has("fisher"):
		flags["fisher"] = true
		quests["fish"] = 1
		add_item("ether", 2)
		add_item("rod")
		say(["Рыбак: Рыба не клюёт уже неделю… это всё туман.", "Держи эфир и мою старую удочку. Встань у воды и нажми Z, а когда клюнет (!) — жми Z снова.",
			"А если выудишь Золотую рыбку — принеси мне, заплачу как следует!"])
		music.play_sfx("coin")
	elif q("fish") == 1 and inv.has("goldfish"):
		remove_item("goldfish")
		reward("fish", ["eel:2"], 200, "Рыбак: Золотая рыбка! Глазам не верю!")
	else:
		say("Рыбак: Карась — для ухи, форель — алхимику, а золотую рыбку ищи терпеливо.")


func talk_hermit() -> void:
	hp = max_hp()
	mp = max_mp()
	hst.clear()
	music.play_sfx("heal")
	say(["Отшельник: Присядь у моего костра, путник. (HP и MP восстановлены)",
		"Мара — дитя Тьмы. Свет ранит её сильнее всего. Вспышка тебе в помощь."])


func talk_boss() -> void:
	if not inv.has("lantern"):
		say(["Впереди клубится непроглядный туман. Что-то огромное шевелится внутри, но его не разглядеть…", "Нужен Лунный фонарь. (Спроси старосту Гольшан)"])
		return
	say(["Мара: ХХХАА… ТЁПЛОЕ… ЖИВОЕ…", "ТЫ СТАНЕШЬ ТУМАНОМ!"], func(): start_battle("boss", 12, true))


# =====================================================================
# МЕНЮ
func menu_list() -> Array:
	match menu_tab:
		2:
			if schools.size() < 2:
				return D.SCHOOL_ORDER.filter(func(k): return not (k in schools))
			return D.SPELL_ORDER.filter(func(id): return D.SPELLS[id].get("basic", false) or D.SPELLS[id]["school"] in schools or id in spells)
		3:
			return range(pets.size())
		4:
			return D.SIDEQ_ORDER.filter(func(id): return q(id) == 1) + D.QUEST_ORDER.filter(func(id): return q(id) > 0) + [FOLKLORE_JOURNAL, "rep", "combos"] + D.SIDEQ_ORDER.filter(func(id): return q(id) == 2)
		5:
			return D.SPECIES.keys()
		6:
			return range(ACH.size())
		SETTINGS_TAB:
			return sys_items()
		CRAFT_TAB:
			return wb_list()
	return []


func item_rank(id: String) -> int:
	return {"heal": 0, "mana": 0, "full": 0, "cure": 0, "bomb": 1, "escape": 1, "tame": 1, "bag": 2, "key": 3, "goods": 4, "mat": 5}.get(D.ITEMS[id].get("kind", ""), 5)


func menu_input(dir: String, ok: bool, back: bool) -> void:
	if back:
		menu_open = false
		mage_mode = false
		music.play_sfx("cursor")
		return
	var lk := last_key
	var tabk := {KEY_Q: -1, KEY_PAGEUP: -1, KEY_E: 1, KEY_TAB: 1, KEY_PAGEDOWN: 1}
	if menu_tab == SETTINGS_TAB and (dir == "left" or dir == "right") and not tabk.has(lk):
		var lst7 := sys_items()
		sys_action(String(lst7[mini(menu_sel, lst7.size() - 1)]), dir)
		return
	if tabk.has(lk) or ((dir == "left" or dir == "right") and menu_tab >= 2):
		var dd: int = tabk.get(lk, 1 if dir == "right" else -1)
		menu_tab = posmod(menu_tab + dd, TABS.size())
		menu_sel = 0
		music.play_sfx("cursor")
		return
	if lk == KEY_C or lk == KEY_I or lk == KEY_B:
		menu_tab = 0 if lk == KEY_C else 1
		menu_sel = 0
		music.play_sfx("cursor")
		return
	if menu_tab == 0:
		char_input(dir, ok)
		return
	if menu_tab == 1:
		bags_input(dir, ok)
		return
	var lst := menu_list()
	if dir == "up" or dir == "down":
		if lst.size() > 0:
			menu_sel = posmod(menu_sel + (1 if dir == "down" else -1), lst.size())
			sys_confirm = -1
			music.play_sfx("cursor")
	elif ok and lst.size() > 0:
		var id = lst[mini(menu_sel, lst.size() - 1)]
		match menu_tab:
			4:
				if id == FOLKLORE_JOURNAL:
					read_folklore()
			6:
				var aa: Dictionary = ACH[int(id)]
				if ach.has(aa["id"]):
					replay_ach(String(aa["id"]))
				else:
					music.play_sfx("miss")
			2:
				if D.SCHOOLS.has(id):
					if school_pick != id:
						school_pick = id
						music.play_sfx("cursor")
						show_toast("Нажми Z ещё раз: школа «%s» навсегда" % D.SCHOOLS[id]["name"])
					else:
						schools.append(id)
						school_pick = ""
						menu_sel = 0
						music.play_sfx("levelup")
						show_toast("Выбрана школа: " + D.SCHOOLS[id]["name"] + ("" if schools.size() >= 2 else ". Выбери ещё одну."))
				elif id in spells:
					if id == "heal" and mp >= 4:
						mp -= 4
						hp = mini(max_hp(), hp + 22 + int(matk() * 1.5))
						music.play_sfx("heal")
						show_toast("Лечение: HP %d/%d" % [hp, max_hp()])
				elif mage_mode:
					learn(id)
				else:
					music.play_sfx("miss")
					show_toast("Новые заклинания учат у Мага (Вязынка, Гольшаны; восточные — Лынтупы, Дудутки)")
			3:
				pet_i = -1 if pet_i == id else int(id)
				music.play_sfx("select")
			SETTINGS_TAB:
				sys_action(String(id), "")
			CRAFT_TAB:
				craft_pick(id)


func use_item_field(id: String) -> void:
	var it: Dictionary = D.ITEMS[id]
	if it["kind"] in ["heal", "full"]:
		stats["potions"] = stats.get("potions", 0) + 1
	match it["kind"]:
		"heal":
			hp = mini(max_hp(), hp + it["pow"])
		"mana":
			mp = mini(max_mp(), mp + it["pow"])
		"cure":
			hst.erase("poison")
		"full":
			hp = max_hp()
			mp = max_mp()
		"bag":
			var si := bags.find("")
			if si < 0:
				si = 0
				for i in bags.size():
					if int(D.ITEMS[bags[i]]["size"]) < int(D.ITEMS[bags[si]]["size"]):
						si = i
				if int(D.ITEMS[bags[si]]["size"]) >= int(it["size"]):
					show_toast("Все 4 места для сумок заняты сумками не хуже")
					return
				inv[bags[si]] = inv.get(bags[si], 0) + 1
			bags[si] = id
			remove_item(id)
			music.play_sfx("select")
			show_toast("%s: +%d ячеек (всего %d)" % [it["name"], it["size"], capacity()])
			return
		"home":
			if state != WORLD or HOME.has_point(ptile):
				show_toast("Ты и так дома" if HOME.has_point(ptile) else "Нельзя сейчас")
				return
			remove_item(id)
			menu_open = false
			do_warp([HOME_BED, "down"])
			show_toast("Камень возврата вспыхнул — ты дома!")
			return
		"recipe":
			var unk := all_recipes().filter(func(k): return not rcp_known(k))
			if unk.is_empty():
				show_toast("Ты уже знаешь все рецепты")
				return
			var rk: String = unk.pick_random()
			known["rcp:" + rk] = true
			remove_item(id)
			music.play_sfx("levelup")
			show_toast("Новый рецепт: " + rcp_label(rk))
			return
		"mat":
			show_toast("Материал для крафта или продажи")
			return
		"goods":
			show_toast("Товар для заказа или продажи")
			return
		"ammo":
			show_toast("Стрелы расходуются при стрельбе из лука")
			return
		"repair":
			show_toast("Выбери ремнабор и вещь на вкладке «Крафт»")
			return
		"key":
			show_toast("Важная вещь: " + D.item_desc(id))
			return
		_:
			show_toast("Можно использовать только в бою")
			return
	remove_item(id)
	music.play_sfx("heal")
	show_toast("%s: HP %d/%d  MP %d/%d" % [it["name"], hp, max_hp(), mp, max_mp()])


func custom_shop() -> bool:
	return shop_kind != "" and not (shop_kind == "peddler" and shop_mode == 1)


func shop_list() -> Array:
	if custom_shop():
		return home_shop_list()
	if shop_mode == 0:
		return shop_items.map(func(id): return {"id": id, "buy": true})
	var out := []
	if gear.any(func(g): return int(g["r"]) == 0):
		out.append({"junk": true})
	for i in gear.size():
		out.append({"g": i})
	var ids := inv.keys().filter(func(id): return sell_price(id) > 0)
	ids.sort_custom(func(a, b): return item_rank(a) < item_rank(b) or (item_rank(a) == item_rank(b) and a < b))
	for id in ids:
		out.append({"id": id, "n": inv[id]})
	return out


func sell_price(id: String) -> int:
	var it: Dictionary = D.ITEMS[id]
	if it.get("kind", "") == "key" or it.has("slot"):
		return 0
	if it.get("kind", "") == "goods":
		return int(int(it["price"]) * price_mult(id))
	return it["price"] if it.get("kind", "") == "mat" else it["price"] / 2


func shop_input(dir: String, ok: bool, back: bool) -> void:
	if back:
		shop_open = false
		if shop_kind == "":
			say("Торговец: Заходи ещё!")
		elif shop_kind == "peddler":
			say("%s: Бывай! Ищи меня на дорогах между деревнями." % D.NPC_NAMES.get(cur_ped.get("id", "peddler"), "Коробейник"))
		shop_kind = ""
		return
	var lst := shop_list()
	if dir == "left" or dir == "right":
		shop_mode = 1 - shop_mode
		shop_sel = 0
		music.play_sfx("cursor")
		return
	if dir == "up" or dir == "down":
		if lst.size() > 0:
			shop_sel = posmod(shop_sel + (1 if dir == "down" else -1), lst.size())
		music.play_sfx("cursor")
		return
	if not ok or lst.is_empty():
		return
	var c: Dictionary = lst[mini(shop_sel, lst.size() - 1)]
	if custom_shop():
		home_shop_pick(c)
		if shop_open:
			shop_sel = mini(shop_sel, maxi(0, shop_list().size() - 1))
		return
	if c.has("buy"):
		var id: String = c["id"]
		var price := buy_price(id)
		if gold < price:
			show_toast("Не хватает монет")
		elif bag_full():
			show_toast("Сумки полны")
		else:
			gold -= price
			add_item(id)
			stats["bought"] = stats.get("bought", 0) + 1
			music.play_sfx("coin")
			show_toast("Куплено: " + D.ITEMS[id]["name"])
		return
	if c.has("junk"):
		var v := junk_value()
		gear = gear.filter(func(g): return int(g["r"]) != 0)
		gold += v
		show_toast("Хлам продан: +%d мон." % v)
	elif c.has("g"):
		var g: Dictionary = gear[c["g"]]
		gold += int(g["price"])
		gear.remove_at(c["g"])
		show_toast("Продано: %s (+%d)" % [g["name"], g["price"]])
	else:
		var sid: String = c["id"]
		gold += sell_price(sid)
		if D.ITEMS[sid].get("kind", "") == "goods":
			stats["goods_sold"] = stats.get("goods_sold", 0) + 1
			gain_cxp(1 + sell_price(sid) / 25)
		remove_item(sid)
		show_toast("Продано: %s (+%d)" % [D.ITEMS[sid]["name"], sell_price(sid)])
	music.play_sfx("coin")
	stats["sold"] = stats.get("sold", 0) + 1
	shop_sel = mini(shop_sel, maxi(0, shop_list().size() - 1))


func encounter() -> void:
	var z: String = region(ptile)["enc"]
	if z == "" or is_master_peace():
		return
	var zd: Dictionary = D.ZONES[z]
	var pool: Array = zd["pool"]
	var hunts := D.SIDEQ_ORDER.filter(func(id):
		var task: Dictionary = D.SIDEQ[id]
		return id.begins_with("folklore_") and q(id) == 1 and task["t"] in pool and not sq_ready(id))
	if not hunts.is_empty() and randf() < 0.40:
		start_battle(D.SIDEQ[hunts.pick_random()]["t"], randi_range(zd["lv"][0], zd["lv"][1]), false)
		return
	if lvl >= int(zd["lv"][1]) + 6 and randf() < 0.6:
		if randf() < 0.15:
			show_toast("Мелкая нечисть разбегается при виде героя")
		return
	start_battle(zd["pool"].pick_random(), randi_range(zd["lv"][0], zd["lv"][1]), false)


func start_battle(sp_id: String, lv: int, boss: bool, bridge_trial := false) -> void:
	click_path.clear()
	click_talk = NONE_T
	choice = {}
	state = TRANS
	trans_t = 0.0
	battle_zone = "lair" if boss else region(ptile)["bg"]
	music.stop()
	music.play_sfx("encounter")
	pre_enemy = make_enemy(sp_id, lv, boss)
	bridge_lantern_battle = bridge_trial
	if bridge_trial:
		pre_enemy.merge({"name": "Камышовый шмыг", "shiny": false, "el": "nature",
			"weak": weak_of("nature"), "hp": 14, "mhp": 14, "str": 3.0, "xp": 5, "gold": 3}, true)
	if cine_bat < 2 and cine_ok():
		var big: bool = boss or pre_enemy["mini"]
		var first: bool = D.SPECIES[sp_id].has("lore") and not known.has("lore:" + sp_id)
		var dur := 4.5 if big else (3.4 if first else 1.5)
		if cine_bat == 1:
			dur = 2.2 if big else (2.0 if first else 0.9)
		await get_tree().create_timer(0.35).timeout
		music.play("boss" if big else "battle")
		play_cine({"kind": "b_intro", "mode": "full", "dur": dur, "e": pre_enemy, "first": first, "cb": func(): enter_battle(sp_id, lv, boss)})
		return
	await get_tree().create_timer(0.7).timeout
	enter_battle(sp_id, lv, boss)



func mon_tex(e: Dictionary) -> Texture2D:
	var species: Dictionary = D.SPECIES[e["sp"]]
	var element: String = e.get("el", species["elems"][0])
	var tint := Color.WHITE
	if element != species["elems"][0] and not species.has("color"):
		tint = Color(D.ELEM[element][2]).lightened(0.25)
	return painted.monster(e["sp"], e.get("shiny", false), tint)

func make_enemy(sp_id: String, lv: int, boss: bool) -> Dictionary:
	var s: Dictionary = D.SPECIES[sp_id]
	var el: String = s["elems"].pick_random()
	var mini: bool = s.get("mini", false)
	var shiny := not boss and not mini and randf() < 1.0 / 30.0
	var f := 1.0 if (boss or mini) else 1.0 + 0.3 * (lv - 1)
	var g := 1.0 if (boss or mini) else 1.0 + 0.16 * (lv - 1)
	var m := 1.3 if shiny else 1.0
	var gnd: String = s.get("g", "m")
	var nm: String = s["name"] if (boss or mini) else "%s %s" % [adj_g(D.ELEM[el][1], gnd), s["name"].to_lower()]
	if shiny:
		nm = adj_g("Сияющий", gnd) + " " + nm.to_lower()
	var e := {"sp": sp_id, "name": nm, "el": el, "lvl": lv, "boss": boss, "shiny": shiny,
		"mhp": int(s["hp"] * f * m), "str": s["str"] * g * m, "agi": s["agi"] + 0.4 * (lv - 1),
		"def": s["def"] * g, "xp": int(s["xp"] * (3 if mini else lv) * (3 if shiny else 1)), "gold": int(s["gold"] * lv * (2 if shiny else 1)),
		"skill": s["skill"], "st": {}, "charging": false, "enraged": false,
		"mini": mini, "f": gnd == "f", "soft": s.get("soft", false), "weak": weak_of(el), "broken": 0}
	e["msh"] = 7 if boss else (5 if mini else clampi(2 + lv / 4, 2, 5))
	e["sh"] = e["msh"]
	e["hp"] = e["mhp"]
	return e


func enter_battle(sp_id: String, lv: int, boss: bool) -> void:
	rage = 0.0
	enemy = pre_enemy if (not pre_enemy.is_empty() and pre_enemy["sp"] == sp_id) else make_enemy(sp_id, lv, boss)
	pre_enemy = {}
	b_out = ""
	mon_tex(enemy)
	last_act = ""
	state = BATTLE
	intro_t = 0.0
	hp_shown = hp
	ehp_shown = enemy["hp"]
	hp_ghost = hp
	ehp_ghost = enemy["hp"]
	win_t = -10.0
	win_icons = []
	round_n = 0
	battle_over = false
	enemy_gone = false
	took_dmg = false
	dissolver.visible = false
	bmenu = ""
	stats["battles"] += 1
	music.play("boss" if (boss or enemy["mini"]) else "battle")
	if boss or enemy["mini"]:
		bq = ["%s преграждает путь!" % enemy["name"]]
	else:
		bq = ["На тебя напал%s %s (ур. %d)!" % [ge("", "а"), enemy["name"], lv]]
		if enemy["shiny"]:
			bq.append("✦ Редкий сияющий монстр! ✦")
	if D.SPECIES[sp_id].has("lore") and not known.has("lore:" + sp_id):
		known["lore:" + sp_id] = true
		bq.append("Легенда. " + D.SPECIES[sp_id]["lore"])
	run_q()


# очередь: строка — сообщение; Callable — действие (вернёт паузу в секундах или массив новых шагов)
func run_q() -> void:
	while bq.size() > 0:
		var step = bq.pop_front()
		if step is String:
			say(step, run_q)
			return
		var r = step.call()
		if r is Array:
			for i in range(r.size() - 1, -1, -1):
				bq.push_front(r[i])
		elif (r is float or r is int) and r > 0:
			get_tree().create_timer(r).timeout.connect(run_q, CONNECT_ONE_SHOT)
			return
	if state != BATTLE:
		return
	if battle_over:
		leave_battle()
	else:
		bmenu = "main"
		bsel = 0


func blist() -> Array:
	if bmenu == "magic":
		return spells
	if bmenu == "item":
		var l := inv.keys().filter(func(id): return D.ITEMS[id].get("kind", "") in ["heal", "mana", "cure", "full", "bomb", "escape", "tame"])
		l.sort_custom(func(a, b): return item_rank(a) < item_rank(b) or (item_rank(a) == item_rank(b) and a < b))
		return l
	return BMAIN


# ---------- лавка ----------


func battle_input(dir: String, ok: bool, back: bool) -> void:
	var lst := blist()
	if bmenu == "main":
		if dir == "left" or dir == "right":
			bsel = mini(bsel ^ 1, lst.size() - 1)
		elif dir == "up":
			bsel = posmod(bsel - 2, 6) if bsel >= 2 else bsel
		elif dir == "down":
			bsel = mini(bsel + 2, lst.size() - 1) if bsel + 2 < 6 else bsel
		if dir != "":
			music.play_sfx("cursor")
		if ok:
			music.play_sfx("select")
			match bsel:
				0:
					do_round(act_attack)
				1:
					bmenu = "magic"
					bsel = 0
				2:
					bmenu = "item"
					bsel = 0
				3:
					defending = true
					do_round(act_defend)
				4:
					do_round(act_run)
				5:
					if rage >= 100.0:
						do_round(act_limit)
					else:
						show_toast("Ярость ещё не накоплена")
		return
	if back:
		bmenu = "main"
		bsel = 1 if lst == spells else 2
		music.play_sfx("cursor")
		return
	if lst.is_empty():
		return
	if dir == "up" or dir == "down":
		bsel = posmod(bsel + (1 if dir == "down" else -1), lst.size())
		music.play_sfx("cursor")
	elif ok:
		var id: String = lst[bsel]
		if bmenu == "magic":
			if mp < D.SPELLS[id]["mp"]:
				music.play_sfx("miss")
				show_toast("Не хватает MP")
				return
			do_round(func(): return act_spell(id))
		else:
			do_round(func(): return act_item(id))


func do_round(action: Callable) -> void:
	bmenu = ""
	round_n += 1
	var hero_first: bool = speed() + randf() * 4.0 >= enemy["agi"] + randf() * 4.0
	if hero_first:
		bq = [func(): return hero_phase(action), enemy_phase, end_round]
	else:
		bq = [enemy_phase, func(): return hero_phase(action), end_round]
	run_q()


func hero_phase(action: Callable) -> Array:
	if battle_over or hp <= 0:
		return []
	if hst.has("sleep"):
		hst["sleep"] -= 1
		last_act = ""
		if hst["sleep"] <= 0:
			hst.erase("sleep")
			return ["Герой просыпается, но ход упущен!"]
		return ["Герой крепко спит…"]
	return action.call()


func edef() -> float:
	return enemy["def"] * (1.8 if enemy["st"].has("shell") else 1.0) * (0.5 if enemy["st"].has("hex") else 1.0)


func weapon_el() -> String:
	var w: Dictionary = equip.get("weapon", {})
	return w.get("el", "none")


func weak_of(el: String) -> Array:
	var w := []
	for a in D.STRONG:
		if el in D.STRONG[a]:
			w.append(a)
	return w


func esize() -> int:
	return 96 if enemy["boss"] else (80 if enemy["mini"] else 64)


func combo_for(cur: String) -> Dictionary:
	var key := last_act + ">" + cur
	if not D.COMBOS.has(key):
		return {}
	known["combo:" + key.replace("inferno", "spark")] = true
	return D.COMBOS[key]


func is_weak(el: String, phys: bool) -> bool:
	return (phys and enemy["soft"]) or (el in enemy["weak"])


func hit_steps(dmg: int, cr: bool, el: String, phys: bool, extra := 0, legacy_impact := true) -> Array:
	var out: Array = [func(): return hit_enemy(int(dmg * (1.8 if enemy["broken"] > 0 else 1.0)), cr, el, legacy_impact)]
	var weak := is_weak(el, phys)
	if weak or extra > 0:
		out.append(func(): return shield_hit(el, phys, (1 if weak else 0) + extra))
	return out


func shield_hit(el: String, phys: bool, n: int) -> Array:
	var ek: String = enemy["sp"] + ":" + enemy["el"]
	if phys and enemy["soft"]:
		known[ek + ":phys"] = true
	if el in enemy["weak"]:
		known[ek + ":" + el] = true
	if enemy["hp"] <= 0 or enemy["broken"] > 0:
		return []
	popup("СЛАБОСТЬ", Vector2(232, 30), Color("#ffd040"))
	enemy["sh"] = maxi(0, enemy["sh"] - n)
	if enemy["sh"] > 0:
		return []
	enemy["broken"] = 2
	rage = minf(100.0, rage + 15.0)
	magic_animation.play("ward", ENEMY_C, ENEMY_C, t, 0.64, 0.78)
	music.play_sfx("crit")
	return ["ПРОБИТИЕ! %s теряет защиту и получает двойной урон!" % enemy["name"]]


func pet_on_hit(dmg: int) -> Array:
	var out: Array = []
	var pz := pet_bonus("poison")
	if pz > 0.0:
		out.append(func(): return enemy_status("poison", 3, "Питомец отравляет врага!", pz) if not enemy["st"].has("poison") else [])
	var dr := pet_bonus("drain")
	if dr > 0.0:
		out.append(func(): return heal_fx(maxi(1, int(dmg * dr)), 0) if enemy["hp"] >= 0 and hp > 0 else 0.0)
	return out


func try_tame(bonus := 0.0) -> Array:
	if enemy["boss"] or enemy["mini"]:
		return ["%s не поддаётся приручению!" % enemy["name"]]
	if pets.size() >= 8:
		return ["У тебя уже 8 питомцев — больше не поместится."]
	var chance := clampf((1.0 - float(enemy["hp"]) / enemy["mhp"]) * 0.75 + (0.3 if enemy["broken"] > 0 else 0.0) + bonus, 0.05, 0.95)
	if randf() > chance:
		return ["%s нюхает лакомство… и отворачивается!" % enemy["name"]]
	pets.append({"sp": enemy["sp"], "el": enemy["el"], "name": enemy["name"], "xp": 0})
	if pet_i < 0:
		pet_i = pets.size() - 1
	battle_over = true
	b_out = "tame"
	if bridge_lantern_battle:
		after_battle = func(): find_bridge_lantern_clue(true)
	stats["tamed"] = stats.get("tamed", 0) + 1
	music.play("victory")
	return ["%s съедает лакомство и становится твоим питомцем!" % enemy["name"],
		"Выбрать активного питомца: Esc → Питомцы. " + D.PETS[enemy["sp"]]["desc"]]


func act_limit() -> Array:
	stats["limit"] = stats.get("limit", 0) + 1
	rage = 0.0
	last_act = ""
	var el := weapon_el()
	var out: Array = ["ЯРОСТЬ! Герой обрушивает Туманный разрез!", func(): return limit_fx()]
	for i in 3:
		out.append(func(): return limit_hit(el))
	out.append(check_enemy)
	return out


func limit_hit(el: String) -> Array:
	if enemy["hp"] <= 0:
		return []
	var m := D.mult(el, enemy["el"]) if el != "none" else 1.0
	var dmg := maxi(1, int(round((atk() * 1.1 + matk() * 0.6) * randf_range(0.9, 1.1) * m - edef() * 0.4)))
	return hit_steps(dmg, false, el, true, 0, false)


func limit_fx() -> float:
	var length := 1.0
	magic_animation.play("rage", HERO_CAST, ENEMY_C, t, length)
	lunge_t = t + 0.20
	music.play_sfx("rage")
	return length * 0.72


func combo_fx(style: String) -> float:
	magic_animation.play(style, ENEMY_C, ENEMY_C, t, 0.58, 0.95)
	music.play_sfx("magic")
	return 0.42


func act_attack() -> Array:
	var combo := combo_for("attack")
	last_act = "attack"
	var el := weapon_el()
	var out: Array = ["Герой атакует!"]
	var weak_shot := 1.0
	if is_ranged():
		var ammo := "arrow" if inv.has("arrow") else ("firearrow" if inv.has("firearrow") else "")
		if ammo == "":
			out = ["Стрел нет — герой бьёт луком, как палкой!"]
			weak_shot = 0.35
		else:
			remove_item(ammo)
			stats["arrows"] = stats.get("arrows", 0) + 1
			if ammo == "firearrow":
				el = "fire"
			out = ["Герой стреляет%s! (стрел осталось: %d)" % [" огненной стрелой" if ammo == "firearrow" else "", inv.get("arrow", 0) + inv.get("firearrow", 0)]]
	if not combo.is_empty():
		out = ["СВЯЗКА: %s!" % combo["name"], func(): return combo_fx("light")]
	elif randf() < 0.05 + enemy["agi"] * 0.008:
		out.append_array([func(): return miss_fx(true), "%s уклоняется!" % enemy["name"]])
		return out
	var cr: bool = combo.get("crit", false) or randf() < crit()
	var m := D.mult(el, enemy["el"]) if el != "none" else 1.0
	var dmg := maxi(1, int(round((atk() * randf_range(0.88, 1.12) - edef() * 0.6) * (1.6 if cr else 1.0) * m * resonance(el) * weak_shot)))
	out.append(func(): return attack_fx())
	out += hit_steps(dmg, cr, el, true, 0 if combo.is_empty() else 1)
	out += pet_on_hit(dmg)
	if cr:
		out.append("Критический удар!")
	out.append(check_enemy)
	return out


func act_defend() -> Array:
	last_act = ""
	mp = mini(max_mp(), mp + 2)
	return ["Герой защищается. (+2 MP)"]


func act_run() -> Array:
	last_act = ""
	if enemy["boss"]:
		return ["%s не даёт сбежать!" % enemy["name"]]
	if lvl >= enemy["lvl"] + 6 or randf() < clampf(0.55 + (speed() - enemy["agi"]) * 0.05, 0.2, 0.95):
		battle_over = true
		b_out = "flee"
		return ["Ты успешно сбежал!"]
	return ["Не удалось сбежать!"]


func act_spell(id: String) -> Array:
	var s: Dictionary = D.SPELLS[id]
	var combo := combo_for(id)
	last_act = id
	last_spell = id
	mp -= s["mp"]
	stats["spells"] += 1
	var el: String = s["el"]
	var style := spell_style(id, el)
	var scale := clampf(0.86 + float(s.get("pow", 0)) / 120.0, 0.86, 1.38)
	var out: Array = ["Герой колдует: %s!" % s["name"]]
	match s["kind"]:
		"dmg":
			var m := D.mult(el, enemy["el"]) if el != "none" else 1.0
			var cm: float = combo.get("mult", 1.0)
			var dfac := 0.0 if combo.get("pierce", false) else 0.3
			var dmg := maxi(1, int(round((s["pow"] + matk() * 1.1) * randf_range(0.9, 1.1) * m * cm * resonance(el) - edef() * dfac)))
			if not combo.is_empty():
				out.append("СВЯЗКА: %s!" % combo["name"])
				out.append(func(): return combo_fx(style))
				if combo.get("pierce", false):
					out.append(func(): return strip_shell())
			var n: int = int(s.get("hits", 1))
			out.append(func(): return spell_fx(style, true, scale))
			for hi in n:
				var part := maxi(1, dmg / n)
				if hi > 0:
					out.append(func(): return spell_fx_small(style, scale))
				out += hit_steps(part, false, el, false, combo.get("shield", 0 if combo.is_empty() else 1) if hi == 0 else 0, false)
			if s.has("drain"):
				var dr := int(dmg * float(s["drain"]))
				out.append(func(): return heal_fx(dr, 0))
				out.append("Герой забирает %d HP." % dr)
			if m > 1.2:
				out.append("Это очень эффективно!")
			elif m < 0.9:
				out.append("Это не очень эффективно…")
			if s.get("poison", false) or combo.get("poison", false):
				out.append(func(): return enemy_status("poison", 3, "%s отравлен%s!" % [enemy["name"], ge("", "а")], 1.0))
			if s.get("burn", false):
				out.append(func(): return enemy_status("poison", 2, "%s горит!" % enemy["name"], 0.7))
			if s.get("hex", false):
				out.append(func(): return enemy_status("hex", 2, "Защита врага ослаблена!", 0.6))
			if s.has("stun") or combo.has("stun"):
				var sc: float = maxf(s.get("stun", 0.0), combo.get("stun", 0.0))
				out.append(func(): return enemy_status("stun", 1, "%s оглуш%s!" % [enemy["name"], ge("ён", "ена")], sc))
			out.append(check_enemy)
		"hex":
			out.append(func(): return spell_fx(style, true, 0.95, "hex"))
			out.append(func(): return strip_shell())
			out.append(func(): return enemy_status("hex", 3, "Порча! Защита врага ×0.5 на 3 хода.", 1.0))
		"charm":
			out.append(func(): return buff_fx("status-sleep", true, 1.0))
			out.append(func(): return enemy_status("stun", 1, "%s засыпает!" % enemy["name"], float(s.get("stun", 0.5))))
		"might":
			out.append(func(): return buff_fx("fighting-power-aura", false, 1.0))
			out.append(func(): return set_might(int(s["pow"]), int(s.get("turns", 3)), s.get("shield", false)))
			out.append("Сила героя растёт: +%d%% на %d хода!" % [int(s["pow"]), int(s.get("turns", 3))])
		"heal":
			var h := int(s["pow"] + matk() * 1.5)
			out.append(func(): return heal_fx(h, 0))
			out.append("Восстановлено %d HP." % mini(h, max_hp()))
		"cure":
			var h2 := mini(max_hp(), int(s["pow"] + matk() * 1.2))
			out.append(func(): return cure_poison())
			out.append(func(): return heal_fx(h2, 0))
			out.append("Яд выведен, восстановлено %d HP." % h2)
		"mana":
			var cost := maxi(1, int(max_hp() * 0.15))
			hp = maxi(1, hp - cost)
			out.append(func(): return heal_fx(0, int(s["pow"])))
			out.append("Ценой %d HP восстановлено %d MP." % [cost, int(s["pow"])])
		"shield":
			var tn := int(s.get("turns", 3))
			out.append(func(): return buff_fx("shield", false, 1.1))
			out.append(func(): return hero_status("shield", tn, "Щит окружает героя на %d хода!" % tn, 1.0))
	return out


func set_might(pw: int, turns: int, sh: bool) -> float:
	hst["might"] = turns
	hst["mighta"] = pw
	if sh:
		hst["shield"] = turns
	return 0.0


func spell_style(id: String, element: String) -> String:
	return "frost" if id in ["water_1", "water_7", "water_8", "water_10", "water_12", "water_13"] else element


func spell_fx_small(el: String, size := 1.0) -> float:
	var point := ENEMY_C + Vector2(10.0 * sin(t * 11.0), -6.0)
	magic_animation.play(el, point, point, t, 0.53, size * 0.75)
	music.play_sfx("magic")
	return 0.25


func act_item(id: String) -> Array:
	var it: Dictionary = D.ITEMS[id]
	last_act = ""
	remove_item(id)
	stats["items"] += 1
	if it["kind"] in ["heal", "full"]:
		stats["potions"] = stats.get("potions", 0) + 1
	var out: Array = ["Герой использует: %s." % it["name"]]
	match it["kind"]:
		"heal":
			out.append(func(): return heal_fx(it["pow"], 0))
		"mana":
			out.append(func(): return heal_fx(0, it["pow"]))
		"full":
			out.append(func(): return heal_fx(max_hp(), max_mp()))
		"cure":
			out.append(func(): return cure_poison())
			out.append("Яд выведен.")
		"bomb":
			var element: String = it.get("el", "fire")
			var dmg := int(it["pow"] * D.mult(element, enemy["el"]))
			out.append(func(): return spell_fx(element, true))
			out += hit_steps(dmg, false, element, false)
			out.append(check_enemy)
		"tame":
			out.append(func(): return try_tame(float(it.get("bonus", 0.0))))
		"escape":
			if enemy["boss"]:
				out.append("Перо не помогает против босса!")
			else:
				battle_over = true
				b_out = "flee"
				out.append("Ты взмываешь в воздух и улетаешь из боя!")
	return out


func cure_poison() -> float:
	hst.erase("poison")
	return 0.0


func hero_status(k: String, v: int, msg: String, chance: float) -> Array:
	if battle_over or hp <= 0 or randf() > chance or (k == "sleep" and hst.has("sleep")):
		return []
	hst[k] = v
	status_animation(k, Vector2(90, 120))
	return [msg]


func enemy_status(k: String, v: int, msg: String, chance: float) -> Array:
	if enemy["hp"] <= 0 or randf() > chance:
		return []
	enemy["st"][k] = v
	status_animation(k, ENEMY_C)
	return [msg]


func status_animation(status: String, at: Vector2) -> void:
	var style: String = {"poison": "nature", "sleep": "sleep", "stun": "light", "burn": "fire",
		"freeze": "frost", "blind": "dark", "slow": "frost", "hex": "dark"}.get(status, "")
	if style != "":
		magic_animation.play(style, at, at, t, 0.65, 0.54, "hex" if status == "hex" else "")


func hstat(k: String, v: int, msg: String, chance := 1.0) -> Callable:
	return func(): return hero_status(k, v, msg, chance)


# ---------- ход врага ----------
func enemy_phase() -> Array:
	if battle_over or enemy["hp"] <= 0 or hp <= 0:
		return []
	var n: String = enemy["name"]
	if enemy["broken"] > 0:
		return ["%s не может прийти в себя после пробития!" % n]
	if enemy["st"].has("stun"):
		enemy["st"].erase("stun")
		return ["%s оглуш%s и пропускает ход!" % [n, ge("ён", "ена")]]
	if enemy["charging"]:
		enemy["charging"] = false
		if defending:
			stats["parry"] = stats.get("parry", 0) + 1
			return ["%s обрушивает СОКРУШЕНИЕ!" % n, func(): return parry_fx(), "ПАРИРОВАНИЕ! Удар отбит — и контратака!"] + strike(0.35) + [func(): return counter_hit(), check_enemy]
		return ["%s обрушивает СОКРУШЕНИЕ!" % n] + strike(2.2)
	var out: Array
	if enemy["boss"]:
		out = boss_ai()
		if enemy["enraged"]:
			out += [func(): return [] if (battle_over or hp <= 0) else (["В ярости он бьёт снова!"] + strike(0.9))]
	elif randf() < (0.5 if enemy["mini"] else 0.35):
		out = skill(enemy["skill"])
	else:
		out = ["%s атакует!" % n] + strike(1.0)
	return out


func strike(mult: float, el := "none", pierce := false) -> Array:
	if randf() < dodge():
		return [func(): return miss_fx(false), "Герой увернулся!"]
	var cr := randf() < 0.06
	var d: float = enemy["str"] * 1.6 * randf_range(0.85, 1.15) * mult - defense() * (0.3 if pierce else 0.6)
	if hst.has("shield"):
		d *= 0.5
	if defending:
		d *= 0.5
	if cr:
		d *= 1.5
	var dmg := maxi(1, int(round(d)))
	var out: Array = []
	if el != "none":
		out.append(func(): return spell_fx(el, false))
	out.append(func(): return hit_hero(dmg, cr, el == "none"))
	if cr:
		out.append("Сокрушительный удар!")
	out.append(check_hero)
	return out


func skill(k: String) -> Array:
	var n: String = enemy["name"]
	match k:
		"spit":
			return ["%s плюётся липкой слизью!" % n] + strike(0.8) + [hstat("slow", 3, "Ловкость героя падает!")]
		"spores":
			return ["%s выпускает облако спор!" % n, hstat("poison", 4, "Герой отравлен!", 0.75)]
		"pollen":
			return ["%s осыпает героя пыльцой…" % n, hstat("sleep", randi_range(1, 2), "Герой засыпает!", 0.55)]
		"shell":
			return ["%s прячется в панцирь!" % n, func(): return enemy_status("shell", 3, "Защита врага растёт!", 1.0)]
		"hypno":
			return ["%s смотрит гипнотическим взглядом…" % n, hstat("sleep", 1, "Герой засыпает!", 0.45)]
		"double":
			return ["%s атакует дважды!" % n] + strike(0.65) + [func(): return [] if (hp <= 0 or battle_over) else strike(0.65)]
		"drain":
			return ["%s впивается и пьёт силы!" % n] + strike(0.9) + [func(): return enemy_heal(0.15)]
		"cast":
			return ["%s колдует: %s!" % [n, D.ELEM[enemy["el"]][0]]] + strike(1.25, enemy["el"], true)
		"venom":
			return ["%s кусает ядовитыми клыками!" % n] + strike(0.9) + [hstat("poison", 4, "Герой отравлен!", 0.6)]
		"smash":
			enemy["charging"] = true
			return ["%s высоко замахивается…" % n] + (["Совет: нажми «Защита» — и будет парирование!"] if stats.get("parry", 0) < 3 else [])
	return ["%s атакует!" % n] + strike(1.0)


func boss_ai() -> Array:
	var n: String = enemy["name"]
	if not enemy["enraged"] and enemy["hp"] < enemy["mhp"] * 0.4:
		enemy["enraged"] = true
		return ["%s впадает в ярость!" % enemy["name"], func(): return buff_fx("fighting-power-aura", true, 1.1)]
	match round_n % 4:
		0:
			return [("%s изрыгает пламя!" if enemy["sp"] == "ashlord" else "%s издаёт туманный вой!") % n] + strike(1.45, enemy["el"], true)
		1:
			return ["%s поглощает свет!" % n] + strike(1.0) + [func(): return enemy_heal(0.06)]
		2:
			return ["Мгла окутывает героя…", hstat("sleep", 1, "Герой засыпает!", 0.4), hstat("slow", 2, "Герой замедлен!")]
	return ["%s атакует!" % n] + strike(1.1)


func enemy_heal(frac: float) -> Array:
	if battle_over or enemy["hp"] <= 0:
		return []
	var h := int(enemy["mhp"] * frac)
	enemy["hp"] = mini(enemy["mhp"], enemy["hp"] + h)
	popup("+%d" % h, Vector2(232, 50), Color("#7af07a"))
	return ["%s восстанавливает %d HP." % [enemy["name"], h]]


func end_round() -> Array:
	defending = false
	if battle_over:
		return []
	var out: Array = []
	var rg := pet_bonus("regen")
	if rg > 0.0 and hp > 0 and hp < max_hp():
		out.append(func(): return heal_fx(maxi(1, int(max_hp() * rg)), 0))
	if hst.has("poison") and hp > 0:
		var d := maxi(1, int(max_hp() * 0.06))
		out += [func(): return hit_hero(d, false), "Яд жжёт героя: −%d HP." % d, check_hero]
	if enemy["st"].has("poison") and enemy["hp"] > 0:
		var d2 := maxi(1, int(enemy["mhp"] * 0.08))
		out += [func(): return hit_enemy(d2, false, "nature"), "%s страдает от яда: −%d HP." % [enemy["name"], d2], check_enemy]
	out.append(tick_status)
	return out


func strip_shell() -> float:
	enemy["st"].erase("shell")
	return 0.0


func tick_status() -> Variant:
	var msg: Array = []
	if enemy["broken"] > 0 and enemy["hp"] > 0:
		enemy["broken"] -= 1
		if enemy["broken"] == 0:
			enemy["sh"] = enemy["msh"]
			msg.append("%s восстанавливает защиту." % enemy["name"])
	for k in ["slow", "shield", "poison", "might"]:
		if hst.has(k):
			hst[k] -= 1
			if hst[k] <= 0:
				hst.erase(k)
				if k == "might":
					hst.erase("mighta")
					msg.append("Сила героя иссякла.")
	for k in ["shell", "poison", "hex"]:
		if enemy["st"].has(k):
			enemy["st"][k] -= 1
			if enemy["st"][k] <= 0:
				enemy["st"].erase(k)
	return msg


func check_enemy() -> Array:
	if enemy["hp"] > 0 or battle_over:
		return []
	battle_over = true
	b_out = "win"
	last_kill = enemy["sp"]
	if bridge_lantern_battle:
		after_battle = find_bridge_lantern_clue
	stats["wins"] += 1
	var out: Array = [func(): return enemy_die_fx(), "%s повержен%s!" % [enemy["name"], ge("", "а")]]
	if enemy["boss"] and enemy["sp"] == "ashlord":
		flags["ashlord"] = true
		quests["main2"] = 2
		npcs = npcs.filter(func(n): return n["id"] != "ashlord")
		out.append(func(): return play_music("victory"))
		var lg2 := roll_gear()
		out.append(func(): return loot_gear(lg2))
		out.append("Добыча: [%s] %s" % [D.RAR[lg2["r"]][0], lg2["name"]])
		after_battle = mila_reunion
	elif enemy["boss"]:
		boss_defeated = true
		if flags.has("dawn"):
			stats["two_paths"] = 1
		npcs = npcs.filter(func(n): return n["id"] != "boss" and n["id"] != "gate")
		win_icons = []
		out.append(func(): return victory_fx())
		var lg := roll_gear()
		out.append(func(): return loot_gear(lg))
		out.append("Добыча: [%s] %s" % [D.RAR[lg["r"]][0], lg["name"]])
		after_battle = func(): say(["Когда Мара рассеивается, на камне проступают три волны. Рядом красной ниткой прихвачена страница из Милыных записей.",
			"На полях её рукой написано, что путь знака лежит на восток и что жители могли не знать, куда она ушла.",
			"У Гольшан теперь открыта восточная дорога. Спроси в Лынтупах, видели ли там Милу."])
	else:
		var sp: String = enemy["sp"]
		if enemy["shiny"]:
			flags["shiny_won"] = true
			stats["shiny"] = stats.get("shiny", 0) + 1
		kills["k_" + sp] = kills.get("k_" + sp, 0) + 1
		wear_gear()
		if sp == "golem" or sp == "cgolem":
			kills["golem"] = kills.get("golem", 0) + 1
		out.append(func(): return victory_fx())
		out.append("Получено: %d опыта и %d монет." % [enemy["xp"], enemy["gold"]])
		out.append(gain)
		if not pet().is_empty():
			pet()["xp"] = int(pet()["xp"]) + 1
		var drops := []
		if enemy["mini"]:
			flags[sp] = true
			npcs = npcs.filter(func(n): return n["id"] != sp)
			drops.append("heart" if sp == "cgolem" else "lantern")
		else:
			var drop := roll_drop()
			if drop != "":
				drops.append(drop)
			var s: Dictionary = D.SPECIES[sp]
			if randf() < 0.025:
				drops.append("rscroll")
			for xd in D.EXTRA_DROPS.get(sp, []):
				if randf() < float(xd[1]):
					drops.append(xd[0])
			if s.has("mat") and randf() < 0.5:
				drops.append(s["mat"])
			if D.ITEMS.has("core_" + enemy["el"]) and randf() < 0.18:
				drops.append("core_" + enemy["el"])
			if randf() < 0.03:
				drops.append(["pouch", "pouch", "satchel", "satchel", "pack", "silkbag"].pick_random())
		win_icons = []
		for dd in drops:
			win_icons.append([item_icon(dd), 1])
		if not drops.is_empty():
			var names := []
			for dd in drops:
				names.append(D.ITEMS[dd]["name"])
			out.append(func(): return give_all(drops))
			out.append("Найдено: %s!" % ", ".join(names))
		var gd := roll_gear()
		if not gd.is_empty():
			win_icons.append([gear_icon(gd), int(gd["r"])])
			out.append(func(): return loot_gear(gd))
			out.append("Добыча: [%s] %s" % [D.RAR[gd["r"]][0], gd["name"]])
		var sg := roll_set()
		if not sg.is_empty():
			win_icons.append([gear_icon(sg), 5])
			out.append(func(): return loot_gear(sg))
			out.append("Вещь из комплекта: %s!" % sg["name"])
	return out


func mila_reunion() -> void:
	say(["Когда гаснет пламя Цмока, за каменной аркой раздаётся знакомый голос. Мила трижды стучит в кладку, как стучала когда-то в твоё окно.",
		"Мила: Я пыталась зажечь огонь, чтобы люди увидели дорогу из тумана. Когда Цмок перекрыл выход, я оставляла знаки там, где их не смоет дождём.",
		"Она протягивает тебе огарок свечи. Ты достаёшь красную нитку и видишь, что на её дорожной тетради не хватает такой же.",
		"Мила: Пойдём домой? Хочу услышать, что ты нашёл по дороге.",
		"На рассвете вы вместе выходите из Крево. В Вязынке у переправы всё ещё горит свет."])


func victory_fx() -> float:
	music.play("victory")
	win_t = t
	return 0.0


func draw_victory() -> void:
	var a := t - win_t
	if a > 3.2 or a < 0.0:
		return
	var fade := clampf((3.2 - a) / 0.4, 0.0, 1.0)
	var c := Vector2(232, 62)
	for i in 12:
		var ang := TAU * i / 12.0 + t * 0.6
		var ln := 26.0 + 10.0 * sin(t * 3.0 + i)
		draw_line(c + Vector2(cos(ang), sin(ang)) * 10.0, c + Vector2(cos(ang), sin(ang)) * ln, Color(1, 0.9, 0.4, 0.35 * fade), 2.0)
	var sc := 1.0 + 0.6 * clampf(1.0 - a / 0.2, 0.0, 1.0)
	var sz := int(16 * sc)
	otxt(c + Vector2(-80, 5), "ПОБЕДА!", sz, Color("#ffe060").lerp(Color.WHITE, 0.5 + 0.5 * sin(t * 10.0)) * Color(1, 1, 1, fade), HORIZONTAL_ALIGNMENT_CENTER, 160)
	if win_icons.is_empty():
		return
	var n := mini(win_icons.size(), 7)
	var w := n * 18.0 + 4
	var x0 := roundf(232 - w / 2)
	var r := Rect2(x0, 74, w, 20)
	draw_rect(r.grow(1), Color(0.08, 0.06, 0.12, 0.85 * fade))
	draw_rect(r, Color(0.2, 0.17, 0.28, 0.85 * fade))
	for i in n:
		var pop := clampf((a - 0.3 - i * 0.12) / 0.15, 0.0, 1.0)
		if pop <= 0.0:
			continue
		var ic: Array = win_icons[i]
		var pos := Vector2(x0 + 3 + i * 18, 77 - (1.0 - pop) * 6)
		draw_rect(Rect2(pos, Vector2(16, 16)), Color(BORDER[clampi(int(ic[1]), 0, BORDER.size() - 1)], fade), false, 1.0)
		draw_texture_rect(ic[0], Rect2(pos + Vector2.ONE, Vector2(14, 14)), false, Color(1, 1, 1, fade))


func play_music(n: String) -> float:
	music.play(n)
	return 0.0


func give_all(ids: Array) -> float:
	for id in ids:
		add_item(id)
	music.play_sfx("coin")
	return 0.0


func give(id: String) -> float:
	add_item(id)
	music.play_sfx("coin")
	return 0.0


func roll_drop() -> String:
	var r := randf()
	if enemy["shiny"]:
		return ["belt", "ring", "amulet", "hipotion"].pick_random()
	if r < 0.22:
		return "potion"
	if r < 0.30:
		return "ether"
	if r < 0.35:
		return "antidote"
	if r < 0.38:
		return "bomb"
	if r < 0.40:
		return ["hipotion", "feather"].pick_random()
	return ""


func gain() -> Array:
	xp += int(enemy["xp"] * (3 if auto and boss_defeated else 1) * (1.1 if rested > 0 else 1.0))
	gold += enemy["gold"]
	var out: Array = []
	if not took_dmg and not enemy["boss"]:
		xp += int(enemy["xp"] * 0.25)
		gold += int(enemy["gold"] * 0.25)
		stats["flawless"] = stats.get("flawless", 0) + 1
		out.append("Чистая победа — ни царапины! +25% опыта и монет.")
	for nk in nodes:
		if int(nodes[nk]["cd"]) > 0:
			nodes[nk]["cd"] = int(nodes[nk]["cd"]) - 1
	if rested > 0:
		rested -= 1
		if rested == 0:
			fed = false
			hp = mini(hp, max_hp())
			out.append("Бодрость прошла. Пора бы домой — выспаться.")
	if home_up.has("garden"):
		crop_wins += 1
		if crop_wins >= 4:
			crop_wins = 0
			crop = mini(8, crop + 1)
	while xp >= xp_next():
		xp -= xp_next()
		lvl += 1
		statp += 3
		sp += 1
		hp = max_hp()
		mp = max_mp()
		music.play_sfx("levelup")
		out.append("Новый уровень %d! +3 очка характеристик, +1 очко магии. (Esc → меню)" % lvl)
	return out


func check_hero() -> Array:
	if hp > 0 or battle_over:
		return []
	battle_over = true
	b_out = "lose"
	stats["deaths"] += 1
	after_battle = respawn
	return ["Герой теряет сознание…"]


func leave_battle() -> void:
	rage = 0.0
	if b_out != "" and cine_bat < 2 and cine_ok() and not enemy.is_empty():
		var kind: String = {"win": "b_win", "flee": "b_flee", "lose": "b_lose", "tame": "b_tame"}[b_out]
		var big: bool = enemy["boss"] or enemy["mini"]
		var dur: float = {"b_win": 4.5 if big else 1.8, "b_flee": 1.5, "b_lose": 2.6, "b_tame": 2.8}[kind]
		if cine_bat == 1:
			dur = minf(dur, 2.4 if big else 1.1)
		b_out = ""
		play_cine({"kind": kind, "mode": "full", "dur": dur, "e": enemy.duplicate(), "icons": win_icons.duplicate(),
			"xp": int(enemy["xp"]) if kind == "b_win" else 0, "gold": int(enemy["gold"]), "cb": leave_battle_now})
		return
	b_out = ""
	leave_battle_now()


func leave_battle_now() -> void:
	rage = 0.0
	bridge_lantern_battle = false
	state = WORLD
	bmenu = ""
	hst.erase("sleep")
	hst.erase("slow")
	hst.erase("shield")
	steps_since = 0
	particles = particles.filter(func(pp): return pp["w"])
	popups.clear()
	music.cur = ""
	music.play(zone_music(zone_of(ptile)))
	if after_battle.is_valid():
		var cb := after_battle
		after_battle = Callable()
		cb.call()


func respawn() -> void:
	home_pt = HOME_BED
	ptile = home_pt
	click_path.clear()
	face = "up"
	moving = false
	hp = max_hp()
	mp = max_mp()
	hst.clear()
	rage = 0.0
	gold = gold / 2
	zone = zone_of(ptile)
	cam = cam_target()
	music.play(zone_music(zone))
	rested = 0
	fed = false
	fade_t = t
	say(["Ты очнулся дома, в своей кровати. Голова гудит…", "Половина монет потеряна. Отдохни — и снова в путь."])


# ---------- эффекты ----------
func spawn(pos: Vector2, n: int, col: Color, spd := 40.0, life := 0.6, grav := 60.0, size := 1.0, world := true) -> void:
	for i in n:
		particles.append({"p": pos, "v": Vector2.from_angle(randf() * TAU) * randf_range(0.3, 1.0) * spd,
			"life": life * randf_range(0.6, 1.0), "max": life, "c": col, "g": grav, "s": size, "w": world})


func update_particles(delta: float) -> void:
	for pp in particles:
		pp["p"] += pp["v"] * delta
		pp["v"].y += pp["g"] * delta
		pp["life"] -= delta
	particles = particles.filter(func(pp): return pp["life"] > 0)
	popups = popups.filter(func(pp): return t - pp["t"] < 1.0)
	fxs = fxs.filter(func(f): return t - f["t"] < f["d"])


func popup(s: String, pos: Vector2, col: Color, big := false) -> void:
	popups.append({"s": s, "p": pos + Vector2(randf_range(-6, 6), 0), "t": t, "c": col, "big": big, "vx": randf_range(-14, 14)})


func hit_enemy(dmg: int, cr: bool, el: String, legacy_impact := true) -> float:
	enemy["hp"] = maxi(0, enemy["hp"] - dmg)
	blink_t = t
	if cr:
		stats["crits"] = stats.get("crits", 0) + 1
		rage = minf(100.0, rage + 4.0)
	var col := Color(D.ELEM[el][2]) if el != "none" else Color("#fff2c0")
	if legacy_impact:
		vfx("crit-hit" if cr else "hit-spark", ENEMY_C + Vector2(randf_range(-8, 8), randf_range(-6, 6)), {"sc": 1.0 if cr else 1.3})
		spawn(Vector2(232, 72), 14 if cr else 8, col, 70.0, 0.5, 40.0, 1.5, false)
	popup(str(dmg), Vector2(232, 46), Color("#ffe14a") if cr else Color.WHITE, cr)
	if cr:
		shockwave(ENEMY_C, 0.014, 0.4)
		hitstop(90)
		ca_t = t
		bshake(3.0)
	elif dmg * 4 >= int(enemy["mhp"]):
		bshake(2.0)
		hitstop(45)
	if enemy["hp"] > 0:
		try_bark(0.12)
	music.play_sfx("crit" if cr else "hit")
	return 0.45


func hit_hero(dmg: int, cr: bool, legacy_impact := true) -> float:
	elunge_t = t
	hp = maxi(0, hp - dmg)
	took_dmg = true
	rage = minf(100.0, rage + dmg * 90.0 / max_hp())
	shake_t = t
	if cr or dmg * 5 >= max_hp():
		bshake(3.5 if cr else 2.0)
		ca_t = t
		if cr:
			hitstop(80)
	if legacy_impact:
		vfx("crit-hit" if cr else "hit-spark", HERO_HIT + Vector2(randf_range(-6, 6), randf_range(-4, 4)), {"sc": 1.0 if cr else 1.3})
		spawn(Vector2(80, 110), 8, Color("#ff6a5a"), 60.0, 0.5, 40.0, 1.5, false)
	popup(str(dmg), Vector2(150, 92), Color("#ff8a7a"))
	try_bark(0.12)
	music.play_sfx("crit" if cr else "hit")
	return 0.45


func heal_fx(h: int, m: int) -> float:
	hp = mini(max_hp(), hp + h)
	mp = mini(max_mp(), mp + m)
	var col := Color("#9af07a") if h > 0 else Color("#7ab8ff")
	var center := Vector2(88, 119)
	magic_animation.play("heal" if h > 0 else "mana", center, center, t, 0.9, 0.9)
	popup("+%d" % (h if h > 0 else m), Vector2(150, 92), col)
	music.play_sfx("heal")
	return 0.5


func spell_fx(el: String, at_enemy: bool, size := 1.0, form := "") -> float:
	var source := HERO_CAST if at_enemy else ENEMY_C
	var target := ENEMY_C if at_enemy else HERO_HIT
	var length: float = {"fire": 0.91, "water": 0.88, "frost": 0.92, "nature": 0.96, "storm": 0.81,
		"stone": 0.97, "dark": 0.97, "light": 0.91}.get(el, 0.88)
	if at_enemy:
		cast_t = t
	magic_animation.play(el, source, target, t, length, size, form)
	music.play_sfx("magic")
	return length * 0.80


func buff_fx(id: String, on_enemy: bool, d := 0.9) -> float:
	var c0 := Vector2(232, 104) if on_enemy else Vector2(90, 138)
	var style: String = {"stat-down": "dark", "status-sleep": "sleep", "fighting-power-aura": "might", "shield": "ward"}.get(id, "ward")
	magic_animation.play(style, c0 - Vector2(0, 15), c0 - Vector2(0, 15), t, d)
	music.play_sfx("magic")
	return 0.5


func miss_fx(at_enemy: bool) -> float:
	vfx("miss", Vector2(232, 100) if at_enemy else Vector2(96, 132))
	popup("Мимо", Vector2(232, 46) if at_enemy else Vector2(150, 92), Color("#d0d0e0"))
	music.play_sfx("miss")
	return 0.3


func enemy_die_fx() -> float:
	vfx("faint-vanish", Vector2(232, 104), {"sc": 1.4})
	vfx("normal-impact-burst", ENEMY_C)
	start_dissolve()
	shockwave(ENEMY_C, 0.02 if enemy["boss"] or enemy["mini"] else 0.012, 0.5)
	slowmo(0.35, 320 if enemy["boss"] else 200)
	enemy_gone = true
	spawn(Vector2(232, 72), 40, Color(D.ELEM[enemy["el"]][2]), 90.0, 0.9, 20.0, 2.0, false)
	music.play_sfx("down")
	return 0.6


# =====================================================================
# СОХРАНЕНИЕ
func save_game() -> void:
	if auto:
		return
	var d := {"lvl": lvl, "xp": xp, "statp": statp, "sp": sp, "st": st, "hp": hp, "mp": mp, "gold": gold,
		"inv": inv, "equip": equip, "gear": gear, "bags": bags, "spells": spells, "schools": schools, "boss": boss_defeated, "flags": flags, "pos": [ptile.x, ptile.y],
		"quests": quests, "kills": kills, "known": known, "rage": rage, "pets": pets, "pet_i": pet_i, "rep": rep, "home": [home_pt.x, home_pt.y], "stash": stash, "stash_gear": stash_gear, "home_up": home_up, "rested": rested, "fed": fed, "crop": crop, "crop_wins": crop_wins, "nodes": nodes_save(), "stats": stats, "ach": ach, "name": hero_name, "mode": mode, "day": day, "cxp": cxp, "beds": beds_save(), "hive_n": hive_n, "coop_n": coop_n, "v": 6}
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(d))
		has_save = true


func load_game() -> void:
	var d = JSON.parse_string(FileAccess.get_file_as_string(SAVE_PATH))
	if not (d is Dictionary):
		return
	lvl = int(d["lvl"])
	hero_name = String(d.get("name", "Ян"))
	xp = int(d["xp"])
	statp = int(d["statp"])
	sp = int(d["sp"])
	for k in st:
		st[k] = int(d["st"][k])
	gold = int(d["gold"])
	inv = {}
	gear = []
	equip = empty_equip()
	for k in d["inv"]:
		if not D.ITEMS.has(k):
			continue
		if D.ITEMS[k].has("slot"):
			add_item(k, int(d["inv"][k]))
		else:
			inv[k] = int(d["inv"][k])
	for g in d.get("gear", []):
		gear.append(norm_gear(g))
	var eq: Dictionary = d["equip"]
	for s in eq:
		var v = eq[s]
		if v is String:
			if v != "" and D.ITEMS.has(v):
				var g := gear_from_id(v)
				if equip[g["slot"]].is_empty():
					equip[g["slot"]] = g
				else:
					gear.append(g)
		elif v is Dictionary and equip.has(s):
			equip[s] = norm_gear(v)
	bags = ["", "", "", ""]
	var bl: Array = d.get("bags", [])
	for i in mini(4, bl.size()):
		bags[i] = str(bl[i])
	spells = Array(d["spells"]).filter(func(x): return D.SPELLS.has(x))
	schools = Array(d.get("schools", []))
	boss_defeated = d["boss"]
	flags = d.get("flags", {})
	quests = {}
	for k in d.get("quests", {}):
		quests[k] = int(d["quests"][k])
	kills = {}
	for k in d.get("kills", {}):
		kills[k] = int(d["kills"][k])
	known = d.get("known", {})
	rage = 0.0
	pets = d.get("pets", [])
	pet_i = int(d.get("pet_i", -1))
	ach = d.get("ach", {})
	var sd: Dictionary = d.get("stats", {})
	for k in sd:
		stats[k] = int(sd[k])
	rep = {}
	for k in d.get("rep", {}):
		rep[k] = int(d["rep"][k])
	home_pt = HOME_BED
	stash = {}
	for k in d.get("stash", {}):
		if D.ITEMS.has(k):
			stash[k] = int(d["stash"][k])
	stash_gear = []
	for g in d.get("stash_gear", []):
		stash_gear.append(norm_gear(g))
	home_up = d.get("home_up", {})
	rested = int(d.get("rested", 0))
	fed = bool(d.get("fed", false))
	crop = int(d.get("crop", 0))
	crop_wins = int(d.get("crop_wins", 0))
	mode = String(d.get("mode", "warrior"))
	day = int(d.get("day", 1))
	cxp = int(d.get("cxp", 0))
	hive_n = int(d.get("hive_n", 0))
	coop_n = int(d.get("coop_n", 0))
	beds = {}
	var bd: Dictionary = d.get("beds", {})
	for bk in bd:
		var xy := String(bk).split(",")
		beds[Vector2i(int(xy[0]), int(xy[1]))] = {"seed": String(bd[bk][0]), "stage": int(bd[bk][1])}
	build_home_room()
	var ns: Dictionary = d.get("nodes", {})
	for nk in nodes:
		nodes[nk]["cd"] = int(ns.get("%d,%d" % [nk.x, nk.y], 0))
	compute_keys()
	ptile = Vector2i(int(d["pos"][0]), int(d["pos"][1]))
	hp = clampi(int(d["hp"]), 1, max_hp())
	mp = clampi(int(d["mp"]), 0, max_mp())
	set_npcs()
	place_folklore_books()


func txt(pos: Vector2, s: String, size := 9, col := INK, align := HORIZONTAL_ALIGNMENT_LEFT, w := -1.0) -> void:
	draw_string(font, pos, s, align, w, size, col)


func otxt(pos: Vector2, s: String, size: int, col: Color, align := HORIZONTAL_ALIGNMENT_LEFT, w := -1.0) -> void:
	draw_string_outline(font, pos, s, align, w, size, 3, INK)
	draw_string(font, pos, s, align, w, size, col)


func ell(c: Vector2, r: Vector2, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in 28:
		var a := TAU * i / 28.0
		pts.append(c + Vector2(cos(a) * r.x, sin(a) * r.y))
	draw_colored_polygon(pts, col)


func box(r: Rect2) -> void:
	panel.draw(get_canvas_item(), r)


func bar(pos: Vector2, w: float, ratio: float, col := Color(-1, 0, 0)) -> void:
	ratio = clampf(ratio, 0.0, 1.0)
	if col.r < 0:
		col = Color("#4ac85a") if ratio > 0.5 else (Color("#e8b820") if ratio > 0.2 else Color("#e04a3a"))
	chip.bg_color = Color("#2a2438")
	chip.draw(get_canvas_item(), Rect2(pos, Vector2(w, 5)))
	if ratio > 0:
		chip.bg_color = col
		chip.draw(get_canvas_item(), Rect2(pos + Vector2(1, 1), Vector2((w - 2) * ratio, 3)))


func gbar(pos: Vector2, w: float, ratio: float, ghost: float, col := Color(-1, 0, 0)) -> void:
	bar(pos, w, ratio, col)
	ratio = clampf(ratio, 0.0, 1.0)
	ghost = clampf(ghost, 0.0, 1.0)
	if ghost > ratio + 0.003:
		var x0 := pos.x + 1 + (w - 2) * ratio
		var gw := (w - 2) * (ghost - ratio)
		draw_rect(Rect2(x0, pos.y + 1, gw, 3), Color("#fff0d0") if int(t * 14) % 2 == 0 else Color("#ff7050"))
	if ratio <= 0.25 and ratio > 0.0:
		draw_rect(Rect2(pos, Vector2(w, 5)), Color(1, 0.2, 0.2, 0.35 + 0.35 * sin(t * 9.0)), false, 1.0)


func tag(pos: Vector2, s: String, col: Color) -> float:
	var w := font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 7).x + 6
	chip.bg_color = col
	chip.draw(get_canvas_item(), Rect2(pos, Vector2(w, 9)))
	txt(pos + Vector2(3, 7), s, 7, INK if col.get_luminance() > 0.5 else Color.WHITE)
	return w + 2


func _draw() -> void:
	match state:
		TITLE:
			draw_title()
		WORLD:
			draw_world()
		TRANS:
			draw_world()
			var pr := clampf(trans_t / 0.6, 0, 1)
			for i in 9:
				var w := VW * clampf(pr * 1.5 - i * 0.06, 0, 1)
				var y := i * 20.0
				if i % 2 == 0:
					draw_rect(Rect2(0, y, w, 20), INK)
				else:
					draw_rect(Rect2(VW - w, y, w, 20), INK)
		BATTLE:
			draw_battle()
	if dlg_active:
		draw_dialog()
	elif not choice.is_empty():
		draw_choice()
	if toast != "" and t >= toast_t and t - toast_t < 2.0:
		if toast_achievement != "":
			draw_achievement_toast()
		else:
			var w := font.get_string_size(toast, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x + 14
			var ty := 30.0 if state == WORLD else 6.0
			box(Rect2((VW - w) / 2, ty, w, 15))
			txt(Vector2(0, ty + 11), toast, 8, INK, HORIZONTAL_ALIGNMENT_CENTER, VW)


func draw_achievement_toast() -> void:
	var lift := sin(clampf((t - toast_t) / 0.18, 0.0, 1.0) * PI / 2.0)
	var y := 67.0 + (1.0 - lift) * 5.0
	var frame := Rect2(93, y, 134, 27)
	box(frame)
	var a: Dictionary = ACH[ach_idx[toast_achievement]]
	var theme := achievement_theme(a)
	draw_texture_rect(painted.achievement(theme), Rect2(98, y + 3, 21, 21), false)
	txt(Vector2(121, y + 10), "Достижение  ·  +20 монет", 6, Color("#765038"))
	txt(Vector2(121, y + 21), a["name"], 8, INK, HORIZONTAL_ALIGNMENT_LEFT, 100)


func draw_dialog() -> void:
	var r := Rect2(4, 138, 312, 39)
	box(r)
	if dlg_i < dlg_names.size() and dlg_names[dlg_i] != "":
		name_plate(10, 126, dlg_names[dlg_i], dlg_heads[dlg_i])
	var left := dlg_chars
	var lines: Array = dlg_pages[dlg_i]
	for i in lines.size():
		var l: String = lines[i]
		var n := int(clampf(left, 0, l.length()))
		txt(Vector2(12, 151 + i * 11), l.substr(0, n), 9)
		left -= l.length()
	if dlg_full():
		var by := roundf(sin(t * 7.0) * 1.5)
		draw_colored_polygon(PackedVector2Array([Vector2(302, 168 + by), Vector2(310, 168 + by), Vector2(306, 173 + by)]), INK)
		if dlg_i < dlg_pages.size() - 1:
			txt(Vector2(0, 175), "%d/%d" % [dlg_i + 1, dlg_pages.size()], 6, Color("#8a8098"), HORIZONTAL_ALIGNMENT_RIGHT, 298)


func time_tint() -> Color:
	var m := time_mode
	if m == 0:
		var h: int = Time.get_datetime_dict_from_system()["hour"]
		m = 1 if (h >= 5 and h < 10) else (2 if (h >= 10 and h < 17) else (3 if (h >= 17 and h < 21) else 4))
	return [Color(0, 0, 0, 0), Color(1.0, 0.7, 0.4, 0.12), Color(0, 0, 0, 0), Color(1.0, 0.45, 0.2, 0.2), Color(0.05, 0.08, 0.32, 0.45)][m]


func place_folklore_books() -> void:
	folklore_books.clear()
	if not flags.has("folklore_seed"):
		flags["folklore_seed"] = randi()
	var rng := RandomNumberGenerator.new()
	rng.seed = int(flags["folklore_seed"])
	for area in Folklore.BOOK_SITES:
		var sites: Array = Folklore.BOOK_SITES[area]
		var point: Vector2i = sites[rng.randi_range(0, sites.size() - 1)]
		if not flags.has("folklore_book:" + area):
			folklore_books[point] = area


func folklore_count() -> int:
	return Folklore.BOOK_SITES.keys().filter(func(area): return flags.has("folklore_book:" + area)).size()


func collect_folklore_book(point: Vector2i) -> bool:
	if not folklore_books.has(point):
		return false
	var area: String = folklore_books[point]
	folklore_books.erase(point)
	flags["folklore_book:" + area] = true
	music.play_sfx("coin")
	var count := folklore_count()
	show_toast("Сказка открыта. Esc → Журнал → Книги преданий" if count == Folklore.BOOK_SITES.size()
		else "Книга преданий · %s · %d/%d" % [area, count, Folklore.BOOK_SITES.size()])
	return true


func read_folklore() -> void:
	menu_open = false
	if folklore_count() != Folklore.BOOK_SITES.size():
		var missing := Folklore.BOOK_SITES.keys().filter(func(area): return not flags.has("folklore_book:" + area))
		say("Осталось найти книги в этих краях.\n" + ", ".join(missing), func(): menu_open = true)
		return
	ask("«%s» собралась в одну сказку. На каком языке читать?" % Folklore.TITLE, [
		["Па-беларуску", 0, func(): open_folklore_tale(true)],
		["По-русски", 0, func(): open_folklore_tale(false)],
		["Закрыть книгу", 0, func(): menu_open = true]])


func open_folklore_tale(belarusian: bool) -> void:
	var title := Folklore.TITLE + "\nБеларуская народная казка" if belarusian else "Лёгкий хлеб\nБелорусская народная сказка"
	var story := Folklore.TALE_BE if belarusian else Folklore.TALE
	say([title] + story + [Folklore.SOURCE], func(): menu_open = true)


func draw_world() -> void:
	var c0 := cam
	var x0 := floori(c0.x / 16.0)
	var y0 := floori(c0.y / 16.0)
	var wf := str(int(t * 4) % 4)
	var gf := str(int(t * 2) % 2)
	for j in 13:
		for i in 21:
			var p := Vector2i(x0 + i, y0 + j)
			var k := "tree:0"
			if p.x >= 0 and p.y >= 0 and p.x < MW and p.y < MH:
				k = keys[p.y][p.x]
			if k.begins_with("chest"):
				k = k.replace("@", "1" if flags.has("chest_%d_%d" % [p.x, p.y]) else "0")
			draw_world_tile(k.replace("*", wf).replace("#", gf), p, Vector2(p * 16) - c0)
			if k.begins_with("water") and posmod(p.x * 13 + p.y * 7 + int(t * 1.5) * 5, 11) == 0:
				var sp0 := Vector2(p * 16) - c0 + Vector2(posmod(p.x * 5 + int(t * 1.5), 12) + 2, posmod(p.y * 3 + int(t * 1.5) * 2, 10) + 3)
				draw_rect(Rect2(sp0, Vector2(2, 1)), Color(1, 1, 1, 0.75))
				draw_rect(Rect2(sp0 + Vector2(-2, 2), Vector2(1, 1)), Color(1, 1, 1, 0.4))
			if nodes.has(p) and int(nodes[p]["cd"]) <= 0:
				draw_node(p, Vector2(p * 16) - c0)
			if beds.has(p) or (k == "beacon:1"):
				draw_special(p, Vector2(p * 16) - c0)
			if p == BRIDGE_LANTERN:
				var lamp := Vector2(p * 16) - c0 + Vector2(11, 6)
				var lit := q(BRIDGE_LANTERN_ID) == 2 or (is_master_peace() and flags.has("bridge_lantern_clue"))
				if lit:
					magic_animation.glow(self, lamp, 12, Color("#ffb66d"), 0.53 + 0.11 * sin(t * 7.0))
				draw_texture_rect(painted.item("lantern"), Rect2(lamp - Vector2(4, 5), Vector2(8, 10)), false,
					Color.WHITE if lit else Color("#8c8790"))
			if folklore_books.has(p):
				var center := Vector2(p * 16) - c0 + Vector2(8, 11)
				var glimmer := 0.47 + 0.22 * sin(t * 3.2 + p.x)
				magic_animation.glow(self, center, 8, Color("#ffd996"), glimmer)
				draw_texture_rect(painted.sheet("folklore_book"), Rect2(center - Vector2(5, 6), Vector2(10, 10)), false)
	var objs := []
	for h in houses:
		objs.append([(h["y"] + h["h"]) * 16, 0, h])
	for n in npcs:
		objs.append([npc_px(n).y + 16, 1, n])
	objs.append([player_px().y + 16.5, 2, null])
	if not pet().is_empty() and state == WORLD:
		objs.append([player_px().y + 16.0, 3, null])
	objs.sort_custom(func(a, b): return a[0] < b[0])
	for o in objs:
		match o[1]:
			0:
				draw_painted_house(o[2], c0)
			1:
				draw_npc(o[2], c0)
			2:
				draw_player(c0)
			3:
				var ptx := painted.monster(pet()["sp"])
				var behind := player_px() - Vector2(VEC[face]) * 13.0 + Vector2(4 if face == "up" or face == "down" else 0, 2)
				ell(behind - c0 + Vector2(8, 15), Vector2(5, 1.8), Color(0, 0, 0, 0.22))
				draw_texture_rect(ptx, Rect2(behind - c0 + Vector2(-1, -3 - abs(sin(t * 6.0)) * 1.5), Vector2(18, 19)), false)
	for pp in particles:
		if pp["w"]:
			var a: float = clampf(pp["life"] / pp["max"], 0, 1)
			draw_rect(Rect2(pp["p"] - c0, Vector2.ONE * pp["s"]), Color(pp["c"], a))
	if not fishing.is_empty():
		var fp: Vector2 = Vector2(fishing["pos"] * 16) - c0 + Vector2(8, 9 + sin(t * 4) * 1.0)
		draw_line(player_px() - c0 + Vector2(8, 4), fp, Color(1, 1, 1, 0.6), 1.0)
		draw_circle(fp, 2.5, Color("#f04040"))
		draw_circle(fp + Vector2(0, -1), 1.2, Color.WHITE)
		if t >= fishing["bite"]:
			otxt(player_px() - c0 + Vector2(4, -10), "!", 14, Color("#ffe040"))
	draw_cursor_hint(c0)
	var indoor := ptile.y >= 40
	var tint := time_tint() if not indoor else Color(0.05, 0.02, 0.15, 0.25 if CAVE.has_point(ptile) else 0.0)
	draw_rect(Rect2(0, 0, VW, VH), tint)
	if CAVE.has_point(ptile):
		var lp := player_px() - c0 + Vector2(8, 8)
		for i in 5:
			draw_circle(lp, 90 - i * 14, Color(0.6, 0.85, 1.0, 0.025))
	if tint.a > 0.3 and not indoor:
		for h in houses:
			if h["kind"] == "tower":
				continue
			for wx in [11, 52]:
				var wp: Vector2 = Vector2(h["x"] * 16 + wx, (h["y"] - 1) * 16 + 38) - c0
				draw_rect(Rect2(wp - Vector2(4, 4), Vector2(23, 20)), Color(1, 0.8, 0.4, 0.12))
				draw_rect(Rect2(wp, Vector2(15, 12)), Color(1, 0.85, 0.45, 0.55))
	var z := zone_of(ptile)
	draw_fog(z, c0, indoor)
	if not indoor:
		draw_rect(Rect2(0, 0, VW, VH), Color("#284559", 0.10))
		draw_air(Rect2(1, 2, VW - 2, VH - 4), Color("#ffe2a4"), 16, 5.2)
	if z == "Беловежская пуща":
		for i in 10:
			var lx := fposmod(i * 71.0 + t * (9 + i % 3 * 4) + sin(t * 1.3 + i) * 14, VW + 20) - 10
			var ly := fposmod(i * 43.0 + t * (12 + i % 4 * 3), VH + 10) - 5
			var lc: Color = [Color("#d8a040"), Color("#c86a30"), Color("#8ab040")][i % 3]
			draw_rect(Rect2(Vector2(lx, ly).round(), Vector2(2, 1) if int(t * 3 + i) % 2 == 0 else Vector2(1, 2)), Color(lc, 0.85))
	if z == "Святая гора" or z == "Дудутки" or z == "Нарочанский край" or z == "Браславские гряды":
		var snow := z == "Святая гора" or z == "Дудутки"
		for i in 40:
			var sx := fposmod(i * 47.0 + sin(t * 0.8 + i) * 12 + t * 6, VW)
			var sy := fposmod(i * 29.0 + t * (14 + i % 5 * 4), VH)
			draw_rect(Rect2(sx, sy, 1, 1), Color(1, 1, 1, 0.8) if snow else Color(0.35, 0.32, 0.3, 0.6))
	var bt := t - banner_t
	draw_prompt(c0)
	if bt < 2.8:
		var off := -34.0 * (1.0 - clampf(bt / 0.25, 0, 1)) - 34.0 * clampf((bt - 2.4) / 0.4, 0, 1)
		var sub := banner_sub()
		var w := maxf(font.get_string_size(banner, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x, font.get_string_size(sub[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 7).x) + 40
		var bx := roundf((VW - w) / 2)
		box(Rect2(bx, 5 + off, w, 27))
		txt(Vector2(0, 17 + off), banner, 10, INK, HORIZONTAL_ALIGNMENT_CENTER, VW)
		var ow := clampf((bt - 0.15) / 0.35, 0.0, 1.0) * 12.0
		for sx in [-1.0, 1.0]:
			var cx: float = VW / 2.0 + sx * (w / 2.0 - 10.0)
			draw_line(Vector2(cx - ow * 0.5 * sx - 6 * sx, 21 + off), Vector2(cx + 0.0, 21 + off), Color("#a08868"), 1.0)
			draw_colored_polygon(PackedVector2Array([Vector2(cx, 18 + off), Vector2(cx + 3, 21 + off), Vector2(cx, 24 + off), Vector2(cx - 3, 21 + off)]), Color("#c8a060"))
		txt(Vector2(0, 28 + off), sub[0], 7, sub[1], HORIZONTAL_ALIGNMENT_CENTER, VW)
	draw_hud()
	if t - fade_t < 0.35:
		draw_rect(Rect2(0, 0, VW, VH), Color(0, 0, 0, 1.0 - (t - fade_t) / 0.35))
	if menu_open:
		var mk := 1.0 - pow(1.0 - clampf((t - menu_t) / 0.16, 0.0, 1.0), 3.0)
		draw_rect(Rect2(0, 0, VW, VH), Color(0.05, 0.03, 0.1, 0.35 * mk))
		draw_set_transform(Vector2(0, roundf((1.0 - mk) * 14.0)))
		draw_menu()
		draw_set_transform(Vector2.ZERO)
	if shop_open:
		draw_shop()
	if craft_open != "":
		draw_craft()


func draw_air(rect: Rect2, tone: Color, count: int, speed: float) -> void:
	for i in count:
		var x := fposmod(i * rect.size.x * 0.618 + t * (speed + i % 4) + sin(t * 0.92 + i) * 7.0, rect.size.x)
		var y := fposmod(i * rect.size.y * 0.381 - t * (1.4 + (i % 3) * 0.65), rect.size.y)
		var point := rect.position + Vector2(x, y)
		var alpha := 0.12 + 0.34 * (0.5 + 0.5 * sin(i * 3.4 + t * 1.6))
		var radius := 0.45 + (i % 4) * 0.16
		draw_circle(point, radius * 2.7, Color(tone, alpha * 0.13), true, -1.0, true)
		draw_circle(point, radius, Color(tone, alpha), true, -1.0, true)


func contact_shadow(center: Vector2, radius: Vector2) -> void:
	ell(center, radius, Color("#191629", 0.08))
	ell(center, radius * 0.72, Color("#151321", 0.10))
	ell(center, radius * 0.46, Color("#100e19", 0.17))


func ground_frame(sprite: Texture2D, feet: Vector2, size: Vector2) -> Rect2:
	var gap := float(sprite.get_meta("ground_gap", 0.0)) * size.y
	return Rect2(feet + Vector2(-size.x * 0.5, gap - size.y), size)


func hovers(id: String) -> bool:
	return id in ["bat", "owl", "frostowl", "wisp", "wraith", "voidwisp", "silver_bird", "amber_bat",
		"mirror_ghost", "cinder_kestrel", "crosswind", "cold_lantern"]


func draw_ground(kind: String, tile: Vector2i, area: Rect2, alpha := 1.0) -> void:
	var source := painted.ground(kind)
	var unit := source.size / 4.0
	var offset := Vector2(posmod(tile.x, 4), posmod(tile.y, 4)) * unit
	draw_texture_rect_region(painted.sheet("ground"), area, Rect2(source.position + offset, unit), Color(1, 1, 1, alpha))


func draw_world_tile(key: String, tile: Vector2i, pos: Vector2) -> void:
	var kind := key.get_slice(":", 0)
	var area := Rect2(pos, Vector2(16, 16))
	if kind in ["flower", "soil", "hive", "coop", "wbench", "oven"]:
		draw_ground("hfloor" if kind in ["wbench", "oven"] else "grass", tile, area)
		if kind == "flower" and nodes.has(tile) and int(nodes[tile]["cd"]) <= 0:
			return
		var prop := "flower%d" % posmod(tile.x * 17 + tile.y * 13, 3) if kind == "flower" else kind
		var width := 9.0 + posmod(tile.x + tile.y, 3) if kind == "flower" else 16.0
		var sw := sin(t * 1.8 + tile.x * 0.9 + tile.y) * 0.45 if kind == "flower" else 0.0
		var visual := painted.garden_prop(prop)
		draw_texture_rect(visual, ground_frame(visual, pos + Vector2(8 + sw, 15), Vector2.ONE * width), false)
	elif kind in ["sign", "rock", "fence", "board", "beacon", "pgate", "pgopen"]:
		draw_ground("grass", tile, area)
		var scenery_key := "decor:" + key
		if not cache.has(scenery_key):
			cache[scenery_key] = art.tile(key, true)
		draw_texture(cache[scenery_key], pos, Color("#e5d4b8"))
	elif kind in ["tree", "pine", "crystal"] or (kind == "chest" and key.get_slice(":", 1) == "0"):
		var cover_kind := "fgrass" if kind == "pine" else ("cfloor" if kind in ["crystal", "chest"] else "grass")
		draw_ground(cover_kind, tile, area)
		if kind in ["tree", "pine"]:
			# Anchor the trunk while allowing adjacent canopies to overlap.
			var size := 18.0 + posmod(tile.x * 17 + tile.y * 11, 5)
			var trunk := painted.prop(kind)
			var drift := 0.3 * sin(t * 0.7 + tile.x * 0.38 + tile.y)
			draw_texture_rect(trunk, ground_frame(trunk, pos + Vector2(8 + drift, 16), Vector2.ONE * size), false)
		else:
			draw_texture_rect(painted.prop(kind), area, false)
	else:
		draw_texture(tx(key), pos)
		if PaintedArt.GROUNDS.has(kind):
			var alpha := 0.48 if kind in ["tall", "ftall", "ashtall", "snowtall", "path"] else 0.83
			draw_ground(kind, tile, area, alpha)


func draw_painted_house(house: Dictionary, camera: Vector2) -> void:
	var width := float(house["w"]) * 16.0
	var height := float(house["h"]) * 16.0
	var bottom := Vector2(house["x"] * 16, house["y"] * 16 + height) - camera
	var prop := "tower"
	if house["kind"] != "tower":
		var roof: Color = house["roof"]
		prop = "red_house" if roof.r >= maxf(roof.g, roof.b) else ("blue_house" if roof.b > roof.g else "green_house")
	var sprite := painted.prop(prop)
	var feet := bottom + Vector2(width * 0.5, -1)
	contact_shadow(feet, Vector2(width * 0.45, 2.8))
	draw_texture_rect(sprite, ground_frame(sprite, feet, Vector2(width, width + 5)), false)


func draw_walking(sprite: Texture2D, feet: Vector2, flip: bool, phase: float, hop: float,
		tint: Color, hero_view := "", stride := 0.0) -> void:
	var sway := sin(phase) * stride
	contact_shadow(feet, Vector2(4.8, 1.35) * lerpf(1.0, 0.65, minf(1.0, absf(hop) / 8.0)))
	var stretch := 1.0 + sin(t * 2.6) * 0.008 - absf(sway) * 0.018
	var pose := Transform2D(sway * 0.035, Vector2(-1.0 if flip else 1.0, stretch), 0.0, feet + Vector2(0, hop))
	var body := ground_frame(sprite, Vector2.ZERO, Vector2(22, 22))
	if hero_view != "":
		draw_held_weapon(hero_view, body, pose)
	draw_set_transform_matrix(pose)
	if hero_view == "" or stride < 0.01 or hop != 0.0:
		draw_texture_rect(sprite, body, false, tint)
	else:
		var seam := 0.77
		var tex_size := sprite.get_size()
		var upper := Rect2(body.position, Vector2(body.size.x, body.size.y * seam))
		draw_texture_rect_region(sprite, upper, Rect2(Vector2.ZERO, Vector2(tex_size.x, tex_size.y * seam)), tint)
		var side := hero_view in ["left", "right"]
		for leg in 2:
			var angle := phase + leg * PI
			var offset := Vector2(cos(angle) * (1.7 if side else 0.30),
				-maxf(0.0, sin(angle)) * (0.95 if side else 1.35)) * stride
			var x0 := leg * 0.5
			var x1 := x0 + 0.5
			var top_left := body.position + Vector2(x0, seam) * body.size
			var top_right := body.position + Vector2(x1, seam) * body.size
			var sole := Vector2(0, body.size.y * (1.0 - seam)) + offset
			var points := PackedVector2Array([top_left, top_right, top_right + sole, top_left + sole])
			var uv := PackedVector2Array([Vector2(x0, seam), Vector2(x1, seam), Vector2(x1, 1), Vector2(x0, 1)])
			draw_polygon(points, PackedColorArray([tint]), uv, sprite)
	draw_set_transform(Vector2.ZERO)


func equipped_hero(view: String, parts: Dictionary) -> Texture2D:
	if view == "battle":
		var armor: Dictionary = equip.get("chest", {})
		var dye := Color.TRANSPARENT
		if not parts.has("chest") and not armor.is_empty() and armor.get("src", "") != "jacket":
			dye = Color(hero_look()["shirt"])
		return wardrobe.battle_texture(painted.fighter(), parts, dye)
	return wardrobe.texture(painted.hero(view), view, parts)


func draw_player(c0: Vector2) -> void:
	var feet := player_px() - c0 + Vector2(8, 15)
	var phase := walk_distance / 24.0 * TAU
	var hop := -sin(prog / 32.0 * PI) * 8.0 if jumping else 0.0
	var ch := tile_at(ptile) if not moving else ""
	var parts := wardrobe.worn_sets(equip)
	var tint := Color.WHITE if parts.has("chest") else Color(hero_look()["shirt"]).lerp(Color.WHITE, 0.8)
	var stride := walk_blend * (1.0 if Input.is_physical_key_pressed(KEY_SHIFT) else 0.70)
	draw_walking(equipped_hero(face, parts), feet, face == "left", phase, hop, tint, face, stride)
	var grass: String = {",": "tall:#", ";": "ftall:#", "q": "ashtall:#", "v": "snowtall:#"}.get(ch, "")
	if grass != "" and hop == 0.0:
		var gt := tx(grass.replace("#", str(int(t * 2) % 2)))
		draw_texture_rect_region(gt, Rect2(feet.round() - Vector2(8, 6), Vector2(16, 7)), Rect2(0, 9, 16, 7))

func draw_npc(n: Dictionary, c0: Vector2) -> void:
	var pos := npc_px(n) - c0
	if n["col"].has("mon"):
		var art_data: Dictionary = n["col"]
		var sz: float = art_data["size"]
		var bt: Texture2D = small_mon(art_data) if art_data.has("art") else painted.monster(art_data["mon"])
		var ground := pos + Vector2(8, 15)
		var hover := -3.0 + sin(t * 2.5) if hovers(art_data["mon"]) else 0.0
		contact_shadow(ground, Vector2(sz * 0.31, 1.8))
		draw_texture_rect(bt, ground_frame(bt, ground + Vector2(0, hover), Vector2.ONE * sz), false)
		return
	var phase := float(n["prog"]) / 16.0 * TAU
	var palette := Color(n["col"].get("shirt", Color.WHITE)).lerp(Color.WHITE, 0.68)
	draw_walking(painted.npc(n["id"]), pos + Vector2(8, 15), n["dir"] == "left", phase, 0.0, palette, "", 0.55 if n["moving"] else 0.0)
	if n.has("route"):
		var rare := ped_has_set(n)
		otxt(pos + Vector2(4, -10 + sin(t * 4) * 1.2), "◆" if rare else "$", 9, Color("#e8f4ad") if rare else Color("#ffd040"))
	var mk := sq_mark(n["id"])
	if mk != "":
		otxt(pos + Vector2(5, -9 + sin(t * 4) * 1.5), mk, 12, Color("#ffe040") if mk == "!" else Color("#80f070"))


func small_mon(col: Dictionary) -> Texture2D:
	var sp: String = col["mon"]
	var key := "small:%s:%s:%s:%d" % [sp, col.get("art", ""), col.get("color", ""), col["size"]]
	if not cache.has(key):
		var s: Dictionary = D.SPECIES[sp]
		var c := Color(col.get("color", s.get("color", "#4a2f6e")))
		cache[key] = art.monster(col.get("art", s.get("art", sp)), c, col["size"], 1)
	return cache[key]


func draw_menu() -> void:
	box(Rect2(8, 8, 304, 164))
	var tl := tab_layout()
	for i in TABS.size():
		var r: Rect2 = tl[1][i]
		var act := i == menu_tab
		chip.bg_color = Color("#2a2438") if act else Color("#ece2cc")
		chip.draw(get_canvas_item(), r)
		var lift := -1.0 if act else 0.0
		draw_texture_rect(painted.item(TAB_ICONS[i]), Rect2(r.position + Vector2(2, 1 + lift), Vector2(14, 14)), false)
		if act:
			txt(Vector2(r.position.x + 17, 21), TABS[i], tl[0], PAPER)
			draw_rect(Rect2(r.position.x + 2, r.end.y - 2, r.size.x - 4, 1), Color("#ffb040"))
	txt(Vector2(0, 21), "Q/E ◂▸", 6, Color("#a098b0"), HORIZONTAL_ALIGNMENT_RIGHT, 306)
	var lst := menu_list()
	var X := 18.0
	match menu_tab:
		0:
			draw_character()
		1:
			draw_bags()
		2:
			if schools.size() < 2:
				draw_list(lst, X, func(k): return "Школа: " + D.SCHOOLS[k]["name"], func(k): return "Z ещё раз — выбрать" if school_pick == k else "выбрать", 28, 284)
				var sk: String = lst[mini(menu_sel, lst.size() - 1)]
				draw_desc("Выбери %s школы магии (навсегда). %s" % ["ДВЕ" if schools.is_empty() else "ещё одну", D.SCHOOLS[sk]["desc"]] + ("" if schools.is_empty() else "  Уже выбрано: " + D.SCHOOLS[schools[0]]["name"] + "."))
				return
			draw_list(lst, X, func(id): return "%s  (%d MP)" % [D.SPELLS[id]["name"], D.SPELLS[id]["mp"]] if D.SPELLS[id]["mp"] > 0 else D.SPELLS[id]["name"],
				func(id): return spell_state(id), 28, 284)
			var sid: String = lst[mini(menu_sel, lst.size() - 1)]
			draw_desc("[Очки магии %d · ИНТ %d]  " % [sp, stat("int")] + D.SPELLS[sid]["desc"] + (("  [Z — изучить]" if mage_mode else "  [изучить можно у Мага]") if can_learn(sid) else ""))
		3:
			if pets.is_empty():
				txt(Vector2(X, 42), "Питомцев пока нет.", 10)
				for i in 3:
					txt(Vector2(X, 60 + i * 12), ["Купи Лакомство в лавке и дай его раненому", "врагу в бою (Вещи → Лакомство). Активный", "питомец усиливает атаку или магию героя."][i], 8, Color("#5a5068"))
			else:
				draw_list(lst, X, func(i): return "%s  ур.%d" % [pets[i]["name"], pet_lv(pets[i])],
					func(i): return "★ активен" if i == pet_i else "", 28, 210)
				var pp: Dictionary = pets[lst[mini(menu_sel, lst.size() - 1)]]
				draw_texture_rect(mon_tex(pp), Rect2(249, 52, 48, 48), false)
				draw_desc(D.PETS[pp["sp"]]["desc"] + " Резонанс: %s ×1.25. [Z — сделать активным]" % D.ELEM[pp["el"]][0])
		4:
			draw_list(lst, X, func(id): return D.QUESTS[id]["name"] if D.QUESTS.has(id) else (("◇ " + D.SIDEQ[id]["name"]) if D.SIDEQ.has(id) else ("Книга связок" if id == "combos" else ("Книги преданий" if id == FOLKLORE_JOURNAL else "Репутация деревень"))),
				func(id): return "" if not (D.QUESTS.has(id) or D.SIDEQ.has(id)) else ("✓ выполнено" if q(id) == 2 else (sq_prog_text(id) if D.SIDEQ.has(id) else "в процессе")), 28, 284)
			draw_desc(quest_text(lst[mini(menu_sel, lst.size() - 1)]))
		5:
			draw_bestiary(lst, X)
		6:
			draw_ach(lst, X)
		SETTINGS_TAB:
			draw_system(lst, X)
		CRAFT_TAB:
			draw_wb(lst, X)


func quest_text(id: String) -> String:
	if id == FOLKLORE_JOURNAL:
		var found := folklore_count()
		if found == Folklore.BOOK_SITES.size():
			return "Все книги собраны. Z — читать сказку «%s»." % Folklore.TITLE
		return "Собрано %d/%d. В каждом краю спрятана одна книга. Первую можно найти в Вязынке. Z — список краёв." % [found, Folklore.BOOK_SITES.size()]
	if id == BRIDGE_LANTERN_ID:
		if q(id) == 2:
			return "У переправы снова горит фонарь. Старейшина узнал знак трёх волн."
		if flags.has("bridge_lantern_clue"):
			return "Вернись к Старейшине и расскажи о знаке трёх волн."
		if not is_master_peace():
			return "Осмотри фонарь у указателя на востоке Вязынки. Надень кинжал из сумки."
		if not flags.has("bridge_lantern_recipe"):
			return "Поговори с пасечницей Ганной. Она подскажет, чем заменить свечу."
		if inv.get("resin_candle", 0) > 0:
			return "Вставь смоляную свечу в фонарь у указателя на востоке Вязынки."
		return "Сделай смоляную свечу дома: книга рецептов на верстаке → смола и воск → «Соединить». Если материалов не хватает, вернись к Ганне."
	if D.SIDEQ.has(id):
		return sq_text(id)
	if id == "rep":
		var rp := []
		for v in D.VILLAGES:
			rp.append("%s: %+d (%s)" % [D.VILLAGES[v], rep_of(v), rep_label(rep_of(v)).to_lower()])
		return "; ".join(rp) + ". При -5: нет редких товаров и уроков магии. При +5: скидки, награды выше."
	if id == "main2":
		if flags.has("ashlord"):
			return "Цмок повержен. Восток спасён!"
		return "Ищи след Милы в Руинах Крево, к юго-востоку от Дудуток. Там проснулся Цмок. Рекомендуемый уровень — 40 и выше."
	if id == "combos":
		var parts := []
		for k in D.COMBO_LIST:
			parts.append((D.COMBOS[k]["name"] + " — " + D.COMBOS[k]["hint"]) if known.has("combo:" + k) else "???")
		return "Связки: два действия подряд дают усиленный приём. " + "; ".join(parts)
	if id == "fires":
		if flags.has("dawn"):
			return "Сердце рассвета создано. Туман ушёл!"
		var lit := []
		for v in D.BEACONS:
			lit.append("%s %s" % [D.VILLAGES[v], "✓" if beacon_lit(v) else "—"])
		return "Ранг: %s (%d). Огни: %s. Мост на восток: %s. Затем — Сердце рассвета на верстаке дома." % [rank_name(), cxp, ", ".join(lit), "✓" if east_open() else "нужно починить у ворот"]
	if id == "main":
		if boss_defeated:
			return "Туман рассеян! Вязынка спасён."
		if inv.has("lantern"):
			return "Лунный фонарь у тебя. Победи Мару на Ольманских болотах (юго-восток пущи)."
		if flags.has("mayor"):
			return "Добудь Лунный фонарь на вершине Гольшанского замка (юго-восток Гольшан). Его стережёт Перунов страж."
		return "Иди на восток через Поозерье в Гольшаны и поговори со старостой."
	var d: String = D.QUESTS[id]["desc"]
	if q(id) == 2:
		return d + " Выполнено!"
	match id:
		"soup":
			d += " (шляпок: %d/4)" % inv.get("cap", 0)
		"golems":
			d += " (волатов: %d/4)" % kills.get("golem", 0)
		"cat":
			d += " (найдена!)" if flags.has("cat_found") else ""
		"shiny":
			d += " (победа!)" if flags.has("shiny_won") else ""
	return d + "  Заказчик: " + D.QUESTS[id]["giver"]


func spell_state(id: String) -> String:
	var schn: String = D.SCHOOLS[D.SPELLS[id]["school"]]["name"] if D.SPELLS[id].has("school") else ""
	if id in spells:
		return "✓ " + schn
	var s: Dictionary = D.SPELLS[id]
	var need := "%s · ИНТ %d · %d ОМ" % [D.SCHOOLS[s["school"]]["name"] if s.has("school") else "", s["int"], s["sp"]]
	if s.has("need"):
		need += " · Искра"
	return need


func draw_list(lst: Array, X: float, label: Callable, right: Callable, y0 := 28, w := 284.0) -> void:
	var first := clampi(menu_sel - 6, 0, maxi(0, lst.size() - 8))
	for i in range(first, mini(lst.size(), first + 8)):
		var y := y0 + (i - first) * 13
		if i == menu_sel:
			chip.bg_color = Color("#ece2cc")
			chip.draw(get_canvas_item(), Rect2(X - 4, y, w, 13))
		txt(Vector2(X, y + 10), label.call(lst[i]), 9)
		txt(Vector2(X, y + 10), right.call(lst[i]), 8, Color("#6a6078"), HORIZONTAL_ALIGNMENT_RIGHT, w - 8)


func draw_desc(s: String) -> void:
	draw_line(Vector2(14, 139), Vector2(306, 139), Color("#d8cfbf"), 1.0)
	var lines := wrap_text(s, 286, 8)
	for i in mini(3, lines.size()):
		txt(Vector2(18, 150 + i * 9), lines[i], 8, Color("#4a4058"))


func draw_shop() -> void:
	var lst := shop_list()
	box(Rect2(20, 8, 280, 164))
	for i in 2:
		var r := Rect2(28 + i * 62, 13, 58, 14)
		if i == shop_mode:
			chip.bg_color = INK
			chip.draw(get_canvas_item(), r)
		var tabs: Array = {"": ["Купить", "Продать"], "stash": ["Забрать", "Положить"], "home": ["Хозяйство", "Карта"], "peddler": ["Редкое", "Продать"]}[shop_kind]
		txt(Vector2(28 + i * 62, 24), tabs[i], 9, PAPER if i == shop_mode else INK, HORIZONTAL_ALIGNMENT_CENTER, 58)
	var hdr := "Сумки %d/%d    Монеты: %d" % [used_slots(), capacity(), gold]
	if shop_kind == "stash":
		hdr = "Сундук %d/%d   Сумки %d/%d" % [stash_used(), stash_cap(), used_slots(), capacity()]
	txt(Vector2(30, 24), hdr, 8, Color("#8a6a10"), HORIZONTAL_ALIGNMENT_RIGHT, 262)
	if lst.is_empty():
		var empty := "Нечего продать."
		if shop_kind == "stash":
			empty = "Сундук пуст." if shop_mode == 0 else "В сумках пусто."
		elif shop_kind == "home":
			empty = "Купи «Карту путника» в хозяйстве." if not home_up.has("map") else "Ты ещё не бывал в других деревнях."
		elif shop_kind == "peddler" and shop_mode == 0:
			empty = "Всё раскупили! Загляни в другой деревне."
		txt(Vector2(32, 44), empty, 9)
	var first := clampi(shop_sel - 5, 0, maxi(0, lst.size() - 7))
	for i in range(first, mini(lst.size(), first + 7)):
		var c: Dictionary = lst[i]
		var y := 30 + (i - first) * 15
		if i == shop_sel:
			chip.bg_color = Color("#ece2cc")
			chip.draw(get_canvas_item(), Rect2(26, y, 268, 15))
		var nm := ""
		var col := INK
		var right := ""
		var ic: Texture2D = null
		var r := 1
		if custom_shop():
			var hr := home_row(c)
			nm = hr[0]
			right = hr[1]
			ic = hr[2]
			r = hr[3]
			col = hr[4]
		elif c.has("junk"):
			nm = "Продать весь хлам"
			col = Color("#6a6a6a")
			right = "+%d мон." % junk_value()
			ic = icon_tex("bag", Color("#8a8a8a"))
			r = 0
		elif c.has("g"):
			var g: Dictionary = gear[c["g"]]
			nm = g["name"]
			r = g["r"]
			col = rar_col(r)
			right = "ур.%d   +%d мон." % [g["ilvl"], g["price"]]
			ic = gear_icon(g)
		else:
			var id: String = c["id"]
			nm = D.ITEMS[id]["name"]
			if D.ITEMS[id].has("slot"):
				r = int(D.ITEMS[id]["r"])
				col = rar_col(r)
				ic = gear_icon(gear_from_id(id))
			else:
				ic = item_icon(id)
			if c.has("buy"):
				var price := buy_price(id)
				right = "%d мон." % price
				if gold < price:
					col = Color("#a098b0")
			else:
				right = "×%d   +%d мон." % [c["n"], sell_price(id)]
		slot_box(Vector2(30, y), ic, r, false, 15)
		txt(Vector2(50, y + 11), nm, 9, col)
		txt(Vector2(50, y + 11), right, 8, Color("#6a6078"), HORIZONTAL_ALIGNMENT_RIGHT, 238)
	draw_line(Vector2(26, 137), Vector2(294, 137), Color("#d8cfbf"), 1.0)
	var ds := ""
	if not lst.is_empty():
		var c: Dictionary = lst[mini(shop_sel, lst.size() - 1)]
		if custom_shop():
			ds = home_desc(c)
		elif c.has("junk"):
			ds = "Продаёт все серые вещи одним нажатием."
		elif c.has("g"):
			var parts := []
			var g: Dictionary = gear[c["g"]]
			for k in D.STAT_ORDER:
				if g["st"].has(k):
					parts.append(gear_stat_text(k, g["st"][k]))
			ds = "%s · %s: %s." % [D.RAR[g["r"]][0], D.SLOT_NAMES[g["slot"]], ", ".join(parts)]
		else:
			ds = D.item_desc(c["id"])
			if D.ITEMS[c["id"]].get("kind", "") == "goods" and shop_mode == 1:
				var pm := price_mult(c["id"])
				ds += " Цена здесь ×%.1f%s." % [pm, " — дорого берут!" if pm > 1.05 else (" — дёшево" if pm < 0.95 else "")]
	var hint: String = {"": "   [←/→ купить/продать, Z — выбрать, X — выйти]", "stash": "   [←/→ забрать/положить, Z — переложить стопку]", "home": "   [←/→ хозяйство/карта, Z — выбрать]", "peddler": "   [←/→ редкое/продать, Z — купить, X — выйти]"}[shop_kind]
	var lines := wrap_text(ds + hint, 260, 8)
	for i in mini(3, lines.size()):
		txt(Vector2(30, 149 + i * 10), lines[i], 8, Color("#4a4058"))


# ---------- окна меню ----------


func draw_craft() -> void:
	var lst := craft_list()
	box(Rect2(14, 8, 292, 164))
	txt(Vector2(24, 24), "Кузница" if craft_open == "forge" else "Алхимия", 11)
	txt(Vector2(24, 24), "%d мон." % gold, 9, Color("#805932"), HORIZONTAL_ALIGNMENT_RIGHT, 272)
	if lst.is_empty():
		return
	var first := clampi(craft_sel - 5, 0, maxi(0, lst.size() - 8))
	for i in range(first, mini(lst.size(), first + 8)):
		var rc: Dictionary = lst[i]
		var y := 30 + (i - first) * 13
		var ready := can_craft(rc)
		chip.bg_color = Color("#d9cbb4") if i == craft_sel else Color("#ede0c9")
		chip.draw(get_canvas_item(), Rect2(20, y, 143, 12))
		draw_texture_rect(item_icon(rc["out"]), Rect2(22, y, 12, 12), false)
		txt(Vector2(38, y + 9), D.ITEMS[rc["out"]]["name"], 8,
			INK if ready else Color("#6a5a70"), HORIZONTAL_ALIGNMENT_LEFT, 119)
	var sel: Dictionary = lst[craft_sel]
	var result_count := int(sel.get("n", 1)) * craft_qty
	var ready := can_craft(sel, craft_qty)
	var accent := Color("#e7bd77") if ready else Color("#c4aec1")
	chip.bg_color = Color("#342b3b")
	chip.draw(get_canvas_item(), Rect2(169, 30, 130, 107))
	draw_texture_rect(item_icon(sel["out"]), Rect2(173, 35, 29, 29), false)
	var title := wrap_text("%s ×%d" % [D.ITEMS[sel["out"]]["name"], result_count], 90, 8)
	for i in mini(2, title.size()):
		txt(Vector2(203, 47 + i * 9), title[i], 8, PAPER)
	draw_line(Vector2(174, 66), Vector2(294, 66), Color("#665365"))
	var y := 70
	for id in sel["mats"]:
		var need := int(sel["mats"][id]) * craft_qty
		var have := int(inv.get(id, 0))
		draw_texture_rect(item_icon(id), Rect2(174, y, 12, 12), false)
		txt(Vector2(189, y + 9), D.ITEMS[id]["name"], 7, PAPER, HORIZONTAL_ALIGNMENT_LEFT, 70)
		txt(Vector2(256, y + 9), "%d / %d" % [have, need], 7,
			Color("#c2d5a5") if have >= need else Color("#ffb5a9"), HORIZONTAL_ALIGNMENT_RIGHT, 38)
		y += 13
	txt(Vector2(174, 124), "‹  %d  ›" % craft_qty, 9, PAPER)
	txt(Vector2(218, 124), "%d мон." % (int(sel["gold"]) * craft_qty), 8, accent, HORIZONTAL_ALIGNMENT_RIGHT, 75)
	var hint := "← / → — количество  ·  Z — создать  ·  X — выйти"
	if not ready:
		hint = "Освободи место в сумках" if craft_resource_limit(sel) >= craft_qty else "Не хватает материалов или монет"
	txt(Vector2(24, 151), hint, 8, Color("#4a4058"))
	txt(Vector2(24, 163), D.item_desc(sel["out"]), 7, Color("#6a6078"), HORIZONTAL_ALIGNMENT_LEFT, 270)


# ---------- бой ----------

func draw_battle_bg() -> void:
	var scene := battle_scene()
	var drift := Vector2(sin(t * 0.31) * 2.8, cos(t * 0.22) * 1.4)
	draw_texture_rect(painted.arena(scene), Rect2(Vector2(-5, -4) + drift, Vector2(VW + 10, VH + 8)), false)
	draw_rect(Rect2(0, 0, VW, VH), Color("#1b192a", 0.10))
	var accent := Color(BSCENE.get(scene, BSCENE["route"]))
	draw_air(Rect2(0, 6, VW, 132), accent, 18, 7.0)

func draw_battle() -> void:
	var bk := clampf(1.0 - (t - bshake_t) / 0.35, 0.0, 1.0)
	var bsh := Vector2(randf_range(-1, 1), randf_range(-1, 1)) * bshake_amp * bk * bk
	draw_set_transform(bsh.round())
	draw_battle_bg()
	var it := clampf(intro_t / 0.55, 0, 1)
	var ez := 1.0 - pow(1.0 - it, 3)
	var ex := lerpf(160, 0, ez)
	var hx := lerpf(-150, 0, ez)
	var big: bool = enemy["boss"]
	var et := mon_tex(enemy)
	var es := Vector2.ONE * (esize() + 10)
	var floating := hovers(enemy["sp"])
	var bob := -5.0 + sin(t * 2.2) * 2.4 if floating else 0.0
	if not enemy_gone:
		var grounded := Vector2(232 + ex, 102) + enemy_off()
		contact_shadow(grounded, Vector2(es.x * (0.25 if floating else 0.31), 3.2))
		var feet := grounded + Vector2(0, bob) + bsh.round()
		var hk := clampf(1.0 - (t - blink_t) / 0.2, 0.0, 1.0)
		var breathe := sin(t * 2.4) * 0.025
		var scl := Vector2(1.0 + hk * 0.14 - breathe * 0.5, 1.0 - hk * 0.12 + breathe)
		draw_set_transform(feet, sin(t * 1.7) * 0.028 if floating else 0.0, scl)
		var frame := ground_frame(et, Vector2.ZERO, es)
		draw_texture_rect(et, frame, false)
		if t - blink_t < 0.1:
			draw_texture_rect(et, frame, false, Color(2.2, 1.9, 1.7, 0.42))
		draw_set_transform(bsh.round())
		if enemy["charging"] and enemy["hp"] > 0:
			draw_intent(Vector2(feet.x, maxf(30.0, feet.y - es.y - 6)))
	var sh := Vector2(randf_range(-2, 2), 0) if t - shake_t < 0.3 else Vector2.ZERO
	if not pet().is_empty():
		var bp := painted.monster(pet()["sp"])
		var ground := Vector2(36 + hx, 137)
		var lift := -3.0 + sin(t * 3.0) if hovers(pet()["sp"]) else 0.0
		contact_shadow(ground, Vector2(8, 1.8))
		draw_texture_rect(bp, ground_frame(bp, ground + Vector2(0, lift), Vector2(30, 30)), false)
	var hero_motion := hero_off()
	var hero_ground := Vector2(86 + hx, 139) + sh + Vector2(hero_motion.x, 0)
	contact_shadow(hero_ground, Vector2(18, 2.8))
	var hero_feet := hero_ground + Vector2(0, hero_motion.y) + bsh.round()
	var pose := Transform2D(sin(t * 2.2) * 0.018, Vector2(1.0, 1.0 + sin(t * 2.8) * 0.016), 0.0, hero_feet)
	var parts := wardrobe.worn_sets(equip)
	var fighter := equipped_hero("battle", parts)
	var body := ground_frame(fighter, Vector2.ZERO, Vector2(86, 86))
	draw_held_weapon("battle", body, pose)
	draw_set_transform_matrix(pose)
	draw_texture_rect(fighter, body, false)
	draw_set_transform(bsh.round())
	if t - flash_t < 0.25:
		draw_rect(Rect2(0, 0, VW, VH), Color(1, 1, 1, 0.5 * (1.0 - (t - flash_t) / 0.25)))
	if t - bolt_t < 0.25:
		var p := Vector2(232, -4)
		for i in 7:
			var q := p + Vector2(randf_range(-10, 10), 13)
			draw_line(p, q, Color("#fff8a0"), 2.0)
			p = q
		draw_rect(Rect2(0, 0, VW, VH), Color(1, 1, 0.8, 0.15))
	draw_battle_fx_front()
	draw_vfx(self, false)
	magic_animation.draw(self, t, false)
	draw_set_transform(Vector2.ZERO)
	draw_victory()
	draw_bark()
	draw_fx()
	for pp in particles:
		if not pp["w"]:
			var a: float = clampf(pp["life"] / pp["max"], 0, 1)
			draw_rect(Rect2(pp["p"], Vector2.ONE * pp["s"]), Color(pp["c"], a))
	# панель врага
	box(Rect2(8 - ex, 8, 152, 48))
	txt(Vector2(14 - ex, 21), enemy["name"], 9)
	txt(Vector2(14 - ex, 21), "" if big else "ур.%d" % enemy["lvl"], 8, Color("#6a6078"), HORIZONTAL_ALIGNMENT_RIGHT, 140)
	var tx0 := 14.0 - ex
	tx0 += tag(Vector2(tx0, 25), D.ELEM[enemy["el"]][0], Color(D.ELEM[enemy["el"]][2]))
	for k in enemy["st"]:
		tx0 += tag(Vector2(tx0, 25), {"poison": "ЯД", "stun": "ОГЛ", "shell": "ПАНЦ", "hex": "ПОРЧА", "sleep": "СОН", "burn": "ОГОНЬ", "freeze": "ЛЁД"}.get(k, k), Color("#d0c8e0"))
	if enemy["charging"]:
		tx0 += tag(Vector2(tx0, 25), "ЗАМАХ", Color("#f0a060"))
	if enemy["enraged"]:
		tag(Vector2(tx0, 25), "ЯРОСТЬ", Color("#f06060"))
	txt(Vector2(14 - ex, 43), "Слаб:", 7, Color("#6a6078"))
	var wx := 36.0 - ex
	var wl: Array = enemy["weak"].duplicate()
	if enemy["soft"]:
		wl.push_front("phys")
	if wl.is_empty():
		txt(Vector2(wx, 43), "нет", 7, Color("#6a6078"))
	for w in wl:
		var kn := known.has(enemy["sp"] + ":" + enemy["el"] + ":" + w)
		var nm: String = ("Физ" if w == "phys" else D.ELEM[w][0]) if kn else "?"
		wx += tag(Vector2(wx, 35), nm, (Color("#e0d8c8") if w == "phys" else Color(D.ELEM[w][2])) if kn else Color("#d0c8e0"))
	if enemy["broken"] > 0:
		tag(Vector2(112 - ex, 35), "ПРОБИТ", Color("#f0a040"))
	else:
		for i in enemy["msh"]:
			var sx: float = 150.0 - ex - i * 6
			chip.bg_color = Color("#4a8af0") if i < enemy["sh"] else Color("#d8d0e0")
			chip.draw(get_canvas_item(), Rect2(sx, 36, 5, 7))
	gbar(Vector2(14 - ex, 47), 140, ehp_shown / enemy["mhp"], ehp_ghost / enemy["mhp"])
	# панель героя
	box(Rect2(166 - hx * -0.0 + (-hx if hx < 0 else 0.0) * -1, 96, 146, 40))
	txt(Vector2(174, 109), hero_name, 9, INK, HORIZONTAL_ALIGNMENT_LEFT, 60)
	txt(Vector2(174, 109), "ур.%d" % lvl, 8, Color("#6a6078"), HORIZONTAL_ALIGNMENT_RIGHT, 132)
	txt(Vector2(238, 108), "ЯР", 6, Color("#a06030"))
	bar(Vector2(248, 103), 30, rage / 100.0, Color("#f0a030") if rage < 100.0 or int(t * 6) % 2 == 0 else Color("#fff060"))
	txt(Vector2(174, 120), "HP", 7)
	gbar(Vector2(188, 114), 72, hp_shown / max_hp(), hp_ghost / max_hp())
	txt(Vector2(264, 120), "%d/%d" % [int(round(hp_shown)), max_hp()], 8)
	txt(Vector2(174, 131), "MP", 7)
	bar(Vector2(188, 125), 72, float(mp) / maxi(1, max_mp()), Color("#4a8af0"))
	txt(Vector2(264, 131), "%d/%d" % [mp, max_mp()], 8)
	var hx2 := 174.0
	for k in hst:
		var label: String = {"poison": "ЯД", "sleep": "СОН", "slow": "МЕДЛ", "shield": "ЩИТ",
			"might": "СИЛА", "stun": "ОГЛ", "burn": "ОГОНЬ", "freeze": "ЛЁД", "blind": "СЛЕП"}.get(k, "")
		if label != "":
			hx2 += tag(Vector2(hx2, 84), label, Color("#d0c8e0"))
	for pu in popups:
		var age: float = t - pu["t"]
		var c2: Color = pu["c"]
		c2.a = clampf(1.5 - age * 1.5, 0, 1)
		var pop := clampf(1.0 - age / 0.18, 0.0, 1.0)
		var pbig: bool = pu.get("big", false)
		var sz := int((15 if pbig else 12) + pop * (9 if pbig else 5))
		var arc := Vector2(float(pu.get("vx", 0.0)) * age, -age * 30.0 + age * age * 26.0)
		otxt(pu["p"] + arc, pu["s"] + ("!" if pbig else ""), sz, c2, HORIZONTAL_ALIGNMENT_CENTER, 0)
	if bmenu != "":
		box(Rect2(4, 138, 312, 39))
		if bmenu == "main":
			if enemy["charging"]:
				txt(Vector2(12, 152), "Враг замахивается!", 9, Color("#d03020") if int(t * 4) % 2 == 0 else Color("#f06030"))
			else:
				txt(Vector2(12, 152), "Что сделает %s?" % hero_name, 9)
			var hl := wrap_text(bact_desc(bsel), 150, 7)
			for i in mini(2, hl.size()):
				txt(Vector2(12, 163 + i * 8), hl[i], 7, Color("#6a6078"))
			draw_line(Vector2(168, 142), Vector2(168, 173), Color("#c8bca8"), 1.0)
			for i in BMAIN.size():
				var p := Vector2(176 + (i % 2) * 68, 141 + (i / 2) * 11)
				if i == bsel:
					chip.bg_color = Color("#2a2438")
					chip.draw(get_canvas_item(), Rect2(p + Vector2(-4, 0), Vector2(62, 11)))
					var cx := p.x - 9 + roundf(sin(t * 8.0) * 1.2)
					draw_colored_polygon(PackedVector2Array([Vector2(cx, p.y + 2), Vector2(cx + 4, p.y + 5.5), Vector2(cx, p.y + 9)]), Color("#ffb040"))
				if i == 3 and enemy["charging"] and i != bsel and int(t * 4) % 2 == 0:
					draw_rect(Rect2(p + Vector2(-4, 0), Vector2(62, 11)), Color("#ff6040"), false, 1.0)
				var bc: Color = PAPER if i == bsel else INK
				if i == 5:
					bc = (Color("#ffb040") if i == bsel else Color("#d07010")) if rage >= 100.0 else Color("#a098b0")
				txt(p + Vector2(2, 9), ("Выстрел" if i == 0 and is_ranged() else BMAIN[i]), 9, bc)
		else:
			var lst := blist()
			box(Rect2(166, 8, 146, 126))
			txt(Vector2(174, 21), "Магия" if bmenu == "magic" else "Вещи", 9, Color("#6a6078"))
			if lst.is_empty():
				txt(Vector2(174, 36), "Пусто.", 9)
			var first := clampi(bsel - 6, 0, maxi(0, lst.size() - 8))
			for i in range(first, mini(lst.size(), first + 8)):
				var id: String = lst[i]
				var y := 25 + (i - first) * 13
				if i == bsel:
					chip.bg_color = Color("#ece2cc")
					chip.draw(get_canvas_item(), Rect2(170, y, 138, 12))
				if bmenu == "magic":
					var sd: Dictionary = D.SPELLS[id]
					var eff := spell_eff(sd)
					if eff != 0:
						var ey := y + 6.0
						var ec := Color("#30a040") if eff > 0 else Color("#c04040")
						if eff == 2:
							ec = Color("#e0a010") if int(t * 4) % 2 == 0 else Color("#30a040")
						if eff > 0:
							draw_colored_polygon(PackedVector2Array([Vector2(171, ey + 3), Vector2(177, ey + 3), Vector2(174, ey - 2)]), ec)
						else:
							draw_colored_polygon(PackedVector2Array([Vector2(171, ey - 2), Vector2(177, ey - 2), Vector2(174, ey + 3)]), ec)
					txt(Vector2(179, y + 10), sd["name"] + (" ★" if D.COMBOS.has(last_act + ">" + id) else ""), 9, INK if mp >= sd["mp"] else Color("#a098b0"))
					txt(Vector2(174, y + 10), "%d MP" % sd["mp"], 8, Color("#4a6ab0"), HORIZONTAL_ALIGNMENT_RIGHT, 130)
				else:
					txt(Vector2(174, y + 10), D.ITEMS[id]["name"], 9)
					txt(Vector2(174, y + 10), "×%d" % inv[id], 8, Color("#6a6078"), HORIZONTAL_ALIGNMENT_RIGHT, 130)
			if not lst.is_empty():
				var id2: String = lst[mini(bsel, lst.size() - 1)]
				var ds: String = D.SPELLS[id2]["desc"] if bmenu == "magic" else D.item_desc(id2)
				var lines := wrap_text(ds, 290, 8)
				for i in mini(2, lines.size()):
					txt(Vector2(12, 151 + i * 10), lines[i], 8)
				txt(Vector2(12, 172), "Z — выбрать   X — назад", 7, Color("#7a7088"))



func draw_held_weapon(view: String, body: Rect2, pose: Transform2D) -> void:
	if equip.get("weapon", {}).is_empty():
		return
	var look := hero_look()
	var kind: String = look.get("weapon", "sword")
	# Точка хвата и размер взяты по рукояти каждого спрайта из атласа.
	var frame: Vector3 = {
		"stick": Vector3(121, 197, 47), "sword": Vector3(128, 204, 49), "axe": Vector3(99, 182, 44),
		"staff": Vector3(128, 171, 53), "dagger": Vector3(128, 181, 31), "spear": Vector3(117, 170, 56),
		"bow": Vector3(112, 124, 44),
	}.get(kind, Vector3(128, 204, 49))
	var color := Color(look.get("blade", Color("#c8d4e0")))
	var tint := Color.WHITE if color == Color("#c8d4e0") or kind == "stick" else color
	var weapon := painted.weapon(kind, tint)
	var side := "right" if view == "left" else view
	var hand: Vector2 = wardrobe.POSES[side][3]
	var tilt: float = {"down": 0.43, "up": 0.47, "right": 0.77, "battle": 0.87}[side]
	var grip := body.position + hand * body.size / 256.0
	var size := frame.z * body.size.x / 86.0
	draw_set_transform_matrix(pose * Transform2D(tilt, grip))
	draw_texture_rect(weapon, Rect2(-Vector2(frame.x, frame.y) * size / 256.0, Vector2.ONE * size), false)


# ---------- титульный экран ----------

func draw_title() -> void:
	var drift := Vector2(sin(t * 0.19) * 2.5, cos(t * 0.21))
	draw_texture_rect(painted.sheet("title"), Rect2(Vector2(-5, -4) + drift, Vector2(VW + 10, VH + 8)), false)
	draw_rect(Rect2(0, 0, VW, VH), Color("#19182b", 0.27))
	draw_air(Rect2(0, 35, VW, 123), Color("#f8dea0"), 22, 6.0)
	draw_line(Vector2(90, 60), Vector2(230, 60), Color("#ffdfa6", 0.65))
	draw_colored_polygon(PackedVector2Array([Vector2(160, 57), Vector2(164, 60), Vector2(160, 63), Vector2(156, 60)]), Color("#ffe4ab"))
	var heading := "ХРОНИКИ ТУМАНА"
	draw_string_outline(title_font, Vector2(0, 48), heading, HORIZONTAL_ALIGNMENT_CENTER, VW, 24, 2, INK)
	draw_string(title_font, Vector2(0, 48), heading, HORIZONTAL_ALIGNMENT_CENTER, VW, 24, Color("#fff1cc"))
	var opts := ["Новая игра"]
	if has_save:
		opts.append("Продолжить")
	box(Rect2(110, 132, 100, 14 + opts.size() * 12))
	for i in opts.size():
		var sel := i == title_sel
		var cx := 118.0 + (roundf(sin(t * 8.0) * 1.2) if sel else 0.0)
		if sel:
			draw_colored_polygon(PackedVector2Array([Vector2(cx, 139 + i * 12), Vector2(cx + 4, 142.5 + i * 12), Vector2(cx, 146 + i * 12)]), INK)
		txt(Vector2(126, 146 + i * 12), opts[i], 9, INK if sel else Color("#6a6078"))
	if naming:
		draw_naming()
		return
	if has_save and title_info != "" and title_sel == 1:
		var iw := font.get_string_size(title_info, HORIZONTAL_ALIGNMENT_LEFT, -1, 7).x + 12
		var ir := Rect2(roundf((VW - iw) / 2), 118, iw, 12)
		draw_rect(ir.grow(1), INK)
		draw_rect(ir, Color("#3a3050"))
		txt(Vector2(0, 127), title_info, 7, Color("#ffe8a0"), HORIZONTAL_ALIGNMENT_CENTER, VW)
	txt(Vector2(0, 176), "Z/Enter — выбрать   M — музыка   F11 — весь экран", 7, Color("#ffffff"), HORIZONTAL_ALIGNMENT_CENTER, VW)


# =====================================================================
# АВТОТЕСТ И СКРИНШОТЫ
func start_autotest() -> void:
	auto = true
	schools = ["water", "storm"]
	Engine.time_scale = 12.0
	check_map()
	start_game(false)


func begin_naming() -> void:
	naming = true
	name_buf = ""


func name_key(ev: InputEventKey, k: int) -> void:
	if k == KEY_ENTER or k == KEY_KP_ENTER:
		finish_naming()
	elif k == KEY_ESCAPE:
		naming = false
		music.play_sfx("cursor")
	elif k == KEY_BACKSPACE:
		if name_buf.length() > 0:
			name_buf = name_buf.substr(0, name_buf.length() - 1)
			music.play_sfx("cursor")
	elif k == KEY_TAB:
		name_buf = NAME_IDEAS.pick_random()
		music.play_sfx("cursor")
	elif ev.unicode > 0:
		var ch := char(ev.unicode)
		if name_buf.length() < 12 and name_rx.search(ch) != null and not (ch == " " and name_buf == ""):
			name_buf += ch
			music.play_sfx("blip")
		else:
			name_err_t = t


func finish_naming() -> void:
	var nm := name_buf.strip_edges()
	if nm == "":
		nm = NAME_IDEAS.pick_random()
	hero_name = nm.substr(0, 1).to_upper() + nm.substr(1)
	naming = false
	music.play_sfx("select")
	start_game(false)


func draw_naming() -> void:
	draw_rect(Rect2(0, 0, VW, VH), Color(0.05, 0.03, 0.1, 0.45))
	box(Rect2(60, 62, 200, 78))
	txt(Vector2(0, 78), "Как зовут героя?", 10, INK, HORIZONTAL_ALIGNMENT_CENTER, VW)
	var fr := Rect2(84, 86, 152, 18)
	draw_rect(fr, Color("#2a2438"))
	var shake := sin(t * 60.0) * 2.0 if t - name_err_t < 0.2 else 0.0
	var shown := name_buf if name_buf != "" else ""
	txt(Vector2(shake, 99), shown + ("_" if int(t * 2.5) % 2 == 0 else " "), 10, Color("#ffe8a0"), HORIZONTAL_ALIGNMENT_CENTER, VW)
	if name_buf == "" and int(t * 2.5) % 2 == 1:
		txt(Vector2(0, 99), "впиши имя…", 8, Color("#6a6078"), HORIZONTAL_ALIGNMENT_CENTER, VW)
	txt(Vector2(0, 114), "%d/12" % name_buf.length(), 6, Color("#8a8098"), HORIZONTAL_ALIGNMENT_RIGHT, 236)
	for i in 2:
		var r := Rect2(84 + i * 80, 120, 72, 13)
		chip.bg_color = Color("#ece2cc") if i == 0 else Color("#2a2438")
		chip.draw(get_canvas_item(), r)
		txt(Vector2(r.position.x, 130), ["Tab — случайное", "Enter — в путь!"][i], 7, INK if i == 0 else PAPER, HORIZONTAL_ALIGNMENT_CENTER, 72)


func read_title_info() -> void:
	title_info = ""
	if not has_save:
		return
	var d = JSON.parse_string(FileAccess.get_file_as_string(SAVE_PATH))
	if d is Dictionary and d.has("lvl") and d.has("pos"):
		var pp := Vector2i(int(d["pos"][0]), int(d["pos"][1]))
		title_info = "%s · ур.%d · %s" % [String(d.get("name", "Ян")), int(d["lvl"]), String(region(pp)["name"]).split(" · ")[0]]


func check_map() -> void:
	var seen := {Vector2i(5, 7): true}
	var queue: Array = [Vector2i(5, 7)]
	while queue.size() > 0:
		var p: Vector2i = queue.pop_back()
		for d in VEC.values():
			var nb: Vector2i = p + d
			if warps.has(nb):
				nb = warps[nb][0]
			elif not (tile_at(nb) in WALK + "L"):
				continue
			if not seen.has(nb):
				seen[nb] = true
				queue.append(nb)
	var bad := []
	for n in npcs:
		if not seen.has(n["pos"]):
			bad.append("npc " + n["id"])
	for p in chests:
		var ok := false
		for d in VEC.values():
			ok = ok or seen.has(p + d)
		if not ok:
			bad.append("chest %s" % p)
	for p in warps:
		var ok2 := false
		for d in VEC.values():
			ok2 = ok2 or seen.has(p + d)
		if not ok2:
			bad.append("warp %s" % p)
	print("MAPCHECK: ", "ok" if bad.is_empty() else str(bad))


func talk_to(id: String, off := Vector2i(0, 1)) -> bool:
	for n in npcs:
		if n["id"] == id:
			n["moving"] = false
			ptile = n["pos"] + off
			face = {Vector2i(0, 1): "up", Vector2i(-1, 0): "right", Vector2i(1, 0): "left", Vector2i(0, -1): "down"}[off]
			interact()
			return true
	return false


func item_power(id: String) -> int:
	if id == "":
		return 0
	var it: Dictionary = D.ITEMS[id]
	return it.get("atk", 0) + it.get("def", 0) + it.get("str", 0) + it.get("agi", 0) + it.get("int", 0)


func auto_step(delta: float) -> void:
	auto_t += delta
	if dlg_active:
		dlg_advance()
		dlg_advance()
		return
	if not choice.is_empty():
		choose(0 if randf() < 0.75 else randi() % choice["opts"].size())
		return
	if state == BATTLE and bmenu != "":
		auto_battle()
		return
	if state != WORLD or moving:
		return
	menu_open = false
	shop_open = false
	craft_open = ""
	fishing = {}
	while statp > 0:
		set_stat_point(["str", "int", "agi", "str", "int"][(lvl + statp) % 5])
	if mage_mode:
		for id in D.SPELL_ORDER:
			if mage_adv or not D.SPELLS[id].get("adv", false):
				learn(id)
		mage_mode = false
		mage_adv = false
	elif D.SPELL_ORDER.any(func(id): return can_learn(id) and (boss_defeated or not D.SPELLS[id].get("adv", false))):
		stats["mage"] = stats.get("mage", 0) + 1
		talk_to("mage3" if boss_defeated else "mage")
		return
	for rc in D.RECIPES:
		var it: Dictionary = D.ITEMS[rc["out"]]
		if it.has("slot"):
			if not has_gear(rc["out"]) and gear_score(gear_from_id(rc["out"])) > gear_score(equip[it["slot"]]) and craft(rc):
				pass
		elif inv.get(rc["out"], 0) < 4 and craft(rc):
			pass
	for id in ["sword", "chain", "leather"]:
		var slot: String = D.ITEMS[id]["slot"]
		if gold > D.ITEMS[id]["price"] + 60 and gear_score(gear_from_id(id)) > gear_score(equip[slot]):
			gold -= D.ITEMS[id]["price"]
			add_item(id)
	auto_gear()
	if pets.size() > 1:
		var best_p := 0
		for i in pets.size():
			if pet_lv(pets[i]) > pet_lv(pets[best_p]):
				best_p = i
		pet_i = best_p
	if gold > 60 and inv.get("treat", 0) < 2 and pets.size() < 3:
		gold -= 25
		add_item("treat")
	while gold > 40 and inv.get("potion", 0) < 6:
		gold -= 15
		add_item("potion")
	while boss_defeated and gold > 300 and inv.get("megapotion", 0) < 5:
		gold -= 120
		add_item("megapotion")
	if boss_defeated and not flags.has("auto_p1"):
		flags["auto_p1"] = true
		Engine.time_scale = 16.0
		print("ФАЗА 1 OK: Мара побеждена. lvl=%d stats=%s время=%.0fс" % [lvl, stats, auto_t])
		sq_selftest()
		home_selftest()
		peddler_selftest()
		print("  репутация=%s квесты=%s" % [rep, quests])
	if flags.has("ashlord"):
		print("AUTOTEST OK: Цмок побеждён. lvl=%d st=%s stats=%s время=%.0fс" % [lvl, st, stats, auto_t])
		print("  репутация=%s достижения=%d/%d бестиарий=%d/%d" % [rep, ach.size(), ACH.size(), bestiary_seen(), D.SPECIES.size()])
		print("  питомцы=%s активный=%d" % [pets, pet_i])
		print("  квесты=%s связки=%s" % [quests, known.keys().filter(func(k): return k.begins_with("combo"))])
		print("  экипировка=%s" % [D.SLOTS.map(func(sl): return "%s:%s[%d]" % [sl, equip[sl].get("name", "—"), int(equip[sl].get("r", -1))])])
		print("  сумки=%s ячейки=%d/%d вещей=%d атака=%d защита=%d hp=%d" % [bags, used_slots(), capacity(), gear.size(), atk(), defense(), max_hp()])
		get_tree().quit()
		return
	if auto_t > 30000.0:
		print("AUTOTEST TIMEOUT: lvl=%d stats=%s квесты=%s" % [lvl, stats, quests])
		get_tree().quit()
		return
	if hp < max_hp() * 0.35:
		if boss_defeated:
			talk_to("healer3")
		else:
			talk_to("healer", Vector2i(0, -1))
		return
	# сюжет и квесты
	if not flags.has("dagger"):
		talk_to("elder")
		return
	if q("cat") == 0:
		talk_to("woman")
		return
	if q("cat") == 1:
		if flags.has("cat_found"):
			talk_to("woman")
		else:
			talk_to("cat")
		return
	if not flags.has("fisher"):
		talk_to("fisher", Vector2i(-1, 0))
		return
	if q("shiny") == 0 or (q("shiny") == 1 and flags.has("shiny_won")):
		talk_to("kid")
		return
	if not flags.has("mayor"):
		talk_to("mayor")
		return
	if q("soup") == 0 or (q("soup") == 1 and inv.get("cap", 0) >= 4):
		talk_to("cook")
		return
	if q("golems") == 0 or (q("golems") == 1 and kills.get("golem", 0) >= 4):
		talk_to("miner")
		return
	if q("fish") == 1:
		if inv.has("goldfish"):
			talk_to("fisher", Vector2i(-1, 0))
			return
		if randf() < 0.02:
			catch_fish()
			return
	if lvl >= 8:
		for p in chests:
			if not flags.has("chest_%d_%d" % [p.x, p.y]):
				open_chest(p)
				return
	if boss_defeated:
		if q("main2") == 0:
			talk_to("headman")
			return
		if q("wolves") == 0 or (q("wolves") == 1 and wolves_done() >= 6):
			talk_to("hunter")
			return
		if q("shards") == 0 or (q("shards") == 1 and inv.get("starshard", 0) >= 5):
			talk_to("commander")
			return
		if hp == max_hp() and lvl >= 44:
			stats["ashlord_tries"] = stats.get("ashlord_tries", 0) + 1
			talk_to("ashlord")
			return
		var want2 := "ash1" if lvl < 20 else ("ash2" if lvl < 28 else ("snow" if lvl < 35 else "ruins"))
		if region(ptile)["enc"] != want2:
			ptile = zone_spot(want2)
		if randf() < 0.1 or auto_dir == "":
			auto_dir = ["up", "down", "left", "right"].pick_random()
		return
	if hp == max_hp():
		if lvl >= 15 and inv.has("lantern"):
			talk_to("boss")
			return
		if lvl >= 13 and not flags.has("sguard"):
			talk_to("sguard")
			return
		if lvl >= 11 and not flags.has("cgolem"):
			talk_to("cgolem")
			return
	var want := "route" if lvl < 4 else ("forest" if lvl < 8 else ("cave" if lvl < 11 else "tower"))
	if region(ptile)["enc"] != want or tile_at(ptile) == "L":
		ptile = {"route": Vector2i(31, 12), "forest": Vector2i(40, 24), "cave": CAVE.position + Vector2i(14, 6), "tower": ROOMS[0].position + Vector2i(10, 9)}[want]
	if randf() < 0.1 or auto_dir == "":
		auto_dir = ["up", "down", "left", "right"].pick_random()


func auto_battle() -> void:
	if bmenu != "main":
		bmenu = "main"
	if rage >= 100.0:
		do_round(act_limit)
		return
	var best := ""
	var best_d := 0.0
	for id in spells:
		var s: Dictionary = D.SPELLS[id]
		if s["kind"] == "dmg" and mp >= s["mp"]:
			var d: float = (s["pow"] + matk() * 1.1) * D.mult(s["el"], enemy["el"]) * D.COMBOS.get(last_act + ">" + id, {}).get("mult", 1.0)
			if s["el"] in enemy["weak"] and enemy["broken"] == 0:
				d *= 1.3
			if d > best_d:
				best_d = d
				best = id
	if hp < max_hp() * 0.35:
		if "heal" in spells and mp >= 4:
			do_round(func(): return act_spell("heal"))
			return
		for id in ["elixir", "megapotion", "stew", "hipotion", "potion"]:
			if inv.has(id):
				do_round(func(): return act_item(id))
				return
	if inv.has("treat") and pets.size() < 3 and not enemy["mini"] and not enemy["boss"] and enemy["hp"] < enemy["mhp"] * 0.4:
		do_round(func(): return act_item("treat"))
		return
	if hst.has("poison") and inv.has("antidote") and randf() < 0.5:
		do_round(func(): return act_item("antidote"))
		return
	if "bolt" in spells and mp >= 11 and last_act != "wave" and randf() < 0.3:
		do_round(func(): return act_spell("wave"))
		return
	if best != "" and best_d > atk() * 1.2:
		do_round(func(): return act_spell(best))
		return
	do_round(act_attack)


func screenshot_path(name: String) -> String:
	var dir := ProjectSettings.globalize_path("res://_shots")
	DirAccess.make_dir_recursive_absolute(dir)
	return dir.path_join(name + ".png")


func snap(name: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(screenshot_path(name))


func wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


func goto(p: Vector2i, mode := 2) -> void:
	ptile = p
	time_mode = mode
	cam = cam_target()
	zone = zone_of(ptile)
	show_banner(zone)


func shots() -> void:
	await wait(0.8)
	await snap("1_title")
	start_game(false)
	dlg_active = false
	goto(Vector2i(74, 8))
	await wait(0.6)
	await snap("2_kamenka")
	goto(Vector2i(86, 15))
	await wait(0.4)
	await snap("3_tower_out")
	goto(CAVE.position + Vector2i(14, 9))
	await wait(0.5)
	await snap("4_cave")
	goto(ROOMS[1].position + Vector2i(10, 6))
	await wait(0.5)
	await snap("5_tower_in")
	goto(Vector2i(47, 12))
	face = "right"
	add_item("rod")
	start_fishing(Vector2i(49, 12))
	fishing["bite"] = t
	await wait(0.2)
	await snap("6_fishing")
	fishing = {}
	quests = {"main": 1, "cat": 2, "soup": 1, "golems": 1}
	flags["mayor"] = true
	known["combo:wave>bolt"] = true
	menu_open = true
	menu_tab = 3
	menu_sel = 0
	await wait(0.3)
	await snap("7_journal")
	menu_open = false
	for k in ["core_fire", "stone", "chitin", "gel", "petal"]:
		add_item(k, 2)
	gold = 200
	open_craft("forge")
	await wait(0.3)
	await snap("8_forge")
	craft_open = ""
	open_shop(D.SHOP2)
	shop_mode = 1
	await wait(0.3)
	await snap("9_shop_sell")
	shop_open = false
	goto(CAVE.position + Vector2i(14, 9))
	battle_zone = "cave"
	enter_battle("cslime", 9, false)
	known[enemy["sp"] + ":" + enemy["el"] + ":" + enemy["weak"][0]] = true
	enemy["sh"] = 1
	rage = 70.0
	await wait(1.4)
	await snap("10_battle")
	dlg_advance()
	dlg_advance()
	spells = ["spark", "wave", "bolt"]
	last_act = "wave"
	await wait(0.3)
	bmenu = "magic"
	bsel = 2
	await wait(0.2)
	await snap("11_battle_combo")
	bmenu = "main"
	pets = [{"sp": "fox", "el": "fire", "name": "Огненный лис", "xp": 14}, {"sp": "wisp", "el": "storm", "name": "Грозовой огонёк", "xp": 3}]
	pet_i = 0
	enter_battle("sguard", 13, false)
	await wait(1.4)
	await snap("12_miniboss")
	dlg_active = false
	state = WORLD
	enemy = {}
	goto(Vector2i(31, 8))
	face = "right"
	await wait(0.4)
	await snap("13_pet_world")
	menu_open = true
	menu_tab = 3
	menu_sel = 0
	await wait(0.3)
	await snap("14_pets_menu")
	lvl = 12
	for i in 14:
		gear.append(make_gear(D.BASES.keys()[i % D.BASES.size()], 7 + i % 6, [0, 1, 2, 3, 1, 2, 4, 0][i % 8]))
	equip["head"] = make_gear("helm", 11, 3)
	equip["neck"] = make_gear("amulet", 11, 4)
	equip["legs"] = make_gear("greaves", 10, 2)
	equip["feet"] = make_gear("boots", 9, 1)
	equip["ring"] = make_gear("ring", 12, 3)
	equip["weapon"] = make_gear("sword", 12, 4)
	bags = ["satchel", "pouch", "", ""]
	inv["pack"] = 1
	statp = 2
	equip["head"] = make_set_piece("stone", "helm", 11)
	equip["chest"] = make_set_piece("stone", "mail", 11)
	equip["legs"] = make_set_piece("stone", "greaves", 10)
	equip["weapon"] = make_gear("axe", 12, 4)
	menu_tab = 0
	menu_sel = 2
	await wait(0.3)
	await snap("15_character")
	menu_tab = 1
	menu_sel = 1
	await wait(0.3)
	await snap("16_bags")
	menu_open = false
	open_shop(D.SHOP2)
	shop_mode = 1
	await wait(0.3)
	await snap("17_shop_gear")
	shop_open = false
	goto(CAVE.position + Vector2i(10, 7))
	await wait(0.5)
	await snap("18_hud_cave")
	goto(Vector2i(40, 8))
	face = "down"
	await wait(0.4)
	await snap("19_grass_path")
	battle_zone = "tower"
	enter_battle("imp", 11, false)
	await wait(1.4)
	dlg_active = false
	for el in ["fire", "water", "nature", "stone", "dark", "storm"]:
		spell_fx(el, true)
		await wait(0.42 if el == "fire" else 0.3)
		await snap("20_fx_" + el)
		await wait(0.6)
	attack_fx()
	await wait(0.18)
	await snap("21_fx_axe")
	await wait(0.8)
	state = WORLD
	enemy = {}
	bq = []
	dlg_active = false
	boss_defeated = true
	npcs = npcs.filter(func(n): return n["id"] != "gate")
	goto(Vector2i(114, 13))
	face = "up"
	flags.erase("met_headman")
	await wait(0.5)
	interact()
	choice["sel"] = 1
	await wait(0.3)
	await snap("22_choice_lyntupy")
	choice = {}
	dlg_active = false
	rep = {"brod": 7, "kamenka": -6, "ugol": 12, "zastava": 2}
	goto(Vector2i(144, 8))
	await wait(0.5)
	await snap("23_dudutki")
	goto(Vector2i(131, 7))
	await wait(0.5)
	await snap("24_svyataya_gora")
	goto(Vector2i(101, 9))
	await wait(0.5)
	await snap("25_naroch")
	goto(Vector2i(147, 31))
	await wait(0.5)
	await snap("26_kreva")
	goto(Vector2i(117, 20))
	await wait(0.5)
	await snap("27_braslav")
	quests["main2"] = 1
	menu_open = true
	menu_tab = 4
	menu_sel = menu_list().find("rep")
	await wait(0.3)
	await snap("28_rep_journal")
	for sp2 in ["slime", "shroom", "flower", "owl", "fox", "bat", "wisp", "snake", "golem", "iceslime", "yeti", "ashwolf", "boss"]:
		known["lore:" + sp2] = true
		kills["k_" + sp2] = randi_range(1, 14)
	menu_tab = 5
	menu_sel = 9
	await wait(0.3)
	await snap("32_bestiary")
	check_ach()
	ach_queue.clear()
	menu_tab = 6
	menu_sel = 10
	await wait(0.3)
	await snap("33_achievements")
	menu_open = false
	ach_queue = ["k10_slime"]
	toast_t = -10.0
	await wait(0.3)
	await snap("34_ach_toast")
	goto(Vector2i(58, 9))
	await wait(0.3)
	shop_v = "kamenka"
	open_shop(D.SHOP2)
	await wait(0.3)
	await snap("29_shop_lowrep")
	shop_open = false
	goto(Vector2i(117, 9))
	await wait(0.4)
	click_to(Vector2i(121, 13))
	await wait(0.25)
	await snap("30_mouse_walk")
	click_path.clear()
	moving = false
	battle_zone = "tower"
	lvl = 45
	enter_battle("ashlord", 45, true)
	await wait(1.4)
	await snap("31_ashlord")
	dlg_active = false
	known.erase("lore:iceslime")
	enter_battle("iceslime", 30, false)
	await wait(1.2)
	dlg_advance()
	dlg_advance()
	await wait(0.6)
	await snap("35_lore_battle")
	dlg_active = false
	var scenes := [["route", Vector2i(35, 8), "flower", 3], ["forest", Vector2i(30, 26), "fox", 6], ["lair", Vector2i(50, 34), "wisp", 8],
		["cave", CAVE.position + Vector2i(14, 9), "cslime", 9], ["tower", ROOMS[0].position + Vector2i(4, 3), "imp", 12],
		["lair", Vector2i(100, 8), "cinder", 16], ["lair", Vector2i(112, 26), "magmasnake", 24], ["cave", Vector2i(131, 8), "frostowl", 30], ["tower", Vector2i(140, 30), "starguard", 40]]
	for i in scenes.size():
		var scn: Array = scenes[i]
		goto(scn[1])
		battle_zone = scn[0]
		enter_battle(scn[2], scn[3], false)
		await wait(1.3)
		dlg_active = false
		await snap("4%d_bg_%s" % [i, battle_scene()])
	state = WORLD
	goto(Vector2i(17, 7))
	menu_open = true
	menu_tab = SETTINGS_TAB
	menu_sel = 2
	await wait(0.3)
	await snap("50_system_menu")
	sys_confirm = sys_items().find("title")
	menu_sel = sys_confirm
	await wait(0.2)
	await snap("51_system_confirm")
	menu_open = false
	sys_confirm = -1
	lvl = 5
	quests.erase("kid_1")
	for n in npcs:
		if n["id"] == "kid":
			n["wander"] = false
			goto(n["pos"] + Vector2i(0, 1))
			await wait(0.3)
			await snap("52_quest_mark")
			sq_try(n)
	await wait(0.6)
	await snap("53_quest_offer")
	choose(0)
	await wait(0.3)
	dlg_active = false
	menu_open = true
	menu_tab = 4
	menu_sel = 0
	await wait(0.3)
	await snap("54_quest_journal")
	# школы магии
	schools = []
	menu_tab = 2
	menu_sel = 1
	school_pick = "storm"
	await wait(0.3)
	await snap("55_school_pick")
	schools = ["fire", "dark"]
	sp = 6
	menu_sel = 3
	await wait(0.3)
	await snap("56_school_spells")
	# крафт
	inv["branch"] = 3
	inv["plume"] = 4
	inv["gel"] = 2
	inv["repairkit"] = 1
	gear.append(make_gear("mail", 8, 2))
	gear[-1]["dur"] = 12
	menu_tab = CRAFT_TAB
	var wl := wb_list()
	craft_a = {"i": "branch"}
	craft_b = {"i": "plume"}
	menu_sel = 0
	await wait(0.3)
	await snap("57_craft_combine")
	craft_a = {"g": gear.size() - 1}
	craft_b = {"i": "gel"}
	menu_sel = mini(wl.size() - 1, 3)
	await wait(0.3)
	await snap("58_craft_gear")
	craft_a = {}
	craft_b = {}
	menu_open = false
	# лук и реплика
	equip["weapon"] = make_gear("bow", 10, 2)
	inv["arrow"] = 12
	goto(Vector2i(35, 8))
	battle_zone = "route"
	enter_battle("fox", 6, false)
	await wait(1.3)
	dlg_active = false
	bark = {"s": D.BARKS["fox"][4], "t": t}
	await wait(0.4)
	await snap("59_bow_bark")
	# дом
	state = WORLD
	battle_over = false
	enemy = {}
	gold = 900
	home_up = {"oven": true, "bench": true, "garden": true, "map": true, "trophy": true}
	build_home_room()
	compute_keys()
	goto(HOME_BED + Vector2i(3, 2))
	face = "up"
	await wait(0.4)
	await snap("60_home")
	open_home_shop("home")
	shop_sel = 5
	await wait(0.3)
	await snap("61_home_ledger")
	shop_open = false
	inv["herb"] = 5
	stash = {"petal": 4, "ore": 2}
	stash_gear = [make_gear("sword", 9, 3)]
	open_home_shop("stash")
	await wait(0.3)
	await snap("62_home_stash")
	shop_open = false
	shop_kind = ""
	known["rcp:leather_mat+ore"] = true
	known["rcp:cap+herb"] = true
	menu_open = true
	menu_tab = CRAFT_TAB
	wb_book = true
	menu_sel = 2
	await wait(0.3)
	await snap("63_recipe_book")
	wb_book = false
	inv["cap"] = 1
	craft_a = {"i": "cap"}
	craft_b = {"i": "petal"} if inv.has("petal") else {"i": "herb"}
	inv["ember"] = 1
	craft_b = {"i": "ember"}
	menu_sel = 0
	await wait(0.3)
	await snap("64_craft_unknown")
	get_tree().quit()


func gsum(k: String) -> int:
	var v := set_bonus(k)
	for s in equip:
		var g: Dictionary = equip[s]
		if not g.is_empty() and int(g.get("dur", 1)) > 0:
			v += int(g["st"].get(k, 0))
	return v


func empty_equip() -> Dictionary:
	var e := {}
	for s in D.SLOTS:
		e[s] = {}
	return e


func make_gear(base: String, ilvl: int, r: int) -> Dictionary:
	var b: Dictionary = D.BASES[base]
	var m: float = D.RAR[r][2]
	var stv := {}
	if b.has("atk"):
		stv["atk"] = maxi(1, roundi(float(b["atk"]) * (0.6 + ilvl * 0.25) * m))
	if b.has("def"):
		stv["def"] = maxi(1, roundi(float(b["def"]) * (0.3 + ilvl * 0.15) * m))
	for k in ["str", "agi", "int"]:
		if b.has(k):
			stv[k] = maxi(1, roundi(float(b[k]) * (1.0 + ilvl / 4.0) * m))
	var slot: String = b["slot"]
	var n_aff: int = D.RAR[r][3]
	if slot in ["ring", "neck"] and r > 0:
		n_aff += 1
	var pool: Array = D.AFFIX.keys()
	pool.shuffle()
	var first_aff := ""
	for i in mini(n_aff, pool.size()):
		var k: String = pool[i]
		var v := 0.0
		match k:
			"hp":
				v = (4 + ilvl * 1.5) * m
			"crit":
				v = (1 + ilvl / 6.0) * m
			"def":
				v = (1 + ilvl / 5.0) * m
			_:
				v = (1 + ilvl / 5.0) * m
		stv[k] = int(stv.get(k, 0)) + maxi(1, roundi(v))
		if first_aff == "":
			first_aff = k
	var g := {"base": base, "slot": slot, "r": r, "ilvl": ilvl, "req": maxi(1, ilvl - 1), "st": stv}
	if slot == "weapon" and r >= 3 and randf() < 0.5:
		g["el"] = ["fire", "water", "nature", "storm", "stone", "dark"].pick_random()
	var gi: int = b["g"]
	var pre: String = D.JUNK[gi]
	if r > 0:
		for pp in D.PREFIX:
			if ilvl >= int(pp[0]):
				pre = pp[1][gi]
	if g.has("el"):
		pre = D.ELEM[g["el"]][1]
	var nm: String = pre + " " + str(b["n"])
	if first_aff != "":
		nm += " " + str(D.AFFIX[first_aff])
	g["name"] = nm
	g["price"] = 2 + ilvl if r == 0 else int((4 + ilvl * 2) * pow(r + 1, 1.5))
	g["mdur"] = 30 + r * 10 + ilvl
	g["dur"] = g["mdur"]
	return g


func gear_from_id(id: String) -> Dictionary:
	var it: Dictionary = D.ITEMS[id]
	var stv := {}
	for k in ["atk", "def", "str", "agi", "int"]:
		if it.has(k):
			stv[k] = int(it[k])
	var g := {"base": it["base"], "slot": it["slot"], "r": int(it["r"]), "ilvl": clampi(int(it["price"]) / 35, 1, 15),
		"req": 1, "st": stv, "name": it["name"], "price": maxi(1, int(it["price"]) / 2), "src": id}
	if it.has("el"):
		g["el"] = it["el"]
	g["mdur"] = 30 + int(it["r"]) * 10 + int(g["ilvl"])
	g["dur"] = g["mdur"]
	return g


func norm_gear(g: Dictionary) -> Dictionary:
	if g.is_empty():
		return {}
	for k in ["r", "ilvl", "req", "price"]:
		g[k] = int(g.get(k, 1))
	g["mdur"] = int(g.get("mdur", 30 + int(g["r"]) * 10 + int(g["ilvl"])))
	g["dur"] = int(g.get("dur", g["mdur"]))
	g["upg"] = int(g.get("upg", 0))
	var stv := {}
	for k in g.get("st", {}):
		stv[k] = int(g["st"][k])
	g["st"] = stv
	return g


func gear_score(g: Dictionary) -> float:
	if g.is_empty():
		return 0.0
	var s: Dictionary = g["st"]
	var pen := 0.3 if D.BASES.get(g.get("base", ""), {}).get("ranged", false) and not (inv.has("arrow") or inv.has("firearrow")) else 1.0
	if int(g.get("dur", 1)) <= 0:
		pen = 0.1
	return pen * s.get("atk", 0) * 2.0 + s.get("def", 0) * 1.5 + (s.get("str", 0) + s.get("agi", 0) + s.get("int", 0)) * 1.5 + s.get("hp", 0) * 0.25 + s.get("crit", 0) * 1.2 + (2.0 if g.has("el") else 0.0)


func capacity() -> int:
	var c := 16
	for b in bags:
		if b != "":
			c += int(D.ITEMS[b]["size"])
	return c


func used_slots() -> int:
	var n := gear.size()
	for id in inv:
		if D.ITEMS[id].get("kind", "") != "key":
			n += ceili(float(inv[id]) / D.stack_limit(id))
	return n


func bag_full() -> bool:
	return used_slots() >= capacity()


func add_gear(g: Dictionary) -> bool:
	if bag_full():
		show_toast("Сумки полны! Пропало: " + str(g["name"]))
		return false
	gear.append(g)
	return true


func refit(oh: int, om: int) -> void:
	hp = clampi(hp + max_hp() - oh, 1, max_hp())
	mp = clampi(mp + max_mp() - om, 0, max_mp())


func equip_gear(i: int) -> void:
	var g: Dictionary = gear[i]
	if int(g["req"]) > lvl:
		music.play_sfx("miss")
		show_toast("Нужен уровень %d" % g["req"])
		return
	var oh := max_hp()
	var om := max_mp()
	gear.remove_at(i)
	var old: Dictionary = equip[g["slot"]]
	equip[g["slot"]] = g
	if not old.is_empty():
		gear.insert(i, old)
	refit(oh, om)
	music.play_sfx("select")
	show_toast("Надето: " + str(g["name"]))


func unequip(slot: String) -> void:
	var g: Dictionary = equip[slot]
	if g.is_empty():
		return
	if bag_full():
		show_toast("Сумки полны")
		return
	var oh := max_hp()
	var om := max_mp()
	equip[slot] = {}
	gear.append(g)
	refit(oh, om)
	music.play_sfx("cursor")
	show_toast("Снято: " + str(g["name"]))


func has_gear(id: String) -> bool:
	for g in gear + equip.values():
		if g.get("src", "") == id:
			return true
	return false


func bag_cells() -> Array:
	var out := []
	for i in gear.size():
		out.append({"g": i})
	var ids := inv.keys()
	ids.sort_custom(func(a, b): return item_rank(a) < item_rank(b) or (item_rank(a) == item_rank(b) and a < b))
	for id in ids:
		var n: int = inv[id]
		if D.ITEMS[id].get("kind", "") == "key":
			out.append({"id": id, "n": n})
			continue
		var limit := D.stack_limit(id)
		while n > 0:
			out.append({"id": id, "n": mini(limit, n)})
			n -= limit
	return out


func roll_gear() -> Dictionary:
	var r := 0
	if enemy["boss"]:
		r = 5
	elif enemy["mini"]:
		r = 4
	elif enemy["shiny"]:
		r = 4 if randf() < 0.3 else 3
	else:
		if randf() > 0.35:
			return {}
		var x := randf()
		r = 0 if x < 0.3 else (1 if x < 0.68 else (2 if x < 0.9 else (3 if x < 0.98 else 4)))
	var ilvl: int = maxi(1, int(enemy["lvl"]) + randi_range(-1, 1))
	return make_gear(D.BASES.keys().pick_random(), ilvl, r)


func loot_gear(g: Dictionary) -> float:
	if add_gear(g):
		music.play_sfx("coin")
		stats["loot_r%d" % g["r"]] = stats.get("loot_r%d" % g["r"], 0) + 1
	return 0.0


func discard_cell(c: Dictionary) -> void:
	if c.has("g"):
		var g: Dictionary = gear[c["g"]]
		gear.remove_at(c["g"])
		show_toast("Выброшено: " + str(g["name"]))
	else:
		var id: String = c["id"]
		if D.ITEMS[id].get("kind", "") == "key":
			show_toast("Важную вещь нельзя выбросить")
			return
		inv[id] = int(inv[id]) - int(c["n"])
		if inv[id] <= 0:
			inv.erase(id)
		show_toast("Выброшено: " + str(D.ITEMS[id]["name"]))
	music.play_sfx("cursor")


# ---------- иконки ----------
const BORDER := ["#7a7a7a", "#d8d0c0", "#30c040", "#3a8af8", "#b858f8", "#f08a20"]


func icon_tex(kind: String, col: Color) -> Texture2D:
	var key := "icon:%s:%s" % [kind, col.to_html()]
	if not cache.has(key):
		cache[key] = art.icon(kind, col)
	return cache[key]


func gear_icon(g: Dictionary) -> Texture2D:
	var tint := Color.WHITE
	if g.has("el"):
		tint = Color(D.ELEM[g["el"]][2])
	elif g.has("set"):
		tint = Color(D.SETS[g["set"]]["col"])
	elif int(g["r"]) >= 2:
		tint = rar_col(int(g["r"])).lightened(0.18)
	var id: String = g.get("src", "")
	var kind: String = g["base"]
	if g["slot"] == "weapon":
		return painted.weapon("stick" if id == "stick" else kind, tint)
	var texture := painted.item(id, tint)
	return texture if texture != null else painted.item(kind, tint)


func item_icon(id: String) -> Texture2D:
	var item: Dictionary = D.ITEMS[id]
	if item.has("slot"):
		return gear_icon(gear_from_id(id))
	if id.begins_with("core_"):
		return painted.item("core", Color(D.ELEM[id.substr(5)][2]))
	return painted.item(id)


func rar_col(r: int) -> Color:
	return Color(D.RAR[r][1])


func slot_box(pos: Vector2, tex2: Texture2D, r: int, sel: bool, sz := 16.0) -> void:
	draw_rect(Rect2(pos, Vector2(sz, sz)), Color("#2e2838"))
	if tex2:
		draw_rect(Rect2(pos + Vector2(1, 1), Vector2(sz - 2, sz - 2)), Color("#433a52"))
		var inset := maxf(1.0, (sz - 14.0) / 2.0)
		draw_texture_rect(tex2, Rect2(pos + Vector2.ONE * inset, Vector2.ONE * (sz - inset * 2.0)), false)
		draw_rect(Rect2(pos, Vector2(sz, sz)), Color(BORDER[r]), false, 1.0)
	if sel:
		draw_rect(Rect2(pos - Vector2(1, 1), Vector2(sz + 2, sz + 2)), Color("#ffe040"), false, 1.0)


# ---------- подсказки ----------


func gear_stat_text(k: String, v: int) -> String:
	return ("+%d%% крит" % v) if k == "crit" else "+%d %s" % [v, D.STAT_LABEL[k]]


func cmp_lines(g: Dictionary) -> Array:
	var cur: Dictionary = equip[g["slot"]]
	var out := []
	for k in D.STAT_ORDER:
		var a: int = g["st"].get(k, 0)
		var b: int = 0 if cur.is_empty() else int(cur["st"].get(k, 0))
		if a != b:
			out.append(["%s%d %s" % ["+" if a > b else "", a - b, D.STAT_LABEL[k]], Color("#1e9a2a") if a > b else Color("#c83a3a")])
	return out


func tip_lines(c: Dictionary) -> Array:
	# [текст, цвет, размер]
	var gray := Color("#6a6078")
	var out := []
	if c.has("g") or c.has("gear"):
		var g: Dictionary = gear[c["g"]] if c.has("g") else c["gear"]
		var r: int = g["r"]
		out.append([g["name"], Color(D.SETS[g["set"]]["col"]).darkened(0.2) if g.has("set") else rar_col(r), 9])
		out.append(["%s · %s" % ["Комплект" if g.has("set") else D.RAR[r][0], D.SLOT_NAMES[g["slot"]]], gray, 7])
		for k in D.STAT_ORDER:
			if g["st"].has(k):
				out.append([gear_stat_text(k, g["st"][k]), INK if k in ["atk", "def"] else Color("#1e9a2a"), 8])
		if g.has("el"):
			out.append(["Стихия: " + D.ELEM[g["el"]][0], Color(D.ELEM[g["el"]][2]).darkened(0.35), 8])
		if g.has("set"):
			var sd: Dictionary = D.SETS[g["set"]]
			var n: int = set_counts().get(g["set"], 0)
			out.append(["%s (%d/%d)" % [sd["name"], n, sd["pieces"].size()], Color("#a07a10"), 8])
			for b in sd["bonus"]:
				out.append(["(%d) %s" % [b[0], b[2]], Color("#1e9a2a") if n >= int(b[0]) else Color("#9a90a8"), 7])
		if g.has("mdur"):
			out.append(["Прочность %d/%d%s" % [int(g["dur"]), int(g["mdur"]), " — СЛОМАНО" if int(g["dur"]) <= 0 else ""], Color("#c83a3a") if int(g["dur"]) * 4 < int(g["mdur"]) else Color("#6a6078"), 7])
		if D.BASES.get(g["base"], {}).get("ranged", false):
			out.append(["Дальний бой: урон от Ловкости, нужны стрелы", Color("#4a6ab0"), 7])
		elif g["slot"] == "weapon":
			out.append(["Ближний бой: урон от Силы", Color("#6a6078"), 7])
		out.append(["Уровень предмета %d" % g["ilvl"], Color("#a07a10"), 7])
		if int(g["req"]) > 1:
			out.append(["Требуется уровень %d" % g["req"], Color("#c83a3a") if int(g["req"]) > lvl else gray, 7])
		out.append(["Цена продажи: %d мон." % g["price"], gray, 7])
		if c.has("g"):
			var cl := cmp_lines(g)
			if not cl.is_empty():
				out.append(["Если надеть:", gray, 7])
				out.append_array(cl.map(func(x): return [x[0], x[1], 8]))
	else:
		var id: String = c["id"]
		out.append([D.ITEMS[id]["name"], INK, 9])
		var quantity: int = inv.get(id, c.get("n", 1))
		out.append(["В сумке: %d" % quantity, gray, 7])
		out.append([{"mat": "Материал", "key": "Важная вещь", "bag": "Сумка", "goods": "Товар", "ammo": "Боеприпасы"}.get(D.ITEMS[id].get("kind", ""), "Расходуемое"), gray, 7])
		out.append([D.item_desc(id), Color("#4a4058"), 8])
		if sell_price(id) > 0:
			out.append(["Цена продажи: %d мон." % sell_price(id), gray, 7])
	return out


# ---------- маг ----------


func draw_tip(lines: Array, x: float, y: float, w: float, maxy: float) -> void:
	for l in lines:
		for s in wrap_text(l[0], w, l[2]):
			if y + l[2] > maxy:
				return
			y += l[2] + 2
			txt(Vector2(x, y), s, l[2], l[1])


# ---------- меню ----------
const DOLL := ["head", "neck", "chest", "belt", "legs", "feet", "ring", "weapon"]


func char_input(dir: String, ok: bool) -> void:
	var grp := 0 if menu_sel < 4 else (1 if menu_sel < 8 else 2)
	var idx := menu_sel - grp * 4
	if dir == "up" or dir == "down":
		idx = posmod(idx + (1 if dir == "down" else -1), 3 if grp == 2 else 4)
	elif dir == "left" or dir == "right":
		grp = posmod(grp + (1 if dir == "right" else -1), 3)
		idx = mini(idx, 2 if grp == 2 else 3)
	elif ok:
		if grp < 2:
			unequip(DOLL[menu_sel])
		else:
			set_stat_point(["str", "agi", "int"][idx])
		return
	else:
		return
	menu_sel = grp * 4 + idx
	music.play_sfx("cursor")


const BAG_COLS := 9


func bags_input(dir: String, ok: bool) -> void:
	var cells := bag_cells()
	var n := cells.size()
	if n == 0:
		return
	menu_sel = clampi(menu_sel, 0, n - 1)
	if last_key == KEY_R:
		discard_cell(cells[menu_sel])
	elif dir != "":
		var dd: int = {"left": -1, "right": 1, "up": -BAG_COLS, "down": BAG_COLS}[dir]
		menu_sel = clampi(menu_sel + dd, 0, n - 1)
		music.play_sfx("cursor")
		return
	elif ok:
		var c: Dictionary = cells[menu_sel]
		if c.has("g"):
			equip_gear(c["g"])
		else:
			use_item_field(c["id"])
	else:
		return
	menu_sel = clampi(menu_sel, 0, maxi(0, bag_cells().size() - 1))


func junk_value() -> int:
	var v := 0
	for g in gear:
		if int(g["r"]) == 0:
			v += int(g["price"])
	return v


func draw_character() -> void:
	# кукла: слева 4 слота, справа 4 слота, между ними — герой
	for i in 8:
		var col := 0 if i < 4 else 1
		var pos := Vector2(16 + col * 86, 32 + (i % 4) * 24)
		var g: Dictionary = equip[DOLL[i]]
		var gt: Texture2D = null
		if not g.is_empty():
			gt = gear_icon(g)
		slot_box(pos, gt, int(g.get("r", 1)), menu_sel == i, 18)
		if g.is_empty():
			var ghost: String = ["helm", "amulet", "mail", "belt", "greaves", "boots", "ring", "sword"][i]
			draw_texture(icon_tex(ghost, Color("#a0a0a0")), pos + Vector2(2, 2), Color(1, 1, 1, 0.22))
	draw_rect(Rect2(38, 30, 62, 92), Color("#e8dcc4"))
	ell(Vector2(69, 112), Vector2(18, 4), Color(0, 0, 0, 0.18))
	var parts := wardrobe.worn_sets(equip)
	var tint := Color.WHITE if parts.has("chest") else Color(hero_look()["shirt"]).lerp(Color.WHITE, 0.7)
	draw_texture_rect(equipped_hero("down", parts), Rect2(39, 49, 60, 65), false, tint)
	if not pet().is_empty():
		draw_texture_rect(mon_tex(pet()), Rect2(81, 98, 18, 18), false)
	txt(Vector2(16, 136), "Ур. предметов: %d" % avg_ilvl(), 7, Color("#6a6078"))
	var counts := set_counts()
	if not counts.is_empty():
		var tags: PackedStringArray = []
		for sid in counts:
			tags.append("%d/%d" % [counts[sid], D.SETS[sid]["pieces"].size()])
		txt(Vector2(16, 145), "Сеты " + " · ".join(tags), 7, Color("#7d617e"), HORIZONTAL_ALIGNMENT_LEFT, 104)
	# характеристики
	var X := 128.0
	txt(Vector2(X, 36), "%s · уровень %d" % [hero_name, lvl] + ("   очков: %d" % statp if statp > 0 else ""), 9)
	txt(Vector2(X, 36), "%d мон." % gold, 8, Color("#8a6a10"), HORIZONTAL_ALIGNMENT_RIGHT, 178)
	txt(Vector2(X, 47), "HP", 7)
	bar(Vector2(X + 12, 42), 66, float(hp) / max_hp())
	txt(Vector2(X + 82, 47), "%d/%d" % [hp, max_hp()], 7)
	txt(Vector2(X + 118, 47), "MP", 7)
	bar(Vector2(X + 132, 42), 46, float(mp) / maxi(1, max_mp()), Color("#4a8af0"))
	var names := {"str": "Сила", "agi": "Ловкость", "int": "Интеллект"}
	for i in 3:
		var k: String = ["str", "agi", "int"][i]
		var y := 51 + i * 11
		if menu_sel == 8 + i:
			chip.bg_color = Color("#ece2cc")
			chip.draw(get_canvas_item(), Rect2(X - 3, y, 182, 11))
		txt(Vector2(X, y + 9), names[k], 8)
		var bonus := gsum(k)
		txt(Vector2(X + 56, y + 9), "%d" % stat(k), 9)
		if bonus > 0:
			txt(Vector2(X + 72, y + 9), "(+%d)" % bonus, 7, Color("#1e9a2a"))
		if statp > 0:
			tag(Vector2(X + 100, y + 1), "+", Color("#9ad87a"))
	txt(Vector2(X, 93), "Атака %d   Защита %d   Магия %d" % [atk(), defense(), matk()], 7, Color("#4a4058"))
	txt(Vector2(X, 102), "Скорость %d   Крит %d%%   Уклон %d%%   ОМ %d" % [speed(), int(crit() * 100), int(dodge() * 100), sp], 7, Color("#4a4058"))
	draw_line(Vector2(X - 2, 106), Vector2(306, 106), Color("#d8cfbf"), 1.0)
	if menu_sel < 8:
		var g: Dictionary = equip[DOLL[menu_sel]]
		if g.is_empty():
			txt(Vector2(X, 120), "%s: пусто" % D.SLOT_NAMES[DOLL[menu_sel]], 8, Color("#6a6078"))
			txt(Vector2(X, 132), "Вещи для этого места падают с монстров.", 7, Color("#6a6078"))
		else:
			var lines := tip_lines({"gear": g})
			lines.append(["[Z — снять]", Color("#7a7088"), 7])
			draw_tip_wide(lines, X, 108, 180)
	else:
		var d := {"str": "Сила: атака и здоровье.", "agi": "Ловкость: скорость, крит и уклонение.", "int": "Интеллект: мана и сила магии."}
		draw_tip([[d[["str", "agi", "int"][menu_sel - 8]], Color("#4a4058"), 8]], X, 110, 180, 168)
	txt(Vector2(16, 152), "←↑→↓ — выбор", 7, Color("#9a90a8"))
	txt(Vector2(16, 162), "Z — снять / вложить очко", 7, Color("#9a90a8"))


func draw_tip_wide(lines: Array, x: float, y: float, w: float) -> void:
	# название и редкость — отдельными строками, характеристики — в одну строку
	var head: Array = lines.slice(0, 2)
	var rest: Array = lines.slice(2)
	draw_tip(head, x, y, w, 170)
	y += 24
	var stl := []
	var other := []
	for l in rest:
		if str(l[0]).begins_with("+"):
			stl.append(l[0])
		else:
			other.append(l)
	if not stl.is_empty():
		for s in wrap_text("  ".join(stl), w, 8):
			y += 10
			txt(Vector2(x, y), s, 8, Color("#1e7a2a"))
	var tail := []
	for l in other:
		tail.append(l[0])
	for s in wrap_text(" · ".join(tail), w, 7):
		y += 9
		if y > 170:
			return
		txt(Vector2(x, y), s, 7, Color("#6a6078"))


func avg_ilvl() -> int:
	var s := 0
	for k in D.SLOTS:
		var g: Dictionary = equip[k]
		s += int(g.get("ilvl", 0))
	return s / D.SLOTS.size()


func draw_bags() -> void:
	var cells := bag_cells()
	var cap := capacity()
	var n := maxi(cap, cells.size())
	# слоты сумок
	txt(Vector2(14, 37), "Сумки:", 8)
	for i in 4:
		var b: String = bags[i]
		var bt: Texture2D = null
		if b != "":
			bt = item_icon(b)
		slot_box(Vector2(50 + i * 17, 28), bt, 2 if b != "" else 1, false, 15)
	txt(Vector2(122, 37), "%d/%d" % [used_slots(), cap], 8, Color("#c83a3a") if used_slots() >= cap else INK)
	var rows := ceili(float(n) / BAG_COLS)
	var sel_row := menu_sel / BAG_COLS
	var first_row := clampi(sel_row - 6, 0, maxi(0, rows - 7))
	for i in range(first_row * BAG_COLS, mini(n, (first_row + 7) * BAG_COLS)):
		var pos := Vector2(14 + (i % BAG_COLS) * 17, 47 + (i / BAG_COLS - first_row) * 17)
		if i < cells.size():
			var c: Dictionary = cells[i]
			var tex2: Texture2D
			var r := 1
			if c.has("g"):
				var g: Dictionary = gear[c["g"]]
				tex2 = gear_icon(g)
				r = g["r"]
			else:
				tex2 = item_icon(c["id"])
			slot_box(pos, tex2, r, i == menu_sel)
			if c.has("id"):
				var count := str(c["n"])
				var badge := 3.0 + font.get_string_size(count, HORIZONTAL_ALIGNMENT_LEFT, -1, 6).x
				draw_rect(Rect2(pos + Vector2(15 - badge, 9), Vector2(badge, 6)), Color("#211d2a", 0.92))
				txt(pos + Vector2(0, 14), count, 6, Color("#fff1cc"), HORIZONTAL_ALIGNMENT_RIGHT, 14)
			if c.has("g") and int(gear[c["g"]]["req"]) > lvl:
				draw_rect(Rect2(pos, Vector2(16, 16)), Color(0.8, 0.1, 0.1, 0.3))
			if i >= cap:
				draw_rect(Rect2(pos, Vector2(16, 16)), Color("#c83a3a"), false, 1.0)
		else:
			slot_box(pos, null, 1, i == menu_sel)
	# подсказка
	draw_rect(Rect2(170, 28, 138, 140), Color("#f3ecdc"))
	draw_rect(Rect2(170, 28, 138, 140), Color("#d8cfbf"), false, 1.0)
	if cells.is_empty():
		txt(Vector2(176, 44), "Сумки пусты.", 9)
	else:
		var c: Dictionary = cells[mini(menu_sel, cells.size() - 1)]
		var lines := tip_lines(c)
		var kind: String = "" if c.has("g") else D.ITEMS[c["id"]].get("kind", "")
		var hint := "[Z — надеть]" if c.has("g") else ""
		if kind not in ["", "key", "mat", "goods", "ammo", "repair"]:
			hint = "[Z — использовать]"
		if kind != "key":
			hint += "  [R — выбросить]"
		if not hint.is_empty():
			lines.append([hint.strip_edges(), Color("#7a7088"), 7])
		draw_tip(lines, 175, 30, 128, 166)
	txt(Vector2(14, 169), "Монеты: %d" % gold, 8, Color("#8a6a10"))


# ---------- интерфейс в мире ----------
func minimap_marker(point: Vector2, symbol: String, chart: Dictionary, frame: Rect2) -> void:
	var source: Rect2 = chart["source"]
	var target: Rect2 = chart["target"]
	var position := target.position + (point - source.position) * float(chart["scale"])
	if source.has_point(point) and frame.grow(-3).has_point(position):
		minimap.symbol(self, position, symbol)


func draw_minimap() -> void:
	if minimap.texture == null:
		minimap.rebuild(map, houses, Vector2i(MW, MH))
	var locale := region(ptile)
	var bounds: Rect2i = locale["cam"]
	bounds = bounds.intersection(Rect2i(0, 0, MW, MH))
	var frame := Rect2(236, 15, 77, 47)
	var center := player_px() / 16.0 + Vector2(0.5, 0.5)
	var chart := minimap.view(bounds, center, frame)
	var source: Rect2 = chart["source"]
	var target: Rect2 = chart["target"]
	box(Rect2(233, 3, 83, 62))
	draw_rect(frame, Color("#3d3b44"))
	draw_texture_rect_region(minimap.texture, target, Rect2(source.position * Minimap.TILE, source.size * Minimap.TILE))
	for point in warps:
		minimap_marker(Vector2(point) + Vector2(0.5, 0.5), "exit", chart, frame)
	for point in chests:
		if not flags.has("chest_%d_%d" % [point.x, point.y]):
			minimap_marker(Vector2(point) + Vector2(0.5, 0.5), "chest", chart, frame)
	if is_master():
		for point in BOARDS.values():
			minimap_marker(Vector2(point) + Vector2(0.5, 0.5), "board", chart, frame)
		for point in BEACON_POS.values():
			minimap_marker(Vector2(point) + Vector2(0.5, 0.5), "fire", chart, frame)
	for npc in npcs:
		var point := npc_px(npc) / 16.0 + Vector2(0.5, 0.5)
		var symbol := "danger" if npc["col"].has("mon") else "resident"
		if npc.has("route"):
			symbol = "merchant"
		elif symbol == "resident" and sq_mark(npc["id"]) != "":
			symbol = "quest"
		minimap_marker(point, symbol, chart, frame)
	var goal := bridge_lantern_goal()
	if goal.x >= 0:
		minimap_marker(Vector2(goal) + Vector2(0.5, 0.5), "quest", chart, frame)
	var hero_pos := target.position + (center - source.position) * float(chart["scale"])
	minimap.player(self, hero_pos.clamp(frame.position + Vector2(4, 4), frame.end - Vector2(4, 4)), Vector2(VEC[face]))
	draw_rect(frame, Color("#6e5c4d"), false, 1)
	var name: String = locale["name"]
	var size := 7 if font.get_string_size(name, HORIZONTAL_ALIGNMENT_LEFT, -1, 7).x <= 63.0 else 6
	txt(Vector2(237, 12), name, size, Color("#302937"), HORIZONTAL_ALIGNMENT_LEFT, 64)
	txt(Vector2(305, 12), "С", 7, Color("#665740"))
	draw_line(Vector2(309, 22), Vector2(309, 17), Color("#f3e5c4"), 0.75, true)


func draw_hud() -> void:
	if menu_open or shop_open or craft_open != "":
		return
	# рамка героя
	box(Rect2(4, 4, 104, 27))
	draw_rect(Rect2(7, 7, 21, 21), Color("#e8dcc4"))
	var ht := portrait_tex("det")
	draw_texture_rect_region(ht, Rect2(8, 7, 19, 19), Rect2(48, 10, 160, 160))
	draw_rect(Rect2(7, 7, 21, 21), INK, false, 1.0)
	if hp * 4 <= max_hp():
		draw_rect(Rect2(6, 6, 23, 23), Color(1, 0.2, 0.2, 0.5 + 0.5 * sin(t * 8.0)), false, 1.0)
		draw_rect(Rect2(8, 7, 19, 19), Color(1, 0, 0, 0.12 + 0.1 * sin(t * 8.0)))
	chip.bg_color = INK
	chip.draw(get_canvas_item(), Rect2(3, 21, 14, 9))
	txt(Vector2(3, 28), str(lvl), 7, Color("#ffe080"), HORIZONTAL_ALIGNMENT_CENTER, 14)
	txt(Vector2(32, 13), hero_name, 7)
	txt(Vector2(32, 13), "%d/%d" % [hp, max_hp()], 6, Color("#5a5068"), HORIZONTAL_ALIGNMENT_RIGHT, 72)
	gbar(Vector2(32, 16), 72, float(hp) / max_hp(), 0.0)
	bar(Vector2(32, 23), 72, float(mp) / maxi(1, max_mp()), Color("#4a8af0"))
	if not pet().is_empty():
		draw_circle(Vector2(17, 43), 9, PAPER)
		draw_arc(Vector2(17, 43), 9, 0, TAU, 20, INK, 1.0)
		draw_texture_rect(painted.monster(pet()["sp"]), Rect2(8, 34, 18, 18), false)
	if show_minimap:
		draw_minimap()
	# полоса опыта
	if not dlg_active:
		draw_rect(Rect2(60, 174, 200, 5), INK)
		draw_rect(Rect2(61, 175, 198 * clampf(float(xp) / xp_next(), 0, 1), 3), Color("#a860e0"))
		for i in range(1, 10):
			draw_line(Vector2(61 + i * 19.8, 175), Vector2(61 + i * 19.8, 178), Color(0, 0, 0, 0.45), 1.0)


func auto_gear() -> void:
	var changed := true
	while changed:
		changed = false
		for i in gear.size():
			var g: Dictionary = gear[i]
			if int(g["req"]) <= lvl and gear_score(g) > gear_score(equip[g["slot"]]):
				equip_gear(i)
				stats["equipped"] = stats.get("equipped", 0) + 1
				changed = true
				break
	while used_slots() >= capacity() - 1 and not gear.is_empty():
		var wi := 0
		for i in gear.size():
			if gear_score(gear[i]) < gear_score(gear[wi]):
				wi = i
		gold += int(gear[wi]["price"])
		gear.remove_at(wi)
	for b in ["pouch", "satchel", "pack"]:
		var sz: int = D.ITEMS[b]["size"]
		var worst := 99
		for x in bags:
			worst = mini(worst, 0 if x == "" else int(D.ITEMS[x]["size"]))
		if worst < sz and gold > int(D.ITEMS[b]["price"]) + 80:
			gold -= int(D.ITEMS[b]["price"])
			add_item(b)
			use_item_field(b)
			stats["bags"] = stats.get("bags", 0) + 1


func gear_tint(g: Dictionary, base: String) -> Color:
	if g.has("set"):
		return Color(D.SETS[g["set"]]["col"])
	if g.has("el"):
		return Color(D.ELEM[g["el"]][2])
	var c := Color(base)
	if int(g["r"]) >= 3:
		c = c.lerp(Color(BORDER[int(g["r"])]), 0.45)
	elif int(g["r"]) == 0:
		c = c.lerp(Color("#8a8070"), 0.5)
	return c


func hero_look() -> Dictionary:
	var lk: Dictionary = HERO_COL.duplicate()
	var ch: Dictionary = equip.get("chest", {})
	if not ch.is_empty() and ch.get("src", "") != "jacket":
		match ch["base"]:
			"mail":
				lk["shirt"] = gear_tint(ch, "#9aa4b4")
				lk["mail"] = true
			"robe":
				lk["shirt"] = gear_tint(ch, "#7a4ab0")
			_:
				lk["shirt"] = gear_tint(ch, "#a8703c")
	var lg: Dictionary = equip.get("legs", {})
	if not lg.is_empty():
		lk["pants"] = gear_tint(lg, "#8a94a4" if lg["base"] == "greaves" else "#5a4a3a")
		lk["greaves"] = lg["base"] == "greaves"
	var ft: Dictionary = equip.get("feet", {})
	if not ft.is_empty():
		lk["shoe"] = gear_tint(ft, "#7a5030")
	var hd: Dictionary = equip.get("head", {})
	if not hd.is_empty():
		lk["style"] = "helm" if hd["base"] == "helm" else "hood"
		lk["cap"] = gear_tint(hd, "#b8c0cc" if hd["base"] == "helm" else "#4a6a3a")
	var nk: Dictionary = equip.get("neck", {})
	if not nk.is_empty() and int(nk["r"]) >= 2:
		lk["cape"] = gear_tint(nk, BORDER[int(nk["r"])]).darkened(0.15)
	var w: Dictionary = equip.get("weapon", {})
	if not w.is_empty():
		lk["weapon"] = "stick" if w.get("src", "") == "stick" else w["base"]
		lk["blade"] = gear_tint(w, "#c8d4e0") if (w.has("el") or w.has("set") or int(w["r"]) >= 3) else Color("#c8d4e0")
	return lk


func set_counts() -> Dictionary:
	var c := {}
	for s in equip:
		var g: Dictionary = equip[s]
		if g.has("set"):
			c[g["set"]] = c.get(g["set"], 0) + 1
	return c


func set_bonus(k: String) -> int:
	var v := 0
	var c := set_counts()
	for sid in c:
		for b in D.SETS[sid]["bonus"]:
			if c[sid] >= int(b[0]):
				v += int(b[1].get(k, 0))
	return v


func make_set_piece(sid: String, base: String, ilvl: int) -> Dictionary:
	var g := make_gear(base, ilvl, 3)
	var sd: Dictionary = D.SETS[sid]
	g.erase("el")
	g["set"] = sid
	g["name"] = sd["pieces"][base]
	g["st"][sd["main"]] = int(g["st"].get(sd["main"], 0)) + 1 + ilvl / 4
	return g


func roll_set() -> Dictionary:
	if enemy["boss"]:
		return {}
	var locale := region(ptile)
	var candidates := set_drop_pool(locale)
	# комплекты редкие: ~3% с обычного врага, 8% с сияющего, 35% с мини-босса
	var ch := (0.35 if enemy["mini"] else (0.08 if enemy["shiny"] else 0.03)) * (1.25 if home_up.has("trophy") else 1.0)
	if candidates.is_empty() or randf() >= ch:
		return {}
	var sid: String = candidates[0] if candidates.size() == 1 else candidates.pick_random()
	var base: String = D.SETS[sid]["pieces"].keys().pick_random()
	# выпавшую уже вещь перебрасываем лишь один раз — дубли всё равно случаются
	if has_set_piece(sid, base):
		base = D.SETS[sid]["pieces"].keys().pick_random()
	return make_set_piece(sid, base, maxi(1, int(enemy["lvl"])))


func set_drop_pool(locale: Dictionary) -> Array:
	var candidates := []
	for id in D.SETS:
		var set_data: Dictionary = D.SETS[id]
		if set_data["zone"] == locale["enc"] and set_data.get("area", locale["name"]) == locale["name"]:
			candidates.append(id)
	return candidates


func has_set_piece(sid: String, base: String) -> bool:
	var nm: String = D.SETS[sid]["pieces"][base]
	for g in gear + equip.values():
		if not (g as Dictionary).is_empty() and g.get("set", "") == sid and g.get("name", "") == nm:
			return true
	return false


func talk_mage() -> void:
	var v := village_of(ptile)
	if rep_of(v) <= -5:
		if auto:
			stats["mage_refused"] = stats.get("mage_refused", 0) + 1
			rep[v] = 0
		say("Маг: Я не учу тех, кого не уважают в деревне. Заслужи доверие (%s: %s)." % [D.VILLAGES[v], rep_label(rep_of(v)).to_lower()])
		return
	var adv := v == "ugol" or v == "zastava"
	var can := D.SPELL_ORDER.filter(func(id): return can_learn(id) and (adv or not D.SPELLS[id].get("adv", false)))
	var hello := "Маг: Чувствую в тебе искру. Выбирай, чему научить." if not can.is_empty() else "Маг: Пока тебе нечему у меня учиться. Набери очков магии (ОМ) и интеллекта."
	say([hello], func(): open_mage(adv))


func open_mage(adv := false) -> void:
	menu_open = true
	menu_tab = 2
	menu_sel = 0
	mage_mode = true
	mage_adv = adv


func add_fx(k: String, d: float, col: Color, extra := {}) -> void:
	var f := {"k": k, "t": t, "d": d, "c": col}
	f.merge(extra)
	fxs.append(f)


func attack_fx() -> float:
	lunge_t = t
	var w: Dictionary = equip.get("weapon", {})
	var base: String = w.get("base", "sword")
	var col: Color = hero_look().get("blade", Color("#e8eef8"))
	match base:
		"bow":
			if is_ranged() and (inv.has("arrow") or inv.has("firearrow") or last_ammo_ok()):
				vfx("bug-sting-volley", HERO_CAST, {"to": ENEMY_C, "d": 0.22})
				vfx("hit-spark", ENEMY_C, {"delay": 0.2, "sc": 1.4})
			else:
				vfx("fighting-power-hit", ENEMY_C, {"sc": 0.7})
			music.play_sfx("miss")
			return 0.36
		"spear":
			vfx("fighting-force-wave", HERO_CAST, {"to": ENEMY_C, "d": 0.16})
			vfx("steel-metal-spark", ENEMY_C, {"delay": 0.14, "sc": 0.9})
			music.play_sfx("hit")
			return 0.34
		"axe":
			vfx("fighting-chop", ENEMY_C, {"sc": 1.15})
			vfx("ground-dust-burst", Vector2(232, 100), {"delay": 0.12, "sc": 0.8})
			music.play_sfx("hit")
			return 0.38
		"dagger":
			vfx("dark-night-claw", ENEMY_C)
			vfx("bug-sting-hit", ENEMY_C + Vector2(6, 8), {"delay": 0.12, "sc": 0.8})
			return 0.34
		"staff":
			vfx("psychic-psy-burst", ENEMY_C, {"delay": 0.22, "sc": 0.8})
			vfx("fairy-moon-orb", HERO_CAST, {"to": ENEMY_C, "d": 0.24})
			music.play_sfx("magic")
			return 0.42
	vfx("steel-slash", ENEMY_C, {"sc": 1.15})
	return 0.3


func draw_fx() -> void:
	var E := Vector2(232, 72)
	var H := Vector2(96, 92)
	for f in fxs:
		var p: float = clampf((t - f["t"]) / f["d"], 0.0, 1.0)
		var col: Color = f["c"]
		var a := 1.0 - p
		match f["k"]:
			"slash":
				var a0 := lerpf(-2.8, 0.9, p)
				draw_arc(E, 28, a0 - 1.1, a0, 14, Color(col, a), 4.0)
				draw_arc(E, 24, a0 - 0.8, a0, 10, Color(1, 1, 1, a), 1.5)
			"chop":
				var y := lerpf(10, 100, minf(1.0, p * 1.6))
				draw_line(Vector2(E.x + 6, y - 40), Vector2(E.x - 6, y), Color(col, a), 5.0)
				draw_line(Vector2(E.x + 6, y - 40), Vector2(E.x - 6, y), Color(1, 1, 1, a), 1.5)
				if p > 0.55:
					for i in 6:
						var dx := (i - 2.5) * 8.0 * (p - 0.4)
						draw_circle(Vector2(E.x + dx * 2.0, 104 - (p - 0.55) * 30.0 * (1 - absf(i - 2.5) / 3.0)), 2.0, Color("#c8b898", a))
			"stab":
				for i in 2:
					var q := clampf(p * 2.0 - i, 0.0, 1.0)
					if q > 0.0 and q < 1.0:
						var o := Vector2(0, -8 + i * 14)
						var tip := E + o + Vector2(lerpf(-40, 4, q), 0)
						draw_line(tip - Vector2(22, 3), tip, Color(col, 1 - q), 3.0)
						draw_circle(tip, 3 * q, Color(1, 1, 1, 1 - q))
			"orb":
				var pos := H.lerp(E, p)
				draw_circle(pos, 5.0, Color(col, 0.9))
				draw_circle(pos, 2.5, Color(1, 1, 1, 0.9))
				for i in 4:
					draw_circle(H.lerp(E, maxf(0, p - i * 0.06)), 3.0 - i * 0.6, Color(col, 0.4))
			"fire":
				if p < 0.55:
					var q := p / 0.55
					var pos := H.lerp(E, q) + Vector2(0, -sin(q * PI) * 26)
					for i in 6:
						var tq := maxf(0, q - i * 0.04)
						draw_circle(H.lerp(E, tq) + Vector2(0, -sin(tq * PI) * 26), 6.0 - i * 0.8, Color(Color("#ff8a30"), 0.5 - i * 0.07))
					draw_circle(pos, 7.0, Color("#ff6a20"))
					draw_circle(pos, 4.0, Color("#ffe060"))
					if randf() < 0.6:
						spawn(pos, 1, Color("#ffb040"), 20.0, 0.3, -30.0, 2.0, false)
				else:
					var q := (p - 0.55) / 0.45
					draw_circle(E, 10 + q * 30, Color(Color("#ff7a30"), 0.55 * (1 - q)))
					draw_circle(E, 6 + q * 16, Color(Color("#ffe080"), 0.8 * (1 - q)))
					draw_arc(E, 14 + q * 36, 0, TAU, 32, Color(Color("#ffd040"), 1 - q), 2.0)
					if q < 0.2:
						spell_burst("fire")
			"water":
				var hgt := sin(p * PI) * 70.0
				if hgt < 8.0:
					continue
				var pts := PackedVector2Array()
				for i in 29:
					var x := 190.0 + i * 3.5
					pts.append(Vector2(x, minf(108.0, 112 - hgt + sin(x * 0.18 + t * 12.0) * 5.0 * (1 - absf(x - 232) / 50.0))))
				pts.append(Vector2(290, 112))
				pts.append(Vector2(190, 112))
				draw_colored_polygon(pts, Color(col, 0.55))
				for i in 28:
					draw_line(pts[i], pts[i + 1], Color(0.85, 0.95, 1, 0.8), 1.5)
				if p > 0.4 and randf() < 0.5:
					spawn(Vector2(randf_range(200, 264), 112 - hgt), 2, Color("#bfe4ff"), 50.0, 0.4, 140.0, 1.5, false)
			"nature":
				for v in 5:
					var bx := 206.0 + v * 13
					var ln2 := minf(1.0, p * 1.8 - v * 0.08) * 70.0
					if ln2 <= 0:
						continue
					var prev := Vector2(bx, 110)
					for s in 10:
						var yy := 110 - ln2 * (s + 1) / 10.0
						var cur := Vector2(bx + sin(s * 0.9 + v + t * 3) * 6.0 * (s / 10.0), yy)
						draw_line(prev, cur, Color(Color("#3a9a3a"), a + 0.2), 3.0)
						draw_line(prev, cur, Color(Color("#8ae05a"), a), 1.0)
						prev = cur
					draw_circle(prev, 3.0, Color(Color("#f06aa0"), a))
			"storm":
				for b in 3:
					if randf() < 0.7:
						var q := Vector2(E.x + (b - 1) * 22 + randf_range(-6, 6), -4)
						for i in 8:
							var nq := q + Vector2(randf_range(-9, 9), 14)
							draw_line(q, nq, Color(Color("#fff8a0"), a), 2.5)
							draw_line(q, nq, Color(1, 1, 1, a), 1.0)
							q = nq
				draw_circle(E, 18 * p, Color(Color("#fff060"), 0.3 * a))
			"stone":
				for i in 5:
					var q := clampf(p * 1.7 - i * 0.14, 0.0, 1.0)
					if q <= 0.0:
						continue
					var x := 206.0 + i * 13 + (i % 2) * 4
					var y := lerpf(-20, 96 - (i % 3) * 8, q * q)
					draw_circle(Vector2(x, y), 6.0, Color("#7a6a58"))
					draw_circle(Vector2(x - 2, y - 2), 3.0, Color("#b8a888"))
					if q >= 1.0 and randf() < 0.3:
						spawn(Vector2(x, y + 4), 3, Color("#a89878"), 40.0, 0.4, 120.0, 1.5, false)
			"dark":
				for i in 16:
					var ang := i * TAU / 16.0 + p * 7.0
					var rr := 48.0 * (1.0 - p) + 4.0
					draw_circle(E + Vector2.from_angle(ang) * rr, 3.0, Color(Color("#9a5af0"), 0.9))
					draw_circle(E + Vector2.from_angle(ang + 0.2) * rr * 0.7, 2.0, Color(Color("#3a1a5a"), 0.9))
				draw_circle(E, 6 + 18 * sin(p * PI), Color(Color("#1a0a2a"), 0.55 * sin(p * PI)))
			"light":
				for i in 3:
					var x := E.x - 18 + i * 18
					var w := 8.0 * sin(p * PI)
					draw_rect(Rect2(x - w / 2, 0, w, 108), Color(Color("#fff8c0"), 0.6 * sin(p * PI)))
				draw_arc(E, 10 + p * 34, 0, TAU, 32, Color(Color("#fff0a0"), a), 2.0)
			"ring":
				var c2: Vector2 = f["p"]
				draw_arc(c2, 8 + p * 30, 0, TAU, 32, Color(col, a), 2.0)
				draw_arc(c2, 4 + p * 18, 0, TAU, 24, Color(1, 1, 1, a * 0.7), 1.0)


func spell_burst(el: String) -> void:
	if fxs.any(func(f): return f["k"] == "burst"):
		return
	add_fx("burst", 0.3, Color.WHITE)
	spawn(Vector2(232, 72), 20, Color("#ffb040") if el == "fire" else Color.WHITE, 90.0, 0.5, 40.0, 2.0, false)




func hero_off() -> Vector2:
	var o := Vector2.ZERO
	if t >= lunge_t and t - lunge_t < 0.3:
		o += Vector2(22, -12) * sin(PI * (t - lunge_t) / 0.3)
	if t - cast_t < 0.4:
		o += Vector2(0, -6) * sin(PI * (t - cast_t) / 0.4)
	return o


func enemy_off() -> Vector2:
	var o := Vector2.ZERO
	if t - blink_t < 0.25:
		o += Vector2(8, -2) * (1.0 - (t - blink_t) / 0.25)
	if t - elunge_t < 0.3:
		o += Vector2(-20, 8) * sin(PI * (t - elunge_t) / 0.3)
	return o


func village_of(p: Vector2i) -> String:
	if HOME.has_point(p) or PLOT.has_point(p):
		return "brod"
	if p.y >= 40:
		return "kamenka"
	if p.x >= 128:
		return "zastava"
	if p.x >= 96:
		return "ugol"
	if p.x >= 56:
		return "kamenka"
	return "brod"


func rep_of(v: String) -> int:
	return int(rep.get(v, 0))


func rep_label(r: int) -> String:
	if r <= -10:
		return "Враждебность"
	if r <= -5:
		return "Неприязнь"
	if r < 5:
		return "Равнодушие"
	if r < 15:
		return "Дружелюбие"
	return "Почёт"


func change_rep(v: String, d: int) -> void:
	if d == 0 or v == "":
		return
	rep[v] = clampi(rep_of(v) + d, -30, 30)
	show_toast("Репутация: %s %s%d  (%s)" % [D.VILLAGES[v], "+" if d > 0 else "", d, rep_label(rep_of(v))])


# ---------- выбор реплики ----------


func ask(qs: String, opts: Array, v := "") -> void:
	if v == "":
		v = village_of(ptile)
	qs = personalize(qs)
	var po: Array = []
	for o in opts:
		var oc: Array = (o as Array).duplicate()
		oc[0] = personalize(String(oc[0]))
		po.append(oc)
	opts = po
	var who := speaker_of(qs)
	if who != "":
		qs = qs.substr(who.length() + 2)
	choice = {"q": wrap_text(qs, 296, 9), "opts": opts, "sel": 0, "v": v, "who": who, "head": speaker_head(who) if who != "" else null, "t": t}


func choice_input(dir: String, ok: bool) -> void:
	var n: int = choice["opts"].size()
	if last_key in [KEY_1, KEY_2, KEY_3, KEY_KP_1, KEY_KP_2, KEY_KP_3]:
		var i: int = {KEY_1: 0, KEY_2: 1, KEY_3: 2, KEY_KP_1: 0, KEY_KP_2: 1, KEY_KP_3: 2}[last_key]
		if i < n:
			choose(i)
		return
	if dir == "up" or dir == "down":
		choice["sel"] = posmod(int(choice["sel"]) + (1 if dir == "down" else -1), n)
		music.play_sfx("cursor")
	elif ok:
		choose(int(choice["sel"]))


func choose(i: int) -> void:
	var o: Array = choice["opts"][i]
	var v: String = choice["v"]
	choice = {}
	stats["choices"] = stats.get("choices", 0) + 1
	music.play_sfx("select")
	change_rep(v, int(o[1]))
	var cb = o[2]
	if cb is Callable and cb.is_valid():
		cb.call()


func choice_top() -> float:
	return minf(100.0, 171.0 - choice["opts"].size() * 13.0 - 27.0)


func draw_choice() -> void:
	var top := choice_top()
	var ap := clampf((t - float(choice.get("t", 0.0))) / 0.15, 0.0, 1.0)
	var oy := roundf((1.0 - ap) * 10.0)
	draw_set_transform(Vector2(0, oy))
	box(Rect2(4, top, 312, 177 - top))
	if String(choice.get("who", "")) != "":
		name_plate(10, top - 12, choice["who"], choice["head"])
	var ql: Array = choice["q"]
	for i in mini(2, ql.size()):
		txt(Vector2(12, top + 13 + i * 11), ql[i], 9)
	for i in choice["opts"].size():
		var y: int = int(top) + 27 + i * 13
		if i == int(choice["sel"]):
			chip.bg_color = Color("#2a2438")
			chip.draw(get_canvas_item(), Rect2(8, y, 304, 12))
		var sel: bool = i == int(choice["sel"])
		var cx := 14.0 + (2.0 + sin(t * 8.0) if sel else 0.0)
		txt(Vector2(cx, y + 10), "%d. %s" % [i + 1, choice["opts"][i][0]], 9, PAPER if sel else INK)
		var rp := int(choice["opts"][i][1])
		if rp != 0:
			txt(Vector2(0, y + 10), "♥" if rp > 0 else "✕", 8, Color("#f08090") if rp > 0 else Color("#a098b0"), HORIZONTAL_ALIGNMENT_RIGHT, 308)
	draw_set_transform(Vector2.ZERO)


func talk_npc(n: Dictionary) -> void:
	var id: String = n["id"]
	if is_master_peace() and n["col"].has("mon") and id != "cat":
		say("Это чудище мастеру не по зубам. Обойди его стороной — или возьми меч у Старейшины.")
		return
	if id == "beekeeper" and is_master_peace() and bridge_lantern_goal() == n["home"]:
		bridge_lantern_supplies()
		return
	if id == "elder" and q(BRIDGE_LANTERN_ID) == 1 and flags.has("bridge_lantern_clue"):
		finish_bridge_lantern()
		return
	if id == "gate" and is_master() and not east_open():
		ask_project("bridge")
		return
	if D.AMBIENT_NPCS.has(id):
		if auto or is_master_peace() or not sq_try(n):
			n["talk"].call()
		return
	if n["col"].has("mon") or not D.NPC_NAMES.has(id) or id == "gate":
		n["talk"].call()
		return
	var v := village_of(n["pos"])
	var nm: String = D.NPC_NAMES[id]
	if not flags.has("met_" + id):
		flags["met_" + id] = true
		var g: Array = D.GREET.get(id, [])
		var qs: String = g[0] if not g.is_empty() else "%s: Здравствуй, путник. Не видала тебя тут раньше." % nm if id in ["healer", "healer2", "woman", "hunter", "merchant3", "healer3", "caravan"] else "%s: Здравствуй, путник. Не видал тебя тут раньше." % nm
		var opts: Array = g[1] if not g.is_empty() else D.GREET_GENERIC
		var ch := []
		for o in opts:
			var reply: String = o[2] if not g.is_empty() else "%s: %s" % [nm, o[2]]
			var talk: Callable = n["talk"]
			ch.append([o[0], int(o[1]), func(): say(reply, talk)])
		ask(qs, ch, v)
		return
	if not auto and sq_try(n):
		return
	if id in D.HEADS:
		var talk2: Callable = n["talk"]
		ask("%s: Чем могу быть полезен? (репутация: %s)" % [nm, rep_label(rep_of(v)).to_lower()], [
			["Поговорим о деле.", 0, talk2],
			["Пожертвовать деревне 50 монет.", 0, func(): donate(v, nm)],
			["Ничего, до встречи.", 0, Callable()]], v)
		return
	n["talk"].call()


func donate(v: String, nm: String) -> void:
	if gold < 50:
		say("Не хватает монет.")
		return
	gold -= 50
	stats["donate"] = stats.get("donate", 0) + 1
	music.play_sfx("coin")
	change_rep(v, 5)
	say("%s: Спасибо! %s этого не забудет." % [nm, D.VILLAGES[v]])


func give_reward(items: Array, g: int, line: String) -> void:
	gold += g
	var names := []
	for it in items:
		var parts: PackedStringArray = String(it).split(":")
		var n := int(parts[1]) if parts.size() > 1 else 1
		add_item(parts[0], n)
		names.append(D.ITEMS[parts[0]]["name"] + ((" ×%d" % n) if n > 1 else ""))
	if g > 0:
		names.append("%d монет" % g)
	music.play_sfx("levelup")
	var pages := []
	if line != "":
		pages.append(line)
	pages.append("Задание выполнено!" + (" Награда: " + ", ".join(names) + "." if not names.is_empty() else ""))
	say(pages)


func buy_price(id: String) -> int:
	var p: int = D.ITEMS[id]["price"]
	var r := rep_of(shop_v)
	if r >= 10:
		return int(p * 0.85)
	if r >= 5:
		return int(p * 0.93)
	return p


func talk_gate() -> void:
	if is_master():
		ask_project("bridge")
		return
	say("Страж ворот: Восток закрыт, пока в Беловежской пуще бродит Мара. Одолей его — и путь откроется.")


func talk_headman() -> void:
	match q("main2"):
		0:
			quests["main2"] = 1
			say(["Староста Лынтуп: Девушка с красной ниткой на тетради прошла здесь перед первым пеплопадом. Искала сторожевой огонь. Больше я её не видел.",
				"Пепел идёт со стороны Крево. Там пробудился огненный Цмок.",
				"Он куда сильнее Мары. Набирайся сил: Нарочанский край, Браславские гряды, Святая гора…",
				"Руины Крево — на юго-востоке, за Дудутками. Когда будешь готов (ур. 40+), сразись с ним."])
			music.play_sfx("coin")
		1:
			say("Староста Лынтуп: Цмок ждёт в Руинах Крево. Он очень силён — приходи к нему не раньше 40-го уровня.")
		_:
			say("Староста Лынтуп: Пепел осел, поля снова зеленеют. Спасибо, герой!")


func wolves_done() -> int:
	return kills.get("k_ashwolf", 0) - int(flags.get("wolves_base", 0))


func talk_hunter() -> void:
	match q("wolves"):
		0:
			quests["wolves"] = 1
			flags["wolves_base"] = kills.get("k_ashwolf", 0)
			say(["Охотница: Волколаки повадились к нашим амбарам.", "Победи шестерых в Нарочанском крае или на Браславских грядах — щедро заплачу."])
		1:
			if wolves_done() >= 6:
				reward("wolves", ["megapotion:2"], 600, "Охотница: Шесть волколаков! Теперь стая не сунется к деревне.")
			else:
				say("Охотница: Волколаков побеждено: %d/6." % wolves_done())
		_:
			say("Охотница: Спасибо, что отвадил волколаков!")


func talk_commander() -> void:
	match q("shards"):
		0:
			quests["shards"] = 1
			say(["Сотник: В Руинах Крево падают с неба осколки звёзд. Их уносят тамошние твари.", "Принеси мне 5 Осколков звезды — звездочёт скуёт из них обереги для дозора."])
		1:
			if take_items({"starshard": 5}):
				reward("shards", ["hiether:3", "megapotion:2"], 1200, "Сотник: Осколки! Дозор будет тебе благодарен.")
			else:
				say("Сотник: Осколков звезды: %d/5." % inv.get("starshard", 0))
		_:
			say("Сотник: Дудутки спят спокойно благодаря тебе.")


func talk_merchant3() -> void:
	say("Торговка: Пепел пеплом, а торговля — по расписанию!", func(): open_shop(D.SHOP3))


func talk_merchant4() -> void:
	say("Купец: Лучшие товары по эту сторону Святой горы!", func(): open_shop(D.SHOP4))


func talk_smith2() -> void:
	say("Оружейник: Неси материалы — скую что угодно.", func(): open_craft("forge"))


func talk_ashlord() -> void:
	var warn := "Ты чувствуешь жар… Цмок намного сильнее тебя (ур. 45)." if lvl < 40 else "Воздух дрожит от жара."
	say(["Цмок: ТЫ РАЗВЕЯЛ МАРУ, СЕСТРУ МОЮ… ТЕПЕРЬ ГОРИ!", warn], func(): start_battle("ashlord", 45, true))


func zone_spot(z: String) -> Vector2i:
	if not zone_spots.has(z):
		var l := []
		for y in 40:
			for x in MW:
				var p := Vector2i(x, y)
				if map[y][x] in [",", ";", "q", "v"] and region(p)["enc"] == z:
					l.append(p)
		zone_spots[z] = l
	var arr: Array = zone_spots[z]
	return arr.pick_random() if not arr.is_empty() else ptile


# ---------- мышь ----------
const NONE_T := Vector2i(-9999, -9999)


func dir_of(v: Vector2i) -> String:
	return {Vector2i(0, -1): "up", Vector2i(0, 1): "down", Vector2i(-1, 0): "left", Vector2i(1, 0): "right"}.get(v, "")


func find_path(from: Vector2i, goals: Dictionary) -> Array:
	var prev := {from: from}
	var qq: Array = [from]
	var qi := 0
	while qi < qq.size() and qi < 9000:
		var p: Vector2i = qq[qi]
		qi += 1
		if goals.has(p):
			var path := []
			while p != from:
				path.push_front(p)
				p = prev[p]
			return path
		if warps.has(p) and p != from:
			continue
		for d in VEC.values():
			var nb: Vector2i = p + d
			if prev.has(nb):
				continue
			if not (passable(nb) or warps.has(nb)):
				continue
			prev[nb] = p
			qq.append(nb)
	return []


func click_to(tile: Vector2i) -> void:
	click_talk = NONE_T
	var goals := {}
	var ch := tile_at(tile)
	if folklore_books.has(tile):
		goals[tile] = true
	elif npc_at(tile) != null or ch in ["X", "S", "V"] or (ch == "~" and inv.has("rod")):
		for d in VEC.values():
			if passable(tile + d) or tile + d == ptile:
				goals[tile + d] = true
		click_talk = tile
	elif passable(tile) or warps.has(tile):
		goals[tile] = true
	else:
		return
	var from := target if moving else ptile
	if goals.has(from) and not moving and click_talk != NONE_T:
		click_talk = NONE_T
		face = dir_of(tile - ptile)
		interact()
		return
	click_path = find_path(from, goals)
	if click_path.is_empty() and not goals.has(from):
		click_talk = NONE_T
		return
	click_mark = tile
	click_mark_t = t


func handle_mouse(ev: InputEventMouseButton) -> void:
	if auto:
		return
	var m := get_local_mouse_position()
	var wheel := ""
	if ev.button_index == MOUSE_BUTTON_WHEEL_UP:
		wheel = "up"
	elif ev.button_index == MOUSE_BUTTON_WHEEL_DOWN:
		wheel = "down"
	elif ev.button_index != MOUSE_BUTTON_LEFT and ev.button_index != MOUSE_BUTTON_RIGHT:
		return
	var right := ev.button_index == MOUSE_BUTTON_RIGHT
	last_key = 0
	match state:
		TITLE:
			if wheel != "":
				return
			if naming:
				if Rect2(84, 120, 72, 13).has_point(m):
					name_buf = NAME_IDEAS.pick_random()
					music.play_sfx("cursor")
				elif Rect2(164, 120, 72, 13).has_point(m):
					finish_naming()
				return
			var n := 2 if has_save else 1
			for i in n:
				if Rect2(110, 137 + i * 12, 100, 12).has_point(m):
					title_sel = i
			music.play_sfx("select")
			if title_sel == 1:
				load_game()
				start_game(true)
			else:
				begin_naming()
		WORLD:
			world_click(m, wheel, right)
		BATTLE:
			battle_click(m, wheel, right)


func world_click(m: Vector2, wheel: String, right: bool) -> void:
	if dlg_active:
		if wheel == "":
			dlg_advance()
		return
	if not choice.is_empty():
		if wheel != "":
			choice_input(wheel, false)
			return
		for i in choice["opts"].size():
			if Rect2(8, choice_top() + 27 + i * 13, 304, 12).has_point(m):
				choose(i)
				return
		return
	if not fishing.is_empty():
		if wheel == "":
			fish_input()
		return
	if craft_open != "":
		if wheel != "":
			craft_input(wheel, false, false)
			return
		if right or not Rect2(14, 8, 292, 164).has_point(m):
			craft_input("", false, true)
			return
		if Rect2(170, 112, 52, 23).has_point(m):
			craft_input("left" if m.x < 193 else "right", false, false)
			return
		var n := craft_list().size()
		var first := clampi(craft_sel - 5, 0, maxi(0, n - 8))
		for i in range(first, mini(n, first + 8)):
			if Rect2(20, 30 + (i - first) * 13, 143, 12).has_point(m):
				if craft_sel == i:
					craft_input("", true, false)
				else:
					craft_sel = i
					craft_qty = 1
					music.play_sfx("cursor")
				return
		return
	if shop_open:
		if wheel != "":
			shop_input(wheel, false, false)
			return
		if right or not Rect2(20, 8, 280, 164).has_point(m):
			shop_input("", false, true)
			return
		for i in 2:
			if Rect2(28 + i * 62, 13, 58, 14).has_point(m):
				if shop_mode != i:
					shop_input("right", false, false)
				return
		var n2 := shop_list().size()
		var first2 := clampi(shop_sel - 5, 0, maxi(0, n2 - 7))
		for i in range(first2, mini(n2, first2 + 7)):
			if Rect2(26, 30 + (i - first2) * 15, 268, 15).has_point(m):
				if shop_sel == i:
					shop_input("", true, false)
				else:
					shop_sel = i
					music.play_sfx("cursor")
				return
		return
	if menu_open:
		menu_click(m, wheel, right)
		return
	if wheel != "" or right:
		return
	click_to(Vector2i(((m + cam) / 16.0).floor()))


func menu_click(m: Vector2, wheel: String, right: bool) -> void:
	if wheel != "":
		if menu_tab == 0:
			char_input(wheel, false)
		elif menu_tab == 1:
			bags_input(wheel, false)
		else:
			menu_input(wheel, false, false)
		return
	if not Rect2(8, 8, 304, 164).has_point(m):
		menu_input("", false, true)
		return
	var tl := tab_layout()
	for i in TABS.size():
		if (tl[1][i] as Rect2).has_point(m):
			menu_tab = i
			menu_sel = 0
			sys_confirm = -1
			music.play_sfx("cursor")
			return
	match menu_tab:
		0:
			var hit := -1
			for i in 8:
				var col := 0 if i < 4 else 1
				if Rect2(Vector2(16 + col * 86, 32 + (i % 4) * 24), Vector2(18, 18)).has_point(m):
					hit = i
			for i in 3:
				if Rect2(125, 51 + i * 11, 186, 11).has_point(m):
					hit = 8 + i
			if hit >= 0:
				if menu_sel == hit or right:
					menu_sel = hit
					char_input("", true)
				else:
					menu_sel = hit
					music.play_sfx("cursor")
		1:
			var cells := bag_cells()
			var n := maxi(capacity(), cells.size())
			var rows := ceili(float(n) / BAG_COLS)
			var first_row := clampi(menu_sel / BAG_COLS - 6, 0, maxi(0, rows - 7))
			for i in range(first_row * BAG_COLS, mini(n, (first_row + 7) * BAG_COLS)):
				var pos := Vector2(14 + (i % BAG_COLS) * 17, 47 + (i / BAG_COLS - first_row) * 17)
				if Rect2(pos, Vector2(16, 16)).has_point(m) and i < cells.size():
					if menu_sel == i or right:
						menu_sel = i
						bags_input("", true)
					else:
						menu_sel = i
						music.play_sfx("cursor")
					return
		_:
			if right:
				menu_input("", false, true)
				return
			var lst := menu_list()
			if menu_tab == SETTINGS_TAB:
				var first := first_system_row(lst.size())
				for i in range(first, mini(lst.size(), first + SETTINGS_ROWS)):
					if system_row(i - first).has_point(m):
						if menu_sel != i:
							sys_confirm = -1
						menu_sel = i
						var id: String = lst[i]
						if id in ["music_volume", "effects_volume", "time", "res", "scale", "bspeed", "cach", "cbat"]:
							var value: String = sys_label(id)[1]
							var right_edge := 286.0
							var left_edge := right_edge - font.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
							if m.x >= left_edge - 3.0:
								sys_action(id, "left" if m.x < (left_edge + right_edge) * 0.5 else "right")
						else:
							sys_action(id, "")
						return
				return
			var first := clampi(menu_sel - 6, 0, maxi(0, lst.size() - 8))
			for i in range(first, mini(lst.size(), first + 8)):
				if Rect2(14, 28 + (i - first) * 13, 161 if menu_tab == 6 else 288, 13).has_point(m):
					if menu_sel == i:
						menu_input("", true, false)
					else:
						menu_sel = i
						music.play_sfx("cursor")
					return


func battle_click(m: Vector2, wheel: String, right: bool) -> void:
	if dlg_active:
		if wheel == "":
			dlg_advance()
		return
	if bmenu == "":
		return
	if wheel != "":
		battle_input(wheel, false, false)
		return
	if right:
		battle_input("", false, true)
		return
	if bmenu == "main":
		for i in BMAIN.size():
			if Rect2(174 + (i % 2) * 68, 141 + (i / 2) * 11, 66, 11).has_point(m):
				bsel = i
				battle_input("", true, false)
				return
		return
	var lst := blist()
	var first := clampi(bsel - 6, 0, maxi(0, lst.size() - 8))
	for i in range(first, mini(lst.size(), first + 8)):
		if Rect2(170, 25 + (i - first) * 13, 138, 12).has_point(m):
			if bsel == i:
				battle_input("", true, false)
			else:
				bsel = i
				music.play_sfx("cursor")
			return
	if not Rect2(166, 8, 146, 126).has_point(m):
		battle_input("", false, true)


func draw_cursor_hint(c0: Vector2) -> void:
	if auto or menu_open or shop_open or craft_open != "" or dlg_active or not choice.is_empty():
		return
	var m := get_local_mouse_position()
	if m.x < 0 or m.y < 0 or m.x >= VW or m.y >= VH:
		return
	var tl := Vector2i(((m + c0) / 16.0).floor())
	var col := Color(1, 1, 1, 0.35)
	if npc_at(tl) != null:
		col = Color(1, 0.9, 0.3, 0.7)
	elif not (passable(tl) or warps.has(tl)):
		col = Color(1, 0.3, 0.3, 0.25)
	draw_rect(Rect2(Vector2(tl * 16) - c0, Vector2(16, 16)), col, false, 1.0)
	if t - click_mark_t < 0.5:
		var a := 1.0 - (t - click_mark_t) / 0.5
		draw_rect(Rect2(Vector2(click_mark * 16) - c0 + Vector2(3, 3), Vector2(10, 10)), Color(1, 1, 0.5, a), false, 1.0)


func adj_g(a: String, g: String) -> String:
	if g == "f":
		return a.left(-2) + ("яя" if a.ends_with("ий") and not a.ends_with("щий") else "ая")
	if g == "n":
		return a.left(-2) + ("ее" if a.ends_with("ий") else "ое")
	return a


func ge(m: String, f: String) -> String:
	return f if enemy.get("f", false) else m


func tab_layout() -> Array:
	var size := 8
	var rects := []
	var x := 12.0
	for i in TABS.size():
		var w := 18.0
		if i == menu_tab:
			w = font.get_string_size(TABS[i], HORIZONTAL_ALIGNMENT_LEFT, -1, size).x + 24
		rects.append(Rect2(x, 10, w, 15))
		x += w + 2
	return [size, rects]


# ---------- бестиарий ----------
const ZONE_NAMES := {"route": "Поозерье", "forest": "Беловежская пуща", "cave": "Солигорские копи", "tower": "Гольшанский замок",
	"ash1": "Нарочанский край", "ash2": "Браславские гряды", "snow": "Святая гора", "ruins": "Руины Крево"}
const LAIRS := {"boss": "Ольманские болота", "ashlord": "Руины Крево", "cgolem": "Солигорские копи", "sguard": "Гольшанский замок"}


func seen_sp(sp: String) -> bool:
	return known.has("lore:" + sp) or kills.get("k_" + sp, 0) > 0


func bestiary_seen() -> int:
	return D.SPECIES.keys().filter(func(k): return seen_sp(k)).size()


func sp_wins(sp: String) -> int:
	if sp == "boss":
		return 1 if boss_defeated else 0
	if sp == "ashlord":
		return 1 if flags.has("ashlord") else 0
	return kills.get("k_" + sp, 0)


func bestiary_text(sp: String) -> String:
	if not seen_sp(sp):
		return "Ты ещё не встречал это существо. Ищи его в глуши — и узнаешь его легенду."
	var s: Dictionary = D.SPECIES[sp]
	var where := []
	if LAIRS.has(sp):
		where.append(LAIRS[sp])
	for z in D.ZONES:
		if sp in D.ZONES[z]["pool"]:
			where.append(ZONE_NAMES[z])
	var els: Array = s["elems"].map(func(e): return D.ELEM[e][0])
	var nb := 0
	for bi in D.BARKS.get(sp, []).size():
		if known.has("bark:%s:%d" % [sp, bi]):
			nb += 1
	return "%s Стихии: %s. Где: %s. Реплик услышано: %d/%d." % [s.get("lore", ""), ", ".join(els), ", ".join(where), nb, D.BARKS.get(sp, []).size()]


func draw_bestiary(lst: Array, X: float) -> void:
	draw_list(lst, X, func(sp): return D.SPECIES[sp]["name"] if seen_sp(sp) else "???",
		func(sp): return ("побед: %d" % sp_wins(sp)) if seen_sp(sp) else "", 28, 214)
	var sp: String = lst[mini(menu_sel, lst.size() - 1)]
	box(Rect2(240, 30, 66, 66))
	if seen_sp(sp):
		draw_texture_rect(painted.monster(sp), Rect2(244, 33, 58, 60), false)
	else:
		txt(Vector2(240, 70), "?", 20, Color("#b0a8c0"), HORIZONTAL_ALIGNMENT_CENTER, 66)
	txt(Vector2(240, 108), "%d / %d" % [bestiary_seen(), lst.size()], 8, Color("#5a5068"), HORIZONTAL_ALIGNMENT_CENTER, 66)
	draw_desc(bestiary_text(sp))


# ---------- достижения ----------


func add_ach(id: String, nm: String, ds: String, k: String, a: String, n: int) -> void:
	ach_idx[id] = ACH.size()
	ACH.append({"id": id, "name": nm, "desc": ds, "k": k, "a": a, "n": n})


func build_ach() -> void:
	ACH = []
	add_ach("m_harvest", "Щедрый урожай", "Собери 50 урожая с грядок", "stat", "harvested", 50)
	add_ach("m_goods", "Торговый дом", "Продай 30 товаров мастера", "stat", "goods_sold", 30)
	add_ach("m_orders", "Мастер на все руки", "Выполни 10 заказов с доски", "stat", "orders_done", 10)
	add_ach("m_rank", "Великий мастер", "Достигни высшего ранга ремесла", "stat", "rank", 3)
	add_ach("m_fire", "Первый огонь", "Зажги Сторожевой огонь", "stat", "beacons", 1)
	add_ach("m_dawn", "Огни над туманом", "Пройди мирный финал", "stat", "dawn", 1)
	add_ach("two_paths", "Два пути", "Пройди оба финала: воина и мастера", "stat", "two_paths", 1)
	var lv := {2: "Первые шаги", 5: "Подмастерье", 10: "Бывалый", 15: "Защитник Вязынки", 20: "Закалённый", 25: "Ветеран",
		30: "Мастер клинка", 35: "Чемпион", 40: "Живая легенда", 45: "Волат во плоти"}
	for n in lv:
		add_ach("lvl%d" % n, lv[n], "Достигни %d-го уровня." % n, "lvl", "", n)
	var wn := {1: "Первая победа", 10: "Охотник", 25: "Ловчий", 50: "Гроза нечисти", 100: "Сотня", 200: "Истребитель",
		300: "Бич нечисти", 500: "Неудержимый"}
	for n in wn:
		add_ach("wins%d" % n, wn[n], "Одержи %d %s в боях." % [n, plural(n, "победу", "победы", "побед")], "stat", "wins", n)
	for sp in D.SPECIES:
		var s: Dictionary = D.SPECIES[sp]
		if s.get("mini", false) or s["skill"] == "boss":
			continue
		add_ach("k1_" + sp, "Встреча: " + s["name"], "Победи существо «%s»." % s["name"], "kill", sp, 1)
		add_ach("k10_" + sp, "Охота: " + s["name"], "Победи существо «%s» 10 раз." % s["name"], "kill", sp, 10)
	add_ach("b_cgolem", "Сокрушитель волата", "Одолей Кристального волата в Солигорских копях.", "flag", "cgolem", 1)
	add_ach("b_sguard", "Гнев Перуна", "Одолей Перунова стража на вершине Гольшанского замка.", "flag", "sguard", 1)
	add_ach("b_mara", "Свет против Мары", "Развей Мару на Ольманских болотах.", "boss", "", 1)
	add_ach("b_cmok", "Победитель Цмока", "Одолей Цмока в Руинах Крево.", "flag", "ashlord", 1)
	add_ach("seen10", "Любознательный", "Встреть 10 разных существ (бестиарий).", "seen", "", 10)
	add_ach("seen20", "Знаток преданий", "Встреть 20 разных существ.", "seen", "", 20)
	add_ach("seenall", "Хранитель легенд", "Встреть 31 существо.", "seen", "", 31)
	add_ach("seen61", "Большой бестиарий", "Встреть всех существ.", "seen", "", D.SPECIES.size())
	var gd := {100: "Копилка", 500: "Тугой кошель", 1000: "Сундук монет", 5000: "Богач", 10000: "Магнат"}
	for n in gd:
		add_ach("gold%d" % n, gd[n], "Имей при себе %d монет." % n, "gold", "", n)
	var sl := {3: "Ученик мага", 6: "Чародей", 9: "Волхв", 13: "Архимаг"}
	for n in sl:
		add_ach("spells%d" % n, sl[n], "Знай %d %s." % [n, plural(n, "заклинание", "заклинания", "заклинаний")], "spells", "", n)
	var pt := {1: "Друг зверей", 3: "Стая", 5: "Зверинец", 8: "Повелитель тварей"}
	for n in pt:
		add_ach("pets%d" % n, pt[n], "Имей %d %s." % [n, plural(n, "питомца", "питомцев", "питомцев")], "pets", "", n)
	add_ach("petlv5", "Верный спутник", "Вырасти питомца до 5-го уровня.", "petlv", "", 5)
	add_ach("petlv10", "Неразлучные", "Вырасти питомца до 10-го уровня.", "petlv", "", 10)
	for bsp in D.BARKS:
		add_ach("bark_" + bsp, "Голос: " + D.SPECIES[bsp]["name"], "Услышь все %d реплик существа «%s» в бою." % [D.BARKS[bsp].size(), D.SPECIES[bsp]["name"]], "bark", bsp, D.BARKS[bsp].size())
	add_ach("bark30", "Слушатель", "Услышь 30 разных реплик монстров.", "barkall", "", 30)
	add_ach("bark100", "Знаток нечисти", "Услышь 100 разных реплик монстров.", "barkall", "", 100)
	add_ach("first_potion", "Первое зелье", "Выпей зелье — в бою или в пути.", "stat", "potions", 1)
	add_ach("first_spell", "Первое заклинание", "Произнеси заклинание в бою.", "stat", "spells", 1)
	add_ach("first_harvest", "Первый урожай", "Собери урожай с грядки.", "stat", "harvested", 1)
	add_ach("first_order", "Первый заказ", "Выполни заказ с доски.", "stat", "orders_done", 1)
	add_ach("first_buy", "Первая покупка", "Купи что-нибудь в лавке.", "stat", "bought", 1)
	add_ach("craft1", "Самоделкин", "Успешно скрафти что-нибудь во вкладке «Крафт».", "stat", "crafted2", 1)
	add_ach("craft25", "Мастер на все руки", "Успешно скрафти 25 раз.", "stat", "crafted2", 25)
	add_ach("craftfail", "Не повезло", "Провали 10 попыток крафта.", "stat", "craftfail", 10)
	add_ach("arrows50", "Меткий глаз", "Выпусти 50 стрел.", "stat", "arrows", 50)
	add_ach("parry10", "Щит и меч", "Парируй 10 сокрушительных ударов «Защитой».", "stat", "parry", 10)
	add_ach("flawless25", "Ни царапины", "Одержи 25 чистых побед, не получив урона.", "stat", "flawless", 25)
	add_ach("gather40", "Собиратель", "Собери 40 находок в местах сбора.", "stat", "gathered", 40)
	add_ach("rcp10", "Рецептурник", "Запиши в книгу 10 рецептов.", "rcp", "", 10)
	add_ach("rcpall", "Знаток ремёсел", "Узнай все рецепты крафта.", "rcp", "", all_recipes().size())
	add_ach("home1", "Хозяин", "Купи первое улучшение для дома.", "homeup", "", 1)
	add_ach("home6", "Полная чаша", "Купи все улучшения для дома.", "homeup", "", HOME_UPS.size())
	add_ach("schools2", "Две школы", "Выбери две школы магии.", "schools", "", 2)
	for nq in [1, 5, 15, 30, 46, D.SIDEQ_ORDER.size()]:
		add_ach("sq%d" % nq, {1: "Добрая душа", 5: "Помощник", 15: "Мастер на все руки", 30: "Народный герой", 46: "Каждому по просьбе", D.SIDEQ_ORDER.size(): "Дом, где ждут"}[nq],
			"Выполни %d %s." % [nq, plural(nq, "побочное задание", "побочных задания", "побочных заданий")], "sqc", "", nq)
	for qid in D.QUEST_ORDER:
		add_ach("q_" + qid, "Задание: " + D.QUESTS[qid]["name"], "Выполни задание «%s»." % D.QUESTS[qid]["name"], "quest", qid, 1)
	for v in D.VILLAGES:
		add_ach("rep_" + v, "Свой человек: " + D.VILLAGES[v], "Подними репутацию в деревне %s до +10." % D.VILLAGES[v], "rep", v, 10)
	add_ach("rep25", "Почётный гость", "Подними репутацию в любой деревне до +25.", "repmax", "", 25)
	add_ach("repneg", "Изгой", "Опусти репутацию в любой деревне до -10. Не гордись.", "repmin", "", 10)
	add_ach("rar3", "Редкая находка", "Надень предмет редкого качества или лучше.", "rar", "", 3)
	add_ach("rar4", "Эпический облик", "Надень эпический предмет.", "rar", "", 4)
	add_ach("rar5", "Легендарный", "Надень легендарный предмет.", "rar", "", 5)
	add_ach("set", "Почти комплект", "Надень 3 вещи из одного комплекта.", "set", "", 3)
	add_ach("set5", "Полный комплект", "Надень все 5 вещей одного комплекта.", "set", "", 5)
	for sk in D.SETS:
		add_ach("set_" + sk, D.SETS[sk]["name"], "Собери все 5 вещей комплекта «%s» (%s)." % [D.SETS[sk]["name"], ZONE_NAMES[D.SETS[sk]["zone"]]], "setown", sk, 5)
	add_ach("equip", "Во всеоружии", "Заполни все 8 ячеек экипировки.", "equip", "", 8)
	add_ach("bags", "Вьючный", "Носи 4 сумки одновременно.", "bags", "", 4)
	var misc := [
		["fish", 1, "Первый улов", "Поймай рыбу."], ["fish", 10, "Рыбак", "Поймай 10 рыб."], ["fish", 25, "Знатный рыбак", "Поймай 25 рыб."],
		["goldfish", 1, "Золотая рыбка", "Поймай Золотую рыбку."],
		["crafted", 1, "Своими руками", "Создай вещь у кузнеца или алхимика."], ["crafted", 5, "Умелец", "Создай 5 вещей."], ["crafted", 20, "Мастеровой", "Создай 20 вещей."],
		["bought", 10, "Покупатель", "Купи 10 товаров в лавках."], ["sold", 10, "Торговец", "Продай 10 вещей."],
		["chests", 1, "Кладоискатель", "Открой сундук."], ["chests", 5, "Расхититель", "Открой 5 сундуков."],
		["shiny", 1, "Сияние", "Победи сияющее существо."],
		["steps", 1000, "Путник", "Пройди 1000 шагов."], ["steps", 10000, "Странник", "Пройди 10 000 шагов."],
		["deaths", 1, "Не беда", "Потеряй сознание в бою. Бывает."],
		["choices", 10, "Красноречие", "Сделай 10 выборов в разговорах."],
		["donate", 1, "Щедрая душа", "Сделай пожертвование деревне."], ["donate", 5, "Меценат", "Сделай 5 пожертвований."],
		["limit", 1, "Ярость!", "Примени яростный приём."], ["crits", 25, "Меткий глаз", "Нанеси 25 критических ударов."],
		["spells", 100, "Заклинатель", "Произнеси 100 заклинаний в бою."],
	]
	for m in misc:
		add_ach("st_%s%d" % [m[0], m[1]], m[2], m[3], "stat", m[0], m[1])
	add_ach("combo1", "Связка", "Открой связку приёмов.", "combo", "", 1)
	add_ach("comboall", "Мастер связок", "Открой все связки приёмов.", "combo", "", D.COMBO_LIST.size())
	for z in ZONE_LIST:
		add_ach("z_" + z, "Путешествие: " + z, "Побывай: %s." % z, "zone", z, 1)
	add_ach("zall", "Исходил всю Беларусь", "Побывай во всех краях.", "zones", "", ZONE_LIST.size())


const ZONE_LIST := ["Вязынка", "Поозерье", "Гольшаны", "Беловежская пуща", "Ольманские болота", "Солигорские копи", "Гольшанский замок",
	"Нарочанский край", "Лынтупы", "Святая гора", "Дудутки", "Браславские гряды", "Руины Крево"]


func ach_val(k: String, a: String) -> int:
	match k:
		"lvl":
			return lvl
		"stat":
			return int(stats.get(a, 0))
		"kill":
			return kills.get("k_" + a, 0)
		"flag":
			return 1 if flags.has(a) else 0
		"boss":
			return 1 if boss_defeated else 0
		"seen":
			return bestiary_seen()
		"gold":
			return gold
		"spells":
			return spells.size()
		"pets":
			return pets.size()
		"petlv":
			var m := 0
			for pp in pets:
				m = maxi(m, pet_lv(pp))
			return m
		"quest":
			return 1 if q(a) == 2 else 0
		"rep":
			return rep_of(a)
		"repmax":
			var m2 := 0
			for v in D.VILLAGES:
				m2 = maxi(m2, rep_of(v))
			return m2
		"repmin":
			var m3 := 0
			for v in D.VILLAGES:
				m3 = maxi(m3, -rep_of(v))
			return m3
		"rar":
			var m4 := -1
			for sl in equip:
				if not equip[sl].is_empty():
					m4 = maxi(m4, int(equip[sl].get("r", 0)))
			return m4
		"schools":
			return schools.size()
		"rcp":
			return rcp_count()
		"homeup":
			return home_up.size()
		"sqc":
			return D.SIDEQ_ORDER.filter(func(id): return q(id) == 2).size()
		"bark":
			var hb := 0
			for bi in D.BARKS.get(a, []).size():
				if known.has("bark:%s:%d" % [a, bi]):
					hb += 1
			return hb
		"barkall":
			return known.keys().filter(func(k): return String(k).begins_with("bark:")).size()
		"setown":
			var own := 0
			for pb in D.SETS[a]["pieces"]:
				if has_set_piece(a, pb):
					own += 1
			return own
		"set":
			var m5 := 0
			var sc := set_counts()
			for sid in sc:
				m5 = maxi(m5, int(sc[sid]))
			return m5
		"equip":
			return equip.values().filter(func(g): return not g.is_empty()).size()
		"bags":
			return bags.filter(func(b): return b != "").size()
		"combo":
			return known.keys().filter(func(kk): return String(kk).begins_with("combo:")).size()
		"zone":
			return 1 if known.has("zone:" + a) else 0
		"zones":
			return ZONE_LIST.filter(func(z): return known.has("zone:" + z)).size()
	return 0


func check_ach() -> void:
	for a in ACH:
		if ach.has(a["id"]):
			continue
		if ach_val(a["k"], a["a"]) >= int(a["n"]):
			ach[a["id"]] = true
			gold += 20
			ach_queue.append(a["id"])


const ACH_THEMES := [
	["Бой", "#ffba8d", "#512b37"], ["Магия", "#d9b8ff", "#393050"],
	["Путешествия", "#9edacf", "#243e42"], ["Ремесло", "#f0c088", "#493445"],
	["Хозяйство", "#d0de9c", "#38413c"], ["Деревни и задания", "#f8b6a8", "#492e42"],
	["Бестиарий и питомцы", "#b9d1a7", "#303d3e"], ["Герой", "#e7d1a0", "#313746"],
]


func achievement_theme(a: Dictionary) -> int:
	match String(a["k"]):
		"kill", "boss", "flag":
			return 0
		"spells", "schools", "combo":
			return 1
		"zone", "zones", "bags":
			return 2
		"rcp", "set", "setown", "rar", "equip":
			return 3
		"homeup":
			return 4
		"rep", "repmax", "repmin", "sqc", "quest":
			return 5
		"seen", "bark", "barkall", "pets", "petlv":
			return 6
		"stat":
			match String(a["a"]):
				"wins", "arrows", "parry", "flawless", "deaths", "limit", "crits":
					return 0
				"spells", "potions":
					return 1
				"steps", "chests", "gathered":
					return 2
				"crafted", "crafted2", "craftfail", "rank", "goods_sold":
					return 3
				"harvested", "fish", "goldfish":
					return 4
				"orders_done", "beacons", "dawn", "two_paths", "choices", "donate", "bought", "sold":
					return 5
				"shiny":
					return 6
	return 7


func draw_ach(lst: Array, X: float) -> void:
	var gilt: Color = cine_lib.GILT
	var first := clampi(menu_sel - 6, 0, maxi(0, lst.size() - 8))
	for i in range(first, mini(lst.size(), first + 8)):
		var row: Dictionary = ACH[lst[i]]
		var earned := ach.has(row["id"])
		var theme := achievement_theme(row)
		var y := 28 + (i - first) * 13
		chip.bg_color = Color("#dcd0bc") if i == menu_sel else Color("#ede0c9")
		chip.draw(get_canvas_item(), Rect2(X - 4, y, 161, 12))
		draw_texture_rect(painted.achievement(theme), Rect2(X - 2, y + 0.5, 11, 11), false,
			Color.WHITE if earned else Color(0.73, 0.73, 0.73, 0.83))
		txt(Vector2(X + 11, y + 9), row["name"], 8, INK, HORIZONTAL_ALIGNMENT_LEFT, 133)
		if earned:
			txt(Vector2(X + 145, y + 9), "✓", 7, Color("#4c6446"))
	draw_line(Vector2(14, 138), Vector2(175, 138), Color("#bdab91"))
	txt(Vector2(15, 151), "Получено %d из %d" % [ach.size(), lst.size()], 8, Color("#5d4d61"))
	bar(Vector2(15, 156), 160, float(ach.size()) / maxi(1, lst.size()), gilt)

	var a: Dictionary = ACH[lst[mini(menu_sel, lst.size() - 1)]]
	var earned := ach.has(a["id"])
	var theme := achievement_theme(a)
	var accent := Color(ACH_THEMES[theme][1])
	var card := Rect2(181, 28, 123, 134)
	chip.bg_color = Color(ACH_THEMES[theme][2]).darkened(0.23)
	chip.draw(get_canvas_item(), card)
	cine_lib.frame_ticks(self, card.grow(-3), Color(accent, 0.77))
	magic_animation.glow(self, Vector2(242.5, 51), 29, accent, 0.24 if earned else 0.11)
	draw_texture_rect(painted.achievement(theme), Rect2(219.5, 30, 46, 46), false,
		Color.WHITE if earned else Color(0.78, 0.78, 0.78, 0.89))
	txt(Vector2(187, 80), ACH_THEMES[theme][0], 6, accent, HORIZONTAL_ALIGNMENT_CENTER, 111)
	var y := 92
	for line in wrap_text(a["name"], 112, 8).slice(0, 3):
		txt(Vector2(187, y), line, 8, PAPER, HORIZONTAL_ALIGNMENT_CENTER, 111)
		y += 9
	var divider := y - 4
	draw_line(Vector2(190, divider), Vector2(295, divider), Color(accent, 0.33))
	y += 5
	for line in wrap_text(a["desc"], 112, 7).slice(0, 4):
		if y > 141:
			break
		txt(Vector2(187, y), line, 7, Color("#eee0dc"), HORIZONTAL_ALIGNMENT_CENTER, 111)
		y += 7
	if earned:
		txt(Vector2(187, 153), "✓ Получено  ·  Z — ролик", 7, accent, HORIZONTAL_ALIGNMENT_CENTER, 111)
	else:
		var target := maxi(1, int(a["n"]))
		var value := clampi(ach_val(a["k"], a["a"]), 0, target)
		txt(Vector2(187, 151), "%d / %d  ·  +20 монет" % [value, target], 7, PAPER, HORIZONTAL_ALIGNMENT_CENTER, 111)
		bar(Vector2(193, 154), 99, float(value) / target, accent)


func plural(n: int, one: String, few: String, many: String) -> String:
	var a := n % 100
	if a >= 11 and a <= 14:
		return many
	if n % 10 == 1:
		return one
	if n % 10 >= 2 and n % 10 <= 4:
		return few
	return many


func gallery() -> void:
	var keys2: Array = D.SPECIES.keys()
	var cell := 96
	var padding := 4
	var out := Image.create(cell * 8, cell * ceili(keys2.size() / 8.0), false, Image.FORMAT_RGBA8)
	out.fill(Color("#e8e0d0"))
	for i in keys2.size():
		var sp2: String = keys2[i]
		var im := painted.monster(sp2).get_image()
		im.convert(Image.FORMAT_RGBA8)
		im.resize(cell - padding * 2, cell - padding * 2, Image.INTERPOLATE_LANCZOS)
		var offset := Vector2i((i % 8) * cell + padding, (i / 8) * cell + padding)
		out.blend_rect(im, Rect2i(Vector2i.ZERO, im.get_size()), offset)
	out.resize(out.get_width() * 2, out.get_height() * 2, Image.INTERPOLATE_NEAREST)
	out.save_png(screenshot_path("36_gallery"))
	print("GALLERY: ", keys2)
	get_tree().quit()


# ---------- системное меню ----------
func sys_items() -> Array:
	var a := ["save"]
	if has_save:
		a.append("load")
	a += ["music_volume", "effects_volume", "res", "full", "scale", "mini", "time", "bspeed", "cach", "cbat", "help", "title", "quit"]
	return a


func sys_label(id: String) -> Array:
	var fs := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
	match id:
		"save":
			return ["Сохранить игру", "Z"]
		"load":
			return ["Загрузить сохранение", "Z"]
		"music_volume":
			return ["Громкость музыки", "‹ %d%% ›" % roundi(music.music_volume * 100)]
		"effects_volume":
			return ["Громкость эффектов", "‹ %d%% ›" % roundi(music.effects_volume * 100)]
		"full":
			return ["Весь экран", "вкл" if fs else "выкл"]
		"res":
			var rv: Vector2i = RES_LIST[res_i]
			return ["Разрешение окна", "‹ " + ("авто" if res_i == 0 else "%d×%d" % [rv.x, rv.y]) + " ›"]
		"scale":
			return ["Масштаб интерфейса", "‹ " + SCALE_NAMES[scale_mode] + " ›"]
		"mini":
			return ["Миникарта", "вкл" if show_minimap else "выкл"]
		"time":
			return ["Время суток", "‹ " + ["по часам", "утро", "день", "вечер", "ночь"][time_mode] + " ›"]
		"bspeed":
			return ["Скорость боя", "‹ ×%d ›" % bspeed]
		"cach":
			return ["Ролики достижений", "‹ " + ["все", "ключевые", "выкл"][cine_ach] + " ›"]
		"cbat":
			return ["Ролики боя", "‹ " + ["полные", "короткие", "выкл"][cine_bat] + " ›"]
		"help":
			return ["Управление", "…"]
		"title":
			return ["Выйти в главное меню", ""]
		"quit":
			return ["Выйти из игры", ""]
	return [id, ""]


func sys_desc(id: String) -> String:
	match id:
		"save":
			return "Записать игру. Целительница в любой деревне тоже сохраняет. Слот один — старое сохранение перезапишется."
		"load":
			return "Вернуться к последнему сохранению. Всё, что не сохранено, пропадёт."
		"music_volume":
			return "←/→ — изменить громкость. M — выключить музыку или вернуть прежнюю громкость."
		"effects_volume":
			return "←/→ — громкость кликов, диалогов, звуков боя и других игровых эффектов."
		"full":
			return "Переключить полноэкранный режим (также F11). В полном экране используется разрешение монитора."
		"res":
			return "Размер окна: ←/→. «Авто» подбирает самое крупное окно под твой монитор. Сменить можно и в полном экране — окно станет оконным."
		"scale":
			return "Чёткие пиксели — целый масштаб без размытия (рамки по краям). По размеру окна — заполняет окно, сохраняя пропорции. Растянуть — без рамок."
		"mini":
			return "Показать или скрыть миникарту в углу (также N)."
		"time":
			return "Время суток в мире: по часам компьютера или вручную (также P)."
		"bspeed":
			return "Ускоряет анимации и паузы в бою: ×1, ×2 или ×3."
		"cach":
			return "Пиксельные ролики при получении достижений. «Ключевые» — только большие ролики на первые события, без окошек в углу. Пересмотреть: меню Достижения → Z."
		"cbat":
			return "Заставки начала и конца боя с врагом. «Короткие» — быстрее. Любая клавиша пропускает ролик."
		"help":
			return "Z — действие  X/Esc — назад  Shift — бег  C — герой  I/B — сумки  Q/E — вкладки  R — выбросить  мышь — ходить и кликать."
		"title":
			return "Вернуться на титульный экран. Несохранённый прогресс будет потерян."
		"quit":
			return "Закрыть игру. Несохранённый прогресс будет потерян."
	return ""


func sys_action(id: String, dir: String) -> void:
	match id:
		"save":
			if dir != "":
				return
			save_game()
			music.play_sfx("coin")
			show_toast("Игра сохранена")
		"music_volume", "effects_volume":
			var step := -0.1 if dir == "left" else 0.1
			music.set(id, snappedf(float(music.get(id)) + step, 0.1))
			music.play_sfx("cursor")
			save_settings()
		"full":
			var fs := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if fs else DisplayServer.WINDOW_MODE_FULLSCREEN)
			music.play_sfx("select")
			save_settings()
		"mini":
			show_minimap = not show_minimap
			music.play_sfx("select")
			save_settings()
		"res":
			var opts := res_options()
			var k := opts.find(res_i)
			res_i = opts[posmod(k + (-1 if dir == "left" else 1), opts.size())]
			fit_window()
			music.play_sfx("cursor")
			save_settings()
		"scale":
			scale_mode = posmod(scale_mode + (-1 if dir == "left" else 1), SCALE_NAMES.size())
			apply_ui_scale()
			music.play_sfx("cursor")
			save_settings()
		"time":
			time_mode = posmod(time_mode + (-1 if dir == "left" else 1), 5)
			music.play_sfx("cursor")
			save_settings()
		"bspeed":
			bspeed = posmod(bspeed - 1 + (-1 if dir == "left" else 1), 3) + 1
			music.play_sfx("cursor")
			save_settings()
		"cach":
			cine_ach = posmod(cine_ach + (-1 if dir == "left" else 1), 3)
			music.play_sfx("cursor")
			save_settings()
		"cbat":
			cine_bat = posmod(cine_bat + (-1 if dir == "left" else 1), 3)
			music.play_sfx("cursor")
			save_settings()
		"help":
			if dir != "":
				return
			music.play_sfx("select")
			menu_open = false
			say(["Управление: Z/Enter/Пробел — действие и диалог, X/Esc — назад и меню, Shift — бег.",
				"C — герой, I или B — сумки, Q/E — вкладки меню, R — выбросить вещь, N — миникарта, P — время, M — музыка, F11 — экран.",
				"Мышь: клик по земле — идти, клик по жителю — говорить, колесо — листать, правый клик — назад."])
		"load", "title", "quit":
			if dir != "":
				return
			var idx := sys_items().find(id)
			if sys_confirm != idx:
				sys_confirm = idx
				music.play_sfx("cursor")
				return
			sys_confirm = -1
			music.play_sfx("select")
			if id == "quit":
				get_tree().quit()
			else:
				pending_load = id == "load"
				get_tree().reload_current_scene()


func first_system_row(count: int) -> int:
	return clampi(menu_sel - SETTINGS_ROWS + 2, 0, maxi(0, count - SETTINGS_ROWS))


func system_row(index: int) -> Rect2:
	return Rect2(14, 28 + index * SETTINGS_ROW_HEIGHT, 278, SETTINGS_ROW_HEIGHT)


func draw_system(lst: Array, X: float) -> void:
	var first := first_system_row(lst.size())
	for i in range(first, mini(lst.size(), first + SETTINGS_ROWS)):
		var row := system_row(i - first)
		var id: String = lst[i]
		var y := row.position.y + 9.5
		if i == menu_sel:
			chip.bg_color = Color("#f0c0b0") if sys_confirm == i else Color("#ece2cc")
			chip.draw(get_canvas_item(), row.grow(-0.5))
		var label := sys_label(id)
		var danger := id in ["title", "quit"]
		if sys_confirm == i:
			txt(Vector2(X, y), label[0] + " — точно? Z — да", 8, Color("#a03a3a"))
		else:
			txt(Vector2(X, y), label[0], 8, Color("#a03a3a") if danger else INK)
			txt(Vector2(X, y), label[1], 8, Color("#6a6078"), HORIZONTAL_ALIGNMENT_RIGHT, 268)
	var rail := Rect2(298, 29, 2, SETTINGS_ROWS * SETTINGS_ROW_HEIGHT - 2)
	draw_rect(rail, Color("#d8cfbf"))
	var row_height := rail.size.y / lst.size()
	draw_rect(Rect2(rail.position + Vector2(0, first * row_height), Vector2(rail.size.x, SETTINGS_ROWS * row_height)), Color("#7d617e"))
	var sel: String = lst[mini(menu_sel, lst.size() - 1)]
	draw_desc(sys_desc(sel) + ("" if sel != "save" else "  Сейчас: ур. %d, %d монет." % [lvl, gold]))


func save_settings() -> void:
	if auto:
		return
	var d := {"music_volume": music.music_volume, "effects_volume": music.effects_volume,
		"music_restore": music.last_music_volume, "full": DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN,
		"mini": show_minimap, "time": time_mode, "res": res_i, "scale": scale_mode, "bspeed": bspeed, "cach": cine_ach, "cbat": cine_bat}
	var f := FileAccess.open(SETTINGS_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(d))


func load_settings() -> void:
	if not FileAccess.file_exists(SETTINGS_PATH):
		return
	var d = JSON.parse_string(FileAccess.get_file_as_string(SETTINGS_PATH))
	if not (d is Dictionary):
		return
	music.last_music_volume = clampf(float(d.get("music_restore", 0.8)), 0.1, 1.0)
	music.music_volume = float(d.get("music_volume", d.get("vol", 0.8)))
	music.effects_volume = float(d.get("effects_volume", 0.75))
	show_minimap = bool(d.get("mini", true))
	time_mode = int(d.get("time", 0))
	bspeed = clampi(int(d.get("bspeed", 1)), 1, 3)
	cine_ach = clampi(int(d.get("cach", 0)), 0, 2)
	cine_bat = clampi(int(d.get("cbat", 0)), 0, 2)
	res_i = clampi(int(d.get("res", 0)), 0, RES_LIST.size() - 1)
	scale_mode = clampi(int(d.get("scale", 0)), 0, SCALE_NAMES.size() - 1)
	apply_ui_scale()
	if res_i > 0:
		fit_window()
	if bool(d.get("full", false)) and DisplayServer.get_name() != "headless":
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)


func res_options() -> Array:
	var a := [0]
	var scr := DisplayServer.screen_get_size() if DisplayServer.get_name() != "headless" else Vector2i(3840, 2160)
	for i in range(1, RES_LIST.size()):
		var rv: Vector2i = RES_LIST[i]
		if rv.x <= scr.x and rv.y <= scr.y:
			a.append(i)
	return a


func apply_ui_scale() -> void:
	var w := get_tree().root
	w.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	w.content_scale_stretch = Window.CONTENT_SCALE_STRETCH_INTEGER if scale_mode == 0 else Window.CONTENT_SCALE_STRETCH_FRACTIONAL
	w.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_IGNORE if scale_mode == 2 else Window.CONTENT_SCALE_ASPECT_KEEP


# ---------- побочные задания ----------
func sq_next(npc: String) -> String:
	for id in D.SIDEQ_ORDER:
		var d: Dictionary = D.SIDEQ[id]
		if d["npc"] != npc or q(id) == 2:
			continue
		if q(id) == 0 and lvl < int(d["lvl"]):
			return ""
		return id
	return ""


func sq_deliver_for(npc: String) -> String:
	for id in D.SIDEQ_ORDER:
		var d: Dictionary = D.SIDEQ[id]
		if d["kind"] == "deliver" and d["t"] == npc and q(id) == 1:
			return id
	return ""


func sq_progress(id: String) -> int:
	var d: Dictionary = D.SIDEQ[id]
	match d["kind"]:
		"kill":
			return maxi(0, int(kills.get("k_" + d["t"], 0)) - int(flags.get("sqb_" + id, 0)))
		"collect":
			return int(inv.get(d["t"], 0))
	return 0


func sq_ready(id: String) -> bool:
	var d: Dictionary = D.SIDEQ[id]
	return d["kind"] != "deliver" and q(id) == 1 and sq_progress(id) >= int(d["n"])


func sq_mark(npc: String) -> String:
	if not D.NPC_NAMES.has(npc):
		return ""
	if sq_deliver_for(npc) != "":
		return "?"
	var id := sq_next(npc)
	if id == "":
		return ""
	if q(id) == 0:
		return "!"
	return "?" if sq_ready(id) else ""


func sq_prog_text(id: String) -> String:
	var d: Dictionary = D.SIDEQ[id]
	if d["kind"] == "deliver":
		return "доставка"
	return "%d/%d" % [mini(sq_progress(id), int(d["n"])), int(d["n"])]


func npc_village(npc: String) -> String:
	for n in npcs:
		if n["id"] == npc:
			return D.VILLAGES[village_of(n["pos"])]
	return ""


func sq_text(id: String) -> String:
	var d: Dictionary = D.SIDEQ[id]
	var giver := "%s (%s)" % [D.NPC_NAMES[d["npc"]], npc_village(d["npc"])]
	var goal := ""
	match d["kind"]:
		"kill":
			goal = "Победи: %s ×%d (%d/%d)." % [D.SPECIES[d["t"]]["name"], int(d["n"]), mini(sq_progress(id), int(d["n"])), int(d["n"])]
		"collect":
			goal = "Принеси: %s ×%d (есть %d)." % [D.ITEMS[d["t"]]["name"], int(d["n"]), sq_progress(id)]
		"deliver":
			goal = "Отнеси посылку: %s (%s)." % [D.NPC_NAMES[d["t"]], npc_village(d["t"])]
	if q(id) == 2:
		return d["offer"] + " Выполнено!"
	return goal + " " + d["offer"] + "  Заказчик: " + giver + ". Награда: %d монет, %d опыта." % [int(d["gold"]), int(d["xp"])]


func sq_try(n: Dictionary) -> bool:
	var npc: String = n["id"]
	var dq := sq_deliver_for(npc)
	if dq != "":
		remove_item("parcel")
		sq_finish(dq, D.NPC_NAMES[npc] + ": О, посылка мне? Спасибо! " + D.SIDEQ[dq]["done"])
		return true
	var id := sq_next(npc)
	if id == "":
		return false
	var d: Dictionary = D.SIDEQ[id]
	var nm: String = D.NPC_NAMES[npc]
	var talk: Callable = n["talk"]
	var v := village_of(n["pos"])
	if q(id) == 0:
		var hint := ""
		match d["kind"]:
			"kill":
				hint = "Победить: %s ×%d" % [D.SPECIES[d["t"]]["name"], int(d["n"])]
			"collect":
				hint = "Принести: %s ×%d" % [D.ITEMS[d["t"]]["name"], int(d["n"])]
			"deliver":
				hint = "Отнести посылку: %s" % D.NPC_NAMES[d["t"]]
		ask("%s: %s" % [nm, d["offer"]], [
			["Возьмусь! (%s · %d мон.)" % [hint, int(d["gold"])], 2, func(): sq_accept(id)],
			["Не сейчас. Поговорим о другом.", 0, talk]], v)
		return true
	if sq_ready(id):
		if d["kind"] == "collect":
			take_items({d["t"]: int(d["n"])})
		sq_finish(id, nm + ": " + d["done"])
		return true
	show_toast("«%s»: %s" % [d["name"], sq_prog_text(id)])
	return false


func sq_accept(id: String) -> void:
	var d: Dictionary = D.SIDEQ[id]
	quests[id] = 1
	if d["kind"] == "kill":
		flags["sqb_" + id] = int(kills.get("k_" + d["t"], 0))
	if d["kind"] == "deliver":
		add_item("parcel")
	stats["sq_taken"] = stats.get("sq_taken", 0) + 1
	music.play_sfx("select")
	say("Новое задание: «%s». Подробности — Esc → Журнал." % d["name"])


func sq_finish(id: String, text: String) -> void:
	var d: Dictionary = D.SIDEQ[id]
	var lv := add_xp(int(d["xp"]))
	show_toast("+%d опыта" % int(d["xp"]) + ("  · Новый уровень %d!" % lvl if lv else ""))
	reward(id, d["items"], int(d["gold"]), text)


func add_xp(n: int) -> bool:
	xp += n
	var up := false
	while xp >= xp_next():
		xp -= xp_next()
		lvl += 1
		statp += 3
		sp += 1
		hp = max_hp()
		mp = max_mp()
		up = true
	if up:
		music.play_sfx("levelup")
	return up


func sq_selftest() -> void:
	# автотест: принять, выполнить и сдать по заданию каждого типа
	var ok := 0
	for id in ["kid_1", "healer_1", "traveler_2"]:
		var d: Dictionary = D.SIDEQ[id]
		quests.erase(id)
		sq_accept(id)
		while dlg_active:
			dlg_advance()
			dlg_advance()
		if d["kind"] == "kill":
			kills["k_" + d["t"]] = int(kills.get("k_" + d["t"], 0)) + int(d["n"])
		elif d["kind"] == "collect":
			add_item(d["t"], int(d["n"]))
		var who: String = d["t"] if d["kind"] == "deliver" else d["npc"]
		var nn: Dictionary = {}
		for n in npcs:
			if n["id"] == who:
				nn = n
		if not nn.is_empty() and sq_try(nn):
			if not choice.is_empty():
				choose(0)
			while dlg_active:
				dlg_advance()
				dlg_advance()
			if not choice.is_empty():
				choose(0)
			while dlg_active:
				dlg_advance()
				dlg_advance()
		if q(id) == 2:
			ok += 1
	print("SIDEQ selftest: %d/3 выполнено, всего заданий %d" % [ok, D.SIDEQ.size()])


func battle_scene() -> String:
	var e: String = region(ptile)["enc"]
	if e in ["ash1", "ash2"]:
		return "ash"
	if e == "snow":
		return "snow"
	if e == "ruins":
		return "ruins"
	return battle_zone


const BSCENE := {
	"route": "#fff4b0", "forest": "#f0ffa0", "lair": "#c080ff", "cave": "#70d8ff",
	"tower": "#ffd070", "ash": "#ff9040", "snow": "#ffffff", "ruins": "#fff0a0",
}


func draw_battle_fx_front() -> void:
	var sc := battle_scene()
	var acc: Color = Color(BSCENE.get(sc, BSCENE["route"]))
	match sc:
		"route":
			for i in 10:
				var px := fposmod(i * 47.0 + t * 9.0 + sin(t + i) * 8, VW)
				var py := 60.0 + fposmod(i * 23.0 + sin(t * 1.3 + i) * 10, 70)
				draw_rect(Rect2(px, py, 1, 1), Color(acc, 0.8))
		"forest":
			for i in 14:
				var px2 := fposmod(i * 41.0 + sin(t * 0.7 + i * 2.1) * 20, VW)
				var py2 := 30.0 + fposmod(i * 29.0 + cos(t * 0.9 + i) * 12, 110)
				var gl := 0.5 + 0.5 * sin(t * 3 + i * 1.3)
				draw_circle(Vector2(px2, py2), 3, Color(acc, 0.12 * gl))
				draw_rect(Rect2(px2, py2, 1, 1), Color(acc, 0.4 + 0.6 * gl))
		"lair":
			for i in 6:
				var fx2 := fposmod(i * 70.0 + t * (6.0 + i), VW + 120) - 60
				ell(Vector2(fx2, 92 + (i % 3) * 14), Vector2(50, 6), Color(0.8, 0.7, 1.0, 0.08))
		"cave":
			for i in 8:
				var dy := fposmod(t * 40.0 + i * 37, 120)
				var dx := float((i * 61 + 20) % VW)
				draw_rect(Rect2(dx, dy, 1, 2), Color(acc, 0.5 * (1.0 - dy / 120.0)))
		"tower":
			for i in 16:
				var mx := fposmod(i * 37.0 + t * 3.0, VW)
				var my := fposmod(i * 53.0 + sin(t * 0.6 + i) * 6 - t * 2.0, 130)
				draw_rect(Rect2(mx, my, 1, 1), Color(acc, 0.35))
		"ash":
			for i in 28:
				var ax := fposmod(i * 29.0 - t * (8.0 + i % 5) + sin(t + i) * 6, VW)
				var ay := fposmod(i * 41.0 + t * (10.0 + i % 7), 180)
				draw_rect(Rect2(ax, ay, 1, 1), Color("#ffb060") if i % 3 == 0 else Color(0.6, 0.55, 0.5, 0.7))
		"snow":
			for i in 40:
				var sx := fposmod(i * 37.0 + sin(t * 0.8 + i) * 10 + t * 6.0, VW)
				var sy := fposmod(i * 47.0 + t * (14.0 + i % 6 * 3), 180)
				draw_rect(Rect2(sx, sy, 1 + i % 2, 1 + i % 2), Color(1, 1, 1, 0.85))
		"ruins":
			for i in 12:
				var rx := fposmod(i * 53.0 + sin(t * 0.5 + i) * 14, VW)
				var ry := fposmod(130.0 - t * (4.0 + i % 4) + i * 31, 140)
				draw_rect(Rect2(rx, ry, 1, 1), Color(acc, 0.7))
	# виньетка
	for i in 6:
		var a2 := 0.07 * (6 - i) / 6.0
		draw_rect(Rect2(0, 0, VW, 2 + i * 2), Color(0, 0, 0, a2))
		draw_rect(Rect2(0, 0, 3 + i * 3, VH), Color(0, 0, 0, a2))
		draw_rect(Rect2(VW - 3 - i * 3, 0, 3 + i * 3, VH), Color(0, 0, 0, a2))


# ---------- спрайтовые эффекты (Pocket Battle VFX, CC0) ----------
const HERO_CAST := Vector2(104, 98)
const HERO_HIT := Vector2(88, 112)
const ENEMY_C := Vector2(232, 74)


func vfx_meta(id: String) -> Dictionary:
	if VFX_META.is_empty():
		var d = JSON.parse_string(FileAccess.get_file_as_string("res://fx/pbv/fx.json"))
		if d is Dictionary:
			for e in d["effects"]:
				VFX_META[e["id"]] = e
	return VFX_META.get(id, {})


func vfx_texture(id: String, light: bool) -> Texture2D:
	var key := id + (".light" if light else "")
	if not vfx_tex.has(key):
		var path := "res://fx/pbv/%s.png" % key
		vfx_tex[key] = load(path) if ResourceLoader.exists(path) else null
	return vfx_tex[key]


func vfx(id: String, pos: Vector2, extra := {}) -> void:
	var m := vfx_meta(id)
	if m.is_empty():
		return
	var v := {"id": id, "p": pos, "t": t + float(extra.get("delay", 0.0)), "sc": float(extra.get("sc", 1.0))}
	if extra.has("to"):
		v["to"] = extra["to"]
	var natural: float = float(m["frames"]) / float(m["fps"])
	v["d"] = float(extra.get("d", natural)) + float(extra.get("delay", 0.0))
	v["d"] -= float(extra.get("delay", 0.0))
	vfxs.append(v)


func draw_vfx(ci: CanvasItem, light: bool) -> void:
	if state != BATTLE:
		return
	for v in vfxs:
		var el: float = t - float(v["t"])
		if el < 0.0 or el > float(v["d"]):
			continue
		var m := vfx_meta(v["id"])
		var tex := vfx_texture(v["id"], light)
		if tex == null:
			continue
		var fw: int = m["frameW"]
		var fh: int = m["frameH"]
		var cols: int = m["sheet"]["columns"]
		var nf: int = m["frames"]
		var fi := int(el * float(m["fps"]))
		var kind: String = m["kind"]
		if m["loop"] or kind == "projectile":
			fi = fi % nf
		elif float(v["d"]) > float(nf) / float(m["fps"]) + 0.01:
			# растянутый одноразовый эффект: проигрываем медленнее
			fi = int(el / float(v["d"]) * nf)
		fi = clampi(fi, 0, nf - 1)
		var src := Rect2((fi % cols) * fw, (fi / cols) * fh, fw, fh)
		var anc := Vector2(m["anchor"][0], m["anchor"][1])
		var pos: Vector2 = v["p"]
		var sc := Vector2(v["sc"], v["sc"])
		var ang := 0.0
		var alpha := 1.0
		if v.has("to"):
			var to: Vector2 = v["to"]
			var dv := to - pos
			var left := dv.x < 0
			if kind == "projectile":
				var q := clampf(el / float(v["d"]), 0.0, 1.0)
				q = q * q * (3.0 - 2.0 * q) * 0.35 + q * 0.65
				pos = pos.lerp(to, q) + Vector2(0, -sin(q * PI) * 10.0)
				if q > 0.9:
					alpha = (1.0 - q) * 10.0
			elif kind == "beam" or kind == "rush":
				var reach := float(fw) - anc.x - 6.0
				sc.x *= dv.length() / maxf(1.0, reach)
			ang = dv.angle()
			if left:
				sc.x = -sc.x
				ang = (-dv).angle()
		elif float(v["d"]) < float(nf) / float(m["fps"]) - 0.01 or m["loop"]:
			var rest := float(v["d"]) - el
			alpha = clampf(rest / 0.2, 0.0, 1.0)
		ci.draw_set_transform(pos, ang, sc)
		ci.draw_texture_rect_region(tex, Rect2(-anc, Vector2(fw, fh)), src, Color(1, 1, 1, alpha) if not light else Color(alpha, alpha, alpha, alpha))
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func vfx_shots() -> void:
	await wait(0.5)
	start_game(false)
	dlg_active = false
	lvl = 20
	goto(Vector2i(30, 26))
	battle_zone = "forest"
	enter_battle("fox", 6, false)
	await wait(1.3)
	dlg_active = false
	var i := 0
	for el in ["fire", "water", "nature", "storm", "stone", "dark", "light"]:
		vfxs.clear()
		spell_fx(el, true)
		await wait(0.2)
		await snap("v%d_%s_a" % [i, el])
		await wait(0.25)
		await snap("v%d_%s_b" % [i, el])
		await wait(0.5)
		i += 1
	for b in ["sword", "axe", "dagger"]:
		vfxs.clear()
		equip["weapon"] = gear_from_id({"sword": "sword", "axe": "pike", "dagger": "dagger"}[b])
		equip["weapon"]["base"] = b
		attack_fx()
		hit_enemy(12, b == "axe", "none")
		await wait(0.12)
		await snap("v%d_atk_%s" % [i, b])
		await wait(0.5)
		i += 1
	vfxs.clear()
	spell_fx("fire", false)
	await wait(0.4)
	await snap("v%d_enemy_fire" % i)
	await wait(0.4)
	vfxs.clear()
	heal_fx(20, 0)
	await wait(0.4)
	await snap("v%d_heal" % (i + 1))
	await wait(0.6)
	vfxs.clear()
	enemy_die_fx()
	await wait(0.3)
	await snap("v%d_die" % (i + 2))
	get_tree().quit()


# ---------- реплики монстров ----------
func try_bark(chance: float) -> void:
	if enemy.is_empty() or enemy_gone or randf() > chance:
		return
	var sp: String = enemy["sp"]
	var lines: Array = D.BARKS.get(sp, [])
	if lines.is_empty() or (not bark.is_empty() and t - float(bark["t"]) < 2.5):
		return
	var i := randi() % lines.size()
	bark = {"s": lines[i], "t": t}
	if not known.has("bark:%s:%d" % [sp, i]):
		known["bark:%s:%d" % [sp, i]] = true
		stats["barks"] = stats.get("barks", 0) + 1


func spell_eff(sd: Dictionary) -> int:
	var el: String = sd.get("el", "")
	if el == "" or not D.ELEM.has(el) or int(sd.get("pow", 0)) <= 0 or enemy.is_empty():
		return 0
	if known.has(enemy["sp"] + ":" + enemy["el"] + ":" + el):
		return 2
	var m := D.mult(el, enemy["el"])
	return 1 if m > 1.01 else (-1 if m < 0.99 else 0)


func bact_desc(i: int) -> String:
	match i:
		0:
			return "Выстрел из лука. Урон от ЛОВ." if is_ranged() else "Удар оружием. Урон от СИЛ."
		1:
			return "Заклинания школ. MP %d/%d, сила от ИНТ." % [mp, max_mp()]
		2:
			return "Зелья, бомбы, лакомства для приручения."
		3:
			return "ПАРИРОВАНИЕ! Блок замаха и контрудар." if enemy["charging"] else "Половина урона, копит ярость."
		4:
			return "Попытка сбежать. Босс не отпустит." if enemy["boss"] else "Попытка сбежать из боя."
		5:
			return "Ярость готова: сокрушительный удар!" if rage >= 100.0 else "Ярость %d/100 — копится в бою." % int(rage)
	return ""


func draw_intent(at: Vector2) -> void:
	var pu := 0.5 + 0.5 * sin(t * 9.0)
	var s2 := "ЗАМАХ!"
	var w := font.get_string_size(s2, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x + 22
	var r := Rect2(roundf(clampf(at.x - w / 2, 168, 314 - w)), roundf(at.y - 14 - pu * 2), w, 13)
	draw_rect(r.grow(1), INK)
	draw_rect(r, Color("#c83030").lerp(Color("#ff6040"), pu))
	draw_colored_polygon(PackedVector2Array([Vector2(at.x - 3, r.end.y), Vector2(at.x + 3, r.end.y), Vector2(at.x, r.end.y + 4)]), Color("#c83030").lerp(Color("#ff6040"), pu))
	draw_circle(r.position + Vector2(8, 6.5), 4.5, Color("#ffe060"))
	draw_rect(Rect2(r.position + Vector2(7, 3), Vector2(2, 4)), INK)
	draw_rect(Rect2(r.position + Vector2(7, 8), Vector2(2, 2)), INK)
	txt(r.position + Vector2(15, 10), s2, 8, Color.WHITE)


func draw_bark() -> void:
	if bark.is_empty() or enemy.is_empty() or t - float(bark["t"]) > 1.9:
		return
	var a := clampf((1.9 - (t - float(bark["t"]))) / 0.25, 0.0, 1.0)
	var tw := font.get_string_size(bark["s"], HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x + 10
	var x := clampf(232 - tw / 2.0, 166, 314 - tw)
	var r := Rect2(x, 4, tw, 14)
	draw_rect(r.grow(1), Color(0.1, 0.08, 0.14, a))
	draw_rect(r, Color(1, 0.98, 0.92, a))
	draw_colored_polygon(PackedVector2Array([Vector2(228, 18), Vector2(238, 18), Vector2(232, 24)]), Color(1, 0.98, 0.92, a))
	txt(Vector2(x + 5, 14), bark["s"], 8, Color(0.16, 0.12, 0.2, a))


# ---------- прочность ----------
func wear_gear() -> void:
	if auto and randf() < 0.7:
		return
	for sl in equip:
		var g: Dictionary = equip[sl]
		if g.is_empty() or not g.has("dur") or int(g["dur"]) <= 0:
			continue
		if randf() < (0.3 if sl == "weapon" else 0.1):
			g["dur"] = int(g["dur"]) - 1
			if int(g["dur"]) == 0:
				show_toast("%s сломалось! Почини ремнабором (Крафт)." % g["name"])
			elif int(g["dur"]) * 5 == int(g["mdur"]):
				show_toast("%s почти сломано." % g["name"])


func last_ammo_ok() -> bool:
	return stats.get("arrows", 0) > 0 and last_act == "attack"


# ---------- крафт ----------
func wb_list() -> Array:
	if wb_book:
		var bl: Array = ["#back"]
		for k in all_recipes():
			if rcp_known(k):
				bl.append({"rc": k})
		return bl
	var l: Array = ["#do", "#clear", "#book"]
	for i in gear.size():
		l.append({"g": i})
	var ids := inv.keys().filter(func(id): return not (D.ITEMS[id].get("kind", "") in ["key", "bag"]))
	ids.sort_custom(func(a, b): return item_rank(a) < item_rank(b) or (item_rank(a) == item_rank(b) and a < b))
	for id in ids:
		l.append({"i": id})
	return l


func ref_ok(rf: Dictionary) -> bool:
	if rf.has("g"):
		return int(rf["g"]) >= 0 and int(rf["g"]) < gear.size()
	return rf.has("i") and inv.get(rf["i"], 0) > 0


func ref_name(rf: Dictionary) -> String:
	if rf.has("g"):
		var g: Dictionary = gear[int(rf["g"])]
		return g["name"]
	return D.ITEMS[rf["i"]]["name"]


func ref_icon(rf: Dictionary) -> Texture2D:
	return gear_icon(gear[int(rf["g"])]) if rf.has("g") else item_icon(rf["i"])


func craft_pick(rf) -> void:
	if rf is Dictionary and rf.has("rc"):
		book_place(rf["rc"])
		return
	if rf is String:
		if rf == "#do":
			craft_do()
		elif rf == "#book":
			wb_book = true
			menu_sel = 0
			music.play_sfx("select")
		elif rf == "#back":
			wb_book = false
			menu_sel = 0
			music.play_sfx("cursor")
		else:
			craft_a = {}
			craft_b = {}
			music.play_sfx("cursor")
		return
	var r: Dictionary = rf
	if craft_a.is_empty() or (not craft_b.is_empty() and craft_a == r):
		craft_a = r
	elif craft_a == r and r.has("g"):
		show_toast("Это та же самая вещь")
		return
	elif craft_a == r and inv.get(r["i"], 0) < 2:
		show_toast("Нужно две штуки: " + D.ITEMS[r["i"]]["name"])
		return
	else:
		craft_b = r
	music.play_sfx("select")
	if not craft_a.is_empty() and not craft_b.is_empty():
		menu_sel = 0


func craft_preview() -> Dictionary:
	var pv := craft_preview_raw()
	if not pv.is_empty() and pv["k"] != "none" and pv["k"] != "repair" and home_up.has("bench") and HOME.has_point(ptile):
		pv["ch"] = minf(0.95, float(pv["ch"]) + 0.15)
		pv["bench"] = true
		if pv.get("key", "") == BRIDGE_CANDLE_RECIPE and is_master_peace() and q(BRIDGE_LANTERN_ID) == 1 and flags.has("bridge_lantern_recipe") and not flags.has("bridge_lantern_clue"):
			pv["ch"] = 1.0
			pv["bench"] = false
			pv["note"] = "По рецепту Ганны. Одну свечу отнеси к переправе."
	return pv


func craft_preview_raw() -> Dictionary:
	if craft_a.is_empty() or craft_b.is_empty() or not ref_ok(craft_a) or not ref_ok(craft_b):
		return {}
	if craft_a == craft_b and (craft_a.has("g") or inv.get(craft_a.get("i", ""), 0) < 2):
		return {}
	var a := craft_a
	var b := craft_b
	if a.has("i") and b.has("g"):
		var tmp := a
		a = b
		b = tmp
	if a.has("i") and b.has("i"):
		var ids := [a["i"], b["i"]]
		ids.sort()
		var key := "%s+%s" % ids
		if D.COMBINE.has(key):
			var c: Array = D.COMBINE[key]
			var pv := {"k": "combine", "key": key, "out": c[0], "n": int(c[1]), "ch": float(c[2]), "name": D.ITEMS[c[0]]["name"] + ("" if int(c[1]) == 1 else " ×%d" % int(c[1])),
				"note": "Рецепт из книги. При неудаче оба ингредиента пропадут."}
			if not rcp_known(key):
				pv["hidden"] = true
				if known.has("rcph:" + key):
					pv["name"] = "??? (что-то получается)"
					pv["note"] = "Ты уже пробовал это сочетание — что-то почти вышло. Ещё попытка?"
				else:
					pv["name"] = "??? (эксперимент)"
					pv["note"] = "Неизвестное сочетание. Может выйти что-то полезное — а может, всё пропадёт."
			return pv
		return {"k": "experiment", "ch": 0.2, "hidden": true, "name": "??? (эксперимент)", "note": "Неизвестное сочетание. Может выйти что-то полезное — а может, всё пропадёт."}
	if a.has("g") and b.has("i"):
		var g: Dictionary = gear[int(a["g"])]
		var it: String = b["i"]
		if it == "repairkit":
			return {"k": "repair", "ch": 1.0, "name": g["name"] + " (починка)", "note": "Прочность станет %d/%d." % [int(g["mdur"]), int(g["mdur"])]}
		for gc in D.GEAR_COMBINE.get(it, []):
			if g["base"] == gc[0] and int(g["r"]) >= int(gc[1]) and int(g["r"]) <= int(gc[2]):
				var gk := "g:%s>%s" % [it, gc[3]]
				var gpv := {"k": "gearc", "key": gk, "out": gc[3], "ch": float(gc[4]), "name": D.ITEMS[gc[3]]["name"], "note": "Рецепт из книги. При неудаче материал пропадёт, а вещь может потерять прочность."}
				if not rcp_known(gk):
					gpv["hidden"] = true
					gpv["name"] = "??? (что-то получается)" if known.has("rcph:" + gk) else "??? (эксперимент)"
					gpv["note"] = "Неизвестное сочетание вещи и материала. Риск: материал пропадёт, вещь может пострадать."
				return gpv
		if D.MAT_UPGRADE.has(it):
			var mu: Array = D.MAT_UPGRADE[it]
			var fit: bool = g["base"] in mu[2]
			var ch := (0.6 if fit else 0.15) - 0.08 * int(g.get("upg", 0))
			ch = maxf(0.05, ch)
			var what := ""
			var st0: String = mu[0]
			if st0 == "all":
				what = "+%d ко всем характеристикам" % int(mu[1])
			elif st0.begins_with("el:"):
				what = "стихия %s, +%d атаки" % [D.ELEM[st0.substr(3)][0], int(mu[1])]
			else:
				what = "+%d %s" % [int(mu[1]), D.STAT_LABEL[st0]]
			return {"k": "upgrade", "ch": ch, "fit": fit, "name": "%s +%d (%s)" % [g["name"].split(" +")[0], int(g.get("upg", 0)) + 1, what],
				"note": ("Подходящий материал. Каждое улучшение снижает прочность и шанс." if fit else "НЕПОДХОДЯЩИЙ материал: велик риск развалить вещь!")}
		return {"k": "none", "ch": 0.0, "name": "Не сочетается", "note": "Эту вещь нельзя улучшить таким предметом."}
	var g1: Dictionary = gear[int(a["g"])]
	var g2: Dictionary = gear[int(b["g"])]
	if g1["base"] == g2["base"]:
		return {"k": "reforge", "ch": 0.5, "name": "Перековка: " + D.BASES[g1["base"]]["n"], "note": "Новая вещь уровня %d, может стать редче. При неудаче худшая из двух сгорит." % (maxi(int(g1["ilvl"]), int(g2["ilvl"])) + 1)}
	return {"k": "salvage", "ch": 0.45, "name": "Разборка на материалы", "note": "Разные вещи не соединить — можно разобрать на руду, кожу и суки (45%)."}


func craft_do() -> void:
	var pv := craft_preview()
	if pv.is_empty():
		show_toast("Положи две вещи: выбери их в списке (Z)")
		music.play_sfx("miss")
		return
	if pv["k"] == "none":
		show_toast("Не сочетается")
		music.play_sfx("miss")
		return
	var a := craft_a
	var b := craft_b
	if a.has("i") and b.has("g"):
		var tmp := a
		a = b
		b = tmp
	if pv.has("out"):
		var consumed := {}
		for part in [a, b]:
			if part.has("i"):
				var id: String = part["i"]
				consumed[id] = int(consumed.get(id, 0)) + 1
		if not craft_space(consumed, pv["out"], int(pv.get("n", 1)), 1 if a.has("g") else 0):
			show_toast("Освободи место в сумках")
			music.play_sfx("miss")
			return
	var ok := randf() < float(pv["ch"])
	var msg := ""
	match pv["k"]:
		"combine":
			remove_item(a["i"])
			remove_item(b["i"])
			if ok:
				add_item(pv["out"], int(pv["n"]))
				msg = "Получено: " + D.ITEMS[pv["out"]]["name"] + ("" if int(pv["n"]) == 1 else " ×%d" % int(pv["n"]))
				msg += learn_recipe(pv["key"])
				if D.ITEMS[pv["out"]].get("kind", "") == "goods":
					stats["goods_made"] = stats.get("goods_made", 0) + int(pv["n"])
					gain_cxp(4 + int(D.ITEMS[pv["out"]]["price"]) / 10)
			elif pv.get("hidden", false):
				known["rcph:" + pv["key"]] = true
				msg = "Не вышло… но это сочетание явно что-то даёт!"
			else:
				msg = "Не вышло… ингредиенты испорчены."
		"experiment":
			remove_item(a["i"])
			remove_item(b["i"])
			if ok:
				var got: String = ["potion", "ether", "bomb", "antidote", "feather", "arrow", "hipotion", "herb"].pick_random()
				add_item(got, 3 if got == "arrow" else 1)
				msg = "Эксперимент удался: " + D.ITEMS[got]["name"] + "!"
			else:
				msg = "Пш-ш-ш! Эксперимент провалился, всё пропало."
		"repair":
			var g0: Dictionary = gear[int(a["g"])]
			g0["dur"] = g0["mdur"]
			remove_item("repairkit")
			msg = "Починено: " + g0["name"]
		"gearc":
			var gi := int(a["g"])
			remove_item(b["i"])
			if ok:
				gear.remove_at(gi)
				add_item(pv["out"])
				msg = "Создано: " + D.ITEMS[pv["out"]]["name"] + "!" + learn_recipe(pv["key"])
			else:
				if pv.get("hidden", false):
					known["rcph:" + pv["key"]] = true
				var g3: Dictionary = gear[gi]
				if randf() < 0.3:
					g3["dur"] = maxi(0, int(g3["dur"]) - int(g3["mdur"]) * 3 / 10)
				msg = "Не получилось. Материал испорчен."
		"upgrade":
			var gi2 := int(a["g"])
			var g4: Dictionary = gear[gi2]
			var mu: Array = D.MAT_UPGRADE[b["i"]]
			remove_item(b["i"])
			if ok:
				var st0: String = mu[0]
				var amt := int(mu[1])
				if st0 == "all":
					for k in ["str", "agi", "int"]:
						g4["st"][k] = int(g4["st"].get(k, 0)) + amt
				elif st0.begins_with("el:"):
					g4["el"] = st0.substr(3)
					g4["st"]["atk"] = int(g4["st"].get("atk", 0)) + amt
				else:
					g4["st"][st0] = int(g4["st"].get(st0, 0)) + amt
				g4["upg"] = int(g4.get("upg", 0)) + 1
				g4["dur"] = maxi(1, int(g4["dur"]) - int(g4["mdur"]) / 10)
				g4["name"] = String(g4["name"]).split(" +")[0] + " +%d" % int(g4["upg"])
				g4["price"] = int(g4["price"]) + 10 * int(g4["upg"])
				msg = "Улучшено: " + g4["name"]
			elif not pv["fit"] and randf() < 0.3:
				gear.remove_at(gi2)
				msg = "Трах! %s развалилась на куски." % g4["name"]
			else:
				var loss: int = int(g4["mdur"]) * (40 if not pv["fit"] else 25) / 100
				if pv["fit"] and randf() < 0.5:
					loss = 0
				g4["dur"] = maxi(0, int(g4["dur"]) - loss)
				msg = "Не вышло. " + ("Прочность −%d." % loss if loss > 0 else "Материал пропал.")
		"reforge":
			var i1 := int(a["g"])
			var i2 := int(b["g"])
			var ga: Dictionary = gear[i1]
			var gb: Dictionary = gear[i2]
			if ok:
				var nr := maxi(int(ga["r"]), int(gb["r"]))
				if randf() < 0.3:
					nr = mini(4, nr + 1)
				var ng := make_gear(ga["base"], maxi(int(ga["ilvl"]), int(gb["ilvl"])) + 1, nr)
				for ix in [maxi(i1, i2), mini(i1, i2)]:
					gear.remove_at(ix)
				gear.append(ng)
				msg = "Перековано: [%s] %s" % [D.RAR[nr][0], ng["name"]]
			else:
				var worse := i1 if gear_score(ga) < gear_score(gb) else i2
				msg = "Перековка сорвалась: %s сгорела." % gear[worse]["name"]
				gear.remove_at(worse)
		"salvage":
			var j1 := int(a["g"])
			var j2 := int(b["g"])
			for ix in [maxi(j1, j2), mini(j1, j2)]:
				gear.remove_at(ix)
			if ok:
				var got2: Array = [["ore", 2], ["leather_mat", 1], ["branch", 2], ["ore", 1]].pick_random()
				add_item(got2[0], int(got2[1]))
				msg = "Разобрано: %s ×%d" % [D.ITEMS[got2[0]]["name"], int(got2[1])]
			else:
				msg = "Разобрать не вышло — одни обломки."
	if ok:
		stats["crafted2"] = stats.get("crafted2", 0) + 1
		if D.ITEMS.has(String(pv.get("out", ""))):
			last_craft = String(pv["out"])
		music.play_sfx("levelup")
	else:
		stats["craftfail"] = stats.get("craftfail", 0) + 1
		music.play_sfx("miss")
	craft_a = {}
	craft_b = {}
	menu_sel = 0
	show_toast(msg)


func draw_wb(lst: Array, X: float) -> void:
	if wb_book:
		draw_list(lst, X, func(rf): return craft_label(rf), func(rf): return craft_right(rf), 28, 284)
		var sel0 = lst[mini(menu_sel, lst.size() - 1)]
		var bd := "Книга рецептов: записаны %d из %d. Новые рецепты открываются удачными опытами на верстаке и записками ремесленника." % [rcp_count(), all_recipes().size()]
		if sel0 is Dictionary:
			bd = rcp_label(sel0["rc"]) + ". Z — разложить ингредиенты на верстаке."
		draw_desc(bd)
		return
	draw_list(lst, X, func(rf): return craft_label(rf), func(rf): return craft_right(rf), 28, 162)
	var px := 182.0
	chip.bg_color = Color("#342b3b")
	chip.draw(get_canvas_item(), Rect2(px, 28, 124, 108))
	draw_texture_rect(painted.garden_prop("wbench"), Rect2(px + 101, 30, 17, 17), false)
	txt(Vector2(px + 6, 40), "Верстак", 9, Color("#e7bd77"))
	var sl := [craft_a, craft_b]
	for i in 2:
		var y := 46.0 + i * 22
		var rf: Dictionary = sl[i]
		slot_box(Vector2(px + 6, y), ref_icon(rf) if (not rf.is_empty() and ref_ok(rf)) else null, int(gear[int(rf["g"])]["r"]) if (rf.has("g") and ref_ok(rf)) else 0, false, 18.0)
		var nm := ref_name(rf) if (not rf.is_empty() and ref_ok(rf)) else ("— первая вещь —" if i == 0 else "— вторая вещь —")
		var lines := wrap_text(nm, 92, 7)
		for li in mini(2, lines.size()):
			txt(Vector2(px + 28, y + 8 + li * 8), lines[li], 7, PAPER if not rf.is_empty() else Color("#c1aab8"))
		if i == 0:
			txt(Vector2(px + 12, y + 30), "+", 9, Color("#e7bd77"))
	draw_line(Vector2(px + 6, 92), Vector2(px + 118, 92), Color("#665365"))
	var pv := craft_preview()
	if not pv.is_empty():
		var ch := float(pv["ch"])
		var cc := Color("#c2d5a5") if ch >= 0.6 else (Color("#e7bd77") if ch >= 0.3 else Color("#ffb5a9"))
		if pv.get("hidden", false):
			cc = Color("#e7bd77")
		txt(Vector2(px + 6, 102), "→ " + ("✗" if pv["k"] == "none" else ("?" if pv.get("hidden", false) else "%d%%" % roundi(ch * 100))) + ("  верстак +15%" if pv.get("bench", false) else ""), 9, cc)
		var l2 := wrap_text(pv["name"], 110, 7)
		for li in mini(2, l2.size()):
			txt(Vector2(px + 6, 113 + li * 8), l2[li], 7, PAPER)
	var sel = lst[mini(menu_sel, lst.size() - 1)]
	var help := "Выбери две вещи (Z) и нажми «Соединить». Почти всё сочетается, но крафт может провалиться."
	if not pv.is_empty():
		help = pv["note"]
	if sel is Dictionary and sel.has("g") and ref_ok(sel):
		var g: Dictionary = gear[int(sel["g"])]
		help = "%s · прочность %d/%d%s. " % [g["name"], int(g.get("dur", 0)), int(g.get("mdur", 0)), (" · улучшений %d" % int(g.get("upg", 0))) if int(g.get("upg", 0)) > 0 else ""] + help
	draw_desc(help)


func craft_label(rf) -> String:
	if rf is Dictionary and rf.has("rc"):
		var lb := rcp_label(rf["rc"])
		return lb if lb.length() <= 44 else lb.substr(0, 43) + "…"
	if rf is String:
		return {"#do": "⚒ Соединить", "#clear": "✕ Очистить верстак", "#book": "≡ Книга рецептов (%d/%d)" % [rcp_count(), all_recipes().size()], "#back": "← Назад к верстаку"}[rf]
	var r: Dictionary = rf
	if not ref_ok(r):
		return "—"
	var mark := "● " if (r == craft_a or r == craft_b) else ""
	var nm := mark + ref_name(r)
	return nm if nm.length() <= 22 else nm.substr(0, 21) + "…"


func craft_right(rf) -> String:
	if rf is Dictionary and rf.has("rc"):
		return "%d%%" % roundi(rcp_chance(rf["rc"]) * 100)
	if rf is String:
		return ""
	var r: Dictionary = rf
	if not ref_ok(r):
		return ""
	if r.has("g"):
		var g: Dictionary = gear[int(r["g"])]
		return "%d/%d" % [int(g.get("dur", 0)), int(g.get("mdur", 0))]
	return "×%d" % int(inv[r["i"]])


# ---------- дом ----------
func build_home_room() -> void:
	var o := HOME.position
	for y in HOME.size.y:
		for x in HOME.size.x:
			var edge := x == 0 or y == 0 or x == HOME.size.x - 1 or y == HOME.size.y - 1
			map[o.y + y][o.x + x] = "Y" if edge else "d"
	map[o.y][o.x + 2] = "N"
	map[o.y][o.x + 11] = "N"
	map[o.y + 1][o.x + 1] = "b"
	map[o.y + 2][o.x + 1] = "b"
	map[o.y + 1][o.x + 4] = "z"
	map[o.y + 1][o.x + 7] = "j"
	map[o.y + 8][o.x + 7] = "e"
	if home_up.has("oven"):
		map[o.y + 1][o.x + 12] = "K"
	if home_up.has("bench"):
		map[HOME_BENCH.y][HOME_BENCH.x] = "V"
	if home_up.has("garden"):
		for gp in [Vector2i(1, 6), Vector2i(2, 6), Vector2i(1, 7), Vector2i(2, 7)]:
			map[o.y + gp.y][o.x + gp.x] = "G"
	if home_up.has("map"):
		map[o.y][o.x + 5] = "M"
	if home_up.has("trophy"):
		map[o.y][o.x + 9] = "Q"
	build_plot()


func sleep_home() -> void:
	new_day()
	rested = 6
	fed = home_up.has("oven")
	hp = max_hp()
	mp = max_mp()
	hst.clear()
	home_pt = HOME_BED
	fade_t = t
	stats["slept"] = stats.get("slept", 0) + 1
	save_game()
	music.play_sfx("heal")
	say(["Ты сладко выспался в родной кровати. Наступил день %d." % day + (" Грядки подросли." if not beds.is_empty() else ""), "Бодрость: +10% к урону и опыту на 6 боёв." + ("\nСытный ужин из печи: +20% здоровья." if fed else ""), "Силы восстановлены. Игра сохранена."])


func harvest() -> void:
	if crop <= 0:
		say("Грядка зеленеет. Урожай поспевает каждые 4 победы (сейчас %d/4)." % crop_wins)
		return
	var got := {}
	for i in crop:
		var id: String = ["herb", "herb", "petal", "cap", "herb"].pick_random()
		got[id] = got.get(id, 0) + 1
		add_item(id)
	crop = 0
	music.play_sfx("coin")
	var parts := []
	for id in got:
		parts.append("%s ×%d" % [D.ITEMS[id]["name"], got[id]])
	say("Собран урожай: " + ", ".join(parts) + ".")


func stash_cap() -> int:
	return 60 if home_up.has("bigchest") else 24


func stash_used() -> int:
	return stash_gear.size() + stash.size()


func open_home_shop(kind: String) -> void:
	shop_kind = kind
	shop_open = true
	shop_sel = 0
	shop_mode = 0
	music.play_sfx("select")


func home_shop_list() -> Array:
	var o: Array = []
	if shop_kind == "peddler":
		for i in (cur_ped.get("stock", []) as Array).size():
			o.append({"pd": i})
		return o
	if shop_kind == "stash":
		if shop_mode == 0:
			for i in stash_gear.size():
				o.append({"sg": i})
			for id in stash:
				o.append({"si": id})
		else:
			for i in gear.size():
				o.append({"pg": i})
			for id in inv:
				if D.ITEMS[id].get("kind", "") != "key":
					o.append({"pi": id})
		return o
	if shop_mode == 0:
		for k in HOME_UPS:
			if HOME_UPS[k].get("master", false) and not is_master():
				continue
			o.append({"up": k})
	elif home_up.has("map"):
		for v in TRAVEL:
			if v != "brod" and known.has("zone:" + TRAVEL[v][0]):
				o.append({"go": v})
	return o


func home_shop_pick(c: Dictionary) -> void:
	if c.has("pd"):
		var stock: Array = cur_ped["stock"]
		var e: Dictionary = stock[c["pd"]]
		if gold < int(e["p"]):
			show_toast("Не хватает монет")
			music.play_sfx("miss")
			return
		if e.has("g"):
			if not add_gear(e["g"]):
				show_toast("Сумки полны")
				return
		else:
			if bag_full():
				show_toast("Сумки полны")
				return
			add_item(e["id"])
		gold -= int(e["p"])
		stock.remove_at(c["pd"])
		stats["peddler_buy"] = stats.get("peddler_buy", 0) + 1
		if e.has("set"):
			stats["peddler_set"] = stats.get("peddler_set", 0) + 1
			music.play_sfx("levelup")
			show_toast("Вещь из комплекта: " + str(e["g"]["name"]) + "!")
		else:
			music.play_sfx("coin")
			show_toast("Куплено: " + (str(e["g"]["name"]) if e.has("g") else str(D.ITEMS[e["id"]]["name"])))
		return
	if c.has("sg"):
		if bag_full():
			show_toast("Сумки полны")
			return
		gear.append(stash_gear[c["sg"]])
		stash_gear.remove_at(c["sg"])
	elif c.has("si"):
		var id: String = c["si"]
		add_item(id, int(stash[id]))
		stash.erase(id)
	elif c.has("pg"):
		if stash_used() >= stash_cap():
			show_toast("Сундук полон")
			return
		stash_gear.append(gear[c["pg"]])
		gear.remove_at(c["pg"])
	elif c.has("pi"):
		var id2: String = c["pi"]
		if not stash.has(id2) and stash_used() >= stash_cap():
			show_toast("Сундук полон")
			return
		stash[id2] = stash.get(id2, 0) + int(inv[id2])
		inv.erase(id2)
	elif c.has("up"):
		var k: String = c["up"]
		var u: Dictionary = HOME_UPS[k]
		if home_up.has(k):
			show_toast("Уже есть")
			return
		if rank() < int(u.get("rank", 0)):
			show_toast("Нужен ранг «%s»" % D.RANKS[int(u["rank"])])
			music.play_sfx("miss")
			return
		if gold < int(u["price"]):
			show_toast("Не хватает монет")
			music.play_sfx("miss")
			return
		gold -= int(u["price"])
		home_up[k] = true
		build_home_room()
		compute_keys()
		music.play_sfx("levelup")
		show_toast("Куплено для дома: " + u["name"])
		return
	elif c.has("go"):
		if gold < 15:
			show_toast("Нужно 15 монет")
			return
		gold -= 15
		shop_open = false
		shop_kind = ""
		do_warp([TRAVEL[c["go"]][1], "down"])
		return
	music.play_sfx("select")


func home_row(c: Dictionary) -> Array:
	if c.has("pd"):
		var e: Dictionary = cur_ped["stock"][c["pd"]]
		var pr := "%d мон." % int(e["p"])
		if e.has("g"):
			var g: Dictionary = e["g"]
			var col := rar_col(int(g["r"])) if gold >= int(e["p"]) else Color("#a098b0")
			if e.has("set"):
				col = Color("#1e8a3a") if int(t * 3) % 2 == 0 or gold < int(e["p"]) else Color("#30b050")
			return [("◆ " if e.has("set") else "") + str(g["name"]), "ур.%d  %s" % [g["ilvl"], pr], gear_icon(g), 5 if e.has("set") else int(g["r"]), col]
		return [D.ITEMS[e["id"]]["name"], pr, item_icon(e["id"]), 2, INK if gold >= int(e["p"]) else Color("#a098b0")]
	if c.has("sg") or c.has("pg"):
		var g: Dictionary = stash_gear[c["sg"]] if c.has("sg") else gear[c["pg"]]
		return [g["name"], "ур.%d" % g["ilvl"], gear_icon(g), int(g["r"]), rar_col(int(g["r"]))]
	if c.has("si") or c.has("pi"):
		var id: String = c["si"] if c.has("si") else c["pi"]
		var n: int = stash[id] if c.has("si") else inv[id]
		return [D.ITEMS[id]["name"], "×%d" % n, item_icon(id), 1, INK]
	if c.has("up"):
		var u: Dictionary = HOME_UPS[c["up"]]
		var own := home_up.has(c["up"])
		var ic: Array = {"bench": ["kit", "#9a8070"], "garden": ["mat", "#60b050"], "oven": ["bowl", "#e8c070"], "bigchest": ["bag", "#c8a060"],
			"map": ["feather", "#e8e0d0"], "trophy": ["gem", "#e8b830"], "hive": ["potion", "#e8a020"], "coop": ["orb", "#f8f0e0"],
			"land1": ["mat", "#7a5030"], "land2": ["mat", "#7a5030"]}[c["up"]]
		return [u["name"], "✓ есть" if own else "%d мон." % int(u["price"]), icon_tex(ic[0], Color(ic[1])), 3 if own else 1,
			Color("#1e7a2a") if own else (INK if gold >= int(u["price"]) else Color("#a098b0"))]
	var v: String = c["go"]
	return ["→ " + TRAVEL[v][0] + " (к целительнице)", "15 мон.", icon_tex("feather", Color("#e8e0d0")), 1, INK]


func home_desc(c: Dictionary) -> String:
	if c.has("pd"):
		var e: Dictionary = cur_ped["stock"][c["pd"]]
		if not e.has("g"):
			return D.item_desc(e["id"])
		var g: Dictionary = e["g"]
		var parts := []
		for k in D.STAT_ORDER:
			if g["st"].has(k):
				parts.append(gear_stat_text(k, g["st"][k]))
		var pre := ("Часть комплекта «%s»! " % D.SETS[g["set"]]["name"]) if g.has("set") else ""
		return pre + "%s · %s: %s." % [D.RAR[g["r"]][0], D.SLOT_NAMES[g["slot"]], ", ".join(parts)]
	if c.has("up"):
		return HOME_UPS[c["up"]]["desc"]
	if c.has("go"):
		return "Карта путника: мигом добраться до деревни %s. Вернуться — Камнем возврата." % TRAVEL[c["go"]][0]
	if c.has("si") or c.has("pi"):
		return D.item_desc(c["si"] if c.has("si") else c["pi"])
	return "Снаряжение. Хранится в сундуке и не занимает место в сумках."


# ---------- книга рецептов ----------
func all_recipes() -> Array:
	var l: Array = []
	for k in D.COMBINE:
		l.append(k)
	for it in D.GEAR_COMBINE:
		for gc in D.GEAR_COMBINE[it]:
			l.append("g:%s>%s" % [it, gc[3]])
	return l


func rcp_known(k: String) -> bool:
	return k in START_RECIPES or known.has("rcp:" + k)


func rcp_count() -> int:
	return all_recipes().filter(func(k): return rcp_known(k)).size()


func rcp_label(k: String) -> String:
	if k.begins_with("g:"):
		var it := k.substr(2).split(">")
		for gc in D.GEAR_COMBINE[it[0]]:
			if gc[3] == it[1]:
				return "%s (%s) + %s → %s" % [String(D.BASES[gc[0]]["n"]).capitalize(), D.RAR[int(gc[1])][0] if int(gc[1]) == int(gc[2]) else "%s–%s" % [D.RAR[int(gc[1])][0], D.RAR[mini(int(gc[2]), 4)][0]], D.ITEMS[it[0]]["name"], D.ITEMS[it[1]]["name"]]
		return k
	var ab := k.split("+")
	var c: Array = D.COMBINE[k]
	return "%s + %s → %s%s" % [D.ITEMS[ab[0]]["name"], D.ITEMS[ab[1]]["name"], D.ITEMS[c[0]]["name"], "" if int(c[1]) == 1 else " ×%d" % int(c[1])]


func rcp_chance(k: String) -> float:
	if k.begins_with("g:"):
		var it := k.substr(2).split(">")
		for gc in D.GEAR_COMBINE[it[0]]:
			if gc[3] == it[1]:
				return float(gc[4])
		return 0.0
	return float(D.COMBINE[k][2])


func learn_recipe(k: String) -> String:
	if rcp_known(k):
		return ""
	known["rcp:" + k] = true
	known.erase("rcph:" + k)
	return " Новый рецепт записан в книгу!"


func book_place(k: String) -> void:
	if k.begins_with("g:"):
		var it := k.substr(2).split(">")
		var gi := -1
		for gc in D.GEAR_COMBINE[it[0]]:
			if gc[3] == it[1]:
				for i in gear.size():
					if gear[i]["base"] == gc[0] and int(gear[i]["r"]) >= int(gc[1]) and int(gear[i]["r"]) <= int(gc[2]):
						gi = i
						break
		if gi < 0 or not inv.has(it[0]):
			show_toast("Не хватает: " + ("подходящей вещи в сумке" if gi < 0 else D.ITEMS[it[0]]["name"]))
			music.play_sfx("miss")
			return
		craft_a = {"g": gi}
		craft_b = {"i": it[0]}
	else:
		var ab := k.split("+")
		var need_two: bool = ab[0] == ab[1]
		if not inv.has(ab[0]) or not inv.has(ab[1]) or (need_two and inv.get(ab[0], 0) < 2):
			var miss := []
			for x in ab:
				if not inv.has(x) or (need_two and inv.get(x, 0) < 2):
					if not (D.ITEMS[x]["name"] in miss):
						miss.append(D.ITEMS[x]["name"])
			show_toast("Не хватает: " + ", ".join(miss))
			music.play_sfx("miss")
			return
		craft_a = {"i": ab[0]}
		craft_b = {"i": ab[1]}
	wb_book = false
	menu_sel = 0
	music.play_sfx("select")
	show_toast("Ингредиенты на верстаке — жми «Соединить»")


func home_selftest() -> void:
	var g0 := gold
	gold = 5000
	for k in HOME_UPS:
		shop_kind = "home"
		home_shop_pick({"up": k})
	var ok_up := HOME_UPS.keys().all(func(k): return home_up.has(k) or HOME_UPS[k].get("master", false))
	inv["herb"] = inv.get("herb", 0) + 3
	shop_kind = "stash"
	home_shop_pick({"pi": "herb"})
	var ok_st := stash.has("herb") and not inv.has("herb")
	home_shop_pick({"si": "herb"})
	ok_st = ok_st and inv.get("herb", 0) >= 3 and not stash.has("herb")
	shop_kind = ""
	var n0 := rcp_count()
	inv["rscroll"] = 1
	use_item_field("rscroll")
	var ok_r := rcp_count() == n0 + 1
	var hp0 := max_hp()
	rested = 2
	fed = true
	var ok_b := max_hp() > hp0
	rested = 0
	fed = false
	gold = g0
	print("HOME selftest: улучшения=%s сундук=%s рецепты=%s(%d/%d) бодрость=%s" % [ok_up, ok_st, ok_r, rcp_count(), all_recipes().size(), ok_b])


# =====================================================================
# СОЧНОСТЬ: постобработка, тряска, стоп-кадры, растворение
func update_juice() -> void:
	if hitstop_end > 0 and Time.get_ticks_msec() >= hitstop_end:
		hitstop_end = 0
	if not auto and hitstop_end == 0:
		Engine.time_scale = float(bspeed) if state == BATTLE else 1.0
	if dissolver.visible:
		var dp := clampf((t - dis_t) / 0.85, 0.0, 1.0)
		(dissolver.material as ShaderMaterial).set_shader_parameter("dissolve_amount", dp)
		if dp >= 1.0 or state != BATTLE:
			dissolver.visible = false
	if post_mat == null:
		return
	var swr := -1.0
	var sws := 0.0
	if not sw.is_empty():
		var p := (t - float(sw["t"])) / float(sw["d"])
		if p >= 1.0:
			sw = {}
		else:
			swr = p * float(sw["r"])
			sws = float(sw["s"]) * (1.0 - p)
			post_mat.set_shader_parameter("sw_center", Vector2(sw["c"]) / Vector2(VW, VH))
	post_mat.set_shader_parameter("sw_radius", swr)
	post_mat.set_shader_parameter("sw_strength", sws)
	post_mat.set_shader_parameter("ca", 0.005 * clampf(1.0 - (t - ca_t) / 0.25, 0.0, 1.0))
	var vig := 0.22
	var vc := Color.BLACK
	var sat := 1.08
	var con := 1.05
	var gr := Color.WHITE
	if state == BATTLE:
		vig = 0.32
		if hp > 0 and hp * 4 < max_hp():
			vc = Color("#8a0a10")
			vig = 0.45 + 0.2 * sin(t * 7.0)
	elif state == WORLD:
		var z := zone_of(ptile)
		if z in ["Нарочанский край", "Браславские гряды", "Руины Крево"]:
			sat = 0.86
			gr = Color(1.04, 0.98, 0.92)
		elif z == "Ольманские болота":
			sat = 0.8
			gr = Color(0.94, 1.0, 0.98)
			vig = 0.34
		elif z in ["Святая гора", "Дудутки"]:
			gr = Color(0.96, 0.99, 1.05)
		elif ptile.y >= 40 and not HOME.has_point(ptile):
			vig = 0.42
	post_mat.set_shader_parameter("vignette", vig)
	post_mat.set_shader_parameter("vig_color", vc)
	post_mat.set_shader_parameter("saturation", sat)
	post_mat.set_shader_parameter("contrast", con)
	post_mat.set_shader_parameter("grade", gr)


func shockwave(pos: Vector2, strength := 0.014, dur := 0.45, rad := 0.55) -> void:
	sw = {"c": pos, "t": t, "d": dur, "s": strength, "r": rad}


func bshake(amp: float) -> void:
	if t - bshake_t > 0.2 or amp > bshake_amp:
		bshake_amp = amp
	bshake_t = t


func hitstop(ms: int) -> void:
	slowmo(0.05, ms)


func slowmo(scale: float, ms: int) -> void:
	if auto:
		return
	hitstop_end = Time.get_ticks_msec() + ms
	Engine.time_scale = scale


func make_dissolve_noise() -> ImageTexture:
	var im := Image.create(32, 32, false, Image.FORMAT_L8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for y in 32:
		for x in 32:
			var v := 0.0
			for k in 4:
				var f := float(1 << k)
				v += sin((x * 0.21 + rng.randf() * 0.05) * f + k * 1.7) * cos((y * 0.19) * f + k * 0.9) / f
			v = v * 0.32 + 0.5 + rng.randf_range(-0.12, 0.12)
			im.set_pixel(x, y, Color(clampf(v, 0, 1), 0, 0))
	return ImageTexture.create_from_image(im)



func start_dissolve() -> void:
	var et := mon_tex(enemy)
	var es := Vector2.ONE * (esize() + 10)
	var top := ground_frame(et, Vector2(232, 102), es).position
	var source_size := et.get_size()
	dissolver.texture = et
	dissolver.region_enabled = true
	dissolver.region_rect = Rect2(Vector2.ZERO, source_size)
	dissolver.position = top.round()
	dissolver.scale = es / source_size
	var dm := dissolver.material as ShaderMaterial
	dm.set_shader_parameter("burn_color", Color(D.ELEM[enemy["el"]][2]).lightened(0.3))
	dm.set_shader_parameter("dissolve_amount", 0.0)
	dissolver.visible = true
	dis_t = t

func parry_fx() -> float:
	vfx("steel-metal-spark", HERO_HIT + Vector2(10, -10), {"sc": 1.6})
	vfx("normal-shock-ring", HERO_HIT, {"sc": 1.0})
	shockwave(HERO_HIT, 0.016, 0.35, 0.4)
	hitstop(110)
	flash_t = t
	rage = minf(100.0, rage + 20.0)
	music.play_sfx("crit")
	return 0.45


func counter_hit() -> float:
	if enemy["hp"] <= 0:
		return 0.0
	lunge_t = t
	var dmg := maxi(1, int(round(atk() * 1.3 * randf_range(0.9, 1.1) - edef() * 0.4)))
	attack_fx()
	return hit_enemy(dmg, true, weapon_el())


# ---------- атмосфера мира ----------
func fog_tex(level: int) -> ImageTexture:
	if fog_cache.has(level):
		return fog_cache[level]
	# пиксельный туман: периодический «облачный» шум + упорядоченный дизеринг Байера 4×4
	# (матрица и подход — godot-2d-dithering, MIT, © 2023 Ezequiel San Martín)
	var W := 160
	var H := 96
	var bayer := [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5]
	var im := Image.create(W, H, false, Image.FORMAT_RGBA8)
	var dens := level / 10.0
	var waves := [[1, 0, 0.0, 1.0], [0, 1, 1.3, 1.0], [2, 1, 2.1, 0.6], [1, 2, 0.4, 0.55], [3, 2, 1.7, 0.35], [2, 3, 2.9, 0.3], [5, 3, 0.8, 0.2], [4, 5, 2.4, 0.18]]
	for y in H:
		for x in W:
			var v := 0.0
			for w in waves:
				v += sin(TAU * (w[0] * x / float(W) + w[1] * y / float(H)) + w[2]) * w[3]
			v = clampf(v / 3.2 + 0.5, 0.0, 1.0)
			var thr: float = (bayer[(y % 4) * 4 + (x % 4)] + 0.5) / 16.0
			if v * dens * 1.6 > thr:
				im.set_pixel(x, y, Color(0.92, 0.94, 1.0, 1.0))
	var tx2 := ImageTexture.create_from_image(im)
	fog_cache[level] = tx2
	return tx2


func draw_fog(z: String, c0: Vector2, indoor: bool) -> void:
	if indoor or flags.has("dawn") or z == "Участок мастера":
		return
	var lv := 0
	var a := 0.28
	var tint := Color(0.92, 0.95, 1.0)
	match z:
		"Ольманские болота":
			lv = 7
			a = 0.34
			tint = Color(0.8, 0.95, 0.85)
		"Беловежская пуща":
			lv = 4
		"Руины Крево":
			lv = 5
			tint = Color(0.8, 0.75, 0.9)
		"Браславские гряды", "Нарочанский край":
			lv = 3
			tint = Color(0.75, 0.68, 0.62)
		"Святая гора":
			lv = 3
	var tm := time_mode
	if tm == 0:
		var h: int = Time.get_datetime_dict_from_system()["hour"]
		tm = 1 if (h >= 5 and h < 10) else 0
	if tm == 1:
		lv = maxi(lv, 4)
	if lv == 0:
		return
	var ft := fog_tex(lv)
	for layer in 2:
		var spd := Vector2(7, 2) if layer == 0 else Vector2(-4, 1.5)
		var off := (c0 * (0.6 if layer == 0 else 0.85) + spd * t * (1.0 + layer * 0.5)).round()
		var ox := fposmod(off.x, 160.0)
		var oy := fposmod(off.y, 96.0)
		for ty in 3:
			for txi in 3:
				draw_texture(ft, Vector2(txi * 160 - ox, ty * 96 - oy), Color(tint, a * (1.0 if layer == 0 else 0.6)))


func draw_world_glow(ci: CanvasItem) -> void:
	if state != WORLD or menu_open:
		return
	var tint := time_tint()
	var night := tint.a > 0.3 and ptile.y < 40
	var c0 := cam
	if night:
		var lp := player_px() - c0 + Vector2(8, 8)
		for i in 4:
			ci.draw_circle(lp, 44 - i * 9, Color(1.0, 0.7, 0.35, 0.035))
		var z := zone_of(ptile)
		if z in ["Поозерье", "Беловежская пуща", "Вязынка", "Ольманские болота", "Гольшаны"]:
			for i in 14:
				var fx := fposmod(i * 53.0 + sin(t * 0.7 + i * 1.7) * 30 + t * 3, VW)
				var fy := fposmod(i * 31.0 + cos(t * 0.9 + i) * 18, VH)
				var on := 0.5 + 0.5 * sin(t * 2.3 + i * 2.1)
				ci.draw_circle(Vector2(fx, fy), 3.0, Color(0.7, 1.0, 0.4, 0.12 * on))
				ci.draw_rect(Rect2(Vector2(fx, fy).round(), Vector2(1, 1)), Color(0.85, 1.0, 0.5, 0.9 * on))


# ---------- места сбора ----------
const NODE_SPOTS := [
	[Rect2i(25, 1, 30, 15), ["herb", "herb", "petal", "branch"], 7, ".,"],
	[Rect2i(1, 18, 43, 21), ["herb", "branch", "branch", "cap", "plume"], 9, "g;"],
	[Rect2i(44, 32, 12, 7), ["gel", "gel", "herb"], 3, "g;"],
	[Rect2i(66, 40, 30, 16), ["ore", "ore", "stone", "crystal"], 7, "c"],
	[Rect2i(96, 1, 12, 16), ["ash", "ember", "ore"], 5, "q"],
	[Rect2i(128, 1, 8, 16), ["frost", "frost", "crystal"], 4, "nv"],
	[Rect2i(96, 18, 32, 21), ["ember", "ash", "ore", "leather_mat"], 6, "aq"],
	[Rect2i(128, 18, 31, 21), ["ore", "stone", "stone", "crystal", "starshard"], 6, "kq"],
	[Rect2i(24, 7, 18, 8), ["mint"], 2, ".,g"],
	[Rect2i(13, 17, 26, 12), ["rowan"], 2, "g;."],
	[Rect2i(27, 20, 20, 15), ["resin"], 2, "g;."],
	[Rect2i(70, 43, 22, 10), ["amber"], 2, "c"],
]


func build_nodes() -> void:
	nodes = {}
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	for sp0 in NODE_SPOTS:
		var rc: Rect2i = sp0[0]
		var placed := 0
		var tries := 0
		while placed < int(sp0[2]) and tries < 400:
			tries += 1
			var p := Vector2i(rng.randi_range(rc.position.x, rc.end.x - 1), rng.randi_range(rc.position.y, rc.end.y - 1))
			var ch := tile_at(p)
			if not (ch in String(sp0[3])) or nodes.has(p) or warps.has(p):
				continue
			var near := false
			for q in nodes:
				if absi(q.x - p.x) + absi(q.y - p.y) < 4:
					near = true
			if near:
				continue
			nodes[p] = {"id": sp0[1][rng.randi() % sp0[1].size()], "cd": 0}
			placed += 1
	add_plot_nodes()


func beds_save() -> Dictionary:
	var o := {}
	for p in beds:
		o["%d,%d" % [p.x, p.y]] = [beds[p]["seed"], int(beds[p]["stage"])]
	return o


func nodes_save() -> Dictionary:
	var o := {}
	for p in nodes:
		if int(nodes[p]["cd"]) > 0:
			o["%d,%d" % [p.x, p.y]] = int(nodes[p]["cd"])
	return o


func gather(p: Vector2i) -> void:
	var nd: Dictionary = nodes[p]
	var id: String = nd["id"]
	var n := 1 if id in ["starshard", "crystal", "leather_mat"] else randi_range(1, 2)
	if bag_full() and not inv.has(id):
		show_toast("Сумки полны")
		return
	add_item(id, n)
	nd["cd"] = 6
	stats["gathered"] = stats.get("gathered", 0) + 1
	spawn(Vector2(p * 16) + Vector2(8, 8), 10, Color("#fff0a0"), 40.0, 0.5, 30.0, 1.0)
	music.play_sfx("coin")
	show_toast("Находка: %s ×%d" % [D.ITEMS[id]["name"], n])


func draw_special(p: Vector2i, at: Vector2) -> void:
	if beds.has(p):
		var b: Dictionary = beds[p]
		var stage := clampi(int(b["stage"]), 0, 2)
		var crop := painted.crop(b["seed"], stage)
		if crop != null:
			var size: float = [6.0, 10.0, 14.0][stage]
			var sway := sin(t * 1.8 + p.x * 0.8 + p.y) * (0.25 + 0.13 * stage)
			draw_texture_rect(crop, Rect2(at + Vector2(8 - size / 2.0 + sway, 13 - size), Vector2.ONE * size), false)
		if stage == 2:
			var light := Color("#ffe4aa", 0.38 + 0.26 * sin(t * 3.2 + p.x))
			cine_lib.star(self, at + Vector2(13, 3), 1.75, light)
		return
	# горящий огонь
	for i in 4:
		var ph := t * 6.0 + i * 1.7
		var fx := at.x + 8 + sin(ph) * 2.5
		var fy := at.y + 4 - fposmod(t * 10.0 + i * 4.0, 10.0)
		draw_rect(Rect2(fx, fy, 2, 2), Color(1, 0.7 + 0.3 * sin(ph), 0.2, 0.8))


func draw_node(p: Vector2i, at: Vector2) -> void:
	var id: String = nodes[p]["id"]
	var crop := painted.crop(id, 2)
	var icon := crop if crop != null else item_icon(id)
	var phase := t * 2.4 + p.x * 0.7 + p.y * 1.3
	var tip := at + Vector2(8, 8 + sin(phase) * 0.85)
	contact_shadow(at + Vector2(8, 14), Vector2(4, 1.4))
	draw_texture_rect(icon, Rect2(tip - Vector2(5.5, 5.5), Vector2(11, 11)), false)
	var glint := at + Vector2(12, 4)
	draw_circle(glint, 1.15, Color("#fff1b7", 0.55 + 0.38 * sin(phase * 1.7)), true, -1.0, true)


func juice_shots() -> void:
	await wait(0.5)
	start_game(false)
	dlg_active = false
	lvl = 20
	time_mode = 2
	goto(Vector2i(48, 35))
	await wait(0.4)
	dlg_active = false
	await snap("j0_swamp_fog")
	goto(Vector2i(31, 6), 4)
	await wait(0.6)
	await snap("j1_night_fireflies")
	time_mode = 2
	goto(Vector2i(30, 24))
	await wait(0.5)
	await snap("j2_forest_leaves_nodes")
	goto(Vector2i(135, 8))
	await wait(0.4)
	await snap("j3_ash_grade")
	time_mode = 2
	goto(Vector2i(30, 26))
	battle_zone = "forest"
	enter_battle("fox", 6, false)
	await wait(1.4)
	dlg_active = false
	hit_enemy(30, true, "none")
	await wait(0.012)
	await snap("j4_crit_shockwave")
	await wait(0.5)
	hp = int(max_hp() * 0.18)
	hit_hero(8, false)
	await wait(0.05)
	await snap("j5_lowhp_vignette")
	await wait(0.6)
	enemy["hp"] = 0
	enemy_die_fx()
	await wait(0.4)
	await snap("j6_dissolve")
	await wait(0.6)
	get_tree().quit()


func ui_shots() -> void:
	await wait(0.5)
	start_game(false)
	dlg_active = false
	lvl = 9
	time_mode = 2
	goto(Vector2i(16, 6))
	face = "up"
	await wait(0.6)
	dlg_active = false
	show_banner(zone)
	await wait(0.5)
	await snap("u0_prompt_banner")
	await wait(2.6)
	say(["Старейшина: Туман сгущается с каждым днём. Будь осторожен в пуще, путник!", "Возьми с собой зелья."])
	await wait(1.8)
	await snap("u1_dialog_plate")
	dlg_active = false
	ask("Старейшина: Поможешь деревне?", [["Конечно помогу.", 3, Callable()], ["Подумаю.", 0, Callable()], ["Мне некогда.", -2, Callable()]])
	await wait(0.4)
	await snap("u2_choice")
	choice = {}
	menu_open = true
	menu_tab = 4
	menu_sel = 0
	await wait(0.4)
	await snap("u3_menu_tabs")
	menu_open = false
	spells = ["spark", "wave", "bolt", "water_1"]
	schools = ["water", "storm"]
	battle_zone = "forest"
	enter_battle("fox", 6, false)
	await wait(1.4)
	dlg_active = false
	enemy["charging"] = true
	bmenu = "main"
	bsel = 3
	await wait(0.2)
	await snap("u4_battle_intent")
	enemy["charging"] = false
	enemy["el"] = "water"
	bmenu = "magic"
	bsel = 0
	await wait(0.2)
	await snap("u5_magic_eff")
	bmenu = ""
	hit_enemy(18, false, "none")
	await wait(0.3)
	await snap("u6_ghost_bar")
	enemy["hp"] = 0
	enemy_die_fx()
	win_icons = [[item_icon("potion"), 1], [item_icon("ether"), 1], [item_icon("feather"), 2], [item_icon("rscroll"), 4]]
	victory_fx()
	await wait(1.2)
	await snap("u7_victory")
	state = TITLE
	has_save = true
	title_info = "Ян · ур.12 · Гольшаны"
	title_sel = 1
	await wait(0.3)
	await snap("u8_title")
	naming = true
	name_buf = "Алесь"
	await wait(0.3)
	await snap("n0_naming")
	finish_naming()
	dlg_active = false
	await wait(0.3)
	var pd: Dictionary = {}
	for x in npcs:
		if x["id"] == "peddler":
			pd = x
	pd["stock"] = roll_stock()
	var il := 10
	pd["stock"].append({"g": make_set_piece("lake", "boots", il), "p": 900, "set": true})
	pd["pos"] = Vector2i(40, 8)
	pd["wait"] = 999.0
	goto(Vector2i(41, 8))
	face = "left"
	await wait(0.5)
	dlg_active = false
	await snap("n1_peddler_world")
	talk_peddler("peddler")
	await wait(2.0)
	await snap("n2_peddler_talk")
	dlg_active = false
	open_peddler(pd)
	shop_sel = (pd["stock"] as Array).size() - 1
	await wait(0.3)
	await snap("n3_peddler_shop")
	get_tree().quit()


func master_test() -> void:
	await wait(0.3)
	start_game(false)
	dlg_active = false
	var res := {}
	elder_choose_master()
	dlg_active = false
	res["mode"] = is_master_peace()
	var st0 := state
	for i in 20:
		encounter()
	res["no_enc"] = state == st0
	res["gate"] = tile_at(PLOT_GATE) == "u" and tile_at(PLOT_GATE + Vector2i(0, -1)) in WALK
	res["specials"] = BOARDS.values().all(func(p): return tile_at(p) == "H") and BEACON_POS.values().all(func(p): return tile_at(p) == "l")
	var sp: Vector2i = bed_spots()[0]
	plant(sp, "berry")
	new_day()
	new_day()
	var b0: int = inv.get("berry", 0)
	ptile = sp + Vector2i(0, 1)
	bed_at(sp)
	dlg_active = false
	res["harvest"] = inv.get("berry", 0) > b0 and not beds.has(sp)
	inv["herb"] = 5
	inv["berry"] = 5
	var made := false
	for i in 20:
		craft_a = {"i": "berry"}
		craft_b = {"i": "herb"}
		if inv.get("berry", 0) < 1 or inv.get("herb", 0) < 1:
			break
		craft_do()
		if inv.get("tea", 0) > 0:
			made = true
			break
	res["craft"] = made and cxp > 0
	roll_orders("brod")
	var o: Dictionary = orders["brod"][0]
	inv[o["id"]] = int(o["n"])
	var g0 := gold
	res["order"] = fulfill_order("brod", 0) and gold > g0
	shop_v = "zastava"
	shop_kind = ""
	res["price"] = sell_price("mead") > int(D.ITEMS["mead"]["price"])
	gain_cxp(maxi(0, 85 - cxp))
	res["rank1"] = rank() == 1 and rcp_known("flax+wax")
	for k in D.BRIDGE["items"]:
		inv[k] = int(D.BRIDGE["items"][k])
	res["bridge"] = try_project("bridge") and east_open() and npcs.any(func(n): return n["id"] == "caravan")
	dlg_active = false
	gain_cxp(700)
	for v in D.BEACONS:
		for k in D.BEACONS[v]["items"]:
			inv[k] = int(D.BEACONS[v]["items"][k])
		rep[v] = 10
		try_project("beacon", v)
		dlg_active = false
	res["beacons"] = beacons_lit() == 4
	for k in D.DAWN["items"]:
		inv[k] = int(D.DAWN["items"][k])
	res["dawn"] = try_project("dawn") and flags.has("dawn")
	dlg_active = false
	check_ach()
	res["ach"] = ach.has("m_dawn") and ach.has("m_fire")
	take_sword()
	dlg_active = false
	res["sword"] = not is_master_peace() and inv.has("dagger") or gear.any(func(g): return g.get("base", "") == "dagger")
	var all_ok := res.values().all(func(x): return x)
	print("MASTERTEST %s %s" % ["OK" if all_ok else "FAIL", res])
	get_tree().quit()


func master_shots() -> void:
	await wait(0.5)
	start_game(false)
	dlg_active = false
	time_mode = 2
	goto(Vector2i(16, 6))
	face = "up"
	await wait(0.3)
	dlg_active = false
	talk_elder()
	await wait(0.4)
	await snap("m0_elder_choice")
	choice = {}
	elder_choose_master()
	dlg_active = false
	home_up["hive"] = true
	home_up["coop"] = true
	home_up["land1"] = true
	home_up["land2"] = true
	build_home_room()
	compute_keys()
	var spots := bed_spots()
	for i in spots.size():
		beds[spots[i]] = {"seed": D.SEEDS[i % D.SEEDS.size()], "stage": i % 3}
	goto(Vector2i(6, 2))
	face = "up"
	await wait(0.6)
	dlg_active = false
	await snap("m1_plot")
	goto(Vector2i(18, 6))
	face = "up"
	await wait(0.4)
	dlg_active = false
	cxp = 120
	open_board("brod")
	await wait(0.4)
	await snap("m2_board")
	choice = {}
	flags["beacon_brod"] = true
	compute_keys()
	goto(Vector2i(20, 11))
	face = "up"
	await wait(0.5)
	await snap("m3_beacon")
	dawn_finale()
	for i in 5:
		dlg_advance()
		dlg_advance()
	await wait(1.5)
	await snap("m4_finale")
	get_tree().quit()


# =====================================================================
# РОЛИКИ
const CINE_RECT := {"full": Rect2(0, 0, VW, VH), "anime": Rect2(0, 0, VW, VH), "big": Rect2(72, 24, 176, 99), "small": Rect2(222, 100, 92, 52)}
const ACH_CINE := {"wins1": "a_win", "craft1": "a_craft", "st_crafted1": "a_craft", "first_potion": "a_potion", "st_fish1": "a_fish",
	"st_goldfish1": "a_fish", "st_chests1": "a_chest", "pets1": "a_pet", "first_spell": "a_spell", "first_harvest": "a_harvest",
	"first_order": "a_order", "first_buy": "a_buy", "home1": "a_home", "m_fire": "a_fire", "m_dawn": "a_dawn", "two_paths": "a_twopaths",
	"lvl2": "a_level", "st_shiny1": "a_shiny", "st_deaths1": "a_faint", "st_limit1": "a_rage", "combo1": "a_combo", "st_donate1": "a_donate",
	"rar5": "a_legend", "set5": "a_set", "schools2": "a_schools", "st_steps1000": "a_walk", "gold1000": "a_gold", "m_rank": "a_rank", "sq1": "a_quest"}


func cine_ok() -> bool:
	return cine_force or not auto


func make_cine_slot(slot: String) -> void:
	var fr := Node2D.new()
	fr.z_index = 60
	fr.visible = false
	var clip := Control.new()
	clip.clip_contents = true
	clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var stage := Node2D.new()
	clip.add_child(stage)
	fr.add_child(clip)
	add_child(fr)
	cine_nodes[slot] = [fr, clip, stage]
	fr.draw.connect(func(): draw_cine_frame(slot))
	stage.draw.connect(func():
		var c := cine_of(slot)
		if not c.is_empty():
			cine_lib.draw(stage, c, clip.size.x, clip.size.y))


func cine_of(slot: String) -> Dictionary:
	return cine if slot == "big" else cine_s


func play_cine(c: Dictionary) -> void:
	if not cine_ok():
		if c.has("cb"):
			(c["cb"] as Callable).call()
		return
	if c.get("mode", "big") == "small":
		if cine_s.is_empty():
			start_cine("small", c)
		return
	if not cine.is_empty():
		cine_q.append(c)
		return
	start_cine("big", c)


func start_cine(slot: String, c: Dictionary) -> void:
	c["t0"] = t
	if slot == "big":
		cine = c
	else:
		cine_s = c
	var nd: Array = cine_nodes[slot]
	var r: Rect2 = CINE_RECT[c.get("mode", "big")]
	(nd[1] as Control).position = r.position
	(nd[1] as Control).size = r.size
	(nd[0] as Node2D).visible = true
	if c.has("title"):
		music.play_sfx("coin" if c.get("mode", "big") == "small" else "levelup")


func end_cine(slot: String) -> void:
	var c := cine_of(slot)
	if c.is_empty():
		return
	if slot == "big":
		cine = {}
	else:
		cine_s = {}
	(cine_nodes[slot][0] as Node2D).visible = false
	if c.has("cb"):
		(c["cb"] as Callable).call()
	if slot == "big" and cine.is_empty() and not cine_q.is_empty():
		start_cine("big", cine_q.pop_front())


func cine_tick() -> void:
	for slot in ["big", "small"]:
		var c := cine_of(slot)
		if c.is_empty():
			continue
		if t - float(c["t0"]) >= float(c["dur"]):
			end_cine(slot)
			continue
		(cine_nodes[slot][0] as Node2D).queue_redraw()
		(cine_nodes[slot][2] as Node2D).queue_redraw()


func draw_cine_frame(slot: String) -> void:
	var c := cine_of(slot)
	if c.is_empty():
		return
	var fr: Node2D = cine_nodes[slot][0]
	var mode: String = c.get("mode", "big")
	var r: Rect2 = CINE_RECT[mode]
	var a := t - float(c["t0"])
	var dur := float(c["dur"])
	if mode == "full" or mode == "anime":
		fr.modulate = Color.WHITE
		return
	var fade := clampf(a / 0.2, 0.0, 1.0) * clampf((dur - a) / 0.25, 0.0, 1.0)
	fr.modulate = Color(1, 1, 1, fade)
	if mode == "big":
		fr.draw_rect(Rect2(0, 0, VW, VH), Color(0, 0, 0, 0.45))
	var cap := 30.0 if mode == "big" else 20.0
	var outer := Rect2(r.position - Vector2(4, 4), r.size + Vector2(8, 8 + cap))
	panel.draw(fr.get_canvas_item(), outer)
	fr.draw_rect(r.grow(1), Color("#302735"))
	cine_lib.frame_ticks(fr, r.grow(1), cine_lib.GILT)
	var title: String = c.get("title", "")
	if mode == "big":
		fr.draw_texture_rect(painted.achievement(c.get("theme", 7)), Rect2(r.position.x + 1, r.end.y + 5, 15, 15), false)
		fr.draw_string(font, Vector2(r.position.x + 19, r.end.y + 16), title, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 22, 10, INK)
		var sub: String = c.get("sub", "")
		fr.draw_string(font, Vector2(outer.position.x, r.end.y + 26), sub, HORIZONTAL_ALIGNMENT_CENTER, outer.size.x, 7, Color("#6a5a7a"))
		if a > 0.6 and int(t * 2.5) % 2 == 0:
			var tp := Vector2(outer.end.x - 9, outer.end.y - 7)
			fr.draw_colored_polygon(PackedVector2Array([tp, tp + Vector2(6, 0), tp + Vector2(3, 4)]), INK)
	else:
		fr.draw_texture_rect(painted.achievement(c.get("theme", 7)), Rect2(r.position.x, r.end.y + 5, 13, 13), false)
		var lines := wrap_text(title, r.size.x - 16, 7)
		for i in mini(2, lines.size()):
			fr.draw_string(font, Vector2(r.position.x + 15, r.end.y + (13 if lines.size() == 1 else 9 + i * 8)),
				lines[i], HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 16, 7, INK)


func ach_cine(aid: String) -> Dictionary:
	if ACH_CINE.has(aid):
		var c := {"kind": ACH_CINE[aid], "mode": "anime", "dur": 4.6}
		match aid:
			"first_spell":
				c["element"] = spell_style(last_spell, D.SPELLS[last_spell]["el"])
			"wins1", "st_shiny1":
				c["sp"] = last_kill
			"craft1", "st_crafted1":
				c["item"] = last_craft
			"st_goldfish1":
				c["gold"] = true
			"pets1":
				if not pets.is_empty():
					c["sp"] = pets[-1]["sp"]
			"lvl2":
				c["lvl"] = 2
			"m_rank":
				c["rank"] = rank_name()
			"m_dawn":
				c["dur"] = 5.4
		return c
	if aid.begins_with("k1_") or aid.begins_with("b_"):
		return {}
	var sm := {"mode": "small", "dur": 3.0, "kind": "t_star"}
	if aid.begins_with("k10_"):
		sm["kind"] = "t_hunt"
		sm["sp"] = aid.substr(4)
	elif aid.begins_with("z_"):
		sm["kind"] = "t_zone"
		sm["zone"] = aid.substr(2)
	elif aid.begins_with("bark_"):
		sm["kind"] = "t_bark"
		sm["sp"] = aid.substr(5)
	elif aid.begins_with("set_"):
		sm["kind"] = "t_set"
	elif aid.begins_with("rep_"):
		sm["kind"] = "t_rep"
	elif aid.begins_with("q_") or aid.begins_with("sq"):
		sm["kind"] = "t_quest"
	elif aid.begins_with("lvl"):
		sm["kind"] = "t_level"
		sm["lvl"] = int(aid.substr(3))
	if sm.has("sp") and not D.SPECIES.has(sm["sp"]):
		sm.erase("sp")
		sm["kind"] = "t_star"
	return sm


func ach_announce(aid: String) -> void:
	var a: Dictionary = ACH[int(ach_idx.get(aid, 0))]
	var c := ach_cine(aid)
	var key: bool = c.get("mode", "") == "anime"
	if c.is_empty() or cine_ach == 2 or (cine_ach == 1 and not key) or not cine_ok():
		show_toast(a["name"])
		toast_achievement = aid
		music.play_sfx("coin")
		return
	c["title"] = a["name"]
	c["theme"] = achievement_theme(a)
	c["sub"] = String(a["desc"]) + "  +20 монет"
	play_cine(c)
	toast = ""
	toast_t = t + float(c["dur"]) - 2.0


func replay_ach(aid: String) -> void:
	var c := ach_cine(aid)
	if c.is_empty():
		var spk := aid.substr(3) if aid.begins_with("k1_") else last_kill
		if not D.SPECIES.has(spk):
			spk = "slime"
		c = {"kind": "t_hunt" if aid.begins_with("k1_") else "a_win", "dur": 3.0, "sp": spk}
	if c.get("mode", "") != "anime":
		c["mode"] = "big"
	var a: Dictionary = ACH[int(ach_idx.get(aid, 0))]
	c["title"] = a["name"]
	c["theme"] = achievement_theme(a)
	c["sub"] = a["desc"]
	play_cine(c)


func cine_shots() -> void:
	await wait(0.5)
	start_game(false)
	dlg_active = false
	cine_force = true
	time_mode = 2
	if D.SPECIES.has("fox"):
		pets.append({"sp": "fox", "el": "nature", "name": "Лиса", "xp": 0})
	var list := []
	for aid in ACH_CINE:
		if aid in ["st_crafted1", "st_goldfish1"]:
			continue
		list.append(aid)
	list.append("st_goldfish1")
	var i := 0
	for aid in list:
		replay_ach(aid)
		await wait(1.9)
		await snap("c%02d_%s_a" % [i, aid])
		await wait(float(cine["dur"]) - 1.0 - 1.9)
		await snap("c%02d_%s_b" % [i, aid])
		end_cine("big")
		i += 1
	for aid in ["k10_slime", "z_Святая гора", "bark_slime", "rep_brod", "lvl10", "seen10"]:
		ach_announce(aid)
		if cine_s.is_empty():
			continue
		await wait(1.6)
		await snap("c%02d_%s" % [i, aid])
		end_cine("small")
		i += 1
	var foes := [["slime", 3, false, false], ["flower", 5, false, true], ["cgolem", 12, false, false], ["sguard", 18, false, false], ["boss", 15, true, false], ["ashlord", 40, true, false]]
	for f in foes:
		var e := make_enemy(String(f[0]), int(f[1]), bool(f[2]))
		if f[3]:
			e["shiny"] = true
		var first := String(f[0]) == "slime"
		var big: bool = e["boss"] or e["mini"]
		start_cine("big", {"kind": "b_intro", "mode": "full", "dur": 4.5 if big else (3.4 if first else 1.5), "e": e, "first": first})
		await wait(float(cine["dur"]) * (0.7 if first or big else 0.5))
		await snap("c%02d_intro_%s" % [i, f[0]])
		end_cine("big")
		i += 1
		start_cine("big", {"kind": "b_win", "mode": "full", "dur": 4.5 if big else 1.8, "e": e, "icons": [[item_icon("potion"), 1], [item_icon("gel"), 2]], "xp": 30, "gold": 12})
		await wait(float(cine["dur"]) * 0.6)
		await snap("c%02d_win_%s" % [i, f[0]])
		end_cine("big")
		i += 1
	var e2 := make_enemy("shroom", 4, false)
	for k in ["b_flee", "b_lose", "b_tame"]:
		start_cine("big", {"kind": k, "mode": "full", "dur": 2.6, "e": e2})
		await wait(1.7)
		await snap("c%02d_%s" % [i, k])
		end_cine("big")
		i += 1
	print("CINESHOT OK ", i)
	get_tree().quit()


func cine_flow_test() -> void:
	await wait(0.3)
	start_game(false)
	dlg_active = false
	cine_force = true
	var res := {}
	start_battle("slime", 2, false)
	await wait(0.5)
	res["intro"] = not cine.is_empty() and cine["kind"] == "b_intro" and state == TRANS
	await wait(float(cine.get("dur", 0.0)) + 0.3)
	res["battle"] = state == BATTLE and enemy["sp"] == "slime"
	dlg_active = false
	enemy["hp"] = 0
	check_enemy()
	leave_battle()
	res["win_cine"] = not cine.is_empty() and cine["kind"] == "b_win" and state == BATTLE
	end_cine("big")
	res["world"] = state == WORLD and cine.is_empty()
	dlg_active = false
	choice = {}
	stats["potions"] = 1
	ach.erase("first_potion")
	ach_queue.clear()
	check_ach()
	toast_t = -10.0
	await wait(0.4)
	res["ach_cine"] = not cine.is_empty() and String(cine["kind"]).begins_with("a_")
	for i in 6:
		if not cine.is_empty() and cine["kind"] == "a_potion":
			break
		end_cine("big")
		toast_t = -10.0
		await wait(0.3)
	res["potion"] = not cine.is_empty() and cine["kind"] == "a_potion"
	end_cine("big")
	ach_queue.clear()
	ach_queue.append("k10_slime")
	toast_t = -10.0
	await wait(0.3)
	res["small"] = not cine_s.is_empty() and state == WORLD
	cine_ach = 2
	ach_queue.append("z_Поозерье")
	end_cine("small")
	toast_t = -10.0
	await wait(0.3)
	res["off"] = cine_s.is_empty() and cine.is_empty()
	var ok := res.values().all(func(v): return v)
	print("CINEFLOW ", "OK " if ok else "FAIL ", res, " q=", ach_queue, " ach=", ach.keys())
	get_tree().quit()
