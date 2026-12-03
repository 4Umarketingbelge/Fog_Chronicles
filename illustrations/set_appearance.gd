extends "res://art.gd"

# Ткань/металл, кант, форма головного убора, знак.
const STYLES := {
	"lake": ["#355e84", "#a9e3ed", "cap", "wave"],
	"wind": ["#245043", "#c5e58e", "leaf", "leaf"],
	"stone": ["#5d5552", "#e0bf8b", "plate", "diamond"],
	"fog": ["#34254c", "#e4bdff", "tower", "rune"],
	"narach": ["#674027", "#efbd70", "feather", "chevron"],
	"braslav": ["#59657e", "#ffa196", "crest", "sun"],
	"zyuzya": ["#d0e4e6", "#f7ffff", "fur", "snow"],
	"krevo": ["#332c43", "#f4d284", "crown", "rune"],
	"marsh": ["#354938", "#b3d8a2", "brim", "reed"],
	"forge": ["#643f39", "#ffae6c", "plate", "flame"],
	"stars": ["#242750", "#d4d8ff", "tower", "star"],
}
const SLOTS := ["chest", "neck", "head", "legs", "feet", "belt", "ring", "weapon"]
# Центры головы, груди и рук, уровень пояса, начало штанов и обуви, полуширина груди.
const POSES := {
	"down": [Vector2(125, 52), Vector2(128, 150), Vector2(80, 175), Vector2(177, 170), 176, 191, 215, 41],
	"up": [Vector2(125, 47), Vector2(127, 151), Vector2(81, 176), Vector2(176, 171), 178, 191, 215, 38],
	"right": [Vector2(126, 48), Vector2(123, 140), Vector2(106, 170), Vector2(139, 168), 169, 178, 214, 25],
	"battle": [Vector2(139, 40), Vector2(122, 111), Vector2(58, 117), Vector2(187, 141), 145, 161, 206, 47],
}

# Цветовые зоны исходного боевого рисунка в координатах спрайта 256 × 256.
# Ремень сумки, кожа и волосы остаются с цветом художника.
enum BattleRegion { ORIGINAL, CLOTH, TRIM, SCARF, BELT, LEGS, BOOTS }

var battle_cloth := PackedVector2Array([
	Vector2(85, 94), Vector2(114, 75), Vector2(150, 65), Vector2(164, 67),
	Vector2(181, 94), Vector2(194, 110), Vector2(174, 123), Vector2(169, 123),
	Vector2(181, 160), Vector2(171, 168), Vector2(97, 174), Vector2(88, 161),
	Vector2(92, 123), Vector2(86, 116)])
var battle_scarf := PackedVector2Array([
	Vector2(48, 96), Vector2(82, 81), Vector2(109, 77), Vector2(112, 62),
	Vector2(128, 55), Vector2(158, 53), Vector2(167, 61), Vector2(171, 73),
	Vector2(159, 67), Vector2(145, 70), Vector2(126, 80), Vector2(119, 80),
	Vector2(108, 91), Vector2(88, 105), Vector2(76, 115), Vector2(69, 137),
	Vector2(50, 121), Vector2(47, 105)])
var battle_bag := PackedVector2Array([
	Vector2(94, 117), Vector2(115, 116), Vector2(123, 119), Vector2(130, 103),
	Vector2(146, 69), Vector2(160, 65), Vector2(151, 81), Vector2(139, 112),
	Vector2(131, 135), Vector2(126, 153), Vector2(119, 159), Vector2(91, 156),
	Vector2(84, 150), Vector2(89, 134)])
var battle_belt := PackedVector2Array([
	Vector2(96, 114), Vector2(129, 108), Vector2(154, 108), Vector2(156, 115),
	Vector2(134, 116), Vector2(99, 123)])
var battle_boots := PackedVector2Array([
	Vector2(74, 209), Vector2(90, 201), Vector2(103, 200), Vector2(114, 204),
	Vector2(156, 207), Vector2(167, 201), Vector2(182, 199), Vector2(203, 205),
	Vector2(209, 250), Vector2(74, 250)])

var last_keys := {}
var last_textures := {}
var battle_source: Texture2D
var battle_image: Image
var battle_mask := PackedByteArray()
var battle_colors := []
var battle_sprite: Texture2D


