# Процедурный пиксель-арт: всё рисуется кодом с освещением, дизерингом и обводкой.
extends RefCounted

const BAYER := [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5]
const LIGHT := Vector3(-0.55, -0.65, 0.52)
const GRASS := Color("#67b84a")
const FGRASS := Color("#3f8a52")
const ASH := Color("#8e7c6c")
const SNOW := Color("#dfe8f2")
const SAND := Color("#dcb879")
const WATER := Color("#3a8ee0")
const WOOD := Color("#a8703c")
const STONE := Color("#8e8a96")
const INK := Color("#160f1e")
const HERO_LINEN := Color("#fff0c8")
const HERO_STITCH := Color("#c77640")

var img: Image
var u := 1.0
var clustered_shading := false
var rng := RandomNumberGenerator.new()


# ---------- палитры ----------
static func hue_toward(h: float, target: float, amt: float) -> float:
	var d := wrapf(target - h, -0.5, 0.5)
	return wrapf(h + clampf(d, -amt, amt), 0.0, 1.0)


# 5 оттенков от тёмного к светлому, со сдвигом тона (тени — в синеву, блики — в желтизну)
static func ramp(base: Color) -> Array:
	var out := []
	for k in [-2, -1, 0, 1, 2]:
		var h := base.h
		var s := base.s
		var v := base.v
		if k < 0:
			h = hue_toward(h, 0.70, 0.03 * -k)
			s = minf(1.0, s + 0.07 * -k)
			v = v * (1.0 - 0.21 * -k)
		elif k > 0:
			h = hue_toward(h, 0.14, 0.025 * k)
			s = s * (1.0 - 0.16 * k)
			v = minf(1.0, v + (1.0 - v) * 0.3 * k + 0.05 * k)
		out.append(Color.from_hsv(h, s, v, base.a))
	return out


# ---------- примитивы ----------
func canvas(w: int, h: int, unit := 1.0, use_clustered_shading := false) -> void:
	img = Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	u = unit
	clustered_shading = use_clustered_shading


func tex() -> ImageTexture:
	return ImageTexture.create_from_image(img)


func px(x: int, y: int, c: Color) -> void:
	if x >= 0 and y >= 0 and x < img.get_width() and y < img.get_height():
		if c.a < 1.0:
			img.set_pixel(x, y, img.get_pixel(x, y).blend(c))
		else:
			img.set_pixel(x, y, c)


func shade(rp: Array, l: float, x: int, y: int) -> Color:
	if clustered_shading:
		var dither: float = BAYER[((y >> 1) & 3) * 4 + ((x >> 1) & 3)] / 16.0 - 0.47
		return rp[clampi(int(floor(l * 4.0 + 0.5 + dither * 0.38)), 0, 4)]
	var b: float = BAYER[(y & 3) * 4 + (x & 3)] / 16.0 - 0.47
	return rp[clampi(int(floor(l * 4.0 + 0.5 + b * 0.85)), 0, 4)]


# затенённый эллипс (координаты в «единицах дизайна», умножаются на u)
func e(cx: float, cy: float, rx: float, ry: float, rp: Array, clip := 9999.0, amb := 0.22) -> void:
	cx *= u
	cy *= u
	rx *= u
	ry *= u
	clip *= u
	var L := LIGHT.normalized()
	for y in range(int(floor(cy - ry)), int(ceil(cy + ry)) + 1):
		if y + 0.5 > clip:
			continue
		for x in range(int(floor(cx - rx)), int(ceil(cx + rx)) + 1):
			var nx := (x + 0.5 - cx) / rx
			var ny := (y + 0.5 - cy) / ry
			var d := nx * nx + ny * ny
			if d > 1.0:
				continue
			var n := Vector3(nx, ny, sqrt(1.0 - d))
			var l := clampf(amb + (1.0 - amb) * maxf(0.0, n.dot(L)) * 1.25, 0.0, 1.0)
			px(x, y, shade(rp, l, x, y))


func c(cx: float, cy: float, r: float, col: Color) -> void:
	cx *= u
	cy *= u
	r *= u
	for y in range(int(floor(cy - r)), int(ceil(cy + r)) + 1):
		for x in range(int(floor(cx - r)), int(ceil(cx + r)) + 1):
			if Vector2(x + 0.5 - cx, y + 0.5 - cy).length() <= r:
				px(x, y, col)


func p(pts: Array, rp: Array) -> void:
	var poly := PackedVector2Array()
	for q in pts:
		poly.append(q * u)
	var r := Rect2(poly[0], Vector2.ZERO)
	for q in poly:
		r = r.expand(q)
	var sz := r.size.max(Vector2.ONE)
	for y in range(int(r.position.y), int(r.end.y) + 1):
		for x in range(int(r.position.x), int(r.end.x) + 1):
			var q := Vector2(x + 0.5, y + 0.5)
			if Geometry2D.is_point_in_polygon(q, poly):
				var rel := (q - r.position) / sz
				px(x, y, shade(rp, clampf(1.0 - rel.x * 0.35 - rel.y * 0.55, 0.0, 1.0), x, y))


func r(x: float, y: float, w: float, h: float, rp: Array) -> void:
	var x0 := int(round(x * u))
	var y0 := int(round(y * u))
	var w0 := maxi(1, int(round(w * u)))
	var h0 := maxi(1, int(round(h * u)))
	for yy in h0:
		for xx in w0:
			var l := 0.85 - 0.45 * float(yy) / h0 - 0.3 * float(xx) / w0
			px(x0 + xx, y0 + yy, shade(rp, l, x0 + xx, y0 + yy))


func ln(a: Vector2, b: Vector2, col: Color, w := 1.0) -> void:
	a *= u
	b *= u
	var n := int(ceil(a.distance_to(b))) + 1
	for i in n + 1:
		var q := a.lerp(b, float(i) / n)
		if w <= 1.0:
			px(int(q.x), int(q.y), col)
		else:
			for oy in int(w):
				for ox in int(w):
					px(int(q.x) + ox, int(q.y) + oy, col)


func eye(cx: float, cy: float, rad: float, iris := Color("#3a2a20"), look := Vector2(0, 0.2)) -> void:
	if rad * u < 2.2:
		c(cx, cy, maxf(rad * 0.6, 0.8 / u), INK)
		return
	c(cx, cy, rad, Color("#fbfbf2"))
	c(cx + look.x * rad * 0.3, cy + look.y * rad * 0.3, rad * 0.62, iris)
	c(cx + look.x * rad * 0.3, cy + look.y * rad * 0.3, rad * 0.33, INK)
	px(int((cx - rad * 0.25) * u), int((cy - rad * 0.3) * u), Color.WHITE)


# обводка по контуру цветом соседнего пикселя (тёмная, с оттенком)
func outline() -> void:
	var src := img.duplicate() as Image
	var w := img.get_width()
	var h := img.get_height()
	for y in h:
		for x in w:
			if src.get_pixel(x, y).a > 0.4:
				continue
			for o in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var q: Vector2i = Vector2i(x, y) + o
				if q.x < 0 or q.y < 0 or q.x >= w or q.y >= h:
					continue
				var nc := src.get_pixel(q.x, q.y)
				if nc.a > 0.6:
					img.set_pixel(x, y, Color.from_hsv(hue_toward(nc.h, 0.72, 0.06), minf(1.0, nc.s + 0.15), nc.v * 0.25))
					break


func hash01(x: int, y: int, s: int) -> float:
	var h := (x * 374761393 + y * 668265263 + s * 2147483) & 0x7fffffff
	h = ((h ^ (h >> 13)) * 1274126177) & 0x7fffffff
	return float(h % 1000) / 1000.0


# ---------- тайлы 16x16 ----------
func grass_img(base: Color, v: int) -> Image:
	canvas(16, 16)
	var rp := ramp(base)
	rng.seed = v * 977 + 13
	for y in 16:
		for x in 16:
			var n := rng.randf()
			img.set_pixel(x, y, rp[1] if n < 0.1 else (rp[3] if n < 0.16 else rp[2]))
	for i in 3:
		var x := rng.randi_range(1, 14)
		var y := rng.randi_range(2, 14)
		px(x - 1, y - 1, rp[1])
		px(x, y, rp[1])
		px(x + 1, y - 1, rp[1])
		px(x, y - 1, rp[3])
	if v == 3:
		for i in 2:
			var x := rng.randi_range(2, 13)
			var y := rng.randi_range(2, 13)
			px(x, y, Color("#fff8e0") if i == 0 else Color("#f8d84a"))
	return img


func tile(key: String) -> ImageTexture:
	var k := key.split(":")
	var t := k[0]
	var a := int(k[1]) if k.size() > 1 else 0
	var b := int(k[2]) if k.size() > 2 else 0
	match t:
		"grass":
			grass_img(GRASS, a)
		"fgrass":
			grass_img(FGRASS, a)
		"tall", "ftall":
			tall(GRASS if t == "tall" else FGRASS, a)
		"ash":
			grass_img(ASH, a)
		"snow":
			grass_img(SNOW, a)
		"ashtall":
			tall(ASH, a)
		"snowtall":
			tall(SNOW, a)
		"path":
			path(a)
		"water":
			water(a, b)
		"tree":
			tree(a, false)
		"pine":
			tree(a, true)
		"bridge":
			bridge()
		"ledge":
			ledge()
		"cliff":
			cliff(a)
		"cave":
			cliff(0)
			cave()
		"sign":
			sign_tile()
		"rock":
			rock()
		"flower":
			flowers(a, b)
		"fence":
			fence()
		"cfloor":
			floor_tile(Color("#4a4a6a"), a, 0.35)
		"cwall":
			cwall(a)
		"crystal":
			floor_tile(Color("#4a4a6a"), 1, 0.35)
			crystal(a)
		"cexit":
			floor_tile(Color("#4a4a6a"), 2, 0.35)
			for y in 16:
				for x in 16:
					px(x, y, Color(1, 0.95, 0.8, 0.05 + 0.4 * y / 16.0))
		"tfloor":
			tfloor(a)
		"twall":
			twall()
		"pillar":
			tfloor(0)
			pillar()
		"up", "down":
			tfloor(1)
			stairs(t == "up")
		"texit":
			tfloor(2)
			r(3, 2, 10, 14, ramp(Color("#a03838")))
		"chest":
			if b == 1:
				tfloor(0)
			else:
				floor_tile(Color("#4a4a6a"), 0, 0.35)
			chest(a == 1)
		"void":
			canvas(16, 16)
			img.fill(Color("#0c0a14"))
		"hfloor":
			hfloor(a)
		"hwall":
			hwall(a)
		"bed":
			hfloor(0)
			bed(a)
		"hchest":
			hfloor(1)
			chest(false)
		"ledger":
			hfloor(2)
			ledger()
		"oven":
			hfloor(0)
			oven()
		"wbench":
			hfloor(1)
			wbench()
		"garden":
			hfloor(2)
			garden()
		"soil":
			soil()
		"hive":
			hive()
		"coop":
			coop()
		"board":
			board()
		"beacon":
			beacon(a)
		"pgate":
			pgate()
		"pgopen":
			pgopen()
		"hexit":
			hfloor(0)
			r(3, 3, 10, 11, ramp(Color("#a04848")))
			for y in range(4, 14, 3):
				for x in range(4, 13):
					px(x, y, Color(0.95, 0.8, 0.5, 0.5))
		_:
			grass_img(GRASS, 0)
	return tex()


func tall(base: Color, f: int) -> void:
	grass_img(base, 1)
	var rp := ramp(base.darkened(0.12))
	rng.seed = 555
	for row in [9, 15]:
		for i in 6:
			var bx: int = i * 3 + (1 if row == 9 else 0) + rng.randi_range(0, 1)
			var h := rng.randi_range(5, 7)
			for k in h:
				var y: int = row - k
				var col: Color = rp[mini(4, k * 5 / h)]
				var xo := f if (k > h - 3 and i % 2 == 0) else 0
				px(bx + xo, y, col)
				if k < 3:
					px(bx + 1, y, rp[maxi(0, k)])


func path(mask: int) -> void:
	var grass := grass_img(GRASS, 2).duplicate() as Image
	canvas(16, 16)
	var rp := ramp(SAND)
	rng.seed = 4242 + mask
	for y in 16:
		for x in 16:
			var n := rng.randf()
			img.set_pixel(x, y, rp[1] if n < 0.09 else (rp[3] if n < 0.18 else rp[2]))
	for i in 3:
		var x := rng.randi_range(2, 13)
		var y := rng.randi_range(2, 13)
		px(x, y, rp[0])
		px(x + 1, y, rp[1])
		px(x, y - 1, rp[4])
	var R := 5.0
	for y in 16:
		for x in 16:
			var d := 99.0
			if mask & 1: d = minf(d, y)
			if mask & 2: d = minf(d, 15 - x)
			if mask & 4: d = minf(d, 15 - y)
			if mask & 8: d = minf(d, x)
			for cn in [[1, 8, 0, 0], [1, 2, 15, 0], [4, 8, 0, 15], [4, 2, 15, 15]]:
				if (mask & cn[0]) and (mask & cn[1]):
					var cx: float = R if cn[2] == 0 else 15.0 - R
					var cy: float = R if cn[3] == 0 else 15.0 - R
					var inx: bool = (x < cx) if cn[2] == 0 else (x > cx)
					var iny: bool = (y < cy) if cn[3] == 0 else (y > cy)
					if inx and iny:
						d = minf(d, R - Vector2(x - cx, y - cy).length())
			var nz := hash01(x, y, mask) * 1.3
			if d < 1.2 + nz:
				img.set_pixel(x, y, grass.get_pixel(x, y))
			elif d < 2.4 + nz:
				img.set_pixel(x, y, rp[1])


func water(mask: int, f: int) -> void:
	canvas(16, 16)
	var rp := ramp(WATER)
	for y in 16:
		for x in 16:
			img.set_pixel(x, y, shade(rp, 0.55 - 0.12 * sin((x + y * 0.5) * 0.4), x, y))
	for k in 3:
		var wy := (k * 5 + 2) % 16
		var wx := (k * 6 + f * 3) % 16
		for i in 4:
			px((wx + i) % 16, wy, rp[3] if i == 0 or i == 3 else rp[4])
	px((f * 5 + 3) % 16, (f * 7 + 9) % 16, Color.WHITE)
	for y in 16:
		for x in 16:
			var d := 99.0
			if mask & 1: d = minf(d, y)
			if mask & 2: d = minf(d, 15 - x)
			if mask & 4: d = minf(d, 15 - y)
			if mask & 8: d = minf(d, x)
			var wob := 0.6 * sin((x + y) * 0.9 + f * 1.6)
			if d < 0.8 + wob * 0.5:
				img.set_pixel(x, y, Color("#f4fbff"))
			elif d < 2.0 + wob:
				img.set_pixel(x, y, rp[3])


func tree(v: int, pine: bool) -> void:
	grass_img(FGRASS if pine else GRASS, v % 3)
	for y in 16:
		for x in 16:
			var q := Vector2((x + 0.5 - 8.0) / 7.0, (y + 0.5 - 13.6) / 2.6)
			if q.length() <= 1.0:
				img.set_pixel(x, y, img.get_pixel(x, y).darkened(0.3))
	r(7, 9, 3, 6, ramp(WOOD.darkened(0.15)))
	var leaf := ramp(Color("#3f9a3c") if not pine else Color("#2c7046"))
	if v % 2 == 1:
		leaf = ramp(Color("#4aa83a") if not pine else Color("#2f7a50"))
	if pine:
		var dark := [leaf[0], leaf[0], leaf[0], leaf[0], leaf[0]]
		p([Vector2(8, -0.5), Vector2(1, 8.5), Vector2(15, 8.5)], dark)
		p([Vector2(8, 3.5), Vector2(0, 12.5), Vector2(16, 12.5)], dark)
		p([Vector2(8, 0.5), Vector2(2, 8), Vector2(14, 8)], leaf)
		p([Vector2(8, 4.5), Vector2(1, 12), Vector2(15, 12)], leaf)
	else:
		e(8, 6.5, 8.2, 7.2, [leaf[0], leaf[0], leaf[0], leaf[0], leaf[0]])
		e(8, 6.5, 7.4, 6.5, leaf)
		rng.seed = 77 + v
		for i in 16:
			var x := rng.randi_range(2, 13)
			var y := rng.randi_range(1, 11)
			if Vector2((x - 8) / 7.0, (y - 6.5) / 6.0).length() < 0.9:
				px(x, y, img.get_pixel(x, y).darkened(0.18) if i % 2 == 0 else img.get_pixel(x, y).lightened(0.12))


func bridge() -> void:
	canvas(16, 16)
	var rp := ramp(WOOD)
	for y in 16:
		for x in 16:
			var plank := x / 4
			var l := 0.65 + 0.1 * ((plank * 37) % 3) - 0.2 * float(y) / 16.0
			img.set_pixel(x, y, rp[1] if x % 4 == 3 else shade(rp, l, x, y))
	for x in 16:
		px(x, 0, rp[0])
		px(x, 1, rp[3])
		px(x, 14, rp[1])
		px(x, 15, rp[0])


func ledge() -> void:
	grass_img(GRASS, 0)
	var rp := ramp(Color("#9a7a4a"))
	for x in 16:
		var w := 1 if x % 5 == 2 else 0
		px(x, 9 + w, rp[4])
		px(x, 10 + w, rp[2])
		px(x, 11 + w, rp[1])
		px(x, 12 + w, rp[0])
		px(x, 13 + w, img.get_pixel(x, 13 + w).darkened(0.25))


func cliff(v: int) -> void:
	canvas(16, 16)
	var rp := ramp(STONE)
	rng.seed = 900 + v
	for y in 16:
		for x in 16:
			img.set_pixel(x, y, shade(rp, 0.6 - 0.25 * float(y) / 16.0 + rng.randf_range(-0.12, 0.12), x, y))
	for yy in [5, 11]:
		for x in 16:
			px(x, yy + (1 if (x + v) % 6 < 2 else 0), rp[1])
	for x in 16:
		px(x, 0, rp[4])
	for i in 2:
		var x := rng.randi_range(2, 13)
		ln(Vector2(x, rng.randi_range(1, 6)), Vector2(x + rng.randi_range(-2, 2), rng.randi_range(8, 14)), rp[0])


func cave() -> void:
	for y in 16:
		for x in 16:
			var q := Vector2((x + 0.5 - 8.0) / 5.8, (y + 0.5 - 14.0) / 10.5)
			if q.length() <= 1.0:
				img.set_pixel(x, y, Color("#06040c").lerp(Color("#2a2038"), clampf((y - 4) / 12.0, 0, 1) * 0.6))
			elif q.length() <= 1.18:
				img.set_pixel(x, y, ramp(STONE)[0])


