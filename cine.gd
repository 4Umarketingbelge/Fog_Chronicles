extends RefCounted
# Пиксельные ролики: достижения, первые события, начало и конец боя.
# Каждая сценка — функция s_<kind>(n, c, a, p, W, H): n — узел, куда рисуем (координаты 0..W, 0..H),
# c — данные ролика, a — секунды с начала, p — доля 0..1.

var m  # main.gd

const NIGHT := Color("#1a1830")
const GOLD := Color("#ffd94a")
const GILT := Color("#e7bd77")
const FRAME_INK := Color("#241d2a")
const FRAME_PAPER := Color("#f4e7ce")


func _init(main) -> void:
	m = main


func draw(n: Node2D, c: Dictionary, W: float, H: float) -> void:
	var a: float = (m.t - float(c["t0"])) * float(c.get("speed", 1.0))
	var p := clampf(a / float(c["dur"]), 0.0, 1.0)
	base = Transform2D.IDENTITY
	if c.get("mode", "") == "anime":
		ach_anime(n, c, a, W, H)
		return
	var fn: String = "s_" + String(c["kind"])
	if has_method(fn):
		call(fn, n, c, a, p, W, H)
	else:
		s_t_star(n, c, a, p, W, H)


# ---------- помощники ----------
func ez(x: float) -> float:
	x = clampf(x, 0.0, 1.0)
	return 1.0 - pow(1.0 - x, 3.0)


func pop(x: float) -> float:
	# 0 → чуть больше 1 → 1
	x = clampf(x, 0.0, 1.0)
	return 1.0 + 2.2 * pow(x - 1.0, 3.0) + 1.2 * pow(x - 1.0, 2.0)


func seg(a: float, a0: float, a1: float) -> float:
	return clampf((a - a0) / maxf(0.001, a1 - a0), 0.0, 1.0)


func rnd(i: int, s: int) -> float:
	var h := int(i * 374761393 + s * 668265263) & 0x7fffffff
	h = (h ^ (h >> 13)) * 1274126177 & 0x7fffffff
	return float(h % 10000) / 10000.0


func sky(n: Node2D, W: float, H: float, top: Color, bot: Color, bands := 10) -> void:
	for i in bands:
		var y0 := floorf(H * i / bands)
		var y1 := floorf(H * (i + 1) / bands)
		n.draw_rect(Rect2(0, y0, W, y1 - y0 + 1), top.lerp(bot, float(i) / (bands - 1)))


func tiles(n: Node2D, key: String, x0: float, y0: float, W: float, rows: int, sc := 1.0, scroll := 0.0) -> void:
	var tw := 16.0 * sc
	var off := fposmod(scroll, tw)
	var cols := int(W / tw) + 2
	for j in rows:
		for i in cols:
			var k := key.replace("%h", str((i + j * 3 + int(scroll / tw)) % 4))
			n.draw_texture_rect(m.tx(k), Rect2(x0 + i * tw - off, y0 + j * tw, tw, tw), false)


func shadow(n: Node2D, c: Vector2, rx: float, ry: float, al := 0.3) -> void:
	xf(n, c, 0.0, Vector2(1.0, ry / rx))
	n.draw_circle(Vector2.ZERO, rx, Color(0, 0, 0, al))
	xr(n)


func hero(n: Node2D, pos: Vector2, sc := 2.0, dir := "down", fr := 0, mod := Color.WHITE) -> void:
	var tx: Texture2D = m.equipped_hero(dir, m.wardrobe.worn_sets(m.equip))
	var feet := pos + Vector2(8, 19) * sc
	shadow(n, feet, 5 * sc, 1.2 * sc, 0.18 * mod.a)
	var frame: Rect2 = m.ground_frame(tx, feet, Vector2.ONE * 22.0 * sc)
	if fr > 0:
		frame.position.y += 0.3 * sc
		frame.size.y -= 0.3 * sc
	if dir == "left":
		frame.position.x += frame.size.x
		frame.size.x = -frame.size.x
	n.draw_texture_rect(tx, frame, false, mod)


func mon(n: Node2D, e: Dictionary, ctr: Vector2, size: float, mod := Color.WHITE, flip := false) -> void:
	var tx: Texture2D = m.mon_tex(e)
	var sz := Vector2(size, size)
	var r := Rect2(ctr - sz / 2.0, sz)
	if flip:
		r = Rect2(Vector2(ctr.x + size / 2.0, ctr.y - size / 2.0), Vector2(-size, size))
	n.draw_texture_rect(tx, r, false, mod)


func icon(n: Node2D, id: String, ctr: Vector2, sc := 1.0, mod := Color.WHITE) -> void:
	# id предмета из D.ITEMS, иначе — вид иконки из art.icon (sword, helm, gem…)
	var tx: Texture2D = m.item_icon(id) if m.D.ITEMS.has(id) else m.icon_tex(id, Color("#e8c040") if id == "gem" else Color("#c8d4e0"))
	if tx == null:
		return
	var s := Vector2(14, 14) * sc
	n.draw_texture_rect(tx, Rect2(ctr - s / 2.0, s), false, mod)


func tex(n: Node2D, tx: Texture2D, ctr: Vector2, sc := 1.0, mod := Color.WHITE) -> void:
	var s := Vector2(tx.get_width(), tx.get_height()) * sc
	n.draw_texture_rect(tx, Rect2(ctr - s / 2.0, s), false, mod)


func txt(n: Node2D, pos: Vector2, s: String, size: int, col: Color, w := -1.0, align := HORIZONTAL_ALIGNMENT_CENTER, outline := 3) -> void:
	if outline > 0:
		n.draw_string_outline(m.font, pos, s, align, w, size, outline, Color(m.INK, col.a))
	n.draw_string(m.font, pos, s, align, w, size, col)


func ctext(n: Node2D, W: float, y: float, s: String, size: int, col: Color, sc := 1.0) -> void:
	if sc != 1.0:
		xf(n, Vector2(W / 2.0, y), 0.0, Vector2(sc, sc))
		txt(n, Vector2(-W / 2.0, 0), s, size, col, W)
		xr(n)
	else:
		txt(n, Vector2(0, y), s, size, col, W)


func burst(n: Node2D, ctr: Vector2, a: float, a0: float, cnt: int, col: Color, spd := 60.0, grav := 40.0, life := 0.9, sz := 2.0, seed := 1) -> void:
	var k := a - a0
	if k < 0.0 or k > life * 1.6:
		return
	for i in cnt:
		var lf := life * (0.6 + rnd(i, seed) * 0.8)
		if k > lf:
			continue
		var ang := rnd(i, seed + 7) * TAU
		var v := spd * (0.4 + rnd(i, seed + 3) * 0.8)
		var pos := ctr + Vector2(cos(ang), sin(ang)) * v * k + Vector2(0, grav * k * k)
		var al := 1.0 - k / lf
		var s := maxf(1.0, sz * (0.6 + rnd(i, seed + 5)))
		n.draw_rect(Rect2(pos.round(), Vector2(s, s)), Color(col, al))


func rise(n: Node2D, W: float, H: float, a: float, cnt: int, col: Color, spd := 20.0, seed := 3, x0 := 0.0, x1 := -1.0) -> void:
	if x1 < 0.0:
		x1 = W
	for i in cnt:
		var ph := fposmod(a * spd / H + rnd(i, seed), 1.0)
		var x := x0 + rnd(i, seed + 1) * (x1 - x0) + sin(a * 2.0 + i) * 3.0
		var y := H - ph * (H + 6)
		var s := 1.0 + floorf(rnd(i, seed + 2) * 2.0)
		n.draw_rect(Rect2(Vector2(x, y).round(), Vector2(s, s)), Color(col, (1.0 - ph) * 0.9))


func star(n: Node2D, ctr: Vector2, r: float, col: Color, rot := 0.0) -> void:
	if r < 0.6:
		return
	var pts := PackedVector2Array()
	for i in 10:
		var rr := r if i % 2 == 0 else r * 0.45
		var ang := rot - PI / 2.0 + i * TAU / 10.0
		pts.append(ctr + Vector2(cos(ang), sin(ang)) * rr)
	n.draw_colored_polygon(pts, col)


func medal(n: Node2D, at: Vector2, size: float, accent: Color) -> void:
	n.draw_circle(at, size, FRAME_INK, true, -1.0, true)
	n.draw_circle(at, size - 0.8, accent.darkened(0.45), false, 0.8, true)
	n.draw_circle(at, size * 0.7, accent, false, 0.6, true)
	star(n, at, size * 0.58, accent)


func frame_ticks(n: Node2D, r: Rect2, col: Color) -> void:
	for offset in [Vector2.ZERO, Vector2(r.size.x, 0), r.size, Vector2(0, r.size.y)]:
		var corner: Vector2 = r.position + offset
		var side := Vector2(1 if offset.x == 0 else -1, 1 if offset.y == 0 else -1)
		n.draw_polyline(PackedVector2Array([corner + Vector2(0, 7 * side.y), corner, corner + Vector2(7 * side.x, 0)]), col, 0.8, true)


func painted_backdrop(n: Node2D, scene: String, W: float, H: float, a: float) -> void:
	var drift := Vector2(sin(a * 0.55) * 2.5, cos(a * 0.43) * 2.0)
	n.draw_texture_rect(m.painted.arena(scene), Rect2(Vector2(-3, -3) + drift, Vector2(W + 6, H + 6)), false)


func twinkle(n: Node2D, pos: Vector2, s: float, col: Color) -> void:
	n.draw_rect(Rect2(pos + Vector2(-s, 0), Vector2(s * 2 + 1, 1)), col)
	n.draw_rect(Rect2(pos + Vector2(0, -s), Vector2(1, s * 2 + 1)), col)


func sparkles(n: Node2D, ctr: Vector2, rad: float, a: float, cnt: int, col: Color, seed := 5) -> void:
	for i in cnt:
		var ph := fposmod(a * 1.3 + rnd(i, seed), 1.0)
		var ang := rnd(i, seed + 1) * TAU + a * 0.6
		var rr := rad * (0.4 + rnd(i, seed + 2) * 0.6)
		var al := sin(ph * PI)
		twinkle(n, ctr + Vector2(cos(ang), sin(ang)) * rr, 1.0 + floorf(al * 2.0), Color(col, al))


func rays(n: Node2D, ctr: Vector2, r: float, a: float, col: Color, cnt := 12, spin := 0.5) -> void:
	if r < 1.0 or col.a <= 0.001:
		return
	for i in cnt:
		var ang := a * spin + i * TAU / cnt
		var w := 0.11
		var pts := PackedVector2Array([ctr, ctr + Vector2(cos(ang - w), sin(ang - w)) * r, ctr + Vector2(cos(ang + w), sin(ang + w)) * r])
		n.draw_colored_polygon(pts, col)


func ring(n: Node2D, ctr: Vector2, r: float, col: Color, w := 1.0) -> void:
	n.draw_arc(ctr, r, 0.0, TAU, 32, col, w)


func bar(n: Node2D, r: Rect2, f: float, col: Color) -> void:
	n.draw_rect(r.grow(1), m.INK)
	n.draw_rect(r, Color("#3a3448"))
	n.draw_rect(Rect2(r.position, Vector2(r.size.x * clampf(f, 0, 1), r.size.y)), col)
	n.draw_rect(Rect2(r.position, Vector2(r.size.x * clampf(f, 0, 1), 1)), col.lightened(0.4))