func worn_sets(equipment: Dictionary) -> Dictionary:
	var parts := {}
	for slot in SLOTS:
		var worn: Dictionary = equipment.get(slot, {})
		var id: String = worn.get("set", "")
		if STYLES.has(id):
			parts[slot] = id
	return parts


func battle_texture(base: Texture2D, parts: Dictionary, armor: Color) -> Texture2D:
	var cloth: Color = Color(STYLES[parts["chest"]][0]) if parts.has("chest") else armor
	var colors := [Color.TRANSPARENT, cloth, battle_color(parts, "chest", 1),
		battle_color(parts, "neck", 1), battle_color(parts, "belt", 0),
		battle_color(parts, "legs", 0), battle_color(parts, "feet", 0)]
	if colors.slice(1).all(func(color): return color.a == 0.0):
		return base
	if battle_source != base:
		battle_source = base
		battle_image = base.get_image()
		battle_mask.resize(battle_image.get_width() * battle_image.get_height())
		var i := 0
		for y in battle_image.get_height():
			for x in battle_image.get_width():
				battle_mask[i] = battle_region(Vector2(x, y), battle_image.get_pixel(x, y))
				i += 1
		battle_colors.clear()
	if colors == battle_colors:
		return battle_sprite
	var dyed := battle_image.duplicate() as Image
	var i := 0
	for y in dyed.get_height():
		for x in dyed.get_width():
			var region := battle_mask[i]
			var dye: Color = colors[region]
			if region != BattleRegion.ORIGINAL and dye.a > 0.0:
				var pixel := battle_image.get_pixel(x, y)
				var shade := pixel.get_luminance()
				var value := clampf(shade * 0.95 + (dye.v - 0.35) * 0.40, 0.03, 1.0)
				var saturation := dye.s * (0.72 if region in [BattleRegion.TRIM, BattleRegion.SCARF] else 0.96)
				dyed.set_pixel(x, y, Color.from_hsv(dye.h, saturation, value, pixel.a).lerp(pixel, 0.08))
			i += 1
	battle_sprite = ImageTexture.create_from_image(dyed)
	battle_sprite.set_meta("ground_gap", base.get_meta("ground_gap", 0.0))
	battle_colors = colors
	return battle_sprite


func battle_color(parts: Dictionary, slot: String, channel: int) -> Color:
	return Color(STYLES[parts[slot]][channel]) if parts.has(slot) else Color.TRANSPARENT


func battle_region(at: Vector2, pixel: Color) -> int:
	if pixel.a == 0.0 or Geometry2D.is_point_in_polygon(at, battle_bag):
		return BattleRegion.ORIGINAL
	if at.y >= 197 and Geometry2D.is_point_in_polygon(at, battle_boots):
		return BattleRegion.BOOTS
	if at.y >= 162 and (at.y >= 173 or pixel.b > pixel.r * 0.90):
		return BattleRegion.LEGS
	if Geometry2D.is_point_in_polygon(at, battle_scarf) or (
			at.y >= 70 and at.y <= 115 and at.x <= 121 and pixel.r > pixel.b * 1.05
			and pixel.get_luminance() > 0.45 and pixel.s < 0.46):
		return BattleRegion.SCARF
	if Geometry2D.is_point_in_polygon(at, battle_belt):
		return BattleRegion.BELT
	if Geometry2D.is_point_in_polygon(at, battle_cloth):
		return BattleRegion.TRIM if pixel.get_luminance() > 0.62 and pixel.s < 0.46 else BattleRegion.CLOTH
	return BattleRegion.ORIGINAL