func sign_tile() -> void:
	grass_img(GRASS, 1)
	var rp := ramp(WOOD)
	r(7, 8, 2, 7, rp)
	r(2, 2, 12, 7, ramp(WOOD.lightened(0.25)))
	for x in range(2, 14):
		px(x, 1, rp[0])
		px(x, 9, rp[0])
	for y in range(2, 9):
		px(1, y, rp[0])
		px(14, y, rp[0])
	for x in range(4, 12):
		px(x, 4, rp[1])
	for x in range(4, 10):
		px(x, 6, rp[1])


func rock() -> void:
	grass_img(GRASS, 2)
	var rp := ramp(STONE)
	e(8, 10, 7.2, 5.8, [rp[0], rp[0], rp[0], rp[0], rp[0]])
	e(8, 9.5, 6.5, 5.2, rp)


func flowers(f: int, v: int) -> void:
	grass_img(GRASS, v)
	rng.seed = 333 + v * 11
	var cols := [Color("#f05a5a"), Color("#f8d44a"), Color("#ffffff"), Color("#e87ad8"), Color("#6ab0ff")]
	for i in 4:
		var x := rng.randi_range(2, 13) + (f if i % 2 == 0 else 0)
		var y := rng.randi_range(3, 13)
		var col: Color = cols[rng.randi_range(0, cols.size() - 1)]
		px(x, y + 1, ramp(GRASS)[0])
		px(x - 1, y, col)
		px(x + 1, y, col)
		px(x, y - 1, col)
		px(x, y + 1, col.darkened(0.2))
		px(x, y, Color("#f8c030"))


func fence() -> void:
	grass_img(GRASS, 0)
	var rp := ramp(WOOD.lightened(0.1))
	r(0, 6, 16, 2, rp)
	r(0, 10, 16, 2, rp)
	r(2, 4, 2, 10, rp)
	r(12, 4, 2, 10, rp)
	for x in [2, 12]:
		px(x, 3, rp[4])
		px(x + 1, 3, rp[3])


# ---------- подземелья ----------
func floor_tile(base: Color, v: int, noise: float) -> void:
	canvas(16, 16)
	var rp := ramp(base)
	rng.seed = 4000 + v * 31
	for y in 16:
		for x in 16:
			img.set_pixel(x, y, shade(rp, 0.5 + rng.randf_range(-noise, noise) * 0.5, x, y))
	for i in 2 + v:
		var x := rng.randi_range(1, 14)
		var y := rng.randi_range(1, 14)
		px(x, y, rp[0])
		px(x + 1, y, rp[1])
	if v == 3:
		c(5, 11, 1.5, rp[3])


func cwall(v: int) -> void:
	canvas(16, 16)
	var rp := ramp(Color("#3a3654"))
	rng.seed = 4100 + v
	for y in 16:
		for x in 16:
			img.set_pixel(x, y, shade(rp, 0.55 - 0.3 * y / 16.0 + rng.randf_range(-0.15, 0.15), x, y))
	for x in 16:
		px(x, 0, rp[3])
		px(x, 1, rp[3] if (x + v) % 5 != 0 else rp[2])
		px(x, 15, rp[0])
		px(x, 14, rp[0] if (x * 3 + v) % 4 == 0 else rp[1])
	for yy in [5, 10]:
		for x in 16:
			if (x + yy + v * 3) % 7 < 5:
				px(x, yy + (1 if (x + v) % 6 < 2 else 0), rp[1])
	if v == 1:
		crystal_small(11, 6)


func crystal_small(x: int, y: int) -> void:
	var cr := ramp(Color("#7ad8f0"))
	p([Vector2(x, y - 4), Vector2(x + 2, y), Vector2(x, y + 2), Vector2(x - 2, y)], cr)
	px(x, y - 2, Color.WHITE)


func crystal(f: int) -> void:
	var cr := ramp(Color("#6ac8f0"))
	var cp := ramp(Color("#c07af0"))
	p([Vector2(4, 15), Vector2(3, 7), Vector2(6, 2), Vector2(8, 8), Vector2(7, 15)], cr)
	p([Vector2(7, 15), Vector2(9, 5), Vector2(11, 0), Vector2(13, 6), Vector2(12, 15)], cp)
	p([Vector2(11, 15), Vector2(13, 10), Vector2(15, 12), Vector2(14, 15)], cr)
	px(6, 4 + f, Color.WHITE)
	px(11, 2 + f, Color.WHITE)


func tfloor(v: int) -> void:
	canvas(16, 16)
	var rp := ramp(Color("#8a7a6a"))
	for y in 16:
		for x in 16:
			var bx := (x + (4 if (y / 8) % 2 == 1 else 0)) % 8
			var edge := y % 8 == 0 or bx == 0
			img.set_pixel(x, y, rp[1] if edge else shade(rp, 0.62 - 0.15 * float(y % 8) / 8.0 + hash01(x, y, v) * 0.1, x, y))


func twall() -> void:
	canvas(16, 16)
	var rp := ramp(Color("#6a6278"))
	for y in 16:
		for x in 16:
			var bx := (x + (8 if (y / 5) % 2 == 1 else 0)) % 16
			var edge := y % 5 == 4 or bx == 0
			img.set_pixel(x, y, rp[0] if edge else shade(rp, 0.6 - 0.2 * float(y % 5) / 5.0, x, y))
	for x in 16:
		px(x, 0, rp[4])


func pillar() -> void:
	var rp := ramp(Color("#b0a8b8"))
	e(8, 14, 6, 2, ramp(Color("#000000").lightened(0.15)))
	r(4, 2, 8, 12, rp)
	r(3, 0, 10, 3, rp)
	r(3, 12, 10, 3, rp)
	for y in range(3, 12):
		px(6, y, rp[1])
		px(9, y, rp[1])


func stairs(up: bool) -> void:
	var rp := ramp(Color("#a89880"))
	for i in 5:
		var y := i * 3 + 1
		var col: Color = rp[4 - i] if up else rp[i]
		r(2, y, 12, 3, [col, col, col, col, col])
		for x in range(2, 14):
			px(x, y + 2, rp[0])
	for y in 16:
		px(1, y, rp[0])
		px(14, y, rp[0])


func chest(open: bool) -> void:
	var wd := ramp(Color("#b06a30"))
	var gd := ramp(Color("#f0c040"))
	e(8, 14, 7, 2, ramp(Color("#000000").lightened(0.15)))
	r(2, 7, 12, 7, wd)
	if open:
		r(2, 3, 12, 4, ramp(Color("#3a2010")))
		c(8, 6, 2.0, Color("#fff4a0"))
	else:
		r(2, 3, 12, 5, ramp(Color("#c87a3a")))
		r(7, 6, 2, 3, gd)
	r(2, 7, 12, 1, gd)
	for y in range(3, 14):
		px(1, y, INK)
		px(14, y, INK)


func tower() -> ImageTexture:
	canvas(48, 96)
	var st := ramp(Color("#9a92a8"))
	r(4, 14, 40, 82, st)
	for y in range(18, 96, 6):
		for x in range(4, 44):
			px(x, y, st[1])
		for x in range(4 + (y / 6 % 2) * 5, 44, 10):
			for k in 6:
				px(x, y - k, st[1])
	for bx in range(2, 46, 8):
		r(bx, 4, 5, 10, st)
	r(2, 12, 44, 3, ramp(Color("#7a7288")))
	var gl := ramp(Color("#f0d070"))
	for wy in [26, 50]:
		r(21, wy, 6, 9, ramp(Color("#2a2438")))
		r(22, wy + 1, 4, 7, gl)
	r(16, 74, 16, 22, ramp(Color("#5a3a28")))
	c(24, 75, 8, Color("#5a3a28"))
	for y in range(70, 96):
		px(24, y, Color("#3a2418"))
	c(28, 86, 1.2, Color("#f0c040"))
	ln(Vector2(24, 4), Vector2(24, -2), Color("#5a4a3a"))
	outline()
	return tex()


# ---------- дом 80x64 ----------
func house(roof: Color, kind: String) -> ImageTexture:
	canvas(80, 64)
	var wall := ramp(Color("#efe2c4"))
	var wood := ramp(WOOD.darkened(0.2))
	r(4, 30, 72, 30, wall)
	for y in range(34, 58, 6):
		for x in range(4, 76):
			px(x, y, wall[1])
	for bx in [4, 39, 74]:
		r(bx, 30, 2, 30, wood)
	r(2, 57, 76, 7, ramp(STONE))
	for wx in [11, 52]:
		r(wx - 1, 37, 17, 15, wood)
		var glass := ramp(Color("#6aa8e8"))
		r(wx, 38, 15, 12, glass)
		for i in 5:
			px(wx + 3 + i, 40 + i, glass[4])
		for y in range(38, 50):
			px(wx + 7, y, wood[1])
		for x in range(wx, wx + 15):
			px(x, 44, wood[1])
		r(wx - 2, 51, 19, 2, wood)
	r(32, 39, 16, 20, ramp(WOOD))
	for x in [36, 40, 44]:
		for y in range(40, 59):
			px(x, y, ramp(WOOD)[1])
	c(45, 50, 1.2, Color("#f8d050"))
	r(30, 59, 20, 5, ramp(STONE.lightened(0.15)))
	r(56, 0, 9, 16, ramp(Color("#b0583c")))
	r(54, 0, 13, 3, ramp(Color("#6a3a30")))
	var rf := ramp(roof)
	p([Vector2(0, 35), Vector2(80, 35), Vector2(67, 6), Vector2(13, 6)], rf)
	for y in range(10, 35, 5):
		var t := (y - 6.0) / 29.0
		var x0 := int(lerpf(13, 0, t))
		var x1 := int(lerpf(67, 80, t))
		for x in range(x0, x1):
			px(x, y, rf[1])
			if (x + y * 3) % 8 == 0:
				px(x, y - 1, rf[1])
				px(x, y - 2, rf[1])
	for x in range(13, 67):
		px(x, 6, rf[4])
		px(x, 7, rf[3])
	for x in range(4, 76):
		px(x, 36, wall[0])
		px(x, 37, wall[1])
	if kind in ["shop", "healer", "forge", "alchemy"]:
		r(31, 26, 18, 10, ramp(WOOD.lightened(0.3)))
		if kind == "forge":
			r(34, 30, 12, 3, ramp(Color("#505060")))
			r(38, 33, 4, 2, ramp(Color("#505060")))
		elif kind == "alchemy":
			c(40, 32, 3.2, Color("#60d0a0"))
			r(39, 27, 2, 3, ramp(Color("#a0e0d0")))
		elif kind == "shop":
			c(40, 31, 3.2, Color("#f0c030"))
			c(40, 31, 1.6, Color("#c08010"))
		else:
			r(39, 27, 2, 8, ramp(Color("#e04848")))
			r(36, 30, 8, 2, ramp(Color("#e04848")))
	outline()
	return tex()


# ---------- люди 16x20 ----------
func person(dir: String, fr: int, col: Dictionary) -> ImageTexture:
	canvas(16, 20)
	var skin := ramp(col.get("skin", Color("#f4c8a0")))
	var hair := ramp(col.get("hair", Color("#4a3a8a")))
	var shirt := ramp(col.get("shirt", Color("#d84a3a")))
	var pants := ramp(col.get("pants", Color("#3a3a58")))
	var shoe := ramp(col.get("shoe", Color("#4a3428")))
	var style: String = col.get("style", "short")
	var flip := dir == "left"
	if flip:
		dir = "right"
	var side := dir == "right"
	var sw := 0 if fr == 0 else (1 if fr == 1 else -1)
	# ноги
	if not side:
		for leg in [[5, maxi(0, sw)], [9, maxi(0, -sw)]]:
			var x: int = leg[0]
			var lift: int = leg[1]
			for y in range(14 - lift, 18 - lift):
				px(x, y, pants[3])
				px(x + 1, y, pants[2])
			for y in range(18 - lift, 20 - lift):
				px(x, y, shoe[2])
				px(x + 1, y, shoe[1])
	else:
		var spread := 0 if fr == 0 else 2
		for x in [7 - spread, 7 + spread]:
			for y in range(14, 18):
				px(x, y, pants[2])
				px(x + 1, y, pants[1])
			px(x, 18, shoe[2])
			px(x + 1, 18, shoe[1])
			px(x + (1 if dir == "right" else 0), 19, shoe[1])
	# тело
	for y in range(9, 15):
		for x in range(4, 12):
			px(x, y, shirt[3] if x == 4 else (shirt[1] if x >= 10 else shirt[2]))
	for x in range(4, 12):
		px(x, 14, pants[1])
	if not side:
		for a in [[3, sw], [12, -sw]]:
			var ax: int = a[0]
			var off: int = a[1]
			for y in range(9 + maxi(0, -off), 13 + maxi(0, -off)):
				px(ax, y, shirt[3] if ax == 3 else shirt[1])
			px(ax, 13 + maxi(0, -off), skin[2])
	else:
		var ao := sw * (1 if dir == "right" else -1)
		for y in range(10, 14):
			px(7 + ao, y, shirt[1])
			px(8 + ao, y, shirt[1])
		px(7 + ao, 14, skin[2])
		px(8 + ao, 14, skin[1])
	# голова
	for y in range(1, 10):
		var x0 := 4 if (y == 1 or y == 9) else 3
		var x1 := 12 if (y == 1 or y == 9) else 13
		for x in range(x0, x1):
			px(x, y, skin[3] if x == 3 else (skin[1] if x == 12 else skin[2]))
	var hc: Array = hair
	if style == "cap" or style == "hood" or style == "helm":
		hc = ramp(col.get("cap", Color("#3868c8")))
	var hrows := 4
	if dir == "up":
		hrows = 9
	for y in range(0, hrows + 1):
		for x in range(3, 13):
			if y == 0 and (x < 5 or x > 10):
				continue
			if dir == "down" and y == 4 and x > 4 and x < 11 and x != 7:
				continue
			px(x, y, hc[3] if x < 6 else (hc[1] if x > 10 else hc[2]))
	if side:
		var bx := 3 if dir == "right" else 8
		for y in range(4, 8):
			for x in range(bx, bx + 5):
				px(x, y, hc[1] if x == bx else hc[2])
	elif dir == "down":
		for y in range(5, 8):
			px(3, y, hc[2])
			px(12, y, hc[1])
	if style == "long" or style == "hood":
		if dir == "up":
			for y in range(9, 13):
				for x in range(4, 12):
					px(x, y, hc[2] if x < 9 else hc[1])
		elif not side:
			for y in range(5, 12):
				px(3, y, hc[2])
				px(12, y, hc[1])
		else:
			var bx2 := 3 if dir == "right" else 10
			for y in range(8, 12):
				px(bx2, y, hc[2])
				px(bx2 + 1, y, hc[1])
	if style == "cap":
		if dir == "down":
			for x in range(3, 13):
				px(x, 4, hc[0])
		elif side:
			for x in range(9, 15):
				px(x, 4, hc[0])
	if style == "helm":
		for x in range(3, 13):
			px(x, 4, hc[0] if dir != "up" else hc[2])
		if dir == "down":
			px(7, 5, hc[1])
			px(8, 5, hc[1])
	if col.get("mail", false):
		for x in range(4, 12):
			px(x, 9, Color("#e0e6ee") if x % 2 == 0 else Color("#a8b0bc"))
	if style == "elder":
		var wh := ramp(Color("#f0f0f0"))
		for y in range(0, 4):
			for x in range(4, 12):
				px(x, y, skin[2])
		if dir != "up":
			for y in range(6, 11):
				for x in range(5, 11):
					if not (y == 10 and (x == 5 or x == 10)):
						px(x, y, wh[3] if x < 8 else wh[2])
		for y in range(3, 7):
			px(3, y, wh[2])
			px(12, y, wh[1])
	# глаза
	if dir == "down":
		for x in [5, 10]:
			px(x, 6, INK)
			px(x, 7, INK)
	elif side:
		var ex := 10 if dir == "right" else 5
		px(ex, 6, INK)
		px(ex, 7, INK)
	outline()
	if flip:
		img.flip_x()
	return tex()


# ---------- герой на карте: 16x20, три фазы шага ----------
const HERO_HEAD := {
	"down": [
		"......hH........",
		"....hhhhHHh.....",
		"...hhhhhHHKk....",
		"..kHhhHHKKKkk...",
		"..kHHKKKsKKkk...",
		"..kHKasssKsKk...",
		"..kKssasssakk...",
		"..ksasissisak...",
		"...kasssssak....",
		"....kaassaak....",
		".....kkkkk......",
	],
	"up": [
		"......hH........",
		"....hhhhHHh.....",
		"...hhhhhHHKk....",
		"..kHhhHHKKKkk...",
		"..kHHHHHKKKkk...",
		"..kHhHHKHKkkk...",
		"..kHHHHKHKkkk...",
		"..kKHHKHHKkkk...",
		"...kKHHHKKkk....",
		"....kKKKkkk.....",
		".....kkkkk......",
	],
	"right": [
		"......hH........",
		"....hhhhHHh.....",
		"...kHhhhhHHK....",
		"..kHHhHHKKKKk...",
		"..kHHHKKHKKKk...",
		"..kKHHKHKKssak..",
		"..kKHKssKssisk..",
		"...kKKassaassk..",
		"...kkKKasssak...",
		"....kkKaaaak....",
		".....kkkkkk.....",
	],
}
const HERO_COAT := {
	"down": [
		"...kJjffjjLk....",
		"..kJfFggfLLLk...",
		"..kJjBBjjbLLk...",
		"...kJjBbJLLk....",
		"...kJjBbJLLk....",
		"...kjfgfJLLk....",
		"....kkkkkkk.....",
	],
	"up": [
		"...kJjffjjLk....",
		"..kJfFfffbLLk...",
		"..kJjBBbjjLLk...",
		"...kJBAAbJLk....",
		"...kJBAAbJLk....",
		"...kJbBBbLkk....",
		"....kkkkkkk.....",
	],
	"right": [
		"....kJjffLLk....",
		"...kbJfgfLLLk...",
		"..kbbJjjbbLLk...",
		"..kBAJjBbJLk....",
		"..kbBJBBjLLk....",
		"...kkJfgfLkk....",
		".....kkkkkk.....",
	],
}