func flash(n: Node2D, W: float, H: float, a: float, a0: float, col := Color.WHITE, len := 0.25) -> void:
	var k := seg(a, a0, a0 + len)
	if k > 0.0 and k < 1.0:
		n.draw_rect(Rect2(0, 0, W, H), Color(col, (1.0 - k) * 0.8))


func shake(a: float, a0: float, len: float, amp: float) -> Vector2:
	var k := a - a0
	if k < 0.0 or k > len:
		return Vector2.ZERO
	var f := (1.0 - k / len) * amp
	return Vector2(sin(a * 71.0) * f, cos(a * 53.0) * f).round()


func meadow(n: Node2D, W: float, H: float, gy: float, scroll := 0.0) -> void:
	sky(n, W, gy, Color("#7ec8f0"), Color("#d8f0f8"))
	for i in 3:
		var cx := fposmod(30.0 + i * 70.0 - scroll * 0.2, W + 60) - 30
		n.draw_circle(Vector2(cx, 14 + i * 5), 7, Color(1, 1, 1, 0.85))
		n.draw_circle(Vector2(cx + 8, 12 + i * 5), 9, Color(1, 1, 1, 0.85))
		n.draw_circle(Vector2(cx + 17, 15 + i * 5), 6, Color(1, 1, 1, 0.85))
	tiles(n, "tree:%h", 0, gy - 16, W, 1, 1.0, scroll * 0.5)
	tiles(n, "grass:%h", 0, gy, W, int((H - gy) / 16.0) + 1, 1.0, scroll)


func elem_col(e: Dictionary) -> Color:
	return Color(m.D.ELEM[e.get("el", "nature")][2])


func edata(c: Dictionary) -> Dictionary:
	if c.has("e"):
		return c["e"]
	var sp: String = c.get("sp", "slime")
	return {"sp": sp, "el": m.D.SPECIES[sp]["elems"][0], "shiny": false, "boss": false, "mini": m.D.SPECIES[sp].get("mini", false), "name": m.D.SPECIES[sp]["name"], "lvl": 1}


# =====================================================================
# РОЛИКИ ДОСТИЖЕНИЙ (ключевые)
func s_a_win(n: Node2D, c: Dictionary, a: float, p: float, W: float, H: float) -> void:
	var gy := H * 0.72
	meadow(n, W, H, gy)
	var e := edata(c)
	var ex := W * 0.7
	var dying := seg(a, 0.9, 1.6)
	if dying < 1.0:
		var hop := absf(sin(a * 6.0)) * 4.0 * (1.0 - seg(a, 0.6, 0.9))
		shadow(n, Vector2(ex, gy + 2), 16, 4)
		mon(n, e, Vector2(ex, gy - 20 - hop), 44.0 * (1.0 - dying * 0.6), Color(1, 1, 1, 1.0 - dying))
	burst(n, Vector2(ex, gy - 18), a, 0.9, 34, elem_col(e), 70.0, 50.0, 0.9, 2.5, 4)
	# герой бросается вперёд и бьёт
	var dash := ez(seg(a, 0.3, 0.7)) - ez(seg(a, 1.0, 1.4)) * 0.6
	var jump := sin(seg(a, 1.8, 2.4) * PI) * 14.0
	hero(n, Vector2(W * 0.18 + dash * W * 0.32, gy - 38 - jump), 2.0, "right" if a < 1.8 else "down", 1 if (a > 0.3 and a < 0.7) else 0)
	if a > 0.62 and a < 0.82:
		n.draw_line(Vector2(ex - 22, gy - 40), Vector2(ex + 14, gy - 4), Color.WHITE, 3.0)
	flash(n, W, H, a, 0.65, Color.WHITE, 0.2)
	if a > 1.6:
		for i in 14:
			var x := rnd(i, 9) * W
			var y := fposmod((a - 1.6) * (40 + rnd(i, 2) * 30) + rnd(i, 3) * 20, H + 10) - 10
			star(n, Vector2(x, y), 3.0, Color(GOLD, 0.9), a * 3.0 + i)
		ctext(n, W, 26, "ПОБЕДА!", 16, GOLD, pop(seg(a, 1.6, 2.0)))


func s_a_craft(n: Node2D, c: Dictionary, a: float, p: float, W: float, H: float) -> void:
	sky(n, W, H, Color("#3a2a24"), Color("#6a4a34"))
	for i in int(W / 16) + 1:
		n.draw_rect(Rect2(i * 16, H * 0.7, 15, H * 0.3), Color("#5a3e2a") if i % 2 == 0 else Color("#4e3624"))
	var bc := Vector2(W / 2.0, H * 0.62)
	tex(n, m.tx("wbench"), bc, 3.0)
	rise(n, W, H, a, 10, Color("#ffb040"), 18.0, 2)
	var made := a > 2.1
	# удары молота
	if not made:
		var ph := fposmod(a, 0.5) / 0.5
		var ang := -1.2 + (1.0 - absf(ph * 2.0 - 1.0)) * 1.3
		var piv := bc + Vector2(26, -26)
		var head := piv + Vector2(cos(PI + ang), sin(PI + ang)) * 20.0
		n.draw_line(piv, head, Color("#8a5a30"), 3.0)
		n.draw_rect(Rect2(head - Vector2(5, 4), Vector2(10, 8)), Color("#9aa4b4"))
		for k in 4:
			burst(n, bc + Vector2(0, -14), a, 0.5 * k + 0.25, 10, Color("#ffd060"), 50.0, 80.0, 0.4, 1.5, 11 + k)
	else:
		var k := seg(a, 2.1, 2.6)
		rays(n, bc + Vector2(0, -34), 70, a, Color(1, 0.9, 0.5, 0.18))
		icon(n, String(c.get("item", "potion")), bc + Vector2(0, -26 - ez(k) * 12), 2.0 * pop(k))
		sparkles(n, bc + Vector2(0, -38), 22, a, 10, Color("#fff6c0"))
	flash(n, W, H, a, 2.1, Color("#fff0c0"), 0.3)


func s_a_potion(n: Node2D, c: Dictionary, a: float, p: float, W: float, H: float) -> void:
	sky(n, W, H, Color("#203048"), Color("#406a70"))
	var hc := Vector2(W * 0.42, H * 0.3)
	hero(n, hc, 2.4)
	var up := ez(seg(a, 0.2, 0.9))
	var drink := seg(a, 1.0, 2.0)
	var fl := hc + Vector2(48, 50).lerp(Vector2(30, 14), up)
	if drink < 1.0:
		xf(n, fl, -drink * 1.6, Vector2.ONE)
		icon(n, String(c.get("item", "potion")), Vector2.ZERO, 2.0)
		xr(n)
	var heal := ez(seg(a, 1.4, 2.8))
	for i in 16:
		var ang := a * 3.0 + i * TAU / 16.0
		var rr := 26.0 * (1.0 - fposmod(a * 0.6 + i * 0.07, 1.0))
		var al := heal * (1.0 - seg(a, 3.2, 3.8))
		twinkle(n, hc + Vector2(19, 24) + Vector2(cos(ang), sin(ang) * 1.2) * rr, 1.0, Color(0.5, 1.0, 0.5, al))
	bar(n, Rect2(W * 0.2, H - 16, W * 0.6, 6), 0.18 + 0.82 * heal, Color("#4ad060"))
	txt(n, Vector2(W * 0.2, H - 19), "ОЗ", 7, Color.WHITE, -1, HORIZONTAL_ALIGNMENT_LEFT, 2)


func s_a_fish(n: Node2D, c: Dictionary, a: float, p: float, W: float, H: float) -> void:
	var gold: bool = c.get("gold", false)
	var wy := H * 0.55
	sky(n, W, wy, Color("#f0a070") if gold else Color("#80c8f0"), Color("#f8e0b0") if gold else Color("#e0f4f8"))
	tiles(n, "water:0:" + str(int(a * 4) % 4), 0, wy, W, 4)
	tiles(n, "grass:%h", 0, wy - 4, 40, 4)
	var hp := Vector2(10, wy - 40)
	hero(n, hp, 2.0, "right")
	var bob := Vector2(W * 0.66, wy + 8 + sin(a * 4.0) * 1.5)
	var bite := a > 1.4
	var pull := seg(a, 1.7, 2.6)
	if bite:
		bob.y += 4.0 * (1.0 - pull)
	var rod := hp + Vector2(30, 6)
	if pull < 1.0:
		n.draw_line(rod, bob, Color(1, 1, 1, 0.7), 1.0)
		n.draw_circle(bob, 2.5, Color("#f04040"))
	if bite and a < 1.8:
		txt(n, bob + Vector2(-10, -12), "!", 14, GOLD, 20)
		burst(n, bob, a, 1.4, 10, Color(1, 1, 1), 30.0, 60.0, 0.5, 1.5, 3)
	if pull > 0.0:
		var arc := bob.lerp(hp + Vector2(16, -6), pull) + Vector2(0, -sin(pull * PI) * 40.0)
		var fid := "goldfish" if gold else String(c.get("item", "carp"))
		if gold:
			rays(n, arc, 40, a, Color(1, 0.85, 0.3, 0.25))
		xf(n, arc, pull * TAU, Vector2.ONE)
		icon(n, fid, Vector2.ZERO, 2.0)
		xr(n)
		burst(n, bob, a, 1.7, 16, Color("#c0e8ff"), 50.0, 120.0, 0.6, 2.0, 8)
	if a > 2.8 and gold:
		sparkles(n, hp + Vector2(16, 0), 30, a, 14, GOLD)


func s_a_chest(n: Node2D, c: Dictionary, a: float, p: float, W: float, H: float) -> void:
	sky(n, W, H, Color("#1e1a2e"), Color("#3a2e4a"))
	var cc := Vector2(W / 2.0, H * 0.64) + shake(a, 0.3, 0.9, 2.0)
	var open := a > 1.25
	if open:
		rays(n, cc + Vector2(0, -8), 90, a, Color(1, 0.9, 0.4, 0.2), 14)
	tex(n, m.tx("chest:%d:1" % (1 if open else 0)), cc, 4.0)
	flash(n, W, H, a, 1.25, Color("#fff4c0"), 0.3)
	if open:
		var loot: Array = c.get("loot", ["gold", "gem", "potion"])
		for i in 3:
			var k := ez(seg(a, 1.3 + i * 0.15, 1.9 + i * 0.15))
			var tgt := cc + Vector2((i - 1) * 34, -50)
			var pos := cc.lerp(tgt, k) + Vector2(0, -sin(k * PI) * 16)
			var id: String = loot[i % loot.size()]
			if id == "gold":
				star(n, pos, 6 * k + 1, GOLD, a * 2.0)
				n.draw_circle(pos, 4 * k, Color("#ffcc30"))
			else:
				icon(n, id, pos, 1.6 * k)
		sparkles(n, cc + Vector2(0, -30), 40, a, 16, Color("#fff6c0"))


