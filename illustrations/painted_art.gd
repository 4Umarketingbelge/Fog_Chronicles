extends RefCounted

const MONSTERS := {
	"monsters_meadow": ["slime", "shroom", "flower", "beetle", "owl", "fox", "bat", "wisp"],
	"monsters_stone": ["snake", "golem", "cslime", "gargoyle", "imp", "cgolem", "sguard", "ashwolf"],
	"monsters_ember": ["cinder", "emberbeetle", "ashslime", "ashgolem", "magmasnake", "frostowl", "iceslime", "yeti"],
	"monsters_dusk": ["frostfox", "starimp", "wraith", "starguard", "voidwisp", "ashlord", "boss"],
	"monsters_folk_meadow": ["vodianik", "lily_rusalka", "reedling", "birch_leshy", "silver_bird", "duckweed_maiden"],
	"monsters_folk_hollow": ["hollow_guard", "peat_strider", "spring_glass", "lantern_miner", "chalk_crab", "amber_bat"],
	"monsters_folk_tower": ["copper_revenant", "key_keeper", "mirror_ghost", "hooded_owl", "roof_griffin", "ember_ram"],
	"monsters_folk_ember": ["ash_reaper", "bellows_lizard", "cinder_kestrel", "heather_giant", "basalt_turtle", "copper_cap"],
	"monsters_folk_winter": ["frost_stag", "winter_seer", "crosswind", "rosehip_beast", "cold_lantern", "star_chameleon"],
}
const ARENAS := {
	"route": ["arenas_west", 0], "forest": ["arenas_west", 1],
	"cave": ["arenas_west", 2], "tower": ["arenas_west", 3],
	"lair": ["arenas_east", 0], "ash": ["arenas_east", 1],
	"snow": ["arenas_east", 2], "ruins": ["arenas_east", 3],
}
const GROUNDS := {
	"grass": 0, "tall": 0, "fgrass": 1, "ftall": 1, "path": 2, "cfloor": 3,
	"snow": 4, "snowtall": 4, "ash": 5, "ashtall": 5, "hfloor": 6, "tfloor": 7,
}
const VILLAGERS := {
	"elder": 0, "mayor": 0, "headman": 0, "hermit": 0, "mage": 0,
	"woman": 1, "cook": 1, "healer": 2, "alchemist": 2,
	"merchant": 3, "peddler": 3, "caravan": 3, "hunter": 4, "traveler": 4, "miner": 4,
	"smith": 4, "gate": 5, "commander": 5, "fisher": 6, "kid": 7,
}
const VYAZYNKA_RESIDENTS := ["beekeeper", "potter", "mage"]
const REGIONAL_RESIDENTS := ["ferryman", "forester", "miller", "surveyor", "archivist", "lamplighter", "weaver", "stargazer"]
const GARDEN_PROPS := {"flower0": 0, "flower1": 1, "flower2": 2, "soil": 3, "hive": 4, "coop": 5, "wbench": 6, "oven": 7}
const GARDEN_CROPS := ["herb", "berry", "flax", "petal", "cap"]
const GARDEN_EXTRA := ["mint", "rowan"]
const PROPS := {"tree": 0, "pine": 1, "red_house": 2, "blue_house": 3, "green_house": 4, "tower": 5,
	"crystal": 6, "chest": 7}
