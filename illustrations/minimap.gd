extends RefCounted

const TILE := 8
const COLORS := {
	".": "#87966a", "g": "#677e5b", ",": "#7e9359", ";": "#657b50",
	"=": "#c5a474", "~": "#4c8c9a", "B": "#ceae7b", "L": "#a3a477",
	"T": "#6d8057", "P": "#506c56", "r": "#887a68", "C": "#534c4b",
	"S": "#87966a", "o": "#8f9872", "f": "#87966a", "F": "#819067",
	"c": "#9e92a1", "w": "#514c59", "y": "#90899d", "O": "#aaa2a9",
	"k": "#9e9397", "W": "#685e65", "I": "#82787d", "U": "#b5a592", "D": "#b5a592", "E": "#b5a592",
	"X": "#a8917d", " ": "#37343c", "a": "#aa8f78", "q": "#987c68",
	"n": "#d9e7ea", "v": "#b8cbd0", "d": "#b89b72", "Y": "#7e6454",
	"N": "#8f7362", "M": "#8a6e5a", "Q": "#8b705c", "b": "#9f7566", "z": "#a0805f",
	"j": "#a98e69", "K": "#9f8c79", "V": "#a68865", "G": "#859162", "e": "#c3a475",
	"R": "#9e8062", "J": "#a89562", "A": "#a78463", "H": "#87966a", "l": "#899472", "m": "#87966a", "u": "#89956a",
}
const INK := Color("#272b34")
const PAPER := Color("#f3e5c4")
const TRAIL := Color("#b5cbe5")

var texture: Texture2D


func rebuild(map: Array, houses: Array, size: Vector2i) -> void:
	var image := Image.create_empty(size.x * TILE, size.y * TILE, false, Image.FORMAT_RGBA8)
	for y in size.y:
		for x in size.x:
			var tile: String = map[y][x]
			var seed_value := posmod(x * 47 + y * 79 + x * y * 13, 19)
			var color := Color(COLORS.get(tile, COLORS["."]))
			var at := Vector2i(x * TILE, y * TILE)
			image.fill_rect(Rect2i(at, Vector2i(TILE, TILE)), color.lerp(Color("#ece1bd") if seed_value > 8 else INK, absf(seed_value - 8.0) * 0.008))
			match tile:
				"=", "B":
					var line := color.lightened(0.16)
					stamp(image, at, Rect2i(3, 3, 2, 2), line)
					if x > 0 and map[y][x - 1] in ["=", "B"]:
						stamp(image, at, Rect2i(0, 3, 3, 2), line)
					if x + 1 < size.x and map[y][x + 1] in ["=", "B"]:
						stamp(image, at, Rect2i(5, 3, 3, 2), line)
					if y > 0 and map[y - 1][x] in ["=", "B"]:
						stamp(image, at, Rect2i(3, 0, 2, 3), line)
					if y + 1 < size.y and map[y + 1][x] in ["=", "B"]:
						stamp(image, at, Rect2i(3, 5, 2, 3), line)
					if tile == "B":
						stamp(image, at, Rect2i(1 + seed_value % 3, 0, 1, 8), color.darkened(0.32))
				"T", "P":
					stamp(image, at, Rect2i(2, 3, 5, 4), Color("#3d604f"))
					stamp(image, at, Rect2i(3, 1, 3, 5), Color("#567759"))
					stamp(image, at, Rect2i(4, 2, 2, 2), Color("#759366"))
				"~":
					if y > 0 and not (map[y - 1][x] in ["~", "B"]):
						stamp(image, at, Rect2i(0, 0, 8, 1), color.lightened(0.39))
					if x > 0 and not (map[y][x - 1] in ["~", "B"]):
						stamp(image, at, Rect2i(0, 0, 1, 8), color.lightened(0.30))
					stamp(image, at, Rect2i(seed_value % 4, 2 + seed_value % 4, 3, 1), color.lightened(0.24))
				"w", "W", "Y", "L", "r":
					stamp(image, at, Rect2i(0, 0, 8, 1), color.lightened(0.25))
					stamp(image, at, Rect2i(0, 7, 8, 1), color.darkened(0.30))
				"F", "m", "u":
					stamp(image, at, Rect2i(0, 4, 8, 2), Color("#a18765"))
				"R", "G":
					stamp(image, at, Rect2i(1, 2, 6, 1), color.darkened(0.28))
					stamp(image, at, Rect2i(1, 5, 6, 1), color.darkened(0.28))
				"y", "v", ";", ",", "q", "f":
					stamp(image, at, Rect2i(seed_value % 5 + 1, 2, 2, 2), color.lightened(0.15))
	for house in houses:
		var outer := Rect2i(int(house["x"]) * TILE + 2, int(house["y"]) * TILE + 1,
			int(house["w"]) * TILE - 4, int(house["h"]) * TILE - 2)
		var roof := Color(house.get("roof", "#7d718c")).lerp(Color("#b99579"), 0.28)
		image.fill_rect(outer, INK)
		image.fill_rect(outer.grow(-1), Color("#e0c3a1"))
		var ridge := Rect2i(outer.position + Vector2i(2, 1), Vector2i(outer.size.x - 4, maxi(3, outer.size.y * 2 / 3)))
		image.fill_rect(ridge, roof)
		image.fill_rect(Rect2i(ridge.position, Vector2i(ridge.size.x, 1)), roof.lightened(0.31))
		image.fill_rect(Rect2i(outer.get_center().x - 2, outer.end.y - 5, 4, 4), Color("#715c58"))
	texture = ImageTexture.create_from_image(image)