func s_a_pet(n: Node2D, c: Dictionary, a: float, p: float, W: float, H: float) -> void:
	var gy := H * 0.75
	meadow(n, W, H, gy)
	var e := edata(c)
	hero(n, Vector2(W * 0.2, gy - 38), 2.0, "right")
	var k := ez(seg(a, 0.3, 2.0))
	var hop := absf(sin(a * 8.0)) * 6.0 * (1.0 - seg(a, 1.8, 2.0))
	var mx := lerpf(W * 0.85, W * 0.48, k)
	shadow(n, Vector2(mx, gy + 2), 12, 3)
	mon(n, e, Vector2(mx, gy - 16 - hop), 36, Color.WHITE, true)
	if a > 2.0:
		var hk := seg(a, 2.0, 3.6)
		var hpos := Vector2(W * 0.36, gy - 50 - hk * 26)
		heart(n, hpos, 5.0 * pop(seg(a, 2.0, 2.3)), Color("#f04a6a", 1.0 - seg(a, 3.0, 3.6)))
		sparkles(n, Vector2(W * 0.36, gy - 30), 26, a, 10, Color("#ffc0d0"))


func heart(n: Node2D, ctr: Vector2, r: float, col: Color) -> void:
	if r < 0.6:
		return
	n.draw_circle(ctr + Vector2(-r * 0.5, 0), r * 0.6, col)
	n.draw_circle(ctr + Vector2(r * 0.5, 0), r * 0.6, col)
	n.draw_colored_polygon(PackedVector2Array([ctr + Vector2(-r * 1.08, r * 0.2), ctr + Vector2(r * 1.08, r * 0.2), ctr + Vector2(0, r * 1.3)]), col)


func s_a_spell(n: Node2D, c: Dictionary, a: float, p: float, W: float, H: float) -> void:
	var col := Color(c.get("col", "#8a6af0"))
	sky(n, W, H, NIGHT, col.darkened(0.6))
	var hc := Vector2(W / 2.0, H * 0.58)
	var k := ez(seg(a, 0.2, 1.0))
	xf(n, hc + Vector2(0, 14), a * 1.2, Vector2(1, 0.4))
	for i in 3:
		ring(n, Vector2.ZERO, (18 + i * 9) * k, Color(col, 0.8 - i * 0.2), 1.5)
	var pts := PackedVector2Array()
	for i in 6:
		pts.append(Vector2(cos(i * TAU / 6.0 * 2.0), sin(i * TAU / 6.0 * 2.0)) * 30 * k)
	pts.append(pts[0])
	n.draw_polyline(pts, Color(col.lightened(0.3), 0.8), 1.0)
	xr(n)
	hero(n, hc - Vector2(16, 34), 2.0, "up")
	for i in 8:
		var ang := a * 2.5 + i * TAU / 8.0
		var rr := 34.0 - seg(a, 1.0, 2.2) * 30.0
		n.draw_circle(hc + Vector2(cos(ang) * rr, sin(ang) * rr * 0.5 - 14), 2.5, col.lightened(0.4))
	if a > 2.2:
		flash(n, W, H, a, 2.2, col.lightened(0.6), 0.35)
		burst(n, hc + Vector2(0, -20), a, 2.2, 40, col.lightened(0.5), 90.0, 0.0, 1.0, 2.0, 6)
		n.draw_rect(Rect2(hc.x - 3, 0, 6, hc.y - 20), Color(col.lightened(0.7), 1.0 - seg(a, 2.2, 3.0)))


func s_a_harvest(n: Node2D, c: Dictionary, a: float, p: float, W: float, H: float) -> void:
	var gy := H * 0.55
	meadow(n, W, H, gy)
	for i in 5:
		var bx := W * 0.14 + i * W * 0.15
		n.draw_texture_rect(m.tx("soil"), Rect2(bx, gy + 10, 24, 24), false)
		var g := seg(a, 0.3 + i * 0.12, 1.6 + i * 0.12)
		var bc := Vector2(bx + 12, gy + 22)
		if g > 0.0:
			n.draw_line(bc, bc + Vector2(0, -14 * g), Color("#4ab040"), 2.0)
			n.draw_line(bc + Vector2(0, -8 * g), bc + Vector2(-5 * g, -12 * g), Color("#6ad050"), 2.0)
			n.draw_line(bc + Vector2(0, -10 * g), bc + Vector2(5 * g, -14 * g), Color("#6ad050"), 2.0)
		var pk := seg(a, 2.0 + i * 0.12, 2.6 + i * 0.12)
		if pk > 0.0:
			var pos := (bc + Vector2(0, -16)).lerp(Vector2(W * 0.85, H * 0.3), ez(pk)) + Vector2(0, -sin(pk * PI) * 20)
			icon(n, ["berry", "herb", "flax", "berry", "petal"][i], pos, 1.5 * (1.0 - pk * 0.3))
	if a > 1.8:
		sparkles(n, Vector2(W * 0.5, gy + 4), W * 0.4, a, 14, Color("#fff6a0"))
	icon(n, "basket", Vector2(W * 0.85, H * 0.32), 2.0 * pop(seg(a, 1.8, 2.1)))


func s_a_order(n: Node2D, c: Dictionary, a: float, p: float, W: float, H: float) -> void:
	sky(n, W, H, Color("#9ad0f0"), Color("#e8f4e0"))
	tiles(n, "grass:%h", 0, H * 0.7, W, 2)
	var bc := Vector2(W * 0.38, H * 0.48)
	tex(n, m.tx("board"), bc, 4.0)
	var k := seg(a, 0.8, 1.8)
	var note := bc + Vector2(0, -6) + Vector2(k * 60, -sin(k * PI) * 30 - k * 10)
	xf(n, note, k * 5.0, Vector2.ONE)
	n.draw_rect(Rect2(-7, -9, 14, 18), Color("#f4ecd8"))
	n.draw_rect(Rect2(-5, -6, 10, 1), Color("#8a7a6a"))
	n.draw_rect(Rect2(-5, -3, 8, 1), Color("#8a7a6a"))
	n.draw_rect(Rect2(-1, -9, 2, 2), Color("#c03030"))
	xr(n)
	if a > 1.8:
		for i in 12:
			var ck := seg(a, 1.8 + i * 0.08, 2.5 + i * 0.08)
			if ck <= 0.0:
				continue
			var pos := Vector2(W * 0.8 + (rnd(i, 4) - 0.5) * 30, -6 + ck * (H * 0.72 - rnd(i, 5) * 10))
			n.draw_circle(pos, 3, GOLD)
			n.draw_circle(pos + Vector2(-1, -1), 1, Color.WHITE)
		ctext(n, W, 16, "Заказ выполнен!", 10, GOLD, pop(seg(a, 1.8, 2.1)))


func s_a_buy(n: Node2D, c: Dictionary, a: float, p: float, W: float, H: float) -> void:
	sky(n, W, H, Color("#5a3a2a"), Color("#8a6040"))
	n.draw_rect(Rect2(0, H * 0.62, W, H * 0.38), Color("#6a4428"))
	n.draw_rect(Rect2(0, H * 0.62, W, 3), Color("#a07040"))
	for i in 4:
		icon(n, ["potion", "herb", "ether", "bomb"][i % 4], Vector2(W * 0.12 + i * 20, H * 0.25), 1.2)
	var bag := Vector2(W * 0.3, H * 0.7)
	icon(n, "bag", bag, 2.4)
	for i in 6:
		var ck := seg(a, 0.3 + i * 0.15, 0.8 + i * 0.15)
		if ck > 0.0 and ck < 1.0:
			var pos := Vector2(W * 0.3, -6).lerp(bag + Vector2(0, -8), ck)
			n.draw_circle(pos, 3, GOLD)
	var k := seg(a, 1.6, 2.3)
	if k > 0.0:
		var it: String = c.get("item", "potion")
		rays(n, Vector2(W * 0.68, H * 0.5), 50, a, Color(1, 0.9, 0.5, 0.18))
		icon(n, it, Vector2(W * 0.68, H * 0.5 - ez(k) * 6), 2.2 * pop(k))
		sparkles(n, Vector2(W * 0.68, H * 0.5), 22, a, 8, Color("#fff6c0"))


func s_a_home(n: Node2D, c: Dictionary, a: float, p: float, W: float, H: float) -> void:
	sky(n, W, H, Color("#80c0f0"), Color("#f0e8d0"))
	tiles(n, "grass:%h", 0, H * 0.74, W, 2)
	var htex: Texture2D = null
	for hh in m.houses:
		if hh["kind"] == "home":
			htex = hh["tex"]
			break
	var hc := Vector2(W / 2.0, H * 0.5)
	if htex:
		tex(n, htex, hc, 1.2)
	for k in 3:
		burst(n, hc + Vector2(-20 + k * 20, 0), a, 0.4 + k * 0.5, 10, Color("#ffd060"), 40.0, 60.0, 0.5, 1.5, 20 + k)
	if a > 1.9:
		ctext(n, W, 18, "Дом стал уютнее!", 10, GOLD, pop(seg(a, 1.9, 2.2)))
		sparkles(n, hc, 50, a, 16, Color("#fff6c0"))


func s_a_fire(n: Node2D, c: Dictionary, a: float, p: float, W: float, H: float) -> void:
	var dawn := seg(a, 1.2, 3.8)
	sky(n, W, H, NIGHT.lerp(Color("#3a3a6a"), dawn), Color("#2a2a40").lerp(Color("#f0a070"), dawn))
	var fog := 1.0 - dawn
	tiles(n, "grass:%h", 0, H * 0.76, W, 2)
	var bc := Vector2(W / 2.0, H * 0.66)
	var lit := a > 0.9
	tex(n, m.tx("beacon:%d" % (1 if lit else 0)), bc, 3.0)
	if lit:
		var fl := 1.0 + sin(a * 14.0) * 0.08
		n.draw_circle(bc + Vector2(0, -14), 30 * fl, Color(1, 0.6, 0.2, 0.15))
		n.draw_circle(bc + Vector2(0, -14), 18 * fl, Color(1, 0.7, 0.3, 0.2))
		rise(n, W, H * 0.8, a, 16, Color("#ffb040"), 30.0, 6, W * 0.4, W * 0.6)
	flash(n, W, H, a, 0.9, Color("#ffc060"), 0.4)
	for i in 4:
		var fx := fposmod(i * 70.0 + a * (8 + i * 3) * (1.0 + dawn * 4.0), W + 120) - 60
		n.draw_rect(Rect2(fx, H * 0.5 + i * 9, 90, 7), Color(0.85, 0.85, 0.95, 0.35 * fog))


func s_a_dawn(n: Node2D, c: Dictionary, a: float, p: float, W: float, H: float) -> void:
	var k := seg(a, 0.0, 4.0)
	sky(n, W, H, NIGHT.lerp(Color("#6ab0f0"), k), Color("#3a2a50").lerp(Color("#ffd8a0"), k))
	var sun := Vector2(W / 2.0, H * 0.75 - ez(k) * H * 0.4)
	rays(n, sun, 120, a, Color(1, 0.9, 0.5, 0.15 * k), 16, 0.2)
	n.draw_circle(sun, 14, Color("#ffe080"))
	n.draw_circle(sun, 10, Color("#fff4c0"))
	for i in 4:
		var hx := W * (0.12 + i * 0.25)
		n.draw_circle(Vector2(hx, H * 0.95), 34, Color("#3a5a3a").lerp(Color("#5a9a4a"), k))
		tex(n, m.tx("beacon:1"), Vector2(hx, H * 0.66), 1.5)
		n.draw_circle(Vector2(hx, H * 0.6), 8 + sin(a * 12 + i) * 1.0, Color(1, 0.6, 0.2, 0.3))
	for i in 5:
		var fx := fposmod(i * 64.0 + a * 30.0 * (1 + i % 2), W + 140) - 70
		n.draw_rect(Rect2(fx, H * 0.45 + i * 8, 100, 6), Color(0.9, 0.9, 1.0, 0.4 * (1.0 - k)))
	if a > 2.6:
		ctext(n, W, 20, "Рассвет над туманом", 11, Color.WHITE, pop(seg(a, 2.6, 3.0)))