func sprite_rows(rows: Array, at: Vector2i, palette: Dictionary) -> void:
	for y in rows.size():
		var row: String = rows[y]
		for x in row.length():
			if row[x] != ".":
				px(at.x + x, at.y + y, palette[row[x]])


func hero_sprite(dir: String, frame: int, look: Dictionary) -> ImageTexture:
	canvas(16, 20)
	var flip := dir == "left"
	if flip:
		dir = "right"
	var skin := ramp(look["skin"])
	var hair := ramp(look["hair"])
	var jacket := ramp(look["shirt"])
	var pants := ramp(look["pants"])
	var boots := ramp(look.get("shoe", Color("#56362e")))
	var palette := {
		"k": Color("#241b31"), "h": hair[4], "H": hair[3], "K": hair[1],
		"s": skin[3], "a": skin[1], "i": Color("#342346"),
		"j": jacket[2], "J": jacket[3], "L": jacket[1],
		"f": HERO_LINEN, "F": Color("#fffbe1"), "g": HERO_STITCH,
		"b": Color("#533443"), "B": Color("#92604e"), "A": Color("#d79763"),
	}
	var stride := 0 if frame == 0 else (1 if frame == 1 else -1)
	for side: int in [-1, 1]:
		var x := 6 + (side if dir == "right" else side * 2)
		if dir == "right":
			x += 2 + side * stride
		var lift := maxi(0, side * stride) if dir != "right" else int(stride * side < 0)
		var y := 16 - lift
		for offset in 3:
			for leg_y in 3:
				px(x + offset, y + leg_y, pants[3 - offset])
			px(x + offset, y + 3, boots[1] if offset == 2 else boots[3])
		if dir == "right":
			px(x + 3, y + 3, boots[2])
		if look.get("greaves", false):
			px(x + 1, y + 2, Color("#c9d7e5"))
	var arm_swing := stride if dir != "up" else -stride
	if dir != "right":
		for side: int in [-1, 1]:
			var x := 2 if side == -1 else 12
			var y := 11 + mini(0, arm_swing * side)
			sprite_rows(["kJk", "kJk", "kfk", ".ak"], Vector2i(x, y), palette)
	sprite_rows(HERO_COAT[dir], Vector2i(0, 9), palette)
	if look.has("cape") and dir == "up":
		p([Vector2(4, 10), Vector2(11, 10), Vector2(13, 17), Vector2(3, 17)], ramp(look["cape"]))
		px(4, 16, HERO_LINEN)
		px(11, 16, HERO_LINEN)
	if look.get("mail", false):
		for mark in [Vector2i(4, 11), Vector2i(5, 12), Vector2i(10, 11)]:
			px(mark.x, mark.y, Color("#d6e5ec"))
	if dir == "right":
		sprite_rows(["kJk", "kJk", "kfk", ".ak"], Vector2i(9 + stride, 11), palette)
	var headgear: String = look.get("style", "")
	if headgear in ["helm", "hood"]:
		var cap := ramp(look["cap"])
		palette["h"] = cap[4]
		palette["H"] = cap[2]
		palette["K"] = cap[1]
	sprite_rows(HERO_HEAD[dir], Vector2i.ZERO, palette)
	if headgear == "helm":
		var edge := Color("#e0e9f1")
		ln(Vector2(4, 4), Vector2(10, 4), edge)
		if dir == "down":
			ln(Vector2(7, 4), Vector2(7, 7), edge)
	elif headgear == "hood":
		ln(Vector2(4, 4), Vector2(3, 8), palette["K"])
		ln(Vector2(11, 4), Vector2(12, 8), palette["K"])
	if flip:
		img.flip_x()
	return tex()


# ---------- герой в бою (вид со спины) 48x64 ----------
func hero_back(look := {}) -> ImageTexture:
	canvas(48, 64, 1.0, true)
	var pants := ramp(look.get("pants", Color("#3a3a58")))
	var shoe := ramp(look.get("shoe", Color("#4a3428")))
	p([Vector2(15, 44), Vector2(24, 43), Vector2(23, 58), Vector2(14, 58)], pants)
	p([Vector2(24, 44), Vector2(33, 43), Vector2(35, 57), Vector2(26, 58)], pants)
	if look.get("greaves", false):
		r(16, 47, 7, 2, ramp(Color("#d8e0ea")))
		r(26, 47, 7, 2, ramp(Color("#d8e0ea")))
	p([Vector2(14, 53), Vector2(23, 54), Vector2(22, 61), Vector2(12, 62), Vector2(12, 59)], shoe)
	p([Vector2(26, 54), Vector2(34, 53), Vector2(37, 59), Vector2(36, 61), Vector2(26, 61)], shoe)
	ln(Vector2(15, 55), Vector2(22, 56), shoe[3])
	ln(Vector2(27, 56), Vector2(34, 55), shoe[3])
	# оружие в правой руке
	var blade := ramp(look.get("blade", Color("#c8d4e0")))
	match look.get("weapon", "sword"):
		"stick":
			p([Vector2(39, 49), Vector2(42, 23), Vector2(40, 13), Vector2(43, 9), Vector2(46, 22), Vector2(42, 49)], ramp(WOOD))
			ln(Vector2(44, 25), Vector2(47, 19), Color("#856047"), 2.0)
			ln(Vector2(42, 19), Vector2(41, 12), Color("#e3b274"))
		"axe":
			ln(Vector2(41, 48), Vector2(43, 6), WOOD.darkened(0.2), 3)
			p([Vector2(43, 4), Vector2(48, 2), Vector2(48, 17), Vector2(43, 14)], blade)
		"staff":
			ln(Vector2(41, 58), Vector2(43, 6), WOOD, 3)
			e(43, 5, 4.5, 4.5, blade)
			c(41.5, 3.5, 1.3, Color(1, 1, 1, 0.8))
		"dagger":
			p([Vector2(39, 40), Vector2(43, 40), Vector2(45, 24), Vector2(43, 22)], blade)
			r(37, 38, 9, 3, ramp(Color("#e0b030")))
		"spear":
			ln(Vector2(40, 62), Vector2(44, 6), WOOD, 2)
			p([Vector2(42, 8), Vector2(46, 8), Vector2(45, 0), Vector2(44, -1)], blade)
			r(41, 8, 5, 2, ramp(Color("#e0b030")))
		"bow":
			for i in 9:
				var a0 := -1.25 + i * 0.3125
				var a1 := a0 + 0.3125
				if i < 8:
					ln(Vector2(36 + cos(a0) * 8, 30 + sin(a0) * 22), Vector2(36 + cos(a1) * 8, 30 + sin(a1) * 22), WOOD.darkened(0.1), 2)
			ln(Vector2(38.5, 9), Vector2(38.5, 51), Color(0.92, 0.9, 0.8, 0.9), 1)
			r(42, 26, 3, 8, ramp(WOOD))
		_:
			p([Vector2(39, 40), Vector2(43, 40), Vector2(46, 3), Vector2(43.5, 1)], blade)
			r(36, 38, 11, 3, ramp(Color("#e0b030")))
			r(40, 41, 3, 6, ramp(WOOD))
	var shirt := ramp(look.get("shirt", Color("#d84a3a")))
	# туловище (вид со спины)
	p([Vector2(12, 22), Vector2(20, 17), Vector2(30, 18), Vector2(36, 23), Vector2(34, 36),
		Vector2(36, 49), Vector2(26, 51), Vector2(24, 47), Vector2(22, 50), Vector2(13, 48), Vector2(15, 36)], shirt)
	ln(Vector2(15, 26), Vector2(19, 40), shirt[1])
	ln(Vector2(32, 26), Vector2(29, 39), shirt[1])
	ln(Vector2(30, 46), Vector2(34, 46), shirt[3])
	ln(Vector2(15, 46), Vector2(21, 47), shirt[3])
	if look.get("mail", false):
		var ml := ramp(Color("#b8c2d0"))
		p([Vector2(14, 20), Vector2(34, 20), Vector2(32.5, 42), Vector2(15.5, 42)], ml)
		for yy in range(23, 42, 3):
			for xx in range(16 + (yy % 2), 33, 3):
				c(xx, yy, 0.8, ml[1])
	var belt := ramp(Color("#6a4628"))
	r(15, 41, 18, 4, belt)
	if look.has("cape"):
		var cape := ramp(look["cape"])
		p([Vector2(15, 20), Vector2(33, 20), Vector2(36, 39), Vector2(39, 57), Vector2(28, 55),
			Vector2(22, 58), Vector2(9, 56)], cape)
		ln(Vector2(20, 27), Vector2(16, 54), cape[3])
		ln(Vector2(28, 25), Vector2(30, 53), cape[1])
	else:
		ln(Vector2(17, 23), Vector2(29, 39), belt[0], 4)
		ln(Vector2(17, 23), Vector2(29, 39), belt[3])
		p([Vector2(27, 34), Vector2(33, 36), Vector2(34, 44), Vector2(30, 47), Vector2(24, 44), Vector2(24, 38)], belt)
		ln(Vector2(25, 41), Vector2(32, 42), Color("#cc9861"))
		c(29, 42, 1, Color("#eec278"))
	p([Vector2(14, 21), Vector2(9, 22), Vector2(6, 32), Vector2(5, 38), Vector2(10, 40), Vector2(12, 34)], shirt)
	p([Vector2(34, 21), Vector2(39, 22), Vector2(42, 29), Vector2(44, 35), Vector2(39, 38), Vector2(36, 30)], shirt)
	ln(Vector2(6, 37), Vector2(10, 38), HERO_LINEN, 2)
	ln(Vector2(39, 36), Vector2(43, 34), HERO_LINEN, 2)
	var skin: Color = look.get("skin", Color("#f4c8a0"))
	e(8, 41, 3.1, 3.2, ramp(skin))
	e(41, 39, 3.1, 3.2, ramp(skin))
	if look.get("mail", false):
		e(9, 24, 5, 4, ramp(Color("#c8d0dc")))
		e(38, 23, 5, 4, ramp(Color("#c8d0dc")))
	var linen := ramp(HERO_LINEN)
	p([Vector2(12, 19), Vector2(35, 18), Vector2(34, 23), Vector2(27, 26), Vector2(20, 24), Vector2(13, 25)], linen)
	p([Vector2(26, 22), Vector2(30, 23), Vector2(25, 32), Vector2(19, 36), Vector2(21, 30)], linen)
	ln(Vector2(20, 34), Vector2(25, 30), HERO_STITCH)
	c(30, 23, 1.5, Color("#ecb460"))
	c(13.5, 15, 2.2, skin)
	c(34.5, 15, 2.2, skin)
	var hair := ramp(look.get("hair", Color("#4a3a8a")))
	match look.get("head", ""):
		"helm":
			var hm := ramp(look.get("headc", Color("#b8c0cc")))
			e(24, 13, 11.5, 11.5, hm)
			r(23, 1, 2, 22, hm)
			r(13, 18, 22, 3, hm)
		"hood":
			var hd := ramp(look.get("headc", Color("#5a7a3a")))
			e(24, 14, 12.5, 13, hd)
			p([Vector2(12, 16), Vector2(36, 16), Vector2(38, 26), Vector2(10, 26)], hd)
		_:
			p([Vector2(11, 15), Vector2(14, 7), Vector2(20, 3), Vector2(27, 1), Vector2(27, 4),
				Vector2(33, 4), Vector2(37, 11), Vector2(35, 20), Vector2(29, 24), Vector2(28, 21),
				Vector2(22, 24), Vector2(18, 21), Vector2(15, 21)], hair)
			ln(Vector2(16, 11), Vector2(25, 5), hair[4])
			ln(Vector2(22, 12), Vector2(28, 7), hair[3])
			ln(Vector2(28, 16), Vector2(31, 9), hair[1])
	outline()
	return tex()


# ---------- монстры ----------
func monster(kind: String, el: Color, size: int, seed: int) -> ImageTexture:
	canvas(size, size, size / (80.0 if kind in ["boss", "ashlord", "mara", "cmok"] else 64.0), true)
	rng.seed = seed
	var rp := ramp(el)
	var dark := ramp(el.darkened(0.35))
	var light := ramp(el.lightened(0.4))
	var cream := ramp(Color("#f2e2c4"))
	if folk(kind, el, rp, dark, light):
		outline()
		return tex()
	match kind:
		"slime":
			e(32, 44, 23, 16, rp)
			e(32, 31, 14, 12, rp)
			c(23, 29, 3.5, Color(1, 1, 1, 0.7))
			c(27, 25, 1.6, Color(1, 1, 1, 0.8))
			eye(25, 42, 4.5)
			eye(39, 42, 4.5)
			ln(Vector2(29, 51), Vector2(35, 51), rp[0], 1.5)
			c(14, 56, 2.4, rp[1])
			c(50, 57, 2, rp[1])
		"shroom":
			e(32, 49, 11, 13, cream)
			e(24, 61, 5, 2.5, cream)
			e(40, 61, 5, 2.5, cream)
			e(32, 33, 27, 18, rp, 38.0)
			e(32, 38, 23, 3.5, dark)
			for i in 5:
				var a := rng.randf_range(PI * 1.1, PI * 1.9)
				var rr := rng.randf_range(6, 18)
				c(32 + cos(a) * rr * 1.3, 32 + sin(a) * rr * 0.7, rng.randf_range(2.5, 4), Color("#fff6e8"))
			eye(27, 48, 3.5)
			eye(37, 48, 3.5)
			ln(Vector2(30, 55), Vector2(34, 55), Color("#7a4a3a"))
		"flower":
			var green := ramp(Color("#4aa040"))
			ln(Vector2(31, 40), Vector2(31, 63), green[1], 3.0)
			e(23, 54, 8, 3, green)
			e(41, 51, 8, 3, green)
			for i in 6:
				var a := i * TAU / 6.0 + 0.3
				e(32 + cos(a) * 14, 27 + sin(a) * 14, 8, 8, rp)
			e(32, 27, 11, 11, ramp(Color("#f4c94a")))
			eye(28, 24, 3)
			eye(36, 24, 3)
			e(32, 32, 5, 3, ramp(Color("#3a1420")))
			for x in [30, 32, 34]:
				c(x, 30.5, 0.8, Color.WHITE)
		"beetle":
			for i in 3:
				ln(Vector2(18, 32 + i * 8), Vector2(6, 38 + i * 9), dark[0], 2.0)
				ln(Vector2(46, 32 + i * 8), Vector2(58, 38 + i * 9), dark[0], 2.0)
			e(32, 39, 21, 18, rp)
			ln(Vector2(32, 23), Vector2(32, 56), rp[0], 1.5)
			e(32, 21, 10, 7, ramp(Color("#3a3440")))
			p([Vector2(29, 17), Vector2(35, 17), Vector2(33, 2)], light)
			c(27.5, 21, 1.8, Color("#ffe060"))
			c(36.5, 21, 1.8, Color("#ffe060"))
		"owl":
			e(15, 40, 6, 14, dark)
			e(49, 40, 6, 14, dark)
			e(32, 38, 18, 21, rp)
			e(32, 44, 11, 13, light)
			for i in 3:
				var yy := 40 + i * 5
				ln(Vector2(28, yy), Vector2(30, yy + 2), light[1])
				ln(Vector2(34, yy + 2), Vector2(36, yy), light[1])
			p([Vector2(17, 21), Vector2(20, 6), Vector2(27, 19)], rp)
			p([Vector2(37, 19), Vector2(44, 6), Vector2(47, 21)], rp)
			eye(25, 28, 6.5, Color("#f8a020"))
			eye(39, 28, 6.5, Color("#f8a020"))
			p([Vector2(30, 34), Vector2(34, 34), Vector2(32, 40)], ramp(Color("#f0a030")))
			c(27, 60, 2.5, Color("#f0a030"))
			c(37, 60, 2.5, Color("#f0a030"))
		"fox":
			e(50, 34, 11, 16, rp)
			c(54, 21, 5.5, Color("#fff6e8"))
			e(34, 46, 17, 11, rp)
			r(22, 52, 4, 10, dark)
			r(40, 52, 4, 10, dark)
			e(24, 30, 13, 11, rp)
			p([Vector2(13, 26), Vector2(14, 7), Vector2(23, 20)], rp)
			p([Vector2(26, 20), Vector2(32, 6), Vector2(36, 24)], rp)
			p([Vector2(16, 22), Vector2(16, 12), Vector2(20, 19)], dark)
			e(15, 35, 7, 5, cream)
			c(9.5, 34, 2.2, INK)
			eye(21, 28, 3.4, Color("#e8a020"), Vector2(-0.6, 0.1))
			eye(29, 28, 3.4, Color("#e8a020"), Vector2(-0.6, 0.1))
		"bat":
			var wing := [Vector2(30, 30), Vector2(3, 16), Vector2(7, 34), Vector2(12, 29), Vector2(16, 41), Vector2(22, 34), Vector2(28, 44)]
			p(wing, dark)
			var wing2 := []
			for q in wing:
				wing2.append(Vector2(64 - q.x, q.y))
			p(wing2, dark)
			e(32, 36, 10, 12, rp)
			p([Vector2(25, 29), Vector2(25, 15), Vector2(31, 26)], rp)
			p([Vector2(33, 26), Vector2(39, 15), Vector2(39, 29)], rp)
			c(28, 34, 2.6, Color("#ff3a3a"))
			c(36, 34, 2.6, Color("#ff3a3a"))
			c(27.5, 33.3, 0.8, Color.WHITE)
			c(35.5, 33.3, 0.8, Color.WHITE)
			p([Vector2(28.5, 41), Vector2(31, 41), Vector2(29.7, 45)], ramp(Color.WHITE))
			p([Vector2(33, 41), Vector2(35.5, 41), Vector2(34.3, 45)], ramp(Color.WHITE))
		"wisp":
			c(32, 36, 26, Color(el.r, el.g, el.b, 0.18))
			c(32, 38, 20, Color(el.r, el.g, el.b, 0.2))
			p([Vector2(32, 3), Vector2(46, 28), Vector2(48, 42), Vector2(16, 42), Vector2(18, 28)], rp)
			e(32, 42, 16, 15, rp)
			e(32, 42, 9, 10, light)
			e(27, 41, 2, 3.5, [INK, INK, INK, INK, INK])
			e(37, 41, 2, 3.5, [INK, INK, INK, INK, INK])
			ln(Vector2(30, 48), Vector2(34, 48), INK)
		"snake":
			for i in 16:
				var t := i / 15.0
				var x := 10 + 34 * t
				var y := 56 - 30 * t - 7 * sin(t * PI * 3)
				e(x, y, 4.5 + 4 * t, 4.5 + 4 * t, rp)
			for i in 5:
				var t := (i + 3) / 15.0
				c(10 + 34 * t, 56 - 30 * t - 7 * sin(t * PI * 3) + 2, 1.5, light[3])
			e(50, 20, 10, 8, rp)
			eye(52, 17, 2.8, Color("#f0e020"))
			ln(Vector2(59, 23), Vector2(63, 22), Color("#e03040"))
			ln(Vector2(63, 22), Vector2(64, 20), Color("#e03040"))
		"golem":
			r(17, 48, 11, 14, rp)
			r(36, 48, 11, 14, rp)
			e(10, 37, 7, 13, rp)
			e(54, 37, 7, 13, rp)
			e(32, 36, 20, 17, rp)
			e(32, 15, 10, 8, rp)
			for i in 4:
				var x := rng.randf_range(20, 44)
				ln(Vector2(x, rng.randf_range(24, 34)), Vector2(x + rng.randf_range(-4, 4), rng.randf_range(38, 50)), rp[0])
			c(27.5, 15, 2.1, Color("#7ff0ff"))
			c(36.5, 15, 2.1, Color("#7ff0ff"))
			c(32, 36, 4.5, Color(el.lightened(0.6).r, el.lightened(0.6).g, el.lightened(0.6).b, 0.9))
			c(32, 36, 2, Color.WHITE)
		"boss", "ashlord":
			var ash := kind == "ashlord"
			var mist := Color("#e07030") if ash else Color("#8a6ab8")
			for i in 14:
				c(rng.randf_range(8, 72), rng.randf_range(10, 74), rng.randf_range(6, 12), Color(mist.r, mist.g, mist.b, 0.22))
			var body := ramp(Color("#7a2a12") if ash else Color("#4a2f6e"))
			e(40, 46, 30, 27, body)
			var bone := ramp(Color("#e8dcc0"))
			p([Vector2(18, 26), Vector2(8, 3), Vector2(27, 20)], bone)
			p([Vector2(53, 20), Vector2(72, 3), Vector2(62, 26)], bone)
			e(28, 38, 6.5, 4.5, ramp(Color("#ff4a3a")))
			e(52, 38, 6.5, 4.5, ramp(Color("#ff4a3a")))
			c(28, 38, 1.8, Color("#ffe680"))
			c(52, 38, 1.8, Color("#ffe680"))
			e(40, 58, 15, 7.5, ramp(Color("#140818")))
			for i in 6:
				var x := 29 + i * 4.4
				p([Vector2(x, 51), Vector2(x + 3, 51), Vector2(x + 1.5, 55.5)], bone)
				p([Vector2(x, 65), Vector2(x + 3, 65), Vector2(x + 1.5, 60.5)], bone)
			for q in [Vector2(18, 70), Vector2(40, 73), Vector2(62, 70)]:
				e(q.x, q.y, 9, 5, ramp(Color("#a8401a") if ash else Color("#6a4a90")))
			if ash:
				for i in 7:
					c(rng.randf_range(16, 64), rng.randf_range(30, 66), rng.randf_range(1.5, 3), Color("#ffb030"))
	outline()
	return tex()