func stamp(image: Image, at: Vector2i, brush: Rect2i, color: Color) -> void:
	image.fill_rect(Rect2i(at + brush.position, brush.size), color)


func view(bounds: Rect2i, center: Vector2, frame: Rect2) -> Dictionary:
	var sc := 2.45 if bounds.size.x > 40 else 3.45
	var span := (frame.size / sc).min(Vector2(bounds.size))
	var start := (center - span / 2.0).clamp(Vector2(bounds.position), Vector2(bounds.end) - span)
	var src := Rect2(start, span)
	var dst := Rect2(frame.get_center() - span * sc / 2.0, span * sc)
	return {"source": src, "target": dst, "scale": sc}


func symbol(canvas: CanvasItem, at: Vector2, kind: String) -> void:
	match kind:
		"exit":
			diamond(canvas, at, 2.8, TRAIL)
		"chest":
			canvas.draw_rect(Rect2(at - Vector2(2.1, 1.65), Vector2(4.2, 3.3)), INK)
			canvas.draw_rect(Rect2(at - Vector2(1.55, 1.1), Vector2(3.1, 2.2)), Color("#e3b571"))
		"board":
			canvas.draw_rect(Rect2(at - Vector2(1.65, 1.65), Vector2(3.3, 3.3)), INK)
			canvas.draw_rect(Rect2(at - Vector2(1.05, 1.05), Vector2(2.1, 2.1)), PAPER)
		"fire":
			diamond(canvas, at, 2.45, Color("#ffb37c"))
		"quest":
			diamond(canvas, at, 2.4, Color("#ffe39a"))
		"danger":
			diamond(canvas, at, 2.65, Color("#e99888"))
		"merchant":
			canvas.draw_circle(at, 1.9, INK, true, -1.0, true)
			canvas.draw_circle(at, 1.25, Color("#f5cd96"), true, -1.0, true)
		_:
			canvas.draw_circle(at, 1.3, INK, true, -1.0, true)
			canvas.draw_circle(at, 0.75, PAPER, true, -1.0, true)


func diamond(canvas: CanvasItem, at: Vector2, radius: float, color: Color) -> void:
	var points := PackedVector2Array([at + Vector2(0, -radius), at + Vector2(radius, 0),
		at + Vector2(0, radius), at + Vector2(-radius, 0), at + Vector2(0, -radius)])
	canvas.draw_colored_polygon(points.slice(0, 4), color)
	canvas.draw_polyline(points, INK, 0.75, true)


func player(canvas: CanvasItem, at: Vector2, facing: Vector2) -> void:
	var side := facing.orthogonal()
	var points := PackedVector2Array([at + facing * 3.6, at - facing * 2.7 + side * 2.7,
		at - facing * 1.6, at - facing * 2.7 - side * 2.7, at + facing * 3.6])
	canvas.draw_circle(at, 4.2, Color("#172a37", 0.63), true, -1.0, true)
	canvas.draw_colored_polygon(points.slice(0, 4), Color("#fff1c8"))
	canvas.draw_polyline(points, INK, 0.95, true)
