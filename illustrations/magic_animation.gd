extends RefCounted

const COLORS := {
	"fire": Color("#ff925c"), "water": Color("#81dcff"), "nature": Color("#a5eeb0"),
	"storm": Color("#ffe28c"), "stone": Color("#d4af81"), "dark": Color("#bb92f2"),
	"light": Color("#fff0b3"), "heal": Color("#b5f59d"), "ward": Color("#a6cfff"),
	"frost": Color("#c3f4ff"), "mana": Color("#7dcbff"), "might": Color("#ffa14e"),
	"sleep": Color("#d5b9f1"), "rage": Color("#ffb269"),
}
const TRAVEL_END := 0.47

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


func play(element: String, from: Vector2, to: Vector2, time: float, length: float, size := 1.0, form := "") -> void:
	spells.append({"element": element, "from": from, "to": to, "time": time, "length": length, "size": size, "form": form})


func update(time: float, in_battle: bool) -> void:
	if not in_battle:
		spells.clear()
		return
	for i in range(spells.size() - 1, -1, -1):
		if time - float(spells[i]["time"]) >= float(spells[i]["length"]):
			spells.remove_at(i)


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
		if element == "rage":
			rage(canvas, from, to, progress, size, light)
			continue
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
			if spell["form"] == "hex":
				var sign := to + Vector2(0, 8 - age * 10) * size
				rune(canvas, sign, (16 + 17 * age) * size, tint, (1.0 - age) * 0.82)
				for i in 3:
					spark(canvas, sign + Vector2((i - 1) * 17, -15 - age * 16) * size, 4.0 * size, tint, 1.0 - age)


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


func rage(canvas: CanvasItem, from: Vector2, to: Vector2, progress: float, size: float, light: bool) -> void:
	var amber := COLORS["rage"]
	var silver := Color("#fff5de")
	var charge := sin(PI * clampf(progress / 0.36, 0.0, 1.0))
	if light:
		glow(canvas, from, 42.0 * size, amber, charge * 0.66)
	else:
		for i in 18:
			var angle := i * 2.399 + progress * 9.0
			var radial := Vector2.from_angle(angle) * (37.0 - progress * 65.0) * size
			spark(canvas, from + radial * Vector2(1.0, 0.72), (1.2 + i % 4) * size, amber, charge)
	var axis := (to - from).normalized()
	var normal := axis.orthogonal()
	for slash in 3:
		var phase := (progress - 0.22 - slash * 0.11) / 0.52
		if phase <= 0.0 or phase >= 1.0:
			continue
		var advance := 1.0 - pow(1.0 - clampf(phase * 2.2, 0.0, 1.0), 2.0)
		var strength := minf(1.0, phase * 7.0) * pow(1.0 - phase, 0.8)
		var center := from.lerp(to, advance) + normal * (slash - 1) * 13.0 * size
		if light:
			glow(canvas, center, (33 + slash * 4) * size, amber if slash != 1 else silver, strength * 0.57)
			continue
		var curve := PackedVector2Array()
		var blade := PackedVector2Array()
		for i in 21:
			var q := i / 20.0
			var h := sin(q * PI)
			var at := center + normal * ((q - 0.5) * 112.0 * (1 if slash != 1 else -1)) * size
			at += axis * (h * 39.0 + (q - 0.5) * 45.0) * size
			curve.append(at)
			blade.append(at - axis * h * (11.0 + 8.0 * phase) * size)
		blade.reverse()
		var silhouette := curve.duplicate()
		silhouette.append_array(blade.slice(1, blade.size() - 1))
		canvas.draw_colored_polygon(silhouette, Color(amber, strength * 0.32))
		ribbon(canvas, curve, amber if slash != 1 else silver, (2.5 + slash * 0.45) * size, strength)
		for i in 9:
			var streak := Vector2.from_angle(i * 2.399) * (16 + phase * (30 + i * 3)) * size
			spark(canvas, center + streak, (1.1 + (i % 3) * 0.57) * size, silver, strength * 0.75)