# ---------- иконки предметов 14x14 ----------
func icon(kind: String, col: Color) -> ImageTexture:
	canvas(14, 14)
	var cr := ramp(col)
	var metal := ramp(Color("#b8c0cc"))
	var wood := ramp(WOOD)
	var leather := ramp(Color("#9a6a3c"))
	var gold := ramp(Color("#e8b830"))
	match kind:
		"sword":
			p([Vector2(10, 1), Vector2(12, 1), Vector2(12, 3), Vector2(5, 10), Vector2(3, 8)], metal)
			ln(Vector2(11, 2), Vector2(5, 8), Color(1, 1, 1, 0.7))
			ln(Vector2(2, 7), Vector2(6, 11), gold[2], 2)
			ln(Vector2(3, 10), Vector2(1, 12), wood[1], 2)
		"axe":
			ln(Vector2(3, 12), Vector2(10, 3), wood[2], 2)
			p([Vector2(7, 1), Vector2(13, 3), Vector2(12, 8), Vector2(9, 5)], metal)
		"staff":
			ln(Vector2(3, 13), Vector2(9, 4), wood[2], 2)
			c(10.5, 3, 2.6, cr[3])
			c(10, 2.4, 1, Color(1, 1, 1, 0.8))
		"dagger":
			p([Vector2(9, 2), Vector2(11, 2), Vector2(11, 4), Vector2(6, 9), Vector2(5, 7)], metal)
			ln(Vector2(4, 7), Vector2(7, 10), gold[2], 2)
			ln(Vector2(4, 10), Vector2(2, 12), leather[1], 2)
		"spear":
			ln(Vector2(2, 13), Vector2(10, 4), wood[2], 2)
			p([Vector2(9, 4), Vector2(13, 0), Vector2(11, 6)], metal)
			ln(Vector2(8, 4), Vector2(11, 7), gold[2], 1)
		"bow":
			ln(Vector2(3, 1), Vector2(9, 3), wood[2], 2)
			ln(Vector2(9, 3), Vector2(11, 7), wood[2], 2)
			ln(Vector2(11, 7), Vector2(9, 11), wood[2], 2)
			ln(Vector2(9, 11), Vector2(3, 13), wood[2], 2)
			ln(Vector2(3, 1), Vector2(3, 13), Color(0.95, 0.92, 0.82), 1)
		"arrow":
			ln(Vector2(2, 12), Vector2(11, 3), wood[1], 1)
			p([Vector2(10, 2), Vector2(13, 1), Vector2(12, 4)], cr)
			ln(Vector2(2, 10), Vector2(4, 12), Color("#f0f0f0"), 2)
			ln(Vector2(1, 11), Vector2(3, 13), Color("#d0d0d0"), 1)
		"scroll":
			r(3, 2, 8, 10, cr)
			r(2, 1, 10, 2, ramp(Color("#c8a060")))
			r(2, 11, 10, 2, ramp(Color("#c8a060")))
			for y in range(4, 10, 2):
				ln(Vector2(4, y), Vector2(9, y), Color("#7a6040"))
		"kit":
			r(2, 5, 10, 7, leather)
			r(5, 3, 4, 2, leather)
			r(6, 7, 2, 4, metal)
			ln(Vector2(4, 8), Vector2(10, 8), metal[2], 1)
		"branch":
			ln(Vector2(2, 12), Vector2(12, 2), wood[1], 2)
			ln(Vector2(7, 7), Vector2(10, 9), wood[2], 1)
			c(10.5, 9.5, 1.3, Color("#58a040"))
			c(4, 6, 1.2, Color("#58a040"))
			ln(Vector2(5, 9), Vector2(4, 6), wood[2], 1)
		"helm":
			e(7, 7, 5.5, 5, metal, 9.5)
			r(2, 8, 10, 2, metal)
			r(6, 3, 2, 6, cr)
		"hood":
			p([Vector2(7, 1), Vector2(12, 6), Vector2(12, 13), Vector2(2, 13), Vector2(2, 6)], cr)
			e(7, 9, 3, 3, [INK, INK, Color("#3a2a40"), INK, INK])
		"mail", "jerkin", "robe":
			var rp := metal if kind == "mail" else (leather if kind == "jerkin" else cr)
			var bot := 13.0 if kind == "robe" else 11.0
			p([Vector2(4, 1), Vector2(10, 1), Vector2(13, 4), Vector2(11, 6), Vector2(11, bot), Vector2(3, bot), Vector2(3, 6), Vector2(1, 4)], rp)
			ln(Vector2(7, 2), Vector2(7, bot - 1), Color(0, 0, 0, 0.25))
			if kind == "mail":
				r(3, 7, 8, 1, cr)
		"belt":
			r(1, 5, 12, 4, leather)
			r(5, 4, 4, 6, gold)
			r(6, 6, 2, 2, [INK, INK, INK, INK, INK])
		"greaves", "pants":
			var rp2 := metal if kind == "greaves" else cr
			p([Vector2(3, 1), Vector2(11, 1), Vector2(12, 13), Vector2(8, 13), Vector2(7, 5), Vector2(6, 13), Vector2(2, 13)], rp2)
		"boots":
			p([Vector2(2, 2), Vector2(6, 2), Vector2(6, 9), Vector2(8, 9), Vector2(8, 12), Vector2(1, 12)], leather)
			p([Vector2(8, 2), Vector2(12, 2), Vector2(12, 9), Vector2(13, 12), Vector2(8, 12)], leather)
			r(1, 3, 11, 1, cr)
		"ring":
			c(7, 8, 4.5, gold[2])
			c(7, 8, 2.6, Color(0, 0, 0, 0))
			for y in range(5, 12):
				for x in range(4, 11):
					if Vector2(x + 0.5 - 7, y + 0.5 - 8).length() < 2.6:
						img.set_pixel(x, y, Color(0, 0, 0, 0))
			e(7, 3, 2.2, 2, cr)
		"amulet":
			ln(Vector2(2, 1), Vector2(7, 7), gold[1])
			ln(Vector2(12, 1), Vector2(7, 7), gold[1])
			e(7, 9, 3.5, 3.5, cr)
			c(6, 8, 1, Color(1, 1, 1, 0.8))
		"potion", "mana":
			var pc := ramp(Color("#e04040") if kind == "potion" else Color("#4080f0"))
			r(5, 1, 4, 2, wood)
			r(6, 3, 2, 2, ramp(Color("#d0e8f0")))
			e(7, 9, 4.5, 4, pc)
			c(5.5, 7.5, 1, Color(1, 1, 1, 0.8))
		"bomb":
			e(7, 8, 5, 5, ramp(Color("#4a4458")))
			ln(Vector2(9, 3), Vector2(11, 1), wood[2])
			c(11.5, 1, 1.2, Color("#ffd040"))
		"feather":
			p([Vector2(12, 1), Vector2(9, 9), Vector2(3, 12), Vector2(5, 6)], cr)
			ln(Vector2(11, 2), Vector2(2, 13), Color(1, 1, 1, 0.8))
		"treat":
			e(7, 8, 5, 3.5, ramp(Color("#d89850")))
			c(5, 7, 0.8, INK)
			c(8, 9, 0.8, INK)
			c(10, 7, 0.8, INK)
		"fish":
			e(6, 7, 5, 3, cr)
			p([Vector2(10, 7), Vector2(13, 4), Vector2(13, 10)], cr)
			c(3.5, 6.5, 0.8, INK)
		"orb":
			e(7, 7, 5, 5, cr)
			c(5.5, 5, 1.4, Color(1, 1, 1, 0.75))
		"gem":
			p([Vector2(7, 1), Vector2(12, 6), Vector2(7, 13), Vector2(2, 6)], cr)
			ln(Vector2(2, 6), Vector2(12, 6), Color(1, 1, 1, 0.5))
		"mat":
			e(7, 8, 5, 4.5, cr)
			c(5, 6, 1, Color(1, 1, 1, 0.5))
		"bag":
			e(7, 9, 5.5, 4.5, leather)
			r(4, 2, 6, 3, leather)
			r(3, 5, 8, 1, cr)
		"bowl":
			e(7, 8, 6, 4, wood, 9999.0)
			e(7, 6, 5, 1.6, ramp(Color("#e8c070")))
		"rod":
			ln(Vector2(2, 13), Vector2(12, 1), wood[2])
			ln(Vector2(12, 1), Vector2(12, 9), Color(1, 1, 1, 0.6))
			c(12, 10, 1, Color("#f04040"))
		"lantern":
			r(4, 4, 6, 8, gold)
			r(5, 5, 4, 6, ramp(Color("#a8d8ff")))
			ln(Vector2(5, 3), Vector2(9, 3), gold[1])
			c(7, 1.5, 1.2, gold[1])
		_:
			e(7, 7, 5, 5, cr)
	outline()
	return tex()


func glow(cx: float, cy: float, rad: float, col: Color, a := 0.14) -> void:
	c(cx, cy, rad, Color(col, a))
	c(cx, cy, rad * 0.7, Color(col, a))


func geye(cx: float, cy: float, rad: float, col: Color) -> void:
	c(cx, cy, rad * 1.7, Color(col, 0.3))
	c(cx, cy, rad, col.lightened(0.45))
	c(cx - rad * 0.25, cy - rad * 0.25, maxf(rad * 0.4, 0.6), Color.WHITE)


func mirror_poly(pts: Array, w := 64.0) -> Array:
	var out := []
	for q in pts:
		out.append(Vector2(w - q.x, q.y))
	return out


func flower_at(cx: float, cy: float, col: Color) -> void:
	for k in 5:
		var a := k * TAU / 5.0
		c(cx + cos(a) * 1.8, cy + sin(a) * 1.8, 1.4, col)
	c(cx, cy, 1.0, Color("#f0d040"))


func jewel(center: Vector2, radii: Vector2, color: Color, shine: Color) -> void:
	var top := center - Vector2(0, radii.y)
	var left := center - Vector2(radii.x, 0)
	var right := center + Vector2(radii.x, 0)
	var bottom := center + Vector2(0, radii.y)
	p([top, right, bottom, left], ramp(color))
	ln(top, left, shine)
	ln(left, bottom, color.darkened(0.18))


# Существа белорусского фольклора. Возвращает true, если нарисовано.