func texture(base: Texture2D, direction: String, parts: Dictionary) -> Texture2D:
	if parts.is_empty():
		return base
	var pose_name := "right" if direction == "left" else direction
	if last_keys.get(pose_name, {}) == parts:
		return last_textures[pose_name]
	img = base.get_image().duplicate() as Image
	u = 1.0
	clustered_shading = true
	var pose: Array = POSES[pose_name]
	var chest: Vector2 = pose[1]
	var waist: int = pose[4]
	var knees: int = pose[5]
	var feet: int = pose[6]
	# Перекрашиваем ткань на самом спрайте, сохраняя свет и складки рисунка.
	for y in range(int(chest.y - 46), img.get_height()):
		for x in img.get_width():
			var pixel := img.get_pixel(x, y)
			if pixel.a < 0.12:
				continue
			var slot: String
			if y >= feet:
				slot = "feet"
			elif y >= knees:
				slot = "legs"
			elif y >= waist - 3 and y < waist + 4 and absf(x - chest.x) < float(pose[7]) * 0.78:
				slot = "belt"
			elif y <= chest.y - 21 and pixel.s < 0.42 and pixel.v > 0.44:
				slot = "neck"
			elif y < knees and (pixel.h < 0.055 or pixel.h > 0.95) and pixel.s > 0.31:
				slot = "chest"
			if parts.has(slot):
				var style: Array = STYLES[parts[slot]]
				var material := Color(style[0])
				var shade_value := clampf(pixel.get_luminance() * 1.1 + (0.25 if material.v > 0.7 else 0.04), 0.05, 0.94)
				var color := Color.from_hsv(material.h, material.s * 0.82, shade_value, pixel.a)
				img.set_pixel(x, y, color.lerp(pixel, 0.12))
	if parts.has("chest"):
		draw_chest(pose, pose_name, parts["chest"])
	if parts.has("head"):
		draw_head(pose[0], pose_name, parts["head"])
	if parts.has("neck"):
		var neck := chest - Vector2(-4 if pose_name == "battle" else 0, 27)
		var gold := Color(STYLES[parts["neck"]][1])
		c(neck.x, neck.y, 6, Color("#292138"))
		draw_mark(neck, 5, gold, STYLES[parts["neck"]][3])
	if parts.has("belt"):
		var buckle := Vector2(chest.x + (8 if pose_name == "battle" else 1), waist)
		e(buckle.x, buckle.y, 8, 5, ramp(Color(STYLES[parts["belt"]][0])))
		draw_mark(buckle, 4, Color(STYLES[parts["belt"]][1]), "diamond")
	if parts.has("ring"):
		var hand: Vector2 = pose[3]
		c(hand.x - 1, hand.y, 4, Color("#292138"))
		c(hand.x - 1, hand.y, 2.8, Color(STYLES[parts["ring"]][1]))
	last_keys[pose_name] = parts.duplicate()
	last_textures[pose_name] = tex()
	last_textures[pose_name].set_meta("ground_gap", base.get_meta("ground_gap", 0.0))
	return last_textures[pose_name]


func shape(center: Vector2, vectors: Array, material: Color) -> void:
	var points := []
	for offset in vectors:
		points.append(center + Vector2(offset[0], offset[1]))
	p(points, ramp(material))
	for i in points.size():
		ln(points[i], points[(i + 1) % points.size()], material.darkened(0.48), 2)


func draw_chest(pose: Array, view: String, id: String) -> void:
	var style: Array = STYLES[id]
	var base := Color(style[0])
	var trim := Color(style[1])
	var center: Vector2 = pose[1]
	var width: float = pose[7]
	var plate: bool = id in ["stone", "forge", "braslav", "krevo"]
	var robe: bool = id in ["fog", "zyuzya", "marsh", "stars"]
	if plate:
		shape(center, [[-width, -19], [-width * 0.48, -30], [width * 0.63, -23], [width, -5],
			[width * 0.67, 21], [0, 29], [-width * 0.61, 22]], base)
		for y in [4, 12, 20]:
			var span := width * (0.74 - float(y) * 0.012)
			ln(center + Vector2(-span, y - 3), center + Vector2(span, y), base.lightened(0.25), 2)
		for s: float in [-1, 1]:
			var shoulder := center + Vector2(s * width * 0.88, -17)
			shape(shoulder, [[-11, -5], [0, -13], [11, -6], [12, 6], [0, 11], [-10, 4]], base.lightened(0.15))
			c(shoulder.x, shoulder.y - 3, 2.8, trim)
	elif robe:
		var hem := Vector2(center.x, float(pose[4]) + 13.0)
		shape(hem, [[-width * 0.73, -15], [-width * 0.95, 4], [-width * 0.42, 17], [0, 10],
			[width * 0.56, 16], [width * 0.84, 0], [width * 0.57, -15]], base.darkened(0.08))
		for s: float in [-1, 1]:
			ln(center + Vector2(s * width * 0.66, -17), hem + Vector2(s * width * 0.57, 9), trim.darkened(0.19), 3)
	else:
		var sash_start := center + Vector2(-width * 0.58, -16)
		var sash_end := center + Vector2(width * 0.49, 25)
		ln(sash_start, sash_end, base.darkened(0.45), 8)
		ln(sash_start, sash_end, trim.darkened(0.22), 3)
	var badge := center + Vector2(0 if view == "down" else 9, 3)
	c(badge.x, badge.y, 8.5, Color(base.darkened(0.42), 0.9))
	draw_mark(badge, 7, trim, style[3])


