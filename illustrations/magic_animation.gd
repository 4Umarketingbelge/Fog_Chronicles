extends RefCounted

const COLORS := {
	"fire": Color("#ff925c"), "water": Color("#81dcff"), "nature": Color("#a5eeb0"),
	"storm": Color("#ffe28c"), "stone": Color("#d4af81"), "dark": Color("#bb92f2"),
	"light": Color("#fff0b3"), "heal": Color("#b5f59d"), "ward": Color("#a6cfff"),
}
const TRAVEL_END := 0.53

var spells: Array[Dictionary] = []
var halo: GradientTexture2D


func _init() -> void:
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.41, 1.0])
	gradient.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.35), Color(1, 1, 1, 0)])
	halo = GradientTexture2D.new()
	halo.gradient = gradient
	halo.width = 64
	halo.height = 64
	halo.fill = GradientTexture2D.FILL_RADIAL
	halo.fill_from = Vector2(0.5, 0.5)
	halo.fill_to = Vector2(0.5, 0.0)


func play(element: String, from: Vector2, to: Vector2, time: float, length: float, size := 1.0) -> void:
	spells.append({"element": element, "from": from, "to": to, "time": time, "length": length, "size": size})


func update(time: float, in_battle: bool) -> void:
	if not in_battle:
		spells.clear()
		return
	while not spells.is_empty():
		var first := spells[0]
		if time - float(first["time"]) < float(first["length"]):
			break
		spells.pop_front()


func draw(canvas: CanvasItem, time: float, light: bool) -> void:
	for spell in spells:
		var progress := (time - float(spell["time"])) / float(spell["length"])
		if progress < 0.0 or progress >= 1.0:
			continue
		var element: String = spell["element"]
		var tint: Color = COLORS.get(element, COLORS["light"])
		var size: float = spell["size"]
		var from: Vector2 = spell["from"]
		var to: Vector2 = spell["to"]
		if from != to and progress < TRAVEL_END:
			var flight := clampf((progress - 0.12) / (TRAVEL_END - 0.12), 0.0, 1.0)
			var point := arc_point(from, to, flight)
			if light:
				glow(canvas, point, 25.0 * size, tint, 0.45)
			else:
				if progress < 0.22:
					rune(canvas, from, progress * 60.0 * size, tint, 1.0 - progress / 0.22)
				projectile(canvas, from, to, flight, element, tint, size)
			continue
		var age := (progress - TRAVEL_END) / (1.0 - TRAVEL_END) if from != to else progress
		var strength := sin(PI * pow(clampf(age, 0.0, 1.0), 0.65))
		if light:
			glow(canvas, to, (25.0 + age * 28.0) * size, tint, strength * 0.55)
		else:
			impact(canvas, to, age, size, element, tint)


func arc_point(a: Vector2, b: Vector2, q: float) -> Vector2:
	return a.lerp(b, q) + Vector2(0, -sin(q * PI) * minf(a.distance_to(b) * 0.16, 23.0))


func glow(canvas: CanvasItem, at: Vector2, radius: float, tint: Color, strength: float) -> void:
	canvas.draw_texture_rect(halo, Rect2(at - Vector2.ONE * radius, Vector2.ONE * radius * 2.0), false, Color(tint, strength))


func rune(canvas: CanvasItem, at: Vector2, radius: float, tint: Color, alpha: float) -> void:
	canvas.draw_arc(at, radius, 0.0, TAU, 30, Color(tint, alpha), 0.65, true)
	for i in 6:
		var dir := Vector2.from_angle(i * TAU / 6.0)
		canvas.draw_line(at + dir * (radius - 2.0), at + dir * (radius + 2.0), Color(tint, alpha), 0.8, true)


func ribbon(canvas: CanvasItem, points: PackedVector2Array, tint: Color, width: float, alpha: float) -> void:
	canvas.draw_polyline(points, Color(tint, alpha * 0.28), width + 2.3, true)
	canvas.draw_polyline(points, Color(tint, alpha * 0.82), width, true)
	canvas.draw_polyline(points, Color(tint.lightened(0.7), alpha), maxf(0.55, width * 0.39), true)


func spark(canvas: CanvasItem, at: Vector2, radius: float, ink: Color, alpha: float) -> void:
	canvas.draw_colored_polygon(PackedVector2Array([
		at + Vector2(0, -radius), at + Vector2(radius * 0.46, 0),
		at + Vector2(0, radius), at + Vector2(-radius * 0.46, 0),
	]), Color(ink, alpha))


func projectile(canvas: CanvasItem, from: Vector2, to: Vector2, progress: float, element: String, tint: Color, size: float) -> void:
	var lead := arc_point(from, to, progress)
	var direction := (to - from).normalized()
	var normal := direction.orthogonal()
	if element == "storm":
		lightning(canvas, from.lerp(to, maxf(0.0, progress - 0.26)), lead, progress, tint, size, 1.0)
	else:
		var points := PackedVector2Array()
		for i in 14:
			var q := maxf(0.0, progress - (13 - i) * 0.022)
			var wiggle := sin(q * 22.0) * 3.5 * size if element in ["water", "dark", "nature"] else 0.0
			points.append(arc_point(from, to, q) + normal * wiggle)
		ribbon(canvas, points, tint, (4.8 if element == "fire" else 3.2) * size, 0.85)
		for i in 7:
			var q := maxf(0.0, progress - i * 0.035)
			var point := arc_point(from, to, q) + normal * sin(progress * 18.0 + i * 2.8) * (i + 1) * size
			spark(canvas, point, (2.1 - i * 0.15) * size, tint.lightened(0.35), 0.8 - i * 0.09)
	canvas.draw_circle(lead, 3.2 * size, Color(tint.lightened(0.7), 0.94), true, -1.0, true)