func folk(kind: String, el: Color, rp: Array, dark: Array, light: Array) -> bool:
	var skin := ramp(Color("#e8c8a8"))
	var green := ramp(Color("#4a9a3a"))
	var wood := ramp(Color("#7a5634"))
	var red := ramp(Color("#c83a3a"))
	var linen := ramp(Color("#ece4d2"))
	match kind:
		"bagnik":
			var mire := ramp(Color("#244651"))
			var mud := ramp(Color("#35584e").lerp(el, 0.18))
			var reeds := ramp(Color("#87a253"))
			var lily := ramp(Color("#588e64"))
			e(32, 54, 29, 7, mire)
			ln(Vector2(6, 55), Vector2(17, 56), Color("#71a7a5"))
			ln(Vector2(47, 57), Vector2(58, 55), Color("#71a7a5"))
			for q in [Vector2(12, 26), Vector2(18, 19), Vector2(48, 23), Vector2(53, 31)]:
				ln(q, q + Vector2(1, 26), reeds[2], 2)
				e(q.x, q.y, 1.6, 3.6, ramp(Color("#a97c4b")))
			p([Vector2(10, 52), Vector2(16, 44), Vector2(22, 38), Vector2(24, 33), Vector2(35, 29),
				Vector2(45, 37), Vector2(48, 46), Vector2(55, 53), Vector2(47, 58), Vector2(18, 58)], mud)
			p([Vector2(19, 41), Vector2(30, 30), Vector2(40, 30), Vector2(44, 37), Vector2(35, 37),
				Vector2(29, 44), Vector2(24, 42), Vector2(20, 46)], lily)
			p([Vector2(22, 45), Vector2(29, 40), Vector2(32, 43), Vector2(36, 40), Vector2(45, 44),
				Vector2(44, 51), Vector2(24, 52)], mire)
			geye(27, 45, 3.2, el.lerp(Color("#bbffae"), 0.42))
			geye(39, 44, 3.2, el.lerp(Color("#bbffae"), 0.42))
			ln(Vector2(25, 52), Vector2(35, 53), Color("#172a34"))
			ln(Vector2(35, 53), Vector2(43, 51), Color("#172a34"))
			p([Vector2(40, 30), Vector2(44, 25), Vector2(52, 26), Vector2(51, 30), Vector2(54, 33), Vector2(46, 34)], lily)
			flower_at(47, 26, Color("#f0a8c0"))
			for q in [Vector2(11, 40), Vector2(53, 41), Vector2(56, 49)]:
				c(q.x, q.y, 1.4, Color("#a5d5c3"))
		"auka":
			var bark := ramp(Color("#725148"))
			var cap := ramp(Color("#ad4b55").lerp(el, 0.48))
			var gills := ramp(Color("#eacba4"))
			var vest := ramp(Color("#55715a"))
			p([Vector2(23, 45), Vector2(41, 46), Vector2(44, 58), Vector2(37, 61), Vector2(33, 54),
				Vector2(27, 60), Vector2(20, 58)], bark)
			p([Vector2(22, 37), Vector2(31, 32), Vector2(42, 37), Vector2(44, 51), Vector2(33, 55), Vector2(22, 50)], vest)
			ln(Vector2(24, 39), Vector2(15, 33), bark[3], 3)
			ln(Vector2(15, 33), Vector2(12, 26), bark[2], 3)
			c(12, 26, 3, bark[4])
			ln(Vector2(41, 39), Vector2(49, 35), bark[2], 3)
			ln(Vector2(31, 42), Vector2(34, 52), vest[4])
			e(32, 28, 11, 11, gills)
			p([Vector2(8, 24), Vector2(14, 17), Vector2(25, 8), Vector2(40, 7), Vector2(50, 12),
				Vector2(57, 24), Vector2(46, 25), Vector2(38, 22), Vector2(21, 28)], cap)
			ln(Vector2(11, 24), Vector2(22, 25), gills[3], 2)
			ln(Vector2(43, 23), Vector2(54, 24), gills[2], 2)
			for q in [Vector2(19, 19), Vector2(29, 13), Vector2(43, 14), Vector2(49, 19)]:
				e(q.x, q.y, 2.5, 1.7, gills)
			eye(27, 29, 2.7, Color("#47685b"))
			eye(37, 27, 2.7, Color("#47685b"))
			e(34, 35, 3.2, 2.5, ramp(Color("#3a1931")))
			c(34.5, 35.5, 1, Color("#dd7e80"))
			for q in [Vector2(49, 30), Vector2(55, 27), Vector2(57, 34)]:
				c(q.x, q.y, 1.2, cap[4])
		"polevik":
			var straw := ramp(Color("#d8b860"))
			p([Vector2(21, 62), Vector2(43, 62), Vector2(40, 30), Vector2(24, 30)], straw)
			for i in 6:
				ln(Vector2(22 + i * 4, 60), Vector2(25 + i * 3, 32), straw[1])
			r(22, 42, 20, 3, red)
			for i in 6:
				c(24 + i * 3.3, 43.5, 0.7, Color.WHITE)
			ln(Vector2(25, 34), Vector2(10, 44), straw[2], 3.0)
			ln(Vector2(39, 34), Vector2(53, 42), straw[2], 3.0)
			for i in 4:
				ln(Vector2(53, 42), Vector2(52 + i * 2, 33 + i), straw[4])
			e(32, 22, 10, 9, ramp(Color("#e8c880")))
			for i in 7:
				ln(Vector2(32, 15), Vector2(20 + i * 4, 5 + absf(i - 3)), straw[3], 1.5)
			flower_at(23, 12, Color("#4a7ae8"))
			flower_at(32, 8, Color("#4a7ae8"))
			flower_at(41, 12, Color("#4a7ae8"))
			eye(28, 22, 2.8, rp[1])
			eye(36, 22, 2.8, rp[1])
			ln(Vector2(29, 27), Vector2(35, 27), Color("#7a4a2a"))
			for q in [Vector2(27, 11), Vector2(36, 10), Vector2(40, 15)]:
				p([q, q + Vector2(2, -6), q + Vector2(4, -2)], straw)
			for q in [Vector2(27, 50), Vector2(33, 54), Vector2(39, 50)]:
				jewel(q, Vector2(2, 2), Color("#923b50"), Color("#efad87"))
		"kaduk":
			var pale := ramp(Color("#a8b884"))
			ln(Vector2(26, 48), Vector2(21, 62), pale[1], 2.0)
			ln(Vector2(38, 48), Vector2(43, 62), pale[1], 2.0)
			e(33, 40, 19, 15, dark)
			ln(Vector2(33, 26), Vector2(33, 54), dark[0], 1.5)
			for q in [Vector2(24, 36), Vector2(42, 36), Vector2(27, 46), Vector2(40, 46)]:
				c(q.x, q.y, 2, light[2])
			ln(Vector2(20, 38), Vector2(9, 47), pale[2], 2.0)
			for i in 3:
				ln(Vector2(9, 47), Vector2(5 + i * 2, 52), pale[1])
			e(22, 29, 9, 8, pale)
			p([Vector2(16, 24), Vector2(12, 12), Vector2(20, 22)], ramp(Color("#e8dcc0")))
			p([Vector2(25, 22), Vector2(27, 10), Vector2(29, 23)], ramp(Color("#e8dcc0")))
			c(19, 29, 2.3, Color("#141410"))
			c(26, 29, 2.3, Color("#141410"))
			c(19, 29, 1, Color("#d8f040"))
			c(26, 29, 1, Color("#d8f040"))
			ln(Vector2(18, 34), Vector2(26, 34), Color("#2a2a10"))
			c(12, 54, 1.4, Color("#a0d040"))
			c(48, 56, 1.2, Color("#a0d040"))
			p([Vector2(34, 28), Vector2(47, 31), Vector2(50, 37), Vector2(39, 33)], rp)
			p([Vector2(38, 40), Vector2(50, 43), Vector2(46, 49), Vector2(40, 46)], rp)
			for q in [Vector2(26, 39), Vector2(30, 48), Vector2(42, 37), Vector2(43, 47)]:
				jewel(q, Vector2(2, 3), Color("#85964e"), light[4])
		"puschevik":
			var bark2 := ramp(Color("#6a5034"))
			var moss2 := ramp(Color("#5a8a3a"))
			p([Vector2(20, 54), Vector2(12, 63), Vector2(26, 60)], bark2)
			p([Vector2(44, 54), Vector2(52, 63), Vector2(38, 60)], bark2)
			e(32, 42, 15, 19, bark2)
			for i in 4:
				ln(Vector2(24 + i * 5, 28), Vector2(23 + i * 5.5, 56), bark2[0])
			ln(Vector2(19, 36), Vector2(5, 28), bark2[2], 3.0)
			ln(Vector2(45, 36), Vector2(59, 28), bark2[2], 3.0)
			e(5, 26, 4, 3, green)
			e(59, 26, 4, 3, green)
			p([Vector2(21, 30), Vector2(43, 30), Vector2(37, 54), Vector2(32, 60), Vector2(27, 54)], moss2)
			e(32, 22, 11, 11, bark2)
			ln(Vector2(25, 14), Vector2(13, 3), bark2[3], 2.0)
			ln(Vector2(18, 8), Vector2(10, 10), bark2[3], 1.5)
			ln(Vector2(39, 14), Vector2(51, 3), bark2[3], 2.0)
			ln(Vector2(46, 8), Vector2(54, 10), bark2[3], 1.5)
			e(13, 3, 3, 2, green)
			e(51, 3, 3, 2, green)
			geye(27, 22, 2.6, el)
			geye(37, 22, 2.6, el)
			for q in [Vector2(10, 8), Vector2(18, 12), Vector2(49, 9), Vector2(54, 15)]:
				p([q, q + Vector2(2, -4), q + Vector2(5, -4), q + Vector2(4, 0)], moss2)
			p([Vector2(24, 31), Vector2(33, 28), Vector2(43, 32), Vector2(37, 36), Vector2(31, 35), Vector2(27, 39)], moss2)
			flower_at(33, 34, Color("#f0bcc5"))
			ln(Vector2(30, 44), Vector2(31, 55), bark2[3])
		"leshuk":
			var fur := ramp(Color("#7a5a3a"))
			ln(Vector2(44, 52), Vector2(58, 42), fur[1], 3.0)
			e(58, 39, 4, 3, green)
			r(25, 52, 5, 10, ramp(Color("#5a4028")))
			r(34, 52, 5, 10, ramp(Color("#5a4028")))
			e(32, 44, 13, 12, fur)
			e(32, 47, 7, 7, ramp(Color("#c8a070")))
			ln(Vector2(20, 42), Vector2(13, 51), fur[2], 3.0)
			ln(Vector2(44, 42), Vector2(51, 50), fur[2], 3.0)
			p([Vector2(19, 26), Vector2(3, 12), Vector2(21, 19)], fur)
			p([Vector2(45, 26), Vector2(61, 12), Vector2(43, 19)], fur)
			e(32, 27, 14, 12, fur)
			for i in 5:
				e(22 + i * 5, 15 + absf(i - 2) * 1.5, 3.5, 2.5, green)
			eye(26, 26, 4.5, rp[2], Vector2(0.4, 0.2))
			eye(38, 26, 4.5, rp[2], Vector2(0.4, 0.2))
			ln(Vector2(25, 34), Vector2(39, 34), INK, 1.5)
			px(int(28 * u), int(35 * u), Color.WHITE)
			px(int(35 * u), int(35 * u), Color.WHITE)
			p([Vector2(39, 47), Vector2(46, 49), Vector2(54, 44), Vector2(60, 33),
				Vector2(62, 42), Vector2(57, 51), Vector2(46, 55)], fur)
			p([Vector2(55, 43), Vector2(60, 33), Vector2(62, 42), Vector2(58, 48)], green)
			p([Vector2(18, 19), Vector2(7, 15), Vector2(18, 24)], red)
			p([Vector2(45, 19), Vector2(57, 15), Vector2(46, 23)], red)
			ln(Vector2(22, 38), Vector2(39, 45), wood[0], 2)
			jewel(Vector2(37, 44), Vector2(2, 3), el, Color("#f9e3ac"))
		"upyr":
			var cloak := ramp(Color("#2a2030"))
			p([Vector2(32, 12), Vector2(60, 54), Vector2(48, 48), Vector2(42, 60), Vector2(32, 50), Vector2(22, 60), Vector2(16, 48), Vector2(4, 54)], cloak)
			p([Vector2(32, 22), Vector2(50, 50), Vector2(32, 44), Vector2(14, 50)], dark)
			r(26, 30, 12, 24, ramp(Color("#4a4048")))
			var pale2 := ramp(Color("#c8c8c0"))
			ln(Vector2(24, 34), Vector2(14, 41), pale2[2], 2.0)
			ln(Vector2(40, 34), Vector2(50, 41), pale2[2], 2.0)
			for i in 3:
				ln(Vector2(14, 41), Vector2(10 + i * 2, 46), pale2[1])
				ln(Vector2(50, 41), Vector2(50 + i * 2, 46), pale2[1])
			e(32, 22, 9, 10, pale2)
			e(32, 14, 9, 5, ramp(Color("#1a1418")), 16.0)
			geye(28, 22, 1.8, Color("#ff2020"))
			geye(36, 22, 1.8, Color("#ff2020"))
			p([Vector2(29, 28), Vector2(31, 28), Vector2(30, 32)], ramp(Color.WHITE))
			p([Vector2(33, 28), Vector2(35, 28), Vector2(34, 32)], ramp(Color.WHITE))
			ln(Vector2(9, 48), Vector2(24, 23), Color("#8d667e"))
			ln(Vector2(54, 46), Vector2(40, 24), dark[4])
			ln(Vector2(24, 43), Vector2(31, 47), rp[2])
			ln(Vector2(41, 43), Vector2(33, 47), rp[2])
			jewel(Vector2(32, 38), Vector2(2, 2.8), Color("#b54e66"), Color("#ffd5be"))
		"blud":
			glow(32, 30, 28, el, 0.1)
			var mist := ramp(Color("#c8d0e4"))
			for i in 14:
				var tt := i / 13.0
				e(32 + sin(tt * PI * 3) * 12 * tt, 30 + tt * 30, 9 * (1 - tt) + 1.5, 7 * (1 - tt) + 1.5, mist)
			e(32, 26, 14, 13, ramp(Color("#dce4f4")))
			e(26, 25, 3, 4.5, [INK, INK, INK, INK, INK])
			e(38, 25, 3, 4.5, [INK, INK, INK, INK, INK])
			c(26, 26, 1.3, el.lightened(0.5))
			c(38, 26, 1.3, el.lightened(0.5))
			e(32, 34, 2.5, 3, [INK, INK, INK, INK, INK])
			for i in 4:
				var a := i * TAU / 4.0 + 0.6
				var q := Vector2(32 + cos(a) * 24, 28 + sin(a) * 18)
				c(q.x, q.y, 2.6, Color(el.lightened(0.3), 0.8))
				c(q.x, q.y, 1.1, Color.WHITE)
			ln(Vector2(20, 19), Vector2(32, 15), light[3])
			ln(Vector2(32, 15), Vector2(41, 19), light[3])
			jewel(Vector2(32, 19), Vector2(2.4, 3.2), el, light[4])
			for q in [Vector2(19, 39), Vector2(45, 34), Vector2(25, 51)]:
				ln(q, q + Vector2(6, 2), Color(light[4], 0.62))
		"cmochonok":
			var sc := ramp(Color("#4a8a4a"))
			for i in 10:
				var tt := i / 9.0
				e(18 - 10 * tt, 54 - 6 * sin(tt * PI), 5 - 3 * tt, 5 - 3 * tt, sc)
			p([Vector2(26, 38), Vector2(8, 14), Vector2(14, 28), Vector2(6, 30), Vector2(22, 44)], rp)
			p([Vector2(38, 38), Vector2(56, 12), Vector2(50, 28), Vector2(60, 30), Vector2(42, 44)], rp)
			ln(Vector2(26, 38), Vector2(8, 14), dark[0])
			ln(Vector2(38, 38), Vector2(56, 12), dark[0])
			r(22, 52, 5, 9, sc)
			r(35, 52, 5, 9, sc)
			e(30, 47, 14, 10, sc)
			e(30, 50, 9, 5, ramp(Color("#e8d8a0")))
			e(42, 32, 6, 9, sc)
			e(46, 22, 10, 8, sc)
			e(54, 25, 6, 4, sc)
			p([Vector2(40, 17), Vector2(36, 7), Vector2(44, 15)], ramp(Color("#f0e0b0")))
			p([Vector2(46, 15), Vector2(46, 5), Vector2(50, 15)], ramp(Color("#f0e0b0")))
			eye(46, 20, 3, Color("#f0c020"), Vector2(0.5, 0))
			c(58, 24, 1, INK)
			c(61, 21, 1.5, Color(0.85, 0.85, 0.85, 0.6))
			for q in [Vector2(34, 38), Vector2(35, 43), Vector2(39, 40)]:
				p([q, q + Vector2(2, -2), q + Vector2(4, 0), q + Vector2(2, 2)], light)
			ln(Vector2(52, 28), Vector2(59, 27), sc[0])
			jewel(Vector2(9, 46), Vector2(2.5, 3), Color("#cfa65b"), Color("#ffed9f"))
		"volat", "cvolat":
			var crys := kind == "cvolat"
			var sk := ramp(Color("#9ad0e0")) if crys else ramp(Color("#d8a888"))
			r(20, 48, 10, 14, ramp(Color("#4a4a5a")) if crys else ramp(Color("#5a4a3a")))
			r(34, 48, 10, 14, ramp(Color("#4a4a5a")) if crys else ramp(Color("#5a4a3a")))
			ln(Vector2(17, 34), Vector2(14, 14), sk[2], 5.0)
			ln(Vector2(47, 34), Vector2(50, 14), sk[2], 5.0)
			e(32, 38, 18, 14, ramp(Color("#b8c8d8")) if crys else linen)
			r(14, 44, 36, 3, red)
			for i in 6:
				c(24 + i * 3.2, 28, 1.1, Color("#c83a3a"))
			e(32, 8, 19, 8, rp)
			for i in 3:
				c(24 + i * 8, 6 + i % 2 * 2, 1.4, light[4])
			e(32, 24, 9, 9, sk)
			p([Vector2(26, 27), Vector2(38, 27), Vector2(35, 36), Vector2(32, 38), Vector2(29, 36)], ramp(Color("#d8d0c0")))
			c(28.5, 22, 1.5, INK)
			c(35.5, 22, 1.5, INK)
			ln(Vector2(26, 19), Vector2(30, 20), INK, 1.5)
			ln(Vector2(34, 20), Vector2(38, 19), INK, 1.5)
			if crys:
				var cr := ramp(Color("#7ad0f0"))
				for q in [[12, 34], [16, 28], [48, 28], [52, 34], [26, 50], [40, 52]]:
					p([Vector2(q[0] - 3, q[1] + 4), Vector2(q[0], q[1] - 8), Vector2(q[0] + 3, q[1] + 4)], cr)
				c(28.5, 22, 1.2, Color("#7ff0ff"))
				c(35.5, 22, 1.2, Color("#7ff0ff"))
			var chisel := ramp(Color("#836e65") if not crys else Color("#51798f"))
			ln(Vector2(12, 14), Vector2(20, 8), chisel[1])
			ln(Vector2(20, 8), Vector2(32, 10), chisel[1])
			ln(Vector2(32, 10), Vector2(40, 4), chisel[1])
			for x in [25, 32, 39]:
				jewel(Vector2(x, 45), Vector2(2, 2), Color("#8f4d45"), light[4])
			if crys:
				for q in [Vector2(18, 9), Vector2(47, 12), Vector2(46, 32)]:
					jewel(q, Vector2(2.5, 4.5), Color("#a6eeed"), Color("#f1ffff"))
		"kladnik":
			var goldr := ramp(Color("#d4a253"))
			var coat := ramp(Color("#42354e").lerp(el, 0.26))
			var braids := ramp(Color("#ddc5a5"))
			e(31, 57, 27, 5, goldr)
			for i in 12:
				var x := rng.randf_range(8, 53)
				var y := 51 + absf(x - 31) * 0.21 + rng.randf_range(0, 3)
				e(x, y, 2.3, 0.85, goldr)
			for q in [Vector2(10, 54), Vector2(48, 55), Vector2(54, 54)]:
				p([q + Vector2(-4, 2), q + Vector2(-2, -8), q + Vector2(2, -13), q + Vector2(4, 2)], rp)
				ln(q + Vector2(2, -11), q + Vector2(1, -3), light[4])
			p([Vector2(25, 31), Vector2(37, 29), Vector2(45, 52), Vector2(35, 57), Vector2(17, 53)], coat)
			p([Vector2(28, 13), Vector2(39, 14), Vector2(44, 21), Vector2(35, 33), Vector2(19, 30)], coat)
			ln(Vector2(21, 28), Vector2(33, 15), goldr[2], 2)
			e(31, 26, 7, 5, ramp(Color("#21192c")))
			geye(28.5, 26, 1.5, Color("#ffcf72"))
			geye(35, 25, 1.6, Color("#ffcf72"))
			p([Vector2(24, 30), Vector2(37, 28), Vector2(35, 41), Vector2(31, 37), Vector2(28, 43)], braids)
			ln(Vector2(41, 37), Vector2(49, 35), coat[3], 3)
			ln(Vector2(46, 35), Vector2(52, 35), goldr[2])
			glow(49, 42, 9, Color("#ffd487"), 0.16)
			r(45, 37, 8, 10, goldr)
			r(47, 39, 4, 6, ramp(Color("#ffe7a4")))
			ln(Vector2(49, 39), Vector2(49, 45), goldr[1])
			ln(Vector2(19, 52), Vector2(26, 54), goldr[3])
		"chort":
			var fur2 := ramp(Color("#3a2a28"))
			var bone := ramp(Color("#e8dcc0"))
			ln(Vector2(40, 48), Vector2(56, 52), fur2[2], 2.0)
			ln(Vector2(56, 52), Vector2(58, 42), fur2[2], 2.0)
			e(58, 40, 3, 4, fur2)
			p([Vector2(23, 46), Vector2(30, 46), Vector2(29, 56), Vector2(25, 60)], fur2)
			p([Vector2(34, 46), Vector2(41, 46), Vector2(39, 60), Vector2(35, 56)], fur2)
			r(23, 59, 5, 3, ramp(Color("#1a1414")))
			r(36, 59, 5, 3, ramp(Color("#1a1414")))
			e(32, 40, 13, 11, fur2)
			ln(Vector2(20, 36), Vector2(10, 28), fur2[2], 3.0)
			ln(Vector2(44, 36), Vector2(54, 30), fur2[2], 3.0)
			ln(Vector2(54, 30), Vector2(56, 10), wood[2], 1.5)
			for i in 3:
				ln(Vector2(52 + i * 2, 12), Vector2(52 + i * 2, 6), Color("#a0a0a8"))
			ln(Vector2(52, 12), Vector2(56, 12), Color("#a0a0a8"))
			e(32, 23, 12, 11, fur2)
			p([Vector2(22, 17), Vector2(14, 3), Vector2(26, 13)], bone)
			p([Vector2(42, 17), Vector2(50, 3), Vector2(38, 13)], bone)
			e(32, 28, 5, 4, ramp(Color("#d88a80")))
			c(30.5, 28, 0.9, INK)
			c(33.5, 28, 0.9, INK)
			eye(26.5, 20, 3.2, rp[2])
			eye(37.5, 20, 3.2, rp[2])
			ln(Vector2(27, 33), Vector2(37, 33), INK)
			ln(Vector2(15, 5), Vector2(22, 14), bone[4])
			ln(Vector2(24, 13), Vector2(20, 12), bone[1])
			ln(Vector2(43, 13), Vector2(47, 10), bone[1])
			p([Vector2(22, 35), Vector2(43, 35), Vector2(38, 41), Vector2(28, 41)], red)
			jewel(Vector2(33, 39), Vector2(2.5, 2.4), Color("#a7825b"), Color("#fff0b0"))
		"anchutka":
			e(27, 59, 3.5, 3, dark)
			e(37, 59, 3.5, 3, dark)
			ln(Vector2(40, 54), Vector2(52, 46), dark[1], 1.5)
			p([Vector2(52, 42), Vector2(56, 46), Vector2(51, 48)], dark)
			p([Vector2(24, 46), Vector2(8, 36), Vector2(12, 46), Vector2(20, 52)], dark)
			p([Vector2(40, 46), Vector2(56, 36), Vector2(52, 46), Vector2(44, 52)], dark)
			e(32, 50, 9, 8, rp)
			e(32, 33, 14, 12, rp)
			p([Vector2(22, 26), Vector2(18, 15), Vector2(26, 23)], light)
			p([Vector2(42, 26), Vector2(46, 15), Vector2(38, 23)], light)
			eye(26, 32, 4.5, Color("#f0d020"))
			eye(38, 32, 4.5, Color("#f0d020"))
			ln(Vector2(23, 40), Vector2(41, 40), INK, 1.5)
			for i in 4:
				p([Vector2(25 + i * 4, 40), Vector2(28 + i * 4, 40), Vector2(26.5 + i * 4, 43)], ramp(Color.WHITE))
			p([Vector2(12, 44), Vector2(18, 46), Vector2(21, 51)], rp)
			p([Vector2(52, 44), Vector2(46, 46), Vector2(43, 51)], rp)
			jewel(Vector2(32, 24), Vector2(3, 3), el.darkened(0.18), light[4])
			for x in [23, 41]:
				ln(Vector2(x, 37), Vector2(x + 2, 36), light[3])
		"perun":
			var wing := ramp(Color("#5a5a8a"))
			var lw := [Vector2(28, 30), Vector2(2, 8), Vector2(6, 20), Vector2(1, 26), Vector2(8, 32), Vector2(4, 40), Vector2(22, 44)]
			p(lw, wing)
			p(mirror_poly(lw), wing)
			for s2: float in [-1.0, 1.0]:
				var bx := 32.0 + s2 * 18
				ln(Vector2(bx, 18), Vector2(bx + s2 * 4, 26), light[4], 1.5)
				ln(Vector2(bx + s2 * 4, 26), Vector2(bx, 28), light[4], 1.5)
				ln(Vector2(bx, 28), Vector2(bx + s2 * 5, 38), light[4], 1.5)
			e(32, 40, 11, 15, ramp(Color("#7a6a98")))
			e(32, 44, 7, 9, ramp(Color("#e8e0f0")))
			e(32, 22, 8, 8, ramp(Color("#f0f0f8")))
			for i in 5:
				e(24 + i * 4, 14 + absf(i - 2), 2.5, 2, ramp(Color("#4a8a2a")))
			p([Vector2(32, 23), Vector2(41, 25), Vector2(34, 30)], ramp(Color("#e0a830")))
			geye(29.5, 21, 1.6, el)
			for x in [27, 37]:
				ln(Vector2(x, 54), Vector2(x - 2, 60), Color("#e0a830"), 1.5)
				ln(Vector2(x, 54), Vector2(x + 2, 60), Color("#e0a830"), 1.5)
			ln(Vector2(14, 58), Vector2(22, 54), light[4], 1.5)
			ln(Vector2(22, 54), Vector2(20, 60), light[4], 1.5)
			ln(Vector2(20, 60), Vector2(30, 56), light[4], 1.5)
			for direction: int in [-1, 1]:
				for i in 3:
					var root := Vector2(32 + direction * (10 + i * 5), 36 - i * 2)
					p([root, root + Vector2(direction * 7, -8), root + Vector2(direction * 5, 2)], light)
			jewel(Vector2(32, 38), Vector2(3.2, 4.2), Color("#c68843"), Color("#fffbbb"))
			ln(Vector2(27, 44), Vector2(33, 47), light[4])
		"volkolak":
			p([Vector2(22, 50), Vector2(28, 50), Vector2(26, 58), Vector2(22, 62)], rp)
			p([Vector2(36, 50), Vector2(42, 50), Vector2(42, 62), Vector2(38, 58)], rp)
			e(32, 42, 13, 14, rp)
			p([Vector2(21, 33), Vector2(43, 33), Vector2(42, 50), Vector2(37, 46), Vector2(32, 52), Vector2(27, 46), Vector2(22, 50)], linen)
			for i in 6:
				p([Vector2(23 + i * 3.4, 46), Vector2(24.5 + i * 3.4, 44.5), Vector2(26 + i * 3.4, 46), Vector2(24.5 + i * 3.4, 47.5)], red)
			r(21, 40, 22, 2.5, red)
			ln(Vector2(20, 36), Vector2(10, 48), rp[2], 4.0)
			ln(Vector2(44, 36), Vector2(54, 48), rp[2], 4.0)
			for i in 3:
				ln(Vector2(10, 49), Vector2(7 + i * 2.5, 54), Color.WHITE)
				ln(Vector2(54, 49), Vector2(52 + i * 2.5, 54), Color.WHITE)
			p([Vector2(23, 18), Vector2(22, 4), Vector2(29, 14)], rp)
			p([Vector2(41, 18), Vector2(42, 4), Vector2(35, 14)], rp)
			e(32, 21, 11, 10, rp)
			e(32, 28, 6, 5, light)
			c(32, 25.5, 1.8, INK)
			ln(Vector2(28, 31), Vector2(36, 31), INK)
			p([Vector2(29, 31), Vector2(30.5, 31), Vector2(29.8, 34)], ramp(Color.WHITE))
			p([Vector2(33.5, 31), Vector2(35, 31), Vector2(34.2, 34)], ramp(Color.WHITE))
			geye(27, 19, 1.8, Color("#ffd040"))
			geye(37, 19, 1.8, Color("#ffd040"))
			for q in [Vector2(19, 25), Vector2(22, 28), Vector2(42, 27), Vector2(45, 24)]:
				p([q, q + Vector2(0, 5), q + Vector2(4 if q.x < 32 else -4, 0)], rp)
			ln(Vector2(23, 6), Vector2(25, 14), red[2])
			ln(Vector2(41, 6), Vector2(39, 14), red[2])
			p([Vector2(24, 34), Vector2(29, 34), Vector2(37, 50), Vector2(35, 50)], wood)
		"zhizh":
			glow(32, 34, 28, el, 0.12)
			p([Vector2(32, 1), Vector2(41, 17), Vector2(49, 11), Vector2(51, 33), Vector2(45, 56), Vector2(19, 56), Vector2(13, 33), Vector2(15, 11), Vector2(23, 17)], rp)
			p([Vector2(32, 14), Vector2(40, 28), Vector2(42, 44), Vector2(22, 44), Vector2(24, 28)], light)
			e(32, 52, 12, 7, ramp(Color("#3a2a2a")))
			ln(Vector2(24, 52), Vector2(30, 50), Color("#ff8a30"))
			ln(Vector2(34, 54), Vector2(40, 51), Color("#ff8a30"))
			e(27, 32, 2.5, 3.5, [INK, INK, INK, INK, INK])
			e(37, 32, 2.5, 3.5, [INK, INK, INK, INK, INK])
			c(27, 33, 1, Color.WHITE)
			c(37, 33, 1, Color.WHITE)
			ln(Vector2(27, 39), Vector2(32, 41), INK, 1.5)
			ln(Vector2(32, 41), Vector2(37, 39), INK, 1.5)
			for i in 6:
				c(rng.randf_range(8, 56), rng.randf_range(2, 30), rng.randf_range(0.8, 1.6), light[4])
			p([Vector2(17, 36), Vector2(9, 28), Vector2(11, 40), Vector2(20, 48)], rp)
			p([Vector2(46, 37), Vector2(55, 24), Vector2(54, 40), Vector2(45, 49)], rp)
			ln(Vector2(32, 17), Vector2(29, 26), Color("#fff2af"))
			ln(Vector2(29, 26), Vector2(25, 25), Color("#fff2af"))
			jewel(Vector2(31, 50), Vector2(3, 2), Color("#a83535"), Color("#ffe28d"))
		"hapun":
			var sack := ramp(Color("#a08a5a"))
			e(44, 32, 13, 14, sack)
			ln(Vector2(38, 20), Vector2(46, 18), Color("#5a4a2a"), 1.5)
			r(24, 50, 5, 12, dark)
			r(33, 50, 5, 12, dark)
			e(30, 41, 12, 12, rp)
			for i in 3:
				ln(Vector2(22 + i * 6, 34), Vector2(24 + i * 6, 50), dark[0])
			ln(Vector2(20, 38), Vector2(8, 44), rp[2], 3.0)
			ln(Vector2(8, 44), Vector2(6, 54), rp[2], 3.0)
			e(6, 56, 5, 4, rp)
			for i in 4:
				ln(Vector2(3 + i * 2, 58), Vector2(2 + i * 2.5, 62), Color("#f0e0c0"))
			e(24, 26, 9, 8, rp)
			c(21, 25, 1.6, Color("#ffd040"))
			c(27, 25, 1.6, Color("#ffd040"))
			ln(Vector2(19, 31), Vector2(29, 31), INK, 1.5)
			for i in 3:
				p([Vector2(20 + i * 3, 31), Vector2(22 + i * 3, 31), Vector2(21 + i * 3, 33)], ramp(Color.WHITE))
			p([Vector2(38, 24), Vector2(46, 20), Vector2(54, 24), Vector2(51, 35), Vector2(43, 38)], sack)
			ln(Vector2(38, 28), Vector2(45, 37), sack[0], 2)
			for q in [Vector2(46, 26), Vector2(48, 30), Vector2(50, 34)]:
				ln(q, q + Vector2(3, -2), sack[4])
			jewel(Vector2(31, 40), Vector2(3, 3), Color("#ad6b45"), Color("#ffe098"))
		"shatan":
			var moss3 := ramp(Color("#6e8a3a"))
			e(32, 56, 29, 7, ramp(Color("#2e4a4a")))
			e(9, 53, 6, 4, moss3)
			e(55, 54, 6, 4, moss3)
			ln(Vector2(20, 34), Vector2(12, 22), rp[2], 3.0)
			ln(Vector2(44, 34), Vector2(52, 22), rp[2], 3.0)
			for i in 3:
				ln(Vector2(12, 22), Vector2(9 + i * 3, 17), Color("#f0e0c0"))
				ln(Vector2(52, 22), Vector2(49 + i * 3, 17), Color("#f0e0c0"))
			e(32, 46, 13, 12, rp, 54.0)
			e(32, 30, 11, 10, rp)
			p([Vector2(23, 24), Vector2(15, 10), Vector2(19, 6), Vector2(26, 20)], ramp(Color("#4a3a2a")))
			p([Vector2(41, 24), Vector2(49, 10), Vector2(45, 6), Vector2(38, 20)], ramp(Color("#4a3a2a")))
			for i in 5:
				ln(Vector2(23 + i * 4.5, 21), Vector2(22 + i * 4.5, 25 + i % 2 * 2), moss3[2], 1.5)
			c(27.5, 29, 2.6, INK)
			c(36.5, 29, 2.6, INK)
			geye(27.5, 29, 1.5, Color("#ffd040"))
			geye(36.5, 29, 1.5, Color("#ffd040"))
			ln(Vector2(14, 56), Vector2(22, 56), Color(1, 1, 1, 0.5))
			ln(Vector2(42, 57), Vector2(50, 57), Color(1, 1, 1, 0.5))
			for q in [Vector2(17, 13), Vector2(22, 17), Vector2(44, 13), Vector2(48, 9)]:
				ln(q, q + Vector2(2, 1), moss3[3], 2)
			p([Vector2(22, 39), Vector2(32, 46), Vector2(42, 40), Vector2(35, 48), Vector2(29, 49)], moss3)
			ln(Vector2(27, 35), Vector2(32, 37), dark[0])
			ln(Vector2(32, 37), Vector2(37, 35), dark[0])
		"asilok":
			var arm := ramp(Color("#3a3444"))
			var metal := ramp(Color("#8a8a94"))
			r(21, 48, 9, 14, arm)
			r(34, 48, 9, 14, arm)
			ln(Vector2(46, 40), Vector2(56, 8), wood[2], 4.0)
			e(56, 9, 6, 7, wood)
			for q in [Vector2(51, 6), Vector2(61, 6), Vector2(56, 2), Vector2(56, 15)]:
				c(q.x, q.y, 1.3, metal[4])
			e(32, 39, 16, 13, arm)
			for i in 12:
				c(22 + (i % 6) * 4, 36 + (i / 6) * 5, 0.8, metal[3])
			e(13, 42, 9, 11, ramp(Color("#7a3a2a")))
			c(13, 42, 2.6, metal[3])
			e(32, 22, 9, 9, ramp(Color("#8a7060")))
			p([Vector2(22, 22), Vector2(32, 5), Vector2(42, 22)], metal)
			r(31, 17, 2, 9, metal)
			p([Vector2(25, 25), Vector2(39, 25), Vector2(35, 35), Vector2(29, 35)], ramp(Color("#2a2028")))
			geye(28, 22, 1.5, el)
			geye(36, 22, 1.5, el)
			p([Vector2(10, 40), Vector2(14, 33), Vector2(19, 37), Vector2(19, 46), Vector2(13, 51), Vector2(8, 46)], arm)
			ln(Vector2(10, 42), Vector2(14, 36), metal[3])
			jewel(Vector2(14, 42), Vector2(3, 4), Color("#985644"), Color("#ffc276"))
			p([Vector2(21, 36), Vector2(25, 33), Vector2(33, 38), Vector2(29, 42)], metal)
			ln(Vector2(24, 37), Vector2(32, 40), arm[0])
		"letun":
			for i in 9:
				c(4 + i * 3, 56 - i * 1.8, 4.5 - i * 0.35, Color(el, 0.3))
			for i in 18:
				var tt := i / 17.0
				e(8 + 42 * tt, 46 - 18 * tt + 7 * sin(tt * PI * 2.5), 2.5 + 3.5 * tt, 2.5 + 3.5 * tt, rp)
			p([Vector2(28, 38), Vector2(22, 22), Vector2(34, 34)], light)
			p([Vector2(36, 32), Vector2(40, 16), Vector2(42, 30)], light)
			for i in 5:
				p([Vector2(44 + i * 2, 16), Vector2(42 + i * 3, 4 + i % 2 * 3), Vector2(48 + i * 2, 14)], ramp(Color("#ffd040")))
			e(52, 19, 9, 7, rp)
			e(59, 22, 4, 3, rp)
			geye(52, 17, 1.8, Color("#ffe040"))
			p([Vector2(56, 24), Vector2(58, 24), Vector2(57, 27)], ramp(Color.WHITE))
			for i in 5:
				c(rng.randf_range(4, 60), rng.randf_range(4, 60), 1, Color("#ffd060"))
			for q in [Vector2(25, 38), Vector2(33, 33), Vector2(41, 27)]:
				ln(q, q + Vector2(-1, -3), Color("#ffd775"))
			p([Vector2(44, 18), Vector2(35, 12), Vector2(42, 21)], rp)
			jewel(Vector2(57, 20), Vector2(1.7, 2.2), Color("#9b3836"), Color("#ffbd67"))
		"podvei":
			var snow := ramp(Color("#e0ecf8"))
			for i in 10:
				var y := 8.0 + i * 5.2
				var rx := 27.0 - i * 2.4
				e(32 + sin(i * 1.3) * 4, y, rx, 3.6, snow if i % 2 == 0 else light)
			for i in 10:
				var y2 := 8.0 + i * 5.2
				ln(Vector2(32 + sin(i * 1.3) * 4 - (27 - i * 2.4) * 0.8, y2), Vector2(32 + sin(i * 1.3) * 4 + (27 - i * 2.4) * 0.5, y2 + 1), dark[1])
			e(27, 17, 3, 2, [INK, INK, INK, INK, INK])
			e(37, 17, 3, 2, [INK, INK, INK, INK, INK])
			c(27, 17, 0.9, el.lightened(0.6))
			c(37, 17, 0.9, el.lightened(0.6))
			e(32, 24, 4, 2, [INK, INK, INK, INK, INK])
			for i in 8:
				var q := Vector2(rng.randf_range(2, 62), rng.randf_range(2, 60))
				ln(q - Vector2(1.5, 0), q + Vector2(1.5, 0), Color.WHITE)
				ln(q - Vector2(0, 1.5), q + Vector2(0, 1.5), Color.WHITE)
			var gust := Color("#6a9bc4")
			for i in 4:
				var y := 30.0 + i * 6
				var x := 19.0 + i * 3
				ln(Vector2(x, y), Vector2(46 - i * 3, y - 3), gust)
				ln(Vector2(x + 4, y - 1), Vector2(41 - i * 2, y - 3), Color("#effcff"))
			jewel(Vector2(32, 11), Vector2(3, 4), Color("#81b9de"), Color("#f6ffff"))
		"loima":
			var pale3 := ramp(Color("#e4eef4"))
			e(32, 57, 26, 6, ramp(Color("#9ad8f0")))
			p([Vector2(22, 16), Vector2(42, 16), Vector2(50, 52), Vector2(41, 45), Vector2(32, 36), Vector2(23, 45), Vector2(14, 52)], dark)
			p([Vector2(25, 30), Vector2(39, 30), Vector2(46, 56), Vector2(18, 56)], ramp(Color("#d8eef8")))
			for i in 6:
				p([Vector2(19 + i * 5, 55), Vector2(22 + i * 5, 55), Vector2(20.5 + i * 5, 61)], ramp(Color("#c0e8f8")))
			ln(Vector2(26, 33), Vector2(17, 43), pale3[2], 2.0)
			ln(Vector2(38, 33), Vector2(47, 43), pale3[2], 2.0)
			e(32, 22, 7, 8, pale3)
			ln(Vector2(28, 22), Vector2(31, 22), Color("#3a6a8a"))
			ln(Vector2(33, 22), Vector2(36, 22), Color("#3a6a8a"))
			ln(Vector2(30, 27), Vector2(34, 27), Color("#c07080"))
			var cols := [Color("#e04040"), Color("#4a7ae8"), Color("#f0d040"), Color("#e04040"), Color("#4a7ae8")]
			for i in 5:
				flower_at(24 + i * 4, 14 + absf(i - 2) * 1.2, cols[i])
			glow(32, 40, 26, el, 0.06)
			var glass := ramp(Color("#83c0d8"))
			p([Vector2(20, 46), Vector2(27, 47), Vector2(32, 38), Vector2(37, 46), Vector2(44, 47), Vector2(39, 53), Vector2(25, 54)], glass)
			ln(Vector2(24, 51), Vector2(31, 43), glass[4])
			ln(Vector2(33, 44), Vector2(39, 52), glass[4])
			jewel(Vector2(32, 33), Vector2(2.7, 4), Color("#519bb8"), Color("#e6feff"))
		"ziuzia":
			var coat := ramp(Color("#e8eef4"))
			e(26, 62, 4, 2, ramp(Color("#f0b0a0")))
			e(38, 62, 4, 2, ramp(Color("#f0b0a0")))
			ln(Vector2(50, 10), Vector2(52, 62), wood[2], 2.0)
			p([Vector2(46, 12), Vector2(50, 2), Vector2(54, 12), Vector2(50, 16)], light)
			p([Vector2(22, 26), Vector2(42, 26), Vector2(48, 60), Vector2(16, 60)], coat)
			r(30, 28, 4, 32, rp)
			r(16, 57, 32, 3, rp)
			ln(Vector2(41, 32), Vector2(50, 36), coat[2], 4.0)
			e(32, 18, 8, 8, ramp(Color("#f0d0c0")))
			p([Vector2(24, 20), Vector2(40, 20), Vector2(37, 44), Vector2(32, 49), Vector2(27, 44)], ramp(Color("#f8f8fc")))
			e(32, 11, 10, 6, coat, 13.0)
			r(22, 12, 20, 3, rp)
			c(29, 17, 1.2, INK)
			c(35, 17, 1.2, INK)
			ln(Vector2(26, 14.5), Vector2(31, 15.5), Color.WHITE, 1.5)
			ln(Vector2(33, 15.5), Vector2(38, 14.5), Color.WHITE, 1.5)
			c(26.5, 20.5, 1.6, Color(1, 0.4, 0.4, 0.5))
			c(37.5, 20.5, 1.6, Color(1, 0.4, 0.4, 0.5))
			for i in 6:
				var q2 := Vector2(rng.randf_range(4, 60), rng.randf_range(4, 56))
				ln(q2 - Vector2(1.5, 0), q2 + Vector2(1.5, 0), Color("#cfe8ff"))
				ln(q2 - Vector2(0, 1.5), q2 + Vector2(0, 1.5), Color("#cfe8ff"))
			for q in [Vector2(21, 53), Vector2(32, 55), Vector2(43, 53)]:
				jewel(q, Vector2(2.5, 3), Color("#83a8bf"), Color("#f9ffff"))
			ln(Vector2(30, 27), Vector2(32, 44), Color("#b9c9dd"))
			ln(Vector2(32, 44), Vector2(36, 33), Color("#c9d8e6"))
			jewel(Vector2(50, 9), Vector2(2.6, 5.2), Color("#79acd2"), Color("#edffff"))
		"hohlik":
			e(25, 59, 4, 2.5, dark)
			e(39, 59, 4, 2.5, dark)
			e(32, 40, 17, 17, rp)
			for i in 24:
				var a := i * TAU / 24.0
				var rr := rng.randf_range(15, 19)
				e(32 + cos(a) * rr, 40 + sin(a) * rr * 0.95, 3.5, 4.5, rp if i % 3 else light)
			for i in 7:
				ln(Vector2(22 + i * 3.4, 30), Vector2(21 + i * 3.4, 39), dark[2], 1.5)
			c(27, 40, 2.6, INK)
			c(37, 40, 2.6, INK)
			c(27, 40, 1.3, el.lightened(0.3))
			c(37, 40, 1.3, el.lightened(0.3))
			e(32, 46, 3, 2.5, ramp(Color("#5a8ab0")))
			p([Vector2(25, 23), Vector2(22, 13), Vector2(28, 21)], light)
			p([Vector2(39, 23), Vector2(42, 13), Vector2(36, 21)], light)
			for i in 5:
				p([Vector2(20 + i * 6, 55), Vector2(23 + i * 6, 55), Vector2(21.5 + i * 6, 60)], ramp(Color("#c0e8f8")))
			for q in [Vector2(19, 41), Vector2(24, 48), Vector2(32, 50), Vector2(40, 48), Vector2(45, 41)]:
				ln(q, q + Vector2(2, 3), Color("#7696b3"))
			jewel(Vector2(34, 33), Vector2(2.5, 3.5), Color("#6295bd"), Color("#f4ffff"))
			ln(Vector2(24, 20), Vector2(23, 15), Color("#fcffff"))
			ln(Vector2(41, 18), Vector2(42, 15), Color("#fcffff"))
		"zlyden":
			var gray := ramp(Color("#8a8478"))
			for k in 3:
				var ox: float = [-17.0, 0.0, 17.0][k]
				var oy: float = [5.0, -3.0, 5.0][k]
				ln(Vector2(29 + ox, 52 + oy), Vector2(28 + ox, 59 + oy), gray[1], 1.5)
				ln(Vector2(35 + ox, 52 + oy), Vector2(36 + ox, 59 + oy), gray[1], 1.5)
				e(39 + ox, 46 + oy, 4, 5, ramp(Color("#8a6a3a")))
				e(32 + ox, 47 + oy, 7, 8, gray)
				e(31 + ox, 37 + oy, 6, 5.5, gray)
				p([Vector2(25 + ox, 36 + oy), Vector2(21 + ox, 31 + oy), Vector2(27 + ox, 33 + oy)], gray)
				p([Vector2(37 + ox, 36 + oy), Vector2(41 + ox, 31 + oy), Vector2(35 + ox, 33 + oy)], gray)
				geye(29 + ox, 37 + oy, 1.2, el)
				geye(33.5 + ox, 37 + oy, 1.2, el)
			for q in [Vector2(18, 51), Vector2(35, 43), Vector2(52, 51)]:
				jewel(q, Vector2(2, 2.5), Color("#a87349"), Color("#ffd689"))
			ln(Vector2(23, 49), Vector2(26, 45), gray[4])
			ln(Vector2(38, 46), Vector2(43, 47), gray[4])
		"nachnica":
			c(46, 14, 11, Color(1, 1, 0.85, 0.22))
			p([Vector2(26, 24), Vector2(38, 24), Vector2(48, 50), Vector2(42, 46), Vector2(38, 58), Vector2(32, 50), Vector2(26, 58), Vector2(22, 46), Vector2(16, 50)], ramp(Color("#e8e4f0")))
			p([Vector2(24, 10), Vector2(40, 10), Vector2(45, 40), Vector2(37, 30), Vector2(27, 30), Vector2(19, 40)], ramp(Color("#1a1420")))
			ln(Vector2(26, 28), Vector2(13, 32), ramp(Color("#d8d8e8"))[2], 2.0)
			ln(Vector2(38, 28), Vector2(51, 32), ramp(Color("#d8d8e8"))[2], 2.0)
			for i in 3:
				ln(Vector2(13, 32), Vector2(8, 30 + i * 2), Color("#d8d8e8"))
				ln(Vector2(51, 32), Vector2(56, 30 + i * 2), Color("#d8d8e8"))
			e(32, 18, 6, 7.5, ramp(Color("#d8d8e8")))
			e(29.5, 18, 1.6, 2.2, [INK, INK, INK, INK, INK])
			e(34.5, 18, 1.6, 2.2, [INK, INK, INK, INK, INK])
			c(29.5, 18.5, 0.8, el.lightened(0.5))
			c(34.5, 18.5, 0.8, el.lightened(0.5))
			for i in 6:
				c(rng.randf_range(8, 56), rng.randf_range(30, 62), rng.randf_range(2, 4), Color(el, 0.25))
			var moon := Color("#efdda8")
			ln(Vector2(25, 23), Vector2(22, 37), Color("#aa9dcf"))
			ln(Vector2(39, 24), Vector2(43, 37), Color("#8e7faf"))
			jewel(Vector2(32, 29), Vector2(2.4, 3.3), Color("#7d729d"), moon)
			for q in [Vector2(25, 42), Vector2(34, 45), Vector2(39, 49)]:
				c(q.x, q.y, 1.3, moon)
		"vedmak":
			var robe := ramp(Color("#3a2a4a"))
			ln(Vector2(48, 9), Vector2(50, 62), wood[2], 2.0)
			glow(48, 7, 8, el, 0.2)
			var star := []
			for i in 10:
				var a := -PI / 2 + i * TAU / 10.0
				var rr := 5.0 if i % 2 == 0 else 2.2
				star.append(Vector2(48 + cos(a) * rr, 7 + sin(a) * rr))
			p(star, light)
			p([Vector2(32, 12), Vector2(46, 60), Vector2(18, 60)], robe)
			for i in 4:
				ln(Vector2(26 + i * 4, 44 + i % 2 * 4), Vector2(27 + i * 4, 48 + i % 2 * 4), light[3])
			ln(Vector2(38, 32), Vector2(48, 36), robe[2], 3.0)
			e(32, 20, 9, 9, robe)
			e(32, 23, 6, 6, ramp(Color("#2a2028")))
			p([Vector2(28, 26), Vector2(36, 26), Vector2(32, 38)], ramp(Color("#b8b8b8")))
			geye(29.5, 22, 1.3, el)
			geye(34.5, 22, 1.3, el)
			for q in [Vector2(25, 50), Vector2(32, 54), Vector2(39, 51)]:
				jewel(q, Vector2(2.2, 3), Color("#aa93c3"), Color("#f9dc9e"))
			p([Vector2(25, 30), Vector2(31, 37), Vector2(38, 30), Vector2(42, 33), Vector2(32, 42), Vector2(22, 33)], dark)
			ln(Vector2(24, 32), Vector2(32, 39), light[3])
			ln(Vector2(32, 39), Vector2(39, 33), light[3])
		"morok":
			for i in 12:
				c(rng.randf_range(8, 56), rng.randf_range(12, 60), rng.randf_range(5, 10), Color(0.12, 0.08, 0.18, 0.35))
			e(32, 36, 22, 20, ramp(Color("#2a2038")))
			for i in 8:
				var a := i * TAU / 8.0
				c(32 + cos(a) * 22, 36 + sin(a) * 20, 5, Color(0.16, 0.1, 0.22, 0.6))
			var eyes := [Vector2(24, 26), Vector2(40, 26), Vector2(32, 21), Vector2(18, 36), Vector2(46, 36), Vector2(27, 33), Vector2(37, 33)]
			for q in eyes:
				geye(q.x, q.y, 2.4 if q.y < 30 else 1.8, el.lerp(Color("#ffd0ff"), 0.5))
			e(32, 46, 9, 4, [INK, INK, INK, INK, INK])
			for i in 5:
				p([Vector2(25 + i * 3.5, 43), Vector2(27.5 + i * 3.5, 43), Vector2(26.2 + i * 3.5, 46)], ramp(Color.WHITE))
			for q in [Vector2(12, 26), Vector2(49, 20), Vector2(48, 48), Vector2(17, 51)]:
				var smoke := Color("#a782c6", 0.58)
				ln(q, q + Vector2(4, -3), smoke)
				ln(q + Vector2(4, -3), q + Vector2(7, -2), smoke)
			jewel(Vector2(32, 12), Vector2(3.1, 4), Color("#895da9"), Color("#e4c2ed"))
		"mara":
			var night := ramp(Color("#211d36"))
			var veil := ramp(Color("#514d77").lerp(el, 0.35))
			var mist := ramp(Color("#7d92ac"))
			var bone := ramp(Color("#e2dfd0"))
			c(43, 22, 17, Color("#9fc1c9", 0.25))
			c(43, 22, 14.5, Color("#151627", 0.75))
			p([Vector2(39, 17), Vector2(63, 23), Vector2(71, 34), Vector2(62, 33), Vector2(56, 46),
				Vector2(77, 67), Vector2(65, 69), Vector2(52, 60), Vector2(56, 73), Vector2(40, 69),
				Vector2(29, 77), Vector2(20, 64), Vector2(6, 73), Vector2(14, 59), Vector2(25, 43),
				Vector2(21, 34), Vector2(6, 43), Vector2(11, 30), Vector2(18, 20)], veil)
			p([Vector2(34, 21), Vector2(49, 22), Vector2(55, 34), Vector2(47, 45), Vector2(53, 62),
				Vector2(41, 57), Vector2(30, 66), Vector2(33, 48), Vector2(25, 34)], night)
			for ribbon in [
				[Vector2(7, 59), Vector2(23, 54), Vector2(26, 46), Vector2(34, 50), Vector2(27, 61), Vector2(12, 65)],
				[Vector2(51, 48), Vector2(63, 44), Vector2(75, 45), Vector2(71, 48), Vector2(61, 50), Vector2(69, 58)],
				[Vector2(12, 74), Vector2(27, 67), Vector2(34, 69), Vector2(47, 63), Vector2(61, 64), Vector2(67, 68), Vector2(47, 69), Vector2(32, 75)],
			]:
				p(ribbon, mist)
			p([Vector2(28, 27), Vector2(25, 13), Vector2(19, 7), Vector2(29, 10), Vector2(34, 21)], veil)
			p([Vector2(46, 23), Vector2(52, 12), Vector2(62, 8), Vector2(58, 15), Vector2(53, 29)], veil)
			p([Vector2(32, 27), Vector2(42, 22), Vector2(50, 30), Vector2(47, 41), Vector2(40, 47),
				Vector2(33, 40), Vector2(29, 34)], bone)
			p([Vector2(32, 34), Vector2(38, 35), Vector2(37, 38), Vector2(33, 37)], night)
			p([Vector2(42, 35), Vector2(48, 32), Vector2(46, 37), Vector2(43, 38)], night)
			geye(35, 36, 1.3, Color("#bcf7e0"))
			geye(45, 35, 1.3, Color("#bcf7e0"))
			jewel(Vector2(41, 29), Vector2(2, 3), Color("#6d598c"), bone[4])
			ln(Vector2(39, 42), Vector2(43, 41), veil[1])
			for q in [Vector2(13, 47), Vector2(58, 39), Vector2(68, 61), Vector2(19, 68)]:
				c(q.x, q.y, 1.25, Color("#b5ddd6"))
		"cmok":
			var scales := ramp(Color("#8d3942").lerp(el, 0.20))
			var wing := ramp(Color("#65314a"))
			var bone := ramp(Color("#f4cd8a"))
			var coal := ramp(Color("#37253a"))
			p([Vector2(48, 41), Vector2(53, 24), Vector2(74, 4), Vector2(71, 18), Vector2(77, 23),
				Vector2(71, 28), Vector2(75, 36), Vector2(65, 36), Vector2(63, 48)], wing)
			p([Vector2(44, 44), Vector2(26, 45), Vector2(19, 35), Vector2(9, 37), Vector2(13, 27),
				Vector2(4, 23), Vector2(12, 18), Vector2(7, 7), Vector2(31, 19)], wing)
			p([Vector2(10, 9), Vector2(32, 24), Vector2(40, 42), Vector2(29, 33), Vector2(21, 34), Vector2(25, 24)], scales)
			p([Vector2(72, 7), Vector2(57, 25), Vector2(52, 42), Vector2(62, 32), Vector2(68, 34), Vector2(64, 24)], scales)
			for q in [Vector2(11, 22), Vector2(15, 32), Vector2(70, 24), Vector2(70, 34)]:
				var wing_joint := Vector2(39 if q.x < 40 else 52, 42)
				ln(q, wing_joint, wing[4])
			p([Vector2(50, 50), Vector2(66, 54), Vector2(74, 63), Vector2(72, 72), Vector2(58, 77), Vector2(38, 77),
				Vector2(26, 72), Vector2(12, 76), Vector2(3, 69), Vector2(9, 66), Vector2(7, 56),
				Vector2(15, 60), Vector2(18, 69), Vector2(31, 68), Vector2(46, 71), Vector2(61, 69), Vector2(64, 64), Vector2(56, 60)], scales)
			p([Vector2(35, 35), Vector2(52, 29), Vector2(54, 42), Vector2(54, 49), Vector2(65, 57), Vector2(61, 66),
				Vector2(46, 70), Vector2(31, 66), Vector2(29, 57), Vector2(39, 48)], scales)
			p([Vector2(44, 37), Vector2(51, 39), Vector2(50, 51), Vector2(54, 58), Vector2(48, 66), Vector2(36, 64), Vector2(39, 56)], bone)
			for i in 4:
				ln(Vector2(42 - i, 45 + i * 5), Vector2(50 - i, 46 + i * 5), bone[1])
			p([Vector2(29, 58), Vector2(35, 60), Vector2(33, 66), Vector2(25, 69), Vector2(21, 66)], coal)
			p([Vector2(55, 60), Vector2(61, 63), Vector2(58, 69), Vector2(49, 71), Vector2(48, 68)], coal)
			for q in [Vector2(23, 66), Vector2(27, 67), Vector2(49, 68), Vector2(53, 69)]:
				c(q.x, q.y, 1.3, bone[3])
			p([Vector2(38, 24), Vector2(30, 12), Vector2(33, 7), Vector2(38, 15), Vector2(47, 21)], bone)
			p([Vector2(48, 25), Vector2(55, 14), Vector2(58, 7), Vector2(61, 12), Vector2(57, 26)], bone)
			p([Vector2(54, 23), Vector2(49, 36), Vector2(39, 43), Vector2(24, 42), Vector2(19, 36), Vector2(27, 34),
				Vector2(35, 25), Vector2(42, 19)], scales)
			p([Vector2(21, 38), Vector2(39, 36), Vector2(43, 38), Vector2(37, 43), Vector2(24, 43)], coal)
			for i in 3:
				p([Vector2(25 + i * 4, 38), Vector2(28 + i * 4, 38), Vector2(27 + i * 4, 41)], bone)
			geye(39, 29, 2.3, Color("#ffd571"))
			ln(Vector2(35, 26), Vector2(43, 25), coal[1], 2)
			c(25, 36, 1.15, coal[0])
			for i in 7:
				var q := Vector2(rng.randf_range(4, 21), rng.randf_range(25, 48))
				c(q.x, q.y, rng.randf_range(0.75, 1.4), Color("#ffb762"))
		_:
			return false
	return true