const WEAPONS := {"stick": 0, "sword": 1, "axe": 2, "staff": 3, "dagger": 4, "spear": 5, "bow": 6}
const ITEM_SHEETS := {
	"items_apothecary": ["potion", "hipotion", "ether", "hiether", "antidote", "bomb", "feather", "elixir",
		"stew", "treat", "pouch", "satchel", "pack", "silkbag", "megapotion", "homestone"],
	"items_craft": ["rscroll", "repairkit", "branch", "berry", "flax", "honey", "wax", "egg",
		"tea", "candle", "jam", "pie", "basket", "linen", "oil", "mead"],
	"items_forage": ["parcel", "rod", "lantern", "gel", "cap", "petal", "chitin", "plume",
		"fur", "wing", "ember", "scale", "stone", "crystal", "hornmat", "starshard"],
	"items_gear": ["helm", "hood", "mail", "robe", "jerkin", "belt", "greaves", "pants",
		"boots", "ring", "amulet", "sash", "arrow", "firearrow", "fogcharm", "heart"],
	"items_material": ["core", "ore", "herb", "leather_mat", "sinew", "ash", "frost", "carp",
		"trout", "eel", "goldfish", "cup", "rowan", "amber", "thread", "charm"],
}
const ITEM_VARIANTS := {
	"rowan_tonic": ["potion", "#f7ab67"], "mint_draught": ["ether", "#5ee1c4"],
	"bog_salve": ["antidote", "#d0daa4"], "frost_flask": ["bomb", "#8edfff"],
	"storm_flask": ["bomb", "#fcda7b"], "dawn_flask": ["bomb", "#fff1bd"],
	"trail_ration": ["pie", "#f8d59b"], "forest_treat": ["treat", "#d65865"],
	"resin_candle": ["candle", "#e1944d"], "herb_bundle": ["herb", "#7bb98c"],
	"berry_pastila": ["jam", "#cf77a1"], "amber_brooch": ["charm", "#ffae50"],
	"amber_locket": ["amulet", "#eab05e"], "rowan_guard": ["jerkin", "#a95d76"],
	"weaver_pack": ["pack", "#8695dc"], "mint": ["herb", "#84e3c2"], "resin": ["wax", "#c47743"],
	"furcharm": ["ring", "#c3876c"], "horn": ["hornmat", "#f5d399"],
}
const SPRITE_SIZE := 256

var sheets := {}
var textures := {}


func sheet(name: String) -> Texture2D:
	if not sheets.has(name):
		sheets[name] = load("res://illustrations/%s.png" % name)
	return sheets[name]


func cell(texture: Texture2D, index: int, columns: int, rows: int) -> Rect2i:
	var column := index % columns
	@warning_ignore("integer_division")
	var row := index / columns
	var start := Vector2i(texture.get_size() * Vector2(float(column) / columns, float(row) / rows))
	var end := Vector2i(texture.get_size() * Vector2(float(column + 1) / columns, float(row + 1) / rows))
	return Rect2i(start, end - start)


func opaque_bounds(source: Image) -> Rect2i:
	var low := source.get_size()
	var high := Vector2i.ZERO
	for y in range(0, source.get_height(), 3):
		for x in range(0, source.get_width(), 3):
			if source.get_pixel(x, y).a >= 0.44:
				low = low.min(Vector2i(x, y))
				high = high.max(Vector2i(x, y))
	return Rect2i(low, high - low + Vector2i.ONE).grow(5).intersection(Rect2i(Vector2i.ZERO, source.get_size()))


func sprite(key: String, file: String, index: int, columns: int, rows: int, tint := Color.WHITE, dimension := SPRITE_SIZE) -> Texture2D:
	if textures.has(key):
		return textures[key]
	var texture := sheet(file)
	var source := texture.get_image().get_region(cell(texture, index, columns, rows))
	var bounds := opaque_bounds(source)
	if bounds.has_area():
		source = source.get_region(bounds)
	var margin := 6 if dimension == SPRITE_SIZE else 3
	var ratio := (dimension - margin * 2) / float(maxi(source.get_width(), source.get_height()))
	var size := Vector2i((Vector2(source.get_size()) * ratio).round())
	source.resize(size.x, size.y, Image.INTERPOLATE_LANCZOS)
	var image := Image.create_empty(dimension, dimension, false, Image.FORMAT_RGBA8)
	var baseline := dimension - margin - size.y
	if dimension != SPRITE_SIZE:
		baseline = (dimension - size.y) >> 1
	image.blit_rect(source, Rect2i(Vector2i.ZERO, size), Vector2i((dimension - size.x) >> 1, baseline))
	if tint != Color.WHITE:
		for y in range(margin, dimension - margin):
			for x in range(margin, dimension - margin):
				var color := image.get_pixel(x, y)
				if color.a > 0.05:
					image.set_pixel(x, y, Color(color.lerp(tint, 0.18), color.a))
	textures[key] = ImageTexture.create_from_image(image)
	if dimension == SPRITE_SIZE:
		for y in range(size.y - 1, -1, -1):
			var on_ground := false
			for x in size.x:
				if source.get_pixel(x, y).a >= 0.4:
					on_ground = true
					break
			if on_ground:
				textures[key].set_meta("ground_gap", float(dimension - 1 - baseline - y) / dimension)
				break
	return textures[key]


