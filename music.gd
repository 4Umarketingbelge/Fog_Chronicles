# Чиптюн-плеер: 4 канала как у Game Boy (2 квадрата, треугольник, шум).
# Каждый канал — зацикленный однопериодный сэмпл, высота меняется pitch_scale, огибающая — громкостью.
extends Node

const MIX := 44100
const CYCLE := 100
const BASE_F := 441.0  # MIX / CYCLE
const NOTES := {"C": 0, "C#": 1, "D": 2, "D#": 3, "E": 4, "F": 5, "F#": 6, "G": 7, "G#": 8, "A": 9, "A#": 10, "B": 11}
const VOL := {"lead": 0.20, "harm": 0.075, "bass": 0.30, "noise": 0.13}
const ENV := {"lead": [2.2, 0.55], "harm": [7.0, 0.25], "bass": [1.6, 0.65], "noise": [16.0, 0.0]}

# Мелодии: аккорды по тактам, мелодия восьмыми (8 нот на такт), ударные: k — бочка, s — малый, h — хэт
const SONGS := {
	"town": {"bpm": 104, "chords": "C Am F G C Am Dm G", "drums": "k.......s.......",
		"lead": "E5 - G5 - C6 - B5 A5 | G5 - E5 - C5 - D5 E5 | F5 - A5 - C6 - A5 G5 | G5 - - - D5 E5 F5 G5 | E5 - G5 - C6 - D6 E6 | C6 - B5 - A5 - G5 E5 | F5 - E5 - D5 - A5 G5 | G5 - - - . . . ."},
	"route": {"bpm": 132, "chords": "G D Em C G D C D", "drums": "k...h...s...h.h.",
		"lead": "D5 G5 B5 - A5 G5 D5 - | F#5 - A5 - D6 - A5 F#5 | G5 - E5 - B4 - E5 G5 | E5 - - - C5 D5 E5 - | D5 G5 B5 - D6 - B5 G5 | A5 - F#5 - D5 - F#5 A5 | G5 - E5 - C5 E5 G5 - | F#5 - - - A5 - . ."},
	"forest": {"bpm": 92, "chords": "Am F Dm E Am F G E", "drums": "k.......h.......",
		"lead": "A4 - C5 - E5 - D5 C5 | F5 - E5 - C5 - A4 - | D5 - F5 - A5 - G5 F5 | E5 - - - G#4 - B4 - | A4 - E5 - A5 - G5 E5 | F5 - A5 - C6 - B5 A5 | G5 - D5 - B4 - D5 F5 | E5 - - - - - . ."},
	"battle": {"bpm": 168, "chords": "Em Em C D Em Em C B", "drums": "k.h.s.h.k.k.s.h.",
		"lead": "E5 E5 G5 E5 B5 - A5 G5 | F#5 G5 A5 - B5 - . E5 | C6 - B5 - A5 - G5 A5 | D6 - C6 B5 A5 - F#5 - | E5 E5 G5 E5 B5 - D6 B5 | E6 - D6 - B5 - G5 B5 | C6 - E6 - C6 - A5 C6 | B5 - D#6 - F#6 - B5 -"},
	"boss": {"bpm": 176, "chords": "Dm Dm A# C Dm Dm A# A", "drums": "k.hsk.hsk.hsk.ss",
		"lead": "D5 - F5 - A5 G#5 A5 - | D6 - C6 A5 G5 - F5 E5 | F5 - A#5 - D6 - C6 A#5 | C6 - G5 - E5 - C5 E5 | D5 F5 A5 D6 - C6 A5 F5 | G5 - A5 - A#5 - A5 G5 | F5 - D5 - A#4 - D5 F5 | E5 - C#5 - A4 - C#5 E5"},
	"dungeon": {"bpm": 84, "chords": "Dm Dm A# A Dm Dm Gm A", "drums": "k.......k...h...",
		"lead": "D5 - - A4 - - F5 E5 | D5 - - - C#5 - - - | A#4 - D5 - F5 - G5 F5 | E5 - - - A4 - - - | D5 - F5 - A5 - G5 F5 | E5 - D5 - C#5 - A4 - | A#4 - D5 - G5 - F5 E5 | C#5 - - - E5 - . ."},
	"town2": {"bpm": 112, "chords": "F C Dm A# F C A# C", "drums": "k...h.s.k.h.s...",
		"lead": "A5 - C6 - A5 G5 F5 - | G5 - E5 - C5 - E5 G5 | F5 - A5 - D6 - C6 A5 | A#5 - - - G5 - - - | A5 - C6 - F6 - E6 D6 | C6 - G5 - E5 - G5 C6 | D6 - C6 - A#5 - A5 G5 | G5 - - - . . . ."},
	"victory": {"bpm": 150, "chords": "C G C", "drums": "k...k...k.......", "once": true,
		"lead": "C5 E5 G5 C6 - G5 C6 - | D6 - B5 - G5 B5 D6 - | C6 - - - - - . ."},
}

