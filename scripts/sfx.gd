extends Node
## Musik berlapis dan efek suara.

const LAGU := ["jalan", "pantai", "rimba"]       # lagu selama jalan, masing-masing dua lapis
const LATAR := ["jangkrik", "hujan", "ombak", "angin", "gemuruh"]

var streams := {}
var music := {}          # nama -> AudioStreamPlayer
var want := {}           # nama -> volume tujuan (linear)
var vol_music := 0.8
var vol_efek := 1.0
var senyap := "--senyap" in OS.get_cmdline_user_args()   # simulasi cepat tanpa suara


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for b in ["Musik", "Efek"]:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count - 1, b)
	var batas := AudioEffectHardLimiter.new()       # banyak suara sekaligus tidak pecah
	batas.ceiling_db = -0.6
	AudioServer.add_bus_effect(0, batas)
	for n in ["kebun", "jalan_dasar", "jalan_panas", "ngebut", "menang", "gagal", "mesin", "telolet", "decit", "buk", "peti", "penyok", "tepuk", "monyet", "ayam", "kokok", "koin", "klik", "jatuh", "hop", "beep", "jangkrik", "hajatan", "suara1", "suara2", "suara3", "suara4", "aduh", "hei", "waaa", "kambing", "sapi", "bebek", "tintin", "tabrak", "longsor", "kriuk", "retak", "sorak", "wus", "hujan", "guntur", "terbeli",
		"aba1", "aba2", "aba3", "aba4", "aba5", "suara5", "tali", "dongkrak", "kunci", "palu", "klontang", "mesin_nyala", "babi", "byur", "angin_datang", "kereta", "palang", "priwitan", "letusan", "desis", "siul",
		"ombak", "angin", "gemuruh", "pantai_dasar", "pantai_panas", "rimba_dasar", "rimba_panas"]:
		var st: AudioStreamOggVorbis = load("res://assets/audio/%s.ogg" % n)
		st.loop = n in ["kebun", "jalan_dasar", "jalan_panas", "ngebut", "mesin", "decit", "jangkrik", "hajatan", "hujan", "ombak", "angin", "gemuruh", "pantai_dasar", "pantai_panas", "rimba_dasar", "rimba_panas"]
		streams[n] = st
	for n in ["kebun", "ngebut", "menang", "gagal", "jangkrik", "hujan", "hajatan", "ombak", "angin", "gemuruh"]:
		_mk(n, streams[n])
	# Dua lapisan koplo diputar dalam satu stream supaya selalu sinkron
	for n in LAGU:
		var sync := AudioStreamSynchronized.new()
		sync.stream_count = 2
		sync.set_sync_stream(0, streams[n + "_dasar"])
		sync.set_sync_stream(1, streams[n + "_panas"])
		sync.set_sync_stream_volume(1, -60.0)
		_mk(n, sync)


func set_efek(v: float) -> void:
	vol_efek = clampf(v, 0.0, 1.0)
	AudioServer.set_bus_volume_linear(AudioServer.get_bus_index("Efek"), vol_efek)


func _mk(n: String, s: AudioStream) -> void:
	if music.has(n):
		return
	var p := AudioStreamPlayer.new()
	p.stream = s
	p.bus = "Efek" if n in LATAR else "Musik"
	p.volume_linear = 0.0
	add_child(p)
	music[n] = p
	want[n] = 0.0


var heat := 0.0
var _heat := 0.0


func play_music(n: String) -> void:
	if senyap:
		return
	for k in ["kebun", "ngebut", "menang", "gagal"] + LAGU:
		want[k] = (0.55 if k != "kebun" else 0.45) if k == n else 0.0
	if n != "" and not music[n].playing:
		music[n].volume_linear = 0.5 if n in ["menang", "gagal", "ngebut"] else 0.02
		music[n].play()


## Suara latar: jangkrik, hujan, dan musik hajatan. duck mengecilkan musik utama.
func ambience(n: String, v: float) -> void:
	if senyap or not music.has(n):
		return
	want[n] = v
	if v > 0.0 and not music[n].playing:
		music[n].play()


var duck := 1.0
var _duck := 1.0


func _process(dt: float) -> void:
	_duck = move_toward(_duck, duck, dt * 0.8)
	for k in music:
		var p: AudioStreamPlayer = music[k]
		var tgt: float = want[k] * (1.0 if k in LATAR else vol_music) * (1.0 if k in LATAR or k == "hajatan" else _duck)
		var v := move_toward(p.volume_linear, tgt, dt * 0.9)
		if absf(v - p.volume_linear) > 0.0005:      # hindari menulis ulang volume tiap frame
			p.volume_linear = v
		if p.playing and p.volume_linear <= 0.001 and tgt == 0.0:
			p.stop()
	if absf(_heat - heat) > 0.001:
		_heat = move_toward(_heat, heat, dt * 0.8)
		for n in LAGU:
			(music[n].stream as AudioStreamSynchronized).set_sync_stream_volume(1, linear_to_db(maxf(_heat, 0.001)))


func ui(n := "klik", v := 0.7) -> void:
	if senyap or not streams.has(n):
		return
	var p := AudioStreamPlayer.new()
	p.stream = streams[n]
	p.bus = "Efek"
	p.volume_linear = v
	add_child(p)
	p.finished.connect(p.queue_free)
	p.play()


func at(n: String, pos: Vector3, v := 1.0, pitch := 0.0) -> void:
	if senyap or not streams.has(n):
		return
	var p := AudioStreamPlayer3D.new()
	p.stream = streams[n]
	p.bus = "Efek"
	p.volume_linear = v
	p.unit_size = 9.0
	p.max_distance = 140.0
	p.pitch_scale = pitch if pitch > 0.0 else randf_range(0.92, 1.1)
	get_tree().current_scene.add_child(p)
	p.global_position = pos
	p.finished.connect(p.queue_free)
	p.play()