func s_a_twopaths(n: Node2D, c: Dictionary, a: float, p: float, W: float, H: float) -> void:
	n.draw_rect(Rect2(0, 0, W / 2.0, H), Color("#5a2a2a"))
	n.draw_rect(Rect2(W / 2.0, 0, W / 2.0, H), Color("#2a4a2a"))
	var k := ez(seg(a, 0.2, 1.4))
	icon(n, "sword", Vector2(W * 0.25 + k * W * 0.2, H * 0.45), 2.4)
	tex(n, m.tx("wbench"), Vector2(W * 0.75 - k * W * 0.2, H * 0.48), 2.0)
	if a > 1.4:
		var sk := seg(a, 1.4, 1.8)
		rays(n, Vector2(W / 2.0, H * 0.45), 90, a, Color(1, 0.9, 0.5, 0.22))
		star(n, Vector2(W / 2.0, H * 0.45), 14 * pop(sk), GOLD, a)
		flash(n, W, H, a, 1.4)
		ctext(n, W, H - 10, "Меч и ремесло", 10, Color.WHITE)


func s_a_level(n: Node2D, c: Dictionary, a: float, p: float, W: float, H: float) -> void:
	sky(n, W, H, Color("#2a2050"), Color("#5a4a90"))
	var hc := Vector2(W / 2.0 - 16, H * 0.42)
	var k := seg(a, 0.2, 1.2)
	n.draw_rect(Rect2(W / 2.0 - 14, 0, 28, H), Color(1, 0.95, 0.6, 0.25 * k))
	n.draw_rect(Rect2(W / 2.0 - 7, 0, 14, H), Color(1, 1, 0.8, 0.3 * k))
	rise(n, W, H, a, 18, Color("#fff6a0"), 50.0, 4, W * 0.35, W * 0.65)
	hero(n, hc - Vector2(0, ez(k) * 6), 2.0)
	for i in 3:
		var ay := fposmod(a * 40.0 + i * 20.0, 60.0)
		var ax := W * 0.25 + i * W * 0.25
		n.draw_colored_polygon(PackedVector2Array([Vector2(ax, H - ay - 10), Vector2(ax - 6, H - ay), Vector2(ax + 6, H - ay)]), Color("#7af07a", 1.0 - ay / 60.0))
	if a > 1.2:
		ctext(n, W, 22, "УРОВЕНЬ %d" % int(c.get("lvl", m.lvl)), 14, GOLD, pop(seg(a, 1.2, 1.6)))


func s_a_shiny(n: Node2D, c: Dictionary, a: float, p: float, W: float, H: float) -> void:
	sky(n, W, H, Color("#2a2a4a"), Color("#6a5a9a"))
	var e := edata(c)
	e = e.duplicate()
	e["shiny"] = true
	rays(n, Vector2(W / 2.0, H / 2.0), 120, a, Color(1, 1, 0.7, 0.12), 16)
	mon(n, e, Vector2(W / 2.0, H / 2.0 + sin(a * 3.0) * 3), 64)
	for i in 6:
		var ang := a * 1.5 + i * TAU / 6.0
		star(n, Vector2(W / 2.0, H / 2.0) + Vector2(cos(ang) * 44, sin(ang) * 30), 4.0, GOLD, a * 4.0)
	sparkles(n, Vector2(W / 2.0, H / 2.0), 40, a, 20, Color.WHITE)


func s_a_faint(n: Node2D, c: Dictionary, a: float, p: float, W: float, H: float) -> void:
	sky(n, W, H, Color("#1a1428"), Color("#3a2a40"))
	var dark := seg(a, 0.0, 1.0)
	var hc := Vector2(W / 2.0, H * 0.62)
	xf(n, hc, PI / 2.0 * ez(seg(a, 0.2, 0.9)), Vector2(2, 2))
	n.draw_texture_rect(m.painted.hero("down"), Rect2(-11, -20, 22, 22), false)
	xr(n)
	for i in 4:
		var ang := a * 3.0 + i * TAU / 4.0
		star(n, hc + Vector2(-26, -10) + Vector2(cos(ang) * 10, sin(ang) * 4), 3, GOLD, a)
	if a > 1.6:
		for i in 3:
			var zk := fposmod(a * 0.8 + i * 0.33, 1.0)
			txt(n, hc + Vector2(14 + zk * 16, -14 - zk * 26), "z", 8 + i * 2, Color(1, 1, 1, 1.0 - zk), -1, HORIZONTAL_ALIGNMENT_LEFT, 2)
	n.draw_rect(Rect2(0, 0, W, H), Color(0, 0, 0, 0.25 * dark))


func s_a_rage(n: Node2D, c: Dictionary, a: float, p: float, W: float, H: float) -> void:
	var o := shake(a, 0.4, 2.6, 2.5)
	sky(n, W, H, Color("#3a0a0a"), Color("#8a2a1a"))
	var hc := Vector2(W / 2.0 - 16, H * 0.36) + o
	for i in 24:
		var ph := fposmod(a * 2.0 + rnd(i, 3), 1.0)
		var x := hc.x + 16 + (rnd(i, 4) - 0.5) * 40
		var y := hc.y + 44 - ph * 60
		n.draw_rect(Rect2(x, y, 3, 4), Color("#ff6020").lerp(Color("#ffe060"), ph) * Color(1, 1, 1, 1.0 - ph))
	hero(n, hc, 2.0, "down", 0, Color(1, 0.8, 0.8))
	if a > 1.0:
		ctext(n, W, 22, "ЯРОСТЬ!", 16, Color("#ff7040"), pop(seg(a, 1.0, 1.3)))
	flash(n, W, H, a, 1.0, Color("#ff8040"), 0.3)


func s_a_combo(n: Node2D, c: Dictionary, a: float, p: float, W: float, H: float) -> void:
	sky(n, W, H, Color("#1a2040"), Color("#2a4a70"))
	for i in 3:
		var k := seg(a, 0.3 + i * 0.35, 0.5 + i * 0.35)
		if k > 0.0:
			var ang: float = [-0.7, 0.7, 0.0][i]
			var ctr := Vector2(W / 2.0, H / 2.0)
			var d := Vector2(cos(ang), sin(ang)) * 70
			n.draw_line(ctr - d * k, ctr + d * k, Color(1, 1, 1, 1.0 - seg(a, 1.6, 2.4)), 3.0)
			burst(n, ctr, a, 0.3 + i * 0.35, 12, Color("#a0e0ff"), 60.0, 0.0, 0.5, 2.0, 30 + i)
	if a > 1.4:
		ctext(n, W, H * 0.8, "СВЯЗКА!", 16, Color("#a0e0ff"), pop(seg(a, 1.4, 1.7)))


func s_a_donate(n: Node2D, c: Dictionary, a: float, p: float, W: float, H: float) -> void:
	sky(n, W, H, Color("#80c0f0"), Color("#f0e8d0"))
	tiles(n, "grass:%h", 0, H * 0.74, W, 2)
	var box := Vector2(W / 2.0, H * 0.68)
	tex(n, m.tx("chest:0:1"), box, 2.5)
	for i in 8:
		var ck := seg(a, 0.2 + i * 0.15, 0.7 + i * 0.15)
		if ck > 0.0 and ck < 1.0:
			n.draw_circle(Vector2(W * 0.2, H * 0.2).lerp(box + Vector2(0, -10), ck) + Vector2(0, -sin(ck * PI) * 20), 3, GOLD)
	if a > 1.6:
		var hk := seg(a, 1.6, 3.6)
		heart(n, box + Vector2(0, -30 - hk * 20), 6 * pop(seg(a, 1.6, 1.9)), Color("#f04a6a", 1.0 - seg(a, 3.0, 3.6)))
		sparkles(n, box + Vector2(0, -20), 30, a, 10, Color("#ffd0e0"))


func s_a_legend(n: Node2D, c: Dictionary, a: float, p: float, W: float, H: float) -> void:
	sky(n, W, H, Color("#2a1a0a"), Color("#6a3a10"))
	var ctr := Vector2(W / 2.0, H / 2.0)
	var k := seg(a, 0.2, 1.6)
	rays(n, ctr, 130, a, Color(1, 0.6, 0.2, 0.25 * k), 18, 0.4)
	ring(n, ctr, 30 + sin(a * 4) * 2, Color(1, 0.7, 0.3, 0.6 * k), 2.0)
	icon(n, String(c.get("item", "sword")), ctr, 3.0 * pop(seg(a, 0.8, 1.3)), Color(1, 1, 1, k))
	sparkles(n, ctr, 44, a, 20, Color("#ffd080"))
	flash(n, W, H, a, 0.8, Color("#ffb040"), 0.4)


func s_a_set(n: Node2D, c: Dictionary, a: float, p: float, W: float, H: float) -> void:
	sky(n, W, H, Color("#1a2a3a"), Color("#3a5a7a"))
	var ctr := Vector2(W / 2.0, H / 2.0)
	var ids: Array = c.get("items", ["helm", "armor", "boots", "ring", "sword"])
	var k := ez(seg(a, 0.4, 2.0))
	for i in ids.size():
		var ang := a * (1.6 - k) + i * TAU / ids.size()
		var rr := 50.0 * (1.0 - k) + 26.0
		icon(n, String(ids[i]), ctr + Vector2(cos(ang) * rr, sin(ang) * rr * 0.7), 1.6)
	if a > 2.0:
		ring(n, ctr, 26 * pop(seg(a, 2.0, 2.3)), Color(GOLD, 0.8), 2.0)
		flash(n, W, H, a, 2.0)
		sparkles(n, ctr, 40, a, 16, GOLD)


func s_a_schools(n: Node2D, c: Dictionary, a: float, p: float, W: float, H: float) -> void:
	sky(n, W, H, NIGHT, Color("#3a2a6a"))
	var k := ez(seg(a, 0.2, 1.4))
	for j in 2:
		var col := Color("#e8622c") if j == 0 else Color("#4a9ae8")
		var ctr := Vector2(W * (0.3 + 0.4 * j) + (W * 0.1 * (1 - 2 * j)) * seg(a, 1.6, 2.4), H / 2.0)
		xf(n, ctr, a * (1.5 if j == 0 else -1.5), Vector2.ONE)
		for i in 2:
			ring(n, Vector2.ZERO, (14 + i * 10) * k, Color(col, 0.8), 1.5)
		xr(n)
		n.draw_circle(ctr, 5 * k, col.lightened(0.4))
	if a > 2.4:
		flash(n, W, H, a, 2.4, Color("#e0d0ff"))
		burst(n, Vector2(W / 2.0, H / 2.0), a, 2.4, 30, Color("#e0d0ff"), 80.0, 0.0, 0.9, 2.0, 12)