func lightning(canvas: CanvasItem, from: Vector2, to: Vector2, seed: float, tint: Color, size: float, alpha: float) -> void:
	var points := PackedVector2Array([from])
	var sideways := (to - from).normalized().orthogonal()
	for i in range(1, 9):
		var q := i / 9.0
		points.append(from.lerp(to, q) + sideways * sin(seed * 31 + i * 13.17) * 5.2 * size)
	points.append(to)
	ribbon(canvas, points, tint, 2.0 * size, alpha)
	for i in [3, 5, 7]:
		var branch: Vector2 = points[i]
		var tip: Vector2 = branch + sideways * (-1.0 if i == 5 else 1.0) * (7.0 + i * 1.2) * size
		ribbon(canvas, PackedVector2Array([branch, branch.lerp(tip, 0.5) + Vector2(4, -2) * size, tip]), tint, 0.75 * size, alpha * 0.72)


func impact(canvas: CanvasItem, at: Vector2, q: float, size: float, element: String, tint: Color) -> void:
	var alpha := pow(1.0 - q, 0.85)
	var growth := 1.0 - pow(1.0 - q, 3)
	match element:
		"fire":
			for i in 7:
				var x := (i - 3) * 5.0
				var height := (18.0 + (3 - absi(i - 3)) * 7.0) * growth
				var tip := at + Vector2(x + sin(i + q * 9.0) * 4.0, -height) * size
				var base := at + Vector2(x * 0.64, 9.0) * size
				ribbon(canvas, PackedVector2Array([base, base.lerp(tip, 0.44) + Vector2(4 * size, 0), tip]), tint, (3.1 + (i % 3)) * size, alpha)
		"water":
			for i in 3:
				var points := PackedVector2Array()
				for j in 17:
					var v := j / 16.0
					var x := (v - 0.5) * (24 + 70 * growth)
					var y := 10 - sin(v * PI) * (15.0 + i * 5.0) * growth + sin(v * TAU + i) * 4.0
					points.append(at + Vector2(x, y - i * 6.0) * size)
				ribbon(canvas, points, tint, (3.2 - i * 0.65) * size, alpha * (1.0 - i * 0.12))
		"nature":
			for i in 4:
				var points := PackedVector2Array()
				for j in 13:
					var v := j / 12.0
					var x := sin(v * PI * 1.55 + i * 1.7 + q * 2.0) * (9 + v * 20.0) * growth
					points.append(at + Vector2(x, 13 - v * 51.0 * growth) * size)
				ribbon(canvas, points, tint, 2.8 * size, alpha)
				for j in [5, 9, 12]:
					spark(canvas, points[j], (3.1 + sin(q * 5.0 + j)) * size, tint.lightened(0.27), alpha)
		"storm":
			lightning(canvas, at + Vector2(7, -79) * size, at + Vector2(0, 7) * size, floor(q * 7.0) / 7.0, tint, size, alpha)
			rune(canvas, at + Vector2(0, 10), (6.0 + 29.0 * growth) * size, tint, alpha * 0.63)
		"stone":
			for i in 7:
				var x := (i - 3) * 6.3 * size
				var anchor := at + Vector2(x, 13 * size)
				var h := (23.0 + 19.0 * absf(sin(i * 2.25))) * growth * size
				canvas.draw_colored_polygon(PackedVector2Array([anchor + Vector2(-4, 0) * size, anchor + Vector2(x * 0.16, -h), anchor + Vector2(5, 0) * size]), Color(tint.darkened(0.2 + i * 0.035), alpha))
				canvas.draw_line(anchor + Vector2(x * 0.16, -h), anchor, Color(tint.lightened(0.52), alpha), 1.2, true)
		"dark":
			canvas.draw_circle(at, (10 + 16 * growth) * size, Color("#1c1437", 0.65 * alpha), true, -1.0, true)
			for i in 3:
				canvas.draw_arc(at, (12 + i * 7 + 7 * growth) * size, q * TAU + i, q * TAU + i + 4.9, 35, Color(tint, alpha * (0.9 - i * 0.20)), 2.0 - i * 0.4, true)
		"heal", "ward":
			for i in 3:
				var center := at + Vector2(0, -q * (11.0 + i * 7) + i * 5.0) * size
				rune(canvas, center, (10.0 + i * 3 + growth * 11) * size, tint, alpha * (0.82 - i * 0.13))
			for i in 8:
				var drift := Vector2(cos(q * 4.0 + i * 2.5) * 17.0, -5 - q * (12 + i * 2)) * size
				spark(canvas, at + drift, (2.1 + i % 2) * size, tint.lightened(0.5), alpha)
		_:
			rune(canvas, at, (9 + growth * 20.0) * size, tint, alpha)
			for i in 8:
				var ray := Vector2.from_angle(i * TAU / 8 + q * 0.25)
				var inner := at + ray * 7.0 * size
				var outer := at + ray * (13.0 + 29 * growth) * size
				ribbon(canvas, PackedVector2Array([inner, outer]), tint, 1.7 * size, alpha)
	for i in 13:
		var ray := Vector2.from_angle(i * 2.399 + q * 0.18)
		var point := at + ray * (8.0 + (15 + i % 5 * 5) * growth) * size + Vector2(0, q * q * 12.0)
		spark(canvas, point, (1.1 + (i % 4) * 0.44) * size, tint.lightened(0.45), alpha * (0.64 + 0.024 * i))
