class_name Hud
extends CanvasLayer
## Menu, petunjuk, kartu hari, layar hasil, dan toko.

const MALAM := Color("1b1f3d")
const MALAM2 := Color("2a3060")
const KREM := Color("fff3d6")
const KUNING := Color("ffc93c")
const HIJAU := Color("2f8f5e")
const BIRU := Color("3b6fb5")
const MERAH := Color("d8483a")
const COL := {"karung": Color("d9c08c"), "tomat": Color("e8483a"), "telur": Color("f7dcae"), "semangka": Color("3f9a48"), "kol": Color("a9d878")}

var game: Node3D
var judul: Font
var isi: FontVariation
var tebal: FontVariation
var root: Control
var load_p: Control
var menu: Control
var play: Control
var pause_p: Control
var res_p: Control
var shop_box: VBoxContainer
var shop_money: Label
var err: Label
var name_in: LineEdit
var addr_in: LineEdit
var rooms_box: VBoxContainer
var week: Control
var reset_b: Button
var clock: Label
var day_l: Label
var money: Label
var target_c: Control
var speed: Label
var hint: Label
var toasts: VBoxContainer
var big_l: Label
var big_s: Label
var zone_l: Label
var road: Control
var icons: Control
var tali: Control
var bar: Control            # permainan ketepatan
var note: Control           # catatan jalan kernet
var aba_c: Control          # aba-aba besar untuk sopir
var bengkel: Control
var badan: Control          # napas pegangan
var merah: TextureRect      # tepi layar merah saat oleng
var arrow: Control
var load_l: Label
var sulit_b: Array = []
var jalan_b: Button
var pilih_p: Control
var _aba := {}
var card: PanelContainer
var chips: VBoxContainer
var _chip_key := ""
var _pop := 0.0
var _last_money := -1
var _hint_t := 0.0
var _tun_msg := ""
var kualitas := 2
var grafis_manual := false  # sudah dipilih pemain, jangan diubah otomatis
var mouse_k := 1.0          # kepekaan mouse
var help_p: Control
var pembaru: Pembaru
var update_p: PanelContainer
var update_l: Label
var update_b: Button


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	judul = load("res://assets/fonts/LilitaOne-Regular.ttf")
	isi = _berat(650)
	tebal = _berat(850)
	root = _full(Control.new(), self)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_play()
	_build_menu()
	_build_pause()
	_build_loading()
	Net.rooms_changed.connect(_rooms)
	pembaru = Pembaru.new()
	pembaru.berubah.connect(_info_update)
	add_child(pembaru)
	var cfg := ConfigFile.new()
	cfg.load("user://setelan.cfg")
	kualitas = clampi(int(cfg.get_value("p", "grafis", 2)), 0, 2)
	grafis_manual = cfg.get_value("p", "grafis_manual", false)
	Sfx.vol_music = float(cfg.get_value("p", "musik", 0.8))
	Sfx.set_efek(float(cfg.get_value("p", "efek", 1.0)))
	mouse_k = clampf(float(cfg.get_value("p", "mouse", 1.0)), 0.3, 2.5)
	if cfg.get_value("p", "penuh", false) and DisplayServer.get_name() != "headless":
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)


func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo and e.physical_keycode == KEY_F11:
		_layar()
	elif e.is_action_pressed("menu"):
		if help_p:
			_tutup_bantuan()
			get_viewport().set_input_as_handled()
		elif pilih_p:
			_tutup_pilih()
			get_viewport().set_input_as_handled()
		elif get_tree().paused:
			_lanjut()
			get_viewport().set_input_as_handled()
		elif pause_p.visible and not game.playing:
			pause(false)
			get_viewport().set_input_as_handled()


func _layar() -> void:
	var penuh := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if penuh else DisplayServer.WINDOW_MODE_FULLSCREEN)
	_setelan()


func _lanjut() -> void:
	game.menu_open = false
	pause(false)
	game._mouse()


func _berat(w: int) -> FontVariation:
	var f := FontVariation.new()
	f.base_font = load("res://assets/fonts/Nunito.ttf")
	f.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): w}
	return f


func _full(c: Control, p: Node) -> Control:
	p.add_child(c)
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return c


func lab(t: String, size: int, col := KREM, f: Font = null, outline := 0) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_override("font", f if f else isi)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	if outline > 0:
		l.add_theme_constant_override("outline_size", outline)
		l.add_theme_color_override("font_outline_color", MALAM)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func lipat(l: Label) -> Label:
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


func box(col: Color, r := 14, pad := 16, bottom := 0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = col
	s.set_corner_radius_all(r)
	s.set_content_margin_all(pad)
	if bottom > 0:
		s.border_width_bottom = bottom
		s.border_color = col.darkened(0.3)
	return s


func btn(t: String, col: Color, f: Callable, size := 24, fg := Color.WHITE, pad := 12) -> Button:
	var b := Button.new()
	b.text = t
	b.add_theme_font_override("font", judul)
	b.add_theme_font_size_override("font_size", size)
	for st in ["normal", "hover", "pressed", "focus", "disabled"]:
		var c := col
		if st == "hover": c = col.lightened(0.12)
		if st == "pressed": c = col.darkened(0.1)
		if st == "disabled": c = MALAM2
		var s := box(c, 12, pad, 5)
		s.content_margin_left = pad + 8
		s.content_margin_right = pad + 8
		if st == "focus":
			s.draw_center = false
			s.set_border_width_all(3)
			s.border_color = Color.WHITE
			s.set_expand_margin_all(3)
			s.set_corner_radius_all(15)
		b.add_theme_stylebox_override(st, s)
	for st in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(st, fg)
	b.add_theme_color_override("font_disabled_color", Color(KREM, 0.6))
	b.pressed.connect(func(): Sfx.ui(); f.call())
	return b


func field(ph: String, txt := "") -> LineEdit:
	var e := LineEdit.new()
	e.placeholder_text = ph
	e.text = txt
	e.add_theme_font_override("font", tebal)
	e.add_theme_font_size_override("font_size", 20)
	e.add_theme_color_override("font_color", MALAM)
	e.add_theme_color_override("caret_color", MALAM)
	e.add_theme_color_override("font_placeholder_color", Color(MALAM, 0.62))
	e.add_theme_stylebox_override("normal", box(KREM, 10, 11))
	var fs := box(KREM, 10, 11)
	fs.set_border_width_all(3)
	fs.border_color = KUNING
	fs.set_content_margin_all(11)
	e.add_theme_stylebox_override("focus", fs)
	return e


func _gap(h: float) -> Control:
	var c := Control.new()
	c.custom_minimum_size.y = h
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


# ---------------------------------------------------------------- memuat

func _build_loading() -> void:
	load_p = _full(Control.new(), root)
	var bg := ColorRect.new()
	bg.color = MALAM
	_full(bg, load_p)
	var v := VBoxContainer.new()
	load_p.add_child(v)
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	var a := lab("SAYUR SUBUH", 84, KUNING, judul)
	a.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var b := lab("Menaikkan sayur ke pikap...", 22)
	load_l = b
	b.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(a)
	v.add_child(b)
	load_p.visible = false


func loading(on: bool, teks := "Menaikkan sayur ke pikap...") -> void:
	load_l.text = teks
	load_p.visible = on


# ---------------------------------------------------------------- menu

func _build_menu() -> void:
	menu = _full(Control.new(), root)
	menu.visible = false
	var grad := TextureRect.new()
	var gt := GradientTexture2D.new()
	gt.gradient = Gradient.new()
	gt.gradient.set_color(0, Color(MALAM, 0.96))
	gt.gradient.add_point(0.55, Color(MALAM, 0.80))
	gt.gradient.set_color(gt.gradient.get_point_count() - 1, Color(MALAM, 0.0))
	gt.fill_to = Vector2(1, 0)
	grad.texture = gt
	grad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	menu.add_child(grad)
	grad.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE)
	grad.offset_right = 720
	var v := VBoxContainer.new()
	menu.add_child(v)
	v.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE)
	v.offset_left = 60
	v.offset_right = 480
	v.offset_top = 14
	v.offset_bottom = -14
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 10)
	var t := lab("SAYUR\nSUBUH", 88, KUNING, judul)
	t.add_theme_constant_override("line_spacing", -25)
	v.add_child(t)
	v.add_child(lipat(lab("Satu nyetir, satu jaga bak, satu bergelantung. Sampai pasar sebelum jam 5.", 18)))
	week = Control.new()
	week.custom_minimum_size = Vector2(0, 62)
	week.draw.connect(_draw_week)
	v.add_child(week)
	jalan_b = btn("", BIRU, _pilih_jalan, 19, Color.WHITE, 8)
	v.add_child(jalan_b)
	var hs := HBoxContainer.new()
	hs.add_theme_constant_override("separation", 6)
	for i in 3:
		var b := btn(D.SULIT[i].nama, MALAM2, _set_sulit.bind(i), 16, KREM, 8)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hs.add_child(b)
		sulit_b.append(b)
	v.add_child(hs)
	var cfg := ConfigFile.new()
	cfg.load("user://setelan.cfg")
	name_in = field("Nama kamu", cfg.get_value("p", "nama", ""))
	name_in.max_length = 14
	v.add_child(name_in)
	var h0 := HBoxContainer.new()
	h0.add_theme_constant_override("separation", 10)
	for q in [["Main sendiri", KUNING, Net.solo, MALAM], ["Buat ruang", HIJAU, Net.host, Color.WHITE]]:
		var b := btn(q[0], q[1], _go.bind(q[2]), 25, q[3])
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h0.add_child(b)
	v.add_child(h0)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	addr_in = field("Alamat ruang teman", cfg.get_value("p", "alamat", ""))
	addr_in.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	addr_in.text_submitted.connect(func(_x): _join())
	h.add_child(addr_in)
	h.add_child(btn("Gabung", BIRU, _join, 22))
	v.add_child(h)
	rooms_box = VBoxContainer.new()
	rooms_box.add_theme_constant_override("separation", 8)
	menu.add_child(rooms_box)       # ruang yang ditemukan muncul di kanan bawah, tidak mendorong isi menu
	rooms_box.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	rooms_box.offset_left = -430
	rooms_box.offset_right = -40
	rooms_box.offset_top = -36
	rooms_box.offset_bottom = -36
	rooms_box.grow_vertical = Control.GROW_DIRECTION_BEGIN
	err = lipat(lab("", 17, Color("ffb09a"), tebal))
	v.add_child(err)
	var h2 := HBoxContainer.new()
	h2.add_theme_constant_override("separation", 10)
	reset_b = btn("Minggu baru", MALAM2, func(): game.new_week(); _menu_refresh(), 16, KREM, 7)
	h2.add_child(btn("Cara main", MALAM2, _bantuan, 16, KREM, 7))
	h2.add_child(btn("Setelan", MALAM2, func(): pause(true), 16, KREM, 7))
	h2.add_child(reset_b)
	h2.add_child(btn("Keluar", MALAM2, func(): get_tree().quit(), 16, KREM, 7))
	h2.add_theme_constant_override("separation", 8)
	v.add_child(h2)
	var vl := lab("Versi " + Pembaru.versi(), 15, Color(KREM, 0.75), tebal, 6)
	vl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h2.add_child(vl)
	_build_update()


