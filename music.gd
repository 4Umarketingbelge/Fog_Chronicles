extends Node

const TRACKS := ["town", "route", "forest", "dungeon", "town2", "battle", "boss", "victory"]

var music_player := AudioStreamPlayer.new()
var sfx_pl: Array[AudioStreamPlayer] = []
var sfx := {}
var cur := ""
var last_music_volume := 0.8
var music_volume := 0.8:
	set(value):
		music_volume = clampf(value, 0.0, 1.0)
		if music_volume > 0.0:
			last_music_volume = music_volume
		music_player.volume_db = gain_db(music_volume)
var effects_volume := 0.75:
	set(value):
		effects_volume = clampf(value, 0.0, 1.0)
		for player in sfx_pl:
			player.volume_db = gain_db(effects_volume)
			if effects_volume == 0.0:
				player.stop()


func gain_db(value: float) -> float:
	return linear_to_db(maxf(value, 0.0001))


func toggle_music() -> void:
	music_volume = 0.0 if music_volume > 0.0 else last_music_volume


func wav(data: PackedFloat32Array, rate: int) -> AudioStreamWAV:
	var bytes := PackedByteArray()
	bytes.resize(data.size() * 2)
	for i in data.size():
		bytes.encode_s16(i * 2, int(clampf(data[i], -1.0, 1.0) * 30000.0))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = rate
	stream.data = bytes
	return stream


func _ready() -> void:
	add_child(music_player)
	music_player.volume_db = gain_db(music_volume)
	for i in 4:
		var player := AudioStreamPlayer.new()
		player.volume_db = gain_db(effects_volume)
		add_child(player)
		sfx_pl.append(player)
	build_sfx()


func play(name: String) -> void:
	if not name in TRACKS or (name == cur and music_player.playing):
		return
	var track := load("res://audio/%s.ogg" % name) as AudioStreamOggVorbis
	if track == null:
		return
	cur = name
	track.loop = name != "victory"
	music_player.stream = track
	music_player.play()


func stop() -> void:
	cur = ""
	music_player.stop()


# ---------- звуковые эффекты ----------
func build_sfx() -> void:
	var R := 22050
	var defs := {
		"cursor": [[740.0, 580.0, 0.052, "sin"]],
		"blip": [[490.0, 430.0, 0.026, "sin"]],
		"select": [[620.0, 670.0, 0.045, "sin"], [930.0, 880.0, 0.075, "sin"]],
		"hit": [[0.0, 0.0, 0.14, "nz"], [180.0, 60.0, 0.12, "sq"]],
		"crit": [[0.0, 0.0, 0.2, "nz"], [400.0, 80.0, 0.2, "sq"]],
		"miss": [[2000.0, 600.0, 0.12, "nz2"]],
		"magic": [[300.0, 1400.0, 0.35, "sq"]],
		"rage": [[165.0, 72.0, 0.18, "tri"], [610.0, 130.0, 0.17, "sin"], [890.0, 170.0, 0.18, "sin"]],
		"heal": [[523.0, 523.0, 0.08, "tri"], [659.0, 659.0, 0.08, "tri"], [784.0, 784.0, 0.08, "tri"], [1046.0, 1046.0, 0.16, "tri"]],
		"encounter": [[1400.0, 200.0, 0.45, "sq"]],
		"levelup": [[523.0, 523.0, 0.1, "sq"], [659.0, 659.0, 0.1, "sq"], [784.0, 784.0, 0.1, "sq"], [1046.0, 1046.0, 0.3, "sq"]],
		"coin": [[988.0, 988.0, 0.06, "sq"], [1319.0, 1319.0, 0.18, "sq"]],
		"down": [[600.0, 80.0, 0.45, "sq"]],
		"jump": [[300.0, 700.0, 0.12, "sq"]],
	}
	for name in defs:
		var buf := PackedFloat32Array()
		for part in defs[name]:
			var n := int(part[2] * R)
			var ph := 0.0
			var seed := 999
			for i in n:
				var t := float(i) / n
				var f: float = lerpf(part[0], part[1], t)
				ph = fmod(ph + f / R, 1.0)
				var s := 0.0
				match part[3]:
					"sq":
						s = 1.0 if ph < 0.5 else -1.0
					"sin":
						s = sin(ph * TAU)
					"tri":
						s = 4.0 * absf(ph - 0.5) - 1.0
					_:
						seed = (seed * 1103515245 + 12345) & 0x7fffffff
						s = (seed % 2000) / 1000.0 - 1.0
				buf.append(s * minf(1.0, t * 38.0) * (1.0 - t) * 0.35)
		sfx[name] = wav(buf, R)


func play_sfx(name: String) -> void:
	if effects_volume == 0.0 or not sfx.has(name):
		return
	for p in sfx_pl:
		if not p.playing:
			p.stream = sfx[name]
			p.play()
			return
	sfx_pl[0].stream = sfx[name]
	sfx_pl[0].play()