# ---------- дом ----------
func hfloor(v: int) -> void:
	canvas(16, 16)
	var rp := ramp(Color("#b08858"))
	for y in 16:
		for x in 16:
			var plank := (y + (v * 5)) / 4
			var seam := y % 4 == 3 or (x + plank * 7) % 16 == 0
			img.set_pixel(x, y, rp[1] if seam else shade(rp, 0.58 + hash01(x, y, v + 7) * 0.12 - 0.08 * float(y % 4) / 4.0, x, y))


func hwall(kind: int) -> void:
	canvas(16, 16)
	var rp := ramp(Color("#7a5434"))
	for y in 16:
		for x in 16:
			var ly := y % 5
			var edge := ly == 4
			var tone: float = 0.72 - absf(float(ly) - 1.8) * 0.12 + hash01(x, y, 3) * 0.06
			img.set_pixel(x, y, rp[0] if edge else shade(rp, tone, x, y))
	for y in range(0, 16, 5):
		px(0, y + 1, rp[0])
		px(15, y + 2, rp[0])
	match kind:
		1:
			r(4, 3, 8, 9, ramp(Color("#5a3a22")))
			r(5, 4, 6, 7, ramp(Color("#9ad0f0")))
			for y in range(4, 11):
				px(8, y, Color("#5a3a22"))
			for x in range(5, 11):
				px(x, 7, Color("#5a3a22"))
			px(6, 5, Color(1, 1, 1, 0.8))
		2:
			r(2, 2, 12, 10, ramp(Color("#e8d8a8")))
			ln(Vector2(4, 5), Vector2(8, 4), Color("#7a5a3a"))
			ln(Vector2(8, 4), Vector2(11, 8), Color("#7a5a3a"))
			ln(Vector2(5, 9), Vector2(11, 8), Color("#3a8ae0"))
			c(9, 6, 1.2, Color("#c83a3a"))
			px(4, 5, Color("#2a6a3a"))
		3:
			e(8, 7, 6, 5, ramp(Color("#8a6a4a")))
			e(8, 7, 4, 3.2, ramp(Color("#6a4a30")))
			ln(Vector2(4, 3), Vector2(2, 0), Color("#e8e0c8"), 2)
			ln(Vector2(12, 3), Vector2(14, 0), Color("#e8e0c8"), 2)
			c(6.5, 7, 0.9, Color("#ffd040"))
			c(9.5, 7, 0.9, Color("#ffd040"))