## Kotak update di kanan atas menu
func _build_update() -> void:
	update_p = PanelContainer.new()
	update_p.add_theme_stylebox_override("panel", box(Color(MALAM, 0.94), 14, 16))
	update_p.visible = false
	menu.add_child(update_p)
	update_p.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	update_p.offset_left = -430
	update_p.offset_right = -40
	update_p.offset_top = 36
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	update_p.add_child(v)
	update_l = lipat(lab("", 18, KREM, tebal))
	v.add_child(update_l)
	update_b = btn("", KUNING, _klik_update, 21, MALAM, 9)
	v.add_child(update_b)


func _info_update() -> void:
	var b: Dictionary = pembaru.baru
	update_p.visible = pembaru.status != Pembaru.DIAM
	update_b.disabled = pembaru.status == Pembaru.UNDUH
	match pembaru.status:
		Pembaru.ADA, Pembaru.LENGKAP:
			update_l.text = "Versi %s sudah keluar!%s" % [b.versi, "\n" + b.catatan if b.catatan != "" else ""]
			update_b.text = "Update (%d MB)" % ceili(b.ukuran / 1048576.0) if pembaru.status == Pembaru.ADA else "Buka halaman unduhan"
		Pembaru.UNDUH:
			update_l.text = "Mengunduh versi %s" % b.versi
			update_b.text = "0%"
		Pembaru.SIAP:
			update_l.text = "Versi %s siap dipasang" % b.versi
			update_b.text = "Buka ulang game"
			if menu.visible:          # sudah masuk ruang: tunggu sampai pemain menekan tombolnya
				pembaru.buka_ulang.call_deferred()
		Pembaru.GAGAL:
			update_l.text = pembaru.pesan
			update_b.text = "Coba lagi" if not b.is_empty() else "Buka halaman unduhan"


func _klik_update() -> void:
	match pembaru.status:
		Pembaru.ADA: pembaru.unduh()
		Pembaru.SIAP: pembaru.buka_ulang()
		Pembaru.GAGAL when not pembaru.baru.is_empty(): pembaru.unduh()
		_: OS.shell_open(pembaru.halaman())


func _set_sulit(i: int) -> void:
	game.camp.sulit = i
	D.sulit = i
	game._save()
	_menu_refresh()


## Main bebas: pilih satu jalan. Kampanye: tujuh hari berurutan.
func _pilih_jalan() -> void:
	pilih_p = _full(Control.new(), root)
	var dim := ColorRect.new()
	dim.color = Color(MALAM, 0.75)
	_full(dim, pilih_p)
	var c := _full(CenterContainer.new(), pilih_p)
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", box(MALAM, 20, 26))
	c.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	p.add_child(v)
	v.add_child(lab("Mau lewat mana?", 40, KUNING, judul))
	var kb := btn("Kampanye tujuh hari: lanjut hari %s" % D.HARI[game.camp.hari].nama, KUNING, _jalan_dipilih.bind(""), 22, MALAM)
	v.add_child(kb)
	v.add_child(lab("Atau main bebas satu jalan (tidak masuk tabungan):", 17))
	var g := GridContainer.new()
	g.columns = 3
	g.add_theme_constant_override("h_separation", 12)
	g.add_theme_constant_override("v_separation", 12)
	v.add_child(g)
	for id in D.PETA_URUT:
		if not D.ada_peta(id):
			continue
		var kp := PanelContainer.new()
		var ks := box(MALAM2, 14, 14)
		ks.border_width_top = 6
		ks.border_color = WARNA_PETA[id]
		kp.add_theme_stylebox_override("panel", ks)
		kp.custom_minimum_size = Vector2(312, 0)
		var kv := VBoxContainer.new()
		kv.add_theme_constant_override("separation", 6)
		kp.add_child(kv)
		kv.add_child(lab(D.PETA[id].nama, 24, KREM, judul))
		var tl := lipat(lab(D.PETA[id].aturan, 16))
		tl.custom_minimum_size = Vector2(284, 48)
		kv.add_child(tl)
		kv.add_child(btn("Pilih", HIJAU, _jalan_dipilih.bind(id), 18, Color.WHITE, 6))
		g.add_child(kp)
	var b := btn("Batal", MALAM2, _tutup_pilih, 18, KREM, 8)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(b)
	kb.call_deferred("grab_focus")


const WARNA_PETA := {"kelok": Color("6fb858"), "tanjakan": Color("8f9adf"), "pantai": Color("3fb8c8"), "rimba": Color("4d8a42"), "kota": Color("f2a03c"), "lahar": Color("e8483a")}


func _jalan_dipilih(id: String) -> void:
	game.camp.bebas = id
	_tutup_pilih()
	_menu_refresh()


func _tutup_pilih() -> void:
	if pilih_p:
		pilih_p.queue_free()
		pilih_p = null


func _draw_week() -> void:
	var w := week.size.x
	var n := D.HARI.size()
	var cw := w / n
	for i in n:
		var r := Rect2(i * cw + 2, 0, cw - 4, 30)
		var now: bool = i == game.camp.hari
		week.draw_style_box(box(KUNING if now else (HIJAU if i < game.camp.hari else MALAM2), 8, 0), r)
		week.draw_string(tebal, Vector2(r.position.x, 21), D.HARI[i].nama.left(3), HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 16, MALAM if now else KREM)
	for i in D.NYAWA:
		_heart(week, Vector2(12 + i * 25, 49), 9.5, MERAH.lightened(0.1) if i < game.camp.nyawa else MALAM2)
	week.draw_string(tebal, Vector2(88, 55), "Tabungan %s" % D.rp(game.camp.dompet), HORIZONTAL_ALIGNMENT_LEFT, -1, 16, KREM)
	if game.rekor > 0:
		week.draw_string(tebal, Vector2(0, 55), "Rekor %s" % D.rp(game.rekor), HORIZONTAL_ALIGNMENT_RIGHT, w, 16, KUNING)


func _heart(c: Control, p: Vector2, r: float, col: Color) -> void:
	var q := PackedVector2Array()
	for i in 22:
		var a := i * TAU / 22.0
		q.push_back(p + Vector2(16.0 * pow(sin(a), 3), -(13.0 * cos(a) - 5.0 * cos(2 * a) - 2.0 * cos(3 * a) - cos(4 * a))) * r / 16.0)
	c.draw_colored_polygon(q, col)