func projectile(canvas: CanvasItem, from: Vector2, to: Vector2, progress: float, element: String, tint: Color, size: float) -> void:
	var lead := arc_point(from, to, progress)
	var direction := (to - from).normalized()
	var normal := direction.orthogonal()
	match element:
		"storm":
			lightning(canvas, from.lerp(to, maxf(0.0, progress - 0.32)), lead, progress, tint, size, 1.0)
		"stone", "frost", "nature":
			var shape := PackedVector2Array()
			var radius := (9.0 if element == "stone" else 6.5) * size
			for j in 6:
				var angle := TAU * j / 6.0 + progress * (5.0 if element == "stone" else 1.7)
				shape.append(lead + Vector2.from_angle(angle) * radius * (1.0 + sin(j * 2.0) * 0.24))
			canvas.draw_colored_polygon(shape, Color(tint.darkened(0.32), 0.91))
			for j in 6:
				canvas.draw_line(shape[j], shape[(j + 1) % 6], tint.lightened(0.4), 1.1, true)
			canvas.draw_line(lead, shape[2], tint.lightened(0.7), 1.4, true)
			for j in 5:
				var trail := arc_point(from, to, maxf(0.0, progress - (j + 1) * 0.06))
				spark(canvas, trail + normal * sin(progress * 7.0 + j) * 10 * size, (4.5 - j * 0.5) * size, tint, 0.84 - j * 0.12)
		"light":
			for j in 3:
				var ray := lead - direction * ((j + 1) * (18.0 + progress * 26.0)) * size
				ribbon(canvas, PackedVector2Array([ray + normal * (j - 1) * 12 * size, lead]), tint, (4.6 - j) * size, 0.82)
			spark(canvas, lead, 10.0 * size, tint.lightened(0.55), 0.95)
		"dark":
			for j in 3:
				var points := PackedVector2Array()
				for i in 16:
					var q := maxf(0.0, progress - (15 - i) * 0.026)
					points.append(arc_point(from, to, q) + normal * sin(q * 26.0 + j * 2.1) * (6 + j * 3) * size)
				ribbon(canvas, points, tint.darkened(j * 0.13), (4.5 - j * 0.7) * size, 0.78)
			canvas.draw_circle(lead, 6 * size, Color("#29193c", 0.94), true, -1.0, true)
		_:
			for j in 3:
				var points := PackedVector2Array()
				for i in 16:
					var q := maxf(0.0, progress - (15 - i) * 0.019)
					var curl := sin(q * 25.0 + j * 2.0) * (6.0 + j * 2.0) * size
					points.append(arc_point(from, to, q) + normal * curl)
				ribbon(canvas, points, tint, (5.0 - j * 1.3) * size, 0.83 - j * 0.12)
			for i in 7:
				var q := maxf(0.0, progress - i * 0.035)
				var point := arc_point(from, to, q) + normal * sin(progress * 18.0 + i * 2.8) * (i + 1) * size
				spark(canvas, point, (2.7 - i * 0.20) * size, tint.lightened(0.35), 0.8 - i * 0.09)
			canvas.draw_circle(lead, 3.6 * size, Color(tint.lightened(0.7), 0.94), true, -1.0, true)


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
			glow(canvas, at + Vector2(0, -6), 36 * size, tint, alpha * 0.44)
			for i in 7:
				var x := (i - 3) * 5.0
				var height := (18.0 + (3 - absi(i - 3)) * 7.0) * growth
				var tongue := PackedVector2Array()
				for j in 17:
					var v := j / 16.0
					tongue.append(at + Vector2(x * (0.62 + v * 0.55) + sin(i + q * 9.0 + v * 7.0) * v * 12.0, 9.0 - height * v) * size)
				ribbon(canvas, tongue, tint, (4.0 + i % 3) * size, alpha)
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
			for j in 3:
				var angle := -0.5 + j * 1.8
				var edge := at + Vector2.from_angle(angle) * Vector2(34.0, 16.0) * size * growth
				lightning(canvas, at + Vector2(0, 9) * size, edge, q + j, tint, size * 0.64, alpha)
		"stone", "frost":
			var ice := element == "frost"
			for i in 7:
				var x := (i - 3) * 6.3 * size
				var anchor := at + Vector2(x, 13 * size)
				var h := (23.0 + 19.0 * absf(sin(i * 2.25))) * growth * size
				canvas.draw_colored_polygon(PackedVector2Array([anchor + Vector2(-4, 0) * size,
					anchor + Vector2(x * 0.12 - 2, -h * 0.78), anchor + Vector2(x * 0.16, -h),
					anchor + Vector2(x * 0.16 + 5.5, -h * 0.65), anchor + Vector2(5, 0) * size]),
					Color(tint.darkened((0.07 if ice else 0.27) + i * 0.025), alpha))
				canvas.draw_line(anchor + Vector2(x * 0.16, -h), anchor, Color(tint.lightened(0.52), alpha), 1.2, true)
		"dark":
			canvas.draw_circle(at, (10 + 16 * growth) * size, Color("#1c1437", 0.65 * alpha), true, -1.0, true)
			for i in 3:
				canvas.draw_arc(at, (12 + i * 7 + 7 * growth) * size, q * TAU + i, q * TAU + i + 4.9, 35, Color(tint, alpha * (0.9 - i * 0.20)), 2.0 - i * 0.4, true)
		"ward":
			var shell := PackedVector2Array()
			for i in 33:
				var angle := i / 32.0 * TAU
				shell.append(at + Vector2.from_angle(angle) * Vector2(37, 46) * size * (0.76 + 0.24 * growth))
			canvas.draw_colored_polygon(shell.slice(0, 32), Color(tint, alpha * 0.12))
			ribbon(canvas, shell, tint, 2.4 * size, alpha * 0.84)
			for i in 6:
				var a := i * TAU / 6.0 + q * 0.7
				spark(canvas, at + Vector2.from_angle(a) * Vector2(37, 46) * size, 3.2 * size, tint, alpha)
		"sleep":
			for i in 6:
				var pt := at + Vector2(sin(q * 5.0 + i) * (8.0 + i * 3.0), -q * 43.0 - i * 2.0) * size
				glow(canvas, pt, (10 + i) * size, tint, alpha * 0.58)
				spark(canvas, pt, (2.1 + i % 3) * size, tint, alpha * 0.78)
		"heal", "mana", "might":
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