func draw_head(head: Vector2, view: String, id: String) -> void:
	var style: Array = STYLES[id]
	var base := Color(style[0])
	var trim := Color(style[1])
	var side := view in ["right", "battle"]
	var w := 49.0 if view != "battle" else 33.0
	var h := 28.0 if view != "battle" else 20.0
	var form: String = style[2]
	var peak := -h - 8.0
	if form in ["tower", "crest", "crown"]:
		peak = -h - 15.0
	var points := [[-w, 1], [-w * 0.80, -h * 0.73], [-w * 0.39, peak + 7], [w * 0.15, peak],
		[w * 0.74, -h * 0.68], [w, 0], [w * 0.57, 12], [-w * 0.42, 14]]
	if form == "brim":
		points = [[-w - 8, 5], [-w * 0.74, -7], [-w * 0.55, -h], [10, peak], [w * 0.68, -h], [w, -4], [w + 7, 5], [w * 0.55, 14], [-w * 0.68, 13]]
	elif form in ["plate", "crown"]:
		points[2] = [-w * 0.56, peak + 4]
		points[5] = [w, 10]
	elif form == "leaf":
		points[1] = [-w - 4, -h - 5]
		points[4] = [w + 3, -h - 6]
	elif form == "crest":
		points[3] = [-1, peak - 7]
		points.insert(4, [15, peak + 1])
	if view == "up":
		points[6] = [w * 0.65, 36]
		points[7] = [-w * 0.57, 35]
	elif side:
		points[6] = [w * 0.20, 10]
		points[7] = [-w * 0.50, 23]
	shape(head, points, base)
	var bar_y := 5.0 if view == "down" else 2.5
	if form in ["plate", "crest", "crown"]:
		ln(head + Vector2(-w * 0.85, bar_y), head + Vector2(w * 0.82, bar_y - 4), trim.darkened(0.12), 5)
		ln(head + Vector2(-7, peak + 7), head + Vector2(-1, bar_y), trim, 3)
		if form in ["crest", "crown"]:
			for pin in [-1, 0, 1]:
				c(head.x + pin * 17, head.y - 8 + absi(pin) * 4, 3, trim)
	elif form == "fur":
		for i in 12:
			var x := head.x - w * 0.82 + i * w * 0.15
			c(x, head.y + bar_y + 3 * sin(i * 0.8), 3.8, trim.darkened(0.15 if i % 2 == 0 else 0.03))
	else:
		ln(head + Vector2(-w * 0.85, bar_y), head + Vector2(w * 0.77, bar_y - 3), trim.darkened(0.13), 3)
		if form == "feather":
			shape(head + Vector2(-w * 0.63, -13), [[-19, -20], [-1, -14], [6, 9], [-4, 5]], trim)
	draw_mark(head + Vector2(9 if side else 1, -12), 7, trim, style[3])


func draw_mark(at: Vector2, size: float, color: Color, mark: String) -> void:
	match mark:
		"wave":
			for i in 3:
				ln(at + Vector2(-size + i * size * 0.65, 3), at + Vector2(-size * 0.5 + i * size * 0.65, -3), color, 3)
		"leaf", "reed", "flame":
			shape(at, [[0, -size], [size * 0.75, -1], [1, size], [-size * 0.65, 1]], color)
			ln(at + Vector2(-2, size * 0.65), at + Vector2(2, -size * 0.55), color.darkened(0.4), 2)
		"star", "snow", "sun":
			for i in (4 if mark == "star" else 6):
				var v := Vector2.from_angle(i * (PI / 2.0 if mark == "star" else PI / 3.0))
				ln(at, at + v * size, color, 2)
			c(at.x, at.y, 2.5, color.lightened(0.27))
		"rune", "chevron":
			ln(at + Vector2(-size, 1), at + Vector2(0, -size), color, 2)
			ln(at + Vector2(0, -size), at + Vector2(size, 1), color, 2)
			ln(at + Vector2(-size * 0.55, size * 0.66), at + Vector2(size * 0.58, size * 0.66), color, 2)
		_:
			shape(at, [[0, -size], [size, 0], [0, size], [-size, 0]], color)