func _menu_refresh() -> void:
	week.queue_redraw()
	jalan_b.text = "Pilih jalan (sekarang: 7 hari)" if game.camp.bebas == "" else "Jalan: %s" % D.PETA[game.camp.bebas].nama
	for i in 3:
		var on: bool = i == game.camp.sulit
		for st in ["normal", "hover", "pressed"]:
			(sulit_b[i].get_theme_stylebox(st) as StyleBoxFlat).bg_color = KUNING if on else MALAM2
			(sulit_b[i].get_theme_stylebox(st) as StyleBoxFlat).border_color = (KUNING if on else MALAM2).darkened(0.3)
		for st in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
			sulit_b[i].add_theme_color_override(st, MALAM if on else KREM)
	reset_b.visible = game.camp.hari > 0 or game.camp.nyawa < D.NYAWA or game.camp.dompet > 0


func _rooms() -> void:
	for c in rooms_box.get_children():
		c.queue_free()
	if not menu.visible:
		return
	for ip in Net.rooms:
		var r: Dictionary = Net.rooms[ip]
		var b := btn("Gabung ke %s  (%d/4)" % [r.nama, r.isi], HIJAU, func(): addr_in.text = ip; _join(), 20)
		b.disabled = r.isi >= 4
		rooms_box.add_child(b)
	if Net.rooms.size() > 0:
		rooms_box.move_child(_first(lab("Ruang di WiFi ini", 19, KREM, tebal, 8), rooms_box), 0)


func _first(n: Node, p: Node) -> Node:
	p.add_child(n)
	return n


func _save() -> void:
	var n := name_in.text.strip_edges()
	Net.my_name = n if n != "" else ["Ujang", "Siti", "Bagas", "Dewi", "Joko"].pick_random()
	_setelan(n)


func _setelan(n := "") -> void:
	var cfg := ConfigFile.new()
	cfg.load("user://setelan.cfg")
	if n != "":
		cfg.set_value("p", "nama", n)
	cfg.set_value("p", "alamat", addr_in.text)
	cfg.set_value("p", "grafis", kualitas)
	cfg.set_value("p", "grafis_manual", grafis_manual)
	cfg.set_value("p", "musik", Sfx.vol_music)
	cfg.set_value("p", "efek", Sfx.vol_efek)
	cfg.set_value("p", "mouse", mouse_k)
	cfg.set_value("p", "penuh", DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN)
	cfg.save("user://setelan.cfg")


func _go(f: Callable) -> void:
	_save()
	err.text = ""
	f.call()


func _join() -> void:
	_save()
	err.add_theme_color_override("font_color", KREM)
	err.text = "Menghubungi ruang..."
	Net.join(addr_in.text)


func menu_error(m: String) -> void:
	err.add_theme_color_override("font_color", Color("ffb09a"))
	err.text = m


func show_menu() -> void:
	menu.visible = true
	play.visible = false
	pause_p.visible = false
	err.text = ""
	hide_result()
	_menu_refresh()
	Net.search(true)


func show_game() -> void:
	menu.visible = false
	play.visible = true
	err.text = ""
	Net.search(false)
	for c in toasts.get_children():
		c.queue_free()
	if Net.is_server() and Net.online:
		pause(true)
		game.set_deferred("menu_open", true)
		game.call_deferred("_mouse")


# ---------------------------------------------------------------- saat main

func _build_play() -> void:
	play = _full(Control.new(), root)
	play.mouse_filter = Control.MOUSE_FILTER_IGNORE
	play.visible = false
	merah = TextureRect.new()
	var gm := GradientTexture2D.new()
	gm.fill = GradientTexture2D.FILL_RADIAL
	gm.fill_from = Vector2(0.5, 0.5)
	gm.fill_to = Vector2(1.05, 1.05)
	gm.gradient = Gradient.new()
	gm.gradient.set_color(0, Color(0.9, 0.12, 0.08, 0.0))
	gm.gradient.add_point(0.55, Color(0.9, 0.12, 0.08, 0.0))
	gm.gradient.set_color(gm.gradient.get_point_count() - 1, Color(0.95, 0.10, 0.06, 0.85))
	merah.texture = gm
	merah.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	merah.mouse_filter = Control.MOUSE_FILTER_IGNORE
	merah.modulate.a = 0.0
	_full(merah, play)
	arrow = _full(Control.new(), play)
	arrow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	arrow.draw.connect(_draw_arrow)
	# kiri atas: uang dan target
	money = lab("Rp0", 42, KUNING, judul, 13)
	money.position = Vector2(26, 8)
	play.add_child(money)
	target_c = Control.new()
	target_c.position = Vector2(28, 62)
	target_c.size = Vector2(300, 40)
	target_c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	target_c.draw.connect(_draw_target)
	play.add_child(target_c)
	icons = Control.new()
	icons.position = Vector2(28, 108)
	icons.draw.connect(_draw_icons)
	icons.mouse_filter = Control.MOUSE_FILTER_IGNORE
	play.add_child(icons)
	# tengah atas: jam dan jalan
	clock = lab("04:00", 60, KREM, judul, 15)
	clock.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	play.add_child(clock)
	clock.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	clock.offset_left = -130
	clock.offset_right = 130
	clock.offset_top = 4
	clock.offset_bottom = 74
	road = Control.new()
	play.add_child(road)
	road.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	road.offset_left = -230
	road.offset_right = 230
	road.offset_top = 80
	road.offset_bottom = 124
	road.draw.connect(_draw_road)
	road.mouse_filter = Control.MOUSE_FILTER_IGNORE
	toasts = VBoxContainer.new()
	play.add_child(toasts)
	toasts.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	toasts.offset_left = -440
	toasts.offset_right = -22
	toasts.offset_top = 18
	toasts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	speed = lab("0", 56, KREM, judul, 15)
	speed.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	play.add_child(speed)
	speed.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	speed.offset_left = -620
	speed.offset_right = -26
	speed.offset_top = -82
	speed.offset_bottom = -10
	hint = lab("", 17, KREM, tebal, 9)
	play.add_child(hint)
	hint.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	hint.offset_left = 26
	hint.offset_top = -196
	hint.offset_right = 520
	hint.offset_bottom = -18
	hint.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	badan = _lukis(_draw_badan, Control.PRESET_CENTER_BOTTOM, Rect2(-180, -58, 360, 44))
	bar = _lukis(_draw_bar, Control.PRESET_CENTER_BOTTOM, Rect2(-230, -158, 460, 92))
	tali = _lukis(_draw_tali, Control.PRESET_CENTER_RIGHT, Rect2(-250, -70, 226, 170))
	note = _lukis(_draw_note, Control.PRESET_CENTER_LEFT, Rect2(26, -150, 330, 300))
	bengkel = _lukis(_draw_bengkel, Control.PRESET_CENTER_RIGHT, Rect2(-300, -90, 276, 180))
	aba_c = _lukis(_draw_aba, Control.PRESET_CENTER_TOP, Rect2(-260, 128, 520, 170))
	chips = VBoxContainer.new()
	play.add_child(chips)
	chips.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	chips.offset_left = -300
	chips.offset_right = 300
	chips.offset_top = -280
	chips.offset_bottom = -166
	chips.alignment = BoxContainer.ALIGNMENT_END
	chips.mouse_filter = Control.MOUSE_FILTER_IGNORE
	big_l = lab("", 74, KUNING, judul, 20)
	big_s = lab("", 25, KREM, tebal, 11)
	zone_l = lab("", 40, KREM, judul, 14)
	for l in [big_l, big_s, zone_l]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		play.add_child(l)
		l.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
		l.offset_left = -560
		l.offset_right = 560
		l.modulate.a = 0.0
	big_l.offset_top = 140
	big_s.offset_top = 228
	zone_l.offset_top = 132
	# kartu hari
	card = PanelContainer.new()
	var cs := box(Color(MALAM, 0.93), 20, 22)
	cs.border_width_top = 7
	cs.border_color = KUNING
	card.add_theme_stylebox_override("panel", cs)
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	play.add_child(card)
	card.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	card.grow_horizontal = Control.GROW_DIRECTION_BOTH
	card.offset_top = 134
	card.visible = false


func _lukis(f: Callable, preset: int, r: Rect2) -> Control:
	var c := Control.new()
	play.add_child(c)
	c.set_anchors_and_offsets_preset(preset)
	c.offset_left = r.position.x
	c.offset_top = r.position.y
	c.offset_right = r.end.x
	c.offset_bottom = r.end.y
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.draw.connect(f)
	return c