func s_a_walk(n: Node2D, c: Dictionary, a: float, p: float, W: float, H: float) -> void:
	var gy := H * 0.72
	meadow(n, W, H, gy, a * 40.0)
	hero(n, Vector2(W / 2.0 - 16, gy - 38), 2.0, "right", 1 + int(a * 6.0) % 2)
	for i in 3:
		var dk := fposmod(a * 2.0 + i * 0.33, 1.0)
		n.draw_circle(Vector2(W / 2.0 - 12 - dk * 30, gy + 1 - dk * 6), 2 + dk * 3, Color(0.9, 0.85, 0.7, 0.6 * (1.0 - dk)))
	txt(n, Vector2(0, 20), "%d шагов" % int(c.get("n", 1000) * minf(1.0, a / 2.5)), 10, Color.WHITE, W)


func s_a_gold(n: Node2D, c: Dictionary, a: float, p: float, W: float, H: float) -> void:
	sky(n, W, H, Color("#3a2a10"), Color("#7a5a20"))
	var base := Vector2(W / 2.0, H * 0.86)
	var k := seg(a, 0.2, 3.0)
	var rows := int(1 + k * 5)
	for r in rows:
		for i in 6 - r:
			n.draw_circle(base + Vector2((i - (5 - r) / 2.0) * 9, -r * 6), 4.5, GOLD.darkened(0.1 * (r % 2)))
			n.draw_circle(base + Vector2((i - (5 - r) / 2.0) * 9 - 1, -r * 6 - 1), 1.5, Color("#fff4b0"))
	for i in 16:
		var y := fposmod(a * 90.0 + rnd(i, 3) * H, H)
		n.draw_circle(Vector2(W * 0.2 + rnd(i, 4) * W * 0.6, y), 3, GOLD)
	sparkles(n, base + Vector2(0, -20), 30, a, 10, Color.WHITE)


func s_a_rank(n: Node2D, c: Dictionary, a: float, p: float, W: float, H: float) -> void:
	sky(n, W, H, Color("#2a1e16"), Color("#6a4a30"))
	var ctr := Vector2(W / 2.0, H * 0.45)
	tex(n, m.tx("wbench"), Vector2(W / 2.0, H * 0.78), 2.0)
	var k := seg(a, 0.6, 1.2)
	rays(n, ctr, 80, a, Color(1, 0.85, 0.4, 0.2 * k))
	n.draw_circle(ctr, 16 * pop(k), Color("#c8902a"))
	n.draw_circle(ctr, 12 * pop(k), GOLD)
	star(n, ctr, 8 * pop(k), Color("#fff4c0"), a)
	if a > 1.4:
		ctext(n, W, 18, String(c.get("rank", "Мастер")), 11, GOLD, pop(seg(a, 1.4, 1.7)))


func s_a_quest(n: Node2D, c: Dictionary, a: float, p: float, W: float, H: float) -> void:
	sky(n, W, H, Color("#3a3050"), Color("#6a5a7a"))
	var k := ez(seg(a, 0.2, 1.2))
	var r := Rect2(W * 0.2, H * 0.5 - 30 * k, W * 0.6, 60 * k)
	n.draw_rect(r, Color("#f4ecd8"))
	n.draw_rect(Rect2(r.position.x - 4, r.position.y - 3, r.size.x + 8, 6), Color("#c8a070"))
	n.draw_rect(Rect2(r.position.x - 4, r.end.y - 3, r.size.x + 8, 6), Color("#c8a070"))
	if k >= 1.0:
		for i in 3:
			n.draw_rect(Rect2(r.position.x + 10, r.position.y + 12 + i * 10, r.size.x * 0.5, 2), Color("#8a7a6a"))
		var ck := seg(a, 1.4, 1.9)
		var cc := Vector2(r.end.x - 26, r.position.y + 30)
		n.draw_line(cc + Vector2(-8, 0), cc + Vector2(-8, 0).lerp(cc + Vector2(-2, 7), minf(1.0, ck * 2.0)), Color("#3aa040"), 3.0)
		if ck > 0.5:
			n.draw_line(cc + Vector2(-2, 7), (cc + Vector2(-2, 7)).lerp(cc + Vector2(10, -10), (ck - 0.5) * 2.0), Color("#3aa040"), 3.0)
		if a > 1.9:
			sparkles(n, cc, 20, a, 8, GOLD)


# =====================================================================
# ШАБЛОНЫ (маленькие ролики в углу)
func s_t_star(n: Node2D, c: Dictionary, a: float, p: float, W: float, H: float) -> void:
	sky(n, W, H, Color("#2a2050"), Color("#4a3a80"))
	var ctr := Vector2(W / 2.0, H / 2.0)
	rays(n, ctr, 70, a, Color(1, 0.9, 0.5, 0.18))
	star(n, ctr, 16 * pop(seg(a, 0.1, 0.5)), GOLD, sin(a * 2.0) * 0.2)
	if c.has("item"):
		icon(n, String(c["item"]), ctr + Vector2(0, 2), 1.0)
	sparkles(n, ctr, 26, a, 10, Color.WHITE)


func s_t_hunt(n: Node2D, c: Dictionary, a: float, p: float, W: float, H: float) -> void:
	sky(n, W, H, Color("#3a2a2a"), Color("#6a4a3a"))
	var e := edata(c)
	mon(n, e, Vector2(W * 0.35, H * 0.5 + sin(a * 5.0) * 1.5), 40)
	for i in 10:
		if a > 0.2 + i * 0.12:
			var x := W * 0.62 + (i % 5) * 5 + (i / 5) * 3
			var y := H * 0.36 + (i / 5) * 16
			n.draw_line(Vector2(x, y), Vector2(x, y + 12), Color.WHITE, 1.5)
			if i % 5 == 4:
				n.draw_line(Vector2(x - 22, y + 10), Vector2(x + 2, y + 2), Color("#ff6040"), 1.5)


func s_t_zone(n: Node2D, c: Dictionary, a: float, p: float, W: float, H: float) -> void:
	var z: String = c.get("zone", "")
	var scene: String = {"Беловежская пуща": "forest", "Ольманские болота": "lair",
		"Солигорские копи": "cave", "Нарочанский край": "ash", "Святая гора": "snow",
		"Браславские гряды": "ash", "Руины Крево": "ruins"}.get(z, "tower" if z.begins_with("Гольшанский замок") else "route")
	painted_backdrop(n, scene, W, H, a)
	hero(n, Vector2(W * 0.21 + W * 0.28 * ez(a / 2.0), H * 0.56), 1.0, "right", int(a * 6.0) % 2)


func s_t_bark(n: Node2D, c: Dictionary, a: float, p: float, W: float, H: float) -> void:
	sky(n, W, H, Color("#2a3040"), Color("#4a5a70"))
	var e := edata(c)
	mon(n, e, Vector2(W * 0.3, H * 0.6), 36)
	var k := pop(seg(a, 0.2, 0.5))
	var b := Rect2(W * 0.48, H * 0.18, W * 0.46 * k, 22 * k)
	n.draw_rect(b, Color.WHITE)
	n.draw_colored_polygon(PackedVector2Array([b.position + Vector2(4, b.size.y), b.position + Vector2(14, b.size.y), b.position + Vector2(-4, b.size.y + 8)]), Color.WHITE)
	if k >= 0.99:
		txt(n, b.position + Vector2(0, 15), "…" if int(a * 3.0) % 2 == 0 else "!?", 10, m.INK, b.size.x, HORIZONTAL_ALIGNMENT_CENTER, 0)


func s_t_set(n: Node2D, c: Dictionary, a: float, p: float, W: float, H: float) -> void:
	s_a_set(n, c, a, p, W, H)


func s_t_rep(n: Node2D, c: Dictionary, a: float, p: float, W: float, H: float) -> void:
	sky(n, W, H, Color("#80c0f0"), Color("#f0e8d0"))
	tiles(n, "grass:%h", 0, H * 0.7, W, 2)
	var htex: Texture2D = m.houses[0]["tex"] if m.houses.size() > 0 else null
	if htex:
		tex(n, htex, Vector2(W / 2.0, H * 0.55), 0.6)
	for i in 3:
		var hk := fposmod(a * 0.7 + i * 0.33, 1.0)
		heart(n, Vector2(W * 0.3 + i * W * 0.2, H * 0.4 - hk * 24), 3.5, Color("#f04a6a", 1.0 - hk))


func s_t_quest(n: Node2D, c: Dictionary, a: float, p: float, W: float, H: float) -> void:
	s_a_quest(n, c, a, p, W, H)


func s_t_level(n: Node2D, c: Dictionary, a: float, p: float, W: float, H: float) -> void:
	s_a_level(n, c, a, p, W, H)