func monster(id: String, shiny := false, tint := Color.WHITE) -> Texture2D:
	var accent := Color("#efd588") if shiny else tint
	var key := "monster:%s:%s" % [id, accent]
	if textures.has(key):
		return textures[key]
	for file in MONSTERS:
		var index: int = MONSTERS[file].find(id)
		if index >= 0:
			return sprite(key, file, index, 3 if file.begins_with("monsters_folk_") else 4, 2, accent)
	return null


func hero(dir: String) -> Texture2D:
	var index: int = {"down": 0, "up": 1, "right": 2, "left": 2}[dir]
	return sprite("hero:%d" % index, "hero", index, 2, 2)


func fighter() -> Texture2D:
	return sprite("hero:battle", "monsters_dusk", 7, 4, 2)


func weapon(kind: String, tint: Color) -> Texture2D:
	var index: int = WEAPONS.get(kind, 1)
	return sprite("weapon:%d:%s" % [index, tint], "weapons", index, 4, 2, tint)


func item(id: String, tint := Color.WHITE) -> Texture2D:
	var base := id
	if ITEM_VARIANTS.has(id):
		var variant: Array = ITEM_VARIANTS[id]
		base = variant[0]
		tint = Color(variant[1]) if tint == Color.WHITE else tint.lerp(Color(variant[1]), 0.55)
	var key := "item:%s:%s" % [base, tint]
	if textures.has(key):
		return textures[key]
	for file in ITEM_SHEETS:
		var index: int = ITEM_SHEETS[file].find(base)
		if index >= 0:
			return sprite(key, file, index, 4, 4, tint, 96)
	return null


func portrait(expr: String) -> Texture2D:
	var index: int = {"det": 0, "joy": 1, "shock": 2, "tired": 3}.get(expr, 0)
	return sprite("portrait:%d" % index, "faces", index, 2, 2)


func npc(id: String) -> Texture2D:
	var local := VYAZYNKA_RESIDENTS.find(id)
	if local >= 0:
		return sprite("villager_vyazynka:%d" % local, "villagers_vyazynka", local, 3, 1)
	var regional := REGIONAL_RESIDENTS.find(id)
	if regional >= 0:
		return sprite("villager_regional:%d" % regional, "villagers_regions", regional, 4, 2)
	var index: int = VILLAGERS.get(id.rstrip("234"), 4)
	return sprite("npc:%d" % index, "villagers", index, 4, 2)


func prop(name: String) -> Texture2D:
	return sprite("prop:" + name, "props", PROPS[name], 4, 2)


func achievement(kind: int) -> Texture2D:
	return sprite("achievement:%d" % kind, "achievements", kind, 4, 2, Color.WHITE, 96)


func garden_prop(name: String) -> Texture2D:
	return sprite("garden:" + name, "garden_props", GARDEN_PROPS[name], 4, 2)


func crop(id: String, stage: int) -> Texture2D:
	var name := "crop:%s:%d" % [id, stage]
	var base := GARDEN_CROPS.find(id)
	if base >= 0:
		return sprite(name, "garden_crops", stage * 5 + base, 5, 3)
	var extra := GARDEN_EXTRA.find(id)
	if extra >= 0:
		return sprite(name, "garden_extra", stage * 2 + extra, 2, 3)
	return null


func ground(kind: String) -> Rect2:
	return cell(sheet("ground"), GROUNDS[kind], 4, 2)


func arena(scene: String) -> Texture2D:
	var key := "arena:" + scene
	if not textures.has(key):
		var config: Array = ARENAS.get(scene, ARENAS["route"])
		var texture := sheet(config[0])
		var part := AtlasTexture.new()
		part.atlas = texture
		part.region = Rect2(cell(texture, config[1], 2, 2)).grow(-2.0)
		part.filter_clip = true
		textures[key] = part
	return textures[key]