func day_card() -> void:
	for c in card.get_children():
		c.queue_free()
	var h: Dictionary = game.hari()
	var v := VBoxContainer.new()
	v.custom_minimum_size.x = 430
	v.add_theme_constant_override("separation", 4)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(v)
	var top := HBoxContainer.new()
	var a := lab(h.nama if game.camp.bebas == "" else "Main bebas", 46, KUNING, judul)
	a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(a)
	var hc := Control.new()
	hc.custom_minimum_size = Vector2(92, 40)
	hc.draw.connect(func():
		for i in D.NYAWA:
			_heart(hc, Vector2(16 + i * 30, 26), 12.0, MERAH.lightened(0.1) if i < game.camp.nyawa else MALAM2))
	top.add_child(hc)
	v.add_child(top)
	v.add_child(lab(D.PETA[D.peta].nama, 26, KREM, judul))
	var info := lipat(lab(h.info if game.camp.bebas == "" else D.PETA[D.peta].aturan + ".", 19))
	info.custom_minimum_size.x = 430
	v.add_child(info)
	v.add_child(lab("Muatan %d barang, nilai penuh %s" % [D.muatan(h).size(), D.rp(D.total_value(h) * int(h.harga))], 18, KREM, tebal))
	v.add_child(lab("Setoran hari ini %s" % D.rp(game.target()), 22, Color("9be27a"), tebal))
	card.visible = true
	card.modulate.a = 0.0
	card.reset_size()
	(func(): card.reset_size()).call_deferred()
	get_tree().process_frame.connect(func(): card.reset_size(), CONNECT_ONE_SHOT)
	var tw := card.create_tween()
	tw.tween_property(card, "modulate:a", 1.0, 0.25)
	tw.tween_interval(9.0)
	tw.tween_property(card, "modulate:a", 0.0, 0.5)
	tw.tween_callback(card.hide)
	card.set_meta("tw", tw)


func _hide_card() -> void:
	if card.visible:
		var tw = card.get_meta("tw", null)
		if tw:
			tw.kill()
		card.visible = false


func toast(t: String, c: Color) -> void:
	var p := PanelContainer.new()
	var s := box(Color(MALAM, 0.9), 10, 8)
	s.content_margin_left = 14
	s.content_margin_right = 14
	s.border_width_right = 5
	s.border_color = c
	p.add_theme_stylebox_override("panel", s)
	p.size_flags_horizontal = Control.SIZE_SHRINK_END
	p.add_child(lab(t, 18, c.lerp(Color.WHITE, 0.4), tebal))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	toasts.add_child(p)
	if toasts.get_child_count() > 6:
		toasts.get_child(0).queue_free()
	var tw := p.create_tween()
	tw.tween_interval(3.6)
	tw.tween_property(p, "modulate:a", 0.0, 0.4)
	tw.tween_callback(p.queue_free)


func big(a: String, b: String) -> void:
	_hide_card()
	zone_l.modulate.a = 0.0
	big_l.text = a
	big_s.text = b
	for l in [big_l, big_s]:
		if l.has_meta("tw") and l.get_meta("tw"):
			l.get_meta("tw").kill()
		var tw: Tween = l.create_tween()
		l.set_meta("tw", tw)
		l.modulate.a = 1.0
		tw.tween_interval(1.6)
		tw.tween_property(l, "modulate:a", 0.0, 0.5)
	big_l.pivot_offset = Vector2(560, 44)
	big_l.scale = Vector2(1.35, 1.35)
	big_l.create_tween().tween_property(big_l, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func zone(t: String) -> void:
	if big_l.modulate.a > 0.4:
		return
	zone_l.text = t
	var tw := zone_l.create_tween()
	tw.tween_property(zone_l, "modulate:a", 1.0, 0.3)
	tw.tween_interval(1.8)
	tw.tween_property(zone_l, "modulate:a", 0.0, 0.6)


func role(m: int) -> void:
	_hint_t = 26.0
	_aba = {}
	match m:
		D.DRIVER: hint.text = "KAMU SOPIR\nWASD menyetir   Spasi rem tangan   H telolet\nKamu tidak bisa melihat bak. Dengarkan kernet!\nG ganti peran   1-5 teriak"
		D.BED: hint.text = "KAMU PENJAGA BAK\nDekati tali, tekan E saat jarum di hijau\nTahan Spasi: pegangan   Q: gendong barang\nKlik kiri: tepuk monyet atau bara   1-5 teriak\nG ganti peran"
		D.KERNET: hint.text = "KAMU KERNET\nBaca jalan, teriak ke sopir:\n1 kiri  2 kanan  3 loncat  4 rem  5 gas\nMouse: arah lampu   Klik kiri: jaring\nTahan Spasi: pegangan   Q pindah sisi\nA/D condongkan badan   G ganti peran"
		D.FALLEN: hint.text = ""
		_: hint.text = "KAMU DI JALAN\nE angkat sayur, perbaiki, atau dorong pikap   F naik pikap\nShift lari   R naik ojek kalau tertinggal"


## Aba-aba dari kernet, tampil besar di layar sopir. tingkat 0 = tidak cocok dengan jalan di depan
func aba(k: int, tingkat: int, jauh: float) -> void:
	var t: String = ["KIRI", "KANAN", "LONCAT", "REM", "GAS"][k]
	if tingkat > 0 and k < 2:
		t += ["", " LANDAI", "", " TAJAM"][tingkat]
	elif k == 2 and tingkat == 3:
		t = "PUNCAK, PELAN"
	elif k == 4 and tingkat > 0:
		t = "GAS POL, LOMPAT!"
	_aba = {"k": k, "t": t, "q": tingkat, "umur": 0.0, "s": game.truck.s + jauh, "lama": 2.6 if tingkat == 0 else 5.0}


func _process(dt: float) -> void:
	if pembaru.status == Pembaru.UNDUH and menu.visible:
		update_b.text = "%d%%" % int(pembaru.kemajuan() * 100.0)
	if not play.visible:
		return
	clock.text = D.jam(game.time)
	var left: float = D.t_batas - game.time
	var urgent: bool = left < 45.0 and game.phase == D.DRIVE
	clock.add_theme_color_override("font_color", Color("ff7a5c") if left < 0.0 or (urgent and fmod(game.time, 0.9) < 0.45) else KREM)
	var m: int = game.money()
	if absi(m - _last_money) >= 1000:
		_pop = 1.0
		_last_money = m
	_pop = move_toward(_pop, 0.0, dt * 3.0)
	money.text = D.rp(_now())
	money.pivot_offset = Vector2(0, 26)
	money.scale = Vector2.ONE * (1.0 + _pop * 0.1)
	speed.text = "%d km/jam" % int(absf(game.truck.speed) * 3.6)
	var rp: float = game.truck.rem_panas
	speed.add_theme_color_override("font_color", KREM)
	if D.world.get("rem", false) and rp > 0.12:
		speed.text = "Rem %d%%   " % int(rp * 100.0) + speed.text
		if rp > 0.7:
			speed.add_theme_color_override("font_color", Color("ff7a5c") if fmod(game.time, 0.4) < 0.2 else KUNING)
	var p = game.pl[game.my]
	speed.visible = p.mode == D.DRIVER
	var naik: bool = p.mode in [D.BED, D.KERNET]
	badan.visible = naik and game.phase == D.DRIVE
	tali.visible = naik and not game.mogok.aktif
	note.visible = p.mode == D.KERNET
	bengkel.visible = game.mogok.aktif
	bar.visible = not game.konteks().is_empty()
	aba_c.visible = not _aba.is_empty()
	chips.offset_top = -330 if p.mode == D.DRIVER else -280
	chips.offset_bottom = -300 if p.mode == D.DRIVER else -166
	if aba_c.visible:
		_aba.umur += dt
		if _aba.umur > _aba.lama or (_aba.q > 0 and game.truck.s > _aba.s + 2.0) or p.mode != D.DRIVER:
			_aba = {}
	var bahaya: float = clampf((p.miring - 0.08) * 1.25, 0.0, 1.0) if naik and game.phase == D.DRIVE else 0.0
	merah.modulate.a = lerpf(merah.modulate.a, bahaya * (0.75 + 0.25 * sin(Time.get_ticks_msec() * 0.02)), 1.0 - exp(-dt * 12.0))
	_hint_t -= dt
	hint.modulate.a = move_toward(hint.modulate.a, 1.0 if (_hint_t > 0.0 or game.phase == D.LOBBY) and game.phase != D.RESULT else 0.0, dt * 2.0)
	for c in [road, icons, target_c, arrow, tali, bar, note, badan, bengkel, aba_c]:
		c.queue_redraw()
	_pantau(dt)
	var vis: bool = game.phase != D.RESULT
	for c in [road, clock, chips]:
		c.visible = vis
	for c in [icons, target_c, money]:         # sopir tidak tahu keadaan bak
		c.visible = vis and p.mode != D.DRIVER
	for c in [speed, tali, note, bar, badan, bengkel]:
		c.visible = c.visible and vis
	_chips()


## Komputer pelan: turunkan grafis satu tingkat, kecuali pemain sudah memilih sendiri
var _ft := 0.0
var _fn := 0


func _pantau(dt: float) -> void:
	if grafis_manual or kualitas == 0 or game.phase != D.DRIVE or get_tree().paused or not get_window().has_focus() or "--tes" in OS.get_cmdline_user_args():
		_ft = 0.0
		_fn = 0
		return
	_ft += dt
	_fn += 1
	if _ft > 6.0:
		if _fn / _ft < 40.0:
			kualitas -= 1
			game.world.quality(kualitas)
			_setelan()
			toast("Grafis diturunkan ke %s supaya lancar" % ["Rendah", "Sedang"][kualitas], KREM)
		_ft = 0.0
		_fn = 0


func _now() -> int:
	return game.money() + game.bonus - game.fines + (D.TITIP_KAMBING if game.fitur("kambing") else 0)


func _chips() -> void:
	var list: Array = game.prompts()
	var key := str(list)
	if key == _chip_key:
		return
	_chip_key = key
	for c in chips.get_children():
		c.queue_free()
	for q in list.slice(0, 2):
		var p := PanelContainer.new()
		p.add_theme_stylebox_override("panel", box(Color(MALAM, 0.9), 12, 8))
		p.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		p.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 10)
		h.add_child(_tombol(q[0], 20))
		h.add_child(lab(q[1], 21, KREM, tebal))
		p.add_child(h)
		chips.add_child(p)