# =====================================================================
func wrap_text(n: Node2D, pos: Vector2, s: String, w: float, size: int, col: Color, max_lines := 5) -> void:
	var words := s.split(" ")
	var line := ""
	var y := pos.y
	var lines := 0
	for wd in words:
		var tryl := (line + " " + wd).strip_edges()
		if m.font.get_string_size(tryl, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > w and line != "":
			n.draw_string(m.font, Vector2(pos.x, y), line, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)
			y += size + 2
			lines += 1
			line = wd
			if lines >= max_lines:
				return
		else:
			line = tryl
	if line != "":
		n.draw_string(m.font, Vector2(pos.x, y), line, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)


func boss_fx(n: Node2D, kind: String, col: Color, a: float, W: float, H: float, amt := 1.0) -> void:
	match kind:
		"fog":
			for i in 7:
				var fx := fposmod(i * 61.0 + a * (10 + i * 4), W + 140) - 70
				n.draw_rect(Rect2(fx, H * 0.2 + i * 18, 120, 10), Color(col, 0.16 * amt))
		"ember":
			rise(n, W, H, a, int(30 * amt), col, 45.0, 13)
		"crystal":
			for i in 10:
				var ph := fposmod(a * 0.5 + rnd(i, 2), 1.0)
				twinkle(n, Vector2(rnd(i, 3) * W, rnd(i, 4) * H), 1.0 + floorf(sin(ph * PI) * 2.0), Color(col, sin(ph * PI) * amt))
		"storm":
			if fposmod(a, 1.3) < 0.08:
				var x := rnd(int(a / 1.3), 8) * W
				var pts := PackedVector2Array([Vector2(x, 0)])
				for j in 6:
					pts.append(Vector2(x + (rnd(j, int(a / 1.3)) - 0.5) * 30, (j + 1) * H / 6.0))
				n.draw_polyline(pts, Color(col, amt), 2.0)
				n.draw_rect(Rect2(0, 0, W, H), Color(1, 1, 0.8, 0.15 * amt))


# БОЙ: начало (аниме)
func boss_pal(sp: String) -> Array:
	# [фон верх, фон низ, цвет частиц, тип частиц, звук-надпись]
	match sp:
		"boss":
			return ["#120a20", "#3a1a4a", "#b080e0", "fog", "ШШШ…"]
		"ashlord":
			return ["#1a0806", "#5a1a0a", "#ff8030", "ember", "РРРА!"]
		"cgolem":
			return ["#0a1420", "#1a3a50", "#7ad0f0", "crystal", "ДЗЫНЬ!"]
		"sguard":
			return ["#101020", "#2a2a50", "#f0f080", "storm", "БАБАХ!"]
	return ["#140c1a", "#3a1a2a", "#e06060", "ember", "ГРР!"]


func s_b_intro(n: Node2D, c: Dictionary, a: float, p: float, W: float, H: float) -> void:
	var e := edata(c)
	var big: bool = e.get("boss", false) or e.get("mini", false)
	if big:
		b_intro_boss(n, c, e, a, p, W, H)
		return
	var ec := elem_col(e)
	var hc: Color = m.hero_look().get("shirt", Color("#d84a3a"))
	# импакт-кадр в момент «VS»
	if imp(a, 0.5, 0.09):
		impact_bg(n, W, H, a)
		return
	painted_backdrop(n, m.battle_scene(), W, H, a)
	n.draw_rect(Rect2(0, 0, W, H), Color(FRAME_INK, 0.52))
	halftone(n, Rect2(0, 0, W, H), Color(GILT, 0.25), 7.0, a)
	focus_lines(n, Vector2(W / 2.0, H / 2.0), W, H, a, Color(0.1, 0.08, 0.15, 0.55), 70, 54.0)
	# верхняя врезка — герой
	var k1 := ez(seg(a, 0.05, 0.32))
	cutin(n, W, H, Vector2(W / 2.0 - (1.0 - k1) * W * 1.3, H * 0.3), 62.0, -0.14, hc, func(): cut_port(n, "det", Vector2(-W * 0.32, 0), 62.0, 1.9))
	# нижняя врезка — враг крупным планом
	var k2 := ez(seg(a, 0.18, 0.45))
	cutin(n, W, H, Vector2(W / 2.0 + (1.0 - k2) * W * 1.3, H * 0.7), 62.0, -0.14, ec.darkened(0.25), func(): cut_mon(n, e, Vector2(W * 0.22, 0), 62.0, 1.9))
	if e.get("shiny", false):
		sparkles(n, Vector2(W * 0.72, H * 0.7), 60, a, 22, GOLD)
	var vk := seg(a, 0.5, 0.7)
	if vk > 0.0:
		onoma(n, Vector2(W / 2.0, H / 2.0 + 8), "VS", 30, Color("#ffe040"), pop(vk), -0.15, shake(a, 0.5, 0.4, 2.0))
	# плашка имени
	var nk := ez(seg(a, 0.6, 0.85))
	slant_plate(n, Vector2(W - nk * 200.0, H - 26), 200.0, 18.0, Color(0.06, 0.04, 0.1, 0.92), ec)
	txt(n, Vector2(W - nk * 200.0 + 14, H - 13), "%s  ур. %d" % [e["name"], int(e.get("lvl", 1))], 10, Color.WHITE, 186, HORIZONTAL_ALIGNMENT_LEFT, 0)
	if e.get("shiny", false):
		onoma(n, Vector2(W * 0.78, 22), "✦ СИЯЮЩИЙ! ✦", 11, GOLD, pop(seg(a, 0.6, 0.9)), -0.1)
	if c.get("first", false):
		var lk := ez(seg(a, 1.1, 1.45))
		if lk > 0.0:
			var lore: String = m.D.SPECIES[e["sp"]].get("lore", "")
			var lr := Rect2(10 - (1.0 - lk) * 220, 8, 196, 52)
			xf(n, lr.position, -0.03, Vector2.ONE)
			n.draw_rect(Rect2(Vector2(3, 3), lr.size), Color(0, 0, 0, 0.5))
			n.draw_rect(Rect2(Vector2.ZERO, lr.size), Color("#fbf6e9"))
			n.draw_rect(Rect2(Vector2.ZERO, lr.size), m.INK, false, 2.0)
			n.draw_rect(Rect2(0, 0, lr.size.x, 13), ec.darkened(0.2))
			txt(n, Vector2(6, 10), "НОВОЕ СУЩЕСТВО!", 8, Color.WHITE, -1, HORIZONTAL_ALIGNMENT_LEFT, 0)
			wrap_text(n, Vector2(6, 23), lore, lr.size.x - 12, 7, m.INK, 4)
			xr(n)
	letterbox(n, W, H, 1.0)
	wipe_out(n, c, a, W, H)


func b_intro_boss(n: Node2D, c: Dictionary, e: Dictionary, a: float, p: float, W: float, H: float) -> void:
	var pal := boss_pal(String(e["sp"]))
	var col := Color(pal[2])
	if imp(a, 1.7, 0.1):
		impact_bg(n, W, H, a)
		mon(n, e, Vector2(W / 2.0, H * 0.5), 140, Color.BLACK)
		return
	var o := shake(a, 1.7, 1.0, 3.0)
	var zone: String = {"boss": "lair", "ashlord": "ruins", "cgolem": "cave", "sguard": "tower"}.get(e["sp"], "forest")
	var drift := Vector2(sin(a * 0.8) * 2.0, cos(a * 0.45))
	n.draw_texture_rect(m.painted.arena(zone), Rect2(Vector2(-4, -3) + drift, Vector2(W + 8, H + 6)), false)
	n.draw_rect(Rect2(0, 0, W, H), Color(Color(pal[0]), 0.34))
	halftone(n, Rect2(0, H * 0.55, W, H * 0.45), Color(col, 0.12), 6.0, a)
	boss_fx(n, String(pal[3]), col, a, W, H)
	var reveal := a > 1.7
	if reveal:
		focus_lines(n, Vector2(W / 2.0, H * 0.5), W, H, a, Color(col.lightened(0.5), 0.45), 80, 70.0)
	var k := ez(seg(a, 0.2, 1.7))
	var sz := lerpf(80.0, 140.0, k)
	var ctr := Vector2(W / 2.0, H * 0.52 + (1.0 - k) * 14) + o
	n.draw_circle(ctr, sz * 0.5, Color(col, 0.14 * k))
	# до вспышки — только силуэт с горящим контуром
	if not reveal:
		mon(n, e, ctr + Vector2(1, 0), sz, Color(col, 0.7 * k))
		mon(n, e, ctr, sz, Color(0.02, 0.0, 0.05, k))
	else:
		mon(n, e, ctr, sz)
		ring(n, ctr, (a - 1.7) * 320.0, Color(col.lightened(0.4), maxf(0.0, 1.0 - (a - 1.7) / 0.6)), 3.0)
	# врезка: испуганный герой
	var hk := ez(seg(a, 0.6, 0.95)) - ez(seg(a, 1.55, 1.7))
	if hk > 0.0:
		cutin(n, W, H, Vector2(W / 2.0 - (1.0 - hk) * W * 1.3, H * 0.2), 44.0, -0.1, Color("#202840"), func(): cut_port(n, "shock", Vector2(-W * 0.3, 0), 44.0, 1.6))
		onoma(n, Vector2(W * 0.68, H * 0.2), "!?", 18, Color.WHITE, pop(seg(a, 0.7, 0.9)), -0.15)
	var tk := seg(a, 1.85, 2.3)
	if tk > 0.0:
		onoma(n, Vector2(W * 0.24, H * 0.3), String(pal[4]), 18, col.lightened(0.4), pop(tk), -0.25, shake(a, 1.85, 0.6, 2.0))
		slant_plate(n, Vector2(W * 0.5 - 140 + (1.0 - ez(tk)) * W, H - 44), 280.0, 26.0, Color(0, 0, 0, 0.8), col)
		onoma(n, Vector2(W / 2.0, H - 25), String(e["name"]).to_upper(), 18, col.lightened(0.55), pop(tk), -0.05)
		txt(n, Vector2(0, 22), "— БОСС —" if e.get("boss", false) else "— СТРАЖ —", 9, Color(1, 1, 1, tk), W)
	letterbox(n, W, H, 1.0)
	wipe_out(n, c, a, W, H)


# БОЙ: конец (аниме)
func s_b_win(n: Node2D, c: Dictionary, a: float, p: float, W: float, H: float) -> void:
	var e := edata(c)
	var big: bool = e.get("boss", false) or e.get("mini", false)
	var ec := elem_col(e)
	var t_hit := 0.15
	var t_free := 0.95 if not big else 2.4
	# импакт-кадр удара: белое поле, чёрные силуэты, трещина
	if imp(a, t_hit, 0.12):
		impact_bg(n, W, H, a)
		mon(n, e, Vector2(W * 0.66, H * 0.5), 110 if big else 84, Color.BLACK)
		hero(n, Vector2(W * 0.2, H * 0.32), 3.0, "right", 1, Color.BLACK)
		n.draw_line(Vector2(W * 0.5, 0), Vector2(W * 0.82, H), m.INK, 4.0)
		return
	if big:
		var pal := boss_pal(String(e["sp"]))
		var lt := seg(a, t_free - 0.4, t_free + 1.2)
		sky(n, W, H, Color(pal[0]).lerp(Color("#f4ecd8"), lt), Color(pal[1]).lerp(Color("#f0d8a0"), lt))
		boss_fx(n, String(pal[3]), Color(pal[2]), a, W, H, 1.0 - lt)
	else:
		painted_backdrop(n, m.battle_scene(), W, H, a)
		n.draw_rect(Rect2(0, 0, W, H), Color(ec.darkened(0.66), 0.68))
		halftone(n, Rect2(0, 0, W, H), Color(ec, 0.35), 7.0, a)
	var ctr := Vector2(W * 0.66, H * 0.48)
	var dk := seg(a, t_hit + 0.1, t_free)
	focus_lines(n, ctr, W, H, a, Color(1, 1, 1, 0.5 * (1.0 - seg(a, t_free, t_free + 0.4))), 60, 50.0)
	if dk < 1.0:
		var o := shake(a, t_hit, t_free - t_hit, 3.0)
		var sz := (120.0 if big else 84.0)
		mon(n, e, ctr + o + Vector2(0, dk * 10), sz * (1.0 - dk * 0.2), Color(1, 1 - dk * 0.6, 1 - dk * 0.6, 1.0 - dk * dk))
		# трещины
		for i in 4:
			var ang := rnd(i, 3) * TAU
			n.draw_line(ctr + o, ctr + o + Vector2(cos(ang), sin(ang)) * sz * 0.4 * minf(1.0, dk * 3.0), Color(1, 1, 1, 1.0 - dk), 2.0)
	burst(n, ctr, a, t_free - 0.15, 60 if big else 40, ec.lightened(0.3), 130.0, 30.0, 1.1, 3.0, 17)
	if big:
		flash(n, W, H, a, t_free - 0.1, Color.WHITE, 0.5)
		if a > t_free:
			onoma(n, Vector2(W * 0.7, H * 0.3), "БА-БАХ!", 18, Color("#ffe040"), pop(seg(a, t_free, t_free + 0.3)), -0.2, shake(a, t_free, 0.5, 2.0))
	else:
		onoma(n, Vector2(W * 0.72, H * 0.24), "БАМ!", 20, Color("#ffe040"), pop(seg(a, t_hit + 0.1, t_hit + 0.35)), -0.2, shake(a, t_hit, 0.4, 2.0))
	# врезка победы: довольный герой
	var t_cut := t_free - 0.25 if not big else t_free + 0.3
	var kc := ez(seg(a, t_cut, t_cut + 0.3))
	if kc > 0.0:
		var hc: Color = m.hero_look().get("shirt", Color("#d84a3a"))
		cutin(n, W, H, Vector2(W / 2.0 - (1.0 - kc) * W * 1.3, H * 0.62), 56.0, -0.12, hc, func(): cut_port(n, "joy", Vector2(-W * 0.28, 0), 56.0, 1.8))
		sparkles(n, Vector2(W * 0.22, H * 0.6), 40, a, 12, Color.WHITE)
		var t1 := "ПОБЕДА!" if not big else "%s повержен%s!" % [e["name"], "а" if e.get("f", false) else ""]
		onoma(n, Vector2(W * 0.62, H * 0.58), t1, 22 if not big else 14, GOLD, pop(seg(a, t_cut + 0.1, t_cut + 0.35)), -0.12)
		var icons: Array = c.get("icons", [])
		for i in mini(icons.size(), 5):
			var ik := ez(seg(a, t_cut + 0.2 + i * 0.08, t_cut + 0.5 + i * 0.08))
			var ic: Texture2D = icons[i][0]
			n.draw_texture_rect(ic, Rect2(Vector2(W * 0.5 + i * 22, H * 0.76 + (1.0 - ik) * 30), Vector2(16, 16)), false, Color(1, 1, 1, ik))
		if int(c.get("xp", 0)) > 0:
			txt(n, Vector2(W * 0.48, H * 0.9 + 4), "+%d оп.  +%d мон." % [int(c["xp"]), int(c.get("gold", 0))], 9, Color.WHITE, W * 0.5, HORIZONTAL_ALIGNMENT_LEFT, 3)
	letterbox(n, W, H, 1.0)


func s_b_flee(n: Node2D, c: Dictionary, a: float, p: float, W: float, H: float) -> void:
	var e := edata(c)
	n.draw_rect(Rect2(0, 0, W, H), Color("#f4ecd8"))
	motion_lines(n, W, H, a, Color(0.1, 0.08, 0.15, 0.6), 34, 1.0)
	var mx := W * 0.82 + a * 14.0
	mon(n, e, Vector2(mx, H * 0.55 - absf(sin(a * 10.0)) * 6.0), 60)
	onoma(n, Vector2(mx - 6, H * 0.25), "💢" if false else "ГРР!", 12, Color("#e04030"), pop(seg(a, 0.2, 0.4)), 0.15, shake(a, 0.0, 2.0, 1.0))
	var hx := W * 0.3 - seg(a, 0.7, 1.4) * W * 0.5
	hero(n, Vector2(hx, H * 0.42), 3.0, "left", 1 + int(a * 12.0) % 2)
	for i in 5:
		var dk := fposmod(a * 3.0 + i * 0.2, 1.0)
		n.draw_circle(Vector2(hx + 40 + dk * 50, H * 0.72 - dk * 8), 3 + dk * 5, Color(0.6, 0.55, 0.5, 0.7 * (1.0 - dk)))
	var kc := ez(seg(a, 0.25, 0.5)) - ez(seg(a, 1.15, 1.4))
	if kc > 0.0:
		cutin(n, W, H, Vector2(W / 2.0 - (1.0 - kc) * W * 1.3, H * 0.18), 40.0, -0.1, Color("#3a4a80"), func(): cut_port(n, "shock", Vector2(-W * 0.3, 0), 40.0, 1.5))
	onoma(n, Vector2(W * 0.5, H * 0.9), "ВЖУХ!", 18, Color("#40a0ff"), pop(seg(a, 0.1, 0.35)), -0.15)
	letterbox(n, W, H, 1.0)


func s_b_lose(n: Node2D, c: Dictionary, a: float, p: float, W: float, H: float) -> void:
	var e := edata(c)
	var dk := seg(a, 0.0, 1.4)
	sky(n, W, H, Color("#2a0a10").lerp(Color.BLACK, dk), Color("#5a1a20").lerp(Color("#140808"), dk))
	halftone(n, Rect2(0, 0, W, H), Color(0, 0, 0, 0.5), 6.0, a)
	mon(n, e, Vector2(W * 0.64, H * 0.4 + sin(a * 2.0) * 2), 120 + dk * 20, Color(0.45 + 0.2 * (1 - dk), 0.15, 0.25, 1.0))
	# портрет героя гаснет, по нему трещина
	var pk := ez(seg(a, 0.2, 0.6))
	xf(n, Vector2(W * 0.24, H * 0.5), -0.08, Vector2(1.5, 1.5) * pk)
	var tx: Texture2D = m.portrait_tex("tired")
	n.draw_texture_rect(tx, Rect2(-48, -48, 96, 96), false, Color(0.6, 0.6, 0.7).lerp(Color(0.25, 0.25, 0.3), dk))
	var ck := seg(a, 0.9, 1.2)
	if ck > 0.0:
		var pts := PackedVector2Array([Vector2(-40, -44), Vector2(-14, -10), Vector2(-24, 6), Vector2(6, 26), Vector2(-4, 40), Vector2(30, 48)])
		var cnt := int(2 + ck * (pts.size() - 2))
		n.draw_polyline(pts.slice(0, cnt), Color.WHITE, 2.0)
	xr(n)
	onoma(n, Vector2(W * 0.3, H * 0.15), "…", 18, Color(1, 1, 1, seg(a, 0.6, 0.9)), 1.0, 0.0)
	n.draw_rect(Rect2(0, 0, W, H), Color(0, 0, 0, 0.45 * seg(a, 1.6, float(c["dur"]))))
	ctext(n, W, H - 16, "Герой теряет сознание…", 11, Color(1, 0.8, 0.8, seg(a, 0.8, 1.2)))
	letterbox(n, W, H, 1.0)


func s_b_tame(n: Node2D, c: Dictionary, a: float, p: float, W: float, H: float) -> void:
	var e := edata(c)
	n.draw_rect(Rect2(0, 0, W, H), Color("#ffe0ec"))
	halftone(n, Rect2(0, 0, W, H), Color("#ffb0c8"), 8.0, a)
	focus_lines(n, Vector2(W / 2.0, H / 2.0), W, H, a, Color(1, 1, 1, 0.8), 50, 60.0)
	var k := ez(seg(a, 0.2, 1.0))
	cutin(n, W, H, Vector2(W / 2.0 - (1.0 - k) * W * 1.3, H * 0.32), 56.0, -0.12, Color("#f07090"), func(): cut_port(n, "joy", Vector2(-W * 0.3, 0), 56.0, 1.8))
	var k2 := ez(seg(a, 0.45, 1.2))
	cutin(n, W, H, Vector2(W / 2.0 + (1.0 - k2) * W * 1.3, H * 0.68), 56.0, -0.12, Color("#c05080"), func(): cut_mon(n, e, Vector2(W * 0.25, 0), 56.0, 1.8))
	if a > 1.2:
		var hk := seg(a, 1.2, 2.4)
		for i in 5:
			heart(n, Vector2(W * (0.2 + i * 0.15), H * 0.5 - hk * 30 + sin(a * 4 + i) * 4), 6.0 * pop(seg(a, 1.2 + i * 0.06, 1.5 + i * 0.06)), Color("#f04a6a", 1.0 - seg(a, 2.2, 2.7)))
		onoma(n, Vector2(W / 2.0, H / 2.0), "ДРУЖБА!", 22, Color("#ff4a7a"), pop(seg(a, 1.2, 1.5)), -0.12)
		ctext(n, W, H - 10, "Новый питомец: %s" % m.D.SPECIES[e["sp"]]["name"], 10, Color.WHITE)
	letterbox(n, W, H, 1.0)


# =====================================================================
# АНИМЕ-ПРИЁМЫ
var base := Transform2D.IDENTITY


func xf(n: Node2D, pos: Vector2, rot: float, sc: Vector2) -> void:
	n.draw_set_transform_matrix(base * Transform2D(rot, sc, 0.0, pos))


func xr(n: Node2D) -> void:
	n.draw_set_transform_matrix(base)


func imp(a: float, a0: float, len := 0.1) -> bool:
	return a >= a0 and a < a0 + len


func impact_bg(n: Node2D, W: float, H: float, a: float) -> void:
	n.draw_rect(Rect2(0, 0, W, H), Color("#fbf6e9"))
	focus_lines(n, Vector2(W / 2.0, H / 2.0), W, H, a, m.INK, 90, 30.0)


func focus_lines(n: Node2D, ctr: Vector2, W: float, H: float, a: float, col: Color, cnt := 60, inner := 40.0, seed := 0) -> void:
	var fr := int(a * 12.0)
	var R := Vector2(W, H).length()
	for i in cnt:
		var ang := (i + rnd(i, fr + seed) * 0.8) * TAU / cnt
		var w := 0.006 + rnd(i, fr + seed + 9) * 0.02
		var r0 := inner * (0.8 + rnd(i, fr + seed + 4) * 0.9)
		var pts := PackedVector2Array([ctr + Vector2(cos(ang), sin(ang)) * r0,
			ctr + Vector2(cos(ang - w), sin(ang - w)) * R, ctr + Vector2(cos(ang + w), sin(ang + w)) * R])
		n.draw_colored_polygon(pts, col)


func motion_lines(n: Node2D, W: float, H: float, a: float, col: Color, cnt := 24, spd := 1.0) -> void:
	for i in cnt:
		var y := rnd(i, 5) * H
		var ln := 30.0 + rnd(i, 6) * 80.0
		var x := fposmod(rnd(i, 7) * W + a * 500.0 * spd * (0.6 + rnd(i, 8)), W + ln) - ln
		n.draw_rect(Rect2(x, y, ln, 1.0 + floorf(rnd(i, 9) * 2.0)), col)


func halftone(n: Node2D, rc: Rect2, col: Color, step := 6.0, a := 0.0) -> void:
	var cols := int(rc.size.x / step) + 1
	var rows := int(rc.size.y / step) + 1
	for j in rows:
		for i in cols:
			var f := float(i + j) / float(cols + rows)
			var r := step * 0.42 * (1.0 - f)
			if r < 0.6:
				continue
			var off := step * 0.5 if j % 2 == 1 else 0.0
			n.draw_circle(rc.position + Vector2(i * step + off, j * step), r, col)


func cutin(n: Node2D, W: float, H: float, ctr: Vector2, h: float, rot: float, bg: Color, content: Callable) -> void:
	xf(n, ctr, rot, Vector2.ONE)
	var L := W * 1.4
	n.draw_rect(Rect2(-L / 2.0 + 4, -h / 2.0 + 4, L, h), Color(0, 0, 0, 0.35))
	n.draw_rect(Rect2(-L / 2.0, -h / 2.0, L, h), bg)
	for i in 8:
		n.draw_rect(Rect2(-L / 2.0 + i * L / 8.0, -h / 2.0, L / 16.0, h), Color(1, 1, 1, 0.05))
	content.call()
	xf(n, ctr, rot, Vector2.ONE)
	n.draw_rect(Rect2(-L / 2.0, -h / 2.0 - 3, L, 3), Color.WHITE)
	n.draw_rect(Rect2(-L / 2.0, h / 2.0, L, 3), Color.WHITE)
	n.draw_rect(Rect2(-L / 2.0, -h / 2.0 - 5, L, 2), m.INK)
	n.draw_rect(Rect2(-L / 2.0, h / 2.0 + 3, L, 2), m.INK)
	xr(n)


# портрет героя внутри врезки (координаты — в системе врезки), обрезан по высоте полосы
func cut_port(n: Node2D, expr: String, pos: Vector2, h: float, sc: float) -> void:
	var tx: Texture2D = m.portrait_tex(expr)
	var src_h := minf(96.0, h / sc)
	var sy := clampf(43.0 - src_h / 2.0, 0.0, 96.0 - src_h)
	var density := tx.get_width() / 96.0
	var source := Rect2(0, sy * density, tx.get_width(), src_h * density)
	n.draw_texture_rect_region(tx, Rect2(pos.x - 48.0 * sc, -h / 2.0, 96.0 * sc, src_h * sc), source)


# крупный план врага (верхняя часть спрайта, глаза)
func cut_mon(n: Node2D, e: Dictionary, pos: Vector2, h: float, sc: float) -> void:
	var size := 96 if e.get("boss", false) else (80 if e.get("mini", false) else 64)
	var tx: Texture2D = m.mon_tex(e)
	var density := float(tx.get_width()) / size
	var dw := size * sc
	var src_h := minf(float(size), h / sc)
	var sy := clampf(size * 0.42 - src_h / 2.0, 0.0, size - src_h)
	var source := Rect2(0, sy * density, tx.get_width(), src_h * density)
	n.draw_texture_rect_region(tx, Rect2(pos.x - dw / 2.0, -h / 2.0, dw, src_h * sc), source)


func onoma(n: Node2D, pos: Vector2, s: String, size: int, col: Color, sc := 1.0, rot := -0.15, o := Vector2.ZERO) -> void:
	if sc <= 0.01:
		return
	xf(n, pos + o, rot, Vector2(sc, sc))
	var w := 400.0
	n.draw_string_outline(m.font, Vector2(-w / 2.0 + 2, size * 0.35 + 2), s, HORIZONTAL_ALIGNMENT_CENTER, w, size, 8, Color(0, 0, 0, col.a * 0.6))
	n.draw_string_outline(m.font, Vector2(-w / 2.0, size * 0.35), s, HORIZONTAL_ALIGNMENT_CENTER, w, size, 8, Color(m.INK, col.a))
	n.draw_string_outline(m.font, Vector2(-w / 2.0, size * 0.35), s, HORIZONTAL_ALIGNMENT_CENTER, w, size, 4, Color(1, 1, 1, col.a))
	n.draw_string(m.font, Vector2(-w / 2.0, size * 0.35), s, HORIZONTAL_ALIGNMENT_CENTER, w, size, col)
	xr(n)


func slant_plate(n: Node2D, pos: Vector2, w: float, h: float, bg: Color, accent: Color) -> void:
	var sk := h * 0.5
	n.draw_colored_polygon(PackedVector2Array([pos + Vector2(sk, 0), pos + Vector2(w + sk, 0), pos + Vector2(w, h), pos + Vector2(0, h)]), bg)
	n.draw_colored_polygon(PackedVector2Array([pos + Vector2(sk, 0), pos + Vector2(sk + 6, 0), pos + Vector2(6, h), pos + Vector2(0, h)]), accent)


func letterbox(n: Node2D, W: float, H: float, k: float) -> void:
	n.draw_rect(Rect2(0, 0, W, 6 * k), FRAME_INK)
	n.draw_rect(Rect2(0, H - 6 * k, W, 6 * k), FRAME_INK)
	n.draw_line(Vector2(0, 6 * k), Vector2(W, 6 * k), Color(GILT, 0.56), 0.8)
	n.draw_line(Vector2(0, H - 6 * k), Vector2(W, H - 6 * k), Color(GILT, 0.56), 0.8)
	frame_ticks(n, Rect2(5, 10 * k, W - 10, H - 20 * k), Color(GILT, 0.58))


func wipe_out(n: Node2D, c: Dictionary, a: float, W: float, H: float) -> void:
	var out := seg(a, float(c["dur"]) - 0.22, float(c["dur"]))
	if out > 0.0:
		# косая шторка
		var x := lerpf(-W * 0.3, W * 1.3, out)
		if x + 40.0 > -8.0:
			n.draw_colored_polygon(PackedVector2Array([Vector2(-10, 0), Vector2(x + 40, 0), Vector2(maxf(x - 40, -9.0), H), Vector2(-10, H)]), Color.WHITE)


# =====================================================================
# ДОСТИЖЕНИЯ В АНИМЕ-СТИЛЕ: 2 косые манга-панели → импакт → врезка с героем
const ANIME := {
	"a_win": ["det", "ХА!", "ПОБЕДА!"], "a_craft": ["det", "ТУК-ТУК!", "ГОТОВО!"], "a_potion": ["tired", "БУЛЬ-БУЛЬ!", "СИЛЫ!"],
	"a_fish": ["shock", "КЛЮЁТ!", "УЛОВ!"], "a_chest": ["shock", "СКРИП…", "КЛАД!"], "a_pet": ["shock", "ОЙ?", "ДРУГ!"],
	"a_spell": ["det", "ВЖУУХ!", "МАГИЯ!"], "a_harvest": ["tired", "РАСТИ…", "УРОЖАЙ!"], "a_order": ["det", "ТАК-С…", "ГОТОВО!"],
	"a_buy": ["shock", "ДЗЫНЬ!", "МОЁ!"], "a_home": ["det", "ТУК-ТУК!", "УЮТ!"], "a_fire": ["det", "ФШШ!", "ГОРИТ!"],
	"a_dawn": ["tired", "ТИШЕ…", "РАССВЕТ!"], "a_twopaths": ["det", "МЕЧ И…", "РЕМЕСЛО!"], "a_level": ["det", "ХММ!", "СИЛА!"],
	"a_shiny": ["shock", "!?", "СИЯНИЕ!"], "a_faint": ["tired", "ОХ…", "БЫВАЕТ!"], "a_rage": ["det", "ГРР!", "ЯРОСТЬ!", "det"],
	"a_combo": ["det", "РАЗ-ДВА!", "СВЯЗКА!"], "a_donate": ["joy", "ДЗЫНЬ!", "ДОБРО!"], "a_legend": ["shock", "!!!", "ЛЕГЕНДА!"],
	"a_set": ["det", "ЩЁЛК!", "КОМПЛЕКТ!"], "a_schools": ["det", "ВЖУХ!", "ДВЕ ШКОЛЫ!"], "a_walk": ["tired", "ТОП-ТОП", "ПУТНИК!"],
	"a_gold": ["shock", "ДЗЫНЬ!", "БОГАЧ!"], "a_rank": ["det", "ТУК!", "МАСТЕР!"], "a_quest": ["det", "ТАК-С…", "СДЕЛАНО!"],
}


func ach_anime(n: Node2D, c: Dictionary, a: float, W: float, H: float) -> void:
	var kind: String = c["kind"]
	var cfg: Array = ANIME.get(kind, ["det", "!", "УРА!"])
	var dur := float(c["dur"])
	var t_imp := dur - 1.55
	if imp(a, t_imp, 0.1):
		impact_bg(n, W, H, a)
		hero(n, Vector2(W / 2.0 - 24, H * 0.3), 3.0, "down", 0, Color.BLACK)
		return
	painted_backdrop(n, "route", W, H, a)
	n.draw_rect(Rect2(0, 0, W, H), Color(FRAME_INK, 0.68))
	# панель 1: реакция героя
	var k1 := ez(seg(a, 0.0, 0.3))
	var p1 := Rect2(8 - (1.0 - k1) * 140, 12, 118, H - 30)
	panel_draw(n, p1, -0.12, func(w: float, h: float):
		n.draw_rect(Rect2(0, 0, w, h), FRAME_PAPER)
		halftone(n, Rect2(0, 0, w, h), Color("#bca181"), 6.0, a)
		focus_lines(n, Vector2(w / 2.0, h * 0.45), w, h, a, Color(0.1, 0.08, 0.15, 0.35), 40, 34.0, 3)
		var tx: Texture2D = m.portrait_tex(String(cfg[0]))
		var bob := sin(a * 3.0) * 1.5
		n.draw_texture_rect(tx, Rect2(w / 2.0 - 60, h * 0.1 + bob, 120, 120), false)
		onoma(n, Vector2(w * 0.5, h * 0.1 + 6), String(cfg[1]), 13, Color("#e04030"), pop(seg(a, 0.35, 0.6)), -0.15, shake(a, 0.35, 0.3, 1.0)))
	# панель 2: сама сценка
	var k2 := ez(seg(a, 0.25, 0.6))
	var p2 := Rect2(120 + (1.0 - k2) * 220, 12, W - 128, H - 30)
	panel_draw(n, p2, -0.12, func(w: float, h: float):
		var inner: String = "s_" + kind
		if has_method(inner):
			call(inner, n, c, maxf(0.0, a - 0.35) * 1.15, 0.0, w, h)
		else:
			s_t_star(n, c, a, 0.0, w, h))
	# финал: врезка с радостным героем и надпись
	var kc := ez(seg(a, t_imp + 0.1, t_imp + 0.4))
	if kc > 0.0:
		n.draw_rect(Rect2(0, 0, W, H), Color(0, 0, 0, 0.35 * kc))
		focus_lines(n, Vector2(W / 2.0, H * 0.45), W, H, a, Color(1, 1, 1, 0.35 * kc), 60, 70.0, 7)
		var hc: Color = m.hero_look().get("shirt", Color("#d84a3a"))
		cutin(n, W, H, Vector2(W / 2.0 - (1.0 - kc) * W * 1.3, H * 0.45), 62.0, -0.1, hc, func(): cut_port(n, String(cfg[3]) if cfg.size() > 3 else "joy", Vector2(-W * 0.28, 0), 62.0, 1.9))
		sparkles(n, Vector2(W * 0.22, H * 0.42), 40, a, 14, Color.WHITE)
		onoma(n, Vector2(W * 0.64, H * 0.45), String(cfg[2]), 24, GOLD, pop(seg(a, t_imp + 0.2, t_imp + 0.45)), -0.12, shake(a, t_imp + 0.2, 0.3, 1.5))
	# подпись внизу
	var tk := ez(seg(a, 0.4, 0.7))
	var card := Rect2(9, H - 33.0 + (1.0 - tk) * 38.0, W - 18, 30)
	m.panel.draw(n.get_canvas_item(), card)
	medal(n, card.position + Vector2(17, 15), 9, GILT)
	var text_at := card.position + Vector2(34, 12)
	txt(n, text_at, c.get("title", ""), 10, m.INK, card.size.x - 42, HORIZONTAL_ALIGNMENT_LEFT, 0)
	txt(n, text_at + Vector2(0, 11), c.get("sub", ""), 7, Color("#654e5c"), card.size.x - 42, HORIZONTAL_ALIGNMENT_LEFT, 0)
	wipe_out(n, c, a, W, H)


# панель манги: контент рисуется в локальных координатах (0..w, 0..h) со скосом, затем рамка
func panel_draw(n: Node2D, rc: Rect2, skew: float, content: Callable) -> void:
	var save := base
	base = Transform2D(Vector2(1, 0), Vector2(skew, 1), rc.position + Vector2(-skew * rc.size.y * 0.5, 0))
	xr(n)
	n.draw_rect(Rect2(Vector2(4, 4), rc.size), Color(0, 0, 0, 0.5))
	content.call(rc.size.x, rc.size.y)
	xr(n)
	n.draw_rect(Rect2(Vector2.ZERO, rc.size), FRAME_PAPER, false, 2.8)
	n.draw_rect(Rect2(Vector2(-2, -2), rc.size + Vector2(4, 4)), FRAME_INK, false, 1.5)
	frame_ticks(n, Rect2(Vector2(3, 3), rc.size - Vector2(6, 6)), GILT)
	base = save
	xr(n)