func bed(part: int) -> void:
	var wd := ramp(Color("#8a5a30"))
	var cl := ramp(Color("#c84a3a"))
	if part == 0:
		r(1, 2, 14, 14, wd)
		r(2, 5, 12, 11, ramp(Color("#f0ead8")))
		e(8, 7, 4.5, 2.2, ramp(Color("#ffffff")))
		r(2, 11, 12, 5, cl)
	else:
		r(1, 0, 14, 13, wd)
		r(2, 0, 12, 11, cl)
		for x in range(2, 14, 3):
			for y in range(1, 11, 3):
				px(x + 1, y + 1, Color("#f0c040"))
		r(1, 13, 14, 2, ramp(Color("#5a3a20")))


func ledger() -> void:
	var wd := ramp(Color("#9a6a3a"))
	e(8, 14, 7, 2, ramp(Color("#000000").lightened(0.15)))
	r(1, 5, 14, 4, wd)
	r(2, 9, 2, 6, wd)
	r(12, 9, 2, 6, wd)
	r(4, 2, 8, 4, ramp(Color("#6a3a8a")))
	r(5, 2, 3, 3, ramp(Color("#f0e8d0")))
	r(8, 2, 3, 3, ramp(Color("#f0e8d0")))
	c(12.5, 3, 1.4, Color("#e8c040"))
	ln(Vector2(12.5, 0), Vector2(12.5, 2), Color("#ffe090"))