func _draw_target() -> void:
	var t: int = game.target()
	var k := clampf(float(_now()) / t, 0.0, 1.0)
	var w := 300.0
	target_c.draw_style_box(box(MALAM, 8, 0), Rect2(0, 0, w, 16))
	if k > 0.03:
		target_c.draw_style_box(box(HIJAU.lightened(0.25) if k >= 1.0 else Color("f0803c"), 5, 0), Rect2(3, 3, (w - 6) * k, 10))
	var s := "Setoran %s aman" % D.rp(t) if k >= 1.0 else "Setoran %s" % D.rp(t)
	target_c.draw_string_outline(tebal, Vector2(2, 36), s, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, 8, MALAM)
	target_c.draw_string(tebal, Vector2(2, 36), s, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("b8f09a") if k >= 1.0 else KREM)


func _draw_road() -> void:
	var w := road.size.x
	var y := 14.0
	road.draw_line(Vector2(0, y), Vector2(w, y), MALAM, 14.0, true)
	road.draw_circle(Vector2(0, y), 7, MALAM)
	road.draw_circle(Vector2(w, y), 7, MALAM)
	var L: float = D.s_market - D.s_start
	var k := clampf((game.truck.s - D.s_start) / L, 0.0, 1.0)
	road.draw_line(Vector2(0, y), Vector2(w * k, y), KUNING, 6.0, true)
	for z in D.world.get("zona", []):
		var x: float = (z[0] - D.s_start) / L * w
		road.draw_line(Vector2(x, y - 5), Vector2(x, y + 5), KREM if x > w * k else MALAM, 2.5)
	if game.jadi.awan > -900.0:          # awan panas mengejar
		var x: float = clampf((game.jadi.awan - D.s_start) / L, 0.0, 1.0) * w
		road.draw_line(Vector2(0, y), Vector2(x, y), Color("ff5a2a"), 6.0, true)
		road.draw_circle(Vector2(x, y), 9, Color("ff5a2a"))
	road.draw_circle(Vector2(w, y), 9, MERAH)
	road.draw_circle(Vector2(w, y), 4, KREM)
	road.draw_circle(Vector2(w * k, y), 11.5, KREM)
	road.draw_circle(Vector2(w * k, y), 8, HIJAU)
	var nm: String = D.PETA[D.peta].nama
	road.draw_string_outline(tebal, Vector2(0, y + 28), nm, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, 8, MALAM)
	road.draw_string(tebal, Vector2(0, y + 28), nm, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, KREM)
	road.draw_string_outline(tebal, Vector2(0, y + 28), "Pasar", HORIZONTAL_ALIGNMENT_RIGHT, w + 14, 16, 8, MALAM)
	road.draw_string(tebal, Vector2(0, y + 28), "Pasar", HORIZONTAL_ALIGNMENT_RIGHT, w + 14, 16, KREM)


func _draw_icons() -> void:
	var i := 0
	for c in game.cargo:
		var ok: bool = c.st == 0 and c.in_bed
		var p := Vector2((i % 10) * 27.0 + 13, 13 + (i / 10) * 28.0)
		var col: Color = COL[c.type]
		icons.draw_circle(p, 12.5, MALAM)
		if ok:
			icons.draw_circle(p, 9.5, col)
			if c.hp < 0.98:
				var h: float = 19.0 * (1.0 - c.hp)
				var q := PackedVector2Array()
				for a in 13:
					var y := -9.5 + h * a / 12.0
					q.push_back(p + Vector2(-sqrt(maxf(0.0, 90.25 - y * y)), y))
				for a in 13:
					var y := -9.5 + h * (12 - a) / 12.0
					q.push_back(p + Vector2(sqrt(maxf(0.0, 90.25 - y * y)), y))
				if h > 1.0:
					icons.draw_colored_polygon(q, MALAM2)
		else:
			icons.draw_line(p - Vector2(5, 5), p + Vector2(5, 5), MERAH.lightened(0.1), 3.5, true)
			icons.draw_line(p - Vector2(5, -5), p + Vector2(5, -5), MERAH.lightened(0.1), 3.5, true)
		i += 1


func _tulis(c: Control, p: Vector2, t: String, size: int, col := KREM, f: Font = null, w := -1.0, al := HORIZONTAL_ALIGNMENT_LEFT) -> void:
	var q: Font = f if f else tebal
	c.draw_string_outline(q, p, t, al, w, size, maxi(6, size / 2), MALAM)
	c.draw_string(q, p, t, al, w, size, col)


## Tenaga pegangan: habis kalau terus menahan Spasi
func _draw_badan() -> void:
	var p = game.pl[game.my]
	var w := badan.size.x
	var k: float = p.napas / 100.0
	var c := BIRU.lightened(0.35) if k > 0.4 else KUNING if k > 0.18 else MERAH.lightened(0.1)
	_tulis(badan, Vector2(0, 14), "Tenaga pegangan" if not p.grip else "Pegangan!", 16, KREM, null, w, HORIZONTAL_ALIGNMENT_CENTER)
	badan.draw_style_box(box(MALAM, 9, 0), Rect2(0, 22, w, 17))
	if k > 0.04:
		badan.draw_style_box(box(c, 6, 0), Rect2(3, 25, (w - 6) * k, 11))


func _draw_tali() -> void:
	_tulis(tali, Vector2(0, 16), "Tali muatan", 19, KREM, judul)
	for i in 3:
		var y := 30.0 + i * 44.0
		var t: float = game.muatan.tali[i]
		var kritis := t < 0.35 and fmod(Time.get_ticks_msec() * 0.001, 0.5) < 0.25
		var c := MERAH.lightened(0.15) if t < 0.35 else KUNING if t < 0.65 else HIJAU.lightened(0.25)
		_tulis(tali, Vector2(0, y + 13), ["Depan", "Tengah", "Belakang"][i], 16, Color("ffb09a") if kritis else KREM)
		tali.draw_style_box(box(MALAM, 8, 0), Rect2(0, y + 19, 220, 16))
		if t > 0.04:
			tali.draw_style_box(box(Color.WHITE if kritis else c, 5, 0), Rect2(3, y + 22, 214 * t, 10))


## Tekan E saat jarum di hijau
func _draw_bar() -> void:
	var k: Dictionary = game.konteks()
	if k.is_empty():
		return
	var w := bar.size.x
	if game.kena_t > 0.0:
		_tulis(bar, Vector2(0, 19), ["Meleset", "Lumayan", "PAS!"][game.kena], 28, [Color("ff9a80"), KUNING, Color("9be27a")][game.kena], judul, w, HORIZONTAL_ALIGNMENT_CENTER)
	else:
		_tulis(bar, Vector2(0, 18), k.nama, 21, KREM, judul, w, HORIZONTAL_ALIGNMENT_CENTER)
	var y := 30.0
	bar.draw_style_box(box(MALAM, 13, 0), Rect2(0, y, w, 34))
	var x0 := 8.0
	var L := w - 16.0
	var gl: float = game.lebar_hijau()
	bar.draw_style_box(box(Color("8a6a24"), 5, 0), Rect2(x0 + clampf(game.hijau - gl * 2.3, 0, 1) * L, y + 7, (clampf(game.hijau + gl * 2.3, 0, 1) - clampf(game.hijau - gl * 2.3, 0, 1)) * L, 20))
	bar.draw_style_box(box(HIJAU.lightened(0.28), 5, 0), Rect2(x0 + (game.hijau - gl) * L, y + 5, gl * 2.0 * L, 24))
	var x: float = x0 + game.jarum() * L
	bar.draw_line(Vector2(x, y - 5), Vector2(x, y + 39), MALAM, 9.0)
	bar.draw_line(Vector2(x, y - 4), Vector2(x, y + 38), Color.WHITE, 5.0)
	# isi: kencangnya tali atau kemajuan perbaikan
	bar.draw_style_box(box(MALAM, 7, 0), Rect2(w * 0.2, y + 44, w * 0.6, 13))
	if k.isi > 0.04:
		bar.draw_style_box(box(KUNING, 4, 0), Rect2(w * 0.2 + 3, y + 47, (w * 0.6 - 6) * k.isi, 7))