var pl := {}
var amp := {}
var t_on := {}
var freq := {}
var gate := {}
var tracks := {}
var cur := ""
var step := 0
var acc := 0.0
var spb := 0.1
var length := 0
var once := false
var kick: AudioStreamPlayer
var sfx_pl: Array = []
var sfx := {}
var master := 0.8


static func midi(n: String) -> int:
	return NOTES[n.left(n.length() - 1)] + 12 * (int(n.right(1)) + 1)


static func hz(m: float) -> float:
	return 440.0 * pow(2.0, (m - 69.0) / 12.0)


func wav(data: PackedFloat32Array, loop: bool, rate := MIX) -> AudioStreamWAV:
	var b := PackedByteArray()
	b.resize(data.size() * 2)
	for i in data.size():
		b.encode_s16(i * 2, int(clampf(data[i], -1.0, 1.0) * 30000.0))
	var s := AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = rate
	s.stereo = false
	s.data = b
	if loop:
		s.loop_mode = AudioStreamWAV.LOOP_FORWARD
		s.loop_begin = 0
		s.loop_end = data.size()
	return s


func _ready() -> void:
	var waves := {}
	for k in ["lead", "harm", "bass"]:
		var d := PackedFloat32Array()
		d.resize(CYCLE)
		for i in CYCLE:
			var ph := float(i) / CYCLE
			if k == "lead":
				d[i] = 1.0 if ph < 0.25 else -1.0
			elif k == "harm":
				d[i] = 1.0 if ph < 0.5 else -1.0
			else:
				d[i] = 4.0 * absf(ph - 0.5) - 1.0
		waves[k] = d
	var nz := PackedFloat32Array()
	nz.resize(8192)
	var seed := 12345
	for i in nz.size():
		seed = (seed * 1103515245 + 12345) & 0x7fffffff
		nz[i] = (seed % 2000) / 1000.0 - 1.0
	waves["noise"] = nz
	for k in waves:
		var p := AudioStreamPlayer.new()
		p.stream = wav(waves[k], true)
		p.volume_db = -80.0
		add_child(p)
		p.play()
		pl[k] = p
		amp[k] = 0.0
		t_on[k] = 0.0
		freq[k] = 440.0
		gate[k] = false
	kick = AudioStreamPlayer.new()
	var kd := PackedFloat32Array()
	kd.resize(4000)
	var ph2 := 0.0
	for i in kd.size():
		var t := float(i) / MIX
		ph2 += (55.0 + 140.0 * exp(-t * 40.0)) / MIX
		kd[i] = sin(ph2 * TAU) * exp(-t * 18.0) * 0.9
	kick.stream = wav(kd, false)
	kick.volume_db = linear_to_db(0.55)
	add_child(kick)
	for i in 4:
		var sp := AudioStreamPlayer.new()
		add_child(sp)
		sfx_pl.append(sp)
	build_sfx()


# ---------- музыка ----------
static func chord_tones(ch: String) -> Array:
	var root := ch.substr(0, 2) if ch.length() > 1 and ch[1] == "#" else ch.substr(0, 1)
	var rest := ch.substr(root.length())
	var base: int = NOTES[root]
	var third := 3 if rest.begins_with("m") else 4
	return [base, base + third, base + 7, base + 12]