func oven() -> void:
	var br := ramp(Color("#c8b8a8"))
	r(1, 1, 14, 14, br)
	for y in range(2, 14, 3):
		for x in range(1, 15):
			if (x + (y / 3) * 2) % 5 == 0:
				px(x, y, br[1])
	e(8, 10, 4.5, 3.5, ramp(Color("#2a1a14")))
	e(8, 11, 3, 2, ramp(Color("#ff8a30")))
	c(8, 11, 1.2, Color("#ffe070"))
	r(5, 0, 6, 2, ramp(Color("#8a7a6a")))


func wbench() -> void:
	var wd := ramp(Color("#a07040"))
	e(8, 14, 7, 2, ramp(Color("#000000").lightened(0.15)))
	r(0, 6, 16, 4, wd)
	r(1, 10, 2, 5, wd)
	r(13, 10, 2, 5, wd)
	ln(Vector2(3, 5), Vector2(8, 2), Color("#8a8a9a"), 2)
	r(2, 4, 3, 2, ramp(Color("#6a4a2a")))
	r(10, 2, 4, 4, ramp(Color("#b8c0cc")))
	px(11, 3, Color.WHITE)


func garden() -> void:
	var so := ramp(Color("#6a4428"))
	r(0, 3, 16, 12, ramp(Color("#8a6a40")))
	r(1, 4, 14, 10, so)
	for i in 3:
		var x := 3 + i * 5
		ln(Vector2(x, 12), Vector2(x, 6), Color("#3a8a30"), 1)
		c(x - 1, 7, 1.4, Color("#5ab048"))
		c(x + 1, 8, 1.3, Color("#4aa040"))
		if i == 1:
			c(x, 5, 1.2, Color("#f080b0"))


# ---------- участок мастера ----------
func soil() -> void:
	grass_img(GRASS, 0)
	var rp := ramp(Color("#7a5030"))
	r(1, 2, 14, 13, ramp(Color("#5a3a20")))
	for y in range(3, 14):
		for x in range(2, 14):
			var furrow := (y - 3) % 3 == 2
			img.set_pixel(x, y, rp[1] if furrow else shade(rp, 0.55 + hash01(x, y, 5) * 0.2, x, y))


func hive() -> void:
	grass_img(GRASS, 2)
	e(8, 14, 6, 1.6, ramp(Color("#000000").lightened(0.15)))
	r(5, 11, 6, 4, ramp(Color("#8a5a30")))
	var hv := ramp(Color("#e8b040"))
	e(8, 8, 5.5, 5.5, hv)
	for y in [5, 8, 11]:
		ln(Vector2(3, y), Vector2(13, y), hv[1])
	c(8, 10, 1.2, Color("#3a2010"))
	px(12, 3, Color("#2a2a2a"))
	px(13, 3, Color("#ffe060"))
	px(3, 5, Color("#2a2a2a"))
	px(2, 5, Color("#ffe060"))


func coop() -> void:
	grass_img(GRASS, 1)
	var wd := ramp(Color("#a06a3a"))
	r(2, 6, 12, 9, wd)
	for x in range(2, 14, 3):
		ln(Vector2(x, 6), Vector2(x, 14), wd[1])
	var rf := ramp(Color("#c04a3a"))
	for i in 5:
		ln(Vector2(1 + i, 6 - i), Vector2(14 - i, 6 - i), rf[2 + (i % 2)])
	r(6, 10, 4, 5, ramp(Color("#3a2414")))
	c(8, 12, 1.0, Color("#f8f0e0"))


func board() -> void:
	grass_img(GRASS, 3)
	var wd := ramp(Color("#8a5a30"))
	r(2, 10, 2, 6, wd)
	r(12, 10, 2, 6, wd)
	r(1, 2, 14, 9, wd)
	r(2, 3, 12, 7, ramp(Color("#c8a070")))
	for i in 3:
		var px0 := 3 + i * 4
		r(px0, 4 + (i % 2), 3, 4, ramp(Color("#f4ecd8")))
		px(px0 + 1, 4 + (i % 2), Color("#c03030"))


func beacon(lit: int) -> void:
	grass_img(GRASS, 0)
	e(8, 14, 6, 1.8, ramp(Color("#000000").lightened(0.15)))
	var st := ramp(Color("#8a8278"))
	r(3, 9, 10, 6, st)
	for x in range(3, 13, 3):
		ln(Vector2(x, 9), Vector2(x, 14), st[1])
	r(2, 7, 12, 3, ramp(Color("#6a625a")))
	if lit > 0:
		e(8, 5, 4, 4.5, ramp(Color("#ff8a20")))
		e(8, 5.5, 2.4, 3, ramp(Color("#ffe070")))
	else:
		ln(Vector2(4, 7), Vector2(11, 5), Color("#5a3a20"), 2)
		ln(Vector2(5, 5), Vector2(12, 7), Color("#6a4a28"), 2)


func pgate() -> void:
	grass_img(GRASS, 0)
	var rp := ramp(WOOD.lightened(0.1))
	r(1, 3, 2, 12, rp)
	r(13, 3, 2, 12, rp)
	r(3, 5, 10, 2, rp)
	r(3, 10, 10, 2, rp)
	ln(Vector2(3, 11), Vector2(12, 6), rp[1], 1)
	c(8, 2, 1.4, Color("#e8c040"))


func pgopen() -> void:
	grass_img(GRASS, 0)
	var rp := ramp(WOOD.lightened(0.1))
	r(1, 3, 2, 12, rp)
	r(13, 3, 2, 12, rp)
	# распахнутая створка прижата к правому столбу
	r(11, 5, 2, 7, ramp(WOOD.lightened(0.2)))
	ln(Vector2(11, 6), Vector2(12, 10), rp[1], 1)
	c(2, 2, 1.2, Color("#e8c040"))
	c(14, 2, 1.2, Color("#e8c040"))


# ---------- аниме-портрет героя (96×96, плоские цел-тени) ----------
func fpoly(pts: Array, col: Color) -> void:
	var poly := PackedVector2Array(pts)
	var rc := Rect2(poly[0], Vector2.ZERO)
	for q in poly:
		rc = rc.expand(q)
	for y in range(int(rc.position.y), int(rc.end.y) + 1):
		for x in range(int(rc.position.x), int(rc.end.x) + 1):
			if Geometry2D.is_point_in_polygon(Vector2(x + 0.5, y + 0.5), poly):
				px(x, y, col)


func fell(cx: float, cy: float, rx: float, ry: float, col: Color) -> void:
	for y in range(int(floor(cy - ry)), int(ceil(cy + ry)) + 1):
		for x in range(int(floor(cx - rx)), int(ceil(cx + rx)) + 1):
			var nx := (x + 0.5 - cx) / rx
			var ny := (y + 0.5 - cy) / ry
			if nx * nx + ny * ny <= 1.0:
				px(x, y, col)


func portrait(expr: String, col: Dictionary) -> ImageTexture:
	canvas(96, 96)
	var skin: Color = col.get("skin", Color("#f4c8a0"))
	var sk_sh := skin.darkened(0.18).lerp(Color("#c06070"), 0.18)
	var hair: Color = col.get("hair", Color("#4a3a8a"))
	var h_sh := hair.darkened(0.35)
	var h_hi := hair.lightened(0.35)
	var shirt: Color = col.get("shirt", Color("#d84a3a"))
	var iris := hair.lightened(0.15).lerp(Color("#3a7ad0"), 0.35)
	# волосы сзади
	fell(48, 40, 31, 30, h_sh)
	fpoly([Vector2(19, 39), Vector2(15, 59), Vector2(21, 65), Vector2(28, 54)], h_sh)
	fpoly([Vector2(76, 36), Vector2(83, 54), Vector2(76, 64), Vector2(69, 54)], h_sh)
	# плечи и одежда
	fpoly([Vector2(8, 96), Vector2(18, 80), Vector2(36, 74), Vector2(60, 74), Vector2(78, 80), Vector2(88, 96)], shirt)
	fpoly([Vector2(8, 96), Vector2(18, 80), Vector2(30, 76), Vector2(26, 96)], shirt.darkened(0.25))
	fpoly([Vector2(24, 78), Vector2(29, 76), Vector2(44, 96), Vector2(35, 96)], Color("#6a3e34"))
	ln(Vector2(28, 79), Vector2(39, 95), Color("#b17a50"))
	# шея
	fpoly([Vector2(41, 62), Vector2(55, 62), Vector2(56, 78), Vector2(48, 84), Vector2(40, 78)], skin)
	fpoly([Vector2(41, 62), Vector2(55, 62), Vector2(55, 70), Vector2(41, 72)], sk_sh)
	# уши
	fell(27, 50, 4, 6, skin)
	fell(69, 50, 4, 6, skin)
	fell(27, 51, 2, 3, sk_sh)
	fell(69, 51, 2, 3, sk_sh)
	# лицо
	fpoly([Vector2(28, 32), Vector2(68, 32), Vector2(69, 52), Vector2(62, 64), Vector2(51, 72), Vector2(45, 72), Vector2(34, 64), Vector2(27, 52)], skin)
	fpoly([Vector2(28, 32), Vector2(68, 32), Vector2(68, 42), Vector2(28, 44)], sk_sh)
	# чёлка
	var bangs := [Vector2(20, 42), Vector2(22, 25), Vector2(33, 14), Vector2(52, 7), Vector2(48, 13),
		Vector2(62, 10), Vector2(72, 17), Vector2(78, 27), Vector2(74, 45), Vector2(68, 34),
		Vector2(63, 39), Vector2(59, 27), Vector2(52, 35), Vector2(45, 37), Vector2(46, 31),
		Vector2(35, 39), Vector2(27, 47), Vector2(28, 37)]
	fpoly(bangs, hair)
	fpoly([Vector2(20, 42), Vector2(22, 25), Vector2(34, 17), Vector2(30, 27), Vector2(27, 35)], h_sh)
	fpoly([Vector2(29, 30), Vector2(34, 22), Vector2(55, 15), Vector2(47, 21), Vector2(38, 24)], h_hi)
	fpoly([Vector2(51, 24), Vector2(57, 17), Vector2(64, 16), Vector2(69, 22), Vector2(63, 20)], h_hi)
	# лицо по эмоции
	var ly := 50.0
	match expr:
		"joy":
			for s in [-1, 1]:
				var cx: float = 48.0 + s * 10.0
				for i in 9:
					var xx: float = cx - 4 + i
					var yy := ly - 2.0 - sin(PI * i / 8.0) * 4.0
					px(int(xx), int(yy), INK)
					px(int(xx), int(yy) + 1, INK)
				ln(Vector2(cx - 5, ly - 12), Vector2(cx + 4, ly - 13), h_sh, 2)
				for k in 3:
					ln(Vector2(cx - 4 + k * 3, ly + 5), Vector2(cx - 5 + k * 3, ly + 7), Color("#f07080"))
			fpoly([Vector2(42, 60), Vector2(54, 60), Vector2(51, 67), Vector2(45, 67)], Color("#6a1a2a"))
			fpoly([Vector2(44, 64), Vector2(52, 64), Vector2(50, 67), Vector2(46, 67)], Color("#f07080"))
			ln(Vector2(42, 60), Vector2(54, 60), Color.WHITE)
		"shock":
			for s in [-1, 1]:
				var cx: float = 48.0 + s * 10.0
				fell(cx, ly, 5, 6.5, Color.WHITE)
				fell(cx, ly, 1.5, 1.5, INK)
				ln(Vector2(cx - 5, ly - 7), Vector2(cx + 5, ly - 7), INK, 2)
				ln(Vector2(cx - 4, ly - 15), Vector2(cx + 4, ly - 16 + s * 1), h_sh, 2)
			fell(48, 63, 2.5, 3.5, Color("#6a1a2a"))
			for k in 4:
				ln(Vector2(34 + k * 5, 33), Vector2(34 + k * 5, 40), Color("#5a6ad0"))
			fpoly([Vector2(72, 30), Vector2(76, 38), Vector2(72, 41), Vector2(68, 38)], Color("#a8d8f8"))
		"tired":
			for s in [-1, 1]:
				var cx: float = 48.0 + s * 10.0
				fell(cx, ly + 1, 5, 3.5, Color.WHITE)
				fell(cx, ly + 2, 3, 2.5, iris)
				fell(cx, ly + 2, 1.5, 1.5, INK)
				fpoly([Vector2(cx - 6, ly - 4), Vector2(cx + 6, ly - 4), Vector2(cx + 6, ly), Vector2(cx - 6, ly + 1)], skin)
				ln(Vector2(cx - 6, ly + 1), Vector2(cx + 6, ly), INK, 2)
				ln(Vector2(cx - 4, ly - 9), Vector2(cx + 4, ly - 8 + s * 2), h_sh, 2)
			for i in 8:
				px(44 + i, 63 + (i % 2), INK)
			fpoly([Vector2(72, 30), Vector2(76, 38), Vector2(72, 41), Vector2(68, 38)], Color("#a8d8f8"))
		_:
			# решимость: острые глаза, сведённые брови
			for s in [-1, 1]:
				var cx: float = 48.0 + s * 10.0
				fell(cx, ly, 5, 7, Color.WHITE)
				fell(cx + s * -0.5, ly + 1, 4, 6, iris)
				fell(cx + s * -0.5, ly + 2, 2.5, 3.5, iris.darkened(0.5))
				fell(cx - 1.5, ly - 2, 1.6, 2, Color.WHITE)
				px(int(cx + 1), int(ly + 4), Color.WHITE)
				var ix: float = cx - s * 6.0
				var ox: float = cx + s * 6.0
				fpoly([Vector2(ox, ly - 10), Vector2(ix, ly - 6), Vector2(ix, ly - 3), Vector2(ox, ly - 7)], INK)
				fpoly([Vector2(ox, ly - 16), Vector2(ix, ly - 10), Vector2(ix, ly - 8), Vector2(ox, ly - 13)], h_sh)
			ln(Vector2(44, 63), Vector2(51, 63), INK, 2)
			px(52, 62, INK)
	# нос
	px(49, 56, sk_sh.darkened(0.2))
	px(49, 57, sk_sh.darkened(0.2))
	for point in [Vector2i(32, 56), Vector2i(34, 58), Vector2i(37, 57), Vector2i(59, 57), Vector2i(62, 55)]:
		px(point.x, point.y, sk_sh.darkened(0.12))
	fpoly([Vector2(36, 73), Vector2(47, 77), Vector2(61, 72), Vector2(64, 79), Vector2(52, 89), Vector2(43, 87), Vector2(34, 80)], HERO_LINEN)
	fpoly([Vector2(47, 82), Vector2(55, 82), Vector2(62, 96), Vector2(49, 96), Vector2(51, 90)], HERO_LINEN.darkened(0.14))
	ln(Vector2(38, 79), Vector2(46, 84), HERO_STITCH, 2)
	ln(Vector2(55, 90), Vector2(58, 95), HERO_STITCH, 2)
	fell(55, 83, 3.2, 3.2, Color("#874e36"))
	fell(54.5, 82.5, 2, 2, Color("#f0b858"))
	outline()
	return tex()