func _draw_bengkel() -> void:
	var m: Mogok = game.mogok
	_tulis(bengkel, Vector2(0, 18), "Perbaikan", 22, KUNING, judul)
	var i := 0
	for q in [["Dongkrak", m.dongkrak if m.ban < 1.0 else 1.0, m.ban >= 1.0], ["Ban", m.ban, m.ban >= 1.0], ["Mesin", m.mesin, m.mesin >= 1.0]]:
		var y := 32.0 + i * 46.0
		_tulis(bengkel, Vector2(0, y + 13), q[0] + ("  beres" if q[2] else "  perlu dongkrak" if i == 1 and m.dongkrak <= 0.68 else ""), 17, Color("b8f09a") if q[2] else KREM)
		bengkel.draw_style_box(box(MALAM, 8, 0), Rect2(0, y + 20, 270, 17))
		if q[1] > 0.04:
			bengkel.draw_style_box(box(HIJAU.lightened(0.25) if q[2] or (i == 0 and q[1] > 0.68) else KUNING, 5, 0), Rect2(3, y + 23, 264 * q[1], 11))
		if i == 0 and not q[2]:
			bengkel.draw_line(Vector2(3 + 264 * 0.68, y + 18), Vector2(3 + 264 * 0.68, y + 39), KREM, 2.5)
		i += 1


## Tanda jalan: 0 kiri, 1 kanan, 2 loncat, 3 rem, 4 gas. r = jari-jari
func _tanda(c: Control, k: int, p: Vector2, r: float, col: Color, tajam := 2) -> void:
	c.draw_circle(p, r, MALAM)
	c.draw_circle(p, r * 0.90, col)
	var g := MALAM
	var t := r * 0.20
	match k:
		0, 1:
			var sx := -1.0 if k == 0 else 1.0
			var bl: float = [0.0, 0.30, 0.52, 0.62][tajam]
			c.draw_polyline(PackedVector2Array([p + Vector2(-sx * r * 0.22, r * 0.55), p + Vector2(-sx * r * 0.22, r * (0.42 - bl)), p + Vector2(sx * r * 0.20, r * (0.42 - bl) - (0.0 if tajam == 3 else r * 0.12))]), g, t, true)
			var u := p + Vector2(sx * r * 0.58, r * (0.42 - bl) - (0.0 if tajam == 3 else r * 0.20))
			var d := Vector2(sx, 0.0 if tajam == 3 else -0.35).normalized()
			var n := Vector2(-d.y, d.x)
			c.draw_colored_polygon(PackedVector2Array([u, u - d * r * 0.46 + n * r * 0.34, u - d * r * 0.46 - n * r * 0.34]), g)
		2:
			var q := PackedVector2Array()
			for i in 13:
				var x := -0.62 + i * 1.24 / 12.0
				q.push_back(p + Vector2(x * r, (0.42 - 0.62 * exp(-pow(x / 0.28, 2.0))) * r))
			c.draw_polyline(q, g, t, true)
			c.draw_colored_polygon(PackedVector2Array([p + Vector2(0, -r * 0.72), p + Vector2(-r * 0.26, -r * 0.36), p + Vector2(r * 0.26, -r * 0.36)]), g)
		3:
			c.draw_line(p + Vector2(0, -r * 0.52), p + Vector2(0, r * 0.14), g, t * 1.35, true)
			c.draw_circle(p + Vector2(0, r * 0.46), t * 0.75, g)
		_:
			for i in 2:
				var y := -0.10 + i * 0.42
				c.draw_polyline(PackedVector2Array([p + Vector2(-r * 0.42, (y + 0.10) * r), p + Vector2(0, (y - 0.32) * r), p + Vector2(r * 0.42, (y + 0.10) * r)]), g, t, true)


const WARNA_K := [Color("fff3d6"), Color("9be27a"), Color("ffc93c"), Color("ff7a5c")]


## Catatan jalan: hanya kernet yang melihat ini
func _draw_note() -> void:
	_tulis(note, Vector2(0, 16), "Di depan", 20, KREM, judul)
	var y := 32.0
	var n := 0
	for i in D.fitur.size():
		var f: Dictionary = D.fitur[i]
		var ds: float = f.s - game.truck.s
		if ds < 2.0 or f.get("mati", false):
			continue
		if ds > 190.0 or n >= 4:
			break
		var k := ["kiri", "kanan", "loncat", "rem", "gas"].find(f.t)
		var sudah: bool = game.sudah_aba.has(i)
		var boleh := ds < 95.0 and not sudah
		var a := 1.0 if boleh else 0.55
		var h := 58.0
		note.draw_style_box(box(Color(MALAM, 0.86 if boleh else 0.6), 12, 0), Rect2(0, y, 318, h - 6))
		if boleh and ds < 60.0:
			note.draw_style_box(_garis(WARNA_K[f.k]), Rect2(0, y, 318, h - 6))
		_tanda(note, k, Vector2(32, y + 26), 21, Color(WARNA_K[f.k], a), f.k)
		var nm: String = f.get("n", "") if f.get("n", "") != "" else [["Kiri landai", "Kiri", "Kiri tajam"], ["Kanan landai", "Kanan", "Kanan tajam"], ["Gundukan", "Puncak", "Puncak curam"], ["Awas", "Awas", "Awas"], ["Gas", "Gas", "Gas"]][k][f.k - 1]
		note.draw_string(tebal, Vector2(64, y + 24), nm, HORIZONTAL_ALIGNMENT_LEFT, 170, 19, Color(KREM, a))
		note.draw_string(tebal, Vector2(64, y + 44), "%d m" % int(ds), HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(KREM, a * 0.85))
		if sudah:
			note.draw_string(tebal, Vector2(232, y + 32), "sudah", HORIZONTAL_ALIGNMENT_CENTER, 80, 17, Color("9be27a"))
		else:
			note.draw_style_box(box(Color(KREM, a), 8, 0, 4), Rect2(262, y + 9, 36, 36))
			note.draw_string(judul, Vector2(262, y + 34), str(k + 1), HORIZONTAL_ALIGNMENT_CENTER, 36, 23, MALAM)
		y += h
		n += 1


func _garis(c: Color) -> StyleBoxFlat:
	var s := box(Color(0, 0, 0, 0), 12, 0)
	s.draw_center = false
	s.set_border_width_all(3)
	s.border_color = c
	return s


func _draw_aba() -> void:
	if _aba.is_empty():
		return
	var u: float = _aba.umur
	var w := aba_c.size.x
	var sc := 1.0 + 0.5 * maxf(0.0, 1.0 - u * 7.0)
	var c: Color = WARNA_K[_aba.q]
	_tanda(aba_c, _aba.k, Vector2(w * 0.5, 62), 54.0 * sc, c, maxi(1, _aba.q))
	_tulis(aba_c, Vector2(0, 158), _aba.t, 38, c, judul, w, HORIZONTAL_ALIGNMENT_CENTER)


## Panah ke pikap saat pemain berjalan kaki
func _draw_arrow() -> void:
	var p = game.pl[game.my]
	if p.mode != D.FOOT or game.phase != D.DRIVE:
		return
	var t: Vector3 = game.truck.global_position + Vector3(0, 2.6, 0)
	var dist: float = t.distance_to(p.pos)
	if dist < 9.0:
		return
	var cam: Camera3D = game.cam
	var sz := arrow.size
	var q := cam.unproject_position(t)
	var back := cam.is_position_behind(t)
	if back:
		q = sz - q
		q.y = sz.y
	var c := sz * 0.5
	var m := Rect2(Vector2(60, 140), sz - Vector2(120, 260))
	var off := back or not m.has_point(q)
	if off:
		var d := (q - c).normalized()
		var k: float = minf((m.size.x * 0.5) / maxf(absf(d.x), 0.01), (m.size.y * 0.5) / maxf(absf(d.y), 0.01))
		q = m.get_center() + d * k
		var s := Vector2(-d.y, d.x)
		arrow.draw_colored_polygon(PackedVector2Array([q + d * 26, q - d * 8 + s * 17, q - d * 8 - s * 17]), MALAM)
		arrow.draw_colored_polygon(PackedVector2Array([q + d * 19, q - d * 4 + s * 11, q - d * 4 - s * 11]), KUNING)
		q -= d * 30
	var tx := "Pikap %d m" % int(dist)
	arrow.draw_string_outline(tebal, q + Vector2(-60, 6), tx, HORIZONTAL_ALIGNMENT_CENTER, 120, 18, 9, MALAM)
	arrow.draw_string(tebal, q + Vector2(-60, 6), tx, HORIZONTAL_ALIGNMENT_CENTER, 120, 18, KUNING)