func play(name: String) -> void:
	if name == cur or not SONGS.has(name):
		return
	cur = name
	var s: Dictionary = SONGS[name]
	spb = 60.0 / s["bpm"] / 4.0
	once = s.get("once", false)
	var chords: PackedStringArray = s["chords"].split(" ", false)
	var lead := []
	for tok in s["lead"].replace("|", " ").split(" ", false):
		lead.append(midi(tok) if tok != "-" and tok != "." else (-1 if tok == "-" else -2))
		lead.append(-1 if tok != "." else -2)
	var harm := []
	var bass := []
	var drums := ""
	var arp := [0, 1, 2, 3, 2, 1, 2, 3]
	var bpat := [0, -2, 12, -2, 0, -2, 7, -2, 0, -2, 12, -2, 7, -2, 12, -2]
	for chs in chords:
		var tones := chord_tones(chs)
		for i in 16:
			harm.append(60 + tones[arp[i % 8]])
			var bp: int = bpat[i]
			bass.append(-2 if bp == -2 else 36 + tones[0] + bp)
		drums += s["drums"]
	tracks = {"lead": lead, "harm": harm, "bass": bass, "drums": drums}
	length = chords.size() * 16
	step = 0
	acc = spb
	for k in gate:
		gate[k] = false


func stop() -> void:
	cur = ""
	for k in gate:
		gate[k] = false


func _process(delta: float) -> void:
	if cur != "":
		acc += delta
		while acc >= spb and cur != "":
			acc -= spb
			tick()
	for k in pl:
		t_on[k] += delta
		var e: Array = ENV[k]
		if gate[k]:
			amp[k] = e[1] + (1.0 - e[1]) * exp(-t_on[k] * e[0])
		else:
			amp[k] *= exp(-delta * 28.0)
		var p: AudioStreamPlayer = pl[k]
		p.volume_db = linear_to_db(maxf(amp[k] * VOL[k] * master, 0.00001))
		if k != "noise":
			var f: float = freq[k]
			if k == "lead" and t_on[k] > 0.18:
				f *= 1.0 + 0.006 * sin(t_on[k] * 34.0)
			p.pitch_scale = clampf(f / BASE_F, 0.05, 16.0)


func note(k: String, m: int) -> void:
	freq[k] = hz(m)
	gate[k] = true
	t_on[k] = 0.0
	amp[k] = 1.0


func tick() -> void:
	if step >= length:
		if once:
			stop()
			return
		step = 0
	for k in ["lead", "harm", "bass"]:
		var v: int = tracks[k][step]
		if v >= 0:
			note(k, v)
		elif v == -2:
			gate[k] = false
	var d: String = tracks["drums"][step]
	if d == "k":
		kick.play()
	elif d == "s" or d == "h":
		gate["noise"] = true
		t_on["noise"] = 0.0
		amp["noise"] = 1.0 if d == "s" else 0.45
		pl["noise"].pitch_scale = 0.7 if d == "s" else 2.5
		gate["noise"] = false
	step += 1


# ---------- звуковые эффекты ----------
func build_sfx() -> void:
	var R := 22050
	var defs := {
		"cursor": [[1200.0, 1200.0, 0.04, "sq"]],
		"blip": [[620.0, 560.0, 0.022, "tri"]],
		"select": [[880.0, 880.0, 0.05, "sq"], [1320.0, 1320.0, 0.07, "sq"]],
		"hit": [[0.0, 0.0, 0.14, "nz"], [180.0, 60.0, 0.12, "sq"]],
		"crit": [[0.0, 0.0, 0.2, "nz"], [400.0, 80.0, 0.2, "sq"]],
		"miss": [[2000.0, 600.0, 0.12, "nz2"]],
		"magic": [[300.0, 1400.0, 0.35, "sq"]],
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
					"tri":
						s = 4.0 * absf(ph - 0.5) - 1.0
					_:
						seed = (seed * 1103515245 + 12345) & 0x7fffffff
						s = (seed % 2000) / 1000.0 - 1.0
				buf.append(s * (1.0 - t) * 0.35)
		sfx[name] = wav(buf, false, R)


func play_sfx(name: String) -> void:
	if not sfx.has(name):
		return
	for p in sfx_pl:
		if not p.playing:
			p.stream = sfx[name]
			p.play()
			return
	sfx_pl[0].stream = sfx[name]
	sfx_pl[0].play()