# ---------------------------------------------------------------- jeda / ruang

func _build_pause() -> void:
	pause_p = _full(Control.new(), root)
	pause_p.visible = false
	var dim := ColorRect.new()
	dim.color = Color(MALAM, 0.55)
	_full(dim, pause_p)
	var c := _full(CenterContainer.new(), pause_p)
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", box(MALAM, 20, 26))
	p.custom_minimum_size.x = 540
	c.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	p.add_child(v)
	pause_p.set_meta("v", v)


func pause(on: bool) -> void:
	pause_p.visible = on
	# main sendiri: waktu benar-benar berhenti saat jeda
	get_tree().paused = on and game.playing and not Net.online
	if not on:
		return
	var v: VBoxContainer = pause_p.get_meta("v")
	for ch in v.get_children():
		ch.queue_free()
	var host: bool = Net.is_server() and Net.online
	var di_menu: bool = not game.playing
	v.add_child(lab("Setelan" if di_menu else "Ruang kamu" if host else "Jeda", 40, KUNING, judul))
	if host:
		v.add_child(lipat(lab("Teman satu WiFi akan melihat ruang ini di menu mereka. Kalau tidak muncul, pakai alamat ini:", 17)))
		v.add_child(_addr_row(Net.lan_ip()))
		if Net.tunnel_url != "":
			v.add_child(lab("Teman beda tempat gabung ke alamat ini:", 17))
			v.add_child(_addr_row(Net.tunnel_url))
		else:
			var b := btn("Buka untuk teman beda tempat", BIRU, func(): Net.start_tunnel(), 20)
			b.disabled = Net._pid > 0
			v.add_child(b)
			v.add_child(lipat(lab(_tun_msg if _tun_msg != "" else "Butuh internet. Alamatnya jadi dalam 5 sampai 20 detik.", 16, Color(KREM, 0.85))))
	elif Net.online:
		v.add_child(lab("Game tetap berjalan untuk yang lain.", 17))
	v.add_child(_geser("Musik", Sfx.vol_music, 0.0, 1.0, func(x): Sfx.vol_music = x))
	v.add_child(_geser("Efek", Sfx.vol_efek, 0.0, 1.0, func(x): Sfx.set_efek(x)))
	v.add_child(_geser("Mouse", mouse_k, 0.3, 2.5, func(x): mouse_k = x))
	var g := HBoxContainer.new()
	g.add_theme_constant_override("separation", 10)
	for q in [["Grafis: %s" % ["Rendah", "Sedang", "Tinggi"][kualitas], func(): kualitas = (kualitas + 2) % 3; grafis_manual = true; game.world.quality(kualitas); _setelan(); pause(true)], ["Layar penuh (F11)", _layar], ["Cara main", _bantuan]]:
		var qb := btn(q[0], MALAM2, q[1], 17, KREM, 8)
		qb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		g.add_child(qb)
	v.add_child(g)
	v.add_child(_gap(2))
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	var a := btn("Tutup" if di_menu else "Mulai main" if host and game.phase == D.LOBBY else "Lanjut", KUNING, func(): pause(false) if di_menu else _lanjut(), 25, MALAM)
	a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(a)
	if not di_menu:
		h.add_child(btn("Keluar ke menu", MERAH, func(): pause(false); game._end_session(); show_menu(), 20))
	v.add_child(h)
	a.call_deferred("grab_focus")


func _geser(nama: String, val: float, lo: float, hi: float, f: Callable) -> Control:
	var g := HBoxContainer.new()
	g.add_theme_constant_override("separation", 14)
	var l := lab(nama, 18, KREM, tebal)
	l.custom_minimum_size.x = 66
	g.add_child(l)
	var sl := HSlider.new()
	sl.min_value = lo
	sl.max_value = hi
	sl.step = 0.05
	sl.value = val
	sl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	sl.custom_minimum_size.y = 26
	sl.value_changed.connect(func(x): f.call(x); _setelan())
	g.add_child(sl)
	return g


# ---------------------------------------------------------------- cara main

func _tutup_bantuan() -> void:
	if help_p:
		help_p.queue_free()
		help_p = null


func _bantuan() -> void:
	_tutup_bantuan()
	help_p = _full(Control.new(), root)
	var dim := ColorRect.new()
	dim.color = Color(MALAM, 0.7)
	_full(dim, help_p)
	var c := _full(CenterContainer.new(), help_p)
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", box(MALAM, 20, 26))
	c.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	p.add_child(v)
	v.add_child(lab("Cara main", 40, KUNING, judul))
	var tj := lipat(lab("Bawa sayur dari kebun ke pasar sebelum jam 05:00 dan penuhi setoran. Sopir hanya melihat jalan, jadi yang di belakang harus teriak. Tali kendur saat belok dan meloncat, lalu sayur beterbangan. Nabrak keras bikin pikap rusak: semua turun, dongkrak, ganti ban, benerin mesin.", 18))
	tj.custom_minimum_size.x = 1180
	v.add_child(tj)
	var kol := HBoxContainer.new()
	kol.add_theme_constant_override("separation", 14)
	v.add_child(kol)
	for q in [
		["Sopir", MERAH, [["W A S D", "Gas, setir, rem"], ["Spasi", "Rem tangan"], ["H", "Telolet: hewan dan warga minggir"], ["T", "Minta didorong warga"], ["Mouse", "Menengok di dalam kabin"]]],
		["Penjaga bak", HIJAU, [["E", "Dekat tali: tekan saat jarum di hijau"], ["Spasi", "Tahan: pegangan, tenaganya terbatas"], ["Q", "Gendong satu barang biar aman"], ["Klik kiri", "Tepuk monyet, padamkan bara"]]],
		["Kernet", KUNING, [["1 - 5", "Kiri, kanan, loncat, rem, gas"], ["Mouse", "Arahkan lampu, silaukan monyet"], ["Klik kiri", "Jaring sayur yang terlempar"], ["A D", "Condong ke dalam tikungan"], ["Q", "Pindah sisi pikap"]]],
		["Di jalan", BIRU, [["E", "Angkat sayur, perbaiki, dorong"], ["F", "Naik dan turun pikap"], ["G", "Ganti peran"], ["R", "Naik ojek kalau tertinggal"], ["Esc", "Jeda dan setelan"]]]]:
		var kp := PanelContainer.new()
		var ks := box(MALAM2, 14, 16)
		ks.border_width_top = 6
		ks.border_color = q[1]
		kp.add_theme_stylebox_override("panel", ks)
		kp.custom_minimum_size.x = 288
		kol.add_child(kp)
		var kv := VBoxContainer.new()
		kv.add_theme_constant_override("separation", 8)
		kp.add_child(kv)
		kv.add_child(lab(q[0], 26, KREM, judul))
		for r in q[2]:
			var h := HBoxContainer.new()
			h.add_theme_constant_override("separation", 10)
			var kc := _tombol(r[0], 17)
			kc.custom_minimum_size.x = 84
			kc.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			h.add_child(kc)
			var t := lipat(lab(r[1], 17))
			t.custom_minimum_size.x = 158
			t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			h.add_child(t)
			kv.add_child(h)
	v.add_child(lab("Main sendiri atau berdua? Asep dan Ujang mengisi peran yang kosong. Stik (gamepad) juga bisa dipakai.", 17, Color(KREM, 0.85)))
	var b := btn("Mengerti", KUNING, _tutup_bantuan, 24, MALAM)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(b)
	b.call_deferred("grab_focus")


func _tombol(t: String, size: int) -> PanelContainer:
	var kp := PanelContainer.new()
	var ks := box(KREM, 7, 3, 4)
	ks.content_margin_left = 10
	ks.content_margin_right = 10
	kp.add_theme_stylebox_override("panel", ks)
	kp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var l := lab(t, size, MALAM, judul)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	kp.add_child(l)
	return kp


func _addr_row(t: String) -> Control:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	var e := field("", t)
	e.editable = false
	e.add_theme_stylebox_override("read_only", box(KREM, 10, 11))
	e.add_theme_color_override("font_uneditable_color", MALAM)
	e.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(e)
	h.add_child(btn("Salin", HIJAU, func(): DisplayServer.clipboard_set(t); toast("Alamat disalin", KUNING), 20))
	return h


func tunnel_info(s: String, _u: String) -> void:
	_tun_msg = s
	if pause_p.visible:
		pause(true)


# ---------------------------------------------------------------- hasil dan toko

func hide_result() -> void:
	if res_p:
		res_p.queue_free()
		res_p = null
		shop_box = null


func show_result(r: Dictionary) -> void:
	hide_result()
	pause_p.visible = false
	_hide_card()
	res_p = _full(Control.new(), root)
	res_p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", box(Color(MALAM, 0.95), 22, 24))
	res_p.add_child(p)
	p.set_anchors_and_offsets_preset(Control.PRESET_CENTER_LEFT)
	p.offset_left = 34
	p.offset_right = 34 + 424
	p.grow_vertical = Control.GROW_DIRECTION_BOTH
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 5)
	p.add_child(v)
	var head := "Pasar keburu tutup"
	if r.akhir == "tamat": head = "Siap Lebaran!"
	elif r.akhir == "bangkrut": head = "Bangkrut!"
	elif r.lolos: head = ["Setoran aman", "Laris manis!", "Juragan sayur!"][r.stars - 1]
	elif r.ok: head = "Setoran kurang"
	v.add_child(lab("%s, %s" % [r.nama, D.PETA[D.peta].nama] if r.camp.bebas == "" else r.nama, 18, Color(KREM, 0.85), tebal))
	v.add_child(lab(head, 44, KUNING if r.lolos else Color("ff9a80"), judul))
	var st := Control.new()
	st.custom_minimum_size.y = 56
	var born := Time.get_ticks_msec()
	st.draw.connect(func():
		var age := (Time.get_ticks_msec() - born) / 1000.0
		for i in 3:
			var on: bool = i < r.stars and age > 0.4 + i * 0.4
			var sc := 24.0 + (maxf(0.0, 0.7 + i * 0.4 - age) * 60.0 if on else 0.0)
			_star(st, Vector2(28 + i * 62, 28), sc, KUNING if on else MALAM2)
		for i in D.NYAWA:
			_heart(st, Vector2(268 + i * 34, 30), 13.0, MERAH.lightened(0.1) if i < r.camp.nyawa else MALAM2))
	v.add_child(st)
	st.create_tween().set_loops(150).tween_callback(st.queue_redraw).set_delay(0.016)
	var grid := HBoxContainer.new()
	grid.add_theme_constant_override("separation", 12)
	for t in ["karung", "tomat", "telur", "semangka", "kol"]:
		var ic := Control.new()
		ic.custom_minimum_size = Vector2(62, 30)
		ic.draw.connect(func():
			ic.draw_circle(Vector2(12, 15), 11, COL[t])
			ic.draw_string(tebal, Vector2(28, 21), "%d/%d" % r.items[t], HORIZONTAL_ALIGNMENT_LEFT, -1, 17, KREM if r.items[t][0] == r.items[t][1] else Color("ffb09a")))
		grid.add_child(ic)
	v.add_child(grid)
	_row(v, "Harga muatan" + (" (dua kali lipat)" if r.ganda else ""), D.rp(r.gross))
	if r.late and r.ok:
		_row(v, "Lewat jam 5, harga separuh", D.rp(-(r.gross - r.gross / 2)), Color("ffb09a"))
	if r.goat > 0:
		_row(v, "Titipan kambing", "+" + D.rp(r.goat), Color("b8f09a"))
	if r.bonus > 0:
		_row(v, "Bonus gaya", "+" + D.rp(r.bonus), Color("b8f09a"))
	if r.rapi > 0:
		_row(v, "Utuh tanpa denda", "+" + D.rp(r.rapi), Color("b8f09a"))
	if r.fines > 0:
		_row(v, "Denda dan ojek", D.rp(-r.fines), Color("ffb09a"))
	v.add_child(_line())
	_row(v, "Hasil bersih", D.rp(r.net), KUNING, 25)
	_row(v, "Setoran wajib", D.rp(-r.target))
	if r.lolos and r.camp.bebas == "":
		_row(v, "Masuk tabungan", "+" + D.rp(r.sisa), Color("b8f09a"))
	elif r.lolos:
		_row(v, "Lebihnya", "+" + D.rp(r.sisa), Color("b8f09a"))
	else:
		_row(v, "Kurang", D.rp(r.target - r.net), Color("ffb09a"))
	if r.akhir != "":
		_row(v, "Total seminggu", D.rp(r.camp.total), KUNING, 21)
	v.add_child(lab("%d barang jatuh di jalan%s" % [r.jatuh, ", %d kali mogok" % r.mogok if r.mogok > 0 else ""], 16, Color(KREM, 0.9), tebal))
	for s in _awards(r.stat).slice(0, 3):
		v.add_child(lipat(lab(s[0], 16, D.COLORS[s[1]].lightened(0.45), tebal)))
	v.add_child(_gap(3))
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	if Net.is_server():
		var next := "Lanjut ke %s" % D.HARI[r.camp.hari].nama if r.lolos else "Ulang %s" % D.HARI[r.hari].nama
		if r.akhir != "":
			next = "Minggu baru"
		if r.camp.bebas != "":
			next = "Main lagi"
		var b := btn(next, KUNING, game.again, 24, MALAM)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(b)
		b.call_deferred("grab_focus")
	else:
		var w := lab("Menunggu tuan rumah", 18, KREM, tebal)
		w.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(w)
	h.add_child(btn("Keluar", MERAH, func(): game._end_session(); show_menu(), 19))
	v.add_child(h)
	if r.akhir == "" and r.camp.bebas == "":
		_build_shop()


func _line() -> Control:
	var c := ColorRect.new()
	c.color = MALAM2
	c.custom_minimum_size.y = 3
	return c


func _build_shop() -> void:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", box(Color(MALAM, 0.95), 22, 20))
	res_p.add_child(p)
	p.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
	p.offset_right = -34
	p.offset_left = -34 - 392
	p.grow_vertical = Control.GROW_DIRECTION_BOTH
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	p.add_child(v)
	var h := HBoxContainer.new()
	var t := lab("Bengkel", 34, KUNING, judul)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(t)
	shop_money = lab("", 22, Color("b8f09a"), judul)
	shop_money.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(shop_money)
	v.add_child(h)
	shop_box = VBoxContainer.new()
	shop_box.add_theme_constant_override("separation", 6)
	v.add_child(shop_box)
	refresh_shop()


func refresh_shop() -> void:
	if shop_box == null:
		return
	shop_money.text = D.rp(game.camp.dompet)
	for c in shop_box.get_children():
		c.queue_free()
	for k in D.TOKO:
		var q: Dictionary = D.TOKO[k]
		var own: bool = k in game.camp.upg
		var p := PanelContainer.new()
		var s := box(MALAM2 if not own else Color("24503f"), 11, 8)
		s.content_margin_left = 13
		p.add_theme_stylebox_override("panel", s)
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 8)
		p.add_child(h)
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", -3)
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		v.add_child(lab(q.nama, 18, KREM, tebal))
		v.add_child(lipat(lab(q.info, 14, Color(KREM, 0.88))))
		h.add_child(v)
		if own:
			var l := lab("Terpasang", 15, Color("b8f09a"), tebal)
			l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			h.add_child(l)
		else:
			var b := btn(D.rb(q.harga), HIJAU, func(): game.buy(k), 19, Color.WHITE, 7)
			b.disabled = game.camp.dompet < q.harga or not Net.is_server()
			b.custom_minimum_size.x = 88
			b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			h.add_child(b)
		shop_box.add_child(p)


func _row(v: Control, a: String, b: String, c := KREM, size := 18) -> void:
	var h := HBoxContainer.new()
	var l := lab(a, size, c, tebal)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(l)
	h.add_child(lab(b, size, c, tebal))
	v.add_child(h)


func _awards(st: Array) -> Array:
	var out := []
	for k in [["jatuh", "Paling sering terlempar: %s, %d kali", 1], ["jaring", "Raja jaring: %s, %d sayur", 1], ["aba", "Mulut kernet: %s, %d aba-aba pas", 3], ["tarik", "Tangan besi: %s, %d tarikan pas", 4], ["bengkel", "Montir jalanan: %s, %d pukulan pas", 3], ["tepuk", "Raja tepuk: %s, %d monyet", 1], ["angkut", "Penyelamat sayur: %s, %d kali", 1]]:
		var best = null
		for s in st:
			if s[2][k[0]] >= k[2] and (best == null or s[2][k[0]] > best[2][k[0]]):
				best = s
		if best:
			out.append([k[1] % [best[0], best[2][k[0]]], best[1]])
	return out


func _star(c: Control, p: Vector2, r: float, col: Color) -> void:
	var q := PackedVector2Array()
	for i in 10:
		var a := -PI / 2 + i * PI / 5
		q.push_back(p + Vector2(cos(a), sin(a)) * (r if i % 2 == 0 else r * 0.48))
	c.draw_colored_polygon(q, col)
